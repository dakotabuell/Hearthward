extends SceneTree
## Draws the people's sprite sheets: art/people.png, the people themselves, and
## art/gear.png, what they carry. Run it from the project folder, then import the project
## again:
##   tools/godot.sh --headless --script tools/draw_people.gd
##   tools/godot.sh --headless --import
## Like the other sheets, they can also be edited by hand in a pixel editor; running this
## script again redraws them from scratch, so do one or the other.
##
## Layout (animals.gdshader draws people too, and reads them the same way): each cell is
## 16 × 16 pixels, with the person facing right and their feet on row 14. In people.png
## each row is one kind of person (ROWS: men and women, light, tan and dark, then men on a
## raid with ochre war paint), and the columns are their poses: standing, two walking
## frames, working (bent to the ground; a raider lunges) and sitting, then a child standing,
## walking and sitting (raiders have none). They wear hide clothes, as hunter-gatherers do;
## the shader recolours the hide for peoples who weave and dye their cloth, so clothes keep
## exactly the HIDE and DRESS colours here. Shadows are see-through black.
##
## gear.png is laid over people, so one drawing of each thing serves every kind of person.
## It has the same columns, and a row for each kind of tool (Items.Kind, in order), drawn
## alone over the person carrying it: a spear or bow, a fishing rod, net or trap, a basket
## on the back, an axe, a digging stick, hoe or sickle, an ard, a canoe carried overhead, a
## raft's pole, then a warrior's shield, sword and leather armour. Grinding stones and pots
## stay at camp, so their rows are empty. The next two rows (AFLOAT) are a canoe and a raft
## out on the water, laid over the person sitting in it: its columns are then resting the
## paddle across it, paddling on one side and the other, fishing with a line over the side,
## and resting again, then a child aboard. The next two (INSIGNIA) are a shaman's feathered
## staff and the feathers in their hair, and a chief's crown of feathers and dyed mantle.
## The last (METAL_ROWS) are metal tools and gear: spears, axes, hoes, sickles and ploughs
## of copper or bronze, a sword of iron, and armour of metal scales. (Swords are drawn in
## bronze in their own row; iron tools look much like stone ones, so they use those rows.)

const OUTPUT := "res://art/people.png"
const GEAR_OUTPUT := "res://art/gear.png"
const CELL := 16
const ROWS: Array[String] = ["man_light", "man_tan", "man_dark", "woman_light", "woman_tan", "woman_dark",
		"warrior_light", "warrior_tan", "warrior_dark"]
## The rows of gear.png after the tools': a canoe out on the water, and a raft; then a
## shaman's insignia, and a chief's.
const AFLOAT := ["canoe", "raft"]
const INSIGNIA := ["shaman", "chief"]
const METAL_ROWS := ["spear_metal", "axe_metal", "hoe_metal", "sickle_metal", "plough_metal", "sword_iron",
		"armour_metal"]
const METAL_KINDS: Array[int] = [Items.Kind.SPEAR, Items.Kind.AXE, Items.Kind.HOE, Items.Kind.SICKLE, Items.Kind.PLOUGH,
		Items.Kind.SWORD, Items.Kind.ARMOUR]
const POSES: Array[String] = ["stand", "walk_a", "walk_b", "work", "sit", "child_stand", "child_walk", "child_sit"]

