class_name WorldSimulation
extends RefCounted
## How the land changes as time passes, and what people can take from it.
##
## Time passes a day at a time, and the work is spread over the days so that no day has
## much to do, however big the map:
## - Once a year, on a day of its own, each tile's trees grow, age and may die, and a
##   meadow beside trees may get a seedling. Trees put on wood (logs) towards a full size
##   set by their kind and the soil. Old trees die, and a young tree or open ground takes
##   their place, so woodland comes and goes a little over the years.
## - Once a month, each tile with food plants or farmland is visited. Food ripens in its
##   season and wild food nobody gathers is gone once the season is over. A crop nobody
##   harvests spoils in the field, and farmland soil rests while no crop grows on it.
## - Woods and meadows renew the land (Phase 8d): soil under trees grows richer than it
##   was, year by year, and under meadows less so; fields resting beside them recover
##   sooner; meadows bloom more beside woods and flowers; and the wild animals the land
##   supports grow with its woods and meadows (Wildlife.count_support).
##
## People (not in the game yet) take wood and food, and sow and harvest crops. Every
## harvest wears the soil out, and growing the same crop again and again wears it out
## much faster.
##
## Everything random comes from the world seed and the date, so a world always unfolds
## the same way. Visits go by the date and the tile as they are now, never by what an
## earlier visit did, so nothing goes wrong when a save is loaded part-way through a month.

## Years a tree takes to reach about two thirds of its full size.
const GROWTH_YEARS := 20.0
## Share of the gap to their full size that trees grow (in wood) each year, so a stand
## that was thinned out takes about ten years to grow back. Coppice, leafy trees cut down to
## their stumps (with under COPPICE_BELOW of their wood left), sprouts from its old roots
## COPPICE_GROWTH times as fast.
const WOOD_GROWTH := 0.17
const COPPICE_BELOW := 0.25
const COPPICE_GROWTH := 2.0
## Trees younger than this are seedlings and saplings, too small to give any lumber.
const SAPLING_YEARS := 5
## Trees start dying of old age at OLD_AGE years, and all are dead by OLDEST.
const OLD_AGE := 80
const OLDEST := 160
## Chance each year that a tree of any age is lost to a storm, fire or disease.
const MISHAP_CHANCE := 0.003
## When a tree dies, the chance on the richest soil that a young tree of the same kind
## takes its place. The poorer the soil, the likelier a meadow takes over instead.
const REGROWTH_CHANCE := 0.7
## Meadows nobody has grazed for a year change a little each year. Short grass grows tall
## (TALL_GRASS_CHANCE on the richest soil, nothing below TALL_GRASS_FERTILITY), tall grass
## blooms on rich soil (BLOOM_CHANCE, from FLOWER_FERTILITY), and frost, drought and fire
## knock tall grass and flowers back to short grass (DIE_BACK_CHANCE). Left alone, about a
## quarter of the fertile meadows stand tall, as when the world began; grazing keeps them
## short (see Wildlife).
const TALL_GRASS_CHANCE := 0.02
const BLOOM_CHANCE := 0.02
const DIE_BACK_CHANCE := 0.04
const TALL_GRASS_FERTILITY := 0.45
const FLOWER_FERTILITY := 0.6
## Chance each year, on the richest soil, that a meadow with trees on all six sides gets
## a seedling. Fewer trees around it make it less likely, so gaps in a forest close up
## within decades while its edges creep out only slowly.
const SEEDLING_CHANCE := 0.05
## Share of the gap to its natural fertility that farmland without a crop makes up each
## month.
const SOIL_RECOVERY := 0.02
## Harvesting the same crop as last time wears the soil out this many times faster.
const NO_ROTATION_PENALTY := 3.0
## A garden's crop yields GARDEN_YIELD of a plot's (it's tended less), and a field with a
## ditch beside it IRRIGATED_YIELD times as much.
const GARDEN_YIELD := 0.5
const IRRIGATED_YIELD := 1.5
## Amounts of food or wood smaller than this count as none.
const TRACE := 0.05
## Tiles take their turns in this stride through the map, which shares no factor with the
## number of tiles, so the updates are scattered rather than sweeping across it.
const UPDATE_STRIDE := 7919
## The shares of each day's work that go to the tiles' yearly turns, the seasonal visits
## and the animals; people take the rest (see advance).
const TILE_SHARE := 0.12
const SEASONAL_SHARE := 0.03
const ANIMAL_SHARE := 0.6

