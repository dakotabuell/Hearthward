class_name ShipLayer
extends MultiMeshInstance2D
## Draws the world's ships (Ships) in a single batch, the way AnimalLayer draws the animals
## and with the same shader (animals.gdshader), reading art/ships.png instead: one square per
## ship, sailing smoothly from the tile it set off from to the one it's on over the day
## (Ships.last_tile and step_day), at its moorings, under way or fishing (Ships.look_code).
## Its crew, aboard, aren't drawn: the ship is. Ship sprites are bigger than animals' (CELL,
## with the waterline WATERLINE below the middle). Ships are few, so all of them are
## rewritten whenever any changed.

## The size of a cell of art/ships.png, and how far below its middle a ship's waterline is
## (tools/draw_ships.gd).
const CELL := 24
const WATERLINE := 7.5

var _world: WorldData
var _data: Image
var _texture: ImageTexture
var _capacity := 0


## Starts drawing a world's ships.
func show_ships(world: WorldData) -> void:
	_world = world
	_rebuild()
	var shader := material as ShaderMaterial
	shader.set_shader_parameter("map_width", world.size.x)
	shader.set_shader_parameter("step_days", 1.0)
	shader.set_shader_parameter("cell", CELL)
	shader.set_shader_parameter("feet", WATERLINE)


## Redraws the ships, if any changed since last time.
func sync() -> void:
	var ships := _world.ships
	if ships.count() > _capacity:
		_rebuild()
		return
	if not ships.changed:
		return
	_write_all()
	_texture.update(_data)


## Tells the shader the time (in days, with the fraction of the day passed) and how big a
## tile is on screen.
func show_time(now: float, tile_pixels: float) -> void:
	var shader := material as ShaderMaterial
	shader.set_shader_parameter("now", now)
	shader.set_shader_parameter("fade", smoothstep(AnimalLayer.FIRST_SHOWN, AnimalLayer.FULLY_SHOWN, tile_pixels))


func _rebuild() -> void:
	var ships := _world.ships
	_capacity = maxi(nearest_po2(ships.count() + 1), AnimalLayer.DATA_WIDTH)
	@warning_ignore("integer_division")
	_data = Image.create_empty(AnimalLayer.DATA_WIDTH, _capacity / AnimalLayer.DATA_WIDTH, false, Image.FORMAT_RGBAF)
	if multimesh == null:
		multimesh = MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_2D
		multimesh.mesh = AnimalLayer._square(CELL)
	multimesh.instance_count = _capacity
	var map := HexGrid.map_size(_world.size)
	multimesh.custom_aabb = AABB(Vector3(-HexGrid.WIDTH, -2.0 * HexGrid.WIDTH, 0.0),
			Vector3(map.x + 2.0 * HexGrid.WIDTH, map.y + 3.0 * HexGrid.WIDTH, 0.0))
	for k in _capacity:
		multimesh.set_instance_transform_2d(k, Transform2D.IDENTITY)
	_write_all()
	_texture = ImageTexture.create_from_image(_data)
	(material as ShaderMaterial).set_shader_parameter("animal_data", _texture)


## Writes every ship's texel, and clears the rest.
@warning_ignore("integer_division")
func _write_all() -> void:
	var ships := _world.ships
	_data.fill(Color(0, 0, 0, -1))
	for k in ships.count():
		var from := ships.last_tile[k] if k < ships.last_tile.size() else ships.tile[k]
		var since := ships.step_day[k] if k < ships.step_day.size() else _world.day - 1
		_data.set_pixel(k % AnimalLayer.DATA_WIDTH, k / AnimalLayer.DATA_WIDTH,
				Color(from, ships.tile[k], since, ships.look_code(k)))
	multimesh.visible_instance_count = ships.count()
	ships.changed = false
