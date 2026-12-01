"""Package measured combat evidence; never manufactures benchmark results."""
from pathlib import Path
from collections import defaultdict
from statistics import mean
import argparse
import hashlib
import json
import shutil
import subprocess
import zipfile
import difflib

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'docs/anti_spam_evidence'


def videos():
    import imageio_ffmpeg
    for phase in ('before', 'after'):
        # Replace the diagnostic band with consistent input-policy labels.
        # Retain untouched combat pixels and audio below it.
        vf = "crop=iw:ih-90:0:90,pad=iw:ih+90:0:90:color=0x101417"
        for label, expression in (('basic attack spam', 'lt(t,15)'),
                                  ('balanced defense and offense', 'gte(t,15)')):
            vf += (",drawtext=fontfile='C\\:/Windows/Fonts/arial.ttf':"
                   f"text='Dusk Father | {phase.upper()} AI | {label}':"
                   f"x=20:y=24:fontsize=25:fontcolor=white:enable='{expression}'")
        with (ROOT / f'builds/validation/anti-spam-{phase}-encode.log').open('w') as log:
            subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), '-y', '-i',
                            str(ROOT / f'asset_staging/anti_spam/{phase}.avi'),
                            '-vf', vf, '-c:v', 'libx264', '-preset', 'fast',
                            '-crf', '20', '-pix_fmt', 'yuv420p', '-c:a', 'aac',
                            '-movflags', '+faststart', str(OUT / f'{phase}-gameplay.mp4')],
                           stdout=subprocess.DEVNULL, stderr=log, check=True)
        print('Encoded', phase)


def merge():
    for phase in ('before', 'after'):
        combined, journals = [], []
        metadata = None
        for worker in range(3):
            path = OUT / f'{phase}-v2-worker-{worker}-representative.json'
            data = json.loads(path.read_text())
            expected = (7 if worker < 2 else 6) * 28
            assert len(data['rows']) == expected, (path.name, len(data['rows']), expected)
            combined.extend(data['rows'])
            journals.extend(json.loads(path.with_name(path.stem + '-journals.json').read_text()))
            metadata = data
        if phase == 'after':
            combined = [r for r in combined if r['style'] not in ('oath', 'colossus')]
            journals = [j for j in journals if int(j['encounter']) not in (24, 54)]
            for family in ('oath', 'heavy'):
                for worker in range(3):
                    path = OUT / f'after-{family}-final-worker-{worker}-representative.json'
                    data = json.loads(path.read_text())
                    assert len(data['rows']) == (7 if worker < 2 else 6) * 7
                    combined.extend(data['rows'])
                    journals.extend(json.loads(path.with_name(path.stem + '-journals.json').read_text()))
        keys = {(int(r['encounter']), r['behavior'], int(r['seed'])) for r in combined}
        assert len(keys) == len(combined) == 560
        metadata.update(phase=phase, seeds=20, rows=combined)
        (OUT / f'{phase}-final-representative.json').write_text(json.dumps(metadata, indent=2))
        (OUT / f'{phase}-final-representative-journals.json').write_text(json.dumps(journals, indent=2))
    coverage = json.loads((OUT / 'final-coverage-all.json').read_text())
    (OUT / 'after-final-all.json').write_text(json.dumps(coverage, indent=2))
    assert len(json.loads((OUT / 'after-final-all.json').read_text())['rows']) == 406
    print('Merged 1,120 controlled representative duels and 406 short coverage trials')


def summarize():
    groups = defaultdict(list)
    for phase in ('before', 'after'):
        data = json.loads((OUT / f'{phase}-final-representative.json').read_text())
        for row in data['rows']:
            groups[(phase, row['style'], row['behavior'])].append(row)
    rows = []
    for (phase, style, behavior), trials in groups.items():
        victories = [r for r in trials if r['win']]
        rows.append(dict(phase=phase, style=style, behavior=behavior, n=len(trials),
                         wins=len(victories), losses=sum(r['lost'] for r in trials),
                         timeouts=sum(not r['win'] and not r['lost'] for r in trials),
                         win_time=mean(r['seconds'] for r in victories) if victories else None,
                         dealt=mean(r['metrics']['dealt'] for r in trials),
                         received=mean(r['metrics']['received'] for r in trials),
                         hit_stun=mean(r['metrics']['hit_stun'] for r in trials),
                         interruptions=mean(r['metrics']['interruptions'] for r in trials),
                         counters=mean(r['metrics']['counter_attempts'] for r in trials),
                         enemy_deflects=mean(r['metrics'].get('player_DEFLECT', 0) for r in trials),
                         player_deflects=mean(r['metrics'].get('enemy_DEFLECT', 0) for r in trials)))
    (OUT / 'summary.json').write_text(json.dumps(rows, indent=2))
    return rows


