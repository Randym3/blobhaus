"""Everything you hear once. Each function is named after its case in `Cue`, and gives back one sound, or a list of
variants of it when it is heard so often that the same one would get on your nerves.

Whatever has a pitch takes it from the scale that the music is in, D minor without sharp edges, so nothing clashes.
"""
import numpy as np

from sounds.instruments import (
    RATE, band, bell, dice, drum, fading, felt, filtered, high, horn, in_room, kalimba, low, noise, normal, pitch, pluck, shaped, strings, swept, tick, times,
)

EFFECTS = {}


def effect(loud, wet=0.12, hall=1.0, darkness=0.5):
    """`loud` is the peak in the file. The app turns everything down together, so these have to fit each other."""

    def keep(make):
        EFFECTS[make.__name__] = (make, loud, wet, hall, darkness)
        return make

    return keep


def together(*parts):
    """Lays sounds on top of each other. Each part is a sound, when it starts in seconds, and how loud it is."""
    whole = np.zeros(max(int(start * RATE) + len(sound) for sound, start, _ in parts))
    for sound, start, loud in parts:
        at = int(start * RATE)
        whole[at : at + len(sound)] += sound * loud
    return whole


def notes(instrument, names, gap, loud=1.0, *more):
    """A quick run of notes."""
    return together(*[(instrument(pitch(name), *more), index * gap, loud) for index, name in enumerate(names.split())])


def puff(seconds, bottom, top, half_life, attack=0.005, *seed):
    """Air."""
    return shaped(band(noise(seconds, *seed, 1), bottom, top) * fading(seconds, half_life), attack, seconds * 0.3)


def sliding_air(seconds, start, end, width=0.5, *seed):
    """Air that something moves through. The pitch of the noise slides."""
    air, step = noise(seconds, *seed, 2), 512
    sound = np.zeros(len(air))
    window = np.hanning(step * 2)
    for index in range(0, len(air) - step * 2, step):
        middle = start * (end / start) ** (index / len(air))
        sound[index : index + step * 2] += band(air[index : index + step * 2], middle * (1 - width / 2), min(20000, middle * (1 + width))) * window
    return normal(sound)


# MARK: Menus


@effect(0.16, 0.1)
def move():
    return kalimba(pitch("D5"), 0.25) * fading(0.25, 0.03)


@effect(0.32, 0.18)
def pick():
    return notes(kalimba, "A4 D5", 0.055)


@effect(0.26, 0.15)
def back():
    return notes(kalimba, "D5 A4", 0.055)


@effect(0.3, 0.1)
def refuse():
    return together((low(pluck(pitch("D3"), 0.4, 0.1), 700), 0, 1), (low(pluck(pitch("Eb3"), 0.4, 0.1), 700), 0.09, 0.9))


@effect(0.4, 0.2)
def buy():
    coins = [(bell(pitch(name), 0.6, 1.0), at, loud) for name, at, loud in [("A6", 0, 0.5), ("E6", 0.05, 0.7), ("D7", 0.11, 0.35)]]
    return together(*coins, (kalimba(pitch("D5")), 0.02, 0.5))


@effect(0.28, 0.08)
def page():
    """Paper that turns, and lands."""
    rustle = high(noise(0.34, 41), 1500) * np.interp(times(0.34), [0, 0.06, 0.2, 0.27, 0.34], [0, 0.5, 0.25, 1, 0])
    return shaped(rustle * (0.6 + 0.4 * low(noise(0.34, 42), 90) * 12), 0.01, 0.05)


# MARK: People


def murmur(name, seconds, vowels, breath=0.1, wobble=0.0):
    """One syllable of nothing. `vowels` are the two places where a throat rings."""
    base, time = 440 * 2 ** ((pitch(name) - 69) / 12), times(seconds)
    bend = 1 + 0.06 * np.sin(np.pi * time / seconds) + wobble * np.sin(2 * np.pi * 21 * time)
    phase = np.cumsum(base * bend) / RATE
    throat = sum(np.sin(2 * np.pi * phase * number) / number**1.1 for number in range(1, 16))
    sound = 0.6 * low(throat, base * 1.6) + sum(share * band(throat, middle * 0.8, middle * 1.25, 1) for middle, share in zip(vowels, (0.9, 0.35)))
    return shaped(low(sound + breath * band(noise(seconds, base), 1500, 5000), 5200), 0.014, seconds * 0.55)


