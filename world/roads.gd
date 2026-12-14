class_name Roads
extends RefCounted
## Roads, streets and growing towns (docs/humans-plan.md, Phase 8b).
##
## The map keeps a byte a tile (WorldData.roads): the Kind of road there (KIND), and GATE
## where it runs through a town's walls (BROKEN once the gate's broken: see Walls). Walking
## along a road is quicker (walk), and travellers going far plan their way along the roads
## where that's quicker (route).
##
## Each month a village that knows roads lays out streets from its fire to its edge
## (_plan_streets), in proportion to it: a village of two rings its one street, along its lane
## (Towns.lanes_of); one of more rings three, in every other direction, along the lines it
## laid them first; once it knows town planning, a paved square round its fire too (once it's
## a town: TownPlans.TOWN_SIZE), and six streets once it's a city of four rings; paved once it
## knows masonry. Its road builders (RoadWorks) lay them a tile at a time, pulling down racks
## and pits in the way (built again in the yards), and dwellings whose households have room to
## build again (a street waits for one that hasn't): so towns reshape themselves as they grow
## (TownPlans, which grows their rings). Where a street runs out through the walls stands a
## gate.
## Once a year a capital that knows roads has a road built to each of its vassals, and a town
## to each it has traded with, within ROAD_RANGE: each town builds half, from its end.
##
## Roads go to ruin (Phase 9): in each tile's yearly turn (WorldSimulation), a road more than
## KEPT_RANGE from any town's edge decays with DECAY, a stone road to dirt and a dirt road to
## nothing. Roads still between towns that deal with each other are built again (above).

## The kinds of road, the bits of the roads byte that hold one, and the gate's bits.
enum Kind { NONE, DIRT, STONE }
const KIND := 3
const GATE := 4
const BROKEN := 8
const KIND_NAMES: Array[String] = ["", "a dirt road", "a stone road"]
## Tiles walked in a turn on each Kind (Humans.WALK off the roads).
const STEPS: Array[int] = [Humans.WALK, 3, 4]
## Days of work to lay a tile of each Kind.
const WORK_DAYS: Array[float] = [0.0, 1.0, 3.0]
## The most rings a town builds in (TownPlans.grow).
const MOST_RADIUS := 4
## The share of a town's workers who go to its road works, when it has any.
const ROAD_BUILDERS := 0.12
## How far a capital builds roads to its vassals, and towns to their trading partners.
const ROAD_RANGE := 40
## Roads more than this far from any town's edge decay, with these chances a year by Kind:
## a stone road in about 30 years, a dirt road in about 15.
const KEPT_RANGE := 12
const DECAY: Array[float] = [0.0, 1.0 / 15.0, 1.0 / 30.0]
## What the way a road (or a traveller) takes counts each tile as, by what's there: lower is
## better. A step on a stone road is the cheapest; ground with something built on it is
## gone round where it can be.
const COST_STONE := 1
const COST_DIRT := 2
const COST_OPEN := 3
const COST_HILLS := 4
const COST_MOUNTAIN := 6
const COST_FORD := 8
const COST_BUILT := 12
## How far a route search looks, for a road and for a traveller; and how far a traveller
## must be going to look for a way along the roads.
const ROUTE_BUDGET := 4000
const TRAVEL_BUDGET := 2000
const TRAVEL_FAR := 12
## Buildings a street pulls down in its way (to be built again elsewhere); it goes round
## the rest.
const DEMOLISHED: Array[int] = [WorldData.Structure.TENT, WorldData.Structure.HUT, WorldData.Structure.HOUSE,
		WorldData.Structure.STONE_TIMBER_HOUSE, WorldData.Structure.STONE_HOUSE, WorldData.Structure.DRYING_RACK,
		WorldData.Structure.STORAGE_PIT,
		WorldData.Structure.DAMAGED_HUT, WorldData.Structure.DAMAGED_RACK, WorldData.Structure.DAMAGED_PIT,
		WorldData.Structure.RUIN, WorldData.Structure.GARDEN]


## A road's yearly turn (WorldSimulation), with `roll` (0 to 1): if it isn't kept up, it may
## decay (DECAY), stone to dirt and dirt to nothing. Returns whether it did.
static func decay(world: WorldData, i: int, roll: float) -> bool:
	var road := world.roads[i]
	if road & GATE or roll >= DECAY[road & KIND] or kept(world, i):
		return false
	world.roads[i] = road - 1
	return true


## Whether the road on tile `i` is kept up: within KEPT_RANGE of a town's edge.
static func kept(world: WorldData, i: int) -> bool:
	var towns := world.towns
	for t in towns.culture.size():
		if towns.culture[t] >= 0 and PathFinder.distance(world, i, towns.home[t]) <= KEPT_RANGE + towns.radius[t]:
			return true
	return false


