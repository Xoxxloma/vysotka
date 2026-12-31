## One blow never skips a boss's phase (§7а.5, §8у.6; docs/tasks/122_orchestra_fight.md): however hard, it takes his
## health to the end of the phase and no further, what it had over that is lost; the next blow goes on from there.
extends "res://tests/boss_case.gd"

const STAGE := preload("res://tests/stubs/conductor_stage.gd")
const SHOT := &"test_shot"
## Longer than one shot is under way.
const NEXT_SHOT_SEC := 0.5
## The health may stop this far past a mark (hp).
const PAST := 0.05

var _stage: STAGE


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	if _stage != null:
		_stage.close()
		_stage = null
	super()


## A shot harder than all the health there is.
func _shoot(body: Enemy, amount: float) -> void:
	body.hurtbox.take_hit(HitInfo.make(amount, HitInfo.KIND_DRUM, null, Vector3.ZERO, 0.0, SHOT))


func test_the_trio_stops_at_each_mark() -> bool:
	var boss := _begin()
	var most := boss.health.max_hp
	for key: StringName in [&"boss/phase_1_early", &"boss/phase_3_from"]:
		var mark := most * boss.tune(key)
		_shoot(boss, most * 3.0)
		check_near(boss.health.hp, mark, "%s: she stops at it" % key, PAST)
		check(boss.is_glitching(), "%s: her turn is over" % key)
		_shoot(boss, 10.0)
		check(boss.health.hp < mark - 1.0, "%s: the next blow goes on from it" % key)
	_shoot(boss, most * 3.0)
	check(boss.health.hp < 1.0, "past the last mark she falls: %.1f" % boss.health.hp)
	_end()
	return true


## Phase 2 has one mark, phase 3's; past it nothing holds her.
func test_the_trio_s_second_phase_ends_at_its_mark() -> bool:
	var boss := _begin()
	boss.turns.enter_phase(2)
	var most := boss.health.max_hp
	_shoot(boss, most * 3.0)
	check_near(boss.health.hp, most * boss.tune(&"boss/phase_3_from"), "to phase 3's mark at once", PAST)
	_end()
	return true


func test_the_brigade_stops_at_each_phase() -> bool:
	var brigade := (load(Brigade.SCENE) as PackedScene).instantiate() as Brigade
	add_node(brigade)
	await physics_frames(2)
	var most := brigade.health.max_hp
	for phase: int in [2, 3]:
		var mark := most * (Brigade.PHASE_2_FROM if phase == 2 else Brigade.PHASE_3_FROM)
		_shoot(brigade.workers[0], most * 2.0)
		check_near(brigade.health.hp, mark, "the bar stops where phase %d begins" % phase, PAST)
		check_eq(brigade.phase, phase, "and it has begun")
		# The same shot a step later, on another of them and harder: what the first had over is gone with it.
		await physics_frames(2)
		_shoot(brigade.workers[1], most * 4.0)
		check_near(brigade.health.hp, mark, "phase %d: nothing more of that shot" % phase, PAST)
		await seconds(NEXT_SHOT_SEC)
	_shoot(brigade.workers[0], most * 2.0)
	check(not brigade.is_active(), "the third shot is its last")
	return true


## One shot over the whole orchestra breaks the groups, the Conductor keeps his last point; the one that ends the stage
## takes nothing of the groups called back by it, the next shot does.
func test_the_orchestra_stops_at_its_stage() -> bool:
	Tuning.add_modifier(SOURCE, &"conductor/intro_sec", Tuning.Op.SET, 0.2)  # the entrance's length is no rule here
	_stage = STAGE.new(self)
	_stage.seat()
	await physics_frames(3)
	var him := _stage.him
	var most := him.health.max_hp
	var next := most * (1.0 - 1.0 / Conductor.HEALTH.stages())
	for body: Enemy in [him, _stage.sections[&"strings"], _stage.sections[&"brass"], _stage.sections[&"drums"]]:
		_shoot(body, most * 3.0)
	await physics_frames(2)
	check(him.phase == 1 and him.health.hp >= next, "one shot at all of them: the first stage still, %.1f over the next" % (him.health.hp - next))
	for _tick in 60 * 12:
		if him.state == Conductor.State.PLAY and him.orchestra.live().is_empty():
			break
		await physics_frames(1)
	_shoot(him, most * 3.0)
	await physics_frames(2)
	check_eq(him.phase, 2, "control: his share is out, the next stage")
	check_near(him.health.hp, next, "the bar at its end", PAST)
	var section := _stage.sections[&"brass"]
	check(section.is_active(), "control: the brass is called back")
	_shoot(section, 50.0)
	check_near(section.health.hp, section.health.max_hp, "nothing more of that shot", PAST)
	await seconds(NEXT_SHOT_SEC)
	_shoot(section, 50.0)
	check_near(section.health.max_hp - section.health.hp, 50.0, "the next shot: its own", 0.01)
	return true
