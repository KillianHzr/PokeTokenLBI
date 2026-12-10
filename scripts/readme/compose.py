#!/usr/bin/env python3
"""The README's pictures and films, in English, Korean and Japanese.

The pages are the app's production views drawn with a sample save, sample usage and sample limits, never the
player's (Tests/TokedexTests/ReadmeShotsTests.swift): still pictures, and films taken picture by picture while what a
view shows moves (today's tokens climbing, the limits filling, the Pokédex filling, a battle replayed, an egg hatching,
two Pokémon fusing).
This script draws everything around them in pixel art after the app icon: the banner, the red handheld that holds the
pages, the section titles, the blue panels.

    export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
    export CFFIXED_USER_HOME=$(mktemp -d) PTB_STATE_DIR=$(mktemp -d)
    PTB_README_DIR=/tmp/readme/shots swift test --filter ReadmeShotsTests/testReadmePictures
    PTB_README_FILM_DIR=/tmp/readme/films swift test --filter ReadmeShotsTests/testReadmeFilms
    python3 scripts/readme/compose.py /tmp/readme/shots /tmp/readme/films      # writes assets/readme/

README_ONLY=<name> makes only the pictures whose name starts with it. Needs Pillow and img2webp (brew install webp).
"""
import math
import os
import shutil
import subprocess
import sys
import tempfile

from PIL import Image, ImageDraw

import banner
from pixel import (FRAME, button, GREEN, GREEN_DIM, LIGHTS, MIST, NIGHT, ROOT, SCREEN, SKY, WHITE, big, device, face_for,
                   heading, letters)

OUT = os.path.join(ROOT, "assets", "readme")
LANGUAGES = {"": "en", "-ko": "ko", "-ja": "ja"}
BEAT = 77   # milliseconds a picture: 13 a second
U = 4       # pixels a dot

TITLES = {
    "how": ("egg", {"en": "How it works", "ko": "어떻게 돌아가나요", "ja": "しくみ"}),
    "tracker": ("bolt", {"en": "Every token, counted", "ko": "모든 토큰을 셉니다", "ja": "すべてのトークンを数える"}),
    "pokedex": ("dex", {"en": "A Pokédex to fill", "ko": "채워 가는 도감", "ja": "埋めていく図鑑"}),
    "shop": ("candy", {"en": "Your tokens are currency", "ko": "쓴 토큰이 곧 재화", "ja": "使ったトークンが通貨に"}),
    "dungeons": ("sword", {"en": "Dungeons", "ko": "던전", "ja": "ダンジョン"}),
    "fusions": ("helix", {"en": "Fusions", "ko": "퓨전", "ja": "フュージョン"}),
    "world": ("star", {"en": "Villains, events and luck", "ko": "악당, 이벤트, 운", "ja": "悪の組織、イベント、運"}),
    "mac": ("mac", {"en": "On your Mac", "ko": "Mac 위에서", "ja": "Mac の上で"}),
    "install": ("box", {"en": "Install", "ko": "설치", "ja": "インストール"}),
    "privacy": ("lock", {"en": "Privacy", "ko": "프라이버시", "ja": "プライバシー"}),
    "thanks": ("heart", {"en": "Thanks", "ko": "감사의 말", "ja": "謝辞"}),
    "license": ("scroll", {"en": "License & disclaimer", "ko": "라이선스 & 면책", "ja": "ライセンス & 免責"}),
}
DOWNLOAD = {"en": "Download for macOS", "ko": "macOS용 다운로드", "ja": "macOS 版をダウンロード"}
STEPS = {
    "en": ["You code", "Tokedex counts", "Your Pokémon grows"],
    "ko": ["평소처럼 코딩", "Tokedex가 세고", "포켓몬이 자랍니다"],
    "ja": ["コードを書く", "Tokedex が数え", "ポケモンが育つ"],
}


def mix(a, b, t):
    return tuple(round(x + (y - x) * t) for x, y in zip(a, b))


# ------------------------------------------------------------------ inputs

def shot(folder, name):
    return Image.open(os.path.join(folder, name + ".png")).convert("RGB")


def film(folder, name):
    path = os.path.join(folder, name)
    return [os.path.join(path, n) for n in sorted(n for n in os.listdir(path) if n.endswith(".png"))]


class Reel:
    """A film's pictures, read when asked, cropped and scaled for one screen."""

    def __init__(self, paths, width, crop=None):
        self.paths, self.width, self.crop, self.cache = paths, width, crop, {}

    def __len__(self):
        return len(self.paths)

    def __getitem__(self, i):
        i = max(0, min(len(self.paths) - 1, i))
        if i not in self.cache:
            image = Image.open(self.paths[i]).convert("RGB")
            if self.crop:
                image = image.crop(self.crop)
            self.cache = {i: image.resize((self.width, round(image.height * self.width / image.width)), Image.LANCZOS)}
        return self.cache[i]


