extends "res://tests/suite.gd"
# Shareable run codes (2026-12-10, src/adventure/run_code.gd + src/ui/run_code_panel.gd): a short code starts the
# exact same run for someone else: the same map, foes, offers and battle shuffles when the same choices are made.
const RunCode = preload("res://src/adventure/run_code.gd")
const Seasons = preload("res://src/adventure/seasons.gd")
const ADV = "base:adv_ashen_road"
const CHAMP = "base:champ_veyra"
const DAY = 86400

func _fresh(ui):
	ui.seasons_live = false
	if ui.saves.load_run(ui.PROFILE) != null:
		ui.saves.delete_run(ui.PROFILE)
	ui.progression.take_comeback(CHAMP)   # an earlier test's early loss would add a comeback roll to the plain start
	ui.message = ""

# The parts of a run a code must reproduce, after one reward pick and into the first battle.
func _walk(ui) -> Dictionary:
	var run = ui.run
	var out = {"map": JSON.stringify(run.adventure().get("nodes", [])), "seed": run.state["seed"]}
	var first = run.available_nodes()[0]
	run.enter(first)
	out["first_offer"] = JSON.stringify(run.state.get("offer", {}))
	if run.state["status"] == "reward":
		run.choose_reward(0)
	for i in range(4):
		if run.state["status"] == "combat":
			break
		var nodes = run.available_nodes()
		if nodes.is_empty():
			break
		run.enter(nodes[0])
		if run.state["status"] == "reward":
			run.choose_reward(0)
	out["status"] = run.state["status"]
	out["powers"] = run.state["powers"].duplicate()
	if run.state["status"] == "combat":
		out["battle_seed"] = run.state["combat"]["seed"]
		out["enemy"] = JSON.stringify(run.encounter_config().get("enemy", {}))
	return out

func test_codes_read_back():
	var setup = RunCode.setup_of(db, {})
	var curses = ["base:curse_early_embers", "base:curse_stubborn_foes"]
	var code = RunCode.make(db, {"kind": "adventure", "id": ADV, "champion": CHAMP, "seed": 0x7ffffff1, "second": "base:champ_orla",
		"curses": curses, "prestige": 3, "season": 2, "setup": setup, "content": db.content_key})
	check(code.length() <= 52, "a duo + two curses code stays short: %s (%d)" % [code, code.length()])
	var info = RunCode.read(db, code)
	check(info["error"] == "", "reads back: " + str(info.get("error", "")))
	check(info["id"] == ADV and info["champion"] == CHAMP and info["second"] == "base:champ_orla", "ids: " + str([info.get("id"), info.get("champion"), info.get("second")]))
	check(info["curses"] == curses and info["prestige"] == 3 and info["seed"] == 0x7ffffff1, "curses, tier, seed")
	check(info["season"].get("id", "") == str(Seasons.data()["seasons"][1]["id"]), "season by its place in the list")
	check(RunCode.warnings(db, info, setup).is_empty(), "no notes when the setup matches")
	var plain = RunCode.make(db, {"kind": "adventure", "id": ADV, "champion": CHAMP, "seed": 12345, "setup": setup, "content": db.content_key})
	check(RunCode.normalize(plain).length() == 28, "a plain code is 28 letters: " + plain)
	# Typed by hand: lower case, spaces, O for zero and l for one are all fine.
	var sloppy = plain.to_lower().replace("-", " ").replace("0", "o").replace("1", "l")
	check(RunCode.read(db, sloppy)["error"] == "", "sloppy typing still reads: " + sloppy)
	# A wrong letter is caught.
	var t = RunCode.normalize(plain)
	var swapped = t.substr(0, 9) + ("A" if t[9] != "A" else "B") + t.substr(10)
	check(RunCode.read(db, swapped)["error"] != "", "a typing mistake is caught")
	check(RunCode.read(db, t.substr(0, 20))["error"].contains("too short"), "a cut-off code says so")
	check(RunCode.read(db, "")["error"] != "" and RunCode.read(db, "!!!!-!!!!")["error"] != "", "junk is refused")
	# A champion this game doesn't have (a pack that is off) is named as missing content.
	var other = RunCode.make(db, {"kind": "adventure", "id": ADV, "champion": "nopack:champ_x", "seed": 5, "setup": setup, "content": ""})
	check(RunCode.read(db, other)["error"].contains("content"), "missing content is named")
	# Different settings and content add notes, but the code still works.
	var balanced = RunCode.setup_of(db, {"power_offers": "focused"})
	var noted = RunCode.read(db, RunCode.make(db, {"kind": "adventure", "id": ADV, "champion": CHAMP, "seed": 5, "setup": balanced, "content": "another"}))
	check(RunCode.warnings(db, noted, setup).size() == 2, "settings and content notes: " + str(RunCode.warnings(db, noted, setup)))
	check(RunCode.lines(db, noted, setup).any(func(l): return l.contains("more focused")), "the preview names their offer style")
	completed = true

