extends SceneTree
## Fast-forwards a world without drawing it: to see how a world develops over the years,
## and to debug long runs. It logs a line every few years and, with --chronicle, the
## chronicle as it's written. Once a year it checks the world's bookkeeping (WorldChecks)
## and reports the first problems it finds, with their dates. At the end it counts the
## annals (with --annals, it prints them all). With --save, it saves the world at the end
## into the game's saves, to load and look around in.
##
##   tools/godot.sh --headless --script tools/fast_forward.gd -- [options]
##
##   --years N      years to run (50)
##   --size S       a new world's size: small, medium or large (medium)
##   --seed N       a new world's seed (1234)
##   --load NAME    a saved world instead: its name or id, as the Load list shows it
##   --every N      a line every N years (10)
##   --chronicle    print the chronicle as it's written
##   --annals       print the annals at the end
##   --peoples      add each people's numbers, and the world's networks, to each line, and
##                  print each people's ways at the end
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
  --annals       print the annals at the end
  --peoples      add each people's numbers and the world's networks to each line,
                 and print each people's ways at the end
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
			var line := _status(world, deaths, (Time.get_ticks_msec() - stretch_ms) / float(maxi(stretch_days, 1)))
			print(line + (" · " + _peoples_text(world) if options.has("peoples") else ""))
			deaths = world.people.deaths.duplicate()
			stretch_ms = Time.get_ticks_msec()
			stretch_days = 0
	var seconds := (Time.get_ticks_msec() - started) / 1000.0
	print("Ran %d years in %.0f s (%.0f days a second)%s." % [years, seconds, years * WorldData.DAYS_PER_YEAR / maxf(seconds, 0.001),
			"" if not fast.check else (", with no problems found" if fast.problems.is_empty()
			else ", with %d problems found" % fast.problems.size())])
	print(_annals_summary(world))
	if options.has("peoples"):
		print(_ways_text(world))
	if options.has("annals"):
		for k in world.annals.size():
			print("    %s: %s" % [Chronicle.when(world.annals.days[k]), world.annals.texts[k]])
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
		if arg in ["chronicle", "annals", "peoples", "no-check", "save", "help"]:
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
	return "%s: %d people in %d bands (%d villages) of %d peoples · %s · %d faiths · %s · %d wars · sickness in %d bands · %s · died: %s · %.1f ms a day" % [
			world.date_text(), world.people.count, towns.count(), villages, peoples.size(), ", ".join(ages_text), faiths,
			_realms_text(world), world.relations.war_a.size(), sick, _housing_text(world), ", ".join(died), ms_a_day]


## "housed 45%, 2 villages of 30+ with no home": the share of villages' people their dwellings
## (and the workshops and priests' houses that are homes too) have room for, Humans.PEOPLE_PER_TENT
## to a shelter, and the villages of Humans.FORT_SIZE or more with none at all.
func _housing_text(world: WorldData) -> String:
	var towns := world.towns
	var people := 0
	var housed := 0
	var homeless := 0
	for t in towns.culture.size():
		if towns.culture[t] < 0 or towns.settled[t] != 2:
			continue
		people += towns.size[t]
		housed += mini(towns._huts[t] * Humans.PEOPLE_PER_TENT, towns.size[t])
		if towns._huts[t] == 0 and towns.size[t] >= Humans.FORT_SIZE:
			homeless += 1
	return "housed %d%%, %d villages of %d+ with no home" % [roundi(100.0 * housed / maxf(people, 1.0)), homeless,
			Humans.FORT_SIZE]


## "peoples: Kavari 3120, Avari 2004, …", biggest first: each people's numbers, so a fall that
## strikes one people (a great plague stays among the towns that know each other) shows.
func _peoples_text(world: WorldData) -> String:
	var towns := world.towns
	var counts := {}
	for t in towns.culture.size():
		if towns.culture[t] >= 0:
			counts[towns.culture[t]] = counts.get(towns.culture[t], 0) + towns.size[t]
	var order := counts.keys()
	order.sort_custom(func(a: int, b: int) -> bool: return counts[a] > counts[b])
	var parts := PackedStringArray()
	for culture: int in order:
		parts.append("%s %d" % [world.cultures.people_name(culture), counts[culture]])
	return "peoples: %s · %s" % [", ".join(parts), _networks_text(world)]


