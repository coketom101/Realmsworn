#!/usr/bin/env python3
"""Painted battle-effect elements (src/ui/vfx/painted_fx.gd, assets/vfx/vfx.json): prompts, CSV and shrinking.

    python tools/art/vfx_art.py --csv /tmp/vfx.csv                      # the art list for openai_batch.py
    python tools/art/openai_batch.py --csv /tmp/vfx.csv --out /mnt/project-files/art/vfx/generated \
        --ledger /mnt/project-files/art/openai_run/vfx_ledger.jsonl --quality high --cap 35 --tag vfx
    python tools/art/vfx_art.py --shrink /mnt/project-files/art/vfx/generated   # -> assets/vfx/elements/<id>.webp
    python tools/art/vfx_art.py --check                                  # every painted element has a prompt

Every element is painted as light (or matter) on a pure black background: the game adds glowing ones onto the
board and uses the brightness of the others as their cover, so no transparent pictures are needed. Prompts describe
the effect only: no characters, no text, nothing from another game or film.
"""
import argparse
import csv
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
LIB = os.path.join(ROOT, "assets", "vfx", "vfx.json")
OUT = os.path.join(ROOT, "assets", "vfx", "elements")
BUILTINS = {"soft", "ring", "streak", "streak_v", "spark", "shard", "smoke"}

STYLE = ("Hand-painted dark fantasy game visual effect, rich painterly brushwork with glowing highlights, "
         "isolated and centred on a pure flat black background (#000000) with nothing else in the picture, "
         "the effect fades fully to black well before every edge of the image.")
NEGATIVE = "text, letters, numbers, watermark, logo, frame, border, people, faces, hands, creatures, weapons held, scenery, ground, horizon, gradient background"
SHEET = ("A sprite sheet: a precise 4 by 4 grid of 16 equal square cells on a pure black background, no lines between "
         "cells, each cell shows the same effect at the next moment in time, read left to right then top to bottom, "
         "each frame centred in its own cell and never crossing into the next cell.")