@effect(0.12, 0.12, 0.6)
def murmurMochi():
    return [murmur(name, 0.085, vowels) for name, vowels in [("D4", (420, 1000)), ("E4", (380, 900)), ("C4", (520, 1150)), ("F4", (400, 800)), ("D4", (560, 1200))]]


@effect(0.14, 0.14, 0.6)
def murmurWick():
    """Old, low, and with a little crackle."""
    return [murmur(name, 0.11, vowels, 0.4, 0.02) for name, vowels in [("D3", (460, 900)), ("C3", (520, 1000)), ("E3", (420, 860)), ("A2", (560, 1050))]]


@effect(0.1, 0.14, 0.6)
def murmurSorrel():
    """Quick and high, like wings that talk."""
    return [murmur(name, 0.06, vowels, 0.25, 0.05) for name, vowels in [("A4", (600, 1900)), ("C5", (520, 2100)), ("G4", (640, 1700)), ("D5", (560, 2000))]]


@effect(0.2, 0.2)
def murmurClock():
    return [together((tick(700 + 90 * index, index), 0, 1), (murmur("D2", 0.13, (300 + 60 * index, 700), 0.1), 0, 0.8)) for index in range(3)]


# MARK: The story


@effect(0.34, 0.45, 3.2, 0.4)
def signal():
    """Long, long, long, short. The four notes the music is made of."""
    parts = []
    for name, start, length in [("A4", 0, 0.62), ("D5", 0.86, 0.62), ("E5", 1.72, 0.62), ("F5", 2.58, 0.2)]:
        parts.append((shaped(bell(pitch(name), 1.8, 0.15) * np.where(times(1.8) < length, 1, fading(1.8, 0.09) / 0.5 ** (length / 0.09)), 0.02, 0.2), start, 0.8))
        parts.append((shaped(strings(pitch(name), length, 0.06, 0.25, 0.1), 0.05, 0.2), start, 0.35))
    return together(*parts)


@effect(0.3, 0.1)
def paper():
    crackle = high(noise(0.5, 43), 1100) * np.clip(low(noise(0.5, 44), 40) * 9, 0, 1)
    return shaped(crackle, 0.02, 0.15)


@effect(0.45, 0.22, 1.4, 0.7)
def door():
    """A latch, old wood, and the night outside."""
    creak = sum(np.sin(2 * np.pi * np.cumsum(frequency * (1 + 0.18 * np.sin(5 * times(0.55)) + 0.03 * low(noise(0.55, 46), 30) * 8)) / RATE) for frequency in (310, 467, 641))
    creak = shaped(creak * (np.sin(2 * np.pi * np.cumsum(38 + 30 * times(0.55)) / RATE) > 0.2), 0.05, 0.2)
    return together((tick(500), 0, 0.7), (tick(380, 1), 0.07, 0.6), (low(creak, 1800) / 3, 0.16, 0.14), (drum(75, 0.6, 0.3), 0.86, 0.9), (tick(600, 2), 0.88, 0.4))


def gusts(seconds, bottom, top, *seed):
    slow = low(noise(seconds, *seed, 5), 0.6)
    slow = (slow - slow.min()) / np.ptp(slow)
    air = noise(seconds, *seed, 6)
    return shaped(band(air, bottom, bottom * 2.2) * (0.3 + slow) + band(air, top * 0.8, top * 1.3) * slow**2 * 0.5, seconds * 0.3, seconds * 0.4)


@effect(0.3, 0.3, 2.4)
def wind():
    return gusts(4.5, 170, 620, 47)


