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
stats('expansion1:sabine', (4, 3), (5, 6))   # Health 4 -> 6 in gameplay round 2 (2026-12-18)
stats('expansion1:sabine_2', (5, 4), (6, 7))   # Health 5 -> 7 in gameplay round 2
stats('expansion1:sabine_3', (7, 6), (8, 9))   # Health 7 -> 9 in gameplay round 2
# enemy lists use it, skipped: expansion1:courtier_of_smoke
# enemy lists use it, skipped: expansion1:veiled_duelist
stats('expansion1:mask_maker', (1, 2), (2, 3))
stats('expansion1:ball_hostess', (3, 4), (4, 6))   # Health 5 -> 6 in gameplay round 2
stats('expansion1:masked_dancer', (2, 2), (3, 4))   # Health 3 -> 4 in gameplay round 2

# Sergeant Hask Drummond
stats('expansion1:hask', (2, 3), (3, 4))
level('expansion1:hask', 3, 2)
stats('expansion1:hask_2', (3, 4), (4, 5))
level('expansion1:hask_2', 8, 4)   # 2026-12-11 identity pass: Recruits replace his Yard Recruit tokens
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
stats('beyond:tokiko', (3, 3), (5, 5))
level('beyond:tokiko', 3, 2)
stats('beyond:tokiko_2', (4, 5), (6, 7))
level('beyond:tokiko_2', 6, 3)
stats('beyond:tokiko_3', (6, 6), (8, 9))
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
stats('beyond:juno', (3, 4), (4, 6))
stats('beyond:juno_2', (5, 5), (6, 8))
stats('beyond:juno_3', (6, 6), (8, 9))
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
level('expansion1:hadda_2', 10, 5)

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

# ---- feel pass (2026-12-08, Thomas: "yes please" to buffing the Hellbreak champions and Celandine). Whole adventures,
# 12 runs Nightmare Ashen Road at max stars / 10 runs Ashen Road at level 1 (roster ~65% / ~63%): Sol 2/12 4/10,
# Ambrose 4 3, Bridget 5 8, Rhea 5 4, Harrow 6 5, Teo 7 5 (second level-up in 6% of fresh battles), Vaultmaw 8 4,
# Cressida 10 3, Celandine 12 4 (slow to level fresh), Gorrow 10 6. Velvetine (11, 8) needs nothing.
# Most of their deck cards also fill the Hellbreak adventure's enemy lists, so those stay as they are: the buffs go on
# levelled forms, free cards, level-up targets and level rewards (the level-3 item now comes at level 1).
def early_item(champ, before=3, index=0):
    val(champ, "level_rewards.%d.level" % index, before, 1)


# Sol Gallagher: sturdier at every form, the second level-up sooner, his own Arms hit harder.
stats('hellbreak:sol', (4, 4), (4, 5))
stats('hellbreak:sol_2', (5, 5), (7, 7))
stats('hellbreak:sol_3', (7, 7), (9, 9))
level('hellbreak:sol_2', 10, 7)
stats('hellbreak:chainbreaker_crowbar', (1, 1), (2, 1))
stats('hellbreak:grin_machete', (2, 1), (2, 2))
early_item('hellbreak:champ_sol')

# Ambrose Holt: a body that can hold the line while the Hour builds, and Severance from 8+ Hour once levelled.
stats('hellbreak:ambrose', (3, 5), (4, 5))
stats('hellbreak:ambrose_2', (5, 6), (7, 8))
stats('hellbreak:ambrose_3', (7, 8), (9, 10))
val('hellbreak:ambrose_2', "abilities.1.conditions.0.right", 10, 8)
text('hellbreak:ambrose_2', "If you have 10+ Hour", "If you have 8+ Hour")
early_item('hellbreak:champ_ambrose')

# Bridget Kane: bigger forms and guns.
stats('hellbreak:bridget', (2, 4), (3, 4))
stats('hellbreak:bridget_2', (4, 5), (6, 7))
stats('hellbreak:bridget_3', (6, 6), (8, 8))
stats('hellbreak:scattergun', (2, 0), (2, 1))
stats('hellbreak:rattle_gun', (2, 1), (3, 1))

# Rhea Brandt: a 3|3 that dies to anything; the second level-up two throws sooner.
stats('hellbreak:rhea', (3, 3), (3, 4))
stats('hellbreak:rhea_2', (5, 4), (7, 6))
stats('hellbreak:rhea_3', (7, 5), (9, 7))
level('hellbreak:rhea_2', 7, 5)
early_item('hellbreak:champ_rhea')

# Harrow Crane (his first form is a Hellbreak enemy too): bigger levelled forms, second level-up one Trophy sooner.
stats('hellbreak:harrow_2', (7, 7), (9, 9))
stats('hellbreak:harrow_3', (9, 9), (11, 11))
level('hellbreak:harrow_2', 5, 4)
early_item('hellbreak:champ_harrow')

# Teo Brannick: levelled in half his fresh battles and almost never twice.
stats('hellbreak:teo', (3, 4), (4, 4))
stats('hellbreak:teo_2', (5, 5), (7, 7))
stats('hellbreak:teo_3', (7, 7), (9, 9))
val('hellbreak:teo', "level_up.at_least", 2, 1)
text('hellbreak:teo', "swapped equipment 2 times", "swapped equipment once")
level('hellbreak:teo_2', 5, 3)
stats('hellbreak:ward_rig', (0, 2), (0, 3))
early_item('hellbreak:champ_teo')

