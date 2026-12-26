extends RefCounted
# Single in-game source for the effect-engine vocabulary. The studio's rule builder, the in-game
# validator and the text generator read these tables; a test checks them against the JSON schema.
# Param kinds: value, int, card, unit_card, keyword, duration, target, counter, scope, side, effects,
# options, card_type, string, condition, conditions, compare, percent, hand, pick, item, bool, power, zone, rarity, summon_side,
# board_card (a unit or a landmark), unequip_into.

const TRIGGERS = {
	"game_start": "At Game Start", "round_start": "Round Start", "round_end": "Round End",
	"on_play": "When played", "on_summon": "When summoned", "on_attack": "When I attack", "on_strike": "When I strike",
	"on_nexus_strike": "When I strike the enemy Nexus", "on_kill": "When I kill a unit", "on_death": "When I die (Last Breath)",
	"on_survive_damage": "When I survive damage", "on_equip": "When equipped", "on_countdown": "When my countdown ends",
	"ally_survives_damage": "When an ally survives damage", "ally_equipped": "When you equip an ally",
	"ally_countdown_completes": "When an allied countdown ends", "ally_summoned": "When you summon an ally",
	"ally_dies": "When an ally dies", "ally_kills": "When an ally kills a unit", "ally_strikes_nexus": "When an ally strikes the enemy Nexus",
	"ally_attacks": "When an ally attacks", "enemy_attacks": "When an enemy attacks (that unit is the event unit)", "spell_cast": "When you cast a spell", "champion_levels_up": "When your champion levels up",
	"enemy_dies": "When an enemy dies",
	"on_block": "When I block (that unit is the attacker)", "ally_blocks": "When an ally blocks",
	"on_damaged": "When I take damage", "you_heal": "When you heal a unit or your Nexus",
	"card_drawn": "When you draw a card", "card_discarded": "When you discard a card",
	"card_created": "When you create a card", "ally_forged": "When you Forge",
	"foreseen": "When you Foresee", "landmark_destroyed": "When an allied landmark is destroyed",
	"enemy_frostbitten": "When you Frostbite an enemy", "on_support": "When I Support an ally (that unit is the ally)",
	"nexus_half": "When your Nexus first falls to half health (once per battle)",
	"scheme_announced": "When you announce a scheme (playing as a boss)", "scheme_bluffed": "When you swap an announced scheme for another one",
	"scheme_landed": "When one of your schemes lands", "scheme_stopped": "When one of your schemes is stopped", "enemy_schemes": "When your opponent announces a scheme",
	"card_played": "When you play a card", "enemy_plays": "When your opponent plays a card",
	"enemy_draws": "When your opponent draws a card", "enemy_overdraws": "When your opponent draws with a full hand",
	"you_steal": "When you steal a card or unit", "you_capture": "When one of your units captures (that unit is the holder)", "ally_wins_duel": "When an ally wins a duel (that ally is the event unit)", "discord_kill": "When Discord kills an enemy (event_card: the dead unit's card)", "ally_refuses_death": "When an ally refuses to die (Deathless)", "on_rival_defeated": "When my Rival dies",
	"ally_gains_stacks": "When an ally gains stacks of a keyword",
	"on_struck": "When a unit strikes me (that unit is the striker)",
	"ally_grafted": "When you Graft (that unit is the receiver)",
	"ally_throws": "When an ally throws its equipment (that ally is the event unit)",
	"ally_honed": "When an item on an ally is Honed (that unit)", "ally_joins": "When a unit crosses to your side (that unit)",
	"reflection_shatters": "When one of your Reflections dies (that unit is its original)", "talisman_rolled": "When a Talisman lands on an ally (that unit)",
	"on_beat": "When you play a card On the Beat", "drumroll": "When you play your third card On the Beat in a round",
	"season_turns": "When the Wheel of seasons starts or turns",
	"mask_shatters": "When one of your Masks shatters (that unit is its real unit)", "knot_played": "When you play a Knot",
	"wyrm_wakes_on_enemy": "When the Wyrm wakes on your opponent (the Din reached 20 on their card)", "gambit_pays": "When one of your Gambits comes true (at Round End)",
	"enemy_discards": "When your opponent discards a card", "hex_bursts": "When a Hex you planted goes off", "chime_rung": "When one of your Chimes rings", "counter_added": "When one of your counters goes up (value counter_steps reads how many steps it passed)", "count_raised": "When any count of yours goes up, also one the game keeps (powers and relics only)", "balloon_pops": "When one of your Balloons pops (the event card is the card it copied)",
	"on_spot": "When I step on a Spot", "spot_springs": "When a Spot you made springs (that unit)",
	"on_barrier_break": "When my Barrier breaks", "ally_barrier_breaks": "When an ally's Barrier breaks (that unit)",
	"nexus_damaged": "When your Nexus takes damage", "enemy_nexus_damaged": "When the enemy Nexus takes damage", "nexus_overheals": "When you heal your Nexus past full",
	"you_invert": "When you Invert a unit (swap its Power and Health; that unit)",
	"ally_recurs": "When an ally Recurs (comes back into play from the top of your deck; that unit)",
	"on_stacks_gone": "When my last stack of a keyword is gone (a Sleeper's last Thaw melts)",
	"on_strike_unit": "When I strike a unit (that unit is the event unit)",
	"regalia_claimed": "When you claim the Regalia", "regalia_lost": "When your opponent takes the Regalia from you",
	"ally_coalesces": "When three of your allies Coalesce into one (that unit)",
	"partners_join": "When two of your Partners become one (that unit)",
	"signature_move": "When your champion uses its Signature Move (that champion)",
	"snare_sprung": "When one of your Snares springs",
	"on_unveil": "When I'm unveiled (turned face up)",
	"ally_unveils": "When one of your Veiled allies is unveiled (that unit)",
	"card_tumbles": "When a card in your line Tumbles again (that card)",
	"ultimate_used": "When you use your Ultimate", "guard_broken": "When you break the enemy's guard",
	"throne_changed": "When you change thrones", "throne_falls": "When one of your two thrones falls",
	"card_rewritten": "When you Rewrite a card (that card)", "beast_bursts": "When a beast bursts out of your deck (that unit)",
	"card_shuffled_in": "When you shuffle a card into your deck (that card)", "on_calm": "When I calm down at Round End",
	"nexus_strikes_unit": "When your Nexus strikes an enemy (that unit)",
}

