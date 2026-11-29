#pragma once
// PathFinder.find (world/path_finder.gd), step for step, so that the GDScript and the core
// find the same paths: A* over the hexagons with every step costing the same and the hex
// distance as the guide, the tiles waiting kept in buckets by their estimated total (the
// last one in taken first), stopping after `budget` tiles looked at, the path leading to
// the goal or else to the tile that got closest to it.

#include "hex_map.h"

#include <cstdint>
#include <vector>

namespace simcore {

class PathFinder {
public:
	// The tiles to step on, in order, to get from `from` to `to` (or as close as the search
	// got), walking only on terrain whose bit is set in `access`, and never through a solid
	// building (HexMap::can_pass), into `path`. It leaves out `from`, and is empty when
	// there's nowhere closer to go.
	void find(const HexMap &map, int32_t from, int32_t to, int32_t access, int32_t budget, std::vector<int32_t> &path);

private:
	// By tile: the search that found it last (its cost and where it came from are good
	// for that one), and the search that's done with it. Counting searches saves clearing
	// them all each time.
	std::vector<uint32_t> found_in_;
	std::vector<uint32_t> done_in_;
	std::vector<int32_t> cost_;
	std::vector<int32_t> came_from_;
	uint32_t search_ = 0;
	// The tiles waiting, by their estimated total less the first estimate (which none is
	// below), and how many there are in all.
	std::vector<std::vector<int32_t>> waiting_;
	int64_t waiting_count_ = 0;
	size_t buckets_used_ = 0;

	void wait(int32_t bucket, int32_t tile);
};

} // namespace simcore
