class_name Towns
extends RefCounted
## The world's towns: hunter-gatherer bands camped around a fire with a few hide tents;
## homesteads, bands that have settled down and build huts; and villages, homesteads that
## farm (see docs/humans-plan.md for what they grow into). A town holds its stores, its
## tools (Items) and its knowledge (Knowledge), and decides what work needs doing; its people
## (People) do it. Every trip its people make teaches it a little of the techs that trip's
## work teaches, and it learns from the towns it knows. A town needs water at its camp.
##
## Each day a band eats from its stores, which spoil a little, and burns firewood, far
## more in winter. Its grown-ups ask it for work once they have rested, and it sends them
## to the most worthwhile of the places it looks at near camp: ripe wild food to gather,
## forage, fish, firewood, or game to hunt. Once a month, each band on its own day of it:
## it pitches a tent for every few people, gets to know the bands around it and grows wary
## of those that compete for its land, asks its kin for food when it's going hungry,
## splits if it has grown too big (or big and hungry, as bands short of food do), joins a
## band of its own people if it has dwindled, and otherwise moves camp if the land around it
## has been eaten bare or it is going hungry and there is better land near.
##
## A town that knows how to keep hens, cattle or horses keeps a tame group of each (see
## Wildlife): caught wild, given by kin, or driven off in a raid. It takes their eggs and milk
## each month, slaughters those beyond what it wants, and builds them a pen.

## Saves store jobs as numbers: only ever add new ones at the end. RAID, TRADE, TRIBUTE and
## FESTIVAL are for people on Parties, and WAR for soldiers in an army (Armies; see
## is_party_job). GUARD is for a town's men on its walls: on watch, or manning them under
## siege. ROAD is for road builders (Roads), SAIL for a ship's hands (Ships), and SHOP for a
## shift at a workshop (Artisans).
enum Job {
	NONE, GATHER, FORAGE, FISH, WOOD, HUNT, STONE, CLAY, BUILD, RAID, TRADE, TRIBUTE, CRAFT, FARM, TAME, FESTIVAL, MINE,
	WAR, GUARD, ROAD, INN, PLANT, CHARCOAL, SAIL, SHOP, CARAVAN,
}
const JOB_NAMES: Array[String] = ["", "gathering", "foraging", "fishing", "fetching firewood", "hunting",
		"quarrying stone", "digging clay", "building", "raiding", "trading", "bearing tribute", "making tools",
		"farming", "taming animals", "at a festival", "mining", "at war", "manning the walls", "building a road",
		"keeping the inn", "planting trees", "burning charcoal", "crewing a ship", "working a trade",
		"driving a caravan"]
## The buildings (WorldData.Structure) and what the panel calls one of them, and several.
const BUILDING_NAMES := {
	WorldData.Structure.TENT: ["tent", "tents"], WorldData.Structure.HUT: ["hut", "huts"],
	WorldData.Structure.DRYING_RACK: ["drying rack", "drying racks"],
	WorldData.Structure.STORAGE_PIT: ["storage pit", "storage pits"], WorldData.Structure.WELL: ["well", "wells"],
	WorldData.Structure.DITCH: ["ditch", "ditches"], WorldData.Structure.PEN: ["pen", "pens"],
	WorldData.Structure.SHRINE: ["shrine", "shrines"], WorldData.Structure.TEMPLE: ["temple", "temples"],
	WorldData.Structure.STONES: ["ring of standing stones", "rings of standing stones"],
	WorldData.Structure.SMELTER: ["smelter", "smelters"],
	WorldData.Structure.KEEP: ["keep", "keeps"],
	WorldData.Structure.HOUSE: ["house", "houses"],
	WorldData.Structure.STONE_TIMBER_HOUSE: ["stone-and-timber house", "stone-and-timber houses"],
	WorldData.Structure.STONE_HOUSE: ["stone house", "stone houses"],
	WorldData.Structure.ROW_HOUSES: ["row of houses", "rows of houses"],
	WorldData.Structure.STONE_ROW: ["row of stone houses", "rows of stone houses"],
	WorldData.Structure.TENEMENT: ["tenement", "tenements"],
	WorldData.Structure.STONE_TEMPLE: ["stone temple", "stone temples"],
	WorldData.Structure.PALISADE: ["palisade", "palisades"],
	WorldData.Structure.STONE_WALLS: ["ring of stone walls", "rings of stone walls"],
	WorldData.Structure.INN: ["inn", "inns"],
	WorldData.Structure.CLAMP: ["charcoal clamp", "charcoal clamps"],
	WorldData.Structure.BARN: ["barn", "barns"], WorldData.Structure.WATERMILL: ["watermill", "watermills"],
	WorldData.Structure.WINDMILL: ["windmill", "windmills"],
	WorldData.Structure.DOCK: ["dock", "docks"], WorldData.Structure.SHIP: ["ship", "ships"],
	WorldData.Structure.POTTERY: ["pottery", "potteries"], WorldData.Structure.SMITHY: ["smithy", "smithies"],
	WorldData.Structure.CARPENTRY: ["carpenter's shop", "carpenters' shops"],
	WorldData.Structure.WEAVERY: ["weaving shed", "weaving sheds"],
	WorldData.Structure.DYEWORKS: ["dye works", "dye works"], WorldData.Structure.TANNERY: ["tannery", "tanneries"],
	WorldData.Structure.LODGE: ["masons' lodge", "masons' lodges"],
	WorldData.Structure.BREWHOUSE: ["brewhouse", "brewhouses"],
	WorldData.Structure.BAKEHOUSE: ["bakehouse", "bakehouses"],
	WorldData.Structure.CHANDLERY: ["chandlery", "chandleries"],
	WorldData.Structure.GOLDSMITHY: ["goldsmith's shop", "goldsmiths' shops"],
	WorldData.Structure.SMOKEHOUSE: ["smokehouse", "smokehouses"],
	WorldData.Structure.POTTERY_WORKS: ["pottery works", "pottery works"],
	WorldData.Structure.IRONWORKS: ["ironworks", "ironworks"], WorldData.Structure.JOINERY: ["joinery", "joineries"],
	WorldData.Structure.CLOTH_HALL: ["cloth hall", "cloth halls"],
	WorldData.Structure.DYERS_HALL: ["dyers' hall", "dyers' halls"],
	WorldData.Structure.TANYARD: ["tanyard", "tanyards"],
	WorldData.Structure.MASONS_YARD: ["masons' yard", "masons' yards"],
	WorldData.Structure.BREWERY: ["brewery", "breweries"], WorldData.Structure.BAKERY: ["bakery", "bakeries"],
	WorldData.Structure.CANDLE_WORKS: ["candle works", "candle works"], WorldData.Structure.MINT: ["mint", "mints"],
	WorldData.Structure.CURING_HOUSE: ["curing house", "curing houses"],
	WorldData.Structure.BRICKWORKS: ["brickworks", "brickworks"],
	WorldData.Structure.OIL_PRESS: ["oil press", "oil presses"], WorldData.Structure.SAWMILL: ["sawmill", "sawmills"],
	WorldData.Structure.FULLING_MILL: ["fulling mill", "fulling mills"],
	WorldData.Structure.HAMMER_MILL: ["hammer mill", "hammer mills"],
	WorldData.Structure.HORSE_MILL: ["horse mill", "horse mills"],
	WorldData.Structure.GREAT_TEMPLE: ["great temple", "great temples"],
	WorldData.Structure.PRIESTS_HOUSE: ["priests' house", "priests' houses"],
	WorldData.Structure.TEMPLE_TOWER: ["temple tower", "temple towers"],
	WorldData.Structure.GROVE: ["sacred grove", "sacred groves"],
	WorldData.Structure.SACRED_POOL: ["sacred pool", "sacred pools"],
	WorldData.Structure.CARVED_POLES: ["ring of carved poles", "rings of carved poles"],
	WorldData.Structure.CAIRN: ["cairn", "cairns"], WorldData.Structure.ALTAR: ["fire altar", "fire altars"],
	WorldData.Structure.BARROW: ["barrow", "barrows"], WorldData.Structure.TOMB: ["stone tomb", "stone tombs"],
	WorldData.Structure.ROYAL_TOMB: ["royal tomb", "royal tombs"],
	WorldData.Structure.FOUNTAIN: ["fountain", "fountains"], WorldData.Structure.STATUE: ["statue", "statues"],
	WorldData.Structure.MONUMENT: ["victory monument", "victory monuments"],
}
## Each building, and what it becomes when it's damaged (and back again once repaired).
## (Every dwelling, workshop and works is a damaged hut while it waits for repair; what it was
## is remembered (BuildingStyles.remember), and it's repaired as that, or a dwelling rebuilt as
## the town now builds: see _repair_kind.)
const DAMAGED := {
	WorldData.Structure.HUT: WorldData.Structure.DAMAGED_HUT,
	WorldData.Structure.HOUSE: WorldData.Structure.DAMAGED_HUT,
	WorldData.Structure.STONE_TIMBER_HOUSE: WorldData.Structure.DAMAGED_HUT,
	WorldData.Structure.STONE_HOUSE: WorldData.Structure.DAMAGED_HUT,
	WorldData.Structure.ROW_HOUSES: WorldData.Structure.DAMAGED_HUT,
	WorldData.Structure.STONE_ROW: WorldData.Structure.DAMAGED_HUT,
	WorldData.Structure.TENEMENT: WorldData.Structure.DAMAGED_HUT,
	WorldData.Structure.POTTERY: WorldData.Structure.DAMAGED_HUT,
	WorldData.Structure.SMITHY: WorldData.Structure.DAMAGED_HUT,
	WorldData.Structure.CARPENTRY: WorldData.Structure.DAMAGED_HUT,
	WorldData.Structure.WEAVERY: WorldData.Structure.DAMAGED_HUT,
	WorldData.Structure.DYEWORKS: WorldData.Structure.DAMAGED_HUT,
	WorldData.Structure.TANNERY: WorldData.Structure.DAMAGED_HUT,
	WorldData.Structure.LODGE: WorldData.Structure.DAMAGED_HUT,
	WorldData.Structure.BREWHOUSE: WorldData.Structure.DAMAGED_HUT,
	WorldData.Structure.BAKEHOUSE: WorldData.Structure.DAMAGED_HUT,
	WorldData.Structure.CHANDLERY: WorldData.Structure.DAMAGED_HUT,
	WorldData.Structure.GOLDSMITHY: WorldData.Structure.DAMAGED_HUT,
	WorldData.Structure.SMOKEHOUSE: WorldData.Structure.DAMAGED_HUT,
	WorldData.Structure.POTTERY_WORKS: WorldData.Structure.DAMAGED_HUT,
	WorldData.Structure.IRONWORKS: WorldData.Structure.DAMAGED_HUT,
	WorldData.Structure.JOINERY: WorldData.Structure.DAMAGED_HUT,
	WorldData.Structure.CLOTH_HALL: WorldData.Structure.DAMAGED_HUT,
	WorldData.Structure.DYERS_HALL: WorldData.Structure.DAMAGED_HUT,
	WorldData.Structure.TANYARD: WorldData.Structure.DAMAGED_HUT,
	WorldData.Structure.MASONS_YARD: WorldData.Structure.DAMAGED_HUT,
	WorldData.Structure.BREWERY: WorldData.Structure.DAMAGED_HUT,
	WorldData.Structure.BAKERY: WorldData.Structure.DAMAGED_HUT,
	WorldData.Structure.CANDLE_WORKS: WorldData.Structure.DAMAGED_HUT,
	WorldData.Structure.MINT: WorldData.Structure.DAMAGED_HUT,
	WorldData.Structure.CURING_HOUSE: WorldData.Structure.DAMAGED_HUT,
	WorldData.Structure.DRYING_RACK: WorldData.Structure.DAMAGED_RACK,
	WorldData.Structure.STORAGE_PIT: WorldData.Structure.DAMAGED_PIT,
	WorldData.Structure.WELL: WorldData.Structure.DAMAGED_WELL,
}
const REPAIRED := {
	WorldData.Structure.DAMAGED_HUT: WorldData.Structure.HUT,
	WorldData.Structure.DAMAGED_RACK: WorldData.Structure.DRYING_RACK,
	WorldData.Structure.DAMAGED_PIT: WorldData.Structure.STORAGE_PIT,
	WorldData.Structure.DAMAGED_WELL: WorldData.Structure.WELL,
}
## What a town leaves to fall into ruin when it goes (_strike_camp), besides its buildings
## that can burn (DAMAGED, REPAIRED): its sacred buildings (its temple's priests' house and
## tower among them), smelters, keeps, inns and barns; its mills, docks, brickworks and oil
## press, which stand out among its fields (FAR_LASTING); its houses' stone tombs (Tombs); and
## the fountain in its square (Decorations).
const LASTING: Array[int] = [WorldData.Structure.SHRINE, WorldData.Structure.TEMPLE,
		WorldData.Structure.STONE_TEMPLE, WorldData.Structure.SMELTER, WorldData.Structure.KEEP,
		WorldData.Structure.INN, WorldData.Structure.BARN, WorldData.Structure.WATERMILL,
		WorldData.Structure.WINDMILL, WorldData.Structure.DOCK, WorldData.Structure.BRICKWORKS,
		WorldData.Structure.OIL_PRESS, WorldData.Structure.SAWMILL, WorldData.Structure.FULLING_MILL,
		WorldData.Structure.HAMMER_MILL, WorldData.Structure.HORSE_MILL, WorldData.Structure.GREAT_TEMPLE,
		WorldData.Structure.PRIESTS_HOUSE, WorldData.Structure.TEMPLE_TOWER, WorldData.Structure.TOMB,
		WorldData.Structure.ROYAL_TOMB, WorldData.Structure.FOUNTAIN]
## What a town leaves standing as it was when it goes: its standing stones, its temple's
## sacred place (Modules), its houses' barrows (Tombs), and the statue and monument in its
## square (Decorations).
const LEFT_STANDING: Array[int] = [WorldData.Structure.STONES, WorldData.Structure.GROVE,
		WorldData.Structure.SACRED_POOL, WorldData.Structure.CARVED_POLES, WorldData.Structure.CAIRN,
		WorldData.Structure.ALTAR, WorldData.Structure.BARROW, WorldData.Structure.STATUE,
		WorldData.Structure.MONUMENT]
const FAR_LASTING: Array[int] = [WorldData.Structure.WATERMILL, WorldData.Structure.WINDMILL,
		WorldData.Structure.DOCK, WorldData.Structure.BRICKWORKS, WorldData.Structure.OIL_PRESS,
		WorldData.Structure.SAWMILL, WorldData.Structure.FULLING_MILL, WorldData.Structure.HAMMER_MILL,
		WorldData.Structure.HORSE_MILL]
## What stands out among a town's fields, as far as field_far (_count): its ditches and
## standing stones, what lasts there (FAR_LASTING), its temple's modules, which may stand
## just past its rings (Modules.spot), and its houses' tombs (Tombs.spot).
const FAR: Array[int] = [WorldData.Structure.DITCH, WorldData.Structure.STONES, WorldData.Structure.WATERMILL,
		WorldData.Structure.WINDMILL, WorldData.Structure.DOCK, WorldData.Structure.BRICKWORKS,
		WorldData.Structure.OIL_PRESS, WorldData.Structure.SAWMILL, WorldData.Structure.FULLING_MILL,
		WorldData.Structure.HAMMER_MILL, WorldData.Structure.HORSE_MILL, WorldData.Structure.PRIESTS_HOUSE,
		WorldData.Structure.TEMPLE_TOWER, WorldData.Structure.GROVE, WorldData.Structure.SACRED_POOL,
		WorldData.Structure.CARVED_POLES, WorldData.Structure.CAIRN, WorldData.Structure.ALTAR,
		WorldData.Structure.BARROW, WorldData.Structure.TOMB, WorldData.Structure.ROYAL_TOMB]
## The rings round its fire a town builds in to start with (see radius), and the rings of
## fields beyond them; and how far its fields reach once it has grown as big as a town can.
const BASE_RADIUS := 2
const FIELD_RINGS := 5
const FIELD_LINE := Roads.MOST_RADIUS + FIELD_RINGS
## The most tiles a town looks through for a way out from where it would build (reachable):
## open ground that goes on further than that is taken to lead out. (A site walled in has a few
## at most.)
const REACH_LOOKS := 24
## What a planned town puts by the square round its fire (see _building_spot).
const CENTRAL_BUILDINGS: Array[int] = [WorldData.Structure.SHRINE, WorldData.Structure.TEMPLE,
		WorldData.Structure.STONE_TEMPLE, WorldData.Structure.GREAT_TEMPLE, WorldData.Structure.WELL,
		WorldData.Structure.KEEP]
## A town's temple as it grows, rebuilt in place (_outdated): of timber, of stone, and a great
## temple.
const TEMPLES: Array[int] = [WorldData.Structure.TEMPLE, WorldData.Structure.STONE_TEMPLE,
		WorldData.Structure.GREAT_TEMPLE]
## The dwellings, oldest first (and sheltering as many households as those before them, or
## more: Humans.HOUSEHOLDS): huts, timber houses, houses of stone and timber, stone houses, and
## the homes a town packs tighter (TownPlans.dense_home), rows of timber and of stone, and
## tenements. A town rebuilds an older one as a newer in place (_outdated).
const DWELLINGS: Array[int] = [WorldData.Structure.HUT, WorldData.Structure.HOUSE,
		WorldData.Structure.STONE_TIMBER_HOUSE, WorldData.Structure.STONE_HOUSE, WorldData.Structure.ROW_HOUSES,
		WorldData.Structure.STONE_ROW, WorldData.Structure.TENEMENT]
## How much each kind of building matters to a town weighing what to build next
## (choose_building), before how short of it the town is (from 0 to 1) and its leanings
## (Leanings.Choice, BUILD_*): a dwelling as many of its people as are still in tents (at
## least SHELTER_LEAST, however few); its walls (keep) at war, WALLS_CALM of that while only
## threatened; an inn, INN_CALM of it unless it grumbles; and the rest whenever it wants
## one. Shelter for everyone outweighs all but walls at war and a grumbling town's inn; once
## half its people are housed, its walls, inn, barns, mills and docks come before the rest
## of the dwellings, and its workshops once two thirds are; the lesser buildings (racks,
## pits, pens, a smelter), and a tomb it owes its ruling house (Tombs.PRIORITY, as much as
## its pits), before its last few; then its temple's modules (Modules) and what it puts up
## in its square (Decorations.PRIORITY); prestige and ditches after them.
const PRIORITY_SHELTER := 2.0
const SHELTER_LEAST := 0.25
const PRIORITY_WALLS := 3.0
const WALLS_CALM := 1.0 / 3.0
const PRIORITY_INN := 2.0
const INN_CALM := 0.5
const PRIORITY_FARMSTEAD := 1.0  # Barns, mills, docks and ships.
const PRIORITY_SACRED := 0.8
const PRIORITY_WORKSHOP := 0.7  # The next trade's (Artisans.best_trade).
const PRIORITY_PITS := 0.6
const PRIORITY_LESSER := 0.5  # A drying rack, a pen, a smelter.
const PRIORITY_MODULE := 0.4  # A priests' house, a tower, a sacred place.
const PRIORITY_PRESTIGE := 0.3  # Old dwellings rebuilt finer, a temple rebuilt in stone and grown great.
const PRIORITY_DITCH := 0.25
## Grown-ups sent to the same place keep apart for this many days.
const CLAIM_DAYS := 6
## The furthest _tiles_within looks up from its table of offsets (_disk).
const DISK_RADIUS := 16
## Places looked at when choosing where to send someone for food, of each kind: the work
## at each kind of place (from the shore, on land, out on the water), and the first of the
## rolls that picks them.
const LOOKS := 4
const FOOD_LOOKS: Array[Job] = [Job.FISH, Job.FORAGE, Job.FISH]
const FOOD_ROLLS: Array[int] = [10, 30, 50]
## A town making no tool.
const NO_TOOL := 255
## Bits of Towns.made past the tools' (TOOL_BITS): its first garden, its first plots, and
## (FIRST_TAMED shifted left by a Species.Kind) the first animals of each kind it kept.
const TOOL_BITS := (1 << 20) - 1
const FIRST_GARDEN := 1 << 20
const FIRST_PLOTS := 1 << 21
const FIRST_TAMED := 1 << 22
## Bits of Towns.made for the first tool a town made of each metal, by grade (see Items).
const FIRST_METAL: Array[int] = [0, 1 << 28, 1 << 29, 1 << 30]
## Bits of Towns.found: the gold, and the silver, a town has found.
const FOUND_GOLD := 1
const FOUND_SILVER := 2
## What the chronicle says a town began to do with the first of each Species.Kind it kept.
const KEEPING_TEXT: Array[String] = ["", "", "keep hens", "herd cattle", "keep horses", ""]
## What a town's founders settled where they did for (_site_worth): the land's food, the best of
## what it offers a village, the ease of trading, or an oasis. Saves store these as numbers:
## only ever add new ones at the end.
enum Founding { LAND, TIMBER, STONE, CLAY, SOIL, TRADE, OASIS }
## How the chronicle and the town panel say it, after "settled there".
const FOUNDING_TEXT: Array[String] = ["", "for its timber", "for its stone", "for its clay", "for its rich soil",
		"where trade was easy", "at an oasis"]

# One value per town slot. An empty slot has culture -1.
var town_name := PackedStringArray()
var culture := PackedInt32Array()
var home := PackedInt32Array()  # The tile of the camp's fire.
var founded := PackedInt32Array()
var parent := PackedInt32Array()  # The town it split from, or -1.
## What each town's founders settled where they did for (a Founding: Humans.FOUNDING_SITES), and
## whether it's a trading hub (1) or not (0: Humans.HUB_PARTNERS).
var founded_for := PackedByteArray()
var hub := PackedByteArray()
var food := PackedFloat32Array()  # Days of food in store.
var wood := PackedFloat32Array()  # Logs of wood, for fires and building.
var stone := PackedFloat32Array()
var clay := PackedFloat32Array()
## Loads of charcoal, for smelting, forging, and fires when the firewood runs out
## (Humans.CHARCOAL_BURNERS).
var charcoal := PackedFloat32Array()
## Tallow for candles and fish oil for lamps, a winter day's light for a hearth each
## (Humans.LIGHT).
var tallow := PackedFloat32Array()
var oil := PackedFloat32Array()
var ration := PackedFloat32Array()  # The share of their meals its people have had lately.
var settled := PackedByteArray()  # 1 for a homestead, 2 for a village.
var overlord := PackedInt32Array()  # The town it pays tribute to, or -1 (see Diplomacy).
## The day a town proclaimed itself a kingdom, or -1 (see Realms).
var kingdom_since := PackedInt32Array()
## The number of the realm a town is the capital of (see History), or -1: a vassal's realm is
## its overlord's.
var realm_id := PackedInt32Array()
## The rings round each town's fire it builds in: 2 to start with, more as it grows (see
## Roads); its fields lie in the FIELD_RINGS rings beyond.
var radius := PackedByteArray()
## Each town's rule (see Leaders): its leader (a person, and their birthday, to know them by),
## the day they took over, its legitimacy (0 to 100), and under chiefs the ruling house (an
## index of WorldData.houses, or -1); its shaman (and birthday); and the faith it follows (an
## index of WorldData.faiths, or -1).
var leader := PackedInt32Array()
var leader_born := PackedInt32Array()
var leader_since := PackedInt32Array()
var legitimacy := PackedFloat32Array()
var ruling_house := PackedInt32Array()
## The house each town owes a tomb (Tombs.died), its chief having died in power, or -1.
var tomb_owed := PackedInt32Array()
var shaman := PackedInt32Array()
var shaman_born := PackedInt32Array()
var faith := PackedInt32Array()
## The sickness going round each town (a Diseases.Kind, or -1), the day it broke out or came,
## and how many it has killed there.
var disease := PackedInt32Array()
var outbreak_began := PackedInt32Array()
var outbreak_dead := PackedInt32Array()
## What each town knows, as bits of Knowledge.Tech (those from Knowledge.WORD on in
## known_more: Knowledge.has), and the lessons it has done towards each tech it doesn't know
## yet (Knowledge.Tech.size() to a town, in order).
var known := PackedInt64Array()
var known_more := PackedInt64Array()
var lessons := PackedFloat32Array()
## The fragile techs each town has forgotten and can't learn again yet (_forget), likewise.
var forgotten := PackedInt64Array()
var forgotten_more := PackedInt64Array()
## Each town's tools (Items): how many of each kind it has (Items.Kind.size() to a town, in
## order), the kinds it has ever made and its first garden and plots (bits of Items.Kind,
## then FIRST_GARDEN and FIRST_PLOTS), and the tool it is making (an Items.Kind, or NO_TOOL)
## with the days of work done on it.
var items := PackedInt32Array()
var made := PackedInt32Array()
var craft_kind := PackedByteArray()
var craft_work := PackedFloat32Array()
## Its metal (see Items): bars of copper, tin and iron (three to a town, in that order), how
## many of each kind of its tools are metal (Items.Kind.size() to a town, of those in
## items), and whether the tool it's making is metal (1) or not (0).
var metals := PackedFloat32Array()
var metal_items := PackedInt32Array()
var craft_metal := PackedByteArray()
## Its treasure (Phase 9b): bars of gold and of silver, worked from the ore its people dig;
## and the gold and silver it has found within its miners' reach, as bits of FOUND_GOLD and
## FOUND_SILVER (see _prospect).
var gold := PackedFloat32Array()
var silver := PackedFloat32Array()
var found := PackedByteArray()
## Its goods (Phase 10: Artisans): loads of each trade's goods (Artisans.Trade.size() to a
## town, in order).
var goods := PackedFloat32Array()
## Buildings going up: the tile, the town building it, what (a WorldData.Structure), the days
## of work done so far, and 1 where it mends what stood there for less than building it anew
## (repair_share), which isn't told of again as it's done. One at a time for each town.
var site_tile := PackedInt32Array()
var site_town := PackedInt32Array()
var site_kind := PackedByteArray()
var site_work := PackedFloat32Array()
var site_repair := PackedByteArray()

# Not saved: worked out by prepare and kept up to date.
## Each town's people, how many of them are children, and how many grown men (not elders),
## who go raiding, and how many are sick (People and Diseases keep them up to date).
var size := PackedInt32Array()
var children := PackedInt32Array()
var men := PackedInt32Array()
var sick_count := PackedInt32Array()
## How many of each tool are out with workers (People.tool), and the tool each town is
## shortest of (an Items.Kind, or NO_TOOL), worked out with each tool it chooses to make.
var in_use := PackedInt32Array()
var metal_in_use := PackedInt32Array()  # Of in_use, the metal ones.
var _shortest := PackedByteArray()
## The places near each town's camp worth working, by kind, nearest first: tiles with wild
## food plants, shore tiles to fish from, tiles with forage people can eat, woods, stony
## ground and muddy banks.
var _gather: Array[PackedInt32Array] = []
var _shore: Array[PackedInt32Array] = []
var _forage: Array[PackedInt32Array] = []
var _trees: Array[PackedInt32Array] = []
## Where a town that knows forestry could plant trees (see _plantable), nearest first, and
## the camps of the other towns near enough for their fields to reach that far.
var _plant_spots: Array[PackedInt32Array] = []
var _near_camps: Array[PackedInt32Array] = []
## The tiles of trees within reach where a town's charcoal burners may build their clamps:
## beyond its fields, nearest first.
var _burn_sites: Array[PackedInt32Array] = []
## The charcoal clamps smouldering, by tile, and the day each was lit (see
## Humans.CLAMP_DAYS).
var _clamps := {}
## The share of each town's hearths its lamps and candles lit today (Humans.LIGHT).
var _light := PackedFloat32Array()
var _stones: Array[PackedInt32Array] = []
var _clays: Array[PackedInt32Array] = []
## Each town's fields (farmland between field_near and field_far tiles of its
## fire), and the open ground there where it could lay out more, nearest first.
var _fields: Array[PackedInt32Array] = []
var _field_sites: Array[PackedInt32Array] = []
## The water within Humans.BOAT_FISH_RANGE of each town's camp, for its fishers in canoes.
var _waters: Array[PackedInt32Array] = []
## Each town's shelters (the households its dwellings shelter, Humans.HOUSEHOLDS, and its
## workshops' and priests' house's, where its artisans and priests live), storage pits and
## wells, and its pen (a tile, or -1), counted each month and when one is built, and the
## building it means to put up next once it has the materials (a WorldData.Structure).
var _huts := PackedInt32Array()
var _pits := PackedInt32Array()
var _wells := PackedInt32Array()
var _pens := PackedInt32Array()
## Each town's barns (in its rings and yards) and mills (among its fields: see
## Humans.BARN_FIELDS_EACH and MILL_FIELDS), counted each month.
var _barns := PackedInt32Array()
var _mills := PackedInt32Array()
## Where each town's barns stand, found as they're counted: for its reapers (barn_near).
var _barn_at: Array[PackedInt32Array] = []
## Each town's manufacturing (Industry), counted with its buildings: whether it has a
## brickworks and an oil press, the trades whose mills it has (bits of Artisans.Trade), and
## how many of its workshops are works.
var _kilns := PackedByteArray()
var _press := PackedByteArray()
var _trade_mills := PackedInt32Array()
var _works := PackedInt32Array()
## Shore within its fields' reach where a town that knows plank boats could build a dock,
## beside open water (Humans.OPEN_WATER), nearest first; and its dock, or -1.
var _harbours: Array[PackedInt32Array] = []
var _dock := PackedInt32Array()
var _planned := PackedByteArray()
## Each town's tame animals, its grown bulls (its oxen, for the plough) and grown horses (to
## ride), counted each month (see _tend_herds); the kind of animal it sends people out to
## catch (a Species.Kind, or Species.NONE), and whether it wants a male (1), a female (0) or
## either (2).
var _livestock := PackedInt32Array()
var _oxen := PackedInt32Array()
var _horses := PackedInt32Array()
var _taming := PackedByteArray()
var _taming_sex := PackedByteArray()
## Each town's shrine and standing stones: 1 if it has them (counted with the rest of its
## buildings); its temple, as far as it has grown (0 for none, else one more than its place in
## TEMPLES), and the tile it stands on (-1); its temple's modules, a count of each
## Modules.Kind, Kind.size() to a town; how fast it learns (Leaders: a wise leader's town
## learns faster); and the name of a leader who has just died, for the chronicle when their
## successor takes over.
var _shrine := PackedByteArray()
var _temple := PackedByteArray()
var _temple_at := PackedInt32Array()
var _modules := PackedByteArray()
var _decorations := PackedByteArray()
var _sacred := PackedByteArray()
var learn_rate := PackedFloat32Array()
var late_leader := PackedStringArray()
## The day each town last sent someone out to catch animals (see Humans.TAME_EVERY).
var _tame_sent := PackedInt32Array()
## The ore within Humans.MINE_RANGE of each town's camp, nearest first; its smelter (a tile,
## or -1); the ore it sends miners for (a WorldData.Ore); whether the tool it's shortest of
## is to be made of metal; and whether it's at war (counted each month).
var _ores: Array[PackedInt32Array] = []
## Whether each town fells standing trees, having little deadwood left (Humans.FELL_BELOW).
var _felling := PackedByteArray()
## Each town's deadwood within reach (People.deadwood), as of its last look round
## (_find_places).
var _deadwood := PackedFloat32Array()
## The share of each town's fuel that's wood, not brushwood, dung and straw (Humans.BRUSH),
## as of its last look round.
var _wood_share := PackedFloat32Array()
## The fuel each town's dwellings need, added up (Humans.HUT_FUEL and so on: see warmth).
var _dwelling_fuel := PackedFloat32Array()
var _smelters := PackedInt32Array()
var _mine_for := PackedByteArray()
var _short_metal := PackedByteArray()
var at_war := PackedByteArray()
## Each town's walls (a Walls.Level) and whether they're breached, and whether it has a keep,
## counted with the rest of its buildings; whether an army is besieging it (Armies keeps
## this); and how many vassals it has (counted each month, see Realms).
var _wall_level := PackedByteArray()
var _breached := PackedByteArray()
var _wall_ring := PackedByteArray()  # The ring its walls stand on, or 0.
## The day each town last raised its walls (Towns.REWALL_EVERY between them), or 0.
var walls_since := PackedInt32Array()
## The raids each town has suffered (Diplomacy counts them), for its feeling of being
## threatened (Towns._threatened).
var raided := PackedInt32Array()
## Whether _give_homes gives people homes of their own. Left false for a measurement that
## compares against the world before homes of their own: People.home stays -1, and every
## one walks to and from the town's fire as before (People.home_tile).
var give_homes := true
var _keep := PackedByteArray()
var besieged := PackedByteArray()
var vassal_count := PackedInt32Array()
## Work, leisure and unrest (see Unrest), each town's: how restless its people are and how
## cheerful (0 to 100), the share of its grown-ups' asks for work that found none last month,
## the day it last held or went to a festival, this month's asks by grown-ups and those
## that found no work, and the shifts worked at its inns this month.
## Weapons and armour of quality (see Arms), each town's: its skill at making each of
## Arms.KINDS, and the average quality of its stock of each (Arms.KINDS.size() to a town),
## and the kinds whose makers are known far and wide (bits, by Arms.KINDS).
var arms_skill := PackedFloat32Array()
var arms_quality := PackedFloat32Array()
var arms_renown := PackedByteArray()
var unrest := PackedFloat32Array()
var cheer := PackedFloat32Array()
var out_of_work := PackedFloat32Array()
var feasted := PackedInt32Array()
var asks := PackedInt32Array()
var idle_asks := PackedInt32Array()
var inn_shifts := PackedInt32Array()
# Not saved: each town's inns, the first of them (or -1), and the day its inns last took
# people on and how many that day.
var _inns := PackedInt32Array()
var _inn := PackedInt32Array()
var _inn_day := PackedInt32Array()
var _inn_today := PackedInt32Array()
# Not saved: each town's workshop of each trade (a tile, or -1: Artisans.Trade.size() to a
# town, in order), how many workshops it has, and the day its workshops last took people on and
# how many that day (see _shop_takes_on).
var _workshop := PackedInt32Array()
var _workshops := PackedInt32Array()
var _shop_day := PackedInt32Array()
var _shop_today := PackedInt32Array()
## Places someone has been sent to (tile: the day they're free again).
var _claims := {}
## What the party leaving a town chose the place _find_site last found it for (a Founding).
var _founding_why: int = Founding.LAND
## The native core (see Native), which looks for food for those asking for work (see
## _look_for_food), or null where it isn't built.
var _core: Object
## The tiles within DISK_RADIUS steps of a tile, as (x, y, steps) offsets from it, nearest
## first: one list for a tile on an even row, one for an odd row. Worked out once, so
## listing the tiles around a camp takes only additions.
static var _disks: Array[PackedInt32Array] = []


