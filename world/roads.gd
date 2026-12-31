class_name Roads
extends RefCounted
## Roads, streets and growing towns (docs/humans-plan.md, Phase 8b).
##
## The map keeps a byte a tile (WorldData.roads): the Kind of road there (KIND), and GATE
## where it runs through a town's walls (BROKEN once the gate's broken: see Walls). Walking
## along a road is quicker (walk), and travellers going far plan their way along the roads
## where that's quicker (route).
##
## Each month a village that knows roads lays out its streets (_plan_streets) as its plan has
## them (TownPlans.streets), in proportion to it: a village of two rings its one street, along
## its lane (Towns.lanes_of); one of more rings, until it knows town planning, three out from
## its fire, in every other direction, along the lines it laid them first; and once it does,
## its people's plan (TownPlans.Plan), with a paved square round its fire once it's a town, and
## what its ways add; paved once it knows masonry. Its road builders (RoadWorks) lay them a
## tile at a time, pulling down racks and pits in the way (built again in the yards), and
## dwellings whose households have room to build again (a street out from the fire waits for
## one that hasn't, and a square goes round it): so towns reshape themselves as they grow
## (TownPlans, which grows their rings). Where a street runs out through the walls stands a
## gate.
## Once a year a capital that knows roads has a road built to each of its vassals, and a town
## to each it has traded with, within ROAD_RANGE: each town builds half, from its end. Where
## the way crosses deep water no ford serves, a town that can builds a bridge there with its
## half (Bridges.Kind, by what it knows and its leaning: Bridges.choose).
##
## Roads go to ruin (Phase 9): in each tile's yearly turn (WorldSimulation), a road more than
## KEPT_RANGE from any town's edge wears a point of its condition (WEAR), and a road worn out
## drops a kind, a stone road to dirt and a dirt road to no road at all. A road below
## WEAR_LEVEL condition walks, and is gone round in a route, as one kind worse than it is.
## Roads between towns that deal with each other are built again (above), and mended: each
## town's road builders restore the condition of the roads on its half of them (_plan_upkeep),
## a stone road's mending taking stone from its town's stock.

## The kinds of road, the bits of the roads byte that hold one, and the gate's bits.
enum Kind { NONE, DIRT, STONE }
const KIND := 3
const GATE := 4
const BROKEN := 8
## The condition of a road, the bits of the roads byte that hold it: worn out at 0, fresh at
## CONDITION_MAX. A road laid or mended comes up at CONDITION_MAX.
const CONDITION := 240
const CONDITION_SHIFT := 4
const CONDITION_MAX := 15
const KIND_NAMES: Array[String] = ["", "a dirt road", "a stone road"]
## Tiles walked in a turn on each Kind (Humans.WALK off the roads).
const STEPS: Array[int] = [Humans.WALK, 3, 4]
## The condition below which a road walks, and is gone round in a route, as one Kind worse.
const WEAR_LEVEL := 8
## Days of work to lay a tile of each Kind.
const WORK_DAYS: Array[float] = [0.0, 1.0, 3.0]
## The most rings a town builds in (TownPlans.grow).
const MOST_RADIUS := 4
## The share of a town's workers who go to its road works, when it has any.
const ROAD_BUILDERS := 0.12
## How far a capital builds roads to its vassals, and towns to their trading partners.
const ROAD_RANGE := 40
## Roads more than this far from any town's edge wear, with these chances a year by Kind of
## losing a point of condition: a dirt road a point a year (gone in about 15), a stone road
## half a point (a kind in about 30).
const KEPT_RANGE := 12
const WEAR: Array[float] = [0.0, 1.0, 0.5]
## The days of a road builder's work to restore a point of a road's condition, by its Kind,
## and the stone a stone road's mending takes per point (RoadWorks).
const MAINT_WORK: Array[float] = [0.0, 0.05, 0.15]
const MAINT_STONE: Array[float] = [0.0, 0.0, 0.15]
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
## wear a point of its condition (WEAR); a road worn out drops a kind, stone to dirt and dirt
## to nothing, and comes up fresh as the kind it drops to. Returns whether it did.
static func wear(world: WorldData, i: int, roll: float) -> bool:
	if world.terrain[i] == WorldData.Terrain.DEEP_WATER:
		return Bridges.wear(world, i, roll)  # A bridge wears by its own kind.
	var road: int = world.roads[i]
	var kind: int = road & KIND
	if road & GATE or roll >= WEAR[kind] or kept(world, i):
		return false
	if road >> CONDITION_SHIFT > 0:
		world.roads[i] = road - (1 << CONDITION_SHIFT)
	elif kind > Kind.DIRT:
		world.roads[i] = (road & ~(KIND | CONDITION)) | (kind - 1) | (CONDITION_MAX << CONDITION_SHIFT)
	else:
		world.roads[i] = road & ~(KIND | CONDITION)
	return true


