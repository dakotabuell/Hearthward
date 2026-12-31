class_name Armies
extends RefCounted
## Armies (docs/humans-plan.md, Phase 8). A realm at war (Realms: a capital and its vassals),
## ruled by a chief, raises an army to take an enemy town, or to relieve one of its own under
## siege. Its fighting men come from its capital and its vassals' towns, each armed from
## their own town's stock (People.arm), and walk straight to posts in a ring round the
## target. Once half of them are there, the army acts:
## - against a town without walls, a battle in the field with its people: if the army wins,
##   the town falls;
## - against a walled town, a siege. The town shuts its gates (Towns.besieged: its people
##   keep inside, eating their stores) and its fighters man the walls (Towns.Job.GUARD). An
##   army that knows siege craft brings up rams, and one that knows siege engines catapults,
##   which batter the walls down a stretch at a time. Every CHECK_DAYS the army storms the
##   walls if its odds are good enough (better once they're breached), the defenders sally
##   out if theirs are, a starving town surrenders, and sickness may break out in the camp.
##   The army gives up after SIEGE_DAYS, or once it has lost too many;
## - a relief army fights the army besieging its town.
## A town that falls is plundered, and becomes a vassal of the victor's realm (a small one
## is taken in); an enemy capital that falls brings its vassals with it, and ends the war.
## Then the army goes home. A realm has one army in the field at a time.
##
## Soldiers have Towns.Job.WAR, and belong to their own towns all along: each goes home to
## their own, with their share of the plunder (its gold and silver go to the realm's capital),
## and any sickness they caught among the people of the town they took (Diseases.mingle).

enum Kind { CONQUEST, RELIEF }
enum Phase { MARCH, SIEGE }

# --- Raising -----------------------------------------------------------------------------------

## A realm raises an army only if it can field this many.
const MIN_FIGHTERS := 15
## Its capital sends this share of its grown men; each vassal its realm's levies of its own
## (Realms.levy_share), unless it resents its overlord at LEVY_AFFINITY or worse.
const CAPITAL_SHARE := 0.7
const LEVY_AFFINITY := -30.0
## How far from home an army marches (from the capital, and from each vassal that sends men).
const RANGE := 60
## It marches on a town only if its strength in the field is MARCH_RATIO times the town's
## (walls aside: a siege can starve a town out), with this chance a month (more or less with
## its leanings: Leanings.Choice.CAMPAIGN).
const MARCH_RATIO := 1.5
const CAMPAIGN_CHANCE := 0.35

# --- The march ---------------------------------------------------------------------------------

## Soldiers take posts in a ring this many steps beyond the edge of the target town
## (Towns.radius: 4 steps from the fire of a town of two rings; a relief army RELIEF_RING
## beyond its edge), and the army acts once half are there, or after MARCH_DAYS with those
## that are.
const POST_RING := 2
const RELIEF_RING := 4
const MARCH_DAYS := 90

# --- Sieges ------------------------------------------------------------------------------------

## A siege is looked at every CHECK_DAYS. The army storms the walls once its odds are
## STORM_ODDS, and the defenders sally out once theirs are SALLY_ODDS; a town whose stores
## are gone and whose ration is below SURRENDER_RATION surrenders.
const CHECK_DAYS := 5
const STORM_ODDS := 0.6
const SALLY_ODDS := 0.6
const SURRENDER_RATION := 0.5
## The chance each check that the flux breaks out in the besiegers' camp, striking SICK_SHARE
## of them.
const CAMP_SICKNESS := 0.02
const SICK_SHARE := 0.25
## An army gives up a siege after SIEGE_DAYS, or once it's down to BREAK_SHARE of those who
## set out.
const SIEGE_DAYS := 180
const BREAK_SHARE := 0.4
## After ENGINE_DAYS of a siege, an army that knows siege craft has built RAMS rams (one more
## for every SOLDIERS_PER_RAM soldiers, up to MOST_RAMS), set just outside the walls; one that
## knows siege engines, CATAPULTS catapults, set back among its posts. At each check each
## one breaks down a stretch of the walls with this chance (against a palisade, and stone).
const ENGINE_DAYS := 10
const SOLDIERS_PER_RAM := 25
const MOST_RAMS := 3
const CATAPULTS := 2
const RAM_BREACH: Array[float] = [0.0, 0.3, 0.15]
const CATAPULT_BREACH: Array[float] = [0.0, 0.5, 0.3]
## A besieged town's fighters man its walls: this many to each stretch of wall.
const GUARDS_PER_WALL := 2

# --- Battles -----------------------------------------------------------------------------------

## How deadly each kind of fight is, against a raid's (Diplomacy.KILL): battles in the
## field, and storming walls.
const BATTLE_KILL := 1.0
const STORM_KILL := 1.4

# --- Conquest ----------------------------------------------------------------------------------

## A town taken by an army won't rise against its new overlord for this many years.
const CONQUERED_YEARS := 10

enum _Roll { CAMPAIGN = 80, BATTLE, FALL, SICKNESS }

## One entry per army: the realm's capital that raised it, the town it marches on (for a
## relief army, the town it relieves), its Kind and Phase, the day it set out, the day its
## siege began, how many set out, and for a relief army the capital of the realm besieging
## the town (else -1).
var realm := PackedInt32Array()
var target := PackedInt32Array()
var kind := PackedByteArray()
var phase := PackedByteArray()
var raised := PackedInt32Array()
var siege_since := PackedInt32Array()
var mustered := PackedInt32Array()
var foe := PackedInt32Array()
## Its soldiers, and the tiles its siege engines stand on (a RAM or CATAPULT each).
var members: Array[PackedInt32Array] = []
var engines: Array[PackedInt32Array] = []

