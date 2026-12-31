"""Rain on a night street, made in the project (no recording, no generator): two mono loops with no seam - in the open
and the same rain heard from behind a wall.

    python tools/audio/rain.py [--out game/audio/sfx/ambience]

Everything is laid on a circle of the loop's length, so its end runs into its start: the far rain is noise shaped in
the spectrum of the whole loop, the drops are short bursts of noise that wrap over the end. Noise only, no tones.
"""
from __future__ import annotations

import argparse
from pathlib import Path

import numpy as np
import soundfile
from scipy.signal import butter, sosfilt

RATE = 48000
SECONDS = 10.0
SEED = 139
# What a wall lets through, Hz.
WALL_HZ = 900.0
# The far rain's spectrum: Hz -> dB, straight between them by octaves. Nothing low: a rumble is the wind's.
SHAPE = [(20, -70), (150, -36), (350, -14), (800, -3), (1600, 0), (3500, -3), (7000, -10), (12000, -20), (20000, -40)]
# Drops: how many a second, their band (Hz), their fall (s), their loudness over the far rain (dB, from and to).
DROPS = [
    (140.0, (1800.0, 7000.0), (0.0015, 0.004), (-4.0, 7.0)),
    (14.0, (700.0, 3200.0), (0.004, 0.011), (2.0, 11.0)),
]
# The far rain comes and goes a little: dB, waves a loop.
SWAY_DB = 1.0
SWAYS = (1, 2, 3)


def rms(sound: np.ndarray) -> float:
    return float(np.sqrt((sound ** 2).mean()))


def far(count: int, rng: np.random.Generator) -> np.ndarray:
    """Noise of SHAPE's spectrum, periodic over `count` samples."""
    freqs = np.fft.rfftfreq(count, 1.0 / RATE)
    low = np.log2(np.maximum(freqs, 1.0))
    gain = 10.0 ** (np.interp(low, [np.log2(f) for f, _ in SHAPE], [db for _, db in SHAPE]) / 20.0)
    gain[0] = 0.0
    sound = np.fft.irfft(np.fft.rfft(rng.standard_normal(count)) * gain, count)
    turn = 2.0 * np.pi * np.arange(count) / count
    sway = sum(np.sin(turn * waves + rng.uniform(0.0, 2.0 * np.pi)) for waves in SWAYS) / len(SWAYS)
    return sound / rms(sound) * 10.0 ** (SWAY_DB * sway / 20.0)


def drop(band: tuple[float, float], fall: float, rng: np.random.Generator) -> np.ndarray:
    """One drop: a burst of noise in about an octave and a half of `band`, struck at once, gone in a few `fall`."""
    count = int(RATE * (fall * 7.0 + 0.004))
    freqs = np.fft.rfftfreq(count, 1.0 / RATE)
    middle = np.exp(rng.uniform(np.log(band[0]), np.log(band[1])))
    gain = np.exp(-0.5 * (np.log2(np.maximum(freqs, 1.0) / middle) / 0.75) ** 2)
    time = np.arange(count) / RATE
    burst = np.fft.irfft(np.fft.rfft(rng.standard_normal(count)) * gain, count)
    burst *= np.minimum(time / 0.0004, 1.0) * np.exp(-time / fall) * np.minimum((count - np.arange(count)) / 48.0, 1.0)
    return burst / np.abs(burst).max()


def rain(seconds: float, seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    count = int(seconds * RATE)
    out = far(count, rng)
    for rate, band, falls, louds in DROPS:
        for _ in range(int(rate * seconds)):
            sound = drop(band, rng.uniform(*falls), rng) * 10.0 ** (rng.uniform(*louds) / 20.0)
            at = (rng.integers(count) + np.arange(sound.size)) % count
            out[at] += sound
    return full(out)


def full(sound: np.ndarray) -> np.ndarray:
    """`sound` at a peak of -1 dBFS."""
    return sound / np.abs(sound).max() * 10.0 ** (-1.0 / 20.0)


def behind_wall(loop: np.ndarray) -> np.ndarray:
    """`loop` through a wall: the filter's second round over it, its end runs into its start too."""
    return full(sosfilt(butter(2, WALL_HZ, output="sos", fs=RATE), np.concatenate([loop, loop]))[loop.size:])


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--out", default=str(Path(__file__).resolve().parents[2] / "game/audio/sfx/ambience"))
    folder = Path(parser.parse_args().out)
    loop = rain(SECONDS, SEED)
    soundfile.write(str(folder / "amb_rain_loop_01.wav"), loop, RATE, subtype="PCM_16")
    soundfile.write(str(folder / "amb_rain_wall_loop_01.wav"), behind_wall(loop), RATE, subtype="PCM_16")


if __name__ == "__main__":
    main()
