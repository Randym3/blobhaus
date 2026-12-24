"""The music. Everything is written down here note by note, and played by the instruments next door.

One tune holds it together: three long notes and a short one, A D E F, like the light on the mountain. It is in every
piece, always with a short last note that asks a question. Only in `light` does the F become an F sharp and stay.
"""
import numpy as np
from scipy.signal import fftconvolve

from sounds.instruments import (
    RATE, band, bass, bell, brush, cello, choir, dice, drum, felt, flute, high, horn, kalimba, low, noise, pitch, pluck, room, samples, shaker, strings, tick, times,
)

# Seconds that ring on after the last bar. The app starts the next round underneath, so nobody hears a seam.
RING = 5.0


class Piece:
    def __init__(self, tempo, bars, beats=4, hall=2.6, darkness=0.5, loudness=-21.0):
        self.beat = 60 / tempo
        self.beats = beats
        self.seconds = bars * beats * self.beat
        self.hall, self.darkness, self.loudness = hall, darkness, loudness
        size = int((self.seconds + RING) * RATE)
        self.near, self.far = np.zeros((2, size)), np.zeros((2, size))
        self.luck = dice(tempo, bars)

    def add(self, sound, at, loud=0.5, side=0.0, wet=0.3, loose=0.006):
        """`at` is in beats. Nobody plays exactly on the beat, or exactly as loud as before."""
        start = max(0, int((at * self.beat + self.luck.normal(0, loose)) * RATE))
        loud *= 1 + self.luck.normal(0, 0.05)
        sound = sound[: self.near.shape[1] - start] * loud
        angle = (side + 1) * np.pi / 4
        for ear, share in enumerate([np.cos(angle), np.sin(angle)]):
            self.near[ear, start : start + len(sound)] += sound * share * (1 - wet)
            self.far[ear, start : start + len(sound)] += sound * share * wet

    def tune(self, text, instrument, at=0.0, loud=0.5, side=0.0, wet=0.35, hold=1.0, up=0):
        """Plays notes like `A4:1 D5:1 -:2`, a name and a length in beats. Bars may be divided with |."""
        for word in text.replace("|", " ").split():
            name, length = word.split(":")
            length = float(length)
            if name != "-":
                self.add(instrument(pitch(name) + up, round(length * self.beat * hold, 3)), at, loud, side, wet)
            at += length
        return at

    def chord(self, names, instrument, at, length, loud=0.3, wet=0.45, spread=0.6, roll=0.0):
        notes = names.split()
        for index, name in enumerate(notes):
            side = spread * (2 * index / max(1, len(notes) - 1) - 1)
            self.add(instrument(pitch(name), round(length * self.beat, 3)), at + index * roll, loud / len(notes) ** 0.5, side, wet)

    def layer(self, sound, loud, wet=0.0):
        """Something that is there all the time, like a fire."""
        size = min(sound.shape[-1], self.near.shape[1])
        self.near[:, :size] += sound[..., :size] * loud * (1 - wet)
        self.far[:, :size] += sound[..., :size] * loud * wet

    def mixed(self):
        answer = np.array([fftconvolve(side, wall)[: self.near.shape[1]] for side, wall in zip(self.far, room(self.hall, self.darkness))])
        whole = high(self.near + answer * 1.6, 32)
        # A little air on top. Small speakers have no low notes, so the tune has to carry it there.
        return whole + 0.9 * high(whole, 1600, 1)


# How instruments are held. All take a pitch and the seconds until the next note.
def harp(note, seconds):
    return pluck(note, 2.6, 0.35, 0.5)


def guitar(note, seconds):
    return pluck(note, 3.0, 0.22, 0.9)


def pizzicato(note, seconds):
    sound = pluck(note, 0.9, 0.3, 1.0)
    return sound * 0.5 ** (times(0.9)[: len(sound)] / 0.09)


def piano(note, seconds):
    return felt(note, 3.4, 0.6)


def soft_piano(note, seconds):
    return felt(note, 3.8, 0.95)


def glass(note, seconds):
    return bell(note, 3.5, 0.35)


def thumbs(note, seconds):
    return kalimba(note)


def pad(note, seconds):
    return strings(note, seconds, 1.1, 1.8, 0.22)


def warm_strings(note, seconds):
    return strings(note, seconds, 0.45, 0.9, 0.42)


def short_strings(note, seconds):
    return strings(note, 0.1, 0.018, 0.13, 0.62)


def voices(note, seconds):
    return choir(note, seconds)


def soft_horn(note, seconds):
    return horn(note, seconds, 0.25)


def loud_horn(note, seconds):
    return horn(note, seconds, 0.75)


