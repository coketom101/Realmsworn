extends "res://src/progression/progression_rewards.gd"
# Champion levels, XP, unlocks, level rewards and relic loadouts. Works on the profile Dictionary;
# all numbers come from content (progression.json, champions.json), never from code.
# Layers: progression_core.gd (records, currencies, stars, prestige, unlocks) <- progression_rewards.gd (XP, Mastery,
# start bonuses, relics, treasures, signature slot, builds) <- this file (set-up, adventure results, reward slots,
# the champion test bench). A lower layer never calls a function of a higher one.
const ShortRoad = preload("res://src/adventure/short_road.gd")   # the quick length of an adventure
const Heist = preload("res://src/adventure/heist.gd")
const BossChoice = preload("res://src/adventure/boss_choice.gd")   # the prize of the final boss you chose
const Surprise = preload("res://src/progression/surprise.gd")
const PairRun = preload("res://src/adventure/pair_run.gd")   # two champions in one run

# ---------- adventure results ----------
# Applies a finished run to the profile: XP, relics found, records. Returns {xp, levels}.
func apply_run(run_state):
	Heist.settle(run_state)   # a heist's bag is paid or lost (src/adventure/heist.gd)
	var champ = run_state.get("champion_id", "")
	var won = run_state["status"] == "won"
	var open_before = unlocked_now()
	var adv = profile["adventures"]
	var won_before = int(adv["won"])
	var intro_before = intro_wins()
	if won:
		adv["won"] += 1
		adv["completed"][run_state["adventure"]] = int(adv["completed"].get(run_state["adventure"], 0)) + 1
	else:
		adv["lost"] += 1
	var eco = economy()
	# Curses: the run's heat adds a percentage to the XP and currencies it pays (economy "curses").
	var bonus = RunExtras.reward_percent(int(run_state.get("heat", 0)), eco.get("curses", {}))
	# A road the Dark holds pays more the same way (src/progression/encroaching_dark.gd).
	var dark_pay = int(run_state["dark"].get("pay", 0)) if typeof(run_state.get("dark")) == TYPE_DICTIONARY else 0
	bonus += dark_pay
	var result = {"xp": int(run_state.get("xp", 0)) * (100 + bonus) / 100, "levels": [], "currencies": {}, "converted": {}}
	var xtier = clamp(int(run_state.get("prestige", 0)), 0, Prestige.MAX_TIER)
	if xtier > 0:   # prestige adventures pay more XP too
		result["xp"] = int(round(float(result["xp"]) * float(Prestige.pick(prestige_rules(), "reward_mult", xtier))))
	result["xp"] *= max(1, int(eco.get("xp_multiplier", 1)))   # economy "xp_multiplier" (Testing x50)
	# Power dials: the battles won on a preset with a reward_bonus (Balanced +25%) raise the run's XP by their average
	# bonus over all wins (AdventureRun.finish_combat adds up stats "dial_bonus").
	var dial_bonus = float(run_state.get("stats", {}).get("dial_bonus", 0.0))
	var dial_wins = int(run_state.get("stats", {}).get("wins", 0))
	if dial_bonus > 0.0 and dial_wins > 0:
		result["xp"] = int(round(float(result["xp"]) * (1.0 + dial_bonus / dial_wins)))
		result["dial_bonus"] = dial_bonus / dial_wins
	var taught = Stronghold.extra(profile, "champion_xp_percent")   # your library (src/progression/stronghold.gd)
	if taught > 0:
		result["xp"] = int(round(result["xp"] * (100 + taught) / 100.0))
	if run_state.get("girlfriend", false):   # Girlfriend mode doubles champion XP (src/progression/girlfriend_mode.gd)
		result["xp"] *= GirlfriendMode.XP_MULT
	var luck = Surprise.xp_percent(run_state)   # "Surprise me" (src/progression/surprise.gd)
	if luck > 0:
		result["xp"] = int(round(result["xp"] * (100 + luck) / 100.0))
		result["surprise_bonus"] = luck
	var lesson = BossChoice.percent(run_state, "teaching")   # the prize of the final boss you chose (src/adventure/boss_choice.gd)
	if lesson > 0:
		result["xp"] = int(round(result["xp"] * (100 + lesson) / 100.0))
	if won and BossChoice.PRIZES.has(str(run_state.get("boss_prize", ""))):
		result["boss_prize"] = str(run_state["boss_prize"])
	var halves = PairRun.split(result["xp"]) if PairRun.on(run_state) else []
	if not halves.is_empty():   # a pair shares it: half each
		result["shared_xp"] = result["xp"]
		result["xp"] = halves[0]
	if bonus > dark_pay:
		result["curse_bonus"] = bonus - dark_pay
	if dark_pay > 0:
		result["dark_bonus"] = dark_pay
	for relic_id in run_state.get("relics_found", []):
		_note_conversion(result, grant_relic(relic_id))
	# Treasures won in the run (boss rewards or stolen) join the Treasure Vault for good, win or lose.
	for card_id in run_state.get("loot_claimed", []):
		var got = win_treasure(card_id)
		if got.get("new", false):
			result["treasury"] = result.get("treasury", []) + [card_id]
		elif got.has("free_level"):
			result["treasure_levels"] = result.get("treasure_levels", []) + [card_id]
		else:
			_note_conversion(result, got)
	if not eco.is_empty():
		# Economy entry first, then the adventure's own "rewards" (pack adventures: base economy can't name them).
		var own = db.adventures.get(run_state["adventure"], {}).get("rewards", {})
		if typeof(run_state.get("generated")) == TYPE_DICTIONARY and typeof(run_state["generated"].get("rewards")) == TYPE_DICTIONARY:
			own = run_state["generated"]["rewards"]   # a mode's own rewards (modes.json "rewards", e.g. quick runs)
		var fallback = own if typeof(own) == TYPE_DICTIONARY and not own.is_empty() else eco.get("default_rewards", {})
		var table = eco.get("adventure_rewards", {}).get(run_state["adventure"], fallback)
		var gains = table.get("win" if won else "loss", {}).duplicate()
		# World adventures pay their chapter bank, plus the world's own win reward (src/adventure/world.gd).
		if typeof(run_state.get("world")) == TYPE_DICTIONARY:
			gains = World.payout(run_state["world"], won)
		var wins = int(run_state.get("stats", {}).get("wins", 0))
		for name in eco.get("per_battle_win", {}):
			gains[name] = int(gains.get(name, 0)) + wins * int(eco["per_battle_win"][name])
		for relic_id in gains.get("relics", []):
			if db.relics.has(relic_id):
				_note_conversion(result, grant_relic(relic_id))
				result["relics"] = result.get("relics", []) + [relic_id]
		gains.erase("relics")
		# Prestige adventures pay more (economy "prestige" reward_mult) and a won prestige Nightmare adds nova crystals.
		var ptier = clamp(int(run_state.get("prestige", 0)), 0, Prestige.MAX_TIER)
		var pmult = float(Prestige.pick(prestige_rules(), "reward_mult", ptier)) * ShortRoad.share(run_state)   # the quick length pays its part
		pmult *= (100 + BossChoice.percent(run_state, "purse")) / 100.0
		if ptier > 0:
			result["prestige"] = ptier
			if won and db.adventures.get(run_state["adventure"], {}).get("nightmare", false):
				gains["nova_crystals"] = int(gains.get("nova_crystals", 0)) + int(Prestige.pick(prestige_rules(), "nightmare_nova", ptier))
		for name in gains:
			var amount = int(round(float(int(gains[name]) * int(eco.get("multiplier", 1)) * (100 + bonus) / 100) * pmult))
			if amount <= 0:
				continue
			var paid = gain(champ, name, amount)
			var shown = "wild_fragments" if name == "fragments" and paid["key"] == "wild_fragments" else name
			result["currencies"][shown] = int(result["currencies"].get(shown, 0)) + amount
	# Pet Treats for adopting pets (src/progression/pets.gd), win or lose.
	var treats = int(ceil(Pets.treats_for(run_state, won, db.adventures.get(run_state.get("adventure", ""), {})) * ShortRoad.share(run_state)))
	# The Gilded Collection book and golden foes (src/progression/gilded_book.gd), win or lose.
	var gilded = GildedBook.note_run(db, profile, run_state)
	treats += int(gilded["golden"]) * GildedBook.Gilded.GOLDEN_TREATS
	var gilded_gems = int(gilded["gems"]) + int(gilded["golden"]) * GildedBook.Gilded.GOLDEN_GEMS
	if gilded_gems > 0:
		add_currency("gemstones", gilded_gems)
		result["currencies"]["gemstones"] = int(result["currencies"].get("gemstones", 0)) + gilded_gems
	if not gilded["new"].is_empty() or gilded_gems > 0:
		result["gilded"] = gilded
	var moves = TeamBook.note_run(profile, run_state)   # the book of Team Ultimates (src/progression/team_book.gd)
	if not moves.is_empty():
		result["team_moves"] = moves
	if treats > 0:
		add_currency(Pets.TREATS, treats)
		result["currencies"][Pets.TREATS] = int(result["currencies"].get(Pets.TREATS, 0)) + treats
	# Boss materials for the Relic Forge (src/progression/relic_forge.gd), win or lose.
	var mats = RelicForge.pay_run(self, run_state)
	for key in mats:
		result["currencies"][key] = int(result["currencies"].get(key, 0)) + mats[key]
	if champ != "" and db.champions.has(champ):
		var wild_before = currency("wild_fragments")
		var mastery_before = mastery(champ)
		result["levels"] = add_xp(champ, result["xp"])
		if mastery(champ) > mastery_before:   # Mastery ranks past the last level (the experience page lists them)
			result["mastery"] = range(mastery_before + 1, mastery(champ) + 1)
		if currency("wild_fragments") > wild_before:
			result["converted"]["wild_fragments"] = int(result["converted"].get("wild_fragments", 0)) + currency("wild_fragments") - wild_before
		var hist = record(champ)["adventures"]
		var h = hist.get(run_state["adventure"], {"won": 0, "lost": 0})
		var whole = won and not ShortRoad.on(run_state)   # first wins, slots and win marks are for the full length
		# First victory with this champion in this adventure (economy "first_win"; not for modes or random maps).
		if whole and int(h.get("won", 0)) == 0 and not run_state.has("generated") and not eco.get("first_win", {}).is_empty():
			result["first_win"] = _first_win(champ, run_state, eco)
		# Reward slots (2026-12-10): the first `count` different champions to win an adventure each fill one of its
		# slots and are paid the slot reward on top of the first-win reward (economy "reward_slots").
		if whole and int(h.get("won", 0)) == 0 and not run_state.has("generated"):
			var slot = _reward_slot(champ, run_state["adventure"], eco)
			if not slot.is_empty():
				result["reward_slot"] = slot
		# Comeback boon: a run lost before winning more than max_wins battles gives the next run a free power choice.
		var cb = eco.get("comeback", {})
		if not won and not cb.is_empty() and int(run_state.get("stats", {}).get("wins", 0)) <= int(cb.get("max_wins", 0)):
			record(champ)["comeback"] = true
		var paid = Journeys.new(db, self).complete(run_state)
		if not paid.is_empty():
			result["journey"] = paid
		if whole:   # the champion's win mark on this adventure (src/progression/win_marks.gd)
			WinMarks.note_win(h, run_state)
		var tally = "lost" if not won else "won" if whole else "quick"   # quick wins are counted apart: the first full win still pays
		h[tally] = int(h.get(tally, 0)) + 1
		hist[run_state["adventure"]] = h
		# The second champion: the other half of a pair's XP. A lighter duo (a run from before pairs) pays its partner a share on top
		# (economy "curses" partner_xp_percent, default 50).
		var partner = str(run_state.get("second_champion", ""))
		var share = int(eco.get("curses", {}).get("partner_xp_percent", 50))
		if partner != "" and partner != champ and db.champions.has(partner) and share > 0 and result["xp"] > 0:
			result["partner"] = {"champion": partner, "xp": halves[1] if not halves.is_empty() else result["xp"] * share / 100}
			var rank = mastery(partner)
			result["partner"]["levels"] = add_xp(partner, result["partner"]["xp"])
			if mastery(partner) > rank:
				result["partner"]["mastery"] = range(rank + 1, mastery(partner) + 1)
	_record_extras(run_state, won)
	# The Ascent (src/adventure/ascent.gd): a counted win opens the next level; a level's first clear pays its reward.
	var climb = Ascent.note_run(db, profile, run_state, won)
	if not climb.is_empty():
		var paid = {}
		for name in climb.get("rewards", {}):
			var amount = int(climb["rewards"][name]) * int(eco.get("multiplier", 1)) if not eco.is_empty() else int(climb["rewards"][name])
			if amount > 0:
				gain(champ, name, amount)
				paid[name] = amount
		climb["rewards"] = paid
		result["ascent"] = climb
	# Run records (src/progression/run_records.gd): fastest clear, fewest rounds and feats; a feat first earned on
	# an adventure pays a small reward.
	var rr = RunRecords.note_run(profile, run_state, won)
	if not rr.is_empty():
		var diff = int(db.adventures.get(run_state["adventure"], {}).get("difficulty", 1))
		var paid = {}
		var feat_pay = RunRecords.feat_reward(rr["new_feats"], diff, eco.get("feat_reward", RunRecords.FEAT_REWARD))
		for name in feat_pay:
			var amount = int(feat_pay[name]) * int(eco.get("multiplier", 1))
			if amount > 0 and champ != "":
				gain(champ, name, amount)
				paid[name] = amount
		rr["rewards"] = paid
		result["records"] = rr
	# What this run opened (champions and adventures that need wins), and the next thing more wins open (engagement
	# round 12: unlocks used to happen with no word on the results page).
	var open_after = unlocked_now()
	var opened = {}
	for kind in open_after:
		var fresh = open_after[kind].filter(func(id): return not open_before[kind].has(id))
		if not fresh.is_empty():
			opened[kind] = fresh
	if not opened.is_empty():
		result["unlocked"] = opened
		var fresh_list = new_champions()
		for id in opened.get("champions", []):
			if not fresh_list.has(id):
				fresh_list.append(id)
		profile["new_champions"] = fresh_list
	var next = next_unlock()
	if not next.is_empty():
		result["next_unlock"] = next
	if intro_wins() >= 0:   # road features a new player meets one at a time (src/progression/intro_features.gd)
		var features = IntroFeatures.opened(intro_before, intro_wins(), profile)
		if not features.is_empty():
			result["features"] = features
	return result

