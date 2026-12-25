"""Sets the import of the 3D world's pictures (docs/engineering.md s11.5): compressed for the video card in high
quality, with mipmaps; the props' and the characters' 1024 at most but for the folders of tools/texture_full.txt -
what tools/code_rules.py's texture-raw asks. The pictures themselves are not touched; Godot imports the changed ones
anew at its next --import.

    python tools/art/texture_import.py [--root <project>]
"""
import os
import re
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import code_rules  # noqa: E402 - in tools/, beside this folder


def fix(root):
    """The .import files changed."""
    changed = []
    for rel, lacks in code_rules.raw_textures(root):
        path = os.path.join(root, *rel.split("/"))
        with open(path, encoding="utf-8", newline="") as file:
            text = file.read()
        for key, value in lacks:
            text = re.sub(r"(?m)^%s=[^\r\n]*" % re.escape(key), "%s=%s" % (key, value), text)
        with open(path, "w", encoding="utf-8", newline="") as file:
            file.write(text)
        changed.append(rel)
    return changed


if __name__ == "__main__":
    at = os.path.abspath(sys.argv[sys.argv.index("--root") + 1]) if "--root" in sys.argv else os.path.abspath(
        os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
    for name in fix(at):
        print(name)
