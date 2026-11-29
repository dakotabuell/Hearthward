#pragma once
// Towns._roll: a roll from 0 to 1 for a person, a day and a reason, from the world's seed.
// It hashes as Godot's hash() hashes an int (hash_one_uint64 in its hashfuncs.h), and its
// ints wrap round as GDScript's do, so the two agree.

#include <cstdint>

namespace simcore {

inline uint32_t hash_int(uint64_t v) {
	v = (~v) + (v << 18);
	v = v ^ (v >> 31);
	v = v * 21;
	v = v ^ (v >> 11);
	v = v + (v << 6);
	v = v ^ (v >> 22);
	return static_cast<uint32_t>(v);
}

// The part of a roll that's the same whatever it's for (Towns.find_work works it out once).
inline int64_t roll_base(int64_t person, int64_t day, int64_t seed) {
	return static_cast<int64_t>(static_cast<uint64_t>(person) * 2246822519ULL + static_cast<uint64_t>(day) * 3266489917ULL
			+ static_cast<uint64_t>(seed));
}

inline double roll_from(int64_t base, int64_t what) {
	const uint64_t mixed = static_cast<uint64_t>(base) + static_cast<uint64_t>(what) * 668265263ULL;
	return static_cast<double>(hash_int(mixed) % 100000U) / 100000.0;
}

inline double roll(int64_t person, int64_t day, int64_t what, int64_t seed) {
	return roll_from(roll_base(person, day, seed), what);
}

} // namespace simcore
