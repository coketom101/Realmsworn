"""Makes the copy of the project that the Android export runs on (tools/android/build_apk.sh calls it).

art/ has a .gdignore so Godot never imports the 400+ pictures (the game reads them as plain files, see
src/content/art_folder.gd). A .gdignore'd folder is also left out of every export. Windows builds ship art/ beside
the .exe, but an APK has no such folder. So the Android build copies the project, takes the .gdignore off the copy's
art/ and gives each picture a texture .import file: Godot imports the pictures as compressed textures (lossy WebP
inside, like the pack pictures) and the game loads them through ResourceLoader at res://art/... (ArtFolder.is_imported).
0.31 packed them as plain "keep" files instead, and phones showed no art at all (2026-12-04), so the APK now uses
the same import path as every other texture in the game. The real project is never changed.

Phones get smaller pictures (shrink=True, the default from the command line): art pictures are scaled down to
MOBILE_WIDTH for their kind and saved as WebP (needs Pillow), and pack images imported by Godot are switched to
lossy compression with a size limit. This took the APK from about 213 MB to well under 100 MB.

Music (2026-12-05, region music batch): phones also get smaller music. Every .ogg under assets/music is re-encoded
as mono Ogg Vorbis at PHONE_MUSIC_KBPS (needs ffmpeg with libvorbis; the build stops without it, because the full
music would push the APK past 100 MB). PHONE_MUSIC=keep in the environment skips it.

Phone art as a separate download (2026-12-06): with --split-art the staged export_presets.cfg leaves every art
folder except the keyword icons (KEEP_IN_APK) out of the Android preset, and art_id() names the phone pictures
(written to <stage>/build_art_id.txt). build_apk.sh then packs them into realmsworn-<version>-phone-art.pck with
tools/android/make_art_pack.gd and writes res://art_pack.json for src/content/art_pack.gd.

Phone music as a separate download (2026-12-07): the ElevenLabs music took the APK to about 93 MB. With --split-music
every music folder except KEEP_MUSIC_IN_APK (core: one track for every moment) is left out of the Android preset
too, and music_id() names the phone music (<stage>/build_music_id.txt). build_apk.sh packs it into
realmsworn-<version>-phone-music.pck (make_art_pack.gd with the music root) and writes res://music_pack.json for
src/content/music_pack.gd.

Plain WebP files in the art pack (2026-12-11): the Void War took the pack to 97.7 MB. A picture in the pack used to be
Godot's import of it (an .import file plus a .ctex texture made by Godot's WebP encoder), which came to about 1.16 x
what the same picture costs as a WebP file, plus 0.5 kB a picture. With --split-art every art kind that goes in the
pack (all but KEEP_IN_APK) is now written as a plain .webp file by Pillow at the same width and quality, with libwebp's
slowest and best search (WEBP_METHOD 6), no .import file, and a .gdignore in its folder so Godot leaves it alone.
make_art_pack.gd packs those files as they are and the game reads them with FileAccess (ArtFolder.load_image, the
same path the PC build's art folder takes; on a phone they also decode on worker threads at once, where an imported
texture first had to be read back on the main thread). Same pictures, same look: 11,926 pictures came to about
77 MB against 97.7. The keyword icons and ART=inside builds keep the import path above.

Usage: python tools/android/stage_project.py <stage dir> [project dir] [--full-art] [--split-art] [--split-music]
"""
import json
import os
import shutil
import sys

SKIP_TOP = {".git", ".godot", "build", "tests", "tools", ".github", "__pycache__", ".pytest_cache"}
PICTURE_EXTS = {".png", ".jpg", ".jpeg", ".webp"}
# Pictures become textures: lossy (WebP inside) for the painted art, lossless for the small keyword icons.
TEXTURE_IMPORT = ('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\n'
                  'compress/mode=%d\ncompress/lossy_quality=%s\nmipmaps/generate=false\nprocess/fix_alpha_border=true\n'
                  'detect_3d/compress_to=0\n')
