#!/usr/bin/env python3
"""Erzeugt alle Platzhalter-Grafiken für Frostlicht (res://art/*.png).

Alles wird hier per Code gezeichnet, damit das Projekt ohne externe Assets läuft.
Eigene Grafiken kannst du einfach unter dem gleichen Dateinamen in art/ ersetzen.
Benötigt: pip install pillow
Aufruf:   python3 tools/make_art.py
"""
import math
import os
import random

from PIL import Image, ImageDraw, ImageOps

OUT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art"))
os.makedirs(OUT, exist_ok=True)

OUTLINE = (34, 30, 54, 255)
CLEAR = (0, 0, 0, 0)


def new(w, h):
    img = Image.new("RGBA", (w, h), CLEAR)
    return img, ImageDraw.Draw(img)


def save(img, name):
    img.save(os.path.join(OUT, name))


def outline(img, color=OUTLINE):
    """Legt eine 1-Pixel-Kontur um alles Sichtbare."""
    w, h = img.size
    src = img.load()
    out = img.copy()
    dst = out.load()
    for y in range(h):
        for x in range(w):
            if src[x, y][3] == 0:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < w and 0 <= ny < h and src[nx, ny][3] > 200:
                        dst[x, y] = color
                        break
    return out


# ---------------------------------------------------------------- Boden
def make_ground(size=256):
    rnd = random.Random(11)
    levels = [(222, 234, 248), (227, 238, 250), (232, 242, 252), (237, 245, 254)]
    g = 16
    small = Image.new("L", (g, g))
    small.putdata([rnd.randrange(256) for _ in range(g * g)])
    tiled = Image.new("L", (g * 3, g * 3))
    for ox in range(3):
        for oy in range(3):
            tiled.paste(small, (ox * g, oy * g))
    big = tiled.resize((size * 3, size * 3), Image.BICUBIC).crop((size, size, size * 2, size * 2))
    big = ImageOps.autocontrast(big)
    img = Image.new("RGBA", (size, size))
    px, ip = big.load(), img.load()
    for y in range(size):
        for x in range(size):
            lvl = min(3, px[x, y] * 4 // 256)
            ip[x, y] = levels[lvl] + (255,)
    d = ImageDraw.Draw(img)

    def wrapped(cx, cy, rx, ry, col):
        for ox in (-size, 0, size):
            for oy in (-size, 0, size):
                d.ellipse([cx - rx + ox, cy - ry + oy, cx + rx + ox, cy + ry + oy], fill=col)

    for _ in range(26):  # kleine Verwehungen mit Schattenkante
        cx, cy = rnd.randrange(size), rnd.randrange(size)
        rx, ry = rnd.randint(6, 16), rnd.randint(2, 4)
        wrapped(cx, cy + 1, rx, ry, (212, 226, 243, 255))
        wrapped(cx, cy, rx, ry, (238, 246, 254, 255))
    for _ in range(130):  # Glitzerpunkte
        ip[rnd.randrange(size), rnd.randrange(size)] = (255, 255, 255, 255)
    for _ in range(170):  # kleine Mulden
        ip[rnd.randrange(size), rnd.randrange(size)] = (198, 214, 236, 255)
    save(img, "ground.png")


# ---------------------------------------------------------------- Spielfigur
SKIN, SKIN_D = (244, 208, 176, 255), (222, 172, 144, 255)
HAT, HAT_L, HAT_D = (196, 72, 84, 255), (228, 110, 114, 255), (158, 52, 70, 255)
CUFF, CUFF_D = (246, 234, 212, 255), (214, 198, 178, 255)
COAT, COAT_L, COAT_D = (76, 114, 162, 255), (104, 146, 194, 255), (54, 84, 128, 255)
SCARF, SCARF_D = (238, 152, 70, 255), (202, 110, 50, 255)
PANTS, PANTS_D = (62, 68, 112, 255), (46, 52, 90, 255)
BOOT, BOOT_D = (98, 68, 56, 255), (70, 48, 44, 255)
PACK, PACK_D = (128, 92, 68, 255), (98, 68, 52, 255)
EYE, CHEEK = (36, 32, 56, 255), (238, 152, 152, 255)


def player_front():
    img, d = new(24, 32)
    d.rectangle([8, 26, 11, 28], fill=PANTS)
    d.rectangle([12, 26, 15, 28], fill=PANTS_D)
    d.rectangle([7, 28, 11, 29], fill=BOOT)
    d.rectangle([12, 28, 16, 29], fill=BOOT_D)
    d.rounded_rectangle([6, 18, 17, 27], radius=3, fill=COAT)
    d.rectangle([14, 20, 17, 26], fill=COAT_D)
    d.rectangle([7, 20, 8, 25], fill=COAT_L)
    d.rectangle([6, 24, 17, 24], fill=PANTS_D)  # Gürtel
    d.rectangle([4, 19, 6, 25], fill=COAT_D)
    d.rectangle([17, 19, 19, 25], fill=COAT_D)
    d.rectangle([4, 25, 6, 26], fill=SKIN)
    d.rectangle([17, 25, 19, 26], fill=SKIN)
    d.ellipse([5, 5, 18, 17], fill=SKIN)
    d.pieslice([4, 1, 19, 17], 180, 360, fill=HAT)
    d.rectangle([6, 3, 8, 4], fill=HAT_L)
    d.rectangle([14, 5, 17, 8], fill=HAT_D)
    d.rounded_rectangle([4, 8, 19, 10], radius=1, fill=CUFF)
    d.rectangle([14, 10, 19, 10], fill=CUFF_D)
    d.ellipse([10, 0, 13, 3], fill=CUFF)
    d.rectangle([8, 12, 8, 13], fill=EYE)
    d.rectangle([15, 12, 15, 13], fill=EYE)
    d.point([7, 15], fill=CHEEK)
    d.point([16, 15], fill=CHEEK)
    d.rectangle([7, 16, 16, 19], fill=SCARF)
    d.rectangle([7, 18, 16, 18], fill=SCARF_D)
    d.rectangle([7, 19, 9, 24], fill=SCARF)
    d.rectangle([7, 24, 9, 24], fill=SCARF_D)
    return outline(img)


def player_back():
    img, d = new(24, 32)
    d.rectangle([8, 26, 11, 28], fill=PANTS)
    d.rectangle([12, 26, 15, 28], fill=PANTS_D)
    d.rectangle([7, 28, 11, 29], fill=BOOT)
    d.rectangle([12, 28, 16, 29], fill=BOOT_D)
    d.rounded_rectangle([6, 18, 17, 27], radius=3, fill=COAT)
    d.rectangle([14, 20, 17, 26], fill=COAT_D)
    d.rectangle([4, 19, 6, 25], fill=COAT_D)
    d.rectangle([17, 19, 19, 25], fill=COAT_D)
    d.rectangle([4, 25, 6, 26], fill=SKIN)
    d.rectangle([17, 25, 19, 26], fill=SKIN)
    d.rounded_rectangle([8, 19, 15, 25], radius=2, fill=PACK)
    d.rectangle([8, 23, 15, 25], fill=PACK_D)
    d.rectangle([8, 20, 15, 20], fill=PACK_D)
    d.ellipse([4, 1, 19, 16], fill=HAT)
    d.rectangle([6, 3, 8, 4], fill=HAT_L)
    d.rectangle([14, 6, 18, 11], fill=HAT_D)
    d.rounded_rectangle([4, 11, 19, 13], radius=1, fill=CUFF)
    d.rectangle([14, 13, 19, 13], fill=CUFF_D)
    d.ellipse([10, 0, 13, 3], fill=CUFF)
    d.rectangle([7, 15, 16, 18], fill=SCARF)
    d.rectangle([7, 17, 16, 17], fill=SCARF_D)
    d.rectangle([11, 18, 13, 23], fill=SCARF)
    d.rectangle([11, 23, 13, 23], fill=SCARF_D)
    return outline(img)


def player_side():
    img, d = new(24, 32)
    d.rectangle([13, 26, 16, 28], fill=PANTS_D)
    d.rectangle([9, 26, 12, 28], fill=PANTS)
    d.rectangle([13, 28, 18, 29], fill=BOOT_D)
    d.rectangle([8, 28, 12, 29], fill=BOOT)
    d.rectangle([2, 19, 8, 22], fill=SCARF)  # Schalende flattert hinten
    d.rectangle([1, 22, 4, 25], fill=SCARF_D)
    d.rounded_rectangle([7, 18, 16, 27], radius=3, fill=COAT)
    d.rectangle([13, 20, 16, 26], fill=COAT_D)
    d.rectangle([10, 20, 13, 25], fill=COAT_L)
    d.rectangle([10, 25, 13, 26], fill=SKIN)
    d.ellipse([5, 5, 18, 17], fill=SKIN)
    d.rectangle([19, 12, 19, 13], fill=SKIN)  # Nase
    d.pieslice([4, 1, 19, 17], 180, 360, fill=HAT)
    d.rectangle([6, 3, 8, 4], fill=HAT_L)
    d.rectangle([5, 5, 10, 8], fill=HAT_D)
    d.rounded_rectangle([4, 8, 19, 10], radius=1, fill=CUFF)
    d.rectangle([4, 10, 9, 10], fill=CUFF_D)
    d.ellipse([5, 0, 8, 3], fill=CUFF)
    d.rectangle([14, 12, 14, 13], fill=EYE)
    d.point([15, 15], fill=CHEEK)
    d.rectangle([7, 16, 16, 19], fill=SCARF)
    d.rectangle([7, 18, 16, 18], fill=SCARF_D)
    return outline(img)


def make_player():
    sheet = Image.new("RGBA", (72, 32), CLEAR)
    for i, f in enumerate((player_front(), player_back(), player_side())):
        sheet.paste(f, (i * 24, 0))
    save(sheet, "player.png")


# ---------------------------------------------------------------- Gegner
def make_blob():
    img, d = new(26, 24)
    d.polygon([(5, 9), (7, 3), (10, 9)], fill=(205, 234, 252, 255))
    d.polygon([(10, 8), (13, 0), (16, 8)], fill=(214, 240, 254, 255))
    d.polygon([(16, 9), (19, 4), (21, 9)], fill=(196, 228, 250, 255))
    d.ellipse([2, 7, 23, 21], fill=(90, 160, 210, 255))
    d.ellipse([3, 7, 22, 18], fill=(124, 198, 234, 255))
    d.ellipse([6, 9, 11, 12], fill=(206, 238, 252, 255))
    d.ellipse([7, 13, 10, 17], fill=(30, 40, 72, 255))
    d.ellipse([15, 13, 18, 17], fill=(30, 40, 72, 255))
    d.point([7, 13], fill=(255, 255, 255, 255))
    d.point([15, 13], fill=(255, 255, 255, 255))
    d.line([6, 11, 10, 12], fill=(30, 40, 72, 255))
    d.line([19, 11, 15, 12], fill=(30, 40, 72, 255))
    save(outline(img), "enemy_blob.png")


def make_wisp():
    img, d = new(22, 28)
    d.polygon([(4, 11), (17, 11), (18, 22), (15, 20), (13, 25), (10, 21), (7, 25), (5, 20), (3, 22)],
              fill=(226, 238, 252, 255))
    d.ellipse([3, 2, 18, 17], fill=(236, 245, 254, 255))
    d.polygon([(13, 11), (17, 11), (18, 22), (15, 20), (13, 25)], fill=(180, 206, 238, 255))
    d.ellipse([13, 6, 18, 15], fill=(196, 218, 244, 255))
    d.ellipse([6, 8, 8, 12], fill=(40, 52, 96, 255))
    d.ellipse([12, 8, 14, 12], fill=(40, 52, 96, 255))
    d.point([6, 8], fill=(255, 255, 255, 255))
    d.point([12, 8], fill=(255, 255, 255, 255))
    d.rectangle([9, 14, 10, 14], fill=(120, 150, 200, 255))
    save(outline(img, (40, 52, 100, 255)), "enemy_wisp.png")


# ---------------------------------------------------------------- Welt
G_MID, G_DARK, G_LIGHT = (58, 112, 94, 255), (38, 80, 74, 255), (88, 146, 114, 255)
SNOW, SNOW_D = (248, 251, 255, 255), (206, 222, 242, 255)
TRUNK = (98, 70, 58, 255)


def pine(w, h, tiers, seed, lights=False):
    rnd = random.Random(seed)
    img, d = new(w, h)
    cx = w // 2
    trunk_h = max(4, round(h * 0.13))
    d.rectangle([cx - 2, h - 2 - trunk_h, cx + 1, h - 3], fill=TRUNK)
    d.rectangle([cx + 1, h - 2 - trunk_h, cx + 1, h - 3], fill=(74, 52, 46, 255))
    fol_h = h - trunk_h - 3
    tier_h = fol_h * (0.62 if tiers == 2 else 0.5)
    step = (fol_h - tier_h) / (tiers - 1)
    for i in range(tiers - 1, -1, -1):  # unten zuerst
        apex = 1 + i * step
        base = apex + tier_h
        hw = (w / 2 - 2) * (0.52 + 0.48 * i / (tiers - 1))
        d.polygon([(cx, apex), (cx - hw, base), (cx + hw, base)], fill=G_MID)
        d.polygon([(cx, apex), (cx + hw, base), (cx, base)], fill=G_DARK)
        d.polygon([(cx, apex + 3), (cx - hw * 0.8, base - 1), (cx - hw * 0.35, base - 1)], fill=G_LIGHT)
        d.line([(cx - hw + 1, base), (cx + hw - 1, base)], fill=(30, 62, 62, 255))
        # Schneehaube
        top = apex + tier_h * 0.48
        sw = hw * 0.5
        d.polygon([(cx, apex), (cx - sw, top), (cx + sw, top)], fill=SNOW)
        d.polygon([(cx, apex), (cx + sw, top), (cx, top)], fill=SNOW_D)
        # Schneeklumpen am Rand
        for sx in (-0.78, -0.4, 0.45, 0.8):
            ex = cx + hw * sx
            ey = base - rnd.randint(1, 3)
            d.ellipse([ex - 2.2, ey - 1.5, ex + 2.2, ey + 1.0], fill=SNOW)
    if lights:
        cols = [(255, 214, 110, 255), (255, 150, 90, 255), (255, 240, 170, 255)]
        for _ in range(11):
            y = rnd.randint(int(h * 0.2), int(h * 0.78))
            half = (y / h) * (w / 2 - 5)
            x = cx + rnd.uniform(-half, half)
            d.rectangle([x, y, x + 1, y + 1], fill=rnd.choice(cols))
    return outline(img)


def make_trees():
    save(pine(40, 62, 3, 1), "tree_a.png")
    save(pine(30, 48, 3, 2), "tree_b.png")
    save(pine(22, 34, 2, 3), "tree_c.png")
    save(pine(40, 62, 3, 4, lights=True), "tree_lit.png")


def make_rock():
    img, d = new(24, 18)
    d.polygon([(2, 15), (3, 8), (8, 3), (16, 2), (21, 7), (22, 15), (12, 16)], fill=(112, 124, 150, 255))
    d.polygon([(12, 16), (22, 15), (21, 7), (16, 2), (14, 9)], fill=(84, 94, 122, 255))
    d.polygon([(3, 8), (8, 3), (13, 3), (9, 9)], fill=(150, 162, 186, 255))
    d.polygon([(5, 6), (9, 2), (16, 1), (19, 5), (13, 6), (9, 8)], fill=SNOW)
    d.polygon([(13, 6), (19, 5), (16, 1)], fill=SNOW_D)
    save(outline(img), "rock.png")


def make_mound():
    img, d = new(30, 12)
    d.ellipse([1, 4, 28, 11], fill=(204, 220, 240, 255))
    d.ellipse([2, 2, 20, 9], fill=(238, 246, 254, 255))
    d.ellipse([14, 4, 27, 9], fill=(230, 240, 252, 255))
    d.ellipse([5, 2, 12, 5], fill=(252, 254, 255, 255))
    save(img, "mound.png")


def make_campfire():
    img, d = new(36, 26)
    cx, cy = 18, 16
    stones = [(cx + 12 * math.cos(math.radians(a)), cy + 6 * math.sin(math.radians(a)))
              for a in range(0, 360, 40)]

    def stone(x, y):
        d.ellipse([x - 3.5, y - 3, x + 3.5, y + 2.5], fill=(120, 130, 154, 255))
        d.ellipse([x - 3.5, y - 3, x + 1, y], fill=(158, 168, 190, 255))

    d.ellipse([cx - 9, cy - 4, cx + 9, cy + 5], fill=(54, 46, 54, 255))
    for x, y in stones:
        if y < cy:
            stone(x, y)
    for ang in (-30, 25, 90):
        a = math.radians(ang)
        dx, dy = 8 * math.cos(a), 4 * math.sin(a)
        d.line([cx - dx, cy - dy + 1, cx + dx, cy + dy + 1], fill=(104, 70, 50, 255), width=3)
        d.line([cx - dx, cy - dy, cx + dx, cy + dy], fill=(140, 96, 66, 255), width=1)
    for x, y in stones:
        if y >= cy:
            stone(x, y)
    save(outline(img), "campfire.png")


def make_small():
    # Schatten
    img, d = new(28, 12)
    d.ellipse([0, 0, 27, 11], fill=(10, 14, 40, 70))
    d.ellipse([3, 2, 24, 9], fill=(10, 14, 40, 70))
    save(img, "shadow.png")
    # Schwung (zeigt nach rechts): dicke, helle Mondsichel
    size_s = 44
    sl = Image.new("RGBA", (size_s, size_s), CLEAR)
    p = sl.load()
    cy = size_s / 2 - 0.5
    for y in range(size_s):
        for x in range(size_s):
            dist = math.hypot(x - 12, y - cy)
            if dist < 20 and math.hypot(x - 2, y - cy) >= 17.2:
                ang = abs(math.atan2(y - cy, x - 12))
                a = max(0.0, 1.0 - ang / 1.35)
                core = 1.0 if dist > 16.5 else 0.75
                p[x, y] = (255, 250, 236, int(255 * min(1.0, a * 1.7) * core))
    save(sl, "slash.png")
    # Fußabdruck
    fp, d = new(5, 4)
    d.ellipse([0, 0, 4, 3], fill=(150, 172, 204, 170))
    save(fp, "footprint.png")
    # Licht (Graustufen, 255 = voll hell)
    size = 256
    li = Image.new("RGBA", (size, size))
    lp = li.load()
    for y in range(size):
        for x in range(size):
            r = math.hypot(x - size / 2 + 0.5, y - size / 2 + 0.5) / (size / 2)
            v = max(0.0, 1.0 - r)
            v = v * v * (3 - 2 * v)  # weich auslaufend
            c = int(255 * v)
            lp[x, y] = (c, c, c, 255)
    save(li, "light.png")



# ---------------------------------------------------------------- Neue Gegner, Boss und Frosthöhle
FUR_W, FUR_S = (236, 243, 252, 255), (198, 214, 238, 255)
DARK = (36, 32, 56, 255)


def make_fox():
    """Frostfuchs (schaut nach rechts)."""
    img, d = new(30, 24)
    d.ellipse([1, 8, 12, 19], fill=(232, 240, 252, 255))
    d.ellipse([1, 11, 6, 19], fill=(150, 192, 236, 255))
    for x in (10, 14, 19, 23):
        d.rectangle([x, 17, x + 2, 21], fill=(214, 226, 244, 255))
        d.rectangle([x, 20, x + 2, 21], fill=(96, 118, 160, 255))
    d.ellipse([8, 9, 24, 20], fill=FUR_W)
    d.ellipse([9, 14, 24, 20], fill=FUR_S)
    d.ellipse([9, 9, 22, 15], fill=FUR_W)
    d.ellipse([19, 5, 28, 15], fill=FUR_W)
    d.polygon([(26, 9), (29, 12), (26, 14)], fill=FUR_W)
    d.polygon([(20, 7), (21, 1), (24, 6)], fill=FUR_W)
    d.polygon([(24, 6), (26, 1), (28, 7)], fill=FUR_W)
    d.polygon([(21, 6), (21, 3), (23, 6)], fill=(120, 142, 190, 255))
    d.polygon([(25, 6), (26, 3), (27, 7)], fill=(120, 142, 190, 255))
    d.rectangle([28, 11, 29, 12], fill=DARK)
    d.rectangle([25, 9, 25, 10], fill=DARK)
    d.point([24, 12], fill=(250, 200, 200, 255))
    save(outline(img), "enemy_fox.png")


def make_snowman():
    img, d = new(24, 36)
    d.ellipse([3, 20, 20, 33], fill=FUR_S)
    d.ellipse([3, 20, 17, 31], fill=FUR_W)
    d.ellipse([6, 11, 17, 23], fill=FUR_S)
    d.ellipse([6, 11, 15, 21], fill=FUR_W)
    d.ellipse([7, 3, 16, 13], fill=FUR_S)
    d.ellipse([7, 3, 14, 11], fill=FUR_W)
    br = (104, 74, 58, 255)
    for pts in (([6, 15], [1, 11]), ([3, 12], [1, 9]), ([4, 13], [0, 13]), ([17, 15], [22, 10]), ([20, 11], [22, 8]), ([19, 12], [23, 12])):
        d.line([pts[0][0], pts[0][1], pts[1][0], pts[1][1]], fill=br)
    d.rectangle([7, 12, 16, 14], fill=(86, 170, 130, 255))
    d.rectangle([14, 14, 16, 18], fill=(70, 146, 112, 255))
    d.rectangle([8, 0, 15, 3], fill=(62, 58, 86, 255))
    d.rectangle([6, 3, 17, 4], fill=(52, 48, 74, 255))
    d.point([10, 7], fill=DARK)
    d.point([13, 7], fill=DARK)
    d.polygon([(11, 8), (17, 9), (11, 10)], fill=(240, 140, 50, 255))
    for y in (17, 20):
        d.point([11, y], fill=DARK)
    save(outline(img), "enemy_snowman.png")


def hedgehog_frame(ball):
    img, d = new(28, 24)
    ice, ice_d, crystal = (150, 192, 228, 255), (112, 152, 204, 255), (214, 238, 252, 255)
    if not ball:
        cx, cy = 13, 14
        for i in range(10):
            a = math.radians(175 + i * 19)
            b1 = (cx + 9 * math.cos(a - 0.2), cy + 6 * math.sin(a - 0.2))
            b2 = (cx + 9 * math.cos(a + 0.2), cy + 6 * math.sin(a + 0.2))
            tip = (cx + 14.5 * math.cos(a), cy + 11 * math.sin(a))
            d.polygon([b1, tip, b2], fill=crystal)
        d.ellipse([3, 8, 23, 20], fill=ice)
        d.ellipse([4, 14, 23, 20], fill=ice_d)
        d.ellipse([4, 8, 20, 16], fill=ice)
        d.ellipse([18, 12, 26, 21], fill=(226, 238, 250, 255))
        d.rectangle([25, 16, 26, 17], fill=DARK)
        d.rectangle([22, 14, 22, 15], fill=DARK)
        for x in (8, 15):
            d.rectangle([x, 19, x + 2, 22], fill=(96, 118, 160, 255))
    else:
        cx, cy = 14, 12
        for i in range(14):
            a = math.radians(i * 360 / 14)
            b1 = (cx + 8 * math.cos(a - 0.22), cy + 8 * math.sin(a - 0.22))
            b2 = (cx + 8 * math.cos(a + 0.22), cy + 8 * math.sin(a + 0.22))
            d.polygon([b1, (cx + 13 * math.cos(a), cy + 12.5 * math.sin(a)), b2], fill=crystal)
        d.ellipse([5, 3, 23, 21], fill=ice)
        d.ellipse([6, 11, 23, 21], fill=ice_d)
        d.ellipse([7, 5, 16, 11], fill=(190, 222, 244, 255))
    return outline(img)


def make_hedgehog():
    sheet = Image.new("RGBA", (56, 24), CLEAR)
    sheet.paste(hedgehog_frame(False), (0, 0))
    sheet.paste(hedgehog_frame(True), (28, 0))
    save(sheet, "enemy_hedgehog.png")


def make_projectiles():
    img, d = new(11, 11)
    d.ellipse([1, 1, 9, 9], fill=FUR_S)
    d.ellipse([1, 1, 7, 7], fill=FUR_W)
    save(outline(img), "snowball.png")
    img, d = new(10, 16)
    d.polygon([(5, 0), (8, 6), (5, 14), (2, 6)], fill=(140, 214, 246, 255))
    d.polygon([(5, 0), (2, 6), (5, 14)], fill=(214, 244, 255, 255))
    save(outline(img), "shard.png")


BEAR, BEAR_D, BEAR_L, BELLY = (112, 88, 84, 255), (80, 62, 64, 255), (148, 120, 108, 255), (170, 142, 126, 255)
FROST, FROST_D = (224, 238, 252, 255), (172, 202, 232, 255)
CRY, CRY_D, CRY_L = (130, 226, 250, 255), (70, 170, 214, 255), (210, 248, 255, 255)


def boss_frame(pose):
    """Der Winterschläfer (schaut nach rechts). pose 0 = Stehen/Gehen, 1 = Pranke erhoben, 2 = Brüllen/Sprung."""
    img, d = new(64, 60)
    hy = 4 if pose == 2 else 0
    d.ellipse([8, 40, 23, 57], fill=BEAR_D)
    d.ellipse([8, 52, 23, 58], fill=(60, 46, 50, 255))
    d.ellipse([20, 42, 33, 57], fill=BEAR_D)
    d.ellipse([6, 17, 47, 54], fill=BEAR_D)
    d.ellipse([6, 15, 46, 48], fill=BEAR)
    d.ellipse([10, 18, 38, 36], fill=BEAR_L)
    d.ellipse([14, 36, 38, 52], fill=BELLY)
    d.ellipse([12, 15, 30, 25], fill=FROST)
    d.ellipse([26, 17, 42, 26], fill=FROST_D)
    for (x0, top, x1) in ((12, 7, 19), (21, 3, 29), (31, 8, 38)):
        d.polygon([(x0, 19), ((x0 + x1) // 2, top), (x1, 19)], fill=CRY)
        d.polygon([(x0, 19), ((x0 + x1) // 2, top), ((x0 + x1) // 2, 19)], fill=CRY_L)
    if pose == 1:
        d.line([40, 34, 55, 16], fill=BEAR, width=10)
        d.ellipse([30, 40, 44, 57], fill=BEAR)
    elif pose == 2:
        d.line([40, 36, 52, 24], fill=BEAR, width=9)
        d.ellipse([47, 19, 58, 30], fill=BEAR_D)
        d.ellipse([28, 40, 42, 57], fill=BEAR)
    else:
        d.ellipse([36, 38, 50, 58], fill=BEAR)
        d.ellipse([36, 51, 50, 58], fill=BEAR_D)
        d.ellipse([27, 40, 41, 57], fill=BEAR)
    d.ellipse([39, 8 - hy, 61, 33 - hy], fill=BEAR)
    d.ellipse([39, 7 - hy, 49, 15 - hy], fill=BEAR_D)
    d.ellipse([40, 5 - hy, 47, 12 - hy], fill=BEAR_D)
    d.ellipse([52, 5 - hy, 59, 12 - hy], fill=BEAR_D)
    d.ellipse([41, 7 - hy, 45, 10 - hy], fill=(190, 140, 130, 255))
    d.ellipse([53, 7 - hy, 57, 10 - hy], fill=(190, 140, 130, 255))
    d.ellipse([50, 19 - hy, 64, 32 - hy], fill=BEAR_L)
    d.ellipse([60, 21 - hy, 64, 26 - hy], fill=DARK)
    d.rectangle([49, 16 - hy, 52, 19 - hy], fill=DARK)
    d.point([49, 16 - hy], fill=(255, 255, 255, 255))
    d.line([45, 13 - hy, 53, 16 - hy], fill=BEAR_D, width=2)
    d.ellipse([41, 14 - hy, 46, 19 - hy], fill=FROST_D)
    if pose == 1:                                                      # erhobene Pranke vor dem Kopf
        d.ellipse([49, 0, 63, 16], fill=BEAR_D)
        d.ellipse([51, 1, 61, 9], fill=BEAR)
        for x in (51, 55, 59):
            d.polygon([(x, 3), (x + 1, 0), (x + 2, 3)], fill=(240, 234, 226, 255))
    if pose == 2:
        d.polygon([(53, 27 - hy), (64, 25 - hy), (61, 36 - hy), (53, 33 - hy)], fill=(122, 42, 62, 255))
        d.polygon([(55, 27 - hy), (57, 31 - hy), (59, 26 - hy)], fill=(244, 240, 232, 255))
    else:
        d.line([54, 29 - hy, 62, 28 - hy], fill=DARK, width=1)
    return outline(img)


def make_boss():
    sheet = Image.new("RGBA", (192, 60), CLEAR)
    for i in range(3):
        sheet.paste(boss_frame(i), (i * 64, 0))
    save(sheet, "boss.png")
    img, d = new(64, 42)
    d.ellipse([3, 12, 59, 38], fill=BEAR_D)
    d.ellipse([3, 9, 57, 33], fill=BEAR)
    d.ellipse([8, 11, 40, 24], fill=BEAR_L)
    d.ellipse([10, 5, 40, 17], fill=FROST)
    d.ellipse([22, 8, 48, 18], fill=FROST_D)
    for (x0, top, x1) in ((14, -1, 21), (24, -3, 31), (34, 0, 41)):
        d.polygon([(x0, 11), ((x0 + x1) // 2, max(0, top + 3)), (x1, 11)], fill=CRY)
    d.ellipse([40, 18, 61, 38], fill=BEAR)
    d.ellipse([41, 14, 49, 22], fill=BEAR_D)
    d.ellipse([52, 15, 59, 22], fill=BEAR_D)
    d.ellipse([52, 26, 63, 37], fill=BEAR_L)
    d.ellipse([59, 28, 63, 32], fill=DARK)
    d.line([47, 26, 51, 27], fill=DARK, width=1)
    d.ellipse([14, 30, 34, 40], fill=BEAR_D)
    save(outline(img), "boss_sleep.png")


def make_ice_ground(size=256):
    rnd = random.Random(23)
    levels = [(186, 216, 236), (192, 222, 240), (199, 228, 244), (208, 234, 248)]
    g = 14
    small = Image.new("L", (g, g))
    small.putdata([rnd.randrange(256) for _ in range(g * g)])
    tiled = Image.new("L", (g * 3, g * 3))
    for ox in range(3):
        for oy in range(3):
            tiled.paste(small, (ox * g, oy * g))
    big = ImageOps.autocontrast(tiled.resize((size * 3, size * 3), Image.BICUBIC).crop((size, size, size * 2, size * 2)))
    img = Image.new("RGBA", (size, size))
    px, ip = big.load(), img.load()
    for y in range(size):
        for x in range(size):
            ip[x, y] = levels[min(3, px[x, y] * 4 // 256)] + (255,)
    d = ImageDraw.Draw(img)

    def wrapped_line(pts, col):
        for ox in (-size, 0, size):
            for oy in (-size, 0, size):
                d.line([(x + ox, y + oy) for x, y in pts], fill=col, width=1)

    for _ in range(16):
        x, y = rnd.randrange(size), rnd.randrange(size)
        pts = [(x, y)]
        ang = rnd.uniform(0, 6.28)
        for _ in range(rnd.randint(4, 9)):
            ang += rnd.uniform(-0.7, 0.7)
            x += math.cos(ang) * rnd.randint(6, 14)
            y += math.sin(ang) * rnd.randint(6, 14)
            pts.append((x, y))
        wrapped_line(pts, (146, 184, 214, 255))
        wrapped_line([(px_ + 1, py_ + 1) for px_, py_ in pts], (226, 244, 252, 255))
    for _ in range(40):
        x, y = rnd.randrange(size), rnd.randrange(size)
        ln = rnd.randint(4, 12)
        wrapped_line([(x, y), (x + ln, y - ln // 3)], (240, 250, 255, 255))
    for _ in range(70):
        ip[rnd.randrange(size), rnd.randrange(size)] = (255, 255, 255, 255)
    save(img, "ice.png")


def make_crystals():
    img, d = new(24, 46)
    d.polygon([(12, 0), (19, 11), (17, 42), (7, 42), (5, 11)], fill=(100, 190, 230, 255))
    d.polygon([(12, 0), (5, 11), (7, 42), (12, 38)], fill=(190, 242, 254, 255))
    d.polygon([(12, 0), (19, 11), (17, 42), (12, 38)], fill=(58, 128, 188, 255))
    d.polygon([(3, 26), (0, 38), (6, 38)], fill=(120, 205, 238, 255))
    d.polygon([(21, 30), (23, 40), (17, 40)], fill=(80, 160, 210, 255))
    d.line([12, 6, 12, 34], fill=(230, 252, 255, 255), width=1)
    save(outline(img), "crystal_a.png")
    img, d = new(34, 30)
    for (x0, x1, top, col) in ((2, 11, 12, (90, 176, 220, 255)), (11, 22, 2, (110, 200, 236, 255)), (22, 32, 10, (74, 150, 204, 255))):
        d.polygon([(x0, 27), ((x0 + x1) // 2, top), (x1, 27)], fill=col)
        d.polygon([(x0, 27), ((x0 + x1) // 2, top), ((x0 + x1) // 2, 27)], fill=(200, 246, 255, 255))
    save(outline(img), "crystal_b.png")
    img, d = new(30, 22)
    d.polygon([(2, 18), (4, 9), (11, 3), (20, 3), (27, 10), (28, 18), (15, 20)], fill=(78, 92, 124, 255))
    d.polygon([(15, 20), (28, 18), (27, 10), (20, 3), (17, 11)], fill=(56, 68, 100, 255))
    d.polygon([(4, 9), (11, 3), (20, 3), (24, 8), (14, 9)], fill=(214, 236, 252, 255))
    save(outline(img), "ice_rock.png")


def make_cave():
    img, d = new(58, 54)
    d.polygon([(2, 52), (2, 24), (9, 9), (29, 2), (49, 9), (56, 24), (56, 52)], fill=(92, 102, 130, 255))
    d.polygon([(29, 2), (49, 9), (56, 24), (56, 52), (44, 52), (44, 22), (36, 10)], fill=(70, 80, 108, 255))
    rnd = random.Random(5)
    for _ in range(16):
        x, y = rnd.randint(3, 50), rnd.randint(10, 48)
        d.rectangle([x, y, x + rnd.randint(4, 8), y], fill=(64, 72, 98, 255))
    d.ellipse([12, 16, 46, 52], fill=(40, 120, 180, 255))
    d.ellipse([16, 21, 42, 52], fill=(70, 170, 220, 255))
    d.ellipse([21, 27, 37, 52], fill=(150, 226, 248, 255))
    d.ellipse([25, 33, 33, 52], fill=(226, 252, 255, 255))
    d.polygon([(7, 11), (29, 3), (51, 11), (42, 10), (29, 6), (16, 10)], fill=(248, 251, 255, 255))
    for x, ln in ((16, 9), (23, 6), (34, 8), (40, 5)):
        d.polygon([(x, 19), (x + 2, 19 + ln), (x + 4, 19)], fill=(224, 246, 255, 255))
    save(outline(img), "cave.png")


def make_sign():
    img, d = new(22, 32)
    d.rectangle([10, 12, 12, 29], fill=(104, 74, 58, 255))
    d.polygon([(11, 1), (19, 9), (14, 9), (14, 15), (8, 15), (8, 9), (3, 9)], fill=(172, 126, 84, 255))
    d.polygon([(11, 1), (19, 9), (14, 9), (14, 15), (11, 15)], fill=(140, 100, 68, 255))
    d.line([11, 7, 11, 12], fill=(200, 240, 255, 255))
    d.line([9, 9, 13, 10], fill=(200, 240, 255, 255))
    d.line([13, 9, 9, 10], fill=(200, 240, 255, 255))
    d.ellipse([6, 0, 16, 3], fill=(248, 251, 255, 255))
    save(outline(img), "sign.png")


def make_new():
    make_fox()
    make_snowman()
    make_hedgehog()
    make_projectiles()
    make_boss()
    make_ice_ground()
    make_crystals()
    make_cave()
    make_sign()



# ---------------------------------------------------------------- Lauf- und Sprint-Animation der Spielfigur
# Je Zyklus eine Tabelle: 3 Zeilen (vorn, hinten, seitlich nach rechts), 24x32 px je Bild.
#   player_walk.png: 4 Bilder (Gehen)      player_run.png: 6 Bilder (Sprint: vorgeneigt, Arme angewinkelt, Schal flattert)
def _phase(i, n):
    ph = i / n
    return ph, math.sin(2 * math.pi * ph)


def _body_bob(mode, s):
    # Gehen: Körper beim Beine-Spreizen unten, in der Mitte oben. Sprint: im Flug (Beine gespreizt) oben, beim Aufsetzen unten.
    return round((1 - abs(s)) * 2) if mode == "run" else round(abs(s))


def anim_front(mode, i, n, back=False):
    img, d = new(24, 32)
    ph, s = _phase(i, n)
    run = mode == "run"
    body = _body_bob(mode, s)
    dy = body + (1 if run else 0)
    lift = 2.0 if run else 1.0
    fy_l = 28 - round(max(0.0, s) * lift)
    fy_r = 28 - round(max(0.0, -s) * lift)
    sp = 1 if run else 0
    d.rectangle([8 - sp, 26, 11 - sp, fy_l], fill=PANTS)
    d.rectangle([12 + sp, 26, 15 + sp, fy_r], fill=PANTS_D)
    d.rectangle([7 - sp, fy_l, 11 - sp, fy_l + 1], fill=BOOT)
    d.rectangle([12 + sp, fy_r, 16 + sp, fy_r + 1], fill=BOOT_D)
    d.rounded_rectangle([6, 18 + body, 17, 27], radius=3, fill=COAT)
    d.rectangle([14, 20 + body, 17, 26], fill=COAT_D)
    if not back:
        d.rectangle([7, 20 + body, 8, 25], fill=COAT_L)
    d.rectangle([6, 24, 17, 24], fill=PANTS_D)
    if back:
        d.rounded_rectangle([8, 19 + body, 15, 25], radius=2, fill=PACK)
        d.rectangle([8, 23, 15, 25], fill=PACK_D)
        d.rectangle([8, 20 + body, 15, 20 + body], fill=PACK_D)
    a_l = round(-s * (2.0 if run else 1.0))
    a_r = -a_l
    xo = 1 if run else 0
    d.rectangle([4 - xo, 19 + body, 6 - xo, 24 + a_l], fill=COAT_D)
    d.rectangle([17 + xo, 19 + body, 19 + xo, 24 + a_r], fill=COAT_D)
    d.rectangle([4 - xo, 24 + a_l, 6 - xo, 25 + a_l], fill=SKIN)
    d.rectangle([17 + xo, 24 + a_r, 19 + xo, 25 + a_r], fill=SKIN)
    if SKIN_ID != "default":
        skin_body_front(d, back, body, xo, a_l, a_r)
    sw = round(math.sin(2 * math.pi * ph * 2 + 1.0) * (2 if run else 1))
    tail = 23 + dy + (1 if run else 0)
    if not back:
        d.ellipse([5, 5 + dy, 18, 17 + dy], fill=SKIN)
        d.pieslice([4, 1 + dy, 19, 17 + dy], 180, 360, fill=HAT)
        d.rectangle([6, 3 + dy, 8, 4 + dy], fill=HAT_L)
        d.rectangle([14, 5 + dy, 17, 8 + dy], fill=HAT_D)
        d.rounded_rectangle([4, 8 + dy, 19, 10 + dy], radius=1, fill=CUFF)
        d.rectangle([14, 10 + dy, 19, 10 + dy], fill=CUFF_D)
        d.ellipse([10, 0 + dy, 13, 3 + dy], fill=CUFF)
        d.rectangle([8, 12 + dy, 8, 13 + dy], fill=EYE)
        d.rectangle([15, 12 + dy, 15, 13 + dy], fill=EYE)
        d.point([7, 15 + dy], fill=CHEEK)
        d.point([16, 15 + dy], fill=CHEEK)
        d.rectangle([7, 16 + dy, 16, 19 + dy], fill=SCARF)
        d.rectangle([7, 18 + dy, 16, 18 + dy], fill=SCARF_D)
        d.rectangle([7 + sw, 19 + dy, 9 + sw, tail], fill=SCARF)
        d.rectangle([7 + sw, tail, 9 + sw, tail], fill=SCARF_D)
    else:
        d.ellipse([4, 1 + dy, 19, 16 + dy], fill=HAT)
        d.rectangle([6, 3 + dy, 8, 4 + dy], fill=HAT_L)
        d.rectangle([14, 6 + dy, 18, 11 + dy], fill=HAT_D)
        d.rounded_rectangle([4, 11 + dy, 19, 13 + dy], radius=1, fill=CUFF)
        d.rectangle([14, 13 + dy, 19, 13 + dy], fill=CUFF_D)
        d.ellipse([10, 0 + dy, 13, 3 + dy], fill=CUFF)
        d.rectangle([7, 15 + dy, 16, 18 + dy], fill=SCARF)
        d.rectangle([7, 17 + dy, 16, 17 + dy], fill=SCARF_D)
        d.rectangle([11 + sw, 18 + dy, 13 + sw, tail - 1], fill=SCARF)
        d.rectangle([11 + sw, tail - 1, 13 + sw, tail - 1], fill=SCARF_D)
    if SKIN_ID != "default":
        skin_head_front(d, back, dy)
    return outline(img)


def anim_side(mode, i, n):
    img, d = new(24, 32)
    ph, s = _phase(i, n)
    cph = math.cos(2 * math.pi * ph)
    run = mode == "run"
    body = _body_bob(mode, s)
    lean = 3 if run else 0
    hs, ts = lean // 3, lean                      # Hüfte / Schultern und Kopf (Vorneigung)
    stride = 6.0 if run else 3.5
    lift = 0.0 if mode == "idle" else (3.0 if run else 1.0)
    cb = 25 if run else 27                        # Mantelsaum (beim Sprint höher: sichtbarere Beine)
    hip_x, hip_y = 11 + hs, cb - 1
    top = 18 + body

    def arm(sign, color):
        th = sign * s * (1.15 if run else 0.55)                  # Pendelwinkel, positiv = nach vorn
        sx, sy = 11 + ts, 21 + body
        if run:
            ex, ey = sx + 3.5 * math.sin(th), sy + 3.5 * math.cos(th) * 0.9
            th2 = th + 1.3                                      # Unterarm angewinkelt
            hx, hy = ex + 4 * math.sin(th2), ey + 4 * math.cos(th2)
            d.line([sx, sy, ex, ey], fill=color, width=3)
            d.line([ex, ey, hx, hy], fill=color, width=3)
        else:
            hx, hy = sx + 7 * math.sin(th), sy + 7 * math.cos(th)
            d.line([sx, sy, hx, hy], fill=color, width=3)
        d.rectangle([round(hx) - 1, round(hy) - 1, round(hx) + 1, round(hy)], fill=SKIN)

    arm(+1, COAT_D)                                              # fernen Arm zuerst
    for sign, col, boot in ((-1, PANTS_D, BOOT_D), (1, PANTS, BOOT)):
        ls, lc = sign * (0.45 if mode == "idle" else s), sign * cph
        fx = round(hip_x + stride * ls)
        fy = max(28 - round(max(0.0, lc) * lift), hip_y + 1)
        d.polygon([(hip_x - 1, hip_y), (hip_x + 1, hip_y), (fx + 1, fy), (fx - 1, fy)], fill=col)
        d.rectangle([fx - 2, fy, fx + 3, fy + 1], fill=boot)
    d.rounded_rectangle([7 + hs, top + 4, 16 + hs, cb], radius=3, fill=COAT)
    d.rounded_rectangle([7 + ts, top, 16 + ts, top + 6], radius=3, fill=COAT)
    d.rectangle([13 + hs, min(top + 5, cb - 1), 16 + hs, cb - 1], fill=COAT_D)
    d.rectangle([7 + hs, cb - 2, 16 + hs, cb - 2], fill=PANTS_D)   # Gürtel
    hx, hy = ts, body
    d.ellipse([5 + hx, 5 + hy, 18 + hx, 17 + hy], fill=SKIN)
    d.rectangle([19 + hx, 12 + hy, 19 + hx, 13 + hy], fill=SKIN)
    d.pieslice([4 + hx, 1 + hy, 19 + hx, 17 + hy], 180, 360, fill=HAT)
    d.rectangle([6 + hx, 3 + hy, 8 + hx, 4 + hy], fill=HAT_L)
    d.rectangle([5 + hx, 5 + hy, 10 + hx, 8 + hy], fill=HAT_D)
    d.rounded_rectangle([4 + hx, 8 + hy, 19 + hx, 10 + hy], radius=1, fill=CUFF)
    d.rectangle([4 + hx, 10 + hy, 9 + hx, 10 + hy], fill=CUFF_D)
    d.ellipse([5 + hx, 0 + hy, 8 + hx, 3 + hy], fill=CUFF)
    d.rectangle([14 + hx, 12 + hy, 14 + hx, 13 + hy], fill=EYE)
    d.point([15 + hx, 15 + hy], fill=CHEEK)
    d.rectangle([7 + hx, 16 + hy, 16 + hx, 19 + hy], fill=SCARF)
    d.rectangle([7 + hx, 18 + hy, 16 + hx, 18 + hy], fill=SCARF_D)
    ln = 9 if run else 5                                         # Schalende weht nach hinten
    for k in range(ln):
        wave = round(math.sin(2 * math.pi * ph * 2 - k * 0.7) * (1.5 if run else 1.0))
        y = 19 + hy + wave + (0 if run else k // 3)
        d.rectangle([6 + hx - k, y, 6 + hx - k, y + 2], fill=SCARF if k < ln - 2 else SCARF_D)
    arm(-1, COAT_L)                                              # naher Arm zuletzt: vor Mantel und Schal
    if SKIN_ID != "default":
        skin_side(d, body, ts, hs, hx, hy, cb)
    return outline(img)


def make_player_anim():
    for mode, n, name in (("walk", 4, "player_walk.png"), ("run", 6, "player_run.png")):
        sheet = Image.new("RGBA", (24 * n, 32 * 3), CLEAR)
        for i in range(n):
            sheet.paste(anim_front(mode, i, n, False), (24 * i, 0))
            sheet.paste(anim_front(mode, i, n, True), (24 * i, 32))
            sheet.paste(anim_side(mode, i, n), (24 * i, 64))
        save(sheet, name)



# ---------------------------------------------------------------- Items: Symbole, Schwert fürs Zuschlagen, Truhen
# art/items/<id>.png (16x16 Symbole), art/weapons/<typ>_<stufe>.png (Waffe in der Hand, zeigt nach oben, Griff unten),
# art/chest.png und art/chest_frost.png (je zwei Bilder: zu / offen).
PAL = {
    "rust": {"blade": (168, 112, 78, 255), "light": (212, 156, 108, 255), "dark": (112, 70, 52, 255),
             "grip": (104, 72, 52, 255), "guard": (134, 96, 66, 255), "pit": (88, 54, 44, 255)},
    "iron": {"blade": (176, 186, 198, 255), "light": (232, 238, 246, 255), "dark": (112, 124, 142, 255),
             "grip": (96, 66, 52, 255), "guard": (150, 158, 170, 255), "pit": (96, 108, 126, 255)},
    "frost": {"blade": (150, 214, 255, 255), "light": (244, 253, 255, 255), "dark": (84, 148, 214, 255),
              "grip": (58, 84, 140, 255), "guard": (196, 234, 255, 255), "pit": (118, 184, 238, 255)},
}


def sword_sprite(tier):
    p = PAL[tier]
    img, d = new(11, 29)
    cx = 5
    tip = 4 if tier == "rust" else 2                       # rostig: Spitze abgebrochen
    rnd = random.Random(5 + len(tier))
    for y in range(tip, 19):
        if y == tip:
            d.point((cx, y), fill=p["light"])
            continue
        d.point((cx - 1, y), fill=p["light"])
        d.point((cx, y), fill=p["blade"])
        d.point((cx + 1, y), fill=p["dark"])
        if tier == "rust" and rnd.random() < 0.28:
            d.point((cx + rnd.choice((-1, 0, 1)), y), fill=p["pit"])
    if tier == "frost":
        for y in (6, 10, 14):                              # kleine Eiskristalle an der Klinge
            d.point((cx + 2, y), fill=p["light"])
            d.point((cx - 2, y + 1), fill=p["light"])
        d.line([cx, tip + 1, cx, 17], fill=p["light"])
    d.rectangle([cx - 3, 19, cx + 3, 19], fill=p["guard"])
    d.rectangle([cx - 3, 20, cx + 3, 20], fill=p["dark"])
    for y in range(21, 26):
        d.rectangle([cx - 1, y, cx, y], fill=p["grip"] if y % 2 else p["dark"])
    d.rectangle([cx - 1, 26, cx + 1, 27], fill=p["guard"])
    return outline(img)


def sword_icon(tier):
    """Schräg liegendes Schwert, Spitze oben rechts."""
    p = PAL[tier]
    img, d = new(16, 16)
    n = 7 if tier == "rust" else 9
    for i in range(n):
        x, y = 5 + i, 10 - i
        d.point((x, y), fill=p["light"])
        d.point((x + 1, y), fill=p["blade"])
        d.point((x + 1, y + 1), fill=p["dark"])
        if tier == "rust" and i in (2, 5):
            d.point((x + 1, y), fill=p["pit"])
    d.point((5 + n, 10 - n), fill=p["light"])
    if tier == "frost":
        d.point((9, 3), fill=p["light"])
        d.point((12, 8), fill=p["light"])
    for k in range(-3, 4):                                  # Parierstange quer zur Klinge
        d.point((4 + k, 11 + k), fill=p["guard"] if k != 0 else p["dark"])
    d.point((3, 12), fill=p["dark"])
    d.point((2, 13), fill=p["grip"])
    d.point((3, 13), fill=p["grip"])
    d.point((2, 14), fill=p["grip"])
    d.point((1, 14), fill=p["guard"])
    d.point((1, 15), fill=p["guard"])
    return outline(img)


def armor_icon(kind):
    img, d = new(16, 16)
    if kind == "fur":
        body, body_d, trim, trim_d, belt = (140, 94, 62, 255), (104, 68, 48, 255), (248, 240, 224, 255), (214, 202, 184, 255), (74, 52, 44, 255)
    elif kind == "iron":
        body, body_d, trim, trim_d, belt = (160, 170, 184, 255), (112, 124, 142, 255), (226, 233, 242, 255), (150, 160, 174, 255), (84, 66, 58, 255)
    else:
        body, body_d, trim, trim_d, belt = (128, 198, 242, 255), (84, 148, 214, 255), (244, 253, 255, 255), (176, 226, 255, 255), (58, 84, 140, 255)
    d.rectangle([4, 4, 11, 13], fill=body)                  # Rumpf
    d.rectangle([9, 5, 11, 13], fill=body_d)
    d.rectangle([2, 4, 4, 9], fill=body_d)                  # Ärmel
    d.rectangle([11, 4, 13, 9], fill=body_d)
    d.rectangle([4, 9, 11, 9], fill=belt)                   # Gürtel
    d.rectangle([4, 12, 11, 13], fill=trim_d)               # Saum
    d.rectangle([6, 3, 9, 4], fill=(40, 34, 60, 255))       # Halsausschnitt
    if kind == "fur":
        for x in range(4, 12):                              # Fellkragen und Fellsaum, zottelig
            d.point((x, 3 if x % 2 else 4), fill=trim)
            d.point((x, 5), fill=trim_d if x % 2 else trim)
            d.point((x, 13 if x % 2 else 12), fill=trim)
        d.rectangle([2, 8, 4, 9], fill=trim)
        d.rectangle([11, 8, 13, 9], fill=trim)
    elif kind == "iron":
        for (x, y) in ((5, 6), (10, 6), (5, 11), (10, 11), (7, 10)):
            d.point((x, y), fill=trim)                      # Nieten
        d.line([7, 5, 7, 8], fill=body_d)                   # Plattenfuge
        d.rectangle([2, 3, 4, 5], fill=trim_d)              # Schulterplatten
        d.rectangle([11, 3, 13, 5], fill=trim_d)
        d.point((3, 3), fill=trim)
        d.point((12, 3), fill=trim)
    else:
        for (x, y) in ((2, 2), (13, 2), (3, 1), (12, 1)):   # Eiskristalle auf den Schultern
            d.point((x, y), fill=trim)
        d.rectangle([2, 3, 4, 5], fill=trim_d)
        d.rectangle([11, 3, 13, 5], fill=trim_d)
        d.line([7, 5, 8, 8], fill=trim)                     # Glanz
        d.point((5, 6), fill=trim)
        d.point((10, 11), fill=trim)
    return outline(img)


def chest_frames(frost):
    if frost:
        wood, wood_d, wood_l = (118, 164, 214, 255), (78, 120, 180, 255), (170, 214, 248, 255)
        band, lock, glow = (222, 244, 255, 255), (150, 240, 255, 255), (190, 245, 255, 255)
    else:
        wood, wood_d, wood_l = (158, 104, 64, 255), (112, 72, 48, 255), (196, 140, 92, 255)
        band, lock, glow = (122, 128, 142, 255), (238, 206, 92, 255), (255, 232, 150, 255)
    W, H = 26, 24
    sheet = Image.new("RGBA", (W * 2, H), CLEAR)
    for frame in (0, 1):
        img, d = new(W, H)
        if frame == 1:                                      # offener Deckel steht hinter dem Kasten aufgeklappt
            d.rounded_rectangle([4, 2, 21, 12], radius=3, fill=wood_d)
            d.rectangle([5, 3, 20, 4], fill=wood)
            for x in (6, 18):
                d.rectangle([x, 2, x + 1, 12], fill=band)
        d.rectangle([3, 12, 22, 21], fill=wood)             # Unterteil
        d.rectangle([3, 12, 22, 13], fill=wood_l)
        d.rectangle([3, 19, 22, 21], fill=wood_d)
        for x in (8, 13, 18):
            d.line([x, 14, x, 18], fill=wood_d)             # Bretterfugen
        for x in (5, 19):
            d.rectangle([x, 12, x + 1, 21], fill=band)      # Beschläge
        if frame == 0:
            d.rounded_rectangle([3, 5, 22, 12], radius=4, fill=wood)    # runder Deckel
            d.rectangle([4, 6, 21, 7], fill=wood_l)
            d.rectangle([3, 11, 22, 12], fill=wood_d)
            for x in (5, 19):
                d.rectangle([x, 6, x + 1, 12], fill=band)
            d.rectangle([11, 10, 14, 14], fill=lock)        # Schloss
            d.point((12, 12), fill=OUTLINE)
        else:
            d.rectangle([4, 12, 21, 14], fill=glow)         # Schein aus dem Inneren
            d.rectangle([6, 11, 19, 12], fill=(255, 255, 255, 255))
        sheet.paste(outline(img), (W * frame, 0))
    return sheet


def make_items():
    os.makedirs(os.path.join(OUT, "items"), exist_ok=True)
    os.makedirs(os.path.join(OUT, "weapons"), exist_ok=True)
    for tier, ident in (("rust", "sword_rusty"), ("iron", "sword_iron"), ("frost", "sword_frost")):
        save(sword_icon(tier), f"items/{ident}.png")
        save(sword_sprite(tier), f"weapons/sword_{tier}.png")
    for kind, ident in (("fur", "armor_fur"), ("iron", "armor_iron"), ("frost", "armor_frost")):
        save(armor_icon(kind), f"items/{ident}.png")
    save(chest_frames(False), "chest.png")
    save(chest_frames(True), "chest_frost.png")



# ---------------------------------------------------------------- Axt und Hammer (Eisen, Frost)
def rot_rect(cx, cy, half_len, half_th, ang_deg):
    """Eckpunkte eines gedrehten Rechtecks (Länge entlang ang_deg)."""
    a = math.radians(ang_deg)
    u, v = (math.cos(a), math.sin(a)), (-math.sin(a), math.cos(a))
    return [(cx + sl * half_len * u[0] + st * half_th * v[0], cy + sl * half_len * u[1] + st * half_th * v[1])
            for sl, st in ((1, 1), (1, -1), (-1, -1), (-1, 1))]


def _grip_bands(d, cx, p, y0=21, y1=25, wide=2):
    for y in range(y0, y1 + 1):
        d.rectangle([cx - wide + 1, y, cx, y], fill=p["grip"] if y % 2 else p["dark"])


def axe_sprite(tier):
    p = PAL[tier]
    img, d = new(15, 29)
    cx = 7
    for y in range(9, 27):                                   # Stiel
        d.rectangle([cx - 1, y, cx, y], fill=p["grip"] if tier == "iron" else p["dark"])
    _grip_bands(d, cx, p)
    widths = [4, 6, 7, 7, 7, 6, 4]                           # halbmondförmiges Blatt rechts vom Stiel
    for i, w in enumerate(widths):
        y = 3 + i
        d.rectangle([cx + 1, y, cx + w, y], fill=p["blade"])
        d.point((cx + w, y), fill=p["light"])                # Schneide
        d.point((cx + 1, y), fill=p["dark"])
        if tier == "frost" and i in (1, 5):
            d.point((cx + w + 1, y), fill=p["light"])        # Eiskristalle an der Schneide
    d.rectangle([cx - 3, 5, cx - 2, 7], fill=p["dark"])      # Nacken (Rückseite des Kopfes)
    d.rectangle([cx - 1, 3, cx, 9], fill=p["guard"])         # Kopf auf dem Stiel
    d.rectangle([cx - 1, 9, cx, 9], fill=p["dark"])
    d.rectangle([cx - 1, 26, cx, 27], fill=p["guard"])
    return outline(img)


def hammer_sprite(tier):
    p = PAL[tier]
    img, d = new(17, 29)
    cx = 8
    for y in range(10, 27):                                  # Stiel
        d.rectangle([cx - 1, y, cx, y], fill=p["grip"] if tier == "iron" else p["dark"])
    _grip_bands(d, cx, p)
    d.rectangle([cx - 5, 2, cx + 4, 9], fill=p["blade"])     # schwerer Kopf
    d.rectangle([cx - 5, 2, cx + 4, 3], fill=p["light"])
    d.rectangle([cx - 5, 8, cx + 4, 9], fill=p["dark"])
    d.rectangle([cx + 2, 4, cx + 4, 7], fill=p["dark"])
    d.rectangle([cx - 5, 4, cx - 5, 7], fill=p["light"])
    d.rectangle([cx - 1, 2, cx, 9], fill=p["guard"])         # Band um den Stiel
    for (x, y) in ((cx - 4, 5), (cx + 3, 5), (cx - 4, 7), (cx + 3, 7)):
        d.point((x, y), fill=p["light"] if tier == "iron" else p["guard"])   # Nieten / Kristallkanten
    if tier == "frost":
        d.point((cx - 5, 1), fill=p["light"])
        d.point((cx + 4, 1), fill=p["light"])
        d.point((cx - 2, 1), fill=p["guard"])
        d.point((cx + 1, 1), fill=p["guard"])
    d.rectangle([cx - 1, 26, cx, 27], fill=p["guard"])
    return outline(img)


def axe_icon(tier):
    p = PAL[tier]
    img, d = new(16, 16)
    d.line([(3, 14), (11, 6)], fill=p["grip"] if tier == "iron" else p["dark"], width=2)
    d.point((5, 13), fill=p["dark"])
    d.point((7, 11), fill=p["dark"])
    # Blatt mit Bart (unten spitz ausgezogen), Schneide rechts
    d.polygon([(8, 5), (9, 2), (12, 1), (15, 2), (15, 7), (13, 10), (12, 13), (10, 11), (11, 8)], fill=p["blade"])
    for (x, y) in ((12, 1), (13, 1), (14, 1), (15, 2), (15, 3), (15, 4), (15, 5), (15, 6), (14, 8), (13, 10), (12, 12)):
        d.point((x, y), fill=p["light"])                     # geschwungene Schneide
    for (x, y) in ((11, 8), (11, 9), (10, 10), (11, 11)):
        d.point((x, y), fill=p["dark"])                      # Schatten am Stiel
    d.polygon([(6, 6), (8, 4), (9, 6), (7, 8)], fill=p["dark"])   # Nacken
    d.rectangle([9, 4, 10, 6], fill=p["guard"])              # Stielband
    if tier == "frost":
        d.point((12, 3), fill=p["light"])
        d.point((13, 6), fill=p["light"])
    return outline(img)


def hammer_icon(tier):
    p = PAL[tier]
    img, d = new(16, 16)
    d.line([(3, 14), (10, 7)], fill=p["grip"] if tier == "iron" else p["dark"], width=2)
    d.point((5, 13), fill=p["dark"])
    d.point((7, 11), fill=p["dark"])
    pts = rot_rect(10.5, 5.5, 4.6, 2.8, 45)
    d.polygon(pts, fill=p["blade"])
    top = rot_rect(10.5, 5.5, 4.6, 2.8, 45)
    d.line([top[3], top[0]], fill=p["light"], width=1)       # obere Kante hell
    d.line([top[1], top[2]], fill=p["dark"], width=1)        # untere Kante dunkel
    d.point((10, 5), fill=p["light"] if tier == "iron" else p["guard"])
    d.point((11, 6), fill=p["light"] if tier == "iron" else p["guard"])
    if tier == "frost":
        d.point((7, 1), fill=p["light"])
        d.point((14, 9), fill=p["light"])
    return outline(img)


def make_axes_hammers():
    for tier, suffix in (("iron", "iron"), ("frost", "frost")):
        save(axe_icon(tier), f"items/axe_{suffix}.png")
        save(hammer_icon(tier), f"items/hammer_{suffix}.png")
        save(axe_sprite(tier), f"weapons/axe_{suffix}.png")
        save(hammer_sprite(tier), f"weapons/hammer_{suffix}.png")



# ---------------------------------------------------------------- Rüstungs-Looks der Spielfigur
# Standard = der bisherige Look (player.png, player_walk.png, player_run.png). Für jede Rüstung entstehen drei Dateien
# art/skins/<item-id>_idle.png (3 Standbilder), _walk.png und _run.png (gleiche Tabellen wie beim Standard).
import contextlib

SKIN_ID = "default"
SKIN_PAL = {
    "fur": {"HAT": (122, 84, 58, 255), "HAT_L": (158, 114, 82, 255), "HAT_D": (92, 62, 44, 255),
            "CUFF": (250, 242, 226, 255), "CUFF_D": (214, 202, 184, 255),
            "COAT": (140, 94, 62, 255), "COAT_L": (172, 124, 86, 255), "COAT_D": (104, 68, 48, 255),
            "SCARF": (250, 242, 226, 255), "SCARF_D": (214, 202, 184, 255),
            "PANTS": (98, 72, 58, 255), "PANTS_D": (74, 54, 44, 255), "BOOT": (86, 60, 46, 255), "BOOT_D": (64, 44, 36, 255)},
    "iron": {"HAT": (158, 168, 182, 255), "HAT_L": (228, 236, 246, 255), "HAT_D": (110, 122, 140, 255),
             "CUFF": (96, 104, 120, 255), "CUFF_D": (68, 76, 92, 255),
             "COAT": (150, 160, 174, 255), "COAT_L": (214, 224, 236, 255), "COAT_D": (106, 118, 136, 255),
             "SCARF": (184, 66, 70, 255), "SCARF_D": (138, 48, 56, 255),
             "PANTS": (108, 118, 134, 255), "PANTS_D": (82, 92, 108, 255), "BOOT": (66, 72, 88, 255), "BOOT_D": (50, 56, 72, 255)},
    "frost": {"HAT": (172, 224, 252, 255), "HAT_L": (244, 253, 255, 255), "HAT_D": (112, 172, 228, 255),
              "CUFF": (244, 253, 255, 255), "CUFF_D": (186, 224, 250, 255),
              "COAT": (128, 198, 242, 255), "COAT_L": (218, 244, 255, 255), "COAT_D": (84, 148, 214, 255),
              "SCARF": (226, 243, 255, 255), "SCARF_D": (176, 214, 244, 255),
              "PANTS": (98, 152, 214, 255), "PANTS_D": (72, 118, 186, 255), "BOOT": (196, 230, 252, 255), "BOOT_D": (150, 196, 232, 255)},
}
RED_PLUME = (204, 62, 68, 255)
RIVET = (238, 242, 250, 255)
GLOW = (170, 238, 255, 255)


@contextlib.contextmanager
def skin(key):
    global SKIN_ID
    g = globals()
    saved = {n: g[n] for n in SKIN_PAL[key]}
    g.update(SKIN_PAL[key])
    SKIN_ID = key
    try:
        yield
    finally:
        g.update(saved)
        SKIN_ID = "default"


def skin_body_front(d, back, body, xo, a_l, a_r):
    k = SKIN_ID
    if k == "fur":
        for x in range(7, 17):                                   # Fellsaum
            d.point((x, 27), fill=CUFF)
            if x % 2 == 0:
                d.point((x, 26), fill=CUFF)
        d.rectangle([4 - xo, 22 + a_l, 6 - xo, 23 + a_l], fill=CUFF)    # Fellmanschetten
        d.rectangle([17 + xo, 22 + a_r, 19 + xo, 23 + a_r], fill=CUFF)
        d.point((5 - xo, 19 + body), fill=CUFF)
        d.point((18 + xo, 19 + body), fill=CUFF)
    elif k == "iron":
        for x0 in (2 - xo, 16 + xo):                             # runde Schulterplatten
            d.ellipse([x0, 17 + body, x0 + 5, 22 + body], fill=COAT)
            d.rectangle([x0 + 1, 18 + body, x0 + 2, 18 + body], fill=COAT_L)
            d.rectangle([x0 + 1, 21 + body, x0 + 4, 21 + body], fill=COAT_D)
        if back:
            d.rectangle([10, 19 + body, 13, 19 + body], fill=COAT_D)     # Rückenplatte
        else:
            d.rectangle([11, 20 + body, 12, 23], fill=COAT_D)            # Mittelnaht der Brustplatte
            for (x, y) in ((8, 21 + body), (15, 21 + body)):
                d.point((x, y), fill=RIVET)
    else:
        for x0, sgn in ((2 - xo, 1), (16 + xo, -1)):             # Eiskristalle auf den Schultern
            xs = [x0, x0, x0 + 1, x0 + 2, x0 + 3, x0 + 4, x0 + 5, x0 + 5]
            ys = [22, 18, 16, 18, 14, 18, 19, 22]
            d.polygon([(xs[i], ys[i] + body) for i in range(8)], fill=CUFF_D)
            d.point((x0 + 1, 17 + body), fill=CUFF)
            d.point((x0 + 3, 15 + body), fill=CUFF)
        if not back:
            for (x, y) in ((8, 21 + body), (9, 22 + body), (15, 20 + body)):
                d.point((x, y), fill=COAT_L)                     # Glanz auf der Brust
            d.rectangle([11, 21 + body, 12, 22 + body], fill=GLOW)       # Eiskristall als Brosche
        else:
            d.line([8, 20 + body, 10, 24], fill=COAT_L)


def skin_head_front(d, back, dy):
    k = SKIN_ID
    if k == "fur":
        for x0 in (3, 18):                                       # Ohrenklappen der Fellmütze
            d.rectangle([x0, 9 + dy, x0 + 1, 14 + dy], fill=HAT)
            d.rectangle([x0, 14 + dy, x0 + 1, 14 + dy], fill=CUFF)
            d.point((x0 + (1 if x0 == 3 else 0), 10 + dy), fill=HAT_L)
    elif k == "iron":
        d.ellipse([10, 0 + dy, 13, 3 + dy], fill=RED_PLUME)      # roter Helmbusch
        d.point((11, 1 + dy), fill=(236, 120, 124, 255))
        if not back:
            d.rectangle([11, 10 + dy, 12, 13 + dy], fill=HAT_L)  # Nasenschutz
    else:
        d.polygon([(11, 0 + dy), (13, 2 + dy), (11, 4 + dy), (9, 2 + dy)], fill=CUFF_D)   # Eisgemme statt Bommel
        d.point((11, 1 + dy), fill=CUFF)
        d.point((10, 2 + dy), fill=CUFF)
        d.polygon([(3, 8 + dy), (1, 10 + dy), (3, 12 + dy)], fill=CUFF_D)                # kleine Kristalle seitlich
        d.polygon([(20, 8 + dy), (22, 10 + dy), (20, 12 + dy)], fill=CUFF_D)


def skin_side(d, body, ts, hs, hx, hy, cb):
    k = SKIN_ID
    sx, sy = 11 + ts, 21 + body
    if k == "fur":
        d.rectangle([7 + hs, cb - 1, 16 + hs, cb - 1], fill=CUFF)        # Fellsaum
        for x in range(7 + hs, 17 + hs, 2):
            d.point((x, cb), fill=CUFF)
        d.rectangle([6 + hx, 10 + hy, 8 + hx, 14 + hy], fill=HAT)        # Ohrenklappe
        d.rectangle([6 + hx, 14 + hy, 8 + hx, 14 + hy], fill=CUFF)
        d.point((7 + hx, 11 + hy), fill=HAT_L)
    elif k == "iron":
        d.ellipse([sx - 3, sy - 5, sx + 2, sy], fill=COAT)               # Schulterplatte
        d.rectangle([sx - 2, sy - 4, sx - 1, sy - 4], fill=COAT_L)
        d.rectangle([sx - 2, sy - 1, sx + 1, sy - 1], fill=COAT_D)
        d.rectangle([7 + hs, cb - 3, 16 + hs, cb - 3], fill=COAT_D)      # Plattenfuge
        d.ellipse([5 + hx, 0 + hy, 8 + hx, 3 + hy], fill=RED_PLUME)      # Helmbusch
        d.point((6 + hx, 1 + hy), fill=(236, 120, 124, 255))
        d.rectangle([17 + hx, 9 + hy, 17 + hx, 12 + hy], fill=HAT_L)     # Nasenschutz
    else:
        xs = [sx - 3, sx - 3, sx - 2, sx - 1, sx, sx + 1, sx + 2, sx + 2]
        ys = [sy + 1, sy - 4, sy - 6, sy - 4, sy - 8, sy - 4, sy - 3, sy + 1]
        d.polygon([(xs[i], ys[i]) for i in range(8)], fill=CUFF_D)
        d.point((sx - 2, sy - 5), fill=CUFF)
        d.point((sx, sy - 7), fill=CUFF)
        d.polygon([(6 + hx, 0 + hy), (8 + hx, 2 + hy), (6 + hx, 4 + hy), (4 + hx, 2 + hy)], fill=CUFF_D)   # Eisgemme
        d.point((6 + hx, 1 + hy), fill=CUFF)
        d.polygon([(4 + hx, 8 + hy), (2 + hx, 10 + hy), (4 + hx, 12 + hy)], fill=CUFF_D)                 # Kristall am Hinterkopf
        d.rectangle([9 + hs, cb - 4, 11 + hs, cb - 4], fill=COAT_L)


def make_skins():
    os.makedirs(os.path.join(OUT, "skins"), exist_ok=True)
    for ident, key in (("armor_fur", "fur"), ("armor_iron", "iron"), ("armor_frost", "frost")):
        with skin(key):
            idle = Image.new("RGBA", (72, 32), CLEAR)
            idle.paste(anim_front("idle", 0, 4, False), (0, 0))
            idle.paste(anim_front("idle", 0, 4, True), (24, 0))
            idle.paste(anim_side("idle", 0, 4), (48, 0))
            save(idle, f"skins/{ident}_idle.png")
            for mode, n in (("walk", 4), ("run", 6)):
                sheet = Image.new("RGBA", (24 * n, 32 * 3), CLEAR)
                for i in range(n):
                    sheet.paste(anim_front(mode, i, n, False), (24 * i, 0))
                    sheet.paste(anim_front(mode, i, n, True), (24 * i, 32))
                    sheet.paste(anim_side(mode, i, n), (24 * i, 64))
                save(sheet, f"skins/{ident}_{mode}.png")


ICON = """<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128">
<rect width="128" height="128" rx="24" fill="#1c2540"/>
<g stroke="#e8f2ff" stroke-width="6" stroke-linecap="round">
<path d="M64 24v80M29.4 44l69.2 40M29.4 84l69.2-40"/>
<path d="M54 30l10 8 10-8M54 98l10-8 10 8M26 60l13 0-4-12M102 68l-13 0 4 12M26 68l13 0-4 12M102 60l-13 0 4-12" stroke-width="4"/>
</g>
<circle cx="64" cy="64" r="7" fill="#f4b064"/>
</svg>
"""


if __name__ == "__main__":
    make_ground()
    make_player()
    make_blob()
    make_wisp()
    make_trees()
    make_rock()
    make_mound()
    make_campfire()
    make_small()
    make_new()
    make_player_anim()
    make_items()
    make_axes_hammers()
    make_skins()
    import make_world_art                              # Dorf, Natur, Lager, Ruinen, Eissee (art/world/)
    make_world_art.make_all()
    with open(os.path.join(OUT, "..", "icon.svg"), "w", encoding="utf-8") as f:
        f.write(ICON)
    print("Grafiken erzeugt in", OUT)
