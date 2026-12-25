extends RefCounted
# Small moments play together (Thomas, 2026-12-25: "minor effects play together, so only the big moments slow the game
# down"). A move used to play its lights, stat plates, keyword pops and card flicks one after another, each with its
# own gap, and the next move waited for the last of them: in a real adventure half of all waits ended on a buff.
#   spread()  the gap between one small thing and the next: many of them share one short window
#   read()    how long the next move waits for a small thing once it shows (the rest of it is an after-touch and plays
#             out fast, main._ai_step)
#   big()     does a move hold a moment worth a pause of its own?
# Pure: tests/suites/small_moments.gd. Used by BattleFx (plan, core_duration), BuffFx, KeywordMoments and main.
const CardWeight = preload("res://src/ui/card_weight.gd")

const WINDOW = 0.36      # seconds all the small things of one kind start within, however many there are

# Seconds a small thing is read for before the game goes on. What is not here is waited out as it always was.
const READ = {"buff": 0.35, "debuff": 0.35, "lift": 0.4, "heal": 0.35, "nexus_heal": 0.35, "keyword": 0.4, "status": 0.4, "hand_buff": 0.4,
	"everywhere": 0.6, "great_mark": 0.55, "tag": 0.5, "callout": 0.5, "pile": 0.6, "chain": 0.5, "draw": 0.4, "draw_foe": 0.35,
	"tick": 0.3, "equip": 0.45, "forge": 0.45, "combo": 0.0, "focus": 0.0, "token_pass": 0.0, "ult_ready": 0.0, "team_ready": 0.6}
const LANDED = [0.12, 0.2, 0.36, 0.4]   # after a unit hits the table, by its weight (CardWeight tier)

const BEAT = 0.15        # the pause after a move of small things only (main.READ_BEAT after any other), at 1x
const BIG = ["cast", "reveal", "level_up", "finisher", "ultimate", "signature", "showcase", "phase", "round", "guard_break", "part_break",
	"giant_topple", "last_stand", "stand_holds", "transform", "monster_come", "monster_slain", "mission_won", "mission_lost", "mission_wave",
	"mission_beast", "combo_run"]
const BIG_WEIGHT = 2     # a blow, a death or a landing from this weight on is one too

# The gap between small things when `n` of them come one after another, `gap` apart if there were only a few.
static func spread(n: int, gap: float) -> float:
	return gap if n <= 1 else minf(gap, WINDOW / (n - 1))

# Seconds from a small step's start until the game may go on; -1: not a small thing.
static func read(step) -> float:
	var anim = str(step["anim"])
	if anim == "summon" and step.get("fly", false):
		var t = clampi(int(step.get("weight", 0)), 0, LANDED.size() - 1)
		return CardWeight.impact_time(t, step.get("slam", false)) + float(LANDED[t])
	return float(READ.get(anim, -1.0))

static func big(steps) -> bool:
	for s in steps:
		if BIG.has(str(s["anim"])) or (s["anim"] in ["death", "summon"] and int(s.get("weight", 0)) >= BIG_WEIGHT) or int(s.get("blow", 0)) >= BIG_WEIGHT:
			return true
	return false
