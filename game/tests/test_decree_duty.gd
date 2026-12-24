## Rules §8яэ.3 «Ответственное лицо»: one ordinary enemy of the room answers for all - the hero's blows do
## `decree/duty_share` to the others, the whole to him; he falls - `decree/duty_gap` of whole damage, then the next, the
## farthest from the hero; over for good in the last wave with `decree/duty_least` alive. Pits and the room's hazards
## in full. A halved blow lands dull (HitInfo.muffled); the mark stands over him.
extends TestCase

const DUTY := preload("res://run/decrees/duty.gd")
const LOOK := preload("res://art/duty_look.gd")
const DirectorStub := preload("res://tests/stubs/director_stub.gd")
const HeroStub := preload("res://tests/stubs/hero_stub.gd")
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const BRUTE_SCENE := preload("res://enemies/brute.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const HP := 10000.0
const BLOW := 100.0
const STEP := 0.1

var _hero: HeroStub
var _waves: WaveDirector
var _board: LedBoard
var _duty: DUTY
## What the decree's mark on the HUD was told, in turn.
var _told: Array[String] = []
var _open_line: String = Strings.of(&"DECREE_DUTY_OPEN")


## A room of the decree: the hero at its middle, no wave of its own - the enemies are put in by _enemy(). The first of
## two waves, so the rule is on however few they are; _last_wave() is the second.
func _room() -> void:
	var arena := Arena.new()
	add_node(arena)
	_board = LedBoard.new()
	arena.add_child(_board)
	_hero = HeroStub.new()
	add_node(_hero)
	_waves = WaveDirector.new()
	add_node(_waves)
	_waves.wave_index = 0
	_waves.wave_count = 2
	_duty = Decree.make(&"duty") as DUTY
	var scenes: Dictionary[StringName, PackedScene] = {}
	_duty.setup(DirectorStub.new(), arena, _hero, _waves, 1, scenes, null)
	add_node(_duty.director)
	add_node(_duty)
	_told = []
	_duty.count_told.connect(func(text: String) -> void: _told.append(text))
	_duty.start()


func _last_wave() -> void:
	_waves.wave_index = _waves.wave_count - 1


## An enemy `far` metres from the hero, in the room's count.
func _enemy(far: float, elite: bool = false) -> Actor:
	var enemy := StubEnemy.new()
	enemy.position = Vector3(far, 0.0, 0.0)
	enemy.health.max_hp = HP
	if elite:
		enemy.make_elite()
	add_node(enemy)
	_waves.adopt(enemy)
	return enemy


## The room's mark (LOOK).
func _mark() -> Node3D:
	for node in tree.root.find_children("*", "Node3D", true, false):
		if node is LOOK and (_duty.arena.is_ancestor_of(node) or _duty.is_ancestor_of(node)):
			return node as Node3D
	return null


## The enemy the mark stands over - who the player sees answer; null with none shown.
func _marked() -> Actor:
	var mark := _mark()
	if mark == null or not mark.visible:
		return null
	for body in _waves.get_enemies():
		if Flat.distance(body.global_position, mark.global_position) < 0.1:
			return body as Actor
	return null


## The damage of one blow (BLOW) on `enemy`.
func _blow(enemy: Actor, kind: StringName = HitInfo.KIND_MELEE, from: Node = null, tag: StringName = &"") -> float:
	var before := enemy.health.hp
	enemy.health.apply_hit(HitInfo.make(BLOW, kind, from, Vector3.ZERO, 0.0, tag))
	return before - enemy.health.hp


func _kill(enemy: Actor) -> void:
	enemy.health.apply_hit(HitInfo.make(HP * 10.0, HitInfo.KIND_MELEE, _hero))


## `sec` of the decree, a STEP at a time.
func _pass(sec: float) -> void:
	var left := sec
	while left > 0.0:
		_duty.tick(STEP)
		left -= STEP


func _share() -> float:
	return BLOW * _duty.knob(&"decree/duty_share")


func test_one_answers_for_all() -> bool:
	_room()
	_enemy(3.0)
	var far := _enemy(9.0)
	var elite := _enemy(12.0, true)
	var near := _enemy(5.0)
	check_near(_blow(near), BLOW, "control: nobody named yet - in full")
	_duty.tick(STEP)
	check_eq(_marked(), far, "the farthest ordinary one, never the elite beyond him")
	for kind: StringName in [HitInfo.KIND_MELEE, HitInfo.KIND_THROW, HitInfo.KIND_DRUM]:
		check_near(_blow(near, kind), _share(), "%s on another: decree/duty_share of it" % kind)
		check_near(_blow(far, kind), BLOW, "%s on him: in full" % kind)
	check_near(_blow(elite), _share(), "the elite he answers for too")
	check_near(_blow(near, HitInfo.KIND_AREA, _hero), _share(), "the hero's own area blow is his")
	var late := _enemy(20.0)
	_duty.tick(STEP)
	check_eq(_marked(), far, "one who comes later and farther does not take it over")
	check_near(_blow(late), _share(), "and is answered for as he comes")
	return true


## The room's own harm asks no one: a pit (true damage), its things even when the hero set them off, enemies' blows.
func test_the_room_s_harm_is_whole() -> bool:
	_room()
	var near := _enemy(3.0)
	var far := _enemy(9.0)
	_duty.tick(STEP)
	check_eq(_marked(), far, "control: named")
	check_near(_blow(near), _share(), "control: halved")
	for tag: StringName in EnvTarget.TAGS.values():
		check_near(_blow(near, HitInfo.KIND_DRUM, _hero, tag), BLOW, "the room's %s in full" % tag)
	check_near(_blow(near, HitInfo.KIND_AREA, null), BLOW, "a machine's blow in full")
	check_near(_blow(near, HitInfo.KIND_AREA, far), BLOW, "another enemy's in full")
	var fall := HitInfo.make(HP * 10.0, HitInfo.KIND_THROW, _hero, Vector3.ZERO, 0.0, HitInfo.TAG_SHAFT)
	fall.true_damage = true
	near.health.apply_hit(fall)
	check(near.health.is_dead(), "a pit kills as ever")
	return true


func test_he_falls_and_the_next_is_named() -> bool:
	_room()
	var near := _enemy(3.0)
	var middle := _enemy(6.0)
	var far := _enemy(9.0)
	_duty.tick(STEP)
	_kill(far)
	check_near(_blow(near), BLOW, "he is down: in full at once")
	_duty.tick(STEP)
	check_eq(_marked(), null, "nobody answers in the gap")
	check_eq(_told, [_open_line] as Array[String], "the line by the decree's mark at once, once")
	check(_board.shown != _open_line, "not on the board, where it would run past the next one's naming")
	_pass(_duty.knob(&"decree/duty_gap") - STEP * 2.0)
	check_eq(_marked(), null, "decree/duty_gap not over")
	check_eq(_told, [_open_line] as Array[String], "the line stays")
	check_near(_blow(near), BLOW, "still in full")
	_pass(STEP * 3.0)
	check_eq(_marked(), middle, "the next: the farthest left")
	check_eq(_told, [_open_line, ""] as Array[String], "the line gone with him named")
	check_eq(_board.reaction_waiting(), Strings.of(&"DECREE_DUTY_BOARD_1"), "the board names him")
	check_near(_blow(near), _share(), "halved again")
	check_eq([_duty.counters["named"], _duty.counters["fell"]], [2.0, 1.0], "the record")
	return true


## The first is told from the whole wave: while one is still coming in nobody is named, no longer than decree/duty_gap.
func test_the_first_is_named_with_the_wave_in() -> bool:
	_room()
	_enemy(3.0)
	var coming := _enemy(9.0) as StubEnemy
	coming.on_its_way = true
	_duty.tick(STEP)
	check_eq(_marked(), null, "one still on his way in: nobody yet")
	check_eq(_told, [] as Array[String], "before the first one no line")
	coming.on_its_way = false
	_duty.tick(STEP)
	check_eq(_marked(), coming, "all in: the farthest of them")
	_room()
	var early := _enemy(3.0)
	(_enemy(9.0) as StubEnemy).on_its_way = true
	_pass(_duty.knob(&"decree/duty_gap") + STEP)
	check_eq(_marked(), early, "decree/duty_gap into the fight: of those in")
	return true


func test_over_with_the_last_wave_s_last() -> bool:
	_room()
	var enemies: Array[Actor] = []
	for n in roundi(_duty.knob(&"decree/duty_least")) + 1:
		enemies.append(_enemy(3.0 + n))
	_last_wave()
	_duty.tick(STEP)
	check(_marked() != null, "control: more than decree/duty_least alive - named")
	_kill(_marked())
	_duty.tick(STEP)
	_pass(_duty.knob(&"decree/duty_gap") * 2.0)
	check_eq(_told, [_open_line] as Array[String], "decree/duty_least left: over, the line stays to the fight's end")
	check_eq(_marked(), null, "nobody named any more")
	check_near(_blow(enemies[0]), BLOW, "the last ones in full")
	_duty.cleared()
	check_eq(_told, [_open_line, ""] as Array[String], "the room cleared: the line gone")
	# He may be among the last two: the others are open all the same.
	_room()
	_enemy(3.0)
	var dying := _enemy(4.0)
	_enemy(9.0)
	_last_wave()
	_duty.tick(STEP)
	_kill(dying)
	_duty.tick(STEP)
	check_eq(_told, [_open_line] as Array[String], "over with him alive: the line too")
	# A room as small from its start never had anyone to answer.
	_room()
	_enemy(3.0)
	_last_wave()
	_pass(_duty.knob(&"decree/duty_gap") * 2.0)
	check_eq(_told, [] as Array[String], "nobody was ever named: no line")
	# The two of another wave than the last keep the rule.
	_room()
	_enemy(3.0)
	_enemy(4.0)
	_duty.tick(STEP)
	check(_marked() != null, "not the last wave: named among as few")
	return true


func test_silent_with_elites_alone() -> bool:
	_room()
	var elite := _enemy(4.0, true)
	_enemy(8.0, true)
	_duty.tick(STEP)
	check_eq(_marked(), null, "no ordinary enemy: nobody named")
	check_near(_blow(elite), BLOW, "in full")
	var plain := _enemy(2.0)
	_duty.tick(STEP)
	check_eq(_marked(), plain, "an ordinary one came: he is named")
	_duty.finish()
	check_near(_blow(elite), BLOW, "the room left: the rule off every one")
	return true


## With the brute's armour (x of the fists) and an elite's shield: the shares multiply, a front blow on the shield is
## refused as ever; a shot breaks both. A halved blow lands dull, the mark stands over the one who answers.
func test_with_the_guards_and_its_look() -> bool:
	_room()
	Guards.new_run()
	var brute := BRUTE_SCENE.instantiate() as Brute
	var shielded := CREEP_SCENE.instantiate() as Enemy
	shielded.make_elite()
	EliteShield.give(shielded)
	for enemy: Enemy in [brute, shielded]:
		enemy.setup(null, null)
		enemy.position = Vector3(2.0 if enemy == brute else -2.0, 0.0, 0.0)
		add_node(enemy)
		_waves.adopt(enemy)
	var far := _enemy(9.0)
	await physics_frames(2)
	_duty.tick(STEP)
	check_eq(_marked(), far, "control: named")
	var dull: Array[bool] = []
	var listen := func(_enemy_hit: Actor, hit: HitInfo) -> void: dull.append(hit.muffled)
	Events.enemy_hit.connect(listen)
	check_near(_blow(brute), _share() * Guards.tuned(&"brute/armor_fist_scale"), "the armour's scale on the half")
	check(brute.armor().hits() == 1, "the blow counted on the armour")
	_blow(far)
	check_near(_blow(shielded, HitInfo.KIND_MELEE, _front_of(shielded)), 0.0, "a front blow on the shield refused")
	check_near(_blow(shielded, HitInfo.KIND_DRUM, _hero, &"ram"), _share(), "a shot breaks the shield, half its damage")
	Events.enemy_hit.disconnect(listen)
	check_eq(dull, [true, true] as Array[bool], "the halved blows that landed are dull (the stand-in tells of none)")
	check_eq(_duty.counters["halved"], 2.0, "and counted")
	_kill(far)
	_duty.tick(STEP)
	check(_mark() != null and not _mark().visible, "the mark gone with him")
	return true


## A body right before `enemy`, the way he faces.
func _front_of(enemy: Enemy) -> Node3D:
	var from := Node3D.new()
	from.position = enemy.position + enemy.facing * 1.5
	add_node(from)
	return from
