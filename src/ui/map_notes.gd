extends RefCounted
# The notes over the adventure map (clean-up 2026-12-23): one row of small chips of one kind for everything that is
# going on along this road. Before, each feature wrote its own line (a chip for the night, a green sentence for the
# tracks, a purple one for a secret stop, a chip in the footer for the Hunter), up to four rows on an upright phone.
# A chip says it in two or three words; hover shows the whole text, a tap says it as a notice or opens its preview.
# In the order of what needs a decision first: who is after you, the light, the Dark, tracks, a secret stop.
const Bounties = preload("res://src/progression/bounties.gd")
const BountyUI = preload("res://src/ui/bounty_ui.gd")
const Heist = preload("res://src/adventure/heist.gd")
const HeistUI = preload("res://src/ui/heist_ui.gd")
const HunterUI = preload("res://src/ui/hunter_ui.gd")
const NightUI = preload("res://src/ui/night_ui.gd")
const RivalUI = preload("res://src/ui/rival_ui.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")
const GoalUI = preload("res://src/ui/goal_ui.gd")
const StatIcon = preload("res://src/ui/stat_icon.gd")

const SECRET = Color("#b98bff")
const ICON = 18.0

# Fills `row`; returns how many chips there are.
static func fill(host, row) -> int:
	var ui = host.ui
	var run = host.run()
	_chaser(host, row)
	NightUI.add_chip(host, row)
	if run.state.has("dark"):
		ui.dark_ui().add_chip(row)
	GoalUI.add_note(host, row)
	var bounty = Bounties.map_text(run)   # fresh tracks on this road, or how the hunt stands
	if bounty != "":
		note(host, row, "BountyLine", Bounties.map_short(run), bounty, BountyUI.GREEN, Paw.new())
	var hints = secrets(run)
	if not hints.is_empty():
		note(host, row, "SecretHint", "SECRET STOP" if hints.size() == 1 else "2 SECRET STOPS", host.secret_hint_line(hints), SECRET, StatIcon.make("lock", ICON, SECRET.lightened(0.2)))
	if UITheme.upright and UITheme.phone_pages:   # 600 wide: every number here counts stops, and four chips fit one row
		for c in row.get_children():
			if c is Button and (c.text.contains(" IN ") or c.text.begins_with("TRACKS")):   # (a heist's meter is no button)
				c.text = c.text.trim_suffix(" STOPS").trim_suffix(" STOP")
		if row.get_child_count() > 4:   # a fifth one: those whose picture says it already lose their word
			for c in row.get_children():
				if c is Button:
					c.text = c.text.trim_prefix("GOAL ").trim_suffix(" STOPS").trim_suffix(" STOP")
	return row.get_child_count()

# Whoever is on this road with you: the Hunter behind you or the rival ahead (never both). A heist has neither: there
# it is the alarm.
static func _chaser(host, row) -> Variant:
	if Heist.on(host.run().state):
		return HeistUI.add_meter(host, row)
	var b = HunterUI.add_chip(host, row)
	if b != null and UITheme.upright and UITheme.phone_pages:
		b.text = b.text.replace(" STOPS BEHIND", " BEHIND").replace(" BEHIND YOU", " BEHIND")   # 600 wide: all of the notes on one row
	return b if b != null else RivalUI.add_chip(host, row)

# The hints for hidden stops (at most two; a stop hidden behind another hidden stop gives none).
static func secrets(run) -> Array:
	var hints = []
	for n in run.adventure()["nodes"]:
		if run.is_hidden(n) and hints.size() < 2:
			var behind = n.get("secret", {}).get("visited", []).any(func(v): return run.node(v) != null and run.node(v).has("secret"))
			var h = run.secret_hint(n)
			if not behind and h != "" and not hints.has(h):
				hints.append(h)
	return hints

# One chip: `words` on it, `text` on hover and, on a tap, as a notice.
static func note(host, row, id: String, words: String, text: String, tone: Color, icon = null, strong = false) -> Button:
	var ui = host.ui
	var b = HunterUI.chip(host, row, id, words.to_upper(), "", text, tone, tone.lightened(0.25), strong,
		func(): ui.toasts.say(text) if ui.toasts != null else null)
	if icon != null:
		for st in ["normal", "pressed", "hover", "hover_pressed"]:
			b.get_theme_stylebox(st).content_margin_left = 14.0 + ICON
		icon.name = "NoteIcon"
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(icon)
		icon.set_anchors_preset(Control.PRESET_CENTER_LEFT)
		icon.offset_left = 9
		icon.offset_right = 9 + ICON
		icon.offset_top = -ICON / 2.0
		icon.offset_bottom = ICON / 2.0
	return b

class Paw extends Control:
	func _draw():
		BountyUI.paw(self, size / 2.0, size.x * 0.42, BountyUI.GREEN)
