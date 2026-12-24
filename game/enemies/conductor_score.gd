## The Conductor on his podium: the phrase he conducts - waves of the strings, fanfares of the brass, the timpani -
## and his three pairs of batons. A pair put out plays no more till the phrase ends: its warnings and its waves go.
## No class_name: preload("res://enemies/conductor_score.gd").
extends RefCounted

## §8ц.2: the attack the house remembered begins.
signal recalled

const BLOWS := preload("res://enemies/conductor_blows.gd")
const STEPS := preload("res://enemies/conductor_steps.gd")
const LOOK := preload("res://art/conductor_look.gd")
const ARC := preload("res://enemies/arc_wave.gd")
const SHUFFLE := preload("res://core/shuffle.gd")

const WAVE := &"conductor_wave"
const FANFARE := &"conductor_fanfare"
const TIMPANI := &"conductor_timpani"
## Each attack's pair of batons (LOOK's: the strings on top, the brass, the drums below).
const PAIR_OF: Dictionary[StringName, int] = {WAVE: LOOK.ARMS.TOP, FANFARE: LOOK.ARMS.MIDDLE, TIMPANI: LOOK.ARMS.BOTTOM}
const PAIRS := LOOK.PAIRS
## The podium's round (PalaceRooms.PODIUM_RADIUS): a wave starts from its edge.
const PODIUM_RADIUS := 1.3
## A bag of the phrase: each attack so many times.
const BAG: Dictionary[StringName, int] = {WAVE: 2, TIMPANI: 2, FANFARE: 2}

const LAST_PHASE := 3
## From phase 2 an attack may bring a second: [the first, the second, the knob of the time between their warnings].
const DOUBLES: Array[Array] = [
	[TIMPANI, WAVE, &"conductor/wave_after_timpani"], [WAVE, WAVE, &"conductor/wave_after_wave"],
	[WAVE, TIMPANI, &"conductor/timpani_after_wave"],
]

## The pairs that burn: they go out from the top down.
var lit: int = PAIRS
## The half of the stage the last wave went over: -1 west, +1 east; 0 none yet.
var half: int = 0
## The attacks begun in this phrase, in their order (the tests').
var played: Array[StringName] = []
## §8ц.2: the attack he begins with as soon as he may (a fanfare - the hero near), once; &"" none.
var remembered: StringName = &""

var _body: Enemy
var _steps: STEPS
var _blows: BLOWS
var _look: LOOK
var _rng: RandomNumberGenerator
var _phase: int = 1
var _to_come: int = 0
## The second attack of a double on its way; &"" none.
var _second: StringName = &""
var _bag: Array[StringName] = []
var _last: StringName = &""
var _wait: float = 0.0
## The pose shown its blow in this time; then his arms beat the time again.
var _pose_left: float = 0.0
var _pose_struck: bool = true
var _waves: Array[ARC] = []


func _init(body: Enemy, steps: STEPS, blows: BLOWS, look: LOOK, rng: RandomNumberGenerator) -> void:
	_body = body
	_steps = steps
	_blows = blows
	_look = look
	_rng = rng
	_blows.landed.connect(_on_landed)


## A phrase of `phase` of `count` attacks begins, every pair burning.
func begin(count: int, phase: int) -> void:
	_phase = phase
	_second = &""
	lit = PAIRS
	played.clear()
	_to_come = count
	_bag.clear()
	_last = &""
	half = 0
	_pose_struck = true
	_pose_left = 0.0
	_wait = _body.tune(&"conductor/first_sec")
	_look.set_pairs(lit)
	_look.set_conducting(true)


## Played to its end: every blow landed.
func is_over() -> bool:
	return _to_come <= 0 and _wait <= 0.0 and not _blows.is_busy()


## The phrase broken off: what is warned of and what rolls goes.
func drop() -> void:
	_to_come = 0
	_blows.cancel()
	_free_waves()


## A punch: the next pair from the top goes out, its attacks with it; the pair, -1 when none burned.
func put_out() -> int:
	if lit <= 0:
		return -1
	var pair := PAIRS - lit
	lit -= 1
	_look.set_pairs(lit)
	_blows.cancel_pair(pair)
	if _last != &"" and PAIR_OF[_last] == pair:
		_pose_struck = true
		_pose_left = 0.0
	if pair == PAIR_OF[WAVE]:
		_free_waves()
	return pair


func burns(attack: StringName) -> bool:
	return PAIR_OF[attack] >= PAIRS - lit


func tick(delta: float) -> void:
	_wait -= delta
	_tick_pose(delta)
	if _wait > 0.0 or _to_come <= 0:
		return
	var follows := _second != &""
	if follows and not burns(_second):
		# Its pair is out: no other in its place at a double's short time.
		_second = &""
		_wait = _gap()
		return
	_to_come -= 1
	_play(_second if follows else _pick())
	_second = &""
	if _phase >= 2 and not follows and _to_come > 0 and _rng.randf() < _body.tune(&"conductor/double_share"):
		_double()


## The time to the next attack from this one's warning.
func _gap() -> float:
	var gap := _rng.randf_range(_body.tune(&"conductor/gap_min"), _body.tune(&"conductor/gap_max"))
	return gap / _body.tune(&"conductor/tempo_final") if _phase >= LAST_PHASE else gap


## The attack begun brings a second one, its pair burning, at its own time after it.
func _double() -> void:
	var rows := DOUBLES.filter(func(pair: Array) -> bool: return pair[0] == _last and burns(pair[1] as StringName))
	if rows.is_empty():
		return
	var row: Array = rows[_rng.randi_range(0, rows.size() - 1)]
	_second = row[1]
	_wait = _body.tune(row[2] as StringName)


