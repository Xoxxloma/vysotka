extends TestCase
## The Conductor, tier 4's boss (docs/tasks/115_conductor_fight.md): his entrance, his bar by phases, his finale in
## place of a sudden death; on the floor his blows warn, strike in their place and are walked away from, his forte is
## caught by a punch; on his podium every attack warns, strikes in its place and is walked away from, a punch puts a
## pair of batons out and its attack with it, three make him fall, a phrase played out makes him bow; his phases by his
## health, their doubles, his end from any of them; the waltz by the parts of his fight.

const FIGHT := preload("res://tests/stubs/fight_room.gd")
const SCENE := preload("res://enemies/conductor.tscn")
const SOURCE := &"test_conductor"
## A step's limit in the tests (s): past it the fight stands still.
const LIMIT := 20.0

var _room: FIGHT
var _titles: Array[String] = []
## The tags of the blows the hero took.
var _taken: Array[StringName] = []


## Knobs a test needs at a value of its own, each with its reason.
func pinned() -> Dictionary[StringName, float]:
	return {
		&"conductor/intro_sec": 0.2,  # the entrance's length is no rule of the fight's
		&"conductor/final_sec": 0.6,  # nor the finale's
	}


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	if Events.boss_bar_changed.is_connected(_hear_bar):
		Events.boss_bar_changed.disconnect(_hear_bar)
	if _room != null:
		_room.close()
		_room = null
	super()


func _hear_bar(title: String, _share: float, _glass: bool, _marks: PackedFloat32Array) -> void:
	_titles.append(title)


## The hero at `hero`, the Conductor on his podium in the room's far part.
func _fight(hero: Vector3 = Vector3(0.0, 0.0, 5.0)) -> Conductor:
	for key: StringName in pinned():
		Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, pinned()[key])
	_titles.clear()
	_taken.clear()
	Events.boss_bar_changed.connect(_hear_bar)
	_room = FIGHT.new(self, hero, Vector2(24.0, 18.0))
	var body := _room.enemy(SCENE, Vector3(0.0, 0.0, -5.0)) as Conductor
	_room.hero.health.damaged.connect(func(hit: HitInfo) -> void: _taken.append(hit.tag))
	return body


## Till the duel's `blow` is warned of; false when it never was.
func _warned(body: Conductor, blow: StringName) -> bool:
	return await _until(func() -> bool: return body.duel.blow == blow and body.duel.step == Conductor.DUEL.Step.WARN, 60.0)


## On to the podium: his phrase begins, the hero at `hero` (the world).
func _on_podium(body: Conductor, hero: Vector3) -> void:
	await _until(func() -> bool: return body.state == Conductor.State.LEAP, 60.0)
	_room.hero.global_position = hero
	await _until(func() -> bool: return body.state == Conductor.State.CONDUCT)
	_taken.clear()


## Till the phrase plays `attack`, the hero held at `hero` meanwhile (a new phrase when one ended without it).
func _plays(body: Conductor, attack: StringName, hero: Vector3) -> bool:
	var begun := body.score.played.size()
	for _step in 120 * Engine.physics_ticks_per_second:
		if body.score.played.size() < begun:
			begun = 0
		if body.state == Conductor.State.CONDUCT and body.score.played.size() > begun and body.score.played.back() == attack:
			_taken.clear()
			return true
		_room.hero.global_position = hero
		await physics_frames(1)
	return false


## The hero goes along `way` as fast as he runs, `sec` long.
func _run(way: Vector3, sec: float) -> void:
	var step := way.normalized() * Tuning.f(&"player/speed", Player.TUNING_DEFAULTS[&"player/speed"]) / Engine.physics_ticks_per_second
	for _tick in ceili(sec * Engine.physics_ticks_per_second):
		_room.hero.global_position += step
		await physics_frames(1)


## Till `done` says so; false past `limit` seconds.
func _until(done: Callable, limit: float = LIMIT) -> bool:
	for _step in ceili(limit * Engine.physics_ticks_per_second):
		if done.call():
			return true
		await physics_frames(1)
	return false


func _punch(body: Conductor, amount: float) -> void:
	body.hurtbox.take_hit(HitInfo.make(amount, HitInfo.KIND_MELEE, _room.hero))


