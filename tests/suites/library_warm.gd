extends "res://tests/suite.gd"
# The cards library's first visit made the granted-keyword list (~250 ms on a desktop after every update), the sorted
# card list and every card's keyword list in one go. The home menu now makes them a slice per frame
# (CardLibrary.warm_step / warm_keywords, run by src/ui/script_warmup.gd jobs). The sliced build must give exactly
# what the one-go build gives.
const CardLibrary = preload("res://src/content/card_library.gd")

func test_sliced_warm_gives_the_same_lists():
	var was = CardLibrary.cache_enabled
	CardLibrary.cache_enabled = false   # no saved list: both libraries walk every card
	var whole = CardLibrary.new(db)
	var sliced = CardLibrary.new(db)
	var steps = 0
	while not sliced.warm_step(200):
		steps += 1
	while not sliced.warm_keywords(200):
		steps += 1
	check(steps > 3, "the warm-up came in slices: %d" % steps)
	var ids = whole.all_ids()
	check(sliced.all_ids() == ids, "same card order")
	check(ids.size() == db.content_card_ids().size(), "every content card listed")
	var differ = []
	for id in ids:
		if whole.keywords_of(id) != sliced.keywords_of(id):
			differ.append(id)
	check(differ.is_empty(), "same keyword lists: %s" % [differ.slice(0, 5)])
	check(whole.keyword_counts_for(CardLibrary.blank()) == sliced.keyword_counts_for(CardLibrary.blank()), "same keyword counts")
	CardLibrary.cache_enabled = was
	completed = true

func test_card_order_is_cost_then_name():
	var ids = CardLibrary.new(db).all_ids()
	var bad = 0
	for i in range(1, ids.size()):
		var a = db.cards[ids[i - 1]]
		var b = db.cards[ids[i]]
		var ka = [int(a.get("cost", 0)), str(a.get("name", "")).to_lower()]
		var kb = [int(b.get("cost", 0)), str(b.get("name", "")).to_lower()]
		if ka[0] > kb[0] or (ka[0] == kb[0] and ka[1] > kb[1]):
			bad += 1
	check(bad == 0, "sorted by cost, then name: %d out of order" % bad)
	completed = true

func test_home_menu_queues_the_library_job():
	var ui = runner.make_ui(3)
	ui.warmup_live = true
	ui.warmup = null
	if ui.is_inside_tree():
		ui._start_warmup()
		check(ui.warmup != null and ui.warmup.jobs.size() >= 1, "a data job waits behind the scripts")
	else:
		# tests run outside the scene tree, where no warm-up starts: check the job itself
		var job_lib = CardLibrary.shared(ui.db)
		var calls = 1
		while not (job_lib.warm_step(1 << 40) and job_lib.warm_keywords(1 << 40)) and calls < 10:
			calls += 1
		check(calls <= 3, "the job finishes in a few calls when given time: %d" % calls)
	completed = true
