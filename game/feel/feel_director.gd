## Turns gameplay events into hit-stop, camera shake (rules §11) and the gamepad's rumble (§9): hit-stop scales
## time on a timer that ignores the time scale and the pause; shake is a request the camera rig answers.
class_name FeelDirector
extends Node

## The hit-stop's share: its default below this and the revive's freeze (core/hit_stop.gd).
const HIT_STOP := preload("res://core/hit_stop.gd")
const FLIGHT_FEEL := preload("res://feel/flight_feel.gd")
## The one place where the defaults of the feel Tuning keys live (the hit-stop's share HIT_STOP's).
const TUNING_DEFAULTS: Dictionary[StringName, float] = {
	## A punch that landed and did not kill (§8г.15).
	&"feel/punch_stop": 0.06,
	&"feel/punch_shake": 0.15,
	## The heavy blows (§8г.15): the third punch of a series, the strong strike, the strike out of a dash.
	&"feel/finisher_stop": 0.1,
	&"feel/finisher_shake": 0.35,
	## §8яш.1: an enemy knocked into a wall or into another enemy.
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
	## A blow on the hero stops time and shakes at most once in this many unscaled seconds, so harm
	## in ticks (a beam, a fire) does not freeze the game at every tick. 0 - every blow.
	&"feel/player_hit_gap": 0.6,
	## Engine.time_scale during a hit-stop.
	&"feel/hit_stop_scale": HIT_STOP.SCALE,
	## Longest unbroken freeze, however many hits overlap.
	&"feel/hit_stop_max": 0.2,
	## §8яъ: this many unscaled seconds after a flight's landing what it threw begins no stop and no shake of its own.
	&"feel/flight_rest": 0.5,
	## §9: the gamepad's rumble, 0..1 of its motors and for how long - light for a blow of the hero's that landed,
	## stronger for a shot of the drum, the strongest for a blow on him.
	&"feel/rumble_hit": 0.25,
	&"feel/rumble_hit_sec": 0.08,
	&"feel/rumble_shot": 0.6,
	&"feel/rumble_shot_sec": 0.18,
	&"feel/rumble_hurt": 0.85,
	&"feel/rumble_hurt_sec": 0.25,
}

var _stop_active: bool = false
## The timer that ends the freeze. Only the newest one may restore time.
var _stop_timer: SceneTreeTimer
var _stop_timer_wait: float = 0.0
## Unscaled seconds of the current freeze that passed before `_stop_timer` started.
var _stop_elapsed: float = 0.0
## Runs from a felt blow on the hero for feel/player_hit_gap (ignores the time scale and the pause).
var _hit_gap_timer: SceneTreeTimer
## The rumble running now and its strength.
var _rumble_timer: SceneTreeTimer
var _rumble_power: float = 0.0
## The hero's flight that counts as a dash: its stops and shakes wait for its landing.
var _flight := FLIGHT_FEEL.new()
var _heroes: GroupList


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Register every key now so the debug HUD lists them from the first frame.
	for key in TUNING_DEFAULTS:
		_tuned(key)
	_heroes = GroupList.new(get_tree(), Groups.PLAYER)
	Events.player_dashed.connect(_on_player_dashed)
	Events.player_dash_ended.connect(_on_player_dash_ended)
	Events.enemy_hit.connect(_on_enemy_hit)
	Events.enemy_died.connect(_on_enemy_died)
	Events.player_hit.connect(_on_player_hit)
	Events.hit_stop_requested.connect(_on_hit_stop_requested)
	Events.wall_slammed.connect(_on_wall_slammed)
	Events.drum_fired.connect(_on_drum_fired)


func _exit_tree() -> void:
	# Scene restart or removal in the middle of a freeze must not leave time slowed.
	_end_hit_stop()


## Slows time for `duration` unscaled seconds. A request during a freeze keeps the
## longer remainder instead of adding up, and one freeze never exceeds feel/hit_stop_max.
## In a flight that counts as a dash it waits for the landing.
func request_hit_stop(duration: float) -> void:
	if duration <= 0.0 or not is_inside_tree():
		return
	if _flight.is_flying():
		_flight.keep_stop(duration)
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


## The gamepad in hand rumbles by the knobs `key` (its strength) and `key`_sec; a weaker one never cuts a stronger
## short. Nothing on the keyboard, or with the vibration off in the settings.
func _rumble(key: StringName) -> void:
	var power := clampf(_tuned(key), 0.0, 1.0)
	var sec := _tuned(StringName(String(key) + "_sec"))
	if power <= 0.0 or sec <= 0.0 or not Settings.vibration() or not Settings.is_gamepad() or not is_inside_tree():
		return
	if _rumble_timer != null and _rumble_timer.time_left > 0.0 and _rumble_power > power:
		return
	_rumble_power = power
	_rumble_timer = get_tree().create_timer(sec, true, false, true)
	# The light motor alone for a light one, the heavy one under it for the rest.
	var heavy := 0.0 if key == &"feel/rumble_hit" else power
	Input.start_joy_vibration(Settings.pad, power, heavy, sec)


