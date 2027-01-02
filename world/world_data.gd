class_name WorldData
extends RefCounted
## The land a civilization lives on: rows of hexagonal tiles (see HexGrid). Per-tile
## values are stored in flat arrays, where the tile at (x, y), column x of row y, is at
## index y * size.x + x. How the land changes over time is in WorldSimulation.

## The ground of a tile. Saves store these numbers, so only ever add new ones at the end.
enum Terrain { GRASS, HILLS, MOUNTAIN, IMPASSABLE_MOUNTAIN, SHALLOW_WATER, DEEP_WATER, SAND, DIRT, GRAVEL, FARMLAND }
## What grows on a tile. Saves store these numbers too: only ever add new ones at the end.
## Wheat, beans and vegetables grow wild on open land and as crops on farmland.
enum Vegetation { NONE, GRASS, TALL_GRASS, FLOWERS, TREES, PINES, WHEAT, BEANS, VEGETABLES, BERRIES }
## What people have built on a tile, or are building (SITE). Saves store these as numbers:
## only ever add new ones at the end. A GARDEN marks farmland sown as a garden (see Towns), a
## DITCH carries water to the fields beside it. The DAMAGED_ ones are buildings burned or
## flooded, waiting to be repaired, and a RUIN is what's left of an abandoned building (what
## stood there: remains). A PEN holds a town's tame animals. A SHRINE and a TEMPLE are where
## a town keeps its faith, and STONES (standing stones) mark its sacred place, a little way
## off. A KEEP is a stone castle. PALISADE and STONE_WALLS never stand on a tile: they're
## what a building site is raising, the town's walls (see walls). Dwellings follow the ages:
## HUT, then HOUSE (timber, once a town works bronze), then STONE_TIMBER_HOUSE (a storey of
## stone under timber, once it knows masonry or works iron, with stone near camp), then
## STONE_HOUSE (once it knows masonry, with stone enough near camp: see Towns._dwelling); and
## a TEMPLE is rebuilt as a STONE_TEMPLE, and that as a GREAT_TEMPLE. What a dwelling is
## built of decides how it stands up to fire, flood and raiders (Humans.FIRE_CATCHES and the
## rest). A RAM and a CATAPULT are an army's siege engines, standing before a town's walls
## (Armies). From POTTERY to SMOKEHOUSE are the artisans' workshops, one for each
## Artisans.Trade, in its order: a pottery, a smithy, a carpenter's shop, a weaving shed, dye
## works, a tannery, a masons' lodge, a brewhouse, a bakehouse, a chandlery, a goldsmith's
## shop and a smokehouse; and from POTTERY_WORKS to CURING_HOUSE the works they grow into in
## big towns, in the same order (Artisans.WORKS). A BRICKWORKS fires bricks and roof tiles, an
## OIL_PRESS presses oil from the harvest, and a SAWMILL, FULLING_MILL and HAMMER_MILL are
## mills turned by water for the carpenters, weavers and smiths; a HORSE_MILL grinds grain
## where no watermill or windmill can (Industry). From PRIESTS_HOUSE on are a temple's
## modules, beside it (Modules): its priests' house and tower, and its faith's sacred place,
## a GROVE, SACRED_POOL, CARVED_POLES, CAIRN or ALTAR by its spirit. A BARROW, a TOMB and a
## ROYAL_TOMB are a ruling house's tomb, past its town's fields (Tombs); a FOUNTAIN, a STATUE
## and a MONUMENT stand in a town's square (Decorations). Last, the homes a town packs tighter
## as it grows (TownPlans.dense_home): ROW_HOUSES, a row of timber houses sharing their walls;
## a STONE_ROW, a row of them in stone; and a TENEMENT, a block of storeys round a stair, in a
## planned city. How many households each dwelling shelters is Humans.HOUSEHOLDS.
enum Structure {
	NONE, TENT, CAMPFIRE, HUT, DRYING_RACK, STORAGE_PIT, SITE, GARDEN, DITCH, WELL,
	DAMAGED_HUT, DAMAGED_RACK, DAMAGED_PIT, DAMAGED_WELL, RUIN, PEN, SHRINE, TEMPLE, STONES,
	SMELTER, PALISADE, STONE_WALLS, KEEP, HOUSE, STONE_HOUSE, STONE_TEMPLE, RAM, CATAPULT, INN, CLAMP,
	BARN, WATERMILL, WINDMILL, DOCK, SHIP, STONE_TIMBER_HOUSE,
	POTTERY, SMITHY, CARPENTRY, WEAVERY, DYEWORKS, TANNERY, LODGE, BREWHOUSE, BAKEHOUSE, CHANDLERY, GOLDSMITHY,
	SMOKEHOUSE,
	POTTERY_WORKS, IRONWORKS, JOINERY, CLOTH_HALL, DYERS_HALL, TANYARD, MASONS_YARD, BREWERY, BAKERY, CANDLE_WORKS,
	MINT, CURING_HOUSE,
	BRICKWORKS, OIL_PRESS, SAWMILL, FULLING_MILL, HAMMER_MILL, HORSE_MILL,
	GREAT_TEMPLE, PRIESTS_HOUSE, TEMPLE_TOWER, GROVE, SACRED_POOL, CARVED_POLES, CAIRN, ALTAR,
	BARROW, TOMB, ROYAL_TOMB, FOUNTAIN, STATUE, MONUMENT,
	ROW_HOUSES, STONE_ROW, TENEMENT,
}
## Buildings take up their tile (docs/humans-plan.md, Phase 8j): the solid ones, by
## Structure, can be gone into (as the end of a way) and out of, but never through, by people
## or animals (passable; PathFinder, People._closer, Wildlife, Roads.route). Tents, fires,
## racks, pits, wells, gardens, ditches, sites, ruins, standing stones, shrines, sacred places,
## barrows, what stands in a town's square and siege engines can be walked over or round
## within their tile.
const SOLID: Array[int] = [0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 1, 0, 1, 0, 0, 1, 1, 1, 1, 0, 0, 1, 1,
		1, 1, 1, 0, 0, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
		1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
		1, 1, 1, 1, 1, 1,
		1, 1, 1, 0, 0, 0, 0, 0,
		0, 1, 1, 0, 0, 0,
		1, 1, 1]