def arpeggio(piece, chords, instrument, order, step, length, loud, at=0.0, wet=0.35):
    """Walks up and down each chord. `order` says which note comes when."""
    for index, names in enumerate(chords):
        notes = names.split()
        for turn in range(int(length / step)):
            choice = order[turn % len(order)]
            if choice is None:
                continue
            accent = 1.0 if turn == 0 else 0.78 if turn % 2 == 0 else 0.62
            octave, choice = divmod(choice, len(notes))
            side = -0.45 + 0.9 * ((turn * 3) % 8) / 7
            piece.add(instrument(pitch(notes[choice]) + 12 * octave, step), at + index * length + turn * step, loud * accent, side, wet)


# MARK: The pieces


def title():
    """Night, a mountain, and time."""
    piece = Piece(70, 16, hall=3.4, loudness=-21)
    chords = ["D3 A3 E4 F4", "D3 A3 E4 F4", "Bb2 F3 A3 D4", "Bb2 F3 A3 D4", "F2 C3 G3 A3", "F2 C3 G3 A3", "E2 C3 G3 C4", "C3 G3 D4 E4",
              "Bb2 F3 A3 D4", "A2 F3 C4 G4", "G2 D3 F3 Bb3", "D3 A3 E4 F4", "Bb2 F3 A3 D4", "C3 G3 C4 E4", "D3 A3 E4 F4", "D3 A3 D4 E4"]
    arpeggio(piece, chords, harp, [0, 1, 2, 3, 5, 3, 2, 1], 0.5, 4, 0.34)
    for bar in range(0, 16, 2):
        piece.chord(chords[bar], pad, bar * 4, 8, 0.3)
        piece.add(bass(pitch(chords[bar].split()[0]) - (12 if chords[bar][1] == "3" else 0), 3.5), bar * 4, 0.3, wet=0.1)
    piece.tune(
        "A4:1 D5:1 E5:1 F5:.3 -:.7 | -:4 | A4:1 D5:1 E5:1 C5:.3 -:.7 | D5:3 -:1 | A4:1 C5:1 G5:1 F5:.3 -:.7 | -:1 E5:1 C5:2 | G4:1 C5:1 E5:1 D5:.3 -:.7 | D5:2 C5:1 A4:1 |"
        "D5:1.5 E5:.5 F5:2 | E5:1 C5:1 A4:2 | D5:1.5 C5:.5 Bb4:2 | A4:3 -:1 | D5:1 F5:1 A5:1 G5:.3 -:.7 | E5:2 D5:1 C5:1 | D5:4 | -:4", piano, loud=0.62, side=0.1, wet=0.4)
    # The light answers from far away.
    piece.tune("-:4 | A5:1 D6:1 E6:1 F6:.3 -:.7 | -:20 | -:12 | -:4 | -:16 | A5:1 D6:1 E6:1 F6:.3 -:.7", glass, loud=0.1, side=0.5, wet=0.75)
    piece.tune("-:32 | D4:4 | C4:4 | Bb3:4 | A3:4 | Bb3:4 | C4:4 | D4:6", cello, loud=0.26, side=-0.25, wet=0.45)
    return piece


def home():
    """The workroom after dinner. Everybody hums."""
    piece = Piece(84, 16, hall=1.3, darkness=0.7, loudness=-21)
    chords = ["F3 A3 C4 E4", "D3 A3 C4 F4", "G3 Bb3 D4 F4", "C3 Bb3 D4 G4", "A3 C4 E4 G4", "D3 A3 C4 F4", "G3 Bb3 D4 F4", "C3 G3 Bb3 E4"] * 2
    for bar, names in enumerate(chords):
        start = bar * 4
        for beat, loud in [(0, 0.4), (1.5, 0.27), (3, 0.3)]:
            piece.chord(names, soft_piano, start + beat, 1.5, loud, wet=0.22, spread=0.35, roll=0.025)
        root = pitch(names.split()[0])
        root -= 12 if root > 50 else 0
        for beat, up, loud in [(0, 0, 0.5), (1.5, 0, 0.3), (2.5, 7, 0.34), (3.5, 12 if bar % 2 else 7, 0.22)]:
            piece.add(bass(root - 12 + up if root - 12 + up >= 33 else root + up, 0.7), start + beat, loud, wet=0.05)
        for beat in range(4):
            piece.add(brush(variant=(bar + beat) % 5), start + beat + (0.03 if beat % 2 else 0), 0.09 if beat % 2 else 0.045, 0.3, 0.15)
            piece.add(shaker(variant=(bar * 2 + beat) % 6), start + beat + 0.58, 0.028, -0.4, 0.1)
    piece.tune(
        "-:16 | A4:1 D5:1 E5:1 F5:.3 -:.7 | E5:1.5 D5:.5 C5:2 | D5:1 F5:1 A5:1 G5:.3 -:.7 | E5:3 -:1 |"
        "C5:1.5 E5:.5 G5:1 E5:1 | F5:1.5 E5:.5 C5:2 | Bb4:1 D5:1 F5:1 A5:.3 -:.7 | G5:1.5 E5:.5 C5:2 | A4:1 D5:1 E5:1 F5:.3 -:.7 | E5:1 C5:1 A4:2 | Bb4:1.5 C5:.5 D5:1 F5:1 | E5:3 -:1", thumbs, loud=0.4, side=0.2, wet=0.3)
    piece.tune("-:32 | -:16 | A4:3 G4:1 | F4:4 | D4:3 F4:1 | E4:4", flute, loud=0.13, side=-0.3, wet=0.4)
    return piece