def report(rows):
    preserved = []
    with zipfile.ZipFile(ROOT / 'asset_staging/anti_spam/source-before.zip') as original:
        for name in ('combat_rules.gd', 'boss_move_catalog.gd', 'boss_movesets.gd', 'oath_move_data.gd', 'ai/weapon_definitions.gd'):
            target = 'scripts/' + name
            entry = next(n for n in original.namelist() if n.replace('\\', '/') == target)
            before = hashlib.sha256(original.read(entry)).hexdigest()
            after = hashlib.sha256((ROOT / target).read_bytes()).hexdigest()
            assert before == after, target
            preserved.append(dict(path=target, before_sha256=before, after_sha256=after, unchanged=True))
    (OUT / 'source-manifest.json').write_text(json.dumps(preserved, indent=2))
    by_key = {(r['phase'], r['style'], r['behavior']): r for r in rows}
    table = ['| Encounter / policy | Before W/L/T | After W/L/T | Mean HP received before → after | Enemy counter attempts before → after |',
             '|---|---:|---:|---:|---:|']
    names = {'novice': 'Gate Swordsman', 'father': 'Dusk Father',
             'oath': 'The Last Oath', 'colossus': 'Marsh Colossus'}
    for style, name in names.items():
        for behavior in ('spam', 'guard', 'dodge', 'random', 'deflect', 'balanced', 'expert'):
            old, new = [by_key[(phase, style, behavior)] for phase in ('before', 'after')]
            wlt = lambda r: f"{r['wins']}/{r['losses']}/{r['timeouts']}"
            table.append(f"| {name} / {behavior} | {wlt(old)} | {wlt(new)} | {old['received']:.0f} → {new['received']:.0f} | {old['counters']:.1f} → {new['counters']:.1f} |")
    gates = []
    for style in ('father', 'oath', 'colossus'):
        spam = by_key[('after', style, 'spam')]
        balanced = by_key[('after', style, 'balanced')]
        passed = spam['wins'] / 20 < .20 and balanced['wins'] / 20 >= .80
        gates.append(f"- {names[style]}: spam {spam['wins']}/20 victories ({spam['timeouts']} timeouts); balanced {balanced['wins']}/20 victories ({balanced['timeouts']} timeouts). Provisional numerical target {'met' if passed else 'not met'}. Timeouts still limit conclusions.")
    report_text = '''# Anti-spam combat and screen-blood revision

Implemented 29 November 2026. Source revision only: neither APK was rebuilt. Mechanics are implemented; the final balance gate is **partially met**, with Last Oath's spam-victory target still unmet. This is a measured combat-state/AI update, not an art-production approval or a physical-phone performance claim.

## Confirmed causes

The inspected repository uses `scripts/fighter.gd`, `enemy_brain.gd`, `combat_rules.gd`, `combat_geometry.gd`, `combat_journal.gd`, `boss_movesets.gd`, `boss_move_catalog.gd`, `boss_move_sequence.gd`, `ai/enemy_controller.gd`, `ai/combat_perception.gd`, `ai/boss_weapon_controller.gd` and `ai/weapon_definitions.gd`.

1. An ordinary landed hit cleared the NPC's action and restarted its 300 ms reaction, including a second hit during that reaction. Repetition could suppress its next eligible decision or cancel the start of another attack.
2. The existing AI computed a counter opportunity after blocks/deflections, then its later incoming-attack rule could set offense false anyway. Counter intent was neither persistent nor tied to the actual successful deflection.
3. A fast basic can contact before the configured AI reaction delay plus its 50 ms sampling cadence. Merely increasing a random deflect percentage cannot fix this fairly. The defense needs to be maintained in advance or learn a visible prior rhythm.
4. Repetition history was bounded in count but did not expire with time. Buffering was already one slot, but repeated requests could replace it and refresh its lifetime. No duplicate damage owner or demonstrated recovery-timer bypass was found; existing serial deduplication stays intact.

Progression inspection found only vitality/posture upgrades (capped at ten levels, +25 HP / +20 posture each), not a permanent basic-damage upgrade multiplier. Their values were retained; the strategy comparison deliberately uses zero upgrades.

These findings do not establish that every campaign encounter was equally exploitable. Read the actual before/after outcomes below; the baseline already punished the tested spam policy in some encounters.

## Implemented initiative and defense

`CombatInitiative` is a reusable component owned by Fighter. Its bounded 12-entry, three-second attack memory consumes the AI's **delayed, visible observations**, not button state or future inputs. It tracks basic attack chains, cadence, direction repetition, unguarded time, failed attacks, and actual defensive outcomes. Recovery, flinch, posture-break and boss-channel punish windows do not add a spam pattern. A sustained strategy change or player deflection clears/decays adaptation.

- A real NPC perfect deflection grants a counter opportunity lasting at most 1.4 seconds. The existing reaction delay and action locks must expire before a counter can start.
- At the next eligible decision, this intent precedes another routine guard decision. Range, facing, line of sight, current weapon, phase, existing move cooldowns and existing special tickets still decide whether an attack can begin.
- Weapon switches and delayed named-move starts reserve the opportunity; commitment attaches to their actual first attack. Failed or interrupted preparation does not create an instant strike.
- One deflection-earned retaliation resists **basic-hit interruption during startup/contact only**. Oath retains that earned commitment across the windups in the same authored combination; its move generation prevents carrying protection into a later unearned move. It still takes full HP/posture pressure, has its original windup, and loses this resistance on recovery or when the player deflects it. The preceding parry and a brief weapon glint announce the commitment.
- After a hit or block, an eligible sword/spear humanoid prioritizes a finite real guard reset (850 ms after a hit, 450 ms after a block), instead of letting the pressure timer force another slow windup into incoming basics. Only an earned deflection counter overrides this reset. Recovery/action locks still apply. Hammer users retain their offensive rhythm instead of inheriting this sword-style reset.
- A player deflection drops that commitment and requests a short 450 ms decision-level yield. Existing named multi-contact sequences retain their authored timings; this is not a forced turn change or a cancellation of every boss combination.
- Humanoid guard attempts require facing the observed target. Reactive deflects keep the 180 ms contract and existing reaction delay. After at least three observed regular basics, an anticipatory guard may use their prior cadence. It opens a real, expiring guard window and can whiff when the rhythm changes; it never guarantees a parry.
- New counter choices continue through the original attack chooser and special tickets. The established 10–20% special-choice rhythm and phase pools are unchanged.
- Under established basic pressure, Last Oath favors an available short-startup melee exchange instead of beginning a long ranged charge at close range. When those exchanges are cooling down, it maintains guard. Its advanced cadence memory can also recognize repeated A/B attack rhythms. Neither changes an attack's contact time or reads the next input.

## Interruption and buffering policy

| State | Ordinary basic HP hit |
|---|---|
| Initial heavy tell | Interruptible before the first 180 ms of commitment have elapsed, except a hammer user visibly bracing after two recent flinches |
| Committed heavy/pounce, before contact | Full damage and posture; basic hit does not cancel the committed attack |
| Earned counter, before contact | Full damage and posture; one protected retaliation, visibly announced |
| Actual attack recovery | Remains interruptible and punishable |
| Already flinching | Damage/posture still apply; existing reaction timer is not restarted |
| Posture cap | Normal posture break takes precedence over the new heavy/counter resistance |
| Established perilous / boss channel | Retains the previously approved armor and recovery-reset behavior |
| Player | Existing hit reactions remain; no new heavy/counter interruption immunity |

The ordinary attack buffer retains the existing 260 ms acceptance window and 300 ms expiration, but holds one request without replacement or refresh. Invalid hit/locked/healing/floor states cannot fill it. No attack startup, contact, recovery, damage, posture value, heart, phase, progression, save or economy value was increased to achieve the result. `CombatRules` matches the pre-change SHA-256; move catalogs and weapon definitions remain unchanged.

## Enemy identities

| Family | Response |
|---|---|
| Katana | Sustained guard readiness, observed-rhythm deflects, earned sword/named counters and original delayed follow-ups |
| Hammer | Existing weapon startup/contact/recovery; pressure instead of a sword-style guard reset; after two recent flinches the next heavy windup braces with a weapon glint. Full HP/posture pressure still applies and recovery remains punishable. |
| Bow | Existing retreat shots, range checks, cooldown and close-range sword transition; switching respects action locks |
| Spear | Existing reach, advancing/retreating attacks, sweep/thrust profiles and Mikiri opportunities |
| Creatures | No humanoid guard/parry imitation; after two recent flinches, a real directional escape uses the existing dodge and collision rules, plus finite committed pounce/heavy windup and recovery vulnerability |

Existing per-enemy profiles still control reaction, recognition, accuracy, evasion and phase aggression. No global perfect-defense probability or new special-attack quota replaces them. Early enemies retain their slower, less accurate profile.

## Screen blood

`ScreenBlood` is a click-through Control placed behind HUD controls in single-player and the multiplayer local view. Actual HP damage pulses the edges; entering stagger adds a pulse and holds a lighter effect during stagger. It fades after the event. Density rises modestly from 12 to at most 18 edge stains as health falls, with a small opacity increase. The center remains unobstructed.

The overlay handles local damage signals and replicated HP/stagger/heart changes without adding damage RPCs. Binding a new actor samples its current health; subsequent local or replicated changes drive feedback. It owns one per-view cached 128×128 procedural RGBA stain texture and at most 18 quads, with no screen-copy shader or post-processing dependency. Pause and scene lifecycle follow the existing UI. Actual phone frame times remain unmeasured.

## Evaluation method

The final representative comparison contains **20 seeds × seven input policies × four encounters × before/after = 1,120 duels** at fixed 60 Hz, with a 160-second limit per duel. Policies are basic spam, continuous guard, repeated dodge, seeded random input, deflection-focused, balanced and expert. Every policy receives the same 1,000 HP, 800 posture, three hearts, unupgraded katana and temporary flask access. A policy may choose not to use its equipment. The balanced/expert policies use delayed observations and real command methods; they do not force hit outcomes. Earned deathblow opportunities use the existing heart owner without playing the execution cinematic.

This is a **controlled flat-arena duel benchmark**, not an automated completion test for every campaign map. Source character control rigs and standard fixture capsules are used; Dusk Father and Oath retain their move/weapon adapters. Campaign hazards, reinforcements, objectives and complete multi-creature encounter phases are not included. A separate one-seed, 12-second matrix covers all 54 campaign configurations plus four optional boss styles (406 short trials). The live-scene regression loads all 54 actual campaign stages and checks approach, attacks and weapon damage after objective completion. Neither substitutes for human/device difficulty testing.

The same harness runs against the original scripts in ignored `asset_staging/anti_spam/baseline_project` and the updated project. Original sources are preserved in `asset_staging/anti_spam/source-before.zip`. Only the benchmark's opt-in decorative-allocation switch is mirrored into the baseline effects helper. Both harnesses retain gameplay projectiles and explicitly step those effects on the same clock as Fighter. Ordinary gameplay and recordings leave that switch disabled.

Fixed simulation steps are batched only for throughput. An earlier exploratory harness advanced projectiles on the presentation clock; its results are **excluded**. Only `before-final-*`, `after-final-*` and the merged worker data are final evidence. Six independent seed partitions are merged with uniqueness/count checks. Last Oath's final selection/cadence change and Colossus's hammer-specific correction were each retested in a separate 20-seed stratum, replacing earlier candidate rows; other representative styles do not enter those branches. The final 406-trial matrix is a fresh run of the complete final rules. Optional resume skips completed identical configurations without changing their seed.

W/L/T below means victories / defeats / timeouts out of 20. A timeout is not a victory. Victory time is calculated only for actual victories. Raw JSON also records damage, peak posture, deflections, counter attempts/outcomes, hit-stun time, eligible decision ticks, posture breaks and attack selection frequencies. Counter attempts use the same observable definition in both versions: an attack starting within 900 ms after the enemy's successful deflection. Counter outcomes cover emitted contact results. Journals are bounded rolling game journals, not entire-fight transcripts.

'''
    report_text += '\n'.join(table) + '\n\n## Provisional benchmark\n\n'
    report_text += '\n'.join(gates)
    report_text += '''

The earlier 100-second Oath experiment had no spam victories because all spam trials timed out; a longer three-seed probe then exposed two spam victories. That candidate was revised with defensive-reset priority and earned-combination commitment before this final comparison.

These are bot-policy outcomes, not a guarantee of human success or a final difficulty certification. The full raw data and interactive tables expose remaining timeouts rather than treating them as proof that spam has been solved.

Last Oath's final result is 6/20 spam victories (30%), 13 defeats and one timeout, versus 20/20 balanced victories. This is a substantial advantage for disciplined play but **misses the provisional below-20% spam target**. Further tuning is required before declaring the entire balance milestone approved. A narrowly scoped next numerical experiment would be Last Oath's deflect-accuracy profile 0.60 → 0.70, retaining its reaction delay and the 180 ms deflect contract. That proposal is not applied: the brief requests measured AI/state corrections before proposing numerical balance changes. No HP/damage/attack-speed increase is proposed.

## Evidence and remaining work

- [Interactive comparison, screenshots and both videos](docs/anti_spam_evidence/index.html)
- [Measured summary](docs/anti_spam_evidence/summary.json), [before raw trials](docs/anti_spam_evidence/before-final-representative.json), [after raw trials](docs/anti_spam_evidence/after-final-representative.json), [short coverage matrix](docs/anti_spam_evidence/after-final-all.json)
- [Unchanged shared combat values and authored timing definitions: source hashes](docs/anti_spam_evidence/source-manifest.json)
- [Before rolling journals](docs/anti_spam_evidence/before-final-representative-journals.json), [after rolling journals](docs/anti_spam_evidence/after-final-representative-journals.json)
- Normal-speed Godot GL Compatibility movies show Dusk Father with identical initial seed/equipment: 15 seconds of spam followed by 15 seconds of balanced input, in each version. The exported video replaces the diagnostic band with consistent input-policy labels. Combat pixels and audio below it are unaltered. Use JSON for statistics.
- Blood screenshots are explicitly controlled UI review cases: clear view, a hit leaving 90% HP, a hit leaving 15% HP, and stagger. They are actual in-engine HUD captures, not benchmark victories.
- Targeted 30/60/120 Hz tests cover nonrefreshing flinch, heavy tell/recovery vulnerability, posture breaks, earned retaliation, deflection yield, buffer bounds and blood fade/density. Existing AI, named boss rhythm/special-budget, network actions/compatibility, perk/save/stock, sweep counter, Father capture, Dragon Flash and 54-stage regressions remain covered by the supplied logs.

New network compatibility ID: `mortal-blade-initiative-22`; fingerprint `e5ef96b8378e15538cf065b98e68d123db01885236d17b9b1a04da521af06721`. Input/RPC ownership is retained. Updated rules require matching builds on both peers. No new NPC authority is introduced in practice PvP.

Known limitations: full campaign difficulty with hazards/adds; optional multi-creature complete fights; human reaction/readability tests; physical low-end Android frame time, memory and thermal testing; long-fight timeout and upgraded-loadout follow-up; and actual APK rebuilds remain pending. The current anti-spam policy remains tunable without increasing shared damage or attack speed. Do not describe all difficulty acceptance criteria as certified from the short style matrix or the movie capture.

Both baseline and updated movie-capture processes report the same eight ObjectDB/four-resource cleanup warnings at shutdown. Their cause remains undiagnosed; this is not evidence of leak-free Android play. The isolated baseline also reports asset UID fallbacks to valid text paths; its headless simulation continues without missing-resource or script errors. The source project and actual GL HUD captures resolve their imported resources normally.
'''
    (ROOT / 'ANTI_SPAM_COMBAT.md').write_text(report_text, encoding='utf-8')
    payload = json.dumps(rows).replace('</', '<\\/')
    html = '''<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Mortal Blade combat comparison</title>
<style>body{margin:0;background:#111619;color:#eee9df;font:16px/1.5 system-ui}main{max-width:1200px;margin:auto;padding:28px}h1,h2{color:#e8c48a}a{color:#e8c48a}video,img{width:100%;border:1px solid #455051;border-radius:6px}.grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%,320px),1fr));gap:22px}figure{margin:0}figcaption{padding:8px 0;color:#bac6c8}table{width:100%;border-collapse:collapse;font-size:14px}td,th{text-align:left;padding:9px;border-bottom:1px solid #394345}select{padding:10px;background:#232d32;color:white;font:inherit;border-radius:4px}section{margin:32px 0}.scroll{overflow:auto}.bar{height:8px;background:#424d54;min-width:100px}.bar i{display:block;height:100%;background:#d8aa65}.note{color:#b8c6cb}</style><main>
<h1>Mortal Blade — combat initiative and blood feedback</h1><p>Actual Godot GL Compatibility footage and measured fixed-step duel results. Source update, 29 November 2026.</p><p><a href="../../ANTI_SPAM_COMBAT.md">Full implementation, method and limitations</a> · <a href="summary.json">Summary JSON</a> · <a href="after-final-all.json">58-configuration short matrix</a></p>
<section><h2>Measured before/after comparison</h2><p>20 identical seeds per policy per encounter; three hearts, no upgrades; 160-second cap. W/L/T = victories / defeats / timeouts. Controlled flat-arena duels; hazards and encounter objectives excluded. Timed-out fights do not count as victories.</p><label>Input policy <select id="policy"><option value="spam">Basic attack spam</option><option value="guard">Continuous guard</option><option value="dodge">Repeated dodge</option><option value="random">Random inputs</option><option value="deflect">Deflection focused</option><option value="balanced">Balanced</option><option value="expert">Expert</option></select></label><div class="scroll"><table><thead><tr><th>Encounter</th><th>Version</th><th>W/L/T</th><th>Victory rate</th><th>Mean HP received</th><th>Mean HP dealt</th><th>Enemy counters</th><th>Enemy hit-stun (s)</th></tr></thead><tbody id="results"></tbody></table></div></section>
<section><h2>Matched Dusk Father gameplay — normal playback speed</h2><p>Each 30-second movie: spam for 15 seconds, then balanced input for 15 seconds, with matching initial seed and equipment. Scripted real inputs; no forced hit results. Offline capture is not an Android benchmark. Labels replace the diagnostic band; JSON is the statistical record.</p><div class="grid"><figure><video controls preload="metadata" src="before-gameplay.mp4"></video><figcaption>Before AI revision.</figcaption></figure><figure><video controls preload="metadata" src="after-gameplay.mp4"></video><figcaption>After AI revision.</figcaption></figure></div></section>
<section><h2>Screen blood — controlled HUD cases</h2><p>Actual in-engine captures. Edge stains fade after damage, pulse during stagger, and become slightly denser with lower HP. Center and controls remain clear.</p><div class="grid">'''
    for name, title in [('clear', 'Clear view'), ('high-health-hit', '90% HP after damage'), ('low-health-hit', '15% HP after damage'), ('stagger', 'Stagger feedback')]:
        html += f'<figure><a href="blood-{name}.png"><img src="blood-{name}.png" alt="{title}"></a><figcaption>{title}</figcaption></figure>'
    html += '''</div></section><p class="note">All 54 actual campaign scenes also pass approach/attack/contact regression checks. Short single-seed configuration coverage is not a complete campaign playthrough or a final balance certification. Physical phone testing and APK rebuilds remain pending.</p></main><script>const data=PAYLOAD;const names={novice:'Gate Swordsman',father:'Dusk Father',oath:'The Last Oath',colossus:'Marsh Colossus'};function render(){let policy=document.querySelector('#policy').value;document.querySelector('#results').innerHTML=data.filter(r=>r.behavior===policy).sort((a,b)=>Object.keys(names).indexOf(a.style)-Object.keys(names).indexOf(b.style)||b.phase.localeCompare(a.phase)).map(r=>`<tr><td>${names[r.style]}</td><td>${r.phase}</td><td>${r.wins}/${r.losses}/${r.timeouts}</td><td>${Math.round(r.wins/r.n*100)}%<div class="bar"><i style="width:${r.wins/r.n*100}%"></i></div></td><td>${r.received.toFixed(0)}</td><td>${r.dealt.toFixed(0)}</td><td>${r.counters.toFixed(1)}</td><td>${r.hit_stun.toFixed(2)}</td></tr>`).join('')}document.querySelector('#policy').addEventListener('change',render);render();</script></html>'''
    (OUT / 'index.html').write_text(html.replace('PAYLOAD', payload), encoding='utf-8')


