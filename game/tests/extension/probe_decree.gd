## The stand-in decree of the extension probe «a new decree» (test_extension_decree.gd): its place in the decrees'
## order and the room types it never takes said here, in its own file; its hooks only note that the director called
## them, in order. No class_name: a level is given it by its path (TierDef.give_decree).
extends Decree

## §8ям.4: past every decree of the game, however many they are.
const ORDER := 999
## §8ян.6: never on a horde, as «Русская рулетка».
const NOT_ON: Array[StringName] = [Tiers.HORDE]

## The hooks in the order the director called them (tick once).
var calls: Array[StringName] = []


func templates(_path: StringName, _tier: int) -> Array[StringName]:
	calls.append(&"templates")
	return []


func compose(rows: Array, _tier: int) -> Array:
	calls.append(&"compose")
	return rows


func shape(_layout: RoomLayout) -> void:
	calls.append(&"shape")


func begin() -> void:
	calls.append(&"begin")
	count("begun")


func tick(_delta: float) -> void:
	if not calls.has(&"tick"):
		calls.append(&"tick")


func cleared() -> void:
	calls.append(&"cleared")


func end() -> void:
	calls.append(&"end")
	super()
