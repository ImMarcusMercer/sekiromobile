"""Build a local evidence gallery, exact baseline diff and small-cohort summary."""
from pathlib import Path
import hashlib,json,zipfile,shutil,statistics,html
ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'docs/boss_pressure_evidence'; OUT.mkdir(parents=True,exist_ok=True)
STAGING=ROOT/'asset_staging/boss_reference_implementation'
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
z=zipfile.ZipFile(STAGING/'source-before.zip')
changed=[]
for name in z.namelist():
    p=ROOT/name
    if p.exists() and hashlib.sha256(z.read(name)).hexdigest()!=sha(p):changed.append(name)
shared_unchanged=z.read('scripts/combat_rules.gd')==(ROOT/'scripts/combat_rules.gd').read_bytes()
assert shared_unchanged
summary=[]
for style in ['father','oath']:
    for phase in ['before','after']:
        prefix='reference-final-oath' if style=='oath' and phase=='after' else f'reference-{phase}-{style}'
        source=ROOT/f'docs/anti_spam_evidence/{prefix}-representative.json'
        data=json.loads(source.read_text())
        shutil.copy2(source,OUT/f'{phase}-{style}-trials.json')
        for policy in ['spam','deflect','balanced']:
            rows=[r for r in data['rows'] if r['behavior']==policy]
            summary.append({'boss':style,'revision':phase,'policy':policy,'trials':len(rows),
                'player_wins':sum(r['win'] for r in rows),'player_losses':sum(r['lost'] for r in rows),
                'timeouts':sum(not r['win'] and not r['lost'] for r in rows),
                'median_seconds':round(statistics.median(r['seconds'] for r in rows),2)})
logs=OUT/'logs';logs.mkdir(exist_ok=True)
for name in ['final-pressure-smoke.log','deformation-weight-transfer-final.log','catalog-final.log','network.log','one-mind-current-window.log','authority.log','anti-spam-final.log','isolated-rhythm.log','before-mikiri-regression.log','mikiri-regression.log','final-recording.log','final-phase-recording.log']:
    if (STAGING/name).exists():shutil.copy2(STAGING/name,logs/name)
authored=[ROOT/'tools/asset_pipeline/build_boss_reference_motion.py',ROOT/'art_sources/boss_reference/boss_reference_controls.blend',ROOT/'assets/characters/animations/boss_reference_motion.json',ROOT/'assets/characters/animations/boss_reference_motion.tres',ROOT/'assets/characters/animations/oath_choreography.tres']
manifest={'date':'2026-11-29','scope':['Dusk Father','The Last Oath'],
    'source_backup':'asset_staging/boss_reference_implementation/source-before.zip',
    'changed_baseline_files':changed,'shared_attack_rules_byte_identical':shared_unchanged,
    'authored_sources':{str(p.relative_to(ROOT)).replace('\\','/'):sha(p) for p in authored},
    'reference_videos':{str(p.relative_to(ROOT)).replace('\\','/'):sha(p) for p in (ROOT/'docs/Video References').glob('*.mp4') if p.name.startswith(('Owl_Father','Sword_Saint'))},
    'provenance':'Original locally authored controls and effects. Owner-provided footage used as visual reference only. No source animation, model or texture extracted; no third-party upload or Tripo call.',
    'tools':{'blender':'4.2.3 LTS, local background CLI','blender_mcp':'listed; connection to 127.0.0.1:9876 failed','godot':'4.7.2 GL Compatibility / Intel Iris Xe'},
    'capture':'Fixed-step 60Hz offline MovieWriter; normal-speed playback. Encoding/render times are not real-time Android benchmarks.',
    'device_validation':'PENDING: named physical device frame time, memory and thermals',
    'recordings':{name:{'sha256':sha(OUT/name),'bytes':(OUT/name).stat().st_size} for name in ['before.mp4','after.mp4','phases.mp4'] if (OUT/name).exists()},
    'known_limitations':['Five seeds per policy; not a guarantee against all spam policies.','Last Oath: one spam victory and one balanced timeout in five final trials.','Existing combat_revision_smoke Samurai-player grip assertion fails on both baseline and updated builds.','Palm checks do not prove finger/cloth/mesh collision perfection. No production-art milestone approval.'],
    'cohort':summary}
