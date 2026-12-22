"""The designs of the card frames: one function per region or set, one per rarity (tools/art/card_frames.py explains the
parts of a design). Shapes and light come from tools/art/frame_forge.py."""
import math

import numpy as np
from PIL import Image

from card_frames import CELLS, SPOTS, ATLAS, MARGIN, W, H, T, RING_R, RING_SCALE, OUT
from frame_forge import (Forge, L, Mat, arc, bezier, blade, circle, cog, crescent, flame, leaf, line, ngon, on_bottom, on_left,
                         on_ring, on_top, poly, rect, shard, spiral, star, stroke)

# ---------- materials ----------
STEEL = Mat("#1b2130", "#5b6780", "#b4c0d6", "#ffffff", "brushed", 0.12, 0.8)
DARKSTEEL = Mat("#0c0f16", "#2c3342", "#66728a", "#c8d4ea", "brushed", 0.12, 0.6)
BLACKIRON = Mat("#08080b", "#24232b", "#56535f", "#b9b2c0", "fine", 0.35, 0.45, 18)
SILVER = Mat("#2b3246", "#8390ab", "#dfe7f5", "#ffffff", "fine", 0.05, 0.9)
GOLD = Mat("#4a2805", "#b57a1c", "#f5cf62", "#fffbe0", "fine", 0.06, 0.95)
PALEGOLD = Mat("#5a3c12", "#c79a44", "#ffe9a8", "#ffffff", "fine", 0.05, 0.95)
OLDGOLD = Mat("#2e1d06", "#80601e", "#cfa94e", "#fff2b8", "fine", 0.22, 0.7)
BRASS = Mat("#33200a", "#94651d", "#e2b254", "#fff3bd", "fine", 0.10, 0.85)
COPPER = Mat("#330f05", "#94441f", "#e08a52", "#ffdcbc", "fine", 0.12, 0.8)
BRONZE = Mat("#241507", "#6b4a26", "#b98d55", "#f5dcae", "fine", 0.2, 0.6)
BONE = Mat("#3b3022", "#a6957a", "#eee2c6", "#ffffff", "grain", 0.35, 0.3, 14)
BLACK = Mat("#030306", "#101017", "#2c2d3a", "#9095ad", "none", 0, 0.5)


def light(c, hot, white="#ffffff"):
    return Mat("#000000", c, hot, white, "none")


def gem(dark, mid, lit):
    return Mat(dark, mid, lit, "#ffffff", "none", 0, 1.0, 22)


def set_gem(metal, stone, x, y, r, n=6, rot=0.0, ry=1.0):
    """A cut stone in a metal setting."""
    return [L(metal, "round", ngon(x, y, r * 1.38, n, rot), r * 0.45), L(stone, "ridge", ngon(x, y, r, n, rot), r)]


# ---------- the regions ----------
def crimson_reach():
    lacquer = Mat("#2a0206", "#8c1218", "#e0403a", "#ffd0c0", "fine", 0.10, 0.9)
    blood = gem("#3a0006", "#c8101c", "#ff6a58")
    return {"rails": [(BLACKIRON, "bevel", 0, 22, 5), (lacquer, "round", 7, 16, 4.5)],
            "motif": [L(BLACKIRON, "ridge", blade(-7, 3, -62, 17, 8, 3), 5), L(BLACKIRON, "bevel", rect(-4, 4, 4, 20, 2), 2.5)],
            "corner": [L(BLACKIRON, "ridge", blade(18, 18, 64, 128, 26, -22) + blade(18, 18, 26, 116, 26, 22), 9),
                       L(lacquer, "ridge", blade(12, 14, 78, 100, 15, -14) + blade(14, 12, 12, 92, 15, 14), 6),
                       L(BLACKIRON, "ridge", blade(26, 26, -135, 60, 24), 9),
                       *set_gem(BLACKIRON, blood, 26, 26, 12, 4, 45)],
            "mid": [L(BLACKIRON, "ridge", blade(-6, 10, 28, 52, 15, 6) + blade(6, 10, 152, 52, 15, -6) + blade(-4, 10, -28, 44, 13, -4) + blade(4, 10, -152, 44, 13, 4), 6),
                    *set_gem(BLACKIRON, blood, 0, 11, 9, 4, 0)],
            "body": ["#4a1418", "#1a070c"]}


def iron_dominion():
    plate = Mat("#1d2431", "#66738c", "#c2cee2", "#ffffff", "brushed", 0.16, 0.8)
    blue = Mat("#0a1226", "#2a3f6e", "#6f8cc8", "#dfe9ff", "fine", 0.08, 0.7)
    chev = lambda o, t: poly((o, o), (118 - o, o), (100 - o, o + t), (o + t, o + t), (o + t, 100 - o), (o, 118 - o))
    return {"rails": [(plate, "bevel", 0, 22, 4), (DARKSTEEL, "sink", 9, 13, 2)],
            "motif": [L(DARKSTEEL, "sink", rect(-33, 0, -31, 22) + rect(31, 0, 33, 22), 1), L(plate, "round", circle(0, 11, 6), 6, shadow=0.8)],
            "corner": [L(plate, "bevel", chev(-6, 30), 5), L(blue, "bevel", chev(6, 13), 3), L(plate, "round", circle(17, 17, 7) + circle(92, 12, 4.5) + circle(12, 92, 4.5), 5, shadow=0.8),
                       L(plate, "bevel", poly((36, 36), (74, 36), (36, 74)), 5)],
            "mid": [L(plate, "bevel", poly((-46, -7), (46, -7), (34, 24), (12, 32), (0, 40), (-12, 32), (-34, 24)), 5),
                    L(blue, "bevel", poly((-26, 2), (0, 16), (26, 2), (26, 11), (0, 26), (-26, 11)), 3), L(plate, "round", circle(-37, 1, 3.5) + circle(37, 1, 3.5), 4)],
            "body": ["#5d6a82", "#262e3f"]}


def frostmere():
    ice = Mat("#12385e", "#4f9fd2", "#bfeaff", "#ffffff", "facets", 0.55, 0.75, 16)
    snow = Mat("#8fb2cc", "#d2e6f4", "#ffffff", "#ffffff", "fine", 0.25, 0.2)
    deep = Mat("#081c36", "#1f5c92", "#69bdf0", "#ffffff", "facets", 0.6, 0.8, 16)
    return {"rails": [(deep, "bevel", 0, 22, 5), (ice, "ridge", 3, 18, 7)],
            "motif": [L(ice, "ridge", shard(-12, 17, 88, 22, 9) + shard(8, 18, 92, 15, 7), 4), L(ice, "ridge", shard(4, 6, -80, 15, 8), 4)],
            "corner": [L(deep, "ridge", shard(24, 24, 60, 122, 30) + shard(24, 24, 30, 112, 30), 12),
                       L(ice, "ridge", shard(10, 26, 80, 124, 24) + shard(26, 10, 10, 104, 24), 9),
                       L(ice, "ridge", shard(30, 30, 45, 76, 26), 10),
                       L(ice, "ridge", shard(34, 34, -135, 68, 34) + shard(24, 12, -112, 30, 16) + shard(12, 24, -158, 30, 16), 12)],
            "mid": [L(ice, "ridge", shard(-10, 8, 14, 56, 16) + shard(10, 8, 166, 56, 16), 7), L(deep, "ridge", shard(-6, 4, 62, 34, 13) + shard(6, 4, 118, 34, 13), 6),
                    L(ice, "ridge", shard(0, 22, -90, 40, 18) + shard(0, 2, 90, 32, 18), 8), L(snow, "round", star(0, 10, 13, 6, 0.42), 4)],
            "body": ["#2f6e9c", "#0d2744"]}


def gearhaven():
    glass = light("#ff9a20", "#ffd070", "#fff8dc")
    dark = Mat("#120b06", "#37271a", "#70543a", "#d8b890", "fine", 0.2, 0.5)
    return {"rails": [(dark, "bevel", 0, 22, 3), (BRASS, "round", 1, 9, 4), (COPPER, "round", 12, 21, 4.5)],
            "motif": [L(BRASS, "bevel", rect(-7, -2, 7, 24, 2), 3), L(dark, "sink", rect(-1, -2, 1, 24), 1)],
            "corner": [L(COPPER, "bevel", cog(62, 22, 34, 12, 0.2, 8), 3.5, cut=circle(62, 22, 12)), L(COPPER, "bevel", cog(22, 66, 36, 12, 0.2, 2), 3.5, cut=circle(22, 66, 13)),
                       L(BRASS, "bevel", cog(24, 24, 44, 14, 0.18, 6), 4), L(dark, "sink", circle(24, 24, 27), 3), L(BRASS, "bevel", cog(24, 24, 18, 8, 0.24, 0), 3), L(glass, "glow", circle(24, 24, 7), glow=10)],
            "mid": [L(COPPER, "bevel", cog(-26, 10, 21, 10, 0.24, 4) + cog(26, 10, 21, 10, 0.24, 14), 3), L(BRASS, "round", rect(-22, -9, 22, 31, 14), 6), L(glass, "glow", rect(-11, 3, 11, 19, 8), glow=12)],
            "body": ["#6d4a22", "#2a1a0e"]}


def cinderholt():
    rock = Mat("#0a0706", "#2b211e", "#64524b", "#b8a59a", "facets", 0.95, 0.35, 12)
    lava = light("#ff5a10", "#ff9a30", "#fff0b0")
    crack = lambda pts, w=2.4: line(*pts, w=w)
    return {"rails": [(rock, "bevel", 0, 22, 5)],
            "motif": [L(lava, "glow", crack([(-32, 12), (-20, 8), (-10, 14), (2, 9), (14, 15), (24, 9), (32, 12)], 2.2) + crack([(2, 9), (5, 2)], 1.6) + crack([(-10, 14), (-13, 21)], 1.6), glow=8)],
            "corner": [L(rock, "bevel", poly((-14, -10), (54, -14), (112, -4), (100, 26), (66, 40), (44, 70), (36, 108), (8, 126), (-12, 100), (-16, 44)), 8),
                       L(rock, "ridge", poly((-10, -12), (44, -16), (54, 22), (22, 54), (-16, 46)), 14),
                       L(lava, "glow", crack([(100, 8), (78, 16), (62, 10), (46, 30), (28, 36), (34, 54), (18, 74), (22, 92), (10, 114)], 3.4) + crack([(28, 36), (10, 22), (4, 4)], 2.6) + crack([(62, 10), (58, -4)], 2), glow=13)],
            "mid": [L(rock, "bevel", poly((-54, 0), (-34, -13), (8, -16), (40, -11), (56, 2), (38, 26), (14, 38), (-20, 34), (-42, 22)), 8),
                    L(lava, "glow", crack([(-54, 11), (-36, 6), (-20, 14), (0, 8), (18, 16), (38, 8), (54, 12)], 3) + crack([(0, 8), (-4, 28)], 2.4) + crack([(18, 16), (24, -8)], 2), glow=12)],
            "body": ["#4a2a1c", "#160c09"]}


