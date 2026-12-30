class_name Walls
extends RefCounted
## Town walls (docs/humans-plan.md, Phase 8): a palisade of stakes, or stone walls, along the
## outer edges of the outermost ring of tiles a town builds in (Towns.radius), so they
## enclose its fire, dwellings and buildings, and leave its fields outside. Edges by water
## are left open: the water is the wall there. A town that grows beyond its walls builds new
## ones round its new edge, and pulls down the old (Phase 8b).
##
## The map keeps them by tile (WorldData.walls, a byte a tile): a bit for each of the tile's
## edges with a wall along it, by HexGrid.Direction (EDGES), STONE for stone walls, and
## BREACHED where they've been broken down, in a storm or left to fall down. Walls on the
## edges between tiles take no tiles from huts or fields. Towns builds them (it plans a
## PALISADE or STONE_WALLS site like any other building, which raises them when it's done),
## and keeps each town's level, and the ring its walls stand on, in a count
## (Towns.wall_level) as its buildings change. Gates stand where its streets run out through
## them (see Roads).

## The edge bits, and the others.
const EDGES := 63
const STONE := 64
const BREACHED := 128
## The ring a town's walls stand on before it has grown (Towns.BASE_RADIUS).
const RING := 2
## A town's walls count for nothing once this share of them is breached.
const BREACH_LIMIT := 1.0 / 3.0
## A won storm breaches this share of a town's walls.
const STORM_BREACH := 0.4

## A town's walls: none, a palisade, or stone.
enum Level { NONE, PALISADE, STONE }
const LEVEL_NAMES: Array[String] = ["", "a palisade", "stone walls"]
## How many times as strong defenders fight behind each Level, and how much more with a keep.
const DEFENCE: Array[float] = [1.0, 1.6, 2.5]
const KEEP_DEFENCE := 1.2
## Against attackers who know siege craft, walls give this share of their advantage.
const SIEGECRAFT_SHARE := 0.5


## Raises a town's walls (stone, or a palisade) round the rings it builds in, mending any
## breaches; and pulls down any walls it had further in, which it has outgrown. Where a
## street runs out through them it puts a gate; with no streets, one gate on its near side
## (the stretch walled along its two lower edges), or else wherever it can.
##
## Where the town keeps its old walls as an inner wall (`inner`, for the warlike and a
## capital: Towns._walls_wanted), they stand as a citadel round the old town, and no walls
## further in than the innermost ring it had are pulled down. Where it pulls them down
## instead, a street is laid over the old ring, where they stood.
static func raise(world: WorldData, t: int, stone: bool, inner := false) -> void:
	var home := world.towns.home[t]
	var reach := world.towns.radius[t]
	var old := world.towns._wall_ring[t]
	var gates := 0
	var walled := PackedInt32Array()
	for i in ring(world, home, reach):
		var edges := _outer_edges(world, home, reach, i)
		var walls := (edges | STONE) if stone and edges != 0 else edges
		if world.walls[i] != walls:
			world.walls[i] = walls
			world.changed_tiles.append(i)
		var road := world.roads[i] & ~Roads.BROKEN  # The gate mended too.
		if edges == 0:
			road &= ~Roads.GATE
		elif road & Roads.KIND:
			road |= Roads.GATE
		if road & Roads.GATE:
			gates += 1
		if road != world.roads[i]:
			world.roads[i] = road
			world.changed_tiles.append(i)
		if edges != 0:
			walled.append(i)
	if gates == 0 and not walled.is_empty():
		var gate := walled[0]
		for i in walled:
			if world.walls[i] & EDGES == (1 << HexGrid.Direction.SOUTH_EAST | 1 << HexGrid.Direction.SOUTH_WEST):
				gate = i
		world.roads[gate] |= Roads.GATE
		world.changed_tiles.append(gate)
	var down := range(RING, reach)
	if inner and old >= RING:
		down = range(RING, old)
	for inner_ring in down:
		pull_down(world, home, inner_ring)
	if not inner and old >= RING and old < reach:
		for i in ring(world, home, old):
			if Roads.can_lay(world, i, true):
				Roads.lay(world, i, Roads.Kind.DIRT, true)  # A street where the old walls stood.
				world.road_looks[i] = Roads.look_of(world, t, i) + 1


## Pulls down whatever walls (and gates) stand along the outer edges of ring `reach` round
## a camp.
static func pull_down(world: WorldData, home: int, reach: int) -> void:
	for i in ring(world, home, reach):
		if world.walls[i] != 0 or world.roads[i] & (Roads.GATE | Roads.BROKEN):
			world.walls[i] = 0
			world.roads[i] &= Roads.KIND | Roads.CONDITION
			world.changed_tiles.append(i)


## The tiles of the ring `reach` steps round a camp, whose outer edges carry walls there.
static func ring(world: WorldData, home: int, reach: int) -> PackedInt32Array:
	var found := PackedInt32Array()
	for i in Towns._tiles_within(world, home, reach):
		if PathFinder.distance(world, home, i) == reach:
			found.append(i)
	return found


## The edges of ring tile `i` (`reach` steps out) that face outwards, onto land, from land,
## as bits of EDGES.
static func _outer_edges(world: WorldData, home: int, reach: int, i: int) -> int:
	if not _is_land(world, i):
		return 0
	var edges := 0
	for direction in 6:
		var next := world.neighbour_table[i * 6 + direction]
		if next >= 0 and _is_land(world, next) and PathFinder.distance(world, home, next) == reach + 1:
			edges |= 1 << direction
	return edges