const TARGETS = {
	"chosen": "the chosen target", "chosen2": "the second chosen target", "chosen3": "the third chosen target", "all_chosen": "every chosen target", "self": "me", "event_unit": "that unit", "all_allies": "all allies", "other_allies": "other allies",
	"all_enemies": "all enemies", "all_units": "all units", "all_equipped_allies": "equipped allies", "random_ally": "a random ally",
	"random_enemy": "a random enemy", "ally_champions": "your champions", "team_champions": "both champions of a Team Ultimate", "strongest_ally": "your strongest ally", "weakest_ally": "your weakest ally",
	"strongest_other_ally": "your strongest other ally", "weakest_other_ally": "your weakest other ally",
	"strongest_enemy": "the strongest enemy", "copied_enemy": "the enemy I was copied from", "weakest_enemy": "the weakest enemy", "own_nexus": "your Nexus",
	"frostbitten_enemies": "each Frostbitten enemy", "stunned_enemies": "each Stunned enemy",
	"attacking_allies": "your attacking allies", "enemy_reflections": "your Reflections on the enemy's board",
	"summoned": "the unit just summoned", "reached": "it (the units the last effect summoned or reached)", "all_ally_masks": "your Masks",
	"strongest_enemy_follower": "the strongest enemy follower", "weakest_enemy_follower": "the weakest enemy follower",
	"random_enemy_follower": "a random enemy follower", "weakest_ally_follower": "your weakest follower", "weakest_other_follower": "your weakest follower of another name", "strongest_ally_follower": "your strongest follower",
	"enemy_nexus": "the enemy Nexus", "all_ally_landmarks": "your landmarks", "all_enemy_landmarks": "enemy landmarks", "soonest_ally_landmark": "your landmark closest to going off",
	"neighbours": "the allies beside me", "event_neighbours": "the units beside that unit", "leftmost_ally": "your leftmost ally",
	"rightmost_ally": "your rightmost ally", "centre_ally": "your ally in the middle", "chosen_neighbours": "the units beside the chosen one",
	"frostbitten_allies": "each Frostbitten ally", "stunned_allies": "each Stunned ally",
}

const CARD_TARGETS = ["any_unit", "ally_unit", "enemy_unit", "any_landmark", "ally_landmark", "enemy_landmark", "ally_countdown",
	"any_equipped_unit", "ally_equipped_unit", "enemy_equipped_unit"]
const CARD_TYPES = ["unit", "spell", "equipment", "landmark"]
const SPEEDS = ["burst", "focus", "fast", "slow"]
const RARITIES = ["common", "rare", "epic", "legendary"]
const LEVEL_COUNTERS = ["self_kills", "ally_kills", "allies_survived_damage", "allies_equipped", "countdowns_completed", "spells_cast", "allies_died", "nexus_strikes", "enemies_died",
	"cards_drawn", "cards_discarded", "cards_created", "cards_tossed", "forges", "foresees", "blocks", "cards_played", "enemy_cards_played",
	"cards_stolen", "units_stolen", "units_captured", "recruited", "volley_units", "rivals_defeated", "stacks_added", "champion_levelups", "grafts", "attacks", "attacks_round", "spells_cast_round", "gold_gained", "hones", "talismans", "talismans_drawn", "units_joined", "reflections_shattered", "wyrm_feasts", "insight", "units_played", "ruses", "knots_played", "duels_won", "beats", "drumrolls", "seasons_turned",
	"enemy_discards", "units_borrowed", "nexus_hits", "hexes_burst", "chimes_rung", "chimes_rung_round", "executions", "barriers_broken", "nexus_overhealed", "inverts", "gestated", "nexus_strikes_round", "rampage_damage", "recurs", "equipment_passed",
	"different_cards", "gems_gained", "rings", "swells", "swelled", "iterations", "washed_up", "countdowns_round", "bombs_planted", "discord_kills", "regalia_claims", "regalia_rounds", "ripens", "fused", "harmonized", "amalgams", "bided", "spillovers", "surges", "terrains", "edge_plays", "moves", "snares_set", "snares_sprung", "unwoven", "veiled", "unveils", "crewed", "terrain_rounds", "coda_cast", "coalesced", "reprises",
	"tumbles", "ultimates", "guard_breaks", "powers_stolen", "bribes", "bribe_gold", "thrones_changed", "thrones_fallen", "rewrites", "climbs", "bursts", "nexus_blows"]
const PERSONALITIES = ["aggressive", "defensive", "control", "combo", "midrange", "landmark", "equipment", "champion", "boss", "auto"]
# Optional per-enemy tuning of a personality ("ai_weights": {name: number 0-6}); see src/ai/ai_personality.gd.
const AI_WEIGHTS = ["aggression", "safety", "board", "cards", "removal", "hold", "landmark", "equipment", "champion", "spells", "chump", "landmark_cap"]
const COUNTS = ["allies", "enemies", "hand", "deck", "enemy_deck", "landmarks", "equipped_allies", "dead_allies", "spell_mana", "mana", "gems", "levelups", "fine_items", "din", "masks", "season", "attackers", "enemy_hand", "attack_token", "strong_allies", "notebook", "spots"]
const COMPARE_OPS = [">=", ">", "<=", "<", "==", "!="]
# Keyword rules (op keyword_rule, Combat.kw_bonus): keyword -> the rules it has. Any stacking keyword also takes
# "stacks" (more stacks each time some are added); "spells" is no keyword: your spells' damage and drain.
const KEYWORD_RULES = {"impact": ["damage"], "corrupted": ["damage"], "wither": ["amount"], "gloom": ["power", "threshold", "spell_damage"],
	"tough": ["amount"], "fury": ["power", "health"], "lifesteal": ["extra"], "regeneration": ["grow"], "overwhelm": ["extra"],
	"vulnerable": ["damage"], "frostbite": ["damage", "shatter"], "stun": ["damage"], "ephemeral": ["power"], "barrier": ["power"], "spells": ["damage", "double"], "deep": ["threshold"],
	"buffs": ["stay"], "nexus": ["shield", "tough"],
	"reign": ["hit_cap", "nexus_cap", "free_cards"]}   # a boss you play as (src/adventure/lair_run.gd)
