class_name Diplomacy
extends RefCounted
## How towns deal with each other. Once a month each town (Towns._monthly calls monthly())
## weighs what it feels about the towns it knows (Relations) against what it needs and how
## strong each is, and may:
## - pay tribute to its overlord, or rise against it;
## - give in to an enemy that has beaten it, make peace, or seek a protector;
## - go to war over a feud, or ally with a friend against a shared enemy;
## - as a strong chief, demand tribute of a much weaker neighbour, which submits or fights;
## - as a kingdom, go to war with a rival realm nearby over the land between them, or as a
##   warlike ruler with a weakened realm (Realms.FRONTIER_COHESION);
## - as a realm's capital at war, raise an army (Armies);
## - raid an enemy, a hated neighbour, or, when hungry, any neighbour it doesn't like;
## - send traders to a friendly neighbour.
## How readily it does each is its own: its leanings (Leanings), from its people's ways, its
## ruler's temperament, its faith and its form of rule.
## Walls (Walls) make a town's defenders fight harder, and a realm (Realms) weighs war with
## its vassals' strength behind it. A town raided by another people's realm, or pressed for
## tribute by another people, draws its own people together (Realms.common_foe).
## Raiders, traders and tribute bearers walk there and back as Parties. The numbers are
## starting points; see docs/humans-plan.md.

enum Goods { FOOD, WOOD, STONE, CLAY, CHARCOAL }
const GOODS_NAMES: Array[String] = ["food", "wood", "stone", "clay", "charcoal"]
## What a unit of each is worth, in days of food, and how much of it a trader carries.
const WORTH: Array[float] = [1.0, 3.0, 3.0, 3.0, 8.0]
const CARRY: Array[float] = [40.0, 10.0, 10.0, 10.0, 10.0]

# --- Fighting ----------------------------------------------------------------------------------

## A grown woman or an elder counts this much of a grown man in a fight. Only men go raiding.
const DEFENDER_SHARE := 0.5
## Fire-hardened spears, and bows, each make fighters this much stronger, and raiders on
## horseback fight HORSEBACK times as hard.
const WEAPON := 1.2
const HORSEBACK := 1.3
## War gear (Items.WAR_GEAR): a sword makes a fighter SWORD times as strong (a metal spear
## or sword more, by Items.METAL_BONUS), a shield SHIELD, leather armour ARMOUR and metal
## armour METAL_ARMOUR. A shield cuts their chance of dying in a fight to SHIELD_GUARD, and
## armour to ARMOUR_GUARD (leather) or METAL_ARMOUR_GUARD.
const SWORD := 1.6
const SHIELD := 1.15
const ARMOUR := 1.2
const METAL_ARMOUR := 1.4
const SHIELD_GUARD := 0.8
const ARMOUR_GUARD := 0.75
const METAL_ARMOUR_GUARD := 0.55
## Raiders fall on a camp by surprise, and defenders fight at home.
const SURPRISE := 1.25
const AT_HOME := 1.2
## In a fight, each fighter on the losing side dies with this chance times the winners'
## share of the strength, times LOSERS; on the winning side, times WINNERS.
const KILL := 0.35
const LOSERS := 1.5
const WINNERS := 0.7
## The defenders are the town's grown-ups within this many tiles beyond its edge
## (Towns.radius).
const DEFEND_RANGE := 1
## Raiders who win carry off up to this share of the food, Humans.LOAD each, and this share
## of the town's gold and silver (Towns.gold).
const PLUNDER := 0.5

# --- Raids -------------------------------------------------------------------------------------

## How far a town sends raiders.
const RAID_RANGE := 25
## A town raids towns it feels at most GRUDGE about (close rivals of another people get
## there), or HUNGRY_GRUDGE when it's hungry, and only when its odds aren't hopeless: at
## least RAID_ODDS (WAR_ODDS at war). Raids are risky, and bands took the risk.
const GRUDGE := -25.0
const HUNGRY_GRUDGE := 0.0
const RAID_ODDS := 0.3
const WAR_ODDS := 0.25
## The chance a month that it does, at war, hungry (Drives.hungry), or with a grudge, more
## or less with its leanings (Leanings.Choice.RAID).
const WAR_RAID := 0.4
const HUNGRY_RAID := 0.2
const GRUDGE_RAID := 0.04
## This share of a town's grown men go raiding, and no fewer than MIN_RAIDERS (the
## raiders are those at or near camp: within GATHER_RANGE tiles of it).
const RAIDERS := 0.6
const MIN_RAIDERS := 3
const GATHER_RANGE := 6
## What a raid leaves behind: the raided town's grudge against the raiders, for the raid
## and for each of its dead (the raiders feel the same about their own dead), and its
## friends' (allies' and overlord's).
const RAIDED := -25.0
const MOST_RAIDED := -60.0
const KILLED := -5.0
const MOST_KILLED := -20.0
const ATTACKED_FRIENDS := -10.0
const MOST_ATTACKED_FRIENDS := -30.0

# --- War ---------------------------------------------------------------------------------------

## A town goes to war with one it feels WAR_AFFINITY or worse about, that has wronged it
## (Relations.wronged), within WAR_RANGE tiles, if it has WAR_STRENGTH of its strength. A
## single raid on a rival doesn't get there: a deadly one, or another raid, does.
const WAR_AFFINITY := -60.0
const WAR_STRENGTH := 0.6
const WAR_RANGE := 40
## Allies join a war unless they feel at least this well about the enemy.
const JOIN_LIMIT := 20.0
## A side down to SURRENDER of the other's strength, having lost people, gives in. A small
## one (under ABSORB_SIZE people, or ABSORB_SHARE of the victor's size) is taken in by the
## victor; a bigger one becomes its vassal, and keeps a truce with its overlord for
## TRUCE_YEARS, so it doesn't rise again at once.
const SURRENDER := 0.4
const ABSORB_SIZE := 12
const ABSORB_SHARE := 0.25
## After PEACE_MONTHS of war, sides that are weary (no raid for WEARY_DAYS, or WEARY_LOSSES
## dead each) make peace with PEACE_CHANCE a month, more or less with the leanings of the
## side readier for it (Leanings.Choice.PEACE), and keep a truce for TRUCE_YEARS.
const PEACE_MONTHS := 12
const WEARY_DAYS := 180
const WEARY_LOSSES := 3
const PEACE_CHANCE := 0.25
const TRUCE_YEARS := 5
## Allies who fought a war together feel this much closer after it.
const FOUGHT_TOGETHER := 10.0

# --- Vassals -----------------------------------------------------------------------------------

## Each season a vassal sends its overlord TRIBUTE_SHARE of its food beyond TRIBUTE_KEEPS
## days a head (more or less with its realm's cohesion: Realms.hold), with bearers if its
## overlord is within TRIBUTE_RANGE tiles, and as they arrive, as much of its treasure. It
## resents it: TRIBUTE at first, then TRIBUTE_GROWTH a payment, down to MOST_TRIBUTE.
const TRIBUTE_SHARE := 0.2
const TRIBUTE_KEEPS := 20.0
const TRIBUTE_RANGE := 60
const TRIBUTE := -10.0
const TRIBUTE_GROWTH := -2.0
const MOST_TRIBUTE := -30.0
## A vassal that feels REBEL_AFFINITY or worse about its overlord, with REBEL_STRENGTH of its
## strength, rises against it; but not in the years after it was taken (Armies.CONQUERED_YEARS),
## nor if it couldn't hold out: with under SURRENDER of what its overlord's realm would have
## without it, it would give in at once. Both are for a realm of middling cohesion:
## Realms.rebel_affinity and rebel_strength; and the strength it wants is more or less with
## its leanings (Leanings.Choice.REBEL): a proud ruler wants less.
const REBEL_AFFINITY := -40.0
const REBEL_STRENGTH := 0.7
## A town at war with an enemy more than twice as strong (HARD_PRESSED) puts itself under
## the protection of a stronger town it feels PROTECTOR_AFFINITY about, unless its rulers
## lean TOO_PROUD or further from hierarchy (Leanings.Lean.HIERARCHY): a proud ruler, or a
## bold one of an egalitarian people, fights on alone.
const HARD_PRESSED := 0.5
const PROTECTOR_AFFINITY := 20.0
const TOO_PROUD := -1.0

