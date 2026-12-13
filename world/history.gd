class_name History
extends RefCounted
## The history of a world's realms (docs/humans-plan.md, Phase 9): every realm there has
## been, by a lasting number, with its line of rulers; and a sample of each realm and of the
## world, taken at the start of every year, which the History panel draws.
##
## A realm begins when a town with no overlord takes its first vassal
## (Diplomacy._become_vassal), or rises to claim another's throne (Realms.contest), and its
## number stays with its capital (Towns.realm_id) until the capital submits to another realm
## (Realms.fall), is no more (Towns._end), or is left with no vassals (Realms.monthly: it
## broke apart). Its rulers are its capital's leaders, each reign running from the day they
## took over (Leaders._set_leader) to the day they died, left, stood down, were overthrown or
## lost the throne, or the realm fell.
##
## It also keeps what Realms needs to work out each realm's cohesion: the cohesion itself,
## its glory, its wars, and the house on its throne. Nothing else here changes how a world
## unfolds: it only records it. Saves keep all of it.

## A sickness going round PLAGUE_TOWNS towns or more at once that has killed PLAGUE_DEATHS
## of the world's people lately (its toll fading by PLAGUE_FADE a month, so within about a
## year) is a great plague, for the annals. It's told of again once it has died down to one
## town or none, and come back. (Mild fevers going round many towns at once, as the marsh
## fever does in a wet summer, kill too few.)
const PLAGUE_TOWNS := 5
const PLAGUE_DEATHS := 0.01
const PLAGUE_FADE := 0.9
## How a ruler's reign ended, by how they died (People.Death).
const DIED: Array[String] = ["died of old age", "died of illness", "starved", "was killed", "died of thirst",
		"died in a fire", "died in childbirth", "died of the swelling sickness"]
## The most reigns the town panel lists, the latest.
const SHOWN_REIGNS := 5
## A day long before any world began: for a realm never at war with another people.
const NEVER := -(1 << 30)

## The realms, by number: their name (the town they began in's, or once a kingdom the land
## name it took: Names.land_name; changing with their people's tongue while they stand),
## their people, the town that is their capital now (-1 once fallen) and the one they began
## in (their colour comes from it, as on the map), the days they began, became a kingdom
## (-1 if never) and fell (-1 while they stand), who ruled them as they began, and how they
## fell ("submitted to Kesh"). Their height: the most people they had at a yearly sample,
## with their towns then, and the day.
var realm_name := PackedStringArray()
var realm_culture := PackedInt32Array()
var realm_capital := PackedInt32Array()
var realm_seat := PackedInt32Array()
var realm_began := PackedInt32Array()
var realm_kingdom := PackedInt32Array()
var realm_fell := PackedInt32Array()
var realm_founder := PackedStringArray()
var realm_fate := PackedStringArray()
var peak_people := PackedInt32Array()
var peak_towns := PackedInt32Array()
var peak_day := PackedInt32Array()
## Each realm's cohesion (Realms), 0 to 100; its glory, from battles and sieges won and lost
## (fading); the last day it was at war, and the last it had a foreign foe: at war with
## another people, or raided or pressed for tribute by one (NEVER if it hasn't had one,
## Realms.common_foe); and its ruling house (-1 for none yet), the day that house came to rule it (or the
## realm began), and how many of the house have ruled it in a row, the one who rules now
## among them.
var cohesion := PackedFloat32Array()
var glory := PackedFloat32Array()
var last_war := PackedInt32Array()
var foreign_war := PackedInt32Array()
var dynasty := PackedInt32Array()
var dynasty_since := PackedInt32Array()
var dynasty_rulers := PackedInt32Array()
## The realm whose throne each realm's ruler claims (Realms.contest), or -1.
var claim := PackedInt32Array()
## Reigns, in the order they began: the realm; the ruler's name, house (-1 for none) and title
## ("chief", "king", "queen" or "elder"); the days the reign began and ended (-1 while it
## lasts); and how it ended ("died of old age", "was overthrown").
var reign_realm := PackedInt32Array()
var reign_ruler := PackedStringArray()
var reign_house := PackedInt32Array()
var reign_title := PackedStringArray()
var reign_began := PackedInt32Array()
var reign_ended := PackedInt32Array()
var reign_end := PackedStringArray()
## The yearly samples, oldest first: the day each was taken; the world's people and towns,
## and its era (Eras.world_score); and where its realms' samples begin in the sampled_
## layers (each year's run on to where the next year's begin): the realm, its towns and its
## people.
var sample_day := PackedInt32Array()
var world_people := PackedInt32Array()
var world_towns := PackedInt32Array()
var world_era := PackedFloat32Array()
var sample_first := PackedInt32Array()
var sampled_realm := PackedInt32Array()
var sampled_towns := PackedInt32Array()
var sampled_people := PackedInt32Array()
## The sicknesses (bits of Diseases.Kind) told of as great plagues, until they die down.
var plagues := 0
## Each sickness's toll lately, fading (see PLAGUE_FADE). Not saved: a world loaded in a
## plague counts its toll afresh.
var plague_dead := PackedFloat32Array()