func count() -> int:
	var n := 0
	for c in culture:
		if c >= 0:
			n += 1
	return n


## Works out what isn't saved. Call it once a world is made or loaded, after People's.
func prepare(world: WorldData) -> void:
	_core = Native.core()
	var n := culture.size()
	# Saves from before knowledge and building have none of it yet.
	for list: Variant in [stone, clay, settled, known]:
		if list.size() != n:
			list.resize(n)
	if lessons.size() != n * Knowledge.Tech.size():
		lessons.resize(n * Knowledge.Tech.size())
	if overlord.size() != n:
		# Saves from before relations and conflict have no vassals.
		overlord.resize(n)
		overlord.fill(-1)
	if leader.size() != n:
		# Saves from before rule and faith: no leaders yet (they're chosen this month), and
		# no faiths.
		for list: Variant in [leader, ruling_house, shaman, faith]:
			list.resize(n)
			list.fill(-1)
		for list: Variant in [leader_born, leader_since, shaman_born]:
			list.resize(n)
			list.fill(0)
		legitimacy.resize(n)
		legitimacy.fill(Leaders.BASE_LEGITIMACY[0])
	if tomb_owed.size() != n:
		tomb_owed.resize(n)  # Saves from before tombs owe none.
		tomb_owed.fill(-1)
	if founded_for.size() != n:
		# Saves from before trading hubs: towns founded for their land, and no hubs until
		# they're next weighed (_weigh_hub).
		founded_for.resize(n)
		founded_for.fill(Founding.LAND)
		hub.resize(n)
		hub.fill(0)
	if disease.size() != n:
		# Saves from before sickness: none going round.
		disease.resize(n)
		disease.fill(-1)
		outbreak_began.resize(n)
		outbreak_began.fill(0)
		outbreak_dead.resize(n)
		outbreak_dead.fill(0)
	if kingdom_since.size() != n:
		# Saves from before states: no kingdoms.
		kingdom_since.resize(n)
		kingdom_since.fill(-1)
	if realm_id.size() != n:
		# Saves from before the rise and fall of realms: their realms are numbered afresh
		# (History.prepare).
		realm_id.resize(n)
		realm_id.fill(-1)
	if forgotten.size() != n:
		# Saves from before the rise and fall of realms, or from before it kept what towns
		# forgot: nothing is forgotten.
		forgotten.resize(n)
		forgotten.fill(0)
	if known_more.size() != n:
		# Saves from before there were more techs than one number holds: none of them yet.
		for list: Variant in [known_more, forgotten_more]:
			list.resize(n)
			list.fill(0)
	if site_repair.size() != site_tile.size():
		# Saves from before mending was told apart: what's going up is built as new.
		site_repair.resize(site_tile.size())
	if radius.size() != n:
		# Saves from before roads: every town in two rings round its fire.
		radius.resize(n)
		radius.fill(BASE_RADIUS)
	if arms_skill.size() != n * Arms.KINDS.size():
		# Saves from before arms of quality: everyone's are plain, and so are their skills.
		for list: Variant in [arms_skill, arms_quality]:
			list.resize(n * Arms.KINDS.size())
			list.fill(Arms.START)
		arms_renown.resize(n)
		arms_renown.fill(0)
	if unrest.size() != n:
		# Saves from before work and leisure: nobody out of work, restless, or lately at a
		# festival, and the fireside's cheer.
		for list: Variant in [unrest, out_of_work, asks, idle_asks, inn_shifts]:
			list.resize(n)
			list.fill(0)
		cheer.resize(n)
		cheer.fill(Unrest.FIRESIDE_CHEER)
		feasted.resize(n)
		feasted.fill(Unrest.NEVER)
	if metals.size() != n * 3:
		# Saves from before metals: no bars, and no metal tools.
		metals.resize(n * 3)
		metals.fill(0.0)
		metal_items.resize(n * Items.Kind.size())
		metal_items.fill(0)
		craft_metal.resize(n)
		craft_metal.fill(0)
	if gold.size() != n:
		# Saves from before gold and silver: none found yet.
		for list: Variant in [gold, silver, found]:
			list.resize(n)
			list.fill(0)
	if goods.size() != n * Artisans.Trade.size():
		# Saves from before the artisans: no goods made yet.
		goods.resize(n * Artisans.Trade.size())
		goods.fill(0.0)
	_workshop.resize(n * Artisans.Trade.size())
	_workshop.fill(-1)
	var no_tools := items.size() != n * Items.Kind.size()
	if no_tools:
		# Saves from before tools: each town gets the tools its knowledge lets it make.
		items.resize(n * Items.Kind.size())
		items.fill(0)
		made.resize(n)
		made.fill(0)
		craft_kind.resize(n)
		craft_kind.fill(NO_TOOL)
		craft_work.resize(n)
		craft_work.fill(0.0)
	count_people(world)
	_shortest.resize(n)
	_shortest.fill(NO_TOOL)
	_gather.resize(n)
	_shore.resize(n)
	_forage.resize(n)
	_trees.resize(n)
	_plant_spots.resize(n)
	_burn_sites.resize(n)
	if charcoal.size() != n:
		# Saves from before charcoal, candles and lamps: none made yet.
		for list: Variant in [charcoal, tallow, oil]:
			list.resize(n)
			list.fill(0.0)
	_light.resize(n)
	_light.fill(0.0)
	# The clamps a save holds go out within CLAMP_DAYS, unless their burners finish first.
	_clamps.clear()
	var lit := world.structure.find(WorldData.Structure.CLAMP)
	while lit >= 0:
		_clamps[lit] = world.day
		lit = world.structure.find(WorldData.Structure.CLAMP, lit + 1)
	_near_camps.resize(n)
	_harbours.resize(n)
	_dock.resize(n)
	_dock.fill(-1)
	_stones.resize(n)
	_clays.resize(n)
	_fields.resize(n)
	_field_sites.resize(n)
	_waters.resize(n)
	_ores.resize(n)
	_smelters.resize(n)
	_smelters.fill(-1)
	_huts.resize(n)
	for list: Variant in [_deadwood, _dwelling_fuel]:
		list.resize(n)
		list.fill(0.0)
	_wood_share.resize(n)
	_wood_share.fill(1.0)
	_pits.resize(n)
	_wells.resize(n)
	_pens.resize(n)
	for list: Variant in [_barns, _mills, _kilns, _press, _trade_mills, _works]:
		list.resize(n)
		list.fill(0)
	_barn_at.resize(n)
	_barn_at.fill(PackedInt32Array())
	_planned.resize(n)
	_planned.fill(WorldData.Structure.NONE)
	for list: Variant in [_livestock, _oxen, _horses, _taming, _taming_sex, _tame_sent, _shrine, _temple, _sacred, _decorations,
			_mine_for, _short_metal, at_war, _felling, _wall_level, _breached, _keep, besieged, vassal_count, _wall_ring,
			walls_since, raided,
			_inns, _inn_today, _workshops, _shop_today]:
		list.resize(n)
		list.fill(0)
	for list: Variant in [_inn, _inn_day, _shop_day, _temple_at]:
		list.resize(n)
		list.fill(-1)
	_modules.resize(n * Modules.Kind.size())
	_modules.fill(0)
	learn_rate.resize(n)
	learn_rate.fill(1.0)
	late_leader.resize(n)
	_taming.fill(Species.NONE)
	_tame_sent.fill(-Humans.TAME_EVERY)
	_claims.clear()
	# Each town's tame animals; any kept by a town that's gone go wild.
	var herds := []
	herds.resize(n)
	for t in n:
		herds[t] = []
	var wildlife := world.wildlife
	for i in wildlife.tame_animals():
		var t := wildlife.owner_of(i)
		if t < n and culture[t] >= 0:
			herds[t].append(i)
		else:
			wildlife.release_herds(t)
	Realms.count_vassals(world)
	for t in n:
		if culture[t] >= 0:
			_find_places(world, t)
			_count_buildings(world, t)
			_clear_lanes(world, t)  # (Towns that grew up before buildings took up their tiles.)
			_tend_herds(world, t, world.day, herds[t], false)
			if no_tools:
				for kind in Items.Kind.size():
					if knows(t, Items.TECHS[kind]):
						items[t * Items.Kind.size() + kind] = tools_wanted(t, kind)
						made[t] |= 1 << kind


## Whether a job is one for people away on a party (Parties: raiding, trading, bearing
## tribute or going to a festival) or in an army (Armies).
static func is_party_job(job: int) -> bool:
	return job == Job.RAID or job == Job.TRADE or job == Job.TRIBUTE or job == Job.FESTIVAL or job == Job.WAR \
		or job == Job.CARAVAN


## Whether someone is too important for the everyday work: a town's chief, or its shaman.
func is_dignitary(t: int, i: int) -> bool:
	return shaman[t] == i or (leader[t] == i and knows(t, Knowledge.Tech.CHIEFDOMS))


func has_shrine(t: int) -> bool:
	return _shrine[t] == 1


func has_temple(t: int) -> bool:
	return _temple[t] > 0


## Town `t`'s temple (one of TEMPLES), or NONE.
func temple(t: int) -> int:
	return TEMPLES[_temple[t] - 1] if _temple[t] > 0 else WorldData.Structure.NONE


## The tile town `t`'s temple stands on, or -1.
func temple_at(t: int) -> int:
	return _temple_at[t]


## Forgets town `t`'s temple and its modules, to count them again (_count_buildings).
func _clear_temple(t: int) -> void:
	_temple[t] = 0
	_temple_at[t] = -1
	for k in Modules.Kind.size():
		_modules[t * Modules.Kind.size() + k] = 0


## Whether a town has raised standing stones at its sacred place.
func has_stones(t: int) -> bool:
	return _sacred[t] == 1


## The shore near a town's camp, and its woods, in tiles.
func shore_count(t: int) -> int:
	return _shore[t].size()


func tree_count(t: int) -> int:
	return _trees[t].size()


## Counts each town's people, children and grown men, and the tools out with them, afresh.
func count_people(world: WorldData) -> void:
	var n := culture.size()
	for list: Variant in [size, children, men, sick_count]:
		list.resize(n)
		list.fill(0)
	in_use.resize(n * Items.Kind.size())
	in_use.fill(0)
	metal_in_use.resize(n * Items.Kind.size())
	metal_in_use.fill(0)
	var people := world.people
	var kits := people.kit.size() == people.town.size()
	for i in people.town.size():
		var t := people.town[i]
		if t >= 0:
			size[t] += 1
			if people.is_child(i, world.day):
				children[t] += 1
			elif people.is_man(i, world.day):
				men[t] += 1
			if people.tool[i] > 0:
				var k := t * Items.Kind.size() + Items.kind_of(people.tool[i])
				in_use[k] += 1
				if Items.is_metal(people.tool[i]):
					metal_in_use[k] += 1
			if kits and people.kit[i] != 0:
				var kit := people.kit[i]
				if kit & People.KIT_SHIELD:
					in_use[t * Items.Kind.size() + Items.Kind.SHIELD] += 1
				if kit & People.KIT_ARMOUR:
					in_use[t * Items.Kind.size() + Items.Kind.ARMOUR] += 1
					if kit & People.KIT_METAL_ARMOUR:
						metal_in_use[t * Items.Kind.size() + Items.Kind.ARMOUR] += 1
			if people.sick.size() == people.town.size() and people.sick[i] != 0:
				sick_count[t] += 1


## The bands a new world begins with: Humans.BANDS_PER_THOUSAND for every 1,000 tiles of
## land at Normal, in peoples of Humans.BANDS_PER_PEOPLE bands whose camps start near each
## other. Each people has its own language.
func found_starting_bands(world: WorldData, amount: WorldSettings.Amount) -> void:
	var land := world.terrain.size() - world.terrain.count(WorldData.Terrain.SHALLOW_WATER) \
			- world.terrain.count(WorldData.Terrain.DEEP_WATER) - world.terrain.count(WorldData.Terrain.IMPASSABLE_MOUNTAIN)
	var share: float = [0.0, 0.5, 1.0, 2.0][amount]
	var bands := roundi(land / 1000.0 * Humans.BANDS_PER_THOUSAND * share)
	if bands <= 0:
		return
	if world.people.town.is_empty():
		world.people.prepare(world)
	prepare(world)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([world.world_seed, "people"])
	var camps := PackedInt32Array()
	var homelands := PackedInt32Array()
	var peoples := ceili(bands / float(Humans.BANDS_PER_PEOPLE))
	for p in peoples:
		# Peoples start in pairs: every other one's homeland is a few days' walk from the
		# last one's (Humans.NEIGHBOURS), so they meet as they spread; the rest are far from
		# the other peoples', if there's room.
		var center := -1
		if p % 2 == 1 and not homelands.is_empty():
			center = _find_site(world, rng, homelands[-1], Humans.NEIGHBOURS[0], Humans.NEIGHBOURS[1], homelands,
					Humans.NEIGHBOURS[0] - 5, 0)
		for spacing in [90, 60, 35, 0]:
			if center >= 0:
				break
			var unsettled := _unsettled_land(world, rng, homelands)
			if unsettled >= 0:
				center = _find_site(world, rng, unsettled, 0, 60, homelands, spacing, 0)
			if center < 0:
				center = _find_site(world, rng, -1, 0, 0, homelands, spacing, 0)
			if center >= 0 and _land_size(world, center) < Humans.LEAST_HOMELAND * _land_size(world, -1):
				center = -1  # A scrap of land in the sea: no homeland for a people.
		if center < 0:
			break
		homelands.append(center)
		var people := world.cultures.add(hash([world.world_seed, "people", p]))
		var founded_here := PackedInt32Array()
		for b in mini(Humans.BANDS_PER_PEOPLE, bands - camps.size()):
			var site := center if b == 0 else _find_site(world, rng, center, Humans.CAMP_SPACING + 2, 35, camps,
					Humans.CAMP_SPACING + 4, 0)
			if site < 0 and b > 0:
				site = _find_site(world, rng, center, Humans.CAMP_SPACING, 45, camps, Humans.CAMP_SPACING, 0)
			if site < 0 or (b == 0 and _near_any(world, camps, site, Humans.CAMP_SPACING)):
				continue
			camps.append(site)
			var t := _new_town(world, people, site, 0, -1, rng.randi())
			var band_size := rng.randi_range(Humans.BAND_MIN, Humans.BAND_MAX)
			world.people.found_band(world, t, band_size, rng)
			food[t] = 40.0 * band_size
			wood[t] = 1.5 * band_size
			_pitch_camp(world, t)
			founded_here.append(t)
		for a in founded_here:
			for b in founded_here:
				if a < b:
					world.relations.meet(a, b, 0)
		if not founded_here.is_empty():
			var band_names := PackedStringArray()
			for t in founded_here:
				band_names.append(town_name[t])
			world.chronicle.add(0, Chronicle.Kind.FOUNDED, "The %s live in %s: %s." % [world.cultures.people_name(people),
					"one band" if founded_here.size() == 1 else "%d bands" % founded_here.size(), _list(band_names)],
					founded_here[0])


## A band's day begins: it eats the day's meals from its stores (a grown-up's and a
## child's, Humans.ADULT_MEAL and CHILD_MEAL), its stores spoil a little, and it burns
## firewood, more in winter. On its own day of the month it has its monthly check (see the
## class description).
@warning_ignore("integer_division")
func start_day(world: WorldData, day: int) -> void:
	var winter := world.month() >= 9
	if day % WorldData.DAYS_PER_YEAR == 0:
		count_people(world)  # Children growing up and people growing old can leave the counts a little off.
	if day % WorldData.DAYS_PER_MONTH == 0:
		Realms.count_vassals(world)
	world.parties.advance(world, day)
	world.caravans.advance(world, day)
	world.armies.advance(world, day)
	world.ships.advance(world, day)
	var herds := _herds_due(world, day)
	for t in culture.size():
		if culture[t] < 0:
			continue
		var kids := clampi(children[t], 0, size[t])
		var meals := (size[t] - kids) * Humans.ADULT_MEAL + kids * Humans.CHILD_MEAL
		if meals > 0.0:
			var eaten := minf(meals, food[t])
			food[t] -= eaten
			ration[t] = lerpf(ration[t], eaten / meals, 0.1)
		food[t] *= 1.0 - spoiling(t)
		_light[t] = _burn_light(t) if winter else 0.0
		var burnt := fuel_today(world, t, winter)
		if burnt > wood[t] and charcoal[t] > 0.0:
			# Out of firewood: charcoal, while it lasts.
			var short := (burnt - wood[t]) / Humans.CHARCOAL_HEAT
			charcoal[t] = maxf(charcoal[t] - short, 0.0)
		wood[t] = maxf(wood[t] - burnt, 0.0)
		if t % WorldData.DAYS_PER_MONTH == day % WorldData.DAYS_PER_MONTH:
			_monthly(world, t, day, herds.get(t, []))
	if day % WorldData.DAYS_PER_MONTH == 0:
		for place: int in _claims.keys():
			if _claims[place] < day:
				_claims.erase(place)
		for place: int in _clamps.keys():
			if _clamps[place] < day - Humans.CLAMP_DAYS:
				put_out_clamp(world, place)  # Left untended.


## Whether a band has been eating its fill and has some food put by: then its women have
## children.
func is_fed(t: int) -> bool:
	return ration[t] >= 0.95 and food[t] >= 5.0 * size[t]


func knows(t: int, tech: Knowledge.Tech) -> bool:
	if tech < Knowledge.WORD:
		return known[t] & (1 << tech) != 0
	return known_more[t] & (1 << (tech - Knowledge.WORD)) != 0


## Whether town `t`'s people know enough to settle down: to build huts, and to keep food
## through the lean months (drying it, or storing it).
func can_settle(t: int) -> bool:
	return knows(t, Knowledge.Tech.HUTS) and (knows(t, Knowledge.Tech.DRYING) or knows(t, Knowledge.Tech.STORAGE))


## The share of a town's food that spoils each day: less once it dries and smokes food,
## less again for as many of its people as its storage pits hold, and less again for the
## share of its food its pots hold.
func spoiling(t: int) -> float:
	var rate := Humans.SPOILING * (Knowledge.DRIED_SPOILING if knows(t, Knowledge.Tech.DRYING) else 1.0)
	rate *= 1.0 - 0.5 * minf(_pits[t] * Knowledge.PIT_HOLDS / float(maxi(size[t], 1)), 1.0)
	if _barns[t] > 0:
		rate *= 1.0 - Humans.BARN_DRY * minf(_barns[t] * Humans.BARN_HOLDS / maxf(food[t], 1.0), 1.0)
	return rate * (1.0 - 0.5 * minf(tool_count(t, Items.Kind.POT) * Items.POT_HOLDS / maxf(food[t], 1.0), 1.0))


## The share of a town's people who sleep under a roof (in its dwellings, workshops and
## priests' house, as many as they shelter), which keeps them warmer in winter.
func housed_share(t: int) -> float:
	return minf(_huts[t] / float(_shelters_needed(t)), 1.0)


# --- Fuel --------------------------------------------------------------------------------------

## How many fires a town keeps: one for every Humans.HOUSEHOLD of its people.
func hearths(t: int) -> int:
	return ceili(size[t] / float(Humans.HOUSEHOLD))


## The share of a hearth's fuel in a tent that a town's hearths need, its dwellings keeping
## some of the warmth in (Humans.HUT_FUEL and so on): its people in huts, houses of timber,
## of stone and timber and of stone, and workshops (Artisans.HOME_FUEL), and the rest in
## tents.
func warmth(t: int) -> float:
	var needed := _shelters_needed(t)
	var housed := mini(_huts[t], needed)
	if housed == 0:
		return 1.0
	return (_dwelling_fuel[t] / _huts[t] * housed + needed - housed) / needed


## The logs of firewood a town burns a day in an ordinary winter (Humans.HEARTH_WOOD), the
## rest of its fuel being brushwood, dung and straw (Humans.BRUSH).
func winter_fuel(t: int) -> float:
	return hearths(t) * Humans.HEARTH_WOOD * warmth(t) * _wood_share[t]


## The logs of firewood a town burns today: in winter, more in a hard one
## (Weather.WINTER_WOOD); otherwise only for cooking (Humans.COOKING).
func fuel_today(world: WorldData, t: int, winter: bool) -> float:
	if not winter:
		return winter_fuel(t) * Humans.COOKING
	return winter_fuel(t) * (1.0 + Weather.WINTER_WOOD * world.weather.cold_at(world, home[t]))


## The firewood a winter burns (Humans.WINTER_DAYS of it).
func winter_wood(t: int) -> float:
	return winter_fuel(t) * Humans.WINTER_DAYS


## The firewood a town lays in: Humans.WOOD_STORE winters' worth, or, with deadwood to spare
## within reach, Humans.WOOD_FOR_SALE winters' worth.
func wood_wanted(t: int) -> float:
	var winter := winter_wood(t)
	return winter * (Humans.WOOD_FOR_SALE if _deadwood[t] >= Humans.RICH_WOODS * winter else Humans.WOOD_STORE)


## How many times as often a town's people fall ill in winter out of firewood: up to
## Humans.COLD_ILLNESS, as wood is of its fuel.
func cold_illness(t: int) -> float:
	return 1.0 + (Humans.COLD_ILLNESS - 1.0) * _wood_share[t]


## The charcoal a town's smiths need (Humans.CHARCOAL_STORE): none unless it knows how to
## burn it and works metal.
func charcoal_needed(t: int) -> float:
	if not knows(t, Knowledge.Tech.CHARCOAL) or metal_grade(t) == 0:
		return 0.0
	return Humans.CHARCOAL_STORE


## The charcoal a town has its burners make: what its smiths need, or twice that with wood
## to spare, to sell.
func charcoal_wanted(t: int) -> float:
	var needed := charcoal_needed(t)
	return needed * (2.0 if needed > 0.0 and _deadwood[t] >= Humans.RICH_WOODS * winter_wood(t) else 1.0)


## A charcoal burner lights a clamp at `tile`.
func light_clamp(world: WorldData, tile: int) -> void:
	if world.structure[tile] == WorldData.Structure.NONE:
		world.structure[tile] = WorldData.Structure.CLAMP
		world.changed_tiles.append(tile)
		_clamps[tile] = world.day


## The clamp at `tile` has burnt out (its burner opens it and takes the charcoal), or was left
## to go out.
func put_out_clamp(world: WorldData, tile: int) -> void:
	_clamps.erase(tile)
	if world.structure[tile] == WorldData.Structure.CLAMP:
		world.structure[tile] = WorldData.Structure.NONE
		world.changed_tiles.append(tile)


## A winter day's light (Humans.LIGHT for each hearth): lamps of oil first, then candles of
## tallow, as the town knows how to make them (lamps, or oil from its press). Returns the share
## of its hearths lit.
func _burn_light(t: int) -> float:
	var wanted := hearths(t) * Humans.LIGHT
	if wanted <= 0.0:
		return 0.0
	var lamps := minf(oil[t], wanted) if makes_lamps(t) else 0.0
	oil[t] -= lamps
	var candles := minf(tallow[t], wanted - lamps) if knows(t, Knowledge.Tech.CANDLES) else 0.0
	tallow[t] -= candles
	return (lamps + candles) / wanted


## The share of a town's hearths lit this evening (0 out of winter).
func lit_share(t: int) -> float:
	return _light[t]


## How much more of something a town gets done in an evening by lamplight: `factor` (as
## Humans.LIT_CRAFT) with all its hearths lit, less for fewer.
func by_lamplight(t: int, factor: float) -> float:
	return 1.0 + (factor - 1.0) * _light[t]


## Whether town `t` burns lamps: it knows how to make them, or presses oil for them.
func makes_lamps(t: int) -> bool:
	return knows(t, Knowledge.Tech.LAMPS) or knows(t, Knowledge.Tech.OIL_PRESSES)


## What a worker brought home besides food (or a reaper to a barn, People._store): oil
## rendered from the fish (Humans.FISH_OIL), once a town makes lamps, or pressed from the
## harvest at its oil press (Industry.PRESS_OIL), and tallow from the game
## (Humans.GAME_TALLOW), once it makes candles; while it has less than Humans.LIGHT_STORE
## winters' worth of each.
func render(t: int, job: int, food_days: float) -> void:
	if (job == Job.FISH or job == Job.SAIL) and makes_lamps(t) and oil[t] < light_wanted(t):
		oil[t] += food_days * Humans.FISH_OIL
	elif job == Job.FARM and _press[t] != 0 and oil[t] < light_wanted(t):
		oil[t] += food_days * Industry.PRESS_OIL
	elif job == Job.HUNT and knows(t, Knowledge.Tech.CANDLES) and tallow[t] < light_wanted(t):
		tallow[t] += food_days * Humans.GAME_TALLOW


## The oil, or tallow, a town keeps: Humans.LIGHT_STORE winters' light.
func light_wanted(t: int) -> float:
	return hearths(t) * Humans.LIGHT * Humans.WINTER_DAYS * Humans.LIGHT_STORE


## "Lamps and candles · 12 winter evenings of oil and 4 of tallow put by · lit this
## evening", or empty for a town that makes neither.
func light_text(t: int) -> String:
	var lights := PackedStringArray()
	if makes_lamps(t):
		lights.append("lamps")
	if knows(t, Knowledge.Tech.CANDLES):
		lights.append("candles")
	if lights.is_empty():
		return ""
	var night := maxf(hearths(t) * Humans.LIGHT, 0.01)
	var text := " and ".join(lights)
	text = text[0].to_upper() + text.substr(1) + " · %d winter evenings of oil and %d of tallow put by" % [
			roundi(oil[t] / night), roundi(tallow[t] / night)]
	return text + (" · %d%% of its hearths lit this evening" % roundi(100.0 * _light[t]) if _light[t] > 0.0 else "")


## A month's chance that a town's fires set one of its homes alight (fires_this_month): if
## they do, one of its dwellings or workshops catches, by what it's built of (catches), and
## burns (_burn).
func _house_fire(world: WorldData, t: int, day: int) -> void:
	if _huts[t] == 0:
		return
	var chance := fires_this_month(world, t)
	if chance <= 0.0 or _roll(world, 2000003 + t, day, 71) >= chance:
		return
	var dwellings := PackedInt32Array()
	for i in _tiles_within(world, home[t], radius[t]):
		if _is_dwelling(world.structure[i]) or Artisans.trade_of(world.structure[i]) >= 0:
			dwellings.append(i)
	if dwellings.is_empty():
		return
	var first := dwellings[int(_roll(world, 2000003 + t, day, 72) * dwellings.size()) % dwellings.size()]
	if _roll(world, first, day, 76) < catches(world, first):
		_burn(world, t, first, day, world.season() == 3)
		Bridges.burn(world, first, day)  # A wooden bridge nearby may catch too.


## This month's chance that a town's fires set one of its dwellings alight: in winter its
## hearths' (fire_chance), more in a hard one (Humans.WINTER_FIRES); in a drought's summer its
## cooking fires' (Humans.SUMMER_FIRES); otherwise none.
func fires_this_month(world: WorldData, t: int) -> float:
	match world.season():
		3:
			return fire_chance(t) * (1.0 + Humans.WINTER_FIRES * world.weather.cold_at(world, home[t]))
		1:
			return fire_chance(t) * Humans.SUMMER_FIRES * world.weather.dry_at(world, home[t])
	return 0.0


## The chance a winter month that a town's hearths set one of its dwellings alight: more for
## more hearths, and with its lamps and candles burning (Humans.FIRE_CHANCE).
func fire_chance(t: int) -> float:
	return minf(Humans.FIRE_CHANCE * hearths(t) / Humans.FIRE_HEARTHS, Humans.FIRE_MOST) \
			* by_lamplight(t, Humans.LIGHT_FIRES)


## How readily the dwelling or workshop on tile `i` catches fire, from 0 to 1: by what it's
## built of (Humans.FIRE_CATCHES), and more in a drought (Humans.DROUGHT_FIRE). 0 for anything
## else.
static func catches(world: WorldData, i: int) -> float:
	var built := world.structure[i]
	if not Humans.FIRE_CATCHES.has(built):
		return 0.0
	var catching: float = Humans.FIRE_CATCHES[built]
	return minf(catching * (1.0 + Humans.DROUGHT_FIRE * world.weather.dry_at(world, i)), 1.0)


## A fire in a town's dwelling at `first`, spreading to each dwelling or workshop beside a
## burning one with Humans.FIRE_SPREADS (as readily as each catches, and less in a planned
## town, and less again under roofs of tile: Industry.TILED_SPREAD; more from one row of timber
## houses to the next, Humans.ROW_SPREAD). Each burnt is left damaged, and for each household
## it sheltered may take one of its people with it (Humans.FIRE_DEATH). The chronicle tells of
## it, on a `winter` night or a dry summer's day.
func _burn(world: WorldData, t: int, first: int, day: int, winter := true) -> void:
	var spread := Humans.FIRE_SPREADS * (Humans.PLANNED_SPREAD if knows(t, Knowledge.Tech.TOWN_PLANNING) else 1.0) \
			* (Industry.TILED_SPREAD if Industry.tiled(self, t) else 1.0)
	var burning := [first]
	var burnt := 0
	var dead := 0
	var look := BuildingStyles.look_of_town(world, t)
	var workshops := PackedStringArray()
	while not burning.is_empty():
		var tile: int = burning.pop_back()
		var built := world.structure[tile]
		if not Humans.FIRE_CATCHES.has(built):
			continue  # Burnt already.
		BuildingStyles.remember(world, tile, built, look)
		world.structure[tile] = DAMAGED[built]
		world.changed_tiles.append(tile)
		if _is_dwelling(built):
			burnt += 1
		else:
			workshops.append(BuildingStyles._a(BUILDING_NAMES[built][0]))
		var households: int = Humans.HOUSEHOLDS.get(built, 1)  # (A workshop's, one.)
		for household in households:
			var salt := 73 if household == 0 else 90 + 2 * household
			if _roll(world, tile, day, salt) < Humans.FIRE_DEATH:
				var members := world.people.members(t)
				if not members.is_empty():
					world.people.remove(world, members[int(_roll(world, tile, day, salt + 1) * members.size())
							% members.size()], People.Death.FIRE)
					dead += 1
		for next in world.neighbours(tile):
			var along := Humans.ROW_SPREAD if built == WorldData.Structure.ROW_HOUSES \
					and world.structure[next] == WorldData.Structure.ROW_HOUSES else 1.0
			if Humans.FIRE_CATCHES.has(world.structure[next]) \
					and _roll(world, next, day, 75) < spread * along * catches(world, next):
				burning.append(next)
	_count_buildings(world, t)
	var burned := PackedStringArray()
	if burnt > 0:
		burned.append("a dwelling" if burnt == 1 else "%d dwellings" % burnt)
	burned.append_array(workshops)
	var homes := _list(burned)
	var lost := "" if dead == 0 else (", and one died in the flames" if dead == 1 else ", and %d died in the flames" % dead)
	world.chronicle.add(day, Chronicle.Kind.FIRE, "Fire broke out in %s of the %s %s, burning %s%s." % [
			town_name[t], world.cultures.people_name(culture[t]),
			"one winter's night" if winter else "one dry summer's day", homes, lost], t)


