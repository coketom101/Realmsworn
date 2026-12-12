extends "res://tests/suite.gd"
# UI pass 71 (2026-12-12): a world map place shows its progress as a small pill filled as far as the place is done.
const WorldMapView = preload("res://src/ui/world_map_view.gd")

func test_progress_part():
	check(WorldMapView.Pin.progress_part("0/10") == 0.0, "nothing done")
	check(abs(WorldMapView.Pin.progress_part("1/4") - 0.25) < 0.001, "a quarter")
	check(WorldMapView.Pin.progress_part("4/4") == 1.0, "all done")
	check(WorldMapView.Pin.progress_part("9/4") == 1.0, "never past full")
	check(WorldMapView.Pin.progress_part("2/0") == 0.0 and WorldMapView.Pin.progress_part("new") == 0.0, "other text: no fill")
	completed = true
