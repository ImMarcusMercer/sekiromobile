"""Isolated code snapshot; read-only asset/import junctions avoid duplicating GBs.

The original source-before.zip wins over current scripts. Current newly added
classes remain available to Godot's class cache, but baseline code calls none.
Only review evidence outputs are shared. No main-project files are restored.
"""
from pathlib import Path
import zipfile,shutil,subprocess
ROOT=Path(__file__).resolve().parents[1]
DEST=ROOT/'asset_staging/combat_polish/baseline_project'
DEST.mkdir(parents=True,exist_ok=True)
for folder in ['scripts','tests','tools']:
 shutil.copytree(ROOT/folder,DEST/folder,dirs_exist_ok=True,ignore=shutil.ignore_patterns('__pycache__'))
with zipfile.ZipFile(ROOT/'asset_staging/combat_polish/source-before.zip') as z:
 for name in z.namelist():
  if name.startswith(('scripts/','tests/')):z.extract(name,DEST)
for name in ['project.godot','icon.svg']:
 if (ROOT/name).exists():shutil.copy2(ROOT/name,DEST/name)
def junction(name,target):
 p=DEST/name;p.parent.mkdir(parents=True,exist_ok=True)
 if not p.exists():subprocess.run(['cmd','/c','mklink','/J',str(p),str(target)],check=True,capture_output=True)
for name in ['assets','scenes','docs','addons']:
 if (ROOT/name).exists():junction(name,ROOT/name)
cache=DEST/'.godot';cache.mkdir(exist_ok=True)
for p in (ROOT/'.godot').glob('*'):
 if p.is_file():shutil.copy2(p,cache/p.name)
junction('.godot/imported',ROOT/'.godot/imported')
print(DEST)
