"""The relief engine behind the card frames (tools/art/card_frames.py): shapes in, lit metal, stone, ice and wood out.

Everything is worked out in code: a shape is a set of polygons; its height comes from the distance to its edge (a
bevel, a round bar or a sharp ridge), a small tiling noise roughens it, and one light from above and outside shades it
with the material's four colours. No pictures go in, no AI art, no cost.

Units are "design pixels": a card is 512 wide. Only the left half is drawn; the game mirrors it.
"""
import math

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage
from scipy.spatial import cKDTree

SS = 2          # everything is drawn this many times bigger and shrunk at the end
PERIOD = 128    # the noise and every repeated motif come back after this many design pixels
LIGHT = np.array([-0.40, -0.62, 0.68])
LIGHT = LIGHT / np.linalg.norm(LIGHT)
HALF = LIGHT + np.array([0, 0, 1.0])
HALF = HALF / np.linalg.norm(HALF)


def rgb(h):
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)], dtype=np.float32)


class Mat:
    """A material: its colour in shadow, in half light, in light and in the highlight; how rough it is (`noise`: fine,
    brushed, facets, grain, marble or none, with a strength), how hard it shines."""

    def __init__(self, dark, mid, light, spec, noise="fine", rough=0.25, shine=0.8, hard=28.0, scale=1.0):
        self.ramp = [rgb(dark), rgb(mid), rgb(light), rgb(spec)]
        self.noise, self.rough, self.shine, self.hard, self.scale = noise, rough, shine, hard, scale


# ---------- noise that tiles every PERIOD ----------
_noise = {}


def _tile_noise(kind, scale):
    key = (kind, scale)
    if key in _noise:
        return _noise[key]
    n = PERIOD * SS
    rnd = np.random.default_rng(abs(hash_str(kind)) % 10000 + int(scale * 10))
    if kind == "fine":
        a = ndimage.gaussian_filter(rnd.standard_normal((n, n)), 1.6 * scale, mode="wrap")
        b = ndimage.gaussian_filter(rnd.standard_normal((n, n)), 7 * scale, mode="wrap")
        out = a / a.std() * 0.5 + b / b.std() * 1.4
    elif kind == "brushed":
        a = ndimage.gaussian_filter(rnd.standard_normal((n, n)), (0.8, 9), mode="wrap")
        out = a / a.std() * 0.7
    elif kind == "grain":
        a = ndimage.gaussian_filter(rnd.standard_normal((n, n)), (22 * scale, 1.5), mode="wrap")
        b = ndimage.gaussian_filter(rnd.standard_normal((n, n)), (30 * scale, 5), mode="wrap")
        out = a / a.std() * 1.0 + b / b.std() * 2.2
    elif kind == "marble":
        a = ndimage.gaussian_filter(rnd.standard_normal((n, n)), 14, mode="wrap")
        out = -np.abs(a / a.std()) * 1.2
    elif kind == "facets":
        # broken planes: every cell of a random mosaic is tilted its own way
        cells = int(46 / (scale * scale))
        pts = rnd.random((cells, 2)) * n
        tree = cKDTree(pts, boxsize=n)
        yy, xx = np.mgrid[0:n, 0:n]
        q = np.stack([yy.ravel() % n, xx.ravel() % n], 1)
        dist, idx = tree.query(q, k=2)
        delta = q - pts[idx[:, 0]]
        delta = (delta + n / 2) % n - n / 2
        tilt = rnd.uniform(-1, 1, (cells, 2)) * 0.62
        h = (delta * tilt[idx[:, 0]]).sum(1) + rnd.uniform(-2, 2, cells)[idx[:, 0]]
        edge = np.clip((dist[:, 1] - dist[:, 0]) / 2.4, 0, 1)
        out = (h - (1 - edge) * 1.6).reshape(n, n)
        out = ndimage.gaussian_filter(out, 0.7, mode="wrap")
    else:
        out = np.zeros((n, n))
    _noise[key] = out.astype(np.float32)
    return _noise[key]


