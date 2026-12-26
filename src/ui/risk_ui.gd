extends RefCounted
# "Risk it for more" on screen (rules: src/adventure/risk_it.gd): the RISK IT button in the reward page's footer, the page
# it opens (who steps up on one side, what you win or lose on the other, FIGHT or KEEP MY REWARD) and the DOUBLE OR
# NOTHING chip and result line of the battle itself. RewardScreens.show_reward opens the page while host.risking.
# `host` is the AdventureScreens, `ui` the running main.gd. The two glass sides are the recruit page's (its helpers).
const Host = preload("res://src/ui/adventure_screens.gd")
const Recruits = preload("res://src/adventure/recruits.gd")
const RiskIt = preload("res://src/adventure/risk_it.gd")
const Sides = preload("res://src/ui/recruit_screen.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")
const AdventureFeel = preload("res://src/ui/adventure_feel.gd")
const RewardFeel = preload("res://src/ui/reward_feel.gd")

const WIN = Color("#8fe0a8")
const LOSE = Color("#ff8a7a")
const FACE = 84.0            # the foe's round picture
const PRIZE = 54.0           # a round picture of one of the choices at stake
const PRIZE_PC = 92.0        # ... with room for its name under it
const STAKE_GAP = 8.0
const KINDS = {"card": "card", "power": "power", "item": "item", "upgrade": "upgrade", "relic": "relic", "champion": "support champion"}

var ui
var host:
	get: return ui.adventure_ui
var kit

func _init(screens):
	ui = screens.ui
	kit = Sides.new(screens)

# ---------- the button on the reward page ----------
static func button(host_, row) -> Variant:
	var run = host_.run()
	if not RiskIt.can(run):
		return null
	var b = UITheme.pick(host_.ui._add_button(row, "RISK IT", func():
		host_.ui.sfx("click")
		host_.risking = true
		host_.show_reward()))
	b.name = "RiskIt"
	b.add_theme_color_override("font_color", RiskIt.COLOR)
	b.custom_minimum_size = Vector2(150, 56 if UITheme.phone_pages else 48)
	b.tooltip_text = "Put this reward on the line against a tougher foe: win and it is doubled, lose and it is gone. %s." % left_text(run)
	return b

static func left_text(run) -> String:
	var n = RiskIt.left(run)
	return "Your last risk on this road" if n == 1 else "%d risks left on this road" % n

# "DOUBLED: 1 OF 2" for a reward a risk doubled ("" for any other).
static func doubled_text(offer) -> String:
	return "Doubled: %d of 2" % int(offer["doubled"]) if offer.has("doubled") else ""

# ---------- the page ----------
func show():
	var run = host.run()
	var offer = run.state["offer"]
	var stop = RiskIt.foe_stop(run)
	var phone = UITheme.phone_pages
	var upright = phone and UITheme.upright
	var side_phone = phone and not upright
	var page = host._layout("Risk it for more", true)[0]
	var above = Control.new()
	above.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(above)
	if not side_phone:
		var big = ui._add_label(page, "DOUBLE OR NOTHING", 22 if phone else 30)
		big.name = "RiskTitle"
		UITheme.heading(big, 22 if phone else 30, RiskIt.COLOR, 2 if upright else 6, 700)
		big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var head = ui._add_label(page, "Fight %s for your reward, right now. %s." % [stop["name"], left_text(run)], 14 if phone else 17, ui.PROMPT_COLOR)
	head.name = "RiskPrompt"
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var room = host.reward_room()
	room.y += 20.0 if side_phone else -Sides.PC_TITLE_ROOM
	var sides = VBoxContainer.new() if upright else HBoxContainer.new()
	sides.name = "RiskSides"
	sides.alignment = BoxContainer.ALIGNMENT_CENTER
	sides.add_theme_constant_override("separation", int(Sides.GAP))
	page.add_child(sides)
	kit.grow = 1.0 if phone else clamp(min(room.y / Sides.SIDE_MAX_H, (room.x - Sides.GAP) / (Sides.PANEL_MAX_W * 2.0)), 1.0, Sides.GROW_MAX)
	var side = Vector2(min(Sides.PANEL_MAX_W * kit.grow, room.x if upright else (room.x - Sides.GAP) / 2.0), min((room.y - Sides.GAP) / 2.0, 440.0) if upright else min(room.y, Sides.SIDE_MAX_H * kit.grow)).floor()
	_foe_side(sides, stop, side)
	_stake_side(sides, offer, side)
	var row = HBoxContainer.new()
	row.name = "RiskButtons"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	host.page_footer().add_child(row)
	var size = Vector2(min(240.0, (room.x - 16.0) / 2.0) if upright else 260.0, 56 if phone else 48)
	var fight = UITheme.primary(ui._add_button(row, "FIGHT FOR IT", _fight))
	fight.name = "RiskFight"
	fight.custom_minimum_size = size
	var keep = ui._add_button(row, "KEEP MY REWARD", _keep)
	keep.name = "RiskKeep"
	keep.custom_minimum_size = size
	keep.tooltip_text = "Back to your reward. Nothing is lost"
	var below = Control.new()
	below.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(below)
	ui.render_count += 1

