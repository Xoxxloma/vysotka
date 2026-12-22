"""Checks of tools/code_rules.py by examples: what a rule catches and what it lets by (docs/engineering.md §3.1, §13).

    python tools/tests/test_code_rules.py
"""
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import code_rules  # noqa: E402 - the folder above

PATH = "game/run/example.gd"


def calls(text, path=PATH):
    """The lines of the `call` ratchet in a script's text."""
    return code_rules.counters(path, code_rules.code_lines(text)).get("call", [])


class CallRule(unittest.TestCase):
    """§3.1: no method called by its name on an object; a Callable called with a string argument is allowed."""

    def test_catches_a_method_by_name(self):
        text = "\n".join((
            "func f(enemy: Node) -> void:",
            "\tenemy.call(&\"make_elite\")",
            "\tctx.hero.call(&\"teleport\", Vector3.ZERO)",
            "\tcall(&\"own\")",
            "\t(revive as Object).call(\"give\", 1)",
            "\tvar n := int(node.call(&\"step\"))",
        ))
        self.assertEqual(calls(text), [2, 3, 4, 5, 6])

    def test_lets_by_a_callable_parameter(self):
        text = "\n".join((
            "static func apply(taken: Dictionary, add: Callable) -> void:",
            "\tadd.call(&\"style/dash_ram\", Tuning.Op.SET, 1.0)",
        ))
        self.assertEqual(calls(text), [])

    def test_lets_by_a_parameter_on_a_wrapped_signature(self):
        text = "\n".join((
            "static func apply(taken: Dictionary,",
            "\t\tadd: Callable = Callable()) -> void:",
            "\tadd.call(&\"crit/mult\", Tuning.Op.SET, 2.0)",
        ))
        self.assertEqual(calls(text), [])

    def test_lets_by_callable_vars_and_lambdas(self):
        text = "\n".join((
            "var on_hit: Callable",
            "var made := Callable(self, &\"x\")",
            "func f(taken: Dictionary) -> void:",
            "\tvar has := func(id: StringName) -> bool: return int(taken.get(id, 0)) > 0",
            "\tvar knob = func(key: String) -> int: return 1",
            "\tif has.call(&\"dash_ram\"):",
            "\t\ton_hit.call(&\"a\")",
            "\tmade.call(\"b\")",
            "\tknob.call(\"forks\")",
        ))
        self.assertEqual(calls(text), [])

    def test_a_callable_name_elsewhere_lets_by_only_the_bare_name(self):
        text = "\n".join((
            "func f(add: Callable) -> void:",
            "\tctx.add.call(&\"x\")",
            "\tself.add.call(&\"y\")",
            "\tadd.call(&\"z\")",
        ))
        self.assertEqual(calls(text), [2, 3])

    def test_a_name_not_declared_callable_is_caught(self):
        text = "\n".join((
            "var _norm: RefCounted",
            "var _lines: GDScript",
            "func make() -> Callable:",
            "\treturn _norm.call(&\"record\")",
            "func g() -> void:",
            "\t_lines.call(&\"line\", 1)",
            "\tvar label := \"add: Callable\"",
            "\tadd.call(&\"w\")",
        ))
        self.assertEqual(calls(text), [4, 6, 8])

    def test_strings_and_comments_count_nothing(self):
        text = "\n".join((
            "func f() -> void:",
            "\tprint(\"x.call(&\\\"y\\\")\")  # enemy.call(&\"z\")",
        ))
        self.assertEqual(calls(text), [])

    def test_tests_are_not_counted(self):
        self.assertEqual(calls("func f(e: Node) -> void:\n\te.call(&\"x\")", "game/tests/test_x.gd"), [])


if __name__ == "__main__":
    unittest.main()