# Which cards in your hand an effect changes (param kind "hand").
const HAND_CARDS = {
	"hand": "the cards in your hand", "hand_units": "the units in your hand", "hand_spells": "the spells in your hand",
	"hand_champions": "the champions in your hand", "random_hand_card": "a random card in your hand", "hand_edges": "the leftmost and rightmost cards in your hand",
	"newest_hand_card": "the newest card in your hand", "costliest_hand_card": "the costliest card in your hand",
	"costliest_hand_unit": "the costliest unit in your hand",
}
# Which card a discard takes (param kind "pick").
# Where a summon goes (param kind "summon_side").
const SUMMON_SIDES = {"own": "your side", "enemy": "the enemy's side", "fewer": "the side with fewer units"}
# Where taken-off equipment goes (param kind "unequip_into").
const UNEQUIP_INTO = {"hand": "back to its owner's hand", "destroy": "destroyed", "steal": "into your hand"}
# Which hand cards a Knot ties (param kind "knot_pick").
const SEASON_NAMES = ["spring", "summer", "autumn", "winter"]
const KNOT_PICKS = {"cheapest": "your two cheapest cards", "unit_and_spell": "your cheapest unit and cheapest spell"}
const PICKS = {"cheapest": "cheapest first", "costliest": "costliest first", "random": "at random"}
# Which equipment card op equip_from_hand takes from hand (param kind "equip_pick"; Orla's rack takes the newest).
const EQUIP_PICKS = {"costliest": "costliest first", "cheapest": "cheapest first", "random": "at random", "newest": "the newest"}
# What a Rewrite may do to a card (param kind "rewrite"; SmallLands.REWRITES).
const REWRITES = {"any": "bigger numbers, everyone, or twice", "bigger": "bigger numbers", "wider": "one becomes all", "again": "it happens twice",
	"bigger_or_wider": "bigger numbers or everyone", "smaller": "smaller numbers"}
# Where a stolen card comes from (param kind "zone").
const ZONES = {"deck": "the top of the enemy deck", "hand": "the enemy hand (at random)", "loot": "the boss loot in the enemy deck"}

