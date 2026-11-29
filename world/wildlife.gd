class_name Wildlife
extends RefCounted
## The wild animals on a world, and how they live (see Species for each kind).
##
## Each animal is a slot in a set of packed arrays, one value per animal, which keeps
## thousands of them quick to simulate. An empty slot has species Species.NONE, and the
## next animal born takes it.
##
## Animals live in groups: herds and bands follow a leader, and warrens and flocks keep a
## fixed home. Each animal takes a turn every TURN_DAYS days, and the turns are staggered
## so each day only does a share of them. On its turn an animal:
## - drinks if it's by water. Herds drink together: the leader takes them to water once
##   it's been too long, and the rest drink when it does. Rabbits live off their food, and
##   in winter everyone makes do with snow.
## - eats what grows where it stands: ripe wild food and crops, and forage (grass and
##   leaves, which it eats down and which grows back). Grazing turns tall grass and
##   flowers into short grass, can ruin young crops, and browsing can kill seedlings.
## - moves on when the food runs low, when it strays too far from its group, or just to
##   wander, picking the neighbouring tile with the most food and the cover its kind likes.
## Once a month, each on its own day of it, the animals have a check: the young are born
## in their season, and the old, weak and unlucky die. On the first of the month groups
## that have grown too big split, and each spring a kind that has all but died out gets a
## new group wandering in from beyond the edge of the map, as wildlife does.
##
## Wolves hunt the rest. They get hungrier each turn instead of grazing, and once any of a
## pack is hungry, its leader picks out prey it can scent nearby, favouring the young, old
## and weak, and the whole pack runs it down. Whoever reaches it attacks, with better odds
## the more of the pack is there, and the pack shares the kill: the grown wolves eat their
## fill first, the oldest first, and the young get what's left. So when hunting is poor
## the young starve first and the pack shrinks to what it can feed, rather than all of it
## starving at once. Animals that sense wolves close by run away, and pay for it in
## condition. Each tile keeps a list of the animals on it, so finding the animals near a
## place doesn't mean looking at all of them.
##
## A group may belong to a town (herd_owner): its tame hens, cattle or horses (see Towns).
## Tame groups live around their town's pen, or its fire, the herds led out to graze and
## back. Their keepers water them, feed them when grazing runs short, keep them off the
## crops and see off wolves and hunters, so they don't run, and nothing hunts them; and they
## breed whatever the wild ones number, up to a group's worth.
##
## Everything random comes from the world seed and the date, so the animals of a world
## always live the same lives.

## Days between an animal's turns. Walking from one tile to the next takes this long.
const TURN_DAYS := 3
## Days that forage eaten bare takes to grow back in spring and summer. It grows at half
## that speed in autumn, and not at all in winter: MONTH_GROWTH is each month's rate.
const REGROWTH_DAYS := 30.0
const MONTH_GROWTH: Array[float] = [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 0.5, 0.5, 0.5, 0.0, 0.0, 0.0]
## Days of growing in a whole year: MONTH_GROWTH added up.
const GROWING_DAYS_PER_YEAR := 225.0
## Forage on each kind of ground cover (WorldData.Vegetation) at full growth on the richest
## soil, in forage units. Poorer soil holds less.
const PLANT_FORAGE: Array[float] = [0.1, 0.8, 1.2, 0.9, 0.5, 0.3, 0.8, 0.8, 0.8, 0.6]
## How much of that each kind of ground (WorldData.Terrain) lets grow.
const GROUND_FORAGE: Array[float] = [1.0, 0.9, 0.4, 0.0, 0.0, 0.0, 0.3, 0.8, 0.3, 1.0]
## What a tile of each counts for in the wildlife the land supports (see count_support).
const HABITAT_WOODS := 1.3
const HABITAT_MEADOWS := 1.0
const HABITAT_OTHER := 0.4
## Grazing turns tall grass into short grass once less than this share of its forage is
## left, and flowers once less than FLOWERS_GRAZED is.
const TALL_GRASS_GRAZED := 0.3
const FLOWERS_GRAZED := 0.4
## Animals stay and eat while their tile holds this many turns' worth of food. A herd's
## leader counts the food its herd needs, up to HERD_APPETITE animals' worth, so it moves
## the herd on to fresh grazing before the followers go hungry.
const TURNS_OF_FOOD := 1.5
const HERD_APPETITE := 4
## Animals stay in condition eating this share of what they need, gain it eating more and
## lose it eating less, at ENERGY_RATE per turn for each share above or below. A starving
## animal lasts about six weeks.
const FED := 0.65
const ENERGY_RATE := 0.1
## Water this many steps away or less is close enough to drink from.
const DRINKING_DISTANCE := 1
## A grazing animal that has gone PARCHED times as long as its kind goes between drinks
## (cut off from water for months) loses THIRST_DRAIN of its condition every turn until it
## drinks, and dies of thirst at none. Snow quenches thirst in winter, and wolves get much of
## their water from their prey.
const PARCHED := 6
const THIRST_DRAIN := 0.05
## Water further than this is too far to find; water_distance stops counting here.
const FAR_FROM_WATER := 60

## Herd leaders look this many tiles ahead in each direction for better grazing.
const LOOK_AHEAD := 3
## A herd spreads out a tile further for every this many animals in it, beyond its kind's
## RANGE, so big herds don't eat their patch bare.
const ANIMALS_PER_EXTRA_TILE := 5
## A group that splits keeps about this share of its kind's GROUP_MAX.
const SPLIT_TO := 0.6
## A kind down to less than this share of what the land supports gets newcomers each
## spring, from beyond the edge of the map. Small worlds help their animals more
## (small_world_help): newcomers come while a kind is further from dying out, and as soon as
## it has, whatever the season.
const NEWCOMERS_BELOW := 0.2
## What's left of a kill, and of a deer, cow or horse that died of hunger, illness or old
## age, lies as a carcass for CARCASS_DAYS (twice as long in the cold of winter), and
## wolves come back to it or scavenge it. Less meat than SMALL_CARCASS isn't worth it.
const CARCASS_DAYS := 15
const SMALL_CARCASS := 0.5

## What an animal is doing, for drawing it.
enum Pose { STAND, WALK, GRAZE, LIE }
## Why an animal died.
enum Death { STARVED, OLD_AGE, ILLNESS, OVERCROWDING, KILLED, HUNTED, THIRST, SLAUGHTERED }
enum _Roll { WANDER, GALLOP, REST, DEATH, BIRTH, LITTER, MALE, SPLIT, TRAMPLE, BROWSE, ATTACK }

## How the animals are spread: a WorldSettings.Amount.
var abundance := WorldSettings.Amount.NORMAL

# One value per animal slot.
var species := PackedByteArray()  # A Species.Kind, or Species.NONE for an empty slot.
var male := PackedByteArray()
var born := PackedInt32Array()  # The day it was born; before the world began for the first animals.
var tile := PackedInt32Array()  # Where it is.
var energy := PackedFloat32Array()  # From 0 (starving) to 1 (well fed).
var thirst := PackedByteArray()  # Days since it last drank.
var herd := PackedInt32Array()  # Its group.
var look := PackedByteArray()  # Its coat, and where it stands in its tile. Never changes.
var litters := PackedByteArray()  # Litters born this year.
var pose := PackedByteArray()  # A Pose.
var facing_left := PackedByteArray()
# Where each animal walked from, and on which day the walk began, for drawing it. Not saved.
var last_tile := PackedInt32Array()
var step_day := PackedInt32Array()

# One value per group.
var herd_species := PackedByteArray()  # A Species.Kind, or Species.NONE once it's gone.
var herd_leader := PackedInt32Array()  # Herds and bands: the animal leading it.
var herd_home := PackedInt32Array()  # Warrens and flocks: their warren or roost.
var herd_size := PackedInt32Array()
var herd_owner := PackedInt32Array()  # The town that keeps it, for a tame group; -1 for a wild one.

## Animals of each Species.Kind, and how many the land can support. Not saved.
var counts := PackedInt32Array()
var supported := PackedInt32Array()
## Tame animals of each Species.Kind (counted in `counts` too), and every tame animal's slot,
## with a 1 in _tame_listed for each slot listed. Some listed may since have died or gone
## wild: tame_animals tidies the list. Not saved.
var tame_counts := PackedInt32Array()
var _tame := PackedInt32Array()
var _tame_listed := PackedByteArray()
## Deaths since the world was loaded, by kind and cause: the count for a Species.Kind and
## a Death is at kind * Death.size() + cause. Not saved.
var deaths := PackedInt32Array()
## For each tile, how many steps it is to water an animal could drink from, up to
## FAR_FROM_WATER. Not saved.
var water_distance := PackedByteArray()
## The land a step from water, which floods in a wet year (see Weather). Listed along with
## water_distance; not saved.
var floodplain := PackedInt32Array()
## Animals whose look or place changed since they were last drawn. The world scene draws
## them and clears the list. Not saved.
var changed := PackedInt32Array()
var _free_slots := PackedInt32Array()
## The neighbours of every tile, six to a tile in HexGrid.Direction order, -1 off the map.
## Looking them up here is much quicker than working them out. Not saved.
var _neighbours := PackedInt32Array()
## The HexGrid.Direction each herd is heading in, or NO_HEADING. Not saved.
var _heading := PackedByteArray()
const NO_HEADING := 255
## The animal each pack of hunters is after, or -1, and its birthday, so that a pack whose
## prey has died doesn't go after whatever takes its slot. Not saved.
var _hunt_target := PackedInt32Array()
var _hunt_born := PackedInt32Array()
## The lowest condition among each pack's wolves since its leader's last turn: the pack
## hunts when any of it is hungry. Not saved.
var _pack_low := PackedFloat32Array()
## For groups where only one mother a year has young, the last year one did, or -1. Not
## saved: worked out from the mothers' litters when a world loads.
var _litter_year := PackedInt32Array()
## The path each pack's leader is following to its prey (group: PackedInt32Array) and
## where the prey was when it set off (group: tile), and the group of prey each pack has
## given up on until _give_up_until. Not saved.
var _paths := {}
var _path_goals := {}
var _given_up := PackedInt32Array()
var _give_up_until := PackedInt32Array()
## Tiles a path search may look at before settling for the closest it got.
const PATH_BUDGET := 600
const SHORT_PATH_BUDGET := 150
## Which animals stand on each tile: the first is _tile_first[tile], and each one's
## _tile_next is the next on the same tile, or -1. Not saved.
var _tile_first := PackedInt32Array()
var _tile_next := PackedInt32Array()
## Carcasses (tile: Vector2(meat, last day before it's spoiled)). Not saved.
var _carcasses := {}
## The prey index: prey groups by the square of the map they're in, PREY_CELL tiles a side,
## so a search for prey only looks at the squares around it. The groups in square c are
## _cell_groups[_cell_start[c]] up to (not including) _cell_groups[_cell_start[c + 1]].
## Alongside it, each wolf pack with a den, and its den. Made by _index_prey, and not saved.
const PREY_CELL := 16
var _cell_start := PackedInt32Array()
var _cell_groups := PackedInt32Array()
var _den_groups := PackedInt32Array()
var _den_tiles := PackedInt32Array()
var _prey_indexed := -1000
## The day being simulated, for animals that die outside their own turn. Not saved.
var _day := 0
## Tiles that wolves are close to: the day until which they are dangerous, and where the
## wolf was. Not saved.
var _danger_until := PackedInt32Array()
var _danger_from := PackedInt32Array()

