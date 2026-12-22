"""Checks of tools/code_rules.py by examples: what a rule catches and what it lets by (docs/engineering.md §1.1, §3.1,
§13).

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


def privates(text, path=PATH):
    """The lines of the `private` ratchet in a script's text."""
    return code_rules.counters(path, code_rules.code_lines(text)).get("private", [])


class PrivateRule(unittest.TestCase):
    """§4.3, §8.3: no other object's private `x._y`; an engine callback called on a node is the engine's open API."""

    def test_lets_by_engine_callbacks_called_on_a_node(self):
        text = "\n".join((
            "func test_tick() -> void:",
            "\tnode._process(0.1)",
            "\thero._physics_process(1.0 / 60.0)",
            "\tmenu._input(ev)",
            "\tmenu._unhandled_input(ev)",
            "\troom._ready()",
            "\tnode._notification(NOTIFICATION_PAUSED)",
            "\tbar._draw()",
            "\tbutton._gui_input(ev)",
            "\tnode._enter_tree()",
            "\tnode._exit_tree()",
            "\t$Hud._process (0.5)",
        ))
        self.assertEqual(privates(text, "game/tests/test_x.gd"), [])

    def test_catches_ordinary_privates(self):
        text = "\n".join((
            "func f(e: Node) -> void:",
            "\te._take_hit(3)",
            "\tvar n := e._hp",
            "\tPlaceFlats._flat(room)",
            "\tnode._processing(0.1)",
            "\tnode._ready_at",
            "\te.call(&\"_strike\")",
        ))
        self.assertEqual(privates(text), [2, 3, 4, 5, 6, 7])

    def test_an_engine_callback_not_called_is_caught(self):
        self.assertEqual(privates("func f() -> void:\n\tdone.connect(node._process)"), [2])

    def test_own_callbacks_are_not_counted(self):
        text = "\n".join((
            "func _ready() -> void:",
            "\tsuper._ready()",
            "\tself._helper()",
        ))
        self.assertEqual(privates(text), [])

    def test_a_callback_next_to_a_private_counts_only_the_private(self):
        self.assertEqual(privates("func f() -> void:\n\tnode._process(e._dt)"), [2])


LAYERS = [("drum/drum.gd", 1), ("drum/*", 4), ("run/*", 5)]
SUBLAYERS = "\n".join((
    "# a comment",
    "[systems] frame effects registry",
    "drum/trophies.gd drum/trophy_*.gd | registry | module Trophies",
    "drum/controller.gd | frame",
    "drum/trophy_old.gd | frame",
    "drum/registry.gd | registry",
    "drum/* | effects",
))


def edges(scripts, sublayers=SUBLAYERS, layers=LAYERS):
    """{(rule, path): [targets]} of the layer rules over scripts {path under game/: text}."""
    names = ["game/" + p for p in scripts]
    texts = {"game/" + p: t for p, t in scripts.items()}
    lines = {n: code_rules.code_lines(t) for n, t in texts.items()}
    subs, problems = code_rules.parse_sublayers(sublayers)
    assert not problems, problems
    found = code_rules.layer_edges(names, texts, lines, layers, subs)
    return {(rule, n[len("game/"):]): v for (rule, n), v in found.items()}


def script(name, *uses):
    return "class_name %s\nextends Node\n" % name + "".join("var _%d: %s\n" % (i, u) for i, u in enumerate(uses))


