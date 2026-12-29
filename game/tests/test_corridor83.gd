## Rules §8яяа.3: the Corridor, tier 1's easter, and the three easters in one run when forced - about 40 x 3 m seen from
## the side, the hero along its line, blows left or right, no dash and no drum (back after it), tier 1's creeps and
## brutes from both ends, `corridor/attackers` strike at once; its end the win, a death the exit room.
extends TestCase

const SOURCE := &"test_corridor83"
const RULES := preload("res://run/easter/easter_rooms.gd")
const RunSteps := preload("res://tests/stubs/run_steps.gd")
const EASTER := preload("res://run/director/easter.gd")
const ROOM := preload("res://run/easter/corridor_room.gd")
const QUEUE := preload("res://run/easter/corridor_queue.gd")
const PLACE := preload("res://rooms/side_corridor.gd")
const PLAYER_SCENE := preload("res://player/player.tscn")
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const LOG_DIR := "user://test_corridor83_logs"
## The rules' numbers.
const ATTACKERS := 2
const LENGTH := 40.0
const DEPTH := 3.0
const HeroStub := preload("res://tests/stubs/hero_stub.gd")

var _director: RunDirector
var _arena: Arena
var _player: Node3D
var _waves: WaveDirector
var _log: RunLog
var _drum: DrumController


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	Tuning.remove_modifiers(ROOM.SOURCE)
	Tiers.clear_numbers()
	Upgrades.clear()
	AttackTokens.clear()
	if tree != null:
		tree.paused = false
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## A director with the real hero (or a stub) and its drum; `real_enemies` - tier 1's
## own creeps and brutes, else stubs.
func _build(real_hero: bool, real_enemies: bool = false, tiers: int = 2) -> void:
	for pair: Array in [[&"run/tiers", float(tiers)], [&"wave/spawn_telegraph", 0.0], [&"wave/clear_beat", 0.0], [&"meta/start_preset", 0.0]]:
		_knob(pair[0], pair[1])
	MetaStore.new_game()
	_arena = add_node(Arena.new()) as Arena
	_player = add_node(PLAYER_SCENE.instantiate() if real_hero else HeroStub.new()) as Node3D
	_waves = add_node(WaveDirector.new()) as WaveDirector
	_director = add_node(RunDirector.new()) as RunDirector
	var scenes: Dictionary[StringName, PackedScene] = {RunDirector.BOSS: StubEnemy.make_scene(RunDirector.BOSS, "Трёхликая")}
	var roles: Array[StringName] = [&"support", &"shooter", Roles.JUMPER, Roles.KAMIKAZE, Roles.LOADER, Roles.WELDER, Roles.INSPECTOR, Roles.SHOCK, Roles.FIXER, Roles.FUSED]
	if not real_enemies:
		roles.append_array([&"creep", &"brute"] as Array[StringName])
	for role: StringName in roles:
		scenes[role] = StubEnemy.make_scene(role, String(role))
	_director.setup(_arena, _player, _waves, scenes)
	if real_hero:
		var holder := add_node(Node.new())
		_drum = Stage.add_drum(holder, _player as Hero).drum
		_director.bind_drum(_drum)
	_log = RunLog.new()
	_log.directory = LOG_DIR
	add_node(_log)
	_log.setup(_director, null, _player, _waves)


func _easter() -> EASTER:
	return _director.services.doors.easter


func _room() -> Node:
	var field := _easter().field
	return field if is_instance_valid(field) else null


func _into_corridor() -> bool:
	_easter().enter(RULES.CORRIDOR)
	await RunSteps.room_built(_director)
	check_eq(_director.room_type(), EASTER.type_of(RULES.CORRIDOR), "control: in the Corridor")
	return _room() != null


# --- three in one run --------------------------------------------------------------------