# Who steps up: face, name, words, and every power it brings.
func _foe_side(parent, stop, side: Vector2):
	var db = host.db()
	var run = host.run()
	var parts = kit._panel(parent, "FoeSide", "WHO STEPS UP", RiskIt.COLOR, side)
	var inner = parts[1]
	var scroll = ScrollContainer.new()   # (a foe on a Nightmare can bring five powers)
	scroll.name = "FoeScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = inner
	parts[0].add_child(scroll)
	var col = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 12)
	scroll.add_child(col)
	var brief = AdventureFeel.enemy_brief(run, db, stop)
	var top = HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	col.add_child(top)
	var face = FACE * kit.grow
	var who = AdventureFeel.enemy_face(db, stop)
	if who == "":
		who = Recruits.captain(db, stop["enemy"])   # (an elite leads its own best unit)
	var disc = AdventureFeel.PowerIcon.new().setup(db.art_file(who), RiskIt.COLOR, face)
	disc.name = "FoeFace"
	top.add_child(disc)
	kit._words(top, str(stop["name"]), brief["style_name"], RiskIt.COLOR, str(stop["description"]), Vector2(inner.x - face - 30.0, face + 16.0))
	for p in brief["powers"]:
		col.add_child(AdventureFeel.power_row(p))

# What you win and what you lose.
func _stake_side(parent, offer, side: Vector2):
	var run = host.run()
	var parts = kit._panel(parent, "StakeSide", "WHAT IS AT STAKE", UITheme.GOLD_BRIGHT, side)
	var inner = parts[1]
	var col = VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", int(STAKE_GAP * kit.grow))
	col.custom_minimum_size = inner
	parts[0].add_child(col)
	var prizes = HBoxContainer.new()
	prizes.name = "RiskPrizes"
	prizes.alignment = BoxContainer.ALIGNMENT_CENTER
	var named = not UITheme.phone_pages
	prizes.add_theme_constant_override("separation", 20 if named else 12)
	col.add_child(prizes)
	for o in offer["options"]:
		var what = prize(host.db(), offer["kind"], o)
		var tint = RewardFeel.RARITY_COLORS.get(str(host._rewards_part().reward_rarity(offer["kind"], o)), RewardFeel.RARITY_COLORS["common"])
		var disc = AdventureFeel.PowerIcon.new().setup(what[1], tint, (PRIZE_PC if named else PRIZE) * kit.grow)
		if not named:
			prizes.add_child(disc)
			continue
		var one = VBoxContainer.new()
		prizes.add_child(one)
		disc.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		one.add_child(disc)
		kit._note(one, what[0], tint.lightened(0.3), (PRIZE_PC + 40.0) * kit.grow).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_terms(col, "WIN", WIN, win_lines(offer), inner.x)
	_terms(col, "LOSE", LOSE, lose_lines(run, offer), inner.x)

# [name, picture] of one choice of the reward.
static func prize(db, kind, option) -> Array:
	if kind in ["item", "upgrade"]:
		return [str(db.items.get(option["item"], {}).get("name", "")), Host.ArtFolder.find("items", str(option["item"]))]
	if kind == "champion":
		var card = str(db.champions.get(option, {}).get("card", ""))
		return [str(db.cards.get(card, {}).get("name", "")), db.art_file(card)]
	if kind == "card":
		return [str(db.cards.get(db.base_of(option), {}).get("name", "")), db.art_file(db.base_of(option))]
	var src = db.ability_source(option)
	return [str(src.get("name", "")) if src != null else "", Host.ArtFolder.find("relics" if db.relics.has(option) else "powers", str(option))]

static func win_lines(offer) -> Array:
	var out = ["You choose this reward, and then from a second %s reward." % KINDS.get(offer["kind"], "")]
	if int(offer.get("gold_won", 0)) > 0:
		out.append("The %d gold of this win is paid again." % int(offer["gold_won"]))
	return out

static func lose_lines(run, offer) -> Array:
	var now = int(run.state["nexus"])
	var out = ["No reward%s." % (", and its %d gold is gone too" % min(int(offer["gold_won"]), int(run.state["gold"])) if int(offer.get("gold_won", 0)) > 0 else ""),
		"Your Nexus drops from %d to %d." % [now, RiskIt.after_loss(now)],
		"The adventure goes on, and no revive is used."]
	return out

func _terms(parent, word, colour, lines, width):
	var box = PanelContainer.new()
	box.name = "Risk" + word.capitalize()
	var look = StyleBoxFlat.new()
	look.bg_color = Color(colour, 0.07)
	look.border_color = Color(colour, 0.35)
	look.border_width_left = 3
	look.set_corner_radius_all(6)
	look.corner_detail = 1
	look.set_content_margin_all(10)
	box.add_theme_stylebox_override("panel", look)
	box.custom_minimum_size.x = width
	parent.add_child(box)
	var col = VBoxContainer.new()
	col.add_theme_constant_override("separation", 3)
	box.add_child(col)
	UITheme.heading(ui._add_label(col, "IF YOU " + word, kit._pt(14)), kit._pt(14), colour, 1, 700)
	for l in lines:
		kit._note(col, l, UITheme.TEXT, width - 26.0)

func _fight():
	host.risking = false
	if RiskIt.take(host.run()):
		ui.sfx("attack")
		ui.save_run()
	ui.show_run()

func _keep():
	ui.sfx("click")
	host.risking = false
	host.show_reward()

# ---------- in battle ----------
# The chip in the battle bar.
static func chip_text(run) -> String:
	var offer = run.state["risk"].get("fight", {}).get("offer", {})
	return "Double or nothing: your %s reward is at stake.\nWin: it is doubled. Lose: it is gone and your Nexus drops to half of the %d you came with, but the adventure goes on.\nBoth sides started with %d more mana." % [KINDS.get(str(offer.get("kind", "")), ""), int(run.state["nexus"]), RiskIt.GEMS]

# What the result screen says under VICTORY or DEFEAT.
static func result_line(won: bool) -> String:
	return "The risk paid off: your reward is doubled." if won else "The reward is lost. The adventure goes on."
