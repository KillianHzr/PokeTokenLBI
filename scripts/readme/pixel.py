"""Pixel art for the README, after the app icon: its palette, its egg, pixel letters, small icons and the red handheld
that frames the app's own pages. Everything is drawn at one pixel per dot, then enlarged by a whole factor with
nearest-neighbour, so a dot stays a square."""
import functools
import math
import os

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))

# The icon's colours (assets/icon_1024.png, scripts/generate-icon.py).
OUTLINE = (40, 8, 14)
RED_LIGHT = (244, 85, 77)
RED = (224, 53, 64)
RED_DARK = (150, 34, 44)
SEAM = (125, 15, 28)
LENS = (47, 125, 240)
LENS_LIGHT = (200, 234, 255)
WHITE = (246, 249, 252)
LIGHTS = [(255, 210, 63), (255, 157, 46), (109, 179, 255)]
FRAME = (238, 241, 245)
FRAME_DARK = (150, 153, 158)
SCREEN = (20, 26, 48)
GREEN = (134, 232, 150)
GREEN_DIM = (60, 120, 84)
SKY = (75, 95, 158)
NIGHT = (22, 28, 61)
MIST = (184, 196, 230)


def big(image, factor):
    return image.resize((image.width * factor, image.height * factor), Image.NEAREST)


# ------------------------------------------------------------------ the egg

@functools.lru_cache(None)
def egg():
    """The icon's egg, one dot per pixel: 46 x 58, cut from assets/icon_1024.png (drawn there 11 pixels a dot)."""
    icon = Image.open(os.path.join(ROOT, "assets", "icon_1024.png")).convert("RGB")
    cols, rows, x0, y0, cell = 46, 58, 259, 187, 11
    grid = [[icon.getpixel((x0 + i * cell + 5, y0 + j * cell + 5)) for i in range(cols)] for j in range(rows)]
    # Outside the outline is the icon's sky: flood it from the edges.
    outside = set()
    stack = [(i, j) for i in range(cols) for j in (0, rows - 1)] + [(i, j) for j in range(rows) for i in (0, cols - 1)]
    while stack:
        i, j = stack.pop()
        if (i, j) in outside or not (0 <= i < cols and 0 <= j < rows) or grid[j][i] == OUTLINE:
            continue
        outside.add((i, j))
        stack += [(i + 1, j), (i - 1, j), (i, j + 1), (i, j - 1)]
    out = Image.new("RGBA", (cols, rows))
    for j in range(rows):
        for i in range(cols):
            if (i, j) not in outside:
                out.putpixel((i, j), grid[j][i] + (255,))
    return out


# ------------------------------------------------------------------ letters

FACES = {
    "latin": ("/System/Library/Fonts/Geneva.ttf", 10, 0),
    "mono": ("/System/Library/Fonts/Monaco.ttf", 10, 0),
    "ko": ("/System/Library/Fonts/AppleSDGothicNeo.ttc", 12, 0),
    "ja": ("/System/Library/Fonts/ヒラギノ角ゴシック W6.ttc", 12, 0),
}


def face_for(text, language="en"):
    if language in ("ko", "ja") and any(ord(c) > 0x2e7f for c in text):
        return language
    return "latin"


@functools.lru_cache(512)
def letters(text, face="latin", color=WHITE, bold=False, shadow=None, spacing=0):
    """A line of text, one dot per pixel, no antialiasing: the font's own bitmap at its smallest size. `spacing`
    adds dots between the letters."""
    path, size, index = FACES[face]
    font = ImageFont.truetype(path, size, index=index)
    width = math.ceil(font.getlength(text)) + 3 + spacing * len(text) + (1 if bold else 0)
    ascent, descent = font.getmetrics()
    image = Image.new("RGBA", (width, ascent + descent + 2))
    draw = ImageDraw.Draw(image)
    draw.fontmode = "1"
    for dx, dy, c in ([(1, 1, shadow)] if shadow else []) + [(0, 0, color)]:
        x = dx
        for ch in (text if spacing else [text]):
            draw.text((x, dy), ch, font=font, fill=c + (255,))
            if bold:
                draw.text((x + 1, dy), ch, font=font, fill=c + (255,))
            x += font.getlength(ch) + spacing + (1 if bold and spacing else 0)
    box = image.getbbox() or (0, 0, 1, 1)
    return image.crop((0, 0, box[2], image.height))


