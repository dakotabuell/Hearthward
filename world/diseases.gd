class_name Diseases
extends RefCounted
## Sickness (docs/humans-plan.md, Phase 6, and Phase 9b for the swelling sickness). Five
## sicknesses break out now and then in a town, and spread from person to person within it,
## and between towns along the parties they send each other (raiders, traders, tribute
## bearers and festival-goers) and with armies.
##
## - Each month, a town with no sickness going round may have an outbreak of one: the
##   coughing sickness anywhere, more in winter and in big towns; the flux in hungry or
##   crowded camps and after floods; the spotted fever, rarely, where cattle are kept; the
##   marsh fever in camps by the water, in summer and wet years; and the swelling sickness,
##   a great plague, very rarely, in a big town that trades with others (PLAGUE_TOWN).
## - Each turn, a person in a town with sickness going round may catch it, the likelier the
##   more of the town is sick, unless they've had it and are immune. They're sick for some
##   days, may die of it, and if they get better, the coughing sickness, the spotted fever
##   and the swelling sickness never take them again; the flux and the marsh fever can, once
##   it has passed.
## - The sick don't work, go on parties or fight: they stay at camp.
## - When a party does its business, its sick may pass their sickness on to the people
##   there, and its people may catch the host town's and bring it home. So may the soldiers
##   of an army that takes a town (mingle).
## - The swelling sickness is carried on besides, each month, from a town where it's going
##   round to the towns it deals with, along the ties between them (Ties): those it trades
##   with, its overlord and its vassals, and those near it (PLAGUE_TIES). So it travels the
##   trade routes and the realms, a great plague.
## - An outbreak ends when nobody in the town is sick.
##
## The data lives in People (sick, sick_until, immune) and Towns (disease, outbreak_began,
## outbreak_dead, sick_count); this class works on it.

enum Kind { COUGH, FLUX, POX, FEVER, PLAGUE }
const NAMES: Array[String] = ["the coughing sickness", "the flux", "the spotted fever", "the marsh fever",
		"the swelling sickness"]
## Each day, a sick person passes it on to SPREAD of those around them who can catch it,
## for DAYS_ILL days, and dies of it with a chance of DEADLY over the whole of it (a grown-up
## who isn't hungry). As the day they fall sick is spent falling sick, about a quarter less
## die over 8 days: the swelling sickness's 0.4 kills about a third.
const SPREAD: Array[float] = [0.3, 0.25, 0.35, 0.12, 0.3]
const DAYS_ILL: Array[int] = [10, 8, 14, 20, 8]
const DEADLY: Array[float] = [0.02, 0.04, 0.15, 0.03, 0.4]
## The sicknesses survivors are immune to for life, as bits of Kind. Those who get better
## from the others are immune only until it has passed from their town.
const LASTING := 1 << Kind.COUGH | 1 << Kind.POX | 1 << Kind.PLAGUE
## The chance a month of an outbreak of each in a town of TOWN_SIZE people (more in a
## bigger one), before what makes it likelier:
## - the coughing sickness: WINTER_COUGH times as likely in winter, more in a hard one, and
##   less where the town's weavers and tanners clothe it warmly (Artisans.WARM_CLOTHES);
## - the flux: HUNGRY_FLUX times in a hungry town, VILLAGE_FLUX in a village and FLOOD_FLUX
##   when its camp was flooded this year;
## - the spotted fever: CATTLE_POX times where cattle are kept, NO_CATTLE_POX elsewhere;
## - the marsh fever: for each SHORE_FEVER shore tiles about the camp, SUMMER_FEVER times as
##   likely in summer and WET_FEVER in a wet year;
## - the swelling sickness: only in a town of PLAGUE_TOWN people or more, as often again for
##   each town it has traded with lately (Relations.Reason.TRADED of PLAGUE_TRADED or more),
##   up to PLAGUE_PARTNERS, and never in one that trades with none.
const BREAKS_OUT: Array[float] = [0.0015, 0.001, 0.0003, 0.001, 0.000003]
const TOWN_SIZE := 25.0
const WINTER_COUGH := 3.0
const HUNGRY_FLUX := 3.0
const VILLAGE_FLUX := 2.0
const FLOOD_FLUX := 4.0
const CATTLE_POX := 4.0
const NO_CATTLE_POX := 0.25
const SHORE_FEVER := 10.0
const SUMMER_FEVER := 2.0
const WET_FEVER := 3.0
const PLAGUE_TOWN := 100
const PLAGUE_TRADED := 2.5
const PLAGUE_PARTNERS := 10
## While the swelling sickness goes round a town, each month it's carried to each town the
## town knows that has no sickness going round, along each tie between them with a chance
## of its own (PLAGUE_TIES, in Ties.Tie's order; each may carry it: Ties.Combine.ANY):
## PLAGUE_CARRIED by traders to the towns it has traded with lately (in full at
## Ties.TRADE_FULL), and by tribute bearers to its overlord and its vassals; and PLAGUE_FLEEING
## of that by those fleeing it to the towns within Ties.NEAR tiles. That's once PLAGUE_SICK of
## its people are sick; with fewer, the chance is less. The chronicle tells of the tie that
## carried it most likely.
const PLAGUE_CARRIED := 0.4
const PLAGUE_FLEEING := 0.5
const PLAGUE_TIES: Array[float] = [0.0, PLAGUE_CARRIED, PLAGUE_CARRIED, PLAGUE_CARRIED, 0.0, 0.0,
		PLAGUE_CARRIED * PLAGUE_FLEEING]
