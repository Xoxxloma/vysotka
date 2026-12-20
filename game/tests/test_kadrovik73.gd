## Task 73.5 (docs/tasks/73_playtest_task72.md, the author 17.12: «по боссу все атаки
## медленные и от них даже уворачиваться не надо и циклы слишком короткие / предлагаю
## прям волну атак секунд на 10-12 и потом 5 секунд окно / штампов даже в первую волну
## должно быть больше и быстрее / ... расходящуюся волну листов например через которую
## надо рывком пробегать»): the Kadrovik's wave and pad; his stamps in volleys and runs
## aimed ahead of the hero; «Циркуляр» - the ring of sheets only the dash goes through
## (gaps in it late); «Резолюция» crossed; the wave's tempo growing a section.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const KADR_SCENE := preload("res://enemies/kadrovik.tscn")
const STAMP := preload("res://enemies/kadr_stamp.gd")
const CIRCULAR := preload("res://enemies/kadr_circular.gd")
const RESOLUTION := preload("res://enemies/kadr_resolution.gd")
const SOURCE := &"test_kadrovik73"
const FRAME := 1.0 / 60.0

var _arena: Arena
var _player: Player


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	KadrSeal.clear()
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


func _begin(hero_at: Vector3 = Vector3(0.0, 0.0, 5.0)) -> Kadrovik:
	var layout := RoomLayout.new()
	layout.id = &"kadr_test"
	layout.size = Vector2(24.0, 18.0)
	layout.player_spawn = Vector2(hero_at.x, hero_at.z)
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = hero_at
	add_node(_player)
	_player.control_enabled = false
	var kadr := KADR_SCENE.instantiate() as Kadrovik
	kadr.setup(_player, _arena.nav)
	kadr.position = Vector3.ZERO
	_arena.add_child(kadr)
	return kadr


## The Kadrovik standing but not fighting (his intro long): his steps run by hand.
func _still() -> Kadrovik:
	_knob(&"kadr/intro_sec", 1000.0)
	var kadr := _begin()
	return kadr


func _until(condition: Callable, limit: float) -> bool:
	var waited := 0.0
	while not condition.call() and waited < limit:
		await physics_frames(1)
		waited += FRAME
	return condition.call()


func _in_group(group: StringName) -> Array[Node]:
	return tree.get_nodes_in_group(group)


func _free_group(group: StringName) -> void:
	for node in _in_group(group):
		node.free()


# --- the rhythm --------------------------------------------------------------------------

## A wave of his attacks, then the pad kadr/pad_sec 5 s; the steps' own numbers (the
## game's). Task 78.5: the wave its slots (KadrWave, 5-10 of them: about 8-15 s, the
## author's «1 2 1 3» about 10-12), never past kadr/wave_most but its last step.
func test_a_wave_then_the_pad() -> bool:
	_knob(&"player/max_hp", 100000.0)
	_knob(&"kadr/intro_sec", 0.1)
	var kadr := _begin()
	check(await _until(func() -> bool: return kadr.window == Kadrovik.PAD, 25.0), "the pad came")
	var first := float(kadr.steps[0]["t"])
	var pad: Dictionary = kadr.windows.filter(func(w: Dictionary) -> bool: return w["kind"] == Kadrovik.PAD)[0]
	var signs := 0.0
	for w: Dictionary in kadr.windows:
		if w["kind"] == Kadrovik.SIGN:
			signs += float(w["sec"])
	var wave := float(pad["t"]) - first - signs
	var last: Dictionary = kadr.steps[-1]
	check(wave >= 5.0 and wave <= Tuning.f(&"kadr/wave_most", 0.0) + float(last["until"]) - float(last["t"]) + 0.2, "a wave of 5-15 s: %.2f (%d steps)" % [wave, kadr.steps.size()])
	check_near(float(pad["sec"]), 5.0, "the pad 5 s")
	check_eq(kadr.steps.size(), kadr.waves[0].size(), "its planned slots, each a step")
	check(kadr.steps.size() >= 5, "a wave of many steps: %d" % kadr.steps.size())
	return true


