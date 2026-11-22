"""Package actual Godot capture sequences; never synthesizes gameplay imagery."""
from pathlib import Path
import json
from PIL import Image

root = Path(__file__).resolve().parents[1] / 'docs/visual_rebuild'
runs = {run['art']: run for run in json.loads((root / 'combat_review.json').read_text())['runs']}
for label in ('baseline', 'candidate'):
    paths = sorted((root / 'evidence' / f'{label}-combat').glob('*.png'))
    if not paths:
        raise RuntimeError(f'Missing actual Godot frames: {label}')
    frames = []
    for path in paths:
        with Image.open(path) as source:
            frame = source.convert('RGB')
            frame.thumbnail((960, 540))
            frames.append(frame)
    interval = round(runs[label]['duration_seconds'] * 1000 / len(frames))
    frames[0].save(root / 'evidence' / f'{label}-combat.webp', save_all=True,
                   append_images=frames[1:], duration=interval, loop=0, quality=75)
    print(label, len(frames), 'actual frames; average playback interval', interval, 'ms')
(root / 'comparison.html').write_text('''<!doctype html><html lang="en"><meta charset="utf-8">
<meta name="viewport" content="width=device-width"><title>Character art review</title>
<style>body{margin:2rem;background:#17212b;color:#e5dfd2;font:17px system-ui}
main{display:flex;flex-wrap:wrap;gap:1rem}figure{margin:0;flex:1;min-width:320px}img{width:100%}</style>
<h1>Character art review — unfinished candidates</h1>
<p>Actual Godot boss combat, matching starting seed, camera and lighting. These
8-second recordings show work in progress; neither candidate passed the hero-quality
gate. The environment is unchanged. Exported APKs do not enable these candidates.</p>
<main><figure><figcaption>Existing art</figcaption><img src="evidence/baseline-combat.webp" alt="Baseline combat recording"></figure>
<figure><figcaption>Character candidates</figcaption><img src="evidence/candidate-combat.webp" alt="Candidate combat recording"></figure></main>
<p>Capture targeted 10 frames per second; readback/encoding reduced the achieved
capture rate. Playback uses each run's average capture interval to preserve its
approximate eight-second duration; individual frame timing is not reproduced.
Recording frame rate does not establish rendering performance. See combat_review.json for scoped
desktop capture telemetry. No Android benchmark or finished-art claim.</p></html>''', encoding='utf-8')