(OUT/'manifest.json').write_text(json.dumps(manifest,indent=2))
followup=ROOT/'docs/anti_spam_evidence/reference-extended-oath-representative.json'
if followup.exists():shutil.copy2(followup,OUT/'oath-balanced-timeout-followup.json')
rows=''.join('<tr>'+''.join(f'<td>{html.escape(str(row[k]))}</td>' for k in ['boss','revision','policy','trials','player_wins','player_losses','timeouts','median_seconds'])+'</tr>' for row in summary)
pairs=''.join(f'<article><h3>{title}</h3><div class="pair"><figure><img src="before-{segment}-360.png"><figcaption>Before, 6s into segment</figcaption></figure><figure><img src="after-{segment}-360.png"><figcaption>After, same seed and inputs; combat outcomes may diverge</figcaption></figure></div></article>' for segment,title in [(0,'Dusk Father — repeated basic attacks'),(1,'Dusk Father — balanced play'),(2,'Last Oath — sword'),(3,'Last Oath — second-life mixed weapons'),(4,'Last Oath — final-life mixed weapons')])
page='''<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Mortal Blade — two-boss reference implementation</title>
<style>body{margin:0;background:#10151a;color:#e6ebee;font:16px/1.6 system-ui}main{max-width:1250px;margin:auto;padding:28px}h1,h2,h3{line-height:1.2;color:#ead1a0}a{color:#a7d5f5}.pair{display:grid;grid-template-columns:1fr 1fr;gap:20px}video,img{width:100%;background:#080b0d}figure{margin:0}figcaption,.note{color:#b1bec6;font-size:14px}button{background:#30414d;color:white;border:1px solid #8799a7;padding:10px 16px;margin:4px;border-radius:4px}article{margin:30px 0}table{border-collapse:collapse;width:100%;font-size:14px}td,th{padding:7px;border-bottom:1px solid #35424b;text-align:left}.scroll{overflow:auto}.callout{background:#23313a;padding:18px;border-left:4px solid #caa56e}@media(max-width:750px){.pair{grid-template-columns:1fr}}</style>
<main><h1>Mortal Blade — Dusk Father &amp; The Last Oath</h1><p>Original choreography, purposeful spacing, health-dependent posture retention and three-life Last Oath escalation. Other bosses and normal enemies keep their combat behavior.</p>
<div class="callout">Actual Godot GL Compatibility captures. Fixed-step recordings play at normal simulation speed; they are <strong>not physical Android benchmarks</strong>. Existing live models are retained. This is not a production-art approval.</div>
<h2>Matched 50-second gameplay comparison</h2><p>Same initial positions, seeds, player equipment and input policies. Five 10-second chapters. Changes in movement and decisions naturally cause later exchanges to diverge.</p>
<button onclick="seek(0)">Dusk / spam</button><button onclick="seek(10)">Dusk / balanced</button><button onclick="seek(20)">Oath / sword</button><button onclick="seek(30)">Oath / mixed</button><button onclick="seek(40)">Oath / final life</button><button onclick="playBoth()">Play both at 1×</button><button onclick="document.querySelectorAll('video').forEach(v=>v.pause())">Pause</button>
<div class="pair"><figure><video id="before" poster="before-0-360.png" src="before.mp4" controls muted preload="metadata"></video><figcaption>Before — preserved pre-revision source snapshot.</figcaption></figure><figure><video id="after" poster="after-0-360.png" src="after.mp4" controls muted preload="metadata"></video><figcaption>After — updated choreography and pressure.</figcaption></figure></div>
<h2>Actual phase transitions</h2><p>Scripted demonstration using the real heart-loss and sequence paths: sword → spear equipment transition → mixed sequence → storm awakening → lightning at full final-life health. This is separate from autonomous AI balance trials.</p><video poster="phase-580.png" src="phases.mp4" controls muted preload="metadata"></video>
<h2>Five-seed combat comparison</h2><p>Player outcomes, 160-second limit, isolated flat duel at 60Hz. A timeout is not a defeat. Small deterministic cohorts cannot prove an encounter is universally resistant to spam.</p><div class="scroll"><table><thead><tr><th>Boss</th><th>Revision</th><th>Policy</th><th>Trials</th><th>Wins</th><th>Losses</th><th>Timeouts</th><th>Median seconds</th></tr></thead><tbody>ROWS</tbody></table></div>
<h2>Matched images</h2>PAIRS
<h2>Checks and limitations</h2><p>30/60/120Hz phase, movement and scope checks; 92 named-move lifecycles; combat authority; network compatibility; anti-spam regressions; One Mind dodge plus six guarded flurry contacts. Deformation sampling covers 924 poses. Dusk's imported palm alignment and a moving-root support-foot test are measured separately in <a href="deformation.json">deformation.json</a>.</p>
<p>The existing Samurai-player grip assertion in combat_revision_smoke fails on both baseline and updated builds. Both logs are retained; it remains unresolved. Finger/cloth intersections and physical-device performance still require review. No new character mesh or third-party animation was promoted.</p>
<p><a href="manifest.json">Hashes, source provenance and exact baseline diff</a> · <a href="../BOSS_REFERENCE_IMPLEMENTATION.md">Implementation report</a> · <a href="../BOSS_GAMEPLAY_REFERENCE_FINDINGS.md">Reference findings</a></p></main>
<script>function seek(t){for(const v of [before,after]){v.currentTime=t;v.pause()}}function playBoth(){after.currentTime=before.currentTime;for(const v of [before,after]){v.playbackRate=1;v.play()}}</script></html>'''
(OUT/'index.html').write_text(page.replace('ROWS',rows).replace('PAIRS',pairs),encoding='utf-8')
print(json.dumps(summary,indent=2))
print('PASS shared CombatRules unchanged; authored provenance, source hashes and gallery written')
