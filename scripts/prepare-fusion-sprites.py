#!/usr/bin/env python3
"""Builds the fusion sprite sheets Tokedex downloads, from a checkout of Infinite Fusion's game.

Usage: python3 scripts/prepare-fusion-sprites.py <infinitefusion-e18 checkout> <out dir> [first head] [last head]
Needs Pillow. Reads Graphics/Battlers/spritesheets_autogen, Graphics/CustomBattlers/spritesheets/spritesheets_custom
and Data/Sprite Credits.csv. Writes <out>/<head>.png for each head, a sheet of 96 px cells, 20 columns, the cell of a
body at its Infinite Fusion number: the community's main drawn sprite when there is one, else the game's composed
one. Writes <out>/credits.csv, the artist of each drawn sprite used.
"""
import csv
import os
import re
import sys

from PIL import Image

ROOT, OUT = sys.argv[1], sys.argv[2]
FIRST = int(sys.argv[3]) if len(sys.argv) > 3 else 1
LAST = int(sys.argv[4]) if len(sys.argv) > 4 else None
CELL, COLUMNS, AUTOGEN_COLUMNS = 96, 20, 10
AUTOGEN = os.path.join(ROOT, 'Graphics', 'Battlers', 'spritesheets_autogen')
CUSTOM = os.path.join(ROOT, 'Graphics', 'CustomBattlers', 'spritesheets', 'spritesheets_custom')
with open(os.path.join(ROOT, 'Data', 'Scripts', '001_Settings.rb'), encoding='utf-8') as f:
    COUNT = int(re.search(r'NB_POKEMON\s*=\s*(\d+)', f.read()).group(1))
LAST = LAST or COUNT

# The main drawn sprite of each fusion: the one without a letter when it is a main one, else the first lettered.
mains, artists = {}, {}
with open(os.path.join(ROOT, 'Data', 'Sprite Credits.csv'), encoding='utf-8', errors='replace') as f:
    for row in csv.reader(f):
        if len(row) < 3 or row[2].strip() != 'main':
            continue
        m = re.fullmatch(r'(\d+)\.(\d+)([a-z]*)', row[0].strip())
        if not m:
            continue
        key, letter = (int(m[1]), int(m[2])), m[3]
        if key not in mains or (letter < mains[key] if mains[key] else False) or letter == '':
            mains[key] = letter
            artists[key] = row[1].strip()


def cell(sheet, number, columns):
    x, y = (number % columns) * CELL, (number // columns) * CELL
    if sheet is None or y + CELL > sheet.height:
        return None
    sprite = sheet.crop((x, y, x + CELL, y + CELL))
    return sprite if sprite.getbbox() else None


def load(path):
    return Image.open(path).convert('RGBA') if os.path.exists(path) else None


os.makedirs(OUT, exist_ok=True)
used = []
rows = (COUNT + 1 + COLUMNS - 1) // COLUMNS
for head in range(FIRST, LAST + 1):
    autogen = load(os.path.join(AUTOGEN, f'{head}.png'))
    customs = {}
    out = Image.new('RGBA', (COLUMNS * CELL, rows * CELL))
    for body in range(1, COUNT + 1):
        sprite = None
        letter = mains.get((head, body))
        if letter is not None:
            if letter not in customs:
                customs[letter] = load(os.path.join(CUSTOM, str(head), f'{head}{letter}.png'))
            sprite = cell(customs[letter], body, COLUMNS)
            if sprite is not None:
                used.append((f'{head}.{body}{letter}', artists[(head, body)]))
        if sprite is None:
            sprite = cell(autogen, body, AUTOGEN_COLUMNS)
        if sprite is not None:
            out.paste(sprite, ((body % COLUMNS) * CELL, (body // COLUMNS) * CELL))
    out.save(os.path.join(OUT, f'{head}.png'), optimize=True)
    if head % 25 == 0:
        print(f'head {head}/{LAST}', flush=True)

with open(os.path.join(OUT, f'credits-{FIRST}-{LAST}.csv'), 'w', encoding='utf-8', newline='') as f:
    writer = csv.writer(f)
    writer.writerows(used)
print(f'done: heads {FIRST}-{LAST}, {len(used)} drawn sprites')
