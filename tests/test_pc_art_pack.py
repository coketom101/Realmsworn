"""The PC card art download (tools/windows/pc_art_pack.py): the zip's stored entries sit at the offsets the index
names (the game fetches changed pictures as byte ranges of it), keyword icons stay in the game, and the build, the
release and the Store package agree on it."""
import hashlib
import json
import os
import sys
import tempfile
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools", "windows"))
import pc_art_pack  # noqa: E402


def _read(path):
    with open(os.path.join(ROOT, path), encoding="utf-8") as f:
        return f.read()


def _art(tmp):
    art = os.path.join(tmp, "art")
    files = {"cards/base--a.webp": b"card a" * 50, "cards/base--b.webp": b"card b",
             "relics/base--r.webp": b"relic", "keywords/base--barrier.png": b"icon", "README.txt": b"readme"}
    for rel, data in files.items():
        path = os.path.join(art, rel)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "wb") as fh:
            fh.write(data)
    return art, files


def test_offsets_point_at_each_picture():
    with tempfile.TemporaryDirectory() as tmp:
        art, files = _art(tmp)
        zpath = os.path.join(tmp, "pc-art.zip")
        index = pc_art_pack.build(art, zpath)
        assert sorted(index["files"]) == ["cards/base--a.webp", "cards/base--b.webp", "relics/base--r.webp"]
        with open(zpath, "rb") as fh:
            blob = fh.read()
        for rel, (off, size, sha) in index["files"].items():
            assert blob[off:off + size] == files[rel]
            assert sha == hashlib.sha256(files[rel]).hexdigest()
        with zipfile.ZipFile(zpath) as z:
            assert all(i.compress_type == zipfile.ZIP_STORED for i in z.infolist())
            assert z.read("art/cards/base--b.webp") == b"card b"
        # keyword icons and the README stay in the game folder; the packed kinds are gone from it
        assert os.path.exists(os.path.join(art, "keywords", "base--barrier.png"))
        assert os.path.exists(os.path.join(art, "README.txt"))
        assert not os.path.exists(os.path.join(art, "cards"))


def test_the_same_pictures_make_the_same_zip_and_id():
    with tempfile.TemporaryDirectory() as tmp:
        ids, shas = [], []
        for n in range(2):
            sub = os.path.join(tmp, str(n))
            art, _ = _art(sub)
            zpath = os.path.join(sub, "pc-art.zip")
            index = pc_art_pack.build(art, zpath)
            ids.append(index["art_id"])
            shas.append(pc_art_pack.manifest(index, zpath, "9.9", "https://x/download")["sha256"])
        assert ids[0] == ids[1] and shas[0] == shas[1]


def test_manifest_names_the_release_file():
    with tempfile.TemporaryDirectory() as tmp:
        art, _ = _art(tmp)
        zpath = os.path.join(tmp, "realmsworn-9.9-pc-art.zip")
        index = pc_art_pack.build(art, zpath)
        m = pc_art_pack.manifest(index, zpath, "9.9", "https://github.com/coketom101/Realmsworn/releases/download/")
        assert m["url"] == "https://github.com/coketom101/Realmsworn/releases/download/v9.9/realmsworn-9.9-pc-art.zip"
        assert m["count"] == 3 and m["bytes"] == os.path.getsize(zpath)
        assert m["art_id"] == index["art_id"]


def test_build_release_and_store_carry_the_art():
    build = _read("tools/windows/build_windows.sh")
    assert "pc_art_pack.py" in build and "pc-art.zip" in build
    assert "pc_art.json pc_art_index.json" in build   # removed again after the export
    rel = _read(".github/workflows/release.yml")
    assert "build/realmsworn-*-pc-art.zip" in rel
    assert "pc_art_pack.py > tools/windows/pc_art_pack.py" in rel
    assert "-Filter *-windows.zip" in rel and "*-pc-art.zip" in rel   # the Store copy gets every picture
    assert "pillow==" in rel
    ci = _read(".github/workflows/build-windows.yml")
    # since 2026-12-09 the zip carries every picture (ART=inside); ART=split still makes the download
    assert "ART=${ART:-inside}" in build
    assert "SMOKE art pictures: ok" in ci and "SMOKE art loads: ok" in ci and "pillow==" in ci
    assert "PcArt.drop_download()" in _read("src/ui/main.gd")   # an older version's download is let go
    ignore = _read(".gitignore")
    assert "/pc_art.json" in ignore and "/pc_art_index.json" in ignore
    # the asset name the game asks for is the one the build writes
    assert "realmsworn-pc-art.zip" in _read("src/content/pc_art.gd")
