extends RefCounted
# Studio graph editors: the constellation editor and the drag-and-drop adventure map editor (nodes, routes,
# stop settings, route testing), on the shared graph canvas (src/ui/graph_canvas.gd).
# Split out of src/ui/studio_screen.gd (refactor, 2026-12-11): the studio loads it on first use and forwards its
# public calls here. `host` is the StudioScreen that made it (held weakly, so no reference cycle), `ui` the running
# main.gd; StudioScreen's constants and inner classes are read as Host.<NAME>.
const Host = preload("res://src/ui/studio_screen.gd")

var ui
var _host
var host:
	get: return _host.get_ref()

func _init(screen):
	ui = screen.ui
	_host = weakref(screen)

# ---------- graph editors (constellations and adventure maps) ----------
# Draws the drag-and-drop canvas with its toolbar. `link_key` is "requires" (constellations: an arrow from a
# prerequisite to the star that needs it) or "next" (maps: an arrow along the route).
func _graph(form, d, link_key, glyphs, type_key, add_label):
	var nodes = d.get("nodes", [])
	d["nodes"] = nodes
	if _node(d, host.graph_node) == null:
		host.graph_node = ""
	var bar = HBoxContainer.new()
	bar.add_theme_constant_override("separation", 6)
	form.add_child(bar)
	host._btn(bar, add_label, func(): add_graph_node(-999, -999)).tooltip_text = "Adds a node next to the selected one and links them"
	Host.UITheme.chip(host._btn(bar, "Linking: on" if host.link_mode else "Linking: off", func(): host.link_mode = not host.link_mode; host.show()), host.link_mode).tooltip_text = \
		"When on, clicking another node adds or removes a link from the selected node (right-click always does)"
	var del = host._btn(bar, "Delete node", func(): delete_graph_node(host.graph_node))
	del.disabled = host.graph_node == ""
	var hint = ui._add_label(form, "Drag to move. Double-click an empty spot to add. Right-click a node to link it to the selected one.", 12, Host.UITheme.DIM)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var items = []
	var edges = []
	var starts = d.get("start", {}).get("nodes", []) if link_key == "next" else []
	for n in nodes:
		var caption = str(n.get("name", n["id"]))
		var sub = ""
		if link_key == "requires":
			caption = caption.split(": ")[-1]
			var cost = []
			for k in n.get("cost", {}):
				cost.append("%d %s" % [int(n["cost"][k]), Host.CURRENCY_LABELS.get(k, k).split(" ")[-1].to_lower()])
			sub = ", ".join(PackedStringArray(cost))
		else:
			sub = str(n.get(type_key, ""))
		items.append({"id": n["id"], "x": int(n.get("x", 0)), "y": int(n.get("y", 0)), "glyph": glyphs.get(n.get(type_key, ""), "battle"),
			"caption": caption, "sub": sub, "start": starts.has(n["id"])})
		for other in n.get(link_key, []):
			edges.append([other, n["id"]] if link_key == "requires" else [n["id"], other])
	var scroll = ScrollContainer.new()
	form.add_child(scroll)
	host.canvas = Host.GraphCanvas.new()
	host.canvas.setup(items, edges, host.graph_node, host.link_mode)
	var h = host.canvas.custom_minimum_size.y + 18
	scroll.custom_minimum_size = Vector2(0, min(h, 500))
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED if h <= 500 else ScrollContainer.SCROLL_MODE_AUTO
	scroll.add_child(host.canvas)
	host.canvas.node_selected.connect(func(id): host.graph_node = id; host.show())
	host.canvas.node_moved.connect(func(id, x, y):
		var n = _node(d, id)
		n["x"] = x
		n["y"] = y
		host.graph_node = id
		host.commit())
	host.canvas.link_toggled.connect(func(a, b): toggle_link(a, b))
	host.canvas.empty_cell.connect(func(x, y): add_graph_node(x, y))

func _node(d, id) -> Variant:
	for n in d.get("nodes", []):
		if n["id"] == id:
			return n
	return null

func _graph_key():
	return "requires" if host.kind == "constellations" else "next"

