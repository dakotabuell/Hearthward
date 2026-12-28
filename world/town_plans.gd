class_name TownPlans
extends RefCounted
## How towns use their room, pack their homes tighter, grow when it runs out, and lay
## themselves out (docs/humans-plan.md, "Towns that grow into cities", parts 1 to 3).
##
## A settled town builds in the rings round its fire (Towns.radius): its homes, workshops,
## wells and public buildings. Its barns, pens, storage pits, drying racks and smelter go out
## past them, in its yards (YARDS): the first YARD_RINGS rings of its fields, on open ground or
## on a field cleared for them (yard_spot). One still standing within its rings (built there
## before, or grown over as the town grew) is moved out when the town needs the room
## (movable): taken down for what it builds there, and built again in its yards. Wherever it
## builds, its builders can get to (Towns.reachable): never a tile walled in by its buildings.
##
## As it grows and learns, a town packs its homes tighter (dense_home): once it's a town (a
## planned village sooner), in rows of houses sharing their walls, and as a planned city in
## tenements, each sheltering more households on a tile (Humans.HOUSEHOLDS). It builds them new
## while it has room, as its ways lean (Leanings.Choice.BUILD_DENSE); and once it hasn't, in
## place of the homes it has (to_pack), if its ways lean to packing in rather than building
## out over its fields (leans_dense), or it can build out no further (can_grow).
##
## A village short of shelter with no room left in its rings grows another ring (grow), once
## it has GROW_LEAST people, in winter, once its harvest is in: the fields there go back to
## bare ground, and its fields move out with it. One that can pack its homes tighter, and
## leans to, does that first (packs_tighter). Its size, not its rings, makes it a village, a
## town or a city (town_word).
##
## Until it knows town planning a village grows as it will (Plan.GROWN): its homes round its
## fire, nearest first, and its streets out from it (streets), one along its lane
## (Towns.lanes_of) and, once it builds in three rings, three, every other way round. Once it
## knows town planning, its people's style (Cultures.style) lays it out (plan_of: Plan), along
## its lane, its main street; and its people's ways bend the plan (bent, ready): the
## hierarchical lay a square round the fire sooner (lays_square) and a grand street (a ring
## road round a roundhouse town, a grand avenue beside others' main street); the mercantile a
## market square on it (market_at); the devout a precinct round their temple (precinct); and
## the warlike raise their keep as a citadel (builds_citadel). Its noxious and fiery trades go
## to its edge or by the water, its clean ones near its centre (workshop_spot). Whatever it
## plans, a close-knit village grows bigger before it splits and an open one splits sooner
## (split_size).

## What goes in a town's yards, and how many rings of its fields they take.
const YARDS: Array[int] = [WorldData.Structure.BARN, WorldData.Structure.PEN, WorldData.Structure.STORAGE_PIT,
		WorldData.Structure.DRYING_RACK, WorldData.Structure.SMELTER]
const YARD_RINGS := 2
## What stands in a town's yards (YARDS, and the racks and pits left damaged there), counted as
## the town's as far out as its yards reach (yard_far).
const YARD_KINDS: Array[int] = [WorldData.Structure.BARN, WorldData.Structure.PEN, WorldData.Structure.STORAGE_PIT,
		WorldData.Structure.DRYING_RACK, WorldData.Structure.SMELTER, WorldData.Structure.DAMAGED_RACK,
		WorldData.Structure.DAMAGED_PIT]
## What a town moves out of its rings for the room, the least loss first: a rack or pit left
## damaged, a rack, a pit, a pen, a smelter, a barn.
const MOVED_OUT: Array[int] = [WorldData.Structure.DAMAGED_RACK, WorldData.Structure.DAMAGED_PIT,
		WorldData.Structure.DRYING_RACK, WorldData.Structure.STORAGE_PIT, WorldData.Structure.PEN,
		WorldData.Structure.SMELTER, WorldData.Structure.BARN]
## The people a village needs before it grows a third ring, and a fourth (Roads.MOST_RADIUS).
const GROW_LEAST: Array[int] = [40, 100]
## The season (WorldData.season) a village grows in: winter, once its harvest is in, so the
## fields it builds out over have nothing growing in them, and it sows new ground further out
## in spring.
const GROWS_IN := 3
## A village of TOWN_SIZE people is a town (a planned one paves a square round its fire:
## Roads), and one of CITY_SIZE a city (a planned one of four rings lays more streets).
const TOWN_SIZE := 100
const CITY_SIZE := 250
## A planned village packs its homes in rows from ROWS_PLANNED people (others once they're
## towns, TOWN_SIZE: dense_home).
const ROWS_PLANNED := 60