# Vaultmaw (his first form is a Hellbreak enemy too).
stats('hellbreak:vaultmaw_2', (5, 7), (7, 9))
stats('hellbreak:vaultmaw_3', (7, 9), (9, 11))
level('hellbreak:vaultmaw_2', 10, 8)
early_item('hellbreak:champ_vaultmaw')

# Cressida Lune (her first form is a Hellbreak enemy too): weak at level 1.
stats('hellbreak:cressida_2', (4, 5), (5, 6))
stats('hellbreak:cressida_3', (6, 7), (7, 8))
level('hellbreak:cressida_2', 15, 12)
early_item('hellbreak:champ_cressida')

# Celandine Galefair: fine at max stars, slow to level at level 1 (first level-up in 59% of battles, second 22%).
stats('expansion1:celandine', (2, 4), (3, 4))
stats('expansion1:celandine_2', (4, 6), (5, 6))
stats('expansion1:celandine_3', (6, 8), (7, 9))
level('expansion1:celandine', 8, 6)
level('expansion1:celandine_2', 20, 14)
early_item('expansion1:champ_celandine', 3, 1)

# Gorrow (his first form is a Hellbreak enemy too): second level-up in 35% of fresh battles.
stats('hellbreak:gorrow_2', (6, 8), (7, 9))
stats('hellbreak:gorrow_3', (9, 11), (10, 12))
level('hellbreak:gorrow_2', 7, 5)

# ---- feel pass, second round: the stats above moved level-ups more than wins (12 runs: 80 -> 82 Nightmare wins of 132,
# fresh 54 -> 54 of 110). Each fresh-weak champion now gets its level-11 Padded Vest at level 1, and each Nightmare-weak
# one a level-16 Echo Rune on the spell that drives its plan (level rewards only reach the player's own deck).
for _champ, _i in (("hellbreak:champ_sol", 4), ("hellbreak:champ_ambrose", 4), ("hellbreak:champ_rhea", 4),
                   ("hellbreak:champ_harrow", 4), ("hellbreak:champ_teo", 4), ("hellbreak:champ_vaultmaw", 4),
                   ("hellbreak:champ_cressida", 4), ("expansion1:champ_celandine", 5)):
    val(_champ, "level_rewards.%d.level" % _i, 11, 1)


def echo(champ, spell, name):
    add(champ, "level_rewards", {"level": 16, "reward": {"items": [{"card": spell, "item": "base:item_echo_rune"}]},
                                 "text": "Your %s start with Echo Rune (the spell happens twice)" % name})


echo("hellbreak:champ_sol", "hellbreak:hell_of_a_show", "Hell of a Shows")
echo("hellbreak:champ_ambrose", "hellbreak:measured_cut", "Measured Cuts")
echo("hellbreak:champ_bridget", "hellbreak:lock_and_load", "Lock and Loads")
echo("hellbreak:champ_rhea", "hellbreak:bolt_from_the_blue", "Bolts from the Blue")
echo("hellbreak:champ_harrow", "hellbreak:call_the_hunt", "Call the Hunts")
echo("hellbreak:champ_teo", "hellbreak:wraith_grip", "Wraith Grips")
echo("hellbreak:champ_vaultmaw", "hellbreak:call_in_the_debt", "Call in the Debts")

# ---- feel pass, third round: turn-by-turn Nightmare battles showed the reason. These decks open with equipment and
# spells that need an ally (Arms, guns, Rigs, Infused, Debt), so the board stays at one or two units while the hand
# fills up, the enemy goes wide and the Nexus bleeds from battle to battle. Two more of each champion's own sturdy
# units from level 1 (a 22-card deck) give the early board the bodies its plan needs.
for _champ, _card, _name in (
        ("hellbreak:champ_sol", "hellbreak:wisecrack_bouncer", "Wisecrack Bouncers"),
        ("hellbreak:champ_teo", "hellbreak:scrap_brawler", "Scrap Brawlers"),
        ("hellbreak:champ_bridget", "hellbreak:range_officer", "Range Officers"),
        ("hellbreak:champ_rhea", "hellbreak:dock_bruiser", "Dock Bruisers"),
        ("hellbreak:champ_ambrose", "hellbreak:chainbound_hound", "Chainbound Hounds"),
        ("hellbreak:champ_harrow", "hellbreak:park_ranger", "Fallen Rangers"),
        ("hellbreak:champ_vaultmaw", "hellbreak:coin_eyed_clerk", "Coin-Eyed Clerks"),
        ("hellbreak:champ_cressida", "hellbreak:failed_experiment", "Failed Experiments"),
        ("expansion1:champ_celandine", "expansion1:stair_pilgrim", "Stair Pilgrims")):
    level_reward(_champ, 1, [_card] * 2, "Add 2 %s to the starting deck" % _name)

# ---- feel pass, fourth round: their decks rank low on the card power curve (starter deck ratio Rhea 0.86, Vaultmaw and
# Celandine 1.07, Ambrose 1.12, Bridget 1.15, Sol 1.16, Cressida 1.17; roster median 1.22) and on Nightmare boards their
# small followers die the round they land. The cards themselves also fill the Hellbreak adventure's enemy lists (whose
# average is capped by card_curve.ENEMY_DECK_MAX), so the buff reaches only the player's own copies: from level 1 every
# follower in these starting decks carries a Hallowed Censer (+1|+1 and Hallowed).
def censers(champ, cards):
    add(champ, "level_rewards", {"level": 1, "reward": {"items": [{"card": c, "item": "base:item_hallowed_censer"} for c in cards]},
                                 "text": "Your followers start with Hallowed Censer (+1|+1 and Hallowed)"})


