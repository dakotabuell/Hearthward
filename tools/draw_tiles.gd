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
## that order (tents, huts, timber houses, stone-and-timber houses, stone houses, temples of
## timber and of stone, inns, barns, then the workshops in Artisans.Trade's order and the works
## they grow into, each its workshop with a hall rising behind it, then great temples, priests'
## houses and temple towers, ruling houses' stone and royal tombs, and the homes a town packs
## tighter: rows of timber and of stone, and tenements), and a block of columns
## for each BuildingStyles.State (standing,
## burned, ruined, flooded), each with two columns for each people's style
## (Cultures.STYLE_NAMES, in order), two variants of it, in cells of 16 × 24 as below. Each style builds in its own shapes (Form: roundhouses, longhouses,
## courtyard houses, tall houses), each region in its own way (_draw_building), in the colours
## of the first style (thatch and timber), and then recoloured into each people's materials
## for the region (_restyle, REGION_MATERIALS).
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
## - Damaged buildings are drawn by what they're made of: burned, a thatched or timber one
##   loses its roof to charred rafters and its timber to gaps, while stone walls stand
##   scorched; flooded, mud and daub walls wash out below a tide line of silt and roofs
##   sag. Ruins are what's left once a building is abandoned: low walls or rings of
##   stubs, a stone corner still standing, rubble and weeds. A keep, a mill or a dock
##   falls to its own ruin rows here (keep_ruin, mill_ruin, dock_ruin).
## - Manufacturing stands out among the fields too: a brickworks, its bottle kiln smoking
##   (four frames of smoke) by stacks of bricks and tiles; an oil press under its shed (four
##   variants); a sawmill, a fulling mill and a hammer mill by the streams, their wheels
##   turning (four frames each, the saw and the hammer moving with them); and a horse mill,
##   its horse walking round (four frames). Their ruins are the mills'.
## - A temple's sacred place (Modules) stands beside it, by its faith's spirit: a grove of dark
##   evergreens round an offering stone, a pool ringed with stones, carved poles with heads
##   on top, a cairn hung with cloths, and a fire altar, its flames flickering (four frames, as
##   the campfire's).
## - A ruling house's barrow (Tombs), a mound of turf over a stone chamber (four variants).
##   (Its stone and royal tombs are in the building sheets.)
## - What stands in a town's square (Decorations): a fountain, its water falling (four
##   frames); a ruler's statue and a victory monument (four variants each).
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
	"keep_ruin", "mill_ruin", "dock_ruin",
	"brickworks", "oil_press", "sawmill", "fulling_mill", "hammer_mill", "horse_mill",
	"grove", "sacred_pool", "carved_poles", "cairn", "altar",
	"barrow", "fountain", "statue", "monument",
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
const HAY_SHADE := Color8(172, 142, 70)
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
	Color8(128, 26, 26), Color8(172, 142, 70),
]

## The artisans' workshops (BuildingStyles.KIND_LABELS, from the pottery on, in
## Artisans.Trade's order), and the colour of each trade's sign over its door: a pot, iron, a
## wheatsheaf of shavings, blue cloth, madder red, a hide, white stone, the brewer's green bush,
## a loaf, wax, gold and smoked fish.
const WORKSHOP_LABELS: Array[String] = ["pottery", "smithy", "carpentry", "weavery", "dyeworks", "tannery", "lodge",
		"brewhouse", "bakehouse", "chandlery", "goldsmithy", "smokehouse"]
const DYES: Array[Color] = [Color8(52, 84, 160), Color8(170, 40, 50), Color8(220, 190, 40)]
const IRON := Color8(60, 62, 70)
const STEEL := Color8(104, 112, 140)
const WAX := Color8(240, 232, 200)
const SMOKED := Color8(196, 120, 60)
const GOLD := Color8(255, 222, 96)
const GOLD_DARK := Color8(196, 156, 58)
const BRONZE := Color8(160, 116, 60)
const VERDIGRIS := Color8(96, 146, 124)
const TRADE_SIGNS: Array[Color] = [Color8(178, 64, 40), STEEL, Color8(212, 184, 96), Color8(52, 84, 160),
		Color8(170, 40, 50), Color8(150, 96, 52), Color8(236, 226, 196), Color8(76, 132, 56), Color8(222, 186, 70), WAX,
		GOLD, SMOKED]
## The works a workshop grows into (BuildingStyles.KIND_LABELS, from the pottery works on, in
## Artisans.Trade's order as WORKSHOP_LABELS): each drawn as its trade's workshop with a hall
## rising behind it (_works_hall).
const WORKS_LABELS: Array[String] = ["pottery_works", "ironworks", "joinery", "cloth_hall", "dyers_hall", "tanyard",
		"masons_yard", "brewery", "bakery", "candle_works", "mint", "curing_house"]
## A temple grown great, and the modules beside it (BuildingStyles.KIND_LABELS, from the great
## temple on): drawn by _temple_complex.
const TEMPLE_LABELS: Array[String] = ["great_temple", "priests_house", "temple_tower"]
## A ruling house's stone tomb, and its royal tomb (BuildingStyles.KIND_LABELS, after them):
## drawn by _tomb.
const TOMB_LABELS: Array[String] = ["tomb", "royal_tomb"]
## The homes a town packs tighter (BuildingStyles.KIND_LABELS, last): rows of timber and of
## stone, and tenements, drawn by _dense_home.
const DENSE_LABELS: Array[String] = ["row_houses", "stone_row", "tenement"]
## The trades whose workshops keep a fire going (a kiln, a forge, a copper, an oven, a tallow
## pot, a crucible, a smoking fire), smoke rising from them.
const FIRED: Array[String] = ["pottery", "smithy", "brewhouse", "bakehouse", "chandlery", "goldsmithy", "smokehouse"]

## An inn's lit windows, and the marks painted on its sign.
const INN_GLOW := Color8(244, 196, 92)
const INN_SIGN_TANKARD := Color8(222, 186, 70)
const INN_SIGN_BUSH := Color8(76, 132, 56)
const INN_SIGN_STAR := Color8(236, 226, 196)
const INN_SIGN_BARREL := Color8(150, 96, 52)
const INN_SIGNS: Array[Color] = [INN_SIGN_TANKARD, INN_SIGN_BUSH, INN_SIGN_STAR, INN_SIGN_BARREL]
const WEEDS: Array[Color] = [Color8(60, 116, 52), Color8(90, 146, 64), Color8(66, 124, 54)]

## The shapes each people's style builds in (BuildingStyles.FORMS), by Cultures.STYLES.
enum Form { ROUND, LONG, COURT, TALL }
## The plan of a part of a building, for its ruin: round walls, four walls, a yard's wall in
## front of it, or a stepped mound.
enum Plan { ROUND, BOX, YARD, MOUND }
## What walls are built of. (Their colours are the first style's, and _restyle recolours them.)
enum Walling { DAUB, PLASTER, FRAME, PLANKS, LOGS, STAVES, STONE, FIELDSTONE, MUD, HIDE }
## What roofs are laid with: the roof's colours (THATCH's), or the tiles' (TILE_ROOF's).
enum Roofing { STRAW, TURF, TILES, REED, SHINGLES, SLATE, MUD }
## What a pixel of a building is made of, for burning it (_stuff_of, _burned).
enum Stuff { NOTHING, ROOF, HIDE, TIMBER, WALL, STONE, OPENING, GLOW, OTHER }
## What STYLE_FROM's colours are, in its order: thatch, daub, plaster, timber, tiles, stone
## and hides.
const STYLE_STUFF: Array[int] = [Stuff.ROOF, Stuff.ROOF, Stuff.ROOF, Stuff.WALL, Stuff.WALL, Stuff.WALL,
		Stuff.WALL, Stuff.TIMBER, Stuff.TIMBER, Stuff.TIMBER, Stuff.TIMBER, Stuff.TIMBER, Stuff.ROOF, Stuff.ROOF,
		Stuff.ROOF, Stuff.STONE, Stuff.STONE, Stuff.STONE, Stuff.HIDE, Stuff.HIDE, Stuff.HIDE]

## The building being drawn: a number for its texture's noise (_noise), and its parts as
## noted (_note), for drawing it burned and in ruins.
var _seed := 0
var _region := 0
var _parts: Array[Dictionary] = []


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
## each BuildingStyles.State (standing, burned, ruined, flooded), a block of columns, two for
## each people's style, two variants of it. Each building is drawn standing, in the first
## style's colours (_draw_building), and recoloured into the style's materials for the region
## (_restyle); then burned (_burned) and damaged by a flood (_flooded) from it, as each of its
## pixels is made, and fallen into ruin (_ruined) from what was noted of its shape.
@warning_ignore("integer_division")
func _draw_buildings(region: int) -> Error:
	var kinds := BuildingStyles.KIND_LABELS
	var block := BuildingStyles.STATE_COLUMNS
	var sheet := Image.create_empty(CELL.x * block * BuildingStyles.State.size(), CELL.y * kinds.size(), false,
			Image.FORMAT_RGBA8)
	for row in kinds.size():
		for column in block:
			var style := column / BuildingStyles.VARIANTS
			var variant := column % BuildingStyles.VARIANTS
			var rng := RandomNumberGenerator.new()
			rng.seed = hash([kinds[row], region, style, variant])
			var standing := Image.create_empty(CELL.x, CELL.y, false, Image.FORMAT_RGBA8)
			_draw_building(kinds[row], region, style, variant, standing, rng)
			# What each pixel is made of, from the first style's colours; it burns in the style's.
			var stuff := _stuff_of(standing)
			_restyle(standing, region, style)
			var burned := Image.new()
			burned.copy_from(standing)
			_burned(burned, stuff, rng)
			var ruined := Image.create_empty(CELL.x, CELL.y, false, Image.FORMAT_RGBA8)
			_ruined(ruined, rng)
			_restyle(ruined, region, style)
			var flooded := Image.new()
			flooded.copy_from(standing)
			_flooded(flooded, stuff, rng)
			for state in BuildingStyles.State.size():
				var image: Image = [standing, burned, ruined, flooded][state]
				sheet.blit_rect(image, Rect2i(Vector2i.ZERO, CELL), Vector2i((state * block + column) * CELL.x, row * CELL.y))
	var path: String = BuildingStyles.SHEETS[region]
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var error := sheet.save_png(path)
	print("Drew %d buildings, %d ways each, standing, burned, ruined and flooded, into %s: %s" % [kinds.size(), block, path,
			error_string(error)])
	return error


## A building of a region in a people's style (BuildingStyles.FORMS, by Cultures.STYLES:
## Form), in the colours of the first style (thatch and timber), noting its shape (_note).
func _draw_building(label: String, region: int, style: int, variant: int, base: Image,
		rng: RandomNumberGenerator) -> void:
	_seed = rng.randi()
	_region = region
	_parts.clear()
	if WORKSHOP_LABELS.has(label):
		_workshop(label, style, region, variant, base, rng)
		return
	if WORKS_LABELS.has(label):
		_workshop(WORKSHOP_LABELS[WORKS_LABELS.find(label)], style, region, variant, base, rng, true)
		return
	if TEMPLE_LABELS.has(label):
		_temple_complex(label, style, region, variant, base)
		return
	if TOMB_LABELS.has(label):
		_tomb(label == "royal_tomb", style, region, variant, base)
		return
	if DENSE_LABELS.has(label):
		_dense_home(label, style, region, variant, base)
		return
	match style:
		Form.ROUND:
			_roundhouses(label, region, variant, base, rng)
		Form.LONG:
			_longhouses(label, region, variant, base, rng)
		Form.COURT:
			_courtyards(label, region, variant, base, rng)
		_:
			_tall_houses(label, region, variant, base, rng)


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
			if c.a < 0.5:
				continue  # Shadows and smoke.
			var best := _style_color(c)
			if best < 0:
				continue
			var from: Color = STYLE_FROM[best]
			var into: Color = to[best]
			var shade := (c.r + c.g + c.b) / maxf(from.r + from.g + from.b, 0.01)
			base.set_pixel(x, y, Color(clampf(into.r * shade, 0.0, 1.0), clampf(into.g * shade, 0.0, 1.0),
					clampf(into.b * shade, 0.0, 1.0), c.a))


## Which of STYLE_FROM's colours `c` is one of (within 0.12, or a little lighter or darker),
## or -1 for none, or for one of STYLE_KEPT's.
func _style_color(c: Color) -> int:
	if STYLE_KEPT.any(func(kept: Color) -> bool: return kept.is_equal_approx(c)):
		return -1
	var best := -1
	var best_distance := 0.12
	for k in STYLE_FROM.size():
		var from: Color = STYLE_FROM[k]
		var distance := Vector3(c.r - from.r, c.g - from.g, c.b - from.b).length()
		if distance < best_distance:
			best_distance = distance
			best = k
	return best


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
		"keep_ruin":
			_keep_ruin(base, rng, variant)
		"mill_ruin":
			_mill_ruin(base, rng, variant)
		"dock_ruin":
			_dock_ruin(base, rng, variant)
		"brickworks":
			_brickworks(base, variant)
		"oil_press":
			_oil_press(base, rng, variant)
		"sawmill":
			_sawmill(base, variant)
		"fulling_mill":
			_fulling_mill(base, variant)
		"hammer_mill":
			_hammer_mill(base, variant)
		"horse_mill":
			_horse_mill(base, variant)
		"grove":
			_grove(base, rng, variant)
		"sacred_pool":
			_sacred_pool(base, rng, variant)
		"carved_poles":
			_carved_poles(base, rng, variant)
		"cairn":
			_cairn(base, rng, variant)
		"altar":
			_altar(base, variant)
		"barrow":
			_barrow(base, variant)
		"fountain":
			_fountain(base, variant)
		"statue":
			_statue(base, variant)
		"monument":
			_monument(base, variant)
		_:
			push_error("No drawing for sprite row " + row_name)


# --- A temple's sacred place (Modules), by its faith's spirit ------------------------------------

## A sacred grove: dark evergreens, old and young, round a flat offering stone, ribbons tied to
## their branches. It stands on the grass.
func _grove(base: Image, rng: RandomNumberGenerator, variant: int) -> void:
	var trees := [[3, 13, 3, 9], [12, 12, 3, 10], [8, 9, 3, 8], [5, 18, 2, 6], [12, 19, 2, 5]]
	if variant % 2 == 1:
		trees = [[4, 11, 3, 9], [11, 10, 3, 9], [2, 18, 2, 6], [13, 18, 2, 7], [8, 8, 2, 6]]
	trees.sort_custom(func(a: Array, b: Array) -> bool: return int(a[1]) < int(b[1]))  # Back to front.
	# The offering stone in the middle, flowers laid on it.
	_shadow(base, Vector2i(8, 17), 3.0, 1.0, 0.2)
	_line(base, Vector2i(6, 16), Vector2i(10, 16), STONE_LIGHT)
	_line(base, Vector2i(6, 17), Vector2i(10, 17), STONE)
	_paint(base, 7, 15, PETALS[variant % PETALS.size()])
	_paint(base, 9, 15, PETALS[(variant + 2) % PETALS.size()])
	for tree: Array in trees:
		var x: int = tree[0]
		var foot: int = tree[1] + 2
		var half: int = tree[2]
		var high: int = tree[3]
		_shadow(base, Vector2i(x + 1, foot), half + 1.0, 1.0, 0.22)
		_paint(base, x, foot, TRUNK_DARK)
		_paint(base, x, foot - 1, TRUNK)
		for y in range(foot - 1 - high, foot - 1):
			# A round-topped cone of dark needles, lit on its left.
			var t := float(y - (foot - 1 - high)) / high
			var reach := half * minf(sqrt(t) * 1.15, 1.0)
			for dx in range(-roundi(reach), roundi(reach) + 1):
				var color := PINE_LIGHT if dx < -reach * 0.3 else (PINE if dx < reach * 0.4 else PINE_DARK)
				if rng.randf() < 0.1:
					color = PINE_OUTLINE
				_paint(base, x + dx, y, color)
	# Ribbons tied to the branches.
	_paint(base, trees[0][0] + 1, trees[0][1] - 2, BANNER)
	_paint(base, trees[1][0] - 1, trees[1][1] - 1, DYES[variant % DYES.size()])


## A sacred pool: still water in a ring of stones, an offering of gold glinting at its bottom,
## and at its head a stone basin or a carved post. It lies on the grass.
@warning_ignore("integer_division")
func _sacred_pool(base: Image, rng: RandomNumberGenerator, variant: int) -> void:
	var center := Vector2(8.0, 17.0 + variant % 2)
	var rx := 5.5 - (variant / 2) * 0.5
	var ry := 3.0
	for y in range(9, CELL.y):
		for x in CELL.x:
			var offset := Vector2((x + 0.5 - center.x) / rx, (y + 0.5 - center.y) / ry)
			var d := offset.length()
			if d <= 0.82:
				_paint(base, x, y, DITCH_WATER_DARK if offset.y < -0.35 else DITCH_WATER)  # In the bank's shade.
			elif d <= 1.12:
				var stone := STONE_LIGHT if offset.y < 0.0 else STONE
				if rng.randf() < 0.25:
					stone = STONE_DARK
				_paint(base, x, y, stone)
	_paint(base, roundi(center.x) + 1, roundi(center.y), FOAM)  # The light on the water,
	_paint(base, roundi(center.x) - 2, roundi(center.y) + 1, GOLD)  # and gold under it.
	if variant % 2 == 0:
		# A stone basin on a step at its head, for drawing the water.
		_line(base, Vector2i(6, 12), Vector2i(9, 12), STONE_LIGHT)
		_line(base, Vector2i(6, 13), Vector2i(9, 13), STONE)
		_paint(base, 7, 12, WELL_WATER)
		_paint(base, 8, 12, WELL_WATER)
	else:
		# A carved post at its head, painted.
		for y in range(8, 15):
			_paint(base, 8, y, TRUNK_LIGHT if y % 3 != 0 else TRUNK_DARK)
		_paint(base, 9, 9, OCHRE_PAINT)
		_paint(base, 7, 11, OCHRE_PAINT)


## Carved poles: tall posts carved in bands and painted, each topped with a head (a face,
## horns, a wolf's ears, a horse's head: _pole_head), two or three of them in a row.
@warning_ignore("integer_division")
func _carved_poles(base: Image, rng: RandomNumberGenerator, variant: int) -> void:
	var poles := [[4, 6], [8, 3], [12, 7]] if variant % 2 == 0 else [[5, 4], [11, 5]]
	for k in poles.size():
		var x: int = poles[k][0]
		var top: int = poles[k][1] + variant / 2
		_shadow(base, Vector2i(x + 1, 21), 2.0, 0.8, 0.22)
		for y in range(top, 21):
			_paint(base, x, y, TRUNK_LIGHT if (y - top) % 4 != 3 else TRUNK_DARK)
			_paint(base, x + 1, y, TRUNK if (y - top) % 4 != 3 else TRUNK_DARK)
		for y in range(top + 3, 20, 4):
			_paint(base, x + (y / 4) % 2, y, OCHRE_PAINT)  # Painted bands.
		_pole_head(base, x, top, (k + variant) % 4)
	_paint(base, 2, 21, STONE)  # Stones packed round their feet.
	_paint(base, 14, 21, STONE_LIGHT)


## The head carved on top of a pole whose top is at (x, top), two pixels wide: a face, horns,
## a wolf's ears, or a horse's head, by `kind`.
func _pole_head(base: Image, x: int, top: int, kind: int) -> void:
	match kind:
		0:
			_paint(base, x, top + 1, CHAR)  # Eyes.
			_paint(base, x + 1, top + 1, CHAR)
			_line(base, Vector2i(x - 1, top), Vector2i(x + 2, top), TRUNK_DARK)
		1:
			_paint(base, x - 1, top - 1, STONE_LIGHT)  # Horns.
			_paint(base, x - 1, top - 2, STONE_LIGHT)
			_paint(base, x + 2, top - 1, STONE_LIGHT)
			_paint(base, x + 2, top - 2, STONE_LIGHT)
		2:
			_paint(base, x, top - 1, TRUNK_DARK)  # Ears.
			_paint(base, x + 1, top - 1, TRUNK_DARK)
			_paint(base, x, top + 1, OCHRE_PAINT)
		_:
			_line(base, Vector2i(x + 1, top - 2), Vector2i(x + 3, top - 1), TRUNK)  # A horse's head.
			_paint(base, x + 3, top, TRUNK_DARK)
			_paint(base, x + 1, top - 2, TRUNK_DARK)


## A cairn: a heap of stones piled to a point, a tall stone set on top, and cloths tied to a
## cord strung down from it, bright against the grey.
@warning_ignore("integer_division")
func _cairn(base: Image, rng: RandomNumberGenerator, variant: int) -> void:
	var foot := 21
	var high := 9 + variant % 2 * 2
	var half := 5.5 - (variant / 2) * 0.5
	_shadow(base, Vector2i(9, foot), half + 1.5, 1.4, 0.25)
	for y in range(foot - high, foot + 1):
		var reach := half * float(y - (foot - high) + 1) / float(high + 1)
		for x in range(_from(8.0, reach), _to(8.0, reach) + 1):
			# Rounded stones in courses, dark between them, lit on the left.
			var row := (foot - y) / 2
			var joint := (x + row * 2) % 3 == 0 or (foot - y) % 2 == 1 and _noise(x, y) < 0.4
			var color := STONE_DARK if joint else (STONE_LIGHT if x < 8 else STONE)
			if rng.randf() < 0.08:
				color = Color8(132, 146, 104)  # Lichen.
			_paint(base, x, y, color)
	var top := foot - high - 1
	_line(base, Vector2i(7, top - 3), Vector2i(7, top), STONE_LIGHT)  # The standing stone on top.
	_line(base, Vector2i(8, top - 2), Vector2i(8, top), STONE)
	for k in 4:  # Cloths on a cord from its top.
		var x := 9 + k
		var y := top + k
		_paint(base, x, y, [BANNER, DYES[0], DYES[2], FOAM][(k + variant) % 4])


## A fire altar: a block of stone on two steps, a bowl of fire burning on it, its flames
## flickering (four frames, as a camp's fire), and a disc of the sun raised on a post behind.
func _altar(base: Image, frame: int) -> void:
	_shadow(base, Vector2i(8, 21), 6.0, 1.4, 0.25)
	_line(base, Vector2i(2, 21), Vector2i(13, 21), STONE_DARK)  # The steps.
	_line(base, Vector2i(3, 20), Vector2i(12, 20), STONE)
	for y in range(15, 20):
		for x in range(4, 12):
			_paint(base, x, y, STONE_LIGHT if x < 7 else (STONE if x < 10 else STONE_DARK))
	_line(base, Vector2i(4, 17), Vector2i(11, 17), OCHRE_PAINT)  # A painted band round it.
	# The sun's disc on its post, behind.
	_line(base, Vector2i(12, 6), Vector2i(12, 14), TRUNK_DARK)
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			_paint(base, 12 + dx, 4 + dy, GOLD if dx + dy < 1 else GOLD_DARK)
	# The bowl, and its fire.
	_line(base, Vector2i(5, 14), Vector2i(10, 14), CHAR)
	_line(base, Vector2i(6, 13), Vector2i(9, 13), STONE_DARK)
	_paint(base, 7, 13, EMBER)
	var heights: Array = [[4, 6, 3], [5, 4, 5], [3, 6, 4], [5, 5, 3]][frame]
	for k in 3:
		var x := 6 + k
		for h in heights[k]:
			var y: int = 12 - h
			var color: Color = FLAME[0] if h < 2 else (FLAME[1] if h < heights[k] - 1 else FLAME[2])
			_paint(base, x + (1 if h > 2 and (frame + k) % 2 == 0 else 0), y, color)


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
	_mill_wheel(base, Vector2(12.0, foot - 4.0), frame)
	_churned(base, 9, foot + 1, frame)


## A mill's wheel turning at `hub`: a rim, four spokes, and paddles round it, turned a little
## further in each of four frames.
func _mill_wheel(base: Image, hub: Vector2, frame: int) -> void:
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


## The water churned white under a mill's wheel, from x `from` to the cell's edge at y.
func _churned(base: Image, from: int, y: int, frame: int) -> void:
	for x in range(from, 16):
		if (x + frame) % 3 != 0:
			_paint(base, x, y, FOAM)


## A brickworks: a bottle kiln of brick, its fire glowing at its mouth and smoke curling from
## its neck, stacks of new bricks beside it and roof tiles drying in rows; in each of four
## frames the smoke has drifted on.
@warning_ignore("integer_division")
func _brickworks(base: Image, frame: int) -> void:
	var foot := 21
	_shadow(base, Vector2i(8, foot), 7.5, 1.5, 0.25)
	# The kiln: a broad drum that narrows to a neck.
	for y in range(foot - 13, foot + 1):
		var up := float(foot - y)
		var half := 4.0 if up < 7.0 else maxf(4.0 - (up - 7.0) * 0.5, 1.5)
		for x in range(_from(5.0, half), _to(5.0, half) + 1):
			var color := TILE_ROOF if x + 0.5 < 5.0 - half * 0.2 else TILE_ROOF_SHADE
			if y % 2 == 0 and (x + y / 2) % 3 == 0:
				color = TILE_ROOF_DARK  # The courses of brick.
			_paint(base, x, y, color)
	for x in range(4, 7):
		_paint(base, x, foot - 13, TILE_ROOF_DARK)  # The neck's rim.
	_door(base, 4, foot, 3, 2, CHAR, true)
	_paint(base, 4, foot, FLAME[1])
	_paint(base, 5, foot, EMBER)
	_paint(base, 5, foot - 1, FLAME[0])
	# Bricks stacked to dry: two piles, mortar-pale gaps between the courses.
	for pile: int in [10, 13]:
		for y in range(foot - 4, foot + 1):
			for x in range(pile, pile + 3):
				_paint(base, x, y, DAUB_SHADE if y % 2 == 0 and x == pile + (y / 2) % 2 \
						else (TILE_ROOF if x < pile + 2 else TILE_ROOF_SHADE))
	# Tiles drying in a row in front.
	for x in range(9, 16, 2):
		_paint(base, x, foot + 2, TILE_ROOF)
		_paint(base, x + 1, foot + 2, TILE_ROOF_DARK)
	for k in 8:
		var y := foot - 14 - k
		var x := 5 + roundi(sin((k + frame * 2.0) * 0.8) * minf(k * 0.4, 1.6))
		var alpha := clampf(0.8 - k * 0.09, 0.1, 1.0)
		_paint(base, x, y, Color(SMOKE, alpha))
		if k >= 3:
			_paint(base, x + 1, y, Color(SMOKE, alpha * 0.6))


## An oil press: an open shed of timber under thatch, a press beam inside lowered on its post
## and weighted with a stone, a stone basin below it gleaming with oil, and jars of oil set by
## it (mirrored by variant).
func _oil_press(base: Image, rng: RandomNumberGenerator, variant: int) -> void:
	var flip := variant % 2 == 1
	var foot := 21
	_shadow(base, Vector2i(8, foot), 7.5, 1.5, 0.25)
	var image := Image.create_empty(CELL.x, CELL.y, false, Image.FORMAT_RGBA8)
	for x: int in [1, 10]:
		_line(image, Vector2i(x, foot - 8), Vector2i(x, foot), TIMBER_DARK if x == 10 else TIMBER)  # Posts.
	for y in range(foot - 12, foot - 8):
		var inset := foot - 9 - y
		for x in range(inset - 1, 13 - inset):
			_paint(image, x, y, THATCH_DARK if y == foot - 9 else (THATCH if x < 6 else THATCH_SHADE))
	_line(image, Vector2i(3, foot - 6), Vector2i(3, foot), TIMBER_DARK)  # The press's post,
	_line(image, Vector2i(2, foot - 5), Vector2i(12, foot - 3), TIMBER)  # its beam,
	_paint(image, 12, foot - 2, STONE)  # and the stone weighting it.
	_paint(image, 13, foot - 2, STONE_DARK)
	_paint(image, 12, foot - 1, STONE_DARK)
	_paint(image, 13, foot - 1, STONE_DARK)
	for x in range(4, 9):
		_paint(image, x, foot, STONE if x > 4 else STONE_LIGHT)  # The basin,
		if x > 4 and x < 8:
			_paint(image, x, foot - 1, GOLD_DARK)  # the oil in it.
	_paint(image, 6, foot - 2, CRATE_LIGHT)  # The fruit being pressed.
	_paint(image, 7, foot - 2, CRATE)
	for jar in 2 + rng.randi_range(0, 1):
		var x: int = [9, 11, 14][jar]
		var y := foot + 1 if jar == 2 else foot + 2
		_line(image, Vector2i(x, y - 3), Vector2i(x, y), OCHRE_PAINT)  # A jar, its neck dark.
		_paint(image, x, y - 4, CHAR)
		_paint(image, x + 1, y - 2, OCHRE_PAINT.darkened(0.25))
		_paint(image, x + 1, y - 1, OCHRE_PAINT.darkened(0.25))
	if flip:
		image.flip_x()
	base.blend_rect(image, Rect2i(Vector2i.ZERO, CELL), Vector2i.ZERO)


## A sawmill: a mill house of planks under shingles by the stream, its wheel turning, a saw
## blade in its frame at the open end rising and falling, logs waiting before it and sawn
## planks stacked beside them; in each of four frames the wheel has turned on and the saw has
## moved.
func _sawmill(base: Image, frame: int) -> void:
	var foot := 21
	_shadow(base, Vector2i(7, foot), 6.5, 1.4, 0.25)
	_wall(base, 1, 9, foot - 7, foot, Walling.PLANKS)
	_side_roof(base, 0, 10, foot - 12, foot - 7, Roofing.SHINGLES, false, 2)
	_line(base, Vector2i(6, foot - 6), Vector2i(6, foot), TIMBER_DARK)  # The saw's frame, in the open end,
	_line(base, Vector2i(8, foot - 6), Vector2i(8, foot), TIMBER_DARK)
	var blade: int = foot - 5 + [0, 1, 2, 1][frame]
	for y in range(foot - 6, foot + 1):
		_paint(base, 7, y, STEEL if y >= blade and y <= blade + 3 else CHAR)  # and its blade.
	for k in 3:
		_line(base, Vector2i(0, foot + 1 - k), Vector2i(4, foot + 1 - k), TRUNK if k % 2 == 0 else TRUNK_LIGHT)  # Logs,
		_paint(base, 0, foot + 1 - k, TRUNK_DARK)
	_line(base, Vector2i(2, foot + 2), Vector2i(7, foot + 2), TRUNK_LIGHT)  # and sawn planks.
	_paint(base, 8, foot + 1, CRATE_LIGHT)  # Sawdust.
	_mill_wheel(base, Vector2(12.0, foot - 4.0), frame)
	_churned(base, 9, foot + 1, frame)


## A fulling mill: a mill house of stone under thatch by the stream, its wheel turning (it
## drives the hammers that pound the cloth), and cloth stretched to dry on a tenter frame
## before it; in each of four frames the wheel has turned on.
@warning_ignore("integer_division")
func _fulling_mill(base: Image, frame: int) -> void:
	var foot := 21
	_shadow(base, Vector2i(7, foot), 6.5, 1.4, 0.25)
	for y in range(foot - 7, foot + 1):
		for x in range(3, 10):
			var color := STONE_LIGHT if x < 5 else (STONE if x < 8 else STONE_DARK)
			if (y - foot) % 3 == 0 or (x + (y / 3) * 2) % 4 == 0:
				color = color.darkened(0.12)  # Courses and joints.
			_paint(base, x, y, color)
	_door(base, 5, foot, 3, 2, TIMBER_DARK)
	for y in range(foot - 12, foot - 7):
		var row := y - (foot - 12)
		for x in range(2 + (4 - row) / 2, 11 - (4 - row) / 2):
			_paint(base, x, y, THATCH if y < foot - 9 else THATCH_SHADE)
	# The tenter frame: two posts, rails, and cloth stretched between them.
	_line(base, Vector2i(0, foot - 6), Vector2i(0, foot + 1), TIMBER_DARK)
	_line(base, Vector2i(3, foot - 5), Vector2i(3, foot + 2), TIMBER_DARK)
	for y in range(foot - 5, foot + 1):
		for x in range(1, 3):
			_paint(base, x, y, DYES[0] if y < foot - 2 else WAX)
	_mill_wheel(base, Vector2(12.0, foot - 4.0), frame)
	_churned(base, 9, foot + 1, frame)


