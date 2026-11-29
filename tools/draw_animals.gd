extends SceneTree
## Draws the animals' sprite sheet, art/animals.png. Run it from the project folder, then
## import the project again:
##   tools/godot.sh --headless --script tools/draw_animals.gd
##   tools/godot.sh --headless --import
## Like art/tiles.png, the sheet can also be edited by hand in a pixel editor; running
## this script again redraws it from scratch, so do one or the other.
##
## Layout (animals.gdshader reads it the same way): each cell is 16 × 16 pixels, with the
## animal facing right and its feet on row 14. Each row is one kind of animal (ROWS), and
## the columns are its poses: standing, two walking frames, grazing (head down) and lying
## down, then its young standing, walking and lying down. Shadows are see-through black.

const OUTPUT := "res://art/animals.png"
const CELL := 16
const ROWS: Array[String] = ["doe", "stag", "rabbit", "hen", "rooster", "brown_cow", "spotted_cow", "bay_horse",
		"grey_horse", "grey_wolf", "dark_wolf"]
const POSES: Array[String] = ["stand", "walk_a", "walk_b", "graze", "lie", "young_stand", "young_walk", "young_lie"]

const SHADOW := Color(0, 0, 0, 0.28)
const EYE := Color8(28, 22, 20)
const HOOF := Color8(46, 36, 30)


func _initialize() -> void:
	var sheet := Image.create_empty(CELL * POSES.size(), CELL * ROWS.size(), false, Image.FORMAT_RGBA8)
	for row in ROWS.size():
		for column in POSES.size():
			var cell := Image.create_empty(CELL, CELL, false, Image.FORMAT_RGBA8)
			var pose: String = POSES[column]
			var young := pose.begins_with("young_")
			pose = pose.trim_prefix("young_")
			if young and pose == "walk":
				pose = "walk_a"
			call("_" + ROWS[row].get_slice("_", ROWS[row].get_slice_count("_") - 1), cell, ROWS[row], pose, young)
			sheet.blit_rect(cell, Rect2i(0, 0, CELL, CELL), Vector2i(column * CELL, row * CELL))
	DirAccess.make_dir_recursive_absolute(OUTPUT.get_base_dir())
	var error := sheet.save_png(OUTPUT)
	print("Drew %d animals into %s: %s" % [ROWS.size(), OUTPUT, error_string(error)])
	quit(0 if error == OK else 1)


# --- Cattle --------------------------------------------------------------------------------

func _cow(img: Image, look: String, pose: String, young: bool) -> void:
	var spotted := look == "spotted_cow"
	var mid := Color8(232, 228, 218) if spotted else Color8(140, 92, 58)
	var light := Color8(250, 248, 242) if spotted else Color8(172, 120, 78)
	var dark := Color8(196, 190, 180) if spotted else Color8(102, 66, 42)
	var muzzle := Color8(214, 166, 150)
	var lying := pose == "lie"
	if young:
		_shadow(img, 8, 14, 3.5)
		var top := 10 if lying else 9
		_body(img, 5, top, 10, top + 2, light, mid, dark)
		if not lying:
			_legs(img, [6, 7, 9, 10] if pose != "walk_a" else [5, 7, 9, 11], 12, 13, mid, dark)
		var head := top - 1 if not lying else top - 1
		_block(img, 10, head - 1, 12, head + 1, mid)
		_dot(img, 12, head + 1, muzzle)
		_dot(img, 11, head - 1, EYE)
		_dot(img, 10, head - 2, dark)
		_dot(img, 4, top, dark)
		if spotted:
			_dot(img, 7, top, Color8(40, 36, 34))
		return
	_shadow(img, 8, 14, 5.5)
	var top := 9 if lying else 7
	_body(img, 3, top, 12, top + 4, light, mid, dark)
	if spotted:
		for patch: Vector2i in [Vector2i(5, top + 1), Vector2i(6, top + 1), Vector2i(5, top + 2), Vector2i(9, top),
				Vector2i(10, top), Vector2i(10, top + 1), Vector2i(8, top + 3)]:
			_dot(img, patch.x, patch.y, Color8(40, 36, 34))
	if not lying:
		_legs(img, _leg_spots(pose, [4, 5, 10, 11]), top + 5, 13, mid, dark)
	# The tail, with its tuft.
	_line(img, 2, top + 1, 2, top + 3, dark)
	_dot(img, 2, top + 4, Color8(60, 44, 34))
	if pose == "graze":
		_block(img, 12, top + 2, 14, top + 5, mid)
		_dot(img, 14, top + 5, muzzle)
		_dot(img, 13, top + 3, EYE)
		_dot(img, 12, top + 1, Color8(236, 226, 196))
	else:
		var head := top - 2
		_block(img, 12, head, 14, head + 3, mid)
		_dot(img, 12, head, light)
		_dot(img, 14, head + 2, muzzle)
		_dot(img, 14, head + 3, muzzle)
		_dot(img, 13, head + 1, EYE)
		_dot(img, 12, head - 1, Color8(236, 226, 196))
		_dot(img, 14, head - 1, Color8(236, 226, 196))
		_dot(img, 11, head + 1, dark)


