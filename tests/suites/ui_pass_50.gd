extends "res://tests/suite.gd"
# UI pass 50 (2026-12-12): cosmetics tiles share out the row (fixed 196 px tiles left a third of an upright row empty).
const Cos = preload("res://src/ui/cosmetics_screen.gd")

func test_cosmetic_tiles_fill_the_row():
	check(Cos.fit_tile(532.0) == 260.0, "two tiles fill an upright row (%s)" % Cos.fit_tile(532.0))
	check(Cos.fit_tile(150.0) == Cos.TILE_W, "never under the old tile width")
	var w = Cos.fit_tile(1680.0)
	var n = int(floor((1680.0 + Cos.TILE_GAP) / (w + Cos.TILE_GAP)))
	check(w >= Cos.TILE_W and n * w + (n - 1) * Cos.TILE_GAP <= 1680.0 and 1680.0 - (n * w + (n - 1) * Cos.TILE_GAP) < n, "a PC row is filled to the pixel (%d of %s)" % [n, w])
	completed = true

func test_pet_tiles_fill_the_row():
	# UI pass 51: the Pets page's tiles widen the same way
	const PetsScreen = preload("res://src/ui/pets_screen.gd")
	var t = PetsScreen.fit_tile(PetsScreen.TILE_PHONE, 532.0)
	check(t.x == 261.0 and t.y == PetsScreen.TILE_PHONE.y, "two pet tiles fill an upright row (%s)" % t)
	check(PetsScreen.fit_tile(PetsScreen.TILE, 100.0).x == PetsScreen.TILE.x, "never under the old size")
	completed = true