# --- Barns and mills ---------------------------------------------------------------------------

## The barns a town wants: one for every Humans.BARN_FIELDS_EACH of its fields, once it
## knows barns and is a village with Humans.BARN_FIELDS fields.
func barns_wanted(t: int) -> int:
	var fields := _fields[t].size()
	if not knows(t, Knowledge.Tech.BARNS) or settled[t] < 2 or fields < Humans.BARN_FIELDS:
		return 0
	return ceili(fields / float(Humans.BARN_FIELDS_EACH))


## The mills a town wants: one for every Humans.MILL_FIELDS of its fields, once it knows
## watermills (or horse mills) and is a village.
func mills_wanted(t: int) -> int:
	if not (knows(t, Knowledge.Tech.WATERMILLS) or knows(t, Knowledge.Tech.HORSE_MILLS)) or settled[t] < 2:
		return 0
	return floori(_fields[t].size() / float(Humans.MILL_FIELDS))


## How much more milk and eggs a town's herds give for its barns' byres and hay: up to
## Humans.BARN_PRODUCE, with all the barns it wants.
func barn_produce(t: int) -> float:
	if _barns[t] == 0:
		return 1.0
	return 1.0 + (Humans.BARN_PRODUCE - 1.0) * minf(_barns[t] / float(maxi(barns_wanted(t), 1)), 1.0)


## Where a mill, a brickworks or an oil press goes, among a town's fields (beyond its rings,
## out to field_far), nearest first, on open ground off its fields: a mill turned by water
## (Industry.WATER_MILLS) beside running water (a stream or river), or nowhere; a windmill
## on a rise if there's one, or else on the flat; anything else on the nearest open ground.
func _mill_spot(world: WorldData, t: int, kind: int) -> int:
	var at := home[t]
	var flat := -1
	var water := kind in Industry.WATER_MILLS
	for i in _tiles_within(world, at, field_far(t)):
		if PathFinder.distance(world, at, i) <= radius[t] or not _open(world, i) \
				or world.structure[i] != WorldData.Structure.NONE:
			continue
		if water:
			for next in _around(world, i):
				if _is_stream(world, next):
					return i
		elif kind != WorldData.Structure.WINDMILL:
			return i
		elif world.terrain[i] == WorldData.Terrain.HILLS:
			return i
		elif flat < 0:
			flat = i
	return -1 if water else flat


## Whether a tile is running water: a stream or river, water with no more than two tiles of
## water beside it (a lake's or the sea's has more).
static func _is_stream(world: WorldData, i: int) -> bool:
	var ground := world.terrain[i]
	if ground != WorldData.Terrain.SHALLOW_WATER and ground != WorldData.Terrain.DEEP_WATER:
		return false
	var wet := 0
	for next in world.neighbours(i):
		var beside := world.terrain[next]
		if beside == WorldData.Terrain.SHALLOW_WATER or beside == WorldData.Terrain.DEEP_WATER:
			wet += 1
	return wet <= 2


# --- Docks and ships ---------------------------------------------------------------------------

## Whether a town wants a dock: once it knows plank boats, settled by open water within its
## fields' reach (_harbours), with none yet.
func docks_wanted(t: int) -> bool:
	return _dock[t] < 0 and not _harbours[t].is_empty() and knows(t, Knowledge.Tech.PLANK_BOATS)


## The ships a town wants, once it has a dock: one for every Humans.PEOPLE_PER_SHIP of its
## people, at least one, and at most Humans.MOST_SHIPS.
func ships_wanted(t: int) -> int:
	if _dock[t] < 0:
		return 0
	return clampi(size[t] / Humans.PEOPLE_PER_SHIP, 1, Humans.MOST_SHIPS)


## A town's dock, or -1.
func dock_of(t: int) -> int:
	return _dock[t]


## Where a dock goes: on the open shore nearest its fire (_harbours).
func _dock_spot(world: WorldData, t: int) -> int:
	for i in _harbours[t]:
		if i != home[t] and _open(world, i) and world.structure[i] == WorldData.Structure.NONE:
			return i
	return -1


## Where a ship goes up: on the open shore beside open water nearest the town's dock, no more
## than two tiles from it; -1 if there's none (or no dock).
func _slipway(world: WorldData, t: int) -> int:
	var dock := _dock[t]
	if dock < 0:
		return -1
	var best := -1
	var best_distance := 3
	for i in _harbours[t]:
		if i == dock or i == home[t] or not _open(world, i) or world.structure[i] != WorldData.Structure.NONE:
			continue
		var distance := PathFinder.distance(world, dock, i)
		if distance < best_distance:
			best_distance = distance
			best = i
	return best


## Launches the ship built at `slipway`: a sailing ship once the town knows sail, or else a
## plank boat, moored at a berth beside its dock (the slipway's, if its dock is gone).
func _launch(world: WorldData, t: int, slipway: int, day: int) -> void:
	if slipway < 0:
		return
	var dock := _dock[t] if _dock[t] >= 0 else slipway
	var berth := _open_water_beside(world, dock, world.ships.count_of(t))
	if berth < 0:
		dock = slipway
		berth = _open_water_beside(world, slipway)
	if berth < 0:
		return
	var ship_kind := Ships.Kind.SAILING_SHIP if knows(t, Knowledge.Tech.SAILS) else Ships.Kind.PLANK_BOAT
	var first := world.ships.count_of(t, ship_kind) == 0
	world.ships.launch(world, t, ship_kind, dock, berth, day)
	if first:
		world.chronicle.add(day, Chronicle.Kind.BUILT, "%s launched their first %s." % [town_name[t],
				Ships.NAMES[ship_kind]], t)


## A tile of open water beside tile `i`, where a ship can moor (the `nth` of them, round
## again if there are fewer): of a lake or sea of Humans.OPEN_WATER tiles or more, and not
## a stream running into it. -1 if there's none.
func _open_water_beside(world: WorldData, i: int, nth := 0) -> int:
	var waters := world.ensure_waters()
	var found := PackedInt32Array()
	for k in range(i * 6, i * 6 + 6):
		var next := world.neighbour_table[k]
		if next >= 0 and waters[next] >= 0 and world.water_sizes[waters[next]] >= Humans.OPEN_WATER \
				and not _is_stream(world, next):
			found.append(next)
	if found.is_empty():
		return -1
	return found[nth % found.size()]


static func _is_dwelling(built: int) -> bool:
	return DWELLINGS.has(built)


## Whether `built` is a home of its own (a hut or a house, of timber or stone): a dwelling, but
## not a row of homes or a tenement (TownPlans.dense_home), whose households all lose their home
## if it's taken for something else.
static func single_home(built: int) -> bool:
	var age := DWELLINGS.find(built)
	return age >= 0 and age < DWELLINGS.find(WorldData.Structure.ROW_HOUSES)


## Whether a town has run out of fuel: no firewood, and no charcoal either.
func out_of_fuel(t: int) -> bool:
	return wood[t] < 1.0 and charcoal[t] < 1.0


## Whether a town has carts for its wood: it knows roads, and has oxen or horses to pull
## them (Humans.CART).
func has_carts(t: int) -> bool:
	return (_oxen[t] > 0 or _horses[t] > 0) and knows(t, Knowledge.Tech.ROADS)


## "120 logs put by, of 200 wanted for the winter: 8 hearths burning 1.4 a winter day, the
## huts keeping in a fifth of the warmth, brushwood and dung for half the fires" and so on.
func fuel_text(t: int) -> String:
	var text := "%d %s burning %.1f %s a winter day" % [hearths(t), "hearth" if hearths(t) == 1 else "hearths",
			winter_fuel(t), "log" if is_equal_approx(winter_fuel(t), 1.0) else "logs"]
	var kept := roundi(100.0 * (1.0 - warmth(t)))
	if kept > 0:
		text += ", %s keeping in %d%% of the warmth" % ["huts" if settled[t] < 2 else "its dwellings", kept]
	var other := roundi(100.0 * (1.0 - _wood_share[t]))
	if other > 0:
		text += ", %s for %d%% of the fuel" % ["brushwood, dung and straw" if settled[t] == 2 else "brushwood and dung", other]
	text += " · lays in %d" % roundi(wood_wanted(t))
	if is_felling(t):
		text += ", felling for it"
	elif _deadwood[t] >= Humans.RICH_WOODS * winter_wood(t):
		text += ", with wood to spare"
	return text


## A trip of `job` done by one of a town's people teaches it a little of each tech that job
## teaches (`trips` of them, as many lessons), and it learns a tech once it has done all its
## lessons. Not one it has forgotten, for now (_forget).
func learn_by_doing(world: WorldData, t: int, job: int, day: int, trips := 1.0) -> void:
	for tech in Knowledge.taught_by(job):
		if Knowledge.can_learn(known[t], known_more[t], tech) \
				and (forgotten[t] if tech < Knowledge.WORD else forgotten_more[t]) & (1 << (tech % Knowledge.WORD)) == 0:
			var k := t * Knowledge.Tech.size() + tech
			lessons[k] += trips * learn_rate[t]
			if lessons[k] >= Knowledge.LESSONS[tech]:
				_learn(world, t, tech, day, -1)


## Adds `amount` lessons of `tech` to what a town has done towards it, if it can learn it yet,
## as when nursing its sick teaches it herbal remedies.
func learn_lessons(world: WorldData, t: int, tech: int, amount: float, day: int) -> void:
	if not Knowledge.can_learn(known[t], known_more[t], tech) or Knowledge.has(forgotten[t], forgotten_more[t], tech):
		return
	var k := t * Knowledge.Tech.size() + tech
	lessons[k] += amount * learn_rate[t]
	if lessons[k] >= Knowledge.LESSONS[tech]:
		_learn(world, t, tech, day, -1)


## Adds to a building going up at `tile` the work of `days`. Returns false if there's no
## building going up there any more (it's finished, or the camp moved).
func build(world: WorldData, t: int, tile: int, days: float, day: int) -> bool:
	for k in site_tile.size():
		if site_tile[k] == tile and site_town[k] == t:
			site_work[k] += days
			if site_work[k] >= Humans.BUILD_DAYS[site_kind[k]]:
				_finish_building(world, k, day)
				return false
			return true
	return false


## How far along a town's building is, from 0 to 1, and what it is, or [-1, 0.0] if it
## isn't building anything.
func building(t: int) -> Array:
	for k in site_tile.size():
		if site_town[k] == t:
			return [site_kind[k], site_work[k] / Humans.BUILD_DAYS[site_kind[k]]]
	return [-1, 0.0]


## Work for one of a town's people at camp: a Vector2i of the Job and where (a tile, or
## for a hunt the group of animals as -1 - group). Job.NONE if there's nothing worth doing.
## Children (`child`) aren't sent hunting. In the growing season (Unrest.working), a
## grown-up's ask counts towards how many of the town's people are out of work: those that
## find nothing while its stores aren't full.
func find_work(world: WorldData, t: int, person: int, day: int, child := false) -> Vector2i:
	if besieged[t]:
		return _work_inside(world, t, person, day, child)
	var counted := not child and Unrest.working(world)
	if counted:
		asks[t] += 1
	if _wall_level[t] > 0 and not _breached[t] and not child and world.people.male[person] == 1 \
			and _roll(world, person, day, 90) < Humans.WATCH_SHARE:
		# A turn on watch on the walls.
		var posts := Walls.posts(world, t)
		if not posts.is_empty():
			return Vector2i(Job.GUARD, posts[int(_roll(world, person, day, 91) * posts.size()) % posts.size()])
	var at := world.people.home_tile(world, person)  # Work is looked for from where they live, not the fire.
	var people := maxi(size[t], 1)
	if not child and food[t] >= Humans.BUILDING_FOOD * people:
		# Some help with the building going up, if there is one.
		for k in site_tile.size():
			if site_town[k] == t and _roll(world, person, day, 3) < 0.5:
				return Vector2i(Job.BUILD, site_tile[k])
		# And some fetch what the next building, or the next tool, or its workshops, need.
		var short := _short_of(world, t)
		if short == Job.NONE:
			short = _tool_short_of(world, t)
		if short == Job.NONE:
			short = _workshop_short_of(world, t)
		# And some make the tools it's short of.
		if craft_kind[t] != NO_TOOL and _roll(world, person, day, 6) < Humans.TOOLMAKERS:
			return Vector2i(Job.CRAFT, craft_place(t))
		# And some build its roads and streets.
		if not child and _roll(world, person, day, 92) < Roads.ROAD_BUILDERS:
			var road := world.road_works.next_tile(world, t)
			if road >= 0:
				return Vector2i(Job.ROAD, road)
		if short != Job.NONE and _roll(world, person, day, 4) < 0.45:
			var place := -1
			if short == Job.MINE:
				place = _free_ore(world, t, _mine_for[t], day)
			else:
				var places: PackedInt32Array = _trees[t] if short == Job.WOOD else (_stones[t] if short == Job.STONE else _clays[t])
				place = _free_place(world, places, day, short, is_felling(t))
			if place >= 0:
				return _claim(place, short, day)
	# Farm work, sowing in spring and reaping what's ripe, comes before anything else.
	if _roll(world, person, day, 5) < Humans.FARMERS:
		var field := _farm_work(world, t, day, at)
		if field >= 0:
			return _claim(field, Job.FARM, day)
	# Now and then, while the town lacks a breeding pair of a kind it can keep, someone goes
	# to catch one, if there are any within an expedition's reach.
	if not child and _taming[t] != Species.NONE and day - _tame_sent[t] >= Humans.TAME_EVERY \
			and _roll(world, person, day, 8) < Humans.TAMERS:
		_tame_sent[t] = day
		var wild := _wild_group_near(world, at, _taming[t])
		if wild >= 0:
			return Vector2i(Job.TAME, -1 - wild)
	# Firewood, while there's too little put by for the cold months.
	var wanted := wood_wanted(t)
	var month := world.month()
	if wood[t] < wanted and (month >= 6 or wood[t] < wanted * 0.25) \
			and _roll(world, person, day, 1) < (Humans.WINTER_WOODCUTTERS if month >= 9 else Humans.WOODCUTTERS):
		var trees := _free_place(world, _trees[t], day, Job.WOOD, is_felling(t))
		if trees >= 0:
			return _claim(trees, Job.WOOD, day)
	# Charcoal burnt, while its smiths have too little: fewer go the nearer it has enough, as
	# those out burning will bring more.
	var coal_wanted := charcoal_wanted(t)
	if not child and charcoal[t] < coal_wanted \
			and _roll(world, person, day, 95) < Humans.CHARCOAL_BURNERS * (1.0 - charcoal[t] / coal_wanted):
		for site in _burn_sites[t]:
			if _claims.get(site, -1) < day and world.wood[site] >= Humans.CLAMP_WOOD \
					and world.structure[site] == WorldData.Structure.NONE:
				return _claim(site, Job.CHARCOAL, day)
	# Trees planted, in the planting months, while its woods are too few.
	if not child and world.month() in Humans.PLANTING_MONTHS and _trees[t].size() < woods_wanted(t) \
			and _roll(world, person, day, 94) < Humans.PLANTERS:
		for spot in _plant_spots[t]:
			if _claims.get(spot, -1) < day and WorldSimulation.can_plant(world, spot):
				return _claim(spot, Job.PLANT, day)
	# A shift at the inn, for the few it takes on each day, and at the workshops.
	if not child and _inns[t] > 0 and _inn_takes_on(t, day):
		return Vector2i(Job.INN, _inn[t])
	if not child and _workshops[t] > 0:
		var shop := _shop_takes_on(world, t, day)
		if shop >= 0:
			return Vector2i(Job.SHOP, shop)
	# Food, until there's plenty put by: then the rest are at their leisure, and some of them
	# dig the gold or silver it has found.
	if food[t] >= Humans.FULL_STORES * people:
		if found[t] != 0 and not child and _roll(world, person, day, 97) < Humans.PRECIOUS_DIGGERS:
			var vein := _free_precious(world, t, day)
			if vein >= 0:
				return _claim(vein, Job.MINE, day)
		return Vector2i(Job.NONE, -1)
	# A hand on a ship going out fishing, while one wants hands (Ships).
	if not child and _roll(world, person, day, 96) < Humans.SHIP_HANDS:
		var dock := world.ships.wants_hands(t)
		if dock >= 0:
			return Vector2i(Job.SAIL, dock)
	# Hunting, for some of them, when there's game about.
	if not child and _roll(world, person, day, 2) < Humans.HUNTERS:
		var game := _game_near(world, at)
		if game >= 0:
			return Vector2i(Job.HUNT, -1 - game)
	# Otherwise the best of the places looked at for food: out on the water too, with a
	# canoe free to take.
	var best := -1
	var best_job := Job.NONE
	var best_score := 1.0
	var canoe := in_use[t * Items.Kind.size() + Items.Kind.CANOE] < items[t * Items.Kind.size() + Items.Kind.CANOE]
	for place in _gather[t]:
		# Wild plants only hold food while it's ripe, so any food on them is ripe.
		if world.food[place] >= WorldSimulation.TRACE and _claims.get(place, -1) < day:
			var score := world.food[place] * Humans.WILD_FOOD_DAYS / (1.0 + 0.3 * PathFinder.distance(world, at, place))
			if score > best_score:
				best_score = score
				best = place
				best_job = Job.GATHER
	var looked := _look_for_food(world, t, person, day, at, best_score, canoe)
	if looked.x >= 0:
		best = looked.x
		best_job = looked.y
	if best < 0:
		if counted:
			idle_asks[t] += 1  # Out of work.
		return Vector2i(Job.NONE, -1)
	return _claim(best, best_job, day)


## The best of LOOKS places of each kind, picked at random, to send someone for food, as
## Vector2i(place, Job), if it beats `best_score`; or (-1, -1). The places are shore to
## fish from, land to forage, and (with a canoe free to take) water to fish out on. This is
## most of an ask's work, so the native core does it where it's built, the same way; here,
## the rolls (_roll) and distances (PathFinder.distance) are worked out in place, as a call
## costs more than the sum.
@warning_ignore("integer_division")
func _look_for_food(world: WorldData, t: int, person: int, day: int, at: int, best_score: float, canoe: bool) -> Vector2i:
	var grown := Wildlife.growing_days(day)
	var waters: PackedInt32Array = _waters[t] if canoe else PackedInt32Array()
	var roll_base := person * 2246822519 + day * 3266489917 + world.world_seed
	if _core != null:
		var weather := world.weather
		return _core.call(&"look_for_food", _shore[t], _forage[t], waters, _claims, day, roll_base, at, best_score, grown,
				world.terrain, world.neighbour_table, world.size.x, world.vegetation, world.fertility, world.forage,
				world.forage_grown, weather.growth, weather.dry, weather.grid_width)
	var lists: Array[PackedInt32Array] = [_shore[t], _forage[t], waters]
	var best := Vector2i(-1, -1)
	var w := world.size.x
	var at_y := at / w
	var at_q := at - at_y * w - (at_y - (at_y & 1)) / 2
	for k in LOOKS:
		for kind in FOOD_LOOKS.size():
			var places := lists[kind]
			if places.is_empty():
				continue
			var roll := (hash(roll_base + (FOOD_ROLLS[kind] + k) * 668265263) % 100000) / 100000.0
			var place := places[int(roll * places.size()) % places.size()]
			if _claims.get(place, -1) >= day:
				continue
			var y := place / w
			var dq := at_q - (place - y * w - (y - (y & 1)) / 2)
			var dr := at_y - y
			var food := People.forage_at_grown(world, place, grown) if FOOD_LOOKS[kind] == Job.FORAGE \
					else People.fish_at_grown(world, place, grown)
			var score := food / (1.0 + 0.3 * ((absi(dq) + absi(dr) + absi(dq + dr)) / 2))
			if score > best_score:
				best_score = score
				best = Vector2i(place, FOOD_LOOKS[kind])
	return best


## Work for a town under siege (Armies), whose people keep inside its walls: the building
## going up inside them, if any, and the toolmaking; nothing else.
func _work_inside(world: WorldData, t: int, person: int, day: int, child: bool) -> Vector2i:
	if child:
		return Vector2i(Job.NONE, -1)
	for k in site_tile.size():
		if site_town[k] == t and PathFinder.distance(world, home[t], site_tile[k]) <= radius[t] \
				and _roll(world, person, day, 3) < 0.5:
			return Vector2i(Job.BUILD, site_tile[k])
	if craft_kind[t] != NO_TOOL and _roll(world, person, day, 6) < Humans.TOOLMAKERS:
		return Vector2i(Job.CRAFT, home[t])
	return Vector2i(Job.NONE, -1)


## A one-line summary of a town for the HUD and its panel: "Ostra, a band of 23 Kavari".
func title(world: WorldData, t: int) -> String:
	var kind: String = TownPlans.town_word(self, t) if settled[t] == 2 else ["band", "homestead"][settled[t]]
	return "%s, a %s of %d %s" % [town_name[t], kind, size[t], world.cultures.people_name(culture[t])]


## "baskets, fishing nets and hooks": what a town knows, in the order of the tree.
func known_names(t: int) -> PackedStringArray:
	var names := PackedStringArray()
	for tech in Knowledge.Tech.size():
		if knows(t, tech):
			names.append(Knowledge.NAMES[tech])
	return names


## The techs a town is learning, the furthest along first: [tech, share learned] pairs.
func learning(t: int) -> Array:
	var found := []
	for tech in Knowledge.Tech.size():
		var done := lessons[t * Knowledge.Tech.size() + tech] / Knowledge.LESSONS[tech]
		if done > 0.0 and Knowledge.can_learn(known[t], known_more[t], tech) \
				and not Knowledge.has(forgotten[t], forgotten_more[t], tech):
			found.append([tech, done])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	return found


## "masonry and town planning": the techs a town has forgotten and can't learn again yet
## (_forget), in the order of the tree.
func forgotten_names(t: int) -> PackedStringArray:
	var names := PackedStringArray()
	for tech in Knowledge.Tech.size():
		if Knowledge.has(forgotten[t], forgotten_more[t], tech):
			names.append(Knowledge.NAMES[tech])
	return names


## What stands in a town's camp: "3 huts, 2 tents and a drying rack".
func buildings_text(world: WorldData, t: int) -> String:
	var parts := PackedStringArray()
	if _wall_level[t] > 0:
		parts.append(Walls.LEVEL_NAMES[_wall_level[t]] + (" (breached)" if _breached[t] else ""))
	for kind: int in BUILDING_NAMES:
		if kind == WorldData.Structure.SHIP:
			continue  # On the stocks: see Ships.text for its ships.
		var n := _count(world, t, kind)
		if n > 0:
			parts.append(BuildingStyles._a(BUILDING_NAMES[kind][0]) if n == 1 else "%d %s" % [n, BUILDING_NAMES[kind][1]])
	for kind: int in REPAIRED:
		var n := _count(world, t, kind)
		if n > 0:
			var name: Array = BUILDING_NAMES[REPAIRED[kind]]
			parts.append(("a damaged " + name[0]) if n == 1 else "%d damaged %s" % [n, name[1]])
	return _list(parts)


## The town with the nearest camp within 2 tiles of a tile (where its buildings stand), or
## -1.
func camp_near(world: WorldData, i: int) -> int:
	var nearest := -1
	var nearest_distance := 1 << 30
	for t in culture.size():
		if culture[t] >= 0:
			var distance := PathFinder.distance(world, home[t], i)
			if distance <= radius[t] and distance < nearest_distance:
				nearest_distance = distance
				nearest = t
	return nearest


## The town whose camp or fields a tile is among (within field_far of its fire), nearest
## first, or -1: whose building stands there.
func builder_of(world: WorldData, i: int) -> int:
	var nearest := -1
	var nearest_distance := 1 << 30
	for t in culture.size():
		if culture[t] >= 0:
			var distance := PathFinder.distance(world, home[t], i)
			if distance <= field_far(t) and distance < nearest_distance:
				nearest_distance = distance
				nearest = t
	return nearest


## Raiders set fire to one of a town's buildings: a dwelling, drying rack, storage pit (in its
## rings or its yards) or well is left damaged. Their torches find what burns: a dwelling is
## picked as readily as it catches (catches), the rest as readily as a hut. A town with walls
## round its core burns first in its suburbs outside them, which have none to fight behind.
## Returns what they burned ("a hut"), or empty if there was nothing.
func damage_camp(world: WorldData, t: int, day: int) -> String:
	var standing := PackedInt32Array()
	var weights := PackedFloat64Array()
	var total := 0.0
	var tiles := _tiles_within(world, home[t], TownPlans.yard_far(self, t))
	var inside := _tiles_within(world, home[t], radius[t]).size()
	var ring := _wall_ring[t]
	for k in tiles.size():
		var i := tiles[k]
		if DAMAGED.has(world.structure[i]) and (k < inside or world.structure[i] in TownPlans.YARD_KINDS):
			var weight := catches(world, i) if Humans.FIRE_CATCHES.has(world.structure[i]) else 1.0
			if ring > 0 and PathFinder.distance(world, home[t], i) > ring:
				weight *= 3.0  # The suburbs burn first.
			standing.append(i)
			weights.append(weight)
			total += weight
	if standing.is_empty():
		return ""
	var pick := _roll(world, 2000003 + t, day, 70) * total
	var tile := standing[standing.size() - 1]
	for k in standing.size():
		pick -= weights[k]
		if pick < 0.0:
			tile = standing[k]
			break
	var kind := world.structure[tile]
	BuildingStyles.remember(world, tile, kind, BuildingStyles.look_of_town(world, t))
	world.structure[tile] = DAMAGED[kind]
	world.changed_tiles.append(tile)
	_count_buildings(world, t)
	return "a " + BUILDING_NAMES[kind][0]


## Where a camp is, in a few words: "by the water", "in the hills".
static func describe_place(world: WorldData, at: int) -> String:
	if world.wildlife.water_distance.size() == world.terrain.size() and world.wildlife.water_distance[at] <= 1:
		return "by the water"
	if world.terrain[at] == WorldData.Terrain.HILLS:
		return "in the hills"
	var woods := 0
	for next in world.neighbours(at):
		if Plants.IS_TREE[world.vegetation[next]] == 1:
			woods += 1
	return "at the edge of the woods" if woods >= 2 else "on the open plain"


# --- Tools ---------------------------------------------------------------------------------

## How many of a tool a town wants: enough for the workers who'd take one, a grinding stone
## for every Items.QUERN_SERVES people, and pots for its stores. None of one it can't make.
func tools_wanted(t: int, kind: int) -> int:
	if not knows(t, Items.TECHS[kind]):
		return 0
	var grown := maxi(size[t] - children[t], 0)
	var fields := _fields[t].size() if t < _fields.size() else 0
	match kind:
		Items.Kind.SPEAR:
			return ceili(men[t] * 0.4)
		Items.Kind.BOW:
			return ceili(men[t] * 0.3)
		Items.Kind.NET, Items.Kind.FISH_TRAP, Items.Kind.FISHING_ROD, Items.Kind.CANOE:
			# The best fishing tool it knows, for its fishers; and canoes to cross the water.
			if _shore[t].is_empty():
				return 0
			var wanted := ceili(grown * 0.2) if kind == best_fishing_tool(t) else 0
			if kind == Items.Kind.CANOE:
				wanted = maxi(wanted, ceili(men[t] * Humans.BOATS_PER_MAN))
			return wanted
		Items.Kind.RAFT:
			# Rafts to cross the water, until it knows canoes.
			if _shore[t].is_empty() or knows(t, Knowledge.Tech.CANOES):
				return 0
			return ceili(men[t] * Humans.BOATS_PER_MAN)
		Items.Kind.BASKET:
			return ceili(grown * 0.4)
		Items.Kind.AXE:
			return clampi(ceili(grown * 0.15), 1, 6)
		Items.Kind.QUERN:
			return ceili(size[t] / float(Items.QUERN_SERVES))
		Items.Kind.DIGGING_STICK:
			return 0 if knows(t, Knowledge.Tech.HOES) else ceili(fields * 0.3) + 1
		Items.Kind.HOE, Items.Kind.SICKLE:
			return ceili(fields * 0.3) + 1
		Items.Kind.POT:
			return mini(ceili(food[t] / Items.POT_HOLDS), size[t])
		Items.Kind.PLOUGH:
			return mini(_oxen[t], ceili(fields / float(Knowledge.PLOUGH_SOWS)))  # One for each ox.
		Items.Kind.SHIELD, Items.Kind.ARMOUR:
			return ceili(men[t] * (1.0 if at_war[t] else Humans.WAR_GEAR_SHARE))
		Items.Kind.SWORD:
			return ceili(men[t] * (1.0 if at_war[t] else Humans.SWORD_SHARE))
	return 0


## The best fishing tool a town knows how to make (Items.FISHING), or Items.NONE.
func best_fishing_tool(t: int) -> int:
	for kind in Items.FISHING:
		if knows(t, Items.TECHS[kind]):
			return kind
	return Items.NONE


## The best kind of boat a town has (Items.BOATS), or Items.NONE: a town with any boats
## ferries its people over the water when it moves camp.
func best_boat(t: int) -> int:
	for kind in Items.BOATS:
		if items[t * Items.Kind.size() + kind] > 0:
			return kind
	return Items.NONE


## How many of a town's boats are at camp, free to take.
func free_boats(t: int) -> int:
	var n := 0
	for kind in Items.BOATS:
		var k := t * Items.Kind.size() + kind
		n += maxi(items[k] - in_use[k], 0)
	return n


## Whether towns `a` and `b` are on different stretches of land (WorldData.regions), so
## that going from one to the other takes boats.
static func across_water(world: WorldData, a: int, b: int) -> bool:
	var regions := world.ensure_regions()
	return regions[world.towns.home[a]] != regions[world.towns.home[b]]


func tool_count(t: int, kind: int) -> int:
	return items[t * Items.Kind.size() + kind]


## How many of a town's tools of this kind are metal.
func metal_count(t: int, kind: int) -> int:
	return metal_items[t * Items.Kind.size() + kind]


## Lends one of a town's tools of this kind for a trip, a metal one if one is free. Returns
## what the person then holds (People.tool: the kind plus one, with Items.METAL_BIT for
## metal), or 0 if none is free.
func lend_tool(t: int, kind: int) -> int:
	var k := t * Items.Kind.size() + kind
	if in_use[k] >= items[k]:
		return 0
	in_use[k] += 1
	if metal_in_use[k] < metal_items[k]:
		metal_in_use[k] += 1
		return kind + 1 + Items.METAL_BIT
	return kind + 1


## A tool someone held (People.tool) goes back unused: they're off on something else.
func put_back(t: int, held: int) -> void:
	var k := t * Items.Kind.size() + Items.kind_of(held)
	in_use[k] = maxi(in_use[k] - 1, 0)
	if Items.is_metal(held):
		metal_in_use[k] = maxi(metal_in_use[k] - 1, 0)


## A tool comes back from a trip, unless it wore out on it (Items.WEAR; metal ones less).
func return_tool(world: WorldData, t: int, held: int, person: int, day: int) -> void:
	put_back(t, held)
	var kind := Items.kind_of(held)
	if _roll(world, person, day, 7) < Items.WEAR[kind] * (Items.METAL_WEAR if Items.is_metal(held) else 1.0):
		_wear_out(t, kind, Items.is_metal(held))


## A tool is lost with the one carrying it.
func lose_tool(t: int, held: int) -> void:
	put_back(t, held)
	_wear_out(t, Items.kind_of(held), Items.is_metal(held))


## A tool goes with someone who joins another town.
func move_tool(from: int, to: int, held: int) -> void:
	lose_tool(from, held)
	var k := to * Items.Kind.size() + Items.kind_of(held)
	items[k] += 1
	in_use[k] += 1
	if Items.is_metal(held):
		metal_items[k] += 1
		metal_in_use[k] += 1


## One of a town's tools of this kind is gone (metal, or not).
func _wear_out(t: int, kind: int, metal: bool) -> void:
	var k := t * Items.Kind.size() + kind
	items[k] = maxi(items[k] - 1, 0)
	if metal:
		metal_items[k] = maxi(metal_items[k] - 1, 0)
	metal_items[k] = mini(metal_items[k], items[k])


## Town `from`'s tools left at its camp, its bars of metal and its treasure go to town `to`,
## and what it found, it tells.
func merge_tools(from: int, to: int) -> void:
	for kind in Items.Kind.size():
		var k := from * Items.Kind.size() + kind
		var to_k := to * Items.Kind.size() + kind
		var spare := maxi(items[k] - in_use[k], 0)
		items[to_k] += spare
		metal_items[to_k] += mini(maxi(metal_items[k] - metal_in_use[k], 0), spare)
		items[k] = in_use[k]
		metal_items[k] = metal_in_use[k]
	for metal in 3:
		metals[to * 3 + metal] += metals[from * 3 + metal]
		metals[from * 3 + metal] = 0.0
	made[to] |= made[from] & TOOL_BITS
	gold[to] += gold[from]
	silver[to] += silver[from]
	gold[from] = 0.0
	silver[from] = 0.0
	found[to] |= found[from]


