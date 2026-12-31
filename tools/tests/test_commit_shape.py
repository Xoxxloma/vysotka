"""tools/commit_shape.py: a commit's subject at most 100 signs, the commit on HEAD, no empty commit
(docs/engineering.md §9.6): a planted fault is caught, the legal form is not.

    python tools/tests/test_commit_shape.py
"""
import contextlib
import io
import os
import subprocess
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tool_dirs import TOOLS, Scratch, plant  # noqa: E402 - beside this test

sys.path.insert(0, TOOLS)
import commit_shape  # noqa: E402

ENV = dict(os.environ, GIT_AUTHOR_NAME="t", GIT_AUTHOR_EMAIL="t@t", GIT_COMMITTER_NAME="t", GIT_COMMITTER_EMAIL="t@t")


def git(root, *args):
    return subprocess.run(["git", "-C", root] + list(args), env=ENV, check=True, capture_output=True,
                          text=True, encoding="utf-8").stdout.strip()


def commit(root, name, text, message, parent=""):
    """A commit made the team's way (write-tree, commit-tree): the file `name` with `text` over the index."""
    plant(root, name, text)
    git(root, "add", "--", name)
    return git(root, "commit-tree", git(root, "write-tree"), "-m", message, *(["-p", parent] if parent else []))


class Subject(unittest.TestCase):
    def test_a_hundred_signs_pass_and_one_more_does_not(self):
        self.assertEqual(commit_shape.subject_problems("x" * 100 + "\n\nthe body may be as long as it needs " + "y" * 200), [])
        self.assertEqual(len(commit_shape.subject_problems("x" * 101)), 1)

    def test_signs_are_counted_not_bytes(self):
        self.assertEqual(commit_shape.subject_problems("ж" * 100), [])
        self.assertEqual(len(commit_shape.subject_problems("ж" * 101)), 1)

    def test_the_hooks_file_skips_gits_comments_and_blank_lines(self):
        text = "\n# Please enter the commit message for your changes. " + "z" * 120 + "\nTask 1: a short subject\n\nbody\n"
        self.assertEqual(commit_shape.subject_of(text), "Task 1: a short subject")
        self.assertEqual(commit_shape.subject_problems("\n# only a comment\n"), ["the message has no subject"])

    def test_the_hooks_run_exits_1_on_a_long_subject(self):
        with Scratch() as folder, contextlib.redirect_stdout(io.StringIO()) as printed:
            long = plant(folder, "long.txt", "Task 1: " + "a long subject " * 10 + "\n")
            short = plant(folder, "short.txt", "Task 1: a short subject\n")
            self.assertEqual(commit_shape.main(["--file", long]), 1)
            self.assertEqual(commit_shape.main(["--file", short]), 0)
        self.assertIn("COMMIT SHAPE 1 errors", printed.getvalue())
        self.assertIn("COMMIT SHAPE ok (subject 23 signs)", printed.getvalue())


class Commit(unittest.TestCase):
    def test_a_commit_on_head_with_a_change_and_a_short_subject_passes(self):
        with Scratch() as root:
            git(root, "init", "-q")
            head = commit(root, "a.txt", "one\n", "Task 1: one")
            new = commit(root, "a.txt", "two\n", "Task 1: two", head)
            self.assertEqual(commit_shape.commit_problems(root, new, head), [])
        self.assertFalse(os.path.exists(root), "the scratch repository is gone with its read-only objects")

    def test_an_empty_commit_is_caught(self):
        with Scratch() as root:
            git(root, "init", "-q")
            head = commit(root, "a.txt", "one\n", "Task 1: one")
            empty = git(root, "commit-tree", git(root, "rev-parse", head + "^{tree}"), "-m", "Task 1: nothing", "-p", head)
            problems = commit_shape.commit_problems(root, empty, head)
        self.assertEqual(len(problems), 1)
        self.assertIn("an empty commit", problems[0])

    def test_a_commit_on_an_old_head_is_caught(self):
        with Scratch() as root:
            git(root, "init", "-q")
            old = commit(root, "a.txt", "one\n", "Task 1: one")
            head = commit(root, "a.txt", "two\n", "Task 1: a neighbour moved HEAD", old)
            late = commit(root, "b.txt", "mine\n", "Task 1: built before the neighbour's", old)
            problems = commit_shape.commit_problems(root, late, head)
        self.assertEqual(len(problems), 1)
        self.assertIn("build the commit on the fresh HEAD", problems[0])

    def test_a_long_subject_of_a_commit_is_caught(self):
        with Scratch() as root:
            git(root, "init", "-q")
            head = commit(root, "a.txt", "one\n", "Task 1: one")
            new = commit(root, "a.txt", "two\n", "Task 1: " + "ж" * 100 + "\n\nbody", head)
            problems = commit_shape.commit_problems(root, new, head)
        self.assertEqual(len(problems), 1)
        self.assertIn("108 signs, over 100", problems[0])


if __name__ == "__main__":
    unittest.main()