def hollowfen():
    root = Mat("#0a120c", "#2c3d29", "#6d8258", "#c4d6a4", "grain", 0.8, 0.25, 12)
    pale = Mat("#17221a", "#4a5f45", "#93a87e", "#dcecc4", "grain", 0.7, 0.25, 12)
    wisp = light("#28d878", "#8cffb4", "#f0fff4")
    cap = Mat("#0c3a26", "#27a066", "#8af0b4", "#f4fff6", "fine", 0.1, 0.6)
    u = np.linspace(-32, 32, 33)
    wave = lambda ph, w: stroke(np.stack([u, 11 + 6 * np.sin(u / 64 * math.tau + ph)], 1), w)
    shroom = lambda x, y, a, s: [L(pale, "round", line((x, y), (x + math.cos(math.radians(a)) * 20 * s, y + math.sin(math.radians(a)) * 20 * s), w=5 * s), 3),
                                 L(cap, "round", _turn([np.array([(-13, 0), (-11, -8), (-5, -13), (5, -13), (11, -8), (13, 0), (0, 3)]) * s], x + math.cos(math.radians(a)) * 20 * s, y + math.sin(math.radians(a)) * 20 * s, a + 90), 6 * s),
                                 L(wisp, "glow", circle(x + math.cos(math.radians(a)) * 23 * s, y + math.sin(math.radians(a)) * 23 * s, 2.2 * s), glow=9)]
    return {"rails": [(root, "round", 2, 20, 8)],
            "motif": [L(root, "round", wave(0, 11), 5), L(pale, "round", wave(math.pi, 8), 4)],
            "corner": [L(root, "round", stroke(bezier((4, 130), (30, 80), (-10, 30), (30, 16), n=40), 8, 26) + stroke(bezier((124, 6), (80, 32), (40, -8), (18, 30), n=40), 8, 26), 9),
                       L(pale, "round", stroke(bezier((26, 112), (44, 70), (18, 44), (14, 8), n=40), 3, 15) + stroke(bezier((110, 26), (70, 44), (50, 14), (10, 12), n=40), 3, 14) + stroke(bezier((40, 30), (58, 44), (60, 60), (52, 74)), 11, 2), 6),
                       *shroom(52, 30, 58, 1.1), *shroom(26, 66, 20, 0.95), *shroom(20, 24, -140, 0.95)],
            "mid": [L(root, "round", stroke(bezier((-56, 14), (-30, -8), (-10, 30), (0, 6), n=30), 6, 15) + stroke(bezier((56, 14), (30, -8), (10, 30), (0, 6), n=30), 6, 15), 6),
                    *shroom(-14, 14, 60, 0.8), *shroom(14, 14, 120, 0.8), *shroom(0, 10, -90, 0.8)],
            "body": ["#2f4a35", "#0d1810"]}


def _turn(polys, x, y, deg):
    c, s = math.cos(math.radians(deg)), math.sin(math.radians(deg))
    return [np.stack([x + p[:, 0] * c - p[:, 1] * s, y + p[:, 0] * s + p[:, 1] * c], 1) for p in polys]


def saltspire():
    rope = Mat("#2e2214", "#8a7046", "#d8c08a", "#fff4d4", "grain", 0.3, 0.25, 14)
    verd = Mat("#06282c", "#1f7a7c", "#6fd8cc", "#eafff8", "fine", 0.3, 0.7)
    pearl = Mat("#58708a", "#b8cfdc", "#f4fbff", "#ffffff", "none", 0, 0.9, 20)
    twist = [np.array([(o - 5, 16), (o + 1, 14), (o + 9, 4), (o + 11, 1), (o + 5, 2), (o - 3, 11)]) for o in range(-32, 32, 8)]
    curl = lambda x, y, r, st, way, w=11: spiral(x, y, r, 1.35, st, w, 3, way)
    return {"rails": [(verd, "bevel", 0, 22, 4), (rope, "round", 0, 15, 6)],
            "motif": [L(rope, "round", twist, 3, shadow=0.7), L(verd, "round", circle(0, 19, 3), 3)],
            "corner": [L(verd, "round", stroke(bezier((8, 134), (6, 80), (24, 46), (54, 52), n=40), 5, 15) + stroke(bezier((124, 8), (80, 4), (46, 20), (52, 54), n=40), 5, 15), 7),
                       L(verd, "round", curl(40, 40, 32, 200, 1, 15), 7), L(verd, "round", curl(82, 20, 17, 160, 1, 8) + curl(20, 86, 17, 290, -1, 8), 4),
                       L(verd, "round", curl(6, 6, 20, 60, -1, 10), 5),
                       L(pearl, "round", circle(40, 40, 10), 10), L(pearl, "round", circle(82, 20, 5) + circle(20, 86, 5) + circle(5, 5, 6), 6)],
            "mid": [L(verd, "round", curl(-26, 10, 20, 20, 1, 10) + curl(26, 10, 20, 160, -1, 10), 5),
                    L(verd, "round", [np.array([(0, 34)] + [(math.cos(a) * 21, 8 - math.sin(a) * 23) for a in np.radians(np.linspace(-20, 200, 30))])], 6), L(verd, "sink", line((0, 30), (-13, -4), w=1.6) + line((0, 30), (0, -10), w=1.6) + line((0, 30), (13, -4), w=1.6), 1), L(pearl, "round", circle(0, 24, 7), 7)],
            "body": ["#1d5f66", "#0a2329"]}


def starweald():
    night = Mat("#070a24", "#1b2260", "#4550a8", "#c8d0ff", "marble", 0.5, 0.6)
    glowst = light("#a08cff", "#e0d8ff")
    return {"rails": [(night, "bevel", 0, 22, 3), (SILVER, "round", 0, 5, 2.5), (SILVER, "round", 18, 22, 2)],
            "motif": [L(SILVER, "ridge", star(0, 11, 8, 4, 0.34), 4), L(glowst, "glow", circle(-20, 9, 1.4) + circle(16, 14, 1.2) + circle(28, 8, 1.0), glow=5)],
            "corner": [L(night, "bevel", [np.array([(-4, -4), (100, -4)] + [(-4 + math.cos(a) * 104, -4 + math.sin(a) * 104) for a in np.linspace(0, math.pi / 2, 30)][1:-1] + [(-4, 100)])], 4),
                       L(SILVER, "round", arc(-4, -4, 104, 2, 88, 5), 3), L(SILVER, "round", arc(-4, -4, 74, 4, 86, 2.6), 2),
                       L(SILVER, "round", crescent(38, 38, 27, 45, 0.66), 7), L(SILVER, "ridge", star(52, 52, 14, 4, 0.3, -45), 6),
                       L(glowst, "glow", circle(80, 14, 2.4) + circle(14, 80, 2.4) + circle(92, 38, 1.8) + circle(38, 92, 1.8) + circle(66, 66, 0.1) + circle(12, 12, 2.6), glow=9),
                       L(SILVER, "ridge", star(72, 72, 26, 4, 0.16, -45), 5)],
            "mid": [L(SILVER, "round", arc(0, 11, 25, 0, 360, 4.5), 2.5), L(SILVER, "round", stroke(np.stack([34 * np.cos(np.linspace(0, math.tau, 50)), 11 + 9 * np.sin(np.linspace(0, math.tau, 50))], 1), 3), 2),
                    L(SILVER, "ridge", star(0, 11, 31, 4, 0.26, 0), 7), L(glowst, "glow", circle(0, 11, 4), glow=14)],
            "body": ["#2b3074", "#0c0f2c"]}


def thornwild():
    bark = Mat("#150c05", "#4a3018", "#8f6a3c", "#d8bc88", "grain", 0.9, 0.2, 10)
    green = Mat("#0c2408", "#3b7a22", "#93cf4c", "#f0ffc8", "fine", 0.18, 0.5)
    young = Mat("#1c3a0a", "#6aa82c", "#c4ec70", "#fbffe0", "fine", 0.14, 0.5)
    berry = gem("#4a0410", "#c41c34", "#ff8a80")
    u = np.linspace(-32, 32, 33)
    vine = stroke(np.stack([u, 11 + 7 * np.sin(u / 64 * math.tau)], 1), 5)
    return {"rails": [(bark, "round", 1, 21, 8)],
            "motif": [L(green, "round", vine, 3), L(young, "ridge", leaf(-16, 5, -35, 20, 11, 2) + leaf(16, 17, 150, 20, 11, 2), 4), L(green, "ridge", blade(2, 11, 70, 11, 5) + blade(-2, 11, -110, 11, 5), 3)],
            "corner": [L(bark, "round", stroke(bezier((8, 132), (16, 60), (0, 20), (36, 20), n=40), 8, 22) + stroke(bezier((124, 8), (60, 16), (20, 0), (20, 36), n=40), 8, 22), 9),
                       L(green, "ridge", leaf(26, 26, 74, 98, 38, -8) + leaf(26, 26, 16, 92, 38, 8) + leaf(30, 20, -150, 48, 26, 6) + leaf(20, 30, -120, 48, 26, -6), 10),
                       L(young, "ridge", leaf(24, 24, 45, 78, 36), 10), L(bark, "sink", line((28, 28), (72, 72), w=1.5), 1), L(berry, "round", circle(24, 22, 9) + circle(36, 14, 6.5) + circle(15, 36, 6.5), 8)],
            "mid": [L(green, "ridge", leaf(-4, 12, 14, 56, 24, 5) + leaf(4, 12, 166, 56, 24, -5) + leaf(-4, 8, -20, 46, 19, -4) + leaf(4, 8, -160, 46, 19, 4), 7), L(young, "ridge", leaf(0, 6, 90, 34, 19), 6), L(berry, "round", circle(0, 6, 7) + circle(-9, 14, 5) + circle(9, 14, 5), 6)],
            "body": ["#3c5428", "#141d0c"]}


def gallowmere():
    leather = Mat("#0d0a0c", "#2f2630", "#665668", "#c8b8c4", "fine", 0.45, 0.3, 14)
    dark = Mat("#000000", "#0a0608", "#1a1216", "#443c40", "none", 0, 0.2)
    bow = lambda x, y, r: L(OLDGOLD, "round", circle(x - r, y, r) + circle(x + r, y, r) + circle(x, y - r, r) + circle(x, y + r * 0.7, r * 0.8), r * 0.42,
                            cut=circle(x - r, y, r * 0.5) + circle(x + r, y, r * 0.5) + circle(x, y - r, r * 0.5))
    hole = lambda x, y, r: L(dark, "sink", circle(x, y, r) + poly((x - r * 0.5, y), (x + r * 0.5, y), (x + r * 0.95, y + r * 2.4), (x - r * 0.95, y + r * 2.4)), 1.5)
    return {"rails": [(leather, "bevel", 0, 22, 5), (OLDGOLD, "round", 0, 5, 2.5), (OLDGOLD, "round", 18, 22, 2)],
            "motif": [L(OLDGOLD, "round", ngon(0, 11, 8, 4, 0), 4), hole(0, 9.5, 1.9)],
            "corner": [L(OLDGOLD, "bevel", poly((-6, -6), (96, -6), (90, 24), (46, 30), (30, 46), (24, 90), (-6, 96)), 5),
                       L(leather, "sink", poly((4, 4), (80, 4), (76, 15), (40, 20), (20, 40), (15, 76), (4, 80)), 2),
                       L(OLDGOLD, "round", line((36, 36), (88, 88), w=8), 4), L(OLDGOLD, "bevel", poly((66, 78), (78, 66), (96, 84), (90, 90), (84, 84), (82, 94), (76, 88)) + poly((78, 90), (90, 78), (100, 88), (88, 100)), 3),
                       L(OLDGOLD, "round", circle(16, 16, 11) + circle(38, 16, 11) + circle(16, 38, 11) + circle(36, 36, 13), 5, cut=circle(15, 15, 5) + circle(39, 15, 5) + circle(15, 39, 5))],
            "mid": [L(OLDGOLD, "bevel", poly((-30, -8), (30, -8), (36, 6), (24, 34), (0, 40), (-24, 34), (-36, 6)), 5), L(leather, "sink", poly((-20, -2), (20, -2), (25, 7), (16, 27), (0, 32), (-16, 27), (-25, 7)), 2), L(OLDGOLD, "round", circle(0, 12, 12), 4), hole(0, 9, 3.4)],
            "body": ["#4a3c44", "#181218"]}


