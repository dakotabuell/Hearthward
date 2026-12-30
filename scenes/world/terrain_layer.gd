class_name TerrainLayer
extends Sprite2D
## Draws the world's terrain. The texture holds one texel per tile: RGB is the tile's
## ground colour, and alpha says what terrain.gdshader draws on it up close. The sprite
## is stretched over the whole map, and the shader works out which hexagonal tile (see
## HexGrid) each pixel is in. Alpha's low five bits are the Feature, and the three above
## them a variant: how big the trees are, or for food plants whether there is food on
## them (1), whether they are a farmed crop (2), and (4) for wild plants that their food
## is all gathered for the year, or for crops that they were sown too late to ripen this
## year. A second texture, a byte per tile, holds what people have built there (a
## WorldData.Structure), which the shader draws standing on the tile, and a third the walls
## along each tile's edges (WorldData.walls), which it draws standing along them. A fourth
## holds the realm each tile's land belongs to, for the borders and banners (see
## show_borders), and a fifth the roads (WorldData.roads), drawn on the ground.

## What the shader draws on the ground of a tile up close: plants, over any ground;
## otherwise the ground decides, and on open grassland the grass, tall grass or flowers.
## A camp's buildings stand on trodden ground (CAMP_GROUND), and ore shows as outcrops
## (COPPER_ORE, TIN_ORE, IRON_ORE, GOLD_ORE and SILVER_ORE) where no plants hide it. Codes
## 29-31 are free for what comes later.
enum Feature {
	NONE, TREES, HILLS, MOUNTAIN, IMPASSABLE_MOUNTAIN, SHALLOW_WATER, DEEP_WATER,
	PINES, GRASS, TALL_GRASS, FLOWERS, SAND, DIRT, GRAVEL,
	WHEAT, BEANS, VEGETABLES, BERRIES, FARMLAND, CAMP_GROUND,
	COPPER_ORE, TIN_ORE, IRON_ORE, GOLD_ORE, SILVER_ORE,
	GARDEN_WHEAT = 25, GARDEN_BEANS, GARDEN_VEGETABLES, DITCH,
}
## The outcrop each WorldData.Ore shows as.
const ORE_FEATURES: Array[int] = [Feature.NONE, Feature.COPPER_ORE, Feature.TIN_ORE, Feature.IRON_ORE,
		Feature.GOLD_ORE, Feature.SILVER_ORE]
## Structures that stand on natural ground rather than a camp's trodden ground (a temple's
## sacred grove and pool among them, a house's barrow, and what stands on a town's square).
const IN_THE_OPEN := [WorldData.Structure.NONE, WorldData.Structure.GARDEN, WorldData.Structure.DITCH,
		WorldData.Structure.STONES, WorldData.Structure.RAM, WorldData.Structure.CATAPULT, WorldData.Structure.GROVE,
		WorldData.Structure.SACRED_POOL, WorldData.Structure.BARROW, WorldData.Structure.FOUNTAIN,
		WorldData.Structure.STATUE, WorldData.Structure.MONUMENT]

const DRY_GRASS := Color("9fae58")
const LUSH_GRASS := Color("3d7a38")
const HILL_TINT := Color("b2a35e")
const ROCK := Color("8c8377")
const HIGH_ROCK := Color("b9bcc0")
const SAND := Color("d6c48f")
const DIRT := Color("8b6c48")
const GRAVEL := Color("9a958b")
const FARMLAND := Color("745536")
const SHALLOW_BLUE := Color("6aadbf")
const DEEP_BLUE := Color("2f6796")
const DEEPEST_BLUE := Color("1d4469")
## Deep water is darkest this many tiles or more from the shore.
const DEPTH_TILES := 10.0
## How strongly slopes are lit or shaded. Light comes from the north-west.
const RELIEF := 3.0
const FOOD_FEATURES := {
	WorldData.Vegetation.WHEAT: Feature.WHEAT,
	WorldData.Vegetation.BEANS: Feature.BEANS,
	WorldData.Vegetation.VEGETABLES: Feature.VEGETABLES,
	WorldData.Vegetation.BERRIES: Feature.BERRIES,
}
## Crops sown in a garden rather than a plot.
const GARDEN_FEATURES := {
	WorldData.Vegetation.WHEAT: Feature.GARDEN_WHEAT,
	WorldData.Vegetation.BEANS: Feature.GARDEN_BEANS,
	WorldData.Vegetation.VEGETABLES: Feature.GARDEN_VEGETABLES,
}

