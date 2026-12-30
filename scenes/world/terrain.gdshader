shader_type canvas_item;
render_mode unshaded;

// Draws the texture made by TerrainLayer, which has one texel per hexagonal tile: RGB is
// the tile's ground colour, and alpha holds the feature on it (TerrainLayer.Feature) in its
// low five bits and a variant in the top three: tree size, or for food plants whether
// there is food on them (1), whether they are a farmed crop (2), and (4) for wild plants
// that their food is all gathered for the year, or for crops that they were sown too late
// to ripen this year.
//
// Zoomed out, every tile is a flat colour. Zoomed in, tiles are drawn with the pixel art
// in the sprite sheet (art/tiles.png, drawn by tools/draw_tiles.gd, which explains its
// layout). Ground sprites are drawn inside their tile's hexagon. Trees, pines, bushes and
// camps stand up out of their tile, over the tiles behind, so they are drawn back to front,
// and so are town walls, which stand along the edges of tiles (see draw_walls). Realms'
// borders run round each realm's land in its colour (see borders).
//
// The tiles are laid out as in HexGrid: hexagons with a point at the top and bottom,
// 16 pixels wide and tall, in rows 12 pixels apart, with odd rows shifted 8 pixels right.

const float HEX_WIDTH = 16.0;
const float HEX_HEIGHT = 16.0;
const float ROW_STEP = 12.0;

// The sprite sheet: cells 16 pixels wide and 24 tall, with the tile's hexagon in the
// bottom 16 rows. Columns 0-3 are variants, and 4-7 their seasonal layers.
uniform sampler2D sprites : filter_nearest;
// What stands on each tile, a byte a tile: a WorldData.Structure, plus FLOODED (128) while
// floodwater covers it (TerrainLayer).
uniform sampler2D structures : filter_nearest;
// How each tile's building is drawn (TerrainLayer.build_styles): in red its look, its
// region times STYLES plus its people's style (its sprite comes from that style's two
// columns of its region's sheet, and from far away its roof's colour shows); in green, on a
// burned or ruined tile, what stood there (a WorldData.Structure, 0 if that isn't known),
// plus FLOODED (128) if a flood damaged it rather than fire (BuildingStyles.drawn_as).
uniform sampler2D styles : filter_nearest;
// The building sheets, by BuildingStyles.Region (art/buildings/<region>.png): a row for each
// styled building (KIND_), and for each state (standing, burned, ruined, flooded:
// BuildingStyles.State) a block of STATE_COLUMNS columns, two for each people's style. A
// styled building's sprite row is BUILDING plus its region times REGION_ROWS plus its KIND_
// (see building_kind).
uniform sampler2D buildings_grassland : filter_nearest;
uniform sampler2D buildings_desert : filter_nearest;
uniform sampler2D buildings_alpine : filter_nearest;
const int BUILDING = 1000;
const int REGION_ROWS = 48;
const int KIND_TENT = 0;
const int KIND_HUT = 1;
const int KIND_HOUSE = 2;
const int KIND_STONE_TIMBER_HOUSE = 3;
const int KIND_STONE_HOUSE = 4;
const int KIND_TEMPLE = 5;
const int KIND_STONE_TEMPLE = 6;
const int KIND_INN = 7;
const int KIND_BARN = 8;
const int KIND_POTTERY = 9;  // The workshops follow, then their works, from S_POTTERY to S_CURING_HOUSE, in order.
const int KIND_GREAT_TEMPLE = 33;  // Then a great temple, and a temple's priests' house and tower.
const int KIND_PRIESTS_HOUSE = 34;
const int KIND_TEMPLE_TOWER = 35;
const int KIND_TOMB = 36;  // A ruling house's stone tomb, and its royal tomb.
const int KIND_ROYAL_TOMB = 37;
const int KIND_ROW_HOUSES = 38;  // The homes a town packs tighter: rows of timber and of stone, and tenements.
const int KIND_STONE_ROW = 39;
const int KIND_TENEMENT = 40;
const int STYLES = 4;
const int STATE_COLUMNS = 8;  // STYLES times two variants.
const int STATE_DAMAGED = 1;
const int STATE_RUINED = 2;
const int STATE_FLOODED = 3;
const int FLOODED = 128;
// The walls along each tile's edges, a byte a tile (WorldData.walls): a bit for each edge
// with a wall along it, by HexGrid.Direction (east, then clockwise), WALL_STONE for stone
// walls (a palisade otherwise), and WALL_BREACHED where they've been broken down.
uniform sampler2D walls : filter_nearest;
const int WALL_STONE = 64;
const int WALL_BREACHED = 128;
// A wall's thickness, and its height, in map pixels.
const float WALL_THICK = 1.5;
const float PALISADE_HIGH = 4.0;
const float STONE_WALL_HIGH = 5.0;
const vec3 STAKE = vec3(0.55, 0.40, 0.24);
const vec3 STAKE_DARK = vec3(0.39, 0.27, 0.16);
const vec3 STAKE_TOP = vec3(0.70, 0.55, 0.35);
const vec3 WALL_LIGHT = vec3(0.74, 0.72, 0.67);
const vec3 WALL_FACE = vec3(0.58, 0.56, 0.52);
const vec3 WALL_DARK = vec3(0.42, 0.40, 0.38);
const vec3 RUBBLE = vec3(0.48, 0.45, 0.41);
// The road on each tile (WorldData.roads), a byte a tile: its kind (ROAD_KIND: 1 dirt, 2
// stone), ROAD_GATE where it's a gate in a town's walls, and ROAD_BROKEN once that's broken.
// Its green channel holds the bridge over deep water (WorldData.bridges): its kind in the low
// bits (BRIDGE_KIND, as Bridges.Kind), or BRIDGE_RUIN where only the piers of a stone bridge
// are left. Its blue channel holds the look the road bears (WorldData.road_looks): one more
// than its builders' style in the region of the land round the tile (a BuildingStyles look:
// region times STYLES plus style), or 0 where none is recorded and the road is drawn as its
// kind alone.
uniform sampler2D roads : filter_nearest;
const int BRIDGE_KIND = 3;
const int BRIDGE_RUIN = 4;
const int ROAD_KIND = 3;
const int ROAD_GATE = 4;
const int ROAD_BROKEN = 8;
const vec3 ROAD_DIRT = vec3(0.57, 0.45, 0.31);
const vec3 ROAD_RUT = vec3(0.43, 0.33, 0.22);
const vec3 ROAD_STONE = vec3(0.66, 0.64, 0.60);
const vec3 ROAD_MORTAR = vec3(0.47, 0.45, 0.42);
const vec3 BRIDGE_TIMBER = vec3(0.52, 0.38, 0.23);
const vec3 BRIDGE_RAIL = vec3(0.33, 0.23, 0.13);
// The looks roads bear: a desert track over sand, alpine rock, tarred logs and setts, lime
// wash and kerbs, ochre earth, reeds, fitted paving and its drain.
const vec3 ROAD_SAND = vec3(0.76, 0.68, 0.50);
const vec3 ROAD_ROCK = vec3(0.56, 0.55, 0.53);
const vec3 ROAD_TAR = vec3(0.25, 0.21, 0.17);
const vec3 ROAD_LIME = vec3(0.80, 0.78, 0.70);
const vec3 ROAD_OCHRE = vec3(0.72, 0.56, 0.31);
const vec3 ROAD_REED = vec3(0.78, 0.70, 0.45);
const vec3 ROAD_PAVING = vec3(0.78, 0.76, 0.71);
const vec3 ROAD_DRAIN = vec3(0.40, 0.40, 0.38);
const vec3 BANNER_POLE = vec3(0.30, 0.22, 0.14);
// Each tile's realm (TerrainLayer.show_borders), a byte a tile: an index into the palette
// realm_colours, 0 for no one's land. Every town flies its realm's banner.
uniform sampler2D realms : filter_nearest;
uniform sampler2D realm_colours : filter_nearest;
uniform bool show_borders = false;
// This year's weather systems (Weather.for_drawing), weather_count of them: each one's
// centre and radius in map pixels, and its kind (0 a drought, 1 a wet year, 2 a hard winter)
// times 4 plus its strength (0.5 to 1). Each is at full strength out to WEATHER_FULL of its
// radius (Weather.FULL) and fades to nothing at its edge, which wobbles a little.
uniform vec4 weather[8];
uniform int weather_count = 0;
const float WEATHER_FULL = 0.6;
const vec3 PARCHED = vec3(0.70, 0.62, 0.37);
const vec3 DEEP_SNOW = vec3(0.93, 0.95, 0.98);
const vec3 FLOODWATER = vec3(0.40, 0.63, 0.72);
const int SPRITE_WIDTH = 16;
const int SPRITE_HEIGHT = 24;
const float HEADROOM = 8.0;
const int VARIANTS = 4;

