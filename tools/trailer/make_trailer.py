"""Cuts the Realmsworn trailer from the game's own pieces: frames recorded from the real game (tools/trailer/record.gd),
the champion card art in art/cards, the painted backgrounds and maps, the logo (tools/art/logo/make_logo.py), the
Cinzel font and the game's own music and sound effects. Nothing new is painted or generated for it.

  python tools/trailer/make_trailer.py <clips dir> <out.mp4> [--cut full|social|dogs|teach] [--logo <dir>] [--hq <art dir>]
        [--music <file>] [--from S --to S] [--stills <dir>]

Recording: tools/trailer/record_all.sh <clips dir> (the dogs and teach cuts: tools/trailer/record_forgotten.gd,
one run per shot, summon, attack, rise, level, round / teach_summon, teach_level, teach_attack, into their own clips dir;
music music_the_forgotten_one_battle_b / _a). Champion list: python tools/trailer/roster.py > champions.json.
Logo at trailer size: python tools/trailer/logo.py <dir>.
<clips dir> holds one folder of numbered frames per shot (record.gd writes them: <dir>/<shot>/f0000.jpg ...).
--logo is a folder with emblem.png, wordmark.png and wordmark_tag.png drawn by make_logo.py at trailer size.
--hq is the folder of full-size card pictures (the display-size art/cards copies are used when it is missing).
The picture is built frame by frame with Pillow and piped to ffmpeg (H.264, 1920x1080, 30 fps); the sound is the
music with sound effects laid on the cuts, mixed by ffmpeg.
"""
import argparse
import json
import math
import os
import subprocess
import sys
from functools import lru_cache
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
W, H, FPS = 1920, 1080, 30
FONT = str(ROOT / "assets/fonts/Cinzel.ttf")
GOLD_TOP = (250, 232, 170)
GOLD_BOTTOM = (196, 138, 52)
SFX_DIRS = [Path("/mnt/project-files/audio/elevenlabs/raw"), ROOT / "assets/sfx"]

ARGS = None
CHAMPS = {}


# ----------------------------------------------------------------------------------------------------- helpers
def ease(x):
	x = min(1.0, max(0.0, x))
	return x * x * (3 - 2 * x)


def ease_out(x):
	x = min(1.0, max(0.0, x))
	return 1 - (1 - x) ** 3


def lerp(a, b, x):
	return a + (b - a) * x


@lru_cache(maxsize=None)
def font(size, weight="Bold"):
	f = ImageFont.truetype(FONT, size)
	f.set_variation_by_name(weight)
	return f