@effect(0.26, 0.4, 2.0, 0.2)
def glass():
    return together((bell(pitch("A5"), 2, 0.8), 0, 0.7), (bell(pitch("E6"), 2, 0.8), 0.03, 0.4))


@effect(0.5, 0.25, 1.5)
def flare():
    """Something catches fire."""
    return together((sliding_air(0.9, 300, 1800, 1.0, 51) * np.interp(times(0.9), [0, 0.12, 0.9], [0, 1, 0]), 0, 0.8), (low(noise(1.1, 52), 200) * fading(1.1, 0.2) * 4, 0.05, 0.5), (bell(pitch("D5"), 1.5, 0.2), 0.1, 0.25))


@effect(0.62, 0.35, 3.0, 0.4)
def blaze():
    """Wick, all at once."""
    time = times(5.0)
    roar = band(noise(5.0, 53), 60, 420) * 2.4 + band(noise(5.0, 54), 500, 2600) * 0.5
    roar *= np.interp(time, [0, 0.7, 1.6, 3.4, 5], [0, 0.35, 1, 0.8, 0]) * (0.85 + 0.15 * low(noise(5.0, 55), 9) * 20)
    singing = sum(strings(pitch(name), 3.4, 1.4, 1.5, 0.4) for name in ("D3", "A3", "D4", "F#4", "A4"))
    return together((normal(roar), 0, 0.5), (normal(singing), 0.1, 0.6))


@effect(0.4, 0.4, 2.4, 0.7)
def blowOut():
    """A flame goes out, and it is quieter than before."""
    return together((puff(0.5, 250, 1600, 0.07, 0.02, 56), 0, 1), (high(noise(1.6, 57), 4500) * fading(1.6, 0.35), 0.12, 0.05))


@effect(0.3, 0.2, 1.8)
def waves():
    time = times(5.0)
    swell = np.interp(time, [0, 1.5, 2.2, 5], [0, 1, 0.7, 0]) ** 1.5
    return shaped(band(noise(5.0, 58), 120, 900) * swell + high(noise(5.0, 59), 2500) * np.interp(time, [0, 1.3, 1.9, 4.2, 5], [0, 0.1, 0.5, 0.05, 0]) * 0.5, 0.3, 1)


@effect(0.3, 0.5, 2.8, 0.4)
def drip():
    drop = swept(620, 1450, 0.09, 1.6) * fading(0.09, 0.03)
    return together((shaped(drop, 0.003, 0.03), 0, 1), (shaped(swept(540, 1200, 0.08, 1.6) * fading(0.08, 0.025), 0.003, 0.03), 0.42, 0.45))


@effect(0.5, 0.25, 1.6, 0.7)
def growl():
    time = times(1.5)
    throat = np.sign(np.sin(2 * np.pi * np.cumsum(48 + 14 * np.sin(np.pi * time / 1.5) + 5 * low(noise(1.5, 61), 14) * 12) / RATE))
    sound = sum(share * band(throat + 0.4 * noise(1.5, 62), middle * 0.7, middle * 1.4, 1) for middle, share in [(130, 1), (330, 0.7), (720, 0.35)])
    return shaped(np.tanh(2 * normal(sound)), 0.18, 0.6)


@effect(0.6, 0.3, 2.6, 0.8)
def rumble():
    time = times(3.2)
    stones = np.zeros_like(time)
    luck = dice(63)
    for _ in range(26):
        hit = drum(int(luck.integers(45, 110)), 0.4, 0.5, int(luck.integers(0, 6)))
        at = int(luck.uniform(0.2, 2.6) * RATE)
        stones[at : at + len(hit)] += hit[: len(time) - at] * luck.uniform(0.05, 0.3)
    return shaped(low(noise(3.2, 64), 95, 3) * 3.2 * np.interp(time, [0, 0.7, 2, 3.2], [0, 1, 0.7, 0]) + stones, 0.2, 0.8)