# Not saved: each army's number, to go round them all once a day while battles end some.
var _ids := PackedInt32Array()
var _next_id := 0


func count() -> int:
	return realm.size()


## Whether realm `t` has an army in the field.
func has_army(t: int) -> bool:
	return realm.has(t)


## The army besieging town `t`, or -1.
func besieging(t: int) -> int:
	for k in realm.size():
		if target[k] == t and phase[k] == Phase.SIEGE and kind[k] == Kind.CONQUEST:
			return k
	return -1


## Marks the towns under siege (Towns.besieged). Call it once a world is made or loaded.
func prepare(world: WorldData) -> void:
	var towns := world.towns
	engines.resize(realm.size())  # Saves from before siege engines have none.
	_ids.clear()
	for k in realm.size():
		_ids.append(_next_id)
		_next_id += 1
	towns.besieged.fill(0)
	for k in realm.size():
		if phase[k] == Phase.SIEGE and target[k] < towns.culture.size():
			towns.besieged[target[k]] = 1


# --- Raising -----------------------------------------------------------------------------------

## A realm's month at war (Diplomacy calls it for each town): a capital ruled by a chief,
## at war and with no army out, may raise one, to relieve a town of its own under siege, or
## else to take an enemy town. Returns whether it has an army in the field.
static func campaign(world: WorldData, t: int, day: int) -> bool:
	var towns := world.towns
	var armies := world.armies
	if armies.has_army(t):
		return true
	if towns.overlord[t] >= 0 or towns.at_war[t] == 0 or towns.besieged[t] \
			or Leaders.rule(towns, t) != Leaders.Rule.CHIEF:
		return false
	if Towns._roll(world, 1000003 + t, day, _Roll.CAMPAIGN) >= CAMPAIGN_CHANCE * Leanings.ready(world, t,
			Leanings.Choice.CAMPAIGN):
		return false
	var realm_towns := Realms.towns_of(world, t)
	# A town of its own under siege comes first.
	for r in realm_towns:
		var siege := armies.besieging(r) if towns.besieged[r] else -1
		if siege >= 0 and world.relations.at_war(t, armies.realm[siege]):
			return _raise(world, t, r, Kind.RELIEF, armies.realm[siege], day)
	var best := _best_target(world, t, realm_towns)
	return best >= 0 and _raise(world, t, best, Kind.CONQUEST, -1, day)


## The enemy town its army has the best chance of taking, within RANGE and on the same land:
## a town of a realm whose capital is at war with `t`, or a vassal at war with `t` on its own;
## by odds, food and nearness, an enemy capital counting double. -1 if none is worth
## marching on.
static func _best_target(world: WorldData, t: int, realm_towns: PackedInt32Array) -> int:
	var towns := world.towns
	var ours := _field_strength(world, realm_towns)
	var seen := {}
	var best := -1
	var best_score := 0.0
	for enemy in world.relations.enemies(t):
		var enemy_capital := Realms.capital(towns, enemy)
		if seen.has(enemy) or towns.culture[enemy] < 0:
			continue
		seen[enemy] = true
		# A capital's whole realm; or a vassal at war on its own, alone.
		var candidates := Realms.towns_of(world, enemy) if enemy_capital == enemy else PackedInt32Array([enemy])
		for o in candidates:
			var distance := PathFinder.distance(world, towns.home[t], towns.home[o])
			if distance > RANGE or Towns.across_water(world, t, o) or world.armies.besieging(o) >= 0:
				continue
			var theirs := Diplomacy.strength(world, o) * Diplomacy.AT_HOME
			if ours < MARCH_RATIO * theirs:
				continue
			var odds := ours * ours / maxf(ours * ours + theirs * theirs, 0.001)
			var score := odds * (1.0 + towns.food[o] / maxf(30.0 * towns.size[t], 1.0)) \
					* (2.0 if o == enemy_capital else 1.0) / (1.0 + distance / 20.0)
			if score > best_score:
				best_score = score
				best = o
	return best


## About how strong in the field an army of these towns would be: CAPITAL_SHARE of the
## capital's men and the realm's levies (Realms.levy_share) of each vassal's, armed and fed
## as their towns are.
static func _field_strength(world: WorldData, realm_towns: PackedInt32Array) -> float:
	var towns := world.towns
	var total := 0.0
	var levy := Realms.levy_share(world, realm_towns[0])
	for k in realm_towns.size():
		var r := realm_towns[k]
		total += towns.men[r] * (CAPITAL_SHARE if k == 0 else levy) * Diplomacy._arms(towns, r)
	return total * Leaders.leads(world, realm_towns[0])