# Lookup tables for each Species.Kind, indexed by WorldData.Vegetation: how well it lives
# off each kind of plant, and how much it likes the cover (in summer, and in winter).
static var _diet: Array[PackedFloat32Array] = []
static var _likes: Array[PackedFloat32Array] = []
static var _winter_likes: Array[PackedFloat32Array] = []
# Days of growth from the start of a year to the start of each month, and in a whole year.
static var _growth_before := PackedFloat32Array()
static var _growth_per_year := 0.0


static func _static_init() -> void:
	for kind: int in Species.Kind.values():
		var diet := PackedFloat32Array()
		var likes := PackedFloat32Array()
		var winter_likes := PackedFloat32Array()
		for plants: int in WorldData.Vegetation.values():
			var woods := plants == WorldData.Vegetation.TREES or plants == WorldData.Vegetation.PINES
			var cover := Species.LIKES_OPEN[kind]
			if woods:
				diet.append(Species.BROWSE_DIET[kind])
				cover = Species.LIKES_WOODS[kind]
			elif plants == WorldData.Vegetation.BERRIES:
				diet.append(Species.BUSH_DIET[kind])
				cover = Species.LIKES_BUSHES[kind]
			else:
				diet.append(Species.GRASS_DIET[kind])
				if plants == WorldData.Vegetation.TALL_GRASS or plants == WorldData.Vegetation.FLOWERS:
					cover = Species.LIKES_TALL[kind]
				elif plants == WorldData.Vegetation.NONE:
					cover = Species.LIKES_BARE[kind]
			likes.append(cover)
			winter_likes.append(cover + (Species.WINTER_SHELTER[kind] if woods else 0.0))
		_diet.append(diet)
		_likes.append(likes)
		_winter_likes.append(winter_likes)
	for month in MONTH_GROWTH.size():
		_growth_before.append(_growth_per_year)
		_growth_per_year += MONTH_GROWTH[month] * WorldData.DAYS_PER_MONTH


## The number of animal slots, some of which may be empty.
func slot_count() -> int:
	return species.size()


## Fills a newly made world with animals in their natural homes: about two thirds of what
## the land can support, in groups of their usual size.
func populate(world: WorldData, amount: WorldSettings.Amount) -> void:
	abundance = amount
	prepare(world)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([world.world_seed, "wildlife"])
	for kind: int in Species.Kind.values():
		_populate_kind(world, kind, rng)
	changed.clear()


## Adds one kind of animal to a world that has none of them yet, as populate would have.
func populate_kind(world: WorldData, kind: Species.Kind) -> void:
	prepare(world)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([world.world_seed, "wildlife", kind])
	_populate_kind(world, kind, rng)
	changed.clear()


func _populate_kind(world: WorldData, kind: int, rng: RandomNumberGenerator) -> void:
	var wanted := int(supported[kind] * 0.65)
	var homes := PackedInt32Array()
	var placed := 0
	for attempt in maxi(wanted, 1) * 400:
		if placed >= wanted:
			break
		var spot := rng.randi_range(0, world.terrain.size() - 1)
		if _near_any(world, homes, spot, Species.SPACING[kind]) or not _good_home(world, kind, spot):
			continue
		homes.append(spot)
		placed += _found_group(world, kind, spot, rng.randi_range(Species.GROUP_MIN[kind], Species.GROUP_MAX[kind]), rng)


## Starts a new group of `size` animals of this kind at a tile and around it, and returns
## how many it holds. Rabbits and chickens make it their warren or roost.
func add_group(world: WorldData, kind: Species.Kind, at: int, size: int) -> int:
	if counts.size() != Species.Kind.size():
		prepare(world)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([world.world_seed, "group", at, world.day])
	return _found_group(world, kind, at, size, rng)


## Works out what isn't saved: where water is, how many animals there are and how many
## the land supports, and which slots are free. Call it once a world is made or loaded.
func prepare(world: WorldData) -> void:
	world.ensure_neighbour_table()
	_neighbours = world.neighbour_table
	if water_distance.size() != world.terrain.size():
		water_distance = _water_distance(world)
	if herd_owner.size() != herd_species.size():
		# Saves from before herding: every group is wild.
		herd_owner.resize(herd_species.size())
		herd_owner.fill(-1)
	_heading.resize(herd_species.size())
	_heading.fill(NO_HEADING)
	_hunt_target.resize(herd_species.size())
	_hunt_target.fill(-1)
	_hunt_born.resize(herd_species.size())
	_pack_low.resize(herd_species.size())
	_pack_low.fill(1.0)
	_litter_year.resize(herd_species.size())
	_litter_year.fill(-1)
	_given_up.resize(herd_species.size())
	_given_up.fill(-1)
	_give_up_until.resize(herd_species.size())
	_give_up_until.fill(0)
	_paths.clear()
	_path_goals.clear()
	_carcasses.clear()
	_prey_indexed = -1000
	_danger_until.resize(world.terrain.size())
	_danger_until.fill(-1)
	_danger_from.resize(world.terrain.size())
	_tile_first.resize(world.terrain.size())
	_tile_first.fill(-1)
	_tile_next.resize(species.size())
	_tile_next.fill(-1)
	counts.resize(Species.Kind.size())
	counts.fill(0)
	tame_counts.resize(Species.Kind.size())
	tame_counts.fill(0)
	_tame.clear()
	_tame_listed.resize(species.size())
	_tame_listed.fill(0)
	deaths.resize(Species.Kind.size() * Death.size())
	_free_slots.clear()
	last_tile = tile.duplicate()
	step_day.resize(species.size())
	step_day.fill(world.day)
	for i in species.size():
		if species[i] == Species.NONE:
			_free_slots.append(i)
		else:
			counts[species[i]] += 1
			_link(i, tile[i])
			if herd_owner[herd[i]] >= 0:
				tame_counts[species[i]] += 1
				_list_tame(i)
			# Litters count from the first month of spring, so they're this year's from then on.
			if Species.ONE_LITTER_A_GROUP[species[i]] and litters[i] >= Species.LITTERS[species[i]] \
					and world.month() >= Species.BIRTH_FIRST[species[i]]:
				_litter_year[herd[i]] = world.year() - 1
	count_support(world)


## The animals of each kind the land supports (supported): Species.DENSITY of them for every
## thousand tiles of land, counting each tile of woods as HABITAT_WOODS of a tile, meadows as
## HABITAT_MEADOWS and the rest (bare ground, fields, wild crops) as HABITAT_OTHER, so woods
## draw wildlife, meadows less so, and clearing them drives it off. A new world, about a
## fifth woods and two thirds meadows, counts about as much as its land. Counted when the
## animals are got ready and at the start of each year.
func count_support(world: WorldData) -> void:
	var plants := world.vegetation
	var land := world.terrain.size() - world.terrain.count(WorldData.Terrain.SHALLOW_WATER) \
			- world.terrain.count(WorldData.Terrain.DEEP_WATER) - world.terrain.count(WorldData.Terrain.IMPASSABLE_MOUNTAIN)
	var woods := plants.count(WorldData.Vegetation.TREES) + plants.count(WorldData.Vegetation.PINES)
	var meadows := plants.count(WorldData.Vegetation.GRASS) + plants.count(WorldData.Vegetation.TALL_GRASS) \
			+ plants.count(WorldData.Vegetation.FLOWERS) + plants.count(WorldData.Vegetation.BERRIES)
	var habitat := woods * HABITAT_WOODS + meadows * HABITAT_MEADOWS + maxi(land - woods - meadows, 0) * HABITAT_OTHER
	var share: float = [0.0, 0.5, 1.0, 2.0][abundance]
	supported.resize(Species.Kind.size())
	for kind: int in Species.Kind.values():
		supported[kind] = roundi(Species.DENSITY[kind] * habitat / 1000.0 * share)


## The animals' day: see advance_part.
func advance_day(world: WorldData) -> void:
	advance_part(world, 0.0, 1.0)


## Part of the animals' day, from `from` to `to` (shares of it, from 0 to 1), so that a
## day's work can be spread over several frames. The day starts with what comes once a
## day: a thirtieth of the animals have their monthly check (the young are born in their
## season, and the old and unlucky die), and on the first of the month groups that have
## grown too big split and wolf packs sort themselves out. Then the animals whose turn it
## is take it, in order: this part does its share of them.
func advance_part(world: WorldData, from: float, to: float) -> void:
	if species.is_empty() or to <= from:
		return
	if counts.size() != Species.Kind.size():
		prepare(world)
	var day := world.day
	_day = day
	if from == 0.0:
		if day % WorldData.DAYS_PER_MONTH == 0:
			_new_month(world, day)
		_monthly_checks(world, day)
		_split_oversized(world, day)
	var today := growing_days(day)
	var winter := world.month() >= 9
	var likes := _winter_likes if winter else _likes
	var first := day % TURN_DAYS
	var turns := maxi(ceili(float(species.size() - first) / TURN_DAYS), 0)
	for k in range(int(turns * from), int(turns * to)):
		var i := first + k * TURN_DAYS
		if species[i] != Species.NONE:
			_take_turn(world, i, day, today, winter, likes)


## The share of a tile's forage still there to eat, from 0 (eaten bare) to 1 (full grown),
## counting what has grown back since it was last eaten.
static func forage_left(world: WorldData, i: int, day: int) -> float:
	return _forage_left(world, i, growing_days(day))


## The forage a tile holds when full grown, this year: less in a drought (see Weather).
static func forage_capacity(world: WorldData, i: int) -> float:
	return PLANT_FORAGE[world.vegetation[i]] * GROUND_FORAGE[world.terrain[i]] * (0.3 + 0.7 * world.fertility[i]) \
			* world.weather.growth_at(world, i)


## The animals within `reach` steps of a tile.
func animals_near(world: WorldData, cell: Vector2i, reach: int) -> PackedInt32Array:
	return _animals_within(world, world.index_of(cell), reach)


## Animals that sense danger near `here` (people on the hunt) run from it, as from wolves.
func scare(_world: WorldData, here: int, day: int) -> void:
	_mark_danger(here, day)


## An animal killed by people. They take all of it, so it leaves no carcass.
func kill(_world: WorldData, i: int) -> void:
	_remove(i, Death.HUNTED)


## How much easier an animal is to bring down than a healthy grown one (see _weakness).
func weakness(i: int, day: int) -> float:
	return _weakness(i, day)


## The groups of animals that hunters go after (herds, warrens and flocks) listed in the
## squares of the map within `reach` tiles of `at`; some may be a little further off.
func groups_near(world: WorldData, at: int, reach: int) -> PackedInt32Array:
	return _prey_groups_near(world, at, reach)


## Where a group is: its warren or roost, or where its leader is. -1 if it has no leader.
func group_position(group: int) -> int:
	return _where_group_is(group)


## The animal a pack of hunters is after, or -1.
func hunting(group: int) -> int:
	var target := _hunt_target[group] if group < _hunt_target.size() else -1
	return target if target >= 0 and _is_prey(target) and born[target] == _hunt_born[group] else -1


func is_young(i: int, day: int) -> bool:
	return day - born[i] < Species.ADULT_YEARS[species[i]] * WorldData.DAYS_PER_YEAR


# --- Tame animals ------------------------------------------------------------------------------

## The town that keeps an animal, or -1 for a wild one.
func owner_of(i: int) -> int:
	return herd_owner[herd[i]]


