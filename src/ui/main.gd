extends Control
# Placeholder-art UI. It reads engine state and sends actions; it never changes state itself.
const DayNight = preload("res://src/adventure/day_night.gd")
const CardDB = preload("res://src/engine/card_db.gd")
const RunRecords = preload("res://src/progression/run_records.gd")
const Expeditions = preload("res://src/progression/expeditions.gd")   # champions out on missions
const Stronghold = preload("res://src/progression/stronghold.gd")   # your keep
const RelicForge = preload("res://src/progression/relic_forge.gd")
const TeamBook = preload("res://src/progression/team_book.gd")   # the Team Ultimates your pairs have unleashed
const Gilded = preload("res://src/adventure/gilded.gd")   # gilded cards and golden foes
const Combat = preload("res://src/engine/combat.gd")
const PowerFantasy = preload("res://src/engine/power_fantasy.gd")
const PowerDials = preload("res://src/engine/power_dials.gd")
const DialText = preload("res://src/ui/dial_text.gd")
const AIPlayer = preload("res://src/ai/ai_player.gd")
const SaveSystem = preload("res://src/save/save_system.gd")
const UserDirMigration = preload("res://src/save/user_dir_migration.gd")
const BattleFreeze = preload("res://src/save/battle_freeze.gd")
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
const Grudges = preload("res://src/adventure/grudges.gd")
const Echoes = preload("res://src/adventure/echoes.gd")
const RoadExtras = preload("res://src/adventure/road_extras.gd")
const Bounties = preload("res://src/progression/bounties.gd")
const Lairs = preload("res://src/adventure/lairs.gd")
const LairRun = preload("res://src/adventure/lair_run.gd")
const BountyUI = preload("res://src/ui/bounty_ui.gd")
const GoalUI = preload("res://src/ui/goal_ui.gd")
const PersonalGoals = preload("res://src/adventure/personal_goals.gd")
const RoadRival = preload("res://src/adventure/road_rival.gd")
const AdventureFeel = preload("res://src/ui/adventure_feel.gd")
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
const FeatureStats = preload("res://src/progression/feature_stats.gd")
const DeckBonds = preload("res://src/content/deck_bonds.gd")
const StarSets = preload("res://src/progression/star_sets.gd")
const PairRun = preload("res://src/adventure/pair_run.gd")
const PairSynergy = preload("res://src/content/pair_synergy.gd")
const IntroFeatures = preload("res://src/progression/intro_features.gd")
const RunStory = preload("res://src/progression/run_story.gd")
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
const InstantReplay = preload("res://src/ui/drama/instant_replay.gd")   # the best moment again after a win
const BattleFx = preload("res://src/ui/battle_fx.gd")
const MenuFx = preload("res://src/ui/menu_fx.gd")
const BattleJuice = preload("res://src/ui/battle_juice.gd")
const ChampionTracker = preload("res://src/ui/champion_tracker.gd")
const KeywordFx = preload("res://src/ui/keyword_fx.gd")
const SettingsModel = preload("res://src/ui/settings_model.gd")
const HandPeek = preload("res://src/ui/hand_peek.gd")
const DeckStack = preload("res://src/ui/deck_stack.gd")
const BattleSounds = preload("res://src/ui/battle_sounds.gd")
const PressFeel = preload("res://src/ui/press_feel.gd")
const SoundMap = preload("res://src/ui/sound_map.gd")
const GirlfriendMode = preload("res://src/progression/girlfriend_mode.gd")
const Surprise = preload("res://src/progression/surprise.gd")
const EnemyIntent = preload("res://src/ui/enemy_intent.gd")
const Puzzles = preload("res://src/content/puzzles.gd")
const Cheerleader = preload("res://src/ui/cheerleader.gd")
const Pets = preload("res://src/progression/pets.gd")
const BattlePet = preload("res://src/ui/battle_pet.gd")
const TouchInput = preload("res://src/ui/touch_input.gd")
const KeyNav = preload("res://src/ui/key_nav.gd")
const Toasts = preload("res://src/ui/toasts.gd")
const Shell = preload("res://src/ui/shell.gd")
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
const ShortRoad = preload("res://src/adventure/short_road.gd")
const EncroachingDark = preload("res://src/progression/encroaching_dark.gd")
const LEFT_W = 160
const RIGHT_W = 220
const TOOLS_W = 300
var PROFILE = "default"      # "sandbox" while the sandbox profile is in use
const VERSION = "3.3"
var step_delay = 0.4
var ME = 0     # the side this screen shows at the bottom (swaps in hotseat sandbox battles)
var FOE = 1
const CARD_WIDTH = 140
const TEXT_COLOR = Color(0.92, 0.90, 0.95)
const DIM_COLOR = Color(0.62, 0.58, 0.72)
const PROMPT_COLOR = Color("#e2b85a")

var db
var live_db = null   # the real database while a battle plays on its own kept content (db is then its copy; BattleFreeze)
var game
var ai
var saves
var profile
var save_root = "user://profiles"  # tests point this elsewhere
var screen_root
var shell = null         # the navigation bar beside every menu page (src/ui/shell.gd)
var shell_inset = [0, 0, 0, 0]   # the room it takes on the screen now: left, top, right, bottom
var screen = "menu":
	set(v):
		var was = screen
		screen = v
		if was != v and message_shown_on != "" and message_shown_on == was:
			message = ""   # a message a menu page already showed does not follow the player to the next page (UX round 1)
			message_shown_on = ""
		if PC_CANVAS.has(was) != PC_CANVAS.has(v) or (was == "combat") != (v == "combat"):
			if SIDEWAYS_TOOLS.has(was) != SIDEWAYS_TOOLS.has(v) and profile != null:
				_apply_orientation(profile.get("settings", {}), UITheme.phone)
			_screen_changing = true
			fit_canvas()   # the phone layout: battles and making tools on the 800 canvas, pages on the bigger phone one
			_screen_changing = false
var _screen_changing = false   # fit_canvas runs for a new screen, which is about to be drawn anyway
var map_zoom = 0.0   # the adventure map's zoom (MapPan), kept from stop to stop while the game runs; 0 = not zoomed yet (the road fills the page's height)
var map_last = {}    # {"key": adventure and seed, "offset": where the map was}: the next map glides on from there
var encounter_id = ""
var seed_used = 0
var selected_hand = -1
var picked_targets = []   # targets already chosen for selected_hand when it picks more than one
var replace_for = {}   # full board: {"hand": i, "uid": chosen ally or -1 while picking}
var selected_unit = -1
var mulligan_pick = []
var attack_group = {}   # attacker uid -> challenged uid or -1
var attack_lanes = {}   # on living ground (src/engine/battlefield.gd): attacker uid -> the lane you put it in, 0..2
var blocks = {}         # attacker uid -> blocker uid
var recorded = false
var message = "":
	set(v):
		if v != message:
			message_shown_on = ""   # a new message waits for the page it was set for
		message = v
var message_shown_on = ""   # the screen whose title bar showed `message` (MenuScreens page header)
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
var fall_until = 0       # msec: until then a beaten final boss is still coming down (drama/boss_fall.gd) and its music plays on
var tutorial = null      # Tutorial in progress (set by start_config when the battle is a lesson)
var page_tour = null     # PageTour (src/ui/page_tour.gd): a menu page's tour; page_tours() makes it
var intro = {}           # {names, decks}: a "vs" splash shown once when a local battle starts
var history = null       # MatchHistory of the current profile
var run_history = null   # RunHistory of the current profile (finished and abandoned adventure runs)
var watching = false     # true while a battle from the match history is being played back
var bribe_off = false    # the battle bar's BRIBES chip turned off: your Bribe cards are played without paying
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
var battle_night = ""     # a battle at night: its effect's id, or "night" (src/adventure/day_night.gd), "" by day
var battle_portent = ""   # this battle's portent, a rule both sides play under (src/adventure/portents.gd), "" when none
var battle_boss = ""      # the boss's name when this battle is a boss stop: it talks in a speech bubble (BossLines)
var boss_region = ""      # its adventure's region, for bosses without lines of their own
var boss_said = {}        # moments (intro/phase/defeat/win, and its taunts) already said this battle
var boss_bubble = {}      # the enemy side's line on screen: {text, who, art, from, until (msec), new, next: the line after it}
var intro_node = null     # the VS intro while it plays (a boss waits for it to leave before it speaks)
const BUBBLE_MS = 4500
var hero_bubble = {}      # your side's line on screen, the same way (src/ui/battle_talk.gd)
var hero_game = null      # the battle hero_fx_seen counts in
var hero_fx_seen = 0

var touch_input = null   # TouchInput: long-press, drag-scroll and the back gesture on touch screens
var toasts = null        # Toasts: notices of finished quests and new champions (src/ui/toasts.gd)
var key_nav = null       # KeyNav: arrow keys, Tab and Enter on menu pages, and the gold focus ring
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
	if is_inside_tree():
		key_nav = KeyNav.new(self)
		key_nav.attach()
		toasts = Toasts.new(self)
		toasts.attach()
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
	shell = Shell.new(self)
	add_child(shell)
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
	progression.pay_missed_level_currencies()   # levels that pay currencies now (engagement round 10, old saves)
	if (owns_window() if ladder_live == null else bool(ladder_live)):
		progression.start_ladder()   # new profiles open regions and sets win by win (engagement round 12)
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
	_start_warmup.call_deferred()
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
# The screens a player opens next compile on a worker thread while the menu is up (src/ui/script_warmup.gd), so the
# first tap on Play, a champion or a battle doesn't stall. Only in the running game (warmup_live: null = owns_window()).
const ScriptWarmup = preload("res://src/ui/script_warmup.gd")
var warmup_live = null
var warmup = null
func _start_warmup():
	if warmup != null or not is_inside_tree() or not (owns_window() if warmup_live == null else bool(warmup_live)):
		return
	warmup = ScriptWarmup.new()
	warmup.name = "ScriptWarmup"
	# the cards library's keyword list (rebuilt after every update, ~250 ms on a desktop at its first visit)
	warmup.jobs.append(func(budget):
		var lib = preload("res://src/content/card_library.gd").shared(db)
		return lib.warm_step(budget) and lib.warm_keywords(budget))
	# what every champion's deck brings and asks for: the partner page rates them all at once (~600 ms the first time)
	warmup.jobs.append(func(budget): return PairSynergy.warm_step(db, budget))
	add_child(warmup)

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
	var started = not Tours.updated(before, VERSION).is_empty()   # what's new since then: the home screen shows it (whats_new.gd)
	if _auto_music_download(MusicPack.status(), MusicPack.auto_update(), before, VERSION) and start_music_download():
		started = true
	# PC card art: pictures already there (an older version's zip, or an update that brought new ones) are brought
	# in step by themselves; usually only a few changed pictures download. A fresh install is offered it on the menu.
	if PcArt.split() and PcArt.status() in ["unchecked", "outdated"] and start_art_download():
		started = true
	if started and screen == "menu":
		show_menu()   # the notice column shows the download's progress, the What's new tour opens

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
	live_db = null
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
# `short`: at its quick length (src/adventure/short_road.gd), where no Ascent level counts.
func start_adventure(adventure_id, who, seed_value = -1, second = "", curses = [], prestige = 0, short = false):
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
	var why_partner = why_not_partner(who, second, adventure_id)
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
		short = short and ShortRoad.fits(db.adventures[adventure_id])
		var extras = _run_extras(second, curses, not short)
		if short:
			extras["short"] = true
		if int(prestige) > 0:
			extras["prestige"] = int(prestige)   # prestige adventure tier (src/progression/prestige.gd)
		run.start(adventure_id, who, seed_value, pet_bonus(_bonuses_of(who, extras), who), _relics_of(who, extras), "", extras)
		if pending_code.is_empty():
			run.offer_comeback(progression.take_comeback(who))   # a free power choice after an early loss
			_note_intro()
			if season_on():
				Seasons.apply(run, Seasons.current(db, local_now()))   # the two-week rule season (src/adventure/seasons.gd)
		else:
			Seasons.apply(run, pending_code.get("season", {}))   # a shared run keeps the sharer's season (and skips the comeback roll)
	else:
		run.start(adventure_id, who, seed_value)
	run.set_stories(stories_on() if pending_code.is_empty() else bool(pending_code.get("stories", false)))   # story events (src/adventure/stories.gd); a shared run keeps the sharer's
	run.set_boss_choice(boss_choice_on() if pending_code.is_empty() else bool(pending_code.get("boss_choice", false)))   # two final bosses to choose from (src/adventure/boss_choice.gd)
	var extras_dealt = _deal_extras()   # the rival, the Hunter, a grudge foe, an Echo: one or two of them (src/adventure/road_extras.gd)
	run.set_portents(portents_on() if pending_code.is_empty() else bool(pending_code.get("portents", false)))   # portents (src/adventure/portents.gd); a shared run keeps the sharer's
	run.set_living_ground(ground_on() if pending_code.is_empty() else bool(pending_code.get("living_ground", false)))   # lanes that burn, freeze or flood (src/adventure/living_ground.gd)
	run.set_missions(missions_on() if pending_code.is_empty() else bool(pending_code.get("missions", false)))   # battles with a mission (src/adventure/missions.gd)
	run.set_wild_monsters(monsters_on() if pending_code.is_empty() else bool(pending_code.get("wild_monsters", false)))   # a monster that attacks both sides (src/adventure/monsters.gd)
	run.set_spotlight(spotlight_on(), bool(SettingsModel.value(profile.get("settings", {}), "heroics")) if profile != null else true)   # one of these per battle (src/adventure/spotlight.gd)
	run.set_gilded(gilded_on() and pending_code.is_empty())   # gilded cards and golden foes (src/adventure/gilded.gd)
	run.set_giants(giants_on() if pending_code.is_empty() else bool(pending_code.get("giants", false)))   # giant bosses (src/adventure/giants.gd)
	run.set_day_night(night_on() if pending_code.is_empty() else bool(pending_code.get("day_night", false)))   # day and night (src/adventure/day_night.gd), once grudge foes and giants stand
	run.set_chasers(extras_dealt.has("rival"), extras_dealt.has("hunter"))   # the road rival or the map Hunter (src/adventure/road_rival.gd, map_hunter.gd)
	run.set_recruiting(recruits_on())   # beaten elites may join you (src/adventure/recruits.gd)
	run.set_risk(risk_on())   # a won reward may be put on the line (src/adventure/risk_it.gd)
	if profile.has("dark"):
		dark_ui().at_start()   # the Encroaching Dark on this road, and the perks of the places you freed
	for who_plays in PairRun.players(run.state):
		Expeditions.recall(profile, who_plays)   # out on an expedition: they come home to play
	if bounties_on():   # fresh tracks of the monster you are after (src/progression/bounties.gd)
		Bounties.mark(profile, run)
	_pay_curses()
	_stamp_run_code()
	profile["adventures"]["started"] += 1
	run.state["item_scope"] = str(progression.economy().get("item_scope", "all_copies"))   # items on one card or every copy
	run.state["revive_full"] = bool(progression.economy().get("revive_full_health", false))
	run.state["treasury"] = progression.treasury()   # treasures you own: boss rewards offer new ones first
	saves.save(PROFILE, profile)
	save_run()
	show_run()

# What a new player's run may meet by itself (src/progression/intro_features.gd open_in).
func _note_intro():
	if progression.intro_wins() >= 0:
		run.state["intro_wins"] = progression.intro_wins()

