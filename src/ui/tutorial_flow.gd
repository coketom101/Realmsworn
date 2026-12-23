extends RefCounted
# Teaching battles: the lessons (start, next lesson, the coach panel and its ring), the guided adventure (start,
# skip, the tour at its end, reset) and Battles > Puzzles (start, next unsolved, hints and the PUZZLE chip). Split
# out of src/ui/main.gd (refactor, 2026-12-18); main loads it on first use and forwards its calls here. `ui` is the
# running main.gd (tutorial, page_tour, battle_config and the battle state stay there); main's constants are read as
# Main.<NAME>.
const Main = preload("res://src/ui/main.gd")
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const CoachRing = preload("res://src/ui/coach_ring.gd")
const Puzzles = preload("res://src/content/puzzles.gd")
const Tutorial = preload("res://src/tutorial/tutorial.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")

var ui

func _init(host):
	ui = host

func start_puzzle(id):
	var pz = Puzzles.find(id)
	if pz == null or not Puzzles.playable(ui.db, pz):
		ui.show_puzzles()
		return
	var cfg = Puzzles.config(pz)
	cfg["puzzle_seed"] = int(pz.get("seed", 1))
	ui.start_config(cfg, int(pz.get("seed", 1)))

# The next unsolved puzzle after this one (in the list's order), or "" when every one is solved.
func next_puzzle() -> String:
	var list = Puzzles.available(ui.db)
	var at = -1
	for i in range(list.size()):
		if list[i]["id"] == ui.battle_config.get("puzzle", ""):
			at = i
	for k in range(1, list.size() + 1):
		var pz = list[(at + k) % list.size()]
		if not Puzzles.is_solved(ui.profile, pz["id"]):
			return pz["id"]
	return ""

# The hint for where you are: the next move of the winning line while your moves so far follow it.
func puzzle_hint() -> String:
	var pz = Puzzles.find(ui.battle_config.get("puzzle", ""))
	if pz == null or ui.game == null:
		return ""
	var steps = pz.get("steps", [])
	var line = pz.get("solution", [])
	var mine = ui.game.history.filter(func(a): return int(a.get("player", -1)) == ui.ME and a.get("type", "") != "mulligan")
	var on_line = mine.size() <= line.size()
	for i in range(min(mine.size(), line.size())):
		if JSON.stringify(mine[i]) != JSON.stringify(line[i]):
			on_line = false
	if not on_line:
		return "You have left the winning line. Open the menu and Restart, then start with: %s." % str(steps[0] if not steps.is_empty() else "")
	if mine.size() >= steps.size():
		return "Finish the round: pass."
	return "Next: %s." % str(steps[mine.size()])

# The puzzle's goal as a chip in the top bar; pressing it shows the next move (and counts a hint).
func _puzzle_chip(bar) -> Variant:
	if not ui.battle_config.has("puzzle") or ui.game == null:
		return null
	var pz = Puzzles.find(ui.battle_config["puzzle"])
	if pz == null:
		return null
	var chip = Button.new()
	chip.name = "PuzzleChip"
	chip.text = "PUZZLE: WIN THIS ROUND  •  HINT"
	chip.focus_mode = Control.FOCUS_NONE
	UITheme.chip(chip, false)
	chip.add_theme_color_override("font_color", Color("#9fe0ff"))
	var goal = "Puzzle: %s\nBring the enemy Nexus to 0 before this round ends. The enemy can only block.\nPress for a hint." % str(pz.get("name", ""))
	chip.tooltip_text = goal
	chip.mouse_entered.connect(ui._on_inspect.bind(goal))
	chip.pressed.connect(ui._on_puzzle_hint)
	bar.add_child(chip)
	return chip

func _on_puzzle_hint():
	if not ui.battle_config.has("puzzle"):
		return
	Puzzles.note_hint(ui.profile, ui.battle_config["puzzle"])
	ui.save_profile()
	ui._on_inspect("Hint\n" + ui.puzzle_hint())

