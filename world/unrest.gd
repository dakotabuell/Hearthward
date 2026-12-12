class_name Unrest
extends RefCounted
## Work, leisure and unrest (docs/humans-plan.md, Phase 8c). A town's grown-ups who ask it
## for work and find none while its stores aren't full are out of work; once its stores are
## full, those with nothing to do are at their leisure. Each month a town works out what
## share of its grown-ups' asks found no work (Towns.out_of_work), and how cheerful it is
## (Towns.cheer): stories, songs and dances by the fire, ale once it brews, a festival lately
## held or gone to, its inns, and the goods its artisans make (Artisans).
##
## Many out of work (and hungry) with little to cheer them, its people grow restless
## (Towns.unrest, 0 to 100), which lowers its legitimacy (Leaders). A restless village or town loses its
## out-of-work to the nearest town of their people or realm that has work; one past RIOTING
## may riot: its stores are looted, a building is set on fire, people die in the fighting,
## and a leader whose rule is weak is overthrown. The data lives in Towns; this class works
## on it.

## Out of work under TOLERATED stirs no unrest; WORST and more stirs FULL. Hunger stirs up to
## HUNGER more, as it lowers legitimacy (Leaders.HUNGER_LEGITIMACY): want of bread and want
## of work together are what riots are made of. Cheer eases both.
const TOLERATED := 0.1
const WORST := 0.5
const FULL := 100.0
const HUNGER := 30.0
## Unrest moves this share of the way to its level each month.
const DRIFT := 0.3
## What cheers a town: its fireside, ale while it isn't hungry, a festival it held or went
## to in the last FESTIVAL_DAYS, its inns while they're open (INN_CHEER when there are
## enough for its people: see Humans.INN_SERVES), lamps and candles lit through the winter
## evenings (LIGHT_CHEER with all its hearths lit: Towns.lit_share), the comforts of home,
## everyday goods from its workshops (Artisans.COMFORT_CHEER with Artisans.COMFORT_KINDS
## kinds of them in plenty), and a fountain in its square (Decorations.FOUNTAIN_CHEER).
const FIRESIDE_CHEER := 10.0
const ALE_CHEER := 5.0
const FESTIVAL_CHEER := 15.0
const FESTIVAL_DAYS := 90
const INN_CHEER := 35.0
const LIGHT_CHEER := 5.0
## Towns.feasted of a town that has never been to a festival.
const NEVER := -100000
## Unrest lowers the level legitimacy drifts to by up to this.
const LEGITIMACY := 30.0
## The asks a town's grown-ups must make in a month to tell how many are out of work.
const FEWEST_ASKS := 5
## Past GRUMBLING, its people grumble. Past RESTLESS, each month LEAVING of a village's or
## town's out-of-work leave for the nearest town of their people or realm within LEAVE_RANGE
## that has work.
const GRUMBLING := 20.0
const RESTLESS := 50.0
const LEAVING := 0.25
const LEAVE_RANGE := 60
## Past RIOTING, riots break out, with a chance a month rising to RIOT_CHANCE at 100. They
## loot LOOTED of the stores, set fire to a building, kill one of the town and RIOT_DEATHS
## of the rest, and vent VENTED of the unrest. A leader whose legitimacy is under
## OVERTHROWN is overthrown (Leaders.overthrow), and whoever takes over starts with
## FRESH_START more.
const RIOTING := 75.0
const RIOT_CHANCE := 0.5
const LOOTED := 0.25
const RIOT_DEATHS := 0.01
const VENTED := 30.0
const OVERTHROWN := 30.0
const FRESH_START := 20.0


