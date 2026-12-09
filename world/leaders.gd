class_name Leaders
extends RefCounted
## How towns are led (docs/humans-plan.md, Phase 5). Every town has a leader, one of its
## people. At first the eldest grown-up leads. Once a town knows councils, a council of
## elders does, its eldest speaking for it. Once it knows chiefs, a chief rules for life,
## followed by the eldest grown member of their house. Children belong to their mother's
## house (People.house), so the line runs through the women of the house: a chief who's a
## man takes a wife into it, and her children carry it on. A town whose chief dies with no
## heir finds a new chief, who founds a new house; or, if its rule is weak, it splits over
## who should lead.
##
## A leader's temperament comes from who they are, and shapes their town's choices (see
## Diplomacy and Towns). A town's legitimacy, how far its people accept its rule, drifts
## each month towards a level its rule, faith and fortunes set. Low legitimacy lets hunger
## split a town, and makes a chief's death a crisis.
##
## The data lives in Towns (leader, legitimacy, ruling_house, shaman and the rest), People
## (house) and WorldData (houses); this class works on it.

enum Rule { ELDERS, COUNCIL, CHIEF }
enum Temper { BOLD, CAUTIOUS, GENEROUS, PIOUS, PROUD, WISE }
const TEMPER_NAMES: Array[String] = ["bold", "cautious", "generous", "pious", "proud", "wise"]

## The legitimacy each rule settles at, before anything else.
const BASE_LEGITIMACY: Array[float] = [60.0, 65.0, 50.0]
## What raises it: a shaman (or priest), a shrine, a temple, a pious leader, each of a
## chief's years in power (up to MOST_REIGN of them), and its treasure, a ruler's gifts (up
## to TREASURE_LEGITIMACY, with RICH_TREASURE bars of silver's worth: Towns.treasure).
const SHAMAN_LEGITIMACY := 10.0
const SHRINE_LEGITIMACY := 5.0
const TEMPLE_LEGITIMACY := 15.0
const PIOUS_LEGITIMACY := 5.0
const MOST_REIGN := 10.0
const TREASURE_LEGITIMACY := 10.0
const RICH_TREASURE := 100.0
## What lowers it: going hungry (down to HUNGER_LEGITIMACY less, starving), paying tribute,
## and sickness going round (Diseases.EPIDEMIC_LEGITIMACY).
const HUNGER_LEGITIMACY := 30.0
const VASSAL_LEGITIMACY := 10.0
## Legitimacy goes this share of the way to its level each month. Raids won raise it by
## WON, and lost ones lower it by LOST.
const DRIFT := 0.2
const WON := 5.0
const LOST := 5.0
## Below this, a chief's death with no heir splits the town.
const CRISIS := 40.0
## Raiders and defenders led by a chief fight this much harder.
const CHIEF_LEADS := 1.1
## Raids, as often as usual: under a council (which tempers its leader), a bold leader and
## a cautious one.
const COUNCIL_RAIDS := 0.8
const BOLD_RAIDS := 1.5
const CAUTIOUS_RAIDS := 0.5
## A bold leader goes to war this much sooner (in affinity), and a cautious one makes peace
## this many times as readily.
const BOLD_WAR := 10.0
const CAUTIOUS_PEACE := 2.0
## War is the ruler's to make. Of their own will, for land and power (Diplomacy._border_war),
## a chief or king goes to war by temperament (in Temper's order: bold, cautious, generous,
## pious, proud, wise): AMBITION times as often as most; only against a town they're WAR_ODDS
## times as strong as; and only one they like less than COVETS (kin start at Relations.KIN):
## the bold covet even their kin's land, the proud fight where there's bad blood, the
## generous never turn on their own, and the cautious and the wise wait for the odds to be
## well in their favour. Councils and elders don't go to war of their own will.
const AMBITION: Array[float] = [2.0, 0.25, 0.5, 0.8, 1.5, 1.0]
const WAR_ODDS: Array[float] = [1.0, 2.0, 1.5, 1.2, 1.2, 1.5]
const COVETS: Array[float] = [70.0, 0.0, 0.0, 10.0, 40.0, 10.0]
## Asked for tribute (Diplomacy._demand_tribute), a ruler submits, by temperament, if their
## realm is weaker than SUBMITS_WEAKER of the demander's, or they like the demander at least
## SUBMITS_LIKING; otherwise they refuse, and it's war. The bold refuse unless it's hopeless,
## the cautious give in early, the generous to friends; the proud never submit (and
## Diplomacy has them never seek protection either).
const SUBMITS_WEAKER: Array[float] = [0.15, 0.5, 0.3, 0.3, 0.0, 0.4]
const SUBMITS_LIKING: Array[float] = [70.0, 15.0, 20.0, 30.0, INF, 30.0]
## Over a wrong done them (Diplomacy._declare_war), a ruler goes to war GRUDGE sooner (in
## affinity) by temperament, and a council COUNCIL_GRUDGE later: it must agree.
const GRUDGE: Array[float] = [BOLD_WAR, -15.0, -5.0, 0.0, 5.0, 0.0]
const COUNCIL_GRUDGE := -10.0
## A generous leader gives this share of what their town can spare to kin in need (others
## give half).
const GENEROUS_SHARE := 0.7
## A wise leader's town learns this much faster.
const WISE_LESSONS := 1.15
## A proud leader rebels against an overlord once this strong (in share of the overlord's
## strength; others wait for Diplomacy.REBEL_STRENGTH), and never submits for protection.
const PROUD_REBELS := 0.5
## A chief who's a man marries the woman of his town nearest this age (of those who can
## still have children, and of no house if he can).
const WIFE_YEARS := 20.0


