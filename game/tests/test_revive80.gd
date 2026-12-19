## Task 80 (rules §8л.17, «Возрождение»): the doctor's two rows - «Вторая попытка» the
## extra lives a run (+1 / +2 / +3), «Живучесть» the health a revive stands up with
## (40 / 50 / 60 % of the most - task 80.2; 25 % without it). «Вторая попытка» opens on
## tier 2 (after the first win over the Trio), «Живучесть» on tier 3 (task 80.2). At 0 health with a life left the hero
## stands up where he is, one life less, 2 s invulnerable, and the enemies near him are
## thrown away by a wave of no damage; with none he dies as ever. A fall down the shaft
## with a life: he stands up on the safe floor by its edge. The run log's «revive». The
## numbers are the task's (docs/tasks/80_extra_lives.md).
extends TestCase

const SOURCE := &"test_revive80"
const PLAYER_SCENE := preload("res://player/player.tscn")
const DUMMY_SCENE := preload("res://enemies/dummy.tscn")
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
## The task's numbers.
const BARE_SHARE := 0.25
const INVULN_SEC := 2.0
const SHAFT := Rect2(-1.5, -10.0, 3.0, 3.0)

var _director: RunDirector
var _player: Player
var _log: RunLog
var _lives_seen: Array[int] = []


func cleanup() -> void:
	for signal_name: StringName in [&"lives_changed"]:
		for connection: Dictionary in Events.get_signal_connection_list(signal_name):
			if connection["callable"].get_object() == self:
				Events.disconnect(signal_name, connection["callable"])
	for action: StringName in [&"move_up", &"dash"]:
		Input.action_release(action)
	super.cleanup()
	MetaPerks.clear()
	Tuning.remove_modifiers(SOURCE)
	Tuning.set_value(&"meta/perks", MetaPerks.TUNING[&"meta/perks"])
	Tuning.set_value(&"meta/enabled", MetaPerks.TUNING[&"meta/enabled"])


## A run with the real hero and director, `steps` bought; lives laid at the shelter's door.
func _run(steps: Dictionary) -> void:
	for id: StringName in steps:
		MetaStore.set_steps(id, int(steps[id]))
	Tuning.add_modifier(SOURCE, &"meta/shop", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"wave/spawn_telegraph", Tuning.Op.SET, 0.0)
	var arena := Arena.new()
	add_node(arena)
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	var waves := WaveDirector.new()
	add_node(waves)
	_director = RunDirector.new()
	add_node(_director)
	var scenes: Dictionary[StringName, PackedScene] = {
		&"creep": StubEnemy.make_scene(&"creep", "Крип"),
		&"brute": StubEnemy.make_scene(&"brute", "Громила"),
		&"support": StubEnemy.make_scene(&"support", "Поддержка"),
		&"shooter": StubEnemy.make_scene(&"shooter", "Стрелок"),
		RunDirector.BOSS: StubEnemy.make_scene(RunDirector.BOSS, "Трёхликая"),
	}
	_director.setup(arena, _player, waves, scenes)
	_log = RunLog.new()
	add_node(_log)
	_log.setup(_director, null, _player)
	_lives_seen.clear()
	Events.lives_changed.connect(_on_lives)
	_director.begin(8080)
	await physics_frames(2)


func _on_lives(count: int) -> void:
	_lives_seen.append(count)


func _lethal() -> HitInfo:
	var hit := HitInfo.make(_player.health.hp + 50.0, HitInfo.KIND_CONTACT, null, Vector3.FORWARD, 0.0)
	hit.true_damage = true
	return hit


func _dead() -> bool:
	return _player.health.is_dead() or _director.state == RunDirector.State.DEAD


