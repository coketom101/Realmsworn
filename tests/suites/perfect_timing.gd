extends "res://tests/suite.gd"
# Perfect timing (src/engine/timing.gd, src/ui/timing_ui.gd): what a tap is worth, that it travels with the pass that
# starts the fight, how a battle keeps it, how a tap is judged, and that the rings' blows are not shown twice.
# The rings themselves, with real presses: tools/timing_check.gd.
const Timing = preload("res://src/engine/timing.gd")
const TimingUI = preload("res://src/ui/timing_ui.gd")
const Heroics = preload("res://src/engine/heroics.gd")
const BattleFx = preload("res://src/ui/battle_fx.gd")
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const NUMBERS = {"good": [10, 1], "perfect": [25, 2]}

# A fight one pass away from starting: `who` attacks with three units of Power 4, 8 and 2; the first is blocked.
func fight(who = 0, with_timing = true):
	var gm = Combat.new(db, 7)
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	var cfg = {"rules": Combat.RULES, "player": {"cards": filler}, "enemy": {"cards": filler}}
	if with_timing:
		cfg["player"]["timing"] = NUMBERS
	gm.setup(cfg)
	for p in range(2):
		gm.apply({"type": "mulligan", "player": p, "indices": []})
		gm.players[p]["hand"] = []
		gm.players[p]["attack_token"] = p == who
	var line = []
	for power in [4, 8, 2]:
		var u = gm.summon(who, "base:recruit")
		u["power"] = power
		line.append(u["uid"])
	var wall = gm.summon(1 - who, "base:recruit")
	wall["health"] = 9
	gm.events.clear()
	gm.priority = who
	check(gm.apply({"type": "attack", "player": who, "attackers": line.map(func(uid): return {"attacker": uid})}), "attack")
	while gm.phase != "block":
		gm.apply({"type": "pass", "player": gm.priority})
	check(gm.apply({"type": "block", "player": 1 - who, "blocks": {line[0]: wall["uid"]}}), "block")
	return gm

func test_what_a_tap_is_worth():
	check(Timing.worth(NUMBERS, Timing.PERFECT, 20, false) == 5 and Timing.worth(NUMBERS, Timing.GOOD, 20, false) == 2, "a share of a big blow")
	check(Timing.worth(NUMBERS, Timing.PERFECT, 3, false) == 2 and Timing.worth(NUMBERS, Timing.GOOD, 3, false) == 1, "at least 2 and 1 on a small one")
	check(Timing.worth(NUMBERS, Timing.PERFECT, 1, false) == 1, "never more than the blow itself")
	check(Timing.worth(NUMBERS, Timing.PERFECT, 2, true) == 1 and Timing.worth(NUMBERS, Timing.PERFECT, 1, true) == 0, "a guarded blow still lands for 1")
	check(Timing.worth(NUMBERS, Timing.NONE, 20, false) == 0 and Timing.worth(NUMBERS, Timing.PERFECT, 0, false) == 0, "no tap or no Power: nothing")
	var real = Heroics.data()["timing"]
	check(real["perfect"][0] > real["good"][0] and real["perfect"][1] >= real["good"][1], "perfect beats good in the real numbers")
	completed = true

func test_your_blows_hit_harder():
	var gm = fight(0)
	var foe = gm.players[1]["nexus"]
	var pass_move = {"type": "pass", "player": gm.priority}
	check(gm.starts_fight(pass_move), "this pass starts the fight")
	check(not gm.starts_fight({"type": "pass", "player": 1 - gm.priority}), "the other side's would not")
	var blows = Timing.blows(gm)
	check(blows.size() == 3 and blows.all(func(b): return b["ring"] and not b["guard"]), "three rings: %s" % [blows])
	check(blows[0]["to"] != -1 and blows[1]["to"] == -1, "one at the blocker, one at the Nexus")
	pass_move["timing"] = [2, 2, 0]
	check(gm.apply(pass_move), "the fight")
	check(gm.players[1]["nexus"] == foe - 8 - 2 - 2, "8 with perfect timing hits for 10, 2 without for 2: %d" % (foe - gm.players[1]["nexus"]))
	var hits = gm.fx.filter(func(e): return e["t"] == "strike" and e["amount"] == 6)
	check(hits.size() == 1, "4 hits the blocker for 6")
	check(gm.players[0]["counters"].get("perfect_timings", 0) == 2, "both are counted")
	check(gm.players[0]["board"].all(func(u): return gm.strike_power(u) in [4, 8, 2]), "only that blow was stronger")
	completed = true

