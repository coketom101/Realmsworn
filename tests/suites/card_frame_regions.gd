extends "res://tests/suite.gd"
# The region frames and rarity trims of cards (src/ui/card_frame.gd, tools/art/card_frames.py).
const CardFrame = preload("res://src/ui/card_frame.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")
const RegionIcon = preload("res://src/ui/region_icon.gd")

func test_every_region_and_rarity_has_its_own_frame():
	var seen = {}
	for region in RegionIcon.index():
		var name = CardFrame.name_of({"region": region})
		check(name != "wayfarer", "%s has a frame" % region)
		check(not seen.has(name), "%s shares no frame (%s)" % [region, name])
		seen[name] = true
	check(seen.size() >= 33, "all regions counted: %d" % seen.size())
	for name in seen.keys() + ["wayfarer", "gilded", "void_covenant", "void_ascendant", "void_brood"]:
		check(CardFrame.texture(name) != null, "picture of " + name)
		check(CardFrame.body(name)[0] is Color, "body colours of " + name)
	for r in CardFrame.RARITIES:
		check(CardFrame.texture("rarity_" + r) != null, "trim of " + r)
		check(CardFrame.TRIM.has(r), "metal of " + r)
	completed = true

func test_which_frame_a_card_wears():
	check(CardFrame.name_of({"region": "Frostmere"}) == "frostmere", "by region")
	check(CardFrame.name_of({}) == "wayfarer" and CardFrame.name_of({"region": "My Own Land"}) == "wayfarer", "no region, or one of your own: the plain frame")
	check(CardFrame.name_of({"region": "The Void War", "frame_accent": "organic"}) == "void_brood", "a faction wears its own")
	check(CardFrame.name_of({"region": "Frostmere", "gilded": true}) == "gilded", "a Gilded copy is all gold")
	check(CardFrame.rarity_of({"kind": "champion", "rarity": "rare"}) == "champion", "champions wear the crown")
	check(CardFrame.rarity_of({"kind": "unit", "rarity": "legendary"}) == "legendary" and CardFrame.rarity_of({"kind": "unit"}) == "common", "rarity, else common")
	check(CardFrame.rarity_of({"kind": "unit", "rarity": "mythic"}) == "common", "an unknown rarity breaks nothing")
	completed = true

func test_pieces_lie_inside_the_picture_and_apart():
	CardFrame.index()
	var tex = CardFrame.texture("frostmere")
	var names = CardFrame._src.keys()
	for i in range(names.size()):
		var a: Rect2 = CardFrame._src[names[i]]
		check(Rect2(Vector2.ZERO, tex.get_size()).encloses(a), "%s inside the picture" % names[i])
		for j in range(i + 1, names.size()):
			check(not a.grow(2).intersects(CardFrame._src[names[j]]), "%s and %s apart" % [names[i], names[j]])
	# corners never overlap on a board tile, whatever its size
	for sz in [Vector2(165, 92), Vector2(219, 110), Vector2(104, 100), Vector2(60, 40)]:
		var q = CardFrame.tile_scale(Rect2(Vector2.ZERO, sz), 8.0)
		check(q > 0.0 and 352.0 * q <= sz.y and 256.0 * q <= sz.x, "corners fit a tile of %s" % sz)
	completed = true

func test_a_card_keeps_its_pictures_and_the_store_stays_small():
	var cw = CardWidget.new()
	cw.size = Vector2(140, 196)
	cw.setup({"name": "A", "cost": 1, "type": "unit", "kind": "unit", "region": "Frostmere", "rarity": "epic", "keywords": [], "text": ""})
	check(cw._frame_pictures(), "both pictures at hand")
	var mine = cw.frame_refs[0]
	for name in CardFrame.index()["frames"]:
		CardFrame.texture(name)
	check(CardFrame._textures.size() <= CardFrame.KEEP_PC, "the store keeps at most %d: %d" % [CardFrame.KEEP_PC, CardFrame._textures.size()])
	check(cw.frame_refs[0] == mine and mine.get_width() > 0, "the card still holds its own")
	check(CardFrame.texture("no_such_frame") == null, "a missing picture is null: the plain rim is drawn")
	cw.free()
	completed = true
