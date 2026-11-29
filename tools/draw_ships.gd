extends SceneTree
## Draws the ships' sprite sheet, art/ships.png. Run it from the project folder, then import
## the project again:
##   tools/godot.sh --headless --script tools/draw_ships.gd
##   tools/godot.sh --headless --import
## Like the other sheets, it can also be edited by hand in a pixel editor; running this
## script again redraws it from scratch, so do one or the other.
##
## Layout (ShipLayer draws ships with animals.gdshader, which reads it as it reads
## art/animals.png, but with bigger cells): each cell is 24 × 24 pixels, with the ship's bow
## to the right and its waterline on row 19 (ShipLayer.WATERLINE below the middle). Each row
## is one Ships.Kind (ROWS), and the columns are its poses (POSES): moored (empty, sail
## furled, oars in), two frames under way (oars pulling, or the sail set, with the bow wave
## and the wake), fishing (a net out over the side), and sailing between the day's moves (the
## column the shader uses for lying down).

const OUTPUT := "res://art/ships.png"
const CELL := 24
const ROWS: Array[String] = ["plank_boat", "sailing_ship"]
const POSES: Array[String] = ["moored", "under_way_a", "under_way_b", "fishing", "sailing"]

const HULL_LIGHT := Color8(160, 114, 70)
const HULL := Color8(124, 84, 52)
const HULL_DARK := Color8(90, 60, 38)
const TAR := Color8(44, 34, 30)
const OAR := Color8(198, 162, 110)
const MAST := Color8(104, 72, 44)
const CANVAS := Color8(238, 228, 202)
const CANVAS_SHADE := Color8(200, 188, 158)
const STRIPE := Color8(176, 50, 40)
const ROPE := Color8(206, 188, 142)
const FLOAT := Color8(214, 96, 52)
const SKIN := Color8(214, 168, 128)
const HAIR := Color8(72, 50, 36)
const CLOTH := Color8(150, 124, 92)
const FOAM := Color(0.94, 0.97, 1.0, 0.85)
const WATER_SHADOW := Color(0.0, 0.04, 0.08, 0.32)


func _initialize() -> void:
	var sheet := Image.create_empty(CELL * POSES.size(), CELL * ROWS.size(), false, Image.FORMAT_RGBA8)
	for row in ROWS.size():
		for column in POSES.size():
			var cell := Image.create_empty(CELL, CELL, false, Image.FORMAT_RGBA8)
			call("_" + ROWS[row], cell, POSES[column])
			sheet.blit_rect(cell, Rect2i(0, 0, CELL, CELL), Vector2i(column * CELL, row * CELL))
	DirAccess.make_dir_recursive_absolute(OUTPUT.get_base_dir())
	var error := sheet.save_png(OUTPUT)
	print("Drew %d ships into %s: %s" % [ROWS.size(), OUTPUT, error_string(error)])
	quit(0 if error == OK else 1)


## A boat of planks, rowed: clinker sides with tarred laps, a stern post and a rising stem;
## two of its crew at the oars, and a third at the stern.
func _plank_boat(img: Image, pose: String) -> void:
	_line(img, 6, 20, 17, 20, WATER_SHADOW)
	_line(img, 6, 19, 17, 19, HULL_DARK)
	_line(img, 5, 18, 18, 18, HULL)
	_line(img, 4, 17, 19, 17, HULL)
	_line(img, 4, 16, 19, 16, HULL_LIGHT)
	for x: int in [5, 9, 13, 17]:
		_px(img, x, 18, TAR)  # The planks' laps.
	_line(img, 3, 13, 3, 16, HULL_DARK)  # The stern post,
	_line(img, 20, 13, 20, 16, HULL_DARK)  # and the stem.
	_px(img, 21, 12, HULL_DARK)
	if pose == "moored":
		_line(img, 6, 15, 17, 15, OAR)  # Oars shipped along the thwarts, nobody aboard.
		_wake(img, false, true)
		return
	for at: int in [8, 14]:
		_person(img, at, 13)
	_person(img, 4, 13)
	match pose:
		"under_way_a":
			_oar(img, Vector2i(10, 16), Vector2i(6, 21))
			_oar(img, Vector2i(16, 16), Vector2i(12, 21))
			_wake(img, true, false)
		"under_way_b":
			_oar(img, Vector2i(10, 16), Vector2i(13, 21))
			_oar(img, Vector2i(16, 16), Vector2i(19, 21))
			_wake(img, false, false)
		"fishing":
			_net(img, Vector2i(18, 15))
		_:
			_oar(img, Vector2i(10, 16), Vector2i(8, 20))  # Between strokes.
			_oar(img, Vector2i(16, 16), Vector2i(14, 20))


