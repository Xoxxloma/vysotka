"""The project's code rules by machine (docs/engineering.md §13, the rules' table docs/tasks/112_target_plan.md §3);
step 2b-code-rules of tools/check.ps1, and with --warnings step 3w-warnings (the GDScript warnings of step 3-compile).

Every rule comes with a counter-rule: a count closed cheaply makes another count grow (plan §3.2), so a slice is
taken by the whole table (--scorecard): no row may grow.

Sizes (decision 6 of task 112), lines of code (comments and blank lines not counted):
  a file over FILE_WARN (700) or a function over FUNC_WARN (60) - a WARN: the slice's report lists what the file does;
  a file over FILE_MAX (1000) or a function over FUNC_MAX (80) - an ERROR, no exception (the old test functions over
  it stay listed with their max until step 6 - they may only shrink).
Items - listed in tools/code_rules_exceptions.txt «rule | target | owner | until | note» (until: «step N» of the plan
or a date): a WARN; not listed - an ERROR; past its «max N» - an ERROR; smaller - a NOTE to lower it.
  file, func    over FILE_MAX / FUNC_MAX (target path or path::function, path::Class.function inside) (§4.1);
  knob          a knob declared in the game's code (`&"a/b": value`) that its code never reads (§5.4);
  knob-by-name  behaviour by a knob's name: String(key).contains / begins_with / ends_with (§5.5).

Ratchets - a count per file (or per target), its ceiling in tools/code_rules_ceilings.txt
«rule | target | max | owner | step N» - the owner a role of .claude/agents/, the step the plan's step (1..6) that
brings it to 0. A target not listed: 0 (pub-size: PUB_FREE). Past the ceiling - an ERROR; below - a NOTE (--lower).
The row «step-done | plan | N»: the plan's steps done - a row of a step done with a count left is a WARN.
Game code (game/ but tests/):
  call             `call(&"name")` / `.call("name")` - but a bare name the file declares a Callable (§3.1);
  has-method       has_method( (§3.1);
  private          another object's private: `x._y` (not self/super), call/get/set(&"_y") - everywhere, a module's
                   own parts too (§4.3, §8.3) - but a call of an engine callback (`node._process(delta)`);
  tier-compare     level/tier compared with a number, outside run/tiers*.gd (§2.3);
  object-field     a field typed RefCounted or Object (§3.2);
  look             a mesh, material or Label3D made outside art/, ui/, story/, art_test/ and *_look.gd (§2.7);
  static-state     a static var that is no cache, no registry, no service's slot - every folder (§6.1);
  string-access    a member by its name: `.get/.set(&"x")` not on a dictionary, `*_meta(&"k")` with a key two
                   files share, `connect(&"signal")`, has_signal, get_script_constant_map, `load("….gd")` (§3.1);
  boundary-type    a public signal with a Node, Node3D, Dictionary or untyped parameter; a parameter enemy, boss,
                   target, hero or player typed Node/Node3D; a public function `-> Dictionary` (§3.5);
  health-write     health.hp / health.max_hp written outside core/health.gd;
  foreign-emit     `x.signal.emit()` / `x.emit_signal(` of another object, but Events;
  tuning-flag      a Tuning modifier SET on a knob */on - a card's presence lives on RunState;
  tick-search      a tree search in _process/_physics_process; a group's literal instead of Groups.* (§11.2);
  foreign-id       a content's name outside its files, its registry and its tier's data: a role's, a boss's, a
                   drum module's, a decree's literal; Roles.X / Decree.X / TierDef.<boss>; is/as/Name. of its
                   class (FOREIGN_REGISTRIES);
  part-host        a part names its host's class as the type of a field or a parameter (a part: a file that names
                   the host which names it back);
  pub-surface      a host's public function only its parts call (a private opened for a part);
  pub-size         a class's public functions and signals over PUB_FREE;
  extends-chain    a link `extends "res://…"` with one heir - a class laid out along a chain;
  module-cycle     the edges from a file to another module of a cycle of two or more modules (a module: one row
                   «module X» of tools/sublayers.txt, else one file); class names, preload, load("….gd") and
                   extends are edges;
  cycle-files      (target «game») the files in cycles of three files and more;
  test-only-api    (target «game») a public function of the game only tests name;
  comment-history  a comment naming a task, the author, the lead, the critic, a role or .logs/ (§7.1);
  gd-warning       GDScript warnings of a script (--warnings: step 3-compile's log, run with -d) (§3.4);
  layer-up         the scripts of a higher layer (tools/layers.txt) a script names by class_name or preload (§1.1);
  layer-frame      the content of its own layer a frame (FRAMES) names - its looks are its own (§1.2);
  sublayer-up      the scripts of a higher sublayer of its own layer a script names (tools/sublayers.txt) (§1.1).
Tests (game/tests/):
  private, comment-history; test-reads (a source's text, ../docs) (§8.1); test-skip (pending, check(true)) (§8.6);
  call, has-method - but the runner (TEST_RUNNERS) (§3.1);
  test-default-literal  `check*(default_of(…), <number>)` - a default pinned by its literal (§8.4);
  legacy-pins      the test files of game/tests/legacy_pins.txt: the list only shrinks (§8.2);
  legacy-knobs     the knobs of TestCase.LEGACY_PINS, one row each (target the knob).
Errors without a list:
  cycle            a preload of a scene or a resource on a load cycle (tools/scene_cycles.py);
  class            a class_name not in tools/code_rules_classes.txt (§9.2);
  variant          a variant knob (*/on, */enabled, */mode, */preset, */structure, */variant) not in
                   tools/knob_variants.txt «key | what it chooses | owner | until» (§5.3);
  appdata          any file under game/.logs or a game/**/appdata folder (§9.4);
  sublayer         tools/sublayers.txt: a row of an unknown layer or sublayer, a module in two rows, a script of a
                   layer with sublayers that no row of its layer matches;
  ceiling          a row of the ceilings without its owner (a role) and its step.
A WARN: a script in git without its .uid in git (§9.3).
A WARN: a scene of game/enemies/ not in ENEMY_OLD_SCENES that inherits no enemies/enemy_base.tscn (itself or
through a scene that does) (§2.6); a NOTE: a name of ENEMY_OLD_SCENES with no scene - take it out.

    python tools/code_rules.py [--root <project>] [--lists <folder of the lists>]
    python tools/code_rules.py --fast [--paths <p>,<p>...]       the rules of the changed scripts (the hook)
    python tools/code_rules.py --scorecard [--base <file>] [--warnings <logs>]   the whole table of counts
    python tools/code_rules.py --warnings <log>[,<log>...]       compare the GDScript warnings with the ceilings
    python tools/code_rules.py --lower [--warnings <logs>]       lower ceilings and maxes to what is now
    python tools/code_rules.py --seed [--with <root>]... [--warnings <logs>]...   write the lists from what is now
--fast: the scripts of `git diff HEAD` and the untracked ones (or --paths) - their per-file rules against their
ceilings; the whole-tree rules (cycles, test-only-api, pub-surface) are left to the full run.
--scorecard prints «rule | count | files» per rule; with --base (a scorecard saved before) a row that grew exits 1.
--seed takes the largest count of each root (the shared tree and a HEAD copy) and keeps the owners and steps listed.
Exit 1 with any ERROR; the last line «CODE RULES <errors> errors, <warnings> warnings, <notes> notes».
"""
import datetime
import fnmatch
import os
import re
import subprocess
import sys
from collections import defaultdict

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import scene_cycles  # noqa: E402 - beside this script

FILE_WARN = 700
FUNC_WARN = 60
FILE_MAX = 1000
FUNC_MAX = 80
# A class's public functions and signals free of a ceiling (pub-size); a row lists a class over it.
PUB_FREE = 30
EXCEPTIONS = "code_rules_exceptions.txt"
CEILINGS = "code_rules_ceilings.txt"
CLASSES = "code_rules_classes.txt"
VARIANTS = "knob_variants.txt"
LAYERS = "layers.txt"
SUBLAYERS = "sublayers.txt"
LEGACY_PINS = "game/tests/legacy_pins.txt"
ENEMY_BASE = "res://enemies/enemy_base.tscn"
# The scenes of game/enemies/ made before ENEMY_BASE: they keep its build on their own (tests/qa/test_qa_enemy_scenes.gd).
# The list only shrinks: a scene moved onto the base or deleted goes out of it.
ENEMY_OLD_SCENES = frozenset((
    "ballerina", "bell_singer", "boss", "brigade", "brigade_worker", "brute", "chief", "copier", "corps_ballet",
    "courier", "creep", "department", "dummy", "fixer", "fused", "host", "host_antenna", "host_copy", "house_core",
    "inspector", "jumper", "kadrovik", "kamikaze", "loader", "nomenklatura", "phantom_creep", "phantom_shooter",
    "piano", "roof_antenna", "shock", "shooter", "shredder", "support", "trumpeter", "typist", "violinist", "welder",
))
LAYER_NAMES = ("core", "shared", "world", "actors", "systems", "run", "present", "app")
# The frames of the layers (docs/engineering.md §1.2): they name no content of their own layer.
FRAMES = (
    "enemies/enemy.gd", "enemies/enemy_steering.gd", "enemies/enemy_flight.gd", "enemies/enemy_unstuck.gd",
    "enemies/enemy_sidestep.gd",
    "enemies/enemy_daze.gd", "player/player*.gd", "combat/weapon_base.gd", "art/character_visual.gd",
    "rooms/arena_frame.gd", "rooms/env_target.gd", "rooms/door.gd", "env/breakable*.gd",
    "drum/drum_controller.gd", "waves/wave_director.gd",
    "run/run_director.gd", "run/decree.gd", "run/tiers.gd", "run/tier_def.gd", "run/roles.gd", "run/role_def.gd",
    "ui/run_overlay.gd", "ui/game_hud.gd", "story/story_director.gd", "audio/audio_director.gd",
)
ROLES = ("game-developer", "game-developer-3", "game-qa-setup", "critic", "scriptwriter")
STEP = re.compile(r"^step [1-6]$")
# The plan's step that brings a row to 0 (docs/tasks/112_target_plan.md §4): by the rule when the plan names it,
# else by the file's layer (tools/layers.txt), the shared layer by its folder; tests - step 6.
RULE_STEP = {"health-write": 1, "foreign-emit": 1, "extends-chain": 1, "tuning-flag": 3, "cycle-files": 4,
             "tick-search": 5, "legacy-pins": 6, "legacy-knobs": 6, "test-default-literal": 6, "test-only-api": 6}
LAYER_STEP = {"core": 1, "actors": 1, "systems": 2, "run": 3, "world": 4, "present": 5, "app": 5}
SHARED_STEP = {"drum": 2, "waves": 2, "run": 3, "rooms": 4, "enemies": 1, "combat": 1, "player": 1}
# The test runner and its base: they compile before the autoloads and reach them by name (§3.1).
TEST_RUNNERS = ("game/tests/test_runner.gd", "game/tests/test_case.gd")
TEST_CASE = "game/tests/test_case.gd"
ITEM_RULES = ("file", "func", "knob", "knob-by-name")
# A target not listed in the ceilings: 0, but these rules.
DEFAULT_CEILING = {"pub-size": PUB_FREE}
DATE = re.compile(r"^\d{4}-\d{2}-\d{2}$")