## A hammer mill: a forge of stone by the stream, its chimney smoking and its hearth aglow,
## its wheel turning the shaft that lifts the hammer; the hammer's helve out at its side rises
## and falls on the anvil in each of four frames.
@warning_ignore("integer_division")
func _hammer_mill(base: Image, frame: int) -> void:
	var foot := 21
	_shadow(base, Vector2i(7, foot), 6.5, 1.4, 0.25)
	_wall(base, 3, 9, foot - 7, foot, Walling.STONE)
	_side_roof(base, 2, 10, foot - 11, foot - 7, Roofing.SLATE, false, 2)
	_wall(base, 4, 5, foot - 14, foot - 10, Walling.STONE)  # The chimney,
	_paint(base, 4, foot - 15, Color(SMOKE, 0.7))  # smoking.
	_paint(base, 5, foot - 17, Color(SMOKE, 0.45))
	_door(base, 6, foot, 3, 2, CHAR)
	_paint(base, 6, foot, FLAME[1])  # The hearth, through the door.
	_paint(base, 7, foot, EMBER)
	# The hammer: its helve pivoting on a post, its head over the anvil.
	_line(base, Vector2i(2, foot - 4), Vector2i(2, foot), TIMBER_DARK)
	var lift: int = [0, 1, 2, 1][frame]
	_line(base, Vector2i(3, foot - 4), Vector2i(0, foot - 3 - lift), TIMBER)
	_paint(base, 0, foot - 2 - lift, IRON)
	_paint(base, 1, foot - 2 - lift, IRON)
	_line(base, Vector2i(0, foot + 1), Vector2i(2, foot + 1), IRON)  # The anvil.
	_mill_wheel(base, Vector2(12.0, foot - 4.0), frame)
	_churned(base, 9, foot + 1, frame)


## A horse mill: a round mill house of daub under a cone of thatch, and beside it a horse
## walking its track round the post that turns the millstones, harnessed to the sweep; in
## each of four frames the horse has gone a quarter of the way round (behind the house when
## it's round the back).
func _horse_mill(base: Image, frame: int) -> void:
	var foot := 20
	_shadow(base, Vector2i(8, foot + 1), 7.5, 2.0, 0.25)
	var post := Vector2(11.5, foot - 0.5)
	for step in 32:
		var at := post + Vector2(cos(step * TAU / 32.0) * 3.5, sin(step * TAU / 32.0) * 1.5)
		_paint(base, roundi(at.x), roundi(at.y + 1.0), TURF_EARTH)  # The track, worn bare.
	var angle := frame * PI / 2.0 + PI / 4.0
	var behind := sin(angle) < 0.0
	if behind:
		_harnessed(base, post, angle)
	_wall(base, 1, 8, foot - 7, foot, Walling.DAUB, true)
	_cone(base, 4.5, foot - 15, foot - 7, 5.0, Roofing.STRAW, false, 0.9)
	_door(base, 4, foot, 3, 2, TIMBER_DARK)
	_line(base, Vector2i(post.floor()), Vector2i(roundi(post.x - 0.5), roundi(post.y) - 3), TIMBER_DARK)  # The post.
	if not behind:
		_harnessed(base, post, angle)


## A horse mill's sweep from its post at `post` out to its horse, a grey, at `angle` round its
## track, facing the way it walks (right along the front, left round the back).
func _harnessed(base: Image, post: Vector2, angle: float) -> void:
	var horse := post + Vector2(cos(angle) * 3.5, sin(angle) * 1.5)
	_line(base, Vector2i(roundi(post.x - 0.5), roundi(post.y) - 2), Vector2i(horse.round()) + Vector2i(0, -1), TIMBER)
	var hx := roundi(horse.x)
	var hy := roundi(horse.y)
	var facing := 1 if sin(angle) > 0.0 else -1
	for dx in range(-1, 2):
		_paint(base, hx + dx, hy, STONE_LIGHT)  # Its body,
	_paint(base, hx - 1, hy + 1, STONE_DARK)  # legs,
	_paint(base, hx + 1, hy + 1, STONE_DARK)
	_paint(base, hx + facing, hy - 1, STONE)  # head,
	_paint(base, hx + facing * 2, hy - 1, STONE)
	_paint(base, hx - facing * 2, hy, STONE_DARK)  # and tail.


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


## A temple rebuilt in stone: a raised stone platform, columns across its front, and a
## pediment roof of red tiles (steeper, if `steep`), the spirit's sign on its ridge (horns,
## a sun, a bar or a staff, by variant).
func _stone_temple(base: Image, rng: RandomNumberGenerator, variant: int, steep := false) -> void:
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
	var top := 3 if steep else 6
	for y in range(top, 12):
		var reach := (y - top) * (0.9 if steep else 1.35) + 1.0
		for x in range(roundi(8 - reach), roundi(8 + reach) + 1):
			var color := TILE_ROOF if x < 8 else TILE_ROOF_SHADE
			if steep and y % 2 == 1 and x % 2 == 0:
				color = TILE_ROOF_DARK  # Rows of slates.
			_paint(base, x, y, color)
	_line(base, Vector2i(1, 11), Vector2i(14, 11), STONE)
	var sign := top - 1
	match variant:
		0:
			_paint(base, 7, sign - 1, OCHRE_PAINT)
			_paint(base, 9, sign - 1, OCHRE_PAINT)
			_paint(base, 8, sign, OCHRE_PAINT)
		1:
			_paint(base, 8, sign - 1, OCHRE_PAINT)
			_paint(base, 7, sign, OCHRE_PAINT)
			_paint(base, 9, sign, OCHRE_PAINT)
		2:
			_line(base, Vector2i(6, sign), Vector2i(10, sign), STONE_DARK)
			_paint(base, 8, sign - 1, STONE_DARK)
		_:
			_paint(base, 8, sign - 1, STONE_DARK)
			_paint(base, 8, sign, STONE_DARK)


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


## What's left of a stone keep: the stumps of its walls round a floor of rubble, a corner
## still standing tall (on the left or the right) with an arrow slit in it, stones fallen
## about it, weeds; in some, its banner's pole fallen, a rag of the banner still on it.
func _keep_ruin(base: Image, rng: RandomNumberGenerator, variant: int) -> void:
	_seed = rng.randi()
	_parts.clear()
	_shadow(base, Vector2i(8, 21), 7.0, 1.4, 0.2)
	var left := 2
	var right := 13
	var back := 17
	for y in range(back + 1, 21):
		for x in range(left + 1, right):
			var roll := rng.randf()
			_paint(base, x, y, STONE_DARK if roll < 0.3 else (STONE if roll < 0.45 else Color(0, 0, 0, 0.3)))
	for x in range(left, right + 1):
		_stub(base, x, back, rng.randi_range(2, 5), Walling.STONE, x < 7)
	for y in range(back + 1, 21):
		_stub(base, left, y, rng.randi_range(2, 4), Walling.STONE, true)
		_stub(base, right, y, rng.randi_range(1, 3), Walling.STONE, false)
	for x in range(left, right + 1):
		if x < 6 or x > 9:
			_stub(base, x, 21, rng.randi_range(1, 2), Walling.STONE, x < 7)
	var corner := left if variant % 2 == 0 else right - 2
	for dx in 3:
		_stub(base, corner + dx, back, 12 - dx * 2 - rng.randi_range(0, 1), Walling.STONE, corner + dx < 7)
	_paint(base, corner + 1, back - 7, CHAR)
	_paint(base, corner + 1, back - 6, CHAR)
	for k in 5:
		_paint(base, rng.randi_range(0, 15), rng.randi_range(20, 23), STONE_LIGHT if k % 2 == 0 else STONE)
	if variant >= 2:
		_line(base, Vector2i(3, 22), Vector2i(12, 19), TRUNK_DARK)
		_paint(base, 11, 18, BANNER_SHADE)
		_paint(base, 12, 18, BANNER)
	_weeds(base, rng, 5, Rect2i(0, 12, CELL.x, 12))


## What's left of a mill: the stumps of its stone walls, its millstone fallen among them, and
## broken timbers (of a wheel, or of sails and their cloth), weeds coming up.
func _mill_ruin(base: Image, rng: RandomNumberGenerator, variant: int) -> void:
	_seed = rng.randi()
	_parts.clear()
	var flip := variant % 2 == 1
	var left := 5 if flip else 1
	_ruin_box(base, rng, {"plan": Plan.BOX, "left": left, "right": left + 9, "foot": 21, "eave": 13,
			"walling": Walling.STONE, "tiled": false, "dome": false})
	var stone := Vector2(2.5 if flip else 13.0, 19.5)
	for y in range(17, 23):
		for x in range(0, 16):
			var offset := Vector2((x + 0.5 - stone.x) / 2.2, (y + 0.5 - stone.y) / 2.4)
			if offset.length() <= 1.0:
				_paint(base, x, y, STONE_LIGHT if offset.x < -0.2 else STONE)
	_paint(base, floori(stone.x), floori(stone.y), CHAR)  # The millstone's eye.
	if variant < 2:
		var hub := Vector2(7.0, 16.0)
		for step in 9:
			var at := hub + Vector2.from_angle(PI * 0.15 + step * PI * 0.09) * 3.5
			_paint(base, roundi(at.x), roundi(at.y), TIMBER_DARK)  # What's left of the wheel's rim.
		_line(base, Vector2i(hub), Vector2i(roundi(hub.x + 3), roundi(hub.y + 2)), TIMBER)
	else:
		_line(base, Vector2i(2, 14), Vector2i(12, 20), TIMBER_DARK)  # A fallen sail's arm,
		for k in 4:
			_paint(base, 3 + k * 2, 14 + k + 1, SAIL)  # its cloth in rags.
	_weeds(base, rng, 4, Rect2i(0, 12, CELL.x, 12))


## What's left of a dock: rotten piles standing out of the water in two rows, a few boards
## still across them, the rest fallen in, weed on the piles.
func _dock_ruin(base: Image, rng: RandomNumberGenerator, variant: int) -> void:
	_shadow(base, Vector2i(8, 21), 7.0, 1.4, 0.15)
	for row: Vector2i in [Vector2i(16, 2), Vector2i(21, 4)]:
		for x: int in [1, 5, 10, 14]:
			var height := row.y - rng.randi_range(0, 2)
			_line(base, Vector2i(x, row.x - height + 1), Vector2i(x, row.x), TRUNK_DARK)
			_paint(base, x, row.x - height + 1, CHAR)
			_paint(base, x, row.x, BUSH_DARK)
	for y in range(16, 21):
		if rng.randf() < 0.45:
			var from := rng.randi_range(1, 7)
			for x in range(from, from + rng.randi_range(3, 7)):
				if x < 15:
					_paint(base, x, y, DECK if x % 3 != 0 else DECK_GAP)
	if variant % 2 == 0:
		_line(base, Vector2i(3, 22), Vector2i(9, 19), DECK_GAP)  # A board fallen in.
	else:
		_paint(base, 11, 21, BARREL_DARK)
		_paint(base, 12, 21, BARREL)
		_paint(base, 11, 20, BARREL_BAND)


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


# --- Roundhouses (Form.ROUND: thatch and timber) ---------------------------------------------

## Roundhouses, as thatch and timber builds: round walls of daub under cones of thatch on the
## grassland, domes of mud in the desert, and drums of fieldstone under steep cones of
## shingles in the mountains.
@warning_ignore("integer_division")
func _roundhouses(label: String, region: int, variant: int, base: Image, rng: RandomNumberGenerator) -> void:
	var desert := region == BuildingStyles.Region.DESERT
	var alpine := region == BuildingStyles.Region.ALPINE
	var roofing := Roofing.SHINGLES if alpine else Roofing.STRAW
	var walling := Walling.FIELDSTONE if alpine else Walling.DAUB
	match label:
		"tent":
			if desert:
				_felt_tent(base, variant)
			else:
				_cone_tent(base, variant, 3 if alpine else 5, alpine)
		"hut":
			if desert:
				_desert_hut(base, rng, variant * 3)
				_note(Plan.ROUND, 1, 14, 21, 17, Walling.MUD, false, true)
			elif alpine:
				_alpine_hut(base, rng, variant * 3)
				_note(Plan.ROUND, 2 + variant, 14 - variant, 21, 17, Walling.FIELDSTONE)
			else:
				_hut(base, rng, variant * 3)
				_note(Plan.ROUND, 2 + variant, 14 - variant, 20, 16, Walling.DAUB)
		"house":
			if desert:
				# A great dome of mud on a low drum, a knob on its top, a doorway in a painted
				# frame; vents round the dome's foot, or a window and smoke.
				_shadow(base, Vector2i(9, 21), 8.0, 1.6, 0.28)
				_wall(base, 1, 15, 17, 21, Walling.MUD, true)
				_dome(base, 8.5, 16, 6.5, 7.0)
				_paint(base, 8, 9, THATCH_DARK)
				var door := 7 if variant == 0 else 4
				_door(base, door, 21, 3)
				for y in range(18, 22):
					_paint(base, door - 1, y, OCHRE_PAINT)
					_paint(base, door + 2, y, OCHRE_PAINT)
				_line(base, Vector2i(door - 1, 18), Vector2i(door + 2, 18), OCHRE_PAINT)
				if variant == 0:
					_paint(base, 4, 15, CHAR)
					_paint(base, 12, 15, CHAR)
				else:
					_paint(base, 12, 19, CHAR)
					_smoke(base, 9, 7)
				_note(Plan.ROUND, 1, 15, 21, 16, Walling.MUD)
			else:
				# A great roundhouse: a low round wall under a tall cone of thatch (of shingles in
				# the mountains) coming down over it; a porch over the door, or smoke seeping up
				# through the roof.
				_shadow(base, Vector2i(8, 21), 8.5, 1.7, 0.3)
				var eave := 16 if alpine else 17
				_wall(base, 1, 14, eave, 21, walling, true)
				if alpine and variant == 1:
					_wall(base, 1, 14, eave, eave + 1, Walling.PLANKS)  # A ring of timber under the roof.
				_cone(base, 8.0, 2 if alpine else 4, eave, 8.0, roofing, false, 0.9)
				if variant == 0:
					_door(base, 7, 21, 3)
					_line(base, Vector2i(6, 19), Vector2i(6, 21), TIMBER_DARK)
					_line(base, Vector2i(9, 19), Vector2i(9, 21), TIMBER_DARK)
					_gable(base, 8.0, eave - 2, eave + 1, 2.5, roofing)
				else:
					_door(base, 10, 21, 3, 2, TIMBER_DARK)
					_smoke(base, 8, 1 if alpine else 2)
				_note(Plan.ROUND, 1, 14, 21, eave, walling)
		"stone_timber_house":
			if desert:
				# A drum of stone, a ring of palm timbers on it, a dome of mud over that with a
				# knob on top; an arched door and a window.
				_shadow(base, Vector2i(9, 21), 8.0, 1.6, 0.28)
				_wall(base, 1, 15, 17, 21, Walling.STONE, true)
				_wall(base, 2, 14, 15, 16, Walling.PLANKS, true)
				_dome(base, 8.5, 14, 6.0, 6.5)
				_paint(base, 8, 7, THATCH_DARK)
				_door(base, 7 if variant == 0 else 4, 21, 4, 3, CHAR, true)
				_paint(base, 12 if variant == 0 else 11, 19, CHAR)
				_note(Plan.ROUND, 1, 15, 21, 14, Walling.STONE)
			else:
				# A roundhouse walled in stone to its sills, timber above (logs in the mountains),
				# under a tall cone of thatch (of shingles), its door under a stone lintel; smoke
				# seeping from the top of some.
				_shadow(base, Vector2i(8, 21), 8.5, 1.7, 0.3)
				var eave := 15 if alpine else 16
				_wall(base, 1, 14, eave, 21, Walling.STONE, true)
				_wall(base, 1, 14, eave, eave + 2, Walling.LOGS if alpine else Walling.PLANKS, true)
				_cone(base, 8.0, 1 if alpine else 3, eave, 8.0, roofing, false, 0.9)
				var door := 7 if variant == 0 else 10
				_door(base, door, 21, 3, 2, TIMBER_DARK)
				_line(base, Vector2i(door - 1, 18), Vector2i(door + 2, 18), STONE_LIGHT)
				_paint(base, 4, 19, CHAR)
				if variant == 0:
					_smoke(base, 8, 0 if alpine else 1)
				_note(Plan.ROUND, 1, 14, 21, eave, Walling.STONE)
		"stone_house":
			if desert:
				# A drum of dressed stone under a dome of tiles, a finial on it, an arched door;
				# windows, or a window shuttered in paint.
				_shadow(base, Vector2i(9, 21), 7.5, 1.6, 0.3)
				_wall(base, 2, 14, 15, 21, Walling.STONE, true)
				_line(base, Vector2i(2, 15), Vector2i(14, 15), STONE_LIGHT)  # Its cornice.
				_dome(base, 8.5, 14, 5.5, 6.0, Roofing.TILES, true)
				_line(base, Vector2i(8, 6), Vector2i(8, 7), STONE_DARK)
				if variant == 0:
					_door(base, 7, 21, 4, 3, CHAR, true)
					_paint(base, 4, 18, CHAR)
					_paint(base, 12, 18, CHAR)
				else:
					_door(base, 4, 21, 4, 3, CHAR, true)
					_paint(base, 11, 18, CHAR)
					_paint(base, 12, 18, OCHRE_PAINT)
				_note(Plan.ROUND, 2, 14, 21, 14, Walling.STONE, true)
			else:
				# A round tower of a house: a drum of dressed stone under a cone of tiles (of
				# shingles in the mountains), an arched door, small windows; a finial on the
				# cone, or a chimney through it.
				_shadow(base, Vector2i(9, 21), 7.5, 1.6, 0.3)
				_wall(base, 2, 14, 15, 21, Walling.STONE, true)
				var apex := 1 if alpine else 4
				_cone(base, 8.5, apex, 15, 7.5, Roofing.SHINGLES if alpine else Roofing.TILES, true)
				_door(base, 7, 21, 4, 3, TIMBER_DARK, true)
				_paint(base, 4, 18, CHAR)
				_paint(base, 12, 18, CHAR)
				if variant == 0:
					_paint(base, 8, apex - 1, STONE_DARK)
				else:
					_line(base, Vector2i(11, apex + 3), Vector2i(11, apex + 6), STONE_LIGHT)
					_line(base, Vector2i(12, apex + 3), Vector2i(12, apex + 6), STONE)
					_smoke(base, 12, apex + 1)
				_note(Plan.ROUND, 2, 14, 21, 15, Walling.STONE, true)
		"temple":
			if desert:
				# A round temple of mud: a tall drum painted with a band of ochre, under a dome
				# with a lantern on top, the spirit's sign above it; an arched doorway.
				_shadow(base, Vector2i(9, 21), 7.5, 1.6, 0.28)
				_wall(base, 2, 14, 13, 21, Walling.MUD, true)
				for x in range(3, 14, 2):
					_paint(base, x, 15, OCHRE_PAINT)
				_dome(base, 8.5, 12, 6.5, 6.0)
				_wall(base, 7, 9, 4, 6, Walling.MUD)
				_paint(base, 8, 5, CHAR)  # The lantern's opening.
				_line(base, Vector2i(7, 3), Vector2i(9, 3), THATCH_SHADE)
				_spirit(base, 8, 2, variant)
				_door(base, 7, 21, 5, 3, CHAR, true)
				_note(Plan.ROUND, 2, 14, 21, 12, Walling.MUD)
			elif alpine:
				# A round temple of staves on a stone footing, under two cones of shingles, the
				# lower one cut off where the upper drum rises from it, carved heads at the eaves,
				# the spirit's sign on top.
				_shadow(base, Vector2i(9, 21), 7.5, 1.6, 0.28)
				for x in range(2, 15):
					_paint(base, x, 21, STONE if x % 2 == 0 else STONE_LIGHT)
				_wall(base, 2, 14, 14, 20, Walling.STAVES, true)
				_door(base, 7, 20, 4, 3, CHAR, true)
				_cone(base, 8.5, 5, 14, 7.5, roofing, false, 1.0, 9)
				_wall(base, 5, 11, 7, 8, Walling.STAVES)
				_cone(base, 8.5, 2, 7, 4.5, roofing)
				_paint(base, 1, 13, TRUNK_DARK)
				_paint(base, 15, 13, TRUNK_DARK)
				_spirit(base, 8, 1, variant)
				_note(Plan.ROUND, 2, 14, 21, 14, Walling.STAVES)
			else:
				# A round temple: a ring of posts under a tall cone of thatch bound round with a
				# band, the daub wall of its shrine within, its doorway's posts painted, the
				# spirit's sign on top.
				_shadow(base, Vector2i(9, 21), 8.0, 1.6, 0.3)
				for x in range(1, 16):
					_paint(base, x, 21, STONE if x % 2 == 0 else STONE_LIGHT)
				_wall(base, 2, 14, 15, 20, Walling.DAUB, true)
				_line(base, Vector2i(2, 15), Vector2i(14, 15), DAUB_SHADE)  # In the eaves' shadow.
				for x: int in [1, 4, 12, 15]:
					_line(base, Vector2i(x, 15), Vector2i(x, 20), TRUNK_DARK if x > 8 else TRUNK)
				_door(base, 7, 20, 4, 3)
				_line(base, Vector2i(6, 16), Vector2i(10, 16), OCHRE_PAINT)
				_line(base, Vector2i(6, 17), Vector2i(6, 20), OCHRE_PAINT)
				_line(base, Vector2i(10, 17), Vector2i(10, 20), OCHRE_PAINT)
				_cone(base, 8.5, 2, 15, 7.5, roofing, false, 0.85)
				for x in range(_from(8.5, 3.3), _to(8.5, 3.3) + 1):
					_paint(base, x, 8, THATCH_DARK)
				_spirit(base, 8, 1, variant)
				_note(Plan.ROUND, 1, 15, 21, 15, Walling.DAUB)
		"stone_temple":
			if desert:
				_desert_stone_temple(base, rng, variant * 3)
				_note(Plan.ROUND, 2, 13, 21, 14, Walling.STONE, true)
			elif alpine:
				# A round temple of stone, tall, a ring of narrow windows high in its wall, under a
				# steep cone of shingles; a finial on its tip, or a bell's opening in the cone.
				_shadow(base, Vector2i(9, 22), 7.5, 1.6, 0.3)
				for x in range(1, 16):
					_paint(base, x, 22, STONE_DARK)
				_wall(base, 2, 14, 12, 21, Walling.STONE, true)
				for x: int in [4, 8, 12]:
					_line(base, Vector2i(x, 14), Vector2i(x, 15), CHAR)
				_door(base, 7, 21, 4, 3, TIMBER_DARK, true)
				_cone(base, 8.5, 1, 12, 7.5, Roofing.SHINGLES, true)
				if variant == 0:
					_paint(base, 8, 0, STONE_DARK)
				else:
					_paint(base, 8, 6, CHAR)
					_line(base, Vector2i(7, 5), Vector2i(9, 5), TILE_ROOF_DARK)
				_note(Plan.ROUND, 2, 14, 21, 12, Walling.STONE, true)
			else:
				# A round temple of stone: a ring of columns on a stepped base round its dim shrine,
				# a beam round their tops, under a cone of tiles (or a dome), the spirit's sign
				# on top.
				_shadow(base, Vector2i(8, 22), 8.0, 1.6, 0.3)
				for x in range(0, 16):
					_paint(base, x, 22, STONE_DARK)
					_paint(base, x, 21, STONE if x % 2 == 0 else STONE_LIGHT)
				for y in range(13, 21):
					for x in range(1, 15):
						_paint(base, x, y, STONE_DARK)
				_door(base, 7, 20, 4)
				for x: int in [1, 3, 6, 9, 12, 14]:
					_line(base, Vector2i(x, 13), Vector2i(x, 20), STONE_LIGHT if x < 8 else STONE)
				_line(base, Vector2i(0, 12), Vector2i(15, 12), STONE_LIGHT)
				_line(base, Vector2i(1, 11), Vector2i(14, 11), STONE)
				if variant == 0:
					_cone(base, 8.0, 5, 10, 7.5, Roofing.TILES, true)
				else:
					_dome(base, 8.0, 10, 6.5, 5.5, Roofing.TILES, true)
				_spirit(base, 8, 4, variant + 2)
				_note(Plan.ROUND, 1, 14, 21, 10, Walling.STONE, true)
		"inn":
			if desert:
				# Two domes of mud joined, a small one behind a great one, an awning of cloth on
				# poles over the lit doorway, and the inn's sign.
				_shadow(base, Vector2i(8, 22), 8.0, 1.6, 0.3)
				_dome(base, 12.5, 19, 3.5, 6.0, Roofing.MUD, false, true)
				_paint(base, 13, 17, INN_GLOW)
				_dome(base, 5.5, 22, 5.5, 9.0, Roofing.MUD, false, true)
				_door(base, 5, 22, 3, 2, INN_GLOW)
				for x in range(1, 10):
					_paint(base, x, 17, TENT_HIDE if x % 2 == 0 else TENT_SHADE)
				_line(base, Vector2i(1, 18), Vector2i(1, 22), POLE)
				_line(base, Vector2i(9, 18), Vector2i(9, 22), POLE)
				_inn_sign(base, 10, 18, variant)
				_note(Plan.ROUND, 0, 11, 22, 18, Walling.MUD, false, true)
				_note(Plan.ROUND, 9, 15, 19, 16, Walling.MUD, false, true)
			else:
				# Two roundhouses joined, a small one behind a great one, lit within, the inn's sign
				# hung from the great one, smoke from its roof or its door open on the light.
				_shadow(base, Vector2i(8, 22), 8.5, 1.6, 0.3)
				_wall(base, 9, 15, 15, 19, walling, true)
				_cone(base, 12.5, 5 if alpine else 7, 15, 4.5, roofing)
				_paint(base, 13, 17, INN_GLOW)
				_wall(base, 0, 10, 18, 22, walling, true)
				_cone(base, 5.5, 4 if alpine else 6, 18, 6.5, roofing, false, 0.9)
				_door(base, 4, 22, 3, 2, INN_GLOW if variant == 0 else TIMBER_DARK)
				_paint(base, 8, 20, INN_GLOW)
				if variant == 1:
					_paint(base, 2, 20, INN_GLOW)
				else:
					_smoke(base, 5, 4 if alpine else 5)
				_inn_sign(base, 10, 19, variant + 1)
				_note(Plan.ROUND, 0, 10, 22, 18, walling)
				_note(Plan.ROUND, 9, 15, 19, 15, walling)
		"barn":
			if desert:
				# Two granaries of mud, tall beehives, hatches high up their sides, a ladder to
				# one; or a jar by them.
				_shadow(base, Vector2i(8, 21), 7.5, 1.6, 0.28)
				_dome(base, 11.5, 19, 3.5, 11.0, Roofing.MUD, false, true)
				_paint(base, 11, 11, CHAR)
				_paint(base, 12, 11, CHAR)
				_dome(base, 5.0, 21, 4.0, 12.0, Roofing.MUD, false, true)
				_paint(base, 4, 13, CHAR)
				_paint(base, 5, 13, CHAR)
				if variant == 0:
					_ladder(base, 9, 12, 21)
				else:
					_paint(base, 13, 21, DAUB_SHADE)
					_paint(base, 13, 20, DAUB)
					_paint(base, 13, 19, PLASTER)
				_note(Plan.ROUND, 1, 8, 21, 15, Walling.MUD, false, true)
				_note(Plan.ROUND, 8, 14, 19, 14, Walling.MUD, false, true)
			else:
				# A pair of granaries up on staddle stones, out of the damp and the rats' reach:
				# drums of wattle (of logs in the mountains) under cones of thatch (of shingles),
				# their hatches up a ladder; hay spilled, or the hatch shut.
				_shadow(base, Vector2i(8, 21), 8.0, 1.5, 0.25)
				var drum := Walling.LOGS if alpine else Walling.DAUB
				for x: int in [10, 13]:
					_staddle(base, x, 18)
				_wall(base, 9, 14, 11, 15, drum, true)
				_cone(base, 12.0, 4, 11, 4.0, roofing)
				for x: int in [3, 6]:
					_staddle(base, x, 20)
				_wall(base, 2, 7, 13, 17, drum, true)
				_cone(base, 5.0, 6, 13, 4.0, roofing)
				if variant == 0:
					_paint(base, 11, 13, CHAR)
					_paint(base, 12, 13, CHAR)
					_ladder(base, 10, 14, 21)
					for at: Vector2i in [Vector2i(8, 21), Vector2i(9, 21), Vector2i(8, 20), Vector2i(14, 21)]:
						_paint(base, at.x, at.y, HAY)
				else:
					_paint(base, 11, 13, TIMBER_DARK)
					_paint(base, 12, 13, TIMBER_DARK)
				_note(Plan.ROUND, 2, 7, 20, 13, drum)
				_note(Plan.ROUND, 9, 14, 18, 11, drum)


## A cone tent of hides on poles, the poles crossed above its smoke hole, seams down it, its
## door's flap tied back on one side or the other, a band painted round some; ringed with
## stones to hold it down in the mountains (`stones`).
func _cone_tent(base: Image, variant: int, apex: int, stones: bool) -> void:
	var foot := 20
	var center := 8.5
	_shadow(base, Vector2i(9, foot), 6.5, 1.6, 0.25)
	for y in range(apex, foot + 1):
		var reach := 0.4 + (y - apex) * 5.6 / float(foot - apex)
		for x in range(_from(center, reach), _to(center, reach) + 1):
			_paint(base, x, y, TENT_HIDE if x + 0.5 < center - reach * 0.2 else TENT_SHADE)
		if (y - apex) % 3 == 2:
			_paint(base, floori(center - reach * 0.55), y, TENT_DARK)  # A seam.
	if variant == 1:
		for x in range(4, 14, 2):
			_paint(base, x, foot - 4, OCHRE_PAINT)
	var door := 9 if variant == 0 else 7
	var side := 1 if variant == 0 else -1
	for y in range(foot - 4, foot + 1):
		_paint(base, door, y, TENT_DARK)
		if y >= foot - 2:
			_paint(base, door + side, y, CHAR)
	for at: Vector2i in [Vector2i(8, apex - 1), Vector2i(7, apex - 2), Vector2i(9, apex - 2), Vector2i(6, apex - 3),
			Vector2i(10, apex - 3)]:
		_paint(base, at.x, at.y, POLE)
	if stones:
		for x in range(3, 15, 2):
			_paint(base, x, foot, STONE_LIGHT if x < 8 else STONE)
	_note(Plan.ROUND, 3, 14, foot, foot, Walling.HIDE)


## A round tent of felt (of goat hair in the desert) on a lattice: a drum of it under a low cone,
## a crown ring at the top, a band girdling it; a painted door, or a flap.
func _felt_tent(base: Image, variant: int) -> void:
	var foot := 21
	_shadow(base, Vector2i(9, foot), 7.5, 1.6, 0.25)
	for y in range(foot - 4, foot + 1):
		for x in range(2, 15):
			if y == foot and (x == 2 or x == 14):
				continue
			_paint(base, x, y, TENT_HIDE if x < 6 else TENT_SHADE)
	for y in range(foot - 9, foot - 4):
		var reach := 2.5 + (y - (foot - 9)) * 1.3
		for x in range(_from(8.5, reach), _to(8.5, reach) + 1):
			_paint(base, x, y, TENT_SHADE if x + 0.5 < 8.5 - reach * 0.3 else TENT_DARK)
	_line(base, Vector2i(7, foot - 10), Vector2i(9, foot - 10), POLE)
	for x in range(2, 15):
		_paint(base, x, foot - 2, TENT_DARK)
	if variant == 0:
		_door(base, 7, foot, 3, 2, OCHRE_PAINT)
		_line(base, Vector2i(6, foot - 3), Vector2i(9, foot - 3), TIMBER)
	else:
		_door(base, 10, foot, 3, 2, CHAR)
		_paint(base, 9, foot - 2, TENT_SHADE)  # The flap, rolled up.
	_note(Plan.ROUND, 2, 14, foot, foot - 5, Walling.HIDE)


# --- Longhouses (Form.LONG: turf and tar) ----------------------------------------------------

