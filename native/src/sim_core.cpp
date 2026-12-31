#include "sim_core.h"

#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/core/error_macros.hpp>
#include <godot_cpp/variant/packed_float64_array.hpp>
#include <godot_cpp/variant/packed_int64_array.hpp>
#include <godot_cpp/variant/variant.hpp>

#include <cstring>
#include <vector>

using namespace godot;

namespace {

// People._paths or People._routes: a Dictionary of person to PackedInt32Array, which the
// GDScript shares with the core, so changes here are its changes too.
class DictionaryWays : public simcore::WayStore {
public:
	explicit DictionaryWays(const Dictionary &p_ways) :
			ways_(p_ways) {}

	bool empty() const override { return ways_.is_empty(); }

	bool get(int32_t p_person, std::vector<int32_t> &r_way) override {
		const Variant found = ways_.get(p_person, Variant());
		if (found.get_type() != Variant::PACKED_INT32_ARRAY) {
			return false;
		}
		const PackedInt32Array tiles = found;
		const int64_t size = tiles.size();
		r_way.clear();
		if (size > 0) {
			const int32_t *from = tiles.ptr();
			r_way.assign(from, from + size);
		}
		return true;
	}

	void set(int32_t p_person, const int32_t *p_tiles, size_t p_count) override {
		PackedInt32Array way;
		way.resize(static_cast<int64_t>(p_count));
		if (p_count > 0) {
			std::memcpy(way.ptrw(), p_tiles, p_count * sizeof(int32_t));
		}
		ways_[p_person] = way;
	}

	void erase(int32_t p_person) override { ways_.erase(p_person); }

private:
	Dictionary ways_;
};

// Towns._claims: a Dictionary of place to the last day it's claimed.
class DictionaryClaims : public simcore::Claims {
public:
	explicit DictionaryClaims(const Dictionary &p_claims) :
			claims_(p_claims) {}

	bool taken(int32_t p_place, int64_t p_day) const override {
		const int64_t until = claims_.get(p_place, -1);
		return until >= p_day;
	}

private:
	const Dictionary &claims_;
};

simcore::Places places_of(const PackedInt32Array &p_tiles) {
	simcore::Places places;
	places.count = p_tiles.size();
	places.tiles = places.count > 0 ? p_tiles.ptr() : nullptr;
	return places;
}

std::vector<double> to_doubles(const PackedFloat64Array &p_packed) {
	std::vector<double> values;
	if (p_packed.size() > 0) {
		values.assign(p_packed.ptr(), p_packed.ptr() + p_packed.size());
	}
	return values;
}

PackedInt32Array to_packed(const std::vector<int32_t> &p_values) {
	PackedInt32Array packed;
	packed.resize(static_cast<int64_t>(p_values.size()));
	if (!p_values.empty()) {
		std::memcpy(packed.ptrw(), p_values.data(), p_values.size() * sizeof(int32_t));
	}
	return packed;
}

std::vector<int32_t> to_vector(const PackedInt32Array &p_packed) {
	std::vector<int32_t> values;
	if (p_packed.size() > 0) {
		values.assign(p_packed.ptr(), p_packed.ptr() + p_packed.size());
	}
	return values;
}

} // namespace

void SimCore::_bind_methods() {
	ClassDB::bind_static_method("SimCore", D_METHOD("version"), &SimCore::version);
	ClassDB::bind_method(D_METHOD("configure", "rules"), &SimCore::configure);
	ClassDB::bind_method(D_METHOD("walk_people", "state"), &SimCore::walk_people);
	ClassDB::bind_method(D_METHOD("look_for_food", "shore", "land", "waters", "claims", "day", "roll_base", "at", "best_score",
								 "grown", "terrain", "neighbours", "width", "vegetation", "fertility", "forage", "forage_grown",
								 "growth", "dry", "grid_width"),
			&SimCore::look_for_food);
	ClassDB::bind_static_method("SimCore", D_METHOD("roll", "person", "day", "what", "seed"), &SimCore::roll);
	ClassDB::bind_method(D_METHOD("find_path", "terrain", "structure", "neighbours", "width", "from", "to", "access",
								 "budget", "bridges"),
			&SimCore::find_path);
}