# How far a new player has come for IntroFeatures (run state "intro_wins": adventures won, two defeats count as one),
# or -1 when the profile has every feature (saves that were past the new-player ladder, "Open everything now", sandbox).
func intro_wins() -> int:
	if str(profile.get("unlock_ladder", "")) != "on" or profile.get("sandbox", false) or profile.get("intro", {}).get("all", false):
		return -1
	return IntroFeatures.wins_of(profile.get("adventures", {}))

# Champions and adventures open now: {"champions": [ids], "adventures": [ids]} (sandbox profiles: everything).
func unlocked_now() -> Dictionary:
	var out = {"champions": [], "adventures": []}
	for id in db.champions:
		if is_unlocked(id):
			out["champions"].append(id)
	for id in db.adventures:
		if why_adventure_locked(id) == "":
			out["adventures"].append(id)
	return out

# The next step of the win ladder: {"wins": adventures still to win, "champions": [ids], "adventures": [ids]} opened
# by the smallest adventures_won requirement above what the profile has won ({} when nothing is left to open that
# way). Adventures that also need another one finished count only when that one is done.
func next_unlock() -> Dictionary:
	if profile.get("sandbox", false):
		return {}
	var won = int(profile["adventures"]["won"])
	var best = -1
	var found = {"champions": [], "adventures": []}
	for kind in ["champions", "adventures"]:
		var table = db.champions if kind == "champions" else db.adventures
		for id in table:
			var req = table[id].get("unlock", {})
			if typeof(req) != TYPE_DICTIONARY:
				continue
			var need = unlock_wins(id) if kind == "champions" else int(req.get("adventures_won", 0))
			if kind == "champions" and profile.get("unlock_kept", []).has(id):
				continue
			if need <= won or not req.get("champion_level", {}).is_empty():
				continue
			if kind == "adventures" and req.get("completed", []).any(func(o): return int(profile["adventures"]["completed"].get(o, 0)) <= 0):
				continue
			if best == -1 or need < best:
				best = need
				found = {"champions": [], "adventures": []}
			if need == best:
				found[kind].append(id)
	if best == -1:
		return {}
	return {"wins": best - won, "champions": found["champions"], "adventures": found["adventures"]}

