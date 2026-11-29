class_name FastForward
extends RefCounted
## Runs a world on as fast as it will go, without drawing it: for the game's fast forward,
## which runs it on a worker thread while the screen shows how far it has got, and for the
## headless tool (tools/fast_forward.gd), which logs the years as they pass. A world runs
## on exactly as it would at any speed, so a fast-forwarded world is the same as one
## watched all the way.
##
## Once a year it can check the world's bookkeeping (WorldChecks), noting the first day
## something went wrong, which is what makes it useful for debugging long runs.
##
## On a worker thread, only `run` and `stop` touch it there; the game reads how far it has
## got with `progress`, which is guarded by a mutex.

## The world, and the day to run it to.
var world: WorldData
var until_day := 0
## Whether to check the world's bookkeeping once a year, and what was found: each problem
## with the date it was found.
var check := true
var problems := PackedStringArray()
## Whether to work out the terrain's drawing at the end (TerrainLayer.prepare_drawing), for
## the game to show; and the drawing.
var draw_at_end := false
var drawing: Dictionary

var _mutex := Mutex.new()
var _stopping := false
var _progress := {}
var _started_day := 0
var _started_ms := 0


func _init(world_data: WorldData, days: int) -> void:
	world = world_data
	until_day = world.day + days
	_started_day = world.day
	_progress = {"day": world.day, "people": world.people.count, "towns": world.towns.count(), "days_per_second": 0.0,
			"news": "", "done": false}


## Runs the world on to until_day, or until stopped. Then, if asked, works out the drawing.
func run() -> void:
	_started_ms = Time.get_ticks_msec()
	run_until(until_day)
	if draw_at_end:
		drawing = TerrainLayer.prepare_drawing(world)
	_publish(true)


## Runs the world on to `day` (no further than until_day), or until stopped. Returns
## whether it got there.
func run_until(day: int) -> bool:
	if _started_ms == 0:
		_started_ms = Time.get_ticks_msec()
	day = mini(day, until_day)
	while world.day < day:
		if is_stopping():
			return false
		WorldSimulation.advance_day(world)
		# Nothing is drawn as it goes: the game draws the world afresh at the end.
		world.changed_tiles.clear()
		world.wildlife.changed.clear()
		world.people.changed.clear()
		if check and world.day % WorldData.DAYS_PER_YEAR == 1:
			# The day after the yearly recount, when the counts should agree.
			for problem in WorldChecks.problems(world):
				problems.append("%s: %s" % [Chronicle.when(world.day), problem])
		if world.day % 10 == 0:
			_publish(false)
	return world.day >= day


## Asks a run on another thread to stop at the end of the day it's on.
func stop() -> void:
	_mutex.lock()
	_stopping = true
	_mutex.unlock()


func is_stopping() -> bool:
	_mutex.lock()
	var stopping := _stopping
	_mutex.unlock()
	return stopping


## How far it has got, safe to call from another thread: the day, the people and towns,
## days a second, the newest line of the chronicle, and whether it's done.
func progress() -> Dictionary:
	_mutex.lock()
	var copy := _progress.duplicate()
	_mutex.unlock()
	return copy


## The share of the way to until_day it has come, from 0 to 1.
func share_done(day: int) -> float:
	return clampf(float(day - _started_day) / maxi(until_day - _started_day, 1), 0.0, 1.0)


func _publish(done: bool) -> void:
	var seconds := (Time.get_ticks_msec() - _started_ms) / 1000.0
	var chronicle := world.chronicle
	var news := ""
	if chronicle.size() > 0:
		news = "%s: %s" % [Chronicle.when(chronicle.days[chronicle.size() - 1]), chronicle.texts[chronicle.size() - 1]]
	_mutex.lock()
	_progress = {"day": world.day, "people": world.people.count, "towns": world.towns.count(),
			"days_per_second": (world.day - _started_day) / maxf(seconds, 0.001), "news": news, "done": done}
	_mutex.unlock()