# ---------- shareable run codes (src/adventure/run_code.gd) ----------
var pending_code = {}   # the code being started (RunCode.read), only while start_adventure/start_mode run
var copied_code = ""    # the last code a COPY button copied (tests and headless runs have no clipboard)
var run_code_panel = null

# The box where a friend's code is typed or pasted (src/ui/run_code_panel.gd).
func open_run_code(text = ""):
	if run_code_panel == null:
		run_code_panel = load("res://src/ui/run_code_panel.gd").new(self)
	run_code_panel.open(text)

# "Surprise me" (src/progression/surprise.gd): the panel with its three cards, and the run they start.
var surprise_panel = null

func open_surprise():
	if surprise_panel == null:
		surprise_panel = load("res://src/ui/surprise_panel.gd").new(self)
	surprise_panel.open()

# Sets out on a pick {champion, set, adventure} with the bonus for playing it. The star set counts for this run only.
func start_surprise(pick) -> bool:
	if run_in_progress_stop():
		return false
	var champ = pick["champion"]
	var leg = menus.adventure_setup().leg_for_adventure(champ, pick["adventure"])
	var chosen = profile["active_constellation"].duplicate()
	var before = run
	progression.set_active_constellation(champ, pick["set"])
	if leg >= 0:
		start_journey(champ, leg)
	else:
		start_adventure(pick["adventure"], champ)
	profile["active_constellation"] = chosen
	if run == null or run == before:   # (the message says why)
		return false
	profile["last_champion"] = champ
	Surprise.mark(run.state, Surprise.pay(progression.economy()))
	saves.save(PROFILE, profile)
	save_run()
	show_run()
	return true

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
	var why = why_not_partner(who, info["second"], info["id"] if info["kind"] != "mode" else "")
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
		start_adventure(info["id"], info["champion"], info["seed"], info["second"], info["curses"], info["prestige"], info["short"])
	pending_code = {}
	return run != null and run.state.get("from_code", "") == info["code"]

# Starts a champion journey leg (src/progression/journeys.gd): its adventure, marked so a win completes the leg.
func start_journey(champ_id, index, seed_value = -1, second = "", curses = [], prestige = 0, short = false):
	var leg = Journeys.new(db, progression).leg(champ_id, index)
	if saves.load_run(PROFILE) != null:
		start_adventure(leg.get("adventure", ""), champ_id, seed_value)   # says to finish the current one first
		return
	if leg.is_empty() or leg["why"] != "":
		message = leg.get("why", "No such journey leg.")
		menus.show_champions(champ_id)
		return
	start_adventure(leg["adventure"], champ_id, seed_value, second, curses, prestige, short)
	if run != null and run.state.get("adventure", "") == leg["adventure"] and not run.state.has("journey"):
		run.state["journey"] = {"champion": champ_id, "leg": index}
		run.state["notice"] = "%s: %s" % [leg["name"], leg["intro"]]
		save_run()
		show_run()

# The champions a mode offers: every unlocked champion, or a few picked at random (champion draft modes).
func mode_champions(mode_id):
	var unlocked = db.champions.keys().filter(func(id): return progression.is_unlocked(id))
	return modes.champion_offers(mode_id, local_now(), unlocked)

# Two champions on one adventure (src/adventure/pair_run.gd): offered once you have a second one to take.
func pairs_on() -> bool:
	return progression != null and feature_open("pairs")

# A partner must be another unlocked champion that may take this adventure ("" = no partner).
func why_not_partner(who, second, adventure_id = "") -> String:
	if second == "":
		return ""
	if not db.champions.has(second) or second == who or not db.champions.has(who):
		return "Choose two different champions."
	if not progression.is_unlocked(second):
		return progression.why_locked(second)
	if db.adventures.has(adventure_id) and not db.adventure_champions(db.adventures[adventure_id]).has(second):
		return "%s can't take this adventure." % db.champions[second]["name"]
	return ""

# Two champions travel as a whole pair (src/adventure/pair_run.gd), but a code shared before pairs starts the lighter duo it was.
func _whole_pair() -> bool:
	return pending_code.is_empty() or bool(pending_code.get("pair", false))

# What the run's champions bring: start bonuses and relics, a pair's joined into one.
func _bonuses_of(who, opts, fixed = {}) -> Dictionary:
	var own = progression.start_bonuses(who, fixed)
	return PairRun.join(own, progression.start_bonuses(opts["second"], fixed)) if opts.get("pair", false) else own

func _relics_of(who, opts) -> Array:
	var own = progression.equipped_relics(who)
	return PairRun.relics(own, progression.equipped_relics(opts["second"])) if opts.get("pair", false) else own

# Run options for AdventureRun.start: the partner and the curses the player may take.
# `climb`: whether the run takes an Ascent level (normal adventures only, src/adventure/ascent.gd): the level a code
# names, else the level chosen on this profile. Ascent level curses in `curses` never count as picked curses.
func _run_extras(second, curses, climb = false):
	var out = {}
	if second != "":
		out["second"] = second
		if _whole_pair():
			out["pair"] = true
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
		if _whole_pair():
			built["opts"]["pair"] = true
	var extras = _run_extras("", curses)
	if extras.has("curses"):
		built["opts"]["curses"] = extras["curses"]
	run = AdventureRun.new(db)
	run.offer_style = power_offer_style()
	run.set_girlfriend(girlfriend_on())
	run.set_power_dials(power_dials())   # run-level power dial levers follow the settings
	if db.champions.has(who):
		# Constellation trials play at a set level and star count; "relics": false leaves the relic slots empty.
		var relics = _relics_of(who, built["opts"]) if db.modes[mode_id].get("relics", true) else []
		run.start(built["adventure"], who, built["seed"], pet_bonus(_bonuses_of(who, built["opts"], modes.fixed_progress(mode_id)), who), relics, kind, built["opts"])
	else:
		run.start(built["adventure"], who, built["seed"], {}, [], kind, built["opts"])
	run.state["mode_id"] = mode_id
	if pending_code.is_empty():
		_note_intro()
	run.set_stories(stories_on() if pending_code.is_empty() else bool(pending_code.get("stories", false)))   # story events (src/adventure/stories.gd); a shared run keeps the sharer's
	var extras_dealt = _deal_extras()   # the rival, the Hunter, a grudge foe, an Echo: one or two of them (src/adventure/road_extras.gd)
	run.set_portents(portents_on() if pending_code.is_empty() else bool(pending_code.get("portents", false)))   # portents (src/adventure/portents.gd); a shared run keeps the sharer's
	run.set_living_ground(ground_on() if pending_code.is_empty() else bool(pending_code.get("living_ground", false)))   # lanes that burn, freeze or flood (src/adventure/living_ground.gd)
	run.set_missions(missions_on() if pending_code.is_empty() else bool(pending_code.get("missions", false)))   # battles with a mission (src/adventure/missions.gd)
	run.set_wild_monsters(monsters_on() if pending_code.is_empty() else bool(pending_code.get("wild_monsters", false)))   # a monster that attacks both sides (src/adventure/monsters.gd)
	run.set_spotlight(spotlight_on(), bool(SettingsModel.value(profile.get("settings", {}), "heroics")) if profile != null else true)   # one of these per battle (src/adventure/spotlight.gd)
	run.set_gilded(gilded_on() and pending_code.is_empty())   # gilded cards and golden foes (src/adventure/gilded.gd)
	run.set_giants(giants_on() if pending_code.is_empty() else bool(pending_code.get("giants", false)))   # giant bosses (src/adventure/giants.gd)
	run.set_day_night(night_on() if pending_code.is_empty() else bool(pending_code.get("day_night", false)))   # day and night (src/adventure/day_night.gd), once grudge foes and giants stand
	run.set_chasers(extras_dealt.has("rival"), extras_dealt.has("hunter"))   # the road rival or the map Hunter (src/adventure/road_rival.gd, map_hunter.gd)
	run.set_recruiting(recruits_on())   # beaten elites may join you (src/adventure/recruits.gd)
	run.set_risk(risk_on())   # a won reward may be put on the line (src/adventure/risk_it.gd)
	if profile.has("dark"):
		dark_ui().at_start()   # the Encroaching Dark on this road, and the perks of the places you freed
	for who_plays in PairRun.players(run.state):
		Expeditions.recall(profile, who_plays)   # out on an expedition: they come home to play
	if bounties_on():   # fresh tracks of the monster you are after (src/progression/bounties.gd)
		Bounties.mark(profile, run)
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
	if LairRun.on(run.state):
		show_run()
		return
	run.offer_style = power_offer_style()
	run.set_girlfriend(girlfriend_on())
	run.set_power_dials(power_dials())   # run-level power dial levers follow the settings
	show_run()

# Ids a saved run needs that the loaded content does not have (for example from a disabled pack).
func missing_content(state):
	if LairRun.on(state):
		Lairs.install(db)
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
	for champ in [state.get("champion_id", ""), state.get("second_champion", "")]:
		if champ != "" and not db.champions.has(champ):
			out.append(champ)
	return out

# The same for a battle's set-up (a recorded battle whose content pack was switched off or deleted since).
func missing_in_battle(cfg) -> Array:
	var out = []
	for side in [cfg["player"], cfg["enemy"]]:
		if not side.has("cards") and not db.decks.has(side.get("deck", "")):
			out.append(str(side.get("deck", "")))
		for id in side.get("cards", []) + side.get("bottom", []):
			if not db.materialize(id):
				out.append(str(id))
		for id in side.get("powers", []):
			if db.ability_source(id) == null:
				out.append(str(id))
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
		run_history.add(RunStory.keep(RunRecap.history_entry(saved, db, int(Time.get_unix_time_from_system()),
			"" if str(saved.get("status", "")) in ["won", "lost"] else "abandoned"), saved, db))
	saves.delete_run(PROFILE)
	run = null
	show_menu()

var _run_clock_at = 0   # Time.get_ticks_msec() of the last save_run (run play time, RunRecords.tick)
func save_run():
	if run != null:
		var now = Time.get_ticks_msec()
		if _run_clock_at > 0:
			RunRecords.tick(run.state, now - _run_clock_at)
		_run_clock_at = now
		if Bounties.bank(profile, run.state):   # a clue found is yours at once, whatever happens to the run
			saves.save(PROFILE, profile)
		saves.save_run(PROFILE, run.state)

# Shows whatever the run is waiting for.
var _arrived = ""   # the run status (and stop) whose arrival sound has played
func show_run():
	message = ""
	if LairRun.on(run.state):   # your own lair: no road, no stops (src/ui/lair_ui.gd)
		screen = "adventure"
		if run.state["status"] == "combat":
			start_run_battle()
			return
		_apply_run_result()
		lair_ui().show_run()
		return
	run.offer_style = power_offer_style()
	run.set_girlfriend(girlfriend_on())
	run.set_power_dials(power_dials())   # run-level power dial levers follow the settings
	screen = "adventure"
	_arrival_sound()
	match run.state["status"]:
		"map":
			adventure_ui.show_map()
			BountyUI.over_map(self)   # a clue just found, or a new hunting tool to choose
			GoalUI.over_map(self)   # your champion's goals for this road, on its first page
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
	GoalUI.news(self)   # a personal goal reached in the battle just won: its gift
	feature_look(str(run.state["status"]))   # the first time something new is here (src/ui/feature_cards.gd)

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
		run.state["combat"]["power_dials"] = power_dials(PowerDials.tier_for(db, run.adventure()), _run_champion_level())
	if not run.state["combat"].has("power_fantasy"):
		run.state["combat"]["power_fantasy"] = power_fantasy()
	if not run.state["combat"].has("enemy_strength"):
		run.state["combat"]["enemy_strength"] = enemy_strength()
	if not run.state["combat"].has("girlfriend"):   # Girlfriend mode's Heart Shield, frozen the same way
		run.state["combat"]["girlfriend"] = girlfriend_on()
	if not run.state["combat"].has("bonds"):   # Deck Bonds, frozen the same way (never for a battle saved part-way before them)
		run.state["combat"]["bonds"] = bonds_on() and run.state["combat"].get("history", []).is_empty()
	if not run.state["combat"].has("heroics"):   # Ultimates and chains (src/engine/heroics.gd), frozen the same way
		run.state["combat"]["heroics"] = heroics_on() and not run.state.has("guided") and run.state["combat"].get("history", []).is_empty()
	if not run.state["combat"].has("team"):   # Team Ultimates (src/engine/team_ult.gd), frozen the same way
		run.state["combat"]["team"] = team_on() and run.state["combat"]["heroics"] and run.state["combat"].get("history", []).is_empty()
	if not run.state["combat"].has("plans"):   # a boss's plans (src/engine/enemy_plans.gd), frozen the same way
		run.state["combat"]["plans"] = plans_on() and not run.state.has("guided") and run.state["combat"].get("history", []).is_empty()
	if not run.state["combat"].has("last_stand"):   # a last stand (src/engine/last_stand.gd), once a run, frozen the same way
		run.state["combat"]["last_stand"] = last_stand_on() and run.can_last_stand() and run.state["combat"].get("history", []).is_empty()
	if not run.state["combat"].has("tide"):   # a comeback goal when you are badly behind (src/engine/turn_tide.gd), frozen the same way
		run.state["combat"]["tide"] = tide_on() and not run.state.has("guided") and run.state["combat"].get("history", []).is_empty()
	for id in ["heroics", "team", "plans"]:   # opened during a first run (src/progression/intro_features.gd): they stay
		if run.state["combat"][id]:
			IntroFeatures.keep_open(profile, progression.intro_wins(), "team_ults" if id == "team" else id)
	# Rules version (Combat.RULES): a battle saved part-way before versioning was played under rules 1.
	if not run.state["combat"].has("rules"):
		run.state["combat"]["rules"] = 1 if not run.state["combat"].get("history", []).is_empty() else Combat.RULES
	# The battle plays on the set-up and content it started with (src/save/battle_freeze.gd), so one saved half way
	# carries on after an update; while kept content differs from today's, db is the battle's own copy.
	leave_battle_db()
	var frozen = BattleFreeze.prepare(run, db)
	if frozen["db"] != db:
		live_db = db
		db = frozen["db"]
	var cfg = frozen["config"]
	if run.state["combat"]["history"].is_empty():
		cfg = BattleFreeze.keep(run, db, cfg)   # a new battle keeps what it starts with
	game = Combat.new(db, run.state["combat"]["seed"])
	game.setup(cfg)
	for action in run.state["combat"]["history"]:
		if not game.apply(action):
			push_warning("Saved battle could not be replayed; restarting it.")
			leave_battle_db()
			BattleFreeze.forget(run)
			run.record_combat([])
			cfg = BattleFreeze.keep(run, db, run.encounter_config())
			game = Combat.new(db, run.state["combat"]["seed"])
			game.setup(cfg)
			break
	BattleFreeze.keep(run, db, cfg)   # a battle saved half way before this keeps its content from now on
	BattleFx.Painted.worn = StarSets.worn(db, run.state)   # a spare star set's own battle effect
	ai = enemy_ai(cfg["enemy"])
	ai_token += 1
	if run.state.has("guided"):   # the guided adventure coaches its battles like lessons
		var lesson = Tutorial.guided_lesson(Tutorial.guided(), run.state["node"])
		if lesson != null:
			tutorial = Tutorial.new(lesson)
	battle_name = cfg["name"]
	battle_effect = str(cfg.get("node_effect", ""))
	battle_trial = str(cfg.get("trial", ""))
	battle_portent = str(cfg.get("portent", ""))
	battle_night = str(cfg.get("night", ""))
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