# op -> {params: {name: kind}, required: [names], text: template}
const OPS = {
	"tumble": {"params": {"count": "value", "newest": "bool"}, "required": [], "text": "The last {count} cards you played this round Tumble again"},
	"overcharge": {"params": {"toll": "value"}, "required": [], "text": "Your Ultimate never burns out; every use after the first costs {toll} Nexus health"},
	"charge_ultimate": {"params": {"amount": "value"}, "required": ["amount"], "text": "Charge your Ultimate {amount}%"},
	"raise_guard": {"params": {"amount": "value"}, "required": ["amount"], "text": "The enemy Nexus gets a guard bar of {amount}"},
	"batter": {"params": {"amount": "value"}, "required": ["amount"], "text": "Batter the enemy's guard {amount}"},
	"steal_power": {"params": {"count": "value", "otherwise": "effects"}, "required": [], "text": "Steal {count} power(s) from the enemy. If it has none: {otherwise}"},
	"fill_purse": {"params": {"amount": "value"}, "required": ["amount"], "text": "Put {amount} gold in your purse for Bribes"},
	"second_throne": {"params": {"percent": "value"}, "required": [], "text": "Raise a second throne with {percent}% of your Nexus health"},
	"change_throne": {"params": {}, "required": [], "text": "Change thrones"},
	"heal_throne": {"params": {"amount": "value", "raise": "bool"}, "required": ["amount"], "text": "Heal your other throne {amount}"},
	"rewrite": {"params": {"rewrite": "rewrite", "ask": "bool", "newest": "bool", "side": "side"}, "required": [], "text": "Rewrite a card in {side} hand ({rewrite})"},
	"climb": {"params": {"amount": "value"}, "required": [], "text": "Your beasts climb {amount} cards now"},
	"herd": {"params": {"card": "unit_card", "count": "value", "same": "bool"}, "required": [], "text": "Put {count} {card} at the bottom of your deck"},
	"boil_over": {"params": {"target": "target"}, "required": [], "text": "{target} boils over (it counts as a level-up)"},
	"arm_nexus": {"params": {"power": "value", "keyword": "keyword"}, "required": [], "text": "Your Nexus gains +{power} Power {keyword}"},
	"strike_together": {"params": {"target": "target"}, "required": [], "text": "Both champions of a Team Ultimate strike {target}"},
	"nexus_strike": {"params": {"target": "target"}, "required": [], "text": "Your Nexus strikes {target}"},
	"damage": {"params": {"target": "target", "max_power": "value", "min_power": "value", "amount": "value", "with_keyword": "keyword", "with_subtype": "subtype", "without_subtype": "subtype", "without_keyword": "keyword", "count_as": "counter", "spare_allies": "bool"}, "required": ["target", "amount"], "text": "Deal {amount} to {target}"},
	"heal": {"params": {"target": "target", "max_power": "value", "min_power": "value", "amount": "value", "with_keyword": "keyword", "with_subtype": "subtype", "without_subtype": "subtype"}, "required": ["target", "amount"], "text": "Heal {target} {amount}"},
	"drain": {"params": {"target": "target", "amount": "value"}, "required": ["target", "amount"], "text": "Drain {amount} from {target}"},
	"buff": {"params": {"target": "target", "max_power": "value", "min_power": "value", "power": "value", "health": "value", "duration": "duration", "with_keyword": "keyword", "with_subtype": "subtype", "without_subtype": "subtype", "without_keyword": "keyword", "count_as": "counter", "everywhere": "bool", "scope": "scope"}, "required": ["target"], "text": "Grant {target} +{power}|+{health} {duration}"},
	"set_stats": {"params": {"target": "target", "power": "value", "health": "value"}, "required": ["target"], "text": "Set {target} to {power}|{health}"},
	"grant_keyword": {"params": {"target": "target", "max_power": "value", "min_power": "value", "keyword": "keyword", "duration": "duration", "with_keyword": "keyword", "with_subtype": "subtype", "without_subtype": "subtype", "without_keyword": "keyword", "everywhere": "bool", "scope": "scope"}, "required": ["target", "keyword"], "text": "Grant {target} {keyword} {duration}"},
	"remove_keyword": {"params": {"target": "target", "keyword": "keyword", "with_keyword": "keyword", "without_keyword": "keyword"}, "required": ["target", "keyword"], "text": "Remove {keyword} from {target}"},
	"frostbite": {"params": {"target": "target", "max_power": "value", "min_power": "value"}, "required": ["target"], "text": "Frostbite {target}"},
	"stun": {"params": {"target": "target", "max_power": "value", "min_power": "value"}, "required": ["target"], "text": "Stun {target}"},
	"kill": {"params": {"target": "target", "max_power": "value", "min_power": "value", "with_subtype": "subtype", "without_subtype": "subtype"}, "required": ["target"], "text": "Kill {target}"},
	"silence": {"params": {"target": "target"}, "required": ["target"], "text": "Silence {target}"},
	"unequip": {"params": {"target": "target", "into": "unequip_into"}, "required": ["target"], "text": "Take the equipment off {target} ({into})"},
	"recall": {"params": {"target": "target"}, "required": ["target"], "text": "Recall {target}"},
	"obliterate": {"params": {"target": "target", "max_power": "value", "min_power": "value"}, "required": ["target"], "text": "Obliterate {target}"},
	"transform": {"params": {"target": "target", "card": "unit_card", "max_power": "value", "min_power": "value", "keep": "bool"}, "required": ["target", "card"], "text": "Transform {target} into {card}"},
	"create_copy": {"params": {"target": "target"}, "required": ["target"], "text": "Create a copy of {target} in hand"},
	"advance_countdown": {"params": {"target": "target", "amount": "value"}, "required": ["target", "amount"], "text": "Advance {target} {amount}"},
	"destroy_landmark": {"params": {"target": "target"}, "required": ["target"], "text": "Destroy {target}"},
	"discord": {"params": {"amount": "value", "fighter": "target", "rally": "bool"}, "required": [], "text": "Sow Discord {amount}: the strongest enemy strikes another random enemy, which strikes back"},
	"distort": {"params": {"of": "string", "item": "item", "onto": "string", "into": "target", "count": "value", "ephemeral": "bool"}, "required": ["item"], "text": "Create a Distorted copy ({item}) of {of}"},
	"regalia": {"params": {}, "required": [], "text": "Claim the Regalia (its holder draws 1 more at Round Start; striking the holder's Nexus takes it)"},
	"ripen": {"params": {"amount": "value"}, "required": [], "text": "Ripen {amount}: your stacks, countdowns and champion level counters each go up"},
	"coalesce": {"params": {"target": "target", "copies": "value", "keyword": "string"}, "required": [], "text": "{target} Coalesces with {copies} other copies of itself on your board"},
	"fuse": {"params": {"host": "card_list", "partner": "card"}, "required": ["host", "partner"], "text": "Your {host} takes in your {partner}"},
	"harmonize": {"params": {"total": "value", "card": "board_card"}, "required": ["total", "card"], "text": "Harmonize {total}: followers whose costs add up to {total} become {card}"},
	"amalgam": {"params": {"count": "value", "card": "unit_card"}, "required": ["card"], "text": "Your last {count} dead followers return as one {card}"},
	"mark_spot": {"params": {"side": "string", "at": "string", "count": "value", "target": "target", "keyword": "keyword", "keep": "bool"}, "required": ["keyword"], "text": "Mark a {keyword} Spot"},
	"study": {"params": {"target": "target"}, "required": [], "text": "Write the keywords of {target} in your Notebook"},
	"grant_studied": {"params": {"target": "target", "count": "value", "duration": "duration"}, "required": [], "text": "Grant {target} {count} keywords from your Notebook {duration}"},
	"bide": {"params": {"card": "card", "rounds": "value"}, "required": ["card", "rounds"], "text": "In {rounds} rounds, {card} happens for free"},
	"spillover": {"params": {"below": "value", "count": "value"}, "required": ["below"], "text": "Play a random card from your deck that costs less than {below} for free"},
	"set_snare": {"params": {"card": "card"}, "required": ["card"], "text": "Set a {card} Snare face down"},
	"extra_moves": {"params": {"amount": "value"}, "required": ["amount"], "text": "Use your Signature Move {amount} more time each round"},
	"unweave": {"params": {"max_cost": "value"}, "required": [], "text": "Cancel the newest enemy spell on the stack (costing up to {max_cost})"},
	"unveil": {"params": {"target": "target"}, "required": ["target"], "text": "Unveil {target} for free"},
	"reprise": {"params": {"amount": "value", "count": "value", "pick": "string"}, "required": [], "text": "Reprise {count}: a spell you cast this battle returns as a Fleeting copy costing {amount} less"},
	"copy_landmark": {"params": {"target": "target"}, "required": ["target"], "text": "Plant a copy of {target} on your side, with the same countdown left"},
	"draw": {"params": {"amount": "value", "side": "side", "card": "card", "champion": "bool", "unless_in_hand": "bool", "subtype": "subtype"}, "required": ["amount"], "text": "Draw {amount}"},
	"summon": {"params": {"card": "board_card", "count": "value", "side": "summon_side", "improve_power": "value", "improve_health": "value"}, "required": ["card"], "text": "Summon {count} {card} {side}"},
	"create": {"params": {"card": "card", "count": "value", "fleeting": "bool", "improve_cost": "value", "improve_power": "value", "improve_health": "value"}, "required": ["card"], "text": "Create {count} {card} in hand"},
	"ring": {"params": {"count": "value", "all": "bool"}, "required": [], "text": "Ring {count} Chimes from your deck"},
	"shuffle_into_deck": {"params": {"card": "card", "count": "value", "side": "side", "within": "value", "together": "bool"}, "required": ["card"], "text": "Shuffle {count} {card} into {side} deck (among the top {within})"},
	"revive": {"params": {"count": "value", "ephemeral": "bool", "keep": "bool"}, "required": [], "text": "Revive your {count} most recently dead allies"},
	"mill": {"params": {"amount": "value", "side": "side", "wash_up": "bool", "bottom": "bool", "leave": "value"}, "required": ["amount"], "text": "Discard the top {amount} cards of {side} deck"},
	"keyword_rule": {"params": {"keyword": "rule_keyword", "rule": "string", "amount": "value", "on": "rule_side"}, "required": ["keyword", "rule", "amount"], "text": "{on}: {keyword} {rule} +{amount} for the rest of the battle"},
	"rally": {"params": {}, "required": [], "text": "Rally"},
	"share_keywords": {"params": {"target": "target", "with_subtype": "subtype", "with_keyword": "keyword"}, "required": ["target"], "text": "{target} share their keywords: each gets every keyword any of them has"},
	"mirror_strongest": {"params": {"target": "target", "with_subtype": "subtype", "with_keyword": "keyword"}, "required": ["target"], "text": "{target} take the Power, Health and keywords of your strongest matching other unit"},
	"echo": {"params": {"trigger": "trigger", "amount": "value"}, "required": ["trigger"], "text": "For the rest of the battle, your {trigger} effects go off {amount} more time(s)"},
	"refill_mana": {"params": {"amount": "value"}, "required": ["amount"], "text": "Refill {amount} mana"},
	"gain_gem": {"params": {"amount": "value"}, "required": ["amount"], "text": "Gain {amount} mana gem(s)"},
	"gain_spell_mana": {"params": {"amount": "value"}, "required": ["amount"], "text": "Gain {amount} spell mana"},
	"add_counter": {"params": {"counter": "counter", "amount": "value", "scope": "scope", "side": "side"}, "required": ["counter", "amount"], "text": "Add {amount} to counter {counter}"},
	"repeat": {"params": {"times": "value", "effects": "effects"}, "required": ["effects"], "text": "{times} times: {effects}"},
	"sequence": {"params": {"effects": "effects"}, "required": ["effects"], "text": "{effects}"},
	"choose_random": {"params": {"options": "options", "only_valid": "bool"}, "required": ["options"], "text": "One at random: {options}"},
	"choose_one": {"params": {"options": "options", "labels": "string"}, "required": ["options"], "text": "Choose one: {options}"},
	"win_game": {"params": {"reason": "string"}, "required": [], "text": "You win the game"},
	"tax": {"params": {"cards": "hand", "amount": "value"}, "required": ["amount"], "text": "Enemy {cards} cost {amount} more"},
	"shatter_gem": {"params": {"amount": "value"}, "required": ["amount"], "text": "Shatter {amount} enemy mana gem(s)"},
	"reduce_cost": {"params": {"cards": "hand", "amount": "value", "card": "card", "deck": "bool"}, "required": ["cards", "amount"], "text": "Reduce the cost of {cards} by {amount}"},
	"gain_power": {"params": {"power_id": "power", "unique": "bool"}, "required": ["power_id"], "text": "Gain the power {power_id} for this battle"},
	"lose_power": {"params": {"power_id": "power"}, "required": [], "text": "Lose the power {power_id}"},
	"buff_hand": {"params": {"cards": "hand", "power": "value", "health": "value"}, "required": ["cards"], "text": "Grant {cards} +{power}|+{health}"},
	"give_item": {"params": {"cards": "hand", "item": "item"}, "required": ["cards", "item"], "text": "Give {cards} the item {item}"},
	"discard": {"params": {"amount": "value", "pick": "pick", "side": "side"}, "required": ["amount"], "text": "Discard {amount} card(s) from {side} hand ({pick})"},
	"execute": {"params": {"amount": "value", "per_kill": "effects"}, "required": ["amount"], "text": "Execute: kill each enemy with {amount} Health or less, then for each: {per_kill}"},
	"swap_stats": {"params": {"target": "target", "without_keyword": "keyword"}, "required": ["target"], "text": "Invert {target} (swap its Power and Health)"},
	"toss": {"params": {"amount": "value"}, "required": ["amount"], "text": "Toss {amount} (obliterate non-champion cards from the bottom of your deck)"},
	"forge": {"params": {"target": "target", "amount": "value"}, "required": ["target", "amount"], "text": "Forge {target} by {amount}"},
	"copy_spell": {"params": {}, "required": [], "text": "Cast a copy of that spell"},
	"saga": {"params": {}, "required": [], "text": "Sing your Saga: cast the last spell you cast this round again, free"},
	"copy_to_hand": {"params": {"count": "value", "amount": "value", "fleeting": "bool"}, "required": [], "text": "Create {count} copy of that card in your hand, costing {amount} less"},
	"swell": {"params": {"amount": "value"}, "required": ["amount"], "text": "Raise your Nexus and its maximum by {amount}"},
	"iterate": {"params": {"keyword": "keyword", "power": "value", "health": "value"}, "required": ["keyword"], "text": "Grant every unit with {keyword} in your hand and deck +{power}|+{health}"},
	"foresee": {"params": {"amount": "value"}, "required": ["amount"], "text": "Foresee {amount} (look at the top cards of your deck and put one on top)"},
	"add_stacks": {"params": {"target": "target", "keyword": "keyword", "amount": "value", "count_as": "counter", "with_keyword": "keyword", "with_subtype": "subtype", "without_subtype": "subtype", "without_keyword": "keyword", "everywhere": "bool", "scope": "scope"}, "required": ["target", "keyword", "amount"], "text": "Give {target} {amount} {keyword}"},
	"spend_stacks": {"params": {"target": "target", "keyword": "keyword", "effects": "effects", "always": "bool"}, "required": ["target", "keyword", "effects"], "text": "Spend all {keyword} on {target}, then (N = the number spent): {effects}"},
	"cleanse": {"params": {"target": "target"}, "required": ["target"], "text": "Cleanse {target} (remove harmful keywords, Frostbite and Stun)"},
	"summon_copy": {"params": {"ephemeral": "bool", "without": "keyword"}, "required": [], "text": "Summon a copy of that card (Ephemeral if set, without {without})"},
	"balloon": {"params": {"target": "target", "card": "card", "count": "value"}, "required": [], "text": "Summon a Balloon of {target} (when it pops, that card's summon effects go off again)"},
	"gain_gold": {"params": {"amount": "value"}, "required": ["amount"], "text": "Gain {amount} adventure gold (paid if you win the battle)"},
	"graft": {"params": {"target": "target", "into": "target"}, "required": ["target"], "text": "Graft {target} into {into} (it keeps their Power, Health and keywords)"},
	"inherit": {"params": {"target": "target", "helpful": "bool"}, "required": ["target"], "text": "{target} take the keywords and stacks of the unit that died"},
	"steal_unit": {"params": {"target": "target", "until": "until", "mark": "keyword", "with_subtype": "subtype", "max_power": "value", "min_power": "value"}, "required": ["target"], "text": "Seize {target} (take control of it) {until}"},
	"capture": {"params": {"target": "target", "holder": "target"}, "required": ["target"], "text": "{holder} captures {target} (it comes back when {holder} leaves play)"},
	"duel": {"params": {"target": "target", "fighter": "target", "on_win": "effects"}, "required": ["target"], "text": "{fighter} duels {target}: strikes first, and if {target} lives it strikes back"},
	"steal_card": {"params": {"from": "zone", "amount": "value"}, "required": [], "text": "Filch {amount}: steal from {from} into your hand"},
	"recruit": {"params": {"count": "value", "max_cost": "value", "subtype": "subtype"}, "required": [], "text": "Recruit {count}: summon the first unit in your deck costing at most {max_cost} {subtype}"},
	"volley": {"params": {"count": "value", "card": "unit_card", "power": "value"}, "required": ["count"], "text": "Volley {count}: summon {count} attacking Spectral Blades (+{power}|+0) that vanish after striking"},
	"reflect": {"params": {"target": "target"}, "required": [], "text": "{target} casts a Reflection onto the enemy's board"},
	"din": {"params": {"amount": "value", "at_least": "value"}, "required": [], "text": "The Wyrm stirs: the Din rises by {amount} (at least {at_least}, never past 19)"},
	"season": {"params": {"amount": "value"}, "required": [], "text": "Start the Wheel of seasons, or turn it {amount} seasons on"},
	"masquerade": {"params": {"target": "target", "count": "value"}, "required": [], "text": "{target} summons {count} Masks of itself"},
	"knot": {"params": {"pick": "knot_pick"}, "required": [], "text": "Knot {pick} in hand"},
	"gambit": {"params": {"pay": "effects"}, "required": ["pay"], "text": "Make a Gambit. If it comes true: {pay}"},
	"outfit": {"params": {"target": "target", "rarity": "rarity"}, "required": ["target"], "text": "Outfit {target} with a random {rarity} item"},
	"hone": {"params": {"target": "target", "amount": "value", "each": "bool", "all_items": "bool"}, "required": [], "text": "Hone {amount} (raise the lowest-rarity item on {target} a rarity)"},
	"talisman": {"params": {"count": "value", "luck": "value"}, "required": [], "text": "Talisman: roll a rarity and grant {count} allies its stats and keywords"},
	"throw_equipment": {"params": {"thrower": "target", "target": "target", "bonus": "value", "into": "unequip_into", "keep": "bool", "then": "effects"}, "required": [], "text": "{thrower} throws its equipment at {target} for its Power + {bonus}, then: {then}"},
	"equip_from_hand": {"params": {"target": "target", "pick": "equip_pick", "subtype": "string"}, "required": [], "text": "Equip {target} with an equipment card from your hand ({pick}) for free"},
	"pass_equipment": {"params": {"target": "target", "power": "value", "health": "value"}, "required": [], "text": "The equipment of the ally that died passes to {target}, which gets +{power}|+{health}"},
	"conjure": {"params": {"card_type": "card_type", "subtype": "subtype", "max_cost": "value", "tokens": "bool"}, "required": [], "text": "Conjure (choose 1 of 3 {subtype} {card_type} cards to create in hand)"},
}

