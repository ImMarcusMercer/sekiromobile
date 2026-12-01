"""Portable CI server/test-APK export; production signing uses the existing PS1."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess

from run import ROOT, execute, runtime_import_scope


def metadata():
    source = (ROOT / "scripts/network_manager.gd").read_text(encoding="utf-8")
    return {"commit": subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=ROOT, text=True).strip(),
            "combat_contract": re.search(r'BUILD_COMPATIBILITY\s*:=\s*"([^"]+)"', source)[1],
            "godot_version": json.loads(Path(__file__).with_name("toolchain.json").read_text())["godot_version"]}


def configure_android(sdk, java):
    version = metadata()["godot_version"]
    data = Path(os.environ["APPDATA"]) if os.name == "nt" else Path.home() / ".config"
    settings = data / "Godot" / ("editor_settings-" + ".".join(version.split(".")[:2]) + ".tres")
    settings.parent.mkdir(parents=True, exist_ok=True)
    # This helper runs in a hosted CI machine, never over an existing local setup.
    if settings.exists():
        raise RuntimeError("Refusing to replace existing Godot editor settings; use a fresh CI runner")
    key = Path(os.environ["RUNNER_TEMP"]) / "ci-debug.keystore"
    subprocess.run([str(Path(java) / "bin" / ("keytool.exe" if os.name == "nt" else "keytool")),
                    "-genkeypair", "-noprompt", "-keystore", str(key), "-storepass", "android",
                    "-keypass", "android", "-alias", "androiddebugkey", "-keyalg", "RSA",
                    "-keysize", "2048", "-validity", "3650", "-dname", "CN=Mortal Blade CI Test"], check=True)
    values = {"android_sdk_path": str(Path(sdk).resolve()).replace("\\", "/"),
              "java_sdk_path": str(Path(java).resolve()).replace("\\", "/"),
              "debug_keystore": str(key).replace("\\", "/"),
              "debug_keystore_user": "androiddebugkey", "debug_keystore_pass": "android"}
    settings.write_text('[gd_resource type="EditorSettings" format=3]\n\n[resource]\n' +
                        "\n".join("export/android/" + name + " = " + json.dumps(value) for name, value in values.items()) + "\n")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("target", choices=["server", "test-apk", "configure-android"])
    parser.add_argument("--godot", default=os.environ.get("GODOT_BIN", "godot"))
    args = parser.parse_args()
    if args.target == "configure-android":
        if os.environ.get("GITHUB_ACTIONS") != "true":
            parser.error("Android CI setup is restricted to a fresh GitHub Actions runner")
        configure_android(os.environ["ANDROID_HOME"], os.environ["JAVA_HOME"])
        return
    output = ROOT / "builds/ci" / ("server" if args.target == "server" else "android")
    output.mkdir(parents=True, exist_ok=True)
    filename = "MortalBlade.x86_64" if args.target == "server" else "MortalBlade-CI-Test.apk"
    artifact = output / filename
    command = [args.godot, "--headless", "--path", str(ROOT),
               "--export-release" if args.target == "server" else "--export-debug",
               "Linux Server" if args.target == "server" else "Android Boss Test", str(artifact)]
    with runtime_import_scope():
        result = execute(command, output / "export.log", 1200, require_pass=False)
    if not result["passed"] or not artifact.is_file() or artifact.stat().st_size < 100_000:
        raise SystemExit("CI export failed; see export.log")
    info = metadata()
    with artifact.open("rb") as stream:
        info.update(file=filename, sha256=hashlib.file_digest(stream, "sha256").hexdigest())
    if args.target == "server":
        artifact.chmod(0o755)
        # Freeze all deployment files alongside the build, not the runner's checkout.
        shutil.copytree(ROOT / "backend/deploy", output / "deploy", dirs_exist_ok=True)
        shutil.copytree(ROOT / "backend/modules", output / "modules", dirs_exist_ok=True)
    else:
        sdk = Path(os.environ["ANDROID_HOME"])
        build_tools = sdk / "build-tools/36.1.0"
        subprocess.run([str(build_tools / ("apksigner.bat" if os.name == "nt" else "apksigner")),
                        "verify", "--verbose", str(artifact)], check=True)
        package = subprocess.check_output([str(build_tools / ("aapt.exe" if os.name == "nt" else "aapt")),
                                           "dump", "badging", str(artifact)], text=True)
        if "name='org.sekiromobile.bosstest'" not in package:
            raise SystemExit("Unexpected test APK identity")
        info["signing"] = "Ephemeral CI debug key; NOT the local or Play signing identity"
        info["device_test"] = "NOT PERFORMED"
    (output / "build-info.json").write_text(json.dumps(info, indent=2) + "\n")
    (output / (filename + ".sha256")).write_text(info["sha256"] + "  " + filename + "\n")
    print(json.dumps(info, indent=2))


if __name__ == "__main__":
    main()
