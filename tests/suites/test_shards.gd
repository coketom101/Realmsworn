extends "res://tests/suite.gd"
# GitHub runs the Godot tests as parts side by side (TEST_SHARD=<part>/<parts>, tests/run_tests.gd): the parts
# together must run every test and every suite file exactly once, and a run without TEST_SHARD runs everything.

func test_parts_cover_every_entry_once():
	for parts in [1, 2, 3, 4, 7]:
		var sizes = []
		for part in range(1, parts + 1):
			sizes.append(0)
		for index in range(300):
			var holders = 0
			for part in range(1, parts + 1):
				if runner.shard_has(index, part, parts):
					holders += 1
					sizes[part - 1] += 1
			if holders != 1:
				check(false, "entry %d of a %d-part run is in %d parts" % [index, parts, holders])
		check(sizes.max() - sizes.min() <= 1, "%d parts share the entries evenly: %s" % [parts, str(sizes)])
	check(runner.shard_has(5, 0, 0) and runner.shard_has(5, 1, 1), "no parts asked for: everything runs")
	check(runner.shard_has(0, 9, 3) == runner.shard_has(0, 3, 3), "a part number past the end counts as the last part")
	completed = true
