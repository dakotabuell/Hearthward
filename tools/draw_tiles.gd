extends SceneTree
## Draws the map's sprite sheets: art/tiles.png, the pixel art for every tile up close, and
## art/buildings/<region>.png, the buildings drawn in each region's way and each people's
## style (BuildingStyles; the sheets' legend is art/buildings/README.md).
## Run it from the project folder, then import the project again:
##   tools/godot.sh --headless --script tools/draw_tiles.gd
##   tools/godot.sh --headless --import
## The sheets are ordinary pixel art, so they can also be edited by hand in any pixel editor.
## Running this script again redraws them from scratch, so do one or the other.
##
## The building sheets (BuildingStyles.SHEETS): a row for each of BuildingStyles.KINDS, in
## that order (tents, huts, timber houses, stone houses, temples of timber and of stone,
## inns, barns), and two columns for each people's style (Cultures.STYLE_NAMES, in order),
## two variants of it, in cells of 16 × 24 as below. Each region's buildings are drawn in its
## own way (_draw_building), in the colours of the first style (thatch and timber), and then
## recoloured into each people's materials for the region (_restyle, REGION_MATERIALS).
##
## Layout of art/tiles.png (terrain.gdshader reads it the same way):
## - Each row is one kind of sprite (ROWS below), and each cell is 16 pixels wide and 24
##   tall. A tile's hexagon fills the bottom 16 × 16 of its cell, as in HexGrid. Trees,
##   pines and bushes stand up out of their tile and can use the 8 rows above it, which
##   are drawn over the tiles behind. Everything else is drawn only inside its hexagon.
## - Columns 0-3 are four variants, and each tile picks one at random. Columns 4-7 are a
##   seasonal layer for the variant four columns to the left: leaves on leafy trees (they
##   turn in autumn and fall in winter, leaving the branches), snow on pines (winter
##   only) and petals on flowers (gone in winter). Water rows instead hold two sets of
##   four animation frames, in columns 0-3 and 4-7, the campfire four frames of its
##   flames in columns 0-3, the charcoal clamp four of its smoke, and the mills four of
##   their wheel's or sails' turn.
## - Camps stand up out of their tiles like trees: the fire, drying racks, storage pits,
##   wells, pens, shrines, smelters, stone keeps, and buildings going up; and standing
##   stones mark a sacred place. (Tents, dwellings, temples, inns and barns are in the
##   building sheets, above.) An army's rams and catapults stand before a town's walls. Out
##   in the woods, a charcoal burner's clamp smoulders: a low mound of turf, smoke curling
##   from its top. Among the fields stand a village's watermills by the streams, wheels
##   turning, and its windmills, sails turning in the wind.
##   (Town walls aren't sprites: terrain.gdshader draws them along the tiles' edges.)
## - Gardens are crops grown in clumps on dug earth inside a wattle fence; plots grow them in
##   rows. Ditches carry water across their tile between earth banks.
## - Damaged buildings (burned in a raid) are the same buildings charred, with gaps burned
##   through them; ruins are what's left once a building is abandoned.
## - Ground sprites shade the tile's own ground colour with see-through black and white,
##   so they suit every tile's soil, slope and season. Plants and peaks use solid colours.

const OUTPUT := "res://art/tiles.png"
const CELL := Vector2i(16, 24)
## The 8 rows above a tile's hexagon in its cell, for sprites that stand up out of it.
const HEADROOM := 8
const VARIANTS := 4

## The sprite rows, in order. The shader's ROW_ constants must match.
const ROWS: Array[String] = [
	"grass", "tall_grass", "flowers",
	"trees_0", "trees_1", "trees_2", "trees_3",
	"pines_0", "pines_1", "pines_2", "pines_3",
	"berry_bushes", "berry_bushes_ripe",
	"wild_wheat_0", "wild_wheat_1", "wild_wheat_2", "wild_wheat_3",
	"farmed_wheat_0", "farmed_wheat_1", "farmed_wheat_2", "farmed_wheat_3",
	"wild_beans_0", "wild_beans_1", "wild_beans_2", "wild_beans_3",
	"farmed_beans_0", "farmed_beans_1", "farmed_beans_2", "farmed_beans_3",
	"wild_vegetables_0", "wild_vegetables_1", "wild_vegetables_2", "wild_vegetables_3",
	"farmed_vegetables_0", "farmed_vegetables_1", "farmed_vegetables_2", "farmed_vegetables_3",
	"farmland", "hills", "mountain", "impassable_mountain", "sand", "dirt", "gravel",
	"shallow_water", "deep_water",
	"campfire", "drying_rack", "storage_pit", "building_site",
	"garden_wheat_0", "garden_wheat_1", "garden_wheat_2", "garden_wheat_3",
	"garden_beans_0", "garden_beans_1", "garden_beans_2", "garden_beans_3",
	"garden_vegetables_0", "garden_vegetables_1", "garden_vegetables_2", "garden_vegetables_3",
	"ditch", "well",
	"hut_damaged", "drying_rack_damaged", "storage_pit_damaged", "well_damaged", "ruin",
	"pen", "shrine", "stones",
	"copper_ore", "tin_ore", "iron_ore", "smelter", "keep",
	"ram", "catapult", "clamp",
	"watermill", "windmill",
	"dock", "slipway",
	"gold_ore", "silver_ore",
]

# Food plant stages, the number at the end of their rows.
const SPROUT := 0
const GREEN := 1
const RIPE := 2
const OVER := 3

const TRUNK := Color8(104, 72, 44)
const TRUNK_LIGHT := Color8(138, 98, 60)
const TRUNK_DARK := Color8(70, 48, 30)
const LEAF_OUTLINE := Color8(26, 56, 32)
const LEAF_DARK := Color8(40, 88, 42)
const LEAF := Color8(60, 116, 52)
const LEAF_LIGHT := Color8(90, 146, 64)
const LEAF_SHINE := Color8(132, 178, 84)
const PINE_OUTLINE := Color8(14, 40, 32)
const PINE_DARK := Color8(24, 64, 48)
const PINE := Color8(36, 88, 60)
const PINE_LIGHT := Color8(60, 118, 76)
const SNOW := Color8(238, 243, 247)
const SNOW_SHADE := Color8(198, 212, 224)
const BUSH_OUTLINE := Color8(28, 60, 30)
const BUSH_DARK := Color8(44, 94, 44)
const BUSH := Color8(66, 124, 54)
const BUSH_LIGHT := Color8(98, 154, 70)
const BERRIES: Array[Color] = [Color8(206, 42, 66), Color8(96, 64, 168)]
const BERRY_SHINE := Color8(255, 214, 222)
const SPROUT_GREEN := Color8(132, 176, 78)
const WHEAT_GREEN := Color8(122, 164, 70)
const WHEAT_GREEN_DARK := Color8(88, 130, 54)
const WHEAT_GOLD := Color8(226, 188, 86)
const WHEAT_GOLD_DARK := Color8(178, 138, 58)
const WHEAT_HEAD := Color8(244, 212, 116)
const STUBBLE := Color8(190, 168, 114)
const STUBBLE_DARK := Color8(148, 126, 84)
const BEAN_LEAF := Color8(80, 142, 64)
const BEAN_LEAF_LIGHT := Color8(112, 170, 80)
const BEAN_LEAF_DARK := Color8(52, 104, 46)
const BEAN_POD := Color8(186, 160, 88)
const DRY_LEAF := Color8(150, 132, 78)
const VEG_LEAF := Color8(72, 150, 66)
const VEG_LEAF_LIGHT := Color8(110, 180, 86)
const VEG_LEAF_DARK := Color8(46, 110, 48)
const ROOT := Color8(236, 130, 42)
const ROOT_DARK := Color8(188, 92, 30)
const STEM := Color(0.16, 0.34, 0.14, 0.55)
const DRY_GRASS := Color8(203, 192, 104)
const PETALS: Array[Color] = [
	Color8(226, 70, 62), Color8(248, 214, 76), Color8(248, 245, 234), Color8(168, 114, 218), Color8(242, 142, 182),
]
const STEPS_4: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
const TENT_HIDE := Color8(190, 154, 106)
const TENT_SHADE := Color8(152, 116, 76)
const TENT_DARK := Color8(100, 74, 48)
const POLE := Color8(84, 60, 38)
const STONE := Color8(128, 124, 116)
const STONE_LIGHT := Color8(164, 160, 150)
const STONE_DARK := Color8(94, 90, 84)
const BANNER := Color8(178, 40, 36)
const BANNER_SHADE := Color8(128, 26, 26)
const TIMBER := Color8(112, 78, 46)
const TIMBER_DARK := Color8(76, 52, 32)
const PLASTER := Color8(214, 196, 160)
const PLASTER_SHADE := Color8(172, 154, 120)
const TILE_ROOF := Color8(164, 74, 48)
const TILE_ROOF_SHADE := Color8(124, 52, 36)
const TILE_ROOF_DARK := Color8(92, 38, 28)
const EMBER := Color8(150, 40, 20)
const FLAME: Array[Color] = [Color8(224, 82, 28), Color8(248, 156, 40), Color8(255, 222, 108)]
const THATCH := Color8(204, 170, 96)
const THATCH_SHADE := Color8(162, 128, 66)
const THATCH_DARK := Color8(118, 90, 48)
const DAUB := Color8(178, 140, 100)
## Ore in the rock: green copper stains, dark tin stone with bright glints, rust-red iron,
## gold gleaming yellow, and pale grey silver shining white.
const ORE_COPPER := Color8(62, 138, 112)
const ORE_COPPER_LIGHT := Color8(110, 186, 150)
const ORE_TIN := Color8(58, 56, 60)
const ORE_TIN_LIGHT := Color8(214, 214, 222)
const ORE_IRON := Color8(146, 70, 38)
const ORE_IRON_LIGHT := Color8(196, 110, 56)
const ORE_GOLD := Color8(196, 156, 58)
const ORE_GOLD_LIGHT := Color8(255, 222, 96)
const ORE_SILVER := Color8(136, 156, 194)
const ORE_SILVER_LIGHT := Color8(250, 252, 255)
const DAUB_SHADE := Color8(140, 106, 74)
const FISH := Color8(196, 166, 134)
const MEAT := Color8(150, 62, 48)
const DITCH_WATER := Color8(74, 134, 172)
const DITCH_WATER_DARK := Color8(52, 104, 144)
const WELL_WATER := Color8(28, 44, 58)
const CHAR := Color8(46, 38, 34)
const TURF := Color8(104, 112, 62)
const TURF_DARK := Color8(74, 80, 46)
const TURF_EARTH := Color8(96, 72, 48)
const SMOKE := Color8(196, 196, 190)
const HAY := Color8(212, 184, 96)
const SAIL := Color8(226, 214, 186)
const FOAM := Color8(236, 244, 248)
const OCHRE_PAINT := Color8(178, 64, 40)
const DECK := Color8(150, 120, 84)
const DECK_LIGHT := Color8(178, 150, 110)
const DECK_GAP := Color8(96, 72, 48)
const BARREL := Color8(132, 86, 48)
const BARREL_DARK := Color8(98, 62, 36)
const BARREL_BAND := Color8(64, 58, 56)
const CRATE := Color8(176, 142, 94)
const CRATE_LIGHT := Color8(204, 172, 122)
## Building styles (docs/humans-plan.md, Phase 8k; BuildingStyles, Cultures.STYLES). Every
## building of the sheets is drawn in the colours of the first style (thatch and timber:
## thatch, daub and plaster, red tiles and grey stone: STYLE_FROM, in groups of roof, walls,
## plaster, timber, tiles, stone and hides), and recoloured for each people's style in its
## region (_restyle, _palette).
## - On the grassland (STYLE_TO): turf and tar (green turf roofs, tarred timber, slate and
##   dark stone), whitewash and terracotta (white walls, red clay roofs, pale limestone),
##   and ochre and reed (ochre mud walls, pale reed roofs, sandstone).
## - In the desert and the mountains (REGION_MATERIALS): each style's material for each of
##   the seven groups, its shades worked out from it (_materials).
## STYLE_KEPT's colours keep theirs, in any style.
const STYLE_FROM: Array[Color] = [
	Color8(204, 170, 96), Color8(162, 128, 66), Color8(118, 90, 48),  # Thatch.
	Color8(178, 140, 100), Color8(140, 106, 74), Color8(214, 196, 160), Color8(172, 154, 120),  # Daub, plaster.
	Color8(112, 78, 46), Color8(76, 52, 32), Color8(104, 72, 44), Color8(138, 98, 60), Color8(70, 48, 30),  # Timber.
	Color8(164, 74, 48), Color8(124, 52, 36), Color8(92, 38, 28),  # Tiles.
	Color8(128, 124, 116), Color8(164, 160, 150), Color8(94, 90, 84),  # Stone.
	Color8(190, 154, 106), Color8(152, 116, 76), Color8(100, 74, 48),  # Hides.
]
const STYLE_TO := [
	[],
	[
		Color8(112, 128, 64), Color8(84, 98, 48), Color8(60, 72, 36),
		Color8(110, 84, 58), Color8(84, 62, 42), Color8(98, 72, 50), Color8(74, 54, 38),
		Color8(70, 50, 34), Color8(46, 32, 22), Color8(66, 48, 32), Color8(88, 64, 42), Color8(44, 32, 22),
		Color8(84, 90, 100), Color8(64, 70, 80), Color8(46, 50, 58),
		Color8(108, 108, 112), Color8(140, 140, 146), Color8(78, 78, 84),
		Color8(150, 126, 96), Color8(118, 96, 70), Color8(80, 64, 46),
	],
	[
		Color8(206, 108, 64), Color8(166, 82, 48), Color8(124, 60, 36),
		Color8(234, 228, 212), Color8(198, 192, 176), Color8(240, 234, 220), Color8(206, 200, 186),
		Color8(128, 92, 58), Color8(90, 64, 40), Color8(122, 88, 56), Color8(156, 114, 74), Color8(86, 62, 40),
		Color8(214, 120, 72), Color8(172, 92, 56), Color8(132, 68, 42),
		Color8(206, 196, 170), Color8(230, 222, 200), Color8(166, 156, 132),
		Color8(226, 214, 186), Color8(190, 176, 150), Color8(140, 126, 100),
	],
	[
		Color8(222, 204, 150), Color8(184, 164, 110), Color8(140, 120, 78),
		Color8(192, 134, 82), Color8(156, 104, 62), Color8(206, 160, 108), Color8(170, 128, 84),
		Color8(118, 84, 50), Color8(82, 58, 36), Color8(112, 80, 48), Color8(146, 104, 64), Color8(78, 56, 34),
		Color8(170, 110, 64), Color8(136, 86, 50), Color8(102, 64, 38),
		Color8(196, 164, 120), Color8(220, 190, 146), Color8(160, 128, 90),
		Color8(204, 150, 92), Color8(166, 116, 68), Color8(116, 80, 46),
	],
]
## The materials of each people's style (Cultures.STYLE_NAMES, in order) in the desert and in
## the mountains (by BuildingStyles.Region, the grassland's being STYLE_TO): roof, walls,
## plaster, timber, tiles, stone and hides.
const REGION_MATERIALS := {
	BuildingStyles.Region.DESERT: [
		# Mud and palm: sun-dried mud, palm beams, mud tiles, sandy stone, dark goat hair.
		[Color8(186, 152, 108), Color8(196, 160, 116), Color8(212, 184, 140), Color8(118, 86, 54),
				Color8(176, 118, 76), Color8(196, 176, 138), Color8(92, 74, 62)],
		# Dark mud and tar.
		[Color8(146, 112, 82), Color8(156, 118, 86), Color8(170, 136, 104), Color8(70, 52, 36),
				Color8(128, 90, 64), Color8(152, 140, 122), Color8(62, 54, 50)],
		# Whitewash and terracotta: white walls and roofs, red clay domes.
		[Color8(228, 222, 206), Color8(236, 230, 214), Color8(242, 236, 222), Color8(128, 92, 60),
				Color8(206, 108, 64), Color8(222, 214, 194), Color8(222, 208, 178)],
		# Ochre and reed: ochre mud under reed mats.
		[Color8(214, 190, 130), Color8(206, 148, 92), Color8(216, 166, 112), Color8(118, 84, 50),
				Color8(182, 118, 68), Color8(206, 172, 126), Color8(186, 134, 82)],
	],
	BuildingStyles.Region.ALPINE: [
		# Shingle and larch: wooden shingles, pale plaster, grey stone.
		[Color8(128, 96, 66), Color8(190, 170, 136), Color8(216, 202, 172), Color8(108, 74, 46),
				Color8(110, 84, 60), Color8(150, 148, 140), Color8(176, 142, 100)],
		# Turf and tar: turf roofs on tarred timber, slate, dark stone.
		[Color8(98, 116, 60), Color8(90, 66, 46), Color8(96, 72, 50), Color8(56, 40, 28),
				Color8(72, 78, 90), Color8(104, 104, 110), Color8(140, 116, 88)],
		# Whitewash and slate.
		[Color8(88, 94, 106), Color8(232, 228, 216), Color8(238, 234, 222), Color8(84, 60, 40),
				Color8(84, 90, 102), Color8(200, 196, 186), Color8(214, 204, 180)],
		# Ochre and shingle.
		[Color8(150, 110, 70), Color8(198, 154, 104), Color8(206, 164, 112), Color8(112, 80, 48),
				Color8(140, 96, 60), Color8(188, 162, 126), Color8(190, 140, 88)],
	],
}
const STYLE_KEPT: Array[Color] = [
	Color8(212, 184, 96), Color8(178, 64, 40), Color8(244, 196, 92), Color8(46, 38, 34), Color8(150, 40, 20),
	Color8(222, 186, 70), Color8(76, 132, 56), Color8(236, 226, 196), Color8(150, 96, 52), Color8(178, 40, 36),
	Color8(128, 26, 26),
]

