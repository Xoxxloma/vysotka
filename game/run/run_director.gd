## Drives one run: floor -> waves or hall garrisons -> implant choice -> next
## floor, and the two endings (death, victory). It owns no visuals: UI listens to its signals and
## calls choose().
##
## The scene that composes the game (main.gd) creates the arena, the player, the
## camera and the wave director and hands them over with setup().
class_name RunDirector
extends Node

signal state_changed(state: State)
signal floor_started(plan: FloorPlan)
## The floor is cleared: show these implants and call choose() with one of their ids.
signal offer_ready(implants: Array[ImplantDef])
signal implant_taken(implant: ImplantDef)
## Death or victory. See summary() for the keys.
signal run_ended(summary: Dictionary)

enum State { IDLE, FIGHT, CHOOSING, DEAD, VICTORY }

## Group every enemy projectile joins (EnemyProjectile.GROUP).
const ENEMY_PROJECTILE_GROUP := &"enemy_projectiles"

var state: State = State.IDLE
var run: RunState
## Seconds of fighting so far (the clock stops while choosing an implant).
var elapsed: float = 0.0

var _arena: Arena
var _player: Node3D
var _waves: WaveDirector
var _enemy_scenes: Dictionary[StringName, PackedScene] = {}
var _offer: Array[ImplantDef] = []
var _killer: String = ""


func _ready() -> void:
	Events.player_died.connect(_on_player_died)
	Events.enemy_died.connect(_on_enemy_died)


func _physics_process(delta: float) -> void:
	if state == State.FIGHT:
		elapsed += delta


## `enemy_scenes` maps the archetype ids used by RunPlanner to scenes.
func setup(
	arena: Arena, player: Node3D, waves: WaveDirector,
	enemy_scenes: Dictionary[StringName, PackedScene]
) -> void:
	_arena = arena
	_player = player
	_waves = waves
	_enemy_scenes = enemy_scenes
	_waves.cleared.connect(_on_floor_cleared)


## Starts a new run on floor 50. `start_floor` (50..41) jumps straight to a lower
## floor without implants: a debug entry for testing late floors and the boss.
func begin(run_seed: int, start_floor: int = RunPlanner.FIRST_FLOOR) -> void:
	run = RunState.start(run_seed)
	run.floor_index = clampi(RunPlanner.FIRST_FLOOR - start_floor, 0, run.floors.size() - 1)
	elapsed = 0.0
	_killer = ""
	_offer.clear()
	_start_floor()


## The implants currently on offer (empty unless state is CHOOSING).
func current_offer() -> Array[ImplantDef]:
	return _offer.duplicate()


## Takes one of the offered implants and descends. False when `id` is not on offer.
func choose(id: StringName) -> bool:
	if state != State.CHOOSING:
		return false
	var picked: ImplantDef = null
	for implant in _offer:
		if implant.id == id:
			picked = implant
	if picked == null or not run.take(id):
		return false
	_offer.clear()
	implant_taken.emit(picked)
	run.advance()
	_start_floor()
	return true


## Same as choose() by position in the offer (keys 1, 2, 3).
func choose_index(index: int) -> bool:
	if index < 0 or index >= _offer.size():
		return false
	return choose(_offer[index].id)


## What the end screens show.
func summary() -> Dictionary:
	return {
		"victory": state == State.VICTORY,
		"floor": run.current().number,
		"seed": run.run_seed,
		"killer": _killer,
		"time_sec": elapsed,
		"kills": run.kills,
		"implants": run.owned.duplicate(),
	}


func _start_floor() -> void:
	var plan := run.current()
	_arena.build(plan.make_layout())
	if _player.has_method(&"teleport"):
		# The player's own hard cut: clears velocity, dash and interpolation.
		_player.call(&"teleport", _arena.get_player_spawn())
	else:
		_player.global_position = _arena.get_player_spawn()
		_player.reset_physics_interpolation()
	_set_state(State.FIGHT)
	floor_started.emit(plan)
	_waves.start(_make_waves(plan), _arena, _player, plan.rng(FloorPlan.STREAM_SPAWNS))


## One arena: the planned waves, one after another. A big floor: a garrison for
## every hall, standing at the hall's posts; only the start hall fights at once.
func _make_waves(plan: FloorPlan) -> Array[WaveDef]:
	var out: Array[WaveDef] = []
	if plan.is_big():
		var halls := _arena.layout.halls
		for index in mini(plan.groups.size(), halls.size()):
			var garrison := _wave_of(plan.groups[index])
			var hall := halls[index]
			var corner := _arena.to_global(Vector3(hall.rect.position.x, 0.0, hall.rect.position.y))
			garrison.zone = Rect2(Vector2(corner.x, corner.z), hall.rect.size)
			for point in hall.enemy_spawns:
				garrison.posts.append(_arena.to_global(Vector3(point.x, 0.0, point.y)))
			garrison.awake_at_start = index == plan.start_hall
			out.append(garrison)
		return out
	for wave: Array in plan.waves:
		out.append(_wave_of(wave))
	return out


func _wave_of(ids: Array) -> WaveDef:
	var wave_def := WaveDef.new()
	for id: StringName in ids:
		var scene: PackedScene = _enemy_scenes.get(id)
		if scene == null:
			push_error("RunDirector has no scene for enemy `%s`" % id)
			continue
		wave_def.add(scene, 1)
	return wave_def


func _on_floor_cleared() -> void:
	if state != State.FIGHT:
		return
	# A cleared floor is safe: a shot still in the air must not hit a player who
	# can no longer move (implant choice, victory screen).
	get_tree().call_group(ENEMY_PROJECTILE_GROUP, &"queue_free")
	if run.is_last_floor():
		_set_state(State.VICTORY)
		run_ended.emit(summary())
		return
	_offer = run.offer()
	if _offer.is_empty():
		# Every implant is owned already: go straight down.
		run.advance()
		_start_floor()
		return
	_set_state(State.CHOOSING)
	offer_ready.emit(current_offer())


func _on_player_died(hit: HitInfo) -> void:
	if state != State.FIGHT and state != State.CHOOSING:
		return
	_killer = _describe_killer(hit)
	_offer.clear()
	_set_state(State.DEAD)
	run_ended.emit(summary())


func _on_enemy_died(_enemy: Node3D, _hit: HitInfo) -> void:
	if run != null and state == State.FIGHT:
		run.kills += 1


func _set_state(new_state: State) -> void:
	state = new_state
	state_changed.emit(state)


## The enemy's `display_name` when it has one, otherwise the kind of the hit.
static func _describe_killer(hit: HitInfo) -> String:
	if hit == null:
		return ""
	if is_instance_valid(hit.source):
		var display_name: Variant = hit.source.get(&"display_name")
		if display_name is String and not (display_name as String).is_empty():
			return display_name
	return String(hit.kind)