## Longhouses, as turf and tar builds: long and low, their walls of tarred planks under great
## roofs of turf, carved boards crossed over their gables; in the desert, long houses of dark
## mud under flat roofs; in the mountains, on footings of fieldstone under steeper roofs.
@warning_ignore("integer_division")
func _longhouses(label: String, region: int, variant: int, base: Image, rng: RandomNumberGenerator) -> void:
	var desert := region == BuildingStyles.Region.DESERT
	var alpine := region == BuildingStyles.Region.ALPINE
	var timber := Walling.LOGS if alpine else Walling.PLANKS
	match label:
		"tent":
			if desert:
				_desert_tent(base, rng, variant * 3)
				_note(Plan.BOX, 1 + variant, 14, 21, 21, Walling.HIDE)
			else:
				_ridge_tent(base, variant, alpine)
		"hut":
			if desert:
				# A long low hut of dark mud under a flat roof of palm fronds, their ends sticking
				# out, the beams' ends under them; a door, a window, a water jar by some.
				_shadow(base, Vector2i(8, 21), 8.0, 1.5, 0.25)
				_wall(base, 1, 14, 16, 21, Walling.MUD)
				for x in range(0, 16):
					_paint(base, x, 15, THATCH if x < 8 else THATCH_SHADE)
					_paint(base, x, 14, THATCH_DARK if _noise(x, 14) < 0.4 else THATCH_SHADE)
				_paint(base, 0, 16, THATCH_DARK)
				_paint(base, 15, 16, THATCH_DARK)
				for x in range(3, 14, 3):
					_paint(base, x, 16, TIMBER_DARK)
				var door := 4 if variant == 0 else 9
				_door(base, door, 21, 3, 2, TIMBER_DARK)
				_paint(base, 15 - door - 1, 18, CHAR)
				if variant == 1:
					_paint(base, 13, 21, DAUB_SHADE)
					_paint(base, 13, 20, DAUB)
				_note(Plan.BOX, 1, 14, 21, 15, Walling.MUD)
			elif alpine:
				# A blackhouse: low thick walls of fieldstone under a rounded roof of turf held
				# down by ropes weighted with stones, smoke seeping up through it.
				_shadow(base, Vector2i(8, 21), 8.0, 1.5, 0.25)
				_wall(base, 1, 14, 17, 21, Walling.FIELDSTONE)
				_side_roof(base, 0, 15, 11, 16, Roofing.TURF, false, 3, 2)
				for x: int in [4, 8, 12]:
					_line(base, Vector2i(x, 12), Vector2i(x, 16), TIMBER_DARK)
					_paint(base, x, 17, STONE_LIGHT)
				var door := 5 if variant == 0 else 9
				_door(base, door, 21, 3, 2, TIMBER_DARK)
				if variant == 0:
					_smoke(base, 9, 9)
				_note(Plan.BOX, 1, 14, 21, 16, Walling.FIELDSTONE)
			else:
				# A long hut: low walls of tarred planks under a long roof of turf; a smoke hole in
				# its ridge, or a stack of logs by the wall.
				_shadow(base, Vector2i(8, 21), 8.0, 1.5, 0.25)
				_wall(base, 1, 14, 18, 21, Walling.PLANKS)
				_side_roof(base, 0, 15, 12, 17, Roofing.TURF, false, 3)
				var door := 5 if variant == 0 else 9
				_door(base, door, 21, 3)
				if variant == 0:
					_paint(base, 8, 12, CHAR)
					_smoke(base, 8, 10)
				else:
					for at: Vector2i in [Vector2i(2, 21), Vector2i(3, 21), Vector2i(4, 21), Vector2i(3, 20)]:
						_paint(base, at.x, at.y, TRUNK_LIGHT)
				_note(Plan.BOX, 1, 14, 21, 17, Walling.PLANKS)
		"house":
			if desert:
				# A long house of dark mud under a flat roof, a room built up on the roof at one
				# end, the beams' ends under the roofs, small windows and a door.
				_shadow(base, Vector2i(8, 21), 8.5, 1.5, 0.28)
				_wall(base, 0, 15, 15, 21, Walling.MUD)
				_flat_roof(base, 0, 15, 14)
				var room := 9 if variant == 0 else 0
				_wall(base, room, room + 6, 10, 13, Walling.MUD)
				_flat_roof(base, room, room + 6, 9, false, false)
				_paint(base, room + 3, 11, CHAR)
				_paint(base, room + 3, 12, CHAR)
				var door := 3 if variant == 0 else 11
				_door(base, door, 21, 3, 2, TIMBER_DARK)
				for x: int in [7, 13 - door]:
					_paint(base, x, 17, CHAR)
				_note(Plan.BOX, 0, 15, 21, 14, Walling.MUD)
			else:
				# A longhouse: long walls of tarred planks (of logs on fieldstone in the
				# mountains) under a great bowed roof of turf, carved boards crossed over its
				# gables, a smoke hole in its ridge; its door under a little porch roof; a shield
				# hung on the wall of some.
				_shadow(base, Vector2i(8, 21), 8.5, 1.6, 0.28)
				_wall(base, 0, 15, 16, 21, timber)
				if alpine:
					_wall(base, 0, 15, 19, 21, Walling.FIELDSTONE)
				var ridge := 5 if alpine else 8
				_side_roof(base, 0, 15, ridge, 16, Roofing.TURF, false, 3, 1)
				_finial(base, 3, ridge + 1, -1)
				_finial(base, 12, ridge + 1, 1)
				_paint(base, 7, ridge, CHAR)
				_paint(base, 8, ridge, CHAR)
				var door := 5 if variant == 0 else 9
				_door(base, door, 21, 3)
				_line(base, Vector2i(door - 1, 17), Vector2i(door + 2, 17), TIMBER_DARK)
				if variant == 0:
					_smoke(base, 8, ridge - 2)
					_paint(base, 12, 18, CHAR)
				else:
					for at: Vector2i in [Vector2i(3, 17), Vector2i(2, 18), Vector2i(4, 18), Vector2i(3, 19)]:
						_paint(base, at.x, at.y, OCHRE_PAINT)
					_paint(base, 3, 18, STONE_LIGHT)  # A shield on the wall, its boss.
				_note(Plan.BOX, 0, 15, 21, 16, timber)
		"stone_timber_house":
			if desert:
				# A long house, its ground floor of stone under a flat roof, an upper storey of palm
				# timber over part of it under its own, the beams' ends showing; a door, a window.
				_shadow(base, Vector2i(8, 21), 8.5, 1.5, 0.28)
				_wall(base, 0, 15, 16, 21, Walling.STONE)
				_flat_roof(base, 0, 15, 15, false, false)
				var upper := 2 if variant == 0 else 6
				_wall(base, upper, upper + 7, 11, 14, Walling.PLANKS)
				_flat_roof(base, upper, upper + 7, 10, false, true)
				_paint(base, upper + 2, 12, CHAR)
				_paint(base, upper + 5, 12, CHAR)
				_door(base, 12 if variant == 0 else 2, 21, 3, 2, TIMBER_DARK)
				_paint(base, 7, 18, CHAR)
				_note(Plan.BOX, 0, 15, 21, 15, Walling.STONE)
			else:
				# A longhouse on walls of stone as high as a man, planks above them (logs in the
				# mountains), under a great bowed roof of turf, carved boards crossed over its
				# gables, a smoke hole in its ridge; its door under a stone lintel.
				_shadow(base, Vector2i(8, 21), 8.5, 1.6, 0.28)
				_wall(base, 0, 15, 16, 21, Walling.STONE)
				_wall(base, 0, 15, 16, 18, timber)
				var ridge := 5 if alpine else 8
				_side_roof(base, 0, 15, ridge, 16, Roofing.TURF, false, 3, 1)
				_finial(base, 3, ridge + 1, -1)
				_finial(base, 12, ridge + 1, 1)
				_paint(base, 7, ridge, CHAR)
				_paint(base, 8, ridge, CHAR)
				var door := 5 if variant == 0 else 9
				_door(base, door, 21, 2, 2, TIMBER_DARK)
				_line(base, Vector2i(door - 1, 19), Vector2i(door + 2, 19), STONE_LIGHT)
				_paint(base, 12 if variant == 0 else 3, 20, CHAR)
				if variant == 0:
					_smoke(base, 8, ridge - 2)
				_note(Plan.BOX, 0, 15, 21, 16, Walling.STONE)
		"stone_house":
			if desert:
				# A long house of dressed stone, an arcade of three arches along its front,
				# windows over them, a flat roof with a stepped parapet; a stair up the side to
				# the roof in some.
				_shadow(base, Vector2i(8, 21), 8.5, 1.5, 0.28)
				_wall(base, 0, 15, 14, 21, Walling.STONE)
				for x in range(0, 16):
					_paint(base, x, 13, STONE_LIGHT)
					if x % 3 == 0:
						_paint(base, x, 12, STONE_LIGHT)
				for k in 3:
					_door(base, 2 + k * 4, 21, 4, 3, CHAR, true)
					_paint(base, 3 + k * 4, 16, CHAR)
				if variant == 1:
					_line(base, Vector2i(15, 21), Vector2i(12, 14), STONE_DARK)
				_note(Plan.BOX, 0, 15, 21, 13, Walling.STONE)
			else:
				# A long house of stone under a roof of slate (tiles), a chimney at each end of
				# its ridge, a door under a stone lintel, shuttered windows; a porch over the
				# door in some.
				_shadow(base, Vector2i(8, 21), 8.5, 1.6, 0.3)
				_wall(base, 0, 15, 15, 21, Walling.STONE)
				var ridge := 6 if alpine else 9
				_side_roof(base, 0, 15, ridge, 15, Roofing.SLATE, true, 3)
				for x: int in [3, 12]:
					_line(base, Vector2i(x, ridge - 3), Vector2i(x, ridge), STONE)
					_paint(base, x, ridge - 3, STONE_LIGHT)
				_smoke(base, 12, ridge - 5)
				_door(base, 7, 21, 3, 2, TIMBER_DARK)
				_line(base, Vector2i(6, 18), Vector2i(9, 18), STONE_LIGHT)
				_paint(base, 3, 18, CHAR)
				_paint(base, 4, 18, TIMBER)
				_paint(base, 12, 18, CHAR)
				_paint(base, 11, 18, TIMBER)
				if variant == 1:
					_gable(base, 8.0, 15, 17, 2.5, Roofing.SLATE, true)
				_note(Plan.BOX, 0, 15, 21, 15, Walling.STONE, true)
		"temple":
			if desert:
				# A long hall of mud behind a portico of pillars, a painted frieze over them, a
				# flat roof with a crenellated parapet, the spirit's sign over the middle.
				_shadow(base, Vector2i(8, 21), 8.0, 1.6, 0.28)
				_wall(base, 1, 14, 13, 21, Walling.MUD)
				_flat_roof(base, 1, 14, 12, true, false)
				for x in range(1, 15):
					_paint(base, x, 14, OCHRE_PAINT if x % 2 == 0 else DAUB_SHADE)
				for y in range(15, 22):
					for x in range(2, 14):
						_paint(base, x, y, DAUB_SHADE)
				for x: int in [2, 5, 10, 13]:
					_line(base, Vector2i(x, 15), Vector2i(x, 21), PLASTER if x < 8 else PLASTER_SHADE)
				_door(base, 7, 21, 4)
				_spirit(base, 8, 10, variant)
				_note(Plan.BOX, 1, 14, 21, 12, Walling.MUD)
			else:
				# A hall temple: long walls of staves on stone footings under a tall steep roof of
				# turf, carved boards crossed high over its gables, its doorway's posts painted,
				# the spirit's sign on its ridge.
				_shadow(base, Vector2i(8, 21), 8.5, 1.6, 0.3)
				for x in range(0, 16):
					_paint(base, x, 21, STONE if x % 2 == 0 else STONE_LIGHT)
				_wall(base, 1, 14, 15, 20, Walling.STAVES)
				var ridge := 2 if alpine else 3
				_side_roof(base, 0, 15, ridge, 14, Roofing.TURF, false, 4, 1)
				_finial(base, 4, ridge + 1, -1)
				_finial(base, 11, ridge + 1, 1)
				_door(base, 7, 20, 4)
				_line(base, Vector2i(6, 17), Vector2i(6, 20), OCHRE_PAINT)
				_line(base, Vector2i(9, 17), Vector2i(9, 20), OCHRE_PAINT)
				_line(base, Vector2i(6, 16), Vector2i(9, 16), OCHRE_PAINT)
				_spirit(base, 8, ridge - 1, variant)
				_note(Plan.BOX, 1, 14, 21, 14, Walling.STAVES)
		"stone_temple":
			if alpine:
				_alpine_stone_temple(base, rng, variant * 3)
				_note(Plan.BOX, 1, 11, 21, 13, Walling.STONE, true)
				_note(Plan.BOX, 12, 14, 21, 5, Walling.STONE, true)
			else:
				_towered_hall(base, variant, desert)
		"inn":
			if desert:
				# A long inn of dark mud, an arcade along its front, two of its arches lit, an
				# awning over them, a flat roof, the inn's sign painted over the middle.
				_shadow(base, Vector2i(8, 21), 8.5, 1.5, 0.28)
				_wall(base, 0, 15, 14, 21, Walling.MUD)
				_flat_roof(base, 0, 15, 13)
				for k in 4:
					_door(base, 1 + k * 4, 21, 4, 2, INN_GLOW if k == 1 or k == 2 else CHAR)
				for x in range(4, 12):
					_paint(base, x, 17, TENT_HIDE if x % 2 == 0 else TENT_SHADE)
				var mark: Color = INN_SIGNS[variant + 2]
				_line(base, Vector2i(6, 15), Vector2i(9, 15), TIMBER_DARK)
				_paint(base, 7, 15, mark)
				_paint(base, 8, 15, mark)
				_note(Plan.BOX, 0, 15, 21, 13, Walling.MUD)
			else:
				# A long inn, a hall for feasting: long walls of planks (of logs on fieldstone in
				# the mountains) under a great roof of turf, carved boards over its gables, two
				# smoke holes, its windows and door lit, and the inn's sign by the door.
				_shadow(base, Vector2i(8, 21), 8.5, 1.6, 0.3)
				_wall(base, 0, 15, 16, 21, timber)
				if alpine:
					_wall(base, 0, 15, 20, 21, Walling.FIELDSTONE)
				var ridge := 6 if alpine else 8
				_side_roof(base, 0, 15, ridge, 15, Roofing.TURF, false, 3, 1)
				_finial(base, 3, ridge + 1, -1)
				_finial(base, 12, ridge + 1, 1)
				for x: int in [5, 10]:
					_paint(base, x, ridge, CHAR)
				_smoke(base, 5, ridge - 2)
				if variant == 0:
					_smoke(base, 10, ridge - 2)
				var door := 3 if variant == 0 else 10
				_door(base, door, 21, 3, 2, INN_GLOW)
				for x: int in [7, 13 - door]:
					_paint(base, x, 18, INN_GLOW)
				_inn_sign(base, door + 2, 17, variant + 1)
				_note(Plan.BOX, 0, 15, 21, 15, timber)
		"barn":
			if desert:
				# A long store of dark mud under a flat roof, vents in a row high up, a wide door
				# of planks (open on the hay, or shut), bales of hay by it.
				_shadow(base, Vector2i(8, 21), 8.5, 1.5, 0.25)
				_wall(base, 0, 15, 14, 21, Walling.MUD)
				_flat_roof(base, 0, 15, 13, false, false)
				for x in range(2, 15, 3):
					_paint(base, x, 15, CHAR)
				for y in range(18, 22):
					for x in range(5, 9):
						_paint(base, x, y, (HAY if y > 18 else CHAR) if variant == 0 else (TIMBER if x % 2 == 0 else TIMBER_DARK))
				for at: Vector2i in [Vector2i(11, 21), Vector2i(12, 21), Vector2i(13, 21), Vector2i(12, 20)]:
					_paint(base, at.x, at.y, HAY if at.x < 13 else HAY_SHADE)
				_note(Plan.BOX, 0, 15, 21, 13, Walling.MUD)
			elif alpine:
				# A long barn of logs on a fieldstone footing under a steep roof of turf, its hay
				# door high in the middle (open on the hay, or shut), an earth ramp up to it.
				_shadow(base, Vector2i(8, 21), 8.5, 1.6, 0.28)
				_wall(base, 0, 15, 18, 21, Walling.FIELDSTONE)
				_wall(base, 0, 15, 13, 17, Walling.LOGS)
				_side_roof(base, 0, 15, 5, 12, Roofing.TURF, false, 3)
				for y in range(13, 18):
					for x in range(6, 10):
						var edge := x == 6 or x == 9 or y == 13
						_paint(base, x, y, TIMBER_DARK if edge else (HAY if variant == 0 else TIMBER))
				for y in range(18, 22):
					var spread := y - 18
					for x in range(6 - spread, 10 + spread):
						_paint(base, x, y, TURF_EARTH if (x + y) % 3 != 0 else TURF)
				_note(Plan.BOX, 0, 15, 21, 12, Walling.LOGS)
			else:
				_barn(base, rng, variant * 3)
				_note(Plan.BOX, 1, 14, 21, 15, Walling.PLANKS)


## A ridge tent of hides, seen side on: its long sloping side, flaring out to the ground, its
## end open and dark, the ridge pole along its top on poles at its ends, guy ropes out to
## pegs; stones along its foot in the mountains (`stones`).
@warning_ignore("integer_division")
func _ridge_tent(base: Image, variant: int, stones: bool) -> void:
	var foot := 21
	var ridge := 13 + variant
	_shadow(base, Vector2i(8, foot), 7.5, 1.5, 0.25)
	for y in range(ridge, foot + 1):
		var spread := (y - ridge) / 3
		for x in range(3 - spread, 13 + spread):
			var color := TENT_HIDE if y < ridge + 3 or x < 4 else TENT_SHADE
			if (x - 1) % 4 == 0 and y > ridge:
				color = TENT_DARK  # Where the hides are sewn together.
			_paint(base, x, y, color)
	var open := 3 if variant == 0 else 12
	for y in range(ridge + 3, foot + 1):
		var depth := (y - ridge - 2) / 2
		for k in depth:
			_paint(base, open + (k if variant == 0 else -k), y, CHAR)
	_line(base, Vector2i(2, ridge - 1), Vector2i(13, ridge - 1), POLE)
	_line(base, Vector2i(2, ridge - 1), Vector2i(2, foot), POLE)
	_line(base, Vector2i(13, ridge - 1), Vector2i(13, foot), POLE)
	_paint(base, 0, foot, POLE)
	_paint(base, 15, foot, POLE)
	_paint(base, 1, ridge + 3, TENT_DARK)
	_paint(base, 14, ridge + 3, TENT_DARK)
	if stones:
		for x in range(1, 15, 2):
			_paint(base, x, foot, STONE_LIGHT if x < 8 else STONE)
	_note(Plan.BOX, 1, 14, foot, foot, Walling.HIDE)


## A long hall of stone with a square tower at its end (the right, or the left by variant):
## the hall under a roof of slate (tiles), tall narrow windows along it, the tower under a
## pyramid roof, its belfry open, the sign on its tip; in the desert, a flat-roofed hall, its
## tower slender, a gallery round it near its top and a little dome over it.
func _towered_hall(base: Image, variant: int, desert: bool) -> void:
	var tower := 11 if variant == 0 else 0
	var left := 0 if variant == 0 else 5
	var right := 10 if variant == 0 else 15
	_shadow(base, Vector2i(8, 21), 8.5, 1.6, 0.3)
	_wall(base, left, right, 14, 21, Walling.STONE)
	if desert:
		for x in range(left, right + 1):
			_paint(base, x, 13, STONE_LIGHT)
			if x % 2 == 0:
				_paint(base, x, 12, STONE_LIGHT)
	else:
		_side_roof(base, left, right, 9, 13, Roofing.SLATE, true, 2)
	for k in 3:
		_line(base, Vector2i(left + 2 + k * 3, 16), Vector2i(left + 2 + k * 3, 17), CHAR)
	var top := 3 if desert else 5
	_wall(base, tower, tower + 4, top, 21, Walling.STONE)
	if desert:
		_line(base, Vector2i(tower - 1, top + 3), Vector2i(tower + 5, top + 3), STONE_LIGHT)
		_dome(base, tower + 2.5, top - 1, 2.0, 2.5, Roofing.TILES, true)
	else:
		_cone(base, tower + 2.5, 0, top - 1, 3.0, Roofing.SLATE, true)
	_line(base, Vector2i(tower + 2, top + 1), Vector2i(tower + 2, top + 2), CHAR)
	_paint(base, tower + 2, 0, OCHRE_PAINT)
	_door(base, tower + 1, 21, 4, 3, CHAR, true)
	_note(Plan.BOX, left, right, 21, 13, Walling.STONE, not desert)
	_note(Plan.BOX, tower, tower + 4, 21, top - 1, Walling.STONE, true)


# --- Courtyard houses (Form.COURT: whitewash and terracotta) ---------------------------------

## Courtyard houses, as whitewash and terracotta builds: white walls round a yard behind its
## own wall and gate, under low roofs of tiles; flat-roofed in the desert; steep-roofed with
## slate in the mountains, the yards walled in fieldstone.
@warning_ignore("integer_division")
func _courtyards(label: String, region: int, variant: int, base: Image, rng: RandomNumberGenerator) -> void:
	var desert := region == BuildingStyles.Region.DESERT
	var alpine := region == BuildingStyles.Region.ALPINE
	var roofing := Roofing.SLATE if alpine else Roofing.TILES
	var walls := Walling.MUD if desert else Walling.DAUB
	var yard := Walling.FIELDSTONE if alpine else walls
	match label:
		"tent":
			# A domed tent of hides (of mats, in bands, in the desert) beside a windbreak, a
			# court of its own: a screen of hides on poles, or a ring of stones in the mountains.
			_shadow(base, Vector2i(9, 20), 7.0, 1.6, 0.25)
			for y in range(12, 21):
				for x in range(2, 16):
					var offset := Vector2((x + 0.5 - 9.0) / 6.5, (y + 0.5 - 20.5) / 8.5)
					if offset.length() <= 1.0:
						var lit := offset.x + offset.y * 0.5 < -0.2
						var color := TENT_HIDE if lit else TENT_SHADE
						if desert and y % 2 == 0:
							color = TENT_SHADE if lit else TENT_DARK
						_paint(base, x, y, color)
			for x in range(4, 15, 3):
				_paint(base, x, 14 + absi(x - 9) / 3, TENT_DARK)
			_door(base, 9, 20, 4)
			var screen := 0 if variant == 0 else 10
			if alpine:
				for x in range(0, 16):
					if x < 7 or x > 10:
						_paint(base, x, 21, STONE_LIGHT if x % 2 == 0 else STONE)
				_note(Plan.ROUND, 3, 15, 20, 20, Walling.HIDE)
				_note(Plan.YARD, 0, 15, 21, 21, Walling.FIELDSTONE)
			else:
				for y in range(17, 22):
					for x in range(screen, screen + 6):
						_paint(base, x, y, TENT_HIDE if (x + y) % 3 != 0 else TENT_SHADE)
				_line(base, Vector2i(screen, 16), Vector2i(screen, 21), POLE)
				_line(base, Vector2i(screen + 5, 16), Vector2i(screen + 5, 21), POLE)
				_note(Plan.ROUND, 3, 15, 20, 20, Walling.HIDE)
				_note(Plan.YARD, screen, screen + 5, 21, 17, Walling.HIDE)
		"hut":
			# A small white house behind its yard's wall, under a low roof of tiles (a flat one
			# in the desert, a steep one of slate in the mountains), its door showing over the
			# wall, the gate at one side; a tree over the wall in some.
			_shadow(base, Vector2i(8, 21), 7.5, 1.5, 0.25)
			var eave := 11
			if desert:
				_wall(base, 4, 12, 11, 17, walls)
				_flat_roof(base, 4, 12, 10, false, true)
				eave = 10
			else:
				_wall(base, 4, 12, 13, 17, walls)
				_side_roof(base, 3, 13, 7 if alpine else 9, 12, roofing, false, 2)
				eave = 12
			_door(base, 6, 17, 3, 2, TIMBER_DARK)
			_paint(base, 10, 14, CHAR)
			if variant == 0:
				_yard_tree(base, 2, 14, desert)
			_yard_wall(base, 0, 15, 19, 21, yard, 10 if variant == 0 else 3, 2)
			_note(Plan.BOX, 4, 12, 17, eave, walls)
			_note(Plan.YARD, 0, 15, 21, 19, yard)
		"house":
			# A courtyard house: a long range at the back, a wing coming forward at one side, its
			# gable end to the front, and the yard's wall closing the court, its gate in the
			# middle: white walls under low roofs of tiles (flat in the desert, steep and of
			# slate in the mountains); a tree in the yard of some.
			_courtyard_house(base, variant, desert, alpine, roofing, walls, yard, walls)
		"stone_timber_house":
			# A galleried courtyard house: as a courtyard house, but its ground floor of stone,
			# and a gallery of timber along the upper floor of its back range.
			_courtyard_house(base, variant, desert, alpine, roofing, walls, yard, Walling.STONE)
		"stone_house":
			if desert:
				# A villa of stone round its court: a gatehouse in the middle under a little dome
				# of tiles, its gate arched, flat-roofed ranges either side with windows shuttered
				# in paint; a palm over the wall of some.
				_shadow(base, Vector2i(8, 21), 8.5, 1.6, 0.3)
				_wall(base, 0, 15, 13, 21, Walling.STONE)
				_flat_roof(base, 0, 15, 12, true, false)
				if variant == 1:
					_yard_tree(base, 2, 7, true)
				_wall(base, 5, 10, 9, 21, Walling.STONE)
				_flat_roof(base, 5, 10, 8, false, false)
				_dome(base, 8.0, 7, 2.5, 3.0, Roofing.TILES, true)
				_door(base, 6, 21, 5, 4, CHAR, true)
				_paint(base, 2, 16, CHAR)
				_paint(base, 3, 16, OCHRE_PAINT)
				_paint(base, 12, 16, CHAR)
				_paint(base, 13, 16, OCHRE_PAINT)
				_note(Plan.BOX, 0, 15, 21, 12, Walling.STONE)
				_note(Plan.BOX, 5, 10, 21, 7, Walling.STONE, true)
			else:
				# A villa: a range of rooms behind a colonnade, under a long roof of tiles (slate in
				# the mountains), a low wall with its gate before the garden; a lookout room up on
				# the roof of some.
				_shadow(base, Vector2i(8, 21), 8.5, 1.6, 0.3)
				var ridge := 6 if alpine else 8
				if variant == 1:
					_wall(base, 6, 9, ridge - 3, ridge, walls)
					_cone(base, 8.0, ridge - 7, ridge - 3, 3.0, roofing, true)
				_side_roof(base, 0, 15, ridge, 12, roofing, true, 3)
				_line(base, Vector2i(0, 13), Vector2i(15, 13), STONE_LIGHT)
				_line(base, Vector2i(0, 14), Vector2i(15, 14), STONE)
				for y in range(15, 20):
					for x in range(0, 16):
						_paint(base, x, y, PLASTER_SHADE)
				_door(base, 7, 19, 3, 2, TIMBER_DARK)
				_paint(base, 3, 16, CHAR)
				_paint(base, 12, 16, CHAR)
				for x: int in [1, 5, 10, 14]:
					_line(base, Vector2i(x, 15), Vector2i(x, 19), STONE_LIGHT if x < 8 else STONE)
				_yard_wall(base, 0, 15, 20, 21, Walling.STONE, 6, 4)
				_note(Plan.BOX, 0, 15, 19, 12, Walling.STONE, true)
				_note(Plan.YARD, 0, 15, 21, 20, Walling.STONE)
		"temple":
			if desert:
				# A temple behind pylons: two great towers of mud, sloping in as they rise, either
				# side of its gate, painted in bands and edged at the top; banners flying from
				# them, or the spirit's sign over the gate.
				_shadow(base, Vector2i(8, 21), 8.5, 1.6, 0.3)
				_wall(base, 0, 15, 17, 21, Walling.MUD)
				for y in range(7, 22):
					var inset := (21 - y) / 5
					for x in range(1 + inset, 7):
						_paint(base, x, y, _wall_px(Walling.MUD, x, y, true))
					for x in range(9, 15 - inset):
						_paint(base, x, y, _wall_px(Walling.MUD, x, y, false))
				_flat_roof(base, 3, 6, 7, false, false)
				_flat_roof(base, 9, 12, 7, false, false)
				for x in range(2, 15):
					if x < 7 or x > 8:
						if x % 2 == 0:
							_paint(base, x, 11, OCHRE_PAINT)
						_paint(base, x, 16, OCHRE_PAINT if x % 2 == 1 else DAUB_SHADE)
				_line(base, Vector2i(6, 12), Vector2i(9, 12), THATCH_SHADE)  # The gate's lintel,
				_door(base, 7, 21, 9)  # and the gate.
				if variant == 0:
					for x: int in [4, 11]:
						_line(base, Vector2i(x, 2), Vector2i(x, 5), TIMBER_DARK)
						_paint(base, x + 1, 2, BANNER)
						_paint(base, x + 2, 2, BANNER)
						_paint(base, x + 1, 3, BANNER_SHADE)
				else:
					_spirit(base, 8, 10, 1)
				_note(Plan.BOX, 1, 14, 21, 7, Walling.MUD)
			else:
				# A walled temple: its precinct's white wall, a gateway in it between painted posts
				# under a beam, and the temple rising behind under a tall roof of tiles (steep, of
				# slate, in the mountains, the gate roofed), the spirit's sign atop it.
				_shadow(base, Vector2i(8, 21), 8.5, 1.6, 0.3)
				_wall(base, 3, 12, 13, 16, walls)
				_cone(base, 8.0, 1 if alpine else 3, 12, 6.5, roofing)
				_spirit(base, 8, 0 if alpine else 2, variant)
				_yard_wall(base, 0, 15, 16, 21, yard, 6, 4)
				if alpine:
					_gable(base, 8.0, 12, 14, 3.5, roofing)
				else:
					_line(base, Vector2i(5, 14), Vector2i(5, 21), OCHRE_PAINT)
					_line(base, Vector2i(10, 14), Vector2i(10, 21), OCHRE_PAINT)
					_line(base, Vector2i(4, 14), Vector2i(11, 14), TIMBER_DARK)
				_note(Plan.BOX, 3, 12, 16, 12, walls)
				_note(Plan.YARD, 0, 15, 21, 16, yard)
		"stone_temple":
			if desert:
				# A columned temple of stone with a flat roof: thick columns along its front, their
				# capitals painted, a heavy cornice over them, the spirit's sign above.
				_shadow(base, Vector2i(8, 22), 8.0, 1.6, 0.3)
				for x in range(0, 16):
					_paint(base, x, 22, STONE_DARK)
					_paint(base, x, 21, STONE if x % 2 == 0 else STONE_LIGHT)
				for y in range(13, 21):
					for x in range(1, 15):
						_paint(base, x, y, STONE_DARK)
				_door(base, 7, 20, 5)
				for x: int in [1, 5, 9, 13]:
					for y in range(14, 21):
						_paint(base, x, y, STONE_LIGHT)
						_paint(base, x + 1, y, STONE)
					_paint(base, x, 13, OCHRE_PAINT)
					_paint(base, x + 1, 13, OCHRE_PAINT)
				_line(base, Vector2i(0, 12), Vector2i(15, 12), STONE_LIGHT)
				_line(base, Vector2i(0, 11), Vector2i(15, 11), STONE)
				_line(base, Vector2i(1, 10), Vector2i(14, 10), STONE_LIGHT)
				_spirit(base, 8, 9, variant)
				_note(Plan.BOX, 1, 14, 21, 10, Walling.STONE)
			else:
				_stone_temple(base, rng, variant * 3, alpine)
				_note(Plan.BOX, 1, 14, 21, 11, Walling.STONE, true)
		"inn":
			if desert:
				_desert_inn(base, rng, variant * 3)
				_note(Plan.BOX, 1, 14, 22, 10, Walling.MUD)
			else:
				# A courtyard inn: two storeys round its yard, a great arched gate in the middle of
				# its front for the carts, windows lit upstairs and down, under a roof of tiles
				# (steep, of slate, over fieldstone, in the mountains), a chimney, and the inn's
				# sign over the gate.
				_shadow(base, Vector2i(8, 22), 8.5, 1.6, 0.3)
				_wall(base, 0, 15, 11, 22, walls)
				if alpine:
					_wall(base, 0, 15, 18, 22, Walling.FIELDSTONE)
				_line(base, Vector2i(0, 16), Vector2i(15, 16), DAUB_SHADE)
				var ridge := 4 if alpine else 6
				_side_roof(base, 0, 15, ridge, 10, roofing, false, 3)
				_line(base, Vector2i(12, ridge - 1), Vector2i(12, ridge + 1), STONE)
				if variant == 0:
					_smoke(base, 12, ridge - 3)
				_door(base, 6, 22, 5, 4, CHAR, true)
				_paint(base, 7, 22, HAY)
				_paint(base, 8, 21, HAY)
				for x: int in [2, 5, 10, 13]:
					_paint(base, x, 13, INN_GLOW)
				_paint(base, 2, 19, INN_GLOW)
				_paint(base, 13, 19, INN_GLOW)
				var mark: Color = INN_SIGNS[variant * 2 + 1]
				_line(base, Vector2i(6, 15), Vector2i(9, 15), TIMBER)
				_paint(base, 7, 15, mark)
				_paint(base, 8, 15, mark)
				_note(Plan.BOX, 0, 15, 22, 10, walls)
		"barn":
			# A walled farmyard: a barn at the back of it under a roof of tiles (a flat-roofed
			# store in the desert; steep and of slate in the mountains), a haystack in the yard
			# (on a pole, in the mountains), and the yard's wall with its gate of boards.
			_shadow(base, Vector2i(8, 21), 8.0, 1.6, 0.28)
			var eave := 11
			if desert:
				_wall(base, 2, 13, 10, 16, walls)
				_flat_roof(base, 2, 13, 9, false, false)
				for x: int in [4, 7, 10]:
					_paint(base, x, 12, CHAR)
				eave = 9
			else:
				_wall(base, 2, 13, 12, 16, walls)
				_side_roof(base, 1, 14, 5 if alpine else 7, 11, roofing, false, 3)
			_door(base, 7, 16, 3, 2, TIMBER_DARK)
			var stack := 3.5 if variant == 0 else 12.5
			_haystack(base, stack, 18, 3.0, 4.5, alpine)
			_yard_wall(base, 0, 15, 18, 21, yard, 9 if variant == 0 else 4, 3, true)
			_note(Plan.BOX, 2, 13, 16, eave, walls)
			_note(Plan.YARD, 0, 15, 21, 18, yard)


