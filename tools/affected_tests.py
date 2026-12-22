"""The tests a change touches, and the reds it adds (docs/engineering.md §9; check.ps1 -Changed and -Baseline).

select - the changed files: `git diff` of the working tree against HEAD and the untracked files (default), against
<rev> (--since <rev>) or of a range of commits (--since <a>..<b>); or the files given (--paths a,b: whole files, git
not asked - the same choice before an edit and after it). Each changed file under game/ and the scripts and scenes it
reaches give keys:
  class     its class_name (the old one too) and the autoload name of an autoload script, as a word;
  path      its res:// path (a .uid goes for its .gd, an .import for its asset);
  role      an enemy scene's role, its name quoted (enemies/brute.tscn - "brute");
  extends   the scripts that extend it by class or path, to the end of the chain, and the scenes on those scripts
            and the scenes inheriting those - each a class and a path key itself;
  key       the knob and StringName key literals (`&"brute/speed"`, `const X := &"grab"`) of its changed lines
            (none with --paths: a test pinning a knob does not see its default move, and the knobs every test pins
            would choose half the set).
A test (tests/**/test_*.gd) is chosen when its code (comments out) names a key, when it extends or preloads an
affected script, when a field of a helper it extends names one and the test uses that field, when it changed itself,
or when the runner changed; each with why. The last line «FILTER <test paths, comma>» - empty when
nothing is chosen; «CHANGED <n>» before it counts the changed files.

plan - the test files of --list (one a line) cut in chunks, each a Godot process of check.ps1's: in their order, at
most --files files and about --seconds of the files' times a chunk (a process's start counted too), by the seconds
the runner's «mem <file> ... sec=<s>» lines gave before - kept in --times (seeded from the logs under the project's
.logs when it is missing; a file never timed counts as the median). Each chunk «CHUNK <name> <seconds> <timeout>
<files, comma>»: its timeout 3 times its estimate and 120 s, between 600 and 1500, 1500 with a file never timed;
--out <file> keeps the chunks for results --plan.

results - the test runner's lines (`ok`, `skip`, `FAIL <label>: ...`) and the error lines of test logs: a check
folder, a step's .out.log (its .err.log beside it is read too) or a saved results file. «SUMMARY» counts the tests
of all the logs, names each red with its file and test and each hung test (the last «run» line of a log with no
«Results» line; --plan: the chunk's files that never ran after it). --save <file> writes them as a results file;
--baseline <log> parts the reds new against it from the reds it had too. Exit 1 on a new red. --times <file>: the
files' seconds of these logs go into it.

    python tools/affected_tests.py select [--root <project>] [--since <rev>|<a>..<b>] [--paths <file>,<file>]
    python tools/affected_tests.py plan --list <file> --times <file> [--files 40] [--seconds 300] [--out <file>]
    python tools/affected_tests.py results --logs <log>[,<log>] [--save <file>] [--baseline <log>] [--plan <file>]
        [--times <file>]
"""
import glob
import os
import re
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import scene_cycles  # noqa: E402 - beside this script
from code_rules import KEY, CLASS_NAME, code_lines, gd_files, read  # noqa: E402