FUNC = re.compile(r"^(\s*)(?:static\s+)?func\s+([A-Za-z_][A-Za-z0-9_]*)\s*\(")
INNER = re.compile(r"^(\s*)class\s+([A-Za-z_][A-Za-z0-9_]*)\b")
CLASS_NAME = re.compile(r"^class_name\s+([A-Za-z_][A-Za-z0-9_]*)", re.M)
KEY = re.compile(r'&"([a-z0-9_]+(?:/[a-z0-9_]+)+)"')
DECL = re.compile(r'&"([a-z0-9_]+(?:/[a-z0-9_]+)+)"\s*:(?!=)')
ALIAS = re.compile(r'^\s*(?:static\s+)?const\s+([A-Za-z_][A-Za-z0-9_]*)\s*(?::\s*\w+\s*)?:?=\s*&"([a-z0-9_]+(?:/[a-z0-9_]+)+)"')
STRING = re.compile(r'&?"([^"\n]*)"')
STRING_LITERAL = re.compile(r'"(?:[^"\\\n]|\\.)*"|\'(?:[^\'\\\n]|\\.)*\'')
PREFIX_PLUS = re.compile(r'"([a-z0-9_]+(?:/[a-z0-9_]+)*[/_])"\s*\+')
SUFFIX_PLUS = re.compile(r'\+\s*&?"([/_][a-z0-9_]+(?:/[a-z0-9_]+)*)"')
VARIANT = re.compile(r"/(?:on|enabled|mode|preset|structure|variant)$")
KNOB_BY_NAME = re.compile(r"String\(\s*\w*key\w*\s*\)\.(?:contains|begins_with|ends_with)\(")

# The ratchets' patterns: on code with its strings emptied ("") unless said.
CALL = re.compile(r"(?:(?<![\w.])([A-Za-z_]\w*)\s*\.\s*)?(?<![\w])call\(\s*&?\"")  # group 1: a bare receiver
# The names a file declares a Callable: a parameter or a var typed so, a var made of Callable(...) or of a lambda.
CALLABLE_TYPED = re.compile(r"\b([A-Za-z_]\w*)\s*:\s*Callable\b(?!\s*\()")
CALLABLE_MADE = re.compile(r"\bvar\s+([A-Za-z_]\w*)\s*:?=\s*(?:Callable\s*\(|func\b)")
HAS_METHOD = re.compile(r"\bhas_method\(")
# The engine's callbacks: virtual methods Godot calls by itself, open API despite the underscore - a test ticks a
# node by hand (`node._process(delta)`), so `x.<callback>(...)` is no private. The exact list of the virtual methods
# of Object, Node, CanvasItem and Control in Godot 4.7.2 (ClassDB.class_get_method_list(cls, true), METHOD_FLAG_VIRTUAL).
ENGINE_CALLBACKS = frozenset((
    # Object
    "_get", "_get_property_list", "_init", "_iter_get", "_iter_init", "_iter_next", "_notification",
    "_property_can_revert", "_property_get_revert", "_set", "_to_string", "_validate_property",
    # Node
    "_enter_tree", "_exit_tree", "_get_accessibility_configuration_warnings", "_get_configuration_warnings",
    "_get_focused_accessibility_element", "_input", "_physics_process", "_process", "_ready", "_shortcut_input",
    "_unhandled_input", "_unhandled_key_input",
    # CanvasItem
    "_draw",
    # Control
    "_accessibility_get_contextual_info", "_can_drop_data", "_drop_data", "_get_accessibility_container_name",
    "_get_cursor_shape", "_get_drag_data", "_get_maximum_size", "_get_minimum_size", "_get_tooltip",
    "_get_tooltip_auto_translate_mode_at", "_gui_input", "_has_point", "_make_custom_tooltip",
    "_structured_text_parser",
))
# Group 1: the name after the dot; group 2: a call's bracket.
PRIVATE = re.compile(r"\b(?!self\b|super\b)[A-Za-z_]\w*\.(_[A-Za-z]\w*)\b(\s*\()?")
PRIVATE_BY_NAME = re.compile(r"\b(?:call|call_deferred|get|set)\(\s*&?\"_[a-z]")  # on code with its strings
TIER = re.compile(r"\b(?:level|tier|_level|_tier)\s*(?:==|!=|>=|<=|<|>)\s*[1-9]\b|"
                  r"\b[1-9]\s*(?:==|!=|>=|<=|<|>)\s*(?:\w+\.)?(?:level|tier|_level|_tier)\b")
FIELD = re.compile(r"^(?:@\w+(?:\([^)]*\))?\s+)*(?:static\s+)?var\s+\w+\s*:\s*(?:RefCounted|Object)\b")
LOOK = re.compile(r"\b(?:MeshInstance3D|MultiMeshInstance3D|Label3D|MultiMesh|[A-Z]\w*Mesh|[A-Z]\w*Material(?:3D)?)\.new\(")
STATIC_VAR = re.compile(r"^static\s+var\s+(\w+)\s*(.*)$")
CACHE = re.compile(r"cache|_warmed|_kept|_made|_baked|_scenes?$|_held|_loaded|_built|_clips?$|_shared|_mats?$|"
                   r"Material|Shader|Mesh|Texture|PackedScene|GDScript|Font|Image|preload\(", re.I)
HISTORY = re.compile(r"\b[Tt]ask \d|\bthe (?:author|lead|critic)\b|\.logs/|\bgame-developer|\bQA's\b")
READS_CODE = re.compile(r"\b(awaits|awaits_text|awaits_in|code_holds)\s*\(|\b_game_sources\b|\.source_code\b(?!\s*=[^=])|"
                        r"\bget_source_code\s*\(|FileAccess\.(?:get_file_as_string|open)\s*\([^)\n]*\.gd\b")
READS_DOCS = re.compile(r"\.\./(?:docs|assets|tasks|tools)\b|\.md\"|globalize_path\(\s*\"res://\"\s*\)\.path_join\(\s*\"\.\.")
SKIP = re.compile(r"\bpending\(|\bcheck\(\s*true\s*,")
VIEW = ("art", "ui", "story", "art_test")
IDENT = re.compile(r"\b([A-Z]\w+)\b")
PRELOAD_GD = re.compile(r'preload\("res://([^"]+\.gd)"\)')
WARNING = re.compile(r"^WARNING: (.*)$")
WARNING_AT = re.compile(r"^\s+at: GDScript::reload \(res://([^:]+):(\d+)\)")
SCENE_ROOT = re.compile(r"^\[node (?![^\]]*\bparent=)[^\]]*\binstance=ExtResource\(\s*\"([^\"]+)\"\s*\)", re.M)
SCENE_EXT = re.compile(r"^\[ext_resource\b([^\]]*)\]", re.M)
SCENE_ATTR = re.compile(r'\b(path|id)="([^"]*)"')

# The rules of plan §3.1. On code with its strings unless said «bare» (strings emptied).
# A static var's slot for a service the scene's root made, a registry filled at load (§6.1, П2).
STATIC_KEPT = re.compile(r"registry|registered|_table$|^_?instance$|_slot$|^_?current_service$|"
                         r"\bAnimation\b|\bGradient\b|\bCurve\b|_paces?$", re.I)
# `x.get(&"k")` / `x.set(&"k", v)`: group 1 the bare receiver, 2 get or set, 3 the sign after the name (, or )).
GET_SET = re.compile(r"(?:\b([A-Za-z_]\w*)\s*\.\s*|(?<=\)\.)|(?<![\w.]))\b(get|set)\(\s*&?\"[^\"\n]*\"\s*([,)])")
# The names a file declares a dictionary (bare code): typed, or made of `{`.
DICT_TYPED = re.compile(r"\b([A-Za-z_]\w*)\s*:\s*Dictionary\b")
DICT_MADE = re.compile(r"\b(?:var|const)\s+([A-Za-z_]\w*)\s*:?=\s*\{")
META = re.compile(r"\b(?:get_meta|set_meta|has_meta|remove_meta)\(\s*&?\"([^\"\n]+)\"")
# A meta call's key: group 1 a literal's text, group 2 a key named by another class (`Other.KEY`).
META_KEY = re.compile(r"\b(?:get_meta|set_meta|has_meta|remove_meta)\(\s*(?:&?\"([^\"\n]+)\"|([A-Za-z_]\w*\.[A-Za-z_]\w*)\b)")
STRING_NAMED = re.compile(r"\b(?:connect|disconnect|is_connected)\(\s*&?\"|\bhas_signal\(|\bget_script_constant_map\(|"
                          r"(?<![\w.])load\(\s*\"[^\"\n]*\.gd\"")
SIGNAL_DECL = re.compile(r"^signal\s+([A-Za-z_]\w*)\s*(?:\((.*)\))?")
LOOSE_TYPES = ("Node", "Node3D", "Dictionary", "Variant")
ACTOR_NAME = re.compile(r"^_?(?:enemy|boss|target|hero|player)$")
HEALTH_WRITE = re.compile(r"\b\w*health\.(?:hp|max_hp)\s*(?:[-+*/]=|=(?!=))")
FOREIGN_EMIT = re.compile(r"((?:[A-Za-z_$][\w$]*(?:\(\))?)(?:\.[A-Za-z_]\w*(?:\(\))?)*)\.([A-Za-z_]\w*)\.emit\(")
FOREIGN_EMIT_SIGNAL = re.compile(r"((?:[A-Za-z_$][\w$]*(?:\(\))?)(?:\.[A-Za-z_]\w*(?:\(\))?)*)\.emit_signal\(")
FLAG_KNOB = re.compile(r"&\"[a-z0-9_]+(?:/[a-z0-9_]+)*/on\"")
FLAG_SET = re.compile(r"\bOp\.SET\b")
TICK_FUNCS = ("_process", "_physics_process")
TREE_SEARCH = re.compile(r"\b(?:get_nodes_in_group|get_first_node_in_group|find_child|find_children|get_node|"
                         r"get_node_or_null)\(|(?<![\w\"])\$[A-Za-z_\"%]")
GROUP_LITERAL = re.compile(r"\b(?:get_nodes_in_group|get_first_node_in_group|is_in_group|add_to_group|"
                           r"remove_from_group|call_group|notify_group|set_group)\(\s*&?\"|"
                           r"\b(?:call_group_flags|notify_group_flags|set_group_flags)\(\s*[^,()]+,\s*&?\"")
CHECK_CALL = re.compile(r"\bcheck\w*\(")
# The checked value is a knob's default itself (wrapped in float()/int() or not), or it compared with a number.
DEFAULT_ALONE = re.compile(r"^(?:(?:float|int|bool)\()?(?:[A-Za-z_]\w*\.)?default_of\([^()]*(?:\([^()]*\))?[^()]*\)\)?$")
DEFAULT_COMPARED = re.compile(r"(?:==|!=|>=|<=|<|>)\s*-?\d|\d\s*(?:==|!=|>=|<=|<|>)")
PUBLIC_FUNC = re.compile(r"^(?:static\s+)?func\s+([A-Za-z]\w*)\s*\(")
PUBLIC_SIGNAL = re.compile(r"^signal\s+([A-Za-z]\w*)\b")
CONST_PRELOAD = re.compile(r"^\s*const\s+([A-Za-z_]\w*)\s*(?::\s*\w+\s*)?:?=\s*preload\(\s*\"res://([^\"]+\.gd)\"\s*\)")
LOAD_GD = re.compile(r"(?<![\w.])(?:pre)?load\(\s*\"res://([^\"]+\.gd)\"\s*\)")
EXTENDS_PATH = re.compile(r"^extends\s+\"res://([^\"]+\.gd)\"")
EXTENDS_NAME = re.compile(r"^extends\s+([A-Za-z_]\w*)\b")
WORD = re.compile(r"\b([A-Za-z_]\w*)\b")
# foreign-id: where a content's name is its own (plan §3.1) - its registry and its tier's data (TierDef's rows).
FOREIGN_REGISTRIES = ("game/run/roles.gd", "game/run/role_def.gd", "game/drum/module_db.gd", "game/run/tier_def.gd")
ROLES_FILE = "game/run/roles.gd"
MODULES_FILE = "game/drum/module_db.gd"
DECREES_FILE = "game/run/decree.gd"
TIERDEF_FILE = "game/run/tier_def.gd"


