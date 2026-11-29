## Drives one run: floor -> waves or hall garrisons -> implant choice -> next
## floor, and the two endings (death, victory). It owns no visuals: UI listens to its signals and
## calls choose().
##
## A run of levels (RunState.is_levels) goes another way: a floor ends when the
## player takes an exit (ExitDirector), and implants come from carriers: a
## carrier drops a case, the case opens the choice in the middle of the floor,
## the tree is paused while the player chooses and the fight goes on after.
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
## Source prefix of the Tuning changes a level makes for its own floor.
const LEVEL_SOURCE := "level:"
## The one place where the defaults of these Tuning keys live.
const TUNING: Dictionary[StringName, float] = {
	## Health the lift gives back; the hole gives none.
	&"exit/lift_heal": 1.0,
	## Awake enemies this close jump into the hole after the player...
	&"exit/follow_distance": 12.0,
	## ...this many at most.
	&"exit/followers": 3.0,
	## Seconds the player cannot be hurt after choosing an implant in the middle of a fight.
	&"run/choice_grace": 0.5,
}
## How far from the landing place those who jumped after the player come down.
const FOLLOWER_DISTANCE := 3.5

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
var _exits: ExitDirector
var _case_scene: PackedScene
## The choice in progress was opened by a case: the floor goes on after it.
var _mid_floor: bool = false
var _offer_note: String = ""
## Offers already made on this floor.
var _offers_made: int = 0
## How the player left the floor above: ExitSpot.LIFT or ExitSpot.HOLE.
var _arrival: StringName = ExitSpot.LIFT
## Enemies that jumped into the hole after the player.
var _followers: Array[StringName] = []
## Living carriers of this floor -> who the part is taken from.
var _carriers: Dictionary[Node3D, String] = {}
var _cases: Array[Node3D] = []


func _ready() -> void:
	# Register every key now so the debug HUD lists them from the first frame.
	for key in TUNING:
		_tuned(key)
	Events.player_died.connect(_on_player_died)
	Events.enemy_died.connect(_on_enemy_died)


func _exit_tree() -> void:
	# A scene reload in the middle of a choice must not leave the next scene frozen.
	if _mid_floor:
		get_tree().paused = false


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


## For a run of levels: who ends a floor and what a carrier drops.
func bind_exits(exits: ExitDirector, case_scene: PackedScene) -> void:
	_exits = exits
	_case_scene = case_scene
	_exits.exit_taken.connect(_on_exit_taken)


## Starts a new run on floor 50. `start_floor` (50..41) jumps straight to a lower
## floor without implants: a debug entry for testing late floors and the boss.
func begin(run_seed: int, start_floor: int = RunPlanner.FIRST_FLOOR) -> void:
	run = RunState.start(run_seed)
	run.floor_index = clampi(RunPlanner.FIRST_FLOOR - start_floor, 0, run.floors.size() - 1)
	elapsed = 0.0
	_killer = ""
	_offer.clear()
	_arrival = ExitSpot.LIFT
	_followers.clear()
	_resume()
	_start_floor()


## The implants currently on offer (empty unless state is CHOOSING).
func current_offer() -> Array[ImplantDef]:
	return _offer.duplicate()


## Who the part on offer is taken from. Empty unless a carrier's case opened the choice.
func offer_note() -> String:
	return _offer_note if state == State.CHOOSING else ""


## Takes one of the offered implants. Between floors the run then descends; in
## the middle of a floor the fight goes on. False when `id` is not on offer.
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
	if _mid_floor:
		_resume()
		_set_state(State.FIGHT)
		if _player.has_method(&"grant_invulnerability"):
			_player.call(&"grant_invulnerability", _tuned(&"run/choice_grace"))
		return true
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
		"levels": run.is_levels,
	}


func _tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


