#!/usr/bin/env python3
"""Make sound effects and music with the ElevenLabs API (ELEVENLABS_API_KEY).

Usage: python tools/audio/elevenlabs_gen.py <jobs.json> [--out DIR] [--cap CREDITS] [--only a,b] [--shard i/n] [--dry]

jobs.json: {"jobs": [{"id": "land_3", "kind": "sfx"|"music", "prompt": "...",
             "seconds": 1.5, "loop": false, "mode": "track"|"loop"|"ambience", "model": "..."}]}

- Skips a job whose output file already exists (re-runs never pay twice).
- Reads the API's character-cost header (the real charge) after every job and appends it to
  /mnt/project-files/audio/spend_log.csv (date, thread, id, kind, seconds, credits, note).
- Stops before a job when the credits used this month would pass --cap.
- Prompts must stay original: no game, studio, composer, artist or franchise names (checked here).
Raw downloads (mp3) go to --out (default /mnt/project-files/audio/elevenlabs/raw/); the game copies are
made later by tools/audio/import_elevenlabs.py (Ogg, trimmed, loudness matched).
"""
import csv, datetime, json, os, re, sys, time, urllib.request, urllib.error

API = "https://api.elevenlabs.io"
LOG = "/mnt/project-files/audio/spend_log.csv"
THREAD = os.environ.get("AUDIO_THREAD", "Add AI sound effects and music")
MUSIC_PER_SECOND = 13.62
# Names that must never steer a prompt toward someone else's work.
BANNED = re.compile(r"\b(riot|runeterra|league of legends|legends of runeterra|path of champions|lor|zelda|"
                    r"final fantasy|warcraft|hearthstone|blizzard|skyrim|diablo|devil may cry|dmc|capcom|zimmer|williams|uematsu|soderqvist|"
                    r"in the style of|soundalike|sounds like)\b", re.I)


def _req(method, path, body=None, query=""):
    key = os.environ.get("ELEVENLABS_API_KEY", "")
    if not key:
        sys.exit("ELEVENLABS_API_KEY is not set")
    data = json.dumps(body).encode() if body is not None else None
    req = urllib.request.Request(API + path + query, data=data, method=method,
                                 headers={"xi-api-key": key, "Content-Type": "application/json"})
    for attempt in range(30):
        try:
            with urllib.request.urlopen(req, timeout=600) as r:
                body = r.read()
                _req.cost = int(r.headers.get("character-cost") or 0)
                return body
        except urllib.error.HTTPError as e:
            msg = e.read()[:400].decode("utf-8", "replace")
            if e.code in (429, 500, 502, 503) and attempt < 29:
                time.sleep(10); continue  # 429: the plan allows two requests at once
            raise SystemExit(f"HTTP {e.code} on {path}: {msg}")
        except (urllib.error.URLError, OSError) as e:
            if attempt < 5:
                time.sleep(5 * (attempt + 1)); continue
            raise


def used_credits():
    d = json.loads(_req("GET", "/v1/user/subscription"))
    return d["character_count"], d["character_limit"]


def log(row):
    os.makedirs(os.path.dirname(LOG), exist_ok=True)
    new = not os.path.exists(LOG)
    with open(LOG, "a", newline="") as f:
        w = csv.writer(f)
        if new:
            w.writerow(["date", "thread", "id", "kind", "seconds", "credits", "used_after", "note"])
        w.writerow(row)


def make(job):
    if job["kind"] == "sfx":
        body = {"text": job["prompt"], "model_id": job.get("model", "eleven_text_to_sound_v2"),
                "prompt_influence": job.get("influence", 0.5), "loop": bool(job.get("loop", False))}
        if job.get("seconds"):
            body["duration_seconds"] = max(0.5, job["seconds"])  # the API's shortest; import trims shorter sounds
        return _req("POST", "/v1/sound-generation", body, "?output_format=mp3_44100_128")
    body = {"prompt": job["prompt"], "model_id": job.get("model", "music_v1"),
            "music_length_ms": int(job["seconds"] * 1000), "force_instrumental": True}
    if job.get("mode"):
        body["generation_mode"] = job["mode"]
    return _req("POST", "/v1/music", body, "?output_format=mp3_44100_128")


def main():
    args = sys.argv[1:]
    jobs = json.load(open(args[0]))["jobs"]
    out = args[args.index("--out") + 1] if "--out" in args else "/mnt/project-files/audio/elevenlabs/raw/"
    cap = int(args[args.index("--cap") + 1]) if "--cap" in args else 120000
    only = set(args[args.index("--only") + 1].split(",")) if "--only" in args else None
    if "--shard" in args:  # --shard i/n: every n-th job from i, so several processes can run side by side
        i, n = map(int, args[args.index("--shard") + 1].split("/"))
        jobs = jobs[i::n]
    for j in jobs:
        if BANNED.search(j["prompt"]):
            sys.exit(f"{j['id']}: prompt names someone else's work: {j['prompt']}")
    os.makedirs(out, exist_ok=True)
    used, limit = used_credits()  # the account total lags a minute or so behind
    print(f"credits used {used} of {limit}; cap {cap}")
    for j in jobs:
        if only and j["id"] not in only:
            continue
        path = os.path.join(out, f"{j['kind']}_{j['id']}.mp3")
        if os.path.exists(path):
            continue
        if "--dry" in args:
            print("would make", path); continue
        if used >= cap:
            sys.exit(f"stopped: {used} credits used, cap {cap}")
        audio = make(j)
        with open(path, "wb") as f:
            f.write(audio)
        cost = _req.cost  # the API's own charge for this call (the account total updates later)
        if not cost and j["kind"] == "music":
            # music sends no cost header: music_v1 measured 1225 credits for 90 s (2026-12-07)
            cost = round(j["seconds"] * MUSIC_PER_SECOND)
        used += cost
        after = used
        log([datetime.date.today().isoformat(), THREAD, j["id"], j["kind"], j.get("seconds", ""), cost, after,
             j.get("note", "") + (" (music cost estimated)" if j["kind"] == "music" else "")])
        print(f"{j['id']}: {len(audio)} bytes, {cost} credits (used {after})")


if __name__ == "__main__":
    main()
