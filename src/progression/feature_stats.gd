extends RefCounted
# What the quests and achievements of the newer features count (2026-12-23, content/base/quests/new_features.json from
# tools/feature_goals.py). Goals asks here; nothing of this is saved by itself.
#   of_run(state)          counted once when a run ends (Goals.run_stats): the run's story tally (RunStory.note counts
#                          every moment, also the ones a long story later drops), its battle recaps and its result
#   events                 relics_forged, expeditions_home and a lair's (lair_heroes, lairs_held, heroes_corrupted), sent by
#                          their pages or main (Goals.record_event)
#   value(profile, stat)   read from the profile when shown (STATE)
# A new feature: a row in STORY, a line in of_run or a case in value(), the stat in Vocab.GOAL_STATS (and
# STATE_GOAL_STATS) and tools/validate_content.py, then its goals in tools/feature_goals.py.
const IntroFeatures = preload("res://src/progression/intro_features.gd")
const Stronghold = preload("res://src/progression/stronghold.gd")
const Expeditions = preload("res://src/progression/expeditions.gd")
const GildedBook = preload("res://src/progression/gilded_book.gd")
const TeamBook = preload("res://src/progression/team_book.gd")
const Lairs = preload("res://src/adventure/lairs.gd")

# stat -> the story moment (RunStory.KINDS) it counts
const STORY = {"rivals_beaten": "rival", "hunters_beaten": "hunter", "enemies_recruited": "recruit", "cards_fused": "fusion",
	"last_stands_won": "last_stand", "missions_done": "mission", "golden_foes": "golden", "oaths_kept": "oath_kept", "trials_won": "trial",
	"bounty_clues": "tracks", "bounties_slain": "bounty", "monsters_slain": "monster", "echoes_beaten": "echo", "heists_won": "heist_out", "risks_won": "risk", "challengers_beaten": "challenger",
	"goals_reached": "goal"}
const STATE = ["stronghold_levels", "keepsakes_found", "gilded_cards", "features_met", "team_moves", "bosses_held"]

static func of_run(state: Dictionary) -> Dictionary:
	var out = {}
	var tally = state.get("story_tally", {})
	for stat in STORY:
		out[stat] = int(tally.get(STORY[stat], 0))
	for stat in ["giants_felled", "giant_parts", "night_wins", "ground_wins", "portent_wins", "bond_wins", "guards_broken", "ultimates", "team_ultimates", "plans_stopped", "tides_turned"]:
		out[stat] = int(state.get("feat_tally", {}).get(stat, 0))
	var result = state.get("result", {})
	out["grudges_settled"] = 0 if result.get("grudge_settled", {}).is_empty() else 1
	out["places_freed"] = 1 if result.get("dark", {}).get("freed", false) else 0
	out["hearts_broken"] = 1 if result.get("dark", {}).get("heart", false) else 0
	out["season_wins"] = 1 if state.get("status", "") == "won" and not state.get("season", {}).is_empty() else 0
	out["pair_wins"] = 1 if state.get("status", "") == "won" and state.get("pair", false) else 0
	return out

# Adds one finished battle to the run's own count (main._on_battle_done), so endless runs count past the recap's end.
static func add_battle(state: Dictionary, told: Dictionary) -> void:
	var t = state.get("feat_tally", {})
	var add = {"guards_broken": int(told.get("breaks", 0)), "ultimates": int(told.get("ults", 0)), "plans_stopped": int(told.get("plans", 0)), "tides_turned": int(told.get("tides", 0)),
		"team_ultimates": told.get("teams", []).size()}
	if told.get("won", false) and str(told.get("how", "")) != "fled":
		add["night_wins"] = 1 if told.get("night", false) else 0
		add["ground_wins"] = 1 if told.has("ground") else 0
		add["portent_wins"] = 1 if told.get("portent", false) else 0
		add["bond_wins"] = 1 if told.get("bond", false) else 0
		add["giants_felled"] = 1 if str(told.get("pic", "")).begins_with("giant:") else 0
		add["giant_parts"] = int(told.get("parts", 0))
	for stat in add:
		if add[stat] > 0:
			t[stat] = int(t.get(stat, 0)) + add[stat]
	state["feat_tally"] = t

static func value(profile: Dictionary, stat: String) -> int:
	match stat:
		"stronghold_levels":
			return Stronghold.levels(profile) if profile.has("stronghold") else 0
		"keepsakes_found":
			return Expeditions.keepsake_count(profile) if profile.has("expeditions") else 0
		"gilded_cards":
			return GildedBook.count(profile) if profile.has("gilded") else 0
		"team_moves":
			return TeamBook.found(profile)
		"bosses_held":
			return Lairs.held(profile)
		"features_met":
			return IntroFeatures.ids().filter(func(id): return IntroFeatures.seen(profile, id)).size()
	return 0

# Is the feature a goal asks for open to this player and switched on? ("" = a goal for everyone.)
static func feature_on(profile: Dictionary, wins: int, id: String) -> bool:
	return id == "" or (IntroFeatures.is_open(profile, wins, id) and IntroFeatures.switched_on(profile, id))
