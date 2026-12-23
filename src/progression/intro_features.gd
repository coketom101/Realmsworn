extends RefCounted
# Road features a new player meets one at a time (engagement round 34, the first hours). A profile on the new-player
# unlock ladder (Progression profile "unlock_ladder" == "on") starts each run with state["intro_wins"] = adventures
# won; a feature in FEATURES stays off in that run until the profile has won its "wins". Older profiles, sandbox,
# shared run codes, tests and sims carry no intro_wins and have everything, as before. The results page names a
# feature the win that opens it (Progression.apply_run result "features").

const FEATURES = {
	"day_night": {"wins": 1, "name": "Day and night", "text": "night falls on longer roads: harder battles, other foes and better pay"},
	"trials": {"wins": 2, "name": "Battle trials", "text": "some battle stops offer a harder fight for extra gold"},
	"oaths": {"wins": 3, "name": "Oaths", "text": "after an elite or mid-boss you can swear a vow that grows into a bigger power"},
	"bounties": {"wins": 4, "name": "Monster bounties", "text": "the board under Quests > Bounties shows monsters to track, and new adventures have their tracks"},
}
const ORDER = ["day_night", "trials", "oaths", "bounties"]

static func open_in(state: Dictionary, id: String) -> bool:
	if not state.has("intro_wins") or not FEATURES.has(id):
		return true
	return int(state["intro_wins"]) >= int(FEATURES[id]["wins"])

# The features a profile's win count passing from `before` to `after` opens, in ORDER.
static func opened(before: int, after: int) -> Array:
	return ORDER.filter(func(id): return before < int(FEATURES[id]["wins"]) and after >= int(FEATURES[id]["wins"]))
