class_name Leanings
extends RefCounted
## What a town leans to in its choices (docs/humans-plan.md, Phase 9c). There are six
## leanings (Lean), each a number about 0, and a town's are the sum of what shapes them:
## - its people's ways (Cultures.way): their own from the people's seed, drifting with what
##   befalls them (yearly);
## - its ruler's temperament (TEMPERS);
## - its faith's tenets (TENETS);
## - its form of rule (RULES).
## Each choice a town makes weighs its leanings (WEIGHTS, a row for each Choice): it's made
## e^(the sum of weight × leaning) times as readily as usual (ready), or for a threshold in
## affinity, that sum sooner (shift). So +0.7 of a leaning a choice weighs fully makes it
## twice as ready, and -0.7 half as. A bold chief of a warlike people, with a faith of war,
## is very ready for war; a cautious one of a peaceable people, with a faith of peace, hardly.
##
## The sources, the leanings and the choices make a small graph, and these tables are its
## edges, kept together so what moves each choice can be read in one place. The choices keep
## their own usual chances and limits; only how leanings move them is here.

## Warlike or peaceable; mercantile or self-sufficient; devout or worldly; open to strangers
## or insular; close-knit or loose-knit; hierarchical or egalitarian.
enum Lean { MARTIAL, MERCANTILE, PIOUS, OPEN, KIN, HIERARCHY }
const COUNT := 6
## Each leaning's name, for and against, as the panel and the annals give them.
const NAMES: Array[String] = ["warlike", "mercantile", "devout", "open to strangers", "close-knit", "hierarchical"]
const OPPOSITES: Array[String] = ["peaceable", "self-sufficient", "worldly", "insular", "loose-knit", "egalitarian"]

## What a ruler's temperament adds (by Leaders.Temper: bold, cautious, generous, pious,
## proud, wise), in Lean's order. The bold are ready for war and slow to bow; the cautious
## slow to fight and quick to give in; the generous slow to fight and free with their kin;
## the pious devout; the proud ready for war and never bow; the wise defer a little.
const TEMPERS: Array[float] = [
	0.7, 0.0, 0.0, 0.0, 0.0, -0.7,
	-1.4, 0.0, 0.0, 0.0, 0.0, 0.5,
	-0.7, 0.0, 0.0, 0.0, 0.35, 0.0,
	-0.2, 0.0, 0.4, 0.0, 0.0, 0.0,
	0.4, 0.0, 0.0, 0.0, 0.0, -2.0,
	0.0, 0.0, 0.0, 0.0, 0.0, 0.3,
]
## What each tenet of a town's faith adds (by Faiths.Tenet: war, peace, the hunt, the
## harvest, the waters, kinship, zeal, openness). The hunt, the harvest and the waters bless
## work instead (Faiths.BLESSED).
const TENETS: Array[float] = [
	0.6, 0.0, 0.0, 0.0, 0.0, 0.0,
	-1.0, 0.0, 0.0, 0.0, 0.0, 0.0,
	0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
	0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
	0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
	0.0, 0.0, 0.0, 0.0, 0.35, 0.0,
	0.0, 0.0, 0.4, 0.0, 0.0, 0.0,
	0.0, 0.0, 0.0, 0.4, 0.0, 0.0,
]
## What a form of rule adds (by Leaders.Rule: elders, a council, a chief): a council must
## agree, which slows it to fight.
const RULES: Array[float] = [
	0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
	-0.5, 0.0, 0.0, 0.0, 0.0, 0.0,
	0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
]

