"""A scratch folder for the tools' tests: under the project's .logs (nothing outside the project), removed after."""
import os
import shutil
import stat
import sys
import tempfile

TOOLS = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
ROOT = os.path.dirname(TOOLS)


class Scratch:
    """with Scratch() as folder: a new empty folder in .logs/tools_tests, gone after the block."""

    def __enter__(self):
        base = os.path.join(ROOT, ".logs", "tools_tests")
        os.makedirs(base, exist_ok=True)
        self.folder = tempfile.mkdtemp(dir=base)
        return self.folder

    def __exit__(self, *exc):
        remove(self.folder)
        return False


def remove(folder):
    """Removes a folder with what git left read-only in it (a scratch repository's objects on Windows)."""
    def writable_then(func, path, _exc):
        os.chmod(path, stat.S_IWRITE)
        func(path)

    try:
        shutil.rmtree(folder, **{"onexc" if sys.version_info >= (3, 12) else "onerror": writable_then})
    except OSError:
        shutil.rmtree(folder, ignore_errors=True)


def plant(folder, name, text):
    """Writes a file (its folders made) with \\n line ends."""
    path = os.path.join(folder, name)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write(text)
    return path
