class_name Realms
extends RefCounted
## Realms and kingdoms (docs/humans-plan.md, Phase 8). A realm is a town with no overlord,
## its capital, and the towns that pay it tribute, its vassals (Towns.overlord; a vassal's
## own vassals go free, so a realm is never deeper than that). A capital ruled by a chief
## that knows kingship, with KINGDOM_VASSALS vassals or more, proclaims a kingdom named
## after it (Towns.kingdom_since), and its chief is crowned. A kingdom ends when its capital
## submits to another realm or is no more.
##
## A realm fights as one: its strength in war counts its levies, a share of each vassal's
## (levy_share), and its armies (Armies) are raised from its towns.
##
## Cohesion (Phase 9): how well a realm's towns hold together, from 0 to 100, kept by realm
## in History. Each month, in its capital's turn, it moves COHESION_DRIFT of the way to its
## level: COHESION_LEVEL, plus or minus its reasons (cohesion_reasons): a new realm or a new
## house on its throne, the same house ruling too long, a foreign foe, a long peace, its
## capital's legitimacy, too many vassals, towns of other peoples and faiths, hard
## times in its capital, and its battles and sieges won and lost. At COHESION_LEVEL the rules
## are Phase 8's; above it vassals rise later (rebel_affinity, rebel_strength) and send more
## men and tribute (hold), and below it the reverse. Reach: a vassal further from its
## capital than REACH, counted along the roads (reach_distance), comes to resent its
## overlord ("far from the throne"); and each that rises makes the others resent it too
## ("others rose against them").
##
## Wars for the throne (Phase 9): a ruler's death may be contested (contest), and a claimant
## rise with the vassals that take their side, as a realm of their own claiming the throne
## (History.claim). Should the claimant's army take the capital, they take the throne
## (takes_throne), and the realm passes to their house; should the capital's take theirs,
## they're put to death; and should peace come first, the realm stays split. A realm left
## with no vassals breaks apart, and a kingdom with it.
##
## Collapse (Phase 9): a realm whose cohesion falls under COLLAPSE falls apart, its vassals
## that don't feel well of their overlord breaking away (break_away).
##
## Frontier peoples (Phase 9): a people raided by a realm of another people, or pressed for
## tribute by one, draws together (common_foe); and the warlike rulers near a weakened realm,
## of its people or another, fall on it and its towns (FRONTIER_COHESION).

const KINGDOM_VASSALS := 3
## A king's rule is this much more accepted (Leaders' legitimacy).
const KING_LEGITIMACY := 10.0
## At cohesion COHESION_LEVEL, a vassal's strength counts this much in its realm's, and it
## sends this share of its men to its realm's armies.
const LEVY_SHARE := 0.5

# --- Cohesion -----------------------------------------------------------------------------------

## The level cohesion moves towards before its reasons, and the share of the way it moves
## each month.
const COHESION_LEVEL := 50.0
const COHESION_DRIFT := 0.05
## A new realm, or a new house on its throne: NEW_HOUSE, fading to nothing over
## NEW_HOUSE_YEARS. Each ruler of the same house after the second: OLD_HOUSE, to MOST_OLD_HOUSE.
const NEW_HOUSE := 25.0
const NEW_HOUSE_YEARS := 30.0
const OLD_HOUSE := -8.0
const MOST_OLD_HOUSE := -30.0
## A foreign foe in the last FOREIGN_WAR_YEARS: FOREIGN_WAR. That's a war with another
## people, or a raid or demand for tribute by one (common_foe). At peace for more than
## PEACE_YEARS: LONG_PEACE a year more, to MOST_LONG_PEACE.
const FOREIGN_WAR := 15.0
const FOREIGN_WAR_YEARS := 10
const PEACE_YEARS := 20.0
const LONG_PEACE := -1.0
const MOST_LONG_PEACE := -15.0
## The capital's legitimacy: RULE a point above or below 50.
const RULE := 0.2
## More than WIDE_VASSALS vassals: WIDE a vassal more, to MOST_WIDE.
const WIDE_VASSALS := 5
const WIDE := -2.0
const MOST_WIDE := -20.0
## Towns of other peoples, and towns of other faiths: up to MIXED each, by their share of the
## realm's people.
const MIXED := -10.0
## Famine or sickness going round in the capital: HARD_TIMES, while it lasts.
const HARD_TIMES := -10.0
## Each battle or siege won (or lost): GLORY (or -GLORY), halving every GLORY_HALF_LIFE
## years, to MOST_GLORY either way.
const GLORY := 5.0
const GLORY_HALF_LIFE := 2.0
const MOST_GLORY := 20.0
## A vassal rises against its overlord feeling Diplomacy.REBEL_AFFINITY or worse about it at
## COHESION_LEVEL, and REBEL_COHESION worse for each point of cohesion above it (better
## below). The strength it needs, Diplomacy.REBEL_STRENGTH of its overlord's at
## COHESION_LEVEL, goes to HELD_REBELS at 100 and LOOSE_REBELS at 0.
const REBEL_COHESION := 0.6
const HELD_REBELS := 1.4
const LOOSE_REBELS := 0.2
## Levies and tribute go with cohesion: cohesion / COHESION_LEVEL times as much, to at most
## MOST_HOLD times.
const MOST_HOLD := 1.5
## Each vassal that rises makes the realm's other vassals feel OTHERS_ROSE about its
## overlord, to MOST_OTHERS_ROSE (Relations.Reason.OTHERS_ROSE).
const OTHERS_ROSE := -10.0
const MOST_OTHERS_ROSE := -30.0
## Under COLLAPSE cohesion a realm falls apart: each month each vassal that feels below 0
## about its overlord breaks away with BREAK_AWAY.
const COLLAPSE := 20.0
const BREAK_AWAY := 0.1