## The choices leanings move, and where each is made:
## - RAID, DEMAND, CAMPAIGN: raiding (Diplomacy._raid), demanding tribute
##   (Diplomacy._demand_tribute), raising an army (Armies.campaign).
## - WAR, ODDS, COVETS, KIN_WAR, RICHES: a ruler's war of their own will (Leaders.ambition,
##   Diplomacy._border_war): how often; the odds they want; how well they may like a town
##   and still fall on it (a shift); the pull of their own people's town; and of another's
##   gold, silver and treasure.
## - GRUDGE: how much sooner they go to war over a wrong (a shift: Diplomacy._declare_war).
## - PEACE: making peace when weary (Diplomacy._wars), the readier side's.
## - SUBMIT, SUBMIT_LIKING: bowing to a demand for tribute (Leaders.submits): the share of
##   the demander's strength they bow under, and how well they must like them to bow anyway.
## - REBEL: the strength a vassal wants before it rises (Realms.rebel_strength).
## - CLAIM: pressing a claim to a throne (Realms.press), a person's.
## - SHARE: sharing food with kin in need (Towns._ask_kin).
## - TRADE: sending traders (Diplomacy._trade).
## - HOLD, PULL: holding to its faith, and its faith's pull on others (Faiths.monthly).
## - STRANGERS: learning from other peoples (Towns._learn_from_neighbours).
## - BUILD_SHELTER to BUILD_WORKSHOP: what a town builds next (Towns.choose_building), by
##   what the building is for: shelter (dwellings); stores (drying racks, storage pits,
##   barns); the harvest (mills, pens, ditches); a harbour (docks and ships); defence (walls
##   and a keep); faith (shrines, standing stones, temples); cheer (inns); industry (a
##   smelter); prestige (old dwellings rebuilt finer, a temple rebuilt in stone); and the
##   trades (an artisans' workshop: Artisans).
## - TAKE_UP_POTTERY to TAKE_UP_SMOKING: which trade a town takes up next (Artisans.weigh),
##   one for each Artisans.Trade, in its order.
## - BUILD_DENSE: packing a town's homes tighter, in rows and tenements (TownPlans.dense_home),
##   against new homes apart (BUILD_SHELTER): built new while there's room; and once there's
##   none, in place of its homes, rather than building out over its fields, by a town that
##   weighs it no less (TownPlans.leans_dense; one that can build out no further packs in
##   anyway). Rulers who order their towns, those who live by the market and those who keep
##   close pack in; the warlike keep within their walls; the open spread out.
## - SETTLE_TRADE: how much a party that splits away weighs the ease of trading where it makes
##   its new home (Towns._site_worth), against its food and what the land offers. The
##   mercantile and the open settle among neighbours and on the roads; the close-knit keep to
##   their land.
## - PLAN_GRAND, PLAN_MARKET, PLAN_PRECINCT: how soon a planned town (TownPlans.plan_of) lays
##   out a square round its fire and a grand avenue; a market square on its main street; and a
##   paved precinct round its temple: each once it has as many people as the plan needs over
##   how readily it makes it (TownPlans.bent). Peoples who order their towns lay grand streets
##   and a planned centre; those who live by the market, market squares; the devout, temple
##   precincts.
## - PLAN_CITADEL: whether a planned town raises its keep as a citadel, on a hill at its edge,
##   rather than in its centre (TownPlans.builds_citadel): the warlike do; those who order
##   their towns, and the open, keep their ruler's hall by the fire.
## - GROW_NOT_SPLIT: how big a village grows before a party splits away to found another
##   (TownPlans.split_size): the close-knit would rather grow; the open split sooner.
## - WALL_SOON: how readily a town feels threatened often enough to wall itself in or raise
##   new walls round its suburbs (Towns._threatened): the warlike and those who order their
##   towns wall sooner; the open and the worldly put it off.
## - WALL_INNER: whether a town that raises new walls round its suburbs keeps its old walls as
##   an inner wall, as a citadel round the old town (Walls.raise): the warlike and the
##   hierarchical keep them; the rest pull them down and lay a street where they stood.
## - BRIDGE: which kind of bridge a town builds where its road meets deep water (Bridges.kind):
##   the longest-lived its leaning makes worth the work, or the cheapest that will serve. The
##   mercantile and the hierarchical build to last; the close-knit make do with timber.
## A town's plan goes by its people's ways alone (TownPlans.ready), not its ruler's
## temperament, faith or rule: it's laid out for generations.
enum Choice {
	RAID, DEMAND, CAMPAIGN, WAR, ODDS, COVETS, KIN_WAR, RICHES, GRUDGE, PEACE, SUBMIT, SUBMIT_LIKING, REBEL, CLAIM,
	SHARE, TRADE, HOLD, PULL, STRANGERS,
	BUILD_SHELTER, BUILD_STORES, BUILD_HARVEST, BUILD_HARBOUR, BUILD_DEFENCE, BUILD_FAITH, BUILD_CHEER,
	BUILD_INDUSTRY, BUILD_PRESTIGE, BUILD_WORKSHOP,
	TAKE_UP_POTTERY, TAKE_UP_SMITHING, TAKE_UP_CARPENTRY, TAKE_UP_WEAVING, TAKE_UP_DYEING, TAKE_UP_TANNING,
	TAKE_UP_MASONRY, TAKE_UP_BREWING, TAKE_UP_BAKING, TAKE_UP_CANDLES, TAKE_UP_GOLDSMITHING, TAKE_UP_SMOKING,
	BUILD_DENSE, SETTLE_TRADE, PLAN_GRAND, PLAN_MARKET, PLAN_PRECINCT, PLAN_CITADEL, GROW_NOT_SPLIT,
	WALL_SOON, WALL_INNER, BRIDGE,
}
## How each choice weighs each leaning, a row for each Choice in Lean's order (warlike,
## mercantile, devout, open, close-knit, hierarchical).
const WEIGHTS: Array[float] = [
	0.6, 0.0, 0.0, 0.0, 0.0, 0.0,  # RAID
	0.6, 0.0, 0.0, 0.0, 0.0, 0.0,  # DEMAND
	0.6, 0.0, 0.0, 0.0, 0.0, 0.0,  # CAMPAIGN
	1.0, 0.0, 0.0, 0.0, 0.0, 0.0,  # WAR
	-0.35, 0.0, 0.0, 0.0, 0.0, 0.0,  # ODDS
	86.0, 0.0, 0.0, 0.0, 0.0, 0.0,  # COVETS (affinity)
	0.0, 0.0, 0.0, 0.0, -1.0, 0.0,  # KIN_WAR
	0.0, 1.0, 0.0, 0.0, 0.0, 0.0,  # RICHES
	14.0, 0.0, 0.0, 0.0, 0.0, 0.0,  # GRUDGE (affinity)
	-0.5, 0.0, 0.0, 0.0, 0.0, 0.0,  # PEACE
	0.0, 0.0, 0.0, 0.0, 0.0, 1.0,  # SUBMIT
	0.0, 0.0, 0.0, 0.0, 0.0, -1.2,  # SUBMIT_LIKING
	0.0, 0.0, 0.0, 0.0, 0.0, 0.168,  # REBEL
	0.6, 0.0, 0.0, 0.0, 0.0, -0.3,  # CLAIM
	0.0, 0.0, 0.0, 0.0, 1.0, 0.0,  # SHARE
	0.0, 1.0, 0.0, 0.0, 0.0, 0.0,  # TRADE
	0.0, 0.0, 0.5, 0.0, 0.0, 0.0,  # HOLD
	0.0, 0.0, 1.0, 0.0, 0.0, 0.0,  # PULL
	0.0, 0.0, 0.0, 1.0, 0.0, 0.0,  # STRANGERS
	0.0, 0.0, 0.0, 0.0, 0.0, 0.0,  # BUILD_SHELTER
	0.0, -0.5, 0.0, 0.0, 0.3, 0.0,  # BUILD_STORES: the self-sufficient and close-knit lay up stores
	0.0, -0.3, 0.0, 0.0, 0.0, 0.0,  # BUILD_HARVEST
	0.0, 0.7, 0.0, 0.4, 0.0, 0.0,  # BUILD_HARBOUR: the mercantile and open look out to sea
	0.5, 0.3, 0.0, -0.5, 0.0, 0.3,  # BUILD_DEFENCE: the warlike and insular wall themselves in; the mercantile see worth in it
	0.0, 0.0, 1.2, 0.0, 0.0, 0.0,  # BUILD_FAITH
	0.0, 0.5, -0.4, 0.5, 0.0, 0.0,  # BUILD_CHEER: the mercantile, open and worldly keep inns
	0.3, 0.3, 0.0, 0.0, 0.0, 0.0,  # BUILD_INDUSTRY
	0.0, 0.3, 0.3, 0.0, 0.0, 0.7,  # BUILD_PRESTIGE: the hierarchical build to be seen
	0.0, 0.6, 0.0, 0.2, 0.0, 0.0,  # BUILD_WORKSHOP: the mercantile keep artisans
	0.0, 0.0, 0.0, 0.0, 0.3, 0.0,  # TAKE_UP_POTTERY: homely trades for the close-knit
	0.6, 0.0, 0.0, 0.0, 0.0, 0.0,  # TAKE_UP_SMITHING: the warlike want smiths
	0.0, 0.0, 0.0, 0.0, 0.3, 0.0,  # TAKE_UP_CARPENTRY
	0.0, 0.3, 0.0, 0.0, 0.3, 0.0,  # TAKE_UP_WEAVING
	0.0, 0.5, 0.0, 0.3, 0.0, 0.4,  # TAKE_UP_DYEING: finery, for trade and for rank
	0.3, 0.0, 0.0, -0.3, 0.0, 0.0,  # TAKE_UP_TANNING: leather for the warlike and the insular
	0.0, 0.0, 0.5, 0.0, 0.0, 0.5,  # TAKE_UP_MASONRY: carving for the gods and the great
	0.0, 0.3, -0.4, 0.4, 0.0, 0.0,  # TAKE_UP_BREWING: the worldly and open
	0.0, 0.0, 0.0, 0.0, 0.4, -0.3,  # TAKE_UP_BAKING: the close-knit and egalitarian, bread for all
	0.0, 0.0, 0.6, 0.0, 0.0, 0.0,  # TAKE_UP_CANDLES: candles for the temple
	0.0, 0.4, 0.0, 0.0, 0.0, 0.8,  # TAKE_UP_GOLDSMITHING: the hierarchical adorn their rulers
	0.0, -0.3, 0.0, -0.3, 0.3, 0.0,  # TAKE_UP_SMOKING: the self-sufficient put food by
	0.2, 0.4, 0.0, -0.4, 0.3, 0.5,  # BUILD_DENSE: the ordered, the mercantile and the close-knit pack in
	0.0, 1.0, 0.0, 0.4, -0.3, 0.0,  # SETTLE_TRADE: the mercantile and open settle where trade is easy
	0.0, 0.0, 0.0, 0.0, 0.0, 1.0,  # PLAN_GRAND: the hierarchical lay grand streets and a planned centre
	0.0, 1.0, 0.0, 0.3, 0.0, 0.0,  # PLAN_MARKET: the mercantile lay out market squares
	0.0, 0.0, 1.0, 0.0, 0.0, 0.0,  # PLAN_PRECINCT: the devout pave temple precincts
	1.0, 0.0, 0.0, -0.3, 0.0, -0.5,  # PLAN_CITADEL: the warlike raise citadels; the ordered keep the centre
	0.0, 0.0, 0.0, -0.4, 0.6, 0.0,  # GROW_NOT_SPLIT: the close-knit grow rather than split; the open split
	0.7, 0.0, 0.0, -0.3, 0.0, 0.5,  # WALL_SOON: the warlike and the ordered wall themselves in soon
	0.6, 0.0, 0.0, 0.0, 0.3, 0.5,  # WALL_INNER: the warlike and the ordered keep their old walls as an inner one
	0.2, 0.4, 0.0, 0.0, -0.3, 0.5,  # BRIDGE: the mercantile and the ordered build bridges to last; the close-knit make do with timber
]

