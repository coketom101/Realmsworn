"""The beat of every battle and boss track (2026-12-25): the fight's drums and heartbeat (src/ui/drama/fight_layers.gd)
play in time with the music, so the game has to know where its beats are.

Nearly every track was made to a steady tempo, so a beat grid is three numbers. For each track this finds the grid whose
beats meet the most note starts, checks that every part of the track agrees with it, and works out which beat opens the
bar. Written to assets/music/beats.json, {track id: row}:
  "bpm": beats a minute    "at": seconds of the first beat    "bar": beats in a bar    "one": which beat (0..) opens it
  "split": into how many a beat divides (2, or 3 for a rolling triplet feel)
A track whose tempo wanders gets {"free": true}: its drums stay out and its heartbeat keeps its own time.

Usage: python tools/music/beats.py [only=<part of id>]   (needs ffmpeg, numpy and librosa; about a minute for all)
       python tools/music/beats.py --check               (every battle track has a row; needs nothing, runs in the tests)
Run it after adding battle or boss music, or after changing a track's file.
"""
import json
import os
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/music/beats.json"
SR = 22050
HOP = 128
PARTS = 6           # a grid must hold in every sixth of the track
LATE = 0.035        # seconds a part's own best phase may differ from the grid's
PARTS_OK = 0.8      # this share of the parts must agree
SLOW = 85.0         # a slower grid is counted twice as fast when its half beats are played too
LAG = 0.014         # seconds the onset curve peaks after the blow itself (measured with made clicks)

# Tempos settled by hand where two grids fit about as well (this one by the steadier half beats).
FORCE = {"base:music_ai_the_starfall_boss": 149.4}


def tracks():
    """The battle and boss tracks that can play: {id: entry}."""
    all_of = {}
    for f in [ROOT / "content/base/music.json"] + sorted((ROOT / "content/base/music").glob("*.json")):
        for m in json.loads(f.read_text(encoding="utf-8"))["music"]:
            all_of[m["id"]] = m
    gone = {old for m in all_of.values() for old in m.get("replaces", [])}
    fights = {"battle", "boss", "final_boss"}
    return {i: m for i, m in all_of.items() if i not in gone and m.get("loop", True)
            and (fights & set(m.get("slots", [])) or fights & set(m.get("region_slots", [])))}


def _comb(o, fps, bpm, a, b):
    """Mean onset strength on a grid of `bpm` for every phase, over frames a..b: (phases in frames, scores)."""
    import numpy as np
    step = fps * 60.0 / bpm
    phases = np.arange(0.0, step, 1.0)
    first = np.ceil((a - phases) / step)
    n = int((b - a) / step) - 1
    idx = phases[:, None] + (first[:, None] + np.arange(n)[None, :]) * step
    return phases, np.interp(idx, np.arange(len(o)), o).mean(axis=1)


def _split(o, fps, bpm, at):
    """Whether a beat divides in halves or in thirds, by where notes start between two beats."""
    import numpy as np
    step = fps * 60.0 / bpm
    n = np.arange(int((len(o) - at * fps) / step) - 1)
    hit = lambda part: float(np.interp(at * fps + (n + part) * step, np.arange(len(o)), o).mean())
    return 3 if (hit(1 / 3) + hit(2 / 3)) / 2 > 1.3 * max(hit(0.5), 0.05) and hit(2 / 3) > 1.3 * hit(0.5) else 2


def find(path, force=0.0):
    import librosa
    y, _ = librosa.load(str(path), sr=SR, mono=True)
    return grid(y, force)


