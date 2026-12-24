## How a tier's decrees are laid over its rooms (rules §8ям.1): the order they are drawn in, a room's neighbours, a
## layout's score - and the ones a full alarm adds (§8яю.2). It works on a plan's rooms (TierPlan.rooms) and knows no
## plan. No class_name: preload("res://run/decree_layout.gd").
extends RefCounted

const SHUFFLE := preload("res://core/shuffle.gd")
## A room's mark: a full alarm added its decree, over the tier's own number.
const ADDED := "decree_added"


static func decree_at(room: Dictionary) -> StringName:
	var id: StringName = room.get("decree", &"")
	return id


static func is_added(room: Dictionary) -> bool:
	var added: bool = room.get(ADDED, false)
	return added and decree_at(room) != &""


## A room next to `index` holds one of the tier's own decrees.
static func beside(rooms: Array[Dictionary], index: int) -> bool:
	return is_own(rooms, index - 1) or is_own(rooms, index + 1)


## Room `index` holds one of the tier's own decrees (an added one keeps no distance).
static func is_own(rooms: Array[Dictionary], index: int) -> bool:
	return index >= 0 and index < rooms.size() and decree_at(rooms[index]) != &"" and not is_added(rooms[index])


## How many of the rooms `indexes` hold a decree.
static func count_on(rooms: Array[Dictionary], indexes: Array[int]) -> int:
	return indexes.filter(func(index: int) -> bool: return decree_at(rooms[index]) != &"").size()


## A layout's score after a fork (higher better): more decrees laid, then fewer of them `bound`, then fewer `late`.
static func score(laid: int, bound: int, late: int) -> int:
	return laid * 10000 - bound * 100 - late


## `ids` in the order the plan takes them (by `rng`), without the ones the run had on the tiers before (`had`) -
## fewer than `need` left, those after them: the tier's set is out.
static func draw_order(ids: Array[StringName], had: Array[StringName], need: int, rng: RandomNumberGenerator) -> Array[StringName]:
	SHUFFLE.in_place(ids, rng)
	var fresh := ids.filter(func(id: StringName) -> bool: return not had.has(id))
	return fresh if fresh.size() >= need else fresh + ids.filter(func(id: StringName) -> bool: return had.has(id))


## Lays up to `need` of `ids` (each by Decree.take_fitting, `ids` losing it) on the rooms `places` in their
## order: a room with a decree skipped, none beside another where the tier keeps them apart. How many it laid.
static func lay_in_order(rooms: Array[Dictionary], tier: int, places: Array, ids: Array[StringName], need: int) -> int:
	var put := 0
	for index: int in places:
		if put >= need or ids.is_empty():
			break
		if decree_at(rooms[index]) != &"" or (Decree.apart(tier) and beside(rooms, index)):
			continue
		var type: StringName = rooms[index]["type"]
		var id := Decree.take_fitting(ids, type)
		rooms[index]["decree"] = id
		put += 1 if id != &"" else 0
	return put


## §8ям.1 (Q-51): `need` of `ids` laid on the empty rooms `places` as many as fit - their order as it is when it
## lays as many as any; else the first order with each place in turn put first that lays the most (two where
## two fit apart: the order's first pick may stand between the only two). How many it laid; `ids` loses them.
static func lay_most(rooms: Array[Dictionary], tier: int, places: Array, ids: Array[StringName], need: int) -> int:
	var best_order := places
	var best := -1
	for first in places.size():
		var order: Array = [places[first]]
		order.append_array(places.filter(func(index: int) -> bool: return index != places[first]))
		var trial := ids.duplicate()
		var put := lay_in_order(rooms, tier, order, trial, need)
		for index: int in order:
			rooms[index]["decree"] = &""
		if put > best:
			best = put
			best_order = order
		if best >= need:
			break
	return lay_in_order(rooms, tier, best_order, ids, need)


# --- a full alarm's (§8яю.2) ----------------------------------------------------------------------------------------

## The added ones from room `from` (from 0) on taken off.
static func take_added(rooms: Array[Dictionary], from: int) -> void:
	for index in range(maxi(from, 0), rooms.size()):
		if is_added(rooms[index]):
			rooms[index]["decree"] = &""
		rooms[index].erase(ADDED)


## Up to `need` decrees more on the rooms `places` (elite rooms among them, in the order to try): one that may stand
## with an elite (Decree.fits_room), none of the path's; the run's before (`had`) only when no other is left.
static func add(rooms: Array[Dictionary], places: Array, tier: int, had: Array[StringName], need: int, rng: RandomNumberGenerator) -> void:
	for _n in need:
		var laid := rooms.map(decree_at)
		var ids := Decree.open_on(tier).filter(func(id: StringName) -> bool:
			return not laid.has(id) and Decree.fits_room(id, Tiers.ELITE, true))
		SHUFFLE.in_place(ids, rng)
		var fresh := ids.filter(func(id: StringName) -> bool: return not had.has(id))
		if not _add_one(rooms, places, tier, fresh) and not _add_one(rooms, places, tier, ids):
			return


## One of `ids` in the best of `places`: an elite room - beside no decree where the tier keeps them apart, else any -,
## without one an ordinary fighting room by the tier's own rule. False when none takes any.
static func _add_one(rooms: Array[Dictionary], places: Array, tier: int, ids: Array[StringName]) -> bool:
	var free := places.filter(func(index: int) -> bool: return decree_at(rooms[index]) == &"")
	var apart := func(index: int) -> bool: return not (Decree.apart(tier) and beside(rooms, index))
	var elites := free.filter(func(index: int) -> bool: return rooms[index]["type"] == Tiers.ELITE)
	var plain := free.filter(func(index: int) -> bool: return rooms[index]["type"] != Tiers.ELITE)
	for index: int in elites.filter(apart) + elites + plain.filter(apart):
		var type: StringName = rooms[index]["type"]
		for id in ids:
			if Decree.fits_room(id, type, true):
				rooms[index]["decree"] = id
				rooms[index][ADDED] = true
				return true
	return false
