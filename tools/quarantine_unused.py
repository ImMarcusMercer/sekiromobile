"""Conservative, reversible project cleanup. Nothing is permanently deleted.

Usage: python tools/quarantine_unused.py scan
       python tools/quarantine_unused.py apply
       python tools/quarantine_unused.py restore todelete/BATCH/manifest.json [--only ORIGINAL_PATH]

Only explicit historical/generated categories are moved. A missing direct asset
reference alone never authorizes moving it: Godot loads many resources dynamically.
"""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import time
from datetime import datetime, timedelta, timezone

ROOT = Path(__file__).resolve().parents[1]
PLAN = ROOT / "asset_staging/cleanup-plan.json"
SNAPSHOTS = [f"asset_staging/{name}/baseline_project" for name in
             ["combat_polish", "anti_spam", "boss_reference_implementation"]]
SCRATCH = ["asset_staging/node24", "asset_staging/local_demo_tools",
           "asset_staging/local-demo-chrome", "asset_staging/local-demo-chrome-python",
           "cicd-demo/dist"]
SOURCE_SUFFIXES = {".gd", ".tscn", ".tres", ".json", ".cfg", ".godot", ".gdshader"}


def local(path):
    path = Path(path)
    if not path.is_absolute():
        path = ROOT / path
    resolved = path.resolve()
    if resolved == ROOT or not resolved.is_relative_to(ROOT):
        raise ValueError("Path is outside the project: " + str(path))
    # Windows junctions and symlinks must never redirect a move outside the workspace.
    for component in [path, *path.parents]:
        if component == ROOT:
            break
        if component.is_symlink() or component.is_junction():
            raise ValueError("Linked paths are not eligible: " + str(path))
    return path


def files_under(path):
    if path.is_file():
        return [path]
    files = []
    for base, directories, names in os.walk(path):
        for name in directories:
            local(Path(base) / name)
        files.extend(local(Path(base) / name) for name in names)
    return sorted(files)


def inventory(path, hashes=False):
    output = []
    for item in files_under(path):
        before = item.stat()
        entry = {"relative": item.relative_to(path).as_posix() if path.is_dir() else "",
                 "bytes": before.st_size, "mtime_ns": before.st_mtime_ns}
        if hashes:
            with item.open("rb") as stream:
                entry["sha256"] = hashlib.file_digest(stream, "sha256").hexdigest()
        after = item.stat()
        if (before.st_size, before.st_mtime_ns) != (after.st_size, after.st_mtime_ns):
            raise RuntimeError("File is changing; retain it: " + str(item))
        output.append(entry)
    return output