## The buildings with a roof to go in under: someone inside one isn't drawn (PeopleLayer).
## (Workshops and works have their yards, where their artisans are seen at work, as a
## brickworks has.)
const INDOORS: Array[int] = [0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 1, 1, 1, 0, 0, 1, 0,
		1, 1, 1, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
		0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
		0, 1, 1, 1, 1, 1,
		1, 1, 1, 0, 0, 0, 0, 0,
		0, 0, 0, 0, 0, 0,
		1, 1, 1]
## The ore a tile holds (see WorldGenerator.lay_ore). Saves store these numbers: only ever
## add new ones at the end. Gold and silver, from GOLD on, are precious: worked into
## treasure, not tools (Towns.found).
enum Ore { NONE, COPPER, TIN, IRON, GOLD, SILVER }
const ORE_NAMES: Array[String] = ["", "copper", "tin", "iron", "gold", "silver"]

## How long crossing a tile on foot takes compared with open grass. INF means it can't be
## walked: impassable mountains can't be crossed at all, and deep water needs a boat or
## swimming.
const WALK_COSTS := {
	Terrain.GRASS: 1.0,
	Terrain.HILLS: 1.5,
	Terrain.MOUNTAIN: 2.0,
	Terrain.IMPASSABLE_MOUNTAIN: INF,
	Terrain.SHALLOW_WATER: 2.0,
	Terrain.DEEP_WATER: INF,
	Terrain.SAND: 1.25,
	Terrain.DIRT: 1.0,
	Terrain.GRAVEL: 1.25,
	Terrain.FARMLAND: 1.0,
}

## The calendar: twelve 30-day months, three to a season, starting with spring.
const DAYS_PER_MONTH := 30
const MONTHS_PER_YEAR := 12
const DAYS_PER_YEAR := DAYS_PER_MONTH * MONTHS_PER_YEAR
const SEASONS: Array[String] = ["Spring", "Summer", "Autumn", "Winter"]

