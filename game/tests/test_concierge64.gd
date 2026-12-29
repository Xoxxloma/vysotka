## Rules §8яш.2: the concierge has two close attacks of her own (she never just stands and takes blows):
## А «Не положено!» - the hero within 2.5 m of her for 0.5 s on end: a red circle of 2.5 m,
## 0.7 / 0.6 / 0.5 s by her phase, then her keys round her - 15 and a push of 10 m/s away
## from her; not with her keys out. Б «Свисток в упор», from phase 1 - the hero within 3 m
## who struck her 3 times in the last 2 s: a red cone of 90° on 4 m, 0.5 s, then her
## whistle - no damage, a push of 12 m/s, the hero stunned 0.5 s. One every 2.5 s, both due -
## the other than the last. The other faces have none. Counted in her combos' tally.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const BOSS_SCENE := preload("res://enemies/boss.tscn")
const SOURCE := &"test_concierge64"
const FRAME := 1.0 / 60.0
const NEAR := 2.5
const HOLD := 0.5
const WINDUPS := [0.7, 0.6, 0.5]
const DAMAGE := 12.0
const PUSH := 10.0
const EVERY := 2.5
const BLAST_NEAR := 3.0
const BLAST_WINDUP := 0.5
const BLAST_PUSH := 12.0
const BLAST_STUN := 0.5

var _arena: Arena
var _player: Player
var _taken: Array[HitInfo] = []
var _stuns: Array[Array] = []


func _begin(persona: StringName = Boss.CONCIERGE, phase: int = 1) -> Boss:
	Tuning.remove_modifiers(SOURCE)
	Tuning.add_modifier(SOURCE, &"player/hurt_invuln", Tuning.Op.SET, 0.0)
	for knob: StringName in [&"boss/switch_sec_1", &"boss/switch_sec_2", &"boss/switch_sec_3_min", &"boss/switch_sec_3_max"]:
		Tuning.add_modifier(SOURCE, knob, Tuning.Op.SET, 1000.0)
	var layout := RoomLayout.new()
	layout.id = &"boss_room"
	layout.size = Vector2(24.0, 18.0)
	layout.player_spawn = Vector2(0.0, 4.0)
	layout.entry_points = PackedVector2Array([Vector2(-12.0, 0.0), Vector2(12.0, 0.0)])
	layout.entry_kinds = [RoomLayout.ENTRY_DOOR, RoomLayout.ENTRY_DOOR] as Array[StringName]
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = Vector3(0.0, 0.0, 4.0)
	add_node(_player)
	_taken = []
	_stuns = []
	_player.health.damaged.connect(func(hit: HitInfo) -> void: _taken.append(hit))
	if not Events.player_stunned.is_connected(_on_stunned):
		Events.player_stunned.connect(_on_stunned)
	var boss := BOSS_SCENE.instantiate() as Boss
	boss.setup(_player, _arena.nav)
	boss.position = Vector3.ZERO
	add_node(boss)
	await physics_frames(2)
	boss.become(persona)
	boss.own_moves = false
	boss.phase = phase
	return boss


func cleanup() -> void:
	if Events.player_stunned.is_connected(_on_stunned):
		Events.player_stunned.disconnect(_on_stunned)
	Tuning.remove_modifiers(SOURCE)
	if _player != null and is_instance_valid(_player):
		for group: StringName in [Groups.ENEMIES, BossKeysThrow.GROUP]:
			for node in _player.get_tree().get_nodes_in_group(group):
				if node is not Boss:
					node.queue_free()
	super()


## Her room gone, for the next _begin.
func _end(boss: Boss) -> void:
	for node: Node in [boss, _arena, _player]:
		if is_instance_valid(node):
			node.queue_free()
	await physics_frames(2)


func _on_stunned(seconds: float) -> void:
	_stuns.append([seconds, _player.velocity])


## The hero `away` m before her (+z), each frame, healed, for `seconds`; true when her
## answer began meanwhile (`began` then: the seconds it took).
func _hold(boss: Boss, away: float, seconds: float) -> float:
	var waited := 0.0
	while waited < seconds:
		_player.global_position = Flat.of(boss.global_position) + Vector3(0.0, 0.0, away)
		_player.velocity = Vector3.ZERO
		_player.health.heal(1000.0)
		await physics_frames(1)
		waited += FRAME
		if boss.concierge_moves.answering():
			return waited
	return -1.0


## The hero let go where he is: frames until her answer struck (her windup over).
func _until_struck(boss: Boss, away: float, most: float = 2.0) -> float:
	var waited := 0.0
	while boss.concierge_moves.answering() and waited < most:
		_player.global_position = Flat.of(boss.global_position) + Vector3(0.0, 0.0, away)
		await physics_frames(1)
		waited += FRAME
	return waited