const SKIN := {"light": Color8(226, 184, 148), "tan": Color8(182, 128, 88), "dark": Color8(116, 78, 52)}
const HAIR := {"light": Color8(118, 74, 40), "tan": Color8(58, 40, 28), "dark": Color8(30, 26, 24)}
const HIDE := Color8(150, 108, 68)
const HIDE_LIGHT := Color8(178, 134, 88)
const HIDE_DARK := Color8(104, 72, 44)
const DRESS := Color8(166, 124, 80)
const DRESS_LIGHT := Color8(196, 154, 104)
const DRESS_DARK := Color8(118, 84, 52)
const SHADOW := Color(0, 0, 0, 0.28)
const OCHRE := Color8(186, 52, 36)
const SHAFT := Color8(122, 88, 52)
const FLINT := Color8(196, 196, 190)
const EYE := Color8(28, 22, 20)
const LOG := Color8(124, 88, 54)
const LOG_LIGHT := Color8(160, 118, 74)
const LOG_DARK := Color8(82, 56, 34)
const RIPPLE := Color(1, 1, 1, 0.4)
const STONE := Color8(132, 128, 120)
const STRING := Color8(226, 214, 180)
const WEAVE := Color8(198, 162, 98)
const WEAVE_DARK := Color8(150, 116, 64)
const LINE := Color(1, 1, 1, 0.55)
const FEATHER := Color8(238, 234, 220)
const MANTLE := Color8(150, 46, 40)
const MANTLE_DARK := Color8(108, 32, 30)
const BRONZE := Color8(170, 116, 48)
const BRONZE_LIGHT := Color8(222, 172, 86)
const IRON := Color8(104, 108, 116)
const IRON_LIGHT := Color8(170, 176, 184)
const LEATHER := Color8(96, 62, 36)
const LEATHER_LIGHT := Color8(132, 90, 54)
const SHIELD_HIDE := Color8(196, 164, 116)
const SHIELD_RIM := Color8(84, 56, 32)


func _initialize() -> void:
	var sheet := Image.create_empty(CELL * POSES.size(), CELL * ROWS.size(), false, Image.FORMAT_RGBA8)
	for row in ROWS.size():
		var kind: String = ROWS[row].get_slice("_", 0)
		var woman := kind == "woman"
		var skin_name: String = ROWS[row].get_slice("_", 1)
		for column in POSES.size():
			var cell := Image.create_empty(CELL, CELL, false, Image.FORMAT_RGBA8)
			var pose: String = POSES[column]
			var child := pose.begins_with("child_")
			if child:
				if kind != "warrior":
					_child(cell, pose.trim_prefix("child_"), woman, SKIN[skin_name], HAIR[skin_name])
			else:
				_person(cell, pose, woman, SKIN[skin_name], HAIR[skin_name])
				if kind == "warrior":
					_war_gear(cell, pose)
			sheet.blit_rect(cell, Rect2i(0, 0, CELL, CELL), Vector2i(column * CELL, row * CELL))
	DirAccess.make_dir_recursive_absolute(OUTPUT.get_base_dir())
	var error := sheet.save_png(OUTPUT)
	print("Drew %d kinds of people into %s: %s" % [ROWS.size(), OUTPUT, error_string(error)])
	var metal_first := Items.Kind.size() + AFLOAT.size() + INSIGNIA.size()
	var rows := metal_first + METAL_ROWS.size()
	var gear := Image.create_empty(CELL * POSES.size(), CELL * rows, false, Image.FORMAT_RGBA8)
	for row in rows:
		for column in POSES.size():
			var cell := Image.create_empty(CELL, CELL, false, Image.FORMAT_RGBA8)
			var pose: String = POSES[column]
			var child := pose.begins_with("child_")
			if row < Items.Kind.size():
				_gear(cell, row, pose.trim_prefix("child_"), child)
			elif row < Items.Kind.size() + AFLOAT.size():
				_afloat(cell, AFLOAT[row - Items.Kind.size()], pose.trim_prefix("child_"), child)
			elif row < metal_first:
				if not child:
					_insignia(cell, INSIGNIA[row - Items.Kind.size() - AFLOAT.size()], pose)
			else:
				var name: String = METAL_ROWS[row - metal_first]
				_gear(cell, METAL_KINDS[row - metal_first], pose.trim_prefix("child_"), child,
						"iron" if name == "sword_iron" else "bronze")
			gear.blit_rect(cell, Rect2i(0, 0, CELL, CELL), Vector2i(column * CELL, row * CELL))
	var gear_error := gear.save_png(GEAR_OUTPUT)
	print("Drew %d rows of gear into %s: %s" % [rows, GEAR_OUTPUT, error_string(gear_error)])
	quit(0 if error == OK and gear_error == OK else 1)