## Tiles someone walks in a turn from tile `i`: more along a road.
static func walk(world: WorldData, i: int) -> int:
	return STEPS[world.roads[i] & KIND]


## Whether a road (a street, if `street`) can be laid on tile `i`: land or a ford, with
## nothing on it a street wouldn't pull down (a road between towns goes round buildings).
static func can_lay(world: WorldData, i: int, street: bool) -> bool:
	var ground := world.terrain[i]
	if ground == WorldData.Terrain.DEEP_WATER or ground == WorldData.Terrain.IMPASSABLE_MOUNTAIN:
		return false
	if street and ground == WorldData.Terrain.SHALLOW_WATER:
		return false
	var built := world.structure[i]
	return built == WorldData.Structure.NONE or (street and built in DEMOLISHED)


## Lays a road of `kind` on tile `i` (keeping its gate, if any), pulling down what a street
## pulls down there, and clearing its plants. A road through a town's walls gets a gate.
static func lay(world: WorldData, i: int, kind: int, street: bool) -> void:
	if street and world.structure[i] in DEMOLISHED:
		world.structure[i] = WorldData.Structure.NONE
		world.remains.erase(i)
	if Plants.IS_TREE[world.vegetation[i]] == 1 or Plants.IS_FOOD[world.vegetation[i]] == 1:
		world.vegetation[i] = WorldData.Vegetation.GRASS
		world.plant_age[i] = 0
		world.wood[i] = 0.0
		world.food[i] = 0.0
	if world.terrain[i] == WorldData.Terrain.FARMLAND:
		world.terrain[i] = WorldData.Terrain.DIRT
	var gate := world.roads[i] & (GATE | BROKEN)
	if world.walls[i] & Walls.EDGES:
		gate |= GATE
	world.roads[i] = maxi(world.roads[i] & KIND, kind) | gate
	world.changed_tiles.append(i)


# --- Each month ----------------------------------------------------------------------------------

## A village's month (Towns calls it): it plans its streets, and once a year (a month of its
## own) the roads to its vassals and trading partners.
static func monthly(world: WorldData, t: int, _day: int) -> void:
	var towns := world.towns
	if towns.settled[t] != 2 or not towns.knows(t, Knowledge.Tech.ROADS):
		return
	_plan_streets(world, t)
	if (world.month() + t) % WorldData.MONTHS_PER_YEAR == 0:
		_plan_roads(world, t)


## Plans a village's streets (see the class description), as a street work for its road
## builders: the tiles not yet as good a road as it can lay, from its fire outwards.
static func _plan_streets(world: WorldData, t: int) -> void:
	var towns := world.towns
	if world.road_works.is_building(t, true):
		return
	var kind := Kind.STONE if towns.knows(t, Knowledge.Tech.MASONRY) else Kind.DIRT
	var planned := towns.knows(t, Knowledge.Tech.TOWN_PLANNING)
	var home := towns.home[t]
	var reach: int = towns.radius[t]
	# The square round its fire, if it lays one, and each street's tiles, out to where water or
	# a building that stays ends it; and the homes in their way, which come down only as far as
	# the town has room to build them again.
	var lines: Array[PackedInt32Array] = []
	var taken := PackedInt32Array()
	var homes := 0
	var square := TownPlans.lays_square(towns, t)
	if square:
		var ring := Walls.ring(world, home, 1)
		for i in ring:
			homes += 1 if Towns.DWELLINGS.has(world.structure[i]) and can_lay(world, i, true) else 0
		lines.append(ring)
		taken.append_array(ring)
	var ways := PackedInt32Array()
	if reach <= Towns.BASE_RADIUS:
		var lane := home % 3  # A village's one street, along its lane (Towns.lanes_of).
		ways = PackedInt32Array([lane, lane + 3])
	elif planned and reach >= MOST_RADIUS and towns.size[t] >= TownPlans.CITY_SIZE:
		ways = PackedInt32Array([0, 1, 2, 3, 4, 5])
	else:
		var first := _street_lines(world, t)
		ways = PackedInt32Array([first, first + 2, first + 4])
	for direction in ways:
		var line := PackedInt32Array()
		var at := home
		for step in reach:
			at = world.neighbour_table[at * 6 + direction]
			if at < 0 or (not can_lay(world, at, true) and world.roads[at] & KIND == 0):
				break
			line.append(at)
			homes += 1 if Towns.DWELLINGS.has(world.structure[at]) and not taken.has(at) else 0
		lines.append(line)
		taken.append_array(line)
	var room := _room_for_homes(world, t, taken, homes) if homes > 0 else 0
	var path := PackedInt32Array()
	for k in lines.size():
		for at in lines[k]:
			if path.has(at):
				continue  # (Where a street crosses the square.)
			if Towns.DWELLINGS.has(world.structure[at]) and can_lay(world, at, true):
				if room == 0:
					if square and k == 0:
						continue  # The square goes round it for now,
					break  # and a street waits: its household would have nowhere to build again.
				room -= 1
			_add_street(world, path, at, kind)
	if kind == Kind.STONE:
		for i in Towns._tiles_within(world, home, reach):
			if world.roads[i] & KIND == Kind.DIRT:
				_add_street(world, path, i, kind)  # The rest of its streets, paved too.
	if not path.is_empty():
		world.road_works.add(t, path, kind, true)