def camp():
    """A fire, a guitar, and somebody who listens."""
    piece = Piece(63, 12, hall=2.0, darkness=0.65, loudness=-22)
    chords = ["D3 A3 D4 F4", "D3 A3 C4 E4", "Bb2 F3 D4 F4", "F3 C4 G4 A4", "G2 D3 Bb3 F4", "D3 A3 D4 F4", "E3 G3 C4 E4", "A2 E3 A3 C#4", "Bb2 F3 D4 F4", "C3 G3 C4 E4", "D3 A3 D4 F4", "D3 A3 D4 E4"]
    arpeggio(piece, chords, guitar, [0, 1, 2, 3, 1, 2, 3, 2], 0.5, 4, 0.42, wet=0.25)
    piece.tune(
        "-:4 | -:4 | A4:1 D5:1 E5:1 F5:.4 -:.6 | C5:2 A4:2 | Bb4:1 D5:1 F5:1 E5:.4 -:.6 | D5:3 -:1 | G4:1 C5:1 E5:1 D5:.4 -:.6 | C#5:2 E5:2 | F5:1.5 E5:.5 D5:2 | E5:1.5 D5:.5 C5:2 | D5:4 | -:4",
        flute, loud=0.3, side=0.25, wet=0.5)
    for bar in range(4, 12, 2):
        piece.chord(" ".join(chords[bar].split()[1:3]), pad, bar * 4, 8, 0.14)
    piece.layer(fire(piece.seconds + RING), 0.06)
    return piece


def fire(seconds):
    luck = dice(77)
    breath = low(noise(seconds, 78), 300) * (0.7 + 0.3 * np.sin(2 * np.pi * 0.23 * times(seconds)))
    snaps = np.zeros(samples(seconds))
    for _ in range(int(seconds * 7)):
        at, size = luck.integers(0, len(snaps) - 900), luck.integers(60, 700)
        snaps[at : at + size] += luck.uniform(-1, 1, size) * np.linspace(1, 0, size) ** 3 * luck.random() ** 3
    sound = breath * 1.5 + band(snaps, 900, 7000)
    fade = int(RING * 0.9 * RATE)
    sound[:fade] *= np.linspace(0, 1, fade) ** 0.5
    sound[-fade:] *= np.linspace(1, 0, fade) ** 0.5
    return np.array([sound, np.roll(sound, 400)])