@lru_cache(maxsize=256)
def text_layer(text, size, weight="Bold", spacing=0.12, style="gold", glow=0):
	"""RGBA picture of one line of text: letter-spaced Cinzel, gold gradient (or plain colour), soft shadow."""
	f = font(size, weight)
	gap = int(size * spacing)
	widths = [f.getlength(ch) for ch in text]
	tw = int(sum(widths) + gap * max(0, len(text) - 1)) + 4
	asc, desc = f.getmetrics()
	th = asc + desc
	pad = max(24, size // 2)
	mask = Image.new("L", (tw + pad * 2, th + pad * 2), 0)
	d = ImageDraw.Draw(mask)
	x = pad
	for ch, w in zip(text, widths):
		d.text((x, pad), ch, font=f, fill=255)
		x += w + gap
	if style == "gold":
		grad = np.linspace(0, 1, mask.size[1])[:, None]
		top, bot = np.array(GOLD_TOP), np.array(GOLD_BOTTOM)
		col = (top[None, None, :] * (1 - grad[..., None]) + bot[None, None, :] * grad[..., None])
		col = np.broadcast_to(col, (mask.size[1], mask.size[0], 3)).astype(np.uint8)
		fill = Image.fromarray(col, "RGB")
	else:
		fill = Image.new("RGB", mask.size, style)
	out = Image.new("RGBA", mask.size, (0, 0, 0, 0))
	shadow = mask.filter(ImageFilter.GaussianBlur(max(3, size // 10)))
	out.paste((0, 0, 0, 255), (0, 0), shadow.point(lambda v: int(v * 0.85)))
	if glow:
		g = mask.filter(ImageFilter.GaussianBlur(glow))
		out = Image.alpha_composite(out, Image.merge("RGBA", (*Image.new("RGB", mask.size, (255, 200, 110)).split(), g.point(lambda v: int(v * 0.55)))))
	letters = Image.new("RGBA", mask.size, (0, 0, 0, 0))
	letters.paste(fill, (0, 0), mask)
	return Image.alpha_composite(out, letters)


def put(canvas, layer, cx, cy, alpha=1.0, scale=1.0):
	"""Pastes an RGBA layer centred on (cx, cy), faded and scaled."""
	if alpha <= 0.003:
		return
	if abs(scale - 1.0) > 0.002:
		layer = layer.resize((max(1, int(layer.width * scale)), max(1, int(layer.height * scale))), Image.BICUBIC)
	if alpha < 0.999:
		a = layer.getchannel("A").point(lambda v: int(v * alpha))
		layer = layer.copy()
		layer.putalpha(a)
	canvas.alpha_composite(layer, (int(cx - layer.width / 2), int(cy - layer.height / 2)))


def put_left(canvas, layer, x, cy, alpha=1.0):
	put(canvas, layer, x + layer.width / 2, cy, alpha)


@lru_cache(maxsize=4)
def vignette(strength=0.55):
	y, x = np.mgrid[0:H, 0:W]
	r = np.sqrt(((x - W / 2) / (W / 2)) ** 2 + ((y - H / 2) / (H / 2)) ** 2) / math.sqrt(2)
	v = 1 - strength * np.clip(r - 0.25, 0, 1) ** 1.6 / (0.75 ** 1.6)
	return v[..., None].astype(np.float32)


@lru_cache(maxsize=8)
def bottom_band(height=300, strength=0.75):
	"""Dark gradient at the bottom of the frame so captions read over busy screens."""
	a = np.zeros((H, W), np.float32)
	ramp = np.linspace(0, 1, height) ** 1.5 * strength
	a[H - height:] = ramp[:, None]
	return (1 - a)[..., None]


def shade(img, mul):
	arr = np.asarray(img.convert("RGB"), np.float32) * mul
	return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGB")


@lru_cache(maxsize=64)
def load_image(path):
	return Image.open(path).convert("RGB")


def card_art(card_id):
	name = card_id.replace(":", "--") + ".jpg"
	if ARGS.hq and (Path(ARGS.hq) / name).exists():
		return load_image(str(Path(ARGS.hq) / name))
	return load_image(str(ROOT / "art/cards" / name))


def cover(img, zoom=1.0, fx=0.5, fy=0.5, out=(W, H)):
	"""Crop of img that covers the out size, zoomed in by zoom, centred at fraction (fx, fy) of the picture."""
	ow, oh = out
	s = max(ow / img.width, oh / img.height) * zoom
	cw, ch = ow / s, oh / s
	x0 = min(max(fx * img.width - cw / 2, 0), img.width - cw)
	y0 = min(max(fy * img.height - ch / 2, 0), img.height - ch)
	return img.transform(out, Image.EXTENT, (x0, y0, x0 + cw, y0 + ch), Image.BICUBIC)


def clip_frame(name, index):
	d = Path(ARGS.clips) / name
	n = len(list_frames(name))
	index = int(min(max(index, 0), n - 1))
	return load_frame(str(d / ("f%04d.jpg" % index)))


@lru_cache(maxsize=None)
def list_frames(name):
	return sorted(os.listdir(Path(ARGS.clips) / name))


@lru_cache(maxsize=48)
def load_frame(path):
	return Image.open(path).convert("RGB")


@lru_cache(maxsize=None)
def region_colour(region):
	data = json.load(open(ROOT / "assets/region_icons/regions.json"))["regions"]
	c = data.get(region, {}).get("colour", "#e8c77a").lstrip("#")
	return tuple(int(c[i:i + 2], 16) for i in (0, 2, 4))


@lru_cache(maxsize=None)
def region_crest(region, size=72):
	data = json.load(open(ROOT / "assets/region_icons/regions.json"))["regions"]
	icon = data.get(region, {}).get("icon")
	if not icon:
		return None
	p = ROOT / "assets/region_icons" / (icon + ".png")
	if not p.exists():
		return None
	return Image.open(p).convert("RGBA").resize((size, size), Image.LANCZOS)


# ----------------------------------------------------------------------------------------------------- segments
class Seg:
	"""One piece of the timeline: draws itself at local time t (seconds) into a full RGB frame."""
	def __init__(self, start, dur, fade_in=0.0, fade_out=0.0):
		self.start, self.dur, self.fade_in, self.fade_out = start, dur, fade_in, fade_out

	def alpha(self, t):
		a = 1.0
		if self.fade_in > 0:
			a = min(a, ease(t / self.fade_in))
		if self.fade_out > 0:
			a = min(a, ease((self.dur - t) / self.fade_out))
		return a

	def draw(self, t):
		raise NotImplementedError


class Clip(Seg):
	"""Recorded game frames from src (frame index), with a slow camera: zoom z0->z1 around (x0,y0)->(x1,y1) in
	fractions of the frame. speed < 1 plays in slow motion (frames repeat or blend)."""
	def __init__(self, start, dur, name, src, speed=1.0, zoom=(1.0, 1.0), at=((0.5, 0.5), (0.5, 0.5)), grade=True, **kw):
		super().__init__(start, dur, **kw)
		self.name, self.src, self.speed, self.zoom, self.at, self.grade = name, src, speed, zoom, at, grade

	def draw(self, t):
		pos = self.src + t * FPS * self.speed
		i = int(pos)
		img = clip_frame(self.name, i)
		frac = pos - i
		if self.speed < 0.99 and frac > 0.05:
			img = Image.blend(img, clip_frame(self.name, i + 1), frac)
		k = ease(t / self.dur) if self.dur > 0 else 0
		z = lerp(self.zoom[0], self.zoom[1], k)
		fx = lerp(self.at[0][0], self.at[1][0], k)
		fy = lerp(self.at[0][1], self.at[1][1], k)
		img = cover(img, z, fx, fy)
		if z > 1.05:
			img = img.filter(ImageFilter.UnsharpMask(1.4, int(min(90, 50 * z)), 2))
		if self.grade:
			img = shade(img, vignette(0.35) * 1.04)
		return img


class Still(Seg):
	"""A painted picture with a slow push (Ken Burns), darkened by dim."""
	def __init__(self, start, dur, path, zoom=(1.0, 1.12), at=((0.5, 0.5), (0.5, 0.5)), dim=1.0, **kw):
		super().__init__(start, dur, **kw)
		self.path, self.zoom, self.at, self.dim = path, zoom, at, dim

	def draw(self, t):
		img = load_image(str(self.path)) if not isinstance(self.path, Image.Image) else self.path
		k = t / self.dur
		img = cover(img, lerp(*self.zoom, k), lerp(self.at[0][0], self.at[1][0], k), lerp(self.at[0][1], self.at[1][1], k))
		return shade(img, vignette(0.6) * self.dim)


@lru_cache(maxsize=32)
def blurred_back(card_id):
	art = card_art(card_id)
	bg = cover(art, 1.15, 0.5, 0.35, (W // 4, H // 4)).filter(ImageFilter.GaussianBlur(10))
	return bg.resize((W + 120, H + 68), Image.BICUBIC)


@lru_cache(maxsize=32)
def framed_card(card_id, height=900):
	art = card_art(card_id)
	w = int(art.width * height / art.height)
	img = art.resize((w, height), Image.LANCZOS).convert("RGBA")
	b = 6
	out = Image.new("RGBA", (w + 2 * b + 80, height + 2 * b + 80), (0, 0, 0, 0))
	sh = Image.new("L", out.size, 0)
	ImageDraw.Draw(sh).rectangle((40, 48, 40 + w + 2 * b, 48 + height + 2 * b), fill=210)
	sh = sh.filter(ImageFilter.GaussianBlur(18))
	out.paste((0, 0, 0, 255), (0, 0), sh)
	frame = Image.new("RGBA", (w + 2 * b, height + 2 * b), (0, 0, 0, 0))
	fd = ImageDraw.Draw(frame)
	fd.rectangle((0, 0, w + 2 * b - 1, height + 2 * b - 1), fill=(214, 168, 82, 255))
	fd.rectangle((2, 2, w + 2 * b - 3, height + 2 * b - 3), fill=(92, 62, 24, 255))
	fd.rectangle((4, 4, w + 2 * b - 5, height + 2 * b - 5), fill=(236, 196, 110, 255))
	frame.paste(img, (b, b))
	out.alpha_composite(frame, (40, 40))
	return out


class Champion(Seg):
	"""A champion reveal: blurred art behind, the card art framed in gold on one side, name and realm on the other."""
	def __init__(self, start, dur, card_id, side="right", height=900, fast=False, name=None, region=None, extra=(), **kw):
		super().__init__(start, dur, **kw)
		self.card, self.side, self.height, self.fast = card_id, side, height, fast
		info = CHAMPS.get(card_id, {})
		self.name = (name or info.get("name", card_id)).upper()
		self.region = region or info.get("region", "")
		self.extra = extra   # short lines under the realm (keywords, what the card does)

	def draw(self, t):
		k = t / self.dur
		bg = blurred_back(self.card)
		dx = int(lerp(0, 120, k)) if self.side == "right" else int(lerp(120, 0, k))
		frame = shade(bg.crop((dx, 34, dx + W, 34 + H)), 0.42 * vignette(0.5)).convert("RGBA")
		card = framed_card(self.card, self.height)
		f = min(1.0, self.dur / 0.75) if self.fast else 1.0   # shorter shots settle sooner
		settle = 0.35 * f if self.fast else 0.8
		s = lerp(1.06, 1.0, ease_out(t / settle)) * lerp(1.0, 1.025, k)
		cx = 1330 if self.side == "right" else 590
		slide = (1 - ease_out(t / settle)) * (60 if self.side == "right" else -60)
		put(frame, card, cx + slide, H / 2 + 8, 1.0, s)
		tx = 160 if self.side == "right" else 1010
		ta = ease_out((t - (0.05 * f if self.fast else 0.25)) / (0.25 * f if self.fast else 0.5))
		drift = (1 - ta) * 40
		size = 74 if len(self.name) <= 16 else (60 if len(self.name) <= 22 else 50)
		parts = split_name(self.name, size)
		y = H / 2 - 40 - 46 * (len(parts) - 1)
		for p in parts:
			put_left(frame, text_layer(p, size, "Bold", 0.06), tx - drift, y, ta)
			y += size * 1.15
		crest = region_crest(self.region)
		rl = text_layer(self.region.upper(), 30, "Regular", 0.22, style=(232, 220, 196))
		ry = y + 30
		ra = ease_out((t - (0.12 * f if self.fast else 0.45)) / (0.35 * f))
		if crest is not None:
			put(frame, crest, tx + 36 - drift, ry, ra)
			put_left(frame, rl, tx + 60 - drift, ry, ra)
		else:
			put_left(frame, rl, tx - 14 - drift, ry, ra)
		line = Image.new("RGBA", (int(520 * ease_out((t - 0.1 * f) / (0.6 * f))) + 1, 2), region_colour(self.region) + (220,))
		put_left(frame, line, tx + 10 - drift, y - size * 0.45, ra)
		ey = ry + 74
		for i, e in enumerate(self.extra):
			ea = ease_out((t - 0.55 - 0.25 * i) / 0.35)
			put_left(frame, text_layer(e, 40, "Bold", 0.12, style=(250, 232, 170)), tx - 14 - drift * 0.5, ey, ea)
			ey += 62
		return frame.convert("RGB")


def split_name(name, size):
	if font(size, "Bold").getlength(name) * 1.06 < 720:
		return [name]
	for sep in (", ", " OF ", " THE "):
		if sep in name:
			a, b = name.split(sep, 1)
			return [a + ("," if sep == ", " else ""), (sep.strip(", ") + " " if sep != ", " else "") + b]
	words = name.split(" ")
	half = len(words) // 2
	return [" ".join(words[:half]), " ".join(words[half:])]


class Forms(Seg):
	"""A champion's level-up forms crossfading on one card: base, level 2, level 3."""
	def __init__(self, start, dur, cards, labels, **kw):
		super().__init__(start, dur, **kw)
		self.cards, self.labels = cards, labels

	def draw(self, t):
		n = len(self.cards)
		step = self.dur / n
		i = min(n - 1, int(t / step))
		local = t - i * step
		mix = ease((local - (step - 0.35)) / 0.35) if i < n - 1 else 0
		bg = blurred_back(self.cards[i])
		frame = shade(bg.crop((60, 34, 60 + W, 34 + H)), 0.4 * vignette(0.5)).convert("RGBA")
		if mix > 0:
			bg2 = shade(blurred_back(self.cards[i + 1]).crop((60, 34, 60 + W, 34 + H)), 0.4 * vignette(0.5)).convert("RGBA")
			frame = Image.blend(frame, bg2, mix)
		s = lerp(1.0, 1.03, local / step)
		card = framed_card(self.cards[i], 900)
		put(frame, card, W / 2 + 360, H / 2 + 8, 1.0, s)
		if mix > 0:
			put(frame, framed_card(self.cards[i + 1], 900), W / 2 + 360, H / 2 + 8, mix, 1.0)
			flash = Image.new("RGBA", (W, H), (255, 226, 160, int(120 * math.sin(mix * math.pi))))
			frame.alpha_composite(flash)
		la = ease_out(local / 0.4) * (1 - mix)
		put_left(frame, text_layer(self.labels[i], 64, "Bold", 0.18), 170, 430, la)
		return frame.convert("RGB")


class Mosaic(Seg):
	"""Every champion's card art in one wall; the camera pulls back from one face to the whole roster."""
	def __init__(self, start, dur, cards, focus, cols=24, cell=(150, 193), **kw):
		super().__init__(start, dur, **kw)
		self.cards, self.focus, self.cols, self.cell = cards, focus, cols, cell
		self.wall = None

	def build(self):
		cw, ch = self.cell
		rows = (len(self.cards) + self.cols - 1) // self.cols
		gap = 6
		wall = Image.new("RGB", (self.cols * (cw + gap) + gap, rows * (ch + gap) + gap), (12, 9, 20))
		for i, c in enumerate(self.cards):
			art = card_art(c).resize((cw, ch), Image.LANCZOS)
			wall.paste(art, (gap + (i % self.cols) * (cw + gap), gap + (i // self.cols) * (ch + gap)))
		self.wall = wall
		fi = self.cards.index(self.focus)
		self.fx = (gap + (fi % self.cols) * (cw + gap) + cw / 2) / wall.width
		self.fy = (gap + (fi // self.cols) * (ch + gap) + ch / 2) / wall.height

	def draw(self, t):
		if self.wall is None:
			self.build()
		k = ease(t / self.dur) ** 0.8
		full = max(W / self.wall.width, H / self.wall.height)   # whole wall covers the frame at zoom 1
		z_start = (H / self.cell[1]) / full * 0.95
		z = math.exp(lerp(math.log(z_start), math.log(1.0), k))
		fx = lerp(self.fx, 0.5, k)
		fy = lerp(self.fy, 0.5, k)
		img = cover(self.wall, z, fx, fy)
		return shade(img, vignette(0.7) * lerp(1.0, 0.55, ease((t - self.dur * 0.45) / (self.dur * 0.4))))


class Logo(Seg):
	"""The emblem rises in with a glow, then the wordmark and the tagline."""
	def __init__(self, start, dur, bg=None, tag=True, lines=(), **kw):
		super().__init__(start, dur, **kw)
		self.bg, self.tag, self.lines = bg, tag, lines
		self.emblem = Image.open(Path(ARGS.logo) / "emblem.png").convert("RGBA")
		wm = Image.open(Path(ARGS.logo) / ("wordmark_tag.png" if tag else "wordmark.png")).convert("RGBA")
		wm = wm.crop(wm.getbbox())
		self.wordmark = wm.resize((1300, int(1300 * wm.height / wm.width)), Image.LANCZOS)
		self.glow = self.emblem.getchannel("A").filter(ImageFilter.GaussianBlur(40))

	def draw(self, t):
		if self.bg is not None:
			frame = shade(cover(load_image(str(self.bg)), lerp(1.12, 1.0, ease(t / self.dur)), 0.5, 0.5), 0.32 * vignette(0.7)).convert("RGBA")
		else:
			frame = Image.new("RGBA", (W, H), (10, 8, 18, 255))
		ea = ease_out(t / 1.0)
		ey = 330 + (1 - ea) * 40
		es = 0.62 * lerp(0.92, 1.0, ea)
		g = Image.new("RGBA", self.emblem.size, (255, 196, 96, 0))
		g.putalpha(self.glow.point(lambda v: int(v * 0.9 * (0.6 + 0.4 * math.sin(t * 2.2)))))
		put(frame, g, W / 2, ey, ea, es * 1.25)
		put(frame, self.emblem, W / 2, ey, ea, es)
		wa = ease_out((t - 0.55) / 0.8)
		put(frame, self.wordmark, W / 2, 720 + (1 - wa) * 24, wa, lerp(1.04, 1.0, wa))
		y = 905
		for i, (text, size, colour) in enumerate(self.lines):
			la = ease_out((t - 1.3 - 0.35 * i) / 0.6)
			put(frame, text_layer(text, size, "Bold" if i == 0 else "Regular", 0.16, style=colour), W / 2, y, la)
			y += size * 1.45
		return frame.convert("RGB")


class Cards(Seg):
	"""Closing feature lines over a dim painted background, one after another on the beat."""
	def __init__(self, start, dur, bg, lines, beats, **kw):
		super().__init__(start, dur, **kw)
		self.bg, self.lines, self.beats = bg, lines, beats

	def draw(self, t):
		frame = shade(cover(load_image(str(self.bg)), lerp(1.0, 1.1, t / self.dur), 0.5, 0.5), 0.3 * vignette(0.7)).convert("RGBA")
		n = len(self.lines)
		y0 = H / 2 - (n - 1) * 70
		for i, text in enumerate(self.lines):
			a = ease_out((t - self.beats[i]) / 0.35)
			s = lerp(1.25, 1.0, a)
			put(frame, text_layer(text, 78, "Bold", 0.14, glow=10), W / 2, y0 + i * 140, a, s)
		return frame.convert("RGB")


# ----------------------------------------------------------------------------------------------------- overlays
@lru_cache(maxsize=1)
def caption_plate():
	"""A soft dark cloud under the lower-left caption so it reads over any screen."""
	m = Image.new("L", (W, H), 0)
	ImageDraw.Draw(m).rounded_rectangle((40, H - 270, 1250, H - 50), 60, fill=200)
	m = m.filter(ImageFilter.GaussianBlur(60))
	plate = Image.new("RGBA", (W, H), (6, 4, 12, 0))
	plate.putalpha(m)
	return plate


class Caption:
	"""A caption on the lower left: gold title, optional small line under it, over a dark band."""
	def __init__(self, start, dur, text, sub=None, pos="low", size=58):
		self.start, self.dur, self.text, self.sub, self.pos, self.size = start, dur, text, sub, pos, size

	def draw(self, frame, t):
		a = min(ease_out(t / 0.3), ease((self.dur - t) / 0.3))
		if a <= 0:
			return frame
		arr = np.asarray(frame, np.float32)
		band = bottom_band(400, 0.93)
		arr = arr * (1 - (1 - band) * a)
		frame = Image.fromarray(arr.astype(np.uint8), "RGB").convert("RGBA")
		frame.alpha_composite(caption_plate(), (0, 0)) if a >= 0.999 else put(frame, caption_plate(), W / 2, H / 2, a)
		x = 110 + (1 - ease_out(t / 0.45)) * -30
		y = H - 170 if self.sub else H - 140
		put_left(frame, text_layer(self.text, self.size, "Bold", 0.1), x, y, a)
		line = Image.new("RGBA", (int(260 * ease_out((t - 0.1) / 0.5)) + 1, 3), (226, 180, 92, 230))
		put_left(frame, line, x + 22, y + self.size * 0.62, a)
		if self.sub:
			put_left(frame, text_layer(self.sub, 28, "Regular", 0.2, style=(230, 220, 200)), x, y + self.size * 0.62 + 40, a)
		return frame.convert("RGB")


class Title:
	"""A centred line (hook text), fading and slowly growing."""
	def __init__(self, start, dur, text, size=84, y=H / 2, glow=12):
		self.start, self.dur, self.text, self.size, self.y, self.glow = start, dur, text, size, y, glow

	def draw(self, frame, t):
		a = min(ease_out(t / 0.7), ease((self.dur - t) / 0.6))
		if a <= 0:
			return frame
		frame = frame.convert("RGBA")
		put(frame, text_layer(self.text, self.size, "Bold", 0.2, glow=self.glow), W / 2, self.y, a, lerp(0.97, 1.03, t / self.dur))
		return frame.convert("RGB")


class Flash:
	"""A warm flash on a hit or cut."""
	def __init__(self, start, dur=0.35, strength=0.85, colour=(255, 232, 190)):
		self.start, self.dur, self.strength, self.colour = start, dur, strength, colour

	def draw(self, frame, t):
		a = self.strength * (1 - ease_out(t / self.dur))
		if a <= 0.003:
			return frame
		return Image.blend(frame, Image.new("RGB", (W, H), self.colour), a)


class Fade:
	"""Fades the whole picture to black (or from black when up is True)."""
	def __init__(self, start, dur, up=False):
		self.start, self.dur, self.up = start, dur, up

	def draw(self, frame, t):
		k = ease(t / self.dur)
		m = k if self.up else 1 - k
		return shade(frame, m)


# ----------------------------------------------------------------------------------------------------- the cuts
BAR = 1.5          # the main theme's phrases: a strong hit every 1.5 s from 24.0 s
DROP = 24.0


def bar(n):
	return DROP + n * BAR


# Packs the trailer never shows (Thomas, 2026-12-10: keep The Forgotten One family out of the trailer).
SKIP_PACKS = ("forgotten:",)


def roster_cards():
	cards = [c["card"] for c in json.load(open(ARGS.roster))] if ARGS.roster else list(CHAMPS)
	return [c for c in cards if not c.startswith(SKIP_PACKS)]


def full_cut():
	"""About 90 s, cut to the main theme (music_main_theme: quiet opening, the drive starts at 24 s, fades at 85 s)."""
	S, O, sfx = [], [], []
	bgs = ROOT / "art/backgrounds"
	# --- hook (0-24 s, the theme's quiet opening)
	S.append(Still(0.0, 5.2, bgs / "crimson_reach.jpg", zoom=(1.18, 1.05), at=((0.55, 0.45), (0.5, 0.5)), dim=0.75, fade_in=1.6, fade_out=0.6))
	O.append(Title(0.9, 3.9, "NINE REALMS"))
	S.append(Still(4.6, 2.1, bgs / "beyond_neon_arcology.jpg", zoom=(1.05, 1.15), dim=0.75, fade_in=0.6, fade_out=0.5))
	S.append(Still(6.2, 2.0, bgs / "beyond_drake_hatching.jpg", zoom=(1.12, 1.02), dim=0.75, fade_in=0.5, fade_out=0.5))
	S.append(Still(7.7, 2.3, bgs / "beyond_moonward_pilgrimage.jpg", zoom=(1.02, 1.12), dim=0.75, fade_in=0.5, fade_out=0.6))
	O.append(Title(5.0, 4.6, "WORLDS BEYOND"))
	S.append(Champion(9.4, 3.1, "base:veyra", side="right", fade_in=0.6, fade_out=0.4))
	S.append(Champion(12.1, 3.0, "expansion1:thyra", side="left", fade_in=0.4, fade_out=0.4))
	S.append(Champion(14.7, 3.1, "astra_elight:elight_aurelian", side="right", fade_in=0.4, fade_out=0.7))
	S.append(Logo(17.5, 6.5, bg=bgs / "menu.jpg", tag=True, fade_in=0.9, fade_out=0.35))
	sfx += [("sfx_vs_whoosh", 9.3, 0.35), ("sfx_vs_whoosh", 12.0, 0.35), ("sfx_vs_whoosh", 14.6, 0.35),
		("sfx_gong", 17.6, 0.55), ("sfx_star", 18.3, 0.5)]
	# --- champion montage (24-33 s): one striking champion from each realm and set, eight on the half bars,
	# then eight more twice as fast on the quarter bars
	mont = ["beyond:thorvaxis", "beyond:hinako", "beyond:kessa", "beyond:tsubaki", "beyond:juno", "beyond:nefrekka",
		"astra_torment:torment_king", "hellbreak:sol",
		"beyond:tilda", "beyond:ommu", "beyond:grimwald", "beyond:silas", "expansion1:sabine", "expansion1:odran",
		"astra_rev:rev_eternus", "expansion1:isveig"]
	t = DROP
	for i, c in enumerate(mont):
		d = 0.75 if i < 8 else 0.375
		S.append(Champion(t, d, c, side="right" if i % 2 == 0 else "left", height=920, fast=True))
		if i:
			sfx.append(("sfx_flip_%d" % (1 + i % 2), t, 0.45 if i < 8 else 0.35))
		t += d
	O.append(Flash(DROP, 0.4, 0.9))
	sfx += [("sfx_vs_impact", DROP, 0.9)]
	# --- the whole roster (33-36 s)
	cards = roster_cards()
	S.append(Mosaic(bar(6), 3.05, cards, "expansion1:isveig", fade_out=0.25))
	O.append(Title(bar(6) + 1.0, 1.95, "%d CHAMPIONS" % len(cards), size=96, glow=16))
	sfx.append(("sfx_rise", bar(6), 0.5))
	# --- battles (36-54 s)
	b = bar(8)
	O.append(Flash(b, 0.3, 0.7))
	sfx.append(("sfx_clash_1", b, 0.8))
	S.append(Clip(b, 3.0, "juice", 15, zoom=(1.32, 1.22), at=((0.47, 0.4), (0.47, 0.42))))
	S.append(Clip(b + 3.0, 3.0, "fight", 18, zoom=(1.3, 1.2), at=((0.42, 0.36), (0.46, 0.4))))
	O.append(Caption(b + 0.2, 5.6, "ATTACK. BLOCK. OUTPLAY.", "Real battles on a two-sided board"))
	sfx += [("sfx_spell_burst", b + 0.5, 0.5), ("sfx_attack_2", b + 3.9, 0.6), ("sfx_hit_2", b + 4.4, 0.6)]
	S.append(Clip(b + 6.0, 3.0, "level_up", 14, zoom=(1.6, 1.45), at=((0.3, 0.72), (0.35, 0.7))))
	O.append(Caption(b + 6.15, 2.7, "LEVEL UP MID-BATTLE"))
	sfx.append(("sfx_level_up", b + 6.5, 0.8))
	S.append(Clip(b + 9.0, 1.5, "keywords", 12, zoom=(1.3, 1.25), at=((0.5, 0.4), (0.5, 0.42))))
	S.append(Clip(b + 10.5, 1.5, "keywords", 168, zoom=(1.3, 1.25), at=((0.47, 0.5), (0.47, 0.5))))
	O.append(Caption(b + 9.15, 2.7, "306 KEYWORDS", "Every one with its own effect"))
	sfx.append(("sfx_keyword", b + 9.3, 0.7))
	S.append(Clip(b + 12.0, 3.0, "boss", 22, zoom=(1.0, 1.08)))
	O.append(Caption(b + 12.4, 2.5, "BOSSES THAT FIGHT BACK"))
	sfx += [("sfx_vs_whoosh", b + 12.0, 0.6), ("sfx_vs_impact", b + 12.5, 0.8)]
	S.append(Clip(b + 15.0, 3.0, "juice", 208, zoom=(1.18, 1.0), at=((0.5, 0.45), (0.5, 0.5))))
	sfx += [("sfx_overkill", b + 15.9, 0.8), ("sfx_victory", b + 16.6, 0.6)]
	# --- adventure (54-63 s)
	a = bar(20)
	S.append(Clip(a, 3.0, "world_map_beyond", 20, zoom=(1.14, 1.26), at=((0.5, 0.42), (0.58, 0.44)), fade_in=0.2))   # framed above The Forgotten One
	O.append(Caption(a + 0.15, 2.8, "CHOOSE YOUR ROAD", "Adventures across every realm"))
	sfx.append(("sfx_map_move_1", a + 0.2, 0.6))
	S.append(Clip(a + 3.0, 1.5, "map_progress", 20, zoom=(1.2, 1.35), at=((0.4, 0.55), (0.55, 0.55))))
	S.append(Clip(a + 4.5, 1.5, "reward", 20, zoom=(1.15, 1.25), at=((0.5, 0.48), (0.5, 0.45))))
	S.append(Clip(a + 6.0, 1.5, "relic_reward", 20, zoom=(1.15, 1.25), at=((0.5, 0.45), (0.5, 0.45))))
	S.append(Clip(a + 7.5, 1.5, "shop", 20, zoom=(1.25, 1.35), at=((0.4, 0.35), (0.45, 0.3))))
	O.append(Caption(a + 3.15, 5.7, "POWERS, RELICS AND TREASURE", "Build a different deck every run"))
	sfx += [("sfx_reward", a + 4.6, 0.5), ("sfx_star", a + 6.1, 0.5), ("sfx_coins_1", a + 7.6, 0.6)]
	# --- growth (63-72 s)
	g = bar(26)
	S.append(Clip(g, 3.0, "constellation", 20, zoom=(1.25, 1.4), at=((0.38, 0.55), (0.36, 0.56))))
	O.append(Caption(g + 0.15, 2.8, "SIX STAR POWERS", "For every champion"))
	sfx.append(("sfx_star", g + 0.3, 0.6))
	S.append(Forms(g + 3.0, 3.0, ["base:veyra", "base:veyra_2", "base:veyra_3"], ["LEVEL 1", "LEVEL 2", "FINAL FORM"]))
	O.append(Caption(g + 3.15, 2.8, "CHAMPIONS THAT GROW", "Level 1 to 50, forms that change"))
	sfx += [("sfx_level_up", g + 3.65, 0.5), ("sfx_level_up", g + 4.65, 0.6)]
	S.append(Clip(g + 6.0, 3.0, "cosmetics_pets", 20, zoom=(1.25, 1.38), at=((0.6, 0.6), (0.62, 0.58))))
	O.append(Caption(g + 6.15, 2.8, "100 PETS TO ADOPT", "And treasures, prestige and looks"))
	# --- create (72-78 s)
	c = bar(32)
	S.append(Clip(c, 3.0, "studio_map", 20, zoom=(1.3, 1.42), at=((0.48, 0.55), (0.52, 0.56))))
	O.append(Caption(c + 0.15, 2.8, "MAKE YOUR OWN", "Champions, cards and adventures in the studio"))
	S.append(Clip(c + 3.0, 3.0, "power_settings", 20, zoom=(1.2, 1.35), at=((0.45, 0.4), (0.5, 0.42))))
	O.append(Caption(c + 3.15, 2.8, "SET YOUR OWN POWER", "From balanced fights to pure power fantasy"))
	# --- closing lines (78-84 s)
	e = bar(36)
	S.append(Cards(e, 6.0, bgs / "nightmare.jpg", ["FREE", "PLAYS OFFLINE", "PC AND ANDROID"], [0.1, 1.6, 3.1], fade_out=0.4))
	O.append(Flash(e, 0.3, 0.6))
	sfx += [("sfx_vs_impact", e + 0.1, 0.55), ("sfx_vs_impact", e + 1.6, 0.55), ("sfx_vs_impact", e + 3.1, 0.6)]
	# --- end card (84-90 s)
	S.append(Logo(84.0, 6.0, bg=bgs / "menu.jpg", tag=False, fade_in=0.4,
		lines=[("DOWNLOAD FREE", 44, (250, 232, 170)), ("github.com/coketom101/Realmsworn/releases", 30, (230, 220, 200))]))
	O.append(Fade(88.6, 1.4))
	sfx.append(("sfx_gong", 84.0, 0.5))
	return S, O, sfx, 90.0, (0.0, 90.0, 85.5)


def social_cut():
	"""About 25 s for social posts: champions, battle highlights, the logo. Music from the theme's drive."""
	S, O, sfx = [], [], []
	bgs = ROOT / "art/backgrounds"
	m0 = 30.0   # the music starts at 30 s into the theme
	S.append(Champion(0.0, 1.5, "base:veyra", side="right", fast=True, fade_in=0.2))
	O.append(Flash(0.0, 0.4, 0.6))
	cards = ["beyond:thorvaxis", "beyond:hinako", "astra_torment:torment_king", "beyond:kessa", "hellbreak:sol", "beyond:tilda"]
	for i, ccard in enumerate(cards):
		S.append(Champion(1.5 + i * 0.75, 0.75, ccard, side="left" if i % 2 == 0 else "right", height=920, fast=True))
		sfx.append(("sfx_flip_%d" % (1 + i % 2), 1.5 + i * 0.75, 0.45))
	cards_all = roster_cards()
	S.append(Mosaic(6.0, 2.25, cards_all, "beyond:tilda", fade_out=0.2))
	O.append(Title(6.6, 1.65, "%d CHAMPIONS" % len(cards_all), size=96, glow=16))
	S.append(Clip(8.25, 2.25, "juice", 40, zoom=(1.3, 1.22), at=((0.5, 0.42), (0.5, 0.45))))
	S.append(Clip(10.5, 1.5, "level_up", 18, zoom=(1.6, 1.5), at=((0.3, 0.72), (0.33, 0.7))))
	S.append(Clip(12.0, 1.5, "boss", 30, zoom=(1.0, 1.06)))
	S.append(Clip(13.5, 3.0, "juice", 210, zoom=(1.18, 1.0), at=((0.5, 0.45), (0.5, 0.5))))
	O.append(Caption(8.4, 2.0, "REAL CARD BATTLES"))
	O.append(Caption(10.6, 1.3, "LEVEL UP"))
	O.append(Caption(12.1, 1.3, "BEAT THE BOSS"))
	sfx += [("sfx_vs_impact", 8.25, 0.7), ("sfx_level_up", 10.6, 0.7), ("sfx_vs_impact", 12.1, 0.7), ("sfx_overkill", 14.3, 0.8), ("sfx_victory", 15.0, 0.6)]
	S.append(Clip(16.5, 2.25, "world_map_beyond", 20, zoom=(1.14, 1.24), at=((0.5, 0.42), (0.58, 0.44))))
	O.append(Caption(16.6, 2.0, "%d REALMS TO EXPLORE" % 24))
	S.append(Cards(18.75, 2.25, bgs / "nightmare.jpg", ["FREE", "PC AND ANDROID"], [0.05, 0.8], fade_out=0.3))
	sfx += [("sfx_vs_impact", 18.8, 0.55), ("sfx_vs_impact", 19.55, 0.55)]
	S.append(Logo(21.0, 4.5, bg=bgs / "menu.jpg", tag=False, fade_in=0.3,
		lines=[("DOWNLOAD FREE", 44, (250, 232, 170)), ("github.com/coketom101/Realmsworn/releases", 30, (230, 220, 200))]))
	O.append(Fade(24.3, 1.2))
	sfx.append(("sfx_gong", 21.0, 0.5))
	return S, O, sfx, 25.5, (m0, m0 + 25.5, 23.5)


def dogs_cut():
	"""About 30 s on Emberlyn Hushwood and her dogs Shadow and Phoenix (The Forgotten One). The clips come from
	tools/trailer/record_forgotten.gd; music: the set's own battle theme (the_forgotten_one_battle_b, 47-77 s, whose
	last six seconds are its outro, under the end card)."""
	S, O, sfx = [], [], []
	bgs = ROOT / "art/backgrounds"
	realm = "The Forgotten One"
	# --- hook and the three cards (0-9.6 s)
	S.append(Still(0.0, 2.6, ROOT / "art/regions/forgotten_one_2.jpg", zoom=(1.15, 1.03), dim=0.7, fade_in=0.8, fade_out=0.4))
	O.append(Title(0.3, 2.1, "EVERY HERO NEEDS A PACK", size=84))
	S.append(Champion(2.4, 2.4, "forgotten:shadow", side="right", name="Shadow", region=realm, extra=["QUICK ATTACK", "ELUSIVE"], fade_in=0.3, fade_out=0.3))
	S.append(Champion(4.8, 2.4, "forgotten:phoenix", side="left", name="Phoenix", region=realm, extra=["TOUGH", "RISES AGAIN"], fade_in=0.3, fade_out=0.3))
	S.append(Champion(7.2, 2.4, "forgotten:emberlyn", side="right", extra=["BRINGS BOTH DOGS", "TO EVERY FIGHT"], fade_in=0.3, fade_out=0.3))
	sfx += [("sfx_vs_whoosh", 2.35, 0.45), ("sfx_flip_1", 4.75, 0.5), ("sfx_vs_whoosh", 7.15, 0.45), ("sfx_champ_forgotten_emberlyn", 7.3, 0.6)]
	# --- in battle (9.6-22.8 s)
	S.append(Clip(9.6, 3.0, "summon", 14, zoom=(1.45, 1.6), at=((0.47, 0.72), (0.47, 0.74)), fade_in=0.15))
	O.append(Caption(9.75, 2.8, "SHE NEVER FIGHTS ALONE", "Play Emberlyn and both dogs join in"))
	sfx += [("sfx_vs_impact", 10.2, 0.6), ("sfx_flip_2", 10.8, 0.45)]
	S.append(Clip(12.6, 1.8, "rise", 50, zoom=(1.4, 1.5), at=((0.42, 0.5), (0.4, 0.48))))
	O.append(Caption(12.7, 1.6, "SHADOW SLIPS PAST", "Elusive: nothing can block him"))
	sfx += [("sfx_attack_2", 12.9, 0.6), ("sfx_hit_2", 13.4, 0.55)]
	S.append(Clip(14.4, 2.4, "rise", 72, zoom=(1.35, 1.45), at=((0.55, 0.55), (0.52, 0.62))))
	O.append(Caption(14.5, 2.2, "PHOENIX COMES BACK", "Last Breath: she rises again"))
	sfx += [("sfx_clash_1", 14.5, 0.6), ("sfx_rise", 15.3, 0.6)]
	S.append(Clip(16.8, 2.1, "round", 22, zoom=(1.45, 1.55), at=((0.47, 0.55), (0.47, 0.68))))
	O.append(Caption(16.9, 1.9, "DEVOTED EVERY ROUND", "The dogs grow stronger everywhere"))
	sfx += [("sfx_kw_forgotten_devoted", 17.2, 0.6)]
	S.append(Clip(18.9, 1.8, "level", 146, zoom=(1.45, 1.55), at=((0.45, 0.74), (0.45, 0.72))))
	sfx.append(("sfx_level_up", 19.4, 0.7))
	S.append(Forms(20.7, 3.9, ["forgotten:emberlyn", "forgotten:emberlyn_2", "forgotten:emberlyn_3"], ["LEVEL 1", "BRAVE HEART", "PACK LEADER"]))
	O.append(Caption(19.0, 4.2, "LEVEL UP TOGETHER", "The bigger the bond, the stronger she gets"))
	sfx += [("sfx_level_up", 22.0, 0.5), ("sfx_star", 23.3, 0.5)]
	# --- end card (24.6-30 s)
	O.append(Flash(24.6, 0.3, 0.6))
	S.append(Logo(24.6, 5.4, bg=ROOT / "art/regions/forgotten_one_1.jpg", tag=False, fade_in=0.3,
		lines=[("EMBERLYN, SHADOW AND PHOENIX", 44, (250, 232, 170)), ("THE FORGOTTEN ONE, FREE IN REALMSWORN", 30, (230, 220, 200)),
			("github.com/coketom101/Realmsworn/releases", 28, (210, 200, 180))]))
	O.append(Fade(28.8, 1.2))
	sfx.append(("sfx_gong", 24.6, 0.5))
	return S, O, sfx, 30.0, (47.0, 77.0, 28.4)


def teach_cut():
	"""About 30 s on Drystan Fairweather and his daughter Evelune (The Forgotten One): Lessons, growing up together,
	both level-up ladders and Evelune's Torchbearer attack. Clips from tools/trailer/record_forgotten.gd (teach_*);
	music: the set's other battle theme (the_forgotten_one_battle_a, 50-80 s)."""
	S, O, sfx = [], [], []
	realm = "The Forgotten One"
	# --- hook and the two cards (0-7.0 s)
	S.append(Still(0.0, 2.4, ROOT / "art/regions/forgotten_one_3.jpg", zoom=(1.15, 1.03), dim=0.7, fade_in=0.8, fade_out=0.4))
	O.append(Title(0.3, 1.9, "A TEACHER AND HIS DAUGHTER", size=80))
	S.append(Champion(2.2, 2.4, "forgotten:drystan", side="right", extra=["TEACHES LESSONS", "GROWS WITH EVERY ONE"], fade_in=0.3, fade_out=0.3))
	S.append(Champion(4.6, 2.4, "forgotten:evelune", side="left", name="Evelune", region=realm, extra=["COMES WITH HER DAD", "GROWS UP AS HE LEVELS"], fade_in=0.3, fade_out=0.3))
	sfx += [("sfx_vs_whoosh", 2.15, 0.45), ("sfx_champ_forgotten_drystan", 2.3, 0.6), ("sfx_flip_1", 4.55, 0.5)]
	# --- in battle (7.0-14.4 s)
	S.append(Clip(7.0, 2.4, "teach_summon", 16, zoom=(1.45, 1.6), at=((0.47, 0.7), (0.47, 0.72)), fade_in=0.15))
	O.append(Caption(7.15, 2.2, "HE NEVER COMES ALONE", "Play Drystan and Evelune joins him"))
	sfx += [("sfx_vs_impact", 7.3, 0.6), ("sfx_summon_2", 7.7, 0.45)]
	S.append(Clip(9.4, 2.8, "teach_level", 22, zoom=(1.3, 1.45), at=((0.5, 0.55), (0.42, 0.68))))
	O.append(Caption(9.5, 2.6, "TEACH A LESSON", "Evelune keeps each new keyword for the whole adventure"))
	sfx += [("sfx_spell_slow", 9.5, 0.55), ("sfx_buff", 10.4, 0.55), ("sfx_level_up", 11.15, 0.6)]
	S.append(Champion(12.2, 2.2, "forgotten:lesson_courage", side="right", name="Lesson: Courage", region=realm, extra=["SEVEN LESSONS", "EACH ONE STAYS FOR GOOD"], fade_in=0.3, fade_out=0.3))
	sfx += [("sfx_vs_whoosh", 12.15, 0.4), ("sfx_book", 12.4, 0.5)]
	# --- growing up (14.4-22.4 s)
	S.append(Clip(14.4, 2.4, "teach_level", 158, zoom=(1.35, 1.5), at=((0.5, 0.6), (0.45, 0.72))))
	O.append(Caption(14.5, 2.2, "LEVEL UP TOGETHER", "When he levels up, she grows up"))
	sfx += [("sfx_spell_slow", 14.6, 0.5), ("sfx_level_up", 16.1, 0.7)]
	S.append(Forms(16.8, 2.8, ["forgotten:drystan", "forgotten:drystan_2", "forgotten:drystan_3"], ["LEVEL 1", "HEAD OF YEAR", "THE OLD HAND"]))
	S.append(Forms(19.6, 2.8, ["forgotten:evelune", "forgotten:evelune_2", "forgotten:evelune_3"], ["LITTLE EVELUNE", "THE STUDENT", "TORCHBEARER"]))
	O.append(Caption(19.7, 2.6, "SHE GROWS UP", "and keeps everything she has learned"))
	sfx += [("sfx_star", 17.7, 0.45), ("sfx_star", 18.6, 0.45), ("sfx_flip_2", 19.6, 0.45), ("sfx_star", 20.5, 0.45), ("sfx_level_up", 21.4, 0.5)]
	# --- the payoff (22.4-25.0 s)
	S.append(Clip(22.4, 2.6, "teach_attack", 22, speed=1.35, zoom=(1.3, 1.15), at=((0.42, 0.55), (0.48, 0.5))))
	O.append(Caption(22.5, 2.4, "SHE CARRIES THE TORCH", "Every ally grows when she attacks"))
	sfx += [("sfx_attack_2", 22.5, 0.6), ("sfx_clash_1", 23.6, 0.6), ("sfx_overkill", 24.2, 0.6)]
	# --- end card (25.0-30 s)
	O.append(Flash(25.0, 0.3, 0.6))
	S.append(Logo(25.0, 5.0, bg=ROOT / "art/regions/forgotten_one_4.jpg", tag=False, fade_in=0.3,
		lines=[("DRYSTAN AND EVELUNE", 44, (250, 232, 170)), ("THE FORGOTTEN ONE, FREE IN REALMSWORN", 30, (230, 220, 200)),
			("github.com/coketom101/Realmsworn/releases", 28, (210, 200, 180))]))
	O.append(Fade(28.8, 1.2))
	sfx.append(("sfx_gong", 25.0, 0.5))
	return S, O, sfx, 30.0, (50.0, 80.0, 28.4)


# ----------------------------------------------------------------------------------------------------- render
def render(segs, overlays, length, out_video, t_from=0.0, t_to=None, stills=None):
	t_to = length if t_to is None else t_to
	cmd = ["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", "%dx%d" % (W, H), "-r", str(FPS),
		"-i", "-", "-c:v", "libx264", "-preset", "slow", "-crf", "17", "-pix_fmt", "yuv420p", "-movflags", "+faststart", out_video]
	ff = subprocess.Popen(cmd, stdin=subprocess.PIPE)
	n0, n1 = int(round(t_from * FPS)), int(round(t_to * FPS))
	for n in range(n0, n1):
		t = n / FPS
		frame = Image.new("RGB", (W, H), (0, 0, 0))
		for s in segs:
			if s.start <= t < s.start + s.dur:
				a = s.alpha(t - s.start)
				if a <= 0.002:
					continue
				img = s.draw(t - s.start)
				frame = img if a >= 0.998 else Image.blend(frame, img, a)
		for o in overlays:
			if o.start <= t < o.start + o.dur:
				frame = o.draw(frame, t - o.start)
		if stills is not None and n in stills:
			frame.save(stills[n], quality=92)
		ff.stdin.write(frame.tobytes())
		if n % 150 == 0:
			print("  %5.1f s" % t, flush=True)
	ff.stdin.close()
	ff.wait()


def sfx_path(name):
	for d in SFX_DIRS:
		for ext in (".mp3", ".ogg", ".wav"):
			p = d / (name + ext)
			if p.exists():
				return p
	return None


def mix_audio(sfx, music, music_win, length, out_audio, t_from=0.0, t_to=None):
	"""length is the whole cut's length (the music fades from fade_at to it); t_from..t_to is the part written."""
	m_start, m_end, fade_at = music_win
	t_to = length if t_to is None else t_to
	inputs = ["-ss", str(m_start + t_from), "-t", str(t_to - t_from), "-i", str(music)]
	chain = ["[0:a]volume=0.95,afade=t=in:st=0:d=%.2f,afade=t=out:st=%.2f:d=%.2f[m]" % (
		0.05 if m_start > 0 or t_from > 0 else 0.3, max(0.0, fade_at - t_from), length - fade_at)]
	labels = ["[m]"]
	k = 1
	for name, t, vol in sfx:
		if t < t_from or t >= t_to:
			continue
		p = sfx_path(name)
		if p is None:
			print("missing sound", name)
			continue
		inputs += ["-i", str(p)]
		ms = int((t - t_from) * 1000)
		chain.append("[%d:a]volume=%.2f,adelay=%d|%d[s%d]" % (k, vol, ms, ms, k))
		labels.append("[s%d]" % k)
		k += 1
	chain.append("%samix=inputs=%d:normalize=0:dropout_transition=0,alimiter=limit=0.89[out]" % ("".join(labels), len(labels)))
	cmd = ["ffmpeg", "-v", "error", "-y"] + inputs + ["-filter_complex", ";".join(chain), "-map", "[out]",
		"-t", str(t_to - t_from), "-ar", "48000", "-ac", "2", "-c:a", "aac", "-b:a", "256k", out_audio]
	subprocess.run(cmd, check=True)


def main():
	global ARGS
	ap = argparse.ArgumentParser()
	ap.add_argument("clips")
	ap.add_argument("out")
	ap.add_argument("--cut", default="full", choices=["full", "social", "dogs", "teach"])
	ap.add_argument("--logo", required=True)
	ap.add_argument("--hq")
	ap.add_argument("--roster", help="champions json (card, name, region) listing the whole roster")
	ap.add_argument("--music", default="/mnt/project-files/audio/elevenlabs/raw/music_main_theme.mp3")
	ap.add_argument("--from", dest="t_from", type=float, default=0.0)
	ap.add_argument("--to", dest="t_to", type=float)
	ap.add_argument("--stills", help="folder for still pictures at --still-times")
	ap.add_argument("--still-times", default="")
	ARGS = ap.parse_args()
	if ARGS.roster:
		for c in json.load(open(ARGS.roster)):
			CHAMPS[c["card"]] = c
	segs, overlays, sfx, length, music_win = {"full": full_cut, "social": social_cut, "dogs": dogs_cut, "teach": teach_cut}[ARGS.cut]()
	stills = None
	if ARGS.stills:
		os.makedirs(ARGS.stills, exist_ok=True)
		stills = {int(float(x) * FPS): os.path.join(ARGS.stills, "still_%05.1f.jpg" % float(x)) for x in ARGS.still_times.split(",") if x}
	tmp_v = ARGS.out + ".video.mp4"
	tmp_a = ARGS.out + ".audio.m4a"
	render(segs, overlays, length, tmp_v, ARGS.t_from, ARGS.t_to, stills)
	mix_audio(sfx, ARGS.music, music_win, length, tmp_a, ARGS.t_from, ARGS.t_to)
	subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", tmp_v, "-i", tmp_a, "-c", "copy", "-shortest", "-movflags", "+faststart", ARGS.out], check=True)
	os.remove(tmp_v)
	os.remove(tmp_a)
	print("wrote", ARGS.out)


if __name__ == "__main__":
	main()
