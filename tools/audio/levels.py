"""Task 48.2 (the lead; rules 13.4): each sound's default level by its class.

The generated files were all set to a peak of -1 dBFS, so a click, a step and a
blast came out about as loud. Here every id's files are measured - the loudest
400 ms, K-weighted as in LUFS (BS.1770's momentary loudness), a file shorter than
400 ms padded with silence, the mean over its variants - and given the correction
to its class's target: the default of its `sfx/<id>` knob (linear), F1 still
moves it.

    python tools/audio/levels.py [--root <dir with game/>] [--write] [--csv <file>]

Prints the table (id, class, measured, correction, the old and the new level);
--write writes game/audio/sfx_levels.gd (generated: LEVELS, WARNINGS and the rest). The classes' targets
are the lead's (docs/tasks/48_playtest_task48.md 48.2). The ambience's loops
(amb_*) are not here: their level is the ambience's knobs (audio/amb_*_db).
"""
from __future__ import annotations

import argparse
import math
import re
import sys
import wave
from pathlib import Path

import numpy as np
import soundfile
from scipy.signal import lfilter, resample_poly, stft

# The lead's targets, LUFS-like (momentary max).
TARGETS = {
    "big": -16.0,      # blasts, the bosses' blows and voices, a blow on the hero
    "shots": -15.0,    # the drum's shots (SfxPlayer.SHOTS): the loudest thing the hero does, as heard no louder than a warning
    "blows": -19.0,    # the hero's and the enemies' blows, deaths
    "windups": -25.0,  # the common windups, throws, whooshes
    "warnings": -19.0, # a dangerous blow's windup, a falling thing's warning
    "things": -23.0,   # what breaks and what hurts in the room
    "ui": -26.0,       # the interface, pick-ups, the room's notices
    "clicks": -30.0,   # the drum's clicks (charge, spin) and the marks
    "steps": -31.0,    # steps
    "loops": -24.0,    # a looped thing burning, humming, an aura
}
# The lead's own targets for some (11 Dec): the creep's lunge a whoosh (the corps de ballet's too), its windup the
# most frequent windup; the clicks that came out louder; the signals that matter.
OWN = {
    # The drum's stages against each other: «Синтез»'s throw, pull and blast (each over the last), «Керогаз»'s pool,
    # what tells that a module's time is out.
    "synth_throw": -16.0, "synth_shot": -13.5, "synth_blast": -11.5, "arson_fire": -20.0, "decoy_end": -20.0,
    "slowtime_end": -20.0,
    # The chambers past their shots: over a fist, under a shot; the beam that stands is the shot itself, held.
    "wave_echo": -17.0, "kinetic_wave": -17.0, "lunge_lane": -18.0, "rail_hum_loop": -18.0,
    # Tier 4's long brass and bell: as loud as the others by the whole of the sound.
    "trumpet_windup": -20.0, "trumpet_blast": -21.0, "trumpet_death": -21.0, "bell_forte": -21.0,
    # Small moments of the fight that are no blow; the Conductor's: his tap, his hop, what is under his blows.
    "enemy_stun": -25.0, "creep_broken": -25.0, "metal_knock": -25.0, "creep_feint": -27.0, "corps_feint": -27.0,
    "shock_plan": -30.0, "shooter_reload": -26.0, "welder_cutout": -22.0, "fixer_cut": -22.0, "fused_regroup": -25.0,
    "chunk_crumble": -25.0, "brigade_break": -22.0, "door_locked": -26.0, "hero_knocked": -22.0,
    "conductor_tap": -19.0, "conductor_hop": -27.0, "conductor_cadence": -19.0,
    "conductor_fall": -19.0, "conductor_rise": -22.0, "conductor_bow": -26.0,
    # Tier 3's office: what comes often or is no blow under the blows; the clerk's windup the most frequent there.
    "clerk_lunge": -25.0, "clerk_feint": -27.0, "courier_run": -25.0, "courier_wall": -21.0,
    "nomen_skid": -21.0, "typist_key": -23.0, "typist_ribbon": -26.0, "letter_hit": -19.0, "copier_copy": -22.0, "copier_cut": -21.0,
    "chief_folders": -21.0, "folder_hit": -19.0, "chief_reprimand": -21.0, "chief_seize": -19.0, "files_fall": -19.0, "office_call": -23.0,
    "kadr_sheets": -21.0, "kadr_sheet_hit": -19.0, "kadr_ring": -19.0, "kadr_seal": -19.0, "kadr_glass_hit": -22.0,
    "kadr_glass_down": -21.0, "kadr_glass_up": -21.0, "kadr_page": -18.0,
    "conductor_applause": -22.0, "conductor_baton_out": -19.0, "conductor_last_baton": -19.0,
    "host_applause": -22.0, "host_silence": -26.0, "smoke_lit": -26.0, "nozzle_boost": -22.0,
    "creep_lunge": -25.0, "corps_lunge": -25.0, "fist_swing": -29.0, "finisher_hit": -17.0, "creep_windup": -23.0, "corps_windup": -20.0, "trap_warn": -17.0, "clerk_windup": -23.0, "charge_tick": -34.0, "dash_appear": -34.0,
    "hero_heal": -22.0, "psy_threshold": -20.0, "rest_sigh": -26.0, "whistle": -16.0, "keys_flight": -20.0,
}
# A dangerous blow's windup and a falling thing's warning by their names' ends (with EnemySfx.WINDUP_OF's keys; the
# crowd's COMMON_WINDUPS and the SMALL are none): the list the game reads, WARNINGS of the generated file.
WARNING_ENDS = ("_windup", "_aim", "_warn")
# Task 49.P1 (the author: «эффекты боя чуть тише»; the lead): the fight's sounds -
# these classes (blows, deaths, the drum, windups, telegraphs, steps, the fight's
# loops), not the interface's (its folder) nor the freight lift going by (the
# place's); SfxPlayer plays them `audio/fight_db` under their level (FIGHT).
FIGHT_CLASSES = {"big", "shots", "blows", "windups", "things", "steps", "loops", "clicks"}
NOT_FIGHT = {"lift_hum", "lift_pass", "lift_thud", "door_locked"}
# Task 49.P1: the cues the music dips under (MusicDirector, music/hurt_duck_db) - their
# loudest 100 ms (CUE_PEAK) against each track's loud tenth (MUSIC_LOUD).
CUES = {"hurt": "hero"}
# The cue's own band (CUE_BAND): the third octaves its loudest 100 ms and a track's loud tenth are compared in - the
# best one's excess is how far the cue stands out of the track with no dip at all (its worst variant).
BAND_RATE = 48000
BANDS = [80.0 * 2.0 ** (step / 3.0) for step in range(24)]
# Task 52 (a tier's fight variants): a track is levelled by its integrated loudness
# while its loud tenth (MUSIC_LOUD) stands no more than this over it - a sparse,
# punchy one (tier1_fight_synth: 5.4) by its loud tenth less this, or its hits would
# stand over the fight's loud part the cues are set against (hurt, rules 13.4). The
# tracks before the task: 3.6 at most (tier1_fight), none moved.
MUSIC_CREST_MAX = 3.7
# The ambience's loops: each brought to this (integrated) before audio/amb_*_db.
AMBIENCE_TARGET = -20.0
# A correction past these is a file to look at, not a level to set.
BOOST_MAX = 6.0
CUT_MAX = -40.0
WINDOW_SEC = 0.4
HOP_SEC = 0.1

