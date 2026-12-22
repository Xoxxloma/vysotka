"""Renames a member of RunDirector - a field or a function - where the game and its tests reach it (task 111 stage 4,
plan §6: "the mechanics is the tool's"). Dry run first: it prints every change and every place it would not touch;
--apply writes them.

    python tools/rename_member.py OLD=NEW [OLD=NEW ...] [--apply] [--root <project>] [--host <name>,<name>]
        [--part <template>] [--drop-decl]

OLD is the director's member (`_arena`, `_start_tier_room`). NEW is a plain name (`start_room`) or a path (`ctx.arena`:
the member moved to the run's context, RunContext).

Where it changes, by file:
  game/run/run_director.gd  the bare OLD, `self.OLD` -> NEW. A plain NEW also renames the declaration (`var OLD`,
                            `func OLD(`) and the strings `&"OLD"`/`"OLD"` (a connect or a Callable by name); a path
                            NEW leaves the declaration (--drop-decl deletes its line) and the strings, both listed.
  every other .gd of game/  `HOST.OLD` -> `HOST.NEW`, and `HOST.get(&"OLD")` -> `HOST.NEW`; HOST is a name of the
                            director: `d`, `director`, `_director`, `run_director`, `_run_director`, the --host names
                            and the file's own variables typed RunDirector. A plain NEW also renames `&"OLD"` in a call
                            on HOST (`HOST.call(&"OLD"`, `.set(&"OLD"`, `.has_method(&"OLD"`, `Callable(HOST, &"OLD"`)
                            and `get(&"OLD")` written on HOST (`HOST.get(&"OLD")`).
  a part                    a file that declares `var ctx` - a director's part with the context: `d.OLD` -> the
                            --part template (`ctx.arena`; default: `d.NEW`).
Not touched, listed as REVIEW: a string `&"OLD"`/`"OLD"` not on a HOST (another object may have its own OLD:
`Enemy._arena`), `HOST.set(&"OLD", v)` with a path NEW, a word OLD on another receiver in run_director.gd.
A plain NEW the director already declares stops the run (a collision). Line endings and the rest of each file kept.
Exit 1 when a REVIEW or a collision is left; 0 otherwise.
"""
import argparse
import os
import re
import sys

DIRECTOR = os.path.join("game", "run", "run_director.gd")
HOSTS = ["d", "director", "_director", "run_director", "_run_director"]
TYPED = re.compile(r"\b([A-Za-z_]\w*)\s*:\s*RunDirector\b|\b([A-Za-z_]\w*)\s*:?=\s*[^#\n]*\bas RunDirector\b")
PART = re.compile(r"^\s*var\s+ctx\b", re.M)


def lines_of(text):
    return text.splitlines(keepends=True)


def body_end(line):
    """The line without its end (\\n or \\r\\n) and the end."""
    if line.endswith("\r\n"):
        return line[:-2], "\r\n"
    if line.endswith("\n"):
        return line[:-1], "\n"
    return line, ""


def is_path(name):
    return "." in name


class Rename:
    def __init__(self, old, new, part):
        self.old, self.new = old, new
        self.part = part or ("d." + new)
        q = re.escape(old)
        self.bare = re.compile(r"(?<![\w.$%&\"'])" + q + r"\b")
        self.foreign = re.compile(r"(?<!\bself)(?<=\w)\." + q + r"\b")
        self.self_ = re.compile(r"\bself\." + q + r"\b")
        self.string = re.compile(r"&?\"" + q + r"\"")
        self.decl = re.compile(r"^\s*(?:static\s+)?(?:var|func|const|signal)\s+" + q + r"\b")

    def hosted(self, hosts):
        h = "(?:" + "|".join(re.escape(x) for x in sorted(hosts, key=len, reverse=True)) + ")"
        q = re.escape(self.old)
        return (
            re.compile(r"(?<![\w.])(" + h + r")\.get\(\s*&?\"" + q + r"\"\s*\)"),
            re.compile(r"(?<![\w.])(" + h + r")\." + q + r"\b"),
            re.compile(r"((?<![\w.])" + h + r"\.(?:call|call_deferred|set|has_method|connect)\(\s*)(&?)\"" + q + r"\""),
            re.compile(r"(Callable\(\s*" + h + r"\s*,\s*)(&?)\"" + q + r"\""),
            re.compile(r"^(\s*)(" + h + r")\.set\(\s*&?\"" + q + r"\"\s*,\s*(.+)\)\s*$"),
        )