def fields():
    """Outside for the first time. More steps than thoughts."""
    piece = Piece(108, 24, hall=1.6, darkness=0.45, loudness=-20)
    chords = (["D3 A3 D4 F4", "D3 A3 D4 F4", "G3 B3 D4 G4", "G3 B3 D4 G4"] * 2 + ["Bb2 F3 Bb3 D4", "C3 G3 C4 E4", "D3 A3 D4 F4", "D3 A3 D4 F4"] + ["F3 A3 C4 F4", "C3 G3 C4 E4", "G3 B3 D4 G4", "G3 B3 D4 G4"]
              + ["Bb2 F3 Bb3 D4", "F3 A3 C4 F4", "C3 G3 C4 E4", "D3 A3 D4 F4"] + ["D3 A3 D4 F4", "D3 A3 D4 F4", "G3 B3 D4 G4", "A3 C4 E4 A4"])
    arpeggio(piece, chords, thumbs, [0, None, 2, 1, None, 3, 2, None], 0.5, 4, 0.3, wet=0.2)
    for bar, names in enumerate(chords):
        root = pitch(names.split()[0])
        root -= 12 if root > 47 else 0
        for beat, up, loud in [(0, 0, 0.5), (1.5, 0, 0.32), (2, 7, 0.36), (3.5, 0, 0.28)]:
            piece.add(pizzicato(root + up, 0.4), bar * 4 + beat, loud * 1.1, -0.1, 0.18)
            piece.add(bass(root + up if root + up < 50 else root + up - 12, 0.3), bar * 4 + beat, loud * 0.55, 0, 0.05)
        for half in range(8):
            piece.add(shaker(variant=(bar + half) % 6), bar * 4 + half / 2, [0.075, 0.03, 0.05, 0.035][half % 4], 0.35, 0.12)
        if bar >= 4:
            piece.add(drum(82, 0.5, 0.35, bar % 3), bar * 4, 0.3, 0, 0.2)
            piece.add(drum(120, 0.35, 0.6, bar % 4), bar * 4 + 2.5, 0.16, 0.2, 0.2)
            if bar % 4 == 3:
                piece.add(drum(120, 0.35, 0.6, 5), bar * 4 + 3.5, 0.13, -0.2, 0.2)
        if bar >= 8 and bar % 2 == 0:
            piece.chord(" ".join(names.split()[1:]), pad, bar * 4, 8, 0.16)
    piece.tune(
        "-:16 | A4:1 D5:1 E5:1 F5:.4 -:.6 | -:1 E5:.5 D5:.5 A4:2 | B4:1 D5:1 G5:1 F5:.4 -:.6 | D5:3 -:1 | D5:1 F5:1 Bb5:1 A5:.4 -:.6 | G5:1.5 E5:.5 C5:2 | D5:1 E5:.5 F5:.5 A5:2 | -:4 |"
        "C5:1 F5:1 A5:1 G5:.4 -:.6 | E5:1.5 D5:.5 C5:2 | B4:1 D5:1 G5:1 A5:.4 -:.6 | G5:3 -:1 | F5:1.5 D5:.5 Bb4:2 | A4:1 C5:1 F5:2 | E5:1 D5:1 C5:1 E5:.4 -:.6 | D5:4 | -:16", flute, loud=0.34, side=-0.15, wet=0.35)
    piece.tune("-:80 | A4:1 D5:1 E5:1 F5:.4 -:.6 | -:4 | A5:1 D6:1 E6:1 D6:.4 -:.6", glass, loud=0.13, side=0.4, wet=0.5)
    return piece


def woods():
    """Old trees that somebody left standing. In three, because nothing here walks straight."""
    piece = Piece(88, 24, beats=3, hall=2.8, darkness=0.75, loudness=-21)
    chords = ["D3 F3 A3", "D3 F3 Bb3", "C3 E3 A3", "D3 F3 A3", "Bb2 D3 G3", "C3 Eb3 G3", "A2 D3 F3", "A2 C#3 E3"] * 3
    for bar, names in enumerate(chords):
        notes = [pitch(name) for name in names.split()]
        piece.add(pizzicato(notes[0] - 12 if notes[0] > 47 else notes[0], 0.5), bar * 3, 0.55, -0.15, 0.3)
        for beat in (1, 2):
            for note in notes[1:]:
                piece.add(pizzicato(note + 12, 0.4), bar * 3 + beat + 0.02, 0.2, 0.3, 0.35)
        if bar % 2 == 0:
            piece.chord(names, pad, bar * 3, 6, 0.24)
        if bar % 4 == 3:
            piece.add(tick(900, bar), bar * 3 + 2.5, 0.12, -0.6, 0.6)
            piece.add(tick(700, bar + 1), bar * 3 + 2.75, 0.09, -0.6, 0.6)
    piece.tune(
        "-:24 | A3:1 D4:1 E4:1 | F4:.4 -:2.6 | E4:2 C4:1 | D4:3 | G3:1 Bb3:1 D4:1 | Eb4:.4 -:.6 D4:1 C4:1 | D4:2 F4:1 | E4:3 |"
        "A3:1 D4:1 F4:1 | G4:.4 -:.6 F4:1 D4:1 | E4:2 A4:1 | F4:3 | D4:1 G4:1 Bb4:1 | A4:.4 -:.6 G4:1 Eb4:1 | D4:3 | C#4:2 -:1", cello, loud=0.4, side=-0.2, wet=0.4)
    piece.tune("-:12 | A4:1 D5:1 E5:1 | F5:.4 -:2.6 | -:42 | A5:1 G5:1 E5:1 | F5:.4 -:2.6 ", flute, loud=0.15, side=0.5, wet=0.75)
    return piece


