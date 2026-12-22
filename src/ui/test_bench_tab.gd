extends RefCounted
# The TEST tab of the adventure setup page (src/ui/adventure_setup.gd), shown only on the testing (sandbox) profile.
# Thomas, 2026-12-08: unlock everything for champions, then set each one's prestige tier, level and star powers for
# testing. Here: level, prestige tier, how many stars (and each star on or off), relic and treasure levels, and test
# items on starting cards. Relics, the treasure and Marks are chosen on their own tabs (the sandbox owns them all).
# The rules live in Progression's "champion test bench" section and src/progression/test_bench.gd; this file only
# draws them. Everything is a row of chips or buttons (no spin boxes), so it works the same with a finger.
const UITheme = preload("res://src/ui/ui_theme.gd")
const Prestige = preload("res://src/progression/prestige.gd")
const TestBench = preload("res://src/progression/test_bench.gd")
const RelicRanks = preload("res://src/progression/relic_ranks.gd")
const RESULTS_MAX = 24   # item search results shown at once

var setup   # AdventureSetup
var ui
var item_card = ""       # the starting card that test items go on
var item_find = ""       # item search text

func _init(adventure_setup):
	setup = adventure_setup
	ui = setup.ui

func db():
	return ui.db

func prog():
	return ui.progression

func _btn_h() -> float:
	return 56.0 if UITheme.phone_pages else 34.0

func _flow(parent, name) -> HFlowContainer:
	var f = HFlowContainer.new()
	f.name = name
	f.add_theme_constant_override("h_separation", 6)
	f.add_theme_constant_override("v_separation", 6)
	parent.add_child(f)
	return f

func _chip(parent, text, on, call, name = "") -> Button:
	var b = UITheme.chip(ui._add_button(parent, text, call), on)
	if name != "":
		b.name = name
	b.custom_minimum_size = Vector2(0, _btn_h())
	return b

func _note(parent, text):
	var l = ui._add_label(parent, text, 12, UITheme.DIM)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

func _saved():
	ui.save_profile()
	setup.show()

func draw(body, champ):
	var head = PanelContainer.new()
	head.name = "TestBenchHead"
	head.add_theme_stylebox_override("panel", UITheme.glass(true, 8))
	body.add_child(head)
	var hv = VBoxContainer.new()
	hv.add_theme_constant_override("separation", 6)
	head.add_child(hv)
	UITheme.heading(ui._add_label(hv, "TESTING PROFILE", 15), 15, UITheme.GOLD_BRIGHT, 2, 700)
	_note(hv, "Everything is unlocked here and nothing changes your real save. Set this champion up below, then EMBARK to play an adventure with it. Choose relics and the treasure on Relics and any Mark on Mark: you own them all here.")
	var hr = _flow(hv, "TestBenchActions")
	_chip(hr, "Reset this champion", false, reset, "TestReset").tooltip_text = "Every star on, the usual prestige tier, no test items"
	_chip(hr, "Back to my profile", false, leave, "TestLeave").tooltip_text = "Switch back to your real save"
	_level(body, champ)
	_tier(body, champ)
	_stars(body, champ)
	_relic_levels(body, champ)
	_items(body, champ)

# ---------- level ----------
func _level(body, champ):
	var lv = prog().level(champ)
	var top = prog().max_level(champ)
	body.add_child(UITheme.SectionTitle.new("Level", "%d of %d" % [lv, top]))
	var row = _flow(body, "TestLevel")
	for step in [["-10", -10], ["-1", -1], ["+1", 1], ["+10", 10]]:
		_chip(row, step[0], false, set_level.bind(champ, lv + step[1]), "TestLevel%s" % step[0].replace("+", "Up").replace("-", "Down"))
	for mark in [1, 10, 20, 30, top]:
		_chip(row, "Lv %d" % mark, lv == mark, set_level.bind(champ, mark), "TestLevelTo%d" % mark)

func set_level(champ, lvl):
	prog().set_level(champ, lvl)
	_saved()

# ---------- prestige ----------
func _tier(body, champ):
	var t = prog().prestige_tier(champ)
	body.add_child(UITheme.SectionTitle.new("Prestige tier", Prestige.tier_name(t)))
	var row = _flow(body, "TestTiers")
	for i in range(Prestige.MAX_TIER + 1):
		_chip(row, Prestige.tier_name(i).to_upper(), t == i, set_tier.bind(champ, i), "TestTier_%d" % i)
	_note(body, "Star powers, bonus stars and Marks play at this tier. EMBARK can then pick a prestige adventure up to it (the dial beside EMBARK).")

