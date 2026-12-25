extends RefCounted
# What the run's personal goal counts in one battle (src/adventure/personal_goals.gd). Combat owns one per battle whose
# side config names a "goal" (Combat.aim) and only ever writes to it: no rule reads it, so it is not in CLONE_FIELDS and
# the AI's look-ahead copies carry none (null). A resumed battle replays its moves and so counts the same again.
# It always counts everything a champion's goals could ask for, whichever of them was chosen (the sims print all of it).
#   config "goal": {"counter": a counter of combat.gd or "self_kills", "clan": subtype id or "", "champion": card id}
# What a side starts the game with (Game Start: head starts of star powers) never counts: it is not something you did.
const KEYS = ["deed", "clan", "board", "power"]

var side = 0
var counter = ""
var clan = ""
var kind = ""     # the champion's kind (CardDB.champion_kind), so every form of it counts
var deed = 0      # how often the counted thing happened
var clans = 0     # allies of the clan summoned
var board = 0     # the most of the clan on the board at once
var power = 0     # the highest Power the champion had
var _kills = {}   # uid -> kills of the champion already counted (counter "self_kills")

func setup(c, p: int, goal: Dictionary):
	side = p
	counter = str(goal.get("counter", ""))
	clan = str(goal.get("clan", ""))
	kind = c.db.champion_kind(str(goal.get("champion", "")))

func value(key: String) -> int:
	return {"deed": deed, "clan": clans, "board": board, "power": power}.get(key, 0)

# Combat._count
func count(c, p: int, key: String, n: int):
	if p == side and key == counter and n > 0 and c.round_num > 0:
		deed += n

# An ally came onto the board (Combat.summon).
func summoned(c, u):
	if u["owner"] == side and c.round_num > 0 and clan != "" and c.has_subtype(u, clan):
		clans += 1
		_look_board(c)

# After every step of the battle (Combat._settle).
func look(c):
	if c.round_num <= 0:
		return
	_look_board(c)
	for u in c.players[side]["board"]:
		if kind == "" or c.db.champion_kind(u["card"]) != kind:
			continue
		power = max(power, c.power_of(u))
		if counter == "self_kills" and int(u["kills"]) > int(_kills.get(u["uid"], 0)):
			deed += int(u["kills"]) - int(_kills.get(u["uid"], 0))
			_kills[u["uid"]] = int(u["kills"])

func _look_board(c):
	if clan != "":
		board = max(board, c.players[side]["board"].filter(func(u): return c.has_subtype(u, clan)).size())
