## §8л.5: a modal window holds the input while it is up and on the frame it shut and the next - the key that shut
## it is no key of what is under it (the shelter's talk reads its keys by polling). The window owns one (a child)
## and tells it when it shut; what is under it asks holds(tree). The frames counted are the physics ones (the
## talk's polling ticks there) or the drawn ones. No class_name: preload("res://core/modal_hold.gd").
extends Node

const SELF := preload("res://core/modal_hold.gd")
const GROUP := &"modal_hold"

## True while the window is up (its `is_visible`).
var _shown: Callable
var _physics: bool = true
var _shut_at: int = -100


func _init(shown: Callable, physics_frames: bool = true) -> void:
	_shown = shown
	_physics = physics_frames
	name = "ModalHold"
	add_to_group(GROUP)


## The window shut now.
func shut() -> void:
	_shut_at = _frame()


## True while the window is up, or it shut on this frame or the one before.
func holding() -> bool:
	var up: bool = _shown.call()
	return up or _frame() - _shut_at <= 1


## True when the window shut on this very frame (by its own count) - the key that shut it opens nothing new
## (§8ш.8: the resident's talk); holding() keeps the next frame too.
func shut_now() -> bool:
	return _frame() == _shut_at


## True while a modal window in `tree` holds the input.
static func holds(tree: SceneTree) -> bool:
	for node in tree.get_nodes_in_group(GROUP):
		var hold := node as SELF
		if hold != null and hold.holding():
			return true
	return false


## True when a modal window in `tree` shut on this very frame.
static func shut_now_in(tree: SceneTree) -> bool:
	for node in tree.get_nodes_in_group(GROUP):
		var hold := node as SELF
		if hold != null and hold.shut_now():
			return true
	return false


func _frame() -> int:
	return Engine.get_physics_frames() if _physics else Engine.get_process_frames()
