#!/usr/bin/env python3
"""Pets batch 2 (Thomas, 2026-12-08: "work on more pets, have them at different tiers of effect ... should be 100").

One table of 100 original pets (the eleven of PR 221 plus 89 new ones) in four tiers. Higher tiers carry stronger
adventure perks: Common a small nudge, Rare a clear help, Epic something that shapes a run, Legendary a rule that
bends. No perk has a once-a-round limit (first-time-each-battle perks use per_game) and none ever weakens you.

Writes (all from the PETS table below; change a pet here and re-run, never edit the outputs by hand):
  assets/pets/pets.json                 the catalog: kind, name, species, tier, look (the pet maker's recipe, empty
                                         for the eleven hand-drawn pets) and call (its sound recipe)
  content/base/powers/pets.json         every perk (a power with "pet": true, never offered)
  assets/cosmetics/cosmetics.json       the pet entries of the cosmetic slot "pet" (other entries are kept)
  content/base/quests/pets.json         Best Friends (pet your pet) and the adoption achievements

  python tools/pets_batch2.py           write everything
  python tools/pets_batch2.py --check   exit 1 if any output differs from the table (tests/test_pets_batch2.py)

Unlocks: Pebble and Ripple are free, the nine achievement pets of PR 221 keep their achievements, and every new pet
is adopted on the Pets page for Pet Treats (PRICES by tier), which adventures pay (src/progression/pets.gd).
Every look is drawn in code (src/ui/pet_art.gd, src/ui/pet_maker.gd) and every sound made in code (sound_synth.gd).
"""
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import card_wording  # noqa: E402  (texts in the words tools/card_wording.py --fix gives them)

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
TIERS = ["common", "rare", "epic", "legendary"]
PRICES = {"common": 15, "rare": 35, "epic": 75, "legendary": 150}
FLAIR_DEFAULT = {"common": "", "rare": "", "epic": "motes", "legendary": "stars"}


# ---------- effect helpers ----------
def ab(trigger, effects, first=False, times=None, conditions=None):
    a = {"trigger": trigger, "effects": effects if isinstance(effects, list) else [effects]}
    if conditions:
        a["conditions"] = conditions
    if first or times:
        a["restriction"] = {"per_game": times or 1}
    return a


def buff(target, p, h, duration="permanent"):
    return {"op": "buff", "target": target, "power": p, "health": h, "duration": duration}


def grant(target, kw, duration="permanent"):
    return {"op": "grant_keyword", "target": target, "keyword": kw, "duration": duration}


def dmg(target, n):
    return {"op": "damage", "target": target, "amount": n}


def heal(target, n):
    return {"op": "heal", "target": target, "amount": n}


def draw(n):
    return {"op": "draw", "amount": n}


def rule(kw, r, n, on=None):
    e = {"op": "keyword_rule", "keyword": kw, "rule": r, "amount": n}
    if on:
        e["on"] = on
    return e


def perk(text, abilities=(), run=None, after_win=None, after_elite=None, after_boss=None, on_gain=None):
    p = {"text": text, "abilities": list(abilities)}
    for k, v in (("run", run), ("after_win", after_win), ("after_elite", after_elite), ("after_boss", after_boss), ("on_gain", on_gain)):
        if v:
            p[k] = v
    return p


# ---------- sound helpers (src/ui/sound_synth.gd voices) ----------
def call(v, root, notes, gap=0.08, length=0.25):
    return {"v": v, "root": root, "notes": notes, "gap": gap, "len": length, "gain": 0.36}


# ---------- the pets ----------
# kind, name, species, tier, flavour text, unlock (None = adopt with treats), look, call, perk name, perk
P = []


def pet(kind, name, species, tier, text, look, snd, perk_name, pk, unlock=None):
    P.append({"kind": kind, "name": name, "species": species, "tier": tier, "text": text, "look": look, "call": snd,
              "perk_name": perk_name, "perk": pk, "unlock": unlock})


HAND = {}   # the eleven hand-drawn pets of PR 221 have no recipe

# ======================= COMMON (40) =======================
# Pebble and Harry are Legendary (Thomas, 2026-12-08: "make sure Harry and the penguin are in a high tier"); their
# perks only grew (Pebble was +1|+1 on the first summon, Harry healed 2 after a win).
pet("pebble", "Pebble", "penguin", "legendary", "A penguin chick in a frost-blue scarf. Waddles about, and belly-slides when it gets bored.", HAND,
    call("chirp", 79, [0, 4]), "Pebble's Belly Flop",
    perk("When you summon an ally, grant it +1|+1. The first one each battle also gets Barrier.",
         [ab("ally_summoned", buff("event_unit", 1, 1)), ab("ally_summoned", grant("event_unit", "barrier"), first=True)]),
    unlock={"default": True})
pet("ripple", "Ripple", "otter", "common", "A river otter with a rune-lit stone it never lets go of. Tosses it up to show off.", HAND,
    call("squeak", 81, [0, 3, 0]), "Ripple's Shiny Stones",
    perk("After each battle you win, gain 6 gold.", after_win={"gold": 6}), unlock={"default": True})
pet("harry", "Harry", "hamster", "legendary", "A golden hamster with cheeks full of seeds. Runs laps in his little wheel when nobody is looking.", HAND,
    call("squeak", 86, [0, 2, 4]), "Harry's Cheek Pouches",
    perk("Game Start: Draw 1. After each battle you win, heal your Nexus 6 and raise its max health by 2.",
         [ab("game_start", draw(1))], after_win={"heal": 6, "max_nexus": 2}), unlock={"achievement": "base:q_a_cards500"})
pet("bramble", "Bramble", "hedgehog", "common", "A hedgehog who carries a berry on its spines and curls into a ball to roll about.", HAND,
    call("squeak", 76, [0, -2]), "Bramble's Prickles",
    perk("When your Nexus first falls to half health in a battle, grant all allies +0|+2.", [ab("nexus_half", buff("all_allies", 0, 2))]),
    unlock={"achievement": "base:q_a_blocks300"})
pet("bloop", "Bloop", "slime", "common", "A jelly slime full of drifting bubbles. Wobbles constantly, bounces when happy.", HAND,
    call("bubble", 64, [0, 5, 9]), "Bloop's Wobble",
    perk("The first time an ally dies each battle, draw 1.", [ab("ally_dies", draw(1), first=True)]), unlock={"achievement": "base:q_a_single10"})

pet("pip", "Pip", "field mouse", "common", "A field mouse with a crumb always tucked behind one ear.",
    {"body": "sit", "col": "#9a8270", "belly": "#efe2d0", "ears": "mouse", "inner": "#f0a8b8", "face": "nose", "mouth": "cat",
     "tail": "thin", "marks": ["belly", "whiskers"], "eye": "#5a3a2a", "aura": "#e8c8a0", "trick": "dig", "size": 0.9},
    call("squeak", 88, [0, 3]), "Pip's Crumb Stash", perk("Start each adventure with 15 more gold.", on_gain={"gold": 15}))
pet("nib", "Nib", "kitten", "common", "A striped kitten with a brass bell. Pounces on anything that moves, including its own tail.",
    {"body": "sit", "col": "#c88a4a", "belly": "#f4e2c8", "ears": "cat", "face": "nose", "mouth": "cat", "tail": "curl",
     "marks": ["belly", "stripes", "whiskers"], "extras": ["bell"], "eye": "#70c060", "aura": "#ffc080", "trick": "hop"},
    call("mew", 76, [0, 2]), "Nib's Pounce",
    perk("The first time an ally kills a unit each battle, grant it +1|+0.", [ab("ally_kills", buff("event_unit", 1, 0), first=True)]))
pet("biscuit", "Biscuit", "puppy", "common", "A floppy-eared puppy with a red collar. Its tail never stops wagging.",
    {"body": "sit", "col": "#d8a868", "belly": "#f4e6d0", "ears": "floppy", "dark": "#9a6a38", "face": "snout", "mouth": "tongue",
     "tail": "puff", "accent": "#f4e6d0", "marks": ["belly"], "extras": ["collar"], "eye": "#6a4020", "aura": "#ffd8a0", "trick": "wag"},
    call("yip", 72, [0, 0], gap=0.14), "Biscuit's Guard Duty",
    perk("The first time an ally blocks each battle, grant it +0|+2.", [ab("ally_blocks", buff("event_unit", 0, 2), first=True)]))
pet("dewdrop", "Dewdrop", "pond frog", "common", "A pond frog with a flower on its head. Blows bubbles when it's thinking.",
    {"body": "frog", "col": "#6ab05a", "belly": "#e8f4c0", "face": "flat", "mouth": "smile", "marks": ["spots"], "accent": "#4a8a3a",
     "extras": ["flower"], "hat": "#ff9ac0", "eye": "#c8a030", "aura": "#a0e090", "trick": "bubbles"},
    call("croak", 52, [0, 0], gap=0.16), "Dewdrop's Lily Pad",
    perk("Round End: Heal your weakest ally 1.", [ab("round_end", heal("weakest_ally", 1))]))
pet("tumble", "Tumble", "chick", "common", "A round yellow chick with a sprout on its head. Falls over a lot, gets up again.",
    {"body": "bird", "col": "#f0d040", "belly": "#fff4c0", "accent": "#f08a30", "face": "beak", "extras": ["sprout"],
     "eye": "#4a3010", "aura": "#fff0a0", "trick": "hop", "size": 0.9},
    call("chirp", 88, [0, 5, 0], gap=0.06), "Tumble's Head Start",
    perk("The first time you summon an ally each battle, grant it Quick Attack.", [ab("ally_summoned", grant("event_unit", "quick_attack"), first=True)]))