## Musters an army of realm `t` against (or, for RELIEF, to the aid of) town `o`, and
## sends it off. Returns whether it raised one: not if too few could go.
static func _raise(world: WorldData, t: int, o: int, army_kind: Kind, besieger: int, day: int) -> bool:
	var towns := world.towns
	var relations := world.relations
	var soldiers := PackedInt32Array()
	var from := 0
	var realm_towns := Realms.towns_of(world, t)
	var levy := Realms.levy_share(world, t)
	for k in realm_towns.size():
		var r := realm_towns[k]
		if r == o or towns.besieged[r] or Towns.across_water(world, r, o) \
				or PathFinder.distance(world, towns.home[r], towns.home[o]) > RANGE:
			continue
		if k > 0 and relations.affinity(world, r, t, day) <= LEVY_AFFINITY:
			continue  # It won't send men for an overlord it hates.
		var men := Diplomacy._free_people(world, r, true, ceili(towns.men[r] * (CAPITAL_SHARE if k == 0 else levy)))
		if not men.is_empty():
			soldiers.append_array(men)
			from += 1
	if soldiers.size() < MIN_FIGHTERS:
		return false
	world.armies.launch(world, t, o, army_kind, besieger, soldiers, day)
	var raised_from := "" if from <= 1 else ", raised from %d towns" % from
	if army_kind == Kind.RELIEF:
		world.chronicle.add(day, Chronicle.Kind.ARMY, "%s marched to relieve %s, besieged by %s, with an army of %d%s." % [
				_capitalized(Realms.realm_name(world, t)), towns.town_name[o], towns.town_name[besieger], soldiers.size(),
				raised_from], t)
	else:
		world.chronicle.add(day, Chronicle.Kind.ARMY, "%s marched on %s with an army of %d%s." % [
				_capitalized(Realms.realm_name(world, t)), towns.town_name[o], soldiers.size(), raised_from], t)
	return true


## Sends `soldiers` off as an army of realm `t` against town `o` (see _raise).
@warning_ignore("integer_division")
func launch(world: WorldData, t: int, o: int, army_kind: Kind, besieger: int, soldiers: PackedInt32Array,
		day: int) -> void:
	var people := world.people
	realm.append(t)
	target.append(o)
	kind.append(army_kind)
	phase.append(Phase.MARCH)
	raised.append(day)
	siege_since.append(-1)
	mustered.append(soldiers.size())
	foe.append(besieger)
	members.append(soldiers)
	engines.append(PackedInt32Array())
	_ids.append(_next_id)
	_next_id += 1
	var posts := _posts(world, o, world.towns.radius[o] + (RELIEF_RING if army_kind == Kind.RELIEF else POST_RING))
	# Along the roads to the edge of the town, where that's quicker.
	var approach := Roads._edge_toward(world, o, world.towns.home[t])
	var way := Roads.travel_route(world, t, approach) if approach >= 0 else PackedInt32Array()
	for n in soldiers.size():
		var i := soldiers[n]
		people.job[i] = Towns.Job.WAR
		people.task[i] = People.Task.GO
		people.target[i] = posts[(n * posts.size()) / soldiers.size()] if posts.size() >= soldiers.size() \
				else posts[n % posts.size()]
		people.busy[i] = 0
		people.carried[i] = 0.0
		people.arm(world, i, people.town[i])  # Their weapon, shield and armour, from their own town.
		people.follow(i, way)
		people.changed.append(i)


## The tiles round a town's camp, `reach` steps from its fire, where soldiers can stand: in
## order round the ring. Its fire, if there are none.
static func _posts(world: WorldData, o: int, reach: int) -> PackedInt32Array:
	var home := world.towns.home[o]
	var posts := PackedInt32Array()
	for i in Towns._tiles_within(world, home, reach):
		var ground := world.terrain[i]
		if PathFinder.distance(world, home, i) == reach and Humans.can_walk(ground) \
				and ground != WorldData.Terrain.SHALLOW_WATER and WorldData.SOLID[world.structure[i]] == 0:
			posts.append(i)  # (Not in a barn or a pen out in the town's yards.)
	if posts.is_empty():
		posts.append(home)
	return posts


# --- Each day ----------------------------------------------------------------------------------

## Each day: drops the soldiers an army has lost, sends home those whose war is over, and
## has those that have arrived act (see the class description).
func advance(world: WorldData, day: int) -> void:
	var people := world.people
	var towns := world.towns
	for id in _ids.duplicate():
		var k := _ids.find(id)
		if k < 0:
			continue  # Ended today in another army's battle.
		var left := PackedInt32Array()
		var arrived := 0
		for i: int in members[k]:
			if i < people.slot_count() and people.town[i] >= 0 and people.job[i] == Towns.Job.WAR \
					and (people.task[i] == People.Task.GO or people.task[i] == People.Task.WORK):
				left.append(i)
				if people.task[i] == People.Task.WORK:
					arrived += 1
		members[k] = left
		var t := realm[k]
		var o := target[k]
		if left.is_empty():
			_remove(world, k)
			continue
		if towns.culture[t] < 0 or towns.culture[o] < 0 or not _still_at_war(world, k):
			disband(world, k)
			continue
		if phase[k] == Phase.SIEGE:
			if (day - siege_since[k]) % CHECK_DAYS == 0:
				_siege(world, k, day)
			continue
		# On the march: following the target's camp if it moved.
		var reach := towns.radius[o] + (RELIEF_RING if kind[k] == Kind.RELIEF else POST_RING)
		var posts := _posts(world, o, reach)
		var moved := false
		for n in left.size():
			var i := left[n]
			if PathFinder.distance(world, people.target[i], towns.home[o]) > towns.radius[o] + RELIEF_RING:
				people.target[i] = posts[n % posts.size()]
				people.task[i] = People.Task.GO
				moved = true
		if moved or (arrived * 2 < left.size() and day - raised[k] < MARCH_DAYS):
			continue
		if arrived == 0:
			disband(world, k)  # Lost on the way.
			continue
		_arrive(world, k, day)