## Whether the road on tile `i` is kept up: within KEPT_RANGE of a town's edge.
static func kept(world: WorldData, i: int) -> bool:
	var towns := world.towns
	for t in towns.culture.size():
		if towns.culture[t] >= 0 and PathFinder.distance(world, i, towns.home[t]) <= KEPT_RANGE + towns.radius[t]:
			return true
	return false


## Tiles someone walks in a turn from tile `i`: more along a road, and a road worn below
## WEAR_LEVEL walks as one kind worse than it is.
static func walk(world: WorldData, i: int) -> int:
	var road: int = world.roads[i]
	var kind: int = road & KIND
	if kind > 0 and road >> CONDITION_SHIFT < WEAR_LEVEL:
		kind -= 1
	return STEPS[kind]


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


## Lays a road of `kind` on tile `i` in full repair (keeping its gate, if any), pulling down
## what a street pulls down there, and clearing its plants. A road through a town's walls gets
## a gate.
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
	world.roads[i] = maxi(world.roads[i] & KIND, kind) | gate | (CONDITION_MAX << CONDITION_SHIFT)
	world.changed_tiles.append(i)


## The look a road laid on tile `i` by town `t` bears (WorldData.road_looks, one more than
## this): its people's style in the region of the land round the tile, as a building's look
## (BuildingStyles). A road keeps the look it was laid in, after its builders are gone; a
## road laid again bears the look of whoever laid it.
static func look_of(world: WorldData, t: int, i: int) -> int:
	var culture := world.towns.culture[t] if t < world.towns.culture.size() else -1
	return BuildingStyles.region_at(world, i) * Cultures.STYLES \
			+ (world.cultures.style(culture) if culture >= 0 else 0)


## Brings the road on tile `i` back to full condition (its town's road builders mending it:
## RoadWorks). Its kind is left as it is: a road that has dropped a kind is laid again, not
## mended (Roads._plan_roads).
static func repair(world: WorldData, i: int) -> void:
	world.roads[i] = (world.roads[i] & KIND) | (CONDITION_MAX << CONDITION_SHIFT)
	world.changed_tiles.append(i)


# --- Each month ----------------------------------------------------------------------------------

## A village's month (Towns calls it): it plans its streets, and once a year (a month of its
## own) the roads to its vassals and trading partners, and the mending of them.
static func monthly(world: WorldData, t: int, _day: int) -> void:
	var towns := world.towns
	if towns.settled[t] != 2 or not towns.knows(t, Knowledge.Tech.ROADS):
		return
	_plan_streets(world, t)
	if (world.month() + t) % WorldData.MONTHS_PER_YEAR == 0:
		_plan_roads(world, t)
		_plan_upkeep(world, t)


## Plans a village's streets (see the class description), as a street work for its road
## builders: the tiles not yet as good a road as it can lay, from its fire outwards.
static func _plan_streets(world: WorldData, t: int) -> void:
	var towns := world.towns
	if world.road_works.is_building(t, true):
		return
	var kind := Kind.STONE if towns.knows(t, Knowledge.Tech.MASONRY) else Kind.DIRT
	# Its plan's streets: each out from its fire to where water or a building that stays ends
	# it, or round them (a square); and the homes in their way, which come down only as far as
	# the town has room to build them again.
	var lines := TownPlans.streets(world, t)
	var taken := PackedInt32Array()
	var homes := 0
	for street: Array in lines:
		var tiles: PackedInt32Array = street[0]
		if not street[1]:
			for k in tiles.size():
				if not can_lay(world, tiles[k], true) and world.roads[tiles[k]] & KIND == 0:
					tiles = tiles.slice(0, k)
					street[0] = tiles
					break
		for at in tiles:
			if Towns.DWELLINGS.has(world.structure[at]) and can_lay(world, at, true) and not taken.has(at):
				homes += 1
		taken.append_array(tiles)
	var room := _room_for_homes(world, t, taken, homes) if homes > 0 else 0
	var path := PackedInt32Array()
	for street: Array in lines:
		var goes_round: bool = street[1]
		for at: int in street[0]:
			if path.has(at):
				continue  # (Where streets cross.)
			if Towns.DWELLINGS.has(world.structure[at]) and can_lay(world, at, true):
				if room == 0:
					if goes_round:
						continue  # A square goes round it for now,
					break  # and a street waits: its household would have nowhere to build again.
				room -= 1
			_add_street(world, path, at, kind)
	if kind == Kind.STONE:
		for i in Towns._tiles_within(world, towns.home[t], towns.radius[t]):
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
		var span := Bridges.span(towns, t)
		if PathFinder.distance(world, towns.home[t], towns.home[o]) > ROAD_RANGE \
				or (Towns.across_water(world, t, o) and span == 0):
			continue
		var from := _edge_toward(world, t, towns.home[o])
		var to := _edge_toward(world, o, towns.home[t])
		if from < 0 or to < 0:
			continue
		var way := route(world, from, to, ROUTE_BUDGET, span)
		if way.is_empty() or way[way.size() - 1] != to:
			continue
		way.insert(0, from)
		if _laid_share(world, way, kind) >= 0.9:
			continue  # Joined already.
		var half := way.size() / 2
		var bridge := _bridge_kind(world, t, way)
		world.road_works.add(t, way.slice(0, half), kind, false, bridge)
		var back := way.slice(half)
		back.reverse()
		world.road_works.add(o, back, kind, false, bridge)
		return  # One a year.


