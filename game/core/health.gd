## Hit points of one actor. The only place where hp changes.
class_name Health
extends Node

signal changed(hp: float, max_hp: float)
signal damaged(hit: HitInfo)
signal died(hit: HitInfo)

@export var max_hp: float = 10.0

var hp: float = 0.0
## While true every hit is ignored (dash i-frames, spawn protection).
var invulnerable: bool = false

var _dead: bool = false


func _ready() -> void:
	reset()


func is_dead() -> bool:
	return _dead


## Restores full hp and clears the dead flag.
func reset() -> void:
	_dead = false
	hp = max_hp
	changed.emit(hp, max_hp)


## Returns true when the hit dealt damage. Emits `died` exactly once.
func apply_hit(hit: HitInfo) -> bool:
	if _dead or invulnerable or hit.amount <= 0.0:
		return false
	hp = maxf(hp - hit.amount, 0.0)
	changed.emit(hp, max_hp)
	damaged.emit(hit)
	if hp <= 0.0:
		_dead = true
		died.emit(hit)
	return true


func heal(amount: float) -> void:
	if _dead or amount <= 0.0:
		return
	hp = minf(hp + amount, max_hp)
	changed.emit(hp, max_hp)
