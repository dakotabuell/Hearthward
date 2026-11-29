class_name Arms
extends RefCounted
## Weapons and armour of quality (docs/humans-plan.md, Phase 8f).
##
## Every town has a craft skill, from 0 to 1, for each of its arms (KINDS: spears, bows,
## swords, shields and armour; Towns.arms_skill). It grows with practice: with each one made
## (MAKE), and each trip out with one (USE): hunting and fishing teach a town's bowyers and
## spear makers what makes a good bow or spear, raids and wars its swordsmiths and armourers.
## Working metal at all teaches the smiths a little (SMITH). Unpractised, a skill fades
## (FADE a month, towards FLOOR). So a village that lives by hunting comes to make fine bows,
## warlike or not, and a town of smiths fine swords. A town that splits off takes its skills
## with it.
##
## Each piece takes its quality from its town's skill when it's made, give or take a little
## (SPREAD), and each town keeps the average quality of its stock of each (Towns.arms_quality).
## A town at war, or with weapons for fewer than half its men, makes its arms in a hurry: in
## HURRIED of the time, HURRY the cruder; so a town that must arm many makes many middling
## swords.
##
## Quality has grades (GRADES): crude, plain, fine and masterwork. Plain (0.5) is as arms were
## before they had quality, so a world of plain arms fights as it did.
## - A weapon's damage (its strength in a fight: DAMAGE) is damage_factor times as much: from
##   0.75 (the crudest) to 1.25 (the finest).
## - Its handling (HANDLING) is handling_factor times as much: from 0.8 to 1.2. Handling makes
##   critical hits (CRIT of the blows, at a handling of 1): blows that strike past shields and
##   armour (Diplomacy._struck).
## - Shields and armour guard against the rest protection times as well, and make their
##   wearer fight boost times as hard.
## - Hunters' bows and spears hunt handling_factor times as well.
## A fighter takes the best weapon their town has free, by its damage as made (People.arm): a
## hunting village with fine bows sends archers.

## The arms with a quality, in the order of Towns.arms_skill and arms_quality.
const KINDS: Array[int] = [Items.Kind.SPEAR, Items.Kind.BOW, Items.Kind.SWORD, Items.Kind.SHIELD, Items.Kind.ARMOUR]
## The weapons a fighter may take, strongest first.
const WEAPONS: Array[int] = [Items.Kind.SWORD, Items.Kind.SPEAR, Items.Kind.BOW]
## What their makers are called, in KINDS order.
const MAKERS: Array[String] = ["spear makers", "bowyers", "swordsmiths", "shield makers", "armourers"]
## Each weapon's damage and handling, at plain quality (by Items.Kind); someone with none
## fights with a club (CLUB_DAMAGE, CLUB_HANDLING).
const DAMAGE := {Items.Kind.SPEAR: 1.2, Items.Kind.BOW: 1.2, Items.Kind.SWORD: 1.6}
const HANDLING := {Items.Kind.SPEAR: 1.0, Items.Kind.BOW: 1.2, Items.Kind.SWORD: 1.2}
const CLUB_DAMAGE := 1.0
const CLUB_HANDLING := 0.6
## The share of blows that are critical, at a handling of 1.
const CRIT := 0.1
## The grades, and the quality each starts at.
const GRADES: Array[String] = ["crude", "plain", "fine", "masterwork"]
const GRADE_FROM: Array[float] = [0.0, 0.35, 0.65, 0.85]
## A new world's towns' skill (plain), and where an unpractised one fades to, by FADE of the
## gap a month.
const START := 0.5
const FLOOR := 0.3
const FADE := 0.0025
## Practice: the share of the gap to perfect skill each piece made closes (MAKE), each trip
## out with one (USE), and, for the swordsmiths and armourers, each piece of metal worked
## (SMITH).
const MAKE := 0.03
const USE := 0.006
const SMITH := 0.01
## A piece's quality is its town's skill, give or take SPREAD; in a hurry, HURRY less, made
## in HURRIED of the time.
const SPREAD := 0.1
const HURRY := 0.15
const HURRIED := 0.6
## Towns.arms_renown's bit for each kind, once its makers are known far and wide.
const RENOWN_FROM := 0.85


## Where a kind of arms is in KINDS, or -1 if it has no quality.
static func index_of(kind: int) -> int:
	return KINDS.find(kind)


## A town's skill at making a kind of arms (START for one with no quality).
static func skill(towns: Towns, t: int, kind: int) -> float:
	var at := index_of(kind)
	return towns.arms_skill[t * KINDS.size() + at] if at >= 0 else START