# ------------------------------------------------------------------ icons, 12 dots square

ICONS = {
    # A small egg with the lens and its screen.
    "egg": ("....kkkk....", "..kkrrrrkk..", ".krrbbrrrrk.", ".krbwbryork.", "krrbbrrrrrrk", "kssssssssssk",
            "krwwwwwwwwrk", "krwkkkkkkwrk", "krwkggkkkwrk", ".krwwwwwwrk.", "..kkrrrrkk..", "....kkkk...."),
    # Today's tokens: a lightning bolt.
    "bolt": ("......kkkk..", ".....kyyyk..", "....kyyyk...", "...kyyyk....", "..kyyyykkkk.", ".kyyyyyyyyk.",
             ".kkkkyyyyk..", "....kyyyk...", "...kyyyk....", "..kyyk......", "..kyk.......", "..kk........"),
    # The Pokédex: a red handheld.
    "dex": ("kkkkkkkkkk..", "krrbrryorrk.", "krrrrrrrrrk.", "kssssssssskk", "krwwwwwwwrkk", "krwkkkkkwrkk",
            "krwkgkkkwrkk", "krwkkkkkwrkk", "krwwwwwwwrkk", "krrrrrrrrrkk", "kkkkkkkkkkk.", ".kkkkkkkkk.."),
    # Rare Candy, in its wrapper.
    "candy": ("............", "............", "....kkkk....", "k..kpwwpk..k", "kkkpwppppkkk", "kpkppppppkpk",
              "kpkppppppkpk", "kkkppppppkkk", "k..kppppk..k", "....kkkk....", "............", "............"),
    # A sword, for the dungeons.
    "sword": ("..........kk", ".........kwk", "........kwk.", ".......kwk..", "......kwk...", "..k..kwk....",
              "..kkkwk.....", "...kyk......", "..kykkk.....", ".kyk..k.....", "kyk.........", "kk.........."),
    # A calendar.
    "calendar": (".k..k..k..k.", "kkkkkkkkkkkk", "krrrrrrrrrrk", "kkkkkkkkkkkk", "kwwwwwwwwwwk", "kwkwkwkwkwwk",
                 "kwwwwwwwwwwk", "kwkwkwrrkwwk", "kwwwwwrrwwwk", "kwkwkwkwkwwk", "kwwwwwwwwwwk", "kkkkkkkkkkkk"),
    # A laptop with the menu bar.
    "mac": ("............", ".kkkkkkkkkk.", ".kssssssssk.", ".kbbbbbbbbk.", ".kbbbbbrbbk.", ".kbbbbbbbbk.",
            ".kbbbbbbbbk.", ".kkkkkkkkkk.", "kwwwwwwwwwwk", "kwwwwwwwwwwk", ".kkkkkkkkkk.", "............"),
    # A lock, for privacy.
    "lock": ("....kkkk....", "...kwwwwk...", "..kwk..kwk..", "..kwk..kwk..", "..kwk..kwk..", ".kkkkkkkkkk.",
             ".kyyyyyyyyk.", ".kyyykkyyyk.", ".kyyykkyyyk.", ".kyyyyyyyyk.", ".kyyyyyyyyk.", ".kkkkkkkkkk."),
    # A box, to install.
    "box": ("............", "...kkkkkk...", "..kyyyyyyk..", ".kyyyyyyyyk.", "kkkkkkkkkkkk", "kooooooooook",
            "koooowwooook", "koooowwooook", "kooooooooook", "kooooooooook", "kkkkkkkkkkkk", "............"),
    # A star, for luck and events.
    "star": (".....kk.....", "....kyyk....", "....kyyk....", "kkkkkyykkkkk", "kyyyyyyyyyyk", ".kyyyyyyyyk.",
             "..kyyyyyyk..", "..kyyyyyyk..", ".kyyykkyyyk.", ".kyyk..kyyk.", "kyyk....kyyk", "kkk......kkk"),
    # A heart, for the thanks.
    "heart": ("............", ".kkk...kkk..", "krrrk.krrrk.", "krwrrkrrrrk.", "krwrrrrrrrk.", "krrrrrrrrrk.",
              ".krrrrrrrk..", "..krrrrrk...", "...krrrk....", "....krk.....", ".....k......", "............"),
    # A double helix, for the fusions.
    "helix": ("..kk....kk..", ".kpk....kbk.", ".kpkyyyykbk.", "..kpk..kbk..", "...kpkkbk...", "....kpbk....",
              "....kbpk....", "...kbkkpk...", "..kbk..kpk..", ".kbkyyyykpk.", ".kbk....kpk.", "..kk....kk.."),
    # A scroll, for the license.
    "scroll": ("............", ".kkkkkkkkk..", "kwwwwwwwwwk.", "kwkkkkkkwwk.", ".kwwwwwwwk..", ".kwkkkkkwk..",
               ".kwwwwwwwk..", ".kwkkkkwwk..", ".kwwwwwwwkk.", "kwwwwwwwwwwk", ".kkkkkkkkkk.", "............"),
}
INK = {"k": OUTLINE, "r": RED, "b": LENS, "w": WHITE, "y": LIGHTS[0], "o": LIGHTS[1], "s": SEAM, "g": GREEN,
       "x": (200, 255, 210), "p": (164, 108, 235)}