const PLAGUE_SICK := 0.03
## Clean camps (Knowledge): the flux breaks out CLEAN_FLUX times as often, and spreads
## CLEAN_SPREAD times as fast.
const CLEAN_FLUX := 0.3
const CLEAN_SPREAD := 0.5
## An outbreak begins with one sick person, and one more for every INDEX_PEOPLE.
const INDEX_PEOPLE := 20
## Who dies of it more: babies, children and elders, and the hungry, this many times as
## often. A shaman cuts deaths to Humans.SHAMAN_HEALS of that, and herbal remedies to
## HERBS_HEAL. The swelling sickness takes young and old alike, babies and elders only
## PLAGUE_FRAIL times as often, and neither shamans nor herbs can help against it.
const BABIES := 4.0
const CHILDREN := 2.0
const ELDERS := 3.0
const HUNGRY := 1.5
const HERBS_HEAL := 0.7
const PLAGUE_FRAIL := 1.5
## Where a party does its business, or an army takes a town, each of its sick passes the
## sickness on with a chance of CONTACT, and each of its people catches the host town's with
## CONTACT times three times the share of the town that's sick (at most CONTACT).
const CONTACT := 0.5
## Each month, a town learns a lesson of herbal remedies for each of its sick (nursing them).
const NURSING := 1.0
## Legitimacy is EPIDEMIC_LEGITIMACY lower while a town has sickness going round (Leaders).
const EPIDEMIC_LEGITIMACY := 10.0
## The chronicle tells of an outbreak's end when it has killed at least this many.
const TOLD_DEAD := 3
const _ROLL_CATCH := 11
const _ROLL_DIE := 12
const _ROLL_DAYS := 13


## A person's turn, before anything else, while they or their town are sick. Returns true
## if they died of it.
static func turn(world: WorldData, i: int, t: int, day: int) -> bool:
	var people := world.people
	var towns := world.towns
	var sick := people.sick[i]
	if sick != 0:
		var kind := sick - 1
		if day >= people.sick_until[i]:
			_recover(world, i, t, kind)
			return false
		var deadly := _deadliness(world, i, t, kind, day)
		var chance := 1.0 - pow(1.0 - deadly, float(Humans.TURN_DAYS) / DAYS_ILL[kind])
		if Towns._roll(world, i, day, _ROLL_DIE) < chance:
			if towns.disease[t] == kind:
				towns.outbreak_dead[t] += 1
				world.history.plague_dead[kind] += 1.0  # Towards a great plague (History).
			people.remove(world, i, People.Death.PLAGUE if kind == Kind.PLAGUE else People.Death.ILLNESS)
			return true
		return false
	var kind := towns.disease[t]
	if kind < 0 or towns.sick_count[t] <= 0 or people.immune[i] & (1 << kind) or Towns.is_party_job(people.job[i]):
		return false
	var spread := SPREAD[kind] * (CLEAN_SPREAD if kind == Kind.FLUX and towns.knows(t, Knowledge.Tech.SANITATION) else 1.0)
	var chance := 1.0 - exp(-spread * Humans.TURN_DAYS * towns.sick_count[t] / float(maxi(towns.size[t], 1)))
	if Towns._roll(world, i, day, _ROLL_CATCH) < chance:
		infect(world, i, t, kind, day)
	return false


