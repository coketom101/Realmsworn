"""The ten weakest champions with few stars (2026-12-28, Thomas: "Ok rework these champions"). All stars already carried
them (every set above 8), but their first star gave no unit and no defence, so a player with one to three stars faced the
first rounds with an empty board. Each first star now puts somebody in the way, in the champion's own manner; the kits
themselves changed in tools/champion_rework_list.py. Lady Ysmeine is not here: raise_eight already made her first star strong. Report docs/balance/rework_ten_2026-12-28.md."""
from star_dynamic.raise_core import N, at, body, champion, cmp, dusk, falter, mend, on, pick_off


def few(n):
    return {"cond": cmp(N("allies"), "<=", n), "given": "with %d or fewer allies" % n}


champion("expansion1:hulda", s1=[at("The first shift clocks in", body("smelting_apprentice"), **few(2)),
                                 on("ally_equipped", "the furnace glows", mend(2))])
champion("hellbreak:bridget", s1=at("Somebody signs for a gun", body("range_officer"), **few(3)))
champion("beyond:thorvaxis", s1=at("A hatchling answers his snore", body("ridge_whelp"), mend(1)))
champion("beyond:ulshen", s1=[at("A lens drifts down", body("probe_drone"), **few(3)),
                              on("ally_summoned", "the notes come home", mend(1))])
champion("expansion1:cyrene", s1=at("The clerk takes the front bench", body("silent_clerk"), **few(3)))
champion("base:orla", s1=at("An apprentice holds the tongs", body("kiln_guard"), **few(3)))
champion("voidwar:draxon", s1=[dusk("The night crew bolts one together", body("calibration_bot"), **few(3)),
                               on("ally_grafted", "the seams hold", mend(2))],
         s3=on("ally_grafted", "welding sparks fly", pick_off(2)))
champion("expansion1:pascal", s1=at("The drummer sets the beat", body("deckhand_drummer"), **few(3)))
champion("astra_torment:dreadmaw", s1=[at("A shape slips out of the closet", body("shadow_jackal"), **few(3)),
                                       on("enemy_attacks", "it meets his eyes", falter(2))])
