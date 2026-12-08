"""PC pictures as a separate download with small updates (2026-12-08, Thomas chose "Art download + small art
updates"). The Windows zip was about 0.95 GB, 0.83 GB of it pictures, and every in-game update downloaded all of it.

tools/windows/build_windows.sh (ART=split, the default) runs this on the converted art folder (tools/windows/pc_art.py):
    python tools/windows/pc_art_pack.py <built art dir> <out zip> <out dir for the json> <version> <url base> [--keep=keywords]
It moves every picture folder except the kept kinds (keyword icons: battles need them, 5 MB) out of the built art
folder into realmsworn-<version>-pc-art.zip (entries art/<kind>/<file>, STORED: WebP/JPEG/PNG do not compress, and
stored entries are the file's bytes at a fixed place in the zip), then writes for the game (src/content/pc_art.gd):
  pc_art.json        {"art_id", "version", "file", "url", "sha256", "bytes", "count", "picture_bytes"}
  pc_art_index.json  {"art_id", "files": {"<kind>/<file>": [data offset in the zip, size, sha256]}}
A first install downloads the whole zip; an update compares the installed pictures' hashes with the index and
fetches only the new or changed ones as HTTP byte ranges of the same release asset (GitHub's download servers
answer Range requests with 206), so most updates fetch a few MB of pictures instead of 830 MB. The pictures must be
byte-identical from build to build for this (pc_art.py is: same Pillow, same settings; the workflows pin Pillow).
"""
import hashlib
import json
import os
import shutil
import struct
import sys
import zipfile

FIXED_TIME = (2020, 1, 1, 0, 0, 0)   # the same pictures always make the same zip


def _sha(path):
    h = hashlib.sha256()
    with open(path, "rb") as fh:
        for chunk in iter(lambda: fh.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def pack_files(art_dir, keep):
    """The picture files (relative to art_dir, "/"-separated) that go in the download, sorted."""
    out = []
    for kind in sorted(os.listdir(art_dir)):
        path = os.path.join(art_dir, kind)
        if not os.path.isdir(path) or kind in keep:
            continue
        for folder, dirs, files in os.walk(path):
            dirs.sort()
            for f in sorted(files):
                if f.startswith("."):
                    continue
                out.append(os.path.relpath(os.path.join(folder, f), art_dir).replace(os.sep, "/"))
    return out


def data_offsets(zip_path):
    """{entry name: (offset of its data, size)} for a zip of STORED entries."""
    out = {}
    with zipfile.ZipFile(zip_path) as z, open(zip_path, "rb") as fh:
        for info in z.infolist():
            if info.compress_type != zipfile.ZIP_STORED:
                raise ValueError("%s is compressed" % info.filename)
            fh.seek(info.header_offset)
            head = fh.read(30)
            if head[:4] != b"PK\x03\x04":
                raise ValueError("bad local header for %s" % info.filename)
            name_len, extra_len = struct.unpack("<HH", head[26:30])
            out[info.filename] = (info.header_offset + 30 + name_len + extra_len, info.file_size)
    return out


def art_id(files):
    h = hashlib.sha256()
    for rel in sorted(files):
        h.update(("%s\0%s\n" % (rel, files[rel][2])).encode())
    return h.hexdigest()


def build(art_dir, zip_path, keep=("keywords",)):
    """Writes the zip, moves its pictures out of art_dir and returns the index {"art_id", "files"}."""
    files = pack_files(art_dir, set(keep))
    if os.path.exists(zip_path):
        os.remove(zip_path)
    with zipfile.ZipFile(zip_path, "w", zipfile.ZIP_STORED, allowZip64=True) as z:
        for rel in files:
            info = zipfile.ZipInfo("art/" + rel, FIXED_TIME)
            info.compress_type = zipfile.ZIP_STORED
            info.external_attr = 0o644 << 16
            with open(os.path.join(art_dir, rel), "rb") as fh:
                z.writestr(info, fh.read())
    offsets = data_offsets(zip_path)
    index = {}
    for rel in files:
        path = os.path.join(art_dir, rel)
        off, size = offsets["art/" + rel]
        index[rel] = [off, size, _sha(path)]
    # check: the bytes at each offset are the file
    with open(zip_path, "rb") as fh:
        for rel in files[:: max(1, len(files) // 50)]:
            off, size, sha = index[rel]
            fh.seek(off)
            if hashlib.sha256(fh.read(size)).hexdigest() != sha:
                raise ValueError("offset check failed for " + rel)
    for rel in files:
        os.remove(os.path.join(art_dir, rel))
    for kind in sorted(os.listdir(art_dir)):
        path = os.path.join(art_dir, kind)
        if os.path.isdir(path) and kind not in keep:
            shutil.rmtree(path)
    return {"art_id": art_id(index), "files": index}


def manifest(index, zip_path, version, url_base):
    name = os.path.basename(zip_path)
    return {"art_id": index["art_id"], "version": version, "file": name,
            "url": "%s/v%s/%s" % (url_base.rstrip("/"), version, name), "sha256": _sha(zip_path),
            "bytes": os.path.getsize(zip_path), "count": len(index["files"]),
            "picture_bytes": sum(v[1] for v in index["files"].values())}


def main(argv):
    args = [a for a in argv if not a.startswith("--")]
    opts = dict(a[2:].split("=", 1) for a in argv if a.startswith("--") and "=" in a)
    if len(args) != 5:
        print(__doc__)
        return 2
    art_dir, zip_path, json_dir, version, url_base = args
    keep = [k for k in opts.get("keep", "keywords").split(",") if k]
    index = build(art_dir, zip_path, keep)
    m = manifest(index, zip_path, version, url_base)
    with open(os.path.join(json_dir, "pc_art.json"), "w", newline="\n") as fh:
        json.dump(m, fh, indent="\t")
        fh.write("\n")
    with open(os.path.join(json_dir, "pc_art_index.json"), "w", newline="\n") as fh:
        json.dump(index, fh, separators=(",", ":"))
        fh.write("\n")
    print("PC art download: %s, %d pictures (%.1f MB, sha256 %s); kept in the game: %s"
          % (m["file"], m["count"], m["bytes"] / 1e6, m["sha256"][:16], ", ".join(keep)))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