# --- Reach --------------------------------------------------------------------------------------

## A vassal more than REACH from its capital (reach_distance) feels FAR a month worse about
## its overlord for each REACH_STEP beyond, to MOST_FAR (Relations.Reason.FAR_FROM_THRONE).
const REACH := 40.0
const REACH_STEP := 10.0
const FAR := -1.0
const MOST_FAR := -30.0

# --- Wars for the throne ------------------------------------------------------------------------

## When a realm's ruler dies or leaves, the succession is contested (contest) if the throne
## passes to a new house, or the capital's legitimacy is under CONTESTED_LEGITIMACY, or the
## realm's cohesion under CONTESTED_COHESION, and there's a claimant: a grown member of the
## late ruler's house in one of its vassals, whose claim counts BLOOD_CLAIM times its town's
## strength; or the ruler of a vassal at least CLAIMANT_STRENGTH times as strong as the
## capital, if they're readier than CLAIMANT_READY to press a claim. The strongest claim's
## claimant presses it with PRESS_CLAIM, more or less with their own leanings
## (Leanings.Choice.CLAIM, of_person: their people's ways, their temperament and their
## faith), up to MOST_PRESS. So the bold and the proud claim thrones, the cautious seldom.
const CONTESTED_LEGITIMACY := 50.0
const CONTESTED_COHESION := 40.0
const BLOOD_CLAIM := 1.5
const CLAIMANT_STRENGTH := 0.5
const CLAIMANT_READY := 0.8
const PRESS_CLAIM := 0.45
const MOST_PRESS := 0.95
## Each of the realm's other vassals takes the claimant's side if it leans their way by more
## than SIDE_LEAN: by how much better it feels about the claimant's town than the capital,
## SIDE_KIN if its rulers are of the claimant's house, SIDE_FAITH if it shares one side's
## faith and not the other's, SIDE_NEAR for each tile nearer the claimant's town than the
## capital, and less SIDE_LOYAL for each point of the realm's cohesion above
## COHESION_LEVEL (more below).
const SIDE_LEAN := 15.0
const SIDE_KIN := 20.0
const SIDE_FAITH := 10.0
const SIDE_NEAR := 0.25
const SIDE_LOYAL := 0.5

# --- Frontier peoples ---------------------------------------------------------------------------

## A town raided by a town of another people's realm, or pressed for tribute by another
## people's chief, draws its people together (common_foe): it and the towns of its people
## it knows within COMMON_FOE_RANGE feel COMMON_FOE about each other
## (Relations.Reason.COMMON_FOE), and its realm has a foreign foe (FOREIGN_WAR).
const COMMON_FOE := 10.0
const COMMON_FOE_RANGE := 40
## A realm under FRONTIER_COHESION tempts the warlike rulers near it (FRONTIER_MARTIAL or
## more: Leanings.Lean.MARTIAL), of its people or another: they go to war with it, or with
## any of its towns, FRONTIER_WAR times as readily, from as far as FRONTIER_RANGE
## (Diplomacy._border_war). A bold or proud ruler is warlike enough, unless their people are
## peaceable; others only if their people or their faith make them so.
const FRONTIER_COHESION := 30.0
const FRONTIER_WAR := 2.0
const FRONTIER_RANGE := 60
const FRONTIER_MARTIAL := 0.3