func test_a_code_starts_the_same_run():
	var ui = runner.make_adventure_ui()
	_fresh(ui)
	ui.start_adventure(ADV, CHAMP, 424242)
	var code = str(ui.run.state.get("share_code", ""))
	check(code != "", "a new run carries its code")
	var first = _walk(ui)
	check(first["status"] == "combat", "the walk reaches a battle: " + first["status"])
	_fresh(ui)
	ui.start_adventure(ADV, CHAMP, 99)   # someone else's run in between changes nothing
	_fresh(ui)
	check(ui.start_from_code(code), "the code starts a run: " + ui.message)
	check(ui.run.state["from_code"] == code and ui.run.state["share_code"] == code, "the run notes its code and shares the same one")
	var second = _walk(ui)
	for k in ["seed", "map", "first_offer", "powers", "status", "battle_seed", "enemy"]:
		check(str(first.get(k)) == str(second.get(k)), "same " + k)
	_fresh(ui)
	completed = true

func test_mode_runs_share_too():
	var ui = runner.make_adventure_ui()
	_fresh(ui)
	ui.start_mode("base:mode_random", CHAMP, 777)
	var code = str(ui.run.state.get("share_code", ""))
	check(code != "", "a random-map run has a code")
	var map = JSON.stringify(ui.run.adventure().get("nodes", []))
	_fresh(ui)
	check(ui.start_from_code(code), "it starts: " + ui.message)
	check(ui.run.state.get("mode_id", "") == "base:mode_random" and JSON.stringify(ui.run.adventure().get("nodes", [])) == map, "the same generated map")
	check(not RunCode.mode_ok(db, "base:mode_daily") and not RunCode.mode_ok(db, "base:mode_weekly"), "date maps are the same for everyone already: no codes")
	check(RunCode.mode_ok(db, "base:mode_draft") and RunCode.mode_ok(db, "base:mode_endless"), "seed-only modes have codes")
	_fresh(ui)
	completed = true

func test_the_sharers_season_comes_along():
	var ui = runner.make_adventure_ui()
	_fresh(ui)
	var anchor = int(Seasons.data()["anchor"])
	ui.clock_override = anchor + 3 * DAY
	ui.seasons_live = true
	ui.profile["settings"]["rule_seasons"] = true
	ui.start_adventure(ADV, CHAMP, 31)
	var season = str(ui.run.state.get("season", {}).get("id", ""))
	var code = str(ui.run.state["share_code"])
	check(season != "", "the run has a season")
	_fresh(ui)
	ui.seasons_live = true
	ui.clock_override = anchor + 20 * DAY   # a later season on this device
	check(ui.start_from_code(code), "starts")
	check(str(ui.run.state.get("season", {}).get("id", "")) == season, "the code's season, not today's")
	_fresh(ui)
	ui.clock_override = -1
	completed = true