LOSSLESS_KINDS = {"keywords"}
# Widest picture each art kind needs on a phone. Hand and board cards show card art well under 256 px wide on a phone
# (big previews are a little softer). 0.34: 1494 card pictures at 352 px made a 108 MiB APK; 256 px and quality 0.65
# keep it well under 100 MB. 0.35: the themed AI art (more detail than the museum pictures, plus 360 star power icons)
# brought it back to 98 MB, so cards went to 240 px (the width of a full-art lane card), powers to 176, relics to 256.
# 2.1 (2026-12-07): 83 new champions took the phone art pack from 81 to 121 MB (8,301 pictures). Thomas agreed to
# slightly smaller phone pictures to keep it under 100 MB: cards 224 px, items 240, quality 0.56, and the pack's
# .import files carry only what the game reads (make_art_pack.gd): about 94 MB. The pack's size is close to
# 1.1 x the pictures' WebP size at these settings (Pillow, method 4) + 0.5 kB a picture: work a change out that way
# before building. tools/android/build_apk.sh warns when the pack passes ART_PACK_WARN_MB (100).
# 2.4 (2026-12-08): the Hellbreak pack, five new champions, 514 painted icons and 49 new powers took it to 107 MB
# (9,693 pictures). Cards 208 px and quality 0.50 bring it to about 92 MB (estimate as above). Next levers: powers
# 160, relics 240, items 224 (about 89 MB with the rest of this setting).
# 2.6 (2026-12-09): twenty more champions took it to 102 MB (10,578 pictures). Cards 200, powers 160, relics 240,
# items 224 save about 7 MB (estimate as above): about 95 MB. Next lever: cards 192 (about -4 MB) or quality 0.45.
# 2.6.4 (2026-12-10): 372 big units, 12 items and 16 power icons (+3.8 MB) would take 2.6.3's 97.9 MB to about
# 101.7 MB. Cards 192 save 4.1 MB (all 6,011 card pictures: 59.6 -> 55.5 MB): about 97.6 MB. Next lever: cards 184
# (another -3.3 MB) or quality 0.45; the next art batch must cut first.
# The Void War (2026-12-10): 501 pictures (+3.5 MB) would take 2.6.4's 97.6 MB to about 101.1 MB. Cards 184 save
# about 3.4 MB: the built pack measured 97.7 MB (11,778 pictures). Next lever: quality 0.45 (about -3 MB more).
# Plain WebP pack (2026-12-11): the same widths and quality written as plain WebP files by Pillow with method 6 (see the
# top of this file) measured 77.2 MB for 11,926 pictures (cards 42.5, powers 11.2, regions 5.4, items 4.9, relics 4.4),
# against the 97.7 MB pack of Godot imports. Estimate a change with that: Pillow WebP, method 6, + 0.1 kB a picture.
# 3.0.1 (2026-12-23, Thomas: "why is the art quality bad", then "Sharpen everything", about 290 MB): the pictures had
# been cut to fit one more batch under 100 MB so often that 3.0's champion page drew a 184 px picture 1,322 px wide on
# his phone. The widths are now what a 2400x1080 phone draws (tools/phone_art_sizes.gd measures it): champion forms
# fill a page (CHAMPION_WIDTH), other cards are up to about 400 px wide, power medals about 450, relics about 300.
# Screen pictures are as big as in git. The 100 MB line is gone for this pack (the APK keeps it).
MOBILE_WIDTH = {"cards": 352, "relics": 320, "powers": 256, "items": 256, "adventures": 1152, "backgrounds": 1536,
                "regions": 1152, "region_crests": 256, "pets": 1024,
                "maps": 1536}
CHAMPION_WIDTH = 704           # champion cards, every form: the champion page and level-ups show them across the screen
MOBILE_WIDTH["scenes"] = 960   # story event paintings, page backdrops on phones (tools/art/event_scenes.py)
MOBILE_WIDTH["giants"] = 1280  # twelve paintings behind a giant boss's units (tools/art/giant_art.py)
MOBILE_WIDTH["heists"] = 512   # twelve pieces of loot (tools/art/heist_art.py)
MOBILE_WIDTH["dark"] = 1152    # the world map's places in the Dark, dimmed behind a page or a battle (tools/art/dark_art.py)
MOBILE_WIDTH["keepsakes"] = 672 # strips of three small things, as big as in git (tools/art/keepsake_art.py)
MOBILE_WIDTH["stronghold"] = 1152 # the keep and its three rooms (tools/art/stronghold_art.py)
MOBILE_WIDTH["map_land"] = 2048 # the adventure map's horizons (2910 wide in git); its grounds and sheets of things are smaller and stay as they are (tools/art/map_land.py)
MOBILE_WIDTH["faces"] = 320     # the champions' happy, hurt and worried faces, as big as in git (tools/art/champion_faces.py)
WEBP_QUALITY = 55          # Godot's lossy import quality is WEBP_QUALITY / 100; Pillow's quality for the plain pack files
CHAMPION_QUALITY = 60
# The big screen pictures: few of them, and drawn larger than their own size, so they keep more.
SCREEN_QUALITY = 65
SCREEN_KINDS = {"adventures", "backgrounds", "bounties", "dark", "faces", "giants", "map_land", "maps", "regions", "scenes", "stronghold"}
WEBP_METHOD = 6            # libwebp's effort for the plain pack files (6 = smallest file at the same quality)
PACK_IMAGE_LIMIT = 640
# Art kinds that stay inside the APK when the art is split out (small, and the keyword boxes need them).
KEEP_IN_APK = {"keywords"}


