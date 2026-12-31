"""tools/art_gaps.py reads GDScript through code_rules.code_lines: a change of that line's shape broke the build's
art check (K4 of task 111: three values, art_gaps unpacked two). The cut of comments, file kind by file kind.

    python tools/tests/test_art_gaps.py
"""
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tool_dirs import TOOLS  # noqa: E402 - beside this test

sys.path.insert(0, TOOLS)
from art_gaps import without_comments  # noqa: E402


class WithoutComments(unittest.TestCase):
    def test_gdscript_keeps_code_and_strings_drops_comments(self):
        text = 'const A := preload("res://a.glb")  # "res://b.glb"\n# res://c.glb\nvar s := "x # y"\n'
        out = without_comments("x.gd", text)
        self.assertIn("res://a.glb", out)
        self.assertNotIn("res://b.glb", out)
        self.assertNotIn("res://c.glb", out)
        self.assertIn('"x # y"', out)

    def test_shader_drops_both_comment_kinds(self):
        out = without_comments("x.gdshader", "uniform float a; // res://b.png\n/* res://c.png */ float b;\n")
        self.assertNotIn("res://b.png", out)
        self.assertNotIn("res://c.png", out)
        self.assertIn("float b;", out)


if __name__ == "__main__":
    unittest.main()
