"""Copies the game's art/ folder for the Windows build, with the painted pictures stored smaller (2026-12-07,
Thomas: "is there a way to shrink the pc file size"; the 2.3 zip was 1.30 GB, 1.13 GB of it pictures).

Every .jpg/.jpeg picture is saved as a WebP of the same size (pixels) at QUALITY, under the same name with .webp
(ArtFolder reads .webp like .jpg). Sizes stay as they are on purpose: the full card view draws a card picture at
about 680 px wide on a 1080p screen (and wider on 1440p), so the 704 px files are already the size the big view
needs, and smaller files would look softer there. The git pictures are JPEG quality ~85; WebP at QUALITY 80 holds
the same picture in about two thirds of the bytes (SSIM about 0.97 against the JPEG on cards; side by side in the
full card view at 1080p the difference is not visible, tools/windows/README in the PR). A picture whose WebP would
not be smaller keeps its own file. PNG pictures (keyword icons with transparency) and every other file are copied
as they are. The real art/ folder is never changed.

The in-game updater moves the new files over the old game folder and leaves files it does not ship, so the .jpg
files of older builds would stay beside the new .webp files: Updater.drop_replaced_art removes them after an update.

Usage: python tools/windows/pc_art.py <art dir> <out dir> [--quality=N] [--jobs=N] [--max-width=cards:576,powers:400]
Needs Pillow (with WebP, as every Pillow wheel has).
"""
import os
import shutil
import sys

QUALITY = 80
METHOD = 5        # libwebp effort 0-6: 5 is as small as 6 within 2% and about twice as fast
RECODE_EXTS = {".jpg", ".jpeg"}


def recode(job):
    """(src, dst_stem, quality, max width or 0) -> (src, out path, bytes before, bytes after)."""
    src, stem, quality, width = job
    from PIL import Image
    before = os.path.getsize(src)
    out = stem + ".webp"
    resized = False
    try:
        img = Image.open(src)
        img.load()
        if img.mode != "RGB":
            img = img.convert("RGB")
        if width and img.width > width:
            img = img.resize((width, max(1, round(img.height * width / img.width))), Image.LANCZOS)
            resized = True
        img.save(out, "WEBP", quality=quality, method=METHOD)
    except Exception:
        out = None
    if out is None or (not resized and os.path.getsize(out) >= before):
        if out is not None and os.path.exists(out):
            os.remove(out)
        out = stem + os.path.splitext(src)[1]
        shutil.copyfile(src, out)
    return src, out, before, os.path.getsize(out)


def build(art_dir, out_dir, quality=QUALITY, jobs=None, widths=None):
    """Writes the shrunk copy of art_dir into out_dir; widths {kind: px} also scales those kinds down (none by
    default). Returns {"pictures", "before", "after", "kept"}."""
    widths = widths or {}
    jobs_list = []
    for folder, dirs, files in os.walk(art_dir):
        dirs.sort()
        rel = os.path.relpath(folder, art_dir)
        dest = out_dir if rel == "." else os.path.join(out_dir, rel)
        os.makedirs(dest, exist_ok=True)
        for f in sorted(files):
            src = os.path.join(folder, f)
            stem, ext = os.path.splitext(f)
            if rel != "." and ext.lower() in RECODE_EXTS:
                jobs_list.append((src, os.path.join(dest, stem), quality, widths.get(rel.split(os.sep)[0], 0)))
            elif f != ".gdignore":
                shutil.copyfile(src, os.path.join(dest, f))
    if jobs == 1 or len(jobs_list) < 8:
        results = [recode(j) for j in jobs_list]
    else:
        from multiprocessing import Pool
        with Pool(jobs or os.cpu_count()) as pool:
            results = pool.map(recode, jobs_list, chunksize=16)
    return {"pictures": len(results), "before": sum(r[2] for r in results), "after": sum(r[3] for r in results),
            "kept": sum(1 for r in results if not r[1].endswith(".webp"))}


def main(argv):
    args = [a for a in argv if not a.startswith("--")]
    opts = dict(a[2:].split("=", 1) for a in argv if a.startswith("--") and "=" in a)
    if len(args) != 2:
        print(__doc__)
        return 2
    quality = int(opts.get("quality", QUALITY))
    jobs = int(opts["jobs"]) if "jobs" in opts else None
    widths = {k: int(v) for k, v in (p.split(":") for p in opts["max-width"].split(","))} if opts.get("max-width") else {}
    r = build(args[0], args[1], quality, jobs, widths)
    print("PC art: %d pictures, %.1f MB -> %.1f MB (WebP quality %d; %d kept as they were)"
          % (r["pictures"], r["before"] / 1e6, r["after"] / 1e6, quality, r["kept"]))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
