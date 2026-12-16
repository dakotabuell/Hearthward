class_name Modules
extends RefCounted
## Buildings that belong to another and stand beside it (docs/humans-plan.md, Phase 10, part
## 5). For now only a temple has any. A town's temple (its core: a TEMPLE, STONE_TEMPLE or
## GREAT_TEMPLE, Towns.TEMPLES) takes its modules one at a time, as the town grows and can
## afford them, and the bigger the temple has grown, the more it takes (CORES). A module
## belongs to the temple it stands beside (Towns._count_buildings), and its town makes room
## for it there (spot): on open ground, or a field just past its rings, cleared for it; or
## else in place of a dwelling, whose household builds again elsewhere.
##
## - A priests' house (PRIESTS_HOUSE), where the temple's priests live and keep the town's
##   learning: the town forgets its fragile techs PRIESTS_KEEP as often (Towns._forget), and
##   holds to its faith the more (HOLD_PRIESTS). Its priests' household is one of the town's
##   homes.
## - A tower (TEMPLE_TOWER), once the temple is of stone, seen from afar: its faith pulls
##   PULL_TOWER times as hard on the towns that know the town (Faiths.monthly), for each. A
##   great temple takes two.
## - The faith's sacred place, by its spirit (SACRED_PLACES): a grove for the old forest and
##   the deer mother, a pool for the spirit of the waters, carved poles for the ancestors, the
##   wolf, the bull and the horse, a cairn for the mountain, and an altar for the earth and the
##   sun. Its festivals draw SACRED_GUESTS more from each town that comes (Faiths.festival),
##   and it holds to its faith the more (HOLD_SACRED). Like standing stones, it's left
##   standing when its town is gone (Towns.LEFT_STANDING).
##
## Each is weighed with the town's other buildings (Towns.choose_building) at
## Towns.PRIORITY_MODULE, for the purpose it serves (CHOICES). Modules don't burn, as temples
## don't; the priests' house and the tower are drawn in their people's style
## (BuildingStyles), and fall into ruin when their town goes (Towns.LASTING).
##
## Other buildings' modules (a keep's towers and hall, a farmstead's byre and granary, an
## inn's stables, a works' yards) are for later (build/issues/building-modules.md): a row of
## the tables below for each.

enum Kind { PRIESTS_HOUSE, TOWER, SACRED_PLACE }
const KIND_NAMES: Array[String] = ["priests' house", "tower", "sacred place"]
## The buildings (cores) each Kind belongs to, by WorldData.Structure, and how many of it a
## core of that kind takes.
const CORES: Array[Dictionary] = [
	{WorldData.Structure.TEMPLE: 1, WorldData.Structure.STONE_TEMPLE: 1, WorldData.Structure.GREAT_TEMPLE: 1},
	{WorldData.Structure.STONE_TEMPLE: 1, WorldData.Structure.GREAT_TEMPLE: 2},
	{WorldData.Structure.TEMPLE: 1, WorldData.Structure.STONE_TEMPLE: 1, WorldData.Structure.GREAT_TEMPLE: 1},
]
## What a town must know to build each Kind, and how many people it must have.
const TECHS: Array[int] = [Knowledge.Tech.PRIESTS, Knowledge.Tech.MASONRY, Knowledge.Tech.SACRED_PLACES]
const LEAST_PEOPLE: Array[int] = [60, 100, 40]
## Whether each Kind is built of stone, and so needs stone near its town's camp.
const OF_STONE: Array[bool] = [false, true, false]
## The purpose each Kind is built for, as a town's leanings weigh it (Leanings.Choice).
const CHOICES: Array[int] = [Leanings.Choice.BUILD_FAITH, Leanings.Choice.BUILD_PRESTIGE,
		Leanings.Choice.BUILD_FAITH]
## What each Kind is built as (a WorldData.Structure): a sacred place, as its faith's spirit has
## it (SACRED_PLACES).
const BUILT_AS: Array[int] = [WorldData.Structure.PRIESTS_HOUSE, WorldData.Structure.TEMPLE_TOWER,
		WorldData.Structure.NONE]
## The sacred place each spirit is honoured at, by Faiths.Spirit: carved poles for the
## ancestors, a grove for the deer, poles for the wolf, the bull and the horse, a pool for the
## waters, a cairn for the mountain, a grove for the forest, and an altar for the earth and
## the sun.
const SACRED_PLACES: Array[int] = [WorldData.Structure.CARVED_POLES, WorldData.Structure.GROVE,
		WorldData.Structure.CARVED_POLES, WorldData.Structure.CARVED_POLES, WorldData.Structure.CARVED_POLES,
		WorldData.Structure.SACRED_POOL, WorldData.Structure.CAIRN, WorldData.Structure.GROVE,
		WorldData.Structure.ALTAR, WorldData.Structure.ALTAR]
