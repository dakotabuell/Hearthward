class_name Weather
extends RefCounted
## The year's weather (docs/humans-plan.md, Phase 6). Each spring a few weather systems
## settle over the map for the year, each a soft-edged patch with a strength from 0.5 to 1:
## a drought, a wet year or a hard winter. Most places have an ordinary year most years. The
## systems come from the world's seed and the year, so a world always has the same weather,
## and they aren't saved. The first year is always ordinary.
##
## - A drought withers the plants: wild food, crops (less beside a ditch) and the forage
##   that animals and foragers live on grow less, and the shallows hold fewer fish. In a
##   strong one the streams and ponds shrink back, so a camp more than a step from water has
##   none, unless it has a well (see Towns.has_water).
## - A wet year grows the plants a little better, and in mid-spring the rivers and lakes
##   flood the low land beside them for a month: crops there are lost, buildings damaged and
##   a flooded camp's stores spoiled, and the water leaves silt that enriches the soil.
## - A hard winter burns more firewood and brings more illness (see Towns and People).
##
## For the simulation, the year's weather is laid on a grid of GRID-tile squares, so looking
## it up takes a few steps. The map draws the systems themselves (TerrainLayer).

enum Kind { DROUGHT, WET, HARD_WINTER }
const KIND_NAMES: Array[String] = ["drought", "wet year", "hard winter"]
## Systems a year, on average: each of MOST_SYSTEMS comes with a chance of
## SYSTEMS_PER_YEAR / MOST_SYSTEMS.
const SYSTEMS_PER_YEAR := 2.5
const MOST_SYSTEMS := 8
## The share of systems that are droughts and wet years; the rest are hard winters.
const DROUGHTS := 0.4
const WET_YEARS := 0.35
## A system's radius in tiles on a Medium map (512 tiles across), scaled with the map's
## size. Hard winters spread WINTER_SPREAD times as far.
const RADIUS_LEAST := 45.0
const RADIUS_MOST := 85.0
const WINTER_SPREAD := 1.5
## A system is at full strength out to FULL of its radius, and fades to nothing at its edge.
const FULL := 0.6
## The squares the simulation looks the weather up in, in tiles.
const GRID := 16
## A drought of strength s: plants grow DROUGHT_GROWTH * s less (crops beside a ditch only
## IRRIGATED_SHARE as much less), the shallows hold DROUGHT_FISH * s fewer fish, and from
## STRONG on, through DRY_MONTHS, a camp more than SHRUNK_WATER tiles from water has none
## nearby without a well.
const DROUGHT_GROWTH := 0.5
const IRRIGATED_SHARE := 0.25
const DROUGHT_FISH := 0.5
const STRONG := 0.5
const SHRUNK_WATER := 1
## The months the water shrinks back in a strong drought: summer and autumn.
const DRY_MONTHS: Array[int] = [3, 8]
## A wet year of strength s: plants grow WET_GROWTH * s more, and from FLOODS on the
## floodplain floods.
const WET_GROWTH := 0.15
const FLOODS := 0.3
## Floods come on FLOOD_DAY of the year (mid-spring), rise over FLOOD_RISE days (a share of
## the floodplain each day) and go down FLOOD_DAYS after they came, leaving FLOOD_SILT * s
## of fertility. A town whose fire is flooded loses FLOOD_STORES of its food.
const FLOOD_DAY := 30
const FLOOD_RISE := 10
const FLOOD_DAYS := 30
const FLOOD_SILT := 0.15
const FLOOD_STORES := 0.33
## A hard winter of strength s: in the winter months towns burn WINTER_WOOD * s more
## firewood, and fall ill WINTER_ILLNESS * s more often.
const WINTER_WOOD := 0.6
const WINTER_ILLNESS := 1.0
## The days of the year the chronicle tells of droughts (early summer, when the rains fail)
## and hard winters, for the towns where a system is at least TOLD strong.
const DROUGHT_TOLD := 90
const WINTER_TOLD := 270
const TOLD := 0.4
## What the HUD says of a tile's weather, by Kind, and when it's SEVERE.
const DESCRIPTIONS: Array[String] = ["drought this year", "a wet year", "a hard winter this year"]
const SEVERE_DESCRIPTIONS: Array[String] = ["severe drought this year", "a very wet year", "a bitter winter this year"]
const SEVERE := 0.75

## This year's systems: their Kind, the tile at the centre, the radius in tiles and the
## strength (0.5 to 1).
var kinds := PackedByteArray()
var centers := PackedInt32Array()
var radii := PackedFloat32Array()
var strengths := PackedFloat32Array()
## The year they're for (counting from 0, -1 before the first), and the grid: for each
## square, the strength of drought, wet year and hard winter there, and how well plants
## grow (1 in an ordinary year).
var year := -1
var grid_width := 0
var dry := PackedFloat32Array()
var wet := PackedFloat32Array()
var cold := PackedFloat32Array()
var growth := PackedFloat32Array()
## The tiles under floodwater now (1 in flood_mask, and listed in flooded), and while the
## floods rise, what they have damaged in each town (town: [buildings, stores spoiled]).
var flood_mask := PackedByteArray()
var flooded := PackedInt32Array()
var _damage := {}