# id -> (size, what to paint). Sheets say so in their text.
ELEMENTS = {
    "impact_burst": ("1024x1024", "A violent impact splash of white-hot and amber light bursting outward from the centre, jagged rays, flying embers and a ragged shock ring, like a heavy blow landing."),
    "slash_arc": ("1536x1024", "A single sweeping crescent slash of bright silver-white light, sharp at both tips and thickest in the middle, trailing fine sparks and a faint motion blur, curving from lower left to upper right."),
    "shatter_shards": ("1024x1024", "Dozens of jagged broken crystal and glass shards exploding outward from the centre, pale gold edges catching the light, small fragments and dust, painted with depth."),
    "smoke_puff": ("1024x1024", "A billowing round cloud of soft grey smoke and dust, curling wisps at the edges, lit faintly from above, painted in soft brushstrokes."),
    "rune_circle": ("1024x1024", "A glowing magic circle seen from straight above: concentric golden rings carved with invented angular runes and star points, thin radiant lines, soft light bloom, perfectly round and flat-on."),
    "light_pillar": ("1024x1536", "A tall vertical pillar of holy golden-white light pouring down from above, bright core, soft rays, floating motes of light, the beam narrowing and fading at the top and the bottom."),
    "flame_wisp": ("1024x1024", "A single tongue of fire rising upward, orange and gold with a white-hot base, curling flickering edges and a few rising embers."),
    "frost_burst": ("1024x1024", "A burst of ice crystals and frost spikes radiating from the centre, pale blue and white, glittering snowflake shards and cold mist."),
    "blast_sheet": ("1024x1024", SHEET + " The effect: a fiery magical explosion that starts as a tiny bright spark, swells into a large ball of orange and gold fire with a white core, then breaks into curling embers and fades to dark wisps in the last frames."),
    # ---- big moments (batch 2)
    "boss_sigil": ("1024x1024", "A huge ominous magic circle seen from straight above, deep crimson and ember red, jagged thorny rays and invented angular glyphs around a dark burning centre, menacing and grand."),
    "boss_smoke_wall": ("1536x1024", "A rising wall of heavy black and deep violet smoke surging upward from the bottom edge, glowing ember-red light trapped inside its folds, curling crests at the top."),
    "phase_cracks": ("1024x1024", "Glowing molten-red cracks spreading outward from a central point across darkness, branching fissures of fire light, small floating cinders, seen from straight above."),
    "dark_corona": ("1024x1024", "A ring-shaped corona of dark purple and black flame around an empty centre, licking tongues of shadow fire pointing outward, a thin hot magenta inner edge."),
    "dark_lightning": ("1024x1024", "Several branching bolts of violet and magenta lightning crackling outward from the centre, bright white cores, small sparks."),
    "lightning_bolt": ("1024x1536", "A single jagged bolt of blue-white lightning striking from the top to the bottom, branching thin side forks, a bright glow around the main bolt."),
    "arcane_vortex": ("1024x1024", "A swirling spiral vortex of arcane blue and violet energy seen from straight above, streams of light curling into a bright centre, tiny glittering motes."),
    "arcane_starburst": ("1024x1024", "A sharp eight-pointed starburst of violet and ice-blue arcane light with long thin rays and small orbiting sparks, a brilliant white centre."),
    "holy_nova": ("1024x1024", "A radiant expanding nova ring of warm golden-white light, soft glowing rim, fine rays streaming outward, a clear dark centre."),
    "shadow_nova": ("1024x1024", "An expanding ring of black and deep violet shadow energy with smoky edges and thin purple light along its rim, wisps trailing outward."),
    "heal_bloom": ("1024x1024", "A gentle bloom of soft green and gold healing light opening like a flower, small glowing petals and rising sparkles."),
    "poison_cloud": ("1024x1024", "A bubbling cloud of sickly green and yellow toxic vapour with darker swirls inside, small glowing droplets drifting."),
    "fire_pillar": ("1024x1536", "A roaring vertical column of fire rising from the bottom to the top, orange and gold flames with a white-hot core and flying embers."),
    "comet_streak": ("1536x1024", "A blazing comet streaking from left to right, a bright white-gold head and a long tapering tail of orange fire and sparks."),
    "ice_spikes": ("1024x1024", "A cluster of sharp pale blue ice spikes erupting upward and outward from a single point, frosty mist and glittering crystals around their bases."),
    "snow_swirl": ("1024x1024", "A swirling ring of blowing snow and frost particles circling a centre, soft white streaks and tiny ice glints."),
    "rock_burst": ("1024x1024", "A burst of broken dark stone chunks and dust flying outward from the centre, a few glowing orange hot edges, painted with depth."),
    "water_crown": ("1024x1024", "A splash of glowing sea-green water rising in a crown shape with droplets flying outward, foam and spray."),
    "wind_gust": ("1536x1024", "Curling streaks of pale wind and air currents sweeping from left to right, soft white trails with a few small leaves of light."),
    "orb_shatter": ("1024x1024", "A glowing sphere of light bursting apart into large curved glass-like fragments flying outward, bright light pouring through the cracks."),
    "victory_rays": ("1024x1024", "A triumphant golden sunburst: many long rays of warm light fanning out from a brilliant centre, soft glow, floating golden motes."),
    "defeat_ash": ("1024x1024", "Falling ash and dying red embers drifting down through darkness, faint smoke trails, a cold dim mood."),
    "reveal_halo": ("1024x1024", "A radiant halo of golden light with a soft circular glow, delicate sparkles and thin light rays, like something precious being revealed."),
    "treasure_burst": ("1024x1024", "A burst of golden light with small sparkling coins, gems and glittering dust flying outward from the centre."),
    "lens_flare": ("1536x1024", "A wide horizontal light flare streak, bright white centre, thin blue-white streak to both sides and a few soft round glints."),
    "light_wings": ("1536x1024", "A pair of wide spreading wings made of golden light and glowing feathers, symmetric, radiant, with no body between them."),
    "shadow_blast_sheet": ("1024x1024", SHEET + " The effect: a shadow explosion that starts as a small violet spark, bursts into a ball of black and deep purple smoke with magenta lightning inside, then thins into drifting dark wisps."),
    "lightning_sheet": ("1024x1024", SHEET + " The effect: a crackling ball of blue-white lightning that flickers into existence, throws branching arcs in different directions in each frame, then fades to a few last sparks."),
    "heal_sheet": ("1024x1024", SHEET + " The effect: soft green and gold healing sparkles that gather into a glowing spiral, rise upward and gently fade away."),
    "portal_ring": ("1024x1024", "A swirling magic portal ring seen face-on, rim of turquoise and violet light, a dark rippling centre, motes spiralling inward."),
    "cosmic_burst": ("1024x1024", "A burst of starlight: tiny stars, nebula wisps in violet and teal, and sparkling dust exploding from a bright centre."),
    # ---- region signatures (recoloured per region by the game)
    "sig_embers": ("1024x1024", "A whirling storm of glowing embers and small flames rising and spiralling upward, orange and gold sparks."),
    "sig_frost": ("1024x1024", "A delicate ring of frost crystals and snowflakes forming around a centre, pale blue light and cold mist."),
    "sig_thorns": ("1024x1024", "Curling thorny vines with small leaves growing outward from the centre in a spiral, a soft green glow along the stems."),
    "sig_bog_wisps": ("1024x1024", "Several small floating ghost-lights with long trailing tails drifting through faint mist, pale green glow."),
    "sig_sea_spray": ("1024x1024", "A curling wave of glowing sea spray and foam crashing in a circle, droplets flying, teal light."),
    "sig_stars": ("1024x1024", "A swirl of tiny bright stars and constellation lines connecting them in a loose circle, violet and silver glow."),
    "sig_steam_gears": ("1024x1024", "Puffs of white steam with a few small glowing brass cogs tumbling through them, warm amber light."),
    "sig_steel_sparks": ("1024x1024", "A shower of bright white and orange metal sparks flying outward as if struck from an anvil, short hot streaks."),
    "sig_crimson_mist": ("1024x1024", "A swirling crimson mist with darker red tendrils and small glowing red motes, ominous and elegant."),
    "sig_sand_glyphs": ("1024x1024", "A swirl of golden sand with faint glowing invented glyph symbols floating inside it, warm desert light."),
    "sig_holy_light": ("1024x1024", "Soft beams of holy white-gold light falling from above with drifting glowing feathers of light."),
    "sig_petals": ("1024x1024", "A gentle swirl of glowing pink blossom petals drifting in a spiral, soft light and small sparkles."),
    "sig_ribbons": ("1024x1024", "Swirling streamers and ribbons of light in violet, teal and gold twirling around a centre with small confetti sparks."),
    "sig_hellfire": ("1024x1024", "Tall licking tongues of violet and magenta fire rising from below, black smoke at their tips, a hot white base."),
    "sig_neon": ("1024x1024", "Glowing cyan and magenta light lines and small hexagon fragments bursting outward like a digital glitch, crisp bright edges."),
    # ---- impacts, slashes, shatters, auras
    "claw_marks": ("1024x1024", "Three parallel curved claw slash marks of bright white-orange light tearing diagonally across darkness, ragged sparks at their ends."),
    "slash_cross": ("1024x1024", "Two crossing sword slashes of silver-white light forming an X, sharp tips, fine sparks where they meet."),
    "slash_heavy": ("1536x1024", "One thick heavy sweeping slash arc of white and pale gold light with a rough torn edge and a burst of sparks along it."),
    "thrust_streak": ("1536x1024", "A single straight piercing thrust streak of bright light from left to right, sharp at the right tip, a small burst at the point."),
    "crack_burst": ("1024x1024", "A heavy blunt impact: a bright white flash in the centre with jagged light cracks radiating outward and a dusty shock ring."),
    "shatter_ice": ("1024x1024", "Pale blue ice shards and crystal fragments bursting outward from the centre with glittering frost dust."),
    "shatter_stone": ("1024x1024", "Grey stone fragments and pebbles bursting outward from the centre with a puff of dust, a faint warm rim light."),
    "spark_shower": ("1024x1024", "A dense shower of tiny bright golden sparks bursting outward in all directions with short motion streaks."),
    "aura_rising": ("1024x1536", "A soft rising aura of golden light flames flowing upward from the bottom, translucent, with floating motes."),
    "aura_falling": ("1024x1536", "Dark violet wisps and shadowy tendrils drifting downward from the top, a faint purple glow, oppressive."),
    # ---- keyword pieces (recoloured and combined with the code keyword animations)
    "kw_leaves": ("1024x1024", "A scatter of several glowing leaves tumbling in different directions, soft green and gold light."),
    "kw_runes": ("1024x1024", "A loose ring of separate small glowing invented rune symbols floating in the air, bright golden lines, no circle joining them."),
    "kw_shadow_wisps": ("1024x1024", "Thin curling wisps of black smoke and shadow drifting outward from a centre, faint violet light along their edges."),
    "kw_light_motes": ("1024x1024", "Dozens of soft glowing round light motes of different sizes floating in a loose cloud, warm white light."),
    "kw_arcs": ("1024x1024", "Small crackling electric arcs and sparks jumping in a ring, blue-white light."),
    "kw_droplets": ("1024x1024", "Glowing water droplets splashing outward in a ring, small ripples of light, blue-green."),
    "kw_feathers": ("1024x1024", "Several glowing white feathers of light drifting and turning in the air, soft golden edges."),
    "kw_smoke_ring": ("1024x1024", "A soft round ring of pale smoke expanding outward, wispy and curling at the edge."),
    "kw_sparkles": ("1024x1024", "A scatter of sharp four-pointed sparkle stars of different sizes, bright white with soft glow."),
    "kw_bubbles": ("1024x1024", "A cluster of glowing translucent bubbles of different sizes floating upward, iridescent rims."),
    "kw_ink": ("1024x1024", "A splash of glowing ink spreading outward in tendrils and drops, deep indigo with bright edges."),
    "kw_shield_glow": ("1024x1024", "A curved dome of protective golden-white light like a translucent shield seen from the front, hexagonal shimmer faintly visible."),
    "kw_chains": ("1024x1024", "A ring of glowing spectral chains made of light links circling a centre, pale silver-blue."),
    "kw_hearts_glow": ("1024x1024", "A soft burst of warm pink and gold light with small glowing heart-shaped motes floating upward."),
}


