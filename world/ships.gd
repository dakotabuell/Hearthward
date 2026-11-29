class_name Ships
extends RefCounted
## Ships (docs/humans-plan.md, Phase 8h): boats of planks, and then sailing ships, that
## towns build at a slipway by their dock (see Towns: docks and ships) and moor at it, and
## that their people crew for fishing voyages out on open water, beyond where a canoe goes.
## Each day (advance):
## - A moored ship takes on the hands its town sends it (Towns.Job.SAIL: they walk to the
##   dock and go aboard, People.Task.ABOARD, and from then on are where the ship is, drawn
##   as it). Once it has its crew (CREW), or the few it has have waited WAIT_DAYS, it sets
##   out. None put to sea in winter.
## - It sails SPEED tiles a day along its way out, which it picks as it sets out (route):
##   away from its dock across the water, for up to RANGE tiles.
## - At the end of it, its crew fish, FISH_PER_HAND days of food a day each (more for the
##   ship's nets, CATCH), moving on to richer water as the fish thin out, until its hold is
##   full (HOLD) or they've fished FISHING_DAYS days.
## - Then it sails home the way it came, and at its berth its crew go ashore at the dock and
##   carry the catch home, as fishers do.
## A ship lasts LIFE_YEARS years, and is then broken up; its town builds another. Each
## carries its crew home if its town is no more, or they no longer belong to it, and moves to
## its town's new dock if it built one on the same water.

enum Kind { PLANK_BOAT, SAILING_SHIP }
enum Task { MOORED, OUT, FISHING, HOME }
const NAMES: Array[String] = ["plank boat", "sailing ship"]
const PLURALS: Array[String] = ["plank boats", "sailing ships"]
## By Kind: the hands it takes, the tiles it sails a day, how far out it goes (in tiles from
## its berth), and the days of food its hold takes.
const CREW: Array[int] = [4, 6]
const SPEED: Array[int] = [3, 4]
const RANGE: Array[int] = [12, 20]
const HOLD: Array[float] = [160.0, 320.0]
## Days a ship's first hands wait for the rest before it sets out with those it has.
const WAIT_DAYS := 4
## Days of food each hand catches a day, for the fish they take (CATCH more, for the
## ship's nets), from the richest water at or next to the ship, CASTS times over.
const FISH_PER_HAND := 20.0
const CATCH := 1.5
const CASTS := 3
## Days at the fishing grounds before it heads home with whatever it has.
const FISHING_DAYS := 3
## A ship sets out on a way at least this share of RANGE long, chosen at random.
const SHORTEST_WAY := 0.5
const LIFE_YEARS := 40
## Where in its tile a ship is drawn (AnimalLayer's look bits), one of these by the ship, so
## ships sharing a berth seldom hide one another.
const SPREADS: Array[int] = [40, 8, 54, 22]

## One entry per ship: its town, its Kind, the tile of water it's on, the dock its crews
## board at (a tile of land) and its berth beside it, its Task, the days at it (waiting for
## hands, or fishing), the days of food in its hold, the day it was launched, which way it
## faces, its way out to the fishing grounds (from its berth; home is the way back), how
## far along it it is, and its crew.
var town := PackedInt32Array()
var kind := PackedByteArray()
var tile := PackedInt32Array()
var dock := PackedInt32Array()
var berth := PackedInt32Array()
var task := PackedByteArray()
var busy := PackedInt32Array()
var catch := PackedFloat32Array()
var launched := PackedInt32Array()
var facing_left := PackedByteArray()
var route: Array[PackedInt32Array] = []
var leg := PackedInt32Array()
var crew: Array[PackedInt32Array] = []

# Not saved.
## Where each ship sailed from and the day it did, for drawing it (as People's).
var last_tile := PackedInt32Array()
var step_day := PackedInt32Array()
## Whether the ships have moved, launched or gone since they were last drawn (the world scene
## clears it).
var changed := false
## The ship each town's hands go to (town: ship), worked out each day: one moored at its
## dock, wanting hands.
var _wanting := {}


func count() -> int:
	return town.size()


## How many ships a town has, of a Kind, or of any kind (-1).
func count_of(t: int, ship_kind := -1) -> int:
	var n := 0
	for k in town.size():
		if town[k] == t and (ship_kind < 0 or kind[k] == ship_kind):
			n += 1
	return n


