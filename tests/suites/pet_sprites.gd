extends "res://tests/suite.gd"
# Painted pets (Thomas, 2026-12-08): Epic and Legendary pets and Posy have painted 8-pose sheets in art/pets
# (tools/art/pet_sprites.py); src/ui/pet_sprites.gd picks a pose for each mood, and a pet without a sheet (or with
# painted pets off) keeps its code drawing. Pebble and Harry moved up to Legendary with stronger perks.
const PetSprites = preload("res://src/ui/pet_sprites.gd")
const PetArt = preload("res://src/ui/pet_art.gd")
const Pets = preload("res://src/progression/pets.gd")
const Cheerleader = preload("res://src/ui/cheerleader.gd")
const SettingsModel = preload("res://src/ui/settings_model.gd")

func _pose(mood, k := 1.0, mt := 0.3, t := 0.5) -> Dictionary:
	return {"t": t, "mood": mood, "k": k, "mt": mt, "still": false, "seed": 0.0}

func test_poses_for_moods():
	check(PetSprites.frame_for(_pose("sleep")) == "sleep" and PetSprites.frame_for(_pose("sad")) == "sad", "asleep and sad have their own poses")
	check(PetSprites.frame_for(_pose("trick", 1.0, 0.2)) == "trick" and PetSprites.frame_for(_pose("trick", 1.0, 1.5)) == "trick_end", "a trick, then its end")
	check(PetSprites.frame_for(_pose("pet")) == "happy" and PetSprites.frame_for(_pose("pet", 0.1)) == "idle", "petted looks happy until it wears off")
	var happy = []
	for i in range(20):
		happy.append(PetSprites.frame_for(_pose("happy", 1.0, 0.3, i * 0.05)))
	check(happy.has("happy") and happy.has("happy_jump"), "happy hops between two poses: %s" % str(happy))
	check(PetSprites.frame_for(_pose("", 0.0, 0.0, 5.0)) == "idle" and PetSprites.frame_for(_pose("", 0.0, 0.0, 5.0), true) == "idle_blink", "idle blinks")
	check(PetSprites.frame_for(_pose("", 0.0, 0.0, 0.3)) == "trick", "now and then an idle pet shows off")
	var still = _pose("happy")
	still["still"] = true
	check(PetSprites.frame_for(still) == "happy", "reduced motion keeps one pose")
	completed = true

func test_sheets_and_fallback():
	PetSprites.forget()
	PetSprites.on = true
	for kind in ["pebble", "harry", "posy"]:
		var tex = PetSprites.sheet(kind)
		check(tex != null and tex.get_width() == 2 * tex.get_height(), "%s has a 4 x 2 painted sheet" % kind)
	check(PetSprites.sheet("ripple") == null and not PetSprites.has("ripple"), "a Common pet has no sheet and stays drawn in code")
	var tex = PetSprites.sheet("pebble")
	check(PetSprites.region(tex, "trick") == Rect2(tex.get_width() / 2.0, tex.get_height() / 2.0, tex.get_width() / 4.0, tex.get_height() / 2.0), "poses are read in sheet order")
	PetSprites.on = false
	check(not PetSprites.has("pebble"), "painted pets off: the code drawing comes back")
	PetSprites.on = true
	check(SettingsModel.value({}, "painted_pets") == true, "painted pets are on by default")
	completed = true

func test_painted_tiers():
	for kind in Pets.catalog().map(func(e): return str(e["kind"])):
		if Pets.tier_of(kind) in ["epic", "legendary"]:
			check(ArtFolderHas(kind), "%s (%s) has a painted sheet" % [kind, Pets.tier_of(kind)])
	check(Pets.tier_of("pebble") == "legendary" and Pets.tier_of("harry") == "legendary", "Pebble and Harry are Legendary")
	check(db.powers["base:pet_pebble"]["rarity"] == "legendary" and db.powers["base:pet_harry"]["rarity"] == "legendary", "and so are their perks")
	completed = true

func ArtFolderHas(kind) -> bool:
	return PetSprites.sheet(kind) != null

func test_posy_poses():
	var p = Cheerleader.new(null)
	p.t = 5.0
	check(p.painted_frame(0.0, 0.0, 0.0) in ["idle", "idle_blink"], "Posy idles")
	check(p.painted_frame(1.0, 0.0, 0.0) in ["happy", "happy_jump"], "Posy cheers")
	check(p.painted_frame(0.0, 1.0, 0.0) == "sad", "Posy is sad when you are hurt")
	check(p.painted_frame(0.0, 0.0, 1.0) == "trick_end", "Posy perks up with a hint")
	p.act("dance")
	check(p.painted_frame() == "trick", "Posy does her cheer jump when you win")
	p.free()
	completed = true