def veilspire():
    mirror = Mat("#20344c", "#7fa2c0", "#e4f4ff", "#ffffff", "none", 0, 1.0, 40)
    blue = gem("#16406a", "#66b8ec", "#e6faff")
    dim = Mat("#0c1726", "#2a4866", "#6d9cc0", "#e8f6ff", "fine", 0.05, 0.9)
    sword = lambda x, y, a, n: [L(mirror, "ridge", blade(x, y, a, n, 13), 7), L(SILVER, "round", _turn([p for p in rect(-4, -15, 3, 15, 3) + rect(-24, -3, -2, 3, 3) + circle(-25, 0, 5)], x, y, a), 3)]
    return {"rails": [(dim, "bevel", 0, 22, 4), (mirror, "ridge", 0, 9, 5), (mirror, "ridge", 13, 22, 5)],
            "motif": [L(blue, "ridge", ngon(0, 11, 9, 4, 0), 7)],
            "corner": [L(dim, "bevel", poly((-6, -6), (104, -6), (70, 22), (22, 70), (-6, 104)), 5), L(mirror, "ridge", poly((-6, -6), (78, -6), (40, 14), (14, 40), (-6, 78)), 14),
                       *sword(40, 14, 10, 80), *sword(14, 40, 80, 80), *set_gem(SILVER, blue, 27, 27, 14, 4, 0)],
            "mid": [L(mirror, "ridge", blade(8, 11, 0, 50, 14) + blade(-8, 11, 180, 50, 14), 7), L(mirror, "ridge", poly((0, -18), (17, 11), (0, 40), (-17, 11)), 12), L(blue, "ridge", poly((0, -6), (9, 11), (0, 28), (-9, 11)), 8)],
            "body": ["#466680", "#152334"]}


def cinderforge():
    iron = Mat("#0c0a0a", "#38322f", "#7d736c", "#dcd0c4", "fine", 0.4, 0.5, 18)
    hot = light("#ff6a14", "#ffb048", "#fff4c0")
    ingot = Mat("#5a1c04", "#c4571a", "#ffb060", "#fff2d0", "fine", 0.15, 0.8)
    return {"rails": [(hot, "glow", 5, 19, 1, 6), (iron, "bevel", 0, 6, 3), (iron, "bevel", 17, 22, 2.5)],
            "motif": [L(iron, "bevel", poly((-29, 3), (29, 3), (25, 20), (-25, 20)), 5, shadow=0.2), L(iron, "sink", rect(-10, 9, 10, 14, 2), 1.5)],
            "corner": [L(iron, "bevel", poly((-12, -12), (70, -12), (84, 2), (84, 30), (44, 30), (30, 44), (30, 84), (2, 84), (-12, 70)), 7), L(iron, "round", stroke([(34, 34), (56, 56), (80, 80)], 13, 9), 6),
                       L(ingot, "bevel", poly((6, -4), (62, -4), (68, 16), (0, 16)), 5), L(ingot, "bevel", poly((-4, 22), (16, 22), (16, 62), (-4, 68)), 5), L(hot, "glow", rect(20, 3, 48, 8, 2) + rect(3, 34, 8, 52, 2), glow=9)],
            "mid": [L(iron, "bevel", poly((-48, -10), (48, -10), (42, 12), (-42, 12)), 5), L(ingot, "bevel", poly((-40, 10), (-3, 10), (-7, 24), (-35, 24)) + poly((3, 10), (40, 10), (35, 24), (7, 24)), 4), L(ingot, "bevel", poly((-20, 24), (20, 24), (15, 38), (-15, 38)), 4), L(hot, "glow", rect(-26, -3, 26, 3, 2), glow=10)],
            "body": ["#54433a", "#1c1410"]}


def thornhollow():
    clay = Mat("#1a1a12", "#565a42", "#a0a47e", "#e6e8c8", "fine", 0.5, 0.25, 12)
    sage = Mat("#142a14", "#4a7c48", "#a4d490", "#f4ffe8", "fine", 0.12, 0.5)
    root = Mat("#1e140a", "#6a4c2c", "#b48e60", "#f0dcb4", "grain", 0.5, 0.25, 12)
    fern = lambda x, y, r, st, way, w: spiral(x, y, r, 1.7, st, w, 2.5, way)
    return {"rails": [(clay, "round", 2, 20, 7), (sage, "round", 9, 13, 2)],
            "motif": [L(sage, "ridge", leaf(-2, 10, -52, 19, 10, -2) + leaf(2, 10, -128, 19, 10, 2), 4), L(root, "round", stroke(bezier((-2, 13), (-8, 20), (-15, 25)), 4, 1) + stroke(bezier((2, 13), (8, 20), (15, 25)), 4, 1), 2)],
            "corner": [L(sage, "round", fern(34, 34, 34, 130, 1, 13), 6), L(sage, "round", stroke(bezier((14, 122), (10, 84), (0, 50), (12, 26), n=40), 3, 13) + stroke(bezier((122, 14), (84, 10), (50, 0), (26, 12), n=40), 3, 13), 6),
                       L(sage, "round", fern(20, 82, 18, 280, -1, 7) + fern(82, 20, 18, 170, 1, 7), 3.5), L(sage, "ridge", leaf(56, 52, 40, 42, 20, 4) + leaf(8, 8, -135, 30, 20) + leaf(66, 8, -60, 24, 13) + leaf(8, 66, 150, 24, 13), 7),
                       L(root, "round", circle(34, 34, 8), 7)],
            "mid": [L(root, "round", stroke(bezier((0, 12), (-14, 22), (-30, 32)), 7, 1.5) + stroke(bezier((0, 12), (14, 22), (30, 32)), 7, 1.5) + stroke(bezier((0, 12), (-3, 26), (0, 38)), 8, 1.5), 3), L(sage, "ridge", leaf(0, 12, -28, 46, 25, 7) + leaf(0, 12, -152, 46, 25, -7), 8), L(root, "round", circle(0, 12, 8), 6)],
            "body": ["#5a6a48", "#1c2416"]}


def varrow_marches():
    hide = Mat("#1e1208", "#6a4626", "#ad804f", "#e8cda0", "fine", 0.55, 0.2, 12)
    thread = Mat("#5a4a34", "#cbb68c", "#fbf0d0", "#ffffff", "none", 0, 0.3)
    red = Mat("#2c0a08", "#8c2c20", "#d0644c", "#ffd4bc", "fine", 0.3, 0.3)
    return {"rails": [(hide, "round", 0, 22, 6)],
            "motif": [L(hide, "sink", rect(-26, 9, 26, 13, 2), 1.5), L(thread, "round", [q for o in (-24, -8, 8, 24) for q in line((o - 5, 11), (o + 5, 11), w=3.2)], 1.6)],
            "corner": [L(BRONZE, "bevel", poly((-7, -7), (88, -7), (104, 8), (88, 26), (56, 26), (26, 56), (26, 88), (8, 104), (-7, 88)), 5), L(BRONZE, "round", arc(-7, -7, 62, 12, 78, 5), 2.5), L(BRONZE, "round", circle(20, 20, 13), 9, shadow=0.8), L(BRONZE, "round", circle(80, 9, 5) + circle(9, 80, 5), 5, shadow=0.8),
                       L(BRONZE, "ridge", poly((34, 34), (76, 44), (60, 60), (44, 76)), 9)],
            "mid": [L(red, "bevel", poly((-50, 3), (-22, -6), (-22, 28), (-50, 19), (-40, 11)) + poly((50, 3), (22, -6), (22, 28), (50, 19), (40, 11)), 3), L(BRONZE, "round", circle(0, 11, 27), 7), L(hide, "round", circle(0, 11, 19), 5), L(BRONZE, "round", circle(0, 11, 9), 7, shadow=0.8), L(BRONZE, "round", [q for a in range(0, 360, 45) for q in circle(math.cos(math.radians(a + 22)) * 23, 11 + math.sin(math.radians(a + 22)) * 23, 2)], 2)],
            "body": ["#6a4e30", "#24180c"]}


def mirelight_fens():
    comb = Mat("#3a2206", "#a4701a", "#f0c050", "#fff4c0", "fine", 0.12, 0.7)
    honey = light("#e8a018", "#ffd868", "#fffbe0")
    wing = Mat("#2c3410", "#90a040", "#e8f0a0", "#ffffff", "fine", 0.15, 0.5)
    fur = Mat("#1c160a", "#5a4a24", "#a89058", "#f0e0b0", "grain", 0.5, 0.2)
    hexes = lambda pts, r: [q for x, y in pts for q in ngon(x, y, r, 6, 30)]
    grid = [(x * 21.8 + (y % 2) * 10.9 + 8, y * 18.9 + 6) for y in range(-1, 6) for x in range(-1, 6) if x * 21.8 + y * 18.9 < 84]
    lit = [p for i, p in enumerate(grid) if i % 4 == 1]
    row = [(o, 11) for o in (-21.3, 0, 21.3)]
    return {"rails": [(comb, "bevel", 0, 22, 3)],
            "motif": [L(comb, "bevel", hexes(row, 12.4), 2.6, cut=hexes(row, 7.5), shadow=0.3), L(honey, "glow", hexes([(0, 11)], 5.5), glow=7)],
            "corner": [L(comb, "bevel", hexes(grid, 12.7), 2.8, cut=hexes(grid, 8.2)), L(honey, "glow", hexes(lit, 7), glow=9), L(wing, "round", stroke(bezier((40, 96), (24, 112), (20, 128)), 5, 1.5), 2)],
            "mid": [L(wing, "ridge", leaf(3, 14, -26, 52, 34, 5) + leaf(-3, 14, -154, 52, 34, -5) + leaf(3, 16, 32, 36, 24, 4) + leaf(-3, 16, 148, 36, 24, -4), 9), L(comb, "round", circle(27, 5, 6) + circle(-27, 5, 6), 3, cut=circle(27, 5, 2.4) + circle(-27, 5, 2.4)), L(fur, "round", circle(0, 14, 6.5, 19), 6), L(honey, "glow", circle(0, 4, 2.5), glow=10)],
            "body": ["#6a6428", "#22200c"]}


def oakhallow():
    oak = Mat("#1a0e05", "#6a441e", "#b8834a", "#f0d4a0", "grain", 0.9, 0.25, 12)
    acorn = Mat("#2c1a06", "#99652a", "#e4b468", "#fff2cc", "fine", 0.08, 0.8)
    lf = Mat("#2a1c06", "#8a6420", "#dcb04c", "#fff0b8", "fine", 0.15, 0.4)
    nut = lambda x, y, a, s: [L(acorn, "round", _turn([np.array([(-9, 0), (-8, 9), (-4, 16), (0, 20), (4, 16), (8, 9), (9, 0)]) * s], x, y, a), 8 * s), L(oak, "round", _turn([np.array([(-12, 1), (-10, -7), (-4, -11), (-2, -17), (2, -17), (4, -11), (10, -7), (12, 1)]) * s], x, y, a), 6 * s)]
    oakleaf = lambda x, y, a, s: _turn([np.array([(0, 0), (6, -7), (13, -5), (16, -14), (25, -9), (29, -16), (38, -8), (47, 0), (38, 8), (29, 16), (25, 9), (16, 14), (13, 5), (6, 7)]) * s], x, y, a)
    return {"rails": [(oak, "bevel", 0, 22, 5), (oak, "sink", 10, 12, 1)],
            "motif": [L(BLACKIRON, "bevel", rect(-6, -2, 6, 24, 1), 3), L(BLACKIRON, "round", circle(0, 5, 2.8) + circle(0, 17, 2.8), 3)],
            "corner": [L(BLACKIRON, "bevel", poly((-5, -5), (110, -5), (118, 8), (110, 22), (24, 22), (22, 110), (8, 118), (-5, 110)), 4), L(BLACKIRON, "round", circle(100, 8, 4) + circle(8, 100, 4), 4), L(lf, "ridge", oakleaf(20, 20, 14, 1.65) + oakleaf(20, 20, 76, 1.65), 8), L(lf, "ridge", oakleaf(18, 18, 45, 1.5), 8), *nut(20, 20, -45, 1.35)],
            "mid": [L(lf, "ridge", oakleaf(-2, 12, -178, 1.15) + oakleaf(2, 12, -2, 1.15), 7), *nut(0, 14, 0, 1.25)],
            "body": ["#6a4826", "#22150a"]}


