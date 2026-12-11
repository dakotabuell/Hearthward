class_name Language
extends RefCounted
## A made-up language for one of the world's peoples: the sounds it uses and how it puts
## them into words, so the names of its people and towns sound alike, and unlike their
## neighbours'. Everything about it follows from its seed and how far its sounds have
## changed (stage), so only the stage needs saving (Cultures keeps it).
##
## Its sounds change as the ages pass (docs/humans-plan.md, "Names"): it goes through a
## series of sound changes, each worked out from its seed in turn (change), and `stage` says
## how many it has been through. A change turns one sound into another everywhere (a to e),
## or in one place (t between vowels to d, k before e or i to ch, a first h dropped, a last d
## to t), or drops a vowel from long words, or adds one to short ones. Each change is picked
## to change some of the language's words, and never to undo or repeat an earlier one (a to
## e, then e to a; or a last vowel dropped, then one added). Every word the
## language makes is made in its first sounds and put through each change so far, so new
## names sound as the language does now; the world's lasting names (its towns, realms and
## ruling houses) are put through each change as it comes (Names.shift), so the Kavari
## become the Kevari, and Ostra Ostre.
##
## It also names what its people found: their tongue (the Kavari speak Kavarin), their lands
## (Kavaria, or Ostrand round the town of Ostra), and their ruling houses, after the founder
## (the Tamids), or as "the house of Tamo" for a people that names its houses so.

const ONSETS: Array[String] = ["b", "d", "f", "g", "h", "k", "l", "m", "n", "p", "r", "s", "t", "v", "z", "sh",
		"th", "kh", "w", "y"]
const VOWELS: Array[String] = ["a", "a", "e", "e", "i", "i", "o", "o", "u", "ai", "ei", "ou", "ia"]
const CODAS: Array[String] = ["n", "r", "l", "s", "k", "m", "t", "sh", "th"]
## How a people's name can end: the Kavari, the Toruk, the Ennith.
const PEOPLE_ENDINGS: Array[String] = ["i", "ani", "ek", "ar", "en", "ush", "ai", "osi", "ir", "uk", "eth", "a"]
## How a people's tongue is named after them: the Kavari speak Kavarin.
const TONGUE_ENDINGS: Array[String] = ["in", "ish", "ic", "an", "esh", "ur", "ek", "ol"]
## How a land is named after a people or a town: Kavaria, Ostrand.
const LAND_ENDINGS: Array[String] = ["ia", "and", "ar", "esh", "or", "un", "eth", "ai", "ost", "ien"]
## How a ruling house is named after its founder: the Tamids. HOUSE_OF_SHARE of peoples put
## no ending on, and call it "the house of Tamo".
const HOUSE_ENDINGS: Array[String] = ["id", "ing", "ad", "ung", "en", "ar", "ik", "ot"]
const HOUSE_OF_SHARE := 0.35
## The share of peoples who name a kingdom after themselves first (Kavaria), not after its
## capital (Ostrand).
const LANDS_AFTER_PEOPLE := 0.6

## The kinds of sound change (see the top): a vowel everywhere; a word's last vowel; a
## consonant between vowels, before e or i, at a word's start, everywhere, or at its end; a
## long word's last vowel or a middle one dropped; and a vowel added to a short word that ends
## in a consonant.
enum Change { VOWEL, LAST_VOWEL, BETWEEN, BEFORE_FRONT, FIRST, CONSONANT, LAST, DROP_LAST, DROP_MIDDLE, ADD_LAST }
## How often each kind comes up, in Change's order.
const CHANGE_ODDS: Array[float] = [3.0, 1.0, 2.0, 1.0, 1.0, 2.0, 2.0, 1.0, 1.0, 1.0]
## Each kind's changes, in Change's order: the sound and what it becomes (nothing, to drop
## it). The kinds that drop a vowel need no sounds named, and ADD_LAST names the vowel added.
const CHANGES: Array = [
	[["a", "e"], ["e", "i"], ["o", "u"], ["u", "o"], ["i", "e"], ["a", "o"], ["o", "a"], ["e", "a"], ["ai", "e"],
			["ei", "i"], ["ou", "u"], ["au", "o"]],
	[["a", "e"], ["o", "e"], ["u", "o"], ["i", "e"], ["e", "a"], ["a", "o"]],
	[["t", "d"], ["k", "g"], ["p", "b"], ["s", "z"], ["s", "r"], ["f", "v"], ["b", "v"], ["g", "y"]],
	[["k", "ch"], ["g", "j"], ["s", "sh"], ["t", "ch"], ["kh", "sh"]],
	[["h", ""], ["w", "v"], ["p", "f"], ["s", "h"], ["kh", "h"], ["y", ""]],
	[["th", "t"], ["th", "f"], ["kh", "h"], ["kh", "k"], ["sh", "s"], ["z", "s"], ["w", "v"], ["p", "f"],
			["ch", "sh"]],
	[["n", ""], ["s", ""], ["t", ""], ["m", "n"], ["d", "t"], ["g", "k"], ["z", "s"], ["b", "p"], ["v", "f"]],
	[["", ""]],
	[["", ""]],
	[["", "a"], ["", "e"], ["", "o"], ["", "i"]],
]
## How many changes are tried for each step (change), for one that changes some of the
## language's words; and how many of its place names, besides its people's and tongue's
## names, it's tried on.
const CHANGE_TRIES := 16
const SAMPLE_WORDS := 12
## The fewest letters a changed word keeps: a change that would leave fewer passes it by.
const MIN_LETTERS := 3
## The sounds written with two letters (the rest are a letter each); the vowels, and those
## made at the front of the mouth (before which k becomes ch).
const PAIRS: Array[String] = ["sh", "th", "kh", "ch", "ai", "ei", "ou", "au", "oi"]
const VOWEL_SOUNDS: Array[String] = ["a", "e", "i", "o", "u", "ai", "ei", "ou", "au", "oi"]
const FRONT: Array[String] = ["e", "i", "ei"]
## A dropped vowel brings two consonants together (DROP_MIDDLE), which only goes where they
## can be said together: before r or l (tr, kl), or after r, l, n, m or s (rt, nd, st).
const LIQUIDS: Array[String] = ["r", "l"]
const LEADS: Array[String] = ["r", "l", "n", "m", "s"]
const GLIDES: Array[String] = ["h", "y", "w"]
## The most words remembered as changed (see _evolved), before starting afresh.
const MOST_REMEMBERED := 4096