pet("puddle", "Puddle", "duckling", "common", "A duckling that finds every puddle on the road, and jumps in.",
    {"body": "bird", "col": "#f4e070", "belly": "#fff8d0", "accent": "#f0903a", "face": "bill", "eye": "#3a2a10", "aura": "#a0d8ff",
     "extras": ["scarf"], "hat": "#4a9ae0",
     "trick": "bubbles", "size": 0.92},
    call("honk", 74, [0, 0], gap=0.12), "Puddle's Splash",
    perk("After each elite battle you win, gain 10 gold.", after_elite={"gold": 10}))
pet("sorrel", "Sorrel", "red squirrel", "common", "A red squirrel in an acorn cap, forever counting its acorns.",
    {"body": "sit", "col": "#c0603a", "belly": "#f4dcc0", "ears": "tufts", "face": "nose", "mouth": "fang", "tail": "fluffy",
     "accent": "#f4dcc0", "marks": ["belly"], "extras": ["acorn"], "eye": "#3a2010", "aura": "#ffb080", "trick": "juggle"},
    call("squeak", 84, [0, 7, 0], gap=0.05), "Sorrel's Acorn Hoard", perk("Start each adventure with 1 reroll.", on_gain={"rerolls": 1}))
pet("muffin", "Muffin", "guinea pig", "common", "A round guinea pig with a ginger patch. Squeaks when it hears a bag rustle.",
    {"body": "sit", "col": "#e8dccc", "belly": "#fff6ea", "ears": "bear", "inner": "#e0a0a0", "face": "nose", "mouth": "cat",
     "accent": "#d0884a", "marks": ["patch", "cheeks"], "eye": "#2a1a10", "aura": "#ffe0c0", "trick": "wiggle", "size": 0.92},
    call("squeak", 90, [0, 0, 2], gap=0.07), "Muffin's Cosy Nest", perk("Rest stops heal you 15% more.", run={"heal_percent": 15}))
pet("thimble", "Thimble", "snail", "common", "A snail with a swirl of a shell. Slow, but never late.",
    {"body": "shell", "col": "#b8c08a", "accent": "#c08a50", "ears": "antenna", "dark": "#7a8050", "face": "flat", "mouth": "smile",
     "eye": "#3a4020", "aura": "#d8e0a0", "trick": "peek"},
    call("drip", 72, [0, 4]), "Thimble's Shell",
    perk("The first time your Nexus takes damage each battle, heal it 2.", [ab("nexus_damaged", heal("own_nexus", 2), first=True)]))
pet("clover", "Clover", "lamb", "common", "A woolly lamb with a bell. Its fleece is softer than it looks.",
    {"body": "sit", "col": "#f0ece4", "head": "#e8dcd0", "belly": "#ffffff", "ears": "floppy", "dark": "#c8b8a8", "face": "muzzle",
     "mouth": "smile", "extras": ["fluff", "bell"], "collar": "#5aa05a", "eye": "#5a4a3a", "aura": "#e8ffe0", "trick": "hop"},
    call("coo", 64, [0, 2, 0], gap=0.1, length=0.35), "Clover's Wool", perk("Start each adventure with 3 more max Nexus health.", on_gain={"max_nexus": 3}))
pet("moss", "Moss", "turtle", "common", "A little turtle with moss on its shell. Ducks its head in when it's shy.",
    {"body": "shell", "col": "#8ab070", "accent": "#5a7a3a", "face": "flat", "mouth": "smile", "eye": "#2a3a1a", "aura": "#b0e090",
     "extras": ["sprout"], "trick": "peek"},
    call("wood", 60, [0, 3]), "Moss's Shelter",
    perk("When your Nexus first falls to half health in a battle, heal it 3.", [ab("nexus_half", heal("own_nexus", 3))]))
pet("glim", "Glim", "firefly", "common", "A firefly whose tail glows brighter when it's happy.",
    {"body": "bug", "col": "#5a4a3a", "head": "#4a3a30", "dark": "#2a2018", "ears": "antenna", "accent": "#ffe060", "wings": "fairy",
     "wing_col": "#c0e0ff", "marks": ["patch"], "face": "flat", "mouth": "smile", "eye": "#ffe060", "aura": "#ffe880", "trick": "sparkle"},
    call("trill", 88, [0, 2, 0, 2], gap=0.04), "Glim's Night Light",
    perk("Round Start: Grant your weakest ally +1|+0 this round.", [ab("round_start", buff("weakest_ally", 1, 0, "round"))]))
pet("dot", "Dot", "ladybird", "common", "A ladybird with seven spots and a lot of opinions.",
    {"body": "bug", "col": "#d03a3a", "head": "#2a1a20", "dark": "#1a1014", "ears": "antenna", "accent": "#1a1014", "marks": ["spots"],
     "face": "flat", "mouth": "smile", "eye": "#ffffff", "aura": "#ff9090", "trick": "float"},
    call("trill", 84, [0, 3], gap=0.05), "Dot's Lucky Spots",
    perk("The first time an enemy dies each battle, draw 1.", [ab("enemy_dies", draw(1), first=True)]))
pet("sprig", "Sprig", "sprout sprite", "common", "A little green sprite with a sprout for a hat. It hums to the plants.",
    {"body": "blob", "col": "#7ac060", "ears": "leaf", "accent": "#5aa040", "extras": ["sprout"], "eye": "#2a5a1a", "aura": "#b0f090",
     "trick": "leaves", "alpha": 0.95},
    call("pluck", 72, [0, 4, 7]), "Sprig's Green Thumb",
    perk("Round End: Grant your weakest ally +0|+1.", [ab("round_end", buff("weakest_ally", 0, 1))]))
pet("pudding", "Pudding", "caramel slime", "common", "A wobbly caramel slime with a dollop of cream on top.",
    {"body": "blob", "col": "#d89a50", "accent": "#fff4e0", "marks": ["patch"], "extras": ["cream"], "eye": "#5a2a10", "aura": "#ffd090",
     "trick": "wiggle"},
    call("bubble", 58, [0, 3, 7]), "Pudding's Sweet Tooth",
    perk("The first time you cast a spell each battle, heal your Nexus 2.", [ab("spell_cast", heal("own_nexus", 2), first=True)]))
pet("moppet", "Moppet", "mole", "common", "A velvet mole in round glasses. Digs for treasure, finds mostly worms.",
    {"body": "sit", "col": "#4a3a40", "belly": "#6a5a60", "face": "nose", "mouth": "smile", "extras": ["glasses"], "eye": "#2a1a1a",
     "aura": "#c0a0b0", "trick": "dig"},
    call("squeak", 70, [0, -3]), "Moppet's Digging", perk("After each battle you win, gain 3 gold and heal your Nexus 1.", after_win={"gold": 3, "heal": 1}))
pet("cobble", "Cobble", "rock pup", "common", "A pup made of river stones with a crystal growing on its back.",
    {"body": "sit", "col": "#8a8a90", "belly": "#a8a8b0", "ears": "floppy", "dark": "#5a5a64", "face": "snout", "mouth": "smile",
     "tail": "puff", "accent": "#9ad0ff", "extras": ["crystals"], "eye": "#6ac0ff", "aura": "#a0c8ff", "trick": "wag"},
    call("wood", 52, [0, 0, 5], gap=0.09), "Cobble's Thick Skin",
    perk("The first time an ally survives damage each battle, grant it +1|+1.", [ab("ally_survives_damage", buff("event_unit", 1, 1), first=True)]))
pet("wren", "Wren", "songbird", "common", "A tiny brown songbird that knows one song and sings it every morning.",
    {"body": "bird", "col": "#a07a50", "belly": "#f0dcc0", "accent": "#e0a040", "face": "beak", "ears": "crest", "tail": "fan",
     "eye": "#2a1a10", "aura": "#ffd8a0", "trick": "notes", "size": 0.9},
    call("chirp", 91, [0, 4, 7, 4], gap=0.05), "Wren's Morning Song",
    perk("When your champion levels up, heal your Nexus 3.", [ab("champion_levels_up", heal("own_nexus", 3))]))
pet("buzz", "Buzz", "bumblebee", "common", "A fuzzy bumblebee, much too round to fly. It flies anyway.",
    {"body": "bug", "col": "#f0c030", "head": "#2a2018", "dark": "#1a1410", "ears": "antenna", "accent": "#ffe060", "wings": "fairy",
     "wing_col": "#e0f0ff", "marks": ["stripes"], "face": "flat", "mouth": "smile", "eye": "#ffffff", "aura": "#ffe070", "trick": "float"},
    call("trill", 66, [0, 1, 0, 1], gap=0.03), "Buzz's Busy Wings",
    perk("The first time an ally attacks each battle, grant it +1|+0.", [ab("ally_attacks", buff("event_unit", 1, 0), first=True)]))
pet("nutmeg", "Nutmeg", "chipmunk", "common", "A striped chipmunk who keeps its savings in its cheeks.",
    {"body": "sit", "col": "#b07a4a", "belly": "#f4e2c8", "ears": "bear", "face": "nose", "mouth": "fang", "tail": "fluffy",
     "accent": "#4a2a18", "marks": ["belly", "stripes", "cheeks"], "eye": "#2a1a10", "aura": "#ffc890", "trick": "juggle", "size": 0.9},
    call("squeak", 86, [0, 5, 0, 5], gap=0.05), "Nutmeg's Savings", perk("After each boss battle you win, gain 20 gold.", after_boss={"gold": 20}))
