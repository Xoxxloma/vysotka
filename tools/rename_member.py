"""Renames a member of RunDirector or of one of its parts - a field or a function - where the game and its tests reach
it (task 111 stage 4, plan §6: "the mechanics is the tool's"). Dry run first: it prints every change and every place
it would not touch; --apply writes them.

    python tools/rename_member.py OLD=NEW [OLD=NEW ...] [--apply] [--root <project>] [--file <owner .gd>]
        [--host <name>,<name>] [--recv <a.b>,<a.b>] [--part OLD=<template>] [--drop-decl] [--no-tests]

OLD is the owner's member (`_arena`, `_start_tier_room`). NEW is a plain name (`start_room`) or a path (`ctx.arena`,
`ctx.rooms.enter_tier`: the member moved to the run's context, RunContext, or to a part). The owner is --file
(game/run/run_director.gd by default; a part: game/run/director/rooms.gd).

Where it changes, by file:
  the owner                 the bare OLD, `self.OLD` -> NEW. A plain NEW also renames the declaration (`var OLD`,
                            `func OLD(`) and the strings `&"OLD"`/`"OLD"` (a connect or a Callable by name); a path
                            NEW leaves the declaration (--drop-decl deletes it: a var's line, a func with its doc
                            comment and body) and the strings, both listed.
  every other .gd of game/  `HOST.OLD` -> `HOST.NEW`, `HOST.get(&"OLD")` -> `HOST.NEW`. HOST: for the director its
                            names `d`, `director`, `_director`, `run_director`, `_run_director` (not where the file
                            types that name as another class) and the file's own variables typed RunDirector; the --host names; the --recv receivers (`ctx.rooms`: a
                            part's, anywhere in a line - `director.ctx.rooms` too). A plain NEW renames `&"OLD"` in a
                            call on HOST (`.call(&"OLD"`, `.call_deferred`, `.set`, `.has_method`, `.connect`,
                            `Callable(HOST, &"OLD"`); a path NEW makes `HOST.call(&"OLD", a)` `HOST.NEW(a)` and a
                            statement `HOST.set(&"OLD", v)` `HOST.NEW = v`.
  a director's part         (the director the owner) a file that declares `var ctx`: `d.OLD` -> the --part template;
                            by default NEW itself when it starts with `ctx.` (`d._arena` -> `ctx.arena`), else `d.NEW`.
Not touched, listed as REVIEW: a string `&"OLD"`/`"OLD"` not on a HOST (another object may have its own OLD:
`Enemy._arena`), a call by name with a path NEW that is not a plain `.call`, the name on another receiver in the owner.
A plain NEW the owner already declares stops the run (a collision). Line endings and the rest of each file kept.
Exit 1 when a REVIEW or a collision is left; 0 otherwise.
"""
import argparse
import os
import re
import sys

DIRECTOR = "game/run/run_director.gd"
HOSTS = ["d", "director", "_director", "run_director", "_run_director"]
TYPED = re.compile(r"\b([A-Za-z_]\w*)\s*:\s*RunDirector\b|\b([A-Za-z_]\w*)\s*:?=\s*[^#\n]*\bas RunDirector\b")
OTHER_TYPED = re.compile(r"\b(?:var|const)\s+([A-Za-z_]\w*)\s*(?::\s*([A-Za-z_]\w*)|:=\s*([A-Za-z_]\w*)\.new\b)")
GENERIC = {"Node", "Object", "Variant"}
PART = re.compile(r"^\s*var\s+ctx\b", re.M)
DECL = r"^\s*(?:static\s+)?(?:var|func|const|signal)\s+"


def body_end(line):
    """The line without its end (\\n or \\r\\n) and the end."""
    if line.endswith("\r\n"):
        return line[:-2], "\r\n"
    if line.endswith("\n"):
        return line[:-1], "\n"
    return line, ""


def is_path(name):
    return "." in name


def quoted(m, new):
    return m.group(1) + m.group(2) + '"' + new + '"'


