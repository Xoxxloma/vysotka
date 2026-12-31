"""The house between the tiers, all its pictures by one command (docs/tasks/139_tower_between_tiers.md):

    .venv/Scripts/python.exe tools/art/tower/build.py            - renders in Blender (minutes), then the pictures
    .venv/Scripts/python.exe tools/art/tower/build.py tier_2     - only this render anew, then the pictures

Blender's renders lie in .logs/tower_art/render, the pictures and layers.json in game/art/tower. One render at a time,
below every other program; no window. After it: Godot's --import (the .import files keep their settings).
"""

import os
import subprocess
import sys

import places

HERE = os.path.dirname(os.path.abspath(__file__))
BLENDER = os.path.join(places.ROOT, ".tools", "blender", "blender.exe")
SAMPLES = 40
# Pixels a metre: the camera comes to 55 of a tier's metre on a full HD screen, 110 on a 4K one.
TIER_PPM = 72
RENDERS = {
    "facade": ("facade.py", 48, SAMPLES, "facade"),
    "windows": ("facade.py", 48, SAMPLES, "windows"),
    "roof": ("facade.py", 48, SAMPLES, "roof"),
    "ground": ("facade.py", 24, SAMPLES, "ground"),
}
RENDERS.update({"tier_" + t: ("tiers.py", t, TIER_PPM, SAMPLES) for t in places.TIERS})


def render(name):
    script, *arguments = RENDERS[name]
    made = os.path.join(places.WORK, "render", name + ("_off" if script == "tiers.py" else "") + ".png")
    if os.path.exists(made):
        os.remove(made)
    environment = dict(os.environ)
    for key in ("APPDATA", "TEMP", "TMP"):
        environment[key] = os.path.join(places.WORK, key.lower())
        os.makedirs(environment[key], exist_ok=True)
    command = [BLENDER, "-b", "--factory-startup", "--python-exit-code", "1", "-P", os.path.join(HERE, script), "--"]
    log = os.path.join(places.WORK, name + ".log")
    with open(log, "w", encoding="utf-8") as out:
        done = subprocess.run(command + [str(a) for a in arguments], stdout=out, stderr=out, env=environment)
    if done.returncode or not os.path.exists(made):
        sys.exit("%s: no picture, see %s" % (name, log))
    print("rendered", name, flush=True)


if __name__ == "__main__":
    os.makedirs(places.WORK, exist_ok=True)
    for wanted in sys.argv[1:] or RENDERS:
        render(wanted)
    subprocess.run([sys.executable, os.path.join(HERE, "bake.py")], check=True)
