shader_type canvas_item;

// Draws the wild animals for AnimalLayer: one 16 × 16 square per animal slot, placed and
// given its frame from the animal's texel in animal_data:
// - r: the tile it walked from, g: the tile it's on, b: the day the walk began;
// - a: its look: sprite row (bits 0-3), pose (4-5: standing, walking, grazing, lying),
//   facing left (6), young (7), a number (8-15) that sets where in its tile it stands,
//   and, for people, what is laid over them (16-20: a row of gear_sprites plus one, or 0),
//   whether they're sitting in it (21: in a boat) and whether they're sick (22: drawn pale
//   and greenish). Negative for an empty slot.
// For people (`extras`), a second texture holds a texel each (PeopleLayer.extra_code): the
// row of gear_sprites plus one of their armour (bits 0-4) and of their shield (5-9), the
// colour of their clothes (10-13: an index of CLOTH, 0 for the hides they're drawn in),
// and for someone manning their town's walls the edge of their tile they stand on, plus
// one (14-16), and whether the walls are stone (17): they're drawn on top of the wall
// there (see terrain.gdshader's draw_walls), along it.
// Armour goes over the body and under what they hold; the shield goes over everything.
// Frames are cells of art/animals.png (tools/draw_animals.gd): standing, two walking
// frames, grazing and lying down, then the young standing, walking and lying down.
// PeopleLayer draws people with it too, from art/people.png, laying the gear they carry
// (art/gear.png, the same frames) over them. Someone in a boat is drawn sitting, and the
// boat's frame (paddling, fishing, resting) follows their pose.

uniform sampler2D animal_data : filter_nearest;
uniform sampler2D animal_sprites : filter_nearest;
uniform sampler2D gear_sprites : filter_nearest;
uniform sampler2D extra_data : filter_nearest;
uniform bool extras = false;
// For people (`indoors`): what's built on each tile (the terrain's structures texture, as
// terrain.gdshader reads it), so that someone who has gone into a building with a roof
// (WorldData.INDOORS) isn't drawn till they come out, unless they're up on a town's walls.
uniform sampler2D structures : filter_nearest;
uniform bool indoors = false;
const int FLOODED = 128;
// The time in days, with the fraction of the current day.
uniform float now = 0.0;
// Days a walk from one tile to the next takes (Wildlife.TURN_DAYS).
uniform float step_days = 3.0;
uniform int map_width = 1;
// How much the animals show: none when zoomed far out.
uniform float fade = 1.0;

const int DATA_WIDTH = 256;
// The size of a sprite's square cell, in pixels (ShipLayer's are bigger), and how far below
// the middle of a sprite its feet are (or a ship's waterline).
uniform int cell = 16;
uniform float feet = 5.5;
const int STAND = 0;
const int WALK = 1;
const int GRAZE = 2;
const int LIE = 3;
// Dyes, by index: none (0), undyed wool and linen, then the peoples' colours.
const vec3 CLOTH[16] = vec3[16](vec3(0.0), vec3(0.86, 0.82, 0.70), vec3(0.62, 0.16, 0.12), vec3(0.74, 0.30, 0.22),
		vec3(0.22, 0.34, 0.58), vec3(0.15, 0.21, 0.42), vec3(0.82, 0.68, 0.22), vec3(0.26, 0.48, 0.24),
		vec3(0.46, 0.46, 0.20), vec3(0.42, 0.20, 0.44), vec3(0.20, 0.18, 0.18), vec3(0.92, 0.90, 0.84),
		vec3(0.80, 0.44, 0.16), vec3(0.18, 0.46, 0.46), vec3(0.50, 0.20, 0.14), vec3(0.42, 0.60, 0.76));