# --- Metals ----------------------------------------------------------------------------------

## The best metal a town works (Knowledge.metal): 0 none, 1 copper, 2 bronze, 3 iron.
func metal_grade(t: int) -> int:
	return Knowledge.metal(known[t])


## The best metal a town can make a tool of now, from the bars it has: its best, or a lesser
## one it has the bars for (without tin, bronze is copper). 0 if it has none.
func castable(t: int) -> int:
	for grade in range(metal_grade(t), 0, -1):
		if _has_bars(t, grade):
			return grade
	return 0


func _has_bars(t: int, grade: int) -> bool:
	var needs := Items.BARS[grade]
	return metals[t * 3] >= needs.x - 0.001 and metals[t * 3 + 1] >= needs.y - 0.001 \
			and metals[t * 3 + 2] >= needs.z - 0.001


func _spend_bars(t: int, grade: int) -> void:
	var needs := Items.BARS[grade]
	metals[t * 3] = maxf(metals[t * 3] - needs.x, 0.0)
	metals[t * 3 + 1] = maxf(metals[t * 3 + 1] - needs.y, 0.0)
	metals[t * 3 + 2] = maxf(metals[t * 3 + 2] - needs.z, 0.0)


## Ore a miner brought home is smelted at the town's smelter: a bar of its metal for each
## load smelted over charcoal (Humans.SMELT_CHARCOAL a load), and Humans.WOOD_SMELT of one
## for each load smelted over a wood fire (Humans.SMELT_WOOD logs a load), for want of it.
func smelt(t: int, ore: int, loads: float) -> void:
	if ore <= WorldData.Ore.NONE or loads <= 0.0:
		return
	if ore >= WorldData.Ore.GOLD:
		_work_precious(t, ore, loads)
		return
	var over_charcoal := minf(loads, charcoal[t] / Humans.SMELT_CHARCOAL)
	charcoal[t] = maxf(charcoal[t] - over_charcoal * Humans.SMELT_CHARCOAL, 0.0)
	var over_wood := loads - over_charcoal
	metals[t * 3 + ore - 1] += over_charcoal + over_wood * Humans.WOOD_SMELT
	wood[t] = maxf(wood[t] - over_wood * Humans.SMELT_WOOD, 0.0)


## A piece of metal forged: over charcoal (Humans.FORGE_CHARCOAL), or for want of it over a
## wood fire (Humans.FORGE_WOOD logs). Returns how much the cruder it comes out.
func _forge(t: int) -> float:
	if charcoal[t] >= Humans.FORGE_CHARCOAL:
		charcoal[t] -= Humans.FORGE_CHARCOAL
		return 0.0
	wood[t] = maxf(wood[t] - Humans.FORGE_WOOD, 0.0)
	return Humans.FORGE_CRUDER


## The ore a town would send miners for: the ore of a bar it lacks for the best metal it
## works, if there's some within reach; or else for a lesser metal. NONE if none.
func _ore_wanted(world: WorldData, t: int) -> int:
	for grade in range(metal_grade(t), 0, -1):
		var needs := Items.BARS[grade]
		var lacking := PackedInt32Array()
		for metal in 3:
			if metals[t * 3 + metal] < needs[metal] - 0.001:
				lacking.append(metal + 1)
		var wanted := WorldData.Ore.NONE
		for ore in lacking:
			if not _ore_near(world, t, ore):
				wanted = -1
				break
			if wanted == WorldData.Ore.NONE:
				wanted = ore
		if wanted > WorldData.Ore.NONE:
			return wanted
	return WorldData.Ore.NONE


## The ore a town that works metal lacks for its best metal (Phase 9b): one it's short of
## bars of, with none within its miners' reach. NONE if it lacks none.
func ore_lacked(world: WorldData, t: int) -> int:
	var grade := metal_grade(t)
	if grade == 0:
		return WorldData.Ore.NONE
	var needs := Items.BARS[grade]
	for metal in 3:
		if needs[metal] > 0.0 and metals[t * 3 + metal] < needs[metal] - 0.001 and not _ore_near(world, t, metal + 1):
			return metal + 1
	return WorldData.Ore.NONE


## The kinds of ore lying within Humans.MINE_RANGE of a town's camp, whether or not it works
## metal, as bits (1 << WorldData.Ore). Only the rows of the world's list in reach are looked at.
@warning_ignore("integer_division")
func ore_kinds_near(world: WorldData, t: int) -> int:
	var listed := world.ensure_ore_tiles()
	var w := world.size.x
	var row := home[t] / w
	var first := listed.bsearch(maxi(row - Humans.MINE_RANGE, 0) * w)
	var last := listed.bsearch(mini(row + Humans.MINE_RANGE + 1, world.size.y) * w)
	var kinds := 0
	for k in range(first, last):
		var i := listed[k]
		if world.ore[i] != WorldData.Ore.NONE and PathFinder.distance(world, home[t], i) <= Humans.MINE_RANGE:
			kinds |= 1 << world.ore[i]
	return kinds


## Whether a village or town is short of wood (Phase 9b): felling its standing trees for want
## of deadwood (is_felling), with fewer than Humans.WOODS_PER_PERSON tiles of woods a head
## within reach.
func short_of_wood(t: int) -> bool:
	return settled[t] > 0 and _felling[t] == 1 and _trees[t].size() < size[t] * Humans.WOODS_PER_PERSON


## Whether a town has woods to spare: Humans.WOODS_PER_PERSON tiles a head or more within reach.
func has_woods(t: int) -> bool:
	return _trees[t].size() >= maxi(size[t], 1) * Humans.WOODS_PER_PERSON


## A town's smelter (a tile), or -1.
func smelters(t: int) -> int:
	return _smelters[t]


## Whether there's ore of this kind within a town's reach.
func _ore_near(world: WorldData, t: int, ore: int) -> bool:
	for i in _ores[t]:
		if world.ore[i] == ore and world.ore_left[i] > 0:
			return true
	return false


## The nearest tile of a town's ore of this kind that nobody has been sent to, or -1.
func _free_ore(world: WorldData, t: int, ore: int, day: int) -> int:
	for i in _ores[t]:
		if world.ore[i] == ore and world.ore_left[i] > 0 and not _claimed(i, day):
			return i
	return -1


## Gold or silver ore a miner brought home is worked into bars of treasure: a load into
## Humans.PRECIOUS_YIELD of one.
func _work_precious(t: int, ore: int, loads: float) -> void:
	if ore == WorldData.Ore.GOLD:
		gold[t] += loads * Humans.PRECIOUS_YIELD
	else:
		silver[t] += loads * Humans.PRECIOUS_YIELD


## What a town's treasure is worth, in bars of silver (a bar of gold is Humans.GOLD_WORTH).
func treasure(t: int) -> float:
	return gold[t] * Humans.GOLD_WORTH + silver[t]


## Moves `share` of town `t`'s treasure to town `to`, as tribute or plunder. Returns the gold
## and silver moved.
func take_treasure(t: int, to: int, share: float) -> Vector2:
	var taken := Vector2(gold[t] * share, silver[t] * share)
	gold[t] -= taken.x
	silver[t] -= taken.y
	gold[to] += taken.x
	silver[to] += taken.y
	return taken


## "12 bars of gold and 30 of silver", or empty if it's less than a bar of each.
static func treasure_text(bars: Vector2) -> String:
	var parts := PackedStringArray()
	for metal in 2:
		var whole := floori(bars[metal])
		var name := "gold" if metal == 0 else "silver"
		if whole > 0:
			parts.append(("%d %s of %s" % [whole, "bar" if whole == 1 else "bars", name]) if parts.is_empty()
					else ("%d of %s" % [whole, name]))
	return _list(parts)


## "12 bars of gold and 30 of silver · gold found nearby", for the town panel: its treasure,
## and the gold and silver it has found and can still dig. Empty if neither.
func treasure_text_of(world: WorldData, t: int) -> String:
	var parts := PackedStringArray()
	var bars := treasure_text(Vector2(gold[t], silver[t]))
	if not bars.is_empty():
		parts.append(bars)
	var near := riches_near(world, t)
	if near != 0:
		parts.append("%s found nearby" % ("gold and silver" if near == FOUND_GOLD | FOUND_SILVER
				else ("gold" if near == FOUND_GOLD else "silver")))
	return " · ".join(parts)


## The gold and silver a town has found and can still dig, as bits of FOUND_GOLD and
## FOUND_SILVER.
func riches_near(world: WorldData, t: int) -> int:
	var bits := 0
	if found[t] & FOUND_GOLD and _ore_near(world, t, WorldData.Ore.GOLD):
		bits |= FOUND_GOLD
	if found[t] & FOUND_SILVER and _ore_near(world, t, WorldData.Ore.SILVER):
		bits |= FOUND_SILVER
	return bits


## A town that works metal may find the gold or silver within its miners' reach (_ores):
## each it hasn't found yet, with Humans.FIND_CHANCE a month. The annals tell of it.
func _prospect(world: WorldData, t: int, day: int) -> void:
	if _ores[t].is_empty():
		return
	for ore: int in [WorldData.Ore.GOLD, WorldData.Ore.SILVER]:
		var bit := FOUND_GOLD if ore == WorldData.Ore.GOLD else FOUND_SILVER
		if found[t] & bit or _roll(world, 2000003 + t, day, 300 + ore) >= Humans.FIND_CHANCE:
			continue
		for i in _ores[t]:
			if world.ore[i] == ore and world.ore_left[i] > 0:
				found[t] |= bit
				Annals.tell(world, day, Chronicle.Kind.RICHES, "%s was found in the %s near %s." % [
						WorldData.ORE_NAMES[ore].capitalize(), "hills" if world.terrain[i] == WorldData.Terrain.HILLS
						else "mountains", town_name[t]], t)
				break


## Each month a town spends a little of its treasure on gifts and offerings
## (Humans.TREASURE_SPENT a year).
func _spend_treasure(t: int) -> void:
	var kept := pow(1.0 - Humans.TREASURE_SPENT, 1.0 / WorldData.MONTHS_PER_YEAR)
	gold[t] *= kept
	silver[t] *= kept


## A tile of the gold or silver a town has found that nobody has been sent to, nearest
## first; -1 if there's none.
func _free_precious(world: WorldData, t: int, day: int) -> int:
	for i in _ores[t]:
		var ore := world.ore[i]
		if ore >= WorldData.Ore.GOLD and found[t] & (FOUND_GOLD if ore == WorldData.Ore.GOLD else FOUND_SILVER) \
				and world.ore_left[i] > 0 and not _claimed(i, day):
			return i
	return -1


## "12 bars of copper, 3 of tin", or empty.
func metals_text(t: int) -> String:
	var parts := PackedStringArray()
	for metal in 3:
		var bars := floori(metals[t * 3 + metal])
		if bars > 0:
			parts.append(("%d %s of %s" % [bars, "bar" if bars == 1 else "bars", WorldData.ORE_NAMES[metal + 1]])
					if parts.is_empty() else ("%d of %s" % [bars, WorldData.ORE_NAMES[metal + 1]]))
	return _list(parts)


## How much more food grain and beans give a town for its grinding stones: up to
## Knowledge.GRINDING_FOOD, when it has enough for everyone; and Humans.MILL_FOOD for the
## harvest of the fields its mills grind for (Humans.MILL_FIELDS each).
func grinding(t: int) -> float:
	var milled := minf(_mills[t] * Humans.MILL_FIELDS / float(maxi(_fields[t].size(), 1)), 1.0)
	var ground := minf(tool_count(t, Items.Kind.QUERN) * Items.QUERN_SERVES / float(maxi(size[t], 1)), 1.0 - milled)
	return 1.0 + (Humans.MILL_FOOD - 1.0) * milled + (Knowledge.GRINDING_FOOD - 1.0) * ground


## "6 spears, 3 nets and 9 baskets (making a hoe)", or empty.
func tools_text(t: int) -> String:
	var parts := PackedStringArray()
	var grade := Items.METALS[metal_grade(t)]
	for kind in Items.Kind.size():
		var n := tool_count(t, kind)
		if n > 0:
			var metal := metal_count(t, kind)
			var part := Items.amount(kind, n)
			var notes := PackedStringArray()
			if metal > 0:
				notes.append(grade if metal >= n else "%d of %s" % [metal, grade])
			if Arms.index_of(kind) >= 0:
				notes.append(Arms.grade(Arms.quality(self, t, kind)))
			if not notes.is_empty():
				part += " (%s)" % ", ".join(notes)
			parts.append(part)
	var text := _list(parts)
	if craft_kind[t] != NO_TOOL:
		text += ("" if text.is_empty() else " ") + "(making %s%s)" % [Items.amount(craft_kind[t], 1),
				" of " + grade if craft_metal[t] else ""]
	return text


## Adds `days` of work to the tool a town is making. Returns false once there's nothing
## more to do on it: it's made (and the next is chosen), or there's none being made.
func craft(world: WorldData, t: int, days: float, day: int) -> bool:
	var kind := craft_kind[t]
	if kind == NO_TOOL:
		return false
	craft_work[t] += days * by_lamplight(t, Humans.LIT_CRAFT)  # Working on into the evening.
	var hurried := Arms.index_of(kind) >= 0 and Arms.hurried(self, t)
	if craft_work[t] < Items.DAYS[kind] * (Arms.HURRIED if hurried else 1.0):
		return true
	var k := t * Items.Kind.size() + kind
	var metal := craft_metal[t] == 1
	var had := items[k]
	var replaces := metal and items[k] > metal_items[k] and items[k] >= tools_wanted(t, kind)
	if not replaces:
		items[k] += 1  # (A metal one made when it has all it wants replaces a stone one.)
	Arms.made(world, t, kind, metal, hurried, had, replaces, day, _forge(t) if metal else 0.0)
	var told := false
	if metal:
		metal_items[k] += 1
		var grade := metal_grade(t)
		if made[t] & FIRST_METAL[grade] == 0:
			made[t] |= FIRST_METAL[grade]
			world.chronicle.add(day, Chronicle.Kind.MADE, "%s of the %s made their first %s %s." % [town_name[t],
					world.cultures.people_name(culture[t]), Items.METALS[grade], Items.NAMES[kind]], t)
			told = true
	craft_kind[t] = NO_TOOL
	craft_work[t] = 0.0
	craft_metal[t] = 0
	if made[t] & (1 << kind) == 0:
		made[t] |= 1 << kind
		if not told:
			world.chronicle.add(day, Chronicle.Kind.MADE, "%s of the %s made their first %s." % [town_name[t],
					world.cultures.people_name(culture[t]), Items.NAMES[kind]], t)
	_choose_tool(t)
	return false


## Picks the next tool to make: the one the town is shortest of, of those it has the
## materials for (it sets them aside now). None if it has all it wants. A town that works a
## metal wants its tools that can be metal (Items.CAN_BE_METAL) all of metal: it makes them
## so while it has the bars, makes up a shortage in stone meanwhile, and once it has all it
## wants replaces stone ones with metal (Humans.UPGRADE_PRIORITY). Notes the tool it is
## shortest of, materials or not, and whether in metal, for _tool_short_of.
func _choose_tool(t: int) -> void:
	if craft_kind[t] != NO_TOOL:
		return
	var grade := metal_grade(t)
	var cast := castable(t)
	var best := -1
	var best_short := 0.0
	var best_metal := false
	var shortest := NO_TOOL
	var shortest_short := 0.0
	var shortest_metal := false
	for kind in Items.Kind.size():
		var wanted := tools_wanted(t, kind)
		if wanted <= 0:
			continue
		var k := t * Items.Kind.size() + kind
		if grade > 0 and Items.can_be_metal(kind):
			var metal_short := (1.0 - metal_items[k] / float(wanted)) * (1.0 if items[k] < wanted else Humans.UPGRADE_PRIORITY)
			if metal_short > shortest_short:
				shortest_short = metal_short
				shortest = kind
				shortest_metal = true
			if metal_short > best_short and cast > 0 and _has_tool_materials(t, kind, true):
				best_short = metal_short
				best = kind
				best_metal = true
		if Items.ALWAYS_METAL & (1 << kind) != 0:
			continue  # Swords are only ever metal.
		var short := 1.0 - items[k] / float(wanted)
		if short > shortest_short:
			shortest_short = short
			shortest = kind
			shortest_metal = false
		if short > best_short and _has_tool_materials(t, kind, false):
			best_short = short
			best = kind
			best_metal = false
	_shortest[t] = shortest
	_short_metal[t] = 1 if shortest_metal else 0
	if best < 0:
		return
	var needs := _tool_needs(t, best, best_metal)
	wood[t] -= needs.x
	stone[t] -= needs.y
	clay[t] -= needs.z
	if best_metal:
		_spend_bars(t, cast)
	craft_kind[t] = best
	craft_work[t] = 0.0
	craft_metal[t] = 1 if best_metal else 0


## What the tool the town is shortest of lacks, as a Job to fetch it (WOOD, STONE or CLAY),
## or ore for its bars (MINE, setting _mine_for), or Job.NONE.
func _tool_short_of(world: WorldData, t: int) -> int:
	var best := _shortest[t]
	if craft_kind[t] != NO_TOOL or best == NO_TOOL:
		return Job.NONE
	var metal := _short_metal[t] == 1
	var needs := _tool_needs(t, best, metal)
	if wood[t] < needs.x:
		return Job.WOOD
	if stone[t] < needs.y:
		return Job.STONE
	if clay[t] < needs.z:
		return Job.CLAY
	if metal and castable(t) == 0 and _smelters[t] >= 0:
		var ore := _ore_wanted(world, t)
		if ore > WorldData.Ore.NONE:
			_mine_for[t] = ore
			return Job.MINE
	return Job.NONE


## The wood, stone and clay a tool takes a town (a `metal` one takes bars instead of
## stone): whatever it can't find near its camp, it makes do without.
func _tool_needs(t: int, kind: int, metal := false) -> Vector3:
	return Vector3(Items.WOOD[kind], Items.STONE[kind] if not _stones[t].is_empty() and not metal else 0.0,
			Items.CLAY[kind] if not _clays[t].is_empty() else 0.0)


func _has_tool_materials(t: int, kind: int, metal := false) -> bool:
	var needs := _tool_needs(t, kind, metal)
	return wood[t] >= needs.x and stone[t] >= needs.y and clay[t] >= needs.z and (not metal or castable(t) > 0)


## Grinding stones and pots wear out slowly at camp (Items.WEAR, a month).
func _wear_camp_tools(world: WorldData, t: int, day: int) -> void:
	for kind: int in [Items.Kind.QUERN, Items.Kind.POT]:
		var k := t * Items.Kind.size() + kind
		var spare := items[k] - in_use[k]
		var worn := int(spare * Items.WEAR[kind] + _roll(world, 2000003 + t, day, 60 + kind))
		items[k] -= clampi(worn, 0, spare)


# --- Farming and water ------------------------------------------------------------------------

## How many fields a town wants: plots, one for every Humans.PEOPLE_PER_PLOT people (or
## PEOPLE_PER_PLOUGHED_PLOT once it has ploughs), for a homestead or village that knows them;
## otherwise gardens for a band that knows those.
func fields_wanted(t: int) -> int:
	if knows(t, Knowledge.Tech.FIELDS) and settled[t]:
		return ceili(size[t] / (Humans.PEOPLE_PER_PLOUGHED_PLOT if tool_count(t, Items.Kind.PLOUGH) > 0
				else Humans.PEOPLE_PER_PLOT))
	if knows(t, Knowledge.Tech.GARDENS):
		return clampi(ceili(size[t] / float(Humans.PEOPLE_PER_GARDEN)), 1, Humans.MOST_GARDENS)
	return 0


## Whether a town lays out plots rather than gardens.
func makes_plots(t: int) -> bool:
	return knows(t, Knowledge.Tech.FIELDS) and settled[t] > 0


## A field for one of a town's people to work, or -1: a ripe crop to reap, the nearest to the
## tile they set out from (`at`, their home) first; or in sowing time, while fewer of its
## fields are sown than it wants, a fallow field to sow (with plots, only one whose soil has
## rested), or new ground for another field, next to the others if it can.
func _farm_work(world: WorldData, t: int, day: int, at: int) -> int:
	var fields: PackedInt32Array = _fields[t]
	var best := -1
	var best_dist := 1 << 30
	for f in fields:
		if world.food[f] >= WorldSimulation.TRACE and Plants.IS_FOOD[world.vegetation[f]] == 1 and not _claimed(f, day):
			var d := PathFinder.distance(world, at, f)
			if d < best_dist:
				best_dist = d
				best = f
	if best >= 0:
		return best
	if world.month() >= Humans.SOWING_MONTHS:
		return -1
	if _growing(world, t) >= fields_wanted(t):
		return -1
	var plots := makes_plots(t)
	best = -1
	best_dist = 1 << 30
	for f in fields:
		if world.vegetation[f] == WorldData.Vegetation.NONE and not _claimed(f, day) \
				and (not plots or world.fertility[f] >= Humans.FALLOW_FERTILITY):
			var d := PathFinder.distance(world, at, f)
			if d < best_dist:
				best_dist = d
				best = f
	if best >= 0:
		return best
	if not wants_new_fields(t):
		return -1  # Enough fields, some of them resting.
	var reach := field_far(t) if plots else field_near(t) + 1
	var first := -1
	var first_dist := 1 << 30
	var beside := -1
	var beside_dist := 1 << 30
	for site in _field_sites[t]:
		if _claimed(site, day) or not sowable(world, site) or PathFinder.distance(world, home[t], site) > reach:
			continue
		var d := PathFinder.distance(world, at, site)
		if d < first_dist:
			first_dist = d
			first = site
		for next in _around(world, site):
			if world.terrain[next] == WorldData.Terrain.FARMLAND:
				if d < beside_dist:
					beside_dist = d
					beside = site
				break
	return beside if beside >= 0 else first


## How many more of its fields a town wants sown this year (at least one: the field a sower
## was sent to). A sower with a plough, a hoe or a digging stick sows no more than this.
func fields_to_sow(world: WorldData, t: int) -> int:
	return maxi(fields_wanted(t) - _growing(world, t), 1)


## Whether a town wants new ground broken for more fields: it keeps a third more plots than
## it sows, to rest in turn.
@warning_ignore("integer_division")
func wants_new_fields(t: int) -> bool:
	var wanted := fields_wanted(t)
	return _fields[t].size() < wanted + (wanted / 3 if makes_plots(t) else 0)


## How many of a town's fields have a crop growing.
func _growing(world: WorldData, t: int) -> int:
	var growing := 0
	for f in _fields[t]:
		if world.vegetation[f] != WorldData.Vegetation.NONE:
			growing += 1
	return growing


## Sows a field of a town's, or new ground, with the crop that should follow what grew there
## last: beans after wheat, vegetables after beans, wheat after vegetables. A band's fields
## are gardens; a town that lays out plots turns its gardens into plots as it sows them.
## Returns whether it sowed.
func sow(world: WorldData, t: int, tile: int) -> bool:
	var fallow := world.terrain[tile] == WorldData.Terrain.FARMLAND and world.vegetation[tile] == WorldData.Vegetation.NONE
	if not fallow and not sowable(world, tile):
		return false
	if not WorldSimulation.sow_crop(world, world.cell_of(tile), _crop_after(world, tile)):
		return false
	var plots := makes_plots(t)
	world.structure[tile] = WorldData.Structure.NONE if plots else WorldData.Structure.GARDEN
	var fields: PackedInt32Array = _fields[t]
	if not fields.has(tile):
		fields.append(tile)
		_fields[t] = fields
	var first := FIRST_PLOTS if plots else FIRST_GARDEN
	if made[t] & first == 0:
		made[t] |= first
		world.chronicle.add(world.day, Chronicle.Kind.FARMED, "%s of the %s %s." % [town_name[t],
				world.cultures.people_name(culture[t]), "laid out their first plots" if plots
				else "sowed their first garden, from the seed of wild plants"], t)
	return true


## Whether tile `i` is a field with a ripe crop still in it, for reaping (People._farm).
static func has_ripe_crop(world: WorldData, i: int) -> bool:
	return world.terrain[i] == WorldData.Terrain.FARMLAND and Plants.IS_FOOD[world.vegetation[i]] == 1 \
			and world.food[i] >= WorldSimulation.TRACE


## The barn of town `t` (one among its yards, as last counted: _barn_at) nearest tile
## `from`, if it's nearer than the town's fire and its reapers can get to it (reachable):
## where one laden there takes the harvest (People._carry_harvest). -1 if there's none.
func barn_near(world: WorldData, t: int, from: int) -> int:
	var barns := _barn_at[t]
	var fire_far := PathFinder.distance(world, from, home[t])
	var passed := PackedInt32Array()  # Nearer ones they can't get to.
	for attempt in barns.size():
		var best := -1
		var nearest := fire_far
		for b in barns:
			if world.structure[b] == WorldData.Structure.BARN and not passed.has(b):
				var distance := PathFinder.distance(world, from, b)
				if distance < nearest:
					nearest = distance
					best = b
		if best < 0 or reachable(world, t, best):
			return best
		passed.append(best)
	return -1


## The nearest field of town `t` (farmland between field_near and field_far of its fire,
## as _fields) to tile `from` with a ripe crop still in it (has_ripe_crop), no more than
## `reach` tiles off, or -1: where a reaper goes back to from a barn (People._store).
func ripe_field_near(world: WorldData, t: int, from: int, reach: int) -> int:
	var fire := home[t]
	var near := field_near(t)
	var far := field_far(t)
	for f in _tiles_within(world, from, reach):  # Nearest first.
		if has_ripe_crop(world, f):
			var steps := PathFinder.distance(world, f, fire)
			if steps >= near and steps <= far:
				return f
	return -1


## The crop that follows what grew on a tile last, or for new ground what grows wild there
## (else wheat, beans or vegetables, by the tile).
static func _crop_after(world: WorldData, tile: int) -> int:
	match world.last_crop[tile]:
		WorldData.Vegetation.WHEAT:
			return WorldData.Vegetation.BEANS
		WorldData.Vegetation.BEANS:
			return WorldData.Vegetation.VEGETABLES
		WorldData.Vegetation.VEGETABLES:
			return WorldData.Vegetation.WHEAT
	var wild := world.vegetation[tile]
	if wild in Plants.CROPS:
		return wild
	return Plants.CROPS[tile % Plants.CROPS.size()]


## Whether new ground can be sown: open land with soil, nothing built on it, and no trees or
## berry bushes (wild grain, beans and vegetables give way to the crop).
static func sowable(world: WorldData, i: int) -> bool:
	var ground := world.terrain[i]
	if ground != WorldData.Terrain.GRASS and ground != WorldData.Terrain.HILLS and ground != WorldData.Terrain.DIRT:
		return false
	if world.weather.is_flooded(i):
		return false
	var plants := world.vegetation[i]
	return world.structure[i] == WorldData.Structure.NONE and Plants.IS_TREE[plants] == 0 \
			and plants != WorldData.Vegetation.BERRIES


## Whether a field has a ditch beside it to water it.
static func irrigated(world: WorldData, i: int) -> bool:
	for k in range(i * 6, i * 6 + 6):
		var next := world.neighbour_table[k]
		if next >= 0 and world.structure[next] == WorldData.Structure.DITCH:
			return true
	return false


## Where a town's next ditch goes: open ground beside water or another ditch, and beside one
## of its fields that has no ditch yet, nearest the fire first. -1 if there's nowhere.
func _ditch_spot(world: WorldData, t: int) -> int:
	for site in _field_sites[t]:
		if not sowable(world, site):
			continue
		var watered := false
		var dry_field := false
		for next in _around(world, site):
			var ground := world.terrain[next]
			if ground == WorldData.Terrain.SHALLOW_WATER or ground == WorldData.Terrain.DEEP_WATER \
					or world.structure[next] == WorldData.Structure.DITCH:
				watered = true
			elif ground == WorldData.Terrain.FARMLAND and not irrigated(world, next):
				dry_field = true
		if watered and dry_field:
			return site
	return -1


## "3 gardens and 8 plots (2 watered by ditches)", or empty.
func fields_text(world: WorldData, t: int) -> String:
	var gardens := 0
	var plots := 0
	var watered := 0
	for f in _fields[t]:
		if world.structure[f] == WorldData.Structure.GARDEN:
			gardens += 1
		else:
			plots += 1
		if irrigated(world, f):
			watered += 1
	var parts := PackedStringArray()
	if gardens > 0:
		parts.append("a garden" if gardens == 1 else "%d gardens" % gardens)
	if plots > 0:
		parts.append("a plot" if plots == 1 else "%d plots" % plots)
	var text := _list(parts)
	if watered > 0:
		text += " (%d watered by ditches)" % watered
	return text


## Whether a town has water at its camp: within Humans.WATER_RANGE tiles of it, or a well,
## or (knowing wells) water within WELL_RANGE to fetch while it digs one.
func has_water(world: WorldData, t: int) -> bool:
	var distance := world.wildlife.water_distance[home[t]]
	return distance <= Humans.WATER_RANGE or _wells[t] > 0 \
			or (knows(t, Knowledge.Tech.WELLS) and distance <= Humans.WELL_RANGE)


## Whether a town's water has shrunk back in a strong drought: more than
## Weather.SHRUNK_WATER tiles away, with no well. Its people fetch it from further, and it
## looks for a camp nearer water.
func water_short(world: WorldData, t: int) -> bool:
	var distance := world.wildlife.water_distance[home[t]]
	return distance > water_range(world, home[t]) and distance <= Humans.WATER_RANGE and _wells[t] == 0


## How near water a camp needs to be at a tile, without a well: nearer in the summer and
## autumn of a strong drought, when streams and ponds shrink back.
static func water_range(world: WorldData, at: int) -> int:
	var month := world.month()
	if month >= Weather.DRY_MONTHS[0] and month <= Weather.DRY_MONTHS[1] and world.weather.dry_at(world, at) >= Weather.STRONG:
		return Weather.SHRUNK_WATER
	return Humans.WATER_RANGE


## How far from water a town can camp: further once it can dig wells.
func _water_reach(t: int) -> int:
	return Humans.WELL_RANGE if knows(t, Knowledge.Tech.WELLS) else Humans.WATER_RANGE


# --- Herds -----------------------------------------------------------------------------------

## Where a town's herds make their home: its pen, or its fire until it has one.
func herd_home(t: int) -> int:
	return _pens[t] if _pens[t] >= 0 else home[t]


## How many tame animals a town had at its last count.
func livestock(t: int) -> int:
	return _livestock[t]


## A town's grown horses, its riders' mounts (see Diplomacy).
func horses(t: int) -> int:
	return _horses[t]


## Whether a town has an ox (a grown bull) not already pulling a plough.
func has_free_ox(t: int) -> bool:
	return _oxen[t] > in_use[t * Items.Kind.size() + Items.Kind.PLOUGH]


## The kind of animal a town is out to catch (a Species.Kind, or Species.NONE), and whether
## it wants a male (1), a female (0) or either (2).
func taming(t: int) -> int:
	return _taming[t]


func taming_sex(t: int) -> int:
	return _taming_sex[t]


## One of a town's people has caught wild animal `i`: it joins the town's herd, and the town
## wants one fewer.
func tamed(world: WorldData, t: int, i: int, day: int) -> void:
	var wildlife := world.wildlife
	var kind := wildlife.species[i]
	var what: String = Species.YOUNG_NAMES[kind] if wildlife.is_young(i, day) \
			else (Species.MALE_NAMES[kind] if wildlife.male[i] else Species.FEMALE_NAMES[kind])
	var sex := wildlife.male[i]
	wildlife.tame(i, t, herd_home(t))
	_livestock[t] += 1
	if _taming[t] == kind:
		if _taming_sex[t] == 2:
			_taming_sex[t] = 1 - sex  # Now the other.
		elif _taming_sex[t] == sex:
			_taming[t] = Species.NONE  # A breeding pair.
	_first_herd(world, t, kind, day, "%s of the %s caught a wild %s, and began to %s." % [town_name[t],
			world.cultures.people_name(culture[t]), what, KEEPING_TEXT[kind]])


## A town's tame animals.
func herd_animals(world: WorldData, t: int) -> Array:
	var found := []
	var wildlife := world.wildlife
	for i in wildlife.tame_animals():
		if wildlife.owner_of(i) == t:
			found.append(i)
	return found


## "8 hens, 5 cattle and 2 horses (kept in a pen)", or empty: a town's tame animals.
func herds_text(world: WorldData, t: int) -> String:
	var wildlife := world.wildlife
	var counts := [0, 0, 0, 0, 0, 0]
	for i in wildlife.tame_animals():
		if wildlife.owner_of(i) == t:
			counts[wildlife.species[i]] += 1
	var parts := PackedStringArray()
	for kind: int in Humans.KEPT_KINDS:
		if counts[kind] > 0:
			parts.append(animals_text(kind, counts[kind]))
	if parts.is_empty():
		return ""
	return _list(parts) + (" (kept in a pen)" if _pens[t] >= 0 else "")