const CONDITIONS = {
	"damage_is_noncombat": {"params": {}, "required": [], "text": "the damage was not from combat"},
	"event_unit_is_champion": {"params": {}, "required": [], "text": "that unit is a champion"},
	"event_unit_has_keyword": {"params": {"keyword": "keyword"}, "required": ["keyword"], "text": "that unit has {keyword}"},
	"event_is_other": {"params": {}, "required": [], "text": "it is another unit"},
	"event_card_is": {"params": {"card": "card"}, "required": ["card"], "text": "the card is {card}"},
	"event_card_type": {"params": {"card_type": "card_type"}, "required": ["card_type"], "text": "the card is a {card_type}"},
	"event_unit_subtype": {"params": {"subtype": "subtype"}, "required": ["subtype"], "text": "that unit is a {subtype}"},
	"event_card_subtype": {"params": {"subtype": "subtype"}, "required": ["subtype"], "text": "the card is a {subtype}"},
	"event_card_region": {"params": {"region": "string"}, "required": ["region"], "text": "the card is from {region}"},
	"event_unit_survives": {"params": {}, "required": [], "text": "that unit survives"},
	"event_unit_is_ally": {"params": {}, "required": [], "text": "that unit is your ally"},
	"source_is_champion": {"params": {}, "required": [], "text": "I am a champion"},
	"source_is_attacking": {"params": {}, "required": [], "text": "I am attacking"},
	"event_card_is_champion": {"params": {}, "required": [], "text": "that card is a champion"},
	"event_unit_has_stacks": {"params": {"keyword": "keyword", "value": "value"}, "required": ["keyword"], "text": "that unit has at least {value} {keyword}"},
	"champion_on_board": {"params": {"card": "card"}, "required": [], "text": "you have a champion on board"},
	"compare": {"params": {"left": "value", "op": "compare", "right": "value"}, "required": ["left", "right"], "text": "{left} {op} {right}"},
	"counter_at_least": {"params": {"counter": "counter", "value": "value", "scope": "scope"}, "required": ["counter", "value"], "text": "counter {counter} is at least {value}"},
	"round_at_least": {"params": {"value": "int"}, "required": ["value"], "text": "it is round {value} or later"},
	"on_beat": {"params": {}, "required": [], "text": "this card is On the Beat"},
	"season_is": {"params": {"season": "season"}, "required": ["season"], "text": "it is {season}"},
	"event_rarity_at_least": {"params": {"rarity": "rarity"}, "required": ["rarity"], "text": "the Talisman or Hone reached {rarity} or better"},
	"source_has_status": {"params": {"status": "string"}, "required": ["status"], "text": "I am {status}"},
	"top_card_type": {"params": {"card_type": "card_type"}, "required": ["card_type"], "text": "the top card of your deck is a {card_type}"},
	"holds_regalia": {"params": {"side": "side"}, "required": [], "text": "{side} holds the Regalia"},
	"played_from_edge": {"params": {}, "required": [], "text": "it was played from the edge of your hand"},
	"surged": {"params": {}, "required": [], "text": "its Surge was paid"},
	"bribed": {"params": {}, "required": [], "text": "its Bribe was paid"},
	"on_throne": {"params": {"seat": "int"}, "required": ["seat"], "text": "you sit on throne {seat}"},
	"took_path": {"params": {"path": "string"}, "required": ["path"], "text": "your champion took the {path} path"},
	"chance": {"params": {"percent": "percent"}, "required": ["percent"], "text": "{percent}% chance"},
	"not": {"params": {"condition": "condition"}, "required": ["condition"], "text": "NOT ({condition})"},
	"any": {"params": {"conditions": "conditions"}, "required": ["conditions"], "text": "any of ({conditions})"},
}

