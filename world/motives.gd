class_name Motives
extends RefCounted
## What draws a town to a choice against another (docs/humans-plan.md, Phase 9c). Each motive
## pulls on it: a multiplier on its chance, 1 for no pull at all, under 1 for one that holds
## it back. The pulls multiply (they add up in the way leanings do: Leanings), and the
## strongest the chronicle may tell is the reason it gives. A choice clears it for each town
## it weighs.

var kinds := PackedInt32Array()
var pulls := PackedFloat32Array()
## The least pull at which the chronicle tells each motive as the reason.
var told := PackedFloat32Array()


func clear() -> void:
	kinds.clear()
	pulls.clear()
	told.clear()


## Adds motive `kind`'s pull, `by`. The chronicle tells it as the reason only if it pulls by
## more than `told_from`: a motive any pull explains, by more than 1; one that's only worth
## telling when it stands out, by more.
func pull(kind: int, by: float, told_from := 1.0) -> void:
	kinds.append(kind)
	pulls.append(by)
	told.append(told_from)


## All the pulls together.
func total() -> float:
	var all := 1.0
	for by in pulls:
		all *= by
	return all


## The motive that pulls hardest of those the chronicle may tell, or -1 if none does.
func strongest() -> int:
	var best := -1
	var most := 1.0
	for k in pulls.size():
		if pulls[k] > most and pulls[k] > told[k]:
			most = pulls[k]
			best = kinds[k]
	return best