# --- A people's ways ---------------------------------------------------------------------------

## Each people is born with ways of its own (born, from its seed): one strong, of BORN_STRONG
## (for or against), another lesser, of BORN_LESSER, and the rest mild, within BORN_MILD.
const BORN_STRONG := Vector2(0.5, 0.8)
const BORN_LESSER := Vector2(0.3, 0.5)
const BORN_MILD := 0.15
## What befalls a people and moves its ways (feel), counted over the year among its towns:
## - WON: raids won, wars won and towns taken;
## - KILLED: its people killed fighting;
## - RAIDED: raids on it by other peoples;
## - TRADED: trade done;
## - TAUGHT: what it learned from other peoples;
## - HARDSHIP: famines and sickness breaking out;
## - SHARED: food shared with its own in need;
## - QUARREL: towns splitting in a quarrel;
## - DEFIED: risings, break-aways, claims to a throne and refusals of tribute;
## - BOWED: submitting to tribute or for protection, and kingdoms proclaimed.
enum Felt { WON, KILLED, RAIDED, TRADED, TAUGHT, HARDSHIP, SHARED, QUARREL, DEFIED, BOWED }
## How far a year of each, at the most beyond the world's peoples' share of it (see yearly),
## moves the leanings, a row for each Felt in Lean's order: victory makes a people warlike,
## its dead peaceable, raids by strangers warier of them and readier to fight, trade
## mercantile, learning from strangers open, hardship devout, sharing close-knit, quarrels
## loose-knit, defiance egalitarian and bowing hierarchical.
const IMPULSES: Array[float] = [
	0.02, 0.0, 0.0, 0.0, 0.0, 0.0,  # WON
	-0.02, 0.0, 0.0, 0.0, 0.0, 0.0,  # KILLED
	0.01, 0.0, 0.0, -0.02, 0.0, 0.0,  # RAIDED
	0.0, 0.02, 0.0, 0.0, 0.0, 0.0,  # TRADED
	0.0, 0.0, 0.0, 0.02, 0.0, 0.0,  # TAUGHT
	0.0, 0.0, 0.02, 0.0, 0.0, 0.0,  # HARDSHIP
	0.0, 0.0, 0.0, 0.0, 0.02, 0.0,  # SHARED
	0.0, 0.0, 0.0, 0.0, -0.02, 0.0,  # QUARREL
	0.0, 0.0, 0.0, 0.0, 0.0, -0.02,  # DEFIED
	0.0, 0.0, 0.0, 0.0, 0.0, 0.02,  # BOWED
]
## A month of famine is felt as FAMINE_FELT of a hardship (sickness breaking out is one).
const FAMINE_FELT := 1.0 / 3.0
## A people's share of each is weighed against the world's, a town's worth of it (at least
## FELT_FLOOR a town) counting fully. Each year its ways drift back RELAX of the way to those
## it was born with, and never further from them than MOST_DRIFT.
const FELT_FLOOR := 0.02
const RELAX := 0.05
const MOST_DRIFT := 0.6
## The annals tell when a people's leaning reaches NOTED (for or against), and when it falls
## back under UNNOTED; the panel names those it has.
const NOTED := 0.4
const UNNOTED := 0.3


