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


## A shuffled copy of `items` by `rng` (of the same type); `items` stays as it was.
static func copied(items: Array, rng: RandomNumberGenerator) -> Array:
	var out := items.duplicate()
	in_place(out, rng)
	return out
