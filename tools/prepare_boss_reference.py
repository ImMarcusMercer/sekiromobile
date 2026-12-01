"""Snapshot the current dirty tree before the two-boss reference revision."""
from pathlib import Path
import hashlib, json, zipfile, shutil, subprocess
root = Path(__file__).resolve().parents[1]
out = root/'asset_staging/boss_reference_implementation'
out.mkdir(parents=True, exist_ok=True)
archive = out/'source-before.zip'
if not archive.exists():
    files = [root/'project.godot', root/'ISSHIN.md']
    for folder, pattern in [('scripts','*.gd'),('tests','*.gd'),('tools','*.gd'),('assets/characters/animations','*'),('assets/ai/profiles','*.tres')]:
        files += [p for p in (root/folder).rglob(pattern) if p.is_file()]
    with zipfile.ZipFile(archive,'w',zipfile.ZIP_DEFLATED) as z:
        for p in files: z.write(p,p.relative_to(root))
    (out/'source-before-hashes.json').write_text(json.dumps({str(p.relative_to(root)):hashlib.sha256(p.read_bytes()).hexdigest() for p in files},indent=2))
    (out/'git-status-before.txt').write_text(subprocess.check_output(['git','status','--short'],cwd=root,text=True))
dest = out/'baseline_project'; dest.mkdir(exist_ok=True)
for name in ['scripts','tests','tools']:
    shutil.copytree(root/name,dest/name,dirs_exist_ok=True)
with zipfile.ZipFile(archive) as z:
    for name in z.namelist():
        if name.startswith(('scripts/','tests/','tools/','assets/characters/animations/')) or name=='project.godot':
            z.extract(name,dest)
if (root/'icon.svg').exists(): shutil.copy2(root/'icon.svg',dest/'icon.svg')
def link_tree(source,target):
    target.mkdir(parents=True,exist_ok=True)
    for p in source.iterdir():
        q=target/p.name
        if q.exists():
            if p.is_dir(): link_tree(p,q)
            continue
        if p.is_dir(): subprocess.run(['cmd','/c','mklink','/J',str(q),str(p)],check=True,capture_output=True)
        else: shutil.copy2(p,q)
for name in ['assets','scenes','docs','addons','.godot']:
    if (root/name).exists(): link_tree(root/name,dest/name)
print('Preserved source backup and isolated baseline:',out)
