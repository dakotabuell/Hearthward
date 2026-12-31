class_name Knowledge
extends RefCounted
## What people can come to know: the tech tree. Each town knows a set of techs (see Towns),
## and learns more by doing: every trip its people make moves on the techs that trip's
## work teaches, and a tech is learned once its LESSONS are done. Towns also learn from
## the towns they know, fastest from their own people (see Towns). Each tech brings a small
## change: a tool to make (see Items), food that keeps, a new building, a new way to farm.
## See docs/humans-plan.md for the tree to come.
##
## Every table below has one entry per Tech, in order. Saves store what towns know as bits
## of Tech: only ever add new ones at the end. Techs below WORD are bits of one number (a
## town's known, and forgotten), the rest bits of a second (known_more, forgotten_more), as
## tech - WORD: see has and bit.

enum Tech {
	SPEARS, NETS, BASKETS, AXES, DRYING, BOWS, GRINDING, STORAGE, HUTS,
	GARDENS, DIGGING_STICKS, FIELDS, HOES, SICKLES, POTTERY, IRRIGATION, WELLS,
	FISH_TRAPS, FISHING_RODS, CANOES,
	HENS, CATTLE, HORSES, PLOUGH,
	RAFTS,
	SPIRITS, SHAMANS, SACRED_PLACES, FESTIVALS, SHRINES, PRIESTS, COUNCILS, CHIEFDOMS,
	HERBS, SANITATION,
	COPPER, BRONZE, IRON, SHIELDS, ARMOUR, SWORDS, WEAVING, DYEING,
	PALISADES, SIEGECRAFT, MASONRY, KINGSHIP, SIEGE_ENGINES,
	ROADS, TOWN_PLANNING,
	BREWING, INNS,
	FORESTRY,
	CHARCOAL, CANDLES, LAMPS,
	BARNS, WATERMILLS, WINDMILLS,
	PLANK_BOATS, SAILS,
	KILNS, HORSE_MILLS, OIL_PRESSES,
	SAWMILLS, FULLING, TRIP_HAMMERS, GUILDS,
	ENGINEERING,
}
## Techs from WORD on are bits of a town's second number (see the top).
const WORD := 64
enum Category { TOOLS, FOOD, BUILDING, FARMING, BELIEF, SOCIETY, HEALING, METALS, WAR, CLOTH }