# Links a -> b (a route from a to b, or a as a prerequisite of b); a second call removes the link.
func toggle_link(a, b):
	var key = _graph_key()
	var owner = _node(host.working, b if key == "requires" else a)
	var other = a if key == "requires" else b
	if owner == null or _node(host.working, other) == null or a == b:
		return
	var list = owner.get(key, [])
	if list.has(other):
		list.erase(other)
		host.note = "Link removed."
	else:
		list.append(other)
		host.note = "Linked %s to %s." % [a, b]
	owner[key] = list
	host.commit()

func _free_node_id(prefix):
	var n = 1
	while _node(host.working, "%s%d" % [prefix, n]) != null:
		n += 1
	return "%s%d" % [prefix, n]

# Adds a node at a grid cell (or next to the selected node) and links it after the selected node.
func add_graph_node(x, y):
	var key = _graph_key()
	var sel = _node(host.working, host.graph_node)
	if x == -999:
		var base = sel if sel != null else {"x": -1, "y": 1}
		x = int(base.get("x", 0)) + 1
		y = int(base.get("y", 0))
		while _cell_taken(x, y):
			y += 1
	var id = _free_node_id("n" if key == "requires" else "s")
	var n
	if key == "requires":
		n = {"id": id, "name": "Bonus Star", "kind": "bonus", "x": x, "y": y, "requires": [], "cost": {"gemstones": 40}, "effect": {"max_nexus": 1}}
	else:
		n = {"id": id, "type": "gold", "name": "Treasure", "x": max(0, x), "y": max(0, y), "next": [], "reward": {"gold": 20}}
	if sel != null:
		if key == "requires":
			n["requires"] = [sel["id"]]
		else:
			sel["next"].append(id)
	host.working["nodes"].append(n)
	host.graph_node = id
	host.commit()

func _cell_taken(x, y):
	for n in host.working.get("nodes", []):
		if int(n.get("x", 0)) == x and int(n.get("y", 0)) == y:
			return true
	return false

func delete_graph_node(id):
	if _node(host.working, id) == null:
		return
	host.working["nodes"] = host.working["nodes"].filter(func(n): return n["id"] != id)
	for n in host.working["nodes"]:
		for key in ["requires", "next"]:
			if n.has(key):
				n[key].erase(id)
		if n.get("replaces", "") == id:
			n.erase("replaces")
	if host.working.has("start"):
		host.working["start"]["nodes"].erase(id)
	host.graph_node = ""
	host.note = "Deleted %s." % id
	host.commit()

# Renames a node and every reference to it.
func rename_graph_node(old_id, new_id):
	new_id = new_id.strip_edges()
	if new_id == "" or new_id == old_id or _node(host.working, new_id) != null:
		return false
	for n in host.working["nodes"]:
		if n["id"] == old_id:
			n["id"] = new_id
		for key in ["requires", "next"]:
			if n.has(key) and n[key].has(old_id):
				n[key][n[key].find(old_id)] = new_id
		if n.get("replaces", "") == old_id:
			n["replaces"] = new_id
	if host.working.has("start") and host.working["start"]["nodes"].has(old_id):
		host.working["start"]["nodes"][host.working["start"]["nodes"].find(old_id)] = new_id
	host.graph_node = new_id
	host.commit()
	return true

func _node_id_field(form, n):
	var row = host._row(form, "Node id")
	var edit = LineEdit.new()
	edit.text = n["id"]
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var old = n["id"]
	edit.text_submitted.connect(func(t): rename_graph_node(old, t))
	edit.focus_exited.connect(func(): rename_graph_node(old, edit.text))
	row.add_child(edit)

# A number that is left out of the data when it is 0.
func _int_opt(form, label, d, key, lo, hi):
	var row = host._row(form, label)
	var spin = SpinBox.new()
	spin.min_value = lo
	spin.max_value = hi
	spin.value = int(d.get(key, 0))
	spin.value_changed.connect(func(v):
		if int(v) == 0:
			d.erase(key)
		else:
			d[key] = int(v)
		host.commit())
	row.add_child(spin)
	return spin

