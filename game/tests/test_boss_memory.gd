## Rules §8ц.9 in the run: how the last fight with a boss ended changes its next greeting, by the boss's own sets - for
## every boss that has them; it says its word over the hero it killed and the static waits for it; what it says is read
## in time and stays in its place. The extension probe of the same hooks: test_extension_boss.gd.
extends TestCase

const MAIN_SCENE := preload("res://main.tscn")
const MEMORY := preload("res://run/bosses/boss_memory.gd")
const STAGE_SHOWS := preload("res://story/stage_shows.gd")
const SPOKEN := preload("res://text/spoken.gd")
const HeroStub := preload("res://tests/stubs/hero_stub.gd")
const SOURCE := &"test_boss_memory"
const SEED := 2001
## Signs a second a short line is read at.
const READ := 20.0
## The tier each boss waits at.
const TIER_OF: Dictionary[StringName, float] = {TierDef.TRIO: 1.0, TierDef.BRIGADE: 2.0, TierDef.KADROVIK: 3.0, TierDef.CONDUCTOR: 4.0}

var _scene: Node
var _director: RunDirector


func pinned() -> Dictionary:
	return {
		&"run/start_at_boss": 1.0,  # The run begins in the boss's room: the way to it is not looked at here.
		&"run/basement": 0.0,  # As above: no shelter before it.
		&"story/intro": 0.0,  # Nor the new game's comic.
	}


func cleanup() -> void:
	_drop()
	Tuning.remove_modifiers(SOURCE)
	Input.action_release(&"interact")
	super()


func _drop() -> void:
	if is_instance_valid(_scene):
		_scene.get_parent().remove_child(_scene)
		_scene.free()
	_scene = null
	_director = null


## The game begun anew at boss `id`: the save as it is on the disk.
func _start(id: StringName) -> void:
	_drop()
	MetaStore.forget()
	Tuning.add_modifier(SOURCE, &"run/start_tier", Tuning.Op.SET, TIER_OF[id])
	(load("res://main.gd") as GDScript).set(&"pending_seed", SEED)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(3)
	_director = _scene.get(&"director")


func _until(what: Callable, most: float = 12.0) -> bool:
	for _i: int in roundi(most * Engine.physics_ticks_per_second):
		if what.call():
			return true
		await physics_frames(1)
	return what.call()


## The line over the boss `id` or in its entrance's window now; "" none.
func _line(id: StringName) -> String:
	var shows := STAGE_SHOWS.of(tree)
	var entrance := shows.entrance() if shows != null else null
	if entrance is BossIntro and entrance.is_running():
		return Strings.of((entrance as BossIntro).line_key()) if (entrance as BossIntro).line_key() != &"" else ""
	if entrance is BrigadeIntro and entrance.is_running():
		return Strings.of((entrance as BrigadeIntro).key)
	return _over(id)


## The line over the boss's body.
func _over(id: StringName) -> String:
	for enemy: Node in tree.get_nodes_in_group(Groups.ENEMIES) + tree.get_nodes_in_group(Brigade.GROUP):
		if id == TierDef.TRIO and enemy is Boss and (enemy as Boss).figure.line.visible:
			return (enemy as Boss).figure.line.text
		if id == TierDef.BRIGADE and enemy is Brigade:
			return (enemy as Brigade).line_text()
		if id == TierDef.KADROVIK and enemy is Kadrovik:
			return (enemy as Kadrovik).line_text()
		if id == TierDef.CONDUCTOR and enemy is Conductor:
			return (enemy as Conductor).lines.text()
	return ""


## What boss `id` greets the hero with in a new run.
func _greeting(id: StringName) -> String:
	await _start(id)
	check(await _until(func() -> bool: return _line(id) != ""), "control: %s greets him" % id)
	return _line(id)


## The entrance played through, the fight on.
func _fight() -> void:
	check(await _until(func() -> bool: return _director.state == RunDirector.State.FIGHT and not _director.services.bosses.entrance_running()), "control: the fight")


func _set_of(id: StringName, moment: StringName, mark: String = "") -> Array[String]:
	var out: Array[String] = []
	var pattern := TierDef.boss_def(id).lines[moment].format({"mark": mark})
	for key: StringName in LedBoard.numbered(pattern):
		out.append(Strings.of(key))
	return out


## A run out of the shelter's door: it writes progress.
func _counted_run() -> RunState:
	var run := RunState.new()
	run.writes_progress = true
	return run


func _kill_hero() -> void:
	var player: Player = _scene.get(&"player")
	var last := HitInfo.make(player.health.max_hp * 10.0, HitInfo.KIND_AREA, null, Vector3.ZERO, 0.0, &"test")
	last.true_damage = true
	player.health.apply_hit(last)


