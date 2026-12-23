"""Android build: the staging step (tools/android/stage_project.py) and the export settings it relies on."""
import configparser
import os
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools", "android"))
import stage_project  # noqa: E402


def _write(path, text="x"):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w") as f:
        f.write(text)


def test_stage_imports_pictures_as_textures(tmp_path):
    # 0.31 packed the pictures as plain "keep" files and phones showed no art; they are textures now.
    proj = tmp_path / "proj"
    _write(str(proj / "project.godot"), "config_version=5\n")
    _write(str(proj / "art" / ".gdignore"), "")
    _write(str(proj / "art" / "README.txt"))
    _write(str(proj / "art" / "cards" / "base--a.jpg"))
    _write(str(proj / "art" / "relics" / "base--b.PNG"))
    _write(str(proj / "content" / "base" / "cards.json"), "{}")
    _write(str(proj / "tests" / "run_tests.gd"))
    _write(str(proj / "tools" / "x.py"))
    _write(str(proj / ".godot" / "cache"))
    stage = tmp_path / "stage"
    _write(str(stage / "old_file"))   # a stale stage is replaced
    n = stage_project.stage(str(stage), str(proj))
    assert n == 2
    assert not (stage / "art" / ".gdignore").exists()
    assert (proj / "art" / ".gdignore").exists(), "the real project is never changed"
    imp = (stage / "art" / "cards" / "base--a.jpg.import").read_text()
    assert 'importer="texture"' in imp and "keep" not in imp
    assert "compress/mode=1" in imp, "painted art is lossy-compressed"
    assert "mipmaps/generate=false" in imp
    assert (stage / "art" / "relics" / "base--b.PNG.import").exists()
    assert not (stage / "art" / "README.txt.import").exists()
    assert (stage / "content" / "base" / "cards.json").exists()
    for gone in ["tests", "tools", ".godot", "old_file"]:
        assert not (stage / gone).exists(), gone



def test_stage_shrinks_pictures_for_phones(tmp_path):
    from PIL import Image
    proj = tmp_path / "proj"
    _write(str(proj / "project.godot"), "config_version=5\n")
    _write(str(proj / "art" / ".gdignore"), "")
    os.makedirs(str(proj / "art" / "cards"))
    os.makedirs(str(proj / "art" / "keywords"))
    Image.new("RGB", (704, 905), (120, 40, 30)).save(str(proj / "art" / "cards" / "base--a.jpg"), quality=95)
    Image.new("RGBA", (128, 128), (0, 0, 0, 0)).save(str(proj / "art" / "keywords" / "base--k.png"))
    _write(str(proj / "art" / "cards" / "base--broken.jpg"), "not a picture")
    imp = proj / "content" / "packs" / "p" / "images" / "x.webp.import"
    _write(str(imp), '[remap]\nimporter="texture"\n[params]\ncompress/mode=0\nprocess/size_limit=0\n')
    stage = tmp_path / "stage"
    n = stage_project.stage(str(stage), str(proj), shrink=True)
    assert n == 3
    small = stage / "art" / "cards" / "base--a.png"
    assert small.exists() and not (stage / "art" / "cards" / "base--a.jpg").exists()
    width = stage_project.MOBILE_WIDTH["cards"]
    assert 300 <= width <= 400, "phone card pictures are about as wide as a phone draws a card (3.0 stretched 184 px ones)"
    assert Image.open(str(small)).size == (width, round(905 * width / 704))
    assert (stage / "art" / "cards" / "base--a.png.import").exists()
    assert (stage / "art" / "keywords" / "base--k.png").exists(), "keyword icons are already small"
    icon = (stage / "art" / "keywords" / "base--k.png.import").read_text()
    assert "compress/mode=0" in icon, "keyword icons stay lossless"
    assert (stage / "art" / "cards" / "base--broken.jpg").exists(), "unreadable files are left alone"
    text = (stage / "content" / "packs" / "p" / "images" / "x.webp.import").read_text()
    assert "compress/mode=1" in text and "process/size_limit=640" in text
    assert (proj / "art" / "cards" / "base--a.jpg").exists(), "the real project is never changed"