## An inn's lit windows, and the marks painted on its sign.
const INN_GLOW := Color8(244, 196, 92)
const INN_SIGN_TANKARD := Color8(222, 186, 70)
const INN_SIGN_BUSH := Color8(76, 132, 56)
const INN_SIGN_STAR := Color8(236, 226, 196)
const INN_SIGN_BARREL := Color8(150, 96, 52)


@warning_ignore("integer_division")
func _initialize() -> void:
	var sheet := Image.create_empty(CELL.x * VARIANTS * 2, CELL.y * ROWS.size(), false, Image.FORMAT_RGBA8)
	for row in ROWS.size():
		for variant in VARIANTS:
			var base := Image.create_empty(CELL.x, CELL.y, false, Image.FORMAT_RGBA8)
			var layer := Image.create_empty(CELL.x, CELL.y, false, Image.FORMAT_RGBA8)
			# The stages of a crop, and bushes with and without berries, share their random
			# numbers, so the plants stand in the same places from sprout to stubble.
			var rng := RandomNumberGenerator.new()
			rng.seed = hash([_kind(ROWS[row]).trim_suffix("_ripe"), variant])
			_draw(ROWS[row], variant, base, layer, rng)
			sheet.blit_rect(base, Rect2i(Vector2i.ZERO, CELL), Vector2i(variant * CELL.x, row * CELL.y))
			sheet.blit_rect(layer, Rect2i(Vector2i.ZERO, CELL), Vector2i((VARIANTS + variant) * CELL.x, row * CELL.y))
	DirAccess.make_dir_recursive_absolute(OUTPUT.get_base_dir())
	var error := sheet.save_png(OUTPUT)
	print("Drew %d sprite rows into %s: %s" % [ROWS.size(), OUTPUT, error_string(error)])
	for region in BuildingStyles.Region.size():
		error = maxi(error, _draw_buildings(region))
	quit(0 if error == OK else 1)


## Draws a region's building sheet (BuildingStyles.SHEETS): for each of KINDS, a row; for
## each people's style, two columns, two variants of it.
@warning_ignore("integer_division")
func _draw_buildings(region: int) -> Error:
	var kinds := BuildingStyles.KIND_LABELS
	var columns := Cultures.STYLES * BuildingStyles.VARIANTS
	var sheet := Image.create_empty(CELL.x * columns, CELL.y * kinds.size(), false, Image.FORMAT_RGBA8)
	for row in kinds.size():
		for column in columns:
			var style := column / BuildingStyles.VARIANTS
			# Each style's two variants are two of the four drawn: the first two for the first
			# and third styles, the last two for the second and fourth.
			var variant := column % BuildingStyles.VARIANTS + (style % 2) * 2
			var base := Image.create_empty(CELL.x, CELL.y, false, Image.FORMAT_RGBA8)
			var rng := RandomNumberGenerator.new()
			rng.seed = hash([kinds[row], region, variant])
			_draw_building(kinds[row], region, variant, base, rng)
			_restyle(base, region, style)
			sheet.blit_rect(base, Rect2i(Vector2i.ZERO, CELL), Vector2i(column * CELL.x, row * CELL.y))
	var path: String = BuildingStyles.SHEETS[region]
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var error := sheet.save_png(path)
	print("Drew %d buildings, %d ways each, into %s: %s" % [kinds.size(), columns, path, error_string(error)])
	return error


## A building of a region, in the colours of the first style (thatch and timber).
func _draw_building(label: String, region: int, variant: int, base: Image, rng: RandomNumberGenerator) -> void:
	match region:
		BuildingStyles.Region.DESERT:
			match label:
				"tent":
					_desert_tent(base, rng, variant)
				"hut":
					_desert_hut(base, rng, variant)
				"house":
					_desert_house(base, rng, variant)
				"stone_house":
					_desert_stone_house(base, rng, variant)
				"temple":
					_desert_temple(base, rng, variant)
				"stone_temple":
					_desert_stone_temple(base, rng, variant)
				"inn":
					_desert_inn(base, rng, variant)
				"barn":
					_desert_barn(base, rng, variant)
		BuildingStyles.Region.ALPINE:
			match label:
				"tent":
					_tent(base, rng, variant)  # Hides on poles, as on the grassland.
				"hut":
					_alpine_hut(base, rng, variant)
				"house":
					_alpine_house(base, rng, variant)
				"stone_house":
					_alpine_stone_house(base, rng, variant)
				"temple":
					_alpine_temple(base, rng, variant)
				"stone_temple":
					_alpine_stone_temple(base, rng, variant)
				"inn":
					_alpine_inn(base, rng, variant)
				"barn":
					_alpine_barn(base, rng, variant)
		_:
			match label:
				"tent":
					_tent(base, rng, variant)
				"hut":
					_hut(base, rng, variant)
				"house":
					_house(base, rng, variant)
				"stone_house":
					_stone_house(base, rng, variant)
				"temple":
					_temple(base, rng, variant)
				"stone_temple":
					_stone_temple(base, rng, variant)
				"inn":
					_inn(base, rng, variant)
				"barn":
					_barn(base, rng, variant)


## Recolours a building of a region, drawn in the first style's colours, into `style`'s for
## the region (_palette): each pixel near one of STYLE_FROM's colours (but none of
## STYLE_KEPT) takes the palette's instead, as much lighter or darker.
func _restyle(base: Image, region: int, style: int) -> void:
	var to := _palette(region, style)
	if to.is_empty():
		return
	for y in CELL.y:
		for x in CELL.x:
			var c := base.get_pixel(x, y)
			if c.a < 0.5 or STYLE_KEPT.any(func(kept: Color) -> bool: return kept.is_equal_approx(c)):
				continue  # Shadows, smoke, and what keeps its colour in any style.
			var best := -1
			var best_distance := 0.12
			for k in STYLE_FROM.size():
				var from: Color = STYLE_FROM[k]
				var distance := Vector3(c.r - from.r, c.g - from.g, c.b - from.b).length()
				if distance < best_distance:
					best_distance = distance
					best = k
			if best < 0:
				continue
			var from: Color = STYLE_FROM[best]
			var into: Color = to[best]
			var shade := (c.r + c.g + c.b) / maxf(from.r + from.g + from.b, 0.01)
			base.set_pixel(x, y, Color(clampf(into.r * shade, 0.0, 1.0), clampf(into.g * shade, 0.0, 1.0),
					clampf(into.b * shade, 0.0, 1.0), c.a))


## The colours a people's style (Cultures.STYLES) gives a region's buildings, one for each of
## STYLE_FROM's; empty for the grassland's first style, drawn in its own colours.
func _palette(region: int, style: int) -> Array:
	if region == BuildingStyles.Region.GRASSLAND:
		return STYLE_TO[style]
	return _materials(REGION_MATERIALS[region][style])


## A style's colours (in STYLE_FROM's order) from its seven materials: roof, walls, plaster,
## timber, tiles, stone and hides, each with its shades, as dark or light as the first
## style's are of its own.
func _materials(materials: Array) -> Array:
	var roof: Color = materials[0]
	var walls: Color = materials[1]
	var plaster: Color = materials[2]
	var timber: Color = materials[3]
	var tiles: Color = materials[4]
	var stone: Color = materials[5]
	var hides: Color = materials[6]
	return [roof, _shade(roof, 0.79), _shade(roof, 0.58), walls, _shade(walls, 0.79), plaster, _shade(plaster, 0.8),
			timber, _shade(timber, 0.68), _shade(timber, 0.93), _shade(timber, 1.23), _shade(timber, 0.63),
			tiles, _shade(tiles, 0.76), _shade(tiles, 0.56), stone, _shade(stone, 1.28), _shade(stone, 0.73),
			hides, _shade(hides, 0.8), _shade(hides, 0.53)]


static func _shade(color: Color, by: float) -> Color:
	return Color(clampf(color.r * by, 0.0, 1.0), clampf(color.g * by, 0.0, 1.0), clampf(color.b * by, 0.0, 1.0))


## A row's kind of sprite, without the size or stage number some rows end in.
static func _kind(row_name: String) -> String:
	return row_name.left(-2) if row_name.right(1).is_valid_int() else row_name


func _draw(row_name: String, variant: int, base: Image, layer: Image, rng: RandomNumberGenerator) -> void:
	var stage := row_name.right(1).to_int() if row_name.right(1).is_valid_int() else 0
	match _kind(row_name):
		"grass":
			_grass(base, rng, 11, false)
		"tall_grass":
			_grass(base, rng, 30, true)
		"flowers":
			_flowers(base, layer, rng)
		"trees":
			_forest(base, layer, rng, stage)
		"pines":
			_pine_forest(base, layer, rng, stage)
		"berry_bushes":
			_bushes(base, rng, false)
		"berry_bushes_ripe":
			_bushes(base, rng, true)
		"wild_wheat":
			_wheat(base, rng, stage, false)
		"farmed_wheat":
			_wheat(base, rng, stage, true)
		"wild_beans":
			_beans(base, rng, stage, false)
		"farmed_beans":
			_beans(base, rng, stage, true)
		"wild_vegetables":
			_vegetables(base, rng, stage, false)
		"farmed_vegetables":
			_vegetables(base, rng, stage, true)
		"farmland":
			_furrows(base, rng, true)
		"hills":
			_hills(base, rng, variant)
		"mountain":
			_mountain(base, rng, variant, false)
		"impassable_mountain":
			_mountain(base, rng, variant, true)
		"sand":
			_grains(base, rng, 0.08, 0.05, 0)
		"dirt":
			_grains(base, rng, 0.12, 0.05, 3)
		"gravel":
			_pebbles(base, rng)
		"shallow_water":
			_water(base, layer, row_name, variant, 3, 0.24)
		"deep_water":
			_water(base, layer, row_name, variant, 4, 0.17)
		"campfire":
			_campfire(base, variant)
		"drying_rack":
			_drying_rack(base, rng, variant)
		"storage_pit":
			_storage_pit(base, rng, variant)
		"building_site":
			_building_site(base, rng, variant)
		"garden_wheat":
			_garden(base, rng)
			_wheat(base, rng, stage, false)
		"garden_beans":
			_garden(base, rng)
			_beans(base, rng, stage, false)
		"garden_vegetables":
			_garden(base, rng)
			_vegetables(base, rng, stage, false)
		"ditch":
			_ditch(base, variant)
		"well":
			_well(base, rng, variant)
		"hut_damaged":
			_hut(base, rng, variant)
			# The roof has burned through and fallen in: a few charred rafters stick up.
			for y in range(0, 11):
				for x in CELL.x:
					_paint(base, x, y, Color(0, 0, 0, 0))
			_char(base, rng, 11, 17, 0.12)
			_line(base, Vector2i(5, 15), Vector2i(7, 7 + variant % 2), CHAR)
			_line(base, Vector2i(11, 15), Vector2i(9, 8), CHAR)
			_paint(base, 8, 12, EMBER)
		"drying_rack_damaged":
			_drying_rack(base, rng, variant)
			_char(base, rng, 0, CELL.y, 0.3)
		"storage_pit_damaged":
			_storage_pit(base, rng, variant)
			_char(base, rng, 12, CELL.y, 0.12)
		"well_damaged":
			_well(base, rng, variant)
			_line(base, Vector2i(4, 9), Vector2i(12, 9), Color(0, 0, 0, 0))  # The crossbar's gone.
			_line(base, Vector2i(8, 10), Vector2i(8, 15), Color(0, 0, 0, 0))
			_char(base, rng, 0, CELL.y, 0.1)
		"ruin":
			_ruin(base, rng, variant)
		"pen":
			_pen(base, rng, variant)
		"shrine":
			_shrine(base, rng, variant)
		"stones":
			_stones(base, rng, variant)
		"copper_ore":
			_ore(base, rng, ORE_COPPER, ORE_COPPER_LIGHT)
		"tin_ore":
			_ore(base, rng, ORE_TIN, ORE_TIN_LIGHT)
		"iron_ore":
			_ore(base, rng, ORE_IRON, ORE_IRON_LIGHT)
		"gold_ore":
			_ore(base, rng, ORE_GOLD, ORE_GOLD_LIGHT)
		"silver_ore":
			_ore(base, rng, ORE_SILVER, ORE_SILVER_LIGHT)
		"smelter":
			_smelter(base, rng, variant)
		"keep":
			_keep(base, rng, variant)
		"ram":
			_ram(base, rng, variant)
		"catapult":
			_catapult(base, rng, variant)
		"clamp":
			_clamp(base, variant)
		"watermill":
			_watermill(base, variant)
		"windmill":
			_windmill(base, variant)
		"dock":
			_dock(base, rng, variant)
		"slipway":
			_slipway(base, rng, variant)
		_:
			push_error("No drawing for sprite row " + row_name)


# --- Trees and bushes: they stand up out of their tile -----------------------------------

## A tile of leafy trees at a size from 0 (seedlings) to 3 (old trees).
func _forest(base: Image, leaves: Image, rng: RandomNumberGenerator, size: int) -> void:
	match size:
		0:
			for spot in _scatter(rng, rng.randi_range(4, 6), 3, Rect2i(3, 12, 10, 9)):
				_sapling(base, leaves, rng, spot)
		1:
			var feet := [Vector2i(rng.randi_range(4, 5), rng.randi_range(14, 15)),
					Vector2i(rng.randi_range(10, 11), rng.randi_range(14, 16)),
					Vector2i(rng.randi_range(6, 9), rng.randi_range(19, 21))]
			for foot: Vector2i in feet:
				_leafy_tree(base, leaves, rng, foot, rng.randf_range(2.3, 2.8), 2, false)
		2:
			var feet := [Vector2i(rng.randi_range(7, 9), rng.randi_range(13, 14)),
					Vector2i(rng.randi_range(4, 5), rng.randi_range(18, 19)),
					Vector2i(rng.randi_range(10, 11), rng.randi_range(19, 21))]
			var sizes := [rng.randf_range(3.8, 4.3), rng.randf_range(3.3, 3.7), rng.randf_range(3.3, 3.7)]
			for k in feet.size():
				_leafy_tree(base, leaves, rng, feet[k], sizes[k], 3, false)
		3:
			var feet := [Vector2i(rng.randi_range(5, 6), rng.randi_range(16, 17)),
					Vector2i(rng.randi_range(10, 11), rng.randi_range(19, 21))]
			_leafy_tree(base, leaves, rng, feet[0], rng.randf_range(4.6, 5.0), 3, true)
			_leafy_tree(base, leaves, rng, feet[1], rng.randf_range(4.0, 4.4), 3, true)


