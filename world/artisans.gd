class_name Artisans
extends RefCounted
## Artisans and their workshops (docs/humans-plan.md, Phase 10, part 3). A village takes up
## trades as it grows: potters, smiths, carpenters, weavers, dyers, tanners, masons, brewers,
## bakers, chandlers, goldsmiths and fish smokers, each working in a workshop of its own
## (WORKSHOPS: styled buildings, drawn in its people's way of building, BuildingStyles). A
## trade needs its tech, and something to work from: clay pits for a potter, woods for a
## carpenter, fields of flax for a weaver, herds for a tanner (can_take_up). The fine trades
## (FINE: dyeing, carving stone, working gold and silver) wait for a town of FINE_SIZE people.
##
## Which trades a town takes up, and in what order, is its own (best_trade). Each it could
## take up is weighed by how much its land offers for it (offers: the clay pits, ore, woods,
## fields, herds, stone, shore or treasure within reach, from none to plenty; a smith has the
## town's tools to mend even with no ore near, MENDING), times
## e^(weights · leanings) (Leanings.Choice, TAKE_UP_POTTERY on, in Trade's order), times
## FAVOURED for the one trade the town favours (from its founding: favoured), times a
## fancy of its own for each (FANCY). So towns by clay pits make pots, towns on the shore smoke
## fish, warlike peoples keep smiths and devout ones chandlers, and two villages of one people
## side by side still differ. A village builds its first workshop at SHOP_SIZE people, and
## another for every SHOP_EVERY more (shops_wanted), one of each trade.
##
## A workshop is its artisans' home as well: it shelters a household as a dwelling does
## (HOME_FUEL), so a village with no room left turns one of its houses into a workshop, by a
## street if it can, rather than go without (Towns._building_spot); and its hearth (or kiln,
## or forge) can set it alight as a house's can.
##
## Each day each of a town's workshops takes on one of its free grown-ups for a shift for
## every SHIFT_STAFF of its people (at least one), while it has SHOP_FOOD days of food each
## put by (Towns.find_work: Job.SHOP). A shift (SHIFT_TURNS turns) uses up USED of the
## trade's materials (USES: clay, wood, stone, food, gold or silver, or cloth; weavers,
## tanners and chandlers work flax, hides and tallow from the town's own fields and herds, and
## smiths mend its tools and work its scrap, as a town's metal goes into its tools) and makes
## a load of its goods (Towns.goods), or a share of one with less to hand. A town
## fetches clay, stone and wood for its workshops when it has less than a month's shifts of
## them (Towns._workshop_short_of). Goods wear out, WEAR of them a month.
##
## Goods in plenty (PLENTY_EACH loads a head, share) do a town good. Everyday goods bring
## comfort, the more kinds the more (comfort: Unrest.cheer_of, COMFORT_CHEER with
## COMFORT_KINDS of them); cloth and leather keep out the cold (warmth: fewer winter coughs,
## Diseases); and fine goods bring prestige (finery: legitimacy, Leaders).
##
## A town's toolmakers work at the workshop of the trade a tool belongs to (TOOL_TRADES, by
## Items.Kind; any metal one at the smithy), where it has one, and get on WORKSHOP_CRAFT times
## as fast there (Towns.craft_place).
##
## In big towns workshops grow into works (WORKS: a pottery works, an ironworks, a joinery and
## so on), which take on more hands; and some trades have mills turned by water that make
## their shifts go further (Industry). A shift of some trades teaches a little of the tech of
## their mill, or of the potters' kilns (TEACHES).

enum Trade { POTTER, SMITH, CARPENTER, WEAVER, DYER, TANNER, MASON, BREWER, BAKER, CHANDLER, GOLDSMITH, SMOKER }
## Each trade's workshop, a WorldData.Structure, in Trade's order (they're in that order there
## too, from POTTERY on).
const WORKSHOPS: Array[int] = [WorldData.Structure.POTTERY, WorldData.Structure.SMITHY,
		WorldData.Structure.CARPENTRY, WorldData.Structure.WEAVERY, WorldData.Structure.DYEWORKS,
		WorldData.Structure.TANNERY, WorldData.Structure.LODGE, WorldData.Structure.BREWHOUSE,
		WorldData.Structure.BAKEHOUSE, WorldData.Structure.CHANDLERY, WorldData.Structure.GOLDSMITHY,
		WorldData.Structure.SMOKEHOUSE]