const NAMES: Array[String] = [
	"fire-hardened spears", "fishing nets", "baskets", "polished stone axes",
	"drying and smoking food", "bows and arrows", "grinding stones", "storage pits", "huts",
	"gardens", "digging sticks", "plots", "hoes", "sickles", "pottery", "irrigation", "wells",
	"fish traps", "fishing rods", "dugout canoes",
	"keeping hens", "herding cattle", "taming horses", "the plough",
	"rafts",
	"spirits and totems", "shamans", "sacred places", "seasonal festivals", "shrines", "priests and temples",
	"councils of elders", "chiefs",
	"herbal remedies", "clean camps",
	"copper working", "bronze casting", "iron working", "shields", "armour", "swords", "weaving", "dyeing",
	"palisades", "siege craft", "masonry", "kingship", "siege engines",
	"roads", "town planning",
	"brewing ale", "inns",
	"forestry",
	"charcoal burning", "tallow candles", "oil lamps",
	"barns", "watermills", "windmills",
	"plank boats", "sailing ships",
	"brick and tile kilns", "horse mills", "oil presses",
	"sawmills", "fulling mills", "hammer mills", "guilds",
	"engineering",
]
## How the chronicle puts learning it: "Ostra of the Kavari learned to ...". Techs that are
## tools (Items) aren't told when they're learned but when the first is made.
const LEARNED: Array[String] = [
	"harden their spears in the fire", "make fishing nets", "weave baskets",
	"polish stone axes", "dry and smoke food to keep it", "make bows and arrows", "grind grain between stones",
	"store food in pits", "build huts",
	"sow the seed of wild plants in gardens", "make digging sticks", "lay out plots and rotate their crops",
	"make stone hoes", "make flint sickles", "make pots of fired clay", "dig ditches to water their fields",
	"dig wells",
	"weave fish traps", "fish with hooks and lines", "hollow out canoes from tree trunks",
	"keep hens", "herd cattle", "tame horses", "plough with oxen",
	"lash logs into rafts",
	"honour the spirits of the land and its creatures", "follow shamans in their rites",
	"hold some places sacred", "keep the seasons with festivals", "build shrines", "raise temples, kept by priests",
	"take counsel together as a council of elders", "follow chiefs",
	"heal the sick with herbs", "keep their camps and water clean",
	"smelt copper and work it", "cast bronze from copper and tin", "smelt iron and forge it",
	"make shields of wicker and hide", "make armour", "forge swords",
	"spin and weave wool and linen", "dye their cloth",
	"ring their villages with palisades", "build ladders and rams to storm walls",
	"build walls and keeps of dressed stone", "crown kings", "build catapults to batter down walls",
	"lay out streets and build roads", "plan their towns",
	"brew ale from their grain", "keep inns",
	"plant and tend woods",
	"burn charcoal in clamps of turf", "make candles of tallow", "burn fish oil in lamps of clay",
	"build barns for their harvests and their herds", "grind their grain at watermills",
	"grind their grain at windmills",
	"build boats of planks and fish from them on open water", "rig their ships with sails",
	"fire bricks and roof tiles in kilns", "grind their grain at mills turned by horses",
	"press oil from seeds and olives for their lamps",
	"saw timber into planks at mills turned by water", "full their cloth at mills turned by water",
	"forge iron under hammers turned by water", "band their crafts together in guilds",
	"build bridges of stone, on arches",
]
const CATEGORIES: Array[Category] = [
	Category.TOOLS, Category.FOOD, Category.TOOLS, Category.TOOLS, Category.FOOD, Category.TOOLS, Category.FOOD,
	Category.BUILDING, Category.BUILDING,
	Category.FARMING, Category.TOOLS, Category.FARMING, Category.TOOLS, Category.TOOLS, Category.TOOLS,
	Category.FARMING, Category.BUILDING,
	Category.TOOLS, Category.TOOLS, Category.TOOLS,
	Category.FARMING, Category.FARMING, Category.FARMING, Category.TOOLS,
	Category.TOOLS,
	Category.BELIEF, Category.BELIEF, Category.BELIEF, Category.BELIEF, Category.BELIEF, Category.BELIEF,
	Category.SOCIETY, Category.SOCIETY,
	Category.HEALING, Category.HEALING,
	Category.METALS, Category.METALS, Category.METALS, Category.WAR, Category.WAR, Category.WAR,
	Category.CLOTH, Category.CLOTH,
	Category.WAR, Category.WAR, Category.BUILDING, Category.SOCIETY, Category.WAR,
	Category.BUILDING, Category.BUILDING,
	Category.FOOD, Category.SOCIETY,
	Category.FARMING,
	Category.METALS, Category.TOOLS, Category.TOOLS,
	Category.FARMING, Category.FARMING, Category.FARMING,
	Category.TOOLS, Category.TOOLS,
	Category.BUILDING, Category.FARMING, Category.FOOD,
	Category.BUILDING, Category.CLOTH, Category.METALS, Category.SOCIETY,
	Category.BUILDING,
]
## The techs each needs first, as bits of Tech: those below WORD here, the rest in NEEDS_MORE.
## The tree is a graph: a tech can't be learned (or picked up from neighbours) before these.
## The lessons set the pace; this sets the order:
## - fishing and boats: spears, then fishing rods, then nets; fish traps once a band has
##   spears and baskets; rafts once it has axes and baskets, then (with nets) canoes;
## - farming: baskets, gardens, digging sticks, then (with huts) plots, hoes (with axes)
##   and sickles (with grinding stones), then irrigation and wells (with hoes); pottery
##   once a band stores food and gardens;
## - the Classical era's crafts and the Medieval's mills (docs/humans-plan.md, Phase 10):
##   kilns for bricks and tiles once a town fires pots, burns charcoal and lays roads; horse
##   mills once it grinds grain, tames horses and lays roads; oil presses with iron for the
##   screw; and mills turned by water for sawing timber, fulling cloth and hammering iron
##   once it has watermills, and guilds once its towns are planned and its cloth fulled.
const NEEDS: Array[int] = [
	0,
	1 << Tech.FISHING_RODS,
	0, 0, 0,
	1 << Tech.SPEARS,
	1 << Tech.BASKETS,
	1 << Tech.DRYING,
	1 << Tech.AXES,
	1 << Tech.BASKETS,
	1 << Tech.GARDENS,
	1 << Tech.DIGGING_STICKS | 1 << Tech.HUTS,
	1 << Tech.FIELDS | 1 << Tech.AXES,
	1 << Tech.FIELDS | 1 << Tech.GRINDING,
	1 << Tech.STORAGE | 1 << Tech.GARDENS,
	1 << Tech.FIELDS | 1 << Tech.HOES,
	1 << Tech.FIELDS | 1 << Tech.HOES,
	1 << Tech.SPEARS | 1 << Tech.BASKETS,
	1 << Tech.SPEARS,
	1 << Tech.AXES | 1 << Tech.NETS | 1 << Tech.RAFTS,
	1 << Tech.GARDENS,
	1 << Tech.HENS | 1 << Tech.FIELDS,
	1 << Tech.CATTLE,
	1 << Tech.CATTLE | 1 << Tech.HOES,
	1 << Tech.AXES | 1 << Tech.BASKETS,
	0,
	1 << Tech.SPIRITS,
	1 << Tech.SPIRITS,
	1 << Tech.SACRED_PLACES,
	1 << Tech.SHAMANS | 1 << Tech.HUTS,
	1 << Tech.SHRINES | 1 << Tech.CHIEFDOMS,
	1 << Tech.HUTS,
	1 << Tech.COUNCILS | 1 << Tech.FIELDS,
	1 << Tech.SHAMANS,
	1 << Tech.HERBS | 1 << Tech.WELLS,
	1 << Tech.POTTERY | 1 << Tech.AXES,
	1 << Tech.COPPER,
	1 << Tech.BRONZE,
	1 << Tech.SPEARS | 1 << Tech.BASKETS,
	1 << Tech.SHIELDS | 1 << Tech.CHIEFDOMS,
	1 << Tech.BRONZE,
	1 << Tech.FIELDS,
	1 << Tech.WEAVING,
	1 << Tech.AXES | 1 << Tech.CHIEFDOMS,
	1 << Tech.PALISADES,
	1 << Tech.PALISADES | 1 << Tech.COPPER,
	1 << Tech.CHIEFDOMS | 1 << Tech.BRONZE,
	1 << Tech.SIEGECRAFT | 1 << Tech.BRONZE,
	1 << Tech.CHIEFDOMS | 1 << Tech.COPPER,
	1 << Tech.ROADS | 1 << Tech.MASONRY | 1 << Tech.KINGSHIP,
	1 << Tech.FIELDS | 1 << Tech.POTTERY,
	1 << Tech.BREWING | 1 << Tech.ROADS | 1 << Tech.KINGSHIP,
	1 << Tech.AXES | 1 << Tech.FIELDS | 1 << Tech.IRON,
	1 << Tech.AXES | 1 << Tech.COPPER,
	1 << Tech.WEAVING,  # Wicks.
	1 << Tech.POTTERY | 1 << Tech.NETS,  # Lamps of clay, and fish enough for their oil.
	1 << Tech.PLOUGH | 1 << Tech.AXES,
	1 << Tech.GRINDING | 1 << Tech.IRON,  # Iron for the wheel's gearing.
	1 << Tech.WATERMILLS | 1 << Tech.MASONRY,
	1 << Tech.CANOES | 1 << Tech.BRONZE,  # Planks, cut and fitted with bronze tools.
	1 << Tech.PLANK_BOATS | 1 << Tech.WEAVING,  # Sailcloth.
	1 << Tech.POTTERY | 1 << Tech.CHARCOAL | 1 << Tech.ROADS,  # Kilns hotter than a potter's, for builders.
	1 << Tech.GRINDING | 1 << Tech.HORSES | 1 << Tech.ROADS,
	1 << Tech.GRINDING | 1 << Tech.POTTERY | 1 << Tech.IRON,  # The fruit crushed, then pressed with an iron screw.
	1 << Tech.WATERMILLS | 1 << Tech.FORESTRY,
	1 << Tech.WATERMILLS | 1 << Tech.WEAVING,
	1 << Tech.WATERMILLS | 1 << Tech.CHARCOAL,
	1 << Tech.TOWN_PLANNING,  # And fulling (NEEDS_MORE): the cloth-makers' were the first.
	1 << Tech.MASONRY,
]
## The techs from WORD on that each needs first (see NEEDS), as bits of Tech - WORD.
const NEEDS_MORE: Array[int] = [
	0, 0, 0, 0, 0, 0, 0, 0, 0,
	0, 0, 0, 0, 0, 0, 0, 0,
	0, 0, 0,
	0, 0, 0, 0,
	0,
	0, 0, 0, 0, 0, 0, 0, 0,
	0, 0,
	0, 0, 0, 0, 0, 0, 0, 0,
	0, 0, 0, 0, 0,
	0, 0,
	0, 0,
	0,
	0, 0, 0,
	0, 0, 0,
	0, 0,
	0, 0, 0,
	0, 0, 0, 1 << (Tech.FULLING - WORD),
	0,
]
## Living together: the bit of TAUGHT_BY for techs a town learns from being a community.
const LIVING := 1 << Towns.Job.NONE
## Trips of each kind of work (Towns.Job, from NONE to the last) that teach a little of each
## tech: each finished trip of a job that teaches it counts as one lesson. Each month a
## town's herds teach it as a taming trip for each animal (see Towns._tend_herds). The bit of
## Job.NONE is LIVING: living together, which teaches each month a lesson for every
## Humans.PEOPLE_PER_LESSON of a town's people (see Towns._monthly).
const TAUGHT_BY: Array[int] = [
	1 << Towns.Job.HUNT | 1 << Towns.Job.FISH,  # Spears for spearfishing too.
	1 << Towns.Job.FISH,
	1 << Towns.Job.GATHER | 1 << Towns.Job.FORAGE,
	1 << Towns.Job.WOOD,
	1 << Towns.Job.FISH | 1 << Towns.Job.HUNT,
	1 << Towns.Job.HUNT | 1 << Towns.Job.WOOD,  # Bows are carved from wood, as are arrows.
	1 << Towns.Job.GATHER,
	1 << Towns.Job.GATHER | 1 << Towns.Job.FISH | 1 << Towns.Job.HUNT,
	1 << Towns.Job.WOOD | 1 << Towns.Job.CLAY,
	1 << Towns.Job.GATHER,
	1 << Towns.Job.FARM,
	1 << Towns.Job.FARM,
	1 << Towns.Job.FARM,
	1 << Towns.Job.FARM,
	1 << Towns.Job.CLAY | 1 << Towns.Job.FARM,  # Pots to keep the harvest in.
	1 << Towns.Job.FARM,
	1 << Towns.Job.CLAY | 1 << Towns.Job.BUILD | 1 << Towns.Job.FARM,
	1 << Towns.Job.FISH,
	1 << Towns.Job.FISH,
	1 << Towns.Job.FISH | 1 << Towns.Job.WOOD,
	1 << Towns.Job.GATHER | 1 << Towns.Job.FARM | 1 << Towns.Job.HUNT,
	1 << Towns.Job.HUNT | 1 << Towns.Job.FARM | 1 << Towns.Job.TAME,
	1 << Towns.Job.HUNT | 1 << Towns.Job.TAME,
	1 << Towns.Job.FARM,
	1 << Towns.Job.WOOD | 1 << Towns.Job.FISH,
	1 << Towns.Job.HUNT | 1 << Towns.Job.FISH | 1 << Towns.Job.GATHER | 1 << Towns.Job.FORAGE,
	LIVING | 1 << Towns.Job.HUNT,
	LIVING | 1 << Towns.Job.GATHER,
	LIVING,
	LIVING | 1 << Towns.Job.BUILD,
	LIVING | 1 << Towns.Job.BUILD,
	LIVING | 1 << Towns.Job.TRADE,
	LIVING | 1 << Towns.Job.RAID | 1 << Towns.Job.WAR,
	1 << Towns.Job.GATHER | 1 << Towns.Job.FORAGE,  # And nursing the sick (Diseases).
	LIVING | 1 << Towns.Job.BUILD,
	1 << Towns.Job.STONE | 1 << Towns.Job.CLAY | 1 << Towns.Job.CRAFT,  # Green stones, and kilns hot enough.
	1 << Towns.Job.MINE | 1 << Towns.Job.CRAFT,
	1 << Towns.Job.MINE | 1 << Towns.Job.CRAFT,
	1 << Towns.Job.RAID | 1 << Towns.Job.WAR | 1 << Towns.Job.HUNT,
	1 << Towns.Job.RAID | 1 << Towns.Job.WAR | 1 << Towns.Job.CRAFT,
	1 << Towns.Job.RAID | 1 << Towns.Job.WAR | 1 << Towns.Job.CRAFT,
	LIVING | 1 << Towns.Job.FARM | 1 << Towns.Job.GATHER,  # Flax from the fields.
	1 << Towns.Job.GATHER | 1 << Towns.Job.CRAFT,
	1 << Towns.Job.BUILD | 1 << Towns.Job.RAID | 1 << Towns.Job.WAR,
	1 << Towns.Job.RAID | 1 << Towns.Job.WAR | 1 << Towns.Job.BUILD | 1 << Towns.Job.CRAFT,  # Ladders and rams.
	LIVING | 1 << Towns.Job.STONE | 1 << Towns.Job.BUILD | 1 << Towns.Job.MINE,
	1 << Towns.Job.TRIBUTE | 1 << Towns.Job.WAR,  # Kingship grows where tribute flows.
	1 << Towns.Job.WAR | 1 << Towns.Job.CRAFT | 1 << Towns.Job.BUILD,
	1 << Towns.Job.TRADE | 1 << Towns.Job.TRIBUTE | 1 << Towns.Job.BUILD | 1 << Towns.Job.ROAD,
	LIVING | 1 << Towns.Job.BUILD | 1 << Towns.Job.ROAD,
	LIVING | 1 << Towns.Job.FARM,  # Grain, and pots to brew it in.
	LIVING | 1 << Towns.Job.TRADE | 1 << Towns.Job.ROAD,  # Travellers, and the roads they come by.
	1 << Towns.Job.WOOD | 1 << Towns.Job.FARM,  # Cutting woods, and sowing seed.
	1 << Towns.Job.WOOD | 1 << Towns.Job.MINE | 1 << Towns.Job.CRAFT,  # Fires hot enough to smelt and forge.
	1 << Towns.Job.HUNT | 1 << Towns.Job.TAME | 1 << Towns.Job.CRAFT,  # Fat rendered from game and herds.
	1 << Towns.Job.FISH | 1 << Towns.Job.CLAY,
	1 << Towns.Job.FARM | 1 << Towns.Job.TAME | 1 << Towns.Job.BUILD,
	1 << Towns.Job.FARM | 1 << Towns.Job.BUILD | 1 << Towns.Job.CRAFT,
	1 << Towns.Job.FARM | 1 << Towns.Job.BUILD,
	1 << Towns.Job.FISH | 1 << Towns.Job.WOOD | 1 << Towns.Job.CRAFT,
	1 << Towns.Job.SAIL | 1 << Towns.Job.FISH | 1 << Towns.Job.TRADE,
	1 << Towns.Job.CLAY | 1 << Towns.Job.BUILD | 1 << Towns.Job.CRAFT,  # And potters' shifts (Artisans.TEACHES).
	1 << Towns.Job.FARM | 1 << Towns.Job.TAME | 1 << Towns.Job.BUILD,
	1 << Towns.Job.FARM | 1 << Towns.Job.GATHER | 1 << Towns.Job.CRAFT,
	1 << Towns.Job.WOOD | 1 << Towns.Job.BUILD,  # And carpenters' shifts,
	1 << Towns.Job.BUILD,  # weavers',
	1 << Towns.Job.MINE | 1 << Towns.Job.BUILD,  # and smiths'.
	LIVING | 1 << Towns.Job.TRADE | 1 << Towns.Job.SHOP,
	LIVING | 1 << Towns.Job.BUILD | 1 << Towns.Job.ROAD | 1 << Towns.Job.STONE,
]
## Lessons to learn each. A band of twenty makes three dozen trips a month or so, a few of
## them hunting, so the first techs come within a few years and the rest over a decade or two.
## Farm work comes in bursts (sowing and reaping), so its techs take fewer trips.
const LESSONS: Array[float] = [
	80.0, 250.0, 300.0, 120.0, 450.0, 250.0, 300.0, 400.0, 350.0,
	350.0, 30.0, 120.0, 100.0, 120.0, 150.0, 250.0, 150.0,
	150.0, 100.0, 600.0,
	200.0, 300.0, 400.0, 200.0,
	200.0,
	600.0, 200.0, 250.0, 150.0, 200.0, 400.0, 300.0, 400.0,
	300.0, 400.0,
	400.0, 500.0, 1000.0, 200.0, 300.0, 300.0, 300.0, 250.0,
	300.0, 250.0, 300.0, 300.0, 350.0,
	250.0, 400.0,
	250.0, 300.0,
	400.0,
	250.0, 300.0, 250.0,
	300.0, 400.0, 350.0,
	400.0, 400.0,
	500.0, 300.0, 350.0,
	500.0, 500.0, 600.0, 600.0,
	600.0,
]
## Herbal remedies cut everyday illness to HERBS_ILLNESS (and deaths from sickness, see
## Diseases); clean camps cut it to CLEAN_ILLNESS in a village (and the flux).
const HERBS_ILLNESS := 0.85
const CLEAN_ILLNESS := 0.85
## Techs it takes many hands to keep (docs/humans-plan.md, Phase 9): a town keeps one only
## while the towns it's in touch with (Ties.in_touch: its realm, its trading partners and
## its allies) that know it have KEPT_BY people or more. Below that it forgets it with
## FORGET_CHANCE a year (and first any tech that needs it), keeping KEPT_LESSONS of its
## lessons, so it learns it again sooner, but not until it could keep it, or until someone
## works it out again: with RELEARN_CHANCE a year, a generation on or so. They're taught only
## along those ties, too. Whatever needs a fragile tech is fragile too. FRAGILE holds those
## below WORD, as bits of Tech, and FRAGILE_MORE the rest, as bits of Tech - WORD.
const FRAGILE := 1 << Tech.MASONRY | 1 << Tech.SIEGE_ENGINES | 1 << Tech.TOWN_PLANNING | 1 << Tech.WATERMILLS \
		| 1 << Tech.WINDMILLS | 1 << Tech.PLANK_BOATS | 1 << Tech.SAILS | 1 << Tech.KILNS
