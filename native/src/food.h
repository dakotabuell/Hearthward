#pragma once
// The food the land holds, as the GDScript works it out (People.forage_at_grown,
// People.fish_at_grown, Wildlife.forage_capacity and _forage_left), and a town's looks at a
// few places at random for someone to fetch it from (Towns._look_for_food). The arithmetic
// is done in the same order, in doubles, from the same floats, so the two agree to the bit;
// the build turns off fused multiply-adds (CMakeLists.txt) for the same reason.

#include "hex_map.h"

#include <cstdint>
#include <vector>

namespace simcore {

// The rules (world/native.gd sends them).
struct FoodRules {
	std::vector<double> forage_share;  // Humans.FORAGE, by WorldData.Vegetation.
	std::vector<double> plant_forage;  // Wildlife.PLANT_FORAGE, by WorldData.Vegetation.
	std::vector<double> ground_forage;  // Wildlife.GROUND_FORAGE, by WorldData.Terrain.
	double forage_days = 0.0;
	double fish_days = 0.0;
	double shallow_fish = 0.0;
	double deep_fish = 0.0;
	double drought_fish = 0.0;
	double regrowth_days = 1.0;
	int32_t shallow_water = 0;
	int32_t deep_water = 0;
	int32_t weather_grid = 1;  // Weather.GRID.
	int32_t looks = 0;  // Towns.LOOKS.
	std::vector<int32_t> look_jobs;  // Towns.FOOD_LOOKS.
	std::vector<int32_t> look_rolls;  // Towns.FOOD_ROLLS.
	int32_t forage_job = 0;  // Towns.Job.FORAGE.
};

// The land's arrays (WorldData, Weather), a value a tile; the weather's by grid square, and
// empty in an ordinary year.
struct FoodMap {
	HexMap hex;
	const uint8_t *vegetation = nullptr;
	const float *fertility = nullptr;
	const float *forage = nullptr;
	const float *forage_grown = nullptr;
	const float *growth = nullptr;
	const float *dry = nullptr;
	int32_t grid_width = 0;
};

// People.forage_at_grown and People.fish_at_grown.
double forage_at(const FoodRules &rules, const FoodMap &map, int32_t i, double grown);
double fish_at(const FoodRules &rules, const FoodMap &map, int32_t i, double grown);

// Whether a place is taken (Towns._claimed).
class Claims {
public:
	virtual ~Claims() = default;
	virtual bool taken(int32_t place, int64_t day) const = 0;
};

// A town's places of one kind (Towns._shore, _forage or _waters).
struct Places {
	const int32_t *tiles = nullptr;
	int64_t count = 0;
};

// Towns._look_for_food: the best of LOOKS places of each kind (`lists`, in the order of
// FOOD_LOOKS), at random, if it beats `best_score`, as (place, job); or (-1, -1).
struct FoodChoice {
	int32_t place = -1;
	int32_t job = -1;
};
FoodChoice look_for_food(const FoodRules &rules, const FoodMap &map, const Claims &claims, const Places *lists,
		size_t kinds, int64_t day, int64_t base, int32_t at, double best_score, double grown);

} // namespace simcore
