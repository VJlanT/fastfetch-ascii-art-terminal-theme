#!/usr/bin/env python3
"""Draw the original demo picture used for the README screenshot (a synthwave sunset).

It is drawn on the 80 x 40 character grid of a logo, so every shape covers whole
characters, then scaled up. Writes a PPM image to standard output:

    python3 docs/make-demo-image.py | ffmpeg -f ppm_pipe -i - ~/Pictures/logos-in/SynthwaveSunset.jpg
"""
import math, sys

COLS, ROWS = 80, 40
CW, CH = 12, 24                         # pixels per character cell -> 960 x 960 image
HORIZON = 26
SUN_X, SUN_Y, SUN_R = 40, 14, 11.5      # sun centre (columns, rows) and radius in rows
GAPS = {16, 19, 21, 23, 25}             # rows cut out of the sun's lower half
STARS = {(6, 2), (15, 6), (70, 3), (63, 9), (9, 12), (75, 14), (24, 1), (57, 1), (2, 20)}

def mix(a, b, t):
    t = max(0.0, min(1.0, t))
    return tuple(round(a[i] + (b[i] - a[i]) * t) for i in range(3))

def ridge(c):                           # mountain height (rows) above the horizon at column c
    h = 4.0 + 2.2 * math.sin(c * 0.21 + 1.0) + 1.4 * math.sin(c * 0.53)
    side = abs(c - SUN_X) / 40
    return h * (0.15 + 0.85 * side ** 1.3)

def cell(c, r):
    if r < HORIZON:
        if (c, r) in STARS:
            return (210, 225, 255)
        if r >= HORIZON - ridge(c):                      # mountains
            top = r - (HORIZON - ridge(c)) < 1
            return (200, 80, 255) if top else (95, 30, 150)
        dx, dy = (c - SUN_X) / 2, r - SUN_Y              # cells are twice as tall as wide
        if math.hypot(dx, dy) <= SUN_R and r not in GAPS:
            return mix((255, 230, 80), (255, 40, 160), (r - (SUN_Y - SUN_R)) / (2 * SUN_R))
        return (0, 0, 0)
    d = r - HORIZON                                      # floor: perspective grid
    if r == HORIZON or d in (2, 5, 9, 13):
        return mix((200, 80, 255), (0, 240, 255), d / 13)
    for k in range(-12, 13):                              # lines from the vanishing point
        if round(SUN_X + k * (d + 1.5) * 1.6) == c:
            return mix((200, 80, 255), (0, 240, 255), d / 13)
    return (0, 0, 0)

grid = [[cell(c, r) for c in range(COLS)] for r in range(ROWS)]
out = bytearray()
for r in range(ROWS):
    line = b"".join(bytes(grid[r][c]) * CW for c in range(COLS))
    out += line * CH
sys.stdout.buffer.write(b"P6 %d %d 255\n" % (COLS * CW, ROWS * CH) + bytes(out))