## One leafy tree: a trunk and branches on the base layer, and a round crown of leaves,
## lit from the upper left, on the seasonal layer.
func _leafy_tree(base: Image, leaves: Image, rng: RandomNumberGenerator, foot: Vector2i, radius: float,
		trunk: int, old: bool) -> void:
	var thick := radius >= 3.5
	_shadow(base, foot + Vector2i(1, 0), radius + 0.5, 1.4, 0.22)
	var top := foot.y - trunk
	var center := Vector2(foot.x + (1.0 if thick else 0.5), top - radius * 0.85 + 0.5)
	# The trunk runs up into the crown, and branches spread from it, bare in winter.
	for y in range(int(center.y), foot.y + 1):
		_paint(base, foot.x, y, TRUNK_LIGHT if thick else TRUNK)
		if thick:
			_paint(base, foot.x + 1, y, TRUNK_DARK)
	var reach := int(radius * 0.9)
	for side in [-1, 1]:
		var x := foot.x + (1 if side > 0 and thick else 0)
		var y := top
		for step in reach:
			x += side
			y -= 1 if step % 2 == 0 else 0
			_paint(base, x, y, TRUNK_DARK if side > 0 else TRUNK)
			if step == reach - 1:
				_paint(base, x, y - 1, TRUNK)
	_paint(base, foot.x, int(center.y) - int(radius * 0.6), TRUNK)
	# The crown: a big lobe and a few smaller ones round it.
	var lobes := [
		[center, radius],
		[center + Vector2(-radius * 0.5, radius * 0.35), radius * 0.72],
		[center + Vector2(radius * 0.5, radius * 0.4), radius * 0.72],
		[center + Vector2(rng.randf_range(-0.7, 0.7), -radius * 0.4), radius * 0.68],
	]
	var crown := {}
	for y in range(floori(center.y - radius * 1.6), ceili(center.y + radius * 1.6)):
		for x in range(floori(center.x - radius * 1.7), ceili(center.x + radius * 1.7)):
			var point := Vector2(x + 0.5, y + 0.5)
			for lobe: Array in lobes:
				if point.distance_to(lobe[0]) <= lobe[1]:
					crown[Vector2i(x, y)] = true
					break
	var shade := 0.86 if old else 1.0
	for pixel: Vector2i in crown:
		var offset := (Vector2(pixel) + Vector2(0.5, 0.5) - center) / radius
		var light := -(offset.x * 0.6 + offset.y * 0.8) + rng.randf_range(-0.35, 0.35)
		var color := LEAF_DARK
		if light > 0.8:
			color = LEAF_SHINE
		elif light > 0.2:
			color = LEAF_LIGHT
		elif light > -0.45:
			color = LEAF
		_paint(leaves, pixel.x, pixel.y, _dim(color, shade))
	_outline(leaves, crown, _dim(LEAF_OUTLINE, shade))


## A seedling: a little stem topped with a tuft of leaves.
func _sapling(base: Image, leaves: Image, rng: RandomNumberGenerator, foot: Vector2i) -> void:
	_paint(base, foot.x + 1, foot.y, Color(0, 0, 0, 0.2))
	var height := rng.randi_range(1, 2)
	for h in height:
		_paint(base, foot.x, foot.y - h, TRUNK)
	var top := foot.y - height
	_paint(leaves, foot.x - 1, top, LEAF_LIGHT)
	_paint(leaves, foot.x, top, LEAF)
	_paint(leaves, foot.x + 1, top, LEAF_DARK)
	_paint(leaves, foot.x, top - 1, LEAF_SHINE)
	if rng.randf() < 0.5:
		_paint(leaves, foot.x - 1, top - 1, LEAF_LIGHT)
	else:
		_paint(leaves, foot.x + 1, top - 1, LEAF)


## A tile of pines at a size from 0 (seedlings) to 3 (old trees). The seasonal layer is
## the snow that settles on them in winter.
func _pine_forest(base: Image, snow: Image, rng: RandomNumberGenerator, size: int) -> void:
	match size:
		0:
			for spot in _scatter(rng, rng.randi_range(4, 5), 3, Rect2i(3, 12, 10, 9)):
				_pine(base, snow, spot, rng.randi_range(3, 4), 0.8, false)
		1:
			for foot: Vector2i in [Vector2i(rng.randi_range(4, 5), rng.randi_range(15, 16)),
					Vector2i(rng.randi_range(10, 11), rng.randi_range(14, 16)),
					Vector2i(rng.randi_range(7, 8), rng.randi_range(20, 21))]:
				_pine(base, snow, foot, rng.randi_range(6, 7), 0.75, false)
		2:
			_pine(base, snow, Vector2i(rng.randi_range(7, 9), rng.randi_range(14, 15)), rng.randi_range(12, 13), 0.62, false)
			_pine(base, snow, Vector2i(rng.randi_range(3, 5), rng.randi_range(18, 19)), rng.randi_range(10, 11), 0.62, false)
			_pine(base, snow, Vector2i(rng.randi_range(11, 12), rng.randi_range(20, 21)), rng.randi_range(10, 11), 0.62, false)
		3:
			_pine(base, snow, Vector2i(rng.randi_range(5, 6), rng.randi_range(16, 17)), rng.randi_range(15, 16), 0.66, true)
			_pine(base, snow, Vector2i(rng.randi_range(11, 12), rng.randi_range(20, 21)), rng.randi_range(13, 14), 0.66, true)


## One pine: tiers of needles that widen towards the ground, lit from the left.
func _pine(base: Image, snow: Image, foot: Vector2i, height: int, spread: float, old: bool) -> void:
	_shadow(base, foot + Vector2i(1, 0), height * 0.3 + 1.0, 1.2, 0.22)
	_paint(base, foot.x, foot.y, TRUNK_DARK)
	_paint(base, foot.x, foot.y - 1, TRUNK)
	var tiers := 3 if height >= 10 else (2 if height >= 6 else 1)
	var tier_height := float(height) / tiers
	var body := {}
	var tops := {}
	for depth in height:
		var tier := int(depth / tier_height)
		var within := depth - tier * tier_height
		var half := floori(0.4 + (tier * 1.1 + within * 0.9) * spread)
		var y := foot.y - 2 - (height - 1 - depth)
		for x in range(foot.x - half, foot.x + half + 1):
			body[Vector2i(x, y)] = true
			if within < 1.0 or not body.has(Vector2i(x, y - 1)):
				tops[Vector2i(x, y)] = true
	var shade := 0.86 if old else 1.0
	for pixel: Vector2i in body:
		var color := PINE
		if pixel.x < foot.x:
			color = PINE_LIGHT
		elif pixel.x > foot.x:
			color = PINE_DARK
		if (pixel.x + pixel.y) % 3 == 0 and pixel.x != foot.x:
			color = color.darkened(0.12)
		_paint(base, pixel.x, pixel.y, _dim(color, shade))
	_outline(base, body, _dim(PINE_OUTLINE, shade))
	for pixel: Vector2i in tops:
		_paint(snow, pixel.x, pixel.y, SNOW if pixel.x <= foot.x else SNOW_SHADE)


## One or two round bushes, hung with red and blue berries when ripe.
func _bushes(base: Image, rng: RandomNumberGenerator, ripe: bool) -> void:
	var centers := [Vector2(rng.randf_range(5.0, 6.0), rng.randf_range(15.0, 16.0)),
			Vector2(rng.randf_range(10.5, 11.5), rng.randf_range(19.0, 20.0))]
	for center: Vector2 in centers:
		var rx := rng.randf_range(3.0, 3.6)
		var ry := rx * 0.8
		_shadow(base, Vector2i(center + Vector2(1.0, ry)), rx + 0.5, 1.2, 0.22)
		var bush := {}
		for y in range(floori(center.y - ry - 1.0), ceili(center.y + ry + 1.0)):
			for x in range(floori(center.x - rx - 1.0), ceili(center.x + rx + 1.0)):
				var offset := Vector2((x + 0.5 - center.x) / rx, (y + 0.5 - center.y) / ry)
				if offset.length() <= 1.0:
					bush[Vector2i(x, y)] = true
		for pixel: Vector2i in bush:
			var offset := Vector2((pixel.x + 0.5 - center.x) / rx, (pixel.y + 0.5 - center.y) / ry)
			var light := -(offset.x * 0.6 + offset.y * 0.8) + rng.randf_range(-0.3, 0.3)
			var color := BUSH_DARK
			if light > 0.5:
				color = BUSH_LIGHT
			elif light > -0.3:
				color = BUSH
			_paint(base, pixel.x, pixel.y, color)
		_outline(base, bush, BUSH_OUTLINE)
		if ripe:
			var inner := bush.keys().filter(func(p: Vector2i) -> bool:
				return bush.has(p + Vector2i.LEFT) and bush.has(p + Vector2i.RIGHT) and bush.has(p + Vector2i.DOWN))
			for k in mini(rng.randi_range(4, 6), inner.size()):
				var spot: Vector2i = inner[rng.randi_range(0, inner.size() - 1)]
				_paint(base, spot.x, spot.y, BERRIES[rng.randi_range(0, 1)])
				if rng.randf() < 0.4:
					_paint(base, spot.x, spot.y - 1, BERRY_SHINE)


# --- Ground plants: drawn inside their hexagon -------------------------------------------

## Grass blades: a darker pixel with a lighter one above. Tall grass has more, taller
## blades with dry tips.
func _grass(base: Image, rng: RandomNumberGenerator, blades: int, tall: bool) -> void:
	for spot in _scatter(rng, blades, 1, Rect2i(0, 9, 16, 14)):
		_paint(base, spot.x, spot.y, Color(0, 0, 0, 0.22))
		if tall:
			_paint(base, spot.x, spot.y - 1, Color(DRY_GRASS, 0.45))
			_paint(base, spot.x, spot.y - 2, Color(DRY_GRASS, 0.7))
		else:
			_paint(base, spot.x, spot.y - 1, Color(0, 0, 0, 0.1))


## A flower meadow: short grass, with flowers in several colours on the seasonal layer.
func _flowers(base: Image, petals: Image, rng: RandomNumberGenerator) -> void:
	_grass(base, rng, 9, false)
	for spot in _scatter(rng, rng.randi_range(7, 9), 1, Rect2i(1, 10, 14, 12)):
		var color := PETALS[rng.randi_range(0, PETALS.size() - 1)]
		_paint(base, spot.x, spot.y + 1, STEM)
		_paint(petals, spot.x, spot.y, color)
		if rng.randf() < 0.35:
			_paint(petals, spot.x + 1, spot.y, color.darkened(0.15))


## Wheat: stalks, green while growing and golden when ripe, then stubble. Farmed wheat
## grows thickly along the furrows.
func _wheat(base: Image, rng: RandomNumberGenerator, stage: int, farmed: bool) -> void:
	var spots := _furrows(base, rng, false) if farmed else _scatter(rng, 26, 2, Rect2i(0, 10, 16, 13))
	for spot in spots:
		# Farmed wheat stands in every other spot along the rows, staggered row to row, so
		# the furrows show between the stalks.
		@warning_ignore("integer_division")
		if farmed and (spot.x + (spot.y - HEADROOM) / 4) % 2 == 1:
			continue
		var tall := rng.randf() < 0.5
		match stage:
			SPROUT:
				if rng.randf() < 0.6:
					_paint(base, spot.x, spot.y, SPROUT_GREEN)
			GREEN:
				_paint(base, spot.x, spot.y, WHEAT_GREEN_DARK)
				_paint(base, spot.x, spot.y - 1, WHEAT_GREEN)
				if tall:
					_paint(base, spot.x, spot.y - 2, SPROUT_GREEN)
			RIPE:
				_paint(base, spot.x, spot.y, WHEAT_GOLD_DARK)
				_paint(base, spot.x, spot.y - 1, WHEAT_GOLD)
				_paint(base, spot.x, spot.y - (2 if tall else 1), WHEAT_HEAD)
			OVER:
				if rng.randf() < 0.55:
					_paint(base, spot.x, spot.y, STUBBLE if rng.randf() < 0.6 else STUBBLE_DARK)


## Beans: leafy clumps, with pods when ripe, then a few dry leaves. Farmed beans grow in
## rows along the furrows.
func _beans(base: Image, rng: RandomNumberGenerator, stage: int, farmed: bool) -> void:
	var spots := _furrows(base, rng, false) if farmed else _scatter(rng, 8, 3, Rect2i(1, 10, 14, 12))
	var step := 0
	for spot in spots:
		step += 1
		if farmed and step % 3 != 0:
			continue
		match stage:
			SPROUT:
				_paint(base, spot.x, spot.y, SPROUT_GREEN)
				_paint(base, spot.x + 1, spot.y - 1, BEAN_LEAF)
			GREEN, RIPE:
				_paint(base, spot.x, spot.y - 1, BEAN_LEAF_LIGHT)
				_paint(base, spot.x + 1, spot.y - 1, BEAN_LEAF)
				_paint(base, spot.x, spot.y, BEAN_LEAF)
				_paint(base, spot.x + 1, spot.y, BEAN_LEAF_DARK)
				_paint(base, spot.x - 1, spot.y, BEAN_LEAF_DARK if rng.randf() < 0.5 else BEAN_LEAF)
				if stage == RIPE:
					_paint(base, spot.x + (2 if rng.randf() < 0.5 else -1), spot.y, BEAN_POD)
					_paint(base, spot.x, spot.y + 1, BEAN_POD.darkened(0.2))
			OVER:
				if rng.randf() < 0.6:
					_paint(base, spot.x, spot.y, DRY_LEAF)
					_paint(base, spot.x + 1, spot.y, DRY_LEAF.darkened(0.2))


## Vegetables: leafy rosettes, showing their orange roots when ripe, then dug-over soil.
## Farmed vegetables grow in a neat grid along the furrows.
func _vegetables(base: Image, rng: RandomNumberGenerator, stage: int, farmed: bool) -> void:
	var spots := _furrows(base, rng, false) if farmed else _scatter(rng, 6, 3, Rect2i(1, 10, 14, 12))
	var step := 0
	for spot in spots:
		step += 1
		if farmed and (step + spot.y) % 4 != 0:
			continue
		match stage:
			SPROUT:
				_paint(base, spot.x, spot.y, SPROUT_GREEN)
				_paint(base, spot.x + 1, spot.y, VEG_LEAF)
			GREEN, RIPE:
				_paint(base, spot.x, spot.y - 1, VEG_LEAF_LIGHT)
				_paint(base, spot.x - 1, spot.y, VEG_LEAF)
				_paint(base, spot.x + 1, spot.y, VEG_LEAF_DARK)
				_paint(base, spot.x, spot.y + 1, VEG_LEAF_DARK)
				_paint(base, spot.x, spot.y, ROOT if stage == RIPE else VEG_LEAF)
				if stage == RIPE:
					_paint(base, spot.x + 1, spot.y + 1, ROOT_DARK)
			OVER:
				_paint(base, spot.x, spot.y, Color(0, 0, 0, 0.25))
				_paint(base, spot.x + 1, spot.y, Color(0, 0, 0, 0.15))


## Tilled soil: a furrow every fourth row, with clods. Returns the spots along the ridges
## between the furrows, where crops grow.
func _furrows(base: Image, rng: RandomNumberGenerator, clods: bool) -> Array[Vector2i]:
	var ridges: Array[Vector2i] = []
	for y in range(HEADROOM, CELL.y):
		for x in CELL.x:
			if not _in_hex(x, y):
				continue
			var row := (y - HEADROOM) % 4
			if row == 3:
				_paint(base, x, y, Color(0, 0, 0, 0.2))
			elif row == 2:
				_paint(base, x, y, Color(1, 1, 1, 0.06))
			elif row == 1 and _in_hex(x, y - 1):
				ridges.append(Vector2i(x, y))
			if clods and row != 3 and rng.randf() < 0.05:
				_paint(base, x, y, Color(0, 0, 0, 0.14) if rng.randf() < 0.6 else Color(1, 1, 1, 0.1))
	return ridges


# --- Ground: hills, peaks, soil and water --------------------------------------------------

## A rounded hill, or two, lit from the left.
func _hills(base: Image, rng: RandomNumberGenerator, variant: int) -> void:
	var mounds := [[rng.randf_range(7.0, 9.0), rng.randf_range(6.5, 7.5), rng.randf_range(6.0, 7.0)]]
	if variant >= 2:
		mounds = [[rng.randf_range(4.5, 5.5), 4.5, rng.randf_range(4.5, 5.0)],
				[rng.randf_range(10.5, 11.5), 4.5, rng.randf_range(5.5, 6.5)]]
	for mound: Array in mounds:
		var middle: float = mound[0]
		var half_width: float = mound[1]
		var height: float = mound[2]
		for x in CELL.x:
			var t := (x + 0.5 - middle) / half_width
			if absf(t) >= 1.0:
				continue
			var crest := HEADROOM + 13.0 - height * cos(t * PI / 2.0)
			for y in range(HEADROOM, CELL.y):
				if not _in_hex(x, y) or y + 0.5 < crest:
					continue
				if y + 0.5 < crest + 1.0:
					_paint(base, x, y, Color(1, 1, 1, 0.2))
				elif x + 0.5 < middle:
					_paint(base, x, y, Color(1, 1, 1, 0.07))
				else:
					_paint(base, x, y, Color(0, 0, 0, 0.13))


