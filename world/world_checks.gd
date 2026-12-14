class_name WorldChecks
extends RefCounted
## Checks that a world's bookkeeping holds together, for debugging long runs (FastForward
## runs them once a year). A problem here means some rule changed one list and forgot
## another, which a long run would otherwise only show much later, if at all.
##
## - Each town's count of its people and of its sick matches its people (and of its
##   children and grown men, near enough: those drift a little between the yearly recounts,
##   when someone dies before their birthday's monthly check).
## - Every person belongs to a town there is, stands on the map, and is sick with a
##   sickness there is.
## - Stores (treasure among them) are numbers, and not below nothing; a town has no more
##   metal tools of a kind than tools of it, and has found only gold and silver.
## - Leaders, shamans, faiths, houses, overlords and sicknesses are ones there are.
## - Each town builds in two to four rings round its fire, and its unrest, cheer, share out
##   of work, and skill and quality at making arms are in bounds; and it knows the fragile
##   techs its techs need (Knowledge.FRAGILE, FRAGILE_MORE), since a town forgets what needs
##   one first, and has forgotten only fragile techs, none of which it knows.
## - Parties, wars, armies, roads being built, buildings going up and tame herds belong to
##   towns there are; the towns under siege are those an army is besieging; and every
##   soldier at or on the way to their post is in an army, and in only one.
## - Ships belong to towns there are, and everyone aboard a ship is in its crew, and in no
##   other's. (Someone who has left a crew is dropped from it the next day: see Ships.)
## - Every realm's capital carries its number (History), and has no overlord; every
##   overlord is a realm's capital; a realm stands while its capital does; and its cohesion
##   and glory are in bounds, the house on its throne is one there is, and any throne it
##   claims is a realm's there has been.
## - Each people has its ways (Cultures): drift within Leanings.MOST_DRIFT, and what it has
##   felt this year, none of it less than nothing; and its tongue (Names), on its way to its
##   next sound change. Each house was founded among a people there is.
## - What's remembered of burned and ruined buildings (WorldData.remains) is of tiles that are
##   still burned or ruined, and a damaged building remembers one that's damaged into it.

## The most problems listed: past this, the rest are counted.
const MOST := 20


