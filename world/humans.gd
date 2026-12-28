class_name Humans
extends RefCounted
## How people live: the numbers behind People and Towns, in one place, as Species holds
## them for the animals. See docs/humans-plan.md for the bigger picture.
##
## All food is counted in days of food for one person. Food the land holds in other units
## (wild food in WorldData.food, forage, fish, meat) is turned into days with the
## *_DAYS numbers below.

## The ground people can walk on, as bits of WorldData.Terrain: all land but impassable
## mountains, and shallow water, which they wade. Deep water needs a boat: BOAT_ACCESS is
## where someone carrying one (or ferried in their town's boats) can go.
const ACCESS := (1 << WorldData.Terrain.GRASS | 1 << WorldData.Terrain.HILLS | 1 << WorldData.Terrain.MOUNTAIN
		| 1 << WorldData.Terrain.SAND | 1 << WorldData.Terrain.DIRT | 1 << WorldData.Terrain.GRAVEL
		| 1 << WorldData.Terrain.FARMLAND | 1 << WorldData.Terrain.SHALLOW_WATER)
const BOAT_ACCESS := ACCESS | 1 << WorldData.Terrain.DEEP_WATER


## How much more everyday illness a town of `people` sees, crowded (see CROWDED), with clean
## camps or not.
static func crowding(people: int, clean: bool) -> float:
	var rise := minf(maxf(people - CROWDED, 0.0) / 100.0 * CROWDING, MOST_CROWDED - 1.0)
	return 1.0 + (rise * 0.5 if clean else rise)


static func can_walk(ground: int) -> bool:
	return (ACCESS >> ground) & 1 == 1


# --- A life ----------------------------------------------------------------------------------

## People are children until CHILD_YEARS and elders from ELDER_YEARS. Children help with
## the gathering, foraging, fishing and firewood from WORK_YEARS, but only grown-ups hunt,
## and elders stay about camp. From OLD_YEARS on, old age is a growing risk.
const CHILD_YEARS := 14
const WORK_YEARS := 10
const ELDER_YEARS := 55
const OLD_YEARS := 55
## Chance each month of dying of illness or an accident. Babies (under BABY_YEARS) run
## four times the risk and children twice, and hunger adds HUNGER_RISK.
const MONTHLY_RISK := 0.0012
const BABY_YEARS := 2
const HUNGER_RISK := 0.15
## Women have children from MOTHER_YEARS to LAST_CHILD_YEARS, with BIRTH_CHANCE each month
## while their band is fed (see Towns.is_fed), but none while nursing, for NURSING_MONTHS
## after the last: about one child every four or five years, five or six in all. In a
## village, mothers wean their children sooner, on porridge, and nurse for only
## VILLAGE_NURSING_MONTHS: about one child every three or four years. Each birth risks the
## mother's life: CHILDBIRTH_RISK (docs/humans-plan.md, Phase 9).
const MOTHER_YEARS := 16
const LAST_CHILD_YEARS := 40
const BIRTH_CHANCE := 0.035
const NURSING_MONTHS := 24
const VILLAGE_NURSING_MONTHS := 12
const CHILDBIRTH_RISK := 0.01
## Crowding: everyday illness (MONTHLY_RISK) rises in a town of more than CROWDED people, by
## CROWDING for each hundred more, to at most MOST_CROWDED times; clean camps (a village that
## knows sanitation) halve the rise.
const CROWDED := 100
const CROWDING := 0.5
const MOST_CROWDED := 2.5
## Share of the young born male.
const MALE_SHARE := 0.5

# --- Food --------------------------------------------------------------------------------------

## Days of food a person eats each day; children eat less.
const ADULT_MEAL := 1.0
const CHILD_MEAL := 0.6
## Days of food in a unit of each kind of food the land holds: ripe wild food on a tile
## (WorldData.food), forage (see FORAGE below), and the fish in a stretch of water.
const WILD_FOOD_DAYS := 10.0
const FORAGE_DAYS := 70.0
const FISH_DAYS := 15.0
## How much of each kind of vegetation's forage people can eat (roots, greens, nuts and
## mushrooms rather than grass), by WorldData.Vegetation. Taking it leaves less for the
## grazing animals.
const FORAGE: Array[float] = [0.0, 0.15, 0.3, 0.45, 0.8, 0.4, 0.3, 0.3, 0.3, 0.6]
## The fish a tile of shallow and of deep water holds, in units, and the share of it
## that comes back in a month of the growing season (the same clock as forage).
const SHALLOW_FISH := 0.8
const DEEP_FISH := 1.2
## Days of food a kill of each Species.Kind gives; the young give half.
const MEAT_DAYS: Array[float] = [40.0, 3.0, 2.0, 150.0, 120.0, 15.0]
## A band's stores lose this share of their food each day (they dry and smoke what they
## can).
const SPOILING := 0.005
## With this many days of food a head put by, a band's people stop fetching food, and see
## to other work or rest.
const FULL_STORES := 150.0

# --- Work --------------------------------------------------------------------------------------

