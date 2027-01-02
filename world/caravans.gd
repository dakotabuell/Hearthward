class_name Caravans
extends RefCounted
## A band of traders, drovers with pack animals or carts, and guards that a prosperous town
## sends to a friendly town and back, where a poor one sends only a pair of traders
## (Diplomacy._trade). A caravan goes by its own weighing: who to go to and what to take go by
## what the town has to spare, its treasure and its trading ties (worth_of), how many go by the
## same and by the animals and carts it has to carry the load, and the way goes along the roads
## where that's quicker (Roads.travel_route), as any trip does. It walks as Parties do, camps
## where a party camps, and trades as traders do when half of it is there (Diplomacy.exchange),
## at the scale of its cargo. What it carries is taken from the town's stock as it sets out and
## is saved with it, so a caravan in flight survives a save and a load.
##
## Guards go with a caravan from the caravans ticket's second part, which weighs how many it
## needs against the danger on the way; for now a caravan goes without them.

enum Role { TRADER, DROVER, GUARD }
enum _Roll { SEND = 90 }  # Towns shares the salt 2000003 with this (see Towns._roll).

## With this chance a month, more or less with its leanings (Leanings.Choice.TRADE), a town
## sends a caravan rather than looking to trade itself (Diplomacy._trade).
const SEND_CHANCE := 1.0 / 9.0
## What a town must be worth, in days of food of spare goods, treasure and trading ties, to
## send a caravan at all, and what each of its members is worth towards its size.
const WORTH_PER_MEMBER := 100.0
const TRADED_WORTH := 50.0
## A caravan's size, and the share of a town's people it may take away with it.
const MIN_MEMBERS := 4
const MAX_MEMBERS := 16
const AWAY_SHARE := 0.25
## How many caravans a town may have out at once, by its size: one, two of a town big enough
## to be threatened, and three of a great one.
const OUT_CAP := 1
const OUT_CAP_BIG := Humans.THREATENED_SIZE
const OUT_CAP_GREAT := Humans.GREAT_TEMPLE_SIZE
## A caravan that hasn't arrived after this many days goes home.
const LONGEST_DAYS := 90
## What the chronicle and the panel call a caravan's people.
const PEOPLE_NAMES := "caravanners"

## One entry per caravan: its town, the town it's going to, and the day it set out.
var from := PackedInt32Array()
var to := PackedInt32Array()
var launched := PackedInt32Array()
## Its people and what each is on it for (a Caravan.Role), the tame animals riding with it as
## pack animals, the carts it fields, what it carries (a Diplomacy.Goods and how much, in
## parallel arrays), and the way it planned to take (empty for the direct way).
var members: Array[PackedInt32Array] = []
var roles: Array[PackedByteArray] = []
var carriers: Array[PackedInt32Array] = []
var carts := PackedInt32Array()
var cargo_goods: Array[PackedByteArray] = []
var cargo_amount: Array[PackedFloat32Array] = []
var routes: Array[PackedInt32Array] = []


func count() -> int:
	return from.size()


## Whether town `t` has a caravan out.
func count_out(t: int) -> int:
	var n := 0
	for k in from.size():
		if from[k] == t:
			n += 1
	return n


## How many caravans a town of this size may have out at once.
static func out_cap(size: int) -> int:
	return OUT_CAP_GREAT + 1 if size >= OUT_CAP_GREAT else (2 if size >= OUT_CAP_BIG else OUT_CAP)


## What town `t` is worth towards a caravan: its spare goods, its treasure, and its trading
## ties (Diplomacy.spare for the first two, Relations for the last).
static func worth_of(world: WorldData, t: int) -> float:
	var worth := world.towns.gold[t] + world.towns.silver[t]
	for g in Diplomacy.Goods.size():
		worth += Diplomacy.spare(world, t, g) * Diplomacy.WORTH[g]
	for o in world.relations.acquaintances(t):
		if world.relations.has(t, o, Relations.Reason.TRADED):
			worth += TRADED_WORTH
	return worth


## The tame animals of a town that could go with a caravan as pack animals (its cattle and
## horses), and the carts it can field (one, where it knows roads and has oxen or horses to
## pull them, see Towns.has_carts).
static func carriers_of(world: WorldData, t: int) -> Array:
	var found := []
	var wildlife := world.wildlife
	for i in wildlife.tame_animals():
		if wildlife.owner_of(i) == t and (wildlife.species[i] == Species.Kind.COW \
				or wildlife.species[i] == Species.Kind.HORSE):
			found.append(i)
	return found