## The works each trade's workshop grows into in a big town (Industry), a WorldData.Structure,
## in Trade's order (they're in that order there too, from POTTERY_WORKS on).
const WORKS: Array[int] = [WorldData.Structure.POTTERY_WORKS, WorldData.Structure.IRONWORKS,
		WorldData.Structure.JOINERY, WorldData.Structure.CLOTH_HALL, WorldData.Structure.DYERS_HALL,
		WorldData.Structure.TANYARD, WorldData.Structure.MASONS_YARD, WorldData.Structure.BREWERY,
		WorldData.Structure.BAKERY, WorldData.Structure.CANDLE_WORKS, WorldData.Structure.MINT,
		WorldData.Structure.CURING_HOUSE]
## The tech a shift of each trade teaches a lesson of, if the town could learn it yet (-1 for
## none): the potters', kilns for bricks and tiles; the smiths', hammer mills; the carpenters',
## sawmills; the weavers', fulling mills.
const TEACHES: Array[int] = [Knowledge.Tech.KILNS, Knowledge.Tech.TRIP_HAMMERS, Knowledge.Tech.SAWMILLS,
		Knowledge.Tech.FULLING, -1, -1, -1, -1, -1, -1, -1, -1]
## What its people are called, one and several; what they make; and what someone at work in
## its workshop is doing.
const NAMES: Array[String] = ["potter", "smith", "carpenter", "weaver", "dyer", "tanner", "mason", "brewer", "baker",
		"chandler", "goldsmith", "fish smoker"]
const PLURALS: Array[String] = ["potters", "smiths", "carpenters", "weavers", "dyers", "tanners", "masons", "brewers",
		"bakers", "chandlers", "goldsmiths", "fish smokers"]
const GOODS: Array[String] = ["pots", "metalware", "furniture", "cloth", "dyed cloth", "leather", "carvings", "ale",
		"bread", "candles", "jewellery", "smoked fish"]
const WORK: Array[String] = ["throwing pots", "at the forge", "at the carpenter's bench", "at the loom", "dyeing cloth",
		"tanning hides", "carving stone", "brewing ale", "baking bread", "dipping candles", "working gold",
		"smoking fish"]
## The fine trades, whose goods bring prestige rather than comfort, and the people a town needs
## before it takes one up.
const FINE: Array[int] = [Trade.DYER, Trade.MASON, Trade.GOLDSMITH]
const FINE_SIZE := 100
## What a trade's shifts use up, by Trade (Stock), and how much a shift.
enum Stock { NONE, CLAY, WOOD, STONE, FOOD, TREASURE, CLOTH }
const USES: Array[int] = [Stock.CLAY, Stock.NONE, Stock.WOOD, Stock.NONE, Stock.CLOTH, Stock.NONE, Stock.STONE,
		Stock.FOOD, Stock.FOOD, Stock.NONE, Stock.TREASURE, Stock.FOOD]
