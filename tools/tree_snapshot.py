"""The scripts, scenes and lists of one commit (or tree) in a folder, without the assets: what tools/code_rules.py
reads. tools/precommit.ps1 checks a change of a ceilings list on the commit's own tree with it, not on the shared
working tree with another's unfinished work (task 112).

    python tools/tree_snapshot.py <commit-or-tree> <folder>
"""
import os
import re
import subprocess
import sys
import tempfile

WANT = re.compile(r"^(tools/|docs/|game/.*\.(gd|tscn|tres|uid|txt|csv|json|cfg|godot)$)")


def snapshot(root, rev, folder):
    """Writes the wanted files of `rev` under `folder`; returns how many."""
    fd, index = tempfile.mkstemp(prefix="snapshot-", suffix=".index")
    os.close(fd)
    os.remove(index)
    env = dict(os.environ, GIT_INDEX_FILE=index)
    try:
        subprocess.run(["git", "-C", root, "read-tree", rev], env=env, check=True)
        names = subprocess.run(["git", "-C", root, "-c", "core.quotepath=off", "ls-files", "-z", "--", "game", "tools",
                                "docs"], env=env, check=True, capture_output=True).stdout.decode("utf-8").split("\0")
        wanted = [n for n in names if n and WANT.match(n)]
        prefix = os.path.abspath(folder).replace("\\", "/").rstrip("/") + "/"
        subprocess.run(["git", "-C", root, "checkout-index", "-z", "--stdin", "--prefix=" + prefix], env=env,
                       input="\0".join(wanted).encode("utf-8"), check=True)
        return len(wanted)
    finally:
        if os.path.exists(index):
            os.remove(index)


if __name__ == "__main__":
    here = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    count = snapshot(here, sys.argv[1], sys.argv[2])
    print("SNAPSHOT %d files of %s in %s" % (count, sys.argv[1], sys.argv[2]))