## A courtyard house: a long range at the back, a wing coming forward at one side (the right,
## or the left by variant) with its gable end to the front, and the yard's wall closing the
## court with its gate in the middle, a tree in the yard of some. Its walls are `walls`; the
## wing's lower storey `wing_walls` (stone, for a house of stone and timber).
@warning_ignore("integer_division")
func _courtyard_house(base: Image, variant: int, desert: bool, alpine: bool, roofing: int, walls: int, yard: int,
		wing_walls: int) -> void:
	var wing := 11 if variant == 0 else 0
	var yard_left := 0 if variant == 0 else 5
	var yard_right := 10 if variant == 0 else 15
	_shadow(base, Vector2i(8, 21), 8.5, 1.6, 0.28)
	var back := 10
	if desert:
		_wall(base, 1, 14, 9, 16, walls)
		_flat_roof(base, 1, 14, 8, true, false)
		back = 8
	else:
		_wall(base, 1, 14, 11, 16, walls)
		_side_roof(base, 0, 15, 5 if alpine else 7, 10, roofing, false, 3)
	if wing_walls == walls:
		for x in range(3, 13, 3):
			_paint(base, x, 13, CHAR)
	else:
		# The gallery: its posts and rail along the upper floor, in the shade, over the stone.
		_wall(base, 1, 14, 14, 16, wing_walls)
		for y in range(back + 1, 13):
			for x in range(1, 15):
				_paint(base, x, y, PLASTER_SHADE)
		for x in range(1, 15, 3):
			_line(base, Vector2i(x, back + 1), Vector2i(x, 13), TIMBER)
		_line(base, Vector2i(1, 13), Vector2i(14, 13), TIMBER_DARK)
		for x in range(3, 13, 3):
			_paint(base, x, 15, CHAR)
	if variant == 1:
		_yard_tree(base, yard_left + 3, 13, desert)
	_wall(base, wing, wing + 4, 14, 21, walls)
	if wing_walls != walls:
		_wall(base, wing, wing + 4, 18, 21, wing_walls)
	var wing_eave := 13
	if desert:
		_wall(base, wing, wing + 4, 12, 13, walls)
		_flat_roof(base, wing, wing + 4, 11, false, false)
		wing_eave = 11
	else:
		_gable_end(base, wing + 2.5, 9 if alpine else 11, 13, 3.0, walls, roofing)
	_paint(base, wing + 2, 16, CHAR)
	_door(base, wing + 2, 21, 3, 1, TIMBER_DARK)
	_yard_wall(base, yard_left, yard_right, 18, 21, yard, yard_left + 4, 3)
	_note(Plan.BOX, 1, 14, 16, back, walls)
	_note(Plan.BOX, wing, wing + 4, 21, wing_eave, walls if wing_walls == walls else wing_walls)
	_note(Plan.YARD, yard_left, yard_right, 21, 18, yard)


# --- Tall houses (Form.TALL: ochre and reed) -------------------------------------------------

## Tall houses, as ochre and reed builds: narrow and tall, their upper storeys jutting out over
## the lower, under steep roofs of reed; towers of mud, storeys high, in the desert; of logs
## and stone under steep roofs of shingles in the mountains.
@warning_ignore("integer_division")
func _tall_houses(label: String, region: int, variant: int, base: Image, rng: RandomNumberGenerator) -> void:
	var desert := region == BuildingStyles.Region.DESERT
	var alpine := region == BuildingStyles.Region.ALPINE
	var roofing := Roofing.SHINGLES if alpine else Roofing.REED
	var tiles := Roofing.SHINGLES if alpine else Roofing.TILES
	match label:
		"tent":
			_tall_tent(base, variant, desert, alpine)
		"hut":
			if desert:
				# A hut of mud built up two storeys, narrow, a parapet round its flat roof, a small
				# window up high and a door at its foot; a shade of reeds on its roof in some.
				_shadow(base, Vector2i(8, 21), 5.5, 1.4, 0.25)
				_wall(base, 4, 11, 9, 21, Walling.MUD)
				_flat_roof(base, 4, 11, 8, true, false)
				_line(base, Vector2i(4, 15), Vector2i(11, 15), DAUB_SHADE)
				_paint(base, 9, 11, CHAR)
				_paint(base, 6, 17, CHAR)
				_door(base, 7, 21, 3, 2, TIMBER_DARK)
				if variant == 0:
					_line(base, Vector2i(5, 5), Vector2i(5, 6), TIMBER_DARK)
					_line(base, Vector2i(10, 5), Vector2i(10, 6), TIMBER_DARK)
					_line(base, Vector2i(4, 4), Vector2i(11, 4), THATCH_SHADE)
				_note(Plan.BOX, 4, 11, 21, 8, Walling.MUD)
			elif alpine:
				# A hut of planks under a steep A of shingles coming right down to the ground, its
				# gable end of planks with the door and a window; smoke from some.
				_shadow(base, Vector2i(8, 21), 7.0, 1.5, 0.25)
				_gable(base, 8.0, 3, 21, 7.5, roofing)
				for y in range(8, 22):
					var reach := (y - 7) * 5.0 / 14.0
					for x in range(_from(8.0, reach), _to(8.0, reach) + 1):
						_paint(base, x, y, _wall_px(Walling.PLANKS, x, y, x < 8))
				_door(base, 7, 21, 4)
				_paint(base, 7, 13, CHAR)
				if variant == 0:
					_smoke(base, 8, 1)
				_note(Plan.BOX, 1, 14, 21, 21, Walling.PLANKS)
			else:
				# A raised hut: walls of daub on a timber floor up on stilts, under a steep roof of
				# reed, a ladder up to its door.
				_shadow(base, Vector2i(8, 21), 6.0, 1.4, 0.25)
				_line(base, Vector2i(11, 16), Vector2i(11, 20), TIMBER)
				for x: int in [3, 13]:
					_line(base, Vector2i(x, 15), Vector2i(x, 21), TIMBER_DARK)
				_line(base, Vector2i(2, 15), Vector2i(14, 15), TIMBER_DARK)
				_wall(base, 3, 13, 10, 14, Walling.DAUB)
				_gable(base, 8.5, 2, 9, 7.0, roofing)
				var door := 5 if variant == 0 else 9
				_door(base, door, 14, 3)
				_ladder(base, door, 16, 21)
				_paint(base, 15 - door, 12, CHAR)
				_note(Plan.BOX, 3, 13, 21, 9, Walling.DAUB)
		"house":
			if desert:
				_mud_tower(base, variant, 3, 12, 5, false)
			elif alpine:
				# A tall house of logs, gable on, under a steep roof of shingles, a balcony across
				# its upper floor on brackets; smoke from some.
				_shadow(base, Vector2i(8, 21), 7.0, 1.5, 0.28)
				_wall(base, 3, 12, 10, 21, Walling.LOGS)
				_gable(base, 8.0, 1, 9, 7.0, roofing)
				_line(base, Vector2i(2, 14), Vector2i(13, 14), TIMBER_DARK)
				for x in range(3, 13, 3):
					_paint(base, x, 15, TIMBER_DARK)
				_door(base, 6 if variant == 0 else 8, 21, 3, 2, TIMBER_DARK)
				_paint(base, 5, 12, CHAR)
				_paint(base, 10, 12, CHAR)
				_paint(base, 10 if variant == 0 else 5, 18, CHAR)
				if variant == 0:
					_smoke(base, 10, 2)
				_note(Plan.BOX, 3, 12, 21, 9, Walling.LOGS)
			else:
				_tall_house(base, variant, Walling.FRAME, roofing)
		"stone_timber_house":
			if desert:
				_mud_tower(base, variant, 3, 12, 5, true)
			elif alpine:
				_alpine_house(base, rng, variant * 3)
				_note(Plan.BOX, 2, 13, 21, 13, Walling.STONE)
			else:
				_tall_house(base, variant, Walling.STONE, roofing)
		"stone_house":
			if desert:
				# A tower house of stone, four storeys, crenellated round its flat top, its windows
				# in painted frames; a lower tower beside it in some.
				_shadow(base, Vector2i(8, 21), 6.5, 1.5, 0.3)
				if variant == 1:
					_wall(base, 11, 15, 10, 21, Walling.STONE)
					for x in range(11, 16, 2):
						_paint(base, x, 9, STONE_LIGHT)
					_paint(base, 13, 13, CHAR)
				_wall(base, 3, 11, 3, 21, Walling.STONE)
				_line(base, Vector2i(3, 3), Vector2i(11, 3), STONE_LIGHT)
				for x in range(3, 12, 2):
					_paint(base, x, 2, STONE_LIGHT)
				for at: Vector2i in [Vector2i(5, 7), Vector2i(9, 7), Vector2i(5, 11), Vector2i(9, 11), Vector2i(7, 15)]:
					_paint(base, at.x, at.y, CHAR)
					_paint(base, at.x, at.y - 1, OCHRE_PAINT)
				_door(base, 6, 21, 4, 3, CHAR, true)
				_note(Plan.BOX, 3, 11, 21, 3, Walling.STONE)
				if variant == 1:
					_note(Plan.BOX, 11, 15, 21, 9, Walling.STONE)
			else:
				# A tower house: a tall tower of stone, a string course round it, small windows up
				# it, under a pyramid roof of tiles (of shingles, over a top floor of timber with
				# its gallery, in the mountains); a lean-to beside it in some.
				_shadow(base, Vector2i(8, 21), 6.5, 1.5, 0.3)
				if variant == 0:
					_wall(base, 12, 15, 16, 21, Walling.STONE)
					_line(base, Vector2i(12, 14), Vector2i(15, 15), TILE_ROOF)
					_line(base, Vector2i(12, 15), Vector2i(15, 16), TILE_ROOF_DARK)
					_door(base, 13, 21, 3, 2, TIMBER_DARK)
				_wall(base, 4, 12, 6, 21, Walling.STONE)
				_line(base, Vector2i(4, 13), Vector2i(12, 13), STONE_LIGHT)
				if alpine:
					_wall(base, 4, 12, 6, 8, Walling.PLANKS)
					_line(base, Vector2i(3, 9), Vector2i(13, 9), TIMBER_DARK)
				_cone(base, 8.5, 0, 6, 5.5, tiles, true)
				for at: Vector2i in [Vector2i(6, 11), Vector2i(10, 11), Vector2i(8, 15), Vector2i(6, 18)]:
					_paint(base, at.x, at.y, CHAR)
				_door(base, 8, 21, 3, 2, TIMBER_DARK)
				_line(base, Vector2i(8, 18), Vector2i(9, 18), STONE_DARK)
				_note(Plan.BOX, 4, 12, 21, 6, Walling.STONE, true)
				if variant == 0:
					_note(Plan.BOX, 12, 15, 21, 15, Walling.STONE, true)
		"temple":
			if desert:
				_desert_temple(base, rng, variant * 3)
				_note(Plan.MOUND, 1, 14, 21, 18, Walling.MUD)
			elif alpine:
				_alpine_temple(base, rng, variant * 3)
				_note(Plan.BOX, 3, 12, 21, 14, Walling.STAVES)
			else:
				# A tiered temple: a hall of staves under three roofs of reed, one above another,
				# each smaller, its doorway's posts painted, the spirit's sign on top.
				_shadow(base, Vector2i(8, 21), 7.5, 1.6, 0.28)
				for x in range(2, 15):
					_paint(base, x, 21, STONE if x % 2 == 0 else STONE_LIGHT)
				_wall(base, 3, 13, 17, 20, Walling.STAVES)
				_door(base, 7, 20, 3, 3)
				_line(base, Vector2i(6, 18), Vector2i(6, 20), OCHRE_PAINT)
				_line(base, Vector2i(10, 18), Vector2i(10, 20), OCHRE_PAINT)
				_cone(base, 8.5, 8, 16, 7.5, roofing, false, 1.0, 13)
				_wall(base, 5, 11, 11, 12, Walling.STAVES)
				_cone(base, 8.5, 4, 10, 5.5, roofing, false, 1.0, 8)
				_wall(base, 6, 10, 6, 7, Walling.STAVES)
				_cone(base, 8.5, 2, 5, 3.5, roofing)
				_spirit(base, 8, 1, variant)
				_note(Plan.BOX, 3, 13, 21, 16, Walling.STAVES)
		"stone_temple":
			if desert:
				# A spired temple: a stepped tower of stone, each stage narrower, ledged and
				# painted in bands, its doorway at the foot, a slender spire of tiles on top, the
				# sign on its tip.
				_shadow(base, Vector2i(8, 21), 7.5, 1.6, 0.3)
				for x in range(1, 15):
					_paint(base, x, 21, STONE_DARK)
				_wall(base, 2, 13, 15, 20, Walling.STONE)
				_wall(base, 4, 11, 10, 14, Walling.STONE)
				_wall(base, 6, 9, 5, 9, Walling.STONE)
				for ledge: Vector3i in [Vector3i(2, 13, 15), Vector3i(4, 11, 10), Vector3i(6, 9, 5)]:
					_line(base, Vector2i(ledge.x - 1, ledge.z), Vector2i(ledge.y + 1, ledge.z), STONE_LIGHT)
				for x in range(3, 13, 2):
					_paint(base, x, 17, OCHRE_PAINT)
				for x in range(5, 11, 2):
					_paint(base, x, 12, OCHRE_PAINT)
				_cone(base, 8.0, 1, 4, 2.0, Roofing.TILES, true)
				_paint(base, 8, 0, OCHRE_PAINT)
				_door(base, 7, 20, 4)
				_note(Plan.BOX, 2, 13, 21, 4, Walling.STONE, true)
			else:
				# A spired temple: a nave of stone under a roof of tiles (of shingles in the
				# mountains), a square tower rising from its front with a tall slender spire, the
				# sign on its tip; tall narrow windows, an arched door in the tower's foot;
				# pinnacles on the nave's corners of some.
				_shadow(base, Vector2i(8, 21), 8.5, 1.6, 0.3)
				_wall(base, 1, 14, 15, 21, Walling.STONE)
				_side_roof(base, 0, 15, 9 if alpine else 11, 14, tiles, true, 3)
				for x: int in [3, 12]:
					_line(base, Vector2i(x, 17), Vector2i(x, 18), CHAR)
				if variant == 1:
					for x: int in [1, 14]:
						_line(base, Vector2i(x, 11), Vector2i(x, 14), STONE_DARK)
				_wall(base, 6, 10, 6, 21, Walling.STONE)
				_cone(base, 8.5, 1, 5, 2.5, tiles, true)
				_paint(base, 8, 0, OCHRE_PAINT)
				_line(base, Vector2i(8, 8), Vector2i(8, 9), CHAR)
				_door(base, 7, 21, 4, 3, CHAR, true)
				_note(Plan.BOX, 1, 14, 21, 14, Walling.STONE, true)
				_note(Plan.BOX, 6, 10, 21, 5, Walling.STONE, true)
		"inn":
			if desert:
				# A tall inn of mud, three storeys, its windows lit in rows, a parapet round its
				# roof (an awning over part of it in some), its doorway lit, the inn's sign by it.
				_shadow(base, Vector2i(8, 22), 7.0, 1.6, 0.3)
				_wall(base, 2, 13, 6, 22, Walling.MUD)
				_flat_roof(base, 2, 13, 5, true, false)
				for y: int in [11, 16]:
					_line(base, Vector2i(2, y), Vector2i(13, y), DAUB_SHADE)
				for at: Vector2i in [Vector2i(4, 8), Vector2i(8, 8), Vector2i(11, 8), Vector2i(4, 13), Vector2i(11, 13),
						Vector2i(4, 19)]:
					_paint(base, at.x, at.y, INN_GLOW)
				_door(base, 7, 22, 3, 2, INN_GLOW)
				_inn_sign(base, 9, 18, variant + 2)
				if variant == 0:
					_line(base, Vector2i(3, 2), Vector2i(3, 3), TIMBER_DARK)
					_line(base, Vector2i(8, 2), Vector2i(8, 3), TIMBER_DARK)
					for x in range(2, 10):
						_paint(base, x, 1, TENT_HIDE if x % 2 == 0 else TENT_SHADE)
				_note(Plan.BOX, 2, 13, 22, 5, Walling.MUD)
			elif alpine:
				_alpine_inn(base, rng, variant * 3)
				_note(Plan.BOX, 1, 14, 22, 11, Walling.PLANKS)
			else:
				_inn(base, rng, variant * 3)
				_note(Plan.BOX, 2, 13, 22, 10, Walling.FRAME)
		"barn":
			if desert:
				# A tall granary tower of mud, rows of little vents up it, a rounded top between
				# pinnacles at its corners, and a door at its foot; a ladder up its side in some.
				_shadow(base, Vector2i(8, 21), 6.5, 1.5, 0.28)
				_wall(base, 3, 12, 6, 21, Walling.MUD)
				_dome(base, 8.0, 5, 5.0, 3.0, Roofing.MUD, false, true)
				for x: int in [3, 12]:
					_line(base, Vector2i(x, 3), Vector2i(x, 5), DAUB_SHADE)
				for y: int in [8, 11, 14]:
					for x in range(5, 11, 2):
						_paint(base, x, y, CHAR)
				_door(base, 7, 21, 3, 2, TIMBER_DARK)
				if variant == 1:
					_ladder(base, 12, 13, 21)
				_note(Plan.BOX, 3, 12, 21, 5, Walling.MUD, false, true)
			elif alpine:
				_alpine_barn(base, rng, variant * 3)
				_note(Plan.BOX, 1, 14, 21, 10, Walling.PLANKS)
			else:
				# A tall barn of boards, gable on, under a steep roof of reed, its hay door high up
				# under the beam of a hoist, its rope hanging; great doors below, open on the hay
				# or shut and braced.
				_shadow(base, Vector2i(8, 21), 7.0, 1.6, 0.28)
				_wall(base, 2, 13, 9, 21, Walling.PLANKS)
				_gable(base, 8.0, 1, 8, 7.0, roofing)
				for y in range(10, 13):
					for x in range(7, 9):
						_paint(base, x, y, HAY if variant == 0 and y > 10 else TIMBER_DARK)
				_paint(base, 8, 9, TIMBER_DARK)
				_line(base, Vector2i(9, 9), Vector2i(9, 14), POLE)
				for y in range(16, 22):
					for x in range(5, 11):
						if variant == 0:
							_paint(base, x, y, CHAR if y < 18 else HAY)
						else:
							_paint(base, x, y, TIMBER_DARK if x == 5 or x == 10 or x - 5 == (y - 16) % 6 else TIMBER)
				_note(Plan.BOX, 2, 13, 21, 8, Walling.PLANKS)


## A tall tent, a pavilion: a steep cone of hides (of striped cloth in the desert) over short
## straight walls, a fringe along its eave, on a tall centre pole with a pennant flying from it
## (or a knob on it), its doorway open; stones round its foot in the mountains (`stones`).
func _tall_tent(base: Image, variant: int, desert: bool, stones: bool) -> void:
	var foot := 20
	_shadow(base, Vector2i(9, foot), 5.5, 1.4, 0.25)
	for y in range(15, foot + 1):
		for x in range(4, 13):
			var color := TENT_HIDE if x < 7 else TENT_SHADE
			if desert and x % 2 == 1:
				color = TENT_SHADE if x < 7 else TENT_DARK
			_paint(base, x, y, color)
	var apex := 2 if stones else 4
	for y in range(apex, 15):
		var reach := 0.4 + (y - apex) * 5.2 / float(14 - apex)
		for x in range(_from(8.5, reach), _to(8.5, reach) + 1):
			var color := TENT_HIDE if x + 0.5 < 8.5 - reach * 0.25 else TENT_SHADE
			if desert and (x + y) % 4 == 0:
				color = TENT_DARK
			_paint(base, x, y, color)
	for x in range(3, 15, 2):
		_paint(base, x, 15, TENT_DARK)
	_line(base, Vector2i(8, apex - 3), Vector2i(8, apex - 1), POLE)
	if variant == 0:
		_paint(base, 9, apex - 3, BANNER)
		_paint(base, 10, apex - 3, BANNER)
		_paint(base, 9, apex - 2, BANNER_SHADE)
	else:
		_paint(base, 8, apex - 4, OCHRE_PAINT)
	_door(base, 7, foot, 4, 3)
	_paint(base, 6, foot - 3, TENT_DARK)
	if stones:
		for x in range(4, 13, 2):
			_paint(base, x, foot + 1, STONE_LIGHT if x < 8 else STONE)
	_note(Plan.ROUND, 4, 12, foot, 15, Walling.HIDE)


## A tall house: two storeys, the upper jutting out over the lower on its beam, in a frame of
## timber filled with daub, a brace across a panel, under a steep roof of reed seen gable on;
## its lower storey of `lower` (stone, for a house of stone and timber); a door and windows,
## flowers in a box under the upper window of some.
func _tall_house(base: Image, variant: int, lower: int, roofing: int) -> void:
	_shadow(base, Vector2i(8, 21), 7.0, 1.5, 0.28)
	_wall(base, 4, 12, 15, 21, lower)
	_line(base, Vector2i(3, 14), Vector2i(13, 14), TIMBER_DARK)
	_wall(base, 3, 13, 9, 13, Walling.FRAME)
	_line(base, Vector2i(4, 12), Vector2i(6, 10), TIMBER_DARK)
	_paint(base, 9, 11, CHAR)
	_gable(base, 8.5, 1, 8, 6.5, roofing)
	var door := 6 if variant == 0 else 9
	_door(base, door, 21, 3, 2, TIMBER_DARK)
	if lower == Walling.STONE:
		_line(base, Vector2i(door - 1, 18), Vector2i(door + 2, 18), STONE_LIGHT)  # Its lintel.
	_paint(base, 10 if variant == 0 else 5, 18, CHAR)
	if variant == 1:
		_paint(base, 8, 12, PETALS[0])
		_paint(base, 10, 12, PETALS[1])
		_paint(base, 9, 12, LEAF)
	_note(Plan.BOX, 3, 13, 21, 8, lower)


## A tower house of mud from `left` to `right`, its flat roof at `top`, storeys high: small
## windows framed in white, in rows, the floors' lines between them, a parapet round its roof
## and a door at its foot; a shade of reeds up on the roof of some. A storey of stone at its
## foot for a house of stone and timber (`stone_foot`), and a balcony of timber lattice jutting
## out over it.
@warning_ignore("integer_division")
func _mud_tower(base: Image, variant: int, left: int, right: int, top: int, stone_foot: bool) -> void:
	_shadow(base, Vector2i(8, 21), (right - left) / 2.0 + 1.5, 1.5, 0.28)
	_wall(base, left, right, top, 21, Walling.MUD)
	if stone_foot:
		_wall(base, left, right, 16, 21, Walling.STONE)
	_flat_roof(base, left, right, top - 1, true, false)
	for y: int in [top + 5, top + 10]:
		_line(base, Vector2i(left, y), Vector2i(right, y), DAUB_SHADE)
	for y: int in [top + 3, top + 8]:
		for x: int in [left + 2, right - 2]:
			_paint(base, x, y, CHAR)
			_paint(base, x, y - 1, PLASTER)
	if stone_foot:
		for y in range(top + 7, top + 10):
			for x in range(left + 2, right - 1):
				_paint(base, x, y, TIMBER if (x + y) % 2 == 0 else TIMBER_DARK)
		_line(base, Vector2i(left + 1, top + 10), Vector2i(right - 1, top + 10), TIMBER_DARK)
	else:
		_paint(base, (left + right) / 2, top + 13, CHAR)
		_paint(base, (left + right) / 2, top + 12, PLASTER)
	_door(base, (left + right) / 2, 21, 3, 2, TIMBER_DARK)
	if variant == 0:
		_line(base, Vector2i(left + 1, top - 4), Vector2i(left + 1, top - 2), TIMBER_DARK)
		_line(base, Vector2i(right - 1, top - 4), Vector2i(right - 1, top - 2), TIMBER_DARK)
		_line(base, Vector2i(left, top - 5), Vector2i(right, top - 5), THATCH_SHADE)
	_note(Plan.BOX, left, right, 21, top - 1, Walling.STONE if stone_foot else Walling.MUD)


# --- Homes packed tighter (towns that grow into cities, part 2) ------------------------------

## A home a town packs tighter (DENSE_LABELS) in a people's style (`form`) and its region's
## way, its parts noted for its ruin: a row of houses sharing their walls, of timber
## ("row_houses") or of stone ("stone_row"), or a tenement, storeys over a stone ground floor.
func _dense_home(label: String, form: int, region: int, variant: int, base: Image) -> void:
	var stone := label == "stone_row"
	var tenement := label == "tenement"
	match form:
		Form.ROUND:
			if tenement:
				_round_tenement(region, variant, base)
			else:
				_round_row(stone, region, variant, base)
		Form.LONG:
			if tenement:
				_long_tenement(region, variant, base)
			else:
				_long_row(stone, region, variant, base)
		Form.COURT:
			if tenement:
				_court_tenement(region, variant, base)
			else:
				_court_row(stone, region, variant, base)
		_:
			if tenement:
				_tall_tenement(region, variant, base)
			else:
				_tall_row(stone, region, variant, base)


## Small dark windows at (x, y) for each x of `xs`, framed above in `frame` if it's seen (not
## transparent).
func _windows(base: Image, xs: Array, y: int, frame := Color(0, 0, 0, 0)) -> void:
	for x: int in xs:
		_paint(base, x, y, CHAR)
		if frame.a > 0.0:
			_paint(base, x, y - 1, frame)


## A line of `color` round a dome (`center`, `foot`, `rx` and `ry`, as _dome) and down both
## sides of the drum under it to `below`, over what's drawn behind it only, so the two read
## apart: drawn before the dome and its drum.
func _rim(base: Image, center: float, foot: int, rx: float, ry: float, below: int, color: Color) -> void:
	for y in range(foot - ceili(ry + 1.0), below + 1):
		for x in range(_from(center, rx + 1.0), _to(center, rx + 1.0) + 1):
			if x < 0 or x >= CELL.x or base.get_pixel(x, y).a < 0.5:
				continue
			var dy := minf(y - foot, 0.0)
			if Vector2((x + 0.5 - center) / (rx + 1.0), dy / (ry + 1.0)).length() <= 1.0 \
					and Vector2((x + 0.5 - center) / rx, dy / ry).length() > 1.0:
				_paint(base, x, y, color)


## A cluster of roundhouses, their walls joined (of stone and under cones of tiles, `stone`):
## two behind and one before them, each under its own cone of thatch (of shingles in the
## mountains, its walls of fieldstone); in the desert, domes of mud on low drums (of tiles on
## drums of stone), knobs on their tops, the near one's doorway in a painted frame (as a house
## of mud's). Smoke from one of them.
func _round_row(stone: bool, region: int, variant: int, base: Image) -> void:
	var desert := region == BuildingStyles.Region.DESERT
	var alpine := region == BuildingStyles.Region.ALPINE
	var walling := Walling.STONE if stone else (Walling.MUD if desert else (Walling.FIELDSTONE if alpine
			else Walling.DAUB))
	var roofing := Roofing.SHINGLES if alpine else (Roofing.TILES if stone else Roofing.STRAW)
	_shadow(base, Vector2i(8, 21), 8.5, 1.7, 0.3)
	for left: int in [0, 8]:
		var center := left + 4.0
		if desert:
			_wall(base, left, left + 7, 15, 18, walling, true)
			_dome(base, center, 14, 3.5, 4.5, Roofing.TILES if stone else Roofing.MUD, stone)
			_paint(base, left + 3, 9, STONE_DARK if stone else THATCH_DARK)
			_note(Plan.ROUND, left, left + 7, 18, 14, walling, stone, not stone)
		else:
			_wall(base, left, left + 7, 14, 18, walling, true)
			_cone(base, center, 3 if alpine else 5, 14, 4.5, roofing, stone, 0.9)
			_note(Plan.ROUND, left, left + 7, 18, 14, walling, stone)
		_paint(base, left + (5 if left == 0 else 2), 16, CHAR)
	if desert:
		_rim(base, 8.0, 16, 4.5, 5.5, 20, _roof_edge(stone))
		_wall(base, 3, 12, 17, 21, walling, true)
		_dome(base, 8.0, 16, 4.5, 5.5, Roofing.TILES if stone else Roofing.MUD, stone)
		_paint(base, 7, 10, STONE_DARK if stone else THATCH_DARK)
		var door := 6 if variant == 0 else 8
		_door(base, door, 21, 4 if stone else 3, 3 if stone else 2, CHAR, stone)
		if not stone:
			for y in range(18, 22):
				_paint(base, door - 1, y, OCHRE_PAINT)
				_paint(base, door + 2, y, OCHRE_PAINT)
			_line(base, Vector2i(door - 1, 18), Vector2i(door + 2, 18), OCHRE_PAINT)
		_note(Plan.ROUND, 3, 12, 21, 16, walling, stone, not stone)
	else:
		var eave := 16 if alpine else 17
		_wall(base, 3, 12, eave, 21, walling, true)
		_cone(base, 7.5, 7 if alpine else 9, eave, 5.5, roofing, stone, 0.9)
		var door := 6 if variant == 0 else 9
		_door(base, door, 21, 3, 2, TIMBER_DARK, stone)
		if stone:
			_line(base, Vector2i(door - 1, 18), Vector2i(door + 2, 18), STONE_LIGHT)  # Its lintel.
		_note(Plan.ROUND, 3, 12, 21, eave, walling, stone)
	if variant == 0:
		_smoke(base, 4, 3 if alpine else 4)
	else:
		_smoke(base, 12, 3 if alpine else 4)


