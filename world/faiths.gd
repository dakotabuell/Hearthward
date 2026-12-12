class_name Faiths
extends RefCounted
## The world's faiths (docs/humans-plan.md, Phase 5). A faith is born when a town learns to
## honour the spirits of the land and its creatures, unless its teacher or its kin already
## follow one, which it takes up instead. Its spirit comes from what the town lives with
## (the deer it hunts, the lake it fishes, the fields it sows), with a name in its people's
## language, and it holds two tenets: one from the spirit, one of its own. Each town follows
## one faith or none (Towns.faith).
##
## Faiths spread: each month a town may take up the faith that pulls hardest on it, from
## the towns it knows (more along the ties between them: kin, trade, alliance and its
## overlord; and from devout towns, with a zealous faith, a pious leader or a devout people),
## if that pull outweighs its own faith's hold (its neighbours of the same faith, its shaman,
## shrine and temple, and more for a devout town). A band that splits in a
## quarrel may break away into a faith of its own, and the two pull little on each other's
## towns after. Towns of the same faith like each other
## more, and a zealous faith's towns dislike all others. At midsummer and after the harvest,
## a town with a shrine or standing stones hosts a festival for the towns of its faith
## nearby (see Parties).

enum Spirit { ANCESTORS, DEER, WOLF, BULL, HORSE, WATERS, MOUNTAIN, FOREST, EARTH, SUN }
const SPIRIT_NAMES: Array[String] = [
	"the Ancestors", "the Deer Mother", "the Wolf Father", "the Great Bull", "the Horse Lord",
	"the Spirit of the Waters", "the Mountain", "the Old Forest", "the Earth Mother", "the Sun",
]
enum Tenet { WAR, PEACE, HUNT, HARVEST, WATERS, KINSHIP, ZEAL, OPENNESS }
const TENET_NAMES: Array[String] = ["war", "peace", "the hunt", "the harvest", "the waters", "kinship", "zeal",
		"openness"]
## The tenet each Spirit brings.
const SPIRIT_TENETS: Array[int] = [Tenet.KINSHIP, Tenet.HUNT, Tenet.WAR, Tenet.HARVEST, Tenet.WAR, Tenet.WATERS,
		Tenet.ZEAL, Tenet.HUNT, Tenet.HARVEST, Tenet.ZEAL]
## Tenets that can't go together, as pairs of bits.
const OPPOSED := [1 << Tenet.WAR | 1 << Tenet.PEACE, 1 << Tenet.ZEAL | 1 << Tenet.OPENNESS]

## What tenets do: hunts, reaping and fishing as often again as usual for the hunt, the
## harvest and the waters. War, peace, kinship, zeal and openness move a town's leanings
## (Leanings.TENETS): to war or from it, to share with its kin, to devotion (so its faith pulls
## harder), and to learning from strangers.
const BLESSED := 1.15
## How towns feel about each other's faiths: the same (both ways), and a zealous town about
## any other.
const SAME_FAITH := 20.0
const UNBELIEVERS := -15.0
## A town's hold on its faith: itself, its shaman, shrine and temple (a great temple more),
## its temple's priests' house and sacred place (Modules.HOLD_PRIESTS, HOLD_SACRED), and the
## towns of its faith it knows (by the same weights as the pull of other faiths); more or less
## with its leanings (Leanings.Choice.HOLD).
const HOLD_SELF := 3.0
const HOLD_SHAMAN := 1.0
const HOLD_SHRINE := 2.0
const HOLD_TEMPLE := 4.0
const HOLD_GREAT_TEMPLE := 6.0
## The pull of a town it knows: 1, times each that applies, along the ties between them
## (PULL_TIES, in Ties.Tie's order, combined as Ties.Combine.PRODUCT): kin (of its people),
## trading partners (in full at Ties.TRADE_FULL), its overlord and allies; and a shrine or
## temple there (PULL_SHRINE, or a great temple's PULL_GREAT_TEMPLE), and each tower beside it
## (Modules.PULL_TOWER); and more or less with the other town's leanings
## (Leanings.Choice.PULL), as a zealous faith, a pious leader and a devout people make it.
const PULL_KIN := 2.0
const PULL_TRADE := 1.5
const PULL_OVERLORD := 3.0
const PULL_ALLY := 1.5
const PULL_TIES: Array[float] = [PULL_KIN, PULL_TRADE, PULL_OVERLORD, 1.0, 1.0, PULL_ALLY, 1.0]
const PULL_SHRINE := 1.5
const PULL_GREAT_TEMPLE := 2.0
## The most a town is likely to turn to another faith in a month, when it pulls far harder
## than its own holds.
const CONVERT := 0.15
## The chance a band that splits in a quarrel breaks away into a faith of its own.
const SCHISM := 0.3
## Hard times (famine, or sickness going round) shake a town's faith: it holds SHAKEN as
## firmly, and with a chance of PROPHET a month a prophet among its people breaks it away
## into a new faith.
const SHAKEN := 0.5
const PROPHET := 0.005
## A faith and one that broke away from it pull this much less on each other's towns: they
## parted in bitterness.
const SCHISM_PULL := 0.3
## Festivals: in these months (midsummer, after the harvest), for the towns of the host's
## faith within FESTIVAL_RANGE tiles, which send FESTIVAL_GUESTS each (and Modules.SACRED_GUESTS
## more to a temple with its sacred place). Host and guests like
## each other more (FEASTED a festival, up to MOST_FEASTED), and with MARRIES a guest marries
## into the host's town.
const FESTIVAL_MONTHS: Array[int] = [4, 7]
const FESTIVAL_RANGE := 30
const FESTIVAL_GUESTS := 2
const FEASTED := 10.0
const MOST_FEASTED := 20.0
const MARRIES := 0.3
## Bit of Towns.made for a town's first festival as host.
const FIRST_FESTIVAL := 1 << 27

