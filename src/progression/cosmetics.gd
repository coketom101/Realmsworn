extends RefCounted
# Cosmetics (no UI, tested): card backs, board themes and Nexus styles that achievements unlock.
# The list is assets/cosmetics/cosmetics.json ({"cosmetics": [...]}); every look is drawn in code (CardWidget
# back_style, main._board_zone, HudWidgets nexus shape), so no picture files are needed.
# An entry: id, slot (card_back, board, nexus, pet), name, text, unlock, look and optionally starts_worn (what the
# slot wears until you choose: "No pet", so no pet follows you until you pick one). A pet's look is {kind, perk}: kind is
# how src/ui/pet_art.gd draws it ("" for No pet) and perk the power it brings into adventures (src/progression/pets.gd). unlock is one of
#   {"default": true}                    always owned
#   {"achievement": "<quest id>"}         owned once that achievement is done (claimed or not)
#   {"legend_level": n}                  owned from that Legend level
#   {"treats": n}                        adopted on the Pets page for n Pet Treats (pets only; adopt())
#   {"gilded_pages": n}                  owned once n pages of the Gilded Collection are filled (gilded_book.gd)
# What you wear lives in profile["cosmetics"] = {"equipped": {slot: id}, "seen": [ids shown as owned],
# "adopted": [pets adopted with treats], "champions": {champion id: {slot: id}}}.
# Looks per champion (Thomas, 2026-12-08): a champion may wear its own card back, board, Nexus style and pet (the
# champion page's Looks section). `champion` names the champion the game is showing now (main sets it from the adventure
# run); equipped()/look() use that champion's own choice when it has one and it is still owned, else your usual one.
const GildedBook = preload("res://src/progression/gilded_book.gd")
const TREATS = "pet_treats"
const FILE = "res://assets/cosmetics/cosmetics.json"
const SLOTS = ["card_back", "board", "nexus", "pet"]
const SLOT_NAMES = {"card_back": "Card backs", "board": "Board themes", "nexus": "Nexus styles", "pet": "Pets"}

var items = {}       # id -> entry
var order = []       # ids in file order
var profile
var goals            # Goals (achievements and Legend level); null means only defaults are owned
var champion = ""    # the champion whose own looks win over the usual ones ("" = the usual looks)

static func load_list(path = FILE) -> Array:
	if not FileAccess.file_exists(path):
		return []
	var f = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return []
	var data = JSON.parse_string(f.get_as_text())
	if typeof(data) != TYPE_DICTIONARY or typeof(data.get("cosmetics")) != TYPE_ARRAY:
		return []
	return data["cosmetics"]

func _init(profile_data, goal_book = null, list = null):
	profile = profile_data
	goals = goal_book
	for e in (list if list != null else load_list()):
		if typeof(e) != TYPE_DICTIONARY or not SLOTS.has(str(e.get("slot", ""))) or str(e.get("id", "")) == "" or items.has(e["id"]):
			continue
		items[e["id"]] = e
		order.append(e["id"])
	if typeof(profile.get("cosmetics")) != TYPE_DICTIONARY:
		profile["cosmetics"] = {}
	var c = profile["cosmetics"]
	if typeof(c.get("equipped")) != TYPE_DICTIONARY:
		c["equipped"] = {}
	if typeof(c.get("seen")) != TYPE_ARRAY:
		c["seen"] = []
	if typeof(c.get("adopted")) != TYPE_ARRAY:
		c["adopted"] = []
	if typeof(c.get("champions")) != TYPE_DICTIONARY:
		c["champions"] = {}