// The colours people.png draws clothes in (tools/draw_people.gd HIDE and DRESS): a man's
// light, mid and dark hide, then a woman's.
const vec3 HIDES[6] = vec3[6](vec3(178.0, 134.0, 88.0) / 255.0, vec3(150.0, 108.0, 68.0) / 255.0,
		vec3(104.0, 72.0, 44.0) / 255.0, vec3(196.0, 154.0, 104.0) / 255.0, vec3(166.0, 124.0, 80.0) / 255.0,
		vec3(118.0, 84.0, 52.0) / 255.0);
const float CLOTH_SHADES[3] = float[3](1.2, 1.0, 0.72);

varying flat ivec2 frame;
varying flat int mirrored;
varying flat ivec2 gear_frame;
varying flat int sickly;
varying flat ivec2 armour_frame;
varying flat ivec2 shield_frame;
varying flat int cloth;

// Whether a WorldData.Structure is a building with a roof to go in under (WorldData.INDOORS:
// huts, houses, temples, the keep, inns, barns and mills).
bool roofed(int built) {
	return built == 3 || built == 17 || built == 22 || built == 23 || built == 24 || built == 25 || built == 28
			|| built == 30 || built == 31 || built == 32;
}

// The middle of a tile in pixels, as in HexGrid.center.
vec2 tile_center(float tile) {
	int i = int(tile);
	int y = i / map_width;
	int x = i - y * map_width;
	return vec2(float(x) * 16.0 + float(y & 1) * 8.0 + 8.0, float(y) * 12.0 + 8.0);
}

void vertex() {
	vec4 data = texelFetch(animal_data, ivec2(INSTANCE_ID % DATA_WIDTH, INSTANCE_ID / DATA_WIDTH), 0);
	bool inside = false;
	if (indoors && data.a >= 0.0 && now - data.b >= step_days) {
		int at = int(data.g);
		int built = int(round(texelFetch(structures, ivec2(at % map_width, at / map_width), 0).r * 255.0)) % FLOODED;
		int extra = extras ? int(texelFetch(extra_data, ivec2(INSTANCE_ID % DATA_WIDTH, INSTANCE_ID / DATA_WIDTH), 0).r) : 0;
		inside = roofed(built) && ((extra >> 14) & 7) == 0;
	}
	if (data.a < 0.0 || fade <= 0.0 || inside) {
		VERTEX = vec2(0.0);  // Nothing to draw: an empty slot, zoomed too far out, or gone indoors.
		frame = ivec2(0);
		mirrored = 0;
		gear_frame = ivec2(-1);
		sickly = 0;
		armour_frame = ivec2(-1);
		shield_frame = ivec2(-1);
		cloth = 0;
	} else {
		int look = int(data.a);
		int row = look & 15;
		int pose = (look >> 4) & 3;
		bool young = (look & 128) != 0;
		int spread = (look >> 8) & 255;
		int gear_row = ((look >> 16) & 31) - 1;
		bool seated = (look & 2097152) != 0;
		sickly = (look & 4194304) != 0 ? 1 : 0;
		vec2 from = tile_center(data.r);
		vec2 to = tile_center(data.g);
		float t = clamp((now - data.b) / step_days, 0.0, 1.0);
		// Walking while on the way, and standing once there until its next turn.
		if (t < 1.0 && data.r != data.g) {
			pose = WALK;
		} else if (pose == WALK) {
			pose = STAND;
		}
		int column = 0;
		if (pose == WALK) {
			column = young ? 6 : 1 + int(mod(floor(TIME * 5.0 + float(spread)), 2.0));
		} else if (pose == GRAZE) {
			column = young ? 5 : 3;
		} else if (pose == LIE) {
			column = young ? 7 : 4;
		} else {
			column = young ? 5 : 0;
		}
		// In a boat they sit, whatever they're doing; the boat over them shows it.
		int body = seated ? (young ? 7 : 4) : column;
		frame = ivec2(body * cell, row * cell);
		gear_frame = gear_row >= 0 ? ivec2(column * cell, gear_row * cell) : ivec2(-1);
		armour_frame = ivec2(-1);
		shield_frame = ivec2(-1);
		cloth = 0;
		if (extras) {
			int extra = int(texelFetch(extra_data, ivec2(INSTANCE_ID % DATA_WIDTH, INSTANCE_ID / DATA_WIDTH), 0).r);
			int armour_row = (extra & 31) - 1;
			int shield_row = ((extra >> 5) & 31) - 1;
			armour_frame = armour_row >= 0 ? ivec2(body * cell, armour_row * cell) : ivec2(-1);
			shield_frame = shield_row >= 0 ? ivec2(body * cell, shield_row * cell) : ivec2(-1);
			cloth = (extra >> 10) & 15;
		}
		mirrored = (look & 64) != 0 ? 1 : 0;
		vec2 offset = vec2((float((spread >> 1) & 7) - 3.5) * 1.8, (float((spread >> 4) & 3) - 1.5) * 2.0);
		if (extras) {
			int extra = int(texelFetch(extra_data, ivec2(INSTANCE_ID % DATA_WIDTH, INSTANCE_ID / DATA_WIDTH), 0).r);
			int wall = ((extra >> 14) & 7) - 1;
			if (wall >= 0) {
				// On the walls: on the top of the wall along that edge of their tile (the middle
				// of the edge, a little way in), spread along it, and up by its height.
				vec2 middles[6] = vec2[6](vec2(7.25, 0.0), vec2(4.0, 5.25), vec2(-4.0, 5.25), vec2(-7.25, 0.0),
						vec2(-4.0, -4.5), vec2(4.0, -4.5));
				vec2 along[6] = vec2[6](vec2(0.0, 1.0), vec2(-0.89, 0.45), vec2(-0.89, -0.45), vec2(0.0, -1.0),
						vec2(0.89, -0.45), vec2(0.89, 0.45));
				float high = (extra & 131072) != 0 ? 5.0 : 4.0;
				offset = middles[wall] + along[wall] * (float((spread >> 1) & 7) - 3.5) * 0.8 - vec2(0.0, high);
			}
		}
		// The square starts out centred on the map's origin: move it to where the animal
		// is, with its feet on that point.
		VERTEX += mix(from, to, t) + offset - vec2(0.0, feet);
	}
}

