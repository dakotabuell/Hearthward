class_name WorldSaves
extends RefCounted
## Saving and loading worlds. Each world is one compressed file in `directory`: a short
## summary (what the Load screen lists) followed by the tile data. Files only hold plain
## values, never objects or scripts, so loading one can't run code.

const EXTENSION := "save"
## Version 2 replaced version 1's yes/no "trees" layer with "vegetation". Version 3 added
## the date and the living land: natural fertility, tree ages, wood, food and the last
## crop on each tile. Version 4 maps are hexagonal; the tiles are stored the same way, so
## the square maps of older versions load with every other row shifted. Version 5 added
## the wild animals, and the forage they graze, and version 6 wolves. Version 7 added
## people: their bands, peoples, what the bands think of each other, the chronicle, and
## the camps on the map. Version 8 added what each band knows and is learning, its stone
## and clay, whether it has settled, and its buildings going up. Version 9 added wars,
## truces, vassals, and the raiding, trading and tribute parties on their way. Version 10
## added tools: each town's stock and the tool it's making, and the tool each person
## carries. Version 11 added the town that keeps each tame group of animals. Version 12
## added rule and faith: each town's leader, legitimacy, shaman and faith, each person's
## house, and the faiths and houses. Version 13 added sickness: what each person is sick
## with, until when, and what they're immune to, and each town's outbreak. The weather
## isn't saved: it comes from the seed and the year. Version 14 added metals: the ore in
## each tile and the loads left, each town's bars of metal, which of its tools are metal and
## whether the tool it's making is, and the war gear and ore each person carries. Version 15
## added states and armies: the walls along each tile's edges, the day each town proclaimed
## a kingdom, and the armies in the field and their soldiers. Version 16 added roads: the
## road on each tile, the rings each town builds in, and the roads being built. Version 17
## added work and leisure: each town's unrest, cheer and share out of work, its last
## festival, and this month's asks for work and shifts at its inns. Version 18 added arms of
## quality: each town's skill at making each kind of arms, the quality of its stock of each,
## and those its makers are known for. Version 19 added each town's charcoal, tallow and
## lamp oil, and version 20 ships: where each is, its crew, and its way out to sea. Version 21
## added the rise and fall of realms: the number of the realm each town is the capital of and
## the techs it has forgotten, the day each woman last had a child, the annals, and the
## history of the realms (each realm, its reigns, and the yearly samples). Version 22 added
## gold and silver: each town's treasure and the gold and silver it has found (the ore is in
## the tiles' ore layer, as before). Version 23 added each people's ways, version 24 the
## remains of burned and ruined buildings: what stood on each such tile, and the look it was
## built in (WorldData.remains), version 25 each town's goods (Artisans), and version 26
## names that change: how many sound changes each people's tongue has been through, and how
## far it has come towards its next (Cultures.stages and change), and the people each ruling
## house was founded among (WorldData.house_culture). Version 27 added what each town knows and
## has forgotten of the techs past the first Knowledge.WORD (Towns.known_more and
## forgotten_more), and rulers' tombs: each house's tomb (WorldData.house_tomb) and the house
## each town owes one (Towns.tomb_owed). Saves from before version 3 start the simulation afresh, saves from before
## version 5 get new animals, saves from version 5 get wolves, saves from before version 7 get
## bands of people, the bands of version 7 saves know nothing new yet, those of version 8 saves
## are at peace, those of version 9 saves get the tools their knowledge allows, the animals of
## saves before version 11 are all wild, the towns of saves before version 12 choose their
## leaders afresh, and follow no faith until they learn of the spirits, and the people of saves
## before version 13 are all well and immune to nothing, worlds saved before version 14 get
## their ore laid from their seed, as a new world would, those saved before version 15 have no
## walls, kingdoms or armies, those saved before version 16 no roads, with every town in two
## rings round its fire, those saved before version 17 have nobody out of work or restless,
## those saved before version 18 have plain arms, made with plain skill, those saved before
## version 19 no charcoal, tallow or lamp oil, those saved before version 20 no ships, and those
## saved before version 21 no annals or history: their realms are numbered afresh as they load
## (History.prepare), with nothing forgotten and nobody nursing. (The first version 21 saves
## have nothing forgotten either.) Worlds saved before version 22 get their gold and silver laid
## from their seed, where a new world would have them, on tiles with no ore, and their towns
## have no treasure and have found none. The peoples of worlds saved before version 23 have the
## ways they were born with, as yet unmoved by what has befallen them (Leanings). Worlds saved
## before version 24 don't know what stood where their buildings burned or fell into ruin: those
## are drawn as any burned hut or ruin. The towns of worlds saved before version 25 have made no
## goods. The tongues of worlds saved before version 26 have been through no sound changes yet,
## and their houses keep the names they had, as "the house of Tamo", for good (Names). Towns in
## worlds saved before version 27 know none of the techs from Knowledge.WORD on (the Medieval
## mills and guilds), and what they were mending is told of as new once it's done. Their houses
## (and those of the first version 27 saves) have no tombs, and no town owes one. Version 28
## added the homes a town packs tighter (WorldData.Structure ROW_HOUSES on), which older
## versions can't draw; worlds saved before it load as they were, but their houses of stone
## shelter two households as they load (Humans.HOUSEHOLDS). Version 29 added what each town was
## founded for and its trading hubs (Towns.founded_for and hub): the towns of older worlds were
## founded for their land, and their hubs are told of as they're next weighed, in each town's
## first month of the year. Version 30 added homes of their own: the dwelling each person lives
## in (People.home), and how long each town's walls have stood and how often it's been raided
## (Towns.walls_since and raided). The people of older worlds live by their towns' fires as
## they load, and get homes of their own as their towns' buildings are counted (Towns.prepare).
## Version 31 added the condition of each road (Roads): worn by the year where no town keeps
## it, and mended by its town's road builders. The roads of older worlds are in full repair as
## they load. Version 32 added the bridge on each tile of deep water (Bridges), and the kind
## of bridge each road being built makes over it: older worlds have none, and their roads'
## works build none. Version 33 added the look each road bears (Roads.look_of): its builders'
## style in the region of the land, kept after they are gone. The roads of older worlds bear
## no look yet, and are drawn as their kinds alone, until they're laid again. Version 34 added
## the caravans on the way (Caravans): who goes, what each is on it for, the animals and carts
## with it, its cargo and the way it planned to take. Older worlds have none of them.
##
## Each town's lessons, tools and goods are saved as one value per tech, per kind of tool and
## per trade, so a save from before some were added holds fewer: they're spread out to the
## current count as it loads (see _per_town).
const FORMAT_VERSION := 34
## What the animals' layers hold, for checking them when a save loads.
const ANIMAL_LAYERS := {
	"species": TYPE_PACKED_BYTE_ARRAY, "male": TYPE_PACKED_BYTE_ARRAY, "born": TYPE_PACKED_INT32_ARRAY,
	"tile": TYPE_PACKED_INT32_ARRAY, "energy": TYPE_PACKED_FLOAT32_ARRAY, "thirst": TYPE_PACKED_BYTE_ARRAY,
	"herd": TYPE_PACKED_INT32_ARRAY, "look": TYPE_PACKED_BYTE_ARRAY, "litters": TYPE_PACKED_BYTE_ARRAY,
	"pose": TYPE_PACKED_BYTE_ARRAY, "facing_left": TYPE_PACKED_BYTE_ARRAY,
}
const HERD_LAYERS := {
	"herd_species": TYPE_PACKED_BYTE_ARRAY, "herd_leader": TYPE_PACKED_INT32_ARRAY,
	"herd_home": TYPE_PACKED_INT32_ARRAY, "herd_size": TYPE_PACKED_INT32_ARRAY,
}
## The groups' layer added in version 11.
const HERD_LAYERS_11 := {"herd_owner": TYPE_PACKED_INT32_ARRAY}
## What the people's and towns' layers hold.
const PEOPLE_LAYERS := {
	"town": TYPE_PACKED_INT32_ARRAY, "male": TYPE_PACKED_BYTE_ARRAY, "born": TYPE_PACKED_INT32_ARRAY,
	"tile": TYPE_PACKED_INT32_ARRAY, "names": TYPE_PACKED_STRING_ARRAY, "look": TYPE_PACKED_BYTE_ARRAY,
	"task": TYPE_PACKED_BYTE_ARRAY, "job": TYPE_PACKED_BYTE_ARRAY, "target": TYPE_PACKED_INT32_ARRAY,
	"carried": TYPE_PACKED_FLOAT32_ARRAY, "busy": TYPE_PACKED_BYTE_ARRAY, "pose": TYPE_PACKED_BYTE_ARRAY,
	"facing_left": TYPE_PACKED_BYTE_ARRAY,
}
const TOWN_LAYERS := {
	"town_name": TYPE_PACKED_STRING_ARRAY, "culture": TYPE_PACKED_INT32_ARRAY, "home": TYPE_PACKED_INT32_ARRAY,
	"founded": TYPE_PACKED_INT32_ARRAY, "parent": TYPE_PACKED_INT32_ARRAY, "food": TYPE_PACKED_FLOAT32_ARRAY,
	"wood": TYPE_PACKED_FLOAT32_ARRAY, "ration": TYPE_PACKED_FLOAT32_ARRAY,
}
## The towns' layers added in version 8, and its buildings going up.
const TOWN_LAYERS_8 := {
	"stone": TYPE_PACKED_FLOAT32_ARRAY, "clay": TYPE_PACKED_FLOAT32_ARRAY, "settled": TYPE_PACKED_BYTE_ARRAY,
	"known": TYPE_PACKED_INT64_ARRAY,
}
const SITE_LAYERS := {
	"site_tile": TYPE_PACKED_INT32_ARRAY, "site_town": TYPE_PACKED_INT32_ARRAY, "site_kind": TYPE_PACKED_BYTE_ARRAY,
	"site_work": TYPE_PACKED_FLOAT32_ARRAY,
}
## The towns' layers added in version 10, and the people's.
const TOWN_LAYERS_10 := {
	"made": TYPE_PACKED_INT32_ARRAY, "craft_kind": TYPE_PACKED_BYTE_ARRAY, "craft_work": TYPE_PACKED_FLOAT32_ARRAY,
}
const PEOPLE_LAYERS_10 := {"tool": TYPE_PACKED_BYTE_ARRAY}
## The towns' layer added in version 9, and the wars and parties.
const TOWN_LAYERS_9 := {"overlord": TYPE_PACKED_INT32_ARRAY}
## The towns' layers added in version 12, the people's, and the faiths'.
const TOWN_LAYERS_12 := {
	"leader": TYPE_PACKED_INT32_ARRAY, "leader_born": TYPE_PACKED_INT32_ARRAY, "leader_since": TYPE_PACKED_INT32_ARRAY,
	"legitimacy": TYPE_PACKED_FLOAT32_ARRAY, "ruling_house": TYPE_PACKED_INT32_ARRAY, "shaman": TYPE_PACKED_INT32_ARRAY,
	"shaman_born": TYPE_PACKED_INT32_ARRAY, "faith": TYPE_PACKED_INT32_ARRAY,
}
const PEOPLE_LAYERS_12 := {"house": TYPE_PACKED_INT32_ARRAY}
## The towns' and people's layers added in version 13.
const TOWN_LAYERS_13 := {
	"disease": TYPE_PACKED_INT32_ARRAY, "outbreak_began": TYPE_PACKED_INT32_ARRAY,
	"outbreak_dead": TYPE_PACKED_INT32_ARRAY,
}
const PEOPLE_LAYERS_13 := {
	"sick": TYPE_PACKED_BYTE_ARRAY, "sick_until": TYPE_PACKED_INT32_ARRAY, "immune": TYPE_PACKED_BYTE_ARRAY,
}
## The towns' and people's layers added in version 14 (besides the towns' metals, three to a
## town, and metal_items, one per kind of tool).
const TOWN_LAYERS_14 := {"craft_metal": TYPE_PACKED_BYTE_ARRAY}
const PEOPLE_LAYERS_14 := {"kit": TYPE_PACKED_BYTE_ARRAY}
## The towns' layer added in version 16, and the roads being built.
const TOWN_LAYERS_16 := {"radius": TYPE_PACKED_BYTE_ARRAY}
const ROAD_WORK_LAYERS := {
	"town": TYPE_PACKED_INT32_ARRAY, "kind": TYPE_PACKED_BYTE_ARRAY, "street": TYPE_PACKED_BYTE_ARRAY,
	"next": TYPE_PACKED_INT32_ARRAY, "work": TYPE_PACKED_FLOAT32_ARRAY, "sizes": TYPE_PACKED_INT32_ARRAY,
}
## The road works' layer added in version 31: which of them are upkeeps (Roads._plan_upkeep).
const ROAD_WORK_LAYERS_31 := {"maint": TYPE_PACKED_BYTE_ARRAY}
## The road works' layer added in version 32: the kind of bridge each builds over deep water.
const ROAD_WORK_LAYERS_32 := {"bridge": TYPE_PACKED_BYTE_ARRAY}
## The towns' layers added in version 17.
const TOWN_LAYERS_17 := {
	"unrest": TYPE_PACKED_FLOAT32_ARRAY, "cheer": TYPE_PACKED_FLOAT32_ARRAY, "out_of_work": TYPE_PACKED_FLOAT32_ARRAY,
	"feasted": TYPE_PACKED_INT32_ARRAY, "asks": TYPE_PACKED_INT32_ARRAY, "idle_asks": TYPE_PACKED_INT32_ARRAY,
	"inn_shifts": TYPE_PACKED_INT32_ARRAY,
}
## The towns' layers added in version 18: one value a town (arms_renown), and one for each of
## Arms.KINDS (ARMS_LAYERS).
const TOWN_LAYERS_18 := {"arms_renown": TYPE_PACKED_BYTE_ARRAY}
const ARMS_LAYERS := ["arms_skill", "arms_quality"]
## The towns' layers added in version 19.
const TOWN_LAYERS_19 := {
	"charcoal": TYPE_PACKED_FLOAT32_ARRAY, "tallow": TYPE_PACKED_FLOAT32_ARRAY, "oil": TYPE_PACKED_FLOAT32_ARRAY,
}
## The ships' layers, added in version 20, besides their ways out (route_tiles, route_sizes
## long each) and their crews (crew_people, crew_sizes each).
const SHIP_LAYERS := {
	"town": TYPE_PACKED_INT32_ARRAY, "kind": TYPE_PACKED_BYTE_ARRAY, "tile": TYPE_PACKED_INT32_ARRAY,
	"dock": TYPE_PACKED_INT32_ARRAY, "berth": TYPE_PACKED_INT32_ARRAY, "task": TYPE_PACKED_BYTE_ARRAY,
	"busy": TYPE_PACKED_INT32_ARRAY, "catch": TYPE_PACKED_FLOAT32_ARRAY, "launched": TYPE_PACKED_INT32_ARRAY,
	"facing_left": TYPE_PACKED_BYTE_ARRAY, "leg": TYPE_PACKED_INT32_ARRAY, "route_sizes": TYPE_PACKED_INT32_ARRAY,
	"crew_sizes": TYPE_PACKED_INT32_ARRAY,
}
## The towns' layers added in version 21; the annals'; and the history's: its realms, their
## reigns, the yearly samples of the world and of the realms in each (HISTORY_SAMPLED_LAYERS,
## as long as the samples say), and the sicknesses told of as great plagues (an int).
const TOWN_LAYERS_21 := {"realm_id": TYPE_PACKED_INT32_ARRAY, "forgotten": TYPE_PACKED_INT64_ARRAY}
## Each town's treasure, and the gold and silver it has found (version 22).
const TOWN_LAYERS_22 := {"gold": TYPE_PACKED_FLOAT32_ARRAY, "silver": TYPE_PACKED_FLOAT32_ARRAY,
		"found": TYPE_PACKED_BYTE_ARRAY}
