## Turns gameplay events into hit-stop and camera shake (rules, section 11).
## It never touches the simulation: hit-stop scales time and
## shake is a request the camera rig answers.
##
## Hit-stop ends on a timer that ignores the time scale and the pause, so it
## always finishes. Overlapping requests keep the longer remainder.
class_name FeelDirector
extends Node

## The one place where the defaults of the feel Tuning keys live.
const TUNING_DEFAULTS: Dictionary[StringName, float] = {
	## A punch that landed and did not kill (rules §8г.15: 60 ms, was 40).
	&"feel/punch_stop": 0.06,
	&"feel/punch_shake": 0.15,
	## The heavy blows (rules §8г.15: 100 ms, was 90): the third punch of a
	## series, the strong strike, the strike out of a dash.
	&"feel/finisher_stop": 0.1,
	&"feel/finisher_shake": 0.35,
	## A thrown enemy flew into another one.
	&"feel/throw_hit_stop": 0.1,
	&"feel/throw_hit_shake": 0.4,
	## §8яш.1 (task 64.10): an enemy knocked into a wall or into another enemy.
	&"feel/wall_slam_stop": 0.06,
	&"feel/wall_slam_shake": 0.3,
	## The drum fired a module; a glitch shakes harder.
	&"feel/drum_stop": 0.06,
	&"feel/drum_shake": 0.3,
	&"feel/glitch_shake": 0.5,
	## An enemy died, whatever killed it.
	&"feel/kill_stop": 0.09,
	&"feel/kill_shake": 0.3,
	&"feel/player_hit_stop": 0.12,
	&"feel/player_hit_shake": 0.5,
	## Task 51.3b (the author on build task-50: the lasers «очень много сносят и ещё и
	## замедляют»; the lead): a blow on the hero stops time and shakes no more often
	## than once in this many seconds - a harm in ticks (the welder's beam each 0.1 s,
	## a fire, the boiling water, «Бег трусцой») froze the game at every tick, about
	## half its pace while it lasted. Seconds of the clock on the wall (unscaled, as
	## the freeze's own timer): the freeze does not stretch its window. 0 - every blow.
	&"feel/player_hit_gap": 0.6,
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
## Runs from a felt blow on the hero for feel/player_hit_gap (ignores the time scale and the pause).
var _hit_gap_timer: SceneTreeTimer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Register every key now so the debug HUD lists them from the first frame.
	for key in TUNING_DEFAULTS:
		_tuned(key)
	Events.enemy_hit.connect(_on_enemy_hit)
	Events.enemy_died.connect(_on_enemy_died)
	Events.player_hit.connect(_on_player_hit)
	Events.hit_stop_requested.connect(_on_hit_stop_requested)
	Events.throw_hit.connect(_on_throw_hit)
	Events.wall_slammed.connect(_on_wall_slammed)
	Events.drum_fired.connect(_on_drum_fired)


func _exit_tree() -> void:
	# Scene restart or removal in the middle of a freeze must not leave time slowed.
	_end_hit_stop()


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
	if hit.kind != HitInfo.KIND_MELEE:
		return
	# The strong strike (rules §8в.1) and the strike out of a dash (§8г.15) are
	# as heavy as the finisher.
	if hit.tag == Fists.FINISHER_TAG or hit.tag == Strike.TAG or hit.tag == Fists.DASH_STRIKE_TAG:
		request_hit_stop(_tuned(&"feel/finisher_stop"))
		_shake(_tuned(&"feel/finisher_shake"))
	else:
		request_hit_stop(_tuned(&"feel/punch_stop"))
		_shake(_tuned(&"feel/punch_shake"))
	# §8яс.11: a crit's own, longer (the longer of two holds).
	if hit.crit:
		request_hit_stop(Crit.tuned(&"crit/stop"))


func _on_enemy_died(_enemy: Node3D, _hit: HitInfo) -> void:
	request_hit_stop(_tuned(&"feel/kill_stop"))
	_shake(_tuned(&"feel/kill_shake"))


## A blow on the hero: felt once in feel/player_hit_gap (51.3b) - the blows inside
## the window harm, flash and sound as ever (not this director's), with no freeze
## and no shake of their own.
func _on_player_hit(_hit: HitInfo) -> void:
	var gap := _tuned(&"feel/player_hit_gap")
	if gap > 0.0 and _hit_gap_timer != null and _hit_gap_timer.time_left > 0.0:
		return
	_hit_gap_timer = get_tree().create_timer(gap, true, false, true) if gap > 0.0 and is_inside_tree() else null
	request_hit_stop(_tuned(&"feel/player_hit_stop"))
	_shake(_tuned(&"feel/player_hit_shake"))


func _on_hit_stop_requested(duration_sec: float) -> void:
	request_hit_stop(duration_sec)


func _on_throw_hit(_victim: Node3D, _thrown: Node3D) -> void:
	request_hit_stop(_tuned(&"feel/throw_hit_stop"))
	_shake(_tuned(&"feel/throw_hit_shake"))


## §8яш.1: the wall's blow (both bodies of one flown into another: one freeze, the longer).
func _on_wall_slammed(_enemy: Node3D, _hit: HitInfo) -> void:
	request_hit_stop(_tuned(&"feel/wall_slam_stop"))
	_shake(_tuned(&"feel/wall_slam_shake"))


## A module that fired and a glitch are felt; a misfire and a skipped chamber are only heard.
func _on_drum_fired(result: Dictionary) -> void:
	match result.get("outcome", &""):
		&"module":
			request_hit_stop(_tuned(&"feel/drum_stop"))
			_shake(_tuned(&"feel/drum_shake"))
		&"glitch":
			request_hit_stop(_tuned(&"feel/drum_stop"))
			_shake(_tuned(&"feel/glitch_shake"))