pet("pollywog", "Pollywog", "tadpole", "common", "A tadpole with tiny new legs it hasn't learned to use yet.",
    {"body": "fish", "col": "#5a6a8a", "belly": "#a8b8d0", "accent": "#7a8aa8", "face": "flat", "mouth": "smile", "eye": "#c0d0ff",
     "aura": "#90b0ff", "trick": "bubbles", "size": 0.85},
    call("bubble", 70, [0, 7]), "Pollywog's Ripples",
    perk("The first time you cast a spell each battle, gain 1 spell mana.", [ab("spell_cast", {"op": "gain_spell_mana", "amount": 1}, first=True)]))
pet("patches", "Patches", "calico cat", "common", "A calico cat that naps in sunbeams and steals your seat.",
    {"body": "sit", "col": "#f0e8dc", "belly": "#ffffff", "ears": "cat", "face": "nose", "mouth": "cat", "tail": "curl",
     "accent": "#d08040", "marks": ["patch", "whiskers"], "eye": "#e0b030", "aura": "#ffd8b0", "trick": "yawn"},
    call("mew", 79, [0, 3, 0]), "Patches' Sunbeam",
    perk("The first time an ally strikes the enemy Nexus each battle, draw 1.", [ab("ally_strikes_nexus", draw(1), first=True)]))
pet("barley", "Barley", "piglet", "common", "A pink piglet with a curly tail. Loves mud, apples and you.",
    {"body": "sit", "col": "#f0a8b0", "belly": "#ffd0d4", "ears": "floppy", "dark": "#d07a88", "face": "muzzle", "mouth": "smile",
     "tail": "curl", "marks": ["belly"], "eye": "#4a2a2a", "aura": "#ffc0c8", "trick": "wiggle"},
    call("honk", 62, [0, 2], gap=0.1), "Barley's Lucky Snout", perk("Gold from battles is 10% higher.", run={"gold_percent": 10}))
pet("honey", "Honey", "bear cub", "common", "A bear cub with sticky paws and a big yawn.",
    {"body": "sit", "col": "#8a5a30", "belly": "#e0b880", "ears": "bear", "face": "muzzle", "mouth": "smile", "marks": ["belly"],
     "eye": "#2a1a10", "aura": "#ffc070", "trick": "yawn"},
    call("growl", 48, [0, 2], gap=0.12, length=0.35), "Honey's Bear Hug",
    perk("Round End: If you have 3 or more allies, heal your Nexus 1.",
         [ab("round_end", heal("own_nexus", 1), conditions=[{"type": "compare", "left": {"count": "allies"}, "op": ">=", "right": 3}])]))
pet("marble", "Marble", "koi", "common", "A white and orange koi who has seen your future in the pond. It was nice.",
    {"body": "fish", "col": "#f4f0ea", "belly": "#ffffff", "accent": "#f08a3a", "marks": ["spots"], "face": "flat", "mouth": "open",
     "eye": "#2a2a3a", "aura": "#ffc8a0", "trick": "bubbles"},
    call("bubble", 66, [0, 4, 7, 12]), "Marble's Pond Vision",
    perk("Game Start: Foresee 2.", [ab("game_start", {"op": "foresee", "amount": 2})]))
pet("pickle", "Pickle", "gecko", "common", "A bright green gecko that licks its own eyeball. Charming.",
    {"body": "sit", "col": "#7ac040", "belly": "#e0f0a0", "face": "flat", "mouth": "tongue", "tail": "thin", "marks": ["spots"],
     "accent": "#f0e060", "eye": "#f0a020", "aura": "#c0f080", "trick": "flick", "eyes": 1.15},
    call("chirp", 80, [0, -2, 0], gap=0.04), "Pickle's Spare Tail",
    perk("The first time an ally dies each battle, grant your weakest ally +1|+1.", [ab("ally_dies", buff("weakest_ally", 1, 1), first=True)]))
pet("tuck", "Tuck", "puffin", "common", "A puffin with a bright beak and a serious face. Secretly very silly.",
    {"body": "bird", "col": "#2a2a34", "belly": "#f4f4f0", "accent": "#f07a30", "face": "beak", "eye": "#2a2a3a", "aura": "#a0c0ff",
     "marks": ["brows"], "trick": "hop"},
    call("honk", 70, [0, 5], gap=0.1), "Tuck's Big Day",
    perk("When your champion levels up, grant all allies +0|+1.", [ab("champion_levels_up", buff("all_allies", 0, 1))]))
pet("bean", "Bean", "fruit bat", "common", "A fruit bat no bigger than a plum. Hangs upside down to think.",
    {"body": "sit", "col": "#5a4060", "belly": "#8a6a80", "ears": "cat", "inner": "#c08aa0", "face": "nose", "mouth": "fang",
     "wings": "bat", "wing_col": "#6a4a70", "eye": "#ffb0d0", "aura": "#d0a0ff", "trick": "flick", "size": 0.9},
    call("squeak", 93, [0, 2, 0], gap=0.04), "Bean's Night Snack",
    perk("The first time an ally kills a unit each battle, heal your Nexus 2.", [ab("ally_kills", heal("own_nexus", 2), first=True)]))
pet("sootling", "Sootling", "soot sprite", "common", "A ball of chimney soot with two bright eyes. Leaves little smudges.",
    {"body": "blob", "col": "#2a2830", "marks": ["wavy"], "eye": "#ffffff", "aura": "#a0a0c0", "trick": "hop", "alpha": 0.95},
    call("crackle", 60, [0]), "Sootling's Smudge",
    perk("Round End: Deal 1 to the weakest enemy.", [ab("round_end", dmg("weakest_enemy", 1))]))
pet("teacup", "Teacup", "teapot golem", "common", "A walking teapot that pours you a cup when you look tired.",
    {"body": "bot", "col": "#f0eae0", "dark": "#c0b0a0", "accent": "#7ac0e0", "ears": "nubs", "eye": "#7ac0e0", "aura": "#c0e8ff",
     "marks": ["heart"], "trick": "puff"},
    call("beep", 76, [0, 7]), "Teacup's Warm Brew",
    perk("The first time you heal each battle, draw 1.", [ab("you_heal", draw(1), first=True)]))
pet("turnip", "Turnip", "turnip sprite", "common", "A turnip that pulled itself out of the ground to come with you.",
    {"body": "blob", "col": "#f0e8f0", "accent": "#c06ac0", "marks": ["patch"], "extras": ["sprout"], "eye": "#4a2a4a", "aura": "#e0b0e0",
     "trick": "wiggle"},
    call("pluck", 64, [0, 3]), "Turnip's Deep Roots",
    perk("The first time you summon an ally each battle, grant it Regeneration.", [ab("ally_summoned", grant("event_unit", "regeneration"), first=True)]))
pet("dozy", "Dozy", "dormouse", "common", "A dormouse who sleeps through most of the adventure and wakes up for the good bits.",
    {"body": "sit", "col": "#d0a070", "belly": "#f4e6d0", "ears": "mouse", "inner": "#f0b0b0", "face": "nose", "mouth": "smile",
     "tail": "fluffy", "accent": "#f4e6d0", "marks": ["belly"], "extras": ["candle"], "eye": "#3a2010", "aura": "#ffe0b0", "trick": "yawn",
     "size": 0.88},
    call("squeak", 82, [0, -2, -4], gap=0.1), "Dozy's Second Wind",
    perk("When your Nexus first falls to half health in a battle, draw 2.", [ab("nexus_half", draw(2))]))
pet("kip", "Kip", "kiwi bird", "common", "A round brown kiwi with a long nose for finding things.",
    {"body": "bird", "col": "#8a6a40", "belly": "#a8885a", "accent": "#e0c890", "face": "beak", "eye": "#1a1410", "aura": "#e0c890",
     "trick": "dig"},
    call("chirp", 72, [0, 7, 12], gap=0.06), "Kip's Sharp Nose",
    perk("The first time an enemy dies each battle, grant your strongest ally +1|+0.", [ab("enemy_dies", buff("strongest_ally", 1, 0), first=True)]))
pet("toffee", "Toffee", "fawn", "common", "A spotted fawn on wobbly legs, quicker than it looks.",
    {"body": "sit", "col": "#c08a50", "belly": "#f4e2c8", "ears": "cat", "inner": "#f0c0a0", "face": "muzzle", "mouth": "smile",
     "tail": "puff", "accent": "#fff4e0", "marks": ["spots"], "eye": "#2a1a10", "aura": "#ffd8a0", "trick": "flick"},
    call("coo", 74, [0, 4], gap=0.1), "Toffee's Quick Feet",
    perk("The first time you summon an ally each battle, grant it Elusive this round.",
         [ab("ally_summoned", grant("event_unit", "elusive", "round"), first=True)]))
pet("slink", "Slink", "ferret", "common", "A ferret in a bandit mask. Borrows things. Returns most of them.",
    {"body": "sit", "col": "#e8dcc8", "belly": "#fff6ea", "ears": "bear", "face": "nose", "mouth": "fang", "tail": "stripe",
     "marks": ["mask"], "eye": "#2a1a10", "aura": "#f0e0c0", "trick": "wiggle"},
    call("squeak", 80, [0, 4, 2], gap=0.05), "Slink's Pockets", perk("After each elite battle you win, gain 1 reroll.", after_elite={"rerolls": 1}))