@effect(0.22, 0.2)
def flutter():
    time = times(0.9)
    beat = np.clip(np.sin(2 * np.pi * np.cumsum(24 - 9 * time) / RATE), 0, 1) ** 2
    return shaped(band(noise(0.9, 65), 500, 3200) * beat * np.interp(time, [0, 0.1, 0.9], [0, 1, 0]), 0.02, 0.2)


@effect(0.6, 0.4, 4.0, 0.6)
def toll():
    """A big clock that is not on your side."""
    time = times(4.0)
    base = 146.83 / 2
    sound = sum(loud * np.sin(2 * np.pi * base * ratio * time + ratio) * 0.5 ** (time / life) for ratio, loud, life in [(1, 0.7, 1.2), (2, 1, 0.9), (2.4, 0.7, 0.7), (3, 0.4, 0.5), (4.02, 0.5, 0.45), (5.4, 0.25, 0.22), (8.2, 0.14, 0.1)])
    return shaped(sound + band(noise(4.0, 66), 800, 4000) * fading(4.0, 0.012) * 1.5, 0.002, 1)


@effect(0.3, 0.2)
def clockTick():
    return together((tick(1700), 0, 1), (tick(1250, 1), 0.5, 0.8), (tick(1700, 2), 1, 1), (tick(1250, 3), 1.5, 0.8))


@effect(0.3, 0.5, 3.0, 0.2)
def shimmer():
    return notes(lambda note: bell(note, 2.4, 0.5), "D5 A5 E6 F#6 A6 D7", 0.09, 0.5)


@effect(0.26, 0.05)
def scribble():
    time = times(1.3)
    strokes = np.abs(np.sin(2 * np.pi * np.cumsum(4.5 + 2.5 * np.sin(6 * time)) / RATE)) * (np.sin(2 * np.pi * 1.4 * time + 0.5) > -0.75)
    return shaped(band(noise(1.3, 67), 1600, 6500) * low(strokes, 60), 0.02, 0.1)


@effect(0.38, 0.45, 2.2, 0.2)
def spark():
    """Somebody at home finished something."""
    return together((notes(lambda note: bell(note, 2.2, 0.4), "A5 D6 F#6", 0.075, 0.6), 0, 1), (high(noise(0.5, 68), 6000) * fading(0.5, 0.06), 0, 0.12))


# MARK: On the road


@effect(0.13, 0.06, 0.6)
def step():
    return [together((low(noise(0.11, 70, index), 420 + 60 * index) * fading(0.11, 0.018) * 3, 0, 1), (puff(0.1, 1300, 4200, 0.02, 0.008, 71, index), 0.012, 0.18)) for index in range(4)]


@effect(0.42, 0.2)
def chest():
    return together((tick(650), 0, 0.7), (drum(110, 0.4, 0.5), 0.05, 0.5), (notes(kalimba, "D5 A5 D6", 0.07, 0.7), 0.13, 1))


@effect(0.5, 0.3, 2.0, 0.3)
def lid():
    """Heavy, and then light comes out."""
    creak = low(np.sin(2 * np.pi * np.cumsum(190 + 160 * times(0.7)) / RATE) * (np.sin(2 * np.pi * np.cumsum(28 + 26 * times(0.7)) / RATE) > 0), 1500)
    return together((drum(80, 0.5, 0.5), 0, 0.7), (tick(480), 0, 0.6), (shaped(creak, 0.1, 0.3), 0.1, 0.12), (notes(lambda note: bell(note, 2.2, 0.35), "D5 A5 D6 E6 A6", 0.085, 0.4), 0.55, 1), (normal(sum(strings(pitch(name), 1.2, 0.5, 1.0, 0.3) for name in ("D4", "A4", "E5"))), 0.45, 0.4))


@effect(0.36, 0.2)
def item():
    return notes(kalimba, "E5 A5", 0.07)


@effect(0.42, 0.15)
def pinHit():
    return together((tick(1500), 0, 1), (kalimba(pitch("A5"), 0.6), 0.01, 0.6), (drum(160, 0.2, 0.6), 0, 0.5))


