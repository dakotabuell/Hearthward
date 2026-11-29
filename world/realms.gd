class_name Realms
extends RefCounted
## Realms and kingdoms (docs/humans-plan.md, Phase 8). A realm is a town with no overlord,
## its capital, and the towns that pay it tribute, its vassals (Towns.overlord; a vassal's
## own vassals go free, so a realm is never deeper than that). A capital ruled by a chief
## that knows kingship, with KINGDOM_VASSALS vassals or more, proclaims a kingdom named
## after it (Towns.kingdom_since), and its chief is crowned. A kingdom ends when its capital
## submits to another realm or is no more.
##
## A realm fights as one: its strength in war counts LEVY_SHARE of each vassal's, and its
## armies (Armies) are raised from its towns.

const KINGDOM_VASSALS := 3
## A king's rule is this much more accepted (Leaders' legitimacy).
const KING_LEGITIMACY := 10.0
## A vassal's strength counts this much in its realm's, and sends this share of its men to
## its realm's armies.
const LEVY_SHARE := 0.5


## Counts each town's vassals (Towns.vassal_count). Each month, and when a world is made or
## loaded.
static func count_vassals(world: WorldData) -> void:
	var towns := world.towns
	towns.vassal_count.fill(0)
	for t in towns.culture.size():
		var lord := towns.overlord[t]
		if towns.culture[t] >= 0 and lord >= 0:
			towns.vassal_count[lord] += 1


## The capital of the realm town `t` belongs to: its overlord, or itself. (Should a vassal's
## overlord have come to pay tribute itself, the one it pays: a realm's vassals are all its
## capital's, but for a moment.)
static func capital(towns: Towns, t: int) -> int:
	for k in 4:
		if towns.overlord[t] < 0:
			return t
		t = towns.overlord[t]
	return t


## The towns of a realm: its capital, then its vassals.
static func towns_of(world: WorldData, capital_town: int) -> PackedInt32Array:
	var towns := world.towns
	var found := PackedInt32Array([capital_town])
	for t in towns.culture.size():
		if towns.overlord[t] == capital_town and towns.culture[t] >= 0:
			found.append(t)
	return found


## A realm's strength in war: its capital's, and LEVY_SHARE of each vassal's.
static func strength(world: WorldData, capital_town: int) -> float:
	var total := Diplomacy.strength(world, capital_town)
	if world.towns.vassal_count[capital_town] > 0:
		for v in towns_of(world, capital_town):
			if v != capital_town:
				total += LEVY_SHARE * Diplomacy.strength(world, v)
	return total


static func is_kingdom(towns: Towns, t: int) -> bool:
	return towns.kingdom_since[t] >= 0


## "the Kingdom of Ostra", or the capital's name for a realm that isn't a kingdom.
static func realm_name(world: WorldData, capital_town: int) -> String:
	if is_kingdom(world.towns, capital_town):
		return "the Kingdom of " + world.towns.town_name[capital_town]
	return world.towns.town_name[capital_town]


## What a town's ruler is called: king or queen in a kingdom's capital, otherwise chief.
static func ruler_title(world: WorldData, t: int) -> String:
	if not is_kingdom(world.towns, t):
		return "chief"
	var i := world.towns.leader[t]
	return "queen" if i >= 0 and world.people.male[i] == 0 else "king"


## A capital that has come to rule enough towns, and knows kingship, proclaims a kingdom.
static func monthly(world: WorldData, t: int, day: int) -> void:
	var towns := world.towns
	if towns.overlord[t] >= 0 or towns.kingdom_since[t] >= 0 or towns.vassal_count[t] < KINGDOM_VASSALS \
			or not towns.knows(t, Knowledge.Tech.KINGSHIP) or Leaders.rule(towns, t) != Leaders.Rule.CHIEF:
		return
	var ruler := towns.leader[t]
	if ruler < 0 or world.people.town[ruler] != t:
		return  # Waiting for a chief.
	towns.kingdom_since[t] = day
	world.chronicle.add(day, Chronicle.Kind.KINGDOM, "%s was crowned %s of %s, ruling %d towns of the %s: the Kingdom of %s." % [
			world.people.names[ruler], ruler_title(world, t), towns.town_name[t], towns.vassal_count[t] + 1,
			world.cultures.people_name(towns.culture[t]), towns.town_name[t]], t)


## A kingdom's capital has submitted to another realm, `to`: the kingdom ends.
static func fall(world: WorldData, t: int, to: int, day: int) -> void:
	var towns := world.towns
	if towns.kingdom_since[t] < 0:
		return
	towns.kingdom_since[t] = -1
	world.chronicle.add(day, Chronicle.Kind.KINGDOM, "The Kingdom of %s fell to %s." % [towns.town_name[t],
			realm_name(world, capital(towns, to))], t)


## For the town panel: "Kingdom of Ostra, since year 112: 5 towns, 412 people", "Vassal of
## Ostra (the Kingdom of Ostra)", "Rules 2 towns", or empty for a town on its own.
@warning_ignore("integer_division")
static func describe(world: WorldData, t: int) -> String:
	var towns := world.towns
	var lord := towns.overlord[t]
	if lord >= 0:
		return "Vassal of %s%s" % [towns.town_name[lord], " (%s)" % realm_name(world, lord) if is_kingdom(towns, lord)
				else ""]
	if towns.vassal_count[t] == 0:
		return ""
	var realm := towns_of(world, t)
	var people := 0
	for o in realm:
		people += towns.size[o]
	if is_kingdom(towns, t):
		return "Kingdom of %s, since year %d: %d towns, %d people" % [towns.town_name[t],
				towns.kingdom_since[t] / WorldData.DAYS_PER_YEAR + 1, realm.size(), people]
	return "Rules %d %s: %d people" % [realm.size() - 1, "town" if realm.size() == 2 else "towns", people]
