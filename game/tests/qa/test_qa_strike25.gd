## Acceptance, the author's task 25 section 1 («Сильный удар срабатывает всегда»; «Готово, когда»: «ПКМ
## в бою срабатывает всегда или явно говорит, почему нет»), with rules 8ya-d.5a-5b - what the other
## suites leave (the break by a blow and «СОРВАН»: test_qa_strike10; the misfire: test_qa_play25):
## - «Рывок во время замаха отменяет его, но нажатие ПКМ запоминается: удар выходит сразу после
##   рывка»;
## - «Буфер ввода 0,2 с. ПКМ, нажатая в конце ... паузы, срабатывает, как только можно»;
## - «Нажатие в паузе 1,2 с (раньше буфера) — сухой щелчок ... Тишины не бывает»: refused and told
##   (Events.strike_refused - the click and the grey blink are its), no blow when the pause ends.
## The strike of preset 1 (test_qa_strike10's: no grab, exact numbers), the uncharged pause 1.2 s.
## The code by name: Strike (is_winding_up, cooldown_left, refusals, dash_cancels), Player.is_dashing,
## Events.strike_refused.
extends "res://tests/qa/qa_base.gd"

const HERO := Vector3(-3.0, 0.0, 2.0)
const STRIKE := {&"grab/enabled": 0.0, &"drum/preset": 1.0, &"psychosis/bonus_max": 0.0, &"creep/damage": 0.0, &"env/count_max": 0.0, &"creep/hp": 100000.0}
## Rules 8c.1-2, task 25 §1.
const WINDUP := 0.25
const COOLDOWN := 1.2
const BUFFER := 0.2
const MARK := "signal strike_refused"


func _setup(run_seed: int) -> void:
	await start_main(run_seed, STRIKE)
	no_hit_stop()
	await stage()
	place_player(HERO)
	aim(Vector3.RIGHT)
	await physics_frames(2)


func _strike_node() -> Node:
	for node in player.find_children("*", "", true, false):
		if node.has_method(&"is_winding_up"):
			return node
	return null


func _enemy(at: Vector3) -> Enemy:
	var enemy := spawn(&"creep", at)
	var until := clock.now + 1.5
	while not enemy.is_active() and clock.now < until:
		await physics_frames(1)
	enemy.global_position = Vector3(at.x, 0.0, at.z)
	enemy.clear_knockback()
	await physics_frames(1)
	return enemy


func _strike_hits(enemy: Node3D, from: int = 0) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for hit in hits_on(enemy, from):
		if hit["tag"] == &"strike":
			out.append(hit)
	return out


## The bag back before the hero, still.
func _reset(bag: Enemy) -> void:
	place_player(HERO)
	aim(Vector3.RIGHT)
	bag.global_position = HERO + Vector3(1.5, 0.0, 0.0)
	bag.clear_knockback()
	await physics_frames(2)


## Section 1: a dash in the windup cancels it, the press kept - the strike comes as soon as the dash
## is over (its windup begins at once, its blow lands), none in the dash.
func test_a_dash_in_the_windup_the_strike_right_after_it() -> bool:
	if not awaits_text(MARK, "task 25 §1: the strike always comes out or says why"):
		return true
	await _setup(25101)
	var strike := _strike_node()
	var bag := await _enemy(HERO + Vector3(1.5, 0.0, 0.0))
	await _reset(bag)
	var from := enemy_hits.size()
	# The blows that came out (Strike.struck: hit or not), after the dash.
	var blows := [0]
	var on_blow := func(_hits: int, _kills: int, _charged: bool, _carried: bool) -> void: blows[0] += 1
	strike.connect(&"struck", on_blow)
	await tap(&"grab")
	check(strike != null and bool(strike.call(&"is_winding_up")), "control: the windup began")
	await game_seconds(0.08)
	# A dash along the aim, a short one: the bag stays within reach after it.
	await tap(&"dash")
	var dash_end := -1.0
	var again := -1.0
	var hit_in_dash := false
	var until := clock.now + 2.0
	while clock.now < until:
		await physics_frames(1)
		var dashing := player.is_dashing()
		if dashing and not _strike_hits(bag, from).is_empty():
			hit_in_dash = true
		if not dashing and dash_end < 0.0:
			dash_end = clock.now
		if dash_end >= 0.0 and again < 0.0 and bool(strike.call(&"is_winding_up")):
			again = clock.now
		if again >= 0.0 and clock.now - again > WINDUP + 0.1:
			break
	check(dash_end >= 0.0, "control: the dash ended")
	check(not hit_in_dash, "§1 the dash cancels the windup: no blow in it")
	check(again >= 0.0, "§1 the press kept: the strike's windup again after the dash")
	if again >= 0.0 and dash_end >= 0.0:
		check(again - dash_end <= 3.0 * TICK, "§1 «удар выходит сразу после рывка»: its windup %.3f s after the dash" % (again - dash_end))
	check_eq(blows[0], 1, "§1 the strike comes out after the dash (one blow)")
	strike.disconnect(&"struck", on_blow)
	await finish()
	return true