const USED: Array[float] = [0.3, 0.0, 0.4, 0.0, 0.5, 0.0, 0.4, 1.0, 0.5, 0.0, 0.02, 0.5]
## A village builds its first workshop at SHOP_SIZE people, and another for every SHOP_EVERY
## more.
const SHOP_SIZE := 30
const SHOP_EVERY := 35
## Each workshop takes on one of a town's people a day for every SHIFT_STAFF of them (at least
## one), for SHIFT_TURNS turns, while it has SHOP_FOOD days of food a head put by.
const SHIFT_STAFF := 80.0
const SHIFT_TURNS := 1
const SHOP_FOOD := 10.0
## Brewers, bakers and fish smokers work only from a surplus: they draw on a town's food beyond
## SURPLUS_FOOD days a head, as brewing stopped in a dearth, so a works of theirs can't eat
## into the stores that see a town through the winter.
const SURPLUS_FOOD := 30.0
## Goods wear out, WEAR of them a month. PLENTY_EACH loads a head is plenty.
const WEAR := 0.1
const PLENTY_EACH := 2.5
## Everyday goods in plenty cheer a town, COMFORT_CHEER with COMFORT_KINDS kinds of them, less
## with fewer; cloth and leather keep up to WARM_CLOTHES of the winter coughs away; and fine
## goods raise legitimacy by up to FINERY_LEGITIMACY.
const COMFORT_CHEER := 10.0
const COMFORT_KINDS := 4.0
const WARM_CLOTHES := 0.3
const FINERY_LEGITIMACY := 5.0
## The trade a town favours counts FAVOURED times; its fancy for each is from 1 - FANCY to
## 1 + FANCY times.
const FAVOURED := 2.0
const FANCY := 0.25
## What each trade needs within reach for its land to offer plenty for it (offers): tiles of
## clay, of ore, of woods, fields, tame animals, tiles of stone, tiles of shore, and bars of
## silver's worth of treasure.
const PLENTY_CLAYS := 12.0
const PLENTY_ORES := 8.0
const PLENTY_WOODS := 40.0
const PLENTY_FIELDS := 16.0
const PLENTY_HERDS := 16.0
const PLENTY_STONES := 40.0
const PLENTY_SHORE := 12.0
const PLENTY_TREASURE := 50.0
## What a town offers a smith with no ore within reach: its metal tools to mend.
const MENDING := 0.5
## Toolmakers get on this many times as fast at a workshop.
const WORKSHOP_CRAFT := 1.5
## The share of a hearth's fuel in a tent its household needs in a workshop (Towns.warmth): as
## in a house of timber.
const HOME_FUEL := Humans.HOUSE_FUEL
## The trade each tool belongs to, by Items.Kind, made of anything but metal: spears, bows,
## digging sticks, hoes, sickles, fishing rods, canoes, ploughs, rafts and shields at the
## carpenter's; nets, baskets and fish traps at the weaver's; stone axes and grinding stones at
## the masons'; pots at the pottery; swords at the smithy; and armour of hide at the tannery.
const TOOL_TRADES: Array[int] = [Trade.CARPENTER, Trade.CARPENTER, Trade.WEAVER, Trade.WEAVER, Trade.MASON,
		Trade.MASON, Trade.CARPENTER, Trade.CARPENTER, Trade.CARPENTER, Trade.POTTER, Trade.WEAVER, Trade.CARPENTER,
		Trade.CARPENTER, Trade.CARPENTER, Trade.CARPENTER, Trade.CARPENTER, Trade.SMITH, Trade.TANNER]


## The trade whose workshop or works `built` (a WorldData.Structure) is, or -1 for anything
## else.
static func trade_of(built: int) -> int:
	if built >= WorldData.Structure.POTTERY and built <= WorldData.Structure.SMOKEHOUSE:
		return built - WorldData.Structure.POTTERY
	if built >= WorldData.Structure.POTTERY_WORKS and built <= WorldData.Structure.CURING_HOUSE:
		return built - WorldData.Structure.POTTERY_WORKS
	return -1


## Whether `built` (a WorldData.Structure) is a works.
static func is_works(built: int) -> bool:
	return built >= WorldData.Structure.POTTERY_WORKS and built <= WorldData.Structure.CURING_HOUSE


## How many workshops town `t` wants: none before it's a village of SHOP_SIZE people, then one,
## and another for every SHOP_EVERY people more.
static func shops_wanted(towns: Towns, t: int) -> int:
	if towns.settled[t] < 2 or towns.size[t] < SHOP_SIZE:
		return 0
	return 1 + floori((towns.size[t] - SHOP_SIZE) / float(SHOP_EVERY))


## Whether town `t` could take up `trade`: it knows how, has something to work from, and for a
## fine trade, the people (FINE_SIZE).
static func can_take_up(world: WorldData, t: int, trade: int) -> bool:
	var towns := world.towns
	if trade in FINE and towns.size[t] < FINE_SIZE:
		return false
	match trade:
		Trade.POTTER:
			return towns.knows(t, Knowledge.Tech.POTTERY) and not towns._clays[t].is_empty()
		Trade.SMITH:
			return towns.metal_grade(t) >= 1
		Trade.CARPENTER:
			return towns.metal_grade(t) >= 1 and not towns._trees[t].is_empty()  # Joinery wants metal tools.
		Trade.WEAVER:
			return towns.knows(t, Knowledge.Tech.WEAVING) and not towns._fields[t].is_empty()
		Trade.DYER:
			return towns.knows(t, Knowledge.Tech.DYEING) and towns.workshop(t, Trade.WEAVER) >= 0
		Trade.TANNER:
			return world.wildlife.herd_of(t, Species.Kind.COW) >= 0 or world.wildlife.herd_of(t, Species.Kind.HORSE) >= 0
		Trade.MASON:
			return towns.knows(t, Knowledge.Tech.MASONRY) and not towns._stones[t].is_empty()
		Trade.BREWER:
			return towns.knows(t, Knowledge.Tech.BREWING) and not towns._fields[t].is_empty()
		Trade.BAKER:
			return towns.knows(t, Knowledge.Tech.GRINDING) and not towns._fields[t].is_empty()
		Trade.CHANDLER:
			return towns.knows(t, Knowledge.Tech.CANDLES) and towns._livestock[t] > 0
		Trade.GOLDSMITH:
			return towns.treasure(t) > 0.0
		Trade.SMOKER:
			return towns.knows(t, Knowledge.Tech.DRYING) and not towns._shore[t].is_empty()
	return false


