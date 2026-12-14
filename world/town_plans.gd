class_name TownPlans
extends RefCounted
## How towns use their room, and grow when it runs out (docs/humans-plan.md, "Towns that grow
## into cities", part 1).
##
## A settled town builds in the rings round its fire (Towns.radius): its homes, workshops,
## wells and public buildings. Its barns, pens, storage pits, drying racks and smelter go out
## past them, in its yards (YARDS): the first YARD_RINGS rings of its fields, on open ground or
## on a field cleared for them (yard_spot). One still standing within its rings (built there
## before, or grown over as the town grew) is moved out when the town needs the room
## (movable): taken down for what it builds there, and built again in its yards.
##
## A village short of shelter with no room left in its rings grows another ring (grow), once
## it has GROW_LEAST people, in winter, once its harvest is in: the fields there go back to
## bare ground, and its fields move out with it. Its size, not its rings, makes it a village, a
## town or a city (town_word).

## What goes in a town's yards, and how many rings of its fields they take.
const YARDS: Array[int] = [WorldData.Structure.BARN, WorldData.Structure.PEN, WorldData.Structure.STORAGE_PIT,
		WorldData.Structure.DRYING_RACK, WorldData.Structure.SMELTER]
const YARD_RINGS := 2
## What stands in a town's yards (YARDS, and the racks and pits left damaged there), counted as
## the town's as far out as its yards reach (yard_far).
const YARD_KINDS: Array[int] = [WorldData.Structure.BARN, WorldData.Structure.PEN, WorldData.Structure.STORAGE_PIT,
		WorldData.Structure.DRYING_RACK, WorldData.Structure.SMELTER, WorldData.Structure.DAMAGED_RACK,
		WorldData.Structure.DAMAGED_PIT]
## What a town moves out of its rings for the room, the least loss first: a rack or pit left
## damaged, a rack, a pit, a pen, a smelter, a barn.
const MOVED_OUT: Array[int] = [WorldData.Structure.DAMAGED_RACK, WorldData.Structure.DAMAGED_PIT,
		WorldData.Structure.DRYING_RACK, WorldData.Structure.STORAGE_PIT, WorldData.Structure.PEN,
		WorldData.Structure.SMELTER, WorldData.Structure.BARN]
## The people a village needs before it grows a third ring, and a fourth (Roads.MOST_RADIUS).
const GROW_LEAST: Array[int] = [40, 100]
## The season (WorldData.season) a village grows in: winter, once its harvest is in, so the
## fields it builds out over have nothing growing in them, and it sows new ground further out
## in spring.
const GROWS_IN := 3
## A village of TOWN_SIZE people is a town (a planned one paves a square round its fire:
## Roads), and one of CITY_SIZE a city (a planned one of four rings lays six streets).
const TOWN_SIZE := 100
const CITY_SIZE := 250


## What a settled town is called by its size: a village, a town, or a city.
static func town_word(towns: Towns, t: int) -> String:
	if towns.size[t] >= CITY_SIZE:
		return "city"
	return "town" if towns.size[t] >= TOWN_SIZE else "village"


## Whether town `t` lays a square round its fire (Roads._plan_streets), and puts up a fountain,
## statue or monument there (Decorations): it knows town planning, builds in more than its
## first rings, and has TOWN_SIZE people.
static func lays_square(towns: Towns, t: int) -> bool:
	return towns.knows(t, Knowledge.Tech.TOWN_PLANNING) and towns.radius[t] > Towns.BASE_RADIUS \
			and towns.size[t] >= TOWN_SIZE


## Whether a building (a WorldData.Structure) goes in a town's yards.
static func in_yards(built: int) -> bool:
	return YARDS.has(built)


## How far out from its fire town `t`'s yards reach.
static func yard_far(towns: Towns, t: int) -> int:
	return towns.radius[t] + YARD_RINGS


