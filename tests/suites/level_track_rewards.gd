extends "res://tests/suite.gd"
# Every champion level gives something, and Mastery ranks past the last level (2026-12-12, engagement round 10;
# tools/progression_pace.py found 22 of 49 levels with no reward and 5-13 runs in a row with nothing new from level
# 41 on). Levels with no run bonus pay currencies once (reward "currencies"); old saves are paid once for levels they
# already passed (Progression.pay_missed_level_currencies); XP past level 50 fills Mastery ranks (Progression.MASTERY).
const Progression = preload("res://src/progression/progression.gd")
const SaveSystem = preload("res://src/save/save_system.gd")
const CHAMP = "base:champ_veyra"

func _prog() -> Progression:
	return Progression.new(db, SaveSystem.new("user://test_profiles_level_track").new_profile("lt"))

func test_every_level_of_the_default_track_gives_something():
	var t = db.progression["base:default_levels"]
	var have = {}
	for e in t["rewards"]:
		have[int(e["level"])] = true
		check(str(e.get("text", "")) != "", "level %d reward has words for the experience page" % int(e["level"]))
	var missing = []
	for lvl in range(2, int(t["max_level"]) + 1):
		if not have.has(lvl):
			missing.append(lvl)
	check(missing.is_empty(), "levels with no reward: %s" % str(missing))
	completed = true

func test_reaching_a_currency_level_pays_once():
	var p = _prog()
	var gems = p.currency("gemstones")
	var dust = p.currency("stardust")
	p.add_xp(CHAMP, p.total_xp_for_level(CHAMP, 11))
	check(p.level(CHAMP) == 11, "level 11 reached (%d)" % p.level(CHAMP))
	check(p.currency("gemstones") == gems + 20 and p.currency("stardust") == dust + 20, "level 11 pays 20 gemstones and 20 stardust")
	p.add_xp(CHAMP, 10)
	check(p.currency("gemstones") == gems + 20, "more XP inside the level pays nothing more")
	# start bonuses ignore the currencies (they are not a run bonus)
	var b = p.start_bonuses(CHAMP)
	check(not b.has("currencies"), "currencies stay out of the adventure start bonuses")
	completed = true

func test_old_saves_are_paid_once_for_levels_already_passed():
	var p = _prog()
	p.record(CHAMP)["xp"] = p.total_xp_for_level(CHAMP, 30)   # an old save: level 30 reached before the change
	var gems = p.currency("gemstones")
	var paid = p.pay_missed_level_currencies()
	# levels 11, 17, 19, 22 (20 each) + 13, 23 (20 + a treat) + 26, 27, 28 (30 each); 29 pays a nova crystal
	check(int(paid.get("gemstones", 0)) == 6 * 20 + 3 * 30, "gemstones paid for levels 11-28 (%s)" % str(paid))
	check(int(paid.get("nova_crystals", 0)) == 1 and int(paid.get("pet_treats", 0)) == 2, "level 29 nova, two treats")
	check(p.currency("gemstones") == gems + int(paid["gemstones"]), "the profile holds them")
	check(p.pay_missed_level_currencies().is_empty(), "a second call pays nothing")
	p.add_xp(CHAMP, p.total_xp_for_level(CHAMP, 31) - p.record(CHAMP)["xp"])
	check(p.pay_missed_level_currencies().is_empty(), "levels reached by play were paid by add_xp, not again here")
	completed = true

func test_mastery_ranks_past_the_last_level():
	var p = _prog()
	var top = p.total_xp_for_level(CHAMP, 50)
	p.add_xp(CHAMP, top)
	check(p.level(CHAMP) == 50 and p.mastery(CHAMP) == 0, "level 50, no Mastery yet")
	var per = int(p.mastery_rules()["xp"])
	var gems = p.currency("gemstones")
	p.add_xp(CHAMP, per - 1)
	check(p.mastery(CHAMP) == 0 and p.mastery_progress(CHAMP) == [per - 1, per], "almost a rank (%s)" % str(p.mastery_progress(CHAMP)))
	p.add_xp(CHAMP, 1)
	check(p.mastery(CHAMP) == 1, "Mastery 1")
	check(p.currency("gemstones") == gems + int(Progression.MASTERY["rewards"]["gemstones"]), "a rank pays its rewards")
	var nova = p.currency("nova_crystals")
	p.add_xp(CHAMP, per * 4)
	check(p.mastery(CHAMP) == 5 and p.currency("nova_crystals") == nova + 1, "the fifth rank adds a nova crystal")
	check(p.mastery_text(5).find("nova") >= 0 and p.mastery_text(4).find("nova") < 0, "words name the nova on rank 5 only")
	completed = true

func test_a_won_run_reports_mastery_ranks():
	var p = _prog()
	p.add_xp(CHAMP, p.total_xp_for_level(CHAMP, 50))
	var st = {"status": "won", "adventure": "base:adv_frostmere", "champion_id": CHAMP, "xp": int(p.mastery_rules()["xp"]) * 2,
		"stats": {"wins": 3}, "relics_found": []}
	var result = p.apply_run(st)
	check(Array(result.get("mastery", [])) == [1, 2], "the run reached Mastery 1 and 2 (%s)" % str(result.get("mastery")))
	completed = true
