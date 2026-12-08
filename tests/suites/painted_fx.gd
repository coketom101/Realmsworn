extends "res://tests/suite.gd"
# Painted battle effects (2026-12-08, Thomas: painted VFX for the big moments, shaders for the rest):
# src/ui/vfx/painted_fx.gd plays the effects of assets/vfx/vfx.json (painted elements in assets/vfx/elements, with
# code-made stand-ins), on the 2D board and on a 3D board; battle_fx.gd calls it for hits, deaths, Nexus hits,
# level-ups, clashes, buffs, Frostbite, big spells and the finishing blow.
const Painted = preload("res://src/ui/vfx/painted_fx.gd")
const BattleFx = preload("res://src/ui/battle_fx.gd")

func test_library_is_sound():
	check(Painted.check().is_empty(), "vfx.json problems: %s" % [Painted.check()])
	for name in ["impact", "impact_big", "impact_huge", "death", "nexus_hit", "level_up", "clash", "buff", "frost",
			"big_spell", "victory", "defeat"]:
		check(Painted.has_effect(name), "battle_fx needs the %s effect" % name)
		check(Painted.duration(name, "full") > 0.0 and Painted.duration(name, "full") < 2.5, "%s is quick enough" % name)
	# every element draws something, painted or not
	for id in Painted.library()["elements"]:
		var t = Painted.texture(id)
		check(t != null and t.get_width() > 0, "%s has a picture or a stand-in" % id)
	completed = true

func test_layers_are_stable_and_follow_quality():
	var a = Painted.layers("defeat", 7, "full")
	var b = Painted.layers("defeat", 7, "full")
	check(str(a) == str(b), "same seed, same layers")
	check(str(a) != str(Painted.layers("defeat", 8, "full")), "another seed scatters differently")
	var light = Painted.layers("defeat", 7, "light")
	check(light.size() < a.size(), "light quality draws fewer scattered copies (%d < %d)" % [light.size(), a.size()])
	check(Painted.layers("defeat", 7, "off").is_empty(), "off draws nothing")
	check(not Painted.shock_of("nexus_hit", "full").is_empty() and Painted.shock_of("nexus_hit", "light").is_empty(),
		"shock rings only at full quality")
	for l in a:
		check(l.has("offset") and l.has("sheet") and typeof(l["rot"]) == TYPE_FLOAT, "layer is settled")
	completed = true

func test_painted_elements_have_prompts_and_fit():
	# a painted element is a small webp next to its stand-in; sheets keep their grid
	var dir = DirAccess.open("res://assets/vfx/elements")
	var total = 0
	if dir != null:
		for f in dir.get_files():
			if f.ends_with(".webp"):
				var id = f.get_basename()
				var generated = id.begins_with("lvl_") or id.begins_with("kwp_") or id.begins_with("fxp_")
				check(generated or Painted.library()["elements"].has(id), "%s is listed in vfx.json" % id)
				total += FileAccess.get_file_as_bytes("res://assets/vfx/elements/" + f).size()
				var imp = FileAccess.get_file_as_string("res://assets/vfx/elements/" + f + ".import")
				check(imp.contains("compress/mode=1"), "%s is imported lossy (small in the APK)" % id)
	check(total < 16 * 1024 * 1024, "painted elements stay small for the phone build (%d KB)" % (total / 1024))
	completed = true

func test_play_outside_the_tree_is_a_no_op():
	var layer = Control.new()
	check(Painted.play(layer, "impact", Vector2(10, 10), 0.0).is_empty(), "no nodes outside the scene tree")
	check(Painted.trail(layer, Vector2.ZERO, Vector2(50, 50), 0.0) == null, "no trail outside the tree")
	check(Painted.shock(layer, Vector2.ZERO, 0.0) == null, "no shock outside the tree")
	var n3 = Node3D.new()
	check(Painted.play_3d(n3, "level_up", Vector3.ZERO, 0.0).is_empty(), "3D: nothing outside the tree")
	layer.free()
	n3.free()
	completed = true

func test_materials_for_2d_and_3d():
	for l in Painted.layers("nexus_hit", 1, "full"):
		var m2 = Painted.material_for(l, false)
		var m3 = Painted.material_for(l, true)
		check(m2.shader != null and m3.shader != null and m2.shader != m3.shader, "a 2D and a 3D shader for %s" % l["el"])
		check(m2.get_shader_parameter("tex") != null, "the element picture is bound")
	completed = true

func test_boss_phase_is_planned_once():
	var before = {"units": {}, "nexus": [20, 20], "round": 2, "phase": [false, false]}
	var after = {"units": {}, "nexus": [20, 9], "round": 2, "phase": [false, true]}
	var steps = BattleFx.plan(before, after, [], "full")
	check(steps.filter(func(st): return st["anim"] == "phase" and st["side"] == 1).size() == 1, "the boss's phase change shows")
	var again = BattleFx.plan(after, after, [], "full")
	check(again.filter(func(st): return st["anim"] == "phase").is_empty(), "and only once")
	check(Painted.has_effect("boss_phase") and Painted.has_effect("boss_entrance") and Painted.has_effect("elite_entrance"), "boss effects exist")
	completed = true