def shore():
    """Water everywhere, and it never says the same thing twice."""
    piece = Piece(80, 16, hall=3.6, darkness=0.4, loudness=-21)
    chords = ["Bb2 F3 A3 E4", "Bb2 F3 C4 E4", "A2 E3 G3 C4", "D3 A3 C4 F4", "G2 D3 A3 Bb3", "C3 G3 Bb3 E4", "F2 C3 A3 E4", "F2 C3 G3 D4"] * 2
    arpeggio(piece, chords, harp, [0, 1, 2, 3, 5, 6, 7, 6, 5, 3, 2, 1, 2, 3, 2, 1], 0.25, 4, 0.25, wet=0.45)
    for bar, names in enumerate(chords):
        piece.add(bass(pitch(names.split()[0]) + (12 if pitch(names.split()[0]) < 33 else 0), 2.4), bar * 4, 0.34, wet=0.1)
        if bar % 2 == 0:
            piece.chord(" ".join(names.split()[1:]), pad, bar * 4, 8, 0.24)
        piece.add(drum(66, 0.8, 0.1, bar % 3), bar * 4, 0.2, 0, 0.4)
        piece.add(shaker(0.3, bar % 4, 3000), bar * 4 + 2, 0.04, 0.5 if bar % 2 else -0.5, 0.5)
    piece.tune(
        "-:16 | A4:1 D5:1 E5:1 F5:.4 -:.6 | E5:2 C5:2 | A4:1 C5:1 E5:1 G5:.4 -:.6 | D5:3 -:1 | F5:1.5 E5:.5 D5:2 | C5:1 F5:1 E5:2 | E5:1 A5:1 G5:1 E5:.4 -:.6 | F5:1.5 C5:.5 A4:2 | Bb4:1 D5:1 A5:1 G5:.4 -:.6 | E5:2 D5:1 C5:1 | C5:4 | -:4",
        soft_piano, loud=0.55, side=0.1, wet=0.45)
    piece.tune("-:8 | E6:1.5 -:2.5 | C6:1.5 -:2.5 | -:12 | A5:2 D6:2 | -:20 | E6:1.5 -:2.5", glass, loud=0.08, side=-0.6, wet=0.8)
    return piece


def cave():
    """Inside the mountain. The walls repeat what you say."""
    piece = Piece(72, 16, hall=5.0, darkness=0.8, loudness=-22)
    for bar, names in enumerate(["D2 A2 D3", "D2 A2 Eb3", "D2 Bb2 D3", "C2 G2 Eb3"] * 2):
        piece.chord(names, pad, bar * 8, 8, 0.34)
        piece.chord(" ".join(names.split()[1:]), voices, bar * 8 + 1, 6, 0.12, wet=0.8)
    for bar in range(16):
        for beat, loud in [(0, 0.42), (0.75, 0.24), (2.5, 0.2)]:
            piece.add(drum(58, 1.0, 0.15, bar % 3), bar * 4 + beat, loud, 0, 0.35)
        for beat, note, loud in [(0.5, "D3", 0.2), (1.5, "F3", 0.15), (2, "A3", 0.18), (3.5, "Eb3" if bar % 4 == 3 else "E3", 0.15)]:
            piece.add(pizzicato(pitch(note), 0.4), bar * 4 + beat, loud * 1.5, -0.3 if beat < 2 else 0.35, 0.55)
        # Each strike of the pick comes back twice, quieter.
        if bar % 2 == 1:
            for echo in range(3):
                piece.add(bell(pitch("A5"), 1.2, 1.0), bar * 4 + 1 + echo * 0.75, 0.07 * 0.5**echo, 0.7 - 0.7 * echo, 0.6)
    piece.tune("-:16 | A3:1 D4:1 E4:1 F4:.4 -:.6 | -:4 | Eb4:2 D4:2 | C4:3 -:1 | A3:1 D4:1 F4:1 G4:.4 -:.6 | -:1 F4:1 D4:2 | Bb3:2 Eb4:2 | D4:4 | -:4 | A3:1 D4:1 E4:1 F4:.4 -:.6", soft_horn, loud=0.3, side=0.15, wet=0.65)
    return piece


def shadow():
    """Something waits, and it has time."""
    piece = Piece(60, 12, hall=4.0, darkness=0.8, loudness=-23)
    for index, names in enumerate(["D2 A2 Eb3", "D2 Ab2 D3", "C#2 A2 E3"]):
        piece.chord(names, pad, index * 16, 16, 0.42)
    for beat in range(48):
        piece.add(tick(1500 if beat % 2 else 1900, beat % 5), beat, 0.09, 0.4 if beat % 2 else -0.4, 0.4, loose=0)
        # A heart.
        if beat % 2 == 0:
            piece.add(drum(48, 0.7, 0.02), beat, 0.55, 0, 0.15)
            piece.add(drum(46, 0.7, 0.02), beat + 0.32, 0.34, 0, 0.15)
    piece.tune("-:8 | A3:1 D4:1 Eb4:1 D4:.4 -:.6 | -:8 | Ab3:1 D4:1 F4:1 Eb4:.4 -:.6 | -:8 | A3:1 C#4:1 E4:1 F4:.4 -:.6 | -:4", cello, loud=0.34, side=-0.2, wet=0.6)
    piece.tune("-:14 | Eb6:2 | -:14 | D6:2 | -:12 | C#6:2", glass, loud=0.06, side=0.6, wet=0.9)
    return piece