func _init() -> void:
	plague_dead.resize(Diseases.Kind.size())


## How many realms there have been.
func count() -> int:
	return realm_name.size()


## How many yearly samples there are.
func samples() -> int:
	return sample_day.size()


## The realm town `t` belongs to (its capital's number), or -1: for a town on its own that
## has never ruled another, or for no town.
static func realm_of(world: WorldData, t: int) -> int:
	if t < 0:
		return -1
	var towns := world.towns
	return towns.realm_id[Realms.capital(towns, t)]


static func _capitalized(text: String) -> String:
	return text[0].to_upper() + text.substr(1)


## The year of a day, counting from 1.
@warning_ignore("integer_division")
static func year_of(day: int) -> int:
	return day / WorldData.DAYS_PER_YEAR + 1


## Gives a number to each realm a save from before Phase 9 holds (as if it began now, or
## when it became a kingdom). Call it once a world is made or loaded, after Towns'.
func prepare(world: WorldData) -> void:
	var towns := world.towns
	for t in towns.culture.size():
		if towns.culture[t] >= 0 and towns.overlord[t] < 0 and towns.realm_id[t] < 0 and towns.vassal_count[t] > 0:
			begin(world, t, towns.kingdom_since[t] if towns.kingdom_since[t] >= 0 else world.day)


## The month's look at the world: great plagues; and at the start of each year, a sample.
func monthly(world: WorldData, day: int) -> void:
	_plagues(world, day)
	if day % WorldData.DAYS_PER_YEAR == 0:
		sample(world, day)


# --- Realms ------------------------------------------------------------------------------------

## Town `capital`, with no overlord, has taken its first vassal: a realm begins, ruled by its
## leader, with its cohesion at its level. Returns its number.
func begin(world: WorldData, capital: int, day: int) -> int:
	var towns := world.towns
	var r := realm_name.size()
	realm_name.append(towns.town_name[capital])
	realm_culture.append(towns.culture[capital])
	realm_capital.append(capital)
	realm_seat.append(capital)
	realm_began.append(day)
	realm_kingdom.append(towns.kingdom_since[capital])
	realm_fell.append(-1)
	var ruler := towns.leader[capital]
	var ruled := Leaders._is(world, capital, ruler, towns.leader_born[capital])
	realm_founder.append(world.people.names[ruler] if ruled else "")
	realm_fate.append("")
	peak_people.append(0)
	peak_towns.append(0)
	peak_day.append(day)
	cohesion.append(Realms.COHESION_LEVEL)
	glory.append(0.0)
	last_war.append(day)
	foreign_war.append(NEVER)
	dynasty.append(-1)
	dynasty_since.append(day)
	dynasty_rulers.append(0)
	claim.append(-1)
	towns.realm_id[capital] = r
	if ruled:
		_open_reign(world, r, capital, ruler, mini(towns.leader_since[capital], day))
	cohesion[r] = Realms.cohesion_level(world, capital, day)
	return r


## The realm whose capital is town `t`, if it is one, falls: its capital has submitted to
## another realm, or is no more, or it broke apart. `fate` says how ("fell to Kesh"), and
## `ended` how its ruler's reign ended.
func fall(world: WorldData, t: int, day: int, fate: String, ended := "saw the realm fall") -> void:
	var towns := world.towns
	var r := towns.realm_id[t]
	if r < 0:
		return
	towns.realm_id[t] = -1
	realm_capital[r] = -1
	realm_fell[r] = day
	realm_fate[r] = fate
	_close_reign(r, day, ended)