func _links_label(form, label, ids, hint):
	var row = host._row(form, label)
	var l = ui._add_label(row, (", ".join(PackedStringArray(ids)) if not ids.is_empty() else "(none)") + "   " + hint, 12, Host.UITheme.DIM)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL   # (it wrapped one letter a line on a narrow page, UI pass 48)

# ---------- constellation editor ----------
func _constellation_form(form):
	var d = host.working
	host._section(form, "CONSTELLATION  " + str(d.get("name", "")).to_upper())
	_graph(form, d, "requires", Host.STAR_GLYPHS, "kind", "Add star")
	var n = _node(d, host.graph_node)
	if n == null:
		ui._add_label(form, "Select a star to edit it.", 13, Host.UITheme.DIM)
	else:
		_star_form(form, d, n)
	host._section(form, "SETTINGS")
	host._text(form, "Id", d, "id")
	host._text(form, "Name", d, "name")
	var champs = host._ids_of("champions")
	var row = host._row(form, "Champion")
	host._labeled_option(row, champs, _names("champions", champs), d.get("champion", ""), func(v): d["champion"] = v; host.commit())
	host._bool(form, "Default for this champion", d, "default")
	ui._add_label(form, "Players can switch between a champion's constellations outside an adventure.", 12, Host.UITheme.DIM)

func _star_form(form, d, n):
	host._section(form, "STAR  " + n["id"])
	_node_id_field(form, n)
	host._text(form, "Name", n, "name")
	host._enum(form, "Kind", Host.Vocab.STAR_NODE_KINDS, n, "kind")
	if n.get("kind", "") == "star":
		host._int(form, "Star number", n, "star", 1, 6)
	else:
		n.erase("star")
	_links_label(form, "Needs", n.get("requires", []), "(link from another star)")
	var others = [""]
	for o in d["nodes"]:
		if o["id"] != n["id"]:
			others.append(o["id"])
	host._enum(form, "Upgrades (replaces)", others, n, "replaces", "(nothing)")
	ui._add_label(form, "A star that replaces another turns the old one's effect off, for example a 3-star power upgrading the 1-star power.", 12, Host.UITheme.DIM)
	host._section(form, "UNLOCK COST")
	var cost = n.get("cost", {})
	n["cost"] = cost
	for c in Host.Vocab.CURRENCIES:
		_int_opt(form, Host.CURRENCY_LABELS[c], cost, c, 0, 99999)
	host._section(form, "EFFECT WHEN UNLOCKED")
	var eff = n.get("effect", {})
	n["effect"] = eff
	_int_opt(form, "Max Nexus health", eff, "max_nexus", -50, 50)
	_int_opt(form, "Starting gold", eff, "start_gold", -100, 100)
	_int_opt(form, "Healing bonus", eff, "heal_bonus", -50, 50)
	_int_opt(form, "Relic slots", eff, "relic_slots", 0, 3)
	_int_opt(form, "Revives", eff, "revives", 0, 5)
	_int_opt(form, "Rerolls", eff, "rerolls", 0, 9)
	host._id_list(form, "Powers", eff, "powers", host._ids_of("powers"))
	host._id_list(form, "Cards in deck", eff, "cards", host._card_ids(), true)
	host._id_list(form, "Relics", eff, "relics", host._ids_of("relics"))
	star_run_effects(form, eff)
	for key in ["powers", "cards", "relics"]:
		if eff.get(key, null) is Array and eff[key].is_empty():
			eff.erase(key)

# Bonus-star run effects (src/progression/star_effects.gd): items on gained cards of a synergy bucket, items on
# support champions and run perks. The constellation form and the champion editor's bonus stars both use it.
func star_run_effects(form, eff):
	var acquire = eff.get("acquire_items", [])
	for i in range(acquire.size()):
		var e = acquire[i]
		var row = host._row(form, "Gained cards" if i == 0 else "")
		host._option(row, host.db().synergies.keys(), e.get("bucket", ""), func(v):
			if v == "":
				e.erase("bucket")
			else:
				e["bucket"] = v
			host.commit(), "(any bucket)")
		host._option(row, host._ids_of("items"), e.get("item", ""), func(v): e["item"] = v; host.commit())
		host._btn(row, "Remove", func(): acquire.remove_at(i); _drop_empty_list(eff, "acquire_items"); host.commit())
	var add = host._row(form, "" if not acquire.is_empty() else "Gained cards")
	host._btn(add, "+ Cards you gain get an item", func():
		var items = host._ids_of("items")
		if items.is_empty():
			return
		acquire.append({"item": items[0]})
		eff["acquire_items"] = acquire
		host.commit()).size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	host._id_list(form, "Support items", eff, "support_items", host._ids_of("items"), false, "items")
	_drop_empty_list(eff, "support_items")
	var perks = eff.get("perks", {})
	eff["perks"] = perks   # an empty perks object is allowed (the spin boxes below fill it)
	for k in Host.StarEffects.PERKS:
		_int_opt(form, k.capitalize(), perks, k, 0, int(Host.StarEffects.PERKS[k][1]))