@effect(0.42, 0.1)
def pinMiss():
    return together((tick(420), 0, 0.9), (tick(360, 1), 0.06, 0.8), (tick(300, 2), 0.13, 0.6), (low(pluck(pitch("Eb3"), 0.4, 0.2), 900), 0, 0.5))


def blink(seconds):
    return shaped(bell(pitch("D5"), seconds + 0.25, 0.12) * 0.6 + strings(pitch("D5"), seconds, 0.02, 0.25, 0.1)[: int((seconds + 0.25) * RATE)] * 0.5, 0.012, 0.22)


@effect(0.24, 0.2, 1.2)
def blinkLong():
    return blink(0.5)


@effect(0.24, 0.2, 1.2)
def blinkShort():
    return blink(0.17)


@effect(0.42, 0.25, 1.4)
def flag():
    cloth = band(noise(0.5, 73), 300, 1800) * np.abs(np.sin(2 * np.pi * 9 * times(0.5))) * fading(0.5, 0.2)
    return together((shaped(cloth, 0.02, 0.2), 0, 0.5), (notes(lambda note: horn(note, 0.12, 0.35), "A4 D5", 0.13, 0.5), 0.1, 1), (horn(pitch("A5"), 0.4, 0.3), 0.38, 0.45))


@effect(0.5, 0.25, 1.4)
def met():
    """They saw you."""
    return together((drum(60, 0.8, 0.5), 0, 0.9), (normal(sum(strings(pitch(name), 0.35, 0.02, 0.4, 0.7) for name in ("D3", "Eb4", "A3"))), 0, 0.6), (sliding_air(0.35, 500, 3000, 0.8, 74), 0, 0.2))


@effect(0.36, 0.15)
def away():
    return together(*[(EFFECTS["step"][0]()[index % 4], 0.085 * index, 1.2) for index in range(5)], (sliding_air(0.5, 700, 2400, 0.7, 75) * np.interp(times(0.5), [0, 0.2, 0.5], [0, 1, 0]), 0, 0.5))


# MARK: Fights. The body of a hit is a drum, and what it is made of lies on top.


def thump(low_pitch=62, hard=0.6, seconds=0.5):
    return np.tanh(1.8 * drum(low_pitch, seconds, hard)) * 0.8


@effect(0.6, 0.12)
def slash():
    return [together((sliding_air(0.2, 1500 + 200 * index, 5200, 0.7, 80, index) * np.interp(times(0.2), [0, 0.09, 0.2], [0, 1, 0]), 0, 0.7), (band(noise(0.2, 81, index), 2200, 7500) * fading(0.2, 0.022), 0.1, 0.8), (thump(130 + 12 * index, 0.9, 0.25), 0.1, 0.32), (bell(pitch("A6") + index, 0.5, 1), 0.1, 0.08)) for index in range(3)]


@effect(0.78, 0.18, 1.3, 0.6)
def smash():
    return together((thump(62, 0.9, 0.6), 0, 0.7), (low(noise(0.5, 82), 1900) * fading(0.5, 0.05) * 1.9, 0, 0.9), (puff(0.6, 500, 3000, 0.09, 0.01, 83), 0.04, 0.25))


@effect(0.7, 0.3, 2.4, 0.4)
def bolt():
    """Lightning: a tear, a crack, and the hills answer."""
    time = times(1.4)
    crackle = high(noise(1.4, 84), 900) * (dice(85).random(len(time)) > 0.985 - 0.3 * fading(1.4, 0.05)) * fading(1.4, 0.12)
    return together((crackle, 0, 1.2), (band(noise(0.3, 86), 700, 9000) * fading(0.3, 0.025), 0, 1), (low(noise(1.4, 87), 420, 2) * fading(1.4, 0.25) * 2.4, 0.03, 0.55), (thump(66, 0.6, 0.4), 0, 0.35))


