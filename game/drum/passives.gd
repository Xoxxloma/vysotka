## The chambers' own passives at work (rules §8яяг): each held by the rewards' drum with its chamber has its effect
## (PassiveEffect) made as the drum takes it and ended as the drum gives it up; what the cast shots of its chamber do
## is told it here. The common passives are the Augments'.
class_name Passives
extends Node

const NUMBERS := preload("res://drum/passive_numbers.gd")

var _controller: DrumController
var _port: PassivePort
var _acting: Dictionary[StringName, PassiveEffect] = {}


func _ready() -> void:
	PassiveEffect.register_all()


func _exit_tree() -> void:
	_drop_all()


func _physics_process(delta: float) -> void:
	if _port != null:
		_port.advance(delta)
	for effect: PassiveEffect in _acting.values():
		effect.advance(delta)


## Whose passives these are: the drum, its effects (their shots) and the hero.
func setup(controller: DrumController, effects: ModuleEffects, player: Hero) -> void:
	if controller == null or effects == null or player == null:
		return
	_controller = controller
	_port = PassivePort.new(player, controller, effects)
	_port.serve(has, _room)
	effects.shot_built.connect(_on_shot_built)
	effects.shot_begun.connect(_on_shot_begun)
	controller.started.connect(_on_run_started)
	Events.drum_changed.connect(refresh)
	Events.drum_fired.connect(_on_drum_fired)
	Events.tier_room_started.connect(_on_room_started)


## The drum holds passive `id` and the chamber it belongs to.
func has(id: StringName) -> bool:
	if not is_instance_valid(_controller) or not _controller.rewards():
		return false
	var def := ModuleDb.get_def(id)
	var ids := _controller.drum.module_ids()
	return def != null and ids.has(id) and ids.has(def.chamber)


## The effect of passive `id` at work now; null - none.
func acting(id: StringName) -> PassiveEffect:
	return _acting.get(id)


## The effects at work are those the drum holds now.
func refresh() -> void:
	if _port == null:
		return
	for id: StringName in _acting.keys():
		if not has(id):
			var gone := _acting[id]
			_acting.erase(id)
			_end(id, gone)
	if not is_instance_valid(_controller) or not _controller.rewards():
		return
	for id in _controller.drum.module_ids():
		if _acting.has(id):
			_lay(id)
		if _acting.has(id) or not has(id):
			continue
		var effect := PassiveEffect.of(id)
		if effect != null:
			_acting[id] = effect
			_lay(id)
			effect.begin(_port)


## What passive `id`'s row lays on the knobs, at the level the drum holds it at, till it is given up.
func _lay(id: StringName) -> void:
	var source := NUMBERS.source_of(id)
	Tuning.hold_changes()
	Tuning.remove_modifiers(source)
	NUMBERS.lay(func(key: StringName, op: Tuning.Op, value: float) -> void: Tuning.add_modifier(source, key, op, value), id, _controller.drum.level_of(id))
	Tuning.release_changes()


func _end(id: StringName, effect: PassiveEffect) -> void:
	Tuning.remove_modifiers(NUMBERS.source_of(id))
	effect.end()


func _drop_all() -> void:
	for id: StringName in _acting:
		_end(id, _acting[id])
	_acting.clear()


func _on_run_started() -> void:
	_drop_all()
	refresh()


func _on_room_started(_info: RoomInfo) -> void:
	_port.new_room()
	for effect: PassiveEffect in _acting.values():
		effect.new_room()


## A shot of the drum, its recharge already begun.
func _on_drum_fired(_result: ShotResult) -> void:
	_port.new_recharge()


## Where what a passive lays in the room goes: gone with the room; the drum's node outside one.
func _room() -> Node:
	var arena := get_tree().get_first_node_in_group(Groups.ARENA) as Arena
	return arena if arena != null else _port.stage


## The passives at work of the shot's chamber.
func _of(shot: Shot) -> Array[PassiveEffect]:
	var out: Array[PassiveEffect] = []
	for effect: PassiveEffect in _acting.values():
		if effect.chamber == shot.id:
			out.append(effect)
	return out


func _on_shot_built(shot: Shot) -> void:
	if _controller.rewards():
		NUMBERS.grow(shot.size, _controller.drum, shot.id)
	for effect in _of(shot):
		effect.shape(shot)


func _on_shot_begun(shot: Shot) -> void:
	shot.might.met.connect(_on_met.bind(shot))
	shot.struck.connect(_on_struck)
	shot.told.connect(_on_told)
	shot.ended.connect(_on_ended)
	if _controller.rewards():
		shot.might.raise(NUMBERS.stronger(_controller.drum, shot.id))
	for effect in _of(shot):
		effect.shot_started(shot)


func _on_met(enemy: Actor, shot: Shot) -> void:
	for effect in _of(shot):
		effect.shot_meets(shot, enemy)
	if shot.might.was_weakened(enemy):
		_port.facts.meet_weakened(shot, enemy)


func _on_struck(shot: Shot, enemy: Actor, amount: float, killed: bool) -> void:
	for effect in _of(shot):
		effect.shot_hit(shot, enemy, amount, killed)


func _on_told(shot: Shot, word: StringName, at: Vector3, enemy: Actor) -> void:
	for effect in _of(shot):
		effect.shot_told(shot, word, at, enemy)


func _on_ended(shot: Shot, at: Vector3) -> void:
	for effect in _of(shot):
		effect.shot_ended(shot, at)