# Back to the real database once a battle that played on its own kept content is off the screen.
func leave_battle_db():
	BattleFx.Painted.worn = {}
	if live_db != null:
		db = live_db
		live_db = null

# The two sides of an adventure battle's VS intro: your champion with its region's picture, the enemy by the
# stop's name with the adventure's own painting (taken while the map is still the screen).
func _run_intro(cfg: Dictionary) -> Dictionary:
	var champ = db.base_of(str(run.state.get("champion", "")))
	var mine = {"name": str(db.cards.get(champ, {}).get("name", "You")), "cards": cfg["player"].get("cards", []),
		"champions": [champ] if db.cards.has(champ) else [], "label": str(run.adventure().get("name", ""))}
	if PairRun.on(run.state):   # two champions set out together, and both walk in
		var two = PairRun.champions(run.state)
		mine["name"] = PairSynergy.both(db, two)
		mine["champions"].append(str(db.champions[two[1]]["card"]))
	var foe_cards = cfg["enemy"]["cards"] if cfg["enemy"].has("cards") else db.deck_list(str(cfg["enemy"].get("deck", "")))
	var theirs = {"name": battle_name, "cards": foe_cards, "label": str(cfg.get("description", ""))}
	if run.current_node() != null:
		theirs["kind"] = "rival" if run.current_node().get("rival", false) else "risk" if run.current_node().has("risk") else "echo" if run.current_node().has("echo") else str(run.current_node().get("type", ""))   # a boss or elite comes in with painted smoke and sigils
	if backgrounds != null:
		theirs["picture"] = EncroachingDark.painting(run.state) if EncroachingDark.painting(run.state) != "" else str(backgrounds.pick(backdrop_context()).get("path", ""))
	var giant = str(cfg["enemy"].get("giant", {}).get("id", ""))
	if ArtFolder.find("giants", giant) != "":   # a giant fills its half by itself (src/adventure/giants.gd)
		theirs.merge({"picture": ArtFolder.find("giants", giant), "kind": "giant", "alone": true}, true)
	var beast = str(cfg.get("bounty", {}).get("monster", ""))   # a monster of the bounty board, the same way
	if ArtFolder.find("bounties", beast) != "":
		theirs.merge({"picture": ArtFolder.find("bounties", beast), "kind": "monster", "alone": true}, true)
	var out = {"sides": [mine, theirs]}
	var portent = db.ability_source(str(cfg.get("portent", ""))) if str(cfg.get("portent", "")) != "" else null
	if portent != null:   # a rule both sides play under (src/adventure/portents.gd), named under the VS diamond
		out["portent"] = {"name": str(portent.get("name", "")), "text": str(portent.get("text", "")).trim_prefix("Portent. ")}
	var dark = db.ability_source(str(cfg["night"])) if cfg.has("night") else null
	if dark != null:   # a battle at night (src/adventure/day_night.gd)
		out["night"] = {"name": str(dark["name"]), "text": str(dark["text"]).trim_prefix("Enemy effect. ")}
	if cfg.has("battlefield"):   # living ground (src/engine/battlefield.gd), named in the same place
		out["battlefield"] = {"name": str(cfg["battlefield"]["name"]), "text": str(cfg["battlefield"]["text"])}
	if cfg.has("mission"):   # another way to win it (src/adventure/missions.gd)
		out["mission"] = {"name": str(cfg["mission"].get("name", "")), "short": str(cfg["mission"].get("short", ""))}
	if cfg.has("monster"):   # a wild monster is on its way (src/engine/monster.gd)
		out["monster"] = {"name": str(cfg["monster"]["name"]), "text": "It attacks both sides. Whoever lands the last hit takes its power."}
	return out

func _on_battle_done():
	if run == null or run.state.get("status", "") != "combat":
		return   # already done (CONTINUE pressed while the run was about to go on by itself)
	if LairRun.on(run.state):
		var last = run.state["lair"]["heroes"]
		run.state["combat"]["how"] = LairRun.how(game, str(last.back()["how"]) if not last.is_empty() else "")
		run.state["combat"]["rounds"] = game.round_num
		run.finish_combat(game.winner, game.base_nexus(ME), game.players[ME]["persist"], 0)
		save_run()
		show_run()
		return
	var node_type = ""
	if run.current_node() != null:
		node_type = str(run.current_node().get("type", ""))
	var frozen = run.state.get("combat", {}).get("power_dials", {})
	var power = str(frozen.get("name", "")) if typeof(frozen) == TYPE_DICTIONARY else ""
	var told = RunRecap.battle_summary(game, ME, battle_name, node_type, power)
	if run.current_node() != null:   # the face the map showed for this stop, so the run's story shows the same foe
		var face = AdventureFeel.enemy_face(db, run.current_node())
		told["foe"] = db.base_of(face) if face != "" else told["foe"]
	if battle_night != "":
		told["night"] = true
	if battle_portent != "":
		told["portent"] = true
	if bool(run.state.get("combat", {}).get("bonds", false)) and not DeckBonds.bonus_powers(db, run.state["deck"]).is_empty():
		told["bond"] = true
	var beast = Bounties.of_enemy(run.current_node().get("enemy")) if run.current_node() != null else {}
	if not beast.is_empty():
		told["pic"] = "bounty:" + str(beast["id"])
	RunRecap.add_battle(run.state, told)
	TeamBook.add_battle(run.state, told)   # the book of Team Ultimates
	FeatureStats.add_battle(run.state, told)   # what the newer features' goals count
	var flawless = flawless_gold() if game.winner == ME and int(game.players[ME].get("nexus_lost", 0)) == 0 and not game.fled else 0
	if game.fled and typeof(run.state.get("combat")) == TYPE_DICTIONARY:
		run.state["combat"]["fled"] = true   # a golden foe that got away pays no golden reward (src/adventure/gilded.gd)
	if typeof(run.state.get("combat")) == TYPE_DICTIONARY:
		run.state["combat"]["rounds"] = game.round_num   # a long battle is a loud one on a heist (src/adventure/heist.gd)
	if game.mission.get("state", "") == "won" and typeof(run.state.get("combat")) == TYPE_DICTIONARY:
		run.state["combat"]["mission_gold"] = int(game.mission.get("gold", 0))   # src/adventure/missions.gd
		run.state["combat"]["mission_kind"] = str(game.mission["kind"])
	_screen_part().talk_part().remember_boss()   # it knows you the next time you meet
	GoalUI.after_win(self)   # the champion's personal goal (src/adventure/personal_goals.gd)
	run.finish_combat(game.winner, game.base_nexus(ME), game.players[ME]["persist"], flawless)
	var spoils = RelicForge.words(run.state.get("forge_drop", {}))   # a boss's materials (src/progression/relic_forge.gd)
	run.state.erase("forge_drop")
	if game.winner == ME and int(game.monster.get("by", -1)) == ME:   # a wild monster fell to you (src/engine/monster.gd)
		RunStory.note(run.state, "monster", {"name": str(game.monster["name"]), "power": str(db.powers.get(game.monster["power"], {}).get("name", ""))},
			"card:" + str(game.monster["card"]))
	save_run()
	show_run()
	if spoils != "" and toasts != null and feature_open("forge"):
		toasts.say("The boss drops %s." % spoils)

# Applies XP, relics and records once per finished run. The flag is saved with the run,
# so quitting on the results screen and coming back does not apply them twice.
func _apply_run_result():
	if run.state.get("applied", false):
		return
	if LairRun.on(run.state):
		if run.is_over():
			var got = Lairs.settle(profile, run.state)   # Dread, the record and the first win's reward
			for k in got["currencies"]:
				progression.gain("", k, got["currencies"][k])
			var lair = run.state["lair"]
			goals.record_event({"lair_heroes": int(lair["beaten"]), "lairs_held": 1 if run.state["status"] == "won" else 0,
				"heroes_corrupted": lair["heroes"].filter(func(h): return h.get("taken", false)).size()}, local_now())
			run.state["result"] = got
			run.state["applied"] = true
			saves.save(PROFILE, profile)
			save_run()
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
	var played = Lairs.unlocked_ids(profile)
	run.state["result"] = progression.apply_run(run.state)
	if bosses_on() and toasts != null:   # its boss can be played from now on
		for id in Lairs.unlocked_ids(profile):
			if not played.has(id):
				toasts.say("%s is yours to play: Champions, Bosses." % Lairs.boss(id)["name"])
	var settled = Grudges.settle(profile, run.state, local_now())   # a grudge beaten in this run (src/adventure/grudges.gd)
	if not settled.is_empty():
		run.state["result"]["grudge_settled"] = settled
	var goal = PersonalGoals.settle(profile, run.state)   # the first time this goal was reached with this champion
	if not goal.is_empty():
		for name in goal:
			progression.gain(run.state["champion_id"], name, goal[name])
		run.state["result"]["goal"] = goal
	var echo = Echoes.settle(profile, run.state, run.current_node())   # your old deck: beaten, or it beat you (src/adventure/echoes.gd)
	if not echo.is_empty():
		run.state["result"]["echo"] = echo
	if keeps_echoes() and not Echoes.record(profile, db, run.state, run.adventure(), local_now()).is_empty():
		run.state["result"]["echo_kept"] = true
	var hunted = Bounties.settle(profile, run.state, local_now())   # a monster slain, or a hunt lost (src/progression/bounties.gd)
	if not hunted.is_empty():
		run.state["result"]["bounty"] = hunted
	var duel = RoadRival.record(profile, run.state)   # who won against the rival on this road (src/adventure/road_rival.gd)
	if not duel.is_empty():
		run.state["result"]["rival"] = duel
	var grudge = Grudges.record(profile, db, run.state, local_now()) if grudges_on() else {}
	if not grudge.is_empty():
		run.state["result"]["grudge"] = Grudges.summary(grudge)
	if profile.has("dark"):
		dark_ui().after_run()   # the Encroaching Dark: this road's place, then the world map
	Expeditions.after_run(profile)   # everyone who is out comes nearer
	run.state["result"]["stone"] = Stronghold.after_run(profile, run.state, bool(db.adventures.get(run.state.get("adventure", ""), {}).get("nightmare", false)),
		bool(run.state["result"].get("dark", {}).get("freed", false)))
	var g = goals.record_run(run.state, run.state["result"].get("levels", []).size(), local_now())
	run.state["result"]["quests_done"] = g["quests_done"]
	run.state["result"]["quests_near"] = g["quests_near"]
	run.state["result"]["legend_levels"] = g["legend_levels"]
	run.state["result"]["legend_xp"] = g["legend_xp"]
	run.state["result"]["vault"] = vault().record(goals.run_stats(run.state, run.state["result"].get("levels", []).size()), local_now())
	if run.state.has("mode_id"):
		run.state["result"]["mode"] = modes.finish(run.state)
	run.state["applied"] = true
	if run_history != null:
		run_history.add(RunStory.keep(RunRecap.history_entry(run.state, db, int(Time.get_unix_time_from_system())), run.state, db))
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
	if run == null or run.state.has("guided") or run.state.has("lair"):
		return {}
	var s = run.state
	var champ = str(s.get("champion_id", ""))
	if not db.champions.has(champ):
		return {}
	var mode_id = str(s.get("mode_id", ""))
	if mode_id != "" and (not db.modes.has(mode_id) or db.modes[mode_id].get("kind", "") == "hunt"):
		return {}   # (a hunt starts from its poster)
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
	leave_battle_db()   # not a run battle: today's content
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
	battle_portent = ""
	battle_night = ""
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
	ai = enemy_ai(enc["enemy"])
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
	progression.pay_missed_level_currencies()
	if (owns_window() if ladder_live == null else bool(ladder_live)):
		progression.start_ladder()   # new profiles open regions and sets win by win (engagement round 12)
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
	BattleFx.Painted.finish_tasks()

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
# The newer features reach a new player one at a time (src/progression/intro_features.gd): every <feature>_on() below
# asks this too. Saves past the new-player ladder, the sandbox, tests and tools have them all.
func feature_open(id) -> bool:
	return profile == null or progression == null or IntroFeatures.is_open(profile, progression.intro_wins(), str(id), int(run.state.get("stats", {}).get("wins", 0)) if run != null else 0)

# What a feature does, told the first time it is in front of you (src/ui/feature_cards.gd, setting feature_cards). Asked
# for by show_run and by the pages of a feature; only the real game, or a test or tool that sets feature_cards_live.
var feature_cards_live = null
var _feature_cards = null
func feature_cards():
	if _feature_cards == null:
		_feature_cards = load("res://src/ui/feature_cards.gd").new(self)
	return _feature_cards

# The picture tour after an update (src/ui/whats_new.gd).
const Tours = preload("res://src/update/tours.gd")
var whats_new_live = null
var _whats_new = null
func whats_new():
	if _whats_new == null:
		_whats_new = load("res://src/ui/whats_new.gd").new(self)
	return _whats_new

func feature_look(page):
	if profile != null and (owns_window() if feature_cards_live == null else bool(feature_cards_live)) and bool(SettingsModel.value(profile.get("settings", {}), "feature_cards")):
		if is_inside_tree():
			feature_cards().look.call_deferred(page)
		else:
			feature_cards().look(page)

var seasons_live = null
func season_on() -> bool:
	if not (owns_window() if seasons_live == null else bool(seasons_live)):
		return false
	return profile != null and not profile.get("sandbox", false) and bool(SettingsModel.value(profile.get("settings", {}), "rule_seasons")) and feature_open("seasons")

# Story events (src/adventure/stories.gd): on unless turned off in Settings. Like rule seasons only the real game
# (or a test/tool that sets stories_live) gets them, so runs that tests, tools and sims start stay as they were.
var stories_live = null
# Map fog (src/adventure/map_fog.gd, setting map_fog): only the real game (or a test/tool that sets fog_live) draws
# it, so tools that press stops by name keep seeing the whole road.
var fog_live = null
# The unlock ladder (Progression.start_ladder) is decided at load only in the real game, or when a test/tool sets
# ladder_live, so test profiles keep the old unlock rules.
var ladder_live = null
func map_fog_on() -> bool:
	if not (owns_window() if fog_live == null else bool(fog_live)):
		return false
	return profile != null and bool(SettingsModel.value(profile.get("settings", {}), "map_fog"))

# Battles with a mission (src/adventure/missions.gd, setting "missions"), on for new runs the way Portents are.
var missions_live = null
func missions_on() -> bool:
	if not (owns_window() if missions_live == null else bool(missions_live)):
		return false
	return profile != null and bool(SettingsModel.value(profile.get("settings", {}), "missions")) and feature_open("missions")

# Portents (src/adventure/portents.gd, setting "portents"): like story events, only the real game (or a test/tool that
# sets portents_live) turns them on for a new run, so runs that tests, tools and sims start stay as they were.
var portents_live = null
func portents_on() -> bool:
	if not (owns_window() if portents_live == null else bool(portents_live)):
		return false
	return profile != null and bool(SettingsModel.value(profile.get("settings", {}), "portents")) and feature_open("portents")

# Living battlefields (src/adventure/living_ground.gd, setting "living_ground"): the same rule, for new runs.
var ground_live = null
func ground_on() -> bool:
	if not (owns_window() if ground_live == null else bool(ground_live)):
		return false
	return profile != null and bool(SettingsModel.value(profile.get("settings", {}), "living_ground")) and feature_open("ground")

