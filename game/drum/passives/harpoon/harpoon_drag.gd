## «Гарпун»'s cable sweeps the floor (rules §8яяг): what comes along it -
## the bitten one, the hook alone when the bite killed it, the hero drawn to one no pull moves - knocks everyone within
## `harpoon_drag/reach` m of its way aside for `harpoon_drag/damage`, once a shot; the hero slams into what he is drawn
## to for `harpoon_drag/slam`.
extends PassiveEffect

const HARPOON := preload("res://drum/effects/harpoon.gd")
const CABLES := preload("res://drum/passives/harpoon/cable_sweep.gd")
const SWEEP := preload("res://drum/sweep.gd")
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

var _cables: CABLES


func _init() -> void:
	tuning = TUNING


func listen() -> void:
	_cables = CABLES.new(port, _knock)


func room_started() -> void:
	_cables.clear()


func shot_told(shot: Shot, word: StringName, at: Vector3, enemy: Actor) -> void:
	match word:
		HARPOON.HOOKED:
			_cables.begin(shot, at, enemy)
		HARPOON.MET:
			_slam(shot, enemy)
		HARPOON.PULLED:
			_cables.over(shot, at, enemy, tune(&"harpoon_drag/reach"))


func advance(delta: float) -> void:
	_cables.advance(delta, tune(&"harpoon_drag/reach"))


func _knock(enemy: Actor, aside: Vector3, shot: Shot) -> void:
	strike(enemy, tune(&"harpoon_drag/damage"), aside, tune(&"harpoon_drag/push"), shot)


func _slam(shot: Shot, enemy: Actor) -> void:
	SWEEP.sparks(port.room(), enemy.global_position)
	strike(enemy, tune(&"harpoon_drag/slam"), (Shot.flat(enemy.global_position) - Shot.flat(port.hero.global_position)).normalized(), 0.0, shot)

