extends "res://tests/suite.gd"
# Pets (Thomas, 2026-12-07): original code-drawn companions with a small adventure perk each
# (src/progression/pets.gd, src/ui/pet_art.gd, src/ui/pet.gd, src/ui/battle_pet.gd); 2026-12-08 grown to 100 in four
# tiers (assets/pets/pets.json, src/ui/pet_maker.gd), adopted with Pet Treats on the Pets page, each with its own sounds.
const Pets = preload("res://src/progression/pets.gd")
const PetArt = preload("res://src/ui/pet_art.gd")
const PetScript = preload("res://src/ui/pet.gd")
const Cosmetics = preload("res://src/progression/cosmetics.gd")
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const PetMaker = preload("res://src/ui/pet_maker.gd")
const SoundMap = preload("res://src/ui/sound_map.gd")

func _pets(list) -> Array:
	return list.filter(func(e): return str(e.get("slot", "")) == "pet")

func test_pet_list():
	var list = Cosmetics.load_list()
	check(Cosmetics.check(list).is_empty(), "the cosmetics list checks out: %s" % str(Cosmetics.check(list)))
	var pets = _pets(list)
	var kinds = []
	var names = {}
	for e in pets:
		var kind = str(e["look"].get("kind", ""))
		if kind == "":
			continue
		kinds.append(kind)
		check(PetArt.KINDS.has(kind) or not PetMaker.recipe(kind).is_empty(), "%s is drawn by pet_art or pet_maker" % kind)
		check(Pets.TIERS.has(Pets.tier_of(kind)) and str(db.powers.get(str(e["look"].get("perk", "")), {}).get("rarity", "")) == Pets.tier_of(kind), "%s's perk is of its tier" % kind)
		var perk = str(e["look"].get("perk", ""))
		var p = db.powers.get(perk, {})
		check(p.get("pet", false), "%s brings a pet perk (%s)" % [kind, perk])
		check(not p.get("universal", false) and not names.has(p.get("name", "")), "%s's perk is never offered and has its own name" % kind)
		names[p.get("name", "")] = true
	check(kinds.size() == 100 and Pets.catalog().size() == 100, "%d pets, all of them in the catalogue" % kinds.size())
	for kind in PetArt.KINDS:
		check(kinds.has(kind), "the hand-drawn %s is still a pet" % kind)
	check(kinds.has("pebble") and kinds.has("ripple") and kinds.has("harry"), "a penguin, an otter and Harry the hamster")
	check(pets.any(func(e): return str(e["look"].get("kind", "x")) == ""), "and a No pet choice")
	var cos = Cosmetics.new({}, null, list)
	check(cos.is_owned("pet_pebble") and cos.is_owned("pet_ripple") and not cos.is_owned("pet_cinder"), "the penguin and the otter are yours from the start")
	check(cos.equipped("pet") == "pet_none" and Pets.kind_of(cos) == "", "no pet until you pick one (Thomas, 2026-12-08)")
	check(cos.equip("pet_pebble") and Pets.kind_of(cos) == "pebble", "then the one you picked comes along")
	completed = true

