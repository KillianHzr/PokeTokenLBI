"""The README's banner, drawn dot by dot: a terminal works, its tokens fly into the icon's egg, which fills its ring,
wobbles, cracks and hatches into a silhouette with a "?", the way the app shows a Pokémon not met yet. Then the egg
comes back, and it starts again. 415 x 170 dots, each 4 pixels wide."""
import math

from PIL import Image, ImageDraw

from pixel import (FRAME, FRAME_DARK, GREEN, GREEN_DIM, LIGHTS, MIST, NIGHT, OUTLINE, SCREEN, SKY, WHITE, big, egg,
                   face_for, letters)

W, H, FACTOR = 415, 170, 4
FRAMES = 130
BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]

PITCH = {
    "en": ["Your AI coding tokens, hatched into Pokémon.", "A precise token tracker underneath."],
    "ko": ["AI 코딩 토큰이 포켓몬으로 부화합니다.", "그 아래엔 정확한 토큰 트래커."],
    "ja": ["AIコーディングのトークンが、ポケモンに孵る。", "その下には、正確なトークントラッカー。"],
}
REQUEST = "> fix the flaky login test"
TOOL_LINES = [(34, "  Read  LoginTests.swift"), (46, "  Edit  Session.swift"), (58, "  Run   swift test"),
              (70, "  All tests pass.")]
EGG_CENTER = (330, 92)
RING = 62
SOURCE = (176, 151)

# The creature that hatches: an original silhouette (not any Pokémon), 34 x 38 dots, and its "?".
SILHOUETTE = [
    "......##..............##..........",
    ".....####............####.........",
    ".....#####..........#####.........",
    "......#####........#####..........",
    "......######......######..........",
    ".......######....######...........",
    ".......##################.........",
    "......####################........",
    ".....######################.......",
    "....########################......",
    "....########################......",
    "...##########################.....",
    "...##########################.....",
    "...##########################.....",
    "...##########################.....",
    "....########################......",
    "....########################......",
    ".....######################.......",
    "..#########################.......",
    ".###########################......",
    "##############################....",
    "###..######################..##...",
    "##...######################...#...",
    ".....######################.......",
    ".....######################.......",
    ".....######################.......",
    "......####################........",
    "......####################........",
    ".......##################.........",
    ".......######....######...........",
    "......#######....#######..........",
    ".....########....########.........",
    ".....#######......#######.........",
]
CRACK = [(23, 18), (22, 20), (24, 22), (21, 24), (23, 26), (20, 28), (22, 30), (25, 31), (27, 33), (26, 35)]


def lerp(a, b, t):
    return tuple(round(x + (y - x) * t) for x, y in zip(a, b))


def clamp(t):
    return max(0.0, min(1.0, t))


def background():
    """The icon's sky, in dithered bands, a soft light behind the egg, a few stars, the corners cut in steps."""
    image = Image.new("RGBA", (W, H))
    px = image.load()
    cx, cy = EGG_CENTER
    for y in range(H):
        for x in range(W):
            t = y / (H - 1) * 6
            band = int(t)
            step = 1 if (t - band) * 16 > BAYER[y % 4][x % 4] else 0
            colour = lerp(SKY, NIGHT, min(6, band + step) / 6)
            glow = max(0.0, 1 - math.hypot(x - cx, (y - cy) * 1.15) / 120)
            if glow * 16 > BAYER[y % 4][x % 4] + 4:
                colour = lerp(colour, (120, 145, 215), 0.35 * glow + 0.1)
            px[x, y] = colour + (255,)
    for i in range(40):
        x, y = int((math.sin(i * 12.9898) * 43758.5453 % 1) * W), int((math.sin(i * 78.233) * 12345.678 % 1) * H * 0.7)
        px[abs(x) % W, abs(y) % H] = lerp(SKY, WHITE, 0.45) + (255,)
    mask = Image.new("L", (W, H))
    d = ImageDraw.Draw(mask)
    r = 8
    for y in range(H):
        edge = min(y, H - 1 - y)
        inset = r - round(math.sqrt(max(0, r * r - (r - edge - 0.5) ** 2))) if edge < r else 0
        d.line((inset, y, W - 1 - inset, y), fill=255)
    image.putalpha(mask)
    return image


