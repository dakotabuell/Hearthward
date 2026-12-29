#pragma once
// The simulation's native core, as Godot sees it: its hot loops in C++, called from
// GDScript with the world's packed arrays (see world/native.gd, which falls back to the
// GDScript when the core isn't built for the machine it runs on). The loops themselves are
// plain C++ (people_walk, path_finder, hex_map); this is the go-between.
//
// Godot's packed arrays can't be changed in place from here (each is copied the first time
// it's written to), so the arrays a pass changes are handed back, and the GDScript takes
// them in place of its own.

#include "food.h"
#include "path_finder.h"
#include "people_walk.h"

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/packed_byte_array.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>
#include <godot_cpp/variant/vector2i.hpp>
#include <godot_cpp/variant/string.hpp>

namespace godot {

class SimCore : public RefCounted {
	GDCLASS(SimCore, RefCounted);

public:
	// What the core is, for the log: "simcore 2".
	static String version();

	// Sets the simulation's rules (its constants, which world/native.gd sends).
	void configure(const Dictionary &p_rules);

	// The first of the people's two passes over their day (People._walk_all), on the arrays
	// in `p_state`. Returns the arrays it changed, by the same names, with "changed" (the
	// people whose look changed) and "deciding" (those whose turns take a decision, in
	// order); or an empty Dictionary, with an error, if the arrays don't fit together.
	Dictionary walk_people(const Dictionary &p_state);

	// Towns._look_for_food: the best of a town's few looks at random places for food, if it
	// beats `p_best_score`, as Vector2i(place, job), or (-1, -1).
	Vector2i look_for_food(const PackedInt32Array &p_shore, const PackedInt32Array &p_land, const PackedInt32Array &p_waters,
			const Dictionary &p_claims, int64_t p_day, int64_t p_roll_base, int64_t p_at, double p_best_score, double p_grown,
			const PackedByteArray &p_terrain, const PackedInt32Array &p_neighbours, int64_t p_width,
			const PackedByteArray &p_vegetation, const PackedFloat32Array &p_fertility, const PackedFloat32Array &p_forage,
			const PackedFloat32Array &p_forage_grown, const PackedFloat32Array &p_growth, const PackedFloat32Array &p_dry,
			int64_t p_grid_width);

	// For the tests: Towns._roll and PathFinder.find (over the bridges, `p_bridges`), done here.
	static double roll(int64_t p_person, int64_t p_day, int64_t p_what, int64_t p_seed);
	PackedInt32Array find_path(const PackedByteArray &p_terrain, const PackedByteArray &p_structure,
			const PackedInt32Array &p_neighbours, int64_t p_width, int64_t p_from, int64_t p_to, int64_t p_access,
			int64_t p_budget, const PackedByteArray &p_bridges);

protected:
	static void _bind_methods();

private:
	simcore::WalkRules rules_;
	simcore::FoodRules food_rules_;
	bool configured_ = false;
	simcore::PathFinder finder_;
};

} // namespace godot