## "a cow" or "3 cattle".
static func animals_text(kind: int, n: int) -> String:
	return "a " + Species.NAMES[kind] if n == 1 else "%d %s" % [n, Species.PLURALS[kind]]


## Raiders from town `to` who beat town `from` drive off up to Humans.DRIVEN_OFF of its
## cattle and horses, which join `to`'s herds. Returns what they took ("3 cattle and a
## horse"), or empty.
func drive_off(world: WorldData, from: int, to: int) -> String:
	var wildlife := world.wildlife
	var taken := [0, 0, 0, 0, 0, 0]
	var n := 0
	for i in wildlife.tame_animals().duplicate():
		var kind := wildlife.species[i]
		if n < Humans.DRIVEN_OFF and wildlife.owner_of(i) == from \
				and (kind == Species.Kind.COW or kind == Species.Kind.HORSE):
			wildlife.tame(i, to, herd_home(to))
			taken[kind] += 1
			n += 1
	if n == 0:
		return ""
	_livestock[from] -= n
	_livestock[to] += n
	var parts := PackedStringArray()
	for kind: int in [Species.Kind.COW, Species.Kind.HORSE]:
		if taken[kind] > 0:
			parts.append(animals_text(kind, taken[kind]))
	return _list(parts)


## Town `from`'s tame animals become town `to`'s, as when it joins it or is taken in.
func hand_over_herds(world: WorldData, from: int, to: int) -> void:
	var wildlife := world.wildlife
	for i in wildlife.tame_animals().duplicate():
		if wildlife.owner_of(i) == from:
			wildlife.tame(i, to, herd_home(to))
			_livestock[to] += 1
	_livestock[from] = 0


## A town that splits sends `share` of each of its herds with the new town `to`: a male and
## a female first, where it has two of each, and never its last male or female.
func _share_herds(world: WorldData, from: int, to: int, share: float) -> void:
	var wildlife := world.wildlife
	var herds := [[[], []], [[], []], [[], []], [[], []], [[], []], [[], []]]  # Females and males of each kind.
	for i in wildlife.tame_animals():
		if wildlife.owner_of(i) == from:
			herds[wildlife.species[i]][wildlife.male[i]].append(i)
	for kind: int in Humans.KEPT_KINDS:
		var sexes: Array = herds[kind]
		var giving := int((sexes[0].size() + sexes[1].size()) * share)
		var given := 0
		for sex in [1, 0]:
			if given < giving and sexes[sex].size() >= 2:
				wildlife.tame(sexes[sex].pop_back(), to, herd_home(to))
				given += 1
		# Then of whichever it has more.
		while given < giving:
			var sex := 0 if sexes[0].size() >= sexes[1].size() else 1
			if sexes[sex].size() < 2:
				break
			wildlife.tame(sexes[sex].pop_back(), to, herd_home(to))
			given += 1
		_livestock[from] -= given
		_livestock[to] += given


## A town looks after its tame animals (`animals`, its own), once a month: it takes the eggs
## and milk they give (Humans.MONTHLY_PRODUCE from each grown female), slaughters those beyond
## what it wants for their meat (see _cull), and sees that its herds make their home at its pen
## (or its fire). Looking after them teaches it as taming trips do, a lesson for each. Of a kind it knows how to keep but has no breeding pair of, it asks kin for
## what it lacks (see _herd_from_kin), or else sends people out to catch some (see find_work).
## It counts its animals, its oxen and its horses as it goes. With `tend` false it only
## counts.
func _tend_herds(world: WorldData, t: int, day: int, animals: Array, tend := true) -> void:
	var wildlife := world.wildlife
	var herds := [[], [], [], [], [], []]  # Its animals of each Species.Kind.
	for i: int in animals:
		if wildlife.species[i] != Species.NONE and wildlife.owner_of(i) == t:
			herds[wildlife.species[i]].append(i)
	_livestock[t] = 0
	_oxen[t] = 0
	_horses[t] = 0
	_taming[t] = Species.NONE
	var pen := herd_home(t)
	for kind: int in Humans.KEPT_KINDS:
		var keeps := knows(t, Humans.KEEPING[kind])
		var herd: Array = herds[kind]
		if tend and not herd.is_empty():
			herd = _cull(world, t, kind, herd, keeps, day)
		var sexes := [0, 0]
		for i: int in herd:
			sexes[wildlife.male[i]] += 1
			if tend:
				wildlife.herd_home[wildlife.herd[i]] = pen
			if not keeps or wildlife.is_young(i, day):
				continue
			if not wildlife.male[i] and tend:
				food[t] += Humans.MONTHLY_PRODUCE[kind] * barn_produce(t)
			if kind == Species.Kind.COW and wildlife.male[i]:
				_oxen[t] += 1
			elif kind == Species.Kind.HORSE:
				_horses[t] += 1
		_livestock[t] += herd.size()
		if tend and keeps and not herd.is_empty():
			# Looking after them teaches what taming does: a lesson for each.
			learn_by_doing(world, t, Job.TAME, day, herd.size())
		if not keeps or (sexes[0] > 0 and sexes[1] > 0):
			continue
		if tend and _herd_from_kin(world, t, kind, sexes[1] == 0, sexes[0] == 0, day):
			continue
		if _taming[t] == Species.NONE:
			_taming[t] = kind
			_taming_sex[t] = 2 if sexes[0] == sexes[1] else (1 if sexes[1] == 0 else 0)


## Slaughters those of a town's `herd` (its animals of one kind) beyond what it wants, for
## their meat: a group's worth at most (Species.GROUP_MAX), Humans.KEPT_PER_HEAD of its people,
## and a pair at least; none of a kind it doesn't know how to keep (`keeps`). The old go
## first, then the young males (but one, raised to replace an old male), the grown males
## beyond the two it keeps to breed (one to spare for kin or trade) and, of cattle, those
## to pull its ploughs, then the young females, and the grown females last. Returns those
## left.
func _cull(world: WorldData, t: int, kind: int, herd: Array, keeps: bool, day: int) -> Array:
	var wanted := 0
	if keeps:
		wanted = maxi(mini(ceili(Humans.KEPT_PER_HEAD[kind] * size[t]), Species.GROUP_MAX[kind]), 2)
	if herd.size() <= wanted:
		return herd
	var wildlife := world.wildlife
	var males := Humans.BREEDING_MALES
	if kind == Species.Kind.COW and knows(t, Knowledge.Tech.PLOUGH):
		males += ceili(_fields[t].size() / float(Knowledge.PLOUGH_SOWS))
	var old := []
	var young_males := []
	var young_females := []
	var grown_males := []
	var grown_females := []
	var old_age := Species.LIFESPAN_YEARS[kind] * WorldData.DAYS_PER_YEAR * 0.8
	for i: int in herd:
		if day - wildlife.born[i] > old_age:
			old.append(i)
		elif wildlife.is_young(i, day):
			(young_males if wildlife.male[i] else young_females).append(i)
		else:
			(grown_males if wildlife.male[i] else grown_females).append(i)
	var order: Array = old + young_males.slice(1) + grown_males.slice(males) + young_females \
			+ young_males.slice(0, 1) + grown_females + grown_males.slice(0, males)
	var culled := herd.size() - wanted
	for k in culled:
		var i: int = order[k]
		var meat := Humans.MEAT_DAYS[kind] * (0.5 if wildlife.is_young(i, day) else 1.0)
		food[t] += meat
		if knows(t, Knowledge.Tech.CANDLES) and tallow[t] < light_wanted(t):
			tallow[t] += meat * Humans.HERD_TALLOW
		wildlife.slaughter(i)
	return order.slice(culled)


## A town that keeps a kind of animal but has no male (`needs_male`) or no female
## (`needs_female`) of it gets one of each it lacks from the best-stocked town within
## Humans.SHARING_RANGE that has two to spare: kin give them, and towns of other peoples
## that bear it no grudge (Humans.TRADES_WITH) trade them for their worth in food, if it
## has the food. Returns whether it got any.
func _herd_from_kin(world: WorldData, t: int, kind: int, needs_male: bool, needs_female: bool, day: int) -> bool:
	var wildlife := world.wildlife
	var stock := {}  # Town: its females and males of the kind.
	for i in wildlife.tame_animals():
		var o := wildlife.owner_of(i)
		if wildlife.species[i] != kind or o == t:
			continue
		if not stock.has(o):
			stock[o] = [[], []]
		stock[o][wildlife.male[i]].append(i)
	var wanted := (1 if needs_male else 0) + (1 if needs_female else 0)
	var price := Humans.MEAT_DAYS[kind] * wanted
	var giver := -1
	var most := 0
	for o: int in stock:
		var sexes: Array = stock[o]
		var spares: bool = (needs_male and sexes[1].size() >= 2) or (needs_female and sexes[0].size() >= 2)
		var n: int = sexes[0].size() + sexes[1].size()
		if not spares or n <= most or PathFinder.distance(world, home[t], home[o]) > Humans.SHARING_RANGE:
			continue
		if culture[o] == culture[t] or (food[t] >= price and world.relations.affinity(world, o, t, day) >= Humans.TRADES_WITH):
			most = n
			giver = o
	if giver < 0:
		return false
	var gifts := PackedStringArray()
	for sex in [1, 0]:
		var theirs: Array = stock[giver][sex]
		if (needs_male if sex == 1 else needs_female) and theirs.size() >= 2:
			var youngest: int = theirs[0]
			for i: int in theirs:
				if wildlife.born[i] > wildlife.born[youngest]:
					youngest = i
			gifts.append("a " + (Species.MALE_NAMES[kind] if sex == 1 else Species.FEMALE_NAMES[kind]))
			wildlife.tame(youngest, t, herd_home(t))
			_livestock[t] += 1
			_livestock[giver] -= 1
	var how := "with %s from %s" % [_list(gifts), town_name[giver]]
	if culture[giver] != culture[t]:
		var paid := minf(Humans.MEAT_DAYS[kind] * gifts.size(), food[t])
		food[t] -= paid
		food[giver] += paid
		how = "trading %d days of food for %s from %s" % [roundi(paid), _list(gifts), town_name[giver]]
	_first_herd(world, t, kind, day, "%s of the %s began to %s, %s." % [town_name[t],
			world.cultures.people_name(culture[t]), KEEPING_TEXT[kind], how])
	return true


## The chronicle tells of the first animals of a kind a town keeps.
func _first_herd(world: WorldData, t: int, kind: int, day: int, text: String) -> void:
	var bit := FIRST_TAMED << kind
	if made[t] & bit == 0:
		made[t] |= bit
		world.chronicle.add(day, Chronicle.Kind.TAMED, text, t)


## The tame animals of the towns whose month begins today (town: its animals), from one look
## at all of them.
func _herds_due(world: WorldData, day: int) -> Dictionary:
	var due := {}
	var wildlife := world.wildlife
	if wildlife.herd_owner.is_empty():
		return due
	var today := day % WorldData.DAYS_PER_MONTH
	for i in wildlife.tame_animals():
		var t := wildlife.owner_of(i)
		if t % WorldData.DAYS_PER_MONTH == today:
			if not due.has(t):
				due[t] = []
			due[t].append(i)
	return due


## The nearest wild group of this kind within Humans.TAME_SEARCH of `at`, or -1.
func _wild_group_near(world: WorldData, at: int, kind: int) -> int:
	var wildlife := world.wildlife
	var best := -1
	var nearest := Humans.TAME_SEARCH + 1
	for group in wildlife.groups_near(world, at, Humans.TAME_SEARCH):
		if wildlife.herd_species[group] != kind:
			continue
		var there := wildlife.group_position(group)
		if there >= 0 and PathFinder.distance(world, at, there) < nearest:
			nearest = PathFinder.distance(world, at, there)
			best = group
	return best


# --- Each month -----------------------------------------------------------------------------

## A town's month (see the class description). `animals` are its tame animals, if they've
## been looked up already.
func _monthly(world: WorldData, t: int, day: int, animals: Variant = null) -> void:
	if size[t] <= 0:
		_end(world, t, day, true)
		return
	_clear_lanes(world, t)  # (A lane that's grown out into the fields, past a mill.)
	_count_buildings(world, t)
	_pitch_camp(world, t)
	_meet_neighbours(world, t, day)
	_learn_from_neighbours(world, t, day)
	if world.month() == 0:
		_forget(world, t, day)
		_weigh_hub(world, t, day)
	Diplomacy.monthly(world, t, day)
	if culture[t] < 0:
		return  # Taken in by another town.
	Realms.monthly(world, t, day)
	at_war[t] = 0 if world.relations.enemies(t).is_empty() else 1
	learn_by_doing(world, t, Job.NONE, day, size[t] / Humans.PEOPLE_PER_LESSON  # Living together,
			* by_lamplight(t, Humans.LIT_LEARNING))  # and talking on into the evening.
	if culture[t] < 0:
		return
	Diseases.monthly(world, t, day)
	_house_fire(world, t, day)
	_famine(world, t, day)
	Unrest.monthly(world, t, day)
	if culture[t] < 0:
		return
	Leaders.monthly(world, t, day)
	Faiths.monthly(world, t, day)
	Faiths.festival(world, t, day)
	_tend_herds(world, t, day, animals if animals is Array else herd_animals(world, t))
	_wear_camp_tools(world, t, day)
	_spend_treasure(t)
	Artisans.monthly(world, t)
	Arms.monthly(world, t)
	_choose_tool(t)
	if settled[t] == 1 and _fields[t].size() >= Humans.VILLAGE_FIELDS:
		settled[t] = 2
		world.chronicle.add(day, Chronicle.Kind.VILLAGE, "%s of the %s became a village, with %d fields." % [
				town_name[t], world.cultures.people_name(culture[t]), _fields[t].size()], t)
	if settled[t]:
		TownPlans.grow(world, t, day)
		_plan_building(world, t, day)
		Roads.monthly(world, t, day)
	elif can_settle(t) and size[t] >= Humans.BAND_MIN and _food_around(world, home[t], day) >= Humans.SETTLE_FOOD * size[t] \
			and _wood_around(world, t) >= Humans.SETTLE_WOOD * size[t]:
		settled[t] = 1
		world.chronicle.add(day, Chronicle.Kind.SETTLED, "%s of the %s settled down %s, and began to build huts." % [
				town_name[t], world.cultures.people_name(culture[t]), describe_place(world, home[t])], t)
	var hungry := ration[t] < 0.85 or food[t] < 5.0 * size[t]
	if besieged[t]:
		_find_places(world, t)
		return  # Shut in: it can only hold out.
	if hungry:
		_ask_kin(world, t, day)
	# A hungry band may split in a quarrel: the less it accepts its rule, the likelier.
	if size[t] > TownPlans.split_size(world, t) \
			or (hungry and size[t] >= Humans.HUNGRY_SPLIT and _roll(world, 2000003 + t, day, 9) >= legitimacy[t] / 100.0):
		_split(world, t, day)
	elif size[t] < Humans.DWINDLED:
		_join_kin(world, t, day)
	else:
		_consider_moving(world, t, day)
	if culture[t] >= 0:
		_find_places(world, t)
		_prospect(world, t, day)


## Gets to know the bands within CONTACT_RANGE, and grows wary of those whose camps are near
## enough to compete for the same land.
func _meet_neighbours(world: WorldData, t: int, day: int) -> void:
	for o in culture.size():
		if o == t or culture[o] < 0:
			continue
		var distance := PathFinder.distance(world, home[t], home[o])
		if distance > Humans.CONTACT_RANGE:
			continue
		if world.relations.meet(t, o, day) and culture[o] != culture[t]:
			world.chronicle.add(day, Chronicle.Kind.CONTACT, "%s of the %s met %s of the %s." % [town_name[t],
					world.cultures.people_name(culture[t]), town_name[o], world.cultures.people_name(culture[o])], t)
		if distance <= Humans.RIVAL_RANGE:
			world.relations.adjust(t, o, Relations.Reason.RIVALS, Relations.RIVALRY, Relations.MOST_RIVALRY, 0.0, day)


## Moves camp if the land around has been eaten bare, or the band is going hungry, and there
## is better land within MOVE_RANGE.
func _consider_moving(world: WorldData, t: int, day: int) -> void:
	# A band whose water shrank back in a drought looks for a camp nearer water; a homestead
	# or village fetches it from further until the rains come back.
	var thirsty := not has_water(world, t) or (water_short(world, t) and not settled[t])
	if settled[t] and ration[t] >= Humans.ABANDON_RATION and not thirsty:
		return  # A homestead or village stays put unless it's starving, or has no water.
	var here := _food_around(world, home[t], day)
	var hungry := ration[t] < 0.85 or food[t] < 5.0 * size[t]
	if not hungry and not thirsty and here >= 60.0 * size[t]:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([world.world_seed, "camp", t, day])
	var site := _find_site(world, rng, home[t], 5, Humans.MOVE_RANGE, _camps(t), Humans.CAMP_SPACING, day,
			_water_reach(t), best_boat(t) != Items.NONE)
	if site < 0:
		return
	var there := _food_around(world, site, day)
	if thirsty or there > here * Humans.MOVE_GAIN or (hungry and there > here * 1.1):
		if settled[t]:
			settled[t] = 0
			hub[t] = 0
			world.chronicle.add(day, Chronicle.Kind.MOVED, "Starving, %s of the %s left their homestead." % [
					town_name[t], world.cultures.people_name(culture[t])], t)
		var regions := world.ensure_regions()
		var crossing := regions[site] != regions[home[t]]
		_strike_camp(world, t)
		home[t] = site
		_pitch_camp(world, t)
		world.people.send_to_camp(world, t)
		world.wildlife.move_herds(t, site)  # The herds are driven along.
		if hungry:
			world.chronicle.add(day, Chronicle.Kind.MOVED, "Hunger drove %s of the %s %sto new ground %s." % [
					town_name[t], world.cultures.people_name(culture[t]), "across the water " if crossing else "",
					describe_place(world, site)], t)
		elif crossing:
			world.chronicle.add(day, Chronicle.Kind.MOVED, "%s of the %s crossed the water to make camp %s." % [
					town_name[t], world.cultures.people_name(culture[t]), describe_place(world, site)], t)


## A town in famine, whose people have had less than Humans.FAMINE_RATION of their meals
## lately: its allies share food with it as kin do. The chronicle tells of it, once a year at
## most, when something brought it on (a drought, floods, a hard winter or sickness), or
## when FAMINE_SPREAD or more bands of its people nearby starve with it.
func _famine(world: WorldData, t: int, day: int) -> void:
	if ration[t] >= Humans.FAMINE_RATION:
		return
	Leanings.feel(world, t, Leanings.Felt.HARDSHIP, Leanings.FAMINE_FELT)
	_ask_kin(world, t, day, true)
	if _told_lately(world, Chronicle.Kind.FAMINE, t, day):
		return
	var weather := world.weather
	var at := home[t]
	var cause := ""
	if weather.dry_at(world, at) >= Weather.TOLD:
		cause = " after the drought"
	elif weather.wet_at(world, at) >= Weather.FLOODS and world.wildlife.water_distance[at] <= 1 and world.month() >= 1:
		cause = " after the floods"
	elif weather.cold_at(world, at) >= Weather.TOLD and world.month() >= 9:
		cause = " in the hard winter"
	elif disease[t] >= 0:
		cause = ", as %s went round" % Diseases.NAMES[disease[t]]
	if not cause.is_empty():
		world.chronicle.add(day, Chronicle.Kind.FAMINE, "Famine struck %s of the %s%s." % [town_name[t],
				world.cultures.people_name(culture[t]), cause], t)
		return
	var starving := PackedStringArray()
	for o in culture.size():
		if culture[o] == culture[t] and in_famine(o) and PathFinder.distance(world, home[t], home[o]) <= Humans.SHARING_RANGE:
			if o != t and _told_lately(world, Chronicle.Kind.FAMINE, o, day):
				return  # Told already.
			starving.append(town_name[o])
	if starving.size() >= Humans.FAMINE_SPREAD:
		Annals.tell(world, day, Chronicle.Kind.FAMINE, "Famine spread among the %s: %s went hungry." % [
				world.cultures.people_name(culture[t]), _list(starving)], t)


## Whether a town is in famine (see _famine).
func in_famine(t: int) -> bool:
	return ration[t] < Humans.FAMINE_RATION


## A hungry band gets food from the best-off band of its own people within SHARING_RANGE,
## as kin do: up to a month's food for everyone, from what that band has beyond KEEPS days
## a head. A band in famine asks its allies too (`allies`).
func _ask_kin(world: WorldData, t: int, day: int, allies := false) -> void:
	var needed := 30.0 * size[t] - food[t]
	if needed <= 0.0:
		return
	var giver := -1
	var spare := 0.0
	for o in culture.size():
		if o == t or size[o] <= 0 or (culture[o] != culture[t] if not allies else not world.relations.are_allies(t, o)) \
				or PathFinder.distance(world, home[t], home[o]) > Humans.SHARING_RANGE:
			continue
		var beyond := food[o] - Humans.KEEPS * size[o]
		if beyond > spare:
			spare = beyond
			giver = o
	if giver < 0:
		return
	var share := minf(Humans.SHARE * Leanings.ready(world, giver, Leanings.Choice.SHARE), Humans.MOST_SHARE)
	var given := minf(needed, spare * share)
	if given < 5.0 * size[t]:
		return
	food[giver] -= given
	food[t] += given
	if culture[giver] == culture[t]:
		Leanings.feel(world, giver, Leanings.Felt.SHARED)
	if not _told_lately(world, Chronicle.Kind.SHARED, t, day):
		world.chronicle.add(day, Chronicle.Kind.SHARED, "%s shared %d days of food with %s, who were going hungry." % [
				town_name[giver], roundi(given), town_name[t]], t)


## A band too big for its land splits: about SPLIT_SHARE of it leaves, men and women among
## them, to make camp between SPLIT_DISTANCE tiles away under a new name, where they find
## enough food, and the most of what a village needs and the ease of trading their ways look
## for (_site_worth). A hungry band splits in a quarrel (as does one that falls out over who
## should lead, `quarrel`), which the two remember, and which may break their faith in two.
## The new band takes the old one's knowledge and faith. People away on a party stay with the
## band.
func _split(world: WorldData, t: int, day: int, quarrel := false) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([world.world_seed, "split", t, day])
	# A party that could settle down chooses its ground; foragers follow the food.
	var party := maxi(roundi(size[t] * Humans.SPLIT_SHARE), 4)
	var site := _find_site(world, rng, home[t], Humans.SPLIT_DISTANCE[0], Humans.SPLIT_DISTANCE[1], _camps(-1),
			Humans.CAMP_SPACING, day, _water_reach(t), best_boat(t) != Items.NONE,
			t if can_settle(t) and party >= Humans.BAND_MIN else -1, party)
	if site < 0:
		return
	var why := _founding_why
	var regions := world.ensure_regions()
	var crossing := regions[site] != regions[home[t]]
	var people := world.people
	var leaving := PackedInt32Array()
	var grown := [[], []]  # Women and men who stay, in case the party needs one of each.
	var party_grown := [0, 0]
	for i in people.members(t):
		if is_party_job(people.job[i]) or people.task[i] == People.Task.ABOARD:
			continue  # Away raiding, trading or bearing tribute, or at sea.
		var adult := not people.is_child(i, day)
		if rng.randf() < Humans.SPLIT_SHARE:
			leaving.append(i)
			if adult:
				party_grown[people.male[i]] += 1
		elif adult:
			grown[people.male[i]].append(i)
	for sex in 2:
		while party_grown[sex] < 2 and not grown[sex].is_empty():
			leaving.append(grown[sex].pop_back())
			party_grown[sex] += 1
	if leaving.size() < 4:
		return
	var share := leaving.size() / float(size[t])
	quarrel = quarrel or ration[t] < 0.85 or food[t] < 5.0 * size[t]
	var new := _new_town(world, culture[t], site, day, t, rng.randi())
	founded_for[new] = why
	known[new] = known[t]  # They take what they know with them, what they've forgotten,
	known_more[new] = known_more[t]
	forgotten[new] = forgotten[t]
	forgotten_more[new] = forgotten_more[t]  # and what they were learning,
	for tech in Knowledge.Tech.size():
		lessons[new * Knowledge.Tech.size() + tech] = lessons[t * Knowledge.Tech.size() + tech]
	faith[new] = faith[t]  # and their faith,
	for k in Arms.KINDS.size():  # and the skill of their hands.
		arms_skill[new * Arms.KINDS.size() + k] = arms_skill[t * Arms.KINDS.size() + k]
		arms_quality[new * Arms.KINDS.size() + k] = arms_quality[t * Arms.KINDS.size() + k]
	legitimacy[new] = legitimacy[t]
	food[new] = food[t] * share
	food[t] -= food[new]
	wood[new] = wood[t] * share
	wood[t] -= wood[new]
	charcoal[new] = charcoal[t] * share
	charcoal[t] -= charcoal[new]
	tallow[new] = tallow[t] * share
	tallow[t] -= tallow[new]
	oil[new] = oil[t] * share
	oil[t] -= oil[new]
	ration[new] = ration[t]
	made[new] = made[t] & TOOL_BITS
	for kind in Items.Kind.size():
		# A share of the tools at camp, metal ones among them in proportion.
		var k := t * Items.Kind.size() + kind
		var free := items[k] - in_use[k]
		var given := int(free * share)
		var metal_given := 0 if free <= 0 else roundi(given * maxi(metal_items[k] - metal_in_use[k], 0) / float(free))
		items[k] -= given
		items[new * Items.Kind.size() + kind] += given
		metal_items[k] -= metal_given
		metal_items[new * Items.Kind.size() + kind] += metal_given
	for metal in 3:
		metals[new * 3 + metal] = metals[t * 3 + metal] * share
		metals[t * 3 + metal] -= metals[new * 3 + metal]
	gold[new] = gold[t] * share
	gold[t] -= gold[new]
	silver[new] = silver[t] * share
	silver[t] -= silver[new]
	found[new] = found[t]  # They know where the gold and silver lie.
	if crossing and best_boat(new) == Items.NONE:
		# Going over the water, they take a boat at least, to ferry the rest.
		for kind in Items.BOATS:
			var k := t * Items.Kind.size() + kind
			if items[k] > in_use[k]:
				items[k] -= 1
				items[new * Items.Kind.size() + kind] += 1
				break
	for i in leaving:
		people.change_town(world, i, new)
	people.send_to_camp(world, new)
	_share_herds(world, t, new, share)
	world.relations.adjust(t, new, Relations.Reason.KIN, Relations.KIN, 0.0, Relations.KIN, day)
	if quarrel:
		world.relations.adjust(t, new, Relations.Reason.QUARREL, Relations.QUARREL, Relations.QUARREL, 0.0, day)
		Faiths.quarrelled(world, t, new, day)
		Leanings.feel(world, t, Leanings.Felt.QUARREL)
	_pitch_camp(world, t)
	_pitch_camp(world, new)
	var place := "across the water" if crossing else describe_place(world, site)
	if why == Founding.OASIS:
		place = FOUNDING_TEXT[why] + (" across the water" if crossing else "")
	elif why != Founding.LAND:
		place += ", " + FOUNDING_TEXT[why]
	world.chronicle.add(day, Chronicle.Kind.SPLIT, "%s%d of %s left to make camp %s, and called themselves %s." % [
			"Quarrelling over food, " if quarrel else "", leaving.size(), town_name[t], place, town_name[new]], new)


## A dwindled band joins the nearest band of its own people within 50 tiles, if there is one.
func _join_kin(world: WorldData, t: int, day: int) -> void:
	var nearest := -1
	var nearest_distance := 51
	for o in culture.size():
		if o != t and culture[o] == culture[t]:
			var distance := PathFinder.distance(world, home[t], home[o])
			if distance < nearest_distance:
				nearest_distance = distance
				nearest = o
	if nearest < 0:
		return
	var people := world.people
	var joining := people.members(t)
	for i in joining:
		people.change_town(world, i, nearest)
	people.send_to_camp(world, nearest)
	food[nearest] += food[t]
	wood[nearest] += wood[t]
	stone[nearest] += stone[t]
	clay[nearest] += clay[t]
	merge_tools(t, nearest)
	hand_over_herds(world, t, nearest)
	var text := "The last %d of %s joined %s." % [joining.size(), town_name[t], town_name[nearest]]
	if realm_id[t] >= 0:
		Annals.tell(world, day, Chronicle.Kind.JOINED, text, nearest, realm_id[t])  # A realm's capital.
		world.history.fall(world, t, day, "joined its kin in " + town_name[nearest])
	else:
		world.chronicle.add(day, Chronicle.Kind.JOINED, text, nearest)
	_end(world, t, day, false)


## A town is no more: its camp goes, and if it `died_out` (rather than joining another),
## the chronicle says so.
func _end(world: WorldData, t: int, day: int, died_out: bool) -> void:
	var people := culture[t]
	_strike_camp(world, t)
	world.wildlife.release_herds(t)  # Whatever it kept goes wild.
	if died_out:
		var text := "%s of the %s died out." % [town_name[t], world.cultures.people_name(people)]
		if realm_id[t] >= 0:
			Annals.tell(world, day, Chronicle.Kind.DIED_OUT, text, t)  # A realm's capital.
		else:
			world.chronicle.add(day, Chronicle.Kind.DIED_OUT, text, t)
	world.history.fall(world, t, day, "died out" if died_out else "was no more")
	culture[t] = -1
	size[t] = 0
	world.relations.forget(t)
	world.parties.drop_town(world, t)
	world.caravans.drop_town(world, t)
	world.armies.drop_town(world, t)
	world.ships.drop_town(world, t)
	world.road_works.drop_town(t)
	overlord[t] = -1
	kingdom_since[t] = -1
	besieged[t] = 0
	for o in overlord.size():
		if overlord[o] == t:
			overlord[o] = -1
	if not culture.has(people):
		Annals.tell(world, day, Chronicle.Kind.DIED_OUT, "The %s are no more." % world.cultures.people_name(people))
	Faiths.forsaken(world, faith[t], day)


# --- Knowledge and building -----------------------------------------------------------------

## Learns a tech, from doing (`teacher` -1) or from another town, and says so in the
## chronicle.
func _learn(world: WorldData, t: int, tech: int, day: int, teacher: int) -> void:
	if tech < Knowledge.WORD:
		known[t] |= 1 << tech
		forgotten[t] &= ~(1 << tech)
	else:
		known_more[t] |= Knowledge.bit(tech)
		forgotten_more[t] &= ~Knowledge.bit(tech)
	lessons[t * Knowledge.Tech.size() + tech] = Knowledge.LESSONS[tech]
	if tech == Knowledge.Tech.GARDENS:
		_find_places(world, t)  # Now it looks for ground to sow.
	if tech == Knowledge.Tech.SPIRITS:
		Faiths.learned(world, t, teacher, day)  # It takes up its teacher's faith, or begins one.
	if teacher >= 0 and culture[teacher] != culture[t]:
		Leanings.feel(world, t, Leanings.Felt.TAUGHT)  # Strangers taught them.
	if Items.of_tech(tech) != Items.NONE:
		_choose_tool(t)
		return  # A tool: the chronicle tells of the first one made.
	var who := "%s of the %s" % [town_name[t], world.cultures.people_name(culture[t])]
	var text := "%s learned to %s." % [who, Knowledge.LEARNED[tech]] if teacher < 0 \
			else "%s learned to %s from %s." % [who, Knowledge.LEARNED[tech], town_name[teacher]]
	world.chronicle.add(day, Chronicle.Kind.LEARNED, text, t)


## Each month a town learns from the towns it knows a share of each tech they know and it
## doesn't, more from its own people; the fragile techs (Knowledge.FRAGILE) only from those
## it's in touch with, and not one it has forgotten, for now (_forget).
func _learn_from_neighbours(world: WorldData, t: int, day: int) -> void:
	var others := world.relations.acquaintances(t)
	var ties := Ties.buffer()
	var strangers := -1.0  # What it learns from strangers, by its leanings, once it's needed.
	for o in others:
		if o >= culture.size() or culture[o] < 0:
			continue
		var unknown := known[o] & ~known[t] & ~forgotten[t]
		var unknown_more := known_more[o] & ~known_more[t] & ~forgotten_more[t]
		if unknown == 0 and unknown_more == 0:
			continue
		Ties.fill(world, t, o, day, ties)
		if (unknown & Knowledge.FRAGILE or unknown_more & Knowledge.FRAGILE_MORE) and not Ties.in_touch(ties):
			unknown &= ~Knowledge.FRAGILE
			unknown_more &= ~Knowledge.FRAGILE_MORE
			if unknown == 0 and unknown_more == 0:
				continue
		if strangers < 0.0:
			strangers = minf(Knowledge.STRANGERS * Leanings.ready(world, t, Leanings.Choice.STRANGERS),
					Knowledge.SAME_PEOPLE)
		var share := maxf(Ties.conductance(ties, Knowledge.NEIGHBOURS_TEACH, Ties.Combine.MOST), strangers) * learn_rate[t]
		# (Each number's bits tested here, not through Knowledge.has: this runs for every
		# town a town knows, each month.)
		for tech in mini(Knowledge.Tech.size(), Knowledge.WORD):
			if unknown & (1 << tech) and Knowledge.can_learn(known[t], known_more[t], tech):
				_taught_by(world, t, tech, share, day, o)
		if unknown_more != 0:
			for tech in range(Knowledge.WORD, Knowledge.Tech.size()):
				if unknown_more & (1 << (tech - Knowledge.WORD)) and Knowledge.can_learn(known[t], known_more[t], tech):
					_taught_by(world, t, tech, share, day, o)