## How many homes (up to `most`) town `t` has room to build again within its rings, besides on
## `taken` (where its streets go) and its lanes: on open ground, or where it can move out what
## stands in its yards (TownPlans.movable: one, as it's asked again once that's built on).
static func _room_for_homes(world: WorldData, t: int, taken: PackedInt32Array, most: int) -> int:
	var towns := world.towns
	var home := towns.home[t]
	var lanes := towns.lanes_of(world, t)
	var planned := towns.knows(t, Knowledge.Tech.TOWN_PLANNING)  # Its homes go past the square.
	var room := 0
	for i in Towns._tiles_within(world, home, towns.radius[t]):
		if i == home or not Towns._open(world, i) or taken.has(i) or lanes.has(i) \
				or (planned and PathFinder.distance(world, home, i) == 1):
			continue
		room += 1  # (Open ground, or a tent's.)
		if room >= most:
			return room
	lanes.append_array(taken)
	return room + (1 if TownPlans.movable(world, t, lanes) >= 0 else 0)


## Which way (0 or 1, the even or odd HexGrid.Direction) the three streets of town `t` run out
## from its fire, every other way round: the way most of the streets it has laid run already
## (by the tiles two steps out), so its streets stay where they were laid; or for a town with
## none (or as many each way), the way towards its overlord or nearest neighbour (_facing).
static func _street_lines(world: WorldData, t: int) -> int:
	var home := world.towns.home[t]
	var arms := [0, 0]
	for direction in 6:
		var at := world.neighbour_table[home * 6 + direction]
		if at >= 0:
			at = world.neighbour_table[at * 6 + direction]
		if at >= 0 and world.roads[at] & KIND:
			arms[direction % 2] += 1
	if arms[0] != arms[1]:
		return 0 if arms[0] > arms[1] else 1
	return _facing(world, t) % 2


static func _add_street(world: WorldData, path: PackedInt32Array, i: int, kind: int) -> void:
	if world.roads[i] & KIND < kind and can_lay(world, i, true) and not path.has(i):
		path.append(i)


## The direction (a HexGrid.Direction) from a town's fire towards its overlord, or else the
## nearest town it knows: its main street runs that way.
static func _facing(world: WorldData, t: int) -> int:
	var towns := world.towns
	var toward := towns.overlord[t]
	if toward < 0:
		var nearest := 1 << 30
		for o in world.relations.acquaintances(t):
			if towns.culture[o] >= 0:
				var distance := PathFinder.distance(world, towns.home[t], towns.home[o])
				if distance < nearest:
					nearest = distance
					toward = o
	if toward < 0:
		return 0
	return direction_to(world, towns.home[t], towns.home[toward])


## The HexGrid.Direction from tile `from` most nearly towards tile `to`.
static func direction_to(world: WorldData, from: int, to: int) -> int:
	var offset := HexGrid.center(world.cell_of(to)) - HexGrid.center(world.cell_of(from))
	var angle := fposmod(rad_to_deg(atan2(offset.y, offset.x)), 360.0)
	return roundi(angle / 60.0) % 6


## Once a year: a road from a capital to each of its vassals, and from a town to each it has
## traded with, within ROAD_RANGE and on the same land, that no road joins yet. Each town
## builds the half nearer it.
static func _plan_roads(world: WorldData, t: int) -> void:
	var towns := world.towns
	var relations := world.relations
	if world.road_works.is_building(t, false):
		return
	var kind := Kind.STONE if towns.knows(t, Knowledge.Tech.MASONRY) else Kind.DIRT
	for o in relations.acquaintances(t):
		if towns.culture[o] < 0 or (o < t and towns.knows(o, Knowledge.Tech.ROADS) and towns.settled[o] == 2):
			continue  # The other town plans the road between towns that both build them.
		if towns.overlord[o] != t and towns.overlord[t] != o and not relations.has(t, o, Relations.Reason.TRADED):
			continue
		if PathFinder.distance(world, towns.home[t], towns.home[o]) > ROAD_RANGE or Towns.across_water(world, t, o):
			continue
		var from := _edge_toward(world, t, towns.home[o])
		var to := _edge_toward(world, o, towns.home[t])
		if from < 0 or to < 0:
			continue
		var way := route(world, from, to)
		if way.is_empty() or way[way.size() - 1] != to:
			continue
		way.insert(0, from)
		if _laid_share(world, way, kind) >= 0.9:
			continue  # Joined already.
		var half := way.size() / 2
		world.road_works.add(t, way.slice(0, half), kind, false)
		var back := way.slice(half)
		back.reverse()
		world.road_works.add(o, back, kind, false)
		return  # One a year.


