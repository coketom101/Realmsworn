extends RefCounted
# What a map stop does, in one or two plain sentences, for the TRAVEL card a tap on an open stop opens
# (engagement round 36, onboarding). The card used to show only the stop's kind and name, so on a phone (no hover
# details) a new player chose between a Trader, a Removal stop and a Shop without knowing what each one did.
# A new player (Progression.intro_wins() >= 0: the unlock ladder is on) also sees "NEW" on a kind of stop they have
# never entered; entering one records it in profile["seen_stops"].

const RunPressure = preload("res://src/adventure/run_pressure.gd")

# Battle stops have their own preview (AdventureFeel's StopPreview), so these are the stops that use the TRAVEL card.
const KINDS = ["shop", "healer", "event", "trader", "power", "relic", "item", "champion", "removal", "upgrade", "treasure", "gold"]

# The sentence for a stop `n` of `run` (an AdventureRun). "" for a kind it does not know.
static func purpose(run, n: Dictionary) -> String:
	var kind = str(n.get("type", ""))
	match kind:
		"shop":
			return "Spend gold on cards, powers and items, or pay to remove a card from your deck."
		"healer":
			var heal = int(n.get("heal", run.adventure().get("healer_amount", 8)))
			if RunPressure.healer_train(run):
				return "Heal %d Nexus health, or train instead and upgrade a card when you are already healthy." % heal
			return "Heal %d Nexus health." % heal
		"event":
			return "A story with a choice to make. Some choices cost gold or health for a reward."
		"trader":
			return "A trader sells services for gold, health or cards."
		"power":
			return "Choose a power. It works in every battle for the rest of this adventure."
		"relic":
			return "Choose a relic. It works for the rest of this adventure."
		"item":
			if str(n.get("reward", {}).get("target", "")) == "champion":
				return "Choose an item for one of your champions."
			return "Choose an item and put it on one of your cards."
		"champion":
			return "A support champion joins your deck, with their support cards."
		"removal":
			var k = int(n.get("removals", 1))
			return "Remove up to %d card%s from your deck for free, so you draw your best cards more often." % [k, "" if k == 1 else "s"]
		"upgrade":
			return "Choose one of your cards to upgrade for the rest of this adventure."
		"treasure":
			var r = n.get("reward", {})
			if typeof(r) == TYPE_DICTIONARY and r.has("gold"):
				return "%d gold and a choice of rare or better powers." % int(r["gold"])
			return "Gold and a choice of rare or better powers."
		"gold":
			var g = n.get("reward", {})
			return "%d gold, free." % int(g.get("gold", 0)) if typeof(g) == TYPE_DICTIONARY and g.has("gold") else "Free gold."
	return ""

# A kind of stop this new player has never entered (always false once the unlock ladder is off or for old saves).
static func is_new(progression, kind: String) -> bool:
	if progression == null or not KINDS.has(kind) or progression.intro_wins() < 0:
		return false
	return not progression.profile.get("seen_stops", []).has(kind)

# Records that the player entered a stop of this kind; true when it was the first time.
static func saw(progression, kind: String) -> bool:
	if progression == null or not KINDS.has(kind):
		return false
	var seen = progression.profile.get("seen_stops", [])
	if typeof(seen) != TYPE_ARRAY:
		seen = []
	if not seen.has(kind):
		seen.append(kind)
		progression.profile["seen_stops"] = seen
		return true
	return false