## A grown man or woman. Men wear a short hide tunic and leggings, women a longer dress, and
## women's hair falls to their shoulders.
func _person(img: Image, pose: String, woman: bool, skin: Color, hair: Color) -> void:
	var cloth := DRESS if woman else HIDE
	var light := DRESS_LIGHT if woman else HIDE_LIGHT
	var dark := DRESS_DARK if woman else HIDE_DARK
	var shade := skin.darkened(0.2)
	match pose:
		"stand", "walk_a", "walk_b":
			_shadow(img, 8, 14, 3.0)
			# Legs: together standing, apart in step.
			var legs := [7, 9] if pose == "stand" else ([6, 10] if pose == "walk_a" else [7, 9])
			var legs_from := 12 if woman else 11
			for k in 2:
				_line(img, legs[k], legs_from, legs[k], 13, shade if woman else HIDE_DARK)
				_dot(img, legs[k], 14, dark)
			if pose == "walk_b":
				_dot(img, 8, 13, shade if woman else HIDE_DARK)
			# Body.
			_block(img, 7, 6, 9, 10, cloth)
			_line(img, 7, 6, 9, 6, light)
			_line(img, 7, 10, 9, 10, dark)
			if woman:
				_line(img, 6, 11, 10, 11, cloth)  # The dress's hem.
				_dot(img, 6, 11, dark)
				_dot(img, 10, 11, dark)
			else:
				_line(img, 7, 9, 9, 9, HIDE_DARK)  # A belt.
			# Arms, swinging when walking.
			var front := 9 if pose == "walk_a" else (8 if pose == "walk_b" else 9)
			_line(img, 6, 7, 6, 9 if pose != "walk_b" else 8, skin)
			_line(img, 10, 7, 10, front, skin)
			_head(img, 8, 3, skin, hair, woman, true)
		"work":
			# Bent to the ground, reaching down with both hands.
			_shadow(img, 8, 14, 3.5)
			_line(img, 6, 11, 6, 13, shade if woman else HIDE_DARK)
			_line(img, 8, 11, 8, 13, shade if woman else HIDE_DARK)
			_dot(img, 6, 14, dark)
			_dot(img, 8, 14, dark)
			_block(img, 6, 8, 9, 10, cloth)
			_line(img, 6, 8, 9, 8, light)
			_dot(img, 10, 9, cloth)
			if woman:
				_line(img, 5, 11, 9, 11, cloth)
			_line(img, 10, 10, 11, 12, skin)
			_dot(img, 11, 13, shade)
			_head(img, 11, 6, skin, hair, woman, false)
		"sit":
			# Sitting by the fire, knees up.
			_shadow(img, 8, 14, 3.5)
			_block(img, 7, 9, 9, 12, cloth)
			_line(img, 7, 9, 9, 9, light)
			_line(img, 9, 12, 11, 12, shade if woman else HIDE_DARK)
			_line(img, 11, 12, 11, 13, shade if woman else HIDE_DARK)
			_dot(img, 12, 13, dark)
			_line(img, 6, 13, 10, 13, cloth)
			_line(img, 10, 10, 10, 11, skin)
			_head(img, 8, 6, skin, hair, woman, true)


## A raider's stripe of red ochre across his chest. His weapon, shield and armour are
## overlays (gear.png), from what he took from his town's stock.
func _war_gear(img: Image, pose: String) -> void:
	match pose:
		"stand", "walk_a", "walk_b":
			_line(img, 7, 7, 9, 7, OCHRE)
		"work":
			_line(img, 6, 9, 9, 9, OCHRE)
		"sit":
			_line(img, 7, 10, 9, 10, OCHRE)


