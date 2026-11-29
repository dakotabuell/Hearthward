class_name Parties
extends RefCounted
## Groups of people a town sends to another town's camp and back: raiders, traders, tribute
## bearers (Diplomacy decides when) and festival-goers (Faiths). Raiders arm themselves from
## their town's stock as they set out (People.arm), and bring the kit back. They walk there as on any trip (People's
## Task.GO), and wait there (Task.WORK) for the rest. Each takes a boat of their town's
## if the other camp is across the water, or if there are boats enough for all of them,
## and paddles across lakes and rivers where that's the shorter way. Once half of those still with the
## party have arrived, it does its business (Diplomacy.fight, Diplomacy.exchange or
## Diplomacy.deliver_tribute) and they all head home, raiders with what they carried off,
## and any with a sickness caught there (Diseases.met).
## A town has at most one party of each kind out at a time.

enum Kind { RAID, TRADE, TRIBUTE, FESTIVAL }
## The job a party's people have, by Kind, and what the chronicle calls them.
const JOBS: Array[int] = [Towns.Job.RAID, Towns.Job.TRADE, Towns.Job.TRIBUTE, Towns.Job.FESTIVAL]
const PEOPLE_NAMES: Array[String] = ["raiders", "traders", "tribute bearers", "festival-goers"]
## A party that hasn't arrived after this many days goes home.
const LONGEST_DAYS := 60

## One entry per party: its town, the town it's going to, its Kind, the day it set out, and
## the goods it carries (a Diplomacy.Goods and how much: a trader's wares, or tribute).
var from := PackedInt32Array()
var to := PackedInt32Array()
var kind := PackedByteArray()
var launched := PackedInt32Array()
var goods := PackedByteArray()
var amount := PackedFloat32Array()
## Its people.
var members: Array[PackedInt32Array] = []


func count() -> int:
	return from.size()


## Whether town `t` has a party of this kind out.
func is_out(t: int, party_kind: Kind) -> bool:
	for k in from.size():
		if from[k] == t and kind[k] == party_kind:
			return true
	return false


## Sends `people` of town `t` to town `o`'s camp as a party of `party_kind`, carrying
## `goods_amount` of `goods_kind`.
func launch(world: WorldData, t: int, o: int, party_kind: Kind, people: PackedInt32Array, goods_kind: int,
		goods_amount: float, day: int) -> void:
	var folk := world.people
	var boats := Towns.across_water(world, t, o) or world.towns.free_boats(t) >= people.size()
	var way := PackedInt32Array() if boats else Roads.travel_route(world, t, world.towns.home[o])
	for i in people:
		folk.follow(i, way)  # Along the roads, where that's quicker.
		folk.job[i] = JOBS[party_kind]
		folk.task[i] = People.Task.GO
		folk.target[i] = world.towns.lodging(o, party_kind == Kind.RAID)  # At an inn, if there's one.
		folk.busy[i] = 0
		folk.carried[i] = goods_amount / people.size() if party_kind == Kind.TRIBUTE else 0.0
		if party_kind == Kind.RAID:
			folk.arm(world, i, t)  # Their weapon, shield and armour, from the town's stock.
		if boats:
			folk.take_boat(world, i, t)  # (A raider who needs one leaves their weapon.)
		folk.changed.append(i)
	from.append(t)
	to.append(o)
	kind.append(party_kind)
	launched.append(day)
	goods.append(goods_kind)
	amount.append(goods_amount)
	members.append(people)


## Each day: drops the people a party has lost, follows the camp it's going to if that
## moved, and once half of it is there, does its business and sends it home. A party that
## takes too long, or whose destination is no more, goes home.
func advance(world: WorldData, day: int) -> void:
	var folk := world.people
	var towns := world.towns
	for k in range(from.size() - 1, -1, -1):
		var job := JOBS[kind[k]]
		var left := PackedInt32Array()
		var arrived := PackedInt32Array()
		for i: int in members[k]:
			if i < folk.slot_count() and folk.town[i] == from[k] and folk.job[i] == job \
					and (folk.task[i] == People.Task.GO or folk.task[i] == People.Task.WORK):
				left.append(i)
				if folk.task[i] == People.Task.WORK:
					arrived.append(i)
		members[k] = left
		var there := to[k]
		if left.is_empty():
			_remove(k)
			continue
		if towns.culture[there] < 0 or towns.culture[from[k]] < 0 or day - launched[k] > LONGEST_DAYS:
			_send_home(world, left)
			_remove(k)
			continue
		var camp := towns.lodging(there, kind[k] == Kind.RAID)
		var moved := false
		for i in left:
			if folk.target[i] != camp:
				# They moved camp (or their inn is no more): follow them.
				folk.target[i] = camp
				folk.task[i] = People.Task.GO
				moved = true
		if moved or arrived.size() * 2 < left.size():
			continue
		var t := from[k]
		match kind[k]:
			Kind.RAID:
				Diplomacy.fight(world, t, there, arrived, day)
			Kind.TRADE:
				Diplomacy.exchange(world, t, there, goods[k], amount[k], day)
			Kind.TRIBUTE:
				Diplomacy.deliver_tribute(world, t, there, amount[k], day)
				for i in left:
					folk.carried[i] = 0.0
			Kind.FESTIVAL:
				Faiths.feast(world, t, there, arrived, day)
		# Their sickness may pass to the people there, and the people's to them.
		Diseases.met(world, t, there, arrived, PEOPLE_NAMES[kind[k]], day)
		var alive := PackedInt32Array()
		for i in left:
			if folk.town[i] == t:
				alive.append(i)
		_send_home(world, alive)
		_remove(k)


## Calls off the parties of a town that is no more, and those going to it.
func drop_town(world: WorldData, t: int) -> void:
	for k in range(from.size() - 1, -1, -1):
		if from[k] == t or to[k] == t:
			var alive := PackedInt32Array()
			for i: int in members[k]:
				if i < world.people.slot_count() and world.people.town[i] >= 0 \
						and world.people.job[i] == JOBS[kind[k]]:
					alive.append(i)
			_send_home(world, alive)
			_remove(k)


## What a person on a party is about, for the HUD: "raiding Tamu", "bringing tribute to
## Ostra"; empty if they're not on one.
func describe(world: WorldData, i: int) -> String:
	for k in from.size():
		if (members[k] as PackedInt32Array).has(i):
			var there: String = world.towns.town_name[to[k]]
			match kind[k]:
				Kind.RAID:
					return "raiding " + there
				Kind.TRADE:
					return "trading with " + there
				Kind.TRIBUTE:
					return "bringing tribute to " + there
				Kind.FESTIVAL:
					return "at the festival at " + there
	return ""


func _send_home(world: WorldData, people: PackedInt32Array) -> void:
	var folk := world.people
	for i in people:
		if folk.town[i] < 0:
			continue
		folk.task[i] = People.Task.RETURN
		folk.target[i] = world.towns.home[folk.town[i]]
		folk.busy[i] = 0


func _remove(k: int) -> void:
	from.remove_at(k)
	to.remove_at(k)
	kind.remove_at(k)
	launched.remove_at(k)
	goods.remove_at(k)
	amount.remove_at(k)
	members.remove_at(k)
