"""The game's graph and the rules it decides (docs/engineering.md §1.1, §1.2; plan docs/tasks/112_target_plan.md §3.1):
the layers and sublayers, the references between scripts, the cycles (module-cycle, cycle-files), the parts and their
hosts (part-host, pub-surface, pub-size), the chains (extends-chain), the content's names (foreign-id), the API only
tests name (test-only-api) and the scripts named by a path in a string (path-edge, the catalogs). Its input is the scripts' texts and code lines tools/code_rules.py reads and the lists it
parses; it reads no file and knows nothing of code_rules.

The code lines: per line (code with its comment cut, whether inside a triple-quoted string, the comment).
"""
import fnmatch
import re
from collections import defaultdict

# A class's public functions and signals free of a ceiling (pub-size); a row lists a class over it.
PUB_FREE = 30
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
FUNC = re.compile(r"^(\s*)(?:static\s+)?func\s+([A-Za-z_][A-Za-z0-9_]*)\s*\(")
CLASS_NAME = re.compile(r"^class_name\s+([A-Za-z_][A-Za-z0-9_]*)", re.M)
STRING_LITERAL = re.compile(r'"(?:[^"\\\n]|\\.)*"|\'(?:[^\'\\\n]|\\.)*\'')
IDENT = re.compile(r"\b([A-Z]\w+)\b")
PRELOAD_GD = re.compile(r'preload\("res://([^"]+\.gd)"\)')
PUBLIC_FUNC = re.compile(r"^(?:static\s+)?func\s+([A-Za-z]\w*)\s*\(")
PUBLIC_SIGNAL = re.compile(r"^signal\s+([A-Za-z]\w*)\b")
CONST_PRELOAD = re.compile(r"^\s*const\s+([A-Za-z_]\w*)\s*(?::\s*\w+\s*)?:?=\s*preload\(\s*\"res://([^\"]+\.gd)\"\s*\)")
LOAD_GD = re.compile(r"(?<![\w.])(?:pre)?load\(\s*\"res://([^\"]+\.gd)\"\s*\)")
EXTENDS_PATH = re.compile(r"^extends\s+\"res://([^\"]+\.gd)\"")
EXTENDS_NAME = re.compile(r"^extends\s+([A-Za-z_]\w*)\b")
WORD = re.compile(r"\b([A-Za-z_]\w*)\b")
# foreign-id: where a content's name is its own (plan §3.1) - its registry and its tier's data (TierDef's rows).
FOREIGN_REGISTRIES = ("game/run/roles.gd", "game/run/role_def.gd", "game/drum/module_db.gd", "game/run/tier_def.gd")
# path-edge: the catalogs - the registries whose rows name their content's script by a path (docs/engineering.md §14:
# one row in the registry of its kind is the extension point). A script's path in a string anywhere else is an edge
# the graph does not see: counted per file. A new registry joins this list in the commit that makes it.
PATH_CATALOGS = ("game/run/roles.gd", "game/drum/module_db.gd", "game/run/tier_def.gd", "game/ui/screens.gd",
                 "game/rooms/room_things.gd", "game/rooms/room_forms.gd", "game/run/easter/easter_rooms.gd",
                 "game/run/resident_events.gd")
ROLES_FILE = "game/run/roles.gd"
MODULES_FILE = "game/drum/module_db.gd"
# A decree: a script of run/decrees/ from Decree, its id its file's name (its order and bans in it, its tiers in TierDef).
DECREE_SCRIPT = re.compile(r"^game/run/decrees/(\w+)\.gd$")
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


class Content:
    """One piece of content for foreign-id: its kind, its name, the basename prefixes of its own files and the files
    its registry's row names by path (game/...: a boss's room, intro and body's script; a role's script; a module's
    effect; a decree's file) - its own whatever their names."""

    def __init__(self, kind, name, prefixes, paths=()):
        self.kind, self.name, self.prefixes, self.paths = kind, name, tuple(prefixes), frozenset(paths)

    def owns(self, path):
        base = path.rsplit("/", 1)[-1]
        return path in self.paths or any(base.startswith(p) for p in self.prefixes)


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