def host_names(text, extra):
    names = set(HOSTS) | set(extra)
    for m in TYPED.finditer(text):
        names.add(m.group(1) or m.group(2))
    return names


def edit_director(line, r, out_review):
    body, end = body_end(line)
    new = r.self_.sub("self." + r.new, body)
    if r.decl.match(new):
        if is_path(r.new):
            out_review.append("declaration stays (path NEW; --drop-decl deletes it)")
            return line, False
    if r.string.search(new):
        if is_path(r.new):
            out_review.append("a string of the name (path NEW)")
        else:
            new = r.string.sub(lambda m: ("&" if m.group(0).startswith("&") else "") + '"' + r.new + '"', new)
    if r.foreign.search(new):
        out_review.append("the name on another receiver (not renamed)")
    new = r.bare.sub(r.new, new)
    return new + end, new != body


def edit_other(line, r, pats, part_file):
    body, end = body_end(line)
    get_, dot, call, callable_, set_ = pats
    review = []

    def moved(m):
        return r.part if part_file and m.group(1) == "d" else m.group(1) + "." + r.new

    new = get_.sub(moved, body)
    if is_path(r.new):
        new = set_.sub(lambda m: m.group(1) + m.group(2) + "." + r.new + " = " + m.group(3), new)
    if not is_path(r.new):
        new = call.sub(lambda m: m.group(1) + m.group(2) + '"' + r.new + '"', new)
        new = callable_.sub(lambda m: m.group(1) + m.group(2) + '"' + r.new + '"', new)
    elif call.search(new) or callable_.search(new):
        review.append("a call by name on the director (path NEW: by hand)")
    new = dot.sub(moved, new)
    if r.string.search(new) and not review:
        review.append("a string of the name not on the director")
    return new + end, new != body, review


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
    ap.add_argument("--host", default="", help="more names of the director, comma")
    ap.add_argument("--part", action="append", default=[], help="OLD=template for parts (default d.NEW)")
    ap.add_argument("--drop-decl", action="store_true")
    a = ap.parse_args()
    parts = dict(p.split("=", 1) for p in a.part)
    renames = []
    for pair in a.pairs:
        if "=" not in pair:
            sys.exit("not OLD=NEW: " + pair)
        old, new = pair.split("=", 1)
        renames.append(Rename(old, new, parts.get(old)))
    extra = [x for x in a.host.split(",") if x]
    director = os.path.join(a.root, DIRECTOR)
    dtext = open(director, encoding="utf-8", newline="").read()
    bad = 0
    for r in renames:
        declares = lambda name: re.search(r"^\s*(?:static\s+)?(?:var|func|const|signal)\s+" + re.escape(name) + r"\b",
                                          dtext, re.M)
        if not is_path(r.new) and declares(r.new):
            print("COLLISION %s: run_director.gd already declares %s%s"
                  % (r.old, r.new, "" if declares(r.old) else " (renamed before?)"))
            bad += 1
    if bad:
        return 1
    changed = reviews = files_changed = 0
    for path in sorted(gd_files(a.root)):
        text = open(path, encoding="utf-8", newline="").read()
        if not any(r.old in text for r in renames):
            continue
        rel = os.path.relpath(path, a.root).replace("\\", "/")
        is_director = os.path.normcase(path) == os.path.normcase(director)
        part_file = bool(PART.search(text)) and not is_director
        hosts = host_names(text, extra)
        out = []
        dirty = False
        for no, line in enumerate(lines_of(text), 1):
            new = line
            notes = []
            drop = False
            for r in renames:
                if r.old not in new:
                    continue
                if is_director:
                    if a.drop_decl and is_path(r.new) and r.decl.match(new):
                        drop = True
                        continue
                    new, _, = edit_director(new, r, notes)
                else:
                    new, _, rev = edit_other(new, r, r.hosted(hosts), part_file)
                    notes += rev
            if drop:
                print("%s:%d: - %s" % (rel, no, body_end(line)[0].strip()))
                changed += 1
                dirty = True
                continue
            if new != line:
                print("%s:%d: %s\n%s   -> %s" % (rel, no, body_end(line)[0].strip(), " " * len(rel), body_end(new)[0].strip()))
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