# ======================= RARE (30) =======================
pet("hoot", "Hoot", "owl", "rare", "A dusk owl with gold-ringed eyes. It can turn its head nearly all the way round.", HAND,
    call("coo", 60, [0, -3], gap=0.22, length=0.4), "Hoot's Night Watch",
    perk("The first time you cast a spell each battle, draw 2.", [ab("spell_cast", draw(2), first=True)]), unlock={"achievement": "base:q_a_spells250"})
pet("fen", "Fen", "fox kit", "rare", "A fox kit with a tail bigger than itself, and a nose for a bargain.", HAND,
    call("yip", 78, [0, 5], gap=0.1), "Fen's Haggling", perk("Shop prices are 20% lower.", run={"price_percent": -20}),
    unlock={"achievement": "base:q_a_first"})
pet("mochi", "Mochi", "bunny", "rare", "A moon-grey bunny with a silver crescent on its brow. One ear never stays up.", HAND,
    call("squeak", 84, [0, 4, 7], gap=0.06), "Mochi's Soft Paws", perk("Healers heal 50% more.", run={"heal_percent": 50}),
    unlock={"achievement": "base:q_pet_pats"})
pet("nimbus", "Nimbus", "cloud lamb", "rare", "A lamb made of cloud. It rains a little when it's sad.",
    {"body": "float", "col": "#e8eef8", "ears": "floppy", "dark": "#b0bcd0", "face": "muzzle", "belly": "#ffffff", "extras": ["fluff"],
     "eye": "#6a7a9a", "aura": "#c8d8ff", "trick": "float"},
    call("coo", 67, [0, 2, 4], gap=0.12, length=0.4), "Nimbus's Soft Rain",
    perk("Round End: Heal your Nexus 2.", [ab("round_end", heal("own_nexus", 2))]))
pet("skipper", "Skipper", "seal pup", "rare", "A spotted seal pup who claps for every good choice you make.",
    {"body": "blob", "col": "#a8b0b8", "ears": "fins", "accent": "#8890a0", "face": "snout", "belly": "#d8dce0", "marks": ["spots", "whiskers"],
     "eye": "#1a1a24", "aura": "#a0d0ff", "trick": "bubbles"},
    call("honk", 68, [0, 3, 0], gap=0.08), "Skipper's Applause", perk("Card choices show 1 more option.", run={"reward_options": 1}))
pet("tansy", "Tansy", "fairy mouse", "rare", "A mouse with gauzy wings who sprinkles luck on the smallest of your allies.",
    {"body": "sit", "col": "#c8b8d8", "belly": "#f4eef8", "ears": "mouse", "inner": "#f0b0d0", "face": "nose", "mouth": "smile",
     "tail": "thin", "wings": "fairy", "wing_col": "#e0d0ff", "marks": ["belly", "whiskers"], "eye": "#7a5aa0", "aura": "#e8c8ff",
     "trick": "sparkle", "size": 0.9},
    call("chime", 86, [0, 4, 7, 12], gap=0.05), "Tansy's Fairy Dust",
    perk("Round Start: Grant your weakest ally +1|+1.", [ab("round_start", buff("weakest_ally", 1, 1))]))
pet("flurry", "Flurry", "snow kitten", "rare", "A white kitten in a knitted scarf. Its sneezes come out as snow.",
    {"body": "sit", "col": "#f4f6fa", "belly": "#ffffff", "ears": "cat", "inner": "#c0d8f0", "face": "nose", "mouth": "cat", "tail": "curl",
     "marks": ["whiskers"], "extras": ["scarf"], "hat": "#5a9ad0", "eye": "#5ab0f0", "aura": "#c0e8ff", "trick": "snow"},
    call("mew", 82, [0, 5, 3]), "Flurry's Sneeze",
    perk("The first time an ally attacks each battle, Frostbite the strongest enemy.", [ab("ally_attacks", {"op": "frostbite", "target": "strongest_enemy"}, first=True)]))
pet("inkwell", "Inkwell", "octopus", "rare", "A baby octopus who writes spells with its own ink.",
    {"body": "blob", "col": "#8a5ac0", "accent": "#d0a0ff", "marks": ["spots", "wavy"], "extras": ["glasses"], "eye": "#ffe0a0",
     "aura": "#c090ff", "trick": "bubbles"},
    call("bubble", 55, [0, 7, 3]), "Inkwell's Scroll",
    perk("Game Start: Conjure a spell.", [ab("game_start", {"op": "conjure", "card_type": "spell"})]))
pet("rosette", "Rosette", "red panda", "rare", "A red panda with a ringed tail and a sleepy smile.",
    {"body": "sit", "col": "#c0502a", "head": "#c86030", "belly": "#3a2018", "ears": "bear", "inner": "#f4e6d8", "face": "muzzle",
     "mouth": "smile", "tail": "ringed", "marks": ["belly", "blaze"], "eye": "#2a1408", "aura": "#ff9a60", "trick": "yawn"},
    call("squeak", 76, [0, 3, 7], gap=0.07), "Rosette's Lazy Afternoon", perk("After each battle you win, heal your Nexus 4.", after_win={"heal": 4}))
pet("mallow", "Mallow", "axolotl", "rare", "A pink axolotl with frilly gills and a permanent grin.",
    {"body": "frog", "col": "#f4b0c8", "belly": "#ffe0ea", "ears": "fins", "accent": "#e07aa0", "face": "flat", "mouth": "smile",
     "marks": ["freckles"], "eye": "#2a1420", "aura": "#ffb0d0", "trick": "bubbles", "eyes": 0.85},
    call("bubble", 74, [0, 4, 0, 4]), "Mallow's Regrowth",
    perk("When an ally survives damage, grant it +1|+0.", [ab("ally_survives_damage", buff("event_unit", 1, 0))]))
pet("lumen", "Lumen", "jellyfish", "rare", "A see-through jellyfish that glows in time with your heartbeat.",
    {"body": "float", "col": "#a0e0ff", "accent": "#e0a0ff", "face": "flat", "mouth": "smile", "marks": ["spots", "tentacles"], "eye": "#3a4a8a",
     "aura": "#a0f0ff", "trick": "sparkle"},
    call("glass", 79, [0, 7, 12]), "Lumen's Glow",
    perk("Round Start: Gain 1 spell mana.", [ab("round_start", {"op": "gain_spell_mana", "amount": 1})]))
pet("tock", "Tock", "clockwork bird", "rare", "A clockwork sparrow that ticks when it breathes. Never runs slow.",
    {"body": "bird", "col": "#c09a50", "belly": "#e8d8a8", "accent": "#e0b050", "face": "beak", "extras": ["goggles"], "eye": "#5ee0d0",
     "aura": "#ffe0a0", "trick": "zap"},
    call("beep", 84, [0, 0, 7], gap=0.12, length=0.12), "Tock's Steady Tick",
    perk("Round Start: Advance your landmarks 1.", [ab("round_start", {"op": "advance_countdown", "target": "all_ally_landmarks", "amount": 1})]))
pet("bolt", "Bolt", "toy robot", "rare", "A wind-up toy robot that sparks when it gets excited.",
    {"body": "bot", "col": "#5a8ac0", "dark": "#2a4060", "accent": "#ffe060", "ears": "antenna", "eye": "#ffe060", "aura": "#a0c8ff",
     "marks": ["star"], "trick": "zap"},
    call("beep", 76, [0, 4, 7, 12], gap=0.05, length=0.1), "Bolt's Spark Shower",
    perk("The first time an ally attacks each battle, deal 1 to all enemies.", [ab("ally_attacks", dmg("all_enemies", 1), first=True)]))
pet("pepper", "Pepper", "dragonfly", "rare", "A dragonfly that zips ahead and comes back to tell you what it saw.",
    {"body": "bug", "col": "#3ab08a", "head": "#2a8a6a", "dark": "#1a3a30", "accent": "#a0ffe0", "wings": "fairy", "wing_col": "#c0fff0",
     "face": "flat", "mouth": "smile", "eye": "#a0ffe0", "aura": "#80ffd0", "trick": "float", "eyes": 1.2},
    call("trill", 90, [0, 0, 0], gap=0.03), "Pepper's Scouting",
    perk("The first time you summon an ally each battle, grant it Elusive and +1|+0.",
         [ab("ally_summoned", [grant("event_unit", "elusive"), buff("event_unit", 1, 0)], first=True)]))
pet("truffle", "Truffle", "truffle pig", "rare", "A piglet in a mushroom cap with a nose for buried gold.",
    {"body": "sit", "col": "#d8a090", "belly": "#f4d0c4", "ears": "floppy", "dark": "#b07a6a", "face": "muzzle", "mouth": "smile",
     "tail": "curl", "extras": ["mushcap"], "hat": "#c04a3a", "eye": "#3a2018", "aura": "#ffc0a0", "trick": "dig"},
    call("honk", 60, [0, 4, 0], gap=0.09), "Truffle's Buried Gold", perk("After each battle you win, gain 10 gold.", after_win={"gold": 10}))
pet("juniper", "Juniper", "fawn", "rare", "A fawn in a crown of wildflowers. Flowers grow where it steps.",
    {"body": "sit", "col": "#b88050", "belly": "#f4e2c8", "ears": "cat", "inner": "#f0c0a0", "face": "muzzle", "mouth": "smile", "tail": "puff",
     "accent": "#ffffff", "marks": ["spots"], "extras": ["flower", "petals"], "hat": "#ff8ac0", "eye": "#3a2010", "aura": "#ffb0d8",
     "trick": "leaves"},
    call("coo", 76, [0, 4, 7], gap=0.09), "Juniper's Blossoms", perk("Start each adventure with 6 more max Nexus health.", on_gain={"max_nexus": 6}))
