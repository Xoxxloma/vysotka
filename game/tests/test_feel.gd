extends TestCase

var _feel: FeelDirector
var _shakes: Array[float] = []


func _setup() -> void:
	Engine.time_scale = 1.0
	_feel = FeelDirector.new()
	add_node(_feel)
	_shakes = []
	if not Events.camera_shake_requested.is_connected(_record_shake):
		Events.camera_shake_requested.connect(_record_shake)


# A method, not a lambda stored on the test: a lambda that captures the test would
# keep it alive in a reference cycle and leak at exit.
func _record_shake(trauma: float) -> void:
	_shakes.append(trauma)


## Every test ends here: no listener and no slowed time may leak into the next test.
func _teardown() -> void:
	if Events.camera_shake_requested.is_connected(_record_shake):
		Events.camera_shake_requested.disconnect(_record_shake)
	Engine.time_scale = 1.0


func _shake_total() -> float:
	var total := 0.0
	for trauma in _shakes:
		total += trauma
	return total


func _tuned(key: StringName) -> float:
	if not Tuning.has_key(key):
		failures.append("Tuning key `%s` is not registered by the director" % key)
		return 0.0
	return Tuning.f(key, 0.0)


func _enemy(hp: float) -> Node3D:
	var enemy := Node3D.new()
	var health := Health.new()
	health.name = "Health"
	health.max_hp = hp
	enemy.add_child(health)
	add_node(enemy)
	return enemy


func _hit(kind: StringName) -> HitInfo:
	return HitInfo.make(1.0, kind)


func test_tuning_keys_are_registered_on_ready() -> bool:
	_setup()
	for key: StringName in FeelDirector.TUNING_DEFAULTS:
		check(Tuning.has_key(key), "`%s` is registered in _ready" % key)
	_teardown()
	return true


func test_numbers_come_from_the_rules() -> bool:
	_setup()
	# The Numbers table of the rules; the hit-stops of §8г.15 (task 12: 60 and 100 ms).
	var expected: Dictionary[StringName, float] = {
		&"feel/punch_stop": 0.06, &"feel/punch_shake": 0.15,
		&"feel/kill_stop": 0.09, &"feel/kill_shake": 0.3,
		&"feel/player_hit_stop": 0.12, &"feel/player_hit_shake": 0.5,
		&"feel/finisher_stop": 0.1, &"feel/finisher_shake": 0.35,
		&"feel/throw_hit_stop": 0.1, &"feel/throw_hit_shake": 0.4,
		&"feel/drum_stop": 0.06, &"feel/drum_shake": 0.3, &"feel/glitch_shake": 0.5,
	}
	for key: StringName in expected:
		check(Tuning.has_key(key), "`%s` is registered" % key)
		check_near(Tuning.default_of(key), expected[key], "default of `%s`" % key)
	_teardown()
	return true


func test_punch_stops_time_and_shakes() -> bool:
	_setup()
	Events.enemy_hit.emit(_enemy(50.0), _hit(HitInfo.KIND_MELEE))
	check(_feel.is_hit_stopped(), "a punch that landed starts a hit-stop")
	check_near(Engine.time_scale, _tuned(&"feel/hit_stop_scale"), "time is slowed")
	check_near(_feel.hit_stop_left(), _tuned(&"feel/punch_stop"), "for feel/punch_stop", 0.001)
	check_near(_shake_total(), _tuned(&"feel/punch_shake"), "punch shake")
	await frames(8)
	check(not _feel.is_hit_stopped(), "the stop ends by itself")
	check_near(Engine.time_scale, 1.0, "time is back after the stop")
	_teardown()
	return true