## Works out what isn't saved. Call it once a world is made or loaded.
func prepare(world: WorldData) -> void:
	last_tile = tile.duplicate()
	step_day.resize(tile.size())
	step_day.fill(world.day - 1)
	changed = true
	_find_wanting(world)


## A new ship of `ship_kind` for town `t`, moored at `at` (a tile of water beside its dock,
## `from`).
func launch(world: WorldData, t: int, ship_kind: int, from: int, at: int, day: int) -> void:
	town.append(t)
	kind.append(ship_kind)
	tile.append(at)
	dock.append(from)
	berth.append(at)
	task.append(Task.MOORED)
	busy.append(0)
	catch.append(0.0)
	launched.append(day)
	facing_left.append(0)
	route.append(PackedInt32Array())
	leg.append(0)
	crew.append(PackedInt32Array())
	last_tile.append(at)
	step_day.append(day - 1)
	changed = true
	_find_wanting(world)


## The dock where a ship of town `t` wants hands today, or -1.
func wants_hands(t: int) -> int:
	var k: int = _wanting.get(t, -1)
	return dock[k] if k >= 0 else -1


## Takes person `i` of town `t`, come to the dock, aboard a ship of its that wants hands.
## Returns false if none does any more.
func board(world: WorldData, i: int, t: int, day: int) -> bool:
	var k: int = _wanting.get(t, -1)
	if k < 0 or not _takes_hands(world, k):
		return false
	var hands := crew[k]
	hands.append(i)
	crew[k] = hands
	world.people.go_aboard(world, i, tile[k], day)
	if crew[k].size() >= CREW[kind[k]]:
		_find_wanting(world)
	return true


## Each day: ships take on hands and set out, sail, fish and come home (see the class
## description), and those past their years are broken up.
func advance(world: WorldData, day: int) -> void:
	var winter := world.month() >= 9
	for k in range(town.size() - 1, -1, -1):
		var t := town[k]
		if world.towns.culture[t] < 0:
			_go_ashore(world, k, day)
			_remove(k)
			continue
		_keep_crew(world, k, day)
		match task[k]:
			Task.MOORED:
				if crew[k].is_empty():
					busy[k] = 0
					if day - launched[k] >= LIFE_YEARS * WorldData.DAYS_PER_YEAR:
						_remove(k)  # Broken up.
					else:
						_follow_dock(world, k, day)
					continue
				busy[k] += 1
				if winter or not _has_dock(world, k):
					_go_ashore(world, k, day)
				elif crew[k].size() >= CREW[kind[k]] or busy[k] >= WAIT_DAYS:
					_set_out(world, k, day)
			Task.OUT:
				if crew[k].is_empty() or winter:
					task[k] = Task.HOME
				else:
					_sail(world, k, SPEED[kind[k]], day)
					if leg[k] == route[k].size() - 1:
						task[k] = Task.FISHING
						busy[k] = 0
			Task.FISHING:
				if crew[k].is_empty() or winter:
					task[k] = Task.HOME
				else:
					_fish(world, k, day)
			Task.HOME:
				_sail(world, k, -SPEED[kind[k]], day)
				if leg[k] == 0:
					_go_ashore(world, k, day)
					task[k] = Task.MOORED
					route[k] = PackedInt32Array()
	_find_wanting(world)


## Calls off the voyages of a town that is no more: its ships' crews are put ashore at the
## dock and go home (to the town they now belong to, if any), and its ships are left to rot.
func drop_town(world: WorldData, t: int) -> void:
	for k in range(town.size() - 1, -1, -1):
		if town[k] == t:
			_go_ashore(world, k, world.day)
			_remove(k)
	_find_wanting(world)


## What someone aboard a ship is about, for the HUD: "fishing aboard a sailing ship";
## empty if they're not aboard one.
func describe(i: int) -> String:
	for k in town.size():
		if crew[k].has(i):
			var aboard := "aboard a " + NAMES[kind[k]]
			match task[k]:
				Task.MOORED:
					return "waiting " + aboard
				Task.OUT:
					return "sailing out " + aboard
				Task.FISHING:
					return "fishing " + aboard
				Task.HOME:
					return "sailing home " + aboard
	return ""


## Whether person `i` is aboard any ship.
func is_aboard(i: int) -> bool:
	for k in town.size():
		if crew[k].has(i):
			return true
	return false


