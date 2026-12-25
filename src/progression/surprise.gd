extends RefCounted
# "Surprise me" (Thomas, 2026-12-25): the game picks an unlocked champion, one of its star sets and an adventure that
# suits how far the champion has come, and pays a little extra for playing it. No UI here: the panel is
# src/ui/surprise_panel.gd, main.start_surprise sets out. The bonus is the reward profile's "surprise" {gold: more
# starting gold, xp_percent: more champion XP at the end, win or lose}; the run carries it as state["surprise"].
const DEFAULT_PAY = {"gold": 50, "xp_percent": 25}
const StarSets = preload("res://src/progression/star_sets.gd")
const FEWEST = 3             # champions, and adventures, to choose from before it is offered
const NIGHTMARE_LEVEL = 30   # Nightmares only come up for champions with all six stars and this level

static func pay(economy) -> Dictionary:
	var out = DEFAULT_PAY.duplicate()
	out.merge(economy.get("surprise", {}), true)
	return out

static func pay_text(p: Dictionary) -> String:
	var bits = []
	if int(p["gold"]) > 0:
		bits.append("%d extra gold to start with" % int(p["gold"]))
	if int(p["xp_percent"]) > 0:
		bits.append("%d%% more champion XP" % int(p["xp_percent"]))
	return " and ".join(PackedStringArray(bits))

static func champions(db, prog) -> Array:
	var out = db.champions.keys().filter(func(id): return prog.is_unlocked(id))
	out.sort()
	return out

# The adventures a champion may set out on now.
static func open_roads(db, prog, champ) -> Array:
	var out = db.adventures.keys().filter(func(a): return prog.why_adventure_locked(a) == "" and db.adventure_champions(db.adventures[a]).has(champ))
	out.sort()
	return out

# Neither far too hard nor a walk for a champion with this many stars and this level (the world map suggests three
# stars for every five of an adventure's difficulty).
static func suits(adv: Dictionary, stars: int, level: int) -> bool:
	if adv.get("nightmare", false):
		return stars >= 6 and level >= NIGHTMARE_LEVEL
	var hardest = 1 + stars * 5 / 3
	var d = int(adv.get("difficulty", 1))
	return d <= hardest and d >= min(hardest - 3, 4)

# The open adventures that suit the champion; when none does, the easiest open ones.
static func roads(db, prog, champ) -> Array:
	var all = open_roads(db, prog, champ)
	var good = all.filter(func(a): return suits(db.adventures[a], prog.stars(champ), prog.level(champ)))
	if not good.is_empty() or all.is_empty():
		return good
	var least = all.map(func(a): return int(db.adventures[a].get("difficulty", 1))).min()
	return all.filter(func(a): return int(db.adventures[a].get("difficulty", 1)) == least)

# Its own set and the spare ones; a champion made in the studio has only what it has.
static func sets(db, prog, champ) -> Array:
	var all = prog.constellations_for(champ)
	var numbered = all.filter(func(c): return StarSets.number(db, c) > 0)
	return numbered if not numbered.is_empty() else all

# Offered once a first adventure has been started and there is something to choose from.
static func ready(db, prog) -> bool:
	if int(prog.profile.get("adventures", {}).get("started", 0)) < 1:
		return false
	var who = champions(db, prog)
	return who.size() >= FEWEST and open_roads(db, prog, who[0]).size() >= FEWEST

# {"champion", "set" (a constellation id, "" when it has none), "adventure"}, or {} when nothing can be played.
# `last` is the pick before this one: neither its champion nor the one played last comes up again at once.
static func pick(db, prog, rng, last := {}) -> Dictionary:
	var who = champions(db, prog)
	var played = str(prog.profile.get("last_champion", ""))
	var fresh = who.filter(func(c): return c != played and c != last.get("champion", ""))
	if not fresh.is_empty():
		who = fresh
	rng.shuffle(who)
	for champ in who:
		var where = roads(db, prog, champ)
		if where.size() > 1:
			where.erase(last.get("adventure", ""))
		if where.is_empty():
			continue
		var worn = sets(db, prog, champ)
		return {"champion": champ, "set": worn[rng.next_int(worn.size())] if not worn.is_empty() else "",
			"adventure": where[rng.next_int(where.size())]}
	return {}

# The bonus on a run that has just started.
static func mark(run_state: Dictionary, p: Dictionary) -> void:
	run_state["surprise"] = {"gold": int(p["gold"]), "xp_percent": int(p["xp_percent"])}
	run_state["gold"] = int(run_state.get("gold", 0)) + int(p["gold"])

static func xp_percent(run_state: Dictionary) -> int:
	var s = run_state.get("surprise", {})
	return int(s.get("xp_percent", 0)) if typeof(s) == TYPE_DICTIONARY else 0
