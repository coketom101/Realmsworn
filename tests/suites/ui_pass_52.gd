extends "res://tests/suite.gd"
# UI pass 52 (2026-12-12): the Weekly Cache page as an ember track and tier tiles (was a bar and "[x] Tier n" text
# lines), and the Treasure Vault as a grid of treasure tiles that fills each row (was one thin row per treasure).
const Cache = preload("res://src/ui/cache_screen.gd")
const TreasureUI = preload("res://src/ui/treasure_ui.gd")

func test_cache_tiers_as_tiles():
	check(Cache.tier_columns(552.0) == 2 and Cache.tier_columns(1200.0) == 3 and Cache.tier_columns(200.0) == 2, "two tiles a row upright, three on PC")
	var ui = make_ui(52)
	var v = ui.vault()
	v.refresh(ui.local_now())
	var keep = v.state().duplicate(true)
	v.state()["points"] = 150
	v.state()["sealed"] = [{"week": v.state()["week"], "points": 230, "tier": 4}]
	ui.menus.show_cache()
	var grid = ui.screen_root.find_child("CacheTiers", true, false)
	check(grid != null and grid.get_child_count() == v.rules()["tiers"].size(), "a tile for every tier")
	var track = ui.screen_root.find_child("CacheTrack", true, false)
	check(track != null and track.points == 150 and track.marks.size() == v.rules()["tiers"].size(), "the ember track knows the tiers")
	var t4 = ui.screen_root.find_child("CacheTier3", true, false)
	check(t4 != null and _has_text(t4, "NEXT") and _has_text(ui.screen_root.find_child("CacheTier0", true, false), "REACHED"), "reached and next tiers are marked")
	check(ui.screen_root.find_child("CacheSealed0", true, false) != null and ui.screen_root.find_child("Open0", true, false) != null, "the sealed cache is a panel with Open")
	check(not _has_text(ui.screen_root, "[x]"), "no text check boxes left")
	check(_has_text(ui.screen_root, "1 star crystal") and not _has_text(ui.screen_root, "1 star crystals"), "one of a thing reads singular")
	profile_restore(ui, keep)
	completed = true

func test_vault_tiles_fill_the_row():
	var c = TreasureUI.vault_cell(532.0)
	check(c.x == 260.0, "two treasure tiles fill an upright row (%s)" % c)
	check(TreasureUI.vault_cell(100.0).x == TreasureUI.VAULT_TILE_W, "never under the tile width")
	var w = TreasureUI.vault_cell(1680.0).x
	var n = int(floor((1680.0 + TreasureUI.VAULT_GAP) / (w + TreasureUI.VAULT_GAP)))
	check(1680.0 - (n * w + (n - 1) * TreasureUI.VAULT_GAP) < n, "a PC row is filled (%d of %s)" % [n, w])
	check(TreasureUI.vault_cell(1680.0, true).y > TreasureUI.vault_cell(1680.0).y, "phone tiles leave room for the taller button")
	completed = true

func profile_restore(ui, keep):
	ui.vault().profile["vault"] = keep
	ui.save_profile()

func _has_text(root, t) -> bool:
	if root == null:
		return false
	if root is Label and str(root.text).contains(t):
		return true
	for k in root.get_children():
		if _has_text(k, t):
			return true
	return false
