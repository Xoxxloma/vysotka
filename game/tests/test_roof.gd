## Rules §8ф with §8ф.8 (task 21, idea 6, slice A): the roof. A level after the
## tiers (run/roof), opened as tier 2 is: the first win over the Brigade ends
## that run and opens it; later its fall leads up the stairs (a rest as tier
## 2's) to the roof, the run's last room. run/roof 0: the Brigade ends the run
## as §8у. The roof's edge: its gaps take a flung enemy (§2.14) and hold the
## hero - walking, dashing, pushed - who never falls off the house.
extends TestCase

const SOURCE := &"test_roof"
const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const C := &"creep"
const B := &"brute"
const S := &"support"
const T := &"shooter"

var _director: RunDirector
var _waves: WaveDirector
var _arena: Arena
var _player: Node3D
var _rooms: Array[Dictionary] = []
var _ended: Array[Dictionary] = []
var _healed: Array[float] = []
var _fell: Array[Vector3] = []


class PlayerStub:
	extends CharacterBody3D

	var control_enabled: bool = true
	var health: Health

	func _init() -> void:
		health = Health.new()
		health.name = "Health"
		health.max_hp = 100.0
		add_child(health)


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	for connection: Dictionary in Events.player_healed.get_connections():
		if connection["callable"].get_object() == self:
			Events.player_healed.disconnect(connection["callable"])
	for connection: Dictionary in Events.player_fell.get_connections():
		if connection["callable"].get_object() == self:
			Events.player_fell.disconnect(connection["callable"])
	for action: StringName in [&"move_left", &"move_right", &"move_down", &"dash"]:
		Input.action_release(action)
	if tree != null:
		tree.paused = false
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## A director with stub enemies (as test_tiers'), two tiers, the roof on or off,
## `reached` opened, the run beginning in tier 2's boss's room.
func _build(roof: bool, reached: int) -> void:
	_knob(&"run/tiers", 2.0)
	_knob(&"run/roof", 1.0 if roof else 0.0)
	_knob(&"run/start_tier", 2.0)
	_knob(&"run/start_at_boss", 1.0)
	_knob(&"meta/shop", 0.0)
	_knob(&"wave/spawn_telegraph", 0.0)
	_knob(&"wave/clear_beat", 0.0)
	# §8ф.4: the run won as the core falls, not 3 s later.
	_knob(&"roof/fall_sec", 0.0)
	MetaPerks.open_tier(reached)
	_arena = Arena.new()
	add_node(_arena)
	var stub := PlayerStub.new()
	_player = stub
	add_node(stub)
	_waves = WaveDirector.new()
	add_node(_waves)
	_director = RunDirector.new()
	add_node(_director)
	var scenes: Dictionary[StringName, PackedScene] = {
		C: StubEnemy.make_scene(C, "Крип"),
		B: StubEnemy.make_scene(B, "Громила"),
		S: StubEnemy.make_scene(S, "Поддержка"),
		T: StubEnemy.make_scene(T, "Стрелок"),
		Roles.JUMPER: StubEnemy.make_scene(Roles.JUMPER, "Прыгун"),
		Roles.KAMIKAZE: StubEnemy.make_scene(Roles.KAMIKAZE, "Камикадзе"),
		Roles.SHOCK: StubEnemy.make_scene(Roles.SHOCK, "Стахановец"),
		# §8яв.2 (task 24): tier 2's workers in its waves - stubs too.
		Roles.LOADER: StubEnemy.make_scene(Roles.LOADER, "Погрузчик"),
		Roles.WELDER: StubEnemy.make_scene(Roles.WELDER, "Сварщик"),
		Roles.INSPECTOR: StubEnemy.make_scene(Roles.INSPECTOR, "Контролёр ОТК"),
		Roles.FIXER: StubEnemy.make_scene(Roles.FIXER, "Наладчик"),
	}
	_director.setup(_arena, stub, _waves, scenes)
	_rooms = []
	_ended = []
	_healed = []
	_director.room_started.connect(func(info: Dictionary) -> void: _rooms.append(info))
	_director.run_ended.connect(func(summary: Dictionary) -> void: _ended.append(summary))
	if not Events.player_healed.is_connected(_on_healed):
		Events.player_healed.connect(_on_healed)


func _on_healed(amount: float) -> void:
	_healed.append(amount)


func _clear_room() -> void:
	for step in 1200:
		if _director.state != RunDirector.State.FIGHT:
			return
		for enemy in _waves.get_enemies():
			(enemy.get_node(^"Health") as Health).apply_hit(HitInfo.make(9999.0, HitInfo.KIND_MELEE))
		await physics_frames(2)
	failures.append("room %d.%d was never cleared" % [_director.run.level, _director.run.room])


func _take_door() -> bool:
	for door in _arena.get_doors():
		if door.is_open():
			door.entered.emit(door.kind)
			await physics_frames(3)
			return true
	failures.append("no open door")
	return false


