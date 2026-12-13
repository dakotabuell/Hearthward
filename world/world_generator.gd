class_name WorldGenerator
extends RefCounted
## Builds worlds from WorldSettings.
##
## Generation is procedural: noise shapes the land, the settings decide how much of
## each terrain there is, and the seed picks the exact amounts within each setting's
## range, so no two worlds look alike but all of them stay reasonable. Lakes and seas
## fill the lowest ground and rivers run downhill into them, with sand, dirt and gravel
## along their shores. A landscape with seas (all but grassland) is shaped first: the sea
## along one edge, between continents or among islands. Passes and fords let people on foot
## reach all the land apart from islands and other continents. Then come the plants (grass,
## flowers and forests), the wild animals, and the first bands of people.

## Share of all tiles, as [lowest, highest], for each WorldSettings.Amount
## (None, Few, Normal, Many). The seed picks a value in the range.
const HILLS_SHARES := [[0.0, 0.0], [0.06, 0.1], [0.12, 0.18], [0.2, 0.26]]
const MOUNTAIN_SHARES := [[0.0, 0.0], [0.03, 0.05], [0.06, 0.09], [0.1, 0.13]]
const IMPASSABLE_SHARES := [[0.0, 0.0], [0.01, 0.02], [0.025, 0.04], [0.045, 0.06]]
const FOREST_SHARES := [[0.0, 0.0], [0.06, 0.1], [0.14, 0.2], [0.26, 0.34]]
## Lakes and seas. Rivers come on top of this.
const WATER_SHARES := [[0.0, 0.0], [0.03, 0.06], [0.07, 0.11], [0.12, 0.16]]
## Rivers on a 256 × 256 map, as [fewest, most]. Bigger and smaller maps scale this by area
## (of land, on a map with seas).
const RIVER_COUNTS := [[0, 0], [2, 4], [5, 7], [8, 11]]

## Seas (docs/humans-plan.md, Phase 8h). The share of the map that is sea, as [lowest,
## highest], by WorldSettings.Landscape: none on grassland, a coast's sea along one edge of
## the map, the seas round and between continents; and about as much among islands, which
## are each as big as they are (ISLAND_REACH), so the sea is what's left.
const SEA_SHARES := [[0.0, 0.0], [0.25, 0.35], [0.4, 0.5], [0.6, 0.7]]
## The shape of the land: noise with about this many blobs across the map, wandering the
## coast of a coast's sea (running across the map) by up to COAST_WANDER of the map, and of
## continents by CONTINENT_WANDER; islands are the noise's blobs. Continents and islands fall
## away to the sea in the outer SEA_EDGE of the map.
const SEA_BLOBS: Array[float] = [0.0, 3.0, 4.0, 10.0]
const SEA_OCTAVES: Array[int] = [0, 3, 4, 3]
const SEA_EDGE := 0.15
const EDGE_WANDER := 0.12
const COAST_WANDER := 0.3
const CONTINENT_WANDER := 0.55
## Continents: two or three, each round a centre (CONTINENT_CENTRES, as shares of the map,
## moved by up to CONTINENT_JITTER and turned), falling away to the sea over CONTINENT_REACH,
## with a sea channel along the line halfway between neighbours, CHANNEL_WIDTH wide each
## side at its edges, meandering by up to CHANNEL_WANDER.
const CONTINENT_CENTRES := [[Vector2(0.3, 0.5), Vector2(0.7, 0.5)],
		[Vector2(0.28, 0.32), Vector2(0.72, 0.32), Vector2(0.5, 0.74)]]
const CONTINENT_JITTER := 0.06
const CONTINENT_REACH := 0.4
const CHANNEL_WIDTH := 0.08
const CHANNEL_WANDER := 0.05
## Islands: one in each of ISLAND_GRID × ISLAND_GRID squares of the map (with ISLAND_CHANCE),
## somewhere in its middle, ISLAND_REACH (shares of the map, as [smallest, largest]) across,
## their coasts wandering by up to ISLAND_WANDER.
const ISLAND_GRID := 4
const ISLAND_CHANCE := 0.8
const ISLAND_REACH := [0.08, 0.14]
const ISLAND_WANDER := 1.0
## The land climbs from the beach over the COAST_RISE of the map nearest the sea (by the
## land's shape), so rivers run down to the sea and mountains stand inland. At the shore it's
## LOWLAND as high as it would be.
const COAST_RISE := 0.12
const LOWLAND := 0.3
## The sea is shallow within SHALLOW_SEA tiles of land, and deep beyond. Lakes on a map with
## seas take LAKES_BY_SEA of their share, of the land away from the coast.
const SHALLOW_SEA := 1
const LAKES_BY_SEA := 0.5

## Share of each lake and sea that is deep. The rest is shallow water along the shore.
const DEEP_WATER_FRACTION := 0.65
## Rivers start as shallow streams and run deep from this many tiles below their source.
const RIVER_DEEP_AFTER := 35
## Along a deep river, every this-many-th tile is a shallow ford people can wade across.
const FORD_SPACING := 30
## Rivers shorter than this many tiles are left out.
const MIN_RIVER_LENGTH := 15
## Least distance between two river sources, in tiles.
const RIVER_SPACING := 20
## How much rivers wander: random elevation added when a river picks its next tile.
const RIVER_MEANDER := 0.006
## Extra elevation a river must save by turning, so on flat land it keeps going straight
## with gentle bends instead of wandering back and forth.
const RIVER_TURN_COST := 0.0015
## A river cuts through a rise up to this high, at most this many tiles in a row, before
## it gives up and ends in a pond.
const RIVER_MAX_RISE := 0.03
const RIVER_MAX_CLIMB := 3
## Deep water this many tiles wide or less between two pieces of land gets a ford.
## Land beyond wider water is an island.
const MAX_FORD_WIDTH := 2
## Grass, hills and dirt within this many tiles of water get extra fertility.
const WATERSIDE_DISTANCE := 2
const WATERSIDE_FERTILITY := 0.15