# ---------- tutorial ----------
# The guided adventure (tutorials.json "guided"): a short run on its own map, with a coach on every screen.
# It needs the run slot, takes no unlocks, and pays nothing (see _apply_run_result).
func start_guided_tutorial():
	var guide = Tutorial.guided()
	if guide.is_empty() or not ui.db.champions.has(guide.get("champion", "")):
		return
	ui.profile["tutorial_prompted"] = true
	ui.saves.save(ui.PROFILE, ui.profile)
	if ui.saves.load_run(ui.PROFILE) != null:
		ui.message = "Finish or abandon your current adventure first."
		ui.show_menu()
		return
	ui.run = AdventureRun.new(ui.db)
	ui.run.offer_style = ui.power_offer_style()
	ui.run.set_girlfriend(ui.girlfriend_on())
	ui.run.set_power_dials(ui.power_dials())   # run-level power dial levers follow the settings
	ui.run.start(guide["adventure"].duplicate(true), guide["champion"], int(guide.get("seed", 1)))
	ui.run.state["guided"] = str(guide.get("id", "guided"))
	ui.save_run()
	ui.show_run()

# Skips the guided adventure: from the first-launch offer, or by ending a guided run part-way.
func skip_guided_tutorial():
	ui.profile["tutorial_prompted"] = true
	if ui.run != null and ui.run.state.has("guided"):
		ui.saves.delete_run(ui.PROFILE)
		ui.run = null
	ui.saves.save(ui.PROFILE, ui.profile)
	ui.show_menu()

# The guided adventure's end: close the finished run and show the Adventure page with its tour.
func guided_to_tour():
	if ui.run != null and ui.run.state.has("guided"):
		ui.end_run()
	ui.page_tours().start("adventure_setup", true)

# Settings > Gameplay "Tutorial": forget what the tutorial has shown, so a new-player start comes again (the main
# menu's offer, the page tours). Lessons and the guided adventure stay playable from the Tutorial page.
func reset_tutorial():
	ui.profile.erase("tutorials")
	ui.profile.erase("tutorial_prompted")
	if ui.page_tour != null:
		ui.page_tour.active = false
	ui.save_profile()

func start_tutorial(id):
	var lesson = Tutorial.find(id)
	if lesson == null:
		return
	ui.start_config(Tutorial.battle_config(lesson), 1000 + Tutorial.lessons().find(lesson))

func next_lesson_id():
	var all = Tutorial.lessons()
	for i in range(all.size() - 1):
		if all[i]["id"] == ui.tutorial.lesson["id"]:
			return all[i + 1]["id"]
	return ""

func on_tutorial_continue():
	if ui.tutorial != null:
		ui.tutorial.press_continue(ui.game)
		ui._click()
		ui._refresh()

