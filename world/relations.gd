class_name Relations
extends RefCounted
## What towns think of each other, and where they stand. Every pair of towns that know of
## each other has an affinity, one each way, from -100 to +100: affinity(a, b) is how a feels
## about b. It is SAME_PEOPLE if they're of the same people, plus what their faiths make of
## each other (Faiths.between), plus their modifiers, each with a reason. Some reasons are MUTUAL, felt by both (kin, rivals for land, trade, war...);
## the rest are felt by one town about another (raided us, killed our people, tribute we
## pay). Most fade with time, halving every HALF_LIFE_YEARS; allies and war don't while
## they last. See docs/humans-plan.md.
##
## It also keeps the wars (see Diplomacy for how they start and end) and the truces after
## them. Alliances are the ALLIES modifier, and wars the AT_WAR modifier besides their
## entry here; vassals are Towns.overlord.

## Saves store reasons as numbers: only ever add new ones at the end.
enum Reason {
	KIN, RIVALS, QUARREL, TRADED, ALLIES, FOUGHT_TOGETHER, RAIDED, KILLED, ATTACKED_FRIENDS, AT_WAR, TRIBUTE, FEASTED,
	FAR_FROM_THRONE, OTHERS_ROSE, COMMON_FOE,
}
const REASON_NAMES: Array[String] = [
	"kin", "rivals for land", "split in a quarrel", "traded with", "allies", "fought side by side", "raided us",
	"killed our people", "attacked our friends", "at war", "tribute we pay", "feasted together",
	"far from the throne", "others rose against them", "a common foe",
]
## How long each lasts: years for it to halve, or INF for those that hold while they last.
const HALF_LIFE_YEARS: Array[float] = [30.0, 5.0, 10.0, 3.0, INF, 5.0, 4.0, 5.0, 4.0, INF, 5.0, 3.0, 5.0, 3.0, 10.0]
## The reasons both towns of a pair feel, as bits of Reason.
const MUTUAL := 1 << Reason.KIN | 1 << Reason.RIVALS | 1 << Reason.QUARREL | 1 << Reason.TRADED \
		| 1 << Reason.ALLIES | 1 << Reason.FOUGHT_TOGETHER | 1 << Reason.AT_WAR | 1 << Reason.FEASTED \
		| 1 << Reason.COMMON_FOE
const SAME_PEOPLE := 15.0
## Two bands with camps this close compete for the same land: each month their affinity
## drops by RIVALRY, down to MOST_RIVALRY.
const RIVALRY := -2.0
const MOST_RIVALRY := -30.0
const KIN := 40.0
## A band that splits away hungry leaves in a quarrel.
const QUARREL := -30.0

## Pairs of towns that know of each other (pair key: the day they met).
var known := {}
## The modifiers, one entry per modifier: who feels it (for a MUTUAL reason, the lower of
## the pair), about whom, its reason, its value when last set, and the day it was set (it
## fades from then on).
var mod_a := PackedInt32Array()
var mod_b := PackedInt32Array()
var mod_reason := PackedByteArray()
var mod_value := PackedFloat32Array()
var mod_day := PackedInt32Array()
## The wars, one entry each: the town that went to war and the one it went to war with,
## the day it began, the people each side has lost in it, and the day of its last raid.
var war_a := PackedInt32Array()
var war_b := PackedInt32Array()
var war_since := PackedInt32Array()
var war_losses_a := PackedInt32Array()
var war_losses_b := PackedInt32Array()
var war_last_raid := PackedInt32Array()
## Pairs at peace after a war (pair key: the day the truce ends).
var truces := {}

# Not saved: worked out by prepare() and kept up to date.
## Each pair's modifiers (pair key: their indexes), and each town's acquaintances.
var _pair_mods := {}
var _acquainted := {}


## The key for a pair of towns, the same whichever way round.
static func key(a: int, b: int) -> int:
	return mini(a, b) * 1048576 + maxi(a, b)


## Works out the indexes. Call it once a world is made or loaded.
func prepare() -> void:
	_pair_mods.clear()
	for k in mod_a.size():
		_index_mod(k)
	_acquainted.clear()
	for pair: int in known:
		@warning_ignore("integer_division")
		var low := pair / 1048576
		var high := pair - low * 1048576
		_add_acquaintance(low, high)
		_add_acquaintance(high, low)


## Makes two towns known to each other. Returns whether they were strangers.
func meet(a: int, b: int, day: int) -> bool:
	var pair := key(a, b)
	if known.has(pair):
		return false
	known[pair] = day
	_add_acquaintance(a, b)
	_add_acquaintance(b, a)
	return true