## Whether town `t` sends a caravan this month, and if so it: its size by what it's worth, its
## make-up of traders and drovers as far as its animals and carts reach, its cargo of the good
## it has most worth of to spare filled to what the carriers can take, and the way along the
## roads where that's quicker. True if it sent one, so a town sends caravans in place of
## traders rather than as well as them.
static func maybe_send(world: WorldData, t: int, day: int) -> bool:
	if Towns._roll(world, 2000003 + t, day, _Roll.SEND) \
			>= SEND_CHANCE * Leanings.ready(world, t, Leanings.Choice.TRADE):
		return false
	var towns := world.towns
	var caravans := world.caravans
	if towns.culture[t] < 0 or caravans.count_out(t) >= out_cap(towns.size[t]):
		return false
	var worth := worth_of(world, t)
	if worth < WORTH_PER_MEMBER * MIN_MEMBERS:
		return false
	var offer := -1
	var most := 10.0
	for g in Diplomacy.Goods.size():
		var g_worth := Diplomacy.spare(world, t, g) * Diplomacy.WORTH[g]
		if g_worth > most:
			most = g_worth
			offer = g
	if offer < 0:
		return false
	var partner := Diplomacy.trade_partner(world, t, offer, day)
	if partner < 0:
		return false
	var beasts := carriers_of(world, t)
	var cart_count := 1 if towns.has_carts(t) else 0
	var size := clampi(int(worth / WORTH_PER_MEMBER), MIN_MEMBERS, MAX_MEMBERS)
	var away := 0
	for k in caravans.from.size():
		if caravans.from[k] == t:
			away += caravans.members[k].size()
	size = mini(size, int(towns.size[t] * AWAY_SHARE) - away)
	var drovers := clampi(beasts.size() + cart_count, 0, size / 2)
	size = maxi(size, drovers + 1)
	if size < MIN_MEMBERS:
		return false
	var people := Diplomacy._free_people(world, t, false, size)
	if people.size() < size:
		return false
	var capacity := float(size) * Diplomacy.CARRY[offer] \
			+ float(cart_count) * Diplomacy.CARRY[offer] * (Humans.CART - 1.0)
	var amount := minf(Diplomacy.spare(world, t, offer), capacity)
	if amount < 1.0:
		return false
	var boats := Towns.across_water(world, t, partner) or towns.free_boats(t) >= people.size()
	var route := PackedInt32Array() if boats else Roads.travel_route(world, t, towns.home[partner])
	var folk := world.people
	var roles_out := PackedByteArray()
	for k in people.size():
		roles_out.append(Role.DROVER if k < drovers else Role.TRADER)
		folk.follow(people[k], route)
		folk.job[people[k]] = Towns.Job.CARAVAN
		folk.task[people[k]] = People.Task.GO
		folk.target[people[k]] = towns.lodging(partner, false)
		folk.busy[people[k]] = 0
		if roles_out[k] == Role.GUARD:
			folk.arm(world, people[k], t)
		if boats:
			folk.take_boat(world, people[k], t)
		folk.changed.append(people[k])
	Diplomacy._add_goods(towns, t, offer, -amount)
	caravans.from.append(t)
	caravans.to.append(partner)
	caravans.launched.append(day)
	caravans.members.append(people)
	caravans.roles.append(roles_out)
	caravans.carriers.append(PackedInt32Array(beasts.slice(0, drovers)) if not boats else PackedInt32Array())
	caravans.carts.append(cart_count)
	caravans.cargo_goods.append(PackedByteArray([offer]))
	caravans.cargo_amount.append(PackedFloat32Array([amount]))
	caravans.routes.append(route)
	return true


## Each day: drops the people a caravan has lost, follows the camp it's going to if that moved,
## and once half of it is there, trades as traders do and sends it home. A caravan that takes
## too long, or whose town or destination is no more, goes home.
func advance(world: WorldData, day: int) -> void:
	var folk := world.people
	var towns := world.towns
	for k in range(from.size() - 1, -1, -1):
		var left := PackedInt32Array()
		var arrived := PackedInt32Array()
		for i: int in members[k]:
			if i < folk.slot_count() and folk.town[i] == from[k] and folk.job[i] == Towns.Job.CARAVAN \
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
		var camp := towns.lodging(there, false)
		var moved := false
		for i in left:
			if folk.target[i] != camp:
				folk.target[i] = camp
				folk.task[i] = People.Task.GO
				moved = true
		if moved or arrived.size() * 2 < left.size():
			continue
		for g in cargo_goods[k].size():
			Diplomacy.exchange(world, from[k], there, cargo_goods[k][g], cargo_amount[k][g], day)
		# Their sickness may pass to the people there, and the people's to them.
		Diseases.met(world, from[k], there, arrived, PEOPLE_NAMES, day)
		var alive := PackedInt32Array()
		for i in left:
			if folk.town[i] == from[k]:
				alive.append(i)
		_send_home(world, alive)
		_remove(k)


## Calls off the caravans of a town that is no more, and those going to it.
func drop_town(world: WorldData, t: int) -> void:
	for k in range(from.size() - 1, -1, -1):
		if from[k] == t or to[k] == t:
			var alive := PackedInt32Array()
			for i: int in members[k]:
				if i < world.people.slot_count() and world.people.town[i] >= 0 \
						and world.people.job[i] == Towns.Job.CARAVAN:
					alive.append(i)
			_send_home(world, alive)
			_remove(k)


## What a person on a caravan is about, for the HUD: "on a caravan to Ostra"; empty if they're
## not on one.
func describe(world: WorldData, i: int) -> String:
	for k in from.size():
		if (members[k] as PackedInt32Array).has(i):
			return "on a caravan to " + world.towns.town_name[to[k]]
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
	launched.remove_at(k)
	members.remove_at(k)
	roles.remove_at(k)
	carriers.remove_at(k)
	carts.remove_at(k)
	cargo_goods.remove_at(k)
	cargo_amount.remove_at(k)
	routes.remove_at(k)