# What a champion can do next, most pressing first (engagement round 16, for the home page and champion page):
# [{kind, text, ...}] with kinds "star" (a star or bonus star the player can light now, "node"), "prestige" (ready to
# rise a tier), "level" (the next level reward, "xp" [have, need]) and "unlock" (next_unlock: "wins"). At most `limit`.
func next_goals(champ_id, limit = 3) -> Array:
	var out = []
	if not db.champions.has(champ_id) or profile.get("sandbox", false):
		return out
	var const_id = active_constellation(champ_id)
	if const_id != "":
		for n in db.constellations[const_id]["nodes"]:
			if str(n.get("kind", "")) in ["star", "bonus"] and why_cannot_unlock(const_id, n["id"]) == "":
				out.append({"kind": "star", "node": n["id"], "text": "You can light %s now." % str(n.get("name", "a star"))})
				break
	if why_cannot_prestige(champ_id) == "":
		out.append({"kind": "prestige", "text": "Every star is lit: %s can rise to %s." % [_short_name(champ_id), Prestige.tier_name(prestige_tier(champ_id) + 1)]})
	var lvl = level(champ_id)
	if lvl < max_level(champ_id):
		for e in all_rewards(champ_id):
			if int(e["level"]) == lvl + 1 and str(e.get("text", "")) != "":
				var xp = xp_progress(champ_id)
				out.append({"kind": "level", "level": lvl + 1, "xp": xp, "text": "Level %d: %s (%d XP to go)." % [lvl + 1, e["text"], int(xp[1]) - int(xp[0])]})
				break
	var next = next_unlock()
	if not next.is_empty():
		var champs = next.get("champions", []).size()
		var what = ("%d new champions" % champs) if champs > 0 else "a new adventure"
		out.append({"kind": "unlock", "wins": int(next["wins"]), "text": "Win %d more adventure%s to unlock %s." % [int(next["wins"]), "" if int(next["wins"]) == 1 else "s", what]})
	return out.slice(0, limit)