def bare_of(code):
    return STRING_LITERAL.sub('""', code)


def signatures(raw_lines, bare):
    """[(line 1-based, name, the parameters' text, what follows `->`, indent)] of every func, its signature joined
    over wrapped lines (bare code)."""
    out = []
    for index, code in enumerate(bare):
        m = FUNC.match(code)
        if not m:
            continue
        text = code[code.index("(", m.end() - 1):]
        k = index
        while text.count("(") > text.count(")") and k + 1 < len(bare):
            k += 1
            text += " " + bare[k].strip()
        depth = 0
        for i, ch in enumerate(text):
            depth += ch == "("
            depth -= ch == ")"
            if depth == 0:
                params, rest = text[1:i], text[i + 1:]
                break
        else:
            params, rest = text[1:], ""
        ret = rest.split("->", 1)[1].strip().rstrip(":").strip() if "->" in rest else ""
        out.append((index + 1, m.group(2), params, ret, len(m.group(1))))
    return out


def enclosing(raw_lines, bare):
    """For each line the name of the function it lies in ('' outside), by indentation."""
    out = []
    current, depth = "", -1
    for index, code in enumerate(bare):
        if code.strip():
            ind = indent_of(raw_lines[index]) if index < len(raw_lines) else 0
            m = FUNC.match(code)
            if m:
                current, depth = m.group(2), len(m.group(1))
            elif depth >= 0 and ind <= depth:
                current, depth = "", -1
        out.append(current)
    return out


def split_params(params):
    """The parameters of a signature or a signal: [(name, type or '')] - a default cut off."""
    out = []
    depth, part = 0, ""
    for ch in params + ",":
        if ch in "([{":
            depth += 1
        elif ch in ")]}":
            depth -= 1
        if ch == "," and depth == 0:
            p = part.split("=")[0].strip() if ":=" not in part else part.split(":=")[0].strip()
            if p:
                name, _, kind = p.partition(":")
                out.append((name.strip(), kind.strip()))
            part = ""
            continue
        part += ch
    return out


def default_literals(bare):
    """The lines of `check*(…)` calls (joined over wrapped lines) whose checked value is a knob's default itself:
    the default pinned by its literal, a constant or a table's row (§8.4) - not behaviour checked against it."""
    out = []
    for index, text in enumerate(bare):
        for m in CHECK_CALL.finditer(text):
            call = text[m.end():]
            k = index
            while call.count("(") >= call.count(")") and k + 1 < len(bare) and k - index < 6:
                k += 1
                call += " " + bare[k].strip()
            args, depth, part = [], 0, ""
            for ch in call:
                if ch in "([{":
                    depth += 1
                elif ch in ")]}":
                    if depth == 0:
                        break
                    depth -= 1
                if ch == "," and depth == 0:
                    args.append(part.strip())
                    part = ""
                    continue
                part += ch
            args.append(part.strip())
            first = args[0]
            if DEFAULT_ALONE.match(first) or ("default_of(" in first and DEFAULT_COMPARED.search(first)):
                out.append(index + 1)
    return out


def dict_names(bare):
    names = set()
    for code in bare:
        names.update(DICT_TYPED.findall(code))
        names.update(DICT_MADE.findall(code))
    return names


def file_rules(path, lines, world=None):
    """{rule: [line numbers]} of the rules of plan §3.1 counted on one file (game code or a test)."""
    world = world or World()
    raw = [c for c, _s, _m in lines]
    bare = ["" if s else bare_of(c) for c, s, _m in lines]
    code = ["" if s else c for c, s, _m in lines]
    out = defaultdict(list)
    if path.startswith("game/tests/"):
        if path not in TEST_RUNNERS:
            callables = callable_names(lines)
            for lineno, text in enumerate(bare, 1):
                out["call"] += [lineno] * sum(1 for m in CALL.finditer(text) if m.group(1) not in callables)
                out["has-method"] += [lineno] * len(HAS_METHOD.findall(text))
        out["test-default-literal"] = default_literals(bare)
        return {k: v for k, v in out.items() if v}
    dicts = dict_names(bare)
    funcs = enclosing(raw, bare)
    for lineno, (text, plain) in enumerate(zip(code, bare), 1):
        if not plain.strip():
            continue
        for m in (GET_SET.finditer(text) if "et(" in text else ()):
            if m.group(2) == "get" and m.group(3) == ",":
                continue  # Object.get takes one argument: a default after the key is a dictionary's
            if m.group(1) in dicts:
                continue
            out["string-access"].append(lineno)
        for literal, other in (META_KEY.findall(text) if "_meta(" in text else ()):
            if other or literal in world.shared_meta:
                out["string-access"].append(lineno)
        if "(" in text and ("onnect" in text or "signal(" in text or "map(" in text or "load(" in text):
            out["string-access"] += [lineno] * len(STRING_NAMED.findall(text))
        if "health." in plain and path != "game/core/health.gd":
            out["health-write"] += [lineno] * len(HEALTH_WRITE.findall(plain))
        if ".emit" in plain:
            for m in list(FOREIGN_EMIT.finditer(plain)) + list(FOREIGN_EMIT_SIGNAL.finditer(plain)):
                if m.group(1) != "self" and not m.group(1).startswith("Events"):
                    out["foreign-emit"].append(lineno)
        if "/on\"" in text and FLAG_KNOB.search(text) and FLAG_SET.search(plain):
            out["tuning-flag"].append(lineno)
        if funcs[lineno - 1] in TICK_FUNCS:
            out["tick-search"] += [lineno] * len(TREE_SEARCH.findall(plain))
        if "group" in text:
            out["tick-search"] += [lineno] * len(GROUP_LITERAL.findall(text))
        m = SIGNAL_DECL.match(plain) if plain.startswith("signal") else None
        if m and not m.group(1).startswith("_") and m.group(2) is not None:
            loose = [k for _n, k in split_params(m.group(2))
                     if not k or k in LOOSE_TYPES or k.startswith("Dictionary[")]
            if loose:
                out["boundary-type"].append(lineno)
        if world.catalog is not None and path not in FOREIGN_REGISTRIES:
            out["foreign-id"] += [lineno] * world.catalog.foreign(path, text, plain)
    for lineno, name, params, ret, _ind in signatures(raw, bare):
        if not name.startswith("_") and (ret == "Dictionary" or ret.startswith("Dictionary[")):
            out["boundary-type"].append(lineno)
        out["boundary-type"] += [lineno] * sum(1 for p, kind in split_params(params)
                                               if ACTOR_NAME.match(p) and kind in ("Node", "Node3D"))
    return {k: sorted(v) for k, v in out.items() if v}


class World:
    """What a file's rules need of the whole tree: the meta keys two files share, the content's catalog."""

    def __init__(self, shared_meta=frozenset(), catalog=None):
        self.shared_meta = shared_meta
        self.catalog = catalog


class Content:
    """One piece of content for foreign-id: its kind, its name and the basename prefixes of its own files."""

    def __init__(self, kind, name, prefixes):
        self.kind, self.name, self.prefixes = kind, name, tuple(prefixes)

    def owns(self, path):
        base = path.rsplit("/", 1)[-1]
        return any(base.startswith(p) for p in self.prefixes)


class Catalog:
    """The content's names: a StringName literal `&"id"`, a registry's const (`Roles.WELDER`), a class (`is X`,
    `as X`, `X.member`) -> the content they name."""
    LITERAL = re.compile(r'&"(\w+)"')
    QUALIFIED = re.compile(r"\b((?:Roles|Decree|TierDef)\.[A-Z_][A-Z0-9_]*)\b(?!\s*\()")

    def __init__(self):
        self.literals, self.qualified, self.classes = defaultdict(list), {}, {}
        self.entries = []
        self._class_word = None

    def add(self, content, literals=(), qualified=(), classes=()):
        self.entries.append(content)
        for word in literals:
            self.literals[word].append(content)
        for word in qualified:
            self.qualified[word] = content
        for word in classes:
            self.classes[word] = content

    def foreign(self, path, code, bare):
        """How many content names on a line (its code, its bare code) the file `path` does not own."""
        hits = []
        if '&"' in code:
            hits += [c for word in self.LITERAL.findall(code) for c in self.literals.get(word, ())]
        if "." in bare and ("Roles." in bare or "Decree." in bare or "TierDef." in bare):
            hits += [self.qualified[w] for w in self.QUALIFIED.findall(bare) if w in self.qualified]
        if self.classes:
            if self._class_word is None:
                self._class_word = re.compile(r"(?<![\w.])((?:is|as)\s+)?(%s)\b(\.[A-Za-z_])?" %
                                              "|".join(sorted(self.classes, key=len, reverse=True)))
            hits += [self.classes[m.group(2)] for m in self._class_word.finditer(bare) if m.group(1) or m.group(3)]
        return sum(1 for c in hits if not c.owns(path))


def module_prefixes(sublayers, stem):
    """The basename prefixes of a module's files when `stem` is its owner's file (enemies/kadrovik.gd -> kadrovik,
    kadr_), else (stem,)."""
    for _layer, (_order, rows_of) in sublayers.items():
        for patterns, _rank, module in rows_of:
            if module and any(p.rsplit("/", 1)[-1] == stem + ".gd" for p in patterns):
                return tuple(sorted({p.rsplit("/", 1)[-1].replace("*", "").replace(".gd", "").split("[")[0]
                                     for p in patterns}))
    return (stem,)


