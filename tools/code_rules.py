"""The project's code rules by machine - the tech pass's T8 (docs/tasks/32_tech_pass.md), the rules of
docs/engineering.md §2-5; a step of tools/check.ps1 (2b-code-rules, after the references).

On the game/ folder of a project (the shared one or a check's copy):
  file             a .gd file longer than FILE_MAX 1000 lines (§2);
  func             a function longer than FUNC_MAX 80 lines - its `func` line to its last line (§2);
  knob             a knob declared (`&"a/b": value`, a dictionary key in the game's code - not tests) that the
                   game's code never reads: not its literal elsewhere, not a const alias's name, not a name the
                   code builds by string that fits it ("a/%s", "%s/b", "a/" + x, x + "/b") (§3.4);
  test-reads-code  a test (game/tests/**) reading the code's text - awaits (a key's literal), awaits_text,
                   awaits_in, code_holds, _game_sources, source_code, get_source_code, FileAccess on a .gd
                   (§4.1); qa_base.gd, where
                   those helpers live, is their definition, not a test;
  class            a class_name not in tools/code_rules_classes.txt (§5.2).
tools/code_rules_exceptions.txt - the old violations, one a line: «rule | target | owner | until | note»; the
target a path (file, test-reads-code), path::function (path::Class.function in an inner class) or a knob's
key; «max N» in the note - the size it had (lines, or uses for test-reads-code). Listed: a WARN - an ERROR
once it grew past its max (the list only shrinks). Not listed: an ERROR. Listed and no longer found: a NOTE
(take its line out).
    python tools/code_rules.py [--root <project folder>] [--seed]
--seed writes both lists from what is there now (the owners by git log, to confirm) - for the lead, once.
Exit 1 with any ERROR; the last line «CODE RULES <errors> errors, <warnings> warnings, <notes> notes».
"""
import os
import re
import subprocess
import sys
from collections import defaultdict

FILE_MAX = 1000
FUNC_MAX = 80
EXCEPTIONS = "tools/code_rules_exceptions.txt"
CLASSES = "tools/code_rules_classes.txt"
HELPERS = {"game/tests/qa/qa_base.gd"}

FUNC = re.compile(r"^(\s*)(?:static\s+)?func\s+([A-Za-z_][A-Za-z0-9_]*)\s*\(")
INNER = re.compile(r"^(\s*)class\s+([A-Za-z_][A-Za-z0-9_]*)\b")
CLASS_NAME = re.compile(r"^class_name\s+([A-Za-z_][A-Za-z0-9_]*)", re.M)
KEY = re.compile(r'&"([a-z0-9_]+(?:/[a-z0-9_]+)+)"')
DECL = re.compile(r'&"([a-z0-9_]+(?:/[a-z0-9_]+)+)"\s*:(?!=)')
ALIAS = re.compile(r'^\s*(?:static\s+)?const\s+([A-Za-z_][A-Za-z0-9_]*)\s*(?::\s*\w+\s*)?:?=\s*&"([a-z0-9_]+(?:/[a-z0-9_]+)+)"')
STRING = re.compile(r'&?"([^"\n]*)"')
PREFIX_PLUS = re.compile(r'"([a-z0-9_]+(?:/[a-z0-9_]+)*[/_])"\s*\+')
SUFFIX_PLUS = re.compile(r'\+\s*&?"([/_][a-z0-9_]+(?:/[a-z0-9_]+)*)"')
READS_CODE = re.compile(r"\b(awaits|awaits_text|awaits_in|code_holds)\s*\(|\b_game_sources\b|\.source_code\b(?!\s*=[^=])|\bget_source_code\s*\(|FileAccess\.(?:get_file_as_string|open)\s*\([^)\n]*\.gd\b")
ROLES = re.compile(r"\b(game-developer-3|game-developer2|game-developer|critic|scriptwriter|QA|the lead)\b")


def read(path):
    with open(path, encoding="utf-8", errors="replace") as handle:
        return handle.read()


def gd_files(root):
    out = []
    for folder, dirs, names in os.walk(os.path.join(root, "game")):
        dirs[:] = [d for d in dirs if d not in (".godot", ".import")]
        for name in names:
            if name.endswith(".gd"):
                out.append(os.path.relpath(os.path.join(folder, name), root).replace("\\", "/"))
    return sorted(out)