## `easter/force` 1: «at most one a run» off - tier 1 shows the Corridor's door, tier 2
## the Zone's, tier 3 the Night shift's, each once; without force the first door is the
## run's one.
func test_three_easters_in_one_run_when_forced() -> bool:
	RULES.register()
	_knob(&"easter/force", 0.0)
	check(not RULES.may_show({"id": RULES.CORRIDOR, "tier": 1}, 2), "§8яяа.1 no force: one a run")
	check(RULES.may_show({}, 2), "none yet - may")
	_knob(&"easter/force", 1.0)
	check(RULES.may_show({"id": RULES.CORRIDOR, "tier": 1}, 2), "§8яяа.3 force: tier 2 its own after tier 1's")
	check(not RULES.may_show({"id": RULES.ZONE, "tier": 2}, 2), "one a tier still")
	_knob(&"run/basement", 0.0)
	# The walk ends each room at once (end_room); a decree's room keeps its own end (§8ям) - plain rooms here.
	_knob(&"decree/enabled", 0.0)
	_build(false, false, 3)
	_director.begin(83301)
	await physics_frames(3)
	await RunSteps.out_of_basement(_director)
	var shown := {}
	for step in 80:
		if _director.run.level > 3 or shown.size() == 3:
			break
		if _director.in_basement() or _director.on_stairs():
			RunSteps.answer_finds(_director)
			_director.basement_talk().exit_asked.emit()
			await RunSteps.room_built(_director)
			continue
		await _clear_room()
		for door in _arena.get_doors():
			if door.is_open() and door.kind == EASTER.KIND_DOOR:
				var level := _director.run.level
				shown[level] = int(shown.get(level, 0)) + 1
				check_eq(StringName(_director.run.easter.get("id", &"")), RULES.of_tier(level), "tier %d's own easter" % level)
		if not await _next_plain_door():
			break
	check_eq(shown.get(1, 0), 1, "§8яяа.3 tier 1: the Corridor's door once (%s)" % [shown])
	check_eq(shown.get(2, 0), 1, "§8яяа.3 tier 2: the Zone's door once")
	check_eq(shown.get(3, 0), 1, "§8яяа.3 tier 3: the Night shift's door once")
	return true


# --- the line ----------------------------------------------------------------------------


## About 40 x 3 m; the hero held on its line whatever pushes him; his blows look left or
## right only.
func test_the_hero_keeps_to_the_line() -> bool:
	_knob(&"corridor/first", 0.0)
	_knob(&"corridor/total", 0.0)
	_build(true)
	_director.begin(83302)
	await physics_frames(3)
	await RunSteps.out_of_basement(_director)
	if not await _into_corridor():
		return true
	check_near(_arena.layout.size.x, LENGTH, "§8яяа.3 about 40 m long", 4.0)
	check_near(_arena.layout.size.y, DEPTH, "about 3 m wide", 0.5)
	var hero := _player as Player
	var line := PLACE.LINE_Z
	check_near(hero.global_position.z, line, "control: on the line at the start")
	hero.apply_knockback(Vector3(3.0, 0.0, 14.0))
	await physics_frames(10)
	check_near(hero.global_position.z, line, "§8яяа.3 a push across - still on the line", 0.01)
	hero.global_position = Vector3(hero.global_position.x, 0.0, line + 1.0)
	await physics_frames(2)
	check_near(hero.global_position.z, line, "put off it - back on it", 0.01)
	var room := _room() as ROOM
	room.turn(-1.0)
	await physics_frames(2)
	check(hero.get_aim_direction().is_equal_approx(Vector3.LEFT), "§8яяа.3 his blows look left: %s" % hero.get_aim_direction())
	room.turn(1.0)
	await physics_frames(2)
	check(hero.get_aim_direction().is_equal_approx(Vector3.RIGHT), "and right: %s" % hero.get_aim_direction())
	return true


# --- no dash, no drum ----------------------------------------------------------------------


