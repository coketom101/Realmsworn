"""tools/windows/pc_art.py: the Windows build's art folder holds same-size WebP copies of the JPEG pictures."""
import importlib.util
import os

import pytest

PIL = pytest.importorskip("PIL")
from PIL import Image  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def _tool():
    spec = importlib.util.spec_from_file_location("pc_art", os.path.join(ROOT, "tools", "windows", "pc_art.py"))
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


def _noise(w, h):
    import random
    rnd = random.Random(4)
    img = Image.new("RGB", (w, h))
    img.putdata([(rnd.randrange(256), rnd.randrange(120), rnd.randrange(60)) for _ in range(w * h)])
    return img


def _art(tmp_path):
    art = tmp_path / "art"
    (art / "cards").mkdir(parents=True)
    (art / "keywords").mkdir()
    (art / ".gdignore").write_text("")
    (art / "README.txt").write_text("drop-in art")
    _noise(704, 905).save(str(art / "cards" / "base--a.jpg"), quality=90)
    (art / "cards" / "base--broken.jpg").write_text("not a picture")
    Image.new("RGBA", (64, 64), (200, 10, 10, 120)).save(str(art / "keywords" / "base--k.png"))
    (art / "cards" / "LICENSES.md").write_text("credits")
    return art


def test_jpegs_become_same_size_webp(tmp_path):
    art = _art(tmp_path)
    out = tmp_path / "out"
    r = _tool().build(str(art), str(out), jobs=1)
    webp = out / "cards" / "base--a.webp"
    assert webp.exists() and not (out / "cards" / "base--a.jpg").exists()
    with Image.open(str(webp)) as img:
        assert img.format == "WEBP" and img.size == (704, 905), "same pixels, smaller file"
    assert webp.stat().st_size < (art / "cards" / "base--a.jpg").stat().st_size
    assert (out / "cards" / "base--broken.jpg").read_text() == "not a picture", "unreadable files are copied as they are"
    assert (out / "keywords" / "base--k.png").read_bytes() == (art / "keywords" / "base--k.png").read_bytes(), "PNG icons untouched"
    assert (out / "README.txt").exists() and (out / "cards" / "LICENSES.md").exists()
    assert not (out / ".gdignore").exists(), "the game folder's art/ needs no .gdignore"
    assert (art / "cards" / "base--a.jpg").exists(), "the real art folder is never changed"
    assert r["pictures"] == 2 and r["kept"] == 1 and r["after"] < r["before"]


def test_widths_scale_a_kind_down(tmp_path):
    art = _art(tmp_path)
    out = tmp_path / "out"
    _tool().build(str(art), str(out), jobs=1, widths={"cards": 352})
    with Image.open(str(out / "cards" / "base--a.webp")) as img:
        assert img.size == (352, 452)


def test_build_script_uses_it():
    text = open(os.path.join(ROOT, "tools", "windows", "build_windows.sh"), encoding="utf-8").read()
    assert "tools/windows/pc_art.py" in text
    release = open(os.path.join(ROOT, ".github", "workflows", "release.yml"), encoding="utf-8").read()
    assert "tools/windows/pc_art.py" in release, "the release job builds older refs with this workflow's scripts"


def test_pc_zip_carries_sharp_pictures_by_default():
    """2026-12-09, Thomas: the art inside the game, not a 1 GB download; he chose "Sharp" (cards 528 px). PC_ART=copy
    (the git JPEGs, 2.6's download) is still there for a split build."""
    text = open(os.path.join(ROOT, "tools", "windows", "build_windows.sh"), encoding="utf-8").read()
    assert '"${PC_ART:-copy}" = "copy"' in text
    assert "PC_ART=${PC_ART:-webp}" in text
    assert "PC_ART_WIDTHS=${PC_ART_WIDTHS-cards:528,powers:384,relics:384,items:384}" in text