func _told(id: StringName) -> void:
	Tuning.add_modifier(SOURCE, &"bosses/memory_share", Tuning.Op.SET, 1.0)
	MetaStore.set_boss_met()
	var first := await _greeting(id)
	var mine := _set_of(id, BossDef.AFTER_LOSS, "COOK") + _set_of(id, BossDef.AFTER_WIN, "COOK")
	check(not mine.has(first), "%s, no fight yet: its usual greeting «%s»" % [id, first])
	# The menu in the middle of the fight is no result.
	await _fight()
	check(_director.quit_run(), "control: left for the menu")
	check(MEMORY.last(id) == null, "%s: left for the menu - nothing kept" % id)
	# It kills him: its word over him, the static after it; the next greeting of a fight he lost.
	await _start(id)
	await _fight()
	_kill_hero()
	check(await _until(func() -> bool: return _director.state == RunDirector.State.DEAD), "control: he is dead")
	var lost := MEMORY.last(id)
	check(lost != null and not lost.won, "%s killed him: a loss kept" % id)
	var mark := String(lost.mark).to_upper()
	check(_set_of(id, BossDef.KILL, mark).has(_over(id)), "%s says its word over him: «%s»" % [id, _over(id)])
	var noise := StoryDirector.of(tree).noise
	var word := _over(id)
	var others: Array[String] = []
	var clear := 0.0
	while not noise.is_playing() and clear < 5.0:
		if _over(id) != word and not others.has(_over(id)):
			others.append("%.2f s: %s" % [clear, _over(id)])
		await physics_frames(1)
		clear += 1.0 / float(Engine.physics_ticks_per_second)
	check(others.is_empty(), "%s: its word stands till the static, not cut by %s" % [id, others])
	check_near(clear, Tuning.f(&"bosses/last_word_sec", 0.0), "the static waits for it", 0.2)
	var after := await _greeting(id)
	check(_set_of(id, BossDef.AFTER_LOSS, mark).has(after), "%s after his loss: «%s»" % [id, after])
	# He beats it.
	await _fight()
	_director.services.bosses.win_tier()
	var won := MEMORY.last(id)
	check(won != null and won.won, "%s beaten: a win kept" % id)
	var next := await _greeting(id)
	check(_set_of(id, BossDef.AFTER_WIN, String(won.mark).to_upper()).has(next), "%s after his win: «%s»" % [id, next])
	# Past the share: as if nothing was kept.
	Tuning.add_modifier(SOURCE, &"bosses/memory_share", Tuning.Op.SET, 0.0)
	var usual := await _greeting(id)
	check(not _set_of(id, BossDef.AFTER_WIN, String(won.mark).to_upper()).has(usual), "%s, the share out: its usual greeting «%s»" % [id, usual])


func test_the_trio_greets_him_by_their_last_fight() -> bool:
	await _told(TierDef.TRIO)
	return true


func test_the_brigade_greets_him_by_their_last_fight() -> bool:
	await _told(TierDef.BRIGADE)
	return true


func test_the_kadrovik_greets_him_by_their_last_fight() -> bool:
	await _told(TierDef.KADROVIK)
	return true


func test_the_conductor_greets_him_by_their_last_fight() -> bool:
	await _told(TierDef.CONDUCTOR)
	return true


## §8ц.10: for every boss with a note - found and not read it changes nothing; read, its line sounds at the next
## meeting in place of the one about the last fight, once; then as before. Of a boss of several faces its own speaks.
func test_a_boss_greets_once_by_its_note_he_has_read() -> bool:
	Tuning.add_modifier(SOURCE, &"bosses/memory_share", Tuning.Op.SET, 1.0)
	MetaStore.set_boss_met()
	for id: StringName in TIER_OF:
		var boss := TierDef.boss_def(id)
		MEMORY.note(_counted_run(), boss, false, &"cook")
		var by_fight := _set_of(id, BossDef.AFTER_LOSS, "COOK")
		var by_note := Strings.of(boss.note_line)
		Archive.find_note(boss.note)
		check(by_fight.has(await _greeting(id)), "%s, the note not read yet: by the last fight" % id)
		Archive.read_note(boss.note)
		check_eq(await _greeting(id), by_note, "%s, the note read: its line" % id)
		if id == TierDef.TRIO:
			check_eq((STAGE_SHOWS.of(tree).entrance() as BossIntro).head, boss.note_mark, "the head whose line it is speaks")
		var next := await _greeting(id)
		check(by_fight.has(next), "%s, said once: by the last fight again «%s»" % [id, next])
	return true