def champion_pictures(project_dir):
    """The file stems ("base--veyra") of every champion card, all forms (card field "champion"), from the content files."""
    out = set()
    for folder, _dirs, files in os.walk(os.path.join(project_dir, "content")):
        for f in files:
            if not f.endswith(".json") or (f != "cards.json" and os.path.basename(folder) != "cards"):
                continue
            with open(os.path.join(folder, f), encoding="utf-8") as fh:
                try:
                    data = json.load(fh)
                except ValueError:
                    continue
            for card in data.get("cards", []) if isinstance(data, dict) else []:
                if card.get("champion"):
                    out.add(str(card.get("id", "")).replace(":", "--"))
    return out


def picture_plan(kind, stem, champions):
    """(widest, quality) of one picture in the phone art pack."""
    if kind == "cards" and stem in champions:
        return CHAMPION_WIDTH, CHAMPION_QUALITY
    return MOBILE_WIDTH.get(kind), SCREEN_QUALITY if kind in SCREEN_KINDS else WEBP_QUALITY


def import_text(kind):
    lossless = kind in LOSSLESS_KINDS
    return TEXTURE_IMPORT % (0 if lossless else 1, "0.7" if lossless else str(WEBP_QUALITY / 100))


def shrink_picture(path, width):
    """Rewrites a picture as a PNG no wider than `width` (Godot's import then compresses it once, so it is not
    made lossy twice); returns the new path (the old file is removed), or the old path when it cannot be read."""
    from PIL import Image
    try:
        img = Image.open(path)
        img.load()
    except Exception:
        return path
    if img.mode not in ("RGB", "RGBA"):
        img = img.convert("RGBA" if "A" in img.getbands() else "RGB")
    if img.width > width:
        img = img.resize((width, max(1, round(img.height * width / img.width))), Image.LANCZOS)
    out = os.path.splitext(path)[0] + ".png"
    img.save(out, "PNG", compress_level=1)
    if out != path:
        os.remove(path)
    return out


def webp_picture(path, width=None, quality=WEBP_QUALITY):
    """Rewrites a picture as a plain lossy WebP file (`quality`, WEBP_METHOD), no wider than `width` when one is
    given; returns the new path (the old file is removed), or the old path when it cannot be read. For the art pack,
    which holds the files as they are (see the top of this file)."""
    from PIL import Image
    try:
        img = Image.open(path)
        img.load()
    except Exception:
        return path
    if img.mode not in ("RGB", "RGBA"):
        img = img.convert("RGBA" if "A" in img.getbands() else "RGB")
    if width and img.width > width:
        img = img.resize((width, max(1, round(img.height * width / img.width))), Image.LANCZOS)
    out = os.path.splitext(path)[0] + ".webp"
    tmp = out + ".tmp"
    img.save(tmp, "WEBP", quality=quality, method=WEBP_METHOD)
    if os.path.exists(path):
        os.remove(path)
    os.replace(tmp, out)
    return out


def _webp_job(job):
    return webp_picture(*job)


def shrink_pack_imports(stage_dir):
    """Pack images are Godot imports (lossless by default): make them lossy WebP with a size limit."""
    count = 0
    packs = os.path.join(stage_dir, "content", "packs")
    for folder, _dirs, files in os.walk(packs):
        for f in files:
            if not f.endswith(".import"):
                continue
            p = os.path.join(folder, f)
            with open(p) as fh:
                text = fh.read()
            if 'importer="texture"' not in text:
                continue
            text = text.replace("compress/mode=0", "compress/mode=1").replace("process/size_limit=0", "process/size_limit=%d" % PACK_IMAGE_LIMIT)
            with open(p, "w", newline="\n") as fh:
                fh.write(text)
            count += 1
    return count

# Mono 32 kbps Vorbis: about 4 kB a second, against about 8 kB for the stereo quality 0-1 files in the repository.
# (Lower settings save almost nothing: libvorbis at 44.1 kHz will not go under about 32 kbps, 2026-12-07.)
PHONE_MUSIC_KBPS = 32