## The Brigade's room (its stand-in), won.
func _win_the_brigade(seed: int) -> void:
	_director.begin(seed)
	await physics_frames(3)
	check_eq(_director.run.level, 2, "control: tier 2")
	check_eq(_director.room_type(), Tiers.BOSS, "control: its boss's room")
	await _clear_room()
	await physics_frames(2)


# --- the level ---------------------------------------------------------------

func test_the_roof_is_a_level_after_the_tiers() -> bool:
	_knob(&"run/tiers", 2.0)
	_knob(&"run/roof", 1.0)
	check_eq(Tiers.roof_level(), 3, "§8ф.8 the roof after tier 2")
	check_eq(Tiers.levels(), 3, "three levels")
	check(Tiers.is_roof(3) and not Tiers.is_roof(2), "level 3 the roof")
	check_eq(Tiers.name_of(3), "Крыша", "its name")
	var plan := TierPlan.build(2201, 3)
	check_eq(plan.size(), 1, "§8ф.1 its plan: the roof alone (its stairs room 0)")
	check_eq(plan.type_of(1), Tiers.BOSS, "the run's last boss's room")
	_knob(&"run/roof", 0.0)
	check_eq(Tiers.roof_level(), 0, "run/roof 0: none")
	check_eq(Tiers.levels(), 2, "the tiers alone")
	check(not Tiers.is_roof(3), "no roof")
	for key: StringName in [&"TIER_NAME_ROOF", &"HUD_ROOF_STAIRS"]:
		check(Strings.of(key) != String(key), "the strings table has %s" % key)
	return true


## Rules §8яг.2 (f56600d, the author): the roof open from the first run - the
## Brigade's first win leads on to it (a whole pass in one run).
func test_the_first_win_over_the_brigade_leads_on_to_the_roof() -> bool:
	_build(true, 2)
	await _win_the_brigade(2202)
	check(_director.state != RunDirector.State.VICTORY, "§8яг.2 the first win: the run goes on to the roof")
	check_eq(_ended.size(), 0, "no run_ended")
	check_eq(MetaStore.tier_reached(), 3, "§8у.13 «дошёл до яруса 3»: the roof open")
	return true


func test_run_roof_zero_ends_with_the_brigade_whatever_is_open() -> bool:
	_build(false, 3)
	await _win_the_brigade(2203)
	check_eq(_director.state, RunDirector.State.VICTORY, "§8ф.1 run/roof 0: as §8у.10")
	check_eq(_ended.size(), 1, "run_ended")
	return true


func test_a_later_win_goes_up_the_stairs_to_the_roof() -> bool:
	_build(true, 3)
	await _win_the_brigade(2204)
	check_eq(_director.state, RunDirector.State.CLEARED, "§8ф.1 its fall is no end: the room cleared")
	check(_ended.is_empty(), "no run_ended")
	check(not _director.is_last_boss(), "tier 2's boss not the last")
	check_eq(_director.last_tier(), 3, "the run's last level the roof")
	var health: Health = _player.get(&"health")
	health.apply_hit(HitInfo.make(80.0, HitInfo.KIND_MELEE))
	_healed.clear()
	# Task 79.8: the stairs heal tier/rest_heal (the doctor's «Отдых», here 20) on top of
	# their own t2/stair_heal, 0 now - without it nothing.
	Tuning.add_modifier(SOURCE, &"tier/rest_heal", Tuning.Op.SET, 20.0)
	var before := _rooms.size()
	await _take_door()
	await physics_frames(2)
	check(_director.on_stairs(), "§8ф.1 out of its room: the stairs")
	check(_director.on_roof(), "the roof's level")
	check_eq(_director.run.level, 3, "level 3")
	check_eq(_director.run.room, 0, "room 0")
	check_eq(_director.state, RunDirector.State.CLEARED, "no fight")
	check(_director.is_rest_room(), "§8ф.1 a rest by the same rules")
	check(_healed.has(20.0), "79.8 the stairs heal tier/rest_heal 20 (t2/stair_heal 0): %s" % [_healed])
	check_eq(_rooms.size(), before + 1, "room_started for the stairs")
	check(_director.basement_exit() != null, "the way up by E")
	check_eq(_director.board_set(), LedBoard.STAIRS, "the stairs' notices")
	_director.basement_talk().exit_asked.emit()
	await physics_frames(4)
	check_eq(_director.run.level, 3, "the roof")
	check_eq(_director.run.room, 1, "its room 1")
	check(_director.is_last_boss(), "§8ф the run's last boss")
	check_eq(_director.state, RunDirector.State.FIGHT, "a fight")
	var info := _director.room_info()
	check_eq(String(info.get("template", "")), String(RoomTemplates.ROOF), "§8ф.2 the roof's place")
	check_eq(_arena.layout.id, RoofRoom.ID, "built")
	check_eq(_director.board_set(), LedBoard.ROOF, "§8ф.3 the spire's notices: ROOF")
	check(_arena.get_doors().is_empty(), "no way out of it")
	# §8х.1: an ending chosen - the story's next pass brings nothing and holds no roof, so the roof's
	# time wins the run (a breakthrough's scene holds it: test_passes21, test_qa_cutscene19).
	MetaStore.set_ending(MetaStore.ENDING_WAKE)
	await _clear_room()
	await physics_frames(2)
	check_eq(_director.state, RunDirector.State.VICTORY, "§8ф the roof won: the run won")
	check_eq(_ended.size(), 1, "run_ended")
	check_eq(MetaStore.tier_reached(), 3, "nothing past the roof opened")
	if not _ended.is_empty():
		check_eq(int(_ended[0].get("tier", 0)), 3, "the summary's level")
		check_eq(String(_ended[0].get("tier_name", "")), "Крыша", "«Крыша»")
	return true