## A round tenement: a great drum of storeys round a court open to the sky, its ground floor of
## stone and those above of daub (of logs over fieldstone in the mountains) under a ring of
## roof of thatch (of shingles), the court's far side showing over its near; rows of small
## windows, and an arched gate at its foot. In the desert, a drum of mud on stone, a parapet
## round its flat top, its windows framed in white.
func _round_tenement(region: int, variant: int, base: Image) -> void:
	var desert := region == BuildingStyles.Region.DESERT
	var alpine := region == BuildingStyles.Region.ALPINE
	_shadow(base, Vector2i(8, 21), 8.5, 1.8, 0.32)
	var top := 8 if desert else 9
	var upper := Walling.MUD if desert else (Walling.LOGS if alpine else Walling.DAUB)
	_wall(base, 0, 15, top, 21, upper, true)
	_wall(base, 0, 15, 16, 21, Walling.STONE, true)
	_line(base, Vector2i(0, 15), Vector2i(15, 15), TIMBER_DARK)  # The floor's beams.
	if desert:
		_flat_roof(base, 0, 15, top - 1, true, false)
		_windows(base, [3, 7, 11], 11, PLASTER)
		_windows(base, [1, 5, 9, 13], 14, PLASTER)
	else:
		_line(base, Vector2i(0, 12), Vector2i(15, 12), TIMBER_DARK)
		_windows(base, [2, 6, 10, 13], 11)
		_windows(base, [4, 8, 12], 14)
		# The ring of roof: its near side down over the walls, its far side seen across the
		# court, the court a dark gap between.
		var roofing := Roofing.SHINGLES if alpine else Roofing.STRAW
		for y in range(top - 4, top + 1):
			var inset := (top - y)
			for x in range(maxi(inset - 1, 0), 16 - maxi(inset - 1, 0)):
				_paint(base, x, y, _roof_edge(false) if y == top else _roof_px(roofing, false, x, y, x < 6))
		for x in range(5, 11):
			_paint(base, x, top - 3, CHAR)  # The court, open to the sky.
		_paint(base, 4, top - 3, THATCH_DARK)
		_paint(base, 11, top - 3, THATCH_DARK)
	_door(base, 7, 21, 4, 3, CHAR, true)
	_line(base, Vector2i(6, 17), Vector2i(10, 17), STONE_LIGHT)
	_paint(base, 3, 19, CHAR)
	_paint(base, 12, 19, CHAR)
	if variant == 1:
		_smoke(base, 3 if desert else 2, top - 5)
	_note(Plan.ROUND, 0, 15, 21, top, Walling.STONE)


## A longhouse row: three homes built end to end under their own runs of turf, the middle one's
## ridge higher (in the mountains, logs on fieldstone under steeper roofs), each with its door
## and a smoke hole; of stone under slate, a chimney at each join (`stone`). In the desert,
## three houses of mud (of stone) side by side, flat-roofed at heights of their own.
func _long_row(stone: bool, region: int, variant: int, base: Image) -> void:
	var desert := region == BuildingStyles.Region.DESERT
	var alpine := region == BuildingStyles.Region.ALPINE
	_shadow(base, Vector2i(8, 21), 8.5, 1.6, 0.28)
	var spans: Array[Vector2i] = [Vector2i(0, 5), Vector2i(5, 10), Vector2i(10, 15)]
	if desert:
		var walling := Walling.STONE if stone else Walling.MUD
		var tops: Array[int] = [13, 15, 11]
		if variant == 0:
			tops = [14, 11, 15]
		for k in 3:
			var span := spans[k]
			_wall(base, span.x, span.y, tops[k], 21, walling)
			_flat_roof(base, span.x, span.y, tops[k] - 1, stone, not stone)
			_paint(base, span.x + 3, tops[k] + 2, CHAR)
			_door(base, span.x + 2, 21, 3 if not stone else 4, 2, TIMBER_DARK if not stone else CHAR, stone)
			_note(Plan.BOX, span.x, span.y, 21, tops[k] - 1, walling)
		_line(base, Vector2i(5, 12), Vector2i(5, 21), DAUB_SHADE if not stone else STONE_DARK)
		_line(base, Vector2i(10, 12), Vector2i(10, 21), DAUB_SHADE if not stone else STONE_DARK)
		return
	var walling := Walling.STONE if stone else (Walling.LOGS if alpine else Walling.PLANKS)
	var roofing := Roofing.SLATE if stone else Roofing.TURF
	var ridges: Array[int] = [10, 8, 10]
	if alpine:
		ridges = [8, 6, 8]
	for k in 3:
		var span := spans[k]
		_wall(base, span.x, span.y, 16, 21, walling)
		if alpine and not stone:
			_wall(base, span.x, span.y, 19, 21, Walling.FIELDSTONE)
		_side_roof(base, span.x, span.y, ridges[k], 16, roofing, stone, 1)
		_door(base, span.x + 2, 21, 3, 2, TIMBER_DARK)
		if stone:
			_line(base, Vector2i(span.x + 1, 18), Vector2i(span.x + 4, 18), STONE_LIGHT)
		_note(Plan.BOX, span.x, span.y, 21, 16, walling, stone)
	for x: int in [5, 10]:
		_line(base, Vector2i(x, 16), Vector2i(x, 21), STONE_DARK if stone else TIMBER_DARK)
	if stone:
		for x: int in [5, 10]:
			_line(base, Vector2i(x, ridges[1] - 2), Vector2i(x, ridges[1] + 1), STONE)
			_paint(base, x, ridges[1] - 2, STONE_LIGHT)
		_smoke(base, 10 if variant == 0 else 5, ridges[1] - 4)
	else:
		for k in 3:
			_paint(base, spans[k].x + 2 + (k % 2), ridges[k], CHAR)  # Its smoke hole.
		_smoke(base, 7 if variant == 0 else 13, ridges[1] - 2)


## A galleried tenement: a long block of storeys, its ground floor of stone, two floors of
## tarred planks over it (logs in the mountains) with a gallery along the upper, its posts and
## rail, under a steep roof of slate (of turf on some), doors and windows in rows. In the
## desert, a stepped block of mud on stone, terrace over terrace, ladders up between them.
func _long_tenement(region: int, variant: int, base: Image) -> void:
	var desert := region == BuildingStyles.Region.DESERT
	var alpine := region == BuildingStyles.Region.ALPINE
	_shadow(base, Vector2i(8, 21), 8.5, 1.7, 0.3)
	if desert:
		# Three terraces, each set back from the one below.
		_wall(base, 0, 15, 15, 21, Walling.STONE)
		_flat_roof(base, 0, 15, 14, false, true)
		_wall(base, 2, 13, 10, 13, Walling.MUD)
		_flat_roof(base, 2, 13, 9, false, true)
		var high := 3 if variant == 0 else 8
		_wall(base, high, high + 5, 5, 8, Walling.MUD)
		_flat_roof(base, high, high + 5, 4, false, false)
		_windows(base, [2, 6, 10, 13], 18)
		_windows(base, [4, 8, 11], 12)
		_paint(base, high + 2, 7, CHAR)
		for x: int in [3, 8, 12]:
			_door(base, x, 21, 3, 1, TIMBER_DARK)
		_ladder(base, 14 if variant == 0 else 1, 10, 14)
		_ladder(base, 11 if variant == 0 else 4, 5, 9)
		_note(Plan.BOX, 0, 15, 21, 14, Walling.STONE)
		_note(Plan.BOX, 2, 13, 13, 9, Walling.MUD)
		return
	var timber := Walling.LOGS if alpine else Walling.PLANKS
	_wall(base, 0, 15, 9, 21, timber)
	_wall(base, 0, 15, 16, 21, Walling.STONE)
	_line(base, Vector2i(0, 15), Vector2i(15, 15), TIMBER_DARK)
	# The gallery along the upper floor, in the shade under the eaves.
	for x in range(0, 16):
		_paint(base, x, 10, PLASTER_SHADE)
		_paint(base, x, 11, PLASTER_SHADE)
	for x in range(0, 16, 3):
		_line(base, Vector2i(x, 10), Vector2i(x, 12), TIMBER)
	_line(base, Vector2i(0, 12), Vector2i(15, 12), TIMBER_DARK)
	var roofing := Roofing.TURF if variant == 1 and not alpine else Roofing.SLATE
	var ridge := 2 if alpine else 3
	_side_roof(base, 0, 15, ridge, 9, roofing, roofing == Roofing.SLATE, 3)
	_windows(base, [2, 5, 10, 13], 14)
	for x: int in [2, 7, 12]:
		_door(base, x, 21, 3, 2, TIMBER_DARK)
	_line(base, Vector2i(1, 18), Vector2i(14, 18), STONE_LIGHT)
	_line(base, Vector2i(4, ridge - 2), Vector2i(4, ridge + 1), STONE)
	_line(base, Vector2i(11, ridge - 2), Vector2i(11, ridge + 1), STONE)
	_smoke(base, 11, ridge - 4)
	_note(Plan.BOX, 0, 15, 21, 9, Walling.STONE, roofing == Roofing.SLATE)


## A block of courtyard houses: three white houses side by side, their gable ends to the front
## under roofs of tiles (slate in the mountains), the middle one higher; of dressed stone
## (`stone`). In the desert, three flat-roofed white houses of heights of their own round a
## shared court, a palm over the wall of some.
@warning_ignore("integer_division")
func _court_row(stone: bool, region: int, variant: int, base: Image) -> void:
	var desert := region == BuildingStyles.Region.DESERT
	var alpine := region == BuildingStyles.Region.ALPINE
	var walling := Walling.STONE if stone else (Walling.MUD if desert else Walling.DAUB)
	var roofing := Roofing.SLATE if alpine else Roofing.TILES
	_shadow(base, Vector2i(8, 21), 8.5, 1.6, 0.28)
	var spans: Array[Vector2i] = [Vector2i(0, 4), Vector2i(5, 10), Vector2i(11, 15)]
	if desert:
		if variant == 1:
			_yard_tree(base, 8, 6, true)
		var tops: Array[int] = [13, 12, 9]
		if variant == 0:
			tops = [12, 9, 13]
		for k in 3:
			var span := spans[k]
			_wall(base, span.x, span.y, tops[k], 21, walling)
			_flat_roof(base, span.x, span.y, tops[k] - 1, true, false)
			_paint(base, (span.x + span.y) / 2, tops[k] + 3, CHAR)
			_door(base, (span.x + span.y) / 2, 21, 3, 1 if k != 1 else 2, CHAR)
			_note(Plan.BOX, span.x, span.y, 21, tops[k] - 1, walling)
		return
	var apexes: Array[int] = [10, 8, 10]
	if alpine:
		apexes = [9, 7, 9]
	for k in 3:
		var span := spans[k]
		var center := (span.x + span.y + 1) / 2.0
		var half := (span.y - span.x + 1) / 2.0
		_wall(base, span.x, span.y, 14, 21, walling)
		_gable_end(base, center, apexes[k], 13, half, walling, roofing, true)
		_door(base, span.x + 1 if k != 1 else span.x + 2, 21, 3, 2 if k == 1 else 1, TIMBER_DARK)
		_paint(base, span.y - 1, 16, CHAR)
		_note(Plan.BOX, span.x, span.y, 21, 13, walling, true)
	for x: int in [4, 11]:
		_line(base, Vector2i(x, 14), Vector2i(x, 21), STONE_DARK if stone else PLASTER_SHADE)
	if variant == 1:
		_yard_wall(base, 12, 15, 19, 21, Walling.FIELDSTONE if alpine else walling)


## A courtyard tenement: a block of four storeys round a court, white walls (of fieldstone
## below in the mountains), shops opening onto the street under arches at its foot, rows of
## windows over them (on some, a balcony over the shops and awnings over them), under a long
## roof of tiles (slate in the mountains).
## In the desert, a white block a storey higher, its flat roof walled round, its windows
## shuttered in paint.
func _court_tenement(region: int, variant: int, base: Image) -> void:
	var desert := region == BuildingStyles.Region.DESERT
	var alpine := region == BuildingStyles.Region.ALPINE
	var walling := Walling.MUD if desert else Walling.DAUB
	_shadow(base, Vector2i(8, 21), 8.5, 1.7, 0.3)
	var top := 4 if desert else 7
	_wall(base, 1, 14, top, 21, walling)
	_wall(base, 1, 14, 17, 21, Walling.FIELDSTONE if alpine else Walling.STONE)
	_line(base, Vector2i(1, 16), Vector2i(14, 16), STONE_LIGHT)  # A cornice over the shops.
	for x: int in [2, 6, 10]:
		_door(base, x, 21, 3, 3, CHAR, true)
	for y in range(top + 2, 15, 3):
		_windows(base, [3, 6, 9, 12], y, OCHRE_PAINT if desert else Color(0, 0, 0, 0))
	if desert:
		_flat_roof(base, 1, 14, top - 1, true, false)
	else:
		_side_roof(base, 0, 15, top - 5, top - 1, Roofing.SLATE if alpine else Roofing.TILES, true, 3)
	if variant == 1:
		# A balcony of timber along the floor over the shops, doors out onto it, and awnings of
		# cloth over the shops.
		for x: int in [3, 6, 9, 12]:
			_paint(base, x, 13, CHAR)
		_line(base, Vector2i(2, 14), Vector2i(13, 14), TIMBER_DARK)
		for x: int in [2, 6, 10]:
			for dx in 3:
				_paint(base, x + dx, 18, OCHRE_PAINT if dx != 1 else SAIL)
	_note(Plan.BOX, 1, 14, 21, top - 1, Walling.STONE, not desert)


## A row of tall houses: three narrow houses shoulder to shoulder, their gables to the street
## (of reed, of shingles in the mountains), timber-framed upper floors jutting over lower ones
## of daub (of stone, `stone`, under tiles), each its own height. In the desert, three towers
## of mud (of stone) side by side, storeys high, their windows framed in white.
@warning_ignore("integer_division")
func _tall_row(stone: bool, region: int, variant: int, base: Image) -> void:
	var desert := region == BuildingStyles.Region.DESERT
	var alpine := region == BuildingStyles.Region.ALPINE
	_shadow(base, Vector2i(8, 21), 8.5, 1.6, 0.28)
	var spans: Array[Vector2i] = [Vector2i(0, 4), Vector2i(5, 10), Vector2i(11, 15)]
	var tops: Array[int] = [5, 6, 2]
	if variant == 0:
		tops = [6, 3, 7]
	if desert:
		var walling := Walling.STONE if stone else Walling.MUD
		for k in 3:
			var span := spans[k]
			_wall(base, span.x, span.y, tops[k], 21, walling)
			_flat_roof(base, span.x, span.y, tops[k] - 1, true, false)
			var middle := (span.x + span.y) / 2
			for y in range(tops[k] + 3, 18, 4):
				_paint(base, middle, y, CHAR)
				_paint(base, middle, y - 1, PLASTER)
			_door(base, middle, 21, 3, 1, TIMBER_DARK)
			_note(Plan.BOX, span.x, span.y, 21, tops[k] - 1, walling)
		return
	var lower := Walling.STONE if stone else (Walling.LOGS if alpine else Walling.DAUB)
	var upper := Walling.LOGS if alpine else Walling.FRAME
	var roofing := Roofing.SHINGLES if alpine else (Roofing.TILES if stone else Roofing.REED)
	for k in 3:
		var span := spans[k]
		var center := (span.x + span.y + 1) / 2.0
		var half := (span.y - span.x + 1) / 2.0
		var eave := tops[k] + 5
		_wall(base, span.x, span.y, 16, 21, lower)
		_wall(base, span.x, span.y, eave + 1, 15, upper)
		_line(base, Vector2i(span.x, 15), Vector2i(span.y, 15), TIMBER_DARK)  # The jetty.
		_gable(base, center, tops[k], eave, half + 0.5, roofing, stone)
		var middle := int(center)
		_paint(base, middle, eave + 3, CHAR)
		if eave + 7 < 15:
			_paint(base, middle, eave + 6, CHAR)
		_door(base, span.x + 1, 21, 3, 2, TIMBER_DARK)
		_note(Plan.BOX, span.x, span.y, 21, eave, lower, stone)


## A tall tenement: a block of five storeys, its ground floor of stone, timber-framed floors
## over it each jutting a little further (logs in the mountains), rows of windows, under a
## steep gable of reed (of shingles); in the desert, a tower block of mud six storeys high on a
## stone foot, a parapet round its top, its windows framed in white.
@warning_ignore("integer_division")
func _tall_tenement(region: int, variant: int, base: Image) -> void:
	var desert := region == BuildingStyles.Region.DESERT
	var alpine := region == BuildingStyles.Region.ALPINE
	_shadow(base, Vector2i(8, 21), 7.5, 1.6, 0.32)
	if desert:
		_wall(base, 2, 13, 2, 21, Walling.MUD)
		_wall(base, 2, 13, 17, 21, Walling.STONE)
		_flat_roof(base, 2, 13, 1, true, false)
		for y in range(5, 17, 3):
			_windows(base, [4, 7, 10] if (y / 3) % 2 == 0 else [5, 9], y, PLASTER)
		_door(base, 7, 21, 4, 2, TIMBER_DARK)
		if variant == 1:
			_line(base, Vector2i(12, 0), Vector2i(12, 1), TIMBER_DARK)
			_line(base, Vector2i(3, 0), Vector2i(12, 0), THATCH_SHADE)
		_note(Plan.BOX, 2, 13, 21, 1, Walling.MUD)
		return
	var upper := Walling.LOGS if alpine else Walling.FRAME
	_wall(base, 3, 12, 16, 21, Walling.STONE)
	for storey in 3:
		var foot := 15 - storey * 3
		var reach := storey / 2
		_wall(base, 3 - reach, 12 + reach, foot - 2, foot, upper)
		_line(base, Vector2i(2 - reach, foot), Vector2i(13 + reach, foot), TIMBER_DARK)
		_windows(base, [5, 8, 10] if storey % 2 == 0 else [4, 7, 11], foot - 1)
	_gable(base, 7.5, 0, 6, 6.5, Roofing.SHINGLES if alpine else Roofing.REED)
	_paint(base, 7, 3, CHAR)
	_door(base, 6 if variant == 0 else 8, 21, 3, 2, TIMBER_DARK)
	_line(base, Vector2i(5, 18), Vector2i(10, 18), STONE_LIGHT)
	_paint(base, 11 if variant == 0 else 4, 19, CHAR)
	_note(Plan.BOX, 3, 12, 21, 6, Walling.STONE)


# --- Temples grown great, and their modules ----------------------------------------------------

## A great temple, a priests' house or a temple's tower (TEMPLE_LABELS), in a people's style
## (`form`) and its region's way, its parts noted for its ruin.
func _temple_complex(label: String, form: int, region: int, variant: int, base: Image) -> void:
	match label:
		"great_temple":
			_great_temple(form, region, variant, base)
		"priests_house":
			_priests_house(form, region, variant, base)
		_:
			_temple_tower(form, region, variant, base)


## A temple rebuilt as a great temple, filling its tile and rising high over the roofs round it,
## gilded at its top: for roundhouse builders a great dome on a ring of columns (two drums
## under two steep roofs in the mountains, a dome between half-domes in the desert); for
## longhouse builders a long hall between two towers; for courtyard builders a temple of
## columns under a pediment (behind two great pylons in the desert); for tall-house builders a
## temple of four roofs, one above another (a stepped mound in the desert).
@warning_ignore("integer_division")
func _great_temple(form: int, region: int, variant: int, base: Image) -> void:
	var desert := region == BuildingStyles.Region.DESERT
	var alpine := region == BuildingStyles.Region.ALPINE
	var roofing := Roofing.SHINGLES if alpine else (Roofing.SLATE if form == Form.LONG else Roofing.TILES)
	match form:
		Form.ROUND:
			if desert:
				# A great dome of red tiles on a plastered drum banded with ochre, half-domes over
				# its two wings, a lantern and a gilded finial on top.
				_shadow(base, Vector2i(8, 22), 8.0, 1.6, 0.32)
				_steps(base, 0, 15, 22, 2)
				_wall(base, 0, 15, 15, 20, Walling.PLASTER)
				_dome(base, 2.0, 15, 2.0, 3.0, Roofing.TILES, true)
				_dome(base, 14.0, 15, 2.0, 3.0, Roofing.TILES, true)
				_wall(base, 3, 12, 11, 20, Walling.PLASTER, true)
				for x in range(3, 13):
					_paint(base, x, 13, OCHRE_PAINT if x % 2 == 0 else DAUB_SHADE)
				_dome(base, 8.0, 11, 5.5, 6.5, Roofing.TILES, true)
				_wall(base, 7, 8, 3, 4, Walling.PLASTER)
				_line(base, Vector2i(7, 2), Vector2i(8, 2), GOLD_DARK)
				_paint(base, 7 + variant, 1, GOLD)
				_door(base, 6, 20, 4, 4, CHAR, true)
				_note(Plan.ROUND, 3, 12, 21, 11, Walling.PLASTER, true)
				_note(Plan.BOX, 0, 15, 21, 15, Walling.PLASTER)
			elif alpine:
				# A tall round temple of stone: two drums, one above the other, each under a steep
				# cone of shingles, narrow windows round them, a gilded finial on top.
				_shadow(base, Vector2i(8, 22), 8.0, 1.6, 0.32)
				_steps(base, 0, 15, 22, 1)
				_wall(base, 1, 14, 14, 21, Walling.STONE, true)
				for x: int in [4, 11]:
					_line(base, Vector2i(x, 16), Vector2i(x, 17), CHAR)
				_door(base, 7, 21, 4, 2, TIMBER_DARK, true)
				_cone(base, 8.0, 4, 13, 8.0, roofing, true, 1.0, 9)
				_wall(base, 4, 11, 6, 9, Walling.STONE, true)
				_line(base, Vector2i(6, 7), Vector2i(6, 8), CHAR)
				_line(base, Vector2i(9, 7), Vector2i(9, 8), CHAR)
				_cone(base, 8.0, 1, 6, 5.0, roofing, true)
				_line(base, Vector2i(7, 0), Vector2i(8, 0), GOLD if variant == 0 else GOLD_DARK)
				_note(Plan.ROUND, 1, 14, 21, 13, Walling.STONE, true)
			else:
				# A great dome of tiles on a ring of columns, a lantern on its top, gilded;
				# stepped all round, its dim inside seen between the columns.
				_shadow(base, Vector2i(8, 22), 8.0, 1.6, 0.32)
				_steps(base, 0, 15, 22, 3)
				for y in range(13, 20):
					for x in range(1, 15):
						_paint(base, x, y, STONE_DARK.darkened(0.25))
				for x: int in [1, 3, 5, 10, 12, 14]:
					_line(base, Vector2i(x, 13), Vector2i(x, 19), STONE_LIGHT if x < 8 else STONE)
				_door(base, 7, 19, 4, 2, GOLD_DARK)
				_line(base, Vector2i(0, 12), Vector2i(15, 12), STONE_LIGHT)
				_line(base, Vector2i(1, 11), Vector2i(14, 11), STONE)
				_wall(base, 2, 13, 9, 10, Walling.STONE)
				_dome(base, 8.0, 9, 6.0, 6.0, Roofing.TILES, true)
				if variant == 1:
					_line(base, Vector2i(3, 9), Vector2i(12, 9), GOLD_DARK)  # A gilded band round its foot.
				_wall(base, 7, 8, 1, 2, Walling.STONE)
				_line(base, Vector2i(7, 0), Vector2i(8, 0), GOLD)
				_note(Plan.ROUND, 1, 14, 21, 9, Walling.STONE, true)
		Form.LONG:
			# A long hall between two towers at its ends, a great arched door in its middle and
			# tall windows; spires on the towers (domes over parapets in the desert), gilded.
			var hall := Walling.PLASTER if desert else Walling.STONE
			_shadow(base, Vector2i(8, 22), 8.5, 1.6, 0.32)
			_steps(base, 0, 15, 22, 1)
			_wall(base, 3, 12, 14, 21, hall)
			var ridge := 7 if alpine else 9
			if desert:
				_flat_roof(base, 3, 12, 13, true, false)
			else:
				_side_roof(base, 3, 12, ridge, 13, roofing, true, 1)
			for x: int in [5, 10]:
				_line(base, Vector2i(x, 15), Vector2i(x, 17), CHAR)
			_door(base, 6, 21, 5, 4, CHAR, true)
			_paint(base, 7, 15, GOLD_DARK)  # Its round window.
			_paint(base, 8, 15, GOLD_DARK)
			var top := 6 if desert else 5
			for left: int in [0, 12]:
				_wall(base, left, left + 3, top, 21, hall)
				_line(base, Vector2i(left + 1, top + 2), Vector2i(left + 1, top + 3), CHAR)
				_line(base, Vector2i(left + 2, top + 2), Vector2i(left + 2, top + 3), CHAR)
				_line(base, Vector2i(left + 1, top + 8), Vector2i(left + 1, top + 9), CHAR)
				if desert:
					_flat_roof(base, left, left + 3, top - 1, true, false)
					_dome(base, left + 2.0, top - 1, 1.5, 2.0, Roofing.TILES, true)
					_paint(base, left + 1 + variant, top - 4, GOLD)
				else:
					_cone(base, left + 2.0, 1, top - 1, 2.5, roofing, true, 0.8 if variant == 1 else 1.0)
					_paint(base, left + 1 + (1 if left > 8 else 0), 0, GOLD)
			if variant == 1 and not desert:
				_line(base, Vector2i(7, ridge - 4), Vector2i(7, ridge - 1), GOLD_DARK)  # A gilded spirelet on its ridge.
				_line(base, Vector2i(8, ridge - 3), Vector2i(8, ridge - 1), GOLD)
			_note(Plan.BOX, 3, 12, 21, 13, hall, not desert)
			_note(Plan.BOX, 0, 3, 21, top - 1, hall, not desert)
			_note(Plan.BOX, 12, 15, 21, top - 1, hall, not desert)
		Form.COURT:
			if desert:
				# Two great pylons either side of a tall gate, sloping in as they rise, painted in
				# bands, a gilded disc over the gate, banners flying from their tops.
				_shadow(base, Vector2i(8, 22), 8.5, 1.6, 0.32)
				_steps(base, 0, 15, 22, 1)
				for y in range(5, 22):
					var inset := (21 - y) / 6
					for x in range(inset, 7):
						_paint(base, x, y, _wall_px(Walling.MUD, x, y, true))
					for x in range(9, 16 - inset):
						_paint(base, x, y, _wall_px(Walling.MUD, x, y, false))
				_flat_roof(base, 2, 6, 5, false, false)
				_flat_roof(base, 9, 13, 5, false, false)
				for x in range(0, 16):
					if x < 7 or x > 8:
						_paint(base, x, 9, OCHRE_PAINT if x % 2 == 0 else DAUB_SHADE)
						_paint(base, x, 15, OCHRE_PAINT if x % 2 == 1 else DAUB_SHADE)
				_door(base, 7, 21, 10)
				_line(base, Vector2i(6, 11), Vector2i(9, 11), THATCH_SHADE)
				_paint(base, 7, 10, GOLD)
				_paint(base, 8, 10, GOLD_DARK)
				for x: int in [3, 12]:
					_line(base, Vector2i(x, 0), Vector2i(x, 3), TIMBER_DARK)
					_paint(base, x + 1, 0, BANNER if variant == 0 else GOLD_DARK)
					_paint(base, x + 1, 1, BANNER_SHADE if variant == 0 else GOLD_DARK)
				_note(Plan.MOUND, 0, 6, 21, 5, Walling.MUD)
				_note(Plan.MOUND, 9, 15, 21, 5, Walling.MUD)
			else:
				# A temple of columns on a stepped base, a painted frieze over them, under a
				# pediment roofed with tiles (steep, of slate, in the mountains), gilded at its
				# peak and corners, a gilded disc in its gable.
				_shadow(base, Vector2i(8, 22), 8.5, 1.6, 0.32)
				_steps(base, 0, 15, 22, 3)
				for y in range(12, 20):
					for x in range(1, 15):
						_paint(base, x, y, STONE_DARK.darkened(0.25))
				for x: int in [1, 3, 5, 10, 12, 14]:
					_line(base, Vector2i(x, 12), Vector2i(x, 19), STONE_LIGHT if x < 8 else STONE)
				_door(base, 7, 19, 4, 2, GOLD_DARK)
				_line(base, Vector2i(0, 11), Vector2i(15, 11), STONE_LIGHT)
				for x in range(0, 16):
					_paint(base, x, 10, OCHRE_PAINT if x % 2 == 0 else STONE)
				var apex := 2 if alpine else 4
				_gable_end(base, 8.0, apex, 9, 8.0, Walling.STONE, Roofing.SLATE if alpine else Roofing.TILES, true)
				_paint(base, 7, 7 if alpine else 8, GOLD)
				_paint(base, 8, 7 if alpine else 8, GOLD_DARK)
				_paint(base, 7, apex - 1, GOLD)
				_paint(base, 8, apex - 1, GOLD)
				if variant == 1:
					_paint(base, 0, 8, GOLD)
					_paint(base, 15, 8, GOLD)
				_note(Plan.BOX, 1, 14, 21, 9, Walling.STONE, true)
		_:
			if desert:
				# A stepped mound of mud brick, four stages each narrower, painted along their
				# edges, a stair up its middle to a small domed shrine on top, gilded.
				_shadow(base, Vector2i(8, 22), 8.5, 1.6, 0.32)
				var stages := [Vector3i(0, 15, 18), Vector3i(2, 13, 14), Vector3i(4, 11, 10), Vector3i(6, 9, 6)]
				for k in stages.size():
					var stage: Vector3i = stages[k]
					_wall(base, stage.x, stage.y, stage.z, stage.z + 3 + (1 if k == 0 else 0), Walling.MUD)
					for x in range(stage.x, stage.y + 1):
						_paint(base, x, stage.z, OCHRE_PAINT if x % 2 == k % 2 else THATCH)
				for y in range(7, 22):
					_paint(base, 7, y, THATCH if y % 2 == 0 else DAUB_SHADE)  # The stair.
					_paint(base, 8, y, THATCH_SHADE if y % 2 == 0 else DAUB_SHADE)
				_dome(base, 8.0, 5, 2.5, 2.5, Roofing.TILES, true)
				_paint(base, 7 + variant, 1, GOLD)
				_paint(base, 7 + variant, 2, GOLD_DARK)
				_note(Plan.MOUND, 0, 15, 21, 6, Walling.MUD)
			else:
				# A temple of four roofs, one above another, each smaller, on a storey of stone;
				# its doorway's posts painted, a gilded spire on top.
				var storeys := Walling.STAVES if alpine else Walling.STONE
				_shadow(base, Vector2i(8, 22), 8.0, 1.6, 0.32)
				_steps(base, 0, 15, 22, 1)
				_wall(base, 2, 13, 17, 21, Walling.STONE)
				_door(base, 7, 21, 4, 2, CHAR, true)
				_line(base, Vector2i(6, 18), Vector2i(6, 21), OCHRE_PAINT)
				_line(base, Vector2i(9, 18), Vector2i(9, 21), OCHRE_PAINT)
				var halves := [8.0, 6.5, 5.0, 3.5]
				for k in 4:
					var eave: int = 16 - k * 4
					var half: float = halves[k]
					if k < 3:
						_cone(base, 8.0, eave - 6, eave, half, roofing, not alpine, 1.0, eave - 2)
					else:
						_cone(base, 8.0, 1, eave, half, roofing, not alpine)
					if k > 0:
						var reach := roundi(halves[k - 1] - 3.0)
						_wall(base, 8 - reach, 7 + reach, eave + 1, eave + 1, storeys)
				_line(base, Vector2i(7, 0), Vector2i(8, 0), GOLD if variant == 0 else GOLD_DARK)
				_note(Plan.BOX, 2, 13, 21, 16, Walling.STONE)


