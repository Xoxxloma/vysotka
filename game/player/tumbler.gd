## «Неваляшка» (§8яс.11, card run/cards/heavy.gd): standing still `player/tumbler_still` s with
## `player/tumbler` on, the hero is unpushable (Actor.unpushable; BREAK_TAGS still break his windup), takes
## `player/tumbler_taken` of damage and slows enemies round him. Its knobs are its own; the card lays them by its
## level (as «Торсион»'s on Strike). Under Player as «Tumbler»; no class_name.
extends Node

const TUNING: Dictionary[StringName, float] = {
	## 1: the card is taken (heavy.gd's apply), 0: none of this.
	&"player/tumbler": 0.0,
	## He stands once still this long, s.
	&"player/tumbler_still": 0.5,
	## The damage he takes while he stands times this (1: as ever).
	&"player/tumbler_taken": 1.0,
	## The enemies within this of him, m (beyond their bodies), slowed this share of their pace (0: none).
	&"player/tumbler_radius": 3.0,
	&"player/tumbler_slow": 0.0,
}
## The modifiers of his stand are this source's.
const SOURCE := &"tumbler"
## A walk asked for under this (the stick's dead zone) is no walk.
const STILL_INPUT := 0.1
## The slow round him laid this often, s, for this long: it wears off soon after he moves.
const SLOW_TICK := 0.1
const SLOW_HOLD := 0.25

## Seconds he has asked for no walk and no dash.
var still_for: float = 0.0
var _standing: bool = false
var _slow_wait: float = 0.0
## The enemies, walked each slow tick (engineering §11.2); made at the first round, of its hero's tree.
var _enemies: GroupList


func _ready() -> void:
	for key: StringName in TUNING:
		tuned(key)


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


func _exit_tree() -> void:
	_stand(false)


## True while he stands (the card on, still long enough).
func is_standing() -> bool:
	return _standing


func _physics_process(delta: float) -> void:
	var player := get_parent() as Player
	if player == null:
		return
	var on := tuned(&"player/tumbler") >= 0.5
	var moving := player.is_dashing() or player.get_move_input().length() >= STILL_INPUT
	still_for = 0.0 if moving or not on else still_for + delta
	_stand(on and not player.health.is_dead() and still_for >= tuned(&"player/tumbler_still"))
	_slow_wait -= delta
	if _standing and _slow_wait <= 0.0:
		_slow_wait = SLOW_TICK
		slow_round(player)


## The enemies within `player/tumbler_radius` of `player` (beyond their bodies) slowed for SLOW_HOLD:
## walk, windup and blow (Enemy.slow: none on a boss or an elite).
func slow_round(player: Node3D) -> void:
	var share := clampf(tuned(&"player/tumbler_slow"), 0.0, 1.0)
	var radius := tuned(&"player/tumbler_radius")
	if share <= 0.0 or not player.is_inside_tree():
		return
	if _enemies == null:
		_enemies = GroupList.new(player.get_tree(), Groups.ENEMIES)
	for node in _enemies.nodes():
		var enemy := node as Actor
		if enemy == null or enemy.health == null or enemy.health.is_dead():
			continue
		if Flat.distance(enemy.global_position, player.global_position) <= radius + enemy.body_radius:
			enemy.slow(SLOW_HOLD, 1.0 - share)


func _stand(now: bool) -> void:
	if now == _standing:
		return
	_standing = now
	var player := get_parent() as Actor
	if now:
		Tuning.add_modifier(SOURCE, &"player/damage_taken_scale", Tuning.Op.MUL, tuned(&"player/tumbler_taken"))
		if player != null:
			player.unpushable = true
	else:
		Tuning.remove_modifiers(SOURCE)
		if player != null:
			player.unpushable = false