enum _Roll { CLAIM = 100, BREAK_AWAY }


## Counts each town's vassals (Towns.vassal_count). Each month, and when a world is made or
## loaded.
static func count_vassals(world: WorldData) -> void:
	var towns := world.towns
	towns.vassal_count.fill(0)
	for t in towns.culture.size():
		var lord := towns.overlord[t]
		if towns.culture[t] >= 0 and lord >= 0:
			towns.vassal_count[lord] += 1


## The capital of the realm town `t` belongs to: its overlord, or itself. (Should a vassal's
## overlord have come to pay tribute itself, the one it pays: a realm's vassals are all its
## capital's, but for a moment.)
static func capital(towns: Towns, t: int) -> int:
	for k in 4:
		if towns.overlord[t] < 0:
			return t
		t = towns.overlord[t]
	return t


## The towns of a realm: its capital, then its vassals.
static func towns_of(world: WorldData, capital_town: int) -> PackedInt32Array:
	var towns := world.towns
	var found := PackedInt32Array([capital_town])
	for t in towns.culture.size():
		if towns.overlord[t] == capital_town and towns.culture[t] >= 0:
			found.append(t)
	return found


## A realm's strength in war: its capital's, and its levies (levy_share) of each vassal's.
static func strength(world: WorldData, capital_town: int) -> float:
	var total := Diplomacy.strength(world, capital_town)
	if world.towns.vassal_count[capital_town] > 0:
		var levy := levy_share(world, capital_town)
		for v in towns_of(world, capital_town):
			if v != capital_town:
				total += levy * Diplomacy.strength(world, v)
	return total


## The share of its men (and of its strength) each vassal of the realm town `t` belongs to
## sends to its armies: LEVY_SHARE, as its cohesion holds them (hold).
static func levy_share(world: WorldData, t: int) -> float:
	return LEVY_SHARE * hold(world, t)


static func is_kingdom(towns: Towns, t: int) -> bool:
	return towns.kingdom_since[t] >= 0


## "the Kingdom of Kavaria", or the capital's name for a realm that isn't a kingdom.
static func realm_name(world: WorldData, capital_town: int) -> String:
	if is_kingdom(world.towns, capital_town):
		return "the Kingdom of " + land(world, capital_town)
	return world.towns.town_name[capital_town]


## "Kavaria": the land name of the realm whose capital is town `t` (History.realm_name), or
## the town's name if it has none.
static func land(world: WorldData, t: int) -> String:
	var r := world.towns.realm_id[t]
	return world.history.realm_name[r] if r >= 0 else world.towns.town_name[t]


## What a town's ruler is called: king or queen in a kingdom's capital, otherwise chief.
static func ruler_title(world: WorldData, t: int) -> String:
	if not is_kingdom(world.towns, t):
		return "chief"
	var i := world.towns.leader[t]
	return "queen" if i >= 0 and world.people.male[i] == 0 else "king"


## A realm's month, in its capital's turn: its cohesion moves (_cohere); and a capital that
## has come to rule enough towns, and knows kingship, proclaims a kingdom.
static func monthly(world: WorldData, t: int, day: int) -> void:
	var towns := world.towns
	if towns.realm_id[t] >= 0 and towns.overlord[t] < 0:
		if towns_of(world, t).size() == 1 and not _claiming(world, t):
			_break_apart(world, t, day)
			return
		_cohere(world, t, day)
	if towns.overlord[t] >= 0 or towns.kingdom_since[t] >= 0 or towns.vassal_count[t] < KINGDOM_VASSALS \
			or not towns.knows(t, Knowledge.Tech.KINGSHIP) or Leaders.rule(towns, t) != Leaders.Rule.CHIEF:
		return
	var ruler := towns.leader[t]
	if ruler < 0 or world.people.town[ruler] != t:
		return  # Waiting for a chief.
	towns.kingdom_since[t] = day
	world.history.proclaimed(world, t, day)
	Leanings.feel(world, t, Leanings.Felt.BOWED)
	Annals.tell(world, day, Chronicle.Kind.KINGDOM, "%s was crowned %s of %s, ruling %d towns of the %s: the Kingdom of %s." % [
			world.people.names[ruler], ruler_title(world, t), towns.town_name[t], towns.vassal_count[t] + 1,
			world.cultures.people_name(towns.culture[t]), land(world, t)], t)


