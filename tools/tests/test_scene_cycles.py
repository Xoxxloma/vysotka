"""tools/scene_cycles.py by a planted tree (QA's find of 11 Dec): a preload of a scene that leads back to its script
is an empty placeholder for the whole process when that scene loads first - RunDirector's creeps silently never
came. Rule `cycle` of step 2b-code-rules rests on this tool.

    python tools/tests/test_scene_cycles.py
"""
import os
import subprocess
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tool_dirs import TOOLS, Scratch, plant  # noqa: E402 - beside this test

TOOL = os.path.join(TOOLS, "scene_cycles.py")
SCENE = "[gd_scene format=3]\n\n[ext_resource type=\"Script\" path=\"res://b.gd\" id=\"1\"]\n\n" \
    "[node name=\"%s\" type=\"Node\"]\nscript = ExtResource(\"1\")\n"


def cycles(root):
    """(exit code, output) of the tool on a project folder."""
    run = subprocess.run([sys.executable, "-I", TOOL, "--root", root], capture_output=True, text=True, encoding="utf-8")
    return run.returncode, (run.stdout + run.stderr).strip()


class SceneCycles(unittest.TestCase):

    def test_a_planted_cycle_and_its_fix(self):
        # a.gd preloads s.tscn, whose b.gd uses a.gd's class: the director's case in small.
        with Scratch() as root:
            game = os.path.join(root, "game")
            plant(game, "a.gd", "class_name ZzCycleA\nextends Node\n\n"
                  "# preload(\"res://c.tscn\") - a comment loads nothing\nconst S := preload(\"res://s.tscn\")\n")
            plant(game, "b.gd", "extends Node\n\nvar owner_class := ZzCycleA\n")
            plant(game, "c.tscn", SCENE % "C")
            plant(game, "s.tscn", SCENE % "S")
            code, out = cycles(root)
            self.assertEqual(code, 1, "a cycle: the tool fails - " + out)
            self.assertIn("CYCLE a.gd preloads s.tscn -> b.gd -> a.gd", out, "its way")
            self.assertNotIn("c.tscn", out, "a commented preload is no edge")
            self.assertIn("SCENE CYCLES 1", out, "one")
            # The fix: the path and load() at run time.
            plant(game, "a.gd", "class_name ZzCycleA\nextends Node\n\nconst S_PATH := \"res://s.tscn\"\n\n\n"
                  "func scene() -> PackedScene:\n\treturn load(S_PATH)\n")
            code, out = cycles(root)
            self.assertEqual(code, 0, "by path: no cycle - " + out)
            self.assertIn("SCENE CYCLES 0", out)


if __name__ == "__main__":
    unittest.main()