def library():
    with open(LIB, encoding="utf-8") as f:
        return json.load(f)


def check():
    bad = []
    for el in library().get("elements", {}):
        if el not in ELEMENTS:
            bad.append("element %s has no prompt in tools/art/vfx_art.py ELEMENTS" % el)
    for el in ELEMENTS:
        if el not in library().get("elements", {}):
            bad.append("prompt %s is not an element in assets/vfx/vfx.json" % el)
    return bad


def write_csv(path, ids=None):
    with open(path, "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=["category", "id", "size", "prompt", "negative", "file"])
        w.writeheader()
        for el, (size, what) in ELEMENTS.items():
            if ids and el not in ids:
                continue
            w.writerow({"category": "vfx", "id": el, "size": size, "prompt": what + " " + STYLE,
                        "negative": NEGATIVE, "file": "vfx/%s.jpg" % el})
    print("wrote %s" % path)


def shrink(src_dir, ids=None):
    from PIL import Image, ImageOps
    os.makedirs(OUT, exist_ok=True)
    lib = library().get("elements", {})
    for el in ELEMENTS:
        if ids and el not in ids:
            continue
        src = os.path.join(src_dir, "vfx", el + ".jpg")
        if not os.path.exists(src):
            continue
        img = Image.open(src).convert("RGB")
        cols = int(lib.get(el, {}).get("frames", [1, 1])[0])
        longest = 1024 if cols > 1 else 512
        scale = longest / float(max(img.size))
        if scale < 1.0:
            img = img.resize((round(img.size[0] * scale), round(img.size[1] * scale)), Image.LANCZOS)
        # crush the near-black floor (JPEG noise would show as a faint square when added onto the board)
        img = img.point(lambda v: 0 if v < 10 else int((v - 10) * 255 / 245))
        # and darken the outer rim to black so no painted edge is cut by the quad
        mask = Image.new("L", img.size, 0)
        from PIL import ImageDraw, ImageFilter
        d = ImageDraw.Draw(mask)
        m = max(4, min(img.size) // 40)
        d.rectangle([m, m, img.size[0] - m, img.size[1] - m], fill=255)
        mask = mask.filter(ImageFilter.GaussianBlur(m))
        img = Image.composite(img, Image.new("RGB", img.size, (0, 0, 0)), mask) if cols == 1 else img
        out = os.path.join(OUT, el + ".webp")
        img.save(out, "WEBP", quality=85, method=6)
        print("%s %dx%d %d KB" % (el, img.size[0], img.size[1], os.path.getsize(out) // 1024))


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--csv", default="")
    ap.add_argument("--shrink", default="")
    ap.add_argument("--ids", default="")
    ap.add_argument("--check", action="store_true")
    args = ap.parse_args(argv)
    ids = {x for x in args.ids.split(",") if x}
    if args.check:
        bad = check()
        for b in bad:
            print(b)
        return 1 if bad else 0
    if args.csv:
        write_csv(args.csv, ids)
    if args.shrink:
        shrink(args.shrink, ids)
    return 0


if __name__ == "__main__":
    sys.exit(main())
