class_name Industry
extends RefCounted
## Manufacturing and mills (docs/humans-plan.md, Phase 10, part 4): what the crafts of the
## Classical and Medieval eras build, and what each does for its town.
##
## - A brickworks (Knowledge.Tech.KILNS), once a village has clay pits within reach, fires
##   bricks and roof tiles: its dwellings and workshops are roofed with tiles, and a fire
##   spreads from one to the next TILED_SPREAD as often (Towns._burn).
## - An oil press (OIL_PRESSES), once it has OIL_FIELDS fields, presses oil from the seeds and
##   fruit of the harvest: its farmers bring home PRESS_OIL of oil for each day of food they
##   reap while it has less than its store (Towns.render), and it lights its lamps with it,
##   fish or no fish (Towns._burn_light).
## - Mills turned by water, built by a stream among a town's fields as a watermill is: a
##   sawmill (SAWMILLS) for its carpenters, a fulling mill (FULLING) for its weavers, and a
##   hammer mill (TRIP_HAMMERS) for its smiths (MILLS, by Artisans.Trade), once it has their
##   workshop. A shift at a workshop whose trade has its mill makes MILL_GOODS loads
##   (Artisans.work); planks sawn at a sawmill go further, so building takes SAWN_WOOD of the
##   wood (Towns._needs); and toolmakers at a smithy with a hammer mill get on HAMMER_CRAFT
##   times as fast again (People).
## - A horse mill (HORSE_MILLS) grinds grain as a watermill or windmill does, turned by a
##   town's horses or cattle. A watermill comes first where a stream can turn one; then a
##   town that could build either a windmill or a horse mill builds the one its land and
##   herds suit (prefers_horse_mill): a windmill on a rise among its fields, where the wind
##   blows, and a horse mill on the flat if it keeps BEASTS_FOR_MILL horses and cattle; a
##   windmill otherwise (Towns.wanted_buildings).
## - Works (GUILDS): in a village of WORKS_SIZE people, a workshop is rebuilt bigger as its
##   trade's works (Artisans.WORKS), and another for every WORKS_EVERY people more, the trade
##   the town weighs best first (Artisans.weigh). A works takes on WORKS_HANDS times the hands
##   a workshop does (Towns._shop_takes_on).
##
## Mills, the brickworks and the oil press stand out among a town's fields, beyond its rings,
## and are left as ruins when it goes (Towns.FAR_LASTING). Each is weighed with a town's other
## buildings (Towns.choose_building): the brickworks, the oil press and the mills turned by
## water for industry (PRIORITY), the horse mill for the harvest as the other mills are, and
## works as workshops are (PRIORITY_WORKS).

## Fire spreads from a burning building to the next TILED_SPREAD as often in a town with a
## brickworks.
const TILED_SPREAD := 0.25
## An oil press wants OIL_FIELDS fields; its farmers bring home PRESS_OIL of oil for each day
## of food they reap.
const OIL_FIELDS := 10
const PRESS_OIL := 0.01
## Each trade's mill turned by water, by Artisans.Trade (NONE for a trade with none), and the
## tech each needs.
const MILLS: Array[int] = [WorldData.Structure.NONE, WorldData.Structure.HAMMER_MILL, WorldData.Structure.SAWMILL,
		WorldData.Structure.FULLING_MILL, WorldData.Structure.NONE, WorldData.Structure.NONE, WorldData.Structure.NONE,
		WorldData.Structure.NONE, WorldData.Structure.NONE, WorldData.Structure.NONE, WorldData.Structure.NONE,
		WorldData.Structure.NONE]
const MILL_TECHS := {
	WorldData.Structure.SAWMILL: Knowledge.Tech.SAWMILLS, WorldData.Structure.FULLING_MILL: Knowledge.Tech.FULLING,
	WorldData.Structure.HAMMER_MILL: Knowledge.Tech.TRIP_HAMMERS,
}
## The mills turned by water, which stand by a stream (Towns._mill_spot).
const WATER_MILLS: Array[int] = [WorldData.Structure.WATERMILL, WorldData.Structure.SAWMILL,
		WorldData.Structure.FULLING_MILL, WorldData.Structure.HAMMER_MILL]
## A shift at a workshop with its trade's mill makes MILL_GOODS loads; building with a
## sawmill's planks takes SAWN_WOOD of the wood; toolmakers at a smithy with a hammer mill
## get on HAMMER_CRAFT times as fast again.
const MILL_GOODS := 1.5
const SAWN_WOOD := 0.75
const HAMMER_CRAFT := 1.5
## A village grows its first workshop into a works at WORKS_SIZE people, and another for every
## WORKS_EVERY more; a works takes on WORKS_HANDS times the hands.
const WORKS_SIZE := 150
const WORKS_EVERY := 75
const WORKS_HANDS := 3
## How much each matters to a town weighing what to build next (Towns.choose_building), before
## its leanings: the brickworks, oil press and mills turned by water, and a works.
const PRIORITY := 0.6
const PRIORITY_WORKS := 0.5
## A town on the flat with this many horses and cattle in its herds would rather build a horse
## mill than a windmill (prefers_horse_mill).
const BEASTS_FOR_MILL := 6


## Whether town `t` has the mill turned by water for `trade` (MILLS).
static func has_mill_for(towns: Towns, t: int, trade: int) -> bool:
	return towns._trade_mills[t] & (1 << trade) != 0