// The sprite sheet's rows (tools/draw_tiles.gd ROWS).
const int ROW_GRASS = 0;
const int ROW_TALL_GRASS = 1;
const int ROW_FLOWERS = 2;
const int ROW_TREES = 3;  // Plus the tree size, 0 to 3.
const int ROW_PINES = 7;  // Plus the tree size.
const int ROW_BERRY_BUSHES = 11;  // Plus 1 when they have berries.
const int ROW_WHEAT = 13;  // Plus the stage, plus 4 when farmed.
const int ROW_BEANS = 21;
const int ROW_VEGETABLES = 29;
const int ROW_FARMLAND = 37;
const int ROW_HILLS = 38;
const int ROW_MOUNTAIN = 39;
const int ROW_IMPASSABLE_MOUNTAIN = 40;
const int ROW_SAND = 41;
const int ROW_DIRT = 42;
const int ROW_GRAVEL = 43;
const int ROW_SHALLOW_WATER = 44;
const int ROW_DEEP_WATER = 45;
const int ROW_CAMPFIRE = 46;  // Four frames of flickering flames.
const int ROW_DRYING_RACK = 47;
const int ROW_STORAGE_PIT = 48;
const int ROW_BUILDING_SITE = 49;
const int ROW_GARDEN_WHEAT = 50;  // Plus the stage, as for crops in plots.
const int ROW_GARDEN_BEANS = 54;
const int ROW_GARDEN_VEGETABLES = 58;
const int ROW_DITCH = 62;
const int ROW_WELL = 63;
const int ROW_HUT_DAMAGED = 64;  // Damaged buildings, burned in a raid.
const int ROW_DRYING_RACK_DAMAGED = 65;
const int ROW_STORAGE_PIT_DAMAGED = 66;
const int ROW_WELL_DAMAGED = 67;
const int ROW_RUIN = 68;
const int ROW_PEN = 69;
const int ROW_SHRINE = 70;
const int ROW_STONES = 71;
const int ROW_COPPER_ORE = 72;
const int ROW_TIN_ORE = 73;
const int ROW_IRON_ORE = 74;
const int ROW_SMELTER = 75;
const int ROW_KEEP = 76;
const int ROW_RAM = 77;
const int ROW_CATAPULT = 78;
const int ROW_CLAMP = 79;  // Four frames of drifting smoke.
const int ROW_WATERMILL = 80;  // Four frames of the wheel's turn.
const int ROW_WINDMILL = 81;  // Four frames of the sails' turn.
const int ROW_DOCK = 82;
const int ROW_SLIPWAY = 83;  // A ship going up on the stocks.
const int ROW_GOLD_ORE = 84;
const int ROW_SILVER_ORE = 85;
const int ROW_KEEP_RUIN = 86;  // What's left of a keep, a mill, and a dock.
const int ROW_MILL_RUIN = 87;
const int ROW_DOCK_RUIN = 88;
const int ROW_BRICKWORKS = 89;  // Four frames of smoke from its kiln.
const int ROW_OIL_PRESS = 90;
const int ROW_SAWMILL = 91;  // Four frames of the wheel's turn, as the other mills turned by water.
const int ROW_FULLING_MILL = 92;
const int ROW_HAMMER_MILL = 93;
const int ROW_HORSE_MILL = 94;  // Four frames of the horse going round.
const int ROW_GROVE = 95;  // A temple's sacred place, by its faith's spirit.
const int ROW_SACRED_POOL = 96;
const int ROW_CARVED_POLES = 97;
const int ROW_CAIRN = 98;
const int ROW_ALTAR = 99;  // Four frames of its fire.
const int ROW_BARROW = 100;  // A ruling house's barrow.
const int ROW_FOUNTAIN = 101;  // What stands in a town's square: four frames of its water.
const int ROW_STATUE = 102;
const int ROW_MONUMENT = 103;

// Food plant stages, in the order of their sprite rows.
const int SPROUT = 0;
const int GREEN = 1;
const int RIPE = 2;
const int OVER = 3;  // Gathered, or gone for the year.

// The time of year: 0 at the start of spring, 12 at the end of winter.
uniform float month = 0.0;

// TerrainLayer.Feature values.
const int TREES = 1;
const int HILLS = 2;
const int MOUNTAIN = 3;
const int IMPASSABLE_MOUNTAIN = 4;
const int SHALLOW_WATER = 5;
const int DEEP_WATER = 6;
const int PINES = 7;
const int GRASS = 8;
const int TALL_GRASS = 9;
const int FLOWERS = 10;
const int SAND = 11;
const int DIRT = 12;
const int GRAVEL = 13;
const int WHEAT = 14;
const int BEANS = 15;
const int VEGETABLES = 16;
const int BERRIES = 17;
const int FARMLAND = 18;
const int CAMP_GROUND = 19;
const int GARDEN_WHEAT = 25;
const int GARDEN_BEANS = 26;
const int GARDEN_VEGETABLES = 27;
const int DITCH = 28;
const int COPPER_ORE = 20;
const int TIN_ORE = 21;
const int IRON_ORE = 22;
const int GOLD_ORE = 23;
const int SILVER_ORE = 24;

// WorldData.Structure values: what people have built, from the structures texture.
const int S_TENT = 1;
const int S_CAMPFIRE = 2;
const int S_HUT = 3;
const int S_DRYING_RACK = 4;
const int S_STORAGE_PIT = 5;
const int S_SITE = 6;
const int S_WELL = 9;
const int S_DAMAGED_HUT = 10;
const int S_DAMAGED_RACK = 11;
const int S_DAMAGED_PIT = 12;
const int S_DAMAGED_WELL = 13;
const int S_RUIN = 14;
const int S_PEN = 15;
const int S_SHRINE = 16;
const int S_TEMPLE = 17;
const int S_STONES = 18;
const int S_SMELTER = 19;
const int S_KEEP = 22;
const int S_HOUSE = 23;
const int S_STONE_HOUSE = 24;
const int S_STONE_TEMPLE = 25;
const int S_RAM = 26;
const int S_CATAPULT = 27;
const int S_INN = 28;
const int S_CLAMP = 29;
const int S_BARN = 30;
const int S_WATERMILL = 31;
const int S_WINDMILL = 32;
const int S_DOCK = 33;
const int S_SHIP = 34;
const int S_STONE_TIMBER_HOUSE = 35;
// The artisans' workshops (Artisans.WORKSHOPS), in order: a pottery to a smokehouse; then
// the works they grow into (Artisans.WORKS), a pottery works to a curing house.
const int S_POTTERY = 36;
const int S_SMOKEHOUSE = 47;
const int S_CURING_HOUSE = 59;
const int S_BRICKWORKS = 60;
const int S_OIL_PRESS = 61;
const int S_SAWMILL = 62;
const int S_FULLING_MILL = 63;
const int S_HAMMER_MILL = 64;
const int S_HORSE_MILL = 65;
const int S_GREAT_TEMPLE = 66;
const int S_PRIESTS_HOUSE = 67;
const int S_TEMPLE_TOWER = 68;
const int S_GROVE = 69;
const int S_SACRED_POOL = 70;
const int S_CARVED_POLES = 71;
const int S_CAIRN = 72;
const int S_ALTAR = 73;
const int S_BARROW = 74;
const int S_TOMB = 75;
const int S_ROYAL_TOMB = 76;
const int S_FOUNTAIN = 77;
const int S_STATUE = 78;
const int S_MONUMENT = 79;
const int S_ROW_HOUSES = 80;
const int S_STONE_ROW = 81;
const int S_TENEMENT = 82;