## Whether army `k`'s war goes on: its realm is still at war with the target's (for a
## relief army, with the realm besieging the town, which is still under siege).
func _still_at_war(world: WorldData, k: int) -> bool:
	var towns := world.towns
	var t := realm[k]
	var o := target[k]
	if kind[k] == Kind.RELIEF:
		return foe[k] >= 0 and towns.culture[foe[k]] >= 0 and world.relations.at_war(t, foe[k]) and towns.besieged[o] \
				and Realms.capital(towns, o) == t
	return towns.overlord[o] != t and (world.relations.at_war(t, Realms.capital(towns, o))
			or world.relations.at_war(t, o))


## Army `k` has arrived: it relieves its town, lays siege to a walled one, or fights an
## unwalled one's people in the field.
func _arrive(world: WorldData, k: int, day: int) -> void:
	var towns := world.towns
	var t := realm[k]
	var o := target[k]
	if kind[k] == Kind.RELIEF:
		var siege := besieging(o)
		if siege < 0:
			disband(world, k)  # The siege is over.
			return
		_relieve(world, k, siege, day)
		return
	var level := towns.wall_level(o)
	if level != Walls.Level.NONE:
		phase[k] = Phase.SIEGE
		siege_since[k] = day
		towns.besieged[o] = 1
		world.people.send_to_camp(world, o)  # Inside the walls.
		_man_walls(world, o)
		world.chronicle.add(day, Chronicle.Kind.SIEGE, "The army of %s, %d strong, laid siege to %s, behind its %s." % [
				towns.town_name[t], members[k].size(), towns.town_name[o], "palisade" if level == Walls.Level.PALISADE
				else "stone walls"], o)
		return
	var result := _clash_with_town(world, k, 1.0, BATTLE_KILL, day)
	var losses := _losses_text(world, o, result.y, result.z)
	if result.x:
		_take(world, k, "The army of %s beat %s in battle and took the town.%s" % [towns.town_name[t],
				towns.town_name[o], losses], day)
	else:
		world.chronicle.add(day, Chronicle.Kind.BATTLE, "%s beat off the army of %s.%s" % [towns.town_name[o],
				towns.town_name[t], losses], o)
		Leaders.fought(world, t, false)
		Leaders.fought(world, o, true)
		disband(world, k)


## A siege's check (every CHECK_DAYS): a storm, a sally, a surrender, sickness in the camp,
## or the army giving up.
func _siege(world: WorldData, k: int, day: int) -> void:
	var towns := world.towns
	var t := realm[k]
	var o := target[k]
	if towns.wall_level(o) != Walls.Level.NONE:
		if engines[k].is_empty() and day - siege_since[k] >= ENGINE_DAYS:
			_build_engines(world, k, day)
		_batter(world, k, day)
	var attack := _army_strength(world, members[k], t)
	var walls := Walls.defence(world, o, t) if towns.wall_level(o) != Walls.Level.NONE else 1.0
	var defence := _town_strength(world, o) * Diplomacy.AT_HOME
	if _odds(attack, defence * walls) >= STORM_ODDS:
		var result := _clash_with_town(world, k, walls, STORM_KILL, day)
		var losses := _losses_text(world, o, result.y, result.z)
		if result.x:
			Walls.breach(world, o, Walls.STORM_BREACH, day)
			towns._count_buildings(world, o)
			_take(world, k, "The army of %s stormed the walls of %s and took the town.%s" % [towns.town_name[t],
					towns.town_name[o], losses], day)
		else:
			world.chronicle.add(day, Chronicle.Kind.SIEGE, "%s threw back the army of %s from its walls.%s" % [
					towns.town_name[o], towns.town_name[t], losses], o)
			_give_up_if_broken(world, k, day)
		return
	if _odds(defence, attack) >= SALLY_ODDS:
		var result := _clash_with_town(world, k, 1.0, BATTLE_KILL, day, true)
		var losses := _losses_text(world, o, result.y, result.z)
		if result.x:
			world.chronicle.add(day, Chronicle.Kind.SIEGE, "%s sallied out against the army of %s, and was beaten back.%s" % [
					towns.town_name[o], towns.town_name[t], losses], o)
			_give_up_if_broken(world, k, day)
		else:
			world.chronicle.add(day, Chronicle.Kind.SIEGE, "%s sallied out and beat the army of %s besieging it.%s" % [
					towns.town_name[o], towns.town_name[t], losses], o)
			disband(world, k)
		return
	if towns.food[o] < towns.size[o] and towns.ration[o] < SURRENDER_RATION:
		Realms.fought(world, t, true)
		Realms.fought(world, o, false)
		_take(world, k, "%s, starving, surrendered to the army of %s." % [towns.town_name[o], towns.town_name[t]], day)
		return
	if Towns._roll(world, 1000003 + t, day, _Roll.SICKNESS) < CAMP_SICKNESS:
		_camp_sickness(world, k, day)
	if day - siege_since[k] >= SIEGE_DAYS:
		world.chronicle.add(day, Chronicle.Kind.SIEGE, "The army of %s gave up its siege of %s." % [towns.town_name[t],
				towns.town_name[o]], o)
		Realms.fought(world, t, false)
		Realms.fought(world, o, true)
		disband(world, k)
		return
	_give_up_if_broken(world, k, day)


