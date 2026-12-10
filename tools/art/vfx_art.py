#!/usr/bin/env python3
"""Painted battle-effect elements (src/ui/vfx/painted_fx.gd, assets/vfx/vfx.json): prompts, CSV and shrinking.

    python tools/art/vfx_art.py --csv /tmp/vfx.csv                      # the art list for openai_batch.py
    python tools/art/openai_batch.py --csv /tmp/vfx.csv --out /mnt/project-files/art/vfx/generated \
        --ledger /mnt/project-files/art/openai_run/vfx_ledger.jsonl --quality high --cap 35 --tag vfx
    python tools/art/vfx_art.py --shrink /mnt/project-files/art/vfx/generated   # -> assets/vfx/elements/<id>.webp
    godot --headless --path . --import                                   # (the .import files are lossy WebP)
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
    # ---- big moments, batch 3 (2026-12-08, Thomas chose "all of it"): moving 4x4 sheets
    "slash_sheet": ("1024x1024", SHEET + " The effect: a bright silver-white sword slash arc that whips across from lower left to upper right, flares brightest in the middle frames with a spray of sparks, then thins into a fading trail of light."),
    "crush_sheet": ("1024x1024", SHEET + " The effect: a heavy blunt impact that starts as a white flash, throws a ring of dust and jagged light cracks outward, then settles into drifting dust and a few embers."),
    "pierce_sheet": ("1024x1024", SHEET + " The effect: a narrow spear of golden light punching straight through the centre, a cone of sparks bursting out the far side, then a fading ring."),
    "shatter_sheet": ("1024x1024", SHEET + " The effect: a glowing crystal orb that cracks with light, bursts into flying glass shards in the middle frames, and leaves glittering dust that falls away."),
    "crit_sheet": ("1024x1024", SHEET + " The effect: a brilliant star-shaped critical hit flash of white and gold, long sharp rays snapping outward, a shock ring, then sparks fading."),
    "death_soul_sheet": ("1024x1024", SHEET + " The effect: pale blue-white soul light lifting out of a fading glow, rising upward as a wisp with small motes and dissolving away near the top."),
    "death_burn_sheet": ("1024x1024", SHEET + " The effect: a body of light catching fire from its edges, burning away into orange embers and grey ash that drift upward and vanish."),
    "death_shadow_sheet": ("1024x1024", SHEET + " The effect: a shape of dark violet shadow collapsing inward into a small black point, a thin purple ring snapping outward, then black smoke curling away."),
    "nexus_crack_sheet": ("1024x1024", SHEET + " The effect: a heavy blow landing on a glowing crystal surface: a bright flash, branching light cracks racing outward, chips of crystal flying, then the cracks dimming."),
    "nexus_heal_sheet": ("1024x1024", SHEET + " The effect: warm green and gold light pouring into a centre, a soft bloom of healing petals opening, rising sparkles, then a gentle glow fading."),
    "levelup_rise_sheet": ("1024x1024", SHEET + " The effect: a column of golden light erupting upward from the bottom, spiralling ribbons of light winding up it, a crown-shaped flare at the top, then golden motes drifting down."),
    "levelup_crown_sheet": ("1024x1024", SHEET + " The effect: a ring of radiant golden runes assembling around a centre, flashing into a blazing star burst, then fading into a soft halo and sparkles."),
    "boss_rise_sheet": ("1024x1024", SHEET + " The effect: dark crimson smoke gathering and swirling, a glowing red eye-shaped rift tearing open in its centre with lightning, then the smoke surging outward."),
    "boss_phase_sheet": ("1024x1024", SHEET + " The effect: molten red cracks spreading from a centre, a ring of black and crimson fire exploding outward, then cinders and dark smoke drifting."),
    "elite_flare_sheet": ("1024x1024", SHEET + " The effect: a sharp violet and silver flare that flashes open into a spiked star, crackling with small arcs, then contracts and fades."),
    "spell_fire_sheet": ("1024x1024", SHEET + " The effect: a spinning ring of fire that tightens into a bright orange fireball and bursts into a wave of flame and embers."),
    "spell_frost_sheet": ("1024x1024", SHEET + " The effect: frost crystals growing outward in a snowflake pattern, freezing into a bright ice star, then shattering into glittering snow."),
    "spell_holy_sheet": ("1024x1024", SHEET + " The effect: a beam of holy white-gold light opening from above, a radiant cross-shaped flare, then soft feathers of light drifting down."),
    "spell_nature_sheet": ("1024x1024", SHEET + " The effect: glowing green vines and leaves spiralling out from a centre, a flower of light blooming open, then leaves scattering on the wind."),
    "spell_water_sheet": ("1024x1024", SHEET + " The effect: a sphere of glowing sea-green water swelling, bursting into a crown splash with flying droplets, then ripples fading."),
    "spell_wind_sheet": ("1024x1024", SHEET + " The effect: pale wind currents curling into a small whirlwind, spinning faster with streaks of light, then blowing apart into wisps."),
    "spell_earth_sheet": ("1024x1024", SHEET + " The effect: the ground of light cracking, chunks of dark stone bursting upward with glowing orange edges, then dust settling."),
    "spell_arcane_sheet": ("1024x1024", SHEET + " The effect: violet and ice-blue arcane runes spinning into a circle, collapsing into a brilliant star, then a burst of glittering motes."),
    "spell_blood_sheet": ("1024x1024", SHEET + " The effect: crimson mist curling into a spiral of dark red droplets that tighten into a glowing red core and burst into a ring of red light."),
    "spell_poison_sheet": ("1024x1024", SHEET + " The effect: a bubbling green toxic cloud swelling, bursting bubbles of glowing venom, then sickly green vapour drifting away."),
    "spell_time_sheet": ("1024x1024", SHEET + " The effect: a glowing clockwork dial of golden light with turning hands, rings of numerals-like marks spinning around it, then dissolving into sand-like motes."),
    "spell_star_sheet": ("1024x1024", SHEET + " The effect: tiny stars gathering into a swirling violet nebula, flaring into a bright starburst, then scattering into glittering stardust."),
    "spell_void_sheet": ("1024x1024", SHEET + " The effect: a black hole of violet void energy opening, pulling streaks of light inward, then snapping shut with a thin purple ring."),
    "spell_tech_sheet": ("1024x1024", SHEET + " The effect: glowing cyan and magenta circuit lines and hexagons assembling into a bright data burst, glitching, then breaking into pixel-like fragments."),
    "spell_sand_sheet": ("1024x1024", SHEET + " The effect: golden sand swirling into a whirl with glowing glyph-like marks inside, flaring with sunlight, then pouring away."),
    "spell_bone_sheet": ("1024x1024", SHEET + " The effect: pale green ghostly fire rising with drifting bone-white motes, flaring into a spectral ring, then thinning into mist."),
    "buff_rise_sheet": ("1024x1024", SHEET + " The effect: golden empowering light rising in streaks from below, gathering into a bright surge with upward arrows of light, then motes floating away."),
    "debuff_sink_sheet": ("1024x1024", SHEET + " The effect: dark violet drips and shadow wisps falling from above, pooling into a dim purple ring, then fading."),
    "shield_sheet": ("1024x1024", SHEET + " The effect: a round dome of protective golden light flashing into being with a hexagon shimmer, pulsing once brightly, then fading."),
    "stun_sheet": ("1024x1024", SHEET + " The effect: a ring of small yellow stars and sparks spinning around a centre, a crackling flash, then the stars slowing and fading."),
    "summon_portal_sheet": ("1024x1024", SHEET + " The effect: a magic summoning circle of turquoise light drawing itself, a column of light bursting up from it, then the circle fading."),
    "mana_refill_sheet": ("1024x1024", SHEET + " The effect: blue mana light spiralling into a glowing gem shape, flashing bright, then soft blue sparkles fading."),
    "victory_sheet": ("1024x1024", SHEET + " The effect: a golden sunburst opening with long rays, a ring of glittering confetti-like sparks bursting out, then golden motes drifting."),
    "defeat_sheet": ("1024x1024", SHEET + " The effect: a dim red glow flickering out, cracks of fading light, grey ash and cold embers falling and drifting down."),
    "flawless_sheet": ("1024x1024", SHEET + " The effect: a perfect diamond of white-gold light forming, flashing into a brilliant four-pointed star with rainbow glints, then sparkles."),
    "reveal_legend_sheet": ("1024x1024", SHEET + " The effect: an orange and gold radiant flare unfolding like opening wings of light, a blazing burst, then floating golden embers."),
    "chest_sheet": ("1024x1024", SHEET + " The effect: a burst of golden light fanning upward as if a lid opens, coins and gems of light flying out, then glitter falling."),
    # animation audit (2026-12-08): forging, burning cards, travel dust, transformations, star unlocks, equipment
    "forge_strike_sheet": ("1024x1024", SHEET + " The effect: a white-hot molten impact like a hammer blow on glowing metal: a bright orange flash, a fountain of molten sparks arcing up and outward, glowing drops falling back, then cooling red embers."),
    "card_ash_sheet": ("1024x1024", SHEET + " The effect: a plain upright rectangle of parchment catching fire at its edges, the flames eating inward with glowing orange rims, the sheet curling and blackening, then crumbling into drifting black ash flakes and a few embers rising."),
    "dust_step": ("1024x1024", "A small low puff of pale dust and grit kicked up from the ground by a single footstep, wider than it is tall, soft wisps curling outward to both sides, lit warmly from above."),
    "transform_swirl_sheet": ("1024x1024", SHEET + " The effect: a spiral of iridescent blue and violet mist winding inward around a central point, faster and brighter each frame, folding into a bright white flash in the middle frames, then unwinding outward as shimmering motes."),
    "star_ignite_sheet": ("1024x1024", SHEET + " The effect: a tiny point of pale gold light that swells into a brilliant four-pointed star with long thin lens rays, a thin bright ring pulsing outward from it, then the star settling to a steady soft glow."),
    "equip_lock_sheet": ("1024x1024", SHEET + " The effect: a ring of steel-blue and silver sparks rushing inward from all sides to the centre, snapping together in a sharp bright flash with a clean metallic ring of light, then a few sparks drifting away."),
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


# ---- generated sets (2026-12-08): one painting per champion level-up, keyword and card-effect kind. Their ids are
# found by name in the game (PaintedFx.champion_element / keyword_element), so they are not listed in vfx.json.
#   lvl_<champion card id>   (":" -> "--")  the champion's emblem motif (tools/art star motifs) in its region's colour
#   kwp_<keyword id>                         the keyword's icon symbol (keyword_icons GLYPHS / PACK_GLYPHS) as a sigil
#   fxp_<effect kind>                        one per card-effect look (assets/keyword_anims.json "effects")
GEN_SIZE = {"lvl_": 384, "kwp_": 256, "fxp_": 256, "spotp_": 256}
# The Forgotten One's Spots and Rugs (src/ui/spot_effects.gd, 2026-12-10, Thomas chose painted art under the code
# animation): one small top-down painting per look, drawn inside the mark's board tile.
SPOT_PAINTINGS = {
    "water": "A small puddle of clear water on a floor seen from straight above, glossy blue reflections, a few scattered droplets and soft ripples.",
    "bleach": "A splash of pale mint-green cleaning liquid on a floor seen from straight above, foamy white bubbles and a faint glistening chemical sheen.",
    "shine": "A small patch of freshly polished golden wooden floorboards seen from straight above, a bright glossy gleam across them and tiny white sparkles.",
    "sheet": "A pale grey cloth dust sheet lying draped over something low, seen from above, soft folds and wrinkles, faint dust motes floating above it.",
    "sweep": "A small whirl of swept dust and crumbs spiralling into a neat little pile, seen from straight above, with a faint violet magical glow.",
    "quilt": "A soft cream quilted carpet underlay pad seen from straight above, puffy padding with neat diamond stitching.",
    "shag": "A small thick shaggy rug seen from straight above, deep caramel-brown long fluffy pile with soft highlights.",
    "mat": "A plain bristly brown coir doormat seen from straight above, rough natural fibres and a darker woven border, completely plain with no letters.",
    "hearth": "A small ornate hearth rug seen from straight above, deep red with a gold patterned border and a central diamond medallion, warm firelight glow and a few floating embers.",
}
EFFECT_SYMBOLS = {
    "damage": "a jagged starburst of searing sparks", "drain": "drops of crimson life energy flowing inward to a point",
    "heal": "a softly glowing heart with rising motes", "buff": "a rising diamond of strength with upward rays",
    "grant_keyword": "a spinning circle of small runes", "draw": "a fan of glowing card shapes rising like a fountain",
    "create": "a card shape blooming open from a seed of light", "summon": "a small summoning ring with a cube of light rising from it",
    "kill": "a sharp fang-like crossed strike", "recall": "a swirl of light pulled back inward",
    "frostbite": "falling frost shards", "stun": "small stars orbiting in a ring",
    "add_stacks": "orbiting small diamonds of power", "add_counter": "a halo of tally-mark runes",
    "debuff": "dripping wisps of weakening shadow", "steal_card": "a card shape pulled into a violet vortex",
    "tax": "falling golden coins", "obliterate": "a wisp collapsing into a void point",
    "transform": "a swarm of shifting stars changing shape", "revive": "a pillar of light with a rising feather",
    "gain_mana": "a spiralling blue mana gem", "other": "a pulsing rune of light",
}


def safe_id(id_):
    return str(id_).replace(":", "--")


def colour_word(rgb):
    import colorsys
    r, g, b = [float(x) for x in rgb[:3]]
    h, l, sat = colorsys.rgb_to_hls(r, g, b)
    if sat < 0.25 or max(r, g, b) - min(r, g, b) < 0.15:
        return "silver-white"
    names = [(15, "crimson"), (35, "ember orange"), (52, "amber gold"), (70, "golden yellow"), (100, "lime green"),
             (150, "emerald green"), (180, "sea-green teal"), (205, "sky blue"), (235, "sapphire blue"),
             (265, "indigo"), (290, "violet"), (320, "magenta"), (345, "rose pink"), (361, "crimson")]
    deg = h * 360.0
    for top, name in names:
        if deg < top:
            return name
    return "white"


def _hex(c):
    c = c.lstrip("#")
    return [int(c[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]


def champions():
    """[(champion card id, region, motif)] for every bundled champion, by card id."""
    import glob
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import make_art_list as mal
    out = {}
    files = set(glob.glob(os.path.join(ROOT, "content", "**", "champions.json"), recursive=True))
    files |= set(glob.glob(os.path.join(ROOT, "content", "**", "champions", "*.json"), recursive=True))
    for f in sorted(files):
        with open(f, encoding="utf-8") as fh:
            for c in json.load(fh).get("champions", []):
                key = c["id"].split(":", 1)[1].split("champ_", 1)[-1]
                key = mal.MARK_KEYS.get(key, key)
                motif = mal.STAR_MOTIFS.get(key, "")
                if motif:
                    out[c["card"]] = (c.get("region", ""), motif)
    return [(k, v[0], v[1]) for k, v in sorted(out.items())]


def generated():
    """id -> (size, prompt) for every generated painting."""
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    import keyword_icons as KI
    import pack_keyword_icons as PKI
    out = {}
    with open(os.path.join(ROOT, "assets", "region_icons", "regions.json"), encoding="utf-8") as f:
        regions = json.load(f)["regions"]
    for card, region, motif in champions():
        col = colour_word(_hex(regions.get(region, {}).get("colour", "#e0c070")))
        out["lvl_" + safe_id(card)] = ("1024x1024",
            "A champion's ascension burst: a large radiant emblem of %s glowing at the centre, formed of bright %s "
            "and gold magical light, a ring of energy and light rays exploding outward around it, rising sparks, "
            "triumphant." % (motif, col))
    with open(os.path.join(ROOT, "assets", "keyword_anims.json"), encoding="utf-8") as f:
        anims = json.load(f)
    for kid, r in sorted(anims["keywords"].items()):
        glyph = PKI.PACK_GLYPHS.get(kid) if ":" in kid else KI.GLYPHS.get(kid)
        if not glyph:
            continue
        out["kwp_" + safe_id(kid)] = ("1024x1024",
            "A glowing magical sigil made of light in the shape of %s, drawn with bright %s energy lines and a soft "
            "bloom, small sparks and motes of %s light drifting around it, seen flat-on, like a spell emblem flaring "
            "in the air." % (glyph, colour_word(r["col"]), colour_word(r.get("col2", r["col"]))))
    for kind, r in sorted(anims["effects"].items()):
        out["fxp_" + kind] = ("1024x1024",
            "A burst of magic showing %s, made of bright %s light with a soft bloom and small %s sparks, seen "
            "flat-on." % (EFFECT_SYMBOLS.get(kind, "a pulsing rune of light"), colour_word(r["col"]),
                          colour_word(r.get("col2", r["col"]))))
    for look, what in SPOT_PAINTINGS.items():
        out["spotp_" + look] = ("1024x1024", what)
    return out


def all_prompts():
    out = dict(ELEMENTS)
    out.update(generated())
    return out


def gen_size(el):
    for pre, n in GEN_SIZE.items():
        if el.startswith(pre):
            return n
    return 0


# Big moments shipped sharper (1024 px instead of 512): they fill much of the screen.
SHARP = {"boss_sigil", "boss_smoke_wall", "phase_cracks", "dark_corona", "victory_rays", "defeat_ash", "light_wings",
         "holy_nova", "reveal_halo", "light_pillar", "rune_circle", "treasure_burst", "cosmic_burst", "portal_ring",
         "arcane_vortex", "fire_pillar", "shadow_nova"}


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
        for el, (size, what) in all_prompts().items():
            if ids and el not in ids and not any(el.startswith(i) for i in ids if i.endswith('_')):
                continue
            w.writerow({"category": "vfx", "id": el, "size": size, "prompt": what + " " + STYLE,
                        "negative": NEGATIVE, "file": "vfx/%s.jpg" % el})
    print("wrote %s" % path)


def shrink(src_dir, ids=None):
    from PIL import Image, ImageOps
    os.makedirs(OUT, exist_ok=True)
    lib = library().get("elements", {})
    for el in all_prompts():
        if ids and el not in ids and not any(el.startswith(i) for i in ids if i.endswith("_")):
            continue
        src = os.path.join(src_dir, "vfx", el + ".jpg")
        if not os.path.exists(src):
            continue
        img = Image.open(src).convert("RGB")
        cols = int(lib.get(el, {}).get("frames", [1, 1])[0])
        longest = gen_size(el) or (1024 if cols > 1 or el in SHARP else 512)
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
        img.save(out, "WEBP", quality=85 if not gen_size(el) else 80, method=6)
        print("%s %dx%d %d KB" % (el, img.size[0], img.size[1], os.path.getsize(out) // 1024))


IMPORT_TEXT = ('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\n'
               'compress/mode=1\ncompress/lossy_quality=0.8\nmipmaps/generate=false\n')


def lossy_imports():
    """Every element is imported as a lossy texture (WebP inside, about the size of the file; Godot's default
    lossless import made them several times bigger in the APK). Run `godot --headless --path . --import` after."""
    n = 0
    for f in sorted(os.listdir(OUT)):
        if not f.endswith(".webp"):
            continue
        p = os.path.join(OUT, f + ".import")
        if os.path.exists(p):
            with open(p, encoding="utf-8") as fh:
                text = fh.read()
            new = text.replace("compress/mode=0", "compress/mode=1").replace("compress/lossy_quality=0.7", "compress/lossy_quality=0.8")
        else:
            text, new = "", IMPORT_TEXT
        if new != text:
            with open(p, "w", encoding="utf-8", newline="\n") as fh:
                fh.write(new)
            n += 1
    print("%d import files made lossy" % n)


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
        lossy_imports()
    return 0


if __name__ == "__main__":
    sys.exit(main())