def content_catalog(texts, classes, sublayers, layers):
    """The content foreign-id counts: the roles of Roles.TABLE, the bosses (TierDef's boss ids, the classes of the
    actors' sublayer «bosses»), the drum modules of ModuleDb, the decrees with a file of run/decrees/."""
    out = Catalog()
    roles = texts.get(ROLES_FILE, "")
    consts = dict(re.findall(r'^const (\w+) := &"(\w+)"', roles, re.M))
    for const, stem in re.findall(r'^\t(\w+): \["res://enemies/(\w+)\.tscn"', roles, re.M):
        rid = consts.get(const)
        if rid is None:
            continue
        cls = [c for c, p in classes.items() if p == "game/enemies/%s.gd" % stem]
        out.add(Content("role", rid, (stem, stem.split("_")[0] + "_")), [rid], ["Roles." + const], cls)
    head = texts.get(TIERDEF_FILE, "").split("const TABLE", 1)[0]
    for const, bid in re.findall(r'^const (\w+) := &"(\w+)"', head, re.M):
        out.add(Content("boss", bid, (bid,)), [bid], ["TierDef." + const])
    actors = LAYER_NAMES.index("actors")
    if actors in sublayers and "bosses" in sublayers[actors][0]:
        rank = sublayers[actors][0].index("bosses")
        for cls, path in sorted(classes.items()):
            src = path[len("game/"):]
            if path.startswith("game/tests/") or layer_of(src, layers) != actors:
                continue
            at = sublayer_of(src, actors, sublayers)
            if at is None or at[0] != rank:
                continue
            stem = src.rsplit("/", 1)[-1][:-3]
            if at[1] and at[1] != cls:
                continue  # a part of a boss's module, not a boss
            out.add(Content("boss", cls, module_prefixes(sublayers, stem)), [stem], (), [cls])
    for mid in sorted(set(re.findall(r'"id": &"(\w+)"', texts.get(MODULES_FILE, "")))):
        out.add(Content("module", mid, (mid,)), [mid])
    for const, did in re.findall(r'^const (\w+) := &"(\w+)"', texts.get(DECREES_FILE, ""), re.M):
        if "game/run/decrees/%s.gd" % did in texts:
            out.add(Content("decree", did, (did,)), [did], ["Decree." + const])
    return out


def read(path):
    with open(path, encoding="utf-8", errors="replace") as handle:
        return handle.read()


def game_walk(root):
    """Every file under game/ but .godot: (path from root, hidden) - hidden: under a folder starting with «.»."""
    base = os.path.join(root, "game")
    for folder, dirs, names in os.walk(base):
        dirs[:] = [d for d in dirs if d != ".godot"]
        rel = os.path.relpath(folder, root).replace("\\", "/")
        hidden = any(part.startswith(".") for part in rel.split("/")[1:])
        for name in names:
            yield rel + "/" + name, hidden


def gd_files(root):
    return sorted(p for p, hidden in game_walk(root) if p.endswith(".gd") and not hidden)


def code_lines(text):
    """Each line as (code, in_string, comment): the code with its comment cut off (a `#` outside a string), whether
    the line is inside a triple-quoted string (its closing line too), the comment's text."""
    out = []
    in_triple = False
    for line in text.split("\n"):
        if in_triple:
            if '"""' in line:
                # What follows the closing quotes is read for a string it opens again (`""" + X.GLSL + """`).
                in_triple = scan_line(line[line.index('"""') + 3:])[2]
            out.append(("", True, ""))
            continue
        code, comment, in_triple = scan_line(line)
        out.append((code, False, comment))
    return out


def scan_line(line):
    """(code, comment, whether a triple-quoted string opens and stays open)."""
    cut = []
    quote = None
    i = 0
    while i < len(line):
        ch = line[i]
        if quote is None and line.startswith('"""', i):
            rest = line[i + 3:]
            if '"""' not in rest:
                cut.append(line[i:])
                return "".join(cut), "", True
            end = i + 3 + rest.index('"""') + 3
            cut.append(line[i:end])
            i = end
            continue
        if quote is None and ch == "#":
            return "".join(cut), line[i:], False
        if quote is None and ch in "\"'":
            quote = ch
        elif quote is not None and ch == "\\":
            cut.append(line[i:i + 2])
            i += 2
            continue
        elif quote is not None and ch == quote:
            quote = None
        cut.append(ch)
        i += 1
    return "".join(cut), "", False


def is_code(item):
    return item[1] or bool(item[0].strip())


def indent_of(line):
    return len(line) - len(line.lstrip("\t "))


def functions(text, lines):
    """[(qualified name, first line 1-based, lines of code)] - a function runs to its last line of code deeper than
    its `func` line (blank lines and comments after it belong to what follows)."""
    raw = text.split("\n")
    counted = [0]
    for item in lines:
        counted.append(counted[-1] + (1 if is_code(item) else 0))
    out = []
    classes = []  # (indent, name)
    open_funcs = []  # (indent, qualified, start index, last index)

    def close(upto_indent):
        while open_funcs and open_funcs[-1][0] >= upto_indent:
            _ind, name, start, last = open_funcs.pop()
            out.append((name, start + 1, counted[last + 1] - counted[start]))

    for index, (code, in_string, _comment) in enumerate(lines):
        if in_string:
            if open_funcs:
                ind, name, start, _last = open_funcs[-1]
                open_funcs[-1] = (ind, name, start, index)
            continue
        if not code.strip():
            continue
        ind = indent_of(raw[index])
        close(ind)
        while classes and classes[-1][0] >= ind:
            classes.pop()
        for k, item in enumerate(open_funcs):
            open_funcs[k] = (item[0], item[1], item[2], index)
        m = FUNC.match(code)
        if m:
            qualified = ".".join([c[1] for c in classes] + [m.group(2)])
            open_funcs.append((ind, qualified, index, index))
            continue
        m = INNER.match(code)
        if m:
            classes.append((ind, m.group(2)))
    close(-1)
    return out


def built_patterns(bodies):
    """Regexes of the knob names the code builds by string (`bodies`: each file's code_lines)."""
    pats = set()
    for lines in bodies:
        for code, in_string, _comment in lines:
            if in_string:
                continue
            for literal in STRING.findall(code):
                if "/" in literal and re.search(r"%[sd]", literal) and re.fullmatch(r"[a-z0-9_/%sd]+", literal):
                    pats.add("^" + re.sub(r"%[sd]", "[a-z0-9_]+", re.escape(literal).replace("\\%", "%")) + "$")
            for prefix in PREFIX_PLUS.findall(code):
                pats.add("^" + re.escape(prefix) + "[a-z0-9_/]+$")
            for suffix in SUFFIX_PLUS.findall(code):
                pats.add("^[a-z0-9_/]+" + re.escape(suffix) + "$")
    return [re.compile(p) for p in pats]


def knob_items(code, lines):
    """{(«knob», key): (1, where)} of the knobs the game's code declares and never reads; and the declared keys."""
    declared = defaultdict(list)
    used = defaultdict(int)
    aliases = defaultdict(list)
    for n in code:
        for lineno, (line, in_string, _comment) in enumerate(lines[n], 1):
            if in_string:
                continue
            decl = set(DECL.findall(line))
            for key in decl:
                declared[key].append("%s:%d" % (n, lineno))
            alias = ALIAS.match(line)
            for key in KEY.findall(line):
                if key in decl:
                    continue
                if alias and alias.group(2) == key:
                    aliases[key].append(alias.group(1))
                    continue
                used[key] += 1
    by_const = defaultdict(set)
    for key, consts in aliases.items():
        for const in consts:
            by_const[const].add(key)
    if by_const:
        word = re.compile(r"\b(%s)\b" % "|".join(re.escape(c) for c in sorted(by_const, key=len, reverse=True)))
        for n in code:
            for line, in_string, _comment in lines[n]:
                if in_string or ALIAS.match(line):
                    continue
                for const in word.findall(line):
                    for key in by_const[const]:
                        used[key] += 1
    patterns = built_patterns([lines[n] for n in code])
    found = {}
    for key, where in declared.items():
        if used[key] == 0 and not any(p.match(key) for p in patterns):
            found[("knob", key)] = (1, "declared %s, read nowhere in the game's code" % ", ".join(where[:2]))
    return found, declared


def folder_of(path):
    parts = path.split("/")
    return parts[1] if len(parts) > 2 else ""


def counter_rules(path):
    """The ratchets that count in the file `path` (game/...)."""
    test = path.startswith("game/tests/")
    folder = folder_of(path)
    rules = ["private", "comment-history"]
    if test:
        rules += ["test-reads", "test-skip"]
        return rules
    rules += ["call", "has-method", "object-field"]
    if not re.match(r"^game/run/tiers[^/]*\.gd$", path):
        rules.append("tier-compare")
    if folder not in VIEW and not path.endswith("_look.gd"):
        rules.append("look")
    rules.append("static-state")
    return rules


def callable_names(lines):
    """The names the file declares a Callable (CALLABLE_TYPED, CALLABLE_MADE): on code with its strings emptied."""
    names = set()
    for code, in_string, _comment in lines:
        if not in_string:
            bare = STRING_LITERAL.sub('""', code)
            names.update(CALLABLE_TYPED.findall(bare))
            names.update(CALLABLE_MADE.findall(bare))
    return names


def count_line(rule, code, bare, comment, callables=frozenset()):
    """How many times the ratchet `rule` is broken on a line: its code, the code with its strings emptied, its comment;
    `callables` - the names the file declares a Callable (the rule call skips them)."""
    if rule == "call":
        return sum(1 for m in CALL.finditer(bare) if m.group(1) not in callables)
    if rule == "has-method":
        return len(HAS_METHOD.findall(bare))
    if rule == "private":
        mine = sum(1 for m in PRIVATE.finditer(bare) if not (m.group(2) and m.group(1) in ENGINE_CALLBACKS))
        return mine + len(PRIVATE_BY_NAME.findall(code))
    if rule == "tier-compare":
        return len(TIER.findall(bare))
    if rule == "object-field":
        return 1 if FIELD.match(bare) else 0
    if rule == "look":
        return len(LOOK.findall(bare))
    if rule == "static-state":
        m = STATIC_VAR.match(bare)
        said = m.group(1) + " " + STATIC_VAR.match(code).group(2) if m else ""
        return 1 if m and not CACHE.search(said) and not STATIC_KEPT.search(m.group(1)) and not STATIC_KEPT.search(said) else 0
    if rule == "comment-history":
        return 1 if HISTORY.search(comment) else 0
    if rule == "test-reads":
        return 1 if READS_CODE.search(code) or READS_DOCS.search(code) else 0
    if rule == "test-skip":
        return 0 if re.match(r"\s*func\s", code) else len(SKIP.findall(bare))
    return 0


def counters(path, lines, world=None):
    """{rule: [line numbers, one per place]} of the ratchets broken in the file (the line rules and file_rules)."""
    rules = counter_rules(path)
    callables = callable_names(lines) if "call" in rules else frozenset()
    out = defaultdict(list)
    for lineno, (code, in_string, comment) in enumerate(lines, 1):
        if in_string:
            continue
        bare = STRING_LITERAL.sub('""', code)
        for rule in rules:
            for _ in range(count_line(rule, code, bare, comment, callables)):
                out[rule].append(lineno)
    for rule, where in file_rules(path, lines, world).items():
        out[rule] = sorted(out[rule] + where)
    return out


def load_layers(path):
    return [(parts[0], LAYER_NAMES.index(parts[1])) for parts in rows(path, 2) if parts[1] in LAYER_NAMES]


def layer_of(path, layers):
    """The layer of a path under game/: the first pattern of tools/layers.txt that matches; else app."""
    for pattern, layer in layers:
        if fnmatch.fnmatch(path, pattern):
            return layer
    return len(LAYER_NAMES) - 1