def test_stage_writes_the_art_pack_as_plain_webp(tmp_path):
    """Plain WebP art pack (2026-12-11): with --split-art the pack's pictures become plain WebP files at the phone
    width (Pillow, WEBP_METHOD), with no .import file and a .gdignore in their folder; keyword icons stay imported."""
    from PIL import Image
    proj = tmp_path / "proj"
    _write(str(proj / "project.godot"), "config_version=5\n")
    _write(str(proj / "art" / ".gdignore"), "")
    _write(str(proj / "art" / "README.txt"))
    for kind in ["cards", "keywords", "scenes"]:
        os.makedirs(str(proj / "art" / kind))
    Image.new("RGB", (704, 905), (120, 40, 30)).save(str(proj / "art" / "cards" / "base--a.jpg"), quality=95)
    Image.new("RGB", (1600, 900), (20, 40, 130)).save(str(proj / "art" / "scenes" / "s.jpg"), quality=95)
    Image.new("RGBA", (128, 128), (0, 0, 0, 0)).save(str(proj / "art" / "keywords" / "base--k.png"))
    stage = tmp_path / "stage"
    n = stage_project.stage(str(stage), str(proj), shrink=True, plain_art=True)
    assert n == 3
    cards = stage / "art" / "cards"
    assert sorted(os.listdir(str(cards))) == [".gdignore", "base--a.webp"], "one plain WebP file, nothing for Godot"
    width = stage_project.MOBILE_WIDTH["cards"]
    pic = Image.open(str(cards / "base--a.webp"))
    assert pic.format == "WEBP" and pic.size == (width, round(905 * width / 704))
    scene = stage / "art" / "scenes" / "s.webp"
    assert scene.exists() and (stage / "art" / "scenes" / ".gdignore").exists()
    assert Image.open(str(scene)).width == stage_project.MOBILE_WIDTH.get("scenes", 900)
    assert (stage / "art" / "keywords" / "base--k.png.import").exists(), "keyword icons stay in the APK, imported"
    assert not (stage / "art" / "keywords" / ".gdignore").exists()
    assert not (stage / "art" / ".gdignore").exists(), "the art folder itself is still imported (keyword icons)"
    assert (proj / "art" / "cards" / "base--a.jpg").exists(), "the real project is never changed"


def test_champion_pictures_stay_big_on_phones(tmp_path):
    """3.0.1 (Thomas: "why is the art quality bad"): the champion page draws a champion across the screen, so every
    form keeps its full width in the phone art pack."""
    from PIL import Image
    proj = tmp_path / "proj"
    _write(str(proj / "project.godot"), "config_version=5\n")
    _write(str(proj / "content" / "base" / "cards.json"),
           '{"cards": [{"id": "base:hero", "type": "unit", "champion": true}, {"id": "base:grunt", "type": "unit"}]}')
    _write(str(proj / "content" / "packs" / "p" / "cards" / "forms.json"), '{"cards": [{"id": "p:hero_2", "type": "unit", "champion": true}]}')
    os.makedirs(str(proj / "art" / "cards"))
    for stem in ["base--hero", "p--hero_2", "base--grunt"]:
        Image.new("RGB", (704, 905), (120, 40, 30)).save(str(proj / "art" / "cards" / (stem + ".jpg")))
    stage = tmp_path / "stage"
    stage_project.stage(str(stage), str(proj), shrink=True, plain_art=True)
    widths = {s: Image.open(str(stage / "art" / "cards" / (s + ".webp"))).width for s in ["base--hero", "p--hero_2", "base--grunt"]}
    assert widths == {"base--hero": stage_project.CHAMPION_WIDTH, "p--hero_2": stage_project.CHAMPION_WIDTH,
                      "base--grunt": stage_project.MOBILE_WIDTH["cards"]}
    real = stage_project.champion_pictures(ROOT)
    assert "base--veyra" in real and len(real) > 800
    assert all(os.path.exists(os.path.join(ROOT, "art", "cards", s + ".jpg")) for s in real), "every form has a picture"


def test_make_art_pack_packs_plain_pictures():
    text = open(os.path.join(ROOT, "tools", "android", "make_art_pack.gd")).read()
    assert "PLAIN_EXTS" in text and 'files.has(f + ".import")' in text


def _presets():
    cfg = configparser.ConfigParser(strict=False, interpolation=None)
    cfg.read(os.path.join(ROOT, "export_presets.cfg"))
    for section in cfg.sections():
        if cfg.get(section, "platform", fallback="").strip('"') == "Android":
            return cfg, section
    return cfg, None


def test_android_preset():
    cfg, section = _presets()
    assert section is not None, "export_presets.cfg has an Android preset"
    assert cfg.get(section, "name").strip('"') == "Android"
    assert "*.json" in cfg.get(section, "include_filter"), "raw JSON content must be exported"
    excluded = cfg.get(section, "exclude_filter")
    assert "tests/*" in excluded and "tools/*" in excluded
    options = cfg[section + ".options"]
    assert options.get("architectures/arm64-v8a") == "true"
    assert options.get("gradle_build/use_gradle_build") == "false"
    # Only for the optional phone card art download (src/content/art_pack.gd) and in-game updates (src/update/);
    # the game itself needs no connection.
    assert options.get("permissions/internet", "false") == "true", "phones download their card art"


