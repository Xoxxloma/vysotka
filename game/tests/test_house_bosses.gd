## Rules §8ц.1-2, §8ц.7: the house keeps the attack that hurt the hero most in the last fight with the Brigade, the
## Kadrovik or the Conductor, and answers with it: it comes first, «ОПЫТ УЧТЁН» on the board, the number of the
## attacks as it was; the Trio's line while he beat her last. How a fight ended: test_boss_memory.gd (§8ц.9).
extends TestCase

const SOURCE := &"test_house_bosses"
## The tags of the Kadrovik's blows: a stamp's, a ring's, a stamp's «ОТКАЗАНО».
const WAVE_TAGS: Array[StringName] = [
	preload("res://enemies/kadr_stamp.gd").TAG, preload("res://enemies/kadr_circular.gd").TAG,
	preload("res://enemies/kadr_stamp.gd").REFUSAL_TAG,
]
const MEMORY := preload("res://run/bosses/boss_memory.gd")
const FIGHT := preload("res://tests/stubs/fight_room.gd")
const HeroStub := preload("res://tests/stubs/hero_stub.gd")
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const KADR_SCENE := preload("res://enemies/kadrovik.tscn")
const CONDUCTOR_SCENE := preload("res://enemies/conductor.tscn")
const WAVE := preload("res://enemies/kadr_wave.gd")
## A run straight at the boss of the tier a test asks (_run_at_boss), nothing in the way.
const AT_BOSS: Dictionary[StringName, float] = {
	&"run/basement": 0.0, &"story/intro": 0.0, &"story/comics": 0.0, &"run/start_at_boss": 1.0, &"run/tiers": 4.0,
	&"wave/spawn_telegraph": 0.0, &"room/fade": 0.0, &"lift/on": 0.0,
}

var _hero: Node3D
var _room: FIGHT


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	KadrSeal.clear()
	HouseMemory.wipe()
	MetaStore.wipe_section(MEMORY.SECTION)
	if _room != null:
		_room.close()
		_room = null
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


func _brigade(at_hero: Vector3 = Vector3(6.0, 0.0, 2.0)) -> Brigade:
	_hero = Node3D.new()
	add_node(_hero)
	_hero.position = at_hero
	var brigade := (load(Brigade.SCENE) as PackedScene).instantiate() as Brigade
	brigade.target = _hero
	add_node(brigade)
	return brigade


## The house's answers to a run of 2 tiers that may reach tier `reach` (the last run's boss within it, as the
## director asks them).
func _answers(reach: int) -> Array[Dictionary]:
	return HouseMemory.answers(2, TierDef.boss_within(HouseMemory.last_boss(), reach))


func _until(what: Callable, most: float = 12.0) -> bool:
	var left := most
	while left > 0.0:
		if what.call():
			return true
		await physics_frames(1)
		left -= 1.0 / float(Engine.physics_ticks_per_second)
	return what.call()


func test_no_flag_or_the_house_off_no_answer() -> bool:
	HouseMemory.wipe()
	_knob(&"house/enabled", 1.0)
	HouseMemory.keep_run({"paths": {}, "shots": {}, "boss": "brigade"})
	check(_answers(2).is_empty(), "§8ц.2 no flag, no answer")
	HouseMemory.keep_boss(TierDef.boss_def(TierDef.BRIGADE).house_key, "ring")
	check_eq(_answers(2).size(), 1, "control: the flag answered")
	_knob(&"house/enabled", 0.0)
	check(_answers(2).is_empty(), "the house off: none")
	return true


func test_the_board_says_the_trio_remembers_while_the_hero_beat_her_last() -> bool:
	_knob(&"house/enabled", 1.0)
	HouseMemory.wipe()
	MetaStore.wipe_section(MEMORY.SECTION)
	var trio := TierDef.boss_def(TierDef.TRIO)
	var run := RunState.new()
	run.writes_progress = true
	check(_answers(2).is_empty(), "§8ц.9 no fight with her yet: silence")
	MEMORY.note(run, trio, true, &"cook")
	var lines: Array = _answers(2).map(func(a: Dictionary) -> String: return Strings.of(StringName(a["line"])))
	check_eq(lines, [Strings.of(&"HOUSE_BOSS1")], "he beat her last: the board says it")
	MEMORY.note(run, trio, false, &"cook")
	check(_answers(2).is_empty(), "she beat him last: silence")
	MEMORY.note(run, trio, true, &"")
	check_eq(_answers(2).size(), 1, "beaten again: said again")
	_knob(&"house/enabled", 0.0)
	check(_answers(2).is_empty(), "the house off: none")
	MetaStore.wipe_section(MEMORY.SECTION)
	return true