def greywall():
    stone = Mat("#1a1c20", "#5c6068", "#a2a7ae", "#e8ebee", "fine", 0.75, 0.15, 10)
    pale = Mat("#24262a", "#747981", "#bcc1c7", "#f4f6f8", "fine", 0.7, 0.15, 10)
    bell = Mat("#33230a", "#94702a", "#e0bc64", "#fff4c8", "fine", 0.1, 0.9)
    return {"rails": [(stone, "bevel", 0, 22, 3)],
            "motif": [L(stone, "bevel", rect(-31, -9, -9, 9, 1) + rect(9, -9, 31, 9, 1), 3), L(pale, "bevel", rect(-31, 10, -1, 21, 1) + rect(1, 10, 31, 21, 1) + rect(-8, 0, 8, 9, 1), 2.4, shadow=0.4)],
            "corner": [L(stone, "bevel", rect(-18, -18, 62, 62, 2), 4), L(pale, "bevel", rect(-18, -18, 2, 2) + rect(12, -18, 32, 2) + rect(42, -18, 62, 2) + rect(-18, 12, 2, 32) + rect(-18, 42, 2, 62) + rect(4, 4, 32, 18) + rect(34, 4, 60, 18) + rect(4, 20, 18, 38) + rect(20, 20, 42, 38) + rect(44, 20, 60, 38) + rect(4, 40, 32, 60) + rect(34, 40, 60, 60), 2.6, shadow=0.35),
                       L(pale, "bevel", rect(63, 22, 88, 34, 1) + rect(22, 63, 34, 88, 1) + rect(63, 34, 78, 46) + rect(34, 63, 46, 78), 2.6)],
            "mid": [L(stone, "bevel", rect(-32, -16, 32, 34, 2), 4), L(pale, "bevel", rect(-32, -18, -16, -4) + rect(-8, -18, 8, -4) + rect(16, -18, 32, -4), 2.6), L(BLACK, "sink", [np.array([(-15, 34)] + [(math.cos(a) * 15, 12 - math.sin(a) * 15) for a in np.linspace(math.pi, 0, 20)] + [(15, 34)])], 3), L(bell, "round", [np.array([(-10, 28), (-7, 22), (-6, 12), (0, 5), (6, 12), (7, 22), (10, 28)])] + circle(0, 30, 3), 6)],
            "body": ["#686d75", "#24272c"]}


def starfall():
    hull = Mat("#04100f", "#14403f", "#3f8f88", "#d4fff6", "none", 0, 1.0, 30)
    glow = light("#20e8d0", "#90fff0")
    return {"rails": [(hull, "round", 0, 22, 9), (glow, "glow", 10, 12.5, 1, 7)],
            "motif": [L(hull, "round", circle(0, 11, 13, 9), 7), L(glow, "glow", circle(0, 11, 4, 2.6), glow=7)],
            "corner": [L(hull, "round", stroke(bezier((8, 134), (0, 70), (0, 24), (62, 44), n=40), 6, 24) + stroke(bezier((134, 8), (70, 0), (24, 0), (44, 62), n=40), 6, 24), 11), L(hull, "round", blade(70, 6, -20, 44, 17, 8) + blade(6, 70, 110, 44, 17, -8) + blade(10, 10, -135, 38, 30), 9), L(hull, "round", circle(30, 30, 25), 12),
                       L(glow, "glow", circle(30, 30, 11), glow=16), L(glow, "glow", circle(66, 20, 3.4) + circle(20, 66, 3.4) + circle(86, 16, 2.4) + circle(16, 86, 2.4), glow=9)],
            "mid": [L(hull, "round", stroke(bezier((-58, 14), (-30, -12), (0, -12), n=24), 4, 15) + stroke(bezier((58, 14), (30, -12), (0, -12), n=24), 4, 15), 6), L(hull, "round", circle(0, 13, 21), 10), L(glow, "glow", arc(0, 13, 25, 20, 80, 2.6) + arc(0, 13, 25, 110, 160, 2.6) + circle(0, 13, 8, 5), glow=12)],
            "body": ["#1c5552", "#061a1a"]}


def moonward_isles():
    red = Mat("#2a0408", "#9c1e28", "#ec5c50", "#ffe0d0", "grain", 0.28, 0.7)
    ink = Mat("#050508", "#1d1b24", "#4c4857", "#c0b8c8", "fine", 0.15, 0.7)
    moon = Mat("#7a6c5c", "#e4d8bc", "#fffbea", "#ffffff", "fine", 0.2, 0.6)
    blossom = Mat("#7c2c48", "#e88aa8", "#ffdce8", "#ffffff", "none", 0, 0.4)
    petals = lambda x, y, r: [q for k in range(5) for q in leaf(x, y, k * 72 - 90, r, r * 0.72)]
    return {"rails": [(red, "round", 2, 20, 6), (ink, "bevel", 0, 4, 2)],
            "motif": [L(ink, "bevel", rect(-8, -2, 8, 24, 1), 3), L(GOLD, "round", rect(-8, 0, -6, 22) + rect(6, 0, 8, 22), 1)],
            "corner": [L(ink, "bevel", stroke(bezier((-22, -20), (20, -4), (126, 4), n=40), 24, 14), 5), L(red, "round", stroke(bezier((-14, -4), (24, 12), (122, 14), n=40), 16, 9), 6), L(ink, "bevel", rect(4, 14, 22, 126, 2), 4), L(red, "round", rect(26, 33, 92, 45, 2), 5), L(ink, "bevel", rect(62, 18, 74, 46, 1), 3), L(red, "round", poly((-16, 20), (30, 20), (30, 32), (-16, 32)), 5),
                       L(blossom, "ridge", petals(34, 58, 21) + petals(54, 74, 13), 5), L(GOLD, "round", circle(34, 58, 4.5) + circle(54, 74, 2.8), 4)],
            "mid": [L(ink, "bevel", stroke(bezier((-50, -8), (0, 4), (50, -8), n=30), 10), 4), L(moon, "round", crescent(0, 14, 23, 90, 0.68), 7), L(blossom, "ridge", petals(0, 14, 12), 4), L(GOLD, "round", circle(0, 14, 2.6), 2)],
            "body": ["#6a2530", "#1c0c12"]}


def hikari_academy():
    white = Mat("#8a7c94", "#e2d8e8", "#ffffff", "#ffffff", "none", 0, 0.6)
    pink = Mat("#a03468", "#f07cb0", "#ffc8e0", "#ffffff", "none", 0, 0.8)
    sakura = Mat("#b04878", "#ff9cc8", "#ffe4f0", "#ffffff", "none", 0, 0.5)
    petals = lambda x, y, r, rot=0: [q for k in range(5) for q in _turn([np.array([(0, 0), (r * 0.45, -r * 0.42), (r * 0.92, -r * 0.3), (r * 0.82, 0), (r * 0.92, r * 0.3), (r * 0.45, r * 0.42)])], x, y, k * 72 - 90 + rot)]
    return {"rails": [(white, "round", 0, 22, 5), (pink, "round", 7, 15, 4)],
            "motif": [L(white, "round", circle(0, 11, 9), 5), L(pink, "ridge", star(0, 11, 7.5, 5, 0.45), 3)],
            "corner": [L(pink, "bevel", stroke(bezier((10, 14), (60, 16), (122, 2), n=30), 24, 9) + stroke(bezier((14, 10), (16, 60), (2, 122), n=30), 24, 9), 4), L(white, "round", stroke(bezier((10, 14), (60, 16), (118, 2), n=30), 5, 2) + stroke(bezier((14, 10), (16, 60), (2, 118), n=30), 5, 2), 2),
                       L(sakura, "ridge", petals(62, 26, 18, 12) + petals(24, 64, 16, 40), 5), L(sakura, "ridge", petals(24, 24, 34), 7), L(GOLD, "round", circle(24, 24, 6.5) + circle(62, 26, 3.4) + circle(24, 64, 3), 5), L(sakura, "ridge", leaf(80, 48, 40, 15, 10, 2) + leaf(48, 88, 75, 13, 9, 2), 4)],
            "mid": [L(pink, "bevel", poly((-46, -4), (-10, 6), (-10, 18), (-46, 28), (-36, 12)) + poly((46, -4), (10, 6), (10, 18), (46, 28), (36, 12)), 4), L(white, "round", circle(0, 12, 21), 6), L(GOLD, "ridge", star(0, 12, 17, 5, 0.45), 6)],
            "body": ["#c06a96", "#4a2440"]}


def ashfall_frontier():
    hide = Mat("#140b05", "#4a2e18", "#8c623a", "#d8b68a", "fine", 0.6, 0.2, 12)
    round_ = [np.array([(-3.6, 21), (-3.6, 9), (-2.8, 4), (0, -1), (2.8, 4), (3.6, 9), (3.6, 21)])]
    shift = lambda o: [p + np.array([o, 0]) for p in round_]
    badge = lambda x, y, r, rot=-90: [L(BRASS, "ridge", star(x, y, r, 6, 0.56, rot), r * 0.45), L(BRASS, "round", [q for k in range(6) for q in circle(x + math.cos(math.radians(rot + k * 60)) * r, y + math.sin(math.radians(rot + k * 60)) * r, r * 0.13)], 3), L(BRASS, "round", circle(x, y, r * 0.42), 3), L(hide, "sink", star(x, y, r * 0.26, 5, 0.45), 1)]
    return {"rails": [(hide, "bevel", 0, 22, 4)],
            "motif": [L(BRASS, "round", [q for o in (-24, -8, 8, 24) for q in shift(o)], 3.4), L(COPPER, "round", [np.array([(o - 2.8, 5), (o, -1), (o + 2.8, 5)]) for o in (-24, -8, 8, 24)], 3, shadow=0), L(hide, "round", rect(-32, 10, 32, 16), 3)],
            "corner": [L(hide, "bevel", poly((-8, -8), (112, -8), (96, 24), (60, 30), (30, 60), (24, 96), (-8, 112)), 5), L(BRASS, "round", arc(-8, -8, 88, 14, 76, 4), 2), L(BRASS, "round", circle(90, 6, 5) + circle(6, 90, 5), 4), *badge(32, 32, 34, -75)],
            "mid": [L(hide, "bevel", poly((-54, 0), (-30, -9), (30, -9), (54, 0), (54, 22), (30, 32), (-30, 32), (-54, 22)), 5), L(BRASS, "round", circle(-40, 11, 5) + circle(40, 11, 5), 4), *badge(0, 11, 24)],
            "body": ["#5e4026", "#1e130a"]}


def gaslit_veil():
    iron = Mat("#07090a", "#23292b", "#5c686a", "#c4d4d0", "fine", 0.25, 0.6, 18)
    gas = light("#58d840", "#b8ff80", "#fbffe8")
    arch = lambda o: line((o - 10, 3), (o - 10, 12), w=2.6) + stroke(bezier((o - 10, 12), (o - 8, 20), (o, 25)), 2.6) + stroke(bezier((o + 10, 12), (o + 8, 20), (o, 25)), 2.6) + line((o + 10, 3), (o + 10, 12), w=2.6)
    return {"rails": [(gas, "glow", 7, 13, 1, 7), (iron, "round", 0, 6, 3), (iron, "round", 14, 18, 2)],
            "motif": [L(iron, "round", arch(-16) + arch(16), 1.6), L(iron, "ridge", star(0, 3, 7, 4, 0.4), 3)],
            "corner": [L(iron, "round", spiral(40, 40, 30, 1.6, 215, 9, 3) + spiral(84, 24, 17, 1.4, 180, 6, 2.5) + spiral(24, 84, 17, 1.4, 270, 6, 2.5, -1) + stroke(bezier((4, 128), (6, 60), (18, 24), n=30), 5, 11) + stroke(bezier((128, 4), (60, 6), (24, 18), n=30), 5, 11), 4.5),
                       L(iron, "ridge", blade(12, 12, -135, 38, 16) + blade(62, 62, 45, 34, 12), 6), L(iron, "bevel", rect(29, 36, 51, 60, 2), 3), L(gas, "glow", flame(40, 46, -90, 34, 15), glow=18)],
            "mid": [L(iron, "round", spiral(-28, 12, 18, 1.4, 0, 6, 2.5) + spiral(28, 12, 18, 1.4, 180, 6, 2.5, -1), 3), L(iron, "bevel", poly((-12, 18), (12, 18), (8, 38), (-8, 38)), 3), L(iron, "ridge", blade(0, 2, -90, 24, 10), 4), L(gas, "glow", flame(0, 22, -90, 28, 13), glow=15)],
            "body": ["#364540", "#0e1514"]}


