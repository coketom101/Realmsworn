extends RefCounted
# Where an adventure's stops sit on the map (2026-12-07, map redesign). Content gives every stop a column (x, how far
# along the road it is) and a row (y); hand-tuned and generated maps alike ended up with roads that cross each other
# and stops far off the road (the trader of every base adventure sat two rows under the rest). Here the columns stay,
# and the stops of each column are put in the order that crosses the fewest roads (barycentre sweeps, the usual way
# layered graphs are drawn), spaced evenly and centred on the road's middle line.
# Pure data: arrange(nodes, opts) -> {id: Vector2(column, lane)} with lanes centred on 0 (fractions when a column has
# an even number of stops). The map screen turns columns and lanes into pixels for either direction.
# An adventure with "map_layout": "manual" (studio adventures, which are placed by hand) keeps its own rows.

const SWEEPS = 6

static func manual(adv: Dictionary) -> bool:
	return str(adv.get("map_layout", "")) == "manual" or str(adv.get("id", "")).begins_with("custom:")

static func arrange(nodes: Array, adv: Dictionary = {}) -> Dictionary:
	var out = {}
	if manual(adv):
		var lo = INF
		var hi = -INF
		for n in nodes:
			lo = min(lo, float(n.get("y", 0)))
			hi = max(hi, float(n.get("y", 0)))
		var mid = (lo + hi) / 2.0 if not nodes.is_empty() else 0.0
		for n in nodes:
			out[n["id"]] = Vector2(float(n.get("x", 0)), float(n.get("y", 0)) - mid)
		return out
	var ids = {}
	for n in nodes:
		ids[n["id"]] = n
	# columns, each in the content's own row order to start with
	var cols = {}
	for n in nodes:
		var x = int(n.get("x", 0))
		if not cols.has(x):
			cols[x] = []
		cols[x].append(n)
	var keys = cols.keys()
	keys.sort()
	for x in keys:
		cols[x].sort_custom(func(a, b): return [float(a.get("y", 0)), str(a["id"])] < [float(b.get("y", 0)), str(b["id"])])
	var parents = {}
	for n in nodes:
		for nxt in n.get("next", []):
			if ids.has(nxt):
				if not parents.has(nxt):
					parents[nxt] = []
				parents[nxt].append(n["id"])
	var lane = {}
	_lanes(cols, keys, lane)
	var best = lane.duplicate()
	var best_cross = crossings(nodes, lane)
	for sweep in range(SWEEPS):
		var forward = sweep % 2 == 0
		var order = keys.duplicate()
		if not forward:
			order.reverse()
		for x in order:
			var col = cols[x]
			var bary = {}
			for i in range(col.size()):
				var n = col[i]
				var near = parents.get(n["id"], []) if forward else n.get("next", []).filter(func(v): return ids.has(v))
				var sum = 0.0
				var k = 0
				for v in near:
					if lane.has(v):
						sum += lane[v]
						k += 1
				bary[n["id"]] = [sum / k if k > 0 else lane[n["id"]], i]
			col.sort_custom(func(a, b): return bary[a["id"]] < bary[b["id"]])
			_lanes(cols, [x], lane)
		var cross = crossings(nodes, lane)
		if cross < best_cross:
			best_cross = cross
			best = lane.duplicate()
	for n in nodes:
		out[n["id"]] = Vector2(float(int(n.get("x", 0))), best[n["id"]])
	return out

static func _lanes(cols, keys, lane):
	for x in keys:
		var col = cols[x]
		for i in range(col.size()):
			lane[col[i]["id"]] = i - (col.size() - 1) / 2.0

# How many pairs of roads cross between neighbouring columns (roads that skip columns count by their ends).
static func crossings(nodes: Array, lane: Dictionary) -> int:
	var cols = {}
	for n in nodes:
		cols[n["id"]] = int(n.get("x", 0))
	var edges = []
	for n in nodes:
		for nxt in n.get("next", []):
			if lane.has(nxt) and lane.has(n["id"]):
				edges.append([cols[n["id"]], lane[n["id"]], cols[nxt], lane[nxt]])
	var count = 0
	for i in range(edges.size()):
		for j in range(i + 1, edges.size()):
			var a = edges[i]
			var b = edges[j]
			if a[0] != b[0] or a[2] != b[2]:
				continue
			if (a[1] - b[1]) * (a[3] - b[3]) < 0:
				count += 1
	return count
