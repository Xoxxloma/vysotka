## Turns gameplay events into hit-stop and camera shake (docs/features/enemies,
## "Feel and UI"). It never touches the simulation: hit-stop scales time and
## shake is a request the camera rig answers.
##
## Hit-stop ends on a timer that ignores the time scale and the pause, so it
## always finishes. Overlapping requests keep the longer remainder.
class_name FeelDirector
extends Node

## The one place where the defaults of the feel Tuning keys live.
const TUNING_DEFAULTS: Dictionary[StringName, float] = {
	&"feel/melee_hit_stop": 0.05,
	&"feel/melee_hit_shake": 0.2,
	&"feel/melee_kill_stop": 0.09,
	&"feel/melee_kill_shake": 0.3,
	&"feel/bullet_hit_shake": 0.0,
	&"feel/bullet_kill_shake": 0.0,
	&"feel/shot_shake": 0.1,
	&"feel/player_hit_stop": 0.12,
	&"feel/player_hit_shake": 0.5,
	## A loudspeaker call stopped by a shot. The freeze is never longer than feel/melee_hit_stop.
	&"feel/hunt_interrupt_stop": 0.04,
	&"feel/hunt_interrupt_shake": 0.3,
	## The call ran out and reinforcements are coming.
	&"feel/hunt_arrive_shake": 0.45,
	## A sleeping hall noticed the player.
	&"feel/hall_wake_shake": 0.15,
	## The doors of the lift opened; with somebody stepping out of the cabin.
	&"feel/lift_open_shake": 0.12,
	&"feel/lift_cargo_shake": 0.4,
	## A bullet in the weak slab, and the slab giving way.
	&"feel/slab_crack_shake": 0.2,
	&"feel/slab_break_stop": 0.06,
	&"feel/slab_break_shake": 0.6,
	## A carrier of an implant died, whatever killed it.
	&"feel/carrier_kill_stop": 0.12,
	&"feel/carrier_kill_shake": 0.45,
	## The landing after the fall through the hole.
	&"feel/hole_land_shake": 0.5,
	## Engine.time_scale during a hit-stop.
	&"feel/hit_stop_scale": 0.05,
	## Longest unbroken freeze, however many hits overlap.
	&"feel/hit_stop_max": 0.2,
}

var _stop_active: bool = false
## The timer that ends the freeze. Only the newest one may restore time.
var _stop_timer: SceneTreeTimer
var _stop_timer_wait: float = 0.0
## Unscaled seconds of the current freeze that passed before `_stop_timer` started.
var _stop_elapsed: float = 0.0
var _slabs: SlabWatch = SlabWatch.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Register every key now so the debug HUD lists them from the first frame.
	for key in TUNING_DEFAULTS:
		_tuned(key)
	Events.enemy_hit.connect(_on_enemy_hit)
	Events.enemy_died.connect(_on_enemy_died)
	Events.player_hit.connect(_on_player_hit)
	Events.player_shot.connect(_on_player_shot)
	Events.hit_stop_requested.connect(_on_hit_stop_requested)
	Events.hunt_call_interrupted.connect(_on_hunt_call_interrupted)
	Events.hunt_reinforcements_called.connect(_on_hunt_reinforcements_called)
	Events.exit_lift_opened.connect(_on_exit_lift_opened)
	Events.exit_slab_broken.connect(_on_exit_slab_broken)
	Events.exit_taken.connect(_on_exit_taken)
	Events.carrier_died.connect(_on_carrier_died)


func _exit_tree() -> void:
	# Scene restart or removal in the middle of a freeze must not leave time slowed.
	_end_hit_stop()


## Hooks the feedback that comes from the floor itself (a sleeping hall woke up).
func bind_waves(waves: WaveDirector) -> void:
	waves.garrison_woken.connect(_on_garrison_woken)


## Slows time for `duration` unscaled seconds. A request during a freeze keeps the
## longer remainder instead of adding up, and one freeze never exceeds feel/hit_stop_max.
func request_hit_stop(duration: float) -> void:
	if duration <= 0.0 or not is_inside_tree():
		return
	var left := hit_stop_left()
	var elapsed := 0.0
	if _stop_active:
		elapsed = _stop_elapsed + (_stop_timer_wait - left)
	var wanted := minf(maxf(left, duration), _tuned(&"feel/hit_stop_max") - elapsed)
	if wanted <= left + 0.0001:
		return  # the running freeze already covers it, or the cap is reached
	_stop_active = true
	_stop_elapsed = elapsed
	_stop_timer_wait = wanted
	# process_always: ends during a pause; ignore_time_scale: ends while time is slowed.
	_stop_timer = get_tree().create_timer(wanted, true, false, true)
	_stop_timer.timeout.connect(_on_stop_timer_timeout.bind(_stop_timer))
	Engine.time_scale = clampf(_tuned(&"feel/hit_stop_scale"), 0.0, 1.0)