def gilded_necropolis():
    lapis = Mat("#04103c", "#1c3f9c", "#5c8cf0", "#e0ecff", "fine", 0.15, 0.8)
    sun = Mat("#5c1804", "#d0561c", "#ffac58", "#fff4d8", "none", 0, 1.0)
    return {"rails": [(GOLD, "bevel", 0, 22, 4), (lapis, "bevel", 4, 18, 2.5)],
            "motif": [L(GOLD, "bevel", [q for o in (-27, -16, 5, 16) for q in rect(o, 3, o + 6, 19)], 2, shadow=0.4)],
            "corner": [L(GOLD, "bevel", poly((-8, -8), (106, -8), (106, 14), (84, 14), (84, 34), (62, 34), (62, 62), (34, 62), (34, 84), (14, 84), (14, 106), (-8, 106)), 4.5), L(lapis, "bevel", poly((0, 0), (76, 0), (76, 8), (54, 8), (54, 28), (28, 28), (28, 54), (8, 54), (8, 76), (0, 76)), 2.5), L(GOLD, "round", circle(32, 32, 22), 6), L(sun, "round", circle(32, 32, 15), 12)],
            "mid": [L(GOLD, "ridge", [q for k in range(5) for q in leaf(8, 8 + k * 2.5, -12 + k * 13, 56 - k * 7, 12, 3) + leaf(-8, 8 + k * 2.5, 192 - k * 13, 56 - k * 7, 12, -3)], 5), L(lapis, "ridge", leaf(10, 8, 0, 34, 9, 2) + leaf(-10, 8, 180, 34, 9, -2), 4), L(GOLD, "round", circle(0, 12, 17), 5), L(sun, "round", circle(0, 12, 11), 9)],
            "body": ["#8a6420", "#1a1c40"]}


def drake_clans():
    scale = Mat("#260503", "#8c1e10", "#e4582c", "#ffd8a0", "fine", 0.15, 0.7)
    dark = Mat("#120302", "#4c0f0a", "#a03420", "#ffc09c", "fine", 0.2, 0.6)
    eye = light("#ff9c10", "#ffd848", "#fff8c0")
    sc = lambda x, y, r: [np.array([(x - r, y - r * 0.5), (x - r * 0.8, y + r * 0.5), (x, y + r * 1.3), (x + r * 0.8, y + r * 0.5), (x + r, y - r * 0.5), (x, y - r)])]
    rows = [L(m, "ridge", [q for o in range(-32 + off, 33, 16) for q in sc(o, v, 9)], 5, shadow=0.7) for v, off, m in ((14, 0, dark), (8, 8, scale), (1, 0, scale))]
    horn = lambda x, y, a, n, w, b: L(BONE, "round", blade(x, y, a, n, w, b), w * 0.45)
    return {"rails": [(dark, "bevel", 0, 20, 5)], "motif": rows,
            "corner": [horn(20, 30, 72, 104, 26, -26), horn(30, 20, 18, 104, 26, 26), L(dark, "ridge", [q for a in range(-20, 111, 26) for q in sc(26 + math.cos(math.radians(a)) * 24, 26 + math.sin(math.radians(a)) * 24, 15)], 7), L(scale, "ridge", [q for x, y in ((10, 34), (34, 10), (28, 28), (6, 12), (14, 2)) for q in sc(x, y, 17)], 9), horn(16, 16, -135, 50, 22, 0), horn(52, 10, -52, 30, 14, 6), horn(10, 52, 142, 30, 14, -6)],
            "mid": [L(dark, "ridge", leaf(-54, 10, 0, 108, 54, 0), 9), L(scale, "round", leaf(-42, 12, 0, 84, 44, 0), 6), L(eye, "glow", leaf(-28, 12, 0, 56, 26, 0), glow=9), L(BLACK, "round", leaf(0, -1, 90, 26, 8, 0), 3), horn(-26, -4, -140, 24, 11, 4), horn(26, -4, -40, 24, 11, -4)],
            "body": ["#7a2616", "#220806"]}


def hollow_carnival():
    cream = Mat("#5c4a54", "#cfb8b4", "#fff0dc", "#ffffff", "fine", 0.12, 0.4)
    plum = Mat("#1c0626", "#6a2288", "#c070e8", "#ffe0ff", "fine", 0.12, 0.6)
    bulb = light("#ffb020", "#ffe490", "#fffdf0")
    slash = lambda o: [np.array([(o, 1), (o + 16, 1), (o + 6, 21), (o - 10, 21)])]
    pennant = lambda x, y, a, m: L(m, "bevel", _turn([np.array([(-10, 0), (10, 0), (0, 26)])], x, y, a), 3)
    return {"rails": [(cream, "round", 0, 22, 6)],
            "motif": [L(plum, "round", slash(-27) + slash(5), 6, shadow=0), L(OLDGOLD, "round", circle(0, 11, 6.5), 3), L(bulb, "glow", circle(0, 11, 4.2), glow=8)],
            "corner": [L(plum, "bevel", [np.array([(-8, -8), (112, -8)] + list(bezier((112, -8), (92, 22), (62, 30))) + list(bezier((62, 30), (50, 50), (30, 62))) + list(bezier((30, 62), (22, 92), (-8, 112))))], 5), L(cream, "bevel", [np.array([(-8, -8), (52, -8), (40, 40)]), np.array([(-8, -8), (-8, 52), (40, 40)])][:1] + [np.array([(-8, -8), (18, 78), (-8, 108)])], 3, shadow=0.2),
                       L(OLDGOLD, "round", stroke(np.concatenate([bezier((112, -8), (92, 22), (62, 30)), bezier((62, 30), (50, 50), (30, 62)), bezier((30, 62), (22, 92), (-8, 112))]), 5), 2.5), pennant(66, 34, -24, cream), pennant(34, 66, -66, plum), pennant(48, 52, -45, plum), L(OLDGOLD, "round", circle(16, 16, 15), 6), L(bulb, "glow", circle(16, 16, 9), glow=14)],
            "mid": [L(plum, "ridge", poly((-50, 11), (-32, -8), (-14, 11), (-32, 30)) + poly((50, 11), (32, -8), (14, 11), (32, 30)), 8), L(cream, "ridge", poly((-20, 11), (0, -16), (20, 11), (0, 38)), 11), L(OLDGOLD, "round", circle(0, 11, 10), 4), L(bulb, "glow", circle(0, 11, 6.5), glow=12)],
            "body": ["#5c2a70", "#1c0c26"]}


def hellbreak():
    tar = Mat("#070609", "#26222c", "#544c60", "#a89cb8", "facets", 0.8, 0.3, 12)
    fire = light("#9028ff", "#d088ff", "#fff0ff")
    horn = Mat("#0c0612", "#38204c", "#7c54a0", "#ecd4ff", "fine", 0.2, 0.7)
    fl = lambda x, y, a, n, w: flame(x, y, a, n, w)
    return {"rails": [(tar, "bevel", 0, 22, 4)],
            "motif": [L(fire, "glow", line((-32, 9), (-18, 14), (-8, 7), (6, 13), (18, 8), (32, 9), w=2), glow=8), L(fire, "glow", fl(-6, 3, -84, 16, 9) + fl(20, 3, -100, 12, 7), glow=6, alpha=0.9)],
            "corner": [L(fire, "glow", fl(30, 22, 34, 66, 26) + fl(22, 30, 58, 66, 26) + fl(66, 14, 8, 48, 16) + fl(14, 66, 84, 48, 16), glow=11, alpha=0.92), L(tar, "bevel", poly((-12, -12), (60, -14), (82, 6), (54, 26), (40, 40), (26, 54), (6, 82), (-14, 60)), 7), L(horn, "ridge", blade(24, 24, -112, 48, 20, 12) + blade(24, 24, -158, 48, 20, -12), 8), L(horn, "ridge", blade(44, 8, 20, 62, 17, 12) + blade(8, 44, 70, 62, 17, -12), 7), L(fire, "glow", line((60, 2), (40, 14), (24, 24), (14, 40), (2, 60), w=2.6) + star(25, 25, 11, 4, 0.4, 0), glow=13)],
            "mid": [L(fire, "glow", fl(-14, 8, 62, 34, 15) + fl(14, 8, 118, 34, 15) + fl(0, 8, 90, 28, 15), glow=7, alpha=0.9), L(horn, "ridge", blade(-8, 8, 192, 52, 19, 14) + blade(8, 8, -12, 52, 19, -14), 8), L(tar, "ridge", poly((-20, 0), (0, -14), (20, 0), (12, 20), (0, 28), (-12, 20)), 9), L(fire, "glow", leaf(-13, 7, 0, 26, 11), glow=11)],
            "body": ["#3e2c50", "#110b18"]}


def forgotten_one():
    brick = Mat("#260f08", "#7c3a26", "#c07450", "#f0c4a0", "fine", 0.55, 0.15, 10)
    wood = Mat("#241608", "#7a5530", "#c89c64", "#f8e4b8", "grain", 0.5, 0.3)
    warm = light("#ffa830", "#ffd880", "#fffae0")
    slate = Mat("#12141a", "#3c424e", "#7a8494", "#ccd6e4", "fine", 0.4, 0.3)
    window = lambda x, y, w, h: [L(warm, "glow", rect(x - w, y - h, x + w, y + h), glow=12), L(wood, "bevel", rect(x - w - 3, y - h - 3, x + w + 3, y + h + 3), 2, cut=rect(x - w, y - h, x - 1.2, y - 1.2) + rect(x + 1.2, y - h, x + w, y - 1.2) + rect(x - w, y + 1.2, x - 1.2, y + h) + rect(x + 1.2, y + 1.2, x + w, y + h), shadow=0.2)]
    return {"rails": [(Mat("#1a1512", "#5a4c42", "#8c7c6c", "#c8b8a8", "fine", 0.4, 0.1), "bevel", 0, 22, 3)],
            "motif": [L(brick, "bevel", rect(-31, 0, -2, 10, 1) + rect(1, 0, 30, 10, 1) + rect(-32, 12, -17, 22, 1) + rect(-14, 12, 14, 22, 1) + rect(17, 12, 32, 22, 1), 2.2, shadow=0.3)],
            "corner": [L(brick, "bevel", poly((0, 8), (78, 8), (78, 22), (56, 22), (56, 72), (0, 72)), 3), L(slate, "bevel", stroke([(-20, 34), (26, -14), (74, 34)], 15), 4), L(slate, "bevel", rect(40, -20, 54, 6), 3), L(wood, "bevel", rect(74, 9, 118, 20, 2) + rect(9, 74, 20, 118, 2), 3), *window(27, 42, 11, 13)],
            "mid": [L(wood, "bevel", rect(-24, -8, 24, 36, 2), 4), *window(0, 13, 14, 13), L(slate, "bevel", rect(-30, 31, 30, 38, 2), 3)],
            "body": ["#6e4430", "#221410"]}


def _void(metal, glow, extra):
    line_ = light(*glow)
    d = {"rails": [(metal, "bevel", 0, 22, 5), (line_, "glow", 14, 16, 1, 6)],
         "motif": [L(metal, "bevel", poly((-22, -3), (22, -3), (16, 11), (-16, 11)), 3), L(line_, "glow", rect(-5, 2, 5, 4.4, 1), glow=6)],
         "corner": [L(metal, "bevel", poly((-10, -10), (92, -10), (112, 6), (96, 24), (58, 26), (26, 58), (24, 96), (6, 112), (-10, 92)), 6), L(metal, "bevel", poly((34, 34), (70, 34), (88, 52), (52, 88), (34, 70)), 6), L(line_, "glow", line((92, 6), (50, 14), (14, 50), (6, 92), w=2.6) + ngon(54, 54, 7, 4, 45), glow=11)],
         "mid": [L(metal, "bevel", poly((-52, 2), (-36, -12), (36, -12), (52, 2), (34, 26), (14, 38), (-14, 38), (-34, 26)), 6), L(line_, "glow", poly((-12, 4), (12, 4), (0, 28)) + rect(-40, 2, -22, 5) + rect(22, 2, 40, 5), glow=11)]}
    d.update(extra)
    return d