## A boat out on the water, laid over the person sitting in it (people.png's sitting
## pose, man, woman, raider or child), so that it hides their legs. `pose` is a column of
## POSES (without the child_ prefix for a `child`): resting the paddle (or pole) across the
## boat, paddling on one side and then the other (the walking frames), fishing with a line
## over the side (working), resting again (sitting); a child just sits. The paddle starts at
## the sitter's hand. Ripples mark where the boat meets the water.
func _afloat(img: Image, boat: String, pose: String, child: bool) -> void:
	if boat == "canoe":
		# A log hollowed out, its ends rising a little out of the water.
		_line(img, 2, 12, 14, 12, LOG_LIGHT)
		_line(img, 1, 13, 15, 13, LOG)
		_line(img, 3, 14, 13, 14, LOG_DARK)
		_dot(img, 1, 12, LOG_LIGHT)
		_dot(img, 15, 12, LOG_LIGHT)
	else:
		# Four logs lashed side by side, floating level with the water.
		for x in range(1, 16):
			_dot(img, x, 12, LOG_LIGHT)
			_dot(img, x, 13, LOG_DARK if x % 4 == 1 else LOG)
			_dot(img, x, 14, LOG_DARK)
		_dot(img, 4, 12, SHAFT)
		_dot(img, 12, 12, SHAFT)
	_dot(img, 0, 14, RIPPLE)
	_dot(img, 15, 14, RIPPLE)
	if child:
		return
	var blade := LOG_DARK
	match pose:
		"walk_a":  # The paddle (or pole) in the water ahead.
			_line(img, 11, 7, 13, 14, SHAFT)
			_line(img, 13, 13, 14, 14, blade)
		"walk_b":  # Pulled back.
			_line(img, 12, 7, 5, 14, SHAFT)
			_line(img, 4, 13, 5, 14, blade)
		"work":  # A line over the side.
			_line(img, 10, 10, 15, 5, SHAFT)
			_line(img, 15, 6, 15, 13, LINE)
		_:  # Across the boat.
			_line(img, 3, 11, 13, 11, SHAFT)
			_dot(img, 14, 11, blade)


