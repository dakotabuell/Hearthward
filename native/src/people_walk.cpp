#include "people_walk.h"

#include <algorithm>

namespace simcore {

PeopleWalk::PeopleWalk(const WalkRules &rules, const HexMap &map, Walkers &people, PathFinder &finder, int32_t day, int64_t seed) :
		rules_(rules), map_(map), people_(people), finder_(finder), day_(day), seed_(seed) {}

void PeopleWalk::run(int32_t first, int32_t from, int32_t to, std::vector<int32_t> &changed, std::vector<int32_t> &deciding) {
	changed_ = &changed;
	for (int32_t k = from; k < to; k++) {
		const int64_t i = first + static_cast<int64_t>(k) * rules_.turn_days;
		if (i >= people_.count) {
			break;
		}
		const int32_t t = people_.town[i];
		if (t >= 0 && !walks(static_cast<int32_t>(i), t)) {
			deciding.push_back(static_cast<int32_t>(i));
		}
	}
	changed_ = nullptr;
}

// People.home_tile: the dwelling a person lives in, if it still stands and the town's walls
// let them get to it, else the town's fire.
int32_t PeopleWalk::home_tile(int32_t i) const {
	const Walkers &p = people_;
	const int32_t t = p.town[i];
	if (t < 0) {
		return p.tile[i];
	}
	const int32_t at = p.person_home != nullptr ? p.person_home[i] : -1;
	if (at >= 0 && map_.has(at) && rules_.dwelling[static_cast<size_t>(map_.structure[at])] != 0) {
		const int32_t ring = p.wall_ring != nullptr ? p.wall_ring[t] : 0;
		const bool besieged = p.besieged != nullptr && p.besieged[t] != 0;
		if (ring == 0 || !besieged || map_.distance(at, p.home[t]) <= ring) {
			return at;
		}
	}
	return p.home[t];
}

// People._walks.
bool PeopleWalk::walks(int32_t i, int32_t t) {
	Walkers &p = people_;
	if (p.sick[i] != 0 || p.sick_count[t] > 0) {
		return false;
	}
	const int32_t task = p.task[i];
	if (task == rules_.rest) {
		if (ready_for_work(i, t)) {
			return false;
		}
		idle(i, t);
	} else if (task == rules_.go) {
		if (!map_.has(p.target[i])) {
			return false;  // Not a tile: the GDScript knows best.
		}
		go(i);
	} else if (task == rules_.back) {
		const int32_t home = home_tile(i);
		if (p.job[i] == rules_.tame_job || !map_.has(home) || map_.distance(p.tile[i], home) <= 1) {
			return false;
		}
		if (!step_to(i, home, steps_at(p.tile[i]), rules_.path_budget)) {
			place(i, home);
		}
	} else if (task == rules_.move) {
		const int32_t goal = p.target[i];
		if (!map_.has(goal) || map_.distance(p.tile[i], goal) <= 1) {
			return false;
		}
		if (!step_to(i, goal, steps_at(p.tile[i]), rules_.path_budget)) {
			place(i, goal);
		}
	} else {
		return false;
	}
	return true;
}

// People._ready_for_work.
bool PeopleWalk::ready_for_work(int32_t i, int32_t t) const {
	const Walkers &p = people_;
	const int32_t age = day_ - p.born[i];
	if (day_ < p.target[i] || age < rules_.work_age || age >= rules_.elder_age) {
		return false;
	}
	const bool chief = p.leader[t] == i && ((p.known[t] >> rules_.chiefdoms) & 1) != 0;
	return p.shaman[t] != i && !chief;
}

// People._idle.
void PeopleWalk::idle(int32_t i, int32_t t) {
	if ((i + day_) % 3 != 0) {
		return;
	}
	Walkers &p = people_;
	const int32_t home = home_tile(i);
	if (!map_.has(home)) {
		return;
	}
	const double r = roll(i, day_, rules_.idle_roll, seed_);
	if (map_.distance(p.tile[i], home) > 1) {
		step_to(i, home, steps_at(p.tile[i]), rules_.path_budget);
	} else if (r < 0.15) {
		const int32_t next = map_.neighbours[home * 6 + static_cast<int32_t>(r * 40.0) % 6];
		if (next >= 0 && map_.can_enter(next, rules_.access) && map_.terrain[next] != rules_.shallow_water) {
			walk(i, next);
		}
	} else {
		set_pose(i, r > 0.5 ? rules_.sit : rules_.stand);
	}
}

// People._go.
void PeopleWalk::go(int32_t i) {
	Walkers &p = people_;
	const bool party = p.job[i] < 64 && ((rules_.party_jobs >> p.job[i]) & 1) != 0;
	if (!step_to(i, p.target[i], steps_at(p.tile[i]), party ? rules_.party_path_budget : rules_.path_budget)) {
		// People._head_home.
		p.task[i] = static_cast<uint8_t>(rules_.back);
		p.target[i] = home_tile(i);
	} else if (p.tile[i] == p.target[i]) {
		p.task[i] = static_cast<uint8_t>(rules_.work);
		p.busy[i] = 0;
	}
}

// Roads.walk: the tiles a day someone walks from a tile, by its road and its condition.
int32_t PeopleWalk::steps_at(int32_t at) const {
	const uint8_t road = people_.roads[at];
	size_t kind = static_cast<size_t>(road & rules_.road_kind);
	if (((road & rules_.road_condition) >> rules_.road_condition_shift) < static_cast<size_t>(rules_.road_wear_level)
			&& kind > 0) {
		kind -= 1;
	}
	return rules_.road_steps[std::min(kind, rules_.road_steps.size() - 1)];
}

// People.access_of (and boat_of).
int32_t PeopleWalk::access_of(int32_t i) const {
	const Walkers &p = people_;
	const int32_t held = p.tool[i];
	const int32_t kind = held > 0 ? (held & ~rules_.metal_bit) - 1 : -1;
	bool boat = std::find(rules_.boats.begin(), rules_.boats.end(), kind) != rules_.boats.end();
	if (!boat && p.task[i] == rules_.move) {
		for (const int32_t b : rules_.boats) {
			if (p.items[static_cast<int64_t>(p.town[i]) * rules_.item_kinds + b] > 0) {
				boat = true;
				break;
			}
		}
	}
	return boat ? rules_.boat_access : rules_.access;
}

// People._step_to.
bool PeopleWalk::step_to(int32_t i, int32_t goal, int32_t steps, int32_t budget) {
	Walkers &p = people_;
	const int32_t here = p.tile[i];
	if (here == goal) {
		if (!p.paths->empty()) {
			p.paths->erase(i);
		}
		if (!p.routes->empty()) {
			p.routes->erase(i);
		}
		return true;
	}
	if (!p.routes->empty() && p.routes->get(i, way_)) {
		// A way along the roads: on along it while it takes them nearer, or to where it starts.
		const auto found = std::find(way_.begin(), way_.end(), here);
		const bool on = found != way_.end();
		if (on) {
			way_.erase(way_.begin(), found + 1);
		}
		if (way_.empty() || map_.distance(way_.back(), goal) >= map_.distance(here, goal)) {
			p.routes->erase(i);
		} else if (on) {
			const size_t taken = std::min(static_cast<size_t>(steps), way_.size());
			walk(i, way_[taken - 1]);
			if (taken < way_.size()) {
				p.routes->set(i, way_.data() + taken - 1, way_.size() - taken + 1);  // From where they stand, on.
			} else {
				p.routes->erase(i);
			}
			return true;
		} else {
			goal = way_[0];  // Not on it yet: make for where it starts.
		}
	}
	const int32_t access = access_of(i);
	if (!p.paths->empty() && p.paths->get(i, way_)) {
		// On the way round something, found earlier.
		if (!way_.empty() && way_.back() == goal && map_.distance(here, way_[0]) <= 1) {
			const size_t taken = std::min(static_cast<size_t>(steps), way_.size());
			const int32_t at = way_[taken - 1];
			if (taken < way_.size()) {
				p.paths->set(i, way_.data() + taken, way_.size() - taken);
			} else {
				p.paths->erase(i);
			}
			walk(i, at);
			return true;
		}
		p.paths->erase(i);
	}
	int32_t at = here;
	for (int32_t step = 0; step < steps; step++) {
		const int32_t closer = map_.closer(at, goal, access);
		if (closer < 0) {
			break;
		}
		at = closer;
		if (at == goal) {
			break;
		}
	}
	if (at == here) {
		finder_.find(map_, here, goal, access, budget, path_);
		if (path_.empty() && budget < rules_.party_path_budget) {
			// A long way round: look further, once (the way is remembered).
			finder_.find(map_, here, goal, access, rules_.party_path_budget, path_);
		}
		if (path_.empty()) {
			return false;
		}
		const size_t walked = static_cast<size_t>(steps);
		at = path_[std::min(walked, path_.size()) - 1];
		if (path_.size() > walked) {
			p.paths->set(i, path_.data() + walked, path_.size() - walked);
		}
	}
	walk(i, at);
	return true;
}

// People._walk.
void PeopleWalk::walk(int32_t i, int32_t next) {
	if (!map_.has(next)) {
		return;
	}
	Walkers &p = people_;
	const int32_t here = p.tile[i];
	unlink(i, here);
	link(i, next);
	p.last_tile[i] = here;
	p.tile[i] = next;
	p.step_day[i] = day_ + 1;
	p.pose[i] = static_cast<uint8_t>(rules_.walk);
	const int32_t dx = map_.screen_dx(here, next);
	if (dx != 0) {
		p.facing_left[i] = dx < 0 ? 1 : 0;
	}
	changed_->push_back(i);
}

// People._place.
void PeopleWalk::place(int32_t i, int32_t at) {
	if (!map_.has(at)) {
		return;
	}
	Walkers &p = people_;
	unlink(i, p.tile[i]);
	link(i, at);
	p.tile[i] = at;
	p.last_tile[i] = at;
	if (!p.paths->empty()) {
		p.paths->erase(i);
	}
	changed_->push_back(i);
}

// People._set_pose.
void PeopleWalk::set_pose(int32_t i, int32_t pose) {
	if (people_.pose[i] != pose) {
		people_.pose[i] = static_cast<uint8_t>(pose);
		changed_->push_back(i);
	}
}

void PeopleWalk::link(int32_t i, int32_t at) {
	people_.tile_next[i] = people_.tile_first[at];
	people_.tile_first[at] = i;
}

void PeopleWalk::unlink(int32_t i, int32_t at) {
	Walkers &p = people_;
	int32_t previous = -1;
	int32_t current = p.tile_first[at];
	while (current >= 0 && current < p.count) {
		if (current == i) {
			if (previous < 0) {
				p.tile_first[at] = p.tile_next[i];
			} else {
				p.tile_next[previous] = p.tile_next[i];
			}
			p.tile_next[i] = -1;
			return;
		}
		previous = current;
		current = p.tile_next[current];
	}
}

} // namespace simcore