## How a town lays itself out: as it will, until it knows town planning (GROWN); and then by
## its people's style (Cultures.style, in its order), along its lane (Towns.lanes_of), its main
## street out from its fire both ways (streets, home_spot):
## - RINGS (roundhouses): its homes in rings round the fire, nearest first; its grand street
##   (for others an avenue) a ring road round its third ring (RING_ROAD), once it builds in four.
## - FARMSTEADS (longhouses): its homes out at its edge, spread apart among its fields, each
##   with what goes in its yards beside it (yard_spot); a city, a second street across the
##   first.
## - BLOCKS (courtyard houses): two streets crossing at its fire, and its homes packed together
##   in blocks between them, from the centre out; a city, a third.
## - ROWS (tall houses): straight streets on either side of its main street, ROW_STREETS out,
##   and its homes in rows along them; a city, a street across them all.
enum Plan { GROWN, RINGS, FARMSTEADS, BLOCKS, ROWS }
## The ring a roundhouse town lays its ring road round (Plan.RINGS), between its homes: its
## grand street, so only once it's big enough for its ways (AVENUE_SIZE), as it takes a
## third of a town of four rings.
const RING_ROAD := 3
## How far apart a town of tall houses lays its straight streets (Plan.ROWS), so each row of
## homes between them faces one; and how far out along its main street a market square goes
## (market_at).
const ROW_STREETS := 3
const MARKET_OUT := 2
## The people a planned town needs (bent: fewer as its ways lean to it, more as they lean
## against) for its grand street (Leanings.Choice.PLAN_GRAND, as for its square: TOWN_SIZE), a
## grand avenue beside its main street or a roundhouse town's ring road (RING_ROAD), a market
## square (PLAN_MARKET) and a precinct round its temple (PLAN_PRECINCT).
const AVENUE_SIZE := CITY_SIZE
const MARKET_SIZE := 150
const PRECINCT_SIZE := 150
## The trades a planned town puts at its edge or by the water (workshop_spot), noxious or fiery
## (Artisans.Trade): potters, smiths, dyers and tanners.
const NOXIOUS: Array[int] = [Artisans.Trade.POTTER, Artisans.Trade.SMITH, Artisans.Trade.DYER,
		Artisans.Trade.TANNER]
## What a longhouse town's yards weigh being beside one of its homes (yard_spot), so each has
## its barn or pen beside it: more than being beside the rest of its yards.
const FARMSTEAD_YARD := 10
## What a longhouse town's home loses for standing within its rings (home_spot), against one
## out among its fields: the core keeps its square, temple, inn, workshops and walls.
const CORE_PLENTY := 40
## How each Plan lays a town out, as its panel tells it (plan_text).
const PLAN_TEXTS: Array[String] = ["", "laid out in rings round its fire", "laid out as farmsteads among its fields",
		"laid out in blocks round a crossing", "laid out in rows along straight streets"]


## What a settled town is called by its size: a village, a town, or a city.
static func town_word(towns: Towns, t: int) -> String:
	if towns.size[t] >= CITY_SIZE:
		return "city"
	return "town" if towns.size[t] >= TOWN_SIZE else "village"


## Whether town `t` lays a square round its fire (streets), and puts up a fountain, statue or
## monument there (Decorations): it knows town planning, builds in more than its first rings,
## and has TOWN_SIZE people, as its ways bend it (bent: Leanings.Choice.PLAN_GRAND).
static func lays_square(world: WorldData, t: int) -> bool:
	var towns := world.towns
	return towns.knows(t, Knowledge.Tech.TOWN_PLANNING) and towns.radius[t] > Towns.BASE_RADIUS \
			and bent(world, t, TOWN_SIZE, Leanings.Choice.PLAN_GRAND)


## Whether town `t` has the people it needs for something its plan has (`needed`), as its
## ways bend it: its people times how readily it lays it out (`choice`: ready), so a town whose
## ways lean to it needs fewer, and one whose ways lean against it more.
static func bent(world: WorldData, t: int, needed: int, choice: int) -> bool:
	return world.towns.size[t] * ready(world, t, choice) >= needed