func test_the_brigade_s_remembered_formation_first_with_its_board() -> bool:
	var board := LedBoard.new()
	board.breakthroughs = 0
	add_node(board)
	var brigade := _brigade()
	brigade.remembered = Brigade.Form.RING
	brigade.end_break()
	check(await _until(func() -> bool: return brigade.form != Brigade.Form.BREAK), "control: a formation")
	check_eq(brigade.form, Brigade.Form.RING, "§8ц.2 the remembered one first (not the line)")
	check_eq(board.shown, Strings.of(Brigade.EXPERIENCE_TEXT), "§8ц.2 «ОПЫТ УЧТЁН» on the wall's board")
	check_eq(brigade.remembered, Brigade.Form.BREAK, "once")
	check_eq(brigade.next_form(), Brigade.Form.LINE, "the order goes on after it: the line")
	return true


## A run of the director with stand-in enemies, begun straight at the boss of tier `tier`.
func _run_at_boss(tier: int) -> RunDirector:
	for key: StringName in AT_BOSS:
		_knob(key, AT_BOSS[key])
	_knob(&"run/start_tier", float(tier))
	MetaPerks.open_tier(tier)
	var arena := Arena.new()
	add_node(arena)
	var hero := HeroStub.new()
	add_node(hero)
	var waves := WaveDirector.new()
	add_node(waves)
	var director := RunDirector.new()
	add_node(director)
	var scenes: Dictionary[StringName, PackedScene] = {}
	for role: StringName in [Roles.CREEP, Roles.BRUTE, Roles.SHOCK, Roles.LOADER]:
		scenes[role] = StubEnemy.make_scene(role, String(role))
	director.setup(arena, hero, waves, scenes)
	director.begin(118000 + tier)
	await physics_frames(5)
	return director


func _close_run(director: RunDirector) -> void:
	for node: Node in [director, director.ctx.waves, director.ctx.arena, director.ctx.hero]:
		node.queue_free()
	await physics_frames(2)


## The hero takes `amount` by the attack of `tag` from `from`.
func _hurt(amount: float, tag: StringName, from: Node = null) -> void:
	Events.player_hit.emit(HitInfo.make(amount, HitInfo.KIND_AREA, from, Vector3.ZERO, 0.0, tag))


## What the house keeps of `boss`'s last fight.
func _kept(boss: StringName) -> String:
	return HouseMemory.boss_flag(TierDef.boss_def(boss).house_key)


## The hero dies to the boss of `tier` after `blows` ([amount, tag]); the next run's answer about it, "" none.
func _next_answer(tier: int, boss: StringName, blows: Array) -> String:
	var director := await _run_at_boss(tier)
	check_eq(director.services.bosses.room().def.id, boss, "control: its room")
	for blow: Array in blows:
		var amount: float = blow[0]
		var tag: StringName = blow[1]
		_hurt(amount, tag)
	Events.player_died.emit(HitInfo.make(1.0, HitInfo.KIND_AREA))
	await _close_run(director)
	director = await _run_at_boss(tier)
	var out := director.services.bosses.house_answer(boss, TierDef.boss_def(boss).house_field)
	var began := String(director.services.bosses.room().remembered())
	check_eq(began, out, "%s's room begins with the answer's" % boss)
	await _close_run(director)
	return out


func test_the_brigade_s_formation_that_hurt_most_kept() -> bool:
	HouseMemory.wipe()
	var director := await _run_at_boss(2)
	var brigade := tree.get_first_node_in_group(Brigade.GROUP) as Brigade
	check(brigade != null, "control: the Brigade stands")
	if brigade == null:
		return true
	brigade.begin_form(Brigade.Form.LINE)
	_hurt(20.0, &"")
	brigade.begin_form(Brigade.Form.RING)
	_hurt(25.0, &"")
	brigade.begin_break(5.0)
	_hurt(100.0, &"")
	check(director.quit_run(), "control: left for the menu in the fight")
	check_eq(_kept(TierDef.BRIGADE), "ring", "§8ц.1 the ring hurt most, a break's blow is no formation's")
	var answers := _answers(2).filter(func(a: Dictionary) -> bool: return a["kind"] == TierDef.BRIGADE)
	check_eq(answers.size(), 1, "§8ц.2, §8ц.8 the last run reached the Brigade's hall: its answer")
	if not answers.is_empty():
		var form: String = answers[0]["form"]
		check_eq(Brigade.form_of(form), Brigade.Form.RING, "its formation")
	check(_answers(1).filter(func(a: Dictionary) -> bool: return a["kind"] == TierDef.BRIGADE).is_empty(), "no Brigade in the run: none")
	return true