## One value per faith: its spirit's name in its people's language, its Spirit, its tenets
## (bits of Tenet), the people it began among, the day, and the faith it broke away from
## (or -1).
var deity := PackedStringArray()
var spirit := PackedByteArray()
var tenets := PackedInt32Array()
var people := PackedInt32Array()
var founded := PackedInt32Array()
var parent := PackedInt32Array()


func count() -> int:
	return deity.size()


## "Kesha, the Deer Mother".
func name_of(f: int) -> String:
	return "%s, %s" % [deity[f], SPIRIT_NAMES[spirit[f]]]


## "the hunt and kinship".
func tenets_text(f: int) -> String:
	var names := PackedStringArray()
	for tenet in Tenet.size():
		if tenets[f] & (1 << tenet):
			names.append(TENET_NAMES[tenet])
	return Towns._list(names)


## Whether town `t` follows a faith with this tenet.
static func holds(world: WorldData, t: int, tenet: Tenet) -> bool:
	var f := world.towns.faith[t]
	return f >= 0 and world.faiths.tenets[f] & (1 << tenet) != 0


## What town `a` feels about town `b` for their faiths (see Relations.affinity), and its name
## in the panel's breakdown.
static func between(world: WorldData, a: int, b: int) -> float:
	var towns := world.towns
	var fa := towns.faith[a]
	var fb := towns.faith[b]
	if fa < 0 or fb < 0:
		return 0.0
	if fa == fb:
		return SAME_FAITH
	return UNBELIEVERS if holds(world, a, Tenet.ZEAL) else 0.0


## How many towns follow each faith (an Array indexed by faith).
func following(world: WorldData) -> PackedInt32Array:
	var counts := PackedInt32Array()
	counts.resize(count())
	var towns := world.towns
	for t in towns.culture.size():
		if towns.culture[t] >= 0 and towns.faith[t] >= 0:
			counts[towns.faith[t]] += 1
	return counts


## Town `t` has learned of spirits and totems, from `teacher` (or by doing, -1): it takes up
## its teacher's faith, or its kin's, or begins one of its own.
static func learned(world: WorldData, t: int, teacher: int, day: int) -> void:
	var towns := world.towns
	if towns.faith[t] >= 0:
		return
	var f := towns.faith[teacher] if teacher >= 0 else -1
	if f < 0:
		f = _kin_faith(world, t)
	if f >= 0:
		towns.faith[t] = f
		return
	world.faiths.found(world, t, day)


