class_name Annals
extends RefCounted
## The annals of a world (docs/humans-plan.md, Phase 9): its great events, kept in full,
## where the chronicle keeps only its newest entries. They tell of realms begun, risen
## against and fallen; kingdoms proclaimed; the rulers of realms; capitals taken; great
## plagues and famines; the eras; faiths begun and forsaken; peoples dying out; and gold and
## silver found (Phase 9b). Each is
## told in the chronicle too (tell), and marked against its realm (History) in the History
## panel. Saves store the kinds as Chronicle.Kind numbers.

var days := PackedInt32Array()
var kinds := PackedByteArray()
var texts := PackedStringArray()
## The realm each entry is about (a History number), or -1.
var realms := PackedInt32Array()


func add(day: int, kind: Chronicle.Kind, text: String, realm := -1) -> void:
	days.append(day)
	kinds.append(kind)
	texts.append(text)
	realms.append(realm)


func size() -> int:
	return days.size()


## Tells of a great event, in the chronicle (about town `t`, or -1) and in the annals (about
## `realm`, or by default the realm `t` belongs to).
static func tell(world: WorldData, day: int, kind: Chronicle.Kind, text: String, t := -1, realm := -2) -> void:
	world.chronicle.add(day, kind, text, t)
	world.annals.add(day, kind, text, History.realm_of(world, t) if realm == -2 else realm)