func test_the_kadrovik_s_worst_attack_answers_the_next_run() -> bool:
	HouseMemory.wipe()
	var worst := await _next_answer(3, TierDef.KADROVIK, [
		[10.0, WAVE_TAGS[0]], [16.0, WAVE_TAGS[1]], [9.0, WAVE_TAGS[2]],
	])
	check_eq(worst, "stamp", "§8ц.1 a stamp and its «ОТКАЗАНО» are one attack: 19 against the ring's 16")
	worst = await _next_answer(3, TierDef.KADROVIK, [])
	check_eq(worst, "stamp", "a fight that hurt him with nothing keeps the last one's")
	return true


func test_the_conductor_s_worst_attack_answers_the_next_run_his_forte_never() -> bool:
	HouseMemory.wipe()
	var worst := await _next_answer(4, TierDef.CONDUCTOR, [
		[60.0, Conductor.DUEL.FORTE], [18.0, Conductor.SCORE.WAVE], [22.0, Conductor.DUEL.LUNGE], [18.0, Conductor.SCORE.WAVE],
	])
	check_eq(worst, String(Conductor.SCORE.WAVE), "§8ц.1 the wave's 36 over the lunge's 22; the forte ends every series anyway")
	return true


## A run with no progress of its own leaves no trace, as of the fight's outcome (§8ц.9).
func test_a_run_that_writes_no_progress_keeps_no_attack() -> bool:
	HouseMemory.wipe()
	var director := await _run_at_boss(3)
	director.run.writes_progress = false
	_hurt(30.0, WAVE_TAGS[0])
	Events.player_died.emit(HitInfo.make(1.0, HitInfo.KIND_AREA))
	check_eq(_kept(TierDef.KADROVIK), "", "nothing kept")
	return true


func test_a_line_not_written_yet_is_silent() -> bool:
	var director := await _run_at_boss(3)
	director.run.house_answers = [
		{"kind": TierDef.KADROVIK, "attack": "stamp", "line": &"HOUSE_NOT_WRITTEN"},
		{"kind": TierDef.BRIGADE, "form": "ring", "line": &"HOUSE_BOSS2"},
	] as Array[Dictionary]
	check_eq(director.house_lines(), [Strings.of(&"HOUSE_BOSS2")] as Array[String], "§8ц.4 the summary: only the line there is")
	check_eq(director.house_answers(), ["kadrovik:stamp", "brigade:ring"] as Array[String], "§8ц.5 the record names both answers")
	return true


# --- the Kadrovik: the first wave of the first section that has the attack ------------------

func _kadrovik() -> Kadrovik:
	_knob(&"kadr/intro_sec", 1000.0)
	_room = FIGHT.new(self, Vector3(0.0, 0.0, 5.0), Vector2(24.0, 18.0))
	return _room.enemy(KADR_SCENE, Vector3.ZERO) as Kadrovik


static func _has(slot: StringName, attack: StringName) -> bool:
	return Array(String(slot).split("+")).any(func(part: String) -> bool: return WAVE.attack_of(part) == attack)