## Town `t`'s leanings, in Lean's order: its people's ways, its ruler's temperament, its
## faith's tenets and its rule, added up.
static func vector(world: WorldData, t: int) -> PackedFloat64Array:
	var towns := world.towns
	var lean := world.cultures.ways_of(towns.culture[t])
	var i := towns.leader[t]
	if Leaders._is(world, t, i, towns.leader_born[t]):
		_add(lean, TEMPERS, Leaders.temper(world, i))
	var f := towns.faith[t]
	if f >= 0:
		var tenets := world.faiths.tenets[f]
		for tenet in Faiths.Tenet.size():
			if tenets & (1 << tenet):
				_add(lean, TENETS, tenet)
	_add(lean, RULES, Leaders.rule(towns, t))
	return lean


## One of town `t`'s leanings (Lean): what vector has, to the last digit (added up in the
## same order), without making the whole of it.
static func of(world: WorldData, t: int, lean: int) -> float:
	var towns := world.towns
	var value := world.cultures.way(towns.culture[t], lean) if towns.culture[t] >= 0 else 0.0
	var i := towns.leader[t]
	if Leaders._is(world, t, i, towns.leader_born[t]):
		value += TEMPERS[Leaders.temper(world, i) * COUNT + lean]
	var f := towns.faith[t]
	if f >= 0:
		var tenets := world.faiths.tenets[f]
		for tenet in Faiths.Tenet.size():
			if tenets & (1 << tenet):
				value += TENETS[tenet * COUNT + lean]
	return value + RULES[Leaders.rule(towns, t) * COUNT + lean]


