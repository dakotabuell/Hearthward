class_name Native
extends RefCounted
## The simulation's native core (docs/humans-plan.md, "Scale"): its hot loops in C++, built
## from native/ as a GDExtension (bin/simcore.gdextension) for the machines the game runs
## on. Where it isn't built, the simulation does the same work in GDScript, the same way, so
## a world unfolds alike with it or without it (tests/smoke_test.gd checks they agree).
##
## So far it takes the first of the people's two passes over their day (People._walk_all):
## everyone idling about camp or walking somewhere; and it looks for food for those who ask
## their town for work (Towns._look_for_food).

## Whether to use the core where it's built: set HEARTHWARD_NATIVE=off in the environment to run
## on the GDScript alone (to compare them, say).
static var enabled := OS.get_environment("HEARTHWARD_NATIVE") != "off"


## Whether the core is built here, and enabled.
static func available() -> bool:
	return enabled and ClassDB.class_exists(&"SimCore")


## A new core, set up with the simulation's rules, or null if it isn't available. Each
## world's simulation keeps its own (People.prepare).
static func core() -> Object:
	if not available():
		return null
	var made: Object = ClassDB.instantiate(&"SimCore")
	var party_jobs := 0
	for job: int in Towns.Job.values():
		if Towns.is_party_job(job):
			party_jobs |= 1 << job
	made.call(&"configure", {
		"turn_days": Humans.TURN_DAYS,
		"work_age": Humans.WORK_YEARS * WorldData.DAYS_PER_YEAR,
		"elder_age": Humans.ELDER_YEARS * WorldData.DAYS_PER_YEAR,
		"access": Humans.ACCESS,
		"boat_access": Humans.BOAT_ACCESS,
		"shallow_water": WorldData.Terrain.SHALLOW_WATER,
		"road_steps": PackedInt32Array(Roads.STEPS),
		"road_kind": Roads.KIND,
		"road_condition": Roads.CONDITION,
		"road_condition_shift": Roads.CONDITION_SHIFT,
		"road_wear_level": Roads.WEAR_LEVEL,
		"path_budget": People.PATH_BUDGET,
		"party_path_budget": People.PARTY_PATH_BUDGET,
		"party_jobs": party_jobs,
		"tame_job": Towns.Job.TAME,
		"chiefdoms": Knowledge.Tech.CHIEFDOMS,
		"boats": PackedInt32Array(Items.BOATS),
		"solid": PackedByteArray(WorldData.SOLID),
		"dwelling": _dwelling_table(),
		"item_kinds": Items.Kind.size(),
		"metal_bit": Items.METAL_BIT,
		"idle_roll": People._Roll.IDLE,
		"rest": People.Task.REST,
		"go": People.Task.GO,
		"work": People.Task.WORK,
		"return": People.Task.RETURN,
		"move": People.Task.MOVE,
		"stand": People.Pose.STAND,
		"walk": People.Pose.WALK,
		"sit": People.Pose.SIT,
		# Food (Towns._look_for_food).
		"forage_share": _by_byte(Humans.FORAGE),
		"plant_forage": _by_byte(Wildlife.PLANT_FORAGE),
		"ground_forage": _by_byte(Wildlife.GROUND_FORAGE),
		"forage_days": Humans.FORAGE_DAYS,
		"fish_days": Humans.FISH_DAYS,
		"shallow_fish": Humans.SHALLOW_FISH,
		"deep_fish": Humans.DEEP_FISH,
		"drought_fish": Weather.DROUGHT_FISH,
		"regrowth_days": Wildlife.REGROWTH_DAYS,
		"deep_water": WorldData.Terrain.DEEP_WATER,
		"weather_grid": Weather.GRID,
		"looks": Towns.LOOKS,
		"food_looks": PackedInt32Array(Towns.FOOD_LOOKS),
		"food_rolls": PackedInt32Array(Towns.FOOD_ROLLS),
		"forage_job": Towns.Job.FORAGE,
	})
	return made


## A table by terrain or vegetation, for every byte a tile can hold (none past the last).
static func _by_byte(values: Array[float]) -> PackedFloat64Array:
	var table := PackedFloat64Array(values)
	table.resize(256)
	return table


## Which buildings are homes of their own (Towns.DWELLINGS), by Structure, for every byte a
## structure can hold (none past the last): where a person's home (People.home) points.
static func _dwelling_table() -> PackedByteArray:
	var table := PackedByteArray()
	table.resize(256)
	for built: int in Towns.DWELLINGS:
		table[built] = 1
	return table