@effect(0.68, 0.22, 1.6, 0.5)
def fire():
    return together((sliding_air(0.35, 250, 900, 1.0, 88) * np.interp(times(0.35), [0, 0.3, 0.35], [0, 1, 0.6]), 0, 0.5), (low(noise(1.2, 89), 520) * fading(1.2, 0.16) * 3.2, 0.2, 0.9), (band(noise(1.0, 90), 900, 4000) * fading(1.0, 0.1), 0.2, 0.4), (thump(70, 0.5, 0.5), 0.2, 0.5))


@effect(0.55, 0.35, 2.2, 0.15)
def ice():
    luck = dice(91)
    shards = [(bell(pitch(name) + 12, 0.9, 1.0), 0.12 + index * 0.028 + luck.random() * 0.02, 0.32 - 0.03 * index) for index, name in enumerate("E5 A5 D6 B5 E6 F6 A5".split())]
    return together((sliding_air(0.22, 5000, 9000, 0.5, 92), 0, 0.3), (high(noise(0.25, 93), 3500) * fading(0.25, 0.03), 0.12, 0.7), (thump(120, 0.5, 0.3), 0.12, 0.5), *shards)


@effect(0.42, 0.1)
def hurl():
    return sliding_air(0.32, 500, 1700, 0.8, 94) * np.interp(times(0.32), [0, 0.18, 0.32], [0, 1, 0])


@effect(0.5, 0.12)
def knife():
    return together((sliding_air(0.12, 3000, 7000, 0.6, 95), 0, 0.4), (band(noise(0.12, 96), 2500, 9000) * fading(0.12, 0.012), 0.07, 0.9), (bell(pitch("E7"), 0.4, 1), 0.07, 0.16), (thump(170, 0.8, 0.2), 0.07, 0.25))


@effect(0.72, 0.2, 1.4, 0.5)
def hammer():
    clang = sum(loud * np.sin(2 * np.pi * frequency * times(0.9)) * fading(0.9, life) for frequency, loud, life in [(311, 0.6, 0.14), (742, 0.5, 0.1), (1230, 0.35, 0.07), (2110, 0.2, 0.04)])
    return together((thump(70, 0.9, 0.5), 0, 0.6), (clang, 0, 0.5))


@effect(0.66, 0.2, 1.2)
def shot():
    return together((band(noise(0.3, 97), 400, 7000) * fading(0.3, 0.018), 0, 1), (thump(85, 0.8, 0.3), 0, 0.4), (tick(1900), 0.12, 0.2))


@effect(0.72, 0.3, 2.4, 0.8)
def quake():
    return together((EFFECTS["rumble"][0]()[: int(1.8 * RATE)] * np.linspace(1, 0, int(1.8 * RATE)), 0, 0.7), (thump(62, 0.9, 0.8), 0, 0.7), (thump(70, 0.9, 0.8), 0.17, 0.45), (low(noise(0.9, 105), 900) * fading(0.9, 0.12) * 2, 0, 0.6))


@effect(0.4, 0.3, 1.8, 0.4)
def charge():
    """Somebody takes a deep breath, and holds it."""
    time = times(1.0)
    rising = sum(np.sin(2 * np.pi * np.cumsum(base * 2 ** (time * 0.6)) / RATE) for base in (146.8, 220.6, 293.2)) * np.linspace(0, 1, len(time)) ** 2
    return shaped(rising / 3 + sliding_air(1.0, 400, 2600, 0.8, 98) * np.linspace(0, 1, len(time)) ** 2 * 0.5, 0.05, 0.08)


@effect(0.4, 0.4, 2.2, 0.3)
def heal():
    return together((notes(lambda note: bell(note, 1.8, 0.25), "D5 F5 A5 D6", 0.1, 0.55), 0, 1), (normal(sum(strings(pitch(name), 0.6, 0.35, 0.8, 0.25) for name in ("D4", "A4"))), 0, 0.4))


@effect(0.62, 0.12, 1.0, 0.7)
def hurt():
    return [together((thump(90 + 8 * index, 0.9, 0.35), 0, 0.55), (low(noise(0.25, 99, index), 2200) * fading(0.25, 0.035) * 1.8, 0, 0.9), (murmur("A3", 0.16, (640, 1100), 0.2), 0.05, 0.22)) for index in range(3)]