func knows(a: int, b: int) -> bool:
	return known.has(key(a, b))


## Changes the modifier `a` feels about `b` for `reason` (for a MUTUAL reason, the one they
## share) by `change`, keeping it between `lowest` and `highest`, and starts it fading afresh
## from today. Adds it if there was none.
func adjust(a: int, b: int, reason: Reason, change: float, lowest: float, highest: float, day: int) -> void:
	meet(a, b, day)
	var k := _find(a, b, reason)
	if k < 0:
		var mutual := MUTUAL & (1 << reason) != 0
		mod_a.append(mini(a, b) if mutual else a)
		mod_b.append(maxi(a, b) if mutual else b)
		mod_reason.append(reason)
		mod_value.append(clampf(change, lowest, highest))
		mod_day.append(day)
		_index_mod(mod_a.size() - 1)
		return
	mod_value[k] = clampf(_faded(k, day) + change, lowest, highest)
	mod_day[k] = day


## Sets a modifier that holds while it lasts (ALLIES, AT_WAR) to `amount`.
func hold(a: int, b: int, reason: Reason, amount: float, day: int) -> void:
	var k := _find(a, b, reason)
	if k >= 0:
		mod_value[k] = amount
		mod_day[k] = day
	else:
		adjust(a, b, reason, amount, minf(amount, 0.0), maxf(amount, 0.0), day)


## Takes away a modifier, if there is one.
func drop(a: int, b: int, reason: Reason) -> void:
	var k := _find(a, b, reason)
	if k < 0:
		return
	var last := mod_a.size() - 1
	var pair := key(mod_a[k], mod_b[k])
	_unindex_mod(k, pair)
	if k != last:
		# Move the last modifier into its place.
		var last_pair := key(mod_a[last], mod_b[last])
		_unindex_mod(last, last_pair)
		mod_a[k] = mod_a[last]
		mod_b[k] = mod_b[last]
		mod_reason[k] = mod_reason[last]
		mod_value[k] = mod_value[last]
		mod_day[k] = mod_day[last]
		_index_mod(k)
	mod_a.resize(last)
	mod_b.resize(last)
	mod_reason.resize(last)
	mod_value.resize(last)
	mod_day.resize(last)


## The modifier `a` feels about `b` for `reason` today, or 0.
func value(a: int, b: int, reason: Reason, day: int) -> float:
	var k := _find(a, b, reason)
	return _faded(k, day) if k >= 0 else 0.0


func has(a: int, b: int, reason: Reason) -> bool:
	return _find(a, b, reason) >= 0


## How `a` feels about `b`, from -100 to +100.
func affinity(world: WorldData, a: int, b: int, day: int) -> float:
	var total := SAME_PEOPLE if world.towns.culture[a] == world.towns.culture[b] else 0.0
	total += Faiths.between(world, a, b)
	var mods: Variant = _pair_mods.get(key(a, b))
	if mods != null:
		for k: int in mods:
			if mod_a[k] == a or MUTUAL & (1 << mod_reason[k]) != 0:
				total += _faded(k, day)
	return clampf(total, -100.0, 100.0)


## What makes up how `a` feels about `b`: [reason name, value] pairs, the biggest first.
func breakdown(world: WorldData, a: int, b: int, day: int) -> Array:
	var parts := []
	if world.towns.culture[a] == world.towns.culture[b]:
		parts.append(["same people", SAME_PEOPLE])
	var faiths := Faiths.between(world, a, b)
	if faiths != 0.0:
		parts.append(["same faith" if faiths > 0.0 else "unbelievers", faiths])
	var mods: Variant = _pair_mods.get(key(a, b))
	if mods != null:
		for k: int in mods:
			if (mod_a[k] == a or MUTUAL & (1 << mod_reason[k]) != 0) and absf(_faded(k, day)) >= 0.5:
				parts.append([REASON_NAMES[mod_reason[k]], _faded(k, day)])
	parts.sort_custom(func(x: Array, y: Array) -> bool: return absf(x[1]) > absf(y[1]))
	return parts


## The towns `town` knows of.
func acquaintances(town: int) -> PackedInt32Array:
	var found: Variant = _acquainted.get(town)
	return (found as PackedInt32Array).duplicate() if found != null else PackedInt32Array()


func are_allies(a: int, b: int) -> bool:
	return has(a, b, Reason.ALLIES)


func at_war(a: int, b: int) -> bool:
	return has(a, b, Reason.AT_WAR)