const FRAGILE_MORE := 1 << (Tech.SAWMILLS - WORD) | 1 << (Tech.FULLING - WORD) \
		| 1 << (Tech.TRIP_HAMMERS - WORD) | 1 << (Tech.GUILDS - WORD) | 1 << (Tech.ENGINEERING - WORD)
const KEPT_BY := 400
const FORGET_CHANCE := 0.1
const KEPT_LESSONS := 0.5
const RELEARN_CHANCE := 0.04
## Share of a tech's lessons a town learns each month from each town it knows that knows
## it: SAME_PEOPLE from its own people or a trading partner (along the ties between them:
## NEIGHBOURS_TEACH, in Ties.Tie's order, the best of them), and at least STRANGERS from
## any other, more or less with its leanings (Leanings.Choice.STRANGERS: more for a faith of
## openness or a people open to strangers), though never more than from its own.
const SAME_PEOPLE := 0.08
const STRANGERS := 0.03
const NEIGHBOURS_TEACH: Array[float] = [SAME_PEOPLE, SAME_PEOPLE, 0.0, 0.0, 0.0, 0.0, 0.0]

# --- What they do ------------------------------------------------------------------------------

## Hunters with fire-hardened spears bring down game this much more often, and with bows
## this much more again, from two tiles away.
const SPEAR_HUNTING := 1.3
const BOW_HUNTING := 1.3
## Baskets carry this much more, and gather that much more a turn.
const BASKET_LOAD := 1.25
## Polished axes cut this much more firewood a turn.
const AXE_CUT := 1.5
## Dried and smoked food spoils this much as fast; storage pits halve it again for as many
## people as they hold (PIT_HOLDS each).
const DRIED_SPOILING := 0.5
const PIT_HOLDS := 15
## Grinding stones get this much more food from grain and beans.
const GRINDING_FOOD := 1.3
## A farmer sows this many plots a turn with a digging stick, a hoe or a plough and an ox
## (one without), and reaps this much faster with a sickle.
const STICK_SOWS := 2
const HOE_SOWS := 3
const PLOUGH_SOWS := 6
const SICKLE_REAPS := 2.0

