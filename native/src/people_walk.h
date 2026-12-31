#pragma once
// The first of the people's two passes over their day (People._walk_all, People._walks in
// world/people.gd), which it must follow exactly, so that a world unfolds alike with the
// core or without it: everyone whose turn it is and who is idling about camp, or walking to
// work, home or a new camp, does so; the rest, whose turns take a decision, are listed in
// order for the GDScript to take.

#include "hex_map.h"
#include "path_finder.h"
#include "rolls.h"

#include <cstdint>
#include <vector>

namespace simcore {

// The rules the walking follows: the GDScript's constants (world/native.gd sends them).
struct WalkRules {
	int32_t turn_days = 2;
	int32_t work_age = 0;
	int32_t elder_age = 0;
	int32_t access = 0;
	int32_t boat_access = 0;
	int32_t shallow_water = 0;
	std::vector<int32_t> road_steps;
	int32_t road_kind = 0;
	// The condition of a road, the bits of WorldData.roads that hold it (Roads.CONDITION),
	// where it starts (Roads.CONDITION_SHIFT), and the condition below which a road walks as
	// one kind worse (Roads.WEAR_LEVEL).
	int32_t road_condition = 0;
	int32_t road_condition_shift = 0;
	int32_t road_wear_level = 0;
	int32_t path_budget = 0;
	int32_t party_path_budget = 0;
	int64_t party_jobs = 0;
	int32_t tame_job = -1;
	int32_t chiefdoms = 0;
	std::vector<int32_t> boats;
	int32_t item_kinds = 0;
	int32_t metal_bit = 0;
	int32_t idle_roll = 0;
	// WorldData.SOLID, by Structure, padded to 256.
	std::vector<uint8_t> solid;
	// Towns.DWELLINGS, by Structure, padded to 256: whether a building is a home of its
	// own (People.home points at one).
	std::vector<uint8_t> dwelling;
	// People.Task and People.Pose.
	int32_t rest = 0;
	int32_t go = 0;
	int32_t work = 0;
	int32_t back = 0;
	int32_t move = 0;
	int32_t stand = 0;
	int32_t walk = 0;
	int32_t sit = 0;
};

// The ways some people are following (People._paths and People._routes): a person's tiles
// still to walk.
class WayStore {
public:
	virtual ~WayStore() = default;
	virtual bool empty() const = 0;
	// The person's way into `way`, if they have one.
	virtual bool get(int32_t person, std::vector<int32_t> &way) = 0;
	virtual void set(int32_t person, const int32_t *tiles, size_t count) = 0;
	virtual void erase(int32_t person) = 0;
};

// The people's arrays (People) and their towns' (Towns), one value a person or a town.
struct Walkers {
	int32_t count = 0;
	const int32_t *town = nullptr;
	uint8_t *task = nullptr;
	int32_t *target = nullptr;
	int32_t *tile = nullptr;
	int32_t *last_tile = nullptr;
	int32_t *step_day = nullptr;
	uint8_t *pose = nullptr;
	uint8_t *facing_left = nullptr;
	uint8_t *busy = nullptr;
	const int32_t *born = nullptr;
	const uint8_t *sick = nullptr;
	const uint8_t *job = nullptr;
	const uint8_t *tool = nullptr;
	// Who stands on each tile: the first, then each one's next (People._tile_first, _next).
	int32_t *tile_first = nullptr;
	int32_t *tile_next = nullptr;
	WayStore *paths = nullptr;
	WayStore *routes = nullptr;

	int32_t towns = 0;
	const int32_t *home = nullptr;
	// The dwelling each person lives in (People.home), or -1 for the town's fire.
	const int32_t *person_home = nullptr;
	const int32_t *sick_count = nullptr;
	const int32_t *shaman = nullptr;
	const int32_t *leader = nullptr;
	const int64_t *known = nullptr;
	const int32_t *items = nullptr;  // Each town's tools and boats in store, by Items.Kind.
	// Each town's walls (Towns._wall_ring) and whether it's besieged, a town apiece.
	const int32_t *wall_ring = nullptr;
	const uint8_t *besieged = nullptr;

	const uint8_t *roads = nullptr;  // WorldData.roads, a byte a tile.
};

class PeopleWalk {
public:
	PeopleWalk(const WalkRules &rules, const HexMap &map, Walkers &people, PathFinder &finder, int32_t day, int64_t seed);

	// The turns of the people `first` + k * turn_days, for k from `from` to `to`. Whoever
	// moves or changes their pose is added to `changed`; whoever's turn takes a decision,
	// to `deciding`.
	void run(int32_t first, int32_t from, int32_t to, std::vector<int32_t> &changed, std::vector<int32_t> &deciding);

private:
	const WalkRules &rules_;
	const HexMap &map_;
	Walkers &people_;
	PathFinder &finder_;
	const int32_t day_;
	const int64_t seed_;
	std::vector<int32_t> *changed_ = nullptr;
	std::vector<int32_t> way_;
	std::vector<int32_t> path_;

	bool walks(int32_t i, int32_t t);
	bool ready_for_work(int32_t i, int32_t t) const;
	// People.home_tile: the dwelling a person lives in, if it still stands and the town's
	// walls let them get to it, else the town's fire.
	int32_t home_tile(int32_t i) const;
	void idle(int32_t i, int32_t t);
	void go(int32_t i);
	int32_t steps_at(int32_t at) const;
	int32_t access_of(int32_t i) const;
	bool step_to(int32_t i, int32_t goal, int32_t steps, int32_t budget);
	void walk(int32_t i, int32_t next);
	void place(int32_t i, int32_t at);
	void set_pose(int32_t i, int32_t pose);
	void link(int32_t i, int32_t at);
	void unlink(int32_t i, int32_t at);
};

} // namespace simcore