## A town's rule, from what it knows.
static func rule(towns: Towns, t: int) -> Rule:
	if towns.knows(t, Knowledge.Tech.CHIEFDOMS):
		return Rule.CHIEF
	if towns.knows(t, Knowledge.Tech.COUNCILS):
		return Rule.COUNCIL
	return Rule.ELDERS


## A person's temperament (a Temper), which shows when they lead.
static func temper(world: WorldData, i: int) -> int:
	return hash([world.world_seed, i, world.people.born[i]]) % Temper.size()


## Whether town `t` is led by someone of this temperament.
static func led_by(world: WorldData, t: int, kind: Temper) -> bool:
	var i := world.towns.leader[t]
	return i >= 0 and _is(world, t, i, world.towns.leader_born[t]) and temper(world, i) == kind


## How often a town raids, compared with the usual: its leader's temperament, and its rule.
static func raid_share(world: WorldData, t: int) -> float:
	var share := COUNCIL_RAIDS if rule(world.towns, t) == Rule.COUNCIL else 1.0
	if led_by(world, t, Temper.BOLD):
		share *= BOLD_RAIDS
	elif led_by(world, t, Temper.CAUTIOUS):
		share *= CAUTIOUS_RAIDS
	return share


## How much harder a town's people fight: a tenth harder led by a chief.
static func leads(world: WorldData, t: int) -> float:
	return CHIEF_LEADS if rule(world.towns, t) == Rule.CHIEF else 1.0


## The month's business of rule: a leader for a town that has none (or has lost theirs), a
## first chief for one that has come to follow chiefs, a shaman for one that knows them, and
## its legitimacy moving towards its level.
static func monthly(world: WorldData, t: int, day: int) -> void:
	var towns := world.towns
	if not _is(world, t, towns.leader[t], towns.leader_born[t]):
		_succeed(world, t, day)
	elif rule(towns, t) == Rule.CHIEF and towns.ruling_house[t] < 0:
		_first_chief(world, t, day)
	if towns.knows(t, Knowledge.Tech.SHAMANS) and not _is(world, t, towns.shaman[t], towns.shaman_born[t]):
		_choose_shaman(world, t)
	towns.learn_rate[t] = WISE_LESSONS if led_by(world, t, Temper.WISE) else 1.0
	_drift(world, t, day)


## A town's people overthrow their leader (see Unrest): the next eldest grown-up leads in
## their place, or under chiefs the eldest in their prime becomes chief, of a new house
## (their own if they have one). Neither is the shaman. Returns who leads now, or -1 if no
## one else could.
static func overthrow(world: WorldData, t: int, day: int) -> int:
	var towns := world.towns
	var members := world.people.members(t)
	for i: int in [towns.leader[t], towns.shaman[t]]:
		var at := members.find(i)
		if at >= 0:
			members.remove_at(at)
	var chiefs := rule(towns, t) == Rule.CHIEF
	var next := _eldest(world, members, day, -2, chiefs)
	if next < 0 and chiefs:
		next = _eldest(world, members, day, -2, false)
	if next < 0:
		return -1
	world.history.reign_over(world, t, day, "was overthrown")
	_set_leader(world, t, next, day)
	if chiefs:
		_found_house(world, t, next)
		_marry(world, t, next, day)
	return next