class SublayerRule(unittest.TestCase):
    """§1.1: inside a layer the kit and frame -> the content -> the assembler or registry; a script names its sublayer
    and below. A module (one class and its parts) sits at one sublayer, owner <-> part is legal."""

    def test_names_down_and_aside_are_legal(self):
        found = edges({
            "drum/controller.gd": script("Controller"),
            "drum/fire.gd": script("Fire", "Controller", "Fog"),
            "drum/fog.gd": script("Fog", "Fire"),
            "drum/registry.gd": script("Registry", "Fire", "Controller"),
        })
        self.assertNotIn(("sublayer-up", "drum/fire.gd"), found)
        self.assertNotIn(("sublayer-up", "drum/fog.gd"), found)
        self.assertNotIn(("sublayer-up", "drum/registry.gd"), found)

    def test_catches_a_name_up_the_sublayers(self):
        found = edges({
            "drum/controller.gd": script("Controller", "Fire", "Registry"),
            "drum/fire.gd": script("Fire", "Registry"),
            "drum/registry.gd": script("Registry"),
        })
        self.assertEqual(found[("sublayer-up", "drum/controller.gd")], ["drum/fire.gd", "drum/registry.gd"])
        self.assertEqual(found[("sublayer-up", "drum/fire.gd")], ["drum/registry.gd"])

    def test_a_preload_counts_as_a_name(self):
        found = edges({
            "drum/controller.gd": "extends Node\nconst FIRE := preload(\"res://drum/fire.gd\")\n",
            "drum/fire.gd": "extends Node\n",
        })
        self.assertEqual(found[("sublayer-up", "drum/controller.gd")], ["drum/fire.gd"])

    def test_owner_and_part_of_a_module_are_legal_both_ways(self):
        found = edges({
            "drum/trophies.gd": script("Trophies", "TrophySheet"),
            "drum/trophy_sheet.gd": script("TrophySheet", "Trophies"),
        })
        self.assertNotIn(("sublayer-up", "drum/trophies.gd"), found)
        self.assertNotIn(("sublayer-up", "drum/trophy_sheet.gd"), found)

    def test_a_part_takes_its_modules_sublayer_over_a_plain_row(self):
        found = edges({
            "drum/controller.gd": script("Controller", "TrophyOld"),
            "drum/trophy_old.gd": script("TrophyOld", "Trophies"),
            "drum/trophies.gd": script("Trophies"),
        })
        self.assertEqual(found[("sublayer-up", "drum/controller.gd")], ["drum/trophy_old.gd"])
        self.assertNotIn(("sublayer-up", "drum/trophy_old.gd"), found)

    def test_other_layers_are_left_to_the_layer_rules(self):
        found = edges({
            "drum/drum.gd": script("Drum", "Fire"),
            "drum/fire.gd": script("Fire", "Drum", "Director"),
            "run/director.gd": script("Director", "Fire", "Plan"),
            "run/plan.gd": script("Plan", "Director"),
        })
        self.assertEqual(found[("layer-up", "drum/drum.gd")], ["drum/fire.gd"])
        self.assertEqual(found[("layer-up", "drum/fire.gd")], ["run/director.gd"])
        self.assertEqual([k for k in found if k[0] == "sublayer-up"], [])

    def test_a_script_no_row_matches_is_a_gap(self):
        subs, _problems = code_rules.parse_sublayers("[systems] frame\ndrum/controller.gd | frame")
        gaps = code_rules.sublayer_gaps(["game/drum/controller.gd", "game/drum/fire.gd", "game/drum/drum.gd",
                                         "game/run/plan.gd", "game/tests/test_x.gd"], LAYERS, subs)
        self.assertEqual(gaps, [("drum/fire.gd", "systems")])

    def test_bad_rows_are_problems(self):
        _subs, problems = code_rules.parse_sublayers("\n".join((
            "drum/x.gd | frame",
            "[nowhere] a",
            "[systems] frame effects",
            "drum/a.gd | registry",
            "drum/b.gd | frame | owner B",
            "drum/c.gd | frame | module C",
            "drum/d.gd | effects | module C",
            "[systems] again",
        )))
        self.assertEqual([p.split(":")[0] for p in problems],
                         ["line 1", "line 2", "line 4", "line 5", "line 7", "line 8"])

    def test_the_projects_list_is_whole(self):
        root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
        subs, problems = code_rules.load_sublayers(os.path.join(root, "tools", code_rules.SUBLAYERS))
        self.assertEqual(problems, [])
        self.assertEqual(sorted(code_rules.LAYER_NAMES[k] for k in subs), ["actors", "run", "systems", "world"])


if __name__ == "__main__":
    unittest.main()
