class_name PeopleLayer
extends MultiMeshInstance2D
## Draws the world's people in a single batch, the way AnimalLayer draws the animals and
## with the same shader (animals.gdshader), reading art/people.png instead: one small
## square per person slot, placed and animated on the GPU from a data texture with a texel
## per person (the tile they walked from, the tile they're on, the day the walk began, and
## their look, with what they carry, drawn over them from art/gear.png), and a second
## texture with a texel per person for their armour, shield and the colour of their clothes
## (extra_code). The CPU only rewrites the people who changed.

const DATA_WIDTH := AnimalLayer.DATA_WIDTH
## Rows of art/people.png (tools/draw_people.gd ROWS): men, then women, then men on a raid,
## each light, tan and dark.
const WOMEN_ROW := 3
const WARRIOR_ROW := 6
## The bits of the look code (see animals.gdshader) for someone sitting in a boat, and for
## someone sick (drawn pale).
const SEATED := 1 << 21
const SICK := 1 << 22

## The kinds of tool drawn from METAL rows of art/gear.png when made of copper or bronze, in
## the order of those rows (tools/draw_people.gd METAL_ROWS), which come after the
## insignia's; then an iron sword's row, and metal armour's.
const METAL_KINDS: Array[int] = [Items.Kind.SPEAR, Items.Kind.AXE, Items.Kind.HOE, Items.Kind.SICKLE, Items.Kind.PLOUGH]
const IRON_SWORD := 5
const METAL_ARMOUR := 6

var _world: WorldData
var _data: Image
var _texture: ImageTexture
var _extra: Image
var _extra_texture: ImageTexture
var _capacity := 0


## Starts drawing a world's people.
func show_people(world: WorldData) -> void:
	_world = world
	_rebuild()
	var shader := material as ShaderMaterial
	shader.set_shader_parameter("map_width", world.size.x)
	shader.set_shader_parameter("step_days", float(Humans.TURN_DAYS))
	shader.set_shader_parameter("gear_sprites", load("res://art/gear.png"))


## Lets the people's shader see what's built where (TerrainLayer.structure_texture), so
## someone who's gone into a building with a roof isn't drawn till they come out.
func see_buildings(structures: Texture2D) -> void:
	var shader := material as ShaderMaterial
	shader.set_shader_parameter("structures", structures)
	shader.set_shader_parameter("indoors", true)


## Redraws the people that changed since last time.
func sync() -> void:
	var people := _world.people
	if people.slot_count() > _capacity:
		_rebuild()
		return
	if people.changed.is_empty():
		return
	for i in people.changed:
		_write(i)
	people.changed.clear()
	multimesh.visible_instance_count = people.slot_count()
	_texture.update(_data)
	_extra_texture.update(_extra)


## Tells the shader the time (in days, with the fraction of the day passed) and how big a
## tile is on screen.
func show_time(now: float, tile_pixels: float) -> void:
	var shader := material as ShaderMaterial
	shader.set_shader_parameter("now", now)
	shader.set_shader_parameter("fade", smoothstep(AnimalLayer.FIRST_SHOWN, AnimalLayer.FULLY_SHOWN, tile_pixels))


## The point a person is drawn at, on the ground at their feet, as the shader places them.
func person_position(i: int, now: float) -> Vector2:
	var people := _world.people
	var from := HexGrid.center(_world.cell_of(people.last_tile[i]))
	var to := HexGrid.center(_world.cell_of(people.tile[i]))
	var t := clampf((now - people.step_day[i]) / Humans.TURN_DAYS, 0.0, 1.0)
	return from.lerp(to, t) + AnimalLayer._spread(people.look[i])


func _rebuild() -> void:
	var people := _world.people
	_capacity = maxi(nearest_po2(people.slot_count() + 1), DATA_WIDTH)
	_data = Image.create_empty(DATA_WIDTH, _capacity / DATA_WIDTH, false, Image.FORMAT_RGBAF)
	_data.fill(Color(0, 0, 0, -1))
	_extra = Image.create_empty(DATA_WIDTH, _capacity / DATA_WIDTH, false, Image.FORMAT_RF)
	if multimesh == null:
		multimesh = MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_2D
		multimesh.mesh = AnimalLayer._square()
	multimesh.instance_count = _capacity
	var map := HexGrid.map_size(_world.size)
	multimesh.custom_aabb = AABB(Vector3(-HexGrid.WIDTH, -2.0 * HexGrid.WIDTH, 0.0),
			Vector3(map.x + 2.0 * HexGrid.WIDTH, map.y + 3.0 * HexGrid.WIDTH, 0.0))
	for i in _capacity:
		multimesh.set_instance_transform_2d(i, Transform2D.IDENTITY)
	for i in people.slot_count():
		_write(i)
	people.changed.clear()
	multimesh.visible_instance_count = people.slot_count()
	_texture = ImageTexture.create_from_image(_data)
	_extra_texture = ImageTexture.create_from_image(_extra)
	var shader := material as ShaderMaterial
	shader.set_shader_parameter("animal_data", _texture)
	shader.set_shader_parameter("extra_data", _extra_texture)
	shader.set_shader_parameter("extras", true)


