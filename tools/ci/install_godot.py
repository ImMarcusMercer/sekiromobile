"""Install the project's pinned official editor/templates with SHA-256 checks."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import shutil
import urllib.request
import zipfile

CONFIG = json.loads(Path(__file__).with_name("toolchain.json").read_text())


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
                data = Path(os.environ["APPDATA"]) if os.name == "nt" else Path.home() / ".local/share"
                destination = data / "Godot/export_templates" / f"{version}.stable"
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