## A mountain peak, lit from the left. Impassable peaks are taller, with snow caps.
func _mountain(base: Image, rng: RandomNumberGenerator, variant: int, impassable: bool) -> void:
	var apex := Vector2(8.0 + [0.0, -1.0, 1.0, 0.0][variant], HEADROOM + (1.0 if impassable else 3.0))
	var foot := HEADROOM + 12.5
	var half_width := 7.5 if impassable else 6.5
	if variant == 3 and not impassable:
		_peak(base, rng, Vector2(4.5, HEADROOM + 6.0), foot, 4.0, false)
	_peak(base, rng, apex, foot, half_width, impassable)


func _peak(base: Image, rng: RandomNumberGenerator, apex: Vector2, foot: float, half_width: float, snowy: bool) -> void:
	for y in range(HEADROOM, CELL.y):
		var t := (y + 0.5 - apex.y) / (foot - apex.y)
		if t < 0.0 or t > 1.0:
			continue
		var reach := half_width * t
		for x in CELL.x:
			var dx := x + 0.5 - apex.x
			if absf(dx) > reach or not _in_hex(x, y):
				continue
			var lit := dx < 0.0
			var edge := absf(dx) > reach - 1.0
			var color := Color(1, 1, 1, 0.18) if lit else Color(0, 0, 0, 0.26)
			if snowy:
				if t < 0.45:
					color = SNOW if lit else SNOW_SHADE
				else:
					color = Color(1, 1, 1, 0.1) if lit else Color(0, 0, 0, 0.34)
			elif rng.randf() < 0.08:
				color = Color(0, 0, 0, 0.32) if lit else Color(0, 0, 0, 0.4)
			if edge and not (snowy and t < 0.45):
				color = Color(0, 0, 0, 0.36)
			_paint(base, x, y, color)


## Sand and dirt: grains a shade darker or lighter than the ground, and on dirt the odd
## pebble.
func _grains(base: Image, rng: RandomNumberGenerator, dark_share: float, light_share: float, pebbles: int) -> void:
	for y in range(HEADROOM, CELL.y):
		for x in CELL.x:
			if not _in_hex(x, y):
				continue
			var roll := rng.randf()
			if roll < dark_share:
				_paint(base, x, y, Color(0, 0, 0, 0.14))
			elif roll < dark_share + light_share:
				_paint(base, x, y, Color(1, 1, 1, 0.1))
	for spot in _scatter(rng, pebbles, 1, Rect2i(1, 10, 14, 12)):
		_paint(base, spot.x, spot.y, Color(1, 1, 1, 0.16))
		_paint(base, spot.x, spot.y + 1, Color(0, 0, 0, 0.26))


## Gravel: pebbles, each a light pixel with its shadow below it.
func _pebbles(base: Image, rng: RandomNumberGenerator) -> void:
	for y in range(HEADROOM, CELL.y - 1):
		for x in CELL.x:
			if _in_hex(x, y) and _in_hex(x, y + 1) and rng.randf() < 0.14 and base.get_pixel(x, y).a == 0.0:
				_paint(base, x, y, Color(1, 1, 1, 0.2))
				_paint(base, x, y + 1, Color(0, 0, 0, 0.28))


## Water: a couple of short ripples that shimmer. Each row holds two sets of ripples,
## with four animation frames each: frame `frame` of the first set goes in `first_set`
## (columns 0-3), and of the second in `second_set` (columns 4-7).
func _water(first_set: Image, second_set: Image, row_name: String, frame: int, length: int, strength: float) -> void:
	var brightness: float = [0.2, 0.55, 1.0, 0.55][frame]
	for k in 2:
		# The ripples stay in the same places in every frame of a set.
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([row_name, k])
		var image := first_set if k == 0 else second_set
		for ripple in 2:
			for attempt in 50:
				var start := Vector2i(rng.randi_range(1, 14 - length), rng.randi_range(HEADROOM + 2, CELL.y - 3))
				if _in_hex(start.x, start.y) and _in_hex(start.x + length - 1, start.y) \
						and image.get_pixel(start.x, start.y).a == 0.0:
					for step in length:
						# A ripple is brightest in its middle.
						var edge := 0.6 if step == 0 or step == length - 1 else 1.0
						_paint(image, start.x + step, start.y, Color(1, 1, 1, strength * brightness * edge))
					break


# --- Camps: they stand up out of their tiles ----------------------------------------------------

## A shelter of hides: a pointed tent with its poles poking out of the top (variants 0 and
## 1), a round hide hut (2), or a lean-to of hides on poles (3).
func _tent(base: Image, rng: RandomNumberGenerator, variant: int) -> void:
	var shade := 0.92 if variant == 1 else 1.0
	match variant:
		0, 1:
			var apex := Vector2i(8, 6)
			_shadow(base, Vector2i(9, 20), 6.0, 1.6, 0.25)
			for y in range(apex.y, 20):
				var half := (y - apex.y) * 0.42
				for x in range(roundi(apex.x - half), roundi(apex.x + half) + 1):
					var lit := x < apex.x - half * 0.2
					_paint(base, x, y, _dim(TENT_HIDE if lit else TENT_SHADE, shade))
			for y in range(apex.y + 3, 20, 4):
				var half := (y - apex.y) * 0.42
				_paint(base, roundi(apex.x - half * 0.5), y, _dim(TENT_DARK, shade))  # Seams.
			# The door, and the poles crossing at the top.
			for y in range(15, 20):
				_paint(base, 9, y, TENT_DARK)
				if y > 16:
					_paint(base, 10, y, TENT_DARK)
			_paint(base, apex.x - 1, apex.y - 2, POLE)
			_paint(base, apex.x, apex.y - 1, POLE)
			_paint(base, apex.x + 1, apex.y - 2, POLE)
			_paint(base, apex.x + 2, apex.y - 3, POLE)
		2:
			_shadow(base, Vector2i(9, 20), 6.5, 1.6, 0.25)
			var center := Vector2(8.0, 19.5)
			for y in range(11, 20):
				for x in range(1, 16):
					var offset := Vector2((x + 0.5 - center.x) / 6.5, (y + 0.5 - center.y) / 8.0)
					if offset.length() <= 1.0:
						_paint(base, x, y, TENT_HIDE if offset.x + offset.y * 0.5 < -0.2 else TENT_SHADE)
			for x in range(4, 13, 3):
				_paint(base, x, 13 + absi(x - 8) / 3, TENT_DARK)  # Lashings.
			for y in range(16, 20):
				_paint(base, 8, y, TENT_DARK)
				_paint(base, 9, y, TENT_DARK)
		3:
			_shadow(base, Vector2i(9, 20), 6.0, 1.6, 0.22)
			for y in range(9, 20):
				var reach := 3 + (y - 9)
				for x in range(3, mini(3 + reach, 14)):
					_paint(base, x, y, TENT_HIDE if (x + y) % 5 != 0 else TENT_SHADE)
			_line(base, Vector2i(3, 9), Vector2i(3, 19), POLE)
			_line(base, Vector2i(3, 9), Vector2i(14, 19), POLE)
			# A bundle of firewood beside it.
			for x in range(11, 15):
				_paint(base, x, 20, TRUNK)
			_paint(base, rng.randi_range(11, 14), 19, TRUNK_LIGHT)


## The camp's fire, flickering: a ring of stones, burning logs, and flames that change from
## frame to frame (`frame` 0 to 3).
func _campfire(base: Image, frame: int) -> void:
	_shadow(base, Vector2i(8, 19), 4.5, 1.4, 0.2)
	for spot: Vector2i in [Vector2i(5, 18), Vector2i(6, 20), Vector2i(8, 21), Vector2i(10, 20), Vector2i(11, 18),
			Vector2i(10, 17), Vector2i(6, 17)]:
		_paint(base, spot.x, spot.y, STONE)
		_paint(base, spot.x, spot.y - 1, STONE_LIGHT)
	_line(base, Vector2i(6, 19), Vector2i(10, 18), TRUNK)
	_line(base, Vector2i(6, 18), Vector2i(10, 19), TRUNK_DARK)
	_paint(base, 8, 19, EMBER)
	# Flames: a few tongues of fire, taller in some frames than others.
	var heights: Array = [[4, 6, 3], [5, 4, 5], [3, 6, 4], [5, 5, 3]][frame]
	for k in 3:
		var x := 7 + k
		for h in heights[k]:
			var y: int = 17 - h
			var color: Color = FLAME[0] if h < 2 else (FLAME[1] if h < heights[k] - 1 else FLAME[2])
			_paint(base, x + (1 if h > 2 and (frame + k) % 2 == 0 else 0), y, color)


## A round hut of wattle and daub under a thatched roof: four builds, a little bigger or
## smaller, with the door facing different ways.
func _hut(base: Image, rng: RandomNumberGenerator, variant: int) -> void:
	var half := 6 if variant % 2 == 0 else 5
	var foot := 20
	_shadow(base, Vector2i(9, foot), half + 1.5, 1.6, 0.25)
	# The wall: a short round drum.
	for y in range(foot - 4, foot + 1):
		for x in range(8 - half, 8 + half + 1):
			var lit := x < 8 - half / 2
			_paint(base, x, y, DAUB if lit else DAUB_SHADE)
	var door := 6 if variant < 2 else 10
	for y in range(foot - 3, foot + 1):
		_paint(base, door, y, TENT_DARK)
		_paint(base, door + 1, y, TENT_DARK)
	# The roof: a cone of thatch overhanging the wall, with a few darker straws.
	var apex := foot - 4 - (half + 4)
	for y in range(apex, foot - 3):
		var reach := (y - apex) * (half + 1.5) / float(foot - 4 - apex)
		for x in range(roundi(8 - reach), roundi(8 + reach) + 1):
			var color := THATCH if x < 8 - reach * 0.25 else THATCH_SHADE
			if rng.randf() < 0.12:
				color = THATCH_DARK
			_paint(base, x, y, color)
	_line(base, Vector2i(8 - half - 1, foot - 4), Vector2i(8 + half + 1, foot - 4), THATCH_DARK)
	_paint(base, 8, apex - 1, THATCH_DARK)


## A wooden rack hung with fish and strips of meat drying in the sun and smoke.
func _drying_rack(base: Image, rng: RandomNumberGenerator, variant: int) -> void:
	_shadow(base, Vector2i(8, 20), 6.0, 1.3, 0.2)
	var left := 3 + variant % 2
	var right := 13 - variant / 2
	_line(base, Vector2i(left, 10), Vector2i(left, 20), POLE)
	_line(base, Vector2i(right, 10), Vector2i(right, 20), POLE)
	_line(base, Vector2i(left - 1, 10), Vector2i(right + 1, 10), TRUNK)
	_line(base, Vector2i(left, 14), Vector2i(right, 14), TRUNK_DARK)
	for x in range(left + 1, right, 2):
		var color := FISH if rng.randf() < 0.55 else MEAT
		_paint(base, x, 11, color)
		_paint(base, x, 12, color)
		if rng.randf() < 0.6:
			_paint(base, x, 15, MEAT if color == FISH else FISH)
			_paint(base, x, 16, MEAT if color == FISH else FISH)


## A storage pit: a round hole lined with stones and covered over with hides and sticks.
func _storage_pit(base: Image, rng: RandomNumberGenerator, variant: int) -> void:
	var center := Vector2(8.0 + (variant % 2) * 0.5, 17.0)
	for y in range(13, 22):
		for x in range(2, 15):
			var offset := Vector2((x + 0.5 - center.x) / 5.5, (y + 0.5 - center.y) / 3.2)
			var d := offset.length()
			if d <= 1.0:
				_paint(base, x, y, TENT_SHADE if d < 0.75 else (STONE_LIGHT if rng.randf() < 0.5 else STONE))
	# The cover: a few sticks across it.
	_line(base, Vector2i(4, 16), Vector2i(12, 18), TRUNK_DARK)
	if variant >= 2:
		_line(base, Vector2i(5, 18), Vector2i(12, 15), TRUNK)


## A garden: dug earth inside a low wattle fence round the edge of the tile. Its plants
## (drawn after) grow in clumps, as wild ones do, not in rows.
func _garden(base: Image, rng: RandomNumberGenerator) -> void:
	for y in range(HEADROOM, CELL.y):
		for x in CELL.x:
			if not _in_hex(x, y):
				continue
			var edge := not (_in_hex(x - 1, y) and _in_hex(x + 1, y) and _in_hex(x, y - 1) and _in_hex(x, y + 1))
			if edge:
				_paint(base, x, y, POLE if (x + y) % 2 == 0 else TRUNK_LIGHT)
			elif rng.randf() < 0.3:
				_paint(base, x, y, Color(0, 0, 0, 0.14))


## An irrigation ditch: a channel of water between earth banks, running a different way
## across the tile in each variant.
func _ditch(base: Image, variant: int) -> void:
	var ways := [[Vector2i(0, 16), Vector2i(15, 16)], [Vector2i(3, 8), Vector2i(12, 23)],
			[Vector2i(12, 8), Vector2i(3, 23)], [Vector2i(0, 13), Vector2i(15, 19)]]
	var from: Vector2i = ways[variant][0]
	var to: Vector2i = ways[variant][1]
	var bank := Color(0, 0, 0, 0.28)
	_line(base, from + Vector2i(0, -2), to + Vector2i(0, -2), bank)
	_line(base, from + Vector2i(0, -1), to + Vector2i(0, -1), DITCH_WATER)
	_line(base, from, to, DITCH_WATER_DARK)
	_line(base, from + Vector2i(0, 1), to + Vector2i(0, 1), bank)


## A well: a ring of stones round dark water, with two posts and a crossbar to draw it up.
func _well(base: Image, rng: RandomNumberGenerator, variant: int) -> void:
	_shadow(base, Vector2i(9, 21), 5.0, 1.2, 0.2)
	var center := Vector2(8.0 + (variant % 2) * 0.5, 18.0)
	for y in range(14, 23):
		for x in range(2, 15):
			var offset := Vector2((x + 0.5 - center.x) / 4.5, (y + 0.5 - center.y) / 2.6)
			var d := offset.length()
			if d <= 1.0:
				_paint(base, x, y, WELL_WATER if d < 0.62 else (STONE_LIGHT if rng.randf() < 0.5 else STONE))
	_line(base, Vector2i(3, 18), Vector2i(3, 9), POLE)
	_line(base, Vector2i(13, 18), Vector2i(13, 9), POLE)
	_line(base, Vector2i(3, 9), Vector2i(13, 9), TRUNK)
	_line(base, Vector2i(8, 10), Vector2i(8, 14), TENT_HIDE)
	_paint(base, 8, 15, TRUNK_DARK)


## Burns what's drawn of a sprite between rows `from_y` and `to_y`: most of it blackened,
## a share `gaps` burned away, and a few embers still glowing.
func _char(base: Image, rng: RandomNumberGenerator, from_y: int, to_y: int, gaps: float) -> void:
	for y in range(from_y, to_y):
		for x in CELL.x:
			var color := base.get_pixel(x, y)
			if color.a < 0.5:
				continue
			var roll := rng.randf()
			if roll < gaps:
				base.set_pixel(x, y, Color(0, 0, 0, 0))
			elif roll < gaps + 0.5:
				base.set_pixel(x, y, CHAR.lerp(color, 0.25))
			elif roll > 0.985:
				base.set_pixel(x, y, EMBER)


