"""The champion buffs applied by tools/champion_buffs.py (2026-12-07). One block per champion, with the reason."""

PATCHES = []   # (card id, path, before, after); path "text" takes (old part, new part)


def stats(cid, before, after):
    """Power and Health: before/after are (power, health)."""
    PATCHES.append((cid, "power", before[0], after[0]))
    PATCHES.append((cid, "health", before[1], after[1]))


def cost(cid, before, after):
    PATCHES.append((cid, "cost", before, after))


def level(cid, before, after, word=None):
    """Lowers a level-up target: level_up.at_least and the number in the card's "Level up:" sentence."""
    PATCHES.append((cid, "level_up.at_least", before, after))
    PATCHES.append((cid, "level_text", before, after))


def val(cid, path, before, after):
    PATCHES.append((cid, path, before, after))


def text(cid, old, new):
    assert old not in new, (cid, old)
    PATCHES.append((cid, "text", old, new))


def add(cid, path, value):
    """Appends value to the list at path (abilities, keywords) unless it is there already."""
    PATCHES.append((cid, path + ".+", None, value))


def level_reward(champ, level, cards, text):
    """A new level reward that adds cards to the starting deck (a bigger deck that runs out later)."""
    add(champ, "level_rewards", {"level": level, "reward": {"cards": list(cards)}, "text": text})


def buff(target, power, health, duration="permanent"):
    return {"op": "buff", "target": target, "power": power, "health": health, "duration": duration}


# Madame Ottilie Grisewood
stats('beyond:ottilie', (2, 4), (3, 5))
stats('beyond:ottilie_2', (3, 6), (4, 7))
stats('beyond:ottilie_3', (5, 7), (6, 8))
# enemy lists use it, skipped: beyond:veiled_mourner
# enemy lists use it, skipped: beyond:candle_widow
stats('beyond:ghost_butler', (3, 4), (4, 5))
stats('beyond:spirit_medium', (2, 3), (3, 4))

# Dorrit Glasswright
stats('expansion1:dorrit', (2, 3), (3, 4))
stats('expansion1:dorrit_2', (4, 5), (5, 6))
stats('expansion1:dorrit_3', (6, 7), (7, 8))
# enemy lists use it, skipped: expansion1:silvered_footman
# enemy lists use it, skipped: expansion1:mirror_polisher
# enemy lists use it, skipped: expansion1:looking_glass_lancer
stats('expansion1:glass_shatterer', (3, 4), (4, 5))
stats('expansion1:mirror_squire', (2, 3), (3, 4))

# Sigrun Ice-Reader
stats('expansion1:sigrun', (2, 4), (3, 5))
stats('expansion1:sigrun_2', (3, 5), (4, 6))
stats('expansion1:sigrun_3', (5, 6), (6, 7))
stats('expansion1:lake_watcher', (1, 2), (2, 3))
stats('expansion1:ice_reader_novice', (2, 3), (3, 4))
stats('expansion1:mirror_lake_guard', (3, 4), (4, 5))
stats('expansion1:ice_fisher', (1, 2), (2, 3))

# Null, the Unmaker
stats('astra_rev:null', (3, 5), (4, 6))
stats('astra_rev:null_2', (4, 6), (5, 7))
stats('astra_rev:null_3', (7, 8), (8, 9))
stats('astra_rev:void_mote', (1, 2), (2, 3))
stats('astra_rev:voidspawn', (2, 2), (3, 3))
stats('astra_rev:hollow_star', (4, 6), (5, 7))
stats('astra_rev:silence_acolyte', (2, 2), (3, 3))

# Tessaly Hitch
stats('expansion1:tessaly', (4, 5), (5, 6))
level('expansion1:tessaly', 2, 1)
stats('expansion1:tessaly_2', (5, 5), (6, 6))
level('expansion1:tessaly_2', 5, 3)
stats('expansion1:tessaly_3', (7, 7), (8, 8))
stats('expansion1:netmender', (2, 3), (3, 4))
# enemy lists use it, skipped: expansion1:anchor_line
stats('expansion1:knot_master', (3, 4), (4, 5))