# --- Alliances ---------------------------------------------------------------------------------

## Towns that each feel ALLY_AFFINITY about the other ally against a shared enemy: one at
## war with it or feeling ENEMY about it, the other feeling SHARED_ENEMY about it.
const ALLY_AFFINITY := 40.0
const ALLIES := 20.0
const ENEMY := -40.0
const SHARED_ENEMY := -20.0

# --- Trade -------------------------------------------------------------------------------------

## With TRADE_CHANCE a month (about once a season), more or less with its leanings
## (Leanings.Choice.TRADE), a town with something to spare sends traders to a neighbour
## within TRADE_RANGE tiles that each feels TRADE_AFFINITY about the other. They take OFFER_SHARE
## of what it can spare (beyond SPARE times what it needs) and bring back as much worth, less a
## trading hub's dues (Humans.HUB_DUES).
const TRADE_CHANCE := 1.0 / 3.0
const TRADE_RANGE := 40
const TRADE_AFFINITY := 0.0
const OFFER_SHARE := 0.25
const SPARE := 1.5
const TRADED := 5.0
const MOST_TRADED := 20.0

# --- Tribute demanded -------------------------------------------------------------------------

## A chief whose realm is DEMAND_STRENGTH times as strong as a neighbour's (within
## DEMAND_RANGE, on the same land) may demand that it pay tribute: DEMAND_CHANCE a month,
## more or less with the chief's leanings (Leanings.Choice.DEMAND). The neighbour submits,
## becoming a vassal, if it's under SUBMIT_SHARE of the demander's strength or feels
## SUBMIT_AFFINITY about it, each more or less with its leanings (Leaders.submits);
## otherwise it refuses, and the demander goes to war. So chiefdoms grow into realms, and
## realms into kingdoms (Realms).
const DEMAND_STRENGTH := 2.0
const DEMAND_RANGE := 40
const DEMAND_CHANCE := 0.08
const SUBMIT_SHARE := 0.3
const SUBMIT_AFFINITY := 30.0

## A kingdom whose realm is RIVAL_STRENGTH as strong as a rival realm's (a capital with
## vassals, within BORDER_RANGE, on the same land), that it feels less than RIVAL_AFFINITY
## about, may go to war with it over the land between them: BORDER_WAR_CHANCE a month, more
## or less with its ruler's leanings (Leaders.ambition).
const RIVAL_STRENGTH := 1.2
const BORDER_RANGE := 60
const RIVAL_AFFINITY := 10.0
const BORDER_WAR_CHANCE := 0.02
## An independent chief goes to war of their own will, for land, as kings do, with
## AMBITION_CHANCE a month (by their leanings: Leaders.ambition), against any independent
## town within AMBITION_RANGE, realm or not: from the first chiefs, in the Ancient era, these
## are the wars the first states rise from.
const AMBITION_CHANCE := 0.006
const AMBITION_RANGE := 40
## What draws them (Phase 9b; _Motive). A ruler goes to war of their own will (as above) up
## to WANT times as readily more with a town that has what theirs lacks:
## - land, its people going hungry or out of work (Drives.land): any town, within the usual
##   reach;
## - the ore it lacks for its best metal (Towns.ore_lacked): a town with that ore near it;
## - wood, when it's short of it (Towns.short_of_wood): a town with woods to spare.
## And RICHES times its riches (Drives.riches: up to 2) as readily more with a town that has
## gold or silver to dig or treasure, more for a mercantile ruler (Leanings.Choice.RICHES).
## For ore, wood or riches, they go as far as Realms.FRONTIER_RANGE, and to war with a town
## of any realm, weighed against the whole realm. A town of their own people draws them as
## their leanings have it (Leanings.Choice.KIN_WAR): less if they're close-knit, more if
## loose-knit. The chronicle tells what drew them most, and kinship only if their town is
## loose-knit enough to be known for it (KIN_TOLD).
const WANT := 2.0
const RICHES := 1.5
## How much a town of their own people draws a ruler at a loose-knit leaning of
## Leanings.NOTED.
const KIN_TOLD := exp(Leanings.NOTED)
## What draws a ruler to war with a town (Motives): a weakened realm, the land, an ore it
## lacks, woods, riches, or kin they care little for.
enum _Motive { WEAK, LAND, ORE, WOODS, RICHES, KIN }

enum _Roll { RAID = 60, PEACE, FIGHT, FALL, DEMAND, BORDER, TRADE }


## A town's dealings for the month (see the class description).
static func monthly(world: WorldData, t: int, day: int) -> void:
	_serve_overlord(world, t, day)
	_wars(world, t, day)
	if world.towns.culture[t] < 0:
		return
	_seek_protection(world, t, day)
	_declare_war(world, t, day)
	_demand_tribute(world, t, day)
	_border_war(world, t, day)
	_alliances(world, t, day)
	if world.towns.besieged[t]:
		return  # Shut in by a siege.
	if not Armies.campaign(world, t, day):
		_raid(world, t, day)  # With an army in the field, its men are away.
	_trade(world, t, day)


# --- Strength ----------------------------------------------------------------------------------

## A town's strength in a fight: its grown men, and DEFENDER_SHARE for its grown women and
## elders, armed and fed as they are.
static func strength(world: WorldData, t: int) -> float:
	var towns := world.towns
	var grown := maxi(towns.size[t] - towns.children[t], 0)
	var men := clampi(towns.men[t], 0, grown)
	var well := 1.0 - clampf(towns.sick_count[t] / float(maxi(towns.size[t], 1)), 0.0, 1.0)  # The sick can't fight.
	return (men + DEFENDER_SHARE * (grown - men)) * _arms(towns, t) * well


## How the raiders a town would send would fare against the people at another's camp: its
## raiding party against about half the other's grown-ups. 0 to 1.
static func raid_odds(world: WorldData, t: int, o: int) -> float:
	var towns := world.towns
	var party := _raiders(world, t, o)
	var attack := party * _arms(towns, t) * SURPRISE * _horseback(towns, t, party)
	var defence := strength(world, o) * 0.5 * AT_HOME * Walls.defence(world, o, t)
	return attack * attack / maxf(attack * attack + defence * defence, 0.001)


## How many raiders a town sends: RAIDERS of its grown men, and at least MIN_RAIDERS.
static func _party_size(towns: Towns, t: int) -> int:
	return clampi(ceili(towns.men[t] * RAIDERS), MIN_RAIDERS, towns.men[t])


## How many raiders a town sends against town `o`: across the water, no more than it has
## boats for.
static func _raiders(world: WorldData, t: int, o: int) -> int:
	var party := _party_size(world.towns, t)
	return mini(party, world.towns.free_boats(t)) if Towns.across_water(world, t, o) else party