## A ruler's will to go to war of their own accord (see AMBITION), as Vector3(how often, the
## odds they want, the affinity under which they'd fight): a chief's or a king's, by their
## temperament. Zero for a council, elders, or a town with no one to lead it yet.
static func ambition(world: WorldData, t: int) -> Vector3:
	var towns := world.towns
	var i := towns.leader[t]
	if rule(towns, t) != Rule.CHIEF or not _is(world, t, i, towns.leader_born[t]):
		return Vector3.ZERO
	var kind := temper(world, i)
	return Vector3(AMBITION[kind], WAR_ODDS[kind], COVETS[kind])


## Whether a town's rulers submit to a demand for tribute (see SUBMITS_WEAKER), with their
## realm `theirs` as strong against the demander's `ours`, liking them `liking`. Under a
## council or elders, or with no one to lead them, by Diplomacy's SUBMIT_SHARE and
## SUBMIT_AFFINITY.
static func submits(world: WorldData, t: int, theirs: float, ours: float, liking: float) -> bool:
	var towns := world.towns
	var i := towns.leader[t]
	if rule(towns, t) != Rule.CHIEF or not _is(world, t, i, towns.leader_born[t]):
		return theirs < Diplomacy.SUBMIT_SHARE * ours or liking >= Diplomacy.SUBMIT_AFFINITY
	var kind := temper(world, i)
	return theirs < SUBMITS_WEAKER[kind] * ours or liking >= SUBMITS_LIKING[kind]


## How much sooner (in affinity) a town's rulers go to war over a wrong (see GRUDGE).
static func grudge(world: WorldData, t: int) -> float:
	var towns := world.towns
	var i := towns.leader[t]
	var sooner := COUNCIL_GRUDGE if rule(towns, t) == Rule.COUNCIL else 0.0
	if _is(world, t, i, towns.leader_born[t]):
		sooner += GRUDGE[temper(world, i)]
	return sooner


## Who decides for a town, as the chronicle names them: "Tamo, the bold chief of Ostra",
## "Ilun, the elder of Ostra", "the council of Ostra", or "the people of Ostra" with no one to
## lead them.
static func ruler_of(world: WorldData, t: int) -> String:
	var towns := world.towns
	var i := towns.leader[t]
	var name := towns.town_name[t]
	if not _is(world, t, i, towns.leader_born[t]):
		return "the people of " + name
	match rule(towns, t):
		Rule.COUNCIL:
			return "the council of " + name
		Rule.ELDERS:
			return "%s, the elder of %s" % [world.people.names[i], name]
	return "%s, the %s %s of %s" % [world.people.names[i], TEMPER_NAMES[temper(world, i)],
			Realms.ruler_title(world, t), name]


## ruler_of, to begin a sentence: "Tamo, the bold chief of Ostra," (with the comma that
## closes the description) or "The council of Ostra".
static func ruler_said(world: WorldData, t: int) -> String:
	var ruler := ruler_of(world, t)
	ruler = ruler[0].to_upper() + ruler.substr(1)
	return ruler + "," if ruler.contains(", ") else ruler


## A raid's outcome for a town: legitimacy rises with a win and falls with a loss.
static func fought(world: WorldData, t: int, won: bool) -> void:
	var towns := world.towns
	towns.legitimacy[t] = clampf(towns.legitimacy[t] + (WON if won else -LOST), 0.0, 100.0)


## "Tamo, 42, a bold chief of the house of Kesh", or empty.
@warning_ignore("integer_division")
static func describe(world: WorldData, t: int) -> String:
	var towns := world.towns
	var i := towns.leader[t]
	if not _is(world, t, i, towns.leader_born[t]):
		return ""
	var r := rule(towns, t)
	var text := "%s, %d, %s %s" % [world.people.names[i], (world.day - world.people.born[i]) / WorldData.DAYS_PER_YEAR,
			_a(TEMPER_NAMES[temper(world, i)]), Realms.ruler_title(world, t) if r == Rule.CHIEF else "elder"]
	if r == Rule.COUNCIL:
		text += ", for the council"
	elif towns.ruling_house[t] >= 0:
		text += " of " + house_name(world, towns.ruling_house[t])
	return text