def ward(names, dull):
    metal = together(*[(bell(pitch(name), 1.2, 1.0), 0, 0.4) for name in names.split()])
    return together((thump(140, 0.9, 0.25), 0, 0.4), (metal, 0, 0.7) if not dull else (low(metal, 1500), 0, 0.5), (band(noise(0.15, 100), 1500, 6000) * fading(0.15, 0.015), 0, 0.5))


@effect(0.62, 0.25, 1.4, 0.3)
def block():
    """All of it. This has to feel good."""
    return ward("D6 A5 F#6", False)


@effect(0.52, 0.15)
def halfBlock():
    return ward("D5 A5", True)


@effect(0.82, 0.25, 1.6, 0.5)
def critical():
    return together((sliding_air(0.12, 900, 5000, 1.0, 101), 0, 0.3), (thump(64, 0.9, 0.7), 0.08, 0.6), (band(noise(0.4, 102), 700, 7000) * fading(0.4, 0.04), 0.08, 1), (notes(lambda note: bell(note, 1.2, 0.9), "D6 A6", 0.05, 0.3), 0.1, 0.8))


@effect(0.32, 0.08)
def miss():
    return sliding_air(0.26, 1400, 700, 0.8, 103) * np.interp(times(0.26), [0, 0.08, 0.26], [0, 1, 0])


@effect(0.5, 0.25, 1.4)
def fall():
    """One of them goes out, like a program that stops."""
    time = times(0.7)
    down = np.sin(2 * np.pi * np.cumsum(330 * 2 ** (-2.2 * time / 0.7)) / RATE) * fading(0.7, 0.2)
    return together((shaped(low(np.sign(down) * 0.3 + down, 1400), 0.005, 0.2), 0, 0.6), (thump(56, 0.4, 0.5), 0.3, 0.8), (puff(0.6, 400, 2400, 0.1, 0.02, 104), 0.3, 0.3))


def brass(names, length, force=0.5):
    return normal(sum(horn(pitch(name), length, force) for name in names.split()))


@effect(0.6, 0.3, 2.2, 0.35)
def won():
    """The four notes again, but proud."""
    parts = [(brass(names, length, 0.5), start, loud) for names, start, length, loud in [("D3 A3 D4 A4", 0, 0.13, 0.7), ("D3 A3 F4 D5", 0.19, 0.13, 0.75), ("C3 G3 G4 E5", 0.38, 0.13, 0.8), ("D3 A3 D4 F#4 F#5", 0.57, 1.1, 1.0)]]
    return together(*parts, (drum(62, 0.8, 0.4), 0, 0.6), (drum(62, 0.8, 0.4), 0.57, 0.9), (notes(lambda note: bell(note, 2.0, 0.4), "D6 F#6 A6", 0.07, 0.2), 0.6, 1))


@effect(0.52, 0.4, 2.6, 0.25)
def levelUp():
    return together((notes(lambda note: pluck(note, 2.0, 0.6), "D4 A4 D5 E5 F#5 A5 D6", 0.065, 0.7), 0, 1), (normal(sum(strings(pitch(name), 1.0, 0.3, 1.2, 0.4) for name in ("D4", "A4", "F#5"))), 0.25, 0.6), (bell(pitch("D7"), 2.0, 0.3), 0.46, 0.25))


@effect(0.5, 0.4, 3.0, 0.7)
def fainted():
    """The light goes on. You don't, for now."""
    return together((notes(lambda note: felt(note, 2.6, 0.9), "F4 E4 D4", 0.42, 0.8), 0, 1), (felt(pitch("D3"), 3.0, 0.9), 0.84, 0.8), (felt(pitch("A2"), 3.0, 0.9), 0.84, 0.6), (drum(48, 0.9, 0.05), 0, 0.6))


# `tick` is an instrument already.
EFFECTS["tick"] = EFFECTS.pop("clockTick")
