"""docs/catalog.md's tables -> game/tests/qa/catalog_table.gd, the tests' expected lines (engineering §8.1: a test
reads no document). --check: exit 1 when the file is not what the catalog makes now (the catalog or the file edited
alone); step 2c-catalog of tools/check.ps1 runs it, so the document and the tests' lines cannot drift apart.

    python -I tools/catalog_table.py [--root <project>] [--out <file>] [--check]
Edited a table of docs/catalog.md: run it without --check and commit the file with the catalog.
"""
import argparse
import os
import re
import sys

TABLES = [
    ("UPGRADES", "Улучшения", "«Улучшения»: the name -> its cells after it (power 1 lvl 1, lvl 1-3 at 1.5, run 1)"),
    ("RUNGS", "Ступени стилей", "«Ступени стилей»: the name -> its style, its line"),
    ("CROSSINGS", "Пересечения", "«Пересечения»: the name -> its styles, its line"),
    ("ACTIVES", "Активные аугментации — модули барабана", "«Активные аугментации»: the name -> its module, its line, its levels"),
    ("PASSIVES", "Пассивные аугментации", "«Пассивные аугментации»: the name -> its line, its levels"),
    ("TROPHIES", "Элитные аугментации — трофеи боссов", "the trophies' tables: the name -> its cells after it (the effect the third)"),
]
STYLE_HEAD = re.compile(r"^- \*\*([^:*]+):\*\*")
QUOTED = re.compile(r"«([^»]+)»")


def sections(text):
    out = {}
    name = None
    for line in text.split("\n"):
        if line.startswith("## "):
            name = line[3:].strip()
            out[name] = []
        elif name is not None:
            out[name].append(line)
    return out


def table(lines):
    rows = {}
    for line in lines:
        if not line.startswith("| «"):
            continue
        cells = line.split("|")
        rows[cells[1].strip().removeprefix("«").removesuffix("»")] = [c.strip() for c in cells[2:-1]]
    return rows


def step2(lines):
    for line in lines:
        if line.startswith("Карты шага 2"):
            stop = line.find(". ")
            return QUOTED.findall(line[:stop] if stop > 0 else line)
    return []


def styles(lines):
    lists, rungs, crossings = {}, [], []
    for line in lines:
        head = STYLE_HEAD.match(line)
        if head:
            lists[head.group(1).strip()] = QUOTED.findall(line)
        elif line.startswith("- Ступени"):
            rungs = [t for t in QUOTED.findall(line) if t != "Ступени стилей"]
        elif line.startswith("- Пересечения"):
            crossings = [t for t in QUOTED.findall(line) if t != "Пересечения"]
    return lists, rungs, crossings


def gd(value, indent=1):
    tab = "\t" * indent
    if isinstance(value, dict):
        if not value:
            return "{}"
        return "{\n" + "".join("%s%s: %s,\n" % (tab, gd(k), gd(v, indent + 1)) for k, v in value.items()) + "\t" * (indent - 1) + "}"
    if isinstance(value, list):
        return "[" + ", ".join(gd(v, indent) for v in value) + "]"
    return '"' + value.replace("\\", "\\\\").replace('"', '\\"') + '"'


def build(root):
    with open(os.path.join(root, "docs", "catalog.md"), encoding="utf-8") as f:
        parts = sections(f.read())
    lines = [
        "## docs/catalog.md's tables as the tests expect them (engineering §8.1: a test reads no document):",
        "## written by tools/catalog_table.py from the catalog; an edit of the catalog's lines is an edit here too",
        "## (check.ps1's step 2c-catalog fails while the two differ).",
        "extends RefCounted",
        "",
    ]
    for const, heading, what in TABLES:
        lines += ["## %s" % what, "const %s := %s" % (const, gd(table(parts.get(heading, [])))), ""]
    lists, rungs, crossings = styles(parts.get("Стили", []))
    lines += [
        "## «Улучшения»'s paragraph «Карты шага 2»: the cards of its first sentence.",
        "const STEP2: Array[String] = %s" % gd(step2(parts.get("Улучшения", []))),
        "",
        "## «Стили»: each list's head -> the «…» of its line.",
        "const STYLES := %s" % gd(lists),
        "## «Стили»'s lines of the rungs and of the crossings: their «…» (the sections' names out).",
        "const STYLE_RUNGS: Array[String] = %s" % gd(rungs),
        "const STYLE_CROSSINGS: Array[String] = %s" % gd(crossings),
    ]
    return "\n".join(lines) + "\n"


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--root", default=os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
    parser.add_argument("--out", default="")
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    root = os.path.abspath(args.root)
    out = args.out or os.path.join(root, "game", "tests", "qa", "catalog_table.gd")
    text = build(root)
    if args.check:
        with open(out, encoding="utf-8", newline="") as f:
            now = f.read().replace("\r\n", "\n")
        if now != text:
            print("CATALOG TABLE differs from docs/catalog.md: python -I tools/catalog_table.py writes it anew")
            return 1
        print("CATALOG TABLE as docs/catalog.md")
        return 0
    with open(out, "w", encoding="utf-8", newline="\n") as f:
        f.write(text)
    print("written %s" % out)
    return 0


if __name__ == "__main__":
    sys.exit(main())