## How readily town `t` makes `choice`, against the usual: e^(its weights × leanings).
static func ready(world: WorldData, t: int, choice: int) -> float:
	return exp(shift(world, t, choice))


## How much `choice`'s threshold moves for town `t` (its weights × leanings), for choices
## weighed in affinity (COVETS, GRUDGE): weigh(vector(world, t), choice), to the last
## digit, from only the leanings the choice weighs.
static func shift(world: WorldData, t: int, choice: int) -> float:
	var total := 0.0
	var row := choice * COUNT
	for k in COUNT:
		if WEIGHTS[row + k] != 0.0:
			total += WEIGHTS[row + k] * of(world, t, k)
	return total


## `choice`'s weights times leanings `lean`.
static func weigh(lean: PackedFloat64Array, choice: int) -> float:
	var total := 0.0
	var row := choice * COUNT
	for k in COUNT:
		total += WEIGHTS[row + k] * lean[k]
	return total


## Person `i`'s leanings, for a choice of their own (a claim to a throne): their people's
## ways, their temperament and their town's faith.
static func of_person(world: WorldData, i: int) -> PackedFloat64Array:
	var t := world.people.town[i]
	var lean := world.cultures.ways_of(world.towns.culture[t])
	_add(lean, TEMPERS, Leaders.temper(world, i))
	var f := world.towns.faith[t]
	if f >= 0:
		for tenet in Faiths.Tenet.size():
			if world.faiths.tenets[f] & (1 << tenet):
				_add(lean, TENETS, tenet)
	return lean


