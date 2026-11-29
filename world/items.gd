class_name Items
extends RefCounted
## The tools people make once they know how (see Knowledge), boats and war gear among them.
## Each kind comes from a tech, is made at camp from wood, stone and clay over a few days'
## work, and is kept in its town's stock (Towns.items). A worker takes one for a trip when
## one is free and gets its bonus (People), and each trip may wear it out. Grinding stones
## and pots stay at camp, and wear out slowly. Raiders take shields, swords and armour
## along (see Parties). The numbers are starting points; see docs/humans-plan.md.
##
## Some kinds can be made of metal (CAN_BE_METAL), once a town works it and has the bars:
## copper, then bronze, then iron (METALS). Metal ones work better (METAL_BONUS), wear out
## less (METAL_WEAR), and are counted apart in each town's stock (Towns.metal_items). Swords
## are only ever metal.
##
## Every table has one entry per Kind, in order. Saves store kinds as numbers: only ever
## add new ones at the end.

enum Kind {
	SPEAR, BOW, NET, BASKET, AXE, QUERN, DIGGING_STICK, HOE, SICKLE, POT, FISH_TRAP, FISHING_ROD, CANOE, PLOUGH, RAFT,
	SHIELD, SWORD, ARMOUR,
}
const NAMES: Array[String] = [
	"spear", "bow", "net", "basket", "axe", "grinding stone", "digging stick", "hoe", "sickle", "pot",
	"fish trap", "fishing rod", "canoe", "plough", "raft", "shield", "sword", "suit of armour",
]
const PLURALS: Array[String] = [
	"spears", "bows", "nets", "baskets", "axes", "grinding stones", "digging sticks", "hoes", "sickles", "pots",
	"fish traps", "fishing rods", "canoes", "ploughs", "rafts", "shields", "swords", "suits of armour",
]
## The tech that lets a town make each.
const TECHS: Array[int] = [
	Knowledge.Tech.SPEARS, Knowledge.Tech.BOWS, Knowledge.Tech.NETS, Knowledge.Tech.BASKETS, Knowledge.Tech.AXES,
	Knowledge.Tech.GRINDING, Knowledge.Tech.DIGGING_STICKS, Knowledge.Tech.HOES, Knowledge.Tech.SICKLES,
	Knowledge.Tech.POTTERY, Knowledge.Tech.FISH_TRAPS, Knowledge.Tech.FISHING_RODS, Knowledge.Tech.CANOES,
	Knowledge.Tech.PLOUGH, Knowledge.Tech.RAFTS, Knowledge.Tech.SHIELDS, Knowledge.Tech.SWORDS, Knowledge.Tech.ARMOUR,
]
## What making one takes: logs of wood (for pots, to fire them), stones, loads of clay, and
## days of work. A town without stone or clay near its camp makes do without. A metal one
## takes a bar of metal (BARS) instead of the stone.
const WOOD: Array[float] = [0.5, 1.0, 0.0, 0.0, 0.5, 0.0, 0.3, 0.5, 0.5, 0.5, 0.3, 0.2, 3.0, 2.0, 3.0, 1.0, 0.5, 1.0]
const STONE: Array[float] = [0.0, 0.0, 0.0, 0.0, 1.0, 3.0, 0.0, 1.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
const CLAY: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 2.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
const DAYS: Array[float] = [2.0, 4.0, 4.0, 2.0, 4.0, 6.0, 1.0, 3.0, 3.0, 2.0, 2.0, 1.0, 8.0, 4.0, 3.0, 3.0, 5.0, 6.0]
## The chance one wears out or breaks on a trip it's taken on, or, for those kept at camp
## (KEPT), in a month.
const WEAR: Array[float] = [0.04, 0.03, 0.05, 0.04, 0.02, 0.01, 0.06, 0.03, 0.03, 0.02, 0.05, 0.04, 0.01, 0.03, 0.03,
		0.05, 0.02, 0.03]
## How much more a fisher catches with each (1 for tools that aren't for fishing): spears for
## spearfishing, then rods, traps and nets, and most from a canoe, out on the water.
const CATCH: Array[float] = [1.2, 1.0, 1.5, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.5, 1.3, 1.8, 1.0, 1.0, 1.0, 1.0, 1.0]
## The fishing tools, best first: a town makes the best it knows for its fishers.
const FISHING: Array[int] = [Kind.CANOE, Kind.NET, Kind.FISH_TRAP, Kind.FISHING_ROD]
## The boats, best first: anyone carrying one can cross deep water (see People), and a
## canoe also takes a fisher out onto it.
const BOATS: Array[int] = [Kind.CANOE, Kind.RAFT]
const KEPT := 1 << Kind.QUERN | 1 << Kind.POT
## War gear: what raiders take along (see Parties), and what a town's fighters count in a
## fight (Diplomacy).
const WAR_GEAR := 1 << Kind.SHIELD | 1 << Kind.SWORD | 1 << Kind.ARMOUR
## The kinds that can be made of metal, and those that are only ever metal.
const CAN_BE_METAL := 1 << Kind.SPEAR | 1 << Kind.AXE | 1 << Kind.HOE | 1 << Kind.SICKLE | 1 << Kind.PLOUGH \
		| 1 << Kind.SWORD | 1 << Kind.ARMOUR
const ALWAYS_METAL := 1 << Kind.SWORD
## The metals, by grade (Knowledge.metal): none, copper, bronze, iron. Metal tools work
## METAL_BONUS times as well (for each grade) and wear out METAL_WEAR times as often.
const METALS: Array[String] = ["stone", "copper", "bronze", "iron"]
const METAL_BONUS: Array[float] = [1.0, 1.25, 1.4, 1.5]
const METAL_WEAR := 0.4
## The bars a metal tool takes, by grade: copper, tin and iron. Bronze is three parts copper
## to one of tin.
const BARS: Array[Vector3] = [Vector3.ZERO, Vector3(1.0, 0.0, 0.0), Vector3(0.75, 0.25, 0.0), Vector3(0.0, 0.0, 1.0)]
## People.tool holds a Kind plus one, plus METAL_BIT when it's metal.
const METAL_BIT := 128
## Each grinding stone serves QUERN_SERVES people, and each pot keeps POT_HOLDS days of food.
const QUERN_SERVES := 10
const POT_HOLDS := 100.0
## None, for a person carrying nothing (People.tool holds a Kind plus one).
const NONE := -1


## The kind of tool that makes `tech`, or NONE.
static func of_tech(tech: int) -> int:
	return TECHS.find(tech)


static func can_be_metal(kind: int) -> bool:
	return CAN_BE_METAL & (1 << kind) != 0


## The kind of tool someone holds (People.tool), or NONE.
static func kind_of(held: int) -> int:
	return (held & ~METAL_BIT) - 1 if held > 0 else NONE


## Whether the tool someone holds (People.tool) is metal.
static func is_metal(held: int) -> bool:
	return held & METAL_BIT != 0


## "a hoe" or "3 hoes".
static func amount(kind: int, n: int) -> String:
	return ("an " if NAMES[kind][0] in "aeiou" else "a ") + NAMES[kind] if n == 1 else "%d %s" % [n, PLURALS[kind]]
