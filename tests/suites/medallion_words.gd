extends "res://tests/suite.gd"
# Power and relic medallions on reward pages: every word of the text shows (0.50 release sweep: the longer power
# texts of the overhaul ended in "..." on the 1280 layout).
const RewardFeel = preload("res://src/ui/reward_feel.gd")

func _medallion(text, box = RewardFeel.MEDALLION):
	return RewardFeel.PowerMedallion.new().setup({"name": "Kennel Master", "subtitle": "rare", "text": text}, "rare", box)

func _words(m):
	return m.get_node("MedallionWords/MedallionText")

func _fits(m) -> bool:
	var col = m.get_node("MedallionWords")
	var used = 0.0
	for l in col.get_children():
		used += RewardFeel.PowerMedallion.text_height(l, col.size.x) + col.get_theme_constant("separation")
	return used - col.get_theme_constant("separation") <= col.size.y + 0.5

func test_long_medallion_words_shrink_to_fit():
	var short = _medallion("Allies have +1|+0.")
	var long_text = "When you summon an ally that isn't a Broodling, summon a Broodling with its keywords. Broodlings you summon have +1|+1 and Quick Attack."
	var long = _medallion(long_text)
	check(_words(short).get_theme_font_size("font_size") == 13, "a short text keeps its size, got %d" % _words(short).get_theme_font_size("font_size"))
	check(_words(long).get_theme_font_size("font_size") < 13, "a long text gets smaller letters")
	check(_words(long).get_theme_font_size("font_size") >= RewardFeel.PowerMedallion.WORDS_MIN, "never below the smallest size")
	check(_fits(short) and _fits(long), "both texts fit their medallion")
	short.free()
	long.free()
	completed = true

func test_every_bundled_power_and_relic_text_fits_a_medallion():
	# The longest texts players are offered must fit at size 1 (three medallions side by side on the 1280 layout).
	var worst = ""
	var bad = 0
	var texts = []
	for id in db.powers:
		var p = db.powers[id]
		if bool(p.get("universal", false)):
			texts.append(str(p.get("text", "")))
	for id in db.relics:
		texts.append(str(db.relics[id].get("text", "")))
	check(texts.size() > 300, "found the offered powers and relics (%d)" % texts.size())
	for t in texts:
		var m = _medallion(t)
		if not _fits(m):
			bad += 1
			if t.length() > worst.length():
				worst = t
		m.free()
	check(bad == 0, "%d texts do not fit a medallion at size 1, e.g. %s" % [bad, worst])
	completed = true