## Town `t` learns `share` of `tech`'s lessons from town `o` (_learn_from_neighbours).
func _taught_by(world: WorldData, t: int, tech: int, share: float, day: int, o: int) -> void:
	var k := t * Knowledge.Tech.size() + tech
	lessons[k] += Knowledge.LESSONS[tech] * share
	if lessons[k] >= Knowledge.LESSONS[tech]:
		_learn(world, t, tech, day, o)


## Whether towns `t` and `o` are in touch, as the fragile techs need (Knowledge.FRAGILE): of
## the same realm, trading partners or allies (Ties.in_touch).
func in_touch(world: WorldData, t: int, o: int, day: int) -> bool:
	return Ties.in_touch(Ties.of(world, t, o, day))


## Once a year a town may forget a fragile tech it knows (Knowledge.FRAGILE), if the towns
## it's in touch with that know it, itself among them, have fewer than Knowledge.KEPT_BY
## people: with Knowledge.FORGET_CHANCE (Modules.PRIESTS_KEEP of it with a priests' house),
## and first any tech it knows that needs it. It keeps Knowledge.KEPT_LESSONS of its lessons,
## but can't learn it again (forgotten) until it could keep it, when the towns it's in touch
## with that know it have KEPT_BY people with its own; or until someone works it out again,
## with Knowledge.RELEARN_CHANCE a year.
func _forget(world: WorldData, t: int, day: int) -> void:
	var fragile := known[t] & Knowledge.FRAGILE
	var fragile_more := known_more[t] & Knowledge.FRAGILE_MORE
	if fragile == 0 and fragile_more == 0 and forgotten[t] == 0 and forgotten_more[t] == 0:
		return
	var touching := PackedInt32Array([t])
	var keep := Modules.PRIESTS_KEEP if Modules.count(self, t, Modules.Kind.PRIESTS_HOUSE) > 0 else 1.0
	var capital := Realms.capital(self, t)
	if realm_id[capital] >= 0:
		for o in Realms.towns_of(world, capital):
			if o != t:
				touching.append(o)
	for o in world.relations.acquaintances(t):
		if o < culture.size() and culture[o] >= 0 and not o in touching and in_touch(world, t, o, day):
			touching.append(o)
	for tech in Knowledge.Tech.size():
		if Knowledge.has(forgotten[t], forgotten_more[t], tech):
			var again := size[t]
			for o in touching:
				if Knowledge.has(known[o], known_more[o], tech):
					again += size[o]
			if again >= Knowledge.KEPT_BY or _roll(world, 2000003 + t, day, 200 + tech) < Knowledge.RELEARN_CHANCE:
				# It could keep it now, or someone works it out again.
				if tech < Knowledge.WORD:
					forgotten[t] &= ~(1 << tech)
				else:
					forgotten_more[t] &= ~Knowledge.bit(tech)
			continue
		if not Knowledge.has(fragile, fragile_more, tech) or not knows(t, tech) \
				or _roll(world, 2000003 + t, day, 100 + tech) >= Knowledge.FORGET_CHANCE * keep:
			continue
		var keepers := 0
		for o in touching:
			if Knowledge.has(known[o], known_more[o], tech):
				keepers += size[o]
		if keepers >= Knowledge.KEPT_BY:
			continue
		# What needs it goes first.
		var lost := tech
		var deeper := true
		while deeper:
			deeper = false
			for other in Knowledge.Tech.size():
				if knows(t, other) and Knowledge.needs(other, lost):
					lost = other
					deeper = true
					break
		if lost < Knowledge.WORD:
			known[t] &= ~(1 << lost)
			forgotten[t] |= 1 << lost
		else:
			known_more[t] &= ~Knowledge.bit(lost)
			forgotten_more[t] |= Knowledge.bit(lost)
		lessons[t * Knowledge.Tech.size() + lost] = Knowledge.LESSONS[lost] * Knowledge.KEPT_LESSONS
		world.chronicle.add(day, Chronicle.Kind.LEARNED, "%s of the %s forgot how to %s." % [town_name[t],
				world.cultures.people_name(culture[t]), Knowledge.LEARNED[lost]], t)


## A homestead decides what to build next. Some things come first: repairs (burned buildings,
## then breached walls), and a well if it's far from water. The rest it weighs
## (choose_building). It starts building once it has the materials, and until then sends
## people to fetch them.
func _plan_building(world: WorldData, t: int, day: int) -> void:
	for k in site_tile.size():
		if site_town[k] == t:
			if reachable(world, t, site_tile[k]):
				return  # One building at a time.
			_give_up_site(world, k)  # Walled in, as one could be before towns looked (reachable).
			break
	var kind := WorldData.Structure.NONE
	var spot := -1
	var share := 1.0  # Of building it anew.
	var tiles := _tiles_within(world, home[t], TownPlans.yard_far(self, t))
	var inside := _tiles_within(world, home[t], radius[t]).size()  # (Nearest first.)
	for k in tiles.size():
		var i := tiles[k]
		if REPAIRED.has(world.structure[i]) and (k < inside or world.structure[i] in TownPlans.YARD_KINDS) \
				and reachable(world, t, i):
			spot = i
			kind = _repair_kind(world, t, i)
			share = repair_share(world, i, kind)
			break  # Damaged buildings are seen to first (in its yards, its racks and pits),
	if spot < 0 and _wall_level[t] > 0 and _wall_ring[t] > 0 and Walls.needs_mending(world, t) \
			and (_wall_level[t] != Walls.Level.STONE or knows(t, Knowledge.Tech.MASONRY)):
		kind = WorldData.Structure.STONE_WALLS if _wall_level[t] == Walls.Level.STONE else WorldData.Structure.PALISADE
		spot = _building_spot(world, t, kind)  # then breached walls,
		share = Humans.REPAIR_SHARE
	if spot < 0 and knows(t, Knowledge.Tech.WELLS) and _wells[t] == 0 \
			and world.wildlife.water_distance[home[t]] > Humans.WATER_RANGE:
		kind = WorldData.Structure.WELL
		spot = _building_spot(world, t, kind)  # then water,
		share = 1.0
	if spot < 0:
		var chosen := choose_building(world, t)  # and then what it weighs it needs most.
		kind = chosen.x
		spot = chosen.y
		share = 1.0
	if spot < 0:
		kind = WorldData.Structure.NONE
	_planned[t] = kind
	if kind == WorldData.Structure.NONE:
		return
	var needs := _needs(t, kind) * share
	if wood[t] < needs.x + _wood_reserve(world, t) or stone[t] < needs.y or clay[t] < needs.z:
		return
	wood[t] -= needs.x
	stone[t] -= needs.y
	clay[t] -= needs.z
	_begin_site(world, t, kind, spot, share)
	_planned[t] = WorldData.Structure.NONE


## Town `t` begins building `kind` on tile `spot`, `share` of it to build (less than all of it
## to mend it), its materials gathered: a site goes up there (a ship on the stocks at its
## slipway, as it's drawn), on a field cleared for it if it's a temple's module past the rings
## (Modules.spot) or goes in its yards (TownPlans.yard_spot), on woods felled for it if it's a
## home with no open ground for it (_woods_in_rings), or in place of what it takes down to move
## out to its yards (TownPlans.movable).
func _begin_site(world: WorldData, t: int, kind: int, spot: int, share: float) -> void:
	var moved := world.structure[spot] in TownPlans.MOVED_OUT  # Out of its rings, to make room.
	site_tile.append(spot)
	site_town.append(t)
	site_kind.append(kind)
	site_work.append(Humans.BUILD_DAYS[kind] * (1.0 - share))
	site_repair.append(1 if share < 1.0 else 0)
	if world.terrain[spot] == WorldData.Terrain.FARMLAND and kind != WorldData.Structure.SHIP:
		_clear_field(world, t, spot)
	elif DWELLINGS.has(kind) and Plants.IS_TREE[world.vegetation[spot]] == 1:
		_fell_for_home(world, t, spot)
	BuildingStyles.forget(world, spot)  # What burned there is being built again.
	world.structure[spot] = WorldData.Structure.SHIP if kind == WorldData.Structure.SHIP else WorldData.Structure.SITE
	world.changed_tiles.append(spot)
	if moved:
		_count_buildings(world, t)  # It builds it again in its yards (TownPlans),
		if _pens[t] < 0:
			world.wildlife.move_herds(t, herd_home(t))  # and its herds are kept by its fire meanwhile.


## Town `t` fells the trees on tile `i` to build a home there (_woods_in_rings), as a road
## clears them (Roads.lay), and finds its woods again.
func _fell_for_home(world: WorldData, t: int, i: int) -> void:
	world.vegetation[i] = WorldData.Vegetation.GRASS
	world.plant_age[i] = 0
	world.wood[i] = 0.0
	world.changed_tiles.append(i)
	_find_places(world, t)


## Clears field `i` of town `t` to build on: back to bare ground, any crop gone (as
## TownPlans.widen clears a ring of them), and its fields found again.
func _clear_field(world: WorldData, t: int, i: int) -> void:
	world.terrain[i] = WorldData.Terrain.DIRT
	world.vegetation[i] = WorldData.Vegetation.NONE
	world.food[i] = 0.0
	world.changed_tiles.append(i)
	_find_places(world, t)


## The firewood a town keeps back from its building: Humans.RESERVE_DAYS of winter fires,
## from autumn on. In spring and summer there's time to fetch more before the cold.
func _wood_reserve(world: WorldData, t: int) -> float:
	return winter_fuel(t) * Humans.RESERVE_DAYS if world.month() >= 6 else 0.0


## What town `t` has chosen to build next and is gathering the materials for (a
## WorldData.Structure), or NONE.
func planned(t: int) -> int:
	return _planned[t]


## What town `t` weighs it should build next, and where: Vector2i(kind, spot), or (NONE, -1).
## Each building it wants (wanted_buildings) scores its priority (PRIORITY_SHELTER and the
## rest) times how short of it the town is, times how readily its leanings build for that
## purpose (Leanings.Choice, BUILD_*); the best there's room for, where its builders can get
## to (reachable), wins (ties by the order they're listed in). A rebuilt dwelling or temple
## goes where an old one stands (_outdated).
func choose_building(world: WorldData, t: int) -> Vector2i:
	var kinds: Array[int] = []
	var scores: Array[float] = []
	wanted_buildings(world, t, kinds, scores)
	var tried := {}
	for n in kinds.size():
		var best := -1
		for k in kinds.size():
			if not tried.has(kinds[k]) and (best < 0 or scores[k] > scores[best]):
				best = k
		if best < 0:
			break
		var kind := kinds[best]
		tried[kind] = true
		var spot := _outdated(world, t, -kind) if kind < 0 else _building_spot(world, t, kind)
		if spot >= 0 and reachable(world, t, spot):  # (Out among its fields too.)
			return Vector2i(absi(kind), spot)
	return Vector2i(WorldData.Structure.NONE, -1)


## The buildings town `t` wants (minus its new kind for an old dwelling, temple or workshop to
## rebuild), appended to `kinds`, with what each scores (see choose_building) in `scores`,
## listed in the order ties go: its dwellings (and, as it packs them tighter, the homes it packs
## them in: TownPlans.dense_home, new, and in place of its homes as its ways lean,
## TownPlans.leans_dense), walls, inns, barns, mills (a watermill, then a windmill or a horse
## mill, as Industry.prefers_horse_mill has it), docks and ships, sacred buildings and its
## temple's modules (Modules.wanted), its ruling house's tomb (Tombs.wanted: one it owes, or
## rebuilt as a royal tomb), what it puts up in its square (Decorations.wanted), a workshop,
## its manufacturing (Industry.wanted: a brickworks, an oil press, its trades' mills and a
## works), storage pits, a drying rack, a pen, a smelter, rebuilding (its temple in stone, and
## in a town of Humans.GREAT_TEMPLE_SIZE as a great temple), and a village's ditches.
func wanted_buildings(world: WorldData, t: int, kinds: Array[int], scores: Array[float]) -> void:
	var lean := Leanings.vector(world, t)
	var needed := _shelters_needed(t)
	var dwelling := _dwelling(t)
	if knows(t, Knowledge.Tech.HUTS) and _huts[t] < needed:
		var shelter := PRIORITY_SHELTER * maxf((needed - _huts[t]) / float(needed), SHELTER_LEAST)
		_want(kinds, scores, lean, dwelling, shelter, Leanings.Choice.BUILD_SHELTER)
		var dense := TownPlans.dense_home(self, t)
		if dense != WorldData.Structure.NONE:
			# Homes packed tighter (TownPlans): new, on open ground; or in place of a home, by a
			# town that would rather pack in than build out, or can build out no further.
			_want(kinds, scores, lean, dense, shelter, Leanings.Choice.BUILD_DENSE)
			if TownPlans.leans_dense(lean) or not TownPlans.can_grow(self, t):
				_want(kinds, scores, lean, -dense, shelter, Leanings.Choice.BUILD_DENSE)
	var walls := _walls_wanted(world, t)
	if walls != WorldData.Structure.NONE:
		_want(kinds, scores, lean, walls, PRIORITY_WALLS * (1.0 if at_war[t] else WALLS_CALM),
				Leanings.Choice.BUILD_DEFENCE)
	if _inns[t] < inns_wanted(t):
		_want(kinds, scores, lean, WorldData.Structure.INN,
				PRIORITY_INN * (1.0 if unrest[t] >= Unrest.GRUMBLING else INN_CALM), Leanings.Choice.BUILD_CHEER)
	if _barns[t] < barns_wanted(t):
		_want(kinds, scores, lean, WorldData.Structure.BARN, PRIORITY_FARMSTEAD, Leanings.Choice.BUILD_STORES)
	if _mills[t] < mills_wanted(t):
		if knows(t, Knowledge.Tech.WATERMILLS):
			_want(kinds, scores, lean, WorldData.Structure.WATERMILL, PRIORITY_FARMSTEAD, Leanings.Choice.BUILD_HARVEST)
		# Where there's no running water, a windmill or a horse mill: the one the town would
		# rather (Industry.prefers_horse_mill) listed first, so it wins the tie.
		var wind := knows(t, Knowledge.Tech.WINDMILLS)
		var horses := knows(t, Knowledge.Tech.HORSE_MILLS) and Industry.has_draught(world, t)
		var horses_first := horses and (not wind or Industry.prefers_horse_mill(world, t))
		if horses_first:
			_want(kinds, scores, lean, WorldData.Structure.HORSE_MILL, PRIORITY_FARMSTEAD, Leanings.Choice.BUILD_HARVEST)
		if wind:
			_want(kinds, scores, lean, WorldData.Structure.WINDMILL, PRIORITY_FARMSTEAD, Leanings.Choice.BUILD_HARVEST)
		if horses and not horses_first:
			_want(kinds, scores, lean, WorldData.Structure.HORSE_MILL, PRIORITY_FARMSTEAD, Leanings.Choice.BUILD_HARVEST)
	if docks_wanted(t):
		_want(kinds, scores, lean, WorldData.Structure.DOCK, PRIORITY_FARMSTEAD, Leanings.Choice.BUILD_HARBOUR)
	if _dock[t] >= 0 and world.ships.count_of(t) < ships_wanted(t):
		_want(kinds, scores, lean, WorldData.Structure.SHIP, PRIORITY_FARMSTEAD, Leanings.Choice.BUILD_HARBOUR)
	var sacred := _sacred_building(world, t)
	if sacred != WorldData.Structure.NONE:
		_want(kinds, scores, lean, sacred, PRIORITY_SACRED, Leanings.Choice.BUILD_FAITH)
	Modules.wanted(world, t, kinds, scores, lean)
	Tombs.wanted(world, t, kinds, scores, lean)
	Decorations.wanted(world, t, kinds, scores, lean)
	if _workshops[t] < Artisans.shops_wanted(self, t):
		var trade := Artisans.best_trade(world, t, lean)
		if trade >= 0:
			_want(kinds, scores, lean, Artisans.WORKSHOPS[trade], PRIORITY_WORKSHOP, Leanings.Choice.BUILD_WORKSHOP)
	Industry.wanted(world, t, kinds, scores, lean)
	if knows(t, Knowledge.Tech.STORAGE) and _pits[t] * Knowledge.PIT_HOLDS < size[t]:
		_want(kinds, scores, lean, WorldData.Structure.STORAGE_PIT,
				PRIORITY_PITS * (size[t] - _pits[t] * Knowledge.PIT_HOLDS) / float(size[t]), Leanings.Choice.BUILD_STORES)
	if knows(t, Knowledge.Tech.DRYING) and _count(world, t, WorldData.Structure.DRYING_RACK) == 0:
		_want(kinds, scores, lean, WorldData.Structure.DRYING_RACK, PRIORITY_LESSER, Leanings.Choice.BUILD_STORES)
	if _pens[t] < 0 and _livestock[t] > 0:
		_want(kinds, scores, lean, WorldData.Structure.PEN, PRIORITY_LESSER, Leanings.Choice.BUILD_HARVEST)
	if metal_grade(t) > 0 and _smelters[t] < 0 and not _ores[t].is_empty():
		_want(kinds, scores, lean, WorldData.Structure.SMELTER, PRIORITY_LESSER, Leanings.Choice.BUILD_INDUSTRY)
	if dwelling != WorldData.Structure.HUT:
		_want(kinds, scores, lean, -dwelling, PRIORITY_PRESTIGE, Leanings.Choice.BUILD_PRESTIGE)
	if knows(t, Knowledge.Tech.MASONRY) and not _stones[t].is_empty():
		if temple(t) == WorldData.Structure.TEMPLE:
			_want(kinds, scores, lean, -WorldData.Structure.STONE_TEMPLE, PRIORITY_PRESTIGE,
					Leanings.Choice.BUILD_PRESTIGE)
		elif temple(t) == WorldData.Structure.STONE_TEMPLE and size[t] >= Humans.GREAT_TEMPLE_SIZE:
			_want(kinds, scores, lean, -WorldData.Structure.GREAT_TEMPLE, PRIORITY_PRESTIGE,
					Leanings.Choice.BUILD_PRESTIGE)
	if knows(t, Knowledge.Tech.IRRIGATION) and settled[t] == 2:
		_want(kinds, scores, lean, WorldData.Structure.DITCH, PRIORITY_DITCH, Leanings.Choice.BUILD_HARVEST)


static func _want(kinds: Array[int], scores: Array[float], lean: PackedFloat64Array, kind: int, worth: float,
		choice: int) -> void:
	kinds.append(kind)
	scores.append(worth * exp(Leanings.weigh(lean, choice)))


## What the town most needs to fetch for its next building, as a Job (WOOD, STONE or CLAY),
## or Job.NONE.
func _short_of(world: WorldData, t: int) -> int:
	var kind := _planned[t]
	if kind == WorldData.Structure.NONE:
		return Job.NONE
	var needs := _needs(t, kind)
	if wood[t] < needs.x + _wood_reserve(world, t):
		return Job.WOOD
	if stone[t] < needs.y:
		return Job.STONE
	if clay[t] < needs.z:
		return Job.CLAY
	return Job.NONE


## The wood, stone and clay a building of this kind takes a town: whatever it can't find near
## its camp, it builds without; and planks from its sawmill go further (Industry.SAWN_WOOD).
func _needs(t: int, kind: int) -> Vector3:
	var sawn := Industry.SAWN_WOOD if Industry.has_mill_for(self, t, Artisans.Trade.CARPENTER) else 1.0
	return Vector3(Humans.BUILD_WOOD[kind] * sawn, Humans.BUILD_STONE[kind] if not _stones[t].is_empty() else 0.0,
			Humans.BUILD_CLAY[kind] if not _clays[t].is_empty() else 0.0)


## The shrine, standing stones or temple a town would build next, or NONE: a shrine once it
## knows shrines, standing stones once it holds some places sacred, a temple in a village
## once it knows priests.
func _sacred_building(world: WorldData, t: int) -> int:
	if knows(t, Knowledge.Tech.SHRINES) and _shrine[t] == 0:
		return WorldData.Structure.SHRINE
	if knows(t, Knowledge.Tech.SACRED_PLACES) and _sacred[t] == 0 and _sacred_spot(world, t) >= 0:
		return WorldData.Structure.STONES
	if knows(t, Knowledge.Tech.PRIESTS) and settled[t] == 2 and _temple[t] == 0:
		return WorldData.Structure.TEMPLE
	return WorldData.Structure.NONE


## The dwelling a town builds in its age: a hut; a timber house once it works bronze; with
## stone near camp, once it knows masonry or works iron, a house of stone below and timber
## above; and once it knows masonry, with stone enough near camp (Humans.STONE_PLENTY), a
## stone house.
func _dwelling(t: int) -> int:
	var masonry := knows(t, Knowledge.Tech.MASONRY)
	var stones := _stones[t].size()
	if masonry and stones >= Humans.STONE_PLENTY:
		return WorldData.Structure.STONE_HOUSE
	if stones > 0 and (masonry or metal_grade(t) >= 3):
		return WorldData.Structure.STONE_TIMBER_HOUSE
	if metal_grade(t) >= 2:
		return WorldData.Structure.HOUSE
	return WorldData.Structure.HUT


## What a town rebuilds damaged tile `i` as: the building it was (a rack, pit, well or
## workshop); a dwelling as the town now builds them (_dwelling), or as it stood if that was
## better (stone walls stand through a fire, and a town that's forgotten masonry can still
## roof them).
func _repair_kind(world: WorldData, t: int, i: int) -> int:
	var kind: int = REPAIRED[world.structure[i]]
	if kind != WorldData.Structure.HUT:
		return kind
	var former := BuildingStyles.former(world, i)
	if Artisans.trade_of(former) >= 0:
		return former
	var dwelling := _dwelling(t)
	return former if DWELLINGS.find(former) > DWELLINGS.find(dwelling) else dwelling


## The share of building it anew that rebuilding damaged tile `i` as `kind` takes: as it stood,
## by what it's built of (Humans.REPAIR_SHARES), less after a flood than a fire
## (Humans.FLOOD_REPAIR); a dwelling rebuilt as a better one is built anew. Humans.REPAIR_SHARE
## if what stood there isn't known.
static func repair_share(world: WorldData, i: int, kind: int) -> float:
	var former := BuildingStyles.former(world, i)
	if former == WorldData.Structure.NONE:
		return Humans.REPAIR_SHARE
	if former != kind:
		return 1.0
	var share: float = Humans.REPAIR_SHARES.get(kind, Humans.REPAIR_SHARE)
	return share * (Humans.FLOOD_REPAIR if BuildingStyles.flooded(world, i) else 1.0)


## A building of the town's that's older than `kind` (an older dwelling, for a newer one; its
## temple as it was, for one grown bigger (TEMPLES); its trade's workshop, for a works), to
## rebuild as one; nearest the fire first. For a home it packs tighter (a row or a tenement), a
## home sheltering fewer households (TownPlans.to_pack). Never one its builders couldn't get to
## (reachable). -1 if none.
func _outdated(world: WorldData, t: int, kind: int) -> int:
	if kind == WorldData.Structure.ROYAL_TOMB:
		return Tombs.outdated(world, t)
	if DWELLINGS.find(kind) >= DWELLINGS.find(WorldData.Structure.ROW_HOUSES):
		return TownPlans.to_pack(world, t, kind)
	if Artisans.is_works(kind):
		var shop := workshop(t, Artisans.trade_of(kind))
		return shop if shop >= 0 and not Artisans.is_works(world.structure[shop]) and reachable(world, t, shop) else -1
	var age := DWELLINGS.find(kind)
	for i in _tiles_within(world, home[t], radius[t]):
		var built := world.structure[i]
		if age > 0:
			var was := DWELLINGS.find(built)
			if was >= 0 and was < age and reachable(world, t, i):
				return i
		elif TEMPLES.find(kind) > 0 and TEMPLES.find(built) == TEMPLES.find(kind) - 1 and reachable(world, t, i):
			return i
	return -1


## The walls or keep a town would build next (a WorldData.Structure), or NONE (see Walls): a
## palisade once it knows palisades and feels threatened (_threatened); stone walls in its
## place once it knows masonry and is big enough or rules vassals; and then, for a realm's
## capital, a keep. Stone needs stone near camp. Only villages of Humans.FORT_SIZE build
## walls. A town that has outgrown its walls — its suburbs now outside them — raises new
## walls round its new edge, taking the suburbs in, once it feels threatened again and
## Humans.REWALL_EVERY days have gone since its last walls (its ways bend that too:
## Leanings.Choice.WALL_SOON).
func _walls_wanted(world: WorldData, t: int) -> int:
	if settled[t] != 2 or size[t] < Humans.FORT_SIZE:
		return WorldData.Structure.NONE
	var level := _wall_level[t]
	var masonry := knows(t, Knowledge.Tech.MASONRY) and not _stones[t].is_empty()
	if masonry and level < Walls.Level.STONE and (size[t] >= Humans.STONE_WALL_SIZE or vassal_count[t] > 0):
		return WorldData.Structure.STONE_WALLS
	if level != Walls.Level.NONE and _wall_ring[t] < radius[t] and _threatened(world, t) \
			and world.day - walls_since[t] >= roundi(Humans.REWALL_EVERY / TownPlans.ready(world, t, Leanings.Choice.WALL_SOON)):
		# Outgrown: new walls round its new edge, taking its suburbs in (the old stay as an
		# inner wall for the warlike and a capital, or come down: Walls.raise), of stone if
		# it still knows how.
		return WorldData.Structure.STONE_WALLS if level == Walls.Level.STONE and knows(t, Knowledge.Tech.MASONRY) \
				else WorldData.Structure.PALISADE
	if level == Walls.Level.NONE and knows(t, Knowledge.Tech.PALISADES) and _threatened(world, t):
		return WorldData.Structure.PALISADE
	if masonry and level == Walls.Level.STONE and _keep[t] == 0 and vassal_count[t] > 0 and overlord[t] < 0:
		return WorldData.Structure.KEEP
	return WorldData.Structure.NONE


## Whether a town feels threatened enough to wall itself in: at war, raided within memory,
## ruling vassals, big enough to be worth taking, raided often enough (Humans.RAIDED_WALLS,
## its ways bending it: Leanings.Choice.WALL_SOON), or a rich trading hub (Humans.RICH_WALLS).
func _threatened(world: WorldData, t: int) -> bool:
	if at_war[t] or vassal_count[t] > 0 or size[t] >= Humans.THREATENED_SIZE:
		return true
	var raids := maxi(roundi(Humans.RAIDED_WALLS / TownPlans.ready(world, t, Leanings.Choice.WALL_SOON)), 1)
	if raided[t] >= raids:
		return true
	if is_hub(t) and gold[t] + silver[t] * Humans.GOLD_WORTH >= Humans.RICH_WALLS:
		return true
	for o in world.relations.acquaintances(t):
		if world.relations.has(t, o, Relations.Reason.RAIDED):
			return true
	return false


## The nearest and furthest a town's fields lie from its fire: the FIELD_RINGS rings beyond
## the ones it builds in.
func field_near(t: int) -> int:
	return radius[t] + 1


func field_far(t: int) -> int:
	return radius[t] + FIELD_RINGS


## A town's walls, as a Walls.Level: NONE while they're breached.
func wall_level(t: int) -> int:
	return Walls.Level.NONE if _breached[t] else _wall_level[t]


func has_keep(t: int) -> bool:
	return _keep[t] == 1


## Where a town raises its standing stones: open ground FIELD_NEAR to FIELD_RANGE tiles from
## its fire, on a hill if there's one, or else by the water, nearest first. -1 if none.
func _sacred_spot(world: WorldData, t: int) -> int:
	var best := -1
	var best_score := -1
	for i in _tiles_within(world, home[t], field_far(t)):
		if PathFinder.distance(world, home[t], i) < field_near(t) or not sowable(world, i):
			continue
		var score := 2 if world.terrain[i] == WorldData.Terrain.HILLS else (1 if world.wildlife.water_distance[i] <= 1 else 0)
		if score > best_score:
			best_score = score
			best = i
	return best


## Where a building goes: a dwelling on a tile next to the fire (in place of a tent if need
## be; a village's further out too), a ditch where _ditch_spot says, standing stones at the
## town's sacred spot, a keep by the fire, its barns, pens, pits, racks and smelter out in its
## yards (TownPlans.yard_spot), anything else further out: on open ground within the rings the
## town builds in (radius), never on a street, nearest the fire first; or else in place of what
## it can move out to its yards (TownPlans.movable), and a dwelling, with no room left, on
## woods it fells for it (_woods_in_rings). A town that knows town planning puts its
## sacred buildings and keep by the square round its fire (a warlike one's keep a citadel at
## its edge: TownPlans.citadel_spot), its dwellings past it as its plan has them
## (TownPlans.home_spot), and its workshops and inn where it zones them
## (TownPlans.workshop_spot). In its rings and yards, never where its builders couldn't get to
## (reachable), walled in by its buildings.
func _building_spot(world: WorldData, t: int, kind: int) -> int:
	var at := home[t]
	if kind == WorldData.Structure.DITCH:
		return _ditch_spot(world, t)
	if kind == WorldData.Structure.PALISADE or kind == WorldData.Structure.STONE_WALLS:
		# The work goes on from a free tile of the ring the walls go round, or outside it,
		# among the fields if need be (they go on growing once the walls are up).
		for reach in [radius[t], radius[t] + 1, radius[t] + 2]:
			for i in _tiles_within(world, at, reach):
				if PathFinder.distance(world, at, i) == reach and Walls._is_land(world, i) \
						and world.terrain[i] != WorldData.Terrain.SHALLOW_WATER \
						and Plants.IS_TREE[world.vegetation[i]] == 0 and world.structure[i] == WorldData.Structure.NONE \
						and reachable(world, t, i):
					return i
		return -1
	if kind == WorldData.Structure.STONES:
		return _sacred_spot(world, t)
	if Modules.kind_of(kind) >= 0:
		return Modules.spot(world, t, kind)  # Beside its temple.
	if Tombs.is_tomb(kind):
		return Tombs.spot(world, t)  # Past its rings.
	if Decorations.kind_of(kind) >= 0:
		return Decorations.spot(world, t)  # In its square.
	if FAR_LASTING.has(kind) and kind != WorldData.Structure.DOCK:
		return _mill_spot(world, t, kind)  # Mills, a brickworks and an oil press, among its fields.
	if kind == WorldData.Structure.DOCK:
		return _dock_spot(world, t)
	if kind == WorldData.Structure.SHIP:
		return _slipway(world, t)
	if TownPlans.in_yards(kind):
		return TownPlans.yard_spot(world, t)  # Past its rings.
	# A solid building is never put on its lanes (lanes_of), the way through the camp; nor is
	# anything a planned town builds in its rings where its plan lays streets
	# (TownPlans.street_tiles), laid yet or not.
	var planned := knows(t, Knowledge.Tech.TOWN_PLANNING)
	var lanes := lanes_of(world, t) if WorldData.SOLID[kind] == 1 else PackedInt32Array()
	if planned and settled[t] == 2:
		lanes.append_array(TownPlans.street_tiles(world, t))
	if kind == WorldData.Structure.KEEP:
		if TownPlans.builds_citadel(world, t):
			return TownPlans.citadel_spot(world, t, lanes)
		# By the fire, in place of a tent or else a home of its own (single_home) if it must.
		var hut := -1
		for i in _tiles_within(world, at, radius[t]):
			if i == at or lanes.has(i):
				continue
			var open := _open(world, i)
			if (open or hut < 0 and single_home(world.structure[i])) and reachable(world, t, i):
				if open:
					return i
				hut = i
		return hut
	var spot := -1
	if DWELLINGS.has(kind):
		var tent := -1
		for next in _around(world, at):
			if lanes.has(next):
				continue
			if world.structure[next] == WorldData.Structure.TENT and world.roads[next] == 0:
				tent = next
			elif _open(world, next) and world.structure[next] == WorldData.Structure.NONE and not planned:
				return next
		if tent >= 0 or settled[t] < 2:
			return tent
		# Between the square and the edge, as its plan lays them out.
		spot = TownPlans.home_spot(world, t, lanes) if planned else _free_in_rings(world, t, 2, radius[t], lanes)
	elif kind == WorldData.Structure.INN:
		spot = TownPlans.workshop_spot(world, t, -1, lanes)  # By its market square.
		return spot if spot >= 0 else _roadside(world, t, lanes)
	elif Artisans.trade_of(kind) >= 0:
		# Workshops open onto the street (where a planned town zones them); with no room left, a
		# household takes up the trade at home, by a street if it can (its artisans live there:
		# see _count_buildings).
		var shop := TownPlans.workshop_spot(world, t, Artisans.trade_of(kind), lanes)
		if shop < 0:
			shop = _roadside(world, t, lanes)
		return shop if shop >= 0 else _outer_dwelling(world, t, lanes)
	elif planned and kind in CENTRAL_BUILDINGS:
		spot = _free_in_rings(world, t, 1, radius[t], lanes)
	else:
		spot = _free_in_rings(world, t, 2, radius[t], lanes)
	if spot < 0:
		spot = TownPlans.movable(world, t, lanes)
	if spot < 0 and DWELLINGS.has(kind):
		spot = _woods_in_rings(world, t, lanes)  # With no open ground left, a grove felled for a home.
	return spot