ROW = re.compile(r'^\s*&"(\w+)":\s*\[(.*)\],?\s*(#.*)?$')


def table(path: Path, name: str) -> dict[str, list[str]]:
    """The rows of the const `name` dictionary in a GDScript file: id -> its fields."""
    text = path.read_text(encoding="utf-8")
    start = text.index("const %s" % name)
    body = text[start:text.index("\n}", start)]
    out: dict[str, list[str]] = {}
    for line in body.splitlines()[1:]:
        found = ROW.match(line)
        if found:
            out[found.group(1)] = [part.strip() for part in found.group(2).split(",")]
    return out


def names(path: Path, name: str) -> list[str]:
    """The ids of a const array or of a dictionary's keys and values."""
    text = path.read_text(encoding="utf-8")
    # Past the "=": the type's own brackets (Array[StringName]) are no end of it.
    start = text.index("=", text.index("const %s" % name))
    end = text.index("]" if text[start + 1:].strip().startswith("[") else "}", start)
    return re.findall(r'&"(\w+)"', text[start:end])


def k_filter(rate: int) -> tuple[tuple[np.ndarray, np.ndarray], tuple[np.ndarray, np.ndarray]]:
    """BS.1770's K-weighting at `rate` (pyloudnorm's design)."""
    gain, q, fc = 3.99984385397, 0.7071752369554193, 1681.9744509555319
    a_ = 10 ** (gain / 40.0)
    w0 = 2 * math.pi * fc / rate
    alpha = math.sin(w0) / (2 * q)
    cos = math.cos(w0)
    shelf_b = np.array([a_ * ((a_ + 1) + (a_ - 1) * cos + 2 * math.sqrt(a_) * alpha),
                        -2 * a_ * ((a_ - 1) + (a_ + 1) * cos),
                        a_ * ((a_ + 1) + (a_ - 1) * cos - 2 * math.sqrt(a_) * alpha)])
    shelf_a = np.array([(a_ + 1) - (a_ - 1) * cos + 2 * math.sqrt(a_) * alpha,
                        2 * ((a_ - 1) - (a_ + 1) * cos),
                        (a_ + 1) - (a_ - 1) * cos - 2 * math.sqrt(a_) * alpha])
    q, fc = 0.5003270373253953, 38.13547087613982
    w0 = 2 * math.pi * fc / rate
    alpha = math.sin(w0) / (2 * q)
    cos = math.cos(w0)
    pass_b = np.array([(1 + cos) / 2, -(1 + cos), (1 + cos) / 2])
    pass_a = np.array([1 + alpha, -2 * cos, 1 - alpha])
    return (shelf_b / shelf_a[0], shelf_a / shelf_a[0]), (pass_b / pass_a[0], pass_a / pass_a[0])