## The name the player gave the world.
var name := "New World"
## Which save file holds this world (see WorldSaves). Empty until it is first saved.
var save_id := ""
## Width and height in tiles.
var size: Vector2i
## The seed the world was generated from. The same seed gives the same world.
var world_seed: int
## Days since the world began. Day 0 is the first day of spring in year 1.
var day := 0
## How far through the current day the world is, from 0 to 1 (see WorldSimulation.advance).
## Not saved: a world is saved between days.
var day_progress := 0.0
## The Terrain of each tile.
var terrain := PackedByteArray()
## Height of each tile, from 0.0 (lowest ground) to 1.0 (highest peak).
var elevation := PackedFloat32Array()
## How well each tile can grow plants right now, from 0.0 (barren) to 1.0 (very fertile).
## It wears down under crops and recovers towards natural_fertility when left alone.
var fertility := PackedFloat32Array()
## The fertility each tile's soil returns to when it is left alone.
var natural_fertility := PackedFloat32Array()
## The Vegetation growing on each tile.
var vegetation := PackedByteArray()
## Age in years of the trees on each tile. Food plants keep their stage of the year here
## instead (WorldSimulation.FoodStage).
var plant_age := PackedByteArray()
## Logs of lumber the trees on each tile would give.
var wood := PackedFloat32Array()
## Food ready to gather on each tile: grain, beans, vegetables or berries.
var food := PackedFloat32Array()
## The crop last harvested on each tile (a Vegetation value, or NONE), for crop rotation.
var last_crop := PackedByteArray()
## The share of each tile's forage (the grass and leaves animals graze) that was left when
## it was last grazed, from 0 to 1, and how many days of growing (Wildlife.growing_days)
## had passed by then. It grows back from then on: see Wildlife.forage_left.
var forage := PackedFloat32Array()
var forage_grown := PackedFloat32Array()
## What people have built on each tile: a Structure.
var structure := PackedByteArray()
## What stood on each burned or ruined tile (a DAMAGED_ one or a RUIN), and the look it was
## built in, so it's drawn as what it was (docs/humans-plan.md, Phase 10): tile → the
## Structure plus 256 times one more than its look (BuildingStyles.remember). Tiles burned or
## ruined before a world kept them aren't listed, and are drawn as any burned hut or ruin.
var remains := {}
## The walls along each tile's edges (see Walls): a bit for each edge with a wall, by
## HexGrid.Direction, and Walls.STONE and Walls.BREACHED.
var walls := PackedByteArray()
## The road on each tile (see Roads): its Roads.Kind in the low bits, and Roads.GATE where a
## gate stands in a town's walls (Roads.BROKEN once it's broken).
var roads := PackedByteArray()
## The bridge on each tile (see Bridges): its Bridges.Kind where a bridge crosses deep water,
## and Bridges.RUIN where only the piers of a stone bridge are left.
var bridges := PackedByteArray()
## The look each road bears (Roads.look_of): one more than its builders' style in the region
## of the land round the tile (a BuildingStyles look), so a road keeps its look after its
## builders are gone. 0 where none is recorded, and a road is drawn as its kind alone.
var road_looks := PackedByteArray()
## The Ore in each tile, and the loads of it left to dig (see Towns, mining).
var ore := PackedByteArray()
var ore_left := PackedByteArray()
## Every tile that had ore when the world was made or loaded (see ensure_ore_tiles), so towns
## needn't look over the map for it. Spent ones stay listed. Not saved.
var ore_tiles := PackedInt32Array()
## The animals living on the land.
var wildlife := Wildlife.new()
## The people, their towns, their peoples, what the towns think of each other, and the
## history of it all.
var people := People.new()
var towns := Towns.new()
var cultures := Cultures.new()
var relations := Relations.new()
var parties := Parties.new()
var caravans := Caravans.new()
var armies := Armies.new()
var ships := Ships.new()
var road_works := RoadWorks.new()
var chronicle := Chronicle.new()
## The great events, kept in full, and the realms there have been, with yearly samples of
## them and of the world (docs/humans-plan.md, Phase 9).
var annals := Annals.new()
var history := History.new()
## The faiths people follow, and the houses chiefs rule from: each house's name (after its
## founder, as its people say it now: Names.house_name), and the people it was founded among
## (-1 for a house from a save from before names, whose name never changes).
var faiths := Faiths.new()
var houses := PackedStringArray()
var house_culture := PackedInt32Array()
## Each house's tomb (Tombs): the tile it stands on, -1 until its town raises one.
var house_tomb := PackedInt32Array()
## This year's weather: droughts, wet years and floods, hard winters. Not saved: it comes from
## the seed and the year (see Weather).
var weather := Weather.new()
## Every tile's neighbours, six to a tile in HexGrid.Direction order, -1 off the map.
## Looking them up here is much quicker than working them out. Not saved: see
## ensure_neighbour_table.
var neighbour_table := PackedInt32Array()
## The stretch of land each tile belongs to, as people walk (wading the shallows but not
## the deep): tiles in the same region can be walked between, and an island is a region of
## its own. -1 for deep water and impassable mountains. Not saved: see ensure_regions.
var regions := PackedInt32Array()
## How many tiles each stretch of land in `regions` has, by its number.
var region_sizes := PackedInt32Array()
## The stretch of water each tile belongs to (a lake or sea, with the rivers that run into
## it), -1 for land, and how many tiles each has, by its number. Not saved: see
## ensure_waters.
var waters := PackedInt32Array()
var water_sizes := PackedInt32Array()
## Tiles whose look changed since the map was last redrawn. The world scene redraws and
## clears them. Not saved.
var changed_tiles := PackedInt32Array()
## The tiles with food plants or farmland, which WorldSimulation visits every month, and
## a 1 in seasonal_mask for each of them. WorldSimulation keeps both. Not saved.
var seasonal_tiles := PackedInt32Array()
var seasonal_mask := PackedByteArray()
## How many of seasonal_tiles get visited this month: the ones listed when it began.
var seasonal_count := 0
## The eras the chronicle has told of (see Eras): bits of each era's first town, of most of
## the world's people living in it, and of a dark age having come since. Not saved: a loaded
## world counts those it has reached.
var eras_told := 0