## "4 networks, the biggest of 40 towns": the pieces of the world its towns' trade, realms and
## alliances join (Ties.networks, as fragile knowledge and the swelling sickness travel).
func _networks_text(world: WorldData) -> String:
	var pieces := Ties.networks(world, [0.0, 1.0, 1.0, 1.0, 1.0, 1.0, 0.0], Ties.Combine.MOST, Ties.IN_TOUCH)
	var sizes := {}
	for t in pieces.size():
		if pieces[t] >= 0:
			sizes[pieces[t]] = sizes.get(pieces[t], 0) + 1
	var biggest := 0
	for piece: int in sizes:
		biggest = maxi(biggest, sizes[piece])
	return "%d networks, the biggest of %d towns" % [sizes.size(), biggest]


## Each living people's ways, as they were born and as they are now:
## "Ways (born → now):
##   the Kavari (warlike and close-knit), speaking Kavarin (2 sound changes): warlike +0.55 → +0.62 · …".
func _ways_text(world: WorldData) -> String:
	var cultures := world.cultures
	var towns := world.towns
	var living := {}
	for t in towns.culture.size():
		if towns.culture[t] >= 0:
			living[towns.culture[t]] = true
	var lines := PackedStringArray(["Ways (born → now):"])
	for p in cultures.count():
		if not living.has(p):
			continue
		var ways := PackedStringArray()
		for k in Leanings.COUNT:
			var now := cultures.way(p, k)
			ways.append("%s %+.2f → %+.2f" % [Leanings.NAMES[k], now - cultures.drift[p * Leanings.COUNT + k], now])
		var noted := Leanings.ways_text(cultures, p)
		lines.append("  the %s%s, speaking %s (%d sound changes): %s" % [cultures.people_name(p),
				" (%s)" % noted if not noted.is_empty() else "", cultures.tongue_name(p), cultures.stages[p],
				" · ".join(ways)])
	return "\n".join(lines)


## "9 realms (3 kingdoms), the biggest Ostra's: 14 towns, 1203 people".
func _realms_text(world: WorldData) -> String:
	var towns := world.towns
	var realms := 0
	var kingdoms := 0
	var biggest := -1
	var biggest_people := 0
	var biggest_towns := 0
	for t in towns.culture.size():
		if towns.culture[t] < 0 or towns.realm_id[t] < 0:
			continue
		realms += 1
		kingdoms += 1 if towns.kingdom_since[t] >= 0 else 0
		var people := 0
		var realm := Realms.towns_of(world, t)
		for o in realm:
			people += towns.size[o]
		if people > biggest_people:
			biggest = t
			biggest_people = people
			biggest_towns = realm.size()
	if biggest < 0:
		return "no realms"
	return "%d realms (%d kingdoms), the biggest %s's: %d towns, %d people" % [realms, kingdoms, towns.town_name[biggest],
			biggest_towns, biggest_people]


## The annals by kind, and the realms by how they fell: "Annals: 3 kingdom, 12 rebellion, …
## Realms: 40 in all, 31 fallen (12 broke apart, 9 fell to …, …)".
func _annals_summary(world: WorldData) -> String:
	var annals := world.annals
	var kinds := {}
	for k in annals.size():
		var kind: String = Chronicle.Kind.keys()[annals.kinds[k]].to_lower()
		kinds[kind] = kinds.get(kind, 0) + 1
	var counted := PackedStringArray()
	for kind: String in kinds:
		counted.append("%d %s" % [kinds[kind], kind])
	var history := world.history
	var fates := {}
	var fallen := 0
	for r in history.count():
		if history.realm_fell[r] >= 0:
			fallen += 1
			var words := history.realm_fate[r].split(" ")
			var fate := " ".join(words.slice(0, 2))
			fates[fate] = fates.get(fate, 0) + 1
	var fell := PackedStringArray()
	for fate: String in fates:
		fell.append("%d %s" % [fates[fate], fate])
	return "Annals: %s.\nRealms: %d in all, %d fallen (%s)." % [", ".join(counted), history.count(), fallen,
			", ".join(fell)]
