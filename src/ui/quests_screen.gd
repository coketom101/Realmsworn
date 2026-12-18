extends RefCounted
# The Quests page: daily, weekly and monthly quests, achievements (account and per champion) and their rewards. Split
# out of src/ui/menu_screens.gd (refactor, 2026-12-11); MenuScreens loads it on first use and forwards its public
# calls here. `host` is the MenuScreens, `ui` the running main.gd; MenuScreens' constants and inner classes are read
# as Host.<NAME>.
const Host = preload("res://src/ui/menu_screens.gd")

var ui
var host:
	get: return ui.menus

func _init(screens):
	ui = screens.ui

func show_quests():
	var keep = host.quests_scroll.scroll_vertical if host.ui.screen == "quests" and is_instance_valid(host.quests_scroll) else 0
	host.ui.screen = "quests"
	var g = host.ui.goals
	var now = host.ui.local_now()
	if g.refresh(now):
		host.ui.saves.save(host.ui.PROFILE, host.ui.profile)
	var top = host.hub_page("Quests", "quests", host.quests_section, host.achievement_group if host.quests_section == "achievements" else "")
	# The whole page scrolls as one list, so the achievements get the full screen height (on a phone the quest
	# panels above them used to leave only a sliver for their own small list).
	var page_scroll = ScrollContainer.new()
	page_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	top.add_child(page_scroll)
	host.quests_scroll = page_scroll
	_restore_scroll(page_scroll, keep)   # claiming or switching a tab redraws the page: stay where you were
	var page = VBoxContainer.new()
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_theme_constant_override("separation", 12)
	page_scroll.add_child(page)
	if host.quests_section == "achievements":
		_achievements_section(page, g, now)
		host.ui.render_count += 1
		return
	# Legend level
	var legend_box = host._panel(page)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	legend_box.add_child(row)
	var lvl = g.legend_level()
	Host.UITheme.heading(host.ui._add_label(row, "LEGEND %d" % lvl, 24), 24 if not host.upright_pages() else 20, Host.UITheme.GOLD_BRIGHT, 3 if not host.upright_pages() else 1, 800)
	var col = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	if host.upright_pages():
		# 600 wide (UI pass 32): the bar runs the panel's whole width under the level and Claim all; beside them it
		# was a 120 px stub over five lines of wrapped words
		row.remove_child(col)
		legend_box.add_child(col)
		var push = Control.new()
		push.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(push)
	var pr = g.legend_progress()
	var bar = ProgressBar.new()
	bar.custom_minimum_size = Vector2(300 if not host.upright_pages() else 0, 12)
	bar.show_percentage = false
	bar.max_value = max(1, pr[1])
	bar.value = pr[0] if pr[1] > 0 else 1
	col.add_child(bar)
	var next = g.legend_rewards_at(lvl + 1)
	var line = "Max level" if pr[1] == 0 else "%d / %d XP to level %d" % [pr[0], pr[1], lvl + 1]
	if not next.is_empty():
		line += "   -   next reward: " + str(next[0].get("text", ""))
	host.ui._add_label(col, line, 12, Host.UITheme.DIM)
	var ready = g.claimable_count()
	if ready > 0:
		var all_b = host.ui._add_button(row, "Claim all (%d)" % ready, _on_claim_all)
		Host.UITheme.primary(all_b)
		if host.upright_pages():
			all_b.custom_minimum_size.x = 150
		all_b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	host.ui._add_label(legend_box, "Legend XP comes from every adventure you finish and from quests. Battles, adventures, modes and tournaments all count.", 12, Host.UITheme.FAINT)
	# Rotating quests (upright, 600 wide: daily, weekly and monthly one under the other)
	var cols = HBoxContainer.new() if not host.upright_pages() else VBoxContainer.new()
	cols.add_theme_constant_override("separation", 14)
	page.add_child(cols)
	for period in ["daily", "weekly", "monthly"]:
		var box = host._panel(cols, Vector2(0, 0))
		box.get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var head = VBoxContainer.new()   # the title over its timer: three columns beside the section list are narrow
		head.add_theme_constant_override("separation", 0)
		box.add_child(head)
		var t = host.ui._add_label(head, Host.PERIOD_TITLES[period], 14)
		Host.UITheme.caption(t)
		var when = "new in " + host._duration(g.time_left(period, now))
		if g.rerolls_for(period) > 0:
			when += "  -  swaps left: %d" % g.rerolls_left(period)
		host.ui._add_label(head, when, 11, Host.UITheme.FAINT)
		if g.active(period).is_empty():
			host.ui._add_label(box, "No quests available.", 13, Host.UITheme.DIM)
		for id in g.active(period):
			_quest_row(box, id, now)
	_near_achievements(page, g, now)
	host.ui.render_count += 1

