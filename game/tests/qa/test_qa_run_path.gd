## Acceptance, a run's path from place to place (rules §8яяв, §8н.7, §8яю.2, §8ям.1, §13.11): a new
## game's class, hall, death and shelter; the Trio beaten and the hero lost on tier 2; the full alarm's decree with an
## elite on every tier; tier 4 to the roof by its music.
extends "res://tests/qa/qa_base.gd"

const ALARM := preload("res://run/alarm.gd")
const ALARM_LAMP := preload("res://ui/alarm_lamp.gd")
const BOOT := preload("res://boot.gd")
const RUN_SEED := 1151
const PALACE_PLAIN: Array[StringName] = [&"tier4_fight", &"tier4_fight_aria"]
const PALACE_CROWD := &"tier4_crowd"
const WALTZ := &"conductor_boss"
## Rules §8яю.2: a full alarm lays a decree on a room with an elite.
const FULL_SEEDS: Array[int] = [1160, 1161]


func cleanup() -> void:
	BOOT.menu_in_headless = false
	ALARM.clear()
	Tiers.clear_numbers()
	super()


func _keep(tier: int, level: int, wins: int = 0) -> void:
	var alarm := ALARM.saved(tier)
	alarm.level = level
	alarm.wins = wins
	alarm.beaten = true
	ALARM.keep(alarm)


func _lamp() -> ALARM_LAMP:
	return overlay.hud.find_child("AlarmLamp", true, false) as ALARM_LAMP


func _fell_hero() -> void:
	var last := HitInfo.make(player.health.max_hp * 10.0, HitInfo.KIND_AREA, null, Vector3.ZERO, 0.0, &"test")
	last.true_damage = true
	player.health.apply_hit(last)
	await physics_frames(3)
	check_eq(director.state, RunDirector.State.DEAD, "control: he is dead")


func _out_of_the_shelter() -> void:
	hold(&"move_down")
	await physics_frames(3)
	release(&"move_down")
	director.basement_talk().exit_asked.emit()
	await room_built()


## Off the stairs between the tiers: E at their way up, as the player goes.
func _up_the_stairs() -> void:
	if not director.on_stairs():
		return
	await physics_frames(5)
	RunSteps.answer_finds(director)
	var exit := director.basement_exit()
	check(exit != null, "control: the stairs have a way up")
	if exit == null:
		return
	place_player(exit.exit_from())
	await physics_frames(5)
	hold(&"interact")
	await physics_frames(4)
	release(&"interact")
	await room_built()
	check(not director.on_stairs(), "§8с.2 E at the way up: off the stairs")


func test_a_new_game_to_its_first_death() -> bool:
	await start_shelter(RUN_SEED)
	await past_the_intro()
	check(director.in_basement(), "control: the shelter")
	await _out_of_the_shelter()
	check_eq(director.state, RunDirector.State.LESSON, "§8яяв the class first")
	hold(&"interact")
	await seconds(1.4)
	release(&"interact")
	await room_built()
	check_eq(director.state, RunDirector.State.HALL, "§8яяв.8 a hold of E: the hall")
	var hp := player.health.hp
	var kinds := open_doors()
	check(kinds.size() == 1, "the hall's way on open")
	if kinds.size() == 1:
		check(await walk_through(kinds[0].kind), "walked out of the hall")
	check_eq([director.state, director.run.level, director.run.room], [RunDirector.State.FIGHT, 1, 1], "tier 1's first room")
	check_eq(player.health.hp, hp, "as whole as in the hall")
	check(not _lamp().is_visible_in_tree(), "§8яю.2 no alarm shown before the first win")
	await _fell_hero()
	check_eq(ALARM.saved(1).deaths, 1, "§8яю.2 one death on tier 1")
	await seconds(3.0)
	await reload(RUN_SEED + 1)
	await past_the_intro()
	check(director.in_basement(), "§8з.3 back in the shelter: state %s" % director.state)
	await _out_of_the_shelter()
	check_eq([director.state, director.run.room], [RunDirector.State.FIGHT, 1], "§8яяв.1 no class and no hall the second time")
	await finish()
	return true