func _rebuffs() -> Array[HitInfo]:
	var out: Array[HitInfo] = []
	for hit in _taken:
		if hit.tag == &"rebuff":
			out.append(hit)
	return out


func test_the_knobs_of_the_task() -> bool:
	var boss := await _begin()
	var want := {
		&"boss/concierge/rebuff_near": NEAR, &"boss/concierge/rebuff_hold": HOLD, &"boss/concierge/rebuff_windup_1": 0.7,
		&"boss/concierge/rebuff_windup_2": 0.6, &"boss/concierge/rebuff_windup_3": 0.5, &"boss/concierge/rebuff_damage": DAMAGE,
		&"boss/concierge/rebuff_push": PUSH, &"boss/concierge/close_every": EVERY, &"boss/concierge/blast_phase": 1.0,
		&"boss/concierge/blast_near": BLAST_NEAR, &"boss/concierge/blast_hits": 3.0, &"boss/concierge/blast_hits_sec": 2.0,
		&"boss/concierge/blast_windup": BLAST_WINDUP, &"boss/concierge/blast_arc": 90.0, &"boss/concierge/blast_range": 4.0,
		&"boss/concierge/blast_push": BLAST_PUSH, &"boss/concierge/blast_stun": BLAST_STUN,
	}
	for key: StringName in want:
		check_near(boss.tune(key), float(want[key]), "§8яш.2 `%s`" % key)
	return true


## А: 0.5 s close (68.3) - a red circle 0.7 s (phase 1), then 15 and 10 m/s away from her.
func test_the_rebuff_after_half_a_second_close() -> bool:
	var boss := await _begin()
	var began := await _hold(boss, 1.5, HOLD - 0.1)
	check(began < 0.0, "§8яш.2/68.3 not before 0.5 s close")
	began = await _hold(boss, 1.5, 0.2)
	check(began >= 0.0, "§8яш.2/68.3 at 0.5 s close her answer winds up")
	check(boss.telegraph.visible, "§8яш.2 its red circle on the floor")
	var hp := _player.health.hp
	var took := await _until_struck(boss, 1.5)
	check_near(took, WINDUPS[0], "§8яш.2 phase 1: 0.7 s", 2.5 * FRAME)
	var hits := _rebuffs()
	check_eq(hits.size(), 1, "§8яш.2 her keys hit him once")
	if hits.size() == 1:
		check_near(hits[0].amount, DAMAGE, "§8яш.2 for 15", 0.01)
		check_near(hits[0].knockback, PUSH, "§8яш.2 a push of 10 m/s", 0.01)
		check(hits[0].direction.dot(Vector3.BACK) > 0.95, "§8яш.2 away from her: %s" % hits[0].direction)
		check_near(hp - _player.health.hp, DAMAGE, "his health", 0.01)
	check(not boss.telegraph.visible, "the circle gone with the blow")
	check_eq(int(boss.combos.tally.get("rebuff", {}).get("count", 0)), 1, "§8яш.2 in her tally: once")
	check_eq(int(boss.combos.tally.get("rebuff", {}).get("hits", 0)), 1, "§8яш.2 and its hit")
	return true


## Out of the circle as it strikes: nothing; at 3 m no rebuff at all.
func test_out_of_the_circle_nothing() -> bool:
	var boss := await _begin()
	check(await _hold(boss, 1.5, 1.2) >= 0.0, "control: it winds up")
	await _until_struck(boss, NEAR + 1.0)
	check(_rebuffs().is_empty(), "§8яш.2 stepped out of the circle: unhit")
	await _end(boss)
	var far := await _begin()
	check(await _hold(far, 2.8, 2.5) < 0.0, "§8яш.2 2.8 m off her: no rebuff")
	return true


## Phases 2 and 3: 0.6 and 0.5 s.
func test_the_windup_by_phase() -> bool:
	for phase in [2, 3]:
		var boss := await _begin(Boss.CONCIERGE, phase)
		check(await _hold(boss, 1.5, 1.2) >= 0.0, "control: it winds up in phase %d" % phase)
		check_near(await _until_struck(boss, 1.5), WINDUPS[phase - 1], "§8яш.2 phase %d: %.1f s" % [phase, WINDUPS[phase - 1]], 2.5 * FRAME)
		await _end(boss)
	return true


## One every 2.5 s (68.3): held close after it, the next no sooner.
func test_one_every_2_5_s() -> bool:
	var boss := await _begin()
	await _hold(boss, 1.5, 1.2)
	await _until_struck(boss, 1.5)
	var again := await _hold(boss, 1.5, EVERY + 1.0)
	check(again >= EVERY - 2.0 * FRAME, "§8яш.2/68.3 the next no sooner than 2.5 s: %.2f" % again)
	check(again > 0.0 and again <= EVERY + 3.0 * FRAME, "§8яш.2 but then (held close all along): %.2f" % again)
	return true