## Makes sure the weather is this year's.
@warning_ignore("integer_division")
func ensure(world: WorldData) -> void:
	var now := world.day / WorldData.DAYS_PER_YEAR
	if now != year or growth.is_empty():
		_make_year(world, now)


## Gets the weather ready for a world that has just been made or loaded: this year's
## systems, and a flood redrawn if the world was saved part-way through one.
func prepare(world: WorldData) -> void:
	year = -1
	ensure(world)
	flooded.clear()
	if not flood_mask.is_empty():
		flood_mask.fill(0)
	var day_of_year := world.day % WorldData.DAYS_PER_YEAR
	if day_of_year > FLOOD_DAY and day_of_year < FLOOD_DAY + FLOOD_DAYS:
		for rise in mini(day_of_year - FLOOD_DAY, FLOOD_RISE):
			_flood_share(world, rise, world.day, false)


## The day's weather: a new year's systems in spring, the chronicle's news of droughts and
## hard winters that reach towns, and the spring floods rising and going down.
func start_day(world: WorldData, day: int) -> void:
	ensure(world)
	var day_of_year := day % WorldData.DAYS_PER_YEAR
	if day_of_year == DROUGHT_TOLD:
		_tell(world, Kind.DROUGHT, "A drought parched the land around %s.", day)
	elif day_of_year == WINTER_TOLD:
		_tell(world, Kind.HARD_WINTER, "A hard winter fell on the land around %s.", day)
	elif day_of_year >= FLOOD_DAY and day_of_year < FLOOD_DAY + FLOOD_RISE:
		if day_of_year == FLOOD_DAY:
			_tell(world, Kind.WET, "The rivers and lakes rose in flood around %s.", day)
		_flood_share(world, day_of_year - FLOOD_DAY, day, true)
		if day_of_year == FLOOD_DAY:
			Bridges.floods(world, day)  # The waters may carry off a bridge beside the flooded ground.
		if day_of_year == FLOOD_DAY + FLOOD_RISE - 1:
			_tell_damage(world, day)
	elif day_of_year == FLOOD_DAY + FLOOD_DAYS:
		_recede(world)


## How well plants grow on a tile this year: 1 in an ordinary year, less in a drought and a
## little more in a wet year. Crops beside a ditch (`irrigated`) feel a drought less. (The
## grid square is worked out here rather than in _square: this runs for every animal that
## eats, and a call costs more than the sum.)
@warning_ignore("integer_division")
func growth_at(world: WorldData, i: int, irrigated := false) -> float:
	if growth.is_empty():
		return 1.0
	var w := world.size.x
	var y := i / w
	var square := (y / GRID) * grid_width + (i - y * w) / GRID
	if irrigated and dry[square] > 0.0:
		return (1.0 - DROUGHT_GROWTH * IRRIGATED_SHARE * dry[square]) * (1.0 + WET_GROWTH * wet[square])
	return growth[square]


## The strength of this year's drought, wet year or hard winter at a tile, from the grid:
## 0 where it's an ordinary year.
@warning_ignore("integer_division")
func dry_at(world: WorldData, i: int) -> float:
	if dry.is_empty():
		return 0.0
	var w := world.size.x
	var y := i / w
	return dry[(y / GRID) * grid_width + (i - y * w) / GRID]


func wet_at(world: WorldData, i: int) -> float:
	return wet[_square(world, i)] if not wet.is_empty() else 0.0


func cold_at(world: WorldData, i: int) -> float:
	return cold[_square(world, i)] if not cold.is_empty() else 0.0


## The strength of this year's weather of `kind` at a tile, worked out from the systems
## themselves (finer than the grid).
func amount(world: WorldData, i: int, kind: Kind) -> float:
	var most := 0.0
	var cell := world.cell_of(i)
	for k in kinds.size():
		if kinds[k] == kind:
			most = maxf(most, _strength(world, k, cell))
	return most


func is_flooded(i: int) -> bool:
	return i < flood_mask.size() and flood_mask[i] != 0


## "drought this year", "flooded", or empty in an ordinary year: for the HUD.
func describe_at(world: WorldData, i: int) -> String:
	var parts := PackedStringArray()
	if is_flooded(i):
		parts.append("flooded")
	for kind in Kind.size():
		var strength := amount(world, i, kind)
		if strength >= 0.25:
			parts.append(SEVERE_DESCRIPTIONS[kind] if strength >= SEVERE else DESCRIPTIONS[kind])
	return " · ".join(parts)


