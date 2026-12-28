extends SceneTree
## Counts how a world's people spend their turns: how many person-turns they take walking
## (going to and from work), working, resting, moving camp or aboard a ship, or storing a
## harvest. For the part-4 measurement of setting out from home: run it on the same saved
## worlds with two pieces of code, and compare grown villages' turns.
##
##   tools/godot.sh --headless --script tools/measure_turns.gd -- [options]
##
##   --years N      years to run (10)
##   --size S       a new world's size: small, medium or large (medium)
##   --seed N       a new world's seed (1234)
##   --load NAME    a saved world instead: its name or id
##   --rings N      count only towns of at least this many rings (4)
##   --all          count every settled town's people, not only the grown ones
##   --every N      a line every N years (10)

const SIZES := {"small": WorldSettings.Size.SMALL, "medium": WorldSettings.Size.MEDIUM, "large": WorldSettings.Size.LARGE}
const USAGE := """Counts how a world's people spend their turns.
  tools/godot.sh --headless --script tools/measure_turns.gd -- [options]
  --years N      years to run (10)
  --size S       a new world's size: small, medium or large (medium)
  --seed N       a new world's seed (1234)
  --load NAME    a saved world instead: its name or id
  --rings N      count only towns of at least this many rings (4)
  --all          count every settled town's people, not only the grown ones
  --no-homes     give nobody a home of their own, to measure against the fire
  --from N       count only from N years into the run, to measure a late window
  --every N      a line every N years (10)"""