## Her keys out (thrown): no rebuff; the other faces: none.
func test_no_rebuff_with_keys_out_or_another_face() -> bool:
	var boss := await _begin()
	boss.tenants.set_keys_out(true)
	check(await _hold(boss, 1.5, 1.5) < 0.0, "§8яш.2 her keys out: no rebuff")
	boss.tenants.set_keys_out(false)
	for persona: StringName in [Boss.COOK, Boss.CLEANER]:
		boss.become(persona)
		check(await _hold(boss, 1.5, 1.5) < 0.0, "§8яш.2 the %s has none" % persona)
	return true


## Б from phase 1 (68.3): 3 of his blows in 2 s within 3 m - a cone 0.5 s, no damage, 12 m/s, 0.5 s stunned.
func test_the_whistle_point_blank() -> bool:
	var boss := await _begin(Boss.CONCIERGE, 1)
	# 2.8 m: within Б's 3, out of А's 2.5.
	await _hold(boss, 2.8, 0.1)
	for i in 2:
		boss.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, _player, Vector3.FORWARD, 0.0))
		check(await _hold(boss, 2.8, 0.2) < 0.0, "§8яш.2 not at %d blows" % (i + 1))
	boss.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, _player, Vector3.FORWARD, 0.0))
	var began := await _hold(boss, 2.8, 0.3)
	check(began >= 0.0, "§8яш.2 three blows in 2 s close: her whistle winds up")
	check(boss.telegraph.visible, "§8яш.2 its red cone")
	var hp := _player.health.hp
	var took := await _until_struck(boss, 2.8)
	check_near(took, BLAST_WINDUP, "§8яш.2 0.5 s", 2.5 * FRAME)
	check_near(_player.health.hp, hp, "§8яш.2 no damage", 0.01)
	check_eq(_stuns.size(), 1, "§8яш.2 he is stunned")
	if _stuns.size() == 1:
		check_near(float(_stuns[0][0]), BLAST_STUN, "§8яш.2 for 0.5 s", 0.001)
		var velocity: Vector3 = _stuns[0][1]
		check(Flat.of(velocity).length() >= BLAST_PUSH - 0.5 and velocity.normalized().dot(Vector3.BACK) > 0.9, "§8яш.2 thrown back at 12 m/s: %s" % velocity)
	check_eq(int(boss.combos.tally.get("blast", {}).get("count", 0)), 1, "§8яш.2 in her tally")
	return true


## §8яъ: a chamber's flight is his dash, and nothing pushes or stuns him in it: the whistle passes him as it does a dash.
func test_the_whistle_passes_one_in_a_flight() -> bool:
	var boss := await _begin(Boss.CONCIERGE, 1)
	await _hold(boss, 2.8, 0.1)
	for i in 3:
		boss.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, _player, Vector3.FORWARD, 0.0))
	check(await _hold(boss, 2.8, 0.3) >= 0.0, "control: her whistle winds up")
	_player.launch(Vector3.LEFT, 1.0, BLAST_WINDUP * 3.0, Hero.Flight.AS_DASH)
	await _until_struck(boss, 2.8)
	check(_player.is_launching(), "control: he flies yet")
	check(not boss.concierge_moves.answering(), "control: she whistled")
	check(_stuns.is_empty(), "§8яъ and he is not stunned")
	return true


## Б: blows older than 2 s do not count; blown in phase 1 (68.3: from phase 1, was 2).
func test_no_whistle_for_old_blows() -> bool:
	var boss := await _begin(Boss.CONCIERGE, 1)
	await _hold(boss, 2.8, 0.1)
	for i in 3:
		boss.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, _player, Vector3.FORWARD, 0.0))
		check(await _hold(boss, 2.8, 1.05) < 0.0, "§8яш.2 3 blows over 2.1 s: none (blow %d)" % (i + 1))
	check(_stuns.is_empty(), "nobody stunned")
	return true


## The rebuff alone first; then both due as the 2.5 s run out (held close, struck all along):
## the whistle, the other than the last; then the rebuff again.
func test_both_due_they_alternate() -> bool:
	var boss := await _begin(Boss.CONCIERGE, 2)
	var picks: Array[StringName] = []
	check(await _hold(boss, 1.5, 1.2) >= 0.0, "control: the rebuff at 1 s")
	picks.append(boss.concierge_moves.answer())
	await _until_struck(boss, 1.5)
	for round in 2:
		var waited := 0.0
		while not boss.concierge_moves.answering() and waited < EVERY + 1.0:
			boss.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, _player, Vector3.FORWARD, 0.0))
			await _hold(boss, 1.5, 0.3)
			waited += 0.3
		picks.append(boss.concierge_moves.answer())
		await _until_struck(boss, 1.5)
	check_eq(picks, [&"rebuff", &"blast", &"rebuff"] as Array[StringName], "§8яш.2 both due: the other than the last")
	return true