## People take a turn every TURN_DAYS days (staggered, so each day a share of them do),
## as the animals do: it keeps thousands of them cheap.
const TURN_DAYS := 2
## Days of food a worker can carry home, and the most they gather in a turn (from the tile
## they're on and the ones around it).
const LOAD := 40.0
const GATHER_PER_TURN := 40.0
## Logs of firewood a worker brings back from a trip (what a town burns: see Fuel, below).
const WOOD_LOAD := 3.0
## Firewood and poles are the dead wood and branches of the trees: people take a tile's
## wood down to STANDING_WOOD of what its trees could hold, and leave them standing to grow
## more.
const STANDING_WOOD := 0.5
## A homestead or village with less than FELL_BELOW logs a head of deadwood to spare within
## reach fells standing trees for timber and charcoal, clearing the woods near it (they seed
## back slowly from the woods' edge: WorldSimulation) and coppicing those beyond its fields,
## whose stumps sprout again from their old roots and grow back as a thinned stand does.
const FELL_BELOW := 2.0
## How far from camp a band gathers, forages and fishes, how far it fetches wood, and how
## far its hunters go after game.
const FORAGE_RANGE := 8
const WOOD_RANGE := 12
const HUNT_RANGE := 14
## Hunters stalk game, so it runs from them as it runs from wolves (Wildlife), and they
## bring down a healthy grown animal of each kind with this chance an attempt; the young,
## old and weak are easier.
const HUNT_SUCCESS: Array[float] = [0.35, 0.5, 0.6, 0.15, 0.12, 0.2]
## How keen hunters are on each kind of game: roughly the meat they can expect from a
## hunt, so deer, cattle and horses are worth the walk and rabbits and chickens hardly.
const GAME_APPEAL: Array[float] = [1.0, 0.1, 0.05, 1.0, 0.5, 0.0]
## The share of a band's grown-ups it sends hunting when there's game about.
const HUNTERS := 0.15
## Steps a person walks in a turn, and a hunter running down game.
const WALK := 2
const RUN := 4

# --- Bands -------------------------------------------------------------------------------------

## People in a band when the world begins.
const BAND_MIN := 12
const BAND_MAX := 24
## A band bigger than SPLIT_SIZE splits, and so does a hungry one of HUNGRY_SPLIT or more:
## SPLIT_SHARE of it leaves for new ground.
const SPLIT_SIZE := 45
const HUNGRY_SPLIT := 20
const SPLIT_SHARE := 0.4
## A band smaller than this joins a band of its own people nearby, if there is one.
const DWINDLED := 5
## New camps are at least CAMP_SPACING tiles from other camps, and a band that splits sends
## its party between SPLIT_DISTANCE[0] and SPLIT_DISTANCE[1] tiles away.
const CAMP_SPACING := 10
const SPLIT_DISTANCE := [12, 30]
## A band looks for a better camp within MOVE_RANGE tiles once a month, and moves if one
## promises at least MOVE_GAIN times the food its camp does, or if it's going hungry.
const MOVE_RANGE := 20
const MOVE_GAIN := 1.5
## Where a party that splits away makes its new home, if its people could settle down there
## (they know how to, Towns.can_settle, and are BAND_MIN or more; a foraging band's party
## follows the food like a band moving camp, to the place with the most of six): of the good
## places it finds (FOUNDING_SITES of them), the one worth most (Towns._site_worth). Food
## comes first: only a place with FOOD_ENOUGH times the food the party needs to settle
## (SETTLE_FOOD each) is weighed for the rest, and if none has, the party takes the one with
## the most food. A place with food enough is worth 1, plus up to RESOURCES for each thing the
## land offers a village, by how much of it there is (a share, up to 1):
## - timber: TIMBER_WANTED tiles of trees within WOOD_RANGE;
## - stone: STONE_PLENTY tiles of hills, mountains or gravel within it;
## - clay: CLAY_WANTED muddy banks within FORAGE_RANGE;
## - soil: SOIL_WANTED of fertility on open ground within FORAGE_RANGE.
## The middling place has about a third of the timber, half the clay and soil and no stone. Plus
## TRADE_SITE times the ease of trading, as the party's ways weigh it
## (Leanings.Choice.SETTLE_TRADE), which adds up:
## - the towns it could trade with beyond RIVAL_RANGE (nearer ones are rivals for its land, not
##   partners) and within Diplomacy.TRADE_RANGE, the nearer counting more, as traders choose:
##   a share of PARTNERS_FULL of them in all (the middling place has about a quarter);
## - a road within ROAD_NEAR tiles, ROAD_SITE (about one place in six has one);
## - an oasis, OASIS_SITE.
const FOUNDING_SITES := 10
const FOOD_ENOUGH := 1.5
const RESOURCES := 0.5
const TIMBER_WANTED := 80
const CLAY_WANTED := 20
const SOIL_WANTED := 120.0
const TRADE_SITE := 1.0
const PARTNERS_FULL := 4.0
const ROAD_NEAR := 3
const ROAD_SITE := 0.5
const OASIS_SITE := 0.75
## What the party settles there for, as the chronicle tells it (Towns.Founding): the best of the
## timber, stone, clay, soil and trade shares above, if one is at least FOUNDING_STANDS_OUT; the
## land's food otherwise.
const FOUNDING_STANDS_OUT := 0.75
## An oasis is a camp whose water is the only water for a day's walk: no more than OASIS_WATER
## tiles of it within OASIS_REACH. Where there are at least two towns in range to trade with,
## travellers between them would stop there.
const OASIS_REACH := 12
const OASIS_WATER := 12
## A trading hub is a settled town that trades regularly with HUB_PARTNERS towns or more (a tie
## of HUB_TIE or more each, Relations.Reason.TRADED: about a trade every year or two), and with
## as many as any of them does: the busiest market among them. An oasis needs only
## OASIS_PARTNERS, whoever else they trade with. A hub stays one until it has HUB_KEEP fewer
## partners than it needed, or one of them trades with HUB_KEEP more towns than it does.
## - Traders are HUB_DRAW times as keen to go there.
## - Its market keeps HUB_DUES of what they bring (Diplomacy.exchange).
## - It wants an inn from HUB_INN_SIZE people, against INN_SIZE elsewhere.
const HUB_TIE := 10.0
const HUB_PARTNERS := 5
const OASIS_PARTNERS := 3
const HUB_KEEP := 2
const HUB_DRAW := 1.5
const HUB_DUES := 0.1
const HUB_INN_SIZE := 30
## Bands this close get to know each other.
const CONTACT_RANGE := 30
## Camps this close compete for the same land, and grow wary of each other as rivals
## (Relations.Reason.RIVALS).
const RIVAL_RANGE := 2 * FORAGE_RANGE + 2
## Peoples start in pairs: every other people's homeland is between NEIGHBOURS[0] and
## NEIGHBOURS[1] tiles from the last one's, so they meet as they spread.
const NEIGHBOURS := [40, 60]
## A hungry band gets food from the best-off band of its own people within SHARING_RANGE
## tiles, which gives what it has beyond KEEPS days of food a head: SHARE of it at most, more
## or less with its leanings (Leanings.Choice.SHARE: more for a generous leader, a faith of
## kinship or a close-knit people), up to MOST_SHARE.
const SHARING_RANGE := 40
const KEEPS := 40.0
const SHARE := 0.5
const MOST_SHARE := 0.9
## A town whose people have had less than this share of their meals lately is in famine
## (Towns._famine): its allies share with it too.
const FAMINE_RATION := 0.45
## The chronicle tells of a famine with no cause it can name once this many bands of a people
## near each other are in famine together.
const FAMINE_SPREAD := 3
## Bands per 1,000 tiles of land at Normal; Few has half and Many twice as many. About
## three bands make up a people at first, starting near each other.
const BANDS_PER_THOUSAND := 0.06
const BANDS_PER_PEOPLE := 3
## Shelters in a camp, tents or huts: one for every this many people, up to six round a
## band's or homestead's fire (MAX_TENTS); a village wants one for every this many.
const PEOPLE_PER_TENT := 5
## On a map of several great lands, each at least this share of all the land, the peoples
## start spread over them, a people to each before any gets a second (Towns._unsettled_land).
const GREAT_LAND := 0.08
## Nor does a people's homeland lie on land less than this share of all the land.
const LEAST_HOMELAND := 0.02
const MAX_TENTS := 6