# --- Ages --------------------------------------------------------------------------------------

## The techs of the Middle Stone Age, and how many of them a town needs to be in it.
const MIDDLE_STONE_AGE := 1 << Tech.NETS | 1 << Tech.BOWS | 1 << Tech.DRYING | 1 << Tech.STORAGE \
		| 1 << Tech.BASKETS | 1 << Tech.HUTS | 1 << Tech.GRINDING | 1 << Tech.FISH_TRAPS | 1 << Tech.FISHING_RODS \
		| 1 << Tech.RAFTS
const MIDDLE_STONE_AGE_NEEDS := 3
## The New Stone Age: plots, and NEW_STONE_AGE_NEEDS of these.
const NEW_STONE_AGE := 1 << Tech.HOES | 1 << Tech.SICKLES | 1 << Tech.POTTERY | 1 << Tech.IRRIGATION \
		| 1 << Tech.GRINDING | 1 << Tech.HENS | 1 << Tech.CATTLE | 1 << Tech.PLOUGH
const NEW_STONE_AGE_NEEDS := 2


## The best metal a town works, from what it knows: 0 none, 1 copper, 2 bronze, 3 iron
## (see Items.METALS).
static func metal(known: int) -> int:
	if known & (1 << Tech.IRON):
		return 3
	if known & (1 << Tech.BRONZE):
		return 2
	return 1 if known & (1 << Tech.COPPER) else 0


