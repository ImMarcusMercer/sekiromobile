"""Verify release APK contents/signing evidence. This does not boot Android."""
import hashlib
import json
import os
from pathlib import Path
import re
import zipfile

ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / "builds/android"
APK = OUTPUT / "MortalBlade.apk"
TEMPLATE = Path(os.environ["APPDATA"]) / "Godot/export_templates/4.7.2.stable/android_release.apk"


def digest(data):
    return hashlib.sha256(data).hexdigest()


def read_log(path):
    data = path.read_bytes()
    return data.decode("utf-16" if data.startswith((b"\xff\xfe", b"\xfe\xff")) else "utf-8-sig")


def write_source_manifest():
    target = OUTPUT/"source-manifest.json"
    previous = json.loads(target.read_text(encoding="utf-8-sig")) if target.exists() else {}
    paths = set(previous) | {"project.godot", "export_presets.cfg", "backend/modules/main.js"}
    for directory, pattern in [("scripts","*.gd"),("scripts","*.uid"),("scenes","*.tscn"),("assets/ui/painted_icons","*.png")]:
        paths.update(path.relative_to(ROOT).as_posix() for path in (ROOT/directory).rglob(pattern))
    manifest = {}
    for name in sorted(paths):
        source = ROOT/name
        if source.is_file():
            with source.open("rb") as stream:
                manifest[name] = hashlib.file_digest(stream,"sha256").hexdigest()
    target.write_text(json.dumps(manifest,indent=2)+"\n",encoding="utf-8")
    print(f"Updated source manifest: {len(manifest)} files")


def main():
    info = json.loads((OUTPUT/"build-info.json").read_text(encoding="utf-8-sig"))
    with zipfile.ZipFile(APK) as apk, zipfile.ZipFile(TEMPLATE) as release:
        names = set(apk.namelist())
        assert apk.testzip() is None
        for architecture in ["arm64-v8a", "armeabi-v7a", "x86_64"]:
            lib = f"lib/{architecture}/libgodot_android.so"
            assert digest(apk.read(lib)) == digest(release.read(lib)), architecture
        assert b"boss_asset_testing" not in apk.read("assets/project.binary")
        assert not any(name.startswith(tuple("assets/"+folder+"/" for folder in
            ["backend", "art_sources", "tests", "tools", "Downloads", "labs", "docs", "builds"])) for name in names)
        assert not any(name.endswith((".key", ".env")) for name in names)

        def imported(path):
            remap = "assets/" + path
            assert remap in names, path
            match = re.search(r'^path="([^"]+)"', apk.read(remap).decode(), re.MULTILINE)
            assert match and match[1].replace("res://", "assets/") in names, path

        for script in ["online_backend_client", "online_session", "online_lobby", "online_transport", "online_admission_server", "network_input_stream"]:
            imported(f"scripts/{script}.gd.remap")
        for path in (ROOT/"assets/ui/painted_icons").glob("*.png"):
            imported("assets/ui/painted_icons/"+path.name+".import")
        for filename in ["profiles.json", "calibration.json", "credits.json"]:
            path = "assets/characters/boss_models/"+filename
            assert apk.read("assets/"+path) == (ROOT/path).read_bytes()
        profiles = json.loads(apk.read("assets/assets/characters/boss_models/profiles.json"))
        assert len(profiles) == 12 and "wolf_two" not in profiles
        assert not any("/wolf_two/" in name for name in names)
        excluded = ROOT/"assets/characters/boss_models/wolf_two/model.glb.import"
        if excluded.exists():
            for cache in re.findall(r'res://[^"\n]+\.scn',excluded.read_text()):
                assert cache.replace("res://","assets/") not in names
        for role in profiles:
            imported(f"assets/characters/boss_models/{role}/model.glb.import")
    metadata = read_log(OUTPUT/"package-verification.txt")
    assert f"name='{info['package']}' versionCode='{info['version_code']}' versionName='{info['version']}'" in metadata
    assert "sdkVersion:'24'" in metadata
    assert "android.permission.INTERNET" in metadata and "android.permission.ACCESS_NETWORK_STATE" in metadata
    assert "application-debuggable" not in metadata
    current = read_log(OUTPUT/"signature-verification.txt")
    previous = read_log(OUTPUT/"previous-playtest-certificate.txt")
    pattern = r"certificate SHA-256 digest:\s*([a-f0-9]{64})"
    assert re.search(pattern,current)[1] == re.search(pattern,previous)[1]
    assert "Verified using v2 scheme (APK Signature Scheme v2): true" in current
    with APK.open('rb') as stream:
        apk_hash = hashlib.file_digest(stream, 'sha256').hexdigest()
    report = {"apk":"builds/android/MortalBlade.apk", "version":info["version"], "version_code":info["version_code"],
        "package":"com.marcus.mortalblade", "bytes":APK.stat().st_size,"sha256":apk_hash,
        "release_engine_libraries":"MATCH official release template, all three architectures",
        "dev_mode":"DISABLED: release engine and no boss_asset_testing feature",
        "black_wolf":"ABSENT including imported scene cache", "archive_crc":"PASS",
        "signing_certificate":"MATCH official PlayTest APK", "online_scripts_and_icons":"PRESENT with valid remaps",
        "runtime_model_roles":list(profiles), "backend_raw_sources_private_keys":"ABSENT",
        "network_contract":info["network_contract"], "android_device_boot":"UNTESTED",
        "internet_phone_test":"PENDING hosted backend and public UDP server"}
    (OUTPUT/"release-verification.json").write_text(json.dumps(report,indent=2)+"\n",encoding="utf-8")
    print("PASS release APK: version/package, signature continuity, release libraries, Dev Mode gating, online scripts/icons, model remaps, exclusions and CRC")


if __name__ == "__main__":
    main()