# --- Horses --------------------------------------------------------------------------------

func _horse(img: Image, look: String, pose: String, young: bool) -> void:
	var grey := look == "grey_horse"
	var mid := Color8(188, 186, 180) if grey else Color8(142, 86, 48)
	var light := Color8(216, 214, 208) if grey else Color8(178, 114, 66)
	var dark := Color8(142, 140, 136) if grey else Color8(98, 58, 34)
	var mane := Color8(92, 90, 88) if grey else Color8(42, 32, 28)
	var lying := pose == "lie"
	if young:
		_shadow(img, 8, 14, 3.5)
		var top := 10 if lying else 8
		_body(img, 5, top, 9, top + 2, light, mid, dark)
		if not lying:
			_legs(img, [5, 6, 8, 9] if pose != "walk_a" else [4, 6, 8, 10], top + 3, 13, mid, mane)
		_block(img, 9, top - 2, 10, top, mid)
		_block(img, 10, top - 3, 12, top - 2, mid)
		_dot(img, 11, top - 3, EYE)
		_dot(img, 4, top, mane)
		return
	_shadow(img, 8, 14, 5.0)
	var top := 9 if lying else 7
	_body(img, 3, top, 11, top + 3, light, mid, dark)
	if not lying:
		var legs := _leg_spots(pose, [4, 5, 10, 11])
		_legs(img, legs, top + 4, 13, mid, mane)
	# A flowing tail.
	for spot: Vector2i in [Vector2i(2, top), Vector2i(1, top + 1), Vector2i(1, top + 2), Vector2i(2, top + 3),
			Vector2i(1, top + 4)]:
		_dot(img, spot.x, spot.y, mane)
	if pose == "graze":
		_block(img, 11, top + 1, 12, top + 3, mid)
		_block(img, 12, top + 3, 14, top + 5, mid)
		_dot(img, 14, top + 5, mane)
		_dot(img, 13, top + 3, EYE)
		_line(img, 11, top, 12, top + 2, mane)
	else:
		_block(img, 10, top - 3, 12, top, mid)
		_block(img, 12, top - 5, 14, top - 3, mid)
		_dot(img, 15, top - 3, mid)
		_dot(img, 15, top - 4, mane)
		_dot(img, 13, top - 4, EYE)
		_dot(img, 12, top - 6, mane)
		_line(img, 10, top - 4, 10, top - 1, mane)
		_dot(img, 11, top - 5, mane)


# --- Deer ------------------------------------------------------------------------------------

func _doe(img: Image, look: String, pose: String, young: bool) -> void:
	_deer(img, pose, young, false)


func _stag(img: Image, look: String, pose: String, young: bool) -> void:
	_deer(img, pose, young, true)