func _short_name(champ_id) -> String:
	var full = str(db.champions.get(champ_id, {}).get("name", champ_id))
	return full.split(",")[0].split(" the ")[0]

# Records secret bosses beaten (profile "secrets") and the highest curse heat won per adventure or mode (profile "heat").
func _record_extras(run_state, won):
	var key = str(run_state.get("mode_id", run_state.get("adventure", "")))
	if not run_state.get("secret_bosses", []).is_empty():
		if typeof(profile.get("secrets")) != TYPE_DICTIONARY:
			profile["secrets"] = {}
		var list = profile["secrets"].get(key, [])
		for id in run_state["secret_bosses"]:
			if not list.has(id):
				list.append(id)
		profile["secrets"][key] = list
	if won and int(run_state.get("heat", 0)) > 0:
		if typeof(profile.get("heat")) != TYPE_DICTIONARY:
			profile["heat"] = {}
		profile["heat"][key] = max(int(profile["heat"].get(key, 0)), int(run_state["heat"]))

func best_heat(key):
	return int(profile.get("heat", {}).get(key, 0)) if typeof(profile.get("heat")) == TYPE_DICTIONARY else 0

func secrets_beaten(key):
	return profile.get("secrets", {}).get(key, []) if typeof(profile.get("secrets")) == TYPE_DICTIONARY else []