## A besieged town's fighters man its walls: its grown men, up to GUARDS_PER_WALL to each
## stretch of wall standing, half of them at its gates, armed from its stock. They go home
## once the siege is over (People).
@warning_ignore("integer_division")
static func _man_walls(world: WorldData, o: int) -> void:
	var people := world.people
	var posts := Walls.posts(world, o)
	if posts.is_empty():
		return
	var gates := PackedInt32Array()
	for i in posts:
		if world.roads[i] & Roads.GATE:
			gates.append(i)
	var n := 0
	for i in people.members(o):
		if n >= posts.size() * GUARDS_PER_WALL:
			break
		if not people.is_man(i, world.day) or people.sick[i] != 0 or Towns.is_party_job(people.job[i]) \
				or people.task[i] == People.Task.ABOARD or world.towns.is_dignitary(o, i):
			continue
		people.arm(world, i, o)  # Putting down whatever they had.
		people.job[i] = Towns.Job.GUARD
		people.task[i] = People.Task.GO
		# Half of them hold the gates.
		people.target[i] = gates[(n / 2) % gates.size()] if not gates.is_empty() and n % 2 == 0 \
				else posts[n % posts.size()]
		people.busy[i] = 0
		people.carried[i] = 0.0
		people.changed.append(i)
		n += 1


## Siege engines for army `k`, by what its realm knows: catapults, set back among its posts,
## or rams, just outside the walls. On open ground, spread round the town; none if there's
## none free.
@warning_ignore("integer_division")
func _build_engines(world: WorldData, k: int, day: int) -> void:
	var towns := world.towns
	var t := realm[k]
	var o := target[k]
	var kind := WorldData.Structure.NONE
	var count := 0
	if towns.knows(t, Knowledge.Tech.SIEGE_ENGINES):
		kind = WorldData.Structure.CATAPULT
		count = CATAPULTS
	elif towns.knows(t, Knowledge.Tech.SIEGECRAFT):
		kind = WorldData.Structure.RAM
		count = mini(1 + members[k].size() / SOLDIERS_PER_RAM, MOST_RAMS)
	if count == 0:
		return
	var home := towns.home[o]
	var edge := towns.radius[o]
	var placed := PackedInt32Array()
	if kind == WorldData.Structure.RAM:
		# The first makes for a gate, if the walls have one: on open ground just outside it.
		for gate in Walls.stretches(world, o):
			if not world.roads[gate] & Roads.GATE:
				break
			for next in world.neighbours(gate):
				if PathFinder.distance(world, home, next) == edge + 1 and world.structure[next] == WorldData.Structure.NONE \
						and Walls._is_land(world, next) and Plants.IS_TREE[world.vegetation[next]] == 0:
					placed.append(next)
					break
			if not placed.is_empty():
				break
	for reach: int in ([edge + POST_RING + 1, edge + POST_RING + 2] if kind == WorldData.Structure.CATAPULT
			else [edge + 1, edge + 2, edge + POST_RING]):
		var ring := PackedInt32Array()
		for i in Towns._tiles_within(world, home, reach):
			if PathFinder.distance(world, home, i) == reach and Towns._open(world, i) \
					and world.structure[i] == WorldData.Structure.NONE:
				ring.append(i)
		# Spread round the town: every so many tiles of the ring.
		var step := maxi(ring.size() / count, 1)
		var n := 0
		while n < ring.size() and placed.size() < count:
			if not placed.has(ring[n]):
				placed.append(ring[n])
			n += step
		if placed.size() >= count:
			break
	for i in placed:
		world.structure[i] = kind
		world.changed_tiles.append(i)
	engines[k] = placed
	if not placed.is_empty():
		world.chronicle.add(day, Chronicle.Kind.SIEGE, ("The army of %s set up catapults before the walls of %s."
				if kind == WorldData.Structure.CATAPULT else "The army of %s brought up rams against the walls of %s.") % [
				towns.town_name[t], towns.town_name[o]], o)


## Army `k`'s siege engines batter the walls: each may break down a stretch of them, and a
## ram beside a gate breaks the gate. Once the walls are breached or a gate broken, the
## chronicle says so.
func _batter(world: WorldData, k: int, day: int) -> void:
	var towns := world.towns
	var o := target[k]
	var level := towns.wall_level(o)
	var broke := false
	for n in engines[k].size():
		var i: int = engines[k][n]
		var ram := world.structure[i] == WorldData.Structure.RAM
		var chance := (RAM_BREACH if ram else CATAPULT_BREACH)[level]
		if Towns._roll(world, 1000003 + i, day, _Roll.SICKNESS + 1 + n) < chance:
			var gate := -1
			if ram:
				for next in world.neighbours(i):
					if world.roads[next] & Roads.GATE:
						gate = next
			broke = Walls.breach_one(world, o, day, n, gate) or broke
	if broke:
		towns._count_buildings(world, o)
		if towns.wall_level(o) == Walls.Level.NONE:
			var through_gate := false
			for gate in Walls.stretches(world, o):
				through_gate = through_gate or world.roads[gate] & Roads.BROKEN != 0
			world.chronicle.add(day, Chronicle.Kind.SIEGE, ("The army of %s broke down the gate of %s." if through_gate
					else "The army of %s broke through the walls of %s.") % [towns.town_name[realm[k]],
					towns.town_name[o]], o)