// Colours for tiles seen from far away.
const vec3 DITCH_WATER = vec3(0.24, 0.47, 0.62);
const vec3 ASH = vec3(0.30, 0.27, 0.24);
const vec3 FOREST = vec3(0.18, 0.35, 0.17);
const vec3 PINE = vec3(0.12, 0.28, 0.21);
const vec3 DRY_GRASS = vec3(0.78, 0.74, 0.40);
const vec3 WINTER_GRASS = vec3(0.56, 0.55, 0.43);
const vec3 AUTUMN_LEAVES = vec3(0.76, 0.44, 0.16);
const vec3 BARE_BRANCHES = vec3(0.40, 0.35, 0.28);
const vec3 WHEAT_GREEN = vec3(0.47, 0.63, 0.27);
const vec3 WHEAT_GOLD = vec3(0.87, 0.73, 0.33);
const vec3 STUBBLE = vec3(0.70, 0.62, 0.42);
const vec3 LEAF = vec3(0.32, 0.55, 0.27);
const vec3 BUSH = vec3(0.20, 0.38, 0.20);
const vec3 BERRY_RED = vec3(0.78, 0.16, 0.24);
const vec3 HIDE = vec3(0.70, 0.56, 0.38);
const vec3 FIRE = vec3(0.93, 0.50, 0.18);
const vec3 THATCH = vec3(0.80, 0.67, 0.38);
// The roofs of each building look (region times STYLES, plus style), from afar: on the
// grassland thatch, turf, terracotta and reed; in the desert mud, dark mud, whitewash and
// reed mats; in the mountains shingles, turf, slate and shingles.
const vec3 ROOFS[12] = vec3[12](vec3(0.80, 0.67, 0.38), vec3(0.44, 0.50, 0.25), vec3(0.81, 0.42, 0.25),
		vec3(0.87, 0.80, 0.59), vec3(0.73, 0.60, 0.42), vec3(0.57, 0.44, 0.32), vec3(0.89, 0.87, 0.81),
		vec3(0.84, 0.75, 0.51), vec3(0.50, 0.38, 0.26), vec3(0.38, 0.45, 0.24), vec3(0.35, 0.37, 0.42),
		vec3(0.59, 0.43, 0.27));
const vec3 STONE_GREY = vec3(0.62, 0.60, 0.56);
const vec3 ROOF_TILES = vec3(0.64, 0.29, 0.19);
// Flower colours: red, yellow, white and violet.
const vec3 PETALS[4] = vec3[4](vec3(0.86, 0.27, 0.25), vec3(0.96, 0.82, 0.30),
		vec3(0.96, 0.95, 0.90), vec3(0.64, 0.44, 0.84));
// The shades leafy trees turn in autumn, from their darkest leaves to their brightest:
// orange, red and yellow trees.
const vec3 AUTUMN_DARK[3] = vec3[3](vec3(0.45, 0.20, 0.06), vec3(0.40, 0.11, 0.08), vec3(0.48, 0.34, 0.08));
const vec3 AUTUMN_LIGHT[3] = vec3[3](vec3(0.95, 0.60, 0.20), vec3(0.86, 0.34, 0.17), vec3(0.96, 0.82, 0.32));

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

vec3 petal(vec2 seed) {
	return PETALS[min(int(hash(seed) * 4.0), 3)];
}

// How far into autumn (turning leaves, drying grass) and winter (bare branches, snow,
// dull grass) the year is, each from 0 to 1. Both come in over a month, and winter leaves
// over its last month.
float autumn_amount(float m) {
	return smoothstep(5.5, 6.5, m) * (1.0 - smoothstep(8.5, 9.5, m));
}

float winter_amount(float m) {
	return smoothstep(8.5, 9.5, m) * (1.0 - smoothstep(11.0, 12.0, m));
}

// Green ground dries late in the year and dulls in winter, whatever grows on it. Ground
// that isn't green (sand, dirt, gravel, farmland, rock and water) stays as it is.
vec3 seasonal_ground(vec3 ground, float m) {
	float green = smoothstep(0.0, 0.06, ground.g - max(ground.r, ground.b));
	ground = mix(ground, DRY_GRASS, autumn_amount(m) * 0.15 * green);
	return mix(ground, WINTER_GRASS, winter_amount(m) * 0.25 * green);
}

// Leafy forests seen from far away turn in autumn and go bare in winter.
vec3 seasonal_leaves(vec3 leaves, float m) {
	leaves = mix(leaves, AUTUMN_LEAVES * (0.55 + leaves.g), autumn_amount(m) * 0.5);
	return mix(leaves, BARE_BRANCHES, winter_amount(m) * 0.45);
}

// The month each food plant's food ripens (Plants.FOOD).
float ripens(int feature) {
	if (feature == BEANS) {
		return 4.0;
	}
	return feature == VEGETABLES ? 6.0 : 5.0;
}

// Which of a food plant's sprites shows: SPROUT or GREEN while it grows, then RIPE, then
// OVER. A wild plant without food has been gathered, or after its ripening month has lost
// its food for the year. Crops leave the field when they are harvested or spoil, so a crop
// without food is still growing; one sown too late to ripen this year stays a sprout.
int food_stage(int feature, int variant, float m) {
	if ((variant & 1) != 0) {
		return RIPE;
	}
	bool farmed = (variant & 2) != 0;
	bool late = (variant & 4) != 0 || m >= ripens(feature) + 1.0;
	if (late) {
		return farmed ? SPROUT : OVER;
	}
	return (m + 1.0) / (ripens(feature) + 1.0) < 0.5 ? SPROUT : GREEN;
}

// The sprite row drawn flat inside a tile's hexagon, or -1 for none.
int flat_row(int feature, int variant, float m) {
	if (feature == GRASS) {
		return ROW_GRASS;
	} else if (feature == TALL_GRASS) {
		return ROW_TALL_GRASS;
	} else if (feature == FLOWERS) {
		return ROW_FLOWERS;
	} else if (feature == WHEAT || feature == BEANS || feature == VEGETABLES) {
		int first = feature == WHEAT ? ROW_WHEAT : (feature == BEANS ? ROW_BEANS : ROW_VEGETABLES);
		return first + ((variant & 2) != 0 ? 4 : 0) + food_stage(feature, variant, m);
	} else if (feature == GARDEN_WHEAT) {
		return ROW_GARDEN_WHEAT + food_stage(WHEAT, variant, m);
	} else if (feature == GARDEN_BEANS) {
		return ROW_GARDEN_BEANS + food_stage(BEANS, variant, m);
	} else if (feature == GARDEN_VEGETABLES) {
		return ROW_GARDEN_VEGETABLES + food_stage(VEGETABLES, variant, m);
	} else if (feature == DITCH) {
		return ROW_DITCH;
	} else if (feature == TREES || feature == PINES || feature == BERRIES) {
		return ROW_GRASS;  // The ground under trees and bushes.
	} else if (feature == CAMP_GROUND) {
		return ROW_DIRT;  // A camp's trodden ground.
	} else if (feature == FARMLAND) {
		return ROW_FARMLAND;
	} else if (feature == HILLS) {
		return ROW_HILLS;
	} else if (feature == MOUNTAIN) {
		return ROW_MOUNTAIN;
	} else if (feature == IMPASSABLE_MOUNTAIN) {
		return ROW_IMPASSABLE_MOUNTAIN;
	} else if (feature == SAND) {
		return ROW_SAND;
	} else if (feature == DIRT) {
		return ROW_DIRT;
	} else if (feature == GRAVEL) {
		return ROW_GRAVEL;
	} else if (feature == SHALLOW_WATER) {
		return ROW_SHALLOW_WATER;
	} else if (feature == DEEP_WATER) {
		return ROW_DEEP_WATER;
	} else if (feature == COPPER_ORE) {
		return ROW_COPPER_ORE;
	} else if (feature == TIN_ORE) {
		return ROW_TIN_ORE;
	} else if (feature == IRON_ORE) {
		return ROW_IRON_ORE;
	} else if (feature == GOLD_ORE) {
		return ROW_GOLD_ORE;
	} else if (feature == SILVER_ORE) {
		return ROW_SILVER_ORE;
	}
	return -1;
}

// The sprite row of what stands up out of a tile (trees, pines or bushes), or -1.
int standing_row(int feature, int variant) {
	if (feature == TREES) {
		return ROW_TREES + min(variant, 3);
	} else if (feature == PINES) {
		return ROW_PINES + min(variant, 3);
	} else if (feature == BERRIES) {
		return ROW_BERRY_BUSHES + (variant & 1);
	}
	return -1;
}