def parse_sublayers(text):
    """tools/sublayers.txt: ({layer: (sublayers bottom up, rows)}, problems). A section «[layer] a b c» names a layer's
    sublayers bottom up; its rows «pattern ... | sublayer» or «pattern ... | sublayer | module Name» follow. A row's
    patterns: fnmatch on the path under game/. A module (one class and its part files) is one row: all its files
    are at its sublayer, so owner <-> part never counts."""
    out, problems, modules = {}, [], set()
    section = None
    for lineno, raw in enumerate(text.splitlines(), 1):
        line = raw.split("#")[0].strip()
        if not line:
            continue
        head = re.match(r"^\[(\w+)\]\s*(.*)$", line)
        if head:
            section = None
            if head.group(1) not in LAYER_NAMES:
                problems.append("line %d: no layer %s" % (lineno, head.group(1)))
            elif LAYER_NAMES.index(head.group(1)) in out:
                problems.append("line %d: the layer %s has a section above" % (lineno, head.group(1)))
            else:
                section = LAYER_NAMES.index(head.group(1))
                out[section] = (head.group(2).split(), [])
            continue
        parts = [p.strip() for p in line.split("|")]
        if section is None or len(parts) < 2:
            problems.append("line %d: a row outside a section or without «| sublayer»" % lineno)
            continue
        order, rows_of = out[section]
        if parts[1] not in order:
            problems.append("line %d: no sublayer %s in [%s]" % (lineno, parts[1], LAYER_NAMES[section]))
            continue
        module = None
        if len(parts) > 2:
            m = re.match(r"^module\s+(\w+)$", parts[2])
            if not m:
                problems.append("line %d: the third column is «module Name»" % lineno)
                continue
            module = m.group(1)
            if module in modules:
                problems.append("line %d: the module %s has a row above" % (lineno, module))
            modules.add(module)
        rows_of.append((tuple(parts[0].split()), order.index(parts[1]), module))
    return out, problems


def load_sublayers(path):
    return parse_sublayers(read(path)) if os.path.exists(path) else ({}, [])


def sublayer_of(path, layer, sublayers):
    """(rank, module) of a path under game/ in its layer `layer`: a module's row first (a part never strays from its
    owner), then the first plain row that matches; else None."""
    if layer not in sublayers:
        return None
    rows_of = sublayers[layer][1]
    for patterns, rank, module in sorted(rows_of, key=lambda row: row[2] is None):
        if any(fnmatch.fnmatch(path, p) for p in patterns):
            return rank, module
    return None


def sublayer_gaps(names, layers, sublayers):
    """The game scripts (tests and art_test aside) of a layer with sublayers that no row of their layer matches."""
    out = []
    for n in names:
        if n.startswith(("game/tests/", "game/art_test/")):
            continue
        src = n[len("game/"):]
        layer = layer_of(src, layers)
        if layer in sublayers and sublayer_of(src, layer, sublayers) is None:
            out.append((src, LAYER_NAMES[layer]))
    return out


def is_frame_or_look(path):
    return any(fnmatch.fnmatch(path, f) for f in FRAMES) or path.startswith("art/") or path.endswith("_look.gd")


def layer_edges(names, texts, lines, layers, sublayers=None):
    """{(rule, path): [targets]}: the scripts of a higher layer each script names (class_name or preload of a .gd),
    the content of its own layer a frame names, and the scripts of a higher sublayer of its own layer it names."""
    mine = [n for n in names if not n.startswith(("game/tests/", "game/art_test/"))]
    if not layers:
        return {}
    classes = {}
    for n in mine:
        m = CLASS_NAME.search(texts[n])
        if m:
            classes[m.group(1)] = n
    known = set(mine)
    sublayers = sublayers or {}
    out = defaultdict(list)
    for n in mine:
        body = "\n".join(code if "load(" in code else STRING_LITERAL.sub('""', code)
                         for code, in_string, _comment in lines[n] if not in_string)
        targets = {classes[w] for w in IDENT.findall(body) if w in classes}
        targets |= {"game/" + q for q in PRELOAD_GD.findall(body)}
        src = n[len("game/"):]
        own = layer_of(src, layers)
        frame = any(fnmatch.fnmatch(src, f) for f in FRAMES)
        mine_sub = sublayer_of(src, own, sublayers)
        for q in sorted((targets & known) - {n}):
            dst = q[len("game/"):]
            other = layer_of(dst, layers)
            if other > own:
                out[("layer-up", n)].append(dst)
                continue
            if frame and other == own and not is_frame_or_look(dst):
                out[("layer-frame", n)].append(dst)
            their_sub = sublayer_of(dst, own, sublayers) if other == own else None
            if mine_sub and their_sub and their_sub[0] > mine_sub[0]:
                out[("sublayer-up", n)].append(dst)
    return dict(out)


def module_of(src, sublayers):
    """A script's module (path under game/): its row «module X» of tools/sublayers.txt, else the script itself."""
    for _layer, (_order, rows_of) in sublayers.items():
        for patterns, _rank, module in rows_of:
            if module and any(fnmatch.fnmatch(src, p) for p in patterns):
                return "module " + module
    return src


def strong_parts(nodes, edges):
    """Tarjan's strongly connected components of a graph {node: set(nodes)}, without recursion."""
    index, low, on, stack, out = {}, {}, set(), [], []
    counter = [0]
    for start in nodes:
        if start in index:
            continue
        work = [(start, iter(sorted(edges.get(start, ()))))]
        index[start] = low[start] = counter[0]
        counter[0] += 1
        stack.append(start)
        on.add(start)
        while work:
            node, it = work[-1]
            advanced = False
            for nxt in it:
                if nxt not in index:
                    index[nxt] = low[nxt] = counter[0]
                    counter[0] += 1
                    stack.append(nxt)
                    on.add(nxt)
                    work.append((nxt, iter(sorted(edges.get(nxt, ())))))
                    advanced = True
                    break
                if nxt in on:
                    low[node] = min(low[node], index[nxt])
            if advanced:
                continue
            work.pop()
            if work:
                low[work[-1][0]] = min(low[work[-1][0]], low[node])
            if low[node] == index[node]:
                part = []
                while True:
                    top = stack.pop()
                    on.discard(top)
                    part.append(top)
                    if top == node:
                        break
                out.append(sorted(part))
    return out


class Tree:
    """The game's scripts once read: code without comments, bare code, classes, references between scripts."""

    def __init__(self, names, texts, lines):
        self.names, self.texts, self.lines = names, texts, lines
        self.code = {n: ["" if s else c for c, s, _m in lines[n]] for n in names}
        self.bare = {n: [bare_of(c) for c in self.code[n]] for n in names}
        self.game = [n for n in names if not n.startswith(("game/tests/", "game/art_test/"))]
        self.classes = {}
        for n in names:
            m = CLASS_NAME.search(texts[n])
            if m and not n.startswith("game/tests/"):
                self.classes[m.group(1)] = n
        known = set(self.game)
        self.refs, self.types, self.extends = {}, {}, {}
        for n in self.game:
            body = "\n".join(self.bare[n])
            code = "\n".join(self.code[n])
            targets = {self.classes[w] for w in IDENT.findall(body) if w in self.classes}
            targets |= {"game/" + q for q in LOAD_GD.findall(code)}
            types = dict((w, p) for w, p in self.classes.items())
            for line in self.code[n]:
                m = CONST_PRELOAD.match(line)
                if m:
                    types[m.group(1)] = "game/" + m.group(2)
                m = EXTENDS_PATH.match(line) or EXTENDS_NAME.match(line)
                if m and n not in self.extends:
                    by_path = m.re is EXTENDS_PATH
                    base = "game/" + m.group(1) if by_path else self.classes.get(m.group(1))
                    if base in known:
                        self.extends[n] = (base, by_path)
                        targets.add(base)
            self.refs[n] = (targets & known) - {n}
            self.types[n] = types


def typed_uses(tree, n, names):
    """The lines of a script typing a field or a parameter with one of `names`."""
    found = []
    raw = [c for c, _s, _m in tree.lines[n]]
    field = re.compile(r"^(?:@\w+(?:\([^)]*\))?\s+)*(?:static\s+)?var\s+\w+\s*:\s*(?:%s)\b(?![\w.])" %
                       "|".join(sorted(names)))
    for lineno, text in enumerate(tree.bare[n], 1):
        if field.match(text):
            found.append(lineno)
    for lineno, _name, params, _ret, _ind in signatures(raw, tree.bare[n]):
        found += [lineno] * sum(1 for _p, kind in split_params(params) if kind in names)
    return sorted(found)


def part_pairs(tree):
    """{(part, host)}: two scripts naming each other, the host the one that makes the other (`X.new(`); when none
    or both make, the one typing the other (a field, a parameter) while not typed back is the part - both typing
    and none making: each is counted a part of the other."""
    def names_of(n, target):
        return {t for t, p in tree.types[n].items() if p == target}

    def makes(a, b):
        names = names_of(a, b)
        return bool(names) and re.search(r"\b(?:%s)\.new\(" % "|".join(sorted(names)), "\n".join(tree.bare[a]))

    out = set()
    for p in tree.game:
        for h in tree.refs[p]:
            if p not in tree.refs[h] or p > h:
                continue
            mp, mh = makes(p, h), makes(h, p)
            if mh and not mp:
                out.add((p, h))
            elif mp and not mh:
                out.add((h, p))
            else:
                tp = bool(names_of(p, h)) and bool(typed_uses(tree, p, names_of(p, h)))
                th = bool(names_of(h, p)) and bool(typed_uses(tree, h, names_of(h, p)))
                if tp:
                    out.add((p, h))
                if th:
                    out.add((h, p))
    return out


def part_hosts(tree, pairs=None):
    """{part: [lines]} - a part typing a field or a parameter with its host's class (its class_name or a preload
    const of it)."""
    out = {}
    for part, host in sorted(pairs if pairs is not None else part_pairs(tree)):
        names = {t for t, p in tree.types[part].items() if p == host}
        found = typed_uses(tree, part, names) if names else []
        if found:
            out[part] = sorted(out.get(part, []) + found)
    return out


def public_api(tree, n):
    """[(line, name)] of a script's public top-level functions and [(line, name)] of its public signals."""
    funcs, signals = [], []
    for lineno, text in enumerate(tree.bare[n], 1):
        m = PUBLIC_FUNC.match(text)
        if m:
            funcs.append((lineno, m.group(1)))
        m = PUBLIC_SIGNAL.match(text)
        if m:
            signals.append((lineno, m.group(1)))
    return funcs, signals


def word_files(tree, names):
    """{word: set(files)} of the words of the code (strings kept: a name in call_deferred("x") is a use)."""
    out = defaultdict(set)
    for n in names:
        for word in set(WORD.findall("\n".join(tree.code[n]))):
            out[word].add(n)
    return out


def surfaces(tree, words, pairs):
    """pub-surface {host: [lines]} (a public function only the host's parts name) and pub-size {file: [lines]}
    (its public functions and signals, when over PUB_FREE)."""
    only_parts, size = {}, {}
    for h in tree.game:
        funcs, signals = public_api(tree, h)
        if len(funcs) + len(signals) > PUB_FREE:
            size[h] = sorted(line for line, _name in funcs + signals)
        parts = {p for p, host in pairs if host == h}
        if not parts:
            continue
        found = [line for line, name in funcs if (words.get(name, set()) - {h}) and words[name] - {h} <= parts]
        if found:
            only_parts[h] = found
    return only_parts, size


def extends_chains(tree):
    """{heir: [line]} - a link `extends "res://…"` whose base has this one heir (by path or by class name)."""
    heirs = defaultdict(list)
    for n, (base, _by_path) in tree.extends.items():
        heirs[base].append(n)
    out = {}
    for n, (base, by_path) in tree.extends.items():
        if by_path and heirs[base] == [n]:
            out[n] = [next(i for i, line in enumerate(tree.code[n], 1) if EXTENDS_PATH.match(line))]
    return out