@functools.lru_cache(None)
def icon(name):
    rows = ICONS[name]
    image = Image.new("RGBA", (12, 12))
    for j, row in enumerate(rows):
        for i, c in enumerate(row[:12]):
            if c in INK:
                image.putpixel((i, j), INK[c] + (255,))
    return image


def heading(text, icon_name, language="en", factor=4):
    """A section title: a small terminal screen, the icon in its colours, the words in green."""
    word = letters(text, face_for(text, language), GREEN)
    mark = icon(icon_name)
    pad = 3
    height = max(16, word.height + 4)
    width = 1 + pad + mark.width + 5 + word.width + pad + 1
    image = Image.new("RGBA", (width + 1, height + 1))
    draw = ImageDraw.Draw(image)
    # The screen's frame, light above and left, grey below and right, then the screen, its corners cut.
    draw.rectangle((1, 0, width - 1, height - 1), fill=FRAME + (255,))
    draw.rectangle((0, 1, width, height - 2), fill=FRAME + (255,))
    draw.line((1, height, width - 1, height), fill=FRAME_DARK + (255,))
    draw.line((width, 2, width, height - 1), fill=FRAME_DARK + (255,))
    draw.rectangle((2, 2, width - 2, height - 3), fill=SCREEN + (255,))
    image.alpha_composite(mark, (1 + pad, (height - mark.height) // 2))
    image.alpha_composite(word, (1 + pad + mark.width + 5, (height - word.height) // 2 + 1))
    return big(image, factor)


def button(text, language="en", factor=4):
    """The download button: a red key of the handheld, the egg on its little screen, the words in white."""
    word = letters(text, face_for(text, language), WHITE, shadow=OUTLINE)
    mark = icon("egg")
    pad, screen, h = 5, 16, 26
    w = pad + screen + 7 + word.width + pad + 2
    image = Image.new("RGBA", (w + 2, h + 3))
    draw = ImageDraw.Draw(image)
    # Shadow, outline, the key's dark lower edge, its face, a light line along the top.
    stepped(draw, (2, 3, w + 1, h + 2), 5, (0, 0, 0, 70))
    stepped(draw, (0, 0, w - 1, h - 1), 5, OUTLINE + (255,))
    stepped(draw, (1, 1, w - 2, h - 2), 4, RED_DARK + (255,))
    stepped(draw, (1, 1, w - 3, h - 4), 4, RED + (255,))
    draw.line((6, 2, w - 8, 2), fill=RED_LIGHT + (255,))
    # The little screen with the egg, as on the icon.
    top = (h - 2 - screen) // 2
    draw.rectangle((pad, top, pad + screen - 1, top + screen - 1), fill=OUTLINE + (255,))
    draw.rectangle((pad + 1, top + 1, pad + screen - 2, top + screen - 2), fill=SCREEN + (255,))
    image.alpha_composite(mark, (pad + 2, top + 2))
    image.alpha_composite(word, (pad + screen + 7, (h - 2 - word.height) // 2 + 1))
    return big(image, factor)


# ------------------------------------------------------------------ the handheld

def stepped(draw, box, radius, fill):
    """A rectangle with corners cut in steps, as a pixel artist rounds them."""
    x0, y0, x1, y1 = box
    for y in range(y0, y1 + 1):
        inset = 0
        top, bottom = y - y0, y1 - y
        edge = min(top, bottom)
        if edge < radius:
            inset = radius - round(math.sqrt(max(0, radius * radius - (radius - edge - 0.5) ** 2)))
        draw.line((x0 + inset, y, x1 - inset, y), fill=fill)


def device(screen_w, screen_h, unit):
    """The red handheld of the icon, holding a screen of `screen_w` x `screen_h` pixels, its dots `unit` pixels
    wide. Returns the picture and where the screen goes in it."""
    sw, sh = math.ceil(screen_w / unit), math.ceil(screen_h / unit)
    side, lid, foot, bezel = 6, 18, 10, 2
    w, h = sw + 2 * (side + bezel), sh + lid + foot + 2 * bezel
    image = Image.new("RGBA", (w + 2, h + 3))
    draw = ImageDraw.Draw(image)
    # Shadow, outline, body, its light and dark edges, the lid above the seam.
    stepped(draw, (2, 3, w + 1, h + 2), 7, (0, 0, 0, 70))
    stepped(draw, (0, 0, w - 1, h - 1), 7, OUTLINE + (255,))
    stepped(draw, (1, 1, w - 2, h - 2), 6, RED_DARK + (255,))
    stepped(draw, (1, 1, w - 4, h - 4), 6, RED + (255,))
    stepped(draw, (1, 1, w - 4, lid - 1), 6, RED_LIGHT + (255,))
    draw.line((2, lid - 1, w * 2 // 3, lid - 1), fill=SEAM + (255,))
    draw.line((w * 2 // 3, lid - 2, w - 3, lid - 2), fill=SEAM + (255,))
    draw.point((w * 2 // 3, lid - 1), fill=SEAM + (255,))
    draw.line((3, 3, 3, h - 8), fill=RED_LIGHT + (255,))
    # The lens and the three lights.
    cx, cy = side + 6, lid // 2
    for j in range(-7, 8):
        for i in range(-7, 8):
            d = math.hypot(i, j)
            c = LENS if d <= 3.6 else WHITE if d <= 5.3 else SEAM if d <= 6.2 else None
            if c:
                draw.point((cx + i, cy + j), fill=c + (255,))
    for i, j in ((-2, -1), (-1, -2), (-1, -1), (-2, -2)):
        draw.point((cx + i, cy + j), fill=LENS_LIGHT + (255,))
    for k, c in enumerate(LIGHTS):
        draw.rectangle((cx + 10 + k * 5, cy - 1, cx + 11 + k * 5, cy + 1), fill=c + (255,))
    # The screen's frame, lit like the icon's: light above and left, grey below and right.
    fx0, fy0 = side, lid
    fx1, fy1 = side + sw + 2 * bezel - 1, lid + sh + 2 * bezel - 1
    draw.rectangle((fx0, fy0, fx1, fy1), fill=FRAME + (255,))
    draw.line((fx0 + 1, fy1, fx1, fy1), fill=FRAME_DARK + (255,))
    draw.line((fx1, fy0 + 1, fx1, fy1), fill=FRAME_DARK + (255,))
    draw.rectangle((fx0 + bezel, fy0 + bezel, fx0 + bezel + sw - 1, fy0 + bezel + sh - 1), fill=SCREEN + (255,))
    # Below: two buttons and a speaker.
    by = fy1 + 3 + (foot - 6) // 2
    for k in range(2):
        draw.rectangle((side + 1 + k * 6, by, side + 4 + k * 6, by + 3), fill=RED_DARK + (255,))
        draw.line((side + 1 + k * 6, by, side + 4 + k * 6, by), fill=OUTLINE + (255,))
    for k in range(3):
        draw.line((w - side - 10, by + k * 2, w - side - 2, by + k * 2), fill=RED_DARK + (255,))
    out = big(image, unit)
    screen = ((side + bezel) * unit, (lid + bezel) * unit, sw * unit, sh * unit)
    return out, screen


def framed(page, width, unit=4, crop=None):
    """A page of the app in the handheld, `width` pixels wide on screen."""
    if crop:
        page = page.crop(crop)
    height = round(page.height * width / page.width)
    shell, (x, y, w, h) = device(width, height, unit)
    shown = page.convert("RGB").resize((width, height), Image.LANCZOS)
    shell.paste(shown, (x + (w - width) // 2, y + (h - height) // 2))
    return shell