## The tame group of this kind that town `t` keeps, or -1. It looks at every group, so it's
## for things that happen seldom.
func herd_of(t: int, kind: int) -> int:
	for group in herd_owner.size():
		if herd_owner[group] == t and herd_species[group] == kind:
			return group
	return -1


## Every tame animal (their slots).
func tame_animals() -> PackedInt32Array:
	var kept := 0
	for k in _tame.size():
		var i := _tame[k]
		if species[i] != Species.NONE and herd_owner[herd[i]] >= 0:
			_tame[kept] = i
			kept += 1
		else:
			_tame_listed[i] = 0
	_tame.resize(kept)
	return _tame


## An animal becomes town `t`'s: caught wild, or taken from another town. It joins the town's
## tame group of its kind (a new one, whose home is `home`, if the town has none) and makes
## for it. Returns the group.
func tame(i: int, t: int, home: int) -> int:
	var kind := species[i]
	var group := herd_of(t, kind)
	if group < 0:
		group = _new_group(kind, home)
		herd_owner[group] = t
	if herd[i] != group:
		_change_group(i, group)
	var leader := herd_leader[group]
	if not Species.ANCHORED[kind] and (leader < 0 or species[leader] == Species.NONE or herd[leader] != group):
		herd_leader[group] = i
	pose[i] = Pose.STAND
	changed.append(i)
	return group


## Town `t`'s tame groups go wild again, as when it is no more. Flocks keep their roost.
func release_herds(t: int) -> void:
	for group in herd_owner.size():
		if herd_owner[group] != t:
			continue
		herd_owner[group] = -1
		var kind := herd_species[group]
		if kind != Species.NONE:
			tame_counts[kind] -= herd_size[group]
			if not Species.ANCHORED[kind]:
				herd_home[group] = -1


## Town `t`'s tame groups make their home at `home` (its new pen, or its new camp's fire).
func move_herds(t: int, home: int) -> void:
	for group in herd_owner.size():
		if herd_owner[group] == t:
			herd_home[group] = home


## Town `t`'s tame animal `i` is led along by one of its people, to tile `at`, if it can
## walk there.
func lead(world: WorldData, i: int, t: int, at: int, day: int) -> void:
	if i < species.size() and species[i] != Species.NONE and herd_owner[herd[i]] == t and tile[i] != at \
			and Species.can_enter(species[i], world.terrain[at]):
		_walk(world, i, tile[i], at, day)


## A tame animal is slaughtered for its meat.
func slaughter(i: int) -> void:
	_remove(i, Death.SLAUGHTERED)


## "Deer: stag, 4 years old · grazing · herd of 6 · well fed", for the HUD. A tame animal's
## group is its `keeper`'s: "Ostra's herd of 6".
@warning_ignore("integer_division")
func describe(i: int, day: int, keeper := "") -> String:
	var kind := species[i]
	var years := (day - born[i]) / WorldData.DAYS_PER_YEAR
	var months := (day - born[i]) / WorldData.DAYS_PER_MONTH
	var what: String = Species.YOUNG_NAMES[kind] if is_young(i, day) \
			else (Species.MALE_NAMES[kind] if male[i] else Species.FEMALE_NAMES[kind])
	var age := "%d %s old" % [years, "year" if years == 1 else "years"] if years >= 1 \
			else "%d %s old" % [months, "month" if months == 1 else "months"]
	var doing: String = ["standing", "on the move", "grazing", "resting"][pose[i]]
	if Species.HUNTS[kind]:
		var prey := hunting(herd[i])
		doing = "hunting " + Species.NAMES[species[prey]] if prey >= 0 \
				else ["standing", "on the move", "eating", "resting"][pose[i]]
	var condition := "well fed" if energy[i] > 0.6 else ("hungry" if energy[i] > 0.25 else "starving")
	if Species.DRINKS_EVERY[kind] > 0 and thirst[i] >= Species.DRINKS_EVERY[kind]:
		condition += ", thirsty"
	var group := "%s of %d" % [Species.GROUP_NAMES[kind], herd_size[herd[i]]]
	if not keeper.is_empty():
		group = "%s's %s" % [keeper, group]
	return "%s: %s, %s · %s · %s · %s" % [Species.NAMES[kind].capitalize(), what, age, doing, group, condition]


# --- An animal's turn -----------------------------------------------------------------------

func _take_turn(world: WorldData, i: int, day: int, today: float, winter: bool, likes: Array[PackedFloat32Array]) -> void:
	var kind := species[i]
	if Species.HUNTS[kind]:
		_hunt_turn(world, i, day, today, winter, likes)
		return
	var here := tile[i]
	var group := herd[i]
	var tame := herd_owner[group] >= 0
	if _danger_until[here] >= day and Species.FLEE_STEPS[kind] > 0 and not tame:
		# Wolves (or hunters)! It runs instead of eating, which costs it condition, and runs
		# towards its herd's leader, or its warren or roost, when it can.
		var toward := herd_home[group]
		if not Species.ANCHORED[kind]:
			var leader := herd_leader[group]
			toward = tile[leader] if leader >= 0 and leader != i and species[leader] != Species.NONE \
					and herd[leader] == group else -1
		var away := here
		for step in Species.FLEE_STEPS[kind]:
			var further := _step_away(world, kind, away, _danger_from[here], likes, toward)
			if further < 0:
				break
			away = further
		if away != here:
			energy[i] = maxf(energy[i] - FED * ENERGY_RATE * 0.5, 0.0)
			_walk(world, i, here, away, day)
			return
	# Who leads: warren and flock animals look after themselves, and a herd follows its
	# leader. When the leader is gone, the first to notice takes over.
	var leads := Species.ANCHORED[kind]
	var anchor := herd_home[group] if leads else -1
	if not leads:
		var leader := herd_leader[group]
		if leader < 0 or species[leader] == Species.NONE or herd[leader] != group:
			herd_leader[group] = i
			leader = i
		leads = leader == i
		if not leads:
			anchor = tile[leader]
		elif tame:
			anchor = herd_home[group]  # A tame herd is led out from its pen to graze, and back.
	var thirsty := false
	if tame:
		thirst[i] = 0  # Its keepers water it.
	elif Species.DRINKS_EVERY[kind] > 0:
		var near := DRINKING_DISTANCE if leads else DRINKING_DISTANCE + Species.RANGE[kind]
		thirst[i] = 0 if winter or water_distance[here] <= near else mini(thirst[i] + TURN_DAYS, 255)
		thirsty = leads and thirst[i] >= Species.DRINKS_EVERY[kind]
		if thirst[i] >= Species.DRINKS_EVERY[kind] * PARCHED and _parched(i, kind):
			return
	var food_here := _eat(world, i, kind, here, day, today, tame)
	if energy[i] <= 0.0:
		_remove(i, Death.STARVED)
		return
	var next := -1
	var reach := Species.RANGE[kind]
	if tame and leads and not Species.ANCHORED[kind]:
		reach = Humans.TAME_RANGE
	elif not Species.ANCHORED[kind]:
		reach += floori(herd_size[group] / float(ANIMALS_PER_EXTRA_TILE))
	if anchor >= 0 and _distance(world, here, anchor) > reach:
		next = _step_towards(world, kind, here, anchor)
		if next < 0 and tame:
			# Cut off from home (its town moved camp round a lake, say): its keepers fetch it.
			_place(i, anchor)
			return
	elif thirsty:
		next = _step_to_water(world, kind, here)
	if next < 0:
		var appetite := Species.DAILY_FOOD[kind] * TURN_DAYS * TURNS_OF_FOOD
		if leads and not Species.ANCHORED[kind]:
			appetite *= mini(herd_size[group], HERD_APPETITE)
		if food_here < appetite or _chance(world, i, day, _Roll.WANDER) < Species.WANDER[kind]:
			if leads and not Species.ANCHORED[kind] and not tame:
				next = _lead_on(world, i, kind, here, group, day, today, likes)
			else:
				next = _best_step(world, i, kind, here, anchor, reach, day, today, likes)
	if next < 0:
		_settle(world, i, kind, day)
		return
	if _chance(world, i, day, _Roll.GALLOP) < Species.GALLOP[kind]:
		# A gallop: on another tile in the same direction, if it can.
		var further := _step_beyond(world, kind, here, next)
		if further >= 0:
			next = further
	_walk(world, i, here, next, day)


## Eats what it can where it stands: ripe food first, then forage. Gains or loses
## condition by how well it ate, and leaves its mark on the land. Returns the food left
## there for it. A `tame` animal is kept off the crops (it grazes a field but doesn't eat
## or trample its crop), and when grazing runs short, as it does around a village in late
## winter, its keepers make it up with hay and straw, so it keeps its condition.
func _eat(world: WorldData, i: int, kind: int, here: int, day: int, today: float, tame := false) -> float:
	var need := Species.DAILY_FOOD[kind] * TURN_DAYS
	var eaten := 0.0
	var plants := world.vegetation[here]
	var ground := world.terrain[here]
	var food_plant := Plants.IS_FOOD[plants] == 1
	var eats_food := Species.EATS_FOOD[kind] and not (tame and ground == WorldData.Terrain.FARMLAND)
	if food_plant and eats_food and world.food[here] >= WorldSimulation.TRACE:
		eaten = minf(need, world.food[here])
		world.food[here] -= eaten
		if world.food[here] < WorldSimulation.TRACE:
			world.food[here] = 0.0
			world.changed_tiles.append(here)
	var diet := _diet_on(kind, plants, ground)
	var capacity := PLANT_FORAGE[plants] * GROUND_FORAGE[ground] * (0.3 + 0.7 * world.fertility[here]) \
			* world.weather.growth_at(world, here)  # forage_capacity, without a call.
	var left := _forage_left(world, here, today)
	if eaten < need and diet > 0.0 and capacity > 0.0:
		var taken := minf((need - eaten) / diet, left * capacity)
		eaten += taken * diet
		left -= taken / capacity
		world.forage[here] = left
		world.forage_grown[here] = today
		# Grazed down, tall grass and flowers become short grass.
		if (plants == WorldData.Vegetation.TALL_GRASS and left < TALL_GRASS_GRAZED) \
				or (plants == WorldData.Vegetation.FLOWERS and left < FLOWERS_GRAZED):
			world.vegetation[here] = WorldData.Vegetation.GRASS
			world.changed_tiles.append(here)
		elif food_plant and ground == WorldData.Terrain.FARMLAND and world.food[here] < WorldSimulation.TRACE \
				and not tame and _chance(world, i, day, _Roll.TRAMPLE) < Species.TRAMPLE_CHANCE[kind]:
			WorldSimulation.ruin_crop(world, world.cell_of(here))
		elif Plants.IS_TREE[plants] == 1 and world.plant_age[here] < WorldSimulation.SAPLING_YEARS \
				and _chance(world, i, day, _Roll.BROWSE) < Species.BROWSE_CHANCE[kind]:
			WorldSimulation.kill_seedlings(world, world.cell_of(here))
	if tame:
		eaten = maxf(eaten, need * FED)  # Fodder.
	energy[i] = clampf(energy[i] + (eaten / need - FED) * ENERGY_RATE, 0.0, 1.0)
	var food_left := left * capacity * diet
	if food_plant and eats_food:
		food_left += world.food[here]
	return food_left


## How well an animal of this kind lives off a tile's plants, from 0 to 1.
static func _diet_on(kind: int, plants: int, ground: int) -> float:
	if ground == WorldData.Terrain.FARMLAND and Plants.IS_FOOD[plants] == 1:
		return Species.CROP_DIET[kind]
	return _diet[kind][plants]