## Section 1: RMB pressed in the last 0.2 s of the 1.2 s pause fires as soon as the pause ends; RMB
## earlier in the pause is refused and told (strike_refused), and no blow follows its end.
func test_the_buffer_0_2_s_and_a_press_too_early_told() -> bool:
	if not awaits_text(MARK, "task 25 §1: the strike always comes out or says why"):
		return true
	await _setup(25102)
	var strike := _strike_node()
	var bag := await _enemy(HERO + Vector3(1.5, 0.0, 0.0))
	var refused := [0]
	var on_refused := func(_reason: Variant = null) -> void: refused[0] += 1
	Events.connect(&"strike_refused", on_refused)
	# A strike: the pause begins.
	await _reset(bag)
	await tap(&"grab")
	await game_seconds(WINDUP + 0.05)
	check(float(strike.call(&"cooldown_left")) > COOLDOWN - 0.2, "control: the uncharged strike's pause began: %.2f s" % float(strike.call(&"cooldown_left")))
	# Too early (0.5 s left): refused, told; nothing when the pause ends.
	while float(strike.call(&"cooldown_left")) > 0.5:
		await physics_frames(1)
	await _reset(bag)
	var from := enemy_hits.size()
	var told: int = refused[0]
	await tap(&"grab")
	check_eq(refused[0], told + 1, "§1 a press in the pause earlier than the buffer: refused and told (the dry click, the grey blink)")
	await game_seconds(0.5 + WINDUP + 0.3)
	check(_strike_hits(bag, from).is_empty() and not bool(strike.call(&"is_winding_up")), "§1 the too early press is not kept: no blow when the pause ends")
	# A strike again, then a press with 0.15 s of the pause left (within the buffer).
	await _reset(bag)
	await tap(&"grab")
	await game_seconds(WINDUP + 0.05)
	while float(strike.call(&"cooldown_left")) > 0.15:
		await physics_frames(1)
	await _reset(bag)
	from = enemy_hits.size()
	told = refused[0]
	var pressed := clock.now
	var left := float(strike.call(&"cooldown_left"))
	await tap(&"grab")
	check_eq(refused[0], told, "§1 a press within the buffer is not refused")
	var began := -1.0
	var until := clock.now + 1.0
	while clock.now < until and began < 0.0:
		await physics_frames(1)
		if bool(strike.call(&"is_winding_up")):
			began = clock.now
	check(began >= 0.0, "§1 the press within the buffer fires")
	if began >= 0.0:
		check(began - (pressed + left) <= 3.0 * TICK and began - pressed >= left - 2.0 * TICK, "§1 «как только можно»: the windup %.3f s after the press, the pause had %.3f s" % [began - pressed, left])
	await game_seconds(WINDUP + 0.1)
	check_eq(_strike_hits(bag, from).size(), 1, "§1 the buffered strike lands")
	Events.disconnect(&"strike_refused", on_refused)
	await finish()
	return true