## How readily town `t` makes `choice` (a Leanings.Choice of its plan) against the usual:
## e^(its weights × its people's ways, Cultures.ways_of). A town is laid out for generations,
## so its plan goes by its people's ways, not the temperament of whoever rules it now.
static func ready(world: WorldData, t: int, choice: int) -> float:
	return exp(Leanings.weigh(world.cultures.ways_of(world.towns.culture[t]), choice))


## How town `t` lays itself out (Plan): as it will (GROWN) until it's settled for good and
## knows town planning, and then by its people's style.
static func plan_of(world: WorldData, t: int) -> int:
	var towns := world.towns
	if towns.settled[t] != 2 or not towns.knows(t, Knowledge.Tech.TOWN_PLANNING):
		return Plan.GROWN
	return Plan.RINGS + world.cultures.style(towns.culture[t])


## The streets of town `t`'s plan (Plan), which Roads._plan_streets lays: each a pair, its
## tiles in the order they're laid, and whether it goes round what's in its way (a square, a
## ring road, a street not out from the fire) rather than ending there (a street out from the
## fire). First its square (lays_square); then, in a village of two rings, its one street,
## along its lane; in a town of more, its plan's streets; and then what its ways add: its
## grand street (AVENUE_SIZE), an avenue beside its main street or a roundhouse town's ring
## road, a market square (market_at) and a precinct round its temple (precinct).
static func streets(world: WorldData, t: int) -> Array:
	var towns := world.towns
	var home := towns.home[t]
	var reach := towns.radius[t]
	var found := []
	if lays_square(world, t):
		found.append([Walls.ring(world, home, 1), true])
	var lane := home % 3  # Its main street runs along its lane (Towns.lanes_of).
	if reach <= Towns.BASE_RADIUS:
		_through(world, found, home, lane, reach)
		return found
	var city := reach >= Roads.MOST_RADIUS and towns.size[t] >= CITY_SIZE
	var grand := bent(world, t, AVENUE_SIZE, Leanings.Choice.PLAN_GRAND)
	var plan := plan_of(world, t)
	match plan:
		Plan.GROWN:
			var first := Roads._street_lines(world, t)
			for direction in [first, first + 2, first + 4]:
				found.append([_straight(world, home, direction, home, reach), false])
			return found
		Plan.RINGS:
			_through(world, found, home, lane, reach)
			if grand and reach > RING_ROAD:
				found.append([Walls.ring(world, home, RING_ROAD), true])  # Its grand street.
		Plan.FARMSTEADS:
			_through(world, found, home, lane, reach)
			if city:
				_through(world, found, home, lane + 2, reach)
		Plan.BLOCKS:
			_through(world, found, home, lane, reach)
			_through(world, found, home, lane + 2, reach)
			if city:
				_through(world, found, home, lane + 1, reach)
		Plan.ROWS:
			_through(world, found, home, lane, reach)
			_beside(world, found, home, lane, lane + 1, ROW_STREETS, reach)
			_beside(world, found, home, lane, lane + 4, ROW_STREETS, reach)
			if city:
				_through(world, found, home, lane + 1, reach)
	if grand and plan != Plan.RINGS:
		_beside(world, found, home, lane, lane + 1, 1, reach)  # A grand avenue, two streets wide.
	var market := market_at(world, t)
	if market >= 0:
		var square := PackedInt32Array()
		for i in Walls.ring(world, market, 1):
			if i != home and PathFinder.distance(world, home, i) <= reach:
				square.append(i)
		found.append([square, true])
	var court := precinct(world, t)
	if not court.is_empty():
		found.append([court, true])
	return found


## Where town `t`'s plan lays its streets (streets), laid yet or not: kept clear of what it
## builds in its rings (Towns._building_spot), as its lanes are.
static func street_tiles(world: WorldData, t: int) -> PackedInt32Array:
	var found := PackedInt32Array()
	for street: Array in streets(world, t):
		found.append_array(street[0])
	return found