const ITEM_SLOTS = ["unit", "champion", "spell", "equipment", "landmark"]
const ART_MOTIFS = ["crown", "flame", "eye", "skull", "gear", "wave", "snowflake", "horns", "blade", "spiral", "sun", "helix", "maw", "banner", "anvil", "moon", "mirror", "lantern", "claw"]
const CURRENCIES = ["fragments", "wild_fragments", "star_crystals", "nova_crystals", "gemstones", "stardust", "pet_treats"]
const STAR_NODE_KINDS = ["star", "bonus", "regional", "custom"]
const STAR_EFFECT_KEYS = ["max_nexus", "start_gold", "heal_bonus", "regen", "vision", "relic_slots", "revives", "rerolls", "powers", "cards", "relics", "items", "acquire_items", "support_items", "perks"]
const MAP_NODE_TYPES = ["encounter", "elite", "boss", "shop", "healer", "card", "power", "relic", "gold", "event", "item", "champion",
	"upgrade", "removal", "treasure", "trader"]
# A secret stop's "secret" conditions (adventure_run.secret_open); "flags" are set by event options, "hint" is text.
const SECRET_KEYS = ["elites", "gold", "powers", "nexus", "visited", "flags", "hint", "wins", "flawless", "heat", "duo"]
# Curses and duos (src/adventure/run_extras.gd, content kinds "curses" and "duos").
# Ascent levels (src/adventure/ascent.gd) are curses with "ascent" (level), "replaces" (an earlier level) and "first_clear".
const CURSE_FIELDS = ["id", "name", "text", "heat", "group", "mutators", "start", "run", "unlock", "ascent", "replaces", "first_clear"]
const CURSE_MUTATORS = ["enemy_powers", "player_powers", "enemy_nexus", "ai_level", "encounter_effects", "elite_effects", "boss_effects", "final_effects", "enemy_nexus_percent", "enemy_power_percent"]
const CURSE_START = ["nexus", "gold", "rerolls", "revives"]
const CURSE_RUN = ["price_percent", "heal_percent", "reward_options"]
const DUO_FIELDS = ["id", "name", "text", "champions", "match", "powers", "start", "priority"]
# Wayfarer stops (src/adventure/wayfarers.gd, content kind "stops").
const STOP_KINDS = ["tiers", "trader", "event"]
const STOP_TIERS = ["common", "rare", "epic"]
const TRADER_SERVICES = ["reroll", "revive", "heal", "max_nexus", "power", "item", "sell_card", "cut_card", "copy_card",
	"trade_power", "burden_ware"]