func _initialize() -> void:
	var options := _options(OS.get_cmdline_user_args())
	if options.has("help") or options.has("error"):
		print(options.get("error", ""), USAGE)
		quit(1 if options.has("error") else 0)
		return
	var world: WorldData
	if options.has("load"):
		world = _load(options.load)
		if world == null:
			printerr("No save called “%s”." % options.load)
			quit(1)
			return
	else:
		var settings := WorldSettings.new()
		settings.size = SIZES[options.get("size", "medium")]
		settings.world_seed = int(options.get("seed", "1234"))
		world = WorldGenerator.generate(settings)
		world.name = "Measure (%s, seed %d)" % [options.get("size", "medium"), settings.world_seed]
	var towns := world.towns
	if options.has("no-homes"):
		towns.give_homes = false  # Nobody gets a home of their own: all walk from the fire.
	WorldSimulation.prepare(world)
	var years := int(options.get("years", "10"))
	var min_rings := int(options.get("rings", "4"))
	var every := maxi(int(options.get("every", "10")), 1)
	var all_towns := options.has("all")
	var from_year := int(options.get("from", "0"))
	var people := world.people
	print("%s · %d people in %d bands · %s%s" % [world.name, people.count, towns.count(), world.date_text(),
			" · no homes of their own" if options.has("no-homes") else ""])
	var walk := 0  # Going to and from work.
	var work := 0  # At work, or hunting.
	var rest := 0  # At rest.
	var move := 0  # Moving camp, or aboard a ship.
	var store := 0  # Storing a harvest.
	var turns := 0
	var job_walk := {}  # Walking turns by job (Towns.Job): which jobs' trips cost the turns.
	var job_work := {}  # Working turns by job.
	var leg_home := 0.0  # Tiles from where a person lives to where they work, summed.
	var leg_fire := 0.0  # The same trips from the town's fire: what part 3 walked.
	var legs := 0  # Trips measured.
	var job_leg_home := {}  # By job: the tiles from a home of their own.
	var job_leg_fire := {}  # By job: the tiles from the fire.
	var job_legs := {}  # By job: how many trips.
	var plan_names := ["grown (no town planning)", "rings", "farmsteads", "blocks", "rows"]
	var plan_counts := []  # Each plan's turns, walking, working and resting, by plan (TownPlans.Plan).
	for _plan in plan_names.size():
		plan_counts.append({"turns": 0, "walk": 0, "work": 0, "rest": 0})
	var started := Time.get_ticks_msec()
	for day_index in years * WorldData.DAYS_PER_YEAR:
		var first := world.day % Humans.TURN_DAYS
		var counting := day_index >= from_year * WorldData.DAYS_PER_YEAR
		var n := people.town.size()
		var i := first
		while i < n:
			var t: int = people.town[i]
			if counting and t >= 0 and (all_towns or (towns.culture[t] >= 0 and towns.settled[t] == 2 and towns.radius[t] >= min_rings)):
				turns += 1
				var task: int = people.task[i]
				var by_job: int = people.job[i]
				match task:
					People.Task.GO, People.Task.RETURN:
						walk += 1
						job_walk[by_job] = job_walk.get(by_job, 0) + 1
						if task == People.Task.GO and by_job > Towns.Job.NONE and people.target[i] >= 0:
							# How far they walk to it from where they live, against the
							# town's fire: what setting out from home saves, on one world.
							var tiles_home := PathFinder.distance(world, people.home_tile(world, i), people.target[i])
							var tiles_fire := PathFinder.distance(world, towns.home[t], people.target[i])
							leg_home += tiles_home
							leg_fire += tiles_fire
							legs += 1
							job_leg_home[by_job] = job_leg_home.get(by_job, 0.0) + tiles_home
							job_leg_fire[by_job] = job_leg_fire.get(by_job, 0.0) + tiles_fire
							job_legs[by_job] = job_legs.get(by_job, 0) + 1
					People.Task.WORK, People.Task.HUNT:
						work += 1
						job_work[by_job] = job_work.get(by_job, 0) + 1
					People.Task.REST:
						rest += 1
					People.Task.MOVE, People.Task.ABOARD:
						move += 1
					People.Task.STORE:
						store += 1
				var counts: Dictionary = plan_counts[TownPlans.plan_of(world, t)]
				counts.turns += 1
				match task:
					People.Task.GO, People.Task.RETURN:
						counts.walk += 1
					People.Task.WORK, People.Task.HUNT:
						counts.work += 1
					People.Task.REST:
						counts.rest += 1
			i += Humans.TURN_DAYS
		WorldSimulation.advance_day(world)
		world.changed_tiles.clear()
		world.wildlife.changed.clear()
		world.people.changed.clear()
		if (day_index + 1) % (every * WorldData.DAYS_PER_YEAR) == 0:
			print("  %s: %d turns, %d walking, %d working" % [world.date_text(), turns, walk, work])
	var seconds := (Time.get_ticks_msec() - started) / 1000.0
	print("Ran %d years in %.0f s. %d turns in %s." % [years, seconds, turns,
			"every settled town" if all_towns else "towns of %d+ rings" % min_rings])
	var homes: Variant = people.get("home")  # Part 3's People has no homes of their own.
	if homes != null:
		var housed := 0
		for i in people.town.size():
			if people.town[i] >= 0 and homes[i] >= 0:
				housed += 1
		print("  at the end: %d people in %d towns, %d of them living in a home of their own." % [
				people.count, towns.count(), housed])
	print("  walking, to and from work: %d (%.1f%%)" % [walk, 100.0 * walk / maxf(float(turns), 1.0)])
	print("  working: %d (%.1f%%)" % [work, 100.0 * work / maxf(float(turns), 1.0)])
	print("  resting: %d (%.1f%%)" % [rest, 100.0 * rest / maxf(float(turns), 1.0)])
	print("  moving camp or aboard: %d (%.1f%%)" % [move, 100.0 * move / maxf(float(turns), 1.0)])
	print("  storing a harvest: %d (%.1f%%)" % [store, 100.0 * store / maxf(float(turns), 1.0)])
	print("  turns of walking to each of working: %.3f" % [float(walk) / maxf(float(work), 1.0)])
	if legs > 0:
		print("  the walk to work, tiles on average: %.2f from a home of their own, %.2f from the town's fire — %.2f saved, on %d trips" % [
				leg_home / float(legs), leg_fire / float(legs), (leg_fire - leg_home) / float(legs), legs])
	var dead := 0
	for k in people.deaths.size():
		dead += people.deaths[k]
	if dead > 0:
		var by_cause := PackedStringArray()
		for k in people.deaths.size():
			if people.deaths[k] > 0:
				by_cause.append("%d of %s" % [people.deaths[k], People.DEATH_NAMES[k]])
		print("  died in the run: %d (%s)" % [dead, ", ".join(by_cause)])
	for plan in plan_names.size():
		var counts: Dictionary = plan_counts[plan]
		if counts.turns == 0:
			continue
		print("  %s: %d turns, %d walking (%.1f%%), %d working (%.1f%%), %.3f walking to each working" % [
				plan_names[plan], counts.turns, counts.walk, 100.0 * counts.walk / counts.turns,
				counts.work, 100.0 * counts.work / counts.turns,
				float(counts.walk) / maxf(float(counts.work), 1.0)])
	var jobs := job_walk.keys()
	jobs.sort_custom(func(a, b): return job_walk[a] > job_walk[b])
	if not jobs.is_empty():
		print("  walking and working by job:")
		for job in jobs:
			var trips: int = job_legs.get(job, 0)
			print("    %s: %d walking, %d working%s" % [
					Towns.JOB_NAMES[job] if job >= 0 and job < Towns.JOB_NAMES.size() else str(job),
					job_walk[job], job_work.get(job, 0),
					", %.2f tiles from home, %.2f from the fire (%d trips)" % [
							job_leg_home.get(job, 0.0) / float(trips), job_leg_fire.get(job, 0.0) / float(trips),
							trips] if trips > 0 else ""])
	quit(0)


## The options, from arguments like ["--years", "100", "--all"].
func _options(args: PackedStringArray) -> Dictionary:
	var options := {}
	var k := 0
	while k < args.size():
		var arg := args[k].trim_prefix("--")
		if arg in ["all", "help", "no-homes"]:
			options[arg] = true
		elif arg in ["years", "size", "seed", "load", "rings", "every", "from"] and k + 1 < args.size():
			options[arg] = args[k + 1]
			k += 1
		else:
			options["error"] = "Unknown option “%s”.\n" % args[k]
		k += 1
	if options.has("size") and not SIZES.has(options.size):
		options["error"] = "Size must be small, medium or large.\n"
	return options


## The save with this id or name (the newest, if several share it), or null.
func _load(name: String) -> WorldData:
	for summary in WorldSaves.list():
		if summary.id == name or summary.get("name", "") == name:
			return WorldSaves.load_world(summary.id)
	return null