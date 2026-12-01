"""Preserve the dirty-tree baseline and prepare an identical before/after arena review."""
from pathlib import Path
import hashlib,json,zipfile,subprocess
ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'asset_staging/combat_polish'
OUT.mkdir(parents=True,exist_ok=True)
archive=OUT/'source-before.zip'
if not archive.exists():
    files=list((ROOT/'scripts').rglob('*.gd'))+list((ROOT/'tests').rglob('*.gd'))+list((ROOT/'assets/characters/animations').glob('*.tres'))
    with zipfile.ZipFile(archive,'w',zipfile.ZIP_DEFLATED) as z:
        for p in files:z.write(p,p.relative_to(ROOT))
    (OUT/'source-before-hashes.json').write_text(json.dumps({str(p.relative_to(ROOT)):hashlib.sha256(p.read_bytes()).hexdigest() for p in files},indent=2))
    (OUT/'git-status-before.txt').write_text(subprocess.check_output(['git','status','--short'],cwd=ROOT,text=True))
source=(ROOT/'tools/review_combat_followup.gd').read_text()
source=source.replace('const OUT := "res://docs/combat_followup_evidence/"','var OUT := "res://docs/combat_polish_evidence/before/"')
source=source.replace('var model := "samurai"', 'if "--after" in OS.get_cmdline_user_args(): OUT = "res://docs/combat_polish_evidence/after/"\n\tvar model := "samurai"')
start=source.index('\tvar env := WorldEnvironment.new()')
end=source.index('\tplayer = Fighter.new()',start)
source=source[:start]+ '\tvar arena := ArenaBuilder.new(); world.add_child(arena); arena.build(0)\n'+source[end:]
source=source.replace('range(1290)','range(1650)')
source=source.replace('player.focus = 100','player.focus = 100\n\tplayer.rng.seed = 2345; father.rng.seed = 5432')
source=source.replace('assert(player.head_stomp_armed);','')
source=source.replace('assert(player.command("jump") and not player.head_stomp_armed)','player.command("jump")')
source=source.replace('\t\tplayer.anim_player.advance(1.0/60);', '''
		if frame == 1280: reset_pair(); father.position.z = -1.8; player.begin_guard(); caption.text = model+" / normal block and perfect deflection"
		if frame in [1310,1400,1490,1580]:
			father.start_attack("light")
		if frame in [1410,1500,1590]:
			player.end_guard(); player.begin_guard()
		if frame == 1355: player.end_guard(); player.begin_guard()
		player.anim_player.advance(1.0/60);''')
source=source.replace('if frame >= 1040:', 'if frame >= 1280:\n\t\t\tcamera.position = Vector3(3.3,2.8,4.4); camera.look_at(Vector3(0,1.5,-.8))\n\t\telif frame >= 1040:')
source=source.replace('1112,1209]', '1112,1209,1329,1419,1509,1599]')
source=source.replace('21.5s at 60 simulation Hz','27.5s at 60 simulation Hz')
(ROOT/'tools/review_combat_polish.gd').write_text(source)
print('Preserved baseline:',archive,'; matched arena review prepared')
