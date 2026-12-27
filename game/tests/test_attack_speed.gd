## §8ящ.7: the attack's speed is the whole attack's - what quickens the series («Рефлекс Палова», «Сервопривод»,
## «Тактовая частота», «Сопло Кораблева») quickens the strong strike by the same share: its windup and its pause.
## «Разгон» is the pause after the third punch alone. The hero's clip keeps the strike's tempo.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const SOURCE := &"test_attack_speed"
const AHEAD := Vector3(0.0, 0.0, -1.0)
const TICK := 1.0 / 60.0
## The ticks a measured time may be over: the tick it starts in and the one it is seen in.
const SLACK := 2.0 * TICK
## Longer than any strike with its pause.
const TICKS_MAX := 180
## The strike's times with nothing taken: its own knobs'.
const WINDUP: float = Strike.TUNING[&"strike/windup"]
const PAUSE: float = Strike.TUNING[&"strike/solo_cooldown"]

var _player: Player
var _strike: Strike
var _fists: Fists
var _controller: DrumController


func cleanup() -> void:
	Upgrades.clear()
	MetaPerks.clear()
	Tuning.remove_modifiers(SOURCE)
	super()


## The hero alone with the loop's drum in a fight, as a scene lays them.
func _stage() -> void:
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_player.set_aim_override(AHEAD)
	_strike = _player.strike
	_fists = _player.fists
	var holder := Node.new()
	add_node(holder)
	_controller = Stage.add_drum(holder, _player).drum
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	_controller.setup(rng)
	_controller.combat_active = true
	await physics_frames(2)


## One strong strike in the game: seconds from the press to its blow, from the blow till the next may start.
func _strike_times() -> Vector2:
	var blow_at: Array[int] = []
	_strike.struck.connect(func(_hits: int, _kills: int) -> void: blow_at.append(Engine.get_physics_frames()), CONNECT_ONE_SHOT)
	var from := Engine.get_physics_frames()
	check(_strike.try_strike(), "control: the strike starts")
	for i in TICKS_MAX:
		await physics_frames(1)
		if not blow_at.is_empty() and _strike.is_ready():
			break
	if blow_at.is_empty():
		check(false, "control: the blow comes out")
		return Vector2.ZERO
	return Vector2(blow_at[0] - from, Engine.get_physics_frames() - blow_at[0]) * TICK


## Seconds from a first punch of a series till the next may start.
func _punch_time() -> float:
	await seconds(1.0)
	check(_fists.try_swing(), "control: a punch")
	var ticks := 0
	while not _fists.is_ready_to_swing() and ticks < TICKS_MAX:
		await physics_frames(1)
		ticks += 1
	return ticks * TICK


## The series and the strong strike both `tempo` times faster than with nothing taken.
func _check_tempo(tempo: float, what: String) -> void:
	var punch := await _punch_time()
	check_near(punch, Fists.TUNING[&"fists/interval"] / tempo, "%s: the next punch ÷ %.2f" % [what, tempo], SLACK)
	await seconds(1.0)
	var times := await _strike_times()
	check_near(times.x, WINDUP / tempo, "%s: the strike's windup ÷ %.2f" % [what, tempo], SLACK)
	check_near(times.y, PAUSE / tempo, "%s: the strike's pause ÷ %.2f" % [what, tempo], SLACK)


func test_the_reflex_quickens_the_strike_as_the_series() -> bool:
	await _stage()
	await _check_tempo(1.0, "nothing taken")
	for level: int in [1, 3]:
		Upgrades.apply({&"reflex": level})
		await _check_tempo(Upgrades.powered(&"upgrade/reflex", {&"reflex": level}), "«Рефлекс Палова» %d" % level)
	Upgrades.clear()
	await _check_tempo(1.0, "taken off")
	return true


## «Сервопривод» times «Рефлекс Палова»; «Пневмоудар»'s seconds off the pause first, the share of what is left.
func test_the_servo_and_the_pneumo_on_one_pause() -> bool:
	await _stage()
	MetaStore.set_steps(&"servo", 3)
	MetaPerks.apply()
	var servo := 1.0 + 3.0 * MetaPerks.TUNING[&"meta/servo/speed"]
	await _check_tempo(servo, "«Сервопривод» 3")
	MetaStore.set_steps(&"pneumo", 2)
	MetaPerks.apply()
	Upgrades.apply({&"reflex": 3})
	var tempo := servo * Upgrades.powered(&"upgrade/reflex", {&"reflex": 3})
	await seconds(1.0)
	var times := await _strike_times()
	check_near(times.y, (PAUSE - 2.0 * MetaPerks.TUNING[&"meta/pneumo/pause"]) / tempo, "«Пневмоудар» 2 first, then the speed", SLACK)
	return true