def cycles_of(tree, sublayers):
    """module-cycle {file: [targets]} - its edges to another module of its cycle of modules; and the files in the
    cycles of three files and more (cycle-files)."""
    module = {n: module_of(n[len("game/"):], sublayers) for n in tree.game}
    medges = defaultdict(set)
    for n in tree.game:
        for t in tree.refs[n]:
            if module[t] != module[n]:
                medges[module[n]].add(module[t])
    in_cycle = {}
    for k, part in enumerate(strong_parts(sorted(set(module.values())), medges)):
        if len(part) > 1:
            for m in part:
                in_cycle[m] = k
    mod_out = {}
    for n in tree.game:
        if module[n] not in in_cycle:
            continue
        hits = sorted(t[len("game/"):] for t in tree.refs[n]
                      if module[t] != module[n] and in_cycle.get(module[t]) == in_cycle[module[n]])
        if hits:
            mod_out[n] = hits
    files = [f for part in strong_parts(tree.game, tree.refs) if len(part) >= 3 for f in part]
    return mod_out, sorted(files)


def test_only_api(tree, root):
    """[path::name] of the game's public functions no game code names (scripts and scenes) but a test does."""
    game_words = defaultdict(int)
    for n in tree.game:
        for word in WORD.findall("\n".join(tree.code[n])):
            game_words[word] += 1
    for folder, dirs, files in os.walk(os.path.join(root, "game")):
        dirs[:] = [d for d in dirs if not d.startswith(".") and d != "tests"]
        for f in files:
            if f.endswith((".tscn", ".tres")):
                for word in re.findall(r'\bmethod="(\w+)"', read(os.path.join(folder, f))):
                    game_words[word] += 1
    test_words = set()
    for n in tree.names:
        if n.startswith("game/tests/"):
            test_words.update(WORD.findall("\n".join(tree.code[n])))
    defs = defaultdict(list)
    for n in tree.game:
        for text in tree.bare[n]:
            m = FUNC.match(text)
            if m and not m.group(2).startswith("_"):
                defs[m.group(2)].append("%s::%s" % (n, m.group(2)))
    return sorted(where for name, places in defs.items()
                  if game_words[name] <= len(places) and name in test_words for where in places)


def legacy_knobs(root):
    """{knob: [line]} of TestCase.LEGACY_PINS."""
    path = os.path.join(root, TEST_CASE)
    if not os.path.exists(path):
        return {}
    out = {}
    inside = False
    for lineno, line in enumerate(read(path).splitlines(), 1):
        if re.match(r"^const LEGACY_PINS\b", line):
            inside = True
        if inside:
            for key in KEY.findall(line.split("#")[0]):
                out[key] = [lineno]
            if line.startswith("}"):
                break
    return out


def shared_meta(tree):
    """The meta keys of two game files and more (a key of one file is its own)."""
    files = defaultdict(set)
    for n in tree.game:
        for text in tree.code[n]:
            for key in META.findall(text):
                files[key].add(n)
    return frozenset(k for k, f in files.items() if len(f) > 1)


def tree_rules(tree, sublayers, root, fast=False):
    """The ratchets {(rule, target): [lines or targets]} the whole tree decides (fast: the parts and the chains)."""
    out = {}
    pairs = part_pairs(tree)
    for n, where in part_hosts(tree, pairs).items():
        out[("part-host", n)] = where
    for n, where in extends_chains(tree).items():
        out[("extends-chain", n)] = where
    if fast:
        return out
    mods, files = cycles_of(tree, sublayers)
    for n, where in mods.items():
        out[("module-cycle", n)] = where
    if files:
        out[("cycle-files", "game")] = files
    only_parts, size = surfaces(tree, word_files(tree, tree.game), pairs)
    for n, where in only_parts.items():
        out[("pub-surface", n)] = where
    for n, where in size.items():
        out[("pub-size", n)] = where
    found = test_only_api(tree, root)
    if found:
        out[("test-only-api", "game")] = found
    return out


def scan(root, layers, sublayers=None, only=None):
    """The items {(rule, target): (size, where)}, the ratchets {(rule, path): [lines or targets]}, the class names,
    the declared knobs and the sizes over FILE_WARN / FUNC_WARN [(rule, target, size, where)]. `only` (fast): the
    per-file rules of these scripts and the cheap whole-tree ones."""
    items = {}
    ratchets = {}
    sizes = []
    sublayers = sublayers or {}
    names = gd_files(root)
    texts = {n: read(os.path.join(root, n)) for n in names}
    lines = {n: code_lines(texts[n]) for n in names}
    code = [n for n in names if not n.startswith("game/tests/")]
    tree = Tree(names, texts, lines)
    world = World(shared_meta(tree), content_catalog(texts, tree.classes, sublayers, layers))
    mine = names if only is None else [n for n in names if n in only]
    for n in mine:
        size = sum(1 for item in lines[n] if is_code(item))
        if size > FILE_WARN:
            sizes.append(("file", n, size, "%d lines of code" % size))
        if size > FILE_MAX:
            items[("file", n)] = (size, "%d lines of code" % size)
        for name, start, length in functions(texts[n], lines[n]):
            target = "%s::%s" % (n, name)
            if length > FUNC_WARN:
                sizes.append(("func", target, length, "line %d, %d lines of code" % (start, length)))
            if length > FUNC_MAX:
                items[("func", target)] = (length, "line %d, %d lines of code" % (start, length))
        for rule, where in counters(n, lines[n], world).items():
            ratchets[(rule, n)] = where
    edges = layer_edges(names, texts, lines, layers, sublayers)
    ratchets.update({k: v for k, v in edges.items() if only is None or k[1] in only})
    whole = tree_rules(tree, sublayers, root, fast=only is not None)
    ratchets.update({k: v for k, v in whole.items() if only is None or k[1] in only})
    legacy = legacy_pins(root)
    if legacy:
        ratchets[("legacy-pins", LEGACY_PINS)] = [lineno for lineno, _path in legacy]
    for key, where in legacy_knobs(root).items():
        ratchets[("legacy-knobs", key)] = where
    for n in code:
        if only is not None and n not in only:
            continue
        hits = [i for i, (line, s, _c) in enumerate(lines[n], 1) if not s and KNOB_BY_NAME.search(line)]
        if hits:
            items[("knob-by-name", n)] = (len(hits), "%d places, first line %d" % (len(hits), hits[0]))
    knobs, declared = knob_items(code, lines)
    items.update(knobs)
    classes = {}
    for n in names:
        for m in CLASS_NAME.finditer(texts[n]):
            classes[m.group(1)] = n
    return items, ratchets, classes, declared, sizes


def parse_warnings(paths):
    """{(«gd-warning», game/<script>): [lines]} of the GDScript warnings in the logs (each once: path, line, text)."""
    seen = set()
    for path in paths:
        if not os.path.exists(path):
            continue
        last = None
        for raw in read(path).splitlines():
            m = WARNING.match(raw)
            if m:
                last = m.group(1)
                continue
            at = WARNING_AT.match(raw)
            if at and last is not None:
                seen.add(("game/" + at.group(1), int(at.group(2)), last))
            last = None
    out = defaultdict(list)
    for script, line, _text in sorted(seen):
        out[("gd-warning", script)].append(line)
    return dict(out), seen


def rows(path, width):
    """The lines of a list «a | b | ...», split; comments and blanks skipped."""
    if not os.path.exists(path):
        return []
    out = []
    for raw in read(path).splitlines():
        line = raw.strip()
        if line and not line.startswith("#"):
            parts = [p.strip() for p in line.split("|")]
            if len(parts) >= width:
                out.append(parts)
    return out


def load_exceptions(path):
    out = {}
    for parts in rows(path, 4):
        m = re.search(r"\bmax\s+(\d+)", parts[4] if len(parts) > 4 else "")
        out[(parts[0], parts[1])] = {"owner": parts[2], "until": parts[3], "max": int(m.group(1)) if m else None,
                                     "note": " | ".join(parts[4:])}
    return out


def load_ceilings(path):
    """{(rule, target): max} of the ceilings' rows."""
    return {key: row["max"] for key, row in load_ceiling_rows(path)[0].items()}


def load_ceiling_rows(path):
    """({(rule, target): {max, owner, step}}, the plan's steps done): the rows «rule | target | max | owner | step N»
    (owner and step '' when missing) and the row «step-done | plan | N»."""
    out, done = {}, 0
    for parts in rows(path, 3):
        if not parts[2].isdigit():
            continue
        if parts[0] == "step-done":
            done = int(parts[2])
            continue
        out[(parts[0], parts[1])] = {"max": int(parts[2]), "owner": parts[3] if len(parts) > 3 else "",
                                     "step": parts[4] if len(parts) > 4 else ""}
    return out, done


def step_of(rule, target, layers):
    """The plan's step (1..6) that brings a row of `rule` on `target` to 0: RULE_STEP, else by the file's layer."""
    if rule in RULE_STEP:
        return RULE_STEP[rule]
    path = target.split("::")[0]
    if not path.startswith("game/") or path.startswith("game/tests/"):
        return 6
    layer = LAYER_NAMES[layer_of(path[len("game/"):], layers)]
    if layer == "shared":
        return SHARED_STEP.get(folder_of(path), 5)
    return LAYER_STEP.get(layer, 5)


def owner_of(rule, target):
    if rule in ("legacy-pins", "legacy-knobs"):
        return "game-qa-setup"
    return owner_by_folder(target) if target.startswith("game/") else "game-developer"


def load_variants(path):
    return {parts[0]: {"what": parts[1], "owner": parts[2], "until": parts[3]} for parts in rows(path, 4)}


def load_classes(path):
    if not os.path.exists(path):
        return set()
    return {l.strip() for l in read(path).splitlines() if l.strip() and not l.strip().startswith("#")}


def roles(root):
    folder = os.path.join(root, ".claude", "agents")
    if os.path.isdir(folder):
        found = {name[:-3] for name in os.listdir(folder) if name.endswith(".md")}
        if found:
            return found
    return set(ROLES)


def owner_by_folder(target):
    """The role that owns a path by its folder (.claude/roles/_common.md): QA's tests, the developer-3's look."""
    path = target.split("::")[0]
    if path.startswith("game/tests/qa/"):
        return "game-qa-setup"
    if folder_of(path) in VIEW:
        return "game-developer-3"
    return "game-developer"


def check_owner(kind, target, owner, until, known, today, errors, warnings, done=0):
    """An owner not a role or an until neither a date nor «step N» - an ERROR; a date gone by or a step done - a WARN."""
    if owner not in known:
        errors.append("RULE ERROR %s %s: owner '%s' is no role of .claude/agents/" % (kind, target, owner))
    if until == "keep" and kind == "variant":
        return
    if STEP.match(until):
        if int(until.split()[1]) <= done:
            warnings.append("RULE WARN %s %s: its %s is done (owner %s)" % (kind, target, until, owner))
    elif not DATE.match(until):
        errors.append("RULE ERROR %s %s: until '%s' is no date YYYY-MM-DD nor step N" % (kind, target, until))
    elif until < today:
        warnings.append("RULE WARN %s %s: its date %s has passed (owner %s)" % (kind, target, until, owner))