func _first_win(champ, run_state, eco) -> Dictionary:
	var fw = eco["first_win"]
	var diff = int(db.adventures.get(run_state["adventure"], {}).get("difficulty", 1))
	var gains = {}
	for name in fw.get("rewards", {}):
		gains[name] = int(gains.get(name, 0)) + int(fw["rewards"][name])
	for name in fw.get("per_difficulty", {}):
		gains[name] = int(gains.get(name, 0)) + int(fw["per_difficulty"][name]) * diff
	var out = {}
	for name in gains:
		var amount = int(gains[name]) * int(eco.get("multiplier", 1))
		if amount > 0:
			gain(champ, name, amount)
			out[name] = amount
	return out

# ---------- reward slots (economy "reward_slots": {count, rewards}) ----------
# The champions that have won this adventure (the ones who filled its slots, and any after), by name order.
func adventure_winners(adv_id) -> Array:
	var out = []
	for champ in profile.get("champions", {}):
		var h = profile["champions"][champ].get("adventures", {}).get(adv_id, {}) if typeof(profile["champions"][champ]) == TYPE_DICTIONARY else {}
		if typeof(h) == TYPE_DICTIONARY and int(h.get("won", 0)) > 0 and db.champions.has(champ):
			out.append(champ)
	out.sort_custom(func(a, b): return str(db.champions[a]["name"]) < str(db.champions[b]["name"]))
	return out