def package():
    for name in ('core', 'ai-regression', 'boss-regression', 'network', 'compatibility',
                 'peril-recovery', 'followup', 'peril', 'skills', 'levels'):
        source = ROOT / f'builds/validation/anti-spam-{name}.log'
        raw = source.read_bytes()
        text = raw.decode('utf-16') if raw.startswith((b'\xff\xfe', b'\xfe\xff')) else raw.decode('utf-8', errors='replace')
        assert 'PASS' in text and not any(word in text for word in ('SCRIPT ERROR', 'Assertion failed')), name
        (OUT / f'test-{name}.log').write_text(text, encoding='utf-8')
    zip_path = ROOT / 'MortalBlade-AntiSpam-Evidence.zip'
    with zipfile.ZipFile(zip_path, 'w', zipfile.ZIP_DEFLATED) as archive:
        archive.write(ROOT / 'ANTI_SPAM_COMBAT.md', 'ANTI_SPAM_COMBAT.md')
        for p in OUT.iterdir():
            if p.name.startswith(('blood-', 'test-')) or p.name in ('index.html', 'summary.json', 'source-manifest.json', 'before-gameplay.mp4', 'after-gameplay.mp4') or p.name.startswith(('before-final-', 'after-final-')):
                if p.is_file() and p.suffix != '.import': archive.write(p, 'docs/anti_spam_evidence/' + p.name)
        changed_scripts = ('scripts/ai/combat_initiative.gd', 'scripts/screen_blood.gd',
                           'scripts/fighter.gd', 'scripts/ai/enemy_controller.gd',
                           'scripts/ai/combat_perception.gd', 'scripts/boss_move_sequence.gd',
                           'scripts/main.gd', 'scripts/network_practice_view.gd',
                           'scripts/network_manager.gd', 'scripts/combat_effects.gd')
        patch = []
        with zipfile.ZipFile(ROOT / 'asset_staging/anti_spam/source-before.zip') as original:
            entries = {n.replace('\\', '/'): n for n in original.namelist()}
            for name in changed_scripts:
                after = (ROOT / name).read_text(encoding='utf-8-sig').splitlines(keepends=True)
                before = original.read(entries[name]).decode('utf-8-sig').replace('\r\n', '\n').splitlines(keepends=True) if name in entries else []
                patch.extend(difflib.unified_diff(before, after, fromfile='a/'+name if name in entries else '/dev/null', tofile='b/'+name))
                archive.write(ROOT / name, name)
        archive.writestr('review/combat-changes.patch', ''.join(patch))
        for p in (ROOT/'tests/anti_spam_smoke.gd',
                  ROOT/'tests/combat_behavior_pilot.gd',
                  ROOT/'tools/evaluate_anti_spam.gd', ROOT/'tools/review_anti_spam.gd',
                  ROOT/'tools/review_screen_blood.gd', Path(__file__)):
            archive.write(p, str(p.relative_to(ROOT)))
    print('Wrote report, gallery and', zip_path.name)


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--videos', action='store_true')
    args = parser.parse_args()
    if args.videos:
        videos()
    else:
        merge()
        report(summarize())
        package()
