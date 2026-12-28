extends SceneTree
# Balance tool: runs whole adventures with the AI playing both sides.
# godot --headless --path . -s tools/simulate_adventure.gd -- [runs] [adventure_id] [level=N] [-v]
# level=N plays each champion with the start bonuses of champion level N (Nexus, gold, revives, rerolls; relic slots stay empty).
# Without level= a champion gets no level rewards at all; level=1 gives the level-1 ones (what a new player has).
# "stars" adds every constellation star of the champion's default constellation.
# set=2 or set=3 plays each champion with that spare star set, its deck changes included (src/progression/star_sets.gd).
# "starfires": per ability of a held star power, in how many battles it went off ("STARFIRE <power>:<ability> <battles>
# <battles held>"), to find stars whose trigger never comes.
# prestige=N / champ_tier=N / adv_tier=N: champion prestige tier (needs "stars") and prestige adventure tier.
# stars=N adds only the main stars 1..N of the active constellation (no bonus stars), to compare star levels (e.g. 5 vs 6).
# The packs that ship with the game (content/packs) are loaded too; "nopacks" leaves them out.
# power=heroic (or a level id such as base:power_mythic) plays at that Power Fantasy level (power_levels.json).
# enemy=weaker (or 0.85, much_weaker, printed) applies the enemy strength modifier; the default is as printed.
# Draft modes: the bot takes the suggested card (AdventureRun.draft_suggest); pick=first takes the first one offered.
# "team": Team Ultimates (needs heroics; in `live`); "teamlog": a line per battle with how often they came off.
# "guardlog": a line per boss battle with how often its guard broke (with heroics).
# "fuse": the bot fuses two cards at the camp where it would have trained (healer=train: at every camp).
# "heroics": Ultimates and chains on, as the game plays (heroics_nexus=, heroics_power= try the enemies' answer to them).
# "plans": bosses announce big moves (src/adventure/plans.gd, the game's default setting); plans_nexus=<percent> tries
# the enemies' answer to it (Plans.ANSWER); "planlog" prints a line per plan with how it ended and a line per boss battle.
# "tide": a comeback goal when you are badly behind (src/engine/turn_tide.gd, the game's default setting); tide_mana=,
# tide_draw=, tide_every= and tide_most= try its numbers; "tidelog" prints a line per battle that could have one and per goal.
# ascent=N plays at that Ascent level (its level curses, src/adventure/ascent.gd), with or without curses=.
# curses=a,b takes those curses (ids or the part after "curse_", e.g. curses=early_embers,stubborn_foes; "all" = every curse
# that fits together); duo=<champion> brings that partner (duo=next pairs each champion with the next one in id order).
# pair=<champion>, pair=next, pair=random, pair=best or pair=worst (by their synergy rating) brings a whole second champion at the same level (src/adventure/pair_run.gd),
# "pair" does so with the partner a mode or duo= names; pair_nexus= and pair_power= try what the enemies get for it.
# "pairlog" prints a line per run: "PAIR <champion> <partner> <synergy 0-10> <won> <battles won> <battles lost> <average share of your
# Nexus left after a battle, percent>" (is the synergy rating right? src/content/pair_synergy.gd).
# secrets: on the map the bot walks into a secret stop whenever one is open.
# only=a,b plays just those champions (ids or the part after the colon, e.g. only=champ_oren,champ_torment_king).
# relics=a,b equips those relics (ids or the part after "base:"); "signature" adds each champion's signature relic
# (its own fourth slot); "noloot" turns boss loot off.
# "rounds" prints how many rounds the battles took (wins only) per stop type, plus the enemy Nexus they started with,
# so fight length can be tuned (Thomas, 2026-12-06: fights of 2-5 minutes, about 4-7 rounds).
# enemy_ai=easy plays enemies without their own ai_level at that level (the game's default setting is easy; without
# it the sim uses normal, as before). shard=i/n plays only every n-th champion starting at i (1-based), so several
# Godot processes can split one sweep (tools/balance_sweep.py does that and adds the results up).
# "bonds" turns Deck Bonds on (the game's default setting); with "rounds" it prints the bond tiers runs ended with
# ("bond tier <bond> <tier> <runs>") and battles lost per stop type ("lost kind <type> <n>").
# "laststand" turns the last stand on (once a run, src/engine/last_stand.gd; the game's default setting): a line per
# last stand and "last stands N won M in R runs" at the end; might= and draw= try its numbers.
# "ground" turns living battlefields on (the game's default setting; src/adventure/living_ground.gd). ground_chance=100
# puts them in every battle, which shows their effect clearly; ground_nexus=, ground_power= try LivingGround.EASE.
# "night" turns day and night on (the game's default setting; src/adventure/day_night.gd). night_nexus= and
# night_power= try what a night battle adds to the enemy, night_foes= the percent of its stops with a night foe.
# "monsters" turns wild monsters on (the game's default setting; src/adventure/monsters.gd). monsters_chance=100 puts one in
# every battle and elite that has no other special rule. Prints "monster <id> met N won W player P
# enemy E": battles, battles won, slain by you, slain by the enemy.
# "spotlight" gives every battle one extra at most, as the game does (src/adventure/spotlight.gd).
# "bosses" has the choice of final boss (in "live"; the bot takes the road's own), "bosses=other" always takes the other
# one (src/adventure/boss_choice.gd).
# "short" plays normal adventures at their quick length (src/adventure/short_road.gd); short_nexus= and
# short_power= try what the enemies of a quick Nightmare get.
# "portents" turns Portents on (the game's default setting; src/adventure/portents.gd).
# "missions" turns battles with a mission on (the game's default setting; src/adventure/missions.gd); missions=hold|
# escort|ritual|gate|mix gives every normal and elite battle one (mix = by stop). With either, each of those battles
# prints "MISSION <kind or -> <stop type> <rounds> <won> <done|lost|open>" (tools/balance_sweep.py adds them up).
# grudge=elite|boss|home[:wins] puts a grudge foe (src/adventure/grudges.gd) on every map: an elite or the final boss of
# this road that ended `wins` runs before (default 1), holding an epic universal power for each win (at most two). It
# stands in for a normal battle, as on another road; home = the final boss itself carries the grudge. Its battles count
# as stop type "grudge" in the "rounds" and "lost kind" lines, so they compare with the normal elites and bosses.
# "echo" (or echo=sure, also beside "live") puts an Echo (src/adventure/echoes.gd) on every road that has a stop for it: a
# deck another bot run won with, out of tools/echo_decks.json; echo=off none with "live". Its battles
# count as stop type "echo". echo_nexus= and echo_power= try its Nexus and strength (percent of the elite's). echo_out=<file> adds the Echo of every run
# won to a file, one per line (tools/echo_decks.py builds echo_decks.json from those: after big card changes, not after each).
# "live" plays with everything the real game has on by default (LIVE: add a new feature there): Ultimates, Chains, Portents,
# the Hunter, giant bosses, recruited elites, card fusion, day and night, wild monsters, stories, gilded cards and golden foes ("gilded"
# alone turns just those on), Deck Bonds, and one or two of the rival, the Hunter, a grudge foe (an elite that won once) and an
# Echo as the game deals them (src/adventure/road_extras.gd). Use it for every
# "how hard is the game now" question (tools/balance_recheck.py); leave it out to compare one feature with none.
# "goals" takes the champion's steady personal goal on every road ("goals=feat" the feat; src/adventure/personal_goals.gd)
# and prints a PGOAL line per run. "goallog" prints what every won battle would have counted toward every kind of goal
# (GOAL lines; tools/personal_goals.py --log makes the goals' numbers from them).
# "spread" gives every champion its own run seeds (maps, foes and rolls differ per champion; see run_seed).
# route=safe|greedy|smart walks the map by stop type instead of at random (does the route matter?).
# "variety" prints per stop type how many battles were against an enemy (foe or enemy deck) already met earlier in the
# same run, and the enemy personalities met ("variety <type> battles N repeats R personalities {...}").
# rewards=skip skips every reward choice and rewards=last takes the last option offered (how much rewards matter);
# skipkind=card,champion,item,upgrade,power,relic,loot skips only those kinds.
# player_ai=passive: your side never plays, attacks or blocks (enemies must still win; tools/balance_loop.py).
# player_ai=<res:// script> / enemy_script=<res:// script>: that side's AI script (measure an AI change against a frozen
# copy of src/ai with the other side held still).
# "giants" turns giant bosses on (src/adventure/giants.gd, the game's default setting); giants=sure puts one on every
# fitting road. Their battles count as stop type "giant"; "giant <id> met N won W parts P" says how far each was broken.
# "hunter" puts the map Hunter (src/adventure/map_hunter.gd) on every road of 3 stars and harder; hunter=fight also turns on it at the first chance. Prints "hunter caught C early E escaped S" (runs
# it caught, runs that fought it early, runs it never caught), the stop count where it caught runs and losses to it.
# "risk" puts won rewards on the line (src/adventure/risk_it.gd) while the Nexus is at 60% or more, "risk=always" whenever
# it may; risk_nexus=N, risk_power=N, risk_gems=N try numbers, "risklog" prints a line for each. Prints "risks N won M in R runs".
# "recruit" takes every beaten elite's captain in place of its loot (src/adventure/recruits.gd); without it the choice is
# never offered. Prints "recruits N in M runs, on the board in B of C battles that had one".
# "rival" puts a road rival (src/adventure/road_rival.gd) on every road of 2 stars and more, with "hunter" too on half
# of them and the Hunter on the others. rival=all the same (also with "live"), rival=race also always goes to the stop the rival wants. The duel counts as stop type "rival".
# heist=<noise>,<wins>[,calm]: how the bot robs a heist mode (src/adventure/heist.gd): it lifts the piece of that noise
# (0 to 2, -1 = nothing), runs for it after that many wins (9 = never before the way out) and with "calm" lies low and
# bribes whenever it can. Default 1,9,calm. Prints "heist runs N out O clean C worth W alarm A" and battles by alarm stage.
# base:mode_hunt plays bounty hunts (src/progression/bounties.gd), another monster every run (bounty_only=<id>: just that
# one): tool=right (default) brings the tool it fears, tool=wrong a wrong one and the right one to the lair, tool=never
# only wrong ones; rank=N a monster slain N times before. Prints "bounty <id> met N won W lair L" (hunts, slain, lairs reached).
# With "rounds" too: "refills <stop type> battles N with W times T longest R", how often your deck ran dry and filled up again.
# "engage" prints, per stop type, how close battles came (your Nexus low point as a share of the start, battles that
# took you under half or a quarter, gross Nexus damage taken) and how many real choices you had (priority steps with
# two or more different cards to play); tools/engagement_check.py reads these lines.
# "rate" prints a line per run for tools/champion_ratings.py: "RATE <champion> <seed> <won> <battles won> <battles lost>
# <average share of your Nexus left after a battle, percent>", and at the end "DRY <champion> <battles lost by running out of cards>".
# "dark=0|1|2" plays the road as the Encroaching Dark holds it at Dusk, Night or Midnight (src/progression/encroaching_dark.gd;
# its curses change with the seed, or dark_curse=<power id> after it for just that one). "dawn=1|2" gives each champion the perk of its own land at that rank.
# "keep=1..5" plays with every room of the stronghold (src/progression/stronghold.gd) at that level; keep_nexus=,
# keep_power= try the enemies' answer to a finished one (AdventureRun.KEEP_ANSWER). stars_nexus=, stars_power= try their
# answer to the champion's star powers (AdventureRun.STARS_ANSWER), own_power= to a
# champion's own star set (OWN_SET_ANSWER), spare_power= to a spare one (SPARE_SET_ANSWER),
# goal_nexus= to the gift of a personal goal on Nightmares 9 and 10 (PersonalGoals.ANSWER).
const EncroachingDark = preload("res://src/progression/encroaching_dark.gd")
const CampFusion = preload("res://src/adventure/camp_fusion.gd")
const CardDB = preload("res://src/engine/card_db.gd")
const Combat = preload("res://src/engine/combat.gd")
const AIPlayer = preload("res://src/ai/ai_player.gd")
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const SmallLands = preload("res://src/engine/small_lands.gd")
const Progression = preload("res://src/progression/progression.gd")
const SaveSystem = preload("res://src/save/save_system.gd")
const Modes = preload("res://src/adventure/modes.gd")
const TreasureLevels = preload("res://src/progression/treasure_levels.gd")
const RunExtras = preload("res://src/adventure/run_extras.gd")
const DeckBonds = preload("res://src/content/deck_bonds.gd")
const Ascent = preload("res://src/adventure/ascent.gd")
const Grudges = preload("res://src/adventure/grudges.gd")
const Echoes = preload("res://src/adventure/echoes.gd")
const Bounties = preload("res://src/progression/bounties.gd")
const Recruits = preload("res://src/adventure/recruits.gd")
const RiskIt = preload("res://src/adventure/risk_it.gd")
const RunPressure = preload("res://src/adventure/run_pressure.gd")
const Heroics = preload("res://src/engine/heroics.gd")
const MapHunter = preload("res://src/adventure/map_hunter.gd")
const Giants = preload("res://src/adventure/giants.gd")
const Plans = preload("res://src/adventure/plans.gd")
const TeamUlt = preload("res://src/engine/team_ult.gd")
const BossChoice = preload("res://src/adventure/boss_choice.gd")
const RoadRival = preload("res://src/adventure/road_rival.gd")
const RoadExtras = preload("res://src/adventure/road_extras.gd")
const LivingGround = preload("res://src/adventure/living_ground.gd")
const Monsters = preload("res://src/adventure/monsters.gd")
const DayNight = preload("res://src/adventure/day_night.gd")

