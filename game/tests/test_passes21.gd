## §8х the passes: each shows the next breakthrough (2 «Дело», 3 «Кузов», 4 «Время»; +1), after the fourth the
## choice, nothing once an ending is chosen; «остаться» - the three's `stay` once, no leaks; «очнуться» - the
## menu's «Пройдено», no «Продолжить»; F1's passes.
extends TestCase

const HeroStub := preload("res://tests/stubs/hero_stub.gd")


## The story's run ends (TestCase pins the end screen of before).
func pinned() -> Dictionary:
	return {}


func _story_director() -> Array:
	var arena := Arena.new()
	add_node(arena)
	var player := HeroStub.new()
	var health := Health.new()
	health.name = "Health"
	health.max_hp = 100.0
	player.add_child(health)
	add_node(player)
	var waves := WaveDirector.new()
	add_node(waves)
	var director := RunDirector.new()
	add_node(director)
	director.setup(arena, player, waves)
	# The story beside the director, as the scene's root makes it.
	var story := StoryDirector.new()
	add_node(story)
	story.setup(director)
	return [director, story]


func _skip_while(running: Callable) -> void:
	Input.action_press(&"interact")
	for i in 600:
		if not running.call():
			break
		await physics_frames(1)
	Input.action_release(&"interact")
	await physics_frames(2)


func test_what_the_next_pass_brings() -> bool:
	MetaStore.set_breakthroughs(0)
	# §8яг.1: the first pass is breakthrough 1 («Перед делом»).
	check_eq(StoryDirector.next_pass(), StoryDirector.PASS_SCENE, "§8яг.1 the first pass: a breakthrough's scene")
	for n in [1, 2, 3]:
		MetaStore.set_breakthroughs(n)
		check_eq(StoryDirector.next_pass(), StoryDirector.PASS_SCENE, "§8х.1 with %d: a breakthrough's scene" % n)
		check_eq(BreakthroughScenes.id_of(n + 1), [&"", &"", BreakthroughScenes.JOB, BreakthroughScenes.VAN, BreakthroughScenes.TIME][n + 1], "§8х.2 its scene")
	MetaStore.set_breakthroughs(4)
	check_eq(StoryDirector.next_pass(), StoryDirector.PASS_CHOICE, "§8х.1 with 4: the choice, no scene")
	MetaStore.set_ending(MetaStore.ENDING_STAY)
	check_eq(StoryDirector.next_pass(), StoryDirector.PASS_NONE, "§8х.6 after «остаться»: nothing")
	return true


func test_a_pass_shows_the_next_breakthrough_and_counts_it() -> bool:
	MetaStore.set_breakthroughs(1)
	var made := _story_director()
	var story: StoryDirector = made[1]
	await physics_frames(2)
	var started: Array[StringName] = []
	var counted: Array[int] = []
	story.scene_started.connect(func(id: StringName) -> void: started.append(id))
	story.pass_counted.connect(func(n: int) -> void: counted.append(n))
	var done := [false]
	var run := func() -> void:
		await story.count_pass()
		done[0] = true
	run.call()
	await _skip_while(func() -> bool: return not done[0])
	check(done[0], "played (skipped by holding E)")
	check_eq(started, [BreakthroughScenes.JOB] as Array[StringName], "§8х.2 with 1: «Дело»")
	check_eq(MetaStore.breakthroughs(), 2, "§8х.3 +1")
	check_eq(counted, [2] as Array[int], "counted")
	return true


func test_the_core_fell_holds_the_roof_for_its_scene() -> bool:
	MetaStore.set_breakthroughs(2)
	var made := _story_director()
	var director: RunDirector = made[0]
	var story: StoryDirector = made[1]
	await physics_frames(2)
	var started: Array[StringName] = []
	story.scene_started.connect(func(id: StringName) -> void: started.append(id))
	director.core_fell.emit(1, 2, Vector3.ZERO, Vector3.ZERO)
	check(bool(director.services.bosses.roof_held), "§8х.10 held in the signal itself (the roof's time does not win the run)")
	await _skip_while(func() -> bool: return MetaStore.breakthroughs() < 3)
	check_eq(started, [BreakthroughScenes.VAN] as Array[StringName], "§8х.2 with 2: «Кузов»")
	check_eq(MetaStore.breakthroughs(), 3, "§8х.3 +1")
	return true