## Begins a faith in town `t`, or (with `from`) breaks one away from faith `from`: in a
## quarrel, or led by a prophet in hard times (`hardship`, when: "In the famine").
## Returns it.
func found(world: WorldData, t: int, day: int, from := -1, hardship := "") -> int:
	var towns := world.towns
	var f := deity.size()
	var language := world.cultures.language(towns.culture[t])
	deity.append(language.person_name(hash([world.world_seed, "deity", t, day])))
	var kind := spirit[from] if from >= 0 else _spirit_of(world, t)
	spirit.append(kind)
	people.append(towns.culture[t])
	founded.append(day)
	parent.append(from)
	# One tenet from the spirit, and one of its own (not one opposed to the first).
	var bits := 1 << SPIRIT_TENETS[kind]
	var roll := Towns._roll(world, 3000017 + t, day, 1)
	for k in Tenet.size():
		var tenet := (int(roll * Tenet.size()) + k) % Tenet.size()
		var with := bits | 1 << tenet
		if with != bits and not (with & OPPOSED[0] == OPPOSED[0] or with & OPPOSED[1] == OPPOSED[1]):
			bits = with
			break
	tenets.append(bits)
	towns.faith[t] = f
	var who := "%s of the %s" % [towns.town_name[t], world.cultures.people_name(towns.culture[t])]
	if not hardship.is_empty():
		Annals.tell(world, day, Chronicle.Kind.FAITH, "%s, a prophet arose among %s, who left the faith of %s, to honour %s." % [
				hardship, who, name_of(from), name_of(f)], t)
	elif from >= 0:
		Annals.tell(world, day, Chronicle.Kind.FAITH, "%s broke away from the faith of %s, to honour %s." % [who,
				name_of(from), name_of(f)], t)
	else:
		Annals.tell(world, day, Chronicle.Kind.FAITH, "%s began to honour %s, and hold to %s." % [who, name_of(f),
				tenets_text(f)], t)
	forsaken(world, from, day)
	return f


## A faith's month in town `t`: a town that knows the spirits but follows no faith takes up
## its kin's (or begins one); one that follows a faith may turn to another that pulls on it
## harder than its own holds it.
static func monthly(world: WorldData, t: int, day: int) -> void:
	var towns := world.towns
	if not towns.knows(t, Knowledge.Tech.SPIRITS):
		return
	if towns.faith[t] < 0:
		learned(world, t, -1, day)
		return
	var relations := world.relations
	var faiths := world.faiths
	var own := towns.faith[t]
	var shaken := towns.in_famine(t) or towns.disease[t] >= 0
	if shaken and Towns._roll(world, 3000017 + t, day, 6) < PROPHET:
		faiths.found(world, t, day, own, "In the famine" if towns.in_famine(t)
				else "As %s went round" % Diseases.NAMES[towns.disease[t]])
		return
	var hold := HOLD_SELF + (HOLD_SHAMAN if towns.shaman[t] >= 0 else 0.0) + (HOLD_SHRINE if towns.has_shrine(t)
			else 0.0) + temple_hold(towns, t)
	var pulls := {}
	var ties := Ties.buffer()
	for o in relations.acquaintances(t):
		if o >= towns.culture.size() or towns.culture[o] < 0 or towns.faith[o] < 0:
			continue
		Ties.fill(world, t, o, day, ties)
		var weight := Ties.conductance(ties, PULL_TIES, Ties.Combine.PRODUCT) * temple_pull(towns, o)
		var theirs := towns.faith[o]
		if theirs == own:
			hold += weight
			continue
		if faiths.parent[theirs] == own or faiths.parent[own] == theirs:
			weight *= SCHISM_PULL
		pulls[theirs] = pulls.get(theirs, 0.0) + weight * Leanings.ready(world, o, Leanings.Choice.PULL)
	var best := -1
	var pull := 0.0
	for f: int in pulls:
		if pulls[f] > pull:
			pull = pulls[f]
			best = f
	if best < 0:
		return
	hold *= Leanings.ready(world, t, Leanings.Choice.HOLD)
	if shaken:
		hold *= SHAKEN
	if pull <= hold:
		return
	if Towns._roll(world, 3000017 + t, day, 2) >= CONVERT * (pull - hold) / (pull + hold):
		return
	towns.faith[t] = best
	if faiths.parent[own] == best:
		world.chronicle.add(day, Chronicle.Kind.FAITH, "%s returned to the faith of %s." % [towns.town_name[t],
				faiths.name_of(best)], t)
	else:
		world.chronicle.add(day, Chronicle.Kind.FAITH, "%s turned from %s, to %s." % [towns.town_name[t],
				faiths.name_of(own), faiths.name_of(best)], t)
	forsaken(world, own, day)