## Person `i` of town `t` falls sick with `kind`. It becomes the sickness going round their
## town, if none is. Returns whether they did: not if they're sick already, immune, or their
## town has another sickness going round.
static func infect(world: WorldData, i: int, t: int, kind: int, day: int) -> bool:
	var people := world.people
	var towns := world.towns
	if people.sick[i] != 0 or people.immune[i] & (1 << kind) or (towns.disease[t] >= 0 and towns.disease[t] != kind):
		return false
	people.sick[i] = kind + 1
	people.sick_until[i] = day + roundi(DAYS_ILL[kind] * lerpf(0.7, 1.3, Towns._roll(world, i, day, _ROLL_DAYS)))
	towns.sick_count[t] += 1
	if towns.disease[t] < 0:
		towns.disease[t] = kind
		towns.outbreak_began[t] = day
		towns.outbreak_dead[t] = 0
		Leanings.feel(world, t, Leanings.Felt.HARDSHIP)
	if people.task[i] != People.Task.REST and people.task[i] != People.Task.ABOARD \
			and not Towns.is_party_job(people.job[i]):
		people.task[i] = People.Task.RETURN  # Home, to lie by the fire (or once their ship is in).
		people.target[i] = towns.home[t]
	people.changed.append(i)
	return true


## A town's month: an outbreak may begin, or end once nobody is sick; its sick teach it
## herbal remedies.
static func monthly(world: WorldData, t: int, day: int) -> void:
	var towns := world.towns
	var kind := towns.disease[t]
	if kind >= 0:
		if towns.sick_count[t] > 0:
			if kind == Kind.PLAGUE:
				_carry_plague(world, t, day)
			towns.learn_lessons(world, t, Knowledge.Tech.HERBS, towns.sick_count[t] * NURSING, day)
			return
		if towns.outbreak_dead[t] >= TOLD_DEAD:
			world.chronicle.add(day, Chronicle.Kind.SICKNESS, "%s passed from %s, after killing %d of its people." % [
					_capitalized(NAMES[kind]), towns.town_name[t], towns.outbreak_dead[t]], t)
		towns.disease[t] = -1
		if not LASTING & (1 << kind):
			# Those who had it can catch it again, another time.
			var people := world.people
			for i in people.members(t):
				people.immune[i] &= ~(1 << kind)
		return
	for k in Kind.size():
		var roll := Towns._roll(world, 5000011 + t, day, k)
		if roll < _outbreak_chance(world, t, k, roll):
			_break_out(world, t, k, day)
			return


## A party from town `from` has done its business at town `host`, with `visitors` there:
## their sickness may pass to the host's people, and the host's to them.
static func met(world: WorldData, from: int, host: int, visitors: PackedInt32Array, party: String, day: int) -> void:
	var people := world.people
	var towns := world.towns
	var catching := towns.disease[host]
	var host_sick := towns.sick_count[host]
	var caught := false  # Whether the host's sickness came home with them.
	for i in visitors:
		if people.town[i] != from:
			continue
		var kind := people.sick[i] - 1
		if kind >= 0 and Towns._roll(world, i, day, _ROLL_CATCH) < CONTACT and (towns.disease[host] < 0 or towns.disease[host] == kind):
			var new := towns.disease[host] < 0
			var victim := _susceptible(world, host, kind, day)
			if victim >= 0 and infect(world, victim, host, kind, day) and new:
				world.chronicle.add(day, Chronicle.Kind.SICKNESS, "%s came to %s with %s from %s." % [_capitalized(NAMES[kind]),
						towns.town_name[host], party, towns.town_name[from]], host)
		elif kind < 0 and catching >= 0 and host_sick > 0:
			var chance := minf(CONTACT, CONTACT * 3.0 * host_sick / float(maxi(towns.size[host], 1)))
			if Towns._roll(world, i, day, _ROLL_CATCH) < chance:
				var new := towns.disease[from] < 0
				if infect(world, i, from, catching, day) and new:
					caught = true
	if caught:
		world.chronicle.add(day, Chronicle.Kind.SICKNESS, "%s brought %s home to %s from %s." % [_capitalized(party),
				NAMES[catching], towns.town_name[from], towns.town_name[host]], from)