pet("saffron", "Saffron", "canary", "rare", "A golden canary whose song makes champions stand taller.",
    {"body": "bird", "col": "#ffd030", "belly": "#fff0a0", "accent": "#f09a30", "face": "beak", "ears": "crest", "tail": "fan",
     "eye": "#2a1a08", "aura": "#fff080", "trick": "notes"},
    call("chirp", 93, [0, 4, 7, 12, 7], gap=0.05), "Saffron's Anthem",
    perk("When your champion levels up, draw 2.", [ab("champion_levels_up", draw(2))]))
pet("gale", "Gale", "flying squirrel", "rare", "A flying squirrel that glides on leaf-wings and lands on your head.",
    {"body": "sit", "col": "#9a8a7a", "belly": "#f0e6d8", "ears": "bear", "face": "nose", "mouth": "smile", "tail": "fluffy",
     "accent": "#f0e6d8", "wings": "leaf", "wing_col": "#8ac060", "marks": ["belly"], "eye": "#2a1a10", "aura": "#c0f0a0", "trick": "float",
     "eyes": 1.15},
    call("squeak", 89, [0, 7, 12], gap=0.04), "Gale's Glide",
    perk("The first two allies you summon each battle get Scout.", [ab("ally_summoned", grant("event_unit", "scout"), times=2)]))
pet("mossback", "Mossback", "tortoise", "rare", "An old tortoise with a little garden on its shell. In no hurry at all.",
    {"body": "shell", "col": "#9aa070", "accent": "#6a7a40", "face": "flat", "mouth": "smile", "extras": ["sprout", "flower"], "hat": "#ffe060",
     "eye": "#2a2a1a", "aura": "#c0e0a0", "trick": "peek", "marks": ["brows"]},
    call("wood", 48, [0, 2, 4], gap=0.14), "Mossback's Patience",
    perk("When your Nexus first falls to half health in a battle, grant all allies Tough.", [ab("nexus_half", grant("all_allies", "tough"))]))
pet("wick", "Wick", "candle sprite", "rare", "A drop of candle wax with a flame for a hat. Afraid of the wind.",
    {"body": "blob", "col": "#f4ead8", "accent": "#ffb040", "extras": ["candle"], "eye": "#6a3a10", "aura": "#ffc060", "trick": "flame"},
    call("crackle", 70, [0, 7]), "Wick's Little Flame",
    perk("The first time you cast a spell each battle, deal 2 to the strongest enemy.", [ab("spell_cast", dmg("strongest_enemy", 2), first=True)]))
pet("pounce", "Pounce", "lynx kitten", "rare", "A lynx kitten with tufted ears, practising its very serious stalk.",
    {"body": "sit", "col": "#c8a878", "belly": "#f4e8d8", "ears": "tufts", "dark": "#2a1a10", "face": "nose", "mouth": "fang", "tail": "puff",
     "accent": "#2a1a10", "marks": ["spots", "whiskers"], "eye": "#c0e040", "aura": "#f0d090", "trick": "hop"},
    call("mew", 70, [0, -2]), "Pounce's Hunt",
    perk("The first time an ally kills a unit each battle, grant it Quick Attack and +1|+1.",
         [ab("ally_kills", [grant("event_unit", "quick_attack"), buff("event_unit", 1, 1)], first=True)]))
pet("bubbles", "Bubbles", "pufferfish", "rare", "A pufferfish that puffs up when anyone comes near your allies.",
    {"body": "fish", "col": "#e8d080", "belly": "#fff4d0", "accent": "#c0a040", "extras": ["spikes"], "marks": ["spots"], "face": "flat",
     "mouth": "open", "eye": "#2a2a1a", "aura": "#fff0a0", "trick": "puff"},
    call("bubble", 62, [0, 0, 12]), "Bubbles' Puff",
    perk("When an ally blocks, grant it +0|+1.", [ab("ally_blocks", buff("event_unit", 0, 1))]))
pet("scamp", "Scamp", "raccoon", "rare", "A raccoon with clever hands and an ever-growing pile of shiny things.",
    {"body": "sit", "col": "#8a8a90", "belly": "#d8d8dc", "ears": "bear", "inner": "#2a2a30", "face": "muzzle", "mouth": "fang",
     "tail": "ringed", "marks": ["mask", "belly"], "eye": "#ffe060", "aura": "#c0c0d0", "trick": "juggle"},
    call("squeak", 74, [0, 2, 4, 2], gap=0.05), "Scamp's Stash",
    perk("Start each adventure with 2 rerolls and 20 more gold.", on_gain={"rerolls": 2, "gold": 20}))
pet("mango", "Mango", "parrot chick", "rare", "A parrot chick that repeats the last thing you said, and the last card you played.",
    {"body": "bird", "col": "#3ab050", "belly": "#f0e050", "head": "#e04a3a", "accent": "#f0a030", "face": "beak", "ears": "crest",
     "tail": "fan", "eye": "#1a1a10", "aura": "#a0ff80", "trick": "notes"},
    call("chirp", 84, [0, 7, 0, 7], gap=0.07), "Mango's Echo",
    perk("The first time you play a card each battle, create a Fleeting copy of it in hand.",
         [ab("card_played", {"op": "copy_to_hand", "count": 1, "fleeting": True}, first=True)]))
pet("lilypad", "Lilypad", "frog prince", "rare", "A frog in a little gold crown. Nobody has kissed it yet.",
    {"body": "frog", "col": "#4a9a5a", "belly": "#d8f0b0", "face": "flat", "mouth": "smile", "extras": ["crown"], "eye": "#e0c040",
     "aura": "#a0e0a0", "trick": "hop", "marks": ["freckles"]},
    call("croak", 55, [0, 3, 0], gap=0.13), "Lilypad's Royal Purse", perk("Gold from battles is 25% higher.", run={"gold_percent": 25}))
pet("taffy", "Taffy", "pony foal", "rare", "A pony foal with a candy-pink mane. Gallops in circles when it wins.",
    {"body": "sit", "col": "#f0e0f0", "belly": "#ffffff", "ears": "cat", "inner": "#f0b0d0", "face": "muzzle", "mouth": "smile",
     "tail": "fluffy", "accent": "#ff8ac8", "extras": ["mane"], "eye": "#7a4a9a", "aura": "#ffb0e0", "trick": "hop"},
    call("coo", 79, [0, 4, 7, 4], gap=0.07), "Taffy's Victory Lap",
    perk("The first time an ally strikes the enemy Nexus each battle, grant all allies +1|+0.",
         [ab("ally_strikes_nexus", buff("all_allies", 1, 0), first=True)]))
pet("velvet", "Velvet", "moth", "rare", "A fluffy moth with wings like old velvet. Drawn to your lantern light.",
    {"body": "bug", "col": "#d8c8b0", "head": "#f0e8dc", "dark": "#8a7a60", "ears": "antenna", "accent": "#a08ac0", "wings": "butterfly",
     "wing_col": "#b0a0d0", "belly": "#f0e0ff", "face": "flat", "mouth": "smile", "extras": ["fluff"], "eye": "#2a1a30", "aura": "#d0c0ff",
     "trick": "float"},
    call("whoosh", 72, [0], length=0.4), "Velvet's Wing Dust",
    perk("Round Start: Grant your weakest ally Barrier this round.", [ab("round_start", grant("weakest_ally", "barrier", "round"))]))
pet("puzzle", "Puzzle", "chameleon", "rare", "A chameleon that changes colour to match whatever you need next.",
    {"body": "sit", "col": "#5ac0a0", "belly": "#c0f0e0", "face": "flat", "mouth": "smile", "tail": "curl", "marks": ["stripes"],
     "accent": "#f0a040", "ears": "crest", "eye": "#f0a040", "aura": "#a0ffd0", "trick": "spin", "eyes": 1.25},
    call("pluck", 76, [0, 3, 6, 9], gap=0.05), "Puzzle's Disguise",
    perk("Game Start: Conjure a unit.", [ab("game_start", {"op": "conjure", "card_type": "unit"})]))
pet("doodle", "Doodle", "ink sprite", "rare", "A splash of ink that escaped a map-maker's pen. It draws you better roads.",
    {"body": "blob", "col": "#4a4a9a", "accent": "#c0d8ff", "marks": ["star", "wavy", "freckles"], "eye": "#e0e8ff", "aura": "#8090ff", "trick": "sparkle"},
    call("drip", 76, [0, 5, 10]), "Doodle's Redraw", perk("After each battle you win, gain 1 reroll.", after_win={"rerolls": 1}))
pet("sunny", "Sunny", "sunflower sprite", "rare", "A sunflower that turns its face to follow your champion around.",
    {"body": "blob", "col": "#7ab040", "accent": "#ffd030", "extras": ["petals"], "marks": ["freckles"], "eye": "#4a2a10", "aura": "#ffe060",
     "trick": "sparkle"},
    call("chime", 76, [0, 4, 7]), "Sunny's Warmth",
    perk("Round Start: Heal your weakest ally 2 and grant it +0|+1.", [ab("round_start", [heal("weakest_ally", 2), buff("weakest_ally", 0, 1)])]))

