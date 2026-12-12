extends "res://tests/suite.gd"
# UI pass 66 (2026-12-12): a battle stop's panel shows a few of the cards its enemy plays.
const AdventureFeel = preload("res://src/ui/adventure_feel.gd")

func test_key_cards_pick():
	var ui = make_ui(66)
	var db = ui.db
	var champ = ""
	var plain = []
	for id in db.cards:
		if db.cards[id].get("champion", false) and champ == "":
			champ = id
		elif not db.cards[id].get("champion", false) and db.cards[id].get("type", "") == "unit" and plain.size() < 5:
			plain.append(id)
	var ids = [plain[0], plain[1], plain[1], plain[1], plain[2], champ, plain[3], plain[4], "no_such_card"]
	var got = AdventureFeel.key_cards(db, ids)
	check(got.size() == AdventureFeel.KEY_CARDS, "four cards (%s)" % [got])
	check(got[0] == champ, "the champion first")
	check(got[1] == plain[1], "then the card it holds most copies of")
	check(not got.has("no_such_card"), "unknown ids are skipped")
	check(AdventureFeel.key_cards(db, []).is_empty(), "no deck, no cards")
	ui.free()
	completed = true