## This year's systems for the map's shader: for each, its centre and radius in map
## pixels, and its Kind times 4 plus its strength.
func for_drawing(world: WorldData) -> PackedVector4Array:
	var systems := PackedVector4Array()
	for k in kinds.size():
		var at := HexGrid.center(world.cell_of(centers[k]))
		systems.append(Vector4(at.x, at.y, radii[k] * HexGrid.WIDTH, kinds[k] * 4.0 + strengths[k]))
	return systems


# --- The year's systems ------------------------------------------------------------------------

func _make_year(world: WorldData, now: int) -> void:
	year = now
	kinds.clear()
	centers.clear()
	radii.clear()
	strengths.clear()
	var scale := sqrt(float(world.size.x) * world.size.y) / 512.0
	for k in MOST_SYSTEMS:
		if now == 0 or _roll(world, now, k, 0) >= SYSTEMS_PER_YEAR / MOST_SYSTEMS:
			continue
		var pick := _roll(world, now, k, 1)
		var kind := Kind.DROUGHT if pick < DROUGHTS else (Kind.WET if pick < DROUGHTS + WET_YEARS else Kind.HARD_WINTER)
		kinds.append(kind)
		var x := mini(int(_roll(world, now, k, 2) * world.size.x), world.size.x - 1)
		var y := mini(int(_roll(world, now, k, 3) * world.size.y), world.size.y - 1)
		centers.append(y * world.size.x + x)
		radii.append(lerpf(RADIUS_LEAST, RADIUS_MOST, _roll(world, now, k, 4)) * scale
				* (WINTER_SPREAD if kind == Kind.HARD_WINTER else 1.0))
		strengths.append(0.5 + 0.5 * _roll(world, now, k, 5))
	_lay_grid(world)


## Lays the year's systems on the grid.
@warning_ignore("integer_division")
func _lay_grid(world: WorldData) -> void:
	grid_width = ceili(world.size.x / float(GRID))
	var grid_height := ceili(world.size.y / float(GRID))
	var squares := grid_width * grid_height
	# Each layer by name: packed arrays are copied when assigned, so an alias would be
	# written to instead.
	dry.resize(squares)
	dry.fill(0.0)
	wet.resize(squares)
	wet.fill(0.0)
	cold.resize(squares)
	cold.fill(0.0)
	for k in kinds.size():
		var center := world.cell_of(centers[k])
		var reach := ceili(radii[k] / GRID) + 1
		for gy in range(maxi(center.y / GRID - reach, 0), mini(center.y / GRID + reach, grid_height - 1) + 1):
			for gx in range(maxi(center.x / GRID - reach, 0), mini(center.x / GRID + reach, grid_width - 1) + 1):
				var strength := _strength(world, k, Vector2i(gx * GRID + GRID / 2, gy * GRID + GRID / 2))
				var square := gy * grid_width + gx
				match kinds[k]:
					Kind.DROUGHT:
						dry[square] = maxf(dry[square], strength)
					Kind.WET:
						wet[square] = maxf(wet[square], strength)
					_:
						cold[square] = maxf(cold[square], strength)
	growth.resize(squares)
	for square in squares:
		growth[square] = (1.0 - DROUGHT_GROWTH * dry[square]) * (1.0 + WET_GROWTH * wet[square])


## System k's strength at a tile: full out to FULL of its radius, fading to nothing at
## its edge.
func _strength(world: WorldData, k: int, cell: Vector2i) -> float:
	var center := world.cell_of(centers[k])
	var dx := (cell.x + 0.5 * (cell.y & 1)) - (center.x + 0.5 * (center.y & 1))
	var dy := (cell.y - center.y) * 0.75
	var reach := sqrt(dx * dx + dy * dy) / radii[k]
	return strengths[k] * (1.0 - smoothstep(FULL, 1.0, reach))


@warning_ignore("integer_division")
func _square(world: WorldData, i: int) -> int:
	var w := world.size.x
	var y := i / w
	return (y / GRID) * grid_width + (i - y * w) / GRID


# --- Floods ------------------------------------------------------------------------------------

