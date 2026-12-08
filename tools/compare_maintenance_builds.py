"""Compare decompressed packaged Godot resources across maintenance builds."""
import hashlib
import json
from pathlib import Path
import zipfile

OUT = Path(__file__).resolve().parents[1] / 'builds/android'

def resources(path):
    with zipfile.ZipFile(path) as archive:
        result = {}
        for entry in archive.infolist():
            name = entry.filename
            if entry.is_dir():
                continue
            if name.startswith('assets/'):
                logical = name[len('assets/'):]
            elif '/assets/' in name:
                logical = name.split('/assets/', 1)[1]
            else:
                continue
            with archive.open(entry) as stream:
                result[logical] = hashlib.file_digest(stream, 'sha256').hexdigest()
        return result

if __name__ == '__main__':
    reports = []
    for before, after in [
        ('MortalBlade-BossTest-before-1.10.1.apk', 'MortalBlade-BossTest.apk'),
        ('MortalBlade-1.10.0.aab', 'MortalBlade-1.10.1.aab'),
    ]:
        old, new = resources(OUT / before), resources(OUT / after)
        reports.append(dict(before=before, after=after, before_count=len(old), after_count=len(new),
                            added=sorted(new.keys() - old.keys()), removed=sorted(old.keys() - new.keys()),
                            changed=sorted(k for k in old.keys() & new.keys() if old[k] != new[k])))
    (OUT / 'MortalBlade-1.10.1-resource-comparison.json').write_text(json.dumps(reports, indent=2))
    print(json.dumps(reports, indent=2))