## Where a food plant is in its year. Food plants keep this in WorldData.plant_age, which
## only trees use for their age.
## - GROWING: no food on it yet this year.
## - RIPE: it has ripened this year, and WorldData.food holds what is left of its food.
## - SOWN_LATE: a crop sown during its ripe months, too late to ripen until next year.
enum FoodStage { GROWING, RIPE, SOWN_LATE }

enum _Roll { STARTING_AGE, DEATH, REGROWTH, MEADOW, SEEDLING, MEADOW_GROWTH, RUIN, ROAD }
## Ruins crumble away with this chance a year, divided by how much longer than most the ruin
## of what stood there lasts (RUIN_LASTS, by WorldData.Structure, as WorldData.remains has it):
## wattle, thatch and timber soon rot into the grass, while stone stands for generations, and
## a house's tomb longest of all (Tombs).
const RUIN_FADES := 0.08
const RUIN_LASTS := {
	WorldData.Structure.HUT: 0.6, WorldData.Structure.DRYING_RACK: 0.5, WorldData.Structure.STORAGE_PIT: 0.5,
	WorldData.Structure.HOUSE: 0.8, WorldData.Structure.STONE_TIMBER_HOUSE: 1.5,
	WorldData.Structure.STONE_HOUSE: 2.5, WorldData.Structure.STONE_TEMPLE: 2.5, WorldData.Structure.KEEP: 3.0,
	WorldData.Structure.GREAT_TEMPLE: 3.0, WorldData.Structure.TEMPLE_TOWER: 3.0, WorldData.Structure.PRIESTS_HOUSE: 1.5,
	WorldData.Structure.TOMB: 5.0, WorldData.Structure.ROYAL_TOMB: 8.0, WorldData.Structure.FOUNTAIN: 2.5,
	WorldData.Structure.ROW_HOUSES: 0.8, WorldData.Structure.STONE_ROW: 2.5, WorldData.Structure.TENEMENT: 2.0,
}
## Leaf litter and roots: soil under trees makes up FOREST_SOIL of the gap each year to
## FOREST_RICHNESS above its natural fertility (as far as 1), and under meadows MEADOW_SOIL
## of the gap to MEADOW_RICHNESS above it. Worn-out soil left to them recovers so, over
## decades.
const FOREST_RICHNESS := 0.2
const FOREST_SOIL := 0.03
const MEADOW_RICHNESS := 0.1
const MEADOW_SOIL := 0.015
## Tall grass blooms (BLOOM_CHANCE) up to 1 + FOREST_BLOOM times as often with woods on all
## six sides, and up to 1 + MEADOW_BLOOM times with flowers all round.
const FOREST_BLOOM := 2.0
const MEADOW_BLOOM := 1.0
## Farmland resting beside woods recovers (SOIL_RECOVERY) up to 1 + WOODED_REST times as
## fast, beside meadows up to 1 + MEADOW_REST.
const WOODED_REST := 1.0
const MEADOW_REST := 0.5
## Saplings planted on soil poorer than this, or on hills, are pines; others leafy trees.
const PINE_SOIL := 0.35


## Gives a newly made world its starting state: forests of every age with the wood to
## match, food plants just sprouting, soil at its natural fertility, and the calendar at
## the first day of spring.
static func establish(world: WorldData) -> void:
	world.day = 0
	world.natural_fertility = world.fertility.duplicate()
	for i in world.vegetation.size():
		world.food[i] = 0.0
		world.last_crop[i] = WorldData.Vegetation.NONE
		world.plant_age[i] = FoodStage.GROWING
		world.wood[i] = 0.0
		if Plants.is_tree(world.vegetation[i]):
			# Mostly growing and mature trees, with a few old ones near the end of their lives.
			var age := 1 + int(_chance(world, i, 0, _Roll.STARTING_AGE) * (OLD_AGE + 15))
			world.plant_age[i] = age
			world.wood[i] = wood_capacity(world, i, age)


