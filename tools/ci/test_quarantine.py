"""Check reversible quarantine behavior in a disposable workspace, never the game."""
import importlib.util
import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

spec = importlib.util.spec_from_file_location("quarantine", Path(__file__).resolve().parents[1] / "quarantine_unused.py")
q = importlib.util.module_from_spec(spec)
spec.loader.exec_module(q)


class QuarantineTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name).resolve()
        self.patcher = patch.multiple(q, ROOT=self.root, PLAN=self.root / "asset_staging/plan.json")
        self.patcher.start()
        self.addCleanup(self.patcher.stop)

    def prepare(self, directory=False):
        source = self.root / "builds/old"
        if directory:
            source.mkdir(parents=True)
            (source / "one.txt").write_text("old output")
            (source / "two.txt").write_text("other output")
        else:
            source.parent.mkdir(parents=True)
            source.write_text("old output")
        metadata = q.inventory(source)
        q.save_json(q.PLAN, {"root": str(self.root), "retained": [], "asset_review": [], "candidates": [
            {"source": "builds/old", "category": "test", "reason": "fixture", "delete_policy": "test only",
             "bytes": sum(i["bytes"] for i in metadata), "files": len(metadata), "scanned_metadata": metadata}]})
        return source

    def manifest(self):
        return next((self.root / "todelete").glob("*/manifest.json"))

    def test_paths_cannot_escape_workspace(self):
        with self.assertRaises(ValueError):
            q.local(self.root.parent / "outside")
        with self.assertRaises(ValueError):
            q.local(self.root)

    def test_file_round_trip_preserves_content(self):
        source = self.prepare()
        q.apply()
        self.assertFalse(source.exists())
        manifest = self.manifest()
        self.assertEqual(json.loads(manifest.read_text())["moves"][0]["status"], "moved")
        q.restore(manifest)
        self.assertEqual(source.read_text(), "old output")

    def test_directory_round_trip_preserves_all_files(self):
        source = self.prepare(directory=True)
        q.apply()
        q.restore(self.manifest())
        self.assertEqual((source / "two.txt").read_text(), "other output")

    def test_changed_file_is_retained(self):
        source = self.prepare()
        source.write_text("new content changed after scan")
        q.apply()
        self.assertTrue(source.exists())
        self.assertEqual(len(json.loads(self.manifest().read_text())["skipped"]), 1)

    def test_restore_does_not_overwrite_new_content(self):
        source = self.prepare()
        q.apply()
        source.write_text("new output")
        with self.assertRaises(ValueError):
            q.restore(self.manifest())
        self.assertEqual(source.read_text(), "new output")
        record = json.loads(self.manifest().read_text())["moves"][0]
        self.assertEqual((self.root / record["destination"]).read_text(), "old output")


if __name__ == "__main__":
    unittest.main()
