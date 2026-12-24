"""Instruments made of nothing but math. Every note is a mono array of samples between about -1 and 1."""
from functools import lru_cache

import numpy as np
from scipy.signal import butter, fftconvolve, lfilter, sosfilt

RATE = 44100
NAMES = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def pitch(name):
    """Turns A4, Bb3 or F#5 into a number of half steps, where A4 is 69."""
    sharp = name.count("#") - name[1:].count("b")
    return NAMES[name[0]] + sharp + 12 * (int(name[-1]) + 1)


def hertz(half_step):
    return 440 * 2 ** ((half_step - 69) / 12)


def samples(seconds):
    return int(seconds * RATE + 1e-6)


def times(seconds):
    return np.arange(samples(seconds)) / RATE


def dice(*seed):
    return np.random.default_rng([abs(int(number * 1000)) for number in seed])


def noise(seconds, *seed):
    return dice(*seed).uniform(-1, 1, samples(seconds))


def filtered(sound, kind, edge, order=2):
    return sosfilt(butter(order, edge, kind, fs=RATE, output="sos"), sound)


def low(sound, edge, order=2):
    return filtered(sound, "lowpass", edge, order)


def high(sound, edge, order=2):
    return filtered(sound, "highpass", edge, order)


def band(sound, bottom, top, order=2):
    return filtered(sound, "bandpass", [bottom, top], order)


def shaped(sound, attack=0.005, release=0.05):
    """Softens both ends, so nothing clicks."""
    rise, fall = min(len(sound), int(attack * RATE)), min(len(sound), int(release * RATE))
    sound = sound.copy()
    if rise:
        sound[:rise] *= np.sin(np.linspace(0, np.pi / 2, rise)) ** 2
    if fall:
        sound[-fall:] *= np.cos(np.linspace(0, np.pi / 2, fall)) ** 2
    return sound


def swept(start, end, seconds, bend=1.0):
    """A sine that slides from one pitch to another."""
    along = np.linspace(0, 1, samples(seconds)) ** bend
    return np.sin(2 * np.pi * np.cumsum(start * (end / start) ** along) / RATE)


def fading(seconds, half_life):
    return 0.5 ** (times(seconds) / half_life)


# MARK: Struck and plucked