func _deer(img: Image, pose: String, young: bool, antlers: bool) -> void:
	var mid := Color8(178, 124, 72)
	var light := Color8(206, 158, 100)
	var dark := Color8(128, 86, 48)
	var white := Color8(238, 230, 214)
	var lying := pose == "lie"
	if young:
		_shadow(img, 8, 14, 3.0)
		var top := 11 if lying else 9
		_body(img, 6, top, 9, top + 1, light, mid, dark)
		_dot(img, 7, top, white)
		_dot(img, 9, top, white)
		if not lying:
			_legs(img, [6, 7, 8, 9] if pose != "walk_a" else [5, 7, 8, 10], top + 2, 13, mid, dark)
		_block(img, 9, top - 2, 10, top - 1, mid)
		_block(img, 10, top - 3, 11, top - 2, mid)
		_dot(img, 11, top - 2, EYE)
		_dot(img, 10, top - 4, dark)
		return
	_shadow(img, 8, 14, 4.5)
	var top := 10 if lying else 7
	_body(img, 4, top, 10, top + 2, light, mid, dark)
	_line(img, 5, top + 2, 9, top + 2, white if not lying else dark)
	if not lying:
		_legs(img, _leg_spots(pose, [5, 6, 9, 10]), top + 3, 13, mid, dark)
	_dot(img, 3, top, white)
	_dot(img, 3, top + 1, white)
	if pose == "graze":
		_block(img, 10, top + 1, 11, top + 3, mid)
		_block(img, 11, top + 3, 13, top + 5, mid)
		_dot(img, 13, top + 5, EYE)
		_dot(img, 12, top + 3, EYE)
		_dot(img, 10, top, dark)
		if antlers:
			_line(img, 11, top + 1, 11, top + 2, Color8(214, 196, 158))
			_dot(img, 12, top + 1, Color8(214, 196, 158))
	else:
		_block(img, 10, top - 3, 11, top, mid)
		_block(img, 11, top - 4, 13, top - 3, mid)
		_dot(img, 13, top - 3, EYE)
		_dot(img, 12, top - 4, EYE)
		_dot(img, 10, top - 5, dark)
		_dot(img, 11, top - 5, mid)
		if antlers:
			var horn := Color8(214, 196, 158)
			for spot: Vector2i in [Vector2i(11, top - 6), Vector2i(10, top - 7), Vector2i(12, top - 7),
					Vector2i(12, top - 8), Vector2i(9, top - 8), Vector2i(13, top - 6)]:
				_dot(img, spot.x, spot.y, horn)


# --- Rabbits --------------------------------------------------------------------------------

func _rabbit(img: Image, look: String, pose: String, young: bool) -> void:
	var mid := Color8(150, 128, 104)
	var light := Color8(184, 162, 134)
	var dark := Color8(108, 90, 72)
	var white := Color8(242, 238, 232)
	if young:
		_shadow(img, 8, 14, 2.0)
		_body(img, 7, 12, 9, 13, light, mid, dark)
		_dot(img, 10, 12, mid)
		_dot(img, 10, 11, EYE if pose != "lie" else mid)
		_dot(img, 9, 11, dark)
		return
	_shadow(img, 8, 14, 2.8)
	match pose:
		"walk_a":
			# Mid-hop: stretched out, off the ground.
			_body(img, 6, 10, 10, 12, light, mid, dark)
			_block(img, 10, 9, 11, 10, mid)
			_dot(img, 11, 9, EYE)
			_line(img, 10, 7, 10, 8, light)
			_line(img, 9, 7, 9, 8, dark)
			_dot(img, 5, 12, mid)
			_dot(img, 5, 10, white)
		"graze":
			_body(img, 6, 11, 9, 13, light, mid, dark)
			_block(img, 10, 12, 11, 13, mid)
			_dot(img, 11, 12, EYE)
			_line(img, 8, 9, 9, 10, light)
			_dot(img, 5, 11, white)
		"lie":
			_body(img, 6, 12, 10, 13, light, mid, dark)
			_block(img, 10, 11, 11, 12, mid)
			_dot(img, 11, 11, EYE)
			_line(img, 8, 11, 9, 11, dark)
			_dot(img, 5, 12, white)
		_:
			_body(img, 6, 11, 9, 13, light, mid, dark)
			_block(img, 9, 10, 10, 11, mid)
			_dot(img, 11, 11, mid)
			_dot(img, 10, 10, EYE)
			_line(img, 10, 7, 10, 9, light)
			_line(img, 9, 7, 9, 9, dark)
			_dot(img, 5, 11, white)


