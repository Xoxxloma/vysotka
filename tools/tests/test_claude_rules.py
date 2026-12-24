"""The project's rules of Claude Code (.claude/rules/*.md) keep the documented form (code.claude.com/docs/en/memory,
«Organize rules with .claude/rules/»): the frontmatter's only field is `paths`, a rule without it loads in every
session, a rule with it when a matching file is read or edited; a file past 200 lines is followed worse and a
path-scoped one past 40 000 characters is cut. And the paths cover the game: a new folder of scripts under game/
without the rule would be written with no rule in the context.

    python tools/tests/test_claude_rules.py
"""
import os
import re
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tool_dirs import ROOT  # noqa: E402 - beside this test

RULES = os.path.join(ROOT, ".claude", "rules")
MAX_LINES = 200
MAX_CHARS = 40000


def rule(name):
    """(the frontmatter's fields {name: [values]}, the body) of a rules file."""
    with open(os.path.join(RULES, name), encoding="utf-8") as handle:
        text = handle.read()
    m = re.match(r"^---\n(.*?)\n---\n", text, re.S)
    if not m:
        return {}, text
    fields, key = {}, None
    for line in m.group(1).splitlines():
        head = re.match(r"^(\w+):\s*(.*)$", line)
        item = re.match(r'^\s+-\s+"?([^"]+)"?\s*$', line)
        if head:
            key = head.group(1)
            fields[key] = [head.group(2)] if head.group(2) else []
        elif item and key:
            fields[key].append(item.group(1))
    return fields, text[m.end():]


def script_folders():
    """The folders right under game/ that hold a script, however deep."""
    game = os.path.join(ROOT, "game")
    out = set()
    for name in os.listdir(game):
        folder = os.path.join(game, name)
        if os.path.isdir(folder) and not name.startswith("."):
            if any(f.endswith(".gd") for _d, _s, files in os.walk(folder) for f in files):
                out.add(name)
    return out


class Rules(unittest.TestCase):
    def test_the_three_rules_are_there_and_short(self):
        self.assertLessEqual({"gdscript.md", "process.md", "tests.md"}, set(os.listdir(RULES)))
        for name in os.listdir(RULES):
            with open(os.path.join(RULES, name), encoding="utf-8") as handle:
                text = handle.read()
            self.assertLessEqual(len(text.splitlines()), MAX_LINES, name)
            self.assertLessEqual(len(text), MAX_CHARS, name)

    def test_the_only_field_is_paths(self):
        for name in ("gdscript.md", "tests.md"):
            self.assertEqual(list(rule(name)[0]), ["paths"], name)

    def test_the_process_loads_in_every_session(self):
        fields, body = rule("process.md")
        self.assertEqual(fields, {})
        self.assertFalse(body.startswith("---"))

    def test_the_scripts_rule_covers_every_folder_of_the_game_but_the_tests(self):
        paths = rule("gdscript.md")[0]["paths"]
        self.assertIn("game/*.gd", paths)
        folders = set()
        for pattern in paths:
            m = re.match(r"^game/\{([^}]+)\}/\*\*/\*\.gd$", pattern)
            if m:
                folders |= set(m.group(1).split(","))
        self.assertNotIn("tests", folders)
        self.assertEqual(script_folders() - {"tests"} - folders, set(), "a folder of scripts the rule's paths do not name")
        self.assertFalse(any(p.startswith("game/**") or p.startswith("**") for p in paths), "a pattern would take the tests in")

    def test_the_tests_rule_is_the_tests(self):
        self.assertEqual(rule("tests.md")[0]["paths"], ["game/tests/**"])

    def test_the_projects_claude_md_points_at_them(self):
        with open(os.path.join(ROOT, "CLAUDE.md"), encoding="utf-8") as handle:
            text = handle.read()
        for name in ("process.md", "gdscript.md", "tests.md"):
            self.assertIn(".claude/rules/" + name, text)


if __name__ == "__main__":
    unittest.main()
