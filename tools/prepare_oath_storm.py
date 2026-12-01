from pathlib import Path
import zipfile,json,hashlib
root=Path(__file__).resolve().parents[1]
out=root/'asset_staging/oath_storm_gun';out.mkdir(parents=True,exist_ok=True)
archive=out/'source-before.zip'
if not archive.exists():
    files=[p for folder,pattern in [('scripts','*.gd'),('assets/characters/animations','*'),('tests','*.gd')] for p in (root/folder).rglob(pattern) if p.is_file()]
    with zipfile.ZipFile(archive,'w',zipfile.ZIP_DEFLATED) as z:
        for p in files:z.write(p,p.relative_to(root))
    (out/'source-before-hashes.json').write_text(json.dumps({str(p.relative_to(root)):hashlib.sha256(p.read_bytes()).hexdigest() for p in files},indent=2))
print('Preserved current source/animation baseline:',archive)
