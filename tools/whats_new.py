#!/usr/bin/env python3
"""The What's new tour after an update (assets/whats_new, read by src/update/tours.gd, shown by src/ui/whats_new.gd).

    python tools/whats_new.py list                         # the pages waiting for the next version, in order
    python tools/whats_new.py shot <screenshot.png> <name> [x y w h]
        # cuts a 3:2 picture out of a screenshot (pixels of the screenshot; without them its middle) into shots/<name>.webp.
        # Call it <name>_phone for the phone layout's own picture. Then: godot --headless --path . --import
    python tools/whats_new.py release 3.2 --title "Three star sets"
        # the release thread, in the version-bump pull request: next/ becomes the tour of 3.2, tours older than the
        # last three go, with the pictures nothing names any more
    python tools/whats_new.py --check                      # tests/test_whats_new.py

A thread that adds something a player should see puts one page in assets/whats_new/next/<topic>.json (fields in
src/update/tours.gd) with a picture of it, in the same pull request.
"""
import argparse
import json
import os
import re
import shutil
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DIR = os.path.join(ROOT, "assets", "whats_new")
SHOTS = os.path.join(DIR, "shots")
TITLE_FILE = "_tour.json"
FIELDS = {"title", "text", "shot", "pic", "go", "try", "feature", "tint", "order"}
KEEP = 3            # versions whose tours stay in the game (the Guide lists as many: feature_guide.TOURS)
MOST_PAGES = 8      # a quick tour
TITLE_LONG = 36
TEXT_LONG = 210
TRY_LONG = 24
SHOT_SIZE = (1200, 800)
FIRST = (3, 1)      # the first version with a tour: every x.y release from here on has one
IMPORT_TEXT = ('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\n'
               'compress/mode=1\ncompress/lossy_quality=0.8\nmipmaps/generate=false\n')


def read(path):
    with open(path, encoding="utf-8") as f:
        return json.load(f)


def parts(v):
    return tuple(int(x) for x in v.split("."))


def versions():
    out = [d for d in os.listdir(DIR) if re.fullmatch(r"\d+(\.\d+)+", d)]
    return sorted(out, key=parts, reverse=True)


def pages(folder):
    """[(topic, page)] of a folder in the order of the tour."""
    d = os.path.join(DIR, folder)
    if not os.path.isdir(d):
        return []
    out = [(f[:-5], read(os.path.join(d, f))) for f in sorted(os.listdir(d)) if f.endswith(".json") and f != TITLE_FILE]
    return sorted(out, key=lambda p: (p[1].get("order", 50), p[0]))


def go_words():
    """The places TRY IT can lead to: WhatsNew.GO, each with a case in its _go."""
    with open(os.path.join(ROOT, "src", "ui", "whats_new.gd"), encoding="utf-8") as f:
        src = f.read()
    words = re.findall(r'"([a-z_]+)"', re.search(r"^const GO = \[(.*?)\]", src, re.M | re.S).group(1))
    body = src[src.index("func _go("):]
    return {w for w in words if re.search(r'^\t\t"%s":' % w, body, re.M)}


def game_version():
    with open(os.path.join(ROOT, "src", "ui", "main.gd"), encoding="utf-8") as f:
        return re.search(r'^const VERSION\s*:?=\s*"([^"]+)"', f.read(), re.M).group(1)


def check():
    bad = []
    go = go_words()
    features = {f["id"] for f in read(os.path.join(ROOT, "assets", "intro", "features.json"))["features"]}
    named = set()
    for folder in versions() + ["next"]:
        list_ = pages(folder)
        if folder != "next":
            if not list_:
                bad.append("%s has no pages" % folder)
            if not os.path.exists(os.path.join(DIR, folder, TITLE_FILE)):
                bad.append("%s has no %s" % (folder, TITLE_FILE))
            if len(list_) > MOST_PAGES:
                bad.append("%s has %d pages: at most %d, so it stays a quick tour" % (folder, len(list_), MOST_PAGES))
        for topic, p in list_:
            at = "%s/%s.json" % (folder, topic)
            for k in sorted(set(p) - FIELDS):
                bad.append("%s: unknown field %s" % (at, k))
            for k, most in [("title", TITLE_LONG), ("text", TEXT_LONG)]:
                if not p.get(k):
                    bad.append("%s: no %s" % (at, k))
                elif len(p[k]) > most:
                    bad.append("%s: the %s has %d characters, at most %d" % (at, k, len(p[k]), most))
            if len(p.get("try", "")) > TRY_LONG:
                bad.append("%s: the button's words are too long (at most %d)" % (at, TRY_LONG))
            if "shot" not in p and "pic" not in p:
                bad.append("%s: no picture (shot or pic)" % at)
            if "shot" in p:
                named |= {p["shot"], p["shot"] + "_phone"}
                if not os.path.exists(os.path.join(SHOTS, p["shot"] + ".webp")):
                    bad.append("%s: shots/%s.webp is missing" % (at, p["shot"]))
            if "go" in p and p["go"].split(":")[0] not in go:
                bad.append("%s: TRY IT leads to %s, which whats_new.gd doesn't know" % (at, p["go"]))
            if "feature" in p and p["feature"] not in features:
                bad.append("%s: no feature %s in features.json" % (at, p["feature"]))
    for f in sorted(os.listdir(SHOTS)):
        if f.endswith(".webp") and f[:-5] not in named:
            bad.append("shots/%s belongs to no page" % f)
        if f.endswith(".import"):
            with open(os.path.join(SHOTS, f), encoding="utf-8") as fh:
                if "compress/mode=1" not in fh.read():
                    bad.append("shots/%s: not a lossy import (compress/mode=1)" % f)
    v = game_version()
    if len(parts(v)) == 2 and parts(v) >= FIRST and v not in versions():
        bad.append("version %s has no tour: python tools/whats_new.py release %s --title \"...\"" % (v, v))
    return bad


