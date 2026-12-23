"""tools/tree_snapshot.py: a commit's scripts and lists in a folder, the assets left out (precommit checks a ceilings
change on it). On this repository's HEAD.

    python tools/tests/test_tree_snapshot.py
"""
import os
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tool_dirs import TOOLS  # noqa: E402 - beside this test

sys.path.insert(0, TOOLS)
from tree_snapshot import snapshot  # noqa: E402

ROOT = os.path.dirname(TOOLS)


class Snapshot(unittest.TestCase):
    def test_head_holds_the_rules_and_scripts_not_the_assets(self):
        with tempfile.TemporaryDirectory() as folder:
            count = snapshot(ROOT, "HEAD", folder)
            self.assertGreater(count, 100)
            self.assertTrue(os.path.isfile(os.path.join(folder, "tools", "code_rules.py")))
            self.assertTrue(os.path.isfile(os.path.join(folder, "game", "project.godot")))
            glbs = [n for _, _, files in os.walk(os.path.join(folder, "game")) for n in files if n.endswith(".glb")]
            self.assertEqual(glbs, [])


if __name__ == "__main__":
    unittest.main()