## Writes one person's texel.
@warning_ignore("integer_division")
func _write(i: int) -> void:
	var people := _world.people
	if people.town[i] < 0 or people.task[i] == People.Task.ABOARD:
		_data.set_pixel(i % DATA_WIDTH, i / DATA_WIDTH, Color(0, 0, 0, -1))  # (Aboard a ship, they're drawn as it.)
		return
	var code := look_code(_world, i)
	_data.set_pixel(i % DATA_WIDTH, i / DATA_WIDTH, Color(people.last_tile[i], people.tile[i], people.step_day[i], code))
	_extra.set_pixel(i % DATA_WIDTH, i / DATA_WIDTH, Color(extra_code(_world, i), 0.0, 0.0))


## The row of art/gear.png that draws the tool someone holds (People.tool): its kind's, or
## for one of copper or bronze its METAL row (iron looks much like stone, but for swords).
static func tool_row(world: WorldData, i: int) -> int:
	var held := world.people.tool[i]
	var kind := Items.kind_of(held)
	if not Items.is_metal(held):
		return kind
	var grade := world.towns.metal_grade(world.people.town[i])
	var first := insignia_row(false) + 1
	if kind == Items.Kind.SWORD:
		return first + IRON_SWORD if grade >= 3 else kind
	var k := METAL_KINDS.find(kind)
	return first + k if k >= 0 and grade < 3 else kind


## A person's second texel (see animals.gdshader): what's laid over them besides their tool
## (their armour's row of art/gear.png plus one, in bits 0-4, and their shield's, in 5-9),
## the colour of their clothes (clothing, in bits 10-13), and for someone manning their
## town's walls, which of their tile's edges they stand on (wall_edge, plus one, in bits
## 14-16) and whether the walls are stone (bit 17), so they're drawn on top of them.
static func extra_code(world: WorldData, i: int) -> int:
	var people := world.people
	var kit := people.kit[i]
	var armour := 0
	if kit & People.KIT_ARMOUR:
		armour = 1 + (insignia_row(false) + 1 + METAL_ARMOUR if kit & People.KIT_METAL_ARMOUR else Items.Kind.ARMOUR)
	var shield := Items.Kind.SHIELD + 1 if kit & People.KIT_SHIELD else 0
	var code := armour + 32 * shield + 1024 * clothing(world, i)
	if people.job[i] == Towns.Job.GUARD and people.task[i] == People.Task.WORK:
		var walls := world.walls[people.tile[i]]
		var edge := wall_edge(walls)
		if edge >= 0:
			code += 16384 * (edge + 1) + (131072 if walls & Walls.STONE else 0)
	return code


## The edge of a tile someone manning its walls stands on (a HexGrid.Direction), from the
## tile's walls (WorldData.walls): the middle of three, or else the first; -1 for none, or
## broken down.
static func wall_edge(walls: int) -> int:
	if walls & Walls.BREACHED or walls & Walls.EDGES == 0:
		return -1
	var first := -1
	for d in 6:
		if walls & (1 << d):
			if walls & (1 << ((d + 1) % 6)) and walls & (1 << ((d + 5) % 6)):
				return d
			if first < 0:
				first = d
	return first


## The colour of someone's clothes, as an index of animals.gdshader's CLOTH: 0 for the hides
## they're drawn in; 1, undyed wool and linen, once their town knows weaving; and once it
## knows dyeing, their people's colours, one for men and one for women.
static func clothing(world: WorldData, i: int) -> int:
	var towns := world.towns
	var t := world.people.town[i]
	if not towns.knows(t, Knowledge.Tech.WEAVING):
		return 0
	if not towns.knows(t, Knowledge.Tech.DYEING):
		return 1
	return 2 + hash([world.cultures.seeds[towns.culture[t]], world.people.male[i]]) % 14


## The row of art/gear.png with a boat of this kind out on the water, laid over whoever sits
## in it: after the tools' rows (one for each Items.Kind), a canoe, then a raft.
static func afloat_row(boat: int) -> int:
	return Items.Kind.size() + (0 if boat == Items.Kind.CANOE else 1)


## The row of art/gear.png with a dignitary's insignia, after the boats': a shaman's, then a
## chief's.
static func insignia_row(shaman: bool) -> int:
	return Items.Kind.size() + 2 + (0 if shaman else 1)


## How a person is drawn, packed as animals.gdshader reads it: their row of art/people.png
## (by sex and skin, or a raider), their pose, which way they face, whether they're a
## child, where in the tile they stand, and what's laid over them from art/gear.png (its
## row plus one): the tool they carry, out on the water the canoe or raft they sit in, or a
## chief's or shaman's insignia; and whether they're sick.
static func look_code(world: WorldData, i: int) -> int:
	var people := world.people
	var look := people.look[i]
	var row := (look >> 6) + (0 if people.male[i] else WOMEN_ROW)
	if people.male[i] and (people.job[i] == Towns.Job.RAID or people.job[i] == Towns.Job.WAR):
		row = (look >> 6) + WARRIOR_ROW
	var gear := tool_row(world, i) + 1 if people.tool[i] > 0 else 0
	var seated := 0
	var boat := people.boat_of(world, i)
	if boat != Items.NONE and people.is_on_water(world, i):
		gear = afloat_row(boat) + 1
		seated = SEATED
	elif world.towns.is_dignitary(people.town[i], i):
		gear = insignia_row(world.towns.shaman[people.town[i]] == i) + 1
	return row + 16 * people.pose[i] + 64 * people.facing_left[i] + 128 * int(people.is_child(i, world.day)) \
			+ 256 * look + 65536 * gear + seated + (SICK if people.sick[i] != 0 else 0)