## Gets a world ready to run: lists the tiles that need a visit every month, and works out
## what the animals and people need to know about the land and each other. advance_day does this itself if needed,
## but calling it while a world loads avoids a pause later.
static func prepare(world: WorldData) -> void:
	world.ensure_regions()
	world.wildlife.prepare(world)
	world.weather.prepare(world)
	world.relations.prepare()
	world.people.prepare(world)
	world.towns.prepare(world)
	world.armies.prepare(world)
	world.ships.prepare(world)
	world.history.prepare(world)
	Eras.prepare(world)
	var tiles := world.terrain.size()
	world.seasonal_tiles.clear()
	world.seasonal_mask.resize(tiles)
	world.seasonal_mask.fill(0)
	for turn in tiles:
		var i := (turn * UPDATE_STRIDE) % tiles
		if _is_seasonal(world, i):
			world.seasonal_mask[i] = 1
			world.seasonal_tiles.append(i)
	world.seasonal_count = world.seasonal_tiles.size()


## Moves the world on by `days`, which can be a fraction of a day: the game moves it on a
## little every frame, so a day's work is spread over the frames it takes. Each day, in this
## order, that day's share of the tiles take their yearly turn, that day's share of the food
## plants and farmland their monthly visit, the animals their turns (see Wildlife), and the
## people theirs (see People and Towns). The order never changes, however the day is split
## up, so a world always unfolds the same way. Tiles whose look changed are added to
## world.changed_tiles.
static func advance(world: WorldData, days: float) -> void:
	# Whole days are counted off one by one; what's left of the last is too small to matter
	# once it's below a millionth of a day.
	while days > 1e-6:
		var from := world.day_progress
		var to := minf(from + days, 1.0)
		_advance_part(world, from, to)
		if to < 1.0:
			world.day_progress = to
			return
		days -= 1.0 - from
		world.day += 1
		world.day_progress = 0.0


## Finishes the day under way, or moves the world on by a whole day if none is.
static func advance_day(world: WorldData) -> void:
	_advance_part(world, world.day_progress, 1.0)
	world.day += 1
	world.day_progress = 0.0


static func advance_days(world: WorldData, days: int) -> void:
	for d in days:
		advance_day(world)


## Part of a day's work, from `from` to `to` (shares of the day). TILE_SHARE of the day goes
## to the tiles' yearly turns, SEASONAL_SHARE to the seasonal visits, ANIMAL_SHARE to the
## animals and the rest to the people, which roughly matches how long each takes.
static func _advance_part(world: WorldData, from: float, to: float) -> void:
	if from == 0.0:
		_start_day(world)
	_yearly_turns(world, _stretch(from, 0.0, TILE_SHARE), _stretch(to, 0.0, TILE_SHARE))
	var seasonal_end := TILE_SHARE + SEASONAL_SHARE
	_seasonal_visits(world, _stretch(from, TILE_SHARE, seasonal_end), _stretch(to, TILE_SHARE, seasonal_end))
	var animal_end := seasonal_end + ANIMAL_SHARE
	world.wildlife.advance_part(world, _stretch(from, seasonal_end, animal_end), _stretch(to, seasonal_end, animal_end))
	world.people.advance_part(world, _stretch(from, animal_end, 1.0), _stretch(to, animal_end, 1.0))


## How far `share` of the day is through the stretch of it from `start` to `end`, from 0
## (not yet begun) to 1 (done).
static func _stretch(share: float, start: float, end: float) -> float:
	return clampf((share - start) / (end - start), 0.0, 1.0)


static func _start_day(world: WorldData) -> void:
	if world.seasonal_mask.size() != world.terrain.size():
		prepare(world)
	elif world.day % WorldData.DAYS_PER_YEAR == 0:
		_drop_unseasonal_tiles(world)
		world.wildlife.count_support(world)
	world.weather.start_day(world, world.day)
	if world.day % WorldData.DAYS_PER_MONTH == 0:
		# Tiles listed from now on wait for next month, so this month's share of each day
		# stays the same.
		world.seasonal_count = world.seasonal_tiles.size()
		Eras.monthly(world, world.day)
		world.history.monthly(world, world.day)
		if world.day % WorldData.DAYS_PER_YEAR == 0 and world.day > 0:
			Leanings.yearly(world, world.day)  # Peoples' ways drift with what befell them.