## How much of a lake or sea shore is muddy dirt, and how much is grass running down to
## the water. The rest is sandy beach.
const MUDDY_SHORE_SHARE := 0.25
const GRASSY_SHORE_SHARE := 0.2
## How much of a lowland river bank is dirt, and how much is gravel. The rest stays grass.
const RIVER_DIRT_SHARE := 0.35
const RIVER_GRAVEL_SHARE := 0.12
## How much of a sandy beach reaches a second tile inland.
const WIDE_BEACH_SHARE := 0.4

## Mountain slopes need denser woodland than open ground before forest grows there.
const MOUNTAIN_FOREST_PENALTY := 30  # On the woodland noise's 0..255 scale.
## Chance of a lone tree on an open tile outside the forests.
const LONE_TREE_CHANCE := 0.01
## Pines grow where the conifer noise (0..1) plus this bias for the ground passes
## PINE_LINE: rarely in the lowlands, often on hills, nearly always on mountains.
const PINE_BIAS := {
	WorldData.Terrain.GRASS: 0.0,
	WorldData.Terrain.HILLS: 0.3,
	WorldData.Terrain.MOUNTAIN: 0.6,
}
const PINE_LINE := 0.75
## Shares of the world covered by tall grass and by flower meadows. Both only grow on
## open grassland and hills outside the forests, and only where the soil is at least
## this fertile.
const TALL_GRASS_SHARE := 0.14
const FLOWER_SHARE := 0.06
const TALL_GRASS_FERTILITY := 0.45
const FLOWER_FERTILITY := 0.6
## Share of the world in wild food patches (wild wheat, beans and vegetables), which only
## grow on open grassland at least this fertile. About half are wheat.
const WILD_FOOD_SHARE := 0.05
const WILD_FOOD_FERTILITY := 0.55
## Chance of a berry bush on an open grassland tile next to a forest.
const BERRY_CHANCE := 0.12

## Fertility multiplier for each terrain: the higher the ground, the poorer the soil.
## Dirt banks are river silt, which is rich; sand and gravel hardly grow anything.
const TERRAIN_FERTILITY := {
	WorldData.Terrain.GRASS: 1.0,
	WorldData.Terrain.HILLS: 0.75,
	WorldData.Terrain.MOUNTAIN: 0.3,
	WorldData.Terrain.IMPASSABLE_MOUNTAIN: 0.0,
	WorldData.Terrain.SHALLOW_WATER: 0.0,
	WorldData.Terrain.DEEP_WATER: 0.0,
	WorldData.Terrain.SAND: 0.1,
	WorldData.Terrain.DIRT: 0.8,
	WorldData.Terrain.GRAVEL: 0.05,
	WorldData.Terrain.FARMLAND: 1.0,
}

# Each part of the world draws its random numbers from its own stream, so changing one
# setting (say, forests) leaves everything else about the world the same. Only ever add
# streams at the end, or every existing seed changes.
enum _Stream {
	LAND, RIDGES, WOODLAND, SOIL, HILLS, MOUNTAINS, IMPASSABLE, FORESTS, WATER, RIVERS,
	MEADOWS, FLOWERS, CONIFERS, SHORES, WILD_FOOD, WILD_FOOD_KINDS, ORE, SEA,
}
## Deposits of each WorldData.Ore (after NONE) for every 100,000 tiles, and how many tiles
## each covers. Copper lies in hills and mountains, tin (rarer) in mountains, and iron
## (commonest) in hills and in low wet ground beside shallow water (bog iron). Gold and
## silver, rarest of all, lie in hills and mountains.
const ORE_DEPOSITS: Array[float] = [0.0, 30.0, 6.0, 40.0, 3.0, 4.0]
const DEPOSIT_TILES := [2, 6]
## Loads of ore in each tile of a deposit (see Towns, mining). At most 255.
const ORE_LOADS := 200


## Only the grassland landscape exists so far, so every world is built the same way.
## `progress`, if given, is told each step as it starts (generating a big world takes a
## few seconds, so the game does it in the background and shows how far it has got).
static func generate(settings: WorldSettings, progress: Progress = null) -> WorldData:
	if progress == null:
		progress = Progress.new()
	var world := WorldData.new(settings.map_size(), settings.world_seed)
	world.name = settings.world_name
	progress.report(Progress.Step.SHAPING_LAND)
	_raise_land(world)
	var hills := _pick_share(HILLS_SHARES[settings.hills], world, _Stream.HILLS)
	var mountains := _pick_share(MOUNTAIN_SHARES[settings.mountains], world, _Stream.MOUNTAINS)
	var impassable := _pick_share(IMPASSABLE_SHARES[settings.mountains], world, _Stream.IMPASSABLE)
	var water := _pick_share(WATER_SHARES[settings.water], world, _Stream.WATER)
	var coast := _shape_seas(world, settings.landscape)
	var land_share := 1.0
	if coast.is_empty():
		_classify_terrain(world, hills, mountains, impassable, water)
	else:
		land_share = 1.0 - coast.count(SEA) / float(coast.size())
		_classify_land(world, coast, hills, mountains, impassable, water * LAKES_BY_SEA)
	progress.report(Progress.Step.RIVERS)
	var rivers := _carve_rivers(world, RIVER_COUNTS[settings.water], land_share)
	progress.report(Progress.Step.SHORES)
	_connect_land(world, coast)
	_shape_shores(world, rivers)
	progress.report(Progress.Step.PLANTS)
	_spread_soil(world)
	_grow_vegetation(world, _pick_share(FOREST_SHARES[settings.forests], world, _Stream.FORESTS) * land_share)
	_scatter_food_plants(world)
	lay_ore(world)
	WorldSimulation.establish(world)
	progress.report(Progress.Step.ANIMALS)
	world.wildlife.populate(world, settings.wildlife)
	progress.report(Progress.Step.PEOPLE)
	world.towns.found_starting_bands(world, settings.people)
	return world