def judge_items(items, listed, known, today, out, done=0):
    """The items against tools/code_rules_exceptions.txt. A file or a function over FILE_MAX / FUNC_MAX has no
    exception in the game's code (decision 6): listed or not, an ERROR; the old tests' ones may only shrink."""
    errors, warnings, notes = out
    for (rule, target), (size, where) in sorted(items.items()):
        item = listed.get((rule, target))
        hard = rule in ("file", "func") and not target.startswith("game/tests/")
        if hard:
            errors.append("RULE ERROR %s %s: %s - over %d/%d lines of code, no exception (docs/engineering.md s4)" % (
                rule, target, where, FILE_MAX, FUNC_MAX))
        elif item is None:
            errors.append("RULE ERROR %s %s: %s - new (docs/engineering.md; the lead lists an old one)" % (rule, target, where))
        elif item["max"] is not None and size > item["max"]:
            errors.append("RULE ERROR %s %s: %s - grew past its listed max %d (owner %s)" % (rule, target, where, item["max"], item["owner"]))
        else:
            warnings.append("RULE WARN %s %s: %s (owner %s, until %s)" % (rule, target, where, item["owner"], item["until"]))
            if item["max"] is not None and size < item["max"]:
                notes.append("RULE NOTE %s %s: %d now, its max %d - lower it (--lower)" % (rule, target, size, item["max"]))
    for (rule, target), item in sorted(listed.items()):
        check_owner(rule, target, item["owner"], item["until"], known, today, errors, warnings, done)
        if (rule, target) not in items:
            notes.append("RULE NOTE %s %s: not found - take its line out of %s (--lower) (owner %s)" % (rule, target, EXCEPTIONS, item["owner"]))


def judge_sizes(sizes, out):
    """A file over FILE_WARN or a function over FUNC_WARN: a WARN - the slice's report lists what the file does."""
    _errors, warnings, _notes = out
    for rule, target, _size, where in sorted(sizes):
        warnings.append("RULE WARN size-%s %s: %s - over %d/%d: the slice's report lists what it does (s4)" % (
            rule, target, where, FILE_WARN, FUNC_WARN))


def judge_ratchets(counts, ceilings, rules, out, rows_of=None, known=None, done=0):
    """The counts {(rule, target): [lines]} against the ceilings {(rule, target): max}, for the ratchets in `rules`.
    With the rows (load_ceiling_rows): a row without its owner (a role) or its step - an ERROR; a row of a step
    done with a count left - a WARN."""
    errors, warnings, notes = out
    for (rule, path), where in sorted(counts.items()):
        if rule not in rules:
            continue
        top = ceilings.get((rule, path), DEFAULT_CEILING.get(rule, 0))
        if len(where) > top:
            errors.append("RULE ERROR %s %s: %d, its ceiling %d (docs/engineering.md s13; at %s)" % (
                rule, path, len(where), top, ", ".join(str(i) for i in where[:8])))
        elif len(where) < top:
            notes.append("RULE NOTE %s %s: %d, its ceiling %d - lower it (--lower)" % (rule, path, len(where), top))
    for (rule, path), top in sorted(ceilings.items()):
        if rule in rules and (rule, path) not in counts and top > DEFAULT_CEILING.get(rule, 0):
            notes.append("RULE NOTE %s %s: none now, its ceiling %d - lower it (--lower)" % (rule, path, top))
    for (rule, path), row in sorted((rows_of or {}).items()):
        if rule not in rules:
            continue
        if known is not None and row["owner"] not in known or not STEP.match(row["step"]):
            errors.append("RULE ERROR ceiling %s %s: owner '%s', step '%s' - a row needs a role of .claude/agents/ and"
                          " step N of the plan" % (rule, path, row["owner"], row["step"]))
        elif int(row["step"].split()[1]) <= done and len(counts.get((rule, path), [])) > DEFAULT_CEILING.get(rule, 0):
            warnings.append("RULE WARN %s %s: its %s is done, %d left (owner %s)" % (
                rule, path, row["step"], len(counts[(rule, path)]), row["owner"]))


def judge_variants(declared, variants, known, today, out):
    errors, warnings, notes = out
    for key in sorted(k for k in declared if VARIANT.search(k)):
        if key not in variants:
            errors.append("RULE ERROR variant %s (%s): a variant knob not in %s - its owner and date there (s5.3)" % (key, declared[key][0], VARIANTS))
    for key, item in sorted(variants.items()):
        check_owner("variant", key, item["owner"], item["until"], known, today, errors, warnings)
        if key not in declared:
            notes.append("RULE NOTE variant %s: declared nowhere - take it out of %s" % (key, VARIANTS))


def judge_files(root, out):
    """APPDATA under game/ (an ERROR) and scripts without their .uid (a WARN)."""
    errors, warnings, _notes = out
    stray = defaultdict(int)
    for path, _hidden in game_walk(root):
        parts = path.split("/")
        if parts[1] == ".logs" or "appdata" in parts[1:-1]:
            top = "/".join(parts[:parts.index("appdata") + 1]) if "appdata" in parts[1:-1] else "game/.logs"
            stray[top] += 1
    for top, n in sorted(stray.items()):
        errors.append("RULE ERROR appdata %s: %d files - APPDATA and copies live under the root .logs\\<role>\\ only (s9.4)" % (top, n))
    tracked = git_files(root)
    if tracked is None:
        tracked = {p for p, hidden in game_walk(root) if not hidden}
    missing = sorted(p for p in tracked if p.endswith(".gd") and p + ".uid" not in tracked)
    if missing:
        warnings.append("RULE WARN uid: %d scripts without their .uid in git (s9.3), first %s" % (len(missing), ", ".join(missing[:5])))


def scene_base(root, res_path):
    """The res:// path of the scene `res_path` inherits (its root node an instance), or None."""
    path = os.path.join(root, "game", res_path[len("res://"):])
    if not res_path.startswith("res://") or not os.path.isfile(path):
        return None
    text = read(path)
    m = SCENE_ROOT.search(text)
    if not m:
        return None
    for ext in SCENE_EXT.finditer(text):
        attrs = dict(SCENE_ATTR.findall(ext.group(1)))
        if attrs.get("id") == m.group(1):
            return attrs.get("path")
    return None


def judge_enemy_scenes(root, out):
    """A new scene of game/enemies/ inheriting no ENEMY_BASE (s2.6): a WARN; a name of ENEMY_OLD_SCENES gone: a NOTE."""
    _errors, warnings, notes = out
    folder = os.path.join(root, "game", "enemies")
    if not os.path.isdir(folder):
        return
    names = sorted(n[:-len(".tscn")] for n in os.listdir(folder) if n.endswith(".tscn"))
    for name in names:
        at = "res://enemies/%s.tscn" % name
        if at == ENEMY_BASE or name in ENEMY_OLD_SCENES:
            continue
        seen = set()
        while at is not None and at != ENEMY_BASE and at not in seen:
            seen.add(at)
            at = scene_base(root, at)
        if at != ENEMY_BASE:
            warnings.append("RULE WARN enemy-scene game/enemies/%s.tscn: inherits no %s - a new enemy's scene inherits"
                            " the base (s2.6)" % (name, ENEMY_BASE[len("res://"):]))
    for name in sorted(ENEMY_OLD_SCENES - set(names)):
        notes.append("RULE NOTE enemy-scene %s.tscn: in ENEMY_OLD_SCENES, no such scene - take it out" % name)


def legacy_pins(root):
    """The lines of LEGACY_PINS: [(line number, path under game/tests/)], comments and blanks skipped."""
    path = os.path.join(root, LEGACY_PINS)
    if not os.path.exists(path):
        return []
    out = []
    for lineno, line in enumerate(read(path).splitlines(), 1):
        line = line.strip()
        if line and not line.startswith("#"):
            out.append((lineno, line))
    return out


def judge_legacy_pins(root, out):
    """A line of LEGACY_PINS naming no test file: a new file of that name would run under the old pins."""
    errors, _warnings, _notes = out
    for lineno, path in legacy_pins(root):
        name = os.path.basename(path)
        if not (name.startswith("test_") and name.endswith(".gd")) or not os.path.isfile(os.path.join(root, "game", "tests", path)):
            errors.append("RULE ERROR legacy-pins %s:%d: %s is no test file - take the line out (s8.2)" % (LEGACY_PINS, lineno, path))


def git_files(root):
    if not os.path.exists(os.path.join(root, ".git")):
        return None
    done = subprocess.run(["git", "-C", root, "ls-files", "--", "game"], capture_output=True, text=True,
                          encoding="utf-8", errors="replace")
    return set(done.stdout.splitlines()) if done.returncode == 0 else None


def write_list(path, head, lines):
    with open(path, "w", encoding="utf-8", newline="\n") as handle:
        handle.write("\n".join(head + [""] + lines) + "\n")


EXCEPTIONS_HEAD = [
    "# docs/engineering.md §4.4: the old violations of tools/code_rules.py - «rule | target | owner | until | note».",
    "# Only the lead adds a line; a line goes when its violation is gone. «max N» - it may not grow (--lower lowers it).",
    "# The owner a role of .claude/agents/, until «step N» of docs/tasks/112_target_plan.md §4 (or a date).",
    "# file/func: only the old tests over 1000/80 lines - the game's code has no exception (decision 6).",
]
CEILINGS_HEAD = [
    "# docs/engineering.md §13: the ratchets of tools/code_rules.py - «rule | target | max | owner | step N»: the",
    "# count may not grow; a target not listed has 0 (pub-size: PUB_FREE). The owner a role of .claude/agents/, the",
    "# step of docs/tasks/112_target_plan.md §4 that brings the row to 0. Only lowered (--lower); --seed wrote it.",
    "# «step-done | plan | N»: the plan's steps done (the lead raises it at a step's control point).",
]
VARIANTS_HEAD = [
    "# docs/engineering.md §5.3: the variant knobs (*/on, */enabled, */mode, */preset, */structure, */variant) -",
    "# «key | what it chooses | owner | until». A chosen variant goes with its branch, knob, pins and this line.",
    "# until «keep»: no variant - a mechanic's own switch (a card, a setting).",
]


def item_line(rule, target, owner, until, size, where):
    note = "max %d; %s" % (size, where) if rule in ("file", "func", "knob-by-name") else where
    return "%s | %s | %s | %s | %s" % (rule, target, owner, until, note)


def ceiling_line(rule, target, top, owner, step):
    return "%s | %s | %d | %s | %s" % (rule, target, top, owner, step)


def fix_owner(owner, path, known):
    """A listed owner kept when it is a role; else (a guess with «?», a role gone) the owner of its folder."""
    return owner if owner in known else owner_by_folder(path)


def write_ceilings(path, done, lines):
    write_list(path, CEILINGS_HEAD, ["step-done | plan | %d" % done, ""] + lines)