# ------------------------------------------------------------------ the blue panel

BAYER = banner.BAYER


def sky(width, height, glow=None, radius=8):
    """The icon's sky at one dot a pixel, in dithered bands, with stepped corners: `width` x `height` dots."""
    image = Image.new("RGBA", (width, height))
    px = image.load()
    for y in range(height):
        for x in range(width):
            t = y / max(1, height - 1) * 6
            band = int(t)
            step = 1 if (t - band) * 16 > BAYER[y % 4][x % 4] else 0
            colour = mix(SKY, NIGHT, min(6, band + step) / 6)
            if glow:
                g = max(0.0, 1 - math.hypot(x - glow[0], y - glow[1]) / glow[2])
                if g * 16 > BAYER[y % 4][x % 4] + 4:
                    colour = mix(colour, (120, 145, 215), 0.3 * g + 0.08)
            px[x, y] = colour + (255,)
    for i in range(int(width * height / 600)):
        x = int(abs(math.sin(i * 12.9898) * 43758.5453) % 1 * width)
        y = int(abs(math.sin(i * 78.233) * 12345.678) % 1 * height)
        px[x, y] = mix(SKY, WHITE, 0.4) + (255,)
    mask = Image.new("L", (width, height))
    d = ImageDraw.Draw(mask)
    for y in range(height):
        edge = min(y, height - 1 - y)
        inset = radius - round(math.sqrt(max(0, radius * radius - (radius - edge - 0.5) ** 2))) if edge < radius else 0
        d.line((inset, y, width - 1 - inset, y), fill=255)
    image.putalpha(mask)
    return image


def snap(v):
    return int(round(v / U)) * U


# ------------------------------------------------------------------ encoding

def encode(name, frames, lossless=False, quality=80, beat=BEAT, first=0):
    """An animated WebP. `first`: the picture it opens on, the one a reader who sees no motion keeps."""
    frames = frames[first:] + frames[:first]
    os.makedirs(OUT, exist_ok=True)
    folder = tempfile.mkdtemp()
    try:
        args = ["img2webp", "-loop", "0"] + (["-lossless"] if lossless else ["-lossy", "-q", str(quality)]) + ["-m", "4"]
        for i, image in enumerate(frames):
            path = os.path.join(folder, f"{i:04d}.png")
            image.save(path, compress_level=1)
            args += ["-d", str(beat), path]
        target = os.path.join(OUT, name)
        subprocess.run(args + ["-o", target], check=True, capture_output=True)
        print(f"{name:24} {frames[0].width}x{frames[0].height}  {len(frames)} pictures  {os.path.getsize(target) // 1024} KB")
    finally:
        shutil.rmtree(folder)


def still(name, image, quality=86):
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, name)
    if name.endswith(".png"):
        image.save(path, optimize=True)
    else:
        image.save(path, "WEBP", quality=quality, method=6)
    print(f"{name:24} {image.width}x{image.height}  {os.path.getsize(path) // 1024} KB")


# ------------------------------------------------------------------ strips: pages in handhelds on the sky