censers('hellbreak:champ_rhea', ['hellbreak:blade_busker', 'hellbreak:dock_bruiser', 'hellbreak:storm_runner'])
censers('hellbreak:champ_sol', ['hellbreak:back_alley_hunter', 'hellbreak:hunter_for_hire', 'hellbreak:night_shift_hunter', 'hellbreak:pawnshop_keeper', 'hellbreak:wisecrack_bouncer'])
censers('hellbreak:champ_bridget', ['hellbreak:range_officer', 'hellbreak:rooftop_spotter', 'hellbreak:shell_caster'])
censers('hellbreak:champ_ambrose', ['hellbreak:bell_iron_sentinel', 'hellbreak:chainbound_hound', 'hellbreak:grave_moth', 'hellbreak:ink_moth_swarm', 'hellbreak:patient_duelist'])
censers('hellbreak:champ_teo', ['hellbreak:garage_tinkerer', 'hellbreak:parts_runner', 'hellbreak:scrap_brawler'])
censers('hellbreak:champ_vaultmaw', ['hellbreak:coin_eyed_clerk', 'hellbreak:debt_collector', 'hellbreak:loan_shark_imp', 'hellbreak:vault_guardian'])
censers('hellbreak:champ_harrow', ['hellbreak:bloodhound', 'hellbreak:park_ranger', 'hellbreak:taxidermist', 'hellbreak:thorn_stalker'])
censers('hellbreak:champ_cressida', ['hellbreak:failed_experiment', 'hellbreak:lab_orderly', 'hellbreak:night_nurse', 'hellbreak:test_subject'])
censers('expansion1:champ_celandine', ['expansion1:chime_hanger', 'expansion1:choir_novice', 'expansion1:glassblower', 'expansion1:glasswind_sentinel', 'expansion1:stair_pilgrim'])

# Design-space champions re-check (2026-12-10, Thomas): the ones that ran out of cards in long max-star Nightmare
# battles get two more of their own units at level 18 (their card and form buffs live in tools/champions63/<name>.py).
level_reward("expansion1:champ_brea", 18, ["expansion1:reed_lurker"] * 2, "Add 2 Reed Lurkers to the starting deck")
level_reward("expansion1:champ_raskol", 18, ["expansion1:valley_herder"] * 2, "Add 2 Valley Herders to the starting deck")
level_reward("expansion1:champ_ivo", 18, ["expansion1:shield_engineer"] * 2, "Add 2 Shield Engineers to the starting deck")
level_reward("expansion1:champ_pascal", 18, ["expansion1:harbour_fiddler"] * 2, "Add 2 Harbour Fiddlers to the starting deck")

# Mabyn Pagewright rework (2026-12-10, Thomas: "rework Mabyn"; she won 1 of 12 max-star Nightmare runs, wins took
# round 6-7 while she lost 8 Nexus a battle). Her Chronicles gave nothing to the board in the round they landed and
# she only Ripened with a landmark out, so slow starts died by round 2-4. Now every Chronicle hits or fills the board
# at once, the Final Chapters hit harder and her forms are sturdier with a shorter second level-up. The kit source is tools/champions63/mabyn.py; these patches apply on top of it.
X1 = "expansion1:"
stats(X1 + "mabyn", (4, 6), (5, 7))
stats(X1 + "mabyn_2", (5, 7), (6, 8))
stats(X1 + "mabyn_3", (7, 9), (8, 10))
level(X1 + "mabyn_2", 6, 4)
val(X1 + "tale_of_the_wandering_star", "abilities.0.effects", [{"op": "draw", "amount": 1}],
    [{"op": "summon", "card": X1 + "moon_acolyte"}])
text(X1 + "tale_of_the_wandering_star", "Chapter I: Draw 1.", "Chapter I: Summon a Moon Acolyte.")
val(X1 + "ballad_of_twin_moons", "abilities.0.effects.0", {"op": "summon", "card": X1 + "moon_acolyte"},
    {"op": "summon", "card": X1 + "moon_acolyte", "count": 2})
text(X1 + "ballad_of_twin_moons", "Chapter I: Summon a Moon Acolyte.", "Chapter I: Summon 2 Moon Acolytes.")
val(X1 + "ballad_of_twin_moons", "abilities.1.effects.0.health", 0, 1)
text(X1 + "ballad_of_twin_moons", "II: Allies +1|+0.", "II: Allies +1|+1.")
val(X1 + "ballad_of_twin_moons", "abilities.2.effects.0.power", 1, 2)
val(X1 + "ballad_of_twin_moons", "abilities.2.effects.0.health", 1, 2)
text(X1 + "ballad_of_twin_moons", "Final Chapter: Allies +1|+1.", "Final Chapter: Allies +2|+2.")
val(X1 + "chronicle_of_the_falling_sky", "abilities.0.effects.0.amount", 1, 2)
text(X1 + "chronicle_of_the_falling_sky", "Chapter I: 1 to all enemies.", "Chapter I: 2 to all enemies.")
val(X1 + "chronicle_of_the_falling_sky", "abilities.2.effects.0.amount", 2, 3)
text(X1 + "chronicle_of_the_falling_sky", "Final Chapter: 2 to all enemies.", "Final Chapter: 3 to all enemies.")
# second round (still 5 of 12): Nightmare boards ran her over in rounds 2-4, so sturdier Chronicle bodies, a bigger
# last form payoff and two more of her growing Patient Readers from level 18 (like the other design-space champions).
stats(X1 + "moon_acolyte", (3, 4), (3, 5))
stats(X1 + "starwatcher", (5, 5), (6, 6))
val(X1 + "mabyn_3", "abilities.2.effects.0.power", 1, 2)
val(X1 + "mabyn_3", "abilities.2.effects.0.health", 1, 2)
text(X1 + "mabyn_3", "A Chronicle ends: Allies +1|+1.", "A Chronicle ends: Allies +2|+2.")
level_reward(X1 + "champ_mabyn", 18, [X1 + "patient_reader"] * 2, "Add 2 Patient Readers to the starting deck")