## The people's names for themselves and for their tongue, as they say them now.
var people_name := ""
var tongue_name := ""
## How many sound changes it has been through (set_stage).
var stage := 0

var _seed := 0
var _onsets := PackedStringArray()
var _vowels := PackedStringArray()
var _codas := PackedStringArray()
var _closed := 0.3  # Chance a syllable ends in a consonant.
## The people's and tongue's names in the language's first sounds, and the endings of its
## lands and houses ("" for "the house of Tamo"), and how it names its kingdoms first.
var _first_people := ""
var _first_tongue := ""
var _land_ending := ""
var _house_ending := ""
var _lands_after_people := true
## The sound changes worked out so far, each [Change, sound, what it becomes]; and the words
## each next change is tried on, as they are after those.
var _changes: Array = []
var _samples := PackedStringArray()
## Words in their first sounds, and what they are at this stage.
var _remembered := {}


func _init(seed_value: int) -> void:
	_seed = seed_value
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
	_first_people = _capital(root + ending)
	# What it names after its people and founders, by a seed of its own, so the names above
	# stay as they were before it named those.
	var names := RandomNumberGenerator.new()
	names.seed = hash([seed_value, "names"])
	var tongue_ending := TONGUE_ENDINGS[names.randi_range(0, TONGUE_ENDINGS.size() - 1)]
	_first_tongue = joined(_first_people, tongue_ending)
	var lands := LAND_ENDINGS.filter(func(land: String) -> bool: return land != tongue_ending)
	_land_ending = lands[names.randi_range(0, lands.size() - 1)]  # So its land isn't named as its tongue.
	_house_ending = "" if names.randf() < HOUSE_OF_SHARE \
			else HOUSE_ENDINGS[names.randi_range(0, HOUSE_ENDINGS.size() - 1)]
	_lands_after_people = names.randf() < LANDS_AFTER_PEOPLE
	_samples = PackedStringArray([_first_people, _first_tongue])
	for k in SAMPLE_WORDS:
		_samples.append(_first_place(hash([seed_value, "sample", k])))
	set_stage(0)


## Brings the language to `count` sound changes: its people's and tongue's names, and every
## word it makes from now on, as they are after them.
func set_stage(count: int) -> void:
	stage = count
	_remembered.clear()
	people_name = evolve(_first_people, 0, count)
	tongue_name = evolve(_first_tongue, 0, count)


## A person's name, made from `seed_value`: two syllables, now and then three.
func person_name(seed_value: int) -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return _evolved(_word(rng, 3 if rng.randf() < 0.25 else 2))


## A town's name, made from `seed_value`: two or three syllables.
func place_name(seed_value: int) -> String:
	return _evolved(_first_place(seed_value))


## "Kavaria": the land of this people, named after them.
func people_land() -> String:
	return joined(people_name, _land_ending)


## "Ostrand": the land round the town named `town`.
func town_land(town: String) -> String:
	return joined(town.get_slice(" ", 0), _land_ending)


## A name for a land, made from `seed_value`: a place name with the language's land ending.
func coined_land(seed_value: int) -> String:
	return joined(place_name(seed_value), _land_ending)