## The tempo grows a section: his telegraphs shorter, his speeds faster.
func test_the_tempo_grows_a_section() -> bool:
	var kadr := _still()
	await physics_frames(2)
	var warn := kadr.quick(&"kadr/stamp_warn")
	var ring := kadr.fast(&"kadr/ring_speed")
	check_near(warn, Tuning.f(&"kadr/stamp_warn", 0.0), "«Анкета» at the base tempo")
	for section in range(1, 4):
		kadr.section = section
		check(kadr.quick(&"kadr/stamp_warn") < warn - 0.001, "section %d: the stamp's red shorter" % section)
		check(kadr.fast(&"kadr/ring_speed") > ring + 0.001, "section %d: the ring faster" % section)
		warn = kadr.quick(&"kadr/stamp_warn")
		ring = kadr.fast(&"kadr/ring_speed")
	return true


# --- the stamps ------------------------------------------------------------------------

## «Печать» in «Анкета» already 2-4 plates at once, one where the running hero will be.
func test_a_volley_of_stamps_aimed_ahead() -> bool:
	var kadr := _still()
	await physics_frames(2)
	_free_group(STAMP.GROUP)
	_player.velocity = Vector3(7.0, 0.0, 0.0)
	var hold: float = kadr.moves.call(&"run", &"stamp")
	var stamps := _in_group(STAMP.GROUP)
	check(stamps.size() >= 2 and stamps.size() <= 4, "2-4 plates at once: %d" % stamps.size())
	check(hold < 0.8, "faster than task 72's 0.8 s: %.2f" % hold)
	var hero := _player.global_position
	var ahead := stamps.any(func(s: Node) -> bool: return (s as Node3D).global_position.x > hero.x + 1.0 and absf((s as Node3D).global_position.z - hero.z) < 0.5)
	check(ahead, "a plate ahead of his run")
	_free_group(STAMP.GROUP)
	kadr.section = 2
	kadr.moves.call(&"run", &"stamp")
	check_eq(_in_group(STAMP.GROUP).size(), 3, "late: three at once (task 78.5, was four)")
	return true


## «Очередь»: kadr/run_count stamps on the hero one after another.
func test_a_run_of_stamps() -> bool:
	var kadr := _still()
	await physics_frames(2)
	_free_group(STAMP.GROUP)
	var hold: float = kadr.moves.call(&"run", &"stamp_run")
	check_eq(_in_group(STAMP.GROUP).size(), 1, "the first at once")
	check(await _until(func() -> bool: return _in_group(STAMP.GROUP).size() >= roundi(Tuning.f(&"kadr/run_count", 0.0)), hold + 0.2), "then the rest")
	return true


# --- «Циркуляр» --------------------------------------------------------------------------

func _ring(kadr: Kadrovik) -> Node3D:
	_free_group(CIRCULAR.GROUP)
	kadr.moves.call(&"run", &"circular")
	var rings := _in_group(CIRCULAR.GROUP)
	return rings[0] as Node3D if rings.size() == 1 else null


## The ring goes out of his desk faster than the hero runs and strikes him standing - once.
## (Task 85.2: «Анкета»'s rings have gaps; these tests take a ring with none.)
func test_the_ring_strikes_who_stands() -> bool:
	_knob(&"player/max_hp", 1000.0)
	_knob(&"kadr/ring_gaps_early", 0.0)
	var kadr := _still()
	await physics_frames(2)
	check(Tuning.f(&"kadr/ring_speed", 0.0) > Tuning.f(&"player/speed", 0.0), "faster than the hero runs")
	var ring := _ring(kadr)
	check(ring != null, "one ring")
	if ring == null:
		return true
	check(ring.get(&"gaps").is_empty(), "no gaps (kadr/ring_gaps_early 0)")
	var hp := _player.health.hp
	check(await _until(func() -> bool: return _in_group(CIRCULAR.GROUP).is_empty(), 4.0), "it went out past the walls")
	check(hp - _player.health.hp >= Tuning.f(&"kadr/ring_damage", 0.0) - 0.01, "struck: %s -> %s" % [hp, _player.health.hp])
	check(hp - _player.health.hp <= Tuning.f(&"kadr/ring_damage", 0.0) * 1.5, "once")
	return true


