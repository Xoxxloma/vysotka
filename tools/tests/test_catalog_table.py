"""tools/catalog_table.py --check (step 2c-catalog): an edit of a catalog table without the tests' copy is red.

    python tools/tests/test_catalog_table.py
"""
import os
import subprocess
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tool_dirs import ROOT, TOOLS, Scratch, plant  # noqa: E402 - beside this test

TOOL = os.path.join(TOOLS, "catalog_table.py")
CATALOG = "# Каталог\n\n## Улучшения\n\n| Название | Сила |\n| --- | --- |\n| «Кастет» | 1 ур.: +10% |\n\n" \
    "Карты шага 2: «Кастет». Дальше.\n\n## Стили\n\n- **Громила:** «Кастет».\n"


def tool(root, *args):
    run = subprocess.run([sys.executable, "-I", TOOL, "--root", root] + list(args),
                         capture_output=True, text=True, encoding="utf-8")
    return run.returncode, run.stdout + run.stderr


class CatalogCheck(unittest.TestCase):

    def test_the_project_s_copy_is_the_catalog_s(self):
        self.assertEqual(tool(ROOT, "--check"), (0, "CATALOG TABLE as docs/catalog.md\n"))

    def test_a_catalog_edit_alone_is_red_until_written(self):
        with Scratch() as root:
            plant(root, "docs/catalog.md", CATALOG)
            os.makedirs(os.path.join(root, "game", "tests", "qa"))
            self.assertEqual(tool(root)[0], 0, "written")
            self.assertEqual(tool(root, "--check")[0], 0, "the same")
            plant(root, "docs/catalog.md", CATALOG.replace("+10%", "+15%"))
            code, out = tool(root, "--check")
            self.assertEqual(code, 1, "the catalog edited alone: " + out)
            self.assertIn("CATALOG TABLE differs", out)
            self.assertEqual(tool(root)[0], 0, "written anew")
            with open(os.path.join(root, "game", "tests", "qa", "catalog_table.gd"), encoding="utf-8") as f:
                self.assertIn('"Кастет": ["1 ур.: +15%"]', f.read())
            self.assertEqual(tool(root, "--check")[0], 0, "and green")


if __name__ == "__main__":
    unittest.main()