# --- Cohesion -----------------------------------------------------------------------------------

## The cohesion of the realm town `t` belongs to (COHESION_LEVEL for a town on its own).
static func cohesion(world: WorldData, t: int) -> float:
	var r := world.towns.realm_id[capital(world.towns, t)]
	return world.history.cohesion[r] if r >= 0 else COHESION_LEVEL


## How firmly the realm town `t` belongs to holds its vassals: their levies and tribute, as
## a share of what they'd be at COHESION_LEVEL.
static func hold(world: WorldData, t: int) -> float:
	return minf(cohesion(world, t) / COHESION_LEVEL, MOST_HOLD)


## How a vassal must feel about its overlord to rise against it, in a realm of cohesion `c`.
static func rebel_affinity(c: float) -> float:
	return Diplomacy.REBEL_AFFINITY - REBEL_COHESION * (c - COHESION_LEVEL)


## The share of its overlord's strength a vassal needs to rise against it, in a realm of
## cohesion `c`, times `wants` (its leanings: Leanings.Choice.REBEL; less for a proud one).
static func rebel_strength(c: float, wants := 1.0) -> float:
	var share := lerpf(Diplomacy.REBEL_STRENGTH, HELD_REBELS, (c - COHESION_LEVEL) / (100.0 - COHESION_LEVEL)) \
			if c >= COHESION_LEVEL else lerpf(LOOSE_REBELS, Diplomacy.REBEL_STRENGTH, c / COHESION_LEVEL)
	return share * wants


## What sets the cohesion of the realm whose capital is town `t`, as [reason, value] pairs.
## Its level is COHESION_LEVEL and all of them, between 0 and 100 (cohesion_level).
static func cohesion_reasons(world: WorldData, t: int, day: int) -> Array:
	var towns := world.towns
	var history := world.history
	var r := towns.realm_id[t]
	var parts := []
	if r < 0:
		return parts
	var year := float(WorldData.DAYS_PER_YEAR)
	var since := (day - history.dynasty_since[r]) / year
	if since < NEW_HOUSE_YEARS:
		parts.append(["a new realm" if history.dynasty_since[r] <= history.realm_began[r] else "a new house",
				NEW_HOUSE * (1.0 - since / NEW_HOUSE_YEARS)])
	if history.dynasty_rulers[r] > 2:
		parts.append(["an old house", maxf(OLD_HOUSE * (history.dynasty_rulers[r] - 2), MOST_OLD_HOUSE)])
	if day - history.foreign_war[r] <= FOREIGN_WAR_YEARS * WorldData.DAYS_PER_YEAR:
		parts.append(["a foreign foe", FOREIGN_WAR])
	var peace := (day - history.last_war[r]) / year - PEACE_YEARS
	if peace > 0.0:
		parts.append(["long at peace", maxf(LONG_PEACE * peace, MOST_LONG_PEACE)])
	parts.append(["legitimacy", RULE * (towns.legitimacy[t] - 50.0)])
	if towns.vassal_count[t] > WIDE_VASSALS:
		parts.append(["many vassals", maxf(WIDE * (towns.vassal_count[t] - WIDE_VASSALS), MOST_WIDE)])
	var people := 0
	var strangers := 0
	var unbelievers := 0
	for o in towns.culture.size():
		if towns.culture[o] < 0 or (o != t and towns.overlord[o] != t):
			continue
		people += towns.size[o]
		if towns.culture[o] != towns.culture[t]:
			strangers += towns.size[o]
		if towns.faith[o] != towns.faith[t]:
			unbelievers += towns.size[o]
	if strangers > 0:
		parts.append(["other peoples", MIXED * strangers / people])
	if unbelievers > 0:
		parts.append(["other faiths", MIXED * unbelievers / people])
	if towns.in_famine(t):
		parts.append(["famine", HARD_TIMES])
	elif towns.disease[t] >= 0:
		parts.append(["sickness", HARD_TIMES])
	if history.glory[r] != 0.0:
		parts.append(["victories" if history.glory[r] > 0.0 else "defeats", history.glory[r]])
	if Decorations.has(towns, t, Decorations.Kind.MONUMENT):
		parts.append(["a victory monument", Decorations.MONUMENT_COHESION])
	return parts