## The age a town is in, from what it knows (a bit mask of Tech): the metal ages by the best
## metal it works.
static func age(known: int) -> String:
	match metal(known):
		3:
			return "Iron Age"
		2:
			return "Bronze Age"
		1:
			return "Copper Age"
	if known & (1 << Tech.FIELDS) and _count(known & NEW_STONE_AGE) >= NEW_STONE_AGE_NEEDS:
		return "New Stone Age"
	return "Middle Stone Age" if _count(known & MIDDLE_STONE_AGE) >= MIDDLE_STONE_AGE_NEEDS else "Old Stone Age"


static func _count(bits: int) -> int:
	var n := 0
	for tech in mini(Tech.size(), WORD):
		if bits & (1 << tech):
			n += 1
	return n


## Whether `tech` is among the techs `low` and `high` hold: techs below WORD as bits of
## `low`, the rest as bits of `high` (tech - WORD), as a town's known and known_more do.
static func has(low: int, high: int, tech: int) -> bool:
	return (low if tech < WORD else high) & (1 << (tech % WORD)) != 0


## The bit `tech` is in its number (see has).
static func bit(tech: int) -> int:
	return 1 << (tech % WORD)


## Whether `tech` needs `other` first (NEEDS, NEEDS_MORE).
static func needs(tech: int, other: int) -> bool:
	return has(NEEDS[tech], NEEDS_MORE[tech], other)


## Whether `tech` is one it takes many hands to keep (FRAGILE, FRAGILE_MORE).
static func is_fragile(tech: int) -> bool:
	return has(FRAGILE, FRAGILE_MORE, tech)


## Whether a town that knows `known` and `known_more` (see has) can start learning `tech`.
static func can_learn(known: int, known_more: int, tech: int) -> bool:
	if (known if tech < WORD else known_more) & (1 << (tech % WORD)):
		return false
	return known & NEEDS[tech] == NEEDS[tech] and known_more & NEEDS_MORE[tech] == NEEDS_MORE[tech]


static var _taught: Array[PackedInt32Array] = []


## The techs a trip of `job` (a Towns.Job) teaches (TAUGHT_BY), in order.
static func taught_by(job: int) -> PackedInt32Array:
	if _taught.is_empty():
		for each in Towns.Job.size():
			var techs := PackedInt32Array()
			for tech in Tech.size():
				if TAUGHT_BY[tech] & (1 << each):
					techs.append(tech)
			_taught.append(techs)
	return _taught[job]