// The sprite row of a building (a WorldData.Structure), which stands up out of its tile
// like a tree, or -1 for none (gardens and ditches are drawn on the ground).
int building_row(int built) {
	switch (built) {
		case S_CAMPFIRE: return ROW_CAMPFIRE;
		case S_DRYING_RACK: return ROW_DRYING_RACK;
		case S_STORAGE_PIT: return ROW_STORAGE_PIT;
		case S_SITE: return ROW_BUILDING_SITE;
		case S_WELL: return ROW_WELL;
		case S_DAMAGED_HUT: return ROW_HUT_DAMAGED;
		case S_DAMAGED_RACK: return ROW_DRYING_RACK_DAMAGED;
		case S_DAMAGED_PIT: return ROW_STORAGE_PIT_DAMAGED;
		case S_DAMAGED_WELL: return ROW_WELL_DAMAGED;
		case S_RUIN: return ROW_RUIN;
		case S_PEN: return ROW_PEN;
		case S_SHRINE: return ROW_SHRINE;
		case S_STONES: return ROW_STONES;
		case S_SMELTER: return ROW_SMELTER;
		case S_KEEP: return ROW_KEEP;
		case S_RAM: return ROW_RAM;
		case S_CATAPULT: return ROW_CATAPULT;
		case S_CLAMP: return ROW_CLAMP;
		case S_WATERMILL: return ROW_WATERMILL;
		case S_WINDMILL: return ROW_WINDMILL;
		case S_DOCK: return ROW_DOCK;
		case S_SHIP: return ROW_SLIPWAY;
		case S_BRICKWORKS: return ROW_BRICKWORKS;
		case S_OIL_PRESS: return ROW_OIL_PRESS;
		case S_SAWMILL: return ROW_SAWMILL;
		case S_FULLING_MILL: return ROW_FULLING_MILL;
		case S_HAMMER_MILL: return ROW_HAMMER_MILL;
		case S_HORSE_MILL: return ROW_HORSE_MILL;
		case S_GROVE: return ROW_GROVE;
		case S_SACRED_POOL: return ROW_SACRED_POOL;
		case S_CARVED_POLES: return ROW_CARVED_POLES;
		case S_CAIRN: return ROW_CAIRN;
		case S_ALTAR: return ROW_ALTAR;
		case S_BARROW: return ROW_BARROW;
		case S_FOUNTAIN: return ROW_FOUNTAIN;
		case S_STATUE: return ROW_STATUE;
		case S_MONUMENT: return ROW_MONUMENT;
	}
	return -1;
}

// How a tile's building is drawn (see `styles`): its region times STYLES, plus its people's
// style (BuildingStyles.look_of).
int style_at(ivec2 tile) {
	return int(round(texelFetch(styles, tile, 0).r * 255.0));
}

// The building sheets' row (KIND_) of a styled building (BuildingStyles.KINDS), or -1.
int building_kind(int built) {
	switch (built) {
		case S_TENT: return KIND_TENT;
		case S_HUT: return KIND_HUT;
		case S_HOUSE: return KIND_HOUSE;
		case S_STONE_TIMBER_HOUSE: return KIND_STONE_TIMBER_HOUSE;
		case S_STONE_HOUSE: return KIND_STONE_HOUSE;
		case S_TEMPLE: return KIND_TEMPLE;
		case S_STONE_TEMPLE: return KIND_STONE_TEMPLE;
		case S_INN: return KIND_INN;
		case S_BARN: return KIND_BARN;
		case S_GREAT_TEMPLE: return KIND_GREAT_TEMPLE;
		case S_PRIESTS_HOUSE: return KIND_PRIESTS_HOUSE;
		case S_TEMPLE_TOWER: return KIND_TEMPLE_TOWER;
		case S_TOMB: return KIND_TOMB;
		case S_ROYAL_TOMB: return KIND_ROYAL_TOMB;
		case S_ROW_HOUSES: return KIND_ROW_HOUSES;
		case S_STONE_ROW: return KIND_STONE_ROW;
		case S_TENEMENT: return KIND_TENEMENT;
	}
	if (built >= S_POTTERY && built <= S_CURING_HOUSE) {
		return KIND_POTTERY + built - S_POTTERY;
	}
	return -1;
}

// What stood on a burned or ruined tile (see `styles`): a WorldData.Structure, or 0; plus
// FLOODED if a flood damaged it.
int former_at(ivec2 tile) {
	return int(round(texelFetch(styles, tile, 0).g * 255.0));
}

// The row of what's left of a building that isn't styled (`former`, a WorldData.Structure):
// a keep's, a mill's and a dock's own, any other's a ruin.
int ruin_row(int former) {
	switch (former) {
		case S_KEEP: return ROW_KEEP_RUIN;
		case S_WATERMILL: return ROW_MILL_RUIN;
		case S_WINDMILL: return ROW_MILL_RUIN;
		case S_SAWMILL: return ROW_MILL_RUIN;
		case S_FULLING_MILL: return ROW_MILL_RUIN;
		case S_HAMMER_MILL: return ROW_MILL_RUIN;
		case S_HORSE_MILL: return ROW_MILL_RUIN;
		case S_DOCK: return ROW_DOCK_RUIN;
	}
	return ROW_RUIN;
}

// What stands on a tile, from the structures texture.
int built_at(ivec2 tile) {
	return int(round(texelFetch(structures, tile, 0).r * 255.0)) % FLOODED;
}

bool flooded_at(ivec2 tile) {
	return int(round(texelFetch(structures, tile, 0).r * 255.0)) >= FLOODED;
}

// Smooth noise from 0 to 1, for ragged edges.
float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), f.x), f.y);
}

// The strength of this year's drought (x), wet year (y) and hard winter (z) at a map pixel.
vec3 weather_at(vec2 at) {
	vec3 amounts = vec3(0.0);
	if (weather_count == 0) {
		return amounts;
	}
	float wobble = 1.0 + 0.25 * (value_noise(at / 180.0) - 0.5);
	for (int k = 0; k < weather_count; k++) {
		vec4 system = weather[k];
		int kind = int(system.w / 4.0);
		float strength = (system.w - float(kind) * 4.0)
				* (1.0 - smoothstep(WEATHER_FULL, 1.0, length(at - system.xy) / (system.z * wobble)));
		if (kind == 0) {
			amounts.x = max(amounts.x, strength);
		} else if (kind == 1) {
			amounts.y = max(amounts.y, strength);
		} else {
			amounts.z = max(amounts.z, strength);
		}
	}
	return amounts;
}

// The year's weather on a tile's colour: in a drought green turns to straw (except in
// winter), in a wet year it's a little lusher, a hard winter lays deeper snow on the land,
// and floodwater covers a flooded tile.
vec3 with_weather(vec3 color, vec3 amounts, bool water, bool flood, vec2 pixel, float m) {
	float green = smoothstep(0.0, 0.08, color.g - max(color.r, color.b));
	float light = dot(color, vec3(0.3, 0.59, 0.11));
	color = mix(color, PARCHED * (0.6 + 0.8 * light), amounts.x * 0.6 * green * (1.0 - winter_amount(m)));
	color = mix(color, color * vec3(0.92, 1.06, 0.92), amounts.y * 0.5 * green);
	if (!water) {
		color = mix(color, DEEP_SNOW, amounts.z * winter_amount(m) * (0.45 + 0.25 * hash(floor(pixel / 2.0))));
	}
	if (flood) {
		float ripple = 0.93 + 0.07 * sin(TIME * 2.0 + pixel.x * 0.4 + pixel.y * 0.7);
		color = mix(color, FLOODWATER * ripple, 0.8);
	}
	return color;
}

// Which variant a tile shows. Water has two sets of four animation frames instead, and
// half of its tiles are mirrored, so the ripples don't repeat.
int sprite_column(int row, vec2 tile, float time) {
	float pick = hash(tile + 0.37);
	if (row == ROW_SHALLOW_WATER || row == ROW_DEEP_WATER) {
		int frame = int(mod(floor(time * 2.0 + pick * 4.0), 4.0));
		return (fract(pick * 7.0) < 0.5 ? 0 : VARIANTS) + frame;
	}
	if (row == ROW_CAMPFIRE || row == ROW_ALTAR) {
		return int(mod(floor(time * 6.0 + pick * 4.0), 4.0));
	}
	if (row == ROW_CLAMP || row == ROW_BRICKWORKS) {
		return int(mod(floor(time * 2.0 + pick * 4.0), 4.0));
	}
	if (row == ROW_WATERMILL || row == ROW_WINDMILL || (row >= ROW_SAWMILL && row <= ROW_HAMMER_MILL)
			|| row == ROW_FOUNTAIN) {
		return int(mod(floor(time * 4.0 + pick * 4.0), 4.0));
	}
	if (row == ROW_HORSE_MILL) {
		return int(mod(floor(time * 1.5 + pick * 4.0), 4.0));
	}
	return min(int(pick * float(VARIANTS)), VARIANTS - 1);
}