## How town `t` is laid out, for its panel: "laid out in rings round its fire, with a square
## and a market square", or "" while it grows as it will.
static func plan_text(world: WorldData, t: int) -> String:
	var plan := plan_of(world, t)
	if plan == Plan.GROWN:
		return ""
	var towns := world.towns
	var has := PackedStringArray()
	if lays_square(world, t):
		has.append("a square")
	if bent(world, t, AVENUE_SIZE, Leanings.Choice.PLAN_GRAND):
		if plan == Plan.RINGS:
			if towns.radius[t] > RING_ROAD:
				has.append("a ring road")
		elif towns.radius[t] > Towns.BASE_RADIUS:
			has.append("a grand avenue")
	if market_at(world, t) >= 0:
		has.append("a market square")
	if not precinct(world, t).is_empty():
		has.append("a temple precinct")
	if towns.has_keep(t) and builds_citadel(world, t):
		has.append("a citadel")
	return PLAN_TEXTS[plan] + ("" if has.is_empty() else ", with " + Towns._list(has))


## Adds the street out from tile `home` both ways along `direction` (and its opposite), out to
## `reach`, to `found` (as streets).
static func _through(world: WorldData, found: Array, home: int, direction: int, reach: int) -> void:
	for way in [direction % 6, (direction + 3) % 6]:
		found.append([_straight(world, home, way, home, reach), false])


## Adds the street beside the one through tile `home` along `direction`, `apart` steps out
## towards `side` (a HexGrid.Direction), running both ways along it within `reach` of `home`, to
## `found` (as streets: one that goes round what's in its way, not starting from the fire).
static func _beside(world: WorldData, found: Array, home: int, direction: int, side: int, apart: int,
		reach: int) -> void:
	var start := home
	for step in apart:
		start = world.neighbour_table[start * 6 + side % 6]
		if start < 0:
			return
	if PathFinder.distance(world, home, start) > reach:
		return
	var line := PackedInt32Array([start])
	line.append_array(_straight(world, start, direction % 6, home, reach))
	line.append_array(_straight(world, start, (direction + 3) % 6, home, reach))
	found.append([line, true])


## The tiles from tile `from` (not counting it) straight along `direction` (a
## HexGrid.Direction), as long as they're within `reach` of tile `home`.
static func _straight(world: WorldData, from: int, direction: int, home: int, reach: int) -> PackedInt32Array:
	var found := PackedInt32Array()
	var at := from
	while true:
		at = world.neighbour_table[at * 6 + direction]
		if at < 0 or PathFinder.distance(world, home, at) > reach:
			break
		found.append(at)
	return found


## The middle of town `t`'s market square, if it lays one: planned, of three rings or more, with
## MARKET_SIZE people as its ways bend it (bent: Leanings.Choice.PLAN_MARKET); a tile of its
## main street MARKET_OUT steps out from its fire, and the square the tiles round it. -1 if it
## lays none.
static func market_at(world: WorldData, t: int) -> int:
	var towns := world.towns
	if towns.radius[t] <= Towns.BASE_RADIUS or plan_of(world, t) == Plan.GROWN \
			or not bent(world, t, MARKET_SIZE, Leanings.Choice.PLAN_MARKET):
		return -1
	var at := towns.home[t]
	for step in MARKET_OUT:
		at = world.neighbour_table[at * 6 + towns.home[t] % 3]
		if at < 0:
			return -1
	return at


## The precinct round town `t`'s temple, if it lays one: planned, with PRECINCT_SIZE people as
## its ways bend it (bent: Leanings.Choice.PLAN_PRECINCT), and a temple: the tiles round the
## temple and its modules, within its rings, but for those kept for the modules its temple may
## yet take, grown as great as a temple grows (Modules.room_left), where Modules.spot would put
## them. Empty if it lays none.
static func precinct(world: WorldData, t: int) -> PackedInt32Array:
	var towns := world.towns
	var core := towns.temple_at(t)
	var court := PackedInt32Array()
	if core < 0 or plan_of(world, t) == Plan.GROWN or not bent(world, t, PRECINCT_SIZE, Leanings.Choice.PLAN_PRECINCT):
		return court
	var home := towns.home[t]
	var lanes := towns.lanes_of(world, t)
	var around := Towns._around(world, core)
	var kept := PackedInt32Array()
	var left := Modules.room_left(towns, t)
	for open in [true, false]:  # Open ground first, then homes of their own.
		for next in around:
			if kept.size() >= left:
				break
			if lanes.has(next) or world.roads[next] != 0 or kept.has(next):
				continue
			var fits := (Towns._open(world, next) and world.structure[next] == WorldData.Structure.NONE) if open \
					else Towns.single_home(world.structure[next])
			if fits:
				kept.append(next)
	var group := PackedInt32Array([core])
	for next in around:
		if Modules.kind_of(world.structure[next]) >= 0:
			group.append(next)
	for at in group:
		for next in Towns._around(world, at):
			if next != home and not group.has(next) and not kept.has(next) and not court.has(next) \
					and PathFinder.distance(world, home, next) <= towns.radius[t]:
				court.append(next)
	return court