## The yearly turns of the tiles from `from` to `to` of the way through today's share: trees
## grow, meadows spread, ruins crumble and roads far from any town decay (Roads).
@warning_ignore("integer_division")
static func _yearly_turns(world: WorldData, from: float, to: float) -> void:
	if to <= from:
		return
	var tiles := world.terrain.size()
	var day_of_year := world.day % WorldData.DAYS_PER_YEAR
	var year := world.year()
	var first := tiles * day_of_year / WorldData.DAYS_PER_YEAR
	var count := tiles * (day_of_year + 1) / WorldData.DAYS_PER_YEAR - first
	for turn in range(first + int(count * from), first + int(count * to)):
		var i := (turn * UPDATE_STRIDE) % tiles
		var plants := world.vegetation[i]
		var changed := false
		if plants == WorldData.Vegetation.TREES or plants == WorldData.Vegetation.PINES:
			changed = _grow_tree(world, i, year)
		elif plants == WorldData.Vegetation.GRASS or plants == WorldData.Vegetation.TALL_GRASS \
				or plants == WorldData.Vegetation.FLOWERS:
			# Roots: the soil grows richer (_enrich, worked out here as a call costs more).
			var soil := world.fertility[i]
			var richest := minf(world.natural_fertility[i] + MEADOW_RICHNESS, 1.0)
			if soil < richest:
				world.fertility[i] = soil + (richest - soil) * MEADOW_SOIL
			changed = _seed_meadow(world, i, year) or _grow_meadow(world, i, year)
		if world.structure[i] == WorldData.Structure.RUIN and _chance(world, i, year, _Roll.RUIN) \
				< RUIN_FADES / float(RUIN_LASTS.get(BuildingStyles.former(world, i), 1.0)):
			world.structure[i] = WorldData.Structure.NONE
			world.remains.erase(i)
			changed = true
		if world.roads[i] & Roads.KIND and Roads.decay(world, i, _chance(world, i, year, _Roll.ROAD)):
			changed = true
		if changed:
			world.changed_tiles.append(i)


## The monthly visits to food plants and farmland from `from` to `to` of the way through
## today's share.
@warning_ignore("integer_division")
static func _seasonal_visits(world: WorldData, from: float, to: float) -> void:
	if to <= from:
		return
	var day_of_month := world.day % WorldData.DAYS_PER_MONTH
	var all := world.seasonal_count
	var first := all * day_of_month / WorldData.DAYS_PER_MONTH
	var count := all * (day_of_month + 1) / WorldData.DAYS_PER_MONTH - first
	var month := world.month()
	for k in range(first + int(count * from), first + int(count * to)):
		var i := world.seasonal_tiles[k]
		if _visit_seasonal_tile(world, i, month):
			world.changed_tiles.append(i)


## The logs a tile's trees hold when grown as far as their age allows on its soil.
static func wood_capacity(world: WorldData, i: int, age: int) -> float:
	if age < SAPLING_YEARS:
		return 0.0
	var full: float = Plants.TREES[world.vegetation[i]].max_wood
	return full * lerpf(0.4, 1.0, world.fertility[i]) * (1.0 - exp(-age / GROWTH_YEARS))


## The chance a tree of this age dies within the year.
static func death_chance(age: int) -> float:
	return MISHAP_CHANCE + clampf(float(age - OLD_AGE) / (OLDEST - OLD_AGE), 0.0, 1.0)


## How big a tree looks: 0 seedling, 1 young, 2 mature, 3 old.
static func tree_size(age: int) -> int:
	if age < SAPLING_YEARS:
		return 0
	if age < 20:
		return 1
	return 2 if age < OLD_AGE else 3