# {"used", "count"} of an adventure's reward slots ({"used": n, "count": 0} when the reward profile has none).
func reward_slots(adv_id) -> Dictionary:
	var count = int(economy().get("reward_slots", {}).get("count", 0))
	return {"used": min(adventure_winners(adv_id).size(), count) if count > 0 else adventure_winners(adv_id).size(), "count": count}

# Pays a slot when one is still free (call before this champion's win is recorded).
func _reward_slot(champ, adv_id, eco) -> Dictionary:
	var rs = eco.get("reward_slots", {})
	var count = int(rs.get("count", 0))
	var used = adventure_winners(adv_id).filter(func(c): return c != champ).size()
	if count <= 0 or used >= count:
		return {}
	var paid = {}
	for name in rs.get("rewards", {}):
		var amount = int(rs["rewards"][name]) * int(eco.get("multiplier", 1))
		if amount > 0:
			gain(champ, name, amount)
			paid[name] = amount
	return {"slot": used + 1, "count": count, "rewards": paid}

# Takes the champion's comeback boon if it has one (main.start_adventure offers it once): the economy's
# "comeback" block, or {} when there is none.
func take_comeback(champ) -> Dictionary:
	if not profile["champions"].get(champ, {}).get("comeback", false):
		return {}
	profile["champions"][champ].erase("comeback")
	return economy().get("comeback", {})

func _note_conversion(result, gains):
	for name in gains:
		result["converted"][name] = int(result["converted"].get(name, 0)) + int(gains[name])

# ---------- champion test bench (sandbox profile only; src/progression/test_bench.gd) ----------
# Every setter returns false (and changes nothing) outside the sandbox profile.
func bench_set_tier(champ_id, tier) -> bool:
	if not TestBench.active(profile) or not db.champions.has(champ_id):
		return false
	TestBench.entry(profile, champ_id)["tier"] = clamp(int(tier), -1, Prestige.MAX_TIER)
	return true