String SimCore::version() {
	return "simcore 5";
}

void SimCore::configure(const Dictionary &p_rules) {
	simcore::WalkRules &r = rules_;
	r.turn_days = p_rules.get("turn_days", 0);
	r.work_age = p_rules.get("work_age", 0);
	r.elder_age = p_rules.get("elder_age", 0);
	r.access = p_rules.get("access", 0);
	r.boat_access = p_rules.get("boat_access", 0);
	r.shallow_water = p_rules.get("shallow_water", 0);
	r.road_steps = to_vector(p_rules.get("road_steps", PackedInt32Array()));
	r.road_kind = p_rules.get("road_kind", 0);
	r.road_condition = p_rules.get("road_condition", 0);
	r.road_condition_shift = p_rules.get("road_condition_shift", 0);
	r.road_wear_level = p_rules.get("road_wear_level", 0);
	r.path_budget = p_rules.get("path_budget", 0);
	r.party_path_budget = p_rules.get("party_path_budget", 0);
	r.party_jobs = p_rules.get("party_jobs", 0);
	r.tame_job = p_rules.get("tame_job", -1);
	r.chiefdoms = p_rules.get("chiefdoms", 0);
	r.boats = to_vector(p_rules.get("boats", PackedInt32Array()));
	r.item_kinds = p_rules.get("item_kinds", 0);
	r.metal_bit = p_rules.get("metal_bit", 0);
	r.idle_roll = p_rules.get("idle_roll", 0);
	r.rest = p_rules.get("rest", 0);
	r.go = p_rules.get("go", 0);
	r.work = p_rules.get("work", 0);
	r.back = p_rules.get("return", 0);
	r.move = p_rules.get("move", 0);
	r.stand = p_rules.get("stand", 0);
	r.walk = p_rules.get("walk", 0);
	r.sit = p_rules.get("sit", 0);
	r.solid.assign(256, 0);
	const PackedByteArray solid = p_rules.get("solid", PackedByteArray());
	for (int64_t k = 0; k < solid.size() && k < 256; k++) {
		r.solid[static_cast<size_t>(k)] = solid[k];
	}
	r.dwelling.assign(256, 0);
	const PackedByteArray dwelling = p_rules.get("dwelling", PackedByteArray());
	for (int64_t k = 0; k < dwelling.size() && k < 256; k++) {
		r.dwelling[static_cast<size_t>(k)] = dwelling[k];
	}
	simcore::FoodRules &f = food_rules_;
	f.forage_share = to_doubles(p_rules.get("forage_share", PackedFloat64Array()));
	f.plant_forage = to_doubles(p_rules.get("plant_forage", PackedFloat64Array()));
	f.ground_forage = to_doubles(p_rules.get("ground_forage", PackedFloat64Array()));
	f.forage_days = p_rules.get("forage_days", 0.0);
	f.fish_days = p_rules.get("fish_days", 0.0);
	f.shallow_fish = p_rules.get("shallow_fish", 0.0);
	f.deep_fish = p_rules.get("deep_fish", 0.0);
	f.drought_fish = p_rules.get("drought_fish", 0.0);
	f.regrowth_days = p_rules.get("regrowth_days", 1.0);
	f.shallow_water = r.shallow_water;
	f.deep_water = p_rules.get("deep_water", 0);
	f.weather_grid = p_rules.get("weather_grid", 1);
	f.looks = p_rules.get("looks", 0);
	f.look_jobs = to_vector(p_rules.get("food_looks", PackedInt32Array()));
	f.look_rolls = to_vector(p_rules.get("food_rolls", PackedInt32Array()));
	f.forage_job = p_rules.get("forage_job", 0);
	configured_ = r.turn_days > 0 && !r.road_steps.empty() && r.item_kinds > 0 && r.chiefdoms >= 0 && r.chiefdoms < 64
			&& !solid.is_empty() && f.forage_share.size() >= 256 && f.plant_forage.size() >= 256 && f.ground_forage.size() >= 256
			&& f.weather_grid > 0 && f.regrowth_days != 0.0 && f.look_jobs.size() == f.look_rolls.size();
	ERR_FAIL_COND_MSG(!configured_, "SimCore: rules missing or out of range.");
}