# Under the quests: the account achievements closest to done (ready to claim first), so the page shows what to go
# for next instead of empty space (UI review 2026-12-11), with a way to the full list.
const NEAR_COUNT = 6
# How many to show in `columns` columns: whole rows only (UI pass 29: 6 in 4 columns left half a row empty), and a
# third row on a PC window 1000+ tall (`page_h`), where two rows left a quarter of the page bare.
static func near_count(columns: int, page_h: float, phone: bool) -> int:
	var cols = max(1, columns)
	var rows = int(ceil(float(NEAR_COUNT) / cols))
	if not phone and page_h >= 1000.0:
		rows = max(rows, 3)
	return cols * rows

func _near_achievements(page, g, now):
	var list = g.achievements("account").filter(func(id): return not g.is_claimed(id))
	if list.is_empty():
		return
	var keys = g.batch(func():
		var k = {}
		for id in list:
			k[id] = [not g.can_claim(id), -float(g.progress(id)) / max(1, int(g.quest(id)["target"]))]
		return k)
	list.sort_custom(func(a, b): return keys[a] < keys[b])
	var box = host._panel(page)
	box.get_parent().name = "NearAchievements"
	var head = HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	box.add_child(head)
	var t = host.ui._add_label(head, "CLOSE TO DONE", 14)
	Host.UITheme.caption(t)
	var a = g.achievement_count("account")
	var count = ("achievements  %d / %d" if not host.upright_pages() else "%d / %d") % [a[0], a[1]]   # (600 wide: the number only)
	host.ui._add_label(head, count, 12, Host.UITheme.DIM).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var gap = Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(gap)
	var all_b = host.ui._add_button(head, "All achievements", _on_achievement_group.bind("account"))
	all_b.name = "AllAchievements"
	var grid = GridContainer.new()
	grid.columns = max(1, int((host.page_w() - 24.0 + 14.0) / (390.0 + 14.0)))
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 10)
	box.add_child(grid)
	for id in list.slice(0, near_count(grid.columns, host.ui.size.y if host.ui.is_inside_tree() else 0.0, Host.UITheme.phone_pages)):
		var cell = host._panel(grid, Vector2(390, 0))
		cell.get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_quest_row(cell, id, now)

# The Achievements section of Quests: Account or one champion's (the section list picks which), claimed or not.
func _achievements_section(page, g, now):
	var ach_head = HBoxContainer.new()
	ach_head.add_theme_constant_override("separation", 12)
	page.add_child(ach_head)
	var at = host.ui._add_label(ach_head, "ACHIEVEMENTS", 14)
	Host.UITheme.caption(at)
	var acc = g.achievement_count("account")
	var champs = _achievement_champions()
	var cdone = 0
	var ctotal = 0
	for c in champs:
		var n = g.achievement_count(c)
		cdone += n[0]
		ctotal += n[1]
	host.ui._add_label(ach_head, ("Account  %d / %d" % acc) if host.achievement_group != "champions" else ("Champions  %d / %d" % [cdone, ctotal]), 13, Host.UITheme.DIM).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var spacer = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ach_head.add_child(spacer)
	for f in [["open", "Not claimed"], ["all", "All"]]:
		Host.UITheme.tab(host.ui._add_button(ach_head, f[1], _on_quest_filter.bind(f[0])), host.quest_filter == f[0])
	var group = "account"
	if host.achievement_group == "champions":
		if not champs.has(host.achievement_champion):
			host.achievement_champion = _first_ready_champion(champs)
		group = host.achievement_champion
		var pick_row = HBoxContainer.new()
		pick_row.add_theme_constant_override("separation", 10)
		page.add_child(pick_row)
		host.ui._add_label(pick_row, "Champion", 13, Host.UITheme.DIM)
		var pick = OptionButton.new()
		pick.custom_minimum_size.x = 320
		for c in champs:
			var n = g.achievement_count(c)
			var waiting = g.achievements(c).filter(func(x): return g.can_claim(x)).size()
			pick.add_item("%s   %d / %d%s" % [host.db().champions[c]["name"], n[0], n[1], ("   (%d ready)" % waiting) if waiting > 0 else ""])
			pick.set_item_metadata(pick.item_count - 1, c)
		pick.select(max(0, champs.find(host.achievement_champion)))
		pick.item_selected.connect(func(i): _on_achievement_champion(pick.get_item_metadata(i)))
		pick_row.add_child(pick)
		if champs.is_empty():
			host.ui._add_label(page, "Unlock a champion to see their achievements.", 13, Host.UITheme.DIM)
	var grid = GridContainer.new()
	grid.columns = max(1, int((host.page_w() + 14.0) / (390.0 + 14.0)))
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 10)
	page.add_child(grid)
	var list = g.achievements(group) if group != "" else []
	if host.quest_filter == "open":
		list = list.filter(func(id): return not g.is_claimed(id))
	# Ready to claim first, then the closest to done.
	var keys = g.batch(func():
		var k = {}
		for id in list:
			k[id] = [not g.can_claim(id), -float(g.progress(id)) / max(1, int(g.quest(id)["target"]))]
		return k)
	list.sort_custom(func(a, b): return keys[a] < keys[b])
	for id in list:
		# Cells build as they scroll into view (LazyList); a built cell grows to fit its text.
		Host.LazyList.slot(grid, Vector2(390, 96), func(slot): _quest_row(host._panel(slot, Vector2(390, 0)), id, now), true)
	if list.is_empty() and group != "":
		host.ui._add_label(grid, "Every achievement here is claimed." if host.quest_filter == "open" else "No achievements.", 13, Host.UITheme.DIM)