// The column a standing sprite is drawn from: for a building drawn in its people's style
// (tools/draw_tiles.gd STYLED), one of its style's two; else as sprite_column picks.
int building_column(int row, vec2 tile, int look, float time) {
	if (row >= BUILDING) {
		return (look % STYLES) * 2 + (hash(tile + 0.37) < 0.5 ? 0 : 1);
	}
	return sprite_column(row, tile, time);
}

// One pixel of a sprite. `at` is the pixel's place in the sprite's 16 × 24 cell.
vec4 sprite_pixel(int row, int column, vec2 at) {
	if (row >= BUILDING) {
		// From its region's building sheet.
		int region = (row - BUILDING) / REGION_ROWS;
		ivec2 texel = ivec2(column * SPRITE_WIDTH + int(at.x), ((row - BUILDING) % REGION_ROWS) * SPRITE_HEIGHT + int(at.y));
		if (region == 1) {
			return texelFetch(buildings_desert, texel, 0);
		} else if (region == 2) {
			return texelFetch(buildings_alpine, texel, 0);
		}
		return texelFetch(buildings_grassland, texel, 0);
	}
	return texelFetch(sprites, ivec2(column * SPRITE_WIDTH + int(at.x), row * SPRITE_HEIGHT + int(at.y)), 0);
}

// A pixel of a sprite's seasonal layer, as the time of year has left it. Leaves turn and
// fall, snow settles on pines and petals die back, each pixel in its own time.
vec4 seasonal_layer(int row, vec4 layer, vec2 tile, vec2 pixel, float m) {
	float when = hash(pixel * 0.731 + 0.19);
	if (row >= ROW_TREES && row < ROW_TREES + 4) {
		if (when < autumn_amount(m)) {
			int shade = min(int(hash(tile + 5.1) * 3.0), 2);
			float bright = smoothstep(0.2, 0.62, dot(layer.rgb, vec3(0.3, 0.59, 0.11)));
			layer.rgb = mix(AUTUMN_DARK[shade], AUTUMN_LIGHT[shade], bright);
		}
		layer.a *= step(winter_amount(m), when);
	} else if (row >= ROW_PINES && row < ROW_PINES + 4) {
		layer.a *= step(when, winter_amount(m));
	} else if (row == ROW_FLOWERS) {
		layer.a *= step(winter_amount(m), when);
	}
	return layer;
}

// `under` with a sprite's pixel, and its seasonal layer's, drawn over it.
vec3 draw_sprite(int row, int column, vec2 at, vec3 under, vec2 tile, vec2 pixel, float m) {
	vec4 base = sprite_pixel(row, column, at);
	vec3 color = mix(under, base.rgb, base.a);
	if (row == ROW_FLOWERS || (row >= ROW_TREES && row < ROW_PINES + 4)) {
		vec4 layer = seasonal_layer(row, sprite_pixel(row, column + VARIANTS, at), tile, pixel, m);
		color = mix(color, layer.rgb, layer.a);
	}
	return color;
}

// The colour of a whole tile, for when it is too small on screen for sprites.
vec3 far_colour(int feature, int variant, int built, int style, vec3 ground, vec2 cell, float m) {
	bool has_food = (variant & 1) != 0;
	if (built == S_TENT) {
		return mix(ground, HIDE, 0.55);
	}
	if (built == S_CAMPFIRE) {
		return mix(ground, FIRE, 0.6);
	}
	if (built == S_HUT || built == S_TEMPLE || built == S_HOUSE || built == S_STONE_TIMBER_HOUSE || built == S_INN
			|| built == S_BARN || (built >= S_POTTERY && built <= S_CURING_HOUSE) || built == S_PRIESTS_HOUSE
			|| built == S_ROW_HOUSES || built == S_TENEMENT) {
		return mix(ground, ROOFS[clamp(style, 0, 11)], 0.6);  // Its people's roofs, in its region.
	}
	if (built == S_STONE_HOUSE || built == S_STONE_TEMPLE || built == S_GREAT_TEMPLE || built == S_TEMPLE_TOWER
			|| built == S_STONE_ROW) {
		return mix(mix(ground, STONE_GREY, 0.4), ROOF_TILES, 0.35);
	}
	if (built == S_GROVE) {
		return mix(ground, PINE, 0.5);  // Its dark evergreens.
	}
	if (built == S_BARROW) {
		return mix(ground, PINE, 0.3);  // A mound of turf, darker than the grass.
	}
	if (built == S_FOUNTAIN) {
		return mix(ground, DITCH_WATER, 0.35);
	}
	if (built == S_STATUE || built == S_MONUMENT) {
		return mix(ground, STONE_GREY, 0.3);
	}
	if (built == S_SACRED_POOL) {
		return mix(ground, DITCH_WATER, 0.55);
	}
	if (built == S_RUIN) {
		return mix(ground, ASH, 0.3);
	}
	if (built == S_BRICKWORKS) {
		return mix(ground, ROOF_TILES, 0.45);  // Its kilns, and stacks of bricks and tiles.
	}
	if (built == S_STONES || built == S_KEEP || built == S_CAIRN || built == S_ALTAR || built == S_TOMB
			|| built == S_ROYAL_TOMB) {
		return mix(ground, STONE_GREY, built == S_KEEP || built == S_ROYAL_TOMB ? 0.7 : 0.45);
	}
	if (building_row(built) >= 0) {
		return mix(ground, HIDE, 0.35);
	}
	if (feature == TREES) {
		return mix(ground, seasonal_leaves(FOREST, m), 0.25 + 0.15 * float(min(variant, 3)));
	}
	if (feature == PINES) {
		return mix(ground, PINE, 0.27 + 0.15 * float(min(variant, 3)));
	}
	if (feature == TALL_GRASS) {
		return mix(ground, DRY_GRASS, 0.22);
	}
	if (feature == FLOWERS) {
		return mix(ground, petal(cell), 0.16 * (1.0 - winter_amount(m)));
	}
	if (feature == WHEAT || feature == BEANS || feature == VEGETABLES
			|| (feature >= GARDEN_WHEAT && feature <= GARDEN_VEGETABLES)) {
		int crop_feature = feature >= GARDEN_WHEAT ? feature - GARDEN_WHEAT + WHEAT : feature;
		int stage = food_stage(crop_feature, variant, m);
		if (stage == OVER) {
			return mix(ground, STUBBLE, 0.25);
		}
		vec3 crop = crop_feature == WHEAT ? (stage == RIPE ? WHEAT_GOLD : WHEAT_GREEN) : LEAF;
		return mix(ground, crop, stage == RIPE ? 0.55 : 0.35);
	}
	if (feature == DITCH) {
		return mix(ground, DITCH_WATER, 0.4);
	}
	if (feature == BERRIES) {
		return mix(ground, has_food ? mix(BUSH, BERRY_RED, 0.3) : BUSH, 0.45);
	}
	return ground;
}

bool on_map(ivec2 tile, ivec2 tiles) {
	return tile.x >= 0 && tile.y >= 0 && tile.x < tiles.x && tile.y < tiles.y;
}