# Halja Fivefold (2026-12-10, Thomas: speed up her level-ups): her second level-up waited for 3 different Key Shards
# held at Round End, which the AI (and most players) cast long before that: 0 of 137 max-star Nightmare battles and 20 of
# 53 fresh ones reached her final form. Now 2 held shards count, the same as her first level-up.
val(X1 + "halja_2", "abilities.2.conditions.0.right", 3, 2)
text(X1 + "halja_2", "Holding 3 different Key Shards counts.", "Holding 2 different Key Shards counts.")
# third round: her summon plants the Chronicle (Chapter I happens at once) instead of putting a card in hand.
_CHRON = ["tale_of_the_wandering_star", "ballad_of_twin_moons", "chronicle_of_the_falling_sky"]
for _form in ("mabyn", "mabyn_3"):
    val(X1 + _form, "abilities.0",
        {"trigger": "on_summon", "effects": [{"op": "choose_random", "options": [[{"op": "create", "card": X1 + c}] for c in _CHRON]}]},
        {"trigger": "on_summon", "effects": [{"op": "choose_random", "options": [[{"op": "summon", "card": X1 + c}] for c in _CHRON]}]})
    text(X1 + _form, "When summoned: Create a random Chronicle.", "When summoned: Plant a random Chronicle.")

# The Void War (2026-12-10, Thomas: raise the 15 Void War champions on the Balanced power setting toward the rest of the
# roster). On Balanced Ashen Road (level 30, all stars) they won 19 of 120 runs (16%) against the base roster's 56%: their
# decks are slower (average cost 2.9 against 2.3) and they bled about twice the Nexus per fight, so their level-ups came
# late (first level-up in 55% of battles against 81%). Every form is a little sturdier and every level-up comes sooner.
VW = "voidwar:"
_VW_STATS = {
    "aethurion": (3, 5), "aethurion_2": (4, 6), "aethurion_3": (5, 7),
    "vaelkor": (3, 3), "vaelkor_2": (4, 4), "vaelkor_3": (5, 5),
    "seralyth": (2, 4), "seralyth_2": (3, 5), "seralyth_3": (4, 6),
    "malzareth": (3, 4), "malzareth_2": (5, 5), "malzareth_3": (9, 6),
    "chronvel": (3, 5), "chronvel_2": (3, 6), "chronvel_3": (4, 7),
    "vorath": (4, 4), "vorath_2": (5, 5), "vorath_3": (7, 7),
    "xyra": (3, 4), "xyra_2": (3, 5), "xyra_3": (4, 6),
    "gorvax": (4, 7), "gorvax_2": (4, 8), "gorvax_3": (6, 10),
    "nethryx": (2, 5), "nethryx_2": (3, 6), "nethryx_3": (4, 7),
    "sythrix": (4, 5), "sythrix_null": (5, 5), "sythrix_spine": (5, 6), "sythrix_hunter": (6, 4), "sythrix_3": (7, 7),
    "ostrag": (5, 6), "ostrag_2": (4, 7), "ostrag_3": (5, 8),
    "lyss": (3, 2), "lyss_2": (4, 3), "lyss_3": (5, 4),
    "draxon": (3, 4), "draxon_2": (3, 5), "draxon_3": (4, 6),
    "kaela": (2, 3), "kaela_2": (3, 4), "kaela_3": (4, 5),
    "orion": (3, 5), "orion_2": (4, 6), "orion_3": (5, 7),
}
_VW_BASE = ("aethurion", "vaelkor", "seralyth", "malzareth", "chronvel", "vorath", "xyra", "gorvax", "nethryx", "sythrix",
            "ostrag", "lyss", "draxon", "kaela", "orion")
for _form, (_p, _h) in _VW_STATS.items():
    if _form not in _VW_BASE:
        stats(VW + _form, (_p, _h), (_p + 1, _h + 1))
_VW_LEVELS = [
    ("aethurion", 6, 4), ("aethurion_2", 15, 10), ("vaelkor", 4, 2), ("vaelkor_2", 10, 5),
    ("seralyth", 5, 4), ("seralyth_2", 12, 8), ("malzareth", 3, 2), ("malzareth_2", 6, 3),
    ("chronvel", 4, 3), ("chronvel_2", 12, 8), ("vorath_2", 8, 6), ("xyra", 6, 4), ("xyra_2", 20, 14),
    ("gorvax", 3, 2), ("gorvax_2", 10, 5), ("nethryx", 3, 2), ("nethryx_2", 8, 6),
    ("sythrix_null", 6, 3), ("sythrix_spine", 6, 3), ("sythrix_hunter", 6, 3),
    ("ostrag", 5, 4), ("ostrag_2", 20, 14), ("lyss", 5, 4), ("lyss_2", 12, 8), ("draxon", 5, 4), ("draxon_2", 16, 11),
    ("kaela", 6, 4), ("kaela_2", 15, 10), ("orion", 8, 6), ("orion_2", 20, 14),
]
for _form, _old, _new in _VW_LEVELS:
    level(VW + _form, _old, _new)
