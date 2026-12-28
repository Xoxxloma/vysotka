"""Many soak runs with chosen chambers (rules §8яяг, task 125): tools/soak_chambers.gd, one Godot a run, and their table.

  python tools/soak_chambers.py run --jobs <file> --out <folder> [--root <project copy>] [--workers 3] [--watch]
  python tools/soak_chambers.py table --out <folder>
  python tools/soak_chambers.py fights --jobs <file.jsonl> --out <folder> [--meta <save.cfg>] [--root ...] [--workers 3]
  python tools/soak_chambers.py fights-table --out <folder> [--base <build>]

The jobs' file: a line a run - its name, then soak_chambers.gd's own words («rail_s1 seed=1 chamber=rail last=3»);
`root=<project copy>` in a line plays it in another tree; # - a comment. It is read again before each start, so lines
may be added while the runs go; a run whose <name>.json is there is not played again. --watch: with no line left it
waits for new ones till the file has a line «end». <jobs file>.workers, when there is one, holds how many go at once.
The table groups runs by their names up to «_s<seed>».

fights: single fights with whole builds, many in one Godot (soak_bot_fights.gd): the jobs' file has a line of json a
fight, its name «build|point|room|s<seed>» for the table; the rows go to <out>/rows_*.jsonl, a fight that has one is not
fought again. fights-table: a build's mean over its seeds in each room, the error of it, what it dealt with; --base:
each build against that one, seed by seed.

Each run has its own user:// (<out>/ad/<name>) and its log <name>.log. A run starts with 4 GB of memory free and fewer
than 14 Godots on the machine (docs/engineering.md §12). The story's screens are pinned off, as soak_many.ps1 pins them.
"""
import argparse
import collections
import ctypes
import json
import os
import re
import shutil
import statistics
import subprocess
import sys
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent.parent
PINS = "story/comics:0,story/intro:0"
GODOT = "Godot_v4.7.2-stable_win64_console.exe"
FREE_GB = 4.0
MOST_GODOTS = 14


def godot_binary():
    given = os.environ.get("GODOT_BIN")
    if given:
        return given
    for folder in [HERE, *HERE.parents]:
        found = folder / ".tools" / "godot" / GODOT
        if found.exists():
            return str(found)
    sys.exit("Godot binary not found (set GODOT_BIN)")


class MemoryStatus(ctypes.Structure):
    _fields_ = [("length", ctypes.c_ulong), ("load", ctypes.c_ulong)] + [
        (name, ctypes.c_ulonglong) for name in ("total", "free", "page_total", "page_free", "virtual", "virtual_free", "extended")]


def machine_free():
    status = MemoryStatus(length=ctypes.sizeof(MemoryStatus))
    ctypes.windll.kernel32.GlobalMemoryStatusEx(ctypes.byref(status))
    listed = subprocess.run(["tasklist", "/fo", "csv", "/nh"], capture_output=True, text=True, errors="replace").stdout
    # The console build starts the windowed one: a run is two lines.
    godots = sum(1 for line in listed.splitlines() if line.startswith('"Godot') and "console" not in line)
    return status.free / 2 ** 30 >= FREE_GB and godots < MOST_GODOTS


def read_jobs(path):
    jobs, ended = [], False
    for line in Path(path).read_text(encoding="utf-8").splitlines():
        words = line.split("#")[0].split()
        if words == ["end"]:
            ended = True
        elif words:
            jobs.append((words[0], words[1:]))
    return jobs, ended


def start(binary, name, words, out, default_root):
    root = Path(next((w[5:] for w in words if w.startswith("root=")), default_root)).resolve()
    words = [w for w in words if not w.startswith("root=")]
    tune = ",".join([PINS] + [w[5:] for w in words if w.startswith("tune=")])
    words = [w for w in words if not w.startswith("tune=")]
    appdata = out / "ad" / name
    appdata.mkdir(parents=True, exist_ok=True)
    command = [binary, "--headless", "--path", str(root / "game"), "--fixed-fps", "60", "--script", str(root / "tools" / "soak_chambers.gd"),
               "--", *words, "tune=" + tune, "out=" + (out / (name + ".json")).as_posix()]
    log = open(out / (name + ".log"), "w", encoding="utf-8")
    process = subprocess.Popen(command, stdout=log, stderr=subprocess.STDOUT, env={**os.environ, "APPDATA": str(appdata)})
    return {"name": name, "process": process, "log": log, "since": time.time(), "appdata": appdata}


def finish(run, note=""):
    run["log"].close()
    shutil.rmtree(run["appdata"], ignore_errors=True)
    print("%s %s exit %s %d s%s" % (time.strftime("%H:%M:%S"), run["name"], run["process"].returncode, time.time() - run["since"], note), flush=True)