# --- Chickens --------------------------------------------------------------------------------

func _hen(img: Image, look: String, pose: String, young: bool) -> void:
	_chicken(img, pose, young, false)


func _rooster(img: Image, look: String, pose: String, young: bool) -> void:
	_chicken(img, pose, young, true)


func _chicken(img: Image, pose: String, young: bool, rooster: bool) -> void:
	var comb := Color8(214, 40, 40)
	var beak := Color8(240, 190, 60)
	var legs := Color8(222, 172, 62)
	if young:
		# A chick: a ball of yellow fluff.
		var fluff := Color8(246, 222, 122)
		_shadow(img, 8, 14, 1.8)
		var top := 12 if pose != "lie" else 13
		_block(img, 7, top, 9, 13, fluff)
		_dot(img, 9, top - 1, fluff)
		_dot(img, 10, top - 1, beak)
		_dot(img, 9, top - 1, EYE)
		return
	var mid := Color8(168, 70, 40) if rooster else Color8(176, 112, 60)
	var light := Color8(226, 160, 70) if rooster else Color8(208, 148, 90)
	var dark := Color8(120, 46, 28) if rooster else Color8(130, 80, 42)
	_shadow(img, 8, 14, 2.6)
	var top := 11 if pose == "lie" else 10
	_body(img, 6, top, 9, top + 2, light, mid, dark)
	_line(img, 7, top + 1, 8, top + 1, dark)  # The wing.
	if rooster:
		var tail := Color8(30, 52, 42)
		for spot: Vector2i in [Vector2i(5, top - 2), Vector2i(4, top - 1), Vector2i(4, top), Vector2i(5, top + 1),
				Vector2i(5, top - 1)]:
			_dot(img, spot.x, spot.y, tail)
	else:
		_dot(img, 5, top - 1, dark)
		_dot(img, 5, top, dark)
	if pose != "lie":
		match pose:
			"walk_a":
				_dot(img, 6, 13, legs)
				_dot(img, 8, 13, legs)
			"walk_b":
				_dot(img, 7, 13, legs)
				_dot(img, 9, 13, legs)
			_:
				_dot(img, 7, 13, legs)
				_dot(img, 8, 13, legs)
	if pose == "graze":
		_block(img, 10, top + 1, 11, top + 2, light)
		_dot(img, 12, top + 2, beak)
		_dot(img, 11, top + 1, EYE)
		_dot(img, 10, top, comb)
	else:
		_block(img, 9, top - 2, 10, top - 1, light)
		_dot(img, 11, top - 1, beak)
		_dot(img, 10, top - 2, EYE)
		_dot(img, 9, top - 3, comb)
		_dot(img, 10, top - 3, comb)
		if rooster:
			_dot(img, 10, top - 4, comb)
		_dot(img, 10, top, comb)


# --- Wolves ----------------------------------------------------------------------------------

