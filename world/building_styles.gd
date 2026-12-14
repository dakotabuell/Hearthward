class_name BuildingStyles
extends RefCounted
## How buildings look (docs/humans-plan.md, Phases 8k and 10): by region, and by people.
##
## Every styled building (KINDS: tents, huts, timber and stone houses, temples of timber and
## of stone, inns, barns, the artisans' workshops and works, great temples with their
## priests' houses and towers, ruling houses' stone and royal tombs, and the homes a town packs
## tighter, rows of timber and of stone and tenements) is drawn for its
## town's region (Region: the lie of the land round its camp, region_at) and in its people's
## style (Cultures.style). Each style builds in shapes of its own (FORMS), in colours of its
## own: thatch and timber builds roundhouses, turf and tar longhouses, whitewash and
## terracotta courtyard houses, and ochre and reed tall houses. The region sets the
## materials (the grassland's thatch, timber and tiles, the desert's mud brick, flat roofs and
## domes, the mountains' stone and steep roofs), and the age which building it is (huts, then
## timber houses, then houses of stone below and timber above, then stone houses).
##
## Each region has a sprite sheet of its own (SHEETS, drawn by tools/draw_tiles.gd; their
## legend is art/buildings/README.md): a row for each of KINDS, in that order, labelled by
## KIND_LABELS; and for each State (standing, burned, ruined, flooded) a block of columns,
## two for each of Cultures.STYLES: two variants of the style. A cell is 16 × 24 pixels, as in
## art/tiles.png.
##
## A burned, flooded or ruined building remembers what stood there, the look it was built
## in, and whether a flood damaged it rather than fire (remember, WorldData.remains), so it's
## drawn as what it was, in its builders' style, even once they're gone.

enum Region { GRASSLAND, DESERT, ALPINE }
const REGION_NAMES: Array[String] = ["grassland", "desert", "alpine"]
## The sheets, by Region.
const SHEETS: Array[String] = ["res://art/buildings/grassland.png", "res://art/buildings/desert.png",
		"res://art/buildings/alpine.png"]
## The styled buildings, in the order of the sheets' rows, and the rows' labels.
const KINDS: Array[int] = [WorldData.Structure.TENT, WorldData.Structure.HUT, WorldData.Structure.HOUSE,
		WorldData.Structure.STONE_TIMBER_HOUSE, WorldData.Structure.STONE_HOUSE, WorldData.Structure.TEMPLE,
		WorldData.Structure.STONE_TEMPLE, WorldData.Structure.INN, WorldData.Structure.BARN,
		WorldData.Structure.POTTERY, WorldData.Structure.SMITHY, WorldData.Structure.CARPENTRY,
		WorldData.Structure.WEAVERY, WorldData.Structure.DYEWORKS, WorldData.Structure.TANNERY,
		WorldData.Structure.LODGE, WorldData.Structure.BREWHOUSE, WorldData.Structure.BAKEHOUSE,
		WorldData.Structure.CHANDLERY, WorldData.Structure.GOLDSMITHY, WorldData.Structure.SMOKEHOUSE,
		WorldData.Structure.POTTERY_WORKS, WorldData.Structure.IRONWORKS, WorldData.Structure.JOINERY,
		WorldData.Structure.CLOTH_HALL, WorldData.Structure.DYERS_HALL, WorldData.Structure.TANYARD,
		WorldData.Structure.MASONS_YARD, WorldData.Structure.BREWERY, WorldData.Structure.BAKERY,
		WorldData.Structure.CANDLE_WORKS, WorldData.Structure.MINT, WorldData.Structure.CURING_HOUSE,
		WorldData.Structure.GREAT_TEMPLE, WorldData.Structure.PRIESTS_HOUSE, WorldData.Structure.TEMPLE_TOWER,
		WorldData.Structure.TOMB, WorldData.Structure.ROYAL_TOMB, WorldData.Structure.ROW_HOUSES,
		WorldData.Structure.STONE_ROW, WorldData.Structure.TENEMENT]
const KIND_LABELS: Array[String] = ["tent", "hut", "house", "stone_timber_house", "stone_house", "temple",
		"stone_temple", "inn", "barn", "pottery", "smithy", "carpentry", "weavery", "dyeworks", "tannery", "lodge",
		"brewhouse", "bakehouse", "chandlery", "goldsmithy", "smokehouse", "pottery_works", "ironworks", "joinery",
		"cloth_hall", "dyers_hall", "tanyard", "masons_yard", "brewery", "bakery", "candle_works", "mint",
		"curing_house", "great_temple", "priests_house", "temple_tower", "tomb", "royal_tomb", "row_houses",
		"stone_row", "tenement"]