# --- Building ----------------------------------------------------------------------------------

## What each building (by WorldData.Structure) takes: logs of wood, stones, loads of clay,
## and days of work. Tents, the fire and gardens cost nothing; ditches and wells are dug.
## A PALISADE or STONE_WALLS is a town's walls, all the way round (see Walls). Siege engines
## are an army's, and cost a town nothing.
## The workshops, from POTTERY on: a pottery's kiln of clay, a smithy's forge of stone, a
## carpenter's shop of timber, a masons' lodge of stone, and so on; the works they grow into,
## from POTTERY_WORKS on, twice as big; then a brickworks (its kilns of clay), an oil press, a
## sawmill, fulling mill and hammer mill (as a watermill, a hammer mill's forge of stone), and
## a horse mill. A great temple (GREAT_TEMPLE) takes more stone than a keep; then come a
## temple's modules (Modules): a priests' house, as a house of stone and timber; a tower of
## stone; and a sacred place: a grove planted, a pool dug and lined, poles carved, a cairn
## piled or an altar raised. Then a house's tomb (Tombs): a barrow, its earth heaped over a
## chamber of timber and stone by many hands; a stone tomb; and a royal tomb, the most stone
## of anything. Then what stands in a town's square (Decorations): a fountain, its basin and
## its pipes; a statue, long in the carving; and a monument. Last, the homes a town packs
## tighter (TownPlans.dense_home): a row of timber houses sharing their walls takes less than
## as many houses apart would; a row of them in stone, more stone than a stone house; and a
## tenement, storeys of timber over stone, the most of any home. A house of two storeys (of
## stone and timber, or of stone) takes more than one of one (HOUSEHOLDS).
const BUILD_WOOD: Array[float] = [0.0, 0.0, 0.0, 12.0, 4.0, 2.0, 0.0, 0.0, 0.0, 2.0, 0.0, 0.0, 0.0, 0.0, 0.0, 6.0,
		4.0, 12.0, 0.0, 3.0, 30.0, 6.0, 15.0, 16.0, 10.0, 8.0, 0.0, 0.0, 16.0, 0.0, 20.0, 18.0, 24.0, 20.0, 30.0, 18.0,
		8.0, 8.0, 16.0, 12.0, 8.0, 10.0, 6.0, 12.0, 8.0, 8.0, 8.0, 12.0,
		16.0, 16.0, 30.0, 24.0, 16.0, 20.0, 12.0, 24.0, 16.0, 16.0, 16.0, 24.0,
		8.0, 14.0, 24.0, 20.0, 20.0, 16.0,
		20.0, 10.0, 8.0, 0.0, 0.0, 8.0, 0.0, 2.0,
		4.0, 4.0, 8.0, 0.0, 0.0, 0.0,
		36.0, 18.0, 48.0]
const BUILD_STONE: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 6.0, 0.0, 0.0, 0.0, 4.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
		0.0, 12.0, 15.0, 10.0, 0.0, 80.0, 50.0, 0.0, 24.0, 36.0, 0.0, 0.0, 0.0, 0.0, 0.0, 12.0, 8.0, 0.0, 0.0, 10.0,
		0.0, 8.0, 0.0, 0.0, 2.0, 0.0, 14.0, 2.0, 6.0, 0.0, 8.0, 0.0,
		4.0, 20.0, 4.0, 4.0, 6.0, 4.0, 30.0, 6.0, 12.0, 4.0, 20.0, 4.0,
		4.0, 8.0, 10.0, 12.0, 16.0, 8.0,
		70.0, 8.0, 30.0, 2.0, 8.0, 0.0, 12.0, 10.0,
		6.0, 40.0, 90.0, 20.0, 10.0, 25.0,
		0.0, 36.0, 40.0]
const BUILD_CLAY: Array[float] = [0.0, 0.0, 0.0, 6.0, 0.0, 4.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
		0.0, 6.0, 0.0, 8.0, 0.0, 10.0, 10.0, 8.0, 6.0, 8.0, 0.0, 0.0, 6.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 6.0,
		8.0, 4.0, 2.0, 4.0, 6.0, 2.0, 0.0, 4.0, 6.0, 4.0, 4.0, 2.0,
		16.0, 6.0, 4.0, 8.0, 12.0, 4.0, 0.0, 8.0, 12.0, 8.0, 6.0, 4.0,
		16.0, 2.0, 0.0, 0.0, 0.0, 2.0,
		12.0, 4.0, 4.0, 0.0, 4.0, 0.0, 0.0, 2.0,
		0.0, 4.0, 8.0, 4.0, 0.0, 0.0,
		14.0, 10.0, 16.0]