def loudness(path: Path) -> float:
    """The file's loudest 400 ms, LUFS-like (K-weighted mean square, -0.691 dB)."""
    with wave.open(str(path)) as source:
        rate, width, channels = source.getframerate(), source.getsampwidth(), source.getnchannels()
        raw = source.readframes(source.getnframes())
    kinds = {1: np.uint8, 2: np.int16, 4: np.int32}
    samples = np.frombuffer(raw, dtype=kinds[width]).astype(np.float64)
    if width == 1:
        samples = (samples - 128.0) / 128.0
    else:
        samples /= float(2 ** (8 * width - 1))
    samples = samples.reshape(-1, channels)
    shelf, high = k_filter(rate)
    weighted = lfilter(high[0], high[1], lfilter(shelf[0], shelf[1], samples, axis=0), axis=0)
    window = int(WINDOW_SEC * rate)
    hop = int(HOP_SEC * rate)
    if weighted.shape[0] < window:
        weighted = np.vstack([weighted, np.zeros((window - weighted.shape[0], channels))])
    power = (weighted ** 2).sum(axis=1)
    sums = np.concatenate([[0.0], np.cumsum(power)])
    starts = np.arange(0, weighted.shape[0] - window + 1, hop)
    loudest = max(float(sums[s + window] - sums[s]) / window for s in starts)
    return -0.691 + 10.0 * math.log10(max(loudest, 1e-12))


def integrated(path: Path) -> float:
    """The file's integrated loudness (BS.1770: 400 ms blocks, gated at -70 and -10)."""
    data, rate = soundfile.read(str(path), always_2d=True)
    shelf, high = k_filter(rate)
    weighted = lfilter(high[0], high[1], lfilter(shelf[0], shelf[1], data, axis=0), axis=0)
    window, hop = int(WINDOW_SEC * rate), int(HOP_SEC * rate)
    power = (weighted ** 2).sum(axis=1)
    sums = np.concatenate([[0.0], np.cumsum(power)])
    blocks = np.array([(sums[s + window] - sums[s]) / window for s in range(0, max(len(power) - window, 0) + 1, hop)])
    blocks = blocks[-0.691 + 10 * np.log10(np.maximum(blocks, 1e-12)) > -70.0]
    if blocks.size == 0:
        return -70.0
    relative = -0.691 + 10 * math.log10(blocks.mean()) - 10.0
    kept = blocks[-0.691 + 10 * np.log10(blocks) > relative]
    return -0.691 + 10 * math.log10(kept.mean())


