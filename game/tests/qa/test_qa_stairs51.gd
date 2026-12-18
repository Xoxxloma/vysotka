## Acceptance, task 51 point 7 (docs/tasks/51_playtest_task50.md; rules §8с.14's last line, §8яу.27,
## §8яу.35), the author on build task-50, told that after a boss come the stairs (+50) and the stash
## (+50): «тогда схрон как бы и не нужен, я думал что там сразу новый уровень». The lead's rule:
## - the stash off by default (`stash/on` 0): between the tiers one room - the stairs
##   (`t2/stair_heal` 50 as before); no stash's medkit in the run;
## - the stash's card moves onto the stairs: the choice of three upgrades, after a boss none under
##   «отлаженная» (§8яу.27: «выбор после победы над боссом — все три карты не ниже редкой»); in the
##   run's record its place's type `stairway`.
## In the real game (main.tscn), as a run goes: the Trio falls, her door, the stairs, E by the card,
## a key for the card, E at the way up - tier 2's room 1.
## Read by the code's names: RunDirector.room_type(), on_stairs(), basement_exit(), get_rewards(),
## get_upgrade_pickups(), offered_upgrades(), taken_upgrades(); Upgrades.card(id) (rarity: -1 none,
## 0 / 1 / 2); the cards' screen (overlay.cards); RunLog.snapshot()'s tier.choices.
extends "res://tests/qa/qa_base.gd"

const STAIRWAY := &"stairway"
const STASH := &"stash"
## Task 79.8 (the author: «50 между уровнями тоже нет»): 0 (was 50) - the doctor's «Отдых» alone (none here).
const STAIR_HEAL := 0.0
const RUN := {
	&"run/structure": 1.0, &"run/tiers": 2.0, &"run/rewards": 1.0, &"drum/preset": 7.0,
	&"grab/enabled": 0.0, &"psychosis/bonus_max": 0.0,
	&"wave/spawn_telegraph": 0.0, &"env/count_max": 0.0, &"creep/damage": 0.0,
	&"shooter/rivet_damage": 0.0, &"brute/damage": 0.0, &"player/max_hp": 1000.0,
}


func _fresh_meta() -> void:
	MetaStore.path = qa_meta_path("stairs51")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.add_story_return()
	MetaStore.reach_tier(2)
	MetaStore.set_breakthroughs(1)


func _start(run_seed: int, more: Dictionary = {}) -> void:
	_fresh_meta()
	await start_main(run_seed, RUN.merged(more, true))
	no_hit_stop()
	await physics_frames(5)


func _done() -> void:
	await finish()
	Tuning.remove_modifiers(&"tier_rewards")
	Upgrades.clear()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.path = ""
	if ResourceLoader.exists("res://story/story_director.gd"):
		(load("res://story/story_director.gd") as GDScript).set(&"pending_summary", {})


func _type() -> StringName:
	return director.call(&"room_type")


func _hurt_to(hp: float) -> void:
	player.health.hp = hp
	player.health.changed.emit(player.health.hp, player.health.max_hp)


func _cards() -> Array:
	return director.call(&"get_upgrade_pickups")


func _taken_count() -> int:
	var taken: Dictionary = director.call(&"taken_upgrades")
	var count := 0
	for id: StringName in taken:
		count += int(taken[id])
	return count


## The Trio of the room (the enemy with a persona).
func _her() -> Node3D:
	for enemy in waves.get_enemies():
		if is_instance_valid(enemy) and enemy.get(&"persona") != null:
			return enemy
	return null


## She falls for real (her health to nought, her creeps killed): true at Events.boss_fell.
func _her_fall() -> bool:
	var fell_now: Array[bool] = [false]
	var on_fell := func(_boss: Node3D) -> void: fell_now[0] = true
	Events.boss_fell.connect(on_fell)
	var steps := 0
	while not fell_now[0] and steps < 60 * 25:
		var boss := _her()
		if boss != null and steps % 30 == 0:
			var health: Variant = boss.get(&"health")
			if not (health is Health) and boss.has_node(^"Health"):
				health = boss.get_node(^"Health")
			if health is Health and (health as Health).hp > 0.0:
				(health as Health).invulnerable = false
				(health as Health).apply_hit(HitInfo.make((health as Health).hp + 10000.0, HitInfo.KIND_MELEE, player))
		for enemy in waves.get_enemies():
			if enemy != boss and is_instance_valid(enemy) and enemy is Enemy and (enemy as Enemy).is_active():
				kill(enemy)
		await physics_frames(1)
		steps += 1
	Events.boss_fell.disconnect(on_fell)
	await physics_frames(10)
	return fell_now[0]