# ======================= EPIC (20) =======================
pet("clank", "Clank", "clockwork pup", "epic", "A clockwork pup of brass and gears. Its key turns, its tail springs, and it puffs steam.", HAND,
    call("beep", 72, [0, 7, 4], gap=0.08, length=0.12), "Clank's Wind-Up",
    perk("When your champion levels up, grant it +2|+2 and draw 1.", [ab("champion_levels_up", [buff("event_unit", 2, 2), draw(1)])]),
    unlock={"achievement": "base:q_a_levelups25"})
pet("wisp", "Wisp", "star sprite", "epic", "A little star that fell and decided to stay. Floats in a ring of motes.", HAND,
    call("glass", 84, [0, 4, 7, 11]), "Wisp's Starlight",
    perk("Round End: Heal your Nexus 2 and grant your weakest ally +1|+1.", [ab("round_end", [heal("own_nexus", 2), buff("weakest_ally", 1, 1)])]),
    unlock={"achievement": "base:q_a_stars12"})
pet("comet", "Comet", "starry kitten", "epic", "A kitten with the night sky in its fur. Its eyes have whole galaxies in them.",
    {"body": "sit", "col": "#2a3a7a", "belly": "#4a5aa0", "ears": "cat", "inner": "#8a9aff", "face": "nose", "mouth": "cat", "tail": "curl",
     "accent": "#fff0a0", "marks": ["spots", "star", "whiskers"], "eye": "#fff0a0", "aura": "#a0b0ff", "trick": "sparkle", "flair": "stars"},
    call("mew", 81, [0, 7, 12]), "Comet's Wish", perk("Game Start: Gain 1 mana gem.", [ab("game_start", {"op": "gain_gem", "amount": 1})]))
pet("rime", "Rime", "frost wolf pup", "epic", "A wolf pup with frost on its whiskers. Its howl freezes puddles.",
    {"body": "sit", "col": "#c8d8ec", "belly": "#f4f8ff", "ears": "fox", "dark": "#5a7aa0", "inner": "#a0c0e8", "face": "snout", "mouth": "fang",
     "tail": "fluffy", "accent": "#ffffff", "extras": ["scarf"], "hat": "#3a6ab0", "eye": "#60c0ff", "aura": "#a0e0ff", "trick": "snow", "flair": "snow"},
    call("yip", 76, [0, 5, 12], gap=0.12, length=0.35), "Rime's Howl",
    perk("Round Start: Frostbite the strongest enemy.", [ab("round_start", {"op": "frostbite", "target": "strongest_enemy"})]))
pet("thistle", "Thistle", "forest stag fawn", "epic", "A fawn with tiny antlers that bloom in spring. The forest follows it.",
    {"body": "sit", "col": "#9a7a50", "belly": "#e8dcc0", "ears": "cat", "inner": "#e0c0a0", "face": "muzzle", "mouth": "smile",
     "horn": "antlers", "accent": "#8ac060", "marks": ["spots", "bloom"], "extras": ["fluff"], "eye": "#3a5a1a", "aura": "#b0f090", "trick": "leaves",
     "flair": "petals"},
    call("pluck", 67, [0, 4, 7, 12], gap=0.07), "Thistle's Grove",
    perk("Round End: Grant all allies +0|+1.", [ab("round_end", buff("all_allies", 0, 1))]))
pet("gloam", "Gloam", "shadow cat", "epic", "A cat made of dusk. You only see it when it wants you to.",
    {"body": "sit", "col": "#2a1a3a", "belly": "#3a2a50", "ears": "cat", "inner": "#7a4aa0", "face": "nose", "mouth": "cat", "tail": "curl",
     "accent": "#c080ff", "marks": ["whiskers"], "eye": "#d0a0ff", "aura": "#a060ff", "trick": "spin", "flair": "runes"},
    call("mew", 69, [0, -3, 0]), "Gloam's Hunt",
    perk("When an ally kills a unit, grant it +1|+1.", [ab("ally_kills", buff("event_unit", 1, 1))]))
pet("coral", "Coral", "seahorse", "epic", "A coral-pink seahorse who knows every current and every shortcut.",
    {"body": "coil", "col": "#f08a8a", "belly": "#ffd0c0", "ears": "fins", "accent": "#ffb0a0", "face": "snout", "mouth": "smile",
     "extras": ["bow"], "hat": "#ffe0f0", "eye": "#3a1a2a", "aura": "#ffa0b0", "trick": "bubbles", "flair": "bubbles"},
    call("bubble", 72, [0, 4, 7, 12]), "Coral's Currents",
    perk("Card choices show 1 more option and healers heal 25% more.", run={"reward_options": 1, "heal_percent": 25}))
pet("tinker", "Tinker", "brass beetle", "epic", "A beetle of brass and clockwork that fixes whatever breaks, including you.",
    {"body": "bug", "col": "#c09a40", "head": "#8a6a2a", "dark": "#4a3818", "ears": "antenna", "accent": "#5ee0d0", "extras": ["goggles"],
     "face": "flat", "mouth": "smile", "eye": "#5ee0d0", "aura": "#ffe0a0", "trick": "zap", "flair": "motes"},
    call("beep", 79, [0, 12, 7], gap=0.06, length=0.1), "Tinker's Repairs", perk("Start each adventure with 1 revive.", on_gain={"revives": 1}))
pet("blossom", "Blossom", "flower fairy", "epic", "A fairy no bigger than a rose bud. Every heal makes her bloom.",
    {"body": "float", "col": "#ffc0d8", "accent": "#ff7aa8", "wings": "fairy", "wing_col": "#ffe0f0", "extras": ["flower", "petals"],
     "hat": "#ffffff", "face": "flat", "mouth": "smile", "eye": "#c04a7a", "aura": "#ffb0d0", "trick": "hearts", "flair": "petals"},
    call("chime", 88, [0, 4, 7, 11, 12], gap=0.05), "Blossom's Bloom",
    perk("When you heal, grant your weakest ally +1|+0.", [ab("you_heal", buff("weakest_ally", 1, 0))]))
pet("nova", "Nova", "griffin chick", "epic", "A griffin chick: half eagle, half lion cub, all fluff.",
    {"body": "bird", "col": "#e0b050", "belly": "#fff0c8", "head": "#f4f0e8", "ears": "tufts", "accent": "#f09a30", "face": "beak",
     "wings": "feather", "wing_col": "#f0d8a0", "tail": "puff", "eye": "#c07a10", "aura": "#ffd070", "trick": "spin", "flair": "motes"},
    call("chirp", 76, [0, 7, 12, 7], gap=0.06), "Nova's Brave Heart",
    perk("When you summon an ally, grant it +1|+0.", [ab("ally_summoned", buff("event_unit", 1, 0))]))
pet("lantern", "Lantern", "lantern ghost", "epic", "A friendly little ghost carrying a lantern to light the way home.",
    {"body": "blob", "col": "#d8e8ff", "accent": "#ffd070", "marks": ["wavy"], "extras": ["lantern"], "eye": "#2a3a6a", "aura": "#c0d8ff",
     "trick": "float", "alpha": 0.8, "flair": "motes"},
    call("choir", 72, [0, 7], gap=0.15, length=0.5), "Lantern's Vigil",
    perk("When an ally dies, grant your strongest ally +1|+1.", [ab("ally_dies", buff("strongest_ally", 1, 1))]))
pet("kindle", "Kindle", "fire salamander", "epic", "A salamander that lives in the campfire. Its tail is still burning.",
    {"body": "coil", "col": "#c03a2a", "belly": "#ffb050", "ears": "flame", "accent": "#ff8a3a", "tail": "flame", "face": "snout", "mouth": "smile",
     "marks": ["spots"], "eye": "#ffe060", "aura": "#ff8a3a", "trick": "flame", "flair": "embers"},
    call("crackle", 64, [0, 7, 12]), "Kindle's Sparks",
    perk("Impact deals 1 more. The first ally you summon each battle gets Impact.",
         [ab("game_start", rule("impact", "damage", 1)), ab("ally_summoned", grant("event_unit", "impact"), first=True)]))
pet("tempest", "Tempest", "storm lamb", "epic", "A thundercloud lamb. Every so often it crackles with lightning.",
    {"body": "float", "col": "#5a6080", "ears": "floppy", "dark": "#3a3a58", "face": "muzzle", "belly": "#8a90b0", "tail": "bolt",
     "accent": "#ffe060", "extras": ["fluff"], "eye": "#ffe060", "aura": "#a0a0ff", "trick": "zap", "flair": "runes"},
    call("zap", 64, [0, 7], gap=0.1), "Tempest's Thunder",
    perk("Round Start: Deal 1 to all enemies.", [ab("round_start", dmg("all_enemies", 1))]))
pet("toadstool", "Toadstool", "mushroom golem", "epic", "A golem grown from a ring of mushrooms. Little sprouts follow it.",
    {"body": "sit", "col": "#d8c8b0", "belly": "#f0e6d8", "face": "flat", "mouth": "smile", "extras": ["mushcap", "sprout"], "hat": "#c03a3a",
     "accent": "#8ac060", "marks": ["freckles"], "eye": "#3a2a1a", "aura": "#c0f0a0", "trick": "dig", "flair": "motes"},
    call("wood", 55, [0, 5, 7], gap=0.1), "Toadstool's Spores",
    perk("Regeneration allies grow +1|+0 each Round End. The first ally you summon each battle gets Regeneration.",
         [ab("game_start", rule("regeneration", "grow", 1)), ab("ally_summoned", grant("event_unit", "regeneration"), first=True)]))