## Where town `t` puts what goes in its yards (YARDS): past its rings, in the first YARD_RINGS
## rings of its fields, on its own land and off its roads; beside what stands in its yards
## already where it can, so they make a farmyard; nearest first, and on open ground before a
## fallow field (cleared as the site begins: Towns._begin_site). Never on the tiles straight out from
## its fire, where its roads to other towns leave it (Roads._edge_toward). -1 if there's none.
static func yard_spot(world: WorldData, t: int) -> int:
	var towns := world.towns
	var home := towns.home[t]
	var reach := towns.radius[t]
	var regions := world.ensure_regions()
	var straight := _straight_out(world, home, reach + 1, reach + YARD_RINGS)
	var best := -1
	var best_score := -1
	for i in Towns._tiles_within(world, home, reach + YARD_RINGS):
		if world.structure[i] != WorldData.Structure.NONE or world.roads[i] != 0 or regions[i] != regions[home]:
			continue
		var open := Towns._open(world, i)
		if not open and (world.terrain[i] != WorldData.Terrain.FARMLAND
				or world.vegetation[i] != WorldData.Vegetation.NONE):
			continue  # (A field only once its crop is in.)
		var distance := PathFinder.distance(world, home, i)
		if distance <= reach or straight.has(i):
			continue
		var score := (reach + YARD_RINGS - distance) * 2 + (1 if open else 0)
		for k in range(i * 6, i * 6 + 6):
			var next := world.neighbour_table[k]
			if next >= 0 and YARD_KINDS.has(world.structure[next]):
				score += 8
				break
		if score > best_score:
			best_score = score
			best = i
	return best


## The tiles straight out from tile `home` in each of the six directions, from `nearest` to
## `furthest` steps away.
static func _straight_out(world: WorldData, home: int, nearest: int, furthest: int) -> PackedInt32Array:
	var found := PackedInt32Array()
	for direction in 6:
		var at := home
		for step in furthest:
			at = world.neighbour_table[at * 6 + direction]
			if at < 0:
				break
			if step + 1 >= nearest:
				found.append(at)
	return found


## What town `t` would take down within its rings to build there (what goes in its yards,
## MOVED_OUT, the least loss first), so long as it has room in its yards to build it again;
## never one on `avoid` (its lanes, for a solid building). -1 if there's none.
static func movable(world: WorldData, t: int, avoid := PackedInt32Array()) -> int:
	var towns := world.towns
	var found := -1
	var rank := MOVED_OUT.size()
	for i in Towns._tiles_within(world, towns.home[t], towns.radius[t]):
		var at := MOVED_OUT.find(world.structure[i])
		if at >= 0 and at < rank and not avoid.has(i):
			rank = at
			found = i
	if found >= 0 and yard_spot(world, t) < 0:
		return -1  # Nowhere to build it again.
	return found


## A village's month (Towns._monthly, before it plans what to build): short of shelter, with
## no room left for a home in its rings (Towns._building_spot, which counts what it could move
## out of them), it grows another ring, whether it knows roads or not, once it has GROW_LEAST
## people, up to Roads.MOST_RADIUS, in winter (GROWS_IN). The fields in the new ring go back to
## bare ground (the gardens and ditches there are gone), and the town's fields move out with it.
static func grow(world: WorldData, t: int, day: int) -> void:
	var towns := world.towns
	var reach := towns.radius[t]
	if towns.settled[t] != 2 or reach >= Roads.MOST_RADIUS or towns.size[t] < GROW_LEAST[reach - Towns.BASE_RADIUS] \
			or world.season() != GROWS_IN or towns.besieged[t] or towns._huts[t] >= towns._shelters_needed(t):
		return
	if towns._building_spot(world, t, towns._dwelling(t)) >= 0:
		return  # Room yet.
	widen(world, t, day)


## Town `t` builds in another ring round its fire (see grow), and the chronicle tells of it.
static func widen(world: WorldData, t: int, day: int) -> void:
	var towns := world.towns
	var reach := towns.radius[t] + 1
	towns.radius[t] = reach
	var home := towns.home[t]
	for i in Towns._tiles_within(world, home, reach):
		if PathFinder.distance(world, home, i) != reach:
			continue
		if world.terrain[i] == WorldData.Terrain.FARMLAND:
			world.terrain[i] = WorldData.Terrain.DIRT
			world.vegetation[i] = WorldData.Vegetation.NONE
			world.food[i] = 0.0
			world.changed_tiles.append(i)
		if world.structure[i] == WorldData.Structure.GARDEN or world.structure[i] == WorldData.Structure.DITCH:
			world.structure[i] = WorldData.Structure.NONE
			world.changed_tiles.append(i)
	towns._find_places(world, t)
	towns._count_buildings(world, t)
	world.chronicle.add(day, Chronicle.Kind.BUILT, "%s built out over their nearest fields, to make room." % [
			towns.town_name[t]], t)