# Day and night on the road (src/adventure/day_night.gd, setting "day_night"): the same rule, for new runs.
var night_live = null
func night_on() -> bool:
	if not (owns_window() if night_live == null else bool(night_live)):
		return false
	return profile != null and bool(SettingsModel.value(profile.get("settings", {}), "day_night")) and feature_open("day_night")

# One extra per battle (src/adventure/spotlight.gd): every new run of the real game (or of a test/tool that sets
# spotlight_live).
var spotlight_live = null
func spotlight_on() -> bool:
	return owns_window() if spotlight_live == null else bool(spotlight_live)

# Wild monsters (src/adventure/monsters.gd, setting "wild_monsters"): the same rule, for new runs.
var monsters_live = null
func monsters_on() -> bool:
	if not (owns_window() if monsters_live == null else bool(monsters_live)):
		return false
	return profile != null and bool(SettingsModel.value(profile.get("settings", {}), "wild_monsters")) and feature_open("monsters")

# Gilded cards and golden foes (setting "gilded", src/adventure/gilded.gd): like story events, only the real game
# (or a test/tool that sets gilded_live) turns them on, and never a run started from a shared run code.
var gilded_live = null
func gilded_on() -> bool:
	if not (owns_window() if gilded_live == null else bool(gilded_live)):
		return false
	return profile != null and bool(SettingsModel.value(profile.get("settings", {}), "gilded")) and feature_open("gilded")

# Treasure comes in a chest you crack open (drama/reward_chest.gd, setting battle_drama): only the real game, or a tool
# that sets chest_live, so tools and tests find the rewards at once.
var chest_live = null
func chest_on() -> bool:
	return BattleFx.Drama.on() and is_inside_tree() and effects_level() != "off" and (owns_window() if chest_live == null else bool(chest_live))

func stories_on() -> bool:
	if not (owns_window() if stories_live == null else bool(stories_live)):
		return false
	return profile != null and bool(SettingsModel.value(profile.get("settings", {}), "story_events"))

# The map Hunter (src/adventure/map_hunter.gd, setting map_hunter): the same rule, for new runs.
var hunt_live = null

func hunt_on() -> bool:
	if not (owns_window() if hunt_live == null else bool(hunt_live)):
		return false
	return profile != null and bool(SettingsModel.value(profile.get("settings", {}), "map_hunter")) and feature_open("hunter")

# Recruit your enemies (src/adventure/recruits.gd, setting recruit_elites): the same rule, for new runs. Nothing about it
# is rolled, so a run started from a shared code follows your own setting.
# Instant replay of a won battle's best moment (drama/instant_replay.gd): only the real game, or a tool that sets this.
var replay_live = null
var instant_replay = null   # the one playing now

func replay_on() -> bool:
	return is_inside_tree() and (owns_window() if replay_live == null else bool(replay_live)) and replay_mode() != "off"

func replay_mode() -> String:
	return str(SettingsModel.value(profile.get("settings", {}) if profile != null else {}, "instant_replay"))

func watch_moment():
	InstantReplay.start(self, Callable())

var recruits_live = null

func recruits_on() -> bool:
	if not (owns_window() if recruits_live == null else bool(recruits_live)):
		return false
	return profile != null and bool(SettingsModel.value(profile.get("settings", {}), "recruit_elites")) and feature_open("recruits")

# Risk it for more (src/adventure/risk_it.gd, setting risk_battles): the same rule, for new runs.
var risk_live = null

func risk_on() -> bool:
	if not (owns_window() if risk_live == null else bool(risk_live)):
		return false
	return profile != null and bool(SettingsModel.value(profile.get("settings", {}), "risk_battles")) and feature_open("risk")

# The Encroaching Dark (src/progression/encroaching_dark.gd, setting encroaching_dark): the same rule; it spreads, is fought
# and shows only while it is on. Its look, story and hooks are src/ui/dark_ui.gd.
var dark_live = null
var _dark_ui = null

func dark_on() -> bool:
	if not (owns_window() if dark_live == null else bool(dark_live)):
		return false
	return profile != null and not profile.get("sandbox", false) and bool(SettingsModel.value(profile.get("settings", {}), "encroaching_dark")) and feature_open("dark")

func dark_ui():
	if _dark_ui == null:
		_dark_ui = load("res://src/ui/dark_ui.gd").new(self)
	return _dark_ui

# Giant bosses (src/adventure/giants.gd, setting giant_bosses): the same rule, for new runs.
var giants_live = null

func giants_on() -> bool:
	if not (owns_window() if giants_live == null else bool(giants_live)):
		return false
	return profile != null and bool(SettingsModel.value(profile.get("settings", {}), "giant_bosses")) and feature_open("giants")

# A choice of final boss (src/adventure/boss_choice.gd, setting boss_choice): the same rule, for new runs.
var boss_choice_live = null

func boss_choice_on() -> bool:
	if not (owns_window() if boss_choice_live == null else bool(boss_choice_live)):
		return false
	return profile != null and bool(SettingsModel.value(profile.get("settings", {}), "boss_choice")) and feature_open("boss_choice")

# The road rival (src/adventure/road_rival.gd, setting road_rival): the same rule, for new runs.
var rival_live = null

func rival_on() -> bool:
	if not (owns_window() if rival_live == null else bool(rival_live)):
		return false
	return profile != null and bool(SettingsModel.value(profile.get("settings", {}), "road_rival")) and feature_open("rival")

# Deck Bonds (setting "deck_bonds", src/content/deck_bonds.gd): frozen per battle in start_run_battle. Like story
# events, only the real game (or a test/tool that sets bonds_live) turns them on, so tests and tools stay as they were.
var bonds_live = null
func bonds_on() -> bool:
	if not (owns_window() if bonds_live == null else bool(bonds_live)):
		return false
	return profile != null and bool(SettingsModel.value(profile.get("settings", {}), "deck_bonds")) and feature_open("bonds")

# Ultimates and chains (setting "heroics", src/engine/heroics.gd): like Deck Bonds, on in the real game or for a test or
# tool that sets heroics_live, and frozen per battle.
var heroics_live = null
func heroics_on() -> bool:
	if not (owns_window() if heroics_live == null else bool(heroics_live)):
		return false
	return profile != null and bool(SettingsModel.value(profile.get("settings", {}), "heroics")) and feature_open("heroics")

# Two champions combine for one move (setting "team_ultimates", src/engine/team_ult.gd): part of Ultimates, so off
# without them.
var team_live = null
func team_on() -> bool:
	if not (owns_window() if team_live == null else bool(team_live)):
		return false
	return heroics_on() and bool(SettingsModel.value(profile.get("settings", {}), "team_ultimates")) and feature_open("team_ults")

# A boss's plans (setting "enemy_plans", src/adventure/plans.gd): the same rule, frozen per battle.
var plans_live = null
func plans_on() -> bool:
	if not (owns_window() if plans_live == null else bool(plans_live)):
		return false
	return profile != null and bool(SettingsModel.value(profile.get("settings", {}), "enemy_plans")) and feature_open("plans")

# Turn the tide (setting "turn_tide", src/adventure/tides.gd): the same rule, frozen per battle.
var tide_live = null
func tide_on() -> bool:
	if not (owns_window() if tide_live == null else bool(tide_live)):
		return false
	return profile != null and bool(SettingsModel.value(profile.get("settings", {}), "turn_tide")) and feature_open("tide")

# Personal goals (setting "personal_goals", src/adventure/personal_goals.gd): your champion sets you one on every road.
# Like Ultimates, on in the real game or for a test or tool that sets personal_goals_live.
var personal_goals_live = null
func personal_goals_on() -> bool:
	if not (owns_window() if personal_goals_live == null else bool(personal_goals_live)):
		return false
	return profile != null and bool(SettingsModel.value(profile.get("settings", {}), "personal_goals")) and feature_open("personal_goals")

# The last stand (setting "last_stand", src/engine/last_stand.gd): once a run, the blow that would beat you gives you
# one final round instead. Like Ultimates, on in the real game or for a test or tool that sets last_stand_live, and
# frozen per battle.
var last_stand_live = null
func last_stand_on() -> bool:
	if not (owns_window() if last_stand_live == null else bool(last_stand_live)):
		return false
	return profile != null and bool(SettingsModel.value(profile.get("settings", {}), "last_stand"))

# Playing as the bosses you have beaten (src/adventure/lairs.gd, pages src/ui/lair_ui.gd).
var bosses_live = null

func bosses_on() -> bool:
	return (owns_window() if bosses_live == null else bool(bosses_live)) and profile != null and feature_open("play_as_bosses")

var _lair_ui = null
func lair_ui():
	if _lair_ui == null:
		_lair_ui = load("res://src/ui/lair_ui.gd").new(self)
	return _lair_ui

# A run in the lair of `boss` with its star set `set`, against siege `rank`.
func start_lair(boss: String, set: int, rank: int, seed_value = -1):
	if run_in_progress_stop():
		return
	if not Lairs.unlocked(profile, boss):
		message = Lairs.how_to_unlock(db, boss)
		lair_ui().show_boss(boss)
		return
	var rec = Lairs.record(profile, boss)
	Lairs.install(live_db if live_db != null else db)
	run = AdventureRun.new(db)
	LairRun.begin(run, boss, set, int(rec["stars"][set - 1]), mini(rank, int(rec["rank"])), seed_value if seed_value >= 0 else int(Time.get_unix_time_from_system()) & 0x7fffffff)
	save_run()
	show_run()

# Monster bounties (src/progression/bounties.gd, setting "monster_bounties"): the board and the tracks in new runs.
var bounties_live = null
func bounties_on() -> bool:
	if not (owns_window() if bounties_live == null else bool(bounties_live)):
		return false
	return profile != null and bool(SettingsModel.value(profile.get("settings", {}), "monster_bounties")) and feature_open("bounties")

# Grudge foes (src/adventure/grudges.gd, setting "grudge_foes"): the elite or boss that ended a run comes back in a
# later one. Like story events, only the real game (or a test/tool that sets grudges_live) records and places them.
var grudges_live = null
func grudges_on() -> bool:
	if not (owns_window() if grudges_live == null else bool(grudges_live)):
		return false
	return profile != null and not profile.get("sandbox", false) and bool(SettingsModel.value(profile.get("settings", {}), "grudge_foes")) and feature_open("grudges")

# Who turns up on the road that starts (src/adventure/road_extras.gd): of the grudge foe, the Echo, the rival and the
# Hunter, one or two come. The first two take their stops here; the ids of all who come are returned.
func _deal_extras() -> Array:
	if not pending_code.is_empty():   # a shared run has the sharer's chaser, and never meets your grudges or Echoes
		return ["rival", "hunter"].filter(func(id): return bool(pending_code.get(id, false)))
	if echoes_on():
		Echoes.from_history(profile, db, run_history.runs if run_history != null else [])
	var ready = []
	if grudges_on() and Grudges.ready(profile, run):
		ready.append("grudge")
	if echoes_on() and Echoes.ready(profile, run):
		ready.append("echo")
	if rival_on() and RoadExtras.chases(run, RoadRival.fits(run)):
		ready.append("rival")
	if hunt_on() and RoadExtras.chases(run, RoadExtras.MapHunter.fits(run)):
		ready.append("hunter")
	var came = RoadExtras.deal(run, ready, profile)
	RoadExtras.note(profile, came)
	if came.has("grudge"):
		Grudges.at_start(profile, run, func(id): return progression.owned(id) > 0)
	if came.has("echo"):
		Echoes.at_start(profile, run)
	return came

# Echoes (src/adventure/echoes.gd, setting "echoes"): decks you won with come back as elite foes. The real game (or a
# test/tool that sets echoes_live) keeps every winning deck, so some are waiting by the time a new player meets them.
var echoes_live = null
func echoes_on() -> bool:
	return keeps_echoes() and feature_open("echoes")

func keeps_echoes() -> bool:
	if not (owns_window() if echoes_live == null else bool(echoes_live)):
		return false
	return profile != null and not profile.get("sandbox", false) and bool(SettingsModel.value(profile.get("settings", {}), "echoes"))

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
	BattleFx.Haptics.on = bool(SettingsModel.value(settings, "vibrate")) and OS.has_feature("mobile")
	BattleFx.flashes = SettingsModel.value(settings, "flashes")
	KeywordFx.level = effects_level()
	CardWidget.lane_text = SettingsModel.value(settings, "lane_text")
	CardShine.level = SettingsModel.value(settings, "card_motion")
	CardWidget.art_cache_limit = CardWidget.PHONE_ART_CACHE if TouchInput.is_phone() else CardWidget.PC_ART_CACHE
	CardWidget.art_cache_mb = CardWidget.PHONE_ART_CACHE_MB if TouchInput.is_phone() else CardWidget.PC_ART_CACHE_MB
	UITheme.sheet_limit = UITheme.PHONE_FONT_SIZE_CACHE_LIMIT if TouchInput.is_phone() else UITheme.FONT_SIZE_CACHE_LIMIT
	BattleFx.Painted.cache_mb = BattleFx.Painted.PHONE_CACHE_MB if TouchInput.is_phone() else BattleFx.Painted.PC_CACHE_MB
	var painted = SettingsModel.value(settings, "painted_fx")
	BattleFx.Painted.quality = ("light" if TouchInput.is_phone() else "full") if painted == "auto" else painted
	if UITheme.reduced_motion and BattleFx.Painted.quality == "full":
		BattleFx.Painted.quality = "light"   # no bent-air rings or burning cards
	var drama = SettingsModel.value(settings, "battle_drama")
	BattleFx.Drama.level = ("light" if TouchInput.is_phone() else "full") if drama == "auto" else drama
	if UITheme.reduced_motion:
		BattleFx.Drama.level = "off"   # nothing hops, leans or shakes
	BattleFx.Camera.on = BattleFx.shake   # (both move the whole screen)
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

const WINDOW_FIT = "res://src/ui/window_fit.gd"
var _window = null
func _window_part():
	if _window == null:
		_window = load(WINDOW_FIT).new(self)
	return _window

var _window_size_applied = "-"   # the window size last applied ("-": none yet)
var edge_margins = [14, 14, 14, 14]   # the screen's margins now: left, top, right, bottom (tests read them)
var _edge_timer = null

func apply_edges():
	return _window_part().apply_edges()


# True when this is the game itself (its scene is the one the engine started), not a tool or a test that made
# the game inside its own window: those size their window themselves, so the full screen default and the
# screen-shape fit leave it alone.
func owns_window() -> bool:
	return is_inside_tree() and get_tree().current_scene == self

func window_mode(settings) -> String:
	return _window_part().window_mode(settings)

static func _asked_for_window() -> bool:
	var args = OS.get_cmdline_args()
	return args.has("--windowed") or args.has("-w") or args.has("--resolution")

func _apply_window(settings):
	return _window_part()._apply_window(settings)

# Fills the PC window whatever its shape (SettingsModel.desktop_fit): wide screens get a wider layout instead of
# black bars at the sides. Runs when the window changes size or mode; a battle is laid out again for the new width.
var layout_size = Vector2i(SettingsModel.LAYOUT_SIZE)   # the layout the window shows now (tests read it)
func fit_window_shape(window_size = null):
	return _window_part().fit_window_shape(window_size)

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
	return _window_part().fit_canvas()

func _set_upright(on):
	return _window_part()._set_upright(on)