func test_his_bar_names_his_phase() -> bool:
	var body := _fight()
	await physics_frames(2)
	check_eq(str(_titles.back()), "%s · %s" % [Strings.of(&"CONDUCTOR_BAR"), Strings.of(&"CONDUCTOR_PHASE_1")], "his name, his phase")
	check(await _until(func() -> bool: return body.state != Conductor.State.WAIT and body.state != Conductor.State.INTRO), "his entrance ends")
	check(_room.heard.has(&"conductor_tap"), "he taps for silence")
	return true


func test_his_last_blow_begins_the_finale() -> bool:
	var body := _fight()
	await physics_frames(2)
	_punch(body, body.health.max_hp * 2.0)
	check(not body.health.is_dead(), "no sudden death")
	check_eq(body.state, Conductor.State.FINAL, "his finale")
	_punch(body, 100.0)
	check(not body.health.is_dead(), "no blow cuts it")
	check(await _until(func() -> bool: return _titles.back() == ""), "his bar goes")
	await physics_frames(ceili(Tuning.f(&"conductor/vanish_sec", Conductor.TUNING[&"conductor/vanish_sec"]) * Engine.physics_ticks_per_second) + 3)
	check(not is_instance_valid(body), "then he is gone")
	check(_room.heard.has(&"conductor_last_baton") and _room.heard.has(&"conductor_false_note"), "the last baton, the false note")
	check(_room.heard.find(&"conductor_applause") > _room.heard.find(&"conductor_false_note"), "the hall claps after")
	return true


func test_nothing_moves_him() -> bool:
	var body := _fight()
	await physics_frames(2)
	var was := body.global_position
	body.apply_knockback(Vector3(20.0, 0.0, 0.0))
	body.strike_push(Vector3(20.0, 0.0, 0.0), _room.hero)
	body.stun(5.0)
	body.make_elite()
	await physics_frames(5)
	check(Flat.distance(was, body.global_position) < 0.05, "he stands")
	check(not body.is_stunned() and not body.is_elite, "neither stunned nor an elite")
	return true


# --- on the floor -----------------------------------------------------------------------

## A hero who stands still takes each of the floor's blows, each after its warning; a cadence strikes him once.
func test_each_blow_of_the_floor_strikes_who_stands_in_it() -> bool:
	var body := _fight()
	var warns: Dictionary[StringName, StringName] = {
		Conductor.DUEL.LUNGE: &"conductor/lunge_warn", Conductor.DUEL.CADENCE: &"conductor/cadence_warn",
		Conductor.DUEL.FORTE: &"conductor/forte_warn",
	}
	for blow: StringName in warns:
		check(await _warned(body, blow), "%s warned of" % blow)
		_taken.clear()
		await physics_frames(floori(body.tune(warns[blow]) * Engine.physics_ticks_per_second) - 3)
		check(_taken.is_empty(), "%s: no hurt before its warning ends" % blow)
		await _until(func() -> bool: return body.duel.step == Conductor.DUEL.Step.REST or body.duel.is_over())
		check_eq(_taken, [blow] as Array[StringName], "%s: struck once" % blow)
	return true


func test_a_step_aside_is_out_of_the_lunge() -> bool:
	var body := _fight()
	check(await _warned(body, Conductor.DUEL.LUNGE), "warned")
	_taken.clear()
	var way := body.facing.rotated(Vector3.UP, PI * 0.5)
	await _run(way, 0.3)
	await _until(func() -> bool: return body.duel.step == Conductor.DUEL.Step.REST)
	check(_taken.is_empty(), "past him: %s" % [_taken])
	return true


## The hero runs out of the forte's circle in its warning, from right beside him.
func test_the_forte_is_run_from() -> bool:
	var body := _fight()
	check(await _warned(body, Conductor.DUEL.FORTE), "warned")
	_taken.clear()
	await _run(_room.hero.global_position - body.global_position, body.tune(&"conductor/forte_warn") * 0.7)
	await _until(func() -> bool: return body.duel.is_over() or body.duel.step == Conductor.DUEL.Step.REST)
	check(_taken.is_empty(), "out of it: %s" % [_taken])
	return true


## Out from under the cadence's first wedge and back in where it has already struck: he may stay close.
func test_the_cadence_is_stepped_round() -> bool:
	var body := _fight()
	check(await _warned(body, Conductor.DUEL.CADENCE), "warned")
	_taken.clear()
	var centre := Flat.of(body.global_position)
	var out := (Flat.of(_room.hero.global_position) - centre).normalized()
	var near := body.tune(&"conductor/cadence_m")
	_room.hero.global_position = centre + out * (near + 0.4)
	await physics_frames(ceili((body.tune(&"conductor/cadence_warn") + 0.05) * Engine.physics_ticks_per_second))
	_room.hero.global_position = centre + out * 1.5
	await _until(func() -> bool: return body.duel.step == Conductor.DUEL.Step.REST)
	check(_taken.is_empty(), "beside him, untouched: %s" % [_taken])
	return true