# They also came down a turn late: 8 of them cost 4 and Gorvax 5 (the roster's champions average 3.2), and with stars asleep
# until Round 3 on Balanced their decks passed Round 1 and took 10-20 damage before the champion landed.
for _form in _VW_BASE:
    cost(VW + _form, {"gorvax": 5, "aethurion": 4, "malzareth": 4, "chronvel": 4, "vorath": 4, "nethryx": 4, "sythrix": 4,
                      "ostrag": 4, "orion": 4}.get(_form, 3), 3 if _form == "gorvax" else 2)
# Their starting decks were the most top-heavy in the game (average cost 2.9; the roster 2.3-2.7) and everything they do
# runs through the champion, which on Balanced came down late: stars and Champion's Call sleep until Round 3 there and the
# 2-star's extra mana gem waits for it too. So the champions cost 2 (Gorvax 3) and every deck carries a third champion
# copy (as 16 other starting decks do). To make room, 12 decks trade a 3-4 cost card for one copy of a cheap card of their
# own plan, and Gorvax, Nethryx and Seralyth keep one copy of their dearest card. Champion spells stay at two copies.
_VW_DECKS = {  # champion: (the deck's cards, card swapped out or None, card that ends with one copy)
    "vorath": (["vorath", "apex_hunt", "abyssal_leviathan", "feeding_frenzy", "brood_ravager", "devour", "chitin_stalker", "brood_larva", "razorclaw_drone", "hunger_pangs"],
               "chitin_stalker", "bile_spitter"),
    "xyra": (["xyra", "extinction_bloom", "spore_hive", "spore_cloud", "spore_carrier", "fungal_sentinel", "rot_bloom", "creeping_mold", "puffball_mite", "rotting_gas"],
             "fungal_sentinel", "spore_lancer"),
    "gorvax": (["gorvax", "carapace_cataclysm", "siege_beast", "harden_shell", "chitin_guard", "shell_mother", "molt", "armoured_grub", "acid_thrower", "acid_blood"],
               None, "shell_mother"),
    "nethryx": (["nethryx", "hive_convergence", "neural_leviathan", "mind_tendril", "synapse_drone", "neural_overseer", "sever", "psionic_grub", "psi_brute", "mind_spike"],
                None, "psi_brute"),
    "sythrix": (["sythrix", "perfect_adaptation", "apex_adaptoid", "adaptive_spawn", "mimic_shell", "spined_hunter", "chameleon_stalker", "counter_evolve", "larval_mimic", "ambush_predator"],
                "ambush_predator", "shellback_grazer"),
    "ostrag": (["ostrag", "meltdown_protocol", "siege_walker", "iron_wall_squad", "provoke_fire", "bulkhead_trooper", "heat_sink_engineer", "thermoplasma_blast", "shield_line_recruit", "heavy_gunner"],
               "heavy_gunner", "field_medic"),
    "lyss": (["lyss", "phantom_legion", "spectre_gunship", "target_painter", "optic_recon_drone", "precision_shot", "mirror_cloak", "silent_operative", "spotter", "holo_technician"],
             "precision_shot", "mark_for_death"),
    "draxon": (["draxon", "titan_assembly", "siege_colossus", "welding_arc", "assembly_crane", "servo_hound", "spare_part_crate", "prototype_walker", "junk_collector", "calibration_bot"],
               "prototype_walker", "reinforced_chassis"),
    "kaela": (["kaela", "atmospheric_collapse", "stormwing_interceptor", "thruster_burst", "barrel_roll", "twin_pistols", "jet_wing_cadet", "sky_lancer", "tracer_rounds", "flight_mechanic"],
              "sky_lancer", "hangar_crew"),
    "orion": (["orion", "event_horizon", "graviton_engine", "grav_anchor", "warden_sentinel", "mass_driver", "crushing_pull", "compression_field", "field_surveyor", "gravity_grenade"],
              "mass_driver", "tether_drone"),
    "aethurion": (["aethurion", "solar_coronation", "solar_colossus", "orbiting_shard", "solar_acolyte", "radiant_lancer", "daybreak_ward", "corona_flare", "ivory_herald", "light_weaver"],
                  "radiant_lancer", "solar_flare"),
    "vaelkor": (["vaelkor", "fractured_reality", "riftborne_leviathan", "open_rift", "riftblade_initiate", "fracture_step", "gate_stalker", "dimensional_cut", "rift_scout", "fold_mage"],
                "gate_stalker", "phase_strike"),
    "seralyth": (["seralyth", "infinite_refraction", "prism_colossus", "mirror_facet", "splitting_beam", "grow_crystal", "turquoise_seer", "crystal_choir", "shard_apprentice", "oracle_guard"],
                 None, "crystal_choir"),
    "malzareth": (["malzareth", "ascendant_ruin", "ruin_colossus", "break_the_seal", "fractured_acolyte", "hierarch_ward", "crimson_zealot", "ruinous_cleave", "seal_keeper", "reckless_vow"],
                  "crimson_zealot", "blood_choir"),
    "chronvel": (["chronvel", "temporal_paradox", "clockwork_titan", "moment_recorder", "rewind_pulse", "bronze_sentinel", "second_hand", "echoing_strike", "hour_acolyte", "bronze_chronicler"],
                 "bronze_sentinel", "celestial_gear"),
}
for _champ, (_names, _out, _one) in _VW_DECKS.items():
    _before = {VW + n: 2 for n in _names}
    # the cheap card takes the swapped card's place with one copy (or the deck's dearest card drops to one copy)
    _after = {VW + (_one if n == _out else n): 3 if n == _champ else 1 if n in (_out, _one) else 2 for n in _names}
    val(VW + "starter_" + _champ, "cards", _before, _after)