# Android: turn the screen as Settings > Display "Screen" asks (sideways = landscape, upright = portrait, turn = with
# the phone). A PC window keeps its shape: with the phone layout a window taller than wide is upright.
var _orientation_applied = ""
# The making tools (studio, sandbox, packs) are dense PC layouts that cannot be read 600 wide: on a phone they turn
# the screen sideways while they show, whatever Settings > Display "Screen" says, and the setting comes back when
# they close (UI pass 5, 2026-12-11: the upright studio was drawn 1280 wide at a quarter of its size).
const SIDEWAYS_TOOLS = ["studio", "sandbox", "packs"]
func _apply_orientation(settings, phone_now):
	return _window_part()._apply_orientation(settings, phone_now)

func _redraw_turned():
	return _window_part()._redraw_turned()

# F11 or Alt+Enter: between full screen and a window (PC only). The choice is saved like the one in Settings.
static func is_fullscreen_key(event) -> bool:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return false
	var code = event.physical_keycode if event.keycode == KEY_NONE else event.keycode
	return (code == KEY_F11 and not event.alt_pressed) or (code in [KEY_ENTER, KEY_KP_ENTER] and event.alt_pressed)

func toggle_fullscreen():
	return _window_part().toggle_fullscreen()

func _input(event):
	if _board != null and _board.feed_handed(event):
		get_viewport().set_input_as_handled()   # a drag carried over from a held redraw (battle_board._hand_press_over)
	elif key_capture == "" and is_fullscreen_key(event):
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
	card_zoom.set_meta("screen", zoom_page())   # _clear_screen closes it when another screen opens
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
		"ultimate":
			if watching or not game.can_ultimate(ME):
				return ""
			_screen_part().use_ultimate()
		_:
			var i = int(action.trim_prefix("hand_")) - 1
			if watching or i < 0 or i >= game.players[ME]["hand"].size():
				return ""
			use_hand_card(i)   # a key plays, as a click does
	return action

# The file window already open, if any. The game opens one at a time: a second exclusive window is an engine error
# (the monkey found two through Packs and Settings > Saves).
func open_file_window() -> Variant:
	for c in get_children():
		if c is FileDialog and c.visible:
			return c
	return null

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
	attack_lanes = {}
	blocks = {}

# The end of a move: the card and unit you had picked are let go; your line-up goes too unless the move keeps it.
func _end_selection(keep_plan):
	var held = [attack_group, attack_lanes, blocks]
	_reset_selection()
	if keep_plan:
		attack_group = held[0]
		attack_lanes = held[1]
		blocks = held[2]

func _ai_must_act():
	if not ai_enabled or game.phase == "over" or game.error != "":
		return false
	if game.phase == "mulligan":
		return not game.players[FOE]["mulligan_done"]
	return game.priority == FOE

# The enemy's AI player. One raised above the player's own choice by a floor (power dial, enemy pressure) plays
# classic (AIPlayer.classic): the default road keeps its win rates, a chosen Normal or Hard plays the newer AI.
func enemy_ai(enemy_cfg):
	var level = ai_level(enemy_cfg)
	var bot = AIPlayer.new(enemy_cfg.get("personality", "midrange"), level, enemy_cfg.get("ai_weights", {}))
	bot.classic = level != str(enemy_cfg.get("ai_level", profile.get("settings", {}).get("ai_difficulty", PowerFantasy.DEFAULT_AI)))
	return bot

# How hard the AI plays: the battle's own "ai_level" if it sets one, else the player's setting.
func ai_level(enemy_cfg):
	var level = enemy_cfg.get("ai_level", profile.get("settings", {}).get("ai_difficulty", PowerFantasy.DEFAULT_AI))
	# Power dials (enemy rule ai_level): the Enemies dial's step sets the lowest AI level its battles play at.
	var floor_level = game.dial_rule(1, "ai_level") if game != null and not enemy_cfg.has("ai_level") else null
	var order = ["easy", "normal", "hard"]
	if floor_level != null and order.find(str(floor_level)) > order.find(str(level)):
		level = str(floor_level)
	# Enemy pressure (enemy rules 8): elites and bosses play at least their stop's floor (src/adventure/run_pressure.gd).
	return load("res://src/adventure/run_pressure.gd").level_with_floor(str(level), enemy_cfg)

# Watching enemy turns: in the running game the AI makes one move at a time with a pause between moves.
# Tests and the headless tools are not in the scene tree, so the AI acts at once there.
const ENEMY_PACES = {"instant": 0.0, "fast": 0.3, "normal": 0.6, "slow": 1.0}
var ai_busy = false
var ai_token = 0

# The next enemy move waits for this move's animations to finish (plus a beat to read them): each move rebuilds the
# battle screen, and that cut every animation still playing short (Thomas, 2.2: a full board's attack stopped half
# way, and plays went by too fast to follow at 1x). fx_end_ms: when the last planned animations end (ticks msec).
var fx_end_ms = 0
var fx_core_end_ms = 0   # when the move's main action ends (without its after-touches, BattleFx.TAIL_ANIMS)
const READ_BEAT = 0.35     # seconds after the animations before the enemy moves again (shorter at a higher battle speed)
const SmallMoments = preload("res://src/ui/small_moments.gd")   # after a move of small things only: its own shorter BEAT
const FX_WAIT_MAX = 6.0    # never wait longer than this for one move's animations

# Seconds until this move's animations have played out (0 outside the scene tree, so tests never wait).
func fx_left() -> float:
	if not is_inside_tree() or fx_end_ms <= 0 or effects_level() == "off":
		return 0.0
	var left = (fx_end_ms + BattleFx.lost_ms - Time.get_ticks_msec()) / 1000.0
	if left <= 0.05 and left > -LINGER_MAX and _fx_layer_busy():
		return LINGER   # a burst, number or mark outlives the plan's count: finish it fast rather than cut it
	return min(FX_WAIT_MAX, max(0.0, left))

# Effects still showing strongly after the plan's own end (2026-12-12, game feel: a Nexus hit's burst and number,
# buff and focus marks stayed 0.2-0.4 s past it in about a quarter of redraws (median 0.3 s), and the next move cut them at full
# strength). fx_left then reports LINGER, so a held move or the enemy fast-forwards them first (at most LINGER_MAX
# past the plan).
const LINGER = 0.3
const LINGER_MAX = 0.6
var fx_layer = null   # the newest battle effects layer (battle_screen._plan_fx)

func _fx_layer_busy() -> bool:
	if fx_layer == null or not is_instance_valid(fx_layer) or not fx_layer.is_inside_tree():
		return false
	for c in fx_layer.get_children():
		if c is CanvasItem and c.visible and c.modulate.a > 0.6 and not (c is CPUParticles2D and not c.emitting):
			return true
	return false

# How long before the enemy's (or a replay's) next move: its pace, or the animations still playing and a beat.
# The enemy reads the main action (core) and a beat; what is left of the after-touches then plays fast (_ai_step).
func enemy_wait() -> float:
	var left = fx_left()
	if left <= 0.0:
		return playback_delay()
	var core = min(left, max(0.0, (fx_core_end_ms + BattleFx.lost_ms - Time.get_ticks_msec()) / 1000.0))
	return max(playback_delay(), core + (READ_BEAT if SmallMoments.big(last_fx_plan) else SmallMoments.BEAT) / battle_speed())

func _paced():
	return is_inside_tree() and ai_enabled and not skip_pending and ENEMY_PACES.get(profile.get("settings", {}).get("enemy_pace", "normal"), 0.6) > 0.0

var ai_hurried = -1   # the token whose wait already fast-forwarded the board's after-touches

func _ai_step(token):
	if _ai_acted == token:
		return   # this move was already made (an early pass, _ai_pass); a newer step may be waiting: leave ai_busy
	ai_busy = false
	if token != ai_token or game == null or screen != "combat" or not _ai_must_act():
		return
	var left = fx_left()
	if left > 0.05 and ai_hurried != token and not watching and _ai_pass_token != token:
		# the last move's after-touches (mana, keyword pops, units sliding home) are still playing: they play out fast
		# first, so the enemy's move never cuts them (game feel, 2026-12-12)
		ai_hurried = token
		ai_busy = true
		BattleFx.set_hurry(HURRY)
		get_tree().create_timer(min(left / HURRY, HOLD_MAX / battle_speed()), true, false, true).timeout.connect(_ai_hurry_done.bind(token))
		return
	var action = ai.choose(game, FOE)
	_ai_acted = token
	if not _apply_with_sound(action):
		message = "AI produced an illegal action: " + str(action)
	elif not game.log_lines.is_empty():
		message = enemy_said(game.log_lines, FOE)
	_advance()

# When the enemy can do nothing but pass (no card it can play, no attack, no Signature Move, no choice to make), the
# pass shows nothing on the board, so it no longer waits the READ_BEAT after the last move's main action nor for the
# after-touches to play out fast (game feel round 17): at a round start where the enemy only passes, your turn came
# about 2.2 s after the banner at 1x, mid-round 1-1.5 s after its last move. It comes once the main action has been
# read (at least the enemy's pace). The AI still makes its choice when it moves, as before (choosing early moved its
# cost into the middle of the animations: a 115 ms frame on the first choice of a battle).
var _ai_pass_token = -1   # the token whose step is an early pass
var _ai_acted = -1        # the token whose move was made (its other timers find nothing to do)

func enemy_can_only_pass() -> bool:
	if game == null or game.priority != FOE or not game.choices.is_empty() or game.phase != "main":
		return false
	for i in range(game.players[FOE]["hand"].size()):
		if game.can_play(FOE, i) or game.needs_replace(FOE, i):
			return false
	return not game.can_attack(FOE) and not game.can_move(FOE) and not game.can_ultimate(FOE)

func _ai_early_pass(token):
	if not enemy_can_only_pass():
		return
	_ai_pass_token = token
	var core = max(0.0, (fx_core_end_ms + BattleFx.lost_ms - Time.get_ticks_msec()) / 1000.0)
	get_tree().create_timer(max(playback_delay(), core)).timeout.connect(_ai_pass.bind(token))

func _ai_pass(token):
	if token != ai_token or _ai_acted == token or ai_hurried == token:
		return
	_fx_cut()   # the after-touches left fade with the old page (battle_screen._drop_stale)
	_ai_step(token)

# The prompt's line after an enemy move: its last log line that tells something (round banners such as
# "--- Round 1 ---" read as a broken message under the dial; UI pass 2026-12-11).
static func enemy_said(lines, foe := 1) -> String:
	for i in range(lines.size() - 1, max(-1, lines.size() - 6), -1):
		var t = str(lines[i]).strip_edges()
		if t != "" and not t.begins_with("---") and not t.begins_with("Power:"):
			return said_line(t, foe)
	return ""

# A log line in words for the prompt: "P1: passed" reads "Enemy passed", "P1: played X" "Enemy played X" (UI pass 48:
# the prompt showed the raw "Enemy: P1: passed"); other lines keep "Enemy: " in front, the player's own "You: ".
const SAID_VERBS = ["passed", "played", "attacked", "declared", "discarded", "equipped", "chose", "casts", "makes", "ties",
	"takes", "hit", "landed", "tossed", "stole", "seized", "recruited", "put", "won"]

static func said_line(t: String, foe := 1) -> String:
	if t.length() > 4 and t[0] == "P" and t[2] == ":" and (t[1] == "0" or t[1] == "1"):
		var rest = t.substr(4).strip_edges()
		var who = "Enemy" if int(t[1]) == foe else "You"
		if SAID_VERBS.has(rest.get_slice(" ", 0)):
			return "%s %s" % [who, rest]
		return "%s: %s" % [who, rest]
	# living ground (src/engine/battlefield.gd) and a wild monster (src/engine/monster.gd) belong to neither side
	if (t.begins_with("The ") and " lane" in t) or " attacks both sides" in t or " joins the fight" in t:
		return t
	return "Enemy: " + t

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
	var won_now = false
	if game.phase == "over" and not recorded:
		recorded = true
		won_now = game.winner == ME and not watching
		won_run_battle = run != null and won_now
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
	_board_part().plan.tidy()
	_refresh()
	if ai_due:
		get_tree().create_timer(enemy_wait()).timeout.connect(_ai_step.bind(ai_token))
		_ai_early_pass(ai_token)
	if block_due:
		get_tree().create_timer(max(BLOCK_PAUSE / battle_speed(), fx_left())).timeout.connect(_after_block_pause.bind(game, block_pause_step))
	if answer_due:
		get_tree().create_timer(max(AnswerWindow.ANSWER_PAUSE / battle_speed(), fx_left() + READ_BEAT / battle_speed())).timeout.connect(_after_block_pause.bind(game, answer_pause_step))
	if won_run_battle:
		_queue_auto_continue()
	if won_now and (run == null or not auto_continue_on()) and InstantReplay.offered(self):
		get_tree().create_timer(auto_continue_delay()).timeout.connect(_replay_moment.bind(battle_serial))   # then back to the victory screen

func _replay_moment(serial):
	if serial == battle_serial and InstantReplay.wanted(self):
		watch_moment()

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
	var most = 3.0 if BattleFx.BossFall.in_plan(last_fx_plan) == null else 9.0   # (a final boss's fall is watched to its end)
	var fx = min(BattleFx.duration(last_fx_plan), most) if not last_fx_plan.is_empty() and effects_level() != "off" else 0.0
	return fx + WIN_PAUSE / battle_speed()

func _queue_auto_continue():
	if not is_inside_tree() or not auto_continue_on():
		return
	get_tree().create_timer(auto_continue_delay()).timeout.connect(_auto_continue.bind(battle_serial))

func _auto_continue(serial):
	if serial != battle_serial or screen != "combat" or run == null or game == null or game.phase != "over" or game.winner != ME:
		return
	if instant_replay != null:
		return   # you asked to watch the moment again: it comes back to the victory screen, whose CONTINUE goes on
	if InstantReplay.wanted(self) and InstantReplay.start(self, _on_battle_done):
		return   # the best moment once more, then on (any tap skips it)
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
# The run champion's level for the dials (PowerDials tier_ramp); -1 when the run has no profile champion.
func _run_champion_level() -> int:
	var champ = str(run.state.get("champion_id", "")) if run != null else ""
	return int(progression.level(champ)) if progression != null and db.champions.has(champ) else -1

# champion_level: the run champion's level, for tiers whose numbers grow in with it (PowerDials tier_ramp).
func power_dials(tier = "", champion_level = -1) -> Dictionary:
	return PowerDials.resolve(db, PowerDials.choice(db, profile.get("settings", {})), tier, champion_level)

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
	if not missing_in_battle(cfg).is_empty():
		message = "That battle uses cards that are not loaded. Turn their content pack on to watch it."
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
	var keeps = _board_part().plan.survives(action)
	if game.apply(action):
		message = ""
		_end_selection(keeps)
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
	_end_selection(true)   # taking back a spell keeps the attack you had lined up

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
	if game.stand_side == ME and game.stack.is_empty():   # ending a last stand is losing: never done for you
		return false
	if game.can_attack(ME):
		return false
	for a in game.legal_actions(ME):
		if a["type"] == "play" or a["type"] == "ultimate":   # a charged Ultimate is a move worth waiting for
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
	var played_id = str(game.players[int(action.get("player", 0))]["hand"][int(action["index"])]) if layer != "" else ""
	var ok = game.apply(action)
	if ok and sound != null:
		if name != "":
			sound.play(name)
		if layer != "":
			_landing_accent_now()
			if _lands_with(action, layer, played_id):
				landing_accent = {"card": played_id, "side": int(action.get("player", 0)), "name": layer}
			else:
				sound.play(layer)
	return ok

