class_name Drives
extends RefCounted
## What a town needs or covers, each on a scale of its own, as its choices weigh them
## (docs/humans-plan.md, Phase 9c). The choices read these, rather than each judging hunger
## or want its own way; what a town lacks of ore and wood is Towns' to say (Towns.ore_lacked,
## Towns.short_of_wood), as it keeps the ore and woods in reach.

## A town is hungry, as raiders judge it, on rations under HUNGRY_RATION, or with stores
## under HUNGRY_STORES days a head. It's hungry for land (land) as its rations fall from
## WANT_RATION to LAND_RATION, or as its people out of work go from Unrest.TOLERATED to
## Unrest.WORST.
const HUNGRY_RATION := 0.85
const HUNGRY_STORES := 15.0
const WANT_RATION := 0.9
const LAND_RATION := 0.6


## Whether town `t` is hungry enough to raid any neighbour it doesn't like.
static func hungry(world: WorldData, t: int) -> bool:
	var towns := world.towns
	return towns.ration[t] < HUNGRY_RATION or towns.food[t] < HUNGRY_STORES * towns.size[t]


## How hungry town `t` is for land, from 0 to 1: its people hungry, or out of work, whichever
## is more.
static func land(world: WorldData, t: int) -> float:
	var towns := world.towns
	var hunger := clampf((WANT_RATION - towns.ration[t]) / (WANT_RATION - LAND_RATION), 0.0, 1.0)
	var idle := clampf((towns.out_of_work[t] - Unrest.TOLERATED) / (Unrest.WORST - Unrest.TOLERATED), 0.0, 1.0)
	return maxf(hunger, idle)


## How rich town `o` is to covet, from 0 to 2: 1 if it has found gold or silver it can still
## dig, and up to 1 more for its treasure (all of it at Leaders.RICH_TREASURE).
static func riches(world: WorldData, o: int) -> float:
	var towns := world.towns
	return (1.0 if towns.riches_near(world, o) != 0 else 0.0) + minf(towns.treasure(o) / Leaders.RICH_TREASURE, 1.0)