## E at the stairs' way up (standing in its doorway): true once the room after the stairs is built.
func _up_the_stairs() -> bool:
	var exit: Node3D = director.call(&"basement_exit")
	if exit == null:
		return false
	var nearest: Door = null
	for door in arena.get_doors():
		if nearest == null or door.global_position.distance_to(exit.global_position) < nearest.global_position.distance_to(exit.global_position):
			nearest = door
	var stand := exit.global_position
	if nearest != null:
		stand = nearest.get_entry_point() + nearest.global_basis.z * 0.8
	place_player(Vector3(stand.x, 0.0, stand.z))
	await physics_frames(3)
	await tap(&"interact")
	var until := clock.now + 3.0
	while bool(director.call(&"on_stairs")) and clock.now < until:
		await physics_frames(1)
	await physics_frames(5)
	return not bool(director.call(&"on_stairs"))


## E by the stairs' card: its choice open. The three offered; [] when it did not open.
func _open_the_card() -> Array:
	var cards := _cards()
	if cards.size() != 1:
		return []
	var card := cards[0] as Node3D
	place_player(card.global_position + Vector3(0.6, 0.0, 0.0))
	await physics_frames(2)
	await tap(&"interact")
	await physics_frames(3)
	if director.state != RunDirector.State.CHOOSE:
		return []
	return director.call(&"offered_upgrades")


## The checks of an open choice on the stairs: three different cards, each with a rarity not under
## «отлаженная», its word on its card.
func _check_the_three(offered: Array, note: String) -> void:
	var distinct := {}
	for id: StringName in offered:
		distinct[id] = true
	check(offered.size() == 3 and distinct.size() == 3, "task 51.7 %s: the stairs' card - the choice of three different: %s" % [note, offered])
	check(tree.paused and overlay.cards.is_open() and overlay.cards.cards().size() == 3, "task 51.7 %s: the usual choice - three cards, the game still" % note)
	var texts := " | ".join(visible_texts(overlay.cards))
	# Task 67 (the rarity's guarantee become a level; game-developer: QA's 51.7 check moved
	# to the levels): after a boss each card a level higher - a held one +2, a new one at 2.
	var higher := 0
	for id: StringName in offered:
		var card: Dictionary = Upgrades.card(id)
		var level := int(card.get("level", -1))
		check(level == -1 or level >= mini(int(card.get("level_from", 0)) + 2, 3), "task 67 %s: after a boss «%s» a level higher (its level %d): %s" % [note, card.get("title", id), level, texts])
		if level >= 2:
			higher += 1
	check(higher >= 1, "control: %s - a card a level higher among the three: %s" % [note, offered])