const EVENT_REQUIRES = ["gold", "powers", "nexus", "region", "champion", "relic", "flag", "no_flag", "hint", "guest_stars",
	"wins", "hurt", "deck"]
# Library event fields read by the story deck (src/adventure/stories.gd).
const STORY_EVENT_FIELDS = ["weight", "road", "road_only", "after", "min_wins", "story"]
const AI_LEVELS = ["easy", "normal", "hard"]
const QUEST_PERIODS = ["daily", "weekly", "monthly", "achievement"]
# What quests and achievements count, from finished adventures (Goals.run_stats).
const GOAL_STATS = ["adventures_played", "adventures_won", "nightmares_won", "battles_won", "elites_won", "bosses_won", "gold_earned",
	"cards_added", "items_added", "powers_gained", "supports_recruited", "relics_found", "champion_levels", "modes_won",
	# counted from every battle against the AI (Goals.BATTLE_STATS) and from other events
	"cards_played", "spells_cast", "champion_levelups", "nexus_strikes", "units_destroyed", "blocks", "single_battles_won", "tournaments_won", "gf_adventures_won", "gf_hearts", "gf_saves", "gf_auto_picks", "gf_hints_taken", "pet_pats", "pets_adopted",
	# the newer features (src/progression/feature_stats.gd)
	"rivals_beaten", "hunters_beaten", "enemies_recruited", "cards_fused", "last_stands_won", "missions_done", "golden_foes", "oaths_kept", "trials_won", "giants_felled", "giant_parts", "night_wins",
	"ground_wins", "portent_wins", "bond_wins", "guards_broken", "ultimates", "team_ultimates", "plans_stopped", "tides_turned", "grudges_settled", "places_freed", "hearts_broken", "season_wins", "relics_forged", "expeditions_home", "lair_heroes", "lairs_held", "heroes_corrupted",
	"bounty_clues", "bounties_slain", "monsters_slain", "heists_won", "echoes_beaten", "risks_won", "challengers_beaten", "goals_reached", "pair_wins",
	# read from the profile when shown, achievements only (Goals.STATE_STATS)
	"champion_level", "stars_unlocked", "champions_unlocked", "legend_level", "endless_floor", "regions_won", "ascent_level",
	"stronghold_levels", "keepsakes_found", "gilded_cards", "features_met", "team_moves", "bosses_held"]