func test_perks_in_a_run():
	var plain = AdventureRun.new(db)
	plain.start("base:adv_ashen_road", "base:champ_veyra", 51)
	check(not plain.state.has("pet") and plain.pet_powers().is_empty(), "a run without a pet has no perk (sims, old saves)")
	var price = plain.run_rule("price_percent")
	var heal = plain.run_rule("heal_percent")
	var fen = AdventureRun.new(db)
	fen.start("base:adv_ashen_road", "base:champ_veyra", 51, {"pet": "fen", "pet_power": "base:pet_fen"})
	check(fen.state.get("pet") == "fen" and fen.pet_powers() == ["base:pet_fen"], "the run keeps its pet and perk")
	check(fen.run_rule("price_percent") == price - 20, "Fen: shops 20% cheaper")
	var mochi = AdventureRun.new(db)
	mochi.start("base:adv_ashen_road", "base:champ_veyra", 51, {"pet": "mochi", "pet_power": "base:pet_mochi"})
	check(mochi.run_rule("heal_percent") == heal + 50, "Mochi: healers heal 50% more")
	var plain_gold = int(plain.state["gold"])
	var pip = AdventureRun.new(db)
	pip.start("base:adv_ashen_road", "base:champ_veyra", 51, {"pet": "pip", "pet_power": "base:pet_pip"})
	check(int(pip.state["gold"]) == plain_gold + 15, "Pip: 15 more gold at the start (%d vs %d)" % [pip.state["gold"], plain_gold])
	var cinder = AdventureRun.new(db)
	cinder.start("base:adv_ashen_road", "base:champ_veyra", 51, {"pet": "cinder", "pet_power": "base:pet_cinder"})
	for n in cinder.adventure()["nodes"]:
		if n.has("enemy"):
			cinder.state["node"] = n["id"]
			break
	check(cinder.encounter_config()["player"]["powers"].has("base:pet_cinder"), "battle perks ride into every battle")
	check(not cinder.state["powers"].has("base:pet_cinder"), "but they are not a power you hold (no slot, never removed)")
	var bad = AdventureRun.new(db)
	bad.start("base:adv_ashen_road", "base:champ_veyra", 51, {"pet": "fen", "pet_power": "base:power_coin_purse"})
	check(not bad.state.has("pet_power"), "only a pet perk can be a pet perk")
	completed = true

func test_ripple_pays_after_a_win():
	var a = AdventureRun.new(db)
	a.start("base:adv_ashen_road", "base:champ_veyra", 52)
	var b = AdventureRun.new(db)
	b.start("base:adv_ashen_road", "base:champ_veyra", 52, {"pet": "ripple", "pet_power": "base:pet_ripple"})
	for r in [a, b]:
		r.state["status"] = "combat"
		r.state["node"] = r.adventure()["nodes"][0]["id"]
		r.state["gold"] = 0
		r.finish_combat(0, r.state["nexus"])
	check(b.state["gold"] - a.state["gold"] == 6, "Ripple: 6 more gold after a win (%d vs %d)" % [b.state["gold"], a.state["gold"]])
	completed = true

func test_main_gives_your_pet_to_new_runs():
	var ui = make_ui(61)
	ui.equip_cosmetic("pet_pebble")
	check(ui.pet_bonus({}).get("pet_power", "") == "base:pet_pebble", "the pet you wear joins a new run")
	check(ui.equip_cosmetic("pet_none"), "No pet can be worn")
	check(not ui.pet_bonus({"gold": 1}).has("pet") and ui.pet_bonus({"gold": 1})["gold"] == 1, "No pet: no perk, other bonuses untouched")
	# the test profile is shared: a suite before this one may have won a Nightmare, which unlocks Cinder
	ui.profile["goals"]["achievements"].erase("base:q_a_nm1")
	ui.profile["goals"]["lifetime"].erase("nightmares_won")
	check(not ui.equip_cosmetic("pet_cinder"), "a locked pet cannot be worn")
	ui.equip_cosmetic("pet_none")
	ui.free()
	completed = true

func test_battle_pet():
	var ui = make_ui(62)
	var pet = ui.battle_pet
	check(pet != null, "main keeps a pet beside the page")
	if pet == null:
		ui.free()
		completed = true
		return
	ui.equip_cosmetic("pet_ripple")
	pet.poll(0.1)
	check(pet.visible and pet.kind == "ripple", "your pet sits at the table: %s" % pet.kind)
	var foe = ui.game.players[1]
	foe["board"].append({"uid": 9981, "card": "base:recruit", "owner": 1, "damage": 0, "keywords": [], "buffs": []})
	pet.poll(0.1)
	pet.act("")
	foe["board"] = foe["board"].filter(func(u): return u["uid"] != 9981)
	pet.poll(0.1)
	check(pet.mood == "happy", "a beaten enemy makes it hop")
	pet.poll(Pets.SLEEP_AFTER + 2.0)
	pet.poll(0.1)
	check(pet.mood == "sleep", "nothing happening for a while: it dozes off")
	var before = ui.goals.progress("base:q_pet_pats")
	pet.pat()
	check(pet.mood == "pet" and ui.goals.progress("base:q_pet_pats") == before + 1, "tapping it pets it and counts for Best Friends")
	ui.watching = true
	pet.poll(0.1)
	check(not pet.visible, "it sits out replays")
	ui.watching = false
	ui.equip_cosmetic("pet_none")
	pet.poll(0.1)
	check(not pet.visible, "No pet: nobody at the table")
	ui.equip_cosmetic("pet_none")
	ui.free()
	completed = true