func _init(world_size := Vector2i.ZERO, seed_value := 0) -> void:
	size = world_size
	world_seed = seed_value
	var tiles := size.x * size.y
	terrain.resize(tiles)
	elevation.resize(tiles)
	fertility.resize(tiles)
	natural_fertility.resize(tiles)
	vegetation.resize(tiles)
	plant_age.resize(tiles)
	wood.resize(tiles)
	food.resize(tiles)
	last_crop.resize(tiles)
	forage.resize(tiles)
	forage.fill(1.0)
	forage_grown.resize(tiles)
	structure.resize(tiles)
	walls.resize(tiles)
	roads.resize(tiles)
	bridges.resize(tiles)
	road_looks.resize(tiles)
	ore.resize(tiles)
	ore_left.resize(tiles)


## Lists the tiles with ore (ore_tiles), if they aren't listed yet. Returns them.
func ensure_ore_tiles() -> PackedInt32Array:
	if ore_tiles.is_empty() and ore.size() == terrain.size():
		var found := PackedInt32Array()
		for kind in range(1, Ore.size()):
			var i := ore.find(kind)
			while i >= 0:
				found.append(i)
				i = ore.find(kind, i + 1)
		found.sort()
		ore_tiles = found
	return ore_tiles


func has_cell(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < size.x and cell.y < size.y


func index_of(cell: Vector2i) -> int:
	return cell.y * size.x + cell.x


@warning_ignore("integer_division")
func cell_of(index: int) -> Vector2i:
	return Vector2i(index % size.x, index / size.x)


## The indexes of the tiles next to tile `i` that are inside the map: six, or fewer at
## the map's edges.
@warning_ignore("integer_division")
func neighbours(i: int) -> PackedInt32Array:
	var w := size.x
	var x := i % w
	var y := i / w
	var result := PackedInt32Array()
	if x < w - 1:
		result.append(i + 1)
	if x > 0:
		result.append(i - 1)
	# In the rows above and below, the two neighbours are the tile straight up (or down)
	# and the one to its left in an even row, or to its right in an odd row.
	var first := x - 1 + (y & 1)
	var has_first := first >= 0
	var has_second := first + 1 < w
	if y > 0:
		var above := i - x - w + first
		if has_first:
			result.append(above)
		if has_second:
			result.append(above + 1)
	if y < size.y - 1:
		var below := i - x + w + first
		if has_first:
			result.append(below)
		if has_second:
			result.append(below + 1)
	return result


## Works out neighbour_table, unless it's already there.
@warning_ignore("integer_division")
func ensure_neighbour_table() -> void:
	var w := size.x
	var h := size.y
	if neighbour_table.size() == w * h * 6:
		return
	neighbour_table.resize(w * h * 6)
	var k := 0
	for y in h:
		var odd := y & 1
		for x in w:
			for direction in 6:
				var step: Vector2i = HexGrid.ODD_ROW_STEPS[direction] if odd else HexGrid.EVEN_ROW_STEPS[direction]
				var nx := x + step.x
				var ny := y + step.y
				neighbour_table[k] = ny * w + nx if nx >= 0 and ny >= 0 and nx < w and ny < h else -1
				k += 1


## Whether someone who can go on `access` (bits of WorldData.Terrain, as Humans.ACCESS) can step on
## tile `i`: on terrain its bit lets it, or over a bridge, which only those who wade shallow water
## cross (Bridges). The path finder and People._closer, which run often, say the same in line.
func can_enter(i: int, access: int) -> bool:
	return (access >> terrain[i]) & 1 == 1 \
			or bridges[i] & Bridges.KIND != 0 and (access >> Terrain.SHALLOW_WATER) & 1 == 1


## Whether something making for `goal` can step on tile `i` on the way, for the buildings:
## not through a solid one (SOLID), unless it's where it's going. (Terrain is the caller's.)
func passable(i: int, goal: int) -> bool:
	return i == goal or SOLID[structure[i]] == 0


## Works out `waters`, unless it's done (the water doesn't change shape), and returns it.
## One pass over the map, flooding each stretch of water in turn.
func ensure_waters() -> PackedInt32Array:
	if waters.size() == terrain.size():
		return waters
	ensure_neighbour_table()
	var tiles := terrain.size()
	waters.resize(tiles)
	waters.fill(-1)
	water_sizes.clear()
	var queue := PackedInt32Array()
	queue.resize(tiles)
	var body := 0
	for start in tiles:
		if waters[start] >= 0 or (terrain[start] != Terrain.SHALLOW_WATER and terrain[start] != Terrain.DEEP_WATER):
			continue
		waters[start] = body
		queue[0] = start
		var head := 0
		var tail := 1
		while head < tail:
			var i := queue[head]
			head += 1
			for k in range(i * 6, i * 6 + 6):
				var next := neighbour_table[k]
				if next >= 0 and waters[next] < 0 \
						and (terrain[next] == Terrain.SHALLOW_WATER or terrain[next] == Terrain.DEEP_WATER):
					waters[next] = body
					queue[tail] = next
					tail += 1
		body += 1
		water_sizes.append(tail)
	return waters


## Works out `regions`, unless it's done (the land doesn't change shape), and returns it.
## One pass over the map, flooding each stretch of land in turn.
func ensure_regions() -> PackedInt32Array:
	if regions.size() == terrain.size():
		return regions
	ensure_neighbour_table()
	var tiles := terrain.size()
	var walkable := PackedByteArray()  # By WorldData.Terrain.
	for ground in Terrain.size():
		walkable.append((Humans.ACCESS >> ground) & 1)
	regions.resize(tiles)
	regions.fill(-1)
	region_sizes.clear()
	var queue := PackedInt32Array()
	queue.resize(tiles)
	var region := 0
	for start in tiles:
		if regions[start] >= 0 or walkable[terrain[start]] == 0:
			continue
		regions[start] = region
		queue[0] = start
		var head := 0
		var tail := 1
		while head < tail:
			var i := queue[head]
			head += 1
			for k in range(i * 6, i * 6 + 6):
				var next := neighbour_table[k]
				if next >= 0 and regions[next] < 0 and walkable[terrain[next]] == 1:
					regions[next] = region
					queue[tail] = next
					tail += 1
		region += 1
		region_sizes.append(tail)
	return regions


## How long crossing the tile on foot takes compared with open grass, or INF if it can't
## be walked.
func walk_cost(cell: Vector2i) -> float:
	return WALK_COSTS[terrain[index_of(cell)]]


func is_walkable(cell: Vector2i) -> bool:
	return walk_cost(cell) < INF


func is_water(cell: Vector2i) -> bool:
	var ground := terrain[index_of(cell)]
	return ground == Terrain.SHALLOW_WATER or ground == Terrain.DEEP_WATER


## Whether the tile is wooded (leafy trees or pines).
func has_trees(cell: Vector2i) -> bool:
	var plants := vegetation[index_of(cell)]
	return plants == Vegetation.TREES or plants == Vegetation.PINES


## The month of the year, from 0 (the first month of spring) to 11.
@warning_ignore("integer_division")
func month() -> int:
	return (day / DAYS_PER_MONTH) % MONTHS_PER_YEAR


## The year, counting from 1.
@warning_ignore("integer_division")
func year() -> int:
	return day / DAYS_PER_YEAR + 1


## The season, from 0 (spring) to 3 (winter).
@warning_ignore("integer_division")
func season() -> int:
	return month() / 3


## "early spring", "mid-summer" or "late winter", for a month from 0 to 11.
@warning_ignore("integer_division")
static func time_of_year(month_number: int) -> String:
	return ["early ", "mid-", "late "][month_number % 3] + SEASONS[month_number / 3].to_lower()


## "Year 3 · Summer, day 41", for the HUD and the save list.
@warning_ignore("integer_division")
func date_text() -> String:
	var day_of_season := day % (DAYS_PER_YEAR / SEASONS.size()) + 1
	return "Year %d · %s, day %d" % [year(), SEASONS[season()], day_of_season]