## Elevation: rolling uplands and lowlands, with mountain ranges along ridge lines in
## the uplands. The ridge crests are the highest ground. Each world gets its own scale
## of uplands and ranges, within natural-looking limits.
static func _raise_land(world: WorldData) -> void:
	var rng := _rng(world, _Stream.LAND)
	var land := _noise(world, _Stream.LAND, rng.randf_range(0.006, 0.01), 4)
	var ridges := _noise(world, _Stream.RIDGES, rng.randf_range(0.013, 0.02), 3)
	ridges.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	var lowest := INF
	var highest := -INF
	for y in world.size.y:
		for x in world.size.x:
			# Sample at the middle of each hexagon, measured in tile widths.
			var u := x + 0.5 * (y & 1)
			var v := y * HexGrid.ROW_SPACING
			var upland := land.get_noise_2d(u, v)
			var crest := maxf(ridges.get_noise_2d(u, v), 0.0)
			var height := upland * 0.5 + crest * crest * smoothstep(-0.05, 0.35, upland)
			world.elevation[y * world.size.x + x] = height
			lowest = minf(lowest, height)
			highest = maxf(highest, height)
	for i in world.elevation.size():
		world.elevation[i] = inverse_lerp(lowest, highest, world.elevation[i])


## The highest ground becomes impassable mountains, then mountains, then hills. The
## lowest fills with lakes and seas, deep in the middle and shallow along the shore. Each
## band covers the given share of the world.
static func _classify_terrain(world: WorldData, hills: float, mountains: float, impassable: float,
		water: float) -> void:
	var sorted := world.elevation.duplicate()
	sorted.sort()
	var impassable_from := _level_above(sorted, impassable)
	var mountains_from := _level_above(sorted, impassable + mountains)
	var hills_from := _level_above(sorted, impassable + mountains + hills)
	var water_below := _level_below(sorted, water)
	var deep_below := _level_below(sorted, water * DEEP_WATER_FRACTION)
	for i in world.elevation.size():
		var height := world.elevation[i]
		if height >= impassable_from:
			world.terrain[i] = WorldData.Terrain.IMPASSABLE_MOUNTAIN
		elif height >= mountains_from:
			world.terrain[i] = WorldData.Terrain.MOUNTAIN
		elif height >= hills_from:
			world.terrain[i] = WorldData.Terrain.HILLS
		elif height < deep_below:
			world.terrain[i] = WorldData.Terrain.DEEP_WATER
		elif height < water_below:
			world.terrain[i] = WorldData.Terrain.SHALLOW_WATER
		else:
			world.terrain[i] = WorldData.Terrain.GRASS


# --- Seas --------------------------------------------------------------------------------------

## What each tile of a map with seas is, by _shape_seas: land inland, land on the coast
## (where it climbs from the beach), or sea.
enum { INLAND, COASTAL, SEA }


## Shapes the land of a landscape with seas (SEA_SHARES): marks each tile INLAND, COASTAL or
## SEA, and lowers the land towards the sea (COAST_RISE, LOWLAND), the sea lowest of all.
## Returns nothing for grassland, which has no sea.
@warning_ignore("integer_division")
static func _shape_seas(world: WorldData, landscape: int) -> PackedByteArray:
	var share := _pick_share(SEA_SHARES[landscape], world, _Stream.SEA)
	if share <= 0.0:
		return PackedByteArray()
	var w := world.size.x
	var h := world.size.y
	var noise := _noise(world, _Stream.SEA, SEA_BLOBS[landscape] / float(maxi(w, h)), SEA_OCTAVES[landscape])
	var meander := _noise(world, _Stream.SEA, 3.0 / float(maxi(w, h)), 2)
	meander.seed += 1
	var rng := _rng(world, _Stream.SEA)
	rng.seed = hash([world.world_seed, _Stream.SEA, "shape"])
	var edge := rng.randi_range(0, 3)  # A coast's sea: north, east, south or west.
	var centres := PackedVector2Array()
	if landscape == WorldSettings.Landscape.CONTINENTS:
		var turn := rng.randi_range(0, 3)
		for centre: Vector2 in CONTINENT_CENTRES[rng.randi_range(0, 1)]:
			var c := centre - Vector2(0.5, 0.5)
			for k in turn:
				c = Vector2(-c.y, c.x)  # A quarter turn about the middle.
			c += Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * CONTINENT_JITTER
			centres.append(c + Vector2(0.5, 0.5))
	var reaches := PackedFloat32Array()
	if landscape == WorldSettings.Landscape.ISLANDS:
		for gy in ISLAND_GRID:
			for gx in ISLAND_GRID:
				if rng.randf() >= ISLAND_CHANCE:
					continue
				var spot := Vector2(gx + rng.randf_range(0.2, 0.8), gy + rng.randf_range(0.2, 0.8)) / ISLAND_GRID
				centres.append(spot)
				reaches.append(rng.randf_range(ISLAND_REACH[0], ISLAND_REACH[1]))
	var shape := PackedFloat32Array()
	shape.resize(w * h)
	for y in h:
		for x in w:
			var u := x + 0.5 * (y & 1)
			var v := y * HexGrid.ROW_SPACING
			var blob := (noise.get_noise_2d(u, v) + 1.0) * 0.5
			var across := Vector4(float(y) / h, 1.0 - float(x) / w, 1.0 - float(y) / h, float(x) / w)
			var inner := minf(minf(across.x, across.z), minf(across.y, across.w)) + (blob - 0.5) * EDGE_WANDER
			var at := Vector2(float(x) / w, float(y) / h)
			var value: float
			match landscape:
				WorldSettings.Landscape.COAST:
					value = across[edge] + (blob - 0.5) * COAST_WANDER * 2.0
				WorldSettings.Landscape.CONTINENTS:
					# The nearest centre's land, cut off from the next nearest's by a channel.
					var nearest := INF
					var next := INF
					for centre in centres:
						var d := at.distance_to(centre)
						if d < nearest:
							next = nearest
							nearest = d
						elif d < next:
							next = d
					var apart := next - nearest + meander.get_noise_2d(u, v) * CHANNEL_WANDER
					var channel := maxf(1.0 - absf(apart) / CHANNEL_WIDTH, 0.0)
					value = 1.0 - nearest / CONTINENT_REACH + (blob - 0.5) * CONTINENT_WANDER * 2.0 - 2.0 * channel \
							- (1.0 - smoothstep(0.0, SEA_EDGE, inner))
				_:
					# The highest of the islands' rises here.
					var rise := -1.0
					for k in centres.size():
						rise = maxf(rise, 1.0 - at.distance_to(centres[k]) / reaches[k])
					value = rise + (blob - 0.5) * ISLAND_WANDER - (1.0 - smoothstep(0.0, SEA_EDGE, inner))
			shape[y * w + x] = value
	var sorted := shape.duplicate()
	sorted.sort()
	var shore := _level_below(sorted, share)
	if landscape == WorldSettings.Landscape.ISLANDS:
		shore = 0.0  # Where each island's rise ends.
		share = sorted.bsearch(shore) / float(sorted.size())
	var inland_from := _level_below(sorted, minf(share + COAST_RISE, 1.0))
	var coast := PackedByteArray()
	coast.resize(w * h)
	for i in w * h:
		var rise := smoothstep(shore, inland_from, shape[i])
		world.elevation[i] *= lerpf(LOWLAND, 1.0, rise) if shape[i] >= shore else LOWLAND * 0.5
		coast[i] = SEA if shape[i] < shore else (COASTAL if rise < 1.0 else INLAND)
	return coast


