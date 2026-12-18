extends "res://tests/suite.gd"
# Balanced first roads (18 Dec 2026, gameplay round 4): the Balanced enemies step's numbers for 1-2 star adventures
# (enemy Nexus x1.25, stats and effects x1.3) grow in with the champion's level (step "tier_ramp" {"stars_1_2": 15},
# PowerDials.ramped): nothing at level 1, in full from level 15. A fresh champion won 35% of the Ashen Road on
# Balanced with them in full, 69% without. Other tiers, Power Fantasy and an unknown level (-1) are unchanged.
const PowerDials = preload("res://src/engine/power_dials.gd")

func _enemy(preset, tier, level) -> Dictionary:
	return PowerDials.resolve(db, PowerDials.choice(db, {"power_preset": preset}), tier, level).get("enemy", {})

func _near(a, b) -> bool:
	return abs(float(a) - float(b)) < 0.001

func test_first_road_enemies_grow_in_with_level():
	var tier = PowerDials.tier_for(db, db.adventures["base:adv_ashen_road"])
	check(tier == "stars_1_2", "the Ashen Road is a 1-2 star adventure (%s)" % tier)
	var full = _enemy(PowerDials.BALANCED_PRESET, tier, -1)
	check(_near(full.get("nexus", 1.0), 1.25) and _near(full.get("unit_stats", 1.0), 1.3), "unknown level: the tier in full (%s)" % str(full))
	var fresh = _enemy(PowerDials.BALANCED_PRESET, tier, 1)
	check(_near(fresh.get("nexus", 1.0), 1.0) and _near(fresh.get("unit_stats", 1.0), 1.0) and _near(fresh.get("effects", 1.0), 1.0),
		"level 1: plain Balanced enemies (%s)" % str(fresh))
	var mid = _enemy(PowerDials.BALANCED_PRESET, tier, 8)
	check(_near(mid.get("nexus", 1.0), 1.125) and _near(mid.get("unit_stats", 1.0), 1.15), "level 8: half way (%s)" % str(mid))
	for lv in [15, 30]:
		var e = _enemy(PowerDials.BALANCED_PRESET, tier, lv)
		check(_near(e.get("nexus", 1.0), 1.25) and _near(e.get("champion_stats", 1.0), 1.3), "level %d: the tier in full" % lv)
	completed = true

func test_other_tiers_and_power_fantasy_ignore_the_level():
	for tier in ["stars_3_4", "stars_5_6", "nightmare_9_10"]:
		check(_enemy(PowerDials.BALANCED_PRESET, tier, 1) == _enemy(PowerDials.BALANCED_PRESET, tier, -1), tier + " does not ramp")
	var tier = "stars_1_2"
	check(_enemy(PowerDials.DEFAULT_PRESET, tier, 1) == _enemy(PowerDials.DEFAULT_PRESET, tier, -1), "Power Fantasy does not ramp")
	# The player's own DIFFICULTY TIERS panel numbers are never eased.
	var st = PowerDials.set_tier_number({"power_preset": PowerDials.BALANCED_PRESET}, tier, "enemy_nexus", 1.4)
	var mine = PowerDials.resolve(db, PowerDials.choice(db, st), tier, 1).get("enemy", {})
	check(_near(mine.get("nexus", 1.0), 1.4), "panel numbers stay whole at level 1 (%s)" % str(mine))
	completed = true
