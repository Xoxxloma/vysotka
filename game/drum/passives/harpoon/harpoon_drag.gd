## «Гарпун» goes through the first ones and bites the farthest on his line (rules §8яяг): what comes along the cable -
## the bitten one, the hook alone when the bite killed it, the hero drawn to one no pull moves - knocks everyone within
## `harpoon_drag/reach` m of its way aside for `harpoon_drag/damage`, once a shot; the hero slams into what he is drawn
## to for `harpoon_drag/slam`.
extends PassiveEffect

const HARPOON := preload("res://drum/effects/harpoon.gd")
const HOOK_LOOK := preload("res://drum/harpoon_look.gd")
const REACH_FX := preload("res://drum/reach_fx.gd")
const TUNING: Dictionary[StringName, float] = {
	&"harpoon_drag/damage": 24.0,
	&"harpoon_drag/damage_l2": 32.0,
	&"harpoon_drag/damage_l3": 40.0,
	&"harpoon_drag/reach": 0.8,
	&"harpoon_drag/push": 12.0,
	&"harpoon_drag/slam": 18.0,
	&"harpoon_drag/slam_l2": 24.0,
	&"harpoon_drag/slam_l3": 30.0,
}
## A drag that never ends (a body stuck on its way) is dropped after this, s.
const LONGEST := 2.5
const SPARKS := 14
const SPARK_SPEED := 4.5
const SPARK_LIFE := 0.4


## What comes along one cable.
class Drag:
	extends RefCounted

	var shot: Shot
	## The bitten one, perhaps freed since; the hero comes along instead of one no pull moves.
	var bitten: Variant
	var hero_comes: bool = false
	var at: Vector3
	var left: float = LONGEST
	## Whom the shot's drags have knocked aside and whom they hold (instance ids).
	var touched: Dictionary[int, bool] = {}


var _drags: Array[Drag] = []


func _init() -> void:
	tuning = TUNING


func room_started() -> void:
	_drags.clear()


func shape(shot: Shot) -> void:
	shot.shape(HARPOON.FARTHEST)


func shot_told(shot: Shot, word: StringName, at: Vector3, enemy: Actor) -> void:
	match word:
		HARPOON.HOOKED:
			_begin(shot, at, enemy)
		HARPOON.MET:
			_slam(shot, enemy)
		HARPOON.PULLED:
			for index: int in range(_drags.size() - 1, -1, -1):
				if _drags[index].shot == shot and is_same(_drags[index].bitten, enemy):
					_come(_drags[index], at)
					_drags.remove_at(index)


func advance(delta: float) -> void:
	for index: int in range(_drags.size() - 1, -1, -1):
		var drag := _drags[index]
		drag.left -= delta
		var over := drag.left <= 0.0
		if drag.hero_comes:
			over = over or not port.hero.is_launching()
			_come(drag, Shot.flat(port.hero.global_position))
		elif is_instance_valid(drag.bitten) and not (drag.bitten as Actor).health.is_dead():
			_come(drag, Shot.flat((drag.bitten as Actor).global_position))
		else:
			var home := Shot.flat(port.hero.global_position)
			_come(drag, drag.at.move_toward(home, HOOK_LOOK.BACK_SPEED * delta))
			over = over or drag.at.is_equal_approx(home)
		if over:
			_drags.remove_at(index)


func _begin(shot: Shot, at: Vector3, enemy: Actor) -> void:
	var drag := Drag.new()
	drag.shot = shot
	drag.bitten = enemy
	drag.hero_comes = enemy.has_trait(Traits.NO_PULL) and not enemy.health.is_dead()
	drag.at = Shot.flat(port.hero.global_position) if drag.hero_comes else at
	for other in _drags:
		if other.shot == shot:
			drag.touched = other.touched
	drag.touched[enemy.get_instance_id()] = true
	_drags.append(drag)


## What `drag` brings is at `to` now: those by its way since the last step fly aside.
func _come(drag: Drag, to: Vector3) -> void:
	var from := drag.at
	drag.at = to
	var way := (to - from).normalized()
	if way == Vector3.ZERO:
		return
	for enemy in port.targets():
		if drag.touched.has(enemy.get_instance_id()):
			continue
		var here := Shot.flat(enemy.global_position)
		var near := Geometry3D.get_closest_point_to_segment(here, from, to)
		if here.distance_to(near) - Shot.body_of(enemy) > drag.shot.lengthened(tune(&"harpoon_drag/reach")):
			continue
		drag.touched[enemy.get_instance_id()] = true
		var aside := Vector3(-way.z, 0.0, way.x)
		if aside.dot(here - near) < 0.0 or (here.distance_to(near) < Shot.POINT_BLANK and enemy.appearance % 2 == 0):
			aside = -aside
		REACH_FX.burst(_holder(), enemy.global_position + Vector3.UP, SPARKS, SPARK_SPEED, SPARK_LIFE)
		strike(enemy, tune(&"harpoon_drag/damage"), aside, tune(&"harpoon_drag/push"), drag.shot)


func _slam(shot: Shot, enemy: Actor) -> void:
	REACH_FX.burst(_holder(), Vector3(enemy.global_position.x, 1.0, enemy.global_position.z), SPARKS, SPARK_SPEED, SPARK_LIFE)
	strike(enemy, tune(&"harpoon_drag/slam"), (Shot.flat(enemy.global_position) - Shot.flat(port.hero.global_position)).normalized(), 0.0, shot)


func _holder() -> Node3D:
	var holder := Node3D.new()
	port.room().add_child(holder)
	holder.create_tween().tween_callback(holder.queue_free).set_delay(SPARK_LIFE + 0.1)
	return holder
