extends Control
# Placeholder-art UI. It reads engine state and sends actions; it never changes state itself.
const CardDB = preload("res://src/engine/card_db.gd")
const Combat = preload("res://src/engine/combat.gd")
const PowerFantasy = preload("res://src/engine/power_fantasy.gd")
const PowerDials = preload("res://src/engine/power_dials.gd")
const DialText = preload("res://src/ui/dial_text.gd")
const AIPlayer = preload("res://src/ai/ai_player.gd")
const SaveSystem = preload("res://src/save/save_system.gd")
const UserDirMigration = preload("res://src/save/user_dir_migration.gd")
const CardView = preload("res://src/ui/card_view.gd")
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const Journeys = preload("res://src/progression/journeys.gd")
const AdventureScreens = preload("res://src/ui/adventure_screens.gd")
const Progression = preload("res://src/progression/progression.gd")
const Goals = preload("res://src/progression/goals.gd")
const Vault = preload("res://src/progression/vault.gd")
const Modes = preload("res://src/adventure/modes.gd")
const RunExtras = preload("res://src/adventure/run_extras.gd")
const Ascent = preload("res://src/adventure/ascent.gd")
const MenuScreens = preload("res://src/ui/menu_screens.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")
const CardWeight = preload("res://src/ui/card_weight.gd")
const Starfield = preload("res://src/ui/starfield.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")
const CardZoom = preload("res://src/ui/card_zoom.gd")
const RefPeek = preload("res://src/ui/ref_peek.gd")
const CardForms = preload("res://src/content/card_forms.gd")
const CardRefs = preload("res://src/ui/card_refs.gd")
const ItemIcons = preload("res://src/ui/item_icons.gd")
const BoardHistory = preload("res://src/ui/board_history.gd")
const SeededCards = preload("res://src/content/seeded_cards.gd")
const PlaystyleCounters = preload("res://src/content/playstyle_counters.gd")
const DeckViewer = preload("res://src/ui/deck_viewer.gd")
const CardShine = preload("res://src/ui/card_shine.gd")
const PetSprites = preload("res://src/ui/pet_sprites.gd")
const CardText = preload("res://src/ui/card_text.gd")
const KeyBindings = preload("res://src/ui/key_bindings.gd")
const ArtFolder = preload("res://src/content/art_folder.gd")
const HudWidgets = preload("res://src/ui/hud_widgets.gd")
const BossLines = preload("res://src/content/boss_lines.gd")
const SpeechBubble = preload("res://src/ui/speech_bubble.gd")
const ChampionLines = preload("res://src/content/champion_lines.gd")
const PackManager = preload("res://src/packs/pack_manager.gd")
const ContentCache = preload("res://src/content/content_cache.gd")
const Sound = preload("res://src/ui/sound.gd")
const MusicPlayer = preload("res://src/ui/music_player.gd")
const MusicLibrary = preload("res://src/content/music_library.gd")
const Tutorial = preload("res://src/tutorial/tutorial.gd")
const PageTour = preload("res://src/ui/page_tour.gd")
const MatchHistory = preload("res://src/progression/match_history.gd")
const RunHistory = preload("res://src/progression/run_history.gd")
const RunRecap = preload("res://src/progression/run_recap.gd")
const Cosmetics = preload("res://src/progression/cosmetics.gd")
const UndoGuard = preload("res://src/ui/undo_guard.gd")
const PassRing = preload("res://src/ui/pass_ring.gd")
const BattleMenu = preload("res://src/ui/battle_menu.gd")
const ConfirmPanel = preload("res://src/ui/confirm_panel.gd")
const TableSurface = preload("res://src/ui/table_surface.gd")
const FrameAccents = preload("res://src/ui/frame_accents.gd")   # faction card borders (The Void War)
const SpotMarks = preload("res://src/ui/spot_marks.gd")   # Spots/Rugs on board positions (The Forgotten One)
const StackView = preload("res://src/ui/stack_view.gd")
const AnswerWindow = preload("res://src/ui/answer_window.gd")
const TableMoments = preload("res://src/ui/table_moments.gd")
const Motion = preload("res://src/ui/astral_motion.gd")
const MULLIGAN_DIM = Color(1, 1, 1, 0.38)
var mulligan_shown = -1   # battle_serial whose opening hand has risen in (once per battle)
const BattleFx = preload("res://src/ui/battle_fx.gd")
const MenuFx = preload("res://src/ui/menu_fx.gd")
const BattleJuice = preload("res://src/ui/battle_juice.gd")
const ChampionTracker = preload("res://src/ui/champion_tracker.gd")
const KeywordFx = preload("res://src/ui/keyword_fx.gd")
const SettingsModel = preload("res://src/ui/settings_model.gd")
const HandPeek = preload("res://src/ui/hand_peek.gd")
const DeckStack = preload("res://src/ui/deck_stack.gd")
const BattleSounds = preload("res://src/ui/battle_sounds.gd")
const SoundMap = preload("res://src/ui/sound_map.gd")
const GirlfriendMode = preload("res://src/progression/girlfriend_mode.gd")
const EnemyIntent = preload("res://src/ui/enemy_intent.gd")
const Puzzles = preload("res://src/content/puzzles.gd")
const Cheerleader = preload("res://src/ui/cheerleader.gd")
const Pets = preload("res://src/progression/pets.gd")
const BattlePet = preload("res://src/ui/battle_pet.gd")
const TouchInput = preload("res://src/ui/touch_input.gd")
const AimLayer = preload("res://src/ui/aim_layer.gd")
const CombatPreview = preload("res://src/ui/combat_preview.gd")
# Screens most visits never open are loaded the first time they are (load(), not preload), so their code is not
# read and compiled at start-up: see "Start-up" in PROGRESS.md.
const STUDIO_SCREEN = "res://src/ui/studio_screen.gd"
const SANDBOX_SCREEN = "res://src/ui/sandbox_screen.gd"
const PACKS_SCREEN = "res://src/ui/packs_screen.gd"
const CARDS_SCREEN = "res://src/ui/cards_screen.gd"
const SMOKE_TEST = "res://src/build/smoke_test.gd"
const SMOKE_TEST_ARG = "--smoke-test"   # SmokeTest.ARG (a test keeps them equal)
const Backgrounds = preload("res://src/content/backgrounds.gd")
const Backdrop = preload("res://src/ui/backdrop.gd")
const CentreLine = preload("res://src/ui/centre_line.gd")
const BattleTable = preload("res://src/ui/battle_table.gd")
const RegionIcon = preload("res://src/ui/region_icon.gd")
const XpResults = preload("res://src/ui/xp_results.gd")
const ArtPack = preload("res://src/content/art_pack.gd")
const MusicPack = preload("res://src/content/music_pack.gd")
const ArtDownload = preload("res://src/ui/art_download.gd")
const PcArt = preload("res://src/content/pc_art.gd")
const PcArtDownload = preload("res://src/ui/pc_art_download.gd")
const Updater = preload("res://src/update/updater.gd")
const UpdateService = preload("res://src/update/update_service.gd")
const PrestigeBadge = preload("res://src/ui/prestige_badge.gd")
const Seasons = preload("res://src/adventure/seasons.gd")
const RunCode = preload("res://src/adventure/run_code.gd")
const LEFT_W = 160
const RIGHT_W = 220
const TOOLS_W = 300
var PROFILE = "default"      # "sandbox" while the sandbox profile is in use
const VERSION = "2.6.5"
var step_delay = 0.4
var ME = 0     # the side this screen shows at the bottom (swaps in hotseat sandbox battles)
var FOE = 1
const CARD_WIDTH = 140
const TEXT_COLOR = Color(0.92, 0.90, 0.95)
const DIM_COLOR = Color(0.62, 0.58, 0.72)
const PROMPT_COLOR = Color("#e2b85a")

var db
var game
var ai
var saves
var profile
var save_root = "user://profiles"  # tests point this elsewhere
var screen_root
var screen = "menu":
	set(v):
		var was = screen
		screen = v
		if PC_CANVAS.has(was) != PC_CANVAS.has(v) or (was == "combat") != (v == "combat"):
			_screen_changing = true
			fit_canvas()   # the phone layout: battles and making tools on the 800 canvas, pages on the bigger phone one
			_screen_changing = false
var _screen_changing = false   # fit_canvas runs for a new screen, which is about to be drawn anyway
var map_zoom = 1.0   # the adventure map's zoom (MapPan), kept from stop to stop while the game runs
var map_last = {}    # {"key": adventure and seed, "offset": where the map was}: the next map glides on from there
var encounter_id = ""
var seed_used = 0
var selected_hand = -1
var picked_targets = []   # targets already chosen for selected_hand when it picks more than one
var replace_for = {}   # full board: {"hand": i, "uid": chosen ally or -1 while picking}
var selected_unit = -1
var mulligan_pick = []
var attack_group = {}   # attacker uid -> challenged uid or -1
var blocks = {}         # attacker uid -> blocker uid
var recorded = false
var message = ""
var inspect_text = "Hover over any card to see its details."
var inspect_label
var render_count = 0    # increases only when a screen finishes drawing
var run = null          # AdventureRun while an adventure is active
var adventure_ui
var battle_name = ""
var progression
var goals          # legend level, quests, challenges and achievements
var modes          # random maps, daily/weekly maps, boss rush, endless
var menus
var studio = null
var background
var show_log = false
var board_history_open = false   # the History panel in battle (board_history.gd)
var deck_view_open = false   # the deck and discard panel in battle (deck_viewer.gd; tap a deck pile)
var deck_view_tab = "draw"   # its open tab: draw, discard or enemy
var board_log = []         # what happened on the board this battle, oldest first (BoardHistory.entries; UI only)
var board_game = null      # the Combat board_log was recorded from
var board_seen = 0         # game.fx entries already recorded
var board_before = {}      # BattleFx.snapshot at the last record
var ai_enabled = true      # false: you play both sides (sandbox hotseat)
var sandbox_ui = null
var packs = null
var packs_ui = null
var cards_ui = null
var sound = null         # Sound node: effects (and the generated pad when no music files are loaded)
var music = null         # MusicPlayer node: the music tracks, crossfaded between screens
var music_lib = null     # MusicLibrary over the loaded music content
var battle_serial = 0    # counts battles started, so each battle (and its stinger) is a new music moment
var _music_queued = false
var backdrop = null       # Backdrop node: the painted picture over the starfield (src/ui/backdrop.gd)
var backgrounds = null    # Backgrounds: which picture suits each screen, adventure and region
var _backdrop_queued = false
var log_seen = 0         # battle log lines already turned into sounds
var over_sounded = false
var tutorial = null      # Tutorial in progress (set by start_config when the battle is a lesson)
var page_tour = null     # PageTour (src/ui/page_tour.gd): a menu page's tour; page_tours() makes it
var intro = {}           # {names, decks}: a "vs" splash shown once when a local battle starts
var history = null       # MatchHistory of the current profile
var run_history = null   # RunHistory of the current profile (finished and abandoned adventure runs)
var watching = false     # true while a battle from the match history is being played back
var surge_off = false    # the battle bar's SURGE chip turned off: your Surge cards are played without their extra cost
var skip_pending = false # Skip: the paced enemy moves run at once until it is your move
var show_tools = false
var show_state = false
var replay_queue = []
var inspect_panel = null
# Base content only; the studio edits on top of this. Built the first time something asks for it (the studio),
# so start-up and every content reload read the base pack once instead of twice.
var _base_db = null
var base_db:
	get:
		if _base_db == null and db != null:
			_base_db = CardDB.new()
			_base_db.load_pack("res://content/base")
		return _base_db
	set(value):
		_base_db = value
var packs_root = "user://packs"   # tests point this elsewhere
var bundled_packs_root = "res://content/packs"   # packs that ship with the game (read-only, can be disabled)
var content_problems = []
var battle_config = {}    # last battle started outside an adventure, for "Play again"
var battle_effect = ""    # the enemy effect of the adventure stop being fought ("" outside adventures)
var battle_trial = ""     # the battle trial taken for this stop (AdventureRun.trial_for), "" when none
var battle_boss = ""      # the boss's name when this battle is a boss stop: it talks in a speech bubble (BossLines)
var boss_region = ""      # its adventure's region, for bosses without lines of their own
var boss_said = {}        # moments (intro/phase/defeat/win) already said this battle
var boss_bubble = {}      # the line on screen: {text, until (msec), new}
var intro_node = null     # the VS intro while it plays (a boss waits for it to leave before it speaks)
const BUBBLE_MS = 4500
var hero_bubble = {}      # your champion's line on screen (played, levelled up): {text, until, new, who}
var hero_game = null      # the battle hero_fx_seen counts in
var hero_fx_seen = 0

var touch_input = null   # TouchInput: long-press, drag-scroll and the back gesture on touch screens
var art_download = null  # ArtDownload: the phone card art download (src/content/art_pack.gd), made on first use
var art_offer_hidden = false   # "Later" on the main menu's card art panel (until the next start)
var music_download = null   # ArtDownload for the phone music (src/content/music_pack.gd), made on first use
var music_offer_hidden = false   # "Later" on the main menu's music panel (until the next start)
var card_zoom = null     # the full card view when open (card_zoom.gd; right-click or hold-and-let-go on any card)
var ref_peek = null      # the cards and keywords a hovered power, relic, item or Mark names (ref_peek.gd)
var run_viewer = null    # everything in the run with pictures (run_viewer.gd; VIEW ALL in the run panel)
var updater = null       # UpdateService (src/update/update_service.gd): in-game updates, only in the real game
var update_offer_hidden = false   # "Later" on the main menu's update panel (until the next start)

func _ready():
	# An update being installed: this is the NEW exe, started from <game folder>/_update/new by the old one
	# (src/update/updater.gd). It moves its files into place, starts the game again and quits; nothing else loads.
	if Updater.apply_wanted():
		get_tree().quit(Updater.run_apply(OS.get_cmdline_user_args(), VERSION))
		return
	# Saves from before the rename to Realmsworn live in the old folder: copy them over once
	# (only for the real save folders; tests point save_root/packs_root elsewhere).
	if save_root == "user://profiles" and packs_root == "user://packs":
		UserDirMigration.migrate(UserDirMigration.old_dir(), OS.get_user_data_dir())
		PcArt.drop_download()   # PC builds with the pictures inside let go of an older version's art download
		ArtPack.mount_installed()   # phones: the card art pack downloaded beside the APK
		MusicPack.mount_installed()   # and the music pack (before the music library is made)
	UITheme.touch = TouchInput.is_touch()
	theme = UITheme.build()
	# Realmsworn 2.0: switches and drop-down lists anywhere in the game make astralab-style sounds
	if is_inside_tree():
		get_tree().node_added.connect(_sound_control)
	touch_input = TouchInput.new()
	touch_input.card_view_at = zoom_at
	touch_input.tap_up = func(): if screen != "combat": _hide_inspect()
	add_child(touch_input)
	ref_peek = RefPeek.new(self)
	add_child(ref_peek)
	touch_input.ref_peek = ref_peek.long_press
	sound = Sound.new()
	add_child(sound)
	music = MusicPlayer.new()
	add_child(music)
	music.stinger_ended.connect(func(_key): _queue_music())
	var bg = Starfield.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	background = bg
	backgrounds = Backgrounds.new()
	backdrop = Backdrop.new()
	backdrop.behind = bg   # hidden while a painting covers it (no need to draw the sky under it)
	add_child(backdrop)
	var margin = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for edge in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(edge, 14)
	add_child(margin)
	screen_root = margin
	if reload_content() == null:
		_add_label(screen_root, "Content errors: " + str(db.errors))
		if _smoke_test_wanted():
			_smoke_test.call_deferred()
		return
	saves = SaveSystem.new(save_root)
	profile = saves.load_profile(PROFILE)
	if profile == null:
		profile = saves.new_profile(PROFILE)
	saves.save(PROFILE, profile)
	progression = Progression.new(db, profile)
	progression.convert_old_duplicates()   # old saves kept extra relic copies
	progression.move_signatures_to_slot()   # the signature relic has its own slot now
	goals = Goals.new(db, profile, progression)
	goals.refresh(local_now())
	modes = Modes.new(db, profile)
	history = MatchHistory.new(saves, PROFILE)
	run_history = RunHistory.new(saves, PROFILE)
	apply_settings()
	# once more when the tree knows its current scene (owns_window): full screen and the screen-shape fit
	_apply_window.call_deferred(profile.get("settings", {}))
	adventure_ui = AdventureScreens.new(self)
	menus = MenuScreens.new(self)
	show_menu()
	_start_updater()
	if _smoke_test_wanted():
		_smoke_test.call_deferred()

# ---------- card art downloads: phones (src/content/art_pack.gd), Windows zip builds (src/content/pc_art.gd) ----------
# The card art the main menu offers: the phone pack, or the PC picture download.
func art_pack():
	return PcArt if PcArt.split() else ArtPack

func start_art_download() -> bool:
	_make_art_download()
	return art_download.start()

func _make_art_download():
	if art_download == null:
		art_download = PcArtDownload.new() if PcArt.split() else ArtDownload.new()
		add_child(art_download)
		art_download.finished.connect(_on_art_installed)

func install_art_file(path) -> Dictionary:
	if PcArt.split():   # the art zip: unpacked on a thread, the menu shows its progress
		_make_art_download()
		var ok = art_download.install_file(path)
		if screen == "menu":
			show_menu()
		return {"ok": ok, "error": "" if ok else "The card art is already downloading."}
	var done = ArtPack.install(path)
	_on_art_installed(done["ok"], ArtDownload.installed_text(ArtPack) if done["ok"] else str(done["error"]))
	return done

# ---------- phone music (src/content/music_pack.gd) ----------
func start_music_download() -> bool:
	if music_download == null:
		music_download = ArtDownload.new()
		music_download.pack = MusicPack
		add_child(music_download)
		music_download.finished.connect(_on_music_installed)
	return music_download.start()

func install_music_file(path) -> Dictionary:
	var done = MusicPack.install(path)
	_on_music_installed(done["ok"], ArtDownload.installed_text(MusicPack) if done["ok"] else str(done["error"]))
	return done

func _on_music_installed(ok, text):
	if ok and music != null:
		music.current_key = ""   # ask again: the region and battle music is here now
		update_music()
	message = text
	if screen == "menu":
		show_menu()

func _on_art_installed(ok, text):
	if ok or PcArt.split():   # a PC download that stopped half way still brought pictures
		CardWidget.clear_art_cache()
		CardWidget._stamps.clear()
	message = text
	if screen == "menu":
		show_menu()
# In-game updates (src/update/): only for the real game (tests and tools keep their own save folders, and builds run
# from the editor never install anything). The start-up check is skipped offline without a word.
func _start_updater():
	if save_root != "user://profiles" or _smoke_test_wanted() or DisplayServer.get_name() == "headless":
		return
	var before = str(Updater.load_state().get("seen_version", ""))   # the version that ran last (startup() moves it on)
	updater = UpdateService.new(VERSION)
	add_child(updater)
	updater.changed.connect(func():
		if screen == "menu" or screen == "settings":
			menus.refresh_update_box())
	updater.startup(SettingsModel.value(profile.get("settings", {}), "update_check"))
	# keep the saved picture thumbnails within their disk budget (CardWidget.trim_thumbs), away from the main thread
	var thumb_mb = CardWidget.PHONE_THUMB_MB if TouchInput.is_phone() else CardWidget.PC_THUMB_MB
	WorkerThreadPool.add_task(func(): CardWidget.trim_thumbs(thumb_mb))
	var started = false
	if _auto_music_download(MusicPack.status(), MusicPack.auto_update(), before, VERSION) and start_music_download():
		started = true
	# PC card art: pictures already there (an older version's zip, or an update that brought new ones) are brought
	# in step by themselves; usually only a few changed pictures download. A fresh install is offered it on the menu.
	if PcArt.split() and PcArt.status() in ["unchecked", "outdated"] and start_art_download():
		started = true
	if started and screen == "menu":
		show_menu()   # the notice column shows the download's progress

# PC (2026-12-08): the music and sounds pack is fetched without asking when an update made the installed one
# outdated, or when the player comes from an older version, which had all the audio inside (the first version with
# the pack). A fresh install is only offered it on the main menu.
static func _auto_music_download(status, auto, last_version, version) -> bool:
	if not auto:
		return false
	if status == "outdated":
		return true
	return status == "missing" and last_version != "" and Updater.compare_versions(last_version, version) < 0

# Exported-build check: `Realmsworn.exe --headless -- --smoke-test` (src/build/smoke_test.gd).
func _smoke_test():
	get_tree().quit(load(SMOKE_TEST).new().run(self))

static func _smoke_test_wanted():
	return Array(OS.get_cmdline_user_args()).has(SMOKE_TEST_ARG)

func set_mood(mood):
	if background != null:
		background.set_mood(mood)
	if backdrop != null:
		backdrop.set_mood(mood)

# ---------- content ----------
# Rebuilds the card database from the base pack plus the player's own pack. Entries that fail
# validation are left out and reported. Returns the problem list, or null if base content is broken.
func reload_content() -> Variant:
	var fresh = CardDB.new()
	packs = PackManager.new(packs_root, bundled_packs_root)
	# base content and the bundled packs come from user://content_cache when nothing changed (src/content/content_cache.gd)
	var head = ContentCache.load_base(fresh, packs)
	if not head["ok"]:
		db = fresh
		return null
	content_problems = packs.load_into(fresh, head["packs"], head["problems"])
	if ContentCache.last == "hit" or ContentCache.last == "miss":
		fresh.content_key = ContentCache.last_key + "-" + ContentCache.pack_signature(packs, packs.load_order().slice(head["packs"]))
	db = fresh
	_base_db = null
	CardWidget.keyword_names = _all_keyword_names()
	KeywordFx.learn(db.keywords)
	music_lib = MusicLibrary.new(db)
	if music != null:
		music.library = music_lib
	if progression != null:
		progression.db = db
	if goals != null:
		goals.db = db
		goals.invalidate()
	if modes != null:
		modes.db = db
	if studio != null:
		studio.model.db = base_db
	return content_problems

func _all_keyword_names():
	var out = []
	for id in db.keywords:
		out.append(str(db.keywords[id].get("name", "")))
	return out

func show_studio():
	if studio == null:
		studio = load(STUDIO_SCREEN).new(self)
	studio.show()

# From the home menu: the first visit opens on the CONTENT tab (astralab's workshop home), later visits where you left off.
func open_studio():
	if studio == null:
		studio = load(STUDIO_SCREEN).new(self)
		studio.kind = "overview"
	studio.show()

# ---------- menu ----------
func show_menu():
	menus.show_menu()

# ---------- adventure flow ----------
# `who` is a champion id (normal play) or a deck id (tests and sandbox).
# `second`: a partner champion (duo, src/adventure/run_extras.gd); `curses`: curse ids picked for this run.
func start_adventure(adventure_id, who, seed_value = -1, second = "", curses = [], prestige = 0):
	if seed_value < 0:
		seed_value = int(Time.get_unix_time_from_system()) & 0x7fffffff
	if run_in_progress_stop():
		return
	if db.champions.has(who) and not progression.is_unlocked(who):
		message = progression.why_locked(who)
		menus.show_adventures()
		return
	if progression.why_adventure_locked(adventure_id) != "":
		message = progression.why_adventure_locked(adventure_id)
		menus.show_adventures()
		return
	if db.champions.has(who) and not db.adventure_champions(db.adventures[adventure_id]).has(who):
		message = "That champion can't take this adventure."
		menus.show_adventures()
		return
	var why_partner = _why_not_partner(who, second)
	if why_partner != "":
		message = why_partner
		menus.show_adventures()
		return
	if int(prestige) > 0 and (not db.champions.has(who) or progression.why_no_prestige_run(who, prestige) != ""):
		message = progression.why_no_prestige_run(who, prestige) if db.champions.has(who) else "Prestige adventures need a champion."
		menus.show_adventures()
		return
	run = AdventureRun.new(db)
	run.offer_style = power_offer_style()
	run.set_girlfriend(girlfriend_on())
	run.set_power_dials(power_dials())   # run-level power dial levers follow the settings
	if db.champions.has(who):
		var extras = _run_extras(second, curses, true)
		if int(prestige) > 0:
			extras["prestige"] = int(prestige)   # prestige adventure tier (src/progression/prestige.gd)
		run.start(adventure_id, who, seed_value, pet_bonus(progression.start_bonuses(who), who), progression.equipped_relics(who), "", extras)
		if pending_code.is_empty():
			run.offer_comeback(progression.take_comeback(who))   # a free power choice after an early loss
			if season_on():
				Seasons.apply(run, Seasons.current(db, local_now()))   # the two-week rule season (src/adventure/seasons.gd)
		else:
			Seasons.apply(run, pending_code.get("season", {}))   # a shared run keeps the sharer's season (and skips the comeback roll)
	else:
		run.start(adventure_id, who, seed_value)
	run.set_stories(stories_on() if pending_code.is_empty() else bool(pending_code.get("stories", false)))   # story events (src/adventure/stories.gd); a shared run keeps the sharer's
	_pay_curses()
	_stamp_run_code()
	profile["adventures"]["started"] += 1
	run.state["item_scope"] = str(progression.economy().get("item_scope", "all_copies"))   # items on one card or every copy
	run.state["revive_full"] = bool(progression.economy().get("revive_full_health", false))
	run.state["treasury"] = progression.treasury()   # treasures you own: boss rewards offer new ones first
	saves.save(PROFILE, profile)
	save_run()
	show_run()

# ---------- shareable run codes (src/adventure/run_code.gd) ----------
var pending_code = {}   # the code being started (RunCode.read), only while start_adventure/start_mode run
var copied_code = ""    # the last code a COPY button copied (tests and headless runs have no clipboard)
var run_code_panel = null

# The box where a friend's code is typed or pasted (src/ui/run_code_panel.gd).
func open_run_code(text = ""):
	if run_code_panel == null:
		run_code_panel = load("res://src/ui/run_code_panel.gd").new(self)
	run_code_panel.open(text)

# The code of the run that just started, kept on the run (the run panel and the end page show it).
func _stamp_run_code():
	if run == null:
		return
	var code = RunCode.for_run(db, run.state, RunCode.setup_of(db, profile.get("settings", {})))
	if code != "":
		run.state["share_code"] = code
	if not pending_code.is_empty():
		run.state["from_code"] = str(pending_code.get("code", ""))

func run_code_setup() -> Dictionary:
	return RunCode.setup_of(db, profile.get("settings", {}))

# A typed or pasted code read against what this game has loaded and this profile has unlocked:
# {"info": RunCode.read result, "why": "" when it can start now, else the reason}.
func check_run_code(text) -> Dictionary:
	var info = RunCode.read(db, text)
	if info["error"] != "":
		return {"info": info, "why": info["error"]}
	return {"info": info, "why": _why_not_code(info)}

func _why_not_code(info) -> String:
	var who = info["champion"]
	if saves.load_run(PROFILE) != null:
		return "Finish or abandon your current adventure first."
	if not progression.is_unlocked(who):
		return "%s: %s" % [db.champions[who]["name"], progression.why_locked(who)]
	var why = _why_not_partner(who, info["second"])
	if why != "":
		return why
	if info["kind"] == "mode":
		why = modes.why_locked(info["id"], local_now())
		if why == "" and db.modes[info["id"]].get("kind", "") == "double" and info["second"] == "":
			why = "Choose two different champions."
	else:
		why = progression.why_adventure_locked(info["id"])
		if why == "" and not db.adventure_champions(db.adventures[info["id"]]).has(who):
			why = "That champion can't take this adventure."
	if why != "":
		return why
	why = progression.why_no_prestige_run(who, info["prestige"])
	if why != "":
		return why
	var parts = Ascent.split(db, info["curses"])
	if RunExtras.valid_curses(db, parts[1], int(profile.get("adventures", {}).get("won", 0))).size() != parts[1].size():
		return "This run took curses you haven't unlocked yet. Win more adventures to unlock them."
	if info["kind"] != "mode" and Ascent.why_not(db, profile, parts[0]) != "":
		return Ascent.why_not(db, profile, parts[0])
	return ""

# Starts the run a code describes. false (with `message` set) when it can't start.
func start_from_code(text) -> bool:
	var c = check_run_code(text)
	if c["why"] != "":
		message = c["why"]
		return false
	var info = c["info"]
	pending_code = info
	if info["kind"] == "mode":
		start_mode(info["id"], info["champion"], info["seed"], info["second"], info["curses"])
	else:
		start_adventure(info["id"], info["champion"], info["seed"], info["second"], info["curses"], info["prestige"])
	pending_code = {}
	return run != null and run.state.get("from_code", "") == info["code"]

# Starts a champion journey leg (src/progression/journeys.gd): its adventure, marked so a win completes the leg.
func start_journey(champ_id, index, seed_value = -1, second = "", curses = [], prestige = 0):
	var leg = Journeys.new(db, progression).leg(champ_id, index)
	if saves.load_run(PROFILE) != null:
		start_adventure(leg.get("adventure", ""), champ_id, seed_value)   # says to finish the current one first
		return
	if leg.is_empty() or leg["why"] != "":
		message = leg.get("why", "No such journey leg.")
		menus.show_champions(champ_id)
		return
	start_adventure(leg["adventure"], champ_id, seed_value, second, curses, prestige)
	if run != null and run.state.get("adventure", "") == leg["adventure"] and not run.state.has("journey"):
		run.state["journey"] = {"champion": champ_id, "leg": index}
		run.state["notice"] = "%s: %s" % [leg["name"], leg["intro"]]
		save_run()
		show_run()

# The champions a mode offers: every unlocked champion, or a few picked at random (champion draft modes).
func mode_champions(mode_id):
	var unlocked = db.champions.keys().filter(func(id): return progression.is_unlocked(id))
	return modes.champion_offers(mode_id, local_now(), unlocked)

# A partner must be another unlocked champion ("" = no partner).
func _why_not_partner(who, second):
	if second == "":
		return ""
	if not db.champions.has(second) or second == who or not db.champions.has(who):
		return "Choose two different champions."
	if not progression.is_unlocked(second):
		return progression.why_locked(second)
	return ""

# Run options for AdventureRun.start: the partner and the curses the player may take.
# `climb`: whether the run takes an Ascent level (normal adventures only, src/adventure/ascent.gd): the level a code
# names, else the level chosen on this profile. Ascent level curses in `curses` never count as picked curses.
func _run_extras(second, curses, climb = false):
	var out = {}
	if second != "":
		out["second"] = second
	var parts = Ascent.split(db, curses)
	var level = 0
	if climb:
		level = int(parts[0]) if not pending_code.is_empty() else Ascent.chosen(db, profile)
		if Ascent.why_not(db, profile, level) != "":
			level = 0
	var ok = Ascent.curses_for(db, level) + RunExtras.valid_curses(db, parts[1], int(profile.get("adventures", {}).get("won", 0)))
	if not ok.is_empty():
		out["curses"] = ok
	return out

# Curses pay gold per battle won from the reward profile (economy "curses"; Ascent levels pay less, see Ascent).
func _pay_curses():
	if run != null and run.heat() > 0:
		run.state["curse_gold"] = run.curse_gold_per_win(progression.economy().get("curses", {}))

# Starts a game mode run: the mode builds a generated map (seeded by the date for daily and weekly).
func start_mode(mode_id, who, seed_value = -1, second = "", curses = []):
	if seed_value < 0:
		seed_value = int(Time.get_unix_time_from_system()) & 0x7fffffff
	if run_in_progress_stop():
		return
	var why = modes.why_locked(mode_id, local_now())
	if why == "" and db.champions.has(who) and not progression.is_unlocked(who):
		why = progression.why_locked(who)
	if why != "":
		message = why
		menus.show_modes()
		return
	var kind = db.modes[mode_id].get("kind", "random")
	if why == "" and db.champions.has(who) and pending_code.is_empty() and not mode_champions(mode_id).has(who):
		why = "%s has no climbs left on this month's ladder." % db.champions[who]["name"] if kind == "ladder" else "That champion is not offered in this mode right now."
	if why == "" and kind == "double":
		if not db.champions.has(second) or second == who:
			why = "Choose two different champions."
		elif not progression.is_unlocked(second):
			why = progression.why_locked(second)
	if why != "":
		message = why
		menus.show_modes()
		return
	var built = modes.build(mode_id, local_now(), seed_value)
	if kind == "double":
		built["opts"]["second"] = second
	var extras = _run_extras("", curses)
	if extras.has("curses"):
		built["opts"]["curses"] = extras["curses"]
	run = AdventureRun.new(db)
	run.offer_style = power_offer_style()
	run.set_girlfriend(girlfriend_on())
	run.set_power_dials(power_dials())   # run-level power dial levers follow the settings
	if db.champions.has(who):
		# Constellation trials play at a set level and star count; "relics": false leaves the relic slots empty.
		var relics = progression.equipped_relics(who) if db.modes[mode_id].get("relics", true) else []
		run.start(built["adventure"], who, built["seed"], pet_bonus(progression.start_bonuses(who, modes.fixed_progress(mode_id)), who), relics, kind, built["opts"])
	else:
		run.start(built["adventure"], who, built["seed"], {}, [], kind, built["opts"])
	run.state["mode_id"] = mode_id
	run.set_stories(stories_on() if pending_code.is_empty() else bool(pending_code.get("stories", false)))   # story events (src/adventure/stories.gd); a shared run keeps the sharer's
	_pay_curses()
	_stamp_run_code()
	modes.start_attempt(mode_id, local_now(), who)
	profile["adventures"]["started"] += 1
	run.state["item_scope"] = str(progression.economy().get("item_scope", "all_copies"))   # items on one card or every copy
	run.state["revive_full"] = bool(progression.economy().get("revive_full_health", false))
	run.state["treasury"] = progression.treasury()   # treasures you own: boss rewards offer new ones first
	saves.save(PROFILE, profile)
	save_run()
	show_run()

# Starting an adventure or a mode while a run is saved: stay on this page (the champion choice of Monthly Trial,
# Weekly Gauntlet...) and ask, instead of dropping the player on the home page with a line of text (2.6.5, Thomas:
# the Monthly button "went to the wrong page"). CONTINUE IT opens the saved run, STAY keeps the page.
# Returns true when a run is in progress (nothing new may start).
func run_in_progress_stop() -> bool:
	var saved = saves.load_run(PROFILE)
	if saved == null:
		return false
	message = "Finish or abandon your current adventure first."
	var what = saved_run_name(saved)
	ConfirmPanel.open(self, "RunInProgress", "YOU ARE ON AN ADVENTURE",
		"%s is still going.\nFinish it or abandon it before you start a new one." % (what if what != "" else "Your adventure"),
		"CONTINUE IT", "STAY", resume_adventure)
	return true

# The saved run's adventure or mode name ("" when it has none).
func saved_run_name(saved) -> String:
	if typeof(saved) != TYPE_DICTIONARY:
		return ""
	if typeof(saved.get("generated")) == TYPE_DICTIONARY:
		return str(saved["generated"].get("name", ""))
	return str(db.adventures.get(str(saved.get("adventure", "")), {}).get("name", ""))

func resume_adventure():
	var saved = saves.load_run(PROFILE)
	if saved == null:
		show_menu()
		return
	var missing = missing_content(saved)
	if not missing.is_empty():
		message = "This adventure uses content that is not loaded (%s). Enable its content pack to continue; the save is kept." % ", ".join(PackedStringArray(missing.slice(0, 3)))
		show_menu()
		return
	run = AdventureRun.new(db, saved)
	run.offer_style = power_offer_style()
	run.set_girlfriend(girlfriend_on())
	run.set_power_dials(power_dials())   # run-level power dial levers follow the settings
	show_run()

# Ids a saved run needs that the loaded content does not have (for example from a disabled pack).
func missing_content(state):
	var out = []
	if not state.has("generated") and not db.adventures.has(state.get("adventure", "")):
		out.append(str(state.get("adventure", "")))
	for id in state.get("deck", []):
		# cards with items or hand changes are derived ids, built on demand: a fresh start has not built them yet
		if not db.materialize(id) and not out.has(id):
			out.append(id)
	for id in state.get("powers", []) + state.get("relics", []):
		if db.ability_source(id) == null and not out.has(id):
			out.append(id)
	var champ = state.get("champion_id", "")
	if champ != "" and not db.champions.has(champ):
		out.append(champ)
	return out

# Abandoning asks first (Thomas, 2.2 playtest: there was no clear way to give up a run in the game). The home
# screen, the adventure map's footer and the battle menu all open this; abandon_run() does it without asking.
func ask_abandon_run():
	if saves.load_run(PROFILE) == null and run == null:
		return
	battle_menu_open = false
	for c in screen_root.get_children():
		if c.name == "BattleMenu":
			c.hide()
			c.queue_free()
	ConfirmPanel.open(self, "AbandonConfirm", "ABANDON THIS RUN?",
		"The adventure ends here and its rewards are lost.\nIt still shows in Battles > Runs.", "ABANDON RUN", "KEEP PLAYING", abandon_run)

func abandon_run():
	# an abandoned run still goes in the run history (once it has fought a battle)
	var saved = saves.load_run(PROFILE)
	if run_history != null and typeof(saved) == TYPE_DICTIONARY and not RunRecap.battles(saved).is_empty() and not saved.get("applied", false):
		run_history.add(RunRecap.history_entry(saved, db, int(Time.get_unix_time_from_system()),
			"" if str(saved.get("status", "")) in ["won", "lost"] else "abandoned"))
	saves.delete_run(PROFILE)
	run = null
	show_menu()

func save_run():
	if run != null:
		saves.save_run(PROFILE, run.state)

# Shows whatever the run is waiting for.
var _arrived = ""   # the run status (and stop) whose arrival sound has played
func show_run():
	message = ""
	run.offer_style = power_offer_style()
	run.set_girlfriend(girlfriend_on())
	run.set_power_dials(power_dials())   # run-level power dial levers follow the settings
	screen = "adventure"
	_arrival_sound()
	match run.state["status"]:
		"map":
			adventure_ui.show_map()
		"combat":
			start_run_battle()
		"reward":
			adventure_ui.show_reward()
		"shop":
			adventure_ui.show_shop()
		"healer":
			adventure_ui.show_healer()
		"removal":
			adventure_ui.show_removal()
		"event":
			adventure_ui.show_event()
		"trader":
			adventure_ui.show_trader()
		"defeated":
			adventure_ui.show_defeated()
		"chapter":
			adventure_ui.show_chapter()
		"draft":
			adventure_ui.show_draft()
		"won", "lost":
			_apply_run_result()
			if XpResults.wanted(run):   # PoC layout: the experience page is the run's one end page (2.6 playtest)
				XpResults.show(self)
			else:
				adventure_ui.show_end()

# A stop's own sound when the run arrives at a new status: the shop bell, a chest, a book opening (sound_map.json).
func _arrival_sound():
	var status = str(run.state.get("status", ""))
	var n = run.current_node() if str(run.state.get("node", "")) != "" else null
	var kind = str(n.get("type", "")) if n is Dictionary else ""
	var key = "%s:%s:%s" % [status, run.state.get("node", ""), kind]
	if key == _arrived:
		return
	_arrived = key
	var name = SoundMap.arrival(status, kind)
	if name != "":
		sfx(name)

# Rebuilds the battle from its seed and replays saved actions, so a battle can be resumed.
func start_run_battle():
	_reset_animation_memory()
	battle_serial += 1
	plates_lit = [false, false]
	tokens_seen = [false, false]
	watching = false
	skip_pending = false
	redo_stack = []
	undo_mark = {}
	tutorial = null
	# The Power Fantasy level is fixed per battle, so resuming and undo replay with the same numbers.
	# Power dials: frozen the same way, only for a battle that has not started (one saved part-way before the dials
	# keeps its Power Fantasy level). {} = the classic settings.
	if not run.state["combat"].has("power_fantasy") and not run.state["combat"].has("power_dials"):
		run.state["combat"]["power_dials"] = power_dials(PowerDials.tier_for(db, run.adventure()))
	if not run.state["combat"].has("power_fantasy"):
		run.state["combat"]["power_fantasy"] = power_fantasy()
	if not run.state["combat"].has("enemy_strength"):
		run.state["combat"]["enemy_strength"] = enemy_strength()
	if not run.state["combat"].has("girlfriend"):   # Girlfriend mode's Heart Shield, frozen the same way
		run.state["combat"]["girlfriend"] = girlfriend_on()
	if not run.state["combat"].has("bonds"):   # Deck Bonds, frozen the same way (never for a battle saved part-way before them)
		run.state["combat"]["bonds"] = bonds_on() and run.state["combat"].get("history", []).is_empty()
	# Rules version (Combat.RULES): a battle saved part-way before versioning was played under rules 1.
	if not run.state["combat"].has("rules"):
		run.state["combat"]["rules"] = 1 if not run.state["combat"].get("history", []).is_empty() else Combat.RULES
	var cfg = run.encounter_config()
	game = Combat.new(db, run.state["combat"]["seed"])
	game.setup(cfg)
	for action in run.state["combat"]["history"]:
		if not game.apply(action):
			push_warning("Saved battle could not be replayed; restarting it.")
			game = Combat.new(db, run.state["combat"]["seed"])
			game.setup(cfg)
			run.record_combat([])
			break
	ai = AIPlayer.new(cfg["enemy"].get("personality", "midrange"), ai_level(cfg["enemy"]), cfg["enemy"].get("ai_weights", {}))
	ai_token += 1
	if run.state.has("guided"):   # the guided adventure coaches its battles like lessons
		var lesson = Tutorial.guided_lesson(Tutorial.guided(), run.state["node"])
		if lesson != null:
			tutorial = Tutorial.new(lesson)
	battle_name = cfg["name"]
	battle_effect = str(cfg.get("node_effect", ""))
	battle_trial = str(cfg.get("trial", ""))
	_boss_setup()
	encounter_id = ""
	seed_used = run.state["combat"]["seed"]
	# A battle that starts fresh opens with the VS intro (Realmsworn 2.0); a resumed one goes straight on.
	if run.state["combat"]["history"].is_empty() and not run.state.has("guided"):
		intro = _run_intro(cfg)
	screen = "combat"
	recorded = false
	message = ""
	inspect_text = "Hover over any card to see its details."
	_reset_selection()
	_advance()

# The two sides of an adventure battle's VS intro: your champion with its region's picture, the enemy by the
# stop's name with the adventure's own painting (taken while the map is still the screen).
func _run_intro(cfg: Dictionary) -> Dictionary:
	var champ = db.base_of(str(run.state.get("champion", "")))
	var mine = {"name": str(db.cards.get(champ, {}).get("name", "You")), "cards": cfg["player"].get("cards", []),
		"champions": [champ] if db.cards.has(champ) else [], "label": str(run.adventure().get("name", ""))}
	var foe_cards = cfg["enemy"]["cards"] if cfg["enemy"].has("cards") else db.deck_list(str(cfg["enemy"].get("deck", "")))
	var theirs = {"name": battle_name, "cards": foe_cards, "label": str(cfg.get("description", ""))}
	if run.current_node() != null:
		theirs["kind"] = str(run.current_node().get("type", ""))   # a boss or elite comes in with painted smoke and sigils
	if backgrounds != null:
		theirs["picture"] = str(backgrounds.pick(backdrop_context()).get("path", ""))
	return {"sides": [mine, theirs]}

func _on_battle_done():
	if run == null or run.state.get("status", "") != "combat":
		return   # already done (CONTINUE pressed while the run was about to go on by itself)
	var node_type = ""
	if run.current_node() != null:
		node_type = str(run.current_node().get("type", ""))
	var frozen = run.state.get("combat", {}).get("power_dials", {})
	var power = str(frozen.get("name", "")) if typeof(frozen) == TYPE_DICTIONARY else ""
	RunRecap.add_battle(run.state, RunRecap.battle_summary(game, ME, battle_name, node_type, power))
	var flawless = flawless_gold() if game.winner == ME and int(game.players[ME].get("nexus_lost", 0)) == 0 else 0
	run.finish_combat(game.winner, game.base_nexus(ME), game.players[ME]["persist"], flawless)
	save_run()
	show_run()

# Applies XP, relics and records once per finished run. The flag is saved with the run,
# so quitting on the results screen and coming back does not apply them twice.
func _apply_run_result():
	if run.state.get("applied", false):
		return
	if run.state.has("guided"):   # the guided adventure only marks itself done: no XP or quests
		if run.state["status"] == "won":
			if not profile.has("tutorials"):
				profile["tutorials"] = {}
			# the first win keeps the relic chosen at its relic stop (tutorials.json "keep_relics"): your first relic
			if not profile["tutorials"].has(run.state["guided"]) and Tutorial.guided().get("keep_relics", false):
				for r in run.state.get("relics_found", []):
					if db.relics.has(r):
						progression.grant_relic(r)
						run.state["tutorial_relics"] = run.state.get("tutorial_relics", []) + [r]
			profile["tutorials"][run.state["guided"]] = true
		run.state["result"] = {}
		run.state["applied"] = true
		saves.save(PROFILE, profile)
		save_run()
		return
	run.state["result"] = progression.apply_run(run.state)
	var g = goals.record_run(run.state, run.state["result"].get("levels", []).size(), local_now())
	run.state["result"]["quests_done"] = g["quests_done"]
	run.state["result"]["legend_levels"] = g["legend_levels"]
	run.state["result"]["legend_xp"] = g["legend_xp"]
	run.state["result"]["vault"] = vault().record(goals.run_stats(run.state, run.state["result"].get("levels", []).size()), local_now())
	if run.state.has("mode_id"):
		run.state["result"]["mode"] = modes.finish(run.state)
	run.state["applied"] = true
	if run_history != null:
		run_history.add(RunRecap.history_entry(run.state, db, int(Time.get_unix_time_from_system())))
	saves.save(PROFILE, profile)
	save_run()

func end_run():
	if run != null and run.is_over():
		_apply_run_result()
		saves.delete_run(PROFILE)
	run = null
	show_menu()

# From a finished run's results straight to the adventure list.
func end_run_to_adventures():
	end_run()
	menus.show_champion_first()

# From a finished run's results straight into the same adventure (or mode) with the same champion, to go again.
func end_run_play_again():
	var again = play_again_plan()
	end_run()
	if again.is_empty():
		menus.show_adventures()
		return
	menus.adventure_setup().set_out(again["adventure"], again["mode"], again["champion"], again["second"], again["curses"])

# What "Play again" would set up for the current run ({} when it can't: tutorial runs, generated maps without a
# mode, champions that are gone).
func play_again_plan() -> Dictionary:
	if run == null or run.state.has("guided"):
		return {}
	var s = run.state
	var champ = str(s.get("champion_id", ""))
	if not db.champions.has(champ):
		return {}
	var mode_id = str(s.get("mode_id", ""))
	if mode_id != "" and not db.modes.has(mode_id):
		return {}
	if mode_id == "" and not db.adventures.has(str(s.get("adventure", ""))):
		return {}
	var second = str(s.get("second_champion", ""))
	return {"adventure": str(s.get("adventure", "")) if mode_id == "" else "", "mode": mode_id, "champion": champ,
		"second": second if db.champions.has(second) else "", "curses": s.get("curses", []).duplicate()}

# ---------- game flow ----------
func _reset_animation_memory():
	last_health = {}
	last_nexus = [-1, -1]
	seen_units = {}
	log_seen = -1          # catch up with the log on the next screen without playing anything
	over_sounded = false

func start_game(id, seed_value = -1):
	var enc = db.encounters[id].duplicate(true)
	if not enc.has("power_fantasy") and not enc.has("power_dials"):
		enc["power_dials"] = power_dials()
	if not enc.has("power_fantasy"):
		enc["power_fantasy"] = power_fantasy()
	if not enc.has("enemy_strength"):
		enc["enemy_strength"] = enemy_strength()
	start_config(enc, seed_value)
	encounter_id = id

# Starts a battle from any encounter-shaped config (studio playtests use this directly).
func start_config(enc, seed_value = -1):
	_reset_animation_memory()
	battle_serial += 1
	plates_lit = [false, false]
	tokens_seen = [false, false]
	deck_view_open = false
	deck_view_tab = "draw"
	ME = 0
	FOE = 1
	ai_enabled = not enc.get("hotseat", false)
	replay_queue = []
	watching = false
	skip_pending = false
	redo_stack = []
	undo_mark = {}
	encounter_id = ""
	if not enc.has("rules"):
		enc["rules"] = Combat.RULES   # a new battle plays the current rules (Combat.RULES); replays name theirs
	battle_config = enc
	battle_effect = ""
	battle_trial = ""
	if seed_value < 0 and enc.has("puzzle_seed"):
		seed_value = int(enc["puzzle_seed"])   # a puzzle always plays its own seed (Restart and TRY AGAIN too)
	if seed_value < 0:
		seed_value = int(Time.get_unix_time_from_system()) & 0x7fffffff
	seed_used = seed_value
	run = null
	battle_name = enc.get("name", "Battle")
	game = Combat.new(db, seed_value)
	game.setup(enc)
	tutorial = null
	if enc.has("tutorial"):
		var lesson = Tutorial.find(enc["tutorial"])
		if lesson != null:
			tutorial = Tutorial.new(lesson)
	if enc.get("auto_keep", false):
		for side in range(2):
			game.apply({"type": "mulligan", "player": side, "indices": []})
	ai = AIPlayer.new(enc["enemy"].get("personality", "midrange"), ai_level(enc["enemy"]), enc["enemy"].get("ai_weights", {}))
	ai_token += 1
	screen = "combat"
	recorded = false
	message = ""
	inspect_text = "Hover over any card to see its details."
	_reset_selection()
	_advance()

# Hotseat: the screen always shows the side that has to act at the bottom.
func _hotseat_swap():
	var actor = game.priority
	if game.phase == "mulligan":
		actor = 0 if not game.players[0]["mulligan_done"] else 1
	if actor != ME:
		ME = actor
		FOE = 1 - actor
		_reset_selection()
		_reset_animation_memory()

# ---------- profiles ----------
# The sandbox profile is a separate save: everything unlocked, free stars, unlimited currencies.
func use_profile(name):
	var device = device_settings(profile)
	PROFILE = name
	profile = saves.load_profile(PROFILE)
	if profile == null:
		profile = saves.new_profile(PROFILE)
	if name == "sandbox":
		profile["sandbox"] = true
	# Display, sound, accessibility and control settings belong to the device: the profile switched to keeps the
	# ones in use (a fresh sandbox profile would otherwise open in a window with default text sizes).
	if typeof(profile.get("settings")) != TYPE_DICTIONARY:
		profile["settings"] = {}
	for key in device:
		profile["settings"][key] = device[key]
	saves.save(PROFILE, profile)
	progression = Progression.new(db, profile)
	progression.convert_old_duplicates()
	progression.move_signatures_to_slot()
	# Quests and modes keep their own reference to the profile: rebuild them too, or they would keep
	# recording into the profile that was left (and read a stale content database).
	goals = Goals.new(db, profile, progression)
	goals.refresh(local_now())
	modes = Modes.new(db, profile)
	history = MatchHistory.new(saves, PROFILE)
	run_history = RunHistory.new(saves, PROFILE)
	apply_settings()
	run = null

# The device's own settings of a profile (SaveTransfer.DEVICE_TABS: display, sound, accessibility, controls, updates).
static func device_settings(p) -> Dictionary:
	var out = {}
	if p == null or typeof(p.get("settings")) != TYPE_DICTIONARY:
		return out
	for tab in ["display", "sound", "accessibility", "controls", "updates"]:
		for key in SettingsModel.TAB_KEYS.get(tab, []):
			if p["settings"].has(key):
				out[key] = p["settings"][key]
	return out

# The clock quests rotate by: Unix seconds shifted to the computer's time zone, so days start at local midnight.
# Tests set `clock_override`.
var clock_override = -1
func local_now():
	if clock_override >= 0:
		return clock_override
	return int(Time.get_unix_time_from_system()) + int(Time.get_time_zone_from_system().get("bias", 0)) * 60

func save_profile():
	saves.save(PROFILE, profile)

# EXIT on the home screen (PC and phones): save the profile, then close the game. Runs and settings save as they
# change. quit_asked lets tests see the request without closing anything.
var quit_asked = false
func quit_game():
	quit_asked = true
	if profile != null:
		save_profile()
	if is_inside_tree():
		get_tree().quit()

# Closing: wait for the Codex index build if it is still running (an unwaited worker task crashed the game on exit).
func _exit_tree():
	if menus != null and menus.codex_screen != null:
		menus.codex_screen.finish_warm()

# Cosmetics (src/progression/cosmetics.gd): card backs, board themes and Nexus styles unlocked by achievements.
# Kept on the profile, so a fresh one is cheap; rebuilt when the profile or content changes.
var _cosmetics = null
func cosmetics() -> Variant:
	if profile == null:
		return null
	if _cosmetics == null or _cosmetics.profile != profile or _cosmetics.goals != goals:
		_cosmetics = Cosmetics.new(profile, goals)
	_cosmetics.champion = look_champion()
	return _cosmetics

# The champion whose own looks show now (Cosmetics "looks per champion"): the adventure run's, else none.
func look_champion() -> String:
	if run != null and typeof(run.state) == TYPE_DICTIONARY:
		return str(run.state.get("champion_id", ""))
	return ""

# The board theme you wear (empty in hotseat, the classic table).
func board_look() -> Dictionary:
	if not ai_enabled or cosmetics() == null:
		return {}
	if girlfriend_on():   # Girlfriend mode lays the Sweetheart table (unlocked for good by "Date Night")
		return cosmetics().items.get("board_sweetheart", {}).get("look", cosmetics().look("board"))
	return cosmetics().look("board")

# Girlfriend mode (Settings > Gameplay; src/progression/girlfriend_mode.gd): cosy rules, Posy and the pink look.
# Rule seasons (src/adventure/seasons.gd): on unless turned off in Settings; never on the sandbox profile. They follow
# the calendar, so only the real game (or a test/tool that sets seasons_live) gets them: runs that tests and tools
# start stay the same whatever the date.
var seasons_live = null
func season_on() -> bool:
	if not (owns_window() if seasons_live == null else bool(seasons_live)):
		return false
	return profile != null and not profile.get("sandbox", false) and bool(SettingsModel.value(profile.get("settings", {}), "rule_seasons"))

# Story events (src/adventure/stories.gd): on unless turned off in Settings. Like rule seasons only the real game
# (or a test/tool that sets stories_live) gets them, so runs that tests, tools and sims start stay as they were.
var stories_live = null
func stories_on() -> bool:
	if not (owns_window() if stories_live == null else bool(stories_live)):
		return false
	return profile != null and bool(SettingsModel.value(profile.get("settings", {}), "story_events"))

# Deck Bonds (setting "deck_bonds", src/content/deck_bonds.gd): frozen per battle in start_run_battle. Like story
# events, only the real game (or a test/tool that sets bonds_live) turns them on, so tests and tools stay as they were.
var bonds_live = null
func bonds_on() -> bool:
	if not (owns_window() if bonds_live == null else bool(bonds_live)):
		return false
	return profile != null and bool(SettingsModel.value(profile.get("settings", {}), "deck_bonds"))

func girlfriend_on() -> bool:
	return profile != null and bool(SettingsModel.value(profile.get("settings", {}), "girlfriend_mode"))

# Posy lives on main, beside the page, so battle redraws do not reset her (src/ui/cheerleader.gd).
var cheerleader = null
func _sync_cheerleader():
	UITheme.sweetheart = girlfriend_on()
	if girlfriend_on() and cheerleader == null:
		cheerleader = Cheerleader.new(self)
		add_child(cheerleader)
	elif not girlfriend_on() and cheerleader != null:
		cheerleader.queue_free()
		remove_child(cheerleader)
		cheerleader = null

# Pets (src/progression/pets.gd): the pet you wear joins a new run with its perk; it lives on main like Posy.
func pet_bonus(bonuses: Dictionary, who = "") -> Dictionary:
	var out = bonuses.duplicate()
	if ai_enabled and cosmetics() != null:
		var cos = cosmetics()
		cos.champion = str(who)   # the champion setting out brings its own pet, if it has one
		out.merge(Pets.run_bonus(cos), true)
		cos.champion = look_champion()
	return out

# The pet drawn now: in an adventure the one it started with, else the one you wear ("" for none). Wearing
# No pet hides it at once, also in a run that started with one (Thomas, 2026-12-08).
func pet_kind() -> String:
	if cosmetics() == null or not ai_enabled or Pets.kind_of(cosmetics()) == "":
		return ""
	if run != null and run.state.has("pet"):
		return str(run.state["pet"])
	return Pets.kind_of(cosmetics())

# Tapping a pet anywhere: its own call (pet_sound) and one towards "Best Friends" (Pets.STAT_PATS).
func pet_patted():
	if goals != null:
		goals.record_event({Pets.STAT_PATS: 1}, local_now())

# A pet's sound (src/ui/sound_map.gd "pet:<kind>", "pet_<mood>:<kind>"), unless Settings > Sound > Pet sounds is
# off. Pats always sound; other moods at most one every PET_SOUND_GAP seconds, so a hop for every kill stays quiet.
const PET_SOUND_GAP = 0.6
const PET_SOUND_MOODS = {"pet": "pet:", "happy": "pet_happy:", "sad": "pet_sad:", "sleep": "pet_sleep:", "trick": "pet_trick:"}
var _pet_sound_at = {}
var pet_sounds_played = []   # tests read it
func pet_sound(kind, mood):
	if str(kind) == "" or not PET_SOUND_MOODS.has(str(mood)):
		return
	if profile != null and not bool(SettingsModel.value(profile.get("settings", {}), "pet_sounds")):
		return
	var now = Time.get_ticks_msec() / 1000.0
	if mood != "pet" and mood != "trick" and now - float(_pet_sound_at.get(kind, -10.0)) < PET_SOUND_GAP:
		return
	_pet_sound_at[kind] = now
	var name = PET_SOUND_MOODS[mood] + str(kind)
	pet_sounds_played.append(name)
	sfx(name)

var battle_pet = null
func _sync_pet():
	if battle_pet == null:
		battle_pet = BattlePet.new(self)
		add_child(battle_pet)

# Puts the card back you wear on every card back (CardWidget.back_style).
func apply_cosmetics():
	CardWidget.back_style = cosmetics().look("card_back") if cosmetics() != null else {}

func equip_cosmetic(id):
	if cosmetics() == null or not cosmetics().equip(id):
		return false
	save_profile()
	apply_cosmetics()
	return true

# The Weekly Cache (src/progression/vault.gd); it keeps its state on the profile, so a fresh one is cheap.
func vault():
	return Vault.new(db, profile, progression, goals)

# Applies profile settings (settings_model.gd): sound, text sizes, colours, motion, animation speed, the window
# and touch layout. Called at start and after every change on the Settings screen.
func apply_settings():
	var settings = SettingsModel.migrate(profile.get("settings", {}))
	if run != null:
		run.offer_style = power_offer_style()
		run.set_girlfriend(girlfriend_on())
		run.set_power_dials(power_dials())   # run-level power dial levers follow the settings
	if progression != null:
		progression.sync_relic_rules()   # the economy setting picks the relic upgrade rules
		progression.sync_prestige_rules()   # and the prestige tier rules
	step_delay = {"slow": 0.8, "normal": 0.4, "fast": 0.15}.get(settings.get("speed", "normal"), 0.4)
	var vol = SettingsModel.volumes(settings)
	if sound != null:
		sound.pad_enabled = music_lib == null or not music_lib.has_music()
		sound.set_volumes(vol[0], vol[1])
		sound.classic = SettingsModel.value(settings, "sound_style") == "classic"
	if music != null:
		music.set_volume(vol[1])
	UITheme.text_scale = SettingsModel.card_text_scale(settings)
	UITheme.set_colour_mode(SettingsModel.value(settings, "colour_mode"))
	UITheme.reduced_motion = SettingsModel.value(settings, "reduced_motion")
	BattleFx.speed = SettingsModel.anim_speed(settings) * SettingsModel.battle_speed(settings)
	BattleFx.readable = SettingsModel.battle_speed(settings) <= 1.0   # 1x: longer holds so each play can be read
	BattleFx.shake = SettingsModel.value(settings, "screen_shake") and not UITheme.reduced_motion
	BattleFx.flashes = SettingsModel.value(settings, "flashes")
	KeywordFx.level = effects_level()
	CardWidget.lane_text = SettingsModel.value(settings, "lane_text")
	CardShine.level = SettingsModel.value(settings, "card_motion")
	CardWidget.art_cache_limit = CardWidget.PHONE_ART_CACHE if TouchInput.is_phone() else CardWidget.PC_ART_CACHE
	CardWidget.art_cache_mb = CardWidget.PHONE_ART_CACHE_MB if TouchInput.is_phone() else CardWidget.PC_ART_CACHE_MB
	BattleFx.Painted.cache_mb = BattleFx.Painted.PHONE_CACHE_MB if TouchInput.is_phone() else BattleFx.Painted.PC_CACHE_MB
	var painted = SettingsModel.value(settings, "painted_fx")
	BattleFx.Painted.quality = ("light" if TouchInput.is_phone() else "full") if painted == "auto" else painted
	if UITheme.reduced_motion and BattleFx.Painted.quality == "full":
		BattleFx.Painted.quality = "light"   # no bent-air rings or burning cards
	CardShine.still = UITheme.reduced_motion
	PetSprites.on = SettingsModel.value(settings, "painted_pets")
	var ui_scale = SettingsModel.ui_text_scale(settings)
	var touch_now = SettingsModel.touch_on(settings, TouchInput.is_touch())
	var phone_now = SettingsModel.phone_on(settings, TouchInput.is_phone())
	TouchInput.upright_ok = phone_now
	_apply_orientation(settings, phone_now)
	if not is_equal_approx(ui_scale, UITheme.ui_scale) or touch_now != UITheme.touch or phone_now != UITheme.phone:
		UITheme.ui_scale = ui_scale
		UITheme.touch = touch_now
		UITheme.phone = phone_now
		UITheme.phone_pages = phone_now and not PC_CANVAS.has(screen)
		TouchInput.min_button_h = SettingsModel.PHONE_BUTTON_H if UITheme.phone_pages else TouchInput.MIN_BUTTON_H
		theme = UITheme.build()
		fit_canvas()
	if touch_input != null and is_instance_valid(touch_input):
		touch_input.configure(touch_now, SettingsModel.long_press_seconds(settings), SettingsModel.value(settings, "vibrate"))
	_apply_window(settings)
	apply_edges()
	apply_cosmetics()
	_sync_cheerleader()
	_sync_pet()

var _window_size_applied = "-"   # the window size last applied ("-": none yet)
var edge_margins = [14, 14, 14, 14]   # the screen's margins now: left, top, right, bottom (tests read them)
var _edge_timer = null

# Keeps every screen clear of camera holes and rounded corners (SettingsModel.edge_margins). Runs when settings
# change, when the window resizes and, on phones, every second (turning the phone round moves the camera hole
# to the other side without changing the window size).
func apply_edges():
	if screen_root == null or not is_instance_valid(screen_root):
		return
	if is_inside_tree() and not get_viewport().size_changed.is_connected(apply_edges):
		get_viewport().size_changed.connect(apply_edges)
	if is_inside_tree() and OS.has_feature("mobile") and _edge_timer == null:
		_edge_timer = Timer.new()
		_edge_timer.wait_time = 1.0
		_edge_timer.timeout.connect(apply_edges)
		add_child(_edge_timer)
		_edge_timer.start()
	var settings = profile.get("settings", {}) if typeof(profile) == TYPE_DICTIONARY else {}
	var safe = Rect2i()
	var win = Vector2i.ZERO
	var scale = 1.0
	if is_inside_tree() and OS.has_feature("mobile"):
		safe = DisplayServer.get_display_safe_area()
		win = DisplayServer.window_get_size()
		if win.x > 0:
			scale = get_viewport().get_visible_rect().size.x / float(win.x)
	var m = SettingsModel.edge_margins(settings, safe, win, scale, UITheme.touch)
	if m == edge_margins and screen_root.get_theme_constant("margin_left") == m[0]:
		return
	edge_margins = m
	var keys = ["margin_left", "margin_top", "margin_right", "margin_bottom"]
	for i in range(4):
		screen_root.add_theme_constant_override(keys[i], m[i])


# True when this is the game itself (its scene is the one the engine started), not a tool or a test that made
# the game inside its own window: those size their window themselves, so the full screen default and the
# screen-shape fit leave it alone.
func owns_window() -> bool:
	return is_inside_tree() and get_tree().current_scene == self

# The window mode to use: the saved choice, else full screen for the real game on a PC (Godot's own --windowed
# switch asks for a window) and a window for tools.
func window_mode(settings) -> String:
	if settings.has("window_mode") or (owns_window() and not _asked_for_window()):
		return SettingsModel.value(settings, "window_mode")
	return "windowed"

static func _asked_for_window() -> bool:
	var args = OS.get_cmdline_args()
	return args.has("--windowed") or args.has("-w") or args.has("--resolution")

# Window mode, window size, vsync and frame cap. Desktop only: phones and headless runs keep their own.
func _apply_window(settings):
	if DisplayServer.get_name() == "headless" or Engine.is_editor_hint() or OS.has_feature("mobile"):
		return
	var modes = {"windowed": DisplayServer.WINDOW_MODE_WINDOWED, "borderless": DisplayServer.WINDOW_MODE_FULLSCREEN,
		"fullscreen": DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN}
	var want = modes.get(window_mode(settings), DisplayServer.WINDOW_MODE_WINDOWED)
	var now = DisplayServer.window_get_mode()
	if want == DisplayServer.WINDOW_MODE_WINDOWED:
		if now in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]:
			DisplayServer.window_set_mode(want)
		# Only once the player picks a size, and then only when it changes (or the window leaves full screen),
		# so a window resized by hand stays put and tools that size the window themselves are left alone.
		# The real game opens its window at 1920x1080 (Thomas, 2026-12-06) until a size is picked; tools keep theirs.
		var key = str(SettingsModel.value(settings, "window_size")) if settings.has("window_size") or owns_window() else ""
		var size = SettingsModel.parse_size(key)
		var changed = key != _window_size_applied or now != DisplayServer.WINDOW_MODE_WINDOWED
		_window_size_applied = key
		if changed and size != Vector2i.ZERO and now != DisplayServer.WINDOW_MODE_MAXIMIZED:
			var screen = DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
			size = SettingsModel.window_fit(size, screen.size)
			if DisplayServer.window_get_size() != size:
				DisplayServer.window_set_size(size)
				DisplayServer.window_set_position(screen.position + (screen.size - size) / 2)
	elif now != want:
		DisplayServer.window_set_mode(want)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if SettingsModel.value(settings, "vsync") else DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = SettingsModel.fps_limit(settings, TouchInput.is_phone())
	if owns_window():
		var win = get_window()
		# Deferred, never inside the signal: size_changed fires in the middle of Godot's own window update
		# (Window._update_viewport_size), and changing the content scale there let the rest of that update put the
		# picture back where the old scale had it (squeezed between side bars), while clicks used the new scale. On a
		# full-screen 1920x1080 PC everything was drawn 10% narrower and 96 px in, so clicks missed (0.40).
		if not win.size_changed.is_connected(fit_window_shape):
			win.size_changed.connect(fit_window_shape, CONNECT_DEFERRED)
		fit_window_shape()

# Fills the PC window whatever its shape (SettingsModel.desktop_fit): wide screens get a wider layout instead of
# black bars at the sides. Runs when the window changes size or mode; a battle is laid out again for the new width.
var layout_size = Vector2i(SettingsModel.LAYOUT_SIZE)   # the layout the window shows now (tests read it)
func fit_window_shape(window_size = null):
	var win = get_window() if is_inside_tree() else null
	if window_size == null:
		if win == null:
			return
		window_size = win.size
	if UITheme.phone:
		CardWidget.art_scale = 1.0   # phone pictures are small already (art pack): keep the layout-size tiers
		fit_canvas()
		return
	var fit = SettingsModel.desktop_fit(window_size)
	# screen pixels per layout pixel, so card pictures are picked for the size they are drawn on the screen
	var base_size = SettingsModel.LAYOUT_SIZE if fit[1] else fit[0]
	CardWidget.art_scale = max(1.0, min(float(window_size.x) / base_size.x, float(window_size.y) / base_size.y))
	if win != null and owns_window():
		var aspect = Window.CONTENT_SCALE_ASPECT_EXPAND if fit[1] else Window.CONTENT_SCALE_ASPECT_KEEP
		if win.content_scale_aspect != aspect:
			win.content_scale_aspect = aspect
		var base = SettingsModel.LAYOUT_SIZE if fit[1] else fit[0]
		if win.content_scale_size != base:
			win.content_scale_size = base
	if fit[0] == layout_size:
		return
	layout_size = fit[0]
	if screen == "combat" and game != null:
		_refresh.call_deferred()

# The phone layout (SettingsModel.phone_on) draws pages on a canvas SettingsModel.PHONE_HEIGHT tall, so they show
# bigger on a phone; battles keep the 800 canvas (their table has a fixed height). Runs when the layout setting
# changes and when the game goes in or out of a battle. Without the phone layout the canvas is left to the PC fit
# (fit_window_shape) or to TouchInput.fit_window, at 800.
# Screens that are not phone pages: battles (the phone board instead: UITheme.phone_battle, the 600 canvas with the
# table's own sizes, main.PHONE_TABLE) and the making tools (studio, sandbox, packs), dense PC tools on the PC canvas.
const PC_CANVAS = ["combat", "studio", "sandbox", "packs"]
func phone_board_wanted() -> bool:
	return UITheme.phone and screen == "combat" and not (game != null and game.sandbox)

func fit_canvas():
	var pages = UITheme.phone and not PC_CANVAS.has(screen)
	if pages != UITheme.phone_pages:   # into or out of a battle: its letters and buttons keep the PC sizes for now
		UITheme.phone_pages = pages
		TouchInput.min_button_h = SettingsModel.PHONE_BUTTON_H if pages else TouchInput.MIN_BUTTON_H
		theme = UITheme.build()
	# the phone board: a battle on the phone canvas (not the sandbox, whose tools drawer is a dense PC tool)
	var battle = phone_board_wanted()
	if battle != UITheme.phone_battle:
		UITheme.phone_battle = battle
		theme = UITheme.build()
	var tall = SettingsModel.PHONE_HEIGHT if pages or battle else SettingsModel.LAYOUT_SIZE.y
	var changed = TouchInput.base_height != tall
	TouchInput.base_height = tall
	if not is_inside_tree() or not (UITheme.phone or changed):
		return
	var win = get_window()
	var shape = Vector2i(win.size)
	if OS.has_feature("mobile"):
		shape = DisplayServer.screen_get_size()
		var turn = SettingsModel.screen_orientation(profile.get("settings", {}) if profile != null else {}, UITheme.phone)
		if turn == "turn":
			shape = Vector2i(win.size)   # the window follows the phone (sensor): its shape says which way up it is
		elif (shape.x < shape.y) != (turn == "upright"):
			shape = Vector2i(shape.y, shape.x)   # sideways (landscape) or upright (portrait), as Settings > Display asks
	elif not UITheme.phone:
		_set_upright(false)
		if owns_window():
			fit_window_shape()
		elif win.content_scale_size != Vector2i.ZERO:
			win.content_scale_size = TouchInput.layout_size(shape)
		return
	var want = TouchInput.layout_size(shape)
	if upright_widen > want.x and TouchInput.upright_canvas(shape) and screen != "combat":
		want = Vector2i(upright_widen, int(round(upright_widen * float(shape.y) / max(1, shape.x))))
	win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	if win.content_scale_size != want:
		win.content_scale_size = want
	layout_size = want
	_set_upright(UITheme.phone and TouchInput.upright_canvas(shape))

# The upright phone layout (Settings > Display "Screen", UITheme.upright): pages and the battle are drawn on a canvas
# 600 wide and as tall as the screen allows. Turning the screen while a page shows draws that page again for its new
# shape (a new screen is drawn anyway).
func _set_upright(on):
	if on == UITheme.upright:
		return
	UITheme.upright = on
	if not _screen_changing and is_inside_tree():
		_redraw_turned.call_deferred()

# Android: turn the screen as Settings > Display "Screen" asks (sideways = landscape, upright = portrait, turn = with
# the phone). A PC window keeps its shape: with the phone layout a window taller than wide is upright.
var _orientation_applied = ""
func _apply_orientation(settings, phone_now):
	var turn = SettingsModel.screen_orientation(settings, phone_now)
	if turn == _orientation_applied or not OS.has_feature("mobile"):
		return
	_orientation_applied = turn
	var to = {"sideways": DisplayServer.SCREEN_SENSOR_LANDSCAPE, "upright": DisplayServer.SCREEN_SENSOR_PORTRAIT,
		"turn": DisplayServer.SCREEN_SENSOR}.get(turn, DisplayServer.SCREEN_SENSOR_LANDSCAPE)
	DisplayServer.screen_set_orientation(to)
	if is_inside_tree():
		fit_canvas.call_deferred()

# The screen turned (or the window changed shape) under a page: draw what shows again for the new shape.
func _redraw_turned():
	if profile == null or screen_root == null:
		return
	match screen:
		"combat":
			if game != null:
				_refresh()
		"adventure":
			if run != null:
				show_run()
		"settings":
			menus.show_settings()
			if menus.settings_screen != null:
				menus.settings_screen.set_tab("display")
		"menu":
			menus.show_menu()
		"champion":
			menus.show_champions(menus.selected_champion)
		"world_map":
			menus.world_map().show()
		"adventure_setup":
			menus.adventure_setup().show()
		"constellation":
			menus.show_constellation(menus.selected_champion)
		"quests":
			menus.show_quests()
		"modes":
			menus.show_modes()
		"tutorials":
			menus.show_tutorials()
		_:
			pass   # other pages fit their new shape the next time they are drawn

# F11 or Alt+Enter: between full screen and a window (PC only). The choice is saved like the one in Settings.
static func is_fullscreen_key(event) -> bool:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return false
	var code = event.physical_keycode if event.keycode == KEY_NONE else event.keycode
	return (code == KEY_F11 and not event.alt_pressed) or (code in [KEY_ENTER, KEY_KP_ENTER] and event.alt_pressed)

func toggle_fullscreen():
	if OS.has_feature("mobile") or profile == null:
		return
	var settings = profile.get("settings", {})
	profile["settings"] = settings
	settings["window_mode"] = "borderless" if window_mode(settings) == "windowed" else "windowed"
	SettingsModel.sync_legacy(settings)
	save_profile()
	_apply_window(settings)
	if screen == "settings" and menus != null:
		menus.show_settings()

func _input(event):
	if key_capture == "" and is_fullscreen_key(event):
		toggle_fullscreen()
		if is_inside_tree():
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT and card_zoom == null:
		if zoom_at(event.position) and is_inside_tree():
			get_viewport().set_input_as_handled()

# ---------- full card view ----------
# Opens the card under `pos` (screen coordinates) in the full card view. Returns true when there was one.
func zoom_at(pos) -> bool:
	if card_zoom != null and is_instance_valid(card_zoom):
		return false
	var w = CardZoom.card_at(self, pos, db)
	if w == null:
		return adventure_ui != null and adventure_ui.preview_at(pos)   # a battle stop on the map: its preview
	var hi = hand_widgets.find(w) if screen == "combat" else -1
	return open_card_zoom(CardZoom.info_of(self, w), hand_action(hi) if hi >= 0 else {}) != null

# The full card view of `info` (a CardWidget's info: any card id, with its live stats). null when it can't open.
# action: {"text", "call"} for a button beside Close (PLAY for a card in your hand).
func open_card_zoom(info, action = {}) -> Variant:
	if not CardZoom.zoomable(db, info):
		return null
	close_card_zoom()
	_hide_inspect()
	if ref_peek != null:
		ref_peek.hide_peek()
	var layer = CanvasLayer.new()
	layer.name = "CardZoomLayer"
	layer.layer = 100
	add_child(layer)
	card_zoom = CardZoom.new()
	layer.add_child(card_zoom)
	card_zoom.closed.connect(func(): card_zoom = null)
	card_zoom.open(self, info, action)
	sfx("click")
	return card_zoom

# Everything in the run with pictures (run_viewer.gd), above the screen and below the full card view.
func open_run_viewer(tab = "deck") -> Variant:
	if run == null:
		return null
	close_run_viewer()
	var layer = CanvasLayer.new()
	layer.name = "RunViewerLayer"
	layer.layer = 90
	add_child(layer)
	run_viewer = load("res://src/ui/run_viewer.gd").new()
	layer.add_child(run_viewer)
	run_viewer.closed.connect(func(): run_viewer = null)
	run_viewer.open(self, tab)
	sfx("draw")
	return run_viewer

func close_run_viewer():
	if run_viewer != null and is_instance_valid(run_viewer):
		var layer = run_viewer.get_parent()
		run_viewer = null
		if layer != null:
			layer.queue_free()

func close_card_zoom():
	if card_zoom != null and is_instance_valid(card_zoom):
		var layer = card_zoom.get_parent()
		card_zoom = null
		if layer != null:
			remove_child(layer)
			layer.queue_free()
	card_zoom = null

# Keyboard shortcuts (KeyBindings; rebound on the Settings screen). Returns the action handled, or "".
func _unhandled_key_input(event):
	if handle_key(event) != "":
		get_viewport().set_input_as_handled()

var key_capture = ""   # the Settings screen is waiting for a new key for this action

func handle_key(event) -> String:
	if key_capture != "" and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_CTRL, KEY_SHIFT, KEY_ALT, KEY_META]:
			return ""
		var id = key_capture
		key_capture = ""
		if event.keycode != KEY_ESCAPE:
			KeyBindings.rebind(profile["settings"], id, KeyBindings.from_event(event))
			save_profile()
		if screen == "settings":
			menus.show_settings()
		return "rebind"
	var action = KeyBindings.action_for(event, profile.get("settings", {}) if profile != null else {})
	if action == "":
		return ""
	if screen != "combat" or game == null:
		if action == "cancel" and touch_input != null and is_instance_valid(touch_input):
			return action if touch_input.go_back() != "" else ""
		return ""
	match action:
		"confirm":
			var p = _primary()
			if p[1] == null:
				return ""
			p[1].call()
		"cancel":
			if selected_hand == -1 and selected_unit == -1 and attack_group.is_empty() and blocks.is_empty():
				return ""
			_on_clear()
		"select_all":
			if watching or game.priority != ME or _defending() or not game.can_attack(ME):
				return ""
			_on_select_all()
		"undo":
			if not undo_allowed():
				return ""
			undo()
		"redo":
			if redo_stack.is_empty():
				return ""
			redo()
		"skip":
			if not can_skip():
				return ""
			skip()
		"log":
			_on_toggle_log()
		_:
			var i = int(action.trim_prefix("hand_")) - 1
			if watching or i < 0 or i >= game.players[ME]["hand"].size():
				return ""
			use_hand_card(i)   # a key plays, as a click does
	return action

func show_packs():
	if packs_ui == null:
		packs_ui = load(PACKS_SCREEN).new(self)
	packs_ui.show()

func show_cards():
	if cards_ui == null:
		cards_ui = load(CARDS_SCREEN).new(self)
	cards_ui.show()

func show_sandbox():
	if sandbox_ui == null:
		sandbox_ui = load(SANDBOX_SCREEN).new(self)
	sandbox_ui.show()

# ---------- sandbox tools in battle ----------
func sandbox_do(op, side, extra = {}):
	redo_stack = []
	undo_mark = {}
	var action = {"type": "sandbox", "player": side, "op": op}
	action.merge(extra)
	if not game.apply(action):
		message = "That tool can't be used right now."
	else:
		message = ""
		_reset_selection()
	_advance()

func sandbox_reset():
	start_config(battle_config, seed_used)

# Restarts the battle with the same seed and plays the recorded actions back one by one.
func sandbox_replay():
	var actions = game.history.duplicate(true)
	var hotseat = not ai_enabled
	var config = battle_config.duplicate(true)
	config["hotseat"] = true
	start_config(config, seed_used)
	battle_config["hotseat"] = hotseat
	replay_queue = actions
	message = "Replaying %d action(s)..." % actions.size()
	_refresh()
	if is_inside_tree():
		get_tree().create_timer(step_delay).timeout.connect(replay_step)

func replay_step():
	if replay_queue.is_empty() or screen != "combat":
		return
	if not game.apply(replay_queue.pop_front()):
		replay_queue = []
		message = "Replay stopped: an action no longer applies."
	elif replay_queue.is_empty():
		message = "Replay finished."
		if not watching:
			ai_enabled = not battle_config.get("hotseat", false)
	_refresh()
	if not replay_queue.is_empty() and is_inside_tree():
		get_tree().create_timer(max(0.05, enemy_wait()) if watching else step_delay).timeout.connect(replay_step)

func state_text():
	var lines = ["Round %d   phase %s   priority P%d   seed %d" % [game.round_num, game.phase, game.priority, seed_used]]
	for p in range(2):
		var pl = game.players[p]
		lines.append("")
		lines.append("P%d %s  Nexus %d/%d  mana %d/%d  spell %d  deck %d  token %s" % [p, "(you)" if p == ME else "", pl["nexus"], pl["max_nexus"],
			pl["mana"], pl["gems"], pl["spell_mana"], pl["deck"].size(), str(pl["attack_token"])])
		var hand = []
		for id in pl["hand"]:
			hand.append(db.cards[id]["name"])
		lines.append("  hand: " + ", ".join(PackedStringArray(hand)))
		for u in pl["board"]:
			lines.append("  [%d] %s %d/%d%s %s" % [u["uid"], game.card(u["card"])["name"], game.power_of(u), game.health_of(u),
				" dmg %d" % u["damage"] if u["damage"] > 0 else "", str(game.keywords_of(u))])
		for l in pl["landmarks"]:
			lines.append("  [%d] %s countdown %d" % [l["uid"], game.card(l["card"])["name"], l["countdown"]])
		if not pl["powers"].is_empty():
			lines.append("  powers: " + str(pl["powers"]))
		if not pl["counters"].is_empty():
			lines.append("  counters: " + str(pl["counters"]))
	lines.append("")
	lines.append("Spell stack (top last): " + (str(game.stack) if not game.stack.is_empty() else "empty"))
	lines.append("Pending triggers: %d" % game.events.size())
	for e in game.events:
		lines.append("  " + str(e).left(160))
	lines.append("Attacks: " + (str(game.attacks) if not game.attacks.is_empty() else "none"))
	lines.append("Actions so far: %d" % game.history.size())
	return "\n".join(PackedStringArray(lines))

func _reset_selection():
	selected_hand = -1
	picked_targets = []
	selected_unit = -1
	mulligan_pick = []
	attack_group = {}
	blocks = {}

func _ai_must_act():
	if not ai_enabled or game.phase == "over" or game.error != "":
		return false
	if game.phase == "mulligan":
		return not game.players[FOE]["mulligan_done"]
	return game.priority == FOE

# How hard the AI plays: the battle's own "ai_level" if it sets one, else the player's setting.
func ai_level(enemy_cfg):
	var level = enemy_cfg.get("ai_level", profile.get("settings", {}).get("ai_difficulty", PowerFantasy.DEFAULT_AI))
	# Power dials (enemy rule ai_level): the Enemies dial's step sets the lowest AI level its battles play at.
	var floor_level = game.dial_rule(1, "ai_level") if game != null and not enemy_cfg.has("ai_level") else null
	var order = ["easy", "normal", "hard"]
	if floor_level != null and order.find(str(floor_level)) > order.find(str(level)):
		level = str(floor_level)
	return level

# Watching enemy turns: in the running game the AI makes one move at a time with a pause between moves.
# Tests and the headless tools are not in the scene tree, so the AI acts at once there.
const ENEMY_PACES = {"instant": 0.0, "fast": 0.3, "normal": 0.6, "slow": 1.0}
var ai_busy = false
var ai_token = 0

# The next enemy move waits for this move's animations to finish (plus a beat to read them): each move rebuilds the
# battle screen, and that cut every animation still playing short (Thomas, 2.2: a full board's attack stopped half
# way, and plays went by too fast to follow at 1x). fx_end_ms: when the last planned animations end (ticks msec).
var fx_end_ms = 0
const READ_BEAT = 0.35     # seconds after the animations before the enemy moves again (shorter at a higher battle speed)
const FX_WAIT_MAX = 6.0    # never wait longer than this for one move's animations

# Seconds until this move's animations have played out (0 outside the scene tree, so tests never wait).
func fx_left() -> float:
	if not is_inside_tree() or fx_end_ms <= 0 or effects_level() == "off":
		return 0.0
	return min(FX_WAIT_MAX, max(0.0, (fx_end_ms - Time.get_ticks_msec()) / 1000.0))

# How long before the enemy's (or a replay's) next move: its pace, or the animations still playing and a beat.
func enemy_wait() -> float:
	var left = fx_left()
	return max(playback_delay(), left + READ_BEAT / battle_speed()) if left > 0.0 else playback_delay()

func _paced():
	return is_inside_tree() and ai_enabled and not skip_pending and ENEMY_PACES.get(profile.get("settings", {}).get("enemy_pace", "normal"), 0.6) > 0.0

func _ai_step(token):
	ai_busy = false
	if token != ai_token or game == null or screen != "combat" or not _ai_must_act():
		return
	var action = ai.choose(game, FOE)
	if not _apply_with_sound(action):
		message = "AI produced an illegal action: " + str(action)
	elif not game.log_lines.is_empty():
		message = "Enemy: " + str(game.log_lines[-1])
	_advance()

func _advance():
	var guard = 0
	var paced = _paced()
	var ai_due = false      # the enemy moves next: its timer starts once this move's animations are planned (_refresh)
	var block_due = false   # the same for the pause after the enemy blocks
	var answer_due = false  # and for the look at an enemy spell you can't answer (answer_window.gd)
	# The AI acts until it is your move; with Auto pass on, moves where you can do nothing are passed for you.
	while guard < 120:
		guard += 1
		if _ai_must_act():
			if paced:
				if not ai_busy:
					# a fresh token, so a timer left over from before a Skip does nothing
					ai_token += 1
					ai_busy = true
					ai_due = true
				break
			var action = ai.choose(game, FOE)
			if not _apply_with_sound(action):
				message = "AI produced an illegal action: " + str(action)
				break
			continue
		if _auto_pass_due():
			if paced and block_pause_due():
				# the enemy has just blocked: hold the fight in the lanes for a beat so you see who blocks whom
				block_pause_step = game.history.size()
				block_due = true
				break
			if paced and answer_pause_due():
				# an enemy spell you can't answer: it stands on the stack for a beat before it lands (answer_window.gd)
				answer_pause_step = game.history.size()
				answer_due = true
				break
			if not game.apply({"type": "pass", "player": ME}):
				break
			continue
		break
	skip_pending = false
	var won_run_battle = false
	if game.phase == "over" and not recorded:
		recorded = true
		won_run_battle = run != null and game.winner == ME and not watching
		if battle_config.has("puzzle"):
			Puzzles.note_try(profile, battle_config["puzzle"], game.winner == ME)
			saves.save(PROFILE, profile)
		elif not game.sandbox and ai_enabled and tutorial == null:
			if game.winner == 0:
				profile["wins"] += 1
			elif game.winner == 1:
				profile["losses"] += 1
			_record_battle_goals()
			saves.save(PROFILE, profile)
		if not watching and tutorial == null and not battle_config.has("puzzle"):
			_record_match()
		if not watching and battle_config.get("source", "") == "tournament":
			menus.tournament().battle_over(battle_config, game.winner)
	if not ai_enabled and game.phase != "over":
		_hotseat_swap()
	if run != null:
		run.record_combat(game.history)
		save_run()
	_refresh()
	if ai_due:
		get_tree().create_timer(enemy_wait()).timeout.connect(_ai_step.bind(ai_token))
	if block_due:
		get_tree().create_timer(max(BLOCK_PAUSE / battle_speed(), fx_left())).timeout.connect(_after_block_pause.bind(game, block_pause_step))
	if answer_due:
		get_tree().create_timer(max(AnswerWindow.ANSWER_PAUSE / battle_speed(), fx_left() + READ_BEAT / battle_speed())).timeout.connect(_after_block_pause.bind(game, answer_pause_step))
	if won_run_battle:
		_queue_auto_continue()

# When the enemy blocks your attack and Auto pass would resolve the fight at once, the blockers first stand in the
# lanes across from your attackers for BLOCK_PAUSE seconds (shorter at a higher battle speed), so a block is never
# invisible (Thomas, 0.35 playtest: "the enemy does not block").
const BLOCK_PAUSE = 0.9
var block_pause_step = -1

func block_pause_due():
	if game == null or game.phase != "combat_response" or game.attacking_player != ME or not game.stack.is_empty():
		return false
	if block_pause_step == game.history.size() or effects_level() == "off":
		return false
	return game.attacks.any(func(a): return a["blocker"] != -1)

# The answer window (answer_window.gd; Settings > Gameplay "Answer window": auto, always or off).
var answer_pause_step = -1

func answer_window_mode() -> String:
	return str(SettingsModel.value(profile.get("settings", {}), "answer_window"))

# Whether Auto pass should first show the enemy's spell on the stack for a beat: you can't answer it (else Auto pass
# would not pass at all), the mode is "auto" and battle effects are on. Once per move.
func answer_pause_due():
	if game == null or game.stack.is_empty() or answer_window_mode() != "auto" or effects_level() == "off":
		return false
	if answer_pause_step == game.history.size():
		return false
	return AnswerWindow.state(game, ME).get("kind", "") == "spell"

func _after_block_pause(for_game, step):
	if not is_same(game, for_game) or screen != "combat" or game.history.size() != step:
		return   # you moved yourself, skipped, or left the battle meanwhile
	_advance()

# After a won adventure battle the run carries on by itself (to the rewards, then the map) once the victory has
# shown: the battle's last animations, then WIN_PAUSE seconds (shorter at a higher battle speed). Settings >
# Gameplay "Go on after a win" switches it off; CONTINUE on the round ring still goes on at once.
const WIN_PAUSE = 2.0

func auto_continue_on():
	return SettingsModel.value(profile.get("settings", {}), "auto_continue")

func auto_continue_delay():
	var fx = min(BattleFx.duration(last_fx_plan), 3.0) if not last_fx_plan.is_empty() and effects_level() != "off" else 0.0
	return fx + WIN_PAUSE / battle_speed()

func _queue_auto_continue():
	if not is_inside_tree() or not auto_continue_on():
		return
	get_tree().create_timer(auto_continue_delay()).timeout.connect(_auto_continue.bind(battle_serial))

func _auto_continue(serial):
	if serial != battle_serial or screen != "combat" or run == null or game == null or game.phase != "over" or game.winner != ME:
		return
	_on_battle_done()

# ---------- playback: speed, skip, effects, sound ----------
const SPEEDS = ["slow", "normal", "fast", "instant"]
const EFFECTS = ["full", "reduced", "off"]

func playback_speed():
	var v = str(profile.get("settings", {}).get("enemy_pace", "normal"))
	return v if SPEEDS.has(v) else "normal"

# Seconds between enemy moves and between replay steps (shorter at a higher battle speed).
func playback_delay():
	return ENEMY_PACES.get(playback_speed(), 0.6) / battle_speed()

# The battle speed multiplier (settings "battle_speed": 1x, 2x or 3x).
func battle_speed() -> float:
	return SettingsModel.battle_speed(profile.get("settings", {}))

func cycle_battle_speed():
	_set_setting("battle_speed", SettingsModel.next_battle_speed(SettingsModel.value(profile.get("settings", {}), "battle_speed")))
	_refresh()

# How much animation battles show: "full", "reduced" (no bounces or splash) or "off".
func effects_level():
	var v = str(profile.get("settings", {}).get("effects", "full"))
	v = v if EFFECTS.has(v) else "full"
	# Reduce motion keeps flashes and fades but drops lunges, fly-ins and shakes.
	if v == "full" and profile.get("settings", {}).get("reduced_motion", false):
		return "reduced"
	return v

# The Power Fantasy level id from the settings (adventures and encounters use it; see power_fantasy.gd).
func power_fantasy():
	var v = str(profile.get("settings", {}).get("power_fantasy", PowerFantasy.DEFAULT))
	if db.power_levels.has(v):
		return v
	return PowerFantasy.DEFAULT if db.power_levels.has(PowerFantasy.DEFAULT) else PowerFantasy.NORMAL

# The power dials from the settings, resolved for a battle (power_dials.gd); {} for the classic settings.
# tier: a difficulty tier id (PowerDials.tier_for) whose own panel goes on top (adventure battles).
func power_dials(tier = "") -> Dictionary:
	return PowerDials.resolve(db, PowerDials.choice(db, profile.get("settings", {})), tier)

# The quick power switch (battle menu, adventure pages): Balanced <-> Power Fantasy, from the next battle on.
func toggle_balanced():
	PowerDials.toggle_balanced(db, profile["settings"])
	if run != null:
		run.set_power_dials(power_dials())
	save_profile()
	if screen == "combat":
		_refresh()

# "Balanced" or "Power Fantasy" (or another preset's name, "Custom", "Classic") for the quick switch's label.
func power_preset_name() -> String:
	var now = PowerDials.choice(db, profile.get("settings", {}))["preset"]
	if now == PowerDials.CUSTOM:
		return "Custom"
	if now == PowerDials.CLASSIC:
		return "Classic"
	return str(db.power_dials.get(now, {}).get("name", now))

func is_balanced() -> bool:
	return PowerDials.choice(db, profile.get("settings", {}))["preset"] == PowerDials.BALANCED_PRESET

# The enemy strength modifier from the settings (0.85 = enemy stats and effects at 85%; power_fantasy.gd).
# How power offers lean towards the champion (setting power_offers; AdventureRun.OFFER_STYLES).
func power_offer_style() -> String:
	return str(SettingsModel.value(profile.get("settings", {}), "power_offers"))

func enemy_strength() -> float:
	return PowerFantasy.enemy_strength(SettingsModel.value(profile.get("settings", {}), "enemy_strength"))

func sound_on():
	return not profile.get("settings", {}).get("muted", false)

func _set_setting(key, value):
	profile["settings"][key] = value
	saves.save(PROFILE, profile)
	apply_settings()

func cycle_speed():
	_set_setting("enemy_pace", SPEEDS[(SPEEDS.find(playback_speed()) + 1) % SPEEDS.size()])
	_refresh()

func cycle_effects():
	_set_setting("effects", EFFECTS[(EFFECTS.find(effects_level()) + 1) % EFFECTS.size()])
	_refresh()

func toggle_sound():
	_set_setting("muted", sound_on())
	_refresh()

# Skip: plays the waiting enemy moves (or the rest of a replay) at once.
func can_skip():
	if game == null or screen != "combat":
		return false
	if watching:
		return not replay_queue.is_empty()
	return ai_busy or (_ai_must_act() and game.phase != "over")

func skip():
	if not can_skip():
		return
	if watching:
		while not replay_queue.is_empty():
			if not game.apply(replay_queue.pop_front()):
				replay_queue = []
				message = "Replay stopped: an action no longer applies."
				break
		if message == "":
			message = "Replay finished."
		_refresh()
		return
	ai_busy = false
	ai_token += 1
	skip_pending = true
	_advance()

# ---------- match history ----------
func show_history():
	menus.battles_tab = "history"
	menus.show_battles()

# What kind of battle this is, for the history.
# Back to Battles > Tournament (after a tournament battle); bot matches carry on from there.
func show_tournament():
	menus.battles_tab = "tournament"
	menus.show_battles()
	var tt = menus.tournament()
	if tt.t != null and not tt.t.is_over() and not tt.t.waiting_for_you():
		tt.run()

func _match_kind():
	if run != null:
		return "adventure"
	if game.sandbox:
		return "sandbox"
	if not ai_enabled:
		return "hotseat"
	if encounter_id != "":
		return "set"
	return str(battle_config.get("source", "custom"))

func _side_entry(cfg, side_name, fallback):
	var deck_id = str(cfg.get("deck", ""))
	var cards = cfg.get("cards", []) if typeof(cfg.get("cards")) == TYPE_ARRAY else (db.deck_list(deck_id) if db.decks.has(deck_id) else [])
	var champs = []
	for c in cards:
		var base = CardDB.base_of(c)
		if db.cards.get(base, {}).get("champion", false) and not champs.has(base) and champs.size() < 2:
			champs.append(base)
	var deck_name = str(db.decks[deck_id].get("name", deck_id)) if db.decks.has(deck_id) else ""
	return {"name": side_name if side_name != "" else (deck_name if deck_name != "" else fallback), "deck": deck_id, "deck_name": deck_name, "champions": champs}

# Quests and achievements count every battle against the AI (cards played, spells cast, level-ups...).
func _record_battle_goals():
	if goals == null or watching:
		return
	var champ = run.state.get("champion_id", "") if run != null else ""
	var adv = run.state.get("adventure", "") if run != null else ""
	var mode = run.state.get("mode_id", "") if run != null else ""
	goals.record_battle(game.players[ME]["counters"], game.winner == ME, champ, adv, mode, local_now())
	if girlfriend_on() and ai_enabled:   # Girlfriend mode's silly achievements
		var taken = cheerleader.hints_taken if cheerleader != null else 0
		goals.record_event(GirlfriendMode.battle_stats(game, ME, taken), local_now(), champ, adv, mode)

func _record_match():
	if history == null:
		return
	var cfg = run.encounter_config() if run != null else battle_config
	var kind = _match_kind()
	var names = ["", ""]
	if run != null and db.champions.has(run.state.get("champion", "")):
		names[0] = str(db.champions[run.state["champion"]].get("name", ""))
		names[1] = battle_name
	var entry = {"time": int(Time.get_unix_time_from_system()), "kind": kind, "name": battle_name,
		"sides": [_side_entry(cfg.get("player", {}), names[0], "Player 1"), _side_entry(cfg.get("enemy", {}), names[1], "Player 2")],
		"you": -1 if kind == "hotseat" else 0, "winner": game.winner, "rounds": game.round_num, "seed": seed_used,
		"config": cfg.duplicate(true), "actions": game.history.duplicate(true)}
	entry["config"].erase("tutorial")
	entry["config"].erase("auto_keep")
	history.add(entry)

# Plays a recorded battle back from its seed, one action at a time at the playback speed.
func watch_match(m):
	var cfg = m.get("config", {}).duplicate(true)
	if typeof(cfg.get("player")) != TYPE_DICTIONARY or typeof(cfg.get("enemy")) != TYPE_DICTIONARY:
		message = "That battle can't be played back."
		show_history()
		return false
	cfg["hotseat"] = true
	cfg["name"] = "Replay: " + str(m.get("name", "Battle"))
	if not cfg.has("rules"):
		cfg["rules"] = 1   # recorded before rules versions: replay it under the rules it was played with
	start_config(cfg, int(m.get("seed", 1)))
	watching = true
	recorded = true
	ME = 0
	FOE = 1
	replay_queue = m.get("actions", []).duplicate(true)
	message = ""
	_refresh()
	if is_inside_tree() and not replay_queue.is_empty():
		get_tree().create_timer(max(0.05, enemy_wait())).timeout.connect(replay_step)
	return true

# ---------- undo, redo and auto pass ----------
var redo_stack = []    # your undone moves, newest last
var undo_mark = {}     # the state just before your last move (UndoGuard.mark), for Take back in adventures

# Undo works in free battles (Battles, Play local, sandbox, studio playtests), and in adventures when the
# "Full undo in adventures" setting is on. It rebuilds the battle from its seed and replays every move but your last.
# Otherwise adventures offer Take back (setting "take_back", on by default): one step, only while the move revealed
# nothing and the enemy has not answered it (src/ui/undo_guard.gd).
func undo_allowed():
	if game == null or screen != "combat" or not replay_queue.is_empty() or watching:
		return false
	if run != null and not profile.get("settings", {}).get("undo_in_runs", false):
		return take_back_on() and UndoGuard.safe_index(game, undo_mark, ME) >= 0
	return _last_own_action() >= 0

# True when this battle uses the one-step Take back instead of full undo.
func take_back_mode():
	return run != null and not profile.get("settings", {}).get("undo_in_runs", false)

func take_back_on():
	return SettingsModel.value(profile.get("settings", {}), "take_back")

func _is_own(action):
	if action.get("type", "") == "sandbox" or not ai_enabled:
		return true
	return int(action.get("player", -1)) == ME

func _last_own_action():
	for i in range(game.history.size() - 1, -1, -1):
		if _is_own(game.history[i]):
			return i
	return -1

func undo():
	if not undo_allowed():
		return
	var hist = game.history.duplicate(true)
	var i = UndoGuard.safe_index(game, undo_mark, ME) if take_back_mode() else _last_own_action()
	redo_stack.append(hist[i])
	_rebuild(hist.slice(0, i))
	undo_mark = {}   # one step: the move before this one stays played
	message = "Move taken back." if take_back_mode() else "Move undone."
	_advance()

func redo():
	if redo_stack.is_empty() or game == null:
		return
	var action = redo_stack.pop_back()
	undo_mark = UndoGuard.mark(game, ME)
	if game.apply(action):
		message = ""
		_reset_selection()
	else:
		redo_stack = []
		message = "That move can't be redone now."
	_advance()

# Plays the battle again from its seed up to the given moves.
func _rebuild(actions):
	_reset_animation_memory()
	var cfg = run.encounter_config() if run != null else battle_config
	var seed_value = int(run.state["combat"]["seed"]) if run != null else seed_used
	game = Combat.new(db, seed_value)
	game.setup(cfg)
	for a in actions:
		if not game.apply(a):
			push_warning("Undo could not replay a move.")
			break
	ai_token += 1
	ai_busy = false
	_reset_selection()

func auto_pass_on():
	return SettingsModel.value(profile.get("settings", {}), "auto_pass")

func set_auto_pass(on):
	profile["settings"]["auto_pass"] = on
	save_profile()
	_advance()

# Auto pass skips your move only when nothing in hand can be played and no unit can attack.
# Choosing blockers is always left to you.
func _auto_pass_due():
	if not auto_pass_on() or not ai_enabled or not replay_queue.is_empty():
		return false
	if game.phase == "over" or game.phase == "mulligan" or game.priority != ME or not game.choices.is_empty() or game.error != "":
		return false
	if game.phase == "block" and game.stack.is_empty() and game.attacking_player != ME:
		return false
	# Answer window "always": every enemy spell, attack and block waits for you (answer_window.gd)
	if answer_window_mode() == "always" and not AnswerWindow.state(game, ME).is_empty():
		return false
	if game.can_attack(ME):
		return false
	for a in game.legal_actions(ME):
		if a["type"] == "play":
			return false
	return true

# The sound a move makes: a unit or landmark lands with a chime, a spell sparkles, attacks swoosh.
func _action_sound(action):
	match action.get("type", ""):
		"play":
			var p = int(action.get("player", 0))
			var i = int(action.get("index", -1))
			if game != null and i >= 0 and i < game.players[p]["hand"].size():
				var t = game.card(game.players[p]["hand"][i]).get("type", "unit")
				if t == "spell":
					return Sound.spell_sound(game.card(game.players[p]["hand"][i]).get("speed", ""))
				return "play" if t == "equipment" else "summon"
		"attack":
			return "attack"
		"block":
			return "block" if not action.get("blocks", {}).is_empty() else ""
		"pass":
			return "pass"
		"mulligan":
			return "draw"
		"choose":
			return "click"
	return ""

func _apply_with_sound(action):
	var name = _action_sound(action)
	var layer = _play_layer_sound(action)
	var ok = game.apply(action)
	if ok and sound != null:
		if name != "":
			sound.play(name)
		if layer != "":
			sound.play(layer)
	return ok

# The sound on top of a card being played: a champion's own sting, else its region's or set's accent.
func _play_layer_sound(action) -> String:
	if action.get("type", "") != "play" or game == null:
		return ""
	var p = int(action.get("player", 0))
	var i = int(action.get("index", -1))
	if i < 0 or i >= game.players[p]["hand"].size():
		return ""
	var id = game.players[p]["hand"][i]
	var c = game.card(id)
	if c.get("champion", false):
		return "champ:" + str(CardDB.base_of(id))
	var region = str(c.get("region", ""))
	return "theme:" + region if region != "" else ""

# Every champion card in a battle, so their stings can be made before they are first played.
func _battle_stings() -> Array:
	var out = []
	if game == null:
		return out
	for p in range(2):
		for zone in ["hand", "deck"]:
			for id in game.players[p].get(zone, []):
				var name = "champ:" + str(CardDB.base_of(id))
				if not out.has(name) and game.card(id).get("champion", false):
					out.append(name)
	return out

# Sounds for what the last moves changed: Nexus damage, hurt units, deaths, level-ups and the result.
func _sounds_from_changes():
	if sound == null or game == null:
		return
	for p in range(2):
		if last_nexus[p] >= 0 and game.players[p]["nexus"] < last_nexus[p]:
			sound.play("nexus")
			break
	var alive = {}
	var hurt = false
	for p in range(2):
		for u in game.players[p]["board"]:
			alive[u["uid"]] = true
			if last_health.has(u["uid"]) and game.health_of(u) < last_health[u["uid"]]:
				hurt = true
	if hurt:
		sound.play("hit")
	for uid in last_health:
		if not alive.has(uid):
			sound.play("death")
			break
	if log_seen < 0 or log_seen > game.log_lines.size():
		log_seen = game.log_lines.size()
		over_sounded = game.phase == "over"
	for i in range(log_seen, game.log_lines.size()):
		if str(game.log_lines[i]).begins_with("Level up"):
			sound.play("level_up")
			break
	log_seen = game.log_lines.size()
	if is_same(fx_game, game):
		var snap = BattleFx.snapshot(game)
		for e in game.fx.slice(fx_seen):
			# the champion's own level-up sting over the shared level-up sound
			if e is Dictionary and str(e.get("t", "")) == "level_up" and str(e.get("card", "")) != "":
				sound.play("champ_up:" + str(CardDB.base_of(e["card"])))
				break
		for name in BattleSounds.moments(fx_before, snap, last_stack, game.stack.size(), game.fx.slice(fx_seen)):
			if name == "keyword":
				# a keyword gained sounds like that keyword
				var kw = BattleSounds.gained_keyword(fx_before, snap)
				name = "kw:" + kw if kw != "" else name
			sound.play(name)
	if game.phase == "over" and not over_sounded:
		over_sounded = true
		# with music loaded, the victory and defeat stingers are the sound of the result
		if music_lib == null or not music_lib.has_music():
			sound.play("victory" if game.winner == ME else "defeat")

func _do(action):
	if watching:
		return
	if surge_off and action.get("type", "") == "play" and int(action.get("player", -1)) == ME:
		action = action.duplicate()
		action["surge"] = false   # Combat._play skips the extra Surge cost
	redo_stack = []
	undo_mark = UndoGuard.mark(game, ME)
	play_origin = {}
	if action.get("type", "") == "play" and int(action.get("player", -1)) == ME:
		var hi = int(action.get("index", -1))
		if hi >= 0 and hi < hand_widgets.size() and is_instance_valid(hand_widgets[hi]) and hi < game.players[ME]["hand"].size():
			play_origin = {"card": game.players[ME]["hand"][hi], "rect": hand_widgets[hi].get_global_rect()}
	if _apply_with_sound(action):
		message = ""
		_reset_selection()
	else:
		message = "That action is not legal right now."
		selected_hand = -1
		picked_targets = []
	_advance()

# A sound effect from a screen (adventure stops, rewards, the shop).
func sfx(name):
	if sound != null:
		sound.play(name)

# ---------- music ----------
# Screens ask for music whenever they redraw; the check runs once at the end of the frame, after the screen has
# set ui.screen and the run status. The same moment (key) never restarts its track.
func _queue_music():
	if _music_queued or not is_inside_tree():
		return
	_music_queued = true
	call_deferred("update_music")

func update_music():
	_music_queued = false
	if music == null or music_lib == null:
		return
	var req = music_request()
	if req["key"] == music.current_key or (not music.pending.is_empty() and music.pending["key"] == req["key"]):
		return
	music.request(req["key"], music_lib.track_for(req["ctx"]), req["wait"])

# ---------- painted backgrounds ----------
# Like music: screens ask on every redraw and the choice is made at the end of the frame.
var backdrop_picture = ""   # a picture the adventure choice asks for (used only on that screen)

func _queue_backdrop():
	if _backdrop_queued or not is_inside_tree():
		return
	_backdrop_queued = true
	call_deferred("update_backdrop")

func update_backdrop():
	_backdrop_queued = false
	if backdrop == null or backgrounds == null:
		return
	backdrop.animate = is_inside_tree() and effects_level() != "off"
	var on = profile == null or profile.get("settings", {}).get("backgrounds", true)
	# the adventure choice shows the chosen leg's or adventure's own picture (src/ui/adventure_picker.gd)
	var own = backdrop_picture if screen == "choose_adventure" else ""
	if screen == "combat" and game != null:
		# PoC layout (2026-12-08): the battle table stands in the region's painting (backgrounds.json picks it for the
		# battle's region or adventure); with paintings off it stands in the night sky as before
		if background != null:
			background.set_mood("nebula")
		backdrop.show_picture(backgrounds.pick(backdrop_context()).get("path", "") if on else "", BATTLE_PAINTING_W)
		return
	if screen == "constellation":
		# the constellation hangs in astralab's night sky: a nebula, no painting (Realmsworn 2.0)
		if background != null:
			background.set_mood("nebula")
		backdrop.show_picture("")
		return
	if screen == "menu":
		# astralab's home: the galaxy, no painting
		if background != null:
			background.set_mood("home")
		backdrop.show_picture("")
		return
	if astral_page():
		# astralab-style pages (library, battles, studio, settings...): the plain navy page, no painting
		if background != null:
			background.set_mood("page")
		backdrop.show_picture("")
		return
	backdrop.show_picture((own if own != "" else backgrounds.pick(backdrop_context()).get("path", "")) if on else "")

const BATTLE_PAINTING_W = 960   # the battle's painting is dimmed and mostly under the table: half size saves video memory
# The night sky stops drawing while an opaque painting covers it (Backdrop.behind / refresh_cover, every screen;
# Thomas, 2026-12-08: "performance is king").

# Pages drawn on astralab's plain navy page rather than a painting (adventure pages keep their paintings).
const ASTRAL_PAGES = ["cards", "battles", "sandbox", "studio", "settings", "packs", "tutorials", "credits", "codex",
	"high_scores", "cosmetics"]
func astral_page() -> bool:
	return screen in ASTRAL_PAGES

# What the background should suit now (Backgrounds.candidates ctx).
func backdrop_context() -> Dictionary:
	var adv = run.adventure() if run != null else {}
	if screen == "combat" and game != null:
		return {"screen": "battle", "adventure": adv, "region": _battle_region(), "seed": battle_serial}
	if screen == "adventure" and run != null:
		return {"screen": "map", "adventure": adv}
	return {"screen": "menu"}

# The enemy champion's region (else your champion's), for battles outside adventures. The region is the champion
# entry's (MusicLibrary.card_region): most champion cards carry none, so until 2.6.2 battles against base, Worlds
# Beyond and Astralab champions played the general battle music and paintings.
func _battle_region() -> String:
	var lib = music_lib if music_lib != null else MusicLibrary.new(db)
	for side in [FOE, ME]:
		var p = game.players[side]
		for zone in ["board", "hand", "deck"]:
			for c in p.get(zone, []):
				var id = str(c.get("card", "")) if c is Dictionary else str(c)
				var r = lib.card_region(id)
				if r != "":
					return r
	return ""

# What should play now: {key, ctx (for MusicLibrary.track_for), wait (true: let a stinger finish first)}.
# Once a victory/defeat stinger has ended on a screen that stays (a battle's result, a finished run), the map or
# menu music comes back instead of silence.
func music_request() -> Dictionary:
	var req = _music_moment()
	if music != null and music.done_key != "" and req["key"] == music.done_key:
		var adv = run.adventure() if run != null else {}
		var slot = "map" if not adv.is_empty() else "menu"
		return {"key": "after:" + req["key"], "ctx": {"slot": slot, "adventure": adv}, "wait": false}
	return req

func _music_moment() -> Dictionary:
	var adv = run.adventure() if run != null else {}
	var aid = str(adv.get("id", run.state.get("adventure", "") if run != null else ""))
	if screen == "combat" and game != null:
		if game.phase == "over":
			var slot = "victory" if game.winner == ME else "defeat"
			return {"key": "%s:%d" % [slot, battle_serial], "ctx": {"slot": slot, "adventure": adv}, "wait": false}
		var ctx = {"slot": "battle", "adventure": adv}
		if run != null and run.state.get("status", "") == "combat":
			var node = run.current_node()
			ctx["node"] = node
			ctx["slot"] = MusicLibrary.battle_slot(adv, node)
			if girlfriend_on():   # softer music: the map's tune for battles (bosses keep theirs)
				ctx["slot"] = GirlfriendMode.soft_slot(ctx["slot"])
		else:
			ctx["encounter"] = battle_config
		if str(adv.get("region", "")) == "":
			ctx["region"] = _battle_region()   # region music outside adventures (MusicLibrary.track_for)
		return {"key": "battle:%d" % battle_serial, "ctx": ctx, "wait": false}
	if screen == "adventure" and run != null:
		var status = run.state.get("status", "map")
		match status:
			"shop", "healer":
				return {"key": "%s:%s" % [status, aid], "ctx": {"slot": status, "adventure": adv}, "wait": true}
			"won", "lost":
				var slot = "victory" if status == "won" else "defeat"
				return {"key": "%s:%d" % [slot, battle_serial], "ctx": {"slot": slot, "adventure": adv}, "wait": true}
		return {"key": "map:" + aid, "ctx": {"slot": "map", "adventure": adv}, "wait": true}
	return {"key": "menu", "ctx": {"slot": "menu"}, "wait": true}

# ---------- widgets ----------
func _clear_screen():
	close_run_viewer()
	if profile != null:
		apply_cosmetics()   # an adventure shows its champion's own card back (looks per champion)
	set_mood("screen")
	_queue_music()
	_queue_backdrop()
	screen_root.modulate.a = 1.0
	for child in screen_root.get_children():
		child.hide()
		child.queue_free()
	UITheme.trim_font_cache()   # letter sheets of sizes the old screens used (memory, ui_theme.gd)
	_fade_in.call_deferred()
	if upright_widen != 0 and screen != _widen_screen:
		upright_widen = 0   # a new screen starts on the upright canvas again
		fit_canvas()
	if UITheme.upright and screen != "combat" and is_inside_tree():
		_widen_serial += 1
		_widen_upright.call_deferred(_widen_serial)

# The upright layout's safety net: a page still wider than the 600 canvas (a dense making or statistics page that
# has no upright arrangement of its own) gets a wider canvas, so it shows whole, smaller, instead of running off
# the side of the screen. The same screen drawn again keeps it; a new screen starts at 600 again.
var upright_widen = 0
var _widen_screen = ""
var _widen_serial = 0
func _widen_upright(serial):
	await get_tree().process_frame
	if serial != _widen_serial or not UITheme.upright or screen == "combat" or screen_root == null:
		return
	var need = int(ceil(screen_root.get_combined_minimum_size().x))
	if need > layout_size.x + 1:
		upright_widen = need
		_widen_screen = screen
		fit_canvas()

# A new screen fades in over a fifth of a second. Battle refreshes (same screen) and Reduce motion do not fade.
var _faded_screen = ""
const SLIDE_IN = 44.0   # pixels a new screen slides in from
func _fade_in():
	if screen == _faded_screen:
		return
	_faded_screen = screen
	if not is_inside_tree() or UITheme.reduced_motion or effects_level() == "off":
		return
	screen_root.modulate.a = 0.0
	sfx(SoundMap.screen_sound(screen))   # astralab's soft swell on a new screen, or the screen's own (sound_map.json)
	# the page owns its tween: a battle redraw swaps and frees the page, and the tween must stop with it
	var t = screen_root.create_tween()
	t.tween_property(screen_root, "modulate:a", 1.0, 0.2 / max(0.25, BattleFx.speed)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	# and slides in a little from the right, the way card roguelikes move between map, battle and rewards
	# (PoC feel part 5); the screen always ends where its layout put it. Only the left and right offsets move:
	# setting `position` on this full-screen control wrote its current size into all four offsets, so a screen
	# that was once taller than the window kept that height for every later screen and pushed bottom buttons
	# (EMBARK, Leave shop) off the screen (0.39, Thomas's phone).
	var root = screen_root
	BattleFx.shift_page(root, "slide", Vector2(SLIDE_IN, 0))
	t.parallel().tween_method(func(v): BattleFx.shift_page(root, "slide", Vector2(v, 0)), SLIDE_IN, 0.0, 0.28 / max(0.25, BattleFx.speed)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if screen != "combat":
		MenuFx.page_arrives(self, 0.28)   # a soft band of light crosses the arriving page (menu_fx.gd)

func _add_label(parent, text, font_size = 15, color = TEXT_COLOR):
	var l = Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", UITheme.fs(font_size))
	l.add_theme_color_override("font_color", color)
	# Short labels beside other controls would otherwise collapse to one letter per line.
	if (parent is HBoxContainer or parent is HFlowContainer or parent is GridContainer) and text.length() < 48 and not text.contains("\n"):
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
	parent.add_child(l)
	return l

func _add_button(parent, text, callback):
	var b = Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(130, 38)
	# Engraved caps suit short labels; sentences and multi-line buttons read better in the body face.
	if text.length() > 26 or text.contains("\n"):
		b.add_theme_font_override("font", ThemeDB.fallback_font)
		b.add_theme_font_size_override("font_size", UITheme.fs(14))
	b.pressed.connect(callback)
	b.pressed.connect(_click.bind(b))
	parent.add_child(b)
	return b

const BACK_WORDS = ["BACK", "LEAVE", "CLOSE", "CANCEL", "STAY"]
const CONFIRM_WORDS = ["START", "EMBARK", "SAVE", "CONFIRM", "PLAY", "CONTINUE", "BEGIN"]

# The sound a button makes: going back sighs away, starting or saving sounds a warm chord, the rest click.
static func click_sound(text = "") -> String:
	var words = str(text).to_upper().strip_edges().replace("\u25c0", "").strip_edges().split(" ", false)
	if words.is_empty():
		return "click"
	if BACK_WORDS.has(words[0]):
		return "back"
	if CONFIRM_WORDS.has(words[0]) and words.size() <= 3:
		return "confirm"
	return "click"

# A button's sound: tabs tick (UITheme.tab marks them), the rest by their label (a button or a label may be given).
func _click(what = ""):
	if sound == null:
		return
	if what is Button:
		sound.play(str(what.get_meta("sfx", "")) if what.has_meta("sfx") else click_sound(what.text))
	else:
		sound.play(click_sound(what))

# Switches and drop-down lists sound wherever they are made (main._ready hooks every new node here).
func _sound_control(node):
	if node is CheckButton or node is CheckBox:
		if not node.toggled.is_connected(_on_switch_sound):
			node.toggled.connect(_on_switch_sound)
	elif node is OptionButton:
		if not node.pressed.is_connected(sfx.bind("open")):
			node.pressed.connect(sfx.bind("open"))
			node.item_selected.connect(func(_i): sfx("pick"))

func _on_switch_sound(_on):
	sfx("toggle")

func _add_strip(parent, height):
	var scroll = ScrollContainer.new()
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.y = height + 12
	parent.add_child(scroll)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.custom_minimum_size.y = height
	scroll.add_child(row)
	return row

func _add_card(parent, text, kind, mark, height, callback, detail):
	var b = Button.new()
	b.text = text
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.custom_minimum_size = Vector2(CARD_WIDTH, height)
	b.add_theme_font_size_override("font_size", 13)
	CardView.style(b, kind, mark)
	b.pressed.connect(callback)
	b.mouse_entered.connect(_on_inspect.bind(detail))
	parent.add_child(b)
	return b

# ---------- combat screen ----------
var last_health = {}    # uid -> health at the previous render, for damage numbers
var last_nexus = [-1, -1]
var last_stack = 0     # spells on the stack at the previous render (a resolve sound when it shrinks)
var seen_units = {}
var unit_widgets = {}   # uid -> CardWidget on the board now
var nexus_widgets = [null, null]
var board_rows = [null, null]   # each side's back row (units not in the fight)
var lane_rows = [null, null]    # each side's attack lane, meeting at the centre line
var unit_drag = {}      # a board unit being dragged into or out of the lane: {uid, side, w, at, grab, dragging}
var fx_before = {}      # BattleFx.snapshot at the previous render
var result_banner = null  # the VICTORY/DEFEAT words while a battle is over (the finishing blow holds them back)
var danger_edges = null   # the red heartbeat at the screen edges while your Nexus is low (BattleJuice.Danger)
var fx_seen = 0         # how much of game.fx the last render has shown
var fx_game = null      # the battle fx_seen belongs to
var last_fx_plan = []   # the animation steps of the latest render (tests read it)
var aim = null          # AimLayer: targeting arrow and drag-to-play
var hand_widgets = []   # hand index -> CardWidget
var hand_holder = null
var target_widgets = {} # uid -> widget for every unit and landmark (arrow snapping, drops)
var _land_rects = {}     # uid -> where each landmark was drawn before the last redraw (flow_fx.gd)
var _mulligan_out = []   # [{card, rect}] the opening cards you swapped, for their flight back to the deck
var enemy_hand_strip = null   # the enemy's fanned card backs (its draws fly there)
var play_origin = {}    # {"card", "rect"} of the card you just played, so it flies from your hand
var restored_hover = null  # a hand card lifted by _restore_hover after a rebuild
var mana_widgets = [null, null]
var deck_piles = [null, null]
var preview = {}        # CombatPreview.predict for the fight you are setting up (drawn by aim_layer.gd)

# Battle redraws: the screen that was showing becomes the returned layer (on top, takes no clicks) and a new,
# empty screen_root takes its place. Moving the old screen's contents to another parent instead made every
# node leave and re-enter the tree, which cost about a third of each redraw.
func _swap_screen_root() -> Control:
	var old = screen_root
	var fresh = MarginContainer.new()
	fresh.set_anchors_preset(Control.PRESET_FULL_RECT)
	for edge in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		fresh.add_theme_constant_override(edge, old.get_theme_constant(edge))
	add_child(fresh)
	move_child(fresh, old.get_index())   # under the old screen, in its place among the layers
	old.z_index = 30
	old.modulate.a = 1.0
	old.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	screen_root = fresh
	return old

func _refresh():
	if screen != "combat":
		return
	# where each unit was drawn, so a unit that has just died can fade out in its old place
	var old_rects = {}
	for uid in unit_widgets:
		var w = unit_widgets[uid]
		if is_instance_valid(w) and w.is_inside_tree():
			old_rects[uid] = w.get_global_rect()
	# and each landmark, so one whose countdown runs out still has its last tick shown where it stood (flow_fx.gd)
	_land_rects = {}
	for uid in target_widgets:
		var w = target_widgets[uid]
		if not unit_widgets.has(uid) and is_instance_valid(w) and w.is_inside_tree():
			_land_rects[uid] = w.get_global_rect()
	unit_widgets = {}
	nexus_widgets = [null, null]
	hand_widgets = []
	choice_widgets = []
	target_widgets = {}
	spot_tiles = []
	# The old screen stays on top until the new one has been laid out and its animations have taken hold,
	# so nothing jumps for a frame (dead units vanishing, survivors in their new slots).
	var stale = null
	if is_inside_tree() and effects_level() != "off" and not fx_before.is_empty() and is_same(fx_game, game):
		stale = _swap_screen_root()
	preview = {} if watching else CombatPreview.predict(game, ME, attack_group, blocks)
	_record_board()
	_keep_fight_lane()
	_clear_screen()
	if stale != null:
		screen_root.modulate.a = 0.0   # the new screen shows when the old one goes
	set_mood("battle")
	if phone_board_wanted() != UITheme.phone_battle:
		fit_canvas()   # from a sandbox battle straight into a normal one (or back): the screen did not change
	_table_dims()
	var layout = VBoxContainer.new()
	layout.add_theme_constant_override("separation", 4)
	screen_root.add_child(layout)
	_top_bar(layout)
	if UITheme.upright:
		_build_upright(layout)   # the upright phone layout: one column, enemy on top, your side under your thumb
	else:
		_build_columns(layout)
	# the framed table under it all (PoC layout): shelves, the slate field in its frame, the gold centre bar
	var bt = BattleTable.new().setup(table_parts, UITheme.phone_battle, plate_acting(ME))
	screen_root.add_child(bt)
	screen_root.move_child(bt, 0)
	_build_overlays()
	if battle_menu_open and is_same(battle_menu_game, game):
		_add_battle_menu()   # over everything else on the table
	else:
		battle_menu_open = false
	if tutorial != null:
		_tutorial_panel()
	_sounds_from_changes()
	_plan_fx(old_rects, stale)
	_start_choice_rise()
	_remember_state()
	if not intro.is_empty():
		if is_inside_tree() and effects_level() == "full":
			_show_intro(intro)
		intro = {}
	render_count += 1

# The sideways battle: the side columns (menu, Nexus gems, your deck and plate | the enemy's deck, mana and the
# dial) either side of the table, the hand under the table.
func _build_columns(layout):
	var cols = HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 10)
	layout.add_child(cols)
	if game.sandbox and show_tools:
		_tools_drawer(cols)
	var left = VBoxContainer.new()
	left.custom_minimum_size.x = LEFT_W
	cols.add_child(left)
	var table = VBoxContainer.new()
	table.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	table.add_theme_constant_override("separation", TABLE_SEP)
	cols.add_child(table)
	var right = VBoxContainer.new()
	right.custom_minimum_size.x = RIGHT_W
	right.add_theme_constant_override("separation", 6)
	cols.add_child(right)
	_build_left(left)
	_build_table(table)
	_build_right(right)

# The upright battle (Thomas, 2026-12-10: one-handed play on a phone held tall): one column, 600 wide.
#   top bar:    the enemy's name plate, chips, AUTO PASS, skip and speed
#   enemy row:  the menu icons over the enemy's deck | the enemy's Nexus gem and mana
#   (any height a tall screen has to spare, so everything you touch stays low, near your thumb)
#   the table:  the enemy's hand, back row and lane, the centre line, your lane and back row, then your hand
#   your row:   your Nexus gem, deck and plate | your mana, the prompt and the small buttons | the dial and your
#               champions' level-up progress
const UPRIGHT_TABLE = {"enemy_hand": 18, "back": 92, "lane": 118, "gap": 3, "sep": 0,
		"board_card": Vector2(113, 82), "lane_card": Vector2(173, 108)}
const UPRIGHT_RING = 104.0
const UPRIGHT_ORB_W = 150
func _build_upright(layout):
	var foe = HBoxContainer.new()
	foe.name = "UprightFoe"
	foe.add_theme_constant_override("separation", 6)
	layout.add_child(foe)
	var tools = VBoxContainer.new()
	tools.add_theme_constant_override("separation", 2)
	foe.add_child(tools)
	var menu_row = HBoxContainer.new()
	menu_row.name = "BattleMenuRow"
	menu_row.add_theme_constant_override("separation", 4)
	tools.add_child(menu_row)
	BattleMenu.bar_left(self, menu_row)
	_deck_pile(tools, FOE)
	var gap = Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foe.add_child(gap)
	var foe_orb = _nexus_orb(FOE)
	foe_orb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foe.add_child(foe_orb)
	var foe_mana = _mana_row(FOE)
	foe_mana.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foe.add_child(foe_mana)
	var room = Control.new()
	room.name = "UprightRoom"
	room.size_flags_vertical = Control.SIZE_EXPAND_FILL
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout.add_child(room)
	var table = VBoxContainer.new()
	table.name = "UprightTable"
	table.add_theme_constant_override("separation", TABLE_SEP)
	layout.add_child(table)
	_build_table(table)
	var mine = HBoxContainer.new()
	mine.name = "UprightMine"
	mine.add_theme_constant_override("separation", 8)
	layout.add_child(mine)
	var a = VBoxContainer.new()
	a.add_theme_constant_override("separation", 2)
	mine.add_child(a)
	a.add_child(_nexus_orb(ME))
	_deck_pile(a, ME)
	var b = VBoxContainer.new()
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_constant_override("separation", 2)
	mine.add_child(b)
	b.add_child(_mana_row(ME))
	var text_w = _content_w() - UPRIGHT_ORB_W - UPRIGHT_RING - 16 - 8
	_prompt_block(b, text_w, PHONE_PROMPT_H)
	var plate_gap = Control.new()
	plate_gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	plate_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(plate_gap)
	_side_plate(b, ME)
	var c = VBoxContainer.new()
	c.add_theme_constant_override("separation", 2)
	mine.add_child(c)
	var holder = CenterContainer.new()
	c.add_child(holder)
	holder.add_child(_pass_ring(UPRIGHT_RING))
	var tracker = ChampionTracker.new().setup(game, ME)   # your champions' level-up progress
	tracker.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	c.add_child(tracker)

# The round button (the dial): its words and what pressing it does come from _primary().
func _pass_ring(ring_d) -> Control:
	var p = _primary()
	var ring = PassRing.new()
	pass_ring_widget = ring
	ring.setup(p[0], p[1] != null and game.error == "", p[2], game.round_num)
	ring.custom_minimum_size = Vector2(ring_d, ring_d)
	if p[1] != null:
		ring.pressed.connect(func(): sfx("dial"))
		ring.pressed.connect(p[1])
	return ring

# The prompt for your move, the spells waiting and the small buttons (Select all, Clear...), `width` wide.
func _prompt_block(box, width, max_h):
	var prompt = _add_label(box, _prompt(), 13, PROMPT_COLOR)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.custom_minimum_size.x = width
	fit_prompt(prompt, width, max_h)
	prompt_label = prompt
	var stack_text = _stack_line()
	if stack_text.strip_edges() != "":
		var st = _add_label(box, stack_text, 11, Color(0.75, 0.65, 1.0))
		st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		st.custom_minimum_size.x = width
	var controls = HFlowContainer.new()
	controls.name = "BattleControls"
	controls.alignment = FlowContainer.ALIGNMENT_CENTER
	controls.add_theme_constant_override("h_separation", 6)
	controls.add_theme_constant_override("v_separation", 6)
	controls.custom_minimum_size.x = width
	box.add_child(controls)
	_build_controls(controls)
	return controls

# Width inside the screen margins: 1252 on the 1280-wide layout, more on wide phones (TouchInput.layout_size).
func _content_w():
	var least = 960.0 if UITheme.phone_battle else 1280.0   # the phone board is laid out 600 tall (at least 960 wide)
	if UITheme.upright:
		least = float(SettingsModel.PHONE_HEIGHT)   # the upright layout: 600 wide
	var w = size.x if is_inside_tree() and size.x >= least else least
	return w - edge_margins[0] - edge_margins[2]

func _table_w():
	if UITheme.upright:
		return _content_w()
	return _content_w() - LEFT_W - RIGHT_W - 20 - ((TOOLS_W + 10) if game != null and game.sandbox and show_tools else 0)

func _bar_button(parent, text, callback):
	var b = _add_button(parent, text, callback)
	var f = UITheme.display(700, 2)
	if f != null:
		b.add_theme_font_override("font", f)
	b.add_theme_font_size_override("font_size", 12)
	b.custom_minimum_size = Vector2(96, 30)
	return b

# The top edge stays clear like a card table: the gear menu and Take back on the left (BattleMenu), the battle's
# name and its rule chips in the middle, Skip and the battle speed on the right.
var battle_menu_open = false
var stack_view = null   # StackView while spells wait to resolve
var battle_menu_game = null   # the battle the open menu belongs to (a new battle starts with it closed)

func toggle_battle_menu():
	battle_menu_open = not battle_menu_open
	battle_menu_game = game
	for c in screen_root.get_children():
		if c.name == "BattleMenu":
			c.hide()
			c.queue_free()
	if battle_menu_open and screen == "combat":
		_add_battle_menu()

func _add_battle_menu():
	for c in screen_root.get_children():
		if c.name == "BattleMenu":
			c.name = "BattleMenuOld"   # a closing one waits to be freed: the new one keeps the name
	screen_root.add_child(BattleMenu.panel(self))

func battle_speed_label():
	return str(SettingsModel.value(profile.get("settings", {}), "battle_speed"))

func _top_bar(box):
	var bar = HBoxContainer.new()
	bar.name = "BattleBar"
	bar.add_theme_constant_override("separation", 8)
	box.add_child(bar)
	_side_plate(bar, FOE)   # PoC layout: the enemy's name plate in the top left corner (the menu buttons sit under it)
	if game.sandbox:
		UITheme.primary(_bar_button(bar, "Close tools" if show_tools else "Tools", _on_toggle_tools))
		_bar_button(bar, "Hide state" if show_state else "State", _on_toggle_state).tooltip_text = "Inspect the game state and the effect queue"
	# The title, chips and seed sit in a clipped box: however many chips there are, the bar can never push the
	# screen wider than the window (on a 1280-wide screen an enemy effect chip pushed the right column off it).
	var rest_box = Control.new()
	rest_box.name = "BarRest"
	rest_box.clip_contents = true
	rest_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rest_box.custom_minimum_size.y = 30
	bar.add_child(rest_box)
	var rest = HBoxContainer.new()
	rest.add_theme_constant_override("separation", 8)
	rest.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rest_box.add_child(rest)
	var title = _add_label(rest, "", 13)   # the enemy's plate names the battle now: a spacer that keeps the chips centred
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.tooltip_text = title.text   # a squeezed title ends in "...": the whole name shows on hover or a held finger
	title.mouse_filter = Control.MOUSE_FILTER_PASS
	_effect_chip(rest)
	_intent_chip(rest)
	_trial_chip(rest)
	_puzzle_chip(rest)
	_din_chip(rest)
	_gambit_chip(rest)
	_move_chip(rest)
	_surge_chip(rest)
	_snare_chip(rest)
	_season_chip(rest)
	_song_chip(rest)
	if game.sandbox:
		var seed_label = _add_label(rest, "Seed %d  -  step %d" % [seed_used, game.history.size()], 11, UITheme.FAINT)
		seed_label.autowrap_mode = TextServer.AUTOWRAP_OFF
		seed_label.custom_minimum_size.x = 130
		seed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if UITheme.phone_battle and ai_enabled and game.phase != "over":
		bar.add_child(_auto_pass_toggle())   # the phone board: the right column has no room left for it
	BattleMenu.bar_right(self, bar)

# Din (Wenna): once the Wyrm has stirred, the shared meter shows in the top bar; red when one more card could wake it.
func _din_chip(bar) -> Variant:
	if game == null or game.din < 0:
		return null
	var chip = Button.new()
	chip.text = "DIN %d / %d" % [game.din, game.DIN_WAKE]
	chip.focus_mode = Control.FOCUS_NONE
	UITheme.chip(chip, false)
	chip.add_theme_color_override("font_color", Color(1.0, 0.45, 0.4) if game.din >= game.DIN_WAKE - 6 else Color(0.6, 0.85, 1.0))
	var text = "Din\nEvery card played adds its cost to the Din (Hushed cards add none, Clamour adds more). When it reaches %d the Wyrm wakes: 6 damage to the Nexus of whoever played the card, and their two strongest units are Stunned." % game.DIN_WAKE
	chip.tooltip_text = text
	chip.mouse_entered.connect(_on_inspect.bind(text))
	chip.pressed.connect(_on_inspect.bind(text))
	chip.name = "DinChip"
	bar.add_child(chip)
	return chip

# Seasons (Almer): the Wheel's current season, once it has started.
func _season_chip(bar) -> Variant:
	if game == null or game.season < 0:
		return null
	var chip = Button.new()
	chip.text = game.SEASONS[game.season].to_upper()
	chip.focus_mode = Control.FOCUS_NONE
	UITheme.chip(chip, false)
	chip.add_theme_color_override("font_color", [Color(0.6, 1.0, 0.6), Color(1.0, 0.85, 0.4), Color(1.0, 0.6, 0.3), Color(0.7, 0.9, 1.0)][game.season])
	chip.tooltip_text = "The Wheel of seasons turns one step at each Round Start: Spring, Summer, Autumn, Winter."
	chip.name = "SeasonChip"
	bar.add_child(chip)
	return chip

# Cadence (Kesh): last round's song, so you can see which card type is On the Beat next.
func _song_chip(bar) -> Variant:
	if game == null or not _deck_has_cadence():   # any deck lands a beat by chance: only Cadence decks show it
		return null
	var last = game.players[ME].get("song_last", [])
	var i = game.players[ME].get("song", []).size()
	if i >= last.size():
		return null
	var chip = Button.new()
	chip.text = "NEXT BEAT: " + str(last[i]).to_upper()
	chip.focus_mode = Control.FOCUS_NONE
	UITheme.chip(chip, false)
	chip.add_theme_color_override("font_color", Color(1.0, 0.55, 0.45))
	chip.tooltip_text = "Cadence: a card of this type is On the Beat (it matches the card you played in this place last round)."
	chip.name = "SongChip"
	bar.add_child(chip)
	return chip

func _deck_has_cadence():
	var ids = game.players[ME]["hand"] + game.players[ME]["deck"]
	for u in game.players[ME]["board"]:
		ids.append(u.get("card", ""))
	for id in ids:
		if game.db.cards.has(id) and str(game.card(id).get("text", "")).contains("On the Beat"):
			return true
	return false

# Your own secret Gambit calls this round (the enemy's stay hidden).
func _gambit_chip(bar) -> Variant:
	if game == null or game.players[ME].get("gambits", []).is_empty():
		return null
	var names = []
	for gb in game.players[ME]["gambits"]:
		names.append(str(game.card(gb["call"])["name"]).replace("Call: ", ""))
	var chip = Button.new()
	chip.text = "GAMBIT: " + ", ".join(PackedStringArray(names)).to_upper()
	chip.focus_mode = Control.FOCUS_NONE
	UITheme.chip(chip, false)
	chip.add_theme_color_override("font_color", UITheme.GOLD)
	chip.tooltip_text = "Your secret calls. Each one that comes true pays at Round End."
	chip.name = "GambitChip"
	bar.add_child(chip)
	return chip

# Your champion's Signature Move (Combat.can_move, Ilyo): a gold chip in the top bar while that champion is on the
# board; press it to use the move (once a round, it costs mana). Greyed out when it can't be used right now.
func _move_chip(bar) -> Variant:
	if game == null or watching:
		return null
	var mv = game.move_of(ME)
	if mv.is_empty():
		return null
	var chip = Button.new()
	chip.name = "MoveChip"
	chip.text = "MOVE: %s (%d)" % [str(mv.get("name", "Signature Move")).to_upper(), int(mv.get("cost", 0))]
	chip.focus_mode = Control.FOCUS_NONE
	UITheme.chip(chip, game.can_move(ME))
	chip.add_theme_color_override("font_color", UITheme.GOLD)
	chip.disabled = not game.can_move(ME)
	var text = "Signature Move: %s (%d mana, once a round)\n%s" % [mv.get("name", ""), int(mv.get("cost", 0)), str(mv.get("text", ""))]
	chip.tooltip_text = text
	chip.mouse_entered.connect(_on_inspect.bind(text))
	chip.pressed.connect(func(): _do({"type": "move", "player": ME}))
	bar.add_child(chip)
	return chip

# Surge (Ivo): while a card in your hand has Surge, a chip in the top bar says whether its extra cost is paid when
# you play it; press it to turn Surge off (keep the mana) or on again. Off adds "surge": false to your play actions.
func _surge_chip(bar) -> Variant:
	if game == null or watching:
		return null
	var any = false
	for id in game.players[ME]["hand"]:
		if game.card(id).has("surge"):
			any = true
			break
	if not any:
		return null
	var chip = Button.new()
	chip.name = "SurgeChip"
	chip.text = "SURGE: OFF" if surge_off else "SURGE: ON"
	chip.focus_mode = Control.FOCUS_NONE
	UITheme.chip(chip, not surge_off)
	chip.add_theme_color_override("font_color", UITheme.FAINT if surge_off else UITheme.GOLD)
	var text = ("Surge is off: your Surge cards are played without their extra cost, and without their Surge bonus. Press to turn it on."
		if surge_off else "Surge is on: your Surge cards pay their extra cost for their bonus whenever you have the mana. Press to turn it off.")
	chip.tooltip_text = text
	chip.mouse_entered.connect(_on_inspect.bind(text))
	chip.pressed.connect(func():
		surge_off = not surge_off
		_refresh())
	bar.add_child(chip)
	return chip

# Snares (Brea): the Snares each side has set, as a chip in the top bar. Yours are named on hover or tap; the
# enemy's only show how many there are (which ones stay hidden until they spring).
func _snare_chip(bar) -> Variant:
	if game == null:
		return null
	var mine = game.players[ME].get("snares", [])
	var theirs = game.players[FOE].get("snares", [])
	if mine.is_empty() and theirs.is_empty():
		return null
	var parts = []
	if not mine.is_empty():
		parts.append("YOUR SNARES %d" % mine.size())
	if not theirs.is_empty():
		parts.append("ENEMY SNARES %d" % theirs.size())
	var chip = Button.new()
	chip.name = "SnareChip"
	chip.text = " / ".join(PackedStringArray(parts))
	chip.focus_mode = Control.FOCUS_NONE
	UITheme.chip(chip, false)
	chip.add_theme_color_override("font_color", Color(0.62, 0.85, 0.5))
	var lines = []
	for id in mine:
		lines.append("%s: %s" % [game.card(id).get("name", ""), str(game.card(id).get("text", "")).replace("Snare: ", "")])
	var text = "Snares are set face down and spring by themselves."
	if not lines.is_empty():
		text += "\nYour Snares:\n" + "\n".join(PackedStringArray(lines))
	if not theirs.is_empty():
		text += "\nThe enemy has %d hidden Snare%s." % [theirs.size(), "" if theirs.size() == 1 else "s"]
	chip.tooltip_text = text
	chip.mouse_entered.connect(_on_inspect.bind(text))
	chip.pressed.connect(_on_inspect.bind(text))
	bar.add_child(chip)
	return chip

# A gold bar down the outer side of an edge card and an EDGE tag at its top corner (Edgeplay hint).
func _edge_mark(size, left) -> Control:
	var box = Control.new()
	box.name = "EdgeMark"
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.size = size
	var bar = ColorRect.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.color = Color(UITheme.GOLD, 0.85)
	bar.size = Vector2(4, size.y - 16)
	bar.position = Vector2(-3 if left else size.x - 1, 8)
	box.add_child(bar)
	var tag = Label.new()
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.text = "EDGE"
	tag.add_theme_font_size_override("font_size", 11)
	tag.add_theme_color_override("font_color", UITheme.GOLD)
	tag.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	tag.add_theme_constant_override("outline_size", 4)
	tag.position = Vector2(4 if left else size.x - 34, -16)
	box.add_child(tag)
	return box

# Edgeplay (Dace): true when a card of yours in hand or on the board cares which hand cards sit at the edges.
func _edgeplay_matters() -> bool:
	if game == null:
		return false
	var ids = game.players[ME]["hand"].duplicate()
	for u in game.players[ME]["board"]:
		ids.append(u.get("card", ""))
	for id in ids:
		var cd = game.card(id)
		for kw in cd.get("keywords", []):
			if str(kw).ends_with("edgeplay"):
				return true
		if JSON.stringify(cd.get("abilities", [])).contains("played_from_edge"):
			return true
	return false

# Enemy intent (src/ui/enemy_intent.gd): what the enemy's powers do at this Round End, at the next Round Start and
# when its Nexus falls to half, as an amber chip in the top bar; hover or tap lists them all.
func _intent_chip(bar) -> Variant:
	if game == null or watching or not ai_enabled:
		return null
	var s = EnemyIntent.summary(game, FOE)
	if s.is_empty():
		return null
	var chip = Button.new()
	chip.name = "IntentChip"
	chip.text = "\u26a0 " + EnemyIntent.chip_text(s)
	chip.focus_mode = Control.FOCUS_NONE
	UITheme.chip(chip, false)
	chip.add_theme_color_override("font_color", Color(1.0, 0.72, 0.35))
	var f = UITheme.symbols()
	if f != null:
		chip.add_theme_font_override("font", f)
	var text = "Enemy intent\n" + EnemyIntent.describe(s)
	chip.tooltip_text = text
	chip.mouse_entered.connect(_on_inspect.bind(text))
	chip.pressed.connect(_on_inspect.bind(text))
	var first = s.get("round_end", s.get("next_round", []))
	if not first.is_empty():
		chip.set_meta("ref_source", first[0]["id"])   # the cards and keywords it names beside it (ref_peek.gd)
	bar.add_child(chip)
	return chip

# The enemy effect of this adventure stop, as a chip in the top bar; hover shows what it does.
# The battle trial you took for this stop: an amber chip with the gold it pays on a win.
func _trial_chip(bar) -> Variant:
	var src = db.ability_source(battle_trial) if battle_trial != "" and run != null else null
	if src == null:
		return null
	var chip = Button.new()
	chip.name = "TrialChip"
	chip.text = "TRIAL: " + str(src["name"]).to_upper()
	chip.focus_mode = Control.FOCUS_NONE
	UITheme.chip(chip, false)
	chip.add_theme_color_override("font_color", Color("#ffb85a"))
	var gold = int(run.state.get("trial", {}).get("gold", 0))
	var text = "Battle trial: %s\n%s\nWin this battle for %d extra gold." % [src["name"], str(src["text"]), gold]
	chip.tooltip_text = text
	chip.mouse_entered.connect(_on_inspect.bind(text))
	chip.pressed.connect(_on_inspect.bind(text))
	chip.set_meta("ref_source", battle_trial)
	bar.add_child(chip)
	return chip

# ---------- puzzles (src/content/puzzles.gd) ----------
# Battles > Puzzles: a set board per champion; win before this round ends.
func show_puzzles():
	menus.battles_tab = "puzzles"
	menus.show_battles()

func start_puzzle(id):
	var pz = Puzzles.find(id)
	if pz == null or not Puzzles.playable(db, pz):
		show_puzzles()
		return
	var cfg = Puzzles.config(pz)
	cfg["puzzle_seed"] = int(pz.get("seed", 1))
	start_config(cfg, int(pz.get("seed", 1)))

# The next unsolved puzzle after this one (in the list's order), or "" when every one is solved.
func next_puzzle() -> String:
	var list = Puzzles.available(db)
	var at = -1
	for i in range(list.size()):
		if list[i]["id"] == battle_config.get("puzzle", ""):
			at = i
	for k in range(1, list.size() + 1):
		var pz = list[(at + k) % list.size()]
		if not Puzzles.is_solved(profile, pz["id"]):
			return pz["id"]
	return ""

# The hint for where you are: the next move of the winning line while your moves so far follow it.
func puzzle_hint() -> String:
	var pz = Puzzles.find(battle_config.get("puzzle", ""))
	if pz == null or game == null:
		return ""
	var steps = pz.get("steps", [])
	var line = pz.get("solution", [])
	var mine = game.history.filter(func(a): return int(a.get("player", -1)) == ME and a.get("type", "") != "mulligan")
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
	if not battle_config.has("puzzle") or game == null:
		return null
	var pz = Puzzles.find(battle_config["puzzle"])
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
	chip.mouse_entered.connect(_on_inspect.bind(goal))
	chip.pressed.connect(_on_puzzle_hint)
	bar.add_child(chip)
	return chip

func _on_puzzle_hint():
	if not battle_config.has("puzzle"):
		return
	Puzzles.note_hint(profile, battle_config["puzzle"])
	save_profile()
	_on_inspect("Hint\n" + puzzle_hint())

func _effect_chip(bar) -> Variant:
	var src = db.ability_source(battle_effect) if battle_effect != "" else null
	if src == null:
		return null
	var chip = Button.new()
	chip.text = "ENEMY EFFECT: " + str(src["name"]).to_upper()
	chip.focus_mode = Control.FOCUS_NONE
	UITheme.chip(chip, false)
	chip.add_theme_color_override("font_color", Color(0.82, 0.6, 1.0))
	var text = "%s\n%s" % [src["name"], str(src["text"])]
	chip.tooltip_text = text
	chip.mouse_entered.connect(_on_inspect.bind(text))
	chip.pressed.connect(_on_inspect.bind(text))
	chip.name = "EffectChip"
	chip.set_meta("ref_source", battle_effect)   # the cards and keywords it names beside it (ref_peek.gd)
	bar.add_child(chip)
	return chip

func _build_left(box):
	# PoC layout (2026-12-08): the menu buttons under the enemy's name plate (which sits top left in the bar), the
	# enemy's Nexus gem just above the gold centre bar and yours just below it, your deck by your back row and your
	# name plate in the bottom left corner
	box.add_theme_constant_override("separation", 0)
	var menu_row = HBoxContainer.new()
	menu_row.name = "BattleMenuRow"
	menu_row.add_theme_constant_override("separation", 4 if UITheme.phone_battle else 8)
	box.add_child(menu_row)
	BattleMenu.bar_left(self, menu_row)
	var top_h = menu_row.get_combined_minimum_size().y
	_spacer(box, CENTRE_Y - 4 - 92 - top_h - _side_lift())
	box.add_child(_nexus_orb(FOE))
	_spacer(box, 8)
	box.add_child(_nexus_orb(ME))
	var gap = Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(gap)
	_deck_pile(box, ME)   # your deck by your back row (the enemy's is top right, by theirs)
	var foot = 2 if UITheme.phone_battle else 4
	_spacer(box, foot)
	box.add_child(ChampionTracker.new().setup(game, ME))   # your champions' level-up progress
	_spacer(box, foot)
	_side_plate(box, ME)

# The phone board with a bigger Screen edge space (Medium, Large) has no slack under the side columns: the Nexus
# orbs and the dial sit up to 24 px above the centre line instead of pushing the page past the screen.
func _side_lift() -> int:
	if UITheme.upright:
		return 0
	return min(_extra_edge_height(), 24) if UITheme.phone_battle else 0

func _spacer(box, h):
	var c = Control.new()
	c.custom_minimum_size.y = max(0, h)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(c)
	return c

const PLATE_LIT = Color(0.45, 0.88, 0.95)   # the acting side's plate rim
const PLATE_FADE = 0.4
const TOKEN_GLOW = Color(1.0, 0.59, 0.2, 0.55)
var plates_lit = [false, false]     # which plates were lit when the table was last drawn (to fade on a change)
var tokens_seen = [false, false]    # which sides held the attack token then (a new token pulses once)

# The side whose move it is: its plate is lit (not while choosing a mulligan or once the battle is over).
func plate_acting(side) -> bool:
	return game != null and game.phase != "over" and game.phase != "mulligan" and game.priority == side

func _light_plate(plate, pill, on, changed):
	var rim_off = Color(0.80, 0.82, 0.92, 0.35)
	var rim_on = Color(PLATE_LIT, 1.0)
	pill.shadow_color = Color(PLATE_LIT, 0.45)
	var animate = changed and is_inside_tree() and effects_level() != "off"
	var from = 0.0 if on else 1.0
	var to = 1.0 if on else 0.0
	var paint = func(v):
		pill.border_color = rim_off.lerp(rim_on, v)
		pill.shadow_size = int(round(10.0 * v))
	if not animate:
		paint.call(to)
		return
	paint.call(from)
	plate.create_tween().tween_method(paint, from, to, PLATE_FADE)

# The attack token glows warm; when it has just come to this side, a ghost of it swells and fades (0.21 s).
func _token_glow(tok, fresh):
	tok.add_theme_constant_override("shadow_outline_size", 6)
	tok.add_theme_constant_override("shadow_offset_x", 0)
	tok.add_theme_constant_override("shadow_offset_y", 0)
	if not fresh or not is_inside_tree() or effects_level() == "off":
		tok.add_theme_color_override("font_shadow_color", TOKEN_GLOW)
		return
	var glow = func(v): tok.add_theme_color_override("font_shadow_color", Color(TOKEN_GLOW, TOKEN_GLOW.a * v))
	glow.call(0.0)
	var t = tok.create_tween()
	t.tween_method(glow, 0.0, 1.0, 0.6)
	var ghost = Label.new()
	ghost.text = tok.text
	ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ghost.add_theme_font_size_override("font_size", tok.get_theme_font_size("font_size"))
	if tok.has_theme_font_override("font"):
		ghost.add_theme_font_override("font", tok.get_theme_font("font"))
	ghost.add_theme_color_override("font_color", UITheme.GOLD_BRIGHT)
	tok.add_child(ghost)
	var pulse = ghost.create_tween()
	pulse.tween_interval(0.0)
	pulse.tween_callback(func():
		ghost.size = tok.size
		ghost.pivot_offset = tok.size / 2.0)
	pulse.tween_property(ghost, "scale", Vector2.ONE * 1.35, 0.21).set_ease(Tween.EASE_OUT)
	pulse.parallel().tween_property(ghost, "modulate:a", 0.0, 0.21).set_ease(Tween.EASE_OUT)
	pulse.tween_callback(ghost.queue_free)

# A side's name plate (PoC layout): a dark bronze-edged plate, the enemy's in the top left corner and yours in the
# bottom left, with the side's region crest, its name and Passed once it has passed. The plate of the side that is
# acting is lit. The attack token is the sword beside that side's mana on the right.
const PLATE_W = LEFT_W
const FOE_PLATE_W = 280
func _side_plate(box, side):
	var pl = game.players[side]
	var plate = PanelContainer.new()
	plate.name = "SidePlate%d" % side
	plate.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	plate.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	plate.custom_minimum_size.x = PLATE_W if side == ME else FOE_PLATE_W   # the enemy's has the bar's room
	var pill = UITheme.box(Color(0.06, 0.05, 0.04, 0.92), Color(0.80, 0.82, 0.92, 0.35), 2, 4)
	var acting = plate_acting(side)
	var was = plates_lit[side]
	plates_lit[side] = acting
	_light_plate(plate, pill, acting, was != acting)
	pill.content_margin_left = 8
	pill.content_margin_right = 8
	pill.content_margin_top = 3
	pill.content_margin_bottom = 3
	plate.add_theme_stylebox_override("panel", pill)
	box.add_child(plate)
	var row = HBoxContainer.new()
	row.custom_minimum_size.y = 26
	row.add_theme_constant_override("separation", 6)
	plate.add_child(row)
	var region = side_region(side)
	if region != "":
		var crest = RegionIcon.make(region, 22)
		crest.name = "PlateCrest%d" % side
		crest.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		crest.tooltip_text = region
		row.add_child(crest)
	var name = _add_label(row, side_name(side), 14)
	name.name = "PlateName%d" % side
	UITheme.heading(name, 14, UITheme.GOLD if pl["attack_token"] and game.phase != "over" else Color("#efe6d6"), 1, 700)
	name.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name.autowrap_mode = TextServer.AUTOWRAP_OFF
	name.clip_text = true
	name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name.tooltip_text = name.text + ("\nHolds the attack token this round" if pl["attack_token"] and game.phase != "over" else "")
	name.mouse_filter = Control.MOUSE_FILTER_PASS
	_plate_prestige(row, side)
	tokens_seen[side] = pl["attack_token"] and game.phase != "over"
	if pl.get("passed", false) or (game.passes >= 1 and game.priority != side and game.phase == "main" and game.stack.is_empty()):
		var passed = _add_label(row, "Passed", 10)
		passed.name = "Passed%d" % side
		passed.add_theme_color_override("font_color", Color("#c9cfe2"))
		var tag = UITheme.box(Color(0.10, 0.12, 0.26, 0.9), Color(0.80, 0.82, 0.92, 0.35), 1, 8)
		tag.content_margin_left = 5
		tag.content_margin_right = 5
		passed.add_theme_stylebox_override("normal", tag)
		passed.size_flags_vertical = Control.SIZE_SHRINK_CENTER

# The name on a side's plate: the enemy is the battle's name; you are your champion in an adventure, else your profile.
func side_name(side) -> String:
	if side == FOE:
		return battle_name if battle_name != "" else "Enemy"
	if not ai_enabled:
		return "Player %d" % (side + 1)
	if run != null and run.state.get("status", "") == "combat":
		var cid = str(run.state.get("champion_id", ""))
		if db.champions.has(cid):
			return str(db.champions[cid].get("name", "You"))
	var pn = str(profile.get("name", "")) if profile != null else ""
	return pn.capitalize() if pn != "" and pn != PROFILE else "You"

# The region crest on a side's plate: the region of that side's first champion card (on the board, in hand, then
# in its deck), as the battle's music and painting pick theirs.
func side_region(side) -> String:
	var p = game.players[side]
	for zone in ["board", "hand", "deck"]:
		for c in p.get(zone, []):
			var id = str(c.get("card", "")) if c is Dictionary else str(c)
			var data = db.cards.get(CardDB.base_of(id), {})
			if data.get("champion", false) and str(data.get("region", "")) != "" and RegionIcon.has_icon(str(data["region"])):
				return str(data["region"])
	return ""

# Prestige on the name plates of an adventure battle (src/ui/prestige_badge.gd): YOU shows the champion's tier (or the
# run's prestige difficulty), ENEMY shows that difficulty only. Nothing outside runs or below Bronze.
func _plate_prestige(row, side):
	if run == null or run.state.get("status", "") != "combat" or watching:
		return
	var cid = str(run.state.get("champion_id", ""))
	var champ_tier = progression.prestige_tier(cid) if db.champions.has(cid) else 0
	var badge = null
	if side == ME:
		var t = champ_tier if champ_tier > 0 else run.prestige_tier()
		if t > 0:
			badge = PrestigeBadge.make(t, str(db.champions.get(cid, {}).get("region", "")), 22.0)
			badge.tooltip_text = "%s prestige" % PrestigeBadge.PrestigeLook.Prestige.tier_name(t)
	elif run.prestige_tier() > 0:
		badge = PrestigeBadge.for_run(run.prestige_tier(), 0, "", 22.0)
	if badge != null:
		badge.name = "PlatePrestige%d" % side
		badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(badge)

func _nexus_orb(side):
	var pl = game.players[side]
	var orb = HudWidgets.nexus(pl["nexus"], pl["max_nexus"], side == FOE)
	if side == ME and ai_enabled:   # your Nexus style (Cosmetics); hotseat keeps the two classic colours
		var nl = cosmetics().look("nexus") if cosmetics() != null else {}
		if girlfriend_on() and cosmetics() != null:   # Girlfriend mode: the Heartlight Nexus
			nl = cosmetics().items.get("nexus_heart", {}).get("look", nl)
		orb.tint = Color(str(nl.get("tint", "#4d9bff")))
		orb.shape = str(nl.get("shape", "gem"))
	nexus_widgets[side] = orb
	if side == FOE and ai_enabled and not watching:   # a boss phase still to come: marked on the enemy Nexus
		var ph = EnemyIntent.phase(game, FOE)
		if not ph.is_empty():
			orb.phase_at = int(ph["at"])
			var names = []
			for e in ph["powers"]:
				names.append("%s: %s" % [e["name"], e["text"]])
			orb.tooltip_text += "\nAt %d health: %s" % [orb.phase_at, "\n".join(PackedStringArray(names))]
	if game.phase == "mulligan":
		orb.modulate = MULLIGAN_DIM   # astralab dims the table while you choose your opening hand
	# Siege spells can aim at a Nexus: it is a target like a unit (arrow snapping, drops, clicks)
	var nid = game.nexus_id(side)
	target_widgets[nid] = orb
	if _is_target(nid):
		orb.mark = "target"
	orb.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and selected_hand != -1 and _is_target(nid):
			_pick_target(nid))
	return orb

# The table has four bands, like a card table seen from above: the enemy's back row, the enemy's attack lane,
# your attack lane and your back row, with the two lanes meeting at the centre line. Units wait in the back
# rows; attackers and blockers step into the lanes and face each other there, one column per fight.
# The sizes are per layout (main._table_dims): the PC numbers below, and the phone board (UITheme.phone_battle), which
# lays the battle out on the 600 px phone canvas (letters, buttons, Nexus and dial a third bigger) with slimmer bands
# that keep the cards about as big on the screen as the PC table does.
var ENEMY_HAND_H = 30
var BACK_H = 128    # small cards wait here
var LANE_H = 160    # the wide full-art cards of the fight
var BAND_GAP = 6
var CENTRE_Y = ENEMY_HAND_H + BACK_H + BAND_GAP + LANE_H + 1   # the centre line, from the top of the table
var TABLE_H = CENTRE_Y + 1 + LANE_H + BAND_GAP + BACK_H
var TABLE_SEP = 4   # the gap between the table's bands (and the hand strip)
const PC_TABLE = {"enemy_hand": 30, "back": 128, "lane": 160, "gap": 6, "sep": 4,
		"board_card": Vector2(150, 110), "lane_card": Vector2(240, 148)}
const PHONE_TABLE = {"enemy_hand": 18, "back": 94, "lane": 116, "gap": 3, "sep": 0,
		"board_card": Vector2(112, 82), "lane_card": Vector2(176, 108)}
const PHONE_RING = 112.0     # the phone board's round button (132 on the PC table)
const PHONE_PROMPT_H = 58    # ...and three prompt lines under it instead of four
func _table_dims():
	var d = PHONE_TABLE if UITheme.phone_battle else PC_TABLE
	if UITheme.upright and UITheme.phone_battle:
		d = UPRIGHT_TABLE
	ENEMY_HAND_H = d["enemy_hand"]
	BACK_H = d["back"]
	LANE_H = d["lane"]
	BAND_GAP = d["gap"]
	TABLE_SEP = d["sep"]
	BOARD_CARD = d["board_card"]
	LANE_CARD = d["lane_card"]
	if UITheme.upright and UITheme.phone_battle:
		_grow_upright_table()
	CENTRE_Y = ENEMY_HAND_H + BACK_H + BAND_GAP + LANE_H + 1
	TABLE_H = CENTRE_Y + 1 + LANE_H + BAND_GAP + BACK_H

# A taller screen than 16:9 upright gives its spare height to the table (a shorter one, or a bigger Screen edge
# space, takes it from the table): lanes and back rows grow, and their cards
# with them (the bars, your hand and the dial keep their size). UPRIGHT_REST is the height of everything but the table.
const UPRIGHT_REST = 600.0
const UPRIGHT_GROW = {"lane": 48.0, "back": 30.0}   # the most each band grows
func _grow_upright_table():
	if not is_inside_tree() or size.y <= 0:
		return
	var table = ENEMY_HAND_H + 10 + 2 * (BACK_H + BAND_GAP + LANE_H) + 2
	var spare = size.y - edge_margins[1] - edge_margins[3] - UPRIGHT_REST - table
	if spare == 0:
		return
	var lane = min(UPRIGHT_GROW["lane"], floor(spare * 0.3))
	var back = min(UPRIGHT_GROW["back"], floor(spare * 0.2))
	if spare < 0:   # a short screen or a big Screen edge space: the bands give up some height instead
		lane = -min(24.0, ceil(-spare * 0.3))
		back = -min(14.0, ceil(-spare * 0.2))
	LANE_H += int(lane)
	BACK_H += int(back)
	LANE_CARD = (LANE_CARD * (LANE_H - 10) / (LANE_CARD.y)).floor()
	BOARD_CARD = (BOARD_CARD * (BACK_H - 10) / (BOARD_CARD.y)).floor()

var table_parts = {}   # the table's bands and centre line, for the framed table drawn under them (battle_table.gd)
func _build_table(box):
	box.add_theme_constant_override("separation", 0)
	_enemy_hand(box)
	var foe_back = _board_zone(box, FOE, BACK_H, true)
	_spacer(box, BAND_GAP)
	var foe_lane = _board_zone(box, FOE, LANE_H, false)
	var line = CentreLine.new().setup(game.round_num, not combat_pairs().is_empty())
	line.beam_on = effects_level() == "full"
	line.set_process(line.beam_on)
	if board_look().has("line"):
		line.tint = Color(str(board_look()["line"]))
	box.add_child(line)
	var my_lane = _board_zone(box, ME, LANE_H, false)
	_spacer(box, BAND_GAP)
	var my_back = _board_zone(box, ME, BACK_H, true)
	lane_rows = [my_lane, foe_lane] if ME == 0 else [foe_lane, my_lane]
	table_parts = {"foe_back": foe_back.get_parent(), "foe_lane": foe_lane.get_parent(), "my_lane": my_lane.get_parent(),
		"my_back": my_back.get_parent(), "line": line}
	var pairs = combat_pairs()
	_fill_board(foe_back, FOE, pairs)
	_fill_lane(foe_lane, FOE, pairs)
	_fill_lane(my_lane, ME, pairs)
	_fill_board(my_back, ME, pairs)
	_fill_hand(box)

func _enemy_hand(box):
	var strip = Control.new()
	strip.custom_minimum_size.y = ENEMY_HAND_H + 10
	strip.clip_contents = true
	enemy_hand_strip = strip
	strip.mouse_filter = Control.MOUSE_FILTER_PASS
	box.add_child(strip)
	var n = game.players[FOE]["hand"].size()
	var step = 34.0
	var left = (_table_w() - (58 + step * max(0, n - 1))) / 2.0
	strip.tooltip_text = "Enemy hand: %d card(s)" % n
	for i in range(n):
		var w = CardWidget.new()
		w.custom_minimum_size = Vector2(58, 82)
		w.size = w.custom_minimum_size
		w.setup({"back": true})
		w.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# the enemy holds its cards fanned towards you, a little over half of each showing below the top edge
		var t = (i - (n - 1) / 2.0) / max(1.0, (n - 1) / 2.0)
		w.position = Vector2(left + step * i, -36 - t * t * min(10.0, 2.5 * n))
		w.pivot_offset = Vector2(29, 0)
		w.rotation_degrees = -t * min(12.0, 2.2 * n)
		strip.add_child(w)

# A back row (framed, tinted for its side) or an attack lane (open, only a faint edge) holding one centred row.
func _board_zone(box, side, height, back):
	var look = board_look()   # the board theme you wear (Cosmetics)
	var tint = Color(str(look.get("mine", "#7387f2"))) if side == ME else Color(str(look.get("foe", "#b3668c")))
	var fill = Color(str(look.get("back_bg", "#080d24"))) if back else Color(str(look.get("lane_bg", "#05081a")))
	var panel = TableSurface.new().setup(tint, fill, back, side == FOE)
	panel.custom_minimum_size.y = height
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	box.add_child(panel)
	var row = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10 if back else LANE_GAP)
	panel.add_child(row)
	return row

# The right column is the dial: the enemy's deck at the top, then each side's attack-token moon and mana
# (enemy above, yours below) around the round button, which sits on the centre line. The prompt for your
# move and the secondary buttons go under it.
func _build_right(box):
	box.add_theme_constant_override("separation", 0)
	_deck_pile(box, FOE)
	var ring_d = PHONE_RING if UITheme.phone_battle else 132.0
	_spacer(box, CENTRE_Y - 66 - ring_d / 2 - 4 - 38 - _side_lift())
	box.add_child(_mana_row(FOE))
	_spacer(box, 4)
	var p = _primary()
	var holder = CenterContainer.new()
	box.add_child(holder)
	var ring = PassRing.new()
	pass_ring_widget = ring
	ring.setup(p[0], p[1] != null and game.error == "", p[2], game.round_num)
	ring.custom_minimum_size = Vector2(ring_d, ring_d)
	if p[1] != null:
		ring.pressed.connect(func(): sfx("dial"))
		ring.pressed.connect(p[1])
	holder.add_child(ring)
	_spacer(box, 4)
	box.add_child(_mana_row(ME))
	_spacer(box, 8)
	var prompt = _add_label(box, _prompt(), 13, PROMPT_COLOR)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.custom_minimum_size.x = RIGHT_W
	fit_prompt(prompt, RIGHT_W, PHONE_PROMPT_H if UITheme.phone_battle else PROMPT_H)
	prompt_label = prompt
	var stack_text = _stack_line()
	if stack_text.strip_edges() != "":
		var st = _add_label(box, stack_text, 11, Color(0.75, 0.65, 1.0))
		st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		st.custom_minimum_size.x = RIGHT_W
	_spacer(box, 6)
	var controls = HFlowContainer.new()   # two small buttons side by side, so your deck still fits below
	controls.alignment = FlowContainer.ALIGNMENT_CENTER
	controls.add_theme_constant_override("h_separation", 6)
	controls.add_theme_constant_override("v_separation", 6)
	controls.custom_minimum_size.x = RIGHT_W
	box.add_child(controls)
	_build_controls(controls)
	if ai_enabled and game.phase != "over" and not UITheme.phone_battle:   # (the phone board has it in the top bar)
		var apc = CenterContainer.new()
		apc.custom_minimum_size.x = RIGHT_W
		apc.add_child(_auto_pass_toggle())
		controls.add_child(apc)
	var gap = Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(gap)
	_spacer(box, 6)

func _auto_pass_toggle():
	var ap = CheckButton.new()
	ap.name = "AutoPass"
	ap.text = "AUTO PASS"
	ap.button_pressed = auto_pass_on()
	ap.focus_mode = Control.FOCUS_NONE
	ap.tooltip_text = "Pass for me when I can't play a card or attack"
	var apf = UITheme.display(700, 2)
	if apf != null:
		ap.add_theme_font_override("font", apf)
	ap.add_theme_font_size_override("font_size", 12)
	ap.add_theme_color_override("font_color", UITheme.GOLD if auto_pass_on() else UITheme.DIM)
	ap.toggled.connect(set_auto_pass)
	return ap

# The right column has room for four lines of prompt above its buttons. A longer prompt (or bigger text from the
# settings) gets smaller letters instead of making the battle page taller than the screen: on the phone layout
# the page has 4 px to spare, and a five-line prompt pushed its bottom edge off the screen (0.40).
const PROMPT_H = 76
static func fit_prompt(label, width, max_h = PROMPT_H) -> int:
	var font = label.get_theme_font("font")
	var gap = label.get_theme_constant("line_spacing")
	var size = label.get_theme_font_size("font_size")
	while size > 9:
		var line = font.get_height(size)
		var lines = round(font.get_multiline_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, width, size).y / line)
		if lines * line + (lines - 1) * gap <= max_h:
			break
		size -= 1
	label.add_theme_font_size_override("font_size", size)
	return size

var prompt_label = null
var token_widgets = [null, null]   # each side's attack-token moon beside its mana

# One side's attack-token moon and its mana (count, gem pips, spell-mana orbs).
func _mana_row(side):
	var pl = game.players[side]
	var row = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 4)
	row.custom_minimum_size.y = 38
	var tok = HudWidgets.token(pl["attack_token"], side == FOE)
	token_widgets[side] = tok
	var mw = HudWidgets.mana(pl["mana"], pl["gems"], pl["spell_mana"])
	mana_widgets[side] = mw
	mw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(tok)
	row.add_child(mw)
	return row

func _deck_pile(box, side):
	var pl = game.players[side]
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	# astralab's deck: a tilted stack floating over a soft glow (src/ui/deck_stack.gd)
	var pile = DeckStack.new().setup(pl["deck"].size(), Vector2(48, 66), -8.0 if side == ME else 8.0)
	row.add_child(pile)
	deck_piles[side] = pile
	if game.phase == "mulligan":
		row.modulate = MULLIGAN_DIM
	var col = VBoxContainer.new()
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.add_theme_constant_override("separation", -4)
	row.add_child(col)
	var count = _add_label(col, str(pl["deck"].size()), 28)
	UITheme.heading(count, 28, Color.WHITE, 0, 800)
	var facts = _add_label(col, "deck  -  hand %d" % pl["hand"].size(), 11, UITheme.DIM)
	facts.autowrap_mode = TextServer.AUTOWRAP_OFF
	row.tooltip_text = "%s deck: %d card(s). Hand: %d. Tap to see %s." % ["Enemy" if side == FOE else "Your", pl["deck"].size(), pl["hand"].size(),
		"the enemy's discard pile" if side == FOE else "your draw pile and discard pile"]
	# the discard pile's size under the pile: tap it to open the discard tab
	var gone = DeckViewer.discard_size(pl)
	if gone > 0:
		var dl = _add_label(col, "discard %d" % gone, 11, UITheme.DIM)
		dl.autowrap_mode = TextServer.AUTOWRAP_OFF
		dl.name = "DiscardCount%d" % side
		dl.mouse_filter = Control.MOUSE_FILTER_STOP
		dl.gui_input.connect(func(ev):
			if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and not ev.pressed:
				dl.accept_event()
				toggle_deck_view("discard" if side == ME else "enemy"))
	# cards that matter while they wait in the deck (Chimes, Charges, Hexes you planted...): how many are left
	_pile_line(row, col, SeededCards.parts(db, pl["deck"], side == ME), Color(1.0, 0.86, 0.45), "Seeded%d" % side, "In the deck now")
	# your champions' own numbers (Worship, Releases, Wyrm feasts...): src/content/playstyle_counters.gd. Never the
	# enemy's: their counters would tell you about cards you cannot see.
	if side == ME:
		_pile_line(row, col, PlaystyleCounters.parts(game, side), Color(0.62, 0.82, 1.0), "Tracker%d" % side, "Your champions")
	row.name = "DeckPile%d" % side
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	row.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and not ev.pressed:
			toggle_deck_view("draw" if side == ME else "enemy"))

# One small line beside a deck pile: as many parts as fit the left column (PILE_TEXT_W), all of them in the tooltip.
const PILE_TEXT_W = LEFT_W - 52
func _pile_line(row, col, parts, colour, label_name, what):
	if parts.is_empty():
		return
	var l = _add_label(col, "", 11, colour)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.name = label_name
	var size = l.get_theme_font_size("font_size")
	l.text = fit_parts(parts, l.get_theme_font("font"), size, PILE_TEXT_W * max(1.0, size / 11.0))   # phone letters are bigger, and so is its column
	row.tooltip_text += "\n%s: %s." % [what, ", ".join(PackedStringArray(parts))]

# The first parts that fit `width` side by side (at least one, cut short with "..." if even that is too long).
static func fit_parts(parts, font, size, width) -> String:
	var text = ""
	for part in parts:
		var next = part if text == "" else text + "  " + part
		if font.get_string_size(next, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
			break
		text = next
	if text == "" and not parts.is_empty():
		text = str(parts[0])
		while text.length() > 4 and font.get_string_size(text + "...", HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
			text = text.substr(0, text.length() - 1)
		text = text.strip_edges() + "..."
	return text

func _build_overlays():
	result_banner = null
	_danger_edges()
	var overlay = Control.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen_root.add_child(overlay)
	aim = AimLayer.new()
	aim.host = self
	screen_root.add_child(aim)
	if _my_choice():
		_choice_panel(overlay)
	stack_view = null
	if not game.stack.is_empty():
		stack_view = StackView.new().setup(self, game, ME)   # spells waiting, as cards (the aim layer draws their arrows)
		overlay.add_child(stack_view)
	# the answer window: what the enemy is doing and whether you hold an answer (answer_window.gd)
	var answer = AnswerWindow.state(game, ME) if not watching and tutorial == null else {}
	if not answer.is_empty():
		overlay.add_child(AnswerWindow.new().setup(self, answer))
	inspect_panel = Control.new()
	inspect_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inspect_panel.visible = false
	inspect_panel.z_index = 20
	overlay.add_child(inspect_panel)
	inspect_label = null
	if board_history_open:
		var hp = BoardHistory.panel(self, board_log)
		hp.position = Vector2(_content_w() - BoardHistory.PANEL_W - 4, 44)
		hp.size = Vector2(BoardHistory.PANEL_W, max(300.0, screen_root.size.y - 150.0))
		hp.custom_minimum_size = hp.size
		overlay.add_child(hp)
	if deck_view_open:
		var dv = DeckViewer.panel(self, game, ME, deck_view_tab)
		dv.position = Vector2(_content_w() - DeckViewer.PANEL_W - 4, 44)
		dv.size = Vector2(DeckViewer.PANEL_W, max(300.0, screen_root.size.y - 150.0))
		dv.custom_minimum_size = dv.size
		overlay.add_child(dv)
	if show_log:
		var logs = PanelContainer.new()
		logs.position = Vector2(_content_w() - 380, 44)
		logs.size = Vector2(380, 560)
		overlay.add_child(logs)
		var lv = VBoxContainer.new()
		logs.add_child(lv)
		var h = _add_label(lv, "BATTLE LOG", 13)
		UITheme.caption(h)
		var log_scroll = ScrollContainer.new()
		log_scroll.custom_minimum_size = Vector2(348, 500)
		log_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		lv.add_child(log_scroll)
		var log_label = _add_label(log_scroll, _log_text(), 12)
		log_label.custom_minimum_size.x = 336
	if game.sandbox and show_state:
		var sp = PanelContainer.new()
		sp.position = Vector2(_content_w() - RIGHT_W - 10 - _table_w(), 44)
		sp.size = Vector2(560, 600)
		overlay.add_child(sp)
		var sv = VBoxContainer.new()
		sp.add_child(sv)
		UITheme.caption(_add_label(sv, "GAME STATE AND EFFECT QUEUE", 13))
		var ss = ScrollContainer.new()
		ss.custom_minimum_size = Vector2(528, 540)
		sv.add_child(ss)
		var st = _add_label(ss, state_text(), 12)
		st.custom_minimum_size.x = 510
	_speech_bubble(overlay)
	if game.phase == "over":
		# the result over the table: a veil, a crest and VICTORY or DEFEAT across it (TableMoments.ResultScreen)
		# over the whole screen, with the way on as its own buttons (Thomas, 0.40: the old one covered only the table)
		var result = TableMoments.result_of(game, ME)
		for f in result["feats"]:
			if f["text"] == "FLAWLESS":
				f["sub"] = _flawless_text()
		if end_feats_for == battle_serial:
			result["feats"] += end_feats
		# (the overlay sits inside the screen's edge margins: the veil reaches out over them to the screen's edges)
		var full = Vector2(max(1280.0, size.x), max(600.0, size.y)) if is_inside_tree() else Vector2(1280, 800)
		if UITheme.upright:
			full = size if is_inside_tree() and size.x > 0 else Vector2(600, 1067)   # (upright: 600 wide)
		var area = Rect2(Vector2(-edge_margins[0], -edge_margins[1]), full)
		var banner = TableMoments.ResultScreen.new().setup(result, area, result_actions())
		banner.on_feat = note_feat
		overlay.add_child(banner)
		if effects_level() != "off":
			banner.scale = Vector2(0.92, 0.92) if effects_level() == "full" else Vector2.ONE
			banner.modulate.a = 0.0
			var t = banner.create_tween().set_parallel(true)
			t.tween_property(banner, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			t.tween_property(banner, "modulate:a", 1.0, 0.3)
			banner.set_meta("tween", t)   # the finishing blow (battle_juice.gd) holds it back until it has played
		result_banner = banner

# Bosses that talk (2026-12-08): a boss stop's enemy says a line when the battle opens (after the mulligan), when
# its Nexus first falls to half and when the battle ends. A resumed battle does not repeat what was already said.
func _boss_setup():
	battle_boss = ""
	boss_region = ""
	boss_said = {}
	boss_bubble = {}
	hero_bubble = {}
	var node = run.current_node() if run != null else null
	if node == null or str(node.get("type", "")) != "boss" or run.state.has("guided"):
		return
	battle_boss = battle_name
	boss_region = str(run.adventure().get("region", ""))
	if boss_region == "":
		boss_region = _battle_region()
	if not run.state["combat"].get("history", []).is_empty():
		boss_said["intro"] = true
	if game.players[FOE].get("half_fired", false):
		boss_said["phase"] = true

func _after_intro():
	intro_node = null
	if screen == "combat" and game != null and boss_moment() == "intro" and not boss_said.has("intro"):
		_refresh.call_deferred()

# The moment the boss speaks for now ("" none): the latest of intro, phase and the result.
func boss_moment() -> String:
	if battle_boss == "" or watching or game == null or profile == null:
		return ""
	if not bool(SettingsModel.value(profile.get("settings", {}), "speech_bubbles")):
		return ""
	if game.phase == "over":
		return "defeat" if game.winner == ME else ("win" if game.winner == FOE else "")
	if game.phase == "mulligan":
		return ""
	return "phase" if game.players[FOE].get("half_fired", false) else "intro"

func _speech_bubble(overlay):
	var now = Time.get_ticks_msec()
	var m = boss_moment()
	var waiting = m == "intro" and intro_node != null and is_instance_valid(intro_node) and intro_node.is_inside_tree()
	if waiting:   # the VS intro is still up: the boss speaks once it has gone
		if not intro_node.tree_exited.is_connected(_after_intro):
			intro_node.tree_exited.connect(_after_intro, CONNECT_ONE_SHOT)
	elif m != "" and not boss_said.has(m):
		boss_said[m] = true
		var line = BossLines.pick(battle_boss, boss_region, m, seed_used)
		if line != "":
			boss_bubble = {"text": line, "until": now + BUBBLE_MS, "new": true, "who": battle_boss}
	_hero_speech(now)
	_show_bubble(overlay, boss_bubble, FOE, now)
	_show_bubble(overlay, hero_bubble, ME, now)

# Your champion speaks (2026-12-08, Thomas): a line when you play its card and when it levels up, read from the
# battle's fx (new entries only: a resumed or rebuilt battle stays quiet about what already happened).
func _hero_speech(now):
	if game == null:
		return
	if not is_same(hero_game, game):
		hero_game = game
		hero_fx_seen = game.fx.size()
		return
	var fresh = game.fx.slice(hero_fx_seen)
	hero_fx_seen = game.fx.size()
	if watching or profile == null or not bool(SettingsModel.value(profile.get("settings", {}), "speech_bubbles")):
		return
	for e in fresh:
		if not (e is Dictionary) or int(e.get("p", -1)) != ME:
			continue
		var t = str(e.get("t", ""))
		if t != "play" and t != "level_up":
			continue
		var card = str(e.get("card", ""))
		var info = ChampionLines.entry(db, card)
		if info.is_empty():
			continue
		var final_form = t == "level_up" and CardDB.level_forms(db.cards.get(CardDB.base_of(card), {})).is_empty()
		var line = ChampionLines.line(db, card, "play" if t == "play" else "level", final_form)
		if line != "":
			hero_bubble = {"text": line, "until": now + BUBBLE_MS, "new": true, "who": str(info.get("name", ""))}

# One speaker's bubble beside its side's Nexus, rebuilt on every redraw with the time it has left.
func _show_bubble(overlay, bubble: Dictionary, side: int, now):
	if bubble.is_empty() or now >= int(bubble["until"]):
		return
	var b = SpeechBubble.new().setup(str(bubble.get("who", "")), str(bubble["text"]), false,
		float(int(bubble["until"]) - now) / 1000.0, bool(bubble["new"]) and effects_level() != "off")
	b.name = "SpeechBubble" if side == FOE else "HeroBubble"
	bubble["new"] = false
	b.position = Vector2(110, 290 if side == FOE else 400)   # beside the Nexus; follow() keeps it there once laid out
	var orb = nexus_widgets[side] if nexus_widgets.size() > side else null
	if orb != null and is_instance_valid(orb):
		b.follow(orb)
	overlay.add_child(b)

# Your Nexus is low: the screen edges glow red, beating like a heart (still with reduced effects; none when off).
func _danger_edges():
	danger_edges = null
	if game == null or game.phase == "over" or effects_level() == "off":
		return
	var me = game.players[ME]
	var d = BattleJuice.danger(int(me["nexus"]), int(me.get("max_nexus", me["nexus"])))
	if d <= 0.0:
		return
	var v = BattleJuice.Danger.new()
	v.name = "DangerEdges"
	v.strength = d
	v.beat = effects_level() == "full" and is_inside_tree()
	v.z_index = 12
	v.position = Vector2(-edge_margins[0], -edge_margins[1])
	v.size = Vector2(_content_w() + edge_margins[0] + edge_margins[2], max(800.0, size.y))
	screen_root.add_child(v)
	v.start()
	danger_edges = v

# Foresee and Conjure ask the player to pick a card; the battle waits until they do.
func _my_choice():
	return game != null and not game.choices.is_empty() and game.choices[0]["player"] == ME and game.phase != "over"

# Realmsworn 2.0 (astralab's "pick one"): no boxed panel. The table dims, a small title sits over big cards in
# the middle of the table, and the cards rise in (backdrop 0.22 s, cards 0.34 s with a little overshoot, measured
# on astralab). Hovering a card lifts it in place with its keyword boxes beside it (no second copy of the card).
const CHOICE_CARD = Vector2(200, 280)
const CHOICE_GAP = 26.0
const CHOICE_MID_Y = 382.0   # the middle of the cards: on the table's centre line
const CHOICE_SHADE = 0.6
const CHOICE_SHADE_IN = 0.22
const CHOICE_IN = 0.34
const CHOICE_RISE = 28.0
const CHOICE_STAGGER = 0.06
var choice_widgets = []
var choice_seen = ""   # the choice the rise-in last played for (a redraw of the same choice does not replay it)

func choice_layout(n: int, room: float) -> Dictionary:
	var size = CHOICE_CARD
	var need = n * size.x + max(0, n - 1) * CHOICE_GAP
	if need > room - 40.0:
		var k = max(0.55, (room - 40.0 - max(0, n - 1) * CHOICE_GAP) / (n * size.x))
		size = (size * k).floor()
		need = n * size.x + max(0, n - 1) * CHOICE_GAP
	var mid = CHOICE_MID_Y
	if UITheme.upright:
		mid = (self.size.y if is_inside_tree() and self.size.y > 0 else 1067.0) * 0.45   # (upright: the middle of the screen)
	return {"card": size, "width": need, "left": (room - need) / 2.0, "top": mid - size.y / 2.0}

func _choice_panel(overlay):
	var ch = game.choices[0]
	choice_widgets = []
	var key = "%d|%s|%s" % [game.history.size(), ch["kind"], str(ch["options"])]
	var animate = key != choice_seen and is_inside_tree() and effects_level() != "off" and not UITheme.reduced_motion
	if key != choice_seen:
		choice_seen = key
		if not animate:
			sfx("rise")
	var shade = ColorRect.new()
	shade.name = "ChoiceShade"
	shade.color = Color(0, 0, 0, CHOICE_SHADE)
	shade.position = Vector2(-edge_margins[0], -edge_margins[1])
	shade.size = Vector2(_content_w() + edge_margins[0] + edge_margins[2], max(800.0, size.y))
	overlay.add_child(shade)
	var titles = {"top": "FORESEE", "create": "CONJURE", "path": "LEVEL UP: CHOOSE A PATH", "gambit": "GAMBIT"}
	var hints = {"top": "Pick the card to put on top of your deck.", "create": "Pick one to create in your hand.",
		"gambit": "Secretly call what the enemy does before Round End. If you are right, the Gambit pays.",
		"path": "Your champion is ready to level up. Pick the form it becomes."}
	var n = ch["options"].size()
	var lay = choice_layout(n, _content_w())
	var card_size = lay["card"]
	var top = float(lay["top"])
	var head = Control.new()
	head.name = "ChoiceHead"
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.position = Vector2(0, top - 72)
	head.size = Vector2(_content_w(), 56)
	overlay.add_child(head)
	var title = _add_label(head, titles.get(ch["kind"], "PICK ONE"), 26)
	title.name = "ChoiceTitle"
	UITheme.heading(title, 26)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.size = Vector2(_content_w(), 32)
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	title.add_theme_constant_override("shadow_offset_y", 2)
	var hint = _add_label(head, hints.get(ch["kind"], "Pick one."), 14, UITheme.TEXT)
	hint.name = "ChoiceHint"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.position = Vector2(0, 34)
	hint.size = Vector2(_content_w(), 20)
	hint.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	for i in range(n):
		var holder = Control.new()
		holder.name = "ChoiceCard%d" % i
		holder.position = Vector2(float(lay["left"]) + i * (card_size.x + CHOICE_GAP), top)
		holder.size = card_size
		overlay.add_child(holder)
		var id = ch["options"][i]
		var w = _card_widget(holder, _card_info(id), "playable", card_size, false, _on_choose.bind(i), CardView.details(game, ME, id))
		w.pivot_offset = card_size / 2.0
		choice_widgets.append(w)
		if ch["kind"] == "path":
			var label = _add_label(holder, _path_label(ch, i), 15, UITheme.GOLD)
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			label.position = Vector2(0, card_size.y + 8)
			label.size = Vector2(card_size.x, 40)
			label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	choice_rise = {}
	if animate:
		# hidden until the move's own animations (the spell flying in) are over: _start_choice_rise plays it in
		shade.modulate.a = 0.0
		head.modulate.a = 0.0
		for w in choice_widgets:
			w.modulate.a = 0.0
		choice_rise = {"shade": shade, "head": head, "cards": choice_widgets.duplicate()}

var choice_rise = {}
const CHOICE_WAIT_MAX = 1.6   # the longest the choice waits for the move's animations

# Plays the choice in once the battle's animations for this move are planned (called after _plan_fx).
func _start_choice_rise():
	if choice_rise.is_empty():
		return
	var parts = choice_rise
	choice_rise = {}
	var wait = min(BattleFx.duration(last_fx_plan), CHOICE_WAIT_MAX) if not last_fx_plan.is_empty() else 0.0
	if wait > 0.0 and is_inside_tree():
		get_tree().create_timer(wait).timeout.connect(sfx.bind("rise"))
	else:
		sfx("rise")
	if is_instance_valid(parts["shade"]):
		parts["shade"].create_tween().tween_property(parts["shade"], "modulate:a", 1.0, CHOICE_SHADE_IN).set_delay(wait)
	if is_instance_valid(parts["head"]):
		parts["head"].create_tween().tween_property(parts["head"], "modulate:a", 1.0, CHOICE_SHADE_IN).set_delay(wait + CHOICE_SHADE_IN * 0.5)
	for i in range(parts["cards"].size()):
		var w = parts["cards"][i]
		if not is_instance_valid(w):
			continue
		w.position.y = CHOICE_RISE
		w.scale = Vector2(0.9, 0.9)
		var t = w.create_tween().set_parallel(true)
		var delay = wait + CHOICE_SHADE_IN * 0.5 + i * CHOICE_STAGGER
		Motion.prop(t, w, "position", Vector2(0, CHOICE_RISE), Vector2.ZERO, CHOICE_IN, Motion.CHOICE, delay)
		Motion.prop(t, w, "scale", Vector2(0.9, 0.9), Vector2.ONE, CHOICE_IN, Motion.CHOICE, delay)
		t.tween_property(w, "modulate:a", 1.0, CHOICE_IN * 0.6).set_delay(delay)

# The name of a level-up path offered in a choice (from the champion card's level_paths).
func _path_label(ch, i):
	var pid = ch["paths"][i]
	var u = game.find_unit(ch.get("uid", -1))
	if u != null:
		for path in game.card(u["card"]).get("level_paths", []):
			if str(path["id"]) == pid:
				return CardView.path_name(path)
	return CardView.path_name({"id": pid})

func _on_choose(i):
	_do({"type": "choose", "player": ME, "index": i})

var tool_side = 0
var tool_card = ""

func _on_toggle_tools():
	show_tools = not show_tools
	_refresh()

func _on_toggle_state():
	show_state = not show_state
	_refresh()

func _tools_drawer(cols):
	var panel = PanelContainer.new()
	panel.custom_minimum_size.x = TOOLS_W
	cols.add_child(panel)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)
	UITheme.caption(_add_label(v, "SANDBOX TOOLS", 13))
	var sides = HBoxContainer.new()
	v.add_child(sides)
	for side in [0, 1]:
		UITheme.chip(_add_button(sides, "Bottom side" if side == ME else "Top side", func(): tool_side = side; _refresh()), tool_side == side)
	if tool_card == "" or not db.cards.has(tool_card):
		tool_card = db.content_card_ids()[0]
	var pick = OptionButton.new()
	pick.fit_to_longest_item = false
	pick.add_theme_font_override("font", ThemeDB.fallback_font)
	var ids = db.content_card_ids()
	ids.sort_custom(func(a, b): return db.cards[a]["name"] < db.cards[b]["name"])
	for i in range(ids.size()):
		pick.add_item("%s  (%d)" % [db.cards[ids[i]]["name"], db.cards[ids[i]]["cost"]])
		pick.set_item_metadata(i, ids[i])
	pick.select(max(0, ids.find(tool_card)))
	pick.item_selected.connect(func(i): tool_card = pick.get_item_metadata(i))
	v.add_child(pick)
	var r1 = HBoxContainer.new()
	v.add_child(r1)
	_bar_button(r1, "To hand", func(): sandbox_do("add_hand", tool_side, {"card": tool_card}))
	_bar_button(r1, "To board", func(): sandbox_do("summon", tool_side, {"card": tool_card}))
	var r2 = HBoxContainer.new()
	v.add_child(r2)
	var nexus = SpinBox.new()
	nexus.min_value = 1
	nexus.max_value = 999
	nexus.value = game.players[tool_side]["nexus"]
	r2.add_child(nexus)
	_bar_button(r2, "Set Nexus", func(): sandbox_do("set_nexus", tool_side, {"value": int(nexus.value)}))
	var r3 = HBoxContainer.new()
	v.add_child(r3)
	var mana = SpinBox.new()
	mana.max_value = 10
	mana.value = game.players[tool_side]["gems"]
	r3.add_child(mana)
	_bar_button(r3, "Set mana", func(): sandbox_do("set_mana", tool_side, {"value": int(mana.value), "spell": 3}))
	var r4 = HFlowContainer.new()
	v.add_child(r4)
	_bar_button(r4, "Level up", func(): sandbox_do("level_up", tool_side))
	_bar_button(r4, "End round", func(): sandbox_do("end_round", tool_side))
	_bar_button(r4, "Clear board", func(): sandbox_do("clear_board", tool_side))
	var ai_box = CheckBox.new()
	ai_box.text = "AI plays the other side"
	ai_box.button_pressed = ai_enabled
	ai_box.toggled.connect(func(on):
		ai_enabled = on
		battle_config["hotseat"] = not on
		if on:
			ME = 0
			FOE = 1
			_reset_animation_memory()
		_advance())
	v.add_child(ai_box)
	var r5 = HBoxContainer.new()
	v.add_child(r5)
	_bar_button(r5, "Reset", sandbox_reset).tooltip_text = "Start this battle again with the same seed"
	_bar_button(r5, "Replay", sandbox_replay).tooltip_text = "Start again and play back every action so far"
	if show_tools and sandbox_ui != null:
		_bar_button(r5, "Setup", show_sandbox).tooltip_text = "Back to the sandbox battle setup"

# Adds what the last move did to board_log. A new battle starts it afresh; a rebuilt one (undo, Take back) keeps
# the entries of the moves it still has.
func _record_board():
	if not is_same(board_game, game):
		board_game = game
		board_seen = game.fx.size()
		var moves = game.history.size()
		board_log = [] if moves == 0 else board_log.filter(func(e): return int(e.get("move", 0)) <= moves)
		board_before = BattleFx.snapshot(game)
		return
	var after = BattleFx.snapshot(game)
	var events = game.fx.slice(board_seen)
	board_seen = game.fx.size()
	var mv = game.history.size()
	for e in BoardHistory.entries(db, board_before, after, events):
		e["move"] = mv
		board_log.append(e)
	board_before = after
	if board_log.size() > BoardHistory.MAX_ENTRIES:
		board_log = board_log.slice(board_log.size() - BoardHistory.MAX_ENTRIES)

func toggle_board_history():
	board_history_open = not board_history_open
	deck_view_open = false   # the two panels share the right side
	sfx("click")
	_refresh()

# The deck and discard panel (deck_viewer.gd): opened by tapping either deck pile, your discard count or the
# cards icon on the battle bar. `tab` opens it on that tab (a second tap on the same place closes it).
func toggle_deck_view(tab = ""):
	if tab != "" and deck_view_open and tab != deck_view_tab:
		deck_view_tab = tab   # already open on another tab: switch to the one asked for
	else:
		deck_view_open = not deck_view_open
		if tab != "":
			deck_view_tab = tab
	board_history_open = false
	sfx("click")
	_refresh()

func set_deck_view_tab(tab):
	deck_view_tab = tab
	_refresh()

func _on_toggle_log():
	show_log = not show_log
	_refresh()

# Hovering a card in battle shows it enlarged, with a box for each of its keywords and the full details beside it.
const INSPECT_CARD = Vector2(250, 350)         # the card in the hover panel
const INSPECT_CARD_TOUCH = Vector2(296, 414)   # bigger with the touch layout

func _show_inspect(text, w, info = {}):
	if is_instance_valid(aim) and aim.dragging:
		return   # no hover panels while a card is being dragged
	# 2.6 playtest (Thomas, phone): a finger landing on a reward, shop or power card "hovered" it and the big card
	# stayed over the page (a finger never leaves), so the choices could not be picked. Off the battle board a tap
	# only picks; holding the finger shows the card, and letting go opens the full card view.
	if UITheme.touch and screen != "combat" and touch_input != null and not touch_input.holding:
		return
	_on_inspect(text)
	if not is_instance_valid(inspect_panel) or text == "":
		return
	for child in inspect_panel.get_children():
		child.queue_free()
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inspect_panel.add_child(row)
	var preview_w = 0
	# on a phone the card blows up bigger (Thomas, 0.40: hand cards could not be read at a glance)
	var preview = INSPECT_CARD_TOUCH if UITheme.touch else INSPECT_CARD
	# Realmsworn 2.0 (astralab): a hand card lifts and grows itself, so its keyword boxes stand right beside it
	# and no second copy of the card is shown; the details keep only what the card face does not say
	var lifted = _lifts_in_hand(w) or choice_widgets.has(w)   # big choice cards show themselves too
	if lifted:
		text = hand_inspect_text(text, str(info.get("id", "")))
	if not lifted and not info.is_empty() and not info.get("back", false) and info.has("name"):
		var big = CardWidget.new()
		big.name = "InspectCard"
		big.custom_minimum_size = preview
		big.size = big.custom_minimum_size
		big.setup(info, "none", false)
		big.mouse_filter = Control.MOUSE_FILTER_IGNORE
		big.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(big)
		preview_w = int(preview.x) + 10
	var col = VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.custom_minimum_size.x = 280
	row.add_child(col)
	var shown = []
	for kw in info.get("keyword_ids", []):
		if db.keywords.has(kw):
			col.add_child(_keyword_box(db.keywords[kw]))
			shown.append(CardView.keyword_line(db, kw))
	# Keywords and rules words named in the card's text get a short explanation too (at most three).
	var extra = 0
	for e in CardText.glossary(str(info.get("text", "")), db.keywords):
		if extra < 3 and not info.get("keyword_ids", []).has(e.get("keyword_id", "")):
			col.add_child(_keyword_box(e))
			extra += 1
	# The card's items: each in a box with its round picture, like a keyword (the card shows only the pictures).
	var item_list = ItemIcons.group(info.get("items", []), db.items)
	for e in item_list:
		col.add_child(_item_box(e))
	# Cards it (or one of its items) creates, summons or transforms into, small, so the hover shows what it makes.
	var rel = related_cards(info)
	if not rel.is_empty():
		var flow = HFlowContainer.new()
		flow.name = "InspectRelated"
		flow.add_theme_constant_override("h_separation", 8)
		flow.add_theme_constant_override("v_separation", 8)
		flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(flow)
		for rid in rel.slice(0, INSPECT_RELATED_MAX):
			var rw = CardWidget.new()
			rw.custom_minimum_size = INSPECT_RELATED
			rw.size = INSPECT_RELATED
			rw.setup(_card_info(rid), "none", false)
			rw.mouse_filter = Control.MOUSE_FILTER_IGNORE
			flow.add_child(rw)
	# The keyword and item boxes already explain these, so the details leave them out.
	var parts = []
	for para in text.split("\n\n"):
		if not item_list.is_empty():
			para = "\n".join(PackedStringArray(Array(para.split("\n")).filter(func(l): return not str(l).begins_with("Item: ") and not str(l).begins_with("Arrives with "))))
		if para.strip_edges() != "" and not shown.has(para) and not shown.has(para.trim_prefix("Gained ")):
			parts.append(para)
	text = "\n\n".join(PackedStringArray(parts))
	var panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.glow_box(Color(0.03, 0.05, 0.15, 0.96), UITheme.GOLD_DIM, Color(0, 0, 0, 0.6), 1, 10, 12))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.visible = text.strip_edges() != ""
	col.add_child(panel)
	inspect_label = _add_label(panel, text, 13)
	inspect_label.custom_minimum_size.x = 256
	inspect_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if CardZoom.zoomable(db, info):
		var hint = _add_label(col, "LET GO TO SEE THE FULL CARD" if UITheme.touch else "RIGHT-CLICK FOR THE FULL CARD", 10, UITheme.FAINT)
		hint.name = "ZoomHint"
		hint.add_theme_constant_override("outline_size", 4)   # it may stand over a card's picture
		hint.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
		hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var width = preview_w + 290
	if lifted:
		var r = lifted_hand_rect(w) if not choice_widgets.has(w) else choice_card_rect(w)
		var x = r.end.x + 10 if r.end.x + 10 + width <= _content_w() else r.position.x - width - 10
		inspect_panel.position = Vector2(clamp(x, 0, _content_w() - width), max(40.0, r.position.y))
		inspect_panel.visible = true
		if is_inside_tree() and effects_level() != "off":
			# astralab's boxes fade in over 0.14 s once the card has lifted
			inspect_panel.modulate.a = 0.0
			var ft = inspect_panel.create_tween()
			ft.tween_property(inspect_panel, "modulate:a", 1.0, 0.14).set_delay(0.1)
		else:
			inspect_panel.modulate.a = 1.0
		_fit_inspect.call_deferred(row)
		return
	inspect_panel.modulate.a = 1.0
	var gp = w.global_position - screen_root.global_position
	var x = gp.x + w.size.x * w.scale.x + 16 if gp.x + w.size.x / 2 < _content_w() / 2.0 else gp.x - width - 16
	var y = clamp(gp.y - 60, 40, 772 - max(330.0, preview.y + 22))
	inspect_panel.position = Vector2(clamp(x, 0, _content_w() - width), y)
	inspect_panel.visible = true
	_fit_inspect.call_deferred(row)

const INSPECT_RELATED = Vector2(132, 185)   # a card the hovered card makes, in the hover panel
const INSPECT_RELATED_MAX = 2   # the panel must stay inside the window under the card's keyword boxes

# The cards a card's info makes: from its own effects (not its forms) and from the items it wears (card_refs.gd).
func related_cards(info) -> Array:
	var id = CardForms.plain_id(db, str(info.get("id", "")))
	if info.get("back", false) or not db.cards.has(id):
		return []
	var forms = CardForms.chain(db, id).map(func(f): return f["id"])
	var out = CardRefs.cards(db, id, forms)
	for e in info.get("items", []):
		var iid = str(e.get("id", "")) if typeof(e) == TYPE_DICTIONARY else str(e)
		for rid in CardRefs.cards(db, iid, forms):
			if not out.has(rid):
				out.append(rid)
	return out

# A hand card that lifts and grows when hovered (not the opening hand's small lift).
func _lifts_in_hand(w) -> bool:
	return is_instance_valid(w) and hand_widgets.has(w) and "small_lift" in w and not w.small_lift

# Where a hovered hand card ends up once lifted and grown (page coordinates): it grows about its bottom middle.
func lifted_hand_rect(w) -> Rect2:
	var home = w.lift_home if "lift_home" in w and w.lift_home != null else w.position
	# the hand rises as a whole while the pointer is on it (hand_peek_px), and the card lifts the rest of the way
	var base = hand_holder.global_position if is_instance_valid(hand_holder) and is_same(w.get_parent(), _hand_rise) else w.get_parent().global_position
	var peek = hand_peek_px if is_same(w.get_parent(), _hand_rise) else 0.0
	var origin = base - screen_root.global_position + home - Vector2(0, w.lift_by + peek)
	var k = w.hover_scale() if w.has_method("hover_scale") else CardWidget.HAND_HOVER_SCALE
	var size = w.size * k
	return Rect2(origin + Vector2(w.size.x / 2.0 - size.x / 2.0, w.size.y - size.y), size)

# Where a hovered choice card stands (page coordinates): it grows a little about its middle.
func choice_card_rect(w) -> Rect2:
	var k = 1.07
	var size = w.size * k
	var origin = w.get_parent().global_position - screen_root.global_position - (size - w.size) / 2.0
	return Rect2(origin, size)

# The hover details of a lifted hand card: the card itself shows its face, so only the rest is listed
# (items, level-up progress, counters, speed and rules notes).
func hand_inspect_text(text, id) -> String:
	if not db.cards.has(id):
		return text
	var face = CardView.face(db, id)
	if not text.begins_with(face):
		return text
	var items = CardView.join_lines(CardView.item_lines(db, db.cards[id]))
	return (items + text.substr(face.length())).strip_edges()

# Once laid out, the hover panel is moved up if it would run off the bottom of the window.
func _fit_inspect(row):
	if not is_instance_valid(row) or not is_instance_valid(inspect_panel):
		return
	var h = row.get_combined_minimum_size().y
	inspect_panel.position.y = max(0.0, min(inspect_panel.position.y, 772 - h))

# ---------- tutorial ----------
# The guided adventure (tutorials.json "guided"): a short run on its own map, with a coach on every screen.
# It needs the run slot, takes no unlocks, and pays nothing (see _apply_run_result).
func start_guided_tutorial():
	var guide = Tutorial.guided()
	if guide.is_empty() or not db.champions.has(guide.get("champion", "")):
		return
	profile["tutorial_prompted"] = true
	saves.save(PROFILE, profile)
	if saves.load_run(PROFILE) != null:
		message = "Finish or abandon your current adventure first."
		show_menu()
		return
	run = AdventureRun.new(db)
	run.offer_style = power_offer_style()
	run.set_girlfriend(girlfriend_on())
	run.set_power_dials(power_dials())   # run-level power dial levers follow the settings
	run.start(guide["adventure"].duplicate(true), guide["champion"], int(guide.get("seed", 1)))
	run.state["guided"] = str(guide.get("id", "guided"))
	save_run()
	show_run()

# Skips the guided adventure: from the first-launch offer, or by ending a guided run part-way.
func skip_guided_tutorial():
	profile["tutorial_prompted"] = true
	if run != null and run.state.has("guided"):
		saves.delete_run(PROFILE)
		run = null
	saves.save(PROFILE, profile)
	show_menu()

# The guided adventure's end: close the finished run and show the Adventure page with its tour.
func guided_to_tour():
	if run != null and run.state.has("guided"):
		end_run()
	page_tours().start("adventure_setup", true)

func page_tours():
	if page_tour == null:
		page_tour = PageTour.new(self)
	return page_tour

# Settings > Gameplay "Tutorial": forget what the tutorial has shown, so a new-player start comes again (the main
# menu's offer, the page tours). Lessons and the guided adventure stay playable from the Tutorial page.
func reset_tutorial():
	profile.erase("tutorials")
	profile.erase("tutorial_prompted")
	if page_tour != null:
		page_tour.active = false
	save_profile()

func start_tutorial(id):
	var lesson = Tutorial.find(id)
	if lesson == null:
		return
	start_config(Tutorial.battle_config(lesson), 1000 + Tutorial.lessons().find(lesson))

func next_lesson_id():
	var all = Tutorial.lessons()
	for i in range(all.size() - 1):
		if all[i]["id"] == tutorial.lesson["id"]:
			return all[i + 1]["id"]
	return ""

func on_tutorial_continue():
	if tutorial != null:
		tutorial.press_continue(game)
		_click()
		_refresh()

# The lesson card at the top left: lesson name, step count, the tip, and Continue when the step asks for it.
func _tutorial_panel():
	tutorial.update(game)
	var guided = tutorial.lesson.get("guided", false)
	if tutorial.finished and not guided and not profile.get("tutorials", {}).has(tutorial.lesson["id"]):
		if not profile.has("tutorials"):
			profile["tutorials"] = {}
		profile["tutorials"][tutorial.lesson["id"]] = true
		save_profile()
		if sound != null:
			sound.play("level_up")
	var panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.glow_box(Color(0.03, 0.05, 0.15, 0.97), UITheme.GOLD, Color(UITheme.GOLD, 0.25), 1, 10, 12))
	panel.name = "CoachPanel"
	# astralab's coach sits over the left end of the enemy's row, clear of the Nexus orbs and plates
	panel.position = Vector2(LEFT_W + 6, 40)
	if game.phase == "mulligan" and screen_root.size.y > 0:
		panel.position.y = screen_root.size.y * 0.65   # the opening hand fills the middle: the coach waits below it
	panel.custom_minimum_size = Vector2(330, 0)
	panel.z_index = 10
	var overlay = Control.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen_root.add_child(overlay)
	overlay.add_child(panel)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)
	var head = HBoxContainer.new()
	v.add_child(head)
	var t = _add_label(head, str(tutorial.lesson.get("name", "")).to_upper(), 13)
	UITheme.heading(t, 13, UITheme.GOLD, 3, 700)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var n = tutorial.steps().size()
	_add_label(head, "%d/%d" % [min(tutorial.step + 1, n), n], 12, UITheme.DIM)
	if tutorial.finished:
		_add_label(v, "Battle won!" if guided else "Lesson complete!", 15, UITheme.GOOD).custom_minimum_size.x = 300
		if guided:
			_add_label(v, "Press Continue on the round ring to move on.", 13, UITheme.DIM).custom_minimum_size.x = 300
			return
		var row = HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		v.add_child(row)
		var next = next_lesson_id()
		if next != "":
			UITheme.primary(_bar_button(row, "Next lesson", start_tutorial.bind(next)))
		_bar_button(row, "Lessons", menus.show_tutorials)
		return
	if tutorial.lost(game) and guided:
		_add_label(v, "Not this time. Press Results on the round ring: a revive lets you try this battle again.", 14, UITheme.BAD).custom_minimum_size.x = 300
		return
	if tutorial.lost(game):
		_add_label(v, "Not this time. Try the lesson again?", 14, UITheme.BAD).custom_minimum_size.x = 300
		var row2 = HBoxContainer.new()
		row2.add_theme_constant_override("separation", 8)
		v.add_child(row2)
		UITheme.primary(_bar_button(row2, "Try again", start_tutorial.bind(tutorial.lesson["id"])))
		_bar_button(row2, "Lessons", menus.show_tutorials)
		return
	var tip = _add_label(v, Tutorial.text_of(tutorial.current(), UITheme.touch), 14)
	tip.name = "CoachText"
	tip.custom_minimum_size.x = 306
	var aim = coach_target(Tutorial.point_of(tutorial.current()))
	if aim != null:
		var ring = CoachRing.new()
		ring.name = "CoachPoint"
		ring.target = aim
		ring.calm = effects_level() == "off" or UITheme.reduced_motion
		overlay.add_child(ring)
	var foot = HBoxContainer.new()
	foot.add_theme_constant_override("separation", 8)
	v.add_child(foot)
	if tutorial.current().get("wait", "") == "continue":
		var b = _bar_button(foot, "Continue", on_tutorial_continue)
		b.name = "CoachContinue"
		UITheme.primary(b)
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	else:
		_add_label(foot, "Do it to go on.", 11, UITheme.FAINT).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if guided:
		var gap = Control.new()
		gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		foot.add_child(gap)
		var sk = _bar_button(foot, "Skip tutorial", skip_guided_tutorial)
		sk.name = "SkipTutorial"
		sk.tooltip_text = "End the guided adventure. You can play it again from Tutorial on the main menu."

var pass_ring_widget = null

# The table part a tutorial step points at (Tutorial.point_of), or null.
func coach_target(point) -> Variant:
	var t = null
	match point:
		"mana":
			t = mana_widgets[ME]
		"ring":
			t = pass_ring_widget
		"hand":
			var cards = hand_widgets.filter(func(w): return is_instance_valid(w))
			return cards if not cards.is_empty() else null
		"token":
			t = token_widgets[ME]
		"board":
			t = board_rows[ME]
		"enemy_board":
			t = board_rows[FOE]
		"enemy_nexus":
			t = nexus_widgets[FOE]
	return t if is_instance_valid(t) else null

# The coach's ring around what it is talking about (src/ui/coach_ring.gd).
const CoachRing = preload("res://src/ui/coach_ring.gd")

# The VS intro (Realmsworn 2.0, src/ui/vs_intro.gd): two halves, a gold seam and the VS diamond, about five
# seconds (a click hurries it).
const VsIntro = preload("res://src/ui/vs_intro.gd")
func _show_intro(info):
	var v = VsIntro.new()
	v.size = size   # setup lays the halves out for this size, before the node has anchors
	v.setup(self, info, game.first_attacker if game != null else 0)
	add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.play()
	var kind = str(info.get("sides", [{}, {}])[1].get("kind", "")) if info.get("sides", []).size() > 1 else ""
	if kind in ["boss", "elite"] and effects_level() == "full":
		var half = v.get_global_rect()
		BattleFx.Painted.play(v, kind + "_entrance", half.position + Vector2(half.size.x * 0.75, half.size.y * 0.5), 0.45, {"seed": 9})
	intro_node = v

func _hover_shot():
	ai_token += 1
	ai_enabled = false
	_refresh()
	for i in range(3):
		await get_tree().process_frame
	for w in _all_card_widgets(screen_root):
		if w.info.get("id", "") == "astra_torment:torment_king":
			_show_inspect(CardView.unit_details(game, game.players[FOE]["board"][0]), w, w.info)
			break

func _all_card_widgets(node):
	var out = []
	for c in node.get_children():
		if c.is_queued_for_deletion():
			continue
		if c is CardWidget:
			out.append(c)
		out.append_array(_all_card_widgets(c))
	return out

# One keyword explained: its name in gold above its rules text.
func _keyword_box(kw):
	var box = PanelContainer.new()
	box.add_theme_stylebox_override("panel", UITheme.glow_box(Color(0.03, 0.05, 0.15, 0.96), UITheme.LINE_BRIGHT, Color(0, 0, 0, 0.5), 1, 8, 8))
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(v)
	var head = HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(head)
	var tex = CardWidget.texture(ArtFolder.keyword_icon(kw.get("id", "")))
	if tex != null:
		var icon = TextureRect.new()
		icon.name = "KeywordIcon"
		icon.texture = tex
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(26, 26)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		head.add_child(icon)
	var name = _add_label(head, ("" if tex != null else "\u25C6  ") + str(kw.get("name", "")).to_upper(), 13)
	name.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UITheme.heading(name, 13, UITheme.GOLD, 2, 700)
	name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t = _add_label(v, str(kw.get("text", "")), 12, UITheme.TEXT)
	t.custom_minimum_size.x = 256
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return box

# An item's box for the hover panel and the full card view: its round picture, its name in its rarity's colour (with
# "x2" when the card holds it twice), "Rare item" and its text. e is an ItemIcons.group entry.
func _item_box(e):
	var it = db.items.get(str(e.get("id", "")), {})
	var box = PanelContainer.new()
	box.name = "ItemBox_" + str(e.get("id", "")).validate_node_name()
	var col = ItemIcons.rarity_colour(e.get("rarity", it.get("rarity", "common")))
	box.add_theme_stylebox_override("panel", UITheme.glow_box(Color(0.03, 0.05, 0.15, 0.96), Color(col, 0.75), Color(0, 0, 0, 0.5), 1, 8, 8))
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(v)
	var head = HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(head)
	var pip = ItemIcons.row([{"id": str(e.get("id", "")), "rarity": e.get("rarity", "common")}], {}, 30.0)
	pip.name = "ItemIcon"
	head.add_child(pip)
	var names = VBoxContainer.new()
	names.add_theme_constant_override("separation", 0)
	names.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(names)
	var count = int(e.get("count", 1))
	var name = _add_label(names, str(e.get("name", it.get("name", ""))).to_upper() + ("" if count < 2 else "  x%d" % count), 13)
	UITheme.heading(name, 13, col.lightened(0.25), 2, 700)
	name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var kind = _add_label(names, "%s item" % str(e.get("rarity", it.get("rarity", "common"))).capitalize(), 10, UITheme.DIM)
	kind.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t = _add_label(v, str(it.get("text", "")), 12, UITheme.TEXT)
	t.custom_minimum_size.x = 256
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return box

func _hide_inspect():
	if is_instance_valid(inspect_panel):
		inspect_panel.visible = false

func _float_number(parent, text, color):
	if effects_level() == "off":
		return
	var f = HudWidgets.floating(text, color)
	f.position = Vector2(parent.custom_minimum_size.x / 2 - 14, 0)
	parent.add_child(f)

# Animations for what changed since the last render (see battle_fx.gd).
func _plan_fx(old_rects, stale = null):
	if not is_same(fx_game, game):
		fx_game = game   # a new or rebuilt battle (undo, replay, restart): nothing to animate yet
		fx_seen = game.fx.size()
		fx_before = {}
		if sound != null:
			sound.warm(_battle_stings())
	var events = game.fx.slice(fx_seen)
	fx_seen = game.fx.size()
	last_fx_plan = BattleFx.plan(fx_before, BattleFx.snapshot(game), events, effects_level())
	fx_end_ms = Time.get_ticks_msec() + int(BattleFx.duration(last_fx_plan) / clamp(BattleFx.speed, 0.25, 8.0) * 1000.0) if not last_fx_plan.is_empty() else 0
	if last_fx_plan.is_empty() or not is_inside_tree():
		if stale != null:
			stale.queue_free()
		screen_root.modulate.a = 1.0
		if is_inside_tree():
			_restore_hover.call_deferred()
		return
	var lands = {}
	for uid in target_widgets:
		if not unit_widgets.has(uid):
			lands[uid] = target_widgets[uid]
	var more = {"hand": hand_widgets.duplicate(), "mana": mana_widgets.duplicate(), "token": token_widgets.duplicate(), "deck_nodes": deck_piles.duplicate(),
		"sfx": sfx, "keyword": _fx_keyword, "banner": result_banner, "flawless_reward": _flawless_text(),
		"lands": lands, "land_rects": _land_rects.duplicate(), "mulligan_out": _mulligan_out.duplicate(), "foe_hand_node": enemy_hand_strip}
	_mulligan_out = []
	BattleFx.hold(last_fx_plan, unit_widgets, nexus_widgets, more)
	var layer = Control.new()
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.z_index = 15
	screen_root.add_child(layer)
	_run_fx.call_deferred(last_fx_plan, layer, unit_widgets.duplicate(), old_rects, nexus_widgets.duplicate(), play_origin, stale, more)
	play_origin = {}

func _region_of_card(id) -> String:
	if game == null or str(id) == "":
		return ""
	var cards = game.db.cards
	var c = cards.get(str(id), cards.get(db.base_of(str(id)), {}))
	return str(c.get("region", "")) if typeof(c) == TYPE_DICTIONARY else ""

func _run_fx(steps, layer, widgets, old_rects, orbs, origin = {}, stale = null, more = {}):
	if not is_instance_valid(layer):
		if is_instance_valid(stale):
			stale.queue_free()
		screen_root.modulate.a = 1.0
		return
	await get_tree().process_frame   # let the new screen lay out first
	if is_instance_valid(stale):
		stale.queue_free()
	screen_root.modulate.a = 1.0
	_restore_hover()
	if is_instance_valid(layer):
		# spells show in the middle of the table, between the two rows of units
		var center = Vector2.ZERO
		if is_instance_valid(board_rows[0]) and is_instance_valid(board_rows[1]):
			center = (board_rows[0].get_global_rect().get_center() + board_rows[1].get_global_rect().get_center()) / 2.0
		var decks = []
		for n in more.get("deck_nodes", []):
			decks.append(n.get_global_rect() if is_instance_valid(n) else Rect2())
		more["deck"] = decks
		var strip = more.get("foe_hand_node")
		more["foe_hand"] = strip.get_global_rect() if is_instance_valid(strip) else Rect2()
		more["region_of"] = func(id): return _region_of_card(id)
		_fx_sides = {}
		for st in steps:
			if st.get("anim", "") == "death" and st.has("card"):
				_fx_sides[st["card"]] = st.get("side", ME)
		BattleFx.play(steps, layer, widgets, old_rects, orbs, _fx_card, center, origin, more)

# The screen is rebuilt after each move, so the hand card under the pointer is lifted again straight away
# instead of waiting for the pointer to move.
func _restore_hover():
	if not is_inside_tree() or screen != "combat" or (is_instance_valid(aim) and aim.dragging):
		return
	var mp = get_global_mouse_position()
	for i in range(hand_widgets.size() - 1, -1, -1):
		var w = hand_widgets[i]
		if is_instance_valid(w) and w.get_global_rect().has_point(mp):
			w._hover(true)
			restored_hover = w
			return

# Drops a lift made by _restore_hover once the pointer leaves the card (Godot never saw it enter).
func check_restored_hover():
	if restored_hover == null:
		return
	if not is_instance_valid(restored_hover):
		restored_hover = null
		return
	if not restored_hover.get_global_rect().has_point(get_global_mouse_position()):
		if not restored_hover.held:
			restored_hover._hover(false)
		restored_hover = null

# A keyword's name and icon for the "keyword gained" pop (battle_juice.gd).
func _fx_keyword(kw) -> Dictionary:
	var id = str(kw)
	var data = db.keywords.get(id, db.keywords.get(id.get_slice(":", 1) if ":" in id else id, {}))
	return {"name": str(data.get("name", id)), "icon": CardWidget.texture(ArtFolder.keyword_icon(id.get_slice(":", 1) if id.begins_with("base:") else id))}

# Adventure gold for a battle won without your Nexus taking damage (economy "flawless": {"gold"}); 0 outside runs.
func flawless_gold() -> int:
	if run == null:
		return 0
	return max(0, int(progression.economy().get("flawless", {}).get("gold", 0)))

func _flawless_text() -> String:
	var g = flawless_gold()
	return ("+%d gold for a flawless victory" % g) if g > 0 else "Your Nexus took no damage"

func _fx_card(card_id, card_size) -> Variant:
	if game == null or not db.cards.has(card_id):
		return null
	var w = CardWidget.new()
	w.custom_minimum_size = card_size
	w.size = card_size
	var info = _card_info(card_id)
	# a unit that has just died or is about to turn is drawn like the board tile it was: small, or wide in the lane.
	# Board tiles are about square or wider, cards in hand are tall (the size may include a hover scale).
	var board = db.cards[card_id]["type"] == "unit" and card_size.y > 0 and card_size.x / card_size.y >= 0.85
	if board:
		info.erase("cost")
		info["level"] = champion_level(card_id)
		_tile_info(info, _fx_sides.get(card_id, ME), null, card_size.x / card_size.y >= 1.48)   # lane cards are 1.6 wide, back-row tiles about 1.36
	w.setup(info, "none", board)
	return w

var _fx_sides = {}   # card id -> side of the units that die in the step being played (which edge a ghost's stats sit on)

func _remember_state():
	fx_before = BattleFx.snapshot(game)
	last_stack = game.stack.size()
	last_health = {}
	for p in range(2):
		last_nexus[p] = game.players[p]["nexus"]
		for u in game.players[p]["board"]:
			last_health[u["uid"]] = game.health_of(u)
			seen_units[u["uid"]] = true

# The region a card shows on its badge ("" for Neutral cards): the card library's rule, built once per database.
var _region_lib = null
func card_region(id) -> String:
	if _region_lib == null or _region_lib.db != db:
		_region_lib = load("res://src/content/card_library.gd").new(db)
	var r = str(_region_lib.region_of(CardDB.base_of(str(id)) if db.cards.has(CardDB.base_of(str(id))) else id))
	return "" if r == "Neutral" else _region_lib.clean_region(r)

func _card_info(id):
	var data = db.cards[id]
	var out = {"id": id, "name": data["name"], "cost": data["cost"], "kind": CardView.kind_of(data), "type": data["type"],
		"keywords": _kw_names(data.get("keywords", [])), "keyword_ids": data.get("keywords", []).duplicate(), "text": data.get("text", "")}
	if data.has("art"):
		out["art"] = data["art"]
	if db.art_file(id) != "":
		out["art_file"] = db.art_file(id)
	if data.has("items"):
		out["items"] = _item_marks(data["items"])
	if data.has("rarity"):
		out["rarity"] = data["rarity"]
	var region = card_region(id)
	if region != "":
		out["region"] = region
	if data["type"] in ["unit", "equipment"]:
		out["power"] = data["power"]
		out["health"] = data["health"]
	if data["type"] == "spell":
		out["subtitle"] = data["speed"].capitalize() + " spell"
	elif data.has("subtypes"):
		out["subtitle"] = CardView.subtype_line(data)
	if data.has("countdown"):
		out["countdown"] = data["countdown"]
	var accent = FrameAccents.look_of(data)
	if accent != "":
		out["frame_accent"] = accent
	# A card changed in hand shows its new cost and stats against the plain card.
	if data.has("hand_mods"):
		var plain = db.cards[db.strip_mods(id)]
		out["base_cost"] = plain["cost"]
		if data["type"] == "unit":
			out["base_power"] = plain["power"]
			out["base_health"] = plain["health"]
	return out

# A unit in hand shows the stats it will be summoned with at this battle's Power Fantasy level.
func _with_power_fantasy(info, p):
	if game == null:
		return info
	# Power dials: below Power Fantasy the card's text shows the damage, healing and buffs you will really get.
	var m = game.effect_amount_mult(p, {"sheet_card": str(info.get("id", ""))})
	if m < 0.999 and typeof(info.get("text")) == TYPE_STRING:
		info["text"] = DialText.rewrite(info["text"], m)
	if info.get("type", "") != "unit":
		return info
	# Everywhere buffs: the card in hand shows the keywords they give and the Everywhere mark.
	var ew = game.everywhere_bonus(p, info["id"])
	if ew["count"] > 0:
		var ids = info.get("keyword_ids", []).duplicate()
		for kw in ew["keywords"] + ew["stacks"].keys():
			if not ids.has(kw):
				ids.append(kw)
		info["keywords"] = _kw_names(ids)
		if db.keywords.has("everywhere"):
			ids.append("everywhere")
		info["keyword_ids"] = ids
	var shown = game.shown_stats(p, info["id"])
	if shown[0] != info["power"] or shown[1] != info["health"]:
		info["base_power"] = info.get("base_power", info["power"])
		info["base_health"] = info.get("base_health", info["health"])
		info["power"] = shown[0]
		info["health"] = shown[1]
	return info

# Item gems on a card: [{name, rarity}].
func _item_marks(list):
	var out = []
	for iid in list:
		var it = db.items.get(iid, {})
		out.append({"id": iid, "name": it.get("name", iid), "rarity": it.get("rarity", "common")})
	return out

func _kw_names(list):
	var out = []
	for kw in list:
		out.append(db.keywords[kw]["name"] if db.keywords.has(kw) else kw)
	return out

# A unit's keyword names, with the count for stacking keywords ("Sunder 3").
func _unit_kw_names(u):
	var out = []
	for kw in game.keywords_of(u):
		var name = db.keywords[kw]["name"] if db.keywords.has(kw) else kw
		out.append("%s %d" % [name, game.stacks_of(u, kw)] if game.is_stacking(kw) else name)
	return out

func _unit_info(u):
	var data = game.card(u["card"])
	var status = _unit_markers(u)
	if u["frozen"]:
		status.append("FROSTBITTEN")
	if u["stunned"]:
		status.append("STUNNED")
	if u["equip"] != "":
		status.append("[" + game.card(u["equip"])["name"] + "]")
	if u.get("silenced", false):
		status.append("SILENCED")
	return {"id": u["card"], "name": data["name"], "kind": "champion" if game.is_champion(u) else "unit", "type": "unit",
		"power": game.power_of(u), "health": game.health_of(u), "base_power": data["power"], "base_health": data["health"],
		"damaged": u["damage"] > 0, "keywords": _unit_kw_names(u), "keyword_ids": game.keywords_of(u), "status": status, "text": data.get("text", ""),
		"art": data.get("art", {}), "art_file": db.art_file(u["card"]), "items": _item_marks(data.get("items", [])),
		"level": champion_level(u["card"])}

# Which form of its champion a card is: 1 for the card you play, 2 after one level-up, 3 for the final form
# (also 1 for cards that are no champion form). Board tiles show a pip per level gained.
var _form_levels = {}
var _form_levels_db = null

func champion_level(card_id) -> int:
	if not is_same(_form_levels_db, db):
		_form_levels_db = db
		_form_levels = {}
		var parent = {}
		for id in db.cards:
			for form in CardDB.level_forms(db.cards[id]):
				if form != "" and form != id and not parent.has(form):
					parent[form] = id
		for form in parent:
			var level = 1
			var at = form
			while parent.has(at) and level < 6:
				at = parent[at]
				level += 1
			_form_levels[form] = level
	return int(_form_levels.get(CardDB.base_of(str(card_id)), 1))

func _log_text():
	var lines = []
	var first = max(0, game.log_lines.size() - 30)
	for i in range(game.log_lines.size() - 1, first - 1, -1):
		lines.append(game.log_lines[i].replace("P0:", "You:").replace("P1:", "Enemy:"))
	return CardView.join_lines(lines)

func _status_line(p, who):
	var pl = game.players[p]
	return "%s    Nexus %d    |    Mana %d/%d    Spell mana %d    |    Hand %d    Deck %d%s" % [who, pl["nexus"],
		pl["mana"], pl["gems"], pl["spell_mana"], pl["hand"].size(), pl["deck"].size(),
		"    |    ATTACK TOKEN" if pl["attack_token"] else ""]

func _stack_line():
	if game.stack.is_empty():
		return " "
	var names = []
	for item in game.stack:
		var who = "yours" if item["player"] == ME else "enemy"
		var aim = ""
		var u = game.find_unit(item["target"])
		var l = game.find_landmark(item["target"])
		if u != null:
			aim = " on " + game.card(u["card"])["name"]
		elif l != null:
			aim = " on " + game.card(l["card"])["name"]
		names.append("%s (%s)%s" % [db.cards[item["card"]]["name"], who, aim])
	return "Spells waiting: " + CardView.join_lines(names, ", ")

func _defending():
	return game.phase == "block" and game.stack.is_empty() and game.priority == ME and game.attacking_player == FOE

func _prompt():
	if message != "":
		return message
	if watching and not replay_queue.is_empty():
		return "Watching a replay: step %d of %d. Skip jumps to the end." % [game.history.size(), game.history.size() + replay_queue.size()]
	if game.phase == "over":
		if game.winner == 2:
			return "DRAW"
		return "VICTORY!" if game.winner == ME else "DEFEAT"
	if game.phase == "mulligan":
		return "Swap any cards you don't want, then press the dial."
	if _my_choice():
		return "Choose one of the cards."
	if game.priority != ME:
		return "Waiting for the enemy."
	if selected_hand != -1:
		var chosen = game.card(game.players[ME]["hand"][selected_hand])
		var picks = game.target_specs(chosen).size()
		if picks > 1:
			return "Choose target %d of %d (blue border) for %s." % [picked_targets.size() + 1, picks, chosen["name"]]
		return "Choose a target (blue border) for %s." % chosen["name"]
	if _defending():
		return "Enemy attack! Drag a unit up across from an attacker to block it, or tap your unit, then the attacker."
	if not game.stack.is_empty():
		return "A spell is waiting. Respond with a green card, or let it resolve."
	if game.phase == "combat_response":
		if game.attacking_player != ME:
			return "The fight is about to start. Answer with a combat spell, or let it begin."
		return "Blocks are set. Play a combat spell, or start the fight."
	if game.can_attack(ME):
		return "Your turn: drag units up to attack, play a green card, or pass."
	return "Your turn: play a green card, or pass."

func _pass_text():
	if not game.stack.is_empty():
		return "Resolve"
	if game.phase == "combat_response":
		return "Fight!"
	if game.phase == "block":
		return "OK"
	return "End round" if game.passes >= 1 else "Pass"

# The main action shown on the round ring: [caption, callback or null, highlighted].
func _primary():
	if watching:
		if game.phase == "over" or replay_queue.is_empty():
			return ["HISTORY", show_history, true]
		return ["WATCHING", null, false]
	if game.phase == "over":
		if run != null:
			return ["CONTINUE" if game.winner == ME else "RESULTS", _on_battle_done, true]
		if battle_config.get("source", "") == "tournament":
			return ["BRACKET", show_tournament, true]
		if battle_config.has("puzzle"):
			var next = next_puzzle()
			if game.winner == ME and next != "":
				return ["NEXT PUZZLE", start_puzzle.bind(next), true]
			return ["TRY AGAIN", start_puzzle.bind(battle_config["puzzle"]), game.winner != ME]
		return ["AGAIN", start_config.bind(battle_config), false]
	if game.phase == "mulligan":
		return ["READY" if mulligan_pick.is_empty() else "SWAP %d" % mulligan_pick.size(), _on_confirm_mulligan, true]
	if _my_choice():
		return ["CHOOSE", null, false]
	if game.priority != ME:
		return ["ENEMY TURN", null, false]
	if selected_hand != -1:
		return ["CANCEL", _on_clear, false]
	if _defending():
		return ["NO BLOCK" if blocks.is_empty() else "BLOCK %d" % blocks.size(), _on_confirm_blocks, not blocks.is_empty()]
	if not attack_group.is_empty() and game.can_attack(ME):
		return ["ATTACK %d" % attack_group.size(), _on_attack, true]
	return [_pass_text().to_upper(), _on_pass, false]

# Feats the last move's animations added to the result screen (DOUBLE KILL...), kept for its redraws.
var end_feats = []
var end_feats_for = -1   # the battle_serial they belong to

func note_feat(text, sub = ""):
	if end_feats_for != battle_serial:
		end_feats = []
		end_feats_for = battle_serial
	for f in end_feats:
		if f["text"] == text:
			return
	end_feats.append({"text": text, "sub": sub})

# The result screen's buttons, [caption, callback, primary]: the ring's action, then Back to studio / Main menu.
func result_actions() -> Array:
	var out = []
	var main_action = _primary()
	if main_action[1] != null:
		out.append([main_action[0], main_action[1], true])
	if watching or run == null:
		if not watching and studio != null and (battle_name.begins_with("Playtest") or encounter_id.begins_with("custom:")):
			out.append(["BACK TO STUDIO", show_studio, false])
		if not watching and battle_config.has("puzzle"):
			if game.winner == ME:
				out.append(["TRY AGAIN", start_puzzle.bind(battle_config["puzzle"]), false])
			out.append(["PUZZLES", show_puzzles, false])
		out.append(["MAIN MENU", show_menu, false])
	return out

# Secondary actions under the ring.
func _build_controls(box):
	if watching:
		_bar_button(box, "Main menu", show_menu)
		return
	if game.phase == "over":
		if run == null:
			if studio != null and (battle_name.begins_with("Playtest") or encounter_id.begins_with("custom:")):
				_bar_button(box, "Back to studio", show_studio)
			if battle_config.has("puzzle"):
				_bar_button(box, "Puzzles", show_puzzles)
			_bar_button(box, "Main menu", show_menu)
		return
	if game.phase == "mulligan" or game.priority != ME or selected_hand != -1 or _my_choice():
		return
	if not _defending() and game.can_attack(ME):
		var all = _bar_button(box, "Select all", _on_select_all)
		all.tooltip_text = "Choose every unit that can attack"
	# Clear goes beside Select all: with Pass instead between them each button took a row of its own on phones
	if not blocks.is_empty() or not attack_group.is_empty():
		_bar_button(box, "Clear", _on_clear)
	if not _defending() and game.can_attack(ME) and not attack_group.is_empty():
		_bar_button(box, "Pass instead", _on_clear_and_pass)

func _on_clear_and_pass():
	attack_group = {}
	selected_unit = -1
	_on_pass()

# A back row: the side's units that are not in the fight, and its landmarks. Cards shrink to fit a full row.
func _fill_board(row, side, pairs = []):
	board_rows[side] = row
	var pl = game.players[side]
	var in_lane = _lane_units(side, pairs)
	var units = pl["board"].filter(func(u): return not in_lane.has(u["uid"]))
	var marks = SpotMarks.waiting(game, side)   # Spots/Rugs waiting on empty positions (spot_marks.gd)
	var n = units.size() + marks.size() + pl["landmarks"].size()
	if n == 0:
		return   # an empty row is plain table (no placeholder words)
	var size = board_card_size(n)
	row.add_theme_constant_override("separation", 10 if size == BOARD_CARD else 4)
	for u in units:
		var slot = _unit_slot(row, u, side, size, true)
		var kw = SpotMarks.under(game, side, u)
		if kw != "":
			var glow = SpotMarks.SpotGlow.new().setup(db, kw, size)
			glow.name = "SpotGlow"
			slot.add_child(glow)
			slot.move_child(glow, 0)   # behind the card
	for m in marks:
		_spot_tile(row, m, side, size, m["pos"] == pl["board"].size())
	for l in pl["landmarks"]:
		_landmark_card(row, l, side, size)

# Spots and Rugs (The Forgotten One): a mark waiting on an empty position of a back row, where the next unit lands.
# Hovering it (a tap or long-press on phones) explains it and threads it to the champion that lays the marks.
var spot_tiles = []   # [[SpotTile, side], ...] on the board now

func _spot_tile(row, mark, side, size, next):
	var tile = SpotMarks.SpotTile.new().setup(db, mark, next)
	tile.name = "SpotTile_%d" % int(mark["pos"])
	tile.custom_minimum_size = size
	tile.size = size
	row.add_child(tile)
	if mark["kw"] == "":
		return tile
	spot_tiles.append([tile, side])
	var by = int(mark.get("by", 1 - side))
	tile.set_meta("by", by)
	tile.link_targets = func(): return _spot_makers(by, "own" if by == side else "enemy")
	var detail = SpotMarks.detail(db, mark, side, ME)
	var info = {"keyword_ids": [mark["kw"]]}
	tile.mouse_entered.connect(func():
		_show_inspect(detail, tile, info)
		tile.set_linked(true))
	tile.mouse_exited.connect(func():
		_hide_inspect()
		tile.set_linked(false))
	if effects_level() == "full" and not UITheme.reduced_motion:
		tile.pulse()
	return tile

# The widgets a mark of player `by` threads to: that side's champions on the board that lay marks there ("enemy" or
# "own" positions, SpotMarks.is_maker), else its Nexus.
func _spot_makers(by, where = "") -> Array:
	var out = []
	for u in game.players[by]["board"]:
		if SpotMarks.is_maker(db, u["card"], where) and is_instance_valid(unit_widgets.get(u["uid"])):
			out.append(unit_widgets[u["uid"]])
	if out.is_empty() and nexus_widgets.size() > by and is_instance_valid(nexus_widgets[by]):
		out.append(nexus_widgets[by])
	return out

# Hovering a mark-laying champion threads every mark of the kind it lays that its side laid (Juleth: the enemy's
# Spots, Jarek: your Rugs).
func link_spots(by, on, card_id = ""):
	for e in spot_tiles:
		var t = e[0]
		if not is_instance_valid(t) or int(t.get_meta("by", -1)) != by:
			continue
		if card_id == "" or SpotMarks.is_maker(db, card_id, "own" if e[1] == by else "enemy"):
			t.set_linked(on)

# Units of this side standing in the lane for the fight in pairs.
func _lane_units(side, pairs):
	var out = {}
	for p in pairs:
		var uid = p["a"] if p["side"] == side else p["b"]
		if uid != -1:
			out[uid] = true
	return out

# Card size in a back row of n cards: full size while they fit, narrower after that.
func board_card_size(n):
	var room = _table_w() - 24
	if n * (BOARD_CARD.x + 10) - 10 <= room:
		return BOARD_CARD
	var w = floor((room - 4 * (n - 1)) / float(max(1, n)))
	return Vector2(w, round(w * BOARD_CARD.y / BOARD_CARD.x))

# Each unit sits in a fixed slot, so animations can move the card without the row re-laying it out.
func _unit_slot(parent, u, side, card_size, compact, lane = false):
	var slot = Control.new()
	slot.custom_minimum_size = card_size
	slot.size = card_size
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(slot)
	var w = _card_widget(slot, _tile_info(_unit_info(u), side, u, lane), _unit_mark(u, side), card_size, compact,
		_on_unit.bind(u["uid"], side), CardView.unit_details(game, u))
	unit_widgets[u["uid"]] = w
	target_widgets[u["uid"]] = w
	if side == ME:
		w.gui_input.connect(_on_unit_input.bind(u["uid"], side, w))
	if SpotMarks.is_maker(db, u["card"]):
		w.mouse_entered.connect(link_spots.bind(side, true, u["card"]))
		w.mouse_exited.connect(link_spots.bind(side, false, u["card"]))
	if not lane and effects_level() == "full" and not UITheme.reduced_motion and is_inside_tree():
		var data = db.cards.get(db.base_of(u["card"]), {})
		CardWeight.breathe(slot, int(u["uid"]), CardWeight.tier(int(data.get("cost", 0)), bool(data.get("champion", false))))
	return slot

# Board cards are drawn as tiles (CardWidget): stats on the edge facing the centre line, and the looks of the
# unit's keywords and statuses (KeywordFx). A unit in the battle lane is the wide full-art card (lane).
func _tile_info(info, side, u = null, lane = false):
	info["tile"] = true
	if lane:
		info["full_art"] = true
	info["stats_edge"] = "top" if side == ME else "bottom"
	if u != null:
		info["uid"] = u["uid"]
		info["damage"] = u["damage"]
		var st = []
		if u["frozen"]:
			st.append("frostbite")
		if u["stunned"]:
			st.append("stun")
		if u.get("silenced", false):
			st.append("silence")
		info["fx_status"] = st
		# Masquerade: only the Mask's owner sees that it is a Mask.
		if u.has("mask_of") and side == ME:
			info["keyword_ids"] = info.get("keyword_ids", []) + ["mask"]
			info["subtitle"] = "Mask"
		# Veiled: only its owner sees what the face-down stand-in really is.
		if u.has("veiled_card") and side == ME and db.cards.has(str(u["veiled_card"])):
			info["subtitle"] = "Veiled: " + str(db.cards[str(u["veiled_card"])]["name"])
		# Everywhere: a unit that took an Everywhere buff when it was summoned wears the mark (its hover explains it).
		if int(u.get("everywhere", 0)) > 0 and db.keywords.has("everywhere"):
			info["keyword_ids"] = info.get("keyword_ids", []) + ["everywhere"]
	return info

# ---------- dragging units into the lane ----------
# Press one of your units and move it: while you can attack, drop it into the lanes to make it an attacker (or on an
# enemy to challenge it, for a Challenger) and drag an attacker back down to take it out again. While you block,
# drop it in the column of an enemy attacker (or on the attacker) to block it, and drag it back down to stop.
# Clicking still works as before; a drop is never also a click.
const UNIT_DRAG_START = 12.0

func _on_unit_input(event, uid, side, w):
	if watching or game == null or game.priority != ME or game.phase in ["mulligan", "over"] or selected_hand != -1:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			unit_drag = {"uid": uid, "side": side, "w": w, "at": event.global_position, "dragging": false}
		elif unit_drag.get("dragging", false) and unit_drag.get("uid") == uid:
			w.accept_event()   # a drop is not also a click
			var at = event.global_position
			unit_drag = {}
			_drop_unit(uid, at)
		else:
			unit_drag = {}
	elif event is InputEventMouseMotion and unit_drag.get("uid", -1) == uid:
		var pos = event.global_position
		if not unit_drag["dragging"]:
			if pos.distance_to(unit_drag["at"]) < UNIT_DRAG_START or not _unit_draggable(uid):
				return
			unit_drag["dragging"] = true
			unit_drag["grab"] = pos - w.global_position
			_hide_inspect()
			w.held = true
			w.z_index = 30
			w.scale = Vector2(1.05, 1.05)
			_show_drop_zone(uid)
		w.global_position = pos - unit_drag["grab"]

func _unit_draggable(uid):
	if _defending():
		return true
	return game.phase == "main" and game.can_attack(ME) and game.stack.is_empty()

# While you drag a unit, your lane lights up and says what a drop there does (attack, block or stay home).
func _show_drop_zone(uid):
	var row = lane_rows[ME] if lane_rows.size() > ME else null
	if row == null or not is_instance_valid(row) or not is_instance_valid(row.get_parent()):
		return
	var zone = Panel.new()
	zone.name = "DropZone"
	zone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box = StyleBoxFlat.new()
	box.bg_color = Color(UITheme.GOLD, 0.08)
	box.border_color = Color(UITheme.GOLD_BRIGHT, 0.75)
	box.set_border_width_all(2)
	box.set_corner_radius_all(10)
	zone.add_theme_stylebox_override("panel", box)
	var label = Label.new()
	label.text = drop_zone_text(uid)
	label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	label.offset_top = 6
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.heading(label, 12, Color(UITheme.GOLD_BRIGHT, 0.9), 4, 700)
	zone.add_child(label)
	row.get_parent().add_child(zone)
	if not _defending():
		_glow_challenge_targets(uid)

# While you drag a unit that can pull enemies into blocking (Challenger, or Vulnerable enemies), those enemies glow
# red: drop it on one to challenge it. The glow goes with the next refresh (a drop always refreshes).
func _glow_challenge_targets(uid):
	for e in challenge_targets(uid):
		var w = unit_widgets.get(e)
		if not is_instance_valid(w):
			continue
		var glow = Panel.new()
		glow.name = "ChallengeGlow"
		glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var box = StyleBoxFlat.new()
		box.bg_color = Color(0.9, 0.15, 0.1, 0.12)
		box.border_color = Color(1.0, 0.35, 0.25, 0.95)
		box.set_border_width_all(3)
		box.set_corner_radius_all(8)
		glow.add_theme_stylebox_override("panel", box)
		w.add_child(glow)

# What the lighted lane says while you drag unit uid.
func drop_zone_text(uid):
	if _defending():
		var blocking = blocks.values().has(uid)
		return "DROP ACROSS FROM AN ATTACKER TO BLOCK" + ("  -  DRAG DOWN TO STOP BLOCKING" if blocking else "")
	var pull = not challenge_targets(uid).is_empty()
	if attack_group.has(uid):
		return "DRAG DOWN TO YOUR ROW TO KEEP IT HOME" + ("  -  DROP ON A GLOWING ENEMY TO CHALLENGE IT" if pull else "")
	return "DROP HERE TO ATTACK" + ("  -  OR ON A GLOWING ENEMY TO CHALLENGE IT" if pull else "")

# How far into your back row (share of its height, from its top) a drop still counts as a drop into the lanes:
# on a phone the finger covers the card, so a unit that is mostly out of its row counts as moved up.
const DROP_SLACK = 0.35

# What dropping your unit at a point does: works out where it landed, then drop_unit_on decides.
func _drop_unit(uid, at):
	var back_top = INF
	if is_instance_valid(board_rows[ME]) and is_instance_valid(board_rows[ME].get_parent()):
		var r = board_rows[ME].get_parent().get_global_rect()
		back_top = r.position.y + r.size.y * DROP_SLACK
	var into_lanes = at.y < back_top
	return drop_unit_on(uid, into_lanes, _unit_at(at, FOE) if into_lanes else -1, _attacker_at(at) if into_lanes else -1)

# Your unit dropped into the lanes (into_lanes) or back in your back row, over enemy unit foe and in the column of
# enemy attacker attacker (-1 for none). Returns true when your attack or blocks changed.
func drop_unit_on(uid, into_lanes, foe, attacker):
	var changed = false
	if _defending():
		var blocking = -1
		for key in blocks:
			if blocks[key] == uid:
				blocking = key
		if into_lanes and attacker != -1 and attacker != blocking:
			if _can_assign_block(uid, attacker):
				if blocking != -1:
					blocks.erase(blocking)
				blocks[attacker] = uid
				changed = true
			else:
				message = "That unit can't block this attacker."
		elif not into_lanes and blocking != -1:
			blocks.erase(blocking)
			changed = true
		selected_unit = -1
	elif game.can_attack(ME):
		var joined = false
		if into_lanes and not attack_group.has(uid) and game.can_be_attacker(game.find_unit(uid)):
			attack_group[uid] = -1
			changed = true
			joined = true
		selected_unit = -1
		if into_lanes and foe != -1 and attack_group.has(uid):
			if _can_challenge(uid, foe):
				attack_group[uid] = foe
				changed = true
				message = "%s challenges %s." % [_unit_name(uid), _unit_name(foe)]
			elif foe != attack_group[uid]:
				message = "Only a Challenger can pull that enemy into blocking."
		elif into_lanes and joined:
			_offer_challenge(uid)   # dropped in the lane: pick who it challenges with a tap
		elif not into_lanes and attack_group.has(uid):
			attack_group.erase(uid)
			changed = true
	_refresh()
	return changed

# The enemy unit whose card is under the point, or -1.
func _unit_at(at, side):
	for u in game.players[side]["board"]:
		var w = unit_widgets.get(u["uid"])
		if is_instance_valid(w) and w.get_global_rect().has_point(at):
			return u["uid"]
	return -1

# The enemy attacker whose lane column holds the point (its card, or the space across from it), or -1.
func _attacker_at(at):
	var best = -1
	var best_d = INF
	for a in game.attacks:
		var w = unit_widgets.get(a["attacker"])
		if not is_instance_valid(w):
			continue
		var r = w.get_global_rect()
		var d = abs(r.get_center().x - at.x)
		if d <= r.size.x / 2 + LANE_GAP / 2 and d < best_d:
			best = a["attacker"]
			best_d = d
	return best

func _landmark_card(parent, l, side, card_size):
	var info = _card_info(l["card"])
	info["countdown"] = l["countdown"]
	info.erase("cost")
	if _is_target(l["uid"]):
		info["status"] = ["(valid target)"]
	target_widgets[l["uid"]] = _card_widget(parent, _tile_info(info, side), "target" if _is_target(l["uid"]) else "none", card_size, true,
		_on_landmark.bind(l["uid"]), CardView.details(game, side, l["card"]))

# ---------- battle lanes ----------
# While a fight is declared (or you are lining up an attack or blocks) the units in it leave the back rows and face
# each other in the two lanes: each attacker in its side's lane, its blocker straight across the centre line (or an
# open place), one column per pair, so the columns of the two lanes line up.
var BOARD_CARD = Vector2(150, 110)   # (main._table_dims) a landscape tile in a back row (astralab's board frame); the stat badges sit on its top or bottom edge
var LANE_CARD = Vector2(240, 148)    # (main._table_dims) the wide full-art card a unit becomes in the battle lane
const LANE_CARD_MIN_W = 104.0          # narrower than this (very many pairs) and the lane card shrinks as a whole
const LANE_GAP = 14

# [{"a": attacker uid, "b": blocker uid or -1, "side": attacking side}] in lane order, or [] when there is no fight.
func combat_pairs():
	if game != null and not fight_lane.is_empty() and fight_lane_step == game.history.size() and game.attacks.is_empty():
		return fight_lane
	return _live_pairs()

# A fight that has just been resolved stays in the lanes while its blows play out (fight_lane, set in _refresh),
# then the survivors go back to the back rows.
var fight_lane = []
var fight_lane_step = -1
var _last_fight = []

func _live_pairs():
	var out = []
	if game == null or game.phase in ["mulligan", "over"]:
		return out
	if not game.attacks.is_empty():
		for a in game.attacks:
			var b = a["blocker"]
			if b == -1 and blocks.has(a["attacker"]):
				b = blocks[a["attacker"]]
			out.append({"a": a["attacker"], "b": b, "side": game.attacking_player})
	elif game.phase == "main" and not attack_group.is_empty():
		for uid in attack_group:
			out.append({"a": uid, "b": attack_group[uid], "side": ME})
	return out

# When the declared fight has just been resolved, keep its pairs on screen for this step (dead units leave an
# empty place) and send the survivors back once the animation is over.
func _keep_fight_lane():
	var declared = [] if game.attacks.is_empty() else _live_pairs()
	if declared.is_empty() and not _last_fight.is_empty() and is_inside_tree() and effects_level() != "off" \
			and is_same(fx_game, game) and fight_lane_step != game.history.size():
		fight_lane = []
		for p in _last_fight:
			fight_lane.append({"a": p["a"], "b": p["b"], "side": p["side"], "done": true})
		fight_lane_step = game.history.size()
		_end_fight_lane.call_deferred(game, fight_lane_step)
	_last_fight = declared

func _end_fight_lane(for_game, step):
	if not is_inside_tree():
		return
	await get_tree().create_timer(BattleFx.duration(last_fx_plan) + 0.2).timeout
	if is_same(game, for_game) and fight_lane_step == step:
		fight_lane = []
		fight_lane_step = -1
		if screen == "combat" and game.history.size() == step:
			_refresh()

# Size of one lane card for n pairs: full width while they fit across the table. With more pairs the cards get
# narrower but keep their height (the picture is cut narrower, the stats and icons stay as big).
func lane_card_size(n):
	var room = _table_w() - 24
	var w = floor(min(LANE_CARD.x, (room - LANE_GAP * max(0, n - 1)) / float(max(1, n))))
	if w >= LANE_CARD_MIN_W:
		return Vector2(w, LANE_CARD.y)
	return Vector2(w, round(w * LANE_CARD.y / LANE_CARD_MIN_W))

# One side's lane: its attacker or blocker for each pair (or an open place), in the shared column order.
# An empty lane shows a faint hint while you can attack or must block.
func _fill_lane(row, side, pairs):
	lane_rows[side] = row
	if pairs.is_empty():
		var hint = ""
		if side == ME and not watching and game.priority == ME and game.phase == "main" and game.can_attack(ME) and selected_hand == -1:
			hint = "DRAG UNITS HERE" if UITheme.upright else "DRAG UNITS HERE TO ATTACK"   # (upright: 600 wide)
		if hint != "":
			var l = _add_label(row, hint, 11)
			UITheme.heading(l, 11, Color(UITheme.FAINT, 0.55), 5, 600)
			# one press sends every unit that can attack into the lane (the A key does the same)
			if game.players[ME]["board"].any(func(u): return game.can_be_attacker(u)):
				var all = _bar_button(row, "\u2694  Attack all" if UITheme.upright else "\u2694  Attack with all", _on_select_all)
				all.name = "AttackAll"
				all.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				UITheme.primary(all)
				all.tooltip_text = "Send every unit that can attack into the lane (key A)"
		return
	var size = lane_card_size(pairs.size())
	for p in pairs:
		var uid = p["a"] if p["side"] == side else p["b"]
		var u = game.find_unit(uid) if uid != -1 else null
		if u != null and u["owner"] == side:
			_unit_slot(row, u, side, size, true, true)
		else:
			var text = ""
			var challenger = -1
			if not p.has("done"):
				text = "UNBLOCKED" if not game.attacks.is_empty() else "OPEN"
				if side == ME and _defending():
					text = "BLOCK HERE"
				elif side == FOE and game.attacks.is_empty() and p["side"] == ME and not challenge_targets(p["a"]).is_empty():
					# across from an attacker that can challenge: pick its enemy from here
					challenger = p["a"]
					text = "NOW TAP AN ENEMY TO CHALLENGE" if selected_unit == challenger else "TAP HERE TO CHALLENGE AN ENEMY"
			var slot = _open_slot(size, text)
			if challenger != -1:
				_challenge_slot(slot, challenger)
			row.add_child(slot)

# The open place across from your Challenger while you line up an attack: tapping it picks that attacker, so the
# next tap on an enemy challenges it.
func _challenge_slot(slot, attacker_uid):
	slot.name = "ChallengeSlot"
	slot.mouse_filter = Control.MOUSE_FILTER_STOP
	slot.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	slot.tooltip_text = "Pick which enemy %s pulls into blocking" % _unit_name(attacker_uid)
	var box = slot.get_theme_stylebox("panel").duplicate()
	box.border_color = Color(1.0, 0.35, 0.25, 0.8 if selected_unit == attacker_uid else 0.45)
	box.set_border_width_all(2)
	slot.add_theme_stylebox_override("panel", box)
	for l in slot.get_children():
		if l is Label:
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.add_theme_color_override("font_color", Color(1.0, 0.55, 0.45, 0.85))
	slot.gui_input.connect(func(event):
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			pick_challenger(attacker_uid))

# Picks your attacker so the next tap on an enemy chooses who it challenges.
func pick_challenger(attacker_uid):
	if game == null or game.priority != ME or not attack_group.has(attacker_uid) or challenge_targets(attacker_uid).is_empty():
		return false
	selected_hand = -1
	selected_unit = attacker_uid
	message = CHALLENGE_HINT
	_refresh()
	return true

# An empty place across from an attacker: nobody blocks it (yet).
func _open_slot(size, text):
	var slot = PanelContainer.new()
	slot.custom_minimum_size = size
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box = StyleBoxFlat.new()
	box.bg_color = Color(0.02, 0.03, 0.10, 0.35)
	box.border_color = Color(UITheme.GOLD, 0.22)
	box.set_border_width_all(1)
	box.set_corner_radius_all(10)
	slot.add_theme_stylebox_override("panel", box)
	var label = Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UITheme.heading(label, 11, Color(UITheme.FAINT, 0.55), 3, 600)
	slot.add_child(label)
	return slot

func _card_widget(parent, info, mark, card_size, compact, callback, detail):
	var w = CardWidget.new()
	w.custom_minimum_size = card_size
	w.size = card_size
	w.setup(info, mark, compact)
	w.pressed.connect(callback)
	w.mouse_entered.connect(func(): _show_inspect(detail, w, info))
	w.mouse_exited.connect(_hide_inspect)
	parent.add_child(w)
	return w

const HAND_REST_Y = 10.0   # top of a resting hand card inside the hand strip
const HAND_LIFT = 108.0    # how far a hovered hand card rises (far enough to show it whole)
const HAND_LIFT_TOUCH = 118.0   # the phone hand sits lower: its lifted card rises further, to show whole
const UPRIGHT_HAND_FOOT = 12.0   # below the whole hand card in the upright layout (room for it to sink)
const UPRIGHT_TURN_DOWN = 8.0
const UPRIGHT_HAND_LIFT = 24.0  # ...where a card under the finger only rises a little (it shows whole already)
func _hand_lift() -> float:
	if UITheme.upright:
		return UPRIGHT_HAND_LIFT
	if UITheme.phone_battle:   # the phone board: just far enough to show the whole card
		return PHONE_HAND_CARD.y - (PHONE_HAND_STRIP - HAND_REST_Y) + 8.0
	return HAND_LIFT_TOUCH if UITheme.touch else HAND_LIFT
const HAND_TURN_UP = 0.0   # astralab: on your move the hand sits up ready (any higher shows the names twice)...
const HAND_TURN_DOWN = 18.0   # ...and while the enemy acts it sinks down out of the way
const HAND_TURN_TIME = 0.3
var hand_turn_shift = 0.0   # where the hand rested last time it was drawn (for the rise/sink glide)

const HAND_PEEK_TIME = 0.24   # the whole hand rising while the pointer is on it (astralab's hand hover timing)
const HAND_PEEK_GAP = 4.0     # how much of the risen cards still stays below the screen's edge
const HAND_PEEK_LEAVE = 0.12  # a short wait before it sinks, so moving from card to card does not bob it
var hand_peek_on = false
var hand_peek_px = 0.0
var _hand_rise = null
var _peek_serial = 0

func _on_hand_enter():
	_peek_serial += 1
	set_hand_peek(true)

func _on_hand_leave():
	_peek_serial += 1
	if not is_inside_tree():
		set_hand_peek(false)
		return
	var serial = _peek_serial
	get_tree().create_timer(HAND_PEEK_LEAVE).timeout.connect(func():
		if serial == _peek_serial:
			set_hand_peek(false))

func set_hand_peek(on):
	if game == null or game.phase == "mulligan" or game.phase == "over":
		on = false
	if on == hand_peek_on:
		return
	hand_peek_on = on
	_peek_ribbons(on)
	if not is_instance_valid(_hand_rise):
		return
	var to = Vector2(0, -hand_peek_px if on else 0.0)
	if is_inside_tree() and effects_level() != "off" and not UITheme.reduced_motion:
		var t = _hand_rise.create_tween()
		Motion.prop(t, _hand_rise, "position", _hand_rise.position, to, HAND_PEEK_TIME, Motion.HOVER)
	else:
		_hand_rise.position = to

# The name ribbons along the top of resting hand cards hide while the hand is risen (the cards show whole).
func _peek_ribbons(up):
	for w in hand_widgets:
		var pk = w.get_node_or_null("HandPeek") if is_instance_valid(w) else null
		if pk != null:
			pk.set_meta("hand_up", up)
			pk.visible = not up and not (w.is_hovered() if w.has_method("is_hovered") else false)

# Whether the pointer is over the hand (its strip, or the risen cards above it): a redraw keeps the hand up.
func _pointer_on_hand(holder) -> bool:
	if not is_inside_tree() or not is_instance_valid(holder) or UITheme.touch:
		return false
	var r = holder.get_global_rect()
	r = r.grow_side(SIDE_TOP, hand_peek_px)
	return r.has_point(get_global_mouse_position())

# How far the hand sits from its resting place now: up on your move, down while you wait.
func hand_turn_offset() -> float:
	if game == null or game.phase == "mulligan":
		return 0.0
	var down = UPRIGHT_TURN_DOWN if UITheme.upright else HAND_TURN_DOWN   # (upright: your row sits just under the hand)
	if game.phase == "over" or watching:
		return down
	return -HAND_TURN_UP if game.priority == ME else down

# How much taller the top and bottom margins are than the Automatic edge space gives (Settings > Display "Screen
# edge space" Medium or Large, or a phone's own safe area): the battle page takes it out of the hand strip.
const HAND_STRIP_MIN = 40
const PHONE_HAND_CARD = Vector2(120, 168)       # the phone board's hand (on the 600 canvas: 160x224 on the PC scale)
const PHONE_MULLIGAN_CARD = Vector2(140, 196)
const PHONE_HAND_STRIP = 62
func _extra_edge_height() -> int:
	var plain = SettingsModel.edge_margins({"edge_margin": "auto"}, Rect2i(), Vector2i.ZERO, 1.0, UITheme.touch)
	return max(0, edge_margins[1] + edge_margins[3] - plain[1] - plain[3])

# The hand is fanned: cards overlap and tilt away from the centre.
func _fill_hand(box):
	var hand = game.players[ME]["hand"]
	# the hand sits low, partly below the screen's edge, like cards held in front of you: a card under the pointer
	# rises all the way out (HAND_LIFT) so it can be read in full
	var holder = Control.new()
	# phones: the table and bar need the height; a bigger "Screen edge space" (Medium, Large) comes out of the hand
	# strip too, since the hand peeks out below the screen's edge anyway (since 0.50 the page was 10-26 px too tall)
	var strip_h = PHONE_HAND_STRIP if UITheme.phone_battle else (84 if UITheme.touch else 96)
	holder.custom_minimum_size = Vector2(0, max(HAND_STRIP_MIN - (8 if UITheme.phone_battle else 0), strip_h - _extra_edge_height()))
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if UITheme.upright:
		# upright: the hand lies whole under the table (the screen has the height), your row goes under it
		holder.custom_minimum_size.y = PHONE_HAND_CARD.y + HAND_REST_Y + UPRIGHT_HAND_FOOT
		holder.size_flags_vertical = Control.SIZE_FILL
	box.add_child(holder)
	# the hand stays risen through a redraw while the pointer is still on it (the old strip is laid out; the new is not yet)
	var keep_peek = hand_peek_on and _pointer_on_hand(hand_holder)
	hand_holder = holder
	# the cards sit on one layer, so the whole hand can glide up as your move comes and down as it passes (astralab)
	var rise = Control.new()
	rise.name = "HandRise"
	rise.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(rise)
	_hand_rise = rise
	var card_size = Vector2(134, 188) if game.phase != "mulligan" else Vector2(166, 233)
	if UITheme.phone_battle:
		card_size = PHONE_HAND_CARD if game.phase != "mulligan" else PHONE_MULLIGAN_CARD   # phones: bigger cards to read and tap
	# astralab: with the pointer on the hand the whole hand rises to show the cards in full (the hovered one also
	# lifts and grows); it sinks back once the pointer leaves
	hand_peek_px = max(0.0, card_size.y - (holder.custom_minimum_size.y - HAND_REST_Y) - HAND_PEEK_GAP)
	if game.phase == "mulligan" or game.phase == "over" or not keep_peek:
		hand_peek_on = false
	var peek_base = Vector2(0, -hand_peek_px if hand_peek_on else 0.0)
	rise.position = peek_base
	var now_shift = hand_turn_offset()
	if game.phase != "mulligan" and now_shift != hand_turn_shift and is_inside_tree() and effects_level() != "off":
		var gt = rise.create_tween()
		Motion.prop(gt, rise, "position", peek_base + Vector2(0, hand_turn_shift - now_shift), peek_base, HAND_TURN_TIME, Motion.HOVER)
	var avail = _table_w()
	var n = hand.size()
	# held cards overlap a little and fan out from the bottom edge (a deeper arc the more cards you hold);
	# the card under the pointer comes to the front, so overlapping hides nothing you need
	var max_step = card_size.x + 22.0 if game.phase == "mulligan" else 116.0   # the opening hand lies side by side
	var step = max_step if n <= 1 else min(max_step, (avail - card_size.x - 20) / float(n - 1))
	var total = card_size.x + step * max(0, n - 1)
	var left = max(0.0, (avail - total) / 2.0)
	var mid = (n - 1) / 2.0
	var edge_marks = game.phase != "mulligan" and n >= 1 and _edgeplay_matters()
	for i in range(n):
		var id = hand[i]
		var mark = "none"
		var info = _with_power_fantasy(_card_info(id), ME)
		if game.phase == "mulligan":
			if mulligan_pick.has(i):
				mark = "committed"
		elif selected_hand == i:
			mark = "selected"
		elif game.can_play(ME, i) or game.needs_replace(ME, i):
			mark = "playable"
		var w = _card_widget(rise, info, mark, card_size, false, _on_hand.bind(i), CardView.details(game, ME, id))
		var offset = i - mid
		# while choosing a mulligan the hand is lifted to the middle of the empty table
		var turn_shift = hand_turn_offset()
		var rest_y = float(CENTRE_Y - card_size.y / 2 - TABLE_H) if game.phase == "mulligan" else HAND_REST_Y + turn_shift
		var t = offset / max(1.0, mid)   # -1 at the left end of the fan, 1 at the right
		# Realmsworn 2.0: astralab holds the hand as a flat, overlapping row (no fan)
		var arc_drop = 0.0
		var arc_turn = 0.0
		w.position = Vector2(left + step * i, rest_y + t * t * arc_drop - (18 if mark == "selected" else 0))
		w.rotation_degrees = t * arc_turn
		w.pivot_offset = Vector2(card_size.x / 2, card_size.y)   # turn about the bottom middle, like a held fan
		w.lift_home = w.position
		w.lift_rot = w.rotation_degrees
		# (a lifted card ends in the same place wherever the hand rests, so it always shows whole)
		w.lift_by = _hand_lift() + turn_shift - hand_peek_px if game.phase != "mulligan" else 16.0
		w.small_lift = game.phase == "mulligan"
		w.gui_input.connect(_on_hand_input.bind(i, w))
		w.mouse_entered.connect(sfx.bind("hover"))
		if game.phase != "mulligan":
			w.mouse_entered.connect(_on_hand_enter)
			w.mouse_exited.connect(_on_hand_leave)
		hand_widgets.append(w)
		if mark == "none" and game.phase != "mulligan":
			w.dim = true
		if game.phase == "mulligan" and mulligan_pick.has(i):
			w.add_child(TableMoments.SwapMark.new())   # a clear mark on each card going back
		if edge_marks and (i == 0 or i == n - 1):
			w.add_child(_edge_mark(card_size, i == 0))   # Edgeplay: these two are the edges of your hand
		if game.phase != "mulligan" and not (UITheme.upright and step >= card_size.x * 0.8):
			# the part above the screen's edge names the card (hidden while it is lifted and shows whole); the
			# upright hand shows whole, so only a crowded one (cards mostly under the next) gets the name ribbons
			var peek = HandPeek.new().setup(info, card_size, step + 4.0 if i < n - 1 else -1.0)
			w.add_child(peek)
	hand_turn_shift = hand_turn_offset()
	if hand_peek_on:
		_peek_ribbons(true)
	if game.phase == "mulligan" and n > 0 and mulligan_shown != battle_serial:
		# astralab's choice cards rise in: 0.34 s each, 28 px up, 0.9 -> 1 with a little overshoot, one after another
		mulligan_shown = battle_serial
		if is_inside_tree() and effects_level() == "full":
			sfx("rise")
			for i in range(hand_widgets.size()):
				var w = hand_widgets[i]
				var home = w.position
				var mt = w.create_tween().set_parallel(true)
				w.modulate.a = 0.0
				w.pivot_offset = w.size / 2.0 if w.size.x > 0 else card_size / 2.0
				Motion.prop(mt, w, "position", home + Vector2(0, 28), home, 0.34, Motion.CHOICE, 0.12 + i * 0.06)
				Motion.prop(mt, w, "scale", Vector2.ONE * 0.9, Vector2.ONE, 0.34, Motion.CHOICE, 0.12 + i * 0.06)
				mt.tween_property(w, "modulate:a", 1.0, 0.22).set_delay(0.12 + i * 0.06)
				mt.chain().tween_callback(func(): if is_instance_valid(w): w.pivot_offset = Vector2(card_size.x / 2, card_size.y))
	if game.phase == "mulligan" and n > 0:
		# PoC layout: a big heading over the opening hand, a SWAP button under each card and who attacks first
		var head = TableMoments.mulligan_heading(mulligan_pick.size())
		var head_h = 80.0 if not UITheme.phone_battle else 62.0
		head.position = Vector2(0, CENTRE_Y - card_size.y / 2 - TABLE_H - head_h - (22 if UITheme.phone_battle else 40))   # clear of a card lifted by the pointer
		head.size = Vector2(avail, head_h)
		holder.add_child(head)
		var card_top = CENTRE_Y - card_size.y / 2 - TABLE_H
		var bh = 36.0 if UITheme.phone_battle else 40.0
		for i in range(n):
			var b = TableMoments.swap_button(mulligan_pick.has(i))
			b.name = "Swap%d" % i
			b.position = Vector2(left + step * i + 6, card_top + card_size.y + 10)
			b.size = Vector2(card_size.x - 12, bh)
			b.pressed.connect(func():
				sfx("click")
				use_hand_card(i))
			holder.add_child(b)
		var first = TableMoments.first_line(game.first_attacker == ME)
		first.position = Vector2(0, card_top + card_size.y + bh + 18)
		first.size = Vector2(avail, 30)
		holder.add_child(first)

# ---------- highlighting ----------
func _unit_name(uid):
	var u = game.find_unit(uid)
	return "" if u == null else game.card(u["card"])["name"]

func _is_target(uid):
	if selected_hand == -1:
		return false
	if _replacing() and replace_for["uid"] == -1:
		return game.replace_options(ME).has(uid)
	if _replacing() and uid == replace_for["uid"]:
		return false
	var data = game.card(game.players[ME]["hand"][selected_hand])
	return game.target_options(ME, data, picked_targets.size()).has(uid) and not picked_targets.has(uid)

func _in_combat(uid):
	for a in game.attacks:
		if a["attacker"] == uid or a["blocker"] == uid:
			return true
	return false

func _unit_markers(u):
	var uid = u["uid"]
	var out = []
	for a in game.attacks:
		if a["attacker"] == uid:
			out.append("ATTACKING" if a["blocker"] == -1 else "ATTACKING (blocked)")
		if a["blocker"] == uid:
			out.append("BLOCKING " + _unit_name(a["attacker"]))
	if attack_group.has(uid):
		out.append("WILL ATTACK")
		if attack_group[uid] != -1:
			out.append("challenges " + _unit_name(attack_group[uid]))
	for key in blocks:
		if blocks[key] == uid:
			out.append("WILL BLOCK " + _unit_name(key))
		if key == uid:
			out.append("blocked by " + _unit_name(blocks[key]))
	if _is_target(uid):
		out.append("(replace this)" if _replacing() and replace_for["uid"] == -1 else "(valid target)")
	if picked_targets.has(uid):
		out.append("TARGET %d" % (picked_targets.find(uid) + 1))
	for other in game.players[1 - u["owner"]]["board"]:
		if game.rival_of(other) == u:
			out.append("RIVAL of " + _unit_name(other["uid"]))
	return out

func _unit_mark(u, side):
	var uid = u["uid"]
	if selected_hand != -1:
		if picked_targets.has(uid):
			return "selected"
		return "target" if _is_target(uid) else "none"
	if selected_unit == uid:
		return "selected"
	var my_turn = game.phase != "mulligan" and game.phase != "over" and game.priority == ME
	if my_turn and _defending() and side == FOE and selected_unit != -1 and _can_assign_block(selected_unit, uid):
		return "target"
	if _in_combat(uid) or attack_group.has(uid) or blocks.values().has(uid):
		return "committed"
	if not my_turn:
		return "none"
	if _defending():
		return "playable" if side == ME and _can_block_any(u) else "none"
	if game.can_attack(ME):
		if side == ME:
			return "playable" if game.can_be_attacker(u) else "none"
		if selected_unit != -1 and _can_challenge(selected_unit, uid):
			return "target"
	return "none"

func _can_assign_block(blocker_uid, attacker_uid):
	var b = game.find_unit(blocker_uid)
	var att = game.find_unit(attacker_uid)
	if b == null or att == null:
		return false
	var open = false
	for a in game.attacks:
		if a["blocker"] == blocker_uid:
			return false
		if a["attacker"] == attacker_uid and not a["was_blocked"]:
			open = true
	return open and game.can_block(b, att)

func _can_block_any(u):
	for a in game.attacks:
		if _can_assign_block(u["uid"], a["attacker"]):
			return true
	return false

func _can_challenge(attacker_uid, enemy_uid):
	return attack_group.has(attacker_uid) and can_pull(attacker_uid, enemy_uid)

# Whether your unit could pull enemy_uid into blocking (it has Challenger or the enemy is Vulnerable, the enemy is
# not Titanic and no other attacker of yours has already picked it). The unit need not be in the attack yet.
func can_pull(attacker_uid, enemy_uid):
	var a = game.find_unit(attacker_uid)
	var d = game.find_unit(enemy_uid)
	if a == null or d == null or a["owner"] != ME or d["owner"] != FOE or not game.can_be_pulled(d):
		return false
	for key in attack_group:
		if key != attacker_uid and attack_group[key] == enemy_uid:
			return false
	return game.has_kw(a, "challenger") or game.has_kw(d, "vulnerable")

# The enemies your unit could pull into blocking right now.
func challenge_targets(attacker_uid):
	var out = []
	for d in game.players[FOE]["board"]:
		if can_pull(attacker_uid, d["uid"]):
			out.append(d["uid"])
	return out

const CHALLENGE_HINT = "Pick who it challenges: tap a glowing enemy (or drag your attacker onto it). Tap your attacker again to take it out."

# After your unit joins the attack: a unit that can pull an enemy in stays picked, so the next tap on an enemy
# (or the targeting arrow) chooses who it challenges.
func _offer_challenge(uid):
	if attack_group.has(uid) and attack_group[uid] == -1 and not challenge_targets(uid).is_empty():
		selected_unit = uid
		message = CHALLENGE_HINT
	else:
		selected_unit = -1

# ---------- drag to play and the targeting arrow (aim_layer.gd) ----------
func _on_hand_input(event, i, w):
	if aim == null or watching or game == null or game.phase == "mulligan" or game.priority != ME or _my_choice():
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			aim.press(i, w, event.global_position)
		elif aim.dragging:
			w.accept_event()   # a drop is not also a click
			var act = aim.release(event.global_position)
			if not act.is_empty() and act.has("target") and game.target_specs(game.card(game.players[ME]["hand"][i])).size() > 1:
				# a card with more picks: the drop makes the first one, the rest are clicked
				selected_hand = i
				selected_unit = -1
				picked_targets = []
				_pick_target(act["target"])
			elif not act.is_empty():
				_do(act)
		else:
			aim.pressing = false
	elif event is InputEventMouseMotion and aim.pressing:
		aim.motion(event.global_position)

# What a dragged hand card does: {} when it can't be played now.
func drag_plan(i):
	if game == null or i >= game.players[ME]["hand"].size() or not game.can_play(ME, i):
		return {}
	var data = game.card(game.players[ME]["hand"][i])
	if game.needs_target(data):
		var options = game.target_options(ME, data)
		return {"targeted": true, "valid": func(uid): return options.has(uid)}
	return {"targeted": false, "valid": func(_uid): return false}

func hand_top():
	return hand_holder.get_global_rect().position.y + 10 if is_instance_valid(hand_holder) else 600.0

func drop_zone():
	var row = board_rows[ME]
	if is_instance_valid(row) and is_instance_valid(row.get_parent()):
		return row.get_parent().get_global_rect()
	return Rect2()

# What a hand card would do if played now (on target uid, or -1 for none): CombatPreview.predict_play, cached
# per card and target until the battle changes. Drawn by aim_layer.gd while you aim or drag the card.
var _play_preview_key = ""
var _play_preview = {}
var _play_preview_game = null
func play_preview(index, target = -1):
	if game == null or watching or index < 0:
		return {}
	var key = "%d:%d:%d:%s" % [game.history.size(), index, target, str(picked_targets)]
	if key != _play_preview_key or not is_same(_play_preview_game, game):
		_play_preview_key = key
		_play_preview_game = game
		var act = {"type": "play", "player": ME, "index": index}
		if target != -1:
			act["target"] = target
		_play_preview = {}
		var picks = game.target_specs(game.card(game.players[ME]["hand"][index])).size() if index < game.players[ME]["hand"].size() else 0
		if picks > 1:
			# a multi-target card shows its outcome once the last pick is aimed at
			var all = (picked_targets if index == selected_hand else []) + [target]
			if target != -1 and all.size() == picks:
				act["target"] = all[0]
				act["targets"] = all
				_play_preview = CombatPreview.predict_play(game, ME, act)
		else:
			_play_preview = CombatPreview.predict_play(game, ME, act)
	return _play_preview

# Where the targeting arrow starts and which targets it snaps to: {} for no arrow.
func aim_source():
	if game == null or watching or game.priority != ME or game.phase == "over":
		return {}
	if selected_hand != -1 and selected_hand < hand_widgets.size():
		return {"from": hand_widgets[selected_hand], "valid": _is_target}
	if selected_unit == -1 or not unit_widgets.has(selected_unit):
		return {}
	var valid = Callable()
	if _defending():
		valid = func(uid): return _can_assign_block(selected_unit, uid)
	elif game.can_attack(ME) and attack_group.has(selected_unit):
		valid = func(uid): return _can_challenge(selected_unit, uid)
	else:
		return {}
	for u in game.players[FOE]["board"]:
		if valid.call(u["uid"]):
			return {"from": unit_widgets[selected_unit], "valid": valid}
	return {}

# ---------- input ----------
func _on_inspect(text):
	inspect_text = text
	if is_instance_valid(inspect_label):
		inspect_label.text = text

func _on_hand(i):
	if hand_tap_shows_card():
		open_hand_card(i)
		return
	use_hand_card(i)

# With the touch layout a tap on a card in your hand opens it in the full card view, with PLAY when you can play it
# (Thomas, 0.40 phone playtest; Settings > Controls "Tapping a card in your hand"). Dragging a card onto the table
# still plays it at once; the opening hand and a card already picked for targets keep their taps.
func hand_tap_shows_card() -> bool:
	if not UITheme.touch or game == null or watching or game.phase in ["mulligan", "over"] or selected_hand != -1:
		return false
	return str(SettingsModel.value(profile.get("settings", {}), "hand_tap")) == "details"

# Opens hand card i in the full card view. Returns the view (null when it can't open).
func open_hand_card(i) -> Variant:
	if game == null or i < 0 or i >= game.players[ME]["hand"].size():
		return null
	var info = hand_widgets[i].info if i < hand_widgets.size() and is_instance_valid(hand_widgets[i]) else _with_power_fantasy(_card_info(game.players[ME]["hand"][i]), ME)
	return open_card_zoom(info, hand_action(i))

# The full card view's button for hand card i: PLAY when it can be played now (or replace a unit on a full board).
func hand_action(i) -> Dictionary:
	if game == null or watching or game.priority != ME or _my_choice() or game.phase in ["mulligan", "over"]:
		return {}
	if not (game.can_play(ME, i) or game.needs_replace(ME, i)):
		return {}
	var id = game.players[ME]["hand"][i]
	var serial = battle_serial
	return {"text": "PLAY", "call": func():
		# the hand may have changed while the view was open (it can't during your own move, but be safe)
		if game != null and serial == battle_serial and i < game.players[ME]["hand"].size() and game.players[ME]["hand"][i] == id:
			use_hand_card(i)}

func use_hand_card(i):
	message = ""
	if game.phase == "mulligan":
		if mulligan_pick.has(i):
			mulligan_pick.erase(i)
		else:
			mulligan_pick.append(i)
	elif selected_hand == i:
		selected_hand = -1
		picked_targets = []
	elif game.can_play(ME, i):
		replace_for = {}
		if game.needs_target(game.card(game.players[ME]["hand"][i])):
			selected_hand = i
			selected_unit = -1
			picked_targets = []
		else:
			_do({"type": "play", "player": ME, "index": i})
			return
	elif game.needs_replace(ME, i):
		# A full board: pick one of your own units or landmarks to obliterate for the new card.
		selected_hand = i
		selected_unit = -1
		replace_for = {"hand": i, "uid": -1}
		message = "Your board is full: choose an ally or landmark to replace."
	else:
		selected_hand = -1
		message = game.why_not_playable(ME, i)
	_refresh()

func _on_unit(uid, side):
	if game.phase == "over" or game.phase == "mulligan" or game.priority != ME:
		return
	message = ""
	if selected_hand != -1:
		_pick_target(uid)
		return
	if _defending():
		_click_blocking(uid, side)
	elif game.can_attack(ME):
		_click_attacking(uid, side)
	_refresh()

func _on_landmark(uid):
	if game.phase == "over" or game.priority != ME or selected_hand == -1:
		return
	message = ""
	_pick_target(uid)

func _replacing():
	return selected_hand != -1 and replace_for.get("hand", -2) == selected_hand

func _pick_target(uid):
	if _replacing() and replace_for["uid"] == -1:
		if not game.replace_options(ME).has(uid):
			message = "Choose one of your own units or landmarks to replace."
		elif game.needs_target(game.card(game.players[ME]["hand"][selected_hand])):
			replace_for["uid"] = uid
			message = "Now choose a target."
		else:
			_do({"type": "play", "player": ME, "index": selected_hand, "replace": uid})
			return
		_refresh()
	elif _is_target(uid):
		var picks = game.target_specs(game.card(game.players[ME]["hand"][selected_hand])).size()
		var act = {"type": "play", "player": ME, "index": selected_hand, "target": uid}
		if _replacing():
			act["replace"] = replace_for["uid"]
		if picks <= 1:
			_do(act)
			return
		picked_targets.append(uid)
		if picked_targets.size() >= picks:
			var all = picked_targets.duplicate()
			act["target"] = all[0]
			act["targets"] = all
			_do(act)
		else:
			_refresh()
	else:
		message = "That is not a valid target."
		_refresh()

func _click_blocking(uid, side):
	if side == ME:
		# Clicking an assigned blocker again removes its block.
		for key in blocks.keys():
			if blocks[key] == uid:
				blocks.erase(key)
				selected_unit = -1
				return
		if _can_block_any(game.find_unit(uid)):
			selected_unit = uid
		else:
			selected_unit = -1
			message = "That unit can't block any of these attackers."
	elif selected_unit != -1:
		if _can_assign_block(selected_unit, uid):
			blocks[uid] = selected_unit
			selected_unit = -1
		else:
			message = "That unit can't block this attacker."

# Your unit: the first tap sends it into the attack (and a Challenger stays picked so the next tap on an enemy
# challenges it); tapping an attacker that is not picked picks it again to change its challenge, tapping the picked
# one takes it out of the attack. An enemy: challenged by the picked attacker; tapping its challenged enemy again
# lets that enemy go.
func _click_attacking(uid, side):
	if side == ME:
		if attack_group.has(uid):
			if selected_unit != uid and not challenge_targets(uid).is_empty():
				selected_unit = uid
				message = CHALLENGE_HINT
			else:
				attack_group.erase(uid)
				selected_unit = -1
		elif game.can_be_attacker(game.find_unit(uid)):
			attack_group[uid] = -1
			selected_unit = uid
			if not challenge_targets(uid).is_empty():
				message = CHALLENGE_HINT
	elif selected_unit != -1:
		if attack_group.get(selected_unit, -1) == uid:
			attack_group[selected_unit] = -1
			message = "%s no longer challenges %s." % [_unit_name(selected_unit), _unit_name(uid)]
		elif _can_challenge(selected_unit, uid):
			attack_group[selected_unit] = uid
			message = "%s challenges %s." % [_unit_name(selected_unit), _unit_name(uid)]
			selected_unit = -1
		else:
			message = "Only a Challenger can pull that enemy into blocking."

func _on_confirm_mulligan():
	# the swapped cards fly back into the deck as the new ones come in (flow_fx.gd)
	_mulligan_out = []
	var hand = game.players[ME]["hand"]
	for i in mulligan_pick:
		if i < hand_widgets.size() and i < hand.size() and is_instance_valid(hand_widgets[i]):
			_mulligan_out.append({"card": hand[i], "rect": hand_widgets[i].get_global_rect()})
	_do({"type": "mulligan", "player": ME, "indices": mulligan_pick})

func _on_confirm_blocks():
	_do({"type": "block", "player": ME, "blocks": blocks})

func _on_pass():
	_do({"type": "pass", "player": ME})

func _on_select_all():
	for u in game.players[ME]["board"]:
		if game.can_be_attacker(u) and not attack_group.has(u["uid"]):
			attack_group[u["uid"]] = -1
	message = ""
	_refresh()

func _on_clear():
	selected_hand = -1
	picked_targets = []
	selected_unit = -1
	attack_group = {}
	blocks = {}
	message = ""
	_refresh()

func _on_attack():
	var list = []
	for uid in attack_group:
		list.append({"attacker": uid, "challenge": attack_group[uid]})
	_do({"type": "attack", "player": ME, "attackers": list})

# Dev tool hook for tools/anim_frames.gd: the moves that the "fx_combat" scenario animates, one per call.
func fx_demo_step(n):
	var pace = playback_speed()
	profile["settings"]["enemy_pace"] = "instant"
	match n:
		30:   # the boss crosses into its second phase (boss_phase scenarios, tools/anim_frames.gd boss/boss_late)
			game.players[FOE]["nexus"] = game.players[FOE]["max_nexus"] / 2 + 1
			game.damage_nexus(FOE, 2)
			game._resolve_events()
			_refresh()
		1:
			_do({"type": "pass", "player": ME})
		2:
			game.players[ME]["hand"] = ["base:spark"]
			game.players[ME]["mana"] = 10
			game.priority = ME
			var foe = game.players[FOE]["board"]
			_do({"type": "play", "player": ME, "index": 0, "target": foe[-1]["uid"] if not foe.is_empty() else -1})
		3:
			game.players[ME]["hand"] = ["base:moth"]
			game.players[ME]["mana"] = 10
			game.priority = ME
			_do({"type": "play", "player": ME, "index": 0})
		4, 5:
			# "fx_level_up": Corvin's path finishes on its own (4: flip); Kael's two paths ask for a choice (5)
			if n == 4:
				game.players[ME]["counters"]["enemies_died"] = 4
			else:
				for u in game.players[ME]["board"]:
					if u["card"] == "base:kael":
						u["kills"] = 2
			game.players[ME]["hand"] = ["base:moth"]
			game.players[ME]["mana"] = 10
			game.priority = ME
			_do({"type": "play", "player": ME, "index": 0})
		6:
			_do({"type": "choose", "player": ME, "index": 1})
		7, 8, 9:
			# "fx_juice": a buff, a keyword and Frostbite, each flying from its card to its target
			var mine = game.players[ME]["board"]
			var foe = game.players[FOE]["board"]
			var plays = {7: ["base:tempering_call", mine[0]["uid"] if not mine.is_empty() else -1],
				8: ["base:ward", mine[1]["uid"] if mine.size() > 1 else -1], 9: ["base:chill", foe[-1]["uid"] if not foe.is_empty() else -1]}
			game.players[ME]["hand"] = [plays[n][0]]
			game.players[ME]["mana"] = 10
			game.priority = ME
			_do({"type": "play", "player": ME, "index": 0, "target": plays[n][1]})
		10:
			# everyone attacks; both blockers fall and the last blow ends the battle
			var mine = game.players[ME]["board"]
			var foe = game.players[FOE]["board"]
			game.priority = ME
			game.attacking_player = -1
			game.players[ME]["attack_token"] = true
			var atk = []
			for u in mine:
				atk.append({"attacker": u["uid"]})
			game.apply({"type": "attack", "player": ME, "attackers": atk})
			var blk = {}
			for i in range(min(foe.size(), mine.size() - 1)):
				blk[mine[i]["uid"]] = foe[i]["uid"]
			game.apply({"type": "block", "player": FOE, "blocks": blk})
			_refresh()
		11:
			_do({"type": "pass", "player": ME})
		12, 14:
			# "fx_juice" + volley: a Volley spell (12; the blades fly once both sides pass, 13), then a spell that
			# burns every enemy (14: a bolt to each)
			game.players[ME]["hand"] = ["base:storm_of_edges" if n == 12 else "base:static_burst"]
			game.players[ME]["mana"] = 10
			game.priority = ME
			game.players[FOE]["nexus"] = 20
			if not fx_before.is_empty():
				fx_before["nexus"][FOE] = 20   # the demo's Nexus top-up is not damage or healing
			game.round_num = max(1, game.round_num)   # a Volley before round 1 makes no attack
			_do({"type": "play", "player": ME, "index": 0})
			if not game.stack.is_empty() and game.priority == FOE:
				_do({"type": "pass", "player": FOE})
		15, 16, 17, 27:
			# "fx_juice" + effects: one of your units recalls an enemy (15), burns three cards off the enemy deck and
			# makes the enemy discard (16), then seizes an enemy and inverts another (17) (dev demo: runs the effects);
			# "fx_juice" + ability: a unit's ability hits the enemy Nexus and an enemy unit (27)
			var mine = game.players[ME]["board"]
			var foe = game.players[FOE]["board"]
			if mine.is_empty() or foe.is_empty():
				return
			var lists = {15: [{"op": "recall", "target": "chosen"}],
				16: [{"op": "mill", "amount": 3, "side": "enemy"}, {"op": "discard", "amount": 1, "side": "enemy"}],
				17: [{"op": "steal_unit", "target": "chosen"}, {"op": "swap_stats", "target": "all_enemies"}],
				27: [{"op": "damage", "amount": 3, "target": "enemy_nexus"}, {"op": "damage", "amount": 1, "target": "chosen"}]}
			load("res://src/engine/effects.gd").run_list(game, lists[n], {"player": ME, "source": mine[0]["uid"], "target": foe[0]["uid"]}, 1)
			game._resolve_events()
			_refresh()
		28, 29:
			# "fx_juice" + keywords: you play a unit whose When summoned steals a card (28: its keywords flare as it
			# lands, the steal flares on it, the card flies over), then one that deals damage (29)
			game.players[FOE]["hand"] = ["base:troll", "base:spark"] + game.players[FOE]["hand"].slice(0, 2)
			game.players[ME]["hand"] = ["base:wavebreaker_corsair" if n == 28 else "base:cinder_ram"]
			game.players[ME]["mana"] = 10
			game.priority = ME
			var foe = game.players[FOE]["board"]
			_do({"type": "play", "player": ME, "index": 0, "target": foe[0]["uid"] if not foe.is_empty() else -1})
		30:
			# "fx_juice" + keywords: a keyword gained, a keyword taken away, three keywords' own abilities going off
			# and the enemy's hand taxed (dev demo: runs the effects and reports the keyword pops directly)
			var mine = game.players[ME]["board"]
			var foe = game.players[FOE]["board"]
			if mine.size() < 2 or foe.is_empty():
				return
			var Fx = load("res://src/engine/effects.gd")
			foe[0]["keywords"] = foe[0].get("keywords", []) + ["vulnerable"]
			fx_before = BattleFx.snapshot(game)
			Fx.run_list(game, [{"op": "grant_keyword", "keyword": "elusive", "target": "chosen"}], {"player": ME, "source": mine[0]["uid"], "target": mine[1]["uid"]}, 1)
			Fx.run_list(game, [{"op": "remove_keyword", "keyword": "vulnerable", "target": "chosen"}], {"player": ME, "source": mine[0]["uid"], "target": foe[0]["uid"]}, 1)
			Fx.run_list(game, [{"op": "tax", "cards": "hand", "amount": 1}], {"player": ME, "source": mine[0]["uid"]}, 1)
			var kws = ["bloom", "thorns", "grudge"]
			for i in range(min(3, mine.size())):
				game.fx.append({"t": "keyword", "uid": mine[i]["uid"], "kw": kws[i]})
			game._resolve_events()
			_refresh()
		31, 32:
			# "fx_juice" + buffs (buff_fx.gd): your first unit buffs every ally and each one lights up in turn (31),
			# then an Everywhere buff reaches your hand and two cards are shuffled into your deck (32)
			var mine = game.players[ME]["board"]
			if mine.is_empty():
				return
			var Fx = load("res://src/engine/effects.gd")
			fx_before = BattleFx.snapshot(game)
			# the buffs come from a regional card, so their plates wear its region (Juice.stat_burst)
			var from = ""
			for id in db.cards:
				if str(db.cards[id].get("region", "")) == ("Starweald" if n == 31 else "Crimson Reach") and str(db.cards[id].get("type", "")) == "spell":
					from = id
					break
			if n == 31:
				Fx.run_list(game, [{"op": "buff", "target": "all_allies", "power": 1, "health": 1}], {"player": ME, "source": -1, "event_card": from}, 1)
			else:
				Fx.run_list(game, [{"op": "buff", "target": "all_allies", "power": 1, "health": 0, "everywhere": true},
					{"op": "shuffle_into_deck", "card": "base:spark", "count": 2}], {"player": ME, "source": -1, "event_card": from}, 1)
			game._resolve_events()
			_refresh()
		13:
			if game.phase == "block" and game.priority == FOE:
				game.apply({"type": "block", "player": FOE, "blocks": {}})
			_do({"type": "pass", "player": ME})
		18:
			# the enemy plays a unit: it is shown big in the middle, then lands (Realmsworn 2.0 reveal)
			game.players[FOE]["hand"] = ["base:troll"]
			game.players[FOE]["mana"] = 10
			game.priority = FOE
			game.apply({"type": "play", "player": FOE, "index": 0})
			_refresh()
		20, 21, 22, 23:
			# card weight: a 1-mana, a 5-mana and a 9-mana unit, then the enemy's 8-mana unit (card_weight.gd)
			var ids = {20: "base:wisp", 21: "base:gorebull", 22: "base:barrowback_titan", 23: "base:frost_colossus"}
			var p = FOE if n == 23 else ME
			game.players[p]["hand"] = [ids[n]]
			game.players[p]["mana"] = 10
			game.priority = p
			if p == ME:
				_do({"type": "play", "player": ME, "index": 0})
			else:
				game.apply({"type": "play", "player": FOE, "index": 0})
				_refresh()
		26:
			# heavy deaths: every unit on the table is killed; the dear ones shudder, slump and crash (card_weight.gd)
			var mine = game.players[ME]["board"]
			if mine.is_empty():
				return
			load("res://src/engine/effects.gd").run_list(game, [{"op": "kill", "target": "all_units"}], {"player": ME, "source": mine[0]["uid"]}, 1)
			game._resolve_events()
			_refresh()
		25:
			# taking the first offered reward (reward_feel.gd take_away/fly_home)
			adventure_ui._on_reward(0)
		24:
			# drawing a champion: the deck gives as the card leaves, a gold flare as it lands in the hand
			game.players[ME]["deck"].push_front("base:kael")
			game.draw_card(ME)
			game._resolve_events()
			_refresh()
		40, 41, 42, 43, 44, 45, 46, 47, 48:
			# the animation audit's moments (flow_fx.gd): 40 a landmark lands and ticks, 41 its countdown runs out,
			# 42 equipment snaps onto your unit, 43 a Forge blow, 44 a transform, 45 the enemy draws two, 46 a new
			# round (the attack token crosses the table, a new gem), 47 cards burned off the enemy deck and your
			# discards, 48 your Nexus mends
			var mine = game.players[ME]["board"]
			var Fx = load("res://src/engine/effects.gd")
			fx_before = BattleFx.snapshot(game)
			match n:
				40:
					var l = game.place_landmark(ME, "base:war_drum")
					if l != null:
						l["countdown"] = 3
						_refresh()
						fx_before = BattleFx.snapshot(game)
						game.advance_countdown(l, 1)
				41:
					for l in game.players[ME]["landmarks"]:
						game.advance_countdown(l, max(1, int(l["countdown"])))
						break
				42:
					if not mine.is_empty():
						game.equip(mine[0], "base:fang")
				43:
					if not mine.is_empty():
						Fx.run_list(game, [{"op": "forge", "target": "chosen", "amount": 2}], {"player": ME, "source": mine[0]["uid"], "target": mine[0]["uid"]}, 1)
				44:
					if mine.size() > 1:
						Fx.run_list(game, [{"op": "transform", "target": "chosen", "card": "base:troll"}], {"player": ME, "source": mine[0]["uid"], "target": mine[1]["uid"]}, 1)
				45:
					game.draw_card(FOE)
					game.draw_card(FOE)
				46:
					game.round_num += 1
					var had = game.players[ME]["attack_token"]
					game.players[ME]["attack_token"] = not had
					game.players[FOE]["attack_token"] = had
					game.players[ME]["gems"] = min(10, game.players[ME]["gems"] + 1)
					game.players[ME]["mana"] = game.players[ME]["gems"]
				47:
					Fx.run_list(game, [{"op": "mill", "amount": 2, "side": "enemy"}, {"op": "discard", "amount": 2}], {"player": ME, "source": mine[0]["uid"] if not mine.is_empty() else -1}, 1)
				48:
					game.players[ME]["nexus"] = max(1, game.players[ME]["nexus"] - 8)
					_refresh()
					fx_before = BattleFx.snapshot(game)
					game.heal_nexus(ME, 6)
			game._resolve_events()
			_refresh()
		49:
			# the opening hand: swap two cards, they fly back into the deck and two new ones come in
			game.phase = "mulligan"
			for p in range(2):
				game.players[p]["mulligan_done"] = false
			while game.players[ME]["hand"].size() < 4:
				game.players[ME]["hand"].append("base:spark")
			_refresh()
			fx_before = BattleFx.snapshot(game)
			mulligan_pick = [0, 2]
			if is_inside_tree():
				# let the opening hand lay itself out first, so the swapped cards leave from where they are shown
				await get_tree().process_frame
				await get_tree().process_frame
			_on_confirm_mulligan()
		19:
			# "fx_combat" with a huge first attacker: its blocker is overkilled and thrown off the table
			var att = game.players[ME]["board"][0]
			att["power"] += 8
			_do({"type": "pass", "player": ME})
	profile["settings"]["enemy_pace"] = pace

# Dev tool hook for tools/screenshot.gd: puts the UI into a named state.
func _guided_codex_shot(scenario):
	saves.delete_run(PROFILE)
	match scenario:
		"guided_offer":
			profile.erase("tutorials")
			profile.erase("tutorial_prompted")
			profile["adventures"]["started"] = 0
			show_menu()
		"guided_map", "guided_battle", "guided_reward":
			start_guided_tutorial()
			if scenario != "guided_map":
				run.enter("g1")
				show_run()
				game.apply({"type": "mulligan", "player": 0, "indices": []})
				_refresh()
			if scenario == "guided_reward":
				run.state["combat"] = {"seed": 1, "history": []}
				run.finish_combat(0, run.state["nexus"])
				show_run()
		"codex", "codex_boss", "codex_keyword", "codex_beyond", "codex_region":
			menus.show_codex()
			var cs = menus.codex_screen
			match scenario:
				"codex":
					cs.open("cards", "base:kael")
				"codex_region":   # a region's page: its painted crest (src/ui/region_icon.gd)
					cs.set_kind("regions")
					cs.open("regions", "The Gaslit Veil")
				"codex_boss":
					cs.set_kind("bosses")
					cs.open("bosses", "base:adv_ashen_road/f1")
				"codex_keyword":
					cs.set_kind("keywords")
					cs.open("keywords", "challenger")
				"codex_beyond":
					cs.toggle("sets", "beyond")

func screenshot_setup(scenario):
	if scenario.begins_with("settings_"):   # settings_display, settings_accessibility, ...: one Settings tab
		menus.show_settings()
		menus.settings_screen.set_tab(scenario.trim_prefix("settings_"))
		return
	if scenario.begins_with("guided_") or scenario.begins_with("codex"):   # guided adventure and Codex shots
		_guided_codex_shot(scenario)
		return
	if scenario == "win_marks" or scenario == "win_marks_picker":   # win marks: seals on portraits and adventure tiles
		saves.delete_run(PROFILE)
		for w in [["base:champ_veyra", "base:adv_ashen_road", 2], ["base:champ_veyra", "base:adv_frostmere", 0], ["base:champ_veyra", "base:adv_nightmare_hollowfen", 0],
				["base:champ_orla", "base:adv_crown_of_ash", 3], ["base:champ_kael", "base:adv_ashen_road", 0],
				["beyond:champ_abaket", "base:adv_crown_of_ash", 1], ["beyond:champ_ada", "base:adv_nightmare_gauntlet", 0], ["expansion1:champ_agathe", "base:adv_frostmere", 4]]:
			if db.champions.has(w[0]):
				progression.apply_run({"status": "won", "adventure": w[1], "champion_id": w[0], "xp": 0, "stats": {}, "prestige": w[2]})
		menus.show_champion_first()
		if scenario == "win_marks":
			menus.setup.set_tab("champion")
		else:
			menus.setup.open_champion("base:champ_veyra")
			menus.setup.open_picker()
			menus.setup.picker.jump("adventures")
		return
	if scenario == "boss_lines" or scenario == "speech_bubbles":   # bosses (and with speech_bubbles your champion) talk
		saves.delete_run(PROFILE)
		start_adventure("base:adv_ashen_road", "base:starter_veyra", 5)
		var nodes = run.adventure()["nodes"]
		for n in nodes:
			if n["type"] == "boss":
				for m in nodes:
					if (m.get("next", []) as Array).has(n["id"]):
						run.state["position"] = m["id"]
						run.state["status"] = "map"
						run.enter(n["id"])
						start_run_battle()
						if intro_node != null and is_instance_valid(intro_node):   # (the shot skips the VS intro)
							intro_node.queue_free()
							intro_node = null
						for p in [ME, FOE]:
							if game.phase == "mulligan":
								game.apply({"type": "mulligan", "player": p, "indices": []})
						_refresh()
						if scenario == "speech_bubbles":   # as if Veyra had just been played
							game.fx.append({"t": "play", "p": ME, "card": str(db.champions["base:champ_veyra"]["card"]), "type": "unit"})
							_refresh()
						return
		return
	if scenario == "trial_map" or scenario == "trial_preview":   # battle trials: the map badge and the stop preview
		for s in range(300, 380):
			saves.delete_run(PROFILE)
			start_adventure("base:adv_ashen_road", "base:starter_veyra", s)
			run.enter("boon0")
			run.choose_reward(0)
			for o in run.available_nodes():
				if run.trial_for(run.node(o)) != "":
					show_run()
					if scenario == "trial_preview":
						adventure_ui.open_stop_preview(o)
					return
		return
	match scenario:
		"tournament_setup", "tournament_bracket", "tournament_rr", "sandbox_setup":
			if scenario == "sandbox_setup":
				show_sandbox()
				sandbox_ui.set_first("random")
				sandbox_ui.set_unshuffled(true)
				sandbox_ui.show()
				return
			var tt = menus.tournament()
			tt.t = null
			menus.battles_tab = "tournament"
			if scenario != "tournament_setup":
				tt.format = "bracket" if scenario == "tournament_bracket" else "round_robin"
				tt.size = 8 if scenario == "tournament_bracket" else 6
				tt.games = 2
				tt.yours = "base:starter_brisa" if scenario == "tournament_bracket" else ""
				tt.seed_value = 12
				tt.t = tt.Tournament.new(db)
				tt.t.start(tt.format, tt.entrants(), {"seed": 12, "games": 2, "best_of": 1})
				tt.t.run_bots()
				if scenario == "tournament_bracket":
					# you win your first match, so the picture shows a bracket in progress
					var i = tt.t.next_match()
					var m = tt.t.state["matches"][i]
					tt.t.record_game(i, m["a"] if tt.t.state["entrants"][m["a"]]["you"] else m["b"])
					tt.t.run_bots()
			menus.show_battles()
		"fx_combat":
			start_game("base:enc_hours", 21)
			_on_confirm_mulligan()
			for p in range(2):
				game.players[p]["board"] = []
				game.players[p]["hand"] = game.players[p]["hand"].slice(0, 4)
			var mine = []
			for id in ["base:brute", "base:duelist", "base:ranger"]:
				mine.append(game.summon(ME, id)["uid"])
			var theirs = []
			for id in ["base:recruit", "base:troll"]:
				theirs.append(game.summon(FOE, id)["uid"])
			game.events.clear()
			game.phase = "main"
			game.priority = ME
			game.attacking_player = -1
			game.players[ME]["attack_token"] = true
			game.apply({"type": "attack", "player": ME, "attackers": [{"attacker": mine[0]}, {"attacker": mine[1]}, {"attacker": mine[2]}]})
			game.apply({"type": "block", "player": FOE, "blocks": {mine[0]: theirs[0], mine[1]: theirs[1]}})
			_refresh()
		"fx_juice":
			# the bigger moments (battle_juice.gd): your Nexus is low (red heartbeat), the enemy's nearly gone
			start_game("base:enc_hours", 21)
			_on_confirm_mulligan()
			for p in range(2):
				game.players[p]["board"] = []
				game.players[p]["hand"] = game.players[p]["hand"].slice(0, 4)
			for id in ["base:brute", "base:duelist", "base:ranger"]:
				game.summon(ME, id)
			for id in ["base:recruit", "base:recruit"]:
				game.summon(FOE, id)
			game.players[ME]["nexus"] = 4
			game.players[FOE]["nexus"] = 5
			game.events.clear()
			game.phase = "main"
			game.priority = ME
			_refresh()
		"fx_level_up", "level_paths":
			# Branching level-ups: Corvin and Kael on the board (fx_demo_step 4-6 level them up)
			start_game("base:enc_hours", 21)
			_on_confirm_mulligan()
			for p in range(2):
				game.players[p]["board"] = []
				game.players[p]["hand"] = game.players[p]["hand"].slice(0, 3)
			for id in ["base:corvin", "base:kael", "base:brute"]:
				game.summon(ME, id)
			for id in ["base:recruit", "base:troll"]:
				game.summon(FOE, id)
			game.events.clear()
			game.phase = "main"
			game.priority = ME
			if scenario == "level_paths":
				# the path choice panel, for a screenshot
				game.players[ME]["board"][1]["kills"] = 2
				game._settle()
			_refresh()
		"combat":
			start_game("base:enc_hours", 21)
			_on_confirm_mulligan()
		"stack":
			# spells waiting on the stack: the enemy's bolt at one of your units, your answer on top of it
			start_game("base:enc_hours", 21)
			_on_confirm_mulligan()
			profile["settings"]["enemy_pace"] = "instant"
			var mine = game.summon(ME, "base:recruit")
			var theirs = game.summon(FOE, "base:recruit")
			game.events.clear()
			game.stack.append({"player": FOE, "card": "base:bolt", "target": mine["uid"], "targets": [mine["uid"]]})
			game.stack.append({"player": ME, "card": "base:spark", "target": theirs["uid"], "targets": [theirs["uid"]]})
			game.priority = FOE
			ai_enabled = false
			_refresh()
		"respond":
			# the answer window: the enemy's bolt waits on the stack and you hold a spell that can answer it
			profile["settings"]["enemy_pace"] = "instant"
			start_game("base:enc_hours", 21)
			_on_confirm_mulligan()
			game.phase = "main"
			var mine = game.summon(ME, "base:recruit")
			game.summon(FOE, "base:recruit")
			game.events.clear()
			game.players[ME]["hand"].append("base:spark")
			game.players[ME]["mana"] = 5
			game.stack.append({"player": FOE, "card": "base:bolt", "target": mine["uid"], "targets": [mine["uid"]]})
			game.priority = ME
			ai_enabled = false
			_refresh()
		"respond_attack":
			# the answer window when the enemy attacks: block, or answer with a spell first
			profile["settings"]["enemy_pace"] = "instant"
			start_game("base:enc_hours", 21)
			_on_confirm_mulligan()
			game.phase = "main"
			game.summon(ME, "base:recruit")
			var att = game.summon(FOE, "base:recruit")
			var att2 = game.summon(FOE, "base:recruit")
			game.events.clear()
			game.players[ME]["hand"].append("base:spark")
			game.players[ME]["mana"] = 5
			game.attacks = [{"attacker": att["uid"], "blocker": -1, "was_blocked": false}, {"attacker": att2["uid"], "blocker": -1, "was_blocked": false}]
			game.attacking_player = FOE
			game.phase = "block"
			game.priority = ME
			ai_enabled = false
			_refresh()
		"deck_view", "deck_view_discard", "deck_view_enemy":
			# the deck and discard panel on one of its tabs, with a few cards in both discard piles
			profile["settings"]["enemy_pace"] = "instant"
			start_game("base:enc_hours", 21)
			_on_confirm_mulligan()
			for pair in [[ME, "base:spark", "cast"], [ME, "base:bolt", "cast"], [ME, "base:recruit", "discard"], [FOE, "base:bolt", "cast"], [FOE, "base:spark", "mill"]]:
				game.to_grave(pair[0], pair[1], pair[2])
			game.players[ME]["dead"].append("base:recruit")
			game.players[FOE]["dead"].append("base:recruit")
			toggle_deck_view({"deck_view": "draw", "deck_view_discard": "discard", "deck_view_enemy": "enemy"}[scenario])
		"battle_menu":
			start_game("base:enc_hours", 21)
			_on_confirm_mulligan()
			toggle_battle_menu()
		"mulligan":
			start_game("base:enc_hours", 21)
		"map_progress":   # a few stops in: the road walked so far is gold
			saves.delete_run(PROFILE)
			start_adventure("base:adv_ashen_road", "base:starter_veyra", 42)
			for stop in ["boon0", "a1", "ally0"]:
				run.enter(stop)
				if run.state["status"] == "combat":
					run.finish_combat(0, 15)
				var guard = 0
				while run.state["status"] == "reward" and guard < 6:
					run.choose_reward(0)
					guard += 1
			run.state["status"] = "map"
			show_run()
		"map_up":   # the map running from the bottom to the top
			adventure_ui.map_direction = "up"
			screenshot_setup("map")
		"map_popup":
			# PoC's flow: a non-battle stop's small TRAVEL card over the map
			screenshot_setup("map")
			var first = run.available_nodes()
			if not first.is_empty() and is_inside_tree():
				get_tree().create_timer(0.3).timeout.connect(adventure_ui.open_stop_popup.bind(first[0]))
		"map_preview", "map_drawer":
			# the map with a battle's preview open, or with the run panel's drawer open
			screenshot_setup("map")
			if scenario == "map_preview":
				var battles = run.adventure()["nodes"].filter(func(n): return n["type"] in ["encounter", "elite", "boss"] and not run.is_hidden(n))
				if not battles.is_empty():
					adventure_ui.open_stop_preview(battles[0]["id"])
			else:
				adventure_ui.toggle_drawer()
		"mulligan_swap":
			# two cards marked to go back
			start_game("base:enc_hours", 21)
			mulligan_pick = [0, 2]
			_refresh()
		"mythic_combat":
			# Power Fantasy at Mythic: scaled stats in hand and on the board
			profile["settings"]["power_fantasy"] = "base:power_mythic"
			profile["settings"]["power_preset"] = "base:preset_mythic"
			start_game("base:enc_hours", 21)
			_on_confirm_mulligan()
			game.players[ME]["hand"] = ["base:veyra", "base:recruit", "base:troll", "base:bolt"]
			for id in ["base:veyra", "base:brute"]:
				game.summon(ME, id)
			for id in ["base:troll", "base:recruit"]:
				game.summon(FOE, id)
			game.events.clear()
			profile["settings"]["power_fantasy"] = PowerFantasy.NORMAL
			profile["settings"]["power_preset"] = PowerDials.DEFAULT_PRESET
			_refresh()
		"battle":
			# the enemy must answer at once here, or the loop below waits on its paced moves
			var pace = playback_speed()
			profile["settings"]["enemy_pace"] = "instant"
			start_game("base:enc_hours", 21)
			_on_confirm_mulligan()
			var bot = AIPlayer.new("midrange")
			var steps = 0
			while steps < 400 and game.phase != "over" and not (game.round_num >= 5 and game.priority == ME and game.phase == "main"):
				steps += 1
				_do(bot.choose(game, ME))
			profile["settings"]["enemy_pace"] = pace
			_refresh()
		"choice", "cards_rules":
			start_game("base:enc_hours", 21)
			_on_confirm_mulligan()
			if game.phase == "mulligan":   # in the tree the enemy keeps its hand after a pause: do it now
				game.apply({"type": "mulligan", "player": FOE, "indices": []})
			game.players[ME]["hand"] = ["base:wild_conjuring", "base:haggle", "base:letters_home", "base:colossus", "base:reed_stalker", "base:oathstone_golem"]
			game.players[ME]["gems"] = 10
			game.players[ME]["mana"] = 10
			game.priority = ME
			if scenario == "choice":
				_do({"type": "play", "player": ME, "index": 0})
				if game.priority == FOE and not game.stack.is_empty():
					game.apply({"type": "pass", "player": FOE})
				_refresh()
			else:
				_do({"type": "play", "player": ME, "index": 1})
				_do({"type": "play", "player": ME, "index": 1})
				if game.priority != ME:
					_advance()
				var g = game
				if not g.stack.is_empty():
					g.apply({"type": "pass", "player": FOE})
				_refresh()
		"sandbox", "sandbox_battle":
			show_sandbox()
			sandbox_ui.load_encounter("base:enc_showcase")
			sandbox_ui.config["player"]["board"] = ["base:troll", "base:war_drum"]
			sandbox_ui.config["enemy"]["gems"] = 10
			sandbox_ui.show()
			if scenario == "sandbox_battle":
				sandbox_ui.start()
				_on_confirm_mulligan()
				show_state = false
				_refresh()
		"battle_history":
			start_game("base:enc_hours", 21)
			_on_confirm_mulligan()
			var hb1 = AIPlayer.new("aggressive")
			var hb2 = AIPlayer.new("aggressive")
			var k = 0
			while k < 600 and game.phase != "over" and game.round_num < 5:
				k += 1
				var who = game.priority
				if game.phase == "mulligan":
					who = ME if not game.players[ME]["mulligan_done"] else FOE
				game.apply(hb1.choose(game, ME) if who == ME else hb2.choose(game, FOE))
				_record_board()   # each move, as the table would have recorded it
			_reset_animation_memory()
			fx_before = {}
			board_history_open = true
			_refresh()
		"victory":
			start_game("base:enc_hours", 21)
			_on_confirm_mulligan()
			# play it out on the engine and draw once (redrawing the table after every move ran out of memory)
			var bot2 = AIPlayer.new("aggressive")
			var foe_bot = AIPlayer.new("defensive")
			var n = 0
			while n < 4000 and game.phase != "over":
				n += 1
				var who = game.priority
				if game.phase == "mulligan":
					who = ME if not game.players[ME]["mulligan_done"] else FOE
				game.apply(bot2.choose(game, ME) if who == ME else foe_bot.choose(game, FOE))
			_reset_animation_memory()
			fx_before = {}
			_refresh()
			if result_banner != null:
				if result_banner.has_meta("tween"):
					result_banner.get_meta("tween").kill()
				result_banner.modulate.a = 1.0
				result_banner.scale = Vector2.ONE
		"champions":
			progression.add_xp("base:champ_veyra", 2500)
			progression.grant_relic("base:relic_old_tome")
			progression.equip_relic("base:champ_veyra", 0, "base:relic_crimson_vial")
			progression.equip_relic("base:champ_veyra", 1, "base:relic_old_tome")
			menus.show_champions("base:champ_veyra")
		"champion_list":
			menus.show_champions()
		"champion_relics", "champion_prestige", "champion_stars":
			# the champion page with prestige, a signature relic and a carried treasure (Thomas, 2026-12-08)
			var vid = "base:champ_veyra"
			progression.add_xp(vid, 25000)
			profile["prestige"] = {vid: {"tier": 2, "lit": 3}}
			var loot = progression.all_treasures()
			if not loot.is_empty():
				progression.add_to_treasury(loot[0])
				progression.choose_treasure(vid, loot[0])
			menus.champion_tab = "gameplan" if scenario == "champion_prestige" else "relics"
			if scenario == "champion_stars":
				menus.show_constellation(vid, menus.show_champions.bind(vid))
			else:
				menus.show_champions(vid)
		"home_fresh", "home_collection":   # the PoC-style home with no saved run, and with Collection open
			saves.delete_run(PROFILE)
			menus.menu_group = "collection" if scenario == "home_collection" else ""
			menus.show_menu()
		"world_map", "world_map_panel", "world_map_beyond", "run_code":
			progression.add_xp("base:champ_veyra", 2500)
			profile["last_champion"] = "base:champ_veyra"
			saves.delete_run(PROFILE) if scenario == "run_code" else null
			menus.world_map().open("base:champ_veyra")
			if scenario == "run_code":   # the shared-run box with a code pasted (src/ui/run_code_panel.gd)
				open_run_code(RunCode.make(db, {"kind": "adventure", "id": "base:adv_ashen_road", "champion": "base:champ_veyra",
					"seed": 424242, "setup": run_code_setup(), "content": db.content_key}))
			if scenario == "world_map_panel":
				menus.world_map().open_place("crimson_reach")
			elif scenario == "world_map_beyond":
				menus.world_map().set_map("beyond_realms")
		"champion_deck", "champion_looks", "champion_marks":
			progression.add_xp("base:champ_veyra", 2500)
			menus.champion_tab = scenario.trim_prefix("champion_")
			menus.show_champions("base:champ_veyra")
		"champion_gameplan":
			progression.add_xp("base:champ_veyra", 2500)
			menus.champion_tab = "gameplan"
			menus.show_champions("base:champ_veyra")
			menus._scroll_to(menus.detail_scroll, screen_root.find_child("GameplanBody", true, false))
		"champion_record":
			# the Record tab with a few adventures won and lost (run history in memory only)
			var advs = db.adventures.keys().filter(func(x): return not db.adventures[x].get("hidden", false))
			advs.sort_custom(func(x, y): return int(db.adventures[x].get("difficulty", 0)) + (100 if db.adventures[x].get("nightmare", false) else 0) \
				> int(db.adventures[y].get("difficulty", 0)) + (100 if db.adventures[y].get("nightmare", false) else 0))
			for i in range(min(6, advs.size())):
				progression.record("base:champ_veyra")["adventures"][advs[i * 3 % advs.size()]] = {"won": [1, 0, 3, 2, 0, 4][i], "lost": [1, 2, 1, 0, 3, 1][i]}
			for i in range(6):
				run_history.runs.append({"status": ["won", "lost", "won", "abandoned", "won", "lost"][i], "champion": "base:champ_veyra",
					"adventure": advs[0], "stats": {"wins": 5 + i}, "totals": {"dealt": 60 + 13 * i, "best_hit": 6 + i}, "battles": [{"rounds": 6 + i}, {"rounds": 5}]})
			menus.champion_tab = "record"
			menus.show_champions("base:champ_veyra")
			menus._scroll_to(menus.detail_scroll, screen_root.find_child("ChampionTabBody", true, false))
		"relic_picker", "level_rewards":
			for rid in ["base:relic_whetstone", "base:relic_ember_coal", "base:relic_sturdy_boots", "base:relic_old_tome"]:
				progression.grant_relic(rid)
			progression.add_xp("base:champ_veyra", 6000)
			progression.equip_relic("base:champ_veyra", 0, "base:relic_ember_coal")
			menus.champion_tab = "relics" if scenario == "relic_picker" else "rewards"
			menus.show_champions("base:champ_veyra")
			if scenario == "relic_picker":
				menus._on_relic_slot("base:champ_veyra", 1)
		"roster":
			progression.add_xp("base:champ_ysolde", 1200)
			menus.show_champions("base:champ_ysolde")
		"astra_roster":
			menus.show_champions("astra_torment:champ_torment_king")
		"astra_stars":
			menus.show_constellation("astra_torment:champ_torment_king")
		"oren_roster":
			menus.show_champions("base:champ_oren")
		"astra_battle":
			show_sandbox()
			sandbox_ui.config["player"]["deck"] = "astra_elight:deck"
			sandbox_ui.config["enemy"]["deck"] = "astra_torment:deck"
			sandbox_ui.config["player"]["hand"] = ["astra_elight:elight_aurelian", "astra_elight:elight_arbiter", "astra_elight:elight_divine_blessing", "base:oren"]
			sandbox_ui.config["player"]["board"] = ["astra_elight:elight_herald", "astra_elight:elight_cathedral"]
			sandbox_ui.config["enemy"]["board"] = ["astra_torment:torment_king", "astra_torment:torment_warden", "base:brisa"]
			sandbox_ui.config["player"]["gems"] = 6
			sandbox_ui.start()
			_on_confirm_mulligan()
			show_state = false
			_refresh()
		"hover":
			screenshot_setup("astra_battle")
			_hover_shot()
		"roster2":
			progression.add_xp("base:champ_velzhar", 1200)
			menus.show_champions("base:champ_velzhar")
		"roster_stars":
			progression.add_currency("fragments:base:champ_tamsin", 200)
			progression.add_currency("star_crystals", 3)
			for n in ["s1", "s2", "s3"]:
				progression.unlock_node("base:const_tamsin", n)
			menus.show_constellation("base:champ_tamsin")
		"adventures":
			menus.show_adventures()
		"cards":
			_clear_screen()
			var flow = HFlowContainer.new()
			flow.add_theme_constant_override("h_separation", 18)
			flow.add_theme_constant_override("v_separation", 18)
			screen_root.add_child(flow)
			for id in ["base:veyra", "base:recruit", "base:bolt", "base:oath_plate", "base:war_drum", "base:frost_colossus", "base:sable", "base:troll"]:
				if db.cards.has(id):
					_card_widget(flow, _card_info(id), "playable" if id == "base:bolt" else "none", Vector2(170, 240), false, func(): pass, "")
			for id in ["base:troll", "base:shieldbearer"]:
				_card_widget(flow, _card_info(id), "none", Vector2(112, 150), true, func(): pass, "")
			_card_widget(flow, {"back": true}, "none", Vector2(112, 150), true, func(): pass, "")
		"cards2":
			_clear_screen()
			var flow2 = HFlowContainer.new()
			flow2.add_theme_constant_override("h_separation", 18)
			flow2.add_theme_constant_override("v_separation", 18)
			screen_root.add_child(flow2)
			for id in ["base:kaito_4", "base:varek", "base:gorm", "base:sorvane", "base:specimen_v_3", "base:grask_3", "base:velzhar",
					"base:legion_soldier", "base:morsel", "base:lab_drone", "base:rift_touch", "base:feast"]:
				_card_widget(flow2, _card_info(id), "none", Vector2(170, 240), false, func(): pass, "")
		"adventures2":
			profile["adventures"]["won"] = 2
			profile["adventures"]["completed"] = {"base:adv_ashen_road": 1}
			menus.show_adventures()
		"adventure_pick":
			menus.show_adventure_champions("base:adv_frostmere")
		"menu_open", "menu_exit":
			menus.menu_group = "collection" if scenario == "menu_open" else ""
			menus.show_menu()
			if scenario == "menu_exit":
				menus.open_exit_confirm()
		"run_viewer", "run_viewer_powers", "run_viewer_champion", "run_viewer_items":
			screenshot_setup("map")
			# a run some way in: a few powers and relics, and an item on a card
			var pw = db.powers.keys().filter(func(id): return db.powers[id].get("universal", false))
			pw.sort()
			run.state["powers"] += pw.slice(0, 6)
			var rl = db.relics.keys()
			rl.sort()
			run.state["relics"] += rl.slice(0, 2)
			var it = db.items.keys()
			it.sort()
			for iid in it:
				var with = db.with_item(run.state["deck"][1], iid)
				if with != "":
					run.state["deck"][1] = with
					break
			show_run()
			open_run_viewer("deck" if scenario == "run_viewer" else scenario.trim_prefix("run_viewer_"))
		"adventure_setup", "setup_journey", "setup_champion", "setup_adventure_tab", "setup_options":   # the page after picking a champion (src/ui/adventure_setup.gd)
			saves.delete_run(PROFILE)
			var tabs = {"adventure_setup": "relics", "setup_journey": "adventure",
				"setup_champion": "champion", "setup_adventure_tab": "relics", "setup_options": "options"}
			menus.adventure_setup().open("base:adv_ashen_road", "", "base:champ_veyra", "", [], "champions", tabs[scenario])
			if scenario == "setup_adventure_tab":
				menus.setup.set_tab("adventure")
		"setup_adventures", "setup_nightmares":   # the paged picture choice on its adventure pages
			saves.delete_run(PROFILE)
			menus.adventure_setup().open("base:adv_ashen_road", "", "base:champ_veyra", "", [], "champions", "adventure")
			menus.setup.picker.jump("nightmares" if scenario == "setup_nightmares" else "adventures")
		"journey_pick":
			saves.delete_run(PROFILE)
			menus.show_champion_first()
		"setup_champion_first":   # champion first: the setup page with the next Journey leg chosen
			saves.delete_run(PROFILE)
			menus.adventure_setup().open_champion("base:champ_veyra")
		"cards3":
			_clear_screen()
			var flow4 = HFlowContainer.new()
			flow4.add_theme_constant_override("h_separation", 18)
			flow4.add_theme_constant_override("v_separation", 18)
			screen_root.add_child(flow4)
			for id in ["base:hessa", "base:mirela", "base:lio", "base:rhoswen", "base:tova", "base:skarn",
					"base:hessa_2", "base:mirela_2", "base:lio_2", "base:rhoswen_2", "base:tova_2", "base:skarn_2"]:
				_card_widget(flow4, _card_info(id), "none", Vector2(170, 240), false, func(): pass, "")
		"library":
			show_cards()
		"library_units", "library_spells", "library_equipment", "library_landmarks":   # one kind, as astralab's Cards page
			if cards_ui == null:
				cards_ui = load(CARDS_SCREEN).new(self)
			cards_ui.filters["kinds"] = [{"library_units": "unit", "library_spells": "spell", "library_equipment": "equipment", "library_landmarks": "landmark"}[scenario]]
			show_cards()
		"tutorials":
			profile["tutorials"] = {"summoning": true}
			menus.show_tutorials()
		"tutorial_battle":
			start_tutorial("summoning")
			tutorial.press_continue(game)
			_refresh()
		"simulation", "simulation_all", "simulation_cards", "simulation_live":
			menus.battles_tab = "sim"
			menus.show_battles()
			var sc = menus.sim_screen
			sc.sides[0] = {"deck": "base:starter_oren", "level": "hard", "style": "aggressive"}
			sc.sides[1] = {"deck": "base:starter_brisa", "level": "normal", "style": "midrange"}
			sc.games = 30 if scenario == "simulation" else 4
			if scenario == "simulation_all":
				sc.view = "all"
			if scenario == "simulation_live":
				sc.games = 200
				sc.run()
				return
			sc.sim = sc.build()
			sc.sim.run_all()
			sc.results_tab = "cards" if scenario == "simulation_cards" else "results"
			menus.show_battles()
		"history", "replay":
			ai_token += 1
			if history.matches.size() < 4:
				var pace = playback_speed()
				profile["settings"]["enemy_pace"] = "instant"
				var bot = AIPlayer.new("aggressive", "normal")
				var games = [["base:starter_oren", "base:starter_brisa", false], ["base:starter_veyra", "base:starter_kael", false],
					["base:starter_hessa", "base:starter_oren", true], ["base:starter_brisa", "base:starter_corvin", false]]
				for i in range(games.size()):
					start_config({"name": "%s vs %s" % [db.decks[games[i][0]]["name"], db.decks[games[i][1]]["name"]], "player": {"deck": games[i][0]},
						"enemy": {"deck": games[i][1], "personality": "midrange", "ai_level": "normal"}, "hotseat": games[i][2], "source": "local"}, 40 + i)
					var guard = 0
					while game.phase != "over" and guard < 3000:
						guard += 1
						var p = game.priority if game.phase != "mulligan" else (0 if not game.players[0]["mulligan_done"] else 1)
						if ai_enabled and p == FOE:
							break
						_do(bot.choose(game, p))
				profile["settings"]["enemy_pace"] = pace
				save_profile()
			if scenario == "history":
				show_history()
			else:
				watch_match(history.matches[1])
				ai_token += 1
				for i in range(int(replay_queue.size() * 0.6)):
					game.apply(replay_queue.pop_front())
				_refresh()
		"puzzles":
			show_puzzles()
		"puzzle_battle":
			var list = Puzzles.available(db)
			if not list.is_empty():
				start_puzzle(list[0]["id"])
		"deckbuilder", "deckbuilder_edit":
			show_cards()
			cards_ui.set_tab("decks")
			var d = cards_ui.decks
			if scenario == "deckbuilder" and d.my_deck_ids().size() < 3:
				for src in ["base:starter_oren", "base:starter_brisa", "base:starter_veyra"]:
					d.copy_deck(src)
					d.save()
				d.close_editor()
			if scenario == "deckbuilder_edit":
				d.copy_deck("base:starter_oren")
				d.rules.deck["name"] = "Ashmask Tempo"
				d.refresh()
		"local":
			menus.battles_tab = "local"
			menus.show_battles()
			menus.local.decks = ["base:starter_oren", "astra_elight:deck"]
			menus.show_battles()
		"local_message":   # Play local under a message of two lines (the longest the game shows there)
			menus.battles_tab = "local"
			message = "Imported the save. Your old save is kept as a backup in the import_backups folder, and Undo last import puts it back. This device keeps its own display, sound, accessibility, controls and update settings, as before."
			menus.show_battles()
		"intro":
			menus.show_battles()
			menus.local.decks = ["base:starter_oren", "astra_elight:deck"]
			menus.local.random_seed = false
			menus.local.start()
		"library_board_frames":   # astralab's Board frames switch: each unit's board tile under its card
			show_cards()
			cards_ui.filters["kinds"] = ["unit"]
			cards_ui.set_board_frames(true)
		"library_regions":   # the library grouped by region: crest headers and region chips with crests
			if cards_ui == null:
				cards_ui = load(CARDS_SCREEN).new(self)
			cards_ui.filters["kinds"] = ["champion"]
			cards_ui.group_by = "region"
			show_cards()
		"library_detail":
			show_cards()
			cards_ui.filters["kinds"] = ["champion"]
			cards_ui.group_by = "region"
			cards_ui.open("base:oren")
		"frames":
			_clear_screen()
			var flow5 = HFlowContainer.new()
			flow5.add_theme_constant_override("h_separation", 18)
			flow5.add_theme_constant_override("v_separation", 18)
			screen_root.add_child(flow5)
			var picks = {}
			for id in db.content_card_ids():
				var c = db.cards[id]
				var k = "champion" if c.get("champion", false) else c["type"]
				if c.get("token", false) or picks.get(k, []).size() >= (2 if k != "spell" else 3):
					continue
				if not picks.has(k):
					picks[k] = []
				picks[k].append(id)
			for k in ["spell", "unit", "champion", "landmark", "equipment"]:
				for id in picks.get(k, []):
					_card_widget(flow5, _card_info(id), "none", Vector2(170, 240), false, func(): pass, "")
		"idris_roster", "sefa_roster":
			var cid = "base:champ_idris" if scenario == "idris_roster" else "base:champ_sefa"
			progression.add_xp(cid, 1200)
			menus.show_champions(cid)
		"roster3":
			progression.add_xp("base:champ_mirela", 1200)
			menus.show_champions("base:champ_mirela")
		"studio_overview", "studio_overview_pick":
			packs_root = "user://shot_packs"
			reload_content()
			open_studio()
			if scenario == "studio_overview_pick":
				studio.overview.pick("keyword", "overwhelm")
		"studio_stars", "studio_map":
			packs_root = "user://shot_packs"
			reload_content()
			show_studio()
			if scenario == "studio_stars":
				studio.select_kind("constellations")
				studio.selected = "base:const_veyra"
				studio.on_duplicate()
				studio.graph_node = "s3"
			else:
				studio.select_kind("adventures")
				studio.selected = "base:adv_ashen_road"
				studio.on_duplicate()
				studio.graph_node = "d1"
			studio.show()
		"settings":
			menus.show_settings()
		"power_settings":   # Settings > Gameplay with the power dials on Custom (one dial moved off its preset)
			profile["settings"]["power_preset"] = PowerDials.BALANCED_PRESET
			PowerDials.set_dial(db, profile["settings"], "base:dial_stars", "strong")
			menus.show_settings()
			if is_inside_tree():
				get_tree().create_timer(0.3).timeout.connect(func():
					var grid = screen_root.find_child("PowerPresets", true, false)
					var sc = menus.settings_screen.scroll
					if grid != null and is_instance_valid(sc):
						sc.scroll_vertical = int(grid.global_position.y - sc.global_position.y) - 60)
		"studio_champion":   # a bundled champion in the editor: the preview column holds its card, forms and story
			packs_root = "user://shot_packs"
			reload_content()
			show_studio()
			studio.select_kind("champions")
			studio.selected = "astra_rev:champ_vaeth"
			studio.show()
		"studio_rewards":
			packs_root = "user://shot_packs"
			reload_content()
			show_studio()
			studio.select_kind("economy")
			studio.selected = "base:economy_normal"
			studio.on_duplicate()
			studio.show()
		"studio_items":
			packs_root = "user://shot_packs"
			reload_content()
			show_studio()
			studio.select_kind("items")
			studio.selected = "base:item_ember_heart"
			studio.on_duplicate()
			studio.show()
		"cards_items":
			_clear_screen()
			var flow3 = HFlowContainer.new()
			flow3.add_theme_constant_override("h_separation", 18)
			screen_root.add_child(flow3)
			var a = db.with_item(db.with_item("base:recruit", "base:item_whetstone"), "base:item_swift_greaves")
			var b2 = db.with_item(db.with_item("base:veyra", "base:item_champions_crest"), "base:item_heros_mantle")
			for id in [a, b2, db.with_item("base:bolt", "base:item_echo_rune"), db.with_item("base:pyre", "base:item_quick_gears")]:
				_card_widget(flow3, _card_info(id), "none", Vector2(170, 240), false, func(): pass, "")
		"studio", "studio_rules":
			packs_root = "user://shot_packs"
			reload_content()
			show_studio()
			if scenario == "studio":
				studio.kind = "cards"
				studio.selected = "base:frost_colossus"
				studio.on_duplicate()
			else:
				studio.select_kind("powers")
				studio.on_new()
				studio.working["name"] = "Crimson Resolve"
				studio.working["abilities"] = [{"trigger": "ally_survives_damage", "conditions": [{"type": "damage_is_noncombat"}],
					"effects": [{"op": "buff", "target": "event_unit", "power": 2, "health": 2},
					{"op": "drain", "target": "enemy_nexus", "amount": 3}]}]
				studio.commit()
		"packs":
			packs_root = "user://shot_packs_mgr"
			var pm = PackManager.new(packs_root)
			for id in pm.pack_ids():
				pm.delete_pack(id)
			var wolf = db.cards["base:recruit"].duplicate(true)
			wolf["id"] = "frost_tales:wolf"
			wolf["name"] = "Rime Wolf"
			var bundles = [
				{"id": "frost_tales", "manifest": {"name": "Frost Tales", "version": "1.2.0", "description": "A winter expansion: new followers and a balance pass."},
					"content": {"cards": [wolf]}, "overrides": {"cards": [{"id": "base:recruit", "power": 3}]}},
				{"id": "boss_rush", "manifest": {"name": "Boss Rush Tweaks", "version": "0.3.0", "dependencies": ["base", "frost_tales"],
					"description": "Harder bosses. Needs Frost Tales."}, "content": {}, "overrides": {"cards": [{"id": "base:recruit", "power": 4}]}}]
			for b in bundles:
				b["format"] = "poc-pack"
				var path = "user://shot_exports/%s.json" % b["id"]
				DirAccess.make_dir_recursive_absolute(path.get_base_dir())
				var f = FileAccess.open(path, FileAccess.WRITE)
				f.store_string(JSON.stringify(b))
				f.close()
				pm.import_pack(path)
			pm.backup("frost_tales")
			reload_content()
			show_packs()
			packs_ui.note = "Installed pack boss_rush."
			packs_ui.show()
		"constellation":
			saves.delete_run(PROFILE)
			progression.add_currency("fragments:base:champ_veyra", 120)
			progression.add_currency("star_crystals", 3)
			progression.add_currency("gemstones", 100)
			for n in ["s1", "s2", "s3", "b_blessing"]:
				progression.unlock_node("base:const_veyra", n)
			menus.show_constellation("base:champ_veyra")
		"map_crown", "boss_phase", "boss_phase_late":
			saves.delete_run(PROFILE)
			profile["sandbox"] = true
			start_adventure("base:adv_crown_of_ash", "base:starter_veyra", 42)
			if scenario in ["boss_phase", "boss_phase_late"]:
				# The stop just before the final boss (the road is longer since tools/adventure_length.py).
				var before = run.adventure()["nodes"].filter(func(n): return n["next"].has("k1") and not n.has("secret"))[0]["id"]
				run.state["position"] = before
				run.state["completed"] = ["a1", "b1", "c1", "d1", "e1", "f1", "g1", "h1", "i1", "j1", before]
				run.enter("k1")
				show_run()
				_on_confirm_mulligan()
				if scenario == "boss_phase":
					fx_demo_step(30)
		"support_pick", "revive":
			saves.delete_run(PROFILE)
			start_adventure("base:adv_ashen_road", "base:champ_veyra", 42)
			run.state["revives"] = 1
			run.state["rerolls"] = 2
			run.enter("a1")
			if scenario == "revive":
				run.finish_combat(1, 0)
			else:
				run.finish_combat(0, 15)
				run.choose_reward(-1)
				run.enter("b3")
			show_run()
		"draft", "double_pick":
			profile["adventures"]["won"] = 3
			clock_override = 1796342400
			saves.delete_run(PROFILE)
			if scenario == "draft":
				start_mode("base:mode_draft", "base:champ_mirela", 9)
				for i in range(7):
					run.draft_pick(i % 3)
				show_run()
			else:
				menus.show_adventure_champions("", "base:mode_double", "base:champ_hessa")
		"modes", "random_map", "quick_map":
			profile["adventures"]["won"] = 3
			clock_override = 1796342400
			if scenario == "modes":
				modes.record("base:mode_endless")["best"] = {"floor": 4, "won": false, "battles": 11, "champion": "base:champ_orla"}
				modes.record("base:mode_endless")["played"] = 3
				menus.show_modes()
			else:
				saves.delete_run(PROFILE)
				start_mode("base:mode_quick" if scenario == "quick_map" else "base:mode_weekly", "base:champ_veyra", 5)
		"cosmetics", "cosmetics_battle", "cosmetics_pets":
			profile["goals"]["achievements"] = ["base:q_a_first", "base:q_a_ten", "base:q_a_strikes250", "base:q_a_b100", "base:q_a_nm1"]
			goals = Goals.new(db, profile, progression)
			if scenario == "cosmetics_pets":   # the Pets page (src/ui/pets_screen.gd) with a few adopted
				equip_cosmetic("pet_cinder")
				profile["currencies"]["pet_treats"] = 400
				for id in ["pet_pip", "pet_nimbus", "pet_comet", "pet_solenne"]:
					cosmetics().adopt(id)
				menus.show_pets()
			elif scenario == "cosmetics":
				equip_cosmetic("back_ember")
				menus.show_cosmetics()
			else:
				equip_cosmetic("back_frost")
				equip_cosmetic("board_ember")
				equip_cosmetic("nexus_ember")
				equip_cosmetic("pet_cinder")
				start_game("base:enc_hours", 7)
				game.apply({"type": "mulligan", "player": ME, "indices": []})
				_advance()
		"run_recap", "run_history":
			saves.delete_run(PROFILE)
			start_adventure("base:adv_ashen_road", "base:champ_veyra", 317)
			var picks = db.powers.keys().filter(func(id): return db.powers[id].get("rarity", "") != "").slice(0, 4)
			run.state["powers"] = picks
			RunRecap.add_battle(run.state, {"name": "Roadside Ambush", "type": "normal", "won": true, "rounds": 5, "dealt": 22, "taken": 4, "best_hit": 7, "cards": 11, "kills": 6, "levelups": 1, "plays": {"base:spark": 3}})
			RunRecap.add_battle(run.state, {"name": "The Ashen Warlord", "type": "boss", "won": true, "rounds": 8, "dealt": 30, "taken": 9, "best_hit": 12, "cards": 15, "kills": 8, "levelups": 1, "plays": {"base:spark": 2, "base:recruit": 1}})
			run.state["stats"]["wins"] = 2
			run.state["status"] = "won"
			run.state["xp"] = 600
			show_run()
			if scenario == "run_history":
				end_run()
				menus.battles_tab = "runs"
				menus.show_battles()
				menus.run_history_screen.toggle(int(run_history.runs[0]["time"]))
		"quests":
			profile["goals"] = {}
			goals = Goals.new(db, profile, progression)
			clock_override = 1796342400
			goals.refresh(local_now())
			var fake = {"status": "won", "adventure": "base:adv_ashen_road", "champion_id": "base:champ_veyra", "completed": ["a1", "c2", "f1"],
				"stats": {"wins": 5, "gold_earned": 90, "cards_added": 3, "items_added": 1, "powers_gained": 2}, "supports": ["base:champ_orla"], "relics_found": []}
			for i in range(3):
				goals.record_run(fake, 3, local_now())
			goals.claim(goals.active("daily")[0]) if goals.can_claim(goals.active("daily")[0]) else null
			menus.show_quests()
		"relic_builds":
			for rid in ["base:relic_whetstone", "base:relic_ember_coal", "base:relic_sturdy_boots"]:
				progression.grant_relic(rid)
			progression.add_xp("base:champ_veyra", 6000)
			profile["relic_builds"] = {}
			progression.equip_relic("base:champ_veyra", 0, "base:relic_whetstone")
			progression.equip_relic("base:champ_veyra", 1, "base:relic_sturdy_boots")
			progression.save_relic_build("base:champ_veyra", "Sturdy")
			progression.equip_relic("base:champ_veyra", 1, "base:relic_ember_coal")
			progression.save_relic_build("base:champ_veyra", "Burn")
			menus.champion_tab = "relics"
			menus.show_champions("base:champ_veyra")
		"map", "reward", "shop", "event", "adventure_combat", "enemy_intent", "run_intro", "item_reward", "support_reward", "support_hover", "midboss_reward", "adventure_end", "xp_results", "power_reward", "relic_reward", "healer_stop", "trader_stop":
			saves.delete_run(PROFILE)
			start_adventure("base:adv_ashen_road", "base:starter_veyra", 42)
			if scenario == "map":
				return
			run.enter("boon0")   # the opening power
			run.choose_reward(0)
			if scenario in ["adventure_combat", "enemy_intent", "run_intro"]:
				run.enter("a1")
				show_run()
				if scenario != "run_intro":
					_on_confirm_mulligan()
				if scenario == "enemy_intent":   # a boss's warnings: a Round Start power from round 3 and a half-health phase
					game.players[FOE]["powers"] += ["base:boss_rime_matron", "base:boss_brass_foreman"]
					game.round_num = 2
					_refresh()
				return
			run.state["gold"] = 80
			run.enter("a1")
			run.finish_combat(0, 15)
			if scenario == "adventure_end" or scenario == "xp_results":   # the results screen after a won run
				run.state["status"] = "won"
				run.state["xp"] = 1400
				run.state["champion_id"] = "base:champ_veyra"
				run.state["relics_found"] = ["base:relic_old_tome"]
				run.state["xp_seen"] = scenario == "adventure_end"   # the summary page, or the experience page before it
			elif scenario == "event":
				run.choose_reward(0)
				run.enter("ally0")
				run.choose_reward(-1)
				run.enter("b2")
			elif scenario == "support_reward" or scenario == "support_hover":
				run.choose_reward(0)
				run.enter("ally0")
				if scenario == "support_hover":   # hover the first support card of the first panel
					profile["settings"]["effects"] = "off"
					show_run()
					var cards = []
					for n in screen_root.find_children("*", "Button", true, false):
						if n is CardWidget and str(n.info.get("id", "")).contains("@"):
							cards.append(n)
					if not cards.is_empty():
						cards[0].mouse_entered.emit()
					return
			elif scenario == "midboss_reward":
				run.choose_reward(0)
				run.enter("ally0")
				run.choose_reward(0)
				run.state["status"] = "map"
				run.state["position"] = "d1"
				run.enter("mid1")
				run.finish_combat(0, 15)
			elif scenario == "healer_stop" or scenario == "trader_stop":   # the first healer or trader of the adventure
				run.choose_reward(0)
				var kind = scenario.get_slice("_", 0)
				for n in run.adventure()["nodes"]:
					if n["type"] == kind:
						run.state["node"] = n["id"]
						run.state["status"] = kind
						if kind == "trader":
							run.state["offer"] = run.wayfarers().open_trader(n)
						break
			elif scenario == "power_reward" or scenario == "relic_reward":
				run.choose_reward(0)
				run.state["status"] = "map"
				run._grant({"choose": scenario.get_slice("_", 0), "count": 3})
			elif scenario == "item_reward":
				run.choose_reward(0)
				run.state["node"] = "e2"
				run._grant({"choose": "item"})
			elif scenario == "shop":
				run.choose_reward(0)
				run.state["position"] = "c1"
				run.state["completed"] = ["a1", "b1", "c1"]
				run.enter("d1")
			show_run()