def seed(root, lists, scans, warning_groups, layers):
    """The lists from what is there now: each count the largest of the scans (and of the warning logs' groups); the
    owners and steps listed kept, the new ones by the folder and the plan's step. The rows of gd-warning stay as
    listed when no log is given."""
    known = roles(root)
    items, counts = {}, {}
    for found, ratchets, _classes, _declared, _sizes in scans:
        for key, value in found.items():
            if key not in items or value[0] > items[key][0]:
                items[key] = value
        for key, where in ratchets.items():
            if len(where) > len(counts.get(key, [])):
                counts[key] = where
    old_rows, done = load_ceiling_rows(os.path.join(lists, CEILINGS))
    if warning_groups:
        for group in warning_groups:
            for key, where in parse_warnings(group)[0].items():
                if len(where) > len(counts.get(key, [])):
                    counts[key] = where
    else:
        for key, row in old_rows.items():
            if key[0] == "gd-warning":
                counts[key] = [0] * row["max"]
    old = load_exceptions(os.path.join(lists, EXCEPTIONS))
    lines = []
    for (rule, target), (size, where) in sorted(items.items()):
        item = old.get((rule, target))
        path = where.split("declared ")[-1].split(":")[0] if rule == "knob" else target
        owner = fix_owner(item["owner"], path, known) if item else owner_by_folder(path)
        until = item["until"] if item and STEP.match(item["until"]) else "step %d" % step_of(rule, path, layers)
        lines.append(item_line(rule, target, owner, until, size, where))
    write_list(os.path.join(lists, EXCEPTIONS), EXCEPTIONS_HEAD, lines)
    out = []
    for (rule, target), where in sorted(counts.items()):
        if len(where) <= DEFAULT_CEILING.get(rule, 0):
            continue
        row = old_rows.get((rule, target), {})
        owner = row["owner"] if row.get("owner") in known else owner_of(rule, target)
        step = row["step"] if STEP.match(row.get("step", "")) else "step %d" % step_of(rule, target, layers)
        out.append(ceiling_line(rule, target, len(where), owner, step))
    write_ceilings(os.path.join(lists, CEILINGS), done, out)
    print("seeded %d exceptions, %d ceilings" % (len(lines), len(out)))


def lower(lists, items, counts, rules, layers=None):
    """Ceilings and maxes down to what is there now (never up), their owners and steps kept; the lines of what is
    gone out."""
    path = os.path.join(lists, CEILINGS)
    rows_of, done = load_ceiling_rows(path)
    kept = []
    for (rule, target), row in sorted(rows_of.items()):
        top = row["max"]
        now = len(counts.get((rule, target), [])) if rule in rules else top
        if min(now, top) > DEFAULT_CEILING.get(rule, 0):
            owner = row["owner"] or owner_of(rule, target)
            step = row["step"] or ("step %d" % step_of(rule, target, layers or []))
            kept.append(ceiling_line(rule, target, min(now, top), owner, step))
    write_ceilings(path, done, kept)
    if "file" not in rules:
        print("lowered %d ceilings" % len(kept))
        return
    path = os.path.join(lists, EXCEPTIONS)
    listed = load_exceptions(path)
    lines = []
    for (rule, target), item in sorted(listed.items()):
        if (rule, target) not in items:
            continue
        size, where = items[(rule, target)]
        if item["max"] is None:
            lines.append("%s | %s | %s | %s | %s" % (rule, target, item["owner"], item["until"], item["note"]))
        else:
            lines.append(item_line(rule, target, item["owner"], item["until"], min(size, item["max"]), where))
    write_list(path, EXCEPTIONS_HEAD, lines)
    print("lowered %d ceilings, %d exceptions" % (len(kept), len(lines)))


def option(argv, name):
    """Every value given after `name`."""
    return [argv[i + 1] for i, arg in enumerate(argv[:-1]) if arg == name]


def check_warnings(lists, logs, do_lower):
    counts, seen = parse_warnings(logs)
    ceilings = load_ceilings(os.path.join(lists, CEILINGS))
    if do_lower:
        lower(lists, {}, counts, {"gd-warning"})
        return 0
    out = ([], [], [])
    judge_ratchets(counts, ceilings, {"gd-warning"}, out)
    errors, _warnings, notes = out
    for line in notes + errors:
        print(line)
    top = sum(v for (rule, _p), v in ceilings.items() if rule == "gd-warning")
    print("GD WARNINGS %d errors, %d warnings now, ceilings %d" % (len(errors), len(seen), top))
    return 1 if errors else 0


COUNTED = ("call", "has-method", "private", "tier-compare", "object-field", "look", "static-state", "comment-history",
           "test-reads", "test-skip", "layer-up", "layer-frame", "sublayer-up", "legacy-pins", "legacy-knobs",
           "string-access", "boundary-type", "health-write", "foreign-emit", "tuning-flag", "tick-search",
           "foreign-id", "part-host", "pub-surface", "pub-size", "extends-chain", "module-cycle", "cycle-files",
           "test-only-api", "test-default-literal")


# The rules only the full run decides: the cycles, the public surface, the API only tests call.
WHOLE_TREE = {"module-cycle", "cycle-files", "pub-surface", "pub-size", "test-only-api"}


def scorecard(items, ratchets, sizes, warnings=None):
    """[(row, count, files)]: every rule's count and the files (targets) it is in."""
    out = []
    for rule, limit in (("file", FILE_WARN), ("func", FUNC_WARN)):
        hits = [s for s in sizes if s[0] == rule]
        out.append(("size-%s-%d" % (rule, limit), len(hits), len({s[1].split("::")[0] for s in hits})))
    for rule, limit in (("file", FILE_MAX), ("func", FUNC_MAX)):
        hits = [k for k in items if k[0] == rule]
        out.append(("size-%s-%d" % (rule, limit), len(hits), len({k[1].split("::")[0] for k in hits})))
    for rule in ("knob", "knob-by-name"):
        hits = [(k, v) for k, v in items.items() if k[0] == rule]
        out.append((rule, sum(v[0] for _k, v in hits), len(hits)))
    for rule in COUNTED + (("gd-warning",) if warnings is not None else ()):
        source = warnings if rule == "gd-warning" else ratchets
        hits = [(k, v) for k, v in source.items() if k[0] == rule]
        out.append((rule, sum(len(v) for _k, v in hits), len(hits)))
    return out


def read_scorecard(path):
    """{row: count} of a scorecard saved before (its lines «row | count | files»)."""
    out = {}
    for parts in rows(path, 3):
        if parts[1].isdigit():
            out[parts[0]] = int(parts[1])
    return out


def print_scorecard(table, base=None):
    """The table, against `base` when given; the number of rows that grew."""
    grew = 0
    print("SCORECARD row | count | files" + (" | base | change" if base is not None else ""))
    for row, count, files in table:
        if base is None:
            print("%s | %d | %d" % (row, count, files))
            continue
        was = base.get(row)
        change = "new" if was is None else "%+d" % (count - was)
        if was is not None and count > was:
            grew += 1
            change += " GREW"
        print("%s | %d | %d | %s | %s" % (row, count, files, "-" if was is None else was, change))
    if base is not None:
        print("SCORECARD %d rows grew" % grew)
    return grew


def changed_scripts(root):
    """The game's scripts changed against HEAD (staged or not) and the untracked ones."""
    out = set()
    for args in (["diff", "--name-only", "HEAD", "--", "game"], ["ls-files", "--others", "--exclude-standard", "--", "game"]):
        done = subprocess.run(["git", "-C", root] + args, capture_output=True, text=True, encoding="utf-8", errors="replace")
        if done.returncode == 0:
            out.update(line.strip() for line in done.stdout.splitlines() if line.strip().endswith(".gd"))
    return {p for p in out if os.path.isfile(os.path.join(root, p))}


def main(argv):
    root = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
    if "--root" in argv:
        root = os.path.abspath(option(argv, "--root")[0])
    lists = os.path.abspath(option(argv, "--lists")[0]) if "--lists" in argv else os.path.join(root, "tools")
    logs = [[p for p in group.split(",") if p] for group in option(argv, "--warnings")]
    layers = load_layers(os.path.join(lists, LAYERS))
    if "--seed" in argv:
        subs = load_sublayers(os.path.join(lists, SUBLAYERS))[0]
        scans = [scan(root, layers, subs)] + [scan(os.path.abspath(other), layers, subs) for other in option(argv, "--with")]
        seed(root, lists, scans, logs, layers)
        return 0
    if logs and "--scorecard" not in argv:
        return check_warnings(lists, [p for group in logs for p in group], "--lower" in argv)
    subs, sub_problems = load_sublayers(os.path.join(lists, SUBLAYERS))
    fast = "--fast" in argv
    only = None
    if fast:
        given = [p.strip().replace("\\", "/") for group in option(argv, "--paths") for p in group.split(",") if p.strip()]
        only = set(given) if given else changed_scripts(root)
        only = {p for p in only if p.startswith("game/") and p.endswith(".gd")}
    items, ratchets, classes, declared, sizes = scan(root, layers, subs, only)
    if "--scorecard" in argv:
        warned = parse_warnings([p for group in logs for p in group])[0] if logs else None
        base = option(argv, "--base")
        return 1 if print_scorecard(scorecard(items, ratchets, sizes, warned),
                                    read_scorecard(base[0]) if base else None) else 0
    counted = set(COUNTED) - (WHOLE_TREE if fast else set())
    if "--lower" in argv:
        lower(lists, items, ratchets, counted | {"file"}, layers)
        return 0
    today = datetime.date.today().isoformat()
    known = roles(root)
    out = ([], [], [])
    rows_of, done = load_ceiling_rows(os.path.join(lists, CEILINGS))
    ceilings = {k: r["max"] for k, r in rows_of.items()}
    listed = load_exceptions(os.path.join(lists, EXCEPTIONS))
    if fast:
        ceilings = {k: v for k, v in ceilings.items() if k[1] in only}
        rows_of = {}
        listed = {k: v for k, v in listed.items() if k[1].split("::")[0] in only and k[0] != "knob"}
        items = {k: v for k, v in items.items() if k[0] != "knob"}
        ratchets = {k: v for k, v in ratchets.items() if k[1] in only}
    judge_items(items, listed, known, today, out, done)
    judge_sizes(sizes, out)
    judge_ratchets(ratchets, ceilings, counted, out, rows_of, known, done)
    errors, warnings, notes = out
    if not fast:
        judge_variants(declared, load_variants(os.path.join(lists, VARIANTS)), known, today, out)
        judge_files(root, out)
        judge_legacy_pins(root, out)
        judge_enemy_scenes(root, out)
        for problem in sub_problems:
            errors.append("RULE ERROR sublayer %s %s (docs/engineering.md s1.1)" % (SUBLAYERS, problem))
        for path, layer in sublayer_gaps(gd_files(root), layers, subs):
            errors.append("RULE ERROR sublayer %s: the layer %s has sublayers, no row of %s matches it" % (path, layer, SUBLAYERS))
        for script, way in scene_cycles.cycles(os.path.join(root, "game")):
            short = [r[len("res://"):] for r in [script] + way]
            errors.append("RULE ERROR cycle %s preloads %s - a load cycle: the path and load() at run time" % (
                short[0], " -> ".join(short[1:])))
    names = load_classes(os.path.join(lists, CLASSES))
    for name, path in sorted(classes.items()):
        if name not in names:
            errors.append("RULE ERROR class %s (%s): not in %s - add it in the commit that makes it" % (name, path, CLASSES))
    for name in sorted(names - set(classes)):
        notes.append("RULE NOTE class %s: listed, no script has it - take it out of %s" % (name, CLASSES))
    # Warnings first, the errors last (check.ps1 shows a failed step's last 25 lines).
    for line in warnings + notes + errors:
        print(line)
    if fast:
        print("CODE RULES FAST %d scripts" % len(only))
    print("CODE RULES %d errors, %d warnings, %d notes" % (len(errors), len(warnings), len(notes)))
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