## Where planned town `t` builds a home (Towns._building_spot), on open ground with nothing
## built on it in the rings past its square (from the second out), off `avoid` (its lanes): by
## its plan (Plan), nearest its fire first (RINGS); as far out and as far from its other homes
## as it can (FARMSTEADS); beside as many of its homes as it can, from the centre out (BLOCKS);
## or by a street, beside its other homes, from the centre out (ROWS). -1 if there's none.
## Where town `t` puts a home (a WorldData.Structure of Towns.DWELLINGS), off `avoid` (its
## lanes): in its rings for every plan but a longhouse town's, and then out among its fields
## as far as its yards reach and one ring past (yard_spot puts a barn or a pen beside each),
## on open ground or on a field whose crop is in, so they make farmsteads (Plan.FARMSTEADS).
## The core keeps its square, temple, inn, workshops and walls, so a farmstead town's homes
## stay past its rings. -1 if there's none.
static func home_spot(world: WorldData, t: int, avoid: PackedInt32Array) -> int:
	var towns := world.towns
	var home := towns.home[t]
	var plan := plan_of(world, t)
	var farmsteads := plan == Plan.FARMSTEADS
	var reach := yard_far(towns, t) if farmsteads else towns.radius[t]
	var best := -1
	var best_score := -(1 << 30)
	for i in Towns._tiles_within(world, home, reach):
		if avoid.has(i) or world.structure[i] != WorldData.Structure.NONE or world.roads[i] != 0:
			continue
		var ring := PathFinder.distance(world, home, i)
		if ring < 2:
			continue
		if not Towns._open(world, i) and not (farmsteads and _fallow(world, i)):
			continue
		var score := -ring
		match plan:
			Plan.FARMSTEADS:
				score = ring * 4 - _homes_beside(world, i) * 6 + _yards_beside(world, i) * 12 \
						- (CORE_PLENTY if ring <= towns.radius[t] else 0)
			Plan.BLOCKS:
				score = _homes_beside(world, i) * 4 - ring
			Plan.ROWS:
				score = (8 if _by_street(world, i) else 0) + _homes_beside(world, i) - ring
		if score > best_score and towns.reachable(world, t, i):
			best_score = score
			best = i
	return best


## Whether tile `i` is a field whose crop is in (fallow: WorldData.Terrain.FARMLAND with
## nothing growing on it), so a longhouse town's home can go on it (home_spot).
static func _fallow(world: WorldData, i: int) -> bool:
	return world.terrain[i] == WorldData.Terrain.FARMLAND and world.vegetation[i] == WorldData.Vegetation.NONE


## How many of tile `i`'s neighbours stand in a town's yards (YARD_KINDS).
static func _yards_beside(world: WorldData, i: int) -> int:
	var yards := 0
	for k in range(i * 6, i * 6 + 6):
		var next := world.neighbour_table[k]
		if next >= 0 and YARD_KINDS.has(world.structure[next]):
			yards += 1
	return yards


