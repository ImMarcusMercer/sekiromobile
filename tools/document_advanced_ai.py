"""Collect real engine evidence and build a portable local comparison page."""
from pathlib import Path
from collections import Counter
import json, re, html, shutil

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'docs/ai_evidence'
LOGS = ROOT / 'art_source/boss_integration_runtime'
OUT.mkdir(parents=True, exist_ok=True)
checks = {}
def read_log(path):
    if not path.exists(): return ''
    data=path.read_bytes()
    return data.decode('utf-16' if data.startswith((b'\xff\xfe',b'\xfe\xff')) else 'utf-8-sig',errors='replace')

for name in ['advanced_ai_checks', 'weapon_checks', 'pilot_checks', 'resize_checks',
             'branding_checks', 'guard_ui_checks', 'menu_checks', 'mortal_visual_checks', 'phone_feedback_checks', 'peril_checks', 'impact_checks', 'phone_hud_checks', 'checks']:
    source = LOGS / (name + '.log')
    text = read_log(source)
    checks[name] = 'PASS' if 'PASS' in text and not re.search(r'SCRIPT ERROR:|ERROR:', text) else 'FAIL / INCOMPLETE'
    (OUT / (name + '.txt')).write_text(text, encoding='utf-8')
for source in (ROOT/'docs/isshin/test_logs').glob('*.txt'):
    text = read_log(source)
    checks[source.stem] = 'PASS' if 'PASS' in text and not re.search(r'SCRIPT ERROR:|ERROR:', text) else 'FAIL / INCOMPLETE'
    shutil.copyfile(source, OUT/source.name)
defense = json.loads((OUT/'defense-trials.json').read_text())
summary = {'engine':'Godot 4.7.2 GL Compatibility', 'checks':checks,
           'defense_trial_contacts':dict(Counter(defense['outcomes'])),
           'phone_performance':'UNTESTED', 'animation_status':'PROTOTYPE',
           'movies':'Fixed 30FPS, normal simulation time; not a device benchmark'}
(OUT/'checks.json').write_text(json.dumps(summary, indent=2),encoding='utf-8')
cards=''
for name,label in [('phone-hud-last_oath','Current minimal HUD and kanji'),('phone-hud-twin_beasts','Current second wave using first wolf'),('mortal-blade-menu','Official Mortal Blade branding'),('button-resizing','Per-button resize preview'),
                   ('hammer-anticipation','Hammer anticipation'),('hammer-contact','Hammer authored contact'),
                   ('bow-anticipation','Bow drawing'),('bow-contact','Bow release'),
                   ('spear-anticipation','Spear windup'),('spear-contact','Spear authored contact')]:
    cards+=f'<figure><a href="{name}.png"><img src="{name}.png" loading="lazy" alt="{label}"></a><figcaption>{label} — actual Godot viewport</figcaption></figure>'
rows=''.join(f'<tr><td><a href="{html.escape(name)}.txt">{html.escape(name)}</a></td><td>{status}</td></tr>' for name,status in checks.items())
page='''<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Mortal Blade — AI and weapon evidence</title><style>
body{margin:0;background:#100f13;color:#e9dfc9;font:16px/1.6 system-ui,sans-serif}main{max-width:1200px;margin:auto;padding:36px 24px}h1{font:42px Georgia,serif;margin:0}h2{margin-top:40px}a{color:#eab077}p{max-width:900px}.lead{border-left:4px solid #a9232f;padding-left:20px}.grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(320px,1fr));gap:20px}figure{margin:0;background:#1b191d;border:1px solid #4b3636}img,video{width:100%;display:block}figcaption{padding:12px}video{background:#000}table{border-collapse:collapse;width:100%}td,th{text-align:left;padding:9px 14px;border-bottom:1px solid #453738}code{color:#eab077}.note{color:#bcb1a1}nav a{margin-right:20px}
</style><main><h1>Mortal Blade</h1><p><strong>Current phone revision:</strong> Black Wolf removed from runtime/builds; both Twin Beasts waves use the first wolf. <a href="../../PHONE_FEEDBACK_UPDATE.md">Changes and phone observations</a>. Images/videos below were captured before the HUD reduction.</p><p class="lead">Advanced combat AI, per-control resizing and weapon pilot evidence. Actual Godot 4.7.2 / GL Compatibility captures. Weapon art and animations remain prototypes; low-end Android performance is untested.</p>
<nav><a href="../../enemy_AI.md">AI architecture</a><a href="../../AI_BALANCING.md">Tuning</a><a href="../../BOSS_WEAPONS.md">Weapons</a><a href="../../AI_TEST_RESULTS.md">Results and limits</a><a href="../../builds/android/MortalBlade-BossTest.apk">Boss Test APK</a></nav>
<h2>Normal-speed encounter recording</h2><video controls preload="metadata" src="combat.mp4"></video><p>60 simulated seconds: Gate Warden, Marsh Colossus, Storm Heir, Bridge Guardian and Last Oath. Fixed 30 FPS MovieWriter, recorded slower than real time. Native imported models, ordinary gameplay stats, AI debug overlay. <a href="combat.json">Encounter journal</a>.</p>
<h2>Defensive trials</h2><video controls preload="metadata" src="defense-trials.mp4"></video><p>Sixteen controlled heavy-attack trials, 22.4 simulated seconds. HP/posture/positions reset between trials; pressure deadline deferred to observe imperfect defense. Real block/deflect/hit results, ordinary attack startup and damage. <a href="defense-trials.json">Raw outcomes</a>.</p>
<h2>In-engine views</h2><div class="grid">CARDS</div>
<h2>Verification logs</h2><table><tr><th>Suite</th><th>Result</th></tr>ROWS</table>
<p class="note">Last Oath retains its existing sword/polearm timeline and proxy. The blocked Shogun source was not used. Procedural hammer/bow/spear visuals are original placeholders; fingers, shoulder weights, full-body momentum, stowing and foot plants still require animation/art work. This page is evidence of gameplay implementation, not production art approval.</p></main></html>'''
(OUT/'index.html').write_text(page.replace('CARDS',cards).replace('ROWS',rows),encoding='utf-8')
print(json.dumps(summary,indent=2))
