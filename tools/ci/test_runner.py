"""Regression tests for the CI gate, including false-green Godot exits."""
import importlib.util
from pathlib import Path
import sys
import tempfile
import unittest

spec = importlib.util.spec_from_file_location("ci_run", Path(__file__).with_name("run.py"))
runner = importlib.util.module_from_spec(spec)
spec.loader.exec_module(runner)


class GateTests(unittest.TestCase):
    def test_zero_exit_script_error_is_failure(self):
        self.assertFalse(runner.classify(0, "PASS earlier check\nSCRIPT ERROR: Assertion failed"))

    def test_silent_or_crashed_test_is_failure(self):
        self.assertFalse(runner.classify(0, "Godot booted"))
        self.assertFalse(runner.classify(1, "PASS before crashing"))
        self.assertTrue(runner.classify(0, "PASS: checked combat"))

    def test_process_timeout_blocks_gate(self):
        with tempfile.TemporaryDirectory() as folder:
            result = runner.execute([sys.executable, "-c", "import time; time.sleep(3)"],
                                    Path(folder) / "timeout.log", .1)
            self.assertTrue(result["timeout"])
            self.assertFalse(result["passed"])

    def test_test_profiles_are_isolated(self):
        with tempfile.TemporaryDirectory() as folder:
            env = runner.isolated_environment(Path(folder))
            for name in ["APPDATA", "XDG_DATA_HOME"]:
                self.assertTrue(Path(env[name]).is_relative_to(folder))


if __name__ == "__main__":
    unittest.main()