# Switches one star (main or bonus) of the champion's constellations on or off.
func bench_set_star(champ_id, node_id, on) -> bool:
	if not TestBench.active(profile) or not db.champions.has(champ_id):
		return false
	var off = TestBench.entry(profile, champ_id)["off"]
	if on:
		off.erase(node_id)
	elif not off.has(node_id):
		off.append(node_id)
	return true

# Main stars 1..count on and the rest off; bonus stars on or off together.
func bench_set_stars(champ_id, count, bonus = true) -> bool:
	var const_id = active_constellation(champ_id)
	if not TestBench.active(profile) or const_id == "":
		return false
	for n in db.constellations[const_id]["nodes"]:
		var kind = str(n.get("kind", ""))
		if kind == "star":
			bench_set_star(champ_id, n["id"], int(n.get("star", 0)) <= int(count))
		elif kind == "bonus":
			bench_set_star(champ_id, n["id"], bonus)
	return true

# Whether every bonus star of the active constellation is on.
func bench_bonus_on(champ_id) -> bool:
	var const_id = active_constellation(champ_id)
	if const_id == "":
		return false
	for n in db.constellations[const_id]["nodes"]:
		if str(n.get("kind", "")) == "bonus" and not node_unlocked(const_id, n["id"]):
			return false
	return true

# "" when the item can go on that card of the champion's starting deck.
func why_no_bench_item(champ_id, card_id, item_id) -> String:
	if not TestBench.active(profile):
		return "Test items are for the testing profile."
	if not db.items.has(item_id) or str(item_id).contains(Prestige.SEP):
		return "Unknown item."
	if not db.cards.has(card_id):
		return "Unknown card."
	var on = TestBench.items(profile, champ_id).filter(func(p): return p["card"] == card_id)
	var id = card_id
	for p in on:
		if p["item"] == item_id:
			return "That card already has it."
		var next = db.with_item(id, p["item"])
		if next != "":
			id = next
	var why = db.why_no_item(id, item_id)
	if why != "":
		return why.substr(0, 1).to_upper() + why.substr(1) + "."
	if TestBench.items(profile, champ_id).size() >= TestBench.MAX_ITEMS:
		return "At most %d test items." % TestBench.MAX_ITEMS
	return ""

func bench_add_item(champ_id, card_id, item_id) -> bool:
	if why_no_bench_item(champ_id, card_id, item_id) != "":
		return false
	TestBench.entry(profile, champ_id)["items"].append({"card": card_id, "item": item_id})
	return true

func bench_remove_item(champ_id, index) -> bool:
	if not TestBench.active(profile):
		return false
	var list = TestBench.entry(profile, champ_id)["items"]
	if index < 0 or index >= list.size():
		return false
	list.remove_at(index)
	return true

# Back to the sandbox's usual champion: every star on, the usual tier, no test items (level and relics stay).
func bench_reset(champ_id) -> bool:
	if not TestBench.active(profile):
		return false
	TestBench.reset(profile, champ_id)
	return true

# Sandbox only: set a relic's or a treasure's level straight away (up or down).
func set_relic_rank(relic_id, rank) -> bool:
	if not TestBench.active(profile) or not db.relics.has(relic_id) or str(relic_id).contains(RelicRanks.SEP):
		return false
	var ranks = profile.get("relic_ranks", {})
	ranks[relic_id] = clamp(int(rank), 1, max_relic_rank())
	profile["relic_ranks"] = ranks
	return true

func set_treasure_level(card_id, lvl) -> bool:
	if not TestBench.active(profile) or not db.cards.get(TreasureLevels.strip(card_id), {}).get("loot", false):
		return false
	_set_treasure_level(card_id, clamp(int(lvl), 1, max_treasure_level()))
	return true