Dictionary SimCore::walk_people(const Dictionary &p_state) {
	ERR_FAIL_COND_V_MSG(!configured_, Dictionary(), "SimCore: walk_people before configure.");
	const int32_t day = p_state.get("day", 0);
	const int64_t seed = p_state.get("seed", 0);
	const int32_t first = p_state.get("first", 0);
	const int32_t from = p_state.get("from", 0);
	const int32_t to = p_state.get("to", 0);
	const int32_t width = p_state.get("width", 0);

	const PackedInt32Array town = p_state.get("town", PackedInt32Array());
	PackedByteArray task = p_state.get("task", PackedByteArray());
	PackedInt32Array target = p_state.get("target", PackedInt32Array());
	PackedInt32Array tile = p_state.get("tile", PackedInt32Array());
	PackedInt32Array last_tile = p_state.get("last_tile", PackedInt32Array());
	PackedInt32Array step_day = p_state.get("step_day", PackedInt32Array());
	PackedByteArray pose = p_state.get("pose", PackedByteArray());
	PackedByteArray facing_left = p_state.get("facing_left", PackedByteArray());
	PackedByteArray busy = p_state.get("busy", PackedByteArray());
	const PackedInt32Array born = p_state.get("born", PackedInt32Array());
	const PackedByteArray sick = p_state.get("sick", PackedByteArray());
	const PackedByteArray job = p_state.get("job", PackedByteArray());
	const PackedByteArray tool = p_state.get("tool", PackedByteArray());
	PackedInt32Array tile_first = p_state.get("tile_first", PackedInt32Array());
	PackedInt32Array tile_next = p_state.get("tile_next", PackedInt32Array());
	DictionaryWays paths(p_state.get("paths", Dictionary()));
	DictionaryWays routes(p_state.get("routes", Dictionary()));

	const PackedInt32Array home = p_state.get("home", PackedInt32Array());
	const PackedInt32Array people_home = p_state.get("people_home", PackedInt32Array());
	const PackedInt32Array wall_ring = p_state.get("wall_ring", PackedInt32Array());
	const PackedByteArray besieged = p_state.get("besieged", PackedByteArray());
	const PackedInt32Array sick_count = p_state.get("sick_count", PackedInt32Array());
	const PackedInt32Array shaman = p_state.get("shaman", PackedInt32Array());
	const PackedInt32Array leader = p_state.get("leader", PackedInt32Array());
	const PackedInt64Array known = p_state.get("known", PackedInt64Array());
	const PackedInt32Array items = p_state.get("items", PackedInt32Array());

	const PackedByteArray terrain = p_state.get("terrain", PackedByteArray());
	const PackedByteArray structure = p_state.get("structure", PackedByteArray());
	const PackedInt32Array neighbours = p_state.get("neighbours", PackedInt32Array());
	const PackedByteArray roads = p_state.get("roads", PackedByteArray());
	const PackedByteArray bridges = p_state.get("bridges", PackedByteArray());

	Dictionary done;
	std::vector<int32_t> changed;
	std::vector<int32_t> deciding;
	const int64_t people = town.size();
	const int64_t tiles = terrain.size();
	const int64_t towns = home.size();
	if (people > 0 && from < to) {
		// The arrays must fit together, or the pass would read and write past their ends.
		for (const int64_t size : { task.size(), target.size(), tile.size(), last_tile.size(), step_day.size(), pose.size(),
					 facing_left.size(), busy.size(), born.size(), sick.size(), job.size(), tool.size(), tile_next.size() }) {
			ERR_FAIL_COND_V_MSG(size != people, Dictionary(), "SimCore: people's arrays of different sizes.");
		}
		if (people_home.size() > 0) {
			ERR_FAIL_COND_V_MSG(people_home.size() != people, Dictionary(), "SimCore: people's homes of a different size.");
		}
		ERR_FAIL_COND_V_MSG(tiles == 0 || width <= 0 || tile_first.size() != tiles || roads.size() != tiles
						|| structure.size() != tiles || neighbours.size() != tiles * 6,
				Dictionary(), "SimCore: the map's arrays don't fit together.");
		ERR_FAIL_COND_V_MSG(towns == 0 || sick_count.size() != towns || shaman.size() != towns || leader.size() != towns
						|| known.size() != towns || items.size() < towns * rules_.item_kinds
						|| (wall_ring.size() > 0 && wall_ring.size() != towns)
						|| (besieged.size() > 0 && besieged.size() != towns),
				Dictionary(), "SimCore: the towns' arrays don't fit together.");
		const int32_t *towns_of = town.ptr();
		const int32_t *tiles_of = tile.ptr();
		for (int64_t i = 0; i < people; i++) {
			ERR_FAIL_COND_V_MSG(towns_of[i] >= towns || (towns_of[i] >= 0 && (tiles_of[i] < 0 || tiles_of[i] >= tiles)),
					Dictionary(), "SimCore: someone of no town, or off the map.");
		}

		simcore::HexMap map;
		map.terrain = terrain.ptr();
		map.neighbours = neighbours.ptr();
		map.structure = structure.ptr();
		map.solid = rules_.solid.data();
		map.bridges = bridges.size() == tiles ? bridges.ptr() : nullptr;  // None in a world from before them.
		map.wading = rules_.shallow_water;
		map.width = width;
		map.tiles = static_cast<int32_t>(tiles);

		simcore::Walkers walkers;
		walkers.count = static_cast<int32_t>(people);
		walkers.town = town.ptr();
		walkers.task = task.ptrw();
		walkers.target = target.ptrw();
		walkers.tile = tile.ptrw();
		walkers.last_tile = last_tile.ptrw();
		walkers.step_day = step_day.ptrw();
		walkers.pose = pose.ptrw();
		walkers.facing_left = facing_left.ptrw();
		walkers.busy = busy.ptrw();
		walkers.born = born.ptr();
		walkers.sick = sick.ptr();
		walkers.job = job.ptr();
		walkers.tool = tool.ptr();
		walkers.tile_first = tile_first.ptrw();
		walkers.tile_next = tile_next.ptrw();
		walkers.paths = &paths;
		walkers.routes = &routes;
		walkers.towns = static_cast<int32_t>(towns);
		walkers.home = home.ptr();
		walkers.person_home = people_home.size() > 0 ? people_home.ptr() : nullptr;
		walkers.wall_ring = wall_ring.size() > 0 ? wall_ring.ptr() : nullptr;
		walkers.besieged = besieged.size() > 0 ? besieged.ptr() : nullptr;
		walkers.sick_count = sick_count.ptr();
		walkers.shaman = shaman.ptr();
		walkers.leader = leader.ptr();
		walkers.known = known.ptr();
		walkers.items = items.size() > 0 ? items.ptr() : nullptr;
		walkers.roads = roads.ptr();

		simcore::PeopleWalk(rules_, map, walkers, finder_, day, seed).run(first, from, to, changed, deciding);
	}
	done["task"] = task;
	done["target"] = target;
	done["tile"] = tile;
	done["last_tile"] = last_tile;
	done["step_day"] = step_day;
	done["pose"] = pose;
	done["facing_left"] = facing_left;
	done["busy"] = busy;
	done["tile_first"] = tile_first;
	done["tile_next"] = tile_next;
	done["changed"] = to_packed(changed);
	done["deciding"] = to_packed(deciding);
	return done;
}