func _drop_empty_list(d, key):
	if d.get(key, null) is Array and d[key].is_empty():
		d.erase(key)

func _names(table_kind, ids):
	var out = {}
	for id in ids:
		var e = host.model.get_entry(table_kind, id)
		out[id] = e.get("name", id) if e != null else id
	return out

# ---------- adventure map editor ----------
func _adventure_form(form):
	var d = host.working
	var start = d.get("start", {"nexus": 20, "gold": 0, "nodes": []})
	d["start"] = start
	host._section(form, "MAP  " + str(d.get("name", "")).to_upper())
	_graph(form, d, "next", Host.MAP_GLYPHS, "type", "Add stop")
	var n = _node(d, host.graph_node)
	if n == null:
		ui._add_label(form, "Select a stop to edit it. Glowing stops are where the adventure starts.", 13, Host.UITheme.DIM)
	else:
		_stop_form(form, d, n)
	host._section(form, "SETTINGS")
	host._text(form, "Id", d, "id")
	host._text(form, "Name", d, "name")
	host._text(form, "Description", d, "description")
	host._int(form, "Difficulty (stars)", d, "difficulty", 0, 10)
	host._id_list(form, "Champions", d, "champions", host._ids_of("champions"), false, "champions")
	host._int(form, "Starting Nexus", start, "nexus", 1, 200)
	host._int(form, "Starting gold", start, "gold", 0, 999)
	host._int(form, "Healer amount", d, "healer_amount", 0, 99)
	var xp = d.get("xp", {})
	d["xp"] = xp
	host._int(form, "XP per battle won", xp, "per_win", 0, 9999)
	host._int(form, "XP for finishing", xp, "completion", 0, 99999)
	_adventure_rewards_form(form, d)
	_adventure_structure_form(form, d)
	host._section(form, "REWARD POOLS")
	var pools = d.get("pools", {})
	d["pools"] = pools
	var cards = host._card_ids().filter(func(id):
		var c = host.model.get_entry("cards", id)
		if c == null:
			c = host.db().cards.get(id, {})
		return not c.get("token", false))
	host._id_list(form, "Cards", pools, "cards", cards)
	host._id_list(form, "Powers", pools, "powers", host._ids_of("powers"))
	host._id_list(form, "Relics", pools, "relics", host._ids_of("relics"))

# The adventure's own payout ("rewards": {win, loss}): used when the reward profile has no entry for it, so a pack
# adventure pays something of its own (Progression.apply_run). Off = the profile's default rewards.
func _adventure_rewards_form(form, d):
	host._section(form, "COMPLETION REWARDS")
	var row = host._row(form, "Own rewards")
	var box = CheckBox.new()
	box.name = "OwnRewards"
	box.button_pressed = typeof(d.get("rewards")) == TYPE_DICTIONARY
	box.tooltip_text = "On: this adventure pays these when a run ends (unless the reward profile names it). Off: the profile's default rewards."
	box.toggled.connect(func(on):
		if on:
			d["rewards"] = {"win": {"fragments": 10, "gemstones": 15}, "loss": {"fragments": 2}}
		else:
			d.erase("rewards")
		host.commit())
	row.add_child(box)
	if not box.button_pressed:
		return
	ui._add_label(form, "Win", 13, Host.UITheme.GOLD)
	host._bundle_editor(form, d["rewards"], "win", true)
	ui._add_label(form, "Loss", 13, Host.UITheme.GOLD)
	host._bundle_editor(form, d["rewards"], "loss", false)