# Puts a redrawn page's scroll list back where it was, once the new page has been laid out.
func _restore_scroll(sc, v):
	if v <= 0 or not sc.is_inside_tree():
		return
	# twice: on the first frame the rebuilt details may not be laid out yet, so the scroll range is still too
	# short and the place is clamped to the top (choosing or levelling a treasure jumped back up, 2026-12-08)
	var tree = sc.get_tree()
	await tree.process_frame
	if is_instance_valid(sc):
		sc.scroll_vertical = v
	await tree.process_frame
	if is_instance_valid(sc) and sc.scroll_vertical < v:
		sc.scroll_vertical = v

# Unlocked champions, in roster order, for the Champions achievement tab.
func _achievement_champions():
	var out = []
	for c in host.db().champions:
		if host.prog().is_unlocked(c) and not host.ui.goals.achievements(c).is_empty():
			out.append(c)
	out.sort_custom(func(a, b): return str(host.db().champions[a]["name"]) < str(host.db().champions[b]["name"]))
	return out

func _show_champion_achievements(champ):
	host.achievement_group = "champions"
	host.achievement_champion = champ
	show_quests()

func _first_ready_champion(champs):
	for c in champs:
		if host.ui.goals.achievements(c).any(func(x): return host.ui.goals.can_claim(x)):
			return c
	return champs[0] if not champs.is_empty() else ""

# A quest's name under its group's heading: "Monthly Challenge: Pathfinder" sits under MONTHLY CHALLENGES, so it shows
# as "Pathfinder" (UI pass 8: the repeat took three lines in a phone column).
static func short_name(n: String) -> String:
	for lead in ["Monthly Challenge: ", "Weekly Challenge: ", "Daily Challenge: "]:
		if n.begins_with(lead):
			return n.substr(lead.length())
	if n.begins_with("Featured Champion: "):   # (UX round 3: four lines in a sideways phone column)
		return "Featured: " + n.substr(19)
	return n

func _quest_row(box, id, now = -1):
	var g = host.ui.goals
	var q = g.quest(id)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	var col = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 2)
	row.add_child(col)
	var name = host.ui._add_label(col, short_name(str(q["name"])), 15)
	Host.UITheme.heading(name, 15, Host.UITheme.GOLD if not g.is_claimed(id) else Host.UITheme.FAINT, 1, 700)
	var text = host.ui._add_label(col, q["text"], 13, Host.UITheme.TEXT if not g.is_claimed(id) else Host.UITheme.FAINT)
	# Wrapping lets the three quest columns share the screen width.
	for l in [name, text]:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var bar = ProgressBar.new()
	bar.custom_minimum_size = Vector2(110, 10)   # three quest columns beside the section list on a 1280 screen
	bar.show_percentage = false
	bar.max_value = int(q["target"])
	bar.value = g.progress(id)
	col.add_child(bar)
	_reward_line(col, g.progress(id), int(q["target"]), q.get("reward", {}), q.get("champion", ""))
	var buttons = VBoxContainer.new()
	buttons.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(buttons)
	if g.is_claimed(id):
		host.ui._add_label(buttons, "CLAIMED", 11, Host.UITheme.FAINT)
	else:
		var b = host.ui._add_button(buttons, "Claim", _on_claim.bind(id))
		b.disabled = not g.can_claim(id)
		if g.can_claim(id):
			Host.UITheme.primary(b)
		if now >= 0 and g.can_reroll(id, now):
			var swap = host.ui._add_button(buttons, "Swap", _on_reroll.bind(id))
			swap.tooltip_text = "Replace this quest with another one (%d swap%s left)." % [g.rerolls_left(q["period"]), "" if g.rerolls_left(q["period"]) == 1 else "s"]