## What someone carries (an Items.Kind), drawn alone to go over them (see gear.png) in a
## pose of POSES (without the child_ prefix for a `child`), of stone (or, with `metal`, of
## "bronze" or "iron"). A child is smaller, so their gear sits lower; children don't carry
## weapons, ploughs, boats or war gear.
func _gear(img: Image, kind: int, pose: String, child: bool, metal := "") -> void:
	var held := pose != "work" and pose != "sit"
	var head := STONE  # The tool's head, or blade.
	var edge := FLINT  # Its edge or point.
	if metal == "bronze" or (kind == Items.Kind.SWORD and metal == ""):
		head = BRONZE
		edge = BRONZE_LIGHT
	elif metal == "iron":
		head = IRON
		edge = IRON_LIGHT
	if child:
		if kind in [Items.Kind.SPEAR, Items.Kind.BOW, Items.Kind.PLOUGH, Items.Kind.CANOE, Items.Kind.RAFT,
				Items.Kind.SHIELD, Items.Kind.SWORD, Items.Kind.ARMOUR]:
			return
		pose = "sit" if pose == "sit" else "stand"
	var dy := 0
	if child:
		dy = 1 if pose == "sit" else 3
	match kind:
		Items.Kind.SPEAR:
			if held:
				_line(img, 11, 2, 11, 13, SHAFT)
				_dot(img, 11, 1, edge)
				_dot(img, 11, 0, edge)
			elif pose == "work":  # Stabbing down: at game, or at fish.
				_line(img, 8, 6, 13, 12, SHAFT)
				_dot(img, 14, 13, edge)
				_dot(img, 14, 14, edge)
			else:
				_line(img, 2, 14, 12, 14, SHAFT)
				_dot(img, 13, 14, edge)
		Items.Kind.BOW:
			if held:  # In hand, strung, with a quiver on the back.
				_line(img, 12, 4, 12, 10, SHAFT)
				_dot(img, 11, 3, SHAFT)
				_dot(img, 11, 11, SHAFT)
				_line(img, 11, 4, 11, 10, STRING)
				_line(img, 5, 6, 5, 9, LOG_DARK)
				_dot(img, 5, 5, OCHRE)
			elif pose == "work":  # Crouched, drawing it.
				_line(img, 14, 8, 14, 12, SHAFT)
				_dot(img, 13, 7, SHAFT)
				_dot(img, 13, 13, SHAFT)
				_line(img, 13, 7, 11, 10, STRING)
				_line(img, 11, 10, 13, 13, STRING)
				_line(img, 11, 10, 14, 10, SHAFT)
				_dot(img, 15, 10, FLINT)
			else:
				_line(img, 3, 13, 12, 13, SHAFT)
				_line(img, 4, 14, 11, 14, STRING)
		Items.Kind.NET:
			if held:  # Bundled on the back.
				_net(img, 4, 6 + dy, 6, 9 + dy)
			elif pose == "work":  # Cast into the water ahead, weighted at the bottom.
				_net(img, 11, 10, 15, 13)
				_dot(img, 11, 14, STONE)
				_dot(img, 14, 14, STONE)
			else:
				_net(img, 12, 12 + dy, 14, 13 + dy)
		Items.Kind.BASKET:
			if held:  # On the back.
				_basket(img, 4, 6 + dy, 6, 10 + dy)
			elif pose == "work":  # On the ground, being filled.
				_basket(img, 12, 11, 15, 14)
			else:
				_basket(img, 12, 12 + dy, 14, 14)
		Items.Kind.AXE:
			if held:
				_line(img, 10, 9 + dy, 11, 4 + dy, SHAFT)
				_block(img, 11, 3 + dy, 12, 4 + dy, head)
				_dot(img, 12, 3 + dy, edge)
			elif pose == "work":  # Chopping.
				_line(img, 11, 12, 14, 9, SHAFT)
				_block(img, 14, 10, 15, 11, head)
				_dot(img, 15, 11, edge)
			else:
				_line(img, 3, 14, 9, 14, SHAFT)
				_dot(img, 10, 14, head)
				_dot(img, 10, 13, head)
		Items.Kind.DIGGING_STICK:
			if held:
				_line(img, 11, 4 + dy, 11, 13, SHAFT)
				_dot(img, 11, 14, LOG_DARK)
			elif pose == "work":
				_line(img, 10, 9, 13, 14, SHAFT)
			else:
				_line(img, 2, 14, 11, 14, SHAFT)
		Items.Kind.HOE:
			if held:  # Over the shoulder.
				_line(img, 10, 9 + dy, 13, 3 + dy, SHAFT)
				_line(img, 12, 2 + dy, 14, 2 + dy, head)
			elif pose == "work":
				_line(img, 10, 9, 13, 13, SHAFT)
				_line(img, 13, 14, 15, 14, head)
				_dot(img, 14, 13, head)
			else:
				_line(img, 2, 14, 10, 14, SHAFT)
				_line(img, 11, 13, 11, 14, head)
		Items.Kind.SICKLE:
			if held:
				_dot(img, 11, 9 + dy, SHAFT)
				_line(img, 11, 8 + dy, 13, 8 + dy, edge)
				_dot(img, 14, 9 + dy, edge)
			elif pose == "work":  # Cutting low.
				_dot(img, 12, 13, SHAFT)
				_line(img, 12, 12, 14, 12, edge)
				_dot(img, 15, 13, edge)
			else:
				_line(img, 12, 14, 14, 14, edge)
		Items.Kind.FISH_TRAP:
			if held:  # A cone of wicker, carried.
				_trap(img, 11, 8 + dy)
			elif pose == "work":  # Set in the water ahead.
				_trap(img, 12, 11)
			else:
				_trap(img, 12, 11 + dy)
		Items.Kind.FISHING_ROD:
			if held:  # Over the shoulder.
				_line(img, 10, 9 + dy, 15, 2 + dy, SHAFT)
			else:  # Out over the water, the line down into it.
				var hand_y := 12 if pose == "work" else 11 + dy
				_line(img, 11, hand_y, 15, hand_y - 5, SHAFT)
				_line(img, 15, hand_y - 4, 15, 13, LINE)
		Items.Kind.CANOE:
			if held:  # Carried overhead, to the water.
				_line(img, 1, 1, 14, 1, LOG_LIGHT)
				_line(img, 2, 2, 13, 2, LOG_DARK)
				_dot(img, 0, 0, LOG_LIGHT)
				_dot(img, 15, 0, LOG_LIGHT)
			else:  # Pulled up beside them.
				_line(img, 8, 13, 15, 13, LOG_LIGHT)
				_line(img, 9, 14, 15, 14, LOG_DARK)
		Items.Kind.PLOUGH:
			var share := LOG_DARK if metal == "" else head  # A metal share, or a pointed wooden one.
			if held:  # The ard on the shoulder.
				_line(img, 9, 9, 13, 3, SHAFT)
				_line(img, 13, 3, 14, 5, share)
			elif pose == "work":  # Its share cutting a furrow.
				_line(img, 10, 10, 15, 11, SHAFT)
				_line(img, 13, 12, 14, 14, share)
			else:
				_line(img, 2, 14, 11, 14, SHAFT)
		Items.Kind.RAFT:
			if held:  # The raft's pole.
				_line(img, 11, 0, 11, 13, SHAFT)
			else:
				_line(img, 1, 14, 13, 14, SHAFT)
		Items.Kind.SHIELD:
			if held:  # On the near arm.
				_shield(img, 5, 9)
			elif pose == "work":  # Held out before them as they strike.
				_shield(img, 12, 8)
			else:  # On the ground beside them.
				_line(img, 1, 13, 5, 13, SHIELD_HIDE)
				_line(img, 1, 14, 5, 14, SHIELD_RIM)
		Items.Kind.SWORD:
			if held:  # Upright in the hand.
				_line(img, 11, 3, 11, 9, edge)
				_dot(img, 11, 2, edge)
				_line(img, 10, 10, 12, 10, head)  # The guard.
				_dot(img, 11, 11, SHAFT)  # The grip.
			elif pose == "work":  # Thrust forward.
				_line(img, 11, 8, 15, 8, edge)
				_line(img, 10, 7, 10, 9, head)
			else:  # Across the knees.
				_line(img, 4, 12, 12, 12, edge)
				_dot(img, 13, 12, head)
		Items.Kind.ARMOUR:
			# A cuirass over the chest: hardened leather, or metal scales.
			var plate := LEATHER if metal == "" else head
			var light := LEATHER_LIGHT if metal == "" else edge
			var area := Rect2i(7, 6, 3, 4)  # Standing and walking: the chest.
			if pose == "work":
				area = Rect2i(6, 8, 4, 2)
			elif pose == "sit":
				area = Rect2i(7, 9, 3, 3)
			for y in range(area.position.y, area.end.y):
				for x in range(area.position.x, area.end.x):
					var lit := y == area.position.y or (metal != "" and (x + y) % 2 == 0)
					_dot(img, x, y, light if lit else plate)