## A town's month of work and leisure: how many were out of work, how cheerful it is, how
## restless, and what comes of it. Out of the growing season nobody counts as out of work,
## so unrest eases.
static func monthly(world: WorldData, t: int, day: int) -> void:
	var towns := world.towns
	towns.out_of_work[t] = float(towns.idle_asks[t]) / towns.asks[t] if towns.asks[t] >= FEWEST_ASKS else 0.0
	towns.asks[t] = 0
	towns.idle_asks[t] = 0
	towns.cheer[t] = cheer_of(world, t, day)
	towns.inn_shifts[t] = 0
	var level := maxf(FULL * clampf((towns.out_of_work[t] - TOLERATED) / (WORST - TOLERATED), 0.0, 1.0)
			+ HUNGER * clampf((0.85 - towns.ration[t]) / 0.35, 0.0, 1.0) - towns.cheer[t], 0.0)
	towns.unrest[t] = clampf(towns.unrest[t] + (level - towns.unrest[t]) * DRIFT, 0.0, 100.0)
	if towns.settled[t] < 2 or towns.besieged[t]:
		return  # Bands move on or split instead (and a town under siege has other troubles).
	var chance := (towns.unrest[t] - RIOTING) / (100.0 - RIOTING) * RIOT_CHANCE
	if towns.unrest[t] >= RIOTING and Towns._roll(world, 2000003 + t, day, 81) < chance:
		_riot(world, t, day)
	elif towns.unrest[t] >= RESTLESS:
		_leave(world, t, day)


## Whether it's the growing season, spring and summer, when the land is in full growth
## (Wildlife.MONTH_GROWTH) and there's work for all who look: only then does want of work
## count. In autumn and winter idleness is the slack of the year, which the stores are for.
static func working(world: WorldData) -> bool:
	return Wildlife.MONTH_GROWTH[world.month()] >= 1.0


## How cheerful a town is this month (0 to 100).
static func cheer_of(world: WorldData, t: int, day: int) -> float:
	var towns := world.towns
	var cheer := FIRESIDE_CHEER
	if towns.knows(t, Knowledge.Tech.BREWING) and towns.ration[t] >= 0.85:
		cheer += ALE_CHEER
	if day - towns.feasted[t] <= FESTIVAL_DAYS:
		cheer += FESTIVAL_CHEER
	if towns.inn_count(t) > 0 and towns.inn_shifts[t] > 0:
		cheer += INN_CHEER * minf(towns.inn_count(t) * Humans.INN_SERVES / maxf(towns.size[t], 1.0), 1.0)
	cheer += LIGHT_CHEER * towns.lit_share(t)  # Lamps and candles through the long winter evenings.
	cheer += Artisans.COMFORT_CHEER * minf(Artisans.comfort(towns, t) / Artisans.COMFORT_KINDS, 1.0)
	if Decorations.has(towns, t, Decorations.Kind.FOUNTAIN):
		cheer += Decorations.FOUNTAIN_CHEER
	return minf(cheer, 100.0)


## "Work: 12% out of work · cheer 45 · unrest 20% (grumbling)".
static func describe(world: WorldData, t: int) -> String:
	var towns := world.towns
	var mood := "content"
	if towns.unrest[t] >= RIOTING:
		mood = "near to riot"
	elif towns.unrest[t] >= RESTLESS:
		mood = "restless"
	elif towns.unrest[t] >= GRUMBLING:
		mood = "grumbling"
	return "Work: %d%% out of work · cheer %d · unrest %d%% (%s)" % [roundi(towns.out_of_work[t] * 100.0),
			roundi(towns.cheer[t]), roundi(towns.unrest[t]), mood]