func _go_dark(run, level, run_seed):
	var pool = EncroachingDark.data()["curses"]
	var at = int(run_seed) % pool.size()
	var age = level * EncroachingDark.num("deepen_every")
	var profile = {"dark": {"chapter": 1, "runs": 1, "rest": 0, "held": {"frostmere": {"wins": 0, "age": age, "curses": [pool[at], pool[(at + 3) % pool.size()]]}}}}
	run.state["dark"] = EncroachingDark.terms(run.db, profile, "frostmere")

func _add_dawn(run, rank):
	var freed = {}
	for p in EncroachingDark.all_places():
		freed[p["id"]] = {"times": rank, "rank": rank, "until": 0}
	run.state["lasting"] = EncroachingDark.perks_of(run.db, {"dark": {"freed": freed}}, [str(run.state.get("champion_id", ""))])

const StarSets = preload("res://src/progression/star_sets.gd")
const PairRun = preload("res://src/adventure/pair_run.gd")
const PairSynergy = preload("res://src/content/pair_synergy.gd")
const PersonalGoals = preload("res://src/adventure/personal_goals.gd")
const Heist = preload("res://src/adventure/heist.gd")

# heist=<noise>,<wins>[,calm] (see the header): {"noise", "wins", "calm"}
static func _heist_plan(args) -> Dictionary:
	for a in args:
		if a.begins_with("heist="):
			var p = a.substr(6).split(",")
			return {"noise": int(p[0]), "wins": int(p[1]) if p.size() > 1 else 9, "calm": p.size() > 2}
	return {"noise": 1, "wins": 9, "calm": true}

# What "live" stands for (the grudge foe is added per run, _add_grudge).
const LIVE = ["heroics", "team", "portents", "rival", "hunter", "stories", "gilded", "ground", "bonds", "giants", "recruit", "fuse", "laststand", "missions", "night", "monsters", "echo", "spotlight", "plans", "tide", "risk", "bosses", "goals"]

