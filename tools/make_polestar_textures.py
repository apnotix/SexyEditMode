"""Erzeugt die eigenen Texturen des Themes "Polestar" in media/ (polestar-sky.tga, polestar-stars.tga, polestar-glow.tga, polestar-shadow.tga).

Aufruf:  python tools/make_polestar_textures.py
Alle sind weiß mit Alpha (das Theme färbt sie ein). Selbst gezeichnet, nach den Maßen der Oberfläche des Addons Polestar:
polestar-sky.tga     512x128, der Himmel: eine senkrechte Blende, oben voll, bei Zeile 32 auf 68 %, bei 64 auf 18 %, ab 112 klar (waagerecht gleichmäßig)
polestar-stars.tga   512x128, Sterne: etwa 100 winzige Punkte (meist 1 bis 3 Pixel), oben dichter und heller, dazu ein heller Stern mit Strahlenkreuz
polestar-glow.tga    64x64, ein runder weicher Schein (das Theme zeigt seine untere Hälfte als Lichtwurf und Dunst)
polestar-shadow.tga  64x64, der weiche Schatten eines Fensters: eine verlaufende, abgerundete Form (Rand bei Texel 20, klar bis 9, voll ab 31)
"""
import math
import os
import random

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "media")


def write_tga(name, pixels, w, h):
    data = bytearray()
    for y in range(h):
        for x in range(w):
            a = max(0.0, min(1.0, pixels[y][x]))
            data += bytes((255, 255, 255, int(round(a * 255))))
    header = bytes([0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0, w & 255, w >> 8, h & 255, h >> 8, 32, 0x28])
    os.makedirs(OUT, exist_ok=True)
    with open(os.path.join(OUT, name), "wb") as f:
        f.write(header + bytes(data))


def lerp_table(table, y):
    for (y0, a0), (y1, a1) in zip(table, table[1:]):
        if y0 <= y <= y1:
            return a0 + (a1 - a0) * (y - y0) / (y1 - y0)
    return table[-1][1]


def sky(w=512, h=128):
    # Deckkraft über die Zeilen, gemessen an Polestars Himmel (1024x128): 251, 232, 174, 95, 46, 21, 4, 0 bei 0, 16, ... 112
    table = [(0, 251), (16, 232), (32, 174), (48, 95), (64, 46), (80, 21), (96, 4), (112, 0), (127, 0)]
    return [[lerp_table(table, y) / 255.0] * w for y in range(h)]


def stars(w=512, h=128):
    rnd = random.Random(11)
    px = [[0.0] * w for _ in range(h)]
    bands = [60, 39, 34, 32, 21, 10, 4]          # Sterne je 16 Zeilen (Polestar, 1024 breit): oben dichter
    total = sum(bands)
    count = 100
    maxalpha = [190, 175, 137, 92, 82, 55, 51]    # hellster Punkt je Band
    for b, share in enumerate(bands):
        n = round(count * share / total)
        for _ in range(n):
            x = rnd.randrange(w)
            y = b * 16 + rnd.randrange(16)
            peak = min(maxalpha[b], 20 + rnd.random() ** 2.2 * maxalpha[b]) / 255.0
            px[y][x] = max(px[y][x], peak)
            if rnd.random() < 0.35:                 # ein paar Sterne sind 2 bis 3 Pixel groß
                for dx, dy, f in ((1, 0, 0.55), (-1, 0, 0.45), (0, 1, 0.4)):
                    xx, yy = (x + dx) % w, min(h - 1, y + dy)
                    px[yy][xx] = max(px[yy][xx], peak * f)
    # der helle Stern: Kern, weicher Hof und ein Strahlenkreuz (waagerecht lang, senkrecht kurz)
    cx, cy = 358, 28
    for y in range(max(0, cy - 20), min(h, cy + 20)):
        for x in range(cx - 52, cx + 52):
            dx, dy = x + 0.5 - cx, y + 0.5 - cy
            core = math.exp(-(dx * dx + dy * dy) / 3.0)
            halo = 0.35 * math.exp(-(dx * dx + dy * dy) / 60.0)
            hbeam = 0.75 * math.exp(-(dx / 38.0) ** 2 - (dy / 0.9) ** 2)
            vbeam = 0.6 * math.exp(-(dy / 12.0) ** 2 - (dx / 0.9) ** 2)
            v = max(core, halo, hbeam, vbeam) * 0.78
            xi = x % w
            px[y][xi] = max(px[y][xi], v)
    return px


def glow(n=64):
    px = [[0.0] * n for _ in range(n)]
    c = (n - 1) / 2.0
    for y in range(n):
        for x in range(n):
            d = math.hypot(x - c, y - c) / c
            px[y][x] = max(0.0, 1.0 - d) ** 2.2
    return px


def smoothstep(a, b, v):
    t = max(0.0, min(1.0, (v - a) / (b - a)))
    return t * t * (3 - 2 * t)


def shadow(n=64, half=12.0, radius=8.0):
    # abgerundetes Rechteck um die Mitte; die Kante liegt bei Texel 20 (32 - 12); Alpha 0 ab 11 Texeln außerhalb, 1 ab 11 innerhalb
    px = [[0.0] * n for _ in range(n)]
    c = n / 2.0
    for y in range(n):
        for x in range(n):
            qx = abs(x + 0.5 - c) - (half - radius)
            qy = abs(y + 0.5 - c) - (half - radius)
            sd = math.hypot(max(qx, 0.0), max(qy, 0.0)) + min(max(qx, qy), 0.0) - radius
            px[y][x] = 1.0 - smoothstep(-11.0, 11.0, sd)
    return px


if __name__ == "__main__":
    write_tga("polestar-sky.tga", sky(), 512, 128)
    write_tga("polestar-stars.tga", stars(), 512, 128)
    write_tga("polestar-glow.tga", glow(), 64, 64)
    write_tga("polestar-shadow.tga", shadow(), 64, 64)
    print("ok")