# Problems in a cosmetics list (the validator and a test use it): unknown slots, missing looks, bad unlocks,
# achievements that do not exist (all_quests: the quest ids known, or null to skip that check).
static func check(list, all_quests = null) -> Array:
	var out = []
	var ids = {}
	var defaults = {}
	for e in list:
		var id = str(e.get("id", ""))
		if id == "" or ids.has(id):
			out.append("cosmetic id missing or repeated: '%s'" % id)
		ids[id] = true
		if not SLOTS.has(str(e.get("slot", ""))):
			out.append("%s: unknown slot '%s'" % [id, e.get("slot", "")])
		if typeof(e.get("look")) != TYPE_DICTIONARY or e["look"].is_empty():
			out.append("%s: no look" % id)
		var u = e.get("unlock", {})
		if typeof(u) != TYPE_DICTIONARY or not (u.has("default") or u.has("achievement") or u.has("legend_level") or u.has("treats") or u.has("gilded_pages")):
			out.append("%s: unlock must be default, achievement, legend_level, treats or gilded_pages" % id)
		elif u.has("treats") and (str(e.get("slot", "")) != "pet" or int(u["treats"]) <= 0):
			out.append("%s: only pets are adopted with treats, for a price above 0" % id)
		elif u.get("default", false):
			defaults[str(e.get("slot", ""))] = true
		elif u.has("achievement") and all_quests != null and not all_quests.has(u["achievement"]):
			out.append("%s: unknown achievement %s" % [id, u["achievement"]])
	for slot in SLOTS:
		if not defaults.has(slot):
			out.append("no default %s" % slot)
	return out

# The list is fixed once loaded, so each slot's ids and default are worked out once: every card drawn in a battle asks
# for the card back (game feel round 12: ~4 ms of each battle redraw went on filtering the whole list again).
var _in_slot = {}
var _defaults = {}
func in_slot(slot) -> Array:
	if not _in_slot.has(slot) or _in_slot[slot][0] != order.size():
		_in_slot[slot] = [order.size(), order.filter(func(id): return items[id]["slot"] == slot)]
	return _in_slot[slot][1]

func default_of(slot) -> String:
	if not _defaults.has(slot) or _defaults[slot][0] != order.size():
		_defaults[slot] = [order.size(), _find_default(slot)]
	return _defaults[slot][1]

func _find_default(slot) -> String:
	for id in in_slot(slot):
		if items[id].get("starts_worn", false):
			return id
	for id in in_slot(slot):
		if items[id].get("unlock", {}).get("default", false):
			return id
	var all = in_slot(slot)
	return all[0] if not all.is_empty() else ""

func is_owned(id) -> bool:
	if not items.has(id):
		return false
	var u = items[id].get("unlock", {})
	if u.get("default", false):
		return true
	if u.has("treats"):
		return profile["cosmetics"]["adopted"].has(id)
	if u.has("gilded_pages"):
		return GildedBook.pages_done(profile) >= int(u["gilded_pages"])
	if goals == null:
		return false
	if u.has("achievement"):
		var q = str(u["achievement"])
		return goals.has_quest(q) and (goals.is_claimed(q) or goals.is_done(q))
	if u.has("legend_level"):
		return goals.legend_level() >= int(u["legend_level"])
	return false

# How to unlock it, for the screen ("Unlocked" when owned).
func unlock_text(id) -> String:
	if is_owned(id):
		return "Unlocked"
	var u = items.get(id, {}).get("unlock", {})
	if u.has("achievement"):
		var q = goals.quest(u["achievement"]) if goals != null and goals.has_quest(u["achievement"]) else {}
		var qname = str(q.get("name", u["achievement"]))
		if goals != null and goals.has_quest(u["achievement"]):
			return "Achievement: %s (%d/%d)" % [qname, min(goals.progress(u["achievement"]), int(q.get("target", 1))), int(q.get("target", 1))]
		return "Achievement: " + qname
	if u.has("legend_level"):
		return "Reach Legend %d" % int(u["legend_level"])
	if u.has("treats"):
		return "Adopt for %d Pet Treats" % int(u["treats"])
	if u.has("gilded_pages"):
		var n = int(u["gilded_pages"])
		return "Fill %d Gilded Collection page%s (%d/%d)" % [n, "" if n == 1 else "s", min(n, GildedBook.pages_done(profile)), n]
	return ""

# How far along the way to it is, [done, target]; [] when there is nothing to count (yours, or only its price is asked).
func unlock_progress(id) -> Array:
	var u = items.get(id, {}).get("unlock", {})
	if is_owned(id) or goals == null:
		return []
	if u.has("achievement") and goals.has_quest(u["achievement"]):
		var target = int(goals.quest(u["achievement"]).get("target", 1))
		return [min(goals.progress(u["achievement"]), target), target]
	if u.has("legend_level"):
		return [min(goals.legend_level(), int(u["legend_level"])), int(u["legend_level"])]
	if u.has("gilded_pages"):
		return [min(GildedBook.pages_done(profile), int(u["gilded_pages"])), int(u["gilded_pages"])]
	return []