## A dignitary's insignia, laid over them in a pose of POSES: a shaman's staff, topped with
## feathers and ochre, and feathers in their hair; a chief's crown of feathers, and a dyed
## mantle over their shoulders.
func _insignia(img: Image, role: String, pose: String) -> void:
	var head := Vector2i(8, 3)  # The top middle of the head.
	if pose == "work":
		head = Vector2i(11, 6)
	elif pose == "sit":
		head = Vector2i(8, 6)
	var upright := pose != "work" and pose != "sit"
	if role == "shaman":
		_dot(img, head.x - 1, head.y - 1, FEATHER)
		_dot(img, head.x - 2, head.y - 2, OCHRE)
		if upright:
			_line(img, 11, 2, 11, 13, SHAFT)
			_dot(img, 11, 1, OCHRE)
			_dot(img, 12, 1, FEATHER)
			_dot(img, 10, 0, FEATHER)
			_dot(img, 12, 2, FEATHER)
		elif pose == "sit":
			_line(img, 3, 13, 12, 9, SHAFT)
			_dot(img, 13, 8, FEATHER)
			_dot(img, 12, 8, OCHRE)
		else:
			_line(img, 13, 6, 14, 14, SHAFT)
			_dot(img, 13, 5, FEATHER)
		return
	# A chief's crown of feathers, the middle one dyed.
	_dot(img, head.x - 1, head.y - 1, FEATHER)
	_dot(img, head.x, head.y - 2, OCHRE)
	_dot(img, head.x, head.y - 1, FEATHER)
	_dot(img, head.x + 1, head.y - 1, FEATHER)
	# And a mantle over the shoulders, hanging down behind.
	match pose:
		"stand", "walk_a", "walk_b":
			_line(img, 6, 6, 10, 6, MANTLE)
			_line(img, 6, 7, 6, 10, MANTLE_DARK)
			_dot(img, 5, 8, MANTLE_DARK)
		"sit":
			_line(img, 6, 9, 10, 9, MANTLE)
			_line(img, 6, 10, 6, 12, MANTLE_DARK)
		"work":
			_line(img, 6, 8, 9, 8, MANTLE)
			_line(img, 5, 9, 5, 11, MANTLE_DARK)