## A town's ships for its panel: "2 plank boats and a sailing ship (1 out fishing)";
## empty for none.
func text(t: int) -> String:
	var parts := PackedStringArray()
	var out := 0
	for ship_kind in Kind.size():
		var n := count_of(t, ship_kind)
		if n > 0:
			parts.append(("a " + NAMES[ship_kind]) if n == 1 else "%d %s" % [n, PLURALS[ship_kind]])
	for k in town.size():
		if town[k] == t and task[k] != Task.MOORED:
			out += 1
	if parts.is_empty():
		return ""
	return Towns._list(parts) + (" (%d out fishing)" % out if out > 0 else "")


## The look a ship is drawn with (AnimalLayer's look code, for art/ships.png): its Kind's
## row; at its mooring (the standing pose), fishing (grazing), or under way (lying: sail set,
## between the day's moves; the shader shows the walking frames while it moves); which way
## it faces; and where in its tile.
func look_code(k: int) -> int:
	var pose := 0
	match task[k]:
		Task.OUT, Task.HOME:
			pose = 3
		Task.FISHING:
			pose = 2
	var spread := SPREADS[hash([town[k], launched[k]]) % SPREADS.size()]
	return kind[k] + 16 * pose + 64 * facing_left[k] + 256 * spread


# --- Voyages -----------------------------------------------------------------------------------

## Whether ship `k` takes on hands: moored at its dock, short of a crew, in its years, and
## not in winter.
func _takes_hands(world: WorldData, k: int) -> bool:
	return task[k] == Task.MOORED and crew[k].size() < CREW[kind[k]] and world.month() < 9 \
			and world.day - launched[k] < LIFE_YEARS * WorldData.DAYS_PER_YEAR and _has_dock(world, k)


## Whether ship `k`'s dock still stands, and is its town's.
func _has_dock(world: WorldData, k: int) -> bool:
	return world.structure[dock[k]] == WorldData.Structure.DOCK and world.towns.dock_of(town[k]) == dock[k]


## Moves moored ship `k` to its town's dock, if that's another (the town moved, and built
## one by its new camp) on the same water.
func _follow_dock(world: WorldData, k: int, day: int) -> void:
	var now := world.towns.dock_of(town[k])
	if now < 0 or now == dock[k]:
		return
	var at := world.towns._open_water_beside(world, now)
	var waters := world.ensure_waters()
	if at >= 0 and waters[at] == waters[tile[k]]:
		dock[k] = now
		berth[k] = at
		_move(world, k, at, day)


## Finds, for each town, a ship of its that takes on hands (_takes_hands).
func _find_wanting(world: WorldData) -> void:
	_wanting.clear()
	for k in town.size():
		if not _wanting.has(town[k]) and _takes_hands(world, k):
			_wanting[town[k]] = k


## Drops those of a ship's crew who are no longer aboard it (dead, or gone over to another
## town), putting ashore any who are still aboard.
func _keep_crew(world: WorldData, k: int, day: int) -> void:
	var folk := world.people
	var kept := PackedInt32Array()
	for i in crew[k]:
		if i >= folk.slot_count() or folk.town[i] < 0 or folk.task[i] != People.Task.ABOARD:
			continue
		if folk.town[i] != town[k]:
			folk.go_ashore(world, i, dock[k], 0.0, day)
			continue
		kept.append(i)
	crew[k] = kept


## Sets ship `k` out for the fishing grounds, on a way it picks now (_plan_route).
func _set_out(world: WorldData, k: int, day: int) -> void:
	route[k] = _plan_route(world, k, day)
	leg[k] = 0
	busy[k] = 0
	task[k] = Task.OUT if route[k].size() > 1 else Task.FISHING  # Fishing off the dock, with no way out.


## A ship's way out from its berth: each tile on from the last a tile of the same water,
## further from its dock, or else no nearer (which way, by a roll each step), never back
## over the way; for SHORTEST_WAY to all of its RANGE, as rolled, or until there's no way on.
func _plan_route(world: WorldData, k: int, day: int) -> PackedInt32Array:
	var waters := world.ensure_waters()
	var body := waters[berth[k]]
	var from := dock[k]
	var id := _id(k)
	var steps := int(RANGE[kind[k]] * lerpf(SHORTEST_WAY, 1.0, Towns._roll(world, id, day, 1)))
	var way := PackedInt32Array([berth[k]])
	var at := berth[k]
	for step in steps:
		var here := PathFinder.distance(world, from, at)
		var first := int(Towns._roll(world, id, day, 10 + step) * 6.0)
		var further := -1
		var along := -1
		for d in 6:
			var next := world.neighbour_table[at * 6 + (first + d) % 6]
			if next < 0 or waters[next] != body or way.has(next):
				continue
			var distance := PathFinder.distance(world, from, next)
			if distance > here:
				further = next
				break
			if distance == here and along < 0:
				along = next
		var next := further if further >= 0 else along
		if next < 0:
			break
		way.append(next)
		at = next
	return way


