## Rules §8в.5: whatever cuts the drum's recharge - the fists, a spare charge of «Конденсатор», a free shot of
## «Встречный план» - the next shot of a chamber goes no sooner than `drum/shot_gap` after the last (the plan's own
## test: test_trophies21).
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const LoopDrum := preload("res://tests/stubs/loop_drum.gd")
const SOURCE := &"test_shot_gap"
const STEP := 0.1

var _rig: Stage.DrumRig
var _ready_told: int = 0


func cleanup() -> void:
	super()
	Tuning.remove_modifiers(SOURCE)
	if Events.drum_ready.is_connected(_on_ready):
		Events.drum_ready.disconnect(_on_ready)


func _on_ready() -> void:
	_ready_told += 1


func _stage() -> void:
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	var holder := Node.new()
	add_node(holder)
	_rig = Stage.add_drum(holder, player)
	LoopDrum.start(_rig.drum, 3, [&"wave"] as Array[StringName])
	# The test moves the drum's time itself.
	_rig.drum.set_physics_process(false)
	_ready_told = 0
	Events.drum_ready.connect(_on_ready)


## The seconds of the fight from now till F goes off, tried each STEP.
func _till_next() -> float:
	var waited := 0.0
	while waited < 20.0 and not _rig.drum.fire():
		_rig.drum.advance(STEP)
		waited += STEP
	return waited


func test_no_cut_brings_the_next_shot_sooner_than_the_gap() -> bool:
	_stage()
	var gap := Tuning.f(&"drum/shot_gap", 0.0)
	check(gap > 0.0 and _rig.drum.fire(), "control: a gap, a shot")
	var whole := _rig.drum.cooldown_left()
	check(whole > gap, "control: the recharge is longer than the gap")
	check_near(_rig.drum.cut_cooldown(INF), whole - gap, "all of it cut but the gap")
	check_near(_rig.drum.cut_cooldown(INF), 0.0, "and no more")
	check_near(_till_next(), gap, "§8в.5 the next shot a gap after the last", STEP + 0.001)
	check_eq(_ready_told, 1, "ready told once, as it is")
	_rig.drum.advance(gap)
	check_near(_rig.drum.cut_cooldown(INF), whole - gap, "past the gap the rest goes at once")
	check(_rig.drum.is_ready(), "ready")
	return true


func test_a_spare_charge_waits_the_gap_too() -> bool:
	_stage()
	Tuning.add_modifier(SOURCE, &"clip/spare", Tuning.Op.SET, 1.0)
	_rig.shooter.advance(1.0)
	check_eq(_rig.shooter.spare(), 1, "control: a spare charge")
	check(_rig.drum.fire(), "control: a shot")
	check_eq(_rig.shooter.spare(), 0, "the spare charge took its place")
	check_near(_till_next(), Tuning.f(&"drum/shot_gap", 0.0), "§8в.5 the spare one goes a gap after it", STEP + 0.001)
	return true