## _classify_terrain for a map with seas: the sea (`coast`) deep, but shallow within
## SHALLOW_SEA tiles of land; on land the highest ground impassable mountains, then
## mountains, then hills, each the given share of the land; and lakes (the `water` share of
## the land) in the lowest ground inland.
static func _classify_land(world: WorldData, coast: PackedByteArray, hills: float, mountains: float,
		impassable: float, water: float) -> void:
	var land := PackedFloat32Array()
	var inland := PackedFloat32Array()
	for i in coast.size():
		if coast[i] != SEA:
			land.append(world.elevation[i])
			if coast[i] == INLAND:
				inland.append(world.elevation[i])
	land.sort()
	inland.sort()
	var impassable_from := _level_above(land, impassable)
	var mountains_from := _level_above(land, impassable + mountains)
	var hills_from := _level_above(land, impassable + mountains + hills)
	var lake_share := water * land.size() / maxf(inland.size(), 1.0)
	var water_below := _level_below(inland, lake_share)
	var deep_below := _level_below(inland, lake_share * DEEP_WATER_FRACTION)
	for i in coast.size():
		var height := world.elevation[i]
		if coast[i] == SEA:
			world.terrain[i] = WorldData.Terrain.DEEP_WATER
		elif height >= impassable_from:
			world.terrain[i] = WorldData.Terrain.IMPASSABLE_MOUNTAIN
		elif height >= mountains_from:
			world.terrain[i] = WorldData.Terrain.MOUNTAIN
		elif height >= hills_from:
			world.terrain[i] = WorldData.Terrain.HILLS
		elif coast[i] == INLAND and height < deep_below:
			world.terrain[i] = WorldData.Terrain.DEEP_WATER
		elif coast[i] == INLAND and height < water_below:
			world.terrain[i] = WorldData.Terrain.SHALLOW_WATER
		else:
			world.terrain[i] = WorldData.Terrain.GRASS
	# The sea is shallow off the shore.
	var frontier := PackedInt32Array()
	for i in coast.size():
		if coast[i] == SEA:
			for next in world.neighbours(i):
				if coast[next] != SEA:
					frontier.append(i)
					break
	for step in SHALLOW_SEA:
		var next_frontier := PackedInt32Array()
		for i in frontier:
			if world.terrain[i] != WorldData.Terrain.DEEP_WATER:
				continue
			world.terrain[i] = WorldData.Terrain.SHALLOW_WATER
			for next in world.neighbours(i):
				if coast[next] == SEA and world.terrain[next] == WorldData.Terrain.DEEP_WATER:
					next_frontier.append(next)
		frontier = next_frontier


## Rivers rise on high ground and run downhill until they reach a lake, the sea, another
## river or the edge of the map. They start as shallow streams and run deep further down,
## with a shallow ford now and then. A river stuck in a hollow ends in a pond. A map with
## seas has rivers for its `land_share` of it.
## Returns 1 for every tile that became river or pond water, 0 elsewhere.
static func _carve_rivers(world: WorldData, count_range: Array, land_share := 1.0) -> PackedByteArray:
	var rivers := PackedByteArray()
	rivers.resize(world.terrain.size())
	var rng := _rng(world, _Stream.RIVERS)
	var per_map := rng.randi_range(count_range[0], count_range[1])
	var count := roundi(per_map * world.size.x * world.size.y / (256.0 * 256.0) * land_share)
	if count <= 0:
		return rivers
	var on_path := PackedByteArray()
	on_path.resize(world.terrain.size())
	for source in _river_sources(world, count, rng):
		var path := _trace_river(world, source, on_path, rng)
		for i in path:
			on_path[i] = 0
		if path.size() < MIN_RIVER_LENGTH:
			continue
		var mouth := path[-1]
		var stuck := not _is_water(world.terrain[mouth]) and not _on_edge(world, mouth)
		for step in path.size():
			var i := path[step]
			if _is_water(world.terrain[i]):
				continue
			var deep := step >= RIVER_DEEP_AFTER and (step - RIVER_DEEP_AFTER) % FORD_SPACING != FORD_SPACING - 1
			world.terrain[i] = WorldData.Terrain.DEEP_WATER if deep else WorldData.Terrain.SHALLOW_WATER
			rivers[i] = 1
		if stuck:
			_make_pond(world, mouth, rivers)
	return rivers