pet("quartz", "Quartz", "crystal turtle", "epic", "A turtle whose shell is a cluster of amethyst. Nothing gets through it.",
    {"body": "shell", "col": "#b0a0d0", "accent": "#8a6ac0", "face": "flat", "mouth": "smile", "extras": ["crystals"], "eye": "#4a2a7a",
     "aura": "#c0a0ff", "trick": "sparkle", "flair": "motes"},
    call("glass", 72, [0, 7, 12, 19], gap=0.06), "Quartz's Bulwark",
    perk("Your Nexus takes 1 less damage from each hit.", [ab("game_start", rule("nexus", "tough", 1))]))
pet("dapper", "Dapper", "gentleman toad", "epic", "A toad in a top hat and monocle. Drives a very hard bargain.",
    {"body": "frog", "col": "#6a8a4a", "belly": "#d8e0a0", "face": "flat", "mouth": "smile", "extras": ["tophat", "monocle"], "hat": "#2a2a3a",
     "accent": "#c04a4a", "eye": "#c0a030", "aura": "#d0e0a0", "trick": "hop", "flair": "motes"},
    call("croak", 50, [0, 7, 0], gap=0.12), "Dapper's Bargains",
    perk("Shop prices are 25% lower. After each battle you win, gain 5 gold.", run={"price_percent": -25}, after_win={"gold": 5}))
pet("seraph", "Seraph", "halo bunny", "epic", "A white bunny with feathered wings and a halo. It watches over you.",
    {"body": "sit", "col": "#f8f4ff", "belly": "#ffffff", "ears": "bunny", "inner": "#ffd0e0", "face": "nose", "mouth": "smile", "tail": "puff",
     "accent": "#ffffff", "wings": "feather", "wing_col": "#f4f0ff", "extras": ["halo"], "eye": "#a080ff", "aura": "#fff0c0", "trick": "float",
     "flair": "motes"},
    call("choir", 79, [0, 4, 7], gap=0.12, length=0.5), "Seraph's Guard",
    perk("The first blow that would destroy your Nexus each battle leaves it at 1.", [ab("game_start", rule("nexus", "shield", 1))]))
pet("gizmo", "Gizmo", "floating eye-bot", "epic", "A floating brass orb with one big curious eye.",
    {"body": "float", "col": "#a08a5a", "accent": "#ff6a5a", "ears": "antenna", "face": "flat", "mouth": "smile", "marks": ["cyclops"],
     "eye": "#ff6a5a", "aura": "#ffb090", "trick": "zap", "flair": "runes"},
    call("beep", 88, [0, -5, 0], gap=0.05, length=0.08), "Gizmo's Zapper",
    perk("When you cast a spell, deal 1 to the weakest enemy.", [ab("spell_cast", dmg("weakest_enemy", 1))]))
pet("mistral", "Mistral", "wind sprite", "epic", "A whirl of green wind with a face. Pushes your allies forward.",
    {"body": "float", "col": "#a0e0c0", "accent": "#e0fff0", "ears": "leaf", "face": "flat", "mouth": "open", "eye": "#2a6a4a",
     "aura": "#a0ffd0", "trick": "spin", "flair": "aurora"},
    call("whoosh", 76, [0], length=0.5), "Mistral's Tailwind",
    perk("When an ally attacks, grant it +1|+0 this round.", [ab("ally_attacks", buff("event_unit", 1, 0, "round"))]))
pet("ruby", "Ruby", "gem lizard", "epic", "A lizard with rubies down its back. Sheds a gem now and then.",
    {"body": "sit", "col": "#c03a4a", "belly": "#f0a0a8", "face": "flat", "mouth": "smile", "tail": "thin", "extras": ["crystals"],
     "accent": "#ff6a8a", "marks": ["gem"], "eye": "#ffd060", "aura": "#ff7a9a", "trick": "sparkle", "flair": "motes"},
    call("glass", 79, [0, 4, 7]), "Ruby's Shed Gems",
    perk("After each battle you win, gain 12 gold and heal your Nexus 3.", after_win={"gold": 12, "heal": 3}))

# ======================= LEGENDARY (10) =======================
pet("cinder", "Cinder", "dragon hatchling", "legendary", "A dragon hatchling with an ember-lit belly. Puffs smoke rings and sparks.", HAND,
    call("growl", 55, [0, 7, 12], gap=0.1, length=0.35), "Cinder's Ember Heart",
    perk("Your spells deal 1 more damage. When an ally attacks, deal 1 to the strongest enemy.",
         [ab("game_start", rule("spells", "damage", 1)), ab("ally_attacks", dmg("strongest_enemy", 1))]),
    unlock={"achievement": "base:q_a_nm1"})
pet("solenne", "Solenne", "phoenix chick", "legendary", "A phoenix chick wrapped in sunfire. It has been reborn more times than it can count.",
    {"body": "bird", "col": "#e05a2a", "belly": "#ffd060", "head": "#f07a30", "accent": "#ffd040", "face": "beak", "ears": "crest",
     "tail": "flame", "wings": "feather", "wing_col": "#ff9a40", "extras": ["halo"], "eye": "#ffe080", "aura": "#ffa040", "trick": "flame",
     "flair": "embers"},
    call("chirp", 79, [0, 4, 7, 12, 16], gap=0.06), "Solenne's Rebirth",
    perk("Start each adventure with 2 revives. The first blow that would destroy your Nexus each battle leaves it at 1.",
         [ab("game_start", rule("nexus", "shield", 1))], on_gain={"revives": 2}))
pet("lunara", "Lunara", "moon fox", "legendary", "A silver fox with a crescent moon on its brow. Spells come easier when it's near.",
    {"body": "sit", "col": "#d0d8f0", "belly": "#f4f6ff", "ears": "fox", "dark": "#5a6aa0", "inner": "#b0c0f0", "face": "snout", "mouth": "smile",
     "tail": "fluffy", "accent": "#fff4c0", "marks": ["crescent"], "eye": "#a0b0ff", "aura": "#c0d0ff", "trick": "sparkle", "flair": "stars"},
    call("glass", 76, [0, 7, 12, 19, 24], gap=0.07), "Lunara's Moonlight",
    perk("Your spells deal 1 more damage. Round Start: Gain 1 spell mana.",
         [ab("game_start", rule("spells", "damage", 1)), ab("round_start", {"op": "gain_spell_mana", "amount": 1})]))
pet("aurum", "Aurum", "golden lion cub", "legendary", "A lion cub with a golden mane and a tiny crown. Born to lead.",
    {"body": "sit", "col": "#e0a840", "belly": "#f8e0a8", "ears": "bear", "face": "muzzle", "mouth": "fang", "tail": "thin",
     "accent": "#c06a20", "extras": ["mane", "crown"], "eye": "#a05a10", "aura": "#ffd060", "trick": "yawn", "flair": "motes"},
    call("growl", 52, [0, 0, 7], gap=0.12, length=0.4), "Aurum's Pride",
    perk("Your units have Everywhere +1|+1.", [ab("game_start", dict(buff("all_allies", 1, 1), everywhere=True))]))
pet("pearl", "Pearl", "whale calf", "legendary", "A baby whale with a pearl on a string. Its song calms the sea.",
    {"body": "fish", "col": "#4a7ac0", "belly": "#d0e8ff", "accent": "#a0d0ff", "ears": "nubs", "tail": "fin", "face": "flat", "mouth": "smile",
     "extras": ["bow"], "hat": "#f4f0ff", "eye": "#1a2a4a", "aura": "#80c0ff",
     "trick": "bubbles", "flair": "bubbles"},
    call("choir", 55, [0, 5, 7, 12], gap=0.15, length=0.6), "Pearl's Tide Song",
    perk("Start each adventure with 15 more max Nexus health. Round End: Heal your Nexus 2.",
         [ab("round_end", heal("own_nexus", 2))], on_gain={"max_nexus": 15}))
pet("eon", "Eon", "star whale", "legendary", "A whale that swims through the night sky. What it gives you, you keep.",
    {"body": "fish", "col": "#2a3a8a", "belly": "#4a5ab0", "accent": "#fff0a0", "marks": ["spots", "star"], "face": "flat", "mouth": "smile",
     "tail": "fin",
     "eye": "#fff0a0", "aura": "#8090ff", "trick": "sparkle", "flair": "aurora"},
    call("choir", 48, [0, 7, 12, 16], gap=0.18, length=0.7), "Eon's Endless Night",
    perk("Round buffs on your allies stay for good. Game Start: Gain 1 mana gem.",
         [ab("game_start", [rule("buffs", "stay", 1), {"op": "gain_gem", "amount": 1}])]))
pet("sylvan", "Sylvan", "ancient tree turtle", "legendary", "A turtle with a whole little forest on its shell, older than the oldest road.",
    {"body": "shell", "col": "#6a8a4a", "accent": "#5a3a20", "face": "flat", "mouth": "smile", "extras": ["sprout", "flower", "leafhat"],
     "hat": "#ffb0d0", "marks": ["brows"], "eye": "#3a5a1a", "aura": "#a0f080", "trick": "leaves", "flair": "petals"},
    call("wood", 43, [0, 7, 12, 19], gap=0.16), "Sylvan's Old Growth",
    perk("Round End: Grant all allies +1|+1.", [ab("round_end", buff("all_allies", 1, 1))]))
