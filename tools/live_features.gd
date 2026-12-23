extends RefCounted
# Everything the real game has switched on, for tools that play it. Each newer feature asks main.<feature>_live and
# stays off for tools and tests while that is null, so a bot that doesn't set them plays a game no player sees. The
# switches are found by their name, so a feature added later is covered by itself.

# Every main.<feature>_live. `skip`: names (without "_live") to leave as they are.
static func switches(ui, skip := []) -> Array:
	var out = []
	for p in ui.get_property_list():
		var n = str(p["name"])
		if n.ends_with("_live") and not skip.has(n.trim_suffix("_live")):
			out.append(n)
	return out

# Turns them all on. Without `ladder` a new profile has everything open at once; with it, features and places open win
# by win, as for a new player.
static func turn_on(ui, ladder := false, skip := []) -> Array:
	var all = switches(ui, skip)
	for n in all:
		ui.set(n, true)
	ui.ladder_live = ladder
	return all
