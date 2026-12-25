#!/usr/bin/env python3
"""Champion faces: how each champion looks when it is happy, hurt and worried (Thomas, 2026-12-25). The hero panel of a
battle cuts to them (src/ui/drama/faces.gd).

    python tools/art/champion_faces.py --make --cap 45 [--only base:kael,beyond:koharu] [--redo]
    python tools/art/champion_faces.py --cut [--only ...]       # sheets -> art/faces/<card>_<happy|hurt|worried>.webp

One OpenAI edit of the champion's own painting gives a sheet with all three faces side by side, so they match each other
and cost a third of three pictures. Sheets go to SHEETS (shared project folder), every answer's cost to LEDGER, and the
run stops before the ledger passes --cap dollars.
"""
import argparse
import base64
import concurrent.futures
import glob
import io
import json
import os
import sys
import threading
import time
import urllib.error
import urllib.request
import uuid

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import generate_art as G  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SHEETS = "/mnt/project-files/art/faces/sheets"
LEDGER = "/mnt/project-files/art/openai_run/faces_ledger.jsonl"
OUT = os.path.join(ROOT, "art", "faces")
MOODS = ["happy", "hurt", "worried"]
SIZE = (320, 440)           # a face as the game keeps it: a hero panel on a 1080p phone is about 290 wide
QUALITY = 70
PRICE_OUT, PRICE_IMAGE_IN, PRICE_TEXT_IN = 30.0, 8.0, 5.0   # dollars a million tokens (gpt-image-2.6-flare, December 2026)
WORST = 0.07                # what one sheet in flight is counted as
LOCK = threading.Lock()

PROMPT = (
    "Expression sheet of the ONE character in the reference painting. Three tall panels side by side, each exactly one "
    "third of the picture's width, meeting edge to edge with no borders, gaps or frames. Every panel is a tight "
    "head-and-shoulders close-up of this same character, the head large and centred in its panel, the eyes about a third "
    "of the way down, the same size in all three. Keep everything that makes the character who they are exactly as in "
    "the reference: face, age, skin, hair, beard, headwear, mask, horns, markings, clothing, colours, the lighting, the "
    "background's mood and the way it is painted. Only the expression and the tilt of the head change. "
    "LEFT panel: triumphant and delighted, a broad confident grin, eyes bright, chin up. "
    "MIDDLE panel: just struck a hard blow, wincing in pain, eyes squeezed shut, teeth clenched, head thrown to one side. "
    "RIGHT panel: badly worried, eyes wide, brows raised and drawn together, mouth slightly open, a bead of sweat, "
    "shrinking back a little. Make each expression strong and readable at a very small size. If the character is a "
    "creature, a machine, or its face is hidden, keep it so and show the same three moods through its eyes or their glow, "
    "its jaw, its ears or horns, its posture and the tilt of its head. No blood, no text, no letters, no labels.")

# The service sometimes takes a character that is being hurt amiss: then the same sheet is asked for in calmer words.
CALM = PROMPT.replace("just struck a hard blow, wincing in pain, eyes squeezed shut, teeth clenched, head thrown to one side",
                      "a comic grimace as if biting into a lemon, eyes squeezed shut, teeth gritted, head tilted to one side").replace(
                      "No blood, no text", "No text")