## The food a tile holds for an animal of this kind: its ripe food and the forage it can
## live off. (The same sums as _forage_left, forage_capacity and _diet_on, done in one go
## because this runs several times for every move an animal makes.)
func _food_at(world: WorldData, kind: int, i: int, today: float) -> float:
	var plants := world.vegetation[i]
	var ground := world.terrain[i]
	var left := minf(world.forage[i] + (today - world.forage_grown[i]) / REGROWTH_DAYS, 1.0)
	var food_plant := Plants.IS_FOOD[plants] == 1
	var diet: float = Species.CROP_DIET[kind] if food_plant and ground == WorldData.Terrain.FARMLAND \
			else _diet[kind][plants]
	var food := left * PLANT_FORAGE[plants] * GROUND_FORAGE[ground] * (0.3 + 0.7 * world.fertility[i]) * diet
	if food_plant and Species.EATS_FOOD[kind]:
		food += world.food[i]
	return food


## The neighbouring tile with the most food and the cover this kind likes, keeping within
## reach of the anchor (if any), or -1 if it's better to stay. Like a real animal it only
## looks one way at a time: at the tile in a random direction and the two beside it.
func _best_step(world: WorldData, i: int, kind: int, here: int, anchor: int, reach: int, day: int, today: float,
		likes: Array[PackedFloat32Array]) -> int:
	var best := -1
	var best_score := minf(_food_at(world, kind, here, today), 1.0) * 2.0 + likes[kind][world.vegetation[here]]
	var facing := int(_jitter(i, here, day) * 5.99)
	for turn in [0, 1, 5]:
		var next := _neighbours[here * 6 + (facing + turn) % 6]
		if next < 0:
			continue
		var ground := world.terrain[next]
		# Wading is for drinking and crossing, not for wandering; and buildings are gone round.
		if not Species.can_enter(kind, ground) or ground == WorldData.Terrain.SHALLOW_WATER \
				or WorldData.SOLID[world.structure[next]] == 1:
			continue
		if anchor >= 0 and _distance(world, next, anchor) > reach:
			continue
		var score := minf(_food_at(world, kind, next, today), 1.0) * 2.0 + likes[kind][world.vegetation[next]] \
				+ _jitter(i, next, day) * 0.4
		if score > best_score:
			best_score = score
			best = next
	return best


## Where a herd's leader takes it next. It keeps heading the same way while there is
## good grazing ahead, and otherwise picks the direction with the most food within
## LOOK_AHEAD tiles. Returns -1 if staying looks better than any of them.
func _lead_on(world: WorldData, i: int, kind: int, here: int, group: int, day: int, today: float,
		likes: Array[PackedFloat32Array]) -> int:
	var heading := _heading[group]
	if heading != NO_HEADING and _chance(world, i, day, _Roll.WANDER) > Species.WANDER[kind]:
		var ahead := _neighbours[here * 6 + heading]
		if ahead >= 0 and Species.can_enter(kind, world.terrain[ahead]) \
				and world.terrain[ahead] != WorldData.Terrain.SHALLOW_WATER and WorldData.SOLID[world.structure[ahead]] == 0 \
				and _food_at(world, kind, ahead, today) >= Species.DAILY_FOOD[kind] * TURN_DAYS * HERD_APPETITE:
			return ahead
	var best := -1
	var best_score := minf(_food_at(world, kind, here, today), 1.0) * 2.0 + likes[kind][world.vegetation[here]]
	for direction in 6:
		var next := here
		var score := 0.0
		var first := -1
		for step in LOOK_AHEAD:
			next = _neighbours[next * 6 + direction]
			if next < 0:
				break
			var ground := world.terrain[next]
			if not Species.can_enter(kind, ground) or ground == WorldData.Terrain.SHALLOW_WATER \
					or WorldData.SOLID[world.structure[next]] == 1:
				break
			if step == 0:
				first = next
				score = likes[kind][world.vegetation[next]]
			# Food further off counts for less.
			score += minf(_food_at(world, kind, next, today), 1.0) * 2.0 / (step + 1)
		if first < 0:
			continue
		score += _jitter(i, first, day) * 0.4
		if score > best_score:
			best_score = score
			best = first
			_heading[group] = direction
	if best < 0:
		_heading[group] = NO_HEADING
	return best


## The neighbouring tile closest to `goal` that this kind can walk on (going round
## buildings, but into the goal: a pen), or -1 if none gets it any closer.
func _step_towards(world: WorldData, kind: int, here: int, goal: int) -> int:
	var best := -1
	var best_distance := _distance(world, here, goal)
	for direction in 6:
		var next := _neighbours[here * 6 + direction]
		if next < 0 or not Species.can_enter(kind, world.terrain[next]) \
				or (next != goal and WorldData.SOLID[world.structure[next]] == 1):
			continue
		var distance := _distance(world, next, goal)
		if distance < best_distance:
			best_distance = distance
			best = next
	return best


## The neighbouring tile closest to water that this kind can walk on, or -1 if none is
## closer than where it stands.
func _step_to_water(world: WorldData, kind: int, here: int) -> int:
	var best := -1
	var best_distance := water_distance[here]
	for direction in 6:
		var next := _neighbours[here * 6 + direction]
		if next >= 0 and water_distance[next] < best_distance and Species.can_enter(kind, world.terrain[next]) \
				and WorldData.SOLID[world.structure[next]] == 0:
			best_distance = water_distance[next]
			best = next
	return best


## The tile one step past `next`, going the same way from `here`, or -1.
func _step_beyond(world: WorldData, kind: int, here: int, next: int) -> int:
	for direction in 6:
		if _neighbours[here * 6 + direction] == next:
			var beyond := _neighbours[next * 6 + direction]
			if beyond >= 0 and Species.can_enter(kind, world.terrain[beyond]) \
					and world.terrain[beyond] != WorldData.Terrain.SHALLOW_WATER and WorldData.SOLID[world.structure[beyond]] == 0:
				return beyond
	return -1


func _walk(world: WorldData, i: int, here: int, next: int, day: int) -> void:
	_unlink(i, here)
	_link(i, next)
	last_tile[i] = here
	tile[i] = next
	step_day[i] = day + 1
	pose[i] = Pose.WALK
	var dx := _pixel_x(world, next) - _pixel_x(world, here)
	if dx != 0:
		facing_left[i] = 1 if dx < 0 else 0
	changed.append(i)


## Stays put: grazes, stands about, or lies down to rest when well fed.
func _settle(world: WorldData, i: int, kind: int, day: int) -> void:
	var settled: int = Pose.GRAZE
	var roll := _chance(world, i, day, _Roll.REST)
	if energy[i] > 0.7 and roll < Species.REST[kind]:
		settled = Pose.LIE
	elif roll > 0.85:
		settled = Pose.STAND
	if pose[i] != settled:
		pose[i] = settled
		changed.append(i)


# --- Months: births, deaths and groups ------------------------------------------------------

## Each animal's monthly check, on its own day of the month (a thirtieth of them each
## day, so no day has them all): it may die of old age, illness or a hard month, and a
## mother has her young in their season.
func _monthly_checks(world: WorldData, day: int) -> void:
	var month := world.month()
	var count := species.size()  # Not the young born today.
	for i in range(day % WorldData.DAYS_PER_MONTH, count, WorldData.DAYS_PER_MONTH):
		var kind := species[i]
		if kind == Species.NONE:
			continue
		var age := day - born[i]
		var grown_at := Species.ADULT_YEARS[kind] * WorldData.DAYS_PER_YEAR
		var young := age < grown_at
		if not young and age < grown_at + WorldData.DAYS_PER_MONTH:
			changed.append(i)  # Grown up this month, so it's drawn grown from now on.
		var lifespan := Species.LIFESPAN_YEARS[kind] * WorldData.DAYS_PER_YEAR
		var risk := Species.MONTHLY_RISK[kind] * (2.0 if young else 1.0)
		if age > lifespan:
			risk += 0.5 * (age - lifespan) / lifespan
		if energy[i] < 0.15:
			risk += 0.2
		if _chance(world, i, day, _Roll.DEATH) < risk:
			_remove(i, Death.OLD_AGE if age > lifespan else Death.ILLNESS)
			continue
		if month == 0:
			litters[i] = 0
		if not male[i] and not young and month >= Species.BIRTH_FIRST[kind] and month <= Species.BIRTH_LAST[kind] \
				and litters[i] < Species.LITTERS[kind] and energy[i] >= Species.BREEDING_CONDITION[kind] \
				and (herd_home[herd[i]] >= 0 or not Species.HUNTS[kind]):
			# The wild breed as the land has room for more. The tame breed whatever the wild
			# number, but only up to a group's worth: past that their keepers take the eggs
			# and wean the young.
			var room := 1.0 - float(herd_size[herd[i]]) / Species.GROUP_MAX[kind] if herd_owner[herd[i]] >= 0 \
					else 1.0 - float(counts[kind] - tame_counts[kind]) / maxi(supported[kind], 1)
			if _chance(world, i, day, _Roll.BIRTH) < Species.BIRTH_CHANCE[kind] * room:
				_give_birth(world, i, day)


## What happens on the first of the month: in spring a kind that has all but died out
## gets newcomers (and on a small world, one that has died out gets them any month), wolf
## packs sort themselves out (see _pack_life), and spoiled carcasses go.
func _new_month(world: WorldData, day: int) -> void:
	var month := world.month()
	var help := small_world_help(world)
	for kind: int in Species.Kind.values():
		if supported[kind] < Species.GROUP_MIN[kind]:
			continue
		var wild := counts[kind] - tame_counts[kind]
		if (month == 0 and wild < supported[kind] * NEWCOMERS_BELOW * (1.0 + help)) or (help > 0.0 and wild == 0):
			_newcomers(world, kind, day)
	var packs := {}  # The members of each pack of hunters: group: Array.
	for i in species.size():
		var kind := species[i]
		if kind != Species.NONE and Species.HUNTS[kind]:
			if not packs.has(herd[i]):
				packs[herd[i]] = []
			packs[herd[i]].append(i)
	_pack_life(world, packs, day, month)
	_nearest_carcass(world, 0, 0, day)  # Clears away the spoiled ones.


## Groups that have grown too big split (see _split), each on its own day of the month, so
## no one day has them all.
func _split_oversized(world: WorldData, day: int) -> void:
	var oversized := PackedInt32Array()
	for group in range(day % WorldData.DAYS_PER_MONTH, herd_species.size(), WorldData.DAYS_PER_MONTH):
		var kind := herd_species[group]
		# A tame group grows as big as its town keeps it.
		if kind != Species.NONE and herd_size[group] > Species.GROUP_MAX[kind] and herd_owner[group] < 0:
			oversized.append(group)
	if oversized.is_empty():
		return
	var homes := {}  # Every warren, roost and den, by kind.
	for group in herd_species.size():
		if herd_species[group] != Species.NONE and herd_home[group] >= 0:
			if not homes.has(herd_species[group]):
				homes[herd_species[group]] = PackedInt32Array()
			homes[herd_species[group]].append(herd_home[group])
	for group in oversized:
		# Its members, from the animals around it: a group keeps close together.
		var kind := herd_species[group]
		var at := _where_group_is(group)
		if at < 0:
			continue
		var reach := Species.RANGE[kind] + floori(herd_size[group] / float(ANIMALS_PER_EXTRA_TILE)) + 3
		var members := []
		for i in _animals_within(world, at, reach):
			if herd[i] == group:
				members.append(i)
		_split(world, group, members, homes, day)