const BUILD_DAYS: Array[float] = [0.0, 0.0, 0.0, 20.0, 4.0, 10.0, 0.0, 0.0, 8.0, 15.0, 0.0, 0.0, 0.0, 0.0, 0.0, 6.0,
		6.0, 30.0, 20.0, 12.0, 40.0, 80.0, 60.0, 25.0, 40.0, 45.0, 0.0, 0.0, 25.0, 0.0, 30.0, 45.0, 50.0, 30.0, 40.0, 36.0,
		20.0, 24.0, 20.0, 20.0, 20.0, 18.0, 22.0, 22.0, 22.0, 18.0, 26.0, 16.0,
		40.0, 45.0, 40.0, 40.0, 40.0, 36.0, 45.0, 44.0, 44.0, 36.0, 50.0, 32.0,
		30.0, 25.0, 45.0, 45.0, 50.0, 30.0,
		90.0, 25.0, 40.0, 8.0, 15.0, 12.0, 10.0, 12.0,
		40.0, 60.0, 120.0, 30.0, 40.0, 45.0,
		55.0, 70.0, 110.0]
## From autumn on, a town keeps back this many days of winter firewood from its building.
const RESERVE_DAYS := 20.0
## Repairing a damaged building takes this share of what building it did (a dwelling's, by
## what it's built of: REPAIR_SHARES).
const REPAIR_SHARE := 0.5
## Dwellings by what they're built of (docs/humans-plan.md, Phase 10), by WorldData.Structure:
## huts of wattle, daub and thatch; timber houses; houses of stone below and timber above;
## stone houses; and the homes a town packs tighter, rows of timber or of stone, and tenements,
## storeys of timber over stone. How readily each catches fire, from a hearth, a burning neighbour or a
## raider's torch (FIRE_CATCHES: thatch and wattle go up at once, stone walls hardly); how
## often a flood over it damages it (FLOOD_HARMS: it washes the daub from a hut's wattle and
## rots a timber house's sills, while stone stands); and what share of building it a repair
## takes (REPAIR_SHARES: a stone house's walls stand through a fire, so only its roof and
## floors are made again). A flood's damage takes FLOOD_REPAIR of what a fire's does to mend:
## the silt dug out and the daub laid on again, with nothing to build anew. A dwelling rebuilt
## as a better one than it was is built anew. Workshops (Artisans) burn and flood too, by what
## they're built of and what's in them: a carpenter's shavings and a chandler's tallow go up
## like thatch, a smithy, a masons' lodge and a goldsmith's shop of stone hardly; a tannery
## and dye works stand by the water, and their vats and pits flood. Works burn and flood as
## their trade's workshops do.
const FIRE_CATCHES := {
	WorldData.Structure.HUT: 1.0, WorldData.Structure.HOUSE: 0.8,
	WorldData.Structure.STONE_TIMBER_HOUSE: 0.55, WorldData.Structure.STONE_HOUSE: 0.3,
	WorldData.Structure.ROW_HOUSES: 0.85, WorldData.Structure.STONE_ROW: 0.3, WorldData.Structure.TENEMENT: 0.55,
	WorldData.Structure.POTTERY: 0.6, WorldData.Structure.SMITHY: 0.4, WorldData.Structure.CARPENTRY: 1.0,
	WorldData.Structure.WEAVERY: 0.9, WorldData.Structure.DYEWORKS: 0.6, WorldData.Structure.TANNERY: 0.6,
	WorldData.Structure.LODGE: 0.3, WorldData.Structure.BREWHOUSE: 0.7, WorldData.Structure.BAKEHOUSE: 0.6,
	WorldData.Structure.CHANDLERY: 1.0, WorldData.Structure.GOLDSMITHY: 0.4, WorldData.Structure.SMOKEHOUSE: 0.9,
	WorldData.Structure.POTTERY_WORKS: 0.6, WorldData.Structure.IRONWORKS: 0.4, WorldData.Structure.JOINERY: 1.0,
	WorldData.Structure.CLOTH_HALL: 0.9, WorldData.Structure.DYERS_HALL: 0.6, WorldData.Structure.TANYARD: 0.6,
	WorldData.Structure.MASONS_YARD: 0.3, WorldData.Structure.BREWERY: 0.7, WorldData.Structure.BAKERY: 0.6,
	WorldData.Structure.CANDLE_WORKS: 1.0, WorldData.Structure.MINT: 0.4, WorldData.Structure.CURING_HOUSE: 0.9,
}
const FLOOD_HARMS := {
	WorldData.Structure.HUT: 1.0, WorldData.Structure.HOUSE: 0.6,
	WorldData.Structure.STONE_TIMBER_HOUSE: 0.3, WorldData.Structure.STONE_HOUSE: 0.15,
	WorldData.Structure.ROW_HOUSES: 0.6, WorldData.Structure.STONE_ROW: 0.15, WorldData.Structure.TENEMENT: 0.3,
	WorldData.Structure.POTTERY: 0.5, WorldData.Structure.SMITHY: 0.2, WorldData.Structure.CARPENTRY: 0.5,
	WorldData.Structure.WEAVERY: 0.5, WorldData.Structure.DYEWORKS: 0.6, WorldData.Structure.TANNERY: 0.6,
	WorldData.Structure.LODGE: 0.15, WorldData.Structure.BREWHOUSE: 0.5, WorldData.Structure.BAKEHOUSE: 0.4,
	WorldData.Structure.CHANDLERY: 0.5, WorldData.Structure.GOLDSMITHY: 0.2, WorldData.Structure.SMOKEHOUSE: 0.5,
	WorldData.Structure.POTTERY_WORKS: 0.5, WorldData.Structure.IRONWORKS: 0.2, WorldData.Structure.JOINERY: 0.5,
	WorldData.Structure.CLOTH_HALL: 0.5, WorldData.Structure.DYERS_HALL: 0.6, WorldData.Structure.TANYARD: 0.6,
	WorldData.Structure.MASONS_YARD: 0.15, WorldData.Structure.BREWERY: 0.5, WorldData.Structure.BAKERY: 0.4,
	WorldData.Structure.CANDLE_WORKS: 0.5, WorldData.Structure.MINT: 0.2, WorldData.Structure.CURING_HOUSE: 0.5,
}
const REPAIR_SHARES := {
	WorldData.Structure.HUT: 0.5, WorldData.Structure.HOUSE: 0.5,
	WorldData.Structure.STONE_TIMBER_HOUSE: 0.4, WorldData.Structure.STONE_HOUSE: 0.3,
	WorldData.Structure.ROW_HOUSES: 0.5, WorldData.Structure.STONE_ROW: 0.3, WorldData.Structure.TENEMENT: 0.4,
}
## The households (of PEOPLE_PER_TENT people) each dwelling shelters (docs/humans-plan.md,
## "Towns that grow into cities", part 2): a hut or a timber house one; a house of two storeys,
## of stone and timber or of stone, two, one to a floor; a row of houses sharing their walls,
## of timber or of stone, three; and a tenement, three storeys of two, six. (A workshop
## shelters its artisans' household, and a priests' house its priests': Towns._count_buildings.)
const HOUSEHOLDS := {
	WorldData.Structure.HUT: 1, WorldData.Structure.HOUSE: 1,
	WorldData.Structure.STONE_TIMBER_HOUSE: 2, WorldData.Structure.STONE_HOUSE: 2,
	WorldData.Structure.ROW_HOUSES: 3, WorldData.Structure.STONE_ROW: 3, WorldData.Structure.TENEMENT: 6,
}
const FLOOD_REPAIR := 0.6
## A town that knows masonry builds its houses all of stone where there's stone enough near its
## camp: STONE_PLENTY tiles of hills, mountains or gravel within reach (Humans.WOOD_RANGE),
## about what half the camps with any stone near them have. With less, or working iron without
## masonry, it builds them of stone below and timber above (Towns._dwelling).
const STONE_PLENTY := 60
## A town of GREAT_TEMPLE_SIZE people with a stone temple, stone near its camp and masonry,
## rebuilds its temple bigger in place as a great temple (Towns.wanted_buildings).
const GREAT_TEMPLE_SIZE := 150
## Stones and loads of clay a worker brings back from a trip. Stone comes from hills,
## mountains and gravel, clay from the muddy banks of rivers and lakes. A town that has
## neither near its camp builds without it.
const STONE_LOAD := 6.0
const CLAY_LOAD := 6.0