# Standard structure (power, one battle, support champion; a mid-boss; a champion item stop), enemy effects and
# enemy Nexus growth.
func _adventure_structure_form(form, d):
	host._section(form, "STRUCTURE AND ENEMIES")
	var missing = Host.AdventureStructure.check(d)
	if missing.is_empty():
		ui._add_label(form, "Standard structure: a starting power, one battle, a support champion, a mid-boss and a champion item stop.", 13, Host.UITheme.DIM)
	else:
		for line in missing:
			ui._add_label(form, "! " + line, 13, Color(1.0, 0.75, 0.45))
		var fix = host._btn(form, "Add the standard opening and mid-boss rewards", func():
			host.working = Host.AdventureStructure.apply(host.working)
			host.commit())
		fix.tooltip_text = "Puts a power stop, your first battle and a support champion stop at the start; mid-bosses reward a champion item and a power"
	var row = host._row(form, "Enemy effects on battle stops")
	var box = CheckBox.new()
	box.button_pressed = d.get("node_effects", true)
	box.tooltip_text = "Each battle stop without its own effect rolls one at random"
	box.toggled.connect(func(on):
		if on:
			d.erase("node_effects")
		else:
			d["node_effects"] = false
		host.commit())
	row.add_child(box)
	var sc = d.get("enemy_scaling", {})
	ui._add_label(form, "Enemy Nexus grows with your strength (%% of its Nexus; defaults %d per power, %d per support, %d per item, at most %d)" % [
		Host.AdventureRun.ENEMY_SCALING["per_power"], Host.AdventureRun.ENEMY_SCALING["per_support"], Host.AdventureRun.ENEMY_SCALING["per_item"], Host.AdventureRun.ENEMY_SCALING["max"]], 13, Host.UITheme.DIM)
	for pair in [["per_power", "Per power held"], ["per_support", "Per support champion"], ["per_item", "Per card item"], ["max", "Most in total"]]:
		var key = pair[0]
		var r2 = host._row(form, pair[1])
		var spin = SpinBox.new()
		spin.min_value = 0
		spin.max_value = 200
		spin.value = float(sc.get(key, Host.AdventureRun.ENEMY_SCALING[key]))
		spin.value_changed.connect(func(v):
			var own = d.get("enemy_scaling", {}).duplicate()
			if int(v) == Host.AdventureRun.ENEMY_SCALING[key]:
				own.erase(key)
			else:
				own[key] = int(v)
			if own.is_empty():
				d.erase("enemy_scaling")
			else:
				d["enemy_scaling"] = own
			host.commit())
		r2.add_child(spin)
	var grow = CheckBox.new()
	grow.text = "Enemy stats, effects and starting mana also grow with your powers (Nightmare tuning)"
	grow.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	grow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grow.button_pressed = sc.has("stats_from_powers")
	grow.tooltip_text = "From %s powers held; uses AdventureRun.STATS_FROM_POWERS" % str(Host.AdventureRun.STATS_FROM_POWERS["start"])
	grow.toggled.connect(func(on):
		var own = d.get("enemy_scaling", {}).duplicate()
		if on:
			own["stats_from_powers"] = Host.AdventureRun.STATS_FROM_POWERS.duplicate()
		else:
			own.erase("stats_from_powers")
		if own.is_empty():
			d.erase("enemy_scaling")
		else:
			d["enemy_scaling"] = own
		host.commit())
	form.add_child(grow)