def hash_str(s):
    h = 7
    for c in s:
        h = (h * 31 + ord(c)) % 1000003
    return h


# ---------- shapes: lists of polygons (N x 2 arrays) ----------
def poly(*pts):
    return [np.array(pts, dtype=np.float64)]


def circle(x, y, r, ry=None, n=40):
    a = np.linspace(0, math.tau, n, endpoint=False)
    return [np.stack([x + np.cos(a) * r, y + np.sin(a) * (r if ry is None else ry)], 1)]


def rect(x0, y0, x1, y1, r=0.0):
    if r <= 0:
        return poly((x0, y0), (x1, y0), (x1, y1), (x0, y1))
    out = []
    for cx, cy, a0 in ((x1 - r, y0 + r, -90), (x1 - r, y1 - r, 0), (x0 + r, y1 - r, 90), (x0 + r, y0 + r, 180)):
        for i in range(9):
            a = math.radians(a0 + i * 90 / 8)
            out.append((cx + math.cos(a) * r, cy + math.sin(a) * r))
    return [np.array(out)]


def star(x, y, r, points=4, inner=0.36, rot=-90.0):
    out = []
    for i in range(points * 2):
        a = math.radians(rot + 180.0 * i / points)
        q = r if i % 2 == 0 else r * inner
        out.append((x + math.cos(a) * q, y + math.sin(a) * q))
    return [np.array(out)]


def ngon(x, y, r, n=6, rot=0.0):
    return [np.array([(x + math.cos(math.radians(rot + 360 * i / n)) * r, y + math.sin(math.radians(rot + 360 * i / n)) * r) for i in range(n)])]


def bezier(p0, p1, p2, p3=None, n=18):
    t = np.linspace(0, 1, n)[:, None]
    p0, p1, p2 = map(np.array, (p0, p1, p2))
    if p3 is None:
        return (1 - t) ** 2 * p0 + 2 * t * (1 - t) * p1 + t * t * p2
    p3 = np.array(p3)
    return (1 - t) ** 3 * p0 + 3 * t * (1 - t) ** 2 * p1 + 3 * t * t * (1 - t) * p2 + t ** 3 * p3


def stroke(pts, w0, w1=None, mid=None):
    """A line with a width that runs from w0 to w1 (by way of `mid` in the middle)."""
    pts = np.array(pts, dtype=np.float64)
    w1 = w0 if w1 is None else w1
    d = np.gradient(pts, axis=0)
    n = np.stack([-d[:, 1], d[:, 0]], 1) / np.maximum(1e-6, np.hypot(d[:, 0], d[:, 1]))[:, None]
    t = np.linspace(0, 1, len(pts))
    w = (w0 + (w1 - w0) * t) / 2 if mid is None else np.interp(t, [0, 0.5, 1], [w0 / 2, mid / 2, w1 / 2])
    return [np.concatenate([pts + n * w[:, None], (pts - n * w[:, None])[::-1]])]


def line(*pts, w=3.0, w1=None):
    dense = []
    for a, b in zip(pts[:-1], pts[1:]):
        k = max(2, int(math.dist(a, b) / 3))
        dense += [(a[0] + (b[0] - a[0]) * i / k, a[1] + (b[1] - a[1]) * i / k) for i in range(k)]
    dense.append(pts[-1])
    out = stroke(dense, w, w1)
    for p in pts[1:-1]:
        out += circle(p[0], p[1], w / 2, n=12)
    return out


def blade(x, y, ang, length, width, bend=0.0):
    """A pointed, slightly curved blade from its root at x, y; `ang` in degrees (0 = +x, 90 = +y)."""
    a = math.radians(ang)
    d = np.array([math.cos(a), math.sin(a)])
    n = np.array([-d[1], d[0]])
    p = np.array([x, y], dtype=np.float64)
    pts = bezier(p, p + d * length * 0.55 + n * bend * 0.5, p + d * length + n * bend)
    return stroke(pts, width, 0.4)