## Cuts up to `logs` of lumber from a tile's trees and returns how many were cut. The
## trees left standing grow back over the years, but cutting the last of the wood fells
## them all and leaves the tile clear; or, if `coppice` and they're leafy trees, leaves
## their stumps to sprout again: coppice, whose old roots grow it back as fast as a stand
## that was thinned. Saplings have nothing to cut.
static func take_wood(world: WorldData, cell: Vector2i, logs: float, coppice := false) -> float:
	var i := world.index_of(cell)
	if not Plants.is_tree(world.vegetation[i]) or world.wood[i] < TRACE:
		return 0.0
	var cut := minf(logs, world.wood[i])
	world.wood[i] -= cut
	if world.wood[i] < 1.0:
		world.wood[i] = 0.0
		if coppice and world.vegetation[i] == WorldData.Vegetation.TREES:
			return cut  # The stumps sprout again from their old roots.
		world.plant_age[i] = 0
		world.vegetation[i] = _cleared_ground(world, i, world.year())
		world.changed_tiles.append(i)
	return cut


## Gathers up to `amount` of the food ready on a wild plant or berry bush and returns how
## much was gathered. Farmed crops are brought in with harvest_crop instead.
static func take_food(world: WorldData, cell: Vector2i, amount: float) -> float:
	var i := world.index_of(cell)
	if not Plants.is_food_plant(world.vegetation[i]) or world.terrain[i] == WorldData.Terrain.FARMLAND:
		return 0.0
	var gathered := minf(amount, world.food[i])
	world.food[i] -= gathered
	if gathered > 0.0 and world.food[i] < TRACE:
		world.food[i] = 0.0
		world.changed_tiles.append(i)
	return gathered


## Sows a crop (wheat, beans or vegetables) on a tile, turning it into farmland. Only
## open land with soil can be farmed: grassland, hills, dirt or farmland, without trees.
## The crop ripens in its ripe months; one sown during them only ripens the next year.
## Returns whether it worked.
static func sow_crop(world: WorldData, cell: Vector2i, crop: int) -> bool:
	var i := world.index_of(cell)
	if not crop in Plants.CROPS or world.has_trees(cell):
		return false
	if not (_is_open(world.terrain[i]) or world.terrain[i] == WorldData.Terrain.DIRT
			or world.terrain[i] == WorldData.Terrain.FARMLAND):
		return false
	var ripe: Array = Plants.FOOD[crop].ripe
	var month := world.month()
	world.terrain[i] = WorldData.Terrain.FARMLAND
	world.vegetation[i] = crop
	world.food[i] = 0.0
	world.plant_age[i] = FoodStage.SOWN_LATE if month >= ripe[0] and month <= ripe[1] else FoodStage.GROWING
	if world.seasonal_mask.size() == world.terrain.size() and not world.seasonal_mask[i]:
		world.seasonal_mask[i] = 1
		world.seasonal_tiles.append(i)
	world.changed_tiles.append(i)
	return true


## A crop ruined while still growing, eaten or trampled by animals: the field is left
## bare until it is sown again.
static func ruin_crop(world: WorldData, cell: Vector2i) -> void:
	var i := world.index_of(cell)
	world.vegetation[i] = WorldData.Vegetation.NONE
	world.food[i] = 0.0
	world.plant_age[i] = 0
	world.changed_tiles.append(i)


## Seedlings eaten by browsing animals: the tile goes back to open ground.
static func kill_seedlings(world: WorldData, cell: Vector2i) -> void:
	var i := world.index_of(cell)
	world.vegetation[i] = _cleared_ground(world, i, world.year())
	world.plant_age[i] = 0
	world.wood[i] = 0.0
	world.changed_tiles.append(i)


## Brings in a ripe crop: returns its food and leaves the field fallow. The harvest
## changes the soil's fertility by the crop's soil effect (beans restore it; the others
## wear it down), and wears it down NO_ROTATION_PENALTY times as much when the same crop
## was harvested there last time.
static func harvest_crop(world: WorldData, cell: Vector2i) -> float:
	var i := world.index_of(cell)
	var crop := world.vegetation[i]
	if world.terrain[i] != WorldData.Terrain.FARMLAND or not crop in Plants.CROPS or world.food[i] < TRACE:
		return 0.0
	var harvest := world.food[i]
	_end_harvest(world, i)
	return harvest


## Reaps up to `amount` of a ripe crop, a little at a time, and returns how much was reaped.
## Once the last of it is in, the field is harvested (see harvest_crop).
static func reap(world: WorldData, cell: Vector2i, amount: float) -> float:
	var i := world.index_of(cell)
	if world.terrain[i] != WorldData.Terrain.FARMLAND or not world.vegetation[i] in Plants.CROPS or world.food[i] < TRACE:
		return 0.0
	var reaped := minf(amount, world.food[i])
	world.food[i] -= reaped
	if world.food[i] < TRACE:
		_end_harvest(world, i)
	return reaped


