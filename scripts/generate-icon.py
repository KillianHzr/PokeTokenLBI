#!/usr/bin/env python3
"""The app icon: an egg that is a Pokédex, with a terminal on its screen, lit like the app's own eggs (EggRenderer).

Usage: python3 scripts/generate-icon.py <out.png> [size=1024]   (needs Pillow)
At 32 px and below the egg fills the tile, with a plain screen: the prompt is unreadable there.
"""
import math
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter

W, BODY, OFF, RADIUS = 1024, 824, 100, 186   # Apple's macOS icon grid
PROMPT = ["1000000000000", "1100000000000", "0110000000000", "0011000000000", "0110000000000",
          "1100000011111", "1000000011111"]


def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))


def unit(v):
    n = math.sqrt(sum(a * a for a in v))
    return tuple(a / n for a in v)


def smooth(a, b, x):
    t = min(1, max(0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


LIGHT = unit((-.55, .62, .56))
HALF = unit((LIGHT[0], LIGHT[1], LIGHT[2] + 1))


def radius(y):
    return 0 if abs(y) >= 1 else .76 * math.sqrt(1 - y * y) * (1 - .2 * y)


def slope(y):
    s = max(1e-6, math.sqrt(max(0, 1 - y * y)))
    return .76 * ((-y / s) * (1 - .2 * y) - .2 * s)


def surface(x, y):
    """The shell's colour at a point, and whether it glows (no shading)."""
    seam = .2 if x < 0 else (.2 + x * .9 if x < .12 else .31)
    if abs(y - seam) < .02:
        return '#7d0f1c', False
    if abs(x) < .49 and -.6 < y < .07:
        return ('#141a30', True) if abs(x) < .41 and -.52 < y < -.01 else ('#eef1f5', False)
    return ('#f4554d' if y > seam else '#e03540'), False


def egg(height, small):
    n = height + 6
    im = Image.new('RGBA', (n, n))
    for py in range(n):
        for px in range(n):
            x, y = (px + .5 - n / 2) * 2 / height, (n / 2 - py - .5) * 2 / height
            r = radius(y)
            if r <= 0 or abs(x) >= r:
                continue
            color, glows = surface(x, y)
            color = rgb(color)
            if not glows:
                normal = unit((x, -r * slope(y), math.sqrt(r * r - x * x)))
                lit = sum(a * b for a, b in zip(normal, LIGHT))
                shade = (.58 + .42 * smooth(-.15, .4, lit)) * (.86 + .14 * smooth(-1, -.2, y))
                shine = max(0, sum(a * b for a, b in zip(normal, HALF))) ** 46 * .45 + (1 - max(0, normal[2])) ** 3 * .14
                color = tuple(int(min(255, v * shade + 255 * shine)) for v in color)
            im.putpixel((px, py), color + (255,))
    line = im.copy()
    for px in range(n):
        for py in range(n):
            near = ((px + 1, py), (px - 1, py), (px, py + 1), (px, py - 1))
            if not im.getpixel((px, py))[3] and any(0 <= a < n and 0 <= b < n and im.getpixel((a, b))[3] for a, b in near):
                line.putpixel((px, py), (40, 8, 14, 255))
    im = line.crop(line.getbbox())

    middle = im.width // 2
    lens = (middle - 7, 14)
    for i in range(-6, 7):
        for j in range(-6, 7):
            d = math.hypot(i, j)
            c = (47, 125, 240) if d <= 3.7 else (246, 249, 252) if d <= 5.4 else (125, 15, 28) if d <= 6.3 else None
            if c:
                im.putpixel((lens[0] + i, lens[1] + j), c + (255,))
    for i, j in ((-2, -1), (-1, -2), (-1, -1), (-2, -2)):
        im.putpixel((lens[0] + i, lens[1] + j), (200, 234, 255, 255))
    for k, c in enumerate(((255, 210, 63), (255, 157, 46), (109, 179, 255))):
        for i in range(2):
            for j in range(3):
                im.putpixel((lens[0] + 9 + k * 4 + i, lens[1] - 2 + j), c + (255,))
    if small:
        ImageDraw.Draw(im).rectangle((middle - 7, 34, middle + 6, 39), fill=(134, 232, 150, 255))
    else:
        for j, row in enumerate(PROMPT):
            for i, v in enumerate(row):
                if v == '1':
                    im.putpixel((middle - 7 + i, 33 + j), (134, 232, 150, 255))
    return im


def paint(img, color, mask, alpha=1.0):
    img.paste(Image.new('RGBA', img.size, color + (255,)), (0, 0), mask.point(lambda v: int(v * alpha)))


def ellipse(box, blur):
    m = Image.new('L', (W, W))
    ImageDraw.Draw(m).ellipse(box, fill=255)
    return m.filter(ImageFilter.GaussianBlur(blur))


def icon(small=False):
    top, bottom = rgb('#4b5f9e'), rgb('#161c3d')
    column = Image.new('RGBA', (1, W))
    for y in range(W):
        t = min(1, max(0, (y - OFF) / BODY))
        column.putpixel((0, y), tuple(int(a + (b - a) * t) for a, b in zip(top, bottom)) + (255,))
    img = column.resize((W, W))
    paint(img, rgb('#9fc4ff'), ellipse((292, 270, 732, 710), 120), .45)

    art = egg(56, small)
    cell = 13 if small else 11
    art = art.resize((art.width * cell, art.height * cell), Image.NEAREST)
    foot = 506 + art.height // 2
    half = int(art.width * .42)
    paint(img, (0, 0, 0), ellipse((512 - half, foot - 26, 512 + half, foot + 26), 12), .42)
    img.alpha_composite(art, (512 - art.width // 2, 506 - art.height // 2))

    big = Image.new('L', (W * 4, W * 4))
    ImageDraw.Draw(big).rounded_rectangle([OFF * 4, OFF * 4, (OFF + BODY) * 4, (OFF + BODY) * 4], RADIUS * 4, fill=255)
    tile = big.resize((W, W), Image.LANCZOS)
    paint(img, (255, 255, 255), ImageChops.subtract(tile, ImageChops.offset(tile, 0, 4)), .35)
    out = Image.new('RGBA', (W, W))
    out.putalpha(ImageChops.offset(tile, 0, 10).filter(ImageFilter.GaussianBlur(12)).point(lambda v: int(v * .3)))
    img.putalpha(tile)
    out.alpha_composite(img)
    return out


if __name__ == '__main__':
    size = int(sys.argv[2]) if len(sys.argv) > 2 else W
    image = icon(small=size <= 32)
    (image if size == W else image.resize((size, size), Image.LANCZOS)).save(sys.argv[1], optimize=True)