## Added to a tile's structure in the structure texture while floodwater covers it.
const FLOODED := 128
## Each town claims the land within CLAIM_LEAST steps of its fire, a step more for every
## PEOPLE_PER_STEP of its people, up to CLAIM_MOST (see show_borders).
const CLAIM_LEAST := 4
const CLAIM_MOST := 12
const PEOPLE_PER_STEP := 10

var _world: WorldData
var _image: Image
## The year whose weather the shader has (see show_weather).
var _weather_year := -2
## What stands on each tile: a byte a tile, the tile's WorldData.Structure.
var _structures: Image
## How each tile's building is drawn (build_styles: BuildingStyles.drawn_as): its look, and
## what stood there if it's burned or ruined.
var _styles: Image
var _styles_texture: ImageTexture
var _structure_texture: ImageTexture
## The walls along each tile's edges, and the roads: a byte a tile each, as WorldData.walls
## and WorldData.roads. The roads image also carries the bridges (WorldData.bridges) in its
## green channel, and the look each road bears (WorldData.road_looks) in its blue one.
var _walls: Image
var _walls_texture: ImageTexture
var _roads: Image
var _roads_texture: ImageTexture
## Whether realms' borders are shown; the month they were last worked out for; each tile's
## realm (a palette index, 0 for none); and the palette of the realms' colours.
var borders_shown := true
var _borders_month := -1
var _realm_image: Image
var _realm_texture: ImageTexture
var _palette: Image
var _palette_texture: ImageTexture
## The worker thread's task working out the claims (-1 for none), and what it worked out.
var _claim_task := -1
var _claimed := PackedByteArray()
var _shore_distance: PackedByteArray
## Whether tiles were redrawn into the image since it was last sent to the graphics card.
var _redrawn := false


func draw_world(world: WorldData) -> void:
	show_drawing(world, prepare_drawing(world))


## What drawing a world's terrain needs, worked out in advance: the textures' images, and
## how far each water tile is from land. It takes a moment on a big map, so the world scene
## does this in the background. Touches no nodes, so it can run on any thread.
static func prepare_drawing(world: WorldData) -> Dictionary:
	var shore_distance := _distance_from_land(world)
	return {"image": _build_image(world, shore_distance), "structures": build_structures(world),
			"styles": build_styles(world), "walls": build_walls(world), "roads": build_roads(world),
			"shore_distance": shore_distance}


## Starts drawing a world, from what prepare_drawing worked out.
func show_drawing(world: WorldData, drawing: Dictionary) -> void:
	_world = world
	_shore_distance = drawing.shore_distance
	_image = drawing.image
	_structures = drawing.structures
	_styles = drawing.styles
	_walls = drawing.walls
	_roads = drawing.roads
	texture = ImageTexture.create_from_image(_image)
	_structure_texture = ImageTexture.create_from_image(_structures)
	_styles_texture = ImageTexture.create_from_image(_styles)
	_walls_texture = ImageTexture.create_from_image(_walls)
	_roads_texture = ImageTexture.create_from_image(_roads)
	var shader := material as ShaderMaterial
	shader.set_shader_parameter("structures", _structure_texture)
	shader.set_shader_parameter("styles", _styles_texture)
	for region in BuildingStyles.Region.size():
		shader.set_shader_parameter("buildings_" + BuildingStyles.REGION_NAMES[region],
				load(BuildingStyles.SHEETS[region]))
	shader.set_shader_parameter("walls", _walls_texture)
	shader.set_shader_parameter("roads", _roads_texture)
	_realm_texture = null
	_borders_month = -1
	show_borders(world)
	scale = HexGrid.map_size(world.size) / Vector2(world.size)


