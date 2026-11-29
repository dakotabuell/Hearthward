class_name Language
extends RefCounted
## A made-up language for one of the world's peoples: the sounds it uses and how it puts
## them into words, so the names of its people and towns sound alike, and unlike their
## neighbours'. Everything about it follows from its seed, so it never needs saving.

const ONSETS: Array[String] = ["b", "d", "f", "g", "h", "k", "l", "m", "n", "p", "r", "s", "t", "v", "z", "sh",
		"th", "kh", "w", "y"]
const VOWELS: Array[String] = ["a", "a", "e", "e", "i", "i", "o", "o", "u", "ai", "ei", "ou", "ia"]
const CODAS: Array[String] = ["n", "r", "l", "s", "k", "m", "t", "sh", "th"]
## How a people's name can end: the Kavari, the Toruk, the Ennith.
const PEOPLE_ENDINGS: Array[String] = ["i", "ani", "ek", "ar", "en", "ush", "ai", "osi", "ir", "uk", "eth", "a"]

## The people's name for themselves.
var people_name := ""

var _onsets := PackedStringArray()
var _vowels := PackedStringArray()
var _codas := PackedStringArray()
var _closed := 0.3  # Chance a syllable ends in a consonant.


func _init(seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	_onsets = _pick(rng, ONSETS, rng.randi_range(6, 10))
	_vowels = _pick(rng, VOWELS, rng.randi_range(3, 5))
	_codas = _pick(rng, CODAS, rng.randi_range(1, 4))
	_closed = rng.randf_range(0.1, 0.45)
	var root := _word(rng, 2).to_lower()
	var ending := PEOPLE_ENDINGS[rng.randi_range(0, PEOPLE_ENDINGS.size() - 1)]
	# An ending that starts with a vowel takes the place of the root's last vowel.
	if ending.left(1) in "aeiou" and root.right(1) in "aeiou":
		root = root.left(-1)
	people_name = _capital(root + ending)


## A person's name, made from `seed_value`: two syllables, now and then three.
func person_name(seed_value: int) -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return _word(rng, 3 if rng.randf() < 0.25 else 2)


## A town's name, made from `seed_value`: two or three syllables.
func place_name(seed_value: int) -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 7919 + 17
	return _word(rng, 2 + int(rng.randf() < 0.4))


func _word(rng: RandomNumberGenerator, syllables: int) -> String:
	var text := ""
	for k in syllables:
		if k > 0 or rng.randf() < 0.85:
			text += _onsets[rng.randi_range(0, _onsets.size() - 1)]
		text += _vowels[rng.randi_range(0, _vowels.size() - 1)]
		# Mostly the last syllable ends in a consonant, now and then one in the middle.
		if rng.randf() < (_closed if k == syllables - 1 else _closed * 0.4):
			text += _codas[rng.randi_range(0, _codas.size() - 1)]
	return _capital(text)


## `count` different entries of `from`, picked at random.
static func _pick(rng: RandomNumberGenerator, from: Array[String], count: int) -> PackedStringArray:
	var left := from.duplicate()
	var picked := PackedStringArray()
	while picked.size() < count and not left.is_empty():
		var k := rng.randi_range(0, left.size() - 1)
		if not left[k] in picked:
			picked.append(left[k])
		left.remove_at(k)
	return picked


static func _capital(text: String) -> String:
	return text.left(1).to_upper() + text.substr(1)