## The shaman's name, or empty: "Ilun, 50" (a priest, once the town knows priests).
@warning_ignore("integer_division")
static func describe_shaman(world: WorldData, t: int) -> String:
	var towns := world.towns
	var i := towns.shaman[t]
	if not _is(world, t, i, towns.shaman_born[t]):
		return ""
	return "%s, %d" % [world.people.names[i], (world.day - world.people.born[i]) / WorldData.DAYS_PER_YEAR]


## "the house of Tamo".
static func house_name(world: WorldData, house: int) -> String:
	return "the house of " + world.houses[house] if house >= 0 and house < world.houses.size() else ""


## Whether `i` is still the person of town `t` who was born on `birthday`.
static func _is(world: WorldData, t: int, i: int, birthday: int) -> bool:
	var people := world.people
	return i >= 0 and i < people.slot_count() and people.town[i] == t and people.born[i] == birthday


## A new leader for a town whose leader has died or left: under elders or a council, the
## eldest grown-up; under chiefs, the eldest grown member of the ruling house, or with no
## heir a new chief (of a new house), unless the town's rule is too weak, when it splits
## over it first. A realm's throne may be contested (Realms.contest).
static func _succeed(world: WorldData, t: int, day: int) -> void:
	var towns := world.towns
	var people := world.people
	var members := people.members(t)
	var late: String = towns.late_leader[t]
	towns.late_leader[t] = ""
	if rule(towns, t) != Rule.CHIEF:
		_set_leader(world, t, _eldest(world, members, day, -2, false), day)
		return
	var house := towns.ruling_house[t]
	if house >= 0:
		var heir := _eldest(world, members, day, house, false)
		if heir >= 0:
			_set_leader(world, t, heir, day)
			_marry(world, t, heir, day)
			_tell(world, day, "%s%s became %s of %s." % ["After %s died, " % late if not late.is_empty() else "",
					people.names[heir], Realms.ruler_title(world, t), towns.town_name[t]], t)
			Realms.contest(world, t, house, late, false, day)
			return
		if towns.legitimacy[t] < CRISIS and towns.size[t] >= Humans.HUNGRY_SPLIT:
			_tell(world, day, "%s had no heir of %s, and split over who should lead." % [towns.town_name[t],
					house_name(world, house)], t)
			towns._split(world, t, day, true)
			members = people.members(t)
	var chief := _eldest(world, members, day, -2, true)
	if chief < 0:
		chief = _eldest(world, members, day, -2, false)
	if chief < 0:
		return
	_set_leader(world, t, chief, day)
	var houses := world.houses.size()
	var founded := _found_house(world, t, chief)
	_marry(world, t, chief, day)
	_tell(world, day, "%s%s became %s of %s%s." % ["With no heir of %s, " % house_name(world, house) if house >= 0 else "",
			people.names[chief], Realms.ruler_title(world, t), towns.town_name[t],
			", and founded " + house_name(world, founded) if world.houses.size() > houses else ""], t)
	Realms.contest(world, t, house, late, true, day)


## A town that has come to follow chiefs chooses its first: the eldest grown-up in their
## prime, who founds a house.
static func _first_chief(world: WorldData, t: int, day: int) -> void:
	var people := world.people
	var members := people.members(t)
	var chief := _eldest(world, members, day, -2, true)
	if chief < 0:
		return
	_set_leader(world, t, chief, day)
	var house := _found_house(world, t, chief)
	_marry(world, t, chief, day)
	_tell(world, day, "%s became the first %s of %s, of %s." % [people.names[chief], Realms.ruler_title(world, t),
			world.towns.town_name[t], house_name(world, house)], t)


## Tells of a change of leader in town `t`: in the annals too, if it rules a realm.
static func _tell(world: WorldData, day: int, text: String, t: int) -> void:
	if world.towns.realm_id[t] >= 0:
		Annals.tell(world, day, Chronicle.Kind.LEADER, text, t)
	else:
		world.chronicle.add(day, Chronicle.Kind.LEADER, text, t)


## Makes `i` a town's leader.
static func _set_leader(world: WorldData, t: int, i: int, day: int) -> void:
	var towns := world.towns
	world.history.crowned(world, t, i, day)
	towns.leader[t] = i
	towns.leader_born[t] = world.people.born[i] if i >= 0 else 0
	towns.leader_since[t] = day
	if i >= 0:
		world.people.changed.append(i)  # Drawn with a chief's headdress, under chiefs.