# --- the forte caught --------------------------------------------------------------------

func test_a_punch_catches_the_forte() -> bool:
	var body := _fight()
	check(await _warned(body, Conductor.DUEL.FORTE), "warned")
	_taken.clear()
	await physics_frames(20)
	body.hurtbox.take_hit(HitInfo.make(10.0, HitInfo.KIND_DRUM, _room.hero))
	check_eq(body.state, Conductor.State.DUEL, "the drum hurts, it catches nothing")
	_punch(body, 10.0)
	check_eq(body.state, Conductor.State.OPEN, "a punch: he is open")
	await physics_frames(floori(body.tune(&"conductor/window_sec") * Engine.physics_ticks_per_second) - 5)
	check_eq(body.state, Conductor.State.OPEN, "the whole window")
	check(_taken.is_empty(), "and no blow of his: %s" % [_taken])
	check(await _until(func() -> bool: return body.state != Conductor.State.OPEN and body.state != Conductor.State.RISE), "he goes on")
	return true


func test_a_late_punch_catches_nothing() -> bool:
	var body := _fight()
	check(await _warned(body, Conductor.DUEL.FORTE), "warned")
	_taken.clear()
	await physics_frames(ceili(body.tune(&"conductor/forte_catch") * Engine.physics_ticks_per_second) + 3)
	_punch(body, 10.0)
	check_eq(body.state, Conductor.State.DUEL, "all its batons burn: too late")
	await _until(func() -> bool: return not _taken.is_empty(), 2.0)
	check_eq(_taken, [Conductor.DUEL.FORTE] as Array[StringName], "it strikes")
	return true


# --- on the podium -----------------------------------------------------------------------

## The place each attack catches a hero who stands still: a wave far off, the others near.
func test_each_attack_of_the_podium_strikes_who_stands_in_it() -> bool:
	var body := _fight()
	await _on_podium(body, Vector3(4.0, 0.0, 0.0))
	var warns: Dictionary[StringName, StringName] = {
		Conductor.SCORE.WAVE: &"conductor/wave_warn", Conductor.SCORE.FANFARE: &"conductor/fanfare_warn",
		Conductor.SCORE.TIMPANI: &"conductor/timpani_warn",
	}
	for attack: StringName in warns:
		check(await _plays(body, attack, Vector3(3.0, 0.0, -2.0)), "%s played" % attack)
		if attack == Conductor.SCORE.WAVE:
			_room.hero.global_position.x = absf(_room.hero.global_position.x) * _wave_side(body)
		await physics_frames(floori(body.tune(warns[attack]) * Engine.physics_ticks_per_second) - 3)
		check(not _taken.has(attack), "%s: no hurt before its warning ends" % attack)
		await physics_frames(75)
		check(_taken.has(attack), "%s strikes: %s" % [attack, _taken])
	return true


## The half a wave goes over now, by the hand he drew aside: +1 the east.
func _wave_side(body: Conductor) -> float:
	return float(body.score.half)


func test_a_wave_leaves_the_other_half() -> bool:
	var body := _fight()
	await _on_podium(body, Vector3(1.0, 0.0, 2.0))
	check(await _plays(body, Conductor.SCORE.WAVE, Vector3(1.0, 0.0, 2.0)), "a wave")
	await _run(Vector3.LEFT * _wave_side(body), 0.4)
	await physics_frames(ceili((body.tune(&"conductor/wave_warn") + body.tune(&"conductor/wave_m") / body.tune(&"conductor/wave_speed")) * Engine.physics_ticks_per_second))
	check(not _taken.has(Conductor.SCORE.WAVE), "over the line - untouched: %s" % [_taken])
	return true


## Out of the timpani's circle, then back into it as the ring comes.
func test_the_timpani_is_stepped_out_of_and_back() -> bool:
	var body := _fight()
	var at := Vector3(0.0, 0.0, 4.0)
	await _on_podium(body, at)
	check(await _plays(body, Conductor.SCORE.TIMPANI, at), "the timpani")
	await _run(Vector3.RIGHT, 0.35)
	await physics_frames(ceili((body.tune(&"conductor/timpani_warn") - 0.35) * Engine.physics_ticks_per_second) + 2)
	await _run(Vector3.LEFT, 0.35)
	await physics_frames(30)
	check(not _taken.has(Conductor.SCORE.TIMPANI), "neither struck: %s" % [_taken])
	return true