# Progress and rewards as icons with their amounts (UI pass 5: a line of grey words before), names on hover.
const REWARD_ICONS = {"legend_xp": "level", "fragments": "shard", "wild_fragments": "shard", "star_crystals": "star",
	"nova_crystals": "spark", "gemstones": "gem", "stardust": "spark", "pet_treats": "heart", "relics": "relic"}
func _reward_line(col, done, target, r, champ):
	var flow = HFlowContainer.new()
	flow.name = "QuestReward"
	flow.add_theme_constant_override("h_separation", 10)
	flow.add_theme_constant_override("v_separation", 2)
	flow.tooltip_text = _reward_text(r, champ)
	col.add_child(flow)
	host.ui._add_label(flow, "%d / %d" % [done, target], 12, Host.UITheme.DIM)
	for k in r:
		var pair = HBoxContainer.new()
		pair.add_theme_constant_override("separation", 3)
		pair.mouse_filter = Control.MOUSE_FILTER_PASS
		flow.add_child(pair)
		pair.add_child(Host.StatIcon.make(REWARD_ICONS.get(k, "star"), 14))
		var amount = str(r[k].size()) if typeof(r[k]) == TYPE_ARRAY else str(int(r[k]))
		var word = Host.REWARD_NAMES.get(k, k) if k != "legend_xp" else "XP"
		if k == "relics":
			word = "relic" if r[k].size() == 1 else "relics"
		host.ui._add_label(pair, Host.UITheme.counted(int(amount), word), 12, Host.UITheme.TEXT)

func _reward_text(r, champ):
	var parts = []
	for k in r:
		if k == "relics":
			for rid in r[k]:
				parts.append(host.db().relics.get(rid, {}).get("name", rid))
		else:
			var label = Host.REWARD_NAMES.get(k, k)
			if k == "fragments" and champ != "":
				label = host.ui.goals.short_name(host.db().champions.get(champ, {}).get("name", "")) + " fragments"
			parts.append(Host.UITheme.counted(int(r[k]), label))
	return ", ".join(PackedStringArray(parts))

func _on_quest_filter(f):
	host.quest_filter = f
	show_quests()

func _on_achievement_group(grp):
	host.achievement_group = grp
	host.quests_section = "achievements"
	show_quests()

func _on_achievement_champion(champ):
	host.achievement_champion = champ
	show_quests()

func _on_claim(id):
	var levels = host.ui.goals.claim(id)
	host.ui.sfx("fanfare" if not levels.is_empty() else "coins")
	host.ui.message = "Claimed %s." % host.ui.goals.quest(id)["name"]
	if not levels.is_empty():
		host.ui.message += "  Legend level %d!" % int(levels[-1])
	host.ui.saves.save(host.ui.PROFILE, host.ui.profile)
	show_quests()

func _on_claim_all():
	var out = host.ui.goals.claim_all()
	if not out["claimed"].is_empty():
		host.ui.sfx("fanfare" if not out["legend_levels"].is_empty() else "coins")
		host.ui.message = "Claimed %d reward%s." % [out["claimed"].size(), "" if out["claimed"].size() == 1 else "s"]
		if not out["legend_levels"].is_empty():
			host.ui.message += "  Legend level %d!" % int(out["legend_levels"][-1])
	host.ui.saves.save(host.ui.PROFILE, host.ui.profile)
	show_quests()

func _on_reroll(id):
	var new_id = host.ui.goals.reroll(id, host.ui.local_now())
	if new_id != "":
		host.ui.sfx("dice")
		host.ui.message = "Swapped for %s." % host.ui.goals.quest(new_id)["name"]
		host.ui.saves.save(host.ui.PROFILE, host.ui.profile)
	show_quests()