class Rename:
    def __init__(self, old, new, part):
        self.old, self.new = old, new
        self.part = part or (new if new.startswith("ctx.") else "d." + new)
        q = re.escape(old)
        self.bare = re.compile(r"(?<![\w.$%&\"'])" + q + r"\b")
        self.foreign = re.compile(r"(?<!\bself)(?<=\w)\." + q + r"\b")
        self.self_ = re.compile(r"\bself\." + q + r"\b")
        self.string = re.compile(r"&?\"" + q + r"\"")
        self.decl = re.compile(DECL + q + r"\b")
        self.func = re.compile(r"^\s*(?:static\s+)?func\s+" + q + r"\b")

    def hosted(self, names, recvs):
        alts = [r"(?<![\w.])" + re.escape(x) for x in sorted(names, key=len, reverse=True)]
        alts += [r"(?<!\w)" + re.escape(x) for x in sorted(recvs, key=len, reverse=True)]
        h = "(?:" + "|".join(alts) + ")"
        q = re.escape(self.old)
        return {
            "get": re.compile(r"(" + h + r")\.get\(\s*&?\"" + q + r"\"\s*\)"),
            "dot": re.compile(r"(" + h + r")\." + q + r"\b"),
            "call": re.compile(r"(" + h + r"\.(?:call|call_deferred|set|has_method|connect)\(\s*)(&?)\"" + q + r"\""),
            "callable": re.compile(r"(Callable\(\s*" + h + r"\s*,\s*)(&?)\"" + q + r"\""),
            "set": re.compile(r"^(\s*)(" + h + r")\.set\(\s*&?\"" + q + r"\"\s*,\s*(.+)\)\s*$"),
            "plain_call": re.compile(r"(" + h + r")\.call\(\s*&?\"" + q + r"\"\s*(,\s*|\))"),
        }


def edit_owner(line, r, notes):
    body, end = body_end(line)
    new = r.self_.sub("self." + r.new, body)
    if r.decl.match(new) and is_path(r.new):
        notes.append("declaration stays (path NEW; --drop-decl deletes it)")
        return line
    if r.string.search(new):
        if is_path(r.new):
            notes.append("a string of the name (path NEW)")
        else:
            new = r.string.sub(lambda m: ("&" if m.group(0).startswith("&") else "") + '"' + r.new + '"', new)
    if r.foreign.search(new):
        notes.append("the name on another receiver (not renamed)")
    new = r.bare.sub(r.new, new)
    return new + end


def edit_other(line, r, pats, part_file, notes):
    body, end = body_end(line)

    def moved(m):
        return r.part if part_file and m.group(1) == "d" else m.group(1) + "." + r.new

    new = pats["get"].sub(moved, body)
    if is_path(r.new):
        new = pats["set"].sub(lambda m: m.group(1) + m.group(2) + "." + r.new + " = " + m.group(3), new)
        new = pats["plain_call"].sub(lambda m: m.group(1) + "." + r.new + ("(" if m.group(2).strip() == "," else "()"),
                                     new)
        if pats["call"].search(new) or pats["callable"].search(new):
            notes.append("a call by name on the director (path NEW: by hand)")
    else:
        new = pats["call"].sub(lambda m: quoted(m, r.new), new)
        new = pats["callable"].sub(lambda m: quoted(m, r.new), new)
    new = pats["dot"].sub(moved, new)
    if r.string.search(new) and not notes:
        notes.append("a string of the name not on the director")
    return new + end


def drop_spans(lines, r):
    """Line numbers (0-based) of a declaration of OLD to delete: a var's line; a func with its `##` doc, its body
    and the blank lines before it (the next declaration keeps its own)."""
    gone = set()
    for i, line in enumerate(lines):
        if not r.decl.match(line):
            continue
        start = i
        while start > 0 and lines[start - 1].startswith("##"):
            start -= 1
        end = i
        if r.func.match(line):
            k = i + 1
            while k < len(lines) and (lines[k][:1] in ("\t", " ") or not lines[k].strip()):
                if lines[k].strip():
                    end = k
                k += 1
            while start > 0 and not lines[start - 1].strip():
                start -= 1
        gone |= set(range(start, end + 1))
    return gone


