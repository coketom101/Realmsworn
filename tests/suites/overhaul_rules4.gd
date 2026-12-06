extends "res://tests/suite.gd"
# Overhaul Phase 1 part 4 (Thomas 2026-12-06): two Champion Mark slots, a 3-star slot and a 6-star slot, each with a
# mark of its own. The 6-star marks arrive with overhaul content, so these tests add a stand-in one and remove it.
const Progression = preload("res://src/progression/progression.gd")
const Marks = preload("res://src/progression/marks.gd")
const SaveSystem = preload("res://src/save/save_system.gd")

const CHAMP = "base:champ_veyra"
const MARK6 = "base:mark_veyra_6"
const POWER6 = "base:power_test_mark_veyra_6"

func _add_mark6(d):
	var p3 = d.marks["base:mark_veyra"]["power"]
	var pw = d.powers[p3].duplicate(true)
	pw["id"] = POWER6
	pw["name"] = "Test Great Mark"
	d.powers[POWER6] = pw
	d.marks[MARK6] = {"id": MARK6, "name": "Veyra's Great Mark", "champion": CHAMP, "stars": 6,
		"power": POWER6, "cost": {"stardust": 500, "gemstones": 150}}

func _drop_mark6(d):
	d.marks.erase(MARK6)
	d.powers.erase(POWER6)

func _set_stars(prog, n):
	var c = prog.active_constellation(CHAMP)
	var ids = []
	for nd in db.constellations[c]["nodes"]:
		if nd["kind"] == "star" and int(nd.get("star", 0)) <= n:
			ids.append(nd["id"])
	prog.profile["constellations"][c] = ids

func test_two_mark_slots():
	_add_mark6(db)
	var prog = Progression.new(db, SaveSystem.new().new_profile("t"))
	var m = Marks.new(db, prog)
	var m3 = m.own_mark(CHAMP)
	check(m3 == "base:mark_veyra" and m.own_mark(CHAMP, 6) == MARK6, "each slot has its own mark: %s / %s" % [m3, m.own_mark(CHAMP, 6)])
	check(m.slot_of(m3) == 3 and m.slot_of(MARK6) == 6, "slot_of tells them apart")
	check(m.slot_of("base:mark_ascent") == 3, "old shared great marks stay in the 3-star slot")
	check(m.ids_for(CHAMP, 6) == [MARK6] and not m.ids_for(CHAMP).has(MARK6), "each slot lists only its own marks")
	check(m.slot_stars(CHAMP, 6) == 6 and m.slot_stars(CHAMP) == 3, "the slots open at 3 and 6 stars")
	prog.profile["currencies"]["stardust"] = 5000
	prog.profile["currencies"]["gemstones"] = 5000
	check(m.buy(m3) and m.buy(MARK6), "both marks can be bought")
	_set_stars(prog, 3)
	check(m.bind(CHAMP, m3), "the 3-star mark binds at 3 stars")
	check(m.why_cannot_bind(CHAMP, MARK6) == "Needs 6 stars.", "the 6-star mark waits for six stars")
	_set_stars(prog, 6)
	check(m.bind(CHAMP, MARK6), "and binds at six")
	check(m.bound(CHAMP) == m3 and m.bound(CHAMP, 6) == MARK6, "binding the 6-star mark keeps the 3-star one")
	check(m.data()["bound6"].get(CHAMP, "") == MARK6, "it is saved in bound6")
	var pw3 = db.marks[m3]["power"]
	check(m.powers_for(CHAMP) == [pw3, POWER6], "both powers are carried: %s" % [m.powers_for(CHAMP)])
	var start = prog.start_bonuses(CHAMP)["powers"]
	check(start.has(pw3) and start.has(POWER6), "both join the champion's adventures")
	m.unbind(CHAMP, 6)
	check(m.bound(CHAMP, 6) == "" and m.bound(CHAMP) == m3, "unbinding one slot leaves the other")
	check(m.powers_for(CHAMP) == [pw3], "and only the 3-star power stays")
	# an edited save that puts a 3-star mark in the 6-star slot gives nothing there
	m.data()["bound6"][CHAMP] = m3
	check(m.power_for(CHAMP, 6) == "", "a 3-star mark in the 6-star slot does nothing")
	_drop_mark6(db)
	completed = true

func test_old_saves_keep_their_mark():
	var prog = Progression.new(db, SaveSystem.new().new_profile("t"))
	prog.profile["marks"] = {"owned": ["base:mark_veyra"], "bound": {CHAMP: "base:mark_veyra"}}
	var m = Marks.new(db, prog)
	_set_stars(prog, 3)
	check(m.bound(CHAMP) == "base:mark_veyra", "an old save's mark stays in the 3-star slot")
	check(m.data().has("bound6") and m.bound(CHAMP, 6) == "", "and the 6-star slot starts empty")
	check(m.powers_for(CHAMP) == [db.marks["base:mark_veyra"]["power"]], "its power still works")
	completed = true

func test_marks_tab_shows_the_6_star_slot():
	var ui = make_ui(6)
	var d = ui.menus.db()
	ui.menus.champion_tab = "marks"
	ui.menus.show_champions(CHAMP)
	check(_named(ui, "MarkSlot3") != null, "the 3-star slot shows")
	check(_named(ui, "MarkSlot6") == null, "no 6-star slot without a 6-star mark")
	_add_mark6(d)
	ui.menus.show_champions(CHAMP)
	check(_named(ui, "MarkSlot6") != null, "the 6-star slot shows once the champion has one")
	check(_named(ui, "Mark_" + MARK6.replace(":", "_")) != null, "with its mark")
	_drop_mark6(d)
	ui.menus.champion_tab = "relics"
	completed = true

# One legendary relic per champion (Thomas 2026-12-06): legendaries are game-breaking and carried one at a time.
func test_one_legendary_relic_per_champion():
	var prog = Progression.new(db, SaveSystem.new().new_profile("t"))
	var kael = "base:champ_kael"
	prog.add_xp(kael, prog.total_xp_for_level(kael, 50))
	check(prog.loadout(kael).size() == 3, "three free slots")
	var a = "base:relic_crown_of_echoes"
	var b = "base:relic_stoneroot_heart"
	check(db.relics[a]["rarity"] == "legendary" and db.relics[b]["rarity"] == "legendary", "two legendary relics")
	for rid in [a, b, "base:relic_whetstone"]:
		prog.grant_relic(rid)
	check(prog.equip_relic(kael, 0, a), "one legendary equips")
	check(prog.why_cannot_equip(kael, 1, b) == "Only one legendary relic per champion.", "a second one is refused")
	check(prog.equip_relic(kael, 1, "base:relic_whetstone"), "other relics still fit beside it")
	check(prog.equip_relic(kael, 0, b), "a legendary can replace the legendary in its own slot")
	# an old save that already holds two: only the first goes on adventures
	prog.profile["loadouts"][kael] = [a, b, ""]
	var legend = 0
	for r in prog.equipped_relics(kael):
		if str(r).begins_with(a) or str(r).begins_with(b):
			legend += 1
	check(legend == 1, "only one legendary goes along: %s" % [prog.equipped_relics(kael)])
	prog.profile["sandbox"] = true
	check(prog.why_cannot_equip(kael, 1, b) == "", "sandbox may stack them")
	completed = true

func _named(node, wanted) -> Variant:
	if node.name == wanted:
		return node
	for c in node.get_children():
		var hit = _named(c, wanted)
		if hit != null:
			return hit
	return null