## How firmly town `t`'s temple holds it to its faith (see HOLD_SELF): HOLD_TEMPLE, or a great
## temple's HOLD_GREAT_TEMPLE, and its priests' house and sacred place (Modules); none without
## one.
static func temple_hold(towns: Towns, t: int) -> float:
	if not towns.has_temple(t):
		return 0.0
	return (HOLD_GREAT_TEMPLE if towns.temple(t) == WorldData.Structure.GREAT_TEMPLE else HOLD_TEMPLE) \
			+ (Modules.HOLD_PRIESTS if Modules.count(towns, t, Modules.Kind.PRIESTS_HOUSE) > 0 else 0.0) \
			+ (Modules.HOLD_SACRED if Modules.count(towns, t, Modules.Kind.SACRED_PLACE) > 0 else 0.0)


## How much harder town `o`'s shrine or temple makes its faith pull on the towns that know it
## (see PULL_KIN): PULL_SHRINE, or a great temple's PULL_GREAT_TEMPLE, times Modules.PULL_TOWER
## for each tower beside its temple; 1 with neither.
static func temple_pull(towns: Towns, o: int) -> float:
	if towns.temple(o) == WorldData.Structure.GREAT_TEMPLE:
		return PULL_GREAT_TEMPLE * pow(Modules.PULL_TOWER, Modules.count(towns, o, Modules.Kind.TOWER))
	if towns.has_temple(o):
		return PULL_SHRINE * pow(Modules.PULL_TOWER, Modules.count(towns, o, Modules.Kind.TOWER))
	return PULL_SHRINE if towns.has_shrine(o) else 1.0


## Faith `f` (or none, -1) has lost a town: if no town follows it now, the annals tell of its
## end.
static func forsaken(world: WorldData, f: int, day: int) -> void:
	if f < 0:
		return
	var towns := world.towns
	for t in towns.culture.size():
		if towns.culture[t] >= 0 and towns.faith[t] == f:
			return
	Annals.tell(world, day, Chronicle.Kind.FAITH, "A faith is no more: no town honours %s." % world.faiths.name_of(f))


## Town `new` has split from town `t` in a quarrel: it may break away from their faith.
static func quarrelled(world: WorldData, t: int, new: int, day: int) -> void:
	var f := world.towns.faith[t]
	if f >= 0 and Towns._roll(world, 3000017 + new, day, 3) < SCHISM:
		world.faiths.found(world, new, day, f)


## A host's festival month: if it knows festivals, has standing stones, a shrine or a
## temple, and it's midsummer or after the harvest, it invites the towns of its faith
## within FESTIVAL_RANGE, and each that can sends a few of its people.
static func festival(world: WorldData, t: int, day: int) -> void:
	var towns := world.towns
	var f := towns.faith[t]
	if f < 0 or not world.month() in FESTIVAL_MONTHS or not towns.knows(t, Knowledge.Tech.FESTIVALS) \
			or not (towns.has_stones(t) or towns.has_shrine(t) or towns.has_temple(t)):
		return
	towns.feasted[t] = day  # The host's people feast, guests or none.
	var sacred := Modules.SACRED_GUESTS if Modules.count(towns, t, Modules.Kind.SACRED_PLACE) > 0 else 0
	for o in world.relations.acquaintances(t):
		if o >= towns.culture.size() or towns.culture[o] < 0 or towns.faith[o] != f or world.relations.at_war(t, o) \
				or world.parties.is_out(o, Parties.Kind.FESTIVAL) \
				or PathFinder.distance(world, towns.home[t], towns.home[o]) > FESTIVAL_RANGE:
			continue
		var guests := Diplomacy._free_people(world, o, false, FESTIVAL_GUESTS + sacred)
		if not guests.is_empty():
			world.parties.launch(world, o, t, Parties.Kind.FESTIVAL, guests, Diplomacy.Goods.FOOD, 0.0, day)


