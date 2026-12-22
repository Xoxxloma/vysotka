## A hero for tests of what asks him (enemies, hazards, the drum, the interface): the Hero contract answered
## from fields a test sets, and the calls it gets kept for the test to read. A Health child and
## `control_enabled`, as the player has.
## No class_name on purpose (as stub_enemy.gd): `const HeroStub := preload("res://tests/stubs/hero_stub.gd")`,
## and a test's own stand-in extends it by that path.
extends Hero

var control_enabled: bool = true
var health: Health
var dashing: bool = false
var gamepad: bool = false
var aim_direction: Vector3 = Vector3.FORWARD
var aim_point: Vector3 = Vector3.ZERO
var stunned: bool = false
var dash_charges: int = 0
var max_dash_charges: int = 0
var recharge_share: float = 0.0
var casing: int = 0
var launching: bool = false
var armor_now: float = 0.0
var armor_most: float = 0.0
var since_dash_end: float = INF
var seated: bool = false
var dash_invulnerable: bool = false
var screen: bool = false
## What he was told: the seconds of each stun(), each impulse, each launch() and lunge() as
## [direction, distance, duration], each place teleport() put him.
var stuns: Array[float] = []
var knockbacks: Array[Vector3] = []
var launches: Array[Array] = []
var lunges: Array[Array] = []
var teleports: Array[Vector3] = []


func _init(max_hp: float = 100.0) -> void:
	health = Health.new()
	health.name = "Health"
	health.max_hp = max_hp
	add_child(health)


func teleport(to: Vector3) -> void:
	teleports.append(to)
	super(to)


func is_dashing() -> bool:
	return dashing


func is_gamepad_mode() -> bool:
	return gamepad


func get_aim_direction() -> Vector3:
	return aim_direction


func get_aim_point() -> Vector3:
	return aim_point


func set_screen(ready_now: bool) -> void:
	screen = ready_now


func stun(seconds: float) -> void:
	stuns.append(seconds)
	stunned = true


func is_stunned() -> bool:
	return stunned


func get_dash_charges() -> int:
	return dash_charges


func get_max_dash_charges() -> int:
	return max_dash_charges


func give_dash_charges(count: int) -> int:
	var back := clampi(count, 0, maxi(max_dash_charges - dash_charges, 0))
	dash_charges += back
	return back


func dash_recharge_share() -> float:
	return recharge_share


func get_casing() -> int:
	return casing


func set_casing(charges: int) -> void:
	casing = charges


func launch(direction: Vector3, distance: float, duration: float, _over_pits: bool = false) -> void:
	launches.append([direction, distance, duration])


func is_launching() -> bool:
	return launching


func lunge(direction: Vector3, distance: float, duration: float) -> void:
	lunges.append([direction, distance, duration])


func armor() -> float:
	return armor_now


func max_armor() -> float:
	return armor_most


func refill_armor() -> void:
	armor_now = armor_most


func apply_knockback(impulse: Vector3) -> void:
	knockbacks.append(impulse)


func time_since_dash_end() -> float:
	return since_dash_end


func sit(_seat: Vector3, _facing: Vector3 = Vector3.BACK) -> void:
	seated = true


func is_seated() -> bool:
	return seated


func is_dash_invulnerable() -> bool:
	return dash_invulnerable


func has_control() -> bool:
	return control_enabled and not stunned