## The dash through the ring: its i-frames take him through, no damage.
func test_the_dash_goes_through_the_ring() -> bool:
	_knob(&"player/max_hp", 1000.0)
	_knob(&"kadr/ring_gaps_early", 0.0)
	var kadr := _still()
	_player.global_position = Vector3(0.0, 0.0, 6.5)
	await physics_frames(2)
	var ring := _ring(kadr)
	if ring == null:
		check(false, "one ring")
		return true
	var hp := _player.health.hp
	var at := Vector2(_player.global_position.x, _player.global_position.z).length()
	check(await _until(func() -> bool: return float(ring.call(&"reach")) >= at - 2.4, 3.0), "the ring near him")
	_player.control_enabled = true
	check(_player.dash_toward(Vector3.FORWARD), "control: he dashed at the desk")
	check(await _until(func() -> bool: return _in_group(CIRCULAR.GROUP).is_empty(), 4.0), "it went out")
	check_near(_player.health.hp, hp, "no damage through it")
	return true


## Control: a dash away from the ring does not save him (it catches him after).
func test_a_dash_away_is_caught() -> bool:
	_knob(&"player/max_hp", 1000.0)
	_knob(&"kadr/ring_gaps_early", 0.0)
	var kadr := _still()
	_player.global_position = Vector3(0.0, 0.0, 3.5)
	await physics_frames(2)
	var ring := _ring(kadr)
	if ring == null:
		check(false, "one ring")
		return true
	var hp := _player.health.hp
	check(await _until(func() -> bool: return float(ring.call(&"reach")) >= 2.6, 3.0), "the ring near him")
	_player.control_enabled = true
	_player.dash_toward(Vector3.BACK)
	check(await _until(func() -> bool: return _in_group(CIRCULAR.GROUP).is_empty(), 4.0), "it went out")
	check(_player.health.hp < hp - 0.01, "caught")
	return true


## Task 85.2: from «Анкета» (kadr/ring_gaps_from 0) a ring has gaps - kadr/ring_gaps_early before «Взыскания».
func test_early_rings_have_their_gaps() -> bool:
	var kadr := _still()
	await physics_frames(2)
	check_eq(roundi(Tuning.f(&"kadr/ring_gaps_from", -1.0)), 0, "85.2 gaps from «Анкета»")
	for section in Kadrovik.WAVE.LATE_FROM:
		kadr.section = section
		var ring := _ring(kadr)
		if ring == null:
			check(false, "one ring")
			continue
		check_eq((ring.get(&"gaps") as Array).size(), roundi(Tuning.f(&"kadr/ring_gaps_early", 0.0)), "section %d: kadr/ring_gaps_early gaps" % section)
	_free_group(CIRCULAR.GROUP)
	return true


## Late sections (from «Взыскания»): kadr/ring_gaps gaps; standing in one - no hurt.
## Doubled: two rings kadr/ring_double apart.
func test_late_rings_have_gaps_and_come_doubled() -> bool:
	_knob(&"player/max_hp", 1000.0)
	var kadr := _still()
	await physics_frames(2)
	kadr.section = Kadrovik.WAVE.LATE_FROM
	var ring := _ring(kadr)
	if ring == null:
		check(false, "one ring")
		return true
	var gaps: Array = ring.get(&"gaps")
	check_eq(gaps.size(), roundi(Tuning.f(&"kadr/ring_gaps", 0.0)), "its gaps")
	var gap: Vector2 = gaps[0]
	_player.global_position = Vector3(cos(gap.x), 0.0, sin(gap.x)) * 5.0
	var hp := _player.health.hp
	check(await _until(func() -> bool: return _in_group(CIRCULAR.GROUP).is_empty(), 4.0), "it went out")
	check_near(_player.health.hp, hp, "in its gap - no hurt")
	_free_group(CIRCULAR.GROUP)
	kadr.moves.call(&"run", &"circular_double")
	check_eq(_in_group(CIRCULAR.GROUP).size(), 1, "the first ring at once")
	check(await _until(func() -> bool: return _in_group(CIRCULAR.GROUP).size() == 2, Tuning.f(&"kadr/ring_double", 0.0) + 0.2), "the second after it")
	return true


## «Резолюция» crossed: two lines at once, one along each axis of the hall.
func test_the_resolution_crossed() -> bool:
	var kadr := _still()
	await physics_frames(2)
	kadr.moves.call(&"run", &"resolution_cross")
	var lines := _in_group(RESOLUTION.GROUP)
	check_eq(lines.size(), 2, "two lines")
	var axes := lines.map(func(n: Node) -> bool: return bool(n.get(&"along_z")))
	check(axes.has(true) and axes.has(false), "along z and along x: %s" % [axes])
	return true