def gd_files(root):
    for base, dirs, files in os.walk(os.path.join(root, "game")):
        dirs[:] = [x for x in dirs if not x.startswith(".")]
        for f in files:
            if f.endswith(".gd"):
                yield os.path.join(base, f)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("pairs", nargs="+", help="OLD=NEW")
    ap.add_argument("--apply", action="store_true")
    ap.add_argument("--root", default=os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    ap.add_argument("--file", default=DIRECTOR, help="the owner, from the root")
    ap.add_argument("--host", default="", help="more names of the owner, comma")
    ap.add_argument("--recv", default="", help="receivers of the owner with a dot (ctx.rooms), comma")
    ap.add_argument("--part", action="append", default=[], help="OLD=template for the director's parts (default d.NEW)")
    ap.add_argument("--drop-decl", action="store_true")
    ap.add_argument("--no-tests", action="store_true", help="leave game/tests/ as it is (an old name kept as a shim)")
    a = ap.parse_args()
    parts = dict(p.split("=", 1) for p in a.part)
    renames = []
    for pair in a.pairs:
        if "=" not in pair:
            sys.exit("not OLD=NEW: " + pair)
        old, new = pair.split("=", 1)
        renames.append(Rename(old, new, parts.get(old)))
    is_director_owner = a.file.replace("\\", "/") == DIRECTOR
    extra = [x for x in a.host.split(",") if x]
    recvs = [x for x in a.recv.split(",") if x]
    owner = os.path.join(a.root, a.file)
    otext = open(owner, encoding="utf-8", newline="").read()
    bad = 0
    for r in renames:
        def declares(name):
            return re.search(DECL + re.escape(name) + r"\b", otext, re.M)
        if not is_path(r.new) and declares(r.new):
            print("COLLISION %s: %s already declares %s%s"
                  % (r.old, a.file, r.new, "" if declares(r.old) else " (renamed before?)"))
            bad += 1
    if bad:
        return 1
    changed = reviews = files_changed = 0
    for path in sorted(gd_files(a.root)):
        text = open(path, encoding="utf-8", newline="").read()
        if not any(r.old in text for r in renames):
            continue
        rel = os.path.relpath(path, a.root).replace("\\", "/")
        if a.no_tests and rel.startswith("game/tests/"):
            continue
        is_owner = os.path.normcase(path) == os.path.normcase(owner)
        part_file = is_director_owner and bool(PART.search(text)) and not is_owner
        names = set(extra)
        if is_director_owner:
            names |= set(HOSTS)
            for m in TYPED.finditer(text):
                names.add(m.group(1) or m.group(2))
            # A default name the file types as something else (`var _director: WaveDirector`) is not the director.
            kinds = {}
            for m in OTHER_TYPED.finditer(text):
                if m.group(1) in HOSTS:
                    kind = m.group(2) or m.group(3)
                    kinds.setdefault(m.group(1), set()).add("RunDirector" if kind in GENERIC else kind)
            for name, of in kinds.items():
                if "RunDirector" not in of:
                    names.discard(name)
                elif len(of) > 1:
                    print("REVIEW %s: `%s` typed %s - each change of it by hand" % (rel, name, ", ".join(sorted(of))))
                    reviews += 1
        lines = text.splitlines(keepends=True)
        gone = set()
        if is_owner and a.drop_decl:
            for r in renames:
                if is_path(r.new):
                    gone |= drop_spans(lines, r)
        out = []
        dirty = False
        for i, line in enumerate(lines):
            no = i + 1
            if i in gone:
                print("%s:%d: - %s" % (rel, no, body_end(line)[0].strip()))
                changed += 1
                dirty = True
                continue
            new = line
            notes = []
            for r in renames:
                if r.old not in new:
                    continue
                if is_owner:
                    new = edit_owner(new, r, notes)
                else:
                    new = edit_other(new, r, r.hosted(names, recvs), part_file, notes)
            if new != line:
                print("%s:%d: %s\n%s   -> %s" % (rel, no, body_end(line)[0].strip(), " " * len(rel),
                                                 body_end(new)[0].strip()))
                changed += 1
                dirty = True
            for n in notes:
                print("REVIEW %s:%d: %s: %s" % (rel, no, n, body_end(new)[0].strip()))
                reviews += 1
            out.append(new)
        if dirty:
            files_changed += 1
            if a.apply:
                with open(path, "w", encoding="utf-8", newline="") as f:
                    f.write("".join(out))
    print("%s %d lines in %d files; REVIEW %d" % ("CHANGED" if a.apply else "WOULD CHANGE", changed, files_changed, reviews))
    return 1 if reviews else 0


if __name__ == "__main__":
    sys.exit(main())
