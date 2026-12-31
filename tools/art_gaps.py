"""What the game asks for that its game/ folder does not hold - the build's
check before the export (tools/build.ps1): a gap stops the build with its name.
Found on 8 Dec 2026: build task-28 went out with the fixer's model and its run
clip only in assets/ (the look's test let a model-less run pass).

On the files of a project folder (the shared one or a commit's worktree):
1. every res:// literal of the game's code, scenes and resources (game/tests
   and game/art_test out; templated paths with %s skipped) - its file there;
2. every model a look or a thing asks for (model_name, const MODEL) - a
   character's art/characters/<n>/fixed.glb or a prop's art/props/<n>/model.glb;
3. every kit item's prop (prop, alt, swap) - art/props/<n>/model.glb or flat.png;
4. every assets/characters/*/anims/mixamo/*.fbx whose name is a string of the
   game's code while no character in game/ has a clip of that name, and every
   assets/characters/<n>/fixed*.glb whose <n> is such a string while game/ has
   no art/characters/<n>/fixed.glb.
KNOWN: the gaps by design (stand-ins drawn as boxes), left out. NOT_CLIPS: the
code's strings that are named like a clip and are not one. The code is read
without its comments (the tech pass's T8: a clip named in a comment asks for
nothing).
    python tools/art_gaps.py [--root <project folder>]
Exit 0 with «ART GAPS 0», else 1 with a «GAP <kind> <what> <where>» line each.
"""
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from code_rules import code_lines  # noqa: E402

# Kit stand-ins with no model ever: KitItem draws their boxes (the roof's core's
# eye, the stage's drapery).
KNOWN = {("kit prop", "camera_eye"), ("kit prop", "drapery")}
# «jog»: the decree «Бег трусцой»'s id and its hits' tag (run/decree.gd JOG,
# run/decrees/jog.gd TAG) - not the hero's Mixamo «Jogging» (assets/.../jog.fbx).
NOT_CLIPS = {"jog"}
# «piano»: the role id (run/roles.gd PIANO, enemies/piano.gd ROLE) - assets/characters/piano is the pianist's source
# folder, the game's model is art/characters/pianist (its piano: pianist/piano.glb).
NOT_CHARACTERS = {"piano"}
CODE = (".gd", ".tscn", ".tres", ".gdshader", ".cfg")


def without_comments(path, text):
    """`text` with its comments cut: GDScript's `#` (not in a string), a scene's or a config's `;` lines,
    a shader's `//` and `/* */`."""
    if path.endswith(".gd"):
        return "\n".join(code for code, _in_string, _comment in code_lines(text))
    if path.endswith(".gdshader"):
        text = re.sub(r"/\*.*?\*/", "", text, flags=re.S)
        return "\n".join(line.split("//")[0] for line in text.split("\n"))
    return "\n".join("" if line.lstrip().startswith(";") else line for line in text.split("\n"))


def files_under(root, top):
    out = set()
    base = os.path.join(root, top)
    for folder, dirs, names in os.walk(base):
        dirs[:] = [d for d in dirs if d not in (".godot", ".import")]
        for name in names:
            out.add(os.path.relpath(os.path.join(folder, name), root).replace("\\", "/"))
    return out


def main(argv):
    root = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
    if "--root" in argv:
        root = os.path.abspath(argv[argv.index("--root") + 1])
    game = files_under(root, "game")
    assets = sorted(files_under(root, "assets"))
    code = sorted(p for p in game if p.endswith(CODE) and not p.startswith(("game/tests/", "game/art_test/")))
    texts = {}
    for path in code:
        with open(os.path.join(root, path), encoding="utf-8", errors="replace") as handle:
            texts[path] = without_comments(path, handle.read())
    literals = set()
    for body in texts.values():
        literals.update(re.findall(r'"([^"\n]{2,120})"', body))
    literals -= NOT_CLIPS
    gaps = []
    for path, body in texts.items():
        for res in set(re.findall(r'"(res://[^"%*\n]+)"', body)):
            rel = "game/" + res[len("res://"):]
            if rel.endswith("/"):
                if not any(t.startswith(rel) for t in game):
                    gaps.append(("res dir", res, path))
            elif rel not in game and not any(t.startswith(rel + "/") for t in game):
                gaps.append(("res", res, path))
        models = set(re.findall(r'model_name\s*:?=\s*&?"([a-z0-9_]+)"', body)) | set(re.findall(r'const MODEL\s*:?=\s*&?"([a-z0-9_]+)"', body))
        for name in models:
            # A family keeps its models a folder deeper: HoloPeople.DIR, art/characters/holo_people/<n>/fixed.glb.
            in_family = any(t.startswith("game/art/characters/") and t.endswith("/%s/fixed.glb" % name) for t in game)
            if "game/art/characters/%s/fixed.glb" % name not in game and "game/art/props/%s/model.glb" % name not in game \
                    and not in_family:
                gaps.append(("model", name, path))
        if path.startswith("game/rooms/kits/"):
            for name in set(re.findall(r'(?:prop|alt|swap) = "([a-z0-9_]+)"', body)):
                if "game/art/props/%s/model.glb" % name not in game and "game/art/props/%s/flat.png" % name not in game:
                    gaps.append(("kit prop", name, path))
    for asset in assets:
        m = re.match(r"assets/characters/([^/]+)/anims/mixamo/([^/]+)\.fbx$", asset)
        if m:
            stem = m.group(2)
            if stem in literals and not any(t.endswith("/anims/mixamo/%s.fbx" % stem) for t in game):
                gaps.append(("clip", asset, "named in code"))
            continue
        m = re.match(r"assets/characters/([^/]+)/fixed[^/]*\.glb$", asset)
        if m and m.group(1) in literals and m.group(1) not in NOT_CHARACTERS \
                and "game/art/characters/%s/fixed.glb" % m.group(1) not in game:
            gaps.append(("character", asset, "named in code"))
    shown = set()
    for kind, what, where in sorted(gaps):
        if (kind, what) in shown or (kind, what) in KNOWN:
            continue
        shown.add((kind, what))
        print("GAP %s %s %s" % (kind, what, where))
    print("ART GAPS %d (%d game files, %d of code, %d assets; known left out: %d)" % (len(shown), len(game), len(code), len(assets), len(KNOWN)))
    return 1 if shown else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
