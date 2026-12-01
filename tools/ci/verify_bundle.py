"""Version-independent release gate; no historical bundle or private key required."""
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import ssl
import subprocess
import urllib.request
import xml.etree.ElementTree as ET
import zipfile

ROOT = Path(__file__).resolve().parents[2]
ANDROID = "{http://schemas.android.com/apk/res/android}"
TOOL_SHA = "a099cfa1543f55593bc2ed16a70a7c67fe54b1747bb7301f37fdfd6d91028e29"


def main():
    expected_cert = os.environ.get("MB_UPLOAD_CERT_SHA256", "").replace(":", "").lower()
    if not re.fullmatch("[a-f0-9]{64}", expected_cert):
        raise SystemExit("Set android-production variable MB_UPLOAD_CERT_SHA256 to the existing upload certificate SHA-256")
    blocks = re.split(r"(?m)(?=^\[preset\.\d+\]$)", (ROOT / "export_presets.cfg").read_text())
    preset = next(block for block in blocks if '\nname="Android Play"' in block)
    version = re.search(r'^version/name="([^"]+)"', preset, re.M)[1]
    code = re.search(r"^version/code=(\d+)", preset, re.M)[1]
    bundle = ROOT / "builds/android" / f"MortalBlade-{version}.aab"
    info = json.loads(bundle.with_name(bundle.stem + "-build-info.json").read_text(encoding="utf-8-sig"))
    with bundle.open("rb") as stream:
        if hashlib.file_digest(stream, "sha256").hexdigest() != info["sha256"]:
            raise SystemExit("Bundle checksum mismatch")
    java = shutil.which("java")
    tool = Path(os.environ.get("RUNNER_TEMP", str(ROOT / "builds/ci/tools"))) / "bundletool-all-1.18.3.jar"
    tool.parent.mkdir(parents=True, exist_ok=True)
    if not tool.exists():
        urllib.request.urlretrieve("https://github.com/google/bundletool/releases/download/1.18.3/bundletool-all-1.18.3.jar", tool)
    with tool.open("rb") as stream:
        if hashlib.file_digest(stream, "sha256").hexdigest() != TOOL_SHA:
            raise SystemExit("Bundletool checksum mismatch")
    validation = subprocess.check_output([java, "-jar", str(tool), "validate", "--bundle=" + str(bundle)], text=True, stderr=subprocess.STDOUT)
    bundle.with_name(bundle.stem + "-ci-bundletool.txt").write_text(validation, encoding="utf-8")
    manifest = subprocess.check_output([java, "-jar", str(tool), "dump", "manifest", "--bundle=" + str(bundle), "--module=base"], text=True)
    xml = ET.fromstring(manifest)
    assert xml.get("package") == "com.marcus.mortalblade"
    assert xml.get(ANDROID + "versionName") == version
    assert xml.get(ANDROID + "versionCode") == code
    assert xml.find("uses-sdk").get(ANDROID + "targetSdkVersion") == "36"
    assert xml.find("application").get(ANDROID + "debuggable", "false") != "true"
    signature = subprocess.check_output([shutil.which("jarsigner"), "-verify", str(bundle)], text=True, stderr=subprocess.STDOUT)
    bundle.with_name(bundle.stem + "-ci-signature.txt").write_text(signature, encoding="utf-8")
    certificate = subprocess.check_output([shutil.which("keytool"), "-printcert", "-jarfile", str(bundle), "-rfc"], text=True)
    pem = re.search(r"-----BEGIN CERTIFICATE-----.*?-----END CERTIFICATE-----", certificate, re.S)[0]
    assert hashlib.sha256(ssl.PEM_cert_to_DER_cert(pem)).hexdigest() == expected_cert, "Upload identity changed"
    with zipfile.ZipFile(bundle) as archive:
        assert archive.testzip() is None
        forbidden = ("asset_staging", "art_source", "art_sources", "scenes/visual_tests", "Downloads", "labs", "backend", "builds", "docs", "tests", "tools")
        for name in archive.namelist():
            if "/assets/" not in name:
                continue
            resource = name.split("/assets/", 1)[1]
            assert not resource.startswith(tuple(folder + "/" for folder in forbidden)), resource
            assert "/wolf_two/" not in resource, resource
            assert not resource.endswith((".keystore", ".jks", ".key", ".env", ".blend")), resource
            if resource == "project.binary":
                assert b"boss_asset_testing" not in archive.read(name)
    bundle.with_name(bundle.stem + "-ci-verification.json").write_text(json.dumps({
        "package": xml.get("package"), "version": version, "version_code": int(code),
        "upload_certificate_sha256": expected_cert, "sha256": info["sha256"],
        "status": "PASS", "device_test": "NOT PERFORMED", "play_upload": "NOT PERFORMED"}, indent=2) + "\n")
    print(f"PASS signed production bundle: {version} ({code}), expected package and upload certificate, excluded test/raw assets")


if __name__ == "__main__":
    main()
