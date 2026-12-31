"""tools/affected_tests.py select by a planted tree (task 112, step 0): the tests a change chooses walk the game's
graph back to the changed file's users - a test naming the changed file, or a file that preloads, loads, names or
carries it; a knob key with --paths too, a pin many tests set left out. A change under game/ that reaches no test
prints GAME and an empty FILTER: check.ps1 -Changed fails on it.

    python tools/tests/test_affected_tests.py
"""
import os
import stat
import subprocess
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tool_dirs import TOOLS, Scratch, plant  # noqa: E402 - beside this test

TOOL = os.path.join(TOOLS, "affected_tests.py")
SCENE = "[gd_scene format=3]\n\n[ext_resource type=\"Script\" path=\"res://%s\" id=\"1\"]\n\n" \
    "[node name=\"N\" type=\"Node\"]\nscript = ExtResource(\"1\")\n"
INHERITED = "[gd_scene format=3]\n\n[ext_resource type=\"PackedScene\" path=\"res://%s\" id=\"1\"]\n\n" \
    "[node name=\"M\" instance=ExtResource(\"1\")]\n"
TEST = "extends TestCase\n\n\nfunc test_it() -> void:\n\t%s\n"
# Enough tests that a key one of them names is under PIN_SHARE (5 %) of them.
FILLERS = 25


def project(root):
    """The planted game: core/mix.gd (no class_name) and its users one and two steps away; a scene on a script, an
    inheriting scene, a load by path and by a format, an autoload, a helper with a field; the tests naming each."""
    game = os.path.join(root, "game")
    plant(game, "project.godot", "[application]\n\n[autoload]\n\nZzBus=\"*res://bus.gd\"\n\n[display]\n")
    plant(game, "core/mix.gd", "## No class_name: preload(\"res://core/mix.gd\").\nextends RefCounted\n\n"
          "const SPEED := &\"zz/speed\"\nconst PINNED := &\"zz/pinned\"\n\n\nstatic func of(x: int) -> int:\n"
          "\treturn x + 1\n")
    # One step: a preload (no class_name on mix.gd), a load by path, a format of paths, a scene on a user's script.
    plant(game, "a.gd", "class_name ZzA\nextends Node\n\nconst MIX := preload(\"res://core/mix.gd\")\n")
    plant(game, "loader.gd", "class_name ZzLoader\nextends Node\n\n\nfunc mix() -> Script:\n"
          "\treturn load(\"res://core/mix.gd\")\n")
    plant(game, "rules/fast.gd", "extends RefCounted\n\nconst MIX := preload(\"res://core/mix.gd\")\n")
    plant(game, "rule.gd", "class_name ZzRule\nextends RefCounted\n\nconst PATH := \"res://rules/%s.gd\"\n")
    plant(game, "s.gd", "extends Node\n\nvar mix := preload(\"res://core/mix.gd\")\n")
    plant(game, "s.tscn", SCENE % "s.gd")
    plant(game, "s_more.tscn", INHERITED % "s.tscn")
    # Two steps: b.gd names ZzA only.
    plant(game, "b.gd", "class_name ZzB\nextends Node\n\nvar a: ZzA\n")
    plant(game, "bus.gd", "extends Node\n\nsignal hit\n")
    plant(game, "orphan.gd", "class_name ZzOrphan\nextends RefCounted\n")
    plant(game, "tests/test_case.gd", "class_name TestCase\nextends RefCounted\n")
    plant(game, "tests/qa/qa_helper.gd",
          "class_name ZzHelper\nextends TestCase\n\nvar holder: ZzA\nvar other: int = 0\n")
    tests = {
        "test_direct": "var m := preload(\"res://core/mix.gd\")",
        "test_by_preload_user": "var a := ZzA.new()",
        "test_by_load_user": "var l := ZzLoader.new()",
        "test_by_format": "var r := ZzRule.new()",
        "test_by_scene": "var s := preload(\"res://s.tscn\")",
        "test_by_inherited_scene": "var s := load(\"res://s_more.tscn\")",
        "test_two_steps": "var b := ZzB.new()",
        "test_key": "Tuning.set_value(&\"zz/speed\", 2.0)",
        "test_comment": "pass # ZzA in a comment chooses nothing",
        "test_bus": "ZzBus.hit.emit()",
    }
    for name, line in tests.items():
        plant(game, "tests/%s.gd" % name, TEST % line)
    plant(game, "tests/qa/test_field.gd", "extends ZzHelper\n\n\nfunc test_it() -> void:\n\tholder.queue_free()\n")
    plant(game, "tests/qa/test_no_field.gd", "extends ZzHelper\n\n\nfunc test_it() -> void:\n\tother += 1\n")
    for i in range(FILLERS):
        plant(game, "tests/fill/test_fill%02d.gd" % i, TEST % "Tuning.set_value(&\"zz/pinned\", 0.0)")
    return game


def select(root, *args):
    """(exit code, the chosen tests' names, the output) of `select --root <root> <args>`."""
    run = subprocess.run([sys.executable, "-I", TOOL, "select", "--root", root, *args], capture_output=True, text=True,
                         encoding="utf-8")
    out = run.stdout + run.stderr
    line = [l for l in out.splitlines() if l.startswith("FILTER")][-1]
    chosen = {os.path.basename(p)[:-len(".gd")] for p in line[len("FILTER"):].strip().split(",") if p}
    return run.returncode, chosen, out