## A chief's house: their own, or a new one named after them. It rules the town from now on.
static func _found_house(world: WorldData, t: int, chief: int) -> int:
	var people := world.people
	if people.house[chief] < 0:
		people.house[chief] = world.houses.size()
		world.houses.append(people.names[chief])
	world.towns.ruling_house[t] = people.house[chief]
	world.history.housed(world, t)
	return people.house[chief]


## A new chief who's a man takes a wife into his house, since a house passes through its
## women: the woman of the town nearest WIFE_YEARS old who can still have children,
## preferring one of no house.
static func _marry(world: WorldData, t: int, chief: int, day: int) -> void:
	var people := world.people
	var house := people.house[chief]
	if not people.male[chief] or house < 0:
		return
	var best := -1
	var best_score := INF
	for i in people.members(t):
		if people.male[i] or people.house[i] == house:
			continue
		var years := (day - people.born[i]) / float(WorldData.DAYS_PER_YEAR)
		if years < Humans.MOTHER_YEARS or years > Humans.LAST_CHILD_YEARS:
			continue
		var score := absf(years - WIFE_YEARS) + (100.0 if people.house[i] >= 0 else 0.0)
		if score < best_score:
			best_score = score
			best = i
	if best >= 0:
		people.house[best] = house


## A town's shaman: a pious grown-up if there is one, or else the eldest grown woman, or
## the eldest grown-up. Not the chief.
static func _choose_shaman(world: WorldData, t: int) -> void:
	var towns := world.towns
	var people := world.people
	var day := world.day
	var best := -1
	var best_score := -1.0
	for i in people.members(t):
		if people.is_child(i, day) or (i == towns.leader[t] and rule(towns, t) == Rule.CHIEF):
			continue
		var score := (day - people.born[i]) / float(WorldData.DAYS_PER_YEAR)
		if not people.male[i]:
			score += 100.0
		if temper(world, i) == Temper.PIOUS:
			score += 1000.0
		if score > best_score:
			best_score = score
			best = i
	towns.shaman[t] = best
	towns.shaman_born[t] = people.born[best] if best >= 0 else 0
	if best >= 0:
		people.changed.append(best)  # Drawn with a shaman's staff.


## The eldest grown-up of `members`: of house `house` (-2 for any), and if `prime`, not yet
## an elder. -1 if there's none.
static func _eldest(world: WorldData, members: PackedInt32Array, day: int, house: int, prime: bool) -> int:
	var people := world.people
	var best := -1
	for i in members:
		if people.is_child(i, day) or (prime and people.is_elder(i, day)) or (house >= -1 and people.house[i] != house):
			continue
		if best < 0 or people.born[i] < people.born[best]:
			best = i
	return best


## Moves a town's legitimacy a step towards the level its rule, faith and fortunes set.
static func _drift(world: WorldData, t: int, day: int) -> void:
	var towns := world.towns
	var r := rule(towns, t)
	var level := BASE_LEGITIMACY[r]
	if _is(world, t, towns.shaman[t], towns.shaman_born[t]):
		level += SHAMAN_LEGITIMACY
	if towns.has_shrine(t):
		level += SHRINE_LEGITIMACY
	if towns.has_temple(t):
		level += TEMPLE_LEGITIMACY
	if led_by(world, t, Temper.PIOUS):
		level += PIOUS_LEGITIMACY
	if r == Rule.CHIEF:
		level += minf(float(day - towns.leader_since[t]) / WorldData.DAYS_PER_YEAR, MOST_REIGN)
	level += TREASURE_LEGITIMACY * minf(towns.treasure(t) / RICH_TREASURE, 1.0)
	level -= HUNGER_LEGITIMACY * clampf((0.85 - towns.ration[t]) / 0.35, 0.0, 1.0)
	if towns.overlord[t] >= 0:
		level -= VASSAL_LEGITIMACY
	elif towns.kingdom_since[t] >= 0:
		level += Realms.KING_LEGITIMACY
	if towns.disease[t] >= 0:
		level -= Diseases.EPIDEMIC_LEGITIMACY
	level -= Unrest.LEGITIMACY * towns.unrest[t] / 100.0
	towns.legitimacy[t] = clampf(towns.legitimacy[t] + (level - towns.legitimacy[t]) * DRIFT, 0.0, 100.0)


## "a bold" or "an elder".
static func _a(word: String) -> String:
	return ("an " if word[0] in "aeiou" else "a ") + word
