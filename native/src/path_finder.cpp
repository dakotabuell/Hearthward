#include "path_finder.h"

#include <algorithm>

namespace simcore {

void PathFinder::wait(int32_t bucket, int32_t tile) {
	const size_t at = static_cast<size_t>(bucket);
	if (at >= waiting_.size()) {
		waiting_.resize(at + 1);
	}
	buckets_used_ = std::max(buckets_used_, at + 1);
	waiting_[at].push_back(tile);
	waiting_count_ += 1;
}

void PathFinder::find(const HexMap &map, int32_t from, int32_t to, int32_t access, int32_t budget, std::vector<int32_t> &path) {
	path.clear();
	if (from == to) {
		return;
	}
	if (found_in_.size() != static_cast<size_t>(map.tiles)) {
		found_in_.assign(map.tiles, 0);
		done_in_.assign(map.tiles, 0);
		cost_.assign(map.tiles, 0);
		came_from_.assign(map.tiles, -1);
		search_ = 0;
	}
	search_ += 1;
	if (search_ == 0) {
		// Counted round: start the count again.
		std::fill(found_in_.begin(), found_in_.end(), 0);
		std::fill(done_in_.begin(), done_in_.end(), 0);
		search_ = 1;
	}
	const uint32_t search = search_;
	found_in_[from] = search;
	cost_[from] = 0;
	came_from_[from] = -1;
	// Every estimate is at least the first (the distance can't shrink by more than a step
	// for each step taken), so the buckets are counted from it.
	const int32_t first = map.distance(from, to);
	int32_t lowest = first;
	wait(0, from);
	int32_t closest = from;
	int32_t closest_distance = lowest;
	int32_t looked_at = 0;
	while (looked_at < budget && waiting_count_ > 0) {
		while (waiting_[lowest - first].empty()) {
			lowest += 1;
		}
		std::vector<int32_t> &bucket = waiting_[lowest - first];
		const int32_t at = bucket.back();
		bucket.pop_back();
		waiting_count_ -= 1;
		if (done_in_[at] == search) {
			continue;
		}
		done_in_[at] = search;
		if (at == to) {
			closest = to;
			break;
		}
		looked_at += 1;
		const int32_t next_cost = cost_[at] + 1;
		for (int32_t k = at * 6; k < at * 6 + 6; k++) {
			const int32_t next = map.neighbours[k];
			if (next < 0 || done_in_[next] == search || !map.can_pass(next, access, to)) {
				continue;
			}
			if (found_in_[next] == search && cost_[next] <= next_cost) {
				continue;
			}
			found_in_[next] = search;
			cost_[next] = next_cost;
			came_from_[next] = at;
			const int32_t left = map.distance(next, to);
			if (left < closest_distance) {
				closest_distance = left;
				closest = next;
			}
			const int32_t total = next_cost + left;
			wait(total - first, next);
			lowest = std::min(lowest, total);
		}
	}
	for (size_t b = 0; b < buckets_used_; b++) {
		waiting_[b].clear();
	}
	buckets_used_ = 0;
	waiting_count_ = 0;
	for (int32_t step = closest; step != from; step = came_from_[step]) {
		path.push_back(step);
	}
	std::reverse(path.begin(), path.end());
}

} // namespace simcore
