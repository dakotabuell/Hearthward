class_name Decorations
extends RefCounted
## What a town puts up in its square for its people's cheer and its rulers' glory (docs/
## humans-plan.md, Phase 10, part 5). A town that knows town planning, grown to three rings
## and 100 people (fewer or more as its ways bend it), paves a square round its fire (Roads,
## TownPlans.lays_square); once it knows masonry, with its square paved in stone, it puts up
## one of each Kind there, on the paved square itself, so it takes no room from its houses
## (spot):
##
## - a FOUNTAIN, water for all in the square, which cheers its people (FOUNTAIN_CHEER:
##   Unrest.cheer_of);
## - a STATUE of its chief, once they've ruled it STATUE_REIGN years, which lends its rule
##   legitimacy (STATUE_LEGITIMACY: Leaders._drift);
## - a MONUMENT to its victories, once it's a realm's capital with MONUMENT_GLORY (Realms:
##   battles and sieges won lately), which holds the realm together after the glory has faded
##   (MONUMENT_COHESION: Realms.cohesion_reasons).
##
## None is solid: people walk round them across the square. A statue and a monument stand on
## when the town is gone (Towns.LEFT_STANDING); a fountain falls into ruin (Towns.LASTING).

enum Kind { FOUNTAIN, STATUE, MONUMENT }
## Each Kind's WorldData.Structure.
const BUILT_AS: Array[int] = [WorldData.Structure.FOUNTAIN, WorldData.Structure.STATUE, WorldData.Structure.MONUMENT]
## The purpose each Kind is built for, as a town's leanings weigh it (Leanings.Choice).
const CHOICES: Array[int] = [Leanings.Choice.BUILD_CHEER, Leanings.Choice.BUILD_PRESTIGE,
		Leanings.Choice.BUILD_PRESTIGE]
## How much one matters to a town weighing what to build (Towns.choose_building): a little
## less than its temple's modules.
const PRIORITY := 0.35
## What each does (see the top).
const FOUNTAIN_CHEER := 5.0
const STATUE_LEGITIMACY := 5.0
const MONUMENT_COHESION := 5.0
## What a town needs for a statue (its chief's years in power: as many as go on adding to
## their legitimacy, Leaders.MOST_REIGN), and its realm for a monument (History.glory: three
## battles or sieges won within a year and a half, about).
const STATUE_REIGN := 10
const MONUMENT_GLORY := 12.0


## The Kind a building (a WorldData.Structure) is, or -1 if it's none.
static func kind_of(built: int) -> int:
	return BUILT_AS.find(built)


## Whether town `t` has a Kind standing in its square (Towns._count_buildings).
static func has(towns: Towns, t: int, kind: int) -> bool:
	return towns._decorations[t] & (1 << kind) != 0


## Whether town `t` has a square paved in stone round its fire to put them in: it lays one
## (TownPlans.lays_square), and knows masonry.
static func can_adorn(world: WorldData, t: int) -> bool:
	return TownPlans.lays_square(world, t) and world.towns.knows(t, Knowledge.Tech.MASONRY)


## What town `t` wants for its square, appended to `kinds` with what each scores in `scores`
## (as Towns.wanted_buildings): each Kind it hasn't, as it can (see the top).
static func wanted(world: WorldData, t: int, kinds: Array[int], scores: Array[float],
		lean: PackedFloat64Array) -> void:
	var towns := world.towns
	if not can_adorn(world, t):
		return
	if not has(towns, t, Kind.FOUNTAIN):
		Towns._want(kinds, scores, lean, WorldData.Structure.FOUNTAIN, PRIORITY, CHOICES[Kind.FOUNTAIN])
	if not has(towns, t, Kind.STATUE) and Leaders.rule(towns, t) == Leaders.Rule.CHIEF \
			and world.day - towns.leader_since[t] >= STATUE_REIGN * WorldData.DAYS_PER_YEAR:
		Towns._want(kinds, scores, lean, WorldData.Structure.STATUE, PRIORITY, CHOICES[Kind.STATUE])
	var r := History.realm_of(world, t)
	if not has(towns, t, Kind.MONUMENT) and r >= 0 and world.history.glory[r] >= MONUMENT_GLORY:
		Towns._want(kinds, scores, lean, WorldData.Structure.MONUMENT, PRIORITY, CHOICES[Kind.MONUMENT])


## Where town `t` would put one up: a tile of its square (next to its fire) paved in stone,
## with nothing on it; one its streets don't run on out from first, so they stay clear. -1 if
## there's none.
static func spot(world: WorldData, t: int) -> int:
	var home := world.towns.home[t]
	var street := -1
	for direction in 6:
		var at := world.neighbour_table[home * 6 + direction]
		if at < 0 or world.roads[at] & Roads.KIND != Roads.Kind.STONE or world.structure[at] != WorldData.Structure.NONE:
			continue
		var on := world.neighbour_table[at * 6 + direction]
		if on < 0 or world.roads[on] & Roads.KIND == 0:
			return at
		if street < 0:
			street = at
	return street


## How the chronicle tells of town `t` putting one up (`built`): "Ostra raised a statue of
## Tamo, their chief, in their square."
static func told(world: WorldData, t: int, built: int) -> String:
	var towns := world.towns
	var name := towns.town_name[t]
	match built:
		WorldData.Structure.FOUNTAIN:
			return "%s built a fountain in their square." % name
		WorldData.Structure.STATUE:
			var ruler := towns.leader[t]
			if ruler >= 0 and ruler < world.people.slot_count() and world.people.town[ruler] == t:
				return "%s raised a statue of %s, their %s, in their square." % [name, world.people.names[ruler],
						Realms.ruler_title(world, t)]
			return "%s raised a statue of their %s in their square." % [name, Realms.ruler_title(world, t)]
	return "%s raised a monument to their victories in their square." % name
