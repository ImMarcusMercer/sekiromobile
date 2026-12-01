"""Cross-platform regression for missing CI templates and Android editor settings."""
from pathlib import Path
import tempfile
import unittest

from install_godot import godot_directory


class GodotPathTests(unittest.TestCase):
    def test_linux_defaults_match_exporter_paths_exactly(self):
        with tempfile.TemporaryDirectory() as folder:
            home = Path(folder)
            data = godot_directory("data", platform="linux", environ={}, home=home)
            config = godot_directory("config", platform="linux", environ={}, home=home)
            self.assertEqual(data, home / ".local/share/godot")
            self.assertEqual(config, home / ".config/godot")
            self.assertEqual(data.name, "godot")

    def test_linux_respects_xdg_overrides(self):
        with tempfile.TemporaryDirectory() as folder:
            home = Path(folder)
            env = {"XDG_DATA_HOME": str(home / "data"), "XDG_CONFIG_HOME": str(home / "config")}
            self.assertEqual(godot_directory("data", platform="linux", environ=env, home=home), home / "data/godot")
            self.assertEqual(godot_directory("config", platform="linux", environ=env, home=home), home / "config/godot")

    def test_windows_keeps_existing_capitalized_path(self):
        with tempfile.TemporaryDirectory() as folder:
            env = {"APPDATA": folder}
            for kind in ["data", "config"]:
                self.assertEqual(godot_directory(kind, platform="win32", environ=env), Path(folder) / "Godot")

    def test_macos_uses_application_support(self):
        with tempfile.TemporaryDirectory() as folder:
            self.assertEqual(godot_directory("data", platform="darwin", home=folder),
                             Path(folder) / "Library/Application Support/Godot")


if __name__ == "__main__":
    unittest.main()