func test_the_rows_and_their_numbers() -> bool:
	MetaStore.add_scrap(10000)
	var doctor: Array = MetaPerks.rows(MetaPerks.DOCTOR).map(func(row: Dictionary) -> StringName: return row["id"])
	check_eq(doctor.slice(-2), [&"second_wind", &"revive_hp"], "the doctor's last two rows")
	for id: StringName in [&"second_wind", &"revive_hp"]:
		check_eq(MetaPerks.state(id), MetaPerks.LOCKED, "«%s» locked at tier 1" % id)
	check_eq(MetaPerks.opens_on(&"second_wind"), 2, "80.2 «Вторая попытка» opens on tier 2 (meta/second_wind/tier)")
	check_eq(MetaPerks.opens_on(&"revive_hp"), 3, "80.2 «Живучесть» opens on tier 3 (meta/revive_hp/tier)")
	MetaPerks.open_tier(2)
	check_eq(MetaPerks.state(&"second_wind"), MetaPerks.BUY, "80.2 «Вторая попытка» sold after the first win over the Trio (tier 2)")
	check_eq(MetaPerks.state(&"revive_hp"), MetaPerks.LOCKED, "80.2 «Живучесть» still locked at tier 2")
	check_eq([MetaPerks.price_of(&"second_wind", 1), MetaPerks.price_of(&"second_wind", 2), MetaPerks.price_of(&"second_wind", 3)], [410, 1020, 2040], "«Вторая попытка» 410 / 1020 / 2040")
	check_eq([MetaPerks.price_of(&"revive_hp", 1), MetaPerks.price_of(&"revive_hp", 2), MetaPerks.price_of(&"revive_hp", 3)], [300, 600, 1200], "«Живучесть» 300 / 600 / 1200")
	MetaPerks.open_tier(3)
	for step in 3:
		check(MetaPerks.buy(&"second_wind"), "«Вторая попытка» step %d sold at tier 3" % (step + 1))
		check(MetaPerks.buy(&"revive_hp"), "«Живучесть» step %d sold at tier 3" % (step + 1))
	check_eq(MetaPerks.lives(), 3, "+3 lives on three steps (the author: up to three)")
	check_near(MetaPerks.revive_share_now(), 0.60, "80.2 «Живучесть» 3: 60 %")
	check_near(MetaPerks.revive_share(2), 0.50, "80.2 step 2: 50 %")
	check_near(MetaPerks.revive_share(1), 0.40, "step 1: 40 %")
	check_near(MetaPerks.revive_share(0), BARE_SHARE, "none: 25 %")
	check(MetaPerks.line(&"revive_hp", 1).contains("40 %") and MetaPerks.line(&"revive_hp", 1).contains("«Второй попыткой»"), "its line says it works with «Вторая попытка» only: %s" % MetaPerks.line(&"revive_hp", 1))
	check(MetaPerks.line(&"second_wind", 2).contains("+2 жизни"), "«Вторая попытка» 2: +2 lives: %s" % MetaPerks.line(&"second_wind", 2))
	# The tier a knob: moved to 3, «Вторая попытка» locked at tier 2 again.
	MetaPerks.wipe()
	MetaPerks.open_tier(2)
	Tuning.add_modifier(SOURCE, &"meta/second_wind/tier", Tuning.Op.SET, 3.0)
	check_eq(MetaPerks.state(&"second_wind"), MetaPerks.LOCKED, "meta/second_wind/tier 3: locked at tier 2")
	Tuning.add_modifier(SOURCE, &"meta/revive_hp/tier", Tuning.Op.SET, 2.0)
	check_eq(MetaPerks.state(&"revive_hp"), MetaPerks.BUY, "meta/revive_hp/tier 2: «Живучесть» on its own knob, sold at tier 2")
	return true