## A mother has her young.
@warning_ignore("integer_division")
func _give_birth(world: WorldData, mother: int, day: int) -> void:
	var kind := species[mother]
	if Species.ONE_LITTER_A_GROUP[kind]:
		# Only one mother in the group has young this year: the first to have them.
		var year := day / WorldData.DAYS_PER_YEAR
		if _litter_year[herd[mother]] == year:
			return
		_litter_year[herd[mother]] = year
	litters[mother] += 1
	var size := Species.LITTER_MIN[kind] + int(_chance(world, mother, day, _Roll.LITTER)
			* (Species.LITTER_MAX[kind] - Species.LITTER_MIN[kind] + 1))
	for k in size:
		var young := _add(world, kind, tile[mother], herd[mother], day)
		male[young] = 1 if _chance(world, young, day, _Roll.MALE) < 0.5 else 0
		energy[young] = energy[mother]


## A group that has grown too big splits. Its youngest grown animals leave, down to about
## SPLIT_TO of its kind's GROUP_MAX, with a male and a female among them if there are any
## to spare, while the two oldest, this year's mothers, and a male and a female stay. They
## leave a herd to roam on their own, and a warren or roost to found a new one if there's
## room; if there isn't, overcrowding kills those beyond what the old home holds. Wolves
## make a den if there's room nearby, and otherwise roam until they find a place for one
## (see _settle_dens).
func _split(world: WorldData, group: int, members: Array, homes: Dictionary, day: int) -> void:
	var kind := herd_species[group]
	var grown := members.filter(func(i: int) -> bool: return not is_young(i, day) and litters[i] == 0)
	grown.sort_custom(func(a: int, b: int) -> bool: return born[a] > born[b])
	# Counted from the group's size: `members` may have missed one or two that strayed.
	var leaving := clampi(herd_size[group] - ceili(Species.GROUP_MAX[kind] * SPLIT_TO), 0, maxi(grown.size() - 2, 0))
	var staying := [0, 0]  # Grown females and males, this year's mothers included.
	for i: int in members:
		if not is_young(i, day):
			staying[male[i]] += 1
	var leavers := []
	for sex in [1, 0]:  # The youngest male and female that can be spared, as a pair.
		for i: int in grown:
			if leavers.size() < leaving and male[i] == sex and staying[sex] > 1:
				leavers.append(i)
				staying[sex] -= 1
				break
	for i: int in grown:
		if leavers.size() >= leaving:
			break
		if not leavers.has(i) and staying[male[i]] > 1:
			leavers.append(i)
			staying[male[i]] -= 1
	if leavers.is_empty():
		return
	var home := -1
	var from := herd_home[group] if herd_home[group] >= 0 else _where_group_is(group)
	if (Species.ANCHORED[kind] or Species.HUNTS[kind]) and from >= 0:
		home = _find_new_home(world, kind, from, homes.get(kind, PackedInt32Array()), day)
		if home >= 0:
			if not homes.has(kind):
				homes[kind] = PackedInt32Array()
			homes[kind].append(home)
		elif Species.ANCHORED[kind]:
			leavers.resize(clampi(herd_size[group] - Species.GROUP_MAX[kind], 0, leavers.size()))
			for i: int in leavers:
				_remove(i, Death.OVERCROWDING)
			return
	var new_group := _new_group(kind, home)
	var oldest: int = leavers[0]
	for i: int in leavers:
		herd_size[group] -= 1
		herd[i] = new_group
		herd_size[new_group] += 1
		if born[i] < born[oldest]:
			oldest = i
	if not Species.ANCHORED[kind]:
		herd_leader[new_group] = oldest  # The oldest of them leads.


## Wolf packs, once a month. A lone wolf joins the nearest pack with room for it. A pack
## without a grown male or female takes in the youngest from the nearest pack within
## MATE_SEARCH tiles that has two or more of them, or joins up with the nearest pack
## lacking the other, the smaller pack joining the bigger. And packs without a den look
## for a place for one (see _settle_dens). `packs` holds each pack's members (see
## _new_month).
func _pack_life(world: WorldData, packs: Dictionary, day: int, month: int) -> void:
	var grown := {}  # Each pack's grown females and males.
	for group: int in packs:
		var sexes := [[], []]
		for i: int in packs[group]:
			if not is_young(i, day):
				sexes[male[i]].append(i)
		grown[group] = sexes
	for group: int in packs:
		if herd_species[group] != Species.NONE and herd_size[group] == 1:
			_join_nearest_pack(world, group, packs, grown)
	for group: int in packs:
		var sexes: Array = grown[group]
		if herd_species[group] == Species.NONE or sexes[0].is_empty() == sexes[1].is_empty():
			continue  # Gone, or with a male and a female (or no grown wolves at all).
		var needed := 0 if sexes[0].is_empty() else 1
		var at := _where_group_is(group)
		if at < 0:
			continue
		var partner := -1
		var nearest := Species.MATE_SEARCH + 1
		for other: int in packs:
			var theirs: Array = grown[other]
			if other == group or herd_species[other] == Species.NONE or theirs[needed].is_empty() \
					or (theirs[needed].size() < 2 and not theirs[1 - needed].is_empty()):
				continue
			var there := _where_group_is(other)
			if there >= 0 and _distance(world, at, there) < nearest:
				nearest = _distance(world, at, there)
				partner = other
		if partner < 0:
			continue
		var theirs: Array = grown[partner]
		if theirs[1 - needed].is_empty():
			# Both short of a mate: the smaller pack joins the bigger.
			var from := partner if herd_size[partner] <= herd_size[group] else group
			var to := group if from == partner else partner
			for i in _members(from):
				_change_group(i, to)
			grown[to][0].append_array(grown[from][0])
			grown[to][1].append_array(grown[from][1])
			grown[from] = [[], []]
			continue
		var joiner := -1
		for i: int in theirs[needed]:
			if i != herd_leader[partner] and litters[i] == 0 and (joiner < 0 or born[i] > born[joiner]):
				joiner = i
		if joiner >= 0:
			_change_group(joiner, group)
			theirs[needed].erase(joiner)
			sexes[needed].append(joiner)
	_settle_dens(world, packs, day, month == 0)


## A lone wolf joins the nearest pack within MATE_SEARCH tiles that has room for it.
func _join_nearest_pack(world: WorldData, lone: int, packs: Dictionary, grown: Dictionary) -> void:
	var at := _where_group_is(lone)
	if at < 0:
		return
	var best := -1
	var nearest := Species.MATE_SEARCH + 1
	for other: int in packs:
		if other == lone or herd_species[other] == Species.NONE \
				or herd_size[other] >= Species.GROUP_MAX[herd_species[other]]:
			continue
		var there := _where_group_is(other)
		if there >= 0 and _distance(world, at, there) < nearest:
			nearest = _distance(world, at, there)
			best = other
	if best < 0:
		return
	for i in _members(lone):
		_change_group(i, best)
		if not is_young(i, _day):
			grown[best][male[i]].append(i)
	grown[lone] = [[], []]


## A pack without a den makes one where it is, if there's a good place for one: in the
## woods, with prey near, and a whole territory (SPACING) from other dens. In spring
## (`spring`), before the pups come, so does a pack that has moved beyond tracking range of
## its old den, or whose territory has too little prey left (DEN_PREY), looking further
## afield if need be.
func _settle_dens(world: WorldData, packs: Dictionary, day: int, spring: bool) -> void:
	var dens := {}
	for group: int in packs:
		if herd_species[group] != Species.NONE and herd_home[group] >= 0:
			dens[group] = herd_home[group]
	for group: int in packs:
		if herd_species[group] == Species.NONE:
			continue
		var at := _where_group_is(group)
		if at < 0 or (dens.has(group) and (not spring or (_distance(world, at, dens[group]) <= Species.TRACKING
				and _prey_around(world, dens[group], group) >= Species.DEN_PREY))):
			continue
		var site := _den_site(world, at, group, dens, day)
		if site < 0 and dens.has(group):
			# Nowhere near: look further afield, as young wolves do when they leave.
			var others := PackedInt32Array()
			for other: int in dens:
				if other != group:
					others.append(dens[other])
			site = _find_new_home(world, Species.Kind.WOLF, dens[group], others, day)
		if site >= 0:
			herd_home[group] = site
			dens[group] = site


## A good place for a pack's den within a few tiles of `at`, at least SPACING from the
## other packs' `dens` (group: tile), or -1. There must be prey within tracking range.
func _den_site(world: WorldData, at: int, group: int, dens: Dictionary, day: int) -> int:
	if _prey_around(world, at, group) < Species.DEN_PREY:
		return -1
	var origin := HexGrid.center(world.cell_of(at))
	for attempt in 30:
		var roll := _chance(world, at + attempt * 131, day, _Roll.SPLIT)
		var distance := 8.0 * fmod(roll * 97.0, 1.0)
		var cell := HexGrid.cell_at(origin + Vector2.from_angle(roll * TAU) * distance * HexGrid.WIDTH)
		if not world.has_cell(cell):
			continue
		var spot := world.index_of(cell)
		if not _den_spot(world, spot):
			continue
		var crowded := false
		for other: int in dens:
			if other != group and _distance(world, spot, dens[other]) < Species.SPACING[Species.Kind.WOLF]:
				crowded = true
				break
		if not crowded:
			return spot
	return -1


## Whether a tile suits a wolf den: in the woods near their edge, and near water.
func _den_spot(world: WorldData, i: int) -> bool:
	if Plants.IS_TREE[world.vegetation[i]] != 1 or world.plant_age[i] < WorldSimulation.SAPLING_YEARS \
			or water_distance[i] > 15:
		return false
	for k in range(i * 6, i * 6 + 6):
		var next := _neighbours[k]
		if next >= 0 and Plants.IS_TREE[world.vegetation[next]] == 0 \
				and world.vegetation[next] != WorldData.Vegetation.BERRIES \
				and Species.can_enter(Species.Kind.WOLF, world.terrain[next]):
			return true
	return false


## A group of this kind wandering in from beyond the map: it settles near an edge of the
## map where its kind would live or, failing that, wherever it finds such a place.
## How much a world helps its animals against dying out, from 1 on a Small map (256 tiles
## across) through ½ on a Medium one to none on a Large one: small worlds have too few of
## each kind for chance not to wipe one out now and then.
static func small_world_help(world: WorldData) -> float:
	return clampf(log(1024.0 / world.size.x) / log(2.0) / 2.0, 0.0, 1.0)


