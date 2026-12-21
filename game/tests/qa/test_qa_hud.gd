## Acceptance, second pass, rules 11: the camera shake goes out (the hit-stop is test_qa_feel.gd;
## look and sound are for a human). On the game's drum, the loop with the rewards' drum (§8в, §8б).
## The interface of rules 10 here went with the old drum, the old run and its end screen (task 111):
## the loop's widget and captions are test_qa_loop10's and the wheel's, the tier's lines test_qa_tier_ui's.
extends "res://tests/qa/qa_base.gd"

const HERO := Vector3(-8.0, 0.0, 5.0)
const KEEPER := Vector3(10.0, 0.0, 5.0)

var shakes: PackedFloat64Array = []


func _setup(run_seed: int, knobs: Dictionary = {}) -> void:
	await start_main(run_seed, knobs)
	no_hit_stop()
	await stage()
	place_player(HERO)
	spawn(&"creep", KEEPER)
	await physics_frames(2)


func _on_shake(trauma: float) -> void:
	shakes.append(trauma)


## The trauma of the shakes requested while `job` runs.
func _shake_of(job: Callable) -> float:
	shakes = PackedFloat64Array()
	await job.call()
	await physics_frames(2)
	var most := 0.0
	for trauma in shakes:
		most = maxf(most, trauma)
	return most


func test_feel_events_go_out_for_blows_shots_and_deaths() -> bool:
	await _setup(2309, {&"creep/hp": 500.0, &"drum/preset": 7.0, &"run/rewards": 1.0, &"run/structure": 1.0})
	Events.camera_shake_requested.connect(_on_shake)
	knob(&"feel/hit_stop_scale", 0.05)
	place_player(Vector3(-3.0, 0.0, 2.0))
	aim(Vector3.RIGHT)
	var bag := spawn(&"creep", Vector3(-1.5, 0.0, 2.0))
	await physics_frames(2)
	var punch := await _shake_of(_punch)
	check(punch > 0.0, "§11 a punch shakes the camera")
	await game_seconds(0.3)
	await _shake_of(_punch)
	await game_seconds(0.3)
	var finisher := await _shake_of(_punch)
	check(finisher > punch, "§11 the third punch is heavier than the first: %.2f > %.2f" % [finisher, punch])
	await game_seconds(0.6)
	var shot := await _shake_of(_wave_shot)
	check(shot > 0.0, "§11 a drum shot shakes")
	# §8яу.1: no glitch to shake any more (rules 11 named it).
	await game_seconds(0.7)
	var death := await _shake_of(_kill_bag.bind(bag))
	check(death > 0.0, "§11 an enemy's death shakes")
	Events.camera_shake_requested.disconnect(_on_shake)
	await finish()
	return true


func _punch() -> void:
	await tap(&"punch")
	await physics_frames(4)


## The loop's F (§8ящ.2) with the hammer on chamber 1, the wave (§8б.2), the drum charged first.
func _wave_shot() -> void:
	drum.drum.hammer = 0
	if not drum.is_ready():
		drum.advance(drum.cooldown_left() + 0.001)
	await tap(&"drum_fire")


func _kill_bag(bag: Enemy) -> void:
	kill(bag)
