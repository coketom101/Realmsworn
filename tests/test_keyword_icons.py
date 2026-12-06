"""Every keyword (base and every bundled pack) has its own icon (Thomas, 2026-12-06: "is there any icons for keywords
missing"): a symbol in tools/art/keyword_icons.py GLYPHS (base) or tools/art/pack_keyword_icons.py PACK_GLYPHS (packs),
an icon file art/keywords/<pack>--<id>.png, and no two keywords share a symbol or a picture."""
import hashlib
import importlib.util
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def _load(name):
    spec = importlib.util.spec_from_file_location(name, ROOT / "tools" / "art" / (name + ".py"))
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


def _all_keywords():
    out = ["base:" + k["id"] for k in json.loads((ROOT / "content/base/keywords.json").read_text(encoding="utf-8"))["keywords"]]
    out += [kid for kid, _, _ in _load("pack_keyword_icons").pack_keywords()]
    return out


def test_every_keyword_has_a_symbol_and_an_icon():
    base = _load("keyword_icons")
    packs = _load("pack_keyword_icons")
    missing_glyph, missing_file = [], []
    for kid in _all_keywords():
        pack, local = kid.split(":", 1)
        glyph = base.GLYPHS.get(local) if pack == "base" else packs.PACK_GLYPHS.get(kid)
        if not glyph:
            missing_glyph.append(kid)
        if not (ROOT / "art" / "keywords" / (kid.replace(":", "--") + ".png")).exists():
            missing_file.append(kid)
    assert not missing_glyph, "keywords without a symbol: %s" % missing_glyph
    assert not missing_file, "keywords without an icon file: %s" % missing_file


def test_no_two_keywords_share_a_symbol_or_a_picture():
    base = _load("keyword_icons")
    packs = _load("pack_keyword_icons")
    glyphs = list(base.GLYPHS.values()) + list(packs.PACK_GLYPHS.values())
    assert len(glyphs) == len(set(glyphs)), "two keywords share a symbol"
    seen = {}
    for kid in _all_keywords():
        path = ROOT / "art" / "keywords" / (kid.replace(":", "--") + ".png")
        if path.exists():
            h = hashlib.sha256(path.read_bytes()).hexdigest()
            assert h not in seen, "%s and %s have the same icon" % (seen.get(h), kid)
            seen[h] = kid


def test_no_stray_icon_files():
    known = {kid.replace(":", "--") + ".png" for kid in _all_keywords()}
    stray = sorted(p.name for p in (ROOT / "art" / "keywords").glob("*.png") if p.name not in known)
    assert not stray, "icons for keywords that no longer exist: %s" % stray