def code_lines(text):
    """Each line with its comment cut off (a `#` outside a string) and a flag: inside a triple-quoted string."""
    out = []
    in_triple = False
    for line in text.split("\n"):
        if in_triple:
            out.append(("", True))
            if '"""' in line:
                in_triple = False
            continue
        cut = []
        quote = None
        i = 0
        while i < len(line):
            ch = line[i]
            if quote is None and line.startswith('"""', i):
                rest = line[i + 3:]
                if '"""' in rest:
                    end = i + 3 + rest.index('"""') + 3
                    cut.append(line[i:end])
                    i = end
                    continue
                cut.append(line[i:])
                in_triple = True
                break
            if quote is None and ch == "#":
                break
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
        out.append(("".join(cut), False))
    return out


def indent_of(line):
    return len(line) - len(line.lstrip("\t "))


def functions(text, lines=None):
    """[(qualified name, first line 1-based, length)] - a function runs to its last line of code deeper than its
    `func` line (blank lines and comments after it belong to what follows)."""
    lines = lines if lines is not None else code_lines(text)
    raw = text.split("\n")
    out = []
    classes = []  # (indent, name)
    open_funcs = []  # (indent, qualified, start index, last index)

    def close(upto_indent):
        while open_funcs and open_funcs[-1][0] >= upto_indent:
            ind, name, start, last = open_funcs.pop()
            out.append((name, start + 1, last - start + 1))

    for index, (code, in_string) in enumerate(lines):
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
        for code, in_string in lines:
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


def scan(root):
    """{(rule, target): (size, where)} of what breaks the rules now, and the class names found."""
    found = {}
    names = gd_files(root)
    texts = {n: read(os.path.join(root, n)) for n in names}
    lines = {n: code_lines(texts[n]) for n in names}
    code = [n for n in names if not n.startswith("game/tests/")]
    tests = [n for n in names if n.startswith("game/tests/")]
    for n in names:
        count = texts[n].count("\n") + (0 if texts[n].endswith("\n") else 1)
        if count > FILE_MAX:
            found[("file", n)] = (count, "%d lines" % count)
        for name, start, length in functions(texts[n], lines[n]):
            if length > FUNC_MAX:
                found[("func", "%s::%s" % (n, name))] = (length, "line %d, %d lines" % (start, length))
    # Knobs.
    declared = defaultdict(list)
    used = defaultdict(int)
    aliases = defaultdict(list)
    for n in code:
        for lineno, (line, in_string) in enumerate(lines[n], 1):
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
            for line, in_string in lines[n]:
                if in_string or ALIAS.match(line):
                    continue
                for const in word.findall(line):
                    for key in by_const[const]:
                        used[key] += 1
    patterns = built_patterns([lines[n] for n in code])
    for key, where in declared.items():
        if used[key] == 0 and not any(p.match(key) for p in patterns):
            found[("knob", key)] = (1, "declared %s, read nowhere in the game's code" % ", ".join(where[:2]))
    # Tests reading the code's text.
    for n in tests:
        if n in HELPERS:
            continue
        hits = [i for i, (line, s) in enumerate(lines[n], 1) if not s and READS_CODE.search(line)]
        if hits:
            found[("test-reads-code", n)] = (len(hits), "%d uses, first line %d" % (len(hits), hits[0]))
    classes = {}
    for n in names:
        for m in CLASS_NAME.finditer(texts[n]):
            classes[m.group(1)] = n
    return found, classes


def load_exceptions(path):
    out = {}
    if not os.path.exists(path):
        return out
    for raw in read(path).splitlines():
        line = raw.strip()
        if not line or line.startswith("#"):
            continue
        parts = [p.strip() for p in line.split("|")]
        if len(parts) < 4:
            continue
        m = re.search(r"\bmax\s+(\d+)", parts[4] if len(parts) > 4 else "")
        out[(parts[0], parts[1])] = {"owner": parts[2], "until": parts[3], "max": int(m.group(1)) if m else None}
    return out


def load_classes(path):
    if not os.path.exists(path):
        return set()
    return {l.strip() for l in read(path).splitlines() if l.strip() and not l.strip().startswith("#")}


