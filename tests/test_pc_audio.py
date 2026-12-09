"""The PC music and sounds pack (tools/windows/pc_audio.py): what stays in the Windows build, what goes in
realmsworn-<version>-pc-audio.pck, what is left out, and that the build, the release and the game agree on it."""
import json
import os
import shutil
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools", "windows"))
import pc_audio  # noqa: E402


def _read(path):
    with open(os.path.join(ROOT, path), encoding="utf-8") as f:
        return f.read()


def test_plan_has_no_problems():
    p = pc_audio.plan(ROOT)
    assert pc_audio.check(ROOT, p) == []
    assert p["keep_music"] == ["core"]
    assert len(p["pack"]) > 100


def test_core_music_and_everyday_sounds_stay_in_the_build():
    p = pc_audio.plan(ROOT)
    leaving = set(p["pack"]) | set(p["drop"])
    assert not any(x.startswith("res://assets/music/core/") for x in p["pack"])
    sounds = json.loads(_read("assets/sfx/ai/ai_sfx.json"))["sounds"]
    for name in ("click", "attack", "block", "buy", "level_up"):
        for f in sounds.get(name, []):
            assert "res://assets/sfx/" + f not in leaving, name
    # the CC0 sound files are never packed
    assert all(x.startswith("res://assets/sfx/ai/") for x in p["pack"] if x.startswith("res://assets/sfx/"))


def test_keyword_region_and_champion_sounds_go_in_the_pack():
    p = pc_audio.plan(ROOT)
    pack = set(p["pack"])
    sounds = json.loads(_read("assets/sfx/ai/ai_sfx.json"))["sounds"]
    for name in ("kw:deep", "theme:frostmere"):
        assert sounds.get(name), name
        for f in sounds[name]:
            assert "res://assets/sfx/" + f in pack


def test_retired_tracks_are_in_neither():
    p = pc_audio.plan(ROOT)
    retired = pc_audio.retired_files(ROOT)
    assert len(retired) >= 30
    for r in retired:
        res = "res://assets/music/" + r
        assert res in p["drop"] and res not in p["pack"]
        assert pc_audio.excluded("assets/music/" + r, p["excludes"])


def test_audio_id_follows_the_files():
    p = pc_audio.plan(ROOT)
    a = pc_audio.audio_id(ROOT, p)
    assert a == pc_audio.audio_id(ROOT, p)
    q = dict(p, pack=p["pack"][:-1])
    assert pc_audio.audio_id(ROOT, q) != a


def test_excludes_go_only_into_the_windows_preset():
    tmp = tempfile.mkdtemp()
    try:
        path = os.path.join(tmp, "export_presets.cfg")
        shutil.copy(os.path.join(ROOT, "export_presets.cfg"), path)
        pc_audio.add_excludes(path, ["assets/music/ai/*", "assets/sfx/ai/kw_*"])
        text = open(path).read()
        windows, android = text.split('name="Android"')[0], text.split('name="Android"')[1]
        assert 'docs/*, assets/music/ai/*, assets/sfx/ai/kw_*"' in windows
        assert "assets/sfx/ai/kw_*" not in android
    finally:
        shutil.rmtree(tmp)


def test_manifest_tells_the_game_it_is_the_pc_pack():
    tmp = tempfile.mkdtemp()
    try:
        pck = os.path.join(tmp, "realmsworn-9.9-pc-audio.pck")
        with open(pck, "wb") as fh:
            fh.write(b"pack")
        m = pc_audio.manifest(pck, "id1", "9.9", "https://github.com/coketom101/Realmsworn/releases/download/")
        assert m["file"] == "realmsworn-9.9-pc-audio.pck" and m["bytes"] == 4
        assert m["url"] == "https://github.com/coketom101/Realmsworn/releases/download/v9.9/realmsworn-9.9-pc-audio.pck"
        assert m["sounds"] is True and m["auto_update"] is True and m["music_id"] == "id1"
        music_pack = _read("src/content/music_pack.gd")
        assert 'manifest().get("sounds"' in music_pack and 'manifest().get("auto_update"' in music_pack
    finally:
        shutil.rmtree(tmp)


def test_build_release_and_store_carry_the_pack():
    build = _read("tools/windows/build_windows.sh")
    assert 'APCK="$OUT/realmsworn-${VERSION}-pc-audio.pck"' in build
    assert "make_art_pack.gd" in build and '"list=$WORK/pack_list.txt"' in build
    assert "music_pack.json" in build and "trap restore EXIT" in build
    assert "/music_pack.json" in _read(".gitignore")
    release = _read(".github/workflows/release.yml")
    assert "build/realmsworn-*-pc-audio.pck" in release
    assert "tools/windows/pc_audio.py" in release and "tools/android/make_art_pack.gd > tools/android/make_art_pack.gd" in release
    assert "-pc-audio.pck | ForEach-Object { Copy-Item" in release   # the Store package carries it
    assert "sha256sum realmsworn-* > SHA256SUMS.txt" in release       # and the checksum list covers it
    ci = _read(".github/workflows/build-windows.yml")
    # since 2026-12-09 the PC zip carries every track and sound (AUDIO=inside); the smoke test checks they are there
    assert "AUDIO=${AUDIO:-inside}" in build and "pc_audio.py retired" in build
    assert "SMOKE inside sounds: ok" in ci
    assert "PhonePack.forget(spec())" in _read("src/content/music_pack.gd")   # an old download never covers them