# --- the place -----------------------------------------------------------------

func test_the_roof_place() -> bool:
	var layout := RoomTemplates.make(RoomTemplates.ROOF)
	check_eq(layout.size, Vector2(24.0, 18.0), "§8ф.2 about 24 x 18 m")
	check_eq(layout.drops.size(), 7, "§8ф.2 its gaps: 6 east, west, south, and the light's")
	check_eq(layout.hero_walls.size(), layout.drops.size(), "a hero's wall over every gap")
	for index in layout.drops.size():
		var gap := layout.drops[index]
		check(layout.hero_walls[index].encloses(gap), "the wall covers gap %d" % index)
		var at_wall := gap.position.x <= -11.99 or gap.end.x >= 11.99 or gap.position.y <= -8.99 or gap.end.y >= 8.99
		check(at_wall, "gap %d at the parapet" % index)
	check(layout.doors.is_empty(), "no doors out")
	check_eq(layout.entry_points.size(), 4, "the ways in: two stair housings, two hatches")
	check(layout.is_free(layout.player_spawn, 0.4), "the hero's spawn is free floor")
	var kits := 0
	for index in layout.obstacles.size():
		if String(layout.obstacle_kind(index)).begins_with("kit:roof_"):
			kits += 1
		check(layout.bounds().encloses(layout.obstacles[index]), "obstacle %d inside" % index)
	check_eq(kits, RoofRoom.KITS.size(), "its kits")
	return true


func test_the_roof_s_edge_holds_the_hero_dashing_and_pushed() -> bool:
	var arena := Arena.new()
	arena.layout = RoomTemplates.make(RoomTemplates.ROOF)
	add_node(arena)
	var player := PLAYER_SCENE.instantiate() as Player
	player.position = Vector3(-9.6, 0.0, 0.0)
	add_node(player)
	_fell = []
	Events.player_fell.connect(func(at: Vector3) -> void: _fell.append(at))
	await physics_frames(3)
	var hp := player.health.hp
	check(arena.drop_at(Vector3(-11.5, 0.0, 0.0)), "control: the west gap at his left")
	# A dash west into the gap.
	Input.action_press(&"move_left")
	await physics_frames(1)
	Input.action_press(&"dash")
	await physics_frames(2)
	Input.action_release(&"dash")
	await seconds(0.4)
	Input.action_release(&"move_left")
	await physics_frames(3)
	check(_fell.is_empty(), "§8ф.2 a dash into the gap: no fall")
	check(not arena.over_pit(player.global_position), "his centre on the roof: %s" % player.global_position)
	check_near(player.health.hp, hp, "nothing hurts", 0.01)
	check(player.global_position.x > -11.0, "held at the edge: %s" % player.global_position)
	# Pushed into it, hard.
	player.teleport(Vector3(-9.6, 0.0, 0.0))
	await physics_frames(3)
	player.apply_knockback(Vector3(-16.0, 0.0, 0.0))
	await seconds(0.6)
	check(_fell.is_empty(), "§8ф.2 pushed into the gap: no fall")
	check(not arena.over_pit(player.global_position), "on the roof: %s" % player.global_position)
	check_near(player.health.hp, hp, "nothing hurts", 0.01)
	return true


func test_a_flung_enemy_falls_off_the_roof() -> bool:
	var arena := Arena.new()
	arena.layout = RoomTemplates.make(RoomTemplates.ROOF)
	add_node(arena)
	var player := PLAYER_SCENE.instantiate() as Player
	player.position = Vector3(0.0, 0.0, 6.0)
	add_node(player)
	var creep := CREEP_SCENE.instantiate() as Enemy
	creep.setup(player, arena.nav)
	creep.position = Vector3(-10.2, 0.0, 0.0)
	add_node(creep)
	await physics_frames(3)
	check(not creep.health.is_dead(), "control: alive by the gap")
	creep.apply_knockback(Vector3(-14.0, 0.0, 0.0))
	await seconds(0.8)
	check(not is_instance_valid(creep) or creep.health.is_dead(), "§8ф.2, §2.14 flung into the gap: it falls")
	# One walking along the edge does not.
	var walker := CREEP_SCENE.instantiate() as Enemy
	walker.setup(player, arena.nav)
	walker.position = Vector3(-10.4, 0.0, 0.0)
	add_node(walker)
	await physics_frames(3)
	walker.apply_knockback(Vector3(-4.0, 0.0, 0.0))
	await seconds(0.6)
	check(is_instance_valid(walker) and not walker.health.is_dead(), "a slow shove: the edge holds it")
	return true