func _initialize():
	var args = OS.get_cmdline_user_args()
	if args.has("live"):
		for f in LIVE:
			if not args.has(f) and not args.has("no_" + f):   # "live no_portents": everything but Portents
				args.append(f)
	for a in args:   # "risk" numbers to try
		if a.begins_with("risk_gems="):
			RiskIt.GEMS = int(a.get_slice("=", 1))
		for k in ["nexus", "power"]:
			if a.begins_with("risk_%s=" % k):
				for row in RiskIt.HARDER:
					RiskIt.HARDER[row][k] = int(a.get_slice("=", 1))
	var runs = int(args[0]) if args.size() > 0 else 20
	var db = CardDB.new()
	db.load_pack("res://content/base")
	if not args.has("nopacks"):
		for p in load("res://src/packs/pack_manager.gd").new("user://sim_no_user_packs", "res://content/packs").load_into(db):
			print("pack problem: ", p)
	var verbose = args.has("-v")
	var power = ""
	for a in args:
		if a.begins_with("power="):
			power = a.substr(6)
			if not power.contains(":"):
				power = "base:power_" + power
			if not db.power_levels.has(power):
				printerr("Unknown Power Fantasy level: " + power)
				quit(1)
				return
	# enemy=0.85 (or much_weaker/weaker/printed) plays with that enemy strength modifier (settings "enemy_strength").
	var enemy_strength = 1.0
	for a in args:
		if a.begins_with("enemy="):
			var ev = a.substr(6)
			enemy_strength = float(ev) if ev.is_valid_float() else load("res://src/engine/power_fantasy.gd").enemy_strength(ev)
	# dials=balanced (or power_fantasy, heroic, mythic, a preset id) plays with those power dials (power_dials.gd);
	# dial_<name>=<step> moves one dial on top (e.g. dials=balanced dial_stars=power_fantasy dial_enemies=hard).
	var dials = {}
	var PowerDials = load("res://src/engine/power_dials.gd")
	for a in args:
		if a.begins_with("dials="):
			var pid = a.substr(6)
			if not pid.contains(":"):
				pid = "base:preset_" + pid
			if not db.power_dials.has(pid):
				printerr("Unknown power dial preset: " + pid)
				quit(1)
				return
			var st = {"power_preset": pid}
			for b in args:
				if b.begins_with("dial_") and b.contains("="):
					st = PowerDials.set_dial(db, st, "base:" + b.get_slice("=", 0), b.get_slice("=", 1))
			var adv_for_tier = args[1] if args.size() > 1 and args[1].contains(":") else db.adventures.keys()[0]
			# tier_<key>=<n> sets a difficulty-tier number for this adventure's tier (PowerDials.TIER_INFO keys,
			# e.g. tier_enemy_nexus=1.4 tier_player_gems=1), as the DIFFICULTY TIERS panel does.
			var my_tier = PowerDials.tier_for(db, db.adventures.get(adv_for_tier, {}))
			for b in args:
				if b.begins_with("tier_") and b.contains("=") and my_tier != "":
					st = PowerDials.set_tier_number(st, my_tier, b.get_slice("=", 0).substr(5), float(b.get_slice("=", 1)))
			# the adventure's difficulty tier, as main.power_dials(tier) does in the game
			var sim_level = 1
			for b in args:
				if b.begins_with("level="):
					sim_level = int(b.substr(6))
			dials = PowerDials.resolve(db, PowerDials.choice(db, st), PowerDials.tier_for(db, db.adventures.get(adv_for_tier, {})), sim_level)
			print("power dials: %s (%s)" % [dials.get("name", ""), PowerDials.describe(db, dials.get("steps", {}))])
	var adv_id = args[1] if args.size() > 1 and args[1].contains(":") else db.adventures.keys()[0]
	var level = 1
	for a in args:
		if a.begins_with("level="):
			level = int(a.substr(6))
	var profile = SaveSystem.new().new_profile("sim")
	profile["settings"]["all_stars"] = args.has("stars")
	var star_cap = -1
	var star_fires = {}
	for a in args:
		if a.begins_with("stars="):
			star_cap = int(a.substr(6))
	# prestige=N plays tier N (1 Bronze .. 4 Diamond) champions (with "stars": every star at that tier) in tier N
	# prestige adventures; champ_tier=N / adv_tier=N set one side alone (e.g. a fresh prestige: champ_tier=2 adv_tier=3).
	var champ_tier = 0
	var adv_tier = 0
	for a in args:
		if a.begins_with("prestige="):
			champ_tier = int(a.substr(9))
			adv_tier = champ_tier
	for a in args:
		if a.begins_with("champ_tier="):
			champ_tier = int(a.substr(11))
		if a.begins_with("adv_tier="):
			adv_tier = int(a.substr(9))
	profile["settings"]["prestige_test_tier"] = champ_tier
	var prog = Progression.new(db, profile)
	# ai=hard plays the player's side with the look-ahead AI.
	var player_level = "normal"
	for a in args:
		if a.begins_with("ai="):
			player_level = a.substr(3)
	# A mode id (base:mode_random, base:mode_endless, ...) plays a generated map per run.
	var mode_id = adv_id if db.modes.has(adv_id) else ""
	var modes = Modes.new(db, profile)
	var floors = 0
	var champs = db.champions.keys() if mode_id != "" else db.adventure_champions(db.adventures[adv_id])
	for a in args:
		if a.begins_with("only="):
			var wanted = a.substr(5).split(",")
			champs = champs.filter(func(id): return wanted.has(id) or wanted.has(id.get_slice(":", 1)))
	for a in args:
		if a.begins_with("shard="):
			var part = int(a.substr(6).get_slice("/", 0)) - 1
			var parts = max(1, int(a.substr(6).get_slice("/", 1)))
			var kept = []
			for i in range(champs.size()):
				if i % parts == part:
					kept.append(champs[i])
			champs = kept
	# threat=start:1,per:3,max:1.5,stats:1,effects:0.6,gems:3 and nexus_mult=encounter:2,elite:2,boss:2.1 try other enemy
	# numbers for this adventure (scaling=per_power:12,max:200 sets the Nexus growth) (written into its enemy_scaling, as an adventure could set them) without editing code.
	for a in args:
		if a.begins_with("scaling=") and db.adventures.has(adv_id):
			var sc0 = db.adventures[adv_id].get("enemy_scaling", {}).duplicate(true)
			for pair in a.get_slice("=", 1).split(","):
				sc0[pair.get_slice(":", 0)] = float(pair.get_slice(":", 1))
			db.adventures[adv_id]["enemy_scaling"] = sc0
		if (a.begins_with("threat=") or a.begins_with("nexus_mult=")) and db.adventures.has(adv_id):
			var sc = db.adventures[adv_id].get("enemy_scaling", {}).duplicate(true)
			var key = "threat" if a.begins_with("threat=") else "nexus"
			var block = sc.get(key, {})
			for pair in a.get_slice("=", 1).split(","):
				block[pair.get_slice(":", 0)] = float(pair.get_slice(":", 1))
			sc[key] = block
			db.adventures[adv_id]["enemy_scaling"] = sc
	# player_ai=<script> / enemy_script=<script>: play that side with another AI script (a frozen copy of src/ai, say), so an
	# enemy AI change can be measured with the player bot held still.
	var player_script = AIPlayer
	var enemy_script = AIPlayer
	for a in args:
		if a.begins_with("player_ai=res://"):
			player_script = load(a.substr(10))
		elif a.begins_with("enemy_script=res://"):
			enemy_script = load(a.substr(13))
	var variety = {}   # "variety": stop type -> [battles, battles against an enemy already met this run, {personality: n}]
	var enemy_ai = ""
	var route = ""   # route=safe|greedy|smart: how the bot walks the map (default: a random open stop)
	for a in args:
		if a.begins_with("enemy_ai="):
			enemy_ai = a.substr(9)
		if a.begins_with("route="):
			route = a.substr(6)
	var round_stats = {}
	var engage = {}   # "engage": stop type -> {n, low, under50, under25, hit, choices, steps}
	# "rounds": battles each champion won by round 3, and how many of those left the enemy Nexus standing (a win
	# condition or deck-out rather than Nexus damage)
	var fast_wins = {}
	var lost_battles = 0
	var trials_taken = 0
	var heist = _heist_plan(args)
	var heist_stats = {"runs": 0, "out": 0, "clean": 0, "worth": 0, "alarm": 0, "stages": {}}
	var bounty_stats = {}  # monster id -> [hunts, slain, lairs reached]
	var giant_stats = {}   # giant id -> [met, won, parts broken]
	var monster_stats = {}   # monster id -> [met, battles won, slain by you, slain by the enemy]
	var lost_kinds = {}   # stop type -> battles lost there
	var lost_stops = {}   # "<type>/<stop id>" -> battles lost there
	var bond_tiers = {}   # "<bond id> <tier>" -> runs that ended with that Deck Bond tier on ("bonds")
	var decked_losses = 0
	var decked_at = {}   # stop id -> battles lost there by running out of cards
	var decked_by = {}   # champion -> the same
	var refills = {}   # stop type -> [battles, battles in which your deck ran dry and filled up again, how often in all, longest battle]
	for deck in champs:
		floors = 0
		var won = 0
		var battles = 0
		var first_battles = 0
		var second_battles = 0
		var ends = {}
		var nexus_total = 0
		var secret_wins = 0
		var stands = [0, 0]      # "laststand": last stands fought and won
		var recruited = 0        # "recruit": elites that joined, battles with one in the deck, and with one played
		var recruit_battles = 0
		var risks = [0, 0, 0]    # "risk": fought, won, rounds they took
		var recruit_played = 0
		var hunt = {"caught": 0, "early": 0, "escaped": 0, "caught_at": 0, "lost_to": 0, "none": 0}
		for seed_value in range(1, runs + 1):
			var run = AdventureRun.new(db)
			var target = adv_id
			var kind = ""
			var gen_opts = {}
			var run_seed = seed_value
			# "spread": every champion meets its own maps and foe rolls (seed from its id), so one hard roll on seed 1
			# can't decide a whole sweep; without it every champion plays the same seeds 1..runs, as before.
			if args.has("spread"):
				run_seed = seed_value + 100 * (abs(hash(str(deck))) % 1000000)
			if mode_id == Bounties.mode_id():
				_bounty(profile, args, abs(hash(str(deck))) + seed_value)
			if mode_id != "":
				var built = modes.build(mode_id, 1796342400 + seed_value * 86400, seed_value)
				target = built["adventure"]
				kind = db.modes[mode_id].get("kind", "")
				gen_opts = built["opts"]
				if kind == "double":
					var ids = db.champions.keys()
					ids.sort()
					gen_opts["second"] = ids[(ids.find(deck) + 1) % ids.size()]
				run_seed = built["seed"]
			var bonuses = {}
			for a in args:
				if a.begins_with("set=") and db.champions.has(deck):
					for con in prog.constellations_for(deck):
						if StarSets.number(db, con) == int(a.substr(4)):
							prog.set_active_constellation(deck, con)
			if db.champions.has(deck) and star_cap >= 0:
				var cid = prog.active_constellation(deck)
				if cid != "":
					var picked = []
					for n in db.constellations[cid]["nodes"]:
						if n.get("kind", "") == "star" and int(n.get("star", 0)) <= star_cap:
							picked.append(n["id"])
					profile["constellations"][StarSets.home(db, cid)] = picked
			if db.champions.has(deck) and (level > 1 or args.has("level=1") or args.has("stars") or star_cap >= 0):
				prog.record(deck)["xp"] = prog.total_xp_for_level(deck, level)
				bonuses = prog.start_bonuses(deck)
			for a in args:
				if a.begins_with("keep=") and db.champions.has(deck):   # a stronghold with every room at this level
					profile["stronghold"] = {"rooms": {"forge": int(a.substr(5)), "library": int(a.substr(5)), "war_room": int(a.substr(5))}}
					bonuses = prog.start_bonuses(deck)
				for k in ["nexus", "power"]:   # stars_nexus=, stars_power=: try the enemies' answer to star powers
					if a.begins_with("stars_%s=" % k):
						for rows in AdventureRun.STARS_ANSWER.values():
							for row in rows.values():
								row[k] = int(a.get_slice("=", 1))
				if a.begins_with("goal_nexus="):   # try the enemies' answer to the gift of a personal goal
					for row in PersonalGoals.ANSWER.values():
						row["nightmare_top"] = int(a.get_slice("=", 1))
				if a.begins_with("own_power="):   # try the enemies' answer to a champion's own star set
					for row in AdventureRun.OWN_SET_ANSWER.values():
						for k in row:
							row[k] = int(a.get_slice("=", 1))
				if a.begins_with("spare_power="):   # try the enemies' answer to a spare star set on Nightmares
					for row in AdventureRun.SPARE_SET_ANSWER.values():
						row["nightmare"] = int(a.get_slice("=", 1))
				for k in ["nexus", "power"]:   # keep_nexus=, keep_power=: try the enemies' answer to it
					if a.begins_with("keep_%s=" % k):
						for row in AdventureRun.KEEP_ANSWER.values():
							row[k] = int(a.get_slice("=", 1))
			if mode_id != "" and db.champions.has(deck) and not modes.fixed_progress(mode_id).is_empty():
				bonuses = prog.start_bonuses(deck, modes.fixed_progress(mode_id))
			for a in args:
				if a.begins_with("curses="):
					var want = gen_opts.get("curses", []).duplicate()
					for c in (RunExtras.curse_ids(db) if a.substr(7) == "all" else Array(a.substr(7).split(","))):
						want.append(c if str(c).contains(":") else "base:curse_" + c)
					gen_opts["curses"] = want
				if a.begins_with("ascent="):   # the Ascent's level curses (src/adventure/ascent.gd) go first
					gen_opts["curses"] = Ascent.curses_for(db, int(a.substr(7))) + gen_opts.get("curses", []).filter(func(c): return not Ascent.is_level(db, c))
				if a.begins_with("duo="):
					var ids = db.champions.keys()
					ids.sort()
					var partner = a.substr(4)
					if partner == "next":
						partner = ids[(ids.find(deck) + 1) % ids.size()]
					elif not partner.contains(":"):
						partner = "base:champ_" + partner
					if partner != deck:
						gen_opts["second"] = partner
			for a in args:
				if a == "pair" or a.begins_with("pair=") and a != "pair=" + deck:   # two whole champions (src/adventure/pair_run.gd)
					if a.begins_with("pair="):
						gen_opts["second"] = _partner_of(db, deck, a.substr(5), seed_value)
					if db.champions.has(deck) and gen_opts.has("second"):
						gen_opts["pair"] = true
				for k in ["nexus", "power"]:   # pair_nexus=, pair_power=: try the enemies' answer to it
					if a.begins_with("pair_%s=" % k):
						for rows in PairRun.ANSWER.values():
							for row in rows.values():
								row[k] = int(a.get_slice("=", 1))
			if gen_opts.has("pair") and not bonuses.is_empty():
				bonuses = PairRun.join(bonuses, _level_up(prog, profile, gen_opts["second"], level, star_cap))
			# treasure=fit carries the champion's best-fitting treasure (its region first, then its playstyle), treasure=<id>
			# a given one; treasure_level=N plays it at that level (default 1).
			for a in args:
				if a.begins_with("treasure=") and db.champions.has(deck):
					var t = _sim_treasure(db, deck, a.substr(9))
					var lv = 1
					for b in args:
						if b.begins_with("treasure_level="):
							lv = int(b.substr(15))
					if t != "":
						var tid = TreasureLevels.level_id(t, lv)
						bonuses["treasure"] = tid if db.materialize(tid) else t
			var relics = []
			for a in args:
				if a.begins_with("relics="):
					for r in a.substr(7).split(","):
						relics.append(r if r.contains(":") else "base:" + r)
			if args.has("signature") and db.champions.has(deck) and db.relics.has(str(db.champions[deck].get("signature_relic", ""))):
				relics.append(db.champions[deck]["signature_relic"])
				if gen_opts.has("pair") and db.relics.has(str(db.champions[gen_opts["second"]].get("signature_relic", ""))):
					relics = PairRun.relics(relics, [db.champions[gen_opts["second"]]["signature_relic"]])
			if adv_tier > 0:
				gen_opts["prestige"] = adv_tier
			if args.has("short"):
				gen_opts["short"] = true
				for a in args:
					for k in ["nexus", "power"]:   # short_nexus=, short_power=: try what a quick Nightmare's enemies get
						if a.begins_with("short_%s=" % k):
							for row in AdventureRun.ShortRoad.HARDER.values():
								row[k] = int(a.get_slice("=", 1))
			run.start(target, deck, run_seed, bonuses, relics, kind, gen_opts)
			var items_at_start = run.run_items()
			var seen_foes = {}   # "variety": enemies met this run (foe id or enemy deck)
			if args.has("stories"):
				run.set_stories(true)   # story events and road moments (src/adventure/stories.gd)
			if args.has("portents"):
				run.set_portents(true)   # a rule both sides play under in about a third of battles (src/adventure/portents.gd)
			if args.has("ground"):
				run.set_living_ground(true)   # lanes that burn, freeze or flood (src/adventure/living_ground.gd)
				for a in args:
					if a.begins_with("ground_chance="):
						LivingGround.CHANCE = int(a.get_slice("=", 1))
					for k in LivingGround.EASE:
						if a.begins_with("ground_%s=" % k):
							LivingGround.EASE[k] = int(a.get_slice("=", 1))
			if args.has("missions"):
				run.set_missions(true)
			for a in args:
				if a.begins_with("missions="):
					run.set_missions(true)
					_give_missions(run, a.substr(9))
			if args.has("bosses") or args.has("bosses=other"):
				run.set_boss_choice(true)   # two final bosses (src/adventure/boss_choice.gd): the road's own, unless "bosses=other"
			if args.has("spotlight"):
				run.set_spotlight(true)   # one extra per battle (src/adventure/spotlight.gd)
			if args.has("gilded"):
				run.set_gilded(true)   # gilded cards and golden foes (src/adventure/gilded.gd)
			var came = _deal_extras(run, args)
			if came.has("grudge"):
				_add_grudge(run, "elite")
			if args.has("monsters"):
				run.set_wild_monsters(true)   # a monster that attacks both sides (src/adventure/monsters.gd)
				for a in args:
					if a.begins_with("monsters_chance="):
						Monsters.chance = int(a.get_slice("=", 1))
			for a in args:
				if a.begins_with("grudge="):
					_add_grudge(run, a.substr(7))
			if came.has("echo") or args.has("echo=sure"):
				_add_echo(run, args)
			run.set_recruiting(args.has("recruit"))   # src/adventure/recruits.gd
			run.set_risk(args.has("risk") or args.has("risk=always"))   # src/adventure/risk_it.gd
			if args.has("giants") or args.has("giants=sure"):
				run.set_giants(args.has("giants"))   # giant bosses (src/adventure/giants.gd)
				if args.has("giants=sure"):
					run.state["giants"] = true
					Giants.place(run, true)
			if args.has("night"):
				for a in args:
					for k in ["nexus", "power"]:
						if a.begins_with("night_%s=" % k):
							for row in DayNight.HARDER:
								DayNight.HARDER[row][k] = int(a.get_slice("=", 1))
					if a.begins_with("night_foes="):
						for t in DayNight.FOE_CHANCE:
							DayNight.FOE_CHANCE[t] = int(a.get_slice("=", 1))
				run.set_day_night(true)   # day and night (src/adventure/day_night.gd)
			if args.has("rival=all") or args.has("rival=race"):
				run.set_chasers(true, false)
			else:
				run.set_chasers(came.has("rival"), came.has("hunter"))   # src/adventure/road_rival.gd, map_hunter.gd
			if args.has("noloot"):
				run.state["boss_loot"] = false
			if seed_value == 1 and run.heat() > 0 and deck == champs[0]:
				print("curses taken: %s (heat %d)" % [str(run.state["curses"]), run.heat()])
			run.state["power_fantasy"] = power
			run.state["enemy_strength"] = enemy_strength
			if not dials.is_empty():
				run.state["power_dials"] = dials
			if args.has("goals") or args.has("goals=feat"):   # personal goals (after the dials, which they read): the steady one (else the feat), or the feat
				var on_offer = PersonalGoals.offers(run)
				if not on_offer.is_empty():
					PersonalGoals.take(run, on_offer[-1 if args.has("goals=feat") else 0])
			for a in args:
				if a.begins_with("dark="):   # a road the Encroaching Dark holds
					_go_dark(run, int(a.substr(5)), run_seed)
				elif a.begins_with("dark_curse=") and run.state.has("dark"):   # after dark=: just this curse
					run.state["dark"]["curses"] = [a.substr(11)]
				elif a.begins_with("dawn="):   # with the dawn perk of the champion's own land, at this rank
					_add_dawn(run, int(a.substr(5)))
			var rate = [0, 0, 0.0]   # "rate": battles won, battles lost, shares of your Nexus left added up
			var guard = 0
			while not run.is_over() and guard < (400 if kind == "endless" else 200):
				guard += 1
				match run.state["status"]:
					"map":
						if bool(run.state.get("bounty_hunt", {}).get("pick", false)):   # the tool did not work: another one for the lair
							var pack = Bounties.pack_tools(run.state["bounty_hunt"])
							var weak = run.state["bounty_hunt"]["weak"]
							Bounties.choose_tool(run, weak if not args.has("tool=never") else pack.filter(func(t): return t != weak)[0])
						var opts = run.available_nodes()
						var hidden = opts.filter(func(id): return run.node(id).has("secret"))
						var pick = opts[0] if opts.size() == 1 else ""
						if args.has("rival=race") and opts.has(RoadRival.eye(run.state)):
							pick = RoadRival.eye(run.state)
						elif args.has("secrets") and not hidden.is_empty():
							pick = hidden[0]
						elif route != "":
							pick = _route_pick(run, opts, route)
						else:
							pick = opts[run.rng.next_int(opts.size())]
						# "trials": take every battle trial offered (harder fight for gold, AdventureRun.take_trial)
						if Heist.on(run.state) and int(run.state["stats"]["wins"]) >= heist["wins"] and Heist.leave(run):
							pass   # the bot runs for it
						elif args.has("hunter=fight") and MapHunter.can_fight(run.state):
							run.enter(MapHunter.ID)   # turn and fight the Hunter at once
						else:
							if args.has("trials") and run.take_trial(pick):
								trials_taken += 1
							if args.has("bosses=other") and BossChoice.open_at(run, pick):
								BossChoice.pick(run, 1)
							run.enter(pick)
							if str(run.state.get("node", "")) == MapHunter.ID:
								hunt["caught_at"] += run.state["completed"].size() + 1
					"combat":
						var g = Combat.new(db, run.state["combat"]["seed"])
						# "bonds": Deck Bonds on, as the game's default setting does (main.start_run_battle freezes it per battle)
						if args.has("bonds"):
							run.state["combat"]["bonds"] = true
						if args.has("heroics"):   # Ultimates and chains (src/engine/heroics.gd), the game's default setting
							run.state["combat"]["heroics"] = true
							for a in args:   # try numbers: heroics_nexus=<percent>, heroics_power=<percent> (AdventureRun.HEROICS_ANSWER)
								for k in ["nexus", "power"]:
									if a.begins_with("heroics_%s=" % k):
										for setting in AdventureRun.HEROICS_ANSWER.values():
											for row in setting.values():
												row[k] = int(a.get_slice("=", 1))
						if args.has("team"):   # two champions combine for one move (src/engine/team_ult.gd), with heroics
							run.state["combat"]["team"] = true
							for a in args:   # team_need=<points>: a partner's charge
								if a.begins_with("team_need="):
									TeamUlt.data()["need"] = int(a.get_slice("=", 1))
						if args.has("plans"):   # a boss announces its big moves (src/adventure/plans.gd)
							run.state["combat"]["plans"] = true
							for a in args:
								if a.begins_with("plans_nexus="):
									for setting in Plans.ANSWER.values():
										for k in setting:
											setting[k] = int(a.get_slice("=", 1))
						if args.has("tide"):   # a comeback goal when you are badly behind (src/adventure/tides.gd)
							run.state["combat"]["tide"] = true
							for a in args:
								for k in ["draw", "mana", "every", "most"]:
									if a.begins_with("tide_%s=" % k):
										Heroics.data()["tide"][k] = int(a.get_slice("=", 1))
						if args.has("laststand"):
							for a in args:
								for k in ["might", "draw"]:
									if a.begins_with(k + "="):
										Heroics.data()["last_stand"][k] = float(a.get_slice("=", 1))
							run.state["combat"]["last_stand"] = run.can_last_stand()
						var cfg = run.encounter_config()
						if args.has("goallog"):   # everything a personal goal could count (see below)
							cfg["player"]["goal"] = PersonalGoals.watch(db, deck)
						if args.has("variety") and typeof(run.state.get("fight")) != TYPE_DICTIONARY:
							var who = str(run.current_node().get("enemy", {}).get("foe", cfg["enemy"].get("deck", "list")))
							var kind_v = str(run.current_node().get("type", "encounter"))
							var vk = "variety " + kind_v
							variety[vk] = variety.get(vk, [0, 0, {}])
							variety[vk][0] += 1
							if seen_foes.has(who) and seen_foes[who] != run.state["node"]:
								variety[vk][1] += 1
							seen_foes[who] = run.state["node"]
							var pers = str(cfg["enemy"].get("personality", "midrange"))
							variety[vk][2][pers] = int(variety[vk][2].get(pers, 0)) + 1
						if args.has("offerlog") and typeof(run.state.get("fight")) != TYPE_DICTIONARY:   # FOE <champion> <seed> <stop> <type> <foe or deck>
							print("FOE %s %d %s %s %s" % [deck, seed_value, str(run.state["node"]), str(run.current_node().get("type", "")), str(run.current_node().get("enemy", {}).get("foe", cfg["enemy"].get("deck", "list")))])
						g.setup(cfg)
						var start_nexus = int(g.players[0]["nexus"])
						var entry_share = float(run.state["nexus"]) / float(max(1, int(run.state["max_nexus"])))
						var foe_level = cfg["enemy"].get("ai_level", "normal" if enemy_ai == "" else enemy_ai)
						# the Enemies power dial's lowest AI level, as in the game (main.ai_level)
						var foe_floor = g.dial_rule(1, "ai_level") if not cfg["enemy"].has("ai_level") else null
						if foe_floor != null and ["easy", "normal", "hard"].find(str(foe_floor)) > ["easy", "normal", "hard"].find(str(foe_level)):
							foe_level = str(foe_floor)
						foe_level = load("res://src/adventure/run_pressure.gd").level_with_floor(str(foe_level), cfg["enemy"])
						var bots = [player_script.new("midrange", player_level), enemy_script.new(cfg["enemy"]["personality"], foe_level, cfg["enemy"].get("ai_weights", {}))]
						# raised above the chosen level by a floor: plays classic, as in the game (main.enemy_ai)
						if "classic" in bots[1]:
							bots[1].classic = foe_level != str(cfg["enemy"].get("ai_level", "normal" if enemy_ai == "" else enemy_ai))
						# player_ai=passive: your side only keeps its hand, answers choices and passes (it never plays, attacks or
						# blocks), to check that enemies still win against a player who does nothing.
						var passive = args.has("player_ai=passive")
						var steps = 0
						var low_nexus = start_nexus
						var hit_taken = 0
						var last_nexus = start_nexus
						var choice_steps = 0
						var my_steps = 0
						var could_play = {}   # round -> you had a card you could play (engage: idle opening rounds)
						var did_play = {}
						var foe_play = {}   # round -> the enemy played a card (a round where neither side played is dead)
						var trail = []   # draglog: [your Nexus, enemy Nexus] at each round's start
						while g.phase != "over" and g.error == "" and steps < 3000:
							steps += 1
							if args.has("draglog") and trail.size() < g.round_num:
								trail.append("%d/%d" % [int(g.players[0]["nexus"]), int(g.players[1]["nexus"])])
							var p = g.priority
							if g.phase == "mulligan":
								p = 0 if not g.players[0]["mulligan_done"] else 1
							if args.has("engage"):
								var now_nexus = int(g.players[0]["nexus"])
								hit_taken += max(0, last_nexus - now_nexus)
								last_nexus = now_nexus
								low_nexus = min(low_nexus, now_nexus)
								if p == 0 and g.phase != "mulligan" and g.choices.is_empty():
									my_steps += 1
									var cards_seen = {}
									for la in g.legal_actions(0):
										if la["type"] == "play":
											cards_seen[la["index"]] = true
									choice_steps += 1 if cards_seen.size() >= 2 else 0
									if not cards_seen.is_empty():
										could_play[g.round_num] = true
							var act = _passive_action(g, p) if passive and p == 0 else bots[p].choose(g, p)
							if args.has("engage") and typeof(act) == TYPE_DICTIONARY and str(act.get("type", "")) == "play":
								if p == 0:
									did_play[g.round_num] = true
								else:
									foe_play[g.round_num] = true
							if not g.apply(act):
								break
						if args.has("teamlog") and g.players[0].has("ult"):   # TEAM <stop> <partners in the deck> <full> <team moves> <Ultimates> <rounds> <won>
							var mates = g.players[0].get("team", {}).get("partners", {})
							var cs = g.players[0]["counters"]
							print("TEAM %s %d %d %d %d %d %d %s" % [run.current_node()["type"], mates.size(), mates.values().filter(func(a): return int(a["points"]) >= int(a["need"])).size(),
								int(cs.get("team_ultimates", 0)), int(cs.get("ultimates", 0)), g.round_num, 1 if g.winner == 0 else 0,
								",".join(PackedStringArray(g.fx.filter(func(e): return e["t"] == "ultimate" and e.has("move")).map(func(e): return e["move"])))])
						if args.has("guardlog") and g.players[1].has("guard"):   # GUARD <mid|final> <breaks> <rounds> <won>: how often bosses are broken
							print("GUARD %s %d %d %d" % ["mid" if run.is_midboss(run.current_node()) else "final", int(g.players[1]["guard"]["breaks"]), g.round_num, 1 if g.winner == 0 else 0])
						if args.has("goallog") and g.winner == 0 and typeof(run.state.get("fight")) != TYPE_DICTIONARY:   # GOAL <champion> <star set> <stop type> <rounds> <deed> <clan> <board> <power>
							print("GOAL %s %d %s %d %d %d %d %d" % [deck, PersonalGoals.set_of(run.state), run.current_node()["type"], g.round_num, g.aim.deed, g.aim.clans, g.aim.board, g.aim.power])
						if args.has("planlog") and str(run.current_node()["type"]) == "boss" and typeof(run.state.get("fight")) != TYPE_DICTIONARY:   # PLANS <mid|final> <rounds> <won> <plans>; PLAN <id> <move> <answer> <how>
							var plan_ends = g.players[1].get("plans", {}).get("ends", [])
							print("PLANS %s %d %d %d" % ["mid" if run.is_midboss(run.current_node()) else "final", g.round_num, 1 if g.winner == 0 else 0, plan_ends.size()])
							for e in plan_ends:
								print("PLAN %s %s %s %s" % [e[0], Plans.plan(e[0])["move"], e[1], e[2]])
						if args.has("tidelog") and g.players[0].has("tide"):   # TIDES <stop type> <rounds> <won> <goals>; TIDE <kind> <done|missed> <won>
							var goals = g.players[0]["tide"]["ends"]
							print("TIDES %s %d %d %d" % [run.current_node()["type"], g.round_num, 1 if g.winner == 0 else 0, int(g.players[0]["tide"]["set"])])
							for e in goals:
								print("TIDE %s %s %d" % [e[0], e[1], 1 if g.winner == 0 else 0])
						elif args.has("tidelog"):
							print("NOTIDE %s %d %d" % [run.current_node()["type"], g.round_num, 1 if g.winner == 0 else 0])
						if run.state.has("missions") and run.current_node()["type"] in ["encounter", "elite"]:
							print("MISSION %s %s %d %d %s" % [g.mission.get("kind", "-"), run.current_node()["type"], g.round_num, 1 if g.winner == 0 else 0, g.mission.get("state", "-")])
						if g.mission.get("state", "") == "won":
							run.state["combat"]["mission_gold"] = int(g.mission.get("gold", 0))
							run.state["combat"]["mission_kind"] = str(g.mission["kind"])
						if args.has("engage"):
							var now_end = int(g.players[0]["nexus"])
							hit_taken += max(0, last_nexus - now_end)
							low_nexus = min(low_nexus, now_end)
							var ek = str(run.current_node().get("type", "?"))
							var es = engage.get(ek, {"n": 0, "low": 0.0, "under50": 0, "under25": 0, "hit": 0, "choices": 0, "steps": 0, "rounds": 0})
							var low_share = float(max(0, low_nexus)) / float(max(1, start_nexus))
							es["n"] += 1
							es["low"] += low_share
							es["under50"] += 1 if low_share < 0.5 else 0
							es["under25"] += 1 if low_share < 0.25 else 0
							es["hit"] += float(hit_taken) / float(max(1, start_nexus))
							es["choices"] += choice_steps
							for r in [1, 2]:   # opening rounds with nothing to play / nothing played
								if g.round_num >= r:
									es["open%d" % r] = int(es.get("open%d" % r, 0)) + 1
									es["idle%d" % r] = int(es.get("idle%d" % r, 0)) + (0 if could_play.has(r) else 1)
									es["pass%d" % r] = int(es.get("pass%d" % r, 0)) + (0 if did_play.has(r) else 1)
									es["foe%d" % r] = int(es.get("foe%d" % r, 0)) + (0 if foe_play.has(r) else 1)
									es["dead%d" % r] = int(es.get("dead%d" % r, 0)) + (0 if did_play.has(r) or foe_play.has(r) else 1)
							es["steps"] += my_steps
							es["rounds"] += g.round_num
							es["over"] = float(es.get("over", 0.0)) + load("res://src/adventure/run_pressure.gd").overflow(run)
							es["powers"] = int(es.get("powers", 0)) + run.state["powers"].size()
							es["entry"] = float(es.get("entry", 0.0)) + entry_share
							engage[ek] = es
						if g.players[1].has("giant"):
							var gs = giant_stats.get(g.players[1]["giant"]["id"], [0, 0, 0])
							giant_stats[g.players[1]["giant"]["id"]] = [gs[0] + 1, gs[1] + (1 if g.winner == 0 else 0), gs[2] + int(g.players[1]["giant"]["broken"])]
						if not g.monster.is_empty():
							var ms = monster_stats.get(g.monster["id"], [0, 0, 0, 0])
							ms[0] += 1
							ms[1] += 1 if g.winner == 0 else 0
							if g.monster["state"] == "slain":
								ms[2 + int(g.monster["by"])] += 1
							monster_stats[g.monster["id"]] = ms
						rate[0 if g.winner == 0 else 1] += 1
						rate[2] += clampf(float(SmallLands.nexus_after(g.players[0])) / max(1, start_nexus), 0.0, 1.0)   # as the road counts it: the healthier of two thrones
						if g.chains_cut > 0:
							printerr("Chain cut off: %s seed %d at %s (%d times)" % [deck, seed_value, run.state["node"], g.chains_cut])
						var rf = refills.get(_kind_of(run.current_node()), [0, 0, 0, 0])
						var rn = int(g.players[0].get("refills", 1 if g.players[0].get("refilled", false) else 0))
						refills[_kind_of(run.current_node())] = [rf[0] + 1, rf[1] + (1 if rn > 0 else 0), rf[2] + rn, max(rf[3], g.round_num)]
						if g.phase != "over":
							printerr("Battle stalled: %s seed %d at %s, round %d, %d steps: %s" % [deck, seed_value, run.state["node"], g.round_num, steps, g.error])
							run.finish_combat(1, 0)
						else:
							if g.winner != 0:
								lost_battles += 1
								var lk = _kind_of(run.current_node())
								lost_kinds[lk] = int(lost_kinds.get(lk, 0)) + 1
								var ls = "%s/%s" % [lk, str(run.state["node"])]
								lost_stops[ls] = int(lost_stops.get(ls, 0)) + 1
								decked_losses += 1 if g.players[0]["decked"] else 0
								if g.players[0]["decked"]:
									decked_by[deck] = int(decked_by.get(deck, 0)) + 1
									decked_at[str(run.state["node"])] = int(decked_at.get(str(run.state["node"]), 0)) + 1
							if g.winner != 0 and verbose:
								print("  lost %s round %d: nexus %d decked %s, enemy Nexus %d of %d, enemy %s, enemy deck left %d, effect %s" % [run.state["node"], g.round_num, g.players[0]["nexus"], g.players[0]["decked"], g.players[1]["nexus"], int(cfg["enemy"]["nexus"]), str(run.current_node()["enemy"].get("foe", cfg["enemy"].get("deck", "list"))), g.players[1]["deck"].size(), str(cfg.get("node_effect", ""))])
								if args.has("lostlog"):   # -v lostlog: the lost battle's whole log (why a deck ran out, what hit)
									for line in g.log_lines:
										print("    | " + str(line))
							if g.winner == 0:
								var kind_key = _kind_of(run.current_node())
								var rs = round_stats.get(kind_key, {"n": 0, "rounds": 0, "nexus": 0, "max": 0, "short": 0, "long": 0, "lost": 0, "drag": 0})
								rs["n"] += 1
								rs["drag"] = int(rs.get("drag", 0)) + (1 if g.round_num >= 11 else 0)
								rs["short"] += 1 if g.round_num <= 3 else 0
								rs["long"] += 1 if g.round_num >= 8 else 0
								rs["lost"] += max(0, start_nexus - int(g.players[0]["nexus"]))
								rs["rounds"] += g.round_num
								rs["nexus"] += int(g.players[1]["max_nexus"])
								rs["max"] = max(rs["max"], g.round_num)
								round_stats[kind_key] = rs
								if args.has("draglog") and g.round_num >= 11:   # draglog: a won battle of 11+ rounds, whole log
									print("DRAG %s %s %s round %d enemy %s Nexus %d (grown %s, overflow %.2f, powers %d)" % [deck, run.state["node"], kind_key, g.round_num, str(run.current_node()["enemy"].get("foe", cfg["enemy"].get("deck", "list"))), int(g.players[1]["max_nexus"]), str(cfg.get("enemy_nexus_bonus", "?")), load("res://src/adventure/run_pressure.gd").overflow(run), run.state["powers"].size()])
									print("  trail " + " ".join(PackedStringArray(trail)))
									for line in g.log_lines:
										print("    | " + str(line))
								if g.round_num <= 3:
									var fw = fast_wins.get(deck, [0, 0])
									fw[0] += 1
									fw[1] += 1 if int(g.players[1]["nexus"]) > 0 else 0
									fast_wins[deck] = fw
									if verbose:
										print("  fast win %s round %d: enemy Nexus %d/%d, plays %s, biggest hit %s" % [run.state["node"], g.round_num, g.players[1]["nexus"], g.players[1]["max_nexus"], str(g.players[0].get("plays", [])), str(g.players[1].get("biggest_hit", ""))])
										if args.has("fastlog"):
											for ln in g.log_lines:
												print("    | " + str(ln))
							if g.players[0]["persist"].has("last_stand"):
								if typeof(run.state.get("persist")) != TYPE_DICTIONARY:
									run.state["persist"] = {"counters": {}, "uses": {}}
								run.state["persist"]["last_stand"] = true
								var ls_nexus = int(g.players[0]["stand"].get("foe_nexus", 0))
								stands[0] += 1
								stands[1] += 1 if g.winner == 0 else 0
								# LASTSTAND <stop type> <round> <won> <enemy Nexus when it began> <at the end> <of> <champion>
								print("LASTSTAND %s %d %d %d %d %d %s" % [_kind_of(run.current_node()), g.round_num, 1 if g.winner == 0 else 0, ls_nexus, int(g.players[1]["nexus"]), int(g.players[1]["max_nexus"]), deck])
							if Heist.on(run.state):
								var hs = heist_stats["stages"].get(Heist.stage(run.state)["id"], [0, 0])
								heist_stats["stages"][Heist.stage(run.state)["id"]] = [hs[0] + 1, hs[1] + (1 if g.winner == 0 else 0)]
								run.state["combat"]["rounds"] = g.round_num
							if RiskIt.fighting(run):
								if args.has("risklog"):   # RISK <won> <powers counted> <battles won before> <rounds> <foe> <champion>
									print("RISK %d %.1f %d %d %s %s" % [1 if g.winner == 0 else 0, RunPressure.counted_powers(run), int(run.state["stats"]["wins"]), g.round_num, run.current_node()["enemy"].get("foe", "-"), deck])
								risks = [risks[0] + 1, risks[1] + (1 if g.winner == 0 else 0), risks[2] + g.round_num]
							PersonalGoals.after_win(run, g)
							run.finish_combat(g.winner, g.base_nexus(0))
							if args.has("starfires"):
								_count_star_fires(g, star_fires)
						# "forms": how often your champions level up once and twice (a levelled form levelling again)
						battles += 1
						if run.state.has("recruits"):
							recruit_battles += 1
							recruit_played += 1 if run.state["recruits"].any(func(x): return g.players[0].get("plays", {}).has(x["unit"])) else 0
						var firsts = 0
						var seconds = 0
						for f in g.fx:
							if f.get("t", "") == "level_up" and f.get("p", -1) == 0:
								var to = db.base_of(str(f["card"]))
								# a second level-up: into a final form, or out of a form that is itself a levelled form
								# (Tad's Megabuild has no _3 name)
								var from = db.base_of(str(f.get("from", "")))
								var levelled = from != "" and db.champion_root(from) != "" and db.champion_root(from) != from
								if levelled or to.ends_with("_3") or to.ends_with("_l3") or to.ends_with("_4"):
									seconds += 1
								else:
									firsts += 1
						first_battles += 1 if firsts + seconds > 0 else 0
						second_battles += 1 if seconds > 0 else 0
					"reward":
						# Oaths are optional: sims skip them unless `oaths` is given (keeps balance baselines).
						var oath_offer = str(run.state["offer"].get("pool", "")) == "oaths"
						# rewards=skip skips every reward, rewards=last takes the last option (how much reward choices matter)
						var pick_at = 0
						if args.has("rewards=skip"):
							pick_at = -1
						elif args.has("rewards=last"):
							pick_at = max(0, run.state["offer"].get("options", []).size() - 1)
						# skipkind=card,power,... skips only those reward kinds (which rewards help, which hurt)
						for a in args:
							if str(a).begins_with("skipkind=") and str(run.state["offer"].get("kind", "")) in str(a).substr(9).split(","):
								pick_at = -1
						if str(run.state["offer"].get("kind", "")) == Heist.OFFER:
							pick_at = heist["noise"]
						if args.has("offerlog"):   # every reward offer: OFFER <champion> <seed> <kind> <option ids> (variety between runs)
							var ids = []
							for o in run.state["offer"].get("options", []):
								ids.append((str(o.get("item", "")) + ">" + db.base_of(str(o.get("card", "")))) if typeof(o) == TYPE_DICTIONARY else str(o))
							print("OFFER %s %d %s %s" % [deck, seed_value, str(run.state["offer"].get("kind", "")), ",".join(ids)])
						if not Recruits.offered(run).is_empty() and run.recruit_elite():
							recruited += 1
						elif RiskIt.can(run) and (args.has("risk=always") or run.state["nexus"] >= run.state["max_nexus"] * 0.6):
							RiskIt.take(run)
						else:
							run.choose_reward(-1 if oath_offer and not args.has("oaths") else pick_at)
					"defeated":
						run.use_revive()
					"draft":
						run.draft_pick(0 if args.has("pick=first") else run.draft_suggest())
					"shop":
						var wares = run.state["offer"]["items"].size()
						var gold_in = int(run.state.get("gold", 0))
						var bought = 0
						for i in range(run.state["offer"]["items"].size()):
							if args.has("noshow") and run.state["offer"]["items"][i].get("showpiece", false):
								continue   # noshow: never buy a shop's showpiece (what it is worth)
							if args.has("showfirst") and i == 0:   # showfirst: buy the showpiece before anything else
								for j in range(run.state["offer"]["items"].size()):
									if run.state["offer"]["items"][j].get("showpiece", false):
										run.buy(j)
							if run.buy(i):
								bought += 1
						if args.has("offerlog"):   # SHOP <champion> <seed> <wares> <bought> <gold in> <gold left>
							print("SHOP %s %d %d %d %d %d" % [deck, seed_value, wares, bought, gold_in, int(run.state.get("gold", 0))])
						if heist["calm"]:
							Heist.bribe(run)
						run.leave()
					"healer":
						if heist["calm"] and Heist.lie_low(run):
							continue
						if args.has("bless"):   # buy the healer's blessing when the gold is there (AdventureRun.buy_blessing)
							run.buy_blessing()
						var heal_in = int(run.state["nexus"])
						# Train instead of resting (AdventureRun.train, engagement round 32): healer=heal always rests,
						# healer=train always trains, default trains when resting would give back under half its amount.
						var missing = int(run.state["max_nexus"]) - heal_in
						var train = run.can_train() and not args.has("healer=heal") and (args.has("healer=train") or missing * 2 < run.heal_amount())
						# fuse: the camp's fusion (src/adventure/camp_fusion.gd) wherever training would have been the choice
						var pair = _best_fusion(run) if train and args.has("fuse") else []
						if not pair.is_empty():
							var fused_id = CampFusion.fuse(run, pair[0], pair[1])
							if args.has("offerlog"):   # FUSE <champion> <seed> <fused card>
								print("FUSE %s %d %s" % [deck, seed_value, fused_id])
						elif train:
							run.train()
						else:
							run.use_healer()
						if args.has("offerlog"):   # HEAL <champion> <seed> <Nexus in> <Nexus after> <max Nexus>
							print("HEAL %s %d %d %d %d %s" % [deck, seed_value, heal_in, int(run.state["nexus"]), int(run.state["max_nexus"]), "train" if train else "rest"])
					"removal", "trader":
						run.leave()
					"event":
						# the last option the run can take (a locked one, e.g. "needs a road chosen before", would stall the run)
						var pick = run.event_options().size() - 1
						while pick > 0 and run.why_cannot_pick(pick) != "":
							pick -= 1
						# event=first / event=random: take the first (or a random) option the run can pick instead of the
						# last (the last is always the free one): are the paid options worth their cost?
						var ev_open = range(run.event_options().size()).filter(func(i): return run.why_cannot_pick(i) == "")
						if args.has("event=first") and not ev_open.is_empty():
							pick = ev_open[0]
						elif args.has("event=random") and not ev_open.is_empty():
							pick = ev_open[(seed_value * 7 + int(run.state.get("stats", {}).get("wins", 0)) * 3) % ev_open.size()]
						if args.has("offerlog"):
							print("EVENT %s %d %s pick %d of %d" % [deck, seed_value, str(run.current_event().get("id", "?")), pick, run.event_options().size()])
						run.pick_event(pick)
			if PersonalGoals.active(run.state):   # PGOAL <champion> <goal> <asked for> <reached> <so far> <battles won> <run won>
				var pg = run.state["goal"]
				print("PGOAL %s %s %d %d %d %d %d" % [deck, pg["id"], pg["n"], 1 if pg["done"] else 0, max(int(pg["have"]), int(pg["best"])), int(run.state["stats"]["wins"]), 1 if run.state["status"] == "won" else 0])
			if Heist.on(run.state):
				var free = run.state["status"] == "won"
				heist_stats["runs"] += 1
				heist_stats["out"] += 1 if free else 0
				heist_stats["clean"] += 1 if bool(run.state["heist"].get("clean", false)) else 0
				heist_stats["worth"] += Heist.bag_value(run.state) if free else 0
				heist_stats["alarm"] += Heist.alarm(run.state)
			if Bounties.is_hunt(run):
				var h = Bounties.hunt(run)
				var bs = bounty_stats.get(h["monster"], [0, 0, 0])
				bounty_stats[h["monster"]] = [bs[0] + 1, bs[1] + int(h["slain"]), bs[2] + int(run.state["node"] == run.adventure()["nodes"].back()["id"])]
			floors += int(run.state.get("floor", 1))
			if args.has("bonds"):
				for e in DeckBonds.progress(db, run.state["deck"]):
					if int(e.get("tier", 0)) > 0:
						var bk = "%s %d" % [str(e.get("bond", "?")), int(e.get("tier", 0))]
						bond_tiers[bk] = int(bond_tiers.get(bk, 0)) + 1
			secret_wins += run.state.get("secret_bosses", []).size()
			var hs = run.state.get("hunter", {})
			if typeof(hs) != TYPE_DICTIONARY or hs.is_empty():
				hunt["none"] += 1
			elif bool(hs.get("beaten", false)) or str(run.state.get("node", "")) == MapHunter.ID:
				hunt["early" if bool(hs.get("early", false)) else "caught"] += 1
				hunt["lost_to"] += 0 if bool(hs.get("beaten", false)) else 1
			else:
				hunt["escaped"] += 1
			if args.has("growthlog"):   # what the run gathered that grows the enemy (supports, items) per win
				print("GROWTH pct %d wins %d supports %d items %d start_items %d power_offers %d" % [int(run.enemy_scaling_percent()), int(run.state.get("stats", {}).get("wins", 0)), run.state.get("supports", []).size(), run.run_items(), items_at_start, int(run.state.get("stats", {}).get("power_offers", 0))])
			if args.has("rate"):
				print("RATE %s %d %d %d %d %d" % [deck, seed_value, 1 if run.state["status"] == "won" else 0, rate[0], rate[1], roundi(100.0 * rate[2] / max(1, rate[0] + rate[1]))])
			if args.has("pairlog") and PairRun.on(run.state):
				print("PAIR %s %s %.1f %d %d %d %d" % [deck, gen_opts["second"], PairSynergy.rate(db, deck, gen_opts["second"])["score"],
					1 if run.state["status"] == "won" else 0, rate[0], rate[1], roundi(100.0 * rate[2] / max(1, rate[0] + rate[1]))])
			if run.state["status"] == "won":
				for a in args:
					if a.begins_with("echo_out="):
						_write_echo(run, a.substr(9))
				won += 1
				nexus_total += run.state["nexus"]
			else:
				var at = run.state["node"]
				ends[at] = ends.get(at, 0) + 1
		if args.has("laststand"):
			print("  %s last stands %d won %d in %d runs" % [deck, stands[0], stands[1], runs])
		if risks[0] > 0:
			print("  %s risks %d won %d in %d runs, %.1f rounds each" % [deck, risks[0], risks[1], runs, float(risks[2]) / risks[0]])
		if args.has("recruit"):
			print("  %s recruits %d in %d runs, played in %d of %d battles" % [deck, recruited, runs, recruit_played, recruit_battles])
		if args.has("hunter") or args.has("hunter=fight"):
			print("  %s hunter caught %d early %d escaped %d (no hunt %d), caught after %.1f stops, runs lost to it %d" % [deck, hunt["caught"], hunt["early"], hunt["escaped"], hunt["none"], float(hunt["caught_at"]) / max(1, hunt["caught"]), hunt["lost_to"]])
		if args.has("forms"):
			print("  %s level-ups: first in %d of %d battles, second in %d" % [deck, first_battles, battles, second_battles])
		print("%s%s%s: won %d/%d%s, average Nexus left on wins %.1f, losses at %s" % [deck, ("" if power == "" else " [%s]" % db.power_levels[power]["name"]), ("" if level <= 1 else " (level %d)" % level) + (" (all stars)" if args.has("stars") else "") + ("" if star_cap < 0 else " (%d stars)" % star_cap), won, runs, (" (secret bosses beaten %d)" % secret_wins) if secret_wins > 0 else "", float(nexus_total) / max(1, won), str(ends)] + ("" if mode_id != "base:mode_endless" else "  average floor %.1f" % (float(floors) / runs)))
	for vk in variety:
		print("%s battles %d repeats %d personalities %s" % [vk, variety[vk][0], variety[vk][1], JSON.stringify(variety[vk][2])])
	if heist_stats["runs"] > 0:
		print("heist runs %d out %d clean %d worth %d alarm %d" % [heist_stats["runs"], heist_stats["out"], heist_stats["clean"], heist_stats["worth"], heist_stats["alarm"]])
		for sk in heist_stats["stages"]:
			print("heist stage %s battles %d won %d" % [sk, heist_stats["stages"][sk][0], heist_stats["stages"][sk][1]])
	for bk in bounty_stats:
		print("bounty %s met %d won %d lair %d" % [bk, bounty_stats[bk][0], bounty_stats[bk][1], bounty_stats[bk][2]])
	for gk in giant_stats:
		print("giant %s met %d won %d parts %d" % [gk, giant_stats[gk][0], giant_stats[gk][1], giant_stats[gk][2]])
	for mk in monster_stats:
		print("monster %s met %d won %d player %d enemy %d" % ([mk] + monster_stats[mk]))
	if args.has("rate"):
		for d in decked_by:
			print("DRY %s %d" % [d, decked_by[d]])
	if args.has("trials"):
		print("trials taken %d" % trials_taken)
	if args.has("rounds"):
		print("battles lost %d, by running out of cards %d" % [lost_battles, decked_losses])
		for k in refills:
			print("refills %s battles %d with %d times %d longest %d" % ([k] + refills[k]))
		for stop in decked_at:
			print("decked at %s %d" % [stop, decked_at[stop]])
		for k in round_stats:
			var rs = round_stats[k]
			print("rounds %-9s won %4d battles: average round %.1f (longest %d), enemy Nexus at start %.1f, by round 3 %d, round 8+ %d, Nexus lost %d, round 11+ %d" % [k, rs["n"], float(rs["rounds"]) / max(1, rs["n"]), rs["max"], float(rs["nexus"]) / max(1, rs["n"]), rs.get("short", 0), rs.get("long", 0), rs.get("lost", 0), rs.get("drag", 0)])
		for c in fast_wins:
			print("fast wins %s %d %d" % [c, fast_wins[c][0], fast_wins[c][1]])
		for k in lost_kinds:
			print("lost kind %s %d" % [k, lost_kinds[k]])
		for k in lost_stops:
			print("lost stop %s %d" % [k, lost_stops[k]])
		for k in bond_tiers:
			print("bond tier %s %d" % [k, bond_tiers[k]])
	for k in star_fires:
		print("STARFIRE %s %d %d" % [k, star_fires[k][0], star_fires[k][1]])
	if args.has("engage"):
		for k in engage:
			var es = engage[k]
			print("engage %s %d %.3f %d %d %.3f %d %d %d %.3f %d %.3f %d %d %d %d %d %d %d %d %d %d" % [k, es["n"], es["low"], es["under50"], es["under25"], es["hit"], es["choices"], es["steps"], es["rounds"], es.get("over", 0.0), es.get("powers", 0), es.get("entry", 0.0),
				es.get("open1", 0), es.get("idle1", 0), es.get("pass1", 0), es.get("open2", 0), es.get("idle2", 0), es.get("pass2", 0),
				es.get("foe1", 0), es.get("dead1", 0), es.get("foe2", 0), es.get("dead2", 0)])
	quit()


