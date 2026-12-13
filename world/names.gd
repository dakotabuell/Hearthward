class_name Names
extends RefCounted
## Names that last, and how they change (docs/humans-plan.md, "Names"): each people's tongue
## changing its sounds as its ways drift, and the names of its towns, realms and ruling houses
## changing with it; the land names kingdoms take; and the names of ruling houses.
##
## A people's tongue moves towards its next sound change (Language.change) each year by
## CHANGE_BASE, and by CHANGE_PER_DRIFT for each step its ways moved that year (the sum over
## its leanings of how far each moved, Leanings.yearly), so a people whose fortunes keep
## moving its ways changes its tongue sooner than one left in peace. At a change (shift), the
## people's names for itself and its tongue, and the names of its towns, of its realms that
## still stand and of its houses, are put through it (Language.changed), and the annals tell
## of it ("The tongue of the Kavari changed, as a became e: the Kavari became the Kevari;
## Ostra became Ostre, Tamar became Temar and Kesh became Kech, and 4 more towns took new
## names; the Tamids became the Temids"). A town whose new name another town already has
## keeps its old one. People keep the names they were given; those born from then on are
## named as the tongue is now. Gods' names never change, nor do those of fallen realms, and
## what the chronicle has told stays as it was told.
##
## A realm is named after its capital until it's proclaimed a kingdom (Realms.monthly), when
## it takes a land name in its people's tongue (land_name): after its people, as Kavaria, or
## after its capital, as Ostrand, by its people's habit, whichever no realm has had yet, or
## else one coined afresh. A house is named after its founder (Language.house_word): "the
## Tamids", or "the house of Tamo", by its people's habit (house_name).

## A year's move towards a tongue's next sound change, and how much more for each step its
## ways moved (see the top); and the most head start a people has towards its first.
const CHANGE_BASE := 1.0 / 120.0
const CHANGE_PER_DRIFT := 0.3
const HEAD_START := 0.5
## How many towns' and ruling houses' new names the annals tell of at a change (the biggest
## towns'); and how many land names are coined for a kingdom, looking for one no realm has
## had, before taking the last anyway.
const TOLD_TOWNS := 3
const TOLD_HOUSES := 2
const LAND_TRIES := 8
## The most sound changes a save's tongue may have been through (far more than ten thousand
## years would bring), so a broken save can't keep the game working them out.
const MOST_STAGES := 1000


## How far a people born of `seed_value` starts towards its tongue's first sound change: up
## to HEAD_START, so peoples don't all change in the same year.
static func head_start(seed_value: int) -> float:
	return HEAD_START * float(posmod(hash([seed_value, "tongue"]), 1000)) / 1000.0


## The year's turn of the peoples' tongues, once their ways have drifted: each people with
## towns (`towns`, a count for each people) moves towards its next sound change, the further
## the more its ways moved (`moved`, for each people), and changes when it gets there.
static func yearly(world: WorldData, moved: PackedFloat32Array, towns: PackedInt32Array, day: int) -> void:
	var cultures := world.cultures
	cultures.fit()
	for p in cultures.count():
		if towns[p] == 0:
			continue
		cultures.change[p] += CHANGE_BASE + CHANGE_PER_DRIFT * moved[p]
		if cultures.change[p] >= 1.0:
			cultures.change[p] -= 1.0
			shift(world, p, day)


