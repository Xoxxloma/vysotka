## The one shuffle of the game's draws (Fisher-Yates from the end, `rng.randi_range(0, i)` per place): a room's
## spots, the cards' order, a plan's decrees. A run replays by its seed only while the rng's calls keep their
## order, so every draw shuffles here. Typed arrays keep their type. No class_name: preload("res://core/shuffle.gd").
extends RefCounted


## `items` shuffled in place by `rng`.
static func in_place(items: Array, rng: RandomNumberGenerator) -> void:
	for i in range(items.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var keep: Variant = items[i]
		items[i] = items[j]
		items[j] = keep


## A bag of ids to be sent one after another: each id of `counts` that many times, drawn by `rng`, no id twice
## running while another is left (nor `gone`, the last one sent, first); one left more than half the bag comes next.
static func bag(counts: Dictionary[StringName, int], gone: StringName, rng: RandomNumberGenerator) -> Array[StringName]:
	var left := counts.duplicate()
	var total := 0
	for id: StringName in left:
		total += left[id]
	var out: Array[StringName] = []
	var last := gone
	while total > 0:
		last = _next_of(left, last, total, rng)
		out.append(last)
		left[last] -= 1
		total -= 1
	return out


static func _next_of(left: Dictionary[StringName, int], gone: StringName, total: int, rng: RandomNumberGenerator) -> StringName:
	var most: StringName = &""
	for id: StringName in left:
		if most == &"" or left[id] > left[most]:
			most = id
	if left[most] * 2 > total and most != gone:
		return most
	var weight := 0
	for id: StringName in left:
		weight += left[id] if id != gone else 0
	if weight <= 0:
		return gone
	var roll := rng.randi_range(1, weight)
	for id: StringName in left:
		if id == gone:
			continue
		roll -= left[id]
		if roll <= 0:
			return id
	return most


## A shuffled copy of `items` by `rng` (of the same type); `items` stays as it was.
static func copied(items: Array, rng: RandomNumberGenerator) -> Array:
	var out := items.duplicate()
	in_place(out, rng)
	return out