def ostinato(piece, bars, loud):
    """Short bows, eight in a bar, that never let go."""
    for bar, (root, colors) in enumerate(bars):
        low_note = pitch(root)
        for half in range(8):
            up = [0, 0, 12, 0, colors[0], 0, 12, colors[1]][half]
            accent = [1, 0.55, 0.75, 0.55, 0.9, 0.55, 0.75, 0.7][half]
            piece.add(short_strings(low_note + up, 0.1), bar * 4 + half / 2, loud * accent, -0.3, 0.22, loose=0.003)


def battle():
    """Your move, but not for long."""
    piece = Piece(132, 32, hall=1.5, darkness=0.5, loudness=-18.5)
    dorian = [("D3", (7, 10)), ("D3", (7, 10)), ("F3", (7, 9)), ("G3", (4, 7)), ("D3", (7, 10)), ("D3", (7, 10)), ("Bb2", (7, 11)), ("C3", (7, 4))]
    lift = [("Bb2", (7, 4)), ("Bb2", (7, 4)), ("C3", (7, 4)), ("C3", (7, 4)), ("A2", (7, 3)), ("D3", (7, 3)), ("G2", (7, 3)), ("A2", (7, 4))]
    bars = dorian * 2 + lift + dorian
    ostinato(piece, bars, 0.36)
    for bar, (root, _) in enumerate(bars):
        note = pitch(root) - 12
        note += 12 if note < 31 else 0
        for beat, loud in [(0, 0.5), (1.5, 0.36), (3, 0.4)]:
            piece.add(bass(note, 0.32), bar * 4 + beat, loud, 0, 0.04, loose=0.003)
        piece.add(drum(62, 0.7, 0.35, bar % 3), bar * 4, 0.55, 0, 0.18, loose=0.002)
        piece.add(drum(62, 0.7, 0.35, bar % 2), bar * 4 + 1.5, 0.32, 0, 0.18, loose=0.002)
        piece.add(drum(150, 0.3, 0.9, bar % 4), bar * 4 + 1, 0.2, 0.25, 0.2, loose=0.002)
        piece.add(drum(150, 0.3, 0.9, bar % 5), bar * 4 + 3, 0.26, 0.25, 0.2, loose=0.002)
        for half in range(8):
            piece.add(shaker(variant=half), bar * 4 + half / 2, 0.055 if half % 2 else 0.035, -0.45, 0.08, loose=0.003)
        if bar % 8 == 7:
            for index in range(6):
                piece.add(drum(150 - index * 12, 0.35, 0.7, index), bar * 4 + 2.5 + index * 0.25, 0.2 + 0.03 * index, 0.5 - index * 0.2, 0.25, loose=0.002)
    piece.tune(
        "-:32 | A4:1 D5:1 E5:1 F5:.4 -:.6 | E5:.5 D5:.5 C5:1 A4:2 | A4:1 C5:1 F5:1 G5:.4 -:.6 | F5:1 D5:1 B4:2 | A4:1 D5:1 E5:1 F5:.4 -:.6 | G5:.5 F5:.5 E5:1 D5:2 | D5:1 F5:1 A5:1 G5:.4 -:.6 | E5:3 -:1 |"
        "F5:3 D5:1 | Bb4:4 | G5:3 E5:1 | C5:4 | C5:1 E5:1 A5:2 | F5:1 A5:1 D5:2 | Bb4:1 D5:1 G5:1 F5:.4 -:.6 | E5:2 C#5:2", warm_strings, loud=0.3, side=0.15, wet=0.35)
    piece.tune("-:32 | D3:1 A3:1 -:2 | -:4 | F3:1 C4:1 -:2 | G3:1 D4:1 -:2 | D3:1 A3:1 -:2 | -:4 | Bb2:1 F3:1 -:2 | C3:1 G3:1 -:2 | Bb3:4 | D4:4 | C4:4 | E4:4 | A3:4 | D4:4 | G3:4 | A3:4 | A3:1 D4:1 E4:1 F4:.4 -:.6 | -:4 | A3:1 C4:1 F4:1 G4:.4 -:.6 | -:4 | A3:1 D4:1 E4:1 F4:.4 -:.6", soft_horn, loud=0.27, side=-0.2, wet=0.35)
    arpeggio(piece, ["D4 F4 A4", "D4 F4 A4", "F4 A4 C5", "G4 B4 D5", "D4 F4 A4", "D4 F4 A4", "Bb3 D4 F4", "C4 E4 G4"], harp, [0, 1, 2, 3, 4, 3, 2, 1], 0.5, 4, 0.17, at=96)
    return piece