## Whether this people names a kingdom after itself before naming it after its capital.
func lands_after_people() -> bool:
	return _lands_after_people


## The name a house founded by `founder` takes: the founder's own, for a people that calls
## it "the house of Tamo" (houses_of), or with the language's house ending: Tamid.
func house_word(founder: String) -> String:
	return founder if _house_ending.is_empty() else joined(founder, _house_ending)


## Whether this people calls its houses "the house of Tamo", not "the Tamids".
func houses_of() -> bool:
	return _house_ending.is_empty()


## Sound change number `k` (from 0), [Change, sound, what it becomes]: worked out from the
## seed, the first of CHANGE_TRIES tried that changes one of the sample words as they are by
## then, and doesn't undo or repeat an earlier change.
func change(k: int) -> Array:
	while _changes.size() <= k:
		var next := _pick_change(_changes.size())
		_changes.append(next)
		for w in _samples.size():
			_samples[w] = changed(_samples[w], next)
	return _changes[k]


## `word` as it is after sound changes `from` to `to` (not counting `to`).
func evolve(word: String, from: int, to: int) -> String:
	for k in range(from, to):
		word = changed(word, change(k))
	return word


## `word`, after one sound change `sound` ([Change, sound, what it becomes]): each part of it
## made of letters, as the change leaves it, unless that's too little to say (fewer than
## MIN_LETTERS letters, no vowel, or three consonants together), when it stays as it was.
static func changed(word: String, sound: Array) -> String:
	var parts := word.split(" ")
	for p in parts.size():
		var part := parts[p]
		if part.is_empty() or part[0].to_lower() == part[0].to_upper():
			continue  # Not a word: "Ostra 3".
		var sounds := _sounds(part)
		var after := _apply(sounds, sound)
		if after == sounds:
			continue
		after = _tidy(after)
		if not _sayable(after):
			continue
		var text := "".join(after)
		parts[p] = _capital(text) if part[0] != part[0].to_lower() else text
	return " ".join(parts)


## "a between vowels became d", "a last n was dropped": sound change `sound` in words.
static func describe(sound: Array) -> String:
	var from: String = sound[1]
	var to: String = sound[2]
	var becomes := ("became " + to) if not to.is_empty() else "was dropped"
	match sound[0]:
		Change.VOWEL, Change.CONSONANT:
			return "%s %s" % [from, becomes]
		Change.LAST_VOWEL:
			return "a last %s %s" % [from, becomes]
		Change.BETWEEN:
			return "%s between vowels %s" % [from, becomes]
		Change.BEFORE_FRONT:
			return "%s before e and i %s" % [from, becomes]
		Change.FIRST:
			return "a first %s %s" % [from, becomes]
		Change.LAST:
			return "a last %s %s" % [from, becomes]
		Change.DROP_LAST:
			return "long words lost their last vowel"
		Change.DROP_MIDDLE:
			return "long words lost a vowel in the middle"
		_:
			return "short words gained a last %s" % to


## `word` with `ending` (which starts with a vowel) put on, in place of its last vowel if it
## ends in one: Kavari and "ia" make Kavaria.
static func joined(word: String, ending: String) -> String:
	var sounds := _sounds(word)
	if sounds.size() > 1 and _is_vowel(sounds[sounds.size() - 1]):
		sounds.remove_at(sounds.size() - 1)
	return _capital("".join(sounds) + ending)


## A word, made in the language's first sounds, as it is now: worked out once, and then
## remembered (up to MOST_REMEMBERED words) until the next change.
func _evolved(first: String) -> String:
	if stage == 0:
		return first
	var known: Variant = _remembered.get(first)
	if known != null:
		return known
	if _remembered.size() >= MOST_REMEMBERED:
		_remembered.clear()
	var now := evolve(first, 0, stage)
	_remembered[first] = now
	return now


func _first_place(seed_value: int) -> String:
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


## Sound change `k`: of CHANGE_TRIES tried, each from the seed, the first that changes one
## of the sample words and undoes or repeats no earlier change (or the first that does
## neither, if none changes any).
func _pick_change(k: int) -> Array:
	var first: Array = []
	for attempt in CHANGE_TRIES:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([_seed, "sound", k, attempt])
		var kind := _weighted(rng, CHANGE_ODDS)
		var pairs: Array = CHANGES[kind]
		var pair: Array = pairs[rng.randi_range(0, pairs.size() - 1)]
		var next := [kind, pair[0], pair[1]]
		if _undoes(next):
			continue
		if first.is_empty():
			first = next
		for word in _samples:
			if changed(word, next) != word:
				return next
	return first if not first.is_empty() else [Change.VOWEL, "a", "a"]


