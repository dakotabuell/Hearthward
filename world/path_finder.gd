class_name PathFinder
extends RefCounted
## Finds paths across the map for anything that walks: people and animals. Nothing walks
## through a solid building (WorldData.SOLID), though it may go into one at the end.
##
## It's A* over the hexagons, with every step costing the same and the hex distance as the
## guide. Since every step costs the same, the tiles waiting to be looked at are kept in
## buckets by their estimated total, which is quicker than a sorted queue. A search stops
## after `budget` tiles so that a long way round a lake can't stall a day. The path then
## leads to the tile that got closest, and the walker can search again from there.


## The tiles to step on, in order, to get from `from` to `to` (or as close as the search
## got), walking only on terrain whose bit is set in `access` (bits of WorldData.Terrain).
## `neighbours` holds six neighbours per tile in HexGrid.Direction order, -1 off the map.
## The path leaves out `from`, and is empty when there's nowhere closer to go.
static func find(world: WorldData, neighbours: PackedInt32Array, from: int, to: int, access: int,
		budget := 600) -> PackedInt32Array:
	var path := PackedInt32Array()
	if from == to:
		return path
	var came_from := {from: -1}
	var cost := {from: 0}
	var done := {}
	var waiting := {}  # Estimated total cost: an Array of the tiles waiting with it.
	var lowest := distance(world, from, to)
	waiting[lowest] = [from]
	var closest := from
	var closest_distance := lowest
	var looked_at := 0
	while looked_at < budget and not waiting.is_empty():
		while not waiting.has(lowest) or waiting[lowest].is_empty():
			waiting.erase(lowest)
			lowest += 1
		var bucket: Array = waiting[lowest]
		var at: int = bucket.pop_back()
		if bucket.is_empty():
			waiting.erase(lowest)
		if done.has(at):
			continue
		done[at] = true
		if at == to:
			closest = to
			break
		looked_at += 1
		var next_cost: int = cost[at] + 1
		for k in range(at * 6, at * 6 + 6):
			var next := neighbours[k]
			if next < 0 or done.has(next) or not ((access >> world.terrain[next]) & 1 == 1 \
					or world.bridges[next] & Bridges.KIND != 0 and (access >> WorldData.Terrain.SHALLOW_WATER) & 1 == 1) \
					or (next != to and WorldData.SOLID[world.structure[next]] == 1):
				continue
			if cost.has(next) and cost[next] <= next_cost:
				continue
			cost[next] = next_cost
			came_from[next] = at
			var left := distance(world, next, to)
			if left < closest_distance:
				closest_distance = left
				closest = next
			var total := next_cost + left
			if not waiting.has(total):
				waiting[total] = []
			waiting[total].append(next)
			lowest = mini(lowest, total)
	var step := closest
	while step != from:
		path.append(step)
		step = came_from[step]
	path.reverse()
	return path


## The number of steps between two tiles, by index (see HexGrid.distance).
@warning_ignore("integer_division")
static func distance(world: WorldData, a: int, b: int) -> int:
	var w := world.size.x
	var ay := a / w
	var by := b / w
	var dq := (a - ay * w - (ay - (ay & 1)) / 2) - (b - by * w - (by - (by & 1)) / 2)
	var dr := ay - by
	return (absi(dq) + absi(dr) + absi(dq + dr)) / 2