def boss():
    """It is bigger than you, and it knows your rhythm."""
    piece = Piece(144, 32, hall=2.0, darkness=0.55, loudness=-17.5)
    menace = [("D3", (6, 1)), ("D3", (6, 1)), ("Eb3", (7, 4)), ("D3", (3, 1)), ("D3", (6, 1)), ("D3", (6, 1)), ("Bb2", (7, 4)), ("A2", (7, 4))]
    climb = [("G2", (7, 3)), ("G2", (7, 3)), ("A2", (7, 4)), ("Bb2", (7, 4)), ("C3", (7, 4)), ("C3", (7, 4)), ("Eb3", (7, 4)), ("A2", (7, 4))]
    bars = menace * 2 + climb + menace
    ostinato(piece, bars, 0.4)
    for bar, (root, _) in enumerate(bars):
        note = pitch(root) - 12
        note += 12 if note < 31 else 0
        for beat, loud in [(0, 0.5), (0.75, 0.32), (1.5, 0.42), (3, 0.42), (3.5, 0.34)]:
            piece.add(bass(note, 0.25), bar * 4 + beat, loud, 0, 0.03, loose=0.002)
        for beat, loud in [(0, 0.65), (0.75, 0.32), (1.5, 0.45), (3, 0.38)]:
            piece.add(drum(54, 0.9, 0.4, bar % 3), bar * 4 + beat, loud, 0, 0.22, loose=0.002)
        for beat in (2, 3.5):
            piece.add(drum(135, 0.35, 0.9, bar % 5), bar * 4 + beat, 0.3 if beat == 2 else 0.15, 0.2, 0.25, loose=0.002)
        if bar % 2 == 0:
            piece.chord(f"{root} {'A3' if root[0] == 'D' else 'G3' if root[:2] in ('Eb', 'C3', 'G2') else 'F3' if root[0] == 'B' else 'E3'} D4", voices, bar * 4, 8, 0.2, wet=0.55)
        if bar % 8 == 7:
            for index in range(8):
                piece.add(drum(130 - index * 9, 0.4, 0.7, index), bar * 4 + 2 + index * 0.25, 0.2 + 0.035 * index, 0.6 - index * 0.17, 0.25, loose=0.002)
    piece.tune(
        "-:32 | D3:1 A3:1 Ab3:1 D3:.4 -:.6 | -:4 | Eb3:1 Bb3:1 G3:2 | F3:1 Eb3:1 D3:2 | D3:1 A3:1 Ab3:1 D4:.4 -:.6 | -:4 | F3:2 D3:2 | E3:2 C#3:2 |"
        "G3:3 D3:1 | Bb3:4 | A3:3 E3:1 | D4:4 | E4:3 C4:1 | G4:4 | G4:2 Eb4:2 | E4:2 C#4:2 | A3:1 D4:1 E4:1 F4:.4 -:.6 | -:4 | Bb3:1 Eb4:1 F4:1 G4:.4 -:.6 | F4:1 Eb4:1 D4:2 | A3:1 D4:1 E4:1 F4:.4 -:.6", loud_horn, loud=0.36, side=-0.1, wet=0.35)
    piece.tune("-:64 | D5:3 Bb4:1 | G4:4 | E5:3 C#5:1 | F5:4 | G5:3 E5:1 | C5:4 | Bb5:2 G5:2 | A5:4", warm_strings, loud=0.28, side=0.25, wet=0.4)
    return piece