# Paintings where the champion is not the plain choice of face (a dragon with people in front of it, a figure and the one
# who kneels to it): who the sheet is of, in words. A new champion needs a row only when its sheet shows somebody else.
BEAST = " It is an animal head with a long snout and jaws, NOT a human face: no person appears in any panel."
WHO = {
    "astra_elight:halvard_3": "the old white-bearded knight, a black eye patch over ONE eye, the other eye bare, no glasses",
    "astra_torment:dreadmaw_3": "the huge horned shadow beast with the long toothed maw in the sky." + BEAST,
    "beyond:aunee": "the tall glowing white being with the smooth pale head and the crown of light, not the kneeling man",
    "beyond:edmund_3": "the howling werewolf in the torn coat, a dark grey wolf's head." + BEAST,
    "beyond:glimmerscale_2": "the golden dragon." + BEAST,
    "beyond:glimmerscale_3": "the golden dragon." + BEAST,
    "beyond:oxx": "the vast dark ray-like star creature in the sky with the glowing orange slit, not the hooded people under it. "
                  "It has no human face and wears no armour",
    "beyond:tavi_2": "the blue feathered dragon." + BEAST,
    "beyond:tavi_3": "the blue feathered dragon." + BEAST,
    "beyond:thorvaxis": "the colossal grey stone-scaled dragon that looks like a mountain." + BEAST,
    "beyond:thorvaxis_2": "the colossal grey stone-scaled dragon that looks like a mountain." + BEAST,
    "beyond:thorvaxis_3": "the colossal grey stone-scaled dragon that looks like a mountain." + BEAST,
    "beyond:ulshen": "the tall pale alien scholar in the black robe, with the smooth long white head and dark eyes, not the kneeling man",
    "beyond:uvvu": "the mountain-sized worm: an enormous round maw full of teeth with a glowing blue lure on a stalk above it." + BEAST,
    "beyond:uvvu_2": "the mountain-sized worm: an enormous round maw full of teeth with a glowing blue lure on a stalk above it." + BEAST,
    "beyond:uvvu_3": "the mountain-sized worm: an enormous round maw full of teeth with a glowing blue lure on a stalk above it." + BEAST,
    "beyond:vashka_2": "the red dragon." + BEAST,
    "beyond:vashka_3": "the red dragon." + BEAST,
    "beyond:velorrun": "the slender being made of black starry night with a thin glowing outline: a clear smooth head on a neck, two glowing "
                       "eyes and a glowing line of a mouth on the HEAD, none on the chest",
    "beyond:vyrrith_3": "the white dragon with the long whiskers." + BEAST,
    "beyond:warden_2": "the big black and yellow armoured robot with one round red eye in its dome head, a machine with no human face",
    "expansion1:wendell": "the big gentle farmer under the straw hat, a human man with a kind broad face and a short brown beard",
    "expansion1:wendell_2": "the big gentle farmer under the straw hat, a human man in his forties with a kind broad face and a short brown beard",
    "forgotten:megabuild": "the huge homemade robot of cardboard, scrap metal and tape, its boxy head with two lamp eyes and a hatch for a "
                           "mouth, not the boys in it",
}


def prompt_of(card):
    return PROMPT + (" The character to paint is " + WHO[card].rstrip(".") + "." if card in WHO else "")


def cards():
    """Every champion card: the one you play and all it levels into, with its masks, stances and trials."""
    out = []
    for path in glob.glob(os.path.join(ROOT, "content", "**", "*.json"), recursive=True):
        if os.path.basename(path) == "cards.json" or os.path.basename(os.path.dirname(path)) == "cards":
            with open(path, encoding="utf-8") as f:
                out += [c["id"] for c in json.load(f).get("cards", []) if c.get("champion")]
    return sorted(set(out))


def name_of(card):
    return card.replace(":", "--")


def painting(card):
    """The champion's painting, the sharpest copy there is."""
    for folder in ["/mnt/project-files/art/generated/cards", os.path.join(ROOT, "art", "cards")]:
        for ext in [".jpg", ".png"]:
            path = os.path.join(folder, name_of(card) + ext)
            if os.path.exists(path):
                return path
    return ""


def ledger():
    if not os.path.exists(LEDGER):
        return []
    with open(LEDGER, encoding="utf-8") as f:
        return [json.loads(line) for line in f if line.strip()]


def cost_of(usage):
    parts = usage.get("input_tokens_details", {})
    image = parts.get("image_tokens", usage.get("input_tokens", 0))
    return (usage.get("output_tokens", 0) * PRICE_OUT + image * PRICE_IMAGE_IN + parts.get("text_tokens", 0) * PRICE_TEXT_IN) / 1e6


def edit(card, key, quality, calm=False):
    from PIL import Image
    prompt = prompt_of(card)
    if calm:
        prompt = prompt.replace(PROMPT, CALM)
    im = Image.open(painting(card)).convert("RGB")
    im.thumbnail((1024, 1024), Image.LANCZOS)
    data = io.BytesIO()
    im.save(data, "PNG")
    mark = uuid.uuid4().hex
    body = b""
    for k, v in {"model": G.OPENAI_MODEL, "prompt": prompt, "size": "1536x1024", "quality": quality,
                 "output_format": "jpeg", "output_compression": "92"}.items():
        body += ("--%s\r\nContent-Disposition: form-data; name=\"%s\"\r\n\r\n%s\r\n" % (mark, k, v)).encode()
    body += ("--%s\r\nContent-Disposition: form-data; name=\"image\"; filename=\"champion.png\"\r\nContent-Type: image/png\r\n\r\n"
             % mark).encode() + data.getvalue() + ("\r\n--%s--\r\n" % mark).encode()
    delay = 8.0
    for attempt in range(6):
        req = urllib.request.Request("https://api.openai.com/v1/images/edits", data=body, headers={
            "Authorization": "Bearer " + key, "Content-Type": "multipart/form-data; boundary=" + mark})
        try:
            with urllib.request.urlopen(req, timeout=600) as r:
                ans = json.loads(r.read())
            return base64.b64decode(ans["data"][0]["b64_json"]), ans.get("usage", {})
        except urllib.error.HTTPError as e:
            code, msg = G._error_text(e)
            if code == "moderation_blocked" and not calm:
                return edit(card, key, quality, True)
            if e.code in (401, 402, 403) or code in ("insufficient_quota", "billing_hard_limit_reached", "credit_balance_exhausted"):
                raise G.Stop("HTTP %d %s: %s" % (e.code, code, msg))
            if e.code not in (429, 500, 502, 503, 504) or attempt == 5:
                raise RuntimeError("HTTP %d %s: %s" % (e.code, code, msg))
        except (urllib.error.URLError, TimeoutError, ConnectionError) as e:
            if attempt == 5:
                raise RuntimeError(str(e))
        time.sleep(delay)
        delay *= 1.8


