## Rules §8у.7-8 with the critic's §8у.13 (task 21, idea 5), slice E1: the
## Brigade's entrance (its board's line, the foreman's line in the dialogue
## window under «Бригадир», no portrait; the first meeting its first line about
## 6 s, then one of the others at random never twice running, 2.5 s; it stands,
## the hero held; E held - the fight at once), the captions over the foreman (a
## formation's, a break's, «досрочно»), its fall (the chain bursts link by link,
## they go down, «ПЛАН СОРВАН», the foreman's last line, `fell`).
extends TestCase


class HeroStub:
	extends Node3D

	var control_enabled: bool = true


var _hero: HeroStub


func _brigade() -> Brigade:
	_hero = HeroStub.new()
	add_node(_hero)
	_hero.position = Vector3(5.0, 0.0, 2.0)
	var brigade := (load(Brigade.SCENE) as PackedScene).instantiate() as Brigade
	brigade.target = _hero
	add_node(brigade)
	return brigade


func _entry(brigade: Brigade) -> BrigadeIntro:
	var intro := BrigadeIntro.new()
	add_node(intro)
	intro.start(brigade, _hero)
	return intro


func test_the_first_meeting_its_first_line_about_6_s_held() -> bool:
	var panel := TalkPanel.new()
	add_node(panel)
	var board := LedBoard.new()
	board.breakthroughs = 0
	add_node(board)
	var brigade := _brigade()
	await physics_frames(2)
	var intro := _entry(brigade)
	check(intro.first, "§8у.7 the first meeting")
	check_eq(intro.key, &"BOSS2_INTRO_1", "its first line")
	check(brigade.held and not _hero.control_enabled, "§8у.7 it stands, the hero held")
	check_eq(board.shown, Strings.of(BrigadeIntro.ENTRY), "§8у.7 the board: «БРИГАДА КОММУНИСТИЧЕСКОГО ТРУДА · ПЛАН НА СМЕНУ: ПОСТОРОННИЙ»")
	check(panel.visible, "the dialogue window")
	# §8у.7: «плашка без картинки» - no portrait made, no frame: the name and
	# the line from the window's left edge.
	await frames(1)
	var frame := panel.find_child("AllyFrame", true, false) as Control
	var column := panel.find_child("Text", true, false) as Control
	check(not frame.visible, "§8у.7 no picture, no frame")
	check(column.get_global_rect().position.x - panel.box_rect().position.x < 40.0, "§8у.7 the name and the line from the left edge: %s in %s" % [column.get_global_rect(), panel.box_rect()])
	var plan := brigade.plan
	await seconds(5.0)
	check(intro.is_running(), "§8у.7 about 6 s")
	check_near(brigade.plan, plan, "the plan waits", 0.01)
	await seconds(1.5)
	check(not intro.is_running(), "then the fight")
	check(not brigade.held and _hero.control_enabled, "it runs, the hero free")
	check(not panel.visible, "the window shut")
	return true


func test_the_next_meetings_a_line_of_the_others_2_5_s_never_twice() -> bool:
	MetaStore.set_talk_value(BrigadeIntro.WHO, BrigadeIntro.MET_KEY, 1)
	var said: Array[StringName] = []
	for i in 6:
		var brigade := _brigade()
		await physics_frames(1)
		var intro := _entry(brigade)
		check(not intro.first and intro.key != &"BOSS2_INTRO_1", "§8у.7 a next meeting: one of the others")
		check(said.is_empty() or said.back() != intro.key, "never the same twice running")
		said.append(intro.key)
		check_near(intro.seconds(), 2.5, "§8у.7 one line, short")
		intro.call(&"_end", true)
		brigade.queue_free()
		await physics_frames(1)
	return true


func test_e_held_the_fight_at_once() -> bool:
	var brigade := _brigade()
	await physics_frames(2)
	var intro := _entry(brigade)
	Input.action_press(&"interact")
	await seconds(1.2)
	Input.action_release(&"interact")
	check(not intro.is_running() and intro.skipped, "§8у.7 E held: the fight at once")
	check(not brigade.held, "it runs")
	return true


func test_the_captions_over_the_foreman() -> bool:
	var brigade := _brigade()
	var said: Array[String] = []
	brigade.line_said.connect(func(text: String) -> void: said.append(text))
	await physics_frames(2)
	brigade.call(&"_begin", Brigade.Form.RING)
	var ring := LedBoard.numbered("BOSS2_FORM_RING_%d").map(func(key: StringName) -> String: return Strings.of(key))
	check(not said.is_empty() and ring.has(said.back()), "§8у.13 a formation's line: %s" % [said])
	check(brigade.line_text() == said.back(), "shown over the foreman")
	brigade.call(&"_begin_break", 1.0)
	var breaks := LedBoard.numbered("BOSS2_BREAK_%d").map(func(key: StringName) -> String: return Strings.of(key))
	check(breaks.has(said.back()), "§8у.13 a break's line")
	brigade.add_plan(100.0)
	var done := LedBoard.numbered("BOSS2_PLAN_DONE_%d").map(func(key: StringName) -> String: return Strings.of(key))
	check(done.has(said.back()), "§8у.13 «досрочно»'s line")
	# Held: no next formation says anything meanwhile.
	brigade.held = true
	await seconds(1.7)
	check(brigade.line_text().is_empty(), "§8у.13 1.5 s")
	return true


func test_the_fall_the_chain_bursts_they_go_down_plan_failed() -> bool:
	var board := LedBoard.new()
	board.breakthroughs = 0
	add_node(board)
	var brigade := _brigade()
	var fell: Array[bool] = []
	brigade.fell.connect(func() -> void: fell.append(true))
	await physics_frames(2)
	brigade.call(&"_begin", Brigade.Form.LINE)
	brigade.workers[0].health.apply_hit(HitInfo.make(5000.0, HitInfo.KIND_MELEE))
	check(brigade.is_falling(), "§8у.8 its fall")
	check_eq(brigade.line_text(), Strings.of(Brigade.FALL_LINE), "the foreman's last line")
	check_eq(board.shown, Strings.of(Brigade.FALL_TEXT), "§8у.8 the board: «ПЛАН СОРВАН»")
	for worker in brigade.workers:
		check(not worker.is_physics_processing() and not worker.health.is_dead(), "§8у.8 down, not dead")
	await seconds(0.5)
	var gone := brigade.chains.filter(func(chain: BrigadeChain) -> bool: return not chain.visible).size()
	check(gone > 0 and gone < brigade.chains.size(), "§8у.8 the chain bursts link by link: %d gone" % gone)
	await seconds(2.3)
	check_eq(fell.size(), 1, "played through")
	check(brigade.chains.all(func(chain: BrigadeChain) -> bool: return not chain.visible), "all burst")
	return true