## «Тактовая частота» goes with the psychosis, in the fight: up with it, down with it.
func test_the_clock_quickens_the_strike_by_the_psychosis_now() -> bool:
	await _stage()
	MetaStore.set_steps(&"clock", 3)
	MetaPerks.apply()
	var floor_now := _controller.psychosis_total() - _controller.psychosis_over_floor()
	_controller.set_psychosis_total(floor_now)
	await physics_frames(2)
	check_near(_strike.windup(), WINDUP, "on the floor: as ever", 0.0001)
	_controller.set_psychosis_total(floor_now + 30.0)
	await physics_frames(2)
	var tempo := Fists.TUNING[&"fists/interval"] / _fists.tune(&"fists/interval")
	check(tempo > 1.05, "control: 30 over the floor quickens the series (÷ %.2f)" % tempo)
	check_near(_strike.windup(), WINDUP / tempo, "the windup by the same share", 0.0001)
	var pause := (await _strike_times()).y
	check_near(pause, PAUSE / tempo, "and the pause", SLACK)
	_controller.set_psychosis_total(floor_now)
	await physics_frames(2)
	check_near(_strike.windup(), WINDUP, "back on the floor: as ever", 0.0001)
	return true


## «Сопло Кораблева»: its seconds after a dash, then the tempo as before.
func test_the_nozzle_quickens_the_strike_for_its_seconds() -> bool:
	await _stage()
	_controller.install(1, &"nozzle")
	Events.player_dashed.emit()
	var tempo := Fists.TUNING[&"fists/interval"] / _fists.tune(&"fists/interval")
	check(tempo > 1.1, "control: after a dash the series is faster (÷ %.2f)" % tempo)
	var times := await _strike_times()
	check_near(times.x, WINDUP / tempo, "after a dash: the windup", SLACK)
	check_near(times.y, PAUSE / tempo, "and the pause", SLACK)
	await seconds(3.0)
	times = await _strike_times()
	check_near(times.x, WINDUP, "its seconds over: the windup as before", SLACK)
	check_near(times.y, PAUSE, "the pause as before", SLACK)
	return true


func test_razgon_is_the_third_punch_s_pause_alone() -> bool:
	await _stage()
	Upgrades.apply({&"windup": 3})
	var times := await _strike_times()
	check_near(times.x, WINDUP, "«Разгон»: the strike's windup as ever", SLACK)
	check_near(times.y, PAUSE, "and its pause", SLACK)
	return true


## The hero's clip of the strong strike is as many times shorter as the strike.
func test_the_strike_s_clip_keeps_the_tempo() -> bool:
	await _stage()
	var look := _player.get_node(^"Look") as HeroLook
	check(look.has_model(), "control: the hero's model is in")
	var plain := await _clip_frames(look)
	Upgrades.apply({&"reflex": 3})
	await seconds(1.0)
	var quick := await _clip_frames(look)
	var tempo := Upgrades.powered(&"upgrade/reflex", {&"reflex": 3})
	check_near(float(plain) / float(maxi(quick, 1)), tempo, "the clip ÷ %.2f: %d frames, %d" % [tempo, plain, quick], 0.2)
	return true


## Frames the strike's action plays, from the press to its end.
func _clip_frames(look: HeroLook) -> int:
	check(_strike.try_strike(), "control: the strike starts")
	var count := 0
	for i in 120:
		await frames(1)
		if look.current_action().is_empty():
			break
		count += 1
	return count


## The card's line names both.
func test_the_reflex_s_line_names_the_strike() -> bool:
	Upgrades.apply({&"reflex": 1})
	var more := Strings.percent(Upgrades.powered(&"upgrade/reflex", {&"reflex": 1}) - 1.0)
	check(Upgrades.line(&"reflex").contains("сильный удар") and Upgrades.line(&"reflex").contains(str(more)), Upgrades.line(&"reflex"))
	return true