def grid(y, force=0.0):
    import librosa
    import numpy as np
    from scipy.ndimage import gaussian_filter1d
    fps = SR / HOP
    raw = librosa.onset.onset_strength(y=y, sr=SR, hop_length=HOP, n_fft=1024, aggregate=np.median)
    o = np.minimum(raw / (raw.mean() + 1e-9), 8.0)
    o = gaussian_filter1d(o, 1.5)
    guess = float(np.atleast_1d(librosa.beat.beat_track(onset_envelope=raw, sr=SR, hop_length=HOP, tightness=200)[0])[0])
    span = (0, len(o))
    best = None
    # tempos near the tracker's guess and its doubles and thirds; whole numbers first, then finer round the winner
    cands = set()
    for k in (0.5, 2.0 / 3.0, 0.75, 1.0, 4.0 / 3.0, 1.5, 2.0):
        g = guess * k
        if 58 <= g <= 176:
            cands |= {float(v) for v in range(int(g * 0.95), int(g * 1.05) + 2)}
    if force:
        cands = {force}
    ranked = []
    for bpm in sorted(cands):
        ph, sc = _comb(o, fps, bpm, *span)
        ranked.append((sc.max() / (np.median(sc) + 1e-9) * np.sqrt(sc.max()), bpm))   # it stands out, and it is strong
    ranked.sort(reverse=True)
    for _score, bpm in ranked[:4]:
        fine = np.arange(bpm - 0.5, bpm + 0.5, 0.02)
        tops = [_comb(o, fps, b, *span)[1].max() for b in fine]
        b = float(fine[int(np.argmax(tops))])
        whole = _comb(o, fps, bpm, *span)[1].max()
        if whole >= max(tops) * 0.97:
            b = bpm
        ph, sc = _comb(o, fps, b, *span)
        at = float(ph[int(np.argmax(sc))])
        step = fps * 60.0 / b
        ok = 0
        edges = np.linspace(0, len(o), PARTS + 1).astype(int)
        for p in range(PARTS):
            pp, ps = _comb(o, fps, b, edges[p], edges[p + 1])
            here = np.interp(at, pp, ps)
            d = abs(pp[int(np.argmax(ps))] - at)
            d = min(d, step - d)
            # the part's own best phase is this one, or an off beat that is hardly stronger
            if d <= LATE * fps or here >= ps.max() * 0.8:
                ok += 1
        row = (ok / PARTS, sc.max() / np.median(sc), b, at / fps)
        if best is None or (row[0] >= PARTS_OK) > (best[0] >= PARTS_OK) or (row[0] >= PARTS_OK) == (best[0] >= PARTS_OK) and row[1] > best[1] * 1.15:
            best = row
    share, contrast, bpm, at = best
    if share < PARTS_OK or contrast < 1.25:
        return {"free": True}, best
    split = _split(o, fps, bpm, at)
    if bpm < SLOW and split == 2:
        bpm *= 2.0
        at %= 60.0 / bpm
        split = _split(o, fps, bpm, at)
    # three to a beat may be two to a beat of a tempo half as fast again: the tracker's own ear decides
    for k in (0.75, 1.5, 3.0):
        if split == 3 and abs(guess / (bpm * k) - 1.0) < 0.03:
            bpm *= 1.5
            ph, sc = _comb(o, fps, bpm, *span)
            at = float(ph[int(np.argmax(sc))]) / fps
            split = 2
    # the bar: low drums and changes of harmony fall on its first beat
    mel = librosa.feature.melspectrogram(y=y, sr=SR, hop_length=HOP, n_fft=2048, n_mels=64, fmax=8000)
    low = librosa.onset.onset_strength(S=librosa.power_to_db(mel[:8]), sr=SR, hop_length=HOP)
    chroma = librosa.feature.chroma_stft(y=y, sr=SR, hop_length=HOP, n_fft=4096)
    step = 60.0 / bpm
    beats = np.arange(at, len(y) / SR - step, step)
    fr = (beats * fps).astype(int)
    lows = np.array([low[max(0, f - 6):f + 10].max() for f in fr])
    span_f = int(step * fps)
    ch = np.array([chroma[:, f:f + span_f].mean(axis=1) for f in fr])
    turn = np.array([0.0] + [1.0 - float(np.dot(ch[i], ch[i - 1]) / (np.linalg.norm(ch[i]) * np.linalg.norm(ch[i - 1]) + 1e-9)) for i in range(1, len(ch))])
    z = lambda v: (v - v.mean()) / (v.std() + 1e-9)
    s = z(lows) + z(turn)
    folds = {}
    for bar in (4, 3):
        means = np.array([s[k::bar].mean() for k in range(bar)])
        folds[bar] = (means.max() - np.sort(means)[-2], int(np.argmax(means)))
    bar = 3 if folds[3][0] > folds[4][0] * 1.6 and folds[3][0] > 0.5 else 4
    return {"bpm": round(bpm, 2), "at": round(max(0.0, at - LAG), 3), "split": split, "bar": bar, "one": folds[bar][1]}, best + (folds[bar][0],)


def _job(item):
    os.environ["OMP_NUM_THREADS"] = "1"
    return item[0], find(ROOT / "assets/music" / item[1]["file"], FORCE.get(item[0], 0.0))


def check():
    rows = json.loads(OUT.read_text(encoding="utf-8")) if OUT.exists() else {}
    want = tracks()
    bad = ["%s has no beat row" % i for i in want if i not in rows] + ["%s is no battle track" % i for i in rows if i not in want]
    for i, r in rows.items():
        if not r.get("free") and not (50 <= r.get("bpm", 0) <= 180 and 0 <= r.get("at", -1) <= 60.0 / r["bpm"] + 0.01 and 0 <= r.get("one", -1) < r.get("bar", 0)):
            bad.append("%s: %s" % (i, r))
    return bad


def main():
    if "--check" in sys.argv:
        bad = check()
        print("\n".join(bad) or "every battle track has its beat")
        return 1 if bad else 0
    from multiprocessing import Pool
    only = next((a[5:] for a in sys.argv[1:] if a.startswith("only=")), "")
    want = tracks()
    old = json.loads(OUT.read_text(encoding="utf-8")) if OUT.exists() and only else {}
    rows = {i: r for i, r in old.items() if i in want}
    with Pool(max(1, (os.cpu_count() or 2))) as pool:
        for i, (row, why) in pool.imap(_job, [(i, m) for i, m in want.items() if only in i]):
            rows[i] = row
            print("%-46s %-60s %s" % (i, json.dumps(row), " ".join("%.2f" % float(w) for w in why)), flush=True)
    OUT.write_text("{\n" + ",\n".join('  "%s": %s' % (i, json.dumps(rows[i])) for i in sorted(rows)) + "\n}\n", encoding="utf-8", newline="\n")
    print("%d tracks, %d without a steady beat" % (len(rows), sum(1 for r in rows.values() if r.get("free"))))
    return 0


if __name__ == "__main__":
    sys.exit(main())
