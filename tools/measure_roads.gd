extends SceneTree
## Watches a world's roads over a long run: how they wear, are mended and are lost, and the
## work their upkeep takes (build/issues/trade-routes.md, "Upkeep"). It runs a world for years
## and, every so often, counts the roads by kind and condition, the roads that have dropped a
## kind or gone to nothing since the last count, the road builders at work, and the stone the
## towns hold; and the bridges over deep water, by kind, and the piers left where one was lost;
## and the distinct looks the roads bear (their builders' styles in the regions they run
## through). For the stone-against-dirt trade-off: run it on a Medium world for 300 years.
##
##   tools/godot.sh --headless --script tools/measure_roads.gd -- [options]
##
##   --years N      years to run (300)
##   --size S       a new world's size: small, medium or large (medium)
##   --seed N       a new world's seed (1234)
##   --every N      a line every N years (30)

const SIZES := {"small": WorldSettings.Size.SMALL, "medium": WorldSettings.Size.MEDIUM, "large": WorldSettings.Size.LARGE}
const USAGE := """Watches a world's roads wear, mend and go to ruin over a long run.
  tools/godot.sh --headless --script tools/measure_roads.gd -- [options]
  --years N      years to run (300)
  --size S       a new world's size: small, medium or large (medium)
  --seed N       a new world's seed (1234)
  --every N      a line every N years (30)"""


func _initialize() -> void:
	var options := _options(OS.get_cmdline_user_args())
	if options.has("help") or options.has("error"):
		print(options.get("error", ""), USAGE)
		quit(1 if options.has("error") else 0)
		return
	var settings := WorldSettings.new()
	settings.size = SIZES[options.get("size", "medium")]
	settings.world_seed = int(options.get("seed", "1234"))
	var world := WorldGenerator.generate(settings)
	world.name = "Roads (%s, seed %d)" % [options.get("size", "medium"), settings.world_seed]
	WorldSimulation.prepare(world)
	var years := int(options.get("years", "300"))
	var every := maxi(int(options.get("every", "30")), 1)
	var towns := world.towns
	var people := world.people
	print("%s · %d people in %d bands · %s" % [world.name, people.count, towns.count(), world.date_text()])
	var prev := world.roads.duplicate()
	var road_work_turns := 0  # Turns of a road builder's work, mending or laying.
	var started := Time.get_ticks_msec()
	for day_index in years * WorldData.DAYS_PER_YEAR:
		var first := world.day % Humans.TURN_DAYS
		var i := first
		var n := people.town.size()
		while i < n:
			if people.town[i] >= 0 and people.job[i] == Towns.Job.ROAD and people.task[i] == People.Task.WORK:
				road_work_turns += 1
			i += Humans.TURN_DAYS
		WorldSimulation.advance_day(world)
		world.changed_tiles.clear()
		world.wildlife.changed.clear()
		world.people.changed.clear()
		if (day_index + 1) % (every * WorldData.DAYS_PER_YEAR) == 0:
			_count(world, prev, road_work_turns)
			prev = world.roads.duplicate()
	var seconds := (Time.get_ticks_msec() - started) / 1000.0
	print("Ran %d years in %.0f s. %d turns of road work in all." % [years, seconds, road_work_turns])
	_count(world, prev, road_work_turns)
	quit(0)


## Counts the roads now and the changes since `prev`, and prints a line.
func _count(world: WorldData, prev: PackedByteArray, road_work_turns: int) -> void:
	var roads := world.roads
	var towns := world.towns
	var dirt := 0
	var stone := 0
	var worn := 0
	var fresh := 0
	var to_dirt := 0  # Stone roads worn down to dirt since the last count.
	var to_nothing := 0  # Roads gone to nothing since the last count.
	var laid := 0  # Roads laid since the last count.
	var looks := {}  # The distinct looks the roads bear (WorldData.road_looks).
	for i in roads.size():
		var road: int = roads[i]
		var kind: int = road & Roads.KIND
		var before: int = prev[i] & Roads.KIND
		if kind == Roads.Kind.DIRT:
			dirt += 1
		elif kind == Roads.Kind.STONE:
			stone += 1
		if kind != 0:
			if road >> Roads.CONDITION_SHIFT >= Roads.CONDITION_MAX:
				fresh += 1
			else:
				worn += 1
			if world.road_looks[i] != 0:
				looks[world.road_looks[i]] = true
		if before == Roads.Kind.STONE and (kind == Roads.Kind.DIRT or kind == Roads.Kind.NONE):
			to_dirt += 1
		elif before == Roads.Kind.DIRT and kind == Roads.Kind.NONE:
			to_nothing += 1
		elif before == Roads.Kind.NONE and kind != 0:
			laid += 1
	var bridges := [0, 0, 0]
	var piers := 0
	for i in world.bridges.size():
		if world.bridges[i] & Bridges.RUIN:
			piers += 1
		elif world.bridges[i] & Bridges.KIND:
			bridges[(world.bridges[i] & Bridges.KIND) - 1] += 1
	var stone_held := 0.0
	for t in towns.culture.size():
		if towns.culture[t] >= 0:
			stone_held += towns.stone[t]
	print("  %s: %d wooden, %d timber-on-piers and %d stone bridges, %d left as piers; %d dirt, %d stone roads (%d worn, %d in repair, %d distinct looks); since last: %d laid, %d worn to dirt, %d lost; %d turns of road work; %d stone in store"
			% [world.date_text(), bridges[0], bridges[1], bridges[2], piers, dirt, stone, worn, fresh, looks.size(),
			laid, to_dirt, to_nothing, road_work_turns, roundi(stone_held)])


## The options, from arguments like ["--years", "100"].
func _options(args: PackedStringArray) -> Dictionary:
	var options := {}
	var k := 0
	while k < args.size():
		var arg := args[k].trim_prefix("--")
		if arg in ["help"]:
			options[arg] = true
		elif arg in ["years", "size", "seed", "every"] and k + 1 < args.size():
			options[arg] = args[k + 1]
			k += 1
		else:
			options["error"] = "Unknown option “%s”.\n" % args[k]
		k += 1
	if options.has("size") and not SIZES.has(options.size):
		options["error"] = "Size must be small, medium or large.\n"
	return options