RES_GD = re.compile(r'"res://([^"]+\.gd)"')
RES_TSCN = re.compile(r'"(res://[^"]+\.tscn)"')
# What stands before a script's path the graph already reads: preload( / load( (not x.load() and `extends`.
PATH_READ = re.compile(r"(?:(?<![\w.])(?:pre)?load\(|^\s*extends)\s*$")


def string_paths(code):
    """The scripts a line of code (its strings kept) names by a path in a string - "res://x.gd", a pattern of paths
    ("res://decrees/%s.gd") too - but the argument of preload() / load() and `extends "…"`: those the graph reads."""
    return [m.group(1) for m in RES_GD.finditer(code) if not PATH_READ.search(code[:m.start()])]


def catalog_view(tree, layers, scenes=None):
    """The catalogs' rows as edges (PATH_CATALOGS: their scripts by path and, with `scenes` {res:// path: text}, their
    scenes' root scripts): (the paths, the files in cycles of three and more with them, the edges up the layers with
    them). The honest size of the knot the catalogs hide: the rules count the graph without them."""
    known = set(tree.game)
    refs = {n: set(tree.refs[n]) for n in tree.game}
    paths, up = 0, 0
    for n in PATH_CATALOGS:
        if n not in known:
            continue
        targets = {"game/" + p for line in tree.code[n] for p in string_paths(line)}
        targets |= {scene_script(scenes[s]) for line in tree.code[n] for s in RES_TSCN.findall(line)
                    if s in (scenes or {})}
        targets = (targets & known) - {n}
        paths += len(targets)
        own = layer_of(n[len("game/"):], layers)
        up += sum(1 for t in targets if layers and layer_of(t[len("game/"):], layers) > own)
        refs[n] |= targets
    files = [f for part in strong_parts(tree.game, refs) if len(part) >= 3 for f in part]
    return paths, len(files), up


def scene_script(text):
    """The game path of a scene's root script (its first node without a parent: `script = ExtResource(id)`), or ""."""
    ids = dict((m.group(2), m.group(1)) for m in re.finditer(
        r'^\[ext_resource[^\]]*\bpath="res://([^"]+\.gd)"[^\]]*\bid="([^"]+)"', text, re.M))
    root = re.search(r'^\[node (?![^\]]*\bparent=)[^\]]*\]\n((?:(?!\[).*\n?)*)', text, re.M)
    script = re.search(r'^script = ExtResource\("([^"]+)"\)', root.group(1), re.M) if root else None
    return "game/" + ids[script.group(1)] if script and script.group(1) in ids else ""


def row_paths(row, scenes):
    """The game paths a registry's row names: its scripts (`"res://x.gd"`) and its scenes' root scripts."""
    out = {"game/" + p for p in RES_GD.findall(row)}
    out |= {scene_script(scenes[s]) for s in RES_TSCN.findall(row) if s in scenes} - {""}
    return out


def boss_rows(text):
    """TierDef.BOSSES' rows: {boss const: the row's text}."""
    body = text.split("const BOSSES", 1)[1].split("\n}\n", 1)[0] if "const BOSSES" in text else ""
    return dict(re.findall(r'^\t(\w+): \{\n(.*?)^\t\},?$', body, re.M | re.S))