## Where rivers rise: random spots spread out over the high ground. Mountain slopes come
## first so rivers have far to run, then hills, then the highest grassland.
static func _river_sources(world: WorldData, count: int, rng: RandomNumberGenerator) -> PackedInt32Array:
	var sorted := world.elevation.duplicate()
	sorted.sort()
	var high_ground := _level_above(sorted, 0.15)
	var mountains := PackedInt32Array()
	var hills := PackedInt32Array()
	var high_grass := PackedInt32Array()
	for i in world.terrain.size():
		match world.terrain[i]:
			WorldData.Terrain.MOUNTAIN:
				mountains.append(i)
			WorldData.Terrain.HILLS:
				hills.append(i)
			WorldData.Terrain.GRASS:
				if world.elevation[i] >= high_ground:
					high_grass.append(i)
	var candidates := _shuffled(mountains, rng) + _shuffled(hills, rng) + _shuffled(high_grass, rng)
	var sources := PackedInt32Array()
	for candidate in candidates:
		var spot := world.cell_of(candidate)
		var far_enough := true
		for source in sources:
			if HexGrid.distance(spot, world.cell_of(source)) < RIVER_SPACING:
				far_enough = false
				break
		if far_enough:
			sources.append(candidate)
			if sources.size() == count:
				break
	return sources


static func _shuffled(tiles: PackedInt32Array, rng: RandomNumberGenerator) -> PackedInt32Array:
	for i in range(tiles.size() - 1, 0, -1):  # Fisher–Yates.
		var j := rng.randi_range(0, i)
		var swap := tiles[i]
		tiles[i] = tiles[j]
		tiles[j] = swap
	return tiles


## Follows the land downhill from `source` and returns the tiles the river runs through,
## in order, each next to the one before. The last one is where it ends: in water, at
## the map's edge, or stuck in a hollow.
static func _trace_river(world: WorldData, source: int, on_path: PackedByteArray,
		rng: RandomNumberGenerator) -> PackedInt32Array:
	var path := PackedInt32Array([source])
	on_path[source] = 1
	var cell := world.cell_of(source)
	var heading := -1  # The HexGrid.Direction of the last step; -1 before the first.
	var climbing := 0  # Uphill steps in a row.
	while not _on_edge(world, path[-1]) and not (path.size() > 1 and _is_water(world.terrain[path[-1]])):
		var current := world.index_of(cell)
		var best := -1
		var best_score := INF
		for direction in HexGrid.Direction.size():
			var next := world.index_of(HexGrid.neighbour(cell, direction))
			if on_path[next] or world.terrain[next] == WorldData.Terrain.IMPASSABLE_MOUNTAIN:
				continue
			var score := world.elevation[next] + rng.randf() * RIVER_MEANDER
			if heading >= 0 and direction != heading:
				score += RIVER_TURN_COST
			if score < best_score:
				best_score = score
				best = direction
		if best < 0:
			break
		var target_cell := HexGrid.neighbour(cell, best)
		var target := world.index_of(target_cell)
		var rise := world.elevation[target] - world.elevation[current]
		climbing = climbing + 1 if rise > 0.0 else 0
		if rise > RIVER_MAX_RISE or climbing > RIVER_MAX_CLIMB:
			break
		path.append(target)
		on_path[target] = 1
		heading = best
		cell = target_cell
	return path


## A small pond where a river ends in a hollow: deep in the middle, shallow around it.
## Its tiles are marked in `rivers`, since its banks are a river's.
static func _make_pond(world: WorldData, center: int, rivers: PackedByteArray) -> void:
	world.terrain[center] = WorldData.Terrain.DEEP_WATER
	rivers[center] = 1
	for next in world.neighbours(center):
		var ground := world.terrain[next]
		if ground != WorldData.Terrain.IMPASSABLE_MOUNTAIN and not _is_water(ground):
			world.terrain[next] = WorldData.Terrain.SHALLOW_WATER
			rivers[next] = 1


## People on foot should be able to reach all the land. Wherever an impassable ridge or
## a narrow stretch of deep water cuts some land off, the shortest way across is opened:
## a pass of ordinary mountain through the ridge, or a shallow ford through the water.
## Land beyond wider water stays cut off: it's an island, and reaching it needs a boat; and
## so is land across the sea (`coast`, on a map with seas), which is never forded.
static func _connect_land(world: WorldData, coast := PackedByteArray()) -> void:
	var start := _largest_region_tile(world)
	if start < 0:
		return
	var tiles := world.terrain.size()
	var reached := PackedByteArray()
	reached.resize(tiles)
	var came_from := PackedInt32Array()
	came_from.resize(tiles)
	var deep_crossed := PackedByteArray()
	deep_crossed.resize(tiles)
	var queue := PackedInt32Array()
	_flood_region(world, start, reached, queue)
	# Search outwards from the reached land through tiles that can't be walked. Stepping
	# from one of those onto land not reached yet means that land was cut off.
	var head := 0
	while head < queue.size():
		var i := queue[head]
		head += 1
		for next in world.neighbours(i):
			if reached[next]:
				continue
			var ground := world.terrain[next]
			if _is_walkable(ground):
				var blocked := i
				while not _is_walkable(world.terrain[blocked]):
					if world.terrain[blocked] == WorldData.Terrain.IMPASSABLE_MOUNTAIN:
						world.terrain[blocked] = WorldData.Terrain.MOUNTAIN
					else:
						world.terrain[blocked] = WorldData.Terrain.SHALLOW_WATER
					blocked = came_from[blocked]
				_flood_region(world, next, reached, queue)
			elif coast.is_empty() or coast[next] != SEA:
				var deep := deep_crossed[i] + (1 if ground == WorldData.Terrain.DEEP_WATER else 0)
				if deep <= MAX_FORD_WIDTH:
					reached[next] = 1
					came_from[next] = i
					deep_crossed[next] = deep
					queue.append(next)


