"""The project's code rules by machine (docs/engineering.md §13); step 2b-code-rules of tools/check.ps1, and with
--warnings step 3w-warnings (the GDScript warnings step 3-compile printed).

Two kinds of rules, on the game/ folder of a project (the shared tree or a copy; hidden folders skipped):

Items - each old one listed in tools/code_rules_exceptions.txt «rule | target | owner | until | note»: a WARN; not
listed - an ERROR; past its «max N» - an ERROR; smaller than its max - a NOTE to lower it.
  file          a .gd over FILE_MAX lines of code (comments and blank lines not counted) (§4.1);
  func          a function over FUNC_MAX lines of code, target path::function (path::Class.function inside) (§4.1);
  knob          a knob declared in the game's code (`&"a/b": value`) that its code never reads (§5.4);
  knob-by-name  behaviour by a knob's name: String(key).contains / begins_with / ends_with (§5.5).
The owner is a role of .claude/agents/, until a date YYYY-MM-DD: else an ERROR; past the date - a WARN.

Ratchets - a count per file, its ceiling in tools/code_rules_ceilings.txt «rule | path | max» (a file not listed:
0). Past the ceiling - an ERROR; below it - a NOTE to lower it (--lower).
  call             `call(&"name")` / `.call("name")` in the game's code (§3.1) - but on a bare name the file declares
                   a Callable (`name: Callable`, `var name := Callable(...)`, `var name := func ...`): §3.1 allows it;
  has-method       has_method( in the game's code (§3.1);
  private          another object's private: `x._y` (not self/super), call/get/set(&"_y") - everywhere (§4.3, §8.3)
                   but a call of an engine callback (`node._process(delta)`, ENGINE_CALLBACKS) - the engine's API;
  tier-compare     level/tier compared with a number, game code outside run/tiers*.gd (§2.3);
  object-field     a field typed RefCounted or Object in the game's code (§3.2);
  look             a mesh, material or Label3D made outside art/, ui/, story/, art_test/ and *_look.gd (§2.7);
  static-state     a static var that is no cache in the logical folders (§6.1);
  comment-history  a comment naming a task, the author, the lead, the critic, a role or .logs/ (§7.1);
  test-reads       a test reading code or documents: awaits*/code_holds, a source's text, ../docs, ../assets (§8.1);
  test-skip        a test's pending( or check(true, ...) (§8.6);
  gd-warning       GDScript warnings of a script (--warnings: step 3-compile's log, run with -d) (§3.4);
  layer-up         the scripts of a higher layer a script names by class_name or preload - the layers in
                   tools/layers.txt, game code but tests/ and art_test/ (§1.1);
  layer-frame      the content of its own layer a frame (FRAMES: base classes, registries) names - its looks
                   (art/, *_look.gd) are its own (§1.2);
  sublayer-up      the scripts of a higher sublayer of its own layer a script names - the sublayers and modules in
                   tools/sublayers.txt; a module's files share its owner's sublayer, so owner <-> part is legal (§1.1);
  legacy-pins      the test files of game/tests/legacy_pins.txt, run under TestCase.LEGACY_PINS: the list only
                   shrinks (§8.2) - and a line naming no test file is an ERROR.
Errors without a list:
  cycle            a preload of a scene or a resource on a load cycle (tools/scene_cycles.py);
  class            a class_name not in tools/code_rules_classes.txt (§9.2);
  variant          a variant knob (*/on, */enabled, */mode, */preset, */structure, */variant) not in
                   tools/knob_variants.txt «key | what it chooses | owner | until» (§5.3);
  appdata          any file under game/.logs or a game/**/appdata folder (§9.4);
  sublayer         tools/sublayers.txt: a row of an unknown layer or sublayer, a module in two rows, a script of a
                   layer with sublayers that no row of its layer matches.
A WARN: a script in git without its .uid in git (§9.3).
A WARN: a scene of game/enemies/ not in ENEMY_OLD_SCENES that inherits no enemies/enemy_base.tscn (itself or
through a scene that does) (§2.6); a NOTE: a name of ENEMY_OLD_SCENES with no scene - take it out.

    python tools/code_rules.py [--root <project>] [--lists <folder of the lists>]
    python tools/code_rules.py --warnings <log>[,<log>...]       compare the GDScript warnings with the ceilings
    python tools/code_rules.py --lower [--warnings <logs>]       lower ceilings and maxes to what is now
    python tools/code_rules.py --seed [--with <root>]... [--warnings <logs>]...   write the lists from what is now
--seed takes the largest count of each root (the shared tree and a HEAD copy) and keeps the owners and dates listed.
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

FILE_MAX = 700
FUNC_MAX = 60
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
DEFAULT_UNTIL = "2027-01-31"
ITEM_RULES = ("file", "func", "knob", "knob-by-name")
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
LOGIC = ("run", "drum", "enemies", "waves", "combat", "player", "rooms", "env", "pickups")
VIEW = ("art", "ui", "story", "art_test")
IDENT = re.compile(r"\b([A-Z]\w+)\b")
PRELOAD_GD = re.compile(r'preload\("res://([^"]+\.gd)"\)')
WARNING = re.compile(r"^WARNING: (.*)$")
WARNING_AT = re.compile(r"^\s+at: GDScript::reload \(res://([^:]+):(\d+)\)")
SCENE_ROOT = re.compile(r"^\[node (?![^\]]*\bparent=)[^\]]*\binstance=ExtResource\(\s*\"([^\"]+)\"\s*\)", re.M)
SCENE_EXT = re.compile(r"^\[ext_resource\b([^\]]*)\]", re.M)
SCENE_ATTR = re.compile(r'\b(path|id)="([^"]*)"')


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
    if folder in LOGIC:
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
        return 1 if m and not CACHE.search(m.group(1) + " " + STATIC_VAR.match(code).group(2)) else 0
    if rule == "comment-history":
        return 1 if HISTORY.search(comment) else 0
    if rule == "test-reads":
        return 1 if READS_CODE.search(code) or READS_DOCS.search(code) else 0
    if rule == "test-skip":
        return 0 if re.match(r"\s*func\s", code) else len(SKIP.findall(bare))
    return 0


def counters(path, lines):
    """{rule: [line numbers, one per place]} of the ratchets broken in the file."""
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


def scan(root, layers, sublayers=None):
    """The items {(rule, target): (size, where)}, the ratchets {(rule, path): [lines or targets]}, the class names
    and the declared knobs."""
    items = {}
    ratchets = {}
    names = gd_files(root)
    texts = {n: read(os.path.join(root, n)) for n in names}
    lines = {n: code_lines(texts[n]) for n in names}
    code = [n for n in names if not n.startswith("game/tests/")]
    for n in names:
        size = sum(1 for item in lines[n] if is_code(item))
        if size > FILE_MAX:
            items[("file", n)] = (size, "%d lines of code" % size)
        for name, start, length in functions(texts[n], lines[n]):
            if length > FUNC_MAX:
                items[("func", "%s::%s" % (n, name))] = (length, "line %d, %d lines of code" % (start, length))
        for rule, where in counters(n, lines[n]).items():
            ratchets[(rule, n)] = where
    ratchets.update(layer_edges(names, texts, lines, layers, sublayers))
    legacy = legacy_pins(root)
    if legacy:
        ratchets[("legacy-pins", LEGACY_PINS)] = [lineno for lineno, _path in legacy]
    for n in code:
        hits = [i for i, (line, s, _c) in enumerate(lines[n], 1) if not s and KNOB_BY_NAME.search(line)]
        if hits:
            items[("knob-by-name", n)] = (len(hits), "%d places, first line %d" % (len(hits), hits[0]))
    knobs, declared = knob_items(code, lines)
    items.update(knobs)
    classes = {}
    for n in names:
        for m in CLASS_NAME.finditer(texts[n]):
            classes[m.group(1)] = n
    return items, ratchets, classes, declared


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
    out = {}
    for parts in rows(path, 3):
        if parts[2].isdigit():
            out[(parts[0], parts[1])] = int(parts[2])
    return out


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


def check_owner(kind, target, owner, until, known, today, errors, warnings):
    """An owner not a role or an until not a date - an ERROR; a date gone by - a WARN."""
    if owner not in known:
        errors.append("RULE ERROR %s %s: owner '%s' is no role of .claude/agents/" % (kind, target, owner))
    if until == "keep" and kind == "variant":
        return
    if not DATE.match(until):
        errors.append("RULE ERROR %s %s: until '%s' is no date YYYY-MM-DD" % (kind, target, until))
    elif until < today:
        warnings.append("RULE WARN %s %s: its date %s has passed (owner %s)" % (kind, target, until, owner))


def judge_items(items, listed, known, today, out):
    errors, warnings, notes = out
    for (rule, target), (size, where) in sorted(items.items()):
        item = listed.get((rule, target))
        if item is None:
            errors.append("RULE ERROR %s %s: %s - new (docs/engineering.md; the lead lists an old one)" % (rule, target, where))
        elif item["max"] is not None and size > item["max"]:
            errors.append("RULE ERROR %s %s: %s - grew past its listed max %d (owner %s)" % (rule, target, where, item["max"], item["owner"]))
        else:
            warnings.append("RULE WARN %s %s: %s (owner %s, until %s)" % (rule, target, where, item["owner"], item["until"]))
            if item["max"] is not None and size < item["max"]:
                notes.append("RULE NOTE %s %s: %d now, its max %d - lower it (--lower)" % (rule, target, size, item["max"]))
    for (rule, target), item in sorted(listed.items()):
        check_owner(rule, target, item["owner"], item["until"], known, today, errors, warnings)
        if (rule, target) not in items:
            notes.append("RULE NOTE %s %s: not found - take its line out of %s (--lower) (owner %s)" % (rule, target, EXCEPTIONS, item["owner"]))


def judge_ratchets(counts, ceilings, rules, out):
    """The counts {(rule, path): [lines]} against the ceilings, for the ratchets in `rules`."""
    errors, _warnings, notes = out
    for (rule, path), where in sorted(counts.items()):
        if rule not in rules:
            continue
        top = ceilings.get((rule, path), 0)
        if len(where) > top:
            errors.append("RULE ERROR %s %s: %d, its ceiling %d (docs/engineering.md s13; lines %s)" % (
                rule, path, len(where), top, ", ".join(str(i) for i in where[:8])))
        elif len(where) < top:
            notes.append("RULE NOTE %s %s: %d, its ceiling %d - lower it (--lower)" % (rule, path, len(where), top))
    for (rule, path), top in sorted(ceilings.items()):
        if rule in rules and (rule, path) not in counts and top > 0:
            notes.append("RULE NOTE %s %s: none now, its ceiling %d - lower it (--lower)" % (rule, path, top))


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
    "# The owner a role of .claude/agents/, until a date YYYY-MM-DD.",
]
CEILINGS_HEAD = [
    "# docs/engineering.md §13: the ratchets of tools/code_rules.py - «rule | path | max»: the count in a file may",
    "# not grow; a file not listed has 0. Only lowered (python tools/code_rules.py --lower); --seed wrote it.",
]
VARIANTS_HEAD = [
    "# docs/engineering.md §5.3: the variant knobs (*/on, */enabled, */mode, */preset, */structure, */variant) -",
    "# «key | what it chooses | owner | until». A chosen variant goes with its branch, knob, pins and this line.",
    "# until «keep»: no variant - a mechanic's own switch (a card, a setting).",
]


def item_line(rule, target, owner, until, size, where):
    note = "max %d; %s" % (size, where) if rule in ("file", "func", "knob-by-name") else where
    return "%s | %s | %s | %s | %s" % (rule, target, owner, until, note)


def fix_owner(owner, path, known):
    """A listed owner kept when it is a role; else (a guess with «?», a role gone) the owner of its folder."""
    return owner if owner in known else owner_by_folder(path)


def seed(root, lists, scans, warning_groups):
    """The lists from what is there now: each count the largest of the scans (and of the warning logs' groups)."""
    known = roles(root)
    items, counts = {}, {}
    for found, ratchets, _classes, _declared in scans:
        for key, value in found.items():
            if key not in items or value[0] > items[key][0]:
                items[key] = value
        for key, where in ratchets.items():
            if len(where) > len(counts.get(key, [])):
                counts[key] = where
    for group in warning_groups:
        for key, where in parse_warnings(group)[0].items():
            if len(where) > len(counts.get(key, [])):
                counts[key] = where
    old = load_exceptions(os.path.join(lists, EXCEPTIONS))
    lines = []
    for (rule, target), (size, where) in sorted(items.items()):
        item = old.get((rule, target))
        path = where.split("declared ")[-1].split(":")[0] if rule == "knob" else target
        owner = fix_owner(item["owner"], path, known) if item else owner_by_folder(path)
        until = item["until"] if item and DATE.match(item["until"]) else DEFAULT_UNTIL
        lines.append(item_line(rule, target, owner, until, size, where))
    write_list(os.path.join(lists, EXCEPTIONS), EXCEPTIONS_HEAD, lines)
    write_list(os.path.join(lists, CEILINGS), CEILINGS_HEAD,
               ["%s | %s | %d" % (rule, path, len(where)) for (rule, path), where in sorted(counts.items())])
    print("seeded %d exceptions, %d ceilings" % (len(lines), len(counts)))


def lower(lists, items, counts, rules):
    """Ceilings and maxes down to what is there now (never up); the lines of what is gone out."""
    path = os.path.join(lists, CEILINGS)
    ceilings = load_ceilings(path)
    kept = []
    for (rule, target), top in sorted(ceilings.items()):
        now = len(counts.get((rule, target), [])) if rule in rules else top
        if min(now, top) > 0:
            kept.append("%s | %s | %d" % (rule, target, min(now, top)))
    write_list(path, CEILINGS_HEAD, kept)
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


def main(argv):
    root = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
    if "--root" in argv:
        root = os.path.abspath(option(argv, "--root")[0])
    lists = os.path.abspath(option(argv, "--lists")[0]) if "--lists" in argv else os.path.join(root, "tools")
    logs = [[p for p in group.split(",") if p] for group in option(argv, "--warnings")]
    if "--seed" in argv:
        layers = load_layers(os.path.join(lists, LAYERS))
        subs = load_sublayers(os.path.join(lists, SUBLAYERS))[0]
        scans = [scan(root, layers, subs)] + [scan(os.path.abspath(other), layers, subs) for other in option(argv, "--with")]
        seed(root, lists, scans, logs)
        return 0
    if logs:
        return check_warnings(lists, [p for group in logs for p in group], "--lower" in argv)
    layers = load_layers(os.path.join(lists, LAYERS))
    subs, sub_problems = load_sublayers(os.path.join(lists, SUBLAYERS))
    items, ratchets, classes, declared = scan(root, layers, subs)
    counted = {"call", "has-method", "private", "tier-compare", "object-field", "look", "static-state",
               "comment-history", "test-reads", "test-skip", "layer-up", "layer-frame", "sublayer-up", "legacy-pins"}
    if "--lower" in argv:
        lower(lists, items, ratchets, counted | {"file"})
        return 0
    today = datetime.date.today().isoformat()
    known = roles(root)
    out = ([], [], [])
    judge_items(items, load_exceptions(os.path.join(lists, EXCEPTIONS)), known, today, out)
    judge_ratchets(ratchets, load_ceilings(os.path.join(lists, CEILINGS)), counted, out)
    judge_variants(declared, load_variants(os.path.join(lists, VARIANTS)), known, today, out)
    judge_files(root, out)
    judge_legacy_pins(root, out)
    judge_enemy_scenes(root, out)
    errors, warnings, notes = out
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
    print("CODE RULES %d errors, %d warnings, %d notes" % (len(errors), len(warnings), len(notes)))
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