func test_best_friends_unlocks_mochi():
	var ui = make_ui(63)
	check(not ui.cosmetics().is_owned("pet_mochi"), "Mochi starts locked")
	ui.goals.record_event({Pets.STAT_PATS: 30}, ui.local_now())
	check(ui.cosmetics().is_owned("pet_mochi"), "30 pats: Mochi joins you")
	ui.free()
	completed = true

func test_pet_moods():
	var pet = PetScript.new("harry", 64.0)
	pet.step(0.1)
	check(pet.mood == "" and pet.mood_amount() == 0.0, "idle to begin with")
	pet.act("happy")
	check(pet.mood_amount() > 0.9, "happy starts strong")
	pet.step(Pets.MOOD_FOR["happy"] + 0.1)
	check(pet.mood == "", "and settles back to idle")
	pet.step(Pets.SLEEP_AFTER + 1.0)
	check(pet.mood == "sleep" and pet.mood_amount() == 1.0, "falls asleep when nothing happens")
	pet.pat()
	check(pet.mood == "pet" and pet.pats == 1, "a pat wakes it up")
	pet.can_sleep = false
	pet.step(Pets.SLEEP_AFTER * 3.0)
	check(pet.mood == "", "map and menu pets stay awake")
	for kind in PetArt.KINDS:
		var f = 0.0
		for i in range(400):
			f = max(f, PetArt.quirk({"t": i * 0.05, "seed": 1.0}, 8.0, 1.0))
		check(f > 0.0, "%s does its idle trick now and then" % kind)
	check(PetArt.quirk({"t": 3.0, "still": true}, 8.0, 7.0) == 0.0, "Reduce motion: no tricks")
	check(PetArt.eyes_for({"mood": "sleep"}) == "shut" and PetArt.eyes_for({"mood": "happy", "k": 1.0}) == "happy", "eyes follow the mood")
	pet.free()
	completed = true

func test_cosmetics_screen_points_to_pets():
	var ui = make_ui(64)
	ui.menus.show_cosmetics()
	var open = ui.screen_root.find_child("OpenPets", true, false)
	check(ui.screen_root.find_child("PetsRow", true, false) != null and open != null, "Cosmetics shows the pet you wear and a way to the Pets page")
	check(ui.screen_root.find_child("Cosmetic_pet_pebble", true, false) == null, "the hundred pets are not all on Cosmetics")
	if open != null:
		open.pressed.emit()
		check(ui.screen == "pets", "Open Pets opens the Pets page")
	ui.free()
	completed = true

func test_pets_page_and_adopting():
	var ui = make_ui(65)
	var cos = ui.cosmetics()
	ui.profile["cosmetics"]["adopted"] = []   # the test profile is shared: start with none adopted and no treats
	ui.profile["currencies"]["pet_treats"] = 0
	var before = ui.goals.progress("base:q_pet_adopt3")
	ui.menus.show_pets()
	var page = ui.menus.pets_screen
	check(ui.screen == "pets" and page.listed("all").size() == 100, "the Pets page lists all 100 (%d)" % page.listed("all").size())
	var pebble = ui.screen_root.find_child("Pet_pet_pebble", true, false)
	check(pebble != null and pebble.find_children("*", "Control", true, false).any(func(n): return n.get_script() == PetScript), "each pet moves in its tile")
	var yours = page.listed("yours")
	check(page.listed("legendary").size() == 12 and yours.has("pet_pebble") and yours.has("pet_ripple") and yours.all(func(id): return cos.is_owned(id)), "filters by tier and by yours: %s" % str(yours))
	check(cos.price("pet_pip") == 15 and not cos.can_adopt("pet_pip"), "a common pet costs 15 treats; none yet")
	var b = page.buttons.get("pet_pip")
	check(b != null and b.disabled, "its button waits for treats")
	ui.profile["currencies"]["pet_treats"] = 20
	ui.menus.show_pets()
	page.buttons["pet_pip"].pressed.emit()
	check(cos.is_owned("pet_pip") and cos.treats() == 5, "adopting spends 15 treats (%d left)" % cos.treats())
	check(ui.goals.progress("base:q_pet_adopt3") == min(before + 1, 3), "and counts for New Friends")
	check(not cos.adopt("pet_pip") and not cos.adopt("pet_solenne"), "no adopting twice, nor without treats")
	page.buttons["pet_pip"].pressed.emit()
	check(cos.equipped("pet") == "pet_pip", "Wear brings it along")
	check(not cos.adopt("pet_clank"), "achievement pets are still won, not bought")
	check(page.listed("yours").has("pet_pip") and not page.listed("yours").has("pet_comet"), "Yours lists the pets you have")
	ui.profile["cosmetics"]["adopted"] = []
	ui.profile["currencies"]["pet_treats"] = 0
	ui.equip_cosmetic("pet_none")
	ui.free()
	completed = true