func test_guarding_softens_the_enemys():
	var gm = fight(1)
	var mine = gm.players[0]["nexus"]
	var blows = Timing.blows(gm)
	check(blows.all(func(b): return b["guard"]), "the enemy's blows are guarded: %s" % [blows])
	check(gm.apply({"type": "pass", "player": gm.priority, "timing": [0, 2, 1]}), "the fight")
	check(gm.players[0]["nexus"] == mine - 6 - 1, "8 becomes 6 and 2 becomes 1: %d" % (mine - gm.players[0]["nexus"]))
	completed = true

func test_a_battle_replays_with_its_taps():
	var gm = fight(0)
	gm.apply({"type": "pass", "player": gm.priority, "timing": [1, 2, 2]})
	var saved = JSON.parse_string(JSON.stringify(gm.history))
	check(typeof(saved[-1]["timing"]) == TYPE_ARRAY, "the taps are in the saved moves")
	var a = fight(0)
	a.apply(saved[-1])   # numbers come back from a save as floats
	check(a.players[1]["nexus"] == gm.players[1]["nexus"], "the same fight from a save")
	# without taps, and without timing at all, the fight is what it always was
	var plain = fight(0, false)
	plain.apply({"type": "pass", "player": plain.priority, "timing": [2, 2, 2]})
	var none = fight(0)
	none.apply({"type": "pass", "player": none.priority})
	check(plain.players[1]["nexus"] == none.players[1]["nexus"] and none.players[1]["nexus"] == gm.players[1]["max_nexus"] - 10, "no timing, no change")
	check(none.fx.filter(func(e): return e["t"] in ["blow", "blow_end", "timing"]).is_empty(), "nor any trace of it")
	completed = true

func test_blows_without_a_ring():
	var gm = fight(1)
	var ids = gm.attacks.map(func(x): return x["attacker"])
	gm.find_unit(ids[2])["power"] = 1
	gm.find_unit(ids[1])["volley"] = true
	var blows = Timing.blows(gm)
	check(blows.size() == 3 and blows[0]["ring"] and not blows[1]["ring"] and not blows[2]["ring"], "a Volley's blade and a guarded 1 have none: %s" % [blows])
	gm.find_unit(ids[2])["power"] = 0
	check(Timing.blows(gm).size() == 2, "no Power, no blow")
	check(Timing.blows(fight(0, false)).is_empty(), "nobody has timing: no rings")
	completed = true

func test_how_a_tap_is_judged():
	check(TimingUI.judge(0.0, false) == Timing.PERFECT and TimingUI.judge(0.07, false) == Timing.PERFECT, "on the blow")
	check(TimingUI.judge(-0.12, false) == Timing.GOOD and TimingUI.judge(0.15, false) == Timing.GOOD, "near it")
	check(TimingUI.judge(-0.25, false) == Timing.NONE, "too early spends it, so drumming does not pay")
	check(TimingUI.judge(-0.5, false) == -1 and TimingUI.judge(0.4, false) == -1, "far off is not meant for it")
	check(TimingUI.judge(-0.2, true) == Timing.GOOD and TimingUI.judge(-0.11, true) == Timing.PERFECT and TimingUI.judge(-0.3, true) == -1, "easier: wider, and no early misses")
	for easy in [false, true]:
		for speed in [1.0, 2.0, 3.0]:
			var beats = TimingUI.schedule([{"i": 0, "ring": true}, {"i": 1, "ring": true}], speed, {})
			check(beats[1]["at"] - beats[0]["at"] > TimingUI.late_by(easy), "one blow is over before the next: %s at %sx" % [easy, speed])
			check(TimingUI.judge(beats[0]["at"] - beats[1]["at"], easy) == -1, "and its tap does not count for the next")
	completed = true