## In the Corridor no dash and no drum; out of it, in the tier's next fight, both again.
func test_no_dash_no_drum_and_both_back_after() -> bool:
	_knob(&"corridor/first", 0.0)
	_knob(&"corridor/total", 0.0)
	_build(true)
	_director.begin(83303)
	await physics_frames(3)
	await RunSteps.out_of_basement(_director)
	var hero := _player as Player
	var dash_length := Tuning.f(&"player/dash_duration", Player.TUNING_DEFAULTS[&"player/dash_duration"])
	if not await _into_corridor():
		return true
	await physics_frames(2)
	check(not hero.dash_toward(Vector3.RIGHT), "§8яяа.3 no dash in the Corridor")
	await physics_frames(2)
	check(not hero.is_dashing(), "none under way")
	check(not _drum.input_enabled, "§8яяа.3 no drum in the Corridor")
	_easter().finish(true)
	await RunSteps.room_built(_director)
	check_eq(_director.room_type(), EASTER.EXIT, "control: the exit room")
	check_near(Tuning.f(&"player/dash_duration", Player.TUNING_DEFAULTS[&"player/dash_duration"]), dash_length, "the dash's length back")
	_take_open_door(Door.KIND_NEXT)
	await physics_frames(4)
	check_eq(_director.state, RunDirector.State.FIGHT, "control: the tier's next fight")
	check(_drum.input_enabled, "§8яяа.3 the drum back after it")
	check(hero.dash_toward(Vector3.RIGHT), "§8яяа.3 the dash back after it")
	return true


# --- the turns -----------------------------------------------------------------------------


## Tier 1's real creeps and brutes round the hero: never more than 2 strike at once, the
## rest wait in line on his sides - both sides; they come from both ends.
func test_no_more_than_two_strike_at_once() -> bool:
	_knob(&"player/max_hp", 100000.0)
	_knob(&"corridor/first", 5.0)
	_knob(&"corridor/spawn_gap", 0.3)
	_knob(&"corridor/alive", 8.0)
	_knob(&"corridor/spawn_off", 8.0)
	_knob(&"corridor/ahead_share", 0.5)
	_knob(&"corridor/brute_share", 0.3)
	_build(true, true)
	_director.begin(83304)
	await physics_frames(3)
	await RunSteps.out_of_basement(_director)
	if not await _into_corridor():
		return true
	check_near(ROOM.tuned(&"corridor/attackers"), float(ATTACKERS), "§8яяа.3 1-2 strike at once: 2")
	# Off the west end: room behind him for the ones that come from there.
	(_player as Player).teleport(_arena.to_global(Vector3(0.0, 0.0, PLACE.LINE_Z)))
	var most_striking := 0
	var most_acting := 0
	var struck := 0
	var waited := 0
	var sides := {}
	var roles := {}
	for frame in 360:
		await physics_frames(1)
		var striking := 0
		var acting := 0
		for node in _waves.get_enemies():
			var enemy := node as Enemy
			if enemy == null or not enemy.is_active():
				continue
			roles[enemy.role] = true
			if QUEUE.striking(enemy):
				striking += 1
			if enemy.is_walking_off():
				waited += 1
				sides[signf(enemy.global_position.x - _player.global_position.x)] = true
			else:
				acting += 1
		most_striking = maxi(most_striking, striking)
		most_acting = maxi(most_acting, acting)
		struck += striking
		if _director.room_type() != EASTER.type_of(RULES.CORRIDOR):
			break
	check(struck > 0, "control: they struck (%d frames)" % struck)
	check(waited > 0, "control: some waited")
	check(most_striking <= ATTACKERS, "§8яяа.3 at most 2 strike at once: %d" % most_striking)
	check(most_acting <= ATTACKERS, "at most 2 out of the line at once: %d" % most_acting)
	check_eq(sides.size(), 2, "§8яяа.3 a wall on both his sides: %s" % [sides.keys()])
	check(roles.has(&"creep") and roles.has(&"brute"), "tier 1's creeps and brutes: %s" % [roles.keys()])
	return true


# --- the end ---------------------------------------------------------------------------------