## Soldiers (of any towns) have been among the people of town `host`, as when their army,
## `army` ("the army of Kesh"), took it: their sickness may pass to the host's people, and
## the host's to them, which they carry home to their own towns (as with a party: met).
static func mingle(world: WorldData, host: int, soldiers: PackedInt32Array, army: String, day: int) -> void:
	var people := world.people
	var towns := world.towns
	var catching := towns.disease[host]
	var host_sick := towns.sick_count[host]
	var homes := PackedStringArray()  # The towns its sickness reached, with them.
	for i in soldiers:
		var home := people.town[i]
		if home < 0:
			continue
		var kind := people.sick[i] - 1
		if kind >= 0 and Towns._roll(world, i, day, _ROLL_CATCH) < CONTACT and (towns.disease[host] < 0 or towns.disease[host] == kind):
			var new := towns.disease[host] < 0
			var victim := _susceptible(world, host, kind, day)
			if victim >= 0 and infect(world, victim, host, kind, day) and new:
				world.chronicle.add(day, Chronicle.Kind.SICKNESS, "%s came to %s with %s." % [_capitalized(NAMES[kind]),
						towns.town_name[host], army], host)
		elif kind < 0 and catching >= 0 and host_sick > 0:
			var chance := minf(CONTACT, CONTACT * 3.0 * host_sick / float(maxi(towns.size[host], 1)))
			if Towns._roll(world, i, day, _ROLL_CATCH) < chance:
				var new := towns.disease[home] < 0
				if infect(world, i, home, catching, day) and new and not towns.town_name[home] in homes:
					homes.append(towns.town_name[home])
	if not homes.is_empty():
		world.chronicle.add(day, Chronicle.Kind.SICKNESS, "The soldiers of %s brought %s home from %s to %s." % [army,
				NAMES[catching], towns.town_name[host], Towns._list(homes)], host)


## "the spotted fever · 12 sick, 5 dead since mid-spring": for the band panel. Empty if
## there's none.
@warning_ignore("integer_division")
static func describe(world: WorldData, t: int) -> String:
	var towns := world.towns
	var kind := towns.disease[t]
	if kind < 0:
		return ""
	var text := "%s · %d sick" % [NAMES[kind], towns.sick_count[t]]
	if towns.outbreak_dead[t] > 0:
		text += ", %d dead" % towns.outbreak_dead[t]
	return text + " since " + WorldData.time_of_year(towns.outbreak_began[t] / WorldData.DAYS_PER_MONTH % WorldData.MONTHS_PER_YEAR)


## Whether person `i` is sick.
static func is_sick(world: WorldData, i: int) -> bool:
	return world.people.sick[i] != 0


# --- Helpers -----------------------------------------------------------------------------------

## The chance an outbreak of `kind` begins in town `t` this month. With the month's `roll`,
## the swelling sickness's trading partners are counted only if they could matter.
static func _outbreak_chance(world: WorldData, t: int, kind: int, roll := 0.0) -> float:
	var towns := world.towns
	var chance := BREAKS_OUT[kind] * towns.size[t] / TOWN_SIZE
	var month := world.month()
	var home := towns.home[t]
	match kind:
		Kind.COUGH:
			if month >= 9:
				chance *= WINTER_COUGH * (1.0 + Weather.WINTER_ILLNESS * world.weather.cold_at(world, home)) \
						* (1.0 - Artisans.WARM_CLOTHES * Artisans.warmth(towns, t))  # Cloth and leather.
		Kind.FLUX:
			if towns.ration[t] < 0.85:
				chance *= HUNGRY_FLUX
			if towns.settled[t] == 2:
				chance *= VILLAGE_FLUX
			if world.weather.wet_at(world, home) >= Weather.FLOODS and world.wildlife.water_distance[home] <= 1:
				chance *= FLOOD_FLUX
			if towns.knows(t, Knowledge.Tech.SANITATION):
				chance *= CLEAN_FLUX
		Kind.POX:
			chance *= CATTLE_POX if world.wildlife.herd_of(t, Species.Kind.COW) >= 0 else NO_CATTLE_POX
		Kind.FEVER:
			chance *= towns.shore_count(t) / SHORE_FEVER
			if month >= 3 and month < 6:
				chance *= SUMMER_FEVER
			chance *= 1.0 + (WET_FEVER - 1.0) * world.weather.wet_at(world, home)
		Kind.PLAGUE:
			if towns.size[t] < PLAGUE_TOWN or roll >= chance * PLAGUE_PARTNERS:
				return 0.0
			chance *= mini(trading_partners(world, t, world.day), PLAGUE_PARTNERS)
	return chance


## How many towns town `t` has traded with lately (PLAGUE_TRADED).
static func trading_partners(world: WorldData, t: int, day: int) -> int:
	var relations := world.relations
	var partners := 0
	for o in relations.acquaintances(t):
		if relations.value(t, o, Relations.Reason.TRADED, day) >= PLAGUE_TRADED:
			partners += 1
	return partners


## An outbreak of `kind` begins in town `t`: its first few fall sick.
static func _break_out(world: WorldData, t: int, kind: int, day: int) -> void:
	if _first_cases(world, t, kind, day) > 0:
		world.chronicle.add(day, Chronicle.Kind.SICKNESS, "%s broke out in %s." % [_capitalized(NAMES[kind]),
				world.towns.town_name[t]], t)