## The level the cohesion of the realm whose capital is town `t` moves towards.
static func cohesion_level(world: WorldData, t: int, day: int) -> float:
	var level := COHESION_LEVEL
	for part: Array in cohesion_reasons(world, t, day):
		level += part[1]
	return clampf(level, 0.0, 100.0)


## For the town panel: "Cohesion 62 · a new house +18, a foreign foe +15,
## legitimacy +9, long at peace -3", the biggest reasons first; empty for a town in no realm.
static func cohesion_text(world: WorldData, t: int, day: int) -> String:
	var c := capital(world.towns, t)
	var r := world.towns.realm_id[c]
	if r < 0:
		return ""
	var parts := cohesion_reasons(world, c, day)
	parts.sort_custom(func(a: Array, b: Array) -> bool: return absf(a[1]) > absf(b[1]))
	var said := PackedStringArray()
	for part: Array in parts:
		if absf(part[1]) >= 0.5:
			said.append("%s %+d" % [part[0], roundi(part[1])])
	return "Cohesion %d%s" % [roundi(world.history.cohesion[r]), " · " + ", ".join(said) if not said.is_empty() else ""]


## The month's change in the cohesion of the realm whose capital is town `t`: its wars are
## noted, its glory fades, and its cohesion moves COHESION_DRIFT of the way to its level.
static func _cohere(world: WorldData, t: int, day: int) -> void:
	var towns := world.towns
	var history := world.history
	var relations := world.relations
	var r := towns.realm_id[t]
	for k in relations.war_a.size():
		var other := relations.war_b[k]
		if capital(towns, relations.war_a[k]) != t:
			if capital(towns, other) != t:
				continue
			other = relations.war_a[k]
		history.last_war[r] = day
		if towns.culture[other] >= 0 and towns.culture[other] != towns.culture[t]:
			history.foreign_war[r] = day
	history.glory[r] *= pow(0.5, 1.0 / (12.0 * GLORY_HALF_LIFE))
	if absf(history.glory[r]) < 0.05:
		history.glory[r] = 0.0
	history.cohesion[r] += (cohesion_level(world, t, day) - history.cohesion[r]) * COHESION_DRIFT


## A battle or siege won or lost by town `t`, or an army of its realm: its realm's glory.
static func fought(world: WorldData, t: int, won: bool) -> void:
	var r := History.realm_of(world, t)
	if r >= 0:
		var history := world.history
		history.glory[r] = clampf(history.glory[r] + (GLORY if won else -GLORY), -MOST_GLORY, MOST_GLORY)


## Whether vassal `v` breaks away from `overlord` this month, its realm falling apart (see
## COLLAPSE); if so, it does, without a war: the realm can't hold it.
static func break_away(world: WorldData, v: int, overlord: int, day: int) -> bool:
	var towns := world.towns
	if cohesion(world, overlord) >= COLLAPSE or world.relations.affinity(world, v, overlord, day) >= 0.0 \
			or Towns._roll(world, 4000037 + v, day, _Roll.BREAK_AWAY) >= BREAK_AWAY:
		return false
	towns.overlord[v] = -1
	Annals.tell(world, day, Chronicle.Kind.REBELLION, "%s broke away from %s, which could hold its towns together no longer." % [
			towns.town_name[v], realm_name(world, overlord)], v, towns.realm_id[overlord])
	rose(world, v, overlord, day)
	Leanings.feel(world, v, Leanings.Felt.DEFIED)
	return true


## Town `t` has been raided by town `foe`, or, if `demanded`, pressed for tribute by it. If
## `foe` is of another people, and in a realm (not `t`'s) or demanding tribute, `t` and the
## towns of its people it knows within COMMON_FOE_RANGE feel COMMON_FOE about each other,
## and `t`'s realm has a foreign foe.
static func common_foe(world: WorldData, t: int, foe: int, demanded: bool, day: int) -> void:
	var towns := world.towns
	var people := towns.culture[t]
	var ours := capital(towns, t)
	var theirs := capital(towns, foe)
	if people < 0 or towns.culture[foe] < 0 or towns.culture[foe] == people or ours == theirs \
			or not (demanded or towns.realm_id[theirs] >= 0):
		return
	if towns.realm_id[ours] >= 0:
		world.history.foreign_war[towns.realm_id[ours]] = day
	var relations := world.relations
	for o in relations.acquaintances(t):
		if o < towns.culture.size() and towns.culture[o] == people \
				and PathFinder.distance(world, towns.home[t], towns.home[o]) <= COMMON_FOE_RANGE:
			relations.adjust(t, o, Relations.Reason.COMMON_FOE, COMMON_FOE, 0.0, COMMON_FOE, day)