## §8яг.1, §8яг.3: the first pass - held, «Перед делом», breakthrough 1.
func test_the_first_pass_plays_before_the_job_the_choice_after_four() -> bool:
	var made := _story_director()
	var director: RunDirector = made[0]
	var story: StoryDirector = made[1]
	await physics_frames(1)
	MetaStore.set_breakthroughs(0)
	var started: Array[StringName] = []
	story.scene_started.connect(func(id: StringName) -> void: started.append(id))
	director.core_fell.emit(0, 0, Vector3.ZERO, Vector3.ZERO)
	await physics_frames(1)
	check(bool(director.services.bosses.roof_held), "§8яг.1 the first pass: held for its scene")
	await _skip_while(func() -> bool: return MetaStore.breakthroughs() < 1)
	check_eq(started, [BeforeTheJob.ID] as Array[StringName], "§8яг.3 «Перед делом» after the first pass")
	check_eq(MetaStore.breakthroughs(), 1, "§8яг.1 breakthrough 1")
	MetaStore.set_breakthroughs(4)
	var due := [0]
	story.choice_due.connect(func() -> void: due[0] += 1)
	director.core_fell.emit(0, 0, Vector3.ZERO, Vector3.ZERO)
	check(bool(director.services.bosses.roof_held) and due[0] == 1, "§8х.4 with 4: held, choice_due")
	check(story.roof_choice.is_open(), "§8х.4 the roof's two ways open (slice C)")
	check_eq(MetaStore.breakthroughs(), 4, "no scene, no count")
	return true


func test_no_leaks_after_stay() -> bool:
	MetaStore.set_ending(MetaStore.ENDING_STAY)
	var board := LedBoard.new()
	board.seed = 11
	board.breakthroughs = 4
	add_node(board)
	board.chars_per_sec = 0.0
	var leaked := 0
	for i in 300:
		board.call(&"_next")
		leaked += 1 if board.leaking else 0
	check_eq(leaked, 0, "§8х.6 after «остаться» no leak at 4")
	return true


func test_the_menu_after_wake_done_no_continue() -> bool:
	MetaStore.add_scrap(50)
	var menu := MainMenu.new()
	add_node(menu)
	await physics_frames(1)
	menu.show_menu()
	check(menu.can_continue() and not menu.is_done_shown(), "control: a save, no ending")
	MetaStore.set_ending(MetaStore.ENDING_WAKE)
	menu.show_menu()
	check(not menu.can_continue(), "§8х.10 after «очнуться»: no «Продолжить»")
	check(menu.is_done_shown(), "§8х.5 «Пройдено» under the title")
	menu.press_new_game()
	check(menu.is_confirming(), "§8х.10 «Новая игра» asks first there too (the save is there)")
	menu.cancel_new_game()
	MetaStore.set_ending(MetaStore.ENDING_STAY)
	menu.show_menu()
	check(menu.can_continue(), "§8х.10 «остаться» the one way on")
	return true


func test_after_stay_the_three_say_stay_once() -> bool:
	var config := ConfigFile.new()
	config.load(MetaStore.file())
	config.set_value(MetaStore.STORY_SECTION, "returns", 2)
	config.save(MetaStore.file())
	for who: StringName in [&"teacher", &"engineer", &"doctor"]:
		Dialogues.opening(who)
	MetaStore.set_ending(MetaStore.ENDING_STAY)
	for who: StringName in [&"teacher", &"engineer", &"doctor"]:
		var lines := Dialogues.opening(who)
		check(not lines.is_empty() and lines[0]["text"] == StringName("TALK_%s_STAY_1" % String(who).to_upper()), "§8х.6 %s: «здесь безопасно» first" % who)
		var again := Dialogues.opening(who)
		check(again.is_empty() or again[0]["text"] != StringName("TALK_%s_STAY_1" % String(who).to_upper()), "once")
	return true


func test_f1_stay_without_a_run() -> bool:
	var made := _story_director()
	var story: StoryDirector = made[1]
	await physics_frames(1)
	MetaStore.set_breakthroughs(4)
	story.choose_stay_now()
	check_eq(MetaStore.ending(), MetaStore.ENDING_STAY, "§8х.7 F1 «выбор: остаться»")
	check_eq(DebugHud.META_PASS_TEXT, "засчитать прохождение", "§8х.7 F1 «засчитать прохождение»")
	return true
