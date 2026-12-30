class_name RoadWorks
extends RefCounted
## The roads and streets being built (docs/humans-plan.md, Phase 8b): each a list of tiles
## to lay in order, by one town's road builders (Towns.Job.ROAD), a tile at a time. A
## street (inside the town building it) pulls down a building in its way; a road between
## towns goes round them. Roads plans them; People's road builders do the work.
##
## A road between towns may cross deep water: its work builds a bridge of a kind (Bridges.Kind,
## `bridge`) over each tile of it, with the road over it, at the cost of work, timber and stone
## from its town's stock. A road laid bears the look of its builders' people in the region of the
## land (Roads.look_of, WorldData.road_looks), kept after they are gone.
##
## An upkeep (Roads._plan_upkeep) is a work of the same kind that mends instead: it restores
## the condition of the roads already on its tiles, a tile at a time, a stone road's mending
## taking stone from its town's stock, and a bridge's timber and stone (Bridges).

## One entry per work: the town building it, the kind of road (Roads.Kind), the kind of bridge
## it builds over deep water (Bridges.Kind, none for a street or an upkeep), whether it's a
## street, whether it's an upkeep, the tiles in order, the next of them to lay or mend, and
## the days of work done on it.
var town := PackedInt32Array()
var kind := PackedByteArray()
var bridge := PackedByteArray()
var street := PackedByteArray()
var maint := PackedByteArray()
var tiles: Array[PackedInt32Array] = []
var next := PackedInt32Array()
var work := PackedFloat32Array()


func count() -> int:
	return town.size()


## Starts building a road (or a street) of `road_kind` along `path`, by town `t`.
func add(t: int, path: PackedInt32Array, road_kind: int, is_street: bool, bridge_kind := Bridges.Kind.NONE) -> void:
	town.append(t)
	kind.append(road_kind)
	bridge.append(bridge_kind)
	street.append(1 if is_street else 0)
	maint.append(0)
	tiles.append(path)
	next.append(0)
	work.append(0.0)


## Starts mending the roads along `path` (each back to full condition), by town `t`.
func add_maint(t: int, path: PackedInt32Array) -> void:
	town.append(t)
	kind.append(0)
	bridge.append(0)
	street.append(0)
	maint.append(1)
	tiles.append(path)
	next.append(0)
	work.append(0.0)


## Whether town `t` is building a street (or, with `streets` false, a road between towns).
## An upkeep doesn't count: mending doesn't keep a town from planning more roads.
func is_building(t: int, streets: bool) -> bool:
	for k in town.size():
		if town[k] == t and maint[k] == 0 and (street[k] == 1) == streets:
			return true
	return false


## The tile town `t`'s road builders should work on next (of its first work with tiles left
## to lay or mend), or -1 if it's building or mending none. Tiles laid or mended meanwhile
## (by another work, or already as good as they come) are skipped, and a work whose every tile
## is past doing is dropped.
func next_tile(world: WorldData, t: int) -> int:
	var k := 0
	while k < town.size():
		if town[k] != t:
			k += 1
			continue
		if maint[k] == 1:
			_skip_maint(world, k)
		else:
			_skip_laid(world, k)
		if next[k] < (tiles[k] as PackedInt32Array).size():
			return tiles[k][next[k]]
		_remove(k)  # Done: every tile laid or mended, or left for want of stone.
	return -1