## How well a town's people fight, on average: its weapons as far as they go round its
## grown men, the best first (swords, then metal spears, then spears; the rest fight with
## clubs), its bows, shields and armour, each as well made as its stock (Arms), and how well
## fed they are.
static func _arms(towns: Towns, t: int) -> float:
	var fighters := maxf(towns.men[t], 1.0)
	var swords := minf(towns.tool_count(t, Items.Kind.SWORD) / fighters, 1.0)
	var spears := minf(towns.tool_count(t, Items.Kind.SPEAR) / fighters, 1.0 - swords)
	var metal_spears := minf(towns.metal_count(t, Items.Kind.SPEAR) / fighters, spears)
	var arms := 1.0 + (Arms.weapon_damage(towns, t, Items.Kind.SWORD, true) - 1.0) * swords \
			+ (Arms.weapon_damage(towns, t, Items.Kind.SPEAR, false) - 1.0) * (spears - metal_spears) \
			+ (Arms.weapon_damage(towns, t, Items.Kind.SPEAR, true) - 1.0) * metal_spears
	arms *= 1.0 + (Arms.weapon_damage(towns, t, Items.Kind.BOW, false) - 1.0) \
			* minf(towns.tool_count(t, Items.Kind.BOW) / fighters, 1.0)
	arms *= 1.0 + (Arms.boost(SHIELD, Arms.quality(towns, t, Items.Kind.SHIELD)) - 1.0) \
			* minf(towns.tool_count(t, Items.Kind.SHIELD) / fighters, 1.0)
	var armour := minf(towns.tool_count(t, Items.Kind.ARMOUR) / fighters, 1.0)
	var metal_armour := minf(towns.metal_count(t, Items.Kind.ARMOUR) / fighters, armour)
	var made := Arms.quality(towns, t, Items.Kind.ARMOUR)
	arms *= 1.0 + (Arms.boost(ARMOUR, made) - 1.0) * (armour - metal_armour) + (Arms.boost(METAL_ARMOUR, made) - 1.0) * metal_armour
	return arms * _fed(towns, t)


## The share of critical blows (Arms.crit_rate) a town's people strike, on average, with
## its weapons as far as they go round its grown men, as _arms has them (clubs for the rest).
static func _town_crit(towns: Towns, t: int) -> float:
	var fighters := maxf(towns.men[t], 1.0)
	var swords := minf(towns.tool_count(t, Items.Kind.SWORD) / fighters, 1.0)
	var spears := minf(towns.tool_count(t, Items.Kind.SPEAR) / fighters, 1.0 - swords)
	return Arms.crit_rate(towns, t, Items.Kind.SWORD) * swords + Arms.crit_rate(towns, t, Items.Kind.SPEAR) * spears \
			+ Arms.CRIT * Arms.CLUB_HANDLING * (1.0 - swords - spears)


## The share of critical blows fighters strike, on average, each with the weapon they hold.
static func _crit_of(world: WorldData, fighters: PackedInt32Array) -> float:
	var people := world.people
	var total := 0.0
	var n := 0
	for i in fighters:
		if people.town[i] >= 0:
			total += Arms.crit_rate(world.towns, people.town[i], Items.kind_of(people.tool[i]))
			n += 1
	return total / n if n > 0 else Arms.CRIT * Arms.CLUB_HANDLING


## Of a blow's chance to kill, what gets through: `guard` of it, but all of the critical
## blows (`crit` of them), which strike past shields and armour.
static func _struck(guard: float, crit: float) -> float:
	return guard + (1.0 - guard) * crit


## How much a town's hunger weakens its fighters: down to 0.7 when starving.
static func _fed(towns: Towns, t: int) -> float:
	return lerpf(0.7, 1.0, clampf((towns.ration[t] - 0.5) / 0.4, 0.0, 1.0))


## How well a raider fights with the kit they carry (People.arm): their weapon (better of
## metal), shield and armour, each as well made as their town's stock of it (Arms).
static func _fighter(world: WorldData, i: int) -> float:
	var people := world.people
	var towns := world.towns
	var t := people.town[i]
	var held := people.tool[i]
	var arms := Arms.weapon_damage(towns, t, Items.kind_of(held), Items.is_metal(held))
	var kit := people.kit[i]
	if kit & People.KIT_SHIELD:
		arms *= Arms.boost(SHIELD, Arms.quality(towns, t, Items.Kind.SHIELD))
	if kit & People.KIT_ARMOUR:
		arms *= Arms.boost(METAL_ARMOUR if kit & People.KIT_METAL_ARMOUR else ARMOUR, Arms.quality(towns, t, Items.Kind.ARMOUR))
	return arms


## How much a fighter's kit (People.kit) cuts their chance of dying in a fight: their shield
## and armour, as well made as their town's (Arms).
static func _guard(world: WorldData, i: int) -> float:
	var towns := world.towns
	var t := world.people.town[i]
	var kit := world.people.kit[i]
	var guard := Arms.protection(SHIELD_GUARD, Arms.quality(towns, t, Items.Kind.SHIELD)) if kit & People.KIT_SHIELD else 1.0
	if kit & People.KIT_ARMOUR:
		guard *= Arms.protection(METAL_ARMOUR_GUARD if kit & People.KIT_METAL_ARMOUR else ARMOUR_GUARD,
				Arms.quality(towns, t, Items.Kind.ARMOUR))
	return guard


## The same for a town's defenders, on average: its shields and armour, as far as they go
## round its grown men.
static func _town_guard(towns: Towns, t: int) -> float:
	var fighters := maxf(towns.men[t], 1.0)
	var shields := minf(towns.tool_count(t, Items.Kind.SHIELD) / fighters, 1.0)
	var armour := minf(towns.tool_count(t, Items.Kind.ARMOUR) / fighters, 1.0)
	var metal_armour := minf(towns.metal_count(t, Items.Kind.ARMOUR) / fighters, armour)
	var made := Arms.quality(towns, t, Items.Kind.ARMOUR)
	return (1.0 - (1.0 - Arms.protection(SHIELD_GUARD, Arms.quality(towns, t, Items.Kind.SHIELD))) * shields) \
			* (1.0 - (1.0 - Arms.protection(ARMOUR_GUARD, made)) * (armour - metal_armour)
			- (1.0 - Arms.protection(METAL_ARMOUR_GUARD, made)) * metal_armour)


## How much harder a town's `raiders` fight on horseback: up to HORSEBACK, as far as its
## horses go round.
static func _horseback(towns: Towns, t: int, raiders: int) -> float:
	return 1.0 + (HORSEBACK - 1.0) * minf(towns.horses(t) / float(maxi(raiders, 1)), 1.0)


# --- Raids and fights --------------------------------------------------------------------------

## Raids an enemy, a hated neighbour or, when hungry, a neighbour it doesn't like, if the
## odds look good: the best target, by odds, the food there and nearness.
static func _raid(world: WorldData, t: int, day: int) -> void:
	var towns := world.towns
	var relations := world.relations
	if world.parties.is_out(t, Parties.Kind.RAID) or towns.men[t] < MIN_RAIDERS:
		return
	var hungry := Drives.hungry(world, t)
	var best := -1
	var best_score := 0.0
	var best_war := false
	for o in relations.acquaintances(t):
		if not _may_attack(world, t, o, day):
			continue
		var distance := PathFinder.distance(world, towns.home[t], towns.home[o])
		if distance > RAID_RANGE or _raiders(world, t, o) < MIN_RAIDERS:
			continue  # Too far, or across the water without the boats.
		var war := relations.at_war(t, o)
		if not war and relations.affinity(world, t, o, day) > (HUNGRY_GRUDGE if hungry else GRUDGE):
			continue
		var odds := raid_odds(world, t, o)
		if odds < (WAR_ODDS if war else RAID_ODDS):
			continue
		var score := odds * (1.0 + towns.food[o] / maxf(30.0 * towns.size[t], 1.0)) * (2.0 if war else 1.0) \
				/ (1.0 + distance / 10.0)
		if score > best_score:
			best_score = score
			best = o
			best_war = war
	if best < 0:
		return
	var chance := (WAR_RAID if best_war else (HUNGRY_RAID if hungry else GRUDGE_RAID)) \
			* Leanings.ready(world, t, Leanings.Choice.RAID)
	if _chance(world, t, day, _Roll.RAID) >= chance:
		return
	var raiders := _free_people(world, t, true, _raiders(world, t, best))
	if raiders.size() >= MIN_RAIDERS:
		world.parties.launch(world, t, best, Parties.Kind.RAID, raiders, Goods.FOOD, 0.0, day)