## A tile in the largest area of walkable land.
static func _largest_region_tile(world: WorldData) -> int:
	var seen := PackedByteArray()
	seen.resize(world.terrain.size())
	var region := PackedInt32Array()
	var best := -1
	var best_size := 0
	for start in world.terrain.size():
		if seen[start] or not _is_walkable(world.terrain[start]):
			continue
		region.clear()
		_flood_region(world, start, seen, region)
		if region.size() > best_size:
			best_size = region.size()
			best = start
	return best


## Marks the walkable region containing `start` as reached and queues all its tiles.
static func _flood_region(world: WorldData, start: int, reached: PackedByteArray, queue: PackedInt32Array) -> void:
	var stack := PackedInt32Array([start])
	reached[start] = 1
	while not stack.is_empty():
		var i := stack[-1]
		stack.resize(stack.size() - 1)
		queue.append(i)
		for next in world.neighbours(i):
			if not reached[next] and _is_walkable(world.terrain[next]):
				reached[next] = 1
				stack.append(next)


## Sand, dirt and gravel along the water's edge, on land next to water. Lakes and seas
## get sandy beaches, two tiles deep in places, with muddy stretches here and there.
## Lowland rivers get dirt banks and the odd gravel bar. Wherever the shore is hilly or
## mountainous it's gravel. Impassable mountains keep their cliffs.
## `rivers` marks the water tiles that belong to rivers and ponds.
static func _shape_shores(world: WorldData, rivers: PackedByteArray) -> void:
	# The shore noise varies the shore along its length. Its values cluster in the middle,
	# so each share becomes a level measured from the noise itself.
	var variety := _noise_bytes(world, _Stream.SHORES, 0.06, 2)
	var muddy_below := _byte_level_below(variety, MUDDY_SHORE_SHARE)
	var grassy_from := _byte_level_above(variety, GRASSY_SHORE_SHARE)
	var river_dirt_from := _byte_level_above(variety, RIVER_DIRT_SHARE)
	var river_gravel_below := _byte_level_below(variety, RIVER_GRAVEL_SHARE)
	var wide_beach_from := _byte_level_above(variety, WIDE_BEACH_SHARE)
	var shore := PackedByteArray()  # The new terrain for each tile, or 0 for no change.
	shore.resize(world.terrain.size())
	for i in world.terrain.size():
		var ground := world.terrain[i]
		if _is_water(ground) or ground == WorldData.Terrain.IMPASSABLE_MOUNTAIN:
			continue
		var by_lake := false
		var by_river := false
		for next in world.neighbours(i):
			if _is_water(world.terrain[next]):
				if rivers[next]:
					by_river = true
				else:
					by_lake = true
		if not (by_lake or by_river):
			continue
		if ground == WorldData.Terrain.HILLS or ground == WorldData.Terrain.MOUNTAIN:
			shore[i] = WorldData.Terrain.GRAVEL
		elif by_lake:
			if variety[i] < muddy_below:
				shore[i] = WorldData.Terrain.DIRT
			elif variety[i] < grassy_from:
				shore[i] = WorldData.Terrain.SAND
		elif variety[i] >= river_dirt_from:
			shore[i] = WorldData.Terrain.DIRT
		elif variety[i] < river_gravel_below:
			shore[i] = WorldData.Terrain.GRAVEL
	# In places, a beach reaches a second tile inland.
	var wide_beach := PackedInt32Array()
	for i in world.terrain.size():
		if world.terrain[i] != WorldData.Terrain.GRASS or shore[i] != 0 or variety[i] < wide_beach_from:
			continue
		for next in world.neighbours(i):
			if shore[next] == WorldData.Terrain.SAND:
				wide_beach.append(i)
				break
	for i in world.terrain.size():
		if shore[i] != 0:
			world.terrain[i] = shore[i]
	for i in wide_beach:
		world.terrain[i] = WorldData.Terrain.SAND


## What grows where. Forests cover about `forest_share` of the world: leafy trees in the
## lowlands, pines on high ground, and a lone tree here and there. Outside the forests,
## grassland and hills have short grass with patches of tall grass and flower meadows.
## Mountain rock away from the forests, sand, dirt, gravel and water stay bare.
static func _grow_vegetation(world: WorldData, forest_share: float) -> void:
	var woodland := _noise_bytes(world, _Stream.WOODLAND, 0.03, 3)
	var meadows := _noise_bytes(world, _Stream.MEADOWS, 0.04, 3)
	var flowers := _noise_bytes(world, _Stream.FLOWERS, 0.06, 2)
	var conifers := _noise_bytes(world, _Stream.CONIFERS, 0.02, 2)
	var forest_line := _forest_line(world, woodland, forest_share)
	var tall_grass_line := _byte_level_above(meadows, TALL_GRASS_SHARE)
	var flower_line := _byte_level_above(flowers, FLOWER_SHARE)
	for i in world.terrain.size():
		var ground := world.terrain[i]
		var open_ground := ground == WorldData.Terrain.GRASS or ground == WorldData.Terrain.HILLS
		if not open_ground and ground != WorldData.Terrain.MOUNTAIN:
			continue
		var line := forest_line + (MOUNTAIN_FOREST_PENALTY if ground == WorldData.Terrain.MOUNTAIN else 0)
		var lone_tree := forest_share > 0.0 and hash(i * 7919 + world.world_seed) % 10000 < LONE_TREE_CHANCE * 10000
		if woodland[i] >= line or lone_tree:
			var pine: bool = conifers[i] / 255.0 + PINE_BIAS[ground] > PINE_LINE
			world.vegetation[i] = WorldData.Vegetation.PINES if pine else WorldData.Vegetation.TREES
		elif not open_ground:
			continue  # Bare mountain rock.
		elif flowers[i] >= flower_line and world.fertility[i] >= FLOWER_FERTILITY:
			world.vegetation[i] = WorldData.Vegetation.FLOWERS
		elif meadows[i] >= tall_grass_line and world.fertility[i] >= TALL_GRASS_FERTILITY:
			world.vegetation[i] = WorldData.Vegetation.TALL_GRASS
		else:
			world.vegetation[i] = WorldData.Vegetation.GRASS