## A round shield of hide on a wicker frame, centred on (x, y): a dark rim, a lighter face
## and a boss.
func _shield(img: Image, x: int, y: int) -> void:
	for dy in range(-2, 3):
		var half := 1 if absi(dy) == 2 else 2
		for dx in range(-half, half + 1):
			var rim := absi(dy) == 2 or absi(dx) == half
			_dot(img, x + dx, y + dy, SHIELD_RIM if rim else SHIELD_HIDE)
	_dot(img, x, y, BRONZE_LIGHT)


## A bundle of netting: knots on a grid, the threads between them.
func _net(img: Image, x0: int, y0: int, x1: int, y1: int) -> void:
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			_dot(img, x, y, STRING if (x + y) % 2 == 0 else WEAVE_DARK)


## A woven basket, its rim lighter.
func _basket(img: Image, x0: int, y0: int, x1: int, y1: int) -> void:
	_block(img, x0, y0, x1, y1, WEAVE)
	_line(img, x0, y0, x1, y0, STRING)
	for y in range(y0 + 2, y1 + 1, 2):
		_line(img, x0, y, x1, y, WEAVE_DARK)


## A wicker fish trap, a cone pointing right, at its top-left corner (x, y).
func _trap(img: Image, x: int, y: int) -> void:
	_line(img, x, y, x, y + 3, WEAVE_DARK)
	_line(img, x + 1, y, x + 1, y + 3, WEAVE)
	_line(img, x + 2, y + 1, x + 2, y + 2, WEAVE)
	_dot(img, x + 3, y + 1, WEAVE_DARK)
	_dot(img, x + 3, y + 2, WEAVE_DARK)


## A child: smaller, in a simple hide wrap, with a big head for their size.
func _child(img: Image, pose: String, girl: bool, skin: Color, hair: Color) -> void:
	var cloth := DRESS_LIGHT if girl else HIDE_LIGHT
	var dark := DRESS_DARK if girl else HIDE_DARK
	var shade := skin.darkened(0.2)
	match pose:
		"stand", "walk":
			_shadow(img, 8, 14, 2.2)
			var legs := [7, 9] if pose == "stand" else [6, 9]
			for x: int in legs:
				_dot(img, x, 13, shade)
				_dot(img, x, 14, dark)
			_block(img, 7, 10, 9, 12, cloth)
			_dot(img, 6, 11 if pose == "stand" else 10, skin)
			_dot(img, 10, 11, skin)
			_head(img, 8, 7, skin, hair, girl, true)
		"sit":
			_shadow(img, 8, 14, 2.5)
			_block(img, 7, 11, 9, 13, cloth)
			_line(img, 9, 13, 11, 13, shade)
			_head(img, 8, 8, skin, hair, girl, true)


## A head three pixels square with its top-left at (x - 1, y), facing right: hair on top
## and behind, an eye at the front. Long hair falls down the back.
func _head(img: Image, x: int, y: int, skin: Color, hair: Color, long_hair: bool, upright: bool) -> void:
	_block(img, x - 1, y, x + 1, y + 2, skin)
	_line(img, x - 1, y, x + 1, y, hair)
	_dot(img, x - 1, y + 1, hair)
	if long_hair:
		_line(img, x - 2, y + 1, x - 2, y + 3 if upright else y + 2, hair)
		_dot(img, x - 1, y + 2, hair)
	_dot(img, x + 1, y + 1, EYE)


func _shadow(img: Image, cx: int, cy: int, rx: float) -> void:
	for x in range(cx - ceili(rx), cx + ceili(rx) + 1):
		if absf(x + 0.5 - cx) <= rx:
			_dot(img, x, cy, SHADOW)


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
