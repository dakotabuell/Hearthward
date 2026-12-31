#pragma once
// The map's hexagons as the GDScript sees them (world/path_finder.gd, world/people.gd):
// tiles by index, row by row, `width` to a row, odd rows shifted half a tile right; six
// neighbours a tile in HexGrid.Direction order (east, south-east, south-west, west,
// north-west, north-east), -1 off the map; a WorldData.Terrain byte a tile; and, where
// buildings matter, a WorldData.Structure byte a tile, with which of them are solid
// (WorldData.SOLID, by Structure): ones that can be gone into, but not through. Over deep water, a
// bridge (WorldData.bridges, a byte a tile, of which the low bits are Bridges.KIND) lets those who
// wade shallow water step on (can_enter).

#include <cstdint>
#include <cstdlib>

namespace simcore {

struct HexMap {
	const uint8_t *terrain = nullptr;
	const int32_t *neighbours = nullptr;
	const uint8_t *structure = nullptr;
	const uint8_t *solid = nullptr;
	const uint8_t *bridges = nullptr;  // WorldData.bridges, where they matter.
	int32_t bridge_kind = 3;
	int32_t wading = 4;  // The bit, in `access`, of shallow water (WorldData.Terrain.SHALLOW_WATER).
	int32_t width = 1;
	int32_t tiles = 0;

	bool has(int32_t i) const { return i >= 0 && i < tiles; }

	// Whether someone who can go on `access` (bits of WorldData.Terrain) can step on tile `i`:
	// on its terrain, or over a bridge, which only those who can wade shallow water cross.
	bool can_enter(int32_t i, int32_t access) const {
		return ((access >> terrain[i]) & 1) == 1
				|| (bridges != nullptr && (bridges[i] & bridge_kind) != 0 && ((access >> wading) & 1) == 1);
	}

	// Whether someone who can go on `access`, making for `goal`, can step on tile `i` on the
	// way: they can step on it, and no solid building stands there, unless it's where they're
	// going (WorldData.passable).
	bool can_pass(int32_t i, int32_t access, int32_t goal) const {
		return can_enter(i, access) && (i == goal || structure == nullptr || solid[structure[i]] == 0);
	}

	// The number of steps between two tiles (PathFinder.distance).
	int32_t distance(int32_t a, int32_t b) const {
		const int32_t ay = a / width;
		const int32_t by = b / width;
		const int32_t dq = axial_q(a, ay) - axial_q(b, by);
		const int32_t dr = ay - by;
		return (std::abs(dq) + std::abs(dr) + std::abs(dq + dr)) / 2;
	}

	// The neighbour of `here` nearest `goal` that someone who can go on `access` can step
	// onto on the way there, if it's nearer than `here`, or -1 (People._closer).
	int32_t closer(int32_t here, int32_t goal, int32_t access) const {
		static constexpr int32_t STEPS_Q[6] = { 1, 0, -1, -1, 0, 1 };
		static constexpr int32_t STEPS_R[6] = { 0, 1, 1, 0, -1, -1 };
		const int32_t hy = here / width;
		const int32_t gy = goal / width;
		const int32_t dq = axial_q(goal, gy) - axial_q(here, hy);
		const int32_t dr = gy - hy;
		int32_t best = -1;
		int32_t best_distance = (std::abs(dq) + std::abs(dr) + std::abs(dq + dr)) / 2;
		for (int32_t direction = 0; direction < 6; direction++) {
			const int32_t sq = dq - STEPS_Q[direction];
			const int32_t sr = dr - STEPS_R[direction];
			const int32_t distance = (std::abs(sq) + std::abs(sr) + std::abs(sq + sr)) / 2;
			if (distance >= best_distance) {
				continue;
			}
			const int32_t next = neighbours[here * 6 + direction];
			if (next >= 0 && can_pass(next, access, goal)) {
				best_distance = distance;
				best = next;
			}
		}
		return best;
	}

	// How the left-and-right position on screen changes from tile `a` to tile `b`, in half
	// tiles (People._walk turns walkers to face the way they go).
	int32_t screen_dx(int32_t a, int32_t b) const {
		return ((b % width) * 2 + ((b / width) & 1)) - ((a % width) * 2 + ((a / width) & 1));
	}

private:
	int32_t axial_q(int32_t i, int32_t y) const { return i - y * width - (y - (y & 1)) / 2; }
};

} // namespace simcore