## An army besieging a town gives up once it's down to BREAK_SHARE of those who set out.
func _give_up_if_broken(world: WorldData, k: int, day: int) -> void:
	if k < realm.size() and members[k].size() < BREAK_SHARE * mustered[k]:
		world.chronicle.add(day, Chronicle.Kind.SIEGE, "The army of %s, too few to go on, gave up its siege of %s." % [
				world.towns.town_name[realm[k]], world.towns.town_name[target[k]]], target[k])
		Realms.fought(world, realm[k], false)
		Realms.fought(world, target[k], true)
		disband(world, k)


## The flux breaks out in an army's camp: SICK_SHARE of its soldiers fall sick.
func _camp_sickness(world: WorldData, k: int, day: int) -> void:
	var people := world.people
	var fell := 0
	var soldiers: PackedInt32Array = members[k]
	var n := ceili(soldiers.size() * SICK_SHARE)
	for m in soldiers.size():
		if fell >= n:
			break
		var i := soldiers[(m * 3) % soldiers.size()] if soldiers.size() % 3 != 0 else soldiers[m]
		if Diseases.infect(world, i, people.town[i], Diseases.Kind.FLUX, day):
			fell += 1
	if fell > 0:
		world.chronicle.add(day, Chronicle.Kind.SICKNESS, "The flux broke out in the army of %s besieging %s." % [
				world.towns.town_name[realm[k]], world.towns.town_name[target[k]]], target[k])


## Relief army `k` falls on army `siege`, besieging its town.
func _relieve(world: WorldData, k: int, siege: int, day: int) -> void:
	var towns := world.towns
	var t := realm[k]
	var besieger := realm[siege]
	var o := target[k]
	var relief: PackedInt32Array = members[k]
	var besiegers: PackedInt32Array = members[siege]
	var attack := _army_strength(world, relief, t)
	var defence := _army_strength(world, besiegers, besieger)
	var won := Towns._roll(world, 1000003 + t * 977 + besieger, day, _Roll.BATTLE) < _odds(attack, defence)
	var lost := _casualties(world, relief, attack, defence, not won, BATTLE_KILL, day, Diplomacy._crit_of(world, besiegers))
	var their_lost := _casualties(world, besiegers, defence, attack, won, BATTLE_KILL, day, Diplomacy._crit_of(world, relief))
	world.relations.count_losses(t, besieger, lost, day)
	world.relations.count_losses(besieger, t, their_lost, day)
	var losses := " %d of the relief and %d of the besiegers were killed." % [lost, their_lost]
	if won:
		world.chronicle.add(day, Chronicle.Kind.BATTLE, "The army of %s relieved %s, routing the army of %s.%s" % [
				towns.town_name[t], towns.town_name[o], towns.town_name[besieger], losses], o)
		Leaders.fought(world, t, true)
		Leaders.fought(world, besieger, false)
		Realms.fought(world, t, true)
		Realms.fought(world, besieger, false)
		# Both go home: the besiegers first, as the higher index of the two may be either.
		var first := maxi(k, siege)
		disband(world, first)
		disband(world, mini(k, siege))
	else:
		world.chronicle.add(day, Chronicle.Kind.BATTLE, "The army of %s, besieging %s, beat off the army of %s come to relieve it.%s" % [
				towns.town_name[besieger], towns.town_name[o], towns.town_name[t], losses], o)
		Leaders.fought(world, t, false)
		Leaders.fought(world, besieger, true)
		Realms.fought(world, t, false)
		Realms.fought(world, besieger, true)
		disband(world, k)


# --- Fighting ----------------------------------------------------------------------------------

## A fight between army `k` and the people of the town it's attacking: the town's grown-ups
## at camp, fighting with its stock of arms, `walls` times as strong; or, if `sally`, its men
## and women coming out to fight in the field (the same, but the town attacks). Returns
## Vector3i(whether the army won, soldiers killed, townspeople killed).
func _clash_with_town(world: WorldData, k: int, walls: float, deadliness: float, day: int, sally := false) -> Vector3i:
	var towns := world.towns
	var people := world.people
	var relations := world.relations
	var t := realm[k]
	var o := target[k]
	var soldiers: PackedInt32Array = members[k]
	var defenders := PackedInt32Array()
	var defence := 0.0
	for i in people.near(world, towns.home[o], towns.radius[o] + 1):
		if people.town[i] == o and not people.is_child(i, day) and people.sick[i] == 0:
			defenders.append(i)
			defence += 1.0 if people.male[i] and not people.is_elder(i, day) else Diplomacy.DEFENDER_SHARE
	defence *= Diplomacy._arms(towns, o) * Diplomacy.AT_HOME * Leaders.leads(world, o) * walls
	var attack := _army_strength(world, soldiers, t)
	var roll := Towns._roll(world, 1000003 + t * 977 + o, day, _Roll.BATTLE)
	# In a sally the town attacks, and wins with its odds; otherwise the army does.
	var army_won := roll >= _odds(defence, attack) if sally else roll < _odds(attack, defence)
	var soldiers_crit := Diplomacy._crit_of(world, soldiers)
	var soldiers_lost := _casualties(world, soldiers, attack, defence, not army_won, deadliness, day,
			Diplomacy._town_crit(towns, o))
	var guard := Diplomacy._struck(Diplomacy._town_guard(towns, o), soldiers_crit)
	var townsfolk_lost := 0
	if defence > 0.0:
		for i in defenders:
			if Towns._roll(world, i, day, _Roll.FALL) < Diplomacy.KILL * deadliness * attack / (attack + defence) \
					* (Diplomacy.LOSERS if army_won else Diplomacy.WINNERS) * guard:
				people.remove(world, i, People.Death.KILLED)
				townsfolk_lost += 1
	Leaders.fought(world, t, army_won)
	Leaders.fought(world, o, not army_won)
	Realms.fought(world, t, army_won)
	Realms.fought(world, o, not army_won)
	if townsfolk_lost > 0:
		relations.adjust(o, t, Relations.Reason.KILLED, Diplomacy.KILLED * townsfolk_lost, Diplomacy.MOST_KILLED, 0.0, day)
	if soldiers_lost > 0:
		relations.adjust(t, o, Relations.Reason.KILLED, Diplomacy.KILLED * soldiers_lost, Diplomacy.MOST_KILLED, 0.0, day)
	var enemy := Realms.capital(towns, o)
	relations.count_losses(t, enemy, soldiers_lost, day)
	relations.count_losses(enemy, t, townsfolk_lost, day)
	return Vector3i(1 if army_won else 0, soldiers_lost, townsfolk_lost)