## Redraws the tiles the simulation or people have changed into the map's image, and
## clears the list. They show once the image is sent to the graphics card (upload).
## What's built on each tile, as a texture (for PeopleLayer.see_buildings).
func structure_texture() -> Texture2D:
	return _structure_texture


func redraw_changed_tiles() -> void:
	if _world.changed_tiles.is_empty():
		return
	for i in _world.changed_tiles:
		var cell := _world.cell_of(i)
		_image.set_pixel(cell.x, cell.y, _texel(_world, i, _shore_distance))
		var flood := FLOODED if _world.weather.is_flooded(i) else 0
		_structures.set_pixel(cell.x, cell.y, Color((_world.structure[i] + flood + 0.5) / 255.0, 0.0, 0.0))
		var drawn := BuildingStyles.drawn_as(_world, i)
		_styles.set_pixel(cell.x, cell.y, Color((drawn.x + 0.5) / 255.0, (drawn.y + 0.5) / 255.0, 0.0))
		_walls.set_pixel(cell.x, cell.y, Color((_world.walls[i] + 0.5) / 255.0, 0.0, 0.0))
		_roads.set_pixel(cell.x, cell.y, Color((_world.roads[i] + 0.5) / 255.0, (_world.bridges[i] + 0.5) / 255.0,
				(_world.road_looks[i] + 0.5) / 255.0))
	_world.changed_tiles.clear()
	_redrawn = true


## Sends the map's image to the graphics card, if any tiles were redrawn since last time.
## The whole image goes each time, which takes a moment on a big map, so the world scene
## does this only a few times a second.
func upload() -> void:
	if _redrawn:
		(texture as ImageTexture).update(_image)
		_structure_texture.update(_structures)
		_walls_texture.update(_walls)
		_roads_texture.update(_roads)
		_redrawn = false


## Tells the shader the time of year, for seasonal colours and ripening crops.
func show_month(month: float) -> void:
	(material as ShaderMaterial).set_shader_parameter("month", month)


## Tells the shader this year's weather systems, when the year changes.
func show_weather(world: WorldData) -> void:
	if world.weather.year == _weather_year:
		return
	_weather_year = world.weather.year
	var systems := world.weather.for_drawing(world)
	var count := systems.size()
	systems.resize(Weather.MOST_SYSTEMS)
	var shader := material as ShaderMaterial
	shader.set_shader_parameter("weather", systems)
	shader.set_shader_parameter("weather_count", count)


func _exit_tree() -> void:
	if _claim_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_claim_task)  # It writes to this layer.
		_claim_task = -1


## Shows or hides the realms' borders.
func set_borders_shown(shown: bool) -> void:
	borders_shown = shown
	if _world != null:
		show_borders(_world, true)


## Works out each realm's land (see Realms), once a month or when `now` (whether the borders
## are shown or not: each town's banner is in its realm's colour): every town claims
## the tiles within CLAIM_LEAST to CLAIM_MOST tiles of its fire, more for a bigger town, the
## nearest town's claim winning, and a tile is the land of its claimant's realm. The shader
## tints each realm's land and runs a line in its colour round it. A view, not saved.
##
## Each month's claims are worked out on a worker thread, from a copy of what they need
## (the towns' camps, reaches and realms, and the terrain, which is copied on write), and
## shown once they're done; when `now` (the borders just shown, or the world just drawn),
## straight away.
@warning_ignore("integer_division")
func show_borders(world: WorldData, now := false) -> void:
	var shader := material as ShaderMaterial
	if _claim_task >= 0 and WorkerThreadPool.is_task_completed(_claim_task):
		WorkerThreadPool.wait_for_task_completion(_claim_task)
		_claim_task = -1
		_show_claims(world, _claimed)
	var month := world.day / WorldData.DAYS_PER_MONTH
	if (month == _borders_month and not now) or (_claim_task >= 0 and not now):
		return
	_borders_month = month
	shader.set_shader_parameter("show_borders", borders_shown)
	var inputs := claim_inputs(world)
	if now or _realm_texture == null:
		if _claim_task >= 0:
			WorkerThreadPool.wait_for_task_completion(_claim_task)
			_claim_task = -1
		_show_claims(world, claims_from(inputs, world.size, world.terrain))
		return
	var size := world.size
	var terrain := world.terrain
	_claim_task = WorkerThreadPool.add_task(func() -> void: _claimed = claims_from(inputs, size, terrain))