## A temple's priests' house (Modules.Kind.PRIESTS_HOUSE): a modest house in its people's
## style, a sign of their faith on it, and the priests' herb garden fenced beside it; for
## courtyard builders, a house round a cloister, its arcade along the yard's front.
@warning_ignore("integer_division")
func _priests_house(form: int, region: int, variant: int, base: Image) -> void:
	var desert := region == BuildingStyles.Region.DESERT
	var alpine := region == BuildingStyles.Region.ALPINE
	var right := variant == 1  # The garden to the left, the house to the right.
	var house := Vector2i(5, 15) if right else Vector2i(0, 10)
	var garden := Vector2i(0, 4) if right else Vector2i(11, 15)
	match form:
		Form.ROUND:
			# A round house, its drum of stone (of mud in the desert, under a dome), under a cone
			# of thatch (of shingles in the mountains), the faith's sign on top.
			var walling := Walling.MUD if desert else (Walling.FIELDSTONE if alpine else Walling.STONE)
			var center := (house.x + house.y + 1) / 2.0
			_shadow(base, Vector2i(roundi(center), 21), 6.0, 1.5, 0.26)
			_wall(base, house.x + 1, house.y - 1, 15, 21, walling, true)
			_door(base, roundi(center) - 1, 21, 3, 2, TIMBER_DARK)
			if desert:
				_dome(base, center, 15, 4.5, 5.0, Roofing.MUD, false, true)
				_spirit(base, roundi(center) - 1, 9, variant + 1)
			else:
				_cone(base, center, 6, 15, 5.5, Roofing.SHINGLES if alpine else Roofing.STRAW)
				_spirit(base, roundi(center) - 1, 5, variant + 1)
			_note(Plan.ROUND, house.x + 1, house.y - 1, 21, 15, walling)
		Form.LONG:
			# A long house of two storeys, timber over stone (all of mud in the desert, its roof
			# flat), a bell hung in a little turret on its roof.
			var lower := Walling.MUD if desert else Walling.STONE
			_shadow(base, Vector2i(house.x + 5, 21), 6.5, 1.5, 0.26)
			_wall(base, house.x, house.y, 17, 21, lower)
			_wall(base, house.x, house.y, 13, 16, Walling.MUD if desert else Walling.FRAME)
			_door(base, house.x + 4, 21, 3, 2, TIMBER_DARK)
			_paint(base, house.x + 2, 15, CHAR)
			_paint(base, house.x + 8, 15, CHAR)
			var bell := house.x + 5
			if desert:
				_flat_roof(base, house.x, house.y, 12, true, false)
				_line(base, Vector2i(bell - 1, 8), Vector2i(bell - 1, 10), DAUB_SHADE)
				_line(base, Vector2i(bell + 1, 8), Vector2i(bell + 1, 10), DAUB_SHADE)
				_line(base, Vector2i(bell - 1, 7), Vector2i(bell + 1, 7), DAUB)
			else:
				_side_roof(base, house.x, house.y, 9 if alpine else 10, 12, Roofing.SHINGLES if alpine else Roofing.TURF,
						false, 2)
				_line(base, Vector2i(bell - 1, 6), Vector2i(bell - 1, 8), TIMBER_DARK)
				_line(base, Vector2i(bell + 1, 6), Vector2i(bell + 1, 8), TIMBER_DARK)
				_line(base, Vector2i(bell - 2, 5), Vector2i(bell + 2, 5), TIMBER_DARK)
				_paint(base, bell, 4, TIMBER_DARK)
			_paint(base, bell, 8 if desert else 7, GOLD_DARK)  # The bell.
			_note(Plan.BOX, house.x, house.y, 21, 12, lower)
		Form.COURT:
			# A house round a cloister: the arcade along the front of its yard, columns and
			# arches, and the house behind under its roof (flat in the desert, steep and of
			# slate in the mountains), a bell hung in the cote on its gable.
			var walls := Walling.MUD if desert else Walling.PLASTER
			_shadow(base, Vector2i(8, 21), 8.0, 1.6, 0.28)
			_wall(base, 2, 13, 11, 16, walls)
			if desert:
				_flat_roof(base, 2, 13, 10, true, false)
			else:
				_gable(base, 7.5, 5 if alpine else 7, 11, 6.5, Roofing.SLATE if alpine else Roofing.TILES, true)
			var shade := DAUB_SHADE if desert else PLASTER_SHADE
			var top := 9 if desert else (5 if alpine else 7)  # The top of its roof.
			_line(base, Vector2i(6, top - 3), Vector2i(6, top), shade)
			_line(base, Vector2i(9, top - 3), Vector2i(9, top), shade)
			_line(base, Vector2i(6, top - 4), Vector2i(9, top - 4), DAUB if desert else PLASTER)
			_paint(base, 7, top - 2, GOLD_DARK)  # The bell.
			_wall(base, 0, 15, 16, 21, walls)
			for x in range(0, 16):
				_paint(base, x, 16, STONE_LIGHT if desert else PLASTER)
			for x: int in [2, 6, 10, 13]:
				for y in range(18, 22):
					_paint(base, x, y, Color(0, 0, 0, 0.35))  # The arches,
					_paint(base, x + 1, y, Color(0, 0, 0, 0.35))
				_paint(base, x, 17, shade)  # rounded.
			_paint(base, 8, 18 + variant, LEAF)  # A green glimpse of the garden in the cloister.
			_note(Plan.BOX, 2, 13, 16, 10, walls)
			_note(Plan.YARD, 0, 15, 21, 16, walls)
			return  # Its garden is the cloister's.
		_:
			# A narrow house of three storeys, its timbers showing (of mud in the desert, with a
			# flat roof), under a steep roof, the faith's sign at its peak, a gallery high up.
			var walling := Walling.MUD if desert else Walling.FRAME
			var left := house.x + 1
			var right_edge := house.y - 1
			_shadow(base, Vector2i((left + right_edge) / 2 + 1, 21), 5.0, 1.4, 0.26)
			_wall(base, left, right_edge, 9, 21, walling)
			_line(base, Vector2i(left, 15), Vector2i(right_edge, 15), TIMBER_DARK if not desert else DAUB_SHADE)
			_door(base, (left + right_edge) / 2, 21, 3, 2, TIMBER_DARK)
			_paint(base, left + 2, 12, CHAR)
			_paint(base, right_edge - 2, 17, CHAR)
			var middle := (left + right_edge + 1) / 2.0
			if desert:
				_flat_roof(base, left, right_edge, 8, true, false)
				_spirit(base, roundi(middle) - 1, 5, variant + 1)
			else:
				_gable(base, middle, 2, 8, (right_edge - left + 3) / 2.0, Roofing.SHINGLES if alpine else Roofing.REED)
				_spirit(base, roundi(middle) - 1, 1, variant + 1)
			_line(base, Vector2i(left - 1, 13), Vector2i(right_edge + 1, 13), TIMBER)  # The gallery.
			_note(Plan.BOX, left, right_edge, 21, 8, walling)
	_herb_garden(base, garden.x, garden.y, desert, variant)


## The priests' herb garden, from x `left` to `right`: a low fence (a mud wall in the desert)
## round rows of herbs, and a straw beehive or a small tree.
func _herb_garden(base: Image, left: int, right: int, desert: bool, variant: int) -> void:
	for x in range(left, right + 1):
		_paint(base, x, 21, DAUB_SHADE if desert else TIMBER_DARK)
		if (x - left) % 2 == 0 and not desert:
			_paint(base, x, 20, TIMBER)
	for y: int in [17, 19]:
		for x in range(left + 1, right):
			_paint(base, x, y, (LEAF_LIGHT if (x + y) % 3 == 0 else LEAF) if not desert or x % 2 == 0 else VEG_LEAF_DARK)
	if variant == 0:
		_haystack(base, left + 1.5, 16, 1.5, 2.0)  # A straw hive.
	elif desert:
		_yard_tree(base, left + 1, 10, true)
	else:
		_yard_tree(base, (left + right) / 2, 13)


## A temple's tower (Modules.Kind.TOWER), standing high beside it, seen from far off: for
## roundhouse builders a round tower under a cone (a dome in the desert); for longhouse
## builders a square bell tower, its bell in the arches at its top, under a spire (a parapet
## and a dome in the desert); for courtyard builders a gate tower, an arched way through its
## foot, under a low pyramid of tiles (flat, behind a parapet, in the desert); for tall-house
## builders a tower in stages under a needle spire.
@warning_ignore("integer_division")
func _temple_tower(form: int, region: int, variant: int, base: Image) -> void:
	var desert := region == BuildingStyles.Region.DESERT
	var alpine := region == BuildingStyles.Region.ALPINE
	var walling := Walling.MUD if desert else (Walling.FIELDSTONE if alpine else Walling.STONE)
	var roofing := Roofing.SHINGLES if alpine else Roofing.SLATE
	match form:
		Form.ROUND:
			_shadow(base, Vector2i(8, 22), 4.5, 1.3, 0.3)
			_wall(base, 5, 10, 7, 21, walling, true)
			_line(base, Vector2i(7, 9), Vector2i(7, 10), CHAR)
			_paint(base, 8, 14, CHAR)
			_door(base, 7, 19, 3, 2, TIMBER_DARK, true)  # Its door up off the ground.
			_line(base, Vector2i(6, 20), Vector2i(9, 20), STONE_LIGHT)
			if desert:
				_dome(base, 8.0, 6, 3.5, 3.5, Roofing.TILES, true)
				_paint(base, 7 + variant, 1, GOLD)
			else:
				_cone(base, 8.0, 0, 6, 3.5 if variant == 0 else 4.0, roofing, true)
			_note(Plan.ROUND, 5, 10, 21, 6, walling, true)
		Form.LONG:
			_shadow(base, Vector2i(8, 22), 5.0, 1.3, 0.3)
			_wall(base, 4, 11, 8, 21, walling)
			for x: int in [5, 9]:  # The arches its bell hangs in.
				for y in range(9, 12):
					_paint(base, x, y, CHAR)
					_paint(base, x + 1, y, CHAR)
				_paint(base, x, 9, STONE_LIGHT if desert else _wall_px(walling, x, 9, true))
			_paint(base, 6 if variant == 0 else 9, 11, GOLD_DARK)  # The bell.
			_line(base, Vector2i(7, 15), Vector2i(7, 16), CHAR)
			_door(base, 7, 21, 3, 2, TIMBER_DARK, true)
			if desert:
				_flat_roof(base, 4, 11, 7, true, false)
				_dome(base, 8.0, 6, 2.0, 2.5, Roofing.TILES, true)
				_line(base, Vector2i(7, 2), Vector2i(8, 2), GOLD)
			else:
				_cone(base, 8.0, 1, 7, 4.5, roofing, true, 1.3 if variant == 1 else 1.0)
				_line(base, Vector2i(7, 0), Vector2i(8, 0), GOLD_DARK)
			_note(Plan.BOX, 4, 11, 21, 7, walling, true)
		Form.COURT:
			var walls := Walling.MUD if desert else (Walling.STONE if alpine else Walling.PLASTER)
			_shadow(base, Vector2i(8, 22), 6.5, 1.4, 0.3)
			_wall(base, 2, 13, 8, 21, walls)
			for y in range(16, 22):
				for x in range(6, 10):
					_paint(base, x, y, Color(0, 0, 0, 0.45))  # The way through,
			_paint(base, 6, 16, _wall_px(walls, 6, 16, true))  # arched.
			_paint(base, 9, 16, _wall_px(walls, 9, 16, false))
			for x: int in [4, 11]:
				_line(base, Vector2i(x, 10), Vector2i(x, 11), CHAR)
			_line(base, Vector2i(2, 14), Vector2i(13, 14), OCHRE_PAINT if variant == 0 else STONE_LIGHT)
			if desert:
				_flat_roof(base, 2, 13, 7, true, false)
				_spirit(base, 7, 4, variant + 1)
			else:
				_cone(base, 8.0, 2 if alpine else 3, 7, 6.5, Roofing.SLATE if alpine else Roofing.TILES, true, 0.9)
				_line(base, Vector2i(7, 1 if alpine else 2), Vector2i(8, 1 if alpine else 2), GOLD)
			_note(Plan.BOX, 2, 13, 21, 7, walls)
		_:
			_shadow(base, Vector2i(8, 22), 4.5, 1.3, 0.3)
			if desert:
				_wall(base, 4, 11, 15, 21, walling)
				_wall(base, 5, 10, 9, 14, walling)
				_wall(base, 6, 9, 5, 8, walling)
				for ledge: Vector3i in [Vector3i(4, 11, 15), Vector3i(5, 10, 9), Vector3i(6, 9, 5)]:
					_line(base, Vector2i(ledge.x - 1, ledge.z), Vector2i(ledge.y + 1, ledge.z), OCHRE_PAINT)
				_cone(base, 8.0, 1, 4, 1.5, Roofing.TILES, true)
				_line(base, Vector2i(7, 0), Vector2i(8, 0), GOLD)
			else:
				_wall(base, 5, 10, 8, 21, walling)
				for y: int in [12, 16]:
					_line(base, Vector2i(4, y), Vector2i(11, y), STONE_LIGHT)  # Its stages' ledges.
				_line(base, Vector2i(7, 10), Vector2i(7, 11), CHAR)
				_line(base, Vector2i(8, 14), Vector2i(8, 15), CHAR)
				_door(base, 7, 21, 3, 2, CHAR, true)
				_cone(base, 8.0, 1, 7, 3.0, Roofing.SHINGLES if alpine else Roofing.TILES, true, 1.4)
				if variant == 1:
					for x: int in [5, 10]:
						_line(base, Vector2i(x, 5), Vector2i(x, 7), STONE_DARK)  # Pinnacles.
				_line(base, Vector2i(7, 0), Vector2i(8, 0), GOLD)
			_note(Plan.BOX, 4, 11, 21, 7, walling, true)


## Steps along the foot of a building, from `left` to `right`: the lowest at y `foot`, `count`
## of them, each a pixel in from the one below at both ends.
func _steps(base: Image, left: int, right: int, foot: int, count: int) -> void:
	for k in count:
		for x in range(left + k, right - k + 1):
			var color := STONE_DARK if k == 0 else (STONE if (x + k) % 2 == 0 else STONE_LIGHT)
			_paint(base, x, foot - k, color)


# --- Rulers' tombs (Tombs) ---------------------------------------------------------------------

## A ruling house's stone tomb or royal tomb (TOMB_LABELS), in its people's style (`form`) and
## its region's way, its parts noted for its ruin.
func _tomb(royal: bool, form: int, region: int, variant: int, base: Image) -> void:
	if royal:
		_royal_tomb(form, region, variant, base)
	else:
		_stone_tomb(form, region, variant, base)


## A ruling house's stone tomb, out among its town's fields: for roundhouse builders a beehive
## tomb, its corbelled dome turfed over, a lintel over its door (under a steep stone cone in
## the mountains; a whitewashed cube under a dome in the desert); for longhouse builders a long
## chamber of great slabs under a roof of stone (a mastaba in the desert, low and battered,
## with a false door); for courtyard builders a little temple, columns under a pediment, on a
## stepped base (a painted cornice over its door in the desert); for tall-house builders a
## tower tomb, its door high up and bands of carving round it, its top stepped (crenellated in
## the desert).
@warning_ignore("integer_division")
func _stone_tomb(form: int, region: int, variant: int, base: Image) -> void:
	var desert := region == BuildingStyles.Region.DESERT
	var alpine := region == BuildingStyles.Region.ALPINE
	var walling := Walling.MUD if desert else (Walling.FIELDSTONE if alpine else Walling.STONE)
	match form:
		Form.ROUND:
			_shadow(base, Vector2i(8, 21), 6.0, 1.4, 0.3)
			if desert:
				_wall(base, 4, 11, 15, 21, Walling.PLASTER)
				_dome(base, 8.0, 14, 4.0, 4.5, Roofing.TILES, true)
				_paint(base, 7, 9, GOLD)
				_door(base, 7, 21, 3, 2, CHAR, true)
				_note(Plan.BOX, 4, 11, 21, 15, Walling.PLASTER, true)
			else:
				_wall(base, 3, 12, 17, 21, walling, true)
				if alpine:
					_cone(base, 8.0, 8, 17, 5.5, Roofing.SLATE)
				else:
					_mound(base, 8.0, 17, 5.0, 6.0)
				_door(base, 7, 21, 3, 2, CHAR)
				_line(base, Vector2i(6, 18), Vector2i(9, 18), STONE_LIGHT)  # Its lintel,
				_paint(base, 7, 17, CHAR)  # and the gap over it.
				if variant == 1:
					_line(base, Vector2i(13, 15), Vector2i(13, 21), STONE_LIGHT)  # A stone at its door.
					_paint(base, 13, 14, STONE)
				_note(Plan.ROUND, 3, 12, 21, 17, walling)
		Form.LONG:
			_shadow(base, Vector2i(8, 21), 7.5, 1.4, 0.3)
			if desert:
				for y in range(14, 22):
					var inset := (21 - y) / 4
					for x in range(1 + inset, 15 - inset):
						_paint(base, x, y, _wall_px(Walling.MUD, x, y, x < 6))
				_flat_roof(base, 3, 12, 14, false, false)
				var door := 7 if variant == 0 else 10
				_line(base, Vector2i(door, 16), Vector2i(door, 21), CHAR)  # Its false door,
				_line(base, Vector2i(door + 1, 16), Vector2i(door + 1, 21), DAUB_SHADE)
				_line(base, Vector2i(door - 1, 16), Vector2i(door + 2, 16), OCHRE_PAINT)  # painted over.
				_note(Plan.MOUND, 1, 14, 21, 14, Walling.MUD)
			else:
				_wall(base, 1, 14, 16, 21, walling)
				for x: int in [4, 8, 11]:
					_line(base, Vector2i(x, 16), Vector2i(x, 21), STONE_DARK)  # Its great slabs.
				_side_roof(base, 1, 14, 12, 15, Roofing.SLATE)
				var door := 2 if variant == 0 else 12
				_door(base, door, 21, 3, 2, CHAR)
				_line(base, Vector2i(door - 1, 18), Vector2i(door + 2, 18), STONE_LIGHT)
				_note(Plan.BOX, 1, 14, 21, 15, walling)
		Form.COURT:
			_shadow(base, Vector2i(8, 21), 6.5, 1.4, 0.3)
			if desert:
				_steps(base, 2, 13, 21, 1)
				for y in range(13, 21):
					var inset := (20 - y) / 5
					for x in range(3 + inset, 13 - inset):
						_paint(base, x, y, _wall_px(Walling.MUD, x, y, x < 7))
				_line(base, Vector2i(2, 12), Vector2i(13, 12), OCHRE_PAINT)  # Its cornice, painted.
				_line(base, Vector2i(3, 13), Vector2i(12, 13), THATCH_SHADE)
				_door(base, 7, 20, 4, 2, CHAR)
				_paint(base, 7, 15, GOLD)  # A gilded disc over the door.
				_paint(base, 8, 15, GOLD_DARK)
				_note(Plan.BOX, 3, 12, 20, 13, Walling.MUD)
			else:
				_steps(base, 2, 13, 21, 2)
				for y in range(14, 20):
					for x in range(3, 13):
						_paint(base, x, y, STONE_DARK.darkened(0.25))
				var columns: Array = [3, 6, 9, 12] if variant == 0 else [3, 5, 10, 12]
				for x: int in columns:
					_line(base, Vector2i(x, 14), Vector2i(x, 19), STONE_LIGHT if x < 8 else STONE)
				_door(base, 7, 19, 3, 2, TIMBER_DARK)
				_line(base, Vector2i(2, 13), Vector2i(13, 13), STONE_LIGHT)
				_gable_end(base, 8.0, 9 if alpine else 10, 12, 6.5, Walling.STONE,
						Roofing.SLATE if alpine else Roofing.TILES, true)
				_paint(base, 7, 11, GOLD_DARK)  # A gilded wreath in its gable.
				_note(Plan.BOX, 2, 13, 21, 13, Walling.STONE, true)
		_:
			_shadow(base, Vector2i(8, 21), 4.5, 1.3, 0.3)
			if desert:
				_wall(base, 5, 10, 8, 21, Walling.MUD)
				_flat_roof(base, 5, 10, 8, true, false)
				for y: int in [12, 16]:
					_line(base, Vector2i(5, y), Vector2i(10, y), OCHRE_PAINT)
				_door(base, 7, 14, 2, 2, CHAR)
				_note(Plan.BOX, 5, 10, 21, 8, Walling.MUD)
			else:
				var top := 7 if variant == 0 else 6
				_wall(base, 5, 10, top, 21, walling)
				for y: int in [11, 15]:
					_line(base, Vector2i(4, y), Vector2i(11, y), STONE_LIGHT)  # Bands of carving,
				_door(base, 7, 14, 2, 2, CHAR)  # its door high up,
				_line(base, Vector2i(7, 18), Vector2i(8, 18), STONE_DARK)  # and a carved panel.
				_line(base, Vector2i(5, top - 1), Vector2i(10, top - 1), STONE_LIGHT)  # Its top, stepped.
				_line(base, Vector2i(6, top - 2), Vector2i(9, top - 2), STONE)
				_line(base, Vector2i(7, top - 3), Vector2i(8, top - 3), STONE_LIGHT)
				_note(Plan.BOX, 5, 10, 21, top, walling)


## A royal tomb, the stone tomb of a house that rules a kingdom rebuilt to fill its tile and
## rise over the land round it, gilded: for roundhouse builders a great drum of stone, a mound
## of turf on it crowned by a little drum (a steep cone in the mountains; a great dome on a
## square base in the desert); for longhouse builders a great mound ringed by standing stones
## in a ship's shape, a carved stone at its prow and stern (a stepped pyramid in the desert);
## for courtyard builders a mausoleum, a colonnade on a high base under a stepped roof, a
## gilded chariot at its top (a pyramid behind a gate of pylons in the desert); for tall-house
## builders a great tower in stages, statues in its niches, a gilded spire on top (a stepped
## tower, its stair up the front, in the desert).
@warning_ignore("integer_division")
func _royal_tomb(form: int, region: int, variant: int, base: Image) -> void:
	var desert := region == BuildingStyles.Region.DESERT
	var alpine := region == BuildingStyles.Region.ALPINE
	var walling := Walling.MUD if desert else (Walling.FIELDSTONE if alpine else Walling.STONE)
	_shadow(base, Vector2i(8, 22), 8.5, 1.6, 0.32)
	match form:
		Form.ROUND:
			if desert:
				_wall(base, 1, 14, 13, 22, Walling.PLASTER)
				_flat_roof(base, 1, 14, 13, true, false)
				_dome(base, 8.0, 12, 6.0, 8.0, Roofing.TILES, true)
				_line(base, Vector2i(7, 2), Vector2i(8, 2), GOLD)
				_paint(base, 7, 1, GOLD)
				_door(base, 6, 22, 6, 4, CHAR, true)
				for x: int in [3, 12]:
					_door(base, x - 1, 19, 3, 2, CHAR, true)  # Its arched windows.
				_note(Plan.BOX, 1, 14, 22, 13, Walling.PLASTER, true)
			else:
				_wall(base, 0, 15, 15, 22, walling, true)
				_line(base, Vector2i(0, 15), Vector2i(15, 15), STONE_LIGHT)  # Its cornice.
				if alpine:
					_cone(base, 8.0, 3, 14, 7.5, Roofing.SLATE)
				else:
					_mound(base, 8.0, 14, 7.5, 8.0)
					for x: int in [3, 12]:  # Cypresses planted on it.
						_line(base, Vector2i(x, 9), Vector2i(x, 12), LEAF_DARK)
				_wall(base, 6, 9, 4, 6, walling, true)
				_line(base, Vector2i(7, 3), Vector2i(8, 3), GOLD)
				_paint(base, 7, 2, GOLD if variant == 0 else GOLD_DARK)
				_door(base, 7, 22, 4, 2, GOLD_DARK)
				_line(base, Vector2i(6, 18), Vector2i(9, 18), STONE_LIGHT)
				_note(Plan.ROUND, 0, 15, 22, 15, walling)
		Form.LONG:
			if desert:
				for k in 5:  # A pyramid in five steps.
					for y in range(18 - k * 4, 23 - k * 4):
						for x in range(k * 2, 16 - k * 2):
							_paint(base, x, y, _wall_px(Walling.MUD, x, y, x < 8))
					_line(base, Vector2i(k * 2, 18 - k * 4), Vector2i(15 - k * 2, 18 - k * 4), THATCH)
				_line(base, Vector2i(7, 1), Vector2i(8, 1), GOLD)
				_line(base, Vector2i(7, 2), Vector2i(8, 2), GOLD_DARK)
				_door(base, 7, 22, 3, 2, CHAR)
				_note(Plan.MOUND, 0, 15, 22, 2, Walling.MUD)
			else:
				_mound(base, 8.0, 21, 7.0, 11.0)
				for x in range(1, 15, 2):  # Its stones, round its foot in a ship's shape.
					var y := 22 - absi(x - 8) / 4
					_line(base, Vector2i(x, y - 2), Vector2i(x, y), STONE_LIGHT if x < 8 else STONE)
				for x: int in [0, 15]:  # The tall stones at its prow and stern, carved.
					_line(base, Vector2i(x, 13), Vector2i(x, 20), STONE_LIGHT if x == 0 else STONE)
					_paint(base, x, 12, GOLD_DARK if variant == 0 else STONE_DARK)
				_door(base, 7, 21, 3, 2, CHAR)
				_line(base, Vector2i(6, 18), Vector2i(9, 18), STONE_LIGHT)
				_note(Plan.MOUND, 0, 15, 22, 10, walling)
		Form.COURT:
			if desert:
				for y in range(3, 20):  # The pyramid, behind,
					var half := float(y - 3) * 0.47
					for x in range(_from(8.0, half), _to(8.0, half) + 1):
						_paint(base, x, y, _wall_px(Walling.MUD, x, y, x < 8))
				_line(base, Vector2i(7, 3), Vector2i(8, 3), GOLD)  # gilded at its tip,
				_line(base, Vector2i(7, 4), Vector2i(8, 4), GOLD_DARK)
				for y in range(15, 23):  # and its gate before it, between two pylons.
					var inset := (22 - y) / 4
					for x in range(1 + inset, 6):
						_paint(base, x, y, _wall_px(Walling.MUD, x, y, true))
					for x in range(10, 15 - inset):
						_paint(base, x, y, _wall_px(Walling.MUD, x, y, false))
				_flat_roof(base, 2, 5, 15, false, false)
				_flat_roof(base, 10, 13, 15, false, false)
				_door(base, 6, 22, 5, 4, CHAR)
				_line(base, Vector2i(1, 18), Vector2i(14, 18), OCHRE_PAINT if variant == 0 else STONE_LIGHT)
				_note(Plan.MOUND, 0, 15, 22, 3, Walling.MUD)
			else:
				_wall(base, 1, 14, 16, 22, walling)  # Its high base,
				_line(base, Vector2i(0, 16), Vector2i(15, 16), STONE_LIGHT)
				for y in range(10, 16):  # the colonnade on it,
					for x in range(2, 14):
						_paint(base, x, y, STONE_DARK.darkened(0.25))
				for x: int in [2, 4, 6, 9, 11, 13]:
					_line(base, Vector2i(x, 10), Vector2i(x, 15), STONE_LIGHT if x < 8 else STONE)
				_line(base, Vector2i(1, 9), Vector2i(14, 9), STONE_LIGHT)
				for k in 4:  # its roof in steps,
					_line(base, Vector2i(2 + k * 2, 8 - k), Vector2i(13 - k * 2, 8 - k), STONE if k % 2 == 0 else STONE_LIGHT)
				_line(base, Vector2i(7, 3), Vector2i(8, 3), GOLD)  # and a gilded chariot on top.
				_line(base, Vector2i(6, 2), Vector2i(9, 2), GOLD_DARK)
				_paint(base, 8, 1, GOLD)
				_door(base, 7, 22, 3, 2, GOLD_DARK)
				_note(Plan.BOX, 1, 14, 22, 9, walling)
		_:
			if desert:
				for k in 3:  # Three stages, each set back,
					var left := 1 + k * 3
					var right := 14 - k * 3
					var top := 16 - k * 6
					for y in range(top, top + 7):
						for x in range(left, right + 1):
							_paint(base, x, y, _wall_px(Walling.MUD, x, y, x < 8))
					_flat_roof(base, left, right, top, true, false)
				for y in range(5, 23):  # a stair up their front,
					_paint(base, 7, y, DAUB_SHADE if y % 2 == 0 else THATCH_SHADE)
					_paint(base, 8, y, DAUB_SHADE if y % 2 == 1 else THATCH_SHADE)
				_line(base, Vector2i(6, 2), Vector2i(9, 2), GOLD)  # and a gilded shrine on top.
				_line(base, Vector2i(7, 1), Vector2i(8, 1), GOLD_DARK)
				_note(Plan.MOUND, 1, 14, 22, 4, Walling.MUD)
			else:
				_wall(base, 3, 12, 16, 22, walling)
				_wall(base, 4, 11, 10, 15, walling)
				_wall(base, 5, 10, 6, 9, walling)
				for ledge: Vector3i in [Vector3i(2, 13, 16), Vector3i(3, 12, 10), Vector3i(4, 11, 6)]:
					_line(base, Vector2i(ledge.x, ledge.z), Vector2i(ledge.y, ledge.z), STONE_LIGHT)
				for x: int in [5, 10]:  # Statues in its niches.
					_line(base, Vector2i(x, 12), Vector2i(x, 14), CHAR)
					_paint(base, x, 13, GOLD_DARK if variant == 0 else STONE_LIGHT)
				_door(base, 7, 22, 4, 2, CHAR, true)
				_cone(base, 8.0, 0, 6, 2.5, Roofing.SHINGLES if alpine else Roofing.TILES, true, 1.4)
				_line(base, Vector2i(7, 0), Vector2i(8, 0), GOLD)
				_note(Plan.BOX, 3, 12, 22, 16, walling)
				_note(Plan.BOX, 4, 11, 15, 10, walling)


## A mound of turf, the top half of an ellipse standing on y `foot`, `rx` wide to each side of
## `center` and `ry` high: grass, lit from the upper left, flecked lighter and darker. (Grass
## isn't recoloured for each people, as roofs are: turf over a tomb is green for everyone.)
func _mound(base: Image, center: float, foot: int, rx: float, ry: float) -> void:
	for y in range(foot - ceili(ry), foot + 1):
		var dy := float(foot - y) / ry
		var reach := rx * sqrt(maxf(0.0, 1.0 - dy * dy))
		for x in range(_from(center, reach), _to(center, reach) + 1):
			var lit := (x + 0.5 - center) / rx - dy * 0.6
			var color := LEAF_LIGHT if lit < -0.35 else (LEAF if lit < 0.3 else LEAF_DARK)
			if _noise(x, y) < 0.12:
				color = LEAF_SHINE if lit < -0.35 else LEAF_DARK
			_paint(base, x, y, color)


## A ruling house's barrow (Tombs), of earth: a mound of turf over a chamber of stone,
## kerbstones round its foot, its door framed by two uprights and a lintel; round, or long (the
## second and fourth variants), with a stone set on its top (the third), or its door at the
## end (the fourth).
@warning_ignore("integer_division")
func _barrow(base: Image, variant: int) -> void:
	var long := variant % 2 == 1
	var foot := 21
	var rx := 7.0 if long else 5.5
	var ry := 5.0 if long else 6.5
	_shadow(base, Vector2i(8, foot), rx + 1.0, 1.5, 0.28)
	_mound(base, 8.0, foot, rx, ry)
	for x in range(_from(8.0, rx), _to(8.0, rx) + 1, 2):  # Its kerbstones.
		_paint(base, x, foot, STONE_LIGHT if x < 8 else STONE)
	var door := 7 if variant < 3 else 2
	for y in range(foot - 2, foot + 1):
		_paint(base, door, y, CHAR)
		_paint(base, door + 1, y, CHAR)
	_line(base, Vector2i(door - 1, foot - 2), Vector2i(door - 1, foot), STONE_LIGHT)  # Its uprights,
	_line(base, Vector2i(door + 2, foot - 2), Vector2i(door + 2, foot), STONE)
	_line(base, Vector2i(door - 1, foot - 3), Vector2i(door + 2, foot - 3), STONE_LIGHT)  # and lintel.
	if variant == 2:
		var top := foot - ceili(ry)
		_line(base, Vector2i(8, top - 3), Vector2i(8, top), STONE_LIGHT)  # A stone set on its top.
		_line(base, Vector2i(9, top - 2), Vector2i(9, top), STONE)


# --- What stands in a town's square (Decorations) ----------------------------------------------