## Whether town `t` has a brickworks, and so roofs of tiles.
static func tiled(towns: Towns, t: int) -> bool:
	return towns._kilns[t] != 0


## Whether town `t` has an oil press.
static func pressing(towns: Towns, t: int) -> bool:
	return towns._press[t] != 0


## Whether town `t` has beasts to turn a horse mill: horses or cattle in its herds.
static func has_draught(world: WorldData, t: int) -> bool:
	return world.wildlife.herd_of(t, Species.Kind.HORSE) >= 0 or world.wildlife.herd_of(t, Species.Kind.COW) >= 0


## How many horses and cattle town `t` keeps.
static func draught_beasts(world: WorldData, t: int) -> int:
	var beasts := 0
	for kind: int in [Species.Kind.HORSE, Species.Kind.COW]:
		var herd := world.wildlife.herd_of(t, kind)
		if herd >= 0:
			beasts += world.wildlife.herd_size[herd]
	return beasts


## Whether town `t`, able to build either, would rather build a horse mill than a windmill: it
## keeps BEASTS_FOR_MILL horses and cattle to turn one, and has no rise among its fields for
## a windmill to catch the wind on.
static func prefers_horse_mill(world: WorldData, t: int) -> bool:
	if draught_beasts(world, t) < BEASTS_FOR_MILL:
		return false
	var spot := world.towns._mill_spot(world, t, WorldData.Structure.WINDMILL)
	return spot < 0 or world.terrain[spot] != WorldData.Terrain.HILLS


## How many works town `t` wants: none before it knows guilds and is a village of WORKS_SIZE
## people, then one, and another for every WORKS_EVERY people more, at most one for each of its
## workshops.
static func works_wanted(towns: Towns, t: int) -> int:
	if towns.settled[t] < 2 or towns.size[t] < WORKS_SIZE or not towns.knows(t, Knowledge.Tech.GUILDS):
		return 0
	return mini(1 + floori((towns.size[t] - WORKS_SIZE) / float(WORKS_EVERY)), towns.workshop_count(t))


## The workshop town `t` would grow into a works next: the one whose trade it weighs best
## (Artisans.weigh), with its leanings `lean`; -1 if none is left.
static func next_works(world: WorldData, t: int, lean: PackedFloat64Array) -> int:
	var towns := world.towns
	var best := -1
	var best_weight := 0.0
	for trade in Artisans.Trade.size():
		var shop := towns.workshop(t, trade)
		if shop < 0 or Artisans.is_works(world.structure[shop]):
			continue
		var weight := Artisans.weigh(world, t, trade, lean)
		if weight > best_weight:
			best = trade
			best_weight = weight
	return best


## Adds what town `t` wants of its manufacturing to what it weighs building next (see
## Towns.wanted_buildings), with its leanings `lean`: a brickworks, an oil press, its trades'
## mills turned by water, and a workshop grown into a works (as minus the works, rebuilt where
## the workshop stands).
static func wanted(world: WorldData, t: int, kinds: Array[int], scores: Array[float], lean: PackedFloat64Array) -> void:
	var towns := world.towns
	if towns.settled[t] < 2:
		return
	if towns._kilns[t] == 0 and towns.knows(t, Knowledge.Tech.KILNS) and not towns._clays[t].is_empty():
		Towns._want(kinds, scores, lean, WorldData.Structure.BRICKWORKS, PRIORITY, Leanings.Choice.BUILD_INDUSTRY)
	if towns._press[t] == 0 and towns.knows(t, Knowledge.Tech.OIL_PRESSES) and towns._fields[t].size() >= OIL_FIELDS:
		Towns._want(kinds, scores, lean, WorldData.Structure.OIL_PRESS, PRIORITY, Leanings.Choice.BUILD_INDUSTRY)
	for trade in Artisans.Trade.size():
		var mill: int = MILLS[trade]
		if mill != WorldData.Structure.NONE and not has_mill_for(towns, t, trade) and towns.workshop(t, trade) >= 0 \
				and towns.knows(t, MILL_TECHS[mill]):
			Towns._want(kinds, scores, lean, mill, PRIORITY, Leanings.Choice.BUILD_INDUSTRY)
	if towns._works[t] < works_wanted(towns, t):
		var trade := next_works(world, t, lean)
		if trade >= 0:
			Towns._want(kinds, scores, lean, -Artisans.WORKS[trade], PRIORITY_WORKS, Leanings.Choice.BUILD_WORKSHOP)


## For the town panel: "Roofs of tile · lamps of pressed oil · the carpenters' and weavers'
## mills · 2 works", or empty for a town with none of it.
static func describe(towns: Towns, t: int) -> String:
	var parts := PackedStringArray()
	if tiled(towns, t):
		parts.append("roofs of tile")
	if pressing(towns, t):
		parts.append("lamps of pressed oil")
	var milled := PackedStringArray()
	for trade in Artisans.Trade.size():
		if has_mill_for(towns, t, trade):
			milled.append(Artisans.PLURALS[trade] + "'")
	if not milled.is_empty():
		parts.append("the %s %s" % [Towns._list(milled), "mill" if milled.size() == 1 else "mills"])
	var works: int = towns._works[t]
	if works > 0:
		parts.append("a works" if works == 1 else "%d works" % works)
	if parts.is_empty():
		return ""
	var text := " · ".join(parts)
	return text[0].to_upper() + text.substr(1)