# --- Walls -------------------------------------------------------------------------------------

## A village of FORT_SIZE people that knows palisades raises one once it feels threatened:
## at war, raided within memory, ruling vassals, or THREATENED_SIZE strong. One of
## STONE_WALL_SIZE (or an overlord) that knows masonry puts up stone walls in their place;
## and a realm's capital then raises a keep (see Walls).
const FORT_SIZE := 30
const THREATENED_SIZE := 60
const STONE_WALL_SIZE := 50
## A town whose walls stand round its core, outgrown by its suburbs outside them, waits this
## long (days) between one set of new walls and the next: it takes its time taking its
## suburbs in (see Towns._walls_wanted).
const REWALL_EVERY := 360
## RAIDED_WALLS raids suffered makes a town feel threatened, whatever its people's ways: the
## more often it's been raided, the sooner it walls itself in, down to this (its ways bend it:
## Leanings.Choice.WALL_SOON).
const RAIDED_WALLS := 3
## A trading hub with this much treasure (its gold and silver, as GOLD_WORTH) is worth walling
## in, and walls itself in when it feels threatened.
const RICH_WALLS := 100.0
## A walled town keeps a watch on its walls: each grown man it finds work for goes to stand
## on them with this chance, for WATCH_TURNS turns. (Under siege, its men man them all.)
const WATCH_SHARE := 0.03
const WATCH_TURNS := 6

# --- Metals ------------------------------------------------------------------------------------

## A town that works a metal and has a smelter sends miners to its ore within MINE_RANGE
## tiles of camp (ore is worth a long walk). A miner digs MINE_PER_TURN loads a turn and
## carries ORE_LOAD home, where each load is smelted into a bar over charcoal (see Fuel).
const MINE_RANGE := 40
const MINE_PER_TURN := 2.0
const ORE_LOAD := 4.0
## Gold and silver (Phase 9b). A town that works metal finds the gold or silver lying within
## MINE_RANGE of its camp with FIND_CHANCE a month (its prospectors searching the hills).
## From then on, PRECIOUS_DIGGERS of those at their leisure (its stores full) go to dig it,
## and each load they bring home is worked into PRECIOUS_YIELD of a bar: its treasure. Each
## year a town spends TREASURE_SPENT of its treasure on gifts and offerings. A bar of gold is
## worth GOLD_WORTH bars of silver.
const FIND_CHANCE := 0.1
const PRECIOUS_DIGGERS := 0.2
const PRECIOUS_YIELD := 0.25
const TREASURE_SPENT := 0.05
const GOLD_WORTH := 4.0
## A town wants a shield and a suit of armour for each WAR_GEAR_SHARE of its grown men, and a
## sword for each SWORD_SHARE; at war, for all of them.
const WAR_GEAR_SHARE := 0.4
const SWORD_SHARE := 0.33
## A town that has all the tools it wants still replaces its stone ones with metal, putting
## UPGRADE_PRIORITY as much weight on that as on making up a shortage.
const UPGRADE_PRIORITY := 0.5
## A band settles down as a homestead once it knows how to build huts and keep food, at a
## camp with at least SETTLE_FOOD days of food and SETTLE_WOOD logs to spare a head around
## it. A homestead only moves when its ration falls below ABANDON_RATION, and leaves its
## buildings behind.
const SETTLE_FOOD := 60.0
const SETTLE_WOOD := 10.0
const ABANDON_RATION := 0.5
## A town only builds, and fetches what building takes, with this many days of food a head
## in store: food comes first.
const BUILDING_FOOD := 20.0
## People who sleep in huts (or better) fall ill this share as often in winter (Towns.housed_share).
const HUT_WARMTH := 0.7
## In winter, a band out of firewood falls ill up to this many times as often: as much more
## often as wood is of its fuel (Towns.cold_illness), brushwood and dung keeping some fires lit.
const COLD_ILLNESS := 2.0

