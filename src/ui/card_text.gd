extends RefCounted
# Card rules text for display. rich() turns plain card text into BBCode with the parts a player scans for
# picked out: trigger labels ("Round Start:", "Level up:") in bold, keyword names in gold, rules words
# (Stun, Recall, Foresee...) in blue and stat changes (+2|+1) in green or red. glossary() lists the
# keywords and rules words a text names, so hover panels can explain them. Pure functions, tested.

# Colours per palette. "colour_safe" (the red-green safe setting) avoids red/green pairs (blue for gains, orange
# for losses); "blue_yellow" avoids blue/yellow pairs; "high_contrast" uses the brightest colours.
const PALETTES = {
	"standard": {"keyword": "#f3d48a", "trigger": "#ffffff", "term": "#9fd2ff", "gain": "#8ff0a4", "loss": "#ff9a8a"},
	"colour_safe": {"keyword": "#ffd166", "trigger": "#ffffff", "term": "#a8d8ff", "gain": "#6cc4ff", "loss": "#ffb347"},
	# Blue-yellow safe: cyan gains and pink-red losses; rules words in light violet instead of blue.
	"blue_yellow": {"keyword": "#ffd9a0", "trigger": "#ffffff", "term": "#e0c8ff", "gain": "#3fe0e0", "loss": "#ff6a8a"},
	# High contrast: pure, bright colours on the dark card.
	"high_contrast": {"keyword": "#ffff00", "trigger": "#ffffff", "term": "#00e5ff", "gain": "#7dff9a", "loss": "#ff7070"},
}

# Rules words that are actions rather than unit keywords, with a short explanation for hover panels.
# Matched with their usual endings (Stuns, Stunned, Forged, Foreseen).
const TERMS = {
	"Stun": "Remove a unit from combat. It can't attack or block for the rest of the round.",
	"Frostbite": "Set a unit's Power to 0 for this round. Titanic units shrug it off.",
	"Recall": "Return a unit to its owner's hand as a fresh card. Its equipment goes back to hand too.",
	"Silence": "Remove a unit's keywords and abilities for good.",
	"Obliterate": "Remove a card from the game entirely. It does not die, so nothing triggers.",
	"Drain": "Deal damage and heal your Nexus by the same amount.",
	"Rally": "Gain an attack token, so you can attack again this round.",
	"Forge": "Grant a unit +1|+0, or make the equipment it carries stronger.",
	"Foresee": "Look at the top cards of your deck and put the one you want on top.",
	"Conjure": "Choose 1 of 3 cards to create in your hand.",
	"Countdown": "A landmark counts down at each Round Start and acts when it reaches 0.",
	"Advance": "Bring a Countdown closer to 0.",
	"Toss": "Obliterate non-champion cards from the bottom of your deck.",
	"Revive": "Summon allies that died this battle again, the most recent first.",
	"Discard": "Put a card from your hand into the graveyard.",
	"Corrupt": "Give an enemy Corrupted.",
	"First Light": "A bonus when this is the first card you play this round.",
	"Toll": "Health you pay from your own Nexus. Paying never takes your Nexus below 1.",
	"Level up": "When this condition is met, the champion on the board becomes its stronger levelled form.",
	"Round Start": "Happens as each round begins, after both players refill their mana.",
	"Round End": "Happens as each round ends, before temporary effects wear off.",
	# Short trigger headers (2026-12-10, card text pass: tools/card_wording.py R5).
	"Attack": "Happens when this unit attacks.",
	"Block": "Happens when this unit blocks.",
	"Strike": "Happens when this unit deals damage in combat.",
	"Nexus Strike": "Happens when this unit deals combat damage to the enemy Nexus.",
	"Half health": "Happens once, when this side's Nexus first falls to half its health or less.",
	"Half": "Happens once, when this side's Nexus first falls to half its health or less.",
	"Quarter": "Happens once, when this side's Nexus first falls to a quarter of its health or less.",
	# Cards whose full rules live here so the card itself stays short.
	"Chime": "When drawn, a Chime rings, pulls another Chime from your deck to ring too, and you draw again. Each ring does one at random: strongest ally +2|+2; all allies +0|+1; a random ally gets a random keyword; heal your Nexus 2 and refill 1 mana; deal 2 to a random enemy; or a card in hand costs 1 less.",
	"Talisman": "Free when drawn while you have an ally on the board, and you draw another card. It rolls a rarity: an ally gets +1|+1 and a keyword, up to +4|+4, 3 keywords and Barrier.",
	"Notebook": "The enemy keywords you have Studied. Antidote and the Lab Bench use them.",
}

static var _cache = {}   # palette + names -> [RegEx for names, palette colours]

