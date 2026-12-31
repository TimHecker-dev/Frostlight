"""Grafik für die große Welt: Dorf (Holzhäuser, Felder), Natur, Lager, Ruinen, Eissee und Bodenschmuck.
Aufruf: python3 tools/make_world_art.py   (wird auch von make_art.py aufgerufen)
Alles landet in art/world/. Die Bilder haben ihren Fußpunkt unten in der Mitte."""
import math
import os
import random

from PIL import Image, ImageDraw

import make_art as M
from make_art import new, outline, CLEAR, OUTLINE

WORLD_DIR = os.path.join(M.OUT, "world")
os.makedirs(WORLD_DIR, exist_ok=True)


def save(img, name):
    img.save(os.path.join(WORLD_DIR, name))


# ------------------------------------------------------------------ Farben
SNOW, SNOW_D, SNOW_DD = (248, 251, 255, 255), (214, 228, 246, 255), (176, 198, 228, 255)
WOOD, WOOD_L, WOOD_D, WOOD_DD = (158, 106, 66, 255), (204, 150, 98, 255), (112, 74, 50, 255), (80, 54, 42, 255)
ROOF, ROOF_L, ROOF_D = (168, 84, 66, 255), (204, 120, 92, 255), (124, 60, 54, 255)
ROOF2, ROOF2_L, ROOF2_D = (74, 110, 132, 255), (104, 146, 168, 255), (52, 80, 104, 255)     # blaugraues Dach
GLOW, GLOW_D, GLOW_L = (255, 218, 128, 255), (238, 168, 84, 255), (255, 244, 190, 255)
STONE, STONE_L, STONE_D = (150, 158, 176, 255), (198, 206, 222, 255), (104, 112, 134, 255)
CLOTH_R, CLOTH_W = (196, 72, 72, 255), (246, 236, 220, 255)
CLOTH_G, CLOTH_B = (80, 140, 104, 255), (86, 120, 178, 255)
PINE, PINE_D, PINE_L = (58, 112, 92, 255), (36, 82, 76, 255), (84, 146, 112, 255)
IRON = (84, 92, 110, 255)


def rect(d, x0, y0, x1, y1, c):
    d.rectangle([x0, y0, x1, y1], fill=c)


def logs(d, x0, y0, x1, y1):
    """Blockhaus-Wand aus waagerechten Stämmen."""
    rect(d, x0, y0, x1, y1, WOOD)
    for y in range(y0, y1 + 1, 4):
        rect(d, x0, y, x1, y, WOOD_L)                     # heller Rücken jedes Stamms
        if y + 3 <= y1:
            rect(d, x0, y + 3, x1, y + 3, WOOD_D)         # Schatten darunter
    rect(d, x0, y0, x0 + 2, y1, WOOD_D)                   # Eckbalken
    rect(d, x1 - 2, y0, x1, y1, WOOD_D)
    for y in range(y0 + 1, y1, 4):                        # Stammenden an den Ecken
        rect(d, x0 - 1, y, x0 - 1, y + 1, WOOD_L)
        rect(d, x1 + 1, y, x1 + 1, y + 1, WOOD_L)


def window(d, x0, y0, x1, y1):
    rect(d, x0 - 1, y0 - 1, x1 + 1, y1 + 1, WOOD_DD)      # Rahmen
    rect(d, x0, y0, x1, y1, GLOW)
    rect(d, x0, y0, x1, y0, GLOW_L)
    cx, cy = (x0 + x1) // 2, (y0 + y1) // 2
    rect(d, cx, y0, cx, y1, WOOD_DD)                      # Kreuz
    rect(d, x0, cy, x1, cy, WOOD_DD)
    rect(d, x0, y1, x1, y1, GLOW_D)
    rect(d, x0 - 2, y1 + 2, x1 + 2, y1 + 2, WOOD_L)       # Fensterbank
    rect(d, x0 - 2, y1 + 1, x1 + 2, y1 + 1, SNOW)         # mit Schnee