# --- Farming -----------------------------------------------------------------------------------

## Fields lie between FIELD_NEAR and FIELD_RANGE tiles from the fire (the tiles nearer
## are for buildings), gardens no further than GARDEN_RANGE: for a town that's grown
## beyond two rings, as many rings further out (Towns.field_near and field_far).
const FIELD_NEAR := 3
const FIELD_RANGE := 7
const GARDEN_RANGE := 4
## A band that knows gardens keeps one for every PEOPLE_PER_GARDEN people, up to
## MOST_GARDENS. A homestead or village that knows plots lays out one for every
## PEOPLE_PER_PLOT people.
const PEOPLE_PER_GARDEN := 6
const MOST_GARDENS := 6
const PEOPLE_PER_PLOT := 2.5
## A town with ploughs lays out a plot for every PEOPLE_PER_PLOUGHED_PLOT people.
const PEOPLE_PER_PLOUGHED_PLOT := 1.5
## Sowing is done in the first SOWING_MONTHS months of the year, so the crops ripen that
## summer. With plots, a field worn below FALLOW_FERTILITY is left fallow to rest.
const SOWING_MONTHS := 4
const FALLOW_FERTILITY := 0.35
## A unit of a harvested crop is HARVEST_FOOD_DAYS days of food (wild plants give
## WILD_FOOD_DAYS: they're scattered and few). A reaper cuts REAP_PER_TURN days of food a
## turn, and carries HARVEST_LOAD home.
const HARVEST_FOOD_DAYS := 40.0
const REAP_PER_TURN := 60.0
const HARVEST_LOAD := 80.0
## The share of free grown-ups sent to sow or reap when there's farm work, and to make
## the tools the town is short of.
const FARMERS := 0.6
const TOOLMAKERS := 0.1
## A homestead with VILLAGE_FIELDS fields is a village: it splits only past VILLAGE_SPLIT
## people (more if its ways are close-knit, fewer if open: TownPlans.split_size), and wants a
## shelter for every PEOPLE_PER_TENT of them (TownPlans grows its rings to make room).
const VILLAGE_FIELDS := 4
const VILLAGE_SPLIT := 90

# --- Barns and mills ---------------------------------------------------------------------------

## Barns and mills (docs/humans-plan.md, Phase 8i), as many as its fields need. A village
## that knows barns, with BARN_FIELDS fields or more, builds a barn for every BARN_FIELDS_EACH
## of its fields, at its edge. A barn keeps BARN_HOLDS days of its food dry, which spoils
## BARN_DRY the less; and its byre and hay keep the herds in milk and eggs through the year
## (BARN_PRODUCE as much, with all the barns it wants; less with fewer).
const BARN_FIELDS := 4
const BARN_FIELDS_EACH := 15
const BARN_HOLDS := 2000.0
const BARN_DRY := 0.5
const BARN_PRODUCE := 1.25
## A reaper laden nearer a barn of their town than its fire takes the harvest there, and
## goes back to the nearest field with a ripe crop still in it, no more than BARN_BACK tiles
## from the barn, to reap again until their trip is done (People._store).
const BARN_BACK := 4
## A village that knows watermills builds a mill for every MILL_FIELDS of its fields (none
## until it has that many), among them: a watermill beside running water, or (once it knows
## windmills) a windmill on open ground, on a rise if it can. A mill grinds the grain and
## beans of MILL_FIELDS fields, which give MILL_FOOD as much food (on grinding stones,
## Knowledge.GRINDING_FOOD, for the people they serve; by hand, as they are).
const MILL_FIELDS := 20
const MILL_FOOD := 1.5

# --- Ships -------------------------------------------------------------------------------------

## Ships (docs/humans-plan.md, Phase 8h; Ships). A village that knows plank boats, with open
## water (a lake or sea of OPEN_WATER tiles or more) beside open ground within its fields'
## reach, builds a dock there; then a ship for every PEOPLE_PER_SHIP of its people, at most
## MOST_SHIPS, each a project at a slipway beside the dock: plank boats, and once it knows
## sail, sailing ships. Out of winter, while its stores aren't full, SHIP_HANDS of those it asks
## to work go to crew a ship going fishing, if one wants hands.
const OPEN_WATER := 300
const PEOPLE_PER_SHIP := 40
const MOST_SHIPS := 4
const SHIP_HANDS := 0.25

# --- Herds -------------------------------------------------------------------------------------