# The cards that left the decks join the champion's own reward cards, so its runs still offer them.
for _champ, (_names, _out, _one) in _VW_DECKS.items():
    if _out:
        add(VW + "champ_" + _champ, "reward_cards", VW + _out)


# Engagement round 4 (2026-12-12): under enemy rules 8 (src/adventure/run_pressure.gd) these three won 3-4 of 8 runs
# on the 3-star road with second wind (the roster 96%); all were among the slowest fighters (48% of boss fights 8+
# rounds). They level fine, so the buffs are sturdier champions and bodies and an earlier level-up.
# Ulla Barrowmother: her own Frostbite turns her units' Power off, so they need the Health to wait.
stats('expansion1:ulla', (2, 5), (3, 5))
stats('expansion1:ulla_2', (3, 6), (4, 7))
stats('expansion1:ulla_3', (5, 8), (6, 9))
level('expansion1:ulla', 5, 4)
level('expansion1:ulla_2', 12, 9)
stats('expansion1:barrow_cub', (1, 2), (1, 3))
stats('expansion1:den_mother', (3, 4), (3, 5))
stats('expansion1:frost_bear', (5, 5), (5, 6))
stats('expansion1:cave_bear', (4, 5), (5, 5))
# Calliope: enemy lists use her deck's units, so only her forms and her own spells change.
stats('beyond:calliope', (2, 4), (3, 4))
stats('beyond:calliope_2', (3, 5), (4, 6))
stats('beyond:calliope_3', (5, 6), (6, 7))
level('beyond:calliope', 4, 3)
level('beyond:calliope_2', 10, 8)
cost('beyond:last_lullaby', 5, 4)
stats('beyond:hall_of_puppets', (6, 8), (7, 8))
# Sorrel Blackthorn: Bane units die to anything; a point of Health each lets them land their kill.
stats('expansion1:sorrel', (4, 4), (4, 5))
stats('expansion1:sorrel_2', (5, 5), (5, 6))
stats('expansion1:sorrel_3', (6, 7), (7, 8))
level('expansion1:sorrel', 3, 2)
level('expansion1:sorrel_2', 6, 5)
stats('expansion1:toxic_toad', (3, 2), (3, 3))
stats('expansion1:rot_moth', (4, 2), (4, 3))
stats('expansion1:fen_viper', (3, 4), (3, 5))
# Ulla still won 3 of 8: Health alone left her no way to finish a boss. Her Round Start now also grows the ally it
# puts to sleep from level 1 (+1|+2; the old level-2 growth gains the +1 Power too).
add('expansion1:ulla', 'abilities.0.effects', buff('weakest_other_ally', 1, 2))
text('expansion1:ulla', 'Frostbite your weakest other ally.', 'Frostbite your weakest other ally and grant it +1|+2.')
val('expansion1:ulla_2', 'abilities.0.effects.1.power', 0, 1)
text('expansion1:ulla_2', 'grant it +0|+2', 'grant it +1|+2')
# Calliope's first form did nothing by itself: she now puts a random enemy to Sleep when summoned (the old text is
# kept whole inside the new one, so the patch is written out by hand rather than with text()).
add('beyond:calliope', 'abilities', {"trigger": "on_summon", "conditions": [{"type": "compare", "left": {"count": "enemies"}, "op": ">=", "right": 1}],
                                     "effects": [{"op": "grant_keyword", "target": "random_enemy", "keyword": "beyond:asleep", "duration": "permanent"},
                                                 {"op": "stun", "target": "random_enemy"}, {"op": "add_counter", "counter": "lulled", "amount": 1}]})
PATCHES.append(('beyond:calliope', 'text', "Level up: You've put 3 enemies to Sleep.",
                "When summoned: Put a random enemy to Sleep. Level up: You've put 3 enemies to Sleep."))
# ... and her Round Start often froze Snow Hare or Barrow Keeper, the two units in her deck without Slumber, for
# nothing: both now Slumber too.
add('expansion1:snow_hare', 'keywords', 'expansion1:slumber')
add('expansion1:barrow_keeper', 'keywords', 'expansion1:slumber')


# Gameplay round 2 (2026-12-18, Thomas: buff the weakest champions, buffs only). Whole adventures on Nightmare Ashen
# Road at max stars (Power Fantasy, Easy AI, bonds, treasure, spread; 12 runs each; roster about 9 of 12): Sabine 1,
# Raskol 2, Kragmaw 3, Morel 3, Thale 4, Pascal 4. Their lost battles ended on rounds 2-6 with the enemy Nexus barely
# touched and about 10 Nexus lost per won fight, so the buffs are mostly Health on their own (enemy-free) units, plus
# a reach for Raskol, whose control fights ran to round 14. Cards that enemy lists use are left alone.
# Sabine Underveil: her first form made no Masks by itself (her forms' and Ball Hostess/Masked Dancer's extra
# Health is in their first buff lines above).
level('expansion1:sabine', 4, 3)
level('expansion1:sabine_2', 10, 7)
add('expansion1:sabine', 'abilities', {"trigger": "on_summon", "effects": [{"op": "masquerade", "target": "self", "count": 2}]})
# (the old text is kept whole inside the new one, so the patch is written out by hand, as Calliope's was)
PATCHES.append(('expansion1:sabine', 'text', "When one of your Masks shatters, add 1 Ruse. Level up: 3 Ruses.",
                "When summoned: Summon two Masks of me. When one of your Masks shatters, add 1 Ruse. Level up: 3 Ruses."))