## Shows each tile's realm (a palette index a tile, see claims_from), with the realms'
## colours.
func _show_claims(world: WorldData, realms: PackedByteArray) -> void:
	var shader := material as ShaderMaterial
	if _realm_texture == null:
		_realm_image = Image.create_from_data(world.size.x, world.size.y, false, Image.FORMAT_R8, realms)
		_realm_texture = ImageTexture.create_from_image(_realm_image)
		_palette = Image.create_empty(256, 1, false, Image.FORMAT_RGBA8)
		_palette_texture = ImageTexture.create_from_image(_palette)
		shader.set_shader_parameter("realms", _realm_texture)
		shader.set_shader_parameter("realm_colours", _palette_texture)
	else:
		_realm_image.set_data(world.size.x, world.size.y, false, Image.FORMAT_R8, realms)
		_realm_texture.update(_realm_image)
	var towns := world.towns
	for t in towns.culture.size():
		if towns.culture[t] >= 0:
			var capital := Realms.capital(towns, t)
			_palette.set_pixel(realm_slot(capital), 0, realm_colour(world, capital))
	_palette_texture.update(_palette)


## Each tile's realm, as a palette index (realm_slot of its capital), 0 for none: see
## show_borders.
static func claims(world: WorldData) -> PackedByteArray:
	return claims_from(claim_inputs(world), world.size, world.terrain)


## What working out the claims needs to know of the towns, three numbers a town: its camp,
## its reach (CLAIM_LEAST to CLAIM_MOST tiles), and its realm's palette index.
@warning_ignore("integer_division")
static func claim_inputs(world: WorldData) -> PackedInt32Array:
	var towns := world.towns
	var inputs := PackedInt32Array()
	for t in towns.culture.size():
		if towns.culture[t] >= 0:
			inputs.append_array([towns.home[t],
					clampi(CLAIM_LEAST + towns.size[t] / PEOPLE_PER_STEP, CLAIM_LEAST, CLAIM_MOST),
					realm_slot(Realms.capital(towns, t))])
	return inputs


## Each tile's realm, from the towns' claims (claim_inputs) on a map of `size` tiles: a
## town's claim is round, the tiles whose middles are within its reach of its fire's, in
## tiles across (from _round_disks), and the nearest town's claim wins. Deep water is no
## one's. Touches no nodes, so it can run on any thread.
@warning_ignore("integer_division")
static func claims_from(inputs: PackedInt32Array, size: Vector2i, terrain: PackedByteArray) -> PackedByteArray:
	var tiles := size.x * size.y
	var realms := PackedByteArray()
	realms.resize(tiles)
	var nearest := PackedFloat32Array()
	nearest.resize(tiles)
	nearest.fill(INF)
	var w := size.x
	var h := size.y
	for n in range(0, inputs.size(), 3):
		var at := inputs[n]
		var reach := inputs[n + 1]
		var slot := inputs[n + 2]
		var limit := float(reach * reach)
		var cy := at / w
		var cx := at - cy * w
		var offsets: PackedInt32Array = _round_disks[cy & 1]
		var fars: PackedFloat32Array = _round_fars[cy & 1]
		for k in fars.size():
			var far := fars[k]
			if far > limit:
				break  # Nearest first: the rest are further.
			var x := cx + offsets[k * 2]
			var y := cy + offsets[k * 2 + 1]
			if x < 0 or y < 0 or x >= w or y >= h:
				continue
			var i := y * w + x
			if far < nearest[i] and terrain[i] != WorldData.Terrain.DEEP_WATER:
				nearest[i] = far
				realms[i] = slot
	return realms