## Raiders of town `a` fall on the camp of town `d`: they fight its grown-ups who are about,
## and if they win carry off food. The dead, the grudges it leaves and the chronicle follow.
static func fight(world: WorldData, a: int, d: int, raiders: PackedInt32Array, day: int) -> void:
	var towns := world.towns
	var people := world.people
	var relations := world.relations
	var defenders := PackedInt32Array()
	var defence := 0.0
	for i in people.near(world, towns.home[d], towns.radius[d] + DEFEND_RANGE):
		if people.town[i] == d and not people.is_child(i, day) and people.sick[i] == 0:
			defenders.append(i)
			defence += 1.0 if people.male[i] and not people.is_elder(i, day) else DEFENDER_SHARE
	defence *= _arms(towns, d) * AT_HOME * Leaders.leads(world, d) * Walls.defence(world, d, a)
	# Each raider fights with the kit they carry (People.arm).
	var attack := 0.0
	for i in raiders:
		attack += _fighter(world, i)
	attack *= _fed(towns, a) * SURPRISE * _horseback(towns, a, raiders.size()) * Leaders.leads(world, a)
	var won := defence <= 0.0 or _chance(world, a * 977 + d, day, _Roll.FIGHT) < attack * attack / (attack * attack
			+ defence * defence)
	var raiders_lost := 0
	var raiders_crit := _crit_of(world, raiders)
	if defence > 0.0:
		var defenders_crit := _town_crit(towns, d)
		for i in raiders:
			if Towns._roll(world, i, day, _Roll.FALL) < KILL * defence / (attack + defence) * (WINNERS if won else LOSERS) \
					* _struck(_guard(world, i), defenders_crit):
				people.remove(world, i, People.Death.KILLED)
				raiders_lost += 1
	var defenders_lost := 0
	var guarded := _struck(_town_guard(towns, d), raiders_crit)
	for i in defenders:
		if Towns._roll(world, i, day, _Roll.FALL) < KILL * attack / (attack + defence) * (LOSERS if won else WINNERS) * guarded:
			people.remove(world, i, People.Death.KILLED)
			defenders_lost += 1
	var plunder := 0.0
	var loot := Vector2.ZERO
	var burned := ""
	var driven := ""
	if won:
		burned = towns.damage_camp(world, d, day)
		driven = towns.drive_off(world, d, a)
		var survivors := PackedInt32Array()
		for i in raiders:
			if people.town[i] == a:
				survivors.append(i)
		plunder = minf(towns.food[d] * PLUNDER, survivors.size() * Humans.LOAD)
		towns.food[d] -= plunder
		for i in survivors:
			people.carried[i] = plunder / survivors.size()
		if not survivors.is_empty():
			loot = towns.take_treasure(d, a, PLUNDER)  # And its gold and silver.
	# How it sits with each town's people, and with their ways (Leanings).
	Leaders.fought(world, a, won)
	Leaders.fought(world, d, not won)
	Leanings.feel(world, a if won else d, Leanings.Felt.WON)
	if towns.culture[a] != towns.culture[d]:
		Leanings.feel(world, d, Leanings.Felt.RAIDED)
	# The grudges it leaves.
	relations.adjust(d, a, Relations.Reason.RAIDED, RAIDED, MOST_RAIDED, 0.0, day)
	towns.raided[d] += 1  # It feels raided often enough to wall itself in (Towns._threatened).
	if defenders_lost > 0:
		relations.adjust(d, a, Relations.Reason.KILLED, KILLED * defenders_lost, MOST_KILLED, 0.0, day)
	if raiders_lost > 0:
		relations.adjust(a, d, Relations.Reason.KILLED, KILLED * raiders_lost, MOST_KILLED, 0.0, day)
	for friend in _friends(world, d):
		if friend != a and relations.knows(friend, a):
			relations.adjust(friend, a, Relations.Reason.ATTACKED_FRIENDS, ATTACKED_FRIENDS, MOST_ATTACKED_FRIENDS, 0.0, day)
	Realms.common_foe(world, d, a, false, day)
	relations.count_losses(a, d, raiders_lost, day)
	relations.count_losses(d, a, defenders_lost, day)
	# And the story.
	var dead := PackedStringArray()
	if defenders_lost > 0:
		dead.append("%d of %s" % [defenders_lost, towns.town_name[d]])
	if raiders_lost > 0:
		dead.append("%d %s" % [raiders_lost, "raider" if raiders_lost == 1 else "raiders"])
	var deaths := "" if dead.is_empty() else " %s %s killed." % [Towns._list(dead),
			"was" if defenders_lost + raiders_lost == 1 else "were"]
	var text: String
	var spoils := PackedStringArray(["carried off %d days of food" % roundi(plunder)])
	var treasure := Towns.treasure_text(loot)
	if not treasure.is_empty():
		spoils[0] += " and " + treasure
	if not driven.is_empty():
		spoils.append("drove off " + driven)
	if not burned.is_empty():
		spoils.append("burned " + burned)
	var came := "came across the water and fell on" if Towns.across_water(world, a, d) else "fell on"
	if not won:
		text = "%s drove off raiders from %s%s." % [towns.town_name[d], towns.town_name[a],
				", who had come across the water" if Towns.across_water(world, a, d) else ""]
	elif defence <= 0.0:
		text = "Raiders from %s %s %s while its people were away, and %s." % [towns.town_name[a], came,
				towns.town_name[d], Towns._list(spoils)]
	else:
		text = "Raiders from %s %s %s and %s." % [towns.town_name[a], came, towns.town_name[d], Towns._list(spoils)]
	world.chronicle.add(day, Chronicle.Kind.RAID, text + deaths, d)


## Whether town `t` may attack town `o`: it's still there, and not its ally, overlord or
## vassal, a fellow vassal of the same overlord, or under a truce with it.
static func _may_attack(world: WorldData, t: int, o: int, day: int) -> bool:
	var towns := world.towns
	if o == t or o >= towns.culture.size() or towns.culture[o] < 0:
		return false
	if towns.overlord[t] == o or towns.overlord[o] == t or (towns.overlord[t] >= 0 and towns.overlord[t] == towns.overlord[o]):
		return false
	return not world.relations.are_allies(t, o) and not world.relations.in_truce(t, o, day)


## A town's friends, who take an attack on it badly: its allies and its overlord.
static func _friends(world: WorldData, t: int) -> PackedInt32Array:
	var found := PackedInt32Array()
	var overlord := world.towns.overlord[t]
	if overlord >= 0:
		found.append(overlord)
	for o in world.relations.acquaintances(t):
		if world.relations.are_allies(t, o) and not found.has(o):
			found.append(o)
	return found


# --- War and peace -----------------------------------------------------------------------------

## Its rulers go to war over a feud: with a town it feels WAR_AFFINITY or worse about (sooner
## or later by their leanings, and later for a council, which must agree: see
## Leaders.grudge), that has wronged it, if it isn't too weak. At most one a month. Allies
## join in.
static func _declare_war(world: WorldData, t: int, day: int) -> void:
	var towns := world.towns
	var relations := world.relations
	for o in relations.acquaintances(t):
		if not _may_attack(world, t, o, day) or relations.at_war(t, o):
			continue
		if relations.affinity(world, t, o, day) > WAR_AFFINITY + Leaders.grudge(world, t) or not relations.wronged(t, o, day):
			continue
		if Realms.strength(world, t) < WAR_STRENGTH * Realms.strength(world, Realms.capital(towns, o)) \
				or PathFinder.distance(world, towns.home[t], towns.home[o]) > WAR_RANGE:
			continue
		relations.start_war(t, o, day)
		world.chronicle.add(day, Chronicle.Kind.WAR, "%s went to war with %s, who had wronged them." % [
				Leaders.ruler_said(world, t), _who(world, o)], t)
		_join_allies(world, t, o, day)
		return