static func _add(lean: PackedFloat64Array, table: Array[float], row: int) -> void:
	var at := row * COUNT
	for k in COUNT:
		lean[k] += table[at + k]


# --- Ways --------------------------------------------------------------------------------------

## The ways a people is born with, from its seed (see BORN_STRONG), in Lean's order.
static func born(seed_value: int) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, "ways"])
	var ways := PackedFloat32Array()
	for k in COUNT:
		ways.append(rng.randf_range(-BORN_MILD, BORN_MILD))
	var strong := rng.randi_range(0, COUNT - 1)
	var lesser := (strong + rng.randi_range(1, COUNT - 1)) % COUNT
	ways[strong] = rng.randf_range(BORN_STRONG.x, BORN_STRONG.y) * (1.0 if rng.randf() < 0.5 else -1.0)
	ways[lesser] = rng.randf_range(BORN_LESSER.x, BORN_LESSER.y) * (1.0 if rng.randf() < 0.5 else -1.0)
	return ways


## Something has befallen town `t`'s people (Felt), `amount` times.
static func feel(world: WorldData, t: int, what: Felt, amount := 1.0) -> void:
	if t < 0 or t >= world.towns.culture.size() or world.towns.culture[t] < 0:
		return
	var cultures := world.cultures
	var k := world.towns.culture[t] * Felt.size() + what
	if k < cultures.felt.size():
		cultures.felt[k] += amount


## Once a year each people's ways drift with what befell it, against what befell the world's
## peoples: for each thing felt (Felt), by how far its towns' share of it stood from the
## world's, as a share of that (or of FELT_FLOOR, if more), up to the whole of it either
## way, times its IMPULSES. So a people that won more than most grows warlike, and one that
## traded less than most self-sufficient. The annals tell of each way a people grows into or
## out of (NOTED). Then each people's tongue moves towards its next sound change, the further
## the more its ways moved (Names.yearly).
static func yearly(world: WorldData, day: int) -> void:
	var cultures := world.cultures
	var towns := world.towns
	cultures.fit()
	var peoples := cultures.count()
	var kinds := Felt.size()
	var counts := PackedInt32Array()
	counts.resize(peoples)
	counts.fill(0)
	var all := 0
	for t in towns.culture.size():
		if towns.culture[t] >= 0:
			counts[towns.culture[t]] += 1
			all += 1
	var before := cultures.drift.duplicate()
	if all > 0:
		for p in peoples:
			for k in COUNT:
				cultures.drift[p * COUNT + k] *= 1.0 - RELAX
		for felt in kinds:
			var total := 0.0
			for p in peoples:
				total += cultures.felt[p * kinds + felt]
			var usual := total / all
			var scale := maxf(usual, FELT_FLOOR)
			for p in peoples:
				if counts[p] == 0:
					continue
				var beyond := clampf((cultures.felt[p * kinds + felt] / counts[p] - usual) / scale, -1.0, 1.0)
				for k in COUNT:
					cultures.drift[p * COUNT + k] += IMPULSES[felt * COUNT + k] * beyond
		for k in cultures.drift.size():
			cultures.drift[k] = clampf(cultures.drift[k], -MOST_DRIFT, MOST_DRIFT)
	cultures.felt.fill(0.0)
	var moved := PackedFloat32Array()  # How far each people's ways moved this year, all told.
	moved.resize(peoples)
	for p in peoples:
		var sum := 0.0
		for k in COUNT:
			sum += absf(cultures.drift[p * COUNT + k] - before[p * COUNT + k])
		moved[p] = sum
		if counts[p] > 0:
			_tell_ways(world, p, day)
	Names.yearly(world, moved, counts, day)  # Their tongues change, the sooner the more they moved.