def test_project_settings_for_android():
    text = open(os.path.join(ROOT, "project.godot")).read()
    assert "textures/vram_compression/import_etc2_astc=true" in text, "Android export needs ETC2/ASTC"
    assert "config/quit_on_go_back=false" in text, "the back gesture goes to TouchInput, not quit"
    assert "window/handheld/orientation=4" in text, "landscape on phones and tablets"


def test_build_script_is_executable_shell():
    path = os.path.join(ROOT, "tools", "android", "build_apk.sh")
    assert os.access(path, os.X_OK)
    assert subprocess.run(["bash", "-n", path]).returncode == 0

def test_phone_music_is_mono_and_smaller(tmp_path):
    """stage_project.shrink_music re-encodes assets/music for phones (mono, PHONE_MUSIC_KBPS)."""
    import shutil, subprocess
    if shutil.which("ffmpeg") is None:
        import pytest
        pytest.skip("ffmpeg is not installed")
    src = os.path.join(ROOT, "assets", "music", "core", "battle_normal_a.ogg")
    music = tmp_path / "assets" / "music" / "core"
    music.mkdir(parents=True)
    shutil.copy(src, str(music / "battle_normal_a.ogg"))
    n, before, after = stage_project.shrink_music(str(tmp_path))
    assert n == 1 and after < before * 0.6, (before, after)
    out = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "stream=channels,codec_name", "-of", "csv=p=0",
                          str(music / "battle_normal_a.ogg")], capture_output=True, text=True).stdout.strip()
    assert out == "vorbis,1", out
    assert not list(music.glob("*.phone.ogg"))


def test_phone_sfx_are_smaller(tmp_path):
    """stage_project.shrink_sfx re-encodes the AI sound effects for phones (mono, PHONE_SFX_RATE)."""
    import shutil, subprocess
    if shutil.which("ffmpeg") is None:
        import pytest
        pytest.skip("ffmpeg is not installed")
    sfx = tmp_path / "assets" / "sfx" / "ai"
    sfx.mkdir(parents=True)
    for name in ["victory.ogg", "land_3.ogg"]:
        shutil.copy(os.path.join(ROOT, "assets", "sfx", "ai", name), str(sfx / name))
    n, before, after = stage_project.shrink_sfx(str(tmp_path))
    assert n == 2 and after < before * 0.8, (before, after)
    out = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "stream=channels,sample_rate", "-of", "csv=p=0",
                          str(sfx / "victory.ogg")], capture_output=True, text=True).stdout.strip()
    assert out == "%d,1" % stage_project.PHONE_SFX_RATE, out
    assert not list(sfx.glob("*.phone.ogg"))


def test_split_art_leaves_pictures_out_of_the_apk(tmp_path):
    """Phone art pack (2026-12-06): the staged Android preset excludes every art folder but the keyword icons."""
    import shutil
    proj = tmp_path / "proj"
    _write(str(proj / "project.godot"), "config_version=5\n")
    shutil.copy(os.path.join(ROOT, "export_presets.cfg"), str(proj / "export_presets.cfg"))
    _write(str(proj / "art" / ".gdignore"), "")
    for kind in ["cards", "relics", "keywords"]:
        _write(str(proj / "art" / kind / ("base--%s.jpg" % kind)), kind)
    stage = tmp_path / "stage"
    stage_project.stage(str(stage), str(proj))
    assert stage_project.split_art(str(stage)) == ["cards", "relics"]
    cfg = configparser.ConfigParser(strict=False, interpolation=None)
    cfg.read(str(stage / "export_presets.cfg"))
    for section in cfg.sections():
        name = cfg.get(section, "name", fallback="").strip('"')
        if name == "Android":
            excluded = cfg.get(section, "exclude_filter")
            assert "art/cards/*" in excluded and "art/relics/*" in excluded and "keywords" not in excluded
            assert "tests/*" in excluded, "the old filters stay"
        elif name:
            assert "art/cards" not in cfg.get(section, "exclude_filter", fallback=""), name
    assert "art/cards" not in open(os.path.join(ROOT, "export_presets.cfg")).read(), "the real presets are not changed"