func test_treats_from_adventures():
	var adv = db.adventures["base:adv_ashen_road"]
	var won = Pets.treats_for({"wins": 6}, true, adv)
	var lost = Pets.treats_for({"wins": 6}, false, adv)
	check(won > lost and lost > 0, "a win pays more than a loss, a loss still pays (%d, %d)" % [won, lost])
	check(Pets.treats_for({"wins": 6, "guided": true}, true, adv) == 0, "the guided tutorial pays none")
	var hard = adv.duplicate()
	hard["difficulty"] = 8
	check(Pets.treats_for({"wins": 6}, true, hard) > won, "harder adventures pay more")
	completed = true

func test_pet_sounds():
	for e in Pets.catalog():
		var kind = str(e["kind"])
		for prefix in ["pet:", "pet_happy:", "pet_sad:", "pet_sleep:", "pet_trick:"]:
			check(SoundMap.is_made(prefix + kind) and not SoundMap.recipe(prefix + kind).is_empty(), "%s%s is a sound" % [prefix, kind])
	check(SoundMap.recipe("pet:pebble") != SoundMap.recipe("pet:ripple"), "each pet has its own call")
	var ui = make_ui(66)
	ui.pet_sounds_played = []
	var pet = PetScript.new("nimbus", 64.0)
	pet.on_sound = ui.pet_sound
	pet.pat()
	check(ui.pet_sounds_played == ["pet:nimbus"], "a pat plays its call: %s" % str(ui.pet_sounds_played))
	for i in range(PetScript.TRICK_EVERY - 1):
		pet.pat()
	check(pet.mood == "trick" and ui.pet_sounds_played.back() == "pet_trick:nimbus", "every fifth pat it does its trick")
	ui.profile["settings"]["pet_sounds"] = false
	pet.pat()
	check(ui.pet_sounds_played.back() == "pet_trick:nimbus", "Pet sounds off: quiet")
	ui.profile["settings"].erase("pet_sounds")
	pet.free()
	ui.free()
	completed = true

# Thomas, 2026-12-08: with no pet picked, the penguin still walked beside the champion on the map.
func test_no_pet_picked_means_no_pet_on_the_map():
	var ui = make_ui(67)
	ui.profile["cosmetics"]["equipped"].erase("pet")
	check(ui.pet_kind() == "" and ui.pet_bonus({}).get("pet_power", "") == "", "nothing picked: no pet and no perk")
	ui.saves.delete_run(ui.PROFILE)
	ui.start_adventure("base:adv_ashen_road", "base:champ_veyra", 316)
	ui.show_run()
	check(not ui.run.state.has("pet"), "the run starts without a pet")
	check(ui.screen_root.find_child("MapPet", true, false) == null, "and none walks beside the champion")
	ui.saves.delete_run(ui.PROFILE)
	ui.equip_cosmetic("pet_ripple")
	ui.start_adventure("base:adv_ashen_road", "base:champ_veyra", 316)
	ui.show_run()
	check(ui.run.state.get("pet", "") == "ripple" and ui.screen_root.find_child("MapPet", true, false) != null, "a picked pet walks beside the champion")
	ui.equip_cosmetic("pet_none")
	check(ui.pet_kind() == "", "picking No pet in the middle of a run hides it at once")
	ui.saves.delete_run(ui.PROFILE)
	ui.equip_cosmetic("pet_none")
	ui.free()
	completed = true