## What's left of a building: a broken ring of daub wall round scorched ground, fallen
## poles, and stones.
func _ruin(base: Image, rng: RandomNumberGenerator, variant: int) -> void:
	var center := Vector2(8.0 + (variant % 2) * 0.5, 18.0)
	for y in range(11, 24):
		for x in range(1, 16):
			var d := Vector2((x + 0.5 - center.x) / 6.0, (y + 0.5 - center.y) / 3.8).length()
			if d <= 0.7 and rng.randf() < 0.55:
				_paint(base, x, y, Color(0, 0, 0, 0.32))  # Ash.
			elif d > 0.7 and d <= 1.0 and rng.randf() < 0.85:
				# The stump of the wall, higher on the far side, broken at the front.
				_paint(base, x, y, DAUB_SHADE if rng.randf() < 0.5 else DAUB)
				if y < center.y - 1.0 and rng.randf() < 0.7:
					_paint(base, x, y - 1, DAUB_SHADE)
	_line(base, Vector2i(3, 21 - variant % 2), Vector2i(11, 16 + variant % 3), POLE)
	if variant >= 2:
		_line(base, Vector2i(12, 21), Vector2i(6, 14), TRUNK_DARK)
	for k in 3:
		_paint(base, rng.randi_range(2, 13), rng.randi_range(14, 22), STONE_LIGHT if rng.randf() < 0.5 else STONE)


## A pen for a town's animals: a low fence of wattle woven between stakes round trodden
## earth, with a gap at the front for the gate, and straw or a trough inside. The animals
## themselves are drawn over it.
func _pen(base: Image, rng: RandomNumberGenerator, variant: int) -> void:
	var center := Vector2(8.0, 17.5)
	var radius := Vector2(6.5, 4.0)
	for y in range(12, 23):
		for x in range(1, 16):
			var d := Vector2((x + 0.5 - center.x) / radius.x, (y + 0.5 - center.y) / radius.y).length()
			if d < 0.9 and rng.randf() < 0.5:
				_paint(base, x, y, Color(0, 0, 0, 0.18))  # Trodden earth.
	if variant % 2 == 0:
		for k in 7:
			_paint(base, rng.randi_range(9, 12), rng.randi_range(15, 18), THATCH if rng.randf() < 0.6 else THATCH_SHADE)
	else:
		_line(base, Vector2i(5, 16), Vector2i(9, 16), TRUNK)
		_line(base, Vector2i(5, 17), Vector2i(9, 17), TRUNK_DARK)
		_paint(base, 6, 16, WELL_WATER)
		_paint(base, 7, 16, WELL_WATER)
	var gate := 6 + variant * 2 / 3
	var drawn := {}
	for k in 72:
		var angle := TAU * k / 72.0
		var at := Vector2i(roundi(center.x + cos(angle) * radius.x - 0.5), roundi(center.y + sin(angle) * radius.y - 0.5))
		if drawn.has(at) or (sin(angle) > 0.5 and absi(at.x - gate) <= 1):
			continue
		drawn[at] = true
		_paint(base, at.x, at.y, TRUNK)
		_paint(base, at.x, at.y - 1, POLE if (at.x + at.y) % 2 == 0 else TRUNK_LIGHT)
	# The stakes stand a little above the wattle.
	for k in 10:
		var angle := TAU * (k + 0.5) / 10.0
		var at := Vector2i(roundi(center.x + cos(angle) * radius.x - 0.5), roundi(center.y + sin(angle) * radius.y - 0.5))
		if not (sin(angle) > 0.5 and absi(at.x - gate) <= 1):
			_paint(base, at.x, at.y - 2, POLE)


## A shrine: a carved post, its spirit's face at the top, under a little thatched canopy on
## two poles, with offerings at its foot (a pot, flowers, a ring of pebbles).
func _shrine(base: Image, rng: RandomNumberGenerator, variant: int) -> void:
	_shadow(base, Vector2i(8, 21), 5.0, 1.3, 0.22)
	for k in 7:  # A ring of pebbles.
		var angle := TAU * k / 7.0
		_paint(base, roundi(8 + cos(angle) * 4.5), roundi(19.5 + sin(angle) * 2.0), STONE_LIGHT if k % 2 == 0 else STONE)
	# The post, carved in bands, with a face (or a beast's head) at the top.
	for y in range(8, 20):
		_paint(base, 7, y, TRUNK)
		_paint(base, 8, y, TRUNK_LIGHT if y % 3 != 0 else TRUNK_DARK)
	_paint(base, 7, 8, TRUNK_DARK)
	_paint(base, 8, 9, CHAR)  # An eye.
	_paint(base, 9, 10, OCHRE_PAINT if variant % 2 == 0 else TRUNK_LIGHT)
	_paint(base, 6, 12, OCHRE_PAINT)
	_paint(base, 9, 14, OCHRE_PAINT)
	# The canopy.
	_line(base, Vector2i(3, 9), Vector2i(3, 19), POLE)
	_line(base, Vector2i(13, 9), Vector2i(13, 19), POLE)
	for y in range(4, 9):
		var reach := 2 + (y - 4) * 1.4
		for x in range(roundi(8 - reach), roundi(8 + reach) + 1):
			_paint(base, x, y, THATCH if (x + y) % 4 != 0 else THATCH_SHADE)
	_line(base, Vector2i(2, 9), Vector2i(14, 9), THATCH_DARK)
	# Offerings: a pot, and flowers.
	_paint(base, 10, 19, DAUB)
	_paint(base, 11, 19, DAUB_SHADE)
	_paint(base, 10, 18, DAUB_SHADE)
	_paint(base, 5, 19, PETALS[variant % PETALS.size()])
	_paint(base, 6, 20, PETALS[(variant + 1) % PETALS.size()])


## A temple: a timber hall on footings of stone, under a tall thatched roof, its door posts
## painted, and a carved spirit on the ridge.
func _temple(base: Image, rng: RandomNumberGenerator, variant: int) -> void:
	_shadow(base, Vector2i(8, 21), 7.5, 1.6, 0.28)
	# Footings, then the walls of upright timbers.
	for x in range(1, 16):
		_paint(base, x, 21, STONE if x % 2 == 0 else STONE_LIGHT)
	for y in range(15, 21):
		for x in range(2, 15):
			_paint(base, x, y, TRUNK if x % 2 == 0 else TRUNK_LIGHT)
	# The door, its posts painted.
	for y in range(17, 21):
		_paint(base, 7, y, CHAR)
		_paint(base, 8, y, CHAR)
	_line(base, Vector2i(6, 16), Vector2i(6, 20), OCHRE_PAINT)
	_line(base, Vector2i(9, 16), Vector2i(9, 20), OCHRE_PAINT)
	# The roof: steep, coming down over the walls.
	for y in range(3, 16):
		var reach := (y - 3) * 0.62 + 0.5
		for x in range(roundi(8 - reach), roundi(8 + reach) + 1):
			var color := THATCH if x < 8 else THATCH_SHADE
			if rng.randf() < 0.1:
				color = THATCH_DARK
			_paint(base, x, y, color)
	_line(base, Vector2i(0, 15), Vector2i(15, 15), THATCH_DARK)
	# The spirit on the ridge: horns, a sun or a bird, by variant.
	match variant:
		0:
			_paint(base, 7, 1, TRUNK_DARK)
			_paint(base, 9, 1, TRUNK_DARK)
			_paint(base, 8, 2, TRUNK_DARK)
		1:
			_paint(base, 8, 1, OCHRE_PAINT)
			_paint(base, 7, 2, OCHRE_PAINT)
			_paint(base, 9, 2, OCHRE_PAINT)
		2:
			_line(base, Vector2i(6, 2), Vector2i(10, 2), TRUNK_DARK)
			_paint(base, 8, 1, TRUNK_DARK)
		_:
			_paint(base, 8, 2, TRUNK_DARK)
			_paint(base, 8, 1, TRUNK_DARK)


## Standing stones at a sacred place: a tall stone and lesser ones in an arc, lichened grey,
## each with its shadow. They stand in the open, on the grass.
func _stones(base: Image, rng: RandomNumberGenerator, variant: int) -> void:
	var stones := [[7, 6, 3], [2, 12, 2], [12, 11, 2], [5, 15, 2], [10, 15, 2]]
	if variant % 2 == 1:
		stones = [[7, 5, 3], [12, 10, 3], [2, 13, 2], [10, 15, 2]]
	for stone: Array in stones:
		var x: int = stone[0]
		var top: int = stone[1] + (variant / 2)
		var width: int = stone[2]
		_shadow(base, Vector2i(x + 1, 21), width + 1.5, 1.0, 0.2)
		for y in range(top, 21):
			for dx in width:
				var color := STONE_LIGHT if dx == 0 else STONE
				if rng.randf() < 0.12:
					color = Color8(132, 146, 104)  # Lichen.
				_paint(base, x + dx, y, color)
		_paint(base, x, top, STONE)  # A rounded top.


## An outcrop of ore: a few rocks lying on the ground, stained or flecked with the ore's
## colour (`color`, and `light` for its brightest flecks).
func _ore(base: Image, rng: RandomNumberGenerator, color: Color, light: Color) -> void:
	for spot in _scatter(rng, rng.randi_range(4, 6), 3, Rect2i(2, 11, 12, 10)):
		var width := rng.randi_range(2, 3)
		for dx in width:
			for dy in 2:
				var x := spot.x + dx
				var y := spot.y + dy
				if not _in_hex(x, y):
					continue
				var rock := STONE_LIGHT if dy == 0 else STONE
				if rng.randf() < 0.55:
					rock = color
				_paint(base, x, y, rock)
		_paint(base, spot.x + rng.randi_range(0, width - 1), spot.y, light)
		_paint(base, spot.x + width, spot.y + 1, Color(0, 0, 0, 0.25))  # A shadow on the right.


## A smelter: a squat furnace of clay, a dark mouth glowing with charcoal, smoke rising from
## its top, and a pile of charcoal beside it.
func _smelter(base: Image, rng: RandomNumberGenerator, variant: int) -> void:
	_shadow(base, Vector2i(9, 21), 5.0, 1.2, 0.22)
	for y in range(9, 22):
		var half := 2.0 + (y - 9) * 0.38
		for x in CELL.x:
			if absf(x + 0.5 - 8.0) <= half:
				_paint(base, x, y, DAUB if x + 0.5 < 8.0 else DAUB_SHADE)
	_line(base, Vector2i(7, 9), Vector2i(9, 9), CHAR)  # The flue.
	for y in range(17, 22):
		for x in range(7, 10):
			_paint(base, x, y, FLAME[1] if y >= 20 and x == 8 else (EMBER if y >= 19 else CHAR))
	_paint(base, 8, 7 - variant % 2, Color(0.85, 0.85, 0.85, 0.5))  # Smoke.
	_paint(base, 9, 5 - variant % 2, Color(0.85, 0.85, 0.85, 0.35))
	for x in range(12, 15):
		_paint(base, x, 21, CHAR)
		if rng.randf() < 0.6:
			_paint(base, x, 20, CHAR)


## A keep, the castle of a realm's capital: a square tower of dressed stone in courses, lit
## from the north-west, with battlements against the sky, arrow slits, an arched door, and a
## banner flying from its roof (blowing one way or the other, by variant).
@warning_ignore("integer_division")
func _keep(base: Image, rng: RandomNumberGenerator, variant: int) -> void:
	_shadow(base, Vector2i(9, 22), 7.5, 1.5, 0.3)
	var top := 6
	for y in range(top, 22):
		for x in range(2, 14):
			var color := STONE_LIGHT if x < 6 else (STONE if x < 11 else STONE_DARK)
			var course := (y - top) / 3
			if (y - top) % 3 == 2:
				color = color.darkened(0.2)  # Mortar between the courses.
			elif (x + course * 2) % 4 == 0:
				color = color.darkened(0.12)  # The joints, staggered.
			elif rng.randf() < 0.07:
				color = color.darkened(0.08)
			_paint(base, x, y, color)
	# The battlements: merlons two high, with gaps between, over a shadowed walkway.
	for x in range(2, 14):
		_paint(base, x, top, STONE_DARK if x >= 11 else STONE)
		if (x - 2) % 3 != 2:
			var face := STONE_LIGHT if x < 6 else (STONE if x < 11 else STONE_DARK)
			_paint(base, x, top - 1, face)
			_paint(base, x, top - 2, face)
	# Arrow slits.
	for slit: Vector2i in [Vector2i(4, 9), Vector2i(10, 9), Vector2i(7, 13)]:
		_paint(base, slit.x, slit.y, CHAR)
		_paint(base, slit.x, slit.y + 1, CHAR)
	# The door: dark timber under a rounded arch.
	for y in range(17, 22):
		for x in range(6, 10):
			if not (y == 17 and (x == 6 or x == 9)):
				_paint(base, x, y, TRUNK_DARK if x % 2 == 0 else TRUNK)
	_paint(base, 8, 19, CHAR)  # Its ring.
	# The banner, on a pole from the roof.
	_line(base, Vector2i(8, top - 3), Vector2i(8, 0), TRUNK_DARK)
	var flies := 1 if variant % 2 == 0 else -1
	for k in 3:
		var x := 8 + flies * (k + 1)
		var droop := 1 if variant >= 2 and k == 2 else 0
		_paint(base, x, droop, BANNER)
		_paint(base, x, 1 + droop, BANNER_SHADE if k == 2 else BANNER)


## A timber house of the Bronze Age: walls of daub between dark timber posts, under a steep
## gabled roof of thatch, with a door and a window, and smoke from the hearth (by variant).
@warning_ignore("integer_division")
func _house(base: Image, rng: RandomNumberGenerator, variant: int) -> void:
	var left := 2 + variant % 2
	var right := 13
	var foot := 21
	_shadow(base, Vector2i(9, foot), 7.0, 1.5, 0.25)
	for y in range(foot - 6, foot + 1):
		for x in range(left, right + 1):
			var post := x == left or x == right or (x - left) % 4 == 0
			_paint(base, x, y, TIMBER_DARK if post else (PLASTER if x < 8 else PLASTER_SHADE))
	_line(base, Vector2i(left, foot - 6), Vector2i(right, foot - 6), TIMBER_DARK)  # The wall plate.
	var door := 6 if variant < 2 else 9
	for y in range(foot - 3, foot + 1):
		_paint(base, door, y, TIMBER_DARK)
		_paint(base, door + 1, y, TIMBER_DARK)
	_paint(base, 12 - door / 2, foot - 4, CHAR)  # A window.
	# The roof: a gable seen side on, thatch overhanging the walls, its ridge along the top.
	for y in range(foot - 13, foot - 6):
		var row := y - (foot - 13)
		for x in range(left - 1, right + 2):
			if x < left - 1 + (6 - row) / 2 or x > right + 1 - (6 - row) / 2:
				continue
			var color := THATCH if y < foot - 9 else THATCH_SHADE
			if rng.randf() < 0.12:
				color = THATCH_DARK
			_paint(base, x, y, color)
	_line(base, Vector2i(left + 2, foot - 13), Vector2i(right - 2, foot - 13), THATCH_DARK)  # The ridge.
	if variant % 2 == 0:
		_paint(base, right - 3, foot - 15, Color(0.85, 0.85, 0.85, 0.5))  # Smoke from the hearth.
		_paint(base, right - 2, foot - 17, Color(0.85, 0.85, 0.85, 0.3))


## A charcoal clamp: wood stacked and covered over in turf, in a low mound with a vent at its
## top, logs stacked ready beside it; in each of four frames, the smoke from the vent has
## drifted a little further.
func _clamp(base: Image, frame: int) -> void:
	var foot := 21
	_shadow(base, Vector2i(8, foot), 7.0, 1.5, 0.25)
	# Logs stacked ready beside it.
	for k in 2:
		_line(base, Vector2i(11, foot - k), Vector2i(15, foot - k), TIMBER if k == 1 else TIMBER_DARK)
	_paint(base, 15, foot - 1, TIMBER_DARK)
	# The mound: a low dome of turf, the earth showing through here and there.
	for y in range(foot - 5, foot + 1):
		var up := float(foot - y) / 5.5
		var reach := 5.5 * sqrt(maxf(1.0 - up * up, 0.0))
		for x in range(roundi(7.0 - reach), roundi(7.0 + reach) + 1):
			var color := TURF if x < 7 - roundi(reach * 0.2) else TURF_DARK
			if (x * 5 + y * 3) % 7 == 0:
				color = TURF_EARTH
			_paint(base, x, y, color)
	# The vent, glowing, and the smoke rising from it, thinning and drifting as it goes.
	_paint(base, 7, foot - 5, EMBER)
	for k in 9:
		var y := foot - 6 - k
		var x := 7 + roundi(sin((k + frame * 2.0) * 0.8) * minf(k * 0.4, 1.6))
		var alpha := clampf(0.85 - k * 0.09, 0.1, 1.0)
		_paint(base, x, y, Color(SMOKE, alpha))
		if k >= 3:
			_paint(base, x + 1, y, Color(SMOKE, alpha * 0.6))