## Where planned town `t` (plan_of) opens a workshop of `trade` (an Artisans.Trade), or its inn
## (`trade` -1), on open ground with nothing built on it in the rings past its square, off
## `avoid` (its lanes): a noxious or fiery trade (NOXIOUS) by the water if it can, else as far
## out as it can, by a street; a clean one, or its inn, by its market square if it has one
## (market_at), and by a street, as near its centre as it can. -1 if there's none, if it isn't
## planned, or for an inn, if it has no market square (Towns._roadside then: by a street, out
## where travellers come in).
static func workshop_spot(world: WorldData, t: int, trade: int, avoid: PackedInt32Array) -> int:
	if plan_of(world, t) == Plan.GROWN:
		return -1
	var towns := world.towns
	var home := towns.home[t]
	var noxious := NOXIOUS.has(trade)
	var market := -1 if noxious else market_at(world, t)
	if trade < 0 and market < 0:
		return -1
	var water := world.wildlife.water_distance
	var best := -1
	var best_score := -(1 << 30)
	for i in Towns._tiles_within(world, home, towns.radius[t]):
		if world.structure[i] != WorldData.Structure.NONE or not Towns._open(world, i) or avoid.has(i):
			continue
		var ring := PathFinder.distance(world, home, i)
		if ring < 2:
			continue
		var street := 1 if _by_street(world, i) else 0
		var score := 0
		if noxious:
			score = (16 if water[i] <= 1 else 0) + ring * 2 + street
		else:
			score = (16 if market >= 0 and PathFinder.distance(world, market, i) == 2 else 0) + street * 4 - ring
		if score > best_score and towns.reachable(world, t, i):
			best_score = score
			best = i
	return best


## Whether planned town `t` raises its keep as a citadel (citadel_spot), rather than by its
## fire: its people's ways lean to it (ready: Leanings.Choice.PLAN_CITADEL, more than usual).
static func builds_citadel(world: WorldData, t: int) -> bool:
	return plan_of(world, t) != Plan.GROWN and ready(world, t, Leanings.Choice.PLAN_CITADEL) > 1.0


## Where town `t` raises its keep as a citadel (builds_citadel), off `avoid` (its lanes): on
## open ground (a tent's, or else a home of its own: Towns.single_home) on a hill within its
## rings, if it has one; else as far out as it can, nearest where its rings end towards the
## town it faces (Roads._facing). -1 if there's none.
static func citadel_spot(world: WorldData, t: int, avoid: PackedInt32Array) -> int:
	var towns := world.towns
	var home := towns.home[t]
	var reach := towns.radius[t]
	var toward := home
	var facing := Roads._facing(world, t)
	for step in reach:
		var next := world.neighbour_table[toward * 6 + facing]
		if next < 0:
			break
		toward = next
	var best := -1
	var best_score := -(1 << 30)
	for i in Towns._tiles_within(world, home, reach):
		if i == home or avoid.has(i):
			continue
		var open := Towns._open(world, i)
		if not open and not Towns.single_home(world.structure[i]):
			continue
		var score := (1000 if open else 0) + (100 if world.terrain[i] == WorldData.Terrain.HILLS else 0) \
				+ PathFinder.distance(world, home, i) * 10 - PathFinder.distance(world, toward, i)
		if score > best_score and towns.reachable(world, t, i):
			best_score = score
			best = i
	return best


## How many people town `t` grows to before a party splits away (Towns._monthly): a band
## Humans.SPLIT_SIZE; a village Humans.VILLAGE_SPLIT, more as its people's ways lean to growing
## rather than splitting, and fewer as they lean against (ready:
## Leanings.Choice.GROW_NOT_SPLIT), though never fewer than a band.
static func split_size(world: WorldData, t: int) -> float:
	if world.towns.settled[t] != 2:
		return Humans.SPLIT_SIZE
	return maxf(Humans.VILLAGE_SPLIT * ready(world, t, Leanings.Choice.GROW_NOT_SPLIT), Humans.SPLIT_SIZE)


## How many of tile `i`'s neighbours are homes (Towns.DWELLINGS).
static func _homes_beside(world: WorldData, i: int) -> int:
	var homes := 0
	for k in range(i * 6, i * 6 + 6):
		var next := world.neighbour_table[k]
		if next >= 0 and Towns.DWELLINGS.has(world.structure[next]):
			homes += 1
	return homes


## Whether tile `i` is beside a street or road.
static func _by_street(world: WorldData, i: int) -> bool:
	for k in range(i * 6, i * 6 + 6):
		var next := world.neighbour_table[k]
		if next >= 0 and world.roads[next] & Roads.KIND:
			return true
	return false