EXTENDS = re.compile(r"""^extends\s+(?:([A-Za-z_]\w*)|["']res://([^"']+)["'])""", re.M)
STRING_CONST = re.compile(r'^\s*(?:static\s+)?const\s+\w+\s*(?::\s*\w+\s*)?:?=\s*&"([a-z][a-z0-9_]{2,})"')
SCENE_SCRIPT = re.compile(r'\[ext_resource[^\]]*type="Script"[^\]]*path="res://([^"]+)"[^\]]*id="([^"]+)"')
SCENE_RESOURCE = re.compile(r'\[ext_resource[^\]]*path="res://([^"]+)"[^\]]*id="([^"]+)"')
ROOT_NODE = re.compile(r'^\[node (?![^\]]*\bparent=)[^\]]*instance=ExtResource\(\s*"([^"]+)"\s*\)', re.M)
AUTOLOAD = re.compile(r'^(\w+)="\*?res://([^"]+)"', re.M)
FIELD = re.compile(r"^(?:@\w+(?:\([^)]*\))?\s+)*(?:static\s+)?(?:const|var)\s+([A-Za-z_]\w*)")
# An enemy's role is its scene's name (enemies/brute.tscn - &"brute") till a registry of roles names them.
ROLE_SCENE = re.compile(r"^enemies/([a-z][a-z0-9_]*)\.tscn$")
RUNNER_FILES = ("tests/test_runner.gd", "tests/test_case.gd")
SHOWN_REASONS = 3
# The test runner's lines (game/tests/test_runner.gd) and the gate's error lines (tools/check.ps1 $errorPattern).
RESULT = re.compile(r"^(ok|skip|FAIL)\s+(\S+?)(?::\s(.*))?$")
ERROR_LINE = re.compile(r"SCRIPT ERROR|^\s*ERROR:|^BROKEN ")
DIGITS = re.compile(r"\d+")
# The runner's line after each file (with its seconds) and before each test (the last one of a hung log).
MEM_SEC = re.compile(r"^mem res://(\S+)\s.*\bsec=([0-9.]+)")
RUN = re.compile(r"^run\s+(\S+)\s*$")
RUNNER_RESULTS = re.compile(r"^Results: \d+ passed")
# A chunk: a process's start (Godot, the autoloads, every chosen script loaded for «Planned») and a file never timed.
START_SEC = 15.0
UNKNOWN_SEC = 6.0
TIMEOUT_MIN, TIMEOUT_MAX = 600, 1500
# A process's command line holds about 32 000 characters: 8000 the files of a chunk.
CHUNK_CHARS = 8000


def git(root, *args):
    done = subprocess.run(["git", "-C", root, "-c", "core.quotepath=off", *args], capture_output=True,
                          text=True, encoding="utf-8", errors="replace")
    return done.stdout if done.returncode == 0 else None


def code_of(text):
    """The script's code without its comments, strings kept."""
    return "\n".join(code for code, in_string, _ in code_lines(text) if not in_string)


# ---------------------------------------------------------------- the change


class Change:
    """The changed files (paths from the project's root) and how to read the old and new text and the changed lines."""

    def __init__(self, root, since="", paths=""):
        self.root = root
        self.whole = bool(paths)
        self.old_rev = "HEAD"
        self.new_rev = None  # None: the working tree
        if paths:
            self.files = sorted({self.from_root(p) for p in paths.split(",") if p.strip()})
            return
        names = []
        if ".." in since:
            self.old_rev, self.new_rev = since.split("..", 1)
            out = git(root, "diff", "--name-only", "--no-renames", self.old_rev, self.new_rev)
        else:
            self.old_rev = since or "HEAD"
            out = git(root, "diff", "--name-only", "--no-renames", self.old_rev)
            untracked = git(root, "ls-files", "--others", "--exclude-standard")
            names += (untracked or "").splitlines()
        if out is None:
            sys.exit("affected_tests: git diff failed for '%s'" % (since or "HEAD"))
        self.files = sorted(set(out.splitlines()) | set(names))

    def from_root(self, path):
        path = path.strip().replace("\\", "/")
        if path.startswith("res://"):
            return "game/" + path[len("res://"):]
        if os.path.isabs(path):
            return os.path.relpath(path, self.root).replace("\\", "/")
        if not path.startswith("game/") and os.path.exists(os.path.join(self.root, "game", path)):
            return "game/" + path
        return path

    def text(self, path, old):
        if old and self.whole:
            return ""
        rev = self.old_rev if old else self.new_rev
        if rev is None:
            full = os.path.join(self.root, path)
            return read(full) if os.path.isfile(full) else ""
        return git(self.root, "show", "%s:%s" % (rev, path)) or ""

    def lines(self, path):
        """The changed lines (added and removed), or None with --paths (the whole file counts)."""
        if self.whole:
            return None
        revs = [self.old_rev] + ([self.new_rev] if self.new_rev else [])
        diff = git(self.root, "diff", "-U0", "--no-renames", *revs, "--", path)
        if diff:
            return [l[1:] for l in diff.splitlines() if l[:1] in "+-" and not l.startswith(("+++", "---"))]
        if git(self.root, "cat-file", "-e", "%s:%s" % (self.old_rev, path)) is not None:
            return []  # the same text (only its .uid or .import changed)
        return self.text(path, old=False).splitlines()  # untracked: all of it is new