func set_tier(champ, t):
	prog().bench_set_tier(champ, t)
	_saved()

# ---------- stars ----------
func _stars(body, champ):
	var const_id = prog().active_constellation(champ)
	if const_id == "":
		return
	var count = prog().stars(champ)
	body.add_child(UITheme.SectionTitle.new("Stars", "%d of 6" % count))
	var row = _flow(body, "TestStarCount")
	var bonus = prog().bench_bonus_on(champ)
	for n in range(7):
		_chip(row, "%d STAR%s" % [n, "" if n == 1 else "S"], false, set_stars.bind(champ, n, bonus), "TestStars_%d" % n)
	_chip(row, "BONUS STARS %s" % ("ON" if bonus else "OFF"), bonus, set_stars.bind(champ, count, not bonus), "TestBonus")
	_note(body, "Tap a star to switch just that one on or off. Change the constellation variant on the champion page's Constellation.")
	var nodes = db().constellations[const_id]["nodes"].duplicate()
	nodes.sort_custom(func(a, b): return [0 if a["kind"] == "star" else 1, int(a.get("star", 9)), str(a["id"])] < [0 if b["kind"] == "star" else 1, int(b.get("star", 9)), str(b["id"])])
	var each = _flow(body, "TestStarEach")
	for n in nodes:
		if not str(n.get("kind", "")) in ["star", "bonus"]:
			continue
		var on = prog().node_unlocked(const_id, n["id"])
		var label = str(n["name"])
		if n["kind"] == "star" and not label.substr(0, 1).is_valid_int():
			label = "%d* %s" % [int(n.get("star", 0)), label]   # names that don't say their star count
		var b = _chip(each, label, on, toggle_star.bind(champ, n["id"], not on), "TestStar_" + str(n["id"]))
		var parts = str(setup.menus._star_text(const_id, n, false)).split("\n\n")
		b.tooltip_text = "\n".join(PackedStringArray(Array(parts).slice(1))) + ("\nOn - tap to switch off" if on else "\nOff - tap to switch on")
		var pw = n.get("effect", {}).get("powers", [])
		if typeof(pw) == TYPE_ARRAY and not pw.is_empty():
			b.set_meta("ref_source", str(pw[0]))
		if not on:
			b.modulate = Color(1, 1, 1, 0.55)

func set_stars(champ, n, bonus):
	prog().bench_set_stars(champ, n, bonus)
	_saved()

func toggle_star(champ, node_id, on):
	prog().bench_set_star(champ, node_id, on)
	_saved()

# ---------- relic and treasure levels ----------
func _relic_levels(body, champ):
	var relics = []
	for rid in prog().equipped_relics(champ):
		var base = RelicRanks.base_of(rid)
		if db().relics.has(base) and not relics.has(base):
			relics.append(base)
	var tr = prog().chosen_treasure(champ)
	body.add_child(UITheme.SectionTitle.new("Relic and treasure levels", "%d relic%s" % [relics.size(), "" if relics.size() == 1 else "s"]))
	if relics.is_empty() and tr == "":
		_note(body, "No relics or treasure chosen yet: pick them on the Relics tab, then set their levels here.")
		return
	var top = prog().max_relic_rank()
	for rid in relics:
		_level_row(body, "TestRelic_" + rid.replace(":", "_"), str(db().relics[rid]["name"]), prog().relic_rank(rid), top,
			func(v): prog().set_relic_rank(rid, v); _saved())
	if tr != "":
		_level_row(body, "TestTreasure", "Treasure: " + str(db().cards.get(tr, {}).get("name", tr)), prog().treasure_level(tr), prog().max_treasure_level(),
			func(v): prog().set_treasure_level(tr, v); _saved())

func _level_row(body, name, label, now, top, set_to: Callable):
	var row = _flow(body, name)
	var l = ui._add_label(row, "%s  -  level %d" % [label, now], 13, UITheme.TEXT)
	l.custom_minimum_size = Vector2(220, _btn_h())
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_chip(row, "-", false, func(): set_to.call(max(1, now - 1)), name + "_Down").disabled = now <= 1
	_chip(row, "+", false, func(): set_to.call(min(top, now + 1)), name + "_Up").disabled = now >= top
	_chip(row, "1", now == 1, func(): set_to.call(1), name + "_Min")
	_chip(row, "MAX %d" % top, now == top, func(): set_to.call(top), name + "_Max")

