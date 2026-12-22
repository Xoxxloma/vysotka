## The shelter screen's small drawn marks (PerkShopScreen, §8л.5, §8ч.3): a row's steps and its padlock, an unread
## one's dot, a task's mark. Our ochre and the grey of what is shut, no signal colour.
extends RefCounted

const PIP_RADIUS := 6.0
const PIP_STEP := 19.0


## The steps of a purchase: a filled ochre circle a step bought, a ring a step left.
class Pips extends Control:
	var bought: int = 0
	var steps: int = 0
	var locked: bool = false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var y := size.y * 0.5
		var ring := Color(PerkShopScreen.COLOR_LOCKED, 0.8)
		for step: int in steps:
			var centre := Vector2(PIP_RADIUS + 1.0 + step * PIP_STEP, y)
			if step < bought and not locked:
				draw_circle(centre, PIP_RADIUS, PerkShopScreen.COLOR_OURS)
			else:
				draw_arc(centre, PIP_RADIUS - 0.75, 0.0, TAU, 20, ring, 1.5, true)


## §8ч.3: an unread one's mark - a small dot in our ochre.
class Dot extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_circle(size * 0.5, PerkShopScreen.DOT_RADIUS, PerkShopScreen.COLOR_OURS, true, -1.0, true)


## A padlock: its body and its shackle, in the grey of what is shut.
class Lock extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var body := Rect2(Vector2(1.0, size.y * 0.45), Vector2(size.x - 2.0, size.y * 0.55))
		draw_rect(body, PerkShopScreen.COLOR_LOCKED)
		draw_arc(Vector2(size.x * 0.5, size.y * 0.45), size.x * 0.32, PI, TAU, 14, PerkShopScreen.COLOR_LOCKED, 2.0, true)


## A task's mark: a tick for one done, an ochre ring for one under way, a grey
## ring for one waiting its turn.
class Mark extends Control:
	var state: StringName = &""

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var centre := Vector2(size.x * 0.5, 14.0)
		match state:
			PerkShopScreen.TASK_DONE:
				draw_polyline(PackedVector2Array([centre + Vector2(-6.0, 0.0), centre + Vector2(-1.5, 5.0), centre + Vector2(7.0, -6.0)]), PerkShopScreen.COLOR_DONE, 2.5, true)
			PerkShopScreen.TASK_QUEUED:
				draw_arc(centre, 6.0, 0.0, TAU, 20, PerkShopScreen.COLOR_LOCKED, 1.5, true)
			_:
				draw_arc(centre, 6.0, 0.0, TAU, 20, PerkShopScreen.COLOR_OURS, 2.0, true)