## The animals people keep, and the tech that lets a town keep each Species.Kind (-1 for
## those nobody keeps).
const KEPT_KINDS: Array[int] = [Species.Kind.CHICKEN, Species.Kind.COW, Species.Kind.HORSE]
const KEEPING: Array[int] = [-1, -1, Knowledge.Tech.HENS, Knowledge.Tech.CATTLE, Knowledge.Tech.HORSES, -1]
## How many tame animals of each Species.Kind a town keeps for each of its people (it
## slaughters the rest, young males first): a hen each, a head of cattle for every 3, a
## horse for every 6 or 7, up to a group's worth (Species.GROUP_MAX), so that a town's herds
## cost no more to simulate than a wild group or two. None of rabbits, deer or wolves.
const KEPT_PER_HEAD: Array[float] = [0.0, 0.0, 1.0, 0.33, 0.15, 0.0]
## Days of food a month from each grown female: eggs from hens, milk from cows and mares.
const MONTHLY_PRODUCE: Array[float] = [0.0, 0.0, 4.0, 15.0, 8.0, 0.0]
## Grown males a town keeps of each kind when it slaughters: one to breed, one to spare for
## kin or trade (and, of cattle, an ox for each plough).
const BREEDING_MALES := 2
## A tame herd's leader takes it out to graze up to TAME_RANGE tiles from its pen.
const TAME_RANGE := 6
## The chance a catcher, close enough to try, takes a healthy grown animal of each kind
## alive (the young and weak are easier). By the time people know how to keep animals,
## their hunters have mostly cleared the wild herds near their camps, so a catcher goes on
## an expedition, up to TAME_SEARCH tiles, and leads what they catch home. A town sends one
## every TAME_EVERY days at most, while it lacks a breeding pair of a kind it can keep.
const TAME_SUCCESS: Array[float] = [0.0, 0.0, 0.5, 0.15, 0.1, 0.0]
const TAME_SEARCH := 100
const TAME_EVERY := 60
## The chance a grown-up asking for work is sent, when a town would send a catcher.
const TAMERS := 0.2
## Towns give a breeding pair to towns of their own people, and trade one for its worth in
## food (Humans.MEAT_DAYS a head) to others they feel at least TRADES_WITH about.
const TRADES_WITH := 0.0
## Raiders who win drive off up to this many of their victims' cattle and horses.
const DRIVEN_OFF := 3

# --- Faith and rule ----------------------------------------------------------------------------

## Living together teaches a town a lesson a month in the techs it teaches (Knowledge.LIVING)
## for every PEOPLE_PER_LESSON of its people.
const PEOPLE_PER_LESSON := 10.0
## A town's shaman (or priest) heals: illness strikes its people this share as often.
const SHAMAN_HEALS := 0.85

# --- Boats -------------------------------------------------------------------------------------

## A fisher with a canoe paddles out onto the water up to BOAT_FISH_RANGE tiles from camp.
const BOAT_FISH_RANGE := 10
## A town by the water wants a boat for crossing it for every BOATS_PER_MAN of its grown men
## (rafts, until it knows canoes), besides its fishers' canoes.
const BOATS_PER_MAN := 0.3

# --- Water -------------------------------------------------------------------------------------

## A camp needs water within WATER_RANGE tiles, or a well. A town that knows wells may camp
## up to WELL_RANGE tiles from water, fetching it until its well is dug.
const WATER_RANGE := 2
const WELL_RANGE := 8
## People whose camp has no water die of thirst with this chance a month, and those whose
## water has shrunk back in a drought (Towns.water_short), fetching it from further, with
## DROUGHT_THIRST.
const THIRST_RISK := 0.25
const DROUGHT_THIRST := 0.004

# --- Inns --------------------------------------------------------------------------------------

## A village or town of INN_SIZE people that knows inns builds one, and another for every
## INN_SERVES people more: each cheers that many (see Unrest).
const INN_SIZE := 60
const INN_SERVES := 150.0
## Each day a town's inns take on one of its people to work there (serving, brewing, keeping
## the fire) for every INN_STAFF of them, for INN_TURNS turns each, while it has INN_FOOD days
## of food each in store; each of them brews INN_ALE days of food into ale.
const INN_STAFF := 40.0
const INN_TURNS := 1
const INN_FOOD := 10.0
const INN_ALE := 1.0

# --- Fuel --------------------------------------------------------------------------------------

