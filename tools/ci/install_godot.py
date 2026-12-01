"""Install the project's pinned official editor/templates with SHA-256 checks."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import shutil
import sys
import urllib.request
import zipfile

CONFIG = json.loads(Path(__file__).with_name("toolchain.json").read_text())


def godot_directory(kind, *, platform=None, environ=None, home=None):
    """Godot's platform-specific editor data/config root (Linux is lowercase)."""
    platform = platform or sys.platform
    environ = os.environ if environ is None else environ
    home = Path.home() if home is None else Path(home)
    if platform == "win32":
        return Path(environ["APPDATA"]) / "Godot"
    if platform == "darwin":
        return home / "Library/Application Support/Godot"
    variable, default = {"data": ("XDG_DATA_HOME", ".local/share"),
                         "config": ("XDG_CONFIG_HOME", ".config")}[kind]
    override = environ.get(variable, "")
    base = Path(override) if override and Path(override).is_absolute() else home / default
    return base / "godot"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--templates", action="store_true")
    args = parser.parse_args()
    version = CONFIG["godot_version"]
    target = Path(os.environ.get("RUNNER_TEMP", "builds/ci/tools")).resolve() / "godot"
    target.mkdir(parents=True, exist_ok=True)
    suffixes = ["win64.exe.zip" if os.name == "nt" else "linux.x86_64.zip"]
    if args.templates:
        suffixes.append("export_templates.tpz")
    for suffix in suffixes:
        name = f"Godot_v{version}-stable_{suffix}"
        archive = target / name
        url = f"https://github.com/godotengine/godot-builds/releases/download/{version}-stable/{name}"
        if not archive.exists():
            urllib.request.urlretrieve(url, archive)
        with archive.open("rb") as stream:
            actual = hashlib.file_digest(stream, "sha256").hexdigest()
        if actual != CONFIG["assets"][suffix]:
            raise RuntimeError(f"Official toolchain checksum mismatch: {name}")
        with zipfile.ZipFile(archive) as source:
            if suffix.endswith("tpz"):
                destination = godot_directory("data") / "export_templates" / f"{version}.stable"
                destination.mkdir(parents=True, exist_ok=True)
                for entry in source.infolist():
                    relative = Path(entry.filename)
                    if relative.parts[0] != "templates" or ".." in relative.parts:
                        raise RuntimeError("Unexpected export-template archive layout")
                    if not entry.is_dir():
                        output = destination.joinpath(*relative.parts[1:])
                        output.parent.mkdir(parents=True, exist_ok=True)
                        with source.open(entry) as src, output.open("wb") as dst:
                            shutil.copyfileobj(src, dst)
                required = ["linux_debug.x86_64", "linux_release.x86_64",
                            "android_debug.apk", "android_release.apk", "android_source.zip"]
                missing = [name for name in required if not (destination / name).is_file()]
                if missing:
                    raise RuntimeError(f"Missing export templates in {destination}: {missing}")
                print(f"Verified export templates installed: {destination}")
            else:
                source.extractall(target)
    executable = target / (f"Godot_v{version}-stable_win64_console.exe" if os.name == "nt"
                           else f"Godot_v{version}-stable_linux.x86_64")
    executable.chmod(0o755)
    alias = executable if os.name == "nt" else target / "godot"
    if alias != executable:
        shutil.copy2(executable, alias)
    if "GITHUB_PATH" in os.environ:
        with open(os.environ["GITHUB_PATH"], "a", encoding="utf-8") as stream:
            stream.write(str(target) + "\n")
    if "GITHUB_ENV" in os.environ:
        with open(os.environ["GITHUB_ENV"], "a", encoding="utf-8") as stream:
            stream.write("GODOT_BIN=" + str(alias) + "\n")
    print(alias)


if __name__ == "__main__":
    main()
