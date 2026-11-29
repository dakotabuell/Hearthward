class_name WorldSettings
extends RefCounted
## The choices made on the New World screen. Together with the seed they fully decide
## the world: the same settings always generate the same world.

## Grassland is all one land, with lakes; the rest have seas (WorldGenerator.SEA_SHARES): a
## coast along one edge of the map, continents with seas between them, or islands.
enum Landscape { GRASSLAND, COAST, CONTINENTS, ISLANDS }
enum Size { SMALL, MEDIUM, LARGE }
enum Amount { NONE, FEW, NORMAL, MANY }

## Map size in tiles for each Size.
const MAP_SIZES: Array[Vector2i] = [Vector2i(256, 256), Vector2i(512, 512), Vector2i(1024, 1024)]

var world_name := "New World"
var landscape := Landscape.GRASSLAND
var size := Size.MEDIUM
var mountains := Amount.NORMAL
var hills := Amount.NORMAL
var forests := Amount.NORMAL
var water := Amount.NORMAL
var wildlife := Amount.NORMAL
var people := Amount.NORMAL
var world_seed := 0


func map_size() -> Vector2i:
	return MAP_SIZES[size]


## Turns what the player typed into a seed. Numbers are used as they are, and any other
## text is hashed, so "river valley" is as good a seed as 1234.
static func seed_from_text(text: String) -> int:
	var trimmed := text.strip_edges()
	return trimmed.to_int() if trimmed.is_valid_int() else hash(trimmed)
