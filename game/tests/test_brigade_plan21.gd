## Rules §8у.4-5 with the critic's §8у.13 (task 21, idea 5), slices C and D: the
## Brigade's plan - +0.5 % a second, -5 % every 150 taken, +10 % a hit on the
## hero, at 100 % «ПЛАН ВЫПОЛНЕН ДОСРОЧНО» (×1.3 for 10 s, down to 40 %, the
## board flashing it); «ПЛАН N %» under the HUD's bar, «ПЛАН СМЕНЫ: N %» still on
## the wall's board; the stun - only a drum's shot or a thrown one, 1.5 s, then
## 4 s not; one stunned slows the formation ×0.7, two tear it (a break at once,
## once a formation).
extends TestCase

var _hero: Node3D


func _brigade() -> Brigade:
	_hero = Node3D.new()
	add_node(_hero)
	_hero.position = Vector3(5.0, 0.0, 2.0)
	var brigade := (load(Brigade.SCENE) as PackedScene).instantiate() as Brigade
	brigade.target = _hero
	add_node(brigade)
	return brigade


func test_the_plan_grows_half_a_percent_a_second() -> bool:
	var brigade := _brigade()
	await physics_frames(2)
	var from := brigade.plan
	await seconds(4.0)
	check_near(brigade.plan - from, 2.0, "§8у.13 +0.5 % a second", 0.15)
	return true


func test_a_hit_on_the_hero_plus_10_every_150_taken_minus_5() -> bool:
	var brigade := _brigade()
	await physics_frames(2)
	brigade.plan = 50.0
	Events.player_hit.emit(HitInfo.make(10.0, HitInfo.KIND_CONTACT))
	check_near(brigade.plan, 60.0, "§8у.13 a hit on the hero: +10 %", 0.1)
	brigade.call(&"_begin", Brigade.Form.LINE)
	brigade.workers[0].health.apply_hit(HitInfo.make(150.0, HitInfo.KIND_MELEE, null, Vector3.ZERO, 0.0, &"a"))
	check_near(brigade.plan, 55.0, "§8у.13 150 taken: -5 %", 0.1)
	brigade.workers[1].health.apply_hit(HitInfo.make(300.0, HitInfo.KIND_MELEE, null, Vector3.ZERO, 0.0, &"b"))
	check_near(brigade.plan, 45.0, "300 more: -10 %", 0.1)
	return true


func test_at_100_ahead_of_time_x1_3_for_10_s_down_to_40() -> bool:
	var board := LedBoard.new()
	board.breakthroughs = 0
	add_node(board)
	var brigade := _brigade()
	var done: Array[bool] = []
	brigade.plan_done.connect(func() -> void: done.append(true))
	await physics_frames(2)
	check(brigade.plan_board == board or brigade.call(&"_board") == board, "control: the wall's board the plan's")
	await physics_frames(2)
	check(board.still and board.shown == Strings.of(Brigade.PLAN_SHIFT) % roundi(brigade.plan), "§8у.13 «ПЛАН СМЕНЫ: N %%» still on the wall: %s" % board.shown)
	brigade.add_plan(100.0)
	check_eq(done.size(), 1, "§8у.4 at 100 %: done ahead of time")
	check_near(brigade.plan, 40.0, "§8у.4 the plan down to 40 %")
	check_near(brigade.hurry, 1.3, "§8у.4 ×1.3")
	check_eq(brigade.rushes, 1, "counted")
	check_eq(board.shown, Strings.of(Brigade.PLAN_DONE_TEXT), "§8у.4 «ПЛАН ВЫПОЛНЕН ДОСРОЧНО» on the board")
	check(board.is_flashing(), "§8у.13 its flash")
	await seconds(10.3)
	check_near(brigade.hurry, 1.0, "§8у.4 for 10 s")
	# Task 28: the foreman's board's events on the wall a while too (their full
	# lines, BrigadeBoard): the plan's line again between them.
	var again := false
	for i in 60 * 15:
		again = board.shown.begins_with(Strings.of(Brigade.PLAN_SHIFT).get_slice("%", 0))
		if again:
			break
		await physics_frames(1)
	check(again, "the plan's line again")
	return true


func test_the_hud_s_plan_under_the_bar() -> bool:
	var hud := GameHud.new()
	add_node(hud)
	var brigade := _brigade()
	await physics_frames(2)
	brigade.add_plan(37.0)
	check(hud.get_plan_bar() != null and hud.get_plan_bar().visible, "§8у.13 «ПЛАН N %» under «Бригада»")
	check_eq(hud.get_plan_text(), Strings.of(GameHud.PLAN_TEXT) % roundi(brigade.plan), "its text")
	check_near(hud.get_plan_bar().value, brigade.plan, "its strip", 0.01)
	return true


func test_the_stun_a_drum_s_shot_or_a_thrown_one_1_5_s_then_4_s_not() -> bool:
	var brigade := _brigade()
	await physics_frames(2)
	var worker := brigade.workers[0]
	worker.health.apply_hit(HitInfo.make(10.0, HitInfo.KIND_MELEE))
	worker.stun(2.0)
	check(not worker.is_stunned(), "§8у.13 a strong blow only pushes")
	worker.health.apply_hit(HitInfo.make(10.0, HitInfo.KIND_DRUM, null, Vector3.ZERO, 0.0, &"blast"))
	worker.stun(0.5)
	check(worker.is_stunned(), "§8у.13 a drum's shot stuns")
	await seconds(1.3)
	check(worker.is_stunned(), "§8у.13 1.5 s")
	await seconds(0.4)
	check(not worker.is_stunned(), "and over")
	worker.health.apply_hit(HitInfo.make(10.0, HitInfo.KIND_DRUM, null, Vector3.ZERO, 0.0, &"blast"))
	worker.stun(0.5)
	check(not worker.is_stunned(), "§8у.13 4 s after it not again")
	await seconds(4.2)
	worker.health.apply_hit(HitInfo.make(10.0, HitInfo.KIND_DRUM, null, Vector3.ZERO, 0.0, &"blast"))
	worker.stun(0.5)
	check(worker.is_stunned(), "after them: again")
	var other := brigade.workers[4]
	var thrown := Node3D.new()
	add_node(thrown)
	Events.throw_hit.emit(other, thrown)
	check(other.is_stunned(), "§8у.13 a thrown one into a worker stuns it")
	return true


func test_one_stunned_slows_two_tear_the_formation_once() -> bool:
	var brigade := _brigade()
	brigade.next_override = Brigade.Form.RING
	await physics_frames(2)
	brigade.call(&"_begin", Brigade.Form.RING)
	var torn: Array[bool] = []
	brigade.formation_torn.connect(func() -> void: torn.append(true))
	var before := brigade.pace()
	check(brigade.workers[0].take_stun(), "control: one stunned")
	check_near(brigade.pace(), before * 0.7, "§8у.5 one stunned: ×0.7")
	check(brigade.workers[1].take_stun(), "control: two")
	await physics_frames(2)
	check_eq(torn.size(), 1, "§8у.5 two at once tear the formation")
	check_eq(brigade.form, Brigade.Form.BREAK, "a break at once")
	return true