## What's wrong with a world, in words; empty if nothing.
@warning_ignore("integer_division")
static func problems(world: WorldData) -> PackedStringArray:
	var found := PackedStringArray()
	var people := world.people
	var towns := world.towns
	var n := towns.culture.size()
	var day := world.day
	var tiles := world.terrain.size()
	var sizes := PackedInt32Array()
	sizes.resize(n)
	var sick := PackedInt32Array()
	sick.resize(n)
	var children := PackedInt32Array()
	children.resize(n)
	var men := PackedInt32Array()
	men.resize(n)
	var extra := 0
	for i in people.town.size():
		var t := people.town[i]
		if t < 0:
			continue
		if t >= n or towns.culture[t] < 0:
			extra += _add(found, "%s (person %d) belongs to town %d, which is no more" % [people.names[i], i, t])
			continue
		sizes[t] += 1
		if people.sick[i] != 0:
			sick[t] += 1
			if people.sick[i] > Diseases.Kind.size():
				extra += _add(found, "%s is sick with sickness %d, which there isn't" % [people.names[i], people.sick[i] - 1])
		if people.is_child(i, day):
			children[t] += 1
		elif people.is_man(i, day):
			men[t] += 1
		if people.tile[i] < 0 or people.tile[i] >= tiles:
			extra += _add(found, "%s stands off the map (tile %d)" % [people.names[i], people.tile[i]])
	var houses := world.houses.size()
	var faiths := world.faiths.count()
	if towns.known_more.size() != n or towns.forgotten_more.size() != n:
		_add(found, "%d towns, but %d know more techs and %d forgot more" % [n, towns.known_more.size(),
				towns.forgotten_more.size()])
		return found
	if towns.founded_for.size() != n or towns.hub.size() != n:
		_add(found, "%d towns, but %d were founded for something and %d are or aren't hubs" % [n,
				towns.founded_for.size(), towns.hub.size()])
		return found
	for t in n:
		if towns.culture[t] < 0:
			continue
		var name := towns.town_name[t]
		if towns.size[t] != sizes[t]:
			extra += _add(found, "%s counts %d people, but has %d" % [name, towns.size[t], sizes[t]])
		if towns.sick_count[t] != sick[t]:
			extra += _add(found, "%s counts %d sick, but has %d" % [name, towns.sick_count[t], sick[t]])
		var slack := 2 + sizes[t] / 20
		if absi(towns.children[t] - children[t]) > slack or absi(towns.men[t] - men[t]) > slack:
			extra += _add(found, "%s counts %d children and %d grown men, but has %d and %d" % [name, towns.children[t],
					towns.men[t], children[t], men[t]])
		for kind in Items.Kind.size():
			var k := t * Items.Kind.size() + kind
			if towns.metal_items[k] > towns.items[k] or towns.metal_in_use[k] > towns.in_use[k]:
				extra += _add(found, "%s has %d metal %s of %d, %d of %d in use" % [name, towns.metal_items[k],
						Items.PLURALS[kind], towns.items[k], towns.metal_in_use[k], towns.in_use[k]])
		for store: float in [towns.food[t], towns.wood[t], towns.stone[t], towns.clay[t], towns.metals[t * 3],
				towns.metals[t * 3 + 1], towns.metals[t * 3 + 2], towns.gold[t], towns.silver[t]]:
			if is_nan(store) or store < -0.001:
				extra += _add(found, "%s has %s in store" % [name, str(store)])
		if towns.found[t] & ~(Towns.FOUND_GOLD | Towns.FOUND_SILVER):
			extra += _add(found, "%s has found %d" % [name, towns.found[t]])
		if is_nan(towns.ration[t]) or towns.ration[t] < 0.0 or towns.ration[t] > 1.001:
			extra += _add(found, "%s's ration is %s" % [name, str(towns.ration[t])])
		if towns.leader[t] >= people.town.size() or towns.shaman[t] >= people.town.size():
			extra += _add(found, "%s's leader or shaman is no one (%d, %d)" % [name, towns.leader[t], towns.shaman[t]])
		if towns.faith[t] < -1 or towns.faith[t] >= faiths:
			extra += _add(found, "%s follows faith %d, which there isn't" % [name, towns.faith[t]])
		if towns.ruling_house[t] < -1 or towns.ruling_house[t] >= houses:
			extra += _add(found, "%s is ruled by house %d, which there isn't" % [name, towns.ruling_house[t]])
		if towns.tomb_owed[t] < -1 or towns.tomb_owed[t] >= houses:
			extra += _add(found, "%s owes house %d a tomb, which there isn't" % [name, towns.tomb_owed[t]])
		if towns.disease[t] < -1 or towns.disease[t] >= Diseases.Kind.size():
			extra += _add(found, "%s has sickness %d going round, which there isn't" % [name, towns.disease[t]])
		if towns.founded_for[t] >= Towns.Founding.size() or towns.hub[t] > 1 or (towns.hub[t] == 1 and not towns.settled[t]):
			extra += _add(found, "%s was founded for %d, and is trading hub %d settled %d" % [name, towns.founded_for[t],
					towns.hub[t], towns.settled[t]])
		var known := towns.known[t]
		var known_more := towns.known_more[t]
		for tech in Knowledge.Tech.size():
			var fragile := Knowledge.NEEDS[tech] & Knowledge.FRAGILE
			var fragile_more := Knowledge.NEEDS_MORE[tech] & Knowledge.FRAGILE_MORE
			if Knowledge.has(known, known_more, tech) \
					and (known & fragile != fragile or known_more & fragile_more != fragile_more):
				extra += _add(found, "%s knows %s, but has forgotten a fragile tech it needs" % [
						name, Knowledge.NAMES[tech]])
				break
		var forgotten := towns.forgotten[t]
		var forgotten_more := towns.forgotten_more[t]
		if forgotten & ~Knowledge.FRAGILE or forgotten & known or forgotten_more & ~Knowledge.FRAGILE_MORE \
				or forgotten_more & known_more:
			extra += _add(found, "%s has forgotten techs %d and %d, but knows %d and %d" % [name, forgotten,
					forgotten_more, known, known_more])
		var lord := towns.overlord[t]
		if lord >= n or (lord >= 0 and towns.culture[lord] < 0):
			extra += _add(found, "%s pays tribute to town %d, which is no more" % [name, lord])
		if towns.home[t] < 0 or towns.home[t] >= tiles:
			extra += _add(found, "%s's camp is off the map (tile %d)" % [name, towns.home[t]])
		if towns.radius[t] < Towns.BASE_RADIUS or towns.radius[t] > Roads.MOST_RADIUS:
			extra += _add(found, "%s builds in %d rings" % [name, towns.radius[t]])
		for share: float in [towns.unrest[t] / 100.0, towns.cheer[t] / 100.0, towns.out_of_work[t]]:
			if is_nan(share) or share < 0.0 or share > 1.0:
				extra += _add(found, "%s's unrest, cheer or share out of work is out of bounds (%s, %s, %s)" % [name,
						str(towns.unrest[t]), str(towns.cheer[t]), str(towns.out_of_work[t])])
				break
		for k in Arms.KINDS.size():
			var skill := towns.arms_skill[t * Arms.KINDS.size() + k]
			var made := towns.arms_quality[t * Arms.KINDS.size() + k]
			if is_nan(skill) or is_nan(made) or skill < 0.0 or skill > 1.0 or made < 0.0 or made > 1.0:
				extra += _add(found, "%s's skill or quality at making %s is out of bounds (%s, %s)" % [name,
						Items.PLURALS[Arms.KINDS[k]], str(skill), str(made)])
				break
		for kept: float in [towns.wood[t], towns.charcoal[t], towns.tallow[t], towns.oil[t]]:
			if is_nan(kept) or kept < 0.0:
				extra += _add(found, "%s has %s logs of firewood, %s loads of charcoal, %s of tallow and %s of oil" % [
						name, str(towns.wood[t]), str(towns.charcoal[t]), str(towns.tallow[t]), str(towns.oil[t])])
				break
		if towns.idle_asks[t] > towns.asks[t]:
			extra += _add(found, "%s has more of its asks for work finding none (%d) than asks (%d)" % [name,
					towns.idle_asks[t], towns.asks[t]])
	var parties := world.parties
	for k in parties.count():
		for t: int in [parties.from[k], parties.to[k]]:
			if t >= n or towns.culture[t] < 0:
				extra += _add(found, "a party from town %d to town %d, one of which is no more" % [parties.from[k], parties.to[k]])
	var relations := world.relations
	for k in relations.war_a.size():
		for t: int in [relations.war_a[k], relations.war_b[k]]:
			if t >= n or towns.culture[t] < 0:
				extra += _add(found, "a war between towns %d and %d, one of which is no more" % [relations.war_a[k],
						relations.war_b[k]])
	var armies := world.armies
	var besieged := PackedByteArray()
	besieged.resize(n)
	var soldiers := {}
	for k in armies.count():
		for t: int in [armies.realm[k], armies.target[k]]:
			if t >= n or towns.culture[t] < 0:
				extra += _add(found, "an army of town %d against town %d, one of which is no more" % [armies.realm[k],
						armies.target[k]])
		if armies.phase[k] == Armies.Phase.SIEGE and armies.kind[k] == Armies.Kind.CONQUEST and armies.target[k] < n:
			besieged[armies.target[k]] = 1
		for i: int in armies.members[k]:
			if soldiers.has(i):
				extra += _add(found, "%s is in two armies" % people.names[i])
			soldiers[i] = true
	for t in n:
		if towns.culture[t] >= 0 and towns.besieged[t] != besieged[t]:
			extra += _add(found, "%s is %sunder siege, but %s" % [towns.town_name[t], "" if towns.besieged[t] else "not ",
					"no army is besieging it" if towns.besieged[t] else "an army is"])
	for i in people.town.size():
		if people.town[i] >= 0 and people.job[i] == Towns.Job.WAR and not soldiers.has(i) \
				and (people.task[i] == People.Task.GO or people.task[i] == People.Task.WORK):
			extra += _add(found, "%s is off to war in no army" % people.names[i])
	var ships := world.ships
	var aboard := {}
	for k in ships.count():
		var t := ships.town[k]
		if t >= n or towns.culture[t] < 0:
			extra += _add(found, "a ship of town %d, which is no more" % t)
		for i: int in ships.crew[k]:
			if i >= people.town.size():
				extra += _add(found, "a ship's crew has person %d, who there isn't" % i)
				continue
			if aboard.has(i):
				extra += _add(found, "%s is aboard two ships" % people.names[i])
			aboard[i] = true
	for i in people.town.size():
		if people.town[i] >= 0 and people.task[i] == People.Task.ABOARD and not aboard.has(i):
			extra += _add(found, "%s is aboard no ship" % people.names[i])
	var works := world.road_works
	for k in works.count():
		if works.town[k] >= n or towns.culture[works.town[k]] < 0:
			extra += _add(found, "a road being built by town %d, which is no more" % works.town[k])
	for k in towns.site_town.size():
		var t := towns.site_town[k]
		if t >= n or towns.culture[t] < 0:
			extra += _add(found, "a building going up for town %d, which is no more" % t)
	var history := world.history
	for t in n:
		var r := towns.realm_id[t]
		if r >= history.count() or (r >= 0 and (towns.culture[t] < 0 or towns.overlord[t] >= 0
				or history.realm_capital[r] != t)):
			extra += _add(found, "%s carries realm number %d, but isn't its standing capital" % [towns.town_name[t], r])
		var lord := towns.overlord[t]
		if towns.culture[t] >= 0 and lord >= 0 and lord < n and towns.realm_id[lord] < 0:
			extra += _add(found, "%s pays tribute to %s, which rules no realm" % [towns.town_name[t], towns.town_name[lord]])
	for r in history.count():
		var capital := history.realm_capital[r]
		if capital >= n or (capital >= 0 and towns.realm_id[capital] != r) or (capital < 0) != (history.realm_fell[r] >= 0):
			extra += _add(found, "realm %d (%s) has capital %d, which isn't its own" % [r, history.realm_name[r], capital])
		if not (history.cohesion[r] >= 0.0 and history.cohesion[r] <= 100.0) or not absf(history.glory[r]) <= Realms.MOST_GLORY \
				or history.dynasty[r] < -1 or history.dynasty[r] >= houses or history.dynasty_rulers[r] < 0 \
				or history.claim[r] < -1 or history.claim[r] >= history.count():
			extra += _add(found, "realm %d (%s) has cohesion %s, glory %s and house %d (%d rulers)" % [r,
					history.realm_name[r], str(history.cohesion[r]), str(history.glory[r]), history.dynasty[r],
					history.dynasty_rulers[r]])
	var cultures := world.cultures
	var peoples := cultures.count()
	if cultures.drift.size() != peoples * Leanings.COUNT or cultures.felt.size() != peoples * Leanings.Felt.size() \
			or cultures.noted.size() != peoples:
		extra += _add(found, "the ways of %d peoples are kept for %d, %d and %d" % [peoples, cultures.drift.size(),
				cultures.felt.size(), cultures.noted.size()])
	else:
		for p in peoples:
			for k in Leanings.COUNT:
				if not absf(cultures.drift[p * Leanings.COUNT + k]) <= Leanings.MOST_DRIFT + 0.001:
					extra += _add(found, "the %s have drifted %s from being %s" % [cultures.people_name(p),
							str(cultures.drift[p * Leanings.COUNT + k]), Leanings.NAMES[k]])
			for k in Leanings.Felt.size():
				if not cultures.felt[p * Leanings.Felt.size() + k] >= 0.0:
					extra += _add(found, "the %s have felt %s of %s" % [cultures.people_name(p),
							str(cultures.felt[p * Leanings.Felt.size() + k]), Leanings.Felt.keys()[k]])
	if cultures.stages.size() != peoples or cultures.change.size() != peoples:
		extra += _add(found, "the tongues of %d peoples are kept for %d and %d" % [peoples, cultures.stages.size(),
				cultures.change.size()])
	else:
		for p in peoples:
			if cultures.stages[p] < 0 or not (cultures.change[p] >= 0.0 and cultures.change[p] < 1.0):
				extra += _add(found, "the tongue of the %s has been through %d sound changes, and is %s of the way to its next"
						% [cultures.people_name(p), cultures.stages[p], str(cultures.change[p])])
	if world.house_culture.size() != houses:
		extra += _add(found, "%d houses have the peoples of %d" % [houses, world.house_culture.size()])
	else:
		for h in houses:
			if world.house_culture[h] < -1 or world.house_culture[h] >= peoples:
				extra += _add(found, "%s was founded among people %d, which there isn't" % [Names.house_name(world, h),
						world.house_culture[h]])
	if world.house_tomb.size() != houses:
		extra += _add(found, "%d houses have %d tombs" % [houses, world.house_tomb.size()])
	else:
		var tombs := {}
		for h in houses:
			var at := world.house_tomb[h]
			if at < -1 or at >= tiles:
				extra += _add(found, "%s's tomb is on tile %d, off the map" % [Names.house_name(world, h), at])
			elif at >= 0 and Tombs.is_tomb(world.structure[at]):
				if tombs.has(at):
					extra += _add(found, "%s and %s share the tomb on tile %d" % [Names.house_name(world, tombs[at]),
							Names.house_name(world, h), at])
				tombs[at] = h
	for tile: int in world.remains:
		var built := world.structure[tile] if tile >= 0 and tile < tiles else WorldData.Structure.NONE
		var former := BuildingStyles.former(world, tile)
		if built != WorldData.Structure.RUIN and not Towns.REPAIRED.has(built):
			extra += _add(found, "tile %d remembers a burned or ruined %s, but holds %s" % [tile,
					WorldData.Structure.keys()[former], WorldData.Structure.keys()[built]])
		elif Towns.REPAIRED.has(built) and former != WorldData.Structure.NONE and Towns.DAMAGED.get(former, -1) != built:
			extra += _add(found, "tile %d holds %s, but remembers a %s, which isn't damaged into it" % [tile,
					WorldData.Structure.keys()[built], WorldData.Structure.keys()[former]])
	var wildlife := world.wildlife
	for group in wildlife.herd_owner.size():
		var owner := wildlife.herd_owner[group]
		if owner >= n or (owner >= 0 and towns.culture[owner] < 0 and wildlife.herd_size[group] > 0):
			extra += _add(found, "a herd kept by town %d, which is no more" % owner)
	if extra > 0:
		found.append("and %d more" % extra)
	return found


## Lists a problem, unless MOST are listed already. Returns 1 if it couldn't (to count it).
static func _add(found: PackedStringArray, problem: String) -> int:
	if found.size() >= MOST:
		return 1
	found.append(problem)
	return 0