def test_art_id_follows_the_pictures(tmp_path):
    proj = tmp_path / "proj"
    _write(str(proj / "art" / "cards" / "base--a.jpg"), "one")
    _write(str(proj / "art" / "keywords" / "base--k.png"), "icon")
    first = stage_project.art_id(str(proj))
    assert first == stage_project.art_id(str(proj)), "the same art gets the same id"
    _write(str(proj / "art" / "keywords" / "base--k.png"), "another icon")
    assert stage_project.art_id(str(proj)) == first, "keyword icons stay in the APK, so they don't count"
    _write(str(proj / "art" / "cards" / "base--a.jpg"), "two")
    assert stage_project.art_id(str(proj)) != first, "a changed picture changes the id"


def test_art_pack_ships_with_the_release():
    text = open(os.path.join(ROOT, ".github", "workflows", "release.yml")).read()
    assert "realmsworn-${{ inputs.version }}-phone-art.pck" in text
    assert "tools/android/make_art_pack.gd" in text, "the release uses this commit's pack script"
    build = open(os.path.join(ROOT, "tools", "android", "build_apk.sh")).read()
    assert "realmsworn-$VERSION-phone-art.pck" in build and "releases/download" in build
    game = open(os.path.join(ROOT, "src", "content", "art_pack.gd")).read()
    assert 'MANIFEST = "res://art_pack.json"' in game


def test_split_music_keeps_core_in_the_apk(tmp_path):
    """Phone music pack (2026-12-07): the staged Android preset excludes every music folder but core."""
    import shutil
    proj = tmp_path / "proj"
    _write(str(proj / "project.godot"), "config_version=5\n")
    shutil.copy(os.path.join(ROOT, "export_presets.cfg"), str(proj / "export_presets.cfg"))
    for folder in ["core", "ai", "regions"]:
        _write(str(proj / "assets" / "music" / folder / ("%s.ogg" % folder)), folder)
    _write(str(proj / "assets" / "music" / "CREDITS.md"), "credits")
    os.makedirs(str(proj / "assets" / "music" / "empty"))
    stage = tmp_path / "stage"
    stage_project.stage(str(stage), str(proj))
    assert stage_project.split_music(str(stage)) == ["ai", "regions"]
    cfg = configparser.ConfigParser(strict=False, interpolation=None)
    cfg.read(str(stage / "export_presets.cfg"))
    for section in cfg.sections():
        name = cfg.get(section, "name", fallback="").strip('"')
        if name == "Android":
            excluded = cfg.get(section, "exclude_filter")
            assert "assets/music/ai/*" in excluded and "assets/music/regions/*" in excluded
            assert "music/core" not in excluded, "the core tracks stay, so the game is never silent"
            assert "tests/*" in excluded, "the old filters stay"
        elif name:
            assert "assets/music" not in cfg.get(section, "exclude_filter", fallback=""), name
    first = stage_project.music_id(str(proj), str(stage))
    assert first == stage_project.music_id(str(proj), str(stage)), "the same music gets the same id"
    _write(str(proj / "assets" / "music" / "core" / "core.ogg"), "new core")
    assert stage_project.music_id(str(proj), str(stage)) == first, "core tracks are in the APK, so they don't count"
    _write(str(proj / "assets" / "music" / "ai" / "ai.ogg"), "new ai")
    assert stage_project.music_id(str(proj), str(stage)) != first, "a changed track changes the id"


def test_music_pack_ships_with_the_release():
    text = open(os.path.join(ROOT, ".github", "workflows", "release.yml")).read()
    assert "realmsworn-${{ inputs.version }}-phone-music.pck" in text
    ci = open(os.path.join(ROOT, ".github", "workflows", "build-android.yml")).read()
    assert "phone-music.pck" in ci
    build = open(os.path.join(ROOT, "tools", "android", "build_apk.sh")).read()
    assert "realmsworn-$VERSION-phone-music.pck" in build and "--split-music" in build
    assert "make_art_pack.gd\" -- \"$MPCK\" core res://assets/music" in build
    game = open(os.path.join(ROOT, "src", "content", "music_pack.gd")).read()
    assert 'MANIFEST = "res://music_pack.json"' in game
    assert os.path.isdir(os.path.join(ROOT, "assets", "music", "core")), "the core tracks the APK keeps"


def test_android_preset_can_install_updates():
    """The in-game updater (src/update/) hands a downloaded APK to Android's installer: that needs the
    REQUEST_INSTALL_PACKAGES permission (Godot has no checkbox for it, so it is a custom permission)."""
    cfg, section = _presets()
    options = cfg[section + ".options"]
    assert "android.permission.REQUEST_INSTALL_PACKAGES" in options.get("permissions/custom_permissions", "")
    assert options.get("permissions/internet") == "true"

