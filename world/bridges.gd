class_name Bridges
extends RefCounted
## Bridges (docs/humans-plan.md, "Trade routes"): where a road between towns meets deep water
## it can't ford, a town builds a bridge over it, and lays its road across (Roads._plan_roads).
##
## The map keeps a byte a tile (WorldData.bridges) for deep water: the Kind of bridge there,
## and RUIN where only the piers of a stone bridge are left, for a town to bridge again more
## cheaply. A bridge carries a road, whose kind and condition are in the roads byte as on
## land: people cross at the road's speed (WorldData.can_enter, Roads.walk). A road builder
## builds a bridge with the road over it (RoadWorks), at a cost of work, timber and stone by
## kind; a bridge wears like a road (Roads.wear), is mended with it (Roads._plan_upkeep), and
## may be lost to fire, a flood or an army (burn, floods, broken_by_army).


enum Kind { NONE, WOOD, HYBRID, STONE }
const KIND := 3
const RUIN := 4
const KIND_NAMES: Array[String] = ["", "a wooden bridge", "a bridge of timber on stone piers", "a stone bridge"]
## The widest stretch of deep water each kind crosses, in tiles.
const SPAN: Array[int] = [0, 3, 6, 10]
## A tile of bridge takes this many days of a road builder's work, beyond the road over it,
## and this much timber (logs) and stone. Wood needs roads and copper tools, hybrid masonry,
## and stone masonry and engineering.
const WORK: Array[float] = [0.0, 2.0, 4.0, 6.0]
const TIMBER: Array[float] = [0.0, 1.5, 1.0, 1.0]
const STONE: Array[float] = [0.0, 0.0, 1.5, 4.0]
## The share of the stone a bridge takes that standing piers save.
const PIERS_SAVE := 0.5
## What a tile of deep water to be bridged counts in the way a road takes (Roads.route): a
## bridge is a work of many days, so a road goes round where it can.
const COST := 12
## The chances a year of an unkept bridge losing a point of its road's condition, by Kind: a
## wooden bridge a point a year (gone in about 15), one on stone piers half a point, a stone
## bridge a quarter (about 60). A bridge worn out is lost (break_off).
const WEAR: Array[float] = [0.0, 1.0, 0.5, 0.25]
## The timber and stone a bridge's mending takes for each point of condition restored, beyond
## the road's own (Roads.MAINT_WORK and MAINT_STONE).
const MAINT_TIMBER: Array[float] = [0.0, 0.2, 0.1, 0.0]
const MAINT_STONE: Array[float] = [0.0, 0.0, 0.05, 0.15]
## The chance a bridge within BURNS_WITHIN tiles of a building that catches fire burns too
## (Towns._house_fire), and that one beside ground the spring floods cover is carried off.
const BURNS_WITHIN := 2
const BURNS: Array[float] = [0.0, 0.5, 0.2, 0.0]
const FLOOD_TAKES: Array[float] = [0.0, 0.5, 0.2, 0.0]
## The chance an army taking a town breaks each bridge within Roads.KEPT_RANGE of it, to slow
## its enemy: a wooden bridge half the time, one on piers a third, a stone bridge a quarter,
## which leaves its piers standing.
const ARMY_BREAKS: Array[float] = [0.0, 0.5, 0.34, 0.25]


## The Kind of bridge on tile `i`, or NONE where there's none (on land, or over deep water
## without one, or where only piers are left).
static func kind(world: WorldData, i: int) -> int:
	return world.bridges[i] & KIND if world.terrain[i] == WorldData.Terrain.DEEP_WATER else Kind.NONE


## Whether a bridge spans tile `i`.
static func is_bridge(world: WorldData, i: int) -> bool:
	return kind(world, i) != Kind.NONE


## Whether only the piers of a stone bridge are left on tile `i`.
static func is_ruin(world: WorldData, i: int) -> bool:
	return world.terrain[i] == WorldData.Terrain.DEEP_WATER and world.bridges[i] & RUIN != 0


## What a tile of bridge takes of town `t`, built over standing piers or anew: timber and
## stone.
static func needs(world: WorldData, i: int, by: int) -> Vector2:
	var saved := PIERS_SAVE if world.bridges[i] & RUIN else 1.0
	return Vector2(TIMBER[by], STONE[by] * saved)


