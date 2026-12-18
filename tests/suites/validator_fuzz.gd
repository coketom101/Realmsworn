extends "res://tests/suite.gd"
# The in-game content validator reads untrusted pack and studio entries. A field of an unexpected type (a number
# where a list goes, a list where an object goes) must give a readable error, never a script error: in Godot a
# script error stops that check half way, and validate() then returned no errors, so the broken entry loaded
# (found by a mutation fuzz, 2026-12-18: 79 crash spots, e.g. a keyword with "abilities": [5] passed). Here every
# node of a few real entries of each kind is swapped for wrong types; validate() also refuses an entry whose check
# raised an engine error on its thread (Validator.ScriptTrap), so a missed spot fails closed.
const Validator = preload("res://src/content/validator.gd")
const BAD = [5, "x", [], {}, null, [5], true]
const STOPPED = "could not be fully checked"

class Breaks extends "res://src/content/validator.gd":
	func _card(c, extra):
		push_error("validator_fuzz: a check that stops half way (expected)")

func test_wrong_types_give_readable_errors_in_every_kind():
	var v = Validator.new(db)
	var runs = 0
	var stopped = []
	for kind in CardDB.USER_KINDS:
		var table = db.get(kind)
		if typeof(table) != TYPE_DICTIONARY or table.is_empty():
			continue
		var ids = table.keys()
		ids.sort()
		for id in [ids[0], ids[ids.size() / 2]]:
			var paths = []
			_paths(table[id], [], 3, paths)
			for p in paths:
				for bad in BAD:
					var copy = table[id].duplicate(true)
					_put(copy, p, bad)
					runs += 1
					var found = v.validate(kind, copy, {})
					if typeof(found) != TYPE_ARRAY or str(found).contains(STOPPED):
						stopped.append("%s %s %s=%s" % [kind, id, str(p), str(bad)])
		for bad in BAD:
			runs += 1
			var found = v.validate(kind, bad, {})
			check(typeof(found) == TYPE_ARRAY and not found.is_empty(), "%s: a %s instead of an entry is refused" % [kind, type_string(typeof(bad))])
	check(runs > 2000, "the fuzz ran: %d checks" % runs)
	check(stopped.is_empty(), "no check stopped half way: %s" % [stopped.slice(0, 8)])
	completed = true

func test_entries_that_used_to_pass_are_refused():
	var v = Validator.new(db)
	var cases = [
		["keywords", {"id": "p:kw", "name": "K", "text": "t", "abilities": [5]}],
		["keywords", {"id": "p:kw", "name": "K", "text": "t", "abilities": [{"trigger": "round_start", "effects": null}]}],
		["keywords", {"id": "p:kw", "name": "K", "text": "t", "abilities": [{"trigger": "round_start", "conditions": 5, "effects": [{"op": "draw", "amount": 1}]}]}],
	]
	var card = db.cards["base:kaito"].duplicate(true)
	card["keywords"] = null
	cases.append(["cards", card])
	var deck = db.decks["base:starter_rhoswen"].duplicate(true)
	deck["champion"] = ["base:rhoswen"]
	cases.append(["decks", deck])
	for c in cases:
		var found = v.validate(c[0], c[1], {})
		check(not found.is_empty() and not str(found).contains(STOPPED), "%s refused with a readable error: %s" % [c[0], found])
	completed = true

func test_a_check_that_stops_half_way_refuses_the_entry():
	var v = Breaks.new(db)
	var found = v.validate("cards", db.cards["base:kaito"], {})
	check(str(found).contains(STOPPED), "an engine error during the check refuses the entry: %s" % [found])
	check(Validator.new(db).validate("cards", db.cards["base:kaito"], {}).is_empty(), "a sound entry still passes")
	completed = true

func _paths(node, prefix, depth, out):
	if prefix.size() >= depth:
		return
	if typeof(node) == TYPE_DICTIONARY:
		for k in node:
			out.append(prefix + [k])
			_paths(node[k], prefix + [k], depth, out)
	elif typeof(node) == TYPE_ARRAY:
		for i in range(min(node.size(), 2)):
			out.append(prefix + [i])
			_paths(node[i], prefix + [i], depth, out)

func _put(root, path, value):
	var node = root
	for i in range(path.size() - 1):
		node = node[path[i]]
	node[path[path.size() - 1]] = value