## The widest stretch of deep water without a bridge that `way` crosses, in tiles.
static func _unbridged_water(world: WorldData, way: PackedInt32Array) -> int:
	var widest := 0
	var run := 0
	for i in way:
		if world.terrain[i] == WorldData.Terrain.DEEP_WATER and not Bridges.is_bridge(world, i):
			run += 1
			widest = maxi(widest, run)
		else:
			run = 0
	return widest


## The kind of bridge (Bridges.Kind) town `t` builds over the stretches of deep water its road
## `way` crosses: none where it crosses none, else what crosses the widest of them (Bridges.choose).
static func _bridge_kind(world: WorldData, t: int, way: PackedInt32Array) -> int:
	var widest := _unbridged_water(world, way)
	return Bridges.choose(world, t, widest) if widest > 0 else Bridges.Kind.NONE


## Once a year: the mending of the roads to a town's vassals and trading partners. Each town's
## road builders restore the condition of the worn tiles of the roads on its half of each way
## (RoadWorks.add_maint), as it builds them, a stone road's mending taking stone from its
## town's stock. Unlike the building above, every town mends its own half of every way it
## deals with, whether or not the other town builds roads too, and all of them at once.
static func _plan_upkeep(world: WorldData, t: int) -> void:
	var towns := world.towns
	for o in world.relations.acquaintances(t):
		if towns.culture[o] < 0:
			continue
		if towns.overlord[o] != t and towns.overlord[t] != o and not world.relations.has(t, o, Relations.Reason.TRADED):
			continue
		if PathFinder.distance(world, towns.home[t], towns.home[o]) > ROAD_RANGE:
			continue
		var from := _edge_toward(world, t, towns.home[o])
		var to := _edge_toward(world, o, towns.home[t])
		if from < 0 or to < 0:
			continue
		var way := route(world, from, to)  # Over bridges only: a broken one waits to be built again.
		if way.is_empty() or way[way.size() - 1] != to:
			continue
		way.insert(0, from)
		var worn := PackedInt32Array()
		for i in way.slice(0, way.size() / 2):
			var road: int = world.roads[i]
			if road & KIND and road >> CONDITION_SHIFT < CONDITION_MAX:
				worn.append(i)
		if not worn.is_empty():
			world.road_works.add_maint(t, worn)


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
## fords and bridges, an A* search of up to ROUTE_BUDGET tiles. It leads as near `to` as it got.
## A road in planning (`span` more than 0) may also cross up to that many tiles of deep water in
## a row, where its town would build a bridge: each counts Bridges.COST.
static func route(world: WorldData, from: int, to: int, budget := ROUTE_BUDGET, span := 0) -> PackedInt32Array:
	var path := PackedInt32Array()
	var crossed := {}  # How many tiles of deep water to be bridged a tile is reached over.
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
			if step < 0 and span > 0:
				var run: int = crossed.get(at, 0) + 1  # Deep water to be bridged: no wider than a bridge.
				if run <= span:
					crossed[next] = run
					step = Bridges.COST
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


## What a step onto tile `i` counts for in a route, or -1 if it can't be walked: deep water
## without a bridge (Roads.route may bridge it in planning). A road worn below WEAR_LEVEL
## counts as one kind worse than it is, as it walks (Roads.walk).
static func _cost(world: WorldData, i: int) -> int:
	if world.terrain[i] == WorldData.Terrain.DEEP_WATER and not Bridges.is_bridge(world, i):
		return -1
	var road: int = world.roads[i]
	var kind: int = road & KIND
	if kind > 0 and road >> CONDITION_SHIFT < WEAR_LEVEL:
		kind -= 1
	match kind:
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
