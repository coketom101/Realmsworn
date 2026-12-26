extends RefCounted
# Two champions (Thomas, 2026-12-25): an adventure with a pair of champions instead of one and its supports. Both come
# at full strength, and the enemies answer it. No UI here; the slot for the second champion is src/ui/pair_ui.gd,
# tests are tests/suites/pair_run.gd.
#
#   deck       both starting decks, each as its star set changes it, shuffled into one
#   powers     the star powers, Mark and level powers of both; a power both have counts once
#   bonuses    starting items, cards, bonus-star items and perks of both; numbers (Nexus, gold, healing, rerolls ...)
#              are the better of the two (join)
#   relics     the relics both wear; the same relic counts once
#   lead       the champion picked first: the run, its Journey leg, first-win reward, treasure and pet are theirs. The
#              other is state["second_champion"], as a duo partner always was, so the duo bonus still counts
#   XP         half each (Progression.apply_run)
#   supports   nobody else joins: a support champion stop is a Sworn Bond (an item for one of the two, dress), and any
#              other reward that would bring a champion offers the same (reward). The bonus stars that arm supports arm
#              the other one of the pair instead (arm)
#   hand       one of the two is always in the opening hand, also after the swap (battle config "open_champion", Combat)
#   together   their Team Ultimate needs less charge (assets/heroics/team_ultimates.json "pair_need")
#   enemies    more Nexus and strength (ANSWER), never a weaker pair
#
# On with mode_opts {"second": <champion>, "pair": true}: main sets it for every run with a second champion. A run with
# "second" alone (a run saved or shared before this) stays the lighter duo it was: a few of the partner's cards.
const RunPressure = preload("res://src/adventure/run_pressure.gd")
const StarSets = preload("res://src/progression/star_sets.gd")
const Synergies = preload("res://src/content/synergies.gd")

const BETTER = ["max_nexus", "start_gold", "heal_bonus", "regen", "vision", "relic_slots", "revives", "rerolls"]
const NAME = "Sworn Bond"
const TEXT = "Your two champions share what they carry: choose an item for one of them."
const OFFER_WORDS = {"a support champion joins you": "an item for one of your two champions",
	"they join you: a support champion": "an item for one of your two champions"}

# What the enemies get for the second champion (percent). Rows are named by AdventureRun.answer_row; a missing one
# falls back to normal or nightmare. Tuned with
# tools/simulate_adventure.gd "pair" (docs/balance/two_champions_2026-12-25.md). Static vars so the sims can try numbers.
static var ANSWER = {
	"boosted": {"easy": {"nexus": 35, "power": 0}, "normal": {"nexus": 40, "power": 0}, "nightmare": {"nexus": 55, "power": 0}},
	"balanced": {"easy": {"nexus": 35, "power": 0}, "normal": {"nexus": 50, "power": 0}, "nightmare": {"nexus": 60, "power": 8}, "nightmare_top": {"nexus": 90, "power": 30}}}

static func on(state) -> bool:
	return bool(state.get("pair", false))

# The two champions of a run, the lead first ([] when it is not a pair's run).
static func champions(state) -> Array:
	return [str(state.get("champion_id", "")), str(state.get("second_champion", ""))] if on(state) else []

# Everybody you play in this run: the pair, or the one champion.
static func players(state) -> Array:
	return champions(state) if on(state) else [str(state.get("champion_id", ""))]

# ---------- setting out ----------
# The start bonuses of both (Progression.start_bonuses), as one for AdventureRun.start. The second champion's star set
# goes in "star_set2".
static func join(lead: Dictionary, second: Dictionary) -> Dictionary:
	var out = lead.duplicate(true)
	for k in BETTER:
		out[k] = max(int(lead.get(k, 0)), int(second.get(k, 0)))
	for k in ["powers", "acquire_items", "support_items"]:
		out[k] = lead.get(k, []).duplicate(true)
		for x in second.get(k, []):
			if not out[k].has(x):
				out[k].append(x)
	for k in ["cards", "items"]:
		out[k] = lead.get(k, []).duplicate(true)
		out[k].append_array(second.get(k, []).duplicate(true))
	out["perks"] = lead.get("perks", {}).duplicate()
	for k in second.get("perks", {}):
		out["perks"][k] = int(out["perks"].get(k, 0)) + int(second["perks"][k])
	if not second.get("star_set", {}).is_empty():
		out["star_set2"] = second["star_set"].duplicate()
	return out

# The relics of both without repeats, the lead's first.
static func relics(lead: Array, second: Array) -> Array:
	var out = lead.duplicate()
	for id in second:
		if not out.has(id):
			out.append(id)
	return out