def content_catalog(texts, classes, sublayers, layers, scenes=None):
    """The content foreign-id counts: the roles of Roles.TABLE, the bosses (TierDef's boss ids, the classes of the
    actors' sublayer «bosses»), the drum modules of ModuleDb, the decrees (the scripts of run/decrees/ from Decree).
    `scenes`: the texts of the scenes the registries name, by res:// path (a row's scene owns its root script for its
    content)."""
    out = Catalog()
    scenes = scenes or {}
    roles = texts.get(ROLES_FILE, "")
    consts = dict(re.findall(r'^const (\w+) := &"(\w+)"', roles, re.M))
    for const, stem, row in re.findall(r'^\t(\w+): (?=\["res://enemies/(\w+)\.tscn")(.*)$', roles, re.M):
        rid = consts.get(const)
        if rid is None:
            continue
        cls = [c for c, p in classes.items() if p == "game/enemies/%s.gd" % stem]
        out.add(Content("role", rid, (stem, stem.split("_")[0] + "_"), row_paths(row, scenes)), [rid],
                ["Roles." + const], cls)
    tierdef = texts.get(TIERDEF_FILE, "")
    head = tierdef.split("const TABLE", 1)[0]
    rows = boss_rows(tierdef)
    row_of_script = {}
    for const, bid in re.findall(r'^const (\w+) := &"(\w+)"', head, re.M):
        paths = row_paths(rows.get(const, ""), scenes)
        for body in filter(None, (scene_script(scenes.get(s, "")) for s in RES_TSCN.findall(rows.get(const, "")))):
            row_of_script[body] = paths  # the boss's class whose script is the body's: the row's files are its own
        out.add(Content("boss", bid, (bid,), paths), [bid], ["TierDef." + const])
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
            out.add(Content("boss", cls, module_prefixes(sublayers, stem), row_of_script.get(path, ())), [stem], (),
                    [cls])
    module_rows = [row.split("\n\t}", 1)[0] for row in re.split(r'(?="id": &")', texts.get(MODULES_FILE, ""))[1:]]
    effects = defaultdict(set)
    for row in module_rows:
        mid = re.match(r'"id": &"(\w+)"', row).group(1)
        effect = re.search(r'"effect": "res://([^"]+\.gd)"', row)
        if effect:
            effects[mid].add("game/" + effect.group(1))
    for mid in sorted(set(re.findall(r'"id": &"(\w+)"', texts.get(MODULES_FILE, "")))):
        out.add(Content("module", mid, (mid,), effects[mid]), [mid])
    for path in sorted(texts):
        m = DECREE_SCRIPT.match(path)
        if m and re.search(r"^extends Decree\b", texts[path], re.M):
            out.add(Content("decree", m.group(1), (m.group(1),), [path]), [m.group(1)], ["Decree." + m.group(1).upper()])
    return out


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


def test_only_api(tree, scene_methods=()):
    """[path::name] of the game's public functions no game code names (its scripts, and `scene_methods`: the methods
    its scenes connect) but a test does."""
    game_words = defaultdict(int)
    for n in tree.game:
        for word in WORD.findall("\n".join(tree.code[n])):
            game_words[word] += 1
    for word in scene_methods:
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


INIT = re.compile(r"^func _init\(")


def init_line(code):
    """The 1-based line of `func _init(` in a script's code lines, else 0."""
    return next((i for i, line in enumerate(code, 1) if INIT.match(line)), 0)


def init_supers(tree):
    """{heir: [line]} - an own `_init` with no `super(` while an ancestor has `_init`: Godot 4.7 calls the parent's
    `_init` only through `super()`, so the heir silently loses what the parent sets there (task 112: the loaders'
    heavy blow and the host antenna's traits were lost so)."""
    out = {}
    for n in tree.extends:
        at = init_line(tree.code[n])
        if not at:
            continue
        base, seen, parent_init = tree.extends[n][0], set(), False
        while base and base not in seen:
            seen.add(base)
            if init_line(tree.code.get(base, [])):
                parent_init = True
                break
            base = tree.extends.get(base, (None, False))[0]
        if not parent_init:
            continue
        body = []
        for line in tree.code[n][at:]:
            if line and not line[0].isspace():
                break
            body.append(line)
        if not any("super(" in line for line in body):
            out[n] = [at]
    return out


def tree_rules(tree, sublayers, scene_methods=(), fast=False):
    """The ratchets {(rule, target): [lines or targets]} the whole tree decides (fast: the parts, the chains and the
    API only tests name - per file, the functions' names)."""
    out = {}
    pairs = part_pairs(tree)
    for n, where in part_hosts(tree, pairs).items():
        out[("part-host", n)] = where
    for n, where in extends_chains(tree).items():
        out[("extends-chain", n)] = where
    for n, where in init_supers(tree).items():
        out[("init-super", n)] = where
    for where in test_only_api(tree, scene_methods):
        out.setdefault(("test-only-api", where.split("::")[0]), []).append(where.split("::")[1])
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
    return out