## The average quality of a town's stock of a kind of arms (START for one with no quality).
static func quality(towns: Towns, t: int, kind: int) -> float:
	var at := index_of(kind)
	return towns.arms_quality[t * KINDS.size() + at] if at >= 0 else START


## "crude", "plain", "fine" or "masterwork".
static func grade(value: float) -> String:
	var at := 0
	for g in GRADES.size():
		if value >= GRADE_FROM[g]:
			at = g
	return GRADES[at]


static func damage_factor(value: float) -> float:
	return 0.75 + 0.5 * value


static func handling_factor(value: float) -> float:
	return 0.8 + 0.4 * value


## A shield's or armour's guard (the share of a blow's chance to kill that gets through it,
## as Diplomacy has it at plain quality), at this quality.
static func protection(guard: float, value: float) -> float:
	return 1.0 - (1.0 - guard) * (0.5 + value)


## How much harder a shield or armour makes its wearer fight (`bonus` at plain quality), at
## this quality.
static func boost(bonus: float, value: float) -> float:
	return 1.0 + (bonus - 1.0) * (0.5 + value)


## A weapon's damage as a town makes it: by kind (a club for anything else), metal
## (Items.METAL_BONUS of the town's grade) and quality.
static func weapon_damage(towns: Towns, t: int, kind: int, metal: bool) -> float:
	if not DAMAGE.has(kind):
		return CLUB_DAMAGE
	var better := Items.METAL_BONUS[towns.metal_grade(t)] if metal else 1.0
	return DAMAGE[kind] * better * damage_factor(quality(towns, t, kind))


## The share of a weapon's blows that are critical, as a town makes it (a club's for anything
## else).
static func crit_rate(towns: Towns, t: int, kind: int) -> float:
	if not HANDLING.has(kind):
		return CRIT * CLUB_HANDLING
	return CRIT * HANDLING[kind] * handling_factor(quality(towns, t, kind))


## A piece of arms (or a metal tool) made by town `t`, which had `had` of the kind before it
## (or replaces one, if `replaces`): its quality joins the town's stock, and its making
## practises its makers. `cruder`: how much the cruder it comes out, forged over a wood fire
## for want of charcoal (Humans.FORGE_CRUDER). Returns its quality (START for a kind with
## none).
static func made(world: WorldData, t: int, kind: int, metal: bool, hurried: bool, had: int, replaces: bool,
		day: int, cruder := 0.0) -> float:
	var towns := world.towns
	if metal:
		for smithed: int in [Items.Kind.SWORD, Items.Kind.ARMOUR]:
			if smithed != kind:
				practise(world, t, smithed, SMITH, day)
	var at := index_of(kind)
	if at < 0:
		return START
	var k := t * KINDS.size() + at
	var roll := Towns._roll(world, 3000041 + t, day, 100 + kind)
	var made_well := clampf(towns.arms_skill[k] + (roll * 2.0 - 1.0) * SPREAD - (HURRY if hurried else 0.0) - cruder,
			0.0, 1.0)
	if replaces and had > 0:
		towns.arms_quality[k] += (made_well - towns.arms_quality[k]) / had
	else:
		towns.arms_quality[k] = (towns.arms_quality[k] * had + made_well) / (had + 1)
	practise(world, t, kind, MAKE, day)
	return made_well


## A town's makers of a kind of arms learn a little (`rate` of the gap to perfect skill),
## and are told of far and wide once they're masters.
static func practise(world: WorldData, t: int, kind: int, rate: float, day: int) -> void:
	var at := index_of(kind)
	if at < 0:
		return
	var towns := world.towns
	var k := t * KINDS.size() + at
	towns.arms_skill[k] += (1.0 - towns.arms_skill[k]) * rate
	if towns.arms_skill[k] >= RENOWN_FROM and towns.arms_renown[t] & (1 << at) == 0:
		towns.arms_renown[t] |= 1 << at
		world.chronicle.add(day, Chronicle.Kind.MADE, "The %s of %s of the %s are known far and wide: few make finer %s." % [
				MAKERS[at], towns.town_name[t], world.cultures.people_name(towns.culture[t]), Items.PLURALS[kind]], t)


## A town's month: its unpractised skills fade a little.
static func monthly(world: WorldData, t: int) -> void:
	var towns := world.towns
	for at in KINDS.size():
		var k := t * KINDS.size() + at
		towns.arms_skill[k] += (FLOOR - towns.arms_skill[k]) * FADE


## Whether a town makes its arms in a hurry (see HURRY): at war, or with weapons for fewer
## than half its men.
static func hurried(towns: Towns, t: int) -> bool:
	var weapons := 0
	for kind: int in WEAPONS:
		weapons += towns.tool_count(t, kind)
	return towns.at_war[t] == 1 or weapons * 2 < towns.men[t]
