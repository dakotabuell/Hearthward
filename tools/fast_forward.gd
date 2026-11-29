extends SceneTree
## Fast-forwards a world without drawing it: to see how a world develops over the years,
## and to debug long runs. It logs a line every few years and, with --chronicle, the
## chronicle as it's written. Once a year it checks the world's bookkeeping (WorldChecks)
## and reports the first problems it finds, with their dates. With --save, it saves the
## world at the end into the game's saves, to load and look around in.
##
##   tools/godot.sh --headless --script tools/fast_forward.gd -- [options]
##
##   --years N      years to run (50)
##   --size S       a new world's size: small, medium or large (medium)
##   --seed N       a new world's seed (1234)
##   --load NAME    a saved world instead: its name or id, as the Load list shows it
##   --every N      a line every N years (10)
##   --chronicle    print the chronicle as it's written
##   --no-check     don't check the world's bookkeeping
##   --save         save the world at the end
##
## It exits with 1 if the checks found a problem, or the world couldn't be made or loaded.

const SIZES := {"small": WorldSettings.Size.SMALL, "medium": WorldSettings.Size.MEDIUM, "large": WorldSettings.Size.LARGE}
const USAGE := """Fast-forwards a world without drawing it.
  tools/godot.sh --headless --script tools/fast_forward.gd -- [options]
  --years N      years to run (50)
  --size S       a new world's size: small, medium or large (medium)
  --seed N       a new world's seed (1234)
  --load NAME    a saved world instead: its name or id
  --every N      a line every N years (10)
  --chronicle    print the chronicle as it's written
  --no-check     don't check the world's bookkeeping
  --save         save the world at the end"""


func _initialize() -> void:
	var options := _options(OS.get_cmdline_user_args())
	if options.has("help") or options.has("error"):
		print(options.get("error", ""), USAGE)
		quit(1 if options.has("error") else 0)
		return
	var made := Time.get_ticks_msec()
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
		world.name = "Fast forward (%s, seed %d)" % [options.get("size", "medium"), settings.world_seed]
	WorldSimulation.prepare(world)
	var years := int(options.get("years", "50"))
	var every := maxi(int(options.get("every", "10")), 1)
	var chronicle := options.has("chronicle")
	print("%s · %d × %d tiles · seed %d · %s · %d people in %d bands · ready in %.1f s" % [world.name, world.size.x,
			world.size.y, world.world_seed, world.date_text(), world.people.count, world.towns.count(),
			(Time.get_ticks_msec() - made) / 1000.0])
	var fast := FastForward.new(world, years * WorldData.DAYS_PER_YEAR)
	fast.check = not options.has("no-check")
	var told := world.chronicle.added
	var deaths := world.people.deaths.duplicate()
	var stretch_ms := Time.get_ticks_msec()
	var stretch_days := 0
	var started := Time.get_ticks_msec()
	var reported := 0
	for month in years * WorldData.MONTHS_PER_YEAR:
		var day_before := world.day
		fast.run_until(world.day + WorldData.DAYS_PER_MONTH)
		stretch_days += world.day - day_before
		if chronicle:
			told = _print_chronicle(world, told)
		while reported < fast.problems.size():
			print("  PROBLEM ", fast.problems[reported])
			reported += 1
		if (month + 1) % (every * WorldData.MONTHS_PER_YEAR) == 0:
			print(_status(world, deaths, (Time.get_ticks_msec() - stretch_ms) / float(maxi(stretch_days, 1))))
			deaths = world.people.deaths.duplicate()
			stretch_ms = Time.get_ticks_msec()
			stretch_days = 0
	var seconds := (Time.get_ticks_msec() - started) / 1000.0
	print("Ran %d years in %.0f s (%.0f days a second)%s." % [years, seconds, years * WorldData.DAYS_PER_YEAR / maxf(seconds, 0.001),
			"" if not fast.check else (", with no problems found" if fast.problems.is_empty()
			else ", with %d problems found" % fast.problems.size())])
	if options.has("save"):
		world.name = "%s, year %d" % [world.name.split(", year ")[0], world.year()]
		world.save_id = ""
		if WorldSaves.save(world) == OK:
			print("Saved as “%s” (id %s): load it from the main menu." % [world.name, world.save_id])
		else:
			printerr("Couldn't save the world.")
	quit(1 if not fast.problems.is_empty() else 0)


## The options, from arguments like ["--years", "100", "--chronicle"].
func _options(args: PackedStringArray) -> Dictionary:
	var options := {}
	var k := 0
	while k < args.size():
		var arg := args[k].trim_prefix("--")
		if arg in ["chronicle", "no-check", "save", "help"]:
			options[arg] = true
		elif arg in ["years", "size", "seed", "load", "every"] and k + 1 < args.size():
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


## Prints the chronicle entries written since `told` were, and returns how many there are now.
func _print_chronicle(world: WorldData, told: int) -> int:
	var chronicle := world.chronicle
	var new := mini(chronicle.added - told, chronicle.size())
	for k in range(chronicle.size() - new, chronicle.size()):
		print("    %s: %s" % [Chronicle.when(chronicle.days[k]), chronicle.texts[k]])
	return chronicle.added


## "Year 61 · Spring, day 1: 892 people in 30 bands (14 villages) of 5 peoples · New Stone Age
## 30 · …".
func _status(world: WorldData, deaths_before: PackedInt32Array, ms_a_day: float) -> String:
	var towns := world.towns
	var peoples := {}
	var villages := 0
	var sick := 0
	for t in towns.culture.size():
		if towns.culture[t] >= 0:
			peoples[towns.culture[t]] = true
			villages += 1 if towns.settled[t] == 2 else 0
			sick += 1 if towns.disease[t] >= 0 else 0
	var faiths := 0
	for followers in world.faiths.following(world):
		faiths += 1 if followers > 0 else 0
	var ages := {}
	for t in towns.culture.size():
		if towns.culture[t] >= 0:
			var age := Knowledge.age(towns.known[t])
			ages[age] = ages.get(age, 0) + 1
	var ages_text := PackedStringArray()
	for age: String in ages:
		ages_text.append("%s %d" % [age, ages[age]])
	var died := PackedStringArray()
	for cause in People.Death.size():
		died.append("%s %d" % [People.DEATH_NAMES[cause], world.people.deaths[cause] - deaths_before[cause]])
	return "%s: %d people in %d bands (%d villages) of %d peoples · %s · %d faiths · %d wars · sickness in %d bands · died: %s · %.1f ms a day" % [
			world.date_text(), world.people.count, towns.count(), villages, peoples.size(), ", ".join(ages_text), faiths,
			world.relations.war_a.size(), sick, ", ".join(died), ms_a_day]