def void_war():
    metal = Mat("#05070f", "#1c2440", "#526296", "#dfe6ff", "brushed", 0.1, 0.7)
    return _void(metal, ("#3c64ff", "#a0b8ff"), {"body": ["#364070", "#0e1226"]})


def void_covenant():
    metal = Mat("#0e1013", "#43484f", "#8b929b", "#f0f2f4", "brushed", 0.22, 0.5)
    amber = Mat("#3a1c02", "#d8861a", "#ffc850", "#fff4c8", "fine", 0.25, 0.4)
    haz = [np.array([(o, 1), (o + 9, 1), (o - 1, 11), (o - 10, 11)]) for o in (-24, -5, 14)]
    corner = [L(metal, "bevel", poly((-10, -10), (110, -10), (110, 18), (64, 26), (26, 64), (18, 110), (-10, 110)), 7), L(amber, "bevel", poly((-4, 56), (56, -4), (74, -4), (-4, 74)) + poly((-4, 28), (28, -4), (44, -4), (-4, 44)), 2, shadow=0.2), L(metal, "round", circle(94, 5, 6) + circle(5, 94, 6) + circle(40, 40, 8), 5, shadow=0.8)]
    mid = [L(metal, "bevel", poly((-50, -10), (50, -10), (50, 16), (32, 34), (-32, 34), (-50, 16)), 6), L(amber, "bevel", [np.array([(o, -4), (o + 10, -4), (o - 2, 10), (o - 12, 10)]) for o in (-28, -6, 16, 38)], 2, shadow=0.2), L(metal, "round", circle(-36, 20, 4.5) + circle(36, 20, 4.5) + circle(0, 22, 7), 5, shadow=0.8)]
    return {"rails": [(metal, "bevel", 0, 22, 4), (DARKSTEEL, "sink", 12, 14, 1)], "motif": [L(amber, "bevel", haz, 1.6, shadow=0.2), L(metal, "round", circle(0, 17.5, 3.4), 3, shadow=0.8)], "corner": corner, "mid": mid, "body": ["#565c64", "#1c1f24"]}


def void_ascendant():
    white = Mat("#4c5c84", "#b8c8e8", "#ffffff", "#ffffff", "none", 0, 0.9)
    crystal = gem("#1c5c98", "#80d0ff", "#f0fdff")
    glow = light("#50c0ff", "#c8f0ff")
    return {"rails": [(white, "ridge", 0, 10, 5), (glow, "glow", 11.5, 13.5, 1, 7), (white, "ridge", 15, 22, 4)],
            "motif": [L(crystal, "ridge", poly((-13, 11), (0, 1), (13, 11), (0, 21)), 8)],
            "corner": [L(crystal, "ridge", shard(24, 14, 6, 98, 22) + shard(14, 24, 84, 98, 22) + shard(28, 28, 28, 76, 20) + shard(28, 28, 62, 76, 20), 9), L(white, "ridge", blade(18, 18, -135, 56, 34) + blade(18, 6, -80, 28, 16, 8) + blade(6, 18, 170, 28, 16, -8), 11), L(white, "round", arc(20, 20, 40, -8, 98, 5), 2.5), L(crystal, "ridge", ngon(24, 24, 18, 8, 22), 13), L(glow, "glow", circle(24, 24, 5), glow=16)],
            "mid": [L(white, "ridge", blade(-6, 10, 186, 54, 15, 8) + blade(6, 10, -6, 54, 15, -8), 7), L(crystal, "ridge", poly((0, -20), (13, 10), (0, 40), (-13, 10)), 11), L(glow, "glow", circle(0, 10, 3.4), glow=13)],
            "body": ["#7c94c4", "#28385c"]}


def void_brood():
    flesh = Mat("#1c0410", "#6c1838", "#c0486c", "#ffc8d8", "fine", 0.4, 0.9, 26)
    chitin = Mat("#08030a", "#2c1630", "#6c4472", "#ecc4f0", "fine", 0.15, 0.9, 24)
    pus = light("#ff4c80", "#ffa8b8", "#fff0ec")
    u = np.linspace(-32, 32, 33)
    v1 = stroke(np.stack([u, 10 + 5 * np.sin(u / 64 * math.tau)], 1), 7)
    v2 = stroke(np.stack([u, 13 - 6 * np.sin(u / 64 * math.tau)], 1), 5)
    return {"rails": [(chitin, "round", 1, 21, 8)], "motif": [L(flesh, "round", v1, 3.5), L(flesh, "round", v2, 2.5), L(pus, "glow", circle(16, 11, 3) + circle(-16, 13, 2.2), glow=7), L(chitin, "ridge", blade(0, 3, -70, 15, 8, 4), 4)],
            "corner": [L(chitin, "ridge", blade(20, 30, 68, 108, 26, -28) + blade(30, 20, 22, 108, 26, 28) + blade(18, 18, -135, 54, 26) + blade(50, 8, -50, 30, 15, 8) + blade(8, 50, 140, 30, 15, -8), 9), L(flesh, "round", stroke(bezier((10, 126), (28, 70), (6, 40), (34, 34), n=40), 4, 17) + stroke(bezier((126, 10), (70, 28), (40, 6), (34, 34), n=40), 4, 17), 6), L(flesh, "round", circle(32, 32, 23), 12), L(pus, "glow", circle(32, 32, 10), glow=14), L(pus, "glow", circle(66, 20, 4) + circle(20, 66, 4), glow=8)],
            "mid": [L(chitin, "ridge", blade(-6, 6, 20, 54, 16, 12) + blade(6, 6, 160, 54, 16, -12) + blade(-6, 6, -25, 46, 14, -8) + blade(6, 6, -155, 46, 14, 8), 6), L(flesh, "round", circle(0, 12, 19, 15), 9), L(pus, "glow", leaf(-11, 12, 0, 22, 10), glow=11)],
            "body": ["#5a1c3c", "#180814"]}


def neon_verge():
    gloss = Mat("#04050a", "#141722", "#3a4058", "#c8d8ff", "none", 0, 0.9, 30)
    cyan = light("#18e0ff", "#a0f8ff")
    pink = light("#ff2c9c", "#ff9cd4")
    return {"rails": [(gloss, "bevel", 0, 22, 4), (cyan, "glow", 16, 18, 1, 7)],
            "motif": [L(cyan, "glow", line((-32, 7), (-14, 7), (-8, 12), (8, 12), (14, 7), (32, 7), w=1.6) + circle(0, 12, 2.6), glow=6), L(gloss, "bevel", rect(-4, -4, -1, 3) + rect(1, -4, 4, 3) + rect(-9, -4, -6, 3) + rect(6, -4, 9, 3), 1)],
            "corner": [L(gloss, "bevel", poly((14, -8), (118, -8), (102, 24), (68, 24), (24, 68), (24, 102), (-8, 118), (-8, 14)), 5), L(pink, "glow", line((18, 0), (0, 18), w=3.4) + line((104, 0), (30, 0), (0, 30), (0, 104), w=2.4), glow=12), L(cyan, "glow", line((92, 12), (62, 12), (12, 62), (12, 92), w=2) + circle(92, 12, 3.4) + circle(12, 92, 3.4) + line((40, 34), (58, 52), (58, 72), w=2) + circle(58, 74, 3.4) + line((52, 46), (74, 46), w=2) + circle(77, 46, 3.4), glow=8)],
            "mid": [L(gloss, "bevel", [q for o in (-20, -10, 0, 10, 20) for q in rect(o - 2.5, -14, o + 2.5, 38)] + [q for o in (-8, 2, 12, 22) for q in rect(-34, o + 1, 34, o + 5)], 1.6), L(gloss, "bevel", rect(-26, -9, 26, 33, 4), 5), L(pink, "glow", rect(-15, 1, 15, 23, 2), glow=11), L(gloss, "bevel", rect(-12, 4, 12, 20, 1), 3), L(cyan, "glow", line((-6, 12), (6, 12), w=2.4), glow=7)],
            "body": ["#1f2740", "#080a14"]}


def worldspine():
    rock = Mat("#17140f", "#5e5644", "#a89c7e", "#ece2c8", "facets", 1.1, 0.2, 10)
    moss = Mat("#101c08", "#3f5c22", "#86a84c", "#d8eca0", "fine", 1.1, 0.1, 8)
    rune = light("#ffcc60", "#ffe8a8")
    return {"rails": [(rock, "bevel", 0, 22, 6)],
            "motif": [L(rock, "bevel", poly((-30, -4), (-12, -8), (0, -3), (3, 16), (-14, 24), (-29, 18)), 5), L(moss, "round", circle(17, 2, 13, 5) + circle(10, 5, 6, 4), 4)],
            "corner": [L(rock, "ridge", poly((-18, -18), (40, -20), (72, -6), (122, 2), (84, 26), (60, 34), (76, 62), (40, 54), (30, 82), (2, 124), (-8, 72), (-20, 40)), 22), L(rock, "ridge", poly((-10, -14), (34, -10), (50, 24), (24, 50), (-14, 34)), 18), L(moss, "round", circle(22, -8, 24, 7) + circle(-8, 24, 7, 20) + circle(70, 4, 13, 5), 5), L(rune, "glow", arc(30, 30, 11, 200, 430, 2.4) + line((30, 12), (30, 40), w=2.4), glow=9)],
            "mid": [L(rock, "ridge", poly((-58, 8), (-36, -10), (-10, -17), (18, -14), (44, -8), (58, 8), (40, 28), (8, 39), (-24, 34)), 14), L(BLACK, "sink", stroke(bezier((-30, 6), (0, 30), (30, 6), n=24), 3, 3, 6), 2), L(rune, "glow", stroke(bezier((-26, 8), (0, 29), (26, 8), n=24), 1, 1, 3), glow=9), L(rock, "bevel", stroke(bezier((-34, 0), (0, -10), (34, 0), n=24), 4, 4, 10), 4), L(moss, "round", circle(-30, -9, 14, 5) + circle(34, -7, 11, 4), 4)],
            "body": ["#6a624c", "#221f16"]}


def reign_of_torment():
    crim = Mat("#160206", "#5c0e18", "#a82c38", "#ffb8b0", "fine", 0.25, 0.6)
    ink = Mat("#060406", "#221a20", "#564850", "#d0bcc4", "fine", 0.25, 0.6, 20)
    ember = light("#ff2030", "#ff8878", "#fff0e8")
    ring_ = lambda o, v, ru, rv: (circle(o, v, ru, rv), circle(o, v, ru - 4.4, rv - 4))
    a, ac = ring_(-16, 11, 14, 8.5)
    b, bc = ring_(16, 11, 14, 8.5)
    return {"rails": [(crim, "bevel", 0, 22, 4)],
            "motif": [L(ink, "round", a, 2.4, cut=ac, shadow=0.7), L(ink, "round", b, 2.4, cut=bc, shadow=0.7), L(ink, "round", rect(-9, 8.6, 9, 13.4, 2.4) + rect(-34, 8.6, -23, 13.4, 2.4) + rect(23, 8.6, 34, 13.4, 2.4), 2.4), L(ink, "ridge", blade(0, 1, -90, 20, 9), 4)],
            "corner": [L(ink, "ridge", blade(20, 14, 5, 108, 22) + blade(14, 20, 85, 108, 22) + blade(26, 26, 45, 88, 22), 9), L(crim, "bevel", poly((-8, -8), (72, -8), (58, 22), (40, 40), (22, 58), (-8, 72)), 6), L(ink, "ridge", blade(4, 4, -135, 30, 24) + blade(26, 0, -105, 24, 15) + blade(0, 26, -165, 24, 15) + blade(52, 0, -92, 20, 12) + blade(0, 52, 182, 20, 12), 7), L(ink, "round", circle(20, 20, 15), 7), L(ember, "glow", circle(20, 20, 6), glow=14)],
            "mid": [L(ink, "ridge", blade(0, 4, 90, 33, 18) + blade(-10, 6, 134, 38, 14, -6) + blade(10, 6, 46, 38, 14, 6) + blade(-12, 6, -162, 46, 14, 10) + blade(12, 6, -18, 46, 14, -10), 7), L(crim, "bevel", poly((-30, -6), (30, -6), (20, 12), (-20, 12)), 5), L(ink, "ridge", blade(-18, -3, -100, 16, 9) + blade(0, -3, -90, 21, 11) + blade(18, -3, -80, 16, 9), 5), L(ember, "glow", circle(0, 3, 3.6), glow=11)],
            "body": ["#4a141c", "#14060a"]}