## At the corridor's end - the win: the exit room with the reward and his health of the way in, though hurt inside (a
## bonus room); the log's end «win».
func test_the_end_wins() -> bool:
	_knob(&"corridor/first", 0.0)
	_knob(&"corridor/total", 0.0)
	_build(true)
	_director.begin(83305)
	await physics_frames(3)
	await RunSteps.out_of_basement(_director)
	var health := (_player as Player).health
	health.apply_hit(HitInfo.make(15.0, HitInfo.KIND_MELEE))
	await physics_frames(2)
	(_player as Player).invulnerable_for(0.0)
	if not await _into_corridor():
		return true
	var entry := health.hp
	check(entry < health.max_hp, "control: hurt before it")
	var blow := HitInfo.make(health.max_hp * 0.3, HitInfo.KIND_MELEE)
	blow.true_damage = true
	health.apply_hit(blow)
	await physics_frames(2)
	check(health.hp < entry - 1.0, "control: hurt inside (%.1f of %.1f)" % [health.hp, entry])
	var at := PLACE.finish_x(ROOM.tuned(&"corridor/finish"))
	check(at > LENGTH * 0.5 - 3.0, "control: the end near the east wall (%.1f)" % at)
	(_player as Player).teleport(_arena.to_global(Vector3(at - 1.0, 0.0, PLACE.LINE_Z)))
	await physics_frames(3)
	check_eq(_director.room_type(), EASTER.type_of(RULES.CORRIDOR), "short of the end - still in it")
	(_player as Player).teleport(_arena.to_global(Vector3(at + 0.2, 0.0, PLACE.LINE_Z)))
	# §8ю.4: the exit room is built in the door's dark.
	for i in 180:
		if _director.room_type() == EASTER.EXIT:
			break
		await physics_frames(1)
	await RunSteps.room_built(_director)
	check_eq(_director.room_type(), EASTER.EXIT, "§8яяа.3 the end - the exit room")
	check_near(health.hp, entry, "§8яяа.1 won: his health of the way in")
	check_eq(_director.get_upgrade_pickups().size(), 1, "§8яяа.1 won: the card")
	check_eq(_director.get_rewards().size(), 2, "the scrap and the wish")
	check(_waves.get_enemies().is_empty(), "the corridor's enemies gone")
	check(not (_player as Player).has_aim_override(), "his aim his own again")
	check_eq(_last_end(), "win", "§8яяа.1 the log: won")
	return true


## A death in it: the exit room, the health of the way in, no reward, no death of the run.
func test_a_death_leads_to_the_exit_room() -> bool:
	_knob(&"corridor/first", 0.0)
	_knob(&"corridor/total", 0.0)
	_build(true)
	_director.begin(83306)
	await physics_frames(3)
	await RunSteps.out_of_basement(_director)
	var health := (_player as Player).health
	health.apply_hit(HitInfo.make(15.0, HitInfo.KIND_MELEE))
	await physics_frames(2)
	var died := [0]
	var on_died := func(_hit: HitInfo) -> void: died[0] += 1
	Events.player_died.connect(on_died)
	if not await _into_corridor():
		Events.player_died.disconnect(on_died)
		return true
	var entry := health.hp
	(_player as Player).invulnerable_for(0.0)
	var blow := HitInfo.make(health.max_hp * 5.0, HitInfo.KIND_MELEE)
	blow.true_damage = true
	health.apply_hit(blow)
	await physics_frames(4)
	Events.player_died.disconnect(on_died)
	check_eq(_director.room_type(), EASTER.EXIT, "§8яяа.1 a death - the exit room")
	check_eq(died[0], 0, "no death of the run")
	check_near(health.hp, entry, "§8яяа.1 the health of the way in")
	check(_director.get_rewards().is_empty() and _director.get_upgrade_pickups().is_empty(), "no reward")
	check(_waves.get_enemies().is_empty(), "the corridor's enemies gone")
	check_eq(_last_end(), "death", "the log: died")
	return true


# --- helpers ---------------------------------------------------------------------------------


func _last_end() -> String:
	var events: Array = _log.snapshot().get("events", [])
	var ends := events.filter(func(event: Dictionary) -> bool: return event.get("type", "") == "easter" and event.get("step", "") == "end")
	return String(ends[-1].get("outcome", "")) if not ends.is_empty() else ""