func is_hit_stopped() -> bool:
	return _stop_active


## Unscaled seconds until time returns; 0 when there is no freeze.
func hit_stop_left() -> float:
	if not _stop_active or _stop_timer == null:
		return 0.0
	return maxf(_stop_timer.time_left, 0.0)


func _tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING_DEFAULTS[key])


func _end_hit_stop() -> void:
	if not _stop_active:
		return
	_stop_active = false
	_stop_timer = null
	_stop_elapsed = 0.0
	Engine.time_scale = 1.0


func _on_stop_timer_timeout(timer: SceneTreeTimer) -> void:
	if timer == _stop_timer:  # an older timer of an extended freeze must not end it early
		_end_hit_stop()


func _shake(trauma: float) -> void:
	if trauma > 0.0:
		Events.camera_shake_requested.emit(trauma)


## A lethal hit reports enemy_hit and then enemy_died; the kill feedback replaces the hit one.
func _is_lethal(enemy: Node3D) -> bool:
	if not is_instance_valid(enemy):
		return false
	var health := enemy.get_node_or_null(^"Health") as Health
	return health != null and health.hp <= 0.0


func _on_enemy_hit(enemy: Node3D, hit: HitInfo) -> void:
	if _is_lethal(enemy):
		return
	match hit.kind:
		HitInfo.KIND_MELEE:
			request_hit_stop(_tuned(&"feel/melee_hit_stop"))
			_shake(_tuned(&"feel/melee_hit_shake"))
		HitInfo.KIND_BULLET:
			_shake(_tuned(&"feel/bullet_hit_shake"))


func _on_enemy_died(_enemy: Node3D, hit: HitInfo) -> void:
	match hit.kind:
		HitInfo.KIND_MELEE:
			request_hit_stop(_tuned(&"feel/melee_kill_stop"))
			_shake(_tuned(&"feel/melee_kill_shake"))
		HitInfo.KIND_BULLET:
			_shake(_tuned(&"feel/bullet_kill_shake"))


func _on_player_hit(_hit: HitInfo) -> void:
	request_hit_stop(_tuned(&"feel/player_hit_stop"))
	_shake(_tuned(&"feel/player_hit_shake"))


func _on_player_shot(_from: Vector3, _to: Vector3) -> void:
	_shake(_tuned(&"feel/shot_shake"))
	# The round has landed by now: a weak slab that took it cracks.
	if _slabs.take_cracks(get_tree()) > 0:
		_shake(_tuned(&"feel/slab_crack_shake"))


func _on_exit_lift_opened(_lift: Node3D, cargo_count: int) -> void:
	_shake(_tuned(&"feel/lift_cargo_shake") if cargo_count > 0 else _tuned(&"feel/lift_open_shake"))


func _on_exit_slab_broken(_slab: Node3D) -> void:
	request_hit_stop(_tuned(&"feel/slab_break_stop"))
	_shake(_tuned(&"feel/slab_break_shake"))


func _on_exit_taken(kind: StringName) -> void:
	if kind == ExitSpot.HOLE:
		_shake(_tuned(&"feel/hole_land_shake"))


func _on_carrier_died(_enemy: Node3D, _at: Vector3) -> void:
	request_hit_stop(_tuned(&"feel/carrier_kill_stop"))
	_shake(_tuned(&"feel/carrier_kill_shake"))


func _on_hit_stop_requested(duration_sec: float) -> void:
	request_hit_stop(duration_sec)


func _on_garrison_woken(_index: int) -> void:
	_shake(_tuned(&"feel/hall_wake_shake"))


func _on_hunt_call_interrupted(_speaker: Node3D) -> void:
	request_hit_stop(minf(_tuned(&"feel/hunt_interrupt_stop"), _tuned(&"feel/melee_hit_stop")))
	_shake(_tuned(&"feel/hunt_interrupt_shake"))


func _on_hunt_reinforcements_called(_speaker: Node3D, _count: int) -> void:
	_shake(_tuned(&"feel/hunt_arrive_shake"))