## What each town knows and has forgotten of the techs from Knowledge.WORD on (version 27).
const TOWN_LAYERS_27 := {"known_more": TYPE_PACKED_INT64_ARRAY, "forgotten_more": TYPE_PACKED_INT64_ARRAY}
## What each town was founded for, and whether it's a trading hub (version 29).
const TOWN_LAYERS_29 := {"founded_for": TYPE_PACKED_BYTE_ARRAY, "hub": TYPE_PACKED_BYTE_ARRAY}
## How long each town's walls have stood, and how often it's been raided (version 30).
const TOWN_LAYERS_30 := {"walls_since": TYPE_PACKED_INT32_ARRAY, "raided": TYPE_PACKED_INT32_ARRAY}
## The sites' layer added in version 27: which mend what stood there.
const SITE_LAYERS_27 := {"site_repair": TYPE_PACKED_BYTE_ARRAY}
## Rulers' tombs, also version 27 (but the first version 27 saves have none): the house each
## town owes a tomb (Towns.tomb_owed), and each house's tomb (WorldData.house_tomb).
const TOWN_LAYERS_TOMBS := {"tomb_owed": TYPE_PACKED_INT32_ARRAY}
const PEOPLE_LAYERS_21 := {"last_child": TYPE_PACKED_INT32_ARRAY}
## The dwelling each person lives in (version 30).
const PEOPLE_LAYERS_30 := {"home": TYPE_PACKED_INT32_ARRAY}
const ANNAL_LAYERS := {
	"days": TYPE_PACKED_INT32_ARRAY, "kinds": TYPE_PACKED_BYTE_ARRAY, "texts": TYPE_PACKED_STRING_ARRAY,
	"realms": TYPE_PACKED_INT32_ARRAY,
}
const REALM_LAYERS := {
	"realm_name": TYPE_PACKED_STRING_ARRAY, "realm_culture": TYPE_PACKED_INT32_ARRAY,
	"realm_capital": TYPE_PACKED_INT32_ARRAY, "realm_seat": TYPE_PACKED_INT32_ARRAY,
	"realm_began": TYPE_PACKED_INT32_ARRAY, "realm_kingdom": TYPE_PACKED_INT32_ARRAY,
	"realm_fell": TYPE_PACKED_INT32_ARRAY, "realm_founder": TYPE_PACKED_STRING_ARRAY,
	"realm_fate": TYPE_PACKED_STRING_ARRAY, "peak_people": TYPE_PACKED_INT32_ARRAY,
	"peak_towns": TYPE_PACKED_INT32_ARRAY, "peak_day": TYPE_PACKED_INT32_ARRAY,
	"cohesion": TYPE_PACKED_FLOAT32_ARRAY, "glory": TYPE_PACKED_FLOAT32_ARRAY, "last_war": TYPE_PACKED_INT32_ARRAY,
	"foreign_war": TYPE_PACKED_INT32_ARRAY, "dynasty": TYPE_PACKED_INT32_ARRAY,
	"dynasty_since": TYPE_PACKED_INT32_ARRAY, "dynasty_rulers": TYPE_PACKED_INT32_ARRAY,
	"claim": TYPE_PACKED_INT32_ARRAY,
}
const REIGN_LAYERS := {
	"reign_realm": TYPE_PACKED_INT32_ARRAY, "reign_ruler": TYPE_PACKED_STRING_ARRAY,
	"reign_house": TYPE_PACKED_INT32_ARRAY, "reign_title": TYPE_PACKED_STRING_ARRAY,
	"reign_began": TYPE_PACKED_INT32_ARRAY, "reign_ended": TYPE_PACKED_INT32_ARRAY,
	"reign_end": TYPE_PACKED_STRING_ARRAY,
}
const HISTORY_SAMPLE_LAYERS := {
	"sample_day": TYPE_PACKED_INT32_ARRAY, "world_people": TYPE_PACKED_INT32_ARRAY,
	"world_towns": TYPE_PACKED_INT32_ARRAY, "world_era": TYPE_PACKED_FLOAT32_ARRAY,
	"sample_first": TYPE_PACKED_INT32_ARRAY,
}
const HISTORY_SAMPLED_LAYERS := {
	"sampled_realm": TYPE_PACKED_INT32_ARRAY, "sampled_towns": TYPE_PACKED_INT32_ARRAY,
	"sampled_people": TYPE_PACKED_INT32_ARRAY,
}
## The towns' layer added in version 15, and the armies'.
const TOWN_LAYERS_15 := {"kingdom_since": TYPE_PACKED_INT32_ARRAY}
const ARMY_LAYERS := {
	"realm": TYPE_PACKED_INT32_ARRAY, "target": TYPE_PACKED_INT32_ARRAY, "kind": TYPE_PACKED_BYTE_ARRAY,
	"phase": TYPE_PACKED_BYTE_ARRAY, "raised": TYPE_PACKED_INT32_ARRAY, "siege_since": TYPE_PACKED_INT32_ARRAY,
	"mustered": TYPE_PACKED_INT32_ARRAY, "foe": TYPE_PACKED_INT32_ARRAY, "sizes": TYPE_PACKED_INT32_ARRAY,
}
const FAITH_LAYERS := {
	"deity": TYPE_PACKED_STRING_ARRAY, "spirit": TYPE_PACKED_BYTE_ARRAY, "tenets": TYPE_PACKED_INT32_ARRAY,
	"people": TYPE_PACKED_INT32_ARRAY, "founded": TYPE_PACKED_INT32_ARRAY, "parent": TYPE_PACKED_INT32_ARRAY,
}
const WAR_LAYERS := {
	"war_a": TYPE_PACKED_INT32_ARRAY, "war_b": TYPE_PACKED_INT32_ARRAY, "war_since": TYPE_PACKED_INT32_ARRAY,
	"war_losses_a": TYPE_PACKED_INT32_ARRAY, "war_losses_b": TYPE_PACKED_INT32_ARRAY,
	"war_last_raid": TYPE_PACKED_INT32_ARRAY,
}
const PARTY_LAYERS := {
	"from": TYPE_PACKED_INT32_ARRAY, "to": TYPE_PACKED_INT32_ARRAY, "kind": TYPE_PACKED_BYTE_ARRAY,
	"launched": TYPE_PACKED_INT32_ARRAY, "goods": TYPE_PACKED_BYTE_ARRAY, "amount": TYPE_PACKED_FLOAT32_ARRAY,
	"sizes": TYPE_PACKED_INT32_ARRAY,
}
## The caravans' layers added in version 34: each caravan's town, destination, day it set out,
## the carts it fields, and its people, what they are on it for, the pack animals riding with
## it, its cargo and its planned way, flattened with a size vector each (the roles run with the
## people, and the cargo's goods and amounts with each other).
const CARAVAN_LAYERS := {
	"from": TYPE_PACKED_INT32_ARRAY, "to": TYPE_PACKED_INT32_ARRAY, "launched": TYPE_PACKED_INT32_ARRAY,
	"carts": TYPE_PACKED_INT32_ARRAY, "people": TYPE_PACKED_INT32_ARRAY, "roles": TYPE_PACKED_BYTE_ARRAY,
	"carriers": TYPE_PACKED_INT32_ARRAY, "cargo_goods": TYPE_PACKED_BYTE_ARRAY,
	"cargo_amount": TYPE_PACKED_FLOAT32_ARRAY, "routes": TYPE_PACKED_INT32_ARRAY,
	"people_sizes": TYPE_PACKED_INT32_ARRAY, "carrier_sizes": TYPE_PACKED_INT32_ARRAY,
	"cargo_sizes": TYPE_PACKED_INT32_ARRAY, "route_sizes": TYPE_PACKED_INT32_ARRAY,
}
const MODIFIER_LAYERS := {
	"mod_a": TYPE_PACKED_INT32_ARRAY, "mod_b": TYPE_PACKED_INT32_ARRAY, "mod_reason": TYPE_PACKED_BYTE_ARRAY,
	"mod_value": TYPE_PACKED_FLOAT32_ARRAY, "mod_day": TYPE_PACKED_INT32_ARRAY,
}
const CHRONICLE_LAYERS := {
	"days": TYPE_PACKED_INT32_ARRAY, "kinds": TYPE_PACKED_BYTE_ARRAY, "texts": TYPE_PACKED_STRING_ARRAY,
	"towns": TYPE_PACKED_INT32_ARRAY,
}
const OLDEST_VERSION := 1