def terminal(frame):
    """The coding tool at work, its token counter at the bottom."""
    x0, y0, w, h = 14, 82, 200, 82
    image = Image.new("RGBA", (w, h))
    d = ImageDraw.Draw(image)
    d.rectangle((0, 0, w - 1, h - 1), fill=FRAME + (255,))
    d.line((1, h - 1, w - 1, h - 1), fill=FRAME_DARK + (255,))
    d.line((w - 1, 1, w - 1, h - 1), fill=FRAME_DARK + (255,))
    d.rectangle((2, 2, w - 3, h - 3), fill=SCREEN + (255,))
    for k, c in enumerate(LIGHTS):
        d.rectangle((6 + k * 5, 5, 7 + k * 5, 6), fill=c + (255,))
    reset = frame >= 124
    typed = 0 if reset else max(0, min(len(REQUEST), frame - 6))
    lines = [(REQUEST[:typed], GREEN)]
    for start, text in TOOL_LINES:
        if not reset and frame >= start:
            lines.append((text, GREEN if "pass" in text else MIST))
    for k, (text, colour) in enumerate(lines):
        if text:
            image.alpha_composite(letters(text, "mono", colour), (5, 10 + k * 10))
    # The cursor blinks where the next letter goes.
    if reset or typed < len(REQUEST):
        if (frame // 4) % 2 == 0:
            cx = 5 + 6 * typed + 1
            d.rectangle((cx, 11, cx + 4, 18), fill=GREEN + (255,))
    count = 0 if reset else int(1_204_331 * clamp((frame - 34) / 50) ** 1.3)
    image.alpha_composite(letters("tokens", "mono", GREEN_DIM), (5, h - 14))
    image.alpha_composite(letters(f"{count:,}", "mono", GREEN), (5 + 6 * 8, h - 14))
    return image, (x0, y0)


def ring(image, progress):
    cx, cy = EGG_CENTER
    px = image.load()
    for y in range(cy - RING - 3, cy + RING + 4):
        for x in range(cx - RING - 3, cx + RING + 4):
            d = math.hypot(x - cx, y - cy)
            if RING - 1.5 <= d <= RING + 1.5:
                angle = (math.atan2(x - cx, -(y - cy)) / (2 * math.pi)) % 1
                px[x, y] = (GREEN if angle <= progress and progress > 0 else (36, 46, 92)) + (255,)


def bezier(p0, p1, p2, t):
    return tuple((1 - t) ** 2 * a + 2 * (1 - t) * t * b + t * t * c for a, b, c in zip(p0, p1, p2))


def particles(image, frame):
    d = ImageDraw.Draw(image)
    for k in range(60):
        born = 36 + k * 0.8
        t = (frame - born) / 12
        if not 0 <= t <= 1:
            continue
        lift = 40 + (k * 37) % 50
        control = ((SOURCE[0] + EGG_CENTER[0]) / 2 + (k * 13) % 30 - 15, SOURCE[1] - lift - 60)
        for tail, colour in ((0.06, GREEN_DIM), (0.0, GREEN if k % 3 else WHITE)):
            x, y = bezier(SOURCE, control, EGG_CENTER, clamp(t - tail))
            d.rectangle((round(x), round(y), round(x) + 1, round(y) + 1), fill=colour + (255,))


def creature(frame):
    """The silhouette with its "?", bobbing."""
    sil = Image.new("RGBA", (34, 33))
    for j, row in enumerate(SILHOUETTE):
        for i, c in enumerate(row):
            if c == "#":
                sil.putpixel((i, j), (10, 10, 18, 255))
    mark = letters("?", "latin", WHITE, bold=True)
    sil.alpha_composite(mark, (13, 11))
    return big(sil, 2)


def dissolve(image, amount, phase=0):
    """Pixels vanish in the Bayer order: 0 keeps all, 1 keeps none."""
    out = image.copy()
    px = out.load()
    for y in range(out.height):
        for x in range(out.width):
            if (BAYER[(y // 2) % 4][(x // 2) % 4] + phase) % 16 < amount * 16:
                r, g, b, a = px[x, y]
                px[x, y] = (r, g, b, 0)
    return out


def frame_image(frame, base, language):
    image = base.copy()
    # Title and pitch.
    title = big(letters("Tokedex", "latin", WHITE, bold=True, shadow=SCREEN, spacing=1), 3)
    image.alpha_composite(title, (16, 10))
    for k, line in enumerate(PITCH[language]):
        image.alpha_composite(letters(line, face_for(line, language), MIST), (17, 50 + k * 13))
    term, at = terminal(frame)
    image.alpha_composite(term, at)
    progress = 0 if frame >= 124 else clamp((frame - 36) / 50)
    ring(image, progress)
    particles(image, frame)

    cx, cy = EGG_CENTER
    shell = egg().copy()
    if 78 <= frame < 98:
        d = ImageDraw.Draw(shell)
        shown = CRACK[:max(2, min(len(CRACK), (frame - 78) // 2 + 2))]
        d.line(shown, fill=OUTLINE + (255,))
    glow = clamp((frame - 40) / 50) if frame < 92 else 0
    if glow:
        flash = 0.12 * glow * (0.6 + 0.4 * math.sin(frame * 0.9))
        light = Image.new("RGBA", shell.size, WHITE + (0,))
        light.putalpha(shell.getchannel("A").point(lambda v: int(v * flash)))
        shell.alpha_composite(light)
    shell = big(shell, 2)
    wobble = 0
    if 64 <= frame < 92:
        strength = 1 + int(3 * clamp((frame - 64) / 26))
        wobble = [0, strength, 0, -strength][frame % 4]
    if frame < 92:
        image.alpha_composite(shell, (cx - shell.width // 2 + wobble, cy - shell.height // 2))
    elif frame < 98:
        # The white flash.
        t = (frame - 92) / 6
        d = ImageDraw.Draw(image)
        r = int(20 + 70 * t)
        for y in range(max(0, cy - r), min(H, cy + r + 1)):
            for x in range(max(0, cx - r), min(W, cx + r + 1)):
                if math.hypot(x - cx, y - cy) <= r and BAYER[y % 4][x % 4] < 16 * (1.1 - t * 0.6):
                    image.putpixel((x, y), WHITE + (255,))
    else:
        bob = [0, 0, -1, -1, 0, 0, 1, 1][frame % 8]
        sil = creature(frame)
        if frame >= 120:
            sil = dissolve(sil, (frame - 120) / 6)
        image.alpha_composite(sil, (cx - sil.width // 2, cy - sil.height // 2 + 6 + bob))
        if frame >= 122:
            back = dissolve(shell, 1 - (frame - 122) / 8, phase=7)
            image.alpha_composite(back, (cx - shell.width // 2, cy - shell.height // 2))
        # Sparkles around it, for a moment.
        if frame < 112:
            d = ImageDraw.Draw(image)
            for k in range(8):
                a = k * math.pi / 4 + frame * 0.15
                r = 44 + (frame - 98) * 1.5
                x, y = cx + r * math.cos(a), cy + r * math.sin(a)
                d.point((round(x), round(y)), fill=WHITE + (255,))
    return big(image, FACTOR)


def frames(language):
    base = background()
    return [frame_image(f, base, language) for f in range(FRAMES)]