## §8ц.10: the note read before the first meeting - her whole round still, her note's line in its head's turn.
func test_the_note_read_before_the_first_meeting_with_the_trio() -> bool:
	var trio := TierDef.boss_def(TierDef.TRIO)
	Archive.find_note(trio.note)
	Archive.read_note(trio.note)
	await _greeting(TierDef.TRIO)
	var intro := STAGE_SHOWS.of(tree).entrance() as BossIntro
	check(intro.full, "control: the first meeting's whole round")
	check_eq(intro.head, &"cook", "it begins with the cook")
	check(intro.line_key() != trio.note_line, "her own line")
	var said: Dictionary[StringName, StringName] = {}
	for _step: int in BossIntro.ORDER.size() * 3:
		if not intro.is_running():
			break
		if intro.line_key() != &"" and not said.has(intro.head):
			said[intro.head] = intro.line_key()
		await _tap_on()
	check_eq(said.get(trio.note_mark, &""), trio.note_line, "the warden's turn: her line about the note")
	check_eq(said.size(), BossIntro.ORDER.size(), "every head has had its turn")
	return true


## The foreman's first word is not lost to his note's line: the next meeting is the first one still.
func test_the_note_leaves_the_foreman_s_first_word() -> bool:
	var brigade := TierDef.boss_def(TierDef.BRIGADE)
	Archive.find_note(brigade.note)
	Archive.read_note(brigade.note)
	check_eq(await _greeting(TierDef.BRIGADE), Strings.of(brigade.note_line), "the first meeting: by the note")
	check_eq(await _greeting(TierDef.BRIGADE), Strings.of(BrigadeIntro.lines()[0]), "the next: his first word")
	return true


## A run with no progress of its own leaves the note's line unsaid in the save.
func test_a_run_of_no_progress_keeps_the_note_s_line() -> bool:
	var kadrovik := TierDef.boss_def(TierDef.KADROVIK)
	Archive.find_note(kadrovik.note)
	Archive.read_note(kadrovik.note)
	check_eq(MEMORY.greeting(RunState.new(), kadrovik).line, kadrovik.note_line, "it greets by it")
	check_eq(MEMORY.greeting(_counted_run(), kadrovik).line, kadrovik.note_line, "and in the next run that counts")
	check(MEMORY.greeting(_counted_run(), kadrovik).line != kadrovik.note_line, "once")
	return true


## E pressed and let go: the entrance goes on - the line's rest or the next head, turned to him.
func _tap_on() -> void:
	Input.action_press(&"interact")
	await physics_frames(3)
	Input.action_release(&"interact")
	await seconds(BossIntro.TURN_SEC + 0.1)


## The head that ended the last fight speaks of it, and the fight goes on with it.
func test_the_trio_speaks_by_the_head_that_ended_the_fight() -> bool:
	Tuning.add_modifier(SOURCE, &"bosses/memory_share", Tuning.Op.SET, 1.0)
	MetaStore.set_boss_met()
	var trio := TierDef.boss_def(TierDef.TRIO)
	for persona: StringName in BossIntro.ORDER:
		var head := Boss.intro_head(persona)
		MEMORY.note(_counted_run(), trio, head != &"cook", head)
		var said := await _greeting(TierDef.TRIO)
		var moment := BossDef.AFTER_LOSS if head == &"cook" else BossDef.AFTER_WIN
		check(_set_of(TierDef.TRIO, moment, String(head).to_upper()).has(said), "%s speaks: «%s»" % [head, said])
		var intro := STAGE_SHOWS.of(tree).entrance() as BossIntro
		check_eq(intro.head, head, "her head in front")
		await _fight()
		check_eq(intro.boss.persona, persona, "the fight begins with it")
	return true