## Whether `next` is an earlier change again, or turns back what an earlier change turned,
## anywhere in a word or in one place (a to e, then e to a; sh to s, then s to sh before e and
## i), or adds a last vowel where one was dropped, or drops one where one was added.
func _undoes(next: Array) -> bool:
	for done: Array in _changes:
		if done == next:
			return true
		if (done[0] == Change.DROP_LAST and next[0] == Change.ADD_LAST) \
				or (done[0] == Change.ADD_LAST and next[0] == Change.DROP_LAST):
			return true
		if not String(next[1]).is_empty() and not String(next[2]).is_empty() and done[1] == next[2] \
				and done[2] == next[1]:
			return true
	return false


## The sounds of `word`, lower case: the two-letter ones (PAIRS) as one, the rest a letter
## each.
static func _sounds(word: String) -> PackedStringArray:
	var text := word.to_lower()
	var sounds := PackedStringArray()
	var k := 0
	while k < text.length():
		var two := text.substr(k, 2)
		if two.length() == 2 and two in PAIRS:
			sounds.append(two)
			k += 2
		else:
			sounds.append(text[k])
			k += 1
	return sounds


## `sounds` after sound change `sound` (dropped sounds left empty, for _tidy).
static func _apply(sounds: PackedStringArray, sound: Array) -> PackedStringArray:
	var n := sounds.size()
	var out := sounds.duplicate()
	if n < 2:
		return out
	var from: String = sound[1]
	var to: String = sound[2]
	var last := n - 1
	match sound[0]:
		Change.VOWEL, Change.CONSONANT:
			for k in n:
				if sounds[k] == from:
					out[k] = to
		Change.LAST_VOWEL:
			if sounds[last] == from:
				out[last] = to
		Change.BETWEEN:
			for k in range(1, last):
				if sounds[k] == from and _is_vowel(sounds[k - 1]) and _is_vowel(sounds[k + 1]):
					out[k] = to
		Change.BEFORE_FRONT:
			for k in last:
				if sounds[k] == from and sounds[k + 1] in FRONT:
					out[k] = to
		Change.FIRST:
			if sounds[0] == from and _is_vowel(sounds[1]):
				out[0] = to
		Change.LAST:
			if sounds[last] == from and _is_vowel(sounds[last - 1]) and _syllables(sounds) >= 2:
				out[last] = to
		Change.DROP_LAST:
			if n > 2 and _syllables(sounds) >= 3 and _is_vowel(sounds[last]) and not _is_vowel(sounds[last - 1]) \
					and _is_vowel(sounds[last - 2]):
				out[last] = ""
		Change.DROP_MIDDLE:
			if _syllables(sounds) >= 3:
				for k in range(2, n - 2):
					if _is_vowel(sounds[k]) and _is_vowel(sounds[k - 2]) and _is_vowel(sounds[k + 2]) \
							and not _is_vowel(sounds[k - 1]) and not _is_vowel(sounds[k + 1]) \
							and _joins(sounds[k - 1], sounds[k + 1]):
						out[k] = ""
						break
		Change.ADD_LAST:
			if not _is_vowel(sounds[last]) and _syllables(sounds) <= 2:
				out.append(to)
	return out


## `sounds` with the dropped ones gone, and a sound twice in a row once.
static func _tidy(sounds: PackedStringArray) -> PackedStringArray:
	var out := PackedStringArray()
	for s in sounds:
		if not s.is_empty() and (out.is_empty() or out[out.size() - 1] != s):
			out.append(s)
	return out


## Whether `sounds` make a word that can be said: MIN_LETTERS letters or more, a vowel, and
## never three consonants together.
static func _sayable(sounds: PackedStringArray) -> bool:
	var letters := 0
	var vowels := 0
	var run := 0
	for s in sounds:
		letters += s.length()
		if _is_vowel(s):
			vowels += 1
			run = 0
		else:
			run += 1
			if run > 2:
				return false
	return letters >= MIN_LETTERS and vowels > 0


## Whether consonants `a` and `b` can come together where a vowel between them drops.
static func _joins(a: String, b: String) -> bool:
	if a == b or a in GLIDES or b in GLIDES:
		return false
	return (b in LIQUIDS and not a in LIQUIDS) or a in LEADS


static func _is_vowel(s: String) -> bool:
	return s in VOWEL_SOUNDS


static func _syllables(sounds: PackedStringArray) -> int:
	var count := 0
	for s in sounds:
		if _is_vowel(s):
			count += 1
	return count


## One of `odds`' places, at random, as likely as its odds.
static func _weighted(rng: RandomNumberGenerator, odds: Array[float]) -> int:
	var total := 0.0
	for odd in odds:
		total += odd
	var roll := rng.randf() * total
	for k in odds.size():
		roll -= odds[k]
		if roll < 0.0:
			return k
	return odds.size() - 1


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