## Where saves are kept. The smoke test points this somewhere else.
static var directory := "user://saves"


## Saves `world`, replacing its previous save if it has one. Returns OK or the error.
static func save(world: WorldData) -> Error:
	var error := DirAccess.make_dir_recursive_absolute(directory)
	if error != OK:
		return error
	if world.save_id.is_empty():
		world.save_id = "%d-%d" % [int(Time.get_unix_time_from_system()), randi() % 1000000]
	# Write a temporary file first, so a crash halfway through can't ruin the last save.
	var path := _path(world.save_id)
	var file := FileAccess.open_compressed(path + ".tmp", FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if file == null:
		return FileAccess.get_open_error()
	file.store_var({
		"version": FORMAT_VERSION,
		"name": world.name,
		"saved_at": int(Time.get_unix_time_from_system()),
		"size": world.size,
		"seed": world.world_seed,
		"day": world.day,
		"day_progress": world.day_progress,
	})
	file.store_var({
		"terrain": world.terrain,
		"elevation": world.elevation,
		"fertility": world.fertility,
		"natural_fertility": world.natural_fertility,
		"vegetation": world.vegetation,
		"plant_age": world.plant_age,
		"wood": world.wood,
		"food": world.food,
		"last_crop": world.last_crop,
		"forage": world.forage,
		"forage_grown": world.forage_grown,
		"structure": world.structure,
		"ore": world.ore,
		"ore_left": world.ore_left,
		"walls": world.walls,
		"roads": world.roads,
		"bridges": world.bridges,
		"road_looks": world.road_looks,
	})
	var animals := {"abundance": world.wildlife.abundance}
	for layer: String in ANIMAL_LAYERS.keys() + HERD_LAYERS.keys() + HERD_LAYERS_11.keys():
		animals[layer] = world.wildlife.get(layer)
	file.store_var(animals)
	file.store_var(_society(world))
	error = file.get_error()
	file.close()
	if error != OK:
		return error
	return DirAccess.rename_absolute(path + ".tmp", path)


## A summary of every save, newest first. Each has an "id" (for load_world and delete),
## "name", "saved_at" (Unix time), "size", "seed" and, from version 3, "day" (and, in newer
## saves, "day_progress": how far through the day it was).
static func list() -> Array[Dictionary]:
	var saves: Array[Dictionary] = []
	if not DirAccess.dir_exists_absolute(directory):
		return saves
	for file_name in DirAccess.get_files_at(directory):
		if file_name.get_extension() != EXTENSION:
			continue
		var file := FileAccess.open_compressed(directory.path_join(file_name), FileAccess.READ,
				FileAccess.COMPRESSION_ZSTD)
		if file == null:
			continue
		var summary: Variant = file.get_var()
		if summary is Dictionary and _is_readable_version(summary.get("version")):
			summary["id"] = file_name.get_basename()
			saves.append(summary)
	saves.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.saved_at > b.saved_at)
	return saves