func _count_star_fires(g, into):
	var uses = g.players[0]["uses"]
	for id in g.players[0]["powers"]:
		if not str(id).contains(":star_"):
			continue
		for i in range(g.db.powers[id].get("abilities", []).size()):
			var key = "%s:%d" % [id, i]
			var row = into.get_or_add(key, [0, 0])
			row[0] += 1 if int(uses.get(key, {}).get("game", 0)) > 0 else 0
			row[1] += 1

# The pair of deck cards a sensible player would fuse: the most the leading card gains for the mana it now costs more,
# times the copies, and nothing that ends up too dear to play early (a 4-cost champion fused with a 7-cost beast costs 9).
const FUSE_COST_MAX = 5
func _best_fusion(run) -> Array:
	var ids = CampFusion.choices(run).map(func(c): return c["base"])
	var best = []
	var best_score = 0.0
	for i in range(ids.size()):
		for j in range(i, ids.size()):
			var p = CampFusion.plan(run, ids[i], ids[j])
			if not p.has("id") or int(run.db.cards[p["id"]]["cost"]) > FUSE_COST_MAX:
				continue
			var dearer = int(run.db.cards[p["id"]]["cost"]) - int(run.db.cards[p["lead"]]["cost"])
			var score = (_worth(run.db.cards[p["id"]]) - _worth(run.db.cards[p["lead"]]) - 4.0 * dearer) * p["made"]
			if score > best_score:
				best_score = score
				best = [ids[i], ids[j]]
	return best