## A field's harvest is in: the soil changes by the crop's effect (worse with no rotation),
## and the field is left fallow.
static func _end_harvest(world: WorldData, i: int) -> void:
	var crop := world.vegetation[i]
	var effect: float = Plants.FOOD[crop].soil
	if effect < 0.0 and world.last_crop[i] == crop:
		effect *= NO_ROTATION_PENALTY
	world.fertility[i] = clampf(world.fertility[i] + effect, 0.0, 1.0)
	world.last_crop[i] = crop
	world.food[i] = 0.0
	world.plant_age[i] = 0
	world.vegetation[i] = WorldData.Vegetation.NONE
	world.changed_tiles.append(i)


## A tile's yearly turn with trees: they age and may die, and otherwise put on wood.
## Returns whether the tile's look changed.
static func _grow_tree(world: WorldData, i: int, year: int) -> bool:
	var size_before := tree_size(world.plant_age[i])
	var age := mini(world.plant_age[i] + 1, 255)
	world.plant_age[i] = age
	if _chance(world, i, year, _Roll.DEATH) < death_chance(age):
		_replace_dead_tree(world, i, year)
		return true
	# Leaf litter: the soil grows richer (_enrich, worked out here as a call costs more).
	var soil := world.fertility[i]
	var richest := minf(world.natural_fertility[i] + FOREST_RICHNESS, 1.0)
	if soil < richest:
		world.fertility[i] = soil + (richest - soil) * FOREST_SOIL
	var full := wood_capacity(world, i, age)
	var wood := world.wood[i]
	if wood < full:
		var coppice := wood < COPPICE_BELOW * full and world.vegetation[i] == WorldData.Vegetation.TREES
		world.wood[i] = wood + (full - wood) * WOOD_GROWTH * (COPPICE_GROWTH if coppice else 1.0)
	return tree_size(age) != size_before


## A dead tree is followed by a young tree of the same kind or, more often on poor soil,
## by a meadow (or bare rock on a mountain).
static func _replace_dead_tree(world: WorldData, i: int, year: int) -> void:
	world.wood[i] = 0.0
	world.plant_age[i] = 0
	var regrowth := REGROWTH_CHANCE * lerpf(0.4, 1.0, world.fertility[i])
	if _chance(world, i, year, _Roll.REGROWTH) >= regrowth:
		world.vegetation[i] = _cleared_ground(world, i, year)


## A meadow's yearly turn: if there are trees beside it, it may get a seedling of their
## kind. The richer the soil and the more trees around it, the likelier.
static func _seed_meadow(world: WorldData, i: int, year: int) -> bool:
	# Roll first: most years nothing happens, and then the neighbours needn't be looked at.
	var roll := _chance(world, i, year, _Roll.SEEDLING)
	var best_chance := SEEDLING_CHANCE * world.fertility[i]
	if roll >= best_chance:
		return false
	var parent: int = WorldData.Vegetation.NONE
	var trees := 0
	for next in world.neighbours(i):
		if Plants.is_tree(world.vegetation[next]):
			parent = world.vegetation[next]
			trees += 1
	if roll >= best_chance * trees / 6.0:
		return false
	world.vegetation[i] = parent
	world.plant_age[i] = 0
	world.wood[i] = 0.0
	return true


## How much more readily tall grass blooms beside woods and flowers (see FOREST_BLOOM).
static func _bloom_factor(world: WorldData, i: int) -> float:
	world.ensure_neighbour_table()
	var woods := 0
	var flowers := 0
	for k in range(i * 6, i * 6 + 6):
		var next := world.neighbour_table[k]
		if next < 0:
			continue
		var plants := world.vegetation[next]
		if Plants.IS_TREE[plants] == 1:
			woods += 1
		elif plants == WorldData.Vegetation.FLOWERS:
			flowers += 1
	return 1.0 + (FOREST_BLOOM * woods + MEADOW_BLOOM * flowers) / 6.0


