"""Verify the results UI and testing gates in the two Android build flavors."""
from compression import zstd
import configparser
import hashlib
import json
import os
from pathlib import Path
import re
import struct
import zipfile

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'builds/android'
PRESETS = configparser.ConfigParser(interpolation=None)
PRESETS.read(ROOT / 'export_presets.cfg')


def inspect(artifact, testing):
    with zipfile.ZipFile(artifact) as archive:
        assert archive.testzip() is None
        resources = ({name[len('assets/'):]: name for name in archive.namelist() if name.startswith('assets/')}
                     if testing else {name.split('/assets/', 1)[1]: name for name in archive.namelist() if '/assets/' in name})
        assert not any(path.startswith(('todelete/', 'cicd-demo/')) for path in resources)
        project = archive.read(resources['project.binary'])
        assert (b'boss_asset_testing' in project) == testing

        def remap(path):
            descriptor = archive.read(resources[path+'.remap']).decode()
            resource = re.search(r'^path="res://([^"]+)"', descriptor, re.M)[1]
            return archive.read(resources[resource])

        def tokens(path):
            data = remap(path)
            assert data[:4] == b'GDSC'
            return zstd.decompress(data[12:]) if struct.unpack_from('<I', data, 8)[0] else data[12:]

        def contains(data, literal):
            return literal.encode() in data or bytes(c ^ 0xb6 for c in literal.encode('utf-32-le')) in data

        for script, literals in {
            'scripts/game_session.gd': ['demo_mode_available', 'dev_mode_available', 'is_debug_build', 'boss_asset_testing', 'ERR_UNAUTHORIZED'],
            'scripts/ui/menu_screens.gd': ['demo_mode_available', 'dev_mode_available'],
            'scripts/ui/results/battle_results.gd': ['BATTLE ANALYSIS', 'REWARDS EARNED', 'Battle Details', 'ready_actions', 'navigating', 'scroll_to_details'],
            'scripts/main.gd': ['append_combat_summary', 'result_coaching', 'results_started', 'Progress saved'],
            'scripts/network_practice_view.gd': ['show_battle_result', 'Return to Lobby', 'result_navigation'],
        }.items():
            data = tokens(script)
            for literal in literals:
                assert contains(data, literal), (artifact.name, script, literal)
        remap('scenes/ui/results/BattleResults.tscn')
        if testing:
            template = Path(os.environ['APPDATA']) / 'Godot/export_templates/4.7.2.stable/android_debug.apk'
            with zipfile.ZipFile(template) as engine:
                libraries = [name for name in archive.namelist() if name.startswith('lib/') and name.endswith('.so')]
                assert {name.split('/')[1] for name in libraries} == {'arm64-v8a', 'armeabi-v7a'}
                for name in libraries:
                    with archive.open(name) as stream, engine.open(name) as reference:
                        assert hashlib.file_digest(stream, 'sha256').hexdigest() == hashlib.file_digest(reference, 'sha256').hexdigest()
            badging = (OUT/'boss-test-package.txt').read_text(encoding='utf-16')
            assert 'application-debuggable' in badging
            assert "name='org.sekiromobile.bosstest'" in badging
            metadata = PRESETS['preset.1.options']
            assert f"versionCode='{metadata.getint('version/code')}'" in badging
            assert f"versionName='{json.loads(metadata['version/name'])}'" in badging
        with artifact.open('rb') as stream:
            sha = hashlib.file_digest(stream, 'sha256').hexdigest()
        return {'file': artifact.name, 'sha256': sha, 'bytes': artifact.stat().st_size,
                'latest_results_ui': 'PASS', 'testing_feature': testing,
                'demo_dev_access': 'ENABLED: debug engine plus test feature' if testing else 'DISABLED: release engine, no test feature; menu and launch gates',
                'physical_device_boot': 'NOT TESTED'}


def main():
    # Verify that the shipped gate is closed for every production engine.
    source = (ROOT/'scripts/game_session.gd').read_text()
    assert 'return OS.is_debug_build() and (OS.has_feature("editor") or OS.has_feature("boss_asset_testing"))' in source
    assert 'static func demo_mode_available() -> bool:\n\treturn dev_mode_available()' in source
    assert 'func start_demo(selection := "both") -> Error:\n\tif not demo_mode_available(): return ERR_UNAUTHORIZED' in source
    version = json.loads(PRESETS['preset.2.options']['version/name'])
    reports = [inspect(OUT/'MortalBlade-BossTest.apk', True), inspect(OUT/f'MortalBlade-{version}.aab', False)]
    (OUT/'results-build-verification.json').write_text(json.dumps(reports, indent=2))
    print('PASS both build flavors: compiled results UI, launch/menu gates, testing feature, debug engine and package/version')


if __name__ == '__main__':
    main()