## A strong chief demands tribute of a much weaker neighbour (see DEMAND_STRENGTH): the
## weakest near one, whose rulers submit or refuse, by their leanings (Leaders.submits), and
## are made war on.
static func _demand_tribute(world: WorldData, t: int, day: int) -> void:
	var towns := world.towns
	var relations := world.relations
	if towns.overlord[t] >= 0 or towns.at_war[t] or Leaders.rule(towns, t) != Leaders.Rule.CHIEF \
			or _chance(world, t, day, _Roll.DEMAND) >= DEMAND_CHANCE * Leanings.ready(world, t, Leanings.Choice.DEMAND):
		return
	var ours := Realms.strength(world, t)
	var best := -1
	var best_score := 0.0
	for o in relations.acquaintances(t):
		if towns.culture[o] < 0 or towns.overlord[o] >= 0 or relations.at_war(t, o) or not _may_attack(world, t, o, day):
			continue
		var distance := PathFinder.distance(world, towns.home[t], towns.home[o])
		if distance > DEMAND_RANGE or Towns.across_water(world, t, o):
			continue
		var theirs := Realms.strength(world, o)
		if ours < DEMAND_STRENGTH * theirs:
			continue
		var score := ours / maxf(theirs, 0.1) / (1.0 + distance / 10.0)
		if score > best_score:
			best_score = score
			best = o
	if best < 0:
		return
	Realms.common_foe(world, best, t, true, day)
	var theirs := Realms.strength(world, best)
	if Leaders.submits(world, best, theirs, ours, relations.affinity(world, best, t, day)):
		_become_vassal(world, best, t, day, "%s demanded tribute of %s, who submitted." % [
				Leaders.ruler_said(world, t), _who(world, best)])
		Leanings.feel(world, best, Leanings.Felt.BOWED)
		return
	Leanings.feel(world, best, Leanings.Felt.DEFIED)
	relations.start_war(t, best, day)
	world.chronicle.add(day, Chronicle.Kind.WAR, "%s refused to pay tribute to %s, who went to war with them." % [
			Leaders.ruler_said(world, best), Leaders.ruler_of(world, t)], t)
	_join_allies(world, t, best, day)


## A ruler's war of their own will, for land and power: a king's against a rival realm nearby
## (see RIVAL_STRENGTH), or an independent chief's against any independent town near enough
## (see AMBITION_CHANCE); the one they have the best odds against, nearest first, and the
## one that tempts them most. Their leanings decide (Leaders.ambition): how often they go to
## war, how much stronger than the enemy they want to be, and how little they must like
## them. A warlike ruler (Realms.FRONTIER_MARTIAL) goes to war with a weakened realm (under
## Realms.FRONTIER_COHESION) Realms.FRONTIER_WAR times as readily, and from as far as
## Realms.FRONTIER_RANGE: with its capital or any of its vassals, weighed against the whole
## realm, which comes to their defence. And any ruler goes to war the more readily for what
## their town lacks and for another's riches (see WANT and RICHES). What draws them to each
## town pulls on them (Motives), and the strongest pull is the reason the chronicle gives.
static func _border_war(world: WorldData, t: int, day: int) -> void:
	var towns := world.towns
	var relations := world.relations
	var kingdom := towns.kingdom_since[t] >= 0
	var will := Leaders.ambition(world, t)
	if towns.overlord[t] >= 0 or towns.at_war[t] or will.x <= 0.0:
		return
	var chance := (BORDER_WAR_CHANCE if kingdom else AMBITION_CHANCE) * will.x
	var lean := Leanings.vector(world, t)
	var frontier := lean[Leanings.Lean.MARTIAL] >= Realms.FRONTIER_MARTIAL
	var greed := exp(Leanings.weigh(lean, Leanings.Choice.RICHES))
	var kin := exp(Leanings.weigh(lean, Leanings.Choice.KIN_WAR))
	# What their town lacks: land, for its hungry or idle; the ore for its metal; wood.
	var land := Drives.land(world, t)
	var ore := towns.ore_lacked(world, t)
	var wood := towns.short_of_wood(t)
	var wanting := maxf(land, 1.0 if ore != WorldData.Ore.NONE or wood else 0.0)
	var roll := _chance(world, t, day, _Roll.BORDER)
	if roll >= chance * (Realms.FRONTIER_WAR if frontier else 1.0) * (1.0 + WANT * wanting) \
			* (1.0 + 2.0 * RICHES * greed) * maxf(kin, 1.0):
		return  # Nothing could tempt them this month.
	var reach := BORDER_RANGE if kingdom else AMBITION_RANGE
	var ours := Realms.strength(world, t)
	var motives := Motives.new()
	var best := -1
	var best_score := 0.0
	var best_why := -1
	for o in relations.acquaintances(t):
		if towns.culture[o] < 0 or relations.at_war(t, o) or not _may_attack(world, t, o, day) \
				or relations.affinity(world, t, o, day) >= will.z:
			continue
		var distance := PathFinder.distance(world, towns.home[t], towns.home[o])
		if distance > maxi(reach, Realms.FRONTIER_RANGE) or Towns.across_water(world, t, o):
			continue
		var capital := Realms.capital(towns, o)
		var weak := frontier and capital != t and towns.realm_id[capital] >= 0 \
				and Realms.cohesion(world, capital) < Realms.FRONTIER_COHESION and _may_attack(world, t, capital, day)
		# What draws them to it: its realm weakened; the land, or what it has that theirs
		# lacks; its riches; and whether it's of their own people.
		motives.clear()
		if weak:
			motives.pull(_Motive.WEAK, Realms.FRONTIER_WAR)
		var wants := land
		var why := _Motive.LAND
		var far := false  # Whether it's worth going further than for land.
		if ore != WorldData.Ore.NONE and towns.ore_kinds_near(world, o) & (1 << ore):
			wants = 1.0
			why = _Motive.ORE
			far = true
		elif wood and towns.has_woods(o):
			wants = 1.0
			why = _Motive.WOODS
			far = true
		motives.pull(why, 1.0 + WANT * wants)
		var riches := Drives.riches(world, o)
		motives.pull(_Motive.RICHES, 1.0 + RICHES * riches * greed)
		if towns.culture[o] == towns.culture[t]:
			motives.pull(_Motive.KIN, kin, KIN_TOLD)
		var tempt := motives.total()
		if roll >= chance * tempt:
			continue
		var drawn := wants > 0.0 or riches > 0.0
		if not weak and not drawn and (towns.overlord[o] >= 0 or (kingdom and towns.vassal_count[o] == 0)):
			continue  # Ambition alone looks to a rival realm (a king's), or an independent town.
		if distance > reach and not weak and not far and riches <= 0.0:
			continue
		var theirs := Realms.strength(world, capital)
		if ours < will.y * theirs:
			continue
		var score := ours / maxf(theirs, 0.1) / (1.0 + distance / 20.0) * tempt
		if score > best_score:
			best_score = score
			best = o
			best_why = motives.strongest()  # The chronicle tells what drew them most.
	if best < 0:
		return
	relations.start_war(t, best, day)
	var ruler := Leaders.ruler_said(world, t)
	var named := Leaders.ruler_of(world, t)
	var after := named + "," if named.contains(", ") else named  # Within a sentence, after what drew them.
	var text: String
	match best_why:
		_Motive.WEAK:
			if towns.overlord[best] >= 0:
				text = "%s went to war with %s, seeing %s weakened." % [ruler, towns.town_name[best],
						Realms.realm_name(world, towns.overlord[best])]
			else:
				text = "%s went to war with %s, seeing it weakened." % [ruler, Realms.realm_name(world, best)]
		_Motive.LAND:
			text = "Hungry for land, %s went to war with %s." % [after, _who(world, best)]
		_Motive.ORE:
			var metal := WorldData.ORE_NAMES[ore]
			text = "Short of %s, %s went to war with %s for the %s near it." % [metal, after, _who(world, best), metal]
		_Motive.WOODS:
			text = "Short of wood, %s went to war with %s for its woods." % [after, _who(world, best)]
		_Motive.RICHES:
			var found := towns.riches_near(world, best)
			var riches := ("gold and silver" if found == Towns.FOUND_GOLD | Towns.FOUND_SILVER else "gold"
					if found == Towns.FOUND_GOLD else "silver") if found != 0 else "treasure"
			text = "%s went to war with %s for its %s." % [ruler, _who(world, best), riches]
		_Motive.KIN:
			text = "Heedless of kinship, %s went to war with %s." % [after, _who(world, best)]
		_:
			if kingdom:
				text = "%s went to war with %s over the lands between them." % [ruler, Realms.realm_name(world, best)]
			else:
				text = "%s went to war with %s for the land between them." % [ruler, _who(world, best)]
	world.chronicle.add(day, Chronicle.Kind.WAR, text, t)
	_join_allies(world, t, best, day)