func test_a_late_phone_and_the_first_fights():
	check(TimingUI.lag_of([], false) == 0.0 and TimingUI.lag_of([], true) == TimingUI.LAG_TOUCH, "a phone is taken to be a little late until it is known")
	check(TimingUI.lag_of([0.09, 0.08, 0.1, 0.07, 0.08, -0.2], true) == 0.08, "then your own taps say how late")
	check(TimingUI.lag_of([-0.1, -0.1, -0.1, -0.1, -0.1, -0.1], true) == 0.0 and TimingUI.lag_of([0.3, 0.3, 0.3, 0.3, 0.3, 0.3], false) == TimingUI.LAG_MAX, "within bounds")
	check(TimingUI.lag_of("damaged", false) == 0.0 and TimingUI.lag_of([null, "x", {}], true) == TimingUI.LAG_TOUCH, "a damaged save is a new device")
	for easy in [false, true]:   # the latest device, the fastest battle: still one blow at a time
		check(TimingUI.late_by(easy) + TimingUI.LAG_MAX < TimingUI.GAP[3], "a late tap never reaches the next blow")
	var blows = [{"i": 0, "ring": true}, {"i": 1, "ring": true}]
	var usual = TimingUI.schedule(blows, 1.0)
	var first = TimingUI.schedule(blows, 1.0, {}, TimingUI.LEARN)
	check(first[0]["at"] > usual[0]["at"] and first[1]["at"] - first[0]["at"] > usual[1]["at"] - usual[0]["at"], "slower while you learn it")
	completed = true

func test_the_blows_shown_match_the_fight_and_come_once():
	var gm = fight(0)
	var before = BattleFx.snapshot(gm)
	gm.fx.clear()
	gm.apply({"type": "pass", "player": gm.priority, "timing": [2, 1, 0]})
	var after = BattleFx.snapshot(gm)
	var pairs = TimingUI.by_pair(gm.fx)
	check(pairs.size() == 3 and pairs[0]["strikes"].size() == 2, "each pair's strikes: %s" % [pairs])
	check(TimingUI.blow_count(pairs[0]["strikes"]) == 1, "a blocker's answer lands with the blow")
	var now = before
	for i in range(3):
		now = TimingUI.after_strikes(now, pairs[i])
	check(now["nexus"] == after["nexus"], "after the last blow the board shows the fight's own numbers: %s %s" % [now["nexus"], after["nexus"]])
	for uid in after["units"]:
		check(now["units"][uid]["health"] == after["units"][uid]["health"], "Health too")
	# a replay shows them all, with the words; the live fight leaves out what the rings showed
	var replay = BattleFx.plan(before, after, gm.fx, "full")
	check(replay.any(func(s): return s["anim"] == "nexus_hit") and replay.any(func(s): return s["anim"] == "tag" and s["text"] == "PERFECT"), "a replay says PERFECT")
	TimingUI.mark_shown(gm.fx, {0: true, 1: true, 2: true})
	var rest = BattleFx.plan(now, after, gm.fx, "full")
	check(not rest.any(func(s): return s["anim"] in ["lunge", "clash", "hit", "nexus_hit", "tag"]), "nothing twice: %s" % [rest.map(func(s): return s["anim"])])
	completed = true

