class_name Species
extends RefCounted
## The kinds of animal that live wild on the map, and how each behaves. Every table below
## has one entry per Kind, in order, so the simulation can look things up quickly. Months
## count from the first month of spring (0) to the last month of winter (11).
##
## - Deer live in small groups along forest edges. They graze the meadows, browse
##   seedlings, berries and crops, and keep to the woods in winter.
## - Rabbits live in warrens near cover (tall grass, bushes, forest edges) and forage close
##   to home. They breed fast, live short lives, and nibble seedlings and young crops.
## - Chickens live in feral flocks that roost in the trees at a forest edge near water and
##   scratch about close by for seeds, grain and insects.
## - Cattle graze open grassland in tight herds, rest a lot, avoid woods and steep slopes,
##   and need to drink often.
## - Horses roam open grassland and hills in bands that wander further than cattle, and now
##   and then break into a gallop.
## - Wolves live in packs that hold a territory around a den in the woods. They hunt when
##   any of the pack is hungry, mostly deer, picking out the young, old and weak, and share
##   the kill, the grown wolves first. They also catch small game the map doesn't show.
##   Only the pack's lead female has pups, once a year in spring, and a pack that has lost
##   its male or female takes in one from a pack nearby that can spare one.

enum Kind { DEER, RABBIT, CHICKEN, COW, HORSE, WOLF }
## Marks an empty slot in Wildlife's arrays.
const NONE := 255

const NAMES: Array[String] = ["deer", "rabbit", "chicken", "cow", "horse", "wolf"]
const PLURALS: Array[String] = ["deer", "rabbits", "chickens", "cattle", "horses", "wolves"]
## What a female, a male and a young animal are called.
const FEMALE_NAMES: Array[String] = ["doe", "doe", "hen", "cow", "mare", "she-wolf"]
const MALE_NAMES: Array[String] = ["stag", "buck", "rooster", "bull", "stallion", "wolf"]
const YOUNG_NAMES: Array[String] = ["fawn", "kit", "chick", "calf", "foal", "pup"]
## What a group of them is called.
const GROUP_NAMES: Array[String] = ["herd", "warren", "flock", "herd", "band", "pack"]

## How many live together when a group forms, and the most a group holds before its young
## adults leave to start a new one. A wolf pack is a breeding pair and their young of the
## last year or two: five to nine wolves.
const GROUP_MIN: Array[int] = [3, 3, 5, 5, 4, 5]
const GROUP_MAX: Array[int] = [8, 10, 12, 10, 10, 9]
## Rabbits keep to their warren and chickens to their roost, within RANGE tiles of it.
## The others follow a leader and keep within RANGE tiles of it.
const ANCHORED: Array[bool] = [false, true, true, false, false, false]
const RANGE: Array[int] = [3, 3, 4, 3, 3, 3]
## Groups of the same kind start at least this many tiles apart, and new warrens and roosts
## are only founded this far from existing ones. For wolves it's the size of a territory.
const SPACING: Array[int] = [10, 6, 8, 14, 16, 30]

## Food eaten each day, in forage units. A tile of tall grass on rich soil holds 1.0.
## Wolves don't graze: see the hunting tables below.
const DAILY_FOOD: Array[float] = [0.02, 0.004, 0.003, 0.03, 0.035, 0.0]
## How well each kind lives off each kind of plant, from 0 (not at all) to 1: grass,
## woodland (leaves and twigs), bushes, and crops on farmland.
const GRASS_DIET: Array[float] = [0.6, 1.0, 0.8, 1.0, 1.0, 0.0]
const BROWSE_DIET: Array[float] = [1.0, 0.2, 0.5, 0.1, 0.1, 0.0]
const BUSH_DIET: Array[float] = [0.8, 0.5, 0.5, 0.4, 0.4, 0.0]
const CROP_DIET: Array[float] = [1.0, 1.0, 0.6, 1.0, 1.0, 0.0]
## Whether they eat the ripe food on food plants (grain, beans, vegetables and berries).
const EATS_FOOD: Array[bool] = [true, true, true, true, true, false]
## Chance each turn that grazing on a growing crop ruins it, and that browsing a tile of
## seedlings kills them.
const TRAMPLE_CHANCE: Array[float] = [0.04, 0.03, 0.0, 0.05, 0.05, 0.0]
const BROWSE_CHANCE: Array[float] = [0.06, 0.04, 0.0, 0.02, 0.01, 0.0]