# The items bonus stars give to support champions go on the pair's own two cards.
static func arm(run) -> void:
	var state = run.state
	for cid in champions(state):
		var card = str(run.db.champions[cid]["card"])
		for item in state.get("support_items", []):
			for i in range(state["deck"].size()):
				if run.db.base_of(state["deck"][i]) == card:
					var id = run.db.with_item(state["deck"][i], item)
					if id != "":
						state["deck"][i] = id

# ---------- on the road ----------
# Support champion stops of the run's own map become Sworn Bonds. After every map the run gets.
static func dress(run) -> void:
	if not on(run.state):
		return
	var nodes = run.adventure().get("nodes", [])
	if not nodes.any(func(n): return n.get("type", "") == "champion"):
		return
	var copy = nodes.duplicate(true)
	for n in copy:
		if n.get("type", "") == "champion":
			n["type"] = "item"
			n["bond"] = true
			n["name"] = NAME
			n["description"] = TEXT
			n["reward"] = reward(run, n.get("reward", {}) if typeof(n.get("reward")) == TYPE_DICTIONARY else {})
	run.keep_map(copy)

# A reward as this run gets it: one that would bring a support champion offers items for the two instead. More
# champions to choose from is more items to choose from, and better armed supports mean a second item.
static func reward(run, r: Dictionary) -> Dictionary:
	if not on(run.state) or (r.get("choose", "champion") != "champion"):
		return r
	var out = r.duplicate(true)
	out["choose"] = "item"
	out["target"] = "champion"
	out["count"] = 3 + run.perk("support_options")
	for k in ["pool", "support_items", "copies"]:
		out.erase(k)
	if run.perk("support_item_bonus") > 0 and not out.has("then"):
		out["then"] = {"choose": "item", "target": "champion"}
	return out

# An event option as this run words it.
static func option(run, o: Dictionary) -> Dictionary:
	if not on(run.state) or typeof(o.get("label")) != TYPE_STRING:
		return o
	for words in OFFER_WORDS:
		if o["label"].contains(words):
			var out = o.duplicate(true)
			out["label"] = o["label"].replace(words, OFFER_WORDS[words])
			return out
	return o

# Which of the two a card suits: made for that champion, or in a synergy bucket it plays towards ([] neither, or not a pair's run).
static func suits(db, state, card_id) -> Array:
	var out = []
	for i in range(champions(state).size()):
		var cid = champions(state)[i]
		var plays = Synergies.of_champion(db, cid) + [str(state.get(["star_set", "star_set2"][i], {}).get("focus", ""))]
		var card = db.cards.get(db.base_of(card_id), {})
		if str(card.get("support_of", "")) == cid or db.champions[cid].get("reward_cards", []).has(db.base_of(card_id)) or Synergies.of_card(db, card_id).any(func(s): return plays.has(s)):
			out.append(cid)
	return out

# Whose starting deck brought a card: {base card id: champion id}. Cards found on the road are not in it.
static func owners(db, state) -> Dictionary:
	var out = {}
	for i in [1, 0]:   # (a card both brought counts as the lead's)
		if i < champions(state).size():
			var cid = champions(state)[i]
			for id in StarSets.deck_list(db, cid, str(state.get(["star_set", "star_set2"][i], {}).get("id", ""))):
				out[db.base_of(id)] = cid
	return out

# ---------- in battle ----------
static func answer(run) -> Dictionary:
	if not on(run.state):
		return {"nexus": 0, "power": 0}
	var rows = ANSWER["boosted" if RunPressure.boosted(run) else "balanced"]
	return rows.get(run.answer_row(), rows["nightmare" if run.adventure().get("nightmare", false) else "normal"]).duplicate()

# ---------- at the end ----------
# The run's XP for the lead and for the second champion: half each.
static func split(xp: int) -> Array:
	return [xp - xp / 2, xp / 2]

# What each of the two did over the run's battles: {champion id: {"plays", "dmg", "kills", "levels", "ults"}}.
static func deeds(db, state) -> Dictionary:
	var out = {}
	for cid in champions(state):
		var sum = {"plays": 0, "dmg": 0, "kills": 0, "levels": 0, "ults": 0}
		var kind = db.champion_kind(str(db.champions.get(cid, {}).get("card", "")))
		for b in state.get("recap", {}).get("battles", []):
			var h = b.get("heroes", {}).get(kind, {})
			for k in sum:
				sum[k] += int(h.get(k, 0))
		out[cid] = sum
	return out