# Raskol Deepfield: sturdy, but nothing finished a fight.
val('expansion1:raskol_2', 'abilities.0.effects.1.amount', 1, 2)
text('expansion1:raskol_2', '1 to their Nexus', '2 to their Nexus')
val('expansion1:raskol_3', 'abilities.0.effects.2.amount', 2, 3)
text('expansion1:raskol_3', '2 to their Nexus', '3 to their Nexus')
stats('expansion1:snow_hare_scout', (4, 5), (4, 6))
stats('expansion1:ice_cartographer', (4, 5), (4, 6))
# Kragmaw the Ruinous: lost on rounds 2-6, and reached his second level-up in under half his battles.
stats('expansion1:kragmaw', (6, 6), (6, 8))
stats('expansion1:kragmaw_2', (8, 8), (8, 10))
stats('expansion1:kragmaw_3', (10, 10), (10, 12))
level('expansion1:kragmaw_2', 6, 5)
stats('expansion1:ruinsworn_cultist', (3, 3), (3, 4))
stats('expansion1:causeway_stalker', (5, 4), (5, 5))
stats('expansion1:rubble_gnasher', (5, 5), (5, 7))
stats('expansion1:gorge_tyrant', (7, 7), (8, 9))
# Mother Morel: her deck's units were small and plain.
stats('expansion1:morel', (3, 3), (3, 4))
stats('expansion1:morel_2', (3, 4), (4, 5))
stats('expansion1:morel_3', (5, 6), (6, 7))
stats('expansion1:puffball', (1, 2), (2, 3))
stats('expansion1:mycelium_crawler', (3, 2), (3, 3))
stats('expansion1:toadstool_guard', (3, 4), (3, 5))
stats('expansion1:shelf_fungus_knight', (3, 5), (4, 6))
stats('expansion1:gloom_cap', (1, 3), (2, 3))
stats('expansion1:rotwood_hulk', (6, 6), (7, 8))
# Ambrose Thale: his deck's units are in enemy lists, so his forms carry the buff.
stats('beyond:thale', (3, 4), (3, 6))
stats('beyond:thale_2', (4, 5), (5, 7))
stats('beyond:thale_3', (6, 6), (7, 8))
# Pascal Brightbow: quick fights, but his small units died to the first push.
stats('expansion1:pascal', (3, 4), (3, 6))
stats('expansion1:pascal_2', (4, 5), (4, 7))
stats('expansion1:pascal_3', (6, 7), (6, 9))
level('expansion1:pascal_2', 7, 6)
stats('expansion1:harbour_fiddler', (3, 4), (3, 5))
stats('expansion1:choir_of_gulls', (3, 4), (3, 5))
stats('expansion1:tavern_tenor', (3, 4), (3, 5))
stats('expansion1:deckhand_drummer', (3, 3), (3, 4))
# Health alone moved them only from 17 to 18 of 72 runs won: they lost to attrition (9.4 Nexus lost per won fight,
# the roster 4.2: it wins 31% of fights by Round 3, these 17%). So each also gets staying power on its level track,
# and Sabine's Masks start paying out at her second form.
for _champ in ["expansion1:champ_sabine", "expansion1:champ_raskol", "expansion1:champ_kragmaw", "expansion1:champ_morel",
               "beyond:champ_thale", "expansion1:champ_pascal"]:
    add(_champ, "level_rewards", {"level": 19, "reward": {"max_nexus": 5}, "text": "+5 starting Nexus health"})
    add(_champ, "level_rewards", {"level": 22, "reward": {"regen": 2}, "text": "Regen +2: heal 2 Nexus health after every battle won"})
add('expansion1:sabine_2', 'abilities', {"trigger": "mask_shatters", "effects": [{"op": "damage", "target": "enemy_nexus", "amount": 1}]})
text('expansion1:sabine_2', 'When one of your Masks shatters, add 1 Ruse.', 'A Mask shatters: add 1 Ruse, 1 to the enemy Nexus.')
# Thale and Morel still won 4 of 12 with the level-track buffs: both first forms did nothing when they arrived.
add('beyond:thale', 'abilities', {"trigger": "on_summon", "effects": [{"op": "grant_keyword", "target": "all_allies", "keyword": "beyond:clue", "duration": "permanent"}]})
PATCHES.append(('beyond:thale', 'text', "Level up: you've gathered 3 Clues.", "When summoned: Grant your allies Clue. Level up: you've gathered 3 Clues."))
add('expansion1:morel', 'abilities', {"trigger": "on_summon", "effects": [{"op": "summon", "card": "expansion1:spore", "count": 2}, {"op": "add_counter", "counter": "spores", "amount": 2}]})
PATCHES.append(('expansion1:morel', 'text', "When another ally dies: I get +1|+1. Level up: 5 Spores.", "When summoned: Summon 2 Spores. When another ally dies: I get +1|+1. Level up: 5 Spores."))