// The walls of a tile (its code from the walls texture), at `at` in its 16 × 24 sprite box
// (the hexagon in the bottom 16 rows), drawn over `under`: those along its back edges (north-
// west and north-east) when `back`, or else the rest, which stand in front of what's on the
// tile. Each wall stands along the inside of its edge: a palisade of sharpened stakes, or
// stone with battlements; broken-down walls are rubble. A tile at a corner of the walls
// (three edges walled) has a tower there: a wooden one for a palisade, stone for walls. A
// gate (`road` has ROAD_GATE) is an opening in the middle of the tile's walls between two
// towers flying the town's `banner`.
vec3 draw_walls(int code, int road, vec2 at, vec3 under, vec2 tile, bool back, vec3 banner) {
	bool stone = (code & WALL_STONE) != 0;
	bool breached = (code & WALL_BREACHED) != 0;
	float high = breached ? 1.0 : (stone ? STONE_WALL_HIGH : PALISADE_HIGH);
	vec3 color = under;
	vec2 mids[6] = vec2[6](vec2(16.0, 16.0), vec2(12.0, 22.0), vec2(4.0, 22.0), vec2(0.0, 16.0), vec2(4.0, 10.0),
			vec2(12.0, 10.0));
	bool gate = (road & ROAD_GATE) != 0;
	vec2 gate_point = vec2(0.0);
	if (gate) {
		float n = 0.0;
		for (int d = 0; d < 6; d++) {
			if ((code & (1 << d)) != 0) {
				gate_point += mids[d];
				n += 1.0;
			}
		}
		gate_point /= max(n, 1.0);
	}
	// Back to front: the back edges, then the sides, then the front ones.
	int order[6] = int[6](4, 5, 3, 0, 2, 1);
	for (int n = back ? 0 : 2; n < (back ? 2 : 6); n++) {
		int d = order[n];
		if ((code & (1 << d)) == 0) {
			continue;
		}
		bool inside = false;
		bool top = false;
		float row = 0.0;
		if (d == 0 || d == 3) {
			// A wall running north and south, seen from its end: its top, and its south face.
			float x0 = d == 0 ? 16.0 - WALL_THICK : 0.0;
			inside = at.x >= x0 && at.x <= x0 + WALL_THICK && at.y >= 12.0 - high && at.y <= 20.0;
			top = at.y < 20.0 - high;
			row = at.y - (20.0 - high);
		} else {
			// A sloping wall: its foot along the edge, standing `high`, its top a band
			// WALL_THICK deep, into the tile from the edge.
			float foot;
			bool in_range;
			if (d == 1) {
				foot = 24.0 - (at.x - 8.0) * 0.5;
				in_range = at.x >= 8.0;
			} else if (d == 2) {
				foot = 20.0 + at.x * 0.5;
				in_range = at.x <= 8.0;
			} else if (d == 4) {
				foot = 12.0 - at.x * 0.5;
				in_range = at.x <= 8.0;
			} else {
				foot = 8.0 + (at.x - 8.0) * 0.5;
				in_range = at.x >= 8.0;
			}
			// The front edges' walls stand just inside them (above, on screen); the back
			// edges' just below them.
			float base = d == 1 || d == 2 ? foot : foot + WALL_THICK;
			inside = in_range && at.y <= base && at.y >= base - WALL_THICK - high;
			top = at.y < base - high;
			row = at.y - (base - high);
		}
		if (!inside || (gate && length(vec2(at.x, at.y + high * 0.5) - gate_point) < 2.6)) {
			continue;  // Not on this wall, or in the gateway.
		}
		int column = int(floor(at.x));
		float shade = d == 1 || d == 4 ? 0.88 : 1.0;  // Faces turned from the light.
		if (breached) {
			if (hash(floor(at) + tile * 3.1) < 0.4) {
				continue;  // Gaps among the rubble.
			}
			color = RUBBLE * (top ? 1.1 : 0.85);
		} else if (stone) {
			if (top) {
				if (d != 0 && d != 3 && column % 3 == 2) {
					continue;  // A gap in the battlements.
				}
				color = WALL_LIGHT;
			} else {
				int course = int(floor(row));
				color = (course % 3 == 2 || (column + (course / 3) * 2) % 4 == 0) ? WALL_DARK : WALL_FACE * shade;
			}
		} else {
			if (top) {
				if (d != 0 && d != 3 && (column & 1) == 1) {
					continue;  // The stakes' sharpened tips.
				}
				color = STAKE_TOP;
			} else {
				color = ((column & 1) == 0 ? STAKE : STAKE_DARK) * shade;
			}
		}
	}
	if (breached) {
		return color;
	}
	// The gate's towers, either side of the gateway along the wall, each flying the banner.
	if (gate && (gate_point.y < 16.0) == back) {
		vec2 out_dir = normalize(gate_point - vec2(8.0, 16.0));
		vec2 along = vec2(-out_dir.y, out_dir.x);
		for (int g = 0; g < 2; g++) {
			vec2 foot = gate_point + along * (g == 0 ? -3.5 : 3.5);
			float bottom = foot.y + 1.0;
			float roof = bottom - high - (stone ? 4.0 : 3.0);
			float half_width = stone ? 1.5 : 1.0;
			if (abs(at.x - foot.x) <= 0.5 && at.y < roof && at.y >= roof - 4.0) {
				color = at.y < roof - 2.0 && (at.x - foot.x) >= 0.0 ? banner : BANNER_POLE;  // Pole and flag.
				continue;
			}
			if (at.x > foot.x && at.x <= foot.x + 2.5 && at.y < roof - 2.0 && at.y >= roof - 4.0) {
				color = banner;
				continue;
			}
			if (abs(at.x - foot.x) > half_width || at.y > bottom || at.y < roof) {
				continue;
			}
			if (stone) {
				if (!(at.y < roof + 1.0 && int(floor(at.x - foot.x + half_width)) == 1)) {
					color = int(floor(at.y - roof)) % 3 == 2 ? WALL_DARK : (at.x < foot.x ? WALL_LIGHT : WALL_FACE);
				}
			} else {
				color = at.y < roof + 1.5 ? STAKE_DARK : STAKE;
			}
		}
	}
	// A tower at a corner of the walls: on the middle one of three walled edges (not at a
	// gate, which has its own).
	for (int m = 0; m < 6; m++) {
		if (gate) {
			break;
		}
		bool here = (code & (1 << m)) != 0 && (code & (1 << ((m + 1) % 6))) != 0 && (code & (1 << ((m + 5) % 6))) != 0;
		if (!here || (m == 4 || m == 5) != back) {
			continue;
		}
		// The middle of edge m, three pixels in towards the middle of the hexagon.
		vec2 c = mids[m] + normalize(vec2(8.0, 16.0) - mids[m]) * 3.0;
		float half_width = stone ? 2.5 : 2.0;
		float bottom = c.y + 1.5;
		float roof = bottom - high - (stone ? 5.0 : 4.0);
		if (abs(at.x - c.x) > half_width || at.y > bottom || at.y < roof) {
			continue;
		}
		int column = int(floor(at.x - (c.x - half_width)));
		if (stone) {
			if (at.y < roof + 1.0 && column % 2 == 1) {
				continue;  // Its battlements.
			}
			int course = int(floor(at.y - roof));
			color = course % 3 == 2 ? WALL_DARK : (at.x < c.x ? WALL_LIGHT : WALL_FACE);
		} else {
			// A lookout of stakes under a roof of bark.
			color = at.y < roof + 2.0 ? STAKE_DARK : ((column & 1) == 0 ? STAKE : STAKE_DARK);
		}
	}
	return color;
}

// A realm's colour, from the palette.
vec3 realm_colour(int realm) {
	return texelFetch(realm_colours, ivec2(realm, 0), 0).rgb;
}

int realm_at(ivec2 tile) {
	return int(round(texelFetch(realms, tile, 0).r * 255.0));
}

// The tile next to `cell` in `direction` (a HexGrid.Direction): odd rows are shifted right.
ivec2 neighbour_cell(ivec2 cell, int direction) {
	ivec2 even_steps[6] = ivec2[6](ivec2(1, 0), ivec2(0, 1), ivec2(-1, 1), ivec2(-1, 0), ivec2(-1, -1), ivec2(0, -1));
	ivec2 odd_steps[6] = ivec2[6](ivec2(1, 0), ivec2(1, 1), ivec2(0, 1), ivec2(-1, 0), ivec2(0, -1), ivec2(1, -1));
	return cell + ((cell.y & 1) == 1 ? odd_steps[direction] : even_steps[direction]);
}

int road_at(ivec2 tile) {
	return int(round(texelFetch(roads, tile, 0).r * 255.0));
}

int bridge_at(ivec2 tile) {
	return int(round(texelFetch(roads, tile, 0).g * 255.0));
}

int look_at(ivec2 tile) {
	return int(round(texelFetch(roads, tile, 0).b * 255.0));
}

// How far point `p` is from the segment from `a` to `b`.
float to_segment(vec2 p, vec2 a, vec2 b) {
	vec2 ab = b - a;
	float along = clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0);
	return length(p - a - ab * along);
}

