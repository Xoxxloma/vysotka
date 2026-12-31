## The number key of a place on the drum's screens (rules §8яяг): the places for the chamber's passives are counted from 1
## in Drum.slots()' order, the run's own chamber among none of them.
## No class_name on purpose (as stub_enemy.gd): `const PLACE_KEYS := preload("res://tests/stubs/place_keys.gd")`.
extends RefCounted


## The key of `place` of `drum`; KEY_0 (no place's) for one that is none of them.
static func of(drum: Drum, place: int) -> Key:
	return (KEY_0 + places(drum).find(place) + 1) as Key


## The places of `drum`, in order.
static func places(drum: Drum) -> Array[int]:
	var out: Array[int] = []
	for slot in drum.slots():
		out.append(slot.place)
	return out