func test_hits_that_are_not_punches_give_no_hit_feedback() -> bool:
	_setup()
	var enemy := _enemy(50.0)
	for kind: StringName in [HitInfo.KIND_THROW, HitInfo.KIND_DRUM, HitInfo.KIND_AREA]:
		Events.enemy_hit.emit(enemy, _hit(kind))
	check(not _feel.is_hit_stopped(), "only a punch has the punch hit-stop")
	check_near(Engine.time_scale, 1.0, "time is untouched")
	check_near(_shake_total(), 0.0, "and no shake")
	_teardown()
	return true


func test_kill_gives_kill_feedback_only() -> bool:
	_setup()
	var enemy := _enemy(1.0)
	var lethal := _hit(HitInfo.KIND_MELEE)
	# The real order: Health emits damaged (enemy_hit) with hp already at 0, then died.
	(enemy.get_node(^"Health") as Health).apply_hit(lethal)
	Events.enemy_hit.emit(enemy, lethal)
	check(not _feel.is_hit_stopped(), "the lethal hit itself gives no feedback")
	Events.enemy_died.emit(enemy, lethal)
	check(_feel.is_hit_stopped(), "the kill starts a hit-stop")
	check_near(_feel.hit_stop_left(), _tuned(&"feel/kill_stop"), "for feel/kill_stop", 0.001)
	check_near(_shake_total(), _tuned(&"feel/kill_shake"), "kill shake is not added to hit shake")
	_teardown()
	return true


func test_any_kill_is_felt() -> bool:
	_setup()
	Events.enemy_died.emit(_enemy(1.0), _hit(HitInfo.KIND_THROW))
	check(_feel.is_hit_stopped(), "an enemy killed by something else than a punch is felt too")
	check_near(_shake_total(), _tuned(&"feel/kill_shake"), "with the kill shake")
	_teardown()
	return true


func test_player_hit_stops_time_and_shakes() -> bool:
	_setup()
	Events.player_hit.emit(_hit(HitInfo.KIND_CONTACT))
	check(_feel.is_hit_stopped(), "damage to the player stops time")
	check_near(_feel.hit_stop_left(), _tuned(&"feel/player_hit_stop"), "for feel/player_hit_stop", 0.001)
	check_near(_shake_total(), _tuned(&"feel/player_hit_shake"), "player hit shake")
	_teardown()
	return true


## Blows on the hero `every` frames apart, `count` of them: [the freezes begun, the shakes asked for].
func _blows(count: int, every: int) -> Array[int]:
	var stops := 0
	var shakes := _shakes.size()
	for i in count:
		var was := _feel.is_hit_stopped()
		Events.player_hit.emit(_hit(HitInfo.KIND_AREA))
		if _feel.is_hit_stopped() and not was:
			stops += 1
		await frames(every)
	return [stops, _shakes.size() - shakes]


## Task 51.3b (the author on build task-50: the welder's beam «ещё и замедляет» - a
## freeze at each of its ticks; the lead's rule): a blow on the hero is felt no more
## often than once in feel/player_hit_gap 0.6 s of the wall's clock; 0 - every blow.
## Red before: ten blows 0.1 s apart froze time ten times.
func test_a_blow_on_the_hero_is_felt_once_in_the_gap() -> bool:
	_setup()
	check(Tuning.has_key(&"feel/player_hit_gap"), "51.3b feel/player_hit_gap registered (F1)")
	check_near(Tuning.default_of(&"feel/player_hit_gap"), 0.6, "0.6 s by default")
	# Ten blows 0.1 s apart (a second of the beam): the freezes of 0 s and 0.6 s.
	var beam := await _blows(10, 6)
	check_eq(beam, [2, 2] as Array[int], "51.3b ten blows 0.1 s apart: a freeze and a shake a window of 0.6 s - two in the second, not ten")
	await frames(60)
	check(not _feel.is_hit_stopped(), "control: time runs")
	# Two blows a second apart: each felt, as before.
	var apart := await _blows(2, 60)
	check_eq(apart, [2, 2] as Array[int], "51.3b two blows 1 s apart: both felt")
	# The window is the wall's: it runs out inside a slowed second too (the freeze does not stretch it).
	await frames(60)
	Events.player_hit.emit(_hit(HitInfo.KIND_AREA))
	Engine.time_scale = 0.05
	await frames(40)
	Engine.time_scale = 1.0
	var was := _shakes.size()
	Events.player_hit.emit(_hit(HitInfo.KIND_AREA))
	check_eq(_shakes.size() - was, 1, "51.3b 0.67 s of the wall's clock at time x0.05: the window over")
	await frames(60)
	# The knob at 0: every blow, as before task 51.
	Tuning.add_modifier(&"test_feel", &"feel/player_hit_gap", Tuning.Op.SET, 0.0)
	var every := await _blows(10, 12)
	Tuning.remove_modifiers(&"test_feel")
	check_eq(every, [10, 10] as Array[int], "feel/player_hit_gap 0: ten blows 0.2 s apart - ten freezes, ten shakes")
	_teardown()
	return true