## A lethal hit reports enemy_hit and then enemy_died; the kill feedback replaces the hit one.
func _is_lethal(enemy: Node3D) -> bool:
	if not is_instance_valid(enemy):
		return false
	var health := enemy.get_node_or_null(^"Health") as Health
	return health != null and health.hp <= 0.0


func _on_enemy_hit(enemy: Actor, hit: HitInfo) -> void:
	if hit.kind == HitInfo.KIND_MELEE:
		_rumble(&"feel/rumble_hit")
	if _is_lethal(enemy):
		return
	if hit.kind != HitInfo.KIND_MELEE:
		return
	# The strong strike (rules §8в.1) and the strike out of a dash (§8г.15) are
	# as heavy as the finisher. By HitInfo's tags, no weapon named: a process that loads FeelDirector first
	# entered the weapons' load cycle at Fists and kept 14 scripts at exit (test_feel alone).
	if hit.tag == HitInfo.TAG_FINISHER or hit.tag == HitInfo.TAG_STRIKE or hit.tag == HitInfo.TAG_DASH_STRIKE:
		request_hit_stop(_tuned(&"feel/finisher_stop"))
		_shake(_tuned(&"feel/finisher_shake"))
	else:
		request_hit_stop(_tuned(&"feel/punch_stop"))
		_shake(_tuned(&"feel/punch_shake"))
	# §8яс.11: a crit adds its own hold; the longer one wins.
	if hit.crit:
		request_hit_stop(Crit.tuned(&"crit/stop"))


func _on_enemy_died(_enemy: Actor, hit: HitInfo) -> void:
	_feel_blow(hit, _tuned(&"feel/kill_stop"), _tuned(&"feel/kill_shake"))


## A death or a wall's blow of `hit`: its `stop` and its `shake` - one of a flight's with its landing (flight_feel.gd).
func _feel_blow(hit: HitInfo, stop: float, shake: float) -> void:
	if _flight.is_flying():
		_flight.keep_stop(stop)
		_flight.keep_shake(shake)
	elif _flight.is_aftermath(hit):
		if _stop_active:
			request_hit_stop(stop)
		_shake(_flight.more_shake(shake))
	else:
		request_hit_stop(stop)
		_shake(shake)


## He flies as in a dash (Hero.flying_as_dash): the stop of the shot that sent him waits for his landing with the rest.
func _on_player_dashed() -> void:
	var hero := _heroes.first() as Hero
	if hero == null or not hero.flying_as_dash:
		return
	_flight.take_off(_stop_timer_wait if _stop_active else 0.0)
	_end_hit_stop()


func _on_player_dash_ended() -> void:
	if not _flight.is_flying() or not is_inside_tree():
		return
	request_hit_stop(_flight.land(get_tree().create_timer(_tuned(&"feel/flight_rest"), true, false, true)))
	_shake(_flight.landing_shake())


## A blow on the hero is felt once per feel/player_hit_gap; blows inside the window still harm,
## flash and sound elsewhere, with no freeze or shake of their own.
func _on_player_hit(_hit: HitInfo) -> void:
	var gap := _tuned(&"feel/player_hit_gap")
	if gap > 0.0 and _hit_gap_timer != null and _hit_gap_timer.time_left > 0.0:
		return
	_hit_gap_timer = get_tree().create_timer(gap, true, false, true) if gap > 0.0 and is_inside_tree() else null
	_rumble(&"feel/rumble_hurt")
	request_hit_stop(_tuned(&"feel/player_hit_stop"))
	_shake(_tuned(&"feel/player_hit_shake"))


func _on_hit_stop_requested(duration_sec: float) -> void:
	request_hit_stop(duration_sec)


## §8яш.1: the wall's blow (both bodies of one flown into another: one freeze, the longer).
func _on_wall_slammed(_enemy: Actor, hit: HitInfo) -> void:
	_feel_blow(hit, _tuned(&"feel/wall_slam_stop"), _tuned(&"feel/wall_slam_shake"))


## A module that fired and a glitch are felt; a misfire and a skipped chamber are only heard.
func _on_drum_fired(result: ShotResult) -> void:
	match result.outcome:
		&"module":
			_rumble(&"feel/rumble_shot")
			request_hit_stop(_tuned(&"feel/drum_stop"))
			_shake(_tuned(&"feel/drum_shake"))
		&"glitch":
			_rumble(&"feel/rumble_shot")
			request_hit_stop(_tuned(&"feel/drum_stop"))
			_shake(_tuned(&"feel/glitch_shake"))