func _start_floor() -> void:
	var plan := run.current()
	_free_cases()
	_carriers.clear()
	_offers_made = 0
	_mid_floor = false
	Tuning.remove_modifiers_with_prefix(LEVEL_SOURCE)
	for row in plan.modifiers:
		Tuning.add_modifier(StringName(LEVEL_SOURCE + String(plan.level_id)), row[0], row[1], row[2])
	var layout := plan.make_layout()
	_arena.build(layout)
	# A fall through the floor above ends in a room that is awake.
	var hot_hall := -1
	var spawn := _arena.get_player_spawn()
	if plan.is_level() and _arrival == ExitSpot.HOLE and layout.hot_hall >= 0:
		hot_hall = layout.hot_hall
		spawn = _arena.to_global(Vector3(layout.hot_spawn.x, 0.0, layout.hot_spawn.y))
	if _player.has_method(&"teleport"):
		# The player's own hard cut: clears velocity, dash and interpolation.
		_player.call(&"teleport", spawn)
	else:
		_player.global_position = spawn
		_player.reset_physics_interpolation()
	_waves.keep_open = plan.is_level()
	_set_state(State.FIGHT)
	floor_started.emit(plan)
	_warm_nav(plan)
	var garrison_halls: Array[int] = []
	_waves.start(
		_make_waves(plan, hot_hall, garrison_halls), _arena, _player, plan.rng(FloorPlan.STREAM_SPAWNS)
	)
	_mark_carriers(plan, garrison_halls)
	_land_followers(spawn)
	var intro := plan.intro_hot if hot_hall >= 0 and not plan.intro_hot.is_empty() else plan.intro
	if not intro.is_empty():
		Events.house_said.emit(intro)


## One arena: the planned waves, one after another. A big floor: a garrison for
## every hall, standing at the hall's posts; only the start hall fights at once.
## A level: a garrison for every place somebody stands in, each enemy at the
## post the level gives him; `garrison_halls` receives the hall of every garrison.
func _make_waves(plan: FloorPlan, hot_hall: int = -1, garrison_halls: Array[int] = []) -> Array[WaveDef]:
	var out: Array[WaveDef] = []
	if plan.is_big():
		var halls := _arena.layout.halls
		for index in mini(plan.groups.size(), halls.size()):
			if plan.is_level() and plan.groups[index].is_empty():
				continue
			var garrison := _wave_of(plan.groups[index])
			var hall := halls[index]
			var corner := _arena.to_global(Vector3(hall.rect.position.x, 0.0, hall.rect.position.y))
			garrison.zone = Rect2(Vector2(corner.x, corner.z), hall.rect.size)
			for point in hall.enemy_spawns:
				garrison.posts.append(_arena.to_global(Vector3(point.x, 0.0, point.y)))
			if plan.is_level():
				garrison.awake_at_start = index == hot_hall
				garrison.set(&"keep_post_order", true)
			else:
				garrison.awake_at_start = index == plan.start_hall
			garrison_halls.append(index)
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


## Builds the route grids for every body size the floor can meet, now and not
## in the middle of a fight: the first enemy of a new size costs a whole grid.
func _warm_nav(plan: FloorPlan) -> void:
	var ids: Dictionary[StringName, bool] = {}
	for group in plan.groups:
		for id: StringName in group:
			ids[id] = true
	for wave in plan.waves:
		for id: StringName in wave:
			ids[id] = true
	for id in plan.lift_cargo + plan.call_crew + _followers:
		ids[id] = true
	for id in ids:
		var scene: PackedScene = _enemy_scenes.get(id)
		if scene == null:
			continue
		var body := scene.instantiate()
		var radius: Variant = body.get(&"body_radius")
		body.free()
		if radius is float:
			_arena.nav.with_radius(radius + Enemy.NAV_MARGIN)


## One enemy of a carrier hall carries an implant and keeps to his room.
func _mark_carriers(plan: FloorPlan, garrison_halls: Array[int]) -> void:
	for entry in plan.carriers.size():
		var garrison := garrison_halls.find(plan.carriers[entry])
		var members := _waves.get_garrison_enemies(garrison)
		var slot := plan.carrier_slots[entry] if entry < plan.carrier_slots.size() else 0
		if slot >= members.size():
			push_error("RunDirector: hall %d of floor %d has no carrier" % [plan.carriers[entry], plan.number])
			continue
		var carrier := members[slot]
		var health := carrier.get_node_or_null(^"Health") as Health
		if health == null:
			continue
		var hall := _arena.layout.halls[plan.carriers[entry]]
		var corner := _arena.to_global(Vector3(hall.rect.position.x, 0.0, hall.rect.position.y))
		if carrier.has_method(&"make_carrier"):
			carrier.call(&"make_carrier", Rect2(Vector2(corner.x, corner.z), hall.rect.size))
		_carriers[carrier] = plan.carrier_notes[entry] if entry < plan.carrier_notes.size() else ""
		health.died.connect(_on_carrier_died.bind(carrier), CONNECT_ONE_SHOT)