## Now that `a` and `b` are at war, each side's friends (allies, and overlords defending
## their vassals) join it, unless they like the other side.
static func _join_allies(world: WorldData, a: int, b: int, day: int) -> void:
	var towns := world.towns
	var relations := world.relations
	for side in [[a, b], [b, a]]:
		var us: int = side[0]
		var them: int = side[1]
		for friend in _friends(world, us):
			if friend == them or towns.culture[friend] < 0 or relations.at_war(friend, them) \
					or not _may_attack(world, friend, them, day) or not relations.knows(friend, them) \
					or relations.affinity(world, friend, them, day) >= JOIN_LIMIT:
				continue
			relations.start_war(friend, them, day)
			world.chronicle.add(day, Chronicle.Kind.WAR, "%s joined %s's war against %s." % [towns.town_name[friend],
					towns.town_name[us], towns.town_name[them]], friend)


## The wars a town began: the beaten side gives in, or weary sides make peace.
@warning_ignore("integer_division")
static func _wars(world: WorldData, t: int, day: int) -> void:
	var relations := world.relations
	for k in range(relations.war_a.size() - 1, -1, -1):
		if k >= relations.war_a.size() or relations.war_a[k] != t:
			continue
		var b := relations.war_b[k]
		var ours := Realms.strength(world, t)
		var theirs := Realms.strength(world, b)
		if theirs < SURRENDER * ours and relations.war_losses_b[k] > 0:
			_give_in(world, k, b, t, day)
		elif ours < SURRENDER * theirs and relations.war_losses_a[k] > 0:
			_give_in(world, k, t, b, day)
		elif (day - relations.war_since[k]) / WorldData.DAYS_PER_MONTH >= PEACE_MONTHS \
				and (day - relations.war_last_raid[k] >= WEARY_DAYS
				or (relations.war_losses_a[k] >= WEARY_LOSSES and relations.war_losses_b[k] >= WEARY_LOSSES)) \
				and _chance(world, t * 31 + b, day, _Roll.PEACE) < PEACE_CHANCE * maxf(Leanings.ready(world, t,
				Leanings.Choice.PEACE), Leanings.ready(world, b, Leanings.Choice.PEACE)):
			_make_peace(world, k, day)
		if world.towns.culture[t] < 0:
			return


## The beaten side of war `k` gives in: a small one is taken in by the victor, a bigger
## one becomes its vassal, with a truce.
static func _give_in(world: WorldData, k: int, loser: int, victor: int, day: int) -> void:
	var towns := world.towns
	world.relations.end_war(k, day, 0)
	Leanings.feel(world, victor, Leanings.Felt.WON)
	if towns.size[loser] < ABSORB_SIZE or towns.size[loser] < ABSORB_SHARE * towns.size[victor]:
		absorb(world, loser, victor, day)
		return
	_become_vassal(world, loser, victor, day, "%s submitted to %s, and will pay them tribute." % [
			towns.town_name[loser], towns.town_name[victor]])
	if towns.overlord[loser] >= 0:
		world.relations.truces[Relations.key(loser, towns.overlord[loser])] = day + TRUCE_YEARS * WorldData.DAYS_PER_YEAR


## Town `t` is taken in by town `by`: its people, its stores, its tools and its herds join
## it.
static func absorb(world: WorldData, t: int, by: int, day: int) -> void:
	var towns := world.towns
	var people := world.people
	var joining := people.members(t)
	for i in joining:
		people.change_town(world, i, by)
		people.job[i] = Towns.Job.NONE
		people.task[i] = People.Task.MOVE
		people.target[i] = towns.home[by]
		people.carried[i] = 0.0
	towns.food[by] += towns.food[t]
	towns.wood[by] += towns.wood[t]
	towns.stone[by] += towns.stone[t]
	towns.clay[by] += towns.clay[t]
	towns.merge_tools(t, by)
	towns.hand_over_herds(world, t, by)
	var text := "%s took in the last %d of %s, who could fight no more." % [towns.town_name[by], joining.size(),
			_who(world, t)]
	if towns.realm_id[t] >= 0:
		Annals.tell(world, day, Chronicle.Kind.ABSORBED, text, by, towns.realm_id[t])  # A realm's capital.
		world.history.fall(world, t, day, "was taken in by " + towns.town_name[by])
	else:
		world.chronicle.add(day, Chronicle.Kind.ABSORBED, text, by)
	towns._end(world, t, day, false)


## Town `v` becomes the vassal of town `overlord` (or of its overlord, if it has one: a realm
## is never deeper than a capital and its vassals): it will pay tribute, and resents it. If
## `v` ruled a realm, it falls (Realms.fall); if `overlord` didn't, one begins (History). The
## annals tell of either, but for a kingdom's fall, which Realms.fall tells of.
static func _become_vassal(world: WorldData, v: int, overlord: int, day: int, text: String) -> void:
	var towns := world.towns
	overlord = Realms.capital(towns, overlord)
	if overlord == v:
		return
	var fallen := towns.realm_id[v] if towns.kingdom_since[v] < 0 else -1
	Realms.fall(world, v, overlord, day)
	towns.overlord[v] = overlord
	# Its own vassals go free.
	for o in towns.culture.size():
		if towns.overlord[o] == v:
			towns.overlord[o] = -1
	var begun := -1
	if towns.realm_id[overlord] < 0:
		begun = world.history.begin(world, overlord, day)
	world.relations.adjust(v, overlord, Relations.Reason.TRIBUTE, TRIBUTE, MOST_TRIBUTE, 0.0, day)
	world.relations.drop(v, overlord, Relations.Reason.ALLIES)  # No longer equals.
	var war := world.relations.war_between(v, overlord)
	if war >= 0:
		world.relations.end_war(war, day, 0)
	if text.is_empty():
		return
	if fallen >= 0 or begun >= 0:
		Annals.tell(world, day, Chronicle.Kind.VASSAL, text, v, fallen if fallen >= 0 else begun)
	else:
		world.chronicle.add(day, Chronicle.Kind.VASSAL, text, v)