## The home town `t` packs tighter (WorldData.Structure), or NONE while it doesn't: once it
## builds houses (not huts: Towns._dwelling) and is a town (TOWN_SIZE people, or ROWS_PLANNED
## once it knows town planning), a row of them sharing their walls, of stone (STONE_ROW) where
## its houses are of stone or of stone and timber, else of timber (ROW_HOUSES); and as a
## planned city (CITY_SIZE) that knows masonry, with stone near its camp or kilns for brick, a
## TENEMENT.
static func dense_home(towns: Towns, t: int) -> int:
	if towns.settled[t] != 2:
		return WorldData.Structure.NONE
	var dwelling := towns._dwelling(t)
	if dwelling == WorldData.Structure.HUT:
		return WorldData.Structure.NONE
	var planned := towns.knows(t, Knowledge.Tech.TOWN_PLANNING)
	if planned and towns.size[t] >= CITY_SIZE and towns.knows(t, Knowledge.Tech.MASONRY) \
			and (not towns._stones[t].is_empty() or towns.knows(t, Knowledge.Tech.KILNS)):
		return WorldData.Structure.TENEMENT
	if towns.size[t] < (ROWS_PLANNED if planned else TOWN_SIZE):
		return WorldData.Structure.NONE
	return WorldData.Structure.ROW_HOUSES if dwelling == WorldData.Structure.HOUSE else WorldData.Structure.STONE_ROW


## The home of town `t`'s it would rebuild as `dense` (a home it packs tighter: dense_home),
## sheltering more households there (Humans.HOUSEHOLDS): one sheltering the fewest, nearest its
## fire first. -1 if there's none.
static func to_pack(world: WorldData, t: int, dense: int) -> int:
	var towns := world.towns
	var most: int = Humans.HOUSEHOLDS[dense]
	var found := -1
	for i in Towns._tiles_within(world, towns.home[t], towns.radius[t]):
		var households: int = Humans.HOUSEHOLDS.get(world.structure[i], most)
		if households < most and towns.reachable(world, t, i):
			most = households
			found = i
	return found


## Whether town `t` would rather pack its homes tighter than build out over its fields (grow):
## it has a home to pack them in (dense_home) and one to rebuild as it (to_pack), and its ways
## lean that way (leans_dense).
static func packs_tighter(world: WorldData, t: int) -> bool:
	var dense := dense_home(world.towns, t)
	return dense != WorldData.Structure.NONE and to_pack(world, t, dense) >= 0 \
			and leans_dense(Leanings.vector(world, t))


## Whether ways of `lean` (Leanings.vector) would pack a town's homes in rather than spread
## them out: Leanings.Choice.BUILD_DENSE weighs no less than new homes apart (BUILD_SHELTER).
static func leans_dense(lean: PackedFloat64Array) -> bool:
	return Leanings.weigh(lean, Leanings.Choice.BUILD_DENSE) >= Leanings.weigh(lean, Leanings.Choice.BUILD_SHELTER)


## Whether settled town `t` could grow another ring (grow), short of shelter and out of room:
## it has fewer than Roads.MOST_RADIUS, and the people for the next (GROW_LEAST).
static func can_grow(towns: Towns, t: int) -> bool:
	var reach := towns.radius[t]
	return reach < Roads.MOST_RADIUS and towns.size[t] >= GROW_LEAST[reach - Towns.BASE_RADIUS]


## Whether a building (a WorldData.Structure) goes in a town's yards.
static func in_yards(built: int) -> bool:
	return YARDS.has(built)


## How far out from its fire town `t`'s yards reach.
static func yard_far(towns: Towns, t: int) -> int:
	return towns.radius[t] + YARD_RINGS