# ---------------------------------------------------------------- the project


class Project:
    """The game's scripts and scenes: class names, who extends whom, the scenes on a script and their bases."""

    def __init__(self, root):
        self.game = os.path.join(root, "game")
        self.class_of = {}     # path in game/ -> class_name
        self.path_of = {}      # class_name -> path in game/
        self.children = {}     # path -> paths that extend it
        self.scenes_on = {}    # script path -> scenes with it
        self.inheriting = {}   # scene path -> scenes inheriting it
        self.autoload_of = {}  # script path -> autoload name
        self.code = {}         # test path -> its code (comments out)
        self.words = {}        # test path -> its code without its strings (res:// paths kept)
        self.parent = {}       # path -> the path it extends
        self.fields = {}       # helper under tests/ -> {const or var name: its declaration}
        texts = {}
        for path in gd_files(root):
            rel = path[len("game/"):]
            texts[rel] = read(os.path.join(root, path))
            found = CLASS_NAME.search(texts[rel])
            if found:
                self.class_of[rel] = found.group(1)
                self.path_of[found.group(1)] = rel
        for rel, text in texts.items():
            found = EXTENDS.search(text)
            if found:
                parent = self.path_of.get(found.group(1)) if found.group(1) else found.group(2)
                if parent:
                    self.children.setdefault(parent, []).append(rel)
                    self.parent[rel] = parent
            if not rel.startswith("tests/"):
                continue
            if os.path.basename(rel).startswith("test_") and rel not in RUNNER_FILES:
                self.code[rel] = code_of(text)
                self.words[rel] = scene_cycles.code_of(text)
            else:
                self.fields[rel] = fields_of(code_of(text))
        for folder, dirs, names in os.walk(self.game):
            dirs[:] = [d for d in dirs if not d.startswith(".")]
            for name in names:
                if name.endswith(".tscn"):
                    self.add_scene(os.path.join(folder, name))
        project = os.path.join(self.game, "project.godot")
        if os.path.isfile(project):
            section = read(project).split("[autoload]", 1)[-1].split("\n[", 1)[0]
            self.autoload_of = {path: name for name, path in AUTOLOAD.findall(section)}

    def add_scene(self, full):
        rel = os.path.relpath(full, self.game).replace(os.sep, "/")
        text = read(full)
        for script, _ in SCENE_SCRIPT.findall(text):
            self.scenes_on.setdefault(script, []).append(rel)
        resources = {rid: path for path, rid in SCENE_RESOURCE.findall(text)}
        base = ROOT_NODE.search(text)
        if base and base.group(1) in resources:
            self.inheriting.setdefault(resources[base.group(1)], []).append(rel)


def fields_of(code):
    """A helper's top-level const and var declarations (a bracketed value to its closing line): name -> text."""
    out = {}
    lines = code.split("\n")
    for i, line in enumerate(lines):
        found = FIELD.match(line)
        if not found:
            continue
        text, depth, j = line, line.count("[") + line.count("{") + line.count("(") - line.count("]") - \
            line.count("}") - line.count(")"), i
        while depth > 0 and j + 1 < len(lines):
            j += 1
            text += "\n" + lines[j]
            depth += sum(lines[j].count(c) for c in "[{(") - sum(lines[j].count(c) for c in "]})")
        out[found.group(1)] = text
    return out


def game_path(path):
    """A changed file's path in game/ (a .uid for its .gd, an .import for its asset), or None outside game/."""
    if not path.startswith("game/") or path.startswith("game/.godot/"):
        return None
    rel = path[len("game/"):]
    for tail in (".uid", ".import"):
        if rel.endswith(tail):
            return rel[:-len(tail)]
    return rel


def reach(project, changed):
    """Every affected path -> (how, from): changed, or what it extends / the script it carries / the scene it inherits."""
    why = {rel: ("changed", None) for rel in changed}
    queue = list(changed)
    while queue:
        rel = queue.pop(0)
        nexts = [(c, "extends") for c in project.children.get(rel, [])]
        nexts += [(s, "scene of") for s in project.scenes_on.get(rel, [])]
        nexts += [(s, "inherits") for s in project.inheriting.get(rel, [])]
        for other, how in nexts:
            if other not in why:
                why[other] = (how, rel)
                queue.append(other)
    return why


