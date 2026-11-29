#include "food.h"

#include "rolls.h"

namespace simcore {

namespace {

// Godot's minf and maxf, which keep the first on a tie.
inline double min_f(double a, double b) { return a < b ? a : b; }
inline double max_f(double a, double b) { return a > b ? a : b; }

int32_t square_of(const FoodRules &rules, const FoodMap &map, int32_t i) {
	const int32_t w = map.hex.width;
	const int32_t y = i / w;
	return (y / rules.weather_grid) * map.grid_width + (i - y * w) / rules.weather_grid;
}

// Wildlife._forage_left.
double forage_left(const FoodRules &rules, const FoodMap &map, int32_t i, double grown) {
	return min_f(static_cast<double>(map.forage[i]) + (grown - static_cast<double>(map.forage_grown[i])) / rules.regrowth_days, 1.0);
}

// Wildlife.forage_capacity (with Weather.growth_at).
double forage_capacity(const FoodRules &rules, const FoodMap &map, int32_t i) {
	const double growth = map.growth != nullptr ? static_cast<double>(map.growth[square_of(rules, map, i)]) : 1.0;
	return rules.plant_forage[map.vegetation[i]] * rules.ground_forage[map.hex.terrain[i]]
			* (0.3 + 0.7 * static_cast<double>(map.fertility[i])) * growth;
}

// People.fish_capacity (with Weather.dry_at).
double fish_capacity(const FoodRules &rules, const FoodMap &map, int32_t i) {
	const int32_t ground = map.hex.terrain[i];
	if (ground == rules.shallow_water) {
		const double dry = map.dry != nullptr ? static_cast<double>(map.dry[square_of(rules, map, i)]) : 0.0;
		return rules.shallow_fish * (1.0 - rules.drought_fish * dry);
	}
	return ground == rules.deep_water ? rules.deep_fish : 0.0;
}

// People._fish_in_grown.
double fish_in(const FoodRules &rules, const FoodMap &map, int32_t i, double grown) {
	const double capacity = fish_capacity(rules, map, i);
	if (capacity <= 0.0) {
		return 0.0;
	}
	return max_f(forage_left(rules, map, i, grown), 0.0) * capacity * rules.fish_days;
}

bool holds_fish(const FoodRules &rules, int32_t ground) {
	return ground == rules.shallow_water || ground == rules.deep_water;
}

} // namespace

double forage_at(const FoodRules &rules, const FoodMap &map, int32_t i, double grown) {
	const double share = rules.forage_share[map.vegetation[i]];
	if (share <= 0.0) {
		return 0.0;
	}
	return max_f(forage_left(rules, map, i, grown), 0.0) * forage_capacity(rules, map, i) * share * rules.forage_days;
}

double fish_at(const FoodRules &rules, const FoodMap &map, int32_t i, double grown) {
	double best = holds_fish(rules, map.hex.terrain[i]) ? fish_in(rules, map, i, grown) : 0.0;
	for (int32_t k = i * 6; k < i * 6 + 6; k++) {
		const int32_t next = map.hex.neighbours[k];
		if (next >= 0 && holds_fish(rules, map.hex.terrain[next])) {
			best = max_f(best, fish_in(rules, map, next, grown));
		}
	}
	return best;
}

FoodChoice look_for_food(const FoodRules &rules, const FoodMap &map, const Claims &claims, const Places *lists,
		size_t kinds, int64_t day, int64_t base, int32_t at, double best_score, double grown) {
	FoodChoice choice;
	for (int32_t k = 0; k < rules.looks; k++) {
		for (size_t kind = 0; kind < kinds && kind < rules.look_jobs.size(); kind++) {
			const Places &places = lists[kind];
			if (places.count <= 0) {
				continue;
			}
			const double r = roll_from(base, rules.look_rolls[kind] + k);
			const int32_t place = places.tiles[static_cast<int64_t>(r * static_cast<double>(places.count)) % places.count];
			if (!map.hex.has(place) || claims.taken(place, day)) {
				continue;
			}
			const bool foraging = rules.look_jobs[kind] == rules.forage_job;
			const double food = foraging ? forage_at(rules, map, place, grown) : fish_at(rules, map, place, grown);
			const double score = food / (1.0 + 0.3 * static_cast<double>(map.hex.distance(at, place)));
			if (score > best_score) {
				best_score = score;
				choice.place = place;
				choice.job = rules.look_jobs[kind];
			}
		}
	}
	return choice;
}

} // namespace simcore