## Vassal `v` has risen against `overlord`: the realm's other vassals feel the worse about it
## (OTHERS_ROSE).
static func rose(world: WorldData, v: int, overlord: int, day: int) -> void:
	for o in towns_of(world, overlord):
		if o != overlord and o != v:
			world.relations.adjust(o, overlord, Relations.Reason.OTHERS_ROSE, OTHERS_ROSE, MOST_OTHERS_ROSE, 0.0, day)


# --- Reach --------------------------------------------------------------------------------------

## The month's resentment of vassal `v` far from its overlord's throne (FAR_FROM_THRONE).
static func reach(world: WorldData, v: int, overlord: int, day: int) -> void:
	var towns := world.towns
	if PathFinder.distance(world, towns.home[v], towns.home[overlord]) <= REACH:
		return
	var beyond := reach_distance(world, towns.home[v], towns.home[overlord]) - REACH
	if beyond > 0.0:
		world.relations.adjust(v, overlord, Relations.Reason.FAR_FROM_THRONE, FAR * beyond / REACH_STEP, MOST_FAR, 0.0,
				day)


## How far tile `b` is from tile `a` for a realm's reach: the steps along the straight line
## between them, each counting as walking it does (a step along a dirt road 2/3 of one off
## the roads, and along a stone road 1/2: Roads.STEPS). Cheap enough to work out each
## month, where a path search wouldn't be.
@warning_ignore("integer_division")
static func reach_distance(world: WorldData, a: int, b: int) -> float:
	var n := PathFinder.distance(world, a, b)
	var w := world.size.x
	var ay := a / w
	var by := b / w
	# Axial coordinates (see HexGrid.distance), nudged so a line along a tile's edge always
	# rounds the same way.
	var aq := a - ay * w - (ay - (ay & 1)) / 2 + 1e-6
	var bq := b - by * w - (by - (by & 1)) / 2 + 1e-6
	var ar := ay + 2e-6
	var br := by + 2e-6
	var total := 0.0
	for k in range(1, n + 1):
		var f := float(k) / n
		var q := lerpf(aq, bq, f)
		var r := lerpf(ar, br, f)
		var rq := roundf(q)
		var rr := roundf(r)
		var rs := roundf(-q - r)
		var off_q := absf(rq - q)
		var off_r := absf(rr - r)
		if off_q > off_r and off_q > absf(rs + q + r):
			rq = -rr - rs
		elif off_r > absf(rs + q + r):
			rr = -rq - rs
		var y := int(rr)
		var i := y * w + int(rq) + (y - (y & 1)) / 2
		total += float(Humans.WALK) / Roads.STEPS[world.roads[i] & Roads.KIND]
	return total


# --- Wars for the throne ------------------------------------------------------------------------

## The throne of the realm whose capital is town `t` has passed (Leaders._succeed): to a new
## house if `new_house`, from the late ruler of house `house` (-1 for none), `late` (their
## name, or empty if they left). If the succession is contested, and a claimant presses
## their claim, it's war for the throne (_claim_throne).
static func contest(world: WorldData, t: int, house: int, late: String, new_house: bool, day: int) -> void:
	var towns := world.towns
	var people := world.people
	var r := towns.realm_id[t]
	if r < 0 or towns.overlord[t] >= 0 or (not new_house and towns.legitimacy[t] >= CONTESTED_LEGITIMACY
			and world.history.cohesion[r] >= CONTESTED_COHESION):
		return
	var vassals := towns_of(world, t).slice(1)
	if vassals.is_empty():
		return
	# In each vassal, the eldest grown member of the late ruler's house, if any.
	var blood := {}
	if house >= 0:
		for i in people.slot_count():
			var o := people.town[i]
			if o >= 0 and people.house[i] == house and towns.overlord[o] == t and not people.is_child(i, day) \
					and (not blood.has(o) or people.born[i] < people.born[blood[o]]):
				blood[o] = i
	var capital_strength := Diplomacy.strength(world, t)
	var claimant := -1
	var base := -1
	var best := 0.0
	for v in vassals:
		if Leaders.rule(towns, v) != Leaders.Rule.CHIEF or towns.besieged[v]:
			continue
		var strength := Diplomacy.strength(world, v)
		var who: int = blood.get(v, -1)
		var claim := strength * BLOOD_CLAIM
		if who < 0:
			who = towns.leader[v]
			claim = strength
			if not Leaders._is(world, v, who, towns.leader_born[v]) or strength < CLAIMANT_STRENGTH * capital_strength \
					or press(world, who) < CLAIMANT_READY:
				continue
		if claim > best:
			best = claim
			claimant = who
			base = v
	if claimant >= 0 and Towns._roll(world, claimant, day, _Roll.CLAIM) < press(world, claimant):
		_claim_throne(world, t, base, claimant, late, day)


