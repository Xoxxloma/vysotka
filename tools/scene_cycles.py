"""Load cycles that a preload of a scene or a resource closes - QA's find of 11 Dec:
RunDirector's const preloaded the enemies' scenes while each enemy's scene led back to
it (creep.tscn -> enemy.gd -> strike.gd -> drum_controller.gd -> tier_plan.gd ->
run_director.gd). When such a scene was the first thing a process loaded, the nested
preload got an empty placeholder (path "", 0 nodes) for the whole process and the
creeps silently never came. Asleep in the game (boot.gd loads the director first),
it broke tests by their order. Cycles of scripts alone are fine in Godot 4; a
preload("x.tscn" / ".scn" / ".tres" / ".res") on a cycle is not. The fix: the path
and a load() at run time.

The graph, on the game/ folder of a project (the shared one or a check's copy):
  a .gd -> its preload("res://...") paths, its extends "res://..." and the scripts of
           the class_names its code uses (comments and other strings out);
  a .tscn / .tres -> its ext_resource paths.
A preload of a scene or a resource in a script is a cycle when that resource leads
back to the script.
    python tools/scene_cycles.py [--root <project folder>]
Exit 0 with «SCENE CYCLES 0», else 1 with a «CYCLE <script> preloads <a> -> ... ->
<script>» line each. Guarded by game/tests/test_scene_cycles47.gd.
"""
import os
import re
import sys
from collections import deque

LOADED = (".tscn", ".scn", ".tres", ".res")
FOLLOWED = (".gd",) + LOADED
CLASS_NAME = re.compile(r"^class_name\s+(\w+)", re.M)
PRELOAD = re.compile(r"""\bpreload\(\s*["'](res://[^"']+)["']\s*\)""")
EXTENDS = re.compile(r"""^extends\s+["'](res://[^"']+)["']""", re.M)
EXT_RESOURCE = re.compile(r'\[ext_resource[^\]]*\bpath="(res://[^"]+)"')
WORD = re.compile(r"\b[A-Z]\w*\b")


def read(path):
    with open(path, encoding="utf-8", errors="replace") as f:
        return f.read()


def code_of(text):
    """The script without its comments and its strings, res:// strings kept."""
    out = []
    i, n = 0, len(text)
    while i < n:
        c = text[i]
        if c == "#":
            while i < n and text[i] != "\n":
                i += 1
            continue
        if c in "\"'":
            quote = c * 3 if text.startswith(c * 3, i) else c
            end = i + len(quote)
            while end < n and not text.startswith(quote, end):
                end += 2 if text[end] == "\\" else 1
            literal = text[i:end + len(quote)]
            out.append(literal if "res://" in literal and "\n" not in literal else '""')
            i = end + len(quote)
            continue
        out.append(c)
        i += 1
    return "".join(out)


class Graph:
    def __init__(self, game):
        self.game = game
        self.classes = {}
        self.edges = {}
        self.preloads = {}
        self.scripts = []
        for folder, dirs, files in os.walk(game):
            dirs[:] = [d for d in dirs if not d.startswith(".")]
            for name in files:
                if name.endswith(".gd"):
                    res = self.res_of(os.path.join(folder, name))
                    self.scripts.append(res)
                    for m in CLASS_NAME.finditer(read(os.path.join(folder, name))):
                        self.classes[m.group(1)] = res
        self.scripts.sort()

    def res_of(self, path):
        return "res://" + os.path.relpath(path, self.game).replace(os.sep, "/")

    def deps(self, res):
        if res in self.edges:
            return self.edges[res]
        self.edges[res] = set()
        path = os.path.join(self.game, res[len("res://"):])
        if not os.path.isfile(path):
            return self.edges[res]
        text = read(path)
        out = set()
        if res.endswith(".gd"):
            code = code_of(text)
            loaded = set(PRELOAD.findall(code))
            self.preloads[res] = sorted(p for p in loaded if p.endswith(LOADED))
            out |= loaded | set(EXTENDS.findall(code))
            out |= {self.classes[w] for w in set(WORD.findall(code)) if w in self.classes}
        elif res.endswith((".tscn", ".tres")):
            out |= set(EXT_RESOURCE.findall(text))
        out.discard(res)
        self.edges[res] = {d for d in out if d.endswith(FOLLOWED)}
        return self.edges[res]

    def way(self, start, goal):
        """The shortest way start -> ... -> goal, or []."""
        before = {start: None}
        queue = deque([start])
        while queue:
            node = queue.popleft()
            if node == goal:
                out = [node]
                while before[out[-1]] is not None:
                    out.append(before[out[-1]])
                return out[::-1]
            for d in sorted(self.deps(node)):
                if d not in before:
                    before[d] = node
                    queue.append(d)
        return []


def cycles(game):
    graph = Graph(game)
    for script in graph.scripts:
        graph.deps(script)
    found = []
    for script in graph.scripts:
        for res in graph.preloads.get(script, []):
            way = graph.way(res, script)
            if way:
                found.append((script, way))
    return found


def main(argv):
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    if "--root" in argv:
        root = argv[argv.index("--root") + 1]
    found = cycles(os.path.join(root, "game"))
    short = lambda res: res[len("res://"):]
    for script, way in found:
        print("CYCLE %s preloads %s" % (short(script), " -> ".join(short(r) for r in way)))
    print("SCENE CYCLES %d" % len(found))
    return 1 if found else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