Vector2i SimCore::look_for_food(const PackedInt32Array &p_shore, const PackedInt32Array &p_land, const PackedInt32Array &p_waters,
		const Dictionary &p_claims, int64_t p_day, int64_t p_roll_base, int64_t p_at, double p_best_score, double p_grown,
		const PackedByteArray &p_terrain, const PackedInt32Array &p_neighbours, int64_t p_width,
		const PackedByteArray &p_vegetation, const PackedFloat32Array &p_fertility, const PackedFloat32Array &p_forage,
		const PackedFloat32Array &p_forage_grown, const PackedFloat32Array &p_growth, const PackedFloat32Array &p_dry,
		int64_t p_grid_width) {
	ERR_FAIL_COND_V_MSG(!configured_, Vector2i(-1, -1), "SimCore: look_for_food before configure.");
	const int64_t tiles = p_terrain.size();
	ERR_FAIL_COND_V_MSG(tiles == 0 || p_width <= 0 || p_neighbours.size() != tiles * 6 || p_vegetation.size() != tiles
					|| p_fertility.size() != tiles || p_forage.size() != tiles || p_forage_grown.size() != tiles,
			Vector2i(-1, -1), "SimCore: the land's arrays don't fit together.");
	// The weather's grid must cover every tile, where there is one.
	const int64_t grid = food_rules_.weather_grid;
	const int64_t squares = ((tiles / p_width - 1) / grid) * p_grid_width + (p_width - 1) / grid + 1;
	ERR_FAIL_COND_V_MSG((p_growth.size() > 0 && p_growth.size() < squares) || (p_dry.size() > 0 && p_dry.size() < squares),
			Vector2i(-1, -1), "SimCore: the weather's grid doesn't cover the map.");
	simcore::FoodMap map;
	map.hex.terrain = p_terrain.ptr();
	map.hex.neighbours = p_neighbours.ptr();
	map.hex.width = static_cast<int32_t>(p_width);
	map.hex.tiles = static_cast<int32_t>(tiles);
	map.vegetation = p_vegetation.ptr();
	map.fertility = p_fertility.ptr();
	map.forage = p_forage.ptr();
	map.forage_grown = p_forage_grown.ptr();
	map.growth = p_growth.size() > 0 ? p_growth.ptr() : nullptr;
	map.dry = p_dry.size() > 0 ? p_dry.ptr() : nullptr;
	map.grid_width = static_cast<int32_t>(p_grid_width);
	const simcore::Places lists[3] = { places_of(p_shore), places_of(p_land), places_of(p_waters) };
	const DictionaryClaims claims(p_claims);
	const simcore::FoodChoice choice = simcore::look_for_food(food_rules_, map, claims, lists, 3, p_day, p_roll_base,
			static_cast<int32_t>(p_at), p_best_score, p_grown);
	return Vector2i(choice.place, choice.job);
}