## How much faster farmland rests beside woods and meadows (see WOODED_REST).
static func _rest_factor(world: WorldData, i: int) -> float:
	var woods := 0
	var meadows := 0
	for k in range(i * 6, i * 6 + 6):
		var next := world.neighbour_table[k]
		if next < 0:
			continue
		var plants := world.vegetation[next]
		if Plants.IS_TREE[plants] == 1:
			woods += 1
		elif plants == WorldData.Vegetation.GRASS or plants == WorldData.Vegetation.TALL_GRASS \
				or plants == WorldData.Vegetation.FLOWERS:
			if world.terrain[next] != WorldData.Terrain.FARMLAND:
				meadows += 1
	return 1.0 + (WOODED_REST * woods + MEADOW_REST * meadows) / 6.0


## Soil under trees or a meadow: a step of `rate` of the way to `richness` above its natural
## fertility (see FOREST_SOIL).
static func _enrich(world: WorldData, i: int, richness: float, rate: float) -> void:
	var target := minf(world.natural_fertility[i] + richness, 1.0)
	var soil := world.fertility[i]
	if soil < target:
		world.fertility[i] = soil + (target - soil) * rate


## Whether saplings can be planted on a tile: open ground (grassland or hills) under a
## meadow or bare, with nothing built on it and no road across it.
static func can_plant(world: WorldData, i: int) -> bool:
	var plants := world.vegetation[i]
	return _is_open(world.terrain[i]) and world.structure[i] == WorldData.Structure.NONE and world.roads[i] == 0 \
			and (plants == WorldData.Vegetation.NONE or plants == WorldData.Vegetation.GRASS
			or plants == WorldData.Vegetation.TALL_GRASS or plants == WorldData.Vegetation.FLOWERS)


## Plants saplings on a tile (see can_plant): pines on hills and poor soil, leafy trees
## elsewhere, which grow into woods as wild ones do. Returns whether it could.
static func plant_trees(world: WorldData, i: int) -> bool:
	if not can_plant(world, i):
		return false
	var poor := world.terrain[i] == WorldData.Terrain.HILLS or world.fertility[i] < PINE_SOIL
	world.vegetation[i] = WorldData.Vegetation.PINES if poor else WorldData.Vegetation.TREES
	world.plant_age[i] = 0
	world.wood[i] = 0.0
	world.changed_tiles.append(i)
	return true


## A meadow nobody has grazed for a year changes a little: see TALL_GRASS_CHANCE.
static func _grow_meadow(world: WorldData, i: int, year: int) -> bool:
	var fertility := world.fertility[i]
	if fertility < TALL_GRASS_FERTILITY \
			or Wildlife.growing_days(world.day) - world.forage_grown[i] < Wildlife.GROWING_DAYS_PER_YEAR:
		return false
	var roll := _chance(world, i, year, _Roll.MEADOW_GROWTH)
	var grown: int = world.vegetation[i]
	match world.vegetation[i]:
		WorldData.Vegetation.GRASS:
			if roll < TALL_GRASS_CHANCE * fertility:
				grown = WorldData.Vegetation.TALL_GRASS
		WorldData.Vegetation.TALL_GRASS:
			if roll < DIE_BACK_CHANCE:
				grown = WorldData.Vegetation.GRASS
			elif fertility >= FLOWER_FERTILITY and roll < DIE_BACK_CHANCE + BLOOM_CHANCE * (1.0 + FOREST_BLOOM + MEADOW_BLOOM) \
					and roll < DIE_BACK_CHANCE + BLOOM_CHANCE * _bloom_factor(world, i):
				grown = WorldData.Vegetation.FLOWERS
		WorldData.Vegetation.FLOWERS:
			if roll < DIE_BACK_CHANCE:
				grown = WorldData.Vegetation.GRASS
	if grown == world.vegetation[i]:
		return false
	world.vegetation[i] = grown
	return true