def leaf(x, y, ang, length, width, bend=0.0):
    a = math.radians(ang)
    d = np.array([math.cos(a), math.sin(a)])
    n = np.array([-d[1], d[0]])
    p = np.array([x, y], dtype=np.float64)
    pts = bezier(p, p + d * length * 0.5 + n * bend, p + d * length + n * bend * 0.6, n=24)
    t = np.linspace(0, 1, 24)
    w = np.sin(np.pi * t ** 0.75) ** 0.85 * width / 2 + 0.3
    g = np.gradient(pts, axis=0)
    m = np.stack([-g[:, 1], g[:, 0]], 1) / np.hypot(g[:, 0], g[:, 1])[:, None]
    return [np.concatenate([pts + m * w[:, None], (pts - m * w[:, None])[::-1]])]


def shard(x, y, ang, length, width):
    a = math.radians(ang)
    d = np.array([math.cos(a), math.sin(a)])
    n = np.array([-d[1], d[0]])
    p = np.array([x, y], dtype=np.float64)
    return [np.array([p - n * width * 0.5, p + d * length * 0.68 - n * width * 0.42, p + d * length,
                      p + d * length * 0.8 + n * width * 0.34, p + n * width * 0.5])]


def spiral(x, y, r, turns=1.4, start=0.0, w=6.0, w1=2.0, way=1):
    """A scroll that winds in to its centre at x, y from radius r."""
    n = int(40 * turns)
    t = np.linspace(0, 1, n)
    a = math.radians(start) + way * t * turns * math.tau
    q = r * (1 - t) ** 0.8 + 1.0
    return stroke(np.stack([x + np.cos(a) * q, y + np.sin(a) * q], 1), w, w1)


def arc(x, y, r, a0, a1, w=4.0, w1=None):
    a = np.radians(np.linspace(a0, a1, 30))
    return stroke(np.stack([x + np.cos(a) * r, y + np.sin(a) * r], 1), w, w1)


def crescent(x, y, r, rot=0.0, thick=0.62):
    a = np.radians(np.linspace(40, 320, 40))
    o = np.stack([np.cos(a) * r, np.sin(a) * r], 1)
    end = o[0], o[-1]
    b = bezier(end[1], (-r * (thick * 2 - 0.9), 0), end[0], n=24)[1:-1]
    m = np.concatenate([o, b])
    c, s = math.cos(math.radians(rot)), math.sin(math.radians(rot))
    return [np.stack([x + m[:, 0] * c - m[:, 1] * s, y + m[:, 0] * s + m[:, 1] * c], 1)]


def cog(x, y, r, teeth=10, depth=0.2, rot=0.0):
    out = []
    for i in range(teeth):
        for off, q in ((-0.30, 1 - depth), (-0.20, 1.0), (0.20, 1.0), (0.30, 1 - depth)):
            a = math.radians(rot) + math.tau * (i + off) / teeth
            out.append((x + math.cos(a) * r * q, y + math.sin(a) * r * q))
    return [np.array(out)]


def flame(x, y, ang, length, width):
    a = math.radians(ang)
    base = [(-0.0, -0.5), (0.25, -0.62), (0.55, -0.32), (0.72, -0.4), (1.0, 0.02), (0.72, 0.1), (0.62, 0.36), (0.42, 0.28), (0.2, 0.6), (0.0, 0.5)]
    pts = np.array([(px * length, py * width) for px, py in base])
    # smooth the outline
    t = np.linspace(0, len(pts) - 1, 60)
    pts = np.stack([ndimage.gaussian_filter1d(np.interp(t, range(len(pts)), pts[:, i]), 1.6, mode="nearest") for i in (0, 1)], 1)
    c, s = math.cos(a), math.sin(a)
    return [np.stack([x + pts[:, 0] * c - pts[:, 1] * s, y + pts[:, 0] * s + pts[:, 1] * c], 1)]