func _worth(c) -> float:
	return int(c.get("power", 0)) + int(c.get("health", 0)) + 2.0 * c.get("keywords", []).size() \
		+ 2.5 * (c.get("abilities", []).size() + c.get("effects", []).size())

# The treasure a champion would carry in a sim: a given id, or ("fit") one of its region that fits its playstyle,
# else one of its playstyle, else one of its region.
# route= policies, to measure whether map choices matter. safe: healers/shops first, elites last. greedy: elites,
# treasure and power stops first, healers last. smart: a healer when under 60% Nexus, else greedy.
const ROUTE_SCORES = {
	"safe": {"healer": 5, "shop": 4, "trader": 4, "event": 3, "power": 3, "item": 3, "relic": 3, "gold": 3, "champion": 3,
		"treasure": 2, "upgrade": 3, "removal": 3, "encounter": 1, "elite": -5},
	"greedy": {"elite": 6, "treasure": 5, "power": 4, "relic": 4, "item": 3, "champion": 3, "event": 2, "shop": 2,
		"trader": 2, "gold": 2, "upgrade": 2, "removal": 1, "encounter": 1, "healer": -3},
}
func _route_pick(run, opts: Array, route: String) -> String:
	var table = ROUTE_SCORES.get(route, ROUTE_SCORES["greedy"])
	if route == "smart" and float(run.state["nexus"]) < 0.6 * float(run.state["max_nexus"]):
		table = ROUTE_SCORES["safe"]
	var best = ""
	var best_score = -999.0
	for id in opts:
		var sc = float(table.get(str(run.node(id).get("type", "")), 0)) + float(run.rng.next_int(100)) / 200.0
		if sc > best_score:
			best_score = sc
			best = id
	return best

