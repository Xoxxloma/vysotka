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


func test_melee_hit_stops_time_and_shakes() -> bool:
	_setup()
	Events.enemy_hit.emit(_enemy(5.0), _hit(HitInfo.KIND_MELEE))
	check(_feel.is_hit_stopped(), "a melee hit starts a hit-stop")
	check_near(Engine.time_scale, _tuned(&"feel/hit_stop_scale"), "time is slowed")
	check_near(_shake_total(), _tuned(&"feel/melee_hit_shake"), "melee hit shake")
	await frames(8)
	check(not _feel.is_hit_stopped(), "the stop ends by itself")
	check_near(Engine.time_scale, 1.0, "time is back after the stop")
	_teardown()
	return true


func test_bullet_hit_never_stops_time() -> bool:
	_setup()
	var enemy := _enemy(5.0)
	Events.enemy_hit.emit(enemy, _hit(HitInfo.KIND_BULLET))
	Events.enemy_died.emit(enemy, _hit(HitInfo.KIND_BULLET))
	check(not _feel.is_hit_stopped(), "bullets do not hit-stop")
	check_near(Engine.time_scale, 1.0, "time is untouched")
	var expected := _tuned(&"feel/bullet_hit_shake") + _tuned(&"feel/bullet_kill_shake")
	check_near(_shake_total(), expected, "bullet shake follows its keys")
	_teardown()
	return true


func test_melee_kill_gives_kill_feedback_only() -> bool:
	_setup()
	var enemy := _enemy(1.0)
	var lethal := _hit(HitInfo.KIND_MELEE)
	# The real order: Health emits damaged (enemy_hit) with hp already at 0, then died.
	(enemy.get_node(^"Health") as Health).apply_hit(lethal)
	Events.enemy_hit.emit(enemy, lethal)
	check(not _feel.is_hit_stopped(), "the lethal hit itself gives no feedback")
	Events.enemy_died.emit(enemy, lethal)
	check(_feel.is_hit_stopped(), "the kill starts a hit-stop")
	check_near(_shake_total(), _tuned(&"feel/melee_kill_shake"), "kill shake is not added to hit shake")
	_teardown()
	return true


func test_player_hit_and_shot() -> bool:
	_setup()
	Events.player_shot.emit(Vector3.ZERO, Vector3.FORWARD)
	check_near(_shake_total(), _tuned(&"feel/shot_shake"), "a shot shakes a little")
	check(not _feel.is_hit_stopped(), "a shot does not stop time")
	_shakes.clear()
	Events.player_hit.emit(_hit(HitInfo.KIND_CONTACT))
	check(_feel.is_hit_stopped(), "damage to the player stops time")
	check_near(_shake_total(), _tuned(&"feel/player_hit_shake"), "player hit shake")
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


func test_hunt_call_interrupt_and_arrival() -> bool:
	_setup()
	Tuning.remove_modifiers(&"test")
	var speaker := Node3D.new()
	add_node(speaker)

	Events.hunt_call_started.emit(speaker, 3.0)
	Events.hunt_level_changed.emit(0.5)
	Events.hunt_stopped.emit()
	check(not _feel.is_hit_stopped(), "a call, a level and a stop give no hit-stop")
	check_near(_shake_total(), 0.0, "and no shake")

	Events.hunt_call_interrupted.emit(speaker)
	var stop := _tuned(&"feel/hunt_interrupt_stop")
	check(stop > 0.0 and stop <= _tuned(&"feel/melee_hit_stop"), "the default interrupt stop is not longer than a melee hit")
	check(_feel.is_hit_stopped(), "shooting the speaker stops time for a moment")
	check_near(_feel.hit_stop_left(), stop, "for feel/hunt_interrupt_stop", 0.001)
	check_near(_shake_total(), _tuned(&"feel/hunt_interrupt_shake"), "and shakes by feel/hunt_interrupt_shake")
	await frames(8)
	check(not _feel.is_hit_stopped(), "the stop ends by itself")

	_shakes.clear()
	Events.hunt_reinforcements_called.emit(speaker, 4)
	check(not _feel.is_hit_stopped(), "arriving reinforcements do not stop time")
	check_near(_shake_total(), _tuned(&"feel/hunt_arrive_shake"), "they shake by feel/hunt_arrive_shake")

	Tuning.add_modifier(&"test", &"feel/hunt_interrupt_stop", Tuning.Op.SET, 0.15)
	Events.hunt_call_interrupted.emit(speaker)
	check_near(_feel.hit_stop_left(), _tuned(&"feel/melee_hit_stop"), "a longer setting is cut to a melee hit's stop", 0.001)
	Tuning.remove_modifiers(&"test")
	await frames(8)
	_teardown()
	return true


func test_waking_hall_shakes_a_little() -> bool:
	_setup()
	var waves := WaveDirector.new()
	add_node(waves)
	_feel.bind_waves(waves)
	waves.garrison_woken.emit(1)
	check(_tuned(&"feel/hall_wake_shake") > 0.0, "the default wake shake is not zero")
	check_near(_shake_total(), _tuned(&"feel/hall_wake_shake"), "a waking hall shakes by feel/hall_wake_shake")
	check(not _feel.is_hit_stopped(), "and does not stop time")
	_teardown()
	return true