func test_overlapping_stops_keep_the_longer_remainder() -> bool:
	_setup()
	# Tests run at a fixed 60 fps: one process frame is 1/60 s of unscaled time.
	_feel.request_hit_stop(0.1)
	await frames(2)
	_feel.request_hit_stop(0.05)
	check_near(_feel.hit_stop_left(), 0.1 - 2.0 / 60.0, "a shorter second stop changes nothing", 0.02)
	await frames(2)
	check(_feel.is_hit_stopped(), "the first stop is not cut short")
	await frames(4)
	check(not _feel.is_hit_stopped(), "and not extended: 0.1 s in total")
	check_near(Engine.time_scale, 1.0, "time is back to 1")

	_feel.request_hit_stop(0.05)
	await frames(1)
	_feel.request_hit_stop(0.1)
	check_near(_feel.hit_stop_left(), 0.1, "a longer second stop takes over, it is not added on top", 0.001)
	await frames(4)
	check(_feel.is_hit_stopped(), "the old shorter timer does not end the longer stop")
	await frames(4)
	check(not _feel.is_hit_stopped(), "the longer stop ends on time")
	_teardown()
	return true


func test_hit_stop_cannot_be_extended_forever() -> bool:
	_setup()
	var longest := _tuned(&"feel/hit_stop_max")
	var frames_stopped := 0
	# A new 50 ms stop every frame.
	for i in 120:
		_feel.request_hit_stop(0.05)
		await frames(1)
		if not _feel.is_hit_stopped():
			break
		frames_stopped += 1
	check(frames_stopped < 120, "a stream of hits still lets time go")
	check(frames_stopped / 60.0 <= longest + 2.0 / 60.0, "the freeze is capped by feel/hit_stop_max (%d frames)" % frames_stopped)
	check_near(Engine.time_scale, 1.0, "time is back to 1")
	_teardown()
	return true


func test_time_returns_when_the_director_is_removed() -> bool:
	_setup()
	_feel.request_hit_stop(0.1)
	check(Engine.time_scale < 1.0, "time is slowed")
	_feel.free()
	check_near(Engine.time_scale, 1.0, "removing the director restores time")
	await frames(10)
	check_near(Engine.time_scale, 1.0, "the orphaned timer changes nothing")
	_teardown()
	return true


func test_requested_hit_stop_ends_while_time_is_slowed() -> bool:
	_setup()
	Events.hit_stop_requested.emit(0.05)
	check(Engine.time_scale < 1.0, "hit_stop_requested slows time")
	check_near(_feel.hit_stop_left(), 0.05, "for the requested duration", 0.001)
	# Game time barely moves while slowed; the timer must ignore the time scale.
	var waited := 0
	while _feel.is_hit_stopped() and waited < 60:
		await frames(1)
		waited += 1
	check_near(Engine.time_scale, 1.0, "time returns on its own")
	check(waited >= 3 and waited <= 5, "after about 0.05 s of unscaled time (%d frames)" % waited)
	_teardown()
	return true