# A region's accent waits for its unit or landmark to land (land_sounds.gd): battle_screen._plan_fx sets it to the
# landing, or plays it at once when the card never lands. A champion's sting still answers the play itself.
var landing_accent = {}   # {"card", "side", "name"} from the play until its redraw

func _lands_with(action, layer, id) -> bool:
	return is_inside_tree() and effects_level() == "full" and layer.begins_with("theme:") and action.get("type", "") == "play" \
		and str(game.card(id).get("type", "unit")) in ["unit", "landmark"]

func _landing_accent_now():
	if not landing_accent.is_empty() and sound != null:
		sound.play(landing_accent["name"])
	landing_accent = {}

# The landing sounds of the cards that could be played next, made ahead (land_sounds.gd).
func _landing_sounds() -> Array:
	var out = []
	for p in [ME, 1 - ME]:
		for id in game.players[p]["hand"]:
			var c = game.card(id)
			if c.get("type", "unit") in ["unit", "landmark", "spell"]:
				var name = Sound.LandSounds.name_of(_screen_part()._region_of_card(id), _screen_part()._weight_of_card(id))
				if not out.has(name):
					out.append(name)
	return out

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
# The sounds of the latest battle redraw (_sounds_from_changes): battle_screen._plan_fx plays each one with the blow
# or change it belongs to (BattleSounds.timed), or at once when nothing is animated.
var redraw_sounds = []

func _sounds_from_changes():
	if sound == null or game == null:
		return
	redraw_sounds = []   # played by battle_screen._plan_fx when their blows land (BattleSounds.timed)
	for p in range(2):
		if last_nexus[p] >= 0 and game.players[p]["nexus"] < last_nexus[p]:
			redraw_sounds.append("nexus")
			break
	var alive = {}
	var hurt = false
	for p in range(2):
		for u in game.players[p]["board"]:
			alive[u["uid"]] = true
			if last_health.has(u["uid"]) and game.health_of(u) < last_health[u["uid"]]:
				hurt = true
	if hurt:
		redraw_sounds.append("hit")
	for uid in last_health:
		if not alive.has(uid):
			redraw_sounds.append("death")
			break
	if log_seen < 0 or log_seen > game.log_lines.size():
		log_seen = game.log_lines.size()
		over_sounded = game.phase == "over"
	for i in range(log_seen, game.log_lines.size()):
		if str(game.log_lines[i]).begins_with("Level up"):
			redraw_sounds.append("level_up")
			break
	log_seen = game.log_lines.size()
	if is_same(fx_game, game):
		var snap = BattleFx.snapshot(game)
		for e in game.fx.slice(fx_seen):
			# the champion's own level-up sting over the shared level-up sound
			if e is Dictionary and str(e.get("t", "")) == "level_up" and str(e.get("card", "")) != "":
				redraw_sounds.append("champ_up:" + str(CardDB.base_of(e["card"])))
				break
		for name in BattleSounds.moments(fx_before, snap, last_stack, game.stack.size(), game.fx.slice(fx_seen)):
			if name == "keyword":
				# a keyword gained sounds like that keyword
				var kw = BattleSounds.gained_keyword(fx_before, snap)
				name = "kw:" + kw if kw != "" else name
			redraw_sounds.append(name)
	if game.phase == "over" and not over_sounded:
		over_sounded = true
		# with music loaded, the victory and defeat stingers are the sound of the result
		if music_lib == null or not music_lib.has_music():
			sound.play("victory" if game.winner == ME else "defeat")

# A move made while the board still animates the last one waits for it (2026-12-12, game feel: at 1x about half of
# your moves cut the animations short, because every move redraws the battle). Meanwhile the board fast-forwards
# (HURRY x game time, BattleFx.set_hurry), so the wait is short: at most HOLD_MAX real seconds (shorter at a higher
# battle speed). The press answers at once (its click; a dropped card stays where it fell). Further moves during
# the wait are ignored. Outside the scene tree (tests) fx_left() is 0, so nothing waits.
const HOLD_MAX = 0.6
const HURRY = 3.0
# Your own move or pick fast-forwards harder (game feel round 16: at 3x a held move waited a median 0.37 s at 1x,
# 17 of 28 moves in the probe; at 4.5x about 0.24 s). A second press while a move waits plays the waiting move at
# once (it used to be ignored until the wait ended); the second press itself was aimed at the old board and is dropped.
const MOVE_HURRY = 4.5
var _move_serial = 0
var held_move = {}

func _hold_move(action) -> bool:
	if not held_move.is_empty():
		_play_held_move()   # impatient: the waiting move goes now (this press was aimed at the old board)
		return true
	var left = fx_left()
	if left <= 0.05 or game == null or game.phase == "over":
		return false
	_move_serial += 1
	held_move = {"action": action, "game": game, "step": game.history.size(), "serial": _move_serial}
	if str(action.get("type", "")) != "play":
		sfx("click")   # a played card answers by staying where it was dropped; buttons click
	BattleFx.set_hurry(MOVE_HURRY)
	get_tree().create_timer(min(left / MOVE_HURRY, HOLD_MAX / battle_speed()), true, false, true).timeout.connect(_play_held_move.bind(_move_serial))
	return true

# A tap that only changes what is picked (an attacker, a target, a card to aim) redraws the battle, and a redraw used
# to cut whatever was still animating. Now the board fast-forwards for a moment first (at most REFRESH_HOLD real
# seconds, shorter at a higher speed), then redraws; `then` runs after that redraw. Outside the tree: at once. The tap
# clicks at once (taps on cards and units made no sound before).
const REFRESH_HOLD = 0.3
var refresh_held = false
var _refresh_then = []

func tap_refresh(then = Callable(), sound = "click"):
	if sound != "":
		sfx(sound)   # the tap answers at once, also while the redraw waits
	if then.is_valid():
		_refresh_then.append(then)
	if refresh_held or not held_move.is_empty():
		return   # a redraw is already on its way (a held move redraws too)
	var left = fx_left()
	if left > 0.05 and game != null and game.phase != "over":
		refresh_held = true
		_hold_serial += 1
		BattleFx.set_hurry(MOVE_HURRY)
		get_tree().create_timer(min(left / MOVE_HURRY, REFRESH_HOLD / battle_speed()), true, false, true).timeout.connect(_held_refresh.bind(game, _hold_serial))
		return
	_refresh()
	_run_refresh_then()

# A second tap while a redraw waits for the board (game feel round 14: it was ignored for up to REFRESH_HOLD): the
# waiting redraw happens now, cutting what is left of the hurried animations, and the tap then acts on the fresh board.
var _hold_serial = 0
func flush_held_refresh():
	if refresh_held:
		_held_refresh(game, _hold_serial)

func _held_refresh(for_game, serial = -1):
	if not refresh_held or (serial != -1 and serial != _hold_serial):
		return   # already drawn by a second tap (flush_held_refresh)
	BattleFx.set_hurry(1.0)
	refresh_held = false
	if not is_same(for_game, game) or screen != "combat":
		_refresh_then.clear()
		return
	_fx_cut()   # what was left is fast-forwarded or cut by this redraw
	_refresh()
	_run_refresh_then()

# What was still to play is over now (fast-forwarded, or cut by a redraw), frozen frames included.
func _fx_cut():
	fx_end_ms = min(fx_end_ms, Time.get_ticks_msec())
	BattleFx.lost_ms = 0.0

func _run_refresh_then():
	var calls = _refresh_then
	_refresh_then = []
	for c in calls:
		if c.is_valid():
			c.call()

func _ai_hurry_done(token):
	BattleFx.set_hurry(1.0)
	if token != ai_token:
		return   # a Skip or a new battle took over
	_fx_cut()
	_ai_step(token)

func _play_held_move(serial = -1):
	if serial != -1 and serial != int(held_move.get("serial", -1)):
		return   # that move already went (a second press played it)
	BattleFx.set_hurry(1.0)
	var h = held_move
	held_move = {}
	if h.is_empty() or not is_same(h["game"], game) or game.history.size() != int(h["step"]) or screen != "combat" or watching:
		return   # the battle moved on (Skip, undo, left the battle)
	_fx_cut()   # the fast-forwarded animations are over
	_do(h["action"], true)
	_run_refresh_then()

func _do(action, held = false):
	if watching:
		return
	if not held and _hold_move(action):
		return
	if surge_off and action.get("type", "") == "play" and int(action.get("player", -1)) == ME:
		action = action.duplicate()
		action["surge"] = false   # Combat._play skips the extra Surge cost
	if bribe_off and action.get("type", "") == "play" and int(action.get("player", -1)) == ME:
		action = action.duplicate()
		action["bribe"] = false   # and the gold a Bribe costs
	redo_stack = []
	undo_mark = UndoGuard.mark(game, ME)
	play_origin = {}
	if action.get("type", "") == "play" and int(action.get("player", -1)) == ME:
		var hi = int(action.get("index", -1))
		if hi >= 0 and hi < hand_widgets.size() and is_instance_valid(hand_widgets[hi]) and hi < game.players[ME]["hand"].size():
			play_origin = {"card": game.players[ME]["hand"][hi], "rect": hand_widgets[hi].get_global_rect()}
	var keeps = _board_part().plan.survives(action)   # a buff leaves the attack you are lining up as it is (attack_plan.gd)
	if _apply_with_sound(action):
		message = ""
		_end_selection(keeps)
	else:
		message = "That action is not legal right now."
		selected_hand = -1
		picked_targets = []
	_advance()

# A sound effect from a screen (adventure stops, rewards, the shop).
func sfx(name, pitch := 1.0, db := 0.0):
	if sound != null:
		sound.play(name, pitch, db)

# The same, higher or lower (footsteps on the map, relics that click).
func sound_at(name, pitch: float):
	if sound != null:
		sound.play(name, pitch)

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
	fight_music.mix(music, _fight_mood())
	var req = music_request()
	music.set_shade(in_the_dark())
	if req["key"] == music.current_key or (not music.pending.is_empty() and music.pending["key"] == req["key"]):
		return
	music.request(req["key"], music_lib.track_for(req["ctx"]), req["wait"])

# How the fight stands, for its music (drama/battle_music.gd); "off" outside battles and with the setting off.
func _fight_mood() -> Dictionary:
	if screen != "combat" or game == null or instant_replay != null or not bool(SettingsModel.value(profile.get("settings", {}), "fight_music")):
		return fight_music.OFF
	var known = {}
	var lethal = _screen_part().lethal   # what the warnings on the heroes say, the music says too
	if lethal.on():
		known = {"win": not lethal.win().is_empty() or lethal.holds(), "sure": lethal.threat().get("level", "") == "sure"}
	return fight_music.mood(fight_music.read(game, ME, known))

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
	backdrop.set_night(battle_night != "" if screen == "combat" else (screen == "adventure" and run != null and DayNight.now(run)))
	var on = profile == null or profile.get("settings", {}).get("backgrounds", true)
	# the adventure choice shows the chosen leg's or adventure's own picture (src/ui/adventure_picker.gd)
	var own = backdrop_picture if screen == "choose_adventure" else ""
	if screen == "combat" and game != null:
		# PoC layout (2026-12-08): the battle table stands in the region's painting (backgrounds.json picks it for the
		# battle's region or adventure); with paintings off it stands in the night sky as before
		if background != null:
			background.set_mood("nebula")
		var giant = game.players[FOE].get("giant", {})   # a giant boss stands there itself (src/ui/giant_ui.gd)
		var its_art = ArtFolder.find("giants", giant["id"]) if not giant.is_empty() and not UITheme.upright else ""
		if its_art == "" and not UITheme.upright and not BountyUI.in_battle(self).is_empty():   # or the monster you hunt
			its_art = BountyUI.art(BountyUI.in_battle(self)["id"])
		backdrop.set_mood("giant" if its_art != "" else "battle")
		if its_art != "":
			backdrop.show_picture(its_art)
			return
		backdrop.show_picture(run_painting() if on else "", BATTLE_PAINTING_W)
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
	if PAGE_PAINTINGS.has(screen):   # a painting of its own, far darker than a place on the road
		if background != null:
			background.set_mood("page")   # (paintings off: the plain navy page)
		backdrop.set_mood("page")
		backdrop.show_picture(ArtFolder.find("backgrounds", PAGE_PAINTINGS[screen]) if on else "", BATTLE_PAINTING_W)
		return
	backdrop.show_picture((own if own != "" else run_painting()) if on else "")

# The painting behind the page or battle: a road the Dark holds shows its place as the Dark left it (art kind "dark").
func run_painting() -> String:
	if run != null and screen in ["combat", "adventure"]:
		var its = EncroachingDark.painting(run.state)
		if its != "":
			return its
	return str(backgrounds.pick(backdrop_context()).get("path", ""))

const BATTLE_PAINTING_W = 960   # the battle's painting is dimmed and mostly under the table: half size saves video memory
# The night sky stops drawing while an opaque painting covers it (Backdrop.behind / refresh_cover, every screen;
# Thomas, 2026-12-08: "performance is king").

# The painting behind each page that is not a place on the road (art/backgrounds).
const PAGE_PAINTINGS = {"cards": "starweald", "battles": "crimson_reach", "history": "crimson_reach", "sandbox": "iron_dominion",
	"studio": "gearhaven", "settings": "frostmere", "packs": "starweald", "tutorials": "thornwild", "credits": "saltspire",
	"codex": "hollowfen", "high_scores": "crown_of_ash", "cosmetics": "beyond_hikari_festival"}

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

# Whose land the battle stands in, as its painting has it: its adventure's region, else _battle_region(). Kept for the
# battle, because the cards it is read from come and go.
var _land = {}
func battle_land() -> String:
	if _land.get("battle", -1) != battle_serial:
		var adv = run.adventure() if run != null and run.state.get("status", "") == "combat" else {}
		var r = str(adv.get("region", ""))
		_land = {"battle": battle_serial, "region": backgrounds.region_key(r if r != "" else _battle_region()) if backgrounds != null else ""}
	return _land["region"]

# On a road the Dark holds (or looking at one on the world map) every tune sounds lower and far away.
func in_the_dark() -> bool:
	if screen in ["combat", "adventure"]:
		return run != null and run.state.get("status", "") != "won" and EncroachingDark.painting(run.state) != ""
	return screen == "world_map" and _dark_ui != null and _dark_ui.looking_at_dark()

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
		if game.phase == "over" or instant_replay != null:   # (the victory plays on through a replay)
			var slot = "victory" if game.winner == ME or instant_replay != null else "defeat"
			if slot == "victory" and instant_replay == null and Time.get_ticks_msec() < fall_until and music != null and music.current_key == "battle:%d" % battle_serial:
				return {"key": music.current_key, "ctx": {"slot": "boss", "adventure": adv}, "wait": false}   # the final boss is still coming down
			return {"key": "%s:%d" % [slot, battle_serial], "ctx": {"slot": slot, "adventure": adv}, "wait": false}
		var ctx = {"slot": "battle", "adventure": adv}
		if run != null and run.state.get("status", "") == "combat":
			var node = run.current_node()
			ctx["node"] = node
			ctx["slot"] = MusicLibrary.battle_slot(adv, node)
			if ctx["slot"] == "battle" and EncroachingDark.painting(run.state) != "":
				ctx["slot"] = "boss"   # the land's own boss music for every battle the Dark watches
			if girlfriend_on():   # softer music: the map's tune for battles (bosses keep theirs)
				ctx["slot"] = GirlfriendMode.soft_slot(ctx["slot"])
		else:
			ctx["encounter"] = battle_config
		if str(adv.get("region", "")) == "":
			ctx["region"] = _battle_region()   # region music outside adventures (MusicLibrary.track_for)
		if game.stand_side == ME and ctx["slot"] == "battle":   # a last stand is fought to the boss's music
			ctx["slot"] = "boss"
			return {"key": "stand:%d" % battle_serial, "ctx": ctx, "wait": false}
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
var _trimmed_for = ""   # the battle whose first draw trimmed the letter sheets (_clear_screen)
func font_trim_due() -> bool:
	var key = "combat:%d" % battle_serial if screen == "combat" else ""
	var due = key == "" or key != _trimmed_for
	_trimmed_for = key
	return due