def eternal_light():
    marble = Mat("#8c8478", "#dcd4c4", "#fffdf4", "#ffffff", "marble", 0.9, 0.5)
    ray = light("#ffd860", "#fff0b0")
    fan = lambda x, y, a0, a1, k, r0, r1, w: [q for i in range(k) for q in blade(x + math.cos(math.radians(a0 + (a1 - a0) * i / (k - 1))) * r0, y + math.sin(math.radians(a0 + (a1 - a0) * i / (k - 1))) * r0, a0 + (a1 - a0) * i / (k - 1), (r1 if i % 2 == 0 else r1 * 0.66), w)]
    return {"rails": [(marble, "bevel", 0, 22, 4), (PALEGOLD, "round", 0, 5, 2.5), (PALEGOLD, "round", 18, 22, 2)],
            "motif": [L(PALEGOLD, "round", circle(0, 11, 4.5), 4), L(PALEGOLD, "ridge", blade(5, 11, 0, 16, 5) + blade(-5, 11, 180, 16, 5), 2.5)],
            "corner": [L(PALEGOLD, "ridge", fan(22, 22, -14, 104, 9, 18, 78, 13), 6), L(PALEGOLD, "ridge", fan(22, 22, 160, 290, 5, 16, 30, 13), 6), L(marble, "round", circle(22, 22, 27), 6), L(PALEGOLD, "round", circle(22, 22, 27), 3, cut=circle(22, 22, 21)), L(PALEGOLD, "ridge", star(22, 22, 19, 8, 0.5), 7), L(ray, "glow", circle(22, 22, 5.5), glow=17)],
            "mid": [L(PALEGOLD, "ridge", fan(0, 8, 0, 180, 9, 13, 17, 8), 4), L(PALEGOLD, "ridge", blade(-14, 8, 180, 42, 11) + blade(14, 8, 0, 42, 11) + blade(0, -2, -90, 18, 10), 5), L(marble, "round", circle(0, 10, 16), 5), L(PALEGOLD, "round", circle(0, 10, 16), 2.4, cut=circle(0, 10, 11.6)), L(ray, "glow", circle(0, 10, 5), glow=14)],
            "body": ["#b0a284", "#4a4030"]}


def final_revelation():
    void = Mat("#07040e", "#241640", "#5c4090", "#e0ccff", "marble", 0.7, 0.7)
    iris = light("#a860ff", "#e0c0ff")
    eye = lambda x, y, a, n: [L(PALEGOLD, "round", leaf(x - math.cos(math.radians(a)) * n / 2, y - math.sin(math.radians(a)) * n / 2, a, n, n * 0.62), n * 0.13), L(BLACK, "sink", leaf(x - math.cos(math.radians(a)) * n * 0.36, y - math.sin(math.radians(a)) * n * 0.36, a, n * 0.72, n * 0.40), 2), L(iris, "glow", circle(x, y, n * 0.13), glow=max(5, n * 0.24)), L(PALEGOLD, "ridge", star(x, y, n * 0.10, 4, 0.3), 2, shadow=0)]
    return {"rails": [(void, "bevel", 0, 22, 3), (PALEGOLD, "round", 1, 4, 1.5), (PALEGOLD, "round", 18, 21, 1.5)],
            "motif": eye(0, 11, 0, 25) + [L(PALEGOLD, "round", circle(-26, 11, 2) + circle(26, 11, 2), 2)],
            "corner": [L(void, "bevel", [np.array([(-6, -6), (108, -6)] + [(-6 + math.cos(t) * 114, -6 + math.sin(t) * 114) for t in np.linspace(0, math.pi / 2, 30)][1:-1] + [(-6, 108)])], 4), L(PALEGOLD, "round", arc(-6, -6, 112, 1, 89, 4) + arc(-6, -6, 92, 3, 87, 2) + arc(-6, -6, 24, 0, 90, 2.4), 2), L(PALEGOLD, "ridge", [q for t in (8, 26, 64, 82) for q in blade(-6 + math.cos(math.radians(t)) * 60, -6 + math.sin(math.radians(t)) * 60, t, 28, 6)], 3), *eye(38, 38, -45, 66)],
            "mid": [L(PALEGOLD, "ridge", [q for t in range(20, 161, 20) for q in blade(math.cos(math.radians(t)) * 22, 9 + math.sin(math.radians(t)) * 12, t, 17, 5)] + [q for t in range(-160, -19, 28) for q in blade(math.cos(math.radians(t)) * 22, 9 + math.sin(math.radians(t)) * 10, t, 14, 5)], 3), *eye(0, 9, 0, 72)],
            "body": ["#3c2a64", "#100a1e"]}


# ---------- frames that belong to no region ----------
def wayfarer():
    pewter = Mat("#1c1f28", "#5e6678", "#adb6c8", "#ffffff", "brushed", 0.14, 0.7)
    strap = Mat("#120e12", "#3c3440", "#786c7c", "#ccc0d0", "fine", 0.4, 0.3, 14)
    return {"rails": [(strap, "bevel", 0, 22, 4), (pewter, "round", 0, 6, 3), (pewter, "round", 17, 22, 2.5)],
            "motif": [L(pewter, "ridge", poly((-10, 11), (0, 5), (10, 11), (0, 17)), 5)],
            "corner": [L(pewter, "bevel", poly((-6, -6), (96, -6), (84, 22), (48, 24), (24, 48), (22, 84), (-6, 96)), 5), L(strap, "sink", poly((3, 3), (74, 3), (68, 13), (40, 15), (15, 40), (13, 68), (3, 74)), 2), L(pewter, "ridge", star(26, 26, 32, 4, 0.24, -45), 8), L(pewter, "ridge", star(26, 26, 20, 4, 0.3, 0), 6)],
            "mid": [L(pewter, "round", circle(0, 11, 20), 4, cut=circle(0, 11, 13)), L(pewter, "ridge", star(0, 11, 28, 4, 0.24, 0), 8), L(pewter, "ridge", blade(24, 11, 0, 30, 9) + blade(-24, 11, 180, 30, 9), 4)],
            "body": ["#535b6e", "#1f2330"]}


def gilded():
    rich = Mat("#5c3204", "#d0901c", "#ffdc68", "#fffef0", "fine", 0.05, 1.0)
    lit = light("#ffd050", "#fff2b8")
    u = np.linspace(-32, 32, 33)
    wave = stroke(np.stack([u, 11 + 5 * np.sin(u / 64 * math.tau)], 1), 4)
    return {"rails": [(rich, "bevel", 0, 22, 4), (GOLD, "sink", 6, 16, 2), (rich, "round", 0, 6, 3), (rich, "round", 16, 22, 3)],
            "motif": [L(rich, "round", wave, 2), L(rich, "ridge", leaf(-16, 6, 40, 14, 8) + leaf(16, 16, 220, 14, 8), 3), L(rich, "round", circle(0, 11, 3.6), 3)],
            "corner": [L(rich, "round", stroke(bezier((6, 134), (0, 80), (10, 40), (56, 56), n=40), 5, 17) + stroke(bezier((134, 6), (80, 0), (40, 10), (56, 56), n=40), 5, 17), 7), L(rich, "round", spiral(38, 38, 31, 1.5, 210, 12, 4) + spiral(88, 20, 17, 1.4, 170, 8, 3) + spiral(20, 88, 17, 1.4, 280, 8, 3, -1), 5), L(rich, "ridge", leaf(58, 58, 45, 44, 22) + leaf(16, 16, -135, 50, 30) + leaf(30, 6, -70, 24, 14) + leaf(6, 30, 160, 24, 14), 8), L(rich, "round", circle(38, 38, 10), 8), L(lit, "glow", circle(38, 38, 4), glow=14)],
            "mid": [L(rich, "round", spiral(-28, 12, 19, 1.4, 10, 9, 3) + spiral(28, 12, 19, 1.4, 170, 9, 3, -1), 4.5), L(rich, "ridge", leaf(0, 16, -90, 34, 20) + leaf(0, 8, 90, 30, 18), 7), L(rich, "ridge", star(0, 11, 15, 8, 0.5), 5), L(lit, "glow", circle(0, 11, 3.6), glow=12)],
            "body": ["#b8861e", "#4a2c08"]}


# ---------- the rarity trims, laid over a region's frame ----------
# A unit's corners are mostly under its cost, crest, Power and Health, so a trim speaks through the inside edge of the
# band, the sides (mid) and the bottom mount, which grow with every step.
def _mount(metal, stone, r, wings, tall=1.0):
    """The gem's seat on the bottom edge; v runs up into the card."""
    out = []
    if wings:
        out.append(L(metal, "ridge", [q for a, n, w in wings for q in blade(0, 9, a, n, w, 5) + blade(0, 9, 180 - a, n, w, -5)], 6))
    return out + [L(metal, "round", poly((0, -r * 1.75 * tall + 9), (r * 1.75, 9), (0, r * 1.75 * tall + 9), (-r * 1.75, 9)), 5), L(stone, "ridge", poly((0, -r * 1.12 * tall + 9), (r * 1.15, 9), (0, r * 1.12 * tall + 9), (-r * 1.15, 9)), r)]


def common():
    stone = gem("#124030", "#4aa884", "#c8ffe4")
    return {"mount": [L(STEEL, "bevel", poly((-30, 2), (-18, -5), (18, -5), (30, 2), (18, 20), (-18, 20)), 4), *_mount(STEEL, stone, 10, [])], "mid_top": False}


def rare():
    stone = gem("#062a78", "#2c7cf4", "#b8dcff")
    enamel = Mat("#061c50", "#2460c8", "#78b4ff", "#ffffff", "none", 0, 0.9)
    return {"rails": [(SILVER, "round", 18, 27, 3), (enamel, "round", 20.5, 24.5, 2)], "mid_top": False,
            "corner": [L(SILVER, "bevel", poly((14, 14), (96, 14), (84, 27), (27, 27), (27, 84), (14, 96)), 3.5), L(enamel, "ridge", ngon(27, 27, 13, 4, 0), 7)],
            "mid": [L(SILVER, "ridge", blade(-8, 20, 180, 44, 11) + blade(8, 20, 0, 44, 11), 5), *set_gem(SILVER, stone, 0, 16, 13, 4, 0)],
            "mount": _mount(SILVER, stone, 17, [(4, 84, 14), (24, 54, 12)])}


def epic():
    stone = gem("#3a0878", "#a444f8", "#f0d0ff")
    dusk = Mat("#1c1030", "#5c4488", "#b49ce0", "#ffffff", "none", 0, 1.0, 30)
    shine = light("#b458ff", "#e8c4ff")
    return {"rails": [(dusk, "round", 0, 5, 2.5), (dusk, "round", 18, 27, 4.5), (shine, "glow", 21.8, 23.4, 1, 9)], "mid_top": False,
            "corner": [L(dusk, "ridge", blade(18, 18, 12, 112, 22, 10) + blade(18, 18, 78, 112, 22, -10) + blade(24, 24, -135, 56, 24), 8), *set_gem(dusk, stone, 28, 28, 15, 6)],
            "mid": [L(dusk, "ridge", blade(-6, 16, 186, 58, 16, -8) + blade(6, 16, -6, 58, 16, 8) + blade(-10, 14, -158, 34, 11, 4) + blade(10, 14, -22, 34, 11, -4), 7), L(dusk, "ridge", blade(0, 10, -90, 30, 18), 7), *set_gem(dusk, stone, 0, 17, 14, 6, 30), L(shine, "glow", circle(0, 17, 1.6), glow=11, alpha=0.7)],
            "mount": _mount(dusk, stone, 19, [(0, 104, 17), (18, 78, 15), (38, 50, 13)], 1.05) + [L(shine, "glow", circle(0, 9, 2), glow=16, alpha=0.7)]}