func test_the_off_switch_and_what_a_battle_keeps():
	var ui = make_ui(5)
	check(not ui.timing_on(), "tests and tools play without it")
	for key in ["perfect_timing", "effects", "enemy_pace"]:
		ui.profile["settings"].erase(key)   # the test profile keeps what an earlier suite set
	ui.timing_live = true
	check(ui.timing_on(), "on in the real game")
	for off in [["perfect_timing", "off"], ["effects", "off"], ["enemy_pace", "instant"]]:
		ui.profile["settings"][off[0]] = off[1]
		check(not ui.timing_on(), "off with %s %s" % off)
		ui.profile["settings"].erase(off[0])
	check(not ui.can_time_fight(), "a battle that started without it stays without it")
	var run = AdventureRun.new(ui.db)
	run.start(runner.ADV, "base:champ_veyra", 5)
	for n in run.adventure()["nodes"]:
		if n["type"] == "encounter":
			run.state["node"] = n["id"]
			break
	run.state["status"] = "combat"
	for want in [true, false]:
		run.state["combat"] = {"seed": 3, "history": []}
		ui.run = run
		ui.timing_live = want
		ui.start_run_battle()
		check(run.state["combat"]["timing"] == want and ui.game.players[0].has("timing") == want, "frozen %s" % want)
		check(not ui.game.players[1].has("timing"), "the enemy never has it")
	run.state["combat"] = {"seed": 3, "history": [], "timing": true}
	check(run.encounter_config()["player"]["timing"] == Heroics.data()["timing"], "the numbers of heroics.json")
	# the enemies' answer only where it is on, and never against a champion with no powers yet
	var kept = AdventureRun.TIMING_ANSWER
	var row = {"normal": {"nexus": 50, "power": 20}, "nightmare": {"nexus": 0, "power": 0}}
	AdventureRun.TIMING_ANSWER = {"boosted": row, "balanced": row}
	run.state["powers"] = []
	check(run.heroics_answer() == {"nexus": 0, "power": 0}, "a new champion meets the same enemies as before")
	for id in ui.db.powers:
		if ui.db.powers[id].get("universal", false) and run.state["powers"].size() < 12:
			run.state["powers"].append(id)
	var with_it = run.heroics_answer()
	run.state["combat"]["timing"] = false
	check(with_it["nexus"] > 0 and run.heroics_answer() == {"nexus": 0, "power": 0}, "tougher later in the run, only where it is on: %s" % [with_it])
	AdventureRun.TIMING_ANSWER = kept
	# on boosted power (Power Fantasy, the default) the answer is Nexus only; on Balanced their strength grows too
	run.state["combat"]["timing"] = true
	run.state["start_powers"] = 12   # boosted power counts what the run was offered
	run.state["combat"]["power_fantasy"] = "base:power_story"
	var boosted = run.heroics_answer()
	run.state["combat"]["power_fantasy"] = "base:power_normal"
	var balanced = run.heroics_answer()
	check(boosted["nexus"] > 0 and boosted["power"] == 0 and balanced["nexus"] > 0 and balanced["power"] > 0, "boosted %s, balanced %s" % [boosted, balanced])
	completed = true

func test_a_blow_at_a_giants_part_is_seen_there():
	var ui = make_ui(5)
	ui.screenshot_setup("timing_giant")
	var gm = ui.game
	var before = BattleFx.snapshot(gm)
	check(gm.apply({"type": "pass", "player": gm.priority, "timing": [2, 2, 2]}), "the fight")
	var pairs = TimingUI.by_pair(gm.fx.slice(ui.fx_seen))
	check(pairs.size() == 3 and pairs[0]["fx"].any(func(e): return e["t"] == "part_hit"), "the part's hit belongs to its blow: %s" % [pairs])
	if pairs.size() == 3:
		var steps = BattleFx.plan(before, TimingUI.after_strikes(before, pairs[0]), pairs[0]["fx"], "full")
		check(steps.any(func(s): return s["anim"] == "part_hit") and steps.any(func(s): return s["anim"] == "lunge" and s.has("giant")), "and flies at the part")
	var fx = gm.fx.slice(ui.fx_seen)
	TimingUI.mark_shown(fx, {0: true, 1: true, 2: true})
	var rest = BattleFx.plan(before, BattleFx.snapshot(gm), fx, "full")
	check(not rest.any(func(s): return s["anim"] == "part_hit") and rest.any(func(s): return s["anim"] == "part_break"), "its break is shown once the fight is over")
	completed = true