func _sim_treasure(db, champ, want) -> String:
	if want != "fit":
		return want if want.contains(":") else "base:loot_" + want
	var ids = []
	for id in db.cards:
		if db.cards[id].get("loot", false) and not str(id).contains("^") and not str(id).contains("@"):
			ids.append(id)
	ids.sort()
	var region = str(db.champions[champ].get("region", ""))
	var buckets = db.champions[champ].get("synergies", [])
	var styles = []
	for st in TreasureLevels.STYLES:
		for b in TreasureLevels.STYLES[st]["buckets"]:
			if buckets.has(b) and not styles.has(st):
				styles.append(st)
	for pass_no in range(3):
		for id in ids:
			var c = db.cards[id]
			var same_region = str(c.get("region", "")) == region
			var fits = styles.has(str(c.get("treasure_style", "")))
			if (pass_no == 0 and same_region and fits) or (pass_no == 1 and fits) or (pass_no == 2 and same_region):
				return id
	return ""

# The passive player's move: keep the hand, take the first choice, block nothing, otherwise pass.
func _passive_action(g, p) -> Dictionary:
	var acts = g.legal_actions(p)
	for kind in ["mulligan", "choose", "block", "pass"]:
		for a in acts:
			if a.get("type", "") == kind:
				return a
	return acts[0] if not acts.is_empty() else {"type": "pass", "player": p}