def chain(why, rel):
    out = [rel]
    while why[out[-1]][1] is not None:
        out.append(why[out[-1]][1])
    return " <- ".join(out)


def keys_of(change, project, why):
    """[(kind, token, pattern, origin)]: what a test names to be chosen."""
    keys = []
    for rel in why:
        origin = chain(why, rel)
        names = {project.class_of.get(rel)}
        if why[rel][0] == "changed" and rel.endswith(".gd"):
            for old in (True, False):
                found = CLASS_NAME.search(change.text("game/" + rel, old))
                names.add(found.group(1) if found else None)
        if rel in project.autoload_of:
            names.add(project.autoload_of[rel])
        for name in sorted(n for n in names if n):
            keys.append(("class", name, re.compile(r"\b%s\b" % re.escape(name)), origin))
        quoted = re.escape(rel)
        keys.append(("path", rel, re.compile(r'(?:res://|")%s\b' % quoted), origin))
        role = ROLE_SCENE.match(rel)
        if role:
            keys.append(("role", role.group(1), re.compile(r'"%s"' % role.group(1)), origin))
        if why[rel][0] == "changed" and rel.endswith(".gd"):
            for key in sorted(literal_keys(change, "game/" + rel)):
                keys.append(("key", key, re.compile(r'"%s"' % re.escape(key)), origin))
    return keys


def literal_keys(change, path):
    lines = change.lines(path)
    if lines is None:
        return set()
    out = set()
    for line in lines:
        code = code_of(line)
        out |= set(KEY.findall(code))
        found = STRING_CONST.match(code)
        if found:
            out.add(found.group(1))
    return out


def choose(project, why, keys):
    """Test path -> [reason], in order: changed or extending an affected script, a key named in its code, or a field
    of a helper it extends (`var drum: DrumController` of qa_base.gd) that names a key, used by its name."""
    chosen = {}
    for test, code in sorted(project.code.items()):
        reasons = []
        if test in why:
            how, parent = why[test]
            reasons.append("changed itself" if how == "changed" else "%s %s" % (how, chain(why, parent)))
        if RUNNER_FILES[0] in why:
            reasons.append("the runner %s changed" % RUNNER_FILES[0])
        for kind, token, pattern, origin in keys:
            if origin.split(" <- ")[0] == test or not pattern.search(project.words[test] if kind == "class" else code):
                continue
            if kind == "path" and re.search(r'preload\(\s*"res://%s"' % re.escape(token), code):
                kind = "preload"
            elif kind == "path" and re.search(r'^extends\s+"res://%s"' % re.escape(token), code, re.M):
                kind = "extends"
            reasons.append(describe(kind, token, origin))
        for helper, name, key in helper_fields(project, test, keys):
            if re.search(r"\b%s\b" % re.escape(name), project.words[test]):
                reasons.append("via %s:%s (%s)" % (os.path.basename(helper), name, describe(*key)))
        if reasons:
            chosen[test] = reasons
    return chosen


def describe(kind, token, origin):
    return "%s %s%s" % (kind, token, "" if origin == token else " [%s]" % origin)


def helper_fields(project, test, keys):
    """(helper, field, (kind, token, origin)) for each field of the helpers a test extends that names a key."""
    out = []
    helper = project.parent.get(test)
    while helper in project.fields:
        for name, text in project.fields[helper].items():
            for kind, token, pattern, origin in keys:
                if pattern.search(text):
                    out.append((helper, name, (kind, token, origin)))
                    break
        helper = project.parent.get(helper)
    return out