## Guests from town `guest` have come to town `host`'s festival: the towns like each other
## more, and now and then a young guest marries into the host's town.
static func feast(world: WorldData, guest: int, host: int, arrived: PackedInt32Array, day: int) -> void:
	var towns := world.towns
	var people := world.people
	world.relations.adjust(guest, host, Relations.Reason.FEASTED, FEASTED, MOST_FEASTED, 0.0, day)
	towns.feasted[guest] = day
	if Towns._roll(world, 3000017 + guest, day, 4) < MARRIES:
		for i in arrived:
			var years := (day - people.born[i]) / float(WorldData.DAYS_PER_YEAR)
			if people.town[i] == guest and years >= Humans.MOTHER_YEARS and years <= 30.0 and not towns.is_dignitary(guest, i):
				people.change_town(world, i, host)
				people.task[i] = People.Task.REST
				people.job[i] = Towns.Job.NONE
				people.target[i] = day + 1
				break
	if towns.made[host] & FIRST_FESTIVAL == 0:
		towns.made[host] |= FIRST_FESTIVAL
		var place: String = "standing stones" if towns.has_stones(host) else (Towns.BUILDING_NAMES[towns.temple(host)][0]
				if towns.has_temple(host) else "shrine")
		world.chronicle.add(day, Chronicle.Kind.FESTIVAL, "The followers of %s, gathered at %s's %s for the %s festival." % [
				world.faiths.name_of(towns.faith[host]), towns.town_name[host], place,
				"midsummer" if world.month() < FESTIVAL_MONTHS[1] else "harvest"], host)


## The faith most of town `t`'s kin that it knows follow, or -1.
static func _kin_faith(world: WorldData, t: int) -> int:
	var towns := world.towns
	var counts := {}
	for o in world.relations.acquaintances(t):
		if o < towns.culture.size() and towns.culture[o] == towns.culture[t] and towns.faith[o] >= 0:
			counts[towns.faith[o]] = counts.get(towns.faith[o], 0) + 1
	var best := -1
	var most := 0
	for f: int in counts:
		if counts[f] > most:
			most = counts[f]
			best = f
	return best


## The spirit a town comes to honour, from what it lives with: the water it fishes, the deer
## it hunts, the wolves about it, the woods, the hills, its fields and herds; the sun, or the
## ancestors, if nothing stands out.
@warning_ignore("integer_division")
static func _spirit_of(world: WorldData, t: int) -> int:
	var towns := world.towns
	var scores := PackedFloat32Array()
	scores.resize(Spirit.size())
	scores[Spirit.ANCESTORS] = 0.8
	scores[Spirit.SUN] = 1.0
	scores[Spirit.WATERS] = towns.shore_count(t) / 15.0
	scores[Spirit.FOREST] = towns.tree_count(t) / 60.0
	var at := towns.home[t]
	var wildlife := world.wildlife
	for i in wildlife.animals_near(world, world.cell_of(at), Humans.HUNT_RANGE):
		match wildlife.species[i]:
			Species.Kind.DEER:
				scores[Spirit.DEER] += 1.0 / 6.0
			Species.Kind.WOLF:
				scores[Spirit.WOLF] += 0.5
	var hills := 0
	for i in Towns._tiles_within(world, at, Humans.FORAGE_RANGE):
		if world.terrain[i] == WorldData.Terrain.HILLS or world.terrain[i] == WorldData.Terrain.MOUNTAIN:
			hills += 1
	scores[Spirit.MOUNTAIN] = hills / 25.0
	if towns.knows(t, Knowledge.Tech.FIELDS):
		scores[Spirit.EARTH] = 2.5
	elif towns.knows(t, Knowledge.Tech.GARDENS):
		scores[Spirit.EARTH] = 1.5
	for kind: int in [Species.Kind.COW, Species.Kind.HORSE]:
		if wildlife.herd_of(t, kind) >= 0:
			scores[Spirit.BULL if kind == Species.Kind.COW else Spirit.HORSE] = 3.0
	var best := Spirit.SUN
	for kind in Spirit.size():
		scores[kind] += Towns._roll(world, 3000017 + t, kind, 5) * 0.3
		if scores[kind] > scores[best]:
			best = kind
	return best