func test_the_brigade_lies_while_its_foreman_speaks() -> bool:
	var captions: Array[String] = []
	var hear := func(text: String, _kind: StringName) -> void: captions.append(text)
	await _start(TierDef.BRIGADE)
	await _fight()
	var brigade: Brigade = null
	for enemy: Node3D in _director.ctx.waves.get_enemies():
		if enemy is Brigade:
			brigade = enemy as Brigade
	check(brigade != null, "control: the Brigade")
	if brigade == null:
		return true
	Events.caption_requested.connect(hear)
	var its_id := brigade.get_instance_id()
	var men := brigade.workers.duplicate()
	var last := HitInfo.make(brigade.health.max_hp * 10.0, HitInfo.KIND_MELEE)
	last.true_damage = true
	brigade.workers[0].health.apply_hit(last)
	var done := Strings.of(&"END_VICTORY")
	var stood := 0.0
	var won_at := -1.0
	while is_instance_valid(brigade) and brigade.line_text() != "" and stood < 6.0:
		var lying := men.all(func(man: Variant) -> bool: return is_instance_valid(man) and (man as BrigadeWorker).is_visible_in_tree())
		if not lying or captions.has(done):
			check(lying, "§8у.8 %.2f s: they lie while he speaks" % stood)
			check(not captions.has(done), "§8с.1 %.2f s: no «ЯРУС ПРОЙДЕН» beside his words" % stood)
			break
		if won_at < 0.0 and _director.state == RunDirector.State.CLEARED:
			won_at = stood
			check(_director.services.bosses.trophy_pickup() != null, "its trophy as the tier is won, not after them")
		await physics_frames(1)
		stood += 1.0 / float(Engine.physics_ticks_per_second)
	check(men.all(func(man: Variant) -> bool: return is_instance_valid(man)), "still there as he ends")
	check(stood > 1.5 and won_at >= 0.0 and won_at < stood, "his word stood %.2f s, the tier won at %.2f" % [stood, won_at])
	check(await _until(func() -> bool: return captions.has(done), 0.5), "his word over: «ЯРУС ПРОЙДЕН»")
	check(await _until(func() -> bool: return not is_instance_id_valid(its_id), 1.0), "then they are gone")
	Events.caption_requested.disconnect(hear)
	return true


func test_the_kadrovik_s_words_lie_under_the_room_s_row_and_his_sign() -> bool:
	await _greeting(TierDef.KADROVIK)
	var him: Kadrovik = null
	for enemy: Node3D in _director.ctx.waves.get_enemies():
		if enemy is Kadrovik:
			him = enemy as Kadrovik
	check(him != null, "control: he is at his desk")
	if him == null:
		return true
	await physics_frames(2)
	var camera := him.get_viewport().get_camera_3d()
	var line := camera.unproject_position(him.look.line.global_position)
	var desk := camera.unproject_position(him.desk_front())
	check(line.y > desk.y and absf(line.x - desk.x) < 40.0, "§8яэ.4 on the floor before his desk: %s, the desk's front %s" % [line, desk])
	return true


func test_the_same_line_never_twice_running() -> bool:
	for id: StringName in TIER_OF:
		var boss := TierDef.boss_def(id)
		for moment: StringName in boss.lines:
			var last := &""
			for _i: int in 12:
				var key := MEMORY.line(boss, moment, &"cook")
				check(key != &"" and key != last, "%s, %s: %s after %s" % [id, moment, key, last])
				last = key
	return true


## The greeting's chance is the show's own: the fight's draws are the same whatever is said in it.
func test_the_greeting_leaves_the_fight_s_draws_alone() -> bool:
	seed(SEED)
	var next := randi()
	seed(SEED)
	var kadrovik := TierDef.boss_def(TierDef.KADROVIK)
	MEMORY.note(_counted_run(), kadrovik, false, &"")
	for _i: int in 8:
		MEMORY.greeting(_counted_run(), kadrovik)
	check_eq(randi(), next, "the game's common chance as it was")
	var states: Array[int] = []
	for greeting: StringName in [&"", &"KADR_AFTER_LOSS_1"]:
		var hero := HeroStub.new()
		add_node(hero)
		hero.position = Vector3(5.0, 0.0, 2.0)
		var him := (load(kadrovik.scene) as PackedScene).instantiate() as Kadrovik
		him.target = hero
		him.greeting = greeting
		add_node(him)
		him.seed_with(SEED)
		check(await _until(func() -> bool: return him.line_text() != ""), "control: he greets")
		check_eq(him.line_text() == Strings.of(&"KADR_AFTER_LOSS_1"), greeting != &"", "his line about the last fight when he has it: «%s»" % him.line_text())
		states.append(him.rng.state)
		him.queue_free()
		await physics_frames(1)
	check_eq(states[0], states[1], "the same draws with and without it")
	return true


## Every approved line is read in the time it stands and stays in its window.
func test_the_lines_are_read_in_time() -> bool:
	# The static covers the frame over most of its first second.
	var word_sec := Knob.default_of(&"bosses/last_word_sec") + 0.6
	for id: StringName in TIER_OF:
		for mark: String in ["COOK", "CLEANER", "WARDEN"]:
			for text: String in _set_of(id, BossDef.KILL, mark):
				check(text.length() / READ <= word_sec, "%s over him, read before the static covers it: «%s»" % [id, text])
			for moment: StringName in [BossDef.AFTER_LOSS, BossDef.AFTER_WIN]:
				for text: String in _set_of(id, moment, mark):
					var stands := Knob.default_of(&"kadr/read_sec") if id == TierDef.KADROVIK else SPOKEN.seconds(text, 2.5)
					check(text.length() / READ <= stands, "%s, %s: %.1f s for «%s»" % [id, moment, stands, text])
	return true