## Days they can go between drinks, or 0 if they get their water from their food. A herd
## drinks together: its leader takes it to water and the rest drink when it does. In
## winter they all make do with snow.
const DRINKS_EVERY: Array[int] = [18, 0, 12, 12, 15, 10]
## Years until grown, and the age at which they start dying of old age.
const ADULT_YEARS: Array[float] = [1.0, 0.34, 0.5, 2.0, 3.0, 1.0]
const LIFESPAN_YEARS: Array[float] = [10.0, 2.0, 6.0, 15.0, 20.0, 8.0]
## Chance each month of dying from anything else: illness, accidents, a hard winter.
## The young run twice the risk.
const MONTHLY_RISK: Array[float] = [0.008, 0.04, 0.02, 0.005, 0.004, 0.008]
## Young are born from BIRTH_FIRST to BIRTH_LAST month, in litters of LITTER_MIN to
## LITTER_MAX, at most LITTERS a year, with BIRTH_CHANCE each month in season while the
## mother is well fed and there is room for more of her kind.
const BIRTH_FIRST: Array[int] = [2, 1, 1, 0, 1, 1]
const BIRTH_LAST: Array[int] = [3, 6, 5, 2, 3, 2]
const LITTER_MIN: Array[int] = [1, 3, 3, 1, 1, 3]
const LITTER_MAX: Array[int] = [2, 6, 6, 1, 1, 6]
const LITTERS: Array[int] = [1, 3, 2, 1, 1, 1]
const BIRTH_CHANCE: Array[float] = [0.7, 0.5, 0.5, 0.7, 0.6, 0.8]
## Whether only one female in a group has young each year, as in a wolf pack.
const ONE_LITTER_A_GROUP: Array[bool] = [false, false, false, false, false, true]
## The condition a mother needs to have young: hunters only raise pups when the hunting
## is good.
const BREEDING_CONDITION: Array[float] = [0.45, 0.45, 0.45, 0.45, 0.45, 0.7]
## Share of males among the young, and among the animals of a new group.
const MALE_SHARE: Array[float] = [0.4, 0.5, 0.15, 0.25, 0.25, 0.5]

## Animals per 1,000 land tiles that the land supports at Normal wildlife. Births slow
## down as their numbers near it.
const DENSITY: Array[float] = [2.5, 4.0, 1.5, 1.5, 1.2, 0.3]
## Chance each turn of moving on even with food where they stand, and of lying down to
## rest when well fed.
const WANDER: Array[float] = [0.15, 0.1, 0.15, 0.1, 0.2, 0.4]
const REST: Array[float] = [0.3, 0.3, 0.25, 0.45, 0.3, 0.4]
## Chance each turn that a moving horse gallops two tiles instead of walking one.
const GALLOP: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.08, 0.0]

# --- Hunting and being hunted ------------------------------------------------------------------