@lru_cache(maxsize=None)
def pluck(half_step, seconds=2.5, brightness=0.5, warmth=0.5):
    """A string: a burst of noise that runs around in a loop, and loses its edge on every round."""
    frequency = hertz(half_step)
    loop = RATE / frequency - 0.5
    whole = int(loop)
    part = loop - whole
    burst = low(dice(half_step, 1).uniform(-1, 1, whole + 1), 1800 + 7000 * brightness, 1)
    # Plucked a fifth of the way along, like a finger does it.
    burst = burst - np.roll(burst, max(1, whole // 5))
    start = np.zeros(samples(seconds))
    start[: len(burst)] = burst - burst.mean()
    keep = 0.5 ** (1 / (frequency * (0.35 + 1.3 * 220 / (frequency + 110))))
    loss = np.zeros(whole + 3)
    loss[0] = 1
    for offset, share in [(0, 0.5 * (1 - part)), (1, 0.5), (2, 0.5 * part)]:
        loss[whole + offset] -= keep * share
    string = lfilter([1], loss, start)
    body = band(string, 90, 260, 1) * 0.6 * warmth
    return normal(shaped(string + body, 0.001, 0.2))


@lru_cache(maxsize=None)
def felt(half_step, seconds=3.0, softness=0.6):
    """A piano with felt between hammer and string."""
    frequency, time = hertz(half_step), times(seconds)
    sound = np.zeros_like(time)
    luck = dice(half_step, 2)
    for number in range(1, 13):
        partial = frequency * number * np.sqrt(1 + 0.0004 * number**2)
        if partial > 9000:
            break
        loud = np.exp(-(number - 1) * (0.42 + 0.7 * softness)) * (1 if number % 7 else 0.2)
        life = 1.6 * (220 / frequency) ** 0.45 / (1 + 0.45 * (number - 1))
        # Two strings for each note, not quite the same. This is what makes a piano sing.
        for detuned in (1.0, 1.0006 + 0.0005 * luck.random()):
            sound += loud * np.sin(2 * np.pi * partial * detuned * time + luck.random() * 0.6) * (0.75 * 0.5 ** (time / (life * 0.35)) + 0.25 * 0.5 ** (time / (life * 1.6)))
    knock = low(noise(seconds, half_step, 3), 420) * 0.5 ** (time / 0.012) * 0.5
    return normal(shaped(sound + knock, 0.004, 0.3))


@lru_cache(maxsize=None)
def bell(half_step, seconds=3.5, hardness=0.5):
    """Glass or thin metal. The partials don't fit together, which is why it glitters."""
    frequency, time = hertz(half_step), times(seconds)
    sound = np.zeros_like(time)
    for ratio, loud, life in [(1, 1, 1), (2.0, 0.3, 0.7), (2.76, 0.42 * hardness, 0.42), (5.4, 0.28 * hardness, 0.2), (8.93, 0.16 * hardness, 0.1)]:
        if frequency * ratio < 15000:
            sound += loud * np.sin(2 * np.pi * frequency * ratio * time) * 0.5 ** (time / (0.75 * life * (880 / frequency) ** 0.3))
    return normal(shaped(sound, 0.002, 0.3))


@lru_cache(maxsize=None)
def kalimba(half_step, seconds=1.4):
    frequency, time = hertz(half_step), times(seconds)
    sound = np.sin(2 * np.pi * frequency * time) * 0.5 ** (time / 0.28)
    sound += 0.22 * np.sin(2 * np.pi * frequency * 5.4 * time) * 0.5 ** (time / 0.035)
    sound += 0.12 * np.sin(2 * np.pi * frequency * 2 * time) * 0.5 ** (time / 0.12)
    sound += low(noise(seconds, half_step, 5), 900) * 0.5 ** (time / 0.008) * 0.4
    return normal(shaped(sound, 0.002, 0.2))


# MARK: Bowed and blown


@lru_cache(maxsize=None)
def strings(half_step, seconds, attack=0.9, release=1.4, brightness=0.35, players=5):
    """A small section. Everybody is a little out of tune, and drifts."""
    frequency, time = hertz(half_step), times(seconds + release)
    luck = dice(half_step, seconds, 7)
    sound = np.zeros_like(time)
    for _ in range(players):
        drift = 1 + luck.normal(0, 0.0022) + 0.0022 * np.sin(2 * np.pi * luck.uniform(4.2, 5.6) * time + luck.uniform(0, 6)) * np.minimum(1, time / 0.8)
        phase = np.cumsum(frequency * drift) / RATE + luck.random()
        for number in range(1, 1 + min(18, int(7000 / frequency))):
            sound += np.sin(2 * np.pi * phase * number) / number ** (1.9 - 0.8 * brightness)
    sound = low(sound, 900 + 3800 * brightness)
    return normal(shaped(sound, attack, release))


@lru_cache(maxsize=None)
def cello(half_step, seconds, brightness=0.4):
    """One player, who starts straight and then lets the note swing."""
    frequency, release = hertz(half_step), 0.5
    time = times(seconds + release)
    swing = 0.0055 * np.clip((time - 0.25) / 0.6, 0, 1) * np.sin(2 * np.pi * 5.1 * time)
    phase = np.cumsum(frequency * (1 + swing - 0.02 * 0.5 ** (time / 0.03))) / RATE
    sound = sum(np.sin(2 * np.pi * phase * number + number) / number ** (1.45 - 0.4 * brightness) for number in range(1, 1 + min(24, int(6500 / frequency))))
    # The wood. It makes some pitches ring more than others.
    wood = sum(share * band(sound, middle * 0.85, middle * 1.18, 1) for middle, share in [(110, 0.6), (220, 0.8), (410, 0.7), (1100, 0.35), (2300, 0.2)])
    bow = band(noise(len(time) / RATE, half_step, 9), 1500, 5000) * 0.012 * np.max(np.abs(wood))
    return normal(shaped(low(wood + bow, 4200), 0.13, release))


@lru_cache(maxsize=None)
def flute(half_step, seconds, breath=0.5):
    """Wood, blown softly."""
    frequency, release = hertz(half_step), 0.18
    time = times(seconds + release)
    swing = 0.0045 * np.clip((time - 0.3) / 0.5, 0, 1) * np.sin(2 * np.pi * 4.7 * time)
    phase = np.cumsum(frequency * (1 + swing - 0.012 * 0.5 ** (time / 0.025))) / RATE
    sound = sum(loud * np.sin(2 * np.pi * phase * number) for number, loud in [(1, 1), (2, 0.16), (3, 0.1), (4, 0.025)])
    air = band(noise(len(time) / RATE, half_step, 11), frequency * 0.9, min(12000, frequency * 3.2), 1)
    sound = sound + air * 0.16 * breath * (1 + 2.5 * 0.5 ** (time / 0.04))
    return normal(shaped(sound, 0.055, release))


@lru_cache(maxsize=None)
def horn(half_step, seconds, force=0.6):
    """Low brass. The harder it is blown, the brighter it gets, and brightness comes a little late."""
    frequency, release = hertz(half_step), 0.16
    time = times(seconds + release)
    opening = np.clip(time / 0.07, 0, 1) * (0.7 + 0.3 * 0.5 ** (time / 0.3))
    sound = np.zeros_like(time)
    for detuned in (0.9985, 1.0, 1.0017):
        phase = np.cumsum(np.full_like(time, frequency * detuned)) / RATE
        for number in range(1, 1 + min(16, int(5000 / frequency))):
            sound += np.sin(2 * np.pi * phase * number) / number**0.7 * np.clip(opening * (4 + 10 * force) / number, 0, 1) ** 2
    return normal(shaped(low(sound, 900 + 2600 * force), 0.02, release))


@lru_cache(maxsize=None)
def choir(half_step, seconds, attack=0.8, release=1.2):
    """Voices that sing an open ah, far away."""
    base = strings(half_step, seconds, attack, release, 0.9, 6)
    return normal(sum(share * band(base, middle * 0.88, middle * 1.14, 1) for middle, share in [(650, 1), (1080, 0.6), (2600, 0.18)]) + 0.25 * low(base, 500))


@lru_cache(maxsize=None)
def bass(half_step, seconds):
    """Round, with just enough edge to be heard on small speakers."""
    frequency, time = hertz(half_step), times(seconds + 0.12)
    sound = np.sin(2 * np.pi * frequency * time) + 0.35 * np.sin(4 * np.pi * frequency * time) * 0.5 ** (time / 0.4) + 0.14 * np.sin(6 * np.pi * frequency * time) * 0.5 ** (time / 0.15)
    return normal(shaped(np.tanh(1.3 * sound) * 0.5 ** (time / 1.3), 0.008, 0.12))


# MARK: Drums


@lru_cache(maxsize=None)
def drum(low_pitch=70, seconds=0.7, slap=0.4, variant=0):
    """A skin over a wooden frame."""
    time = times(seconds)
    tone = np.sin(2 * np.pi * np.cumsum(low_pitch * (1 + 0.9 * 0.5 ** (time / 0.018))) / RATE) * 0.5 ** (time / (0.11 + 6 / low_pitch))
    ring = 0.3 * np.sin(2 * np.pi * low_pitch * 1.59 * time) * 0.5 ** (time / 0.05)
    hand = band(noise(seconds, low_pitch, variant), 300, 2600) * 0.5 ** (time / 0.014) * slap
    return normal(shaped(tone + ring + hand, 0.001, 0.1))


@lru_cache(maxsize=None)
def shaker(seconds=0.12, variant=0, bottom=5200):
    time = times(seconds)
    return normal(shaped(band(noise(seconds, 21, variant), bottom, 12000), 0.02, 0.05) * 0.5 ** (time / 0.035))


@lru_cache(maxsize=None)
def brush(seconds=0.22, variant=0):
    time = times(seconds)
    return normal(shaped(band(noise(seconds, 23, variant), 1800, 8000, 1), 0.012, 0.1) * 0.5 ** (time / 0.05))


@lru_cache(maxsize=None)
def tick(frequency=2100, variant=0):
    time = times(0.09)
    return normal(shaped(np.sin(2 * np.pi * frequency * time) * 0.5 ** (time / 0.006) + 0.5 * np.sin(2 * np.pi * frequency * 0.41 * time) * 0.5 ** (time / 0.012) + 0.3 * high(noise(0.09, 25, variant), 3000) * 0.5 ** (time / 0.003), 0.0005, 0.02))


# MARK: Rooms


def normal(sound, peak=1.0):
    return sound * (peak / max(1e-9, np.max(np.abs(sound))))


@lru_cache(maxsize=None)
def room(seconds, darkness=0.5, seed=1):
    """What a room answers to a clap, for the left and the right ear. High sounds die first."""
    length = seconds * 1.25
    time = times(length)
    sides = []
    for side in range(2):
        clap = noise(length, seed, side, 31)
        answer = np.zeros_like(time)
        for bottom, top, share in [(120, 500, 1.0), (500, 2000, 0.85 - 0.2 * darkness), (2000, 9000, 0.6 - 0.45 * darkness)]:
            answer += band(clap, bottom, top) * 10 ** (-3 * time / (seconds * share))
        # It takes a moment until the sound has found every wall.
        answer *= np.clip(time / 0.025, 0, 1)
        for bounce in range(6):
            answer[int((0.007 + 0.009 * bounce + 0.004 * dice(seed, side, bounce).random()) * RATE)] += 2.2 * 0.7**bounce
        sides.append(answer / np.sqrt(np.sum(answer**2)))
    return np.array(sides)


def in_room(sound, seconds=1.6, share=0.25, darkness=0.5):
    """Puts a mono or stereo sound in a room. It gets longer by what rings on."""
    stereo = np.atleast_2d(sound)
    if len(stereo) == 1:
        stereo = np.repeat(stereo, 2, axis=0)
    answer = np.array([fftconvolve(side, wall) for side, wall in zip(stereo, room(seconds, darkness))])
    answer[:, : stereo.shape[1]] += stereo * (1 - share) / share
    return answer * share
