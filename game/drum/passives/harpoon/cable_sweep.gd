## What «Гарпун»'s cables bring sweeps the floor (rules §8яяг.19): the hooked one, the hook alone when he is dead, the hero
## drawn to one no pull moves. Whoever stands within a reach of its way is knocked aside, each once a shot. A part of the
## passive that strikes by it. No class_name: preload("res://drum/passives/harpoon/cable_sweep.gd").
extends RefCounted

const HOOK_LOOK := preload("res://drum/harpoon_look.gd")
const SWEEP := preload("res://drum/sweep.gd")
## One that never ends (a body stuck on its way) is dropped after this, s.
const LONGEST := 2.5
## One knocked aside: a body against a body.
const KNOCK_SOUND := &"bodies_collide"


## What comes along one cable.
class Load:
	extends RefCounted

	var shot: Shot
	## The hooked one, perhaps freed since; the hero comes along instead of one no pull moves.
	var body: Variant
	var hero_comes: bool = false
	var at: Vector3
	var left: float = LONGEST
	## One for all the shot's cables: whom they have knocked aside, whom they hold.
	var sweep: SWEEP


var _loads: Array[Load] = []
var _port: PassivePort
## func(enemy: Actor, aside: Vector3, shot: Shot) for each one knocked.
var _knock: Callable


func _init(port: PassivePort, knock: Callable) -> void:
	_port = port
	_knock = knock


func clear() -> void:
	_loads.clear()


## The cable of `shot` begins to bring `enemy` from `at`.
func begin(shot: Shot, at: Vector3, enemy: Actor) -> void:
	var cargo := Load.new()
	cargo.shot = shot
	cargo.body = enemy
	cargo.hero_comes = enemy.has_trait(Traits.NO_PULL) and not enemy.health.is_dead()
	cargo.at = Shot.flat(_port.hero.global_position) if cargo.hero_comes else at
	for other in _loads:
		if other.shot == shot:
			cargo.sweep = other.sweep
	if cargo.sweep == null:
		cargo.sweep = SWEEP.new()
	cargo.sweep.spare(enemy)
	_loads.append(cargo)


## `enemy` of `shot` is brought, at `at`.
func over(shot: Shot, at: Vector3, enemy: Actor, reach: float) -> void:
	for index: int in range(_loads.size() - 1, -1, -1):
		if _loads[index].shot == shot and is_same(_loads[index].body, enemy):
			_come(_loads[index], at, reach)
			_loads.remove_at(index)


func advance(delta: float, reach: float) -> void:
	var home := Shot.flat(_port.hero.global_position)
	for index: int in range(_loads.size() - 1, -1, -1):
		var cargo := _loads[index]
		cargo.left -= delta
		var ended := cargo.left <= 0.0
		if cargo.hero_comes:
			ended = ended or not _port.hero.is_launching()
			_come(cargo, home, reach)
		elif is_instance_valid(cargo.body) and not (cargo.body as Actor).health.is_dead():
			_come(cargo, Shot.flat((cargo.body as Actor).global_position), reach)
		else:
			_come(cargo, cargo.at.move_toward(home, HOOK_LOOK.BACK_SPEED * delta), reach)
			ended = ended or cargo.at.is_equal_approx(home)
		if ended:
			_loads.remove_at(index)


## What `cargo` brings is at `to` now: those by its way since the last step fly aside.
func _come(cargo: Load, to: Vector3, reach: float) -> void:
	var from := cargo.at
	cargo.at = to
	cargo.sweep.pass_by(_port.targets(), from, to, cargo.shot.lengthened(reach), _port.room(), _aside.bind(cargo.shot))


func _aside(enemy: Actor, aside: Vector3, shot: Shot) -> void:
	Events.sfx.emit(KNOCK_SOUND, enemy.global_position)
	_knock.call(enemy, aside, shot)
