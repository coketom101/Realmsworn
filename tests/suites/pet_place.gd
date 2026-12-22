extends "res://tests/suite.gd"
# Where your pet and Posy stand in battle (Thomas, 2026-12-08 on his phone: the pet covered things; "find a space
# ... does not cover anything", then "I think right is better for pet"): src/ui/free_spot.gd finds the lowest free
# square of a corner, the pet takes the bottom right and Posy the bottom left.
const FreeSpot = preload("res://src/ui/free_spot.gd")
const BattlePet = preload("res://src/ui/battle_pet.gd")
const Cheerleader = preload("res://src/ui/cheerleader.gd")

const VIEW = Vector2(1333, 600)

func _clear(r: Rect2, solid: Array) -> bool:
	return solid.all(func(s): return not s.intersects(r))

func test_free_spot_search():
	var region = Rect2(0, 0, 200, 200)
	check(FreeSpot.find([], region, 50) == Rect2(0, 150, 50, 50), "an empty corner: the lowest, leftmost square")
	check(FreeSpot.find([], region, 50, 6.0, 6.0, true) == Rect2(150, 150, 50, 50), "or the lowest, rightmost one")
	var block = [Rect2(0, 140, 120, 60)]
	var r = FreeSpot.find(block, region, 50)
	check(r != null and _clear(r.grow(6), block) and r.position.x >= 126, "it steps past what is in the way: %s" % str(r))
	check(FreeSpot.find([Rect2(0, 0, 200, 200)], region, 50) == null, "no room: nothing")
	completed = true

func test_pet_takes_the_bottom_right():
	# a phone battle: your hand along the bottom middle, the right column's turn ring and prompt above the corner
	var solid = [Rect2(250, 519, 720, 120), Rect2(1030, 230, 140, 140), Rect2(1018, 380, 240, 40), Rect2(1080, 60, 120, 60)]
	var spot = BattlePet.pick_spot(solid, VIEW, BattlePet.PHONE_SIDES)
	check(spot != null and spot.position.x > VIEW.x * 0.6 and spot.end.y > VIEW.y * 0.8, "the pet sits low on the right: %s" % str(spot))
	check(spot != null and _clear(spot, solid) and spot.end.x <= VIEW.x and spot.end.y <= VIEW.y, "covering nothing, on the screen")
	var crowded = solid + [Rect2(VIEW.x * 0.6, VIEW.y * 0.4, VIEW.x * 0.4, VIEW.y * 0.6)]
	check(BattlePet.pick_spot(crowded, VIEW, BattlePet.PHONE_SIDES) == null, "a full corner: it goes back to its old place")
	completed = true

func test_posy_takes_the_bottom_left():
	var solid = [Rect2(24, 427, 160, 84), Rect2(24, 513, 52, 66), Rect2(250, 519, 720, 120), Rect2(24, 387, 59, 30)]
	var spot = Cheerleader.pick_spot(solid, VIEW)
	check(spot != null and spot.position.x < VIEW.x * 0.33 and _clear(spot, solid), "Posy finds room in the bottom left: %s" % str(spot))
	check(spot != null and _clear(Rect2(spot.position.x, spot.position.y - spot.size.y * 0.3, spot.size.x, spot.size.y * 1.3), solid), "with room for her head above her disc")
	completed = true

# Upright, your hero panel (its Nexus gem) fills the bottom left: she stands above the table instead, never on the gem.
func test_posy_upright_keeps_off_the_nexus_gem():
	var view = Vector2(600, 1333)
	var solid = [Rect2(24, 1166, 150, 150), Rect2(24, 972, 552, 190), Rect2(24, 368, 552, 604), Rect2(24, 66, 210, 126), Rect2(180, 1166, 416, 150)]
	var spot = Cheerleader.pick_spot(solid, view)
	check(spot != null and _clear(spot, solid) and spot.end.y <= 368, "Posy stands in the free band above the table: %s" % str(spot))
	completed = true
