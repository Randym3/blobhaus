"""Makes every sound and all the music of the game. Nothing is recorded or taken from anywhere.

Usage: python3 Tools/make_sounds.py [name ...]
Needs numpy, scipy, and ffmpeg. Without names it makes everything, which takes a few minutes.
"""
import json
import pathlib
import re
import subprocess
import sys
import wave
from multiprocessing import Pool

import numpy as np

from sounds.effects import EFFECTS
from sounds.instruments import RATE, high, in_room, low, normal, shaped
from sounds.music import PIECES, RING

RESOURCES = pathlib.Path(__file__).parent.parent / "Resources"
SOUNDS, MUSIC = RESOURCES / "Sounds", RESOURCES / "Music"


def write(path, sound):
    """`sound` has one row for each ear."""
    samples = (np.clip(sound, -1, 1) * 32767).round().astype("<i2")
    with wave.open(str(path), "wb") as file:
        file.setnchannels(len(samples))
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes(samples.T.tobytes())


def loudness(path):
    """How loud it feels, in LUFS."""
    report = subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-i", str(path), "-af", "ebur128", "-f", "null", "-"], capture_output=True, text=True).stderr
    return float(re.findall(r"I:\s+(-?[\d.]+) LUFS", report)[-1])


def make_effect(name):
    make, loud, wet, hall, darkness = EFFECTS[name]
    made = make()
    variants = made if isinstance(made, list) else [made]
    for index, sound in enumerate(variants, start=1):
        sound = high(in_room(normal(sound), hall, wet, darkness).mean(axis=0), 38)
        # Cut off what nobody can hear anymore.
        audible = np.nonzero(np.abs(sound) > 0.004 * np.max(np.abs(sound)))[0]
        sound = normal(shaped(sound[: audible[-1] + 1], 0.0005, 0.03), loud)
        write(SOUNDS / (f"{name}.wav" if index == 1 else f"{name}-{index}.wav"), sound[None])
    return name


def make_piece(name):
    piece = PIECES[name]()
    sound = low(piece.mixed(), 13500, 1)
    # The end of the ring has to be silent.
    fade = int(RATE)
    sound[:, -fade:] *= np.cos(np.linspace(0, np.pi / 2, fade)) ** 2
    raw = MUSIC / f"{name}.wav"
    write(raw, normal(sound, 0.5))
    # Louder peaks are rounded off, not cut.
    sound = normal(sound, 0.5) * 10 ** ((piece.loudness - loudness(raw)) / 20)
    sound = np.where(np.abs(sound) > 0.6, np.sign(sound) * (0.6 + 0.3 * np.tanh((np.abs(sound) - 0.6) / 0.3)), sound)
    write(raw, sound)
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", raw, "-c:a", "aac", "-b:a", "112k", "-movflags", "+faststart", MUSIC / f"{name}.m4a"], check=True)
    raw.unlink()
    return name, round(piece.seconds, 4)


def main():
    names = sys.argv[1:] or [*EFFECTS, *PIECES]
    SOUNDS.mkdir(parents=True, exist_ok=True)
    MUSIC.mkdir(parents=True, exist_ok=True)
    with Pool() as workers:
        pieces = workers.map_async(make_piece, [name for name in names if name in PIECES], chunksize=1)
        workers.map(make_effect, [name for name in names if name in EFFECTS], chunksize=1)
        # When the next round has to start. The files are longer than that by RING seconds.
        rounds = MUSIC / "rounds.json"
        known = json.loads(rounds.read_text()) if rounds.exists() else {}
        rounds.write_text(json.dumps({**known, **dict(pieces.get())}, indent=2, sort_keys=True) + "\n")


if __name__ == "__main__":
    main()