## How strong a band of soldiers fights: each with their own kit, fed as their town is, the
## sick not at all, led by realm `t`'s ruler.
static func _army_strength(world: WorldData, soldiers: PackedInt32Array, t: int) -> float:
	var people := world.people
	var towns := world.towns
	var total := 0.0
	for i in soldiers:
		if people.sick[i] == 0 and people.task[i] == People.Task.WORK:
			total += Diplomacy._fighter(world, i) * Diplomacy._fed(towns, people.town[i])
	return total * Leaders.leads(world, t)


## How strong a town's people fight: its strength (Diplomacy.strength), led by its ruler.
static func _town_strength(world: WorldData, t: int) -> float:
	return Diplomacy.strength(world, t) * Leaders.leads(world, t)


## The chance the side with `ours` beats the side with `theirs`.
static func _odds(ours: float, theirs: float) -> float:
	return ours * ours / maxf(ours * ours + theirs * theirs, 0.001)


## Soldiers killed in a fight their side (`ours` strong) fought against `theirs`, the losers
## dying more; each with the chance Diplomacy's fights give, cut by their shield and armour
## but for the enemy's critical blows (`crit` of them: Diplomacy._struck). Returns how many
## died.
static func _casualties(world: WorldData, soldiers: PackedInt32Array, ours: float, theirs: float, lost: bool,
		deadliness: float, day: int, crit: float) -> int:
	var people := world.people
	if theirs <= 0.0:
		return 0
	var dead := 0
	var chance := Diplomacy.KILL * deadliness * theirs / (ours + theirs) * (Diplomacy.LOSERS if lost else Diplomacy.WINNERS)
	for i in soldiers:
		if people.town[i] >= 0 and people.task[i] == People.Task.WORK \
				and Towns._roll(world, i, day, _Roll.FALL) < chance * Diplomacy._struck(Diplomacy._guard(world, i), crit):
			people.remove(world, i, People.Death.KILLED)
			dead += 1
	return dead


## " 12 of Tamu and 5 soldiers were killed.", or empty.
static func _losses_text(world: WorldData, o: int, soldiers: int, townsfolk: int) -> String:
	var dead := PackedStringArray()
	if townsfolk > 0:
		dead.append("%d of %s" % [townsfolk, world.towns.town_name[o]])
	if soldiers > 0:
		dead.append("%d %s" % [soldiers, "soldier" if soldiers == 1 else "soldiers"])
	if dead.is_empty():
		return ""
	return " %s %s killed." % [Towns._list(dead), "was" if soldiers + townsfolk == 1 else "were"]


# --- A town falls ------------------------------------------------------------------------------