## A barn: long and tall, of dark weathered boards under a steep thatched roof, with great
## doors for the carts in the middle of its side, open on the hay inside (by variant) or shut
## and braced; a weathervane on the ridge of some.
@warning_ignore("integer_division")
func _barn(base: Image, rng: RandomNumberGenerator, variant: int) -> void:
	var left := 1
	var right := 14
	var foot := 21
	_shadow(base, Vector2i(8, foot), 8.0, 1.6, 0.28)
	for y in range(foot - 6, foot + 1):
		for x in range(left, right + 1):
			var color := TIMBER if x < 8 else TIMBER_DARK
			if x % 2 == 0:
				color = color.darkened(0.15)  # The boards.
			_paint(base, x, y, color)
	_line(base, Vector2i(left, foot - 6), Vector2i(right, foot - 6), TIMBER_DARK)  # The wall plate.
	for y in range(foot - 5, foot + 1):
		for x in range(6, 10):
			var row := y - (foot - 5)
			if variant % 2 == 0:
				_paint(base, x, y, HAY if row >= 3 or (row >= 1 and x != 6 and x != 9) else CHAR)  # Open, on the hay.
			else:
				_paint(base, x, y, TIMBER_DARK if x == 6 or x == 9 or x - 6 == row % 4 else TIMBER)  # Shut, braced.
	# The roof: a steep gable seen side on, thatch overhanging the walls, its ridge along the top.
	for y in range(foot - 15, foot - 6):
		var row := y - (foot - 15)
		var inset := (8 - row) / 2
		for x in range(left - 1 + inset, right + 2 - inset):
			var color := THATCH if y < foot - 10 else THATCH_SHADE
			if rng.randf() < 0.14:
				color = THATCH_DARK
			_paint(base, x, y, color)
	_line(base, Vector2i(left + 3, foot - 15), Vector2i(right - 3, foot - 15), THATCH_DARK)  # The ridge.
	if variant >= 2:
		_line(base, Vector2i(right - 4, foot - 18), Vector2i(right - 4, foot - 16), CHAR)  # A weathervane.
		_paint(base, right - 3, foot - 18, CHAR)


## A watermill: a mill house of stone under a thatched roof, its wheel turning in the stream
## beside it, the water churned white beneath; in each of four frames the wheel has turned a
## little further.
@warning_ignore("integer_division")
func _watermill(base: Image, frame: int) -> void:
	var foot := 21
	_shadow(base, Vector2i(7, foot), 6.0, 1.4, 0.25)
	for y in range(foot - 7, foot + 1):
		for x in range(1, 10):
			var color := STONE_LIGHT if x < 4 else (STONE if x < 8 else STONE_DARK)
			if (y - foot) % 3 == 0 or (x + (y / 3) * 2) % 4 == 0:
				color = color.darkened(0.12)  # Courses and joints.
			_paint(base, x, y, color)
	for y in range(foot - 3, foot + 1):
		_paint(base, 3, y, TIMBER_DARK)  # The door.
		_paint(base, 4, y, TIMBER_DARK)
	_paint(base, 7, foot - 5, CHAR)  # A window.
	for y in range(foot - 12, foot - 7):
		var row := y - (foot - 12)
		for x in range(0 + (4 - row) / 2, 11 - (4 - row) / 2):
			_paint(base, x, y, THATCH if y < foot - 9 else THATCH_SHADE)
	_line(base, Vector2i(2, foot - 12), Vector2i(8, foot - 12), THATCH_DARK)
	# The wheel: a rim, four spokes turning, and paddles round it.
	var hub := Vector2(12.0, foot - 4.0)
	for step in 28:
		var at := hub + Vector2.from_angle(step * TAU / 28.0) * 3.5
		_paint(base, roundi(at.x), roundi(at.y), TIMBER_DARK)
	for k in 4:
		var angle := frame * PI / 8.0 + k * PI / 2.0
		for r in range(1, 4):
			var at := hub + Vector2.from_angle(angle) * r
			_paint(base, roundi(at.x), roundi(at.y), TIMBER)
		var paddle := hub + Vector2.from_angle(angle) * 4.6
		_paint(base, roundi(paddle.x), roundi(paddle.y), TIMBER_DARK)
	_paint(base, roundi(hub.x), roundi(hub.y), CHAR)
	for x in range(9, 16):
		if (x + frame) % 3 != 0:
			_paint(base, x, foot + 1, FOAM)  # The water churned white.


## A windmill: a post mill, its timber body on a stout post above a trestle, under a pitched
## roof, its four sails of cloth on lattice arms turning in the wind; in each of four frames
## the sails have turned a little further.
func _windmill(base: Image, frame: int) -> void:
	var foot := 22
	_shadow(base, Vector2i(8, foot), 4.5, 1.2, 0.25)
	_line(base, Vector2i(5, foot), Vector2i(8, foot - 4), TIMBER_DARK)  # The trestle.
	_line(base, Vector2i(11, foot), Vector2i(8, foot - 4), TIMBER_DARK)
	_line(base, Vector2i(8, foot), Vector2i(8, foot - 7), TIMBER_DARK)  # The post.
	for y in range(foot - 13, foot - 6):
		for x in range(6, 11):
			_paint(base, x, y, TIMBER if x < 9 else TIMBER_DARK)
	for y in range(foot - 15, foot - 13):
		for x in range(6 + (foot - 13 - y - 1), 11 - (foot - 13 - y - 1)):
			_paint(base, x, y, THATCH_DARK)
	_paint(base, 7, foot - 9, CHAR)  # The door, up the steps.
	var hub := Vector2(8.0, foot - 11.0)
	for k in 4:
		var angle := frame * PI / 8.0 + k * PI / 2.0 + PI / 4.0
		var along := Vector2.from_angle(angle)
		var aside := Vector2(-along.y, along.x)
		for r in range(1, 8):
			var at := hub + along * r
			_paint(base, roundi(at.x), roundi(at.y), TIMBER_DARK)  # The arm.
			if r >= 2:
				var cloth := at + aside
				_paint(base, roundi(cloth.x), roundi(cloth.y), SAIL)  # Its sail.
	_paint(base, roundi(hub.x), roundi(hub.y), CHAR)


# --- Desert buildings (BuildingStyles.Region.DESERT) --------------------------------------------

## A desert tent: long and low, of dark woven hair in stripes, on a line of poles, its sides
## drawn down to the ground and its front open; wider or narrower by variant.
@warning_ignore("integer_division")
func _desert_tent(base: Image, rng: RandomNumberGenerator, variant: int) -> void:
	var left := 1 + variant % 2
	var right := 14
	var foot := 21
	_shadow(base, Vector2i(8, foot), 7.0, 1.4, 0.25)
	for y in range(foot - 5, foot + 1):
		var inset := (foot - y) / 2  # The ridge, the cloth sloping down to the ground.
		for x in range(left + inset, right - inset + 1):
			_paint(base, x, y, TENT_DARK if (y / 2) % 2 == 0 else TENT_SHADE)
	for x: int in [left + 3, (left + right) / 2, right - 3]:
		_paint(base, x, foot - 6, POLE)  # The poles, poking up through the ridge.
	for y in range(foot - 2, foot + 1):
		for x in range(7, 10):
			_paint(base, x, y, CHAR)  # The open front.


## A desert hut: a dome of sun-dried mud, smooth and round, with a low door, and a smoke hole in
## its top in some.
func _desert_hut(base: Image, rng: RandomNumberGenerator, variant: int) -> void:
	var foot := 21
	_shadow(base, Vector2i(8, foot), 6.5, 1.5, 0.25)
	var center := Vector2(8.0, foot + 0.5)
	for y in range(foot - 9, foot + 1):
		for x in range(1, 16):
			var offset := Vector2((x + 0.5 - center.x) / 6.5, (y + 0.5 - center.y) / 9.5)
			if offset.length() <= 1.0:
				var color := DAUB if offset.x < -0.15 else DAUB_SHADE
				if rng.randf() < 0.06:
					color = DAUB_SHADE
				_paint(base, x, y, color)
	var door := 7 if variant < 2 else 9
	for y in range(foot - 3, foot + 1):
		_paint(base, door, y, CHAR)
		_paint(base, door + 1, y, CHAR)
	if variant % 2 == 0:
		_paint(base, 8, foot - 9, CHAR)  # The smoke hole,
		_paint(base, 9, foot - 11, Color(0.85, 0.85, 0.85, 0.45))  # and smoke.


## A desert house: walls of mud brick under a flat roof edged with a low parapet, the ends of
## its palm beams poking out under it, a small dark window and a wooden door; a cloth awning
## over some.
@warning_ignore("integer_division")
func _desert_house(base: Image, rng: RandomNumberGenerator, variant: int) -> void:
	var left := 2 + variant % 2
	var right := 13
	var foot := 21
	_shadow(base, Vector2i(9, foot), 7.0, 1.5, 0.25)
	for y in range(foot - 7, foot + 1):
		for x in range(left, right + 1):
			var color := DAUB if x < 8 else DAUB_SHADE
			if (y + x / 3) % 4 == 0 and rng.randf() < 0.3:
				color = DAUB_SHADE  # A course of bricks showing through.
			_paint(base, x, y, color)
	_line(base, Vector2i(left, foot - 8), Vector2i(right, foot - 8), THATCH)  # The roof's edge,
	_paint(base, left, foot - 9, THATCH_SHADE)  # and the parapet's corners.
	_paint(base, right, foot - 9, THATCH_SHADE)
	for x in range(left + 2, right - 1, 3):
		_paint(base, x, foot - 6, TIMBER_DARK)  # Beam ends.
	var door := 5 if variant < 2 else 9
	for y in range(foot - 3, foot + 1):
		_paint(base, door, y, TIMBER_DARK)
		_paint(base, door + 1, y, TIMBER)
	_paint(base, 15 - door, foot - 4, CHAR)  # A small window.
	if variant >= 2:
		_line(base, Vector2i(left - 1, foot - 5), Vector2i(left + 3, foot - 5), TENT_SHADE)  # An awning.


## A desert stone house: walls of dressed stone under a flat roof with a stepped parapet, an
## arched door, a window with a painted shutter, and a stair up the side to the roof in some.
@warning_ignore("integer_division")
func _desert_stone_house(base: Image, rng: RandomNumberGenerator, variant: int) -> void:
	var left := 2 + variant % 2
	var right := 13
	var foot := 21
	_shadow(base, Vector2i(9, foot), 7.0, 1.5, 0.28)
	for y in range(foot - 8, foot + 1):
		for x in range(left, right + 1):
			var color := STONE_LIGHT if x < 7 else STONE
			if (y - foot) % 3 == 0 or (x + (y / 3) * 2) % 5 == 0:
				color = STONE_DARK  # Courses and joints.
			_paint(base, x, y, color)
	for x in range(left, right + 1, 2):
		_paint(base, x, foot - 9, STONE_LIGHT)  # The parapet.
	var door := 6 if variant < 2 else 9
	for y in range(foot - 4, foot + 1):
		_paint(base, door, y, CHAR)
		_paint(base, door + 1, y, CHAR)
	_paint(base, door, foot - 5, STONE_DARK)  # The arch.
	_paint(base, door + 1, foot - 5, STONE_DARK)
	_paint(base, 12 - door / 2, foot - 5, CHAR)
	_paint(base, 13 - door / 2, foot - 5, TILE_ROOF)  # A painted shutter.
	if variant % 2 == 1:
		for k in 4:
			_paint(base, right - k, foot - k, STONE_DARK)  # A stair up to the roof.


## A desert temple: a stepped mound of mud brick, three tiers high, a stair up its middle to a
## small shrine on top, the spirit's sign over it (horns, a sun or a bird, by variant).
func _desert_temple(base: Image, rng: RandomNumberGenerator, variant: int) -> void:
	_shadow(base, Vector2i(8, 21), 7.5, 1.6, 0.28)
	for tier in 3:
		var top := 18 - tier * 4
		var half := 7 - tier * 2
		for y in range(top, top + 4):
			for x in range(8 - half, 8 + half):
				_paint(base, x, y, DAUB if x < 8 else DAUB_SHADE)
		_line(base, Vector2i(8 - half, top), Vector2i(7 + half, top), THATCH)  # Its ledge.
	for y in range(10, 22):
		_paint(base, 7, y, DAUB_SHADE)  # The stair.
		_paint(base, 8, y, DAUB_SHADE)
	for y in range(6, 10):
		for x in range(6, 10):
			_paint(base, x, y, PLASTER if x < 8 else PLASTER_SHADE)  # The shrine on top,
	_paint(base, 7, 8, CHAR)  # its door.
	_paint(base, 8, 8, CHAR)
	match variant:
		0:
			_paint(base, 6, 4, OCHRE_PAINT)
			_paint(base, 9, 4, OCHRE_PAINT)
			_paint(base, 7, 5, OCHRE_PAINT)
			_paint(base, 8, 5, OCHRE_PAINT)
		1:
			_paint(base, 7, 4, OCHRE_PAINT)
			_paint(base, 8, 4, OCHRE_PAINT)
			_paint(base, 7, 3, OCHRE_PAINT)
		_:
			_line(base, Vector2i(6, 5), Vector2i(9, 5), TRUNK_DARK)
			_paint(base, 8, 4, TRUNK_DARK)


## A desert stone temple: a hall of dressed stone under a great dome (tiles or plaster, as its
## people build), a slender finial atop it, and an arched doorway between pillars.
@warning_ignore("integer_division")
func _desert_stone_temple(base: Image, rng: RandomNumberGenerator, variant: int) -> void:
	_shadow(base, Vector2i(8, 22), 7.5, 1.6, 0.3)
	for x in range(0, 16):
		_paint(base, x, 22, STONE_DARK)
		_paint(base, x, 21, STONE if x % 2 == 0 else STONE_LIGHT)  # The steps.
	for y in range(14, 21):
		for x in range(2, 14):
			var color := STONE_LIGHT if x < 7 else STONE
			if (y - 14) % 3 == 2:
				color = STONE_DARK
			_paint(base, x, y, color)
	for y in range(5, 15):
		for x in range(2, 14):
			var offset := Vector2((x + 0.5 - 8.0) / 5.6, (y + 0.5 - 14.5) / 9.0)
			if offset.length() <= 1.0:
				_paint(base, x, y, TILE_ROOF if x < 8 else TILE_ROOF_SHADE)  # The dome.
	_line(base, Vector2i(8, 2), Vector2i(8, 5), STONE_DARK)  # The finial,
	_paint(base, 7 + variant % 2, 2, OCHRE_PAINT)  # and its sign.
	for x: int in [4, 11]:
		for y in range(15, 21):
			_paint(base, x, y, STONE_DARK)  # Pillars.
	for y in range(17, 21):
		_paint(base, 7, y, CHAR)  # The arched doorway.
		_paint(base, 8, y, CHAR)
	_paint(base, 7, 16, STONE_DARK)
	_paint(base, 8, 16, STONE_DARK)


## A desert inn, a caravanserai: two storeys of plastered mud brick round its court, a great
## arched gate in its middle, small windows lit within, a flat roof with a parapet, and its
## sign (a tankard, a bush, a star or a barrel) by the gate.
func _desert_inn(base: Image, rng: RandomNumberGenerator, variant: int) -> void:
	var foot := 22
	_shadow(base, Vector2i(8, foot), 7.5, 1.6, 0.3)
	for y in range(foot - 11, foot + 1):
		for x in range(1, 15):
			_paint(base, x, y, PLASTER if x < 8 else PLASTER_SHADE)
	for x in range(1, 15):
		_paint(base, x, foot - 12, THATCH if x % 2 == 0 else THATCH_SHADE)  # The parapet.
	_line(base, Vector2i(1, foot - 6), Vector2i(14, foot - 6), DAUB_SHADE)  # Between the storeys.
	for y in range(foot - 4, foot + 1):
		for x in range(6, 10):
			_paint(base, x, y, CHAR)  # The gate,
	_paint(base, 7, foot - 5, CHAR)  # arched.
	_paint(base, 8, foot - 5, CHAR)
	for x: int in [3, 7, 11]:
		_paint(base, x, foot - 9, INN_GLOW)  # Windows lit upstairs,
	_paint(base, 3, foot - 3, INN_GLOW)  # and down.
	var sign: Color = [INN_SIGN_TANKARD, INN_SIGN_BUSH, INN_SIGN_STAR, INN_SIGN_BARREL][variant]
	_paint(base, 11, foot - 5, TIMBER_DARK)
	_paint(base, 12, foot - 5, sign)
	_paint(base, 12, foot - 4, sign)


