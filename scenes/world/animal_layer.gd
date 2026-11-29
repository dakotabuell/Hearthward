class_name AnimalLayer
extends MultiMeshInstance2D
## Draws the world's wild animals in a single batch: one small square per animal slot.
##
## A data texture holds one texel per animal: the tile it walked from, the tile it's on,
## the day the walk began, and its look (which sprite, pose, facing and age).
## animals.gdshader works out where each animal is and which frame of art/animals.png to
## show, walking it smoothly from tile to tile. The CPU only rewrites the texels of the
## animals that changed, so thousands of them cost next to nothing to draw. The squares
## themselves never move: the shader places them, and the batch is drawn whenever any of
## the map is in view.

## Texels in a row of the data texture.
const DATA_WIDTH := 256
## Rows of art/animals.png (tools/draw_animals.gd ROWS).
enum SpriteRow { DOE, STAG, RABBIT, HEN, ROOSTER, BROWN_COW, SPOTTED_COW, BAY_HORSE, GREY_HORSE, GREY_WOLF, DARK_WOLF }
## Animals fade in once tiles are this many screen pixels across, and are fully shown
## at FULLY_SHOWN.
const FIRST_SHOWN := 4.0
const FULLY_SHOWN := 7.0

var _world: WorldData
var _data: Image
var _texture: ImageTexture
var _capacity := 0


## Starts drawing a world's animals.
func show_animals(world: WorldData) -> void:
	_world = world
	_rebuild()
	var shader := material as ShaderMaterial
	shader.set_shader_parameter("map_width", world.size.x)
	shader.set_shader_parameter("step_days", float(Wildlife.TURN_DAYS))


## Redraws the animals that changed since last time.
func sync() -> void:
	var wildlife := _world.wildlife
	if wildlife.slot_count() > _capacity:
		_rebuild()
		return
	if wildlife.changed.is_empty():
		return
	for i in wildlife.changed:
		_write(i)
	wildlife.changed.clear()
	multimesh.visible_instance_count = wildlife.slot_count()
	_texture.update(_data)


## Tells the shader the time (in days, with the fraction of the day passed) and how big a
## tile is on screen.
func show_time(now: float, tile_pixels: float) -> void:
	var shader := material as ShaderMaterial
	shader.set_shader_parameter("now", now)
	shader.set_shader_parameter("fade", smoothstep(FIRST_SHOWN, FULLY_SHOWN, tile_pixels))


## The point an animal is drawn at, on the ground at its feet, as the shader places it.
func animal_position(i: int, now: float) -> Vector2:
	var wildlife := _world.wildlife
	var from := HexGrid.center(_world.cell_of(wildlife.last_tile[i]))
	var to := HexGrid.center(_world.cell_of(wildlife.tile[i]))
	var t := clampf((now - wildlife.step_day[i]) / Wildlife.TURN_DAYS, 0.0, 1.0)
	return from.lerp(to, t) + _spread(wildlife.look[i])


## Where in its tile an animal stands, so those sharing a tile don't overlap exactly.
static func _spread(look: int) -> Vector2:
	return Vector2((((look >> 1) & 7) - 3.5) * 1.8, (((look >> 4) & 3) - 1.5) * 2.0)


func _rebuild() -> void:
	var wildlife := _world.wildlife
	_capacity = maxi(nearest_po2(wildlife.slot_count() + 1), DATA_WIDTH)
	_data = Image.create_empty(DATA_WIDTH, _capacity / DATA_WIDTH, false, Image.FORMAT_RGBAF)
	_data.fill(Color(0, 0, 0, -1))
	if multimesh == null:
		multimesh = MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_2D
		multimesh.mesh = _square()
	multimesh.instance_count = _capacity
	multimesh.custom_aabb = AABB(Vector3(-HexGrid.WIDTH, -2.0 * HexGrid.WIDTH, 0.0),
			Vector3(HexGrid.map_size(_world.size).x + 2.0 * HexGrid.WIDTH, HexGrid.map_size(_world.size).y + 3.0 * HexGrid.WIDTH, 0.0))
	for i in _capacity:
		multimesh.set_instance_transform_2d(i, Transform2D.IDENTITY)
	for i in wildlife.slot_count():
		_write(i)
	wildlife.changed.clear()
	multimesh.visible_instance_count = wildlife.slot_count()
	_texture = ImageTexture.create_from_image(_data)
	(material as ShaderMaterial).set_shader_parameter("animal_data", _texture)


## Writes one animal's texel.
@warning_ignore("integer_division")
func _write(i: int) -> void:
	var wildlife := _world.wildlife
	var kind := wildlife.species[i]
	if kind == Species.NONE:
		_data.set_pixel(i % DATA_WIDTH, i / DATA_WIDTH, Color(0, 0, 0, -1))
		return
	var row: int = SpriteRow.RABBIT
	var look := wildlife.look[i]
	match kind:
		Species.Kind.DEER:
			row = SpriteRow.STAG if wildlife.male[i] else SpriteRow.DOE
		Species.Kind.CHICKEN:
			row = SpriteRow.ROOSTER if wildlife.male[i] else SpriteRow.HEN
		Species.Kind.COW:
			row = SpriteRow.SPOTTED_COW if look & 128 else SpriteRow.BROWN_COW
		Species.Kind.HORSE:
			row = SpriteRow.GREY_HORSE if look & 128 else SpriteRow.BAY_HORSE
		Species.Kind.WOLF:
			# About one wolf in four is dark.
			row = SpriteRow.DARK_WOLF if look & 192 == 192 else SpriteRow.GREY_WOLF
	var code := row + 16 * wildlife.pose[i] + 64 * wildlife.facing_left[i] \
			+ 128 * int(wildlife.is_young(i, _world.day)) + 256 * look
	_data.set_pixel(i % DATA_WIDTH, i / DATA_WIDTH,
			Color(wildlife.last_tile[i], wildlife.tile[i], wildlife.step_day[i], code))


## A square `side` pixels across (16 for an animal's sprite) centred on its origin.
static func _square(side := 16) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	var half := side / 2.0
	arrays[Mesh.ARRAY_VERTEX] = PackedVector2Array([Vector2(-half, -half), Vector2(half, -half), Vector2(half, half),
			Vector2(-half, half)])
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
