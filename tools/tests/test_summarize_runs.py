"""tools/summarize_runs.py: the health each tier was left with (rules §8в.17, R-1) - its table, per tier the median
and the runs that left it; a log before format 3 (one number) left out.

    python tools/tests/test_summarize_runs.py
"""
import json
import os
import subprocess
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tool_dirs import TOOLS, Scratch, plant  # noqa: E402 - beside this test

TOOL = os.path.join(TOOLS, "summarize_runs.py")


def run_log(hp_exit):
    return {"header": {"player_label": "a", "drum_enabled": True}, "rooms": [], "events": [],
            "result": {"outcome": "death", "level": 2, "room": 3}, "tier": {"hp_exit": hp_exit}}


class TierExits(unittest.TestCase):

    def test_the_health_each_tier_was_left_with(self):
        with Scratch() as folder:
            plant(folder, "run_1.json", json.dumps(run_log({"1": 60.0})))
            plant(folder, "run_2.json", json.dumps(run_log({"1": 40.0, "2": 20.0})))
            plant(folder, "run_3.json", json.dumps(run_log(-1.0)))
            run = subprocess.run([sys.executable, "-I", TOOL, folder], capture_output=True, text=True, encoding="utf-8")
        self.assertEqual(run.returncode, 0, "the tool ran: " + run.stdout + run.stderr)
        self.assertIn("## Здоровье на выходе с яруса", run.stdout)
        self.assertIn("| петля | a | 50.0 (2) | 20.0 (1) | — | — |", run.stdout,
                      "tier 1: the median of 60 and 40 over two runs; tier 2: one; the old log's number none")


if __name__ == "__main__":
    unittest.main()