# Brother Teodric of the Mirror Gate
stats('expansion1:teodric', (2, 4), (3, 5))
stats('expansion1:teodric_2', (3, 5), (4, 6))
stats('expansion1:teodric_3', (5, 6), (6, 7))
stats('expansion1:mirror_novice', (1, 2), (2, 3))
stats('expansion1:gatekeeper_monk', (2, 5), (3, 6))
stats('expansion1:brother_of_the_gate', (2, 3), (3, 4))
stats('expansion1:silver_acolyte', (1, 4), (2, 5))

# Garrow Thane
stats('base:garrow', (4, 6), (5, 7))
stats('base:garrow_2', (7, 9), (8, 10))
stats('base:garrow_3', (9, 10), (10, 11))
# enemy lists use it, skipped: base:cairn_echo
stats('base:cairn_keeper', (2, 4), (3, 5))

# Orvanne, the Last Echo
stats('astra_rev:orvanne', (2, 4), (3, 5))
level('astra_rev:orvanne', 4, 3)
stats('astra_rev:orvanne_2', (3, 5), (4, 6))
level('astra_rev:orvanne_2', 9, 6)
stats('astra_rev:orvanne_3', (5, 6), (6, 7))
stats('astra_rev:echo_sentinel', (3, 3), (4, 4))
stats('astra_rev:returning_pilgrim', (2, 1), (3, 2))
stats('astra_rev:unending_choir', (4, 4), (5, 5))
stats('astra_rev:echo_of_the_vanguard', (4, 3), (5, 4))
stats('astra_rev:twice_fallen_giant', (7, 6), (8, 7))
stats('astra_rev:echo_squire', (3, 1), (4, 2))

# Sabine Underveil
stats('expansion1:sabine', (4, 3), (5, 4))
stats('expansion1:sabine_2', (5, 4), (6, 5))
stats('expansion1:sabine_3', (7, 6), (8, 7))
# enemy lists use it, skipped: expansion1:courtier_of_smoke
# enemy lists use it, skipped: expansion1:veiled_duelist
stats('expansion1:mask_maker', (1, 2), (2, 3))
stats('expansion1:ball_hostess', (3, 4), (4, 5))
stats('expansion1:masked_dancer', (2, 2), (3, 3))

# Sergeant Hask Drummond
stats('expansion1:hask', (2, 3), (3, 4))
level('expansion1:hask', 3, 2)
stats('expansion1:hask_2', (3, 4), (4, 5))
level('expansion1:hask_2', 8, 5)
stats('expansion1:hask_3', (5, 6), (6, 7))
stats('expansion1:drill_cadet', (2, 1), (3, 2))
stats('expansion1:double_time_runner', (2, 2), (3, 3))
stats('expansion1:squad_leader', (3, 3), (4, 4))
stats('expansion1:shock_trooper', (4, 3), (5, 4))
stats('expansion1:yard_drummer', (2, 3), (3, 4))

# Tomoe Shirasagi
stats('beyond:tomoe', (4, 5), (5, 6))
stats('beyond:tomoe_2', (6, 6), (7, 7))
stats('beyond:tomoe_3', (8, 9), (9, 10))
# enemy lists use it, skipped: beyond:crane_disciple
# enemy lists use it, skipped: beyond:wandering_kensei
stats('beyond:crane_student', (3, 2), (4, 3))
stats('beyond:duel_master', (4, 5), (5, 6))

# Smelter Hulda
stats('expansion1:hulda', (3, 5), (4, 6))
level('expansion1:hulda', 4, 3)
stats('expansion1:hulda_2', (4, 6), (5, 7))
level('expansion1:hulda_2', 10, 7)
stats('expansion1:hulda_3', (6, 8), (7, 9))
stats('expansion1:slag_pit_worker', (2, 3), (3, 4))
stats('expansion1:ingot_hauler', (3, 4), (4, 5))
stats('expansion1:smelting_apprentice', (1, 2), (2, 3))

# Agathe Gloamwick
stats('expansion1:agathe', (3, 4), (4, 5))
level('expansion1:agathe', 3, 2)
stats('expansion1:agathe_2', (5, 5), (6, 6))
level('expansion1:agathe_2', 8, 4)
stats('expansion1:agathe_3', (6, 7), (7, 8))
# enemy lists use it, skipped: expansion1:marsh_lantern
# enemy lists use it, skipped: expansion1:wisp_herder
stats('expansion1:turncoat_warden', (3, 4), (4, 5))
stats('expansion1:wisp_shepherd', (2, 3), (3, 4))

