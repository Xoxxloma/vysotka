"""The six chambers' shots by ear (rules 8ya-b.8, 13.4; docs/sound-bible.md): each its own voice with a body in 200-2000 Hz, so a
laptop's speaker has it. Layers over the takes of task 47.7c and 50 (assets/audio/_replaced/drum_47/) and the game's other files,
the rest is made here: air (noise in a moving band), metal (decaying modes), a transformer's hum. Nothing is ordered or downloaded.

    .venv/Scripts/python.exe tools/sfx/chamber_shots.py [--out <dir>] [<id> ...]

Writes game/audio/sfx/drum/<id>_<nn>.wav (or <dir>); then tools/audio/levels.py --write. The noise is seeded: a rerun is the same.
"""
import argparse
import math
from pathlib import Path

import numpy as np
import soundfile
from scipy.signal import butter, istft, resample, resample_poly, sosfilt, sosfiltfilt, stft

R = 48000
ROOT = Path(__file__).resolve().parents[2]
SFX = ROOT / "game" / "audio" / "sfx"
OLD = ROOT / "assets" / "audio" / "_replaced" / "drum_47"
PEAK_DB = -1.0


def db(value: float) -> float:
    return 10.0 ** (value / 20.0)


def take(path: Path, seconds: float = 9.0, semitones: float = 0.0) -> np.ndarray:
    """A file's stronger channel from its attack, at a peak of 1."""
    data, rate = soundfile.read(str(path), always_2d=True)
    x = data[:, int(np.argmax((data ** 2).sum(axis=0)))]
    if rate != R:
        common = math.gcd(rate, R)
        x = resample_poly(x, R // common, rate // common)
    if semitones:
        x = resample(x, int(round(len(x) * 2.0 ** (-semitones / 12.0))))
    start = max(int(np.nonzero(np.abs(x) > np.abs(x).max() * 0.03)[0][0]) - 48, 0)
    x = x[start:start + int(seconds * R)].copy()
    return fade(x / np.abs(x).max(), 0.03)


def fade(x: np.ndarray, seconds: float) -> np.ndarray:
    count = min(int(seconds * R), len(x))
    x[-count:] *= np.cos(np.linspace(0.0, np.pi / 2.0, count))
    return x


def band(x: np.ndarray, low: float, high: float, order: int = 2) -> np.ndarray:
    return sosfilt(butter(order, [low, high], "band", fs=R, output="sos"), x)


def soft_low(x: np.ndarray, hz: float, less_db: float) -> np.ndarray:
    """What is under `hz` brought down by `less_db`: the boom stays, the small speaker's share grows."""
    low = sosfiltfilt(butter(2, hz, "low", fs=R, output="sos"), x)
    return x - low * (1.0 - db(-less_db))


def curve(points: list[tuple[float, float]], count: int, log: bool = False) -> np.ndarray:
    """A line through (second, value); `log`: straight in octaves."""
    times, values = zip(*points)
    t = np.arange(count) / R
    return np.exp(np.interp(t, times, np.log(values))) if log else np.interp(t, times, values)


def air(rng, seconds: float, centre: list[tuple[float, float]], octaves: float, level: list[tuple[float, float]]) -> np.ndarray:
    """Noise in a band `octaves` wide (a gauss) whose centre goes through `centre` (Hz), its level through `level` (dB)."""
    count = int(seconds * R)
    size, hop = 1024, 256
    freqs, times, spectrum = stft(rng.standard_normal(count + size), R, nperseg=size, noverlap=size - hop)
    middle = np.exp(np.interp(times, [p[0] for p in centre], np.log([p[1] for p in centre])))
    off = np.log2(np.maximum(freqs, 20.0))[:, None] - np.log2(middle)[None, :]
    _, x = istft(spectrum * np.exp(-0.5 * (off / (octaves / 2.0)) ** 2), R, nperseg=size, noverlap=size - hop)
    x = x[:count]
    x /= np.sqrt(np.mean(x ** 2)) * 3.0
    return x * 10.0 ** (curve(level, count) / 20.0)


def modes(rng, seconds: float, rows: list[tuple[float, float, float]], glide: float = 0.0) -> np.ndarray:
    """Struck metal: modes of (Hz, dB, seconds to -60 dB), each a hair off; `glide` octaves over the whole of it."""
    t = np.arange(int(seconds * R)) / R
    out = np.zeros(len(t))
    for hz, level, ring in rows:
        hz *= 1.0 + rng.uniform(-0.02, 0.02)
        phase = 2.0 * np.pi * np.cumsum(hz * 2.0 ** (glide * t / seconds)) / R
        out += db(level) * np.sin(phase + rng.uniform(0.0, 6.28)) * 10.0 ** (-3.0 * t / ring)
    out[:48] *= np.linspace(0.0, 1.0, 48)
    return out / np.abs(out).max()


def snap(rng, low: float, high: float, tau: float, seconds: float = 0.3) -> np.ndarray:
    """A crack of air: noise between two frequencies dying by e in `tau` s."""
    t = np.arange(int(seconds * R)) / R
    x = band(rng.standard_normal(len(t) + 2000), low, high)[2000:] * np.exp(-t / tau)
    return x / np.abs(x).max()


def hum(rng, seconds: float, tau: float, loop: bool = False) -> np.ndarray:
    """A beam's current: a transformer's 100 Hz in its harmonics to 1500, sparks riding each half-wave. No falling pitch: that is
    a toy's laser. `loop`: whole periods, the noise wound round."""
    t = np.arange(int(seconds * R)) / R
    tone = np.zeros(len(t))
    for index in range(1, 16):
        weight = math.exp(-0.5 * ((index - 4.5) / 3.2) ** 2) * (1.0 if index % 2 == 0 else 0.6)
        tone += weight * np.sin(2.0 * np.pi * 100.0 * index * t + rng.uniform(0.0, 6.28))
    noise = rng.standard_normal(len(t))
    spectrum = np.fft.rfft(noise)
    freqs = np.fft.rfftfreq(len(noise), 1.0 / R)
    spectrum *= np.exp(-0.5 * (np.log2(np.maximum(freqs, 20.0) / 1500.0) / 0.8) ** 2)
    noise = np.fft.irfft(spectrum, len(noise))
    noise *= np.abs(np.sin(2.0 * np.pi * 50.0 * t)) ** 6
    x = tone / np.abs(tone).max() + 0.8 * noise / np.abs(noise).max()
    return x / np.abs(x).max() * (1.0 if loop else np.exp(-t / tau))


def sparks(rng, seconds: float, first: float, last: float) -> np.ndarray:
    """An arc's crackle: snaps at random, `first` a second at the start, `last` at the end."""
    count = int(seconds * R)
    out = np.zeros(count + R)
    at = 0.0
    while at < seconds:
        x = snap(rng, rng.uniform(250.0, 600.0), rng.uniform(1600.0, 4500.0), rng.uniform(0.004, 0.016), 0.08)
        start = int(at * R)
        out[start:start + len(x)] += x * rng.uniform(0.35, 1.0) * (1.0 - 0.6 * at / seconds)
        at += rng.exponential(1.0 / (first + (last - first) * at / seconds))
    return out[:count] / np.abs(out).max()


def mix(seconds: float, *layers: tuple[np.ndarray, float, float]) -> np.ndarray:
    """Layers of (sound, second it starts, dB)."""
    out = np.zeros(int(seconds * R))
    for x, at, level in layers:
        start = int(at * R)
        x = x[:len(out) - start]
        out[start:start + len(x)] += x * db(level)
    return out


def finish(x: np.ndarray, drive_db: float, tail: float = 0.08) -> np.ndarray:
    """No rumble under 40 Hz, the peaks taken softly (`drive_db`), the attack in the first frame, a fade, the peak at PEAK_DB."""
    x = sosfilt(butter(2, 40.0, "high", fs=R, output="sos"), x)
    x = np.tanh(x / np.abs(x).max() * db(drive_db))
    start = max(int(np.nonzero(np.abs(x) > np.abs(x).max() * 0.05)[0][0]) - 24, 0)
    x = fade(x[start:].copy(), tail)
    return x * db(PEAK_DB) / np.abs(x).max()


# --- the voices ---------------------------------------------------------------------------

def shot_wave(rng, n: int) -> np.ndarray:
    """«Импульс»: a slap of air, its front rolling off, a tail."""
    boom = soft_low(take(OLD / ("shot_wave_0%d.wav" % (n % 2 + 1)), 1.0, (0, 0, -1.5)[n]), 160.0, 2.0)
    front = air(rng, 0.9, [(0.0, 1300.0), (0.12, 800.0), (0.5, 330.0), (0.9, 240.0)], 1.5,
                [(0.0, -30.0), (0.012, 0.0), (0.12, -5.0), (0.45, -15.0), (0.9, -40.0)])
    return finish(mix(1.0, (boom, 0.0, 0.0), (snap(rng, 280.0, 2200.0, 0.035), 0.0, -8.0), (front, 0.004, -2.0)), 5.0, 0.2)


def wave_echo(rng, n: int) -> np.ndarray:
    """The second wave: the first one lower, muffled, with no slap - a swell of air."""
    boom = sosfilt(butter(2, 750.0, "low", fs=R, output="sos"), take(OLD / ("shot_wave_0%d.wav" % (n % 2 + 1)), 1.0, -5.0))
    boom = soft_low(boom, 130.0, 2.0)
    boom[:int(0.02 * R)] *= np.linspace(0.0, 1.0, int(0.02 * R))
    front = air(rng, 0.85, [(0.0, 560.0), (0.25, 400.0), (0.85, 200.0)], 1.2,
                [(0.0, -24.0), (0.05, 0.0), (0.2, -5.0), (0.5, -16.0), (0.85, -40.0)])
    return finish(mix(0.9, (boom, 0.0, 0.0), (front, 0.0, -2.0)), 4.0, 0.2)


def rail_shot(rng, n: int) -> np.ndarray:
    """«Гиперболоид»: the discharge's crack, the beam humming on."""
    crack = take(OLD / ("rail_shot_0%d.wav" % (n % 2 + 1)), 0.35, (0, 0, -2)[n])
    return finish(mix(0.75, (crack, 0.0, -1.0), (snap(rng, 300.0, 1800.0, 0.03), 0.0, -5.0), (hum(rng, 0.75, 0.24), 0.004, -1.0)), 4.0, 0.15)


def rail_hum_loop(rng, n: int) -> np.ndarray:
    """The beam that stands: the shot's hum, held."""
    x = np.tanh(hum(rng, 2.0, 1.0, True) * db(3.0))
    return x * db(PEAK_DB) / np.abs(x).max()


def lunge_shot(rng, n: int) -> np.ndarray:
    """«Стриж»: a swift's whistle of air past the ear, up and away, over the body's rush."""
    top = (2000.0, 1750.0, 2250.0)[n]
    whistle = air(rng, 0.42, [(0.0, top * 0.5), (0.09, top), (0.42, top * 0.42)], 0.16, [(0.0, -14.0), (0.05, 0.0), (0.16, -3.0), (0.42, -34.0)])
    rush = air(rng, 0.5, [(0.0, 420.0), (0.1, 900.0), (0.5, 330.0)], 1.3, [(0.0, -10.0), (0.03, 0.0), (0.18, -5.0), (0.5, -36.0)])
    body = soft_low(take(OLD / "lunge_shot_01.wav", 0.6, (0, 1, -1)[n]), 200.0, 4.0)
    return finish(mix(0.5, (rush, 0.0, 2.0), (whistle, 0.0, -1.0), (body, 0.0, -3.0)), 4.0, 0.12)


def lunge_lane(rng, n: int) -> np.ndarray:
    """His lane cut again by a dash (lunge_after): the whistle alone, shorter, the air parted under it."""
    top = (2400.0, 2050.0)[n]
    whistle = air(rng, 0.3, [(0.0, top), (0.3, top * 0.45)], 0.2, [(0.0, -8.0), (0.03, 0.0), (0.3, -32.0)])
    parted = air(rng, 0.3, [(0.0, 1200.0), (0.3, 420.0)], 1.0, [(0.0, 0.0), (0.05, -3.0), (0.3, -34.0)])
    return finish(mix(0.32, (whistle, 0.0, 0.0), (parted, 0.0, 0.0)), 4.0, 0.1)


def kinetic_wave(rng, n: int) -> np.ndarray:
    """A landing and a dull blast: the boom of old, a slab's crunch and grit thrown aside over it."""
    boom = soft_low(take(OLD / ("kinetic_wave_0%d.wav" % (n + 1)), 0.5), 170.0, (6.0, 1.0)[n])
    slab = band(take(SFX / "enemies" / ("brute_slam_0%d.wav" % (n + 1)), 0.5), 180.0, 2600.0)
    grit = air(rng, 0.45, [(0.0, 900.0), (0.45, 420.0)], 1.4, [(0.0, 0.0), (0.05, -5.0), (0.45, -36.0)])
    return finish(mix(0.5, (boom, 0.0, 0.0), (slab / np.abs(slab).max(), 0.0, -6.0), (grit, 0.0, -5.0)), 5.0, 0.12)


def harpoon_shot(rng, n: int) -> np.ndarray:
    """«Гарпун»: the gun's thump of pressed air, the cable running off the reel."""
    gun = take(OLD / ("harpoon_shot_0%d.wav" % (n + 1)), 0.5)
    steps = np.cumsum(curve([(0.0, 150.0), (0.5, 70.0)], int(0.5 * R))) / R
    reel = air(rng, 0.5, [(0.0, 1500.0), (0.5, 850.0)], 0.8, [(0.0, -20.0), (0.06, 0.0), (0.3, -5.0), (0.5, -30.0)]) * (0.35 + 0.65 * (steps % 1.0 < 0.4))
    thump = modes(rng, 0.25, [(235.0, 0.0, 0.16), (410.0, -4.0, 0.12), (690.0, -8.0, 0.09)])
    return finish(mix(0.55, (gun, 0.0, 0.0), (thump, 0.0, -2.0), (snap(rng, 260.0, 1400.0, 0.03), 0.0, -5.0), (reel, 0.0, -4.0)), 4.0, 0.12)


def harpoon_pull(rng, n: int) -> np.ndarray:
    """The cable taut: the winch of old, the steel straining higher as it draws."""
    winch = take(OLD / ("harpoon_pull_0%d.wav" % (n + 1)), 0.57)
    strain = modes(rng, 0.5, [(330.0, 0.0, 0.7), (505.0, -3.0, 0.6), (840.0, -6.0, 0.45), (1270.0, -10.0, 0.35)], 0.55)
    return finish(mix(0.57, (winch, 0.0, 0.0), (strain, 0.0, -7.0)), 3.0, 0.1)


def harpoon_tug(rng, n: int) -> np.ndarray:
    """The cable once more: the pull, a little higher and shorter."""
    x = harpoon_pull(rng, n)
    return finish(resample(x, int(len(x) * 2.0 ** (-2.5 / 12.0))), 0.0, 0.1)


def bolt_shot(rng, n: int) -> np.ndarray:
    """«Разрядник»: the arc's snap, then its crackle going from one to another."""
    arc = take(OLD / "bolt_shot_01.wav", 0.6, (0, -2, 2)[n])
    # The take swells to a hard cut: it dies away instead.
    arc *= 10.0 ** (curve([(0.0, 6.0), (0.2, 0.0), (0.4, -14.0), (0.6, -40.0)], len(arc)) / 20.0)
    arc /= np.abs(arc).max()
    return finish(mix(0.6, (arc, 0.0, -4.0), (snap(rng, 350.0, 3500.0, 0.03), 0.0, 1.0), (sparks(rng, 0.55, 60.0, 14.0), 0.0, 0.0),
                      (hum(rng, 0.5, 0.16), 0.0, -8.0)), 4.0, 0.18)


def canister_shot(rng, n: int) -> np.ndarray:
    """«Керогаз» thrown: the arm's heavy swing, the handle's clank, the kerosene slapping inside."""
    swing = air(rng, 0.45, [(0.0, 330.0), (0.12, 620.0), (0.45, 260.0)], 1.2, [(0.0, -9.0), (0.06, 0.0), (0.2, -7.0), (0.45, -36.0)])
    tin = modes(rng, 0.3, [(385.0, -3.0, 0.22), (760.0, 0.0, 0.2), (1130.0, -3.0, 0.14), (1690.0, -7.0, 0.1), (2480.0, -12.0, 0.07)])
    slosh = air(rng, 0.4, [(0.0, 520.0), (0.2, 880.0), (0.4, 430.0)], 0.7, [(0.0, -8.0), (0.4, -22.0)])
    slosh *= 0.5 + 0.5 * np.sin(2.0 * np.pi * (11.0 + n) * np.arange(len(slosh)) / R)
    return finish(mix(0.5, (swing, 0.0, 2.0), (tin, 0.0, -3.0), (slosh, 0.07, -1.0)), 4.0, 0.12)


def canister_burst(rng, n: int) -> np.ndarray:
    """«Керогаз» down: glass and tin, a gulp of fire catching."""
    glass = take(SFX / "enemies" / "bottle_break_01.wav", 0.45, (-3, -5)[n])
    tin = take(SFX / "world" / ("break_metal_0%d.wav" % (n + 1)), 0.3, -2.0)
    fire = soft_low(take(OLD / ("canister_shot_0%d.wav" % (n + 1)), 0.8), 170.0, 3.0)
    roar = air(rng, 0.95, [(0.0, 380.0), (0.12, 900.0), (0.4, 560.0), (0.95, 300.0)], 1.5,
               [(0.0, -14.0), (0.09, 0.0), (0.3, -4.0), (0.95, -36.0)])
    flutter = band(rng.standard_normal(len(roar) + 9600), 6.0, 24.0, 1)[9600:]
    roar *= np.clip(0.75 + 0.35 * flutter / np.abs(flutter).max() * 2.0, 0.2, 1.4)
    return finish(mix(1.0, (glass, 0.0, -5.0), (tin, 0.0, -5.0), (fire, 0.04, 0.0), (roar, 0.04, 1.0)), 4.0, 0.25)


VOICES = {shot_wave: 3, wave_echo: 2, rail_shot: 3, rail_hum_loop: 1, lunge_shot: 3, kinetic_wave: 2, harpoon_shot: 3,
          harpoon_pull: 3, bolt_shot: 3, canister_shot: 3, canister_burst: 2, lunge_lane: 2, harpoon_tug: 3}


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--out", default=str(SFX / "drum"))
    parser.add_argument("only", nargs="*")
    args = parser.parse_args()
    Path(args.out).mkdir(parents=True, exist_ok=True)
    for seed, (voice, count) in enumerate(VOICES.items()):
        name = voice.__name__
        for n in range(count) if not args.only or name in args.only else ():
            path = Path(args.out) / ("%s_%02d.wav" % (name, n + 1))
            x = voice(np.random.default_rng(1000 * seed + n), n)
            soundfile.write(str(path), x, R, subtype="PCM_16")
            print("%-22s %.2f s" % (path.name, len(x) / R))


if __name__ == "__main__":
    main()