## Fuel (docs/humans-plan.md, Phase 8g). A town keeps a fire for every HOUSEHOLD of its
## people (a hearth: Towns.hearths), which burns HEARTH_WOOD logs a winter day, and COOKING
## of that the rest of the year, for cooking. Dwellings keep the warmth in: a hearth in a hut
## needs HUT_FUEL of what one in a tent does, in a house HOUSE_FUEL, in a house of stone and
## timber STONE_TIMBER_HOUSE_FUEL, in a stone house STONE_HOUSE_FUEL, and less again behind the
## shared walls of a row (ROW_HOUSES_FUEL, STONE_ROW_FUEL) or floors of a tenement
## (TENEMENT_FUEL), for each household (Towns.warmth). Not
## every fire is wood: people burn brushwood and dung they pick up as they go about their
## work for BRUSH of their fuel, and a village straw from its fields too (VILLAGE_BRUSH);
## where trees are scarce, fewer tiles of them within reach than it has people, up to
## SCARCE_BRUSH (VILLAGE_SCARCE_BRUSH) more.
const HOUSEHOLD := 5
const HEARTH_WOOD := 0.15
const COOKING := 0.2
const HUT_FUEL := 0.8
const HOUSE_FUEL := 0.65
const STONE_TIMBER_HOUSE_FUEL := 0.57
const STONE_HOUSE_FUEL := 0.5
const ROW_HOUSES_FUEL := 0.55
const STONE_ROW_FUEL := 0.42
const TENEMENT_FUEL := 0.45
const DWELLING_FUEL := {
	WorldData.Structure.HUT: HUT_FUEL, WorldData.Structure.HOUSE: HOUSE_FUEL,
	WorldData.Structure.STONE_TIMBER_HOUSE: STONE_TIMBER_HOUSE_FUEL, WorldData.Structure.STONE_HOUSE: STONE_HOUSE_FUEL,
	WorldData.Structure.ROW_HOUSES: ROW_HOUSES_FUEL, WorldData.Structure.STONE_ROW: STONE_ROW_FUEL,
	WorldData.Structure.TENEMENT: TENEMENT_FUEL,
}
const BRUSH := 0.3
const SCARCE_BRUSH := 0.4
const VILLAGE_BRUSH := 0.5
const VILLAGE_SCARCE_BRUSH := 0.2
## A town lays in WOOD_STORE times the firewood a winter (WINTER_DAYS) burns, from autumn on
## or when it's running low. One with deadwood within reach to spare (RICH_WOODS times
## that) lays in WOOD_FOR_SALE times as much, and trades what it can spare (Diplomacy).
const WINTER_DAYS := 90.0
const WOOD_STORE := 1.2
const RICH_WOODS := 4.0
const WOOD_FOR_SALE := 2.0
## Of the people asked to work while it lays in its wood, WOODCUTTERS go for it, and
## WINTER_WOODCUTTERS in winter, with the fires burning.
const WOODCUTTERS := 0.35
const WINTER_WOODCUTTERS := 0.6
## A town that knows roads, and so carts, and has oxen or horses to pull them, brings home
## CART times as much wood a trip.
const CART := 3.0
## Charcoal (Knowledge.Tech.CHARCOAL). A town that knows how to burn it and works metal sends
## burners (up to CHARCOAL_BURNERS of those it asks to work, fewer the nearer it has as much as
## it wants) to the woods beyond its fields. Each cuts CLAMP_WOOD logs there (coppicing), stacks them
## under turf in a clamp, tends it as it smoulders for CLAMP_TURNS turns, and carries home a
## load of charcoal for every CHARCOAL_WOOD logs that went in. A clamp left untended goes out
## within CLAMP_DAYS.
const CHARCOAL_BURNERS := 0.15
const CLAMP_WOOD := 12.0
const CLAMP_TURNS := 3
const CHARCOAL_WOOD := 3.0
const CLAMP_DAYS := 60
## Charcoal burns hot enough to smelt and forge: a load of ore takes SMELT_CHARCOAL of it,
## and a piece of metal FORGE_CHARCOAL. Without it, smelting burns SMELT_WOOD logs a load and
## gets only WOOD_SMELT of the metal out, and forging burns FORGE_WOOD logs a piece and
## makes it FORGE_CRUDER the cruder (Arms). A town keeps CHARCOAL_STORE loads for its smiths,
## or twice that with wood to spare to sell it (WOOD_FOR_SALE). A town out of firewood
## burns charcoal in its hearths: a load keeps them as warm as CHARCOAL_HEAT logs.
const SMELT_CHARCOAL := 1.0
const SMELT_WOOD := 3.0
const WOOD_SMELT := 0.75
const FORGE_CHARCOAL := 0.5
const FORGE_WOOD := 2.0
const FORGE_CRUDER := 0.1
const CHARCOAL_STORE := 20.0
const CHARCOAL_HEAT := 2.0
## Light (Knowledge.Tech.CANDLES, LAMPS). Through the long winter nights a town burns lamps of
## fish oil and candles of tallow: LIGHT a winter day for each of its hearths, lamps first.
## Once it knows how to make them, its fishers bring home FISH_OIL of oil for each day of fish
## they catch, its hunters GAME_TALLOW of tallow for each day of meat, and each beast culled
## from its herds HERD_TALLOW, while it has less than LIGHT_STORE winters' worth of each put
## by. With all its hearths lit, its people work and learn into the evening: its craftsmen
## get LIT_CRAFT as much done, it learns LIT_LEARNING as much from living together, and its
## people are the cheerier (Unrest.LIGHT_CHEER); with some of them lit, that share of it.
const LIGHT := 0.1
const FISH_OIL := 0.02
const GAME_TALLOW := 0.05
const HERD_TALLOW := 0.05
const LIGHT_STORE := 2.0
const LIT_CRAFT := 1.3
const LIT_LEARNING := 1.2
## Fires: in each winter month a town's hearths may set one of its dwellings alight, a chance
## of FIRE_CHANCE for every FIRE_HEARTHS of them (at most FIRE_MOST), LIGHT_FIRES times as
## likely with all its lamps and candles burning (for some of them, that share more). The
## fire spreads to each dwelling beside a burning one with FIRE_SPREADS (a planned town's
## firebreaks and wells keep it to PLANNED_SPREAD as often; from a row of timber houses to
## another, through their roofs and shared walls, ROW_SPREAD times as often), and for each
## household of a dwelling burnt, one of its people dies with FIRE_DEATH. A dwelling catches,
## whether from a hearth or from next door, by what it's built of (FIRE_CATCHES).
## The weather fans the fires: in a hard winter of strength s, the hearths are banked high, and
## set 1 + WINTER_FIRES * s times as many alight; in a drought of strength s, thatch and timber
## are tinder-dry, and catch 1 + DROUGHT_FIRE * s times as readily (at most always), and in
## its summer months the cooking fires set dwellings alight too, SUMMER_FIRES * s as often as
## winter's hearths do.
const FIRE_CHANCE := 0.01
const FIRE_HEARTHS := 20.0
const FIRE_MOST := 0.25
const LIGHT_FIRES := 1.5
const FIRE_SPREADS := 0.25
const PLANNED_SPREAD := 0.5
const ROW_SPREAD := 2.0
const FIRE_DEATH := 0.2
const WINTER_FIRES := 0.75
const DROUGHT_FIRE := 0.6
const SUMMER_FIRES := 0.5

# --- Woods -------------------------------------------------------------------------------------

## A village or town that knows forestry keeps WOODS_PER_PERSON tiles of woods (young or
## grown) for each of its people within WOOD_RANGE of its camp, planting more on open
## ground beyond its fields when it has fewer: in PLANTING_MONTHS (winter, while the trees
## are bare and there's no other work in the fields), PLANTERS of those who ask for work go
## planting.
const WOODS_PER_PERSON := 1.0
const PLANTING_MONTHS: Array[int] = [9, 10, 11]
const PLANTERS := 0.3