void fragment() {
	vec2 uv = UV;
	if (mirrored == 1) {
		uv.x = 1.0 - uv.x;
	}
	ivec2 local = ivec2(min(floor(uv * float(cell)), vec2(float(cell - 1))));
	vec4 color = texelFetch(animal_sprites, frame + local, 0);
	if (cloth > 0) {
		// Woven and dyed cloth: the hide colours take the cloth's, keeping their shading.
		for (int k = 0; k < 6; k++) {
			if (distance(color.rgb, HIDES[k]) < 0.01) {
				color.rgb = min(CLOTH[cloth] * CLOTH_SHADES[k % 3], vec3(1.0));
				break;
			}
		}
	}
	if (sickly == 1) {
		float light = dot(color.rgb, vec3(0.3, 0.59, 0.11));
		color.rgb = mix(color.rgb, vec3(light) * vec3(0.86, 1.0, 0.72), 0.6);
	}
	if (armour_frame.x >= 0) {
		vec4 armour = texelFetch(gear_sprites, armour_frame + local, 0);
		color = vec4(mix(color.rgb, armour.rgb, armour.a), max(color.a, armour.a));
	}
	if (gear_frame.x >= 0) {
		vec4 gear = texelFetch(gear_sprites, gear_frame + local, 0);
		color = vec4(mix(color.rgb, gear.rgb, gear.a), max(color.a, gear.a));
	}
	if (shield_frame.x >= 0) {
		vec4 shield = texelFetch(gear_sprites, shield_frame + local, 0);
		color = vec4(mix(color.rgb, shield.rgb, shield.a), max(color.a, shield.a));
	}
	COLOR = vec4(color.rgb, color.a * fade);
}