## A road builder of town `t` works `days` on tile `at`. Returns the tile to work on next (the
## same one, the next along, or -1 if the town has no road work left, or none here).
func work_on(world: WorldData, t: int, at: int, days: float) -> int:
	for k in town.size():
		if town[k] != t:
			continue
		if maint[k] == 1:
			return _work_maint(world, t, k, at, days)
		_skip_laid(world, k)
		var path: PackedInt32Array = tiles[k]
		if next[k] >= path.size() or path[next[k]] != at:
			continue
		var over := world.terrain[at] == WorldData.Terrain.DEEP_WATER and not Bridges.is_bridge(world, at)
		if work[k] == 0.0 and over:
			var need := Bridges.needs(world, at, bridge[k])
			if world.towns.wood[t] < need.x or world.towns.stone[t] < need.y:
				next[k] += 1  # Nothing to build the bridge with: left for another year.
				return next_tile(world, t)
			world.towns.wood[t] -= need.x
			world.towns.stone[t] -= need.y
		work[k] += days
		if work[k] < Roads.WORK_DAYS[kind[k]] + (Bridges.WORK[bridge[k]] if over else 0.0):
			return at
		if over:
			Bridges.build(world, at, bridge[k])
		Roads.lay(world, at, kind[k], street[k] == 1)
		world.road_looks[at] = Roads.look_of(world, t, at) + 1
		next[k] += 1
		work[k] = 0.0
		_skip_laid(world, k)
		if next[k] >= path.size():
			_remove(k)
			return next_tile(world, t)
		return path[next[k]]
	return next_tile(world, t)


## A road builder of town `t` mends tile `at`, a stone road's mending taking stone from its
## town's stock. Returns the tile to work on next (the same one, the next along, or -1 if the
## town has no upkeep left, or none here). A tile the town has no stone to mend is left for
## another year.
func _work_maint(world: WorldData, t: int, k: int, at: int, days: float) -> int:
	var path: PackedInt32Array = tiles[k]
	_skip_maint(world, k)
	if next[k] >= path.size() or path[next[k]] != at:
		return next_tile(world, t)
	var road: int = world.roads[at]
	var deficit: int = Roads.CONDITION_MAX - (road >> Roads.CONDITION_SHIFT)
	if work[k] == 0.0:
		var need: float = Roads.MAINT_STONE[road & Roads.KIND] * deficit
		var timber := 0.0
		if world.terrain[at] == WorldData.Terrain.DEEP_WATER:
			var by := world.bridges[at] & Bridges.KIND
			timber = Bridges.MAINT_TIMBER[by] * deficit
			need += Bridges.MAINT_STONE[by] * deficit
		if timber > 0.0 and world.towns.wood[t] < timber or need > 0.0 and world.towns.stone[t] < need:
			next[k] += 1  # No timber or stone to mend it with.
			return next_tile(world, t)
		world.towns.wood[t] -= timber
		world.towns.stone[t] -= need
	work[k] += days
	if work[k] < Roads.MAINT_WORK[road & Roads.KIND] * deficit:
		return at
	Roads.repair(world, at)
	next[k] += 1
	work[k] = 0.0
	_skip_maint(world, k)
	if next[k] >= path.size():
		_remove(k)
		return next_tile(world, t)
	return path[next[k]]


## Moves work `k` past tiles that are already roads of its kind or better, or that can't take
## a road (a street's tile with a building that stays, or deep water it builds no bridge over).
func _skip_laid(world: WorldData, k: int) -> void:
	var path: PackedInt32Array = tiles[k]
	while next[k] < path.size():
		var i := path[next[k]]
		var water := world.terrain[i] == WorldData.Terrain.DEEP_WATER
		if world.roads[i] & Roads.KIND >= kind[k] \
				or not (Roads.can_lay(world, i, street[k] == 1) or (water and bridge[k] != Bridges.Kind.NONE)):
			next[k] += 1
			work[k] = 0.0
		else:
			break


## Moves an upkeep's work `k` past tiles that are no roads or are already in full repair.
func _skip_maint(world: WorldData, k: int) -> void:
	var path: PackedInt32Array = tiles[k]
	while next[k] < path.size():
		var road: int = world.roads[path[next[k]]]
		if road & Roads.KIND == 0 or road >> Roads.CONDITION_SHIFT >= Roads.CONDITION_MAX:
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
	bridge.remove_at(k)
	street.remove_at(k)
	maint.remove_at(k)
	tiles.remove_at(k)
	next.remove_at(k)
	work.remove_at(k)
