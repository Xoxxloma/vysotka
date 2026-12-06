## Rules §8щ (task 21, idea 11): the bosses' trophies at work (ModuleDb.TROPHY_ROWS)
## - each while a chamber of the rewards' drum holds it (has()); a passive one's
## chamber misfires (ModuleDb.is_passive). Numbers are knobs `trophy/<id>/...`.
## Bound by Stage.add_drum to the drum, its effects and the hero, like Augments;
## time moves through advance(), which _physics_process calls, so it stands while
## the tree is paused. In the group GROUP: the drum's widget reads the plan.
##
## - «Перекур» (the Brigade's): in a fight, SMOKE quiet seconds - no swing of the
##   fists, no damage taken - and the hero heals `heal` a second, `room_most` a
##   room at most;
## - «Встречный план» (the Brigade's): every enemy switched off adds `per_kill`
##   to the plan (to 100); full, the next module's shot costs no cooldown and
##   hurts `scale` times (ModuleEffects.next_scale), the plan back to 0.
class_name Trophies
extends Node

## The plan changed (0..100); -1: no «Встречный план» in the drum.
signal plan_changed(plan: float)

const GROUP := &"trophies"
const TUNING: Dictionary[StringName, float] = {
	&"trophy/smoke_break/quiet": 2.0,
	&"trophy/smoke_break/heal": 3.0,
	&"trophy/smoke_break/room_most": 30.0,
	&"trophy/counter_plan/per_kill": 4.0,
	&"trophy/counter_plan/scale": 2.0,
}

const THERMO_LOOP := &"thermo_loop"
const RAM_DRIVE := &"ram_drive"
const WATCH_CODE := &"watch_code"
const COUPLING := &"coupling"
const COUNTER_PLAN := &"counter_plan"
const SMOKE_BREAK := &"smoke_break"
## The plan's full.
const PLAN_FULL := 100.0

var _controller: DrumController
var _effects: ModuleEffects
var _player: Node3D
var _health: Health
var _fists: Fists
## «Перекур»: seconds since the last swing or the last damage; healed this room;
## the heal's part not given yet (whole points only).
var _quiet: float = 0.0
var _smoked: float = 0.0
var _smoke_part: float = 0.0
## «Встречный план»: 0..100.
var _plan: float = 0.0


func _ready() -> void:
	add_to_group(GROUP)
	for key: StringName in TUNING:
		tune(key)


func _physics_process(delta: float) -> void:
	advance(delta)


## Whose trophies these are: the drum, its effects and the hero.
func setup(controller: DrumController, effects: ModuleEffects, player: Node3D) -> void:
	_controller = controller
	_effects = effects
	_player = player
	_fists = player.get_node_or_null(^"WeaponMount/Fists") as Fists if player != null else null
	_health = player.get_node_or_null(^"Health") as Health if player != null else null
	if controller != null:
		controller.started.connect(_on_run_started)
	if _fists != null:
		_fists.swing_resolved.connect(_on_swing_resolved)
	if _health != null:
		_health.damaged.connect(_on_damaged)
	Events.door_taken.connect(_on_door)
	Events.enemy_died.connect(_on_enemy_died)
	Events.drum_fired.connect(_on_drum_fired)


## True while the rewards' drum holds the trophy `id`.
func has(id: StringName) -> bool:
	return is_instance_valid(_controller) and _controller.rewards() and _controller.drum.module_ids().has(id)


func tune(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## One step of game time: «Перекур»'s quiet and its heal.
func advance(delta: float) -> void:
	if delta <= 0.0:
		return
	_smoke(delta)


# --- «Перекур» -------------------------------------------------------------------

## Healed by «Перекур» in this room.
func smoked() -> float:
	return _smoked


## Seconds of quiet now (no swing, no damage).
func quiet() -> float:
	return _quiet


func _smoke(delta: float) -> void:
	var before := _quiet
	_quiet += delta
	if not has(SMOKE_BREAK) or _health == null or _health.is_dead():
		_smoke_part = 0.0
		return
	# In a fight only: a break from it (a cleared room asks no break).
	if not is_instance_valid(_controller) or not _controller.combat_active:
		_smoke_part = 0.0
		return
	# The time past the quiet's seconds heals, none before them.
	var over := _quiet - maxf(before, tune(&"trophy/smoke_break/quiet"))
	if over <= 0.0:
		return
	var room_left := tune(&"trophy/smoke_break/room_most") - _smoked
	if room_left <= 0.0 or _health.hp >= _health.max_hp:
		return
	_smoke_part += tune(&"trophy/smoke_break/heal") * over
	var whole := minf(floorf(_smoke_part), room_left)
	if whole < 1.0:
		return
	_smoke_part -= whole
	var hp_before := _health.hp
	_health.heal(whole)
	_smoked += _health.hp - hp_before


func _on_swing_resolved(_hits: int, _kills: int) -> void:
	_quiet = 0.0


func _on_damaged(_hit: HitInfo) -> void:
	_quiet = 0.0


func _on_door(_kind: StringName) -> void:
	_smoked = 0.0
	_smoke_part = 0.0
	_quiet = 0.0


# --- «Встречный план» -----------------------------------------------------------

## The plan (0..100); -1 while the drum holds no «Встречный план».
func plan() -> float:
	return _plan if has(COUNTER_PLAN) else -1.0


func _on_enemy_died(_enemy: Node3D, _hit: HitInfo) -> void:
	if not has(COUNTER_PLAN):
		return
	_plan = minf(_plan + tune(&"trophy/counter_plan/per_kill"), PLAN_FULL)
	plan_changed.emit(_plan)


## The shot (before its module goes off): the plan full - no cooldown, the
## module `scale` times as strong; the plan back to 0.
func _on_drum_fired(result: Dictionary) -> void:
	if not has(COUNTER_PLAN) or _plan < PLAN_FULL - 0.001:
		return
	if result.get("outcome", &"") != Drum.OUT_MODULE:
		return
	if is_instance_valid(_effects):
		_effects.next_scale = maxf(tune(&"trophy/counter_plan/scale"), 0.0)
	if is_instance_valid(_controller):
		_controller.cut_cooldown(_controller.cooldown_left(), 0.0)
	_plan = 0.0
	plan_changed.emit(_plan)


func _on_run_started() -> void:
	_quiet = 0.0
	_smoked = 0.0
	_smoke_part = 0.0
	_plan = 0.0
	plan_changed.emit(plan())