# The page a full card view belongs to: the screen, and for the Collection's cards its tab (round 2: the library and
# the deckbuilder are both screen "cards", and a view opened in the library stayed over the deckbuilder).
func zoom_page() -> String:
	if screen == "cards" and cards_ui != null:
		return "cards:" + str(cards_ui.tab)
	return screen

func _clear_screen():
	if screen != "combat":
		leave_battle_db()
		BattleFx.Camera.rest()
	close_run_viewer()
	# the full card view belongs to the screen it was opened on: a new screen closes it (UX round 1: the upright
	# card library's card view stayed over every later page); the same screen's redraws (a battle's) keep it
	if card_zoom != null and is_instance_valid(card_zoom) and str(card_zoom.get_meta("screen", "")) != zoom_page():
		close_card_zoom()
	if profile != null:
		apply_cosmetics()   # an adventure shows its champion's own card back (looks per champion)
	set_mood("screen")
	_sync_shell()
	_queue_music()
	_queue_backdrop()
	screen_root.modulate.a = 1.0
	var leaving = []
	var fade_old = screen != _faded_screen and _crossfades()
	for child in screen_root.get_children():
		if child.is_queued_for_deletion():
			continue
		if fade_old:
			leaving.append(child)
		else:
			child.hide()
			child.queue_free()
	if not leaving.is_empty():
		_fade_out_page(leaving)
	# Letter sheets of sizes the old screens used (memory, ui_theme.gd). Not on a battle's own redraws: the battle
	# uses more sizes than the limit, so every move threw away every letter and the next frame drew them all again
	# (about 30 ms on a PC, the biggest part of each redraw's hitch; 2026-12-12 game feel round 12).
	if font_trim_due() and UITheme.trim_font_cache():
		# what stays while the page changes (the VS picture, the menu bar, notices, a page fading out) has drawn its
		# letters from the old sheets: without a new drawing they turn into white boxes (seen on the VS names, 2026-12-22)
		propagate_call("queue_redraw")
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
# On a move to another screen the old page fades out over the arriving one (game feel, 2026-12-12: it vanished at
# once and the new page rose from black); a redraw of the same screen (every battle move) frees it at once, as
# before. Only in the running game (crossfade_live: null = owns_window()), so tests and tools see what they did.
const LEAVE_TIME = 0.18
var crossfade_live = null

func _crossfades() -> bool:
	var live = owns_window() if crossfade_live == null else bool(crossfade_live)
	return live and is_inside_tree() and not UITheme.reduced_motion and effects_level() != "off"

# The navigation bar follows the screen: which place is open, and the room it takes from the page.
func _sync_shell():
	if shell == null:
		return
	var inset = Shell.inset(screen) if menus != null else [0, 0, 0, 0]
	if inset != shell_inset:
		shell_inset = inset
		apply_edges()
	shell.sync()

func _fade_in():
	_sync_shell()   # (a screen that names itself after it cleared the page)
	if toasts != null:
		if screen == "combat":
			toasts.clear()
		else:
			toasts.look_soon()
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