## The swelling sickness going round town `t` is carried to the towns it deals with, and
## those near it (PLAGUE_CARRIED).
static func _carry_plague(world: WorldData, t: int, day: int) -> void:
	var towns := world.towns
	var relations := world.relations
	var sick := minf(towns.sick_count[t] / (PLAGUE_SICK * maxi(towns.size[t], 1)), 1.0)
	var name := NAMES[Kind.PLAGUE]
	var most := 0.0  # The most any town could catch it, tied every way.
	for rate in PLAGUE_TIES:
		most += rate
	var ties := Ties.buffer()
	for o in relations.acquaintances(t):
		var roll := Towns._roll(world, 5000011 + t, day, 400 + o)
		if towns.culture[o] < 0 or towns.disease[o] >= 0 or roll >= sick * most:
			continue
		Ties.fill(world, t, o, day, ties)
		if roll >= sick * Ties.conductance(ties, PLAGUE_TIES, Ties.Combine.ANY):
			continue
		var text: String
		match Ties.strongest(ties, PLAGUE_TIES):
			Ties.Tie.LORD, Ties.Tie.VASSAL:
				text = "Tribute bearers brought %s to %s from %s." % [name, towns.town_name[o], towns.town_name[t]]
			Ties.Tie.TRADE:
				text = "Traders brought %s to %s from %s." % [name, towns.town_name[o], towns.town_name[t]]
			_:
				text = "Those fleeing %s in %s brought it to %s." % [name, towns.town_name[t], towns.town_name[o]]
		if _first_cases(world, o, Kind.PLAGUE, day) > 0:
			world.chronicle.add(day, Chronicle.Kind.SICKNESS, text, o)


## The first few of town `t` to fall sick of `kind` in an outbreak: one, and one more for
## every INDEX_PEOPLE. Returns how many did.
@warning_ignore("integer_division")
static func _first_cases(world: WorldData, t: int, kind: int, day: int) -> int:
	var members := world.people.members(t)
	var fell := 0
	for k in 1 + world.towns.size[t] / INDEX_PEOPLE:
		var i := _susceptible(world, t, kind, day + k, members)
		if i >= 0 and infect(world, i, t, kind, day):
			fell += 1
	return fell


## Someone of town `t`, not away on a party, who can catch `kind`, picked at random; -1 if
## nobody can. With its `members` (People.members), if they're to hand.
static func _susceptible(world: WorldData, t: int, kind: int, day: int, members := PackedInt32Array()) -> int:
	var people := world.people
	if members.is_empty():
		members = people.members(t)
	if members.is_empty():
		return -1
	var start := int(Towns._roll(world, 5000011 + t, day, 20) * members.size())
	for k in members.size():
		var i := members[(start + k) % members.size()]
		if people.sick[i] == 0 and not people.immune[i] & (1 << kind) and not Towns.is_party_job(people.job[i]):
			return i
	return -1


## How likely someone is to die of `kind` over the whole of it: more for babies, children
## and elders, and the hungry; less with a shaman, and with herbal remedies.
static func _deadliness(world: WorldData, i: int, t: int, kind: int, day: int) -> float:
	var people := world.people
	var towns := world.towns
	var deadly := DEADLY[kind]
	var age := day - people.born[i]
	if kind == Kind.PLAGUE:
		if age < Humans.BABY_YEARS * WorldData.DAYS_PER_YEAR or people.is_elder(i, day):
			deadly *= PLAGUE_FRAIL
		return minf(deadly * (HUNGRY if towns.ration[t] < 0.8 else 1.0), 0.9)
	if age < Humans.BABY_YEARS * WorldData.DAYS_PER_YEAR:
		deadly *= BABIES
	elif people.is_child(i, day):
		deadly *= CHILDREN
	elif people.is_elder(i, day):
		deadly *= ELDERS
	if towns.ration[t] < 0.8:
		deadly *= HUNGRY
	if towns.shaman[t] >= 0:
		deadly *= Humans.SHAMAN_HEALS
	if towns.knows(t, Knowledge.Tech.HERBS):
		deadly *= HERBS_HEAL
	return minf(deadly, 0.9)


## They got better: no longer sick, and immune to it (for life, or until it has passed from
## their town).
static func _recover(world: WorldData, i: int, t: int, kind: int) -> void:
	var people := world.people
	people.sick[i] = 0
	world.towns.sick_count[t] -= 1
	people.immune[i] |= 1 << kind
	people.changed.append(i)


static func _capitalized(text: String) -> String:
	return text[0].to_upper() + text.substr(1)