def drop_replaced_music(stage_dir):
    """Leaves out the music tracks another track "replaces" (the CC0 region tracks the ElevenLabs music of 2026-12-07
    took over): their entries go from the staged music lists and their files from assets/music. Returns (tracks, bytes)."""
    lists = [os.path.join(stage_dir, "content", "base", "music.json")]
    folder = os.path.join(stage_dir, "content", "base", "music")
    if os.path.isdir(folder):
        lists += [os.path.join(folder, f) for f in sorted(os.listdir(folder)) if f.endswith(".json")]
    lists = [f for f in lists if os.path.exists(f)]
    data = {}
    for f in lists:
        with open(f, encoding="utf-8") as fh:
            data[f] = json.load(fh)
    gone = set()
    for d in data.values():
        for t in d.get("music", []):
            gone.update(t.get("replaces", []))
    count, freed = 0, 0
    for f, d in data.items():
        keep = []
        for t in d.get("music", []):
            if t.get("id") not in gone:
                keep.append(t)
                continue
            path = os.path.join(stage_dir, "assets", "music", t.get("file", ""))
            for p in (path, path + ".import"):
                if t.get("file") and os.path.exists(p):
                    freed += os.path.getsize(p)
                    os.remove(p)
            count += 1
        if len(keep) != len(d.get("music", [])):
            d["music"] = keep
            with open(f, "w", encoding="utf-8", newline="\n") as fh:
                json.dump(d, fh, indent=1)
                fh.write("\n")
    return count, freed


def shrink_music(stage_dir):
    """Re-encodes every .ogg under assets/music as mono PHONE_MUSIC_KBPS Vorbis (same names, so the .import files
    and music.json still match). Returns (files, bytes before, bytes after)."""
    music = os.path.join(stage_dir, "assets", "music")
    if os.environ.get("PHONE_MUSIC", "") == "keep" or not os.path.isdir(music):
        return 0, 0, 0
    ffmpeg = shutil.which("ffmpeg")
    if ffmpeg is None:
        sys.exit("stage_project.py: ffmpeg is needed to make the phone copies of the music "
                 "(install it, or set PHONE_MUSIC=keep for a bigger APK)")
    import subprocess
    count, before, after = 0, 0, 0
    for folder, _dirs, files in os.walk(music):
        for f in sorted(files):
            if not f.endswith(".ogg"):
                continue
            path = os.path.join(folder, f)
            tmp = path + ".phone.ogg"
            subprocess.run([ffmpeg, "-v", "error", "-y", "-i", path, "-vn", "-ac", "1", "-ar", "44100",
                            "-c:a", "libvorbis", "-b:a", "%dk" % PHONE_MUSIC_KBPS, tmp], check=True)
            before += os.path.getsize(path)
            after += os.path.getsize(tmp)
            os.replace(tmp, path)
            count += 1
    return count, before, after


# AI sound effects (assets/sfx/ai, 2026-12-07): mono 70 kbps at 44.1 kHz in the repository (8.3 MB). Phones get
# 40 kbps at 32 kHz (about 5.5 MB; 24 kbps at 22 kHz would save only 0.6 MB more and dulls the highs).
PHONE_SFX_KBPS = 40
PHONE_SFX_RATE = 32000


def shrink_sfx(stage_dir):
    """Re-encodes the AI sound effects (assets/sfx/ai/*.ogg) for phones, same names so the .import files and
    ai_sfx.json still match. The small CC0 files are left alone. Returns (files, bytes before, bytes after)."""
    sfx = os.path.join(stage_dir, "assets", "sfx", "ai")
    if os.environ.get("PHONE_MUSIC", "") == "keep" or not os.path.isdir(sfx):
        return 0, 0, 0
    ffmpeg = shutil.which("ffmpeg")
    if ffmpeg is None:
        sys.exit("stage_project.py: ffmpeg is needed to make the phone copies of the sound effects "
                 "(install it, or set PHONE_MUSIC=keep for a bigger APK)")
    import subprocess
    count, before, after = 0, 0, 0
    for f in sorted(os.listdir(sfx)):
        if not f.endswith(".ogg"):
            continue
        path = os.path.join(sfx, f)
        tmp = path + ".phone.ogg"
        subprocess.run([ffmpeg, "-v", "error", "-y", "-i", path, "-vn", "-ac", "1", "-ar", str(PHONE_SFX_RATE),
                        "-c:a", "libvorbis", "-b:a", "%dk" % PHONE_SFX_KBPS, tmp], check=True)
        before += os.path.getsize(path)
        after += os.path.getsize(tmp)
        os.replace(tmp, path)
        count += 1
    return count, before, after