# Ada Vance
stats('beyond:ada', (4, 4), (5, 5))
stats('beyond:ada_2', (5, 6), (6, 7))
stats('beyond:ada_3', (7, 8), (8, 9))
# enemy lists use it, skipped: beyond:tin_star_deputy
# enemy lists use it, skipped: beyond:bounty_hunter
stats('beyond:poster_boy', (2, 1), (3, 2))
stats('beyond:tracker_hound', (4, 3), (5, 4))

# Wynn Ashgrave
stats('expansion1:wynn', (4, 4), (5, 5))
stats('expansion1:wynn_2', (6, 6), (7, 7))
stats('expansion1:wynn_3', (7, 7), (8, 8))
# enemy lists use it, skipped: expansion1:bonecaster_apprentice
stats('expansion1:high_roller', (4, 5), (5, 6))
stats('expansion1:dice_runner', (2, 2), (3, 3))
stats('expansion1:house_banker', (3, 4), (4, 5))

# Tokiko Minase
stats('beyond:tokiko', (3, 3), (4, 4))
level('beyond:tokiko', 3, 2)
stats('beyond:tokiko_2', (4, 5), (5, 6))
level('beyond:tokiko_2', 6, 4)
stats('beyond:tokiko_3', (6, 6), (7, 7))
stats('beyond:deja_vu_girl', (2, 2), (3, 3))
# enemy lists use it, skipped: beyond:clockwork_cat
# enemy lists use it, skipped: beyond:clock_tower_keeper
# enemy lists use it, skipped: beyond:loop_knight
stats('beyond:loop_student', (3, 2), (4, 3))
stats('beyond:tower_timekeeper', (3, 5), (4, 6))

# Saint Odile the Bellwarden
stats('astra_elight:odile', (3, 5), (4, 6))
level('astra_elight:odile', 3, 2)
stats('astra_elight:odile_2', (3, 5), (4, 6))
level('astra_elight:odile_2', 8, 5)
stats('astra_elight:odile_3', (5, 6), (6, 7))
stats('astra_elight:bell_novice', (2, 3), (3, 4))
stats('astra_elight:vigil_templar', (3, 4), (4, 5))
stats('astra_elight:knight_of_the_knell', (5, 5), (6, 6))
stats('astra_elight:bell_choir_martyr', (4, 4), (5, 5))
stats('astra_elight:candle_bearer', (3, 2), (4, 3))

# Kessa-9
stats('beyond:kessa', (3, 4), (4, 5))
level('beyond:kessa', 4, 3)
stats('beyond:kessa_2', (5, 5), (6, 6))
level('beyond:kessa_2', 12, 8)
stats('beyond:kessa_3', (6, 6), (7, 7))
# enemy lists use it, skipped: beyond:vat_tender
# enemy lists use it, skipped: beyond:gene_sculptor
# enemy lists use it, skipped: beyond:prime_specimen
stats('beyond:hundred_hands', (4, 6), (5, 7))
stats('beyond:stable_clone', (4, 3), (5, 4))
stats('beyond:vat_attendant', (2, 3), (3, 4))

# Wenna Hushfoot
stats('expansion1:wenna', (2, 2), (3, 3))
stats('expansion1:wenna_2', (3, 3), (4, 4))
level('expansion1:wenna_2', 3, 2)
stats('expansion1:wenna_3', (5, 5), (6, 6))
# enemy lists use it, skipped: expansion1:tiptoe_courier
# enemy lists use it, skipped: expansion1:rime_prowler
# enemy lists use it, skipped: expansion1:hoard_sentinel
stats('expansion1:hush_sentry', (3, 4), (4, 5))
stats('expansion1:silent_scout', (2, 1), (3, 2))
# enemy lists use it, skipped: expansion1:snowfield_decoy

