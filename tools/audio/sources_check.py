"""Rules §13.1, §13.10: each sound file of the game (game/audio/sfx/<group>/<id>_<nn>.wav) recorded - a generated one
in assets/audio/SOURCES_47*.csv with its prompt and no copy of its bytes in assets/audio; any other a recording in
assets/audio/SOURCES.csv, CC0. Step 2d-sound-sources of tools/check.ps1 (a test reads no assets/, engineering §8.1).

    python -I tools/audio/sources_check.py [--root <project>]
Exit 1 with any miss; the last line «SOUND SOURCES <misses> misses of <files> files».
"""
import argparse
import csv
import os
import sys


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--root", default=os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
    root = os.path.abspath(parser.parse_args().root)
    audio = os.path.join(root, "assets", "audio")
    sfx = os.path.join(root, "game", "audio", "sfx")
    generated, recorded = {}, {}
    names = sorted(n for n in os.listdir(audio) if n.endswith(".csv"))
    misses = []
    if not any(n.startswith("SOURCES_47") for n in names):
        misses.append("assets/audio/SOURCES_47*.csv is not there")
    for name in names:
        with open(os.path.join(audio, name), encoding="utf-8", newline="") as f:
            rows = list(csv.reader(f))
        if not rows:
            continue
        head = rows[0]
        prompt = head.index("prompt") if "prompt" in head else -1
        license_ = head.index("license") if "license" in head else -1
        for row in rows[1:]:
            if not row or not row[0]:
                continue
            if name.startswith("SOURCES_47"):
                generated[row[0]] = row[prompt] if 0 <= prompt < len(row) else ""
            elif 0 <= license_ < len(row):
                recorded[row[0].removeprefix("assets/audio/")] = row[license_]
    files = 0
    for group in sorted(os.listdir(sfx)):
        folder = os.path.join(sfx, group)
        if not os.path.isdir(folder):
            continue
        for file in sorted(os.listdir(folder)):
            if not file.endswith(".wav"):
                continue
            files += 1
            rel = "%s/%s" % (group, file)
            if rel in generated:
                if not generated[rel]:
                    misses.append("%s: no prompt in SOURCES_47" % rel)
                copy = os.path.join(audio, group, file)
                if os.path.isfile(copy):
                    with open(copy, "rb") as a, open(os.path.join(folder, file), "rb") as b:
                        if a.read() == b.read():
                            misses.append("%s generated: its copy in assets/audio" % rel)
            elif rel not in recorded:
                misses.append("%s: not in SOURCES_47*.csv nor SOURCES.csv" % rel)
            elif not recorded[rel].startswith("CC0"):
                misses.append("%s: a recording not CC0 (%s)" % (rel, recorded[rel]))
    for miss in misses:
        print("MISS " + miss)
    print("SOUND SOURCES %d misses of %d files" % (len(misses), files))
    return 1 if misses else 0


if __name__ == "__main__":
    sys.exit(main())