## The tile of woods nearest town `t`'s fire, past its square, in the rings it builds in and off
## `avoid` (its lanes and streets), with nothing built on it: where it fells the trees for a
## home (_begin_site) once it has no open ground left there, as a village that settled in the
## woods must. -1 if there's none.
func _woods_in_rings(world: WorldData, t: int, avoid: PackedInt32Array) -> int:
	for i in _tiles_within(world, home[t], radius[t]):
		if Plants.IS_TREE[world.vegetation[i]] == 0 or Plants.IS_FOOD[world.vegetation[i]] == 1 \
				or world.structure[i] != WorldData.Structure.NONE or world.roads[i] != 0 or avoid.has(i):
			continue
		var ground := world.terrain[i]
		if (ground == WorldData.Terrain.GRASS or ground == WorldData.Terrain.HILLS or ground == WorldData.Terrain.DIRT
				or ground == WorldData.Terrain.SAND or ground == WorldData.Terrain.GRAVEL) \
				and PathFinder.distance(world, home[t], i) >= 2 and reachable(world, t, i):
			return i
	return -1


## The tiles a settled town keeps clear of solid buildings (WorldData.SOLID), so its people
## can always get to its fire and out again: a lane straight through its camp from edge to
## edge, out from the fire both ways, which way picked by where the fire is. (Its streets,
## once it lays them, are kept clear too: Roads.)
func lanes_of(world: WorldData, t: int) -> PackedInt32Array:
	var found := PackedInt32Array()
	if not settled[t]:
		return found
	var first := home[t] % 3
	for direction: int in [first, first + 3]:
		var at := home[t]
		for step in radius[t]:
			at = world.neighbour_table[at * 6 + direction]
			if at < 0:
				break
			found.append(at)
	return found


## Whether town `t`'s builders could get to tile `i`, as they must to build there (they work
## standing on the site): a way to it from its fire, or from open ground that goes on past
## REACH_LOOKS tiles (taken to lead out), through nothing solid (WorldData.SOLID) and over ground
## people walk (Humans.ACCESS), as they find their way (PathFinder). A tile walled in by the
## buildings round it, in a full town or among its yards, isn't; nor is one beside a stretch of
## road they wall in, left from streets its plan no longer lays. What stands on `i` itself is
## what the site takes the place of.
func reachable(world: WorldData, t: int, i: int) -> bool:
	var at := home[t]
	var seen := PackedInt32Array([i])
	var k := 0
	while k < seen.size():
		var from := seen[k]
		k += 1
		for n in range(from * 6, from * 6 + 6):
			var next := world.neighbour_table[n]
			if next < 0 or seen.has(next):
				continue
			if next == at:
				return true
			if (Humans.ACCESS >> world.terrain[next]) & 1 == 0 or WorldData.SOLID[world.structure[next]] == 1:
				continue
			if seen.size() >= REACH_LOOKS:
				return true
			seen.append(next)
	return false


## Pulls down any solid building standing on a town's lanes (lanes_of), to be built again
## elsewhere: towns that grew up before buildings took up their tiles.
func _clear_lanes(world: WorldData, t: int) -> void:
	var cleared := false
	for i in lanes_of(world, t):
		if WorldData.SOLID[world.structure[i]] == 1:
			BuildingStyles.forget(world, i)
			world.structure[i] = WorldData.Structure.NONE
			world.changed_tiles.append(i)
			cleared = true
	if cleared:
		_count_buildings(world, t)


## Where an inn (or a workshop) goes: on open ground beside a street or road, as far out from
## the fire as it can within the rings the town builds in, where travellers come in; or else
## anywhere open between the square and the edge, or in place of what the town can move out
## to its yards (TownPlans.movable); or, in a town with no room left, in place of a home of
## its own (single_home) beside a street.
func _roadside(world: WorldData, t: int, lanes := PackedInt32Array()) -> int:
	var at := home[t]
	var tiles := _tiles_within(world, at, radius[t])
	for ring in range(radius[t], 1, -1):
		for i in tiles:
			if PathFinder.distance(world, at, i) != ring or not _open(world, i) \
					or world.structure[i] != WorldData.Structure.NONE or lanes.has(i):
				continue
			for next in _around(world, i):
				if world.roads[next] & Roads.KIND:
					return i
	var open := _free_in_rings(world, t, 2, radius[t], lanes)
	if open < 0:
		open = TownPlans.movable(world, t, lanes)
	if open >= 0:
		return open
	for ring in range(radius[t], 1, -1):
		for i in tiles:
			if PathFinder.distance(world, at, i) != ring or not single_home(world.structure[i]) or lanes.has(i):
				continue
			for next in _around(world, i):
				if world.roads[next] & Roads.KIND:
					return i
	return -1


## The home of town `t` (one of its own: single_home) whose household takes up a trade there
## when the town has no room left and none by a street: the furthest out from its fire (off its
## lanes), or -1.
func _outer_dwelling(world: WorldData, t: int, lanes: PackedInt32Array) -> int:
	var at := home[t]
	var tiles := _tiles_within(world, at, radius[t])
	for ring in range(radius[t], 0, -1):
		for i in tiles:
			if PathFinder.distance(world, at, i) == ring and single_home(world.structure[i]) and not lanes.has(i) \
					and reachable(world, t, i):
				return i
	return -1


## Whether town `t` would plant trees on tile `i`, `steps` from its camp: open ground
## (WorldSimulation.can_plant) within reach of its woodcutters (Humans.WOOD_RANGE), beyond
## the fields it would have grown as big as a town can (FIELD_LINE), and beyond those of the
## towns near it, so woods never stand where any town's fields will.
func _plantable(world: WorldData, t: int, i: int, steps: int) -> bool:
	if steps <= FIELD_LINE or steps > Humans.WOOD_RANGE or not WorldSimulation.can_plant(world, i):
		return false
	for camp in _near_camps[t]:
		if PathFinder.distance(world, camp, i) <= FIELD_LINE:
			return false
	return true


## The next tile beside `at` a planter of town `t` plants (see _plantable), claimed for them,
## or -1 if there's none.
func next_planting(world: WorldData, t: int, at: int, day: int) -> int:
	for next in _around(world, at):
		if _claims.get(next, -1) < day and _plantable(world, t, next, PathFinder.distance(world, home[t], next)):
			_claim(next, Job.PLANT, day)
			return next
	return -1


## The tiles of woods (young or grown) a town that knows forestry keeps within reach of its
## camp (Humans.WOODS_PER_PERSON for each of its people); none for one that doesn't.
func woods_wanted(t: int) -> int:
	if settled[t] == 0 or not knows(t, Knowledge.Tech.FORESTRY):
		return 0
	return ceili(size[t] * Humans.WOODS_PER_PERSON)


## "112 tiles within reach (keeps 100, planting)", or empty for a band on the move.
func woods_text(t: int) -> String:
	if settled[t] == 0:
		return ""
	var text := "%d %s within reach" % [_trees[t].size(), "tile" if _trees[t].size() == 1 else "tiles"]
	var wanted := woods_wanted(t)
	if wanted > 0:
		text += " (keeps %d%s)" % [wanted, ", planting more" if _trees[t].size() < wanted else ""]
	return text


## How many inns a town wants: none before it knows inns and is a village of Humans.INN_SIZE
## people (a trading hub of HUB_INN_SIZE), then one, and another for every Humans.INN_SERVES
## people more.
func inns_wanted(t: int) -> int:
	var least := Humans.HUB_INN_SIZE if is_hub(t) else Humans.INN_SIZE  # Travellers to lodge.
	if not knows(t, Knowledge.Tech.INNS) or settled[t] < 2 or size[t] < least:
		return 0
	return 1 + floori((size[t] - least) / Humans.INN_SERVES)


## How many inns a town has.
func inn_count(t: int) -> int:
	return _inns[t]


## Where a party from another town waits at town `t`: at its inn, if it has one (raiders
## excepted, who make for the fire), or by its fire.
func lodging(t: int, raiders: bool) -> int:
	return _inn[t] if _inn[t] >= 0 and not raiders else home[t]


## Whether a town's inns take someone on for a shift today: one for every Humans.INN_STAFF of
## its people a day, while it has the food to brew their ale (which it does).
func _inn_takes_on(t: int, day: int) -> bool:
	if _inn[t] < 0:
		return false
	if _inn_day[t] != day:
		_inn_day[t] = day
		_inn_today[t] = 0
	if _inn_today[t] >= ceili(size[t] / Humans.INN_STAFF) or food[t] < Humans.INN_FOOD * size[t]:
		return false
	_inn_today[t] += 1
	inn_shifts[t] += 1
	food[t] -= Humans.INN_ALE  # Grain for the ale.
	return true


# --- Workshops ---------------------------------------------------------------------------------

## Town `t`'s workshop of `trade` (an Artisans.Trade): a tile, or -1 if it has none.
func workshop(t: int, trade: int) -> int:
	return _workshop[t * Artisans.Trade.size() + trade]


## How many workshops town `t` has.
func workshop_count(t: int) -> int:
	return _workshops[t]


## The workshop a shift is taken on at today in town `t` (a tile), or -1: each of its workshops
## takes on one of its people for every Artisans.SHIFT_STAFF of them a day (at least one), and
## each works Industry.WORKS_HANDS times as many, while it has Artisans.SHOP_FOOD days of food
## a head put by, going round them in turn, and passing over any without the materials for a
## shift.
func _shop_takes_on(world: WorldData, t: int, day: int) -> int:
	if _shop_day[t] != day:
		_shop_day[t] = day
		_shop_today[t] = 0
	var each := maxi(roundi(size[t] / Artisans.SHIFT_STAFF), 1)
	var hands := _workshops[t] + (Industry.WORKS_HANDS - 1) * _works[t]  # A workshop's turns in a round.
	if _shop_today[t] >= each * hands or food[t] < Artisans.SHOP_FOOD * size[t]:
		return -1
	var trades := Artisans.Trade.size()
	var turn := _shop_today[t] % hands  # Whose turn it is, of its workshops in order (a works has more).
	var nth := 0
	var first := -1  # The first with its materials to hand, if none from its turn on has.
	for trade in trades:
		var shop := _workshop[t * trades + trade]
		if shop < 0:
			continue
		var turns := Industry.WORKS_HANDS if Artisans.is_works(world.structure[shop]) else 1
		if Artisans.on_hand(world, t, trade) >= 1.0:
			if nth + turns > turn:
				_shop_today[t] += 1
				return shop
			if first < 0:
				first = shop
		nth += turns
	if first >= 0:
		_shop_today[t] += 1
		return first
	_shop_today[t] = each * hands  # Nothing to work with today.
	return -1


## What town `t` most needs to fetch for its workshops, as a Job (CLAY, STONE or WOOD), or
## Job.NONE: whatever one uses up that it has less of than a month of shifts takes (a works's
## shifts, Industry.WORKS_HANDS times as many).
func _workshop_short_of(world: WorldData, t: int) -> int:
	if _workshops[t] == 0:
		return Job.NONE
	var month := WorldData.DAYS_PER_MONTH * maxf(roundf(size[t] / Artisans.SHIFT_STAFF), 1.0)
	for trade in [Artisans.Trade.POTTER, Artisans.Trade.MASON, Artisans.Trade.CARPENTER]:
		var shop := workshop(t, trade)
		if shop < 0:
			continue
		var wanted: float = Artisans.USED[trade] * month \
				* (Industry.WORKS_HANDS if Artisans.is_works(world.structure[shop]) else 1)
		match trade:
			Artisans.Trade.POTTER:
				if clay[t] < wanted and not _clays[t].is_empty():
					return Job.CLAY
			Artisans.Trade.MASON:
				if stone[t] < wanted and not _stones[t].is_empty():
					return Job.STONE
			_:
				if wood[t] < wanted:
					return Job.WOOD
	return Job.NONE


## Where town `t`'s toolmakers work on the tool it's making: at the workshop of the trade it
## belongs to (Artisans.TOOL_TRADES; a metal one at the smithy), if it has one, or by its fire.
func craft_place(t: int) -> int:
	var kind := craft_kind[t]
	if kind == NO_TOOL:
		return home[t]
	var shop := workshop(t, Artisans.Trade.SMITH if craft_metal[t] == 1 else Artisans.TOOL_TRADES[kind])
	return shop if shop >= 0 else home[t]


## The first open tile with nothing built on it (and no street) in the rings round a town's
## fire from ring `first` to ring `last` (outwards, or inwards if `last` is the smaller),
## leaving out `avoid` (a town's lanes, for a solid building) and what its builders couldn't
## get to (reachable); -1 if there's none.
func _free_in_rings(world: WorldData, t: int, first: int, last: int, avoid := PackedInt32Array()) -> int:
	var at := home[t]
	var tiles := _tiles_within(world, at, maxi(first, last))
	var step := 1 if last >= first else -1
	var ring := first
	while true:
		for i in tiles:
			if PathFinder.distance(world, at, i) == ring and _open(world, i) \
					and world.structure[i] == WorldData.Structure.NONE and not avoid.has(i) and reachable(world, t, i):
				return i
		if ring == last:
			break
		ring += step
	return -1


## Puts up what site `k` was building (or raises the walls, or launches the ship), and tells
## of it in the chronicle if it's new to the town: its first of a kind, a works grown from its
## workshop, its great temple, its keep. What's mended to stand as it did isn't told of again.
func _finish_building(world: WorldData, k: int, day: int) -> void:
	var t := site_town[k]
	var kind := site_kind[k]
	var tile := site_tile[k]
	var mended := site_repair[k] == 1
	_remove_site(k)
	if kind == WorldData.Structure.PALISADE or kind == WorldData.Structure.STONE_WALLS:
		var stone := kind == WorldData.Structure.STONE_WALLS
		var had := _wall_level[t]
		var outgrown := _wall_ring[t] > 0 and _wall_ring[t] < radius[t]
		var inner := outgrown and (realm_id[t] >= 0
				or Leanings.ready(world, t, Leanings.Choice.WALL_INNER) >= 1.0)
		world.structure[tile] = WorldData.Structure.NONE
		world.changed_tiles.append(tile)
		Walls.raise(world, t, stone, inner)
		walls_since[t] = world.day
		_count_buildings(world, t)
		if had < _wall_level[t]:
			world.chronicle.add(day, Chronicle.Kind.BUILT, ("%s built stone walls round their town." if stone
					else "%s raised a palisade round their village.") % town_name[t], t)
		elif outgrown:
			world.chronicle.add(day, Chronicle.Kind.BUILT, ("%s took their suburbs in, with walls of stone." if stone
					else "%s took their suburbs in, with a palisade.") % town_name[t], t)
		return
	if kind == WorldData.Structure.SHIP:
		world.structure[tile] = WorldData.Structure.NONE
		world.changed_tiles.append(tile)
		_launch(world, t, tile, day)
		return
	var module := Modules.kind_of(kind)
	var first := _count(world, t, kind) == 0 if module < 0 else Modules.count(self, t, module) == 0
	world.structure[tile] = kind
	world.changed_tiles.append(tile)
	_count_buildings(world, t)
	if kind == WorldData.Structure.PEN:
		world.wildlife.move_herds(t, tile)
	if mended:
		return  # It stands again as it was, and was told of as it first went up.
	if Tombs.is_tomb(kind):
		Tombs.built(world, t, kind, tile, day)
		return
	if Decorations.kind_of(kind) >= 0:
		world.chronicle.add(day, Chronicle.Kind.BUILT, Decorations.told(world, t, kind), t)
		return
	if kind == WorldData.Structure.KEEP:
		world.chronicle.add(day, Chronicle.Kind.BUILT, "%s raised a stone keep: the castle of %s." % [town_name[t],
				town_name[t]], t)
		return
	if kind == WorldData.Structure.GREAT_TEMPLE:
		var to := " to %s" % world.faiths.name_of(faith[t]) if faith[t] >= 0 else ""
		world.chronicle.add(day, Chronicle.Kind.BUILT, "%s's stone temple grew into a great temple%s." % [town_name[t],
				to], t)
	elif first and module >= 0:
		world.chronicle.add(day, Chronicle.Kind.BUILT, Modules.told(world, t, kind), t)
	elif first and kind == WorldData.Structure.DITCH:
		world.chronicle.add(day, Chronicle.Kind.BUILT, "%s dug their first ditch, to water their fields." % town_name[t], t)
	elif Artisans.is_works(kind):
		world.chronicle.add(day, Chronicle.Kind.BUILT, "%s's %s grew into %s." % [town_name[t],
				BUILDING_NAMES[Artisans.WORKSHOPS[Artisans.trade_of(kind)]][0], BuildingStyles._a(BUILDING_NAMES[kind][0])], t)
	elif first and kind == WorldData.Structure.BRICKWORKS:
		world.chronicle.add(day, Chronicle.Kind.BUILT, "%s built a brickworks, and roofed their houses with its tiles." % [
				town_name[t]], t)
	elif first and Artisans.trade_of(kind) >= 0:
		world.chronicle.add(day, Chronicle.Kind.BUILT, "%s built their first %s, and %s set to work there." % [
				town_name[t], BUILDING_NAMES[kind][0], Artisans.PLURALS[Artisans.trade_of(kind)]], t)
	elif first:
		world.chronicle.add(day, Chronicle.Kind.BUILT, "%s built their first %s." % [town_name[t], BUILDING_NAMES[kind][0]], t)


## Town `site_town[k]` gives up its site `k`, walled in where its builders can't get to it
## (reachable), as a site could be in a full town before towns looked: the ground is left
## bare, and what the site took the place of, and its materials, are gone.
func _give_up_site(world: WorldData, k: int) -> void:
	var site := site_tile[k]
	if world.structure[site] == WorldData.Structure.SITE or world.structure[site] == WorldData.Structure.SHIP:
		world.structure[site] = WorldData.Structure.NONE
		world.changed_tiles.append(site)
	_remove_site(k)


func _remove_site(k: int) -> void:
	site_tile.remove_at(k)
	site_town.remove_at(k)
	site_kind.remove_at(k)
	site_work.remove_at(k)
	site_repair.remove_at(k)


## Counts a town's dwellings (huts and houses), storage pits and wells, finds its pen and
## smelter (in its rings or its yards), its temple and its modules, its workshops and works,
## and what stands among its fields (its mills, brickworks, oil press and standing stones), and
## sees to its walls.
func _count_buildings(world: WorldData, t: int) -> void:
	_huts[t] = 0
	_pits[t] = _count(world, t, WorldData.Structure.STORAGE_PIT)
	_wells[t] = _count(world, t, WorldData.Structure.WELL)
	_barn_at[t] = _find(world, t, WorldData.Structure.BARN)
	_barns[t] = _barn_at[t].size()
	_mills[t] = 0
	_kilns[t] = 0
	_press[t] = 0
	_trade_mills[t] = 0
	_sacred[t] = 0
	for i in _tiles_within(world, home[t], field_far(t)):
		match world.structure[i]:
			WorldData.Structure.WATERMILL, WorldData.Structure.WINDMILL, WorldData.Structure.HORSE_MILL:
				_mills[t] += 1
			WorldData.Structure.SAWMILL:
				_trade_mills[t] |= 1 << Artisans.Trade.CARPENTER
			WorldData.Structure.FULLING_MILL:
				_trade_mills[t] |= 1 << Artisans.Trade.WEAVER
			WorldData.Structure.HAMMER_MILL:
				_trade_mills[t] |= 1 << Artisans.Trade.SMITH
			WorldData.Structure.BRICKWORKS:
				_kilns[t] = 1
			WorldData.Structure.OIL_PRESS:
				_press[t] = 1
			WorldData.Structure.STONES:
				_sacred[t] = 1
	_dock[t] = -1
	for i in _harbours[t]:
		if world.structure[i] == WorldData.Structure.DOCK:
			_dock[t] = i
			break
	_pens[t] = -1
	_shrine[t] = 0
	_decorations[t] = 0
	_clear_temple(t)
	_smelters[t] = -1
	_keep[t] = 0
	_inns[t] = 0
	_inn[t] = -1
	_workshops[t] = 0
	_works[t] = 0
	for k in range(t * Artisans.Trade.size(), (t + 1) * Artisans.Trade.size()):
		_workshop[k] = -1
	var walls := Walls.survey(world, t)
	_wall_level[t] = walls.x
	_breached[t] = walls.y
	_wall_ring[t] = walls.z
	_dwelling_fuel[t] = 0.0
	for i in _tiles_within(world, home[t], TownPlans.yard_far(self, t)):  # In its rings or its yards.
		match world.structure[i]:
			WorldData.Structure.PEN:
				if _pens[t] < 0:
					_pens[t] = i
			WorldData.Structure.SMELTER:
				if _smelters[t] < 0:
					_smelters[t] = i
	for i in _tiles_within(world, home[t], TownPlans.yard_far(self, t)):  # Its homes, in its rings or among its fields.
		var households: int = Humans.HOUSEHOLDS.get(world.structure[i], 0)
		if households > 0:
			_huts[t] += households
			_dwelling_fuel[t] += households * float(Humans.DWELLING_FUEL[world.structure[i]])
	for i in _tiles_within(world, home[t], radius[t]):
		var built := world.structure[i]
		if Humans.HOUSEHOLDS.has(built):  # A dwelling, sheltering its households.
			continue
		match built:
			WorldData.Structure.KEEP:
				_keep[t] = 1
			WorldData.Structure.SHRINE:
				_shrine[t] = 1
			WorldData.Structure.FOUNTAIN, WorldData.Structure.STATUE, WorldData.Structure.MONUMENT:
				_decorations[t] |= 1 << Decorations.kind_of(world.structure[i])
			WorldData.Structure.TEMPLE, WorldData.Structure.STONE_TEMPLE, WorldData.Structure.GREAT_TEMPLE:
				var stage := TEMPLES.find(world.structure[i]) + 1
				if stage > _temple[t]:
					_temple[t] = stage
					_temple_at[t] = i
			WorldData.Structure.INN:
				_inns[t] += 1
				if _inn[t] < 0:
					_inn[t] = i
			_:
				var trade := Artisans.trade_of(world.structure[i])
				if trade >= 0:  # Its artisans live there too.
					_huts[t] += 1
					_dwelling_fuel[t] += Artisans.HOME_FUEL
					_workshops[t] += 1
					if Artisans.is_works(world.structure[i]):
						_works[t] += 1
					if _workshop[t * Artisans.Trade.size() + trade] < 0:
						_workshop[t * Artisans.Trade.size() + trade] = i
	# Its temple's modules are what stands beside it (Modules), within its rings or just past them.
	if _temple_at[t] >= 0:
		for i in _around(world, _temple_at[t]):
			var module := Modules.kind_of(world.structure[i])
			if module < 0:
				continue
			_modules[t * Modules.Kind.size() + module] += 1
			if module == Modules.Kind.PRIESTS_HOUSE:
				_huts[t] += 1  # Its priests' household lives there.
				_dwelling_fuel[t] += Humans.STONE_TIMBER_HOUSE_FUEL
	_give_homes(world, t)  # What's standing decides who lives where (People.home).


## The dwellings of town `t` that shelter households (Towns.DWELLINGS), nearest its fire
## first: as far out as its yards reach, for a longhouse town's homes among its fields
## (TownPlans.home_spot).
func _dwellings(world: WorldData, t: int) -> PackedInt32Array:
	var found := PackedInt32Array()
	for i in _tiles_within(world, home[t], TownPlans.yard_far(self, t)):
		if _is_dwelling(world.structure[i]):
			found.append(i)
	return found


## Gives town `t`'s people homes of their own (People.home): each of its dwellings in turn,
## nearest its fire first, takes in as many of its households' people as it shelters —
## Humans.HOUSEHOLDS households of Humans.PEOPLE_PER_TENT — of the people who live by the
## town's fire and have no home of their own yet; and those left without one go on living by
## the fire. Anyone whose home has gone (burned, or taken for something else) goes back to the
## fire too. Called whenever a town's buildings change.
func _give_homes(world: WorldData, t: int) -> void:
	if not give_homes:
		return  # A measurement comparing against the world before homes of their own.
	var folk := world.people
	var spots := _dwellings(world, t)
	var spot := 0
	var homeless := PackedInt32Array()
	for i in folk.members(t):
		var at: int = folk.home[i]
		if at >= 0 and _is_dwelling(world.structure[at]):
			continue  # They have a home of their own still.
		folk.home[i] = -1
		homeless.append(i)
	while spot < spots.size() and not homeless.is_empty():
		var shelters: int = Humans.HOUSEHOLDS.get(world.structure[spots[spot]], 0) * Humans.PEOPLE_PER_TENT
		while shelters > 0 and not homeless.is_empty():
			folk.home[homeless[homeless.size() - 1]] = spots[spot]
			homeless.remove_at(homeless.size() - 1)
			shelters -= 1
		spot += 1


## How many of a kind of building stand in a town's camp (what stands in its yards,
## TownPlans.YARD_KINDS, as far as they reach; and what stands among its fields, FAR, as far out
## as they reach).
func _count(world: WorldData, t: int, kind: int) -> int:
	return _find(world, t, kind).size()


## Where the buildings of a kind that _count counts stand, nearest the fire first.
func _find(world: WorldData, t: int, kind: int) -> PackedInt32Array:
	var found := PackedInt32Array()
	var reach := field_far(t) if kind in FAR else (TownPlans.yard_far(self, t) if kind in TownPlans.YARD_KINDS
			else radius[t])
	for i in _tiles_within(world, home[t], reach):
		if world.structure[i] == kind:
			found.append(i)
	return found


# --- Camps ---------------------------------------------------------------------------------

## Puts up a camp: a fire at its home, and a shelter for every PEOPLE_PER_TENT of its people
## (at least one, at most MAX_TENTS) on the tiles around it: its huts, and tents for the
## rest.
func _pitch_camp(world: WorldData, t: int) -> void:
	var at := home[t]
	if world.structure[at] != WorldData.Structure.CAMPFIRE:
		world.structure[at] = WorldData.Structure.CAMPFIRE
		world.changed_tiles.append(at)
	var tents := maxi(_shelters_needed(t) - _huts[t], 0)
	var first := hash([at, "tents"]) % 6
	for k in 6:
		var next := world.neighbour_table[at * 6 + (first + k) % 6]
		if next < 0 or world.structure[next] == WorldData.Structure.HUT or world.structure[next] == WorldData.Structure.SITE:
			continue
		var wanted := tents > 0 and _open(world, next)
		if wanted:
			tents -= 1
		var structure := WorldData.Structure.TENT if wanted else WorldData.Structure.NONE
		if world.structure[next] != structure and (wanted or world.structure[next] == WorldData.Structure.TENT):
			world.structure[next] = structure
			world.changed_tiles.append(next)


## Whether another town's yards reach tile `at` (TownPlans.yard_far), so it would take on what
## stands there that town `t` leaves.
func _in_yards_of_other(world: WorldData, t: int, at: int) -> bool:
	for o in culture.size():
		if o != t and culture[o] >= 0 and PathFinder.distance(world, home[o], at) <= TownPlans.yard_far(self, o):
			return true
	return false


## Whether another town's fields reach tile `at` (as far as field_far), so it would take on a
## mill or dock there that town `t` leaves.
func _kept_by_other(world: WorldData, t: int, at: int) -> bool:
	for o in culture.size():
		if o != t and culture[o] >= 0 and PathFinder.distance(world, home[o], at) <= field_far(o):
			return true
	return false


## The shelters a town wants: one for every Humans.PEOPLE_PER_TENT of its people (at least
## one), and a band or homestead at most Humans.MAX_TENTS (the tiles round its fire).
func _shelters_needed(t: int) -> int:
	var needed := maxi(ceili(size[t] / float(Humans.PEOPLE_PER_TENT)), 1)
	return needed if settled[t] == 2 else mini(needed, Humans.MAX_TENTS)


## Takes a camp down: its fire, tents and anything it built, and any building going up.
## Tents are packed up, fires go out, and pens, clamps and gardens are left to the weeds; its
## buildings (DAMAGED's, REPAIRED's and LASTING) are left to fall into ruin, each remembering
## what it was and the look it was built in (BuildingStyles.remember), and so are those in its
## yards (TownPlans), and its mills and docks out among its fields, unless another town's
## fields reach them, which takes them on. Standing stones and its temple's sacred place stand
## on (LEFT_STANDING).
func _strike_camp(world: WorldData, t: int) -> void:
	var look := BuildingStyles.look_of_town(world, t)
	for tile in _tiles_within(world, home[t], field_far(t)):
		var built := world.structure[tile]
		if built == WorldData.Structure.NONE or built == WorldData.Structure.RUIN or LEFT_STANDING.has(built):
			continue
		var lasting := DAMAGED.has(built) or REPAIRED.has(built) or LASTING.has(built)
		var distance := PathFinder.distance(world, home[t], tile)
		if distance > radius[t]:
			if distance <= TownPlans.yard_far(self, t) and built in TownPlans.YARD_KINDS:
				if _in_yards_of_other(world, t, tile):
					continue  # Another town's yards reach it, which takes it on.
			elif not (lasting and (FAR_LASTING.has(built) or Modules.kind_of(built) >= 0 or Tombs.is_tomb(built))) \
					or _kept_by_other(world, t, tile):
				continue  # Fields and what stands among them go on as they are.
		if lasting:
			BuildingStyles.remember(world, tile, built, look)
		world.structure[tile] = WorldData.Structure.RUIN if lasting else WorldData.Structure.NONE
		world.changed_tiles.append(tile)
	for k in range(site_tile.size() - 1, -1, -1):
		if site_town[k] == t:
			var site := site_tile[k]
			if world.structure[site] == WorldData.Structure.SITE or world.structure[site] == WorldData.Structure.SHIP:
				world.structure[site] = WorldData.Structure.NONE  # (Out among its fields, or by the water.)
				world.changed_tiles.append(site)
			_remove_site(k)
	Walls.ruin(world, t)  # Left to fall down.
	_huts[t] = 0
	_pits[t] = 0
	_pens[t] = -1
	_barns[t] = 0
	_barn_at[t] = PackedInt32Array()
	_mills[t] = 0
	_kilns[t] = 0
	_press[t] = 0
	_trade_mills[t] = 0
	_works[t] = 0
	_dock[t] = -1
	_shrine[t] = 0
	_decorations[t] = 0
	_clear_temple(t)
	_smelters[t] = -1
	_wall_level[t] = 0
	_breached[t] = 0
	_wall_ring[t] = 0
	walls_since[t] = 0
	_keep[t] = 0
	_workshops[t] = 0
	for k in range(t * Artisans.Trade.size(), (t + 1) * Artisans.Trade.size()):
		_workshop[k] = -1
	_planned[t] = WorldData.Structure.NONE


## A good place for a camp near `near` (between `closest` and `furthest` tiles from it), or
## anywhere when `near` is -1, at least `spacing` tiles from `camps`. Of the first few good
## places found it picks the one with the most food around; or, for a party of `party` people
## leaving town `founding` to make a home of their own, of the first Humans.FOUNDING_SITES the
## one worth most to them (_site_worth), and what they chose it for goes in _founding_why
## (Founding.LAND for any other camp). Without `boats`, it must be on the same stretch of land as `near`. -1 if there's none.
func _find_site(world: WorldData, rng: RandomNumberGenerator, near: int, closest: int, furthest: int,
		camps: PackedInt32Array, spacing: int, day: int, water := Humans.WATER_RANGE, boats := false,
		founding := -1, party := 0) -> int:
	var regions := world.ensure_regions()
	var best := -1
	var best_worth := -1.0
	var found := 0
	var sites := 6
	var friends := PackedInt32Array()
	_founding_why = Founding.LAND
	if founding >= 0:
		sites = Humans.FOUNDING_SITES
		friends = _trading_homes(world, founding, day)
	var origin := HexGrid.center(world.cell_of(near)) if near >= 0 else Vector2.ZERO
	for attempt in 300:
		var spot: int
		if near < 0:
			spot = rng.randi_range(0, world.terrain.size() - 1)
		else:
			var distance := rng.randf_range(closest, furthest)
			var cell := HexGrid.cell_at(origin + Vector2.from_angle(rng.randf() * TAU) * distance * HexGrid.WIDTH)
			if not world.has_cell(cell):
				continue
			spot = world.index_of(cell)
		if not _good_camp(world, spot, water) or _near_any(world, camps, spot, spacing):
			continue
		if near >= 0 and not boats and regions[spot] != regions[near]:
			continue  # Across the water, and no boats to get there.
		if founding >= 0:
			var worth := _site_worth(world, founding, spot, day, party, friends)
			if worth[0] > best_worth:
				best_worth = worth[0]
				best = spot
				_founding_why = int(worth[1])
		else:
			var around := _food_around(world, spot, day)
			if around > best_worth:
				best_worth = around
				best = spot
		found += 1
		if found >= sites:
			break
	return best


