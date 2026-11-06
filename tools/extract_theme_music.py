"""Convert the project's existing FSB music copies; installed game is not touched."""
from pathlib import Path
import hashlib, json, os, re, subprocess, sys

root = Path(__file__).resolve().parents[1]
work = Path(os.environ['TEMP']) / 'sekiro-audio-tools'
sys.path[:0] = [str(work / 'conversion'), str(work / 'python-deps')]
import soundfile as sf

decoder = work / 'vgmstream/vgmstream-cli.exe'
output = root / 'assets/sounds/music'
output.mkdir(exist_ok=True)
sources = []
for bank, index, filename in [('smain.fsb', 4, 'main_theme'), ('sm10.fsb', 8, 'battle_theme'), ('sm11.fsb', 14, 'castle_theme')]:
    source = root / 'assets/sounds' / bank
    metadata = subprocess.check_output([str(decoder), '-m', '-s', str(index), str(source)], text=True)
    name = re.search(r'stream name: (.+)', metadata).group(1).strip()
    assert name.startswith('m'), f'Not a music stream: {name}'
    wav = work / (filename + '.wav')
    subprocess.run([str(decoder), '-i', '-s', str(index), '-o', str(wav), str(source)], check=True, capture_output=True)
    samples, rate = sf.read(wav, dtype='float32', always_2d=True)
    target = output / (filename + '.ogg')
    # Bounded writes avoid libsndfile's large-buffer stack use on Windows.
    with sf.SoundFile(target, 'w', samplerate=rate, channels=samples.shape[1], format='OGG', subtype='VORBIS') as encoded:
        for start in range(0, len(samples), 4096):
            encoded.write(samples[start:start + 4096])
    sources.append({'file': target.name, 'bank': bank, 'stream': index, 'sample_name': name, 'seconds': len(samples) / rate, 'sample_rate': rate, 'channels': samples.shape[1], 'sha256': hashlib.sha256(target.read_bytes()).hexdigest()})
    print(f'{filename}: {name}, {len(samples)/rate:.1f}s, {target.stat().st_size} bytes')
(output / 'sources.json').write_text(json.dumps(sources, indent=2), encoding='utf-8')