def legendary():
    fire = Mat("#561c02", "#d07a12", "#ffd45c", "#fffdea", "none", 0, 1.0, 26)
    stone = gem("#7a1c00", "#ff8a14", "#fff0a8")
    blaze = light("#ff9a1c", "#ffe08c", "#fffdf0")
    plume = lambda s, u, v, k: [q for i in range(k) for q in leaf(s * (u + i * 3), v - i * 1.5, (-24 - i * 13) if s > 0 else (204 + i * 13), 62 - i * 11, 15 - i, 5 * s)]
    return {"rails": [(blaze, "glow", -3, 0, 1, 10), (fire, "round", -1, 4, 2.5), (fire, "round", 19, 29, 5), (blaze, "glow", 23.2, 25, 1, 7)], "mid_top": False,
            "motif": [L(fire, "round", circle(0, 23.5, 5), 4), L(fire, "ridge", blade(0, 28, 90, 9, 7), 3)],
            "corner": [L(fire, "ridge", [q for a in (-6, 10, 28) for q in blade(20, 20, a, 122 - abs(a - 10) * 1.6, 22, 10) + blade(20, 20, 90 - a, 122 - abs(a - 10) * 1.6, 22, -10)], 8), L(fire, "ridge", blade(24, 24, -135, 62, 32) + blade(30, 10, -84, 36, 17, 8) + blade(10, 30, 174, 36, 17, -8), 10), L(fire, "round", circle(28, 28, 22), 7), L(stone, "ridge", ngon(28, 28, 15, 8, 22), 11), L(blaze, "glow", circle(28, 28, 3), glow=16)],
            "mid": [L(fire, "ridge", plume(1, 4, 16, 4) + plume(-1, 4, 16, 4), 5), L(fire, "ridge", blade(-8, 24, 172, 56, 15, 6) + blade(8, 24, 8, 56, 15, -6), 7), L(fire, "ridge", blade(0, 26, 90, 14, 20) + blade(0, 4, -90, 26, 20), 8), L(fire, "round", circle(0, 15, 17), 6), L(stone, "ridge", ngon(0, 15, 12, 8, 22), 9), L(blaze, "glow", circle(0, 15, 2.4), glow=15)],
            "mount": [L(fire, "ridge", [q for i, (a, n) in enumerate(((-7, 124), (6, 116), (19, 98), (33, 76), (50, 54))) for q in leaf(0, 10, a, n, 19, 5) + leaf(0, 10, 180 - a, n, 19, -5)], 7), *_mount(fire, stone, 23, [], 1.05), L(blaze, "glow", star(0, 9, 13, 4, 0.2), glow=20)]}


def champion():
    crown = Mat("#5a3a0c", "#d8a638", "#fff0a0", "#ffffff", "none", 0, 1.0, 30)
    enamel = Mat("#3c0410", "#b01c34", "#ff7c80", "#ffffff", "none", 0, 1.0, 24)
    lit = light("#ffe07c", "#fff8d0")
    stone = gem("#90703c", "#fff0b8", "#ffffff")
    return {"rails": [(crown, "round", -3, 3, 3), (crown, "round", 19, 27, 4), (lit, "glow", 28.5, 29.6, 1, 6)], "mid_top": False,
            "motif": [L(crown, "round", circle(-32, 22.5, 3.6) + circle(32, 22.5, 3.6), 3)],
            "corner": [L(crown, "bevel", poly((-14, -14), (74, -14), (96, 4), (70, 24), (46, 28), (28, 46), (24, 70), (4, 96), (-14, 74)), 6), L(enamel, "bevel", poly((-4, -4), (62, -4), (74, 5), (58, 14), (36, 18), (18, 36), (14, 58), (5, 74), (-4, 62)), 3), L(crown, "ridge", star(24, 24, 30, 4, 0.34, 0), 9), L(crown, "ridge", blade(34, 34, 45, 58, 18), 8)],
            "mid": [L(crown, "bevel", poly((-44, -8), (-22, 0), (0, -20), (22, 0), (44, -8), (34, 26), (-34, 26)), 5), L(enamel, "bevel", rect(-26, 12, 26, 20, 2), 3), L(crown, "ridge", blade(-30, 20, 184, 32, 11) + blade(30, 20, -4, 32, 11), 5), L(crown, "ridge", star(0, 15, 21, 4, 0.4), 8), L(lit, "glow", circle(0, 15, 3), glow=13)],
            "crest": [L(crown, "bevel", poly((-132, 26), (-118, -18), (-98, 2), (-74, -14), (-50, 6), (0, -22), (50, 6), (74, -14), (98, 2), (118, -18), (132, 26)), 5), L(enamel, "bevel", rect(-126, 13, 126, 21), 3), L(crown, "round", circle(-118, -17, 5) + circle(118, -17, 5) + circle(-74, -14, 4) + circle(74, -14, 4), 4)],
            "mount": [L(crown, "ridge", [q for i in range(5) for q in leaf(16 + i * 19, 8 - i * 1.0, 44 - i * 4, 31 - i * 2, 13) + leaf(-16 - i * 19, 8 - i * 1.0, 136 + i * 4, 31 - i * 2, 13) + leaf(14 + i * 19, 6, -26, 25 - i * 2, 11) + leaf(-14 - i * 19, 6, 206, 25 - i * 2, 11)], 5), L(crown, "round", stroke([(-116, 3), (-60, 7), (0, 8), (60, 7), (116, 3)], 5), 2.5), L(crown, "round", circle(0, 11, 26), 7), L(enamel, "round", circle(0, 11, 19), 6), L(stone, "ridge", star(0, 11, 22, 4, 0.42), 9), L(lit, "glow", circle(0, 11, 2.6), glow=15)]}


# ---------- drawing ----------
def _round_rect(v, r=31.0):
    r = max(3.0, r - v)
    return rect(v, v, W - v, H - v, r)


def _rails(design, ring=False):
    out = []
    for mat, prof, v0, v1, *rest in design.get("rails", []):
        size = rest[0] if rest else (v1 - v0) / 2
        if ring:
            out.append(L(mat, prof, circle(0, 0, RING_R - v0, n=160), size, cut=circle(0, 0, RING_R - v1, n=160)))
        else:
            out.append(L(mat, prof, _round_rect(v0), size, cut=_round_rect(v1)))
        if prof == "glow":
            out[-1]["glow"] = rest[1] if len(rest) > 1 else 8
    return out


def _flip(k=0.7):
    """The bottom corners: the same ornament upside down and smaller, so it stays clear of the rules text (on units it
    lies under Power and Health, on spells beside the text panel)."""
    return np.array([[k, 0, 0], [0, -k, H]], dtype=np.float64)


def card(design, centre=True):
    f = Forge(-MARGIN, -MARGIN, W // 2 + 8, H + MARGIN)
    for layer in _rails(design):
        f.paint(layer)
    us = [32 + 64 * k for k in range(0, 13)]
    places = [on_left(y) for y in [176 + 32 + 64 * k for k in range(-2, 8)]] + [on_top(x) for x in us[1:5]] + [on_bottom(x, H) for x in us[1:5]]
    for layer in design.get("motif", []):
        f.paint(layer, places)
    if centre:
        spots = [on_left(368)]
        if design.get("mid_top", True):
            spots += [on_top(256), on_bottom(256, H)]
        for layer in design.get("mid", []):
            f.paint(layer, spots)
        for layer in design.get("crest", []):
            f.paint(layer, [on_top(256)])
        for layer in design.get("mount", []):
            f.paint(layer, [on_bottom(256, H)])
    for layer in design.get("corner", []):
        f.paint(layer, [np.eye(3)[:2], _flip()])
    return f


def ring(design):
    f = Forge(-RING_R - 23, -RING_R - 23, 8, RING_R + 23)
    for layer in _rails(design, True):
        f.paint(layer)
    n = 20
    for layer in design.get("motif", []):
        f.paint(layer, [on_ring(90 + (i + 0.5) * 360 / n, RING_R) for i in range(n)])
    for layer in design.get("ring", design.get("mid", [])):
        f.paint(layer, [on_ring(a, RING_R) for a in (135, 225)])
    return f


def _crop(img, f, box, scale=1.0):
    x0, y0, x1, y1 = box
    return img.crop([int(round((x0 - f.x0) * scale)), int(round((y0 - f.y0) * scale)), int(round((x1 - f.x0) * scale)), int(round((y1 - f.y0) * scale))])


def _spread(atlas, piece, x, y):
    """Puts a piece in the atlas with its edge pixels repeated into the gap round it, so shrunk copies keep clean joins."""
    a = np.asarray(piece)
    a = np.pad(a, ((3, 3), (3, 3), (0, 0)), mode="edge")
    atlas.paste(Image.fromarray(a, "RGBA"), (x - 3, y - 3))


def make(name):
    design = (RARITY[name[7:]] if name.startswith("rarity_") else FRAMES[name])()
    notes = []
    atlas = Image.new("RGBA", tuple(ATLAS), (0, 0, 0, 0))
    full = card(design)
    whole = full.image()
    plain = card(design, False).image()
    r = ring(design)
    round_ = r.image(RING_SCALE)
    for piece, box in CELLS.items():
        if piece == "ring":
            img = _crop(round_, r, box, RING_SCALE)
        else:
            img = _crop(plain if piece in ("ts", "bs", "ss") else whole, full, box)
        _spread(atlas, img, *SPOTS[piece])
    # what the pieces do not take along: a design that reaches too far in
    a = np.asarray(whole)[..., 3].copy()
    for piece in ("tl", "bl", "tm", "bm", "ss", "sm"):
        x0, y0, x1, y1 = CELLS[piece]
        a[y0 + MARGIN:y1 + MARGIN, x0 + MARGIN:x1 + MARGIN] = 0
    a[432 + MARGIN:560 + MARGIN, 0:40 + MARGIN] = 0
    a[:, W // 2 + MARGIN:] = 0
    lost = np.argwhere(a > 60)
    if len(lost):
        lo, hi = lost.min(0) - MARGIN, lost.max(0) - MARGIN
        notes.append("CUT OFF between x %d-%d, y %d-%d (%d px)" % (lo[1], hi[1], lo[0], hi[0], len(lost)))
    atlas.save(OUT / (name + ".png"), optimize=True)
    return name, design.get("body"), notes, whole.crop((0, 0, W // 2 + MARGIN, H + 2 * MARGIN))


def sheet(halves, path):
    """All the whole frames beside each other, without cards."""
    cols = min(8, len(halves))
    rows = -(-len(halves) // cols)
    out = Image.new("RGB", (cols * 290, rows * 410), (26, 32, 50))
    for i, half in enumerate(halves):
        full = Image.new("RGBA", (W + 2 * MARGIN, H + 2 * MARGIN))
        full.paste(half, (0, 0))
        full.paste(half.transpose(Image.FLIP_LEFT_RIGHT), (W // 2 + MARGIN, 0))
        full = full.resize((280, 392), Image.LANCZOS)
        out.paste(full, (i % cols * 290 + 5, i // cols * 410 + 9), full)
    out.save(path)


FRAMES = {f.__name__: f for f in (
    crimson_reach, iron_dominion, frostmere, gearhaven, cinderholt, hollowfen, saltspire, starweald, thornwild,
    gallowmere, veilspire, cinderforge, thornhollow, varrow_marches, mirelight_fens, oakhallow, greywall,
    starfall, moonward_isles, hikari_academy, ashfall_frontier, gaslit_veil, gilded_necropolis, drake_clans, hollow_carnival,
    hellbreak, forgotten_one, void_war, void_covenant, void_ascendant, void_brood, neon_verge, worldspine,
    reign_of_torment, eternal_light, final_revelation, wayfarer, gilded)}
RARITY = {f.__name__: f for f in (common, rare, epic, legendary, champion)}