const STATE_GOAL_STATS = ["champion_level", "stars_unlocked", "champions_unlocked", "legend_level", "endless_floor", "regions_won", "ascent_level",
	"stronghold_levels", "keepsakes_found", "gilded_cards", "features_met", "team_moves", "bosses_held"]
# A rotating quest can pick one of these from the period's seed when it starts.
const QUEST_PICKS = ["champion", "region", "adventure"]
const WEEKDAYS = ["mon", "tue", "wed", "thu", "fri", "sat", "sun"]
const REWARD_CHOICES = ["", "card", "power", "relic", "item", "champion", "upgrade"]
const COMBAT_NODE_TYPES = ["encounter", "elite", "boss"]
const REWARD_KEYS = ["gold", "heal", "max_nexus", "cards", "powers", "choose", "count", "pool", "copies", "min_rarity",
	"target", "support_items", "then", "versions", "revives", "rerolls", "remove", "curse"]
# Reward "target": which cards an item choice may go on ("" any card, "champion" your champion cards).
const REWARD_TARGETS = ["", "champion"]
# Adventure "enemy_scaling" keys (AdventureRun.ENEMY_SCALING): percent of enemy Nexus per power, support, item; cap.
const ENEMY_SCALING_KEYS = ["per_power", "per_support", "per_item", "max", "ramp_start", "ramp_per_win"]
# enemy_scaling "stats_from_powers" keys (AdventureRun.STATS_FROM_POWERS).
const STATS_FROM_POWERS_KEYS = ["start", "per", "max", "stats", "effects", "gems"]
const RESTRICTIONS = {"per_round": "times per round", "per_game": "times per battle", "per_adventure": "times per adventure"}

# Default values the editor fills in when a new op or condition is picked.
static func default_effect(op):
	var e = {"op": op}
	for name in OPS[op]["required"]:
		e[name] = default_param(OPS[op]["params"][name])
	if op == "foresee":
		e["amount"] = 3
	if op == "add_stacks":
		e["keyword"] = "sunder"
	if op == "spend_stacks":
		e["keyword"] = "ember"
		e["target"] = "self"
	return e

static func default_condition(t):
	var c = {"type": t}
	for name in CONDITIONS[t]["required"]:
		c[name] = default_param(CONDITIONS[t]["params"][name])
	if t == "compare":
		c["op"] = ">="   # the engine's default, written out so the rules text shows it
	return c

static func default_param(kind) -> Variant:
	match kind:
		"value", "int":
			return 1
		"percent":
			return 50
		"target":
			return "random_enemy"
		"keyword":
			return "tough"
		"card", "unit_card", "board_card":
			return "base:recruit"
		"duration":
			return "permanent"
		"counter":
			return "my_counter"
		"scope":
			return "game"
		"side":
			return "enemy"
		"effects":
			return [{"op": "draw", "amount": 1}]
		"options":
			return [[{"op": "draw", "amount": 1}], [{"op": "rally"}]]
		"card_type":
			return "unit"
		"hand":
			return "hand_units"
		"pick":
			return "cheapest"
		"zone":
			return "deck"
		"rarity":
			return "common"
		"summon_side":
			return "own"
		"unequip_into":
			return "hand"
		"knot_pick":
			return "cheapest"
		"equip_pick":
			return "costliest"
		"rewrite":
			return "any"
		"season":
			return "spring"
		"item":
			return "base:item_whetstone"
		"compare":
			return ">="
		"until":
			return "round_end"
		"bool":
			return true
		"power":
			return "base:power_red_harvest"
		"condition":
			return {"type": "event_unit_is_champion"}
		"conditions":
			return [{"type": "event_unit_is_champion"}]
	return ""

# Music slots (content/base/music.json, src/content/music_library.gd): where a track can play.
# victory and defeat are stingers that play once; the rest loop.
const MUSIC_SLOTS = ["menu", "map", "battle", "boss", "final_boss", "victory", "defeat", "shop", "healer"]