## The whole way: the Trio down, her door - the stairs, one room between the tiers: their +50, no
## medkit, the card (three, none under «отлаженная»); one taken - the record says `stairway`; E at the
## way up - tier 2's room 1 at once, no stash, no second +50.
func test_after_the_boss_one_room_the_stairs_with_the_card_then_tier_2() -> bool:
	await _start(51701, {&"run/start_tier": 1.0, &"run/start_at_boss": 1.0})
	check_near(Tuning.default_of(&"stash/on"), 0.0, "task 51.7 the stash off by default (`stash/on` 0)")
	check_near(Tuning.default_of(&"t2/stair_heal"), STAIR_HEAL, "79.8 `t2/stair_heal` 0 (was 50)")
	check(await _her_fall(), "control: the Trio fell")
	_hurt_to(300.0)
	var open := arena.get_doors().filter(func(door: Door) -> bool: return door.is_open())
	check(not open.is_empty() and await walk_through((open[0] as Door).kind), "control: out of her room by her door")
	await physics_frames(5)
	check(bool(director.call(&"on_stairs")) and _type() == STAIRWAY, "task 51.7 her door - the stairs: %s %s" % [room_label(), _type()])
	check(int(director.run.level) == 2 and int(director.run.room) == 0, "task 51.7 the stairs before tier 2's room 1: %s" % room_label())
	check(waves.get_enemies().is_empty() and director.state != RunDirector.State.FIGHT, "task 51.7 the stairs no fight")
	check_near(player.health.hp, 300.0 + STAIR_HEAL, "79.8 the stairs heal nothing without the doctor's «Отдых»: 300 stays", 0.01)
	check((director.call(&"get_rewards") as Array).is_empty(), "task 51.7 no medkit on the stairs")
	check_eq(_cards().size(), 1, "task 51.7 the card lies on the stairs: one")
	if _cards().size() == 1:
		var way_up: Node3D = director.call(&"basement_exit")
		var card := _cards()[0] as Node3D
		check(way_up != null and flat_distance(card.global_position, way_up.global_position) > 2.0, "task 51.7 the card apart from the way up: E by one is not E at the other")
	var before := _taken_count()
	var offered := await _open_the_card()
	check(not offered.is_empty(), "task 51.7 E by the card: its choice open")
	if not offered.is_empty():
		_check_the_three(offered, "after the Trio")
		var first: StringName = offered[0]
		await press_key(KEY_1)
		await physics_frames(3)
		check(director.state == RunDirector.State.CLEARED and not tree.paused and bool(director.call(&"on_stairs")), "task 51.7 one taken: back on the stairs")
		# Task 67 (game-developer): _taken_count sums the levels - the stairs' card a level higher (+2, or +1 at its cap).
		var gained := _taken_count() - before
		check(gained == 1 or gained == 2, "task 51.7 one upgrade more in the run (task 67: +%d levels)" % gained)
		check(_cards().is_empty(), "task 51.7 one card: no second")
		var choices: Array = ((main.get(&"run_log") as RunLog).snapshot().get("tier", {}) as Dictionary).get("choices", [])
		var last: Dictionary = choices[-1] if not choices.is_empty() else {}
		check_eq([String(last.get("kind", "")), String(last.get("type", ""))], ["upgrade", "stairway"], "task 51.7 the record: the choice's place `stairway`: %s" % [last])
		check_eq(String(last.get("taken", "")), String(first), "task 51.7 the record: the card taken")
	var hp := player.health.hp
	check(await _up_the_stairs(), "task 51.7 E at the stairs' way up: out of the stairs")
	check(_type() != STASH, "task 51.7 no stash behind the way up: %s" % _type())
	check(int(director.run.level) == 2 and int(director.run.room) == 1, "task 51.7 the way up - tier 2's room 1 at once: %s" % room_label())
	check_eq(director.state, RunDirector.State.FIGHT, "task 51.7 room 1 a fight")
	check((director.call(&"get_rewards") as Array).is_empty() and _cards().is_empty(), "task 51.7 no medkit and no card in room 1")
	check_near(player.health.hp, hp, "task 51.7 no second +50 between the tiers", 0.01)
	await _done()
	return true


## More stairs (a run started on tier 2's stairs, three seeds): each time the card lies there and its
## three are none under «отлаженная» - by chance alone three of tier 2's cards are so 6 times in 100.
func test_the_stairs_card_is_never_under_the_second_level() -> bool:
	for run_seed: int in [51711, 51712, 51713]:
		await _start(run_seed, {&"run/start_tier": 2.0})
		check(bool(director.call(&"on_stairs")), "control: seed %d - on the stairs" % run_seed)
		check_eq(_cards().size(), 1, "task 51.7 seed %d: the card on the stairs" % run_seed)
		check((director.call(&"get_rewards") as Array).is_empty(), "task 51.7 seed %d: no medkit" % run_seed)
		var offered := await _open_the_card()
		check(not offered.is_empty(), "task 51.7 seed %d: E by the card - its choice" % run_seed)
		if not offered.is_empty():
			_check_the_three(offered, "seed %d" % run_seed)
			await press_key(KEY_2)
			await physics_frames(3)
			check(not tree.paused and _cards().is_empty(), "control: seed %d - a card taken" % run_seed)
		await _done()
	return true
