class_name HexGrid
extends RefCounted
## The map's grid of hexagons. Each tile is a hexagon with a point at the top and the
## bottom, laid out in rows, and every odd row is shifted half a tile to the right. Tile
## (x, y) is column x of row y, and the world keeps it at index y * width + x, as in any
## grid. Neighbours and distances follow the hexagons.
##
## On screen each tile fills a WIDTH × HEIGHT pixel box: straight sides 8 pixels tall
## and sloping edges that drop one pixel every two, so they stay crisp as pixel art.
## Rows are ROW_STEP pixels apart, so each row tucks into the points of the row above.

## A tile's width, which is also the distance between tile centres along a row, in pixels.
const WIDTH := 16
## A tile's height from its top point to its bottom point, in pixels.
const HEIGHT := 16
## The distance between rows, in pixels.
const ROW_STEP := 12
## Rows are this much closer together than tiles along a row, which anything that
## measures the map in tiles (like the noise that shapes the land) must allow for to come
## out round rather than squashed on screen.
const ROW_SPACING := float(ROW_STEP) / WIDTH

## The six directions from a tile to its neighbours, going round clockwise from east.
enum Direction { EAST, SOUTH_EAST, SOUTH_WEST, WEST, NORTH_WEST, NORTH_EAST }

## Steps to the neighbour in each Direction, for tiles in even rows and in odd rows.
## Odd rows are shifted right, so the steps up and down differ between them.
const EVEN_ROW_STEPS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1), Vector2i(0, -1),
]
const ODD_ROW_STEPS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, -1),
]


## The tile next to `cell` in `direction` (a Direction). It may be outside the map.
static func neighbour(cell: Vector2i, direction: int) -> Vector2i:
	return cell + (ODD_ROW_STEPS[direction] if cell.y & 1 else EVEN_ROW_STEPS[direction])


## The number of steps between two tiles.
@warning_ignore("integer_division")
static func distance(a: Vector2i, b: Vector2i) -> int:
	# In "cube" coordinates each step changes two of the three by one.
	var dq := (a.x - (a.y - (a.y & 1)) / 2) - (b.x - (b.y - (b.y & 1)) / 2)
	var dr := a.y - b.y
	return (absi(dq) + absi(dr) + absi(dq + dr)) / 2


## The middle of a tile, in pixels from the map's top-left corner.
@warning_ignore("integer_division")
static func center(cell: Vector2i) -> Vector2:
	return Vector2(cell.x * WIDTH + (cell.y & 1) * (WIDTH / 2) + WIDTH / 2, cell.y * ROW_STEP + HEIGHT / 2)


## The tile at `point`, in pixels from the map's top-left corner. It may be outside the map.
@warning_ignore("integer_division")
static func cell_at(point: Vector2) -> Vector2i:
	# The point is in a tile of the row whose band it is in, or in the bottom point of a
	# tile in the row above. Of those two, it's in the one it reaches least far out of.
	var row := floori(point.y / ROW_STEP)
	var best := Vector2i.ZERO
	var best_reach := INF
	for y in [row, row - 1]:
		var shift: int = (y & 1) * (WIDTH / 2)
		var x := floori((point.x - shift) / WIDTH)
		var offset := (point - Vector2(x * WIDTH + shift + WIDTH / 2, y * ROW_STEP + HEIGHT / 2)).abs()
		# WIDTH / 2 on the tile's edge, less inside it.
		var reach := maxf(offset.x, offset.y + offset.x / 2.0)
		if reach < best_reach:
			best_reach = reach
			best = Vector2i(x, y)
	return best


## The size in pixels of a map `size` tiles across, including the half tile that odd
## rows stick out on the right.
@warning_ignore("integer_division")
static func map_size(size: Vector2i) -> Vector2:
	var shift := WIDTH / 2 if size.y > 1 else 0
	return Vector2(size.x * WIDTH + shift, maxi(size.y - 1, 0) * ROW_STEP + HEIGHT)