func _tick_pose(delta: float) -> void:
	_pose_left -= delta
	if _pose_left > 0.0:
		return
	if _pose_struck:
		_look.rest()
		_body.face(Vector3.BACK)
		_pose_left = INF
		return
	_pose_struck = true
	_pose_left = _body.tune(&"conductor/strike_sec")
	_look.strike(_pose_left)


## The bag's next attack he may play now; the remembered one before any.
func _pick() -> StringName:
	if remembered != &"" and _may(remembered):
		if _bag.is_empty():
			_bag = SHUFFLE.bag_from(remembered, BAG, _last, _rng)
		_bag.erase(remembered)
		return remembered
	for _try in 2:
		for index in _bag.size():
			if _may(_bag[index]):
				var out := _bag[index]
				_bag.remove_at(index)
				return out
		_bag.append_array(SHUFFLE.bag(BAG, _last, _rng))
	return TIMPANI


## Its pair burns; a fanfare to a hero near the podium only, never twice running.
func _may(attack: StringName) -> bool:
	if not burns(attack):
		return false
	if attack != FANFARE:
		return true
	return _last != FANFARE and _steps.podium.distance_to(Flat.of(_body.target.global_position)) <= _body.tune(&"conductor/fanfare_near")


func _play(attack: StringName) -> void:
	_last = attack
	played.append(attack)
	if attack == remembered:
		remembered = &""
		recalled.emit()
	_wait = _gap()
	match attack:
		WAVE:
			half = _next_half()
			_warn_wave()
		FANFARE:
			_warn_fanfare()
			_wait = maxf(_wait, _body.tune(&"conductor/fanfare_warn") + _body.tune(&"conductor/fanfare_after"))
		TIMPANI:
			_warn_timpani()


## A warning the last phase shortens.
func _warn_sec(key: StringName) -> float:
	return _body.tune(StringName("%s_final" % key) if _phase >= LAST_PHASE else key)


func _pose(kind: LOOK.Pose, warn: float, side: int = 0) -> void:
	_look.pose(kind, warn, side)
	_pose_left = warn
	_pose_struck = false


## The hero's half first, then the other one each time.
func _next_half() -> int:
	if half != 0:
		return -half
	return 1 if _body.target.global_position.x >= _steps.podium.x else -1


## He faces the hall, so the wave rolls from the hand he drew aside: his left one is the east.
func _warn_wave() -> void:
	var warn := _warn_sec(&"conductor/wave_warn")
	var blow := BLOWS.Blow.new(WAVE, BlowArea.sector(_steps.podium, Vector3.RIGHT * half, 180.0, _body.tune(&"conductor/wave_m")), warn, 0.0)
	blow.pair = PAIR_OF[WAVE]
	blow.sound = &"conductor_wave"
	_blows.add(blow)
	_body.face(Vector3.BACK)
	_pose(LOOK.Pose.WAVE, warn, -half)
	Events.sfx.emit(&"conductor_wave_windup", _steps.podium)


## At the hero, its way set as its red comes.
func _warn_fanfare() -> void:
	var warn := _body.tune(&"conductor/fanfare_warn")
	var way := _body.direction_to_target()
	var area := BlowArea.sector(_steps.podium, way, _body.tune(&"conductor/fanfare_deg"), _body.tune(&"conductor/fanfare_m"))
	var blow := BLOWS.Blow.new(FANFARE, area, warn, _body.tune(&"conductor/fanfare_damage"))
	blow.pair = PAIR_OF[FANFARE]
	blow.push = _body.tune(&"conductor/fanfare_push")
	blow.sound = &"conductor_brass"
	_blows.add(blow)
	_body.face(way)
	_pose(LOOK.Pose.FANFARE, warn)
	Events.sfx.emit(&"conductor_brass_windup", _steps.podium)


## Under the hero, then the ring round it: where it has struck is safe.
func _warn_timpani() -> void:
	var warn := _warn_sec(&"conductor/timpani_warn")
	var at := Flat.of(_body.target.global_position)
	var near := _body.tune(&"conductor/timpani_in_m")
	var damage := _body.tune(&"conductor/timpani_damage")
	var inner := BLOWS.Blow.new(TIMPANI, BlowArea.circle(at, near), warn, damage)
	inner.sound = &"conductor_timpani_in"
	var outer := BLOWS.Blow.new(TIMPANI, BlowArea.ring(at, near, _body.tune(&"conductor/timpani_out_m")), _body.tune(&"conductor/timpani_gap"), damage)
	outer.wait = warn
	outer.sound = &"conductor_timpani_out"
	for blow: BLOWS.Blow in [inner, outer]:
		blow.pair = PAIR_OF[TIMPANI]
		_blows.add(blow)
	_pose(LOOK.Pose.TIMPANI, warn)
	Events.sfx.emit(&"conductor_timpani_roll", at)


## A wave's warning over: it rolls out from the podium over its half.
func _on_landed(blow: BLOWS.Blow) -> void:
	if blow.tag != WAVE:
		return
	var wave := ARC.new()
	wave.tag = WAVE
	wave.start = PODIUM_RADIUS
	wave.setup(
		_body, blow.area.centre, blow.area.way, rad_to_deg(blow.area.half) * 2.0, _body.tune(&"conductor/wave_speed"),
		blow.area.outer, _body.tune(&"conductor/wave_width"), _body.tune(&"conductor/wave_damage"), _body.target,
	)
	_waves = _waves.filter(func(old: Variant) -> bool: return is_instance_valid(old))
	_waves.append(wave)
	_body.add_sibling(wave)


func _free_waves() -> void:
	for wave: Variant in _waves:
		if is_instance_valid(wave):
			(wave as Node).queue_free()
	_waves.clear()