## Loads a save by id. Returns null if it is missing, damaged or from another version.
static func load_world(id: String) -> WorldData:
	if not FileAccess.file_exists(_path(id)):
		return null
	var file := FileAccess.open_compressed(_path(id), FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if file == null:
		return null
	var summary: Variant = file.get_var()
	var tiles: Variant = file.get_var()
	if not (summary is Dictionary and tiles is Dictionary) or not _is_readable_version(summary.get("version")):
		return null
	if not (summary.get("size") is Vector2i and summary.get("seed") is int and summary.get("name") is String):
		return null
	var version: int = summary.version
	var world := WorldData.new(summary.size, summary.seed)
	world.name = summary.name
	world.save_id = id
	var count := world.size.x * world.size.y
	var layers := {
		"terrain": TYPE_PACKED_BYTE_ARRAY,
		"elevation": TYPE_PACKED_FLOAT32_ARRAY,
		"fertility": TYPE_PACKED_FLOAT32_ARRAY,
	}
	if version == 1:
		layers["trees"] = TYPE_PACKED_BYTE_ARRAY
	else:
		layers["vegetation"] = TYPE_PACKED_BYTE_ARRAY
	if version >= 3:
		layers.merge({
			"natural_fertility": TYPE_PACKED_FLOAT32_ARRAY,
			"plant_age": TYPE_PACKED_BYTE_ARRAY,
			"wood": TYPE_PACKED_FLOAT32_ARRAY,
			"food": TYPE_PACKED_FLOAT32_ARRAY,
			"last_crop": TYPE_PACKED_BYTE_ARRAY,
		})
		if not summary.get("day") is int:
			return null
	if version >= 5:
		layers.merge({"forage": TYPE_PACKED_FLOAT32_ARRAY, "forage_grown": TYPE_PACKED_FLOAT32_ARRAY})
	if version >= 7:
		layers["structure"] = TYPE_PACKED_BYTE_ARRAY
	if version >= 14:
		layers.merge({"ore": TYPE_PACKED_BYTE_ARRAY, "ore_left": TYPE_PACKED_BYTE_ARRAY})
	if version >= 15:
		layers["walls"] = TYPE_PACKED_BYTE_ARRAY
	if version >= 16:
		layers["roads"] = TYPE_PACKED_BYTE_ARRAY
	if version >= 32:
		layers["bridges"] = TYPE_PACKED_BYTE_ARRAY
	if version >= 33:
		layers["road_looks"] = TYPE_PACKED_BYTE_ARRAY
	for layer: String in layers:
		if not _is_array(tiles.get(layer), layers[layer], count):
			return null
	var animals: Variant = file.get_var() if version >= 5 else null
	if version >= 5 and not _valid_animals(animals, count, version):
		return null
	var society: Variant = file.get_var() if version >= 7 else null
	if version >= 7 and not _valid_society(society, count, version):
		return null
	if version >= 11 and not _valid_owners(animals.herd_owner, society.towns.culture.size()):
		return null

	world.terrain = tiles.terrain
	world.elevation = tiles.elevation
	world.fertility = tiles.fertility
	world.vegetation = _vegetation_from_trees(tiles.trees, world.terrain) if version == 1 else tiles.vegetation
	if version >= 14:
		world.ore = tiles.ore
		world.ore_left = tiles.ore_left
		if version < 22:
			WorldGenerator.lay_ore(world, true)  # Their gold and silver, from the seed.
	else:
		WorldGenerator.lay_ore(world)
	if version >= 15:
		world.walls = tiles.walls
	if version >= 32:
		world.bridges = tiles.bridges
	elif world.bridges.size() != tiles.terrain.size():
		world.bridges.resize(tiles.terrain.size())  # Worlds from before bridges have none.
	if version >= 33:
		world.road_looks = tiles.road_looks
	elif world.road_looks.size() != tiles.terrain.size():
		world.road_looks.resize(tiles.terrain.size())  # Worlds from before road looks have none.
	if version >= 16:
		world.roads = tiles.roads
		if version < 31:
			for i in world.roads.size():
				if world.roads[i] & Roads.KIND:
					world.roads[i] |= Roads.CONDITION_MAX << Roads.CONDITION_SHIFT
	if version < 3:
		WorldSimulation.establish(world)
	else:
		world.day = summary.day
		# How far through that day it was saved. Optional: older saves were made between days.
		var progress: Variant = summary.get("day_progress", 0.0)
		world.day_progress = clampf(progress, 0.0, 0.999) if progress is float else 0.0
		world.natural_fertility = tiles.natural_fertility
		world.plant_age = tiles.plant_age
		world.wood = tiles.wood
		world.food = tiles.food
		world.last_crop = tiles.last_crop
	if version < 5:
		world.wildlife.populate(world, WorldSettings.Amount.NORMAL)
		return world
	world.forage = tiles.forage
	world.forage_grown = tiles.forage_grown
	world.wildlife.abundance = animals.abundance
	for layer: String in ANIMAL_LAYERS.keys() + HERD_LAYERS.keys():
		world.wildlife.set(layer, animals[layer])
	if version >= 11:
		world.wildlife.herd_owner = animals.herd_owner
	if version < 6:
		world.wildlife.populate_kind(world, Species.Kind.WOLF)
	if version < 7:
		_add_people(world)
		return world
	world.structure = tiles.structure
	for layer: String in PEOPLE_LAYERS:
		world.people.set(layer, society.people[layer])
	for layer: String in TOWN_LAYERS:
		world.towns.set(layer, society.towns[layer])
	if version >= 10:
		for layer: String in PEOPLE_LAYERS_10:
			world.people.set(layer, society.people[layer])
		for layer: String in TOWN_LAYERS_10:
			world.towns.set(layer, society.towns[layer])
		world.towns.items = _per_town(society.towns.items, society.towns.culture.size(), Items.Kind.size())
	if version >= 8:
		for layer: String in TOWN_LAYERS_8:
			world.towns.set(layer, society.towns[layer])
		world.towns.lessons = _per_town(society.towns.lessons, society.towns.culture.size(), Knowledge.Tech.size())
		for layer: String in SITE_LAYERS:
			world.towns.set(layer, society.sites[layer])
	if version >= 9:
		world.towns.overlord = society.towns.overlord
		for layer: String in WAR_LAYERS:
			world.relations.set(layer, society.wars[layer])
		for k in society.truce_pairs.size():
			world.relations.truces[society.truce_pairs[k]] = society.truce_days[k]
		var parties := world.parties
		for layer: String in PARTY_LAYERS:
			if layer != "sizes":
				parties.set(layer, society.parties[layer])
		var first := 0
		for party_size: int in society.parties.sizes:
			parties.members.append(society.parties.people.slice(first, first + party_size))
			first += party_size
	if version >= 12:
		for layer: String in TOWN_LAYERS_12:
			world.towns.set(layer, society.towns[layer])
		for layer: String in PEOPLE_LAYERS_12:
			world.people.set(layer, society.people[layer])
		for layer: String in FAITH_LAYERS:
			world.faiths.set(layer, society.faiths[layer])
		world.houses = society.houses
	if version >= 13:
		for layer: String in TOWN_LAYERS_13:
			world.towns.set(layer, society.towns[layer])
		for layer: String in PEOPLE_LAYERS_13:
			world.people.set(layer, society.people[layer])
	if version >= 14:
		for layer: String in TOWN_LAYERS_14:
			world.towns.set(layer, society.towns[layer])
		for layer: String in PEOPLE_LAYERS_14:
			world.people.set(layer, society.people[layer])
		world.towns.metals = society.towns.metals
		world.towns.metal_items = _per_town(society.towns.metal_items, society.towns.culture.size(), Items.Kind.size())
	if version >= 15:
		for layer: String in TOWN_LAYERS_15:
			world.towns.set(layer, society.towns[layer])
		var armies := world.armies
		for layer: String in ARMY_LAYERS:
			if layer != "sizes":
				armies.set(layer, society.armies[layer])
		var first := 0
		for army_size: int in society.armies.sizes:
			armies.members.append(society.armies.people.slice(first, first + army_size))
			first += army_size
		first = 0
		for engine_count: int in society.armies.get("engine_sizes", PackedInt32Array()):
			armies.engines.append(society.armies.engine_tiles.slice(first, first + engine_count))
			first += engine_count
	if version >= 16:
		for layer: String in TOWN_LAYERS_16:
			world.towns.set(layer, society.towns[layer])
		var works := world.road_works
		for layer: String in ROAD_WORK_LAYERS:
			if layer != "sizes":
				works.set(layer, society.road_works[layer])
		var first := 0
		for work_size: int in society.road_works.sizes:
			works.tiles.append(society.road_works.path_tiles.slice(first, first + work_size))
			first += work_size
		if version >= 31:
			for layer: String in ROAD_WORK_LAYERS_31:
				works.set(layer, society.road_works[layer])
		else:
			works.maint.resize(works.town.size())  # Saves from before upkeeps have none of them.
		if version >= 32:
			works.set("bridge", society.road_works.bridge)
		else:
			works.bridge.resize(works.town.size())  # And from before bridges, none of these.
	if version >= 17:
		for layer: String in TOWN_LAYERS_17:
			world.towns.set(layer, society.towns[layer])
	if version >= 18:
		for layer: String in TOWN_LAYERS_18.keys() + ARMS_LAYERS:
			world.towns.set(layer, society.towns[layer])
	if version >= 19:
		for layer: String in TOWN_LAYERS_19:
			world.towns.set(layer, society.towns[layer])
	if version >= 20:
		var ships := world.ships
		var saved: Dictionary = society.ships
		for layer: String in SHIP_LAYERS:
			if not layer.ends_with("_sizes"):
				ships.set(layer, saved[layer])
		var first := 0
		for way_size: int in saved.route_sizes:
			ships.route.append(saved.route_tiles.slice(first, first + way_size))
			first += way_size
		first = 0
		for crew_size: int in saved.crew_sizes:
			ships.crew.append(saved.crew_people.slice(first, first + crew_size))
			first += crew_size
	if version >= 21:
		for layer: String in TOWN_LAYERS_21:
			if society.towns.has(layer):
				world.towns.set(layer, society.towns[layer])
		for layer: String in PEOPLE_LAYERS_21:
			world.people.set(layer, society.people[layer])
		for layer: String in ANNAL_LAYERS:
			world.annals.set(layer, society.annals[layer])
		for layer: String in REALM_LAYERS.keys() + REIGN_LAYERS.keys() + HISTORY_SAMPLE_LAYERS.keys() \
				+ HISTORY_SAMPLED_LAYERS.keys():
			world.history.set(layer, society.history[layer])
		world.history.plagues = society.history.plagues
	if version >= 22:
		for layer: String in TOWN_LAYERS_22:
			world.towns.set(layer, society.towns[layer])
	if version >= 27:
		for layer: String in TOWN_LAYERS_27:
			world.towns.set(layer, society.towns[layer])
		for layer: String in SITE_LAYERS_27:
			world.towns.set(layer, society.sites[layer])
	if version >= 29:
		for layer: String in TOWN_LAYERS_29:
			world.towns.set(layer, society.towns[layer])
	if version >= 30:
		for layer: String in TOWN_LAYERS_30:
			world.towns.set(layer, society.towns[layer])
		for layer: String in PEOPLE_LAYERS_30:
			world.people.set(layer, society.people[layer])
	if version >= 34:
		var caravans := world.caravans
		var saved: Dictionary = society.caravans
		for layer: String in ["from", "to", "launched", "carts"]:
			caravans.set(layer, saved[layer])
		var first := 0
		var first_carrier := 0
		var first_cargo := 0
		var first_route := 0
		for k in caravans.count():
			var people_size: int = saved.people_sizes[k]
			caravans.members.append(saved.people.slice(first, first + people_size))
			caravans.roles.append(saved.roles.slice(first, first + people_size))
			first += people_size
			var carrier_size: int = saved.carrier_sizes[k]
			caravans.carriers.append(saved.carriers.slice(first_carrier, first_carrier + carrier_size))
			first_carrier += carrier_size
			var cargo_size: int = saved.cargo_sizes[k]
			caravans.cargo_goods.append(saved.cargo_goods.slice(first_cargo, first_cargo + cargo_size))
			caravans.cargo_amount.append(saved.cargo_amount.slice(first_cargo, first_cargo + cargo_size))
			first_cargo += cargo_size
			var route_size: int = saved.route_sizes[k]
			caravans.routes.append(saved.routes.slice(first_route, first_route + route_size))
			first_route += route_size
	world.cultures.seeds = society.cultures
	if version >= 23:
		world.cultures.drift = society.ways.drift
		world.cultures.felt = society.ways.felt
		world.cultures.noted = society.ways.noted
	if version >= 26:
		world.cultures.stages = society.tongues.stages
		world.cultures.change = society.tongues.change
		world.house_culture = society.house_culture
	else:
		world.house_culture = PackedInt32Array()
		world.house_culture.resize(world.houses.size())
		world.house_culture.fill(-1)
	if version >= 27 and society.has("house_tomb"):
		world.house_tomb = society.house_tomb
		world.towns.tomb_owed = society.towns.tomb_owed
	else:
		world.house_tomb = PackedInt32Array()  # No tombs yet; and no town owes one (Towns.prepare).
		world.house_tomb.resize(world.houses.size())
		world.house_tomb.fill(-1)
	world.cultures.fit()  # The ways each was born with; and for older saves, no drift yet.
	if version >= 24:
		for k in society.remains.tiles.size():
			world.remains[society.remains.tiles[k]] = society.remains.values[k]
	if version >= 25:
		world.towns.goods = _per_town(society.towns.goods, society.towns.culture.size(), Artisans.Trade.size())
	for k in society.known_pairs.size():
		world.relations.known[society.known_pairs[k]] = society.known_days[k]
	for layer: String in MODIFIER_LAYERS:
		world.relations.set(layer, society.modifiers[layer])
	for layer: String in CHRONICLE_LAYERS:
		world.chronicle.set(layer, society.chronicle[layer])
	return world


## A world saved before there were people gets bands, as a new world would.
static func _add_people(world: WorldData) -> void:
	world.wildlife.prepare(world)
	world.towns.found_starting_bands(world, WorldSettings.Amount.NORMAL)


## The people, their towns, peoples, relations and chronicle, as plain values for a save.
static func _society(world: WorldData) -> Dictionary:
	var society := {"people": {}, "towns": {}, "sites": {}, "modifiers": {}, "chronicle": {}, "wars": {}, "parties": {},
			"faiths": {}}
	for layer: String in PEOPLE_LAYERS.keys() + PEOPLE_LAYERS_10.keys() + PEOPLE_LAYERS_12.keys() \
			+ PEOPLE_LAYERS_13.keys() + PEOPLE_LAYERS_14.keys() + PEOPLE_LAYERS_21.keys() + PEOPLE_LAYERS_30.keys():
		society.people[layer] = world.people.get(layer)
	for layer: String in TOWN_LAYERS.keys() + TOWN_LAYERS_8.keys() + TOWN_LAYERS_9.keys() + TOWN_LAYERS_10.keys() \
			+ TOWN_LAYERS_12.keys() + TOWN_LAYERS_13.keys() + TOWN_LAYERS_14.keys() + TOWN_LAYERS_15.keys() \
			+ TOWN_LAYERS_16.keys() + TOWN_LAYERS_17.keys() + TOWN_LAYERS_18.keys() + ARMS_LAYERS \
			+ TOWN_LAYERS_19.keys() + TOWN_LAYERS_21.keys() + TOWN_LAYERS_22.keys() + TOWN_LAYERS_27.keys() \
			+ TOWN_LAYERS_29.keys() + TOWN_LAYERS_30.keys():
		society.towns[layer] = world.towns.get(layer)
	society.towns["metals"] = world.towns.metals
	society.towns["metal_items"] = world.towns.metal_items
	for layer: String in FAITH_LAYERS:
		society.faiths[layer] = world.faiths.get(layer)
	society["houses"] = world.houses
	society.towns["items"] = world.towns.items
	society.towns["goods"] = world.towns.goods
	for layer: String in WAR_LAYERS:
		society.wars[layer] = world.relations.get(layer)
	var truce_pairs := PackedInt64Array()
	var truce_days := PackedInt32Array()
	for pair: int in world.relations.truces:
		truce_pairs.append(pair)
		truce_days.append(world.relations.truces[pair])
	society["truce_pairs"] = truce_pairs
	society["truce_days"] = truce_days
	var parties := world.parties
	for layer: String in PARTY_LAYERS:
		if layer != "sizes":
			society.parties[layer] = parties.get(layer)
	var sizes := PackedInt32Array()
	var members := PackedInt32Array()
	for party: PackedInt32Array in parties.members:
		sizes.append(party.size())
		members.append_array(party)
	society.parties["sizes"] = sizes
	society.parties["people"] = members
	var caravans := world.caravans
	society["caravans"] = {"from": caravans.from, "to": caravans.to, "launched": caravans.launched,
			"carts": caravans.carts}
	var c_people_sizes := PackedInt32Array()
	var c_carrier_sizes := PackedInt32Array()
	var c_cargo_sizes := PackedInt32Array()
	var c_route_sizes := PackedInt32Array()
	var c_people := PackedInt32Array()
	var c_roles := PackedByteArray()
	var c_carriers := PackedInt32Array()
	var c_cargo_goods := PackedByteArray()
	var c_cargo_amount := PackedFloat32Array()
	var c_routes := PackedInt32Array()
	for k in caravans.count():
		c_people_sizes.append(caravans.members[k].size())
		c_people.append_array(caravans.members[k])
		c_roles.append_array(caravans.roles[k])
		c_carrier_sizes.append(caravans.carriers[k].size())
		c_carriers.append_array(caravans.carriers[k])
		c_cargo_sizes.append(caravans.cargo_goods[k].size())
		c_cargo_goods.append_array(caravans.cargo_goods[k])
		c_cargo_amount.append_array(caravans.cargo_amount[k])
		c_route_sizes.append(caravans.routes[k].size())
		c_routes.append_array(caravans.routes[k])
	society.caravans["people_sizes"] = c_people_sizes
	society.caravans["people"] = c_people
	society.caravans["roles"] = c_roles
	society.caravans["carrier_sizes"] = c_carrier_sizes
	society.caravans["carriers"] = c_carriers
	society.caravans["cargo_sizes"] = c_cargo_sizes
	society.caravans["cargo_goods"] = c_cargo_goods
	society.caravans["cargo_amount"] = c_cargo_amount
	society.caravans["route_sizes"] = c_route_sizes
	society.caravans["routes"] = c_routes
	var armies := world.armies
	society["armies"] = {}
	for layer: String in ARMY_LAYERS:
		if layer != "sizes":
			society.armies[layer] = armies.get(layer)
	var army_sizes := PackedInt32Array()
	var soldiers := PackedInt32Array()
	for army: PackedInt32Array in armies.members:
		army_sizes.append(army.size())
		soldiers.append_array(army)
	society.armies["sizes"] = army_sizes
	society.armies["people"] = soldiers
	var engine_sizes := PackedInt32Array()
	var engine_tiles := PackedInt32Array()
	for placed: PackedInt32Array in armies.engines:
		engine_sizes.append(placed.size())
		engine_tiles.append_array(placed)
	society.armies["engine_sizes"] = engine_sizes
	society.armies["engine_tiles"] = engine_tiles
	var works := world.road_works
	society["road_works"] = {}
	for layer: String in ROAD_WORK_LAYERS.keys() + ROAD_WORK_LAYERS_31.keys() + ROAD_WORK_LAYERS_32.keys():
		if layer != "sizes":
			society.road_works[layer] = works.get(layer)
	var work_sizes := PackedInt32Array()
	var path_tiles := PackedInt32Array()
	for path: PackedInt32Array in works.tiles:
		work_sizes.append(path.size())
		path_tiles.append_array(path)
	society.road_works["sizes"] = work_sizes
	society.road_works["path_tiles"] = path_tiles
	var ships := world.ships
	society["ships"] = {}
	for layer: String in SHIP_LAYERS:
		if not layer.ends_with("_sizes"):
			society.ships[layer] = ships.get(layer)
	var route_sizes := PackedInt32Array()
	var route_tiles := PackedInt32Array()
	for way: PackedInt32Array in ships.route:
		route_sizes.append(way.size())
		route_tiles.append_array(way)
	var crew_sizes := PackedInt32Array()
	var crew_people := PackedInt32Array()
	for hands: PackedInt32Array in ships.crew:
		crew_sizes.append(hands.size())
		crew_people.append_array(hands)
	society.ships["route_sizes"] = route_sizes
	society.ships["route_tiles"] = route_tiles
	society.ships["crew_sizes"] = crew_sizes
	society.ships["crew_people"] = crew_people
	society.towns["lessons"] = world.towns.lessons
	for layer: String in SITE_LAYERS.keys() + SITE_LAYERS_27.keys():
		society.sites[layer] = world.towns.get(layer)
	society["cultures"] = world.cultures.seeds
	world.cultures.fit()
	society["ways"] = {"drift": world.cultures.drift, "felt": world.cultures.felt, "noted": world.cultures.noted}
	society["tongues"] = {"stages": world.cultures.stages, "change": world.cultures.change}
	society["house_culture"] = world.house_culture
	society.towns["tomb_owed"] = world.towns.tomb_owed
	var house_tomb := world.house_tomb.duplicate()
	while house_tomb.size() < world.houses.size():
		house_tomb.append(-1)
	society["house_tomb"] = house_tomb
	var remains := {"tiles": PackedInt32Array(), "values": PackedInt32Array()}
	for tile: int in world.remains:
		remains.tiles.append(tile)
		remains.values.append(world.remains[tile])
	society["remains"] = remains
	var pairs := PackedInt64Array()
	var days := PackedInt32Array()
	for pair: int in world.relations.known:
		pairs.append(pair)
		days.append(world.relations.known[pair])
	society["known_pairs"] = pairs
	society["known_days"] = days
	for layer: String in MODIFIER_LAYERS:
		society.modifiers[layer] = world.relations.get(layer)
	for layer: String in CHRONICLE_LAYERS:
		society.chronicle[layer] = world.chronicle.get(layer)
	society["annals"] = {}
	for layer: String in ANNAL_LAYERS:
		society.annals[layer] = world.annals.get(layer)
	society["history"] = {"plagues": world.history.plagues}
	for layer: String in REALM_LAYERS.keys() + REIGN_LAYERS.keys() + HISTORY_SAMPLE_LAYERS.keys() \
			+ HISTORY_SAMPLED_LAYERS.keys():
		society.history[layer] = world.history.get(layer)
	return society


## Whether a save's people hold together: every layer there and the same length, everyone
## on the map and in a town that exists, and every town of a people that exists.
static func _valid_society(society: Variant, tiles: int, version: int) -> bool:
	if not society is Dictionary:
		return false
	for part: String in ["people", "towns", "modifiers", "chronicle"]:
		if not society.get(part) is Dictionary:
			return false
	if not society.get("cultures") is PackedInt64Array or not society.get("known_pairs") is PackedInt64Array \
			or not society.get("known_days") is PackedInt32Array or society.known_pairs.size() != society.known_days.size():
		return false
	var people: Dictionary = society.people
	var towns: Dictionary = society.towns
	var slots: int = people.get("town", PackedInt32Array()).size()
	var town_slots: int = towns.get("culture", PackedInt32Array()).size()
	for layer: String in PEOPLE_LAYERS:
		if not _is_array(people.get(layer), PEOPLE_LAYERS[layer], slots):
			return false
	for layer: String in TOWN_LAYERS:
		if not _is_array(towns.get(layer), TOWN_LAYERS[layer], town_slots):
			return false
	if version >= 8:
		for layer: String in TOWN_LAYERS_8:
			if not _is_array(towns.get(layer), TOWN_LAYERS_8[layer], town_slots):
				return false
		if not _is_per_town(towns.get("lessons"), TYPE_PACKED_FLOAT32_ARRAY, town_slots, Knowledge.Tech.size()) \
				or not society.get("sites") is Dictionary:
			return false
		var sites: int = society.sites.get("site_tile", PackedInt32Array()).size()
		for layer: String in SITE_LAYERS:
			if not _is_array(society.sites.get(layer), SITE_LAYERS[layer], sites):
				return false
		for k in sites:
			if society.sites.site_tile[k] < 0 or society.sites.site_tile[k] >= tiles or society.sites.site_town[k] < 0 \
					or society.sites.site_town[k] >= town_slots or society.sites.site_kind[k] >= WorldData.Structure.size():
				return false
	if version >= 9 and not _valid_conflict(society, slots, town_slots):
		return false
	if version >= 10:
		for layer: String in PEOPLE_LAYERS_10:
			if not _is_array(people.get(layer), PEOPLE_LAYERS_10[layer], slots):
				return false
		for layer: String in TOWN_LAYERS_10:
			if not _is_array(towns.get(layer), TOWN_LAYERS_10[layer], town_slots):
				return false
		if not _is_per_town(towns.get("items"), TYPE_PACKED_INT32_ARRAY, town_slots, Items.Kind.size()):
			return false
		for i in slots:
			if Items.kind_of(people.tool[i]) >= Items.Kind.size():
				return false
		for t in town_slots:
			if towns.craft_kind[t] >= Items.Kind.size() and towns.craft_kind[t] != Towns.NO_TOOL:
				return false
	var modifiers := society.modifiers.get("mod_a", PackedInt32Array()).size() as int
	for layer: String in MODIFIER_LAYERS:
		if not _is_array(society.modifiers.get(layer), MODIFIER_LAYERS[layer], modifiers):
			return false
	var entries := society.chronicle.get("days", PackedInt32Array()).size() as int
	for layer: String in CHRONICLE_LAYERS:
		if not _is_array(society.chronicle.get(layer), CHRONICLE_LAYERS[layer], entries):
			return false
	if version >= 12 and not _valid_faith(society, slots, town_slots):
		return false
	if version >= 13 and not _valid_sickness(society, slots, town_slots):
		return false
	if version >= 14 and not _valid_metals(society, slots, town_slots):
		return false
	if version >= 15 and not _valid_states(society, slots, town_slots, tiles):
		return false
	if version >= 16 and not _valid_roads(society, town_slots, tiles, version):
		return false
	if version >= 17:
		for layer: String in TOWN_LAYERS_17:
			if not _is_array(society.towns.get(layer), TOWN_LAYERS_17[layer], town_slots):
				return false
	if version >= 18:
		if not _is_array(society.towns.get("arms_renown"), TYPE_PACKED_BYTE_ARRAY, town_slots):
			return false
		for layer: String in ARMS_LAYERS:
			if not _is_array(society.towns.get(layer), TYPE_PACKED_FLOAT32_ARRAY, town_slots * Arms.KINDS.size()):
				return false
	if version >= 19:
		for layer: String in TOWN_LAYERS_19:
			if not _is_array(society.towns.get(layer), TOWN_LAYERS_19[layer], town_slots):
				return false
	if version >= 20 and not _valid_ships(society, slots, town_slots, tiles):
		return false
	if version >= 21 and not _valid_history(society, town_slots):
		return false
	if version >= 21:
		for layer: String in TOWN_LAYERS_21:
			if not _is_array(towns.get(layer), TOWN_LAYERS_21[layer], town_slots) \
					and not (layer == "forgotten" and not towns.has(layer)):  # Not in the first saves.
				return false
		for layer: String in PEOPLE_LAYERS_21:
			if not _is_array(people.get(layer), PEOPLE_LAYERS_21[layer], slots):
				return false
	if version >= 22:
		for layer: String in TOWN_LAYERS_22:
			if not _is_array(towns.get(layer), TOWN_LAYERS_22[layer], town_slots):
				return false
		for t in town_slots:
			if not (towns.gold[t] >= 0.0 and towns.silver[t] >= 0.0) or is_inf(towns.gold[t]) or is_inf(towns.silver[t]) \
					or towns.found[t] > (Towns.FOUND_GOLD | Towns.FOUND_SILVER):
				return false
	var peoples: int = society.cultures.size()
	if version >= 23 and not _valid_ways(society.get("ways"), peoples):
		return false
	if version >= 24 and not _valid_remains(society.get("remains"), tiles):
		return false
	if version >= 25:
		if not _is_per_town(towns.get("goods"), TYPE_PACKED_FLOAT32_ARRAY, town_slots, Artisans.Trade.size()):
			return false
		for value: float in towns.goods:
			if not (value >= 0.0) or is_inf(value):
				return false
	if version >= 26 and not _valid_tongues(society, peoples):
		return false
	if version >= 27:
		for layer: String in TOWN_LAYERS_27:
			if not _is_array(towns.get(layer), TOWN_LAYERS_27[layer], town_slots):
				return false
		for layer: String in SITE_LAYERS_27:
			if not _is_array(society.sites.get(layer), SITE_LAYERS_27[layer], society.sites.site_tile.size()):
				return false
		if society.has("house_tomb") and not _valid_tombs(society, town_slots, tiles):
			return false
	if version >= 29:
		for layer: String in TOWN_LAYERS_29:
			if not _is_array(towns.get(layer), TOWN_LAYERS_29[layer], town_slots):
				return false
		for t in town_slots:
			if towns.founded_for[t] >= Towns.Founding.size() or towns.hub[t] > 1:
				return false
	if version >= 30:
		for layer: String in TOWN_LAYERS_30:
			if not _is_array(towns.get(layer), TOWN_LAYERS_30[layer], town_slots):
				return false
		for layer: String in PEOPLE_LAYERS_30:
			if not _is_array(people.get(layer), PEOPLE_LAYERS_30[layer], slots):
				return false
		for i in slots:
			var at: int = people.home[i]
			if at != -1 and (at < 0 or at >= tiles):
				return false
	for t in town_slots:
		if towns.culture[t] >= peoples or towns.culture[t] < -1 \
				or (towns.culture[t] >= 0 and (towns.home[t] < 0 or towns.home[t] >= tiles)):
			return false
	for i in slots:
		var t: int = people.town[i]
		if t < -1 or t >= town_slots or (t >= 0 and (towns.culture[t] < 0 or people.tile[i] < 0 or people.tile[i] >= tiles)):
			return false
	for k in modifiers:
		if society.modifiers.mod_a[k] >= town_slots or society.modifiers.mod_b[k] >= town_slots \
				or society.modifiers.mod_reason[k] >= Relations.Reason.size():
			return false
	return true


## Whether a save's rule and faith hold together (version 12 on): the layers there, and each
## leader and shaman a person, each faith and house one there is.
static func _valid_faith(society: Dictionary, slots: int, town_slots: int) -> bool:
	if not society.get("faiths") is Dictionary or not society.get("houses") is PackedStringArray:
		return false
	var towns: Dictionary = society.towns
	for layer: String in TOWN_LAYERS_12:
		if not _is_array(towns.get(layer), TOWN_LAYERS_12[layer], town_slots):
			return false
	for layer: String in PEOPLE_LAYERS_12:
		if not _is_array(society.people.get(layer), PEOPLE_LAYERS_12[layer], slots):
			return false
	var faiths: int = society.faiths.get("deity", PackedStringArray()).size()
	for layer: String in FAITH_LAYERS:
		if not _is_array(society.faiths.get(layer), FAITH_LAYERS[layer], faiths):
			return false
	var houses: int = society.houses.size()
	for t in town_slots:
		if towns.leader[t] < -1 or towns.leader[t] >= slots or towns.shaman[t] < -1 or towns.shaman[t] >= slots \
				or towns.faith[t] < -1 or towns.faith[t] >= faiths or towns.ruling_house[t] < -1 \
				or towns.ruling_house[t] >= houses:
			return false
	for house: int in society.people.house:
		if house < -1 or house >= houses:
			return false
	for k in faiths:
		if society.faiths.parent[k] < -1 or society.faiths.parent[k] >= faiths or society.faiths.spirit[k] >= Faiths.Spirit.size():
			return false
	return true


## Whether a save's sickness holds together (version 13 on): the layers there, and each
## sickness one there is.
static func _valid_sickness(society: Dictionary, slots: int, town_slots: int) -> bool:
	var towns: Dictionary = society.towns
	for layer: String in TOWN_LAYERS_13:
		if not _is_array(towns.get(layer), TOWN_LAYERS_13[layer], town_slots):
			return false
	for layer: String in PEOPLE_LAYERS_13:
		if not _is_array(society.people.get(layer), PEOPLE_LAYERS_13[layer], slots):
			return false
	for t in town_slots:
		if towns.disease[t] < -1 or towns.disease[t] >= Diseases.Kind.size():
			return false
	for sick: int in society.people.sick:
		if sick > Diseases.Kind.size():
			return false
	return true


## Whether a save's metals hold together (version 14 on): the layers there, three bars to a
## town, and a count of metal tools for each kind of tool.
static func _valid_metals(society: Dictionary, slots: int, town_slots: int) -> bool:
	var towns: Dictionary = society.towns
	for layer: String in TOWN_LAYERS_14:
		if not _is_array(towns.get(layer), TOWN_LAYERS_14[layer], town_slots):
			return false
	for layer: String in PEOPLE_LAYERS_14:
		if not _is_array(society.people.get(layer), PEOPLE_LAYERS_14[layer], slots):
			return false
	if not _is_array(towns.get("metals"), TYPE_PACKED_FLOAT32_ARRAY, town_slots * 3):
		return false
	return _is_per_town(towns.get("metal_items"), TYPE_PACKED_INT32_ARRAY, town_slots, Items.Kind.size())


## Whether a save's kingdoms and armies hold together (version 15 on): the layers there,
## each army's towns ones there are, and its soldiers people there are.
static func _valid_states(society: Dictionary, slots: int, town_slots: int, tiles: int) -> bool:
	for layer: String in TOWN_LAYERS_15:
		if not _is_array(society.towns.get(layer), TOWN_LAYERS_15[layer], town_slots):
			return false
	if not society.get("armies") is Dictionary:
		return false
	var armies: Dictionary = society.armies
	var count: int = armies.get("realm", PackedInt32Array()).size()
	for layer: String in ARMY_LAYERS:
		if not _is_array(armies.get(layer), ARMY_LAYERS[layer], count):
			return false
	if not armies.get("people") is PackedInt32Array:
		return false
	var soldiers := 0
	for k in count:
		if armies.realm[k] < 0 or armies.realm[k] >= town_slots or armies.target[k] < 0 \
				or armies.target[k] >= town_slots or armies.foe[k] < -1 or armies.foe[k] >= town_slots \
				or armies.kind[k] >= Armies.Kind.size() or armies.phase[k] >= Armies.Phase.size() or armies.sizes[k] < 0:
			return false
		soldiers += armies.sizes[k]
	if soldiers != armies.people.size():
		return false
	for i: int in armies.people:
		if i < 0 or i >= slots:
			return false
	if armies.has("engine_sizes"):
		if not _is_array(armies.get("engine_sizes"), TYPE_PACKED_INT32_ARRAY, count) \
				or not armies.get("engine_tiles") is PackedInt32Array:
			return false
		var engines := 0
		for n: int in armies.engine_sizes:
			engines += n
		if engines != armies.engine_tiles.size():
			return false
		for i: int in armies.engine_tiles:
			if i < 0 or i >= tiles:
				return false
	return true


## Whether a save's roads hold together (version 16 on): each town's rings, and the roads
## being built, by towns there are, over tiles on the map.
static func _valid_roads(society: Dictionary, town_slots: int, tiles: int, version: int) -> bool:
	for layer: String in TOWN_LAYERS_16:
		if not _is_array(society.towns.get(layer), TOWN_LAYERS_16[layer], town_slots):
			return false
	if not society.get("road_works") is Dictionary:
		return false
	var works: Dictionary = society.road_works
	var count: int = works.get("town", PackedInt32Array()).size()
	for layer: String in ROAD_WORK_LAYERS:
		if not _is_array(works.get(layer), ROAD_WORK_LAYERS[layer], count):
			return false
	if version >= 31:
		for layer: String in ROAD_WORK_LAYERS_31:
			if not _is_array(works.get(layer), ROAD_WORK_LAYERS_31[layer], count):
				return false
	if version >= 32:
		for layer: String in ROAD_WORK_LAYERS_32:
			if not _is_array(works.get(layer), ROAD_WORK_LAYERS_32[layer], count):
				return false
	if not works.get("path_tiles") is PackedInt32Array:
		return false
	var laid := 0
	for k in count:
		if works.town[k] < 0 or works.town[k] >= town_slots or works.kind[k] >= Roads.Kind.size() or works.sizes[k] < 0:
			return false
		laid += works.sizes[k]
	if laid != works.path_tiles.size():
		return false
	for i: int in works.path_tiles:
		if i < 0 or i >= tiles:
			return false
	return true


## Whether a save's ships hold together (version 20 on): every layer there and the same
## length, each of a town there could be, on the map, along its way, with a crew of people
## there could be.
static func _valid_ships(society: Dictionary, slots: int, town_slots: int, tiles: int) -> bool:
	if not society.get("ships") is Dictionary:
		return false
	var ships: Dictionary = society.ships
	var count: int = ships.get("town", PackedInt32Array()).size()
	for layer: String in SHIP_LAYERS:
		if not _is_array(ships.get(layer), SHIP_LAYERS[layer], count):
			return false
	if not ships.get("route_tiles") is PackedInt32Array or not ships.get("crew_people") is PackedInt32Array:
		return false
	var way_tiles := 0
	var hands := 0
	for k in count:
		if ships.town[k] < 0 or ships.town[k] >= town_slots or ships.kind[k] >= Ships.Kind.size() \
				or ships.task[k] >= Ships.Task.size() or ships.route_sizes[k] < 0 or ships.crew_sizes[k] < 0 \
				or ships.leg[k] < 0 or (ships.leg[k] > 0 and ships.leg[k] >= ships.route_sizes[k]):
			return false
		for tile: int in [ships.tile[k], ships.dock[k], ships.berth[k]]:
			if tile < 0 or tile >= tiles:
				return false
		way_tiles += ships.route_sizes[k]
		hands += ships.crew_sizes[k]
	if way_tiles != ships.route_tiles.size() or hands != ships.crew_people.size():
		return false
	for i: int in ships.route_tiles:
		if i < 0 or i >= tiles:
			return false
	for i: int in ships.crew_people:
		if i < 0 or i >= slots:
			return false
	return true


## Whether a save's annals and history hold together (version 21 on): every layer there and
## the same length; each realm of a people there is, and a capital there could be, whose
## realm number is its own, with its cohesion and glory in range, a house there is on its
## throne, and a claim (if any) to a realm there has been; each annal, reign and yearly sample of a realm there has been, each reign of a
## house there is; and each year's samples in order.
static func _valid_history(society: Dictionary, town_slots: int) -> bool:
	if not _is_array(society.towns.get("realm_id"), TYPE_PACKED_INT32_ARRAY, town_slots) \
			or not society.get("annals") is Dictionary or not society.get("history") is Dictionary:
		return false
	var annals: Dictionary = society.annals
	var history: Dictionary = society.history
	if not history.get("plagues") is int:
		return false
	var groups := [[annals, ANNAL_LAYERS, "days"], [history, REALM_LAYERS, "realm_name"],
			[history, REIGN_LAYERS, "reign_realm"], [history, HISTORY_SAMPLE_LAYERS, "sample_day"],
			[history, HISTORY_SAMPLED_LAYERS, "sampled_realm"]]
	for group: Array in groups:
		var part: Dictionary = group[0]
		var layers: Dictionary = group[1]
		var first_layer: Variant = part.get(group[2])
		if not (first_layer is PackedInt32Array or first_layer is PackedStringArray):
			return false
		var count: int = first_layer.size()
		for layer: String in layers:
			if not _is_array(part.get(layer), layers[layer], count):
				return false
	var realms: int = history.realm_name.size()
	var peoples: int = society.cultures.size()
	var houses: int = society.get("houses", PackedStringArray()).size()
	for r in realms:
		var capital: int = history.realm_capital[r]
		if history.realm_culture[r] < 0 or history.realm_culture[r] >= peoples or capital < -1 or capital >= town_slots \
				or history.realm_seat[r] < 0 or history.realm_seat[r] >= town_slots \
				or (capital >= 0 and society.towns.realm_id[capital] != r):
			return false
		if not (history.cohesion[r] >= 0.0 and history.cohesion[r] <= 100.0) \
				or not absf(history.glory[r]) <= Realms.MOST_GLORY or history.dynasty[r] < -1 \
				or history.dynasty[r] >= houses or history.dynasty_rulers[r] < 0 or history.claim[r] < -1 \
				or history.claim[r] >= realms:
			return false
	for t in town_slots:
		var r: int = society.towns.realm_id[t]
		if r < -1 or r >= realms or (r >= 0 and history.realm_capital[r] != t):
			return false
	for k in annals.days.size():
		if annals.kinds[k] >= Chronicle.Kind.size() or annals.realms[k] < -1 or annals.realms[k] >= realms:
			return false
	for k in history.reign_realm.size():
		if history.reign_realm[k] < 0 or history.reign_realm[k] >= realms or history.reign_house[k] < -1 \
				or history.reign_house[k] >= houses:
			return false
	var sampled: int = history.sampled_realm.size()
	var first := 0
	for k in history.sample_day.size():
		if history.sample_first[k] < first or history.sample_first[k] > sampled:
			return false
		first = history.sample_first[k]
	for r: int in history.sampled_realm:
		if r < 0 or r >= realms:
			return false
	return true


## Whether a save's wars, truces, vassals and parties hold together (version 9 on).
static func _valid_conflict(society: Dictionary, slots: int, town_slots: int) -> bool:
	if not _is_array(society.towns.get("overlord"), TYPE_PACKED_INT32_ARRAY, town_slots) \
			or not society.get("wars") is Dictionary or not society.get("parties") is Dictionary \
			or not society.get("truce_pairs") is PackedInt64Array or not society.get("truce_days") is PackedInt32Array \
			or society.truce_pairs.size() != society.truce_days.size():
		return false
	for t in town_slots:
		if society.towns.overlord[t] < -1 or society.towns.overlord[t] >= town_slots:
			return false
	var wars: int = society.wars.get("war_a", PackedInt32Array()).size()
	for layer: String in WAR_LAYERS:
		if not _is_array(society.wars.get(layer), WAR_LAYERS[layer], wars):
			return false
	for k in wars:
		if society.wars.war_a[k] < 0 or society.wars.war_a[k] >= town_slots or society.wars.war_b[k] < 0 \
				or society.wars.war_b[k] >= town_slots:
			return false
	var parties: Dictionary = society.parties
	var count: int = parties.get("from", PackedInt32Array()).size()
	for layer: String in PARTY_LAYERS:
		if not _is_array(parties.get(layer), PARTY_LAYERS[layer], count):
			return false
	if not parties.get("people") is PackedInt32Array:
		return false
	var members := 0
	for k in count:
		if parties.from[k] < 0 or parties.from[k] >= town_slots or parties.to[k] < 0 or parties.to[k] >= town_slots \
				or parties.kind[k] >= Parties.Kind.size() or parties.goods[k] >= Diplomacy.Goods.size() or parties.sizes[k] < 0:
			return false
		members += parties.sizes[k]
	if members != parties.people.size():
		return false
	for i: int in parties.people:
		if i < 0 or i >= slots:
			return false
	# The caravans on the way (version 34 on; older saves have no caravans at all).
	var caravan_saves: Dictionary = society.get("caravans", {})
	if not caravan_saves.is_empty():
		var out: int = caravan_saves.get("from", PackedInt32Array()).size()
		for layer: String in ["from", "to", "launched", "carts", "people_sizes", "carrier_sizes",
				"cargo_sizes", "route_sizes"]:
			if not _is_array(caravan_saves.get(layer), CARAVAN_LAYERS[layer], out):
				return false
		for layer: String in ["people", "roles", "carriers", "cargo_goods", "cargo_amount", "routes"]:
			if typeof(caravan_saves.get(layer)) != CARAVAN_LAYERS[layer]:
				return false
		var people_n := 0
		var carrier_n := 0
		var cargo_n := 0
		var route_n := 0
		for k in out:
			if caravan_saves.from[k] < 0 or caravan_saves.from[k] >= town_slots \
					or caravan_saves.to[k] < 0 or caravan_saves.to[k] >= town_slots:
				return false
			people_n += caravan_saves.people_sizes[k]
			carrier_n += caravan_saves.carrier_sizes[k]
			cargo_n += caravan_saves.cargo_sizes[k]
			route_n += caravan_saves.route_sizes[k]
		if people_n != caravan_saves.people.size() or people_n != caravan_saves.roles.size() \
				or carrier_n != caravan_saves.carriers.size() \
				or cargo_n != caravan_saves.cargo_goods.size() \
				or cargo_n != caravan_saves.cargo_amount.size() \
				or route_n != caravan_saves.routes.size():
			return false
		for i: int in caravan_saves.people:
			if i < 0 or i >= slots:
				return false
	return true


static func delete(id: String) -> Error:
	if not FileAccess.file_exists(_path(id)):
		return ERR_FILE_NOT_FOUND
	return DirAccess.remove_absolute(_path(id))


static func _path(id: String) -> String:
	return directory.path_join("%s.%s" % [id, EXTENSION])


static func _is_array(value: Variant, type: Variant.Type, length: int) -> bool:
	return typeof(value) == type and value.size() == length


## Whether a save's peoples' ways hold together (Cultures): drift within Leanings.MOST_DRIFT,
## and what they felt this year none of it less than nothing, for each of its `peoples`.
static func _valid_ways(ways: Variant, peoples: int) -> bool:
	if not ways is Dictionary or not _is_array(ways.get("drift"), TYPE_PACKED_FLOAT32_ARRAY, peoples * Leanings.COUNT) \
			or not _is_array(ways.get("felt"), TYPE_PACKED_FLOAT32_ARRAY, peoples * Leanings.Felt.size()) \
			or not _is_array(ways.get("noted"), TYPE_PACKED_INT32_ARRAY, peoples):
		return false
	for value: float in ways.drift:
		if not absf(value) <= Leanings.MOST_DRIFT + 0.001:
			return false
	for value: float in ways.felt:
		if not (value >= 0.0) or is_inf(value):
			return false
	return true


## Whether a save's names hold together (version 26 on): each people's tongue through no
## fewer than no sound changes and no more than Names.MOST_STAGES, on its way to the next
## (from 0 to under 1), and each house founded among a people there is (or -1).
static func _valid_tongues(society: Dictionary, peoples: int) -> bool:
	var tongues: Variant = society.get("tongues")
	if not tongues is Dictionary or not _is_array(tongues.get("stages"), TYPE_PACKED_INT32_ARRAY, peoples) \
			or not _is_array(tongues.get("change"), TYPE_PACKED_FLOAT32_ARRAY, peoples) \
			or not _is_array(society.get("house_culture"), TYPE_PACKED_INT32_ARRAY,
					society.get("houses", PackedStringArray()).size()):
		return false
	for stage: int in tongues.stages:
		if stage < 0 or stage > Names.MOST_STAGES:
			return false
	for value: float in tongues.change:
		if not (value >= 0.0 and value < 1.0):
			return false
	for p: int in society.house_culture:
		if p < -1 or p >= peoples:
			return false
	return true


## Whether a save's rulers' tombs hold together (version 27 on): each house's tomb on the
## map or -1, and the house each town owes one a house there is, or -1.
static func _valid_tombs(society: Dictionary, town_slots: int, tiles: int) -> bool:
	var houses: int = society.get("houses", PackedStringArray()).size()
	if not _is_array(society.get("house_tomb"), TYPE_PACKED_INT32_ARRAY, houses):
		return false
	for layer: String in TOWN_LAYERS_TOMBS:
		if not _is_array(society.towns.get(layer), TOWN_LAYERS_TOMBS[layer], town_slots):
			return false
	for at: int in society.house_tomb:
		if at < -1 or at >= tiles:
			return false
	for house: int in society.towns.tomb_owed:
		if house < -1 or house >= houses:
			return false
	return true


## Whether a save's remains of burned and ruined buildings hold together (version 24 on):
## tiles on the map, each with a Structure and a look (one more, 0 for none) there are.
static func _valid_remains(remains: Variant, tiles: int) -> bool:
	if not remains is Dictionary or not remains.get("tiles") is PackedInt32Array \
			or not _is_array(remains.get("values"), TYPE_PACKED_INT32_ARRAY, remains.tiles.size()):
		return false
	var looks := BuildingStyles.Region.size() * Cultures.STYLES
	for k in remains.tiles.size():
		var value: int = remains.values[k]
		if remains.tiles[k] < 0 or remains.tiles[k] >= tiles or value < 0 or value & 255 >= WorldData.Structure.size() \
				or (value >> 8) & 255 > looks or value >> 17 != 0:
			return false
	return true


## Whether a save's per-town array holds the same number of values, from 1 to `most`, for
## each of its `towns` (a save made before some techs or tools were added holds fewer).
@warning_ignore("integer_division")
static func _is_per_town(value: Variant, type: Variant.Type, towns: int, most: int) -> bool:
	if typeof(value) != type:
		return false
	if towns == 0:
		return value.size() == 0
	var each: int = value.size() / towns
	return value.size() == each * towns and each >= 1 and each <= most


## A per-town array from a save, spread out to `each` values a town: the values of techs
## or tools added since it was saved are 0.
@warning_ignore("integer_division")
static func _per_town(values: Variant, towns: int, each: int) -> Variant:
	if towns == 0 or values.size() == towns * each:
		return values
	var saved: int = values.size() / towns
	var spread: Variant = values.duplicate()
	spread.resize(towns * each)
	spread.fill(0)
	for t in towns:
		for k in saved:
			spread[t * each + k] = values[t * saved + k]
	return spread


## Whether a save's animals hold together: every layer there and the same length, and
## every animal on the map and in a group that exists.
static func _valid_animals(animals: Variant, tiles: int, version: int) -> bool:
	if not animals is Dictionary or not animals.get("abundance") is int \
			or animals.abundance < 0 or animals.abundance >= WorldSettings.Amount.size():
		return false
	var slots: int = animals.get("species", PackedByteArray()).size()
	var groups: int = animals.get("herd_species", PackedByteArray()).size()
	for layer: String in ANIMAL_LAYERS:
		if not _is_array(animals.get(layer), ANIMAL_LAYERS[layer], slots):
			return false
	for layer: String in HERD_LAYERS:
		if not _is_array(animals.get(layer), HERD_LAYERS[layer], groups):
			return false
	if version >= 11:
		for layer: String in HERD_LAYERS_11:
			if not _is_array(animals.get(layer), HERD_LAYERS_11[layer], groups):
				return false
	for i in slots:
		if animals.species[i] != Species.NONE and (animals.species[i] >= Species.Kind.size()
				or animals.tile[i] < 0 or animals.tile[i] >= tiles or animals.herd[i] < 0 or animals.herd[i] >= groups):
			return false
	for group in groups:
		if animals.herd_leader[group] < -1 or animals.herd_leader[group] >= slots \
				or animals.herd_home[group] < -1 or animals.herd_home[group] >= tiles:
			return false
	return true


## Whether every tame group's keeper is one of the save's town slots (version 11 on).
static func _valid_owners(owners: PackedInt32Array, town_slots: int) -> bool:
	for owner in owners:
		if owner < -1 or owner >= town_slots:
			return false
	return true


static func _is_readable_version(version: Variant) -> bool:
	return version is int and version >= OLDEST_VERSION and version <= FORMAT_VERSION


## Version 1 saves only knew whether a tile had trees. Those become leafy trees, and the
## rest of the grassland and hills gets short grass.
static func _vegetation_from_trees(trees: PackedByteArray, terrain: PackedByteArray) -> PackedByteArray:
	var vegetation := PackedByteArray()
	vegetation.resize(trees.size())
	for i in trees.size():
		if trees[i]:
			vegetation[i] = WorldData.Vegetation.TREES
		elif terrain[i] == WorldData.Terrain.GRASS or terrain[i] == WorldData.Terrain.HILLS:
			vegetation[i] = WorldData.Vegetation.GRASS
	return vegetation