def save_json(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    temporary = path.with_suffix(path.suffix + ".tmp")
    temporary.write_text(json.dumps(data, indent=2), encoding="utf-8")
    os.replace(temporary, path)


def probe(path):
    from imageio_ffmpeg import get_ffmpeg_exe
    result = subprocess.run([get_ffmpeg_exe(), "-hide_banner", "-i", str(path)],
                            capture_output=True, text=True, errors="replace", timeout=20)
    match = re.search(r"Duration: (\d+):(\d+):(\d+(?:\.\d+)?)", result.stderr)
    if not match or "Video:" not in result.stderr:
        return None
    return int(match[1])*3600 + int(match[2])*60 + float(match[3])


def static_asset_review():
    texts = []
    for folder in [ROOT / "scripts", ROOT / "scenes", ROOT / "assets"]:
        for path in folder.rglob("*"):
            if path.suffix in SOURCE_SUFFIXES and path.is_file():
                texts.append(path.read_text(encoding="utf-8-sig", errors="replace"))
    corpus = "\n".join(texts)
    review = []
    for path in sorted((ROOT / "assets").rglob("*")):
        if not path.is_file() or path.suffix in {".import", ".uid"}:
            continue
        relative = path.relative_to(ROOT).as_posix()
        if relative not in corpus:
            review.append({"path": relative, "bytes": path.stat().st_size,
                           "status": "REVIEW ONLY: no complete literal path found; may be dynamically loaded, GLB-linked, a fallback or an authoring source"})
    return review


def scan():
    candidates = []
    retained = []

    def add(relative, category, reason, policy="Regenerable or superseded output; review before permanent deletion"):
        try:
            path = local(relative)
            if not path.exists():
                return False
            # Every recursive target is checked before even preparing the move.
            contents = inventory(path)
        except (OSError, ValueError, RuntimeError) as error:
            retained.append({"path": relative, "reason": str(error)})
            return False
        candidates.append({"source": relative, "category": category, "reason": reason,
                           "delete_policy": policy, "bytes": sum(f["bytes"] for f in contents), "files": len(contents),
                           "scanned_metadata": contents})
        return True

    for relative in SNAPSHOTS:
        if not add(relative, "historical_project_copy", "Inactive full before-pass project copy; live project and source-before archives remain",
                   "RETAIN IF HISTORICAL REPRODUCTION IS NEEDED. This contains historical source, not just a disposable cache."):
            add(relative + "/.godot", "historical_engine_cache", "Regenerable engine cache in an inactive baseline; junctions and historical source stay in place")
    add("android/build/build", "generated_android_output", "Gradle intermediates and duplicate export outputs; Android build sources/templates remain")
    for relative in SCRATCH:
        add(relative, "temporary_tools_or_cache", "Disposable local validation SDK/dependencies/browser profile or generated demo artifact; recreate when needed")
    for path in sorted((ROOT / "builds/android").iterdir()):
        name = path.name
        if path.is_dir() and re.fullmatch(r"previous-code\d+", name):
            add(path.relative_to(ROOT).as_posix(), "old_build", "Historical Android build directory; current builds retained")
        elif path.is_file() and (re.match(r"MortalBlade(?:-BossTest)?-before-", name) or
                                 name.startswith("SekiroMobile") and ".apk" in name or
                                 name.startswith("MortalBlade-MenuReview.apk") or
                                 name in {"MortalBlade-1.9.0.aab", "MortalBlade-1.9.0.aab.sha256"}):
            if name.startswith("MortalBlade-BossTest-before-1.10.0.apk"):
                retained.append({"path": path.relative_to(ROOT).as_posix(), "reason": "Retained one pre-update Test APK rollback copy"})
                continue
            add(path.relative_to(ROOT).as_posix(), "old_build", "Superseded Android build/review export or its sidecar; current release and certificate baseline retained")
    add("builds/ci/download-review/MortalBlade-CI-Test.apk", "old_ci_download", "Previously inspected CI test APK; verification JSON stays in place")
    for path in sorted((ROOT / "github cicd").glob("MortalBlade-*.zip")):
        add(path.relative_to(ROOT).as_posix(), "old_ci_download", "Old downloaded CI build archive; CI evidence/logs and all deployment source remain")
    add("asset_staging/combat_polish/android-resource-check.zip", "generated_resource_export", "Old Android resource-only export used for an offline package check")
    profiles = json.loads((ROOT / "assets/characters/boss_models/profiles.json").read_text())
    if "wolf_two" not in profiles:
        add("assets/characters/boss_models/wolf_two", "removed_runtime_model", "Black Wolf removed by owner after phone test and excluded from every Android preset; original Downloads source retained",
            "Inactive runtime conversion, not approved for re-integration. Preserve original Downloads and provenance records.")
    else:
        retained.append({"path": "assets/characters/boss_models/wolf_two", "reason": "Role is active in profiles; do not move"})

    for path in sorted((ROOT / "docs").rglob("*.avi")):
        target = path.with_suffix(".mp4")
        if target.is_file():
            try:
                raw_seconds, final_seconds = probe(path), probe(target)
                if raw_seconds is not None and final_seconds is not None and abs(raw_seconds-final_seconds) <= .15:
                    add(path.relative_to(ROOT).as_posix(), "raw_capture_with_mp4", f"Matching MP4 kept at {target.relative_to(ROOT).as_posix()}; durations {raw_seconds}s / {final_seconds}s",
                        "Higher-quality raw capture master. MP4 is retained, but deleting the master forfeits lossless re-encoding.")
                else:
                    retained.append({"path": path.relative_to(ROOT).as_posix(), "reason": "MP4 duration did not match or could not be verified"})
            except (OSError, subprocess.SubprocessError, ImportError) as error:
                retained.append({"path": path.relative_to(ROOT).as_posix(), "reason": "Could not verify alternate recording: " + str(error)})

    # Move bytecode caches only outside active engine/dependency and source-download trees.
    excluded = {".git", ".godot", ".gradle", "node_modules", "todelete", "Downloads", "art_source", "art_sources"}
    selected = [local(c["source"]) for c in candidates]
    for base, directories, _files in os.walk(ROOT):
        directories[:] = [d for d in directories if d not in excluded and not (Path(base)/d).is_junction() and not (Path(base)/d).is_symlink() and
                           not any((Path(base)/d) == p or (Path(base)/d).is_relative_to(p) for p in selected)]
        if "__pycache__" in directories:
            relative = (Path(base) / "__pycache__").relative_to(ROOT).as_posix()
            add(relative, "python_bytecode", "Regenerable Python bytecode; .py source stays in place")
            directories.remove("__pycache__")

    for relative, reason in [
        ("samurai.glb", "Original supplied source is still consumed by prepare_samurai_runtime.py and weapon review tools"),
        ("Downloads", "Original downloads and license/provenance sources are retained"),
        ("art_source", "Editable authoring sources and source backups are retained"),
        ("art_sources", "Editable Blender sources and approved fallback source assets are retained"),
        (".godot", "Current engine import/editor cache retained to avoid invalidating active resource mappings"),
        ("cicd-demo/node_modules", "Current demo development dependencies retained"),
        ("builds/android/MortalBlade.aab", "Historical upload-certificate continuity baseline required by verify_play_release.py"),
        ("builds/android/MortalBlade-PlayTest.apk", "Still consumed by legacy bundle validation tooling"),
        ("docs", "Published evidence, source references, MP4 videos, screenshots and license reports retained; only verified alternate raw captures selected"),
    ]:
        retained.append({"path": relative, "reason": reason})
    plan = {"schema": 1, "root": str(ROOT), "created_for_date": datetime.now(timezone(timedelta(hours=8))).date().isoformat(), "candidates": candidates,
            "retained": retained, "asset_review": static_asset_review()}
    save_json(PLAN, plan)
    print(f"PLAN: {len(candidates)} groups, {sum(c['files'] for c in candidates)} files, {sum(c['bytes'] for c in candidates)/1024**3:.2f} GiB", flush=True)
    print("REVIEW ONLY assets:", len(plan["asset_review"]), flush=True)


def apply():
    plan = json.loads(PLAN.read_text())
    if Path(plan["root"]).resolve() != ROOT:
        raise ValueError("Plan belongs to another workspace")
    quarantine = local("todelete")
    quarantine.mkdir(exist_ok=True)
    (quarantine / ".gdignore").write_text("")
    batch = local(quarantine / datetime.now(timezone(timedelta(hours=8))).strftime("%Y-%m-%d-%H%M%S"))
    batch.mkdir()
    manifest = {"schema": 1, "root": str(ROOT), "batch": batch.relative_to(ROOT).as_posix(),
                "moves": [], "skipped": [], "retained": plan["retained"], "asset_review": plan["asset_review"]}
    target = batch / "manifest.json"
    save_json(target, manifest)
    for index, candidate in enumerate(plan["candidates"]):
        source = local(candidate["source"])
        destination = local(batch / "files" / candidate["source"])
        print(f"[{index+1}/{len(plan['candidates'])}] {candidate['source']}", flush=True)
        try:
            if not source.exists() or destination.exists():
                raise ValueError("Source missing or destination already exists")
            contents = inventory(source, hashes=True)
            if sum(f["bytes"] for f in contents) != candidate["bytes"] or len(contents) != candidate["files"]:
                raise RuntimeError("Source changed after scan; rescan before moving")
            if [{k: f[k] for k in ["relative", "bytes", "mtime_ns"]} for f in contents] != candidate["scanned_metadata"]:
                raise RuntimeError("Source metadata changed after scan; retain it")
            destination.parent.mkdir(parents=True, exist_ok=True)
            # Same-volume atomic rename only; do not copy/delete or merge folders.
            if source.stat().st_dev != destination.parent.stat().st_dev:
                raise ValueError("Cross-volume moves are not permitted")
            move = {k: v for k, v in candidate.items() if k != "scanned_metadata"}
            move.update({"destination": destination.relative_to(ROOT).as_posix(),
                    "inventory": contents, "status": "planned"}
            )
            manifest["moves"].append(move)
            save_json(target, manifest)  # Journal before rename so interrupted moves remain auditable.
            os.rename(source, destination)
            move["status"] = "moved"
            save_json(target, manifest)
        except (OSError, ValueError, RuntimeError) as error:
            manifest["skipped"].append({"source": candidate["source"], "reason": str(error)})
            save_json(target, manifest)
            print("RETAINED:", error, flush=True)
    print("MANIFEST:", target.relative_to(ROOT).as_posix(), flush=True)


def restore(manifest_path, only=None):
    target = local(manifest_path)
    if not target.is_relative_to(local("todelete")):
        raise ValueError("Restore manifest must be inside todelete")
    manifest = json.loads(target.read_text())
    if Path(manifest["root"]).resolve() != ROOT:
        raise ValueError("Manifest belongs to another workspace")
    conflicts = []
    for move in reversed(manifest["moves"]):
        if move["status"] not in {"moved", "planned"} or (only and move["source"] != only):
            continue
        source, destination = local(move["source"]), local(move["destination"])
        if move["status"] == "planned" and source.exists() and not destination.exists():
            continue
        if source.exists():
            conflicts.append(move["source"])
            print("RETAINED BOTH COPIES; original path was recreated:", move["source"], flush=True)
            continue
        current = inventory(destination, hashes=True)
        if [(f["relative"], f["bytes"], f["sha256"]) for f in current] != [(f["relative"], f["bytes"], f["sha256"]) for f in move["inventory"]]:
            raise ValueError("Quarantined content changed: " + move["source"])
        source.parent.mkdir(parents=True, exist_ok=True)
        os.rename(destination, source)
        move["status"] = "restored"
        save_json(target, manifest)
        print("RESTORED:", move["source"], flush=True)
    if conflicts:
        manifest["restore_conflicts"] = conflicts
        save_json(target, manifest)
        raise ValueError("Some originals were recreated; no copies were overwritten. See restore_conflicts in the manifest.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("command", choices=["scan", "apply", "restore"])
    parser.add_argument("manifest", nargs="?")
    parser.add_argument("--only")
    args = parser.parse_args()
    if args.command == "scan":
        scan()
    elif args.command == "apply":
        apply()
    elif args.manifest:
        restore(args.manifest, args.only)
    else:
        parser.error("restore needs a manifest path")