func test_finisher_is_heavier_than_a_punch() -> bool:
	_setup()
	var finisher := _hit(HitInfo.KIND_MELEE)
	finisher.tag = Fists.FINISHER_TAG
	Events.enemy_hit.emit(_enemy(50.0), finisher)
	check_near(_feel.hit_stop_left(), _tuned(&"feel/finisher_stop"), "the third punch stops time for feel/finisher_stop", 0.001)
	check_near(_shake_total(), _tuned(&"feel/finisher_shake"), "and shakes with feel/finisher_shake")
	check(_tuned(&"feel/finisher_stop") > _tuned(&"feel/punch_stop"), "longer than a punch")
	check(_tuned(&"feel/finisher_shake") > _tuned(&"feel/punch_shake"), "and harder")
	_teardown()
	return true


## Rules §8г.15: the strike out of a dash and the strong strike are heavy blows too.
func test_the_strike_out_of_a_dash_and_the_strong_strike_are_heavy() -> bool:
	for tag: StringName in [Fists.DASH_STRIKE_TAG, Strike.TAG]:
		_setup()
		var blow := _hit(HitInfo.KIND_MELEE)
		blow.tag = tag
		var shaken := _shake_total()
		Events.enemy_hit.emit(_enemy(50.0), blow)
		check_near(_feel.hit_stop_left(), _tuned(&"feel/finisher_stop"), "§8г.15 %s stops time for feel/finisher_stop" % tag, 0.001)
		check_near(_shake_total() - shaken, _tuned(&"feel/finisher_shake"), "§8г.15 %s shakes as the finisher" % tag)
		_teardown()
		# The director of this round goes, or the next round hears two.
		_feel.queue_free()
		await frames(1)
	return true


func test_throw_hit_is_the_heaviest() -> bool:
	_setup()
	var victim := _enemy(50.0)
	Events.throw_hit.emit(victim, _enemy(50.0))
	check_near(_feel.hit_stop_left(), _tuned(&"feel/throw_hit_stop"), "a thrown body landing on another stops time", 0.001)
	check_near(_shake_total(), _tuned(&"feel/throw_hit_shake"), "and shakes")
	# The hit itself is a throw, not a punch: it adds nothing of its own.
	Events.enemy_hit.emit(victim, _hit(HitInfo.KIND_THROW))
	check_near(_shake_total(), _tuned(&"feel/throw_hit_shake"), "the hit event of the same blow adds no second shake")
	check(_tuned(&"feel/throw_hit_shake") > _tuned(&"feel/punch_shake"), "heavier than a punch")
	_teardown()
	return true


func test_drum_shot_and_glitch_are_felt() -> bool:
	_setup()
	Events.drum_fired.emit({"outcome": &"module", "module": &"wave", "chamber": 0})
	check_near(_feel.hit_stop_left(), _tuned(&"feel/drum_stop"), "a module stops time for feel/drum_stop", 0.001)
	check_near(_shake_total(), _tuned(&"feel/drum_shake"), "and shakes with feel/drum_shake")
	await frames(8)
	_shakes.clear()
	Events.drum_fired.emit({"outcome": &"glitch", "module": &"", "chamber": 6, "tier": 0})
	check(_feel.is_hit_stopped(), "a glitch stops time too")
	check_near(_shake_total(), _tuned(&"feel/glitch_shake"), "and shakes with feel/glitch_shake")
	await frames(8)
	_shakes.clear()
	Events.drum_fired.emit({"outcome": &"misfire", "module": &"", "chamber": 1})
	Events.drum_fired.emit({"outcome": &"skip", "module": &"", "chamber": 2})
	check(not _feel.is_hit_stopped(), "a misfire and a skip stop nothing")
	check_near(_shake_total(), 0.0, "and shake nothing")
	_teardown()
	return true
