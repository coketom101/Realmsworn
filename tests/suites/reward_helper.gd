extends "res://tests/suite.gd"
# The reward helper (2026-12-25): every offer says in one line why it suits your deck, or why it doesn't
# (src/adventure/reward_reasons.gd, src/ui/reward_helper.gd).
const Reasons = preload("res://src/adventure/reward_reasons.gd")
const Helper = preload("res://src/ui/reward_helper.gd")
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const RewardReveal = preload("res://src/ui/reward_reveal.gd")
const ADV = "base:adv_ashen_road"
const LONGEST = 62   # letters: two lines under a small phone card

func _run(champ, deck = null):
	var run = AdventureRun.new(db)
	run.start(ADV, champ, 7)
	if deck != null:
		run.state["deck"] = deck
	run.state["powers"] = []
	return run

# Plain cards that give and want nothing.
func _plain(n) -> Array:
	var out = []
	for i in range(n):
		out.append("base:brute")
	return out

# The first pool card for which `fits` holds.
func _find(fits: Callable) -> String:
	for id in db.content_card_ids():
		if db.cards[id].get("reward_pool", false) and not db.cards[id].has("support_of") and fits.call(id):
			return id
	return ""

func test_reasons_name_what_is_really_in_the_deck():
	var run = _run("base:champ_veyra", _plain(12))
	var tribal = _find(func(id): return Reasons.scan(db, id, db.cards[id])["wants"].keys() == ["s:drake"])
	check(tribal != "", "a card that wants only Drakes exists")
	var none = Reasons.of(run, "card", tribal)
	check(none["tone"] == "poor" and none["more"].any(func(t): return t.begins_with("Needs Drakes, you have none") or t.begins_with("Brings its own Drakes")), "no Drakes in the deck: %s" % str(none))
	var drake = _find(func(id): return id != tribal and db.cards[id].get("subtypes", []).has("drake") and db.cards[id]["type"] == "unit")
	run.state["deck"] = _plain(8) + [drake, drake, drake, drake, drake]
	var many = Reasons.of(run, "card", tribal)
	check(many["tone"] == "good" and many["more"].any(func(t): return t.contains("5 Drakes")), "five Drakes are counted: %s" % str(many))
	# the other way round: a Drake is offered to a deck whose card rewards Drakes
	run.state["deck"] = _plain(12) + [tribal, tribal]
	var fed = Reasons.of(run, "card", drake)
	check(fed["more"].has("%s rewards Drakes" % db.cards[tribal]["name"]), "the card that wants it is named: %s" % str(fed))
	completed = true

func test_your_own_champion_comes_first():
	var run = _run("base:champ_veyra")
	var own = db.cards.keys().filter(func(id): return db.cards[id].get("support_of", "") == "base:champ_veyra")[0]
	var r = Reasons.of(run, "card", own)
	check(r["tone"] == "good" and r["more"].any(func(t): return t.contains("Veyra")), "a card made for Veyra says so: %s" % str(r))
	check(Reasons.of(run, "card", "base:veyra")["text"] == "Another copy of Veyra", "a second Veyra is another copy")
	var on_her = Reasons.of(run, "item", {"item": "base:item_whetstone" if db.items.has("base:item_whetstone") else db.items.keys()[0], "card": "base:veyra"})
	check(on_her["more"].has("Goes on Veyra, your champion"), "an item for her names her: %s" % str(on_her))
	completed = true

func test_treasures_and_relics_are_judged_by_the_champion_not_this_deck():
	var run = _run("base:champ_veyra")
	var loot = db.cards.keys().filter(func(id): return db.cards[id].get("loot", false) and not "^" in id)
	var before = loot.slice(0, 40).map(func(id): return Reasons.of(run, "loot", id))
	run.state["deck"] = _plain(20)
	check(before == loot.slice(0, 40).map(func(id): return Reasons.of(run, "loot", id)), "a treasure's line doesn't depend on this run's deck")
	check(before.all(func(r): return not r["text"].contains("deck builds")), "and never complains about it")
	completed = true

# Every kind of offer, for a spread of champions: always one short line, tone and list in step, nothing changed.
func test_every_offer_gets_one_short_line():
	var longest = ""
	var tones = {}
	var ids = db.champions.keys()
	for i in range(0, ids.size(), 23):
		var run = AdventureRun.new(db)
		run.start(ADV, ids[i], i + 1)
		var kept = JSON.stringify(run.state)
		var rng = run.rng.state
		var offers = []
		for kind in ["card", "power", "relic", "item", "champion"]:
			for o in run._roll_choices(kind, 3, ""):
				offers.append([kind, o])
		kept = JSON.stringify(run.state)
		rng = run.rng.state
		for o in offers:
			var r = Reasons.of(run, o[0], o[1], {"bonds": true, "copies": 2})
			check(not r.is_empty() and r["text"] != "" and r["more"].has(r["text"]), "%s %s has a line in its list" % [ids[i], str(o)])
			check(not r["text"].contains("base:") and not r["text"].contains("%"), "in words: " + r["text"])
			tones[r["tone"]] = true
			if r["text"].length() > longest.length():
				longest = r["text"]
		check(JSON.stringify(run.state) == kept and run.rng.state == rng, "asking changes nothing in the run")
	check(longest.length() <= LONGEST, "the longest line is short enough: %s" % longest)
	check(tones.size() == 3, "good, fair and poor all come up")
	completed = true