## War `k` ends in peace, and a truce. So do its sides' allies' wars with the other side,
## and those allies feel closer for having fought side by side.
static func _make_peace(world: WorldData, k: int, day: int) -> void:
	var relations := world.relations
	var a := relations.war_a[k]
	var b := relations.war_b[k]
	relations.end_war(k, day, TRUCE_YEARS * WorldData.DAYS_PER_YEAR)
	for side in [[a, b], [b, a]]:
		var us: int = side[0]
		var them: int = side[1]
		for friend in _friends(world, us):
			var theirs := relations.war_between(friend, them)
			if theirs >= 0:
				relations.end_war(theirs, day, TRUCE_YEARS * WorldData.DAYS_PER_YEAR)
				relations.adjust(us, friend, Relations.Reason.FOUGHT_TOGETHER, FOUGHT_TOGETHER, 0.0, FOUGHT_TOGETHER, day)
	world.chronicle.add(day, Chronicle.Kind.PEACE, "%s and %s made peace." % [world.towns.town_name[a],
			world.towns.town_name[b]], a)


## A town hard pressed in a war, with no overlord, puts itself under the protection of a
## stronger friend, who joins the war.
static func _seek_protection(world: WorldData, t: int, day: int) -> void:
	var towns := world.towns
	var relations := world.relations
	if towns.overlord[t] >= 0 or Leanings.of(world, t, Leanings.Lean.HIERARCHY) <= TOO_PROUD:
		return  # A vassal already, or too proud to become one.
	for enemy in relations.enemies(t):
		var theirs := strength(world, enemy)
		if strength(world, t) >= HARD_PRESSED * theirs:
			continue
		var best := -1
		var best_strength := theirs
		for o in relations.acquaintances(t):
			if o == enemy or towns.culture[o] < 0 or relations.at_war(t, o) or towns.overlord[o] >= 0 \
					or not _may_attack(world, o, enemy, day) or not relations.knows(o, enemy) \
					or relations.affinity(world, t, o, day) < PROTECTOR_AFFINITY or relations.affinity(world, o, t, day) < 0.0:
				continue
			var theirs_too := strength(world, o)
			if theirs_too > best_strength:
				best_strength = theirs_too
				best = o
		if best < 0:
			continue
		_become_vassal(world, t, best, day, "Hard pressed by %s, %s put themselves under the protection of %s." % [
				towns.town_name[enemy], towns.town_name[t], towns.town_name[best]])
		Leanings.feel(world, t, Leanings.Felt.BOWED)
		if not relations.at_war(best, enemy):
			relations.start_war(best, enemy, day)
			world.chronicle.add(day, Chronicle.Kind.WAR, "%s joined %s's war against %s." % [towns.town_name[best],
					towns.town_name[t], towns.town_name[enemy]], best)
		return


# --- Vassals -----------------------------------------------------------------------------------

## A vassal sends its overlord tribute each season, or rises against it once it hates it
## and feels strong enough, as its realm's cohesion has it (Realms). Far from the throne, it
## comes to resent its overlord (Realms.reach); and as its realm falls apart, it may break
## away (Realms.break_away).
static func _serve_overlord(world: WorldData, t: int, day: int) -> void:
	var towns := world.towns
	var relations := world.relations
	var overlord := towns.overlord[t]
	if overlord < 0:
		return
	if towns.culture[overlord] < 0:
		towns.overlord[t] = -1
		return
	Realms.reach(world, t, overlord, day)
	if Realms.break_away(world, t, overlord, day):
		return  # Its realm falling apart.
	var held := Realms.cohesion(world, overlord)
	var ours := strength(world, t)
	if relations.affinity(world, t, overlord, day) <= Realms.rebel_affinity(held) and not relations.in_truce(t, overlord, day) \
			and ours >= Realms.rebel_strength(held, Leanings.ready(world, t, Leanings.Choice.REBEL)) * strength(world, overlord) \
			and ours >= SURRENDER * (Realms.strength(world, overlord) - Realms.levy_share(world, overlord) * ours):
		towns.overlord[t] = -1
		relations.start_war(t, overlord, day)
		Annals.tell(world, day, Chronicle.Kind.REBELLION, "%s rose against %s, and would pay them tribute no more." % [
				towns.town_name[t], towns.town_name[overlord]], t, towns.realm_id[overlord])
		Realms.rose(world, t, overlord, day)
		Leanings.feel(world, t, Leanings.Felt.DEFIED)
		_join_allies(world, t, overlord, day)
		return
	if (world.month() + t) % 3 != 1:
		return  # Once a season.
	var amount := TRIBUTE_SHARE * Realms.hold(world, overlord) * maxf(towns.food[t] - TRIBUTE_KEEPS * towns.size[t], 0.0)
	if amount < 5.0:
		return
	towns.food[t] -= amount
	var bearers := _free_people(world, t, false, clampi(ceili(amount / Humans.LOAD), 1, 3))
	if bearers.is_empty() or world.parties.is_out(t, Parties.Kind.TRIBUTE) \
			or PathFinder.distance(world, towns.home[t], towns.home[overlord]) > TRIBUTE_RANGE \
			or (Towns.across_water(world, t, overlord) and towns.free_boats(t) < bearers.size()):
		deliver_tribute(world, t, overlord, amount, day)  # By other hands.
	else:
		world.parties.launch(world, t, overlord, Parties.Kind.TRIBUTE, bearers, Goods.FOOD, amount, day)


## Tribute from vassal `v` reaches its overlord.
static func deliver_tribute(world: WorldData, v: int, overlord: int, amount: float, day: int) -> void:
	world.towns.food[overlord] += amount
	world.towns.take_treasure(v, overlord, TRIBUTE_SHARE * Realms.hold(world, overlord))  # And a share of its treasure.
	world.relations.adjust(v, overlord, Relations.Reason.TRIBUTE, TRIBUTE_GROWTH, MOST_TRIBUTE, 0.0, day)


# --- Alliances ---------------------------------------------------------------------------------

## Alliances that have soured fall apart; and a town allies with a friend against an enemy
## they share, at most one a month. A new ally joins the town's war with that enemy.
static func _alliances(world: WorldData, t: int, day: int) -> void:
	var towns := world.towns
	var relations := world.relations
	var foes := relations.enemies(t)
	for o in relations.acquaintances(t):
		if relations.are_allies(t, o):
			if relations.affinity(world, t, o, day) < 0.0 or relations.affinity(world, o, t, day) < 0.0:
				relations.drop(t, o, Relations.Reason.ALLIES)
				world.chronicle.add(day, Chronicle.Kind.ALLIANCE, "The alliance between %s and %s fell apart." % [
						towns.town_name[t], towns.town_name[o]], t)
		elif towns.culture[o] >= 0 and relations.affinity(world, t, o, day) <= ENEMY and not foes.has(o):
			foes.append(o)
	if foes.is_empty():
		return
	for p in relations.acquaintances(t):
		if towns.culture[p] < 0 or foes.has(p) or relations.are_allies(t, p) or relations.at_war(t, p) \
				or relations.affinity(world, t, p, day) < ALLY_AFFINITY or relations.affinity(world, p, t, day) < ALLY_AFFINITY:
			continue
		for enemy in foes:
			if enemy == p or not (relations.at_war(p, enemy) or (relations.knows(p, enemy)
					and relations.affinity(world, p, enemy, day) <= SHARED_ENEMY)):
				continue
			relations.hold(t, p, Relations.Reason.ALLIES, ALLIES, day)
			world.chronicle.add(day, Chronicle.Kind.ALLIANCE, "%s and %s became allies against %s." % [towns.town_name[t],
					towns.town_name[p], towns.town_name[enemy]], t)
			if relations.at_war(t, enemy) and not relations.at_war(p, enemy) and _may_attack(world, p, enemy, day):
				relations.start_war(p, enemy, day)
				world.chronicle.add(day, Chronicle.Kind.WAR, "%s joined %s's war against %s." % [towns.town_name[p],
						towns.town_name[t], towns.town_name[enemy]], p)
			return