## How much town `t`'s land (or stores) offers for `trade`, from 0 (little) to 1 (plenty: see
## PLENTY_CLAYS and the rest; at least MENDING for a smith).
static func offers(world: WorldData, t: int, trade: int) -> float:
	var towns := world.towns
	var plenty := 0.0
	match trade:
		Trade.POTTER:
			plenty = towns._clays[t].size() / PLENTY_CLAYS
		Trade.SMITH:
			plenty = maxf(towns._ores[t].size() / PLENTY_ORES, MENDING)
		Trade.CARPENTER:
			plenty = towns._trees[t].size() / PLENTY_WOODS
		Trade.WEAVER, Trade.DYER, Trade.BREWER, Trade.BAKER:
			plenty = towns._fields[t].size() / PLENTY_FIELDS
		Trade.TANNER, Trade.CHANDLER:
			plenty = towns._livestock[t] / PLENTY_HERDS
		Trade.MASON:
			plenty = towns._stones[t].size() / PLENTY_STONES
		Trade.GOLDSMITH:
			plenty = towns.treasure(t) / PLENTY_TREASURE
		Trade.SMOKER:
			plenty = towns._shore[t].size() / PLENTY_SHORE
	return minf(plenty, 1.0)


## The trade town `t` favours above the rest, from its place among the towns, the day it was
## founded and the town it split from (not its name, which changes with its people's tongue).
static func favoured(towns: Towns, t: int) -> int:
	return hash([t, towns.founded[t], towns.parent[t], "trade"]) % Trade.size()


## How readily town `t` takes up `trade` (see the top), with its leanings `lean`
## (Leanings.vector).
static func weigh(world: WorldData, t: int, trade: int, lean: PackedFloat64Array) -> float:
	var towns := world.towns
	var fancy := 1.0 + FANCY * (2.0 * (hash([t, towns.founded[t], towns.parent[t], trade]) % 1000) / 999.0 - 1.0)
	return (0.5 + offers(world, t, trade)) * exp(Leanings.weigh(lean, Leanings.Choice.TAKE_UP_POTTERY + trade)) \
			* (FAVOURED if trade == favoured(towns, t) else 1.0) * fancy


## The trade town `t` would take up next: the one it weighs best (weigh) of those it could take
## up and has no workshop for yet; -1 if there's none.
static func best_trade(world: WorldData, t: int, lean: PackedFloat64Array) -> int:
	var towns := world.towns
	var best := -1
	var best_weight := 0.0
	for trade in Trade.size():
		if towns.workshop(t, trade) >= 0 or not can_take_up(world, t, trade):
			continue
		var weight := weigh(world, t, trade, lean)
		if weight > best_weight:
			best = trade
			best_weight = weight
	return best


## How much of what a shift of `trade` uses up town `t` has, from 0 (none) to 1 (enough for a
## shift, or the trade uses nothing up).
static func on_hand(world: WorldData, t: int, trade: int) -> float:
	var needed := USED[trade]
	if needed <= 0.0:
		return 1.0
	return minf(_stock(world, t, USES[trade]) / needed, 1.0)


## A shift's work done at workshop `tile` by one of town `t`'s people on `day`: its materials
## used up, and its goods made (a share of a load with too little to hand, Industry.MILL_GOODS
## loads with its trade's mill); and a lesson learned of what its trade teaches (TEACHES).
static func work(world: WorldData, t: int, tile: int, day: int) -> void:
	var trade := trade_of(world.structure[tile])
	if trade < 0:
		return  # Burned, or pulled down, while they were on their way.
	var towns := world.towns
	var share := on_hand(world, t, trade)
	_use(world, t, USES[trade], USED[trade] * share)
	towns.goods[t * Trade.size() + trade] += share * (Industry.MILL_GOODS if Industry.has_mill_for(towns, t, trade) else 1.0)
	if TEACHES[trade] >= 0:
		towns.learn_lessons(world, t, TEACHES[trade], 1.0, day)