## The annals tell of each way people `p` has grown into or out of since they last did.
static func _tell_ways(world: WorldData, p: int, day: int) -> void:
	var cultures := world.cultures
	var was := cultures.noted[p]
	var now := noted_ways(cultures, p, was)
	if now == was:
		return
	cultures.noted[p] = now
	var name := cultures.people_name(p)
	for k in COUNT:
		for side in 2:
			var bit := 1 << (k * 2 + side)
			var word := NAMES[k] if side == 0 else OPPOSITES[k]
			if now & bit and not was & bit:
				Annals.tell(world, day, Chronicle.Kind.WAYS, "The %s grew %s." % [name, word])
			elif was & bit and not now & bit:
				Annals.tell(world, day, Chronicle.Kind.WAYS, "The %s were %s no more." % [name, word])


## The ways people `p` is known for now (bits: 2 × Lean for each leaning, + 1 against it),
## from those noted before (`was`): a way is noted at NOTED, and kept until under UNNOTED.
static func noted_ways(cultures: Cultures, p: int, was: int) -> int:
	var now := 0
	for k in COUNT:
		var v := cultures.way(p, k)
		for side in 2:
			var bit := 1 << (k * 2 + side)
			var toward := v if side == 0 else -v
			if toward >= NOTED or (was & bit and toward >= UNNOTED):
				now |= bit
	return now


## People `p`'s noted ways, strongest first: "warlike and close-knit", or "".
static func ways_text(cultures: Cultures, p: int) -> String:
	var found := []
	for k in COUNT:
		for side in 2:
			if cultures.noted[p] & (1 << (k * 2 + side)):
				found.append([absf(cultures.way(p, k)), NAMES[k] if side == 0 else OPPOSITES[k]])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var names := PackedStringArray()
	for entry: Array in found:
		names.append(entry[1])
	return Towns._list(names)


## The panel's line on town `t`'s ways: its people's, and where its own lean further, why:
## "Ways: the Kavari are warlike and close-knit · Ostra, with its bold chief and its faith of
## war: very warlike, egalitarian".
static func describe(world: WorldData, t: int) -> String:
	var towns := world.towns
	var cultures := world.cultures
	var p := towns.culture[t]
	if p < 0:
		return ""
	var ways := ways_text(cultures, p)
	var text := "Ways: the %s %s" % [cultures.people_name(p), "are " + ways if not ways.is_empty() else "keep to no extreme"]
	var lean := vector(world, t)
	var own := cultures.ways_of(p)
	var leanings := PackedStringArray()
	var moved := PackedFloat32Array()  # By leaning: what moved it, besides the people's ways.
	moved.resize(COUNT)
	moved.fill(0.0)
	for k in COUNT:
		if absf(lean[k]) >= NOTED and absf(lean[k] - own[k]) >= UNNOTED - BORN_MILD:
			leanings.append(("very " if absf(lean[k]) >= 1.0 else "") + (NAMES[k] if lean[k] > 0.0 else OPPOSITES[k]))
			moved[k] = 1.0
	if leanings.is_empty():
		return text
	var why := PackedStringArray()
	var i := towns.leader[t]
	if Leaders._is(world, t, i, towns.leader_born[t]) and _moves(TEMPERS, Leaders.temper(world, i), moved):
		why.append("its %s %s" % [Leaders.TEMPER_NAMES[Leaders.temper(world, i)], Realms.ruler_title(world, t)
				if Leaders.rule(towns, t) == Leaders.Rule.CHIEF else ("speaker" if Leaders.rule(towns, t) == Leaders.Rule.COUNCIL
				else "elder")])
	var f := towns.faith[t]
	if f >= 0:
		for tenet in Faiths.Tenet.size():
			if world.faiths.tenets[f] & (1 << tenet) and _moves(TENETS, tenet, moved):
				why.append("its faith of " + Faiths.TENET_NAMES[tenet])
	if _moves(RULES, Leaders.rule(towns, t), moved):
		why.append("its council")
	return "%s · %s%s: %s" % [text, towns.town_name[t], ", with " + Towns._list(why) if not why.is_empty() else "",
			", ".join(leanings)]


## Whether `table`'s row moves any of the leanings marked in `moved`.
static func _moves(table: Array[float], row: int, moved: PackedFloat32Array) -> bool:
	for k in COUNT:
		if moved[k] > 0.0 and table[row * COUNT + k] != 0.0:
			return true
	return false
