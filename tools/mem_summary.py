"""The tech pass's T5 (docs/tasks/32_tech_pass.md, with game-developer's runner): what one process of the tests
holds, file by file - the summary check.ps1 prints after its test steps.

The runner (game/tests/test_runner.gd) prints after each file, two frames on:
  mem <res path> static_mb=<1 place> objects=<n> resources=<n> nodes=<n> orphans=<n> sec=<1 place> [freed_mb=<1 place>]
and one «mem (start) ...» line before the first file (the growth's base); at its end, «Caches let go:» and a
«<MB> MB  <file>:<variable>» line each.
    python tools/mem_summary.py <a check's logs folder or a log file> [--out <file>]
For each 4-tests*.out.log (one process each): the peak static_mb and its file; the 10 files the static
memory grew most by; the 10 slowest; the files after which the orphans grew; the MB the caches let go, in all
and by the 10 biggest. Written to --out too (check.ps1: <logs>\\4-tests.mem.txt). Exit 0 always: it tells, the
tests' steps decide.
"""
import os
import re
import sys

MEM = re.compile(r"^mem (\S+|\(start\))\s+(.*)$")
PAIR = re.compile(r"(\w+)=(-?[0-9.]+)")
CACHE = re.compile(r"^\s*([0-9.]+)\s+MB\s+(\S+)")
TOP = 10


def read_log(path):
    rows = []
    caches = []
    in_caches = False
    with open(path, encoding="utf-8", errors="replace") as handle:
        for raw in handle:
            line = raw.rstrip("\r\n")
            m = MEM.match(line)
            if m:
                values = {k: float(v) for k, v in PAIR.findall(m.group(2))}
                rows.append((m.group(1), values))
                continue
            if line.strip().startswith("Caches let go"):
                in_caches = True
                continue
            if in_caches:
                c = CACHE.match(line)
                if c:
                    caches.append((float(c.group(1)), c.group(2)))
                elif line.strip():
                    in_caches = False
    return rows, caches


def summary(name, rows, caches):
    out = []
    files = [(f, v) for f, v in rows if f != "(start)"]
    if not files:
        return ["%s: no mem lines (a runner without T5's line)" % name]
    peak = max(files, key=lambda r: r[1].get("static_mb", 0.0))
    total = sum(v.get("sec", 0.0) for _f, v in files)
    out.append("%s: %d files, %.0f s; peak static %.1f MB after %s" % (name, len(files), total, peak[1].get("static_mb", 0.0), peak[0]))
    # before_mb: a file's memory before the caches let go - its real peak (static_mb comes after the letting go).
    held = [r for r in files if "before_mb" in r[1]]
    if held:
        top = max(held, key=lambda r: r[1]["before_mb"])
        out.append("  the real peak (before the caches let go): %.1f MB during %s" % (top[1]["before_mb"], top[0]))
    growth = []
    for i in range(1, len(rows)):
        before = rows[i - 1][1].get("static_mb", 0.0)
        growth.append((rows[i][1].get("static_mb", 0.0) - before, rows[i][0]))
    growth.sort(reverse=True)
    out.append("  grew most:")
    for mb, f in growth[:TOP]:
        out.append("    %+8.1f MB  %s" % (mb, f))
    slow = sorted(files, key=lambda r: r[1].get("sec", 0.0), reverse=True)
    out.append("  slowest:")
    for f, v in slow[:TOP]:
        out.append("    %8.1f s   %s" % (v.get("sec", 0.0), f))
    orphans = []
    for i in range(1, len(rows)):
        grew = rows[i][1].get("orphans", 0.0) - rows[i - 1][1].get("orphans", 0.0)
        if grew > 0:
            orphans.append((grew, rows[i][0]))
    if orphans:
        out.append("  orphans grew after: %s" % ", ".join("%s (+%d)" % (f, n) for n, f in orphans[:TOP]))
    else:
        out.append("  orphans: none grew")
    freed = sum(v.get("freed_mb", 0.0) for _f, v in files)
    if freed > 0 or caches:
        out.append("  the caches let go %.1f MB in all%s" % (freed, ":" if caches else ""))
        for mb, where in sorted(caches, reverse=True)[:TOP]:
            out.append("    %8.1f MB  %s" % (mb, where))
    return out


def main(argv):
    if not argv:
        print(__doc__)
        return 0
    target = argv[0]
    out_path = argv[argv.index("--out") + 1] if "--out" in argv else None
    if os.path.isdir(target):
        logs = sorted(os.path.join(target, n) for n in os.listdir(target) if re.match(r"4-tests.*\.out\.log$", n))
    else:
        logs = [target]
    lines = []
    for path in logs:
        rows, caches = read_log(path)
        lines.extend(summary(os.path.basename(path), rows, caches))
    if not lines:
        lines = ["no test logs in %s" % target]
    text = "\n".join(lines)
    print(text)
    if out_path:
        with open(out_path, "w", encoding="utf-8", newline="\n") as handle:
            handle.write(text + "\n")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