func test_the_kadrovik_begins_with_the_remembered_attack() -> bool:
	var kadr := _kadrovik()
	await physics_frames(2)
	# The section each attack first comes in.
	var from: Dictionary[StringName, int] = {&"stamp": 0, &"sheets": 0, &"sign": 0, &"circular": 0, &"resolution": 0, &"call": 1, &"archive": 2}
	for attack: StringName in from:
		for value in 12:
			kadr.seed_with(1180 + value)
			kadr.wave.remembered = attack
			for section: int in 4:
				kadr.section = section
				kadr.wave.reset()
				var owed := kadr.wave.remembered != &""
				var slots := kadr.wave.plan()
				check_eq(owed, section <= from[attack], "%s: owed till section %d" % [attack, from[attack]])
				if section == from[attack]:
					check(_has(slots[0], attack), "§8ц.2 %s first: %s" % [attack, slots])
				var kinds := slots.map(func(s: StringName) -> StringName: return WAVE.kind_of(s))
				var singles := kinds.count(WAVE.SINGLE)
				var doubles := kinds.count(WAVE.DOUBLE)
				check(singles >= roundi(kadr.tune(&"kadr/wave_singles_min")) and singles <= roundi(kadr.tune(&"kadr/wave_singles_max"))
						and doubles >= roundi(kadr.tune(&"kadr/wave_doubles_min")) and doubles <= roundi(kadr.tune(&"kadr/wave_doubles_max")),
						"%s: the wave's counts as ever: %s" % [attack, kinds])
				for i in range(1, slots.size()):
					var singles_run: bool = kinds[i] == WAVE.SINGLE and kinds[i - 1] == WAVE.SINGLE
					check(slots[i] != slots[i - 1] and not singles_run, "%s: no slot nor two singles running: %s" % [attack, slots])
	return true


func test_with_nothing_remembered_the_waves_are_the_seed_s() -> bool:
	var kadr := _kadrovik()
	await physics_frames(2)
	var told: Array[bool] = []
	kadr.wave.recalled.connect(func() -> void: told.append(true))
	kadr.seed_with(1181)
	var plain := kadr.wave.plan()
	kadr.wave.remembered = &"no_such_attack"
	kadr.seed_with(1181)
	check_eq(kadr.wave.plan(), plain, "an attack he has not: the same wave")
	check(told.is_empty(), "nothing recalled")
	return true


# --- the Conductor: his series on the floor, his phrase on the podium ------------------------

func test_the_conductor_begins_with_the_remembered_blow() -> bool:
	for blow: StringName in [Conductor.DUEL.LUNGE, Conductor.DUEL.CADENCE]:
		for value in 6:
			var body := _conductor(value)
			var begun: Array[StringName] = []
			body.duel.remembered = blow
			body.duel.recalled.connect(func() -> void: begun.append(body.duel.blow))
			check(await _until(func() -> bool: return body.duel.step == Conductor.DUEL.Step.WARN), "control: his first blow")
			check_eq(body.duel.blow, blow, "§8ц.2 seed %d: the remembered blow first" % value)
			check_eq(begun, [blow] as Array[StringName], "told once as it begins")
			_room.close()
			_room = null
			body.queue_free()
	return true


func test_the_conductor_s_phrase_begins_with_the_remembered_part() -> bool:
	for attack: StringName in [Conductor.SCORE.WAVE, Conductor.SCORE.TIMPANI, Conductor.SCORE.FANFARE]:
		for value in 3:
			var body := _conductor(value)
			body.score.remembered = attack
			await physics_frames(2)
			body.score.begin(4, 1)
			check(_scored(body, 1), "control: his phrase begins")
			check_eq(body.score.played[0], attack, "§8ц.2 seed %d: the remembered part first" % value)
			check_eq(body.score.remembered, &"", "once")
			_room.close()
			_room = null
			body.queue_free()
	return true


## A fanfare is for a hero near the podium only: remembered, it waits for him and the phrase plays on.
func test_a_remembered_fanfare_waits_for_the_hero() -> bool:
	var body := _conductor(1)
	body.score.remembered = Conductor.SCORE.FANFARE
	await physics_frames(2)
	_room.hero.global_position = Vector3(10.0, 0.0, 8.0)
	body.score.begin(6, 1)
	check(_scored(body, 1), "control: his phrase begins")
	check(body.score.played[0] != Conductor.SCORE.FANFARE, "he is far off: another part")
	_room.hero.global_position = Vector3(1.0, 0.0, -1.0)
	check(_scored(body, 2), "control: it goes on")
	check_eq(body.score.played[1], Conductor.SCORE.FANFARE, "he is near: the fanfare next")
	return true


## The Conductor on his podium by the hero, his own fight put off: a test begins his part of it.
func _conductor(value: int) -> Conductor:
	_knob(&"conductor/intro_sec", 0.1)
	_room = FIGHT.new(self, Vector3(0.0, 0.0, -2.0), Vector2(24.0, 18.0))
	var body := _room.enemy(CONDUCTOR_SCENE, Vector3(0.0, 0.0, -5.0)) as Conductor
	body.seed_with(1180 + value)
	return body