## The tiles round a tile out to CLAIM_MOST tiles across, as (x, y) offsets from it in
## _round_disks, nearest first, with their squared distances in _round_fars: one list for a
## tile on an even row, one for an odd row. Rows are closer together than columns.
static var _round_disks: Array[PackedInt32Array] = []
static var _round_fars: Array[PackedFloat32Array] = []


static func _static_init() -> void:
	_make_round_disks()


static func _make_round_disks() -> void:
	var row := float(HexGrid.ROW_STEP) / HexGrid.WIDTH
	var steps := CLAIM_MOST + 2
	for parity in 2:
		var found := []
		for dy in range(-steps, steps + 1):
			for dx in range(-steps - 1, steps + 2):
				var shift := (((parity + dy) & 1) - parity) * 0.5
				var far := (dx + shift) * (dx + shift) + dy * row * dy * row
				if far <= CLAIM_MOST * CLAIM_MOST:
					found.append([far, dx, dy])
		found.sort()
		var offsets := PackedInt32Array()
		var fars := PackedFloat32Array()
		for entry: Array in found:
			offsets.append_array([entry[1], entry[2]])
			fars.append(entry[0])
		_round_disks.append(offsets)
		_round_fars.append(fars)


## A realm's index in the palette, from its capital: 1 to 255.
static func realm_slot(capital: int) -> int:
	return capital % 255 + 1


## A realm's colour: a hue of its own, from its capital and the world's seed, so neighbours
## mostly differ; kingdoms' a little deeper.
static func realm_colour(world: WorldData, capital: int) -> Color:
	return seat_colour(world, capital, Realms.is_kingdom(world.towns, capital))


## The colour of a realm whose capital is (or was) town `capital`, a kingdom or not: see
## realm_colour. The History panel colours a realm by the capital it began in.
static func seat_colour(world: WorldData, capital: int, kingdom: bool) -> Color:
	var hue := fmod(capital * 0.618034 + (world.world_seed % 97) * 0.0103, 1.0)
	return Color.from_hsv(hue, 0.75 if kingdom else 0.6, 0.92)


## The walls texture's image: a byte per tile, as WorldData.walls.
static func build_walls(world: WorldData) -> Image:
	return Image.create_from_data(world.size.x, world.size.y, false, Image.FORMAT_R8, world.walls)


## The roads texture's image: WorldData.roads in red, WorldData.bridges and
## WorldData.road_looks (a byte a tile each) in green and blue.
static func build_roads(world: WorldData) -> Image:
	var bytes := PackedByteArray()
	bytes.resize(world.roads.size() * 4)
	for i in world.roads.size():
		bytes[i * 4] = world.roads[i]
		bytes[i * 4 + 1] = world.bridges[i]
		bytes[i * 4 + 2] = world.road_looks[i]
		bytes[i * 4 + 3] = 255
	return Image.create_from_data(world.size.x, world.size.y, false, Image.FORMAT_RGBA8, bytes)


## The terrain texture's image: one RGBA8 texel per tile.
static func build_image(world: WorldData) -> Image:
	return _build_image(world, _distance_from_land(world))


static func _build_image(world: WorldData, shore_distance: PackedByteArray) -> Image:
	var image := Image.create_empty(world.size.x, world.size.y, false, Image.FORMAT_RGBA8)
	for i in world.terrain.size():
		var cell := world.cell_of(i)
		image.set_pixel(cell.x, cell.y, _texel(world, i, shore_distance))
	return image


