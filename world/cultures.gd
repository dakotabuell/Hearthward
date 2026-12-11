class_name Cultures
extends RefCounted
## The world's peoples. Each has a name and a language of its own (see Language), and every
## town belongs to one; a town that splits off keeps its people. Only the seeds are saved,
## and how far each language's sounds have changed: a language, and the people's name,
## follow from its seed and its stage; and so does the style its towns build in, and the
## ways it's born with.
##
## A people's tongue changes a sound now and then (Names.yearly), sooner the more its ways
## drift: `stages` counts the changes so far, and `change` how far it has come towards the
## next.
##
## A people's ways (docs/humans-plan.md, Phase 9c) are its leanings (Leanings.Lean): what
## it's born with (Leanings.born, from its seed), and how far what has befallen it has moved
## it since (drift, saved), which Leanings.yearly moves.

## Building styles (docs/humans-plan.md, Phase 8k): each people builds its tents, dwellings,
## temples, inns and barns in one of STYLES styles, the same through the ages, by its seed,
## and in the way of its town's region (BuildingStyles).
const STYLES := 4
const STYLE_NAMES: Array[String] = ["thatch and timber", "turf and tar", "whitewash and terracotta", "ochre and reed"]

var seeds := PackedInt64Array()
## Each people's ways, Leanings.COUNT a people in Lean's order: drift since it was born (saved),
## and what it was born with (from its seed, not saved).
var drift := PackedFloat32Array()
var _born := PackedFloat32Array()
## What has befallen each people this year, Leanings.Felt.size() a people (saved).
var felt := PackedFloat32Array()
## The ways each people is known for, as Leanings.noted_ways has them (saved).
var noted := PackedInt32Array()
## How many sound changes each people's tongue has been through (Language.stage), and how far
## it has come towards its next, from 0 to 1 (Names.yearly; both saved).
var stages := PackedInt32Array()
var change := PackedFloat32Array()
var _languages: Array[Language] = []


## Adds a people with the language made from `seed_value`, and returns its number.
func add(seed_value: int) -> int:
	seeds.append(seed_value)
	_languages.append(Language.new(seed_value))
	fit()
	return seeds.size() - 1


func count() -> int:
	return seeds.size()


## People `people`'s language, as it is now (at its stage).
func language(people: int) -> Language:
	while _languages.size() < seeds.size():
		_languages.append(Language.new(seeds[_languages.size()]))
	var tongue := _languages[people]
	var now := stages[people] if people < stages.size() else 0
	if tongue.stage != now:
		tongue.set_stage(now)
	return tongue


## "the Kavari"
func people_name(people: int) -> String:
	return language(people).people_name


## "Kavarin": the tongue a people speaks, as they call it now.
func tongue_name(people: int) -> String:
	return language(people).tongue_name


## The style a people builds in (STYLES), by its seed.
func style(people: int) -> int:
	return posmod(hash([seeds[people], "style"]), STYLES)


## One of a people's ways (a Leanings.Lean): what it was born with, and its drift since.
func way(people: int, lean: int) -> float:
	fit()
	var k := people * Leanings.COUNT + lean
	return _born[k] + drift[k]


## All of a people's ways, in Lean's order (a copy); none for no people (-1).
func ways_of(people: int) -> PackedFloat64Array:
	var ways := PackedFloat64Array()
	ways.resize(Leanings.COUNT)
	ways.fill(0.0)
	if people < 0:
		return ways
	fit()
	var at := people * Leanings.COUNT
	for k in Leanings.COUNT:
		ways[k] = _born[at + k] + drift[at + k]
	return ways


## Sets the ways a people was born with (for tests), keeping its drift.
func set_born(people: int, ways: PackedFloat32Array) -> void:
	fit()
	for k in Leanings.COUNT:
		_born[people * Leanings.COUNT + k] = ways[k]
	noted[people] = Leanings.noted_ways(self, people, 0)


## Fits the ways to the peoples: the ways each is born with, from its seed; and for a people
## with none yet (new, or from a save before ways), no drift, nothing felt, and the ways it
## was born with noted. A people whose tongue hasn't changed yet (new, or from a save before
## names) has its first sounds, and a head start towards its first change (Names.head_start).
func fit() -> void:
	var peoples := seeds.size()
	var had := noted.size()
	if _born.size() != peoples * Leanings.COUNT:
		_born = PackedFloat32Array()
		for p in peoples:
			_born.append_array(Leanings.born(seeds[p]))
	if drift.size() == peoples * Leanings.COUNT and felt.size() == peoples * Leanings.Felt.size() and had == peoples \
			and stages.size() == peoples and change.size() == peoples:
		return
	_extend(drift, peoples * Leanings.COUNT)
	_extend(felt, peoples * Leanings.Felt.size())
	noted.resize(peoples)
	for p in range(had, peoples):
		noted[p] = Leanings.noted_ways(self, p, 0)
	var had_stages := stages.size()
	stages.resize(peoples)
	for p in range(had_stages, peoples):
		stages[p] = 0
	var had_change := change.size()
	change.resize(peoples)
	for p in range(had_change, peoples):
		change[p] = Names.head_start(seeds[p])


## Grows `values` to `size` with zeros (or cuts it to it).
static func _extend(values: PackedFloat32Array, size: int) -> void:
	var had := values.size()
	values.resize(size)
	for k in range(had, size):
		values[k] = 0.0