## A desert granary in place of a barn: a squat store of mud with a rounded top, small vents up
## its side, and a ladder to the hatch in its roof; a door at its foot in some.
func _desert_barn(base: Image, rng: RandomNumberGenerator, variant: int) -> void:
	var foot := 21
	_shadow(base, Vector2i(8, foot), 6.5, 1.5, 0.25)
	for y in range(foot - 9, foot + 1):
		var round_off := maxi(foot - 7 - y, 0)  # The top, rounded.
		for x in range(2 + round_off, 13 - round_off):
			_paint(base, x, y, DAUB if x < 8 else DAUB_SHADE)
	for k in 3:
		_paint(base, 4 + k * 3, foot - 5, CHAR)  # Vents.
	_paint(base, 7, foot - 9, CHAR)  # The hatch.
	for y in range(foot - 9, foot + 1):
		_paint(base, 13, y, TIMBER)  # The ladder.
		if y % 2 == 0:
			_paint(base, 14, y, TIMBER_DARK)
	if variant % 2 == 0:
		for y in range(foot - 3, foot + 1):
			_paint(base, 6, y, TIMBER_DARK)
			_paint(base, 7, y, TIMBER_DARK)


# --- Alpine buildings (BuildingStyles.Region.ALPINE) --------------------------------------------

## An alpine hut: a drum of fieldstone under a steep cone of shingles (in rows), with a low
## door; a little bigger or smaller, the door one side or the other, by variant.
@warning_ignore("integer_division")
func _alpine_hut(base: Image, rng: RandomNumberGenerator, variant: int) -> void:
	var half := 6 if variant % 2 == 0 else 5
	var foot := 21
	_shadow(base, Vector2i(9, foot), half + 1.5, 1.6, 0.25)
	for y in range(foot - 4, foot + 1):
		for x in range(8 - half, 8 + half + 1):
			var color := STONE_LIGHT if x < 8 - half / 2 else STONE
			if (x + y * 2) % 4 == 0:
				color = STONE_DARK  # The stones.
			_paint(base, x, y, color)
	var door := 6 if variant < 2 else 9
	for y in range(foot - 3, foot + 1):
		_paint(base, door, y, TIMBER_DARK)
		_paint(base, door + 1, y, TIMBER_DARK)
	var apex := foot - 16
	for y in range(apex, foot - 3):
		var reach := (y - apex) * (half + 1.5) / float(foot - 4 - apex)
		for x in range(roundi(8 - reach), roundi(8 + reach) + 1):
			var color := THATCH if x < 8 - reach * 0.25 else THATCH_SHADE
			if (y - apex) % 2 == 1 and x % 2 == 0:
				color = THATCH_DARK  # Rows of shingles.
			_paint(base, x, y, color)


## An alpine house, a chalet, seen gable on: a ground floor of stone and a floor of timber above
## it with a balcony along it, under a broad steep roof (shingles, turf or slate, as its people
## build) coming down low over the walls; smoke from some.
func _alpine_house(base: Image, rng: RandomNumberGenerator, variant: int) -> void:
	var foot := 21
	_shadow(base, Vector2i(8, foot), 7.5, 1.5, 0.28)
	for y in range(foot - 3, foot + 1):
		for x in range(2, 14):
			_paint(base, x, y, STONE_LIGHT if x < 8 else STONE)
	for y in range(foot - 8, foot - 3):
		for x in range(2, 14):
			_paint(base, x, y, TIMBER if x % 2 == 0 else TIMBER_DARK)  # Its planks.
	_line(base, Vector2i(1, foot - 5), Vector2i(14, foot - 5), TIMBER_DARK)  # The balcony.
	var door := 6 if variant < 2 else 8
	for y in range(foot - 2, foot + 1):
		_paint(base, door, y, CHAR)
		_paint(base, door + 1, y, CHAR)
	_paint(base, 4, foot - 7, CHAR)  # Windows.
	_paint(base, 11, foot - 7, CHAR)
	for y in range(foot - 16, foot - 7):
		var half := 1.0 + (y - (foot - 16)) * 0.95
		for x in range(roundi(7.5 - half), roundi(8.5 + half)):
			var color := THATCH if x < 8 else THATCH_SHADE
			if (y + x) % 3 == 0 and x % 2 == 0:
				color = THATCH_DARK  # Its rows.
			_paint(base, x, y, color)
	if variant % 2 == 0:
		_paint(base, 11, foot - 15, Color(0.85, 0.85, 0.85, 0.45))  # Smoke.


## An alpine stone house: walls of stone, seen gable on, under a steep roof of slate (tiles, as
## its people build) with a tall chimney, small shuttered windows and a heavy door.
@warning_ignore("integer_division")
func _alpine_stone_house(base: Image, rng: RandomNumberGenerator, variant: int) -> void:
	var foot := 21
	_shadow(base, Vector2i(8, foot), 7.0, 1.5, 0.28)
	for y in range(foot - 7, foot + 1):
		for x in range(2, 14):
			var color := STONE_LIGHT if x < 7 else STONE
			if (y - foot) % 3 == 0 or (x + (y / 3) * 2) % 5 == 0:
				color = STONE_DARK
			_paint(base, x, y, color)
	var door := 6 if variant < 2 else 8
	for y in range(foot - 3, foot + 1):
		_paint(base, door, y, TIMBER_DARK)
		_paint(base, door + 1, y, TIMBER)
	_paint(base, 4, foot - 5, CHAR)
	_paint(base, 11, foot - 5, CHAR)
	_paint(base, 12, foot - 5, TIMBER)  # A shutter.
	for y in range(foot - 15, foot - 7):
		var half := 1.0 + (y - (foot - 15)) * 0.9
		for x in range(roundi(7.5 - half), roundi(8.5 + half)):
			var color := TILE_ROOF if x < 8 else TILE_ROOF_SHADE
			if (y - foot) % 2 == 0 and x % 2 == 1:
				color = TILE_ROOF_DARK
			_paint(base, x, y, color)
	if variant % 2 == 1:
		_line(base, Vector2i(11, foot - 15), Vector2i(11, foot - 11), STONE)  # A chimney.
		_paint(base, 11, foot - 17, Color(0.85, 0.85, 0.85, 0.45))


## An alpine temple: a hall of dark timber staves under two tiers of steep shingled roofs, a
## carved head at the top of each gable; the spirit's sign on the topmost (by variant).
func _alpine_temple(base: Image, rng: RandomNumberGenerator, variant: int) -> void:
	_shadow(base, Vector2i(8, 21), 7.0, 1.6, 0.28)
	for x in range(2, 14):
		_paint(base, x, 21, STONE)  # Footings,
	for y in range(15, 21):
		for x in range(3, 13):
			_paint(base, x, y, TRUNK if x % 2 == 0 else TRUNK_LIGHT)  # its staves,
	for y in range(17, 21):
		_paint(base, 7, y, CHAR)  # and door.
		_paint(base, 8, y, CHAR)
	for tier in 2:
		var top := 9 - tier * 6
		var bottom := 15 - tier * 6
		for y in range(top, bottom):
			var half := 1.0 + (y - top) * (7.0 - tier * 2.0) / (bottom - top)
			for x in range(roundi(7.5 - half), roundi(8.5 + half)):
				_paint(base, x, y, THATCH_DARK if (y + x) % 3 == 0 else (THATCH if x < 8 else THATCH_SHADE))
		_paint(base, roundi(7.5 - (7.0 - tier * 2.0)), bottom - 1, TRUNK_DARK)  # Carved heads at the eaves.
		_paint(base, roundi(8.5 + (7.0 - tier * 2.0)) - 1, bottom - 1, TRUNK_DARK)
	_paint(base, 8, 2, OCHRE_PAINT if variant % 2 == 0 else TRUNK_DARK)  # The sign on top.


## An alpine stone temple: a chapel of stone under a steep slate roof (tiles, as its people
## build), with a small bell tower at its end, a round window and an arched door.
func _alpine_stone_temple(base: Image, rng: RandomNumberGenerator, variant: int) -> void:
	_shadow(base, Vector2i(8, 22), 7.5, 1.6, 0.3)
	for x in range(0, 16):
		_paint(base, x, 22, STONE_DARK)
	for y in range(14, 22):
		for x in range(1, 12):
			_paint(base, x, y, STONE_LIGHT if x < 6 else STONE)
	for y in range(7, 14):
		var half := 1.0 + (y - 7) * 0.85
		for x in range(roundi(5.5 - half), roundi(6.5 + half)):
			_paint(base, x, y, TILE_ROOF if x < 6 else TILE_ROOF_SHADE)  # The roof.
	for y in range(6, 22):
		for x in range(12, 15):
			_paint(base, x, y, STONE if x < 14 else STONE_DARK)  # The bell tower,
	for y in range(3, 6):
		var half := 0.5 + (y - 3) * 0.7
		for x in range(roundi(13.0 - half), roundi(14.0 + half)):
			_paint(base, x, y, TILE_ROOF_DARK)  # its spire,
	_paint(base, 13, 8, CHAR)  # and its bell's opening.
	_paint(base, 5, 15, CHAR)  # A round window.
	for y in range(18, 22):
		_paint(base, 5, y, CHAR)  # The door.
		_paint(base, 6, y, CHAR)
	_paint(base, 13, 2, OCHRE_PAINT if variant % 2 == 0 else STONE_DARK)  # The sign atop the spire.


## An alpine inn: a broad chalet of three floors, stone below and timber above, balconies along
## the upper floors, under a great steep roof, its windows lit and its sign (a tankard, a bush,
## a star or a barrel) hanging by the door.
func _alpine_inn(base: Image, rng: RandomNumberGenerator, variant: int) -> void:
	var foot := 22
	_shadow(base, Vector2i(8, foot), 7.5, 1.6, 0.3)
	for y in range(foot - 3, foot + 1):
		for x in range(1, 15):
			_paint(base, x, y, STONE_LIGHT if x < 8 else STONE)
	for y in range(foot - 10, foot - 3):
		for x in range(1, 15):
			_paint(base, x, y, TIMBER if x % 2 == 0 else TIMBER_DARK)
	_line(base, Vector2i(0, foot - 4), Vector2i(15, foot - 4), TIMBER_DARK)  # Balconies.
	_line(base, Vector2i(0, foot - 8), Vector2i(15, foot - 8), TIMBER_DARK)
	for x: int in [3, 7, 11]:
		_paint(base, x, foot - 6, INN_GLOW)
		_paint(base, x + 1, foot - 10, INN_GLOW)
	for y in range(foot - 2, foot + 1):
		_paint(base, 7, y, CHAR)
		_paint(base, 8, y, CHAR)
	for y in range(foot - 19, foot - 10):
		var half := 1.0 + (y - (foot - 19)) * 0.85
		for x in range(roundi(7.5 - half), roundi(8.5 + half)):
			_paint(base, x, y, THATCH if x < 8 else THATCH_SHADE)
	var sign: Color = [INN_SIGN_TANKARD, INN_SIGN_BUSH, INN_SIGN_STAR, INN_SIGN_BARREL][variant]
	_paint(base, 10, foot - 3, TIMBER_DARK)
	_paint(base, 11, foot - 3, sign)
	_paint(base, 11, foot - 2, sign)


## An alpine barn: a bank barn, its base of stone with a low door for the beasts, a timber loft
## above with doors for the hay, under a steep roof; a weathervane on some.
func _alpine_barn(base: Image, rng: RandomNumberGenerator, variant: int) -> void:
	var foot := 21
	_shadow(base, Vector2i(8, foot), 8.0, 1.6, 0.28)
	for y in range(foot - 4, foot + 1):
		for x in range(1, 15):
			_paint(base, x, y, STONE_LIGHT if x < 8 else STONE)
	for y in range(foot - 3, foot + 1):
		_paint(base, 3, y, CHAR)  # The beasts' door.
		_paint(base, 4, y, CHAR)
	for y in range(foot - 10, foot - 4):
		for x in range(1, 15):
			_paint(base, x, y, TIMBER if x % 2 == 0 else TIMBER_DARK)
	for y in range(foot - 9, foot - 5):
		for x in range(7, 11):
			_paint(base, x, y, HAY if variant % 2 == 0 and y > foot - 8 else TIMBER_DARK)  # The hay doors.
	for y in range(foot - 17, foot - 10):
		var half := 1.0 + (y - (foot - 17)) * 1.1
		for x in range(roundi(7.5 - half), roundi(8.5 + half)):
			_paint(base, x, y, THATCH_DARK if (y + x) % 4 == 0 else (THATCH if x < 8 else THATCH_SHADE))
	if variant >= 2:
		_line(base, Vector2i(8, foot - 20), Vector2i(8, foot - 18), CHAR)  # A weathervane.
		_paint(base, 9, foot - 20, CHAR)


## An inn: two storeys of daub between dark timbers, the upper one jutting out over the lower
## (as in the towns of the Middle Ages), under a thatched roof with a chimney; a door, a
## window lit warm from within, and a sign hanging from an iron bracket, painted with a
## tankard, a bush, a star or a barrel (by variant); a barrel by the door; smoke from the
## chimney in some.
@warning_ignore("integer_division")
func _inn(base: Image, rng: RandomNumberGenerator, variant: int) -> void:
	var foot := 22
	_shadow(base, Vector2i(8, foot), 7.5, 1.6, 0.3)
	# The ground floor: plaster between posts, a door and the lit window.
	for y in range(foot - 5, foot + 1):
		for x in range(3, 13):
			var post := x == 3 or x == 12 or x == 7
			_paint(base, x, y, TIMBER_DARK if post else (PLASTER if x < 7 else PLASTER_SHADE))
	for y in range(foot - 3, foot + 1):
		_paint(base, 5, y, TIMBER_DARK)
		_paint(base, 6, y, TIMBER)  # The door, ajar.
	_paint(base, 9, foot - 3, INN_GLOW)
	_paint(base, 10, foot - 3, INN_GLOW)
	_paint(base, 9, foot - 2, INN_GLOW.darkened(0.25))
	_paint(base, 10, foot - 2, INN_GLOW.darkened(0.25))
	# The beam the upper floor juts out on.
	_line(base, Vector2i(2, foot - 6), Vector2i(13, foot - 6), TIMBER_DARK)
	# The upper floor, a pixel wider each side, with braces across its panels.
	for y in range(foot - 11, foot - 6):
		for x in range(2, 14):
			var post := x == 2 or x == 13 or x == 7 or x == 8
			var brace := (x - 2) % 5 == (y - (foot - 11)) % 5 and not post
			_paint(base, x, y, TIMBER_DARK if post or brace else (PLASTER if x < 8 else PLASTER_SHADE))
	_paint(base, 4, foot - 9, INN_GLOW)  # A window upstairs.
	_paint(base, 11, foot - 9, CHAR)
	# The roof: thatch, steep, its ridge at the top of the cell's headroom.
	for y in range(foot - 18, foot - 11):
		var row := y - (foot - 18)
		for x in range(1, 15):
			if x < 1 + (6 - row) or x > 14 - (6 - row):
				continue
			var color := THATCH if y < foot - 14 else THATCH_SHADE
			if rng.randf() < 0.12:
				color = THATCH_DARK
			_paint(base, x, y, color)
	_line(base, Vector2i(7, foot - 18), Vector2i(8, foot - 18), THATCH_DARK)  # The ridge.
	# The chimney, and smoke from it in two of the four.
	_line(base, Vector2i(11, foot - 17), Vector2i(11, foot - 14), STONE)
	if variant % 2 == 0:
		_paint(base, 11, foot - 19, Color(0.85, 0.85, 0.85, 0.5))
		_paint(base, 12, foot - 21, Color(0.85, 0.85, 0.85, 0.3))
	# The sign: an iron bracket out from the corner, the board hanging under it.
	_line(base, Vector2i(13, foot - 7), Vector2i(15, foot - 7), CHAR)
	for y in range(foot - 6, foot - 3):
		_paint(base, 14, y, TIMBER)
		_paint(base, 15, y, TIMBER_DARK)
	var mark: Color = [INN_SIGN_TANKARD, INN_SIGN_BUSH, INN_SIGN_STAR, INN_SIGN_BARREL][variant]
	_paint(base, 14, foot - 5, mark)
	_paint(base, 15, foot - 5, mark.darkened(0.3))
	# A barrel by the door.
	var barrel := 1 if variant < 2 else 13
	_paint(base, barrel, foot, TRUNK_DARK)
	_paint(base, barrel, foot - 1, TRUNK_LIGHT)
	_paint(base, barrel + 1 if barrel < 8 else barrel - 1, foot, TRUNK)