## The structure texture's image: a byte per tile, what stands there (WorldData.Structure),
## plus FLOODED while floodwater covers it. The tiles are in the same order as the image's
## bytes, so it's made straight from them, and then the flooded ones are marked.
static func build_structures(world: WorldData) -> Image:
	var image := Image.create_from_data(world.size.x, world.size.y, false, Image.FORMAT_R8, world.structure)
	for i in world.weather.flooded:
		var cell := world.cell_of(i)
		image.set_pixel(cell.x, cell.y, Color((world.structure[i] + FLOODED + 0.5) / 255.0, 0.0, 0.0))
	return image


## The style image: two bytes per tile, how the building there is drawn
## (BuildingStyles.drawn_as): its look (its region and its people's style), and what stood
## there if it's burned or ruined (a WorldData.Structure); 0 and 0 elsewhere. Only the towns'
## camps and fields, and the burned and ruined tiles, are looked over: nothing of a town
## stands beyond them.
static func build_styles(world: WorldData) -> Image:
	var looks := PackedByteArray()
	looks.resize(world.terrain.size() * 2)
	var towns := world.towns
	var seen := {}
	var regions := {}
	for t in towns.culture.size():
		if towns.culture[t] < 0:
			continue
		for i in Towns._tiles_within(world, towns.home[t], towns.field_far(t)):
			if not seen.has(i) and BuildingStyles.kind_of(world.structure[i]) >= 0:
				seen[i] = true
				looks[i * 2] = BuildingStyles.look_of(world, i, regions)
	for i: int in world.remains:
		var drawn := BuildingStyles.drawn_as(world, i)
		looks[i * 2] = drawn.x
		looks[i * 2 + 1] = drawn.y
	return Image.create_from_data(world.size.x, world.size.y, false, Image.FORMAT_RG8, looks)


## One tile's texel: its ground colour, and the feature and variant code in alpha.
static func _texel(world: WorldData, i: int, shore_distance: PackedByteArray) -> Color:
	var ground := world.terrain[i]
	var color: Color
	var light: float
	if ground == WorldData.Terrain.SHALLOW_WATER:
		color = SHALLOW_BLUE
		light = _variation(world, i) * 0.4  # Water is flat: no slope shading.
	elif ground == WorldData.Terrain.DEEP_WATER:
		color = DEEP_BLUE.lerp(DEEPEST_BLUE, clampf((shore_distance[i] - 1) / DEPTH_TILES, 0.0, 1.0))
		light = _variation(world, i) * 0.4
	else:
		color = _ground_color(world, i)
		if not world.structure[i] in IN_THE_OPEN:
			color = color.lerp(DIRT, 0.45)  # A camp's ground is trodden bare.
		light = clampf(_slope(world, i) * RELIEF, -0.35, 0.35) + _variation(world, i)
	color = color.lightened(light) if light >= 0.0 else color.darkened(-light)
	# Images turn colours into bytes by rounding down, so aim for the middle of the byte.
	color.a = (_code(world, i) + 0.5) / 255.0
	return color


## How steeply the ground rises towards the east and south-east, away from the light.
## Neighbours off the map count as level with the tile.
@warning_ignore("integer_division")
static func _slope(world: WorldData, i: int) -> float:
	var w := world.size.x
	var x := i % w
	var y := i / w
	var odd := y & 1
	var elevation := world.elevation
	var here := elevation[i]
	var east := elevation[i + 1] if x < w - 1 else here
	var west := elevation[i - 1] if x > 0 else here
	var north_west := elevation[i - w - 1 + odd] if y > 0 and x - 1 + odd >= 0 else here
	var south_east := elevation[i + w + odd] if y < world.size.y - 1 and x + odd < w else here
	return east - west + south_east - north_west


static func _ground_color(world: WorldData, i: int) -> Color:
	var grass := DRY_GRASS.lerp(LUSH_GRASS, world.fertility[i])
	match world.terrain[i]:
		WorldData.Terrain.HILLS:
			return grass.lerp(HILL_TINT, 0.45)
		WorldData.Terrain.MOUNTAIN:
			return ROCK
		WorldData.Terrain.IMPASSABLE_MOUNTAIN:
			return HIGH_ROCK
		WorldData.Terrain.SAND:
			return SAND
		WorldData.Terrain.DIRT:
			return DIRT
		WorldData.Terrain.GRAVEL:
			return GRAVEL
		WorldData.Terrain.FARMLAND:
			return FARMLAND
	return grass


