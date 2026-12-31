"""The shape of a commit, checked before HEAD moves (docs/engineering.md §9.6, .claude/rules/process.md):
  its subject - the first line of its message - is at most SUBJECT_MAX signs;
  with --rev: its only parent is --head (it was built on the fresh HEAD, not on one a neighbour has moved since);
  with --rev: its tree is not its parent's (no empty commit: a temporary index that took none of the paths).

    python tools/commit_shape.py --rev <commit> [--head <rev>] [--repo <git folder>]   tools\\precommit.ps1 -Commit
    python tools/commit_shape.py --file <the message's file>                         the commit-msg hook of git commit
Each problem a line «COMMIT SHAPE ERROR …»; the last line «COMMIT SHAPE ok (subject <n> signs)» or
«COMMIT SHAPE <n> errors»; exit 1 with any.
"""
import os
import subprocess
import sys

SUBJECT_MAX = 100


def subject_of(message):
    """The first line of a message that is neither blank nor git's comment (`# …` in the hook's file)."""
    for line in message.splitlines():
        if line.strip() and not line.startswith("#"):
            return line.strip()
    return ""


def subject_problems(message):
    subject = subject_of(message)
    if not subject:
        return ["the message has no subject"]
    if len(subject) > SUBJECT_MAX:
        return ["the subject is %d signs, over %d: say what changed in a line, the rest goes to the body - «%s…»" % (
            len(subject), SUBJECT_MAX, subject[:60])]
    return []


def git(repo, *args):
    done = subprocess.run(["git", "-C", repo] + list(args), capture_output=True)
    return done.returncode, done.stdout.decode("utf-8", errors="replace").strip()


def commit_problems(repo, rev, head=""):
    """The problems of the commit `rev` of the git folder `repo`; `head`: the commit it must stand on."""
    code, message = git(repo, "log", "-1", "--format=%B", rev)
    if code != 0:
        return ["no commit %s in %s" % (rev, repo)]
    out = subject_problems(message)
    parents = git(repo, "rev-list", "--parents", "-n", "1", rev)[1].split()[1:]
    if head:
        base = git(repo, "rev-parse", head)[1]
        if parents != [base]:
            out.append("its parent is %s, not %s (%s): build the commit on the fresh HEAD" % (
                ", ".join(p[:8] for p in parents) or "none", head, base[:8]))
    if len(parents) == 1 and git(repo, "rev-parse", rev + "^{tree}")[1] == git(repo, "rev-parse", parents[0] + "^{tree}")[1]:
        out.append("an empty commit: its tree is its parent's - the temporary index took none of the paths")
    return out


def option(argv, name):
    return next((argv[i + 1] for i, arg in enumerate(argv[:-1]) if arg == name), "")


def main(argv):
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(errors="replace")  # a subject may hold a sign the console's code page has not
    repo = os.path.abspath(option(argv, "--repo") or os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
    if option(argv, "--file"):
        with open(option(argv, "--file"), encoding="utf-8", errors="replace") as handle:
            message = handle.read()
        problems = subject_problems(message)
    elif option(argv, "--rev"):
        problems = commit_problems(repo, option(argv, "--rev"), option(argv, "--head"))
        message = git(repo, "log", "-1", "--format=%B", option(argv, "--rev"))[1]
    else:
        print(__doc__)
        return 2
    for problem in problems:
        print("COMMIT SHAPE ERROR " + problem)
    if problems:
        print("COMMIT SHAPE %d errors" % len(problems))
        return 1
    print("COMMIT SHAPE ok (subject %d signs)" % len(subject_of(message)))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