# The stop type a battle counts as: grudge stops are elites, counted on their own.
func _kind_of(n) -> String:
	return "grudge" if n.has("grudge") else "echo" if n.has("echo") else ("rival" if n.get("rival", false) else ("giant" if n.get("enemy", {}).has("giant") else str(n.get("type", "?"))))

# grudge=elite|boss|home[:wins]: one of this road's own elites (or its final boss) comes back as a grudge foe.
# missions=<kind|mix>: every normal and elite battle of the map gets that mission (mix: a different one per stop).
func _give_missions(run, kind: String):
	var kinds = ["hold", "escort", "ritual", "gate"]
	var nodes = run.adventure()["nodes"].duplicate(true)
	for i in range(nodes.size()):
		var n = nodes[i]
		if str(n["type"]) in ["encounter", "elite"] and typeof(n.get("enemy")) == TYPE_DICTIONARY:
			n["enemy"]["mission"] = kinds[("%d|%s" % [int(run.state.get("seed", 0)), n["id"]]).md5_text().substr(0, 6).hex_to_int() % kinds.size()] if kind == "mix" else kind
	run.state["map_nodes"] = nodes

func _add_grudge(run, spec: String):
	var home = spec.begins_with("home")
	var kind = "boss" if home else spec.get_slice(":", 0)
	var wins = max(1, int(spec.get_slice(":", 1))) if spec.contains(":") else 1
	var salt = int(run.state.get("seed", 0))
	var stops = run.adventure()["nodes"].filter(func(n): return str(n.get("type", "")) == kind and not n.has("secret"))
	if kind == "boss":
		stops = stops.filter(func(n): return run.is_final_boss(n))
	if stops.is_empty():
		return
	var stop = stops[-1] if kind == "boss" else stops[abs(hash("%d|sim_grudge" % salt)) % stops.size()]
	var g = Grudges.candidate(run, stop)
	if g.is_empty():
		return
	var pool = run.db.powers.keys().filter(func(id): return run.db.powers[id].get("universal", false) and str(run.db.powers[id].get("rarity", "")) == "epic" \
		and Grudges.stolen_power(run.db, {"powers": [id]}, []) == id)
	pool.sort()
	if not home:
		g["name"] += " Abroad"   # no stop of this road is its own, so it takes a normal one
	g["wins"] = wins
	g["beat"] = []
	g["stolen"] = []
	for i in range(min(wins, Grudges.MAX_STOLEN)):
		g["stolen"].append(pool[abs(hash("%d|sim_stolen|%d" % [salt, i])) % pool.size()])
	Grudges.place(run, g, "")