func test_the_trio_beaten_then_lost_on_tier_2() -> bool:
	await start_main(RUN_SEED)
	director.run.room = director.plan().size()
	director.start_room()
	await room_built()
	await past_the_entrance()
	var her: Node3D = null
	for enemy in waves.get_enemies():
		if enemy is Boss:
			her = enemy
	check(her != null, "control: the Trio")
	if her == null:
		return true
	player.health.invulnerable = true
	kill(her, HitInfo.KIND_AREA)
	var from := clock.now
	while clock.now - from < 12.0 and director.state != RunDirector.State.CLEARED:
		await physics_frames(1)
	check_eq(director.state, RunDirector.State.CLEARED, "won")
	await game_seconds(1.0)
	var way := next_door()
	check(await walk_through(way), "up from her room by «%s»" % way)
	check_eq(director.run.level, 2, "on the way to tier 2")
	await _up_the_stairs()
	check(_lamp().is_visible_in_tree(), "§8яю.2 the alarm's lamp on tier 2")
	check_eq([_lamp().level, _lamp().cap], [0, 2], "§8яю.2 its alarm 0 of 2")
	player.health.invulnerable = false
	await _fell_hero()
	check_eq([ALARM.saved(1).deaths, ALARM.saved(1).wins, ALARM.saved(1).level], [0, 1, 0], "tier 1: a win, no death")
	check_eq([ALARM.saved(2).deaths, ALARM.saved(2).beaten], [1, false], "tier 2: a death")
	await seconds(3.0)
	await reload(RUN_SEED + 2)
	await past_the_intro()
	await physics_frames(10)
	check(director.in_basement(), "in the shelter")
	player.teleport(director.basement_talk().exit().exit_from())
	await physics_frames(6)
	check(overlay.hud.house_text().contains(Strings.fill(&"ALARM_DOOR", {"tier": 1, "level": 0, "top": 2})), "the plate: tier 1's alarm 0 of 2")
	check(not overlay.hud.house_text().contains("ЯРУС 2"), "tier 2's not told before the Brigade's fall")
	await _out_of_the_shelter()
	director.run.room = director.plan().size()
	director.start_room()
	await room_built()
	await past_the_entrance()
	for enemy in waves.get_enemies():
		if enemy is Boss:
			check_near((enemy as Boss).health.max_hp, 2295.0, "§8яю.2 the Trio after the first win", 1.0)
	await finish()
	return true


## The room the full alarm's decree is laid on with an elite; 0 none.
func _added_room() -> int:
	var plan := director.plan()
	for index: int in plan.size():
		if plan.type_of(index + 1) == Tiers.ELITE and plan.decree_of(index + 1) != &"":
			return index + 1
	return 0


func _play_added(tier: int, run_seed: int) -> bool:
	_keep(tier, 2)
	await start_main(run_seed, {&"run/start_tier": float(tier), &"story/intro": 0.0})
	no_hit_stop()
	check_eq(director.tier_alarm(tier).level, 2, "control: tier %d's full alarm" % tier)
	var room := _added_room()
	if room == 0:
		await finish()
		return false
	elites_spawned.clear()
	director.start_room(room)
	await room_built()
	player.health.invulnerable = true
	var told := "tier %d seed %d room %d «%s»" % [tier, run_seed, room, director.decree_id()]
	check_eq(director.decree_id(), director.plan().decree_of(room), "%s: on" % told)
	await clear_room(120.0)
	check_eq(elites_spawned.size(), 1, "%s: one elite" % told)
	check(next_door() != &"", "%s: cleared, the way on open" % told)
	await finish()
	return true


## The full alarm: its decree's room played to its end on every tier.
func test_the_added_decree_s_room_is_cleared() -> bool:
	for tier: int in [1, 2, 3, 4]:
		var played := 0
		for run_seed: int in FULL_SEEDS:
			if await _play_added(tier, run_seed):
				played += 1
		check(played > 0, "§8яю.2 tier %d: an added decree with an elite in %d runs" % [tier, FULL_SEEDS.size()])
	return true


func _music() -> MusicDirector:
	return tree.root.get_node_or_null(^"MusicDirector") as MusicDirector


## The lowest cut of the filters that stand on the music now (Hz); INF - it is whole.
func _cut_at() -> float:
	var bus := AudioServer.get_bus_index(AudioBuses.MUSIC)
	var cut := INF
	for index in AudioServer.get_bus_effect_count(bus):
		var lowpass := AudioServer.get_bus_effect(bus, index) as AudioEffectLowPassFilter
		if lowpass != null and AudioServer.is_bus_effect_enabled(bus, index):
			cut = minf(cut, lowpass.cutoff_hz)
	return cut


## How quick the track that sounds is (1 - as recorded, or none sounds).
func _pace() -> float:
	var track := _music().player_of(_music().playing())
	return track.pitch_scale if track != null else 1.0