## The realm whose capital is town `t` has become a kingdom, and its ruler is crowned: it
## takes a land name in its people's tongue (Names.land_name).
func proclaimed(world: WorldData, t: int, day: int) -> void:
	var r := world.towns.realm_id[t]
	if r < 0:
		return
	realm_kingdom[r] = day
	realm_name[r] = Names.land_name(world, r, t)
	var k := _reign(r)
	if k >= 0:
		reign_title[k] = Realms.ruler_title(world, t)


## "the Kingdom of Kavaria", or "the realm of Ostra".
func name_of(r: int) -> String:
	return ("the Kingdom of " if realm_kingdom[r] >= 0 else "the realm of ") + realm_name[r]


## For the town panel, under Realms.describe: the realm's story so far, in a line or two.
## "The realm: begun in year 98, under Tamo · at its height in year 140, with 9 towns and
## 1203 people", and its rulers, the latest SHOWN_REIGNS of them.
func describe(world: WorldData, r: int) -> PackedStringArray:
	var lines := PackedStringArray()
	var text := "The realm: begun in year %d" % year_of(realm_began[r])
	if not realm_founder[r].is_empty():
		text += ", under " + realm_founder[r]
	if peak_people[r] > 0:
		text += " · at its height in year %d, with %d %s and %d people" % [year_of(peak_day[r]), peak_towns[r],
				"town" if peak_towns[r] == 1 else "towns", peak_people[r]]
	lines.append(text)
	var reigns := PackedStringArray()
	for k in reign_realm.size():
		if reign_realm[k] == r:
			reigns.append(_reign_text(world, k))
	if not reigns.is_empty():
		var shown := reigns.slice(maxi(reigns.size() - SHOWN_REIGNS, 0))
		lines.append("Rulers: %s%s" % ["… · " if shown.size() < reigns.size() else "", " · ".join(shown)])
	return lines


## "Tamo of the house of Kesh, king, years 80–131, died of old age", or "Ilun, chief since
## year 131".
func _reign_text(world: WorldData, k: int) -> String:
	var who := reign_ruler[k]
	if reign_house[k] >= 0:
		who += " of " + Leaders.house_name(world, reign_house[k])
	if reign_ended[k] < 0:
		return "%s, %s since year %d" % [who, reign_title[k], year_of(reign_began[k])]
	return "%s, %s, years %d–%d, %s" % [who, reign_title[k], year_of(reign_began[k]), year_of(reign_ended[k]),
			reign_end[k]]


# --- Rulers ------------------------------------------------------------------------------------

## Town `t`, if it's a realm's capital, has a new leader `i` (or none, -1) from `day`: the
## reign before ends, if it hasn't yet (they left, or stood down), and theirs begins. Before
## the town's leader is changed.
func crowned(world: WorldData, t: int, i: int, day: int) -> void:
	var towns := world.towns
	var r := towns.realm_id[t]
	if r < 0:
		return
	if _reign(r) >= 0:
		var stays := Leaders._is(world, t, towns.leader[t], towns.leader_born[t])
		_close_reign(r, day, "stood down" if stays else "left")
	if i >= 0:
		_open_reign(world, r, t, i, day)


## The reign over the realm whose capital is town `t`, if it's one, ends: `how` says how
## ("was overthrown").
func reign_over(world: WorldData, t: int, day: int, how: String) -> void:
	var r := world.towns.realm_id[t]
	if r >= 0:
		_close_reign(r, day, how)


## The ruler of the realm whose capital is town `t`, if it's one, has founded a house: a new
## house on its throne.
func housed(world: WorldData, t: int) -> void:
	var r := world.towns.realm_id[t]
	var k := _reign(r) if r >= 0 else -1
	if k >= 0:
		var house := world.towns.ruling_house[t]
		if house >= 0 and house != reign_house[k]:
			_ruled_by(r, house, reign_began[k])
		reign_house[k] = house


func _open_reign(world: WorldData, r: int, t: int, i: int, day: int) -> void:
	var chief := Leaders.rule(world.towns, t) == Leaders.Rule.CHIEF
	var title := "elder"
	if chief:
		title = "chief" if not Realms.is_kingdom(world.towns, t) else ("king" if world.people.male[i] else "queen")
	reign_realm.append(r)
	reign_ruler.append(world.people.names[i])
	reign_house.append(world.people.house[i] if chief else -1)
	reign_title.append(title)
	reign_began.append(day)
	reign_ended.append(-1)
	reign_end.append("")
	if chief and world.people.house[i] >= 0:
		_ruled_by(r, world.people.house[i], day)