## Those who jumped into the hole after the player come down around him.
func _land_followers(spawn: Vector3) -> void:
	if _followers.is_empty():
		return
	var wave := _wave_of(_followers)
	_followers.clear()
	var points: Array[Vector3] = []
	for step in 8:
		var angle := TAU * float(step) / 8.0
		var point := spawn + Vector3(cos(angle), 0.0, sin(angle)) * FOLLOWER_DISTANCE
		var local := _arena.to_local(point)
		if _arena.layout.is_free(Vector2(local.x, local.z), WaveDirector.ENEMY_RADIUS):
			points.append(point)
	if not points.is_empty():
		_waves.reinforce_at(wave, points)


## The awake enemies nearest to the player, as archetype ids: they follow him down the hole.
func _pick_followers() -> Array[StringName]:
	var near: Array[Node3D] = []
	var reach := _tuned(&"exit/follow_distance")
	var at := _player.global_position
	for enemy in _waves.get_enemies():
		if not is_instance_valid(enemy) or _carriers.has(enemy):
			continue
		if enemy.has_method(&"is_dormant") and enemy.call(&"is_dormant"):
			continue
		var id := _archetype_of(enemy)
		if id == &"" or id == RunPlanner.SNITCH or id == RunPlanner.MINIBOSS:
			continue
		if enemy.global_position.distance_to(at) <= reach:
			near.append(enemy)
	near.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		return a.global_position.distance_squared_to(at) < b.global_position.distance_squared_to(at))
	var out: Array[StringName] = []
	for enemy in near.slice(0, maxi(roundi(_tuned(&"exit/followers")), 0)):
		out.append(_archetype_of(enemy))
	return out


func _archetype_of(enemy: Node3D) -> StringName:
	for id in _enemy_scenes:
		if _enemy_scenes[id].resource_path == enemy.scene_file_path:
			return id
	return &""


func _on_carrier_died(_hit: HitInfo, carrier: Node3D) -> void:
	var note: String = _carriers.get(carrier, "")
	_carriers.erase(carrier)
	if state != State.FIGHT or _case_scene == null or run.offer(_offers_made).is_empty():
		return
	var case := _case_scene.instantiate() as Node3D
	if case == null:
		push_error("RunDirector: the implant case scene is not a Node3D")
		return
	var at := carrier.global_position
	case.position = _arena.to_local(Vector3(at.x, _arena.global_position.y, at.z))
	_arena.add_child(case)
	_cases.append(case)
	case.connect(&"taken", _on_case_taken.bind(note), CONNECT_ONE_SHOT)
	Events.implant_case_dropped.emit(case)


## The case is open: the game stands still while the player chooses.
func _on_case_taken(note: String) -> void:
	if state != State.FIGHT:
		return
	_offer = run.offer(_offers_made)
	_offers_made += 1
	if _offer.is_empty():
		return
	_mid_floor = true
	_offer_note = note
	if is_inside_tree():
		get_tree().paused = true
	_set_state(State.CHOOSING)
	offer_ready.emit(current_offer())


## Ends a choice made in the middle of a floor: the tree runs again.
func _resume() -> void:
	if _mid_floor and is_inside_tree():
		get_tree().paused = false
	_mid_floor = false
	_offer_note = ""


func _free_cases() -> void:
	for case in _cases:
		if is_instance_valid(case):
			case.queue_free()
	_cases.clear()


## The player is in the lift or down the hole: the floor is over, whoever is left alive.
func _on_exit_taken(kind: StringName) -> void:
	if state != State.FIGHT:
		return
	get_tree().call_group(ENEMY_PROJECTILE_GROUP, &"queue_free")
	_arrival = kind
	_followers.clear()
	if kind == ExitSpot.HOLE:
		_followers = _pick_followers()
	else:
		var health := _player.get_node_or_null(^"Health") as Health
		if health != null and not health.is_dead():
			health.heal(_tuned(&"exit/lift_heal"))
	if run.is_last_floor():
		_waves.stop()
		_set_state(State.VICTORY)
		run_ended.emit(summary())
		return
	run.advance()
	_start_floor()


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
	_resume()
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