# Who turns up on this road: with "live" as the game deals it (src/adventure/road_extras.gd) to a player whose every
# feature is open, who holds a grudge and has an Echo out there; else whatever the arguments ask for.
func _deal_extras(run, args) -> Array:
	if not args.has("live"):
		var asked = {"echo": args.has("echo"), "rival": args.has("rival"), "hunter": args.has("hunter") or args.has("hunter=fight")}
		return asked.keys().filter(func(id): return asked[id])
	var ready = ["grudge"]
	if not args.has("echo=off") and Echoes.ready(_echo_profile(), run):
		ready.append("echo")
	if RoadExtras.chases(run, RoadRival.fits(run)):
		ready.append("rival")
	if RoadExtras.chases(run, MapHunter.fits(run)):
		ready.append("hunter")
	var waited = {}   # how long each has stayed away: any point of a player's months of play
	for id in RoadExtras.KINDS:
		waited[id] = ("%d|sim_waited|%s" % [int(run.state.get("seed", 0)), id]).md5_text().substr(0, 7).hex_to_int() % (RoadExtras.MOST_WAIT + 1)
	return RoadExtras.deal(run, ready, {"road_extras": waited})

# "echo", echo=sure: an elite of this road gives way to a deck another bot run won with.
var echo_decks = null
func _echo_profile() -> Dictionary:
	if echo_decks == null:
		echo_decks = JSON.parse_string(FileAccess.get_file_as_string("res://tools/echo_decks.json"))
	return {"echoes": echo_decks}

func _add_echo(run, args):
	for a in args:
		if a.begins_with("echo_nexus="):
			Echoes.nexus_percent = int(a.substr(11))
		if a.begins_with("echo_power="):
			Echoes.strength_percent = int(a.substr(11))
	Echoes.at_start(_echo_profile(), run)

func _write_echo(run, path: String):
	var e = Echoes.record({}, run.db, run.state, run.adventure())
	if e.is_empty():
		return
	var f = FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	f.seek_end()
	f.store_line(JSON.stringify(e))

# A bounty hunt (base:mode_hunt): puts a monster on the board with two clues and packs the tool for it.
func _bounty(profile, args, n):
	var all = Bounties.data()["monsters"].map(func(m): return m["id"])
	var right = not (args.has("tool=wrong") or args.has("tool=never"))
	var id = all[n % all.size()]
	var rank = 0
	for a in args:
		if a.begins_with("bounty_only="):
			id = a.get_slice("=", 1)
		if a.begins_with("rank="):
			rank = int(a.get_slice("=", 1))
	profile["adventures"]["won"] = 10
	profile["bounties"] = {"seed": n * 7 + 1, "board": [id], "slain": {id: rank}, "cases": {id: {"clues": 2, "tried": [], "fails": 0, "seen": 2}}}
	var weak = Bounties.weakness(profile, id)
	Bounties.prepare(profile, id, weak if right else Bounties.tools_left(profile, id).filter(func(t): return t != weak)[0])

# The second champion of "pair=": a champion id, "next" in id order, or "random" (from the seed, the same for every sweep).
# "best" and "worst" take one of the six partners at that end of the synergy ratings (src/content/pair_synergy.gd).
var _partner_ends = {}
func _partner_of(db, deck, which: String, seed_value: int) -> String:
	var ids = db.champions.keys()
	ids.sort()
	if which == "best" or which == "worst":
		if not _partner_ends.has(deck):
			var rows = PairSynergy.best(db, deck, ids, func(c): return str(db.champions[c].get("constellation", "")), 0).map(func(r): return r[0])
			_partner_ends[deck] = {"best": rows.slice(0, 6), "worst": rows.slice(-6)}
		var six = _partner_ends[deck][which]
		return six[("%s|%d" % [deck, seed_value]).md5_text().substr(0, 7).hex_to_int() % six.size()]
	if which == "next" or which == "random":
		var step = 1 if which == "next" else 1 + ("%s|%d" % [deck, seed_value]).md5_text().substr(0, 7).hex_to_int() % (ids.size() - 1)
		return ids[(ids.find(deck) + step) % ids.size()]
	return which if which.contains(":") else "base:champ_" + which

# The start bonuses of a champion at this level with its star powers up to `star_cap` (-1: every star node it can have).
func _level_up(prog, profile, champ, level, star_cap) -> Dictionary:
	var cid = prog.active_constellation(champ)
	if star_cap >= 0 and cid != "":
		profile["constellations"][StarSets.home(prog.db, cid)] = prog.db.constellations[cid]["nodes"].filter(func(n): return n.get("kind", "") == "star" and int(n.get("star", 0)) <= star_cap).map(func(n): return n["id"])
	prog.record(champ)["xp"] = prog.total_xp_for_level(champ, level)
	return prog.start_bonuses(champ)