## Whether town `t` knows how to build a bridge of Kind `by`.
static func can_build(towns: Towns, t: int, by: int) -> bool:
	match by:
		Kind.WOOD:
			return towns.knows(t, Knowledge.Tech.COPPER)
		Kind.HYBRID:
			return towns.knows(t, Knowledge.Tech.MASONRY)
		Kind.STONE:
			return towns.knows(t, Knowledge.Tech.ENGINEERING)
	return false


## The widest stretch of deep water town `t` can bridge, in tiles.
static func span(towns: Towns, t: int) -> int:
	for by in range(Kind.STONE, 0, -1):
		if can_build(towns, t, by):
			return SPAN[by]
	return 0


## The Kind of bridge town `t` builds over a stretch of deep water `wide` tiles across: the
## cheapest that will cross it, or a lasting one where its leaning to build to last makes the
## work worth while (Leanings.Choice.BRIDGE). None if it can cross none that wide.
static func choose(world: WorldData, t: int, wide: int) -> int:
	var best := 0
	var best_worth := INF
	var lasting := Leanings.shift(world, t, Leanings.Choice.BRIDGE)
	for by in range(Kind.WOOD, Kind.STONE + 1):
		if SPAN[by] >= wide and can_build(world.towns, t, by):
			# The lasting kinds cost more work: worth it as e^(the town's leaning) times.
			var worth := WORK[by] * exp(-lasting * (by - Kind.WOOD))
			if worth < best_worth:
				best = by
				best_worth = worth
	return best


## Builds a bridge of Kind `by` on tile `i`, over any piers standing there.
static func build(world: WorldData, i: int, by: int) -> void:
	world.bridges[i] = by
	world.changed_tiles.append(i)


## A bridge's yearly turn (Roads.wear), with `roll` (0 to 1): if it isn't kept up, it may
## wear a point of its road's condition (WEAR); one worn out is lost (break_off). Returns
## whether it did.
static func wear(world: WorldData, i: int, roll: float) -> bool:
	var by := kind(world, i)
	if by == Kind.NONE or roll >= WEAR[by] or Roads.kept(world, i):
		return false
	if world.roads[i] >> Roads.CONDITION_SHIFT > 0:
		world.roads[i] -= 1 << Roads.CONDITION_SHIFT
		return true
	break_off(world, i)
	return true


## The bridge on tile `i` is lost: its road with it, and the piers of a stone bridge left
## standing for a town to bridge again more cheaply.
static func break_off(world: WorldData, i: int) -> void:
	var by := kind(world, i)
	world.bridges[i] = RUIN if by == Kind.STONE else 0
	world.roads[i] = 0
	world.changed_tiles.append(i)


## The bridges near a building on fire on tile `at` may burn (BURNS). Returns how many burned.
static func burn(world: WorldData, at: int, day: int) -> int:
	var burned := 0
	for i in Towns._tiles_within(world, at, BURNS_WITHIN):
		var by := kind(world, i)
		if by != Kind.NONE and Towns._roll(world, i, day, 94) < BURNS[by]:
			break_off(world, i)
			burned += 1
	return burned


## The spring floods carry off bridges beside the ground they cover (Weather._flood_share).
## Returns how many.
static func floods(world: WorldData, day: int) -> int:
	var taken := 0
	var rolled := {}
	for at in world.weather.flooded:
		for k in range(at * 6, at * 6 + 6):
			var i := world.neighbour_table[k]
			var by := kind(world, i) if i >= 0 else Kind.NONE
			if by == Kind.NONE or rolled.has(i):
				continue
			rolled[i] = true
			if Towns._roll(world, i, day, 93) < FLOOD_TAKES[by]:
				break_off(world, i)
				taken += 1
	return taken


## An army has taken town `t`: it may break each bridge within Roads.KEPT_RANGE of it, to
## slow its enemy (ARMY_BREAKS). Returns how many it broke.
static func broken_by_army(world: WorldData, t: int, day: int) -> int:
	var broken := 0
	var home := world.towns.home[t]
	for i in Towns._tiles_within(world, home, Roads.KEPT_RANGE + world.towns.radius[t]):
		var by := kind(world, i)
		if by != Kind.NONE and Towns._roll(world, i, day, 95 + by) < ARMY_BREAKS[by]:
			break_off(world, i)
			broken += 1
	return broken
