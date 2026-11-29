class_name Plants
extends RefCounted
## What each kind of plant gives, and when. Months count from the first month of spring
## (0) to the last month of winter (11).

## Food plants, which grow wild and (apart from berry bushes) as crops on farmland:
## - name: what people call the plant; food: what it yields.
## - ripe: the first and last months its food is ripe.
## - wild_yield, crop_yield: food from a tile growing wild and as a farmed crop, at full
##   fertility. Poorer soil yields less.
## - soil: how a harvest changes the farm's fertility. Most crops wear the soil down, but
##   beans put nitrogen back into it, which is why rotating crops works.
const FOOD := {
	WorldData.Vegetation.WHEAT: {
		"name": "wheat", "food": "grain", "ripe": [5, 7], "wild_yield": 4.0, "crop_yield": 12.0, "soil": -0.08,
	},
	WorldData.Vegetation.BEANS: {
		"name": "beans", "food": "beans", "ripe": [4, 6], "wild_yield": 3.0, "crop_yield": 8.0, "soil": 0.04,
	},
	WorldData.Vegetation.VEGETABLES: {
		"name": "vegetables", "food": "vegetables", "ripe": [6, 8], "wild_yield": 4.0, "crop_yield": 10.0,
		"soil": -0.06,
	},
	WorldData.Vegetation.BERRIES: {
		"name": "berry bushes", "food": "berries", "ripe": [5, 7], "wild_yield": 5.0, "crop_yield": 0.0, "soil": 0.0,
	},
}
## The food plants people can sow as crops.
const CROPS := [WorldData.Vegetation.WHEAT, WorldData.Vegetation.BEANS, WorldData.Vegetation.VEGETABLES]

## Trees, and the logs of lumber a full-grown tile of them holds at full fertility.
## Poorer soil grows smaller trees.
const TREES := {
	WorldData.Vegetation.TREES: {"name": "leafy trees", "max_wood": 40.0},
	WorldData.Vegetation.PINES: {"name": "pines", "max_wood": 32.0},
}


## For each WorldData.Vegetation, 1 if it's a food plant (or a tree), for quick lookups in
## code that runs for every animal or tile.
static var IS_FOOD := PackedByteArray()
static var IS_TREE := PackedByteArray()


static func _static_init() -> void:
	IS_FOOD.resize(WorldData.Vegetation.size())
	IS_TREE.resize(WorldData.Vegetation.size())
	for plants: int in FOOD:
		IS_FOOD[plants] = 1
	for plants: int in TREES:
		IS_TREE[plants] = 1


static func is_food_plant(plants: int) -> bool:
	return plants in FOOD


static func is_tree(plants: int) -> bool:
	return plants in TREES


## The food a tile of `plants` yields at the given fertility, growing wild or farmed.
static func food_yield(plants: int, fertility: float, farmed: bool) -> float:
	var info: Dictionary = FOOD[plants]
	var full: float = info.crop_yield if farmed else info.wild_yield
	return full * lerpf(0.3, 1.0, fertility)


static func is_ripe_month(plants: int, month: int) -> bool:
	var ripe: Array = FOOD[plants].ripe
	return month >= ripe[0] and month <= ripe[1]