func _fade_out_page(old):
	var veil = Control.new()
	veil.name = "LeavingPage"
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED   # no taps or clicks reach the old page
	veil.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	veil.process_mode = Node.PROCESS_MODE_DISABLED   # no timers or animations: a picture of the old page
	add_child(veil)
	move_child(veil, screen_root.get_index() + 1)
	for n in old:
		var at = n.global_position if n is Control else Vector2.ZERO
		var sz = n.size if n is Control else Vector2.ZERO
		n.reparent(veil, false)
		if n is Control:
			n.global_position = at
			if n.anchor_left == n.anchor_right and n.anchor_top == n.anchor_bottom:
				n.size = sz   # a full-rect part keeps its size from its anchors (setting it warned)
	var t = create_tween()   # main's: the veil itself doesn't process
	t.tween_property(veil, "modulate:a", 0.0, LEAVE_TIME / max(0.25, BattleFx.speed)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t.tween_callback(veil.queue_free)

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
	if node is BaseButton:
		PressFeel.hook(node, self)   # every button dips when pressed and clicks if it made no sound of its own
	if node is CheckButton or node is CheckBox:
		if not node.toggled.is_connected(_on_switch_sound):
			node.toggled.connect(_on_switch_sound)
	elif node is OptionButton:
		if not node.pressed.is_connected(sfx.bind("open")):
			node.pressed.connect(sfx.bind("open"))
			node.item_selected.connect(func(_i): sfx("pick"))

func _on_switch_sound(_on):
	sfx("toggle")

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
var ult_widgets = [null, null]   # the Ultimate buttons (src/ui/ultimate_ui.gd)
var run_road = null               # the road on the run bar (RunBar): notices slide in over it
var battle_bar = null             # the row of buttons and chips over the table
var hero_widgets = [null, null]   # both heroes' paintings (hero_panel.gd)
var plan_widget = null             # the strip of a boss's plan (src/ui/plan_ui.gd) or of a comeback goal (tide_ui.gd), null without either
var mission_widget = null          # the mission's strip (src/ui/mission_ui.gd), null in a battle without one
var guard_widgets = [null, null]   # a boss's guard bar (src/ui/guard_ui.gd)
var monster_widget = null   # a wild monster's plate (src/ui/monster_ui.gd)
var giant_widgets = {}   # a giant boss's painting and plates (src/ui/giant_ui.gd)
var board_rows = [null, null]   # each side's back row (units not in the fight)
var lane_rows = [null, null]    # each side's attack lane, meeting at the centre line
var unit_drag = {}      # a board unit being dragged into or out of the lane: {uid, side, at, dragging, held: uid -> {w, grab}}; attack_plan.gd
var fx_before = {}      # BattleFx.snapshot at the previous render
var result_banner = null  # the VICTORY/DEFEAT words while a battle is over (the finishing blow holds them back)
var danger_edges = null   # the red heartbeat at the screen edges while your Nexus is low (BattleJuice.Danger)
var fx_seen = 0         # how much of game.fx the last render has shown
var table_node = null   # the battle table (battle_table.gd), which carries the fight's marks (drama/board_scars.gd)
var fight_music = BattleFx.FightMusic.new()   # the battle track follows the fight (drama/battle_music.gd)
var fx_game = null      # the battle fx_seen belongs to
var last_fx_plan = []   # the animation steps of the latest render (tests read it)
var aim = null          # AimLayer: targeting arrow and drag-to-play
var hand_widgets = []   # hand index -> CardWidget
var hand_holder = null
var target_widgets = {} # uid -> widget for every unit and landmark (arrow snapping, drops)
var _land_rects = {}     # uid -> where each landmark was drawn before the last redraw (flow_fx.gd)
var _mulligan_out = []   # [{card, rect}] the opening cards you swapped, for their flight back to the deck
var _mulligan_keep = []  # [{card, index, rect}] the opening cards you kept, for their glide into the hand
var enemy_hand_strip = null   # the enemy's fanned card backs (its draws fly there)
var play_origin = {}    # {"card", "rect"} of the card you just played, so it flies from your hand
var restored_hover = null  # a hand card lifted by _restore_hover after a rebuild
var mana_widgets = [null, null]
var deck_piles = [null, null]
var preview = {}        # CombatPreview.predict for the fight you are setting up (drawn by aim_layer.gd)

func _swap_screen_root() -> Control:
	return _screen_part()._swap_screen_root()

func _refresh():
	return _screen_part()._refresh()

func _build_upright(layout):
	return _screen_part()._build_upright(layout)

# The page's usable width. Kept here, not in battle_screen.gd: menus ask for it too, and forwarding it made the first
# menu compile the whole battle screen script (game feel 2026-12-18: ~0.36 s headless at start-up).
func _content_w():
	var least = 960.0 if UITheme.phone_battle else 1280.0   # the phone board is laid out 600 tall (at least 960 wide)
	if UITheme.upright:
		least = float(SettingsModel.PHONE_HEIGHT)   # the upright layout: 600 wide
	if UITheme.phone_pages and not UITheme.upright and is_inside_tree() and size.x >= 600.0:
		least = size.x   # a sideways phone page is 600 tall and as wide as its shape: 1067 at 16:9 (the 1280 floor ran pages 165 px off it)
	var w = size.x if is_inside_tree() and size.x >= least else least
	return w - edge_margins[0] - edge_margins[2] - shell_inset[0] - shell_inset[2]

func _table_w():
	return _screen_part()._table_w()

func _bar_button(parent, text, callback):
	return _screen_part()._bar_button(parent, text, callback)

func toggle_battle_menu():
	return _screen_part().toggle_battle_menu()

func battle_speed_label():
	return _screen_part().battle_speed_label()

func _surge_chip(bar) -> Variant:
	return _screen_part()._surge_chip(bar)

func _snare_chip(bar) -> Variant:
	return _screen_part()._snare_chip(bar)

func _edge_mark(size, left) -> Control:
	return _screen_part()._edge_mark(size, left)

func _edgeplay_matters() -> bool:
	return _screen_part()._edgeplay_matters()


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

# The top edge stays clear like a card table: the gear menu and Take back on the left (BattleMenu), the battle's
# name and its rule chips in the middle, Skip and the battle speed on the right.
var battle_menu_open = false
var stack_view = null   # StackView while spells wait to resolve
var stack_seen = 0       # spells on the stack at the last redraw (a new one flies in: StackView.arrive)
var battle_menu_game = null   # the battle the open menu belongs to (a new battle starts with it closed)

# The lessons, the guided adventure and the puzzles live in res://src/ui/tutorial_flow.gd (loaded on first use).
const TUTORIAL_FLOW = "res://src/ui/tutorial_flow.gd"
var _tutorial_flow = null
func _tutorial_part():
	if _tutorial_flow == null:
		_tutorial_flow = load(TUTORIAL_FLOW).new(self)
	return _tutorial_flow

# ---------- puzzles (src/content/puzzles.gd) ----------
# Battles > Puzzles: a set board per champion; win before this round ends.
func show_puzzles():
	menus.battles_tab = "puzzles"
	menus.show_battles()

func start_puzzle(id):
	return _tutorial_part().start_puzzle(id)

func next_puzzle() -> String:
	return _tutorial_part().next_puzzle()

func puzzle_hint() -> String:
	return _tutorial_part().puzzle_hint()

func _puzzle_chip(bar) -> Variant:
	return _tutorial_part()._puzzle_chip(bar)

func _on_puzzle_hint():
	return _tutorial_part()._on_puzzle_hint()

# The battle screen layout lives in res://src/ui/battle_screen.gd (loaded on first use); these forward to it.
const BATTLE_SCREEN = "res://src/ui/battle_screen.gd"
var _screen = null
func _screen_part():
	if _screen == null:
		_screen = load(BATTLE_SCREEN).new(self)
	return _screen

func _side_lift() -> int:
	return _screen_part()._side_lift()

func _spacer(box, h):
	return _screen_part()._spacer(box, h)

func side_name(side) -> String:
	return _screen_part().side_name(side)

func _plate_prestige(row, side):
	return _screen_part()._plate_prestige(row, side)

func _table_dims():
	return _screen_part()._table_dims()

func _build_table(box):
	return _screen_part()._build_table(box)

func _board_zone(box, side, height, back):
	return _screen_part()._board_zone(box, side, height, back)

static func fit_prompt(label, width, max_h = PROMPT_H) -> int:
	return load("res://src/ui/battle_screen.gd").fit_prompt(label, width, max_h)

func _deck_pile(box, side):
	return _screen_part()._deck_pile(box, side)

static func fit_parts(parts, font, size, width) -> String:
	return load("res://src/ui/battle_screen.gd").fit_parts(parts, font, size, width)

func _boss_setup():
	return _screen_part().talk_part()._boss_setup()

func _speech_bubble(overlay):
	return _screen_part().talk_part()._speech_bubble(overlay)

func _hero_speech(now):
	return _screen_part().talk_part()._hero_speech(now)

func _my_choice():
	return _screen_part()._my_choice()

func choice_layout(n: int, room: float) -> Dictionary:
	return _screen_part().choice_layout(n, room)

func _on_choose(i):
	return _screen_part()._on_choose(i)

func _record_board():
	return _screen_part()._record_board()

func toggle_board_history():
	return _screen_part().toggle_board_history()

func toggle_deck_view(tab = ""):
	return _screen_part().toggle_deck_view(tab)

func set_deck_view_tab(tab):
	return _screen_part().set_deck_view_tab(tab)

func _on_toggle_log():
	return _screen_part()._on_toggle_log()

func _show_inspect(text, w, info = {}):
	return _screen_part()._show_inspect(text, w, info)

func related_cards(info) -> Array:
	return _screen_part().related_cards(info)

func lifted_hand_rect(w) -> Rect2:
	return _screen_part().lifted_hand_rect(w)

func choice_card_rect(w) -> Rect2:
	return _screen_part().choice_card_rect(w)

func hand_inspect_text(text, id) -> String:
	return _screen_part().hand_inspect_text(text, id)

const PLATE_LIT = Color(0.45, 0.88, 0.95)   # the acting side's plate rim
const PLATE_FADE = 0.4
var plates_lit = [false, false]     # which plates were lit when the table was last drawn (to fade on a change)
var tokens_seen = [false, false]    # which sides held the attack token then (a new token pulses once)

# A side's name plate (PoC layout): a dark bronze-edged plate, the enemy's in the top left corner and yours in the
# bottom left, with the side's region crest, its name and Passed once it has passed. The plate of the side that is
# acting is lit. The attack token is the sword beside that side's mana on the right.

# The table has four bands, like a card table seen from above: the enemy's back row, the enemy's attack lane,
# your attack lane and your back row, with the two lanes meeting at the centre line. Units wait in the back
# rows; attackers and blockers step into the lanes and face each other there, one column per fight.
# The sizes are per layout (main._table_dims): the PC numbers below, and the phone board (UITheme.phone_battle), which
# lays the battle out on the 600 px phone canvas (letters, buttons, Nexus and dial a third bigger) with slimmer bands
# that keep the cards about as big on the screen as the PC table does.
var ENEMY_HAND_H = 30
var BACK_H = 141    # small cards wait here
var LANE_H = 147    # the wide full-art cards of the fight
var BAND_GAP = 6
var CENTRE_Y = ENEMY_HAND_H + BACK_H + BAND_GAP + LANE_H + 1   # the centre line, from the top of the table
var TABLE_H = CENTRE_Y + 1 + LANE_H + BAND_GAP + BACK_H
var TABLE_SEP = 4   # the gap between the table's bands (and the hand strip)
const PC_TABLE = {"enemy_hand": 30, "back": 141, "lane": 147, "gap": 6, "sep": 4,
		"board_card": Vector2(165, 121), "lane_card": Vector2(219, 135)}
# (UI pass 2026-12-11: units spend most of a battle in the back rows, so those got 12 px of the lanes' height; the
# table's total height is the same; UI pass 7 moved 13 px more: back-row cards a fifth bigger, lane cards a little
# smaller, as the lanes stand empty for most of a battle; 165 wide keeps the thumbnail picture at 1080p, 176 cost
# the redraw 1-2 ms)
const PHONE_TABLE = {"enemy_hand": 18, "back": 106, "lane": 104, "gap": 3, "sep": 0,
		"board_card": Vector2(126, 92), "lane_card": Vector2(156, 96)}
# The phone boards give their height to what is on them (phone_table.gd): with no fight on the empty lanes fold and the
# hand and back rows grow, in a fight an empty back row folds for the lanes.
const PhoneTable = preload("res://src/ui/phone_table.gd")
var lanes_folded = false
var BANDS = {}        # each band's height: foe_back, foe_lane, my_lane, my_back (main._table_dims)
var hand_scale = 1.0  # how much the phone's resting hand cards have grown
var hand_strip = 62.0   # the sideways phone's hand strip now
var left_extra = 0.0   # how much wider than LEFT_W (and TOOLS_W) what stands left of the battle's table is now
const PHONE_RING = 112.0     # the phone board's round button (132 on the PC table)
const PHONE_PROMPT_H = 58    # ...and three prompt lines under it instead of four

# A taller screen than 16:9 upright gives its spare height to the table (a shorter one, or a bigger Screen edge
# space, takes it from the table): lanes and back rows grow, and their cards
# with them (the bars, your hand and the dial keep their size). UPRIGHT_REST is the height of everything but the table.
const UPRIGHT_REST = 660.0
const UPRIGHT_GROW = {"lane": 64.0, "back": 72.0}   # the most each band grows (back rows hold units longest: UI pass 4)

var table_parts = {}   # the table's bands and centre line, for the framed table drawn under them (battle_table.gd)

# The right column has room for four lines of prompt above its buttons. A longer prompt (or bigger text from the
# settings) gets smaller letters instead of making the battle page taller than the screen: on the phone layout
# the page has 4 px to spare, and a five-line prompt pushed its bottom edge off the screen (0.40).
const PROMPT_H = 76

var prompt_label = null
var token_widgets = [null, null]   # each side's attack-token moon beside its mana

# One small line beside a deck pile: as many parts as fit the left column (PILE_TEXT_W), all of them in the tooltip.
const PILE_TEXT_W = LEFT_W - 52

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

var choice_rise = {}
const CHOICE_WAIT_MAX = 1.6   # the longest the choice waits for the move's animations

var tool_side = 0
var tool_card = ""

# Hovering a card in battle shows it enlarged, with a box for each of its keywords and the full details beside it.
const INSPECT_CARD = Vector2(250, 350)         # the card in the hover panel
const INSPECT_CARD_TOUCH = Vector2(296, 414)   # bigger with the touch layout

const INSPECT_RELATED = Vector2(132, 185)   # a card the hovered card makes, in the hover panel
const INSPECT_RELATED_MAX = 2   # the panel must stay inside the window under the card's keyword boxes

# ---------- tutorial (src/ui/tutorial_flow.gd) ----------
func start_guided_tutorial():
	return _tutorial_part().start_guided_tutorial()

func skip_guided_tutorial():
	return _tutorial_part().skip_guided_tutorial()

func guided_to_tour():
	return _tutorial_part().guided_to_tour()

func page_tours():
	if page_tour == null:
		page_tour = PageTour.new(self)
	return page_tour

func reset_tutorial():
	return _tutorial_part().reset_tutorial()

func start_tutorial(id):
	return _tutorial_part().start_tutorial(id)

func next_lesson_id():
	return _tutorial_part().next_lesson_id()

func on_tutorial_continue():
	return _tutorial_part().on_tutorial_continue()

func _tutorial_panel():
	return _tutorial_part()._tutorial_panel()

var ground_view = null   # living battlefields: the painted ground under the lanes (battlefield_view.gd)
var pass_ring_widget = null

func coach_target(point) -> Variant:
	return _tutorial_part().coach_target(point)

# The coach's ring around what it is talking about (src/ui/coach_ring.gd).
const CoachRing = preload("res://src/ui/coach_ring.gd")

# The VS intro (Realmsworn 2.0, src/ui/vs_intro.gd): two halves, a gold seam and the VS diamond, about five
# seconds (a click hurries it).
const VsIntro = preload("res://src/ui/vs_intro.gd")
func _hover_shot():
	return await _screen_part()._hover_shot()

func _all_card_widgets(node):
	return _screen_part()._all_card_widgets(node)

func _keyword_box(kw):
	return _screen_part()._keyword_box(kw)

func _item_box(e):
	return _screen_part()._item_box(e)

func _hide_inspect():
	return _screen_part()._hide_inspect()

func _float_number(parent, text, color):
	return _screen_part()._float_number(parent, text, color)

func _restore_hover():
	return _screen_part()._restore_hover()

func check_restored_hover():
	return _screen_part().check_restored_hover()

func _fx_keyword(kw) -> Dictionary:
	return _screen_part()._fx_keyword(kw)

func flawless_gold() -> int:
	return _screen_part().flawless_gold()

func _fx_card(card_id, card_size) -> Variant:
	return _screen_part()._fx_card(card_id, card_size)


var _fx_sides = {}   # card id -> side of the units that die in the step being played (which edge a ghost's stats sit on)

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
	if data.has("fused"):
		out["fused"] = data["fused"]   # a card fused at the camp (src/engine/fusion.gd): both pictures, split by a seam
		out["fused_file"] = db.fused_art(id)
	if data.has("items"):
		out["items"] = _item_marks(data["items"])
	if Gilded.is_gilded(id):
		out["gilded"] = true   # a gold-foil copy: drawn by src/ui/gilded_look.gd, not as an item icon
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
		if Gilded.ITEMS.has(str(iid)):
			continue   # the Gilded foil shows as the card's gold frame (info "gilded"), not as an item icon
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
	var out = {"id": u["card"], "name": data["name"], "kind": "champion" if game.is_champion(u) else "unit", "type": "unit",
		"power": game.power_of(u), "health": game.health_of(u), "base_power": data["power"], "base_health": data["health"],
		"damaged": u["damage"] > 0, "keywords": _unit_kw_names(u), "keyword_ids": game.keywords_of(u), "status": status, "text": data.get("text", ""),
		"art": data.get("art", {}), "art_file": db.art_file(u["card"]), "items": _item_marks(data.get("items", [])),
		"level": champion_level(u["card"]), "gilded": Gilded.is_gilded(u["card"]),
		"fused": data.get("fused", ""), "fused_file": db.fused_art(u["card"]), "rarity": str(data.get("rarity", "common")),
		"region": card_region(u["card"])}   # rarity and region choose its frame (card_frame.gd)
	var accent = FrameAccents.look_of(data)
	if accent != "":
		out["frame_accent"] = accent
	return out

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

func _defending():
	return _screen_part()._defending()

func _prompt():
	return _screen_part()._prompt()

func _primary():
	return _screen_part()._primary()

func note_feat(text, sub = ""):
	return _screen_part().note_feat(text, sub)

func result_actions() -> Array:
	return _screen_part().result_actions()

# Feats the last move's animations added to the result screen (DOUBLE KILL...), kept for its redraws.
var end_feats = []
var end_feats_for = -1   # the battle_serial they belong to

# The board, lanes, hand and battle input live in res://src/ui/battle_board.gd (loaded on first use); these forward to it.
const BATTLE_BOARD = "res://src/ui/battle_board.gd"
var _board = null
func _board_part():
	if _board == null:
		_board = load(BATTLE_BOARD).new(self)
	return _board

func _fill_board(row, side, pairs = []):
	return _board_part()._fill_board(row, side, pairs)

func link_spots(by, on, card_id = ""):
	return _board_part().link_spots(by, on, card_id)

func board_card_size(n):
	return _board_part().board_card_size(n)

func _tile_info(info, side, u = null, lane = false):
	return _board_part()._tile_info(info, side, u, lane)

func _unit_draggable(uid):
	return _board_part()._unit_draggable(uid)

func _show_drop_zone(uid):
	return _board_part()._show_drop_zone(uid)

func drop_zone_text(uid):
	return _board_part().drop_zone_text(uid)

func drop_unit_on(uid, into_lanes, foe, attacker):
	return _board_part().drop_unit_on(uid, into_lanes, foe, attacker)

func _unit_at(at, side):
	return _board_part()._unit_at(at, side)

func _attacker_at(at):
	return _board_part()._attacker_at(at)

func combat_pairs():
	return _board_part().combat_pairs()

func _keep_fight_lane():
	return _board_part()._keep_fight_lane()

func lane_card_size(n):
	return _board_part().lane_card_size(n)

func _fill_lane(row, side, pairs):
	return _board_part()._fill_lane(row, side, pairs)

func _card_widget(parent, info, mark, card_size, compact, callback, detail):
	return _board_part()._card_widget(parent, info, mark, card_size, compact, callback, detail)

func _hand_lift() -> float:
	return _board_part()._hand_lift()

func set_hand_peek(on):
	return _board_part().set_hand_peek(on)

func hand_turn_offset() -> float:
	return _board_part().hand_turn_offset()

func _extra_edge_height() -> int:
	return _board_part()._extra_edge_height()

func _fill_hand(box):
	return _board_part()._fill_hand(box)

func _is_target(uid):
	return _board_part()._is_target(uid)

func _in_combat(uid):
	return _board_part()._in_combat(uid)

func _unit_markers(u):
	return _board_part()._unit_markers(u)

func _unit_mark(u, side):
	return _board_part()._unit_mark(u, side)

func _can_assign_block(blocker_uid, attacker_uid):
	return _board_part()._can_assign_block(blocker_uid, attacker_uid)

func _can_block_any(u):
	return _board_part()._can_block_any(u)

func challenge_targets(attacker_uid):
	return _board_part().challenge_targets(attacker_uid)

func drag_plan(i):
	return _board_part().drag_plan(i)

func hand_top():
	return _board_part().hand_top()

func drop_zone():
	return _board_part().drop_zone()

func landing_place(i):
	return _board_part().landing_place(i)

func play_preview(index, target = -1):
	return _board_part().play_preview(index, target)

func aim_source():
	return _board_part().aim_source()

func _on_inspect(text):
	return _board_part()._on_inspect(text)

func _on_hand(i):
	return _board_part()._on_hand(i)

func hand_action(i) -> Dictionary:
	return _board_part().hand_action(i)

func use_hand_card(i):
	return _board_part().use_hand_card(i)

func refuse_card(i, sound = true):
	_board_part().refuse_card(i, sound)   # (it waits for a frame: nothing to hand back)

func _on_unit(uid, side):
	return _board_part()._on_unit(uid, side)

func _replacing():
	return _board_part()._replacing()

func _pick_target(uid):
	return _board_part()._pick_target(uid)

func _on_confirm_mulligan():
	return _board_part()._on_confirm_mulligan()

func _on_confirm_blocks():
	return _board_part()._on_confirm_blocks()

func _on_pass():
	return _board_part()._on_pass()

func _on_select_all():
	return _board_part()._on_select_all()

func _on_clear():
	return _board_part()._on_clear()

func _on_attack():
	return _board_part()._on_attack()

# Spots and Rugs (The Forgotten One): a mark waiting on an empty position of a back row, where the next unit lands.
# Hovering it (a tap or long-press on phones) explains it and threads it to the champion that lays the marks.
var spot_tiles = []   # [[SpotTile, side], ...] on the board now

# ---------- dragging units into the lane ----------
# Press one of your units and move it: while you can attack, drop it into the lanes to make it an attacker (or on an
# enemy to challenge it, for a Challenger) and drag an attacker back down to take it out again. While you block,
# drop it in the column of an enemy attacker (or on the attacker) to block it, and drag it back down to stop.
# Clicking still works as before; a drop is never also a click.
const UNIT_DRAG_START = 12.0

# How far into your back row (share of its height, from its top) a drop still counts as a drop into the lanes:
# on a phone the finger covers the card, so a unit that is mostly out of its row counts as moved up.
const DROP_SLACK = 0.35

# ---------- battle lanes ----------
# While a fight is declared (or you are lining up an attack or blocks) the units in it leave the back rows and face
# each other in the two lanes: each attacker in its side's lane, its blocker straight across the centre line (or an
# open place), one column per pair, so the columns of the two lanes line up.
var HAND_CARD = Vector2(134, 188)   # (main._table_dims) a resting hand card on the PC table; it grows with the table on a tall window
var BOARD_CARD = Vector2(165, 121)   # (main._table_dims) a landscape tile in a back row (astralab's board frame); the stat badges sit on its top or bottom edge
var LANE_CARD = Vector2(219, 135)    # (main._table_dims) the wide full-art card a unit becomes in the battle lane
const LANE_CARD_MIN_W = 104.0          # narrower than this (very many pairs) and the lane card shrinks as a whole
const LANE_GAP = 14

# A fight that has just been resolved stays in the lanes while its blows play out (fight_lane, set in _refresh),
# then the survivors go back to the back rows.
var fight_lane = []
var fight_lane_step = -1
var _last_fight = []

const HAND_REST_Y = 10.0   # top of a resting hand card inside the hand strip
const HAND_LIFT = 108.0    # how far a hovered hand card rises (far enough to show it whole)
const HAND_LIFT_TOUCH = 118.0   # the phone hand sits lower: its lifted card rises further, to show whole
const UPRIGHT_HAND_FOOT = 12.0   # below the whole hand card in the upright layout (room for it to sink)
const UPRIGHT_TURN_DOWN = 8.0
const UPRIGHT_HAND_LIFT = 24.0  # ...where a card under the finger only rises a little (it shows whole already)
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

# How much taller the top and bottom margins are than the Automatic edge space gives (Settings > Display "Screen
# edge space" Medium or Large, or a phone's own safe area): the battle page takes it out of the hand strip.
const HAND_STRIP_MIN = 40
const PHONE_HAND_CARD = Vector2(120, 168)       # the phone board's hand (on the 600 canvas: 160x224 on the PC scale)
const PHONE_MULLIGAN_CARD = Vector2(140, 196)
const PHONE_HAND_STRIP = 62

const CHALLENGE_HINT = "Pick who it challenges: drag a glowing enemy onto it, or tap that enemy. Tap your unit again to take it out."

# What a hand card would do if played now (on target uid, or -1 for none): CombatPreview.predict_play, cached
# per card and target until the battle changes. Drawn by aim_layer.gd while you aim or drag the card.
var _play_preview_key = ""
var _play_preview = {}
var _play_preview_game = null

# ---------- dev tools (screenshots, animation demos) ----------
# The scenarios live in src/dev/screen_scenarios.gd, loaded only when a tool asks for one.
var _scenarios = null
func _dev_scenarios():
	if _scenarios == null:
		_scenarios = load("res://src/dev/screen_scenarios.gd").new(self)
	return _scenarios

# Dev tool hook for tools/anim_frames.gd: the moves that the "fx_combat" scenario animates, one per call.
func fx_demo_step(n):
	return await _dev_scenarios().fx_demo_step(n)

# Dev tool hook for tools/screenshot.gd: puts the UI into a named state.
func screenshot_setup(scenario):
	return await _dev_scenarios().screenshot_setup(scenario)
