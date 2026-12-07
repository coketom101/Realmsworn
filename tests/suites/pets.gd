extends "res://tests/suite.gd"
# Pets (Thomas, 2026-12-07): eleven original code-drawn companions with a small adventure perk each
# (src/progression/pets.gd, src/ui/pet_art.gd, src/ui/pet.gd, src/ui/battle_pet.gd).
const Pets = preload("res://src/progression/pets.gd")
const PetArt = preload("res://src/ui/pet_art.gd")
const PetScript = preload("res://src/ui/pet.gd")
const Cosmetics = preload("res://src/progression/cosmetics.gd")
const AdventureRun = preload("res://src/adventure/adventure_run.gd")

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
		check(PetArt.KINDS.has(kind), "%s is drawn by pet_art" % kind)
		var perk = str(e["look"].get("perk", ""))
		var p = db.powers.get(perk, {})
		check(p.get("pet", false), "%s brings a pet perk (%s)" % [kind, perk])
		check(not p.get("universal", false) and not names.has(p.get("name", "")), "%s's perk is never offered and has its own name" % kind)
		names[p.get("name", "")] = true
	check(kinds.size() == PetArt.KINDS.size() and kinds.size() >= 10, "%d pets, every drawn kind listed" % kinds.size())
	check(kinds.has("pebble") and kinds.has("ripple") and kinds.has("harry"), "a penguin, an otter and Harry the hamster")
	check(pets.any(func(e): return str(e["look"].get("kind", "x")) == ""), "and a No pet choice")
	var cos = Cosmetics.new({}, null, list)
	check(cos.is_owned("pet_pebble") and cos.is_owned("pet_ripple") and not cos.is_owned("pet_cinder"), "the penguin and the otter are yours from the start")
	check(cos.equipped("pet") == "pet_pebble" and Pets.kind_of(cos) == "pebble", "new players walk with Pebble")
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
	check(fen.run_rule("price_percent") == price - 10, "Fen: shops 10% cheaper")
	var mochi = AdventureRun.new(db)
	mochi.start("base:adv_ashen_road", "base:champ_veyra", 51, {"pet": "mochi", "pet_power": "base:pet_mochi"})
	check(mochi.run_rule("heal_percent") == heal + 25, "Mochi: healers heal 25% more")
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
	check(ui.pet_bonus({}).get("pet_power", "") == "base:pet_pebble", "the pet you wear joins a new run")
	check(ui.equip_cosmetic("pet_none"), "No pet can be worn")
	check(not ui.pet_bonus({"gold": 1}).has("pet") and ui.pet_bonus({"gold": 1})["gold"] == 1, "No pet: no perk, other bonuses untouched")
	check(not ui.equip_cosmetic("pet_cinder"), "a locked pet cannot be worn")
	ui.equip_cosmetic("pet_pebble")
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
	ui.equip_cosmetic("pet_pebble")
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

func test_cosmetics_screen_shows_pets():
	var ui = make_ui(64)
	ui.menus.show_cosmetics()
	var pebble = ui.screen_root.find_child("Cosmetic_pet_pebble", true, false)
	var harry = ui.screen_root.find_child("Cosmetic_pet_harry", true, false)
	check(pebble != null and harry != null, "pets have their own row on the Cosmetics screen")
	if pebble != null:
		check(pebble.find_children("*", "Control", true, false).any(func(n): return n.get_script() == PetScript), "with the pet moving in its tile")
	ui.free()
	completed = true