## A fountain: a round basin of stone with water in it, a column in its middle with a bowl on
## top, and water falling from the bowl either side into the basin, its drops moving down
## (four frames, as a camp's fire).
func _fountain(base: Image, frame: int) -> void:
	_shadow(base, Vector2i(8, 21), 7.0, 1.5, 0.25)
	for x in range(1, 15):
		var reach := 2.5 * sqrt(maxf(0.0, 1.0 - pow((x + 0.5 - 8.0) / 6.5, 2.0)))
		var top := roundi(17.5 - reach)
		var bottom := roundi(17.5 + reach)
		for y in range(top, bottom + 1):
			var rim := y == top or y == bottom or x == 1 or x == 14
			var water := DITCH_WATER_DARK if y < 17 else DITCH_WATER
			_paint(base, x, y, (STONE_LIGHT if x < 8 else STONE) if rim else water)
		for y in range(bottom + 1, bottom + 3):  # Its outer face, in shade to the right.
			_paint(base, x, y, STONE if x < 8 else STONE_DARK)
	_line(base, Vector2i(7, 10), Vector2i(7, 17), STONE_LIGHT)  # Its column,
	_line(base, Vector2i(8, 10), Vector2i(8, 17), STONE)
	_line(base, Vector2i(5, 9), Vector2i(10, 9), STONE_LIGHT)  # its bowl,
	_line(base, Vector2i(6, 10), Vector2i(9, 10), STONE)
	_line(base, Vector2i(7, 8), Vector2i(8, 8), FOAM)  # the water welling up in it,
	var stream: Array[Vector2i] = [Vector2i(4, 10), Vector2i(4, 11), Vector2i(3, 12), Vector2i(3, 13), Vector2i(3, 14)]
	for k in stream.size():  # falling from it either side,
		var color := FOAM if (k + 4 - frame) % 4 == 0 else DITCH_WATER
		_paint(base, stream[k].x, stream[k].y, color)
		_paint(base, 15 - stream[k].x, stream[k].y, color)
	_paint(base, 3 + frame % 2, 16, FOAM)  # and rippling where it falls.
	_paint(base, 12 - frame % 2, 16, FOAM)


## A statue of a town's ruler on a plinth of stone, a gilded inscription on it: of bronze,
## standing with a spear (the first variant) or a hand raised (the second); of gilded bronze,
## seated on a throne (the third); or of bronze on horseback (the fourth).
func _statue(base: Image, variant: int) -> void:
	_shadow(base, Vector2i(8, 21), 4.5, 1.3, 0.25)
	for y in range(17, 21):
		for x in range(5, 11):
			_paint(base, x, y, STONE_LIGHT if x < 7 else (STONE if x < 10 else STONE_DARK))
	_line(base, Vector2i(4, 21), Vector2i(11, 21), STONE_DARK)  # Its foot,
	_line(base, Vector2i(4, 16), Vector2i(11, 16), STONE_LIGHT)  # its cornice,
	_line(base, Vector2i(6, 18), Vector2i(9, 18), GOLD_DARK)  # and its inscription.
	var metal := GOLD if variant == 2 else BRONZE
	var shade := GOLD_DARK if variant == 2 else VERDIGRIS
	match variant:
		0, 1:
			_line(base, Vector2i(7, 9), Vector2i(7, 15), metal)  # Standing,
			_line(base, Vector2i(8, 9), Vector2i(8, 15), shade)
			_line(base, Vector2i(7, 7), Vector2i(7, 8), metal)  # its head,
			_paint(base, 8, 8, shade)
			if variant == 0:
				_line(base, Vector2i(10, 4), Vector2i(10, 15), TRUNK_DARK)  # a spear in its hand,
				_paint(base, 10, 3, STEEL)
				_paint(base, 9, 10, metal)
			else:
				_line(base, Vector2i(6, 6), Vector2i(6, 9), metal)  # or its hand raised.
				_paint(base, 9, 11, shade)
		2:
			_line(base, Vector2i(10, 7), Vector2i(10, 15), STONE_DARK)  # Its throne's back,
			_line(base, Vector2i(5, 13), Vector2i(10, 13), STONE)  # and seat.
			_line(base, Vector2i(8, 9), Vector2i(8, 12), shade)  # Seated,
			_line(base, Vector2i(9, 9), Vector2i(9, 12), shade.darkened(0.2))
			_line(base, Vector2i(6, 12), Vector2i(7, 12), metal)  # its knees,
			_line(base, Vector2i(6, 13), Vector2i(6, 15), metal)  # its legs,
			_line(base, Vector2i(8, 7), Vector2i(8, 8), metal)  # its head, crowned.
			_paint(base, 9, 8, shade)
			_line(base, Vector2i(8, 6), Vector2i(9, 6), GOLD)
		_:
			_line(base, Vector2i(4, 11), Vector2i(10, 11), metal)  # The horse's back,
			_line(base, Vector2i(4, 12), Vector2i(10, 12), shade)
			for x: int in [4, 5, 9, 10]:
				_line(base, Vector2i(x, 13), Vector2i(x, 15), shade if x % 2 == 0 else metal)  # its legs,
			_line(base, Vector2i(11, 9), Vector2i(11, 11), metal)  # its neck and head,
			_paint(base, 12, 9, shade)
			_line(base, Vector2i(3, 11), Vector2i(3, 13), shade)  # its tail;
			_line(base, Vector2i(7, 7), Vector2i(7, 10), metal)  # and its rider.
			_line(base, Vector2i(8, 8), Vector2i(8, 10), shade)
			_paint(base, 7, 6, metal)


## A monument to a realm's victories, on steps of stone: a column carved round with the
## battle, a gilded winged victory on top (the first variant); an obelisk tipped with gold (the
## second); a tall stone carved with the battle, a gilded disc over it (the third); or a
## trophy, the beaten foe's helmet, armour, shield and spears set up on a post (the fourth).
@warning_ignore("integer_division")
func _monument(base: Image, variant: int) -> void:
	_shadow(base, Vector2i(8, 21), 4.5, 1.3, 0.25)
	_steps(base, 4, 11, 21, 2)
	match variant:
		0:
			_line(base, Vector2i(7, 5), Vector2i(7, 19), STONE_LIGHT)
			_line(base, Vector2i(8, 5), Vector2i(8, 19), STONE)
			for y in range(7, 19, 3):
				_paint(base, 8, y, STONE_DARK)  # Its carving, winding round it.
				_paint(base, 7, y + 1, STONE)
			_line(base, Vector2i(6, 4), Vector2i(9, 4), STONE_LIGHT)
			_line(base, Vector2i(7, 1), Vector2i(7, 3), GOLD)  # Victory, winged.
			_line(base, Vector2i(8, 2), Vector2i(8, 3), GOLD_DARK)
			_paint(base, 6, 2, GOLD)
			_paint(base, 9, 2, GOLD_DARK)
		1:
			for y in range(4, 20):
				var half := 1 if y < 10 else 2
				for x in range(8 - half, 8 + half):
					_paint(base, x, y, STONE_LIGHT if x < 8 else STONE)
			for y in range(6, 18, 3):
				_paint(base, 7, y, STONE_DARK)  # Its writing.
			_line(base, Vector2i(7, 3), Vector2i(8, 3), GOLD)
			_paint(base, 7, 2, GOLD)
		2:
			for y in range(9, 20):
				for x in range(5, 11):
					if y == 9 and (x == 5 or x == 10):
						continue  # Its rounded top.
					_paint(base, x, y, STONE_LIGHT if x < 8 else STONE)
			for band: int in [13, 17]:  # The battle, carved in two bands of little figures,
				_line(base, Vector2i(6, band + 1), Vector2i(9, band + 1), STONE_DARK)
				for x in range(6 + (band / 17), 10, 2):
					_paint(base, x, band, STONE_DARK)
				_paint(base, 6 + (band / 17), band - 1, STONE_DARK)  # a spear raised among them.
			_line(base, Vector2i(7, 11), Vector2i(8, 11), GOLD)
		_:
			_line(base, Vector2i(7, 6), Vector2i(7, 19), TRUNK_DARK)  # The post,
			_line(base, Vector2i(4, 9), Vector2i(11, 9), TRUNK_DARK)  # its crossbar,
			_line(base, Vector2i(3, 5), Vector2i(12, 17), STEEL)  # two spears behind,
			_line(base, Vector2i(12, 5), Vector2i(3, 17), STEEL)
			_line(base, Vector2i(6, 4), Vector2i(8, 4), BRONZE)  # the helmet,
			_line(base, Vector2i(6, 5), Vector2i(8, 5), VERDIGRIS)
			for y in range(10, 14):  # the armour,
				_paint(base, 7, y, BRONZE)
				_paint(base, 8, y, VERDIGRIS)
			for y in range(10, 13):  # and a shield.
				_paint(base, 4, y, BANNER)
				_paint(base, 5, y, BANNER_SHADE)


# --- Workshops ---------------------------------------------------------------------------------

## A workshop (WORKSHOP_LABELS): its building to one side, in its people's style (`form`) for the
## region (_workshop_body), its sign over the door in its trade's colour (TRADE_SIGNS), smoke
## from its roof if it keeps a fire (FIRED), and its yard to the other side (the right, or the
## left in the second variant) with what its trade works with (_trade_yard). Grown into a
## works (`works`), its hall rises behind it (_works_hall).
func _workshop(label: String, form: int, region: int, variant: int, base: Image, rng: RandomNumberGenerator,
		works := false) -> void:
	var trade := WORKSHOP_LABELS.find(label)
	var left := 0 if variant == 0 else 6
	var yard := 10 if variant == 0 else 0
	_shadow(base, Vector2i(8, 21), 8.5, 1.6, 0.28)
	if works:
		_works_hall(form, region, variant, base, label in FIRED)
	var body := _workshop_body(form, region, variant, base, left, left + 9)
	var door := body.x
	for x in range(door - 1, door + 3):
		_paint(base, x, 17, TRADE_SIGNS[trade] if x > door - 1 and x < door + 2 else TIMBER_DARK)
	_paint(base, door, 16, TRADE_SIGNS[trade])
	_paint(base, door + 1, 16, TRADE_SIGNS[trade])
	if label in FIRED:
		_smoke(base, left + 4 + variant, body.y - 2)
	_trade_yard(base, rng, trade, yard, region)


## A works' hall, behind its workshop and across nearly the whole cell, in its people's style
## (`form`) for the region: a long hall of daub under straw, of planks under turf, of plaster
## under tiles, or timber-framed under reed (of stone under slate in the mountains, of logs
## under turf for longhouses there; a block of mud with a parapet in the desert), a row of
## windows high under its eaves, and a tall chimney smoking over the yard if its trade keeps a
## fire (`fired`).
func _works_hall(form: int, region: int, variant: int, base: Image, fired: bool) -> void:
	var left := 1
	var right := 14
	var foot := 18
	var eave := 11
	var walling: int = [Walling.DAUB, Walling.PLANKS, Walling.PLASTER, Walling.FRAME][form]
	if region == BuildingStyles.Region.DESERT:
		walling = Walling.MUD
		eave = 9
		_wall(base, left, right, eave + 1, foot, walling)
		_flat_roof(base, left, right, eave, true)
	else:
		var roofing: int = [Roofing.STRAW, Roofing.TURF, Roofing.TILES, Roofing.REED][form]
		if region == BuildingStyles.Region.ALPINE:
			walling = Walling.LOGS if form == Form.LONG else Walling.STONE
			roofing = Roofing.TURF if form == Form.LONG else Roofing.SLATE
		_wall(base, left, right, eave + 1, foot, walling)
		_side_roof(base, left - 1, right + 1, 4, eave, roofing, false, 3, 1 if form == Form.LONG else 0)
	for x in range(left + 2, right - 1, 3):
		_paint(base, x, eave + 3, CHAR)  # Windows, high under the eaves.
	if fired:
		var x := 12 if variant == 0 else 2  # Over the yard.
		_wall(base, x, x + 1, 2, eave + 1, Walling.STONE)
		_paint(base, x, 1, Color(SMOKE, 0.6))
		_paint(base, x + 1, 0, Color(SMOKE, 0.4))
	_note(Plan.BOX, left, right, foot, eave, walling)


## A workshop's building, from `left` to `right`, in its people's style (`form`) for the region,
## its door on the side towards its yard: a little roundhouse (a drum under a dome in the
## desert); a short longhouse, its gables carved (a mud house under a flat roof); a house of
## plaster under a low roof, a porch before its door (a whitewashed block with a parapet); or
## a narrow tall house, its upper storey jutting (a mud tower). Returns where its door is (x),
## and the top of its roof (y).
@warning_ignore("integer_division")
func _workshop_body(form: int, region: int, variant: int, base: Image, left: int, right: int) -> Vector2i:
	var desert := region == BuildingStyles.Region.DESERT
	var alpine := region == BuildingStyles.Region.ALPINE
	var center := (left + right + 1) / 2.0
	var door := right - 3 if variant == 0 else left + 2
	var top := 0
	match form:
		Form.ROUND:
			if desert:
				_wall(base, left, right, 16, 21, Walling.MUD, true)
				_dome(base, center, 16, 5.0, 6.0)
				_paint(base, floori(center), 9, THATCH_DARK)
				_door(base, door, 21, 3)
				_note(Plan.ROUND, left, right, 21, 16, Walling.MUD)
				top = 10
			else:
				var walling := Walling.FIELDSTONE if alpine else Walling.DAUB
				var eave := 15 if alpine else 16
				top = 5 if alpine else 8
				_wall(base, left, right, eave, 21, walling, true)
				_cone(base, center, top, eave, 6.0, Roofing.SHINGLES if alpine else Roofing.STRAW, false, 0.9)
				_door(base, door, 21, 3, 2, TIMBER_DARK)
				_note(Plan.ROUND, left, right, 21, eave, walling)
		Form.LONG:
			if desert:
				_wall(base, left, right, 15, 21, Walling.MUD)
				_flat_roof(base, left, right, 14)
				_paint(base, left + 2 if variant == 0 else right - 2, 17, CHAR)
				_door(base, door, 21, 3, 2, TIMBER_DARK)
				_note(Plan.BOX, left, right, 21, 14, Walling.MUD)
				top = 13
			else:
				var walling := Walling.LOGS if alpine else Walling.PLANKS
				top = 12 if alpine else 13
				_wall(base, left, right, 17, 21, walling)
				if alpine:
					_wall(base, left, right, 20, 21, Walling.FIELDSTONE)
				_side_roof(base, left - 1, right + 1, top, 17, Roofing.TURF, false, 2, 1)
				_finial(base, left + 1, top + 1, -1)
				_finial(base, right - 1, top + 1, 1)
				_door(base, door, 21, 3)
				_note(Plan.BOX, left, right, 21, 17, walling)
		Form.COURT:
			if desert:
				_wall(base, left, right, 14, 21, Walling.MUD)
				_flat_roof(base, left, right, 13, true, false)
				_paint(base, left + 2 if variant == 0 else right - 2, 16, CHAR)
				_door(base, door, 21, 4, 2, CHAR)
				_note(Plan.BOX, left, right, 21, 13, Walling.MUD)
				top = 12
			else:
				top = 10 if alpine else 12
				_wall(base, left, right, 15, 21, Walling.DAUB)
				_side_roof(base, left, right, top, 15, Roofing.SLATE if alpine else Roofing.TILES, false, 2)
				_line(base, Vector2i(door - 1, 16), Vector2i(door - 1, 21), TIMBER)  # The porch's posts.
				_line(base, Vector2i(door + 2, 16), Vector2i(door + 2, 21), TIMBER_DARK)
				_door(base, door, 21, 3, 2, TIMBER_DARK)
				_note(Plan.BOX, left, right, 21, 15, Walling.DAUB)
		_:
			if desert:
				_wall(base, left + 1, right - 1, 9, 21, Walling.MUD)
				_flat_roof(base, left + 1, right - 1, 8, true, false)
				_line(base, Vector2i(left + 1, 14), Vector2i(right - 1, 14), DAUB_SHADE)
				for x: int in [left + 3, right - 3]:
					_paint(base, x, 11, CHAR)
					_paint(base, x, 10, PLASTER)
				_door(base, door, 21, 3, 2, TIMBER_DARK)
				_note(Plan.BOX, left + 1, right - 1, 21, 8, Walling.MUD)
				top = 7
			else:
				var lower := Walling.STONE if alpine else Walling.DAUB
				top = 2 if alpine else 3
				_wall(base, left + 1, right - 1, 15, 21, lower)
				_line(base, Vector2i(left, 14), Vector2i(right, 14), TIMBER_DARK)
				_wall(base, left, right, 9, 13, Walling.FRAME)
				_paint(base, floori(center), 11, CHAR)
				_gable(base, center, top, 8, 5.5, Roofing.SHINGLES if alpine else Roofing.REED)
				_door(base, door, 21, 3, 2, TIMBER_DARK)
				_note(Plan.BOX, left, right, 21, 8, lower)
	return Vector2i(door, top)


## What a trade works with, in a workshop's yard from x `left` to `left` + 5 (Artisans.Trade):
## a beehive kiln and pots by it; a forge under a lean-to and an anvil; stacked planks and a
## sawhorse; a loom under a lean-to; dye vats and dyed cloth drying; a hide stretched on a frame
## over a tanning pit; dressed blocks and a carving; barrels; a domed oven and its firewood;
## candles hung to dry over a tallow pot; a strongbox and a crucible on its fire; fish hung
## over a smoking fire.
func _trade_yard(base: Image, rng: RandomNumberGenerator, trade: int, left: int, region: int) -> void:
	var desert := region == BuildingStyles.Region.DESERT
	match trade:
		Artisans.Trade.POTTER:
			_dome(base, left + 2.5, 21, 2.5, 5.0, Roofing.MUD, false, true)
			_paint(base, left + 2, 20, EMBER)
			_paint(base, left + 3, 20, FLAME[0])
			_paint(base, left + 2, 16, CHAR)  # Its vent.
			for at: Vector2i in [Vector2i(left + 5, 21), Vector2i(left + 5, 20), Vector2i(left + 1, 23), Vector2i(left + 4, 23)]:
				_paint(base, at.x, at.y, Color8(178, 64, 40))
			_paint(base, left + 5, 19, CHAR)
			_note(Plan.MOUND, left, left + 5, 21, 17, Walling.DAUB)
		Artisans.Trade.SMITH:
			_line(base, Vector2i(left, 15), Vector2i(left, 21), TIMBER)  # The lean-to's posts and roof.
			_line(base, Vector2i(left + 5, 16), Vector2i(left + 5, 21), TIMBER_DARK)
			_line(base, Vector2i(left, 14), Vector2i(left + 5, 15), THATCH_DARK)
			_line(base, Vector2i(left, 15), Vector2i(left + 5, 16), THATCH_SHADE)
			_wall(base, left + 1, left + 3, 19, 21, Walling.STONE)
			_paint(base, left + 2, 19, FLAME[1])
			_paint(base, left + 1, 19, EMBER)
			_paint(base, left + 3, 19, EMBER)
			_line(base, Vector2i(left + 3, 22), Vector2i(left + 5, 22), IRON)  # The anvil, on its stump.
			_paint(base, left + 4, 23, TRUNK_DARK)
			_paint(base, left + 5, 21, STEEL)
		Artisans.Trade.CARPENTER:
			for y: int in [19, 20, 21]:
				_line(base, Vector2i(left, y), Vector2i(left + 4, y), TRUNK_LIGHT if y % 2 == 1 else TIMBER)
				_paint(base, left, y, TRUNK_DARK)  # The planks' ends.
			_line(base, Vector2i(left + 1, 18), Vector2i(left + 3, 18), TRUNK_LIGHT)
			_line(base, Vector2i(left + 3, 22), Vector2i(left + 5, 22), TIMBER)  # A sawhorse, a plank on it.
			_paint(base, left + 3, 23, TIMBER_DARK)
			_paint(base, left + 5, 23, TIMBER_DARK)
			_paint(base, left + 5, 21, CRATE_LIGHT)
		Artisans.Trade.WEAVER:
			_line(base, Vector2i(left, 14), Vector2i(left + 5, 14), THATCH_DARK)  # A lean-to over the loom.
			_line(base, Vector2i(left + 1, 15), Vector2i(left + 1, 21), TIMBER)
			_line(base, Vector2i(left + 4, 15), Vector2i(left + 4, 21), TIMBER_DARK)
			_line(base, Vector2i(left + 1, 15), Vector2i(left + 4, 15), TIMBER_DARK)
			for y in range(16, 20):
				for x in range(left + 2, left + 4):
					_paint(base, x, y, WAX if y < 18 else DYES[rng.randi_range(0, 2)])
			_line(base, Vector2i(left + 1, 20), Vector2i(left + 4, 20), TIMBER_DARK)
			_paint(base, left + 5, 21, WAX)  # A basket of yarn.
			_paint(base, left + 5, 20, DYES[0])
		Artisans.Trade.DYER:
			_line(base, Vector2i(left, 13), Vector2i(left, 18), TIMBER_DARK)  # The drying line.
			_line(base, Vector2i(left + 5, 13), Vector2i(left + 5, 18), TIMBER_DARK)
			_line(base, Vector2i(left, 13), Vector2i(left + 5, 13), CHAR)
			for k in 3:
				var strip: int = left + [1, 2, 4][k]
				_line(base, Vector2i(strip, 14), Vector2i(strip, 16), DYES[k])
			for k in 3:
				var x := left + k * 2
				_paint(base, x, 19, DYES[k])
				_paint(base, x + 1, 19, DYES[k])
				_line(base, Vector2i(x, 20), Vector2i(x, 21), BARREL)
				_line(base, Vector2i(x + 1, 20), Vector2i(x + 1, 21), BARREL_DARK)
		Artisans.Trade.TANNER:
			_line(base, Vector2i(left, 13), Vector2i(left, 20), TIMBER_DARK)  # The frame.
			_line(base, Vector2i(left + 4, 13), Vector2i(left + 4, 20), TIMBER_DARK)
			_line(base, Vector2i(left, 13), Vector2i(left + 4, 13), TIMBER)
			_line(base, Vector2i(left, 19), Vector2i(left + 4, 19), TIMBER)
			for y in range(14, 19):
				for x in range(left + 1, left + 4):
					if not ((y == 14 or y == 18) and x != left + 2):
						_paint(base, x, y, TENT_HIDE if x < left + 3 else TENT_SHADE)
			for x in range(left + 1, left + 6):
				_paint(base, x, 22, BARREL_DARK if x % 2 == 0 else CHAR)  # The pit, dark with bark and hides.
			_line(base, Vector2i(left + 1, 21), Vector2i(left + 5, 21), TURF_EARTH)
		Artisans.Trade.MASON:
			_wall(base, left, left + 2, 20, 21, Walling.STONE)
			_wall(base, left + 3, left + 5, 20, 21, Walling.STONE)
			_wall(base, left + 1, left + 3, 18, 19, Walling.STONE)
			_line(base, Vector2i(left + 5, 15), Vector2i(left + 5, 19), STONE_LIGHT)  # A carving, half done.
			_paint(base, left + 4, 17, STONE)
			_paint(base, left + 5, 14, STONE_LIGHT)
			for at: Vector2i in [Vector2i(left + 1, 22), Vector2i(left + 3, 23), Vector2i(left + 5, 22)]:
				_paint(base, at.x, at.y, STONE_LIGHT)  # Chips.
		Artisans.Trade.BREWER:
			_barrel(base, Vector2i(left, 21))
			_barrel(base, Vector2i(left + 3, 21))
			_barrel(base, Vector2i(left + 1, 17))
			_paint(base, left + 5, 23, BARREL)
		Artisans.Trade.BAKER:
			_dome(base, left + 2.5, 21, 3.0, 4.0, Roofing.MUD, false, true)
			_paint(base, left + 2, 20, INN_GLOW)
			_paint(base, left + 3, 20, FLAME[1])
			_paint(base, left + 2, 21, CHAR)
			_paint(base, left + 3, 21, CHAR)
			for at: Vector2i in [Vector2i(left + 5, 21), Vector2i(left + 5, 20), Vector2i(left + 4, 22)]:
				_paint(base, at.x, at.y, TRUNK_LIGHT)  # Firewood for it.
			_note(Plan.MOUND, left, left + 5, 21, 18, Walling.DAUB)
		Artisans.Trade.CHANDLER:
			_line(base, Vector2i(left, 14), Vector2i(left, 21), TIMBER_DARK)
			_line(base, Vector2i(left + 5, 14), Vector2i(left + 5, 21), TIMBER_DARK)
			_line(base, Vector2i(left, 14), Vector2i(left + 5, 14), TIMBER)
			for x in range(left + 1, left + 5):
				_line(base, Vector2i(x, 15), Vector2i(x, 16 + x % 2), WAX)
			_line(base, Vector2i(left + 2, 21), Vector2i(left + 3, 21), IRON)  # The tallow pot, on its fire.
			_paint(base, left + 2, 20, STEEL)
			_paint(base, left + 3, 22, EMBER)
		Artisans.Trade.GOLDSMITH:
			_crate(base, Vector2i(left, 21))
			_line(base, Vector2i(left, 19), Vector2i(left + 2, 19), GOLD)  # Its bands of gold.
			_paint(base, left + 1, 20, GOLD_DARK)
			_wall(base, left + 4, left + 5, 19, 21, Walling.STONE)  # A crucible on its little furnace.
			_paint(base, left + 4, 18, GOLD)
			_paint(base, left + 5, 18, FLAME[2])
			_paint(base, left + 4, 22, GOLD)
		_:
			_line(base, Vector2i(left, 14), Vector2i(left, 21), TIMBER_DARK)  # The fish rack.
			_line(base, Vector2i(left + 5, 14), Vector2i(left + 5, 21), TIMBER_DARK)
			for y: int in [14, 17]:
				_line(base, Vector2i(left, y), Vector2i(left + 5, y), TIMBER)
				for x in range(left + 1, left + 5, 1 if desert else 2):
					_line(base, Vector2i(x, y + 1), Vector2i(x, y + 2), SMOKED)
			_paint(base, left + 2, 21, EMBER)  # The fire smouldering under it.
			_paint(base, left + 3, 21, CHAR)
			_smoke(base, left + 2, 19)


# --- Buildings burned, and in ruins ----------------------------------------------------------

## What each pixel of a building drawn in the first style's colours is made of (Stuff, by
## STYLE_STUFF), for burning it once it's in its own style's (_burned).
func _stuff_of(base: Image) -> PackedByteArray:
	var stuff := PackedByteArray()
	stuff.resize(CELL.x * CELL.y)
	for y in CELL.y:
		for x in CELL.x:
			var c := base.get_pixel(x, y)
			var made: int = Stuff.NOTHING
			if c.a >= 0.5:
				var k := _style_color(c)
				if k >= 0:
					made = STYLE_STUFF[k]
				elif c.is_equal_approx(CHAR):
					made = Stuff.OPENING
				elif c.is_equal_approx(INN_GLOW):
					made = Stuff.GLOW
				else:
					made = Stuff.OTHER
			stuff[y * CELL.x + x] = made
	return stuff


## The building just drawn (`base`, in its style's colours; what each pixel's made of in
## `stuff`), burned: its roof fallen in but for a ragged fringe along its eaves, all above
## that gone with it, a few charred rafters still standing; its walls scorched, timber and
## wattle burned through here and there, soot above its doors and windows, its lights out,
## embers glowing in the ashes, and a last thread of smoke rising.
@warning_ignore("integer_division")
func _burned(base: Image, stuff: PackedByteArray, rng: RandomNumberGenerator) -> void:
	var clear := Color(0, 0, 0, 0)
	var mud := _region == BuildingStyles.Region.DESERT \
			or _parts.any(func(part: Dictionary) -> bool: return part.walling == Walling.MUD)
	# The roof: in each column under it, everything above its lowest pixel of roof is gone, but
	# for a fringe of up to two. (A dome of mud falls in like a roof.)
	var cuts := PackedInt32Array()
	cuts.resize(CELL.x)
	cuts.fill(-1)
	var fallen: Array[Vector2i] = []
	for x in CELL.x:
		var limit := -1
		var dome := -1
		for part in _parts:
			if part.plan != Plan.YARD and x >= int(part.left) - 2 and x <= int(part.right) + 2:
				limit = maxi(limit, int(part.eave))
				if part.dome and x >= int(part.left) and x <= int(part.right):
					dome = maxi(dome, int(part.eave))
		var low := -1
		for y in range(mini(limit, CELL.y - 1), -1, -1):
			var made := stuff[y * CELL.x + x]
			if made == Stuff.ROOF or made == Stuff.HIDE or (y <= dome and (made == Stuff.WALL or made == Stuff.STONE)):
				low = y
				break
		if low < 0:
			continue
		cuts[x] = low - rng.randi_range(0, 2)
		for y in cuts[x] + 1:
			if base.get_pixel(x, y).a > 0.0:
				var made := stuff[y * CELL.x + x]
				if made == Stuff.ROOF or made == Stuff.HIDE or y <= dome:
					fallen.append(Vector2i(x, y))
				base.set_pixel(x, y, clear)
	# The walls, scorched; timber and wattle burned through in places, though not at their foot.
	for y in CELL.y:
		for x in CELL.x:
			var c := base.get_pixel(x, y)
			if c.a < 0.5:
				continue
			var roll := rng.randf()
			var sound := y >= _foot_at(x) - 1
			match stuff[y * CELL.x + x]:
				Stuff.ROOF, Stuff.HIDE:
					c = EMBER if roll < 0.08 else CHAR.lerp(c, 0.22 if roll < 0.8 else 0.45)
				Stuff.TIMBER:
					c = clear if roll < 0.12 and not sound else CHAR.lerp(c, 0.3 if roll < 0.75 else 0.6)
				Stuff.WALL:
					if roll < 0.07 and not mud and not sound:
						c = clear
					else:
						c = CHAR.lerp(c, 0.5) if roll < (0.3 if mud else 0.5) else c.darkened(0.12)
				Stuff.STONE:
					c = CHAR.lerp(c, 0.55) if roll < 0.25 else c.darkened(0.1)
				Stuff.GLOW:
					c = CHAR
				Stuff.OTHER:
					c = CHAR.lerp(c, 0.5)
			base.set_pixel(x, y, c)
	# Soot above the doors and windows, where the flames came out of them.
	for y in range(2, CELL.y):
		for x in CELL.x:
			var made := stuff[y * CELL.x + x]
			var above := stuff[(y - 1) * CELL.x + x]
			if (made == Stuff.OPENING or made == Stuff.GLOW) and above != Stuff.OPENING and above != Stuff.GLOW:
				for dy: int in [1, 2]:
					var c := base.get_pixel(x, y - dy)
					if c.a >= 0.5:
						base.set_pixel(x, y - dy, CHAR.lerp(c, 0.3 if dy == 1 else 0.6))
	# The tops of walls of stone or mud, broken.
	for x in CELL.x:
		for k in 2:
			var top := _top_at(base, x)
			if top < 0 or top >= _foot_at(x) - 2:
				break
			var made := stuff[top * CELL.x + x]
			if (made != Stuff.STONE and (made != Stuff.WALL or not mud)) or rng.randf() >= (0.4 if k == 0 else 0.2):
				break
			base.set_pixel(x, top, clear)
	# A few rafters still standing, charred, from the fringe toward where the roof's peak was,
	# broken off; a beam or two of a flat roof fallen in, its end sticking up.
	if not fallen.is_empty():
		var top := CELL.y
		for at in fallen:
			top = mini(top, at.y)
		var peak := 0.0
		var count := 0
		for at in fallen:
			if at.y == top:
				peak += at.x
				count += 1
		peak /= count
		var columns: Array[int] = []
		for x in CELL.x:
			if cuts[x] >= 0:
				columns.append(x)
		var rafters := 3 if columns.size() >= 10 else 2
		for k in rafters:
			var x: int = columns[mini((2 * k + 1) * columns.size() / (2 * rafters), columns.size() - 1)]
			var from := Vector2(x, cuts[x] + 1)
			var to := from.lerp(Vector2(peak, top), rng.randf_range(0.4, 0.75))
			if from.distance_to(to) < 2.5:
				to = from + Vector2(2.0 if x < peak else -2.0, -3.0)
			_line(base, Vector2i(from), Vector2i(to.round()), CHAR)
	# Embers in the ashes, and a last thread of smoke.
	var main: Dictionary = _parts[0]
	for k in 3:
		var x := rng.randi_range(int(main.left) + 1, int(main.right) - 1)
		var y := rng.randi_range(int(main.foot) - 3, int(main.foot) - 1)
		if base.get_pixel(x, y).a >= 0.5:
			base.set_pixel(x, y, EMBER)
	var middle := (int(main.left) + int(main.right) + 1) / 2
	var summit := _top_at(base, middle)
	for k in 4:
		_paint(base, middle + (1 if k >= 2 else 0), summit - 2 - k * 2, Color(SMOKE, 0.55 - k * 0.12))


