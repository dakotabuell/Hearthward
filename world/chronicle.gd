class_name Chronicle
extends RefCounted
## The history of a world, as the chronicle panel tells it: bands making camp, splitting
## and dying out, peoples meeting, famines, kin sharing food, discoveries, first buildings,
## bands settling down, raids, wars, peace, alliances, vassals and rebellions, towns taken
## in, first trades, first tools, first gardens and plots, villages, the first animals a
## town keeps, faiths begun, taken up and broken away from, chiefs and their successions,
## first festivals, droughts, floods and hard winters, sicknesses, kingdoms, armies on the
## march, their battles and sieges, and the towns they take, wars for the throne, gold and
## silver found, peoples' ways changing, and their tongues (Names). Only
## the newest MOST entries are kept. Saves store the kinds as numbers: only ever add new
## ones at the end.

enum Kind {
	FOUNDED, SPLIT, MOVED, CONTACT, FAMINE, JOINED, DIED_OUT, SHARED, LEARNED, BUILT, SETTLED,
	RAID, WAR, PEACE, ALLIANCE, VASSAL, REBELLION, ABSORBED, TRADE, MADE, FARMED, VILLAGE, TAMED,
	FAITH, LEADER, FESTIVAL, WEATHER, SICKNESS, KINGDOM, ARMY, BATTLE, SIEGE, CONQUEST, UNREST, RIOT, ERA, FIRE,
	THRONE, RICHES, WAYS, TONGUE,
}
const MOST := 1000

var days := PackedInt32Array()
var kinds := PackedByteArray()
var texts := PackedStringArray()
## The town each entry is about, or -1.
var towns := PackedInt32Array()
## How many entries have been added since the world was made or loaded, counting those
## dropped since (not saved): for following the chronicle as it's written.
var added := 0


func add(day: int, kind: Kind, text: String, town := -1) -> void:
	added += 1
	days.append(day)
	kinds.append(kind)
	texts.append(text)
	towns.append(town)
	if days.size() > MOST + 100:
		var drop := days.size() - MOST
		days = days.slice(drop)
		kinds = kinds.slice(drop)
		texts = texts.slice(drop)
		towns = towns.slice(drop)


func size() -> int:
	return days.size()


## "Year 3, mid-summer", for an entry's day.
@warning_ignore("integer_division")
static func when(day: int) -> String:
	return "Year %d, %s" % [day / WorldData.DAYS_PER_YEAR + 1,
			WorldData.time_of_year((day / WorldData.DAYS_PER_MONTH) % WorldData.MONTHS_PER_YEAR)]