pet("zephyr", "Zephyr", "sky serpent", "legendary", "A feathered sky serpent that knows every road and every merchant.",
    {"body": "coil", "col": "#5ac0c0", "belly": "#e0fff8", "ears": "crest", "accent": "#ffffff", "wings": "feather", "wing_col": "#e0fff8",
     "face": "snout", "mouth": "smile", "eye": "#2a6a8a", "aura": "#a0fff0", "trick": "spin", "flair": "aurora"},
    call("whoosh", 79, [0, 7], gap=0.2, length=0.5), "Zephyr's Fair Winds",
    perk("Card choices show 2 more options, shops are 30% cheaper and battles pay 30% more gold.",
         run={"reward_options": 2, "price_percent": -30, "gold_percent": 30}))
pet("nyx", "Nyx", "void kitten", "legendary", "A kitten-shaped hole in the night, full of stars. Enemies feel small near it.",
    {"body": "sit", "col": "#140c24", "belly": "#2a1a44", "ears": "cat", "inner": "#6a3aaa", "face": "nose", "mouth": "cat", "tail": "curl",
     "accent": "#e0c0ff", "marks": ["spots", "star", "whiskers"], "eye": "#ff80e0", "aura": "#b060ff", "trick": "spin", "flair": "runes"},
    call("mew", 64, [0, 6, 12]), "Nyx's Dread",
    perk("Round Start: Give all enemies Vulnerable this round. Vulnerable enemies take 1 more damage.",
         [ab("game_start", rule("vulnerable", "damage", 1, on="enemies")), ab("round_start", grant("all_enemies", "vulnerable", "round"))]))
pet("glimmer", "Glimmer", "crystal unicorn foal", "legendary", "A unicorn foal with a crystal horn. Its magic doubles every spell you cast.",
    {"body": "sit", "col": "#f4f0ff", "belly": "#ffffff", "ears": "cat", "inner": "#e0c0ff", "face": "muzzle", "mouth": "smile",
     "horn": "uni", "tail": "fluffy", "accent": "#c0a0ff", "extras": ["mane", "crystals"], "eye": "#8a60e0", "aura": "#e0c0ff",
     "trick": "sparkle", "flair": "stars"},
    call("glass", 81, [0, 4, 7, 12, 16, 19], gap=0.05), "Glimmer's Prism",
    perk("Your spells deal double damage and drain double. Round Start: Grant your strongest ally Barrier this round.",
         [ab("game_start", rule("spells", "double", 1)), ab("round_start", grant("strongest_ally", "barrier", "round"))]))


# ---------- outputs ----------
def catalog():
    out = []
    for p in P:
        look = dict(p["look"])
        if look and "flair" not in look and FLAIR_DEFAULT[p["tier"]]:
            look["flair"] = FLAIR_DEFAULT[p["tier"]]
        out.append({"kind": p["kind"], "name": p["name"], "species": p["species"], "tier": p["tier"], "look": look, "call": p["call"]})
    return {"version": 1, "note": "Made by tools/pets_batch2.py (change pets there). Looks are drawn by src/ui/pet_maker.gd "
            "(empty = hand-drawn in src/ui/pet_art.gd); calls are played by src/ui/sound_synth.gd.", "pets": out}


def powers():
    out = []
    for p in P:
        pk = p["perk"]
        e = {"id": "base:pet_" + p["kind"], "name": p["perk_name"], "rarity": p["tier"], "pet": True, "text": pk["text"],
             "abilities": pk["abilities"]}
        for k in ("run", "after_win", "after_elite", "after_boss", "on_gain"):
            if k in pk:
                e[k] = pk[k]
        out.append(card_wording.reword(e, "powers"))
    return {"schema_version": 1, "powers": out}


def cosmetics_entries():
    out = []
    for p in P:
        unlock = p["unlock"] or {"treats": PRICES[p["tier"]]}
        out.append({"id": "pet_" + p["kind"], "slot": "pet", "name": p["name"], "text": p["text"], "tier": p["tier"], "unlock": unlock,
                    "look": {"kind": p["kind"], "perk": "base:pet_" + p["kind"]}})
    out.append({"id": "pet_none", "slot": "pet", "name": "No pet", "text": "Play without a pet (and without a pet's perk).",
                "unlock": {"default": True}, "starts_worn": True, "look": {"kind": ""}})   # no pet until you pick one (Thomas, 2026-12-08)
    return out


QUESTS = {"schema_version": 1, "quests": [
    {"id": "base:q_pet_pats", "name": "Best Friends", "text": "Pet your pet 30 times (tap it in battle or on the map). Unlocks Mochi.",
     "period": "achievement", "stat": "pet_pats", "target": 30, "reward": {"legend_xp": 50, "wild_fragments": 5}, "order": 310},
    {"id": "base:q_pet_adopt3", "name": "New Friends", "text": "Adopt 3 pets on the Pets page.", "period": "achievement", "stat": "pets_adopted",
     "target": 3, "reward": {"legend_xp": 60, "pet_treats": 20}, "order": 311},
    {"id": "base:q_pet_adopt15", "name": "Full House", "text": "Adopt 15 pets.", "period": "achievement", "stat": "pets_adopted",
     "target": 15, "reward": {"legend_xp": 120, "pet_treats": 60}, "order": 312},
    {"id": "base:q_pet_adopt40", "name": "Menagerie", "text": "Adopt 40 pets.", "period": "achievement", "stat": "pets_adopted",
     "target": 40, "reward": {"legend_xp": 250, "pet_treats": 150}, "order": 313},
    {"id": "base:q_pet_adopt89", "name": "Keeper of a Hundred Friends", "text": "Adopt every pet on the Pets page.", "period": "achievement",
     "stat": "pets_adopted", "target": 89, "reward": {"legend_xp": 500, "nova_crystals": 3}, "order": 314},
]}


def write_json(path, data, compact_list_key=None):
    full = os.path.join(ROOT, path)
    os.makedirs(os.path.dirname(full), exist_ok=True)
    if compact_list_key:
        lines = ["{"]
        keys = list(data.keys())
        for k in keys:
            if k == compact_list_key:
                continue
            lines.append("  %s: %s," % (json.dumps(k), json.dumps(data[k])))
        lines.append('  %s: [' % json.dumps(compact_list_key))
        items = data[compact_list_key]
        for i, e in enumerate(items):
            lines.append("    " + json.dumps(e, ensure_ascii=False) + ("," if i < len(items) - 1 else ""))
        lines.append("  ]")
        lines.append("}")
        text = "\n".join(lines) + "\n"
    else:
        text = json.dumps(data, indent=1, ensure_ascii=False) + "\n"
    return full, text


def cosmetics_text():
    """The cosmetics file with its pet block (always the last block of the list) rebuilt; other entries kept as written."""
    path = os.path.join(ROOT, "assets/cosmetics/cosmetics.json")
    with open(path, encoding="utf-8") as f:
        lines = f.read().rstrip("\n").split("\n")
    first = next((i for i, ln in enumerate(lines) if re.match(r'\s*\{"id": "pet_', ln)), None)
    if first is None:
        first = max(i for i, ln in enumerate(lines) if ln.strip() == "]")
    head = lines[:first]
    while head and head[-1].strip() == "":
        head.pop()
    if not head[-1].rstrip().endswith((",", "[")):
        head[-1] = head[-1].rstrip() + ","
    entries = cosmetics_entries()
    body = ["    " + json.dumps(e, ensure_ascii=False) + ("," if i < len(entries) - 1 else "") for i, e in enumerate(entries)]
    text = "\n".join(head + body + ["  ]", "}"]) + "\n"
    json.loads(text)
    return path, text


def outputs():
    return [write_json("assets/pets/pets.json", catalog(), "pets"),
            write_json("content/base/powers/pets.json", powers(), "powers"),
            write_json("content/base/quests/pets.json", QUESTS, "quests"),
            cosmetics_text()]


def check_table():
    errs = []
    kinds = [p["kind"] for p in P]
    if len(kinds) != len(set(kinds)):
        errs.append("repeated kinds")
    names = [p["name"] for p in P]
    if len(names) != len(set(names)):
        errs.append("repeated names")
    counts = {t: sum(1 for p in P if p["tier"] == t) for t in TIERS}
    if counts != {"common": 38, "rare": 30, "epic": 20, "legendary": 12}:
        errs.append("tier counts %s" % counts)
    texts = [p["perk"]["text"] for p in P]
    if len(texts) != len(set(texts)):
        errs.append("repeated perk texts")
    for p in P:
        if len(p["perk"]["text"]) > 120:
            errs.append("%s: perk text over 120 characters" % p["kind"])
        for a in p["perk"]["abilities"]:
            if a.get("restriction", {}).get("per_round"):
                errs.append("%s: once-a-round limit" % p["kind"])
    return errs


def main():
    errs = check_table()
    if errs:
        print("\n".join(errs))
        sys.exit(1)
    stale = []
    for full, text in outputs():
        old = open(full, encoding="utf-8").read() if os.path.exists(full) else ""
        if old != text:
            stale.append(os.path.relpath(full, ROOT))
            if "--check" not in sys.argv:
                with open(full, "w", encoding="utf-8") as f:
                    f.write(text)
    if "--check" in sys.argv:
        if stale:
            print("out of date (run python tools/pets_batch2.py): " + ", ".join(stale))
            sys.exit(1)
        print("pets: %d pets, all outputs up to date" % len(P))
        return
    print("pets: %d pets (%s); wrote %s" % (len(P), ", ".join("%d %s" % (sum(1 for p in P if p["tier"] == t), t) for t in TIERS),
                                            ", ".join(stale) or "nothing new"))


if __name__ == "__main__":
    main()