def strip(screens, frames=1, gap=72, margin=64, lift=None):
    """Handhelds side by side on a blue panel. `screens`: (source, width) pairs, a source being a still picture or a
    function of the picture's number. `lift`: how far each handheld stands above the bottom line."""
    shells = []
    for source, width in screens:
        sample = source(0) if callable(source) else source
        height = round(sample.height * width / sample.width)
        shell, hole = device(width, height, U)
        shells.append((source, width, shell, hole))
    lift = lift or [0] * len(shells)
    inner = sum(s[2].width for s in shells) + gap * (len(shells) - 1)
    tall = max(s[2].height + up for s, up in zip(shells, lift))
    width, height = snap(inner + 2 * margin), snap(tall + 1.5 * margin)
    panel = big(sky(width // U, height // U, glow=(width // U // 2, height // U // 3, width // U // 2)), U)
    pictures = []
    for f in range(frames):
        image = panel.copy()
        x = snap((width - inner) / 2)
        for (source, w, shell, (hx, hy, hw, hh)), up in zip(shells, lift):
            y = snap(height - 0.75 * margin - shell.height - up)
            image.alpha_composite(shell, (x, y))
            page = source(f) if callable(source) else source
            if page.width != w:
                page = page.resize((w, round(page.height * w / page.width)), Image.LANCZOS)
            image.paste(page, (x + hx + (hw - w) // 2, y + hy + (hh - page.height) // 2))
            x += shell.width + gap
        pictures.append(image)
    return pictures


# ------------------------------------------------------------------ how it works

HOW_TERMINAL = ["> fix login test", "  Read Login.swift", "  Edit Auth.swift", "  Run  swift test", "  Tests pass."]


def how_terminal(frame):
    w, h = 122, 92
    image = Image.new("RGBA", (w, h))
    d = ImageDraw.Draw(image)
    d.rectangle((0, 0, w - 1, h - 1), fill=FRAME + (255,))
    d.rectangle((2, 2, w - 3, h - 3), fill=SCREEN + (255,))
    for k, c in enumerate(LIGHTS):
        d.rectangle((6 + k * 5, 5, 7 + k * 5, 6), fill=c + (255,))
    typed = max(0, min(len(HOW_TERMINAL[0]), frame - 2))
    lines = [HOW_TERMINAL[0][:typed]] + [t for k, t in enumerate(HOW_TERMINAL[1:]) if frame >= 22 + k * 14]
    for k, text in enumerate(lines):
        if text:
            image.alpha_composite(letters(text, "mono", GREEN if k in (0, 4) else MIST), (5, 11 + k * 11))
    if typed < len(HOW_TERMINAL[0]) and (frame // 4) % 2 == 0:
        d.rectangle((6 + 6 * typed, 12, 10 + 6 * typed, 19), fill=GREEN + (255,))
    count = int(860_000 * min(1, max(0, (frame - 20) / 70)) ** 1.2)
    image.alpha_composite(letters("tokens", "mono", GREEN_DIM), (5, h - 15))
    image.alpha_composite(letters(f"{count:,}", "mono", GREEN), (53, h - 15))
    return image


def how(films, suffix, language):
    """1 you code, 2 Tokedex counts (Home, today's tokens climbing), 3 your Pokémon grows (an egg filling, hatching)."""
    crop = (0, 0, 720, 1010)
    home = Reel(film(films, "home" + suffix), 380, crop)
    egg = Reel(film(films, "egg" + suffix), 380, crop)
    frames = 104
    shell, hole = device(380, home[0].height, U)
    width = 1660
    height = snap(shell.height + 150)
    base = sky(width // U, height // U, glow=(width // U // 2, height // U // 2, 220))
    centres = [width // 6, width // 2, width * 5 // 6]
    for k, text in enumerate(STEPS[language]):
        key = Image.new("RGBA", (11, 12))
        dk = ImageDraw.Draw(key)
        dk.rectangle((0, 0, 10, 11), fill=FRAME + (255,))
        dk.rectangle((1, 1, 9, 10), fill=SCREEN + (255,))
        key.alpha_composite(letters(str(k + 1), "latin", GREEN, bold=True), (3, 0))
        words = letters(text, face_for(text, language), WHITE, shadow=SCREEN)
        total = key.width + 4 + words.width
        x = max(6, min(width // U - total - 6, centres[k] // U - total // 2))
        base.alpha_composite(key, (x, 8))
        base.alpha_composite(words, (x + key.width + 4, 8 + (12 - words.height) // 2 + 1))
    base_big = big(base, U)
    top = 96
    pictures = []
    for f in range(frames):
        image = base_big.copy()
        term = big(how_terminal(f), U)
        image.alpha_composite(term, (snap(centres[0] - term.width / 2), snap(top + (shell.height - term.height) / 2)))
        for k, reel in ((1, home), (2, egg)):
            x = snap(centres[k] - shell.width / 2)
            image.alpha_composite(shell, (x, top))
            page = reel[f]
            image.paste(page, (x + hole[0] + (hole[2] - page.width) // 2, top + hole[1] + (hole[3] - page.height) // 2))
        d = ImageDraw.Draw(image)
        for k in range(2):
            ax = (centres[k] + centres[k + 1]) // 2
            for j in range(3):
                colour = GREEN if (f // 2 + j) % 3 == 0 else GREEN_DIM
                x0, y0 = snap(ax - 24 + j * 16), snap(top + shell.height / 2)
                d.rectangle((x0, y0, x0 + 2 * U - 1, y0 + 2 * U - 1), fill=colour + (255,))
        pictures.append(image)
    return pictures


# ------------------------------------------------------------------ the menu bar and the pet

def menubar(shots):
    names = ["menubar-companion", "menubar-limit", "menubar-cost", "menubar-still"]
    items = [Image.open(os.path.join(shots, n + ".png")).convert("RGBA") for n in names]
    gap, pad = 28, 14
    width = sum(i.width + pad * 2 for i in items) + gap * (len(items) - 1)
    height = items[0].height
    canvas = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    x = 0
    for image in items:
        piece = Image.new("RGBA", (image.width + pad * 2, height), (0, 0, 0, 0))
        ImageDraw.Draw(piece).rounded_rectangle((0, 0, piece.width - 1, height - 1), 12, fill=(30, 32, 42, 235))
        piece.alpha_composite(image, (pad, 0))
        canvas.alpha_composite(piece, (x, 0))
        x += piece.width + gap
    return canvas


def desk(shots):
    """The menu bar item's four looks along the top of a piece of sky, the floating pet below it, moving: its film
    was taken every 50 ms, shown here at the README's 13 pictures a second."""
    bar = menubar(shots)
    folder = os.path.join(shots, "pet-frames")
    paths = sorted(n for n in os.listdir(folder) if n.endswith(".png"))
    width, height = 1000, 520
    base = big(sky(width // U, height // U, glow=(width // U // 2, height // U * 2 // 3, 90)), U)
    strap = Image.new("RGBA", (width - 2 * U * 4, 52 + 2 * U), (14, 16, 26, 170))
    base.alpha_composite(strap, (U * 4, U * 6))
    base.alpha_composite(bar, ((width - bar.width) // 2, U * 6 + U + 4))
    pictures = []
    total = len(paths) * 50
    for t in range(0, total, BEAT):
        image = base.copy()
        pet_frame = Image.open(os.path.join(folder, paths[min(len(paths) - 1, t // 50)])).convert("RGBA")
        pet_frame = pet_frame.resize((300, 300), Image.LANCZOS)
        image.alpha_composite(pet_frame, ((width - 300) // 2, height - 300 - U * 8))
        pictures.append(image)
    return pictures


# ------------------------------------------------------------------ everything

def main():
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    shots, films = sys.argv[1], sys.argv[2]
    os.makedirs(OUT, exist_ok=True)
    only = os.environ.get("README_ONLY")

    def want(name):
        return not only or name.startswith(only)

    for suffix, language in LANGUAGES.items():
        if want("h-"):
            for key, (mark, words) in TITLES.items():
                still(f"h-{key}{suffix}.png", heading(words[language], mark, language))
        if want("download"):
            still(f"download{suffix}.png", button(DOWNLOAD[language], language))
        if want("banner"):
            encode(f"banner{suffix}.webp", banner.frames(language), lossless=True, first=84)
        if want("how"):
            encode(f"how{suffix}.webp", how(films, suffix, language), quality=78, first=70)
        if want("tracker"):
            limits = Reel(film(films, "limits" + suffix), 360)
            encode(f"tracker{suffix}.webp",
                   strip([(lambda f: limits[f + 2], 360), (shot(shots, "breakdown" + suffix), 300)], frames=88,
                         lift=[0, 60]), quality=78, first=30)
        if want("pokedex"):
            dex = film(films, "dex" + suffix)
            evolve = Reel(film(films, "home" + suffix), 440, (0, 142, 720, 562))

            def dex_at(f):
                image = Image.open(dex[min(len(dex) - 1, max(0, (f - 6) // 5))]).convert("RGB")
                return image.resize((360, round(image.height * 360 / image.width)), Image.LANCZOS)
            encode(f"pokedex{suffix}.webp",
                   strip([(dex_at, 360), (lambda f: evolve[14 + f], 440)], frames=64, lift=[0, 260]), quality=78, first=46)
        if want("dungeons"):
            battle = Reel(film(films, "battle" + suffix), 380)
            encode(f"dungeons{suffix}.webp",
                   strip([(lambda f: battle[f], 380), (shot(shots, "expedition" + suffix), 300)], frames=46, lift=[0, 40]),
                   quality=78)
        if want("fusions"):
            # The showcase's helix and wall, beside the fusion Pokédex; it opens on "Fusions." over the wall.
            show = Reel(film(films, "fusion" + suffix), 360)
            encode(f"fusions{suffix}.webp",
                   strip([(lambda f: show[f], 360), (shot(shots, "fusiondex" + suffix), 320)], frames=len(show),
                         lift=[0, 60]), quality=62, first=len(show) - 4)
        if want("shop"):
            still(f"shop{suffix}.webp", strip([(shot(shots, "shop" + suffix), 320), (shot(shots, "bag" + suffix), 320),
                                               (shot(shots, "achievements" + suffix), 320)], lift=[0, 70, 0])[0])
        if want("world"):
            still(f"world{suffix}.webp", strip([(shot(shots, "ambush" + suffix), 320), (shot(shots, "advent" + suffix), 320),
                                                (shot(shots, "luck" + suffix), 320)], lift=[70, 0, 70])[0])
        if want("mac"):
            still(f"mac{suffix}.webp",
                  strip([(shot(shots, "settings" + suffix), 320), (shot(shots, "advanced" + suffix), 320)], lift=[0, 50])[0])
    if want("desk"):
        encode("desk.webp", desk(shots), quality=84)
    total = sum(os.path.getsize(os.path.join(OUT, f)) for f in os.listdir(OUT))
    print(f"assets/readme: {total / 1024 / 1024:.2f} MB")


if __name__ == "__main__":
    main()