## One life, no «Живучесть»: stands up with 25 %, invulnerable 2 s, near enemies thrown
## unhurt, the HUD's count 1 then 0; the second death is a death.
func test_one_life_stands_up_at_25_then_dies() -> bool:
	await _run({&"second_wind": 1})
	check_eq(_player.revive.lives, 1, "«Вторая попытка» 1: one life given at the shelter's door")
	check(_lives_seen.has(1), "Events.lives_changed told the HUD 1: %s" % [_lives_seen])
	var dummy := DUMMY_SCENE.instantiate() as Enemy
	dummy.position = _player.global_position + Vector3(1.5, 0.0, 0.0)
	add_node(dummy)
	var far := DUMMY_SCENE.instantiate() as Enemy
	far.position = _player.global_position + Vector3(-9.0, 0.0, 0.0)
	add_node(far)
	await physics_frames(2)
	var dummy_hp := dummy.health.hp
	var at := _player.global_position
	_player.health.apply_hit(_lethal())
	check(not _dead(), "with a life he does not die")
	check_near(_player.health.hp, _player.health.max_hp * BARE_SHARE, "stands up with 25 % of the most", 0.01)
	check_eq(_player.revive.lives, 0, "one life spent")
	check(_lives_seen.back() == 0, "the HUD told 0")
	check(_player.global_position.distance_to(at) < 0.01, "where he stood")
	check(dummy.knockback_velocity().x > 1.0, "the enemy near him thrown away: %s" % dummy.knockback_velocity())
	check_near(dummy.health.hp, dummy_hp, "with no damage", 0.01)
	check(far.knockback_velocity().is_zero_approx(), "one 9 m off left alone")
	var hp := _player.health.hp
	check(not _player.health.apply_hit(_lethal()), "invulnerable right after")
	await seconds(INVULN_SEC - 0.3)
	check(not _player.health.apply_hit(_lethal()), "still at 1.7 s")
	check_near(_player.health.hp, hp, "nothing taken", 0.01)
	await seconds(0.5)
	check(_player.health.apply_hit(_lethal()), "past 2 s a hit lands")
	await physics_frames(1)
	check(_dead(), "the second death with no life left is a death")
	var events: Array = _log.snapshot().get("events", [])
	var revives := events.filter(func(event: Dictionary) -> bool: return event.get("type", "") == "revive")
	check_eq(revives.size(), 1, "the run log: one «revive»")
	if not revives.is_empty():
		var event: Dictionary = revives[0]
		check(event.has("room") and event.has("level") and event.has("tier") and event.has("killer") and event.has("attack"), "its room, tier, killer, attack: %s" % event)
		check_near(float(event.get("hp", 0.0)), _player.health.max_hp * BARE_SHARE, "its health after", 0.01)
	var record := PlaytestExport.summary(_log.snapshot())
	check_eq((record["run"]["revives"] as Array).size(), 1, "the playtest record's run.revives")
	return true


func test_revive_hp_2_stands_up_at_50() -> bool:
	await _run({&"second_wind": 2, &"revive_hp": 2})
	check_eq(_player.revive.lives, 2, "«Вторая попытка» 2: two lives")
	_player.health.apply_hit(_lethal())
	check(not _dead(), "alive")
	check_near(_player.health.hp, _player.health.max_hp * 0.50, "80.2 «Живучесть» 2: 50 % of the most", 0.01)
	check_eq(_player.revive.lives, 1, "one left")
	return true


func test_without_the_meta_he_dies_at_once() -> bool:
	await _run({&"revive_hp": 3})
	check_eq(_player.revive.lives, 0, "«Живучесть» alone gives no life")
	_player.health.apply_hit(_lethal())
	await physics_frames(1)
	check(_dead(), "no life: a death")
	return true


func test_meta_enabled_0_no_lives() -> bool:
	Tuning.set_value(&"meta/enabled", 0.0)
	await _run({&"second_wind": 3})
	check_eq(_player.revive.lives, 0, "meta/enabled 0: what is bought does not act")
	_player.health.apply_hit(_lethal())
	await physics_frames(1)
	check(_dead(), "a death")
	return true


## A dash into the shaft with a life and little health: the fall's 25 would kill - he
## stands up on the safe floor by the edge with 25 %.
func test_the_shaft_with_a_life() -> bool:
	MetaStore.set_steps(&"second_wind", 1)
	MetaPerks.apply()
	var layout := RoomLayout.new()
	layout.id = &"revive_shaft"
	layout.size = Vector2(20.0, 20.0)
	layout.player_spawn = Vector2(0.0, 8.0)
	layout.shaft = SHAFT
	var arena := Arena.new()
	arena.layout = layout
	add_node(arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = Vector3(0.0, 0.0, -5.5)
	add_node(_player)
	await physics_frames(3)
	_player.revive.give(MetaPerks.lives())
	check_eq(_player.revive.lives, 1, "control: one life")
	_player.health.hp = 10.0
	Input.action_press(&"move_up")
	await physics_frames(1)
	Input.action_press(&"dash")
	await physics_frames(2)
	Input.action_release(&"dash")
	await seconds(0.3)
	Input.action_release(&"move_up")
	await physics_frames(2)
	check(not _player.health.is_dead(), "the fall with a life: alive")
	check_eq(_player.revive.lives, 0, "a life spent")
	check_near(_player.health.hp, _player.health.max_hp * BARE_SHARE, "25 % of the most", 0.01)
	var at := _player.global_position
	check(not arena.over_pit(at, Player.BODY_RADIUS), "on the safe floor: %s" % at)
	check(at.z > -7.0 and at.z < -5.0, "by the edge he went over: %s" % at)
	return true