def shot(source, name, box):
    from PIL import Image
    im = Image.open(source).convert("RGB")
    if box:
        x, y, w, h = box
    else:
        w = min(im.width, im.height * 1.5)
        h = w / 1.5
        x, y = (im.width - w) / 2, (im.height - h) / 2
    if abs(w / h - 1.5) > 0.03:
        raise SystemExit("the cut must be 3:2 (it is %.2f:1)" % (w / h))
    im = im.crop((round(x), round(y), round(x + w), round(y + h)))
    if im.width > SHOT_SIZE[0]:
        im = im.resize(SHOT_SIZE, Image.LANCZOS)
    out = os.path.join(SHOTS, name + ".webp")
    im.save(out, "WEBP", quality=84, method=6)
    if not os.path.exists(out + ".import"):
        with open(out + ".import", "w", encoding="utf-8", newline="\n") as f:
            f.write(IMPORT_TEXT)
    print("%s  %dx%d  %d kB" % (os.path.relpath(out, ROOT), im.width, im.height, os.path.getsize(out) // 1024))


def release(version, title):
    if not re.fullmatch(r"\d+(\.\d+)+", version):
        raise SystemExit("not a version: %s" % version)
    if version in versions():
        raise SystemExit("%s already has a tour" % version)
    list_ = pages("next")
    if not list_:
        raise SystemExit("next/ has no pages")
    if len(list_) > MOST_PAGES:
        raise SystemExit("next/ has %d pages: join or drop some first (at most %d)" % (len(list_), MOST_PAGES))
    to = os.path.join(DIR, version)
    os.makedirs(to)
    for topic, _ in list_:
        shutil.move(os.path.join(DIR, "next", topic + ".json"), os.path.join(to, topic + ".json"))
    with open(os.path.join(to, TITLE_FILE), "w", encoding="utf-8", newline="\n") as f:
        f.write(json.dumps({"title": title}, ensure_ascii=False, indent=1) + "\n")
    for old in versions()[KEEP:]:
        shutil.rmtree(os.path.join(DIR, old))
        print("removed the tour of %s" % old)
    named = {p["shot"] for v in versions() for _, p in pages(v) if "shot" in p}
    for f in sorted(os.listdir(SHOTS)):
        if f.split(".")[0].removesuffix("_phone") not in named:
            os.remove(os.path.join(SHOTS, f))
            print("removed shots/%s" % f)
    print("%s: %d pages" % (version, len(list_)))


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("what", nargs="?", choices=["list", "shot", "release"], default="list")
    ap.add_argument("rest", nargs="*")
    ap.add_argument("--title", default="")
    ap.add_argument("--check", action="store_true")
    args = ap.parse_args(argv)
    if args.check:
        bad = check()
        print("\n".join(bad) if bad else "What's new: all pages fine")
        return 1 if bad else 0
    if args.what == "shot":
        if len(args.rest) not in (2, 6):
            ap.error("shot <screenshot> <name> [x y w h]")
        shot(args.rest[0], args.rest[1], [float(n) for n in args.rest[2:]])
    elif args.what == "release":
        if len(args.rest) != 1 or not args.title:
            ap.error('release <version> --title "..."')
        release(args.rest[0], args.title)
    else:
        for topic, p in pages("next"):
            print("%-20s %s" % (topic, p["title"]))
    return 0


if __name__ == "__main__":
    sys.exit(main())
