class_name Ties
extends RefCounted
## The ties between two towns that know each other (docs/humans-plan.md, Phase 9c): the
## channels anything passing between them travels along, each with a strength from 0 to 1
## (Tie). Whatever spreads from town to town weighs the channels by rates of its own and
## combines them in its own way (conductance), so a faith (Faiths.monthly), knowledge
## (Towns._learn_from_neighbours) and the swelling sickness (Diseases._carry_plague) all
## travel the one graph. The graph's pieces (networks) show how far anything could travel.

## Of the same people; trading (Relations.Reason.TRADED, in full at TRADE_FULL); the other is
## its overlord; its vassal; of the same realm otherwise; allies; within NEAR tiles.
enum Tie { KIN, TRADE, LORD, VASSAL, REALM, ALLY, NEAR }
const TRADE_FULL := 2.5
const NEAR := 20
## Trading this much of TRADE_FULL keeps towns in touch (in_touch).
const IN_TOUCH := 0.4
## How a spreading thing combines its channels (conductance): as routes that each may carry
## it on their own, with a chance of rate × strength each (ANY: the chance one does); by the
## best of them (MOST); or each multiplying it, by 1 + (its rate - 1) × its strength
## (PRODUCT).
enum Combine { ANY, MOST, PRODUCT }


## The ties from town `t` to town `o`, in Tie's order.
static func of(world: WorldData, t: int, o: int, day: int) -> PackedFloat32Array:
	var ties := buffer()
	fill(world, t, o, day, ties)
	return ties


## A list to fill.
static func buffer() -> PackedFloat32Array:
	var ties := PackedFloat32Array()
	ties.resize(Tie.size())
	return ties


## Puts the ties from town `t` to town `o` in `ties` (from buffer), for a loop over many
## towns that needn't make a list for each.
static func fill(world: WorldData, t: int, o: int, day: int, ties: PackedFloat32Array) -> void:
	var towns := world.towns
	ties[Tie.KIN] = 1.0 if towns.culture[t] == towns.culture[o] else 0.0
	ties[Tie.TRADE] = minf(world.relations.value(t, o, Relations.Reason.TRADED, day) / TRADE_FULL, 1.0)
	ties[Tie.LORD] = 1.0 if towns.overlord[t] == o else 0.0
	ties[Tie.VASSAL] = 1.0 if towns.overlord[o] == t else 0.0
	ties[Tie.REALM] = 0.0
	if ties[Tie.LORD] + ties[Tie.VASSAL] == 0.0:
		var capital := Realms.capital(towns, t)
		if towns.realm_id[capital] >= 0 and capital == Realms.capital(towns, o):
			ties[Tie.REALM] = 1.0
	ties[Tie.ALLY] = 1.0 if world.relations.are_allies(t, o) else 0.0
	ties[Tie.NEAR] = 1.0 if PathFinder.distance(world, towns.home[t], towns.home[o]) <= NEAR else 0.0


## How well something passes along `ties`, with `rates` for each channel (in Tie's order),
## combined `how` (Combine).
static func conductance(ties: PackedFloat32Array, rates: Array[float], how: Combine) -> float:
	var total := 1.0 if how != Combine.MOST else 0.0
	for k in ties.size():
		match how:
			Combine.ANY:
				total *= 1.0 - rates[k] * ties[k]  # The chance none carries it.
			Combine.MOST:
				total = maxf(total, rates[k] * ties[k])
			Combine.PRODUCT:
				total *= 1.0 + (rates[k] - 1.0) * ties[k]
	return 1.0 - total if how == Combine.ANY else total


## The channel that carries most along `ties` with `rates` (Tie), or -1 if none does.
static func strongest(ties: PackedFloat32Array, rates: Array[float]) -> int:
	var best := -1
	var most := 0.0
	for k in ties.size():
		if rates[k] * ties[k] > most:
			most = rates[k] * ties[k]
			best = k
	return best


## Whether towns `t` and `o` are in touch, as fragile knowledge needs (Knowledge.FRAGILE): of
## the same realm, allies, or trading (IN_TOUCH).
static func in_touch(ties: PackedFloat32Array) -> bool:
	return ties[Tie.LORD] + ties[Tie.VASSAL] + ties[Tie.REALM] + ties[Tie.ALLY] > 0.0 or ties[Tie.TRADE] >= IN_TOUCH


## The pieces of the world's graph that something with `rates` (combined `how`) could
## travel through: towns joined where it passes at `at_least` or more, either way. Returns
## each town's piece (the lowest town in it), or -1 for a town that's gone.
static func networks(world: WorldData, rates: Array[float], how: Combine, at_least: float) -> PackedInt32Array:
	var towns := world.towns
	var day := world.day
	var piece := PackedInt32Array()
	piece.resize(towns.culture.size())
	for t in piece.size():
		piece[t] = t if towns.culture[t] >= 0 else -1
	for t in piece.size():
		if piece[t] < 0:
			continue
		for o in world.relations.acquaintances(t):
			if o <= t or o >= piece.size() or piece[o] < 0:
				continue
			if conductance(of(world, t, o, day), rates, how) >= at_least \
					or conductance(of(world, o, t, day), rates, how) >= at_least:
				var a := _root(piece, t)
				var b := _root(piece, o)
				if a != b:
					piece[maxi(a, b)] = mini(a, b)
	for t in piece.size():
		if piece[t] >= 0:
			piece[t] = _root(piece, t)
	return piece


static func _root(piece: PackedInt32Array, t: int) -> int:
	while piece[t] != t:
		piece[t] = piece[piece[t]]
		t = piece[t]
	return t