// How far point `p` in tile `cell` is from the nearest of the bands a road on the tile draws
// out towards each neighbour with a road (or a town's fire).
float road_distance(ivec2 cell, vec2 local, ivec2 tiles) {
	vec2 middle = vec2(HEX_WIDTH, HEX_HEIGHT) / 2.0;
	vec2 ends[6] = vec2[6](vec2(16.0, 8.0), vec2(12.0, 14.0), vec2(4.0, 14.0), vec2(0.0, 8.0), vec2(4.0, 2.0),
			vec2(12.0, 2.0));
	float nearest = length(local - middle);
	for (int d = 0; d < 6; d++) {
		ivec2 next = neighbour_cell(cell, d);
		if (on_map(next, tiles) && ((road_at(next) & ROAD_KIND) != 0 || built_at(next) == S_CAMPFIRE)) {
			nearest = min(nearest, to_segment(local, middle, ends[d]));
		}
	}
	return nearest;
}

// A road (its `code` from the roads texture) on tile `cell`, at `local` in the tile's 16 × 16
// box, over `under`: a band from the tile's middle towards each neighbour with a road (or a
// town's fire), in the look it bears (`look`, the roads texture's blue channel): its builders'
// style in the region of the land round the tile, each style laying its own kind of road
// (packed earth with ruts, log corduroy, limed earth, ochre earth with reeds; cobbles, dark
// setts with tar, fitted paving with kerbs and drains, slabs), the desert marking its tracks
// with cairns and the mountains keeping dry-stone walls along them; and where none is
// recorded, as its kind alone. Over deep water it's a bridge (`bridge`, from the roads
// texture's green channel): a deck with a rail in its builders' style, on stone kerbs where it
// rests on piers, or a stone bridge's deck.
vec3 draw_road(int code, int bridge, int look, ivec2 cell, vec2 local, vec3 under, ivec2 tiles, vec2 pixel) {
	int kind = code & ROAD_KIND;
	int over = bridge & BRIDGE_KIND;
	int style = look > 0 ? (look - 1) % STYLES : 0;
	int region = look > 0 ? (look - 1) / STYLES : 0;
	float half_width = kind == 2 || over != 0 ? 3.0 : 2.5;
	float nearest = road_distance(cell, local, tiles);
	if (nearest > half_width) {
		return under;
	}
	if (over == 1 || over == 2) {
		// Planks across the way, laid end to end, and a rail in the builders' style.
		vec3 timber = BRIDGE_TIMBER * (0.9 + hash(floor((pixel.x + pixel.y) / 2.0) + vec2(cell)) * 0.2);
		vec3 rail = BRIDGE_RAIL;
		if (style == 1) {
			timber = mix(timber, ROAD_TAR, 0.5);  // Tarred logs.
			rail = ROAD_TAR;
		} else if (style == 2) {
			rail = ROAD_LIME;  // Whitewashed rails.
		} else if (style == 3) {
			timber = mix(timber, ROAD_OCHRE, 0.4);
			rail = ROAD_REED;  // Rails covered in reeds.
		}
		if (nearest > half_width - (over == 2 ? 0.8 : 0.5)) {
			return over == 2 ? ROAD_MORTAR : rail;
		}
		float plank = fract((pixel.x - pixel.y) / 3.0);
		return plank < 0.25 ? mix(timber, rail, 0.35) : timber;
	}
	if (over == 3) {
		kind = 2;
	}
	if (kind == 1) {
		vec3 earth = mix(under, ROAD_DIRT, 0.8);
		if (region == 1) {
			earth = mix(earth, ROAD_SAND, 0.6);  // A track over the sand.
		} else if (region == 2) {
			earth = mix(earth, ROAD_ROCK, 0.5);
		}
		if (style == 1) {
			// Log corduroy over wet ground: logs laid across the way, tarred.
			return fract((pixel.x - pixel.y) / 2.5) < 0.6 ? mix(earth, ROAD_TAR, 0.55) : earth;
		}
		if (style == 2) {
			earth = mix(earth, ROAD_LIME, 0.35);  // Beaten earth, limed.
		} else if (style == 3) {
			earth = mix(earth, ROAD_OCHRE, 0.4);
		}
		bool kerb = nearest > half_width - 0.6;
		if (kerb && region == 2) {
			return mix(WALL_DARK, WALL_FACE, hash(floor(pixel) + vec2(cell)));  // Retaining walls.
		}
		if (kerb && region == 1 && fract((pixel.x + pixel.y) / 4.0) < 0.3) {
			return mix(ROAD_RUT, WALL_DARK, 0.5);  // Cairns marking the track.
		}
		if (kerb && style == 2) {
			return ROAD_LIME;  // Lime kerbs.
		}
		if (kerb && style == 3) {
			return ROAD_REED;  // Reeds along the edges.
		}
		return abs(nearest - half_width * 0.45) < 0.5 ? mix(earth, ROAD_RUT, 0.7) : earth;
	}
	vec3 stone = ROAD_STONE;
	vec3 joint = ROAD_MORTAR;
	float cell_size = 3.0;
	if (style == 1) {
		stone = mix(ROAD_STONE, ROAD_TAR, 0.45);  // Dark setts.
		joint = ROAD_TAR;
		cell_size = 2.0;
	} else if (style == 2) {
		stone = ROAD_PAVING;  // Fitted paving.
		cell_size = 4.0;
	} else if (style == 3) {
		stone = mix(ROAD_STONE, ROAD_OCHRE, 0.3);  // Slabs.
		cell_size = 5.0;
	}
	if (region == 1) {
		stone = mix(stone, ROAD_SAND, 0.4);
	} else if (region == 2) {
		stone = mix(stone, ROAD_ROCK, 0.4);
	}
	vec3 cobble = stone * (0.94 + hash(floor(pixel / cell_size)) * 0.12);
	float stagger = style == 2 ? 0.0 : 1.5 * floor(pixel.x / cell_size);
	if (fract(pixel.x / cell_size) * cell_size < 1.0 || fract((pixel.y + stagger) / cell_size) * cell_size < 1.0
			|| nearest > half_width - 0.8) {
		cobble = joint;  // Between the stones, and the kerb.
	}
	if (style == 2 && region != 1 && nearest > half_width - 0.8) {
		cobble = fract((pixel.x + pixel.y) / 2.0) < 0.5 ? ROAD_DRAIN : ROAD_LIME;  // Kerb and drain.
	}
	return cobble;
}

// The piers left where a stone bridge was lost, on tile `cell` at `local`: a stub of masonry
// in the tile's middle, its stones outlined, over the water.
vec3 draw_piers(ivec2 cell, vec2 local, vec3 under) {
	vec2 middle = vec2(HEX_WIDTH, HEX_HEIGHT) / 2.0;
	float out_from = length(local - middle);
	if (out_from > 3.2) {
		return under;
	}
	if (out_from > 2.4) {
		return mix(under, WALL_DARK, 0.7);  // The water in their shadow.
	}
	return (WALL_FACE * (0.92 + hash(floor(local / 1.5) + vec2(cell)) * 0.16));
}

// Whether a sprite's pixel is a banner's red (a keep's flag), to fly the town's colour.
bool is_banner(vec3 color) {
	return color.r > 0.45 && color.g < 0.2 && color.b < 0.2;
}

// The edge of its tile a point is nearest (a HexGrid.Direction), and how far from it it is,
// in the measure tile_at uses, from its place `local` in the tile's 16 × 16 box.
int nearest_edge(vec2 local, out float gap) {
	vec2 q = local - vec2(HEX_WIDTH, HEX_HEIGHT) / 2.0;
	float gaps[6] = float[6](8.0 - q.x, 8.0 - q.y - q.x * 0.5, 8.0 - q.y + q.x * 0.5, 8.0 + q.x, 8.0 + q.y + q.x * 0.5,
			8.0 + q.y - q.x * 0.5);
	int nearest = 0;
	for (int d = 1; d < 6; d++) {
		if (gaps[d] < gaps[nearest]) {
			nearest = d;
		}
	}
	gap = gaps[nearest];
	return nearest;
}

// The tile that a point on the map (in pixels) is in. `local` gets the point's place in
// that tile's 16 × 16 box. The point is in a tile of the row whose band it is in, or in
// the bottom point of a tile in the row above: whichever it reaches less far out of.
ivec2 tile_at(vec2 point, out vec2 local) {
	float row = floor(point.y / ROW_STEP);
	ivec2 best = ivec2(0);
	float best_reach = 1e9;
	local = vec2(0.0);
	for (int k = 0; k < 2; k++) {
		float y = row - float(k);
		float shift = mod(y, 2.0) * HEX_WIDTH / 2.0;
		float x = floor((point.x - shift) / HEX_WIDTH);
		vec2 corner = vec2(x * HEX_WIDTH + shift, y * ROW_STEP);
		vec2 offset = abs(point - corner - vec2(HEX_WIDTH, HEX_HEIGHT) / 2.0);
		// HEX_WIDTH / 2 on the tile's edge, less inside it.
		float reach = max(offset.x, offset.y + offset.x * 0.5);
		if (reach < best_reach) {
			best_reach = reach;
			best = ivec2(int(x), int(y));
			local = point - corner;
		}
	}
	return best;
}