## Army `k` takes its target: the soldiers carry off food and burn a building, and the town
## (if it's small, its people are taken in) becomes a vassal of the army's realm. If it was
## its realm's capital, its vassals come too, and the war ends. Then the army goes home.
func _take(world: WorldData, k: int, how: String, day: int) -> void:
	var towns := world.towns
	var people := world.people
	var t := realm[k]
	var o := target[k]
	var soldiers: PackedInt32Array = members[k]
	_lift_siege(world, k)
	if Realms.takes_throne(world, t, o, how, day):
		disband(world, k)
		return  # A war for the throne won: the realm passes to the claimant.
	Realms.claimant_taken(world, o, t, day)
	Leanings.feel(world, t, Leanings.Felt.WON)
	var plunder := minf(towns.food[o] * Diplomacy.PLUNDER, soldiers.size() * Humans.LOAD)
	towns.food[o] -= plunder
	for i in soldiers:
		people.carried[i] = plunder / soldiers.size()
	var loot := Towns.treasure_text(towns.take_treasure(o, t, Diplomacy.PLUNDER))  # Its gold and silver, for the realm.
	towns.damage_camp(world, o, day)
	Bridges.broken_by_army(world, o, day)  # Its army breaks the bridges near the town, to slow its enemy.
	# Among its people, soldiers may catch their sickness and carry it home, or bring theirs.
	Diseases.mingle(world, o, soldiers, "the army of " + towns.town_name[t], day)
	var capital := Realms.capital(towns, o)
	if capital == o and towns.realm_id[o] >= 0:
		# A realm's capital: the realm falls.
		Annals.tell(world, day, Chronicle.Kind.CONQUEST, how, o)
		world.history.fall(world, o, day, "was conquered by " + Realms.realm_name(world, Realms.capital(towns, t)))
	else:
		world.chronicle.add(day, Chronicle.Kind.CONQUEST, how, o)
	if not loot.is_empty():
		world.chronicle.add(day, Chronicle.Kind.CONQUEST, "The army of %s carried off %s from %s." % [towns.town_name[t],
				loot, towns.town_name[o]], o)
	var vassals := PackedInt32Array()
	if capital == o:
		vassals = Realms.towns_of(world, o).slice(1)
	disband(world, k)
	if towns.size[o] < Diplomacy.ABSORB_SIZE:
		Diplomacy.absorb(world, o, t, day)
	else:
		Diplomacy._become_vassal(world, o, t, day, "%s now pays tribute to %s." % [towns.town_name[o],
				Realms.realm_name(world, t)])
		world.relations.truces[Relations.key(o, t)] = day + CONQUERED_YEARS * WorldData.DAYS_PER_YEAR
	if vassals.is_empty():
		return
	for v in vassals:
		if towns.culture[v] >= 0 and v != t:
			Diplomacy._become_vassal(world, v, t, day, "")
	Annals.tell(world, day, Chronicle.Kind.CONQUEST, "The towns that paid tribute to %s now pay it to %s." % [
			towns.town_name[o], towns.town_name[t]], t)


# --- Ending ------------------------------------------------------------------------------------

## Army `k` goes home: each soldier to their own town, and the town it besieged opens its
## gates.
func disband(world: WorldData, k: int) -> void:
	var people := world.people
	for i: int in members[k]:
		if people.town[i] < 0:
			continue
		people.task[i] = People.Task.RETURN
		people.target[i] = world.towns.home[people.town[i]]
		people.busy[i] = 0
	_remove(world, k)


## Calls off the armies of a town that is no more, and those marching on it.
func drop_town(world: WorldData, t: int) -> void:
	for k in range(realm.size() - 1, -1, -1):
		if realm[k] == t or target[k] == t or foe[k] == t:
			disband(world, k)


## What a soldier is about, for the HUD: "marching on Tamu with the army of Ostra",
## "besieging Tamu"; empty if they're in no army.
func describe(world: WorldData, i: int) -> String:
	for k in realm.size():
		if (members[k] as PackedInt32Array).has(i):
			var there: String = world.towns.town_name[target[k]]
			var army: String = world.towns.town_name[realm[k]]
			if kind[k] == Kind.RELIEF:
				return "marching to relieve %s with the army of %s" % [there, army]
			if phase[k] == Phase.SIEGE:
				return "besieging %s with the army of %s" % [there, army]
			if world.people.task[i] == People.Task.WORK:
				return "drawn up before %s with the army of %s" % [there, army]
			return "marching on %s with the army of %s" % [there, army]
	return ""


## For the town panel: "Its army (54) is besieging Tamu", "Besieged by the army of Kesh (64)
## for 35 days", or empty.
func town_text(world: WorldData, t: int) -> String:
	var towns := world.towns
	var lines := PackedStringArray()
	for k in realm.size():
		var size := (members[k] as PackedInt32Array).size()
		if realm[k] == t:
			var doing := "is marching to relieve" if kind[k] == Kind.RELIEF \
					else ("is besieging" if phase[k] == Phase.SIEGE else "is marching on")
			lines.append("Its army (%d) %s %s" % [size, doing, towns.town_name[target[k]]])
		elif target[k] == t and kind[k] == Kind.CONQUEST:
			if phase[k] == Phase.SIEGE:
				lines.append("Besieged by the army of %s (%d) for %d days" % [towns.town_name[realm[k]], size,
						world.day - siege_since[k]])
			else:
				lines.append("The army of %s (%d) is marching on it" % [towns.town_name[realm[k]], size])
	return "\n".join(lines)


## Army `k` lifts its siege, if it's laying one: its target opens its gates, unless another
## army besieges it too.
func _lift_siege(world: WorldData, k: int) -> void:
	var o := target[k]
	if phase[k] != Phase.SIEGE or kind[k] != Kind.CONQUEST or o >= world.towns.besieged.size():
		return
	for j in realm.size():
		if j != k and target[j] == o and phase[j] == Phase.SIEGE and kind[j] == Kind.CONQUEST:
			return  # Still besieged.
	world.towns.besieged[o] = 0


func _remove(world: WorldData, k: int) -> void:
	_lift_siege(world, k)
	for i: int in engines[k]:
		if world.structure[i] == WorldData.Structure.RAM or world.structure[i] == WorldData.Structure.CATAPULT:
			world.structure[i] = WorldData.Structure.NONE  # Broken up for firewood.
			world.changed_tiles.append(i)
	realm.remove_at(k)
	target.remove_at(k)
	kind.remove_at(k)
	phase.remove_at(k)
	raised.remove_at(k)
	siege_since.remove_at(k)
	mustered.remove_at(k)
	foe.remove_at(k)
	members.remove_at(k)
	engines.remove_at(k)
	_ids.remove_at(k)


static func _capitalized(text: String) -> String:
	return text[0].to_upper() + text.substr(1) if not text.is_empty() else text