## The out-of-work of a restless town leave for the nearest village or town of their people
## or realm within LEAVE_RANGE that has work (few out of work, and itself not restless or at
## war with them), and make their way there: grown-ups at camp, not its leader or shaman.
static func _leave(world: WorldData, t: int, day: int) -> void:
	var towns := world.towns
	var people := world.people
	var realm := Realms.capital(towns, t)
	var best := -1
	var best_distance := LEAVE_RANGE + 1
	for o in towns.culture.size():
		if o == t or towns.culture[o] < 0 or towns.settled[o] < 1 or towns.besieged[o] \
				or towns.out_of_work[o] >= TOLERATED or towns.unrest[o] >= RESTLESS \
				or (towns.culture[o] != towns.culture[t] and Realms.capital(towns, o) != realm) \
				or world.relations.at_war(t, o):
			continue
		var distance := PathFinder.distance(world, towns.home[t], towns.home[o])
		if distance < best_distance:
			best = o
			best_distance = distance
	if best < 0:
		return
	var wanted := maxi(roundi(towns.size[t] * towns.out_of_work[t] * LEAVING), 1)
	var leaving := PackedInt32Array()
	for i in people.members(t):
		if leaving.size() >= wanted:
			break
		if people.task[i] == People.Task.REST and not people.is_child(i, day) and not people.is_elder(i, day) \
				and towns.leader[t] != i and not towns.is_dignitary(t, i):
			leaving.append(i)
	if leaving.is_empty():
		return
	for i in leaving:
		people.change_town(world, i, best)
		people.job[i] = Towns.Job.NONE
		people.task[i] = People.Task.MOVE
		people.target[i] = towns.home[best]
		people.busy[i] = 0
	if not Towns._told_lately(world, Chronicle.Kind.UNREST, t, day):
		world.chronicle.add(day, Chronicle.Kind.UNREST, "For want of work, %d of %s left for %s." % [leaving.size(),
				towns.town_name[t], towns.town_name[best]], t)


## Riots: the stores looted, a building set on fire, people dead in the fighting (grown-ups
## at camp), the unrest vented, and a leader whose rule is weak overthrown.
static func _riot(world: WorldData, t: int, day: int) -> void:
	var towns := world.towns
	var people := world.people
	towns.food[t] -= towns.food[t] * LOOTED
	towns.wood[t] -= towns.wood[t] * LOOTED
	var burned := towns.damage_camp(world, t, day)
	var deaths := 1 + floori(towns.size[t] * RIOT_DEATHS)
	var dead := 0
	var members := people.members(t)
	var first := int(Towns._roll(world, 2000003 + t, day, 82) * members.size()) if not members.is_empty() else 0
	for k in members.size():
		if dead >= deaths:
			break
		var i := members[(first + k) % members.size()]
		if people.task[i] == People.Task.REST and not people.is_child(i, day) and not people.is_elder(i, day) \
				and towns.leader[t] != i and not towns.is_dignitary(t, i):
			people.remove(world, i, People.Death.KILLED)
			dead += 1
	towns.unrest[t] = maxf(towns.unrest[t] - VENTED, 0.0)
	var losses := PackedStringArray(["its stores were looted"])
	if not burned.is_empty():
		losses.append(burned + " was burned")
	if dead > 0:
		losses.append(("one died" if dead == 1 else "%d died" % dead) + " in the fighting")
	var text := "Riots broke out in %s for want of work: %s." % [towns.town_name[t], Towns._list(losses)]
	var leader := towns.leader[t]
	if towns.legitimacy[t] < OVERTHROWN and Leaders._is(world, t, leader, towns.leader_born[t]):
		var rule := Leaders.rule(towns, t)
		var title: String = Realms.ruler_title(world, t) if rule == Leaders.Rule.CHIEF \
				else ("speaker for the council" if rule == Leaders.Rule.COUNCIL else "elder")
		var next := Leaders.overthrow(world, t, day)
		if next >= 0:
			text += " Its %s, %s, was overthrown, and %s %s." % [title, people.names[leader], people.names[next],
					"became chief, of %s" % Leaders.house_name(world, towns.ruling_house[t]) if rule == Leaders.Rule.CHIEF
					else "leads in their place"]
			towns.legitimacy[t] = minf(towns.legitimacy[t] + FRESH_START, 100.0)
	world.chronicle.add(day, Chronicle.Kind.RIOT, text, t)