# ---------- test items ----------
func _deck_cards(champ) -> Array:
	var c = db().champions.get(champ, {})
	var out = []
	if not db().decks.has(str(c.get("starter_deck", ""))):
		return out
	var champ_card = str(c.get("card", ""))
	if db().cards.has(champ_card):
		out.append(champ_card)
	for cid in db().deck_list(c["starter_deck"]):
		var b = db().base_of(cid)
		if db().cards.has(b) and not out.has(b):
			out.append(b)
	return out

# Items that fit the chosen card (and the search text), best rarity first.
func item_results(champ, card_id, find = "") -> Array:
	var needle = find.strip_edges().to_lower()
	var out = []
	for iid in db().items:
		if str(iid).contains(Prestige.SEP) or str(iid).begins_with("fused:"):
			continue
		var it = db().items[iid]
		if needle != "" and not str(it.get("name", "")).to_lower().contains(needle) and not str(it.get("text", "")).to_lower().contains(needle):
			continue
		if prog().why_no_bench_item(champ, card_id, iid) != "":
			continue
		out.append(iid)
	out.sort_custom(func(a, b): return str(db().items[a]["name"]) < str(db().items[b]["name"]))
	return out

func _items(body, champ):
	var list = TestBench.items(ui.profile, champ)
	body.add_child(UITheme.SectionTitle.new("Test items", "%d on starting cards" % list.size()))
	_note(body, "Put any item on a card of the starting deck (every copy gets it), as if a level or a star gave it.")
	var have = _flow(body, "TestItemsOn")
	for i in range(list.size()):
		var p = list[i]
		var b = _chip(have, "%s on %s   x" % [db().items.get(p["item"], {}).get("name", p["item"]), db().cards.get(p["card"], {}).get("name", p["card"])], true, remove_item.bind(champ, i), "TestItemOn_%d" % i)
		b.tooltip_text = str(db().items.get(p["item"], {}).get("text", "")) + "\nTap to take it off."
		b.set_meta("ref_source", p["item"])
	var cards = _deck_cards(champ)
	if cards.is_empty():
		return
	if not cards.has(item_card):
		item_card = cards[0]
	UITheme.caption(ui._add_label(body, "CARD", 12))
	var crow = _flow(body, "TestItemCards")
	for cid in cards:
		var b = _chip(crow, str(db().cards[cid]["name"]), cid == item_card, pick_card.bind(cid), "TestItemCard_" + cid.replace(":", "_"))
		b.set_meta("zoom_card", cid)
	UITheme.caption(ui._add_label(body, "ITEM", 12))
	var find = LineEdit.new()
	find.name = "TestItemSearch"
	find.placeholder_text = "Search item names and rules"
	find.text = item_find
	find.clear_button_enabled = true
	find.custom_minimum_size.y = _btn_h()
	find.text_submitted.connect(func(t): item_find = t; setup.show())
	find.text_changed.connect(func(t): if t == "": item_find = ""; setup.show())
	body.add_child(find)
	var ids = item_results(champ, item_card, item_find)
	var res = _flow(body, "TestItemResults")
	for iid in ids.slice(0, RESULTS_MAX):
		var it = db().items[iid]
		var b = _chip(res, "%s  (%s)" % [it["name"], str(it.get("rarity", "common"))], false, add_item.bind(champ, item_card, iid), "TestItemAdd_" + iid.replace(":", "_"))
		b.tooltip_text = str(it.get("text", "")) + "\nTap to put it on " + str(db().cards[item_card]["name"]) + "."
		b.set_meta("ref_source", iid)
	var more = "%d items fit %s." % [ids.size(), db().cards[item_card]["name"]]
	if ids.size() > RESULTS_MAX:
		more += " Showing %d: search to find the rest." % RESULTS_MAX
	ui._add_label(body, more, 11, UITheme.FAINT).name = "TestItemCount"

func pick_card(cid):
	item_card = cid
	setup.show()

func add_item(champ, card_id, iid):
	var why = prog().why_no_bench_item(champ, card_id, iid)
	ui.message = why
	if why == "":
		prog().bench_add_item(champ, card_id, iid)
		ui.sfx("click")
	else:
		ui.sfx("deny")
	_saved()

func remove_item(champ, i):
	prog().bench_remove_item(champ, i)
	_saved()

func reset():
	prog().bench_reset(setup.champion())
	ui.message = "Back to every star on, the usual tier and no test items."
	_saved()

func leave():
	setup.leave_testing()