func _stop_form(form, d, n):
	host._section(form, "STOP  " + n["id"])
	var head = HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	form.add_child(head)
	var starts = d["start"].get("nodes", [])
	d["start"]["nodes"] = starts
	var is_start = starts.has(n["id"])
	host._btn(head, "Remove from start" if is_start else "Make a start stop", func():
		if starts.has(n["id"]):
			starts.erase(n["id"])
		else:
			starts.append(n["id"])
		host.commit())
	var play = Host.UITheme.primary(host._btn(head, "Playtest from here", func(): host.on_playtest()))
	play.disabled = not host._can_playtest()
	play.tooltip_text = "Saves, then starts this adventure in the sandbox profile at this stop"
	_node_id_field(form, n)
	host._text(form, "Name", n, "name")
	host._enum(form, "Type", Host.Vocab.MAP_NODE_TYPES, n, "type")
	host._text(form, "Description", n, "description")
	_links_label(form, "Leads to", n.get("next", []), "(link to another stop; no links = the adventure ends here)")
	var t = n.get("type", "")
	if Host.Vocab.COMBAT_NODE_TYPES.has(t):
		var foe = n.get("enemy", {"deck": "base:deck_kael", "nexus": 10, "personality": "midrange"})
		n["enemy"] = foe
		var decks = host._ids_of("decks")
		var row = host._row(form, "Enemy deck")
		host._labeled_option(row, decks, _names("decks", decks), foe.get("deck", ""), func(v): foe["deck"] = v; foe.erase("cards"); host.commit())
		host._int(form, "Enemy Nexus", foe, "nexus", 1, 200)
		host._enum(form, "AI style", Host.Vocab.PERSONALITIES, foe, "personality")
		host._enum(form, "AI level", [""] + Host.Vocab.AI_LEVELS, foe, "ai_level", "(player's setting)")
		if foe.get("ai_level", "") == "":
			foe.erase("ai_level")
		host._id_list(form, "Enemy powers", foe, "powers", host._ids_of("powers") + host._ids_of("relics"))
		if foe.get("powers", []).is_empty():
			foe.erase("powers")
		# The stop's enemy effect: rolled from the effect pool (default), none, or a chosen power.
		var effects = ["", "none"] + node_effect_ids()
		var fx_names = _names("powers", effects)
		fx_names["none"] = "No effect"
		var fx_row = host._row(form, "Enemy effect")
		host._labeled_option(fx_row, effects, fx_names, foe.get("effect", ""), func(v):
			if v == "":
				foe.erase("effect")
			else:
				foe["effect"] = v
			host.commit(), "(rolled at random for each run)")
	else:
		n.erase("enemy")
	match t:
		"healer":
			host._int(form, "Heal", n, "heal", 0, 200)
		"shop":
			var shop = n.get("shop", {"cards": 3, "powers": 1})
			n["shop"] = shop
			host._int(form, "Cards for sale", shop, "cards", 0, 8)
			host._int(form, "Powers for sale", shop, "powers", 0, 4)
		"event":
			_event_editor(form, n)
		"removal":
			host._int(form, "Cards removed", n, "removals", 1, 5)
		"trader":
			# A trader from the stops library (stops.json); none = rolled for each run.
			var traders = [""] + host._ids_of("stops").filter(func(id): return host.db().stops.get(id, host.model.pack.get("stops", {}).get(id, {})).get("kind", "") == "trader")
			var names = {"": "(rolled for each run)"}
			for tid in traders:
				if tid != "":
					names[tid] = host.db().stops.get(tid, host.model.pack.get("stops", {}).get(tid, {})).get("name", tid)
			host._labeled_option(host._row(form, "Trader"), traders, names, n.get("trader", ""), func(v):
				if v == "":
					n.erase("trader")
				else:
					n["trader"] = v
				host.commit())
	if not Host.Vocab.COMBAT_NODE_TYPES.has(t):
		host._enum(form, "Stop tier", [""] + Host.Vocab.STOP_TIERS, n, "tier", "(rolled: common, rare or epic)")
	if t in ["card", "power", "relic", "item", "champion"] and typeof(n.get("reward")) != TYPE_DICTIONARY:
		n["reward"] = {"choose": t}   # what the stop gives when it has no reward of its own
	if t in ["encounter", "elite", "boss", "gold", "card", "power", "relic", "treasure", "item", "champion"]:
		_reward_editor(form, n, "reward", "REWARD" if t != "treasure" else "REWARD (none = 30 gold and a rare or better power)")
	_secret_editor(form, n)

