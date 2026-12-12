extends "res://tests/suite.gd"
# UI pass 70 (2026-12-12): an upright phone's opening hand of four lies two a row inside the table, bigger and whole
# (four side by side overlapped at 140 px and cut each card's right edge).
const Board = preload("res://src/ui/battle_board.gd")

func test_grid_plan():
	var card = Vector2(160, 224)
	var g = Board.mulligan_grid(4, 560.0, card, 36.0, -600.0)
	check(g["cards"].size() == 4, "a place for each card")
	check(g["cards"][0].y == g["cards"][1].y and g["cards"][2].y > g["cards"][0].y + card.y, "two a row, the second row under the first's SWAP buttons")
	check(g["cards"][1].x - g["cards"][0].x >= card.x, "cards side by side never overlap")
	check(g["cards"][0].x >= 0 and g["cards"][1].x + card.x <= 560.0, "the rows fit the width")
	var odd = Board.mulligan_grid(5, 560.0, card, 36.0, -600.0)
	check(odd["cards"][4].x == floor((560.0 - card.x) / 2.0), "an odd last card sits in the middle")
	completed = true

func test_grid_card_fits_the_room():
	var big = Board.upright_grid_card(4, 1000.0, 36.0)
	check(big == Board.UPRIGHT_MULLIGAN_CARD, "a tall table takes the full size (%s)" % [big])
	var small = Board.upright_grid_card(4, 500.0, 36.0)
	var rows_h = 2 * (small.y + 10.0 + 36.0 + Board.MULLIGAN_GRID_GAP.y) - Board.MULLIGAN_GRID_GAP.y
	check(small.y < big.y and rows_h <= 500.0 + 1.0, "a shorter table shrinks the cards to fit (%s, %d)" % [small, rows_h])
	check(abs(small.x / small.y - big.x / big.y) < 0.02, "the cards keep their shape")
	completed = true