## The tile just outside a town's edge towards tile `toward`, where its road leaves it.
static func _edge_toward(world: WorldData, t: int, toward: int) -> int:
	var towns := world.towns
	var at := towns.home[t]
	var direction := direction_to(world, at, toward)
	for step in towns.radius[t] + 1:
		var next := world.neighbour_table[at * 6 + direction]
		if next < 0:
			return -1
		at = next
	return at if can_lay(world, at, false) or world.roads[at] & KIND else -1


## The share of a way's tiles that are already roads of `kind` or better.
static func _laid_share(world: WorldData, way: PackedInt32Array, kind: int) -> float:
	var laid := 0
	for i in way:
		if world.roads[i] & KIND >= kind:
			laid += 1
	return laid / float(maxi(way.size(), 1))


# --- Finding the way -----------------------------------------------------------------------------

## The way a traveller from town `t` going to tile `to` would take along the roads: from the
## edge of town towards it, as far as the search got (route). Empty unless the town knows
## roads (so there may be roads to take) and it's far.
static func travel_route(world: WorldData, t: int, to: int) -> PackedInt32Array:
	var towns := world.towns
	if not towns.knows(t, Knowledge.Tech.ROADS) or PathFinder.distance(world, towns.home[t], to) < TRAVEL_FAR:
		return PackedInt32Array()
	var from := _edge_toward(world, t, to)
	if from < 0:
		return PackedInt32Array()
	var way := route(world, from, to, TRAVEL_BUDGET)
	way.insert(0, from)
	return way


## The way from tile `from` to tile `to` (leaving out `from`) a road should take, or a
## traveller who'd go along the roads: the cheapest by COST_STONE and the rest, over land and
## fords, an A* search of up to ROUTE_BUDGET tiles. It leads as near `to` as it got.
static func route(world: WorldData, from: int, to: int, budget := ROUTE_BUDGET) -> PackedInt32Array:
	var path := PackedInt32Array()
	if from == to:
		return path
	var neighbours := world.neighbour_table
	var came_from := {from: -1}
	var cost := {from: 0}
	var done := {}
	var waiting := {}  # By estimated total cost: the tiles waiting with it.
	var lowest := PathFinder.distance(world, from, to) * COST_STONE
	waiting[lowest] = [from]
	var closest := from
	var closest_distance := PathFinder.distance(world, from, to)
	var looked_at := 0
	while looked_at < budget and not waiting.is_empty():
		while not waiting.has(lowest) or waiting[lowest].is_empty():
			waiting.erase(lowest)
			lowest += 1
		var bucket: Array = waiting[lowest]
		var at: int = bucket.pop_back()
		if bucket.is_empty():
			waiting.erase(lowest)
		if done.has(at):
			continue
		done[at] = true
		if at == to:
			closest = to
			break
		looked_at += 1
		for k in range(at * 6, at * 6 + 6):
			var next := neighbours[k]
			if next < 0 or done.has(next):
				continue
			var step := _cost(world, next)
			if step < 0 or (next != to and WorldData.SOLID[world.structure[next]] == 1):
				continue  # Water, a cliff, or a building that can't be gone through.
			var next_cost: int = cost[at] + step
			if cost.has(next) and cost[next] <= next_cost:
				continue
			cost[next] = next_cost
			came_from[next] = at
			var left := PathFinder.distance(world, next, to)
			if left < closest_distance:
				closest_distance = left
				closest = next
			var total := next_cost + left * COST_STONE
			if not waiting.has(total):
				waiting[total] = []
			waiting[total].append(next)
			lowest = mini(lowest, total)
	var step_at := closest
	while step_at != from:
		path.append(step_at)
		step_at = came_from[step_at]
	path.reverse()
	return path


## What a step onto tile `i` counts for in a route, or -1 if it can't be walked.
static func _cost(world: WorldData, i: int) -> int:
	match world.roads[i] & KIND:
		Kind.STONE:
			return COST_STONE
		Kind.DIRT:
			return COST_DIRT
	var cost := COST_OPEN
	match world.terrain[i]:
		WorldData.Terrain.DEEP_WATER, WorldData.Terrain.IMPASSABLE_MOUNTAIN:
			return -1
		WorldData.Terrain.SHALLOW_WATER:
			cost = COST_FORD
		WorldData.Terrain.HILLS:
			cost = COST_HILLS
		WorldData.Terrain.MOUNTAIN:
			cost = COST_MOUNTAIN
	if world.structure[i] != WorldData.Structure.NONE:
		cost = maxi(cost, COST_BUILT)
	return cost