func _newcomers(world: WorldData, kind: int, day: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([world.world_seed, "newcomers", kind, day])
	var w := world.size.x
	var h := world.size.y
	for attempt in 400:
		if attempt >= 200:
			var anywhere := rng.randi_range(0, world.terrain.size() - 1)
			if _good_home(world, kind, anywhere):
				_found_group(world, kind, anywhere, rng.randi_range(Species.GROUP_MIN[kind], Species.GROUP_MAX[kind]), rng)
				return
			continue
		# A tile within a few tiles of a random edge.
		var depth := rng.randi_range(0, 4)
		var along := rng.randi_range(0, (w if attempt % 2 == 0 else h) - 1)
		var cell := Vector2i(along, depth if attempt % 4 < 2 else h - 1 - depth) if attempt % 2 == 0 \
				else Vector2i(depth if attempt % 4 < 2 else w - 1 - depth, along)
		var spot := world.index_of(cell)
		if _good_home(world, kind, spot):
			_found_group(world, kind, spot, rng.randi_range(Species.GROUP_MIN[kind], Species.GROUP_MAX[kind]), rng)
			return


## A free spot for a new warren, roost or den, at least SPACING from the other `homes`,
## or -1. Warrens and roosts go between half and one and a half times SPACING from the old
## home; young wolves leaving their pack look up to three times as far for a territory.
func _find_new_home(world: WorldData, kind: int, old_home: int, homes: PackedInt32Array, day: int) -> int:
	var origin := HexGrid.center(world.cell_of(old_home))
	var furthest := 2.5 if Species.HUNTS[kind] else 1.0
	for attempt in (60 if Species.HUNTS[kind] else 40):
		var roll := _chance(world, old_home + attempt * 131, day, _Roll.SPLIT)
		var distance := Species.SPACING[kind] * (0.5 + fmod(roll * 97.0, 1.0) * furthest)
		var cell := HexGrid.cell_at(origin + Vector2.from_angle(roll * TAU) * distance * HexGrid.WIDTH)
		if not world.has_cell(cell):
			continue
		var spot := world.index_of(cell)
		if _good_home(world, kind, spot) and not _near_any(world, homes, spot, Species.SPACING[kind]):
			return spot
	return -1


# --- Starting out ------------------------------------------------------------------------------

## Whether a tile suits a new group of this kind as its home or starting place.
func _good_home(world: WorldData, kind: int, i: int) -> bool:
	if kind == Species.Kind.WOLF:
		# A den in the woods, near their edge, with prey to hunt.
		return _den_spot(world, i) and _prey_around(world, i, -1) >= Species.DEN_PREY
	var ground := world.terrain[i]
	var plants := world.vegetation[i]
	var meadow := plants == WorldData.Vegetation.GRASS or plants == WorldData.Vegetation.TALL_GRASS \
			or plants == WorldData.Vegetation.FLOWERS
	var woods := 0
	var open := 0
	for next in world.neighbours(i):
		if Plants.IS_TREE[world.vegetation[next]] == 1 or world.vegetation[next] == WorldData.Vegetation.BERRIES:
			woods += 1
		elif Species.can_enter(kind, world.terrain[next]):
			open += 1
	match kind:
		Species.Kind.DEER:
			return meadow and woods > 0 and open > 1 and water_distance[i] <= 12
		Species.Kind.RABBIT:
			return ground == WorldData.Terrain.GRASS and meadow and (woods > 0 or plants == WorldData.Vegetation.TALL_GRASS) \
					and water_distance[i] >= 3
		Species.Kind.CHICKEN:
			return plants == WorldData.Vegetation.TREES and world.plant_age[i] >= WorldSimulation.SAPLING_YEARS \
					and open > 1 and water_distance[i] <= Species.RANGE[kind] + 2
		Species.Kind.COW:
			return ground == WorldData.Terrain.GRASS and meadow and woods == 0 and water_distance[i] <= 8
		Species.Kind.HORSE:
			return (ground == WorldData.Terrain.GRASS or ground == WorldData.Terrain.HILLS) and meadow and woods == 0 \
					and water_distance[i] <= 10
	return false


## Starts a group of `size` animals of this kind at a tile and returns how many it holds.
func _found_group(world: WorldData, kind: int, spot: int, size: int, rng: RandomNumberGenerator) -> int:
	var places := PackedInt32Array()
	if Species.can_enter(kind, world.terrain[spot]):
		places.append(spot)
	for next in world.neighbours(spot):
		if Species.can_enter(kind, world.terrain[next]) and world.terrain[next] != WorldData.Terrain.SHALLOW_WATER:
			places.append(next)
	if places.is_empty():
		return 0
	var group := _new_group(kind, spot if Species.ANCHORED[kind] or Species.HUNTS[kind] else -1)
	var oldest := -1
	for k in size:
		# A grown pair, so the group can breed, then mostly grown animals, some of them old,
		# and a few of last year's young.
		var age_years := rng.randf_range(Species.ADULT_YEARS[kind], Species.LIFESPAN_YEARS[kind] * 0.7) if k < 2 \
				else rng.randf_range(0.3, Species.LIFESPAN_YEARS[kind] * 1.1)
		var i := _add(world, kind, places[rng.randi_range(0, places.size() - 1)], group,
				world.day - int(age_years * WorldData.DAYS_PER_YEAR))
		male[i] = 1 if k == 0 else (0 if k == 1 else (1 if rng.randf() < Species.MALE_SHARE[kind] else 0))
		energy[i] = rng.randf_range(0.6, 0.9)
		thirst[i] = rng.randi_range(0, maxi(Species.DRINKS_EVERY[kind] - 1, 0))
		pose[i] = Pose.GRAZE
		if oldest < 0 or born[i] < born[oldest]:
			oldest = i
	if not Species.ANCHORED[kind]:
		herd_leader[group] = oldest
	return size


func _new_group(kind: int, home: int) -> int:
	var group := herd_species.find(Species.NONE)
	if group < 0:
		group = herd_species.size()
		herd_species.append(kind)
		herd_leader.append(-1)
		herd_home.append(home)
		herd_size.append(0)
		herd_owner.append(-1)
		_heading.append(NO_HEADING)
		_hunt_target.append(-1)
		_hunt_born.append(0)
		_pack_low.append(1.0)
		_litter_year.append(-1)
		_given_up.append(-1)
		_give_up_until.append(0)
	else:
		herd_species[group] = kind
		herd_leader[group] = -1
		herd_home[group] = home
		herd_size[group] = 0
		herd_owner[group] = -1
		_heading[group] = NO_HEADING
		_hunt_target[group] = -1
		_pack_low[group] = 1.0
		_litter_year[group] = -1
		_given_up[group] = -1
		_paths.erase(group)
		_path_goals.erase(group)
	return group


## Puts a new animal in a free slot and returns the slot.
func _add(world: WorldData, kind: int, at: int, group: int, birthday: int) -> int:
	var i: int
	if _free_slots.is_empty():
		i = species.size()
		species.append(kind)
		male.append(0)
		born.append(birthday)
		tile.append(at)
		energy.append(0.8)
		thirst.append(0)
		herd.append(group)
		look.append(0)
		litters.append(0)
		pose.append(Pose.STAND)
		facing_left.append(0)
		last_tile.append(at)
		step_day.append(world.day)
		_tile_next.append(-1)
		_tame_listed.append(0)
	else:
		i = _free_slots[-1]
		_free_slots.resize(_free_slots.size() - 1)
		species[i] = kind
		male[i] = 0
		born[i] = birthday
		tile[i] = at
		energy[i] = 0.8
		thirst[i] = 0
		herd[i] = group
		litters[i] = 0
		pose[i] = Pose.STAND
		last_tile[i] = at
		step_day[i] = world.day
	look[i] = hash([world.world_seed, i, birthday]) & 255
	facing_left[i] = look[i] & 1
	_link(i, at)
	herd_size[group] += 1
	counts[kind] += 1
	if herd_owner[group] >= 0:
		tame_counts[kind] += 1
		_list_tame(i)
	changed.append(i)
	return i


## Weakens an animal that has gone far too long without water, and takes it once it has no
## strength left. Returns whether it died.
func _parched(i: int, kind: int) -> bool:
	if thirst[i] < Species.DRINKS_EVERY[kind] * PARCHED:
		return false
	energy[i] = maxf(energy[i] - THIRST_DRAIN, 0.0)
	if energy[i] > 0.0:
		return false
	_remove(i, Death.THIRST)
	return true


func _remove(i: int, cause: Death) -> void:
	var kind := species[i]
	var tame := herd_owner[herd[i]] >= 0
	if not tame and (cause == Death.STARVED or cause == Death.ILLNESS or cause == Death.OLD_AGE):
		_leave_carcass(tile[i], Species.MEAT[kind] * (0.5 if is_young(i, _day) else 1.0), _day)
	_unlink(i, tile[i])
	counts[kind] -= 1
	if tame:
		tame_counts[kind] -= 1
	deaths[kind * Death.size() + cause] += 1
	herd_size[herd[i]] -= 1
	if herd_size[herd[i]] <= 0:
		herd_species[herd[i]] = Species.NONE
		_paths.erase(herd[i])
		_path_goals.erase(herd[i])
	species[i] = Species.NONE
	_free_slots.append(i)
	changed.append(i)


## Moves an animal to another group, which it then goes to join.
func _change_group(i: int, to: int) -> void:
	var from := herd[i]
	var was_tame := herd_owner[from] >= 0
	herd_size[from] -= 1
	if herd_size[from] <= 0:
		herd_species[from] = Species.NONE
		_paths.erase(from)
		_path_goals.erase(from)
	herd[i] = to
	herd_size[to] += 1
	var tame := herd_owner[to] >= 0
	if tame != was_tame:
		tame_counts[species[i]] += 1 if tame else -1
	if tame:
		_list_tame(i)


## Lists a tame animal in _tame, unless it's there already.
func _list_tame(i: int) -> void:
	if _tame_listed[i] == 0:
		_tame_listed[i] = 1
		_tame.append(i)


## Puts an animal straight down somewhere else.
func _place(i: int, at: int) -> void:
	_unlink(i, tile[i])
	_link(i, at)
	tile[i] = at
	last_tile[i] = at
	pose[i] = Pose.STAND
	changed.append(i)


## Every animal in a group. It looks at every animal, so it's for rare events.
func _members(group: int) -> PackedInt32Array:
	var found := PackedInt32Array()
	for i in species.size():
		if species[i] != Species.NONE and herd[i] == group:
			found.append(i)
	return found


# --- Hunting -----------------------------------------------------------------------------------

## A hunter's turn. It gets hungrier, warns the animals around it, and drinks like the
## rest. A hungry pack hunts; otherwise the leader patrols the territory, keeping near the
## den while the pups are small, and the rest of the pack follows.
func _hunt_turn(world: WorldData, i: int, day: int, today: float, winter: bool,
		likes: Array[PackedFloat32Array]) -> void:
	var kind := species[i]
	var here := tile[i]
	var group := herd[i]
	var small_game := Species.SMALL_GAME * (0.5 if winter else 1.0)
	energy[i] = maxf(energy[i] - Species.HUNGER * (1.0 - small_game), 0.0)
	if energy[i] <= 0.0:
		_remove(i, Death.STARVED)
		return
	_pack_low[group] = minf(_pack_low[group], energy[i])
	var leader := herd_leader[group]
	if leader < 0 or species[leader] == Species.NONE or herd[leader] != group:
		herd_leader[group] = i
		leader = i
	var leads := leader == i
	var near_water := DRINKING_DISTANCE if leads else DRINKING_DISTANCE + Species.RANGE[kind]
	thirst[i] = 0 if winter or water_distance[here] <= near_water else mini(thirst[i] + TURN_DAYS, 255)
	_mark_danger(here, day)
	var prey := hunting(group)
	# The hungriest of the pack since the leader's last turn decides whether it hunts.
	var hunger := _pack_low[group]
	if leads:
		_pack_low[group] = energy[i]
		if prey < 0 and hunger < Species.HUNGRY:
			# A carcass close by is an easier meal than a hunt.
			var carcass := _nearest_carcass(world, here, Species.SCENT * 2, day)
			if carcass >= 0:
				if _distance(world, here, carcass) <= 1:
					_eat_carcass(world, group, carcass, day)
					pose[i] = Pose.GRAZE
					changed.append(i)
					return
				var to_carcass := _head_for(world, kind, here, carcass, Species.TRAVEL_STEPS)
				if to_carcass >= 0 and to_carcass != here:
					_walk(world, i, here, to_carcass, day)
					return
				# No way to it from here: hunt instead.
			prey = _find_prey(world, here, day)
		elif prey >= 0 and hunger >= Species.HUNGRY + 0.15:
			prey = -1  # All fed again: the hunt is off.
		_hunt_target[group] = prey
		if prey >= 0:
			_hunt_born[group] = born[prey]
	var den := herd_home[group]
	var next := -1
	if leads and prey < 0 and hunger < Species.HUNGRY:
		# Nothing close: head for the herd, warren or flock most worth hunting in the pack's
		# territory or, failing that, the nearest worth it.
		var quarry := _track_prey(world, den, Species.TRACKING, group, day) if den >= 0 else -1
		if quarry < 0:
			quarry = _track_prey(world, here, Species.FAR_TRACKING, group, day)
		if quarry >= 0:
			next = _travel(world, kind, here, group, quarry, day)
			if next != here:
				_walk(world, i, here, next, day)
				return
	if prey >= 0:
		# The pack runs the prey down, and whoever reaches it attacks.
		var goal := tile[prey]
		next = here
		for step in Species.CHASE_STEPS:
			if _distance(world, next, goal) <= 1:
				break
			var closer := _step_towards(world, kind, next, goal)
			if closer < 0:
				break
			next = closer
		if next == here and _distance(world, here, goal) > 1:
			# Something's in the way: find a way round it.
			var path := PathFinder.find(world, _neighbours, here, goal, Species.ACCESS[kind], SHORT_PATH_BUDGET)
			if not path.is_empty():
				next = path[mini(Species.CHASE_STEPS, path.size()) - 1]
		var killed := _distance(world, next, goal) <= 1 and _attack(world, i, prey, group, day)
		if next != here:
			_walk(world, i, here, next, day)
		if killed:
			pose[i] = Pose.GRAZE  # Eating.
		elif next == here:
			_settle(world, i, kind, day)
		return
	var reach := Species.DEN_RANGE if world.month() >= 1 and world.month() <= 3 else Species.TERRITORY
	var behind := 0 if leads else _distance(world, here, tile[leader])
	if behind > Species.RANGE[kind]:
		# Catching up, quicker from far off (a wolf that has just joined the pack).
		next = _head_for(world, kind, here, tile[leader],
				Species.CHASE_STEPS if behind > Species.SCENT else Species.TRAVEL_STEPS)
	elif leads and den >= 0 and _distance(world, here, den) > reach:
		next = _head_for(world, kind, here, den, Species.TRAVEL_STEPS)
	elif leads and den < 0:
		next = _roam(world, kind, here, group, day)
	elif leads and thirst[i] >= Species.DRINKS_EVERY[kind]:
		next = _step_to_water(world, kind, here)
	elif _chance(world, i, day, _Roll.WANDER) < Species.WANDER[kind]:
		if leads:
			next = _best_step(world, i, kind, here, den, reach, day, today, likes)
		else:
			next = _best_step(world, i, kind, here, tile[leader], Species.RANGE[kind], day, today, likes)
	if next >= 0:
		_walk(world, i, here, next, day)
	else:
		_settle(world, i, kind, day)


## Where a pack without a den goes next as it roams in search of a territory: on in the
## direction it's going, TRAVEL_STEPS tiles a turn, or a new way when that's blocked.
func _roam(world: WorldData, kind: int, here: int, group: int, day: int) -> int:
	for attempt in 4:
		var heading := _heading[group]
		if heading != NO_HEADING:
			var at := here
			for step in Species.TRAVEL_STEPS:
				var ahead := _neighbours[at * 6 + heading]
				if ahead < 0 or not Species.can_enter(kind, world.terrain[ahead]) \
						or world.terrain[ahead] == WorldData.Terrain.SHALLOW_WATER or WorldData.SOLID[world.structure[ahead]] == 1:
					break
				at = ahead
			if at != here:
				return at
		_heading[group] = int(_chance(world, group * 31 + attempt, day, _Roll.WANDER) * 5.99)
	return -1


## The group of prey most worth hunting for `pack` at `here`, among those within
## `tracking` tiles, or -1. Bigger groups and favourite kinds tempt more, and nearer ones
## too. Packs leave the prey in other packs' territories (within TERRITORY of their dens)
## alone, and a pack ignores the group it has given up on, for a while.
func _track_prey(world: WorldData, here: int, tracking: int, pack: int, day: int) -> int:
	var ignored := _given_up[pack] if pack >= 0 and day < _give_up_until[pack] else -1
	var candidates: Array[Vector2] = []  # (score, group)
	for group in _prey_groups_near(world, here, tracking):
		var kind := herd_species[group]
		if kind == Species.NONE or Species.PREY_APPEAL[kind] <= 0.0 or herd_size[group] <= 0 or group == ignored:
			continue
		var at := _where_group_is(group)
		if at < 0:
			continue
		var distance := _distance(world, here, at)
		if distance <= tracking:
			candidates.append(Vector2(_appeal(kind) * sqrt(float(herd_size[group])) / (1.0 + 0.15 * distance),
					group))
	candidates.sort()
	for k in range(candidates.size() - 1, -1, -1):
		var group := int(candidates[k].y)
		if not _in_other_territory(world, _where_group_is(group), pack):
			return group
	return -1


## How much prey `pack` has to hunt within TRACKING tiles of `at`, outside other packs'
## territories: the animals there, each counted by its kind's PREY_APPEAL.
func _prey_around(world: WorldData, at: int, pack: int) -> float:
	var prey := 0.0
	for group in _prey_groups_near(world, at, Species.TRACKING):
		var kind := herd_species[group]
		if kind == Species.NONE or Species.PREY_APPEAL[kind] <= 0.0:
			continue
		var there := _where_group_is(group)
		if there >= 0 and _distance(world, at, there) <= Species.TRACKING \
				and not _in_other_territory(world, there, pack):
			prey += _appeal(kind) * herd_size[group]
	return prey


## Whether a tile is in the territory of a pack other than `pack`: within TERRITORY tiles
## of its den.
func _in_other_territory(world: WorldData, at: int, pack: int) -> bool:
	for k in _den_groups.size():
		if _den_groups[k] != pack and _distance(world, at, _den_tiles[k]) < Species.TERRITORY:
			return true
	return false


## The prey groups listed in the squares of the map within `reach` tiles of `at` (some of
## them may be a little further off than that), from the prey index.
@warning_ignore("integer_division")
func _prey_groups_near(world: WorldData, at: int, reach: int) -> PackedInt32Array:
	_index_prey(world)
	var found := PackedInt32Array()
	var w := world.size.x
	var y := at / w
	var cell_x := (at - y * w) / PREY_CELL
	var cell_y := y / PREY_CELL
	var columns := (w + PREY_CELL - 1) / PREY_CELL
	var rows := (world.size.y + PREY_CELL - 1) / PREY_CELL
	var cells := reach / PREY_CELL + 1
	for row in range(maxi(cell_y - cells, 0), mini(cell_y + cells, rows - 1) + 1):
		for column in range(maxi(cell_x - cells, 0), mini(cell_x + cells, columns - 1) + 1):
			var cell := row * columns + column
			for k in range(_cell_start[cell], _cell_start[cell + 1]):
				found.append(_cell_groups[k])
	return found


## Lists the prey groups by the square of the map they're in (wild ones: nothing hunts the
## tame), and the wolf packs' dens, unless that was done within the last TURN_DAYS days:
## groups only move a tile or two a day, and what's listed is checked when it's used.
@warning_ignore("integer_division")
func _index_prey(world: WorldData) -> void:
	if _day - _prey_indexed < TURN_DAYS and _day >= _prey_indexed:
		return
	_prey_indexed = _day
	var w := world.size.x
	var columns := (w + PREY_CELL - 1) / PREY_CELL
	var cells := columns * ((world.size.y + PREY_CELL - 1) / PREY_CELL)
	var cell_of := PackedInt32Array()
	cell_of.resize(herd_species.size())
	cell_of.fill(-1)
	_cell_start.resize(cells + 1)
	_cell_start.fill(0)
	_den_groups.clear()
	_den_tiles.clear()
	for group in herd_species.size():
		var kind := herd_species[group]
		if kind == Species.NONE:
			continue
		if Species.HUNTS[kind]:
			if herd_home[group] >= 0:
				_den_groups.append(group)
				_den_tiles.append(herd_home[group])
			continue
		if Species.PREY_APPEAL[kind] <= 0.0 or herd_size[group] <= 0 or herd_owner[group] >= 0:
			continue  # Not prey, gone, or tame.
		var at := _where_group_is(group)
		if at < 0:
			continue
		var y := at / w
		var cell := (y / PREY_CELL) * columns + (at - y * w) / PREY_CELL
		cell_of[group] = cell
		_cell_start[cell + 1] += 1
	for cell in cells:
		_cell_start[cell + 1] += _cell_start[cell]
	_cell_groups.resize(_cell_start[cells])
	var next := _cell_start.duplicate()
	for group in cell_of.size():
		var cell := cell_of[group]
		if cell >= 0:
			_cell_groups[next[cell]] = group
			next[cell] += 1


## Where a group is: its warren or roost, or where its leader is. -1 if it has no leader.
func _where_group_is(group: int) -> int:
	if Species.ANCHORED[herd_species[group]]:
		return herd_home[group]
	var leader := herd_leader[group]
	if leader < 0 or species[leader] == Species.NONE or herd[leader] != group:
		return -1
	return tile[leader]


## Where a pack's leader goes next on its way to a group of prey, TRAVEL_STEPS tiles along
## a path it keeps between turns. It finds a new path once it has walked this one, or when
## the prey has moved well away from where the path was heading. A path to far-off prey
## may stop short of it (see PathFinder), to be carried on from there; but if even the
## best path gets no nearer, the pack gives up on that prey for a while.
@warning_ignore("integer_division")
func _travel(world: WorldData, kind: int, here: int, pack: int, quarry: int, day: int) -> int:
	var goal := _where_group_is(quarry)
	var distance := _distance(world, here, goal)
	if distance <= 1:
		return here
	var path: PackedInt32Array = _paths.get(pack, PackedInt32Array())
	var heading_for: int = _path_goals.get(pack, -1)
	if path.is_empty() or _distance(world, here, path[0]) != 1 or heading_for < 0 \
			or _distance(world, heading_for, goal) > maxi(4, distance / 4):
		path = PathFinder.find(world, _neighbours, here, goal, Species.ACCESS[kind], PATH_BUDGET)
		_path_goals[pack] = goal
		if path.is_empty() or _distance(world, path[path.size() - 1], goal) >= distance:
			_given_up[pack] = quarry
			_give_up_until[pack] = day + Species.GIVE_UP_DAYS
			_paths.erase(pack)
			return here
	var steps := mini(Species.TRAVEL_STEPS, path.size())
	var next := path[steps - 1]
	_paths[pack] = path.slice(steps)
	return next


## Where `steps` steps towards `goal` lead from `here`, stopping early when blocked.
func _steps_towards(world: WorldData, kind: int, here: int, goal: int, steps: int) -> int:
	var at := here
	for step in steps:
		var closer := _step_towards(world, kind, at, goal)
		if closer < 0:
			break
		at = closer
	return at


## Where to go next on the way to `goal`, up to `steps` tiles: straight there while
## nothing is in the way, or else along a short path round it. -1 if there's no way on.
func _head_for(world: WorldData, kind: int, here: int, goal: int, steps: int) -> int:
	var next := _steps_towards(world, kind, here, goal, steps)
	if next != here:
		return next
	var path := PathFinder.find(world, _neighbours, here, goal, Species.ACCESS[kind], SHORT_PATH_BUDGET)
	return path[mini(steps, path.size()) - 1] if not path.is_empty() else -1


## The prey a hunter at `here` likes best of those it can scent: its favourite kinds, the
## young, old and weak, and the closest. Returns -1 if there are none.
func _find_prey(world: WorldData, here: int, day: int) -> int:
	var best := -1
	var best_score := 0.0
	for i in _animals_within(world, here, Species.SCENT):
		var kind := species[i]
		var appeal := _appeal(kind)
		if appeal <= 0.0 or herd_owner[herd[i]] >= 0:
			continue
		var score := appeal * _weakness(i, day) / (1.0 + 0.3 * _distance(world, here, tile[i]))
		if score > best_score:
			best_score = score
			best = i
	return best


## How much easier an animal is to bring down than a healthy grown one: the young, the
## old and the weak are.
func _weakness(i: int, day: int) -> float:
	var weakness := 1.0
	var age := day - born[i]
	if age < Species.ADULT_YEARS[species[i]] * WorldData.DAYS_PER_YEAR:
		weakness += 1.0
	elif age > Species.LIFESPAN_YEARS[species[i]] * WorldData.DAYS_PER_YEAR * 0.8:
		weakness += 0.5
	if energy[i] < 0.35:
		weakness += 0.5
	return weakness


## A hunter attacks its pack's prey. The more of the pack is close, and the weaker the
## prey, the likelier the kill. Returns whether it made one, and if so feeds the pack.
func _attack(world: WorldData, hunter: int, prey: int, group: int, day: int) -> bool:
	var pack := 0
	for i in _animals_within(world, tile[prey], 1):
		if species[i] != Species.NONE and herd[i] == group:
			pack += 1
	var kind := species[prey]
	var odds := (1.0 - Species.ESCAPE[kind]) * _weakness(prey, day) * (1.0 + Species.PACK_HELP * mini(pack - 1, 4))
	if _chance(world, hunter, day, _Roll.ATTACK) >= minf(odds, 0.95):
		return false
	var meat := Species.MEAT[kind] * (0.5 if is_young(prey, day) else 1.0)
	var at := tile[prey]
	_remove(prey, Death.KILLED)
	_hunt_target[group] = -1
	_leave_carcass(at, _feed_pack(world, group, at, meat, day), day)
	return true


## Leaves meat as a carcass on a tile, adding to any already there.
@warning_ignore("integer_division")
func _leave_carcass(at: int, meat: float, day: int) -> void:
	if meat < SMALL_CARCASS:
		return
	var keeps := CARCASS_DAYS * (2 if (day / WorldData.DAYS_PER_MONTH) % WorldData.MONTHS_PER_YEAR >= 9 else 1)
	var old: Vector2 = _carcasses.get(at, Vector2.ZERO)
	_carcasses[at] = Vector2(old.x + meat, day + keeps)


## The carcass nearest `here` within `reach` steps, or -1. Spoiled ones are cleared away.
func _nearest_carcass(world: WorldData, here: int, reach: int, day: int) -> int:
	var nearest := -1
	var nearest_distance := reach + 1
	var spoiled := []
	for at: int in _carcasses:
		if _carcasses[at].y < day:
			spoiled.append(at)
			continue
		var distance := _distance(world, here, at)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest = at
	for at: int in spoiled:
		_carcasses.erase(at)
	return nearest


## A pack eats from a carcass: see _feed_pack.
func _eat_carcass(world: WorldData, group: int, at: int, day: int) -> void:
	var carcass: Vector2 = _carcasses[at]
	var left := _feed_pack(world, group, at, carcass.x, day)
	if left < SMALL_CARCASS:
		_carcasses.erase(at)
	else:
		_carcasses[at] = Vector2(left, carcass.y)


## A pack eats its kill or a carcass: those of it within FEEDING_RANGE, the grown wolves
## first and the oldest of them first, each eating its fill while there's meat left.
## Returns the meat left over.
func _feed_pack(world: WorldData, group: int, at: int, meat: float, day: int) -> float:
	var eaters := []
	for i in _animals_within(world, at, Species.FEEDING_RANGE):
		if herd[i] == group:
			eaters.append(i)
	eaters.sort_custom(func(a: int, b: int) -> bool:
		var a_young := is_young(a, day)
		var b_young := is_young(b, day)
		return born[a] < born[b] if a_young == b_young else b_young)
	for i: int in eaters:
		var fill := minf(1.0 - energy[i], meat)
		energy[i] += fill
		meat -= fill
		if meat <= 0.0:
			break
	return meat


## Marks the tiles within two steps of a hunter as dangerous until its next turn.
func _mark_danger(here: int, day: int) -> void:
	var until := day + TURN_DAYS
	_danger_until[here] = until
	_danger_from[here] = here
	for first in range(here * 6, here * 6 + 6):
		var near := _neighbours[first]
		if near < 0:
			continue
		_danger_until[near] = until
		_danger_from[near] = here
		for second in range(near * 6, near * 6 + 6):
			var further := _neighbours[second]
			if further >= 0:
				_danger_until[further] = until
				_danger_from[further] = here


## The neighbouring tile furthest from `threat` that this kind can walk on, nearer `toward`
## (its group, if it has one to run to) and with the cover it likes breaking ties, or -1 if
## every way is blocked.
func _step_away(world: WorldData, kind: int, here: int, threat: int, likes: Array[PackedFloat32Array],
		toward := -1) -> int:
	var best := -1
	var best_score := _distance(world, here, threat) * 10.0
	if toward >= 0:
		best_score -= _distance(world, here, toward) * 4.0
	for direction in 6:
		var next := _neighbours[here * 6 + direction]
		if next < 0 or not Species.can_enter(kind, world.terrain[next]) or WorldData.SOLID[world.structure[next]] == 1:
			continue
		var score := _distance(world, next, threat) * 10.0 + likes[kind][world.vegetation[next]]
		if toward >= 0:
			score -= _distance(world, next, toward) * 4.0
		if score > best_score:
			best_score = score
			best = next
	return best


## How keen hunters are on a kind of prey just now: its PREY_APPEAL, less once it's
## grown scarce in the wild (below half of what the land supports), as wolves turn to
## other prey when their usual prey is hard to find.
func _appeal(kind: int) -> float:
	var abundance := float(counts[kind] - tame_counts[kind]) / maxi(supported[kind], 1)
	return Species.PREY_APPEAL[kind] * clampf(abundance * 2.0, 0.1, 1.0)


func _is_prey(i: int) -> bool:
	return i < species.size() and species[i] != Species.NONE and Species.PREY_APPEAL[species[i]] > 0.0 \
			and herd_owner[herd[i]] < 0


# --- Where animals are -------------------------------------------------------------------------

## The animals within `reach` steps of a tile, found from the tiles' lists.
@warning_ignore("integer_division")
func _animals_within(world: WorldData, center: int, reach: int) -> PackedInt32Array:
	var found := PackedInt32Array()
	if _tile_first.size() != world.terrain.size():
		return found
	var w := world.size.x
	var cy := center / w
	var cx := center - cy * w
	for y in range(maxi(cy - reach, 0), mini(cy + reach, world.size.y - 1) + 1):
		for x in range(maxi(cx - reach - 1, 0), mini(cx + reach + 1, w - 1) + 1):
			var at := y * w + x
			if _distance(world, at, center) > reach:
				continue
			var i := _tile_first[at]
			while i >= 0:
				found.append(i)
				i = _tile_next[i]
	return found


func _link(i: int, at: int) -> void:
	_tile_next[i] = _tile_first[at]
	_tile_first[at] = i


func _unlink(i: int, at: int) -> void:
	var previous := -1
	var current := _tile_first[at]
	while current >= 0:
		if current == i:
			if previous < 0:
				_tile_first[at] = _tile_next[i]
			else:
				_tile_next[previous] = _tile_next[i]
			_tile_next[i] = -1
			return
		previous = current
		current = _tile_next[current]


# --- Helpers -----------------------------------------------------------------------------------

static func _forage_left(world: WorldData, i: int, today: float) -> float:
	return minf(world.forage[i] + (today - world.forage_grown[i]) / REGROWTH_DAYS, 1.0)


## Days of growing from the start of the world to `day`, each day counted at its month's
## MONTH_GROWTH rate: a clock for plants, which stands still in winter.
@warning_ignore("integer_division")
static func growing_days(day: int) -> float:
	var year := day / WorldData.DAYS_PER_YEAR
	var in_year := day - year * WorldData.DAYS_PER_YEAR
	var month := in_year / WorldData.DAYS_PER_MONTH
	return year * _growth_per_year + _growth_before[month] \
			+ (in_year - month * WorldData.DAYS_PER_MONTH) * MONTH_GROWTH[month]


## How far across the map a tile's middle is, in half tiles.
@warning_ignore("integer_division")
static func _pixel_x(world: WorldData, i: int) -> int:
	var y := i / world.size.x
	return (i - y * world.size.x) * 2 + (y & 1)


## Whether any of `spots` is within `spacing` steps of `i`.
func _near_any(world: WorldData, spots: PackedInt32Array, i: int, spacing: int) -> bool:
	for spot in spots:
		if _distance(world, spot, i) < spacing:
			return true
	return false


## The number of steps between two tiles, by index (see HexGrid.distance).
@warning_ignore("integer_division")
static func _distance(world: WorldData, a: int, b: int) -> int:
	var w := world.size.x
	var ay := a / w
	var by := b / w
	var dq := (a - ay * w - (ay - (ay & 1)) / 2) - (b - by * w - (by - (by & 1)) / 2)
	var dr := ay - by
	return (absi(dq) + absi(dr) + absi(dq + dr)) / 2


## For each tile, the steps to the nearest water, counting up to FAR_FROM_WATER.
func _water_distance(world: WorldData) -> PackedByteArray:
	var tiles := world.terrain.size()
	var distance := PackedByteArray()
	distance.resize(tiles)
	distance.fill(FAR_FROM_WATER)
	var frontier := PackedInt32Array()
	for i in tiles:
		var ground := world.terrain[i]
		if ground == WorldData.Terrain.SHALLOW_WATER or ground == WorldData.Terrain.DEEP_WATER:
			distance[i] = 0
			frontier.append(i)
	for steps in range(1, FAR_FROM_WATER):
		var next_frontier := PackedInt32Array()
		for i in frontier:
			for k in range(i * 6, i * 6 + 6):
				var next := _neighbours[k]
				if next >= 0 and distance[next] > steps:
					distance[next] = steps
					next_frontier.append(next)
		if steps == 1:
			floodplain = next_frontier
		frontier = next_frontier
		if frontier.is_empty():
			break
	return distance


## A number from 0 to 1 that depends only on the world, the animal, the day and what it
## is for.
static func _chance(world: WorldData, i: int, day: int, roll: _Roll) -> float:
	return (hash(i * 2246822519 + day * 3266489917 + roll * 668265263 + world.world_seed) % 100000) / 100000.0


## A quick number from 0 to 1 for breaking ties between tiles.
static func _jitter(i: int, next: int, day: int) -> float:
	return (((i * 73856093) ^ (next * 19349663) ^ (day * 83492791)) & 1023) / 1023.0