## The Feature, plus its variant in the top three bits: what the ground of the tile shows
## (a camp's building, drawn from the structure texture, stands on trodden ground).
static func _code(world: WorldData, i: int) -> int:
	var built := world.structure[i]
	if built == WorldData.Structure.DITCH:
		return Feature.DITCH
	if not built in IN_THE_OPEN:
		return Feature.CAMP_GROUND
	var plants := world.vegetation[i]
	if Plants.is_tree(plants):
		var trees := Feature.TREES if plants == WorldData.Vegetation.TREES else Feature.PINES
		return trees | (WorldSimulation.tree_size(world.plant_age[i]) << 5)
	if Plants.is_food_plant(plants):
		var farmed := world.terrain[i] == WorldData.Terrain.FARMLAND
		var variant := 2 if farmed else 0
		if world.food[i] >= WorldSimulation.TRACE:
			variant |= 1
		elif world.plant_age[i] == (WorldSimulation.FoodStage.SOWN_LATE if farmed else WorldSimulation.FoodStage.RIPE):
			variant |= 4
		if farmed and world.structure[i] == WorldData.Structure.GARDEN:
			return GARDEN_FEATURES[plants] | (variant << 5)
		return FOOD_FEATURES[plants] | (variant << 5)
	if world.ore[i] != WorldData.Ore.NONE:
		return ORE_FEATURES[world.ore[i]]
	match world.terrain[i]:
		WorldData.Terrain.HILLS:
			return Feature.HILLS
		WorldData.Terrain.MOUNTAIN:
			return Feature.MOUNTAIN
		WorldData.Terrain.IMPASSABLE_MOUNTAIN:
			return Feature.IMPASSABLE_MOUNTAIN
		WorldData.Terrain.SHALLOW_WATER:
			return Feature.SHALLOW_WATER
		WorldData.Terrain.DEEP_WATER:
			return Feature.DEEP_WATER
		WorldData.Terrain.SAND:
			return Feature.SAND
		WorldData.Terrain.DIRT:
			return Feature.DIRT
		WorldData.Terrain.GRAVEL:
			return Feature.GRAVEL
		WorldData.Terrain.FARMLAND:
			return Feature.FARMLAND
	match plants:
		WorldData.Vegetation.GRASS:
			return Feature.GRASS
		WorldData.Vegetation.TALL_GRASS:
			return Feature.TALL_GRASS
		WorldData.Vegetation.FLOWERS:
			return Feature.FLOWERS
	return Feature.NONE


## A small, fixed brightness change per tile that keeps wide areas from looking flat.
static func _variation(world: WorldData, i: int) -> float:
	return (hash(i * 31 + world.world_seed) % 7 - 3) * 0.015


## For each water tile, how many steps away the nearest land is (at most 255). Land is 0.
static func _distance_from_land(world: WorldData) -> PackedByteArray:
	var tiles := world.terrain.size()
	var distance := PackedByteArray()
	distance.resize(tiles)
	var done := PackedByteArray()
	done.resize(tiles)
	var frontier := PackedInt32Array()
	for i in tiles:
		var ground := world.terrain[i]
		if ground != WorldData.Terrain.SHALLOW_WATER and ground != WorldData.Terrain.DEEP_WATER:
			done[i] = 1
			frontier.append(i)
	var steps := 0
	while not frontier.is_empty() and steps < 255:
		steps += 1
		var next_frontier := PackedInt32Array()
		for i in frontier:
			for next in world.neighbours(i):
				if not done[next]:
					done[next] = 1
					distance[next] = steps
					next_frontier.append(next)
		frontier = next_frontier
	return distance