class AffectedTests(unittest.TestCase):

    def test_a_file_with_no_class_name_its_users_one_step_away(self):
        with Scratch() as root:
            project(root)
            code, chosen, out = select(root, "--paths", "core/mix.gd")
            self.assertEqual(code, 0, out)
            for name in ("test_direct", "test_by_preload_user", "test_by_load_user", "test_by_scene",
                         "test_by_inherited_scene"):
                self.assertIn(name, chosen, "%s: names the changed file or a file using it - %s" % (name, out))
            self.assertNotIn("test_two_steps", chosen, "two steps away at --hops 1: " + out)
            self.assertNotIn("test_by_format", chosen, "rule.gd loads rules/fast.gd, which preloads mix.gd: " + out)
            self.assertNotIn("test_comment", chosen, "a comment names nothing: " + out)
            self.assertNotIn("test_bus", chosen, out)
            self.assertIn("GAME 1", out.splitlines(), out)

    def test_two_steps_with_hops_2_and_the_changed_file_only_with_hops_0(self):
        with Scratch() as root:
            project(root)
            _code, chosen, out = select(root, "--paths", "core/mix.gd", "--hops", "2")
            self.assertIn("test_two_steps", chosen, "ZzB names ZzA, which preloads mix.gd: " + out)
            _code, chosen, out = select(root, "--paths", "core/mix.gd", "--hops", "0")
            self.assertIn("test_direct", chosen, out)
            self.assertNotIn("test_by_preload_user", chosen, "--hops 0: the users are not walked to - " + out)

    def test_a_helper_field_chooses_the_tests_using_it(self):
        with Scratch() as root:
            project(root)
            _code, chosen, out = select(root, "--paths", "a.gd")
            self.assertIn("test_field", chosen, "qa_helper's `holder: ZzA`, used by the test: " + out)
            self.assertNotIn("test_no_field", chosen, "the same helper, the field unused: " + out)
            _code, chosen, out = select(root, "--paths", "tests/qa/qa_helper.gd")
            self.assertTrue({"test_field", "test_no_field"} <= chosen, "the helper changed: all its tests - " + out)

    def test_a_knob_key_with_paths_and_a_pin_left_out(self):
        with Scratch() as root:
            project(root)
            _code, chosen, out = select(root, "--paths", "core/mix.gd")
            self.assertIn("test_key", chosen, "it names mix.gd's &\"zz/speed\": " + out)
            self.assertFalse(any(c.startswith("test_fill") for c in chosen), "&\"zz/pinned\" is a pin of most: " + out)
            self.assertIn("pin      zz/pinned of game/core/mix.gd left out", out, out)

    def test_an_autoload_by_its_name_a_scene_by_its_script_a_path_by_its_format(self):
        with Scratch() as root:
            project(root)
            _code, chosen, out = select(root, "--paths", "rules/fast.gd")
            self.assertIn("test_by_format", chosen, "ZzRule loads \"res://rules/%s.gd\": " + out)
            _code, chosen, out = select(root, "--paths", "bus.gd")
            self.assertEqual(chosen, {"test_bus"}, out)
            _code, chosen, out = select(root, "--paths", "s.gd")
            self.assertTrue({"test_by_scene", "test_by_inherited_scene"} <= chosen, "the scenes carry s.gd: " + out)

    def test_a_game_change_no_test_reaches_and_a_change_outside_game(self):
        with Scratch() as root:
            project(root)
            code, chosen, out = select(root, "--paths", "orphan.gd")
            self.assertEqual((code, chosen), (0, set()), out)
            self.assertIn("GAME 1", out.splitlines(), out)
            self.assertIn("no test chosen - check.ps1 -Changed fails on it", out, out)
            plant(root, "docs/x.md", "x\n")
            _code, chosen, out = select(root, "--paths", "docs/x.md")
            self.assertEqual(chosen, set(), out)
            self.assertIn("GAME 0", out.splitlines(), out)

    def test_the_diff_takes_the_keys_of_the_changed_lines_only(self):
        with Scratch() as root:
            game = project(root)
            git = ["git", "-C", root, "-c", "user.name=t", "-c", "user.email=t@t", "-c", "core.autocrlf=false"]
            for step in (["init", "-q"], ["add", "-A"], ["commit", "-q", "-m", "planted"]):
                subprocess.run(git + step, check=True, capture_output=True)
            try:
                plant(game, "orphan.gd", "class_name ZzOrphan\nextends RefCounted\n\nconst S := &\"zz/speed\"\n")
                _code, chosen, out = select(root)
                self.assertEqual(chosen, {"test_key"}, "the changed line's key: " + out)
                self.assertIn("GAME 1", out.splitlines(), out)
            finally:
                writable(os.path.join(root, ".git"))


def writable(folder):
    """git keeps its objects read-only: Windows removes them only writable (Scratch's rmtree)."""
    for parent, _dirs, names in os.walk(folder):
        for name in names:
            os.chmod(os.path.join(parent, name), stat.S_IWRITE | stat.S_IREAD)


if __name__ == "__main__":
    unittest.main()