## The chance person `i` presses a claim to a throne (see PRESS_CLAIM).
static func press(world: WorldData, i: int) -> float:
	return minf(PRESS_CLAIM * exp(Leanings.weigh(Leanings.of_person(world, i), Leanings.Choice.CLAIM)), MOST_PRESS)


## `claimant`, of vassal `v`, claims the throne of the realm whose capital is town `t`: they
## take over their town if they don't lead it, its house theirs; the realm's other vassals
## take sides (_takes_side); and their side breaks away, a realm of its own claiming the
## throne, at war with the capital.
static func _claim_throne(world: WorldData, t: int, v: int, claimant: int, late: String, day: int) -> void:
	var towns := world.towns
	var history := world.history
	var r := towns.realm_id[t]
	if towns.leader[v] != claimant:
		Leaders._set_leader(world, v, claimant, day)
	Leaders._found_house(world, v, claimant)
	var side := PackedInt32Array()
	var names := PackedStringArray([towns.town_name[v]])
	for o in towns_of(world, t):
		if o != t and o != v and _takes_side(world, o, v, t, day):
			side.append(o)
			names.append(towns.town_name[o])
	towns.overlord[v] = -1
	var theirs := history.begin(world, v, day)
	history.claim[theirs] = r
	for o in side:
		Diplomacy._become_vassal(world, o, v, day, "")
	world.relations.start_war(v, t, day)
	rose(world, v, t, day)
	Leanings.feel(world, v, Leanings.Felt.DEFIED)
	var who := world.people.names[claimant] + (" of " + Leaders.house_name(world, towns.ruling_house[v])
			if towns.ruling_house[v] >= 0 else "")
	var text := "%s claimed the throne of %s, and %s rose with them." % [who, realm_name(world, t), Towns._list(names)]
	if not late.is_empty():
		text = "On the death of %s, %s of %s, %s" % [late, history.late_title(r), towns.town_name[t], text]
	Annals.tell(world, day, Chronicle.Kind.THRONE, text, v, r)
	Diplomacy._join_allies(world, v, t, day)


## Whether vassal `o` of the realm whose capital is `t` takes the side of the claimant of
## its town `v` (see SIDE_LEAN).
static func _takes_side(world: WorldData, o: int, v: int, t: int, day: int) -> bool:
	var towns := world.towns
	var relations := world.relations
	var lean := relations.affinity(world, o, v, day) - relations.affinity(world, o, t, day)
	if towns.ruling_house[v] >= 0 and towns.ruling_house[o] == towns.ruling_house[v]:
		lean += SIDE_KIN
	if towns.faith[v] != towns.faith[t]:
		lean += SIDE_FAITH if towns.faith[o] == towns.faith[v] else (-SIDE_FAITH if towns.faith[o] == towns.faith[t] else 0.0)
	lean += SIDE_NEAR * (PathFinder.distance(world, towns.home[o], towns.home[t])
			- PathFinder.distance(world, towns.home[o], towns.home[v]))
	lean -= SIDE_LOYAL * (cohesion(world, t) - COHESION_LEVEL)
	return lean > SIDE_LEAN


## Whether the realm whose capital is town `t` claims another's throne, and is at war for it.
static func _claiming(world: WorldData, t: int) -> bool:
	var history := world.history
	var claimed := history.claim[world.towns.realm_id[t]]
	return claimed >= 0 and history.realm_capital[claimed] >= 0 \
			and world.relations.at_war(t, history.realm_capital[claimed])