static func _esc(t):
	return str(t).replace("[", "[lb]")

static func _names_regex(names):
	var key = "|".join(PackedStringArray(names))
	if _cache.has(key):
		return _cache[key]
	var list = []
	for n in names:
		if str(n) != "":
			list.append(str(n))
	for n in TERMS:
		if not list.has(n):
			list.append(n)
	list.sort_custom(func(a, b): return a.length() > b.length())
	var parts = []
	for n in list:
		parts.append(_quote(n))
	var re = RegEx.new()
	re.compile("\\b(" + "|".join(PackedStringArray(parts)) + ")(?:s|d|ed|n)?\\b")
	_cache[key] = re
	return re

static func _quote(s):
	var out = ""
	for ch in s:
		if ch in ".^$*+?()[]{}|\\":
			out += "\\"
		out += ch
	return out

# BBCode for a card's rules text. keyword_names: display names of every loaded keyword.
static func rich(text: String, keyword_names = [], palette = "standard") -> String:
	var pal = PALETTES.get(palette, PALETTES["standard"])
	var t = _esc(text)
	# Stat changes first, so their numbers are not touched by later passes.
	var stat = RegEx.new()
	stat.compile("([+-]\\d+)\\|([+-]\\d+)")
	var out = ""
	var last = 0
	for m in stat.search_all(t):
		out += t.substr(last, m.get_start() - last)
		var neg = m.get_string(1).begins_with("-") or m.get_string(2).begins_with("-")
		out += "[color=%s]%s[/color]" % [pal["loss"] if neg else pal["gain"], m.get_string()]
		last = m.get_end()
	t = out + t.substr(last)
	# Keyword names and rules words.
	var kw_set = {}
	for n in keyword_names:
		kw_set[str(n)] = true
	var re = _names_regex(keyword_names)
	out = ""
	last = 0
	for m in re.search_all(t):
		var start = m.get_start()
		# Leave colour codes and tags alone.
		if start > 0 and t[start - 1] in ["=", "#", "/"]:
			continue
		var word = m.get_string(1)
		# A rules word used as a trigger label ("Round Start:") is set in bold below instead.
		if not kw_set.has(word) and t.substr(m.get_end(), 1) == ":":
			continue
		out += t.substr(last, start - last)
		var col = pal["keyword"] if kw_set.has(word) else pal["term"]
		out += "[color=%s]%s[/color]" % [col, m.get_string()]
		last = m.get_end()
	t = out + t.substr(last)
	# Trigger labels: a short capitalised phrase ending in ":" at the start of a sentence.
	var trig = RegEx.new()
	trig.compile("(^|[.!?] |\\n)((?:\\[color=#[0-9a-f]+\\])?[A-Z][A-Za-z']*(?:\\[/color\\])?(?: (?:\\[color=#[0-9a-f]+\\])?[A-Za-z'0-9]+(?:\\[/color\\])?){0,4}):")
	out = ""
	last = 0
	for m in trig.search_all(t):
		out += t.substr(last, m.get_start(2) - last)
		out += "[b]%s:[/b]" % m.get_string(2)
		last = m.get_end()
	t = out + t.substr(last)
	return t

# The keywords and rules words a text names, in the order they first appear:
# [{"name", "text", "keyword_id" (keywords only)}]. keywords: db.keywords (id -> {name, text}).
# Called for every card of every champion on the champion lists (Gameplan, adventure champion choice): the
# name table and the answers are kept per keyword table, so each text is read once (2026-12-08: 0.2 s per list).
static var _gloss_for = [null, -1, {}, null, {}]   # [keywords, size, by_name, regex, text -> answer]

static func glossary(text: String, keywords = {}) -> Array:
	if not is_same(_gloss_for[0], keywords) or _gloss_for[1] != keywords.size():
		var names = {}
		for id in keywords:
			names[str(keywords[id].get("name", ""))] = id
		_gloss_for = [keywords, keywords.size(), names, _names_regex(names.keys()), {}]
	var memo = _gloss_for[4]
	if memo.has(text):
		return memo[text].duplicate(true)
	if memo.size() > 20000:
		memo.clear()
	var by_name = _gloss_for[2]
	var re = _gloss_for[3]
	var seen = {}
	var out = []
	for m in re.search_all(text):
		var word = m.get_string(1)
		if seen.has(word):
			continue
		seen[word] = true
		if by_name.has(word):
			var id = by_name[word]
			out.append({"name": word, "text": str(keywords[id].get("text", "")), "keyword_id": id})
		elif TERMS.has(word):
			out.append({"name": word, "text": TERMS[word]})
	memo[text] = out.duplicate(true)
	return out