## A town's goods wear out, WEAR of them a month.
static func monthly(world: WorldData, t: int) -> void:
	var goods := world.towns.goods
	for k in range(t * Trade.size(), (t + 1) * Trade.size()):
		goods[k] *= 1.0 - WEAR


## How near town `t` is to plenty of the goods of `trade` (PLENTY_EACH loads a head), from 0 to
## 1.
static func share(towns: Towns, t: int, trade: int) -> float:
	return minf(towns.goods[t * Trade.size() + trade] / (maxf(towns.size[t], 1.0) * PLENTY_EACH), 1.0)


## The kinds of everyday goods town `t` has in plenty, each counting as far as it's near
## plenty (share).
static func comfort(towns: Towns, t: int) -> float:
	var kinds := 0.0
	for trade in Trade.size():
		if not trade in FINE:
			kinds += share(towns, t, trade)
	return kinds


## How well town `t`'s people are clothed against the cold, from 0 to 1: its cloth and leather.
static func warmth(towns: Towns, t: int) -> float:
	return (share(towns, t, Trade.WEAVER) + share(towns, t, Trade.TANNER)) / 2.0


## How much finery town `t` has, from 0 to 1: its fine goods.
static func finery(towns: Towns, t: int) -> float:
	var fine := 0.0
	for trade in FINE:
		fine += share(towns, t, trade)
	return fine / FINE.size()


## "potters and smiths · pots and metalware in plenty, little cloth", or empty for a town
## with no workshops.
static func describe(towns: Towns, t: int) -> String:
	var trades := PackedStringArray()
	var plenty := PackedStringArray()
	var short := PackedStringArray()
	for trade in Trade.size():
		if towns.workshop(t, trade) < 0:
			continue
		trades.append(PLURALS[trade])
		(plenty if share(towns, t, trade) >= 1.0 else short).append(GOODS[trade])
	if trades.is_empty():
		return ""
	var text := Towns._list(trades)
	if not plenty.is_empty():
		text += " · %s in plenty" % Towns._list(plenty)
	if not short.is_empty():
		text += "%s %s" % [", little" if not plenty.is_empty() else " · little", Towns._list(short)]
	return text


## What someone at work in workshop `tile` is doing: "throwing pots".
static func work_name(world: WorldData, tile: int) -> String:
	var trade := trade_of(world.structure[tile]) if tile >= 0 else -1
	return WORK[trade] if trade >= 0 else "working a trade"


## How much of a stock town `t` has for its trades to use up: of food, only what's beyond
## SURPLUS_FOOD days a head.
static func _stock(world: WorldData, t: int, stock: int) -> float:
	var towns := world.towns
	match stock:
		Stock.CLAY:
			return towns.clay[t]
		Stock.WOOD:
			return towns.wood[t]
		Stock.STONE:
			return towns.stone[t]
		Stock.FOOD:
			return maxf(towns.food[t] - SURPLUS_FOOD * towns.size[t], 0.0)  # Only from a surplus.
		Stock.TREASURE:
			return towns.gold[t] + towns.silver[t]
		Stock.CLOTH:
			return towns.goods[t * Trade.size() + Trade.WEAVER]
	return 0.0


## Uses up `amount` of a stock of town `t`'s: of its gold and silver, from whichever it has
## most of.
static func _use(world: WorldData, t: int, stock: int, amount: float) -> void:
	if amount <= 0.0:
		return
	var towns := world.towns
	match stock:
		Stock.CLAY:
			towns.clay[t] = maxf(towns.clay[t] - amount, 0.0)
		Stock.WOOD:
			towns.wood[t] = maxf(towns.wood[t] - amount, 0.0)
		Stock.STONE:
			towns.stone[t] = maxf(towns.stone[t] - amount, 0.0)
		Stock.FOOD:
			towns.food[t] = maxf(towns.food[t] - amount, 0.0)
		Stock.TREASURE:
			if towns.gold[t] >= towns.silver[t]:
				towns.gold[t] = maxf(towns.gold[t] - amount, 0.0)
			else:
				towns.silver[t] = maxf(towns.silver[t] - amount, 0.0)
		Stock.CLOTH:
			towns.goods[t * Trade.size() + Trade.WEAVER] = maxf(towns.goods[t * Trade.size() + Trade.WEAVER] - amount, 0.0)
