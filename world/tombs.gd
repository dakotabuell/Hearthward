class_name Tombs
extends RefCounted
## Rulers' tombs (docs/humans-plan.md, Phase 10, part 5). Each ruling house has one tomb
## (WorldData.house_tomb), where its dead are laid. The town it rules raises it when the
## first of its chiefs dies in power (died, Towns.tomb_owed): a BARROW, earth heaped over a
## chamber, or, once the town knows masonry, with stone near its camp, a stone TOMB. A house
## that comes to rule a kingdom rebuilds its tomb as a ROYAL_TOMB, in place, as a temple grows.
##
## A tomb stands a little way off, past the town's rings, on open ground among or beyond its
## fields (spot): on a rise if there's one, and beside the tombs there already, so a town that
## has had several houses has a burial ground. While it stands, the house ruling the town
## holds it the more firmly (legitimacy: Leaders._drift), whatever its fortunes. It outlasts
## its house: a barrow stands on when its town is gone, as standing stones do
## (Towns.LEFT_STANDING), and a tomb falls into a ruin that lasts longer than any other
## (WorldSimulation.RUIN_LASTS).

## The tombs, by WorldData.Structure: a barrow, a stone tomb and a royal tomb.
const KINDS: Array[int] = [WorldData.Structure.BARROW, WorldData.Structure.TOMB, WorldData.Structure.ROYAL_TOMB]
## The legitimacy a ruling house's barrow or tomb lends it, and its royal tomb.
const LEGITIMACY := 5.0
const ROYAL_LEGITIMACY := 10.0
## How much an owed tomb matters to a town weighing what to build (Towns.choose_building):
## more than a drying rack or a pen, less than a workshop.
const PRIORITY := 0.6
## How the chronicle tells of each (with the town's name before it and the house's after).
const TOLD := {
	WorldData.Structure.BARROW: "raised a barrow for the dead of",
	WorldData.Structure.TOMB: "built a stone tomb for the dead of",
	WorldData.Structure.ROYAL_TOMB: "rebuilt the tomb of",
}


## Whether a building (a WorldData.Structure) is a tomb.
static func is_tomb(built: int) -> bool:
	return built == WorldData.Structure.BARROW or built == WorldData.Structure.TOMB \
			or built == WorldData.Structure.ROYAL_TOMB


## The tile of house `house`'s tomb, if one stands there (or -1).
static func of_house(world: WorldData, house: int) -> int:
	if house < 0 or house >= world.house_tomb.size():
		return -1
	var at := world.house_tomb[house]
	return at if at >= 0 and is_tomb(world.structure[at]) else -1


## Town `t`'s leader has died: under chiefs, if its ruling house has no tomb, it owes them one.
static func died(world: WorldData, t: int) -> void:
	var towns := world.towns
	var house := towns.ruling_house[t]
	if house >= 0 and Leaders.rule(towns, t) == Leaders.Rule.CHIEF and of_house(world, house) < 0:
		towns.tomb_owed[t] = house


## The legitimacy town `t`'s ruling house has from its tomb (Leaders._drift).
static func legitimacy(world: WorldData, t: int) -> float:
	var at := of_house(world, world.towns.ruling_house[t])
	if at < 0:
		return 0.0
	return ROYAL_LEGITIMACY if world.structure[at] == WorldData.Structure.ROYAL_TOMB else LEGITIMACY


## What town `t` wants for its ruling house's tomb, appended to `kinds` with what each scores
## in `scores` (as Towns.wanted_buildings): the tomb it owes them, of stone once it knows
## masonry with stone near its camp, or else a barrow; and as a kingdom's capital (and so
## its house a royal house), its house's tomb rebuilt as a royal tomb (minus ROYAL_TOMB: see
## outdated), once it knows masonry.
static func wanted(world: WorldData, t: int, kinds: Array[int], scores: Array[float],
		lean: PackedFloat64Array) -> void:
	var towns := world.towns
	var house := towns.ruling_house[t]
	if house < 0:
		return
	var masonry := towns.knows(t, Knowledge.Tech.MASONRY) and not towns._stones[t].is_empty()
	if towns.tomb_owed[t] == house and of_house(world, house) < 0:
		Towns._want(kinds, scores, lean, WorldData.Structure.TOMB if masonry else WorldData.Structure.BARROW,
				PRIORITY, Leanings.Choice.BUILD_PRESTIGE)
	elif masonry and towns.kingdom_since[t] >= 0 and outdated(world, t) >= 0:
		Towns._want(kinds, scores, lean, -WorldData.Structure.ROYAL_TOMB, Towns.PRIORITY_PRESTIGE,
				Leanings.Choice.BUILD_PRESTIGE)


## The tile of town `t`'s ruling house's tomb to rebuild as a royal tomb: its barrow or stone
## tomb, if it stands among the town's fields. -1 if there's none.
static func outdated(world: WorldData, t: int) -> int:
	var towns := world.towns
	var at := of_house(world, towns.ruling_house[t])
	if at < 0 or world.structure[at] == WorldData.Structure.ROYAL_TOMB \
			or PathFinder.distance(world, towns.home[t], at) > towns.field_far(t):
		return -1
	return at


## Where town `t` would raise a tomb: open ground (Towns.sowable, off its roads) from
## field_near to field_far of its fire, on the land it stands on; beside another tomb if
## there is one, so its tombs make a burial ground, and on a hill if there's one, nearest
## first. -1 if there's none.
static func spot(world: WorldData, t: int) -> int:
	var towns := world.towns
	var home := towns.home[t]
	var regions := world.ensure_regions()
	var best := -1
	var best_score := -1
	for i in Towns._tiles_within(world, home, towns.field_far(t)):
		if PathFinder.distance(world, home, i) < towns.field_near(t) or world.roads[i] != 0 \
				or regions[i] != regions[home] or not Towns.sowable(world, i):
			continue
		var score := 2 if world.terrain[i] == WorldData.Terrain.HILLS else 0
		for next in Towns._around(world, i):
			if is_tomb(world.structure[next]):
				score += 4
				break
		if score > best_score:
			best_score = score
			best = i
	return best


## Town `t` has finished building a tomb (`built`) on tile `at` for its ruling house: it's
## the house's tomb from now on, and the chronicle tells of it.
static func built(world: WorldData, t: int, built: int, at: int, day: int) -> void:
	var towns := world.towns
	var house := towns.ruling_house[t]
	if house < 0:
		return
	if world.house_tomb.size() < world.houses.size():
		var had := world.house_tomb.size()
		world.house_tomb.resize(world.houses.size())
		for h in range(had, world.houses.size()):
			world.house_tomb[h] = -1
	for h in world.house_tomb.size():
		if world.house_tomb[h] == at:
			world.house_tomb[h] = -1  # (A tomb of a house long gone, crumbled, and built over.)
	world.house_tomb[house] = at
	if towns.tomb_owed[t] == house:
		towns.tomb_owed[t] = -1
	var line := "%s %s %s" % [towns.town_name[t], TOLD[built], Leaders.house_name(world, house)]
	if built == WorldData.Structure.ROYAL_TOMB:
		line += " as a royal tomb"
	world.chronicle.add(day, Chronicle.Kind.BUILT, line + ".", t)