## A food plant or farmland tile's monthly visit. Returns whether its look changed. Tiles
## that have lost their food plants and farmland since they were listed are passed over
## until the yearly tidy-up drops them.
static func _visit_seasonal_tile(world: WorldData, i: int, month: int) -> bool:
	var farmed := world.terrain[i] == WorldData.Terrain.FARMLAND
	if Plants.is_food_plant(world.vegetation[i]):
		return _grow_food(world, i, month, farmed)
	if farmed:
		# Farmland soil rests while no crop grows on it: sooner beside woods and meadows.
		var gap := world.natural_fertility[i] - world.fertility[i]
		if gap != 0.0:
			var rest := SOIL_RECOVERY * (_rest_factor(world, i) if gap > 0.0 and world.neighbour_table.size() == world.terrain.size() * 6
					else 1.0)
			world.fertility[i] = world.natural_fertility[i] if absf(gap) < 0.001 else world.fertility[i] + gap * rest
	return false


## Food plants ripen in their ripe months, and their food can be gathered or harvested
## until the last of them. After that, wild food nobody gathered has dropped, rotted or
## been eaten, and the plants grow again the next year; a ripe crop nobody harvested
## spoils in the field, leaving it fallow. A crop sown too late to ripen this year grows
## on and ripens the next.
static func _grow_food(world: WorldData, i: int, month: int, farmed: bool) -> bool:
	var plants := world.vegetation[i]
	var ripe: Array = Plants.FOOD[plants].ripe
	var stage := world.plant_age[i]
	if month >= ripe[0] and month <= ripe[1]:
		if stage != FoodStage.GROWING:
			return false
		# The year's weather: a drought withers the crop (less beside a ditch), a wet year
		# swells it.
		var irrigated := farmed and world.neighbour_table.size() == world.terrain.size() * 6 and Towns.irrigated(world, i)
		world.food[i] = Plants.food_yield(plants, world.fertility[i], farmed) * (_farm_yield(world, i) if farmed else 1.0) \
				* world.weather.growth_at(world, i, irrigated)
		world.plant_age[i] = FoodStage.RIPE
		return true
	if stage == FoodStage.RIPE:
		world.food[i] = 0.0
		world.plant_age[i] = FoodStage.GROWING
		if farmed:
			world.vegetation[i] = WorldData.Vegetation.NONE
		return true
	if stage == FoodStage.SOWN_LATE:
		world.plant_age[i] = FoodStage.GROWING
		return true
	return false


## How a field's yield compares with a plot's: less for a garden, more with a ditch beside it.
static func _farm_yield(world: WorldData, i: int) -> float:
	if world.structure.size() != world.terrain.size():
		return 1.0
	var factor := GARDEN_YIELD if world.structure[i] == WorldData.Structure.GARDEN else 1.0
	if world.neighbour_table.size() == world.terrain.size() * 6 and Towns.irrigated(world, i):
		factor *= IRRIGATED_YIELD
	return factor


## Once a year, drops the tiles that no longer have food plants or farmland from the
## monthly visits.
static func _drop_unseasonal_tiles(world: WorldData) -> void:
	var kept := PackedInt32Array()
	for i in world.seasonal_tiles:
		if _is_seasonal(world, i):
			kept.append(i)
		else:
			world.seasonal_mask[i] = 0
	world.seasonal_tiles = kept


## Whether a tile needs a monthly visit: it has food plants or farmland.
static func _is_seasonal(world: WorldData, i: int) -> bool:
	return world.terrain[i] == WorldData.Terrain.FARMLAND or Plants.is_food_plant(world.vegetation[i])


## What grows on a tile once its trees are gone: a meadow on open land (richer soil
## favours flowers and tall grass), and nothing on bare rock.
static func _cleared_ground(world: WorldData, i: int, year: int) -> int:
	if not _is_open(world.terrain[i]):
		return WorldData.Vegetation.NONE
	var lushness := _chance(world, i, year, _Roll.MEADOW) * world.fertility[i]
	if lushness > 0.6:
		return WorldData.Vegetation.FLOWERS
	if lushness > 0.4:
		return WorldData.Vegetation.TALL_GRASS
	return WorldData.Vegetation.GRASS


static func _is_open(ground: int) -> bool:
	return ground == WorldData.Terrain.GRASS or ground == WorldData.Terrain.HILLS


## A number from 0 to 1 that depends only on the world, the tile, the year and what it
## is for, so the simulation always unfolds the same way.
static func _chance(world: WorldData, i: int, year: int, roll: _Roll) -> float:
	return (hash(i * 2654435761 + year * 40503 + roll * 9973 + world.world_seed) % 100000) / 100000.0