# A secret stop stays hidden on the map until every condition set here holds (all 0 = a normal stop).
func _secret_editor(form, n):
	ui._add_label(form, "SECRET STOP (hidden until all set conditions hold; all 0 = always shown)", 13, Host.UITheme.GOLD)
	for pair in [["elites", "Elite battles won", 20], ["gold", "Gold held", 999], ["powers", "Powers held", 30], ["nexus", "Nexus health", 200]]:
		var key = pair[0]
		var row = host._row(form, pair[1])
		var spin = SpinBox.new()
		spin.min_value = 0
		spin.max_value = pair[2]
		spin.value = int(n.get("secret", {}).get(key, 0))
		spin.value_changed.connect(func(v):
			var sc = n.get("secret", {}).duplicate()
			if int(v) == 0:
				sc.erase(key)
			else:
				sc[key] = int(v)
			if sc.is_empty():
				n.erase("secret")
			else:
				n["secret"] = sc
			host.commit())
		row.add_child(spin)

# Items on a support champion's support cards: 1 by default, 0 for none.
func _support_items_field(form, r):
	var row = host._row(form, "Items on each support card")
	var spin = SpinBox.new()
	spin.min_value = 0
	spin.max_value = 3
	spin.value = int(r.get("support_items", 1))
	spin.value_changed.connect(func(v):
		if int(v) == 1:
			r.erase("support_items")
		else:
			r["support_items"] = int(v)
		host.commit())
	row.add_child(spin)

# Powers made for battle stops (a "node_effect" block), base and custom.
func node_effect_ids():
	var out = []
	for id in host._ids_of("powers"):
		var p = host.model.get_entry("powers", id)
		if p == null:
			p = host.db().powers.get(id, {})
		if typeof(p) == TYPE_DICTIONARY and p.has("node_effect"):
			out.append(id)
	return out

func _reward_editor(form, owner, key, title):
	ui._add_label(form, title, 13, Host.UITheme.GOLD)
	var r = owner.get(key, {})
	owner[key] = r
	_int_opt(form, "Gold", r, "gold", -999, 999)
	_int_opt(form, "Heal", r, "heal", 0, 99)
	_int_opt(form, "Max Nexus", r, "max_nexus", 0, 20)
	host._enum(form, "Choose one", Host.Vocab.REWARD_CHOICES, r, "choose", "(no choice)")
	if r.get("choose", "") != "":
		_int_opt(form, "Options shown (0 = 3)", r, "count", 0, 5)
	if r.get("choose", "") == "champion":
		_int_opt(form, "Champion copies (0 = 2)", r, "copies", 0, 3)
		_support_items_field(form, r)
	if r.get("choose", "") == "item":
		host._enum(form, "Item goes on", Host.Vocab.REWARD_TARGETS, r, "target", "(any card)")
	# A chained choice ("then") opens after this one at the same stop, e.g. a champion item, then a power.
	if r.get("choose", "") != "":
		var then = r.get("then", {})
		host._option(host._row(form, "Then choose"), Host.Vocab.REWARD_CHOICES, then.get("choose", ""), func(v):
			if v == "":
				r.erase("then")
			else:
				r["then"] = {"choose": v}
			host.commit(), "(nothing more)")
		if then.get("choose", "") == "item":
			host._enum(form, "Then the item goes on", Host.Vocab.REWARD_TARGETS, then, "target", "(any card)")

func _event_editor(form, n):
	var ev = n.get("event", {"text": "", "options": []})
	n["event"] = ev
	host._text(form, "Event text", ev, "text")
	var opts = ev.get("options", [])
	ev["options"] = opts
	for i in range(opts.size()):
		var o = opts[i]
		var head = HBoxContainer.new()
		form.add_child(head)
		ui._add_label(head, "Option %d" % (i + 1), 13, Host.UITheme.GOLD).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		host._btn(head, "Remove option", func(): opts.remove_at(i); host.commit())
		host._text(form, "Label", o, "label")
		var cost = o.get("cost", {})
		o["cost"] = cost
		_int_opt(form, "Costs gold", cost, "gold", 0, 999)
		_int_opt(form, "Costs Nexus health", cost, "nexus", 0, 99)
		_reward_editor(form, o, "reward", "Option %d reward" % (i + 1))
	host._btn(form, "Add option", func(): opts.append({"label": "Walk away", "reward": {}}); host.commit()).size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