## The floods rise over the `rise`th share of the floodplain (land a step from water, listed
## by Wildlife), where the year is wet enough: the water covers the low ground there, and if
## `harm`, ruins the crops, damages the buildings (a dwelling by what it's built of:
## Humans.FLOOD_HARMS), spoils a flooded camp's stores and washes away the forage.
@warning_ignore("integer_division")
func _flood_share(world: WorldData, rise: int, day: int, harm: bool) -> void:
	if wet.is_empty() or not _any(Kind.WET):
		return
	var plain := world.wildlife.floodplain
	var tiles := world.terrain.size()
	if flood_mask.size() != tiles:
		flood_mask.resize(tiles)
		flood_mask.fill(0)
	var towns := world.towns
	var homes := {}  # Camp fire tile: its town.
	if harm:
		for t in towns.culture.size():
			if towns.culture[t] >= 0:
				homes[towns.home[t]] = t
	for k in range(plain.size() * rise / FLOOD_RISE, plain.size() * (rise + 1) / FLOOD_RISE):
		var i := plain[k]
		var ground := world.terrain[i]
		if wet_at(world, i) < FLOODS or not (ground == WorldData.Terrain.GRASS or ground == WorldData.Terrain.DIRT
				or ground == WorldData.Terrain.SAND or ground == WorldData.Terrain.GRAVEL
				or ground == WorldData.Terrain.FARMLAND):
			continue
		flood_mask[i] = 1
		flooded.append(i)
		world.changed_tiles.append(i)
		if not harm:
			continue
		if ground == WorldData.Terrain.FARMLAND and world.vegetation[i] in Plants.CROPS:
			WorldSimulation.ruin_crop(world, world.cell_of(i))
		world.forage[i] = 0.0
		world.forage_grown[i] = Wildlife.growing_days(day)
		var built := world.structure[i]
		var damaged := Towns.DAMAGED.has(built) and Towns._roll(world, i, day, 77) < float(Humans.FLOOD_HARMS.get(built, 1.0))
		if not damaged and not homes.has(i):
			continue
		var t: int = homes[i] if homes.has(i) else towns.camp_near(world, i)
		if t < 0:
			continue
		var damage: Array = _damage.get(t, [PackedStringArray(), false])
		if damaged:
			BuildingStyles.remember(world, i, built, BuildingStyles.look_of_town(world, t), true)
			world.structure[i] = Towns.DAMAGED[built]
			var buildings: PackedStringArray = damage[0]
			buildings.append(Towns.BUILDING_NAMES[built][0])
			damage[0] = buildings
		if homes.has(i):
			towns.food[t] *= 1.0 - FLOOD_STORES
			damage[1] = true
		_damage[t] = damage


## Tells the chronicle what the floods have done to each town, once they've risen.
func _tell_damage(world: WorldData, day: int) -> void:
	var towns := world.towns
	for t: int in _damage:
		if towns.culture[t] < 0:
			continue
		towns._count_buildings(world, t)
		var damage: Array = _damage[t]
		var parts := PackedStringArray()
		var buildings: PackedStringArray = damage[0]
		if not buildings.is_empty():
			parts.append("damaged %s's %s" % [towns.town_name[t], Towns._list(_counted(buildings))])
		if damage[1]:
			parts.append("spoiled a third of %s stores" % ("their" if not buildings.is_empty() else towns.town_name[t] + "'s"))
		world.chronicle.add(day, Chronicle.Kind.WEATHER, "The floods %s." % " and ".join(parts), t)
	_damage.clear()


## The water goes down, leaving silt.
func _recede(world: WorldData) -> void:
	for i in flooded:
		flood_mask[i] = 0
		world.fertility[i] = minf(world.fertility[i] + FLOOD_SILT * wet_at(world, i), 1.0)
		world.changed_tiles.append(i)
	flooded.clear()


# --- Helpers -----------------------------------------------------------------------------------

## The chronicle's news of this year's systems of `kind`: the towns where one is at least
## TOLD strong (a wet year, strong enough to flood), up to three of them by name.
func _tell(world: WorldData, kind: Kind, text: String, day: int) -> void:
	var towns := world.towns
	for k in kinds.size():
		if kinds[k] != kind:
			continue
		var reached := PackedInt32Array()
		var least := FLOODS if kind == Kind.WET else TOLD
		for t in towns.culture.size():
			if towns.culture[t] >= 0 and _strength(world, k, world.cell_of(towns.home[t])) >= least:
				reached.append(t)
		if reached.is_empty():
			continue
		var names := PackedStringArray()
		for t in reached.slice(0, 3):
			names.append(towns.town_name[t])
		if reached.size() > 3:
			names.append("%d other band%s" % [reached.size() - 3, "" if reached.size() == 4 else "s"])
		world.chronicle.add(day, Chronicle.Kind.WEATHER, text % Towns._list(names), reached[0])


func _any(kind: Kind) -> bool:
	for k in kinds:
		if k == kind:
			return true
	return false


## "huts", "2 huts and a well" from a list of building names, one per building.
static func _counted(names: PackedStringArray) -> PackedStringArray:
	var counts := {}
	for building in names:
		counts[building] = counts.get(building, 0) + 1
	var parts := PackedStringArray()
	for building: String in counts:
		parts.append(building if counts[building] == 1 else "%d %ss" % [counts[building], building])
	return parts


func _roll(world: WorldData, now: int, k: int, what: int) -> float:
	return Towns._roll(world, 4000037 + k, now, what)