def select(root, since, paths):
    change = Change(root, since, paths)
    project = Project(root)
    changed, outside = [], []
    for path in change.files:
        rel = game_path(path)
        (changed if rel else outside).append(rel or path)
    changed = sorted(set(changed))
    print("CHANGED %d" % len(change.files))
    if not change.files:
        print("AFFECTED: the diff is empty - no tests chosen, nothing to check.")
        print("FILTER ")
        return 0
    why = reach(project, changed)
    keys = keys_of(change, project, why)
    chosen = choose(project, why, keys)
    for rel in changed:
        own = [k for k in keys if k[3] == rel]
        print("changed  game/%s  %s" % (rel, "; ".join("%s %s" % (k[0], k[1]) for k in own)))
    for rel in sorted(r for r in why if why[r][0] != "changed"):
        print("reached  game/%s  (%s)" % (rel, chain(why, rel)))
    for path in outside:
        print("outside  %s  (no tests: not under game/)" % path)
    for test, reasons in chosen.items():
        more = "" if len(reasons) <= SHOWN_REASONS else "; +%d more" % (len(reasons) - SHOWN_REASONS)
        print("test     %s  <- %s%s" % (test, "; ".join(reasons[:SHOWN_REASONS]), more))
    print("AFFECTED: %d changed under game/, %d reached, %d tests chosen" % (
        len(changed), len(why) - len(changed), len(chosen)))
    print("FILTER " + ",".join(chosen))
    return 0


# ---------------------------------------------------------------- the results


def log_files(spec):
    out = []
    for path in (p.strip() for p in spec.split(",") if p.strip()):
        if os.path.isdir(path):
            out += sorted(glob.glob(os.path.join(path, "4-tests*.out.log")) +
                          glob.glob(os.path.join(path, "4-tests*.err.log")))
        elif path.endswith(".out.log"):
            out += [path] + [p for p in [path[:-len(".out.log")] + ".err.log"] if os.path.isfile(p)]
        else:
            out.append(path)
    return out


def parse(spec):
    """(label -> «ok» / «skip» / «FAIL», label -> first failure, error lines with their numbers as N)."""
    status, failure, errors = {}, {}, set()
    files = log_files(spec)
    if not files:
        sys.exit("affected_tests: no test logs in '%s'" % spec)
    for path in files:
        if not os.path.isfile(path):
            sys.exit("affected_tests: no file '%s'" % path)
        for line in read(path).splitlines():
            found = RESULT.match(line)
            if found and (found.group(1) != "FAIL" or found.group(3) is not None):
                kind, label = found.group(1), found.group(2)
                if kind == "FAIL":
                    failure.setdefault(label, found.group(3))
                if status.get(label) != "FAIL":
                    status[label] = kind
            elif line.startswith(("ERROR ", "FAIL ")) or ERROR_LINE.search(line):
                errors.add(DIGITS.sub("N", line[len("ERROR "):] if line.startswith("ERROR ") else line).strip())
    return status, failure, errors


def save(path, status, failure, errors):
    lines = []
    for label in sorted(status):
        kind = status[label]
        lines.append("FAIL %s: %s" % (label, failure.get(label, "")) if kind == "FAIL" else
                     "%-4s %s" % (kind, label))
    lines += ["ERROR " + e for e in sorted(errors)]
    os.makedirs(os.path.dirname(os.path.abspath(path)), exist_ok=True)
    with open(path, "w", encoding="utf-8", newline="\n") as handle:
        handle.write("\n".join(lines) + "\n")


def results(logs, save_to, baseline, plan_file="", times_file=""):
    summary(logs, read_plan(plan_file))
    if times_file:
        record_times(times_file, logs)
    status, failure, errors = parse(logs)
    reds = sorted(l for l, s in status.items() if s == "FAIL")
    if save_to:
        save(save_to, status, failure, errors)
    if not baseline:
        print("RESULTS %d ok, %d red, %d skipped, %d error lines%s" % (
            sum(1 for s in status.values() if s == "ok"), len(reds),
            sum(1 for s in status.values() if s == "skip"), len(errors), " -> " + save_to if save_to else ""))
        return 0
    base_status, _, base_errors = parse(baseline)
    new = [l for l in reds if base_status.get(l) in ("ok", "skip")]
    unknown = [l for l in reds if l not in base_status]
    old = [l for l in reds if base_status.get(l) == "FAIL"]
    fixed = sorted(l for l, s in base_status.items() if s == "FAIL" and status.get(l) in ("ok", "skip"))
    new_errors = sorted(errors - base_errors)
    for title, labels in (("NEW RED (passed before)", new), ("NEW RED (not in the baseline)", unknown)):
        for label in labels:
            print("%s  %s: %s" % (title, label, failure.get(label, "")))
    for line in new_errors:
        print("NEW ERROR LINE  %s" % line)
    for label in old:
        print("red before     %s: %s" % (label, failure.get(label, "")))
    for label in fixed:
        print("fixed          %s" % label)
    print("BASELINE %d new red, %d new error lines, %d red before, %d fixed (against %s)" % (
        len(new) + len(unknown), len(new_errors), len(old), len(fixed), baseline))
    return 1 if new or unknown or new_errors else 0