## People `p`'s tongue goes through its next sound change: its names for itself and its
## tongue, and the names of its towns, standing realms and houses, change with it; and the
## annals tell of the change, if any of those did.
static func shift(world: WorldData, p: int, day: int) -> void:
	var cultures := world.cultures
	var towns := world.towns
	var history := world.history
	cultures.fit()
	var language := cultures.language(p)
	var sound := language.change(cultures.stages[p])
	var was_people := language.people_name
	var was_tongue := language.tongue_name
	cultures.stages[p] += 1
	language = cultures.language(p)  # At its new stage.
	var named := PackedStringArray()  # What the annals tell: the people's own names and its kingdoms',
	var renamed: Array = []  # its towns' ([size, old name, new name] each),
	var housed := PackedStringArray()  # and its ruling houses'.
	if language.people_name != was_people:
		named.append("the %s became the %s" % [was_people, language.people_name])
	if language.tongue_name != was_tongue:
		named.append("%s became %s" % [was_tongue, language.tongue_name])
	for r in history.count():
		if history.realm_culture[r] == p and history.realm_capital[r] >= 0:
			var realm := Language.changed(history.realm_name[r], sound)
			if realm != history.realm_name[r]:
				if history.realm_kingdom[r] >= 0:
					named.append("%s became %s" % [history.realm_name[r], realm])
				history.realm_name[r] = realm
	var taken := {}
	for t in towns.culture.size():
		if towns.culture[t] >= 0:
			taken[towns.town_name[t]] = true
	for t in towns.culture.size():
		if towns.culture[t] != p:
			continue
		var was := towns.town_name[t]
		var now := Language.changed(was, sound)
		if now == was or taken.has(now):
			continue
		taken[now] = true
		towns.town_name[t] = now
		renamed.append([towns.size[t], was, now])
	var ruling := {}
	for t in towns.culture.size():
		if towns.culture[t] >= 0 and towns.ruling_house[t] >= 0:
			ruling[towns.ruling_house[t]] = true
	for h in mini(world.houses.size(), world.house_culture.size()):
		if world.house_culture[h] != p:
			continue
		var house := Language.changed(world.houses[h], sound)
		if house == world.houses[h]:
			continue
		var was_house := house_name(world, h)
		world.houses[h] = house
		if ruling.has(h) and housed.size() < TOLD_HOUSES:
			housed.append("%s became %s" % [was_house, house_name(world, h)])
	var told := PackedStringArray()
	if not named.is_empty():
		told.append(Towns._list(named))
	if not renamed.is_empty():
		renamed.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
		var biggest := PackedStringArray()
		for k in mini(renamed.size(), TOLD_TOWNS):
			biggest.append("%s became %s" % [renamed[k][1], renamed[k][2]])
		var more := renamed.size() - biggest.size()
		told.append(Towns._list(biggest) + ("" if more == 0 else ", and %d more %s" % [more,
				"town took a new name" if more == 1 else "towns took new names"]))
	if not housed.is_empty():
		told.append(Towns._list(housed))
	if not told.is_empty():
		Annals.tell(world, day, Chronicle.Kind.TONGUE, "The tongue of the %s changed, as %s: %s." % [was_people,
				Language.describe(sound), "; ".join(told)])


## A land name for realm `r`, proclaimed a kingdom with town `capital` as its capital: after
## its people or after its capital, in the order its people's habit has them, or one coined
## afresh, the first that no other realm has had.
static func land_name(world: WorldData, r: int, capital: int) -> String:
	var towns := world.towns
	var p := towns.culture[capital]
	if p < 0:
		return towns.town_name[capital]
	var language := world.cultures.language(p)
	var tries := PackedStringArray()
	if language.lands_after_people():
		tries.append_array([language.people_land(), language.town_land(towns.town_name[capital])])
	else:
		tries.append_array([language.town_land(towns.town_name[capital]), language.people_land()])
	for attempt in LAND_TRIES:
		tries.append(language.coined_land(hash([world.world_seed, "land", r, attempt])))
	var history := world.history
	for name in tries:
		var taken := false
		for k in history.count():
			if k != r and history.realm_name[k] == name:
				taken = true
				break
		if not taken:
			return name
	return tries[tries.size() - 1]


## For the town panel: "Tongue: Kavarin (3 sound changes since the world began)", for
## people `p`.
static func describe(world: WorldData, p: int) -> String:
	if p < 0:
		return ""
	var cultures := world.cultures
	cultures.fit()
	var changes := cultures.stages[p]
	return "Tongue: %s (%s)" % [cultures.tongue_name(p), "as it was when the world began" if changes == 0
			else "%d sound %s since the world began" % [changes, "change" if changes == 1 else "changes"]]


## "the Tamids", or "the house of Tamo" (by its people's habit, and for a house from a save
## from before names); empty for no house.
static func house_name(world: WorldData, house: int) -> String:
	if house < 0 or house >= world.houses.size():
		return ""
	var p := world.house_culture[house] if house < world.house_culture.size() else -1
	if p < 0 or p >= world.cultures.count() or world.cultures.language(p).houses_of():
		return "the house of " + world.houses[house]
	return "the " + plural(world.houses[house])


## "Tamids", "Keshes": more than one of `word`.
static func plural(word: String) -> String:
	for ending: String in ["s", "sh", "ch", "z", "x"]:
		if word.ends_with(ending):
			return word + "es"
	return word + "s"