## A weak slab as the SlabWatch sees it.
class SlabStub:
	extends Node3D

	var hits: int = 0
	var broken: bool = false

	func hits_taken() -> int:
		return hits

	func is_broken() -> bool:
		return broken


func test_lift_doors_shake_by_who_is_inside() -> bool:
	_setup()
	var lift := Node3D.new()
	add_node(lift)
	Events.exit_lift_called.emit(lift, 8.0)
	Events.exit_lift_left.emit(lift)
	Events.exit_cargo_changed.emit(3)
	check_near(_shake_total(), 0.0, "a call, a lift leaving and a head count shake nothing")
	Events.exit_lift_opened.emit(lift, 0)
	check(_tuned(&"feel/lift_open_shake") > 0.0, "the default doors shake is not zero")
	check_near(_shake_total(), _tuned(&"feel/lift_open_shake"), "empty doors shake by feel/lift_open_shake")
	_shakes.clear()
	Events.exit_lift_opened.emit(lift, 2)
	check(_tuned(&"feel/lift_cargo_shake") > _tuned(&"feel/lift_open_shake"), "people in the cabin shake harder by default")
	check_near(_shake_total(), _tuned(&"feel/lift_cargo_shake"), "a cabin with people shakes by feel/lift_cargo_shake only")
	check(not _feel.is_hit_stopped(), "doors never stop time")
	_teardown()
	return true


func test_weak_slab_crack_and_break() -> bool:
	_setup()
	var slab := SlabStub.new()
	slab.add_to_group(SlabWatch.GROUP)
	add_node(slab)
	Events.player_shot.emit(Vector3.ZERO, Vector3.FORWARD)
	check_near(_shake_total(), _tuned(&"feel/shot_shake"), "a shot that hits no slab shakes like any shot")
	_shakes.clear()
	slab.hits = 1
	Events.player_shot.emit(Vector3.ZERO, Vector3.FORWARD)
	check(_tuned(&"feel/slab_crack_shake") > 0.0, "the default crack shake is not zero")
	check_near(_shake_total(), _tuned(&"feel/shot_shake") + _tuned(&"feel/slab_crack_shake"), "a bullet in the slab adds feel/slab_crack_shake")
	check(not _feel.is_hit_stopped(), "a crack does not stop time")
	_shakes.clear()
	slab.hits = 2
	slab.broken = true
	Events.player_shot.emit(Vector3.ZERO, Vector3.FORWARD)
	check_near(_shake_total(), _tuned(&"feel/shot_shake"), "the breaking bullet is not a crack")
	_shakes.clear()
	Events.exit_slab_broken.emit(slab)
	check(_feel.is_hit_stopped(), "the slab giving way stops time for a moment")
	check_near(_feel.hit_stop_left(), _tuned(&"feel/slab_break_stop"), "for feel/slab_break_stop", 0.001)
	check_near(_shake_total(), _tuned(&"feel/slab_break_shake"), "and shakes by feel/slab_break_shake")
	await frames(10)
	check(not _feel.is_hit_stopped(), "the stop ends by itself")
	_teardown()
	return true


func test_carrier_death_is_felt_whatever_killed_it() -> bool:
	_setup()
	var carrier := _enemy(4.0)
	Events.carrier_died.emit(carrier, Vector3.ZERO)
	check(_feel.is_hit_stopped(), "a dead carrier stops time")
	check_near(_feel.hit_stop_left(), _tuned(&"feel/carrier_kill_stop"), "for feel/carrier_kill_stop", 0.001)
	check_near(_shake_total(), _tuned(&"feel/carrier_kill_shake"), "and shakes by feel/carrier_kill_shake")
	check(_tuned(&"feel/carrier_kill_stop") > _tuned(&"feel/melee_kill_stop"), "longer than an ordinary kill by default")
	await frames(14)
	check(not _feel.is_hit_stopped(), "the stop ends by itself")

	# A bullet kill gives no stop of its own; the carrier still does.
	_shakes.clear()
	Events.enemy_died.emit(carrier, _hit(HitInfo.KIND_BULLET))
	check(not _feel.is_hit_stopped(), "a bullet kill alone does not stop time")
	Events.carrier_died.emit(carrier, Vector3.ZERO)
	check(_feel.is_hit_stopped(), "the carrier killed by a bullet does")
	await frames(14)
	_shakes.clear()
	Events.implant_case_dropped.emit(carrier)
	Events.implant_case_taken.emit(carrier)
	check_near(_shake_total(), 0.0, "the case itself shakes nothing")
	check(not _feel.is_hit_stopped(), "and stops nothing: the choice freezes the game by itself")
	_teardown()
	return true


func test_fall_through_the_hole_lands_hard() -> bool:
	_setup()
	Events.exit_taken.emit(ExitSpot.LIFT)
	check_near(_shake_total(), 0.0, "a lift ride shakes nothing")
	Events.exit_taken.emit(ExitSpot.HOLE)
	check(_tuned(&"feel/hole_land_shake") > 0.0, "the default landing shake is not zero")
	check_near(_shake_total(), _tuned(&"feel/hole_land_shake"), "the fall lands with feel/hole_land_shake")
	check(not _feel.is_hit_stopped(), "and does not stop time")
	_teardown()
	return true