## Till his phrase has begun `count` attacks: the phrase alone ticks.
func _scored(body: Conductor, count: int) -> bool:
	body.set_physics_process(false)
	for _step in 1200:
		body.score.tick(1.0 / 60.0)
		if body.score.played.size() >= count:
			return true
	return false


# --- the board -------------------------------------------------------------------------------

func test_the_board_says_experience_a_moment_then_runs_on() -> bool:
	var board := LedBoard.new()
	add_node(board)
	await frames(2)
	board.show_still(Strings.of(&"LED_EXPERIENCE"), 0.2)
	check_eq(board.shown, Strings.of(&"LED_EXPERIENCE"), "§8ц.2 «ОПЫТ УЧТЁН» at once")
	check(board.still, "it stands")
	await seconds(0.4)
	check(not board.still and board.shown != Strings.of(&"LED_EXPERIENCE"), "then its notices run on")
	board.show_still("ПЛАН")
	board.show_still(Strings.of(&"LED_EXPERIENCE"), 0.2)
	check_eq(board.shown, "ПЛАН", "a board that stands still keeps its line")
	return true


## In the bosses' own rooms: the remembered attack begins under «ОПЫТ УЧТЁН» on a board of the hall.
func test_the_halls_boards_tell_it() -> bool:
	for tier: int in [3, 4]:
		var director := await _run_at_boss(tier)
		var boards := tree.get_nodes_in_group(LedBoard.GROUP).filter(func(b: Node) -> bool: return director.ctx.arena.is_ancestor_of(b))
		check(not boards.is_empty(), "tier %d: a board in his hall" % tier)
		director.services.bosses.room().tell_experience()
		check(boards.any(func(b: LedBoard) -> bool: return b.shown == Strings.of(&"LED_EXPERIENCE")), "tier %d: it says so" % tier)
		await _close_run(director)
	return true


func test_one_boss_answer_the_one_the_last_run_reached_last_in_order() -> bool:
	_knob(&"house/enabled", 1.0)
	HouseMemory.wipe()
	HouseMemory.keep_boss(TierDef.boss_def(TierDef.BRIGADE).house_key, "star")
	HouseMemory.keep_run({"paths": {}, "shots": {}, "boss": "trio"})
	var kinds: Array = _answers(2).map(func(a: Dictionary) -> StringName: return a["kind"])
	check_eq(kinds, [], "§8ц.8 the last run fell in tier 1: the Brigade has nothing to answer")
	HouseMemory.keep_run({"paths": {}, "shots": {}, "boss": "brigade"})
	kinds = _answers(2).map(func(a: Dictionary) -> StringName: return a["kind"])
	check_eq(kinds, [TierDef.BRIGADE], "§8ц.8 it reached the Brigade's hall: the Brigade's alone")
	HouseMemory.keep_run({"paths": {"1": {"vent": 3}, "2": {"stairs": 3}}, "shots": {"chain": 20}, "boss": "brigade"})
	kinds = _answers(2).map(func(a: Dictionary) -> StringName: return a["kind"])
	check_eq(kinds, [HouseMemory.PATH, HouseMemory.GUARD, HouseMemory.PATH], "§8ц.8 the boss last: past the cap of 3")
	_knob(&"house/max_answers", 4.0)
	kinds = _answers(2).map(func(a: Dictionary) -> StringName: return a["kind"])
	check_eq(kinds.back(), TierDef.BRIGADE, "the boss's answer last in the order")
	return true


func test_the_foreman_says_the_remembered_formation_s_line() -> bool:
	var brigade := _brigade()
	brigade.remembered = Brigade.Form.LINE
	brigade.end_break()
	check(await _until(func() -> bool: return brigade.form != Brigade.Form.BREAK), "control: a formation")
	var said := brigade.line_text()
	var remember: Array[String] = []
	for key in LedBoard.numbered("BOSS2_REMEMBER_LINE_%d"):
		remember.append(Strings.of(key))
	check(not remember.is_empty(), "control: the foreman's lines in the table")
	check(remember.has(said), "§8ц.8 his own line on the remembered formation: «%s»" % said)
	return true
