class_name Progress
extends RefCounted
## How far a long job running in the background (making or loading a world) has got, so
## the screen can show it. The job reports each step as it starts it, and the screen reads
## `step` and `done`. They are plain numbers, so it's safe for the screen to read them
## while the job is writing them on another thread.

## The steps of making a world and getting it ready to play. A world loaded from a save
## starts at GETTING_READY.
enum Step { SHAPING_LAND, RIVERS, SHORES, PLANTS, ANIMALS, PEOPLE, GETTING_READY, DRAWING }
const STEP_NAMES: Array[String] = [
	"Shaping the land", "Carving rivers", "Shaping coasts and river banks", "Growing plants",
	"Bringing in the animals", "Settling the first peoples", "Getting the world ready", "Drawing the map",
]
## Roughly how long each step takes compared with the others, for a smooth progress bar.
const WEIGHTS: Array[float] = [0.5, 0.3, 3.2, 1.3, 2.1, 0.4, 0.5, 2.4]

## The step under way.
var step := 0
## How far through the whole job, from 0 to 1.
var done := 0.0
var _first := -1


## Starts a step. The first step reported is where the job began.
func report(new_step: Step) -> void:
	if _first < 0:
		_first = new_step
	step = new_step
	done = _weight(_first, new_step) / _weight(_first, Step.size())


## The weights of the steps from `from` up to, but not including, `to`.
static func _weight(from: int, to: int) -> float:
	var total := 0.0
	for k in range(from, to):
		total += WEIGHTS[k]
	return total