## A sailing ship: a deep hull with a raised sterncastle, one mast with a square sail on its
## yard (furled at its moorings, set under way with a red stripe, reefed while fishing), a
## pennant at the masthead, a bowsprit, and its crew on deck.
func _sailing_ship(img: Image, pose: String) -> void:
	_line(img, 3, 20, 20, 20, WATER_SHADOW)
	_line(img, 4, 19, 19, 19, HULL_DARK)
	_line(img, 3, 18, 20, 18, HULL)
	_line(img, 2, 17, 21, 17, HULL)
	_line(img, 2, 16, 21, 16, HULL_LIGHT)
	for x: int in [8, 11, 14, 17]:
		_px(img, x, 17, TAR)  # Oar ports, shut.
	for y in range(12, 16):  # The sterncastle,
		_line(img, 1, y, 5, y, HULL_LIGHT if y == 12 else HULL)
	_px(img, 3, 14, TAR)  # with its window.
	_line(img, 21, 12, 21, 16, HULL_DARK)  # The stem, and the bowsprit.
	_line(img, 22, 13, 23, 11, HULL_DARK)
	_line(img, 12, 1, 12, 15, MAST)
	_line(img, 7, 3, 17, 3, MAST)  # The yard.
	match pose:
		"moored":
			_line(img, 7, 4, 17, 4, CANVAS_SHADE)  # Furled, and lashed.
			for x: int in [8, 11, 14, 17]:
				_px(img, x, 4, ROPE)
			_px(img, 13, 1, STRIPE)
			_px(img, 13, 2, STRIPE)
			_wake(img, false, true)
		"under_way_a", "under_way_b":
			_sail(img, 13)
			_crew_on_deck(img)
			_wake(img, pose == "under_way_a", false)
			_pennant(img, pose == "under_way_a")
		"fishing":
			_sail(img, 8)
			_crew_on_deck(img)
			_net(img, Vector2i(19, 14))
			_pennant(img, false)
		_:
			_sail(img, 13)
			_crew_on_deck(img)
			_pennant(img, true)


## A square sail set from the yard down to row `bottom`, bellied out to the right by the
## wind behind it, a red stripe across it.
func _sail(img: Image, bottom: int) -> void:
	var stripe := 7 if bottom >= 10 else 6
	for y in range(4, bottom + 1):
		var left := 7 if y < bottom else 8
		var right := 17 if y < bottom else 16
		for x in range(left, right + 1):
			var color := CANVAS
			if x == left or x == right:
				color = CANVAS_SHADE
			if y == stripe or y == stripe + 1:
				color = STRIPE
			_px(img, x, y, color)
		if y > 5 and y < bottom - 1:
			_px(img, 18, y, CANVAS_SHADE)  # Bellying out past the yard's end.
	_line(img, 12, 4, 12, bottom, MAST)
	_px(img, 7, bottom + 1, ROPE)  # The sheets, made fast below.
	_px(img, 17, bottom + 1, ROPE)


func _crew_on_deck(img: Image) -> void:
	_person(img, 7, 13)
	_person(img, 16, 13)
	_person(img, 3, 10)  # At the helm, up on the sterncastle.


## Someone aboard, seen above the gunwale: head (hair and face) and shoulders, the head's top
## left at (x, y).
func _person(img: Image, x: int, y: int) -> void:
	_px(img, x, y, HAIR)
	_px(img, x + 1, y, HAIR)
	_px(img, x, y + 1, SKIN)
	_px(img, x + 1, y + 1, SKIN)
	_line(img, x, y + 2, x + 1, y + 2, CLOTH)


func _oar(img: Image, lock: Vector2i, blade: Vector2i) -> void:
	_line(img, lock.x, lock.y, blade.x, blade.y, OAR)
	_px(img, blade.x + 1, blade.y, OAR)


func _pennant(img: Image, up: bool) -> void:
	_px(img, 13, 1, STRIPE)
	_px(img, 14, 1 if up else 2, STRIPE)
	_px(img, 15, 0 if up else 2, STRIPE)


## The water about the hull: under way, the bow wave and the wake behind in two frames; at
## the moorings, a ripple.
func _wake(img: Image, first: bool, still: bool) -> void:
	if still:
		_px(img, 2, 20, FOAM)
		_px(img, 21, 20, FOAM)
		return
	_px(img, 22, 18, FOAM)
	_px(img, 21, 19, FOAM)
	_px(img, 23, 19, FOAM)
	if first:
		_px(img, 22, 20, FOAM)
		_px(img, 2, 20, FOAM)
		_px(img, 0, 19, FOAM)
	else:
		_px(img, 1, 21, FOAM)
		_px(img, 0, 20, FOAM)
		_px(img, 3, 21, FOAM)


## A net let down over the side from `from`, its floats bobbing on the water, and a hand
## leaning out to haul it.
func _net(img: Image, from: Vector2i) -> void:
	_line(img, from.x, from.y, from.x + 4, from.y + 4, ROPE)
	for at: Vector2i in [Vector2i(2, 5), Vector2i(4, 5), Vector2i(3, 6), Vector2i(1, 6), Vector2i(5, 6), Vector2i(0, 4)]:
		_px(img, from.x + at.x, from.y + at.y, ROPE)
	_px(img, from.x + 3, from.y + 4, FLOAT)
	_px(img, from.x - 1, from.y + 6, FLOAT)
	_person(img, from.x - 2, from.y - 2)


func _line(img: Image, x0: int, y0: int, x1: int, y1: int, color: Color) -> void:
	var steps := maxi(absi(x1 - x0), absi(y1 - y0))
	for k in steps + 1:
		var t := 0.0 if steps == 0 else float(k) / steps
		_px(img, roundi(lerpf(x0, x1, t)), roundi(lerpf(y0, y1, t)), color)


func _px(img: Image, x: int, y: int, color: Color) -> void:
	if x >= 0 and y >= 0 and x < CELL and y < CELL:
		img.set_pixel(x, y, color)