def play(options):
    out = Path(options.out).resolve()
    out.mkdir(parents=True, exist_ok=True)
    binary = godot_binary()
    going, tried = [], set()
    while True:
        for run in list(going):
            if run["process"].poll() is not None:
                going.remove(run)
                finish(run)
            elif time.time() - run["since"] > options.timeout:
                subprocess.run(["taskkill", "/T", "/F", "/PID", str(run["process"].pid)], capture_output=True)
                run["process"].wait()
                going.remove(run)
                finish(run, " TIMEOUT")
        jobs, ended = read_jobs(options.jobs)
        left = [job for job in jobs if job[0] not in tried and not (out / (job[0] + ".json")).exists()]
        if not left and not going and (ended or not options.watch):
            return 0
        workers = Path(options.jobs + ".workers")
        most = int(workers.read_text()) if workers.exists() else options.workers
        if left and len(going) < most and machine_free():
            name, words = left[0]
            tried.add(name)
            going.append(start(binary, name, words, out, options.root))
            time.sleep(5)
        time.sleep(2)


# --- the single fights ------------------------------------------------------------------

def read_rows(out):
    rows = {}
    for path in sorted(Path(out).glob("rows_*.jsonl")):
        for line in path.read_text(encoding="utf-8").splitlines():
            try:
                row = json.loads(line)
            except json.JSONDecodeError:
                continue  # Cut short with its Godot: fought again.
            rows[row["name"]] = row
    return rows


def start_fights(binary, part, jobs, out, options):
    name = "part_%s_%03d" % (time.strftime("%H%M%S"), part)
    listed = out / (name + ".jobs")
    listed.write_text("".join(json.dumps(job) + "\n" for job in jobs), encoding="utf-8")
    appdata = out / "ad" / name
    appdata.mkdir(parents=True, exist_ok=True)
    root = Path(options.root).resolve()
    command = [binary, "--headless", "--path", str(root / "game"), "--fixed-fps", "60", "--script", str(root / "tools" / "soak_chambers.gd"),
               "--", "fights=" + listed.as_posix(), "out=" + (out / ("rows_%s.jsonl" % name)).as_posix()]
    if options.meta:
        command.append("meta=" + Path(options.meta).resolve().as_posix())
    log = open(out / (name + ".log"), "w", encoding="utf-8")
    process = subprocess.Popen(command, stdout=log, stderr=subprocess.STDOUT, env={**os.environ, "APPDATA": str(appdata)})
    return {"name": name, "process": process, "log": log, "since": time.time(), "appdata": appdata}


def fights(options):
    out = Path(options.out).resolve()
    out.mkdir(parents=True, exist_ok=True)
    binary = godot_binary()
    jobs = [json.loads(line) for line in Path(options.jobs).read_text(encoding="utf-8").splitlines() if line.strip()]
    fought = read_rows(out)
    left = [job for job in jobs if job["name"] not in fought]
    parts = [left[at:at + options.part] for at in range(0, len(left), options.part)]
    going, part = [], 0
    while part < len(parts) or going:
        for run in list(going):
            if run["process"].poll() is not None:
                going.remove(run)
                finish(run)
        if part < len(parts) and len(going) < options.workers and machine_free():
            going.append(start_fights(binary, part, parts[part], out, options))
            part += 1
            time.sleep(4)
        time.sleep(1)
    missing = [job["name"] for job in jobs if job["name"] not in read_rows(out)]
    if missing:
        print("not fought: %d, e.g. %s" % (len(missing), missing[:3]))
    return 1 if missing else 0


def error_of(values):
    return statistics.stdev(values) / len(values) ** 0.5 if len(values) > 1 else float("nan")


def fights_table(options):
    groups = collections.defaultdict(dict)
    for name, row in read_rows(options.out).items():
        key, _, seed = name.rpartition("|s")
        if row.get("refused"):
            print("refused %s: %s" % (name, "; ".join(row["refused"])))
        elif "sec" in row:
            groups[key][seed] = row
    print("| build, point, room | n | not over | s (error) | against the base | DPS | taken | shots step | what dealt |")
    print("|" + " --- |" * 9)
    for key, rows in sorted(groups.items(), key=lambda pair: pair[0].split("|")[::-1]):
        seconds = [row["sec"] for row in rows.values()]
        total = sum(seconds)
        dealt = collections.Counter()
        for row in rows.values():
            dealt.update(row["dealt"])
        base = groups.get("|".join([options.base] + key.split("|")[1:]), {}) if options.base else {}
        against = [row["sec"] / base[seed]["sec"] for seed, row in rows.items() if seed in base]
        print("| %s | %d | %d | %.1f (%.1f) | %s | %.0f | %.0f | %.1f | %s |" % (
            key.replace("|", ", "), len(rows), sum(row["outcome"] != "done" for row in rows.values()), mean(seconds), error_of(seconds),
            "x%.2f (%.2f)" % (mean(against), error_of(against)) if against else "-", sum(dealt.values()) / total,
            mean([row["taken"] for row in rows.values()]), total / max(sum(row["counts"]["shots"] for row in rows.values()), 1),
            ", ".join("%s %.0f%%" % (tag.split("/")[1], 100.0 * amount / sum(dealt.values())) for tag, amount in dealt.most_common(5))))
    return 0


# --- the table ------------------------------------------------------------------------

def mean(values):
    return statistics.fmean(values) if values else float("nan")