def art_id(project_dir):
    """A name for the phone pictures: changes when an art file, the phone sizes or the import settings change
    (the same art built twice gets the same id, so phones don't download it again after an update)."""
    import hashlib
    h = hashlib.sha256()
    champions = sorted(champion_pictures(os.path.abspath(project_dir)))
    h.update(repr((champions, CHAMPION_WIDTH, CHAMPION_QUALITY, SCREEN_QUALITY, sorted(SCREEN_KINDS))).encode())
    h.update(repr((sorted(MOBILE_WIDTH.items()), WEBP_QUALITY, TEXTURE_IMPORT, sorted(LOSSLESS_KINDS),
                   sorted(KEEP_IN_APK), "plain webp", WEBP_METHOD)).encode())
    art = os.path.join(os.path.abspath(project_dir), "art")
    for folder, dirs, files in os.walk(art):
        dirs.sort()
        kind = os.path.basename(folder)
        if kind in KEEP_IN_APK:
            continue
        for f in sorted(files):
            if os.path.splitext(f)[1].lower() not in PICTURE_EXTS:
                continue
            path = os.path.join(folder, f)
            h.update(os.path.relpath(path, art).replace(os.sep, "/").encode() + b"\0")
            with open(path, "rb") as fh:
                h.update(hashlib.sha256(fh.read()).digest())
    return h.hexdigest()


def split_art(stage_dir):
    """Leaves the art folders (except KEEP_IN_APK) out of the staged Android preset. Returns the kinds left out."""
    art = os.path.join(stage_dir, "art")
    kinds = sorted(d for d in os.listdir(art) if os.path.isdir(os.path.join(art, d)) and d not in KEEP_IN_APK) \
        if os.path.isdir(art) else []
    exclude_from_android(stage_dir, ["art/%s/*" % k for k in kinds])
    return kinds


# Music folders that stay inside the APK when the music is split out: core has one track for each moment (menu,
# map, battle, boss, final boss, victory, defeat, shop, healer; about 4 MB on a phone), so the game is never silent.
KEEP_MUSIC_IN_APK = {"core"}


def music_folders(stage_dir):
    """The staged music folders that go in the music pack."""
    music = os.path.join(stage_dir, "assets", "music")
    if not os.path.isdir(music):
        return []
    return sorted(d for d in os.listdir(music) if os.path.isdir(os.path.join(music, d)) and d not in KEEP_MUSIC_IN_APK
                  and any(f.endswith(".ogg") for f in os.listdir(os.path.join(music, d))))


def split_music(stage_dir):
    """Leaves the music folders (except KEEP_MUSIC_IN_APK) out of the staged Android preset. Returns them."""
    folders = music_folders(stage_dir)
    if folders:
        exclude_from_android(stage_dir, ["assets/music/%s/*" % d for d in folders])
    return folders


def music_id(project_dir, stage_dir):
    """A name for the phone music: changes when a packed track's source file, the set of packed tracks or the phone
    encoding changes. Hashes the project's own files (the phone copies are re-encoded at every build, and Ogg
    streams get random serial numbers, so their bytes differ from build to build)."""
    import hashlib
    h = hashlib.sha256()
    h.update(repr((PHONE_MUSIC_KBPS, os.environ.get("PHONE_MUSIC", ""), sorted(KEEP_MUSIC_IN_APK))).encode())
    staged = os.path.join(os.path.abspath(stage_dir), "assets", "music")
    source = os.path.join(os.path.abspath(project_dir), "assets", "music")
    for folder in music_folders(stage_dir):
        for f in sorted(os.listdir(os.path.join(staged, folder))):
            if not f.endswith(".ogg"):
                continue
            h.update(("%s/%s" % (folder, f)).encode() + b"\0")
            with open(os.path.join(source, folder, f), "rb") as fh:
                h.update(hashlib.sha256(fh.read()).digest())
    return h.hexdigest()