func test_codes_that_cannot_start_say_why():
	var ui = runner.make_adventure_ui()
	_fresh(ui)
	ui.start_adventure(ADV, CHAMP, 5)
	var code = str(ui.run.state["share_code"])
	check(ui.check_run_code(code)["why"].contains("current adventure"), "a run in progress comes first")
	check(not ui.start_from_code(code) and ui.message != "", "and START refuses with the reason")
	_fresh(ui)
	var tier = RunCode.make(db, {"kind": "adventure", "id": ADV, "champion": CHAMP, "seed": 5, "prestige": 4,
		"setup": ui.run_code_setup(), "content": db.content_key})
	if ui.progression.prestige_tier(CHAMP) < 4:
		check(ui.check_run_code(tier)["why"] != "", "a prestige tier this champion hasn't reached")
	check(ui.check_run_code("ABCD")["why"] != "", "a bad code")
	completed = true

func test_panel_and_copy_buttons():
	var ui = runner.make_adventure_ui()
	_fresh(ui)
	ui.start_adventure(ADV, CHAMP, 8080)
	var code = str(ui.run.state["share_code"])
	ui.show_run()
	var copy = ui.screen_root.find_child("RunCodeCopy", true, false)
	check(copy != null, "the run panel shows the code with COPY")
	if copy != null:
		ui.copied_code = ""
		copy.pressed.emit()
		check(ui.copied_code == code and copy.text == "COPIED", "COPY copies it")
	_fresh(ui)
	ui.menus.world_map().open(CHAMP)
	check(ui.screen_root.find_child("RunCodeOpen", true, false) != null, "the Adventures map has RUN CODE")
	ui.open_run_code()
	var p = ui.run_code_panel
	check(p.is_open() and p.start_button.disabled, "an empty box can't start")
	p.paste(code.to_lower())
	check(not p.start_button.disabled and p.preview.text.contains("Adventure:"), "a pasted code shows its preview: " + p.preview.text)
	check(p.start() and ui.run != null and ui.run.state.get("from_code", "") == code, "START begins the run")
	check(not p.is_open(), "the box closes")
	_fresh(ui)
	ui.open_run_code("ZZZZ")
	check(ui.run_code_panel.start_button.disabled and ui.run_code_panel.preview.text != "", "a bad code says why")
	ui.run_code_panel.close()
	completed = true

# Version 2 (2026-12-22) added a byte of run switches; codes from older games still read, with every switch off.
func test_older_codes_still_read():
	var setup = RunCode.setup_of(db, {})
	var fields = {"kind": "adventure", "id": ADV, "champion": CHAMP, "seed": 4711, "second": "base:champ_orla", "setup": setup,
		"content": db.content_key, "stories": true, "portents": true}
	var info = RunCode.read(db, RunCode.make(db, fields))
	check(info["error"] == "" and info["portents"], "a new code carries its Portents")
	check(RunCode.lines(db, info, setup).has("Portents: on"), "and the preview says so")
	check(not info["living_ground"], "and no living battlefields when the run had none")
	fields["living_ground"] = true
	var both = RunCode.read(db, RunCode.make(db, fields))
	check(both["living_ground"] and both["portents"], "living battlefields travel beside the Portents")
	check(not both["wild_monsters"], "and no wild monsters")
	var beasts = fields.duplicate()
	beasts["wild_monsters"] = true
	var wild = RunCode.read(db, RunCode.make(db, beasts))
	check(wild["wild_monsters"] and wild["living_ground"], "the last switch of the byte works too")
	check(RunCode.lines(db, wild, setup).has("Wild monsters: on"), "and the preview names it")
	fields["portents"] = false
	check(not RunCode.read(db, RunCode.make(db, fields))["portents"], "or that they are off")
	# The same run as a version 1 code: no switch byte.
	var b = RunCode.decode32(RunCode.normalize(RunCode.make(db, fields)))
	var old = b.slice(0, 15)
	old[0] = (1 << 5) | (old[0] & 31)
	old.append_array(b.slice(16, 19))   # the partner
	old.append(old.hex_encode().md5_buffer()[0])
	var back = RunCode.read(db, RunCode.pretty(RunCode.encode32(old)))
	check(back["error"] == "" and back["seed"] == 4711 and back["second"] == "base:champ_orla" and back["stories"], "a version 1 code reads: " + str(back.get("error", "")))
	check(not back["portents"], "without Portents, which it never had")
	completed = true