# Durga Scale-Smith
stats('beyond:durga', (2, 4), (3, 5))
level('beyond:durga', 3, 2)
stats('beyond:durga_2', (3, 5), (4, 6))
level('beyond:durga_2', 8, 5)
stats('beyond:durga_3', (5, 7), (6, 8))
# enemy lists use it, skipped: beyond:forge_apprentice
# enemy lists use it, skipped: beyond:scalecoat_drake
# enemy lists use it, skipped: beyond:anvil_drake
# enemy lists use it, skipped: beyond:armoured_wyrm
# enemy lists use it, skipped: beyond:bellows_hand

# Moxie Puffwright
stats('beyond:moxie', (2, 3), (3, 4))
stats('beyond:moxie_2', (3, 4), (4, 5))
stats('beyond:moxie_3', (5, 5), (6, 6))
stats('beyond:squeaky_twister', (1, 2), (2, 3))
# enemy lists use it, skipped: beyond:tent_peg_urchin
# enemy lists use it, skipped: beyond:helium_hawker
stats('beyond:ribbon_juggler', (2, 3), (3, 4))
# enemy lists use it, skipped: beyond:big_top_strongarm
# enemy lists use it, skipped: beyond:candy_floss_vendor

# Eternus
# Rev Eternus is already 99|99 (the card limit): no stat buff, stars only.
stats('astra_rev:rev_disciple', (1, 3), (2, 4))
# shared, skipped: astra_rev:rev_guardian ['astra_rev:champ_rev_eternus', 'astra_rev:champ_vaeth']
stats('astra_rev:rev_keeper', (2, 5), (3, 6))
stats('astra_rev:rev_prophet', (3, 5), (4, 6))

# Ixa Thrumm
stats('beyond:ixa', (3, 4), (4, 5))
level('beyond:ixa', 2, 1)
stats('beyond:ixa_2', (4, 6), (5, 7))
level('beyond:ixa_2', 5, 3)
stats('beyond:ixa_3', (6, 8), (7, 9))
# enemy lists use it, skipped: beyond:listening_drone
# enemy lists use it, skipped: beyond:starwake_choir
stats('beyond:beacon_tech', (2, 3), (3, 4))
stats('beyond:spire_warden', (4, 5), (5, 6))

# Brother Benedikt of the Lightforge
stats('astra_elight:benedikt', (3, 5), (4, 6))
level('astra_elight:benedikt', 3, 2)
stats('astra_elight:benedikt_2', (3, 5), (4, 6))
level('astra_elight:benedikt_2', 7, 4)
stats('astra_elight:benedikt_3', (5, 6), (6, 7))
stats('astra_elight:forge_novice', (2, 3), (3, 4))
stats('astra_elight:lightforge_templar', (4, 4), (5, 5))
stats('astra_elight:abbey_squire', (3, 3), (4, 4))

# Rin Kagehara
stats('beyond:rin', (3, 3), (4, 4))
stats('beyond:rin_2', (3, 5), (4, 6))
stats('beyond:rin_3', (5, 7), (6, 8))
stats('beyond:first_year_pawn', (1, 2), (2, 3))
stats('beyond:lance_runner', (2, 2), (3, 3))
# enemy lists use it, skipped: beyond:silver_general
stats('beyond:pawn_runner', (2, 1), (3, 2))
stats('beyond:silver_lancer', (3, 3), (4, 4))

# Ul-Shen
stats('beyond:ulshen', (2, 4), (3, 5))
stats('beyond:ulshen_2', (4, 5), (5, 6))
stats('beyond:ulshen_3', (6, 6), (7, 7))
# enemy lists use it, skipped: beyond:probe_drone
# enemy lists use it, skipped: beyond:xenologist
# enemy lists use it, skipped: beyond:grey_attendant
stats('beyond:archive_curator', (3, 5), (4, 6))
stats('beyond:field_xenologist', (2, 4), (3, 5))

# Vyrrith
stats('beyond:vyrrith', (3, 5), (4, 6))
stats('beyond:vyrrith_2', (4, 6), (5, 7))
stats('beyond:vyrrith_3', (6, 8), (7, 9))
stats('beyond:brittle_hatchling', (1, 1), (2, 2))
# enemy lists use it, skipped: beyond:shedding_drake
# enemy lists use it, skipped: beyond:husk_drake
# enemy lists use it, skipped: beyond:moult_elder
# enemy lists use it, skipped: beyond:great_shedder
# enemy lists use it, skipped: beyond:carrion_whelp
# enemy lists use it, skipped: beyond:cast_off_husk