# --- Trade -------------------------------------------------------------------------------------

## Now and then (TRADE_CHANCE), a town with something to spare sends traders with some of it
## to a friendly neighbour (trade_partner).
static func _trade(world: WorldData, t: int, day: int) -> void:
	var towns := world.towns
	if Caravans.maybe_send(world, t, day):
		return  # A prosperous town sends a caravan in place of a pair of traders.
	if world.parties.is_out(t, Parties.Kind.TRADE) \
			or _chance(world, t, day, _Roll.TRADE) >= TRADE_CHANCE * Leanings.ready(world, t, Leanings.Choice.TRADE):
		return
	var offer := -1
	var most := 10.0
	for g in Goods.size():
		var worth := spare(world, t, g) * WORTH[g]
		if worth > most:
			most = worth
			offer = g
	if offer < 0:
		return
	var partner := trade_partner(world, t, offer, day)
	if partner < 0:
		return
	var traders := _free_people(world, t, false, mini(2, towns.free_boats(t)) if Towns.across_water(world, t, partner)
			else 2)
	if traders.is_empty():
		return
	var amount := minf(spare(world, t, offer) * OFFER_SHARE, traders.size() * CARRY[offer])
	_add_goods(towns, t, offer, -amount)
	world.parties.launch(world, t, partner, Parties.Kind.TRADE, traders, offer, amount, day)


## The friendly neighbour town `t` would send traders with `offer` to: the one within reach
## that lacks it most, or has most to give back, the nearer the better; a trading hub more
## readily (Humans.HUB_DRAW). -1 if there's none.
static func trade_partner(world: WorldData, t: int, offer: int, day: int) -> int:
	var towns := world.towns
	var relations := world.relations
	var partner := -1
	var best := 0.0
	for p in relations.acquaintances(t):
		if towns.culture[p] < 0 or relations.at_war(t, p) or relations.affinity(world, t, p, day) < TRADE_AFFINITY \
				or relations.affinity(world, p, t, day) < TRADE_AFFINITY:
			continue
		var distance := PathFinder.distance(world, towns.home[t], towns.home[p])
		if distance > TRADE_RANGE or (Towns.across_water(world, t, p) and towns.free_boats(t) < 1):
			continue  # Too far, or across the water without a boat.
		var wants := maxf(1.0 - _abundance(world, p, offer), 0.0)
		var gives := 0.0
		for g in Goods.size():
			if g != offer:
				gives = maxf(gives, spare(world, p, g) * WORTH[g])
		var score := (2.0 * wants + minf(gives / 100.0, 1.0)) / (1.0 + distance / 20.0)
		if towns.is_hub(p):
			score *= Humans.HUB_DRAW
		if score > best:
			best = score
			partner = p
	return partner


## Traders from town `a` reach town `p` with `amount` of `goods`, and take back as much
## worth of what `a` lacks and `p` can spare, or else of what `p` has most to spare. At a
## trading hub, its market keeps Humans.HUB_DUES of what they bring, and they take back worth
## for the rest.
static func exchange(world: WorldData, a: int, p: int, goods: int, amount: float, day: int) -> void:
	var towns := world.towns
	var relations := world.relations
	_add_goods(towns, p, goods, amount)
	var back := -1
	var best := 0.0
	for g in Goods.size():
		if g == goods:
			continue
		var worth := spare(world, p, g) * WORTH[g] * (3.0 if _abundance(world, a, g) < 1.0 else 1.0)
		if worth > best:
			best = worth
			back = g
	var got := 0.0
	if back >= 0:
		var dues := Humans.HUB_DUES if towns.is_hub(p) else 0.0
		got = minf(amount * (1.0 - dues) * WORTH[goods] / WORTH[back], spare(world, p, back))
		_add_goods(towns, p, back, -got)
		_add_goods(towns, a, back, got)
	var first := not relations.has(a, p, Relations.Reason.TRADED)
	relations.adjust(a, p, Relations.Reason.TRADED, TRADED, 0.0, MOST_TRADED, day)
	Leanings.feel(world, a, Leanings.Felt.TRADED)
	Leanings.feel(world, p, Leanings.Felt.TRADED)
	if first:
		var bringing := "%s for %s" % [GOODS_NAMES[goods], GOODS_NAMES[back]] if back >= 0 else "gifts of " + GOODS_NAMES[goods]
		world.chronicle.add(day, Chronicle.Kind.TRADE, "%s began to trade with %s, bringing %s." % [towns.town_name[a],
				_who(world, p), bringing], a)


## How much of a good a town has beyond what it needs (SPARE times it), or 0.
static func spare(world: WorldData, t: int, goods: int) -> float:
	return maxf(_stock(world.towns, t, goods) - SPARE * _need(world, t, goods), 0.0)


## How much of a good a town has, against what it needs.
static func _abundance(world: WorldData, t: int, goods: int) -> float:
	return _stock(world.towns, t, goods) / maxf(_need(world, t, goods), 1.0)


## What a town needs of a good: a month's food, a winter's firewood, and for a homestead
## enough stone and clay for a building or two.
static func _need(world: WorldData, t: int, goods: int) -> float:
	var towns := world.towns
	match goods:
		Goods.FOOD:
			return 30.0 * towns.size[t]
		Goods.WOOD:
			return towns.winter_wood(t)
		Goods.CHARCOAL:
			return towns.charcoal_needed(t)
	return 12.0 if towns.settled[t] else 0.0


static func _stock(towns: Towns, t: int, goods: int) -> float:
	match goods:
		Goods.FOOD:
			return towns.food[t]
		Goods.WOOD:
			return towns.wood[t]
		Goods.STONE:
			return towns.stone[t]
		Goods.CHARCOAL:
			return towns.charcoal[t]
	return towns.clay[t]


static func _add_goods(towns: Towns, t: int, goods: int, amount: float) -> void:
	match goods:
		Goods.FOOD:
			towns.food[t] = maxf(towns.food[t] + amount, 0.0)
		Goods.WOOD:
			towns.wood[t] = maxf(towns.wood[t] + amount, 0.0)
		Goods.STONE:
			towns.stone[t] = maxf(towns.stone[t] + amount, 0.0)
		Goods.CLAY:
			towns.clay[t] = maxf(towns.clay[t] + amount, 0.0)
		Goods.CHARCOAL:
			towns.charcoal[t] = maxf(towns.charcoal[t] + amount, 0.0)


# --- Helpers -----------------------------------------------------------------------------------

## Up to `most` of a town's grown people (only men, if `men`) within GATHER_RANGE tiles of
## its camp, resting or at work there (they leave it), nearest first.
static func _free_people(world: WorldData, t: int, men: bool, most: int) -> PackedInt32Array:
	var people := world.people
	var day := world.day
	var found := PackedInt32Array()
	var home := world.towns.home[t]
	for reach in [1, GATHER_RANGE]:
		for i in people.near(world, home, reach):
			if found.size() >= most:
				return found
			if people.town[i] != t or people.is_child(i, day) or people.is_elder(i, day) or (men and not people.male[i]) \
					or found.has(i) or Towns.is_party_job(people.job[i]) or people.sick[i] != 0 \
				or people.job[i] == Towns.Job.GUARD:
				continue
			var task := people.task[i]
			if task == People.Task.REST or task == People.Task.GO or task == People.Task.WORK:
				found.append(i)
	return found


## "Ostra of the Kavari".
static func _who(world: WorldData, t: int) -> String:
	return "%s of the %s" % [world.towns.town_name[t], world.cultures.people_name(world.towns.culture[t])]


static func _chance(world: WorldData, t: int, day: int, what: int) -> float:
	return Towns._roll(world, 1000003 + t, day, what)