func _wolf(img: Image, look: String, pose: String, young: bool) -> void:
	var dark_coat := look == "dark_wolf"
	var mid := Color8(70, 68, 68) if dark_coat else Color8(126, 124, 120)
	var light := Color8(110, 108, 106) if dark_coat else Color8(168, 166, 160)
	var dark := Color8(44, 42, 42) if dark_coat else Color8(86, 84, 82)
	var belly := Color8(150, 146, 140) if dark_coat else Color8(204, 200, 192)
	var lying := pose == "lie"
	if young:
		# A pup: round and fluffy, all head and paws.
		_shadow(img, 8, 14, 2.5)
		var top := 11 if lying else 10
		_body(img, 6, top, 9, top + 2, light, mid, dark)
		if not lying:
			_legs(img, [6, 7, 8, 9] if pose != "walk_a" else [5, 7, 8, 10], top + 3, 13, mid, dark)
		_block(img, 9, top - 2, 11, top, mid)
		_dot(img, 9, top - 3, dark)
		_dot(img, 11, top - 3, dark)
		_dot(img, 11, top - 1, EYE)
		_dot(img, 12, top, dark)
		_dot(img, 5, top, mid)
		return
	_shadow(img, 8, 14, 4.5)
	var top := 10 if lying else 8
	_body(img, 4, top, 10, top + 2, light, mid, dark)
	_line(img, 5, top + 2, 9, top + 2, belly)
	_line(img, 5, top, 8, top, dark)  # The darker saddle along the back.
	if not lying:
		_legs(img, _leg_spots(pose, [5, 6, 9, 10]), top + 3, 13, mid, dark)
	# A bushy tail, held low.
	for spot: Vector2i in [Vector2i(3, top), Vector2i(2, top + 1), Vector2i(2, top + 2), Vector2i(3, top + 1)]:
		_dot(img, spot.x, spot.y, mid)
	_dot(img, 1, top + 3, dark)
	if pose == "graze":
		# Head down, eating or nosing the ground.
		_block(img, 10, top + 1, 12, top + 3, mid)
		_dot(img, 13, top + 3, dark)
		_dot(img, 11, top + 1, EYE)
		_dot(img, 10, top, dark)
	else:
		_block(img, 10, top - 2, 12, top, mid)
		_line(img, 13, top - 1, 14, top - 1, mid)  # The muzzle.
		_dot(img, 14, top - 1, dark)
		_dot(img, 12, top - 2, EYE)
		_dot(img, 10, top - 3, dark)  # Pointed ears.
		_dot(img, 11, top - 3, dark)
		_dot(img, 11, top, belly)


# --- Helpers ---------------------------------------------------------------------------------

## Where the four legs stand in each pose: back near, back far, front near, front far.
static func _leg_spots(pose: String, stand: Array) -> Array:
	match pose:
		"walk_a":
			return [stand[0] - 1, stand[1] + 1, stand[2] + 1, stand[3] - 1]
		"walk_b":
			return [stand[0] + 1, stand[1] - 1, stand[2] - 1, stand[3] + 1]
	return stand


## Legs from row `from` down to `to`, the far ones (2nd and 4th) a shade darker, with
## dark hooves or feet.
func _legs(img: Image, xs: Array, from: int, to: int, mid: Color, dark: Color) -> void:
	for k in xs.size():
		var color := mid.darkened(0.25) if k % 2 == 1 else mid
		_line(img, xs[k], from, xs[k], to - 1, color)
		_dot(img, xs[k], to, dark if dark != mid else HOOF)


## A rounded body: light along the top, dark along the bottom.
func _body(img: Image, x0: int, y0: int, x1: int, y1: int, light: Color, mid: Color, dark: Color) -> void:
	_block(img, x0, y0, x1, y1, mid)
	_line(img, x0 + 1, y0, x1 - 1, y0, light)
	_line(img, x0 + 1, y1, x1 - 1, y1, dark)
	for corner: Vector2i in [Vector2i(x0, y0), Vector2i(x1, y0), Vector2i(x0, y1), Vector2i(x1, y1)]:
		img.set_pixel(corner.x, corner.y, Color(0, 0, 0, 0))


func _shadow(img: Image, cx: int, cy: int, rx: float) -> void:
	for x in range(cx - ceili(rx), cx + ceili(rx) + 1):
		if absf(x + 0.5 - cx) <= rx:
			_dot(img, x, cy, SHADOW)
	for x in range(cx - ceili(rx * 0.6), cx + ceili(rx * 0.6) + 1):
		if absf(x + 0.5 - cx) <= rx * 0.6:
			_dot(img, x, cy + 1, Color(0, 0, 0, 0.16))


func _block(img: Image, x0: int, y0: int, x1: int, y1: int, color: Color) -> void:
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			_dot(img, x, y, color)


func _line(img: Image, x0: int, y0: int, x1: int, y1: int, color: Color) -> void:
	var steps := maxi(absi(x1 - x0), absi(y1 - y0))
	for k in steps + 1:
		var t := 0.0 if steps == 0 else float(k) / steps
		_dot(img, roundi(lerpf(x0, x1, t)), roundi(lerpf(y0, y1, t)), color)


func _dot(img: Image, x: int, y: int, color: Color) -> void:
	if x >= 0 and y >= 0 and x < CELL and y < CELL:
		img.set_pixel(x, y, color)
