class_name Eras
extends RefCounted
## The eras of the world's history (docs/humans-plan.md, Phase 8e): the Ancient era, which
## gives way to the Classical, which gives way to the Medieval. No year divides them. Each
## town moves on as it learns the hallmarks of the next era (HALLMARKS), a share of the way
## with each, so that a town is "Ancient", then "Ancient, turning Classical", then
## "Classical", and so on; and the world's era is its people's, on the whole: each town's,
## counted by its people. The chronicle tells of the first town to come into each era, and
## of the time most of the world's people live in it; and of a dark age (Phase 9), when
## towns have forgotten so much (Knowledge.FRAGILE) that fewer than DARK of them still do.
##
## An era is a way of telling the world's story, not a rule of it: what a town can do still
## comes from what it knows (Knowledge), as its age does (Stone, Copper, Bronze or Iron).

enum Era { ANCIENT, CLASSICAL, MEDIEVAL }
const NAMES: Array[String] = ["Ancient", "Classical", "Medieval"]
## The techs that mark the coming of each era after the first: for the Classical, roads,
## kings, iron, and bricks and tiles; for the Medieval, castles of dressed stone, engines of
## war, planned towns, mills turned by water for fulling cloth and hammering iron, and
## guilds. Each counts for an equal share of the step to its era.
const HALLMARKS: Array = [
	[],
	[Knowledge.Tech.ROADS, Knowledge.Tech.KINGSHIP, Knowledge.Tech.IRON, Knowledge.Tech.KILNS],
	[Knowledge.Tech.MASONRY, Knowledge.Tech.SIEGE_ENGINES, Knowledge.Tech.TOWN_PLANNING, Knowledge.Tech.FULLING,
			Knowledge.Tech.TRIP_HAMMERS, Knowledge.Tech.GUILDS],
]
## Within TURNING of the step to the next era (a quarter of the way either side), a town is
## turning to it: "Ancient era, turning Classical".
const TURNING := 0.25
## Once most of the world's people have come into an era, fewer than this share of them still
## in it is a dark age.
const DARK := 0.4


## How far a town that knows `known` and `known_more` (as Towns has them: Knowledge.has) has
## come: 0 at the Ancient era's start, 1 wholly Classical, 2 wholly Medieval.
static func score(known: int, known_more := 0) -> float:
	var total := 0.0
	for era in range(1, HALLMARKS.size()):
		var marks: Array = HALLMARKS[era]
		var learned := 0
		for tech: int in marks:
			if Knowledge.has(known, known_more, tech):
				learned += 1
		total += float(learned) / marks.size()
	return total


## How far town `t` has come (score).
static func of_town(towns: Towns, t: int) -> float:
	return score(towns.known[t], towns.known_more[t])


## The era of a score: the one it's nearest to wholly being.
static func era_of(value: float) -> int:
	return clampi(roundi(value), 0, Era.size() - 1)


## "Classical era", or "Ancient era, turning Classical" for a score near the step between two
## (within TURNING of it).
static func describe(value: float) -> String:
	var era := era_of(value)
	var step := value - era
	if step >= TURNING and era + 1 < Era.size():
		return "%s era, turning %s" % [NAMES[era], NAMES[era + 1]]
	if step <= -TURNING and era > 0:
		return "%s era, turning %s" % [NAMES[era - 1], NAMES[era]]
	return NAMES[era] + " era"


## Counts the eras a world has reached as told already (World.eras_told), so a loaded world
## doesn't tell of them again.
static func prepare(world: WorldData) -> void:
	world.eras_told = 0
	_reached(world, false)


## The month's look at the world's eras: the chronicle tells of the first town to come into
## an era, and of the time most of the world's people live in towns that have.
static func monthly(world: WorldData, day: int) -> void:
	_reached(world, true)


## Marks the eras a world has reached (its first town in each, and its people on the whole),
## telling of the new ones if `tell`; and the eras it has fallen back from (into a dark
## age), telling of those too.
static func _reached(world: WorldData, tell: bool) -> void:
	var towns := world.towns
	for era in range(1, Era.size()):
		var first := 1 << (era * 2)
		var most := 1 << (era * 2 + 1)
		var fell := 1 << (era + 8)
		if world.eras_told & first == 0:
			var leader := -1
			for t in towns.culture.size():
				if towns.culture[t] >= 0 and of_town(towns, t) >= era - TURNING \
						and (leader < 0 or towns.size[t] > towns.size[leader]):
					leader = t
			if leader >= 0:
				world.eras_told |= first
				if tell:
					Annals.tell(world, world.day, Chronicle.Kind.ERA, "%s of the %s came into the %s era, the first of the world's towns, with %s." % [
							towns.town_name[leader], world.cultures.people_name(towns.culture[leader]), NAMES[era],
							_hallmarks_known(towns, leader, era)], leader)
		if world.eras_told & first == 0:
			continue
		var share := _share_in(world, era)
		if world.eras_told & most == 0 and share > 0.5:
			world.eras_told |= most
			if tell:
				Annals.tell(world, world.day, Chronicle.Kind.ERA, "The %s era: most of the world's people now live in towns of it%s." % [
						NAMES[era], " again" if world.eras_told & fell else ""])
		elif world.eras_told & most != 0 and share < DARK:
			world.eras_told = (world.eras_told & ~most) | fell
			if tell:
				Annals.tell(world, world.day, Chronicle.Kind.ERA, "A dark age: most of the world's people no longer live in towns of the %s era." % [
						NAMES[era]])


## The share of the world's people living in towns that have come into `era` (or a later
## one): within TURNING of it, or past it.
static func _share_in(world: WorldData, era: int) -> float:
	var towns := world.towns
	var inside := 0
	var people := 0
	for t in towns.culture.size():
		if towns.culture[t] >= 0:
			people += towns.size[t]
			if of_town(towns, t) >= era - TURNING:
				inside += towns.size[t]
	return float(inside) / people if people > 0 else 0.0


## "iron working, masonry and roads": the hallmarks of `era` town `t` knows.
static func _hallmarks_known(towns: Towns, t: int, era: int) -> String:
	var names := PackedStringArray()
	for tech: int in HALLMARKS[era]:
		if towns.knows(t, tech):
			names.append(Knowledge.NAMES[tech])
	return Towns._list(names)


## The world's era: its towns' scores, each counted by its people (0 with nobody).
static func world_score(world: WorldData) -> float:
	var towns := world.towns
	var total := 0.0
	var people := 0
	for t in towns.culture.size():
		if towns.culture[t] >= 0 and towns.size[t] > 0:
			total += of_town(towns, t) * towns.size[t]
			people += towns.size[t]
	return total / people if people > 0 else 0.0