## Whether they hunt the others instead of grazing.
const HUNTS: Array[bool] = [false, false, false, false, false, true]
## How keen a hunter is on each kind as prey, from 0 (never) to 1 (its favourite). Wolves
## live on deer: rabbits and chickens are hardly worth the chase, and grown cattle and
## horses are big and dangerous.
const PREY_APPEAL: Array[float] = [1.0, 0.2, 0.1, 0.2, 0.1, 0.0]
## How much a kill of each kind feeds a pack, in shares of a wolf's full condition. The
## young give half as much.
const MEAT: Array[float] = [2.4, 0.3, 0.2, 3.5, 3.0, 0.0]
## Chance that an attack on a healthy grown animal of each kind fails. The young, the old
## and the weak get away less often, and every extra wolf at the kill helps a little
## (PACK_HELP each).
const ESCAPE: Array[float] = [0.7, 0.5, 0.4, 0.85, 0.85, 1.0]
## Tiles each kind runs when it senses wolves close by.
const FLEE_STEPS: Array[int] = [2, 1, 1, 1, 2, 0]
const PACK_HELP := 0.15
## Hunters lose HUNGER of their condition each turn, and a pack goes hunting once any of
## it is below HUNGRY. A hungry pack's leader knows where the herds, warrens and flocks
## are, and heads for the most tempting within TRACKING tiles of its den or, if there are
## none, within FAR_TRACKING tiles of where it is, TRAVEL_STEPS tiles a turn. Within SCENT
## tiles it picks out an animal, and the pack runs it down CHASE_STEPS tiles a turn. A pack
## that can't find a way to some prey leaves it be for GIVE_UP_DAYS and tries others.
## When not hunting, the leader keeps the pack within TERRITORY tiles of its den, and
## within DEN_RANGE tiles of it while the pups are small (months 1 to 3). Packs leave the
## prey in other packs' territories alone.
const HUNGRY := 0.75
const HUNGER := 0.025
const TRACKING := 25
const FAR_TRACKING := 100
const GIVE_UP_DAYS := 30
const TRAVEL_STEPS := 2
const SCENT := 6
const CHASE_STEPS := 3
const TERRITORY := 14
const DEN_RANGE := 4
## A den needs this much prey within TRACKING tiles of it, outside other packs'
## territories: the animals there, each counted by its PREY_APPEAL (so, four deer).
const DEN_PREY := 4.0
## Mice, hares, birds and fish make up this share of HUNGER from spring to autumn, and half
## as much in winter: not enough to live on, but enough to last a lean spell.
const SMALL_GAME := 0.4
## How far a pack that has lost its male or female looks for a pack to take one from (and
## a lone wolf for a pack to join), and how far from a kill or carcass a pack's wolves can
## be and still get a share.
const MATE_SEARCH := 60
const FEEDING_RANGE := 6

const _ALL_LAND := (1 << WorldData.Terrain.GRASS | 1 << WorldData.Terrain.HILLS | 1 << WorldData.Terrain.SAND
		| 1 << WorldData.Terrain.DIRT | 1 << WorldData.Terrain.GRAVEL | 1 << WorldData.Terrain.FARMLAND)
## The ground each kind can walk on, as bits of WorldData.Terrain. Nothing crosses deep
## water or impassable mountains, rabbits and chickens keep out of water, and cattle,
## rabbits and chickens keep off mountain rock.
const ACCESS: Array[int] = [
	_ALL_LAND | 1 << WorldData.Terrain.MOUNTAIN | 1 << WorldData.Terrain.SHALLOW_WATER,
	_ALL_LAND,
	_ALL_LAND,
	_ALL_LAND | 1 << WorldData.Terrain.SHALLOW_WATER,
	_ALL_LAND | 1 << WorldData.Terrain.MOUNTAIN | 1 << WorldData.Terrain.SHALLOW_WATER,
	_ALL_LAND | 1 << WorldData.Terrain.MOUNTAIN | 1 << WorldData.Terrain.SHALLOW_WATER,
]

## How much each kind likes being on each kind of ground cover, from 0 to 1: open meadow,
## tall grass or flowers, woodland, bushes, and bare ground. Deer like the shelter of the
## woods even more in winter.
const LIKES_OPEN: Array[float] = [0.4, 0.4, 0.5, 0.8, 0.8, 0.3]
const LIKES_TALL: Array[float] = [0.5, 0.7, 0.5, 0.8, 0.8, 0.4]
const LIKES_WOODS: Array[float] = [0.6, 0.3, 0.5, 0.0, 0.0, 0.6]
const LIKES_BUSHES: Array[float] = [0.6, 0.7, 0.6, 0.2, 0.2, 0.5]
const LIKES_BARE: Array[float] = [0.1, 0.1, 0.3, 0.1, 0.2, 0.2]
const WINTER_SHELTER: Array[float] = [0.5, 0.0, 0.0, 0.0, 0.0, 0.2]


static func can_enter(kind: int, ground: int) -> bool:
	return (ACCESS[kind] >> ground) & 1 == 1
