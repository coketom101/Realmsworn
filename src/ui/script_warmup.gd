extends Node
# Screens the player is about to open, compiled before the first tap (game feel 2026-12-18). Big screens are load()ed
# on first use to keep start-up short, so the first tap on Play, a champion, a mode or the first battle used to stop
# the game while their scripts compiled (0.1-0.36 s each on the cloud PC, several times that on a phone). A moment
# after the home menu is up, this loads them one by one on a worker thread (ResourceLoader threaded loading); a
# load() of a script that is still on its way waits for it, and one that is done comes straight from the cache. It
# keeps a reference to each script, so the cache holds on to them. Only in the running game (main.warmup_live: null =
# owns_window()), so tests and tools time screens the way they always did.
# Studio, sandbox and pack screens are left out: few players open them, and they are the biggest.

const PATHS = [
	"res://src/ui/world_map.gd",
	"res://src/ui/adventure_setup.gd",
	"res://src/ui/battle_screen.gd",
	"res://src/ui/battle_board.gd",
	"res://src/ui/modes_screen.gd",
	"res://src/ui/constellation_screen.gd",
	"res://src/ui/relics_tab.gd",
	"res://src/ui/menu_offers.gd",
	"res://src/ui/quests_screen.gd",
	"res://src/ui/stop_screens.gd",
	"res://src/ui/reward_screens.gd",
	"res://src/ui/settings_screen.gd",
	"res://src/ui/cards_screen.gd",
	"res://src/ui/cosmetics_screen.gd",
	"res://src/ui/pets_screen.gd",
	"res://src/ui/codex_screen.gd",
]
const START_AFTER = 0.8   # seconds after the menu first shows: its own first frames come first

var queue = []
var loading = ""
var kept = []          # the loaded scripts (the cache drops a resource nobody holds)
var wait = START_AFTER
var done = false
# Data the same screens build on their first visit, made after the scripts a slice per frame (each job is a Callable
# taking a budget in microseconds and returning true when finished; main._start_warmup adds them).
var jobs = []
const JOB_BUDGET_USEC = 3000

func _ready():
	queue = PATHS.duplicate()

func _process(delta):
	if wait > 0.0:
		wait -= delta
		return
	if loading != "":
		var st = ResourceLoader.load_threaded_get_status(loading)
		if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
		if st == ResourceLoader.THREAD_LOAD_LOADED:
			kept.append(ResourceLoader.load_threaded_get(loading))
		loading = ""
	while not queue.is_empty():
		var path = queue.pop_front()
		if ResourceLoader.has_cached(path):
			kept.append(load(path))   # already opened: just hold on to it
			continue
		if ResourceLoader.load_threaded_request(path, "", false) == OK:
			loading = path
			return
	if not jobs.is_empty():
		if jobs[0].call(JOB_BUDGET_USEC):
			jobs.pop_front()
		return
	done = true
	set_process(false)
