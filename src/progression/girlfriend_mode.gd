extends RefCounted
# Girlfriend mode (Thomas, 2026-12-07): a playful, cosy way to play, switched on with one box in Settings >
# Gameplay. Off by default, and nothing here touches a game played with it off. Pure data and functions (tested);
# the pieces live where their systems are:
#   rules    AdventureRun.run_rule (comfy shop, gold and healer numbers), AdventureRun.encounter_config and
#            Combat.damage_nexus (the Heart Shield), Progression.apply_run (double XP), Goals.run_stats
#   look     UITheme.sweetheart (pink "playable" glow), main.board_look / nexus look (the Sweetheart table),
#            src/ui/cheerleader.gd (Posy, her cheers, hints and the hearts on kills)
#   rewards  AdventureScreens "Pick for me" (auto_pick below), silly achievements in content/base/quests/girlfriend_mode.json
# The mode is the setting "girlfriend_mode"; a run carries it as state["girlfriend"] (main keeps it in step with the
# setting), and each battle freezes it as state.combat["girlfriend"] when it starts, so a battle replays the same.

const NAME = "Posy"   # the cheerleader: an original character drawn in code (src/ui/cheerleader.gd)

# Adventure run rules added on top of curses and powers (AdventureRun.run_rule): shops half price, battle gold
# doubled, healers heal half again as much.
const RUN_BONUS = {"price_percent": -50, "gold_percent": 100, "heal_percent": 50}
const XP_MULT = 2          # champion XP from a run played in Girlfriend mode
const HEART_SHIELDS = 1    # times per battle your Nexus stays at 1 instead of falling (Combat "heart_shield")

# Battles get the adventure's calmer map music instead of battle music; bosses keep theirs.
const SOFT_SLOTS = {"battle": "map", "elite": "map"}

# The soft pink of the mode: board, glow and hearts.
const PINK = Color("#ff8fc8")
const PINK_DEEP = Color("#e0508f")
const BLUSH = Color("#ffc4dd")

# What Posy says. Each list is picked from in turn (line()), so the same event does not repeat back to back.
const LINES = {
	"start": ["You've got this, love!", "I packed snacks. Let's win this one!", "Go get 'em, champ!", "I'll be right here cheering!"],
	"kill": ["Bye-bye! ♥", "That's my hero!", "Ooh, smooth!", "Nobody messes with you!", "Another one gone!"],
	"strike": ["Right in the Nexus!", "Ooh, that has to sting!", "Look at you go!", "Hit 'em again!"],
	"level_up": ["They grow up so fast!", "Level up! I'm so proud!", "Ooh, new look! Very cute."],
	"hurt": ["Ow! Want me to kiss it better?", "Hey! Be nice to my favourite!", "Shake it off, you're fine!"],
	"shield": ["Not today! I've got you. ♥", "Heart Shield! Nobody hurts my champion.", "Phew! Saved you that time."],
	"win": ["I knew you could do it! ♥", "Winner winner! Dinner's on me.", "You were amazing!"],
	"lose": ["Hey, we'll get them next time. Hugs?", "That one was rigged. You did great.", "Rematch? I believe in you."],
	"idle": ["Psst... need a hand?", "Tap me if you're stuck!", "Take your time, I'm not going anywhere."],
	"pick": ["Ooh, I'd take this one!", "This one! Trust me.", "I picked the shiny one."],
}

static func line(kind, n) -> String:
	var list = LINES.get(kind, [])
	if list.is_empty():
		return ""
	return str(list[posmod(int(n), list.size())])

# A battle slot's music in Girlfriend mode (MusicLibrary slots: battle, elite, boss, map...).
static func soft_slot(slot) -> String:
	return str(SOFT_SLOTS.get(str(slot), str(slot)))

# Posy's hint for an action the AI would make for you, in plain words.
static func describe_hint(db, game, action, me) -> String:
	if typeof(action) != TYPE_DICTIONARY:
		return ""
	match str(action.get("type", "")):
		"play":
			var hand = game.players[me]["hand"]
			var i = int(action.get("index", -1))
			if i < 0 or i >= hand.size():
				return ""
			var c = db.cards.get(hand[i], db.cards.get(db.base_of(hand[i]), {}))
			var nm = str(c.get("name", "that card"))
			return ("Psst... cast %s!" if c.get("type", "") == "spell" else "Psst... play %s!") % nm
		"attack":
			var n = action.get("attackers", []).size()
			return "Charge! Send everyone in!" if n >= 3 else ("Attack with %s!" % _unit_names(db, game, action.get("attackers", [])))
		"block":
			var blocks = action.get("blocks", {})
			return "Hold the line! Block with %s." % _unit_names(db, game, blocks.values()) if not blocks.is_empty() else "Let that one through, it's fine."
		"pass":
			return "I'd pass here, sweetie."
		"choose":
			return "Ooh, I'd pick choice %d." % (int(action.get("index", 0)) + 1)
	return ""

static func _unit_names(db, game, uids) -> String:
	var names = []
	for p in range(2):
		for u in game.players[p]["board"]:
			if uids.has(u["uid"]):
				names.append(str(db.cards.get(u["card"], {}).get("name", "them")))
	if names.is_empty():
		return "your units"
	if names.size() == 1:
		return names[0]
	return "%s and %s" % [", ".join(names.slice(0, names.size() - 1)), names[-1]]

# The reward Posy picks for you: the rarest choice, ties broken by the run's seed (never the same pattern twice).
static func auto_pick(rarities: Array, seed_value) -> int:
	if rarities.is_empty():
		return -1
	var rank = {"common": 0, "rare": 1, "epic": 2, "legendary": 3}
	var best = -1
	var picks = []
	for i in range(rarities.size()):
		var r = int(rank.get(str(rarities[i]), 0))
		if r > best:
			best = r
			picks = [i]
		elif r == best:
			picks.append(i)
	return picks[posmod(hash(str(seed_value)), picks.size())]

# Quest stats from one finished battle in Girlfriend mode (counted with Goals.record_event).
static func battle_stats(game, me, hints_taken = 0) -> Dictionary:
	var pl = game.players[me]
	var out = {"gf_hearts": int(pl.get("counters", {}).get("enemies_died", 0))}
	if int(pl.get("heart_shield_used", 0)) > 0:
		out["gf_saves"] = int(pl["heart_shield_used"])
	if hints_taken > 0:
		out["gf_hints_taken"] = hints_taken
	return out