## The building just drawn (`base`, in its style's colours; what each pixel's made of in
## `stuff`), damaged by a flood: a line of mud along it where the water stood, everything
## under it stained; walls of daub washed off their wattle low down, walls of mud slumped
## out at their foot; its roof sagging in the middle where the walls gave; puddles left round
## it. Stone stands, stained.
@warning_ignore("integer_division")
func _flooded(base: Image, stuff: PackedByteArray, rng: RandomNumberGenerator) -> void:
	var silt := Color8(98, 80, 56)
	var wattle := Color8(88, 64, 40)
	var mud := _region == BuildingStyles.Region.DESERT \
			or _parts.any(func(part: Dictionary) -> bool: return part.walling == Walling.MUD)
	var main: Dictionary = _parts[0]
	# The roof sags in the middle of the main part: each pixel of it there a pixel lower.
	var left: int = main.left
	var right: int = main.right
	var third := maxi((right - left + 1) / 3, 1)
	for x in range(left + third, right - third + 1):
		var top := -1
		for y in range(mini(int(main.eave) + 1, CELL.y - 1), 0, -1):
			var made := stuff[(y - 1) * CELL.x + x]
			if made == Stuff.ROOF or made == Stuff.HIDE:
				base.set_pixel(x, y, base.get_pixel(x, y - 1))
				top = y - 1
		if top >= 0 and (top == 0 or base.get_pixel(x, top - 1).a < 0.5):
			base.set_pixel(x, top, Color(0, 0, 0, 0))
	# The flood's mark: as high as the water stood, a dark line at its top.
	var rise := rng.randi_range(3, 4)
	for x in CELL.x:
		var foot := _foot_at(x)
		var line := foot - rise + (1 if _noise(x, 99) < 0.3 else 0)
		for y in range(maxi(line, 0), mini(foot + 1, CELL.y)):
			var c := base.get_pixel(x, y)
			if c.a < 0.5:
				continue
			var made := stuff[y * CELL.x + x]
			if made == Stuff.WALL and y > line and rng.randf() < 0.3:
				c = c.darkened(0.25) if mud else wattle  # Mud slumped, or the daub washed off its wattle.
			base.set_pixel(x, y, c.lerp(silt, 0.6 if y == line else 0.35))
		# Mud walls slump out at their foot.
		if mud and foot + 1 < CELL.y and base.get_pixel(x, foot).a >= 0.5 and rng.randf() < 0.5 \
				and base.get_pixel(x, foot + 1).a < 0.5:
			base.set_pixel(x, foot + 1, base.get_pixel(x, foot).lerp(silt, 0.3))
	# Puddles left at its foot.
	for k in 6:
		var x := rng.randi_range(0, CELL.x - 1)
		var y := mini(_foot_at(x) + rng.randi_range(1, 2), CELL.y - 1)
		if base.get_pixel(x, y).a < 0.5:
			base.set_pixel(x, y, Color(0.42, 0.52, 0.6, 0.55))
			if x + 1 < CELL.x and base.get_pixel(x + 1, y).a < 0.5:
				base.set_pixel(x + 1, y, Color(0.5, 0.6, 0.68, 0.45))


## The foot of the walls in column x: the lowest of the parts standing there.
func _foot_at(x: int) -> int:
	var foot := -1
	for part in _parts:
		if x >= int(part.left) and x <= int(part.right):
			foot = maxi(foot, int(part.foot))
	return foot if foot >= 0 else CELL.y - 2


## The highest pixel in column x that isn't see-through, or -1.
func _top_at(base: Image, x: int) -> int:
	for y in CELL.y:
		if base.get_pixel(x, y).a >= 0.5:
			return y
	return -1


## Whether walls of `walling` stand in ruins (stone, and mud brick) rather than rotting away.
static func _masonry(walling: int) -> bool:
	return walling == Walling.STONE or walling == Walling.FIELDSTONE or walling == Walling.MUD


## What's left of the building just drawn (its parts as noted, _note) once it's long been
## abandoned: the stumps of its walls round its footprint, higher at the back and broken at
## the front, a corner of masonry still standing taller, ash and rubble on its floor, a
## fallen beam, and weeds coming up.
func _ruined(base: Image, rng: RandomNumberGenerator) -> void:
	var parts := _parts.duplicate()
	parts.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.foot) < int(b.foot))
	for part: Dictionary in parts:
		match part.plan:
			Plan.ROUND:
				_ruin_ring(base, rng, part)
			Plan.YARD:
				_ruin_yard(base, rng, part)
			Plan.MOUND:
				_ruin_mound(base, rng, part)
			_:
				_ruin_box(base, rng, part)
	_weeds(base, rng, 5, Rect2i(0, 10, CELL.x, CELL.y - 10))


## The stump of a wall `height` pixels high, its foot at (x, y), of `walling`, sunlit if
## `lit`; charred at its broken top if it was of timber. (Of a tent, the stones that held it.)
func _stub(base: Image, x: int, y: int, height: int, walling: int, lit: bool) -> void:
	for k in height:
		var top := k == height - 1
		var color: Color
		match walling:
			Walling.PLANKS, Walling.STAVES, Walling.LOGS:
				color = CHAR if top and height > 1 else (TIMBER if lit else TIMBER_DARK)
			Walling.FRAME:
				color = TIMBER_DARK if x % 3 == 0 else (PLASTER if lit else PLASTER_SHADE)
			Walling.HIDE:
				color = STONE_LIGHT if lit else STONE
			Walling.DAUB, Walling.MUD:
				color = DAUB if top and lit else DAUB_SHADE
			Walling.PLASTER:
				color = PLASTER if top or lit else PLASTER_SHADE
			_:
				color = STONE_LIGHT if top and lit else _wall_px(walling, x, y - k, lit)
		_paint(base, x, y - k, color)


## The ruin of a round part: a ring of wall stumps round an ashy floor, higher at the back.
func _ruin_ring(base: Image, rng: RandomNumberGenerator, part: Dictionary) -> void:
	var walling: int = part.walling
	var left: int = part.left
	var right: int = part.right
	var foot: int = part.foot
	var masonry := _masonry(walling)
	var center := (left + right + 1) / 2.0
	var rx := (right - left + 1) / 2.0
	var ry := clampf(rx * 0.5, 1.8, 3.5)
	var middle := foot + 0.5 - ry
	for y in range(floori(middle - ry) - 1, foot + 1):
		for x in range(left - 1, right + 2):
			var offset := Vector2((x + 0.5 - center) / rx, (y + 0.5 - middle) / ry)
			var d := offset.length()
			if d < 0.72:
				if rng.randf() < 0.55:
					_paint(base, x, y, Color(0, 0, 0, 0.3))  # Ash.
			elif d <= 1.05 and rng.randf() >= (0.12 if masonry else 0.22):
				var back := offset.y < 0.0
				var high := (4 if masonry else 2) if back else (2 if masonry else 1)
				var height := 1 if walling == Walling.HIDE else rng.randi_range(1 if back else 0, high)
				_stub(base, x, y, height, walling, offset.x < -0.2)
	var stood := foot - int(part.eave)
	if masonry and stood >= 5:
		# A piece of wall still standing at the back.
		var x := roundi(center - rx * 0.6) if rng.randf() < 0.5 else roundi(center + rx * 0.5) - 1
		var h := clampi(stood * 2 / 3, 3, 9)
		for dx in 2:
			_stub(base, x + dx, floori(middle - ry * 0.7), h - dx * rng.randi_range(1, 2), walling, dx == 0)
	_debris(base, rng, part, Rect2i(left + 1, floori(middle - ry) + 1, right - left - 1, maxi(ceili(ry * 2.0) - 1, 1)))


## The ruin of a part with four walls: their stumps round an ashy floor, the back wall the
## highest, the front broken where its door was; a corner of masonry still standing (a
## tower's a broken shell), or a charred post.
@warning_ignore("integer_division")
func _ruin_box(base: Image, rng: RandomNumberGenerator, part: Dictionary) -> void:
	var walling: int = part.walling
	var left: int = part.left
	var right: int = part.right
	var foot: int = part.foot
	var masonry := _masonry(walling)
	var hide := walling == Walling.HIDE
	var depth := clampi((right - left + 1) / 3, 2, 4)
	var back := foot - depth
	var split := left + (right - left + 1) * 0.45
	var gaps := 0.12 if masonry else 0.22
	for y in range(back + 1, foot):
		for x in range(left + 1, right):
			if rng.randf() < 0.5:
				_paint(base, x, y, Color(0, 0, 0, 0.3))  # Ash.
	for x in range(left, right + 1):
		if rng.randf() >= gaps:
			_stub(base, x, back, 1 if hide else rng.randi_range(1, 4 if masonry else 2), walling, x < split)
	for y in range(back + 1, foot):
		for x: int in [left, right]:
			if rng.randf() >= gaps:
				_stub(base, x, y, 1 if hide else rng.randi_range(1, 3 if masonry else 2), walling, x == left)
	var door := rng.randi_range(left + 2, maxi(right - 3, left + 2))
	for x in range(left, right + 1):
		if (x < door or x > door + 1) and rng.randf() >= gaps:
			_stub(base, x, foot, 1 if hide else rng.randi_range(0, 2 if masonry else 1), walling, x < split)
	var stood := foot - int(part.eave)
	if masonry and stood >= 5:
		var corner := left if rng.randf() < 0.5 else right - 1
		var h := clampi(stood * 2 / 3, 3, 13)
		for dx in 2:
			_stub(base, corner + dx, back, h - dx * rng.randi_range(1, 3), walling, corner + dx < split)
		if h >= 7:
			_paint(base, corner + (0 if corner == left else 1), back - h + 3, CHAR)  # A window's hole.
	elif not hide and stood >= 6:
		var post := left if rng.randf() < 0.5 else right
		_line(base, Vector2i(post, back), Vector2i(post, back - mini(stood / 2, 7)), CHAR)
	_debris(base, rng, part, Rect2i(left + 1, back + 1, right - left - 1, depth - 1))


## The ruin of a yard's wall: a broken line of low stumps (a fallen pole, for a screen).
func _ruin_yard(base: Image, rng: RandomNumberGenerator, part: Dictionary) -> void:
	var left: int = part.left
	var right: int = part.right
	var foot: int = part.foot
	if part.walling == Walling.HIDE:
		_line(base, Vector2i(left, foot), Vector2i(right, foot - 1), POLE)
		return
	for x in range(left, right + 1):
		if rng.randf() >= 0.3:
			_stub(base, x, foot, rng.randi_range(1, 2), part.walling, x < 8)


## The ruin of a stepped mound of mud brick: a low heap, the ledges of its steps still showing
## here and there, bricks tumbled about its foot.
func _ruin_mound(base: Image, rng: RandomNumberGenerator, part: Dictionary) -> void:
	var left: int = part.left
	var right: int = part.right
	var foot: int = part.foot
	var center := (left + right + 1) / 2.0
	var rx := (right - left + 1) / 2.0
	for y in range(foot - 6, foot + 1):
		var up := float(foot - y) / 7.0
		var reach := rx * sqrt(maxf(1.0 - up * up, 0.0)) - up * 2.0
		for x in range(_from(center, reach), _to(center, reach) + 1):
			var color := DAUB if x + 0.5 < center - reach * 0.3 else DAUB_SHADE
			if (foot - y) % 3 == 2 and rng.randf() < 0.7:
				color = THATCH_SHADE
			_paint(base, x, y, color)
	for k in 6:
		_paint(base, rng.randi_range(left, right), rng.randi_range(foot - 1, foot + 1), DAUB_SHADE if k % 2 == 0 else DAUB)


## Rubble on a ruin's floor (`inside`): stones or bricks fallen from its walls, broken tiles,
## a beam fallen across; for a tent, its poles fallen over the ashes of its hearth.
@warning_ignore("integer_division")
func _debris(base: Image, rng: RandomNumberGenerator, part: Dictionary, inside: Rect2i) -> void:
	if inside.size.x < 1 or inside.size.y < 1:
		return
	var walling: int = part.walling
	if walling == Walling.HIDE:
		var middle := inside.get_center()
		_paint(base, middle.x, middle.y, CHAR)
		_line(base, Vector2i(inside.position.x - 1, inside.end.y), Vector2i(inside.end.x, inside.position.y - 2), POLE)
		_paint(base, middle.x + 2, middle.y + 1, TENT_SHADE)  # A scrap of hide.
		_paint(base, middle.x + 3, middle.y + 1, TENT_DARK)
		return
	var spot := func() -> Vector2i:
		return Vector2i(rng.randi_range(inside.position.x, inside.end.x - 1),
				rng.randi_range(inside.position.y, inside.end.y))
	if _masonry(walling):
		var stone := walling != Walling.MUD
		for k in 6:
			var at: Vector2i = spot.call()
			_paint(base, at.x, at.y, (STONE_LIGHT if k % 2 == 0 else STONE) if stone else (DAUB if k % 2 == 0 else DAUB_SHADE))
	if part.tiled:
		for k in 4:
			var at: Vector2i = spot.call()
			_paint(base, at.x, at.y, TILE_ROOF_SHADE if k % 2 == 0 else TILE_ROOF_DARK)  # Broken tiles.
	if not _masonry(walling) or not part.tiled:
		var a := Vector2i(inside.position.x, inside.end.y - 1)
		var b := Vector2i(inside.end.x - 1, inside.position.y)
		if rng.randf() < 0.5:
			var y := a.y
			a.y = b.y
			b.y = y
		_line(base, a, b, TRUNK_DARK)  # A beam, fallen across.
		_paint(base, (a.x + b.x) / 2, (a.y + b.y) / 2, CHAR)


## Weeds coming up round a ruin: `count` tufts against its stumps, within `area`.
func _weeds(base: Image, rng: RandomNumberGenerator, count: int, area: Rect2i) -> void:
	var grown := 0
	for attempt in count * 20:
		if grown >= count:
			return
		var x := rng.randi_range(area.position.x, area.end.x - 1)
		var y := rng.randi_range(area.position.y, area.end.y - 1)
		if base.get_pixel(x, y).a >= 0.5:
			continue
		var beside := false
		for step in STEPS_4:
			var next: Vector2i = Vector2i(x, y) + step
			if next.x >= 0 and next.y >= 0 and next.x < CELL.x and next.y < CELL.y and base.get_pixel(next.x, next.y).a >= 0.5:
				beside = true
		if not beside:
			continue
		_paint(base, x, y, WEEDS[grown % WEEDS.size()])
		if rng.randf() < 0.5 and y > 0 and base.get_pixel(x, y - 1).a < 0.5:
			_paint(base, x, y - 1, WEEDS[(grown + 1) % WEEDS.size()])
		grown += 1


# --- The parts buildings are drawn from ------------------------------------------------------

## A number from 0 to 1 for pixel (x, y) of the building being drawn, the same each time.
func _noise(x: int, y: int) -> float:
	return float(absi(hash(Vector3i(_seed, x, y))) % 1024) / 1024.0


## The first and the last pixel of a span `reach` to each side of `center` (in pixels'
## edges: pixel x runs from x to x + 1, so its middle is x + 0.5).
static func _from(center: float, reach: float) -> int:
	return ceili(center - reach - 0.5)


static func _to(center: float, reach: float) -> int:
	return floori(center + reach - 0.5)


## A pixel of wall of `walling` at (x, y), on its sunlit side if `lit`.
@warning_ignore("integer_division")
func _wall_px(walling: int, x: int, y: int, lit: bool) -> Color:
	match walling:
		Walling.DAUB:
			return DAUB if lit and _noise(x, y) >= 0.06 else DAUB_SHADE
		Walling.MUD:
			if y % 3 == 0 and _noise(x / 2, y) < 0.3:
				return DAUB_SHADE  # A course of bricks showing through the mud.
			return DAUB if lit else DAUB_SHADE
		Walling.PLASTER, Walling.FRAME:
			return PLASTER if lit else PLASTER_SHADE
		Walling.PLANKS:
			if x % 2 == 0:
				return TIMBER if lit else TIMBER_DARK
			return TRUNK_LIGHT if lit else TIMBER
		Walling.STAVES:
			if x % 2 == 0:
				return TRUNK_LIGHT if lit else TRUNK
			return TRUNK if lit else TRUNK_DARK
		Walling.LOGS:
			if y % 2 == 0:
				return TRUNK_LIGHT if lit else TRUNK
			return TIMBER_DARK
		Walling.STONE:
			if y % 3 == 0 or (x + (y / 3) * 2) % 5 == 0:
				return STONE if lit else STONE_DARK  # Courses and joints.
			return STONE_LIGHT if lit else STONE
		Walling.FIELDSTONE:
			# Rough stones of all sizes, dark gaps between them.
			var row := y / 2
			var along := x + (row % 2) * 2
			if (y % 2 == 1 and _noise(x, y) < 0.45) or (along % 3 == 0 and _noise(along, row) < 0.5):
				return STONE_DARK
			if _noise(along / 3, row) < 0.3:
				return STONE if lit else STONE_DARK
			return STONE_LIGHT if lit else STONE
		Walling.HIDE:
			return TENT_HIDE if lit else TENT_SHADE
	return DAUB


## Walls of `walling` from `left` to `right` and from `top` down to `foot`, sunlit on the
## left. A round wall (a drum) is shaded further round, its corners rounded at its foot. A
## timber frame (FRAME) has posts at its corners and every four pixels, and a plate on top.
func _wall(base: Image, left: int, right: int, top: int, foot: int, walling: int, round := false) -> void:
	var split := left + (right - left + 1) * (0.34 if round else 0.45)
	for y in range(top, foot + 1):
		for x in range(left, right + 1):
			if round and y == foot and (x == left or x == right):
				continue
			var color := _wall_px(walling, x, y, x < split)
			if walling == Walling.FRAME and (x == left or x == right or (x - left) % 4 == 0 or y == top):
				color = TIMBER_DARK
			_paint(base, x, y, color)


## A pixel of roof of `roofing` at (x, y), on its sunlit side if `lit`: in the tiles'
## colours if `tiled`, else the roof's (thatch's).
@warning_ignore("integer_division")
func _roof_px(roofing: int, tiled: bool, x: int, y: int, lit: bool) -> Color:
	var light := (TILE_ROOF if lit else TILE_ROOF_SHADE) if tiled else (THATCH if lit else THATCH_SHADE)
	var dark := TILE_ROOF_DARK if tiled else THATCH_DARK
	match roofing:
		Roofing.STRAW:
			return dark if _noise(x, y / 3) < 0.13 else light  # Straws, streaked down the slope.
		Roofing.REED:
			return dark if y % 3 == 0 and _noise(x, y) < 0.7 else light  # Bundles of reed, in bands.
		Roofing.TURF:
			return dark if _noise(x / 2, y / 2) < 0.2 or _noise(x, y) < 0.06 else light  # Sods, in clumps.
		Roofing.TILES:
			return dark if y % 2 == 1 and x % 2 == 0 else light  # Rows of curved tiles.
		Roofing.SHINGLES:
			return dark if y % 2 == 1 and (x + y / 2) % 3 != 0 else light  # Rows of shingles, overlapping.
		Roofing.SLATE:
			return dark if y % 2 == 1 and (x + y) % 3 == 0 else light
	return dark if _noise(x, y) < 0.05 else light  # Mud, smoothed; a crack here and there.


## The dark colour along the edges of a roof: the tiles', or the roof's.
static func _roof_edge(tiled: bool) -> Color:
	return TILE_ROOF_DARK if tiled else THATCH_DARK


## A cone of roof (on round huts and houses, and on round towers), its tip at (`center`,
## `apex`), `half` wide to each side at its eave (y `eave`), a dark line along its eave;
## fuller round its middle for a `curve` under 1. Only from y `from` down, for a cone cut off
## under another roof (a tiered roof).
func _cone(base: Image, center: float, apex: int, eave: int, half: float, roofing: int, tiled := false,
		curve := 1.0, from := -1) -> void:
	for y in range(maxi(apex, from), eave + 1):
		var reach := half * pow(float(y - apex + 1) / float(eave - apex + 1), curve)
		for x in range(_from(center, reach), _to(center, reach) + 1):
			var color := _roof_px(roofing, tiled, x, y, x + 0.5 < center - reach * 0.3)
			_paint(base, x, y, _roof_edge(tiled) if y == eave else color)


## A roof seen from the end of its ridge (gable on): a triangle from its peak (`center`,
## `apex`) down to its eave (y `eave`), `half` wide to each side there, sunlit left of the
## ridge.
func _gable(base: Image, center: float, apex: int, eave: int, half: float, roofing: int, tiled := false) -> void:
	for y in range(apex, eave + 1):
		var reach := half * float(y - apex + 1) / float(eave - apex + 1)
		for x in range(_from(center, reach), _to(center, reach) + 1):
			var color := _roof_px(roofing, tiled, x, y, x + 0.5 < center)
			_paint(base, x, y, _roof_edge(tiled) if y == eave else color)


## A gable's end wall, seen from the front: a triangle of `walling` from its peak (`center`,
## `apex`) down to y `eave`, `half` wide to each side, edged with the roof (`roofing`)
## along its slopes and overhanging at its foot.
func _gable_end(base: Image, center: float, apex: int, eave: int, half: float, walling: int, roofing: int,
		tiled := false) -> void:
	for y in range(apex, eave + 1):
		var reach := half * float(y - apex + 1) / float(eave - apex + 1)
		var from := _from(center, reach)
		var to := _to(center, reach)
		for x in range(from - 1, to + 2):
			var edge := x <= from or x >= to or y == apex
			_paint(base, x, y, _roof_px(roofing, tiled, x, y, x + 0.5 < center) if edge \
					else _wall_px(walling, x, y, x + 0.5 < center))


## A roof seen side on, along its ridge: from its eave (y `eave`, from `left` to `right`) up
## to its ridge (y `ridge`, `inset` in from each end), sunlit along its upper half and its left
## end; the ridge's ends lower by `bow` for a bowed roof. Dark along its eave and its ridge.
@warning_ignore("integer_division")
func _side_roof(base: Image, left: int, right: int, ridge: int, eave: int, roofing: int, tiled := false,
		inset := 3, bow := 0) -> void:
	var middle := (left + right + 1) / 2.0
	var half := (right - left + 1) / 2.0
	for y in range(ridge, eave + 1):
		var t := float(eave - y) / float(maxi(eave - ridge, 1))
		var from := left + roundi(inset * t)
		var to := right - roundi(inset * t)
		for x in range(from, to + 1):
			var along := absf(x + 0.5 - middle) / half
			var top := ridge + roundi(bow * along * along)
			if y < top:
				continue
			var lit := y < ridge + (eave - ridge) / 2 or x <= from + 1
			_paint(base, x, y, _roof_edge(tiled) if y == eave or y == top else _roof_px(roofing, tiled, x, y, lit))


## A dome, the top half of an ellipse standing on y `foot`, `rx` wide to each side of `center`
## and `ry` high: in the roof's colours (the tiles' if `tiled`), or of mud like the walls if
## `mud` (a hut of mud, all dome).
func _dome(base: Image, center: float, foot: int, rx: float, ry: float, roofing := Roofing.MUD, tiled := false,
		mud := false) -> void:
	for y in range(foot - ceili(ry), foot + 1):
		for x in range(_from(center, rx), _to(center, rx) + 1):
			var offset := Vector2((x + 0.5 - center) / rx, (y - foot) / ry)
			if offset.length() > 1.0:
				continue
			var lit := offset.x < -0.15
			_paint(base, x, y, _wall_px(Walling.DAUB, x, y, lit) if mud else _roof_px(roofing, tiled, x, y, lit))


## The edge of a flat roof along the top of walls from `left` to `right`: a band of the roof at
## y, its parapet over it (in merlons if `merlons`, else just at its corners), and the ends of
## its beams poking out under it, if `beams`.
@warning_ignore("integer_division")
func _flat_roof(base: Image, left: int, right: int, y: int, merlons := false, beams := true) -> void:
	var split := (left + right + 1) / 2
	for x in range(left, right + 1):
		_paint(base, x, y, THATCH if x < split else THATCH_SHADE)
		if (merlons and (x - left) % 2 == 0) or x == left or x == right:
			_paint(base, x, y - 1, THATCH if x < split else THATCH_SHADE)
	if beams:
		for x in range(left + 2, right - 1, 3):
			_paint(base, x, y + 1, TIMBER_DARK)


## A doorway `width` wide and `height` high, its foot at `foot`, from `x`: open and dark, or
## a door of `color`; arched (its top corners rounded off) if `arched` and three wide or more.
func _door(base: Image, x: int, foot: int, height := 3, width := 2, color := CHAR, arched := false) -> void:
	for y in range(foot - height + 1, foot + 1):
		for dx in width:
			if arched and width > 2 and y == foot - height + 1 and (dx == 0 or dx == width - 1):
				continue
			_paint(base, x + dx, y, color)


## A thread of smoke rising from (x, y), thinning and drifting as it goes.
func _smoke(base: Image, x: int, y: int) -> void:
	_paint(base, x, y, Color(0.85, 0.85, 0.85, 0.5))
	_paint(base, x + 1, y - 2, Color(0.85, 0.85, 0.85, 0.32))


## An inn's sign: an iron bracket out from the wall at (x, y) (to the right, or the left for
## `side` -1), a board hanging from it painted with a tankard, a bush, a star or a barrel
## (INN_SIGNS, by `mark`).
func _inn_sign(base: Image, x: int, y: int, mark: int, side := 1) -> void:
	_line(base, Vector2i(x, y), Vector2i(x + side * 2, y), CHAR)
	for dy in range(1, 4):
		_paint(base, x + side, y + dy, TIMBER)
		_paint(base, x + side * 2, y + dy, TIMBER_DARK)
	var color: Color = INN_SIGNS[mark % INN_SIGNS.size()]
	_paint(base, x + side, y + 2, color)
	_paint(base, x + side * 2, y + 2, color)


## The sign of a temple's spirit, its foot at (x, y): horns, a sun, a bird with its wings
## out, or a staff, by `sign`.
func _spirit(base: Image, x: int, y: int, sign: int) -> void:
	match sign % 4:
		0:
			_paint(base, x, y, TRUNK_DARK)
			_paint(base, x - 1, y - 1, TRUNK_DARK)
			_paint(base, x + 1, y - 1, TRUNK_DARK)
		1:
			_paint(base, x, y, OCHRE_PAINT)
			_paint(base, x - 1, y - 1, OCHRE_PAINT)
			_paint(base, x, y - 1, OCHRE_PAINT)
			_paint(base, x + 1, y - 1, OCHRE_PAINT)
			_paint(base, x, y - 2, OCHRE_PAINT)
		2:
			_paint(base, x, y, TRUNK_DARK)
			_line(base, Vector2i(x - 2, y - 1), Vector2i(x + 2, y - 1), TRUNK_DARK)
		_:
			_paint(base, x, y, TRUNK_DARK)
			_paint(base, x, y - 1, TRUNK_DARK)
			_paint(base, x, y - 2, OCHRE_PAINT)


## The carved boards crossed over a longhouse's gable, at the end of its ridge (x, y): they
## cross just above it, one curling up and outward (to the left for `outward` -1) into a
## beast's head.
func _finial(base: Image, x: int, y: int, outward: int) -> void:
	_paint(base, x, y - 1, TIMBER_DARK)
	_paint(base, x - outward, y - 2, TIMBER_DARK)
	_paint(base, x + outward, y - 2, TIMBER_DARK)
	_paint(base, x + outward * 2, y - 3, TIMBER_DARK)


## A yard's wall from `left` to `right`, from `top` down to `foot`, of `walling`, a coping
## along its top, and a gate `width` wide from x `gate` (-1 for none) between posts a little
## higher than the wall: open on the yard, or shut with boards if `shut`.
func _yard_wall(base: Image, left: int, right: int, top: int, foot: int, walling: int, gate := -1, width := 2,
		shut := false) -> void:
	_wall(base, left, right, top, foot, walling)
	var masonry := walling == Walling.STONE or walling == Walling.FIELDSTONE
	for x in range(left, right + 1):
		_paint(base, x, top, STONE_LIGHT if masonry else PLASTER)
	if gate < 0:
		return
	for y in range(top, foot + 1):
		for x in range(gate, gate + width):
			if shut:
				_paint(base, x, y, TIMBER if (x - gate) % 2 == 0 else TIMBER_DARK)
			else:
				_paint(base, x, y, Color(0, 0, 0, 0.22))  # The yard, seen through the gate.
	for x: int in [gate - 1, gate + width]:
		_line(base, Vector2i(x, top - 1), Vector2i(x, foot), STONE if masonry else PLASTER_SHADE)
	if shut:
		_line(base, Vector2i(gate, foot - 1), Vector2i(gate + width - 1, top + 1), TIMBER_DARK)  # Its brace.


## A small tree in a yard, the middle of its crown at (x, y): a round crown of leaves on a
## short trunk, or a palm's fronds on a tall, leaning one.
func _yard_tree(base: Image, x: int, y: int, palm := false) -> void:
	if palm:
		_line(base, Vector2i(x, y + 7), Vector2i(x + 1, y), TRUNK)
		for frond: Vector2i in [Vector2i(-3, 1), Vector2i(-2, -1), Vector2i(0, -2), Vector2i(2, -1), Vector2i(3, 1)]:
			_line(base, Vector2i(x + 1, y), Vector2i(x + 1 + frond.x, y + frond.y), LEAF if frond.x < 0 else LEAF_DARK)
		_paint(base, x + 1, y, LEAF_LIGHT)
		return
	_line(base, Vector2i(x, y + 2), Vector2i(x, y + 4), TRUNK_DARK)
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			if absi(dx) + absi(dy) <= 3 and not (absi(dx) == 2 and absi(dy) == 2):
				_paint(base, x + dx, y + dy, LEAF_LIGHT if dx + dy < -1 else (LEAF if dx + dy < 2 else LEAF_DARK))


## A haystack, standing on y `foot` round `center`: a dome of hay `rx` wide and `ry` high, on
## a pole through its top in the mountains (`pole`).
func _haystack(base: Image, center: float, foot: int, rx: float, ry: float, pole := false) -> void:
	for y in range(foot - ceili(ry), foot + 1):
		for x in range(_from(center, rx), _to(center, rx) + 1):
			var offset := Vector2((x + 0.5 - center) / rx, (y - foot) / ry)
			if offset.length() <= 1.0:
				_paint(base, x, y, HAY if offset.x < 0.1 else HAY_SHADE)
	if pole:
		_line(base, Vector2i(floori(center), foot - ceili(ry) - 2), Vector2i(floori(center), foot - ceili(ry)), TRUNK_DARK)


## A staddle stone a granary stands on, its foot at (x, foot): a squat post under a flat cap.
func _staddle(base: Image, x: int, foot: int) -> void:
	_paint(base, x, foot, STONE_DARK)
	_paint(base, x, foot - 1, STONE)
	_line(base, Vector2i(x - 1, foot - 2), Vector2i(x + 1, foot - 2), STONE_LIGHT)


## A ladder from y `foot` up to y `top`: two rails, `x` and `x + 2`, rungs between.
func _ladder(base: Image, x: int, top: int, foot: int) -> void:
	for y in range(top, foot + 1):
		_paint(base, x, y, TIMBER)
		_paint(base, x + 2, y, TIMBER_DARK)
		if (foot - y) % 2 == 1:
			_paint(base, x + 1, y, TIMBER)


## Notes a part of the building being drawn, for drawing it burned and in ruins (_burned,
## _ruined): its plan; its walls, from `left` to `right`, standing on y `foot`; the lowest row
## of its roof (`eave`; for a yard's wall, the wall's top); what its walls are built of; if
## its roof is of tiles; and if it's a dome of the walls' own stuff (mud), which falls in when
## the building burns.
func _note(plan: int, left: int, right: int, foot: int, eave: int, walling: int, tiled := false,
		dome := false) -> void:
	_parts.append({"plan": plan, "left": left, "right": right, "foot": foot, "eave": eave, "walling": walling,
			"tiled": tiled, "dome": dome})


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