# ---------------------------------------------------------------- the chunks


def read_times(path):
    """test path in game/ -> seconds, from a times file («<seconds>\t<path>» a line)."""
    out = {}
    if path and os.path.isfile(path):
        for line in read(path).splitlines():
            sec, _, test = line.partition("\t")
            try:
                out[test.strip()] = float(sec)
            except ValueError:
                continue
    return out


def write_times(path, times):
    """Written whole through a file beside it: gates running at once never read half a file (the last one wins)."""
    os.makedirs(os.path.dirname(os.path.abspath(path)), exist_ok=True)
    temp = "%s.%d.tmp" % (path, os.getpid())
    with open(temp, "w", encoding="utf-8", newline="\n") as handle:
        handle.write("".join("%.1f\t%s\n" % (times[t], t) for t in sorted(times)))
    os.replace(temp, path)


def times_of_log(path):
    out = {}
    for line in read(path).splitlines():
        found = MEM_SEC.match(line)
        if found:
            out[found.group(1)] = float(found.group(2))
    return out


def seed_times(logs_root):
    """The files' seconds in the logs under .logs (4 folders deep, user:// folders out), the newest log's for each."""
    found = []
    base = logs_root.rstrip("\\/").count(os.sep)
    for folder, dirs, names in os.walk(logs_root):
        dirs[:] = [d for d in dirs if d.lower() != "appdata" and not d.startswith(".") and d != "game"]
        if folder.count(os.sep) - base >= 4:
            dirs[:] = []
        found += [os.path.join(folder, n) for n in names if n.endswith(".log")]
    times = {}
    for path in sorted(found, key=os.path.getmtime):
        times.update(times_of_log(path))
    return times


def plan(list_file, times_file, max_files, target_sec, out):
    # PowerShell 5.1 writes its UTF-8 with a BOM.
    files = [l.strip().replace("\\", "/") for l in read(list_file).replace("\ufeff", "").splitlines() if l.strip()]
    files = [f[len("res://"):] if f.startswith("res://") else f for f in files]
    times = read_times(times_file)
    if not times and times_file:
        times = seed_times(os.path.dirname(os.path.abspath(times_file)))
        if times:
            write_times(times_file, times)
    known = sorted(times.values())
    guess = known[len(known) // 2] if known else UNKNOWN_SEC
    chunks, mine = [], []

    def close():
        if mine:
            sec = START_SEC + sum(times.get(f, guess) for f in mine)
            blind = any(f not in times for f in mine)
            timeout = TIMEOUT_MAX if blind else int(min(TIMEOUT_MAX, max(TIMEOUT_MIN, 3 * sec + 120)))
            chunks.append((sec, timeout, list(mine)))
            mine.clear()

    for test in files:
        sec = START_SEC + sum(times.get(f, guess) for f in mine + [test])
        if mine and (len(mine) >= max_files or sec > target_sec or len(",".join(mine + [test])) > CHUNK_CHARS):
            close()
        mine.append(test)
    close()
    width = len(str(len(chunks)))
    named = [("4-tests" if len(chunks) == 1 else "4-tests-%0*d" % (width, i + 1), c) for i, c in enumerate(chunks)]
    lines = ["CHUNK %s %.0f %d %s" % (name, sec, timeout, ",".join(part)) for name, (sec, timeout, part) in named]
    for line in lines:
        print(line)
    if out:
        os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)
        with open(out, "w", encoding="utf-8", newline="\n") as handle:
            handle.write("".join(l + "\n" for l in lines))
    print("PLAN %d files in %d chunks of at most %d files and ~%d s; about %.0f s of tests, %d of the files timed "
          "before (%s)" % (len(files), len(chunks), max_files, target_sec, sum(c[0] for c in chunks),
                           sum(1 for f in files if f in times), times_file or "no times file"))
    return 0


