class_name RoadWorks
extends RefCounted
## The roads and streets being built (docs/humans-plan.md, Phase 8b): each a list of tiles
## to lay in order, by one town's road builders (Towns.Job.ROAD), a tile at a time. A
## street (inside the town building it) pulls down a building in its way; a road between
## towns goes round them. Roads plans them; People's road builders do the work.

## One entry per work: the town building it, the kind of road (Roads.Kind), whether it's a
## street, the tiles in order, the next of them to lay, and the days of work done on it.
var town := PackedInt32Array()
var kind := PackedByteArray()
var street := PackedByteArray()
var tiles: Array[PackedInt32Array] = []
var next := PackedInt32Array()
var work := PackedFloat32Array()


func count() -> int:
	return town.size()


## Starts building a road (or a street) of `road_kind` along `path`, by town `t`.
func add(t: int, path: PackedInt32Array, road_kind: int, is_street: bool) -> void:
	town.append(t)
	kind.append(road_kind)
	street.append(1 if is_street else 0)
	tiles.append(path)
	next.append(0)
	work.append(0.0)


## Whether town `t` is building a street (or, with `streets` false, a road between towns).
func is_building(t: int, streets: bool) -> bool:
	for k in town.size():
		if town[k] == t and (street[k] == 1) == streets:
			return true
	return false


## The tile town `t`'s road builders should work on next (of its first work with tiles left
## to lay), or -1 if it's building none. Tiles laid meanwhile (by another work, or already
## as good a road) are skipped.
func next_tile(world: WorldData, t: int) -> int:
	for k in town.size():
		if town[k] != t:
			continue
		_skip_laid(world, k)
		if next[k] < (tiles[k] as PackedInt32Array).size():
			return tiles[k][next[k]]
	return -1


## A road builder of town `t` works `days` on tile `at`. Returns the tile to work on next (the
## same one, the next along, or -1 if the town has no road work left, or none here).
func work_on(world: WorldData, t: int, at: int, days: float) -> int:
	for k in town.size():
		if town[k] != t:
			continue
		_skip_laid(world, k)
		var path: PackedInt32Array = tiles[k]
		if next[k] >= path.size() or path[next[k]] != at:
			continue
		work[k] += days
		if work[k] < Roads.WORK_DAYS[kind[k]]:
			return at
		Roads.lay(world, at, kind[k], street[k] == 1)
		next[k] += 1
		work[k] = 0.0
		_skip_laid(world, k)
		if next[k] >= path.size():
			_remove(k)
			return next_tile(world, t)
		return path[next[k]]
	return next_tile(world, t)


## Moves work `k` past tiles that are already roads of its kind or better, or that can't take
## a road (a street's tile with a building that stays).
func _skip_laid(world: WorldData, k: int) -> void:
	var path: PackedInt32Array = tiles[k]
	while next[k] < path.size():
		var i := path[next[k]]
		if world.roads[i] & Roads.KIND >= kind[k] or not Roads.can_lay(world, i, street[k] == 1):
			next[k] += 1
			work[k] = 0.0
		else:
			break


## Stops the works of a town that is no more.
func drop_town(t: int) -> void:
	for k in range(town.size() - 1, -1, -1):
		if town[k] == t:
			_remove(k)


func _remove(k: int) -> void:
	town.remove_at(k)
	kind.remove_at(k)
	street.remove_at(k)
	tiles.remove_at(k)
	next.remove_at(k)
	work.remove_at(k)