## Whether `a` holds a grievance against `b`: it has raided `a` or killed its people.
func wronged(a: int, b: int, day: int) -> bool:
	return value(a, b, Reason.RAIDED, day) <= -5.0 or value(a, b, Reason.KILLED, day) <= -5.0


## Whether two towns keep a truce after a war.
func in_truce(a: int, b: int, day: int) -> bool:
	return truces.get(key(a, b), -1) > day


# --- Wars --------------------------------------------------------------------------------------

## The war between two towns (its index), or -1.
func war_between(a: int, b: int) -> int:
	for k in war_a.size():
		if (war_a[k] == a and war_b[k] == b) or (war_a[k] == b and war_b[k] == a):
			return k
	return -1


## The towns `town` is at war with.
func enemies(town: int) -> PackedInt32Array:
	var found := PackedInt32Array()
	for k in war_a.size():
		if war_a[k] == town:
			found.append(war_b[k])
		elif war_b[k] == town:
			found.append(war_a[k])
	return found


## `a` goes to war with `b`.
func start_war(a: int, b: int, day: int) -> void:
	if war_between(a, b) >= 0:
		return
	war_a.append(a)
	war_b.append(b)
	war_since.append(day)
	war_losses_a.append(0)
	war_losses_b.append(0)
	war_last_raid.append(day)
	hold(a, b, Reason.AT_WAR, -30.0, day)
	truces.erase(key(a, b))


## Ends war `k`; with a truce of `truce_days` from `day` if that's more than 0.
func end_war(k: int, day: int, truce_days: int) -> void:
	var a := war_a[k]
	var b := war_b[k]
	drop(a, b, Reason.AT_WAR)
	if truce_days > 0:
		truces[key(a, b)] = day + truce_days
	for list: Variant in [war_a, war_b, war_since, war_losses_a, war_losses_b, war_last_raid]:
		list.remove_at(k)


## Counts `dead` of `town`'s people as lost in its war with `other`, if they're at war.
func count_losses(town: int, other: int, dead: int, day: int) -> void:
	var k := war_between(town, other)
	if k < 0:
		return
	if war_a[k] == town:
		war_losses_a[k] += dead
	else:
		war_losses_b[k] += dead
	war_last_raid[k] = day


## Forgets a town that is no more, and everything to do with it.
func forget(town: int) -> void:
	for pair: int in known.keys():
		@warning_ignore("integer_division")
		var low := pair / 1048576
		if low == town or pair - low * 1048576 == town:
			known.erase(pair)
			truces.erase(pair)
	for k in range(mod_a.size() - 1, -1, -1):
		if mod_a[k] == town or mod_b[k] == town:
			mod_a.remove_at(k)
			mod_b.remove_at(k)
			mod_reason.remove_at(k)
			mod_value.remove_at(k)
			mod_day.remove_at(k)
	for k in range(war_a.size() - 1, -1, -1):
		if war_a[k] == town or war_b[k] == town:
			for list: Variant in [war_a, war_b, war_since, war_losses_a, war_losses_b, war_last_raid]:
				list.remove_at(k)
	prepare()


func _find(a: int, b: int, reason: Reason) -> int:
	var mods: Variant = _pair_mods.get(key(a, b))
	if mods == null:
		return -1
	var mutual := MUTUAL & (1 << reason) != 0
	for k: int in mods:
		if mod_reason[k] == reason and (mutual or mod_a[k] == a):
			return k
	return -1


func _faded(k: int, day: int) -> float:
	var half_life := HALF_LIFE_YEARS[mod_reason[k]]
	if is_inf(half_life):
		return mod_value[k]
	var years := (day - mod_day[k]) / float(WorldData.DAYS_PER_YEAR)
	return mod_value[k] * pow(0.5, years / half_life)


func _index_mod(k: int) -> void:
	var pair := key(mod_a[k], mod_b[k])
	if _pair_mods.has(pair):
		_pair_mods[pair].append(k)
	else:
		_pair_mods[pair] = PackedInt32Array([k])


func _unindex_mod(k: int, pair: int) -> void:
	var mods: PackedInt32Array = _pair_mods.get(pair, PackedInt32Array())
	var at := mods.find(k)
	if at >= 0:
		mods.remove_at(at)
		_pair_mods[pair] = mods


func _add_acquaintance(town: int, other: int) -> void:
	if _acquainted.has(town):
		_acquainted[town].append(other)
	else:
		_acquainted[town] = PackedInt32Array([other])