## A ruler of house `house` has come to realm `r`'s throne, from `day`: one more of its ruling
## house, or a new house. (Elders and councils leave the count as it was.)
func _ruled_by(r: int, house: int, day: int) -> void:
	if house == dynasty[r]:
		dynasty_rulers[r] += 1
		return
	dynasty[r] = house
	dynasty_rulers[r] = 1
	dynasty_since[r] = maxi(day, realm_began[r])


func _close_reign(r: int, day: int, how: String) -> void:
	var k := _reign(r)
	if k >= 0:
		reign_ended[k] = day
		reign_end[k] = how


## What the last ruler of realm `r` whose reign is over was called ("king"), or "ruler".
func late_title(r: int) -> String:
	for k in range(reign_realm.size() - 1, -1, -1):
		if reign_realm[k] == r and reign_ended[k] >= 0:
			return reign_title[k]
	return "ruler"


## The reign over realm `r` under way, or -1.
func _reign(r: int) -> int:
	for k in range(reign_realm.size() - 1, -1, -1):
		if reign_realm[k] == r:
			return k if reign_ended[k] < 0 else -1
	return -1


# --- Samples and great events ------------------------------------------------------------------

## Takes the year's sample of the world and its realms, and notes each realm's height.
func sample(world: WorldData, day: int) -> void:
	var towns := world.towns
	var n := realm_name.size()
	var realm_towns := PackedInt32Array()
	realm_towns.resize(n)
	var realm_people := PackedInt32Array()
	realm_people.resize(n)
	var town_count := 0
	var people := 0
	for t in towns.culture.size():
		if towns.culture[t] < 0:
			continue
		town_count += 1
		people += towns.size[t]
		var r := towns.realm_id[Realms.capital(towns, t)]
		if r >= 0:
			realm_towns[r] += 1
			realm_people[r] += towns.size[t]
	sample_day.append(day)
	world_people.append(people)
	world_towns.append(town_count)
	world_era.append(Eras.world_score(world))
	sample_first.append(sampled_realm.size())
	for r in n:
		if realm_towns[r] == 0:
			continue
		sampled_realm.append(r)
		sampled_towns.append(realm_towns[r])
		sampled_people.append(realm_people[r])
		if realm_people[r] > peak_people[r]:
			peak_people[r] = realm_people[r]
			peak_towns[r] = realm_towns[r]
			peak_day[r] = day


## The range of sampled_realm (and the other sampled_ layers) holding sample `k`'s realms.
func sampled(k: int) -> Vector2i:
	return Vector2i(sample_first[k], sample_first[k + 1] if k + 1 < sample_first.size() else sampled_realm.size())


## A sickness going round PLAGUE_TOWNS towns or more at once, that has killed PLAGUE_DEATHS
## of the world's people lately, is told of as a great plague.
func _plagues(world: WorldData, day: int) -> void:
	var towns := world.towns
	var going := PackedInt32Array()
	going.resize(Diseases.Kind.size())
	var people := 0
	for t in towns.culture.size():
		if towns.culture[t] >= 0:
			people += towns.size[t]
			if towns.disease[t] >= 0:
				going[towns.disease[t]] += 1
	for kind in going.size():
		var bit := 1 << kind
		var dead := plague_dead[kind]
		plague_dead[kind] *= PLAGUE_FADE
		if going[kind] <= 1:
			plagues &= ~bit
		elif going[kind] >= PLAGUE_TOWNS and plagues & bit == 0 and dead >= PLAGUE_DEATHS * people:
			plagues |= bit
			var peoples := PackedStringArray()
			for t in towns.culture.size():
				if towns.culture[t] >= 0 and towns.disease[t] == kind:
					var name := world.cultures.people_name(towns.culture[t])
					if not name in peoples:
						peoples.append(name)
			Annals.tell(world, day, Chronicle.Kind.SICKNESS, "A great plague: %s went round %d towns of %s." % [
					Diseases.NAMES[kind], going[kind], Towns._list(peoples)])