## Two variants of each style in a sheet: in each State's block, columns 2 × style and
## 2 × style + 1.
const VARIANTS := 2
## The states a styled building is drawn in, a block of columns each, in this order:
## standing, damaged (burned, waiting to be repaired), ruined, and damaged by a flood.
enum State { STANDING, DAMAGED, RUINED, FLOODED }
const STATE_LABELS: Array[String] = ["standing", "damaged", "ruined", "flooded"]
## The columns of each State's block.
const STATE_COLUMNS := Cultures.STYLES * VARIANTS
## The shapes each people's style builds in, by Cultures.STYLES.
const FORMS: Array[String] = ["roundhouses", "longhouses", "courtyard houses", "tall houses"]
## What each styled building is called in each style (a row for each style, in KINDS' order).
const NAMES: Array = [
	["conical tent", "round hut", "roundhouse", "stone-and-timber roundhouse", "stone roundhouse", "round temple",
			"round stone temple", "round inn", "pair of round granaries", "round pottery", "round smithy",
			"round carpenter's shop", "round weaving shed", "round dye works", "round tannery", "round masons' lodge",
			"round brewhouse", "round bakehouse", "round chandlery", "round goldsmith's shop", "round smokehouse",
			"round pottery works", "round ironworks", "round joinery", "round cloth hall", "round dyers' hall",
			"round tanyard", "round masons' yard", "round brewery", "round bakery", "round candle works",
			"round mint", "round curing house", "great round temple", "round priests' house", "round tower",
			"beehive tomb", "great drum tomb", "cluster of roundhouses", "cluster of stone roundhouses",
			"round tenement"],
	["ridge tent", "long hut", "longhouse", "stone-and-timber longhouse", "stone longhouse", "hall temple",
			"towered stone hall", "long inn", "long barn", "long pottery", "long smithy", "long carpenter's shop",
			"long weaving shed", "long dye works", "long tannery", "long masons' lodge", "long brewhouse",
			"long bakehouse", "long chandlery", "long goldsmith's shop", "long smokehouse",
			"long pottery works", "long ironworks", "long joinery", "long cloth hall", "long dyers' hall",
			"long tanyard", "long masons' yard", "long brewery", "long bakery", "long candle works",
			"long mint", "long curing house", "great towered hall", "long priests' house", "bell tower",
			"long stone tomb", "great ship mound", "longhouse row", "stone longhouse row", "galleried tenement"],
	["domed tent", "walled hut", "courtyard house", "galleried courtyard house", "courtyard villa", "walled temple",
			"columned temple", "courtyard inn", "walled farmyard", "courtyard pottery", "courtyard smithy",
			"courtyard carpenter's shop", "courtyard weaving shed", "courtyard dye works", "courtyard tannery",
			"courtyard masons' lodge", "courtyard brewhouse", "courtyard bakehouse", "courtyard chandlery",
			"courtyard goldsmith's shop", "courtyard smokehouse",
			"courtyard pottery works", "courtyard ironworks", "courtyard joinery", "courtyard cloth hall",
			"courtyard dyers' hall", "courtyard tanyard", "courtyard masons' yard", "courtyard brewery",
			"courtyard bakery", "courtyard candle works", "courtyard mint", "courtyard curing house",
			"great columned temple", "cloistered priests' house", "gate tower", "temple tomb", "mausoleum",
			"block of courtyard houses", "stone block of courtyard houses", "courtyard tenement"],
	["tall tent", "raised hut", "tall house", "stone-and-timber tall house", "tower house", "tiered temple",
			"spired temple", "tall inn", "tall barn", "tall pottery", "tall smithy", "tall carpenter's shop",
			"tall weaving shed", "tall dye works", "tall tannery", "tall masons' lodge", "tall brewhouse",
			"tall bakehouse", "tall chandlery", "tall goldsmith's shop", "tall smokehouse",
			"tall pottery works", "tall ironworks", "tall joinery", "tall cloth hall", "tall dyers' hall",
			"tall tanyard", "tall masons' yard", "tall brewery", "tall bakery", "tall candle works",
			"tall mint", "tall curing house", "great tiered temple", "tall priests' house", "spired tower",
			"tower tomb", "great tower tomb", "row of tall houses", "row of stone tall houses", "tall tenement"],
]
## What's remembered of a burned or ruined building (WorldData.remains): its Structure, plus
## 256 times one more than its look, plus FLOOD_DAMAGE if a flood damaged it, not fire.
const FLOOD_DAMAGE := 1 << 16
## In what drawn_as says stood on a tile (as the map's shader has it), a flood's damage.
const FLOODED := 128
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


## The look (look_of) town `t` builds in: its region's, in its people's style.
static func look_of_town(world: WorldData, t: int) -> int:
	return region_at(world, world.towns.home[t]) * Cultures.STYLES + world.cultures.style(world.towns.culture[t])


