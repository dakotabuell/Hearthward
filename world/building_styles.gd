class_name BuildingStyles
extends RefCounted
## How buildings look (docs/humans-plan.md, Phase 8k): by region, and by people.
##
## Every styled building (KINDS: tents, huts, timber and stone houses, temples of timber and
## of stone, inns and barns) is drawn for its town's region (Region: the lie of the land round
## its camp, region_at) and in its people's style (Cultures.style: thatch and timber, turf
## and tar, whitewash and terracotta, ochre and reed). The region sets the shapes (the
## grassland's thatch and tiles, the desert's mud brick, flat roofs and domes, the mountains'
## stone and steep roofs), the age which building it is (huts, then timber houses, then stone
## houses), and the people the colours.
##
## Each region has a sprite sheet of its own (SHEETS, drawn by tools/draw_tiles.gd; their
## legend is art/buildings/README.md): a row for each of KINDS, in that order, labelled by
## KIND_LABELS; and for each of Cultures.STYLES two columns, two variants of the style. A
## cell is 16 × 24 pixels, as in art/tiles.png.

enum Region { GRASSLAND, DESERT, ALPINE }
const REGION_NAMES: Array[String] = ["grassland", "desert", "alpine"]
## The sheets, by Region.
const SHEETS: Array[String] = ["res://art/buildings/grassland.png", "res://art/buildings/desert.png",
		"res://art/buildings/alpine.png"]
## The styled buildings, in the order of the sheets' rows, and the rows' labels.
const KINDS: Array[int] = [WorldData.Structure.TENT, WorldData.Structure.HUT, WorldData.Structure.HOUSE,
		WorldData.Structure.STONE_HOUSE, WorldData.Structure.TEMPLE, WorldData.Structure.STONE_TEMPLE,
		WorldData.Structure.INN, WorldData.Structure.BARN]
const KIND_LABELS: Array[String] = ["tent", "hut", "house", "stone_house", "temple", "stone_temple", "inn", "barn"]
## Two variants of each style in a sheet: columns 2 × style and 2 × style + 1.
const VARIANTS := 2
## A town's region is by the land within REGION_REACH tiles of its fire: desert where sand
## covers DESERT_SHARE of it, alpine where mountains (and pine woods on hills) cover
## ALPINE_SHARE of it, grassland anywhere else.
const REGION_REACH := 6
const DESERT_SHARE := 0.5
const ALPINE_SHARE := 0.35


## The region the land round tile `at` builds for (see REGION_REACH).
static func region_at(world: WorldData, at: int) -> int:
	var sand := 0
	var high := 0
	var tiles := 0
	for i in Towns._tiles_within(world, at, REGION_REACH):
		tiles += 1
		match world.terrain[i]:
			WorldData.Terrain.SAND:
				sand += 1
			WorldData.Terrain.MOUNTAIN, WorldData.Terrain.IMPASSABLE_MOUNTAIN:
				high += 1
			WorldData.Terrain.HILLS:
				if world.vegetation[i] == WorldData.Vegetation.PINES:
					high += 1
	if sand >= DESERT_SHARE * tiles:
		return Region.DESERT
	if high >= ALPINE_SHARE * tiles:
		return Region.ALPINE
	return Region.GRASSLAND


## The row of the sheets a styled building is drawn from (KINDS), or -1 for one that isn't.
static func kind_of(built: int) -> int:
	return KINDS.find(built)


## How the building on tile `i` is drawn: its town's Region times Cultures.STYLES, plus its
## people's style; 0 for anything not styled, or of no town. `regions` remembers each town's
## region, for the next of its buildings.
static func look_of(world: WorldData, i: int, regions := {}) -> int:
	if kind_of(world.structure[i]) < 0:
		return 0
	var t := world.towns.builder_of(world, i)
	if t < 0:
		return 0
	if not regions.has(t):
		regions[t] = region_at(world, world.towns.home[t])
	return regions[t] * Cultures.STYLES + world.cultures.style(world.towns.culture[t])


## "turf and tar, alpine": a look (look_of) in words.
@warning_ignore("integer_division")
static func describe(look: int) -> String:
	return "%s, %s" % [Cultures.STYLE_NAMES[look % Cultures.STYLES], REGION_NAMES[look / Cultures.STYLES]]