def door(d, x0, y0, x1, y1):
    d.rounded_rectangle([x0, y0, x1, y1 + 2], radius=3, fill=WOOD_DD)
    rect(d, x0 + 1, y0 + 3, x1 - 1, y1, WOOD_D)
    for x in range(x0 + 3, x1, 3):
        rect(d, x, y0 + 3, x, y1, WOOD_DD)                # Bretterfugen
    d.point((x1 - 2, (y0 + y1) // 2 + 1), fill=GLOW)       # Klinke
    rect(d, x0 - 1, y1 + 1, x1 + 1, y1 + 2, SNOW_D)        # Stufe mit Schnee


def roof(d, x0, x1, y_eave, y_top, inset, col=(ROOF, ROOF_L, ROOF_D)):
    base, light, dark = col
    d.polygon([(x0, y_eave), (x1, y_eave), (x1 - inset, y_top), (x0 + inset, y_top)], fill=base)
    for i, y in enumerate(range(y_top + 3, y_eave, 4)):                         # Schindelreihen
        t = (y - y_top) / max(1, (y_eave - y_top))
        xa, xb = int(x0 + inset * (1 - t)) + 1, int(x1 - inset * (1 - t)) - 1
        rect(d, xa, y, xb, y, dark)
        for x in range(xa + (i % 2) * 3, xb, 6):
            rect(d, x, y - 3, x, y - 1, dark)
        rect(d, xa, y + 1, xb, y + 1, light)
    rect(d, x0 - 1, y_eave, x1 + 1, y_eave + 1, dark)                            # Traufe
    for x in range(x0 + 2, x1 - 1, 5):                                           # Eiszapfen
        rect(d, x, y_eave + 2, x, y_eave + 3 + (x % 3 == 0), (190, 226, 250, 255))
    # Schnee oben auf dem First und in Flecken
    d.polygon([(x0 + inset - 1, y_top + 5), (x1 - inset + 1, y_top + 5), (x1 - inset + 1, y_top - 1), (x0 + inset - 1, y_top - 1)], fill=SNOW)
    for x in range(x0 + inset - 1, x1 - inset + 2, 4):
        d.ellipse([x - 1, y_top + 3, x + 3, y_top + 7], fill=SNOW)
    rnd = random.Random(x0 * 7 + y_top)
    for _ in range((x1 - x0) // 9):
        xx, yy = rnd.randint(x0 + 6, x1 - 8), rnd.randint(y_top + 9, y_eave - 3)
        d.ellipse([xx, yy, xx + 5, yy + 2], fill=SNOW_D)


def chimney(d, x0, x1, y_top, y_bot):
    rect(d, x0, y_top, x1, y_bot, STONE)
    for y in range(y_top + 2, y_bot, 4):
        rect(d, x0, y, x1, y, STONE_D)
    rect(d, x0, y_top, x0, y_bot, STONE_L)
    d.ellipse([x0 - 1, y_top - 3, x1 + 1, y_top + 1], fill=SNOW)


def house(kind):
    if kind == "cabin":
        img, d = new(88, 80)
        chimney_x = (62, 70)
        logs(d, 10, 44, 77, 74)
        window(d, 18, 52, 28, 60); window(d, 59, 52, 69, 60)
        door(d, 38, 56, 49, 72)
        roof(d, 3, 84, 46, 12, 12)
        chimney(d, *chimney_x, 3, 20)
        rect(d, 12, 75, 75, 76, SNOW_D)
    elif kind == "small":
        img, d = new(60, 62)
        logs(d, 8, 36, 51, 58)
        window(d, 14, 42, 22, 49)
        door(d, 34, 42, 43, 56)
        roof(d, 3, 56, 38, 10, 9, (ROOF2, ROOF2_L, ROOF2_D))
        chimney(d, 40, 46, 2, 18)
        rect(d, 10, 59, 49, 60, SNOW_D)
    elif kind == "shop":
        img, d = new(100, 84)
        logs(d, 8, 46, 91, 78)
        window(d, 14, 56, 36, 64)
        door(d, 62, 60, 73, 76)
        # Markise über der Verkaufsluke: Streifen fächern sich nach unten auf
        n = 6
        for i in range(n):
            xt0, xt1 = 10 + i * 32 / n, 10 + (i + 1) * 32 / n
            xb0, xb1 = 6 + i * 40 / n, 6 + (i + 1) * 40 / n
            d.polygon([(xt0, 50), (xt1, 50), (xb1, 62), (xb0, 62)], fill=CLOTH_W if i % 2 else CLOTH_R)
            d.ellipse([xb0, 60, xb1, 65], fill=CLOTH_W if i % 2 else CLOTH_R)
        rect(d, 10, 50, 41, 51, (232, 126, 116, 255))
        # Schild mit Münze
        rect(d, 80, 50, 81, 62, WOOD_DD)
        d.rounded_rectangle([78, 52, 92, 63], radius=2, fill=WOOD_L)
        d.ellipse([82, 54, 88, 60], fill=(250, 210, 90, 255))
        d.point((85, 57), fill=GLOW_D)
        roof(d, 2, 97, 48, 12, 14, (ROOF, ROOF_L, ROOF_D))
        chimney(d, 22, 30, 3, 22)
        rect(d, 10, 79, 89, 80, SNOW_D)
    else:  # barn
        img, d = new(104, 76)
        logs(d, 8, 38, 95, 68)
        d.rounded_rectangle([38, 42, 66, 68], radius=3, fill=WOOD_DD)         # großes Doppeltor
        rect(d, 39, 46, 65, 67, WOOD_D)
        rect(d, 51, 44, 52, 67, WOOD_DD)
        d.line([(40, 47), (50, 66)], fill=WOOD_DD)
        d.line([(64, 47), (53, 66)], fill=WOOD_DD)
        rect(d, 36, 69, 68, 70, SNOW_D)
        window(d, 18, 48, 26, 54); window(d, 78, 48, 86, 54)
        roof(d, 2, 101, 40, 8, 16, (ROOF2, ROOF2_L, ROOF2_D))
        rect(d, 48, 14, 56, 22, WOOD_DD)                                       # Heuluke
        rect(d, 49, 15, 55, 21, (60, 44, 36, 255))
        rect(d, 8, 69, 95, 70, SNOW_D)
    return outline(img)


# ------------------------------------------------------------------ Dorf-Props
def well():
    img, d = new(32, 38)
    d.ellipse([4, 22, 27, 34], fill=STONE_D)
    d.ellipse([4, 19, 27, 31], fill=STONE)
    d.ellipse([8, 22, 23, 29], fill=(40, 66, 100, 255))
    d.ellipse([8, 22, 23, 26], fill=(60, 96, 140, 255))
    for x in range(6, 27, 4):
        d.line([(x, 20), (x + 1, 28)], fill=STONE_D)
    rect(d, 5, 8, 7, 25, WOOD_D)                                               # Pfosten
    rect(d, 24, 8, 26, 25, WOOD_D)
    rect(d, 5, 8, 6, 25, WOOD)
    d.polygon([(2, 9), (16, 1), (29, 9)], fill=ROOF)                          # kleines Dach
    d.polygon([(2, 9), (16, 4), (29, 9)], fill=SNOW)
    rect(d, 2, 9, 29, 10, ROOF_D)
    rect(d, 6, 11, 25, 11, WOOD_DD)                                            # Querbalken
    rect(d, 15, 12, 16, 17, (190, 170, 130, 255))                              # Seil
    d.rectangle([13, 17, 18, 21], fill=WOOD_D)                                 # Eimer
    return outline(img)


def lantern_post():
    img, d = new(14, 38)
    rect(d, 6, 8, 7, 36, WOOD_D)
    rect(d, 6, 8, 6, 36, WOOD)
    rect(d, 4, 33, 9, 36, WOOD_DD)
    rect(d, 4, 5, 11, 6, IRON)
    rect(d, 9, 6, 10, 8, IRON)
    d.rectangle([8, 7, 12, 14], fill=GLOW_D)                                   # Laterne
    rect(d, 9, 8, 11, 13, GLOW_L)
    rect(d, 8, 6, 12, 6, IRON)
    d.polygon([(7, 6), (10, 3), (13, 6)], fill=IRON)
    d.ellipse([7, 2, 13, 5], fill=SNOW)
    return outline(img)


def fence(kind):
    if kind == "h":
        img, d = new(34, 20)
        for x in (3, 15, 27):
            rect(d, x, 5, x + 3, 17, WOOD)
            rect(d, x, 5, x, 17, WOOD_L)
            rect(d, x + 3, 5, x + 3, 17, WOOD_D)
            d.ellipse([x - 1, 2, x + 4, 6], fill=SNOW)
        rect(d, 0, 8, 33, 10, WOOD_L)
        rect(d, 0, 10, 33, 10, WOOD_D)
        rect(d, 0, 13, 33, 15, WOOD_L)
        rect(d, 0, 15, 33, 15, WOOD_D)
        rect(d, 0, 7, 33, 7, SNOW)
    else:
        img, d = new(10, 34)
        rect(d, 3, 4, 6, 31, WOOD)
        rect(d, 3, 4, 3, 31, WOOD_L)
        rect(d, 6, 4, 6, 31, WOOD_D)
        for y in (2, 17):
            rect(d, 2, y, 7, y + 8, WOOD)
            rect(d, 2, y, 7, y, SNOW)
            rect(d, 2, y + 8, 7, y + 8, WOOD_D)
        d.ellipse([2, 0, 7, 4], fill=SNOW)
    return outline(img)


def scarecrow():
    img, d = new(26, 40)
    rect(d, 12, 14, 13, 38, WOOD_D)                                            # Pfahl
    rect(d, 2, 17, 23, 18, WOOD)                                               # Arme
    d.polygon([(8, 15), (17, 15), (19, 28), (6, 28)], fill=(120, 150, 196, 255))   # Hemd
    rect(d, 8, 21, 17, 21, (96, 126, 172, 255))
    d.ellipse([8, 4, 17, 14], fill=(238, 214, 150, 255))                       # Kopf
    d.point((11, 8), fill=OUTLINE); d.point((14, 8), fill=OUTLINE)
    rect(d, 11, 11, 14, 11, OUTLINE)
    d.polygon([(6, 6), (19, 6), (16, 0), (9, 0)], fill=(120, 80, 60, 255))     # Hut
    rect(d, 5, 5, 20, 6, (96, 64, 50, 255))
    d.ellipse([7, 0, 18, 3], fill=SNOW)
    for p in ((3, 18), (21, 18), (3, 19), (22, 19)):                           # Stroh
        d.point(p, fill=(232, 200, 110, 255))
    d.point((1, 16), fill=(232, 200, 110, 255)); d.point((24, 16), fill=(232, 200, 110, 255))
    return outline(img)


def hay_bale():
    img, d = new(26, 22)
    d.rounded_rectangle([2, 6, 23, 19], radius=4, fill=(224, 186, 96, 255))
    for x in range(5, 22, 3):
        d.line([(x, 7), (x - 1, 18)], fill=(196, 150, 70, 255))
    rect(d, 4, 8, 21, 8, (244, 214, 130, 255))
    rect(d, 2, 12, 23, 13, (170, 120, 60, 255))                                # Band
    d.ellipse([3, 3, 22, 9], fill=SNOW)
    return outline(img)


def woodpile():
    img, d = new(32, 24)
    for row, (y, n) in enumerate(((14, 5), (8, 4), (3, 3))):
        for i in range(n):
            x = 3 + i * 5 + row * 3
            d.ellipse([x, y, x + 5, y + 5], fill=WOOD_L)
            d.ellipse([x + 1, y + 1, x + 4, y + 4], fill=(222, 178, 120, 255))
            d.point((x + 2, y + 2), fill=WOOD_D)
    rect(d, 2, 19, 28, 20, WOOD_D)
    d.ellipse([4, 0, 26, 6], fill=SNOW)
    return outline(img)


def barrel():
    img, d = new(16, 20)
    d.rounded_rectangle([2, 3, 13, 18], radius=3, fill=WOOD)
    rect(d, 4, 4, 5, 17, WOOD_L)
    rect(d, 11, 4, 12, 17, WOOD_D)
    rect(d, 2, 6, 13, 6, IRON); rect(d, 2, 14, 13, 14, IRON)
    d.ellipse([2, 1, 13, 6], fill=WOOD_D)
    d.ellipse([4, 2, 11, 5], fill=SNOW_D)
    return outline(img)


def crate():
    img, d = new(18, 18)
    rect(d, 2, 4, 15, 16, WOOD)
    rect(d, 2, 4, 15, 5, WOOD_L)
    rect(d, 2, 4, 3, 16, WOOD_D); rect(d, 14, 4, 15, 16, WOOD_D)
    rect(d, 2, 15, 15, 16, WOOD_D)
    d.line([(4, 6), (13, 14)], fill=WOOD_D)
    d.line([(13, 6), (4, 14)], fill=WOOD_D)
    d.ellipse([3, 1, 14, 6], fill=SNOW)
    return outline(img)


def sack():
    img, d = new(16, 16)
    d.ellipse([2, 5, 13, 15], fill=(206, 176, 124, 255))
    d.ellipse([4, 3, 11, 8], fill=(190, 158, 108, 255))
    rect(d, 5, 5, 10, 6, (150, 110, 80, 255))
    rect(d, 4, 9, 7, 10, (224, 196, 146, 255))
    return outline(img)


def bench():
    img, d = new(34, 20)
    rect(d, 3, 8, 6, 17, WOOD_D); rect(d, 27, 8, 30, 17, WOOD_D)
    rect(d, 1, 7, 32, 11, WOOD)
    rect(d, 1, 7, 32, 8, WOOD_L)
    rect(d, 1, 11, 32, 11, WOOD_D)
    rect(d, 2, 2, 31, 5, WOOD)
    rect(d, 2, 2, 31, 2, WOOD_L)
    d.ellipse([2, 0, 31, 4], fill=SNOW)
    return outline(img)


def stall():
    img, d = new(60, 56)
    rect(d, 6, 24, 9, 52, WOOD_D); rect(d, 50, 24, 53, 52, WOOD_D)             # Pfosten
    rect(d, 8, 38, 51, 51, WOOD)                                                # Tresen
    rect(d, 8, 38, 51, 40, WOOD_L)
    rect(d, 8, 50, 51, 51, WOOD_D)
    for x in (14, 24, 36, 46):
        rect(d, x, 42, x, 49, WOOD_D)
    # Ware: Äpfel, Brote, Kürbis
    for (x, y, c) in ((14, 33, (210, 60, 60, 255)), (19, 34, (210, 60, 60, 255)), (24, 33, (232, 150, 60, 255)), (34, 33, (226, 190, 120, 255)), (40, 34, (226, 190, 120, 255)), (45, 33, (210, 60, 60, 255))):
        d.ellipse([x, y, x + 5, y + 5], fill=c)
    d.polygon([(2, 26), (57, 26), (53, 8), (6, 8)], fill=CLOTH_G)               # gestreiftes Tuch
    for i, x in enumerate(range(5, 55, 7)):
        d.polygon([(x, 8), (x + 4, 8), (x + 5, 26), (x - 1, 26)], fill=CLOTH_W if i % 2 else CLOTH_G)
    for x in range(2, 58, 5):
        d.ellipse([x - 1, 24, x + 4, 29], fill=CLOTH_W if (x // 5) % 2 else CLOTH_G)
    d.polygon([(6, 8), (53, 8), (50, 4), (9, 4)], fill=SNOW)
    return outline(img)


def snowman():
    img, d = new(24, 34)
    d.ellipse([3, 17, 20, 32], fill=SNOW)
    d.ellipse([3, 24, 20, 32], fill=SNOW_D)
    d.ellipse([5, 8, 18, 21], fill=SNOW)
    d.ellipse([7, 1, 16, 11], fill=SNOW)
    d.point((10, 5), fill=OUTLINE); d.point((13, 5), fill=OUTLINE)
    rect(d, 11, 6, 15, 7, (236, 132, 56, 255))                                  # Karottennase
    for x in (9, 10, 12, 13):
        pass
    d.point((9, 8), fill=OUTLINE); d.point((10, 9), fill=OUTLINE); d.point((12, 9), fill=OUTLINE); d.point((13, 8), fill=OUTLINE)
    rect(d, 6, 11, 17, 12, CLOTH_R)                                             # Schal
    rect(d, 14, 12, 16, 16, CLOTH_R)
    rect(d, 8, 0, 15, 1, (50, 46, 74, 255)); rect(d, 9, -1 + 1, 14, 2, (50, 46, 74, 255))   # Hut
    d.line([(4, 15), (0, 11)], fill=WOOD_D); d.line([(19, 15), (23, 11)], fill=WOOD_D)
    for y in (18, 22, 26):
        d.point((11, y), fill=OUTLINE)
    return outline(img)


def crop(kind):
    img, d = new(16, 16)
    if kind == "cabbage":
        d.ellipse([2, 6, 13, 14], fill=(110, 170, 132, 255))
        d.ellipse([4, 4, 11, 11], fill=(150, 206, 160, 255))
        d.arc([4, 6, 11, 13], 200, 340, fill=(96, 150, 116, 255))
        d.point((7, 8), fill=(196, 236, 200, 255))
        d.ellipse([3, 3, 12, 7], fill=SNOW)
    elif kind == "pumpkin":
        d.ellipse([1, 5, 14, 14], fill=(228, 130, 50, 255))
        d.ellipse([4, 5, 11, 14], fill=(244, 156, 70, 255))
        for x in (4, 7, 10):
            d.line([(x, 6), (x, 13)], fill=(200, 100, 40, 255))
        rect(d, 7, 2, 8, 5, PINE_D)
        d.ellipse([2, 3, 13, 7], fill=SNOW)
    else:
        for x, h in ((4, 6), (7, 8), (10, 6)):
            d.polygon([(x - 1, 14), (x + 1, 14), (x, 14 - h - 3)], fill=(96, 170, 100, 255))
        rect(d, 5, 12, 10, 14, (232, 128, 50, 255))
        d.ellipse([2, 10, 13, 13], fill=SNOW)
    return outline(img)


def make_village():
    for kind in ("cabin", "small", "shop", "barn"):
        save(house(kind), f"house_{kind}.png")
    for name, fn in (("well", well), ("lantern_post", lantern_post), ("scarecrow", scarecrow), ("hay_bale", hay_bale),
                     ("woodpile", woodpile), ("barrel", barrel), ("crate", crate), ("sack", sack), ("bench", bench),
                     ("stall", stall), ("snowman", snowman)):
        save(fn(), f"{name}.png")
    save(fence("h"), "fence_h.png")
    save(fence("v"), "fence_v.png")
    for kind in ("cabbage", "pumpkin", "carrot"):
        save(crop(kind), f"crop_{kind}.png")



# ------------------------------------------------------------------ Natur
BIRCH, BIRCH_D = (238, 236, 226, 255), (196, 196, 190, 255)
BARK = (58, 48, 60, 255)
LEAF = (240, 196, 86, 255)


def birch(variant):
    w, h = (30, 60) if variant == "a" else (24, 48)
    img, d = new(w, h)
    cx = w // 2
    rnd = random.Random(11 if variant == "a" else 23)
    top = 10
    rect(d, cx - 2, top, cx + 1, h - 3, BIRCH)
    rect(d, cx + 1, top, cx + 1, h - 3, BIRCH_D)
    rect(d, cx - 3, h - 5, cx + 2, h - 3, BIRCH)                                   # Fuß
    for y in range(top + 3, h - 4, 5):                                             # dunkle Rindenmarken
        rect(d, cx - 2 + rnd.randint(0, 1), y, cx - 1 + rnd.randint(0, 2), y, BARK)
    gold_spots = []
    for k, y in enumerate(range(top + 4, h - 12, 7)):
        for side in (-1, 1):
            if rnd.random() < 0.8:
                ln = rnd.randint(5, 9)
                x1, y1 = cx + side * ln, y - rnd.randint(3, 6)
                d.line([(cx, y), (x1, y1)], fill=BARK)
                d.ellipse([x1 - 3, y1 - 2, x1 + 2, y1 + 1], fill=SNOW)             # Schnee auf dem Ast
                if rnd.random() < 0.35:
                    gold_spots.append((x1 - side, y1 + 2))
    d.ellipse([cx - 5, top - 6, cx + 4, top + 1], fill=SNOW)                       # Krone aus Schnee
    d.line([(cx, top), (cx - 3, top - 4)], fill=BARK)
    d.line([(cx, top), (cx + 3, top - 5)], fill=BARK)
    for (x, y) in gold_spots[:4]:
        d.point((x, y), fill=LEAF)
        d.point((x + 1, y + 1), fill=(222, 150, 60, 255))
    return outline(img)


def dead_tree():
    img, d = new(30, 54)
    cx = 15
    for (x0, x1, y0, y1) in ((13, 17, 20, 50), (12, 18, 44, 50)):
        rect(d, x0, y0, x1, y1, (84, 68, 82, 255))
    rect(d, 13, 20, 13, 50, (112, 96, 108, 255))
    rect(d, 17, 24, 17, 50, (58, 46, 60, 255))
    d.line([(15, 22), (7, 12)], fill=(84, 68, 82, 255), width=2)
    d.line([(7, 12), (3, 6)], fill=(84, 68, 82, 255))
    d.line([(15, 18), (23, 8)], fill=(84, 68, 82, 255), width=2)
    d.line([(23, 8), (27, 3)], fill=(84, 68, 82, 255))
    d.line([(15, 30), (24, 24)], fill=(84, 68, 82, 255))
    d.line([(15, 34), (6, 28)], fill=(84, 68, 82, 255))
    d.line([(15, 22), (15, 4)], fill=(84, 68, 82, 255), width=2)
    for (x, y, w) in ((6, 11, 5), (22, 7, 5), (14, 3, 4), (3, 5, 4), (24, 23, 4)):
        d.ellipse([x - 1, y - 2, x + w, y + 1], fill=SNOW)
    return outline(img)


def bush(berries):
    img, d = new(24, 18)
    d.ellipse([1, 6, 22, 17], fill=PINE_D)
    d.ellipse([3, 4, 20, 15], fill=PINE)
    d.ellipse([7, 3, 17, 10], fill=PINE_L)
    if berries:
        for (x, y) in ((7, 9), (12, 7), (16, 10), (10, 12), (14, 13), (5, 12)):
            d.point((x, y), fill=(214, 52, 66, 255))
            d.point((x + 1, y), fill=(160, 36, 56, 255))
    d.ellipse([3, 2, 20, 8], fill=SNOW)
    d.ellipse([6, 7, 11, 9], fill=SNOW_D)
    return outline(img)


def log_prop():
    img, d = new(38, 16)
    d.rounded_rectangle([2, 5, 33, 14], radius=3, fill=WOOD)
    rect(d, 4, 6, 31, 7, WOOD_L)
    rect(d, 4, 13, 31, 13, WOOD_D)
    d.ellipse([29, 5, 36, 14], fill=(222, 178, 120, 255))
    d.ellipse([31, 7, 34, 12], fill=WOOD_L)
    d.point((32, 9), fill=WOOD_D)
    for x in (10, 18, 24):
        d.line([(x, 8), (x + 1, 12)], fill=WOOD_D)
    d.ellipse([3, 2, 28, 8], fill=SNOW)
    return outline(img)


def stump():
    img, d = new(20, 18)
    d.ellipse([2, 6, 17, 16], fill=WOOD_D)
    rect(d, 2, 9, 17, 14, WOOD)
    d.ellipse([2, 5, 17, 13], fill=(222, 178, 120, 255))
    d.ellipse([5, 7, 14, 11], fill=(206, 154, 100, 255))
    d.ellipse([7, 8, 12, 10], fill=(222, 178, 120, 255))
    d.ellipse([3, 3, 16, 9], fill=SNOW)
    return outline(img)


def boulder(variant):
    w, h = (46, 34) if variant == "a" else (36, 28)
    img, d = new(w, h)
    d.polygon([(2, h - 3), (6, 12), (16, 4), (30, 3), (w - 6, 10), (w - 2, h - 3)], fill=(112, 122, 146, 255))
    d.polygon([(w // 2, h - 3), (w // 2 - 2, 8), (w - 6, 10), (w - 2, h - 3)], fill=(88, 98, 124, 255))
    d.polygon([(6, 12), (16, 4), (30, 3), (w - 8, 8), (w // 2, 14), (14, 16)], fill=SNOW)
    d.polygon([(w // 2, 14), (w - 8, 8), (w - 9, 12), (w // 2 + 2, 17)], fill=SNOW_D)
    d.line([(10, h - 6), (16, 18)], fill=(88, 98, 124, 255))
    d.line([(w - 14, h - 5), (w - 12, 17)], fill=(70, 78, 104, 255))
    return outline(img)


def reeds():
    img, d = new(18, 26)
    for (x, h, tilt) in ((5, 18, -1), (9, 22, 0), (13, 16, 1)):
        d.line([(x, 24), (x + tilt * 2, 24 - h)], fill=(150, 150, 110, 255))
        d.line([(x + 1, 24), (x + 1 + tilt * 2, 24 - h + 2)], fill=(188, 188, 150, 255))
        rect(d, x + tilt * 2 - 1, 24 - h - 3, x + tilt * 2, 24 - h + 1, (112, 76, 58, 255))
        d.point((x + tilt * 2 - 1, 24 - h - 4), fill=SNOW)
    d.ellipse([2, 21, 16, 25], fill=SNOW_D)
    return outline(img)


def mushroom():
    img, d = new(12, 12)
    rect(d, 5, 6, 6, 10, (236, 226, 210, 255))
    d.ellipse([1, 2, 10, 8], fill=(214, 64, 70, 255))
    for (x, y) in ((3, 4), (6, 3), (8, 5)):
        d.point((x, y), fill=SNOW)
    d.ellipse([2, 1, 9, 3], fill=SNOW)
    return outline(img)


def frost_flower():
    img, d = new(16, 14)
    for (cx, h) in ((4, 5), (8, 8), (12, 4)):
        base = 12
        d.line([(cx, base), (cx, base - h)], fill=PINE)
        top = base - h
        d.ellipse([cx - 2, top - 2, cx + 1, top + 1], fill=(206, 234, 255, 255))
        d.point((cx - 1, top - 1), fill=(255, 255, 255, 255))
        d.point((cx, top), fill=(255, 218, 110, 255))
    d.line([(8, 11), (6, 9)], fill=PINE_L)
    d.line([(8, 10), (11, 8)], fill=PINE_L)
    d.ellipse([2, 11, 14, 13], fill=SNOW_D)
    return outline(img)


def sapling():
    img, d = new(20, 28)
    rect(d, 9, 22, 10, 26, WOOD_D)
    d.polygon([(10, 2), (3, 22), (17, 22)], fill=PINE)
    d.polygon([(10, 2), (10, 22), (17, 22)], fill=PINE_D)
    d.polygon([(10, 2), (7, 9), (13, 9)], fill=SNOW)
    d.ellipse([4, 14, 9, 17], fill=SNOW); d.ellipse([11, 17, 16, 20], fill=SNOW)
    return outline(img)


def make_nature():
    save(birch("a"), "tree_birch_a.png")
    save(birch("b"), "tree_birch_b.png")
    save(dead_tree(), "tree_dead.png")
    save(bush(False), "bush.png")
    save(bush(True), "bush_berry.png")
    save(log_prop(), "log.png")
    save(stump(), "stump.png")
    save(boulder("a"), "boulder_a.png")
    save(boulder("b"), "boulder_b.png")
    save(reeds(), "reeds.png")
    save(mushroom(), "mushroom.png")
    save(frost_flower(), "frost_flower.png")
    save(sapling(), "sapling.png")


# ------------------------------------------------------------------ Lager, Ruinen, Eissee
def tent(kind):
    if kind == "a":
        cloth, cloth_d, cloth_l = (214, 184, 132, 255), (168, 138, 96, 255), (238, 214, 166, 255)
        img, d = new(60, 48)
    else:
        cloth, cloth_d, cloth_l = (110, 148, 104, 255), (78, 112, 84, 255), (146, 184, 134, 255)
        img, d = new(46, 40)
    w, h = img.size
    cx = w // 2
    d.polygon([(cx, 2), (4, h - 4), (w - 4, h - 4)], fill=cloth)
    d.polygon([(cx, 2), (cx, h - 4), (w - 4, h - 4)], fill=cloth_d)
    d.line([(cx, 2), (cx - 1, h - 4)], fill=cloth_l)
    d.polygon([(cx, h - 24), (cx - 7, h - 4), (cx + 7, h - 4)], fill=(52, 40, 46, 255))      # Eingang
    d.polygon([(cx, h - 20), (cx - 4, h - 4), (cx + 4, h - 4)], fill=(36, 28, 36, 255))
    d.line([(cx - 7, h - 4), (cx - 11, h - 3)], fill=WOOD_D)
    d.polygon([(cx, 2), (cx - 8, 15), (cx + 8, 15)], fill=SNOW)                              # Schnee oben
    d.polygon([(cx, 2), (cx, 15), (cx + 8, 15)], fill=SNOW_D)
    for x in range(cx - 7, cx + 8, 4):
        d.ellipse([x, 12, x + 4, 17], fill=SNOW)
    d.line([(cx, 0), (cx, 3)], fill=WOOD_D)
    d.polygon([(cx, 0), (cx + 6, 2), (cx, 4)], fill=CLOTH_R)                                  # Wimpel
    for (x, y) in ((3, h - 3), (w - 4, h - 3)):
        d.line([(x, y), (x + (1 if x < cx else -1), y - 2)], fill=WOOD_L)
    return outline(img)


def drying_rack():
    img, d = new(46, 40)
    for x in (4, 40):
        d.line([(x, 36), (x + (4 if x < 20 else -4), 6)], fill=WOOD_D, width=2)
    rect(d, 6, 8, 39, 9, WOOD)
    rect(d, 6, 8, 39, 8, WOOD_L)
    for (x, c) in ((11, (188, 200, 214, 255)), (19, (170, 184, 202, 255)), (27, (188, 200, 214, 255))):
        d.polygon([(x, 10), (x + 4, 10), (x + 3, 26), (x + 1, 26)], fill=c)                   # Fische
        d.point((x + 1, 13), fill=OUTLINE)
        d.polygon([(x + 1, 26), (x + 3, 26), (x + 4, 30), (x, 30)], fill=(150, 164, 184, 255))
    d.polygon([(32, 10), (38, 10), (39, 24), (31, 23)], fill=(150, 104, 72, 255))              # Fell
    rect(d, 33, 12, 34, 21, (176, 128, 90, 255))
    d.ellipse([4, 3, 40, 9], fill=SNOW)
    return outline(img)


def log_seat():
    img, d = new(30, 16)
    d.rounded_rectangle([2, 6, 27, 14], radius=3, fill=WOOD)
    rect(d, 4, 7, 25, 7, WOOD_L)
    rect(d, 4, 13, 25, 13, WOOD_D)
    d.ellipse([2, 6, 8, 14], fill=(222, 178, 120, 255))
    d.ellipse([4, 8, 6, 12], fill=WOOD_L)
    d.ellipse([6, 3, 24, 8], fill=SNOW)
    return outline(img)


STONE_M = (122, 132, 152, 255)
MOSS = (96, 138, 104, 255)


def pillar(kind):
    if kind == "a":
        img, d = new(24, 54)
        rect(d, 5, 14, 18, 50, STONE)
        d.polygon([(5, 14), (18, 14), (18, 6), (12, 10), (9, 2), (5, 8)], fill=STONE)         # abgebrochene Spitze
        rect(d, 13, 8, 18, 50, STONE_D)
        rect(d, 5, 14, 6, 50, STONE_L)
        for y in (20, 28, 36, 44):
            rect(d, 5, y, 18, y, STONE_D)
        d.polygon([(3, 50), (20, 50), (21, 53), (2, 53)], fill=STONE_D)
        for (x, y) in ((6, 30), (7, 31), (6, 40), (8, 41), (7, 22)):
            d.point((x, y), fill=MOSS)
        d.ellipse([4, 5, 14, 9], fill=SNOW)
        d.ellipse([12, 12, 19, 15], fill=SNOW)
    else:
        img, d = new(22, 34)
        rect(d, 4, 14, 17, 30, STONE)
        rect(d, 12, 14, 17, 30, STONE_D)
        rect(d, 4, 14, 5, 30, STONE_L)
        d.polygon([(4, 14), (17, 14), (15, 9), (10, 12), (6, 8)], fill=STONE)
        rect(d, 3, 30, 18, 32, STONE_D)
        rect(d, 4, 22, 17, 22, STONE_D)
        d.ellipse([4, 8, 16, 13], fill=SNOW)
        for (x, y) in ((5, 26), (6, 27)):
            d.point((x, y), fill=MOSS)
    return outline(img)


def standing_stone():
    img, d = new(22, 48)
    d.polygon([(4, 44), (3, 12), (9, 3), (16, 6), (18, 44)], fill=STONE)
    d.polygon([(11, 44), (11, 5), (16, 6), (18, 44)], fill=STONE_D)
    d.line([(4, 12), (4, 44)], fill=STONE_L)
    for (x, y, h) in ((9, 14, 5), (9, 24, 6), (12, 30, 5)):                                  # leuchtende Runen
        rect(d, x, y, x, y + h, (110, 226, 255, 255))
        d.point((x + 1, y + 2), fill=(176, 244, 255, 255))
        d.point((x - 1, y + 1), fill=(110, 226, 255, 255))
    d.ellipse([6, 1, 16, 6], fill=SNOW)
    return outline(img)


def rune_stone():
    img, d = new(32, 40)
    d.polygon([(4, 36), (2, 14), (9, 4), (22, 3), (29, 12), (28, 36)], fill=STONE)
    d.polygon([(16, 36), (15, 5), (22, 3), (29, 12), (28, 36)], fill=STONE_D)
    d.line([(3, 14), (4, 36)], fill=STONE_L)
    d.polygon([(16, 12), (22, 12), (19, 28)], fill=(120, 232, 255, 255))                      # großes Leuchtzeichen
    d.polygon([(17, 14), (21, 14), (19, 24)], fill=(214, 250, 255, 255))
    for (x, y) in ((8, 16), (8, 22), (9, 28), (24, 22), (25, 28)):
        rect(d, x, y, x, y + 3, (110, 226, 255, 255))
    d.ellipse([7, 1, 25, 8], fill=SNOW)
    return outline(img)


def arch():
    img, d = new(70, 60)
    # linker Pfeiler (hoch) und rechter Pfeiler (abgebrochen)
    for (x0, x1, top) in ((4, 15, 14), (54, 65, 26)):
        rect(d, x0, top, x1, 55, STONE)
        rect(d, x1 - 4, top, x1, 55, STONE_D)
        rect(d, x0, top, x0 + 1, 55, STONE_L)
        for y in range(top + 6, 55, 8):
            rect(d, x0, y, x1, y, STONE_D)
        rect(d, x0 - 1, 53, x1 + 1, 56, STONE_D)
    d.polygon([(54, 26), (65, 26), (62, 22), (58, 24), (55, 21)], fill=STONE)             # abgebrochene Kante
    # Bogenrest: wölbt sich vom linken Pfeiler nach rechts und endet abgebrochen
    outer = [(15, 14), (19, 9), (26, 6), (34, 6), (41, 9), (45, 13)]
    inner = [(43, 19), (39, 15), (33, 13), (26, 13), (20, 16), (15, 22)]
    d.polygon(outer + inner, fill=STONE)
    d.polygon([(26, 6), (34, 6), (41, 9), (45, 13), (43, 19), (39, 15), (33, 13), (26, 13)], fill=STONE_L)
    d.line([(33, 6), (33, 13)], fill=STONE_D)
    d.line([(24, 7), (25, 13)], fill=STONE_D)
    d.line([(40, 9), (39, 15)], fill=STONE_D)
    d.polygon([(45, 13), (43, 19), (47, 17)], fill=STONE_D)                                # Bruchkante
    for (x, y, w, h) in ((30, 48, 12, 7), (22, 50, 6, 5), (44, 50, 8, 5)):                 # heruntergefallene Blöcke
        rect(d, x, y, x + w, y + h, STONE)
        rect(d, x, y, x + w, y, STONE_L)
        rect(d, x + w, y, x + w, y + h, STONE_D)
        d.ellipse([x, y - 3, x + w, y + 1], fill=SNOW)
    for (x, y) in ((6, 38), (7, 39), (56, 40), (57, 41), (8, 24)):
        d.point((x, y), fill=MOSS)
    d.ellipse([3, 9, 16, 15], fill=SNOW)
    d.ellipse([18, 3, 36, 9], fill=SNOW)
    d.ellipse([53, 21, 66, 27], fill=SNOW)
    return outline(img)


def fishing_hut():
    img, d = new(50, 52)
    logs(d, 8, 26, 41, 46)
    window(d, 14, 31, 20, 36)
    door(d, 28, 32, 36, 44)
    roof(d, 3, 46, 28, 6, 10, (ROOF2, ROOF2_L, ROOF2_D))
    rect(d, 38, 0, 40, 9, IRON)                                                           # Ofenrohr
    d.ellipse([37, -2, 41, 1], fill=SNOW)
    rect(d, 10, 47, 39, 48, SNOW_D)
    return outline(img)


def ice_hole():
    img, d = new(22, 12)
    d.ellipse([1, 1, 20, 10], fill=(214, 236, 252, 255))
    d.ellipse([3, 2, 18, 9], fill=(30, 54, 96, 255))
    d.ellipse([5, 3, 14, 6], fill=(48, 84, 130, 255))
    d.point((15, 4), fill=(150, 200, 240, 255))
    return outline(img)


def stool():
    img, d = new(14, 14)
    rect(d, 3, 8, 4, 12, WOOD_D); rect(d, 9, 8, 10, 12, WOOD_D)
    d.ellipse([1, 4, 12, 9], fill=WOOD_L)
    d.ellipse([2, 5, 11, 8], fill=WOOD)
    d.ellipse([2, 3, 11, 6], fill=SNOW)
    return outline(img)


def bucket():
    img, d = new(14, 14)
    d.polygon([(2, 4), (11, 4), (10, 12), (3, 12)], fill=(150, 158, 176, 255))
    rect(d, 3, 4, 4, 12, STONE_L)
    rect(d, 2, 4, 11, 5, IRON)
    d.arc([2, 0, 11, 8], 180, 360, fill=IRON)
    d.polygon([(4, 3), (9, 3), (8, 1), (5, 1)], fill=(186, 200, 214, 255))                  # Fisch im Eimer
    return outline(img)


def ice_lake(w, h, seed):
    """Großer Eis-Fleck mit unregelmäßigem Ufer, Rissen und Glitzern (Bodenbild, kein Fußpunkt)."""
    rnd = random.Random(seed)
    img = Image.new("RGBA", (w, h), CLEAR)
    px = img.load()
    ph = [rnd.random() * 6.28 for _ in range(4)]
    cols = [(150, 196, 236), (168, 208, 242), (184, 218, 246), (202, 230, 250)]
    rim = (238, 246, 255)
    for y in range(h):
        for x in range(w):
            dx, dy = (x - w / 2) / (w / 2), (y - h / 2) / (h / 2)
            ang = math.atan2(dy, dx)
            r = math.hypot(dx, dy) * (1 + 0.05 * math.sin(3 * ang + ph[0]) + 0.035 * math.sin(5 * ang + ph[1]) + 0.02 * math.sin(9 * ang + ph[2]))
            if r >= 1.0:
                continue
            if r > 0.93:
                px[x, y] = rim + (255,)
            elif r > 0.86:
                px[x, y] = (214, 234, 252, 255)
            else:
                n = (math.sin(x * 0.045 + ph[3]) + math.sin(y * 0.06 + ph[0]) + math.sin((x + y) * 0.03 + ph[1])) / 3
                idx = 0 if n < -0.35 else 1 if n < 0.05 else 2 if n < 0.45 else 3
                if r > 0.74:
                    idx = min(3, idx + 1)
                px[x, y] = cols[idx] + (255,)
    d = ImageDraw.Draw(img)
    for _ in range(9):                                                              # Risse
        x, y = w / 2 + rnd.uniform(-0.45, 0.45) * w / 2, h / 2 + rnd.uniform(-0.45, 0.45) * h / 2
        a = rnd.random() * 6.28
        pts = [(x, y)]
        for _ in range(rnd.randint(5, 10)):
            a += rnd.uniform(-0.7, 0.7)
            x, y = x + math.cos(a) * rnd.randint(8, 22), y + math.sin(a) * rnd.randint(6, 14)
            pts.append((x, y))
        d.line(pts, fill=(120, 170, 220, 255), width=1)
        d.line([(px_ + 1, py_ - 1) for px_, py_ in pts], fill=(236, 248, 255, 255), width=1)
    for _ in range(w * h // 900):                                                    # Glitzern
        x, y = rnd.randint(int(w * 0.12), int(w * 0.88)), rnd.randint(int(h * 0.12), int(h * 0.88))
        if px[x, y][3] > 0:
            d.point((x, y), fill=(255, 255, 255, 255))
            d.point((x + 1, y), fill=(210, 240, 255, 255))
    return img


# ------------------------------------------------------------------ Bodenschmuck
def soft_ellipse(w, h, color, alpha, seed=0):
    img = Image.new("RGBA", (w, h), CLEAR)
    px = img.load()
    rnd = random.Random(seed)
    ph = [rnd.random() * 6.28 for _ in range(2)]
    for y in range(h):
        for x in range(w):
            dx, dy = (x - w / 2) / (w / 2), (y - h / 2) / (h / 2)
            ang = math.atan2(dy, dx)
            r = math.hypot(dx, dy) * (1 + 0.1 * math.sin(3 * ang + ph[0]))
            if r < 1.0:
                a = (1 - r) ** 0.8
                px[x, y] = color + (int(alpha * min(1.0, a * 1.8)),)
    return img


def soil(seed=3):
    img = Image.new("RGBA", (64, 40), CLEAR)
    d = ImageDraw.Draw(img)
    rnd = random.Random(seed)
    d.rounded_rectangle([1, 1, 62, 38], radius=6, fill=(110, 84, 74, 255))
    for y in range(6, 36, 6):                                                        # Ackerfurchen
        d.line([(4, y), (59, y)], fill=(86, 64, 60, 255), width=2)
        d.line([(4, y - 2), (59, y - 2)], fill=(132, 104, 90, 255), width=1)
    for _ in range(14):                                                              # Schneeflecken
        x, y = rnd.randint(4, 56), rnd.randint(4, 34)
        d.ellipse([x, y, x + rnd.randint(4, 8), y + rnd.randint(2, 4)], fill=(236, 244, 254, 255))
    d.rounded_rectangle([1, 1, 62, 38], radius=6, outline=(68, 52, 52, 255))
    return img


def cobble(seed=5):
    img = Image.new("RGBA", (64, 64), (156, 160, 176, 255))
    d = ImageDraw.Draw(img)
    rnd = random.Random(seed)
    for row, y in enumerate(range(0, 64, 10)):
        x = -(row % 2) * 7
        while x < 64:
            w = rnd.randint(11, 16)
            col = rnd.choice(((170, 174, 190), (160, 166, 182), (178, 180, 196), (150, 156, 172)))
            d.rounded_rectangle([x + 1, y + 1, x + w - 1, y + 8], radius=3, fill=col + (255,))
            d.line([(x + 2, y + 2), (x + w - 3, y + 2)], fill=(198, 204, 218, 255))
            x += w
    for _ in range(18):
        x, y = rnd.randint(0, 60), rnd.randint(0, 60)
        d.ellipse([x, y, x + rnd.randint(3, 6), y + 2], fill=(238, 246, 254, 255))
    return img


def ruin_floor(seed=9):
    img = Image.new("RGBA", (64, 64), (134, 142, 160, 255))
    d = ImageDraw.Draw(img)
    rnd = random.Random(seed)
    for gx in range(0, 64, 21):
        for gy in range(0, 64, 21):
            col = rnd.choice(((144, 152, 170), (138, 146, 164), (150, 158, 176)))
            d.rectangle([gx + 1, gy + 1, gx + 19, gy + 19], fill=col + (255,))
            d.line([(gx + 2, gy + 2), (gx + 18, gy + 2)], fill=(176, 184, 200, 255))
            if rnd.random() < 0.7:
                x, y = gx + rnd.randint(3, 14), gy + rnd.randint(3, 14)
                d.line([(x, y), (x + rnd.randint(-5, 5), y + rnd.randint(2, 6))], fill=(96, 104, 124, 255))
    for _ in range(14):
        x, y = rnd.randint(0, 60), rnd.randint(0, 60)
        d.ellipse([x, y, x + rnd.randint(2, 5), y + rnd.randint(2, 3)], fill=rnd.choice(((104, 146, 108), (238, 246, 254))) + (255,))
    return img


def trail_stamp(seed):
    img = soft_ellipse(36, 26, (166, 184, 214), 240, seed)
    d = ImageDraw.Draw(img)
    rnd = random.Random(seed + 40)
    for _ in range(6):
        x, y = rnd.randint(8, 27), rnd.randint(7, 18)
        d.point((x, y), fill=(124, 140, 172, 230))
    for _ in range(3):
        x, y = rnd.randint(8, 27), rnd.randint(7, 18)
        d.point((x, y), fill=(210, 222, 242, 230))
    return img


def ruin_plaza(w=380, h=330, seed=12):
    """Rundlicher, verwitterter Plattenboden mit Schnee und Moos (ein Bild statt vieler Kacheln)."""
    rnd = random.Random(seed)
    img = Image.new("RGBA", (w, h), CLEAR)
    px = img.load()
    ph = [rnd.random() * 6.28 for _ in range(5)]
    cols = [(144, 152, 170), (136, 144, 162), (152, 160, 178), (128, 136, 154)]
    for y in range(h):
        for x in range(w):
            dx, dy = (x - w / 2) / (w / 2), (y - h / 2) / (h / 2)
            ang = math.atan2(dy, dx)
            r = math.hypot(dx, dy) * (1 + 0.07 * math.sin(3 * ang + ph[0]) + 0.05 * math.sin(5 * ang + ph[1]) + 0.03 * math.sin(8 * ang + ph[2]))
            if r > 1.0:
                continue
            n = (math.sin(x * 0.09 + ph[3]) + math.sin(y * 0.11 + ph[0]) + math.sin((x - y) * 0.07 + ph[1])) / 3
            if r > 0.78 and n + (r - 0.78) * 4.2 > 0.5:
                continue                                                  # ausgefranster Rand
            row = y // 22
            off = 11 if row % 2 else 0
            col = (x + off) // 22
            hsh = ((col * 73856093) ^ (row * 19349663) ^ seed) & 0xFFFF
            color = cols[hsh % 4]
            if y % 22 == 0 or (x + off) % 22 == 0:
                color = (92, 100, 120)
            elif y % 22 == 1 or (x + off) % 22 == 1:
                color = (176, 184, 202)
            elif hsh % 13 == 0 and (x * 7 + y * 3) % 5 == 0:
                color = (104, 146, 108)                                    # Moos
            elif hsh % 9 == 0 and (x + y) % 11 == 0:
                color = (96, 104, 124)                                     # Riss
            sn = (math.sin(x * 0.05 + ph[2]) + math.sin(y * 0.045 + ph[4]) + math.sin((x + y) * 0.03 + ph[3])) / 3
            if sn > 0.45 or r > 0.93:
                color = (240, 247, 255)
            elif sn > 0.3:
                color = (214, 228, 246)
            px[x, y] = color + (255,)
    return img


def make_nature2():
    save(tent("a"), "tent_a.png")
    save(tent("b"), "tent_b.png")
    save(drying_rack(), "drying_rack.png")
    save(log_seat(), "log_seat.png")
    save(pillar("a"), "pillar_a.png")
    save(pillar("b"), "pillar_b.png")
    save(standing_stone(), "standing_stone.png")
    save(rune_stone(), "rune_stone.png")
    save(arch(), "arch.png")
    save(fishing_hut(), "fishing_hut.png")
    save(ice_hole(), "ice_hole.png")
    save(stool(), "stool.png")
    save(bucket(), "bucket.png")
    save(ice_lake(720, 460, 4), "lake_ice.png")
    save(ice_lake(300, 200, 9), "pond_ice.png")
    save(soft_ellipse(120, 64, (255, 255, 255), 150, 1), "patch_light.png")
    save(soft_ellipse(120, 64, (176, 196, 228), 120, 2), "patch_dark.png")
    save(soft_ellipse(38, 20, (196, 226, 250), 230, 3), "ice_patch.png")
    save(soft_ellipse(84, 52, (70, 66, 84), 170, 4), "ash.png")
    save(trail_stamp(1), "trail_a.png")
    save(trail_stamp(2), "trail_b.png")
    save(soil(), "soil.png")
    save(cobble(), "cobble.png")
    save(ruin_floor(), "ruin_floor.png")
    save(ruin_plaza(), "ruin_plaza.png")


def make_all():
    make_village()
    make_nature()
    make_nature2()


if __name__ == "__main__":
    make_all()
    print("Welt-Grafik fertig")