func _take_open_door(kind: StringName) -> void:
	RunSteps.answer_finds(_director)
	for door in _arena.get_doors():
		if door.is_open() and door.kind == kind:
			door.entered.emit(door.kind)
			return
	failures.append("no open door of %s" % kind)


## The room's fight over: its waves stopped, the director told it is cleared.
func _clear_room() -> void:
	if _director.state != RunDirector.State.FIGHT:
		return
	_waves.stop()
	_director.end_room()
	await physics_frames(2)


## Through the room's first open door that is not the easter's; false with none.
func _next_plain_door() -> bool:
	RunSteps.answer_finds(_director)
	for door in _arena.get_doors():
		if door.is_open() and door.kind != EASTER.KIND_DOOR:
			door.entered.emit(door.kind)
			await RunSteps.room_built(_director)
			return true
	failures.append("no open door after room %d.%d" % [_director.run.level, _director.run.room])
	return false


## The room line in the game: «Коридор» alone - its one endless wave counts no «волна 1/1».
func test_the_room_line_has_no_wave() -> bool:
	for row: Array in [[&"run/basement", 0.0], [&"story/intro", 0.0], [&"room/fade", 0.0], [&"run/tiers", 2.0], [&"corridor/first", 0.0], [&"corridor/total", 0.0], [&"meta/start_preset", 0.0]]:
		_knob(row[0], row[1])
	(load("res://main.gd") as GDScript).set(&"pending_seed", 83307)
	var scene := (load("res://main.tscn") as PackedScene).instantiate()
	add_node(scene)
	var director: RunDirector = scene.get(&"director")
	for i in 240:
		if director.state == RunDirector.State.FIGHT:
			break
		await physics_frames(1)
	check_eq(director.state, RunDirector.State.FIGHT, "control: the run's first fight")
	var hud := (scene.get(&"overlay") as RunOverlay).hud
	check(hud.get_room_text().contains(Strings.fill(GameHud.WAVE_TEXT, {"wave": 1, "waves": director.room_info().waves})), "control: a fight's line counts its wave: %s" % hud.get_room_text())
	director.services.doors.easter.enter(RULES.CORRIDOR)
	for i in 30:
		await physics_frames(1)
	check_eq(director.room_type(), EASTER.type_of(RULES.CORRIDOR), "control: in the Corridor")
	check_eq(hud.get_room_text(), tr(ROOM.NAME_KEY), "§8яяа.5 the line «Коридор», no wave")
	return true


## No first hint's card in an easter (the Corridor's drum is silent): the one up as the
## hero comes in goes, one met inside waits; both show in the exit room after it.
func test_no_hint_card_in_the_easter() -> bool:
	_knob(&"corridor/first", 0.0)
	_knob(&"corridor/total", 0.0)
	Settings.set_hints(true)
	_build(true)
	_director.begin(83308)
	await physics_frames(3)
	await RunSteps.out_of_basement(_director)
	var hints := add_node(FirstHints.new().setup(_director, null)) as FirstHints
	hints.show_sec = 5.0
	await frames(1)
	check(hints.notice(FirstHints.MISFIRE), "control: the drum's card met")
	await frames(3)
	check_eq(hints.current, FirstHints.MISFIRE, "control: shown in the run's room")
	if not await _into_corridor():
		return true
	await frames(2)
	check(not hints.card.visible and hints.current == &"", "§8яяа the card gone in the Corridor")
	MetaStore.hints_wipe()
	hints.notice(FirstHints.REST_ROOM)
	await seconds(0.5)
	check(not hints.card.visible and not MetaStore.hint_seen(FirstHints.REST_ROOM), "one met inside waits")
	_easter().finish(true)
	await RunSteps.room_built(_director)
	check_eq(_director.room_type(), EASTER.EXIT, "control: the exit room")
	await frames(3)
	check_eq(hints.current, FirstHints.MISFIRE, "the drum's card again in the exit room")
	return true