func test_every_region_and_keyword_shape_has_a_painting():
	var lib = Painted.library()
	var regions = JSON.parse_string(FileAccess.get_file_as_string("res://assets/region_icons/regions.json"))["regions"]
	for r in regions:
		var sig = Painted.region_signature(r)
		check(not sig.is_empty() and lib["elements"].has(sig.get("element", "")), "%s has a painted signature (vfx.json regions)" % r)
	var shapes = {}
	for id in load("res://src/ui/keyword_sigils.gd").data().get("keywords", {}):
		shapes[str(load("res://src/ui/keyword_sigils.gd").data()["keywords"][id].get("shape", ""))] = true
	for sh in shapes:
		check(Painted.keyword_element({"shape": sh}) != "", "keyword shape %s has a painted piece (vfx.json keyword_shapes)" % sh)
	completed = true

# Batch 3 (2026-12-08, Thomas chose "all of it"): every champion levels up with its own painting, every keyword and
# card-effect kind has its own painted sigil, every region's dear spells their own moving sheet, and effects can
# throw code particles.
func test_every_champion_has_its_own_level_up_painting():
	var missing = []
	for cid in db.champions:
		var root = db.champion_root(str(db.champions[cid].get("card", "")))
		if Painted.champion_element(root) == "":
			missing.append(cid)
	check(missing.is_empty(), "champions with no level-up painting (tools/art/vfx_art.py lvl_): %s" % [missing])
	check(Painted.champion_element("") == "" and Painted.champion_element("base:no_such_card") == "", "no painting, no burst")
	var layer = Control.new()
	check(Painted.champion_burst(layer, "base:veyra", Vector2.ZERO, 0.0) == null, "nothing outside the scene tree")
	layer.free()
	var steps = BattleFx.plan({"units": {7: {"side": 0, "card": "base:veyra", "health": 3, "power": 2, "slot": 0, "max": 3, "kw": [], "status": [], "cost": 3, "champ": true, "root": "base:veyra"}}, "nexus": [20, 20], "round": 2},
		{"units": {7: {"side": 0, "card": "base:veyra_2", "health": 4, "power": 3, "slot": 0, "max": 4, "kw": [], "status": [], "cost": 3, "champ": true, "root": "base:veyra"}}, "nexus": [20, 20], "round": 2},
		[{"t": "level_up", "uid": 7, "p": 0, "card": "base:veyra_2", "from": "base:veyra"}], "full")
	var lv = steps.filter(func(st): return st["anim"] == "level_up")
	check(lv.size() == 1 and lv[0].get("root", "") == "base:veyra", "the level-up step names its champion")
	completed = true

func test_every_keyword_and_effect_has_its_own_painting():
	const Sigils = preload("res://src/ui/keyword_sigils.gd")
	var missing = []
	for id in Sigils.data().get("keywords", {}):
		var r = Sigils.recipe(id)
		if not Painted.keyword_element(r).begins_with("kwp_"):
			missing.append(id)
	for kind in Sigils.data().get("effects", {}):
		if not Painted.keyword_element(Sigils.data()["effects"][kind]).begins_with("fxp_"):
			missing.append("effect " + kind)
	check(missing.is_empty(), "keywords/effects with no own painting: %s" % [missing])
	check(Painted.keyword_element(Sigils.derived("studio:new_word")) in Painted.library()["keyword_shapes"].values(), "a studio keyword uses its shape's piece")
	completed = true

func test_regions_have_spell_sheets_and_particles_follow_quality():
	var regions = JSON.parse_string(FileAccess.get_file_as_string("res://assets/region_icons/regions.json"))["regions"]
	for r in regions:
		var el = str(Painted.region_signature(r).get("spell", ""))
		check(el != "" and Painted.library()["elements"].has(el) and Painted.library()["elements"][el].get("frames", [1, 1])[0] == 4, "%s has a spell sheet" % r)
	var full = Painted.layers("victory", 1, "full").filter(func(l): return l.has("particles"))
	var light = Painted.layers("victory", 1, "light").filter(func(l): return l.has("particles"))
	check(full.size() == 1 and light.size() == 1 and int(light[0]["particles"]) < int(full[0]["particles"]), "light quality throws fewer particles")
	for name in ["summon_heavy", "mana_refill", "shield", "death_shadow", "death_burn", "pierce", "shatter"]:
		check(Painted.has_effect(name), "the %s effect exists" % name)
	var layer = Control.new()
	check(Painted.region_spell(layer, "Frostmere", Vector2.ZERO, 0.0) == null, "nothing outside the tree")
	layer.free()
	completed = true
