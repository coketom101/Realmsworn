extends RefCounted
# Map fog (2026-12-11, Thomas picked "on by default" after the study of runs at every star level): stops farther
# than your sight from where you are, or have been, show as unknown on the adventure map. Bosses and power stops
# always show, and so do a grudge foe (src/adventure/grudges.gd), an Echo (echoes.gd) and fresh tracks. Sight is BASE_SIGHT steps plus the run's "vision" (champion levels, powers and relics may add it).
# Display only: it never changes which stops are open, so saved runs, sims and run codes are unchanged.
# Setting "map_fog" (on by default) turns it off; guided runs never have it.

const Bounties = preload("res://src/progression/bounties.gd")
const BASE_SIGHT = 2
const ALWAYS_SHOWN = ["boss", "power"]

static func sight(state: Dictionary) -> int:
	return BASE_SIGHT + max(0, int(state.get("vision", 0)))

static func always_shown(n: Dictionary) -> bool:
	return str(n.get("type", "")) in ALWAYS_SHOWN or n.has("grudge") or n.has("echo")

# Ids of the stops hidden in fog: {id: true}. Distances count steps along the road from where you stand and every
# stop you have finished (so side roads you passed stay as you saw them); the first stops are one step away.
static func fogged(adv: Dictionary, state: Dictionary) -> Dictionary:
	var out = {}
	if state.has("guided"):
		return out
	var nodes = {}
	for n in adv.get("nodes", []):
		nodes[str(n["id"])] = n
	var dist = {}
	var queue = []
	for id in state.get("completed", []) + ([state["position"]] if str(state.get("position", "")) != "" else []):
		if nodes.has(str(id)) and not dist.has(str(id)):
			dist[str(id)] = 0
			queue.append(str(id))
	for id in adv.get("start", {}).get("nodes", []):
		if nodes.has(str(id)) and not dist.has(str(id)):
			dist[str(id)] = 1
	# starts at distance 1 go after the distance-0 stops so the walk stays in order
	for id in adv.get("start", {}).get("nodes", []):
		if dist.get(str(id), -1) == 1 and not queue.has(str(id)):
			queue.append(str(id))
	while not queue.is_empty():
		var id = queue.pop_front()
		for nx in nodes[id].get("next", []):
			nx = str(nx)
			if nodes.has(nx) and not dist.has(nx):
				dist[nx] = int(dist[id]) + 1
				queue.append(nx)
	var see = sight(state)
	var scouted = str(state.get("scouted", ""))
	if nodes.has(scouted):   # the camp's scouts saw the whole road up to that boss
		see = max(see, int(dist.get(scouted, 0)))
	for id in nodes:
		if always_shown(nodes[id]) or Bounties.tracks_at(state, id) != "":   # (fresh tracks: a monster bounty)
			continue
		if not dist.has(id) or int(dist[id]) > see:
			out[id] = true
	return out