def make(ids, cap, quality, jobs, redo):
    key = os.environ.get("OPENAI_API_KEY") or os.environ.get("OPENAI_API_Key") or ""
    if not key:
        sys.exit("no OPENAI_API_KEY")
    os.makedirs(SHEETS, exist_ok=True)
    state = {"spent": sum(r["cost"] for r in ledger()), "flying": 0, "stop": "", "made": 0, "failed": []}
    todo = [c for c in ids if redo or not os.path.exists(os.path.join(SHEETS, name_of(c) + ".jpg"))]
    print("%d sheets to paint, $%.2f spent so far, cap $%.2f" % (len(todo), state["spent"], cap), flush=True)

    def work(card):
        with LOCK:
            if state["stop"]:
                return
            if state["spent"] + (state["flying"] + 1) * WORST > cap:
                state["stop"] = "the cap"
                return
            state["flying"] += 1
        row = {"t": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()), "category": "faces", "id": card, "quality": quality,
               "size": "1536x1024", "model": G.OPENAI_MODEL, "ok": False, "cost": 0.0}
        try:
            data, usage = edit(card, key, quality)
            path = os.path.join(SHEETS, name_of(card) + ".jpg")
            with open(path, "wb") as f:
                f.write(data)
            row.update(ok=True, usage=usage, cost=cost_of(usage), file=path)
        except G.Stop as e:
            row["error"] = str(e)
            state["stop"] = str(e)
        except Exception as e:  # noqa: BLE001 - one bad picture must not end the batch
            row["error"] = str(e)[:400]
        with LOCK:
            state["flying"] -= 1
            state["spent"] += row["cost"]
            with open(LEDGER, "a", encoding="utf-8") as f:
                f.write(json.dumps(row) + "\n")
            if row["ok"]:
                state["made"] += 1
            else:
                state["failed"].append(card)
            print("  %s %s $%.4f, total $%.2f %s" % ("ok" if row["ok"] else "FAILED", card, row["cost"], state["spent"], row.get("error", "")), flush=True)

    with concurrent.futures.ThreadPoolExecutor(max_workers=jobs) as pool:
        list(pool.map(work, todo))
    print("%d painted, %d failed %s, $%.2f spent%s" % (state["made"], len(state["failed"]), ",".join(state["failed"]), state["spent"],
                                                      ", stopped by " + state["stop"] if state["stop"] else ""))


def cut_one(card):
    from PIL import Image
    im = Image.open(os.path.join(SHEETS, name_of(card) + ".jpg")).convert("RGB")
    w = im.width / 3.0
    out = []
    for i in range(3):
        edge = w * 0.02   # where two panels meet
        tall = (w - 2 * edge) * SIZE[1] / SIZE[0]
        top = im.height * 0.06
        out.append(im.crop((round(i * w + edge), round(top), round((i + 1) * w - edge), round(min(im.height, top + tall)))).resize(SIZE, Image.LANCZOS))
    return out


def cut(ids):
    n = 0
    for card in ids:
        if not os.path.exists(os.path.join(SHEETS, name_of(card) + ".jpg")):
            continue
        for mood, im in zip(MOODS, cut_one(card)):
            os.makedirs(OUT, exist_ok=True)
            im.save(os.path.join(OUT, "%s_%s.webp" % (name_of(card), mood)), quality=QUALITY, method=6)
            n += 1
    print("%d faces written" % n)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--make", action="store_true")
    ap.add_argument("--cut", action="store_true")
    ap.add_argument("--only", default="")
    ap.add_argument("--quality", default="medium", choices=["low", "medium", "high"])
    ap.add_argument("--cap", type=float, default=0.0)
    ap.add_argument("--jobs", type=int, default=6)
    ap.add_argument("--redo", action="store_true")
    a = ap.parse_args()
    ids = [x for x in a.only.split(",") if x] or cards()
    if a.make:
        make(ids, a.cap, a.quality, a.jobs, a.redo)
    if a.cut:
        cut(ids)


if __name__ == "__main__":
    main()