double SimCore::roll(int64_t p_person, int64_t p_day, int64_t p_what, int64_t p_seed) {
	return simcore::roll(p_person, p_day, p_what, p_seed);
}

PackedInt32Array SimCore::find_path(const PackedByteArray &p_terrain, const PackedByteArray &p_structure,
		const PackedInt32Array &p_neighbours, int64_t p_width, int64_t p_from, int64_t p_to, int64_t p_access,
		int64_t p_budget, const PackedByteArray &p_bridges) {
	const int64_t tiles = p_terrain.size();
	ERR_FAIL_COND_V_MSG(!configured_ || tiles == 0 || p_width <= 0 || p_structure.size() != tiles
					|| p_neighbours.size() != tiles * 6 || p_from < 0 || p_from >= tiles,
			PackedInt32Array(), "SimCore: find_path on a map that doesn't fit together, or before configure.");
	simcore::HexMap map;
	map.terrain = p_terrain.ptr();
	map.structure = p_structure.ptr();
	map.solid = rules_.solid.data();
	map.bridges = p_bridges.size() == tiles ? p_bridges.ptr() : nullptr;
	map.wading = rules_.shallow_water;
	map.neighbours = p_neighbours.ptr();
	map.width = static_cast<int32_t>(p_width);
	map.tiles = static_cast<int32_t>(tiles);
	std::vector<int32_t> path;
	finder_.find(map, static_cast<int32_t>(p_from), static_cast<int32_t>(p_to), static_cast<int32_t>(p_access),
			static_cast<int32_t>(p_budget), path);
	return to_packed(path);
}