def read_plan(path):
    """chunk name -> its files, from a plan file (check.ps1 adds the halves of a timed-out chunk to it)."""
    out = {}
    if path and os.path.isfile(path):
        for line in read(path).replace("\ufeff", "").splitlines():
            parts = line.split(" ", 4)
            if len(parts) == 5 and parts[0] == "CHUNK":
                out[parts[1]] = parts[4].split(",")
    return out


def summary(logs, chunks):
    """The tests of all the chunks' logs in one place: counts, each red with its file, each hung test."""
    status, failure = {}, {}
    where, hung = {}, []
    for path in log_files(logs):
        if not path.endswith(".out.log") and not path.endswith(".err.log"):
            continue
        name = os.path.basename(path).rsplit(".", 2)[0]
        text = read(path).splitlines()
        last_run, has_results = None, False
        for line in text:
            found = RESULT.match(line)
            if found and (found.group(1) != "FAIL" or found.group(3) is not None):
                label = found.group(2)
                where.setdefault(label, name)
                if found.group(1) == "FAIL":
                    failure.setdefault(label, found.group(3))
                if status.get(label) != "FAIL":
                    status[label] = found.group(1)
            run = RUN.match(line)
            if run:
                last_run = run.group(1)
            has_results = has_results or bool(RUNNER_RESULTS.match(line))
        if path.endswith(".out.log") and not has_results:
            hung.append((name, last_run, times_of_log(path)))
    files_of = {}
    for files in chunks.values():
        files_of.update({os.path.basename(f): f for f in files})
    counts = [sum(1 for s in status.values() if s == kind) for kind in ("ok", "FAIL", "skip")]
    print("SUMMARY %d passed, %d failed, %d skipped, %d hung (%d logs)" % (
        counts[0], counts[1], counts[2], len(hung), len(set(where.values())) or len(hung)))
    for label in sorted(l for l, s in status.items() if s == "FAIL"):
        print("red   %s: %s  [%s, %s]" % (label, failure.get(label, ""), files_of.get(label.split("::")[0], "?"),
                                          where[label]))
    for name, label, done in hung:
        if label is None or label in status:
            print("HUNG  %s: the log ends with no Results line, no test running%s (a crash?)" % (
                name, "" if label is None else " - the last one, %s, had ended" % label))
            continue
        test_file = files_of.get(label.split("::")[0], label.split("::")[0])
        rest = [f for f in chunks.get(name, []) if f not in done and f != test_file]
        print("HUNG  %s  [%s, %s]%s" % (label, test_file, name, "; never ran after it: " + ",".join(rest)
                                       if rest else ""))
    return status


def record_times(times_file, logs):
    """The files' seconds of these logs into the times file, half the old and half the new (a loaded machine's
    measure moves it only half way)."""
    times = read_times(times_file)
    for path in log_files(logs):
        if path.endswith(".out.log"):
            for test, sec in times_of_log(path).items():
                times[test] = round(sec if test not in times else (times[test] + sec) / 2.0, 1)
    write_times(times_file, times)


def main(argv):
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    args = {"--root": os.path.dirname(os.path.dirname(os.path.abspath(__file__)))}
    command = argv[0] if argv else ""
    rest = argv[1:]
    for i in range(0, len(rest) - 1, 2):
        args[rest[i]] = rest[i + 1]
    if command == "select" and len(rest) % 2 == 0:
        return select(os.path.abspath(args["--root"]), args.get("--since", ""), args.get("--paths", ""))
    if command == "plan" and "--list" in args and len(rest) % 2 == 0:
        return plan(args["--list"], args.get("--times", ""), int(args.get("--files", 40)),
                    float(args.get("--seconds", 300)), args.get("--out", ""))
    if command == "results" and "--logs" in args and len(rest) % 2 == 0:
        return results(args["--logs"], args.get("--save", ""), args.get("--baseline", ""), args.get("--plan", ""),
                       args.get("--times", ""))
    print(__doc__)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