func test_a_fanfare_blows_the_hero_off_and_is_stepped_round() -> bool:
	var body := _fight()
	var at := Vector3(0.0, 0.0, -1.5)
	await _on_podium(body, at)
	check(await _plays(body, Conductor.SCORE.FANFARE, at), "a fanfare to one near")
	await _run(Vector3.RIGHT, 0.5)
	await physics_frames(30)
	check(not _taken.has(Conductor.SCORE.FANFARE), "round its wedge")
	check(await _plays(body, Conductor.SCORE.FANFARE, at), "another")
	_room.hero.velocity = Vector3.ZERO
	await _until(func() -> bool: return _taken.has(Conductor.SCORE.FANFARE), 2.0)
	await physics_frames(60)
	var gone := Flat.distance(_room.hero.global_position, at)
	check(gone > 4.0 and gone < 6.0, "blown about five metres: %.1f" % gone)
	return true


func test_no_fanfare_to_a_hero_far_off_nor_two_running() -> bool:
	var body := _fight()
	for hero: Vector3 in [Vector3(0.0, 0.0, 6.0), Vector3(0.0, 0.0, -3.0)]:
		for _phrase in 3:
			await _on_podium(body, hero)
			await _until(func() -> bool:
				_room.hero.global_position = hero
				return body.state != Conductor.State.CONDUCT, 40.0)
			var last: StringName = &""
			for attack in body.score.played:
				check(attack != Conductor.SCORE.FANFARE or (last != attack and hero.z < 0.0), "%s: %s" % [hero, body.score.played])
				last = attack
			check_eq(body.state, Conductor.State.BOW, "a phrase played out: he bows")
	return true


## Each punch puts out the next pair from the top; its attack plays no more, its waves go; the third - he falls.
func test_a_punch_puts_out_a_pair_for_the_phrase() -> bool:
	var body := _fight()
	await _on_podium(body, Vector3(2.0, 0.0, -3.0))
	body.hurtbox.take_hit(HitInfo.make(10.0, HitInfo.KIND_DRUM, _room.hero))
	check_eq(body.score.lit, 3, "the drum hurts, it puts none out")
	_punch(body, 10.0)
	check_eq(body.score.lit, 2, "a punch - a pair")
	check(not body.score.burns(Conductor.SCORE.WAVE) and body.score.burns(Conductor.SCORE.FANFARE), "the top one: the strings")
	check(_room.heard.has(&"conductor_baton_out"), "heard")
	_punch(body, 10.0)
	check(not body.score.burns(Conductor.SCORE.FANFARE) and body.score.burns(Conductor.SCORE.TIMPANI), "then the brass")
	var before := body.score.played.size()
	await _until(func() -> bool: return body.state != Conductor.State.CONDUCT)
	for attack: StringName in body.score.played.slice(before):
		check_eq(attack, Conductor.SCORE.TIMPANI, "only the last pair's plays")
	check_eq(body.state, Conductor.State.BOW, "the phrase goes on to its end")
	await _on_podium(body, Vector3(2.0, 0.0, -3.0))
	check_eq(body.score.lit, 3, "a new phrase: they all burn again")
	return true


func test_three_punches_bring_him_down() -> bool:
	var body := _fight()
	await _on_podium(body, Vector3(2.0, 0.0, 4.0))
	await _until(func() -> bool: return not body.score.played.is_empty())
	for _punch_no in 3:
		_punch(body, 10.0)
	check_eq(body.state, Conductor.State.OPEN, "he is open")
	_taken.clear()
	await physics_frames(floori(body.tune(&"conductor/window_sec") * Engine.physics_ticks_per_second) - 5)
	check_eq(body.state, Conductor.State.OPEN, "the whole window")
	check(Flat.distance(body.global_position, body.steps.podium) > 1.5, "off his podium")
	check(_taken.is_empty(), "nothing of his strikes any more: %s" % [_taken])
	check(await _until(func() -> bool: return body.state == Conductor.State.DUEL), "then down on the floor again")
	return true


# --- his lines -----------------------------------------------------------------------------

