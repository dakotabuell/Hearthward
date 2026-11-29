class_name Cultures
extends RefCounted
## The world's peoples. Each has a name and a language of its own (see Language), and every
## town belongs to one; a town that splits off keeps its people. Only the seeds are saved:
## a language, and the people's name, follow from its seed; and so does the style its towns
## build in.

## Building styles (docs/humans-plan.md, Phase 8k): each people builds its tents, dwellings,
## temples, inns and barns in one of STYLES styles, the same through the ages, by its seed,
## and in the way of its town's region (BuildingStyles).
const STYLES := 4
const STYLE_NAMES: Array[String] = ["thatch and timber", "turf and tar", "whitewash and terracotta", "ochre and reed"]

var seeds := PackedInt64Array()
var _languages: Array[Language] = []


## Adds a people with the language made from `seed_value`, and returns its number.
func add(seed_value: int) -> int:
	seeds.append(seed_value)
	_languages.append(Language.new(seed_value))
	return seeds.size() - 1


func count() -> int:
	return seeds.size()


func language(people: int) -> Language:
	while _languages.size() < seeds.size():
		_languages.append(Language.new(seeds[_languages.size()]))
	return _languages[people]


## "the Kavari"
func people_name(people: int) -> String:
	return language(people).people_name


## The style a people builds in (STYLES), by its seed.
func style(people: int) -> int:
	return posmod(hash([seeds[people], "style"]), STYLES)