# Gameplay round 3 (2026-12-18): Thale and Morel still won 3-4 of 12 Nightmare runs. Their fights ran to round 9 with
# nothing that reaches the enemy Nexus until the final form. Cards of their own join the deck at level 18 (their
# support cards, which no enemy list uses), and their middle forms get reach.
level_reward("beyond:champ_thale", 18, ["beyond:inspector"] * 2, "Add 2 Inspectors to the starting deck")
level('beyond:thale_2', 8, 6)
level_reward("expansion1:champ_morel", 18, ["expansion1:spore_mother"] * 2, "Add 2 Spore Mothers to the starting deck")
add('expansion1:morel_2', 'abilities', {"trigger": "ally_dies", "effects": [{"op": "damage", "target": "enemy_nexus", "amount": 1}]})
PATCHES.append(('expansion1:morel_2', 'text', 'When you summon a Spore: Grant it +1|+1. Level up: 12 Spores.', 'When you summon a Spore: Grant it +1|+1. An ally dies: 1 to the enemy Nexus. Level up: 12 Spores.'))
add('expansion1:morel_3', 'abilities', {"trigger": "ally_dies", "effects": [{"op": "damage", "target": "enemy_nexus", "amount": 2}]})
PATCHES.append(('expansion1:morel_3', 'text', 'When you summon a Spore: Grant it +2|+2. Round End: Summon a Spore.', 'When you summon a Spore: Grant it +2|+2. Round End: Summon a Spore. An ally dies: 2 to the enemy Nexus.'))
early_item("beyond:champ_thale")
val("beyond:champ_thale", "level_rewards.4.level", 11, 1)
echo("beyond:champ_thale", "beyond:the_reveal", "Reveals")

# Whole-roster Nightmare Ashen sweep after round 2 (72.1% won): these 18 lost their one run and won 0-1 of 6 more
# (the roster ~72%). The same level-track staying power as the round-2 six.
ROUND3_WEAK = ["base:champ_tamsin", "beyond:champ_juno", "beyond:champ_tokiko", "astra_elight:champ_ysmeine",
               "astra_rev:champ_kethra", "base:champ_garrow", "base:champ_gorm", "beyond:champ_ada", "beyond:champ_aisling",
               "beyond:champ_aunee", "beyond:champ_ixa", "beyond:champ_kestrel", "beyond:champ_ragna", "beyond:champ_rin",
               "expansion1:champ_garn", "expansion1:champ_hadda", "expansion1:champ_sigrun", "hellbreak:champ_bridget"]
for _champ in ROUND3_WEAK:
    add(_champ, "level_rewards", {"level": 19, "reward": {"max_nexus": 5}, "text": "+5 starting Nexus health"})
    add(_champ, "level_rewards", {"level": 22, "reward": {"regen": 2}, "text": "Regen +2: heal 2 Nexus health after every battle won"})
# The six that still won at most 1 of 6 with that: their deck cards fill enemy lists, so the buffs go on their forms,
# second level-ups and level rewards.
stats('base:tamsin', (4, 6), (5, 7))
stats('base:tamsin_2', (4, 5), (6, 7))
stats('base:tamsin_3', (5, 6), (7, 8))
level('base:tamsin_2', 8, 6)
echo("base:champ_tamsin", "base:wind_the_mainspring", "Wind the Mainsprings")
echo("beyond:champ_tokiko", "beyond:one_more_time", "One More Times")
stats('base:gorm', (4, 6), (5, 7))
stats('base:gorm_2', (6, 8), (7, 9))
stats('base:gorm_3', (8, 10), (9, 11))
level('base:gorm_2', 10, 7)
level('beyond:juno_2', 10, 7)
stats('expansion1:hadda', (3, 5), (4, 6))
stats('expansion1:hadda_2', (4, 6), (5, 7))
stats('expansion1:hadda_3', (6, 8), (7, 9))
stats('astra_rev:kethra', (3, 5), (4, 6))
stats('astra_rev:kethra_2', (4, 6), (5, 8))
stats('astra_rev:kethra_3', (6, 8), (7, 9))
level('astra_rev:kethra_2', 9, 7)
# Gorm and Juno still lost from the first battle on (1 of 12 between them). Gorm is one big body that gets chump
# blocked until his last form: Overwhelm from the start. Juno makes enemies unable to block but her allies hit softly.
add('base:gorm', 'keywords', 'overwhelm')
add('base:gorm_2', 'keywords', 'overwhelm')
add('beyond:juno_2', 'abilities', {"trigger": "on_attack", "effects": [buff("all_allies", 1, 0, "round")]})
add('beyond:juno_3', 'abilities', {"trigger": "on_attack", "effects": [buff("all_allies", 2, 0, "round")]})
PATCHES.append(('beyond:juno_2', 'text', "Round Start: Hack the strongest enemy. Level up: you've Hacked 7 times.", "Round Start: Hack the strongest enemy. Attack: Allies get +1|+0 this round. Level up: you've Hacked 7 times."))
PATCHES.append(('beyond:juno_3', 'text', 'Round Start: Hack every enemy with 4 or less Power.', 'Round Start: Hack every enemy with 4 or less Power. Attack: Allies get +2|+0 this round.'))
# Gorm still won 0 of 6: he wins by Round 3 or his Nexus falls by Round 4-6. Healing from his kills starts at once.
add('base:gorm', 'abilities', {"trigger": "on_kill", "effects": [{"op": "heal", "target": "own_nexus", "amount": 2}]})
PATCHES.append(('base:gorm', 'text', "Round Start: Summon a Morsel. Level up: 3 Morsels eaten.", "Round Start: Summon a Morsel. When I kill a unit, heal your Nexus 2. Level up: 3 Morsels eaten."))
add('base:gorm', 'keywords', 'tough')
add('base:gorm_2', 'keywords', 'tough')
add('base:gorm', 'keywords', 'lifesteal')
add('base:gorm_2', 'keywords', 'lifesteal')