## The army of the realm whose capital is town `v` has taken town `c` (Armies._take, told
## `how`): if its ruler claims the throne of the realm whose capital `c` is, they take it,
## and returns true. They move to `c` to rule it, their house its ruling house; their own
## realm is no more, and its towns, and theirs, pay tribute to `c`.
static func takes_throne(world: WorldData, v: int, c: int, how: String, day: int) -> bool:
	var towns := world.towns
	var history := world.history
	var theirs := towns.realm_id[v]
	var r := towns.realm_id[c]
	var claimant := towns.leader[v]
	if theirs < 0 or r < 0 or history.claim[theirs] != r or not Leaders._is(world, v, claimant, towns.leader_born[v]) \
			or Leaders.rule(towns, c) != Leaders.Rule.CHIEF:
		return false
	var name := realm_name(world, c)
	var who := world.people.names[claimant] + (" of " + Leaders.house_name(world, towns.ruling_house[v])
			if towns.ruling_house[v] >= 0 else "")
	var towns_with := towns_of(world, v)
	world.chronicle.add(day, Chronicle.Kind.CONQUEST, how, c)
	history.fall(world, v, day, "won the throne of " + name, "took the throne of " + name)
	history.reign_over(world, c, day, "lost the throne")
	world.people.change_town(world, claimant, c)
	Leaders._set_leader(world, c, claimant, day)
	Leaders._found_house(world, c, claimant)
	for o in towns_with:
		Diplomacy._become_vassal(world, o, c, day, "")
	Annals.tell(world, day, Chronicle.Kind.THRONE, "%s took the throne of %s." % [who, name], c, r)
	return true


## The realm whose capital is town `t` claims the throne of the realm whose army has taken it
## (Armies._take): the claimant, its ruler, is put to death.
static func claimant_taken(world: WorldData, t: int, by: int, day: int) -> void:
	var towns := world.towns
	var history := world.history
	var theirs := towns.realm_id[t]
	var claimant := towns.leader[t]
	if theirs < 0 or history.claim[theirs] != towns.realm_id[by] or towns.realm_id[by] < 0 \
			or not Leaders._is(world, t, claimant, towns.leader_born[t]):
		return
	Annals.tell(world, day, Chronicle.Kind.THRONE, "%s, who had claimed the throne of %s, was put to death." % [
			world.people.names[claimant], realm_name(world, by)], t, towns.realm_id[by])
	world.people.remove(world, claimant, People.Death.KILLED)


## The realm whose capital is town `t` has no vassals left: it breaks apart, and its kingdom,
## if it was one, with it.
static func _break_apart(world: WorldData, t: int, day: int) -> void:
	var towns := world.towns
	if towns.kingdom_since[t] >= 0:
		Annals.tell(world, day, Chronicle.Kind.KINGDOM, "The Kingdom of %s broke apart, its towns going their own ways." % [
				land(world, t)], t)
		towns.kingdom_since[t] = -1
	else:
		world.chronicle.add(day, Chronicle.Kind.REBELLION, "The realm of %s broke apart." % towns.town_name[t], t)
	world.history.fall(world, t, day, "broke apart")


# --- Falling ------------------------------------------------------------------------------------

## Town `t` has submitted to another realm, `to`: if it ruled a realm, the realm falls
## (History), and if it was a kingdom, the kingdom ends.
static func fall(world: WorldData, t: int, to: int, day: int) -> void:
	var towns := world.towns
	var lord := realm_name(world, capital(towns, to))
	if towns.kingdom_since[t] >= 0:
		towns.kingdom_since[t] = -1
		Annals.tell(world, day, Chronicle.Kind.KINGDOM, "The Kingdom of %s fell to %s." % [land(world, t), lord], t)
	world.history.fall(world, t, day, "fell to " + lord)


## For the town panel: "Kingdom of Kavaria, since year 112: 5 towns, 412 people", "Vassal of
## Ostra (the Kingdom of Kavaria)", "Rules 2 towns", or empty for a town on its own.
@warning_ignore("integer_division")
static func describe(world: WorldData, t: int) -> String:
	var towns := world.towns
	var lord := towns.overlord[t]
	if lord >= 0:
		return "Vassal of %s%s" % [towns.town_name[lord], " (%s)" % realm_name(world, lord) if is_kingdom(towns, lord)
				else ""]
	if towns.vassal_count[t] == 0:
		return ""
	var realm := towns_of(world, t)
	var people := 0
	for o in realm:
		people += towns.size[o]
	if is_kingdom(towns, t):
		return "Kingdom of %s, since year %d: %d towns, %d people" % [land(world, t),
				towns.kingdom_since[t] / WorldData.DAYS_PER_YEAR + 1, realm.size(), people]
	return "Rules %d %s: %d people" % [realm.size() - 1, "town" if realm.size() == 2 else "towns", people]
