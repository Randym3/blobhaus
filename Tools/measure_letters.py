"""Measures how much ink each character has in each of its six parts, two across and three down.

Prints the numbers for `Sources/BlobhausCore/Depth/LetterShapes.swift`, which picks the character that looks most like a spot of the world.
Usage: python3 Tools/measure_letters.py
"""
import numpy as np

from render_frames import LETTER, character

WIDTH, HEIGHT = 40, 70

numbers = []
for code in range(33, 127):
    ink = np.asarray(character(code, WIDTH, HEIGHT, WIDTH / LETTER)) / 255
    for row in range(3):
        for half in range(2):
            part = ink[row * HEIGHT // 3:(row + 1) * HEIGHT // 3, half * WIDTH // 2:(half + 1) * WIDTH // 2]
            numbers.append(round(part.mean() * 255))
print(", ".join(map(str, numbers)))