## Where town `t` puts what goes in its yards (YARDS): past its rings, in the first YARD_RINGS
## rings of its fields, on its own land and off its roads; beside what stands in its yards
## already where it can, so they make a farmyard (and a longhouse town, Plan.FARMSTEADS, beside
## its homes first: FARMSTEAD_YARD, so they make farmsteads); nearest first, and on open ground
## before a fallow field (cleared as the site begins: Towns._begin_site). Never on the tiles
## straight out from its fire, where its roads to other towns leave it (Roads._edge_toward).
## -1 if there's none.
static func yard_spot(world: WorldData, t: int) -> int:
	var towns := world.towns
	var home := towns.home[t]
	var reach := towns.radius[t]
	var regions := world.ensure_regions()
	var straight := _straight_out(world, home, reach + 1, reach + YARD_RINGS)
	var farmsteads := plan_of(world, t) == Plan.FARMSTEADS
	var best := -1
	var best_score := -1
	for i in Towns._tiles_within(world, home, reach + YARD_RINGS):
		if world.structure[i] != WorldData.Structure.NONE or world.roads[i] != 0 or regions[i] != regions[home]:
			continue
		var open := Towns._open(world, i)
		if not open and (world.terrain[i] != WorldData.Terrain.FARMLAND
				or world.vegetation[i] != WorldData.Vegetation.NONE):
			continue  # (A field only once its crop is in.)
		var distance := PathFinder.distance(world, home, i)
		if distance <= reach or straight.has(i):
			continue
		var score := (reach + YARD_RINGS - distance) * 2 + (1 if open else 0)
		for k in range(i * 6, i * 6 + 6):
			var next := world.neighbour_table[k]
			if next >= 0 and YARD_KINDS.has(world.structure[next]):
				score += 8
				break
		if farmsteads and _homes_beside(world, i) > 0:
			score += FARMSTEAD_YARD
		if score > best_score and towns.reachable(world, t, i):
			best_score = score
			best = i
	return best


## The tiles straight out from tile `home` in each of the six directions, from `nearest` to
## `furthest` steps away.
static func _straight_out(world: WorldData, home: int, nearest: int, furthest: int) -> PackedInt32Array:
	var found := PackedInt32Array()
	for direction in 6:
		var at := home
		for step in furthest:
			at = world.neighbour_table[at * 6 + direction]
			if at < 0:
				break
			if step + 1 >= nearest:
				found.append(at)
	return found


## What town `t` would take down within its rings to build there (what goes in its yards,
## MOVED_OUT, the least loss first), so long as it has room in its yards to build it again;
## never one on `avoid` (its lanes, for a solid building). -1 if there's none.
static func movable(world: WorldData, t: int, avoid := PackedInt32Array()) -> int:
	var towns := world.towns
	var found := -1
	var rank := MOVED_OUT.size()
	for i in Towns._tiles_within(world, towns.home[t], towns.radius[t]):
		var at := MOVED_OUT.find(world.structure[i])
		if at >= 0 and at < rank and not avoid.has(i) and towns.reachable(world, t, i):
			rank = at
			found = i
	if found >= 0 and yard_spot(world, t) < 0:
		return -1  # Nowhere to build it again.
	return found


## A village's month (Towns._monthly, before it plans what to build): short of shelter, with
## no room left for a home in its rings (Towns._building_spot, which counts what it could move
## out of them), and not packing its homes tighter first (packs_tighter), it grows another
## ring, whether it knows roads or not, once it has GROW_LEAST people, up to
## Roads.MOST_RADIUS, in winter (GROWS_IN). The fields in the new ring go back to bare ground
## (the gardens and ditches there are gone), and the town's fields move out with it.
static func grow(world: WorldData, t: int, day: int) -> void:
	var towns := world.towns
	if towns.settled[t] != 2 or not can_grow(towns, t) or world.season() != GROWS_IN or towns.besieged[t] \
			or towns._huts[t] >= towns._shelters_needed(t):
		return
	if towns._building_spot(world, t, towns._dwelling(t)) >= 0:
		return  # Room yet.
	if packs_tighter(world, t):
		return  # It packs its homes tighter first.
	widen(world, t, day)


## Town `t` builds in another ring round its fire (see grow), and the chronicle tells of it.
static func widen(world: WorldData, t: int, day: int) -> void:
	var towns := world.towns
	var reach := towns.radius[t] + 1
	towns.radius[t] = reach
	var home := towns.home[t]
	for i in Towns._tiles_within(world, home, reach):
		if PathFinder.distance(world, home, i) != reach:
			continue
		if world.terrain[i] == WorldData.Terrain.FARMLAND:
			world.terrain[i] = WorldData.Terrain.DIRT
			world.vegetation[i] = WorldData.Vegetation.NONE
			world.food[i] = 0.0
			world.changed_tiles.append(i)
		if world.structure[i] == WorldData.Structure.GARDEN or world.structure[i] == WorldData.Structure.DITCH:
			world.structure[i] = WorldData.Structure.NONE
			world.changed_tiles.append(i)
	towns._find_places(world, t)
	towns._count_buildings(world, t)
	world.chronicle.add(day, Chronicle.Kind.BUILT, "%s built out over their nearest fields, to make room." % [
			towns.town_name[t]], t)
