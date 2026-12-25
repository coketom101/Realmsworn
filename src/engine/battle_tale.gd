extends RefCounted
# What a battle was like, round by round, for the story on the run's end page (src/progression/run_story.gd). Combat
# owns one per battle (Combat.tale) and only ever writes to it: no rule reads it, so it is not in CLONE_FIELDS and the
# AI's look-ahead copies carry none (null). A resumed battle replays its moves and so tells the same story again.
# A new counter worth telling about needs one word in COUNTS (Combat._count reports it here by itself).
const COUNTS = {"enemies_died": "kills", "ultimates": "ultimates", "guard_breaks": "breaks", "parts_broken": "parts", "plans_stopped": "plans", "tides_turned": "tides"}
const MAX_CARDS = 6   # cards remembered per round

var rounds = [{}, {}]   # side -> {round: {"dmg", "kills", "levels", "ultimates", "breaks", "parts", "plans", "tides", "cards": [ids], "form"}}
var teams = [[], []]     # side -> its Team Ultimates: [{"id", "name", "lead", "with"}] (src/engine/team_ult.gd)
var heroes = [{}, {}]    # side -> {champion kind: {"plays", "dmg" (to the Nexus), "kills", "levels", "ults"}}: what each champion did
var low = [-1, -1]      # side -> the lowest its Nexus stood after a hit (-1: never hit)

func _at(c, p: int) -> Dictionary:
	var r = int(c.round_num)
	if not rounds[p].has(r):
		rounds[p][r] = {"dmg": 0, "kills": 0, "levels": 0, "ultimates": 0, "breaks": 0, "parts": 0, "plans": 0, "tides": 0, "cards": [], "form": ""}
	return rounds[p][r]

# Side p's Nexus lost `dealt`: the other side's round.
func hit(c, p: int, dealt: int):
	_at(c, 1 - p)["dmg"] += dealt
	var left = max(0, int(c.players[p]["nexus"]))
	low[p] = left if low[p] < 0 else min(low[p], left)

func count(c, p: int, key: String, n: int):
	_at(c, p)[COUNTS[key]] += n

func deed(p: int, kind: String, key: String, n: int):
	if not heroes[p].has(kind):
		heroes[p][kind] = {"plays": 0, "dmg": 0, "kills": 0, "levels": 0, "ults": 0}
	heroes[p][kind][key] += n

func teamed(c, p: int, move: Dictionary, lead: String, with: String):
	for card in [lead, with]:
		deed(p, c.db.champion_kind(card), "ults", 1)
	teams[p].append({"id": move["id"], "name": move["name"], "lead": c.db.base_of(lead), "with": c.db.base_of(with)})

func played(c, p: int, card_id: String):
	var kind = c.db.champion_kind(card_id)
	if kind != "":
		deed(p, kind, "plays", 1)
	var cards = _at(c, p)["cards"]
	if cards.size() < MAX_CARDS and not cards.has(card_id):
		cards.append(card_id)

func levelled(c, p: int, form: String):
	var r = _at(c, p)
	r["levels"] += 1
	r["form"] = c.db.base_of(form)

# Side p's best round: {"round", "dmg", "kills", "levels", "ultimates", "breaks", "cards", "form", "score"} ({} when
# nothing happened). Damage counts for itself and for how much of the enemy Nexus it was.
func best_round(c, p: int) -> Dictionary:
	var best = {}
	var full = max(1, int(c.players[1 - p]["max_nexus"]))
	var keys = rounds[p].keys()
	keys.sort()
	for r in keys:
		var x = rounds[p][r]
		var s = float(x["dmg"]) + 20.0 * min(1.0, float(x["dmg"]) / full) + 3.0 * x["kills"] + 5.0 * x["levels"] + 4.0 * x["ultimates"] + 6.0 * x["breaks"] + 6.0 * x["parts"] + 6.0 * x["plans"] + 6.0 * x["tides"]
		if s > 0.0 and (best.is_empty() or s > float(best["score"])):
			best = x.duplicate(true)
			best["round"] = r
			best["score"] = s
	return best

# The form side p's last level-up reached ("" = none).
func last_form(p: int) -> String:
	var keys = rounds[p].keys()
	keys.sort()
	keys.reverse()
	for r in keys:
		if str(rounds[p][r]["form"]) != "":
			return str(rounds[p][r]["form"])
	return ""

func total(p: int, what: String) -> int:
	var n = 0
	for r in rounds[p]:
		n += int(rounds[p][r].get(what, 0))
	return n