def owner_by_git(root, target):
    """The role its history names most (commit messages; QA's folder is QA's), «?» when none - to confirm."""
    path = target.split("::")[0]
    if path.startswith("game/tests/qa/"):
        return "game-qa-setup"
    if not path.startswith("game/"):
        return "lead?"
    log = subprocess.run(["git", "-C", root, "log", "--format=%B", "--", path], capture_output=True, text=True,
                         encoding="utf-8", errors="replace").stdout
    # The developers' commits name QA, the critic and the lead as the finders of a fix: only the developers count.
    counts = defaultdict(int)
    for role in ROLES.findall(log):
        if role.startswith("game-developer"):
            counts[role] += 1
    if not counts:
        return "lead?"
    best = max(counts, key=lambda r: counts[r])
    return best + "?"


def knob_file(where):
    return where.split("declared ")[-1].split(":")[0]


def seed(root, found, classes):
    old = load_exceptions(os.path.join(root, EXCEPTIONS))
    lines = [
        "# docs/engineering.md §2-5: the old violations of tools/code_rules.py - «rule | target | owner | until | note».",
        "# Only the lead adds a line; a line goes when its violation is gone (a NOTE says so). «max N» - its size",
        "# when listed: it may not grow. Owners marked «?» are by git log, to confirm.",
        "",
    ]
    for (rule, target) in sorted(found):
        size, where = found[(rule, target)]
        if (rule, target) in old:
            item = old[(rule, target)]
            owner, until = item["owner"], item["until"]
        else:
            owner = owner_by_git(root, knob_file(where) if rule == "knob" else target)
            until = "next pass"
        note = "max %d; %s" % (size, where) if rule in ("file", "func", "test-reads-code") else where
        lines.append("%s | %s | %s | %s | %s" % (rule, target, owner, until, note))
    with open(os.path.join(root, EXCEPTIONS), "w", encoding="utf-8", newline="\n") as handle:
        handle.write("\n".join(lines) + "\n")
    head = ["# docs/engineering.md §5.2: every class_name of the game - a new one is added here in its own commit.", ""]
    with open(os.path.join(root, CLASSES), "w", encoding="utf-8", newline="\n") as handle:
        handle.write("\n".join(head + sorted(classes)) + "\n")
    print("seeded %d exceptions, %d classes" % (len(found), len(classes)))


def main(argv):
    root = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
    if "--root" in argv:
        root = os.path.abspath(argv[argv.index("--root") + 1])
    found, classes = scan(root)
    if "--seed" in argv:
        seed(root, found, classes)
        return 0
    listed = load_exceptions(os.path.join(root, EXCEPTIONS))
    known = load_classes(os.path.join(root, CLASSES))
    # Warnings first, the errors last (check.ps1 shows a failed step's last 25 lines).
    errors, warnings, notes = [], [], []
    for (rule, target), (size, where) in sorted(found.items()):
        item = listed.get((rule, target))
        if item is None:
            errors.append("RULE ERROR %s %s: %s - new (docs/engineering.md; the lead lists an old one)" % (rule, target, where))
        elif item["max"] is not None and size > item["max"]:
            errors.append("RULE ERROR %s %s: %s - grew past its listed max %d (owner %s)" % (rule, target, where, item["max"], item["owner"]))
        else:
            warnings.append("RULE WARN %s %s: %s (owner %s, until %s)" % (rule, target, where, item["owner"], item["until"]))
    for (rule, target), item in sorted(listed.items()):
        if (rule, target) not in found:
            notes.append("RULE NOTE %s %s: not found - take its line out of %s when it is gone for good (owner %s)" % (rule, target, EXCEPTIONS, item["owner"]))
    for name, path in sorted(classes.items()):
        if name not in known:
            errors.append("RULE ERROR class %s (%s): not in %s - add it in the commit that makes it" % (name, path, CLASSES))
    for name in sorted(known - set(classes)):
        notes.append("RULE NOTE class %s: listed, no script has it - take it out of %s" % (name, CLASSES))
    for line in warnings + notes + errors:
        print(line)
    print("CODE RULES %d errors, %d warnings, %d notes" % (len(errors), len(warnings), len(notes)))
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