func test_support_champions_are_never_missing_their_own_cards():
	var run = _run("base:champ_veyra", _plain(20))
	for cid in db.champions.keys().slice(0, 80):
		var r = Reasons.of(run, "champion", cid)
		check(r["tone"] != "poor" and not r["text"].begins_with("Needs"), "%s: %s" % [cid, r["text"]])
	completed = true

func test_short_names():
	for pair in [["Hessa Brightanvil", "Hessa"], ["Master Ilyo Stillwater", "Master Ilyo"], ["Corwen and Ilka", "Corwen and Ilka"], ["Warlord Ulfra Gorehelm", "Warlord Ulfra"], ["Kael", "Kael"], ["Veyra, the Red Vow", "Veyra"]]:
		check(Reasons.short_name({"name": pair[0]}) == pair[1], "%s is %s (%s)" % [pair[0], pair[1], Reasons.short_name({"name": pair[0]})])
	completed = true

func _lines(node) -> Array:
	return node.find_children("RewardReason*", "", true, false)

func _ui():
	var ui = make_ui(5)
	ui.run = AdventureRun.new(ui.db)
	ui.run.start(ADV, "base:champ_orla", 4)
	return ui

func test_every_reward_page_shows_the_line_and_the_switch_hides_it():
	var ui = _ui()
	var screens = ui.adventure_ui
	for on in [true, false]:
		ui.profile["settings"]["reward_helper"] = on
		for kind in ["card", "power", "relic", "item", "champion", "upgrade"]:
			var offer = {"kind": kind, "options": ui.run._roll_choices(kind, 3, "")}
			var holder = VBoxContainer.new()
			var row = screens._build_reward_row(holder, offer, 1.0, false)
			var lines = _lines(row)
			check(lines.size() == (offer["options"].size() if on else 0), "%s, helper %s: %d lines for %d choices" % [kind, on, lines.size(), offer["options"].size()])
			if on and kind in ["card", "power", "relic"]:
				check(row.find_children("SynergyBadge", "", true, false).is_empty() and row.find_children("BondBadge", "", true, false).is_empty(), "the line stands in for the ribbons")
				for f in screens._reward_faces:   # a face-down card must not be given away by its line
					check(RewardReveal.companions(f).any(func(c): return c.name.begins_with("RewardReason")), "%s: the reveal hides the line" % kind)
			for l in lines:
				check(l.tooltip_text.contains(l.text) and l.has_meta("tap_tip"), "a tap tells every reason")
			holder.free()
	ui.free()
	completed = true

func test_shop_and_draft_show_the_line():
	var ui = _ui()
	ui.run.state["status"] = "shop"
	ui.run.state["offer"] = ui.run._make_shop({"cards": 3, "powers": 2, "items": 1, "upgrades": 1})
	var box = VBoxContainer.new()
	var offer = ui.run.state["offer"]
	ui.adventure_ui._stops_part()._build_wares(box, offer, 1.0, false)
	check(_lines(box).size() == offer["items"].size(), "every ware says why: %d of %d" % [_lines(box).size(), offer["items"].size()])
	box.free()
	offer["items"][0]["sold"] = true
	box = VBoxContainer.new()
	ui.adventure_ui._stops_part()._build_wares(box, offer, 1.0, false)
	check(_lines(box).size() == offer["items"].size() - 1, "a sold ware has no line")
	box.free()
	ui.free()
	completed = true

func test_the_guided_adventure_stays_as_it_is():
	var ui = _ui()
	check(ui.adventure_ui.helper().on(), "on by default")
	ui.run.state["guided"] = {}
	check(not ui.adventure_ui.helper().on(), "off in the guided adventure")
	ui.free()
	completed = true

# The line draws itself: its words must fit the room it asks for.
func test_the_words_fit_their_line():
	for words in ["Works with any deck", "Fits Mother Celestine's plan: Healing and lifesteal", "Nothing in your deck builds on it"]:
		for width in [120.0, 204.0, 340.0]:
			for count in [1, 2]:
				var l = Helper.Line.new().setup({"tone": "fair", "text": words, "more": [words]}, width, count, 14, false)
				var room = Helper.Line.room_at(width, l.letters)
				if l.letters > Helper.Line.LEAST:
					check(l._rows.size() <= count, "%s in %d lines of %d" % [words, count, int(width)])
					check(l._rows.all(func(t): return Helper.Line.font().get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, l.letters).x <= room), "%s inside %d" % [words, int(width)])
				check(" ".join(PackedStringArray(l._rows)) == words, "no word is lost")
				l.free()
	completed = true
