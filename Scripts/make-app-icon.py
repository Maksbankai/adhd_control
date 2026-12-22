#!/usr/bin/env python3
"""Draws the app icon: the thread from ThreadCurve.swift, knotted, on the warm-to-calm field.

Run from the repo root: python3 Scripts/make-app-icon.py (needs Pillow and NumPy).
"""
import math

import numpy as np
from PIL import Image, ImageDraw

SIZE = 1024
SCALE = 2
S = SIZE * SCALE
INK = (0x24, 0x18, 0x2F)
STOPS = [(0.0, 0xFFBE94), (0.45, 0xF7D6CF), (1.0, 0xCFE4F5)]
TANGLE, LENGTH, WIDTH, GAP = 0.905, 5700 * SCALE, 52 * SCALE, 16 * SCALE
SEGMENTS = 1400


def smoothstep(v):
    x = min(max(v, 0), 1)
    return x * x * (3 - 2 * x)


def thread():
    k, h = TANGLE, LENGTH / SEGMENTS
    weave, curl = 2.5 * k ** 0.75, 1.6 * k * k
    x = y = 0.0
    points = [(x, y)]
    for i in range(SEGMENTS):
        s = (i + 0.5) / SEGMENTS * 2 - 1
        ends = smoothstep((1 - abs(s)) / 0.3)
        angle = weave * ends * math.sin(3 * math.pi * s) + curl * ends * math.sin(math.pi / 2 * s)
        x += h * math.cos(angle)
        y += h * math.sin(angle)
        points.append((x, y))
    core = points[SEGMENTS // 5: SEGMENTS * 4 // 5]
    cx = (min(p[0] for p in core) + max(p[0] for p in core)) / 2
    cy = (min(p[1] for p in core) + max(p[1] for p in core)) / 2
    points = [(px - cx + S / 2, py - cy + S / 2) for px, py in points]
    return [(points[0][0] - S, points[0][1])] + points + [(points[-1][0] + S, points[-1][1])]


def crossings(points):
    """Index of the strand on top for every crossing, alternating over and under."""
    p = np.array(points)
    a, d = p[1:-2], p[2:-1] - p[1:-2]
    hits = []
    for i in range(len(a)):
        j = np.arange(i + 12, len(a))
        if not len(j):
            break
        cross = d[i, 0] * d[j, 1] - d[i, 1] * d[j, 0]
        cross = np.where(np.abs(cross) < 1e-9, 1e-9, cross)
        rel = a[j] - a[i]
        u = (rel[:, 0] * d[j, 1] - rel[:, 1] * d[j, 0]) / cross
        v = (rel[:, 0] * d[i, 1] - rel[:, 1] * d[i, 0]) / cross
        for n in np.nonzero((u >= 0) & (u < 1) & (v >= 0) & (v < 1))[0]:
            sine = abs(cross[n]) / (np.hypot(*d[i]) * np.hypot(*d[j[n]]))
            hits.append((i + 1, int(j[n]) + 1, sine))
    visits = sorted([(h[0], n) for n, h in enumerate(hits)] + [(h[1], n) for n, h in enumerate(hits)])
    top = {}
    for rank, (at, n) in enumerate(visits):
        if n not in top:
            i, j, _ = hits[n]
            top[n] = (j if i == at else i) if rank % 2 else at
    step = LENGTH / SEGMENTS
    return [(top[n], int((WIDTH * 0.85 + GAP) / max(0.45, h[2]) / step)) for n, h in enumerate(hits)]


def stroke(draw, points, width, fill):
    """Round strokes; the points lie close enough for circles to form a clean edge."""
    r = width / 2
    draw.line([points[0], points[1]], fill=fill, width=round(width))
    draw.line([points[-2], points[-1]], fill=fill, width=round(width))
    for x, y in points:
        draw.ellipse([x - r, y - r, x + r, y + r], fill=fill)


def field():
    t = np.linspace(0, 1, S)[:, None]
    diagonal = (t * 0.8 + t.T * 0.2)
    channels = [np.interp(diagonal, [at for at, _ in STOPS], [(c >> shift) & 0xFF for _, c in STOPS])
                for shift in (16, 8, 0)]
    return Image.fromarray(np.stack(channels, -1).round().astype(np.uint8))


def main():
    ground = field()
    points = thread()
    image = ground.copy()
    stroke(ImageDraw.Draw(image), points, WIDTH, INK)
    for at, reach in crossings(points):
        strand = points[max(0, at - reach): at + reach + 1]
        # The gap shows the field itself, so it is cut out with a mask.
        mask = Image.new("L", (S, S), 0)
        trim = min(len(strand) // 3, int(WIDTH / 2 / (LENGTH / SEGMENTS)))
        stroke(ImageDraw.Draw(mask), strand[trim: len(strand) - trim], WIDTH + 2 * GAP, 255)
        image.paste(ground, (0, 0), mask)
        stroke(ImageDraw.Draw(image), strand, WIDTH, INK)
    image.resize((SIZE, SIZE), Image.LANCZOS).save(
        "Steady/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png")


if __name__ == "__main__":
    main()