## A stone house of a people that knows masonry: walls of dressed stone, lit from the
## north-west, under a roof of red tiles, with a timber door and a shuttered window.
@warning_ignore("integer_division")
func _stone_house(base: Image, rng: RandomNumberGenerator, variant: int) -> void:
	var left := 2 + variant % 2
	var right := 13
	var foot := 21
	_shadow(base, Vector2i(9, foot), 7.0, 1.5, 0.28)
	for y in range(foot - 6, foot + 1):
		for x in range(left, right + 1):
			var color := STONE_LIGHT if x < 7 else STONE
			if (y - foot) % 3 == 0 or (x + (y / 3) * 2) % 5 == 0:
				color = color.darkened(0.15)  # Courses and joints.
			_paint(base, x, y, color)
	var door := 6 if variant < 2 else 9
	for y in range(foot - 3, foot + 1):
		_paint(base, door, y, TIMBER_DARK)
		_paint(base, door + 1, y, TIMBER)
	_paint(base, 12 - door / 2, foot - 4, CHAR)
	_paint(base, 13 - door / 2, foot - 4, TIMBER)  # Its shutter.
	# The roof: red tiles in rows, the ridge darker.
	for y in range(foot - 12, foot - 6):
		var row := y - (foot - 12)
		for x in range(left - 1, right + 2):
			if x < left - 1 + (5 - row) / 2 or x > right + 1 - (5 - row) / 2:
				continue
			var color := TILE_ROOF if x < 8 else TILE_ROOF_SHADE
			if row % 2 == 1 and x % 2 == 0:
				color = TILE_ROOF_DARK  # The rows of tiles.
			_paint(base, x, y, color)
	_line(base, Vector2i(left + 2, foot - 12), Vector2i(right - 2, foot - 12), TILE_ROOF_DARK)
	if variant % 2 == 1:
		_line(base, Vector2i(right - 3, foot - 14), Vector2i(right - 3, foot - 12), STONE)  # A chimney.
		_paint(base, right - 3, foot - 16, Color(0.85, 0.85, 0.85, 0.45))


## A temple rebuilt in stone: a raised stone platform, columns across its front, and a
## pediment roof of red tiles, the spirit's sign on its ridge (by variant, as the timber
## temple's).
func _stone_temple(base: Image, rng: RandomNumberGenerator, variant: int) -> void:
	_shadow(base, Vector2i(8, 22), 7.5, 1.6, 0.3)
	for x in range(0, 16):
		_paint(base, x, 22, STONE_DARK)
		_paint(base, x, 21, STONE if x % 2 == 0 else STONE_LIGHT)  # The steps.
	for y in range(13, 21):
		for x in range(1, 15):
			_paint(base, x, y, STONE_DARK.darkened(0.25))  # The dim inside.
	for x: int in [1, 4, 7, 10, 13]:
		for y in range(13, 21):
			_paint(base, x, y, STONE_LIGHT)
			_paint(base, x + 1, y, STONE)  # A column, lit on its left.
	_line(base, Vector2i(0, 12), Vector2i(15, 12), STONE_LIGHT)  # The beam over them.
	for y in range(6, 12):
		var reach := (y - 6) * 1.35 + 1.0
		for x in range(roundi(8 - reach), roundi(8 + reach) + 1):
			_paint(base, x, y, TILE_ROOF if x < 8 else TILE_ROOF_SHADE)
	_line(base, Vector2i(1, 11), Vector2i(14, 11), STONE)
	match variant:
		0:
			_paint(base, 7, 4, OCHRE_PAINT)
			_paint(base, 9, 4, OCHRE_PAINT)
			_paint(base, 8, 5, OCHRE_PAINT)
		1:
			_paint(base, 8, 4, OCHRE_PAINT)
			_paint(base, 7, 5, OCHRE_PAINT)
			_paint(base, 9, 5, OCHRE_PAINT)
		2:
			_line(base, Vector2i(6, 5), Vector2i(10, 5), STONE_DARK)
			_paint(base, 8, 4, STONE_DARK)
		_:
			_paint(base, 8, 4, STONE_DARK)
			_paint(base, 8, 5, STONE_DARK)


## A battering ram: a heavy log slung under a roofed frame of timber covered with hides, on
## wheels, its iron-shod head jutting out (towards one side or the other, by variant).
func _ram(base: Image, rng: RandomNumberGenerator, variant: int) -> void:
	_shadow(base, Vector2i(8, 21), 7.0, 1.4, 0.28)
	var facing := 1 if variant % 2 == 0 else -1
	# The roof: hides over a ridge.
	for y in range(11, 16):
		var reach := (y - 11) * 1.3 + 2.0
		for x in range(roundi(8 - reach), roundi(8 + reach) + 1):
			var color := TENT_HIDE if x < 8 else TENT_SHADE
			if rng.randf() < 0.1:
				color = TENT_DARK
			_paint(base, x, y, color)
	# The frame and the log beneath it.
	for x: int in [3, 13]:
		_line(base, Vector2i(x, 16), Vector2i(x, 19), TIMBER_DARK)
	var head := 8 + facing * 7
	_line(base, Vector2i(8 - facing * 5, 17), Vector2i(head, 17), TRUNK)
	_line(base, Vector2i(8 - facing * 5, 18), Vector2i(head, 18), TRUNK_DARK)
	_paint(base, head, 17, STONE_DARK)
	_paint(base, head, 18, STONE_DARK)
	# Wheels.
	for x: int in [4, 12]:
		_paint(base, x, 20, TIMBER_DARK)
		_paint(base, x, 21, CHAR)
		_paint(base, x + 1, 21, TIMBER_DARK)


## A catapult: a timber frame on a base of beams, its throwing arm drawn back (or, by
## variant, flung up), with a stone in its cup and a pile of stones beside it.
func _catapult(base: Image, rng: RandomNumberGenerator, variant: int) -> void:
	_shadow(base, Vector2i(8, 21), 6.5, 1.4, 0.25)
	_line(base, Vector2i(2, 20), Vector2i(13, 20), TIMBER_DARK)  # The base.
	_line(base, Vector2i(3, 19), Vector2i(12, 19), TIMBER)
	_line(base, Vector2i(5, 19), Vector2i(8, 12), TIMBER)  # The A-frame.
	_line(base, Vector2i(11, 19), Vector2i(8, 12), TIMBER_DARK)
	_line(base, Vector2i(7, 12), Vector2i(9, 12), TIMBER_DARK)  # The crossbar the arm strikes.
	if variant < 2:
		# Drawn back: the arm low along the base, the stone in its cup.
		_line(base, Vector2i(9, 17), Vector2i(2, 18), TRUNK_DARK)
		_paint(base, 2, 17, STONE)
		_paint(base, 3, 17, STONE_LIGHT)
	else:
		# Flung up against the crossbar.
		_line(base, Vector2i(9, 17), Vector2i(6, 9), TRUNK_DARK)
		_paint(base, 6, 8, TRUNK)
	for spot: Vector2i in [Vector2i(13, 21), Vector2i(14, 21), Vector2i(14, 20)]:
		_paint(base, spot.x, spot.y, STONE if rng.randf() < 0.5 else STONE_LIGHT)


## A building going up: a frame of poles, and a pile of logs and clay beside it.
func _building_site(base: Image, rng: RandomNumberGenerator, variant: int) -> void:
	_shadow(base, Vector2i(8, 20), 6.0, 1.4, 0.2)
	var apex := Vector2i(8, 7 + variant)
	for foot: Vector2i in [Vector2i(3, 20), Vector2i(13, 20), Vector2i(6, 21), Vector2i(10, 21)]:
		_line(base, foot, apex, POLE)
	_line(base, Vector2i(4, 16), Vector2i(12, 16), TRUNK_DARK)
	for x in range(11, 15):
		_paint(base, x, 21, TRUNK)
		_paint(base, x, 20, TRUNK_LIGHT if rng.randf() < 0.5 else TRUNK)
	_paint(base, 2, 21, DAUB_SHADE)
	_paint(base, 3, 21, DAUB)
	_paint(base, 2, 20, DAUB)


## A dock: a low landing stage of weathered planks at the water's edge, its front beam
## showing, tall mooring posts at its corners with a coil of rope, and barrels, crates or
## nets laid out on it.
@warning_ignore("integer_division")
func _dock(base: Image, rng: RandomNumberGenerator, variant: int) -> void:
	_shadow(base, Vector2i(8, 21), 7.0, 1.4, 0.25)
	for y in range(16, 21):
		for x in range(1, 15):
			var color := DECK if x % 3 != 0 else DECK_GAP
			if rng.randf() < 0.12:
				color = DECK_LIGHT
			_paint(base, x, y, color)
	_line(base, Vector2i(1, 16), Vector2i(14, 16), DECK_LIGHT)
	_line(base, Vector2i(1, 21), Vector2i(14, 21), TIMBER_DARK)  # The beam along its front,
	_line(base, Vector2i(1, 22), Vector2i(14, 22), Color(0, 0, 0, 0.3))  # in its own shadow.
	for x: int in [1, 14]:
		_line(base, Vector2i(x, 12), Vector2i(x, 21), TRUNK_DARK)
		_paint(base, x, 12, DECK_LIGHT)
	# A coil of rope by the right-hand post.
	for at: Vector2i in [Vector2i(12, 19), Vector2i(13, 19), Vector2i(11, 20), Vector2i(12, 20), Vector2i(13, 18)]:
		_paint(base, at.x, at.y, HAY)
	match variant:
		0:
			_barrel(base, Vector2i(3, 19))
			_barrel(base, Vector2i(6, 18))
		1:
			_crate(base, Vector2i(3, 19))
			_barrel(base, Vector2i(7, 18))
		2:
			# A net hung to dry between two poles, its floats on top.
			_line(base, Vector2i(4, 11), Vector2i(4, 19), POLE)
			_line(base, Vector2i(10, 11), Vector2i(10, 19), POLE)
			_line(base, Vector2i(4, 11), Vector2i(10, 11), TRUNK_DARK)
			for y in range(12, 17):
				for x in range(5, 10):
					if (x + y) % 2 == 0:
						_paint(base, x, y, SAIL)
			_paint(base, 6, 11, OCHRE_PAINT)
			_paint(base, 8, 11, OCHRE_PAINT)
		_:
			_crate(base, Vector2i(3, 19))
			_crate(base, Vector2i(3, 16))
			_barrel(base, Vector2i(7, 19))


## A small barrel standing on end, its foot at `foot`: dark staves, iron bands.
func _barrel(base: Image, foot: Vector2i) -> void:
	for y in range(foot.y - 3, foot.y + 1):
		var band := y == foot.y - 3 or y == foot.y
		_paint(base, foot.x, y, BARREL_BAND if band else BARREL_DARK)
		_paint(base, foot.x + 1, y, BARREL_BAND if band else BARREL)
		_paint(base, foot.x + 2, y, BARREL_BAND if band else BARREL_DARK)


## A crate of pale boards, its bottom left corner at `corner`.
func _crate(base: Image, corner: Vector2i) -> void:
	for y in range(corner.y - 2, corner.y + 1):
		for x in range(corner.x, corner.x + 3):
			var edge := y == corner.y - 2 or x == corner.x
			_paint(base, x, y, CRATE_LIGHT if edge else CRATE)
	_paint(base, corner.x + 2, corner.y, TIMBER_DARK)


## A slipway, with a ship going up on the stocks: its keel laid on blocks above two rails
## sloping down to the water, the stem rising at the bow (right) and the sternpost at the
## stern, ribs standing up along the hull's curve, and the planking laid over them a strake
## further in each variant.
@warning_ignore("integer_division")
func _slipway(base: Image, rng: RandomNumberGenerator, variant: int) -> void:
	_shadow(base, Vector2i(8, 21), 7.0, 1.5, 0.25)
	_line(base, Vector2i(0, 21), Vector2i(15, 22), TIMBER_DARK)  # The rails,
	_line(base, Vector2i(0, 22), Vector2i(15, 23), TIMBER)
	for x: int in [4, 11]:
		_line(base, Vector2i(x, 19), Vector2i(x, 21), TRUNK_DARK)  # and the blocks under the keel.
	var strakes := 1 + variant
	for x in range(3, 14):
		var from_middle := (x - 8.0) / 5.5
		var bottom := 18 - roundi(3.0 * from_middle * from_middle)
		var top := 12 - roundi(2.0 * from_middle * from_middle)
		_paint(base, x, bottom + 1, TRUNK_DARK)  # The keel.
		for y in range(top, bottom + 1):
			var planked := bottom - y < strakes
			if planked:
				_paint(base, x, y, TIMBER if (bottom - y) % 2 == 0 else TRUNK_LIGHT)
			elif x % 2 == 0:
				_paint(base, x, y, TRUNK)  # A rib.
		if x % 2 == 0 or rng.randf() < 0.2:
			_paint(base, x, top, TRUNK_DARK)
	_line(base, Vector2i(14, 17), Vector2i(15, 9), TRUNK_DARK)  # The stem,
	_line(base, Vector2i(3, 17), Vector2i(2, 10), TRUNK_DARK)  # and the sternpost.


func _line(image: Image, from: Vector2i, to: Vector2i, color: Color) -> void:
	var steps := maxi(absi(to.x - from.x), absi(to.y - from.y))
	for k in steps + 1:
		var t := 0.0 if steps == 0 else float(k) / steps
		_paint(image, roundi(lerpf(from.x, to.x, t)), roundi(lerpf(from.y, to.y, t)), color)


# --- Helpers ---------------------------------------------------------------------------------

func _paint(image: Image, x: int, y: int, color: Color) -> void:
	if x >= 0 and y >= 0 and x < CELL.x and y < CELL.y:
		image.set_pixel(x, y, color)


## Whether a pixel of a cell is inside the tile's hexagon, which fills the cell's bottom
## 16 × 16 (see HexGrid).
static func _in_hex(x: int, y: int) -> bool:
	var dx := absf(x + 0.5 - 8.0)
	var dy := absf(y - HEADROOM + 0.5 - 8.0)
	return y >= HEADROOM and dx <= 8.0 and dy + dx / 2.0 <= 8.0


## `count` random spots inside the hexagon and inside `area`, at least `spacing` pixels
## apart where possible.
func _scatter(rng: RandomNumberGenerator, count: int, spacing: int, area: Rect2i) -> Array[Vector2i]:
	var spots: Array[Vector2i] = []
	for attempt in count * 30:
		if spots.size() >= count:
			break
		var spot := Vector2i(rng.randi_range(area.position.x, area.end.x - 1), rng.randi_range(area.position.y, area.end.y - 1))
		if not _in_hex(spot.x, spot.y) or not _in_hex(spot.x, spot.y - 1):
			continue
		var crowded := false
		for other in spots:
			if absi(other.x - spot.x) < spacing and absi(other.y - spot.y) < spacing:
				crowded = true
				break
		if not crowded:
			spots.append(spot)
	return spots


## A soft shadow on the ground: a flat ellipse of see-through black.
func _shadow(base: Image, center: Vector2i, rx: float, ry: float, strength: float) -> void:
	for y in range(center.y - ceili(ry), center.y + ceili(ry) + 1):
		for x in range(center.x - ceili(rx), center.x + ceili(rx) + 1):
			var offset := Vector2((x - center.x) / rx, (y - center.y) / ry)
			if offset.length() <= 1.0 and x >= 0 and y >= 0 and x < CELL.x and y < CELL.y \
					and base.get_pixel(x, y).a == 0.0:
				_paint(base, x, y, Color(0, 0, 0, strength))


## Draws `color` on the pixels next to `shape` (a set of pixels) that aren't in it.
func _outline(image: Image, shape: Dictionary, color: Color) -> void:
	for pixel: Vector2i in shape:
		for step in STEPS_4:
			var next: Vector2i = pixel + step
			if not shape.has(next):
				_paint(image, next.x, next.y, color)


static func _dim(color: Color, shade: float) -> Color:
	return Color(color.r * shade, color.g * shade, color.b * shade, color.a)
