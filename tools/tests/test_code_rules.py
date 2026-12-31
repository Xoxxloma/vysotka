"""Checks of tools/code_rules.py by examples: what a rule catches and what it lets by (docs/engineering.md §1.1, §3.1,
§13; the rules' table docs/tasks/112_target_plan.md §3.1): a planted violation is caught, the legal form is not.

    python tools/tests/test_code_rules.py
"""
import contextlib
import io
import os
import subprocess
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import code_rules  # noqa: E402 - the folder above
import code_rules_graph as graph  # noqa: E402 - the folder above
from art import texture_import  # noqa: E402 - the folder above
from tool_dirs import Scratch, plant  # noqa: E402 - beside this file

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

    def test_tests_are_counted_but_the_runner(self):
        text = "func f(e: Node) -> void:\n\te.call(&\"x\")"
        self.assertEqual(calls(text, "game/tests/test_x.gd"), [2])
        self.assertEqual(calls(text, "game/tests/test_runner.gd"), [])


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
    subs, problems = graph.parse_sublayers(sublayers)
    assert not problems, problems
    found = graph.layer_edges(names, texts, lines, layers, subs)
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
        subs, _problems = graph.parse_sublayers("[systems] frame\ndrum/controller.gd | frame")
        gaps = graph.sublayer_gaps(["game/drum/controller.gd", "game/drum/fire.gd", "game/drum/drum.gd",
                                         "game/run/plan.gd", "game/tests/test_x.gd"], LAYERS, subs)
        self.assertEqual(gaps, [("drum/fire.gd", "systems")])

    def test_bad_rows_are_problems(self):
        _subs, problems = graph.parse_sublayers("\n".join((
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
        self.assertEqual(sorted(graph.LAYER_NAMES[k] for k in subs), ["actors", "run", "systems", "world"])


def rule_lines(text, rule, path=PATH, world=None):
    """The lines a rule counts in a script's text (the per-file rules)."""
    return code_rules.counters(path, code_rules.code_lines(text), world).get(rule, [])


def tree_of(scripts):
    """A graph.Tree of scripts {path under game/: text}."""
    names = sorted("game/" + p for p in scripts)
    texts = {"game/" + p: t for p, t in scripts.items()}
    return graph.Tree(names, texts, {n: code_rules.code_lines(t) for n, t in texts.items()})


class SizeRule(unittest.TestCase):
    """Decision 6: 700/60 a warning (the slice lists what the file does); a function over 80 an error with no
    exception; a file over 1000 an error unless listed with its reason (the author 23.12)."""

    def judge(self, items, listed=None):
        out = ([], [], [])
        listed = listed or {}
        code_rules.judge_items(items, listed, set(code_rules.ROLES), "2026-12-23", out)
        return out

    def test_over_80_in_the_game_is_an_error_even_listed(self):
        target = "game/run/x.gd::f"
        listed = {("func", target): {"owner": "game-developer", "until": "step 3", "max": 90, "note": ""}}
        errors, _w, _n = self.judge({("func", target): (81, "81 lines")}, listed)
        self.assertEqual(len(errors), 1)
        self.assertIn("no exception", errors[0])

    def test_a_game_file_over_1000_unlisted_is_an_error(self):
        errors, _w, _n = self.judge({("file", "game/run/x.gd"): (1001, "1001 lines")})
        self.assertEqual(len(errors), 1)
        self.assertIn("why:", errors[0])

    def test_a_game_file_over_1000_listed_without_a_reason_is_an_error(self):
        listed = {("file", "game/run/x.gd"): {"owner": "game-developer", "until": "step 6", "max": 1100, "note": "max 1100"}}
        errors, _w, _n = self.judge({("file", "game/run/x.gd"): (1001, "1001 lines")}, listed)
        self.assertEqual(len(errors), 1)

    def test_a_game_file_over_1000_listed_with_its_reason_is_a_warning_until_it_grows(self):
        listed = {("file", "game/run/x.gd"): {"owner": "game-developer", "until": "2027-06-01", "max": 1100,
                                             "note": "max 1100 | why: one responsibility - the run's dispatcher"}}
        errors, warnings, _n = self.judge({("file", "game/run/x.gd"): (1050, "1050 lines")}, listed)
        self.assertEqual((errors, len(warnings)), ([], 1))
        errors, _w, _n = self.judge({("file", "game/run/x.gd"): (1101, "1101 lines")}, listed)
        self.assertEqual(len(errors), 1)

    def test_an_old_test_over_80_listed_is_a_warning_until_it_grows(self):
        target = "game/tests/test_x.gd::test_y"
        listed = {("func", target): {"owner": "game-qa-setup", "until": "step 6", "max": 90, "note": ""}}
        errors, warnings, _n = self.judge({("func", target): (85, "85 lines")}, listed)
        self.assertEqual((errors, len(warnings)), ([], 1))
        errors, _w, _n = self.judge({("func", target): (91, "91 lines")}, listed)
        self.assertEqual(len(errors), 1)

    def test_the_scan_warns_over_60_and_errs_over_80(self):
        body = "".join("\tvar a%d := %d\n" % (i, i) for i in range(70))
        with Scratch() as root:
            plant(root, "game/run/x.gd", "extends Node\nfunc f() -> void:\n" + body)
            items, _r, _c, _d, sizes = code_rules.scan(root, [])
        self.assertEqual([s[:2] for s in sizes], [("func", "game/run/x.gd::f")])
        self.assertEqual(items, {})
        with Scratch() as root:
            plant(root, "game/run/x.gd", "extends Node\nfunc f() -> void:\n" + body + body)
            items, _r, _c, _d, _s = code_rules.scan(root, [])
        self.assertIn(("func", "game/run/x.gd::f"), items)


class PrivateInModule(unittest.TestCase):
    """§4.3: a host reaching into its part's private is counted, the module's own parts included."""

    def test_host_and_part_privates_count(self):
        text = "func f() -> void:\n\t_unstuck._last_separation = 1.0\n\tvar n := e._path\n"
        self.assertEqual(privates(text, "game/enemies/enemy.gd"), [2, 3])


class StringAccessRule(unittest.TestCase):
    """§3.1: a member by its name - .get/.set(&"x") not on a dictionary, a shared meta key, connect by name,
    has_signal, get_script_constant_map, load of a script."""

    def test_catches_names_on_objects(self):
        text = "\n".join((
            "func f(enemy: Node3D, waves: Node) -> void:",
            "\tvar r = enemy.get(&\"role\")",
            "\tpips.set(&\"top\", 3)",
            "\twaves.connect(&\"enemy_spawned\", _on)",
            "\tif waves.has_signal(&\"x\"): pass",
            "\tvar m = script.get_script_constant_map()",
            "\tvar s = load(\"res://run/x.gd\")",
            "\tvar k = enemy.get_meta(Arena.META_KIND)",
            "\tvar o = enemy.get_meta(&\"prop\")",
        ))
        world = code_rules.World(shared_meta=frozenset(("prop",)))
        self.assertEqual(rule_lines(text, "string-access", world=world), [2, 3, 4, 5, 6, 7, 8, 9])

    def test_lets_by_dictionaries_signals_and_own_keys(self):
        text = "\n".join((
            "const ROWS := {&\"a\": 1}",
            "func f(info: Dictionary, row) -> void:",
            "\tvar a = info.get(&\"who\")",
            "\tvar b = row.get(&\"x\", 0)",
            "\tvar c = ROWS.get(&\"a\")",
            "\tdied.connect(_on_died)",
            "\tvar s = load(\"res://art/x.tscn\")",
            "\tset_meta(META_OWN, 1)",
            "\tvar o = get_meta(&\"mine\")",
        ))
        self.assertEqual(rule_lines(text, "string-access", world=code_rules.World(shared_meta=frozenset(("prop",)))), [])


class BoundaryTypeRule(unittest.TestCase):
    """§3.5, П3: the types at a boundary are the core's classes, not an erased Node or a Dictionary."""

    def test_catches_loose_signals_params_and_dictionary_returns(self):
        text = "\n".join((
            "signal enemy_hit(enemy: Node3D, hit: HitInfo)",
            "signal room_started(info: Dictionary)",
            "signal said(what)",
            "func f(enemy: Node3D, _target: Node) -> void:",
            "\tpass",
            "func room_info() -> Dictionary:",
            "\treturn {}",
        ))
        self.assertEqual(rule_lines(text, "boundary-type"), [1, 2, 3, 4, 4, 6])

    def test_lets_by_typed_signals_private_and_other_params(self):
        text = "\n".join((
            "signal enemy_hit(enemy: Actor, hit: HitInfo)",
            "signal cleared",
            "signal _inner(x: Node)",
            "func f(enemy: Actor, node: Node3D) -> void:",
            "\tpass",
            "func _rows() -> Dictionary:",
            "\treturn {}",
            "func info() -> RoomInfo:",
            "\treturn null",
        ))
        self.assertEqual(rule_lines(text, "boundary-type"), [])


class StaticStateRule(unittest.TestCase):
    """§6.1, П2: a static var is a cache, a registry or a service's slot - in every folder of the game."""

    def test_catches_state_in_any_folder(self):
        text = "static var _held: Array = []\nstatic var current: Mark\nstatic var _offered: int = 0\n"
        self.assertEqual(rule_lines(text, "static-state", "game/ui/x.gd"), [2, 3])

    def test_lets_by_caches_registries_and_slots(self):
        text = "\n".join((
            "static var _cache: Dictionary = {}",
            "static var _mat: StandardMaterial3D",
            "static var _registry: Dictionary = {}",
            "static var instance: Node",
            "static var _swing: Animation",
        ))
        self.assertEqual(rule_lines(text, "static-state", "game/art/x.gd"), [])
        self.assertEqual(rule_lines("static var _held: int = 0", "static-state", "game/tests/test_x.gd"), [])


class HealthAndEmitRules(unittest.TestCase):
    """П7, П6: health is written by its methods; another object's signal is not emitted from outside, but Events."""

    def test_catches_writes_and_foreign_emits(self):
        text = "\n".join((
            "func f(hero: Hero) -> void:",
            "\thero.health.hp = 10.0",
            "\t_health.max_hp += 5.0",
            "\thero.health.died.emit()",
            "\tenemy.emit_signal(&\"died\")",
        ))
        self.assertEqual(rule_lines(text, "health-write"), [2, 3])
        self.assertEqual(rule_lines(text, "foreign-emit"), [4, 5])

    def test_lets_by_reads_own_signals_and_the_bus(self):
        text = "\n".join((
            "func f(hero: Hero) -> void:",
            "\tif hero.health.hp == 0.0: pass",
            "\tdied.emit()",
            "\tself.died.emit()",
            "\tEvents.enemy_died.emit(self, hit)",
        ))
        self.assertEqual(rule_lines(text, "health-write"), [])
        self.assertEqual(rule_lines(text, "foreign-emit"), [])
        self.assertEqual(rule_lines("func f() -> void:\n\thp = 1.0\n\thealth.hp = 2.0", "health-write",
                                    "game/core/health.gd"), [])


class TuningFlagRule(unittest.TestCase):
    """П2: a card's presence lives on RunState, not as a SET modifier on a knob */on."""

    def test_catches_a_set_on_an_on_knob(self):
        text = "func f(add: Callable) -> void:\n\tadd.call(&\"belt/on\", Tuning.Op.SET, 1.0)\n"
        self.assertEqual(rule_lines(text, "tuning-flag"), [2])

    def test_lets_by_other_knobs_and_ops(self):
        text = "\n".join((
            "func f(add: Callable) -> void:",
            "\tadd.call(&\"belt/power\", Tuning.Op.SET, 1.0)",
            "\tadd.call(&\"belt/on\", Tuning.Op.ADD, 1.0)",
            "\tvar on := Tuning.f(&\"belt/on\")",
        ))
        self.assertEqual(rule_lines(text, "tuning-flag"), [])


class TickSearchRule(unittest.TestCase):
    """§11.2: no tree search in a tick; a group by Groups.*, not by its literal."""

    def test_catches_a_search_in_a_tick_and_a_group_literal(self):
        text = "\n".join((
            "func _process(delta: float) -> void:",
            "\tvar all := get_tree().get_nodes_in_group(Groups.ENEMIES)",
            "\tvar hud := get_node(\"Hud\")",
            "func _ready() -> void:",
            "\tadd_to_group(&\"enemies\")",
        ))
        self.assertEqual(rule_lines(text, "tick-search"), [2, 3, 5])

    def test_lets_by_a_search_out_of_the_tick_by_groups(self):
        text = "\n".join((
            "func _ready() -> void:",
            "\t_hud = get_node(^\"Hud\")",
            "\tadd_to_group(Groups.ENEMIES)",
            "func _process(delta: float) -> void:",
            "\t_hud.visible = true",
        ))
        self.assertEqual(rule_lines(text, "tick-search"), [])

    def test_catches_a_search_in_what_the_tick_calls_through_the_file(self):
        text = "\n".join((
            "func _process(delta: float) -> void:",
            "\t_step(delta)",
            "func _step(delta: float) -> void:",
            "\tvar hero := get_tree().get_first_node_in_group(Groups.PLAYER)",
            "\tself._near()",
            "func _near() -> void:",
            "\tvar all := get_tree().get_nodes_in_group(Groups.ENEMIES)",
            "func _ready() -> void:",
            "\t_hud = get_node(^\"Hud\")",
            "func _on_hit() -> void:",
            "\tvar x := find_child(\"X\")",
        ))
        self.assertEqual(rule_lines(text, "tick-reach"), [4, 7])
        self.assertEqual(rule_lines(text, "tick-search"), [])

    def test_lets_by_another_object_s_function_of_the_same_name(self):
        text = "\n".join((
            "func _physics_process(delta: float) -> void:",
            "\t_body._step(delta)",
            "\tvar s := \"_step(\"",
            "func _step(delta: float) -> void:",
            "\tvar hero := get_tree().get_first_node_in_group(Groups.PLAYER)",
        ))
        self.assertEqual(rule_lines(text, "tick-reach"), [])


class TestsRules(unittest.TestCase):
    """§3.1 in tests (but the runner), §8.4: a knob's default not pinned by its literal."""

    def test_calls_by_name_count_in_tests_but_the_runner(self):
        text = "func test_x() -> void:\n\thero.call(&\"teleport\")\n\tif hero.has_method(&\"x\"): pass\n"
        self.assertEqual(rule_lines(text, "call", "game/tests/test_x.gd"), [2])
        self.assertEqual(rule_lines(text, "has-method", "game/tests/test_x.gd"), [3])
        self.assertEqual(rule_lines(text, "call", "game/tests/test_runner.gd"), [])
        self.assertEqual(rule_lines(text, "call", "game/tests/test_case.gd"), [])

    def test_catches_a_default_checked_by_its_literal(self):
        text = "\n".join((
            "func test_x() -> void:",
            "\tcheck_near(Tuning.default_of(&\"boss/hp\"), 2700.0, \"boss/hp\")",
            "\tcheck_eq(Tuning.default_of(&\"a/b\"),",
            "\t\t3.0, \"wrapped\")",
            "\tfor row in [[&\"a/b\", 1.0]]:",
            "\t\tcheck_near(float(Tuning.default_of(row[0])), row[1], \"table\")",
            "\tcheck(Tuning.default_of(&\"a/c\") == 4.0, \"compared\")",
        ))
        self.assertEqual(rule_lines(text, "test-default-literal", "game/tests/test_x.gd"), [2, 3, 6, 7])

    def test_lets_by_behaviour_checked_against_the_default(self):
        text = "\n".join((
            "func test_x() -> void:",
            "\tcheck_near(hero.speed(), Tuning.default_of(&\"player/speed\"), \"runs at the default\")",
            "\tcheck_near(Tuning.f(&\"boss/hp\"), 2700.0, \"the value read\")",
        ))
        self.assertEqual(rule_lines(text, "test-default-literal", "game/tests/test_x.gd"), [])

    def test_the_shared_pins_do_not_come_back(self):
        clean = "\n".join((
            "class_name TestCase",
            "const OLD_HERO := {&\"player/max_hp\": 100.0}",
            "func pinned() -> Dictionary:",
            "\treturn {}",
            "func _clean_meta() -> void:",
            "\tif FileAccess.file_exists(meta_test_path()):",
            "\t\tpass",
        ))
        back = "\n".join((
            "class_name TestCase",
            "const LEGACY_PINS := {&\"t2boss/brigade\": 0.0}",
            "# LEGACY_PINS in a comment is no pin",
            "func listed() -> String:",
            "\treturn FileAccess.get_file_as_string(\"res://tests/old.txt\")",
        ))
        with Scratch() as root:
            plant(root, code_rules.TEST_CASE, clean)
            out = ([], [], [])
            code_rules.judge_legacy_pins(root, out)
            self.assertEqual(out[0], [])
            plant(root, code_rules.TEST_CASE, back)
            plant(root, code_rules.LEGACY_PINS, "tests/qa/test_qa_x.gd\n")
            out = ([], [], [])
            code_rules.judge_legacy_pins(root, out)
        self.assertEqual(len(out[0]), 3, out[0])
        self.assertIn(code_rules.LEGACY_PINS, out[0][0])
        self.assertIn("%s:2:" % code_rules.TEST_CASE, out[0][1])
        self.assertIn("%s:5:" % code_rules.TEST_CASE, out[0][2])


class RawTextures(unittest.TestCase):
    """s11.5: the 3D world's pictures are compressed for the video card; the screens' pictures are not asked."""

    RAW = "\n".join(("[remap]", "", "importer=\"texture\"", "", "[params]", "", "compress/mode=0",
                     "compress/high_quality=false", "mipmaps/generate=true", "process/size_limit=0", ""))
    SET = RAW.replace("mode=0", "mode=2").replace("quality=false", "quality=true")

    def test_a_raw_picture_of_the_world_is_an_error_until_it_is_set(self):
        with Scratch() as root:
            plant(root, "game/art/props/lamp/model_0.jpg.import", self.RAW)
            plant(root, "game/art/props/lamp/model.glb.import", "importer=\"scene\"\n")
            plant(root, "game/art/ui/icon.png.import", self.RAW)
            out = ([], [], [])
            code_rules.judge_textures(root, out)
            self.assertEqual(len(out[0]), 1, out[0])
            self.assertIn("texture-raw game/art/props/lamp/model_0.jpg.import", out[0][0])
            self.assertEqual(texture_import.fix(root), ["game/art/props/lamp/model_0.jpg.import"])
            out = ([], [], [])
            code_rules.judge_textures(root, out)
            kept = code_rules.read(os.path.join(root, "game", "art", "ui", "icon.png.import"))
        self.assertEqual(out[0], [])
        self.assertIn("compress/mode=0", kept)

    def test_a_prop_s_picture_is_held_to_1024_but_what_is_seen_close_is_whole(self):
        with Scratch() as root:
            plant(root, "tools/texture_full.txt", "# note\nprops/desk | the basement\n")
            for path in ("props/lamp", "props/desk", "textures/floor"):
                plant(root, "game/art/%s/model_0.jpg.import" % path, self.SET)
            out = ([], [], [])
            code_rules.judge_textures(root, out)
            self.assertEqual(len(out[0]), 1, out[0])
            self.assertIn("props/lamp/model_0.jpg.import: process/size_limit=1024", out[0][0])
            self.assertEqual(texture_import.fix(root), ["game/art/props/lamp/model_0.jpg.import"])
            plant(root, "game/art/props/desk/model_0.jpg.import", self.SET.replace("limit=0", "limit=1024"))
            self.assertEqual(texture_import.fix(root), ["game/art/props/desk/model_0.jpg.import"], "listed: whole again")

    def test_the_house_s_pictures_too_but_for_the_settings_listed_as_a_picture_s_own(self):
        with Scratch() as root:
            plant(root, "tools/texture_own.txt", "# note\ntower/city.png | mipmaps | never smaller\n")
            for name in ("wall", "city"):
                plant(root, "game/art/tower/%s.png.import" % name, self.RAW.replace("generate=true", "generate=false"))
            lacks = dict(code_rules.raw_textures(root))
            self.assertIn(("mipmaps/generate", "true"), lacks["game/art/tower/wall.png.import"])
            self.assertEqual([key for key, _value in lacks["game/art/tower/city.png.import"]],
                             ["compress/mode", "compress/high_quality"], "its mipmaps are its own, the compression is not")


class ForeignIdRule(unittest.TestCase):
    """П4, П10: a content's name lives in its files, its registry and its tier's data - not in another module."""

    SCRIPTS = {
        "run/roles.gd": "\n".join((
            "class_name Roles",
            "const WELDER := &\"welder\"",
            "const TABLE: Dictionary[StringName, Array] = {",
            "\tWELDER: [\"res://enemies/welder.tscn\", \"res://enemies/welder.gd\", 2, 1],",
            "}",
        )),
        "run/tier_def.gd": "class_name TierDef\nconst BRIGADE := &\"brigade\"\nconst TABLE := {}\n",
        "drum/module_db.gd": "class_name ModuleDb\nconst ROWS := [{\"id\": &\"harpoon\"}]\n",
        "run/decree.gd": "class_name Decree\n",
        "run/decrees/jog.gd": "extends Decree\n",
        "run/decrees/jog_floor.gd": "extends RefCounted\n",
        "enemies/welder.gd": "class_name Welder\nextends Node\nconst ROLE := &\"welder\"\n",
    }

    def world(self):
        texts = {"game/" + p: t for p, t in self.SCRIPTS.items()}
        tree = tree_of(self.SCRIPTS)
        return code_rules.World(catalog=graph.content_catalog(texts, tree.classes, {}, []))

    def test_catches_names_in_another_module(self):
        text = "\n".join((
            "func f(e: Node, boss: StringName) -> void:",
            "\tif e is Welder: pass",
            "\tvar r := &\"welder\"",
            "\tif r == Roles.WELDER: pass",
            "\tif boss == TierDef.BRIGADE: pass",
            "\tvar m := &\"harpoon\"",
            "\tvar d := &\"jog\"",
            "\tvar n := Welder.ROLE",
        ))
        self.assertEqual(rule_lines(text, "foreign-id", "game/audio/x.gd", self.world()), [2, 3, 4, 5, 6, 7, 8])

    def test_a_decree_is_a_script_of_its_folder_from_decree(self):
        text = "func f() -> void:\n\tvar d := &\"jog\"\n\tvar h := &\"jog_floor\"\n"
        self.assertEqual(rule_lines(text, "foreign-id", "game/audio/x.gd", self.world()), [2])
        self.assertEqual(rule_lines(text, "foreign-id", "game/run/decrees/jog_floor.gd", self.world()), [])

    def test_lets_by_own_files_registries_and_tests(self):
        text = "func f() -> void:\n\tvar r := &\"welder\"\n\tvar m := &\"harpoon\"\n\tvar d := &\"jog\"\n"
        world = self.world()
        self.assertEqual(rule_lines(text, "foreign-id", "game/art/welder_look.gd", world), [3, 4])
        self.assertEqual(rule_lines("func f(e) -> void:\n\tif e is Welder: pass", "foreign-id",
                                    "game/art/welder_look.gd", world), [])
        self.assertEqual(rule_lines(text, "foreign-id", "game/run/roles.gd", world), [])
        self.assertEqual(rule_lines(text, "foreign-id", "game/run/tier_def.gd", world), [])
        self.assertEqual(rule_lines(text, "foreign-id", "game/tests/test_x.gd", world), [])
        self.assertEqual(rule_lines("func f() -> void:\n\tvar m := &\"harpoon\"", "foreign-id",
                                    "game/drum/harpoon_effect.gd", world), [])


class ForeignIdRegistryFiles(unittest.TestCase):
    """The files a content's registry row names by path are its own (TierDef.BOSSES' room, intro and body scene's
    script; Roles.TABLE's script; ModuleDb's effect), whatever their names; a file of the same name the row does not
    name stays foreign."""

    SCRIPTS = {
        "run/tier_def.gd": "\n".join((
            "class_name TierDef",
            "const TRIO := &\"trio\"",
            "const BOSSES: Dictionary[StringName, Dictionary] = {",
            "\tTRIO: {",
            "\t\t\"id\": TRIO, \"scene\": \"res://enemies/boss.tscn\",",
            "\t\t\"room\": \"res://run/bosses/trio_room.gd\", \"intro\": \"res://story/boss_intro.gd\",",
            "\t},",
            "}",
            "const TABLE := {}",
        )),
        "run/roles.gd": "\n".join((
            "class_name Roles",
            "const WELDER := &\"welder\"",
            "const TABLE: Dictionary[StringName, Array] = {",
            "\tWELDER: [\"res://enemies/welder.tscn\", \"res://enemies/arc_man.gd\", 2, 1],",
            "}",
        )),
        "drum/module_db.gd": "class_name ModuleDb\nconst ROWS := [\n\t{\n\t\t\"id\": &\"harpoon\", "
                             "\"effect\": \"res://drum/effects/hook.gd\",\n\t},\n\t{\n\t\t\"id\": &\"ram\",\n\t},\n]\n",
        "enemies/boss.gd": "class_name Boss\nextends Node\n",
    }
    SCENE = "\n".join((
        "[gd_scene load_steps=3 format=3]",
        "[ext_resource type=\"Script\" path=\"res://core/health.gd\" id=\"2_health\"]",
        "[ext_resource type=\"Script\" path=\"res://enemies/boss.gd\" id=\"1_script\"]",
        "[node name=\"Boss\" type=\"CharacterBody3D\"]",
        "script = ExtResource(\"1_script\")",
        "[node name=\"Health\" type=\"Node\" parent=\".\"]",
        "script = ExtResource(\"2_health\")",
        "",
    ))
    LAYERS = [("enemies/*", graph.LAYER_NAMES.index("actors"))]
    SUBLAYERS = "[actors] base bosses\nenemies/boss.gd | bosses\n"
    USE = "func f(e: Node) -> void:\n\tif e is Boss: pass\n\tvar b := TierDef.TRIO\n\tvar r := Roles.WELDER\n"

    def world(self):
        texts = {"game/" + p: t for p, t in self.SCRIPTS.items()}
        subs = graph.parse_sublayers(self.SUBLAYERS)[0]
        catalog = graph.content_catalog(texts, tree_of(self.SCRIPTS).classes, subs, self.LAYERS,
                                        {"res://enemies/boss.tscn": self.SCENE})
        return code_rules.World(catalog=catalog)

    def test_a_boss_rows_room_intro_and_body_are_the_bosses_own(self):
        world = self.world()
        # The room: her class and her id are its own; a role it calls is not.
        self.assertEqual(rule_lines(self.USE, "foreign-id", "game/run/bosses/trio_room.gd", world), [4])
        # The intro: named by her row, though its name is neither «trio» nor «boss»'s prefix for the id.
        self.assertEqual(rule_lines(self.USE, "foreign-id", "game/story/boss_intro.gd", world), [4])
        # The body's scene's root script: her id is its own; the scene's other scripts are not.
        self.assertEqual(rule_lines(self.USE, "foreign-id", "game/enemies/boss.gd", world), [4])
        self.assertEqual(rule_lines(self.USE, "foreign-id", "game/core/health.gd", world), [2, 3, 4])

    def test_a_file_of_the_same_name_the_row_does_not_name_stays_foreign(self):
        world = self.world()
        # ui/trio_room.gd: the id's prefix still makes TierDef.TRIO its own (the old rule), her class is foreign.
        self.assertEqual(rule_lines(self.USE, "foreign-id", "game/ui/trio_room.gd", world), [2, 4])
        self.assertEqual(rule_lines(self.USE, "foreign-id", "game/run/bosses/brigade_room.gd", world), [2, 3, 4])

    def test_a_roles_script_and_a_modules_effect_are_their_own(self):
        world = self.world()
        text = "func f() -> void:\n\tvar r := &\"welder\"\n\tvar m := &\"harpoon\"\n\tvar n := &\"ram\"\n"
        self.assertEqual(rule_lines(text, "foreign-id", "game/enemies/arc_man.gd", world), [3, 4])
        self.assertEqual(rule_lines(text, "foreign-id", "game/drum/effects/hook.gd", world), [2, 4])
        self.assertEqual(rule_lines(text, "foreign-id", "game/drum/effects/hook_look.gd", world), [2, 3, 4])

    def test_the_scan_reads_the_rows_scenes_from_disk(self):
        with Scratch() as root:
            for path, text in self.SCRIPTS.items():
                plant(root, "game/" + path, text)
            plant(root, "game/enemies/boss.tscn", self.SCENE)
            room = "extends Node\nfunc f(e: Node) -> void:\n\tif e is Boss: pass\n"
            plant(root, "game/run/bosses/trio_room.gd", room)
            plant(root, "game/ui/trio_room.gd", room)
            ratchets = code_rules.scan(root, self.LAYERS, graph.parse_sublayers(self.SUBLAYERS)[0])[1]
        self.assertEqual(ratchets.get(("foreign-id", "game/run/bosses/trio_room.gd"), []), [])
        self.assertEqual(ratchets.get(("foreign-id", "game/ui/trio_room.gd"), []), [3])


HOST = "class_name Host\nextends Node\nconst PART := preload(\"res://enemies/part.gd\")\nvar _part: PART = PART.new(self)\n"


class PartHostRule(unittest.TestCase):
    """П1: a part does not name its host's class; it gets a contract or a port."""

    def test_catches_a_part_typing_its_host(self):
        tree = tree_of({
            "enemies/host.gd": HOST,
            "enemies/part.gd": "extends RefCounted\nvar e: Host\nfunc _init(host: Host) -> void:\n\te = host\n",
        })
        self.assertEqual(graph.part_hosts(tree), {"game/enemies/part.gd": [2, 3]})

    def test_lets_by_a_part_with_a_port(self):
        tree = tree_of({
            "enemies/host.gd": HOST,
            "enemies/part.gd": "extends RefCounted\nfunc advance(body: Actor, delta: float) -> Vector3:\n\treturn Vector3.ZERO\n",
        })
        self.assertEqual(graph.part_hosts(tree), {})


class PubSurfaceRule(unittest.TestCase):
    """§3.2: a private opened for a part shows as a public function only the host's parts name; a class's public
    functions and signals over PUB_FREE have a ceiling."""

    def test_catches_a_function_only_a_part_calls(self):
        tree = tree_of({
            "enemies/host.gd": HOST + "func next_turn() -> Vector3:\n\treturn Vector3.ZERO\nfunc hp() -> int:\n\treturn 1\n",
            "enemies/part.gd": "extends RefCounted\nvar e: Host\nfunc f() -> void:\n\te.next_turn()\n\te.hp()\n",
            "ui/bar.gd": "extends Node\nfunc f(h: Host) -> void:\n\th.hp()\n",
        })
        only_parts, size = graph.surfaces(tree, graph.word_files(tree, tree.game), graph.part_pairs(tree))
        self.assertEqual(only_parts, {"game/enemies/host.gd": [5]})
        self.assertEqual(size, {})

    def test_a_class_over_the_free_surface(self):
        funcs = "".join("func f%d() -> void:\n\tpass\n" % i for i in range(graph.PUB_FREE))
        tree = tree_of({"run/big.gd": "extends Node\nsignal done\n" + funcs, "run/small.gd": "extends Node\n" + funcs})
        _only, size = graph.surfaces(tree, {}, set())
        self.assertEqual(list(size), ["game/run/big.gd"])
        self.assertEqual(len(size["game/run/big.gd"]), graph.PUB_FREE + 1)


class ExtendsChainRule(unittest.TestCase):
    """П1: no class laid out along a chain `extends "res://…"` of one heir each."""

    def test_catches_links_of_one_heir(self):
        tree = tree_of({
            "enemies/a.gd": "extends Node\n",
            "enemies/b.gd": "extends \"res://enemies/a.gd\"\n",
            "enemies/c.gd": "class_name Gamma\nextends \"res://enemies/b.gd\"\n",
        })
        self.assertEqual(graph.extends_chains(tree), {"game/enemies/b.gd": [1], "game/enemies/c.gd": [2]})

    def test_lets_by_a_base_of_two_heirs_and_class_names(self):
        tree = tree_of({
            "enemies/a.gd": "class_name Alpha\nextends Node\n",
            "enemies/b.gd": "extends \"res://enemies/a.gd\"\n",
            "enemies/c.gd": "extends Alpha\n",
            "enemies/d.gd": "class_name Delta\nextends Node\n",
            "enemies/e.gd": "extends Delta\n",
        })
        self.assertEqual(graph.extends_chains(tree), {})


class InitSuperRule(unittest.TestCase):
    """Godot 4.7 calls a parent's `_init` only through `super()`: an heir with its own `_init` loses what an
    ancestor's `_init` sets (task 112: the loaders' heavy blow, the host antenna's traits)."""

    def test_catches_an_own_init_without_super_over_an_ancestors_init(self):
        tree = tree_of({
            "enemies/a.gd": "class_name Alpha\nextends Node\nfunc _init() -> void:\n\tpass\n",
            "enemies/b.gd": "class_name Beta\nextends Alpha\n",
            "enemies/c.gd": "extends Beta\nfunc _init() -> void:\n\tname = &\"c\"\n",
        })
        self.assertEqual(graph.init_supers(tree), {"game/enemies/c.gd": [2]})

    def test_lets_by_super_and_a_chain_with_no_init(self):
        tree = tree_of({
            "enemies/a.gd": "class_name Alpha\nextends Node\nfunc _init() -> void:\n\tpass\n",
            "enemies/b.gd": "extends Alpha\nfunc _init() -> void:\n\tsuper()\n\tname = &\"b\"\n",
            "enemies/d.gd": "class_name Delta\nextends Node\n",
            "enemies/e.gd": "extends Delta\nfunc _init() -> void:\n\tpass\n",
        })
        self.assertEqual(graph.init_supers(tree), {})


class WarningsRead(unittest.TestCase):
    """3w: an empty compile log is not «0 warnings» - the step is red when nothing was read (task 112, f90f7dbc)."""

    def test_no_warning_read_under_ceilings_is_an_error(self):
        with Scratch() as root:
            lists = os.path.join(root, "tools")
            os.makedirs(lists)
            with open(os.path.join(lists, "code_rules_ceilings.txt"), "w", encoding="utf-8") as f:
                f.write("gd-warning | game/a.gd | 5\n")
            log = os.path.join(root, "compile.log")
            open(log, "w", encoding="utf-8").close()
            out = io.StringIO()
            with contextlib.redirect_stdout(out):
                code = code_rules.check_warnings(lists, [log], False)
            self.assertEqual(code, 1)
            self.assertIn("no warning read", out.getvalue())


class CycleRules(unittest.TestCase):
    """§1.1: no cycle between modules (load() is an edge); the files in cycles of three and more."""

    def test_catches_a_cycle_of_modules_through_load(self):
        tree = tree_of({
            "rooms/a.gd": "class_name Alpha\nextends Node\nvar b: Beta\n",
            "rooms/b.gd": "class_name Beta\nextends Node\nvar s = load(\"res://rooms/c.gd\")\n",
            "rooms/c.gd": "extends Node\nvar a: Alpha\n",
        })
        mods, files = graph.cycles_of(tree, {})
        self.assertEqual(mods, {"game/rooms/a.gd": ["rooms/b.gd"], "game/rooms/b.gd": ["rooms/c.gd"],
                                "game/rooms/c.gd": ["rooms/a.gd"]})
        self.assertEqual(files, ["game/rooms/a.gd", "game/rooms/b.gd", "game/rooms/c.gd"])

    def test_owner_and_part_of_one_module_are_no_cycle_of_modules(self):
        tree = tree_of({
            "drum/trophies.gd": "class_name Trophies\nextends Node\nvar s: TrophySheet\n",
            "drum/trophy_sheet.gd": "class_name TrophySheet\nextends Node\nvar t: Trophies\n",
        })
        subs, _p = graph.parse_sublayers(SUBLAYERS)
        mods, files = graph.cycles_of(tree, subs)
        self.assertEqual((mods, files), ({}, []))

    def test_a_dag_has_none(self):
        tree = tree_of({"rooms/a.gd": "class_name Alpha\nextends Node\n", "rooms/b.gd": "extends Node\nvar a: Alpha\n"})
        self.assertEqual(graph.cycles_of(tree, {}), ({}, []))


class PathEdgeRule(unittest.TestCase):
    """A script named by its path in a string is an edge the layers and the cycles do not see: counted per file,
    but in the catalogs - the registries whose rows are the extension points (§14)."""

    TEXT = "\n".join((
        "extends \"res://art/base_look.gd\"",
        "const LOOK := preload(\"res://art/a_look.gd\")",
        "const HIDDEN := \"res://ui/game_hud.gd\"",
        "const DECREES := \"res://run/decrees/%s.gd\"",
        "func f() -> void:",
        "\tvar a = load(\"res://art/b_look.gd\")",
        "\tvar b = ResourceLoader.load(\"res://ui/hud.gd\")",
        "\tvar c = load(TABLE.get(id, \"res://art/c_look.gd\"))",
        "\tvar scene := \"res://enemies/creep.tscn\"",
    ))

    def test_catches_a_path_in_a_string_and_lets_by_what_the_graph_reads(self):
        self.assertEqual(rule_lines(self.TEXT, "path-edge", "game/enemies/creep.gd"), [3, 4, 7, 8])

    def test_a_catalogs_rows_are_not_counted(self):
        for catalog in graph.PATH_CATALOGS:
            self.assertEqual(rule_lines(self.TEXT, "path-edge", catalog), [])
        self.assertIn("path-edge", code_rules.COUNTED)

    def test_a_russian_string_is_a_row_of_the_table(self):
        text = "\n".join((
            "## Комментарий по-русски не считается.",
            "const KEY := &\"UPGRADE_KAREPIN_TITLE\"",
            "const TITLE := \"Карепин\"  # «Карепин»",
            "func f() -> Array:",
            "\treturn [\"лом\", 'Ё', \"scrap\"]",
        ))
        self.assertEqual(rule_lines(text, "russian-text", "game/run/cards/agile.gd"), [3, 5, 5])
        self.assertEqual(rule_lines(text, "russian-text", "game/tests/test_cards.gd"), [])
        self.assertIn("russian-text", code_rules.COUNTED)

    def test_the_game_does_not_ask_whether_it_has_a_screen(self):
        text = "\n".join((
            "## Never \"headless\" in a comment.",
            "static var on := DisplayServer.get_name() != \"headless\"  # as \"headless\"",
            "func f() -> bool:",
            "\tif OS.has_feature('headless') or DisplayServer.get_name() == \"headless\":",
            "\t\treturn menu_in_headless",
            "\treturn tr(\"headless mode\") == \"\"",
        ))
        self.assertEqual(rule_lines(text, "headless", "game/run/x.gd"), [2, 4, 4])
        self.assertEqual(rule_lines(text, "headless", "game/tests/test_x.gd"), [])
        self.assertIn("headless", code_rules.COUNTED)

    def test_a_file_kept_russian_is_named_with_its_reason(self):
        found = {("russian-text", "game/ui/debug_hud.gd"): [1, 2], ("russian-text", "game/art_test/a.gd"): [3],
                 ("russian-text", "game/ui/perk.gd"): [4], ("look", "game/ui/debug_hud.gd"): [5]}
        kept = {"game/ui/debug_hud.gd": "F1", "game/art_test/": "a tool", "game/range.gd": "a tool"}
        left, unused = code_rules.drop_russian(found, kept)
        self.assertEqual(sorted(left), [("look", "game/ui/debug_hud.gd"), ("russian-text", "game/ui/perk.gd")])
        self.assertEqual(unused, ["game/range.gd"])

    def test_the_catalogs_paths_as_edges_show_the_knot_they_hide(self):
        tree = tree_of({
            "run/roles.gd": "class_name Roles\nextends RefCounted\nconst TABLE := {\n"
                            "\t&\"creep\": [\"res://enemies/creep.tscn\", \"res://enemies/creep.gd\"],\n}\n",
            "enemies/creep.gd": "extends Enemy\nvar d: RunDirector\n",
            "enemies/enemy.gd": "class_name Enemy\nextends Node\n",
            "run/run_director.gd": "class_name RunDirector\nextends Node\nvar r := Roles.TABLE\n",
        })
        layers = [("run/roles.gd", 1), ("enemies/*", 3), ("run/*", 5)]
        self.assertEqual(graph.cycles_of(tree, {})[1], [])
        self.assertEqual(graph.catalog_view(tree, layers), (1, 3, 1))


class TestOnlyApiRule(unittest.TestCase):
    """A public function of the game no game code names but a test: an API made for the tests."""

    def test_catches_a_function_only_tests_call(self):
        with Scratch() as root:
            plant(root, "game/run/a.gd", "extends Node\nfunc debug_set(x: int) -> void:\n\tpass\nfunc used() -> void:\n\tpass\n")
            plant(root, "game/run/b.gd", "extends Node\nfunc f(a) -> void:\n\ta.used()\n")
            plant(root, "game/ui/s.tscn", "[connection signal=\"x\" from=\".\" to=\".\" method=\"from_scene\"]\n")
            plant(root, "game/ui/s.gd", "extends Node\nfunc from_scene() -> void:\n\tpass\n")
            plant(root, "game/tests/test_a.gd", "extends TestCase\nfunc test_x() -> void:\n\ta.debug_set(1)\n\ta.used()\n\ts.from_scene()\n")
            names = code_rules.gd_files(root)
            texts = {n: code_rules.read(os.path.join(root, n)) for n in names}
            tree = graph.Tree(names, texts, {n: code_rules.code_lines(t) for n, t in texts.items()})
            self.assertEqual(graph.test_only_api(tree, code_rules.scene_methods(root)), ["game/run/a.gd::debug_set"])

    def test_one_more_in_a_file_is_past_its_ceiling_in_the_hooks_run_too(self):
        """The count is the file's own: a function taken out of one file buys no new one in another, and the
        hook's run (fast) sees it."""
        with Scratch() as root:
            plant(root, "game/run/a.gd", "extends Node\nfunc debug_set(x: int) -> void:\n\tpass\n"
                                         "func debug_get() -> int:\n\treturn 1\n")
            plant(root, "game/run/b.gd", "extends Node\nfunc probe() -> void:\n\tpass\n")
            plant(root, "game/tests/test_a.gd", "extends TestCase\nfunc test_x() -> void:\n\ta.debug_set(1)\n"
                                                "\ta.debug_get()\n\tb.probe()\n")
            for only in (None, {"game/run/a.gd"}):
                ratchets = code_rules.scan(root, [], None, only)[1]
                self.assertEqual(ratchets[("test-only-api", "game/run/a.gd")], ["debug_get", "debug_set"])
                self.assertEqual(("test-only-api", "game/run/b.gd") in ratchets, only is None)
                out = ([], [], [])
                # a.gd had one and b.gd had one: the tree's sum (2) would have let a.gd's second by.
                code_rules.judge_ratchets(ratchets, {("test-only-api", "game/run/a.gd"): 1,
                                                     ("test-only-api", "game/run/b.gd"): 1}, {"test-only-api"}, out)
                self.assertEqual([e.split(":")[0] for e in out[0]], ["RULE ERROR test-only-api game/run/a.gd"])
        self.assertNotIn("test-only-api", code_rules.WHOLE_TREE)


class Ceilings(unittest.TestCase):
    """Plan §3.3: a ceiling row has its owner and its plan step; a step done with a count left warns."""

    def test_rows_need_owner_and_step(self):
        with Scratch() as folder:
            path = plant(folder, "c.txt", "step-done | plan | 1\nprivate | game/run/a.gd | 2 | game-developer | step 3\n"
                                          "private | game/run/b.gd | 1\nprivate | game/enemies/c.gd | 1 | game-developer | step 1\n")
            rows_of, done = code_rules.load_ceiling_rows(path)
        counts = {("private", "game/run/a.gd"): [1, 2], ("private", "game/run/b.gd"): [1],
                  ("private", "game/enemies/c.gd"): [4]}
        out = ([], [], [])
        code_rules.judge_ratchets(counts, {k: r["max"] for k, r in rows_of.items()}, {"private"}, out, rows_of,
                                  set(code_rules.ROLES), done)
        errors, warnings, _n = out
        self.assertEqual(done, 1)
        self.assertEqual([e.split(":")[0] for e in errors], ["RULE ERROR ceiling private game/run/b.gd"])
        self.assertEqual([w.split(":")[0] for w in warnings], ["RULE WARN private game/enemies/c.gd"])

    def test_past_the_ceiling_an_error_and_pub_size_free_below(self):
        out = ([], [], [])
        counts = {("private", "game/run/a.gd"): [1, 2, 3], ("pub-size", "game/run/b.gd"): list(range(graph.PUB_FREE)),
                  ("private", "game/run/new.gd"): [5]}
        code_rules.judge_ratchets(counts, {("private", "game/run/a.gd"): 2}, {"private", "pub-size"}, out)
        self.assertEqual([e.split(":")[0] for e in out[0]],
                         ["RULE ERROR private game/run/a.gd", "RULE ERROR private game/run/new.gd"])

    def test_a_count_below_its_ceiling_is_an_error_in_a_file_the_commit_touches(self):
        counts = {("private", "game/run/a.gd"): [1], ("private", "game/run/b.gd"): [1]}
        ceilings = {("private", "game/run/a.gd"): 3, ("private", "game/run/b.gd"): 3, ("private", "game/run/gone.gd"): 2,
                    ("private", "game/run/c.gd"): 1}
        out = ([], [], [])
        code_rules.judge_ratchets(counts, ceilings, {"private"}, out, touched={"game/run/a.gd", "game/run/gone.gd"})
        errors, _w, notes = out
        self.assertEqual([e.split(":")[0] for e in errors], ["RULE ERROR ceiling-slack private game/run/a.gd",
                                                             "RULE ERROR ceiling-slack private game/run/gone.gd"])
        self.assertIn("--lower --paths game/run/a.gd", errors[0])
        self.assertEqual([n.split(":")[0] for n in notes], ["RULE NOTE private game/run/b.gd", "RULE NOTE private game/run/c.gd"])
        # No commit told (the gate's run): every slack is a note, as before.
        out = ([], [], [])
        code_rules.judge_ratchets(counts, ceilings, {"private"}, out)
        self.assertEqual((out[0], len(out[2])), ([], 4))

    def raises(self, now, base):
        out = ([], [], [])
        code_rules.judge_raises(code_rules.parse_ceiling_rows(now)[0], code_rules.parse_ceiling_rows(base)[0], out)
        return [e.split(":")[0] for e in out[0]]

    def test_a_ceiling_only_goes_down(self):
        base = ("private | game/run/a.gd | 2 | game-developer | step 3\n"
                "private | game/run/b.gd | 5 | game-developer | step 3 | why: the old reason\n")
        # Lowered, kept, a row gone: fine.
        self.assertEqual(self.raises("private | game/run/a.gd | 1 | game-developer | step 3\n", base), [])
        self.assertEqual(self.raises(base, base), [])
        # Raised with no reason; a new row with no reason (above the 0 of a target not listed).
        self.assertEqual(self.raises("private | game/run/a.gd | 3 | game-developer | step 3\n"
                                     "private | game/run/new.gd | 1 | game-developer | step 3\n", base),
                         ["RULE ERROR ceiling-up private game/run/a.gd", "RULE ERROR ceiling-up private game/run/new.gd"])
        # The reason in the row lets a raise and a new row by.
        self.assertEqual(self.raises("private | game/run/a.gd | 3 | game-developer | step 3 | why: the lead, a moved part\n"
                                     "private | game/run/new.gd | 1 | game-developer | step 3 | why: a new rule\n", base), [])
        # The reason of an older raise does not pay for a new one.
        self.assertEqual(self.raises("private | game/run/b.gd | 6 | game-developer | step 3 | why: the old reason\n", base),
                         ["RULE ERROR ceiling-up private game/run/b.gd"])
        self.assertEqual(self.raises("private | game/run/b.gd | 6 | game-developer | step 3 | why: a new one\n", base), [])
        # An empty reason is none; pub-size is free up to PUB_FREE without a row.
        self.assertEqual(self.raises("private | game/run/a.gd | 3 | game-developer | step 3 | why:\n", base),
                         ["RULE ERROR ceiling-up private game/run/a.gd"])
        self.assertEqual(self.raises("pub-size | game/run/a.gd | %d | game-developer | step 3\n" % graph.PUB_FREE, base), [])

    def test_the_run_compares_the_ceilings_with_a_commits(self):
        """--base-rev: the rows of the list against the rows of a commit of the git folder (--repo)."""
        env = dict(os.environ, GIT_AUTHOR_NAME="t", GIT_AUTHOR_EMAIL="t@t", GIT_COMMITTER_NAME="t", GIT_COMMITTER_EMAIL="t@t")

        def git(root, *args):
            return subprocess.run(["git", "-C", root] + list(args), env=env, check=True, capture_output=True,
                                  text=True).stdout.strip()

        with Scratch() as root:
            plant(root, "game/run/a.gd", "extends Node\nfunc f(e) -> void:\n\te._x = 1\n\te._y = 1\n")
            plant(root, "game/run/a.gd.uid", "uid://a\n")
            row = "private | game/run/a.gd | %d | game-developer | step 3%s\n"
            plant(root, "tools/code_rules_ceilings.txt", row % (1, ""))
            git(root, "init", "-q")
            git(root, "add", "-A")
            head = git(root, "commit-tree", git(root, "write-tree"), "-m", "one")
            self.assertEqual(code_rules.base_ceilings(root, head)[("private", "game/run/a.gd")]["max"], 1)
            self.assertIsNone(code_rules.base_ceilings(root, head + "^{tree}:game"))
            results = []
            for note in ("", " | why: the lead, the part came back"):
                plant(root, "tools/code_rules_ceilings.txt", row % (2, note))
                printed = io.StringIO()
                with contextlib.redirect_stdout(printed):
                    code = code_rules.main(["--root", root, "--base-rev", head])
                results.append((code, "RULE ERROR ceiling-up private game/run/a.gd" in printed.getvalue()))
        self.assertEqual(results, [(1, True), (0, False)])

    def test_lower_by_paths_lowers_its_files_rows_alone_and_keeps_the_reasons(self):
        with Scratch() as folder:
            path = plant(folder, "code_rules_ceilings.txt",
                         "step-done | plan | 0\n"
                         "private | game/run/a.gd | 4 | game-developer | step 3 | why: the lead, a moved part\n"
                         "private | game/run/b.gd | 4 | game-developer | step 3\n"
                         "private | game/run/gone.gd | 2 | game-developer | step 3\n")
            counts = {("private", "game/run/a.gd"): [1, 2], ("private", "game/run/b.gd"): [1]}
            with contextlib.redirect_stdout(io.StringIO()):
                code_rules.lower(folder, {}, counts, {"private"}, [], {"game/run/a.gd"})
            rows_of = code_rules.load_ceiling_rows(path)[0]
            self.assertEqual({k[1]: r["max"] for k, r in rows_of.items()},
                             {"game/run/a.gd": 2, "game/run/b.gd": 4, "game/run/gone.gd": 2})
            self.assertEqual(rows_of[("private", "game/run/a.gd")]["why"], "the lead, a moved part")
            with contextlib.redirect_stdout(io.StringIO()):
                code_rules.lower(folder, {}, counts, {"private"}, [])
            self.assertEqual({k[1]: r["max"] for k, r in code_rules.load_ceiling_rows(path)[0].items()},
                             {"game/run/a.gd": 2, "game/run/b.gd": 1})

    def test_lower_keeps_the_exceptions_head_and_the_reasons(self):
        head = "# the lead's own words\n# the second line\n"
        with Scratch() as folder:
            plant(folder, "code_rules_ceilings.txt", "step-done | plan | 0\n")
            path = plant(folder, "code_rules_exceptions.txt", head + "\n"
                         "file | game/run/a.gd | lead | step 6 | max 1200; why: one duty\n"
                         "file | game/run/b.gd | lead | step 6 | max 1300; why: another\n")
            items = {("file", "game/run/a.gd"): (1100, "now"), ("file", "game/run/b.gd"): (1250, "now")}
            with contextlib.redirect_stdout(io.StringIO()):
                code_rules.lower(folder, items, {}, {"file"}, [], {"game/run/a.gd"})
            text = code_rules.read(path)
            self.assertTrue(text.startswith(head), text)
            self.assertIn("game/run/a.gd | lead | step 6 | max 1100; why: one duty", text)
            self.assertIn("game/run/b.gd | lead | step 6 | max 1300; why: another", text)

    def test_every_step_is_of_the_plan(self):
        layers = [("enemies/*", 3), ("drum/*", 4), ("run/*", 5), ("rooms/*", 2), ("ui/*", 6)]
        self.assertEqual([code_rules.step_of("private", "game/%s/x.gd" % f, layers)
                          for f in ("enemies", "drum", "run", "rooms", "ui", "tests")], [1, 2, 3, 4, 5, 6])
        self.assertEqual(code_rules.step_of("tuning-flag", "game/drum/x.gd", layers), 3)


class Scorecard(unittest.TestCase):
    """Plan §3.3: the whole table of counts; a row that grew against the base fails."""

    def test_a_row_that_grew_fails(self):
        table = [("private", 5, 2), ("call", 3, 1)]
        with Scratch() as folder, contextlib.redirect_stdout(io.StringIO()) as printed:
            base = plant(folder, "base.txt", "SCORECARD row | count | files\nprivate | 4 | 2\ncall | 3 | 1\n")
            self.assertEqual(code_rules.print_scorecard(table, code_rules.read_scorecard(base)), 1)
            base = plant(folder, "base.txt", "private | 6 | 2\ncall | 3 | 1\n")
            self.assertEqual(code_rules.print_scorecard(table, code_rules.read_scorecard(base)), 0)
        self.assertIn("private | 5 | 2 | 4 | +1 GREW", printed.getvalue())

    def test_a_commit_or_an_empty_file_for_a_base_is_an_error(self):
        with Scratch() as folder:
            for base in ("53be2978", plant(folder, "empty.txt", "nothing here\n")):
                with self.assertRaises(SystemExit) as stopped:
                    code_rules.read_scorecard(base)
                self.assertIn("--base takes a FILE", str(stopped.exception))

    def test_every_rule_has_a_row(self):
        rows_of = [row for row, _c, _f in code_rules.scorecard({}, {}, [])]
        for rule in code_rules.COUNTED:
            self.assertIn(rule, rows_of)


class FastMode(unittest.TestCase):
    """Decision 5: the hook's run judges the changed scripts only."""

    def test_only_the_given_scripts_are_counted(self):
        with Scratch() as root:
            plant(root, "game/run/a.gd", "extends Node\nfunc f(e) -> void:\n\te._x = 1\n")
            plant(root, "game/run/b.gd", "extends Node\nfunc f(e) -> void:\n\te._y = 1\n")
            _i, ratchets, _c, _d, _s = code_rules.scan(root, [], None, {"game/run/b.gd"})
        self.assertEqual([k for k in ratchets if k[0] == "private"], [("private", "game/run/b.gd")])


class GraphInput(unittest.TestCase):
    """The graph's input is narrow: texts and code lines handed by code_rules; it reads no file, imports no code_rules."""

    def test_the_graph_reads_and_imports_nothing_of_code_rules(self):
        import ast
        tree = ast.parse(open(graph.__file__, encoding="utf-8").read())
        imported = {a.name for n in ast.walk(tree) if isinstance(n, ast.Import) for a in n.names}
        imported |= {n.module for n in ast.walk(tree) if isinstance(n, ast.ImportFrom)}
        called = {n.func.id for n in ast.walk(tree) if isinstance(n, ast.Call) and isinstance(n.func, ast.Name)}
        self.assertEqual(imported, {"fnmatch", "re", "collections"})
        self.assertNotIn("open", called)


if __name__ == "__main__":
    unittest.main()
