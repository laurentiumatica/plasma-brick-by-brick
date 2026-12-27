#!/usr/bin/env python3
"""Draws the Brick by Brick wallpaper: a dark wall with a few glowing outlines."""
import math
import random
import sys
from pathlib import Path

import cairo

OUT = Path(__file__).resolve().parent.parent / "wallpapers/BrickByBrick/contents"
ACCENT = (1, 170 / 255, 0)


def rounded(c, x, y, w, h, r):
    c.new_sub_path()
    for cx, cy, a in ((x + w - r, y + r, -90), (x + w - r, y + h - r, 0), (x + r, y + h - r, 90), (x + r, y + r, 180)):
        c.arc(cx, cy, r, math.radians(a), math.radians(a + 90))
    c.close_path()


def draw(width, height, path):
    random.seed(11)
    s = cairo.ImageSurface(cairo.FORMAT_RGB24, width, height)
    c = cairo.Context(s)
    u = height / 2160
    sky = cairo.LinearGradient(0, 0, width, height)
    sky.add_color_stop_rgb(0, 0.105, 0.125, 0.15)
    sky.add_color_stop_rgb(1, 0.06, 0.07, 0.085)
    c.set_source(sky)
    c.paint()
    lx, ly = width * 0.72, height * 0.62  # where the light falls
    bw, bh, gap = 344 * u, 128 * u, 20 * u
    rows = math.ceil(height / (bh + gap)) + 1
    for row in range(rows):
        y = row * (bh + gap) - bh * 0.4
        x = -bw * (0.5 if row % 2 else 1)
        while x < width:
            w = bw * random.choice((0.62, 1, 1, 1.38))
            d = math.hypot(x + w / 2 - lx, (y + bh / 2 - ly) * 1.25) / (height * 0.95)
            light = max(0, 1 - d) ** 1.6
            chance = random.random()
            rounded(c, x, y, w, bh, 8 * u)
            c.set_source_rgba(0.21, 0.24, 0.275, 0.22 + 0.5 * light + 0.06 * random.random())
            c.fill()
            lit = chance < 0.55 * light and y > 100 * u and y + bh < height - 100 * u  # keep clear of the panels
            if lit:
                for spread, alpha in ((44, 0.02), (30, 0.03), (18, 0.05), (9, 0.09)):
                    rounded(c, x, y, w, bh, 8 * u)
                    c.set_source_rgba(*ACCENT, alpha * (0.5 + light))
                    c.set_line_width(spread * u)
                    c.stroke()
            rounded(c, x, y, w, bh, 8 * u)
            c.set_source_rgba(*ACCENT, 0.95 if lit else 0.05 + 0.16 * light)
            c.set_line_width((5 if lit else 3) * u)
            c.stroke()
            x += w + gap
    path.parent.mkdir(parents=True, exist_ok=True)
    s.write_to_png(str(path))


if __name__ == "__main__":
    draw(3840, 2160, OUT / "images/3840x2160.png")
    draw(1080, 1920, OUT / "images/1080x1920.png")
    draw(500, 281, OUT / "screenshot.png")
