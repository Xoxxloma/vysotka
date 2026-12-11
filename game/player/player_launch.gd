## The hero carried by a module (rules §8б, §8яб; task 46 T4 - out of player.gd): the ram's
## launch along a way (over the pits' rails when it flies over them) and the lunge to a
## target, each its own step a frame and its end. Player holds it (_launch); _launching
## and _lunge_left stay his own (his fall's check and the tests read them). No class_name:
## preload("res://player/player_launch.gd").
extends RefCounted

var p: Player


func _init(host: Player) -> void:
	p = host


## A flight of `distance` metres in `duration` seconds along `direction` that the
## player does not steer and nothing hurts. The body passes through enemies and
## stops at `world` and at the `rail` of the shaft; after it the player stands.
## `over_pits` (the ram, task 41: a dash along the aim, §2.13's [РЕШЕНИЕ]): it
## passes the rail as a dash - ended over a pit he falls, past it he was carried.
func launch(direction: Vector3, distance: float, duration: float, over_pits: bool = false) -> void:
	var along := Player._flat(direction)
	if p.health.is_dead() or along.length() < 0.001 or distance <= 0.0 or duration <= 0.0:
		return
	p._finish_dash_state()
	p._dash_invuln_ending = false
	p._dash_invulnerable = false
	p._dash_pressed_at = -INF
	p._launching = true
	p._launch_direction = along.normalized()
	p._launch_speed = distance / duration
	p._launch_left = duration
	p._launch_invulnerable = true
	p._launch_invuln_ending = false
	p.collision_layer = 0
	p.collision_mask = Layers.WORLD | Layers.EDGE | (0 if over_pits else Layers.RAIL)
	p._refresh_invulnerability()


func is_launching() -> bool:
	return p._launching


## A short push of `distance` metres in `duration` seconds along `direction`
## that the player does not steer: the lunge of a strike. Unlike launch() the
## body keeps its layers (an enemy or a wall stops it) and nothing makes the
## player invulnerable. It is his own step: the edge of a pit holds it (§2.13).
func lunge(direction: Vector3, distance: float, duration: float) -> void:
	var along := Player._flat(direction)
	if p.health.is_dead() or along.length() < 0.001 or distance <= 0.0 or duration <= 0.0 or p._launching:
		return
	p._lunge_velocity = along.normalized() * distance / duration
	p._lunge_left = duration


func is_lunging() -> bool:
	return p._lunge_left > 0.0


func _launch_step(delta: float) -> void:
	# The last tick is shortened, so the flight covers its distance at any physics rate.
	var step := minf(p._launch_left, delta)
	p.velocity = p._launch_direction * p._launch_speed * (step / delta)
	p.move_and_slide()
	p._launch_left = maxf(p._launch_left - step, 0.0)
	if p._launch_left <= 0.00001:
		_finish_launch_state()
		p._launch_invuln_ending = p._launch_invulnerable


func _lunge_step(delta: float) -> void:
	# The last tick is shortened, so the lunge covers its distance at any physics rate.
	var step := minf(p._lunge_left, delta)
	p.velocity = p._lunge_velocity * (step / delta)
	p.move_and_slide()
	p._lunge_left = maxf(p._lunge_left - step, 0.0)
	if p._lunge_left <= 0.00001:
		p._lunge_left = 0.0
		p.velocity = Vector3.ZERO


func _finish_launch_state() -> void:
	if not p._launching:
		return
	p._launching = false
	p._launch_left = 0.0
	p.collision_layer = p._body_layer
	p.collision_mask = p._body_mask
	p.velocity = Vector3.ZERO
