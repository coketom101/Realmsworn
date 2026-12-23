extends RefCounted
# Fuse, one of the camp's choices (Thomas, 2026-12-22): merge two cards of the run's deck into one stronger card with
# both effects. The fused card itself is src/engine/fusion.gd; the page is src/ui/fuse_screen.gd.
#
# Copies: every copy of one card meets a copy of the other (2 + 3 copies make 2 fused cards and leave 1 plain one); a
# card fused with itself takes its copies two by two. A champion is one person, so when a champion leads every one of
# its copies becomes the fused card, and so do copies that join later. Cards brought along by the fusion leave the deck,
# which keeps at least AdventureRun.MIN_DECK cards. It takes the camp's time, as resting, training and scouting do.
# Fused cards, treasures and the cards in Fusion.ODD can't be fused.
const Fusion = preload("res://src/engine/fusion.gd")
const IntroFeatures = preload("res://src/progression/intro_features.gd")
const RunStory = preload("res://src/progression/run_story.gd")

static func can(run) -> bool:
	return IntroFeatures.open_in(run.state, "fusion") and run.can_train() and not partners_exist(run).is_empty()

# The first pair of deck cards that fuse ([] when none do): whether the camp offers it at all.
static func partners_exist(run) -> Array:
	var ids = choices(run).map(func(c): return c["base"])
	for a in ids:
		for b in ids:
			if why_not(run, a, b) == "":
				return [a, b]
	return []

# The deck's cards by base id, in deck order: [{"base", "id": the copy with the most items, "count"}]. Fused copies and
# cards that can never fuse are left out.
static func choices(run) -> Array:
	var out = []
	var at = {}
	for id in run.state["deck"]:
		if run.is_treasure(id) or Fusion.why_not_card(run.db, id) != "":
			continue
		var base = run.db.base_of(id)
		if not at.has(base):
			at[base] = out.size()
			out.append({"base": base, "id": id, "count": 0})
		var e = out[at[base]]
		e["count"] += 1
		if run.db.items_on(id).size() > run.db.items_on(e["id"]).size():
			e["id"] = id
	return out

# Deck places of a card's copies that can fuse, those with the most items first (so a Gilded copy is not left over).
static func _copies(run, base) -> Array:
	var out = []
	for i in range(run.state["deck"].size()):
		var id = run.state["deck"][i]
		if run.db.base_of(id) == base and not run.is_treasure(id) and Fusion.why_not_card(run.db, id) == "":
			out.append(i)
	out.sort_custom(func(x, y):
		var nx = run.db.items_on(run.state["deck"][x]).size()
		var ny = run.db.items_on(run.state["deck"][y]).size()
		return x < y if nx == ny else nx > ny)
	return out

# What fusing these two (base ids; `a` leads when both are the same kind) does:
# {"lead", "part", "id": the fused card, "made", "spent": copies of the other card used, "left": deck size after,
#  "steps": [[lead place, other place]...]} or {"why"}.
static func plan(run, a, b) -> Dictionary:
	if not run.can_train():
		return {"why": "You are not at a camp."}
	var ca = _copies(run, a)
	var cb = _copies(run, b)
	if ca.is_empty() or cb.is_empty():
		return {"why": "No such card."}
	if a == b and ca.size() < 2:
		return {"why": "You need two copies to fuse a card with itself."}
	var deck = run.state["deck"]
	var pair = Fusion.ordered(run.db, deck[ca[0]], deck[cb[0]])
	if pair[0] != deck[ca[0]]:
		var swap = ca
		ca = cb
		cb = swap
	var why = Fusion.why_not(run.db, deck[ca[0]], deck[cb[0]])
	if why != "":
		return {"why": why}
	var steps = []
	if a == b:
		for i in range(ca.size() / 2):
			steps.append([ca[2 * i], ca[2 * i + 1]])
	else:
		for i in range(min(ca.size(), cb.size())):
			steps.append([ca[i], cb[i]])
	var spent = steps.size()
	if run.db.cards[deck[ca[0]]].get("champion", false):
		for i in range(spent, ca.size()):
			steps.append([ca[i], cb[i % spent]])
	var left = deck.size() - spent
	if left < run.MIN_DECK:
		return {"why": "Your deck must keep at least %d cards." % run.MIN_DECK}
	var id = Fusion.fuse(run.db, deck[ca[0]], deck[cb[0]])
	if id == "":
		return {"why": "These two can't be fused."}
	return {"lead": run.db.base_of(deck[ca[0]]), "part": run.db.base_of(deck[cb[0]]), "id": id, "made": steps.size(), "spent": spent,
		"left": left, "steps": steps}

static func why_not(run, a, b) -> String:
	return str(plan(run, a, b).get("why", ""))

# Fuses and breaks camp. Returns the fused card's id ("" when it can't be done).
static func fuse(run, a, b) -> String:
	var p = plan(run, a, b)
	if p.has("why"):
		return ""
	var deck = run.state["deck"]
	var gone = {}
	var made = {}
	for s in p["steps"]:
		made[s[0]] = Fusion.fuse(run.db, deck[s[0]], deck[s[1]])
		gone[s[1]] = true
	var out = []
	for i in range(deck.size()):
		if made.get(i, "") != "":
			out.append(made[i])
		elif not gone.has(i):
			out.append(deck[i])
	run.state["deck"] = out
	run.state["stats"]["fused"] = int(run.state["stats"].get("fused", 0)) + 1
	run._log("Fused %s and %s into %s" % [run.db.cards[p["lead"]]["name"], run.db.cards[p["part"]]["name"], run.db.cards[p["id"]]["name"]])
	RunStory.note(run.state, "fusion", {"name": run.db.cards[p["id"]]["name"], "a": run.db.cards[p["lead"]]["name"], "b": run.db.cards[p["part"]]["name"]}, "card:" + p["lead"])
	run._finish_node()
	return p["id"]