## Each module's Kind, by WorldData.Structure.
const KIND_OF := {
	WorldData.Structure.PRIESTS_HOUSE: Kind.PRIESTS_HOUSE, WorldData.Structure.TEMPLE_TOWER: Kind.TOWER,
	WorldData.Structure.GROVE: Kind.SACRED_PLACE, WorldData.Structure.SACRED_POOL: Kind.SACRED_PLACE,
	WorldData.Structure.CARVED_POLES: Kind.SACRED_PLACE, WorldData.Structure.CAIRN: Kind.SACRED_PLACE,
	WorldData.Structure.ALTAR: Kind.SACRED_PLACE,
}
## What modules do (see the top): a town with a priests' house forgets PRIESTS_KEEP as often,
## and holds to its faith HOLD_PRIESTS more; one with a sacred place HOLD_SACRED more, and
## its festivals draw SACRED_GUESTS more from each town; each tower makes it pull PULL_TOWER
## times as hard on others.
const PRIESTS_KEEP := 0.5
const HOLD_PRIESTS := 1.0
const HOLD_SACRED := 1.0
const SACRED_GUESTS := 1
const PULL_TOWER := 1.25
## How the chronicle tells of a town's first of each module ("Ostra ..."), by
## WorldData.Structure, with its faith's name after it where it has one.
const TOLD := {
	WorldData.Structure.PRIESTS_HOUSE: "built a house beside their temple for its priests, the keepers of their learning",
	WorldData.Structure.TEMPLE_TOWER: "raised a tower beside their temple, seen from far off",
	WorldData.Structure.GROVE: "planted a sacred grove beside their temple",
	WorldData.Structure.SACRED_POOL: "dug a sacred pool beside their temple",
	WorldData.Structure.CARVED_POLES: "raised carved poles beside their temple",
	WorldData.Structure.CAIRN: "piled a cairn beside their temple",
	WorldData.Structure.ALTAR: "raised a fire altar beside their temple",
}


## The module Kind a building (a WorldData.Structure) is, or -1 if it's none.
static func kind_of(built: int) -> int:
	return KIND_OF.get(built, -1)


## How many of a Kind of module town `t`'s temple has.
static func count(towns: Towns, t: int, kind: int) -> int:
	return towns._modules[t * Kind.size() + kind]


## How many of a Kind of module town `t`'s temple takes, as big as it has grown (CORES): none
## without a temple.
static func room_for(towns: Towns, t: int, kind: int) -> int:
	return CORES[kind].get(towns.temple(t), 0)


## How many more modules town `t`'s temple could take, grown as great as a temple grows (the
## last of Towns.TEMPLES), whatever it is now.
static func room_left(towns: Towns, t: int) -> int:
	var greatest: int = Towns.TEMPLES[Towns.TEMPLES.size() - 1]
	var left := 0
	for kind in Kind.size():
		left += maxi(CORES[kind].get(greatest, 0) - count(towns, t, kind), 0)
	return left


## What town `t` would build a Kind of module as (a WorldData.Structure): its faith's sacred
## place by its spirit (NONE if it follows none), or BUILT_AS.
static func built_as(world: WorldData, t: int, kind: int) -> int:
	if kind != Kind.SACRED_PLACE:
		return BUILT_AS[kind]
	var faith := world.towns.faith[t]
	return SACRED_PLACES[world.faiths.spirit[faith]] if faith >= 0 else WorldData.Structure.NONE


## The modules town `t`'s temple wants, appended to `kinds` with what each scores in `scores`
## (as Towns.wanted_buildings): each Kind its temple has room for more of (room_for), once the
## town knows how to build it (TECHS) and has LEAST_PEOPLE, and, built of stone, has stone
## near its camp.
static func wanted(world: WorldData, t: int, kinds: Array[int], scores: Array[float],
		lean: PackedFloat64Array) -> void:
	var towns := world.towns
	if not towns.has_temple(t):
		return
	for kind in Kind.size():
		if count(towns, t, kind) >= room_for(towns, t, kind) or not towns.knows(t, TECHS[kind]) \
				or towns.size[t] < LEAST_PEOPLE[kind] or (OF_STONE[kind] and towns._stones[t].is_empty()):
			continue
		var built := built_as(world, t, kind)
		if built != WorldData.Structure.NONE:
			Towns._want(kinds, scores, lean, built, Towns.PRIORITY_MODULE, CHOICES[kind])


## Where town `t` would build a module (`built`, a WorldData.Structure): a tile beside its
## temple, off its lanes (Towns.lanes_of) and its streets, where its builders can get to
## (Towns.reachable): open ground with nothing built on
## it; or else a field just past its rings (cleared for it as it's begun: Towns._clear_field);
## or else a home of its own within them (Towns.single_home: for a priests' house, its household
## becomes the priests').
## -1 if there's none.
static func spot(world: WorldData, t: int, built: int) -> int:
	var towns := world.towns
	var core := towns.temple_at(t)
	if core < 0:
		return -1
	var at := towns.home[t]
	var lanes := towns.lanes_of(world, t) if WorldData.SOLID[built] == 1 else PackedInt32Array()
	var field := -1
	var dwelling := -1
	for next in Towns._around(world, core):
		if lanes.has(next) or world.roads[next] != 0 or not towns.reachable(world, t, next):
			continue
		var inside := PathFinder.distance(world, at, next) <= towns.radius[t]
		if Towns._open(world, next) and world.structure[next] == WorldData.Structure.NONE:
			return next
		if field < 0 and not inside and world.terrain[next] == WorldData.Terrain.FARMLAND \
				and world.structure[next] == WorldData.Structure.NONE:
			field = next
		elif dwelling < 0 and inside and Towns.single_home(world.structure[next]):
			dwelling = next
	return field if field >= 0 else dwelling


## How the chronicle tells of town `t`'s first module of this kind (`built`): "Ostra planted a
## sacred grove beside their temple, for Kesha, the Deer Mother."
static func told(world: WorldData, t: int, built: int) -> String:
	var towns := world.towns
	var faith := towns.faith[t]
	var line := "%s %s" % [towns.town_name[t], TOLD[built]]
	if kind_of(built) == Kind.SACRED_PLACE and faith >= 0:
		line += ", for %s" % world.faiths.name_of(faith)
	return line + "."