## How tile `i` is drawn: its look, and what stood there if it's burned, flooded or ruined
## (a Structure, plus FLOODED if a flood damaged it and it's still standing; NONE for anything
## else, or if that isn't known). A burned or ruined building keeps the look it was built in.
static func drawn_as(world: WorldData, i: int, regions := {}) -> Vector2i:
	var built := world.structure[i]
	if (built == WorldData.Structure.RUIN or Towns.REPAIRED.has(built)) and world.remains.has(i):
		var value: int = world.remains[i]
		var stood := value & 255
		if (value & FLOOD_DAMAGE) != 0 and built != WorldData.Structure.RUIN:
			stood += FLOODED
		return Vector2i(maxi(((value >> 8) & 255) - 1, 0), stood)
	return Vector2i(look_of(world, i, regions), WorldData.Structure.NONE)


## Remembers what stood on tile `i` (`built`, a Structure), the look it was built in, and if
## a flood damaged it (`flooded`) rather than fire, as it's damaged or falls into ruin
## (WorldData.remains). A building damaged before keeps what it was, and how.
static func remember(world: WorldData, i: int, built: int, look: int, flooded := false) -> void:
	if built == WorldData.Structure.RUIN or Towns.REPAIRED.has(built):
		return
	world.remains[i] = built + 256 * (look + 1) + (FLOOD_DAMAGE if flooded else 0)


## Forgets what stood on tile `i`, as it's cleared or built on again.
static func forget(world: WorldData, i: int) -> void:
	world.remains.erase(i)


## What stood on burned or ruined tile `i` (a Structure), or NONE if that isn't known.
static func former(world: WorldData, i: int) -> int:
	return int(world.remains.get(i, 0)) & 255


## Whether a flood damaged what stood on tile `i`, rather than fire.
static func flooded(world: WorldData, i: int) -> bool:
	return (int(world.remains.get(i, 0)) & FLOOD_DAMAGE) != 0


## "longhouses of turf and tar, alpine": a look (look_of) in words.
@warning_ignore("integer_division")
static func describe(look: int) -> String:
	var style := look % Cultures.STYLES
	return "%s of %s, %s" % [FORMS[style], Cultures.STYLE_NAMES[style], REGION_NAMES[look / Cultures.STYLES]]


## What stands on tile `i`, for the map's hover text: "a longhouse (turf and tar)", "a burned
## roundhouse", "a flood-damaged tower house", "the ruin of a keep", "a well"; empty for
## nothing, and for what's drawn on the ground (gardens and ditches).
static func describe_tile(world: WorldData, i: int) -> String:
	var built := world.structure[i]
	match built:
		WorldData.Structure.NONE, WorldData.Structure.GARDEN, WorldData.Structure.DITCH:
			return ""
		WorldData.Structure.CAMPFIRE:
			return "a camp's fire"
		WorldData.Structure.SITE:
			return "a building going up"
	var ruined := built == WorldData.Structure.RUIN
	var burned := Towns.REPAIRED.has(built)
	var stood := built
	var look := -1  # Not known, or not styled.
	var flood := false
	if ruined or burned:
		var drawn := drawn_as(world, i)
		stood = drawn.y % FLOODED
		flood = drawn.y >= FLOODED
		if stood != WorldData.Structure.NONE:
			look = drawn.x
		elif burned:
			stood = Towns.REPAIRED[built]  # Burned before a world kept what stood there.
	elif kind_of(built) >= 0 and world.towns.builder_of(world, i) >= 0:
		look = look_of(world, i)
	if kind_of(stood) < 0:
		look = -1
	var name := _name(stood, look)
	if name.is_empty():
		return "a ruin" if ruined else ""
	var style := "" if look < 0 else " (%s)" % Cultures.STYLE_NAMES[look % Cultures.STYLES]
	if ruined:
		return "the ruin of %s%s" % [_a(name), style]
	if burned:
		return ("a flood-damaged " if flood else "a burned ") + name + style
	return _a(name) + style


## What a building (`built`, a Structure) is called in a look: its style's name for it, if
## it's styled and the look is known (not -1); else its plain name, or empty if it has none.
static func _name(built: int, look: int) -> String:
	var kind := kind_of(built)
	if kind >= 0 and look >= 0:
		return NAMES[look % Cultures.STYLES][kind]
	if Towns.BUILDING_NAMES.has(built):
		return Towns.BUILDING_NAMES[built][0]
	return ""


## "a longhouse", "an inn".
static func _a(name: String) -> String:
	return ("an " if name.left(1) in ["a", "e", "i", "o", "u"] else "a ") + name