static func _is_land(world: WorldData, i: int) -> bool:
	var ground := world.terrain[i]
	return ground != WorldData.Terrain.SHALLOW_WATER and ground != WorldData.Terrain.DEEP_WATER \
			and ground != WorldData.Terrain.IMPASSABLE_MOUNTAIN


## A town's walls: their Level, whether they're breached (BREACH_LIMIT or more of their
## length broken down, or a gate broken: see Roads), and the ring they stand on (0 for
## none), as Vector3i(level, breached, ring). Its walls are the outermost it has, within
## the rings it builds in.
static func survey(world: WorldData, t: int) -> Vector3i:
	var home := world.towns.home[t]
	for reach in range(world.towns.radius[t], RING - 1, -1):
		var edges := 0
		var broken := 0
		var stone := false
		var gate_broken := false
		for i in ring(world, home, reach):
			var walls := world.walls[i]
			var n := _bits(walls & EDGES)
			edges += n
			if walls & BREACHED:
				broken += n
			if walls & STONE and n > 0:
				stone = true
			if n > 0 and world.roads[i] & Roads.BROKEN:
				gate_broken = true
		if edges > 0:
			return Vector3i(Level.STONE if stone else Level.PALISADE,
					1 if broken >= edges * BREACH_LIMIT or gate_broken else 0, reach)
	return Vector3i(Level.NONE, 0, 0)


## Whether any of a town's walls are breached, or a gate broken, to be mended.
static func needs_mending(world: WorldData, t: int) -> bool:
	var reach := world.towns._wall_ring[t]
	if reach == 0:
		return false
	for i in ring(world, world.towns.home[t], reach):
		if world.walls[i] & EDGES and (world.walls[i] & BREACHED or world.roads[i] & Roads.BROKEN):
			return true
	return false


## The stretches of a town's walls: the tiles of its wall ring with walls along them, with
## its gates first.
static func stretches(world: WorldData, t: int) -> PackedInt32Array:
	var gates := PackedInt32Array()
	var rest := PackedInt32Array()
	var reach := world.towns._wall_ring[t]
	if reach == 0:
		return rest
	for i in ring(world, world.towns.home[t], reach):
		if world.walls[i] & EDGES:
			if world.roads[i] & Roads.GATE:
				gates.append(i)
			else:
				rest.append(i)
	gates.append_array(rest)
	return gates


## Breaks down `share` of a town's walls (a storm): a stretch of them, starting at a gate if
## it has one, or somewhere at random.
static func breach(world: WorldData, t: int, share: float, day: int) -> void:
	var walled := stretches(world, t)
	if walled.is_empty():
		return
	var first := 0 if world.roads[walled[0]] & Roads.GATE else int(Towns._roll(world, 2000003 + t, day, 71) * walled.size())
	for k in mini(ceili(walled.size() * share), walled.size()):
		var i := walled[(first + k) % walled.size()]
		if not world.walls[i] & BREACHED:
			world.walls[i] |= BREACHED
			world.changed_tiles.append(i)


## A siege engine's work on a town's walls: it breaks a gate, if it's beside one still
## standing, or else one more stretch of the walls, somewhere at random. Returns whether
## there was any left standing.
static func breach_one(world: WorldData, t: int, day: int, roll: int, gate := -1) -> bool:
	if gate >= 0 and world.roads[gate] & Roads.GATE and not world.roads[gate] & Roads.BROKEN:
		world.roads[gate] |= Roads.BROKEN
		world.changed_tiles.append(gate)
		return true
	var standing := PackedInt32Array()
	for i in stretches(world, t):
		if not world.walls[i] & BREACHED:
			standing.append(i)
	if standing.is_empty():
		return false
	var i := standing[int(Towns._roll(world, 2000003 + t, day, 72 + roll) * standing.size()) % standing.size()]
	world.walls[i] |= BREACHED
	world.changed_tiles.append(i)
	return true


## The tiles of a town's walls that defenders can stand on: those with walls along them,
## standing, its gates first.
static func posts(world: WorldData, t: int) -> PackedInt32Array:
	var found := PackedInt32Array()
	for i in stretches(world, t):
		if not world.walls[i] & BREACHED:
			found.append(i)
	return found


## Leaves a town's walls to fall down, as it leaves its camp.
static func ruin(world: WorldData, t: int) -> void:
	var home := world.towns.home[t]
	for reach in range(RING, world.towns.radius[t] + 1):
		for i in ring(world, home, reach):
			if world.walls[i] & EDGES and not world.walls[i] & BREACHED:
				world.walls[i] |= BREACHED
				world.changed_tiles.append(i)


## Mends a town's walls and gates (once a mending site is done).
static func mend(world: WorldData, t: int) -> void:
	var reach := world.towns._wall_ring[t]
	if reach == 0:
		return
	for i in ring(world, world.towns.home[t], reach):
		if world.walls[i] & BREACHED:
			world.walls[i] &= ~BREACHED
			world.changed_tiles.append(i)
		if world.roads[i] & Roads.BROKEN:
			world.roads[i] &= ~Roads.BROKEN
			world.changed_tiles.append(i)


## How many times as strong a town's defenders fight behind its walls and keep, against
## attackers from town `attacker` (who may know siege craft; -1 for none).
static func defence(world: WorldData, t: int, attacker: int) -> float:
	var towns := world.towns
	var strength := DEFENCE[towns.wall_level(t)] * (KEEP_DEFENCE if towns.has_keep(t) else 1.0)
	if attacker >= 0 and towns.knows(attacker, Knowledge.Tech.SIEGECRAFT):
		strength = 1.0 + (strength - 1.0) * SIEGECRAFT_SHARE
	return strength


static func _bits(value: int) -> int:
	var n := 0
	while value:
		n += value & 1
		value >>= 1
	return n