def short_blocks(path: Path, seconds: float = 0.1) -> np.ndarray:
    """Task 49.P1: the file's K-weighted loudness (LUFS-like) in `seconds` blocks, a
    quarter of a block apart (WAV or MP3)."""
    data, rate = soundfile.read(str(path), always_2d=True)
    shelf, high = k_filter(rate)
    weighted = lfilter(high[0], high[1], lfilter(shelf[0], shelf[1], data, axis=0), axis=0)
    window = int(seconds * rate)
    hop = max(window // 4, 1)
    if weighted.shape[0] < window:
        weighted = np.vstack([weighted, np.zeros((window - weighted.shape[0], weighted.shape[1]))])
    power = (weighted ** 2).sum(axis=1)
    sums = np.concatenate([[0.0], np.cumsum(power)])
    blocks = np.array([(sums[s + window] - sums[s]) / window for s in range(0, len(power) - window + 1, hop)])
    return -0.691 + 10.0 * np.log10(np.maximum(blocks, 1e-12))


def banded(path: Path, seconds: float = 0.1) -> np.ndarray:
    """The file's power in each of BANDS, `seconds` long blocks: bands x blocks (WAV or MP3)."""
    data, rate = soundfile.read(str(path), always_2d=True)
    if rate != BAND_RATE:
        data = resample_poly(data, BAND_RATE, rate, axis=0)
    hop = 512
    if data.shape[0] < 2 * seconds * BAND_RATE:
        data = np.vstack([data, np.zeros((int(2 * seconds * BAND_RATE) - data.shape[0], data.shape[1]))])
    count = max(int(seconds * BAND_RATE / hop), 1)
    out = 0.0
    for channel in range(data.shape[1]):
        freqs, _times, spectrum = stft(data[:, channel], BAND_RATE, nperseg=4 * hop, noverlap=3 * hop, nfft=16 * hop)
        power = np.abs(spectrum) ** 2
        rows = np.array([power[(freqs >= low) & (freqs < high)].sum(axis=0) for low, high in zip(BANDS, BANDS[1:])])
        sums = np.cumsum(np.pad(rows, ((0, 0), (1, 0))), axis=1)
        out = out + (sums[:, count:] - sums[:, :-count]) / count
    return out


def folded(entries, width: int = 112) -> list[str]:
    """A table's entries, as many to a line as `width` holds: a row an id kept the file over the size rule."""
    out: list[str] = []
    for entry in entries:
        if out and len(out[-1]) + len(entry) < width:
            out[-1] += " " + entry
        else:
            out.append("\t" + entry)
    return out


def classify(sound: str, row_group: str, groups: dict[str, set[str]]) -> tuple[str, bool]:
    """Its class and whether that was a judgement call (shown to the lead)."""
    if sound.startswith("step_") or sound in ("brute_step", "piano_step", "conductor_step", "wet_steps"):
        return "steps", False
    if sound in groups["clicks"]:
        return "clicks", False
    if row_group == "marks" or sound == "spawn_mark":
        return "clicks", sound not in groups["enemy_marks"] and sound != "spawn_mark"
    if row_group == "loops":
        return "loops", True
    if sound in groups["shots"]:
        return "shots", False
    # A dangerous windup warns, a boss's too (EnemySfx.is_warning): as loud as a blow, not under the fight's shift.
    if sound in groups["warnings"]:
        return "warnings", False
    if sound in groups["windups"] or sound.endswith(("_windup", "_aim", "_wick", "_warn")):
        return "windups", sound in groups["windups_disputed"]
    if sound in groups["big"] or "blast" in sound or row_group == "bosses":
        return "big", row_group == "bosses" and sound in groups["boss_soft"]
    if sound in groups["ui"]:
        return "ui", sound in groups["ui_disputed"]
    if row_group == "things":
        return "things", False
    if row_group in ("blows", "deaths") or sound in groups["blows"] or sound.endswith(("_shot", "_cast", "_hit", "_death")):
        return "blows", sound in groups["blows_disputed"]
    return "blows", True


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--root", default=str(Path(__file__).resolve().parents[2]))
    parser.add_argument("--write", action="store_true")
    parser.add_argument("--csv", default="")
    args = parser.parse_args()
    game = Path(args.root) / "game"
    audio = game / "audio"
    player = audio / "sfx_player.gd"
    more = audio / "more_sfx.gd"
    enemy = audio / "enemy_sfx.gd"
    rows: dict[str, tuple[str, str, float, str]] = {}  # id -> folder, stem, level, group
    group_of = dict(re.findall(r'&"(\w+)": &"(\w+)"', player.read_text(encoding="utf-8").split("const GROUP_OF")[1].split("}")[0]))
    for sound, fields in table(player, "SOUNDS").items():
        rows[sound] = (fields[0].strip('"'), sound, float(fields[3]), group_of.get(sound, ""))
    for sound, fields in table(more, "SOUNDS").items():
        rows[sound] = (fields[0].strip('"'), sound, float(fields[3]), fields[4].strip('&"'))
    enemy_groups = {"MARKS": "marks", "BLOWS": "blows", "DEATHS": "deaths", "BOSSES": "bosses", "LOOPS": "loops"}
    for sound, fields in table(enemy, "SOUNDS").items():
        stem = fields[4].strip('"') or sound
        # A borrowed file (the Host's copy: the hero's) lies in its owner's folder.
        folder = rows[stem][0] if stem in rows else "enemies"
        rows[sound] = (folder, stem, float(fields[2]), enemy_groups.get(fields[3], fields[3]))
    windup_of = names(enemy, "WINDUP_OF")[0::2]
    common = set(names(enemy, "COMMON_WINDUPS")) | set(names(enemy, "SMALL"))
    warnings = (set(windup_of) | {s for s in rows if s.endswith(WARNING_ENDS)}) - common
    groups = {
        "clicks": {"charge_tick", "q_spin", "drum_ready", "cursed_next", "misfire", "aim_open", "drum_denied",
                   "board_tick", "five_year_stack", "card_hover", "menu_move"},
        "enemy_marks": {s for s, r in rows.items() if r[3] == "marks" and r[0] == "enemies"},
        "big": {"hurt", "hero_death", "hero_fall", "hero_seized", "hero_knocked",
                                                  "psy_breakdown", "brute_armor_break"},
        "warnings": warnings,
        "boss_soft": {"whistle", "keys_flight", "boss_step"},
        "windups": set(windup_of) | {"fist_swing", "copy_swing", "dash", "dash_appear", "grab", "throw", "grab_refused",
                                     "shooter_aim", "bottle_wick", "loader_aim", "strike_broken", "slowtime_end"},
        "windups_disputed": {"fist_swing", "dash", "dash_appear", "strike_broken", "slowtime_end"},
        "ui": {s for s, r in rows.items() if r[0] == "ui"} | {"casing_absorb", "room_clear", "door_wood",
                                                            "door_stairs", "vent_grate", "decree_on", "wave_start",
                                                            "hero_heal", "rest_sigh", "screen_block",
                                                            "psy_threshold", "neverov_armed", "plan_full"},
        "ui_disputed": {"room_clear", "wave_start", "decree_on", "hero_heal", "rest_sigh", "psy_threshold",
                        "door_wood", "door_stairs", "vent_grate", "screen_block", "neverov_armed", "plan_full"},
        "blows": {"fist_hit", "finisher_hit", "strike_uncharged", "hero_stun", "counter_stun"},
        "shots": set(names(player, "SHOTS")),
        "blows_disputed": {"hero_stun", "counter_stun"},
    }
    out = []
    fight: list[str] = []
    for sound in sorted(rows):
        folder, stem, old, row_group = rows[sound]
        files = sorted((audio / "sfx" / folder).glob("%s_0[1-6].wav" % stem))
        if not files:
            continue
        if folder == "ambience":
            measured = sum(integrated(f) for f in files) / len(files)
            kind, disputed, target = "ambience", False, AMBIENCE_TARGET
        else:
            measured = sum(loudness(f) for f in files) / len(files)
            kind, disputed = classify(sound, row_group, groups)
            target = OWN.get(sound, TARGETS[kind])
            # A boss's big blow: one at a time, at its level.
            if kind in FIGHT_CLASSES and not (kind == "big" and row_group == "bosses") and folder != "ui" and sound not in NOT_FIGHT:
                fight.append(sound)
            kind = "own" if sound in OWN else kind
        correction = target - measured
        flag = ""
        if correction > BOOST_MAX or correction < CUT_MAX:
            flag = "FILE?"
            correction = max(min(correction, BOOST_MAX), CUT_MAX)
        old_db = 20.0 * math.log10(max(old, 1e-6))
        out.append((sound, kind, disputed, len(files), measured, old_db, correction, flag, target))
    print("%-24s %-8s %2s %3s %8s %8s %8s %8s %s" % ("id", "class", "?", "n", "loud", "old_db", "new_db", "heard", "flag"))
    for sound, kind, disputed, count, measured, old_db, new_db, flag, _target in out:
        print("%-24s %-8s %2s %3d %8.1f %8.1f %8.1f %8.1f %s" % (
            sound, kind, "?" if disputed else "", count, measured, old_db, new_db, measured + new_db, flag))
    if args.csv:
        with open(args.csv, "w", encoding="utf-8", newline="") as sheet:
            sheet.write("id,class,disputed,files,loudness,old_db,old_heard,new_db,new_heard,flag\n")
            for sound, kind, disputed, count, measured, old_db, new_db, flag, _target in out:
                sheet.write("%s,%s,%d,%d,%.1f,%.1f,%.1f,%.1f,%.1f,%s\n" % (
                    sound, kind, disputed, count, measured, old_db, measured + old_db, new_db, measured + new_db, flag))
    tracks = sorted(path for path in (audio / "music").iterdir() if path.suffix in (".mp3", ".ogg"))
    music = {path.stem: integrated(path) for path in tracks}
    music_loud = {path.stem: float(np.percentile(short_blocks(path), 90)) for path in tracks}
    for name, value in music.items():
        levelled = max(value, music_loud[name] - MUSIC_CREST_MAX)
        print("music %-22s %6.1f  loud tenth (100 ms) %6.1f%s" % (
            name, value, music_loud[name], "  levelled by the loud tenth: %.1f" % levelled if levelled > value else ""))
        music[name] = levelled
    cue_peak = {}
    for cue, folder in CUES.items():
        files = sorted((audio / "sfx" / folder).glob("%s_0[1-6].wav" % cue))
        if files:
            cue_peak[cue] = sum(float(short_blocks(f).max()) for f in files) / len(files)
            print("cue %-24s loudest 100 ms %6.1f" % (cue, cue_peak[cue]))
    cue_band = {}
    cues = [banded(f).max(axis=1) for cue, folder in CUES.items() for f in sorted((audio / "sfx" / folder).glob("%s_0[1-6].wav" % cue))]
    for path in tracks if cues else []:
        loud = np.percentile(banded(path), 90, axis=1)
        cue_band[path.stem] = min(float((10.0 * np.log10(cue / np.maximum(loud, 1e-12))).max()) for cue in cues)
        print("music %-22s hurt's own band over its loud tenth, both as filed: %5.1f" % (path.stem, cue_band[path.stem]))
    if args.write:
        lines = [
            "## Generated by tools/audio/levels.py (§13.4) - do not edit by hand; rerun it after new files. LEVELS: each sound's",
            "## `sfx/<id>` default, its loudest 400 ms brought to its class's TARGET; MUSIC_LUFS / MUSIC_LOUD: a track's integrated",
            "## loudness / loud tenth; FIGHT: sounds played `audio/fight_db` under; CUE_PEAK: a cue's loudest 100 ms (music dips);",
            "## CUE_BAND: how far hurt's loudest 100 ms stands over a track's loud tenth in its best third octave, both as filed;",
            "## WARNINGS: the dangerous blows' windups and the falling things' warnings (EnemySfx.is_warning).",
            "extends RefCounted",
            "",
            "const LEVELS: Dictionary[StringName, float] = {",
        ]
        for sound, _kind, _disputed, _count, _measured, _old_db, new_db, _flag, _target in out:
            lines.append('\t&"%s": %.3f,' % (sound, 10.0 ** (new_db / 20.0)))
        lines.append("}")
        lines.append("const TARGET: Dictionary[StringName, float] = {")
        lines += folded('&"%s": %.1f,' % (row[0], row[8]) for row in out)
        lines.append("}")
        lines.append("const MUSIC_LUFS: Dictionary[StringName, float] = {")
        for name, value in music.items():
            lines.append('\t&"%s": %.1f,' % (name, value))
        lines.append("}")
        lines.append("const FIGHT: Dictionary[StringName, bool] = {")
        lines += folded('&"%s": true,' % sound for sound in fight)
        lines.append("}")
        lines.append("const WARNINGS: Dictionary[StringName, bool] = {")
        lines += folded('&"%s": true,' % sound for sound in sorted(warnings))
        lines.append("}")
        lines.append("const MUSIC_LOUD: Dictionary[StringName, float] = {")
        for name, value in music_loud.items():
            lines.append('\t&"%s": %.1f,' % (name, value))
        lines.append("}")
        lines.append("const CUE_PEAK: Dictionary[StringName, float] = {")
        for name, value in cue_peak.items():
            lines.append('\t&"%s": %.1f,' % (name, value))
        lines.append("}")
        lines.append("const CUE_BAND: Dictionary[StringName, float] = {")
        for name, value in cue_band.items():
            lines.append('\t&"%s": %.1f,' % (name, value))
        lines.append("}")
        target = audio / "sfx_levels.gd"
        with open(target, "w", encoding="utf-8", newline="") as script:
            script.write("\n".join(lines) + "\n")
        print("wrote %s (%d levels)" % (target, len(out)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