func _conductor() -> Conductor:
	for _i: int in 300:
		for enemy in waves.get_enemies():
			if enemy is Conductor:
				return enemy as Conductor
		await physics_frames(1)
	return null


## The tracks heard in the tier's fights, room after room.
func _heard_in_fights() -> Array[StringName]:
	var heard: Array[StringName] = []
	for room: int in range(1, director.plan().size()):
		director.start_room(room)
		await room_built()
		await game_seconds(1.5)
		if not director.room_info().fight:
			continue
		var track := _music().playing()
		check(track == PALACE_CROWD or PALACE_PLAIN.has(track), "§13.11 4.%d: the palace's: %s" % [room, track])
		check(is_inf(_cut_at()), "4.%d: no filter" % room)
		if not heard.has(track):
			heard.append(track)
	return heard


func test_tier_4_by_its_music_up_to_the_roof() -> bool:
	await start_main(RUN_SEED, {&"run/start_tier": 4.0, &"story/intro": 0.0})
	no_hit_stop()
	player.health.invulnerable = true
	var heard := await _heard_in_fights()
	check(heard.has(PALACE_CROWD), "the crowd's track: %s" % [heard])
	check_eq(heard.size(), 2, "one ordinary track for the tier: %s" % [heard])
	director.start_room(director.plan().size())
	await room_built()
	await past_the_entrance()
	var him := await _conductor()
	check(him != null, "control: the Conductor")
	if him == null:
		return true
	await game_seconds(3.0)
	check_eq(_music().playing(), WALTZ, "his waltz")
	check(is_inf(_cut_at()), "on his podium the waltz is whole: %s" % _cut_at())
	await _break_a_group()
	await _fell_him(him)
	check_eq(director.state, RunDirector.State.CLEARED, "he is down")
	await game_seconds(3.0)
	check(is_inf(_cut_at()), "the music is whole after him: %s" % _cut_at())
	check(_music().playing() != WALTZ, "the waltz broken off: %s" % _music().playing())
	check(await walk_through(next_door()), "up from his stage")
	await _up_the_stairs()
	await past_the_entrance()
	await game_seconds(4.0)
	check(director.on_roof(), "the roof")
	check(is_inf(_cut_at()), "no filter there")
	check(_music().playing() != WALTZ, "nor the waltz")
	await finish()
	return true


func _fell_him(him: Conductor) -> void:
	kill(him, HitInfo.KIND_AREA)
	for _i: int in 900:
		if director.state == RunDirector.State.CLEARED:
			return
		await physics_frames(1)


## A group of his orchestra broken: the waltz goes on whole, quicker.
func _break_a_group() -> void:
	for enemy: Node in tree.get_nodes_in_group(&"enemies"):
		if enemy is OrchestraSection:
			kill(enemy as OrchestraSection, HitInfo.KIND_AREA)
			break
	await game_seconds(1.0)
	check(is_inf(_cut_at()), "a group broken: the waltz is whole: %s" % _cut_at())
	check(_pace() > 1.0, "and quicker: x%.2f" % _pace())


func _in_the_quick_fight() -> void:
	await start_main(RUN_SEED, {&"run/start_tier": 4.0, &"run/start_at_boss": 1.0, &"story/intro": 0.0})
	await past_the_entrance()
	check(await _conductor() != null, "control: the Conductor")
	await game_seconds(3.5)
	await _break_a_group()


## Every way out of the fight lets the music go: the hero's death, a new run, the menu (his own fall above).
func test_the_waltz_s_tempo_goes_with_the_fight() -> bool:
	await _in_the_quick_fight()
	await _fell_hero()
	await seconds(2.0)
	check_near(_pace(), 1.0, "the hero down: the music at its own pace", 0.001)
	await finish()
	await _in_the_quick_fight()
	await reload(RUN_SEED + 5, {&"run/start_at_boss": 0.0})
	await seconds(2.0)
	check_near(_pace(), 1.0, "a new run: the music at its own pace", 0.001)
	await finish()
	await _in_the_quick_fight()
	check(director.quit_run(), "control: left")
	main.queue_free()
	await frames(2)
	BOOT.menu_in_headless = true
	add_node((load(Scenes.MENU) as PackedScene).instantiate())
	await seconds(2.0)
	BOOT.menu_in_headless = false
	check(tree.get_first_node_in_group(MainMenu.GROUP) != null, "control: the menu")
	check_near(_pace(), 1.0, "the menu: the music at its own pace", 0.001)
	check(_music().playing() != WALTZ, "the menu: no waltz: %s" % _music().playing())
	await finish()
	return true