## A moment with a line in the table is said; one with none leaves him silent.
## The texts of a moment's set.
func _set_of(moment: StringName) -> Array[String]:
	var out: Array[String] = []
	for key: StringName in LedBoard.numbered(moment):
		out.append(Strings.of(key))
	return out


func test_he_greets_by_the_line_given_else_by_his_own() -> bool:
	var body := _fight()
	await physics_frames(3)
	check(_set_of(Conductor.LINES.MEET).has(body.lines.text()), "none given: his own «%s»" % body.lines.text())
	_room.close()
	Events.boss_bar_changed.disconnect(_hear_bar)
	body = _fight()
	body.greeting = &"CONDUCTOR_MEET_LOST_1"
	await physics_frames(3)
	check_eq(body.lines.text(), Strings.of(&"CONDUCTOR_MEET_LOST_1"), "his line about the last fight")
	return true


func test_a_moment_with_no_line_is_silent_and_a_set_never_repeats() -> bool:
	var body := _fight()
	await _until(func() -> bool: return body.lines.text() == "", 60.0)
	body.lines.say(&"NO_SUCH_LINE_%d", 1.0)
	check_eq(body.lines.text(), "", "no line - silent")
	var last := ""
	for _i: int in 10:
		body.lines.say(Conductor.LINES.OUT[2], 1.0)
		check(body.lines.text() != last, "never the same twice running: «%s»" % last)
		last = body.lines.text()
	return true


## His last words come into the silence: the false note before them, the claps after.
func test_his_last_words_after_the_false_note_before_the_claps() -> bool:
	var body := _fight()
	await _until(func() -> bool: return body.state == Conductor.State.DUEL)
	_room.heard.clear()
	body.hurtbox.take_hit(HitInfo.make(body.health.max_hp * 2.0, HitInfo.KIND_DRUM, _room.hero))
	check(body.is_final(), "control: his finale")
	var words := _set_of(Conductor.LINES.FALL)
	var at_note := false
	while is_instance_valid(body) and body.state == Conductor.State.FINAL and not words.has(body.lines.text()):
		at_note = _room.heard.has(&"conductor_false_note")
		await physics_frames(1)
	check(is_instance_valid(body) and words.has(body.lines.text()), "he says one of them")
	check(not at_note and _room.heard.has(&"conductor_false_note"), "with the false note, not before it")
	check(not _room.heard.has(&"conductor_applause"), "the hall has not clapped yet")
	return true


# --- the phases ----------------------------------------------------------------------------

## His health brought to `share` of the whole (no blow of the hero's: nothing caught, no pair out).
func _hurt_to(body: Conductor, share: float) -> void:
	body.hurtbox.take_hit(HitInfo.make(body.health.hp - body.health.max_hp * share, HitInfo.KIND_DRUM, _room.hero))


func test_his_phases_come_by_his_health() -> bool:
	var body := _fight()
	var phases: Array[int] = []
	body.phase_changed.connect(func(phase: int) -> void: phases.append(phase))
	await _until(func() -> bool: return body.state == Conductor.State.DUEL)
	_hurt_to(body, body.tune(&"conductor/phase_2") - 0.01)
	check(await _until(func() -> bool: return body.state == Conductor.State.TURN, 60.0), "he taps for silence")
	check_eq(phases, [2] as Array[int], "phase 2")
	_hurt_to(body, body.tune(&"conductor/phase_3") - 0.01)
	check(await _until(func() -> bool: return phases.size() == 2, 60.0), "then the last")
	check_eq(phases, [2, 3] as Array[int], "phase 3")
	check(str(_titles.back()).contains(Strings.of(&"CONDUCTOR_PHASE_3")), "his bar says so")
	return true


## From phase 2 he lunges twice running before his hop.
func test_he_lunges_twice_from_phase_2() -> bool:
	var body := _fight()
	await _until(func() -> bool: return body.state == Conductor.State.DUEL)
	_hurt_to(body, body.tune(&"conductor/phase_2") - 0.01)
	await _until(func() -> bool: return body.state == Conductor.State.TURN, 60.0)
	await _until(func() -> bool: return body.duel.blow == Conductor.DUEL.LUNGE and body.duel.step == Conductor.DUEL.Step.COME, 60.0)
	_room.heard.clear()
	await _until(func() -> bool: return body.duel.step == Conductor.DUEL.Step.HOP)
	check_eq(_room.heard.count(&"conductor_lunge"), roundi(body.tune(&"conductor/lunges_running")), "running")
	return true