def exclude_from_android(stage_dir, patterns):
    """Adds patterns to the staged Android preset's exclude_filter."""
    import re
    if not patterns:
        return
    path = os.path.join(stage_dir, "export_presets.cfg")
    with open(path) as fh:
        text = fh.read()
    blocks = re.split(r"(?m)^(?=\[preset\.\d+\]\s*$)", text)
    done = False
    for i, block in enumerate(blocks):
        if not re.search(r'(?m)^name="Android"\s*$', block):
            continue
        extra = ", ".join(patterns)
        def add(m):
            old = m.group(1)
            return 'exclude_filter="%s"' % (old + (", " if old else "") + extra)
        blocks[i], n = re.subn(r'(?m)^exclude_filter="(.*)"$', add, block, count=1)
        done = n == 1
    if not done:
        sys.exit("stage_project.py: no Android preset with an exclude_filter in export_presets.cfg")
    with open(path, "w", newline="\n") as fh:
        fh.write("".join(blocks))


def stage(stage_dir, project_dir, shrink=False, plain_art=False):
    """Copies the project to stage_dir and readies its art (see the top of this file). plain_art (--split-art): the
    kinds that go in the art pack become plain WebP files with a .gdignore instead of imported textures."""
    project_dir = os.path.abspath(project_dir)
    stage_dir = os.path.abspath(stage_dir)
    if os.path.exists(stage_dir):
        shutil.rmtree(stage_dir)
    os.makedirs(stage_dir)
    for name in sorted(os.listdir(project_dir)):
        if name in SKIP_TOP:
            continue
        src = os.path.join(project_dir, name)
        dst = os.path.join(stage_dir, name)
        if os.path.isdir(src):
            shutil.copytree(src, dst, ignore=shutil.ignore_patterns("__pycache__"))
        else:
            shutil.copy2(src, dst)
    art = os.path.join(stage_dir, "art")
    pictures = 0
    if os.path.isdir(art):
        gdignore = os.path.join(art, ".gdignore")
        if os.path.exists(gdignore):
            os.remove(gdignore)
        champions = champion_pictures(stage_dir)
        plain = []   # (path, width, quality) of pictures that become plain WebP files
        for folder, _dirs, files in os.walk(art):
            kind = os.path.basename(folder)
            if plain_art and folder != art and kind not in KEEP_IN_APK:
                for f in sorted(files):
                    if os.path.splitext(f)[1].lower() in PICTURE_EXTS:
                        width, quality = picture_plan(kind, os.path.splitext(f)[0], champions)
                        plain.append((os.path.join(folder, f), width if shrink else None, quality))
                with open(os.path.join(folder, ".gdignore"), "w") as out:
                    out.write("")
                continue
            for f in sorted(files):
                if shrink and kind in MOBILE_WIDTH and os.path.splitext(f)[1].lower() in PICTURE_EXTS:
                    f = os.path.basename(shrink_picture(os.path.join(folder, f), picture_plan(kind, os.path.splitext(f)[0], champions)[0]))
                if os.path.splitext(f)[1].lower() in PICTURE_EXTS:
                    with open(os.path.join(folder, f + ".import"), "w", newline="\n") as out:
                        out.write(import_text(kind))
                    pictures += 1
        if plain:
            from multiprocessing import Pool
            with Pool(min(len(plain), os.cpu_count() or 1)) as pool:
                pool.map(_webp_job, plain, chunksize=16)
            pictures += len(plain)
    if shrink:
        shrink_pack_imports(stage_dir)
        gone, freed = drop_replaced_music(stage_dir)
        if gone:
            print("Phone music: left out %d replaced tracks (%.1f MB)" % (gone, freed / 1e6))
        n, before, after = shrink_music(stage_dir)
        if n:
            print("Phone music: %d tracks, %.1f MB -> %.1f MB" % (n, before / 1e6, after / 1e6))
        n, before, after = shrink_sfx(stage_dir)
        if n:
            print("Phone sound effects: %d files, %.1f MB -> %.1f MB" % (n, before / 1e6, after / 1e6))
    return pictures


if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    project = args[1] if len(args) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
    n = stage(args[0], project, shrink="--full-art" not in sys.argv, plain_art="--split-art" in sys.argv)
    print("Staged the project in %s (%d pictures%s)" % (args[0], n,
          ", the art pack's as plain WebP files" if "--split-art" in sys.argv else " imported as textures"))
    if "--split-art" in sys.argv:
        kinds = split_art(args[0])
        with open(os.path.join(args[0], "build_art_id.txt"), "w") as fh:
            fh.write(art_id(project))
        print("Art left out of the APK for the art pack: %s" % ", ".join(kinds))
    if "--split-music" in sys.argv:
        folders = split_music(args[0])
        with open(os.path.join(args[0], "build_music_id.txt"), "w") as fh:
            fh.write(music_id(project, args[0]))
        print("Music left out of the APK for the music pack: %s" % ", ".join(folders))