def errors_of(path):
    found = collections.Counter()
    for line in path.read_text(encoding="utf-8", errors="replace").splitlines():
        if re.match(r"(SCRIPT ERROR|ERROR|USER ERROR)", line):
            found[line[:160]] += 1
    return found


def rows_of(record):
    """The run's rooms with a fight: the log's record with the probe's seconds."""
    for room in record["log"].get("rooms", []):
        sampled = record["probe"].get("%d.%d" % (room["level"], room["room"]))
        if sampled and sampled["fight"] > 0.0:
            yield room, sampled


def table(options):
    out = Path(options.out)
    groups = collections.defaultdict(list)
    for path in sorted(out.glob("*.json")):
        record = json.loads(path.read_text(encoding="utf-8"))
        record["errors"] = errors_of(path.with_suffix(".log"))
        key = path.stem.rsplit("_s", 1)[0]
        groups[key].append(record)
    print("| run | n | ended | passed 1/2/3 | room s | boss 1 | boss 2 | boss 3 | drum % rooms/bosses | shots/min | invulnerable % rooms/bosses (max) | taken a tier | DPS rooms/bosses | errors |")
    print("|" + " --- |" * 14)
    for key, records in groups.items():
        ended = collections.Counter(r["outcome"] for r in records)
        passed = [sum(1 for r in records if r["outcome"] == "victory" or r["log"]["rooms"][-1]["level"] > t or r["outcome"].startswith("passed tier")
                      and int(r["outcome"].split()[-1]) >= t) for t in (1, 2, 3)]
        fight, seconds, dealt, drum, inv = ({"room": 0.0, "boss": 0.0} for _ in range(5))
        bosses, rooms, shots, worst, taken = collections.defaultdict(list), [], 0, 0.0, collections.defaultdict(float)
        for record in records:
            for room, sampled in rows_of(record):
                kind = "boss" if sampled["type"] == "boss" else "room"
                fight[kind] += sampled["fight"]
                inv[kind] += sampled["inv"]
                worst = max(worst, sampled["inv"] / sampled["fight"] if sampled["fight"] > 10.0 else 0.0)
                dealt[kind] += sum(room["damage_dealt"].values())
                drum[kind] += room["damage_dealt"].get("drum", 0.0)
                shots += len(room["shots"])
                taken[room["level"]] += room["damage_taken"] / len(records)
                if record["outcome"] != "died in %d.%d" % (room["level"], room["room"]):  # its length says nothing
                    (bosses[room["level"]] if kind == "boss" else rooms).append(sampled["boss"] if kind == "boss" else sampled["fight"])
        errors = sum((r["errors"] for r in records), collections.Counter())
        share = lambda a, b: 100.0 * a / b if b else float("nan")
        print("| %s | %d | %s | %s | %.0f | %s | %.0f/%.0f | %.0f | %.0f/%.0f (%.0f) | %s | %.0f/%.0f | %d |" % (
            key, len(records), ", ".join("%s ×%d" % pair for pair in ended.items()), "/".join(map(str, passed)), mean(rooms),
            " | ".join("%.0f (%.0f-%.0f)" % (mean(bosses[t]), min(bosses[t]), max(bosses[t])) if bosses[t] else "-" for t in (1, 2, 3)),
            share(drum["room"], dealt["room"]), share(drum["boss"], dealt["boss"]), 60.0 * shots / max(fight["room"] + fight["boss"], 1.0),
            share(inv["room"], fight["room"]), share(inv["boss"], fight["boss"]), 100.0 * worst,
            "/".join("%.0f" % taken[t] for t in sorted(taken)), dealt["room"] / max(fight["room"], 1.0), dealt["boss"] / max(fight["boss"], 1.0),
            sum(errors.values())))
        for line, count in errors.most_common(5):
            print("    %d × %s" % (count, line))
    return 0


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    does = parser.add_subparsers(dest="does", required=True)
    runs = does.add_parser("run")
    runs.add_argument("--jobs", required=True)
    runs.add_argument("--out", required=True)
    runs.add_argument("--root", default=str(HERE))
    runs.add_argument("--workers", type=int, default=3)
    runs.add_argument("--timeout", type=int, default=1500)
    runs.add_argument("--watch", action="store_true")
    shown = does.add_parser("table")
    shown.add_argument("--out", required=True)
    single = does.add_parser("fights")
    single.add_argument("--jobs", required=True)
    single.add_argument("--out", required=True)
    single.add_argument("--meta", default="")
    single.add_argument("--root", default=str(HERE))
    single.add_argument("--workers", type=int, default=3)
    single.add_argument("--part", type=int, default=16, help="fights a Godot plays before the next one takes over")
    single_shown = does.add_parser("fights-table")
    single_shown.add_argument("--out", required=True)
    single_shown.add_argument("--base", default="")
    options = parser.parse_args()
    sys.stdout.reconfigure(encoding="utf-8")
    return {"run": play, "table": table, "fights": fights, "fights-table": fights_table}[options.does](options)


if __name__ == "__main__":
    sys.exit(main())