## Sails ship `k` up to `steps` tiles along its way (back towards its berth for minus).
func _sail(world: WorldData, k: int, steps: int, day: int) -> void:
	var way := route[k]
	if way.is_empty():
		leg[k] = 0
		_move(world, k, berth[k], day)
		return
	var to := clampi(leg[k] + steps, 0, way.size() - 1)
	if to == leg[k]:
		return
	leg[k] = to
	_move(world, k, way[to], day)


## A day's fishing for ship `k`: its crew's catch from the richest water at or beside it,
## CASTS times over; when that's half what they wanted or less, it moves on to the richest
## water beside it (so its way home starts there). Home once its hold is full or it has
## fished FISHING_DAYS days.
func _fish(world: WorldData, k: int, day: int) -> void:
	var t := town[k]
	var hands := crew[k].size()
	var catch_rate := CATCH * (Faiths.BLESSED if Faiths.holds(world, t, Faiths.Tenet.WATERS) else 1.0)
	var want := minf(hands * FISH_PER_HAND, HOLD[kind[k]] - catch[k])
	var got := 0.0
	for cast in CASTS:
		if got >= want:
			break
		got += People._take_fish(world, tile[k], (want - got) / catch_rate, day) * catch_rate
	catch[k] += got
	busy[k] += 1
	if busy[k] >= FISHING_DAYS or catch[k] >= HOLD[kind[k]] - 0.5:
		task[k] = Task.HOME
	elif got < want * 0.5:
		var waters := world.ensure_waters()
		var best := -1
		var best_fish := 0.0
		for next in world.neighbours(tile[k]):
			if waters[next] == waters[tile[k]] and not route[k].has(next):
				var fish := People.fish_in(world, next, day)
				if fish > best_fish:
					best_fish = fish
					best = next
		if best >= 0:
			var way := route[k]
			way.append(best)
			route[k] = way
			leg[k] = way.size() - 1
			_move(world, k, best, day)


## Ship `k`'s crew go ashore at its dock with the catch shared out among them, and head home
## with it; the ship is left at its berth, its hold empty.
func _go_ashore(world: WorldData, k: int, day: int) -> void:
	var folk := world.people
	var share := catch[k] / maxf(crew[k].size(), 1.0)
	for i in crew[k]:
		if i < folk.slot_count() and folk.town[i] >= 0 and folk.task[i] == People.Task.ABOARD:
			folk.go_ashore(world, i, dock[k], share, day)
	crew[k] = PackedInt32Array()
	catch[k] = 0.0
	busy[k] = 0
	if tile[k] != berth[k]:
		_move(world, k, berth[k], day)


## Moves ship `k` to tile `at`, with its crew aboard.
@warning_ignore("integer_division")
func _move(world: WorldData, k: int, at: int, day: int) -> void:
	var w := world.size.x
	var from := tile[k]
	var dx := ((at % w) * 2 + ((at / w) & 1)) - ((from % w) * 2 + ((from / w) & 1))
	if dx != 0:
		facing_left[k] = 1 if dx < 0 else 0
	last_tile[k] = from
	tile[k] = at
	step_day[k] = day
	changed = true
	for i in crew[k]:
		world.people.go_aboard(world, i, at, day)


## A number for ship `k`'s rolls (Towns._roll), the same every day of its life.
func _id(k: int) -> int:
	return 9000011 + (hash([town[k], launched[k]]) & 0xFFFFFF)


func _remove(k: int) -> void:
	town.remove_at(k)
	kind.remove_at(k)
	tile.remove_at(k)
	dock.remove_at(k)
	berth.remove_at(k)
	task.remove_at(k)
	busy.remove_at(k)
	catch.remove_at(k)
	launched.remove_at(k)
	facing_left.remove_at(k)
	route.remove_at(k)
	leg.remove_at(k)
	crew.remove_at(k)
	last_tile.remove_at(k)
	step_day.remove_at(k)
	changed = true
