import importlib.util
import unittest
from pathlib import Path

spec = importlib.util.spec_from_file_location(
    "update_run", Path(__file__).with_name("run.py"))
run = importlib.util.module_from_spec(spec)
spec.loader.exec_module(run)


class PrepareScriptTests(unittest.TestCase):
    def test_dependent_packages_cannot_fall_back_to_pin_only_updates(self):
        with self.assertRaisesRegex(ValueError, "generic pin-only updater is unsafe"):
            run.prepare_script({"adapter": "dependent"})

    def test_generic_adapters_use_their_update_scripts(self):
        self.assertEqual(run.prepare_script({"adapter": "bun"}), "bun.py")
        self.assertEqual(run.prepare_script({"adapter": "pypi"}), "prepare.py")


if __name__ == "__main__":
    unittest.main()