def farewell():
    """For Wick."""
    piece = Piece(56, 12, hall=3.6, darkness=0.65, loudness=-23)
    chords = ["D3 A3 F4", "C3 A3 F4", "Bb2 F3 D4", "F3 C4 A4", "G2 D3 Bb3", "D3 A3 F4", "E3 C4 G4", "A2 E3 C#4", "Bb2 F3 D4", "C3 G3 E4", "D3 A3 F4", "D3 A3 D4"]
    for bar, names in enumerate(chords):
        notes = names.split()
        for beat, index, loud in [(0, 0, 0.45), (1, 1, 0.26), (2, 2, 0.28), (3, 1, 0.22)]:
            piece.add(soft_piano(pitch(notes[index]), 1), bar * 4 + beat, loud, -0.15 + 0.15 * index, 0.32, loose=0.014)
        if bar >= 4 and bar % 2 == 0:
            piece.chord(names, pad, bar * 4, 8, 0.2)
    piece.tune(
        "-:4 | A4:1 D5:1 E5:1 F5:.4 -:.6 | -:2 D5:2 | C5:3 -:1 | Bb4:1 D5:1 G5:1 F5:.4 -:.6 | -:1 E5:1 D5:2 | C5:1 E5:1 G5:1 E5:.4 -:.6 | C#5:4 | D5:1.5 E5:.5 F5:2 | E5:1 D5:1 C5:2 | D5:4 | -:4", soft_piano, loud=0.62, side=0.1, wet=0.4)
    piece.tune("-:16 | D3:4 | F3:2 A3:2 | G3:4 | E3:4 | F3:2 D4:2 | C4:2 G3:2 | A3:6", cello, loud=0.32, side=-0.3, wet=0.5)
    return piece


def light():
    """The mountain, and the way home. The fourth note is allowed to stay."""
    piece = Piece(70, 20, hall=3.6, darkness=0.4, loudness=-20)
    chords = ["D3 A3 E4 F#4", "D3 A3 E4 F#4", "G2 D3 B3 F#4", "G2 D3 B3 F#4", "B2 F#3 A3 D4", "B2 F#3 A3 D4", "G2 D3 A3 B3", "A2 E3 A3 C#4",
              "D3 A3 E4 F#4", "F#3 A3 D4 E4", "G2 D3 B3 F#4", "A2 E3 C#4 E4", "B2 F#3 A3 D4", "G2 D3 B3 E4", "E3 G3 B3 D4", "A2 E3 G3 C#4",
              "G2 D3 B3 F#4", "A2 E3 C#4 E4", "D3 A3 E4 F#4", "D3 A3 D4 F#4"]
    arpeggio(piece, chords, harp, [0, 1, 2, 3, 5, 3, 2, 1], 0.5, 4, 0.34)
    for bar, names in enumerate(chords):
        notes = names.split()
        if bar % 2 == 0:
            for part in (0, 1):
                piece.chord(" ".join(chords[bar + part].split()[1:]), pad if bar < 8 else warm_strings, (bar + part) * 4, 4, 0.22 if bar < 8 else 0.3)
        piece.add(bass(pitch(notes[0]) - (12 if pitch(notes[0]) > 45 else 0), 3), bar * 4, 0.36, wet=0.1)
        if 8 <= bar < 18:
            piece.add(drum(66, 0.9, 0.12, bar % 3), bar * 4, 0.3, 0, 0.35)
            piece.add(drum(66, 0.9, 0.08, bar % 2), bar * 4 + 2.5, 0.17, 0, 0.35)
    words = ("A4:1 D5:1 E5:1 F5:.3 -:.7 | -:4 | A4:1 D5:1 E5:1 F#5:.3 -:.7 | D5:3 -:1 | D5:1 F#5:1 B5:1 A5:.3 -:.7 | F#5:2 D5:2 | E5:1.5 D5:.5 B4:2 | C#5:3 -:1 |"
             "A4:1 D5:1 E5:1 F#5:1 | F#5:2 E5:1 D5:1 | D5:1 G5:1 B5:1 A5:1 | A5:2 E5:2 | F#5:1.5 E5:.5 D5:2 | B4:1 D5:1 G5:2 | G5:1 F#5:1 E5:2 | E5:2 C#5:2 |"
             "B4:1 D5:1 F#5:2 | E5:2 C#5:2 | A4:1 D5:1 E5:1 F#5:5")
    piece.tune(words, piano, loud=0.62, side=0.1, wet=0.4)
    piece.tune("-:32 " + words[words.index("A4:1 D5:1 E5:1 F#5:1 ") :], warm_strings, loud=0.24, side=0.2, wet=0.45)
    piece.tune("-:32 | D4:4 | C#4:4 | B3:4 | C#4:4 | D4:4 | B3:4 | G3:4 | A3:4 | B3:4 | A3:4 | D4:7", cello, loud=0.26, side=-0.3, wet=0.45)
    piece.tune("-:4 | A5:1 D6:1 E6:1 F6:.3 -:.7 | -:64 | -:4 | A5:1 D6:1 E6:1 F#6:.3 -:.7", glass, loud=0.11, side=0.5, wet=0.75)
    return piece


PIECES = {piece.__name__: piece for piece in [title, home, camp, fields, woods, shore, cave, shadow, battle, boss, farewell, light]}