## A double's second attack comes at its own time, never sooner: what is left to walk away in.
func test_a_double_keeps_its_time() -> bool:
	Tuning.add_modifier(SOURCE, &"conductor/double_share", Tuning.Op.SET, 1.0)  # every attack that can: to see them
	var body := _fight()
	await _until(func() -> bool: return body.state == Conductor.State.DUEL)
	_hurt_to(body, body.tune(&"conductor/phase_3") - 0.01)
	var least: Dictionary[StringName, float] = {}
	for row: Array in Conductor.SCORE.DOUBLES:
		least[StringName("%s>%s" % [row[0], row[1]])] = body.tune(row[2] as StringName)
	var doubles := 0
	for _phrase in 3:
		await _on_podium(body, Vector3(6.0, 0.0, 5.0))
		var seen := 0
		var since := 0.0
		while body.state == Conductor.State.CONDUCT:
			if body.score.played.size() > seen:
				if seen > 0:
					var link := StringName("%s>%s" % [body.score.played[seen - 1], body.score.played[seen]])
					if least.has(link):
						doubles += 1
						check(since >= least[link] - 0.04, "%s after %.2f" % [link, since])
				seen = body.score.played.size()
				since = 0.0
			since += 1.0 / Engine.physics_ticks_per_second
			await physics_frames(1)
	check(doubles > 0, "doubles there are")
	return true


## Punched now and then, his health at `share` as his first series begins, he comes to his end.
func _ends_from(share: float) -> void:
	var body := _fight()
	var ended: Array[bool] = [false]
	body.health.died.connect(func(_hit: HitInfo) -> void: ended[0] = true)
	await _until(func() -> bool: return body.state == Conductor.State.DUEL)
	if share < 1.0:
		_hurt_to(body, share)
	for step in 200 * Engine.physics_ticks_per_second:
		if ended[0]:
			break
		if step % 60 == 0:
			_punch(body, body.health.max_hp * 0.02)
		await physics_frames(1)
	check(ended[0], "from %.2f to the end" % share)


func test_the_fight_ends_from_phase_1() -> bool:
	await _ends_from(1.0)
	return true


func test_the_fight_ends_from_phase_2() -> bool:
	await _ends_from(0.6)
	return true


func test_the_fight_ends_from_phase_3() -> bool:
	await _ends_from(0.25)
	return true


# --- the waltz -----------------------------------------------------------------------------

## His punched batons take the waltz away from the top down, his window is its dullest, on the podium it is whole.
func test_the_waltz_goes_with_his_batons() -> bool:
	var body := _fight()
	await _on_podium(body, Vector3(0.0, 0.0, 5.0))
	check_eq(body.music.hz, MusicLead.OPEN_HZ, "on the podium - whole")
	var cuts: Array[float] = [body.music.hz]
	for _pair in Conductor.LOOK.PAIRS:
		_punch(body, 1.0)
		cuts.append(body.music.hz)
		await physics_frames(20)
	for index in range(1, cuts.size()):
		check(cuts[index] < cuts[index - 1], "each pair takes more: %s" % [cuts])
	check_eq(body.state, Conductor.State.OPEN, "control: his window")
	var shut := body.music.hz
	check(await _until(func() -> bool: return body.state == Conductor.State.RISE), "he gets up")
	check(body.music.hz > shut and body.music.hz < cuts[0], "it comes back, on the floor a little dull")
	return true


## The last phase jumps to the waltz's second part, his end breaks it off - each once.
func test_the_waltz_jumps_and_breaks_off() -> bool:
	var body := _fight()
	var sought: Array[float] = []
	var cuts: Array[bool] = []
	body.music.sought.connect(func(at: float) -> void: sought.append(at))
	body.music.cut.connect(func() -> void: cuts.append(true))
	await _until(func() -> bool: return body.state == Conductor.State.DUEL)
	_hurt_to(body, body.tune(&"conductor/phase_2") - 0.01)
	await _until(func() -> bool: return body.state == Conductor.State.TURN, 60.0)
	check(sought.is_empty(), "no jump at phase 2")
	_hurt_to(body, body.tune(&"conductor/phase_3") - 0.01)
	await _until(func() -> bool: return body.phase == 3, 60.0)
	check_eq(sought, [body.tune(&"conductor/music_finale_at")] as Array[float], "to the second part")
	check(_room.heard.has(&"conductor_crash"), "under a crash of the cymbals")
	_punch(body, body.health.max_hp)
	check_eq(cuts.size(), 1, "his end breaks it off")
	return true