## What a place is worth to a party of `party` people leaving town `t` to make a home there
## (Humans.FOUNDING_SITES): its food first, and only with food enough what its land offers and
## the ease of trading there, with `friends` the camps of the towns they could trade with
## (_trading_homes). Returns [its worth, the Founding they'd settle there for, its food (a
## share of what the party needs), what its land offers (the sum of the four shares at the
## end), the ease of trading there (as their ways weigh it), whether it's an oasis (1) or not
## (0), and its shares of timber, stone, clay and soil]. What it's chosen for is the best of
## timber, stone, clay, soil and trade, if one is at least Humans.FOUNDING_STANDS_OUT.
@warning_ignore("integer_division")
func _site_worth(world: WorldData, t: int, at: int, day: int, party: int, friends: PackedInt32Array) -> PackedFloat64Array:
	var food_share := minf(_food_around(world, at, day) / maxf(Humans.SETTLE_FOOD * party, 1.0), Humans.FOOD_ENOUGH)
	# What the land offers a village, and the water about, straight from the table of tiles
	# around a tile (_disks), nearest first.
	var regions := world.ensure_regions()
	var region := regions[at]
	var w := world.size.x
	var h := world.size.y
	var cy := at / w
	var cx := at - cy * w
	var disk := _disks[cy & 1]
	var reach := maxi(Humans.WOOD_RANGE, Humans.OASIS_REACH)
	var trees := 0
	var stones := 0
	var clays := 0
	var soil := 0.0
	var water := 0
	var road := false
	for k in range(0, disk.size(), 3):
		var steps := disk[k + 2]
		if steps > reach:
			break
		var x := cx + disk[k]
		var y := cy + disk[k + 1]
		if x < 0 or y < 0 or x >= w or y >= h:
			continue
		var i := y * w + x
		var ground := world.terrain[i]
		if ground == WorldData.Terrain.SHALLOW_WATER or ground == WorldData.Terrain.DEEP_WATER:
			if steps <= Humans.OASIS_REACH:
				water += 1
			continue
		if steps > Humans.WOOD_RANGE or regions[i] != region:
			continue  # Out of reach, or across the water.
		if Plants.IS_TREE[world.vegetation[i]] == 1:
			trees += 1
		if ground == WorldData.Terrain.HILLS or ground == WorldData.Terrain.MOUNTAIN or ground == WorldData.Terrain.GRAVEL:
			stones += 1
		if steps <= Humans.ROAD_NEAR and world.roads[i] != 0:
			road = true
		if steps > Humans.FORAGE_RANGE:
			continue
		if world.wildlife.water_distance[i] == 1 and (ground == WorldData.Terrain.DIRT or ground == WorldData.Terrain.GRASS):
			clays += 1
		if sowable(world, i):
			soil += world.fertility[i]
	var shares := PackedFloat64Array([minf(trees / float(Humans.TIMBER_WANTED), 1.0),
			minf(stones / float(Humans.STONE_PLENTY), 1.0), minf(clays / float(Humans.CLAY_WANTED), 1.0),
			minf(soil / Humans.SOIL_WANTED, 1.0)])
	var land := shares[0] + shares[1] + shares[2] + shares[3]
	# The ease of trading: the towns within reach, but not so near they'd be rivals for its land
	# (Humans.RIVAL_RANGE), the nearer counting more (as traders choose: Diplomacy._trade); a
	# road going by; and an oasis on the way between towns.
	var partners := 0.0
	var in_range := 0
	for camp in friends:
		var distance := PathFinder.distance(world, at, camp)
		if distance > Humans.RIVAL_RANGE and distance <= Diplomacy.TRADE_RANGE:
			partners += 1.0 / (1.0 + distance / 20.0)
			in_range += 1
	var oasis := in_range >= 2 and water <= Humans.OASIS_WATER
	var trade := (minf(partners / Humans.PARTNERS_FULL, 1.0) + (Humans.ROAD_SITE if road else 0.0)
			+ (Humans.OASIS_SITE if oasis else 0.0)) * Leanings.ready(world, t, Leanings.Choice.SETTLE_TRADE)
	# Food first: only a place with food enough is weighed for the rest, and one without is
	# worth less than any that has it, the less the less food.
	var worth := food_share
	if food_share >= Humans.FOOD_ENOUGH:
		worth = Humans.FOOD_ENOUGH * (1.0 + Humans.RESOURCES * land + Humans.TRADE_SITE * trade)
	var why: int = Founding.LAND
	var best := Humans.FOUNDING_STANDS_OUT
	if trade >= best:
		why = Founding.OASIS if oasis else Founding.TRADE
		best = trade
	for k in shares.size():
		if shares[k] > best:
			why = Founding.TIMBER + k
			best = shares[k]
	return PackedFloat64Array([worth, why, food_share, land, trade, 1.0 if oasis else 0.0]) + shares


## The camps of the towns `t` could trade with (Diplomacy._trade): its own, and those of the
## towns it knows and isn't at war with, that it and they each like well enough.
func _trading_homes(world: WorldData, t: int, day: int) -> PackedInt32Array:
	var relations := world.relations
	var homes := PackedInt32Array([home[t]])
	for o in relations.acquaintances(t):
		if culture[o] >= 0 and not relations.at_war(t, o) \
				and relations.affinity(world, t, o, day) >= Diplomacy.TRADE_AFFINITY \
				and relations.affinity(world, o, t, day) >= Diplomacy.TRADE_AFFINITY:
			homes.append(home[o])
	return homes


## Whether a camp at `at` is at an oasis: its water the only water for a day's walk, no more
## than Humans.OASIS_WATER tiles of it within OASIS_REACH.
static func is_oasis(world: WorldData, at: int) -> bool:
	var water := 0
	for i in _tiles_within(world, at, Humans.OASIS_REACH):
		var ground := world.terrain[i]
		if ground == WorldData.Terrain.SHALLOW_WATER or ground == WorldData.Terrain.DEEP_WATER:
			water += 1
			if water > Humans.OASIS_WATER:
				return false
	return true


## The towns `t` trades with regularly (a Relations.Reason.TRADED tie of Humans.HUB_TIE or
## more), the closest ties first.
func regular_partners(world: WorldData, t: int, day: int) -> PackedInt32Array:
	var relations := world.relations
	var ties := []
	for o in relations.acquaintances(t):
		if culture[o] >= 0:
			var tie := relations.value(t, o, Relations.Reason.TRADED, day)
			if tie >= Humans.HUB_TIE:
				ties.append([tie, o])
	ties.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0] or (a[0] == b[0] and a[1] < b[1]))
	var partners := PackedInt32Array()
	for entry: Array in ties:
		partners.append(entry[1])
	return partners


## Whether a town is a trading hub (Humans.HUB_PARTNERS).
func is_hub(t: int) -> bool:
	return hub[t] == 1


## Once a year a settled town that trades regularly with Humans.HUB_PARTNERS towns or more, and
## with as many as any of them does (the busiest market among them), becomes a trading hub, and
## the chronicle tells of it; at an oasis, OASIS_PARTNERS are enough, whoever else they trade
## with. One stays a hub until it has HUB_KEEP fewer partners than it needed, or one of them
## trades with HUB_KEEP more towns than it does.
func _weigh_hub(world: WorldData, t: int, day: int) -> void:
	if not settled[t]:
		hub[t] = 0
		return
	var partners := regular_partners(world, t, day)
	var oasis := is_oasis(world, home[t])
	var needed := Humans.OASIS_PARTNERS if oasis else Humans.HUB_PARTNERS
	var busiest := 0  # The most towns any of its partners trades with regularly.
	if not oasis and partners.size() >= needed - Humans.HUB_KEEP:
		for o in partners:
			busiest = maxi(busiest, regular_partners(world, o, day).size())
	if hub[t] == 1:
		if partners.size() < needed - Humans.HUB_KEEP or busiest >= partners.size() + Humans.HUB_KEEP:
			hub[t] = 0
		return
	if partners.size() < needed or busiest > partners.size():
		return
	hub[t] = 1
	var names := PackedStringArray()
	for o in partners:
		names.append(town_name[o])
	world.chronicle.add(day, Chronicle.Kind.TRADE, "%s became a trading hub, trading with %s." % [
			("The oasis of " + town_name[t]) if oasis else town_name[t], _list(names)], t)


## The tiles of the land (WorldData.regions) that tile `i` is on, or of all the land for -1.
func _land_size(world: WorldData, i: int) -> int:
	var regions := world.ensure_regions()
	if i >= 0:
		return world.region_sizes[regions[i]] if regions[i] >= 0 else 0
	var land := 0
	for tiles in world.region_sizes:
		land += tiles
	return land


## On a map of several great lands (continents, or big islands: each at least
## Humans.GREAT_LAND of the map's land), a tile on the biggest no people has yet settled
## (`homelands`); -1 if every one has a people, or there's only one.
func _unsettled_land(world: WorldData, rng: RandomNumberGenerator, homelands: PackedInt32Array) -> int:
	var regions := world.ensure_regions()
	var sizes := world.region_sizes
	var land := _land_size(world, -1)
	var great := []
	for r in sizes.size():
		if sizes[r] >= Humans.GREAT_LAND * land:
			great.append(r)
	if great.size() < 2:
		return -1
	for home in homelands:
		great.erase(regions[home])
	if great.is_empty():
		return -1
	great.sort_custom(func(a: int, b: int) -> bool: return sizes[a] > sizes[b])
	for attempt in 2000:
		var spot := rng.randi_range(0, regions.size() - 1)
		if regions[spot] == great[0]:
			return spot
	return -1


## Whether a tile suits a camp: open dry ground within `water` steps of water to drink,
## with room around it for tents.
func _good_camp(world: WorldData, i: int, water := Humans.WATER_RANGE) -> bool:
	if water <= Humans.WATER_RANGE:
		water = mini(water, water_range(world, i))  # Streams shrink back in a drought.
	if not _open(world, i) or world.wildlife.water_distance[i] > water or world.wildlife.water_distance[i] == 0:
		return false
	var room := 0
	for next in _around(world, i):
		if _open(world, next):
			room += 1
	return room >= 3


## Open ground: walkable land without trees, crops or a camp on it.
static func _open(world: WorldData, i: int) -> bool:
	var ground := world.terrain[i]
	return (ground == WorldData.Terrain.GRASS or ground == WorldData.Terrain.HILLS or ground == WorldData.Terrain.DIRT
			or ground == WorldData.Terrain.SAND or ground == WorldData.Terrain.GRAVEL) \
			and Plants.IS_TREE[world.vegetation[i]] == 0 and Plants.IS_FOOD[world.vegetation[i]] == 0 \
			and (world.structure[i] == WorldData.Structure.NONE or world.structure[i] == WorldData.Structure.TENT) \
			and world.roads[i] == 0


## The food within FORAGE_RANGE of a tile, in days: forage people can eat, wild food (ripe
## now or later this year) and fish. It looks at every third tile and counts each for three,
## which is near enough and three times as quick.
@warning_ignore("integer_division")
func _food_around(world: WorldData, at: int, day: int) -> float:
	var total := 0.0
	var month := (day / WorldData.DAYS_PER_MONTH) % WorldData.MONTHS_PER_YEAR
	var tiles := _tiles_within(world, at, Humans.FORAGE_RANGE)
	for k in range(0, tiles.size(), 3):
		var i := tiles[k]
		var plants := world.vegetation[i]
		var ground := world.terrain[i]
		if ground == WorldData.Terrain.SHALLOW_WATER or ground == WorldData.Terrain.DEEP_WATER:
			total += People.fish_in(world, i, day) * 0.5  # Only some of the water is in reach.
		elif Plants.IS_FOOD[plants] == 1 and ground != WorldData.Terrain.FARMLAND:
			var ripe: Array = Plants.FOOD[plants].ripe
			if month <= ripe[1]:
				var stock := world.food[i] if month >= ripe[0] else Plants.food_yield(plants, world.fertility[i], false)
				total += stock * Humans.WILD_FOOD_DAYS
		total += People.forage_at(world, i, day)
	return total * 3.0


## Finds the places near a town's camp worth working (see _gather, _shore, _forage,
## _trees and the rest): those on its own stretch of land (WorldData.regions), which its
## people can walk to, and the water its fishers can paddle out on.
func _find_places(world: WorldData, t: int) -> void:
	var gather := PackedInt32Array()
	var shore := PackedInt32Array()
	var forage := PackedInt32Array()
	var trees := PackedInt32Array()
	var stones := PackedInt32Array()
	var clays := PackedInt32Array()
	var fields := PackedInt32Array()
	var field_sites := PackedInt32Array()
	var waters := PackedInt32Array()
	var farms := knows(t, Knowledge.Tech.GARDENS)
	var near := field_near(t)
	var far := field_far(t)
	var plant_spots := PackedInt32Array()
	var foresters := settled[t] > 0 and knows(t, Knowledge.Tech.FORESTRY)
	var burn_sites := PackedInt32Array()
	var burners := knows(t, Knowledge.Tech.CHARCOAL)
	var harbours := PackedInt32Array()
	var seafaring := settled[t] > 0 and knows(t, Knowledge.Tech.PLANK_BOATS)
	var near_camps := PackedInt32Array()
	if foresters:
		for o in culture.size():
			if o != t and culture[o] >= 0 and PathFinder.distance(world, home[t], home[o]) <= Humans.WOOD_RANGE + FIELD_LINE:
				near_camps.append(home[o])
	_near_camps[t] = near_camps
	# Straight from the table of tiles around a tile (_disks), nearest first, out to where
	# the band fetches wood; food comes from nearer.
	var at := home[t]
	var w := world.size.x
	var h := world.size.y
	var cy := at / w
	var cx := at - cy * w
	var regions := world.ensure_regions()
	var region := regions[at]
	var disk := _disks[cy & 1]
	for k in range(0, disk.size(), 3):
		var steps := disk[k + 2]
		if steps > Humans.WOOD_RANGE:
			break
		var x := cx + disk[k]
		var y := cy + disk[k + 1]
		if x < 0 or y < 0 or x >= w or y >= h:
			continue
		var i := y * w + x
		var ground := world.terrain[i]
		if ground == WorldData.Terrain.SHALLOW_WATER or ground == WorldData.Terrain.DEEP_WATER:
			if steps <= Humans.BOAT_FISH_RANGE:
				waters.append(i)  # For fishers in canoes, who carry them overland to other water.
			continue
		if regions[i] != region:
			continue  # Across the water, or impassable: out of reach on foot.
		var plants := world.vegetation[i]
		if Plants.IS_TREE[plants] == 1:
			trees.append(i)
			if burners and steps > far:
				burn_sites.append(i)
		elif foresters and steps > FIELD_LINE and _plantable(world, t, i, steps):
			plant_spots.append(i)
		if ground == WorldData.Terrain.HILLS or ground == WorldData.Terrain.MOUNTAIN or ground == WorldData.Terrain.GRAVEL:
			stones.append(i)  # Quarried as far out as wood is cut.
		if steps >= near and steps <= far:
			var built := world.structure[i]
			if ground == WorldData.Terrain.FARMLAND and (built == WorldData.Structure.NONE
					or built == WorldData.Structure.GARDEN):
				fields.append(i)
			elif farms and sowable(world, i) and world.roads[i] == 0:
				field_sites.append(i)
		if seafaring and steps <= far and world.wildlife.water_distance[i] == 1 and _open_water_beside(world, i) >= 0:
			harbours.append(i)
		if steps > Humans.FORAGE_RANGE:
			continue
		if Plants.IS_FOOD[plants] == 1 and ground != WorldData.Terrain.FARMLAND:
			gather.append(i)
		if Humans.FORAGE[plants] > 0.1:
			forage.append(i)
		if world.wildlife.water_distance[i] == 1:
			shore.append(i)
			if ground == WorldData.Terrain.DIRT or ground == WorldData.Terrain.GRASS:
				clays.append(i)
	_gather[t] = gather
	_fields[t] = fields
	_field_sites[t] = field_sites
	_waters[t] = waters
	_shore[t] = shore
	_forage[t] = forage
	_trees[t] = trees
	_plant_spots[t] = plant_spots
	_burn_sites[t] = burn_sites
	_harbours[t] = harbours
	_stones[t] = stones
	_clays[t] = clays
	_ores[t] = _ore_in_reach(world, t, region) if metal_grade(t) > 0 else PackedInt32Array()
	var spare := 0.0
	for i in trees:
		spare += People.deadwood(world, i)
	_deadwood[t] = spare
	_felling[t] = 1 if (settled[t] or knows(t, Knowledge.Tech.AXES)) and spare < Humans.FELL_BELOW * size[t] else 0
	var scarce := 1.0 - minf(trees.size() / float(maxi(size[t], 1)), 1.0)
	_wood_share[t] = 1.0 - (Humans.VILLAGE_BRUSH + Humans.VILLAGE_SCARCE_BRUSH * scarce if settled[t] == 2
			else Humans.BRUSH + Humans.SCARCE_BRUSH * scarce)


## Whether a town fells standing trees, having little deadwood left (Humans.FELL_BELOW).
func is_felling(t: int) -> bool:
	return _felling[t] == 1


## The tiles with ore a town's miners can walk to, within Humans.MINE_RANGE of its camp, from
## the world's list of them (WorldData.ore_tiles, in order), nearest first. Only the part of
## the list in the rows within reach is looked at.
@warning_ignore("integer_division")
func _ore_in_reach(world: WorldData, t: int, region: int) -> PackedInt32Array:
	var regions := world.ensure_regions()
	var listed := world.ensure_ore_tiles()
	var w := world.size.x
	var row := home[t] / w
	var first := listed.bsearch(maxi(row - Humans.MINE_RANGE, 0) * w)
	var last := listed.bsearch(mini(row + Humans.MINE_RANGE + 1, world.size.y) * w)
	var by_distance := []
	for k in range(first, last):
		var i := listed[k]
		if world.ore[i] == WorldData.Ore.NONE or regions[i] != region:
			continue
		var steps := PathFinder.distance(world, home[t], i)
		if steps <= Humans.MINE_RANGE:
			by_distance.append(Vector2i(steps, i))
	by_distance.sort()
	var ores := PackedInt32Array()
	for entry: Vector2i in by_distance:
		ores.append(entry.y)
	return ores


# --- Helpers ---------------------------------------------------------------------------------

func _new_town(world: WorldData, people: int, at: int, day: int, from: int, name_seed: int) -> int:
	var t := culture.find(-1)
	if t < 0:
		t = culture.size()
		town_name.append("")
		culture.append(people)
		home.append(at)
		founded.append(day)
		parent.append(from)
		founded_for.append(Founding.LAND)
		hub.append(0)
		food.append(0.0)
		wood.append(0.0)
		ration.append(1.0)
		stone.append(0.0)
		clay.append(0.0)
		charcoal.append(0.0)
		tallow.append(0.0)
		oil.append(0.0)
		_light.append(0.0)
		_burn_sites.append(PackedInt32Array())
		settled.append(0)
		overlord.append(-1)
		kingdom_since.append(-1)
		realm_id.append(-1)
		forgotten.append(0)
		forgotten_more.append(0)
		radius.append(BASE_RADIUS)
		known.append(0)
		known_more.append(0)
		made.append(0)
		craft_kind.append(NO_TOOL)
		craft_work.append(0.0)
		for kind in Items.Kind.size():
			items.append(0)
			in_use.append(0)
			metal_items.append(0)
			metal_in_use.append(0)
		for metal in 3:
			metals.append(0.0)
		craft_metal.append(0)
		gold.append(0.0)
		silver.append(0.0)
		found.append(0)
		for tech in Knowledge.Tech.size():
			lessons.append(0.0)
		size.append(0)
		children.append(0)
		men.append(0)
		_gather.append(PackedInt32Array())
		_shore.append(PackedInt32Array())
		_forage.append(PackedInt32Array())
		_trees.append(PackedInt32Array())
		_plant_spots.append(PackedInt32Array())
		_near_camps.append(PackedInt32Array())
		_stones.append(PackedInt32Array())
		_clays.append(PackedInt32Array())
		_fields.append(PackedInt32Array())
		_field_sites.append(PackedInt32Array())
		_waters.append(PackedInt32Array())
		_ores.append(PackedInt32Array())
		_felling.append(0)
		_deadwood.append(0.0)
		_wood_share.append(1.0)
		_dwelling_fuel.append(0.0)
		_smelters.append(-1)
		_mine_for.append(0)
		_short_metal.append(0)
		at_war.append(0)
		for list: Variant in [_wall_level, _breached, _keep, besieged, vassal_count, _wall_ring]:
			list.append(0)
		walls_since.append(0)
		raided.append(0)
		_huts.append(0)
		_pits.append(0)
		_wells.append(0)
		_pens.append(-1)
		_barns.append(0)
		_barn_at.append(PackedInt32Array())
		_mills.append(0)
		for list: Variant in [_kilns, _press, _trade_mills, _works]:
			list.append(0)
		_harbours.append(PackedInt32Array())
		_dock.append(-1)
		_livestock.append(0)
		_oxen.append(0)
		_horses.append(0)
		_taming.append(Species.NONE)
		_taming_sex.append(2)
		_tame_sent.append(-Humans.TAME_EVERY)
		for list: Variant in [leader, ruling_house, shaman, faith, disease, tomb_owed]:
			list.append(-1)
		for list: Variant in [leader_born, leader_since, shaman_born, outbreak_began, outbreak_dead, sick_count]:
			list.append(0)
		legitimacy.append(Leaders.BASE_LEGITIMACY[0])
		for list: Variant in [unrest, out_of_work]:
			list.append(0.0)
		cheer.append(Unrest.FIRESIDE_CHEER)
		feasted.append(Unrest.NEVER)
		for k in Arms.KINDS.size():
			arms_skill.append(Arms.START)
			arms_quality.append(Arms.START)
		arms_renown.append(0)
		for list: Variant in [asks, idle_asks, inn_shifts, _inns, _inn_today, _workshops, _shop_today]:
			list.append(0)
		_inn.append(-1)
		_inn_day.append(-1)
		_shop_day.append(-1)
		for k in Artisans.Trade.size():
			goods.append(0.0)
			_workshop.append(-1)
		_shrine.append(0)
		_decorations.append(0)
		_temple.append(0)
		_temple_at.append(-1)
		for k in Modules.Kind.size():
			_modules.append(0)
		_sacred.append(0)
		learn_rate.append(1.0)
		late_leader.append("")
		_shortest.append(NO_TOOL)
		_planned.append(WorldData.Structure.NONE)
	else:
		culture[t] = people
		home[t] = at
		founded[t] = day
		parent[t] = from
		founded_for[t] = Founding.LAND
		hub[t] = 0
		food[t] = 0.0
		wood[t] = 0.0
		ration[t] = 1.0
		stone[t] = 0.0
		clay[t] = 0.0
		charcoal[t] = 0.0
		tallow[t] = 0.0
		oil[t] = 0.0
		_light[t] = 0.0
		settled[t] = 0
		overlord[t] = -1
		kingdom_since[t] = -1
		realm_id[t] = -1
		forgotten[t] = 0
		forgotten_more[t] = 0
		radius[t] = BASE_RADIUS
		known[t] = 0
		known_more[t] = 0
		made[t] = 0
		craft_kind[t] = NO_TOOL
		craft_work[t] = 0.0
		for kind in Items.Kind.size():
			items[t * Items.Kind.size() + kind] = 0
			in_use[t * Items.Kind.size() + kind] = 0
			metal_items[t * Items.Kind.size() + kind] = 0
			metal_in_use[t * Items.Kind.size() + kind] = 0
		for metal in 3:
			metals[t * 3 + metal] = 0.0
		craft_metal[t] = 0
		gold[t] = 0.0
		silver[t] = 0.0
		found[t] = 0
		_smelters[t] = -1
		_felling[t] = 0
		_deadwood[t] = 0.0
		_wood_share[t] = 1.0
		_dwelling_fuel[t] = 0.0
		_mine_for[t] = 0
		_short_metal[t] = 0
		at_war[t] = 0
		_wall_level[t] = 0
		_breached[t] = 0
		_wall_ring[t] = 0
		walls_since[t] = 0
		raided[t] = 0
		_keep[t] = 0
		besieged[t] = 0
		vassal_count[t] = 0
		for tech in Knowledge.Tech.size():
			lessons[t * Knowledge.Tech.size() + tech] = 0.0
		size[t] = 0
		children[t] = 0
		men[t] = 0
		_huts[t] = 0
		_pits[t] = 0
		_wells[t] = 0
		_pens[t] = -1
		_barns[t] = 0
		_barn_at[t] = PackedInt32Array()
		_mills[t] = 0
		_kilns[t] = 0
		_press[t] = 0
		_trade_mills[t] = 0
		_works[t] = 0
		_harbours[t] = PackedInt32Array()
		_dock[t] = -1
		_livestock[t] = 0
		unrest[t] = 0.0
		out_of_work[t] = 0.0
		cheer[t] = Unrest.FIRESIDE_CHEER
		feasted[t] = Unrest.NEVER
		for k in Arms.KINDS.size():
			arms_skill[t * Arms.KINDS.size() + k] = Arms.START
			arms_quality[t * Arms.KINDS.size() + k] = Arms.START
		arms_renown[t] = 0
		asks[t] = 0
		idle_asks[t] = 0
		inn_shifts[t] = 0
		_inns[t] = 0
		_inn_today[t] = 0
		_inn[t] = -1
		_inn_day[t] = -1
		_workshops[t] = 0
		_shop_today[t] = 0
		_shop_day[t] = -1
		for k in range(t * Artisans.Trade.size(), (t + 1) * Artisans.Trade.size()):
			goods[k] = 0.0
			_workshop[k] = -1
		_oxen[t] = 0
		_horses[t] = 0
		_taming[t] = Species.NONE
		_taming_sex[t] = 2
		_tame_sent[t] = -Humans.TAME_EVERY
		leader[t] = -1
		ruling_house[t] = -1
		tomb_owed[t] = -1
		shaman[t] = -1
		faith[t] = -1
		leader_born[t] = 0
		leader_since[t] = 0
		shaman_born[t] = 0
		legitimacy[t] = Leaders.BASE_LEGITIMACY[0]
		disease[t] = -1
		outbreak_began[t] = 0
		outbreak_dead[t] = 0
		sick_count[t] = 0
		_shrine[t] = 0
		_decorations[t] = 0
		_clear_temple(t)
		_sacred[t] = 0
		learn_rate[t] = 1.0
		late_leader[t] = ""
		_shortest[t] = NO_TOOL
		_planned[t] = WorldData.Structure.NONE
	town_name[t] = _unique_name(world, people, name_seed)
	_find_places(world, t)
	return t


## A name for a new town of a people, unlike any of its towns' names so far.
func _unique_name(world: WorldData, people: int, name_seed: int) -> String:
	var language := world.cultures.language(people)
	for attempt in 20:
		var name := language.place_name(name_seed + attempt * 101)
		if not name in town_name:
			return name
	return language.place_name(name_seed) + " " + str(culture.size())


## Sends no one to the same place twice within CLAIM_DAYS.
func _claim(place: int, job: Job, day: int) -> Vector2i:
	_claims[place] = day + CLAIM_DAYS
	return Vector2i(job, place)


func _claimed(place: int, day: int) -> bool:
	return _claims.get(place, -1) >= day


## The nearest of a town's `places` (nearest first: see _find_places) that has what `job`
## needs and nobody has been sent to, or -1. A town that's felling (`fell`) takes standing
## trees for wood, not only deadwood.
func _free_place(world: WorldData, places: PackedInt32Array, day: int, job: Job, fell := false) -> int:
	for place in places:
		if _claims.get(place, -1) >= day:
			continue  # Claimed (_claimed).
		if job == Job.WOOD and (world.wood[place] < 1.0 or (not fell and People.deadwood(world, place) < 1.0)):
			continue
		if job == Job.STONE and not (world.terrain[place] == WorldData.Terrain.HILLS
				or world.terrain[place] == WorldData.Terrain.MOUNTAIN or world.terrain[place] == WorldData.Terrain.GRAVEL):
			continue
		return place
	return -1


## The firewood and poles the trees within reach of a town's camp can spare.
func _wood_around(world: WorldData, t: int) -> float:
	var total := 0.0
	for i in _trees[t]:
		total += People.deadwood(world, i)
	return total


## Whether the chronicle has told of `kind` about town `t` within the last year.
static func _told_lately(world: WorldData, kind: Chronicle.Kind, t: int, day: int) -> bool:
	var chronicle := world.chronicle
	for k in range(chronicle.size() - 1, -1, -1):
		if chronicle.days[k] < day - WorldData.DAYS_PER_YEAR:
			return false
		if chronicle.kinds[k] == kind and chronicle.towns[k] == t:
			return true
	return false


## The group of animals most worth hunting within HUNT_RANGE of `at`, or -1.
func _game_near(world: WorldData, at: int) -> int:
	var wildlife := world.wildlife
	var best := -1
	var best_score := 0.0
	for group in wildlife.groups_near(world, at, Humans.HUNT_RANGE):
		var kind := wildlife.herd_species[group]
		if kind == Species.NONE or Humans.GAME_APPEAL[kind] <= 0.0:
			continue
		var there := wildlife.group_position(group)
		if there < 0:
			continue
		var distance := PathFinder.distance(world, at, there)
		if distance > Humans.HUNT_RANGE:
			continue
		var score := Humans.GAME_APPEAL[kind] * sqrt(float(wildlife.herd_size[group])) / (1.0 + 0.15 * distance)
		if score > best_score:
			best_score = score
			best = group
	return best


## The camps of every town but `except`.
func _camps(except: int) -> PackedInt32Array:
	var camps := PackedInt32Array()
	for t in culture.size():
		if t != except and culture[t] >= 0:
			camps.append(home[t])
	return camps


## The tiles within `reach` steps of `center`.
@warning_ignore("integer_division")
## The tiles within `reach` steps of `center`, nearest first.
static func _tiles_within(world: WorldData, center: int, reach: int) -> PackedInt32Array:
	var found := PackedInt32Array()
	var w := world.size.x
	var h := world.size.y
	var cy := center / w
	var cx := center - cy * w
	if reach > DISK_RADIUS:
		for y in range(maxi(cy - reach, 0), mini(cy + reach, h - 1) + 1):
			for x in range(maxi(cx - reach - 1, 0), mini(cx + reach + 1, w - 1) + 1):
				var at := y * w + x
				if PathFinder.distance(world, at, center) <= reach:
					found.append(at)
		return found
	var disk := _disks[cy & 1]
	for k in range(0, disk.size(), 3):
		if disk[k + 2] > reach:
			break
		var x := cx + disk[k]
		var y := cy + disk[k + 1]
		if x >= 0 and y >= 0 and x < w and y < h:
			found.append(y * w + x)
	return found


## Works out _disks when the class is first used.
static func _static_init() -> void:
	for parity in 2:
		var disk := PackedInt32Array()
		var center := Vector2i(2 * DISK_RADIUS, 2 * DISK_RADIUS + parity)
		for steps in DISK_RADIUS + 1:
			for y in range(center.y - steps, center.y + steps + 1):
				for x in range(center.x - steps - 1, center.x + steps + 2):
					if HexGrid.distance(center, Vector2i(x, y)) == steps:
						disk.append_array([x - center.x, y - center.y, steps])
		_disks.append(disk)


static func _around(world: WorldData, at: int) -> PackedInt32Array:
	var found := PackedInt32Array()
	for k in range(at * 6, at * 6 + 6):
		if world.neighbour_table[k] >= 0:
			found.append(world.neighbour_table[k])
	return found


static func _near_any(world: WorldData, spots: PackedInt32Array, i: int, spacing: int) -> bool:
	for spot in spots:
		if PathFinder.distance(world, spot, i) < spacing:
			return true
	return false


## "Ostra, Tamu and Senna"
static func _list(items: PackedStringArray) -> String:
	if items.size() <= 1:
		return "".join(items)
	return ", ".join(items.slice(0, items.size() - 1)) + " and " + items[items.size() - 1]


## A number from 0 to 1 that depends only on the world, the person, the day and what it's for.
static func _roll(world: WorldData, person: int, day: int, what: int) -> float:
	return (hash(person * 2246822519 + day * 3266489917 + what * 668265263 + world.world_seed) % 100000) / 100000.0