## Wild food: patches of wild wheat, beans and vegetables on fertile open grassland, and
## berry bushes along the edges of the forests.
static func _scatter_food_plants(world: WorldData) -> void:
	var patches := _noise_bytes(world, _Stream.WILD_FOOD, 0.05, 2)
	var kinds := _noise_bytes(world, _Stream.WILD_FOOD_KINDS, 0.015, 1)
	var patch_from := _byte_level_above(patches, WILD_FOOD_SHARE)
	var wheat_below := _byte_level_below(kinds, 0.5)
	var beans_below := _byte_level_below(kinds, 0.75)
	for i in world.terrain.size():
		var plants := world.vegetation[i]
		if world.terrain[i] != WorldData.Terrain.GRASS or Plants.is_tree(plants):
			continue
		if patches[i] >= patch_from and world.fertility[i] >= WILD_FOOD_FERTILITY:
			if kinds[i] < wheat_below:
				world.vegetation[i] = WorldData.Vegetation.WHEAT
			elif kinds[i] < beans_below:
				world.vegetation[i] = WorldData.Vegetation.BEANS
			else:
				world.vegetation[i] = WorldData.Vegetation.VEGETABLES
		elif hash(i * 104729 + world.world_seed) % 1000 < BERRY_CHANCE * 1000 and _beside_trees(world, i):
			world.vegetation[i] = WorldData.Vegetation.BERRIES


static func _beside_trees(world: WorldData, i: int) -> bool:
	for next in world.neighbours(i):
		if Plants.is_tree(world.vegetation[next]):
			return true
	return false


## The woodland noise level above which forest grows so that it covers about `share` of
## the world. Forest only grows thickly on open ground (grass and hills), so the level is
## measured there.
static func _forest_line(world: WorldData, woodland: PackedByteArray, share: float) -> int:
	var open_ground := PackedByteArray()
	for i in woodland.size():
		var ground := world.terrain[i]
		if ground == WorldData.Terrain.GRASS or ground == WorldData.Terrain.HILLS:
			open_ground.append(woodland[i])
	open_ground.sort()
	var wanted := mini(int(share * woodland.size()), open_ground.size())
	return open_ground[open_ground.size() - wanted] if wanted > 0 else 256


## Soil quality varies in broad patches, is poorer on high ground, and is richest close
## to rivers and lakes.
static func _spread_soil(world: WorldData) -> void:
	var soil := _noise_bytes(world, _Stream.SOIL, 0.015, 4)
	var waterside := _near_water(world, WATERSIDE_DISTANCE)
	for i in soil.size():
		var ground := world.terrain[i]
		var fertility: float = lerpf(0.4, 1.0, soil[i] / 255.0) * TERRAIN_FERTILITY[ground]
		var farmland := ground == WorldData.Terrain.GRASS or ground == WorldData.Terrain.HILLS \
				or ground == WorldData.Terrain.DIRT
		if waterside[i] and farmland:
			fertility = minf(fertility + WATERSIDE_FERTILITY, 1.0)
		world.fertility[i] = fertility


## Lays deposits of ore (ORE_DEPOSITS), from the world's seed, so a world always has the
## same: each grows from a tile where its ore can lie to the tiles beside it that can hold it
## too. Saves from before metals get their ore this way as they load. With `precious_only`,
## for a world saved before gold and silver, it lays only those, where a new world of the
## same seed has them, on tiles with no ore, and leaves the rest as it was.
static func lay_ore(world: WorldData, precious_only := false) -> void:
	var tiles := world.terrain.size()
	world.ore_tiles = PackedInt32Array()  # Listed afresh when next wanted.
	var ore := PackedByteArray()
	ore.resize(tiles)
	ore.fill(WorldData.Ore.NONE)
	var ore_left := PackedByteArray()
	ore_left.resize(tiles)
	ore_left.fill(0)
	var rng := _rng(world, _Stream.ORE)
	var wet := _near_water(world, 1)
	# Where each kind can lie, found with the arrays' own searches rather than a loop over
	# every tile: hills and mountains, and the low ground beside water.
	var hills := _all_of(world.terrain, WorldData.Terrain.HILLS)
	var mountains := _all_of(world.terrain, WorldData.Terrain.MOUNTAIN)
	var copper := hills + mountains
	var tin := mountains
	var iron := hills.duplicate()
	for i in _all_of(wet, 1):
		var ground := world.terrain[i]
		if ground == WorldData.Terrain.GRASS or ground == WorldData.Terrain.DIRT:
			iron.append(i)
	var places: Array[PackedInt32Array] = [PackedInt32Array(), copper, tin, iron, copper, copper]
	# (Each kind's deposits are laid after those before it, so adding kinds at the end leaves
	# the others where they were.)
	for kind in range(1, WorldData.Ore.size()):
		var where := places[kind]
		if where.is_empty():
			continue
		for d in roundi(ORE_DEPOSITS[kind] * tiles / 100000.0):
			var start := where[rng.randi_range(0, where.size() - 1)]
			if ore[start] != WorldData.Ore.NONE:
				continue
			var size := rng.randi_range(DEPOSIT_TILES[0], DEPOSIT_TILES[1])
			var deposit := PackedInt32Array([start])
			ore[start] = kind
			ore_left[start] = ORE_LOADS
			var k := 0
			while deposit.size() < size and k < deposit.size():
				for next in world.neighbours(deposit[k]):
					if deposit.size() >= size:
						break
					if ore[next] == WorldData.Ore.NONE and _holds_ore(world, next, kind, wet) and rng.randf() < 0.7:
						ore[next] = kind
						ore_left[next] = ORE_LOADS
						deposit.append(next)
				k += 1
	if not precious_only:
		world.ore = ore
		world.ore_left = ore_left
		return
	for kind in range(WorldData.Ore.GOLD, WorldData.Ore.size()):
		for i in _all_of(ore, kind):
			if world.ore[i] == WorldData.Ore.NONE:
				world.ore[i] = kind
				world.ore_left[i] = ore_left[i]