# A layer: what one stroke of the brush lays down.
#   prof  "bevel" (chamfered edge, flat top; `size` = chamfer), "round" (half a bar; `size` = radius), "ridge" (rises to
#         its middle line: blades, leaves, gems), "sink" (cut into what lies under it), "glow" (light, no relief)
def L(mat, prof, shapes, size=4.0, cut=None, tall=1.0, glow=0.0, shadow=0.55, alpha=1.0):
    return {"mat": mat, "prof": prof, "polys": shapes, "size": size, "cut": cut or [], "tall": tall, "glow": glow,
            "shadow": shadow, "alpha": alpha}


class Forge:
    """A canvas of design pixels from (x0, y0) to (x1, y1)."""

    def __init__(self, x0, y0, x1, y1):
        self.x0, self.y0, self.x1, self.y1 = x0, y0, x1, y1
        self.w, self.h = int((x1 - x0) * SS), int((y1 - y0) * SS)
        self.col = np.zeros((self.h, self.w, 3), np.float32)   # premultiplied
        self.a = np.zeros((self.h, self.w), np.float32)

    def _mask(self, polys, cut, box):
        bx0, by0, bx1, by1 = box
        k = 2
        img = Image.new("L", ((bx1 - bx0) * k, (by1 - by0) * k), 0)
        d = ImageDraw.Draw(img)
        for group, v in ((polys, 255), (cut, 0)):
            for p in group:
                q = (p - np.array([self.x0, self.y0])) * SS * k - np.array([bx0, by0]) * k
                d.polygon([tuple(z) for z in q], fill=v)
        return np.asarray(img.resize((bx1 - bx0, by1 - by0), Image.BOX), np.float32) / 255.0

    def paint(self, layer, places=None):
        """Lays a layer down once, or at each of `places` (2 x 3 matrices) as one piece."""
        polys, cut = layer["polys"], layer["cut"]
        if places is not None:
            polys = [p @ m[:, :2].T + m[:, 2] for m in places for p in polys]
            cut = [p @ m[:, :2].T + m[:, 2] for m in places for p in cut]
        if not polys:
            return
        allp = np.concatenate(polys)
        pad = 10 + layer["glow"] * 2.4
        bx0 = int(max(0, (allp[:, 0].min() - self.x0 - pad) * SS))
        by0 = int(max(0, (allp[:, 1].min() - self.y0 - pad) * SS))
        bx1 = int(min(self.w, (allp[:, 0].max() - self.x0 + pad) * SS))
        by1 = int(min(self.h, (allp[:, 1].max() - self.y0 + pad) * SS))
        if bx1 - bx0 < 2 or by1 - by0 < 2:
            return
        m = self._mask(polys, cut, (bx0, by0, bx1, by1))
        col = self.col[by0:by1, bx0:bx1]
        a = self.a[by0:by1, bx0:bx1]
        mat = layer["mat"]
        if layer["prof"] == "glow":
            self._glow(col, a, m, mat, layer)
            return
        inside = m > 0.5
        d = ndimage.distance_transform_edt(np.pad(inside, 1, mode="edge"))[1:-1, 1:-1].astype(np.float32) / SS
        size = layer["size"]
        if layer["prof"] == "round":
            q = np.clip(d / size, 0, 1)
            h = np.sqrt(np.maximum(0, 1 - (1 - q) ** 2)) * size
        elif layer["prof"] == "ridge":
            h = np.minimum(d, size) * 1.05
        else:
            h = np.minimum(d, size)
        if layer["prof"] == "sink":
            h = -h
        h = ndimage.gaussian_filter(h * layer["tall"], 0.9)
        if mat.noise != "none" and mat.rough > 0:
            t = _tile_noise(mat.noise, mat.scale)
            n = t.shape[0]
            # the pattern is tied to the canvas so that repeated pieces meet without a seam
            oy = int(self.y0 * SS) + by0
            ox = int(self.x0 * SS) + bx0
            yy = np.arange(oy - 176 * SS, oy - 176 * SS + h.shape[0]) % n
            xx = np.arange(ox - 128 * SS, ox - 128 * SS + h.shape[1]) % n
            h = h + t[np.ix_(yy, xx)] * mat.rough
        gy, gx = np.gradient(h * SS)
        gx, gy = gx * 0.95, gy * 0.95
        inv = 1.0 / np.sqrt(gx * gx + gy * gy + 1.0)
        diff = (-gx * LIGHT[0] - gy * LIGHT[1] + LIGHT[2]) * inv
        spec = np.clip((-gx * HALF[0] - gy * HALF[1] + HALF[2]) * inv, 0, 1) ** mat.hard
        v = np.clip(diff * 0.98 + 0.02, 0, 1)
        r = mat.ramp
        lo = np.clip(v / 0.55, 0, 1)[..., None]
        hi = np.clip((v - 0.55) / 0.40, 0, 1)[..., None]
        c = r[0] * (1 - lo) + r[1] * lo
        c = c * (1 - hi) + r[2] * hi
        c = c + (r[3] - c) * np.clip(spec * mat.shine, 0, 1)[..., None]
        # a dark line where the shape meets what lies under it
        c = c * (0.62 + 0.38 * np.clip(d / 1.3, 0, 1))[..., None]
        if layer["shadow"] > 0:
            sh = ndimage.gaussian_filter(m, 2.2 * SS)
            sh = np.roll(sh, int(1.6 * SS), axis=0) * layer["shadow"]
            sh = sh * (1 - m)
            col *= (1 - sh)[..., None]
            a[:] = a + sh * 0.55 * (1 - a)
        am = m * layer["alpha"]
        col[:] = col * (1 - am)[..., None] + c * am[..., None]
        a[:] = a * (1 - am) + am

    def _glow(self, col, a, m, mat, layer):
        g = layer["glow"]
        base = mat.ramp[1]
        if g > 0:
            halo = np.clip(ndimage.gaussian_filter(m, g * SS * 0.42) * 1.5 + ndimage.gaussian_filter(m, g * SS * 0.95) * 0.9, 0, 1) * 0.8 * layer["alpha"]
            col[:] = 1 - (1 - np.clip(col, 0, 1)) * (1 - base * halo[..., None])   # light adds
            a[:] = a + halo * (1 - a) * 0.8
        core = ndimage.gaussian_filter(m, 0.5 * SS)
        heart = np.clip(ndimage.gaussian_filter(m, 1.2 * SS) * 1.5 - 0.65, 0, 1)[..., None]
        c = mat.ramp[2] * (1 - heart) + mat.ramp[3] * heart
        core = np.clip(core * 1.15, 0, 1) * layer["alpha"]
        col[:] = col * (1 - core)[..., None] + c * core[..., None]
        a[:] = a * (1 - core) + core

    def image(self, scale=1.0):
        """The finished picture, straight alpha, shrunk to `scale` design pixels."""
        out = np.dstack([np.clip(self.col, 0, 1), np.clip(self.a, 0, 1)])
        w, h = int(round((self.x1 - self.x0) * scale)), int(round((self.y1 - self.y0) * scale))
        chans = [np.asarray(Image.fromarray(out[..., i]).resize((w, h), Image.LANCZOS if i > 3 else Image.BOX if scale == 1.0 else Image.LANCZOS)) for i in range(4)]
        al = np.clip(chans[3], 0, 1)
        safe = np.maximum(al, 1e-4)
        rgbs = [np.clip(c / safe, 0, 1) for c in chans[:3]]
        return Image.fromarray((np.dstack(rgbs + [al]) * 255 + 0.5).astype(np.uint8), "RGBA")


# ---------- where a piece goes: matrices from its own (u along the edge, v inwards) to the canvas ----------
def on_left(y, flip=False):
    return np.array([[0, 1, 0], [-1 if flip else 1, 0, y]], dtype=np.float64)


def on_top(x):
    return np.array([[1, 0, x], [0, 1, 0]], dtype=np.float64)


def on_bottom(x, height):
    return np.array([[1, 0, x], [0, -1, height]], dtype=np.float64)


def on_ring(angle, radius):
    a = math.radians(angle)
    c, s = math.cos(a), math.sin(a)
    return np.array([[-s, -c, c * radius], [c, -s, s * radius]], dtype=np.float64)