# Lady Ysmeine, the Choir-Mistress
stats('astra_elight:ysmeine', (4, 5), (5, 6))
stats('astra_elight:ysmeine_2', (3, 5), (4, 6))
stats('astra_elight:ysmeine_3', (5, 6), (6, 7))
stats('astra_elight:choir_novice', (3, 3), (4, 4))
stats('astra_elight:cantor_of_the_order', (4, 4), (5, 5))
stats('astra_elight:chorister_knight', (5, 4), (6, 5))
stats('astra_elight:organ_master', (6, 5), (7, 6))

# Dr. Ignatius Pike
stats('beyond:pike', (3, 3), (4, 4))
level('beyond:pike', 2, 1)
stats('beyond:pike_2', (4, 5), (5, 6))
level('beyond:pike_2', 5, 3)
stats('beyond:pike_3', (6, 7), (7, 8))
# enemy lists use it, skipped: beyond:lab_assistant
# enemy lists use it, skipped: beyond:grave_robber
# enemy lists use it, skipped: beyond:veiled_mourner
stats('beyond:bone_collector', (2, 3), (3, 4))
stats('beyond:stitched_brute', (5, 5), (6, 6))

# Juno Kessler
stats('beyond:juno', (3, 4), (4, 5))
stats('beyond:juno_2', (5, 5), (6, 6))
stats('beyond:juno_3', (6, 6), (7, 7))
# enemy lists use it, skipped: beyond:script_kiddie
# enemy lists use it, skipped: beyond:ghost_proxy
# enemy lists use it, skipped: beyond:ice_breaker
# enemy lists use it, skipped: beyond:chrome_phantom

# Queen Nefrekka
stats('beyond:nefrekka', (3, 4), (4, 5))
stats('beyond:nefrekka_2', (5, 6), (6, 7))
stats('beyond:nefrekka_3', (7, 8), (8, 9))
# enemy lists use it, skipped: beyond:tomb_sphinx
# enemy lists use it, skipped: beyond:shabti_servant
# enemy lists use it, skipped: beyond:sarcophagus_bearer
stats('beyond:royal_guard_mummy', (4, 4), (5, 5))
stats('beyond:shabti_guard', (2, 3), (3, 4))

# Ysra Flamecaller
stats('beyond:ysra', (3, 4), (4, 5))
level('beyond:ysra', 5, 3)
stats('beyond:ysra_2', (4, 5), (5, 6))
level('beyond:ysra_2', 12, 8)
stats('beyond:ysra_3', (6, 6), (7, 7))
# enemy lists use it, skipped: beyond:ember_acolyte
stats('beyond:smoke_drake', (2, 3), (3, 4))
# enemy lists use it, skipped: beyond:firebreath_drake
stats('beyond:pyre_drake', (4, 5), (5, 6))
# enemy lists use it, skipped: beyond:spark_drake
# enemy lists use it, skipped: beyond:ember_drake

# Grenna Splitstone
stats('beyond:grenna', (3, 4), (4, 5))
level('beyond:grenna', 4, 3)
stats('beyond:grenna_2', (5, 5), (6, 6))
level('beyond:grenna_2', 12, 8)
stats('beyond:grenna_3', (6, 7), (7, 8))
# enemy lists use it, skipped: beyond:basalt_golem
# enemy lists use it, skipped: beyond:shard_thrower
# enemy lists use it, skipped: beyond:cracked_colossus
# enemy lists use it, skipped: beyond:rockslide_titan

# Marshal Ottavia Linewright
stats('expansion1:ottavia', (2, 5), (3, 6))
stats('expansion1:ottavia_2', (3, 6), (4, 7))
stats('expansion1:ottavia_3', (5, 8), (6, 9))
stats('expansion1:line_recruit', (1, 2), (2, 3))
stats('expansion1:shieldwall_veteran', (2, 3), (3, 4))
stats('expansion1:standard_bearer', (2, 4), (3, 5))
stats('expansion1:phalanx_captain', (4, 4), (5, 5))
stats('expansion1:anchor_of_the_line', (3, 7), (4, 8))
stats('expansion1:legion_drummer', (2, 2), (3, 3))