## Every index of `values` that holds `value`, in order.
static func _all_of(values: PackedByteArray, value: int) -> PackedInt32Array:
	var found := PackedInt32Array()
	var i := values.find(value)
	while i >= 0:
		found.append(i)
		i = values.find(value, i + 1)
	return found


## Whether a tile can hold ore of this kind (see ORE_DEPOSITS); `wet` marks the land
## beside water.
static func _holds_ore(world: WorldData, i: int, kind: int, wet: PackedByteArray) -> bool:
	var ground := world.terrain[i]
	match kind:
		WorldData.Ore.COPPER:
			return ground == WorldData.Terrain.HILLS or ground == WorldData.Terrain.MOUNTAIN
		WorldData.Ore.TIN:
			return ground == WorldData.Terrain.MOUNTAIN
		WorldData.Ore.IRON:
			return ground == WorldData.Terrain.HILLS or ((ground == WorldData.Terrain.GRASS
					or ground == WorldData.Terrain.DIRT) and wet[i] == 1)
		WorldData.Ore.GOLD, WorldData.Ore.SILVER:
			return ground == WorldData.Terrain.HILLS or ground == WorldData.Terrain.MOUNTAIN
	return false


## 1 for every land tile within `distance` steps of water, 0 elsewhere.
static func _near_water(world: WorldData, distance: int) -> PackedByteArray:
	var near := PackedByteArray()
	near.resize(world.terrain.size())
	var frontier := PackedInt32Array()
	for i in world.terrain.size():
		if _is_water(world.terrain[i]):
			frontier.append(i)
	for step in distance:
		var next_frontier := PackedInt32Array()
		for i in frontier:
			for next in world.neighbours(i):
				if not near[next] and not _is_water(world.terrain[next]):
					near[next] = 1
					next_frontier.append(next)
		frontier = next_frontier
	return near


static func _is_walkable(ground: int) -> bool:
	return WorldData.WALK_COSTS[ground] < INF


static func _is_water(ground: int) -> bool:
	return ground == WorldData.Terrain.SHALLOW_WATER or ground == WorldData.Terrain.DEEP_WATER


@warning_ignore("integer_division")
static func _on_edge(world: WorldData, i: int) -> bool:
	var x := i % world.size.x
	var y := i / world.size.x
	return x == 0 or y == 0 or x == world.size.x - 1 or y == world.size.y - 1


## The elevation above which `share` of all tiles lie (nothing, if the share is 0).
static func _level_above(sorted: PackedFloat32Array, share: float) -> float:
	if share <= 0.0:
		return INF
	return sorted[clampi(int((1.0 - share) * sorted.size()), 0, sorted.size() - 1)]


## The noise value (0..255) at or above which about `share` of all tiles lie (256 when the
## share is 0, which nothing reaches).
static func _byte_level_above(values: PackedByteArray, share: float) -> int:
	if share <= 0.0:
		return 256
	var sorted := values.duplicate()
	sorted.sort()
	return sorted[clampi(int((1.0 - share) * sorted.size()), 0, sorted.size() - 1)]


## The noise value (0..255) below which about `share` of all tiles lie (0 when the share
## is 0, which nothing is below).
static func _byte_level_below(values: PackedByteArray, share: float) -> int:
	if share <= 0.0:
		return 0
	var sorted := values.duplicate()
	sorted.sort()
	return sorted[clampi(int(share * sorted.size()), 0, sorted.size() - 1)]


## The elevation below which `share` of all tiles lie (nothing, if the share is 0).
static func _level_below(sorted: PackedFloat32Array, share: float) -> float:
	if share <= 0.0:
		return -INF
	return sorted[clampi(int(share * sorted.size()), 0, sorted.size() - 1)]


static func _pick_share(share_range: Array, world: WorldData, stream: _Stream) -> float:
	return lerpf(share_range[0], share_range[1], _rng(world, stream).randf())


static func _rng(world: WorldData, stream: _Stream) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([world.world_seed, stream])
	return rng


static func _noise(world: WorldData, stream: _Stream, frequency: float, octaves: int) -> FastNoiseLite:
	var noise := FastNoiseLite.new()
	noise.seed = hash([world.world_seed, stream, "noise"])
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = frequency
	noise.fractal_octaves = octaves
	return noise


## Noise sampled once per tile, scaled to 0..255. Rows are closer together than tiles
## along a row, so the noise is made for rows that far apart and then stretched to one
## value per tile, which keeps its patches round on screen.
static func _noise_bytes(world: WorldData, stream: _Stream, frequency: float, octaves: int) -> PackedByteArray:
	var rows := maxi(ceili(world.size.y * HexGrid.ROW_SPACING), 1)
	var image := _noise(world, stream, frequency, octaves).get_image(world.size.x, rows)
	image.convert(Image.FORMAT_L8)
	image.resize(world.size.x, world.size.y, Image.INTERPOLATE_BILINEAR)
	return image.get_data()