# What leads to it, without the count.
func unlock_name(id) -> String:
	return unlock_text(id).get_slice(" (", 0)

# ---------- adopting pets (Pet Treats) ----------
func treats() -> int:
	return int(profile.get("currencies", {}).get(TREATS, 0))

func price(id) -> int:
	return int(items.get(id, {}).get("unlock", {}).get("treats", 0))

func can_adopt(id) -> bool:
	return price(id) > 0 and not is_owned(id) and (profile.get("sandbox", false) or treats() >= price(id))

# Adopts a pet for its price in Pet Treats. Returns false (and changes nothing) when it can't.
func adopt(id) -> bool:
	if not can_adopt(id):
		return false
	if typeof(profile.get("currencies")) != TYPE_DICTIONARY:
		profile["currencies"] = {}
	if not profile.get("sandbox", false):
		profile["currencies"][TREATS] = treats() - price(id)
	profile["cosmetics"]["adopted"].append(id)
	profile["cosmetics"]["seen"].append(id)
	return true

func equipped(slot) -> String:
	var own = champion_choice(champion, slot)
	if own != "":
		return own
	return usual(slot)

# What a slot wears when the champion has no look of its own.
func usual(slot) -> String:
	var id = str(profile["cosmetics"]["equipped"].get(slot, ""))
	if items.has(id) and items[id]["slot"] == slot and is_owned(id):
		return id
	return default_of(slot)

# Wears an owned cosmetic. Returns false (and changes nothing) for a locked or unknown one.
func equip(id) -> bool:
	if not is_owned(id):
		return false
	profile["cosmetics"]["equipped"][items[id]["slot"]] = id
	return true

# ---------- looks per champion ----------
# The champion's own choice for a slot ("" when it uses your usual look, or its choice is no longer owned).
func champion_choice(champ, slot) -> String:
	if str(champ) == "":
		return ""
	var mine = profile["cosmetics"]["champions"].get(str(champ), {})
	if typeof(mine) != TYPE_DICTIONARY:
		return ""
	var id = str(mine.get(slot, ""))
	if items.has(id) and items[id]["slot"] == slot and is_owned(id):
		return id
	return ""

# Gives a champion its own look for that cosmetic's slot. Returns false (and changes nothing) for a locked or unknown one.
func equip_for(champ, id) -> bool:
	if str(champ) == "" or not is_owned(id):
		return false
	var all = profile["cosmetics"]["champions"]
	if typeof(all.get(str(champ))) != TYPE_DICTIONARY:
		all[str(champ)] = {}
	all[str(champ)][items[id]["slot"]] = id
	return true

# The champion goes back to your usual look for a slot.
func clear_for(champ, slot) -> void:
	var mine = profile["cosmetics"]["champions"].get(str(champ), {})
	if typeof(mine) == TYPE_DICTIONARY:
		mine.erase(slot)
		if mine.is_empty():
			profile["cosmetics"]["champions"].erase(str(champ))

# The look of what a slot wears (an empty Dictionary when the list has nothing for it).
func look(slot) -> Dictionary:
	var id = equipped(slot)
	return items[id].get("look", {}) if items.has(id) else {}

# Owned cosmetics not yet seen on the Cosmetics screen ("NEW").
# Every hub page's section list asks for the NEW count: the unlock checks run in one Goals.batch, so stats shared by
# many achievements (stars of every champion, champions unlocked) are counted once, not once per cosmetic.
func unseen() -> Array:
	var seen = profile["cosmetics"]["seen"]
	var pick = func(): return order.filter(func(id): return not items[id].get("unlock", {}).get("default", false) and not seen.has(id) and is_owned(id))
	return goals.batch(pick) if goals != null else pick.call()

func mark_seen() -> void:
	for id in unseen():
		profile["cosmetics"]["seen"].append(id)

func owned_count() -> Array:
	var count = func(): return order.filter(func(id): return is_owned(id)).size()
	return [goals.batch(count) if goals != null else count.call(), order.size()]