# Ysolde, Rime Oracle
level('base:ysolde', 2, 1)
level('base:ysolde_2', 4, 3)

# Tilda Tumble
level('beyond:tilda', 4, 3)
level('beyond:tilda_2', 12, 8)

# Ozzie Pell
level('beyond:ozzie', 6, 4)
level('beyond:ozzie_2', 15, 8)

# Kaiden Hoshiro
val('beyond:kaiden', 'level_up.at_least', 2, 1)
text('beyond:kaiden', 'Level up: grow twice.', 'Level up: grow once.')
level('beyond:kaiden_2', 4, 3)

# Rhoswen of the Last Watch
level('base:rhoswen', 3, 2)

# Brunhar Ironhoof
level('beyond:brunhar', 3, 2)
level('beyond:brunhar_2', 8, 5)

# Rangva Scalebreaker
level('beyond:rangva', 5, 3)
level('beyond:rangva_2', 12, 8)

# Halvard
level('astra_elight:halvard', 3, 2)
level('astra_elight:halvard_2', 8, 5)

# Pip and Cinder
level('beyond:pip_and_cinder', 3, 2)
level('beyond:pip_and_cinder_2', 7, 5)

# Ensign Aldric Banneret
level('expansion1:aldric', 8, 5)
level('expansion1:aldric_2', 20, 13)

# Kilnmother Hadda
level('expansion1:hadda', 4, 3)
level('expansion1:hadda_2', 10, 7)

# Sister Mirabel
level('astra_elight:mirabel', 4, 3)
level('astra_elight:mirabel_2', 12, 8)

# Empress Sorvane
level('base:sorvane', 5, 3)
level('base:sorvane_2', 12, 8)



# ---------------------------------------------------------------------------------------------- second pass
# Champions that lost long Nightmare fights by running out of cards (draw-heavy decks, enemy discard powers): a level
# 18 reward adds two of their sturdier units to the starting deck, so the deck lasts longer and hits harder.
level_reward("expansion1:champ_sigrun", 18, ["expansion1:mirror_lake_guard"] * 2, "Add 2 Mirror Lake Guards to the starting deck")
level_reward("expansion1:champ_teodric", 18, ["expansion1:gatekeeper_monk"] * 2, "Add 2 Gatekeeper Monks to the starting deck")
level_reward("expansion1:champ_wynn", 18, ["expansion1:high_roller"] * 2, "Add 2 High Rollers to the starting deck")
level_reward("expansion1:champ_tessaly", 18, ["expansion1:anchor_line"] * 2, "Add 2 Anchor Lines to the starting deck")
level_reward("expansion1:champ_dorrit", 18, ["expansion1:looking_glass_lancer"] * 2, "Add 2 Looking-Glass Lancers to the starting deck")
level_reward("beyond:champ_vyrrith", 18, ["beyond:moult_elder"] * 2, "Add 2 Moult Elders to the starting deck")
level_reward("beyond:champ_ottilie", 18, ["beyond:spirit_medium"] * 2, "Add 2 Spirit Mediums to the starting deck")
level_reward("beyond:champ_nefrekka", 18, ["beyond:royal_guard_mummy"] * 2, "Add 2 Royal Guard Mummies to the starting deck")
level_reward("beyond:champ_tokiko", 18, ["beyond:loop_knight"] * 2, "Add 2 Loop Knights to the starting deck")

# Teodric: every spell he answers makes him bigger, not only tougher.
val("expansion1:teodric", "abilities.0.effects.0.power", 0, 1)
text("expansion1:teodric", "When you cast a spell: Grant me +0|+1.", "When you cast a spell: Grant me +1|+1.")

# ---- third pass (2026-12-07): Rhoswen's Dawnwarden path levelled in 9% of Nightmare battles
val("base:rhoswen_2", "level_paths.0.at_least", 7, 5)
text("base:rhoswen_2", "Level up: 7 ally blocks", "Level up: 5 ally blocks")
text("expansion1:tessaly", "Level up: play 1 Knots.", "Level up: play 1 Knot.")