# The lesson card at the top left: lesson name, step count, the tip, and Continue when the step asks for it.
func _tutorial_panel():
	ui.tutorial.update(ui.game)
	var guided = ui.tutorial.lesson.get("guided", false)
	if ui.tutorial.finished and not guided and not ui.profile.get("tutorials", {}).has(ui.tutorial.lesson["id"]):
		if not ui.profile.has("tutorials"):
			ui.profile["tutorials"] = {}
		ui.profile["tutorials"][ui.tutorial.lesson["id"]] = true
		ui.save_profile()
		if ui.sound != null:
			ui.sound.play("level_up")
	var panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.glow_box(Color(0.03, 0.05, 0.15, 0.97), UITheme.GOLD, Color(UITheme.GOLD, 0.25), 1, 10, 12))
	panel.name = "CoachPanel"
	# astralab's coach sits over the left end of the enemy's row, clear of the Nexus orbs and plates
	panel.position = Vector2(Main.LEFT_W + 6, 40)
	if ui.game.phase == "mulligan" and ui.screen_root.size.y > 0:
		panel.position.y = ui.screen_root.size.y * 0.65   # the opening hand fills the middle: the coach waits below it
	panel.custom_minimum_size = Vector2(330, 0)
	panel.z_index = 10
	var overlay = Control.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.screen_root.add_child(overlay)
	overlay.add_child(panel)
	# words of three lines or more would push its buttons over the lower edge of a low screen (a sideways phone)
	var wanted = panel.position.y
	var keep = func():
		if overlay.size.y > 0:
			# (its offsets, never `position`: that would keep the height it has at this moment)
			panel.offset_top = coach_top(wanted, panel.get_combined_minimum_size().y, overlay.size.y)
			panel.offset_bottom = panel.offset_top
	panel.resized.connect(keep)
	overlay.resized.connect(keep)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)
	var head = HBoxContainer.new()
	v.add_child(head)
	var t = ui._add_label(head, str(ui.tutorial.lesson.get("name", "")).to_upper(), 13)
	UITheme.heading(t, 13, UITheme.GOLD, 3, 700)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var n = ui.tutorial.steps().size()
	ui._add_label(head, "%d/%d" % [min(ui.tutorial.step + 1, n), n], 12, UITheme.DIM)
	if ui.tutorial.finished:
		ui._add_label(v, "Battle won!" if guided else "Lesson complete!", 15, UITheme.GOOD).custom_minimum_size.x = 300
		if guided:
			ui._add_label(v, "Press Continue on the round ring to move on.", 13, UITheme.DIM).custom_minimum_size.x = 300
			return
		var row = HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		v.add_child(row)
		var next = ui.next_lesson_id()
		if next != "":
			UITheme.primary(ui._bar_button(row, "Next lesson", ui.start_tutorial.bind(next)))
		ui._bar_button(row, "Lessons", ui.menus.show_tutorials)
		return
	if ui.tutorial.lost(ui.game) and guided:
		ui._add_label(v, "Not this time. Press Results on the round ring: a revive lets you try this battle again.", 14, UITheme.BAD).custom_minimum_size.x = 300
		return
	if ui.tutorial.lost(ui.game):
		ui._add_label(v, "Not this time. Try the lesson again?", 14, UITheme.BAD).custom_minimum_size.x = 300
		var row2 = HBoxContainer.new()
		row2.add_theme_constant_override("separation", 8)
		v.add_child(row2)
		UITheme.primary(ui._bar_button(row2, "Try again", ui.start_tutorial.bind(ui.tutorial.lesson["id"])))
		ui._bar_button(row2, "Lessons", ui.menus.show_tutorials)
		return
	var tip = ui._add_label(v, Tutorial.text_of(ui.tutorial.current(), UITheme.touch, UITheme.upright), 14)
	tip.name = "CoachText"
	tip.custom_minimum_size.x = 306
	var aim = ui.coach_target(Tutorial.point_of(ui.tutorial.current()))
	if aim != null:
		var ring = CoachRing.new()
		ring.name = "CoachPoint"
		ring.target = aim
		ring.calm = ui.effects_level() == "off" or UITheme.reduced_motion
		overlay.add_child(ring)
	var foot = HBoxContainer.new()
	foot.add_theme_constant_override("separation", 8)
	v.add_child(foot)
	if ui.tutorial.current().get("wait", "") == "continue":
		var b = ui._bar_button(foot, "Continue", ui.on_tutorial_continue)
		b.name = "CoachContinue"
		UITheme.primary(b)
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	else:
		ui._add_label(foot, "Do it to go on.", 11, UITheme.FAINT).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if guided:
		var gap = Control.new()
		gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		foot.add_child(gap)
		var sk = ui._bar_button(foot, "Skip tutorial", ui.skip_guided_tutorial)
		sk.name = "SkipTutorial"
		sk.tooltip_text = "End the guided adventure. You can play it again from Tutorial on the main menu."

# The table part a tutorial step points at (Tutorial.point_of), or null.
static func coach_top(wanted: float, tall: float, room: float) -> float:
	return maxf(0.0, minf(wanted, room - tall - 6.0))

func coach_target(point) -> Variant:
	var t = null
	match point:
		"mana":
			t = ui.mana_widgets[ui.ME]
		"ring":
			t = ui.pass_ring_widget
		"hand":
			var cards = ui.hand_widgets.filter(func(w): return is_instance_valid(w))
			return cards if not cards.is_empty() else null
		"token":
			t = ui.token_widgets[ui.ME]
		"board":
			t = ui.board_rows[ui.ME]
		"enemy_board":
			t = ui.board_rows[ui.FOE]
		"enemy_nexus":
			t = ui.nexus_widgets[ui.FOE]
	return t if is_instance_valid(t) else null
