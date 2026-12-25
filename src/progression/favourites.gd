extends RefCounted
# Favourite champions (Thomas, 2026-12-25): marked with the heart on a champion's page or its portrait in the roster, they
# stand first in every list a champion is chosen from (MenuScreens.shown_champions). Kept in profile["favourites"], a
# list of champion ids in the order they were marked; ids of packs that are switched off stay and simply don't show.
const KEY = "favourites"

static func ids(profile) -> Array:
	return profile.get(KEY, []) if profile != null else []

static func has(profile, champ_id) -> bool:
	return ids(profile).has(champ_id)

# Marks or unmarks a champion; true when it is a favourite now.
static func toggle(profile, champ_id) -> bool:
	if not profile.has(KEY):
		profile[KEY] = []
	if profile[KEY].has(champ_id):
		profile[KEY].erase(champ_id)
		return false
	profile[KEY].append(champ_id)
	return true

# `list` with the favourites first, both parts in the order they came.
static func first(profile, list: Array) -> Array:
	var own = ids(profile)
	if own.is_empty():
		return list
	return list.filter(func(id): return own.has(id)) + list.filter(func(id): return not own.has(id))