void fragment() {
	ivec2 tiles = textureSize(TEXTURE, 0);
	vec2 map_pixels = vec2(float(tiles.x) * HEX_WIDTH + (tiles.y > 1 ? HEX_WIDTH / 2.0 : 0.0),
			float(tiles.y - 1) * ROW_STEP + HEX_HEIGHT);
	vec2 map_pos = UV * map_pixels;
	// Sprites fade in once a tile is 8 to 14 screen pixels across.
	float tile_pixels = HEX_WIDTH / max(fwidth(map_pos.x), 0.0001);
	float detail = smoothstep(8.0, 14.0, tile_pixels);

	// Everything in a map pixel belongs to the tile its centre is in, so the hexagons'
	// edges are crisp pixel steps.
	vec2 pixel = floor(map_pos) + 0.5;
	vec2 p;
	ivec2 cell = tile_at(pixel, p);
	if (!on_map(cell, tiles)) {
		COLOR = vec4(0.0);  // Past the ragged ends of the rows.
	} else {
		vec4 data = texelFetch(TEXTURE, cell, 0);
		int code = int(round(data.a * 255.0));
		int feature = code % 32;
		int variant = code / 32;
		vec3 ground = seasonal_ground(data.rgb, month);
		vec3 color = far_colour(feature, variant, built_at(cell), style_at(cell), ground, vec2(cell), month);
		int far_road = road_at(cell) & ROAD_KIND;
		if (far_road != 0) {
			color = mix(color, far_road == 2 ? ROAD_STONE : ROAD_DIRT, 0.55);
		}
		int cell_walls = int(round(texelFetch(walls, cell, 0).r * 255.0));
		if ((cell_walls & 63) != 0) {
			color = mix(color, (cell_walls & WALL_STONE) != 0 ? WALL_FACE : STAKE_DARK,
					(cell_walls & WALL_BREACHED) != 0 ? 0.25 : 0.6);
		}
		if (detail > 0.0) {
			vec3 near = ground;
			int row = flat_row(feature, variant, month);
			if (row >= 0) {
				int column = sprite_column(row, vec2(cell), TIME);
				vec2 at = vec2(p.x, p.y + HEADROOM);
				if ((row == ROW_SHALLOW_WATER || row == ROW_DEEP_WATER) && hash(vec2(cell) + 0.71) < 0.5) {
					at.x = HEX_WIDTH - at.x;  // Mirrored.
				}
				near = draw_sprite(row, column, at, near, vec2(cell), pixel, month);
			}
			int cell_road = road_at(cell);
			int cell_bridge = bridge_at(cell);
			if ((cell_road & ROAD_KIND) != 0) {
				near = draw_road(cell_road, cell_bridge, look_at(cell), cell, p, near, tiles, pixel);
			} else if ((cell_bridge & BRIDGE_RUIN) != 0) {
				near = draw_piers(cell, p, near);
			}
			// Trees, pines and bushes from the tiles whose sprites reach this pixel: those
			// in up to three rows, back to front.
			float last_row = floor((pixel.y + HEADROOM) / ROW_STEP);
			for (int k = 2; k >= 0; k--) {
				float y = last_row - float(k);
				float shift = mod(y, 2.0) * HEX_WIDTH / 2.0;
				float x = floor((pixel.x - shift) / HEX_WIDTH);
				ivec2 tile = ivec2(int(x), int(y));
				vec2 at = pixel - vec2(x * HEX_WIDTH + shift, y * ROW_STEP - HEADROOM);
				if (at.y < 0.0 || at.y >= float(SPRITE_HEIGHT) || !on_map(tile, tiles)) {
					continue;
				}
				int tile_code = int(round(texelFetch(TEXTURE, tile, 0).a * 255.0));
				int built = built_at(tile);
				int standing = standing_row(tile_code % 32, tile_code / 32);
				int state = 0;
				if (standing < 0 || built == S_CLAMP) {
					standing = building_row(built);  // (A charcoal clamp stands in a clearing among the trees.)
					int kind = building_kind(built);
					if (built == S_RUIN || (built >= S_DAMAGED_HUT && built <= S_DAMAGED_WELL)) {
						// Burned, flooded or ruined: drawn as what stood there, if that's known.
						int former = former_at(tile);
						kind = building_kind(former % FLOODED);
						if (kind >= 0) {
							state = built == S_RUIN ? STATE_RUINED : (former >= FLOODED ? STATE_FLOODED : STATE_DAMAGED);
						} else if (built == S_RUIN) {
							standing = ruin_row(former % FLOODED);
						}
					}
					if (kind >= 0) {
						// From its region's building sheet (see BUILDING).
						standing = BUILDING + (style_at(tile) / STYLES) * REGION_ROWS + kind;
					}
				}
				int wall_code = int(round(texelFetch(walls, tile, 0).r * 255.0));
				// The town's banner: its realm's colour (or a plain one, for no one's land).
				vec3 banner = vec3(0.9, 0.88, 0.8);
				if (built == S_CAMPFIRE || built == S_KEEP || (wall_code & 63) != 0) {
					int realm = realm_at(tile);
					if (realm > 0) {
						banner = realm_colour(realm);
					}
				}
				int tile_road = (wall_code & 63) != 0 ? road_at(tile) : 0;
				if ((wall_code & 63) != 0) {
					near = draw_walls(wall_code, tile_road, at, near, vec2(tile), true, banner);
				}
				if (standing >= 0) {
					int column = building_column(standing, vec2(tile), style_at(tile), TIME) + state * STATE_COLUMNS;
					if (standing == ROW_KEEP) {
						// Its banner in the town's colour.
						vec4 base = sprite_pixel(standing, column, at);
						if (is_banner(base.rgb)) {
							base.rgb = banner * (base.r > 0.6 ? 1.0 : 0.72);
						}
						near = mix(near, base.rgb, base.a);
					} else {
						near = draw_sprite(standing, column, at, near, vec2(tile), pixel, month);
					}
				}
				if (built == S_CAMPFIRE) {
					// A banner on a pole beside the fire.
					if (at.x >= 12.5 && at.x < 13.5 && at.y >= 6.0 && at.y < 18.0) {
						near = BANNER_POLE;
					} else if (at.x >= 13.5 && at.x < 16.0 && at.y >= 6.0 && at.y < 9.0) {
						near = banner * (at.y < 8.0 ? 1.0 : 0.75);
					}
				}
				if ((wall_code & 63) != 0) {
					near = draw_walls(wall_code, tile_road, at, near, vec2(tile), false, banner);
				}
			}
			color = mix(color, near, detail);
		}
		color = with_weather(color, weather_at(pixel), feature == SHALLOW_WATER || feature == DEEP_WATER,
				flooded_at(cell), pixel, month);
		int realm = show_borders ? realm_at(cell) : 0;
		if (realm > 0) {
			// A realm's land is lightly tinted in its colour (more so from far away), with a
			// line in its colour along the edges it shares with another realm's land, or no
			// one's (but not along water: its land runs down to it). The line is smooth from
			// afar, and at least about a screen pixel wide.
			vec3 tint = realm_colour(realm);
			color = mix(color, tint, mix(0.14, 0.06, detail));
			float width = clamp(1.6 * fwidth(map_pos.x), 1.6, 5.0);
			float gap;
			int edge = nearest_edge(p + (map_pos - pixel), gap);
			ivec2 across = neighbour_cell(cell, edge);
			if (gap <= width && on_map(across, tiles)) {
				int other = realm_at(across);
				int across_feature = int(round(texelFetch(TEXTURE, across, 0).a * 255.0)) % 32;
				if (other != realm && !(other == 0 && (across_feature == SHALLOW_WATER || across_feature == DEEP_WATER))) {
					color = mix(color, tint * (gap < width * 0.5 ? 0.62 : 1.0), 0.85);
				}
			}
		}
		COLOR = vec4(color, 1.0);
	}
}
