extends "res://tests/suite.gd"
# What a champion can do next (engagement round 16, 2026-12-12): Progression.next_goals(champ) for the home and
# champion pages - a star to light now, a prestige tier, the next level reward, the next unlock.
const Progression = preload("res://src/progression/progression.gd")
const SaveSystem = preload("res://src/save/save_system.gd")
const CHAMP = "base:champ_veyra"

func _prog() -> Progression:
	return Progression.new(db, SaveSystem.new("user://test_profiles_next_goals").new_profile("ng"))

func test_a_new_champion_names_its_next_level_and_unlock():
	var p = _prog()
	var goals = p.next_goals(CHAMP)
	var kinds = goals.map(func(g): return g["kind"])
	check(kinds.has("level") and kinds.has("unlock"), "a new profile: next level and next unlock (%s)" % str(kinds))
	var lvl = goals.filter(func(g): return g["kind"] == "level")[0]
	check(int(lvl["level"]) == p.level(CHAMP) + 1 and lvl["text"].begins_with("Level %d: " % (p.level(CHAMP) + 1)), lvl["text"])
	check(goals.size() <= 3 and p.next_goals(CHAMP, 1).size() == 1, "limit")
	completed = true

func test_a_star_you_can_afford_comes_first():
	var p = _prog()
	var const_id = p.active_constellation(CHAMP)
	for name in ["fragments", "wild_fragments", "star_crystals", "nova_crystals", "gemstones", "stardust"]:
		p.add_currency(p.currency_key(CHAMP, name), 99999)
	var goals = p.next_goals(CHAMP)
	check(goals[0]["kind"] == "star" and p.why_cannot_unlock(const_id, goals[0]["node"]) == "", "first: a star you can light (%s)" % str(goals[0]))
	check(p.unlock_node(const_id, goals[0]["node"]), "and it can be lit")
	var sb = _prog()
	sb.profile["sandbox"] = true
	check(sb.next_goals(CHAMP).is_empty(), "nothing to chase in the sandbox")
	completed = true
