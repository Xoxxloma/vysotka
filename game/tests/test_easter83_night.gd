## The Night shift, tier 3's easter (§8яяа.7): one blow kills both ways; three tries, a death restarts the
## room; the third death or the win leads to the exit room; 8-12 enemies of tier 3; big pixels
## (`night/pixel`) and the straight-down camera in this room alone.
extends TestCase

const SOURCE := &"test_easter83_night"
const RULES := preload("res://run/easter/easter_rooms.gd")
const RunSteps := preload("res://tests/stubs/run_steps.gd")
const EASTER := preload("res://run/director/easter.gd")
const NIGHT := preload("res://run/easter/night_shift.gd")
const LOOK := preload("res://run/easter/night_look.gd")
const ROOM := preload("res://rooms/night_room.gd")
const PLAYER_SCENE := preload("res://player/player.tscn")
const CAMERA_SCENE := preload("res://camera/camera_rig.tscn")
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const LOG_DIR := "user://test_easter83_night_logs"
## The numbers of §8яяа.7.
const TRIES := 3
const COUNT_MIN := 8
const COUNT_MAX := 12
const PIXEL := 4.0
const OFFICE: Array[StringName] = [&"department", &"typist", &"courier"]

var _director: RunDirector
var _arena: Arena
var _player: Player
var _waves: WaveDirector
var _log: RunLog
var _died: int = 0
var _music: MusicDirector


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	if is_instance_valid(_music):
		_music.free()
	if Events.player_died.is_connected(_on_died):
		Events.player_died.disconnect(_on_died)
	Tiers.clear_numbers()
	Upgrades.clear()
	if tree != null:
		tree.paused = false
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


func _on_died(_hit: HitInfo) -> void:
	_died += 1


## A run on tier 3 with the real hero; every role a stub but the office's three when
## `real_office` (their own scenes, their own health).
func _build(real_office: bool = false) -> void:
	for pair: Array in [[&"run/tiers", 3.0], [&"run/start_tier", 3.0], [&"run/rewards", 1.0], [&"meta/shop", 0.0], [&"wave/spawn_telegraph", 0.0], [&"wave/clear_beat", 0.0], [&"night/win_beat", 0.0]]:
		_knob(pair[0], pair[1])
	MetaStore.new_game()
	MetaPerks.open_tier(3)
	_arena = add_node(Arena.new()) as Arena
	_player = add_node(PLAYER_SCENE.instantiate()) as Player
	_waves = add_node(WaveDirector.new()) as WaveDirector
	_director = add_node(RunDirector.new()) as RunDirector
	var scenes: Dictionary[StringName, PackedScene] = {RunDirector.BOSS: StubEnemy.make_scene(RunDirector.BOSS, "Кадровик")}
	for role: StringName in Roles.TABLE:
		if real_office and OFFICE.has(role):
			continue
		scenes[role] = StubEnemy.make_scene(role, String(role))
	_director.setup(_arena, _player, _waves, scenes)
	_log = RunLog.new()
	_log.directory = LOG_DIR
	add_node(_log)
	_log.setup(_director, null, _player, _waves)
	_died = 0
	Events.player_died.connect(_on_died)


## Into the Night shift from the run's first room; its room script (null if none).
func _enter(seed: int) -> Node:
	_director.begin(seed)
	await physics_frames(3)
	_easter().enter(RULES.NIGHT)
	await RunSteps.room_built(_director)
	return _easter().field


func _easter() -> EASTER:
	return _director.services.doors.easter


func _health() -> Health:
	return _player.health


## A blow of an enemy (`source`) on the hero, as an attack lands (his hurtbox).
func _hit_hero(source: Node) -> bool:
	return _player.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, source))


## A blow of the hero on `enemy`.
func _hit_enemy(enemy: Node3D) -> void:
	(enemy.get_node(^"Health") as Health).apply_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, _player))


func _events(step: String) -> Array:
	var events: Array = _log.snapshot().get("events", [])
	return events.filter(func(event: Dictionary) -> bool: return event.get("type", "") == "easter" and event.get("step", "") == step)


# --- the rules' numbers and the plan ---------------------------------------------------


## The knobs; the Night shift tier 3's, its script; 8-12 of tier 3's three, each on its
## place clear of the hero's way in, the same for a seed.
func test_the_knobs_and_the_plan() -> bool:
	NIGHT.register()
	check_eq(RULES.of_tier(3), RULES.NIGHT, "§8яяа.7 the Night shift - tier 3's")
	check(ResourceLoader.exists(RULES.room_of(RULES.NIGHT)), "its room's script")
	check_near(Tuning.default_of(&"night/tries"), float(TRIES), "§8яяа.7 three tries")
	check_near(Tuning.default_of(&"night/count_min"), float(COUNT_MIN), "§8яяа.7 8 enemies at least")
	check_near(Tuning.default_of(&"night/count_max"), float(COUNT_MAX), "§8яяа.7 12 at most")
	check_near(Tuning.default_of(&"night/pixel"), PIXEL, "§8яяа.7 the pixel a quarter of the resolution")
	var layout := ROOM.make()
	check_eq(layout.size, Vector2(26.0, 18.0), "§8яяа.7 about 26 x 18 m")
	var counts: Dictionary[int, bool] = {}
	for seed in 40:
		var plan := NIGHT.plan_of(seed * 7919 + 83)
		counts[plan.size()] = true
		check(plan.size() >= COUNT_MIN and plan.size() <= COUNT_MAX, "seed %d: %d enemies" % [seed, plan.size()])
		var roles: Dictionary[StringName, int] = {}
		var places: Array[Vector2] = []
		for entry: Dictionary in plan:
			roles[entry["role"]] = int(roles.get(entry["role"], 0)) + 1
			var at: Vector2 = entry["at"]
			check(not places.has(at), "seed %d: one a place" % seed)
			places.append(at)
			check(at.distance_to(layout.player_spawn) >= ROOM.SPAWN_CLEAR, "seed %d: %s clear of the way in" % [seed, at])
			check(layout.is_free(at, 0.4), "seed %d: %s on free floor" % [seed, at])
		for role in roles:
			check(OFFICE.has(role), "seed %d: tier 3's roles only (%s)" % [seed, role])
		check(roles.size() == 3, "seed %d: «Отдел», the typist and the courier all there" % seed)
		check_eq(NIGHT.plan_of(seed * 7919 + 83), plan, "the seed's plan the same each time")
	check(counts.has(COUNT_MIN) and counts.has(COUNT_MAX), "both ends drawn: %s" % [counts.keys()])
	return true


# --- one blow ------------------------------------------------------------------------


## Any blow of the hero kills an enemy of the room (the real ones, whose health is more);
## its fall wakes the asleep near it.
func test_one_blow_kills_an_enemy() -> bool:
	_build(true)
	var night := await _enter(83401)
	check(night != null, "control: the Night shift's room")
	if night == null:
		return true
	check_eq(_director.room_type(), EASTER.type_of(RULES.NIGHT), "control: in the Night shift")
	var enemies: Array[Node3D] = night.call(&"alive")
	check(enemies.size() >= COUNT_MIN and enemies.size() <= COUNT_MAX, "§8яяа.7 8-12 enemies: %d" % enemies.size())
	check(enemies.all(func(enemy: Node3D) -> bool: return night.call(&"is_asleep", enemy)), "each asleep on its place")
	for enemy in enemies:
		var scene: PackedScene = _director.ctx.enemy_scenes[enemy.get(&"role")]
		var plain := scene.instantiate() as Node3D
		add_node(plain)
		check((plain.get_node(^"Health") as Health).max_hp > 1.0, "control: a %s outside takes more than a blow of 1" % enemy.get(&"role"))
		plain.queue_free()
		break
	var first := enemies[0]
	_hit_enemy(first)
	check((first.get_node(^"Health") as Health).is_dead(), "§8яяа.7 one blow of 1 kills")
	var woken := enemies.filter(func(enemy: Node3D) -> bool:
		return enemy != first and Flat.distance(enemy.global_position, first.global_position) <= NIGHT.tuned(&"night/alarm") and not night.call(&"is_asleep", enemy))
	var near := enemies.filter(func(enemy: Node3D) -> bool:
		return enemy != first and Flat.distance(enemy.global_position, first.global_position) <= NIGHT.tuned(&"night/alarm"))
	check_eq(woken.size(), near.size(), "its fall wakes the ones near")
	for enemy in enemies.slice(1):
		_hit_enemy(enemy)
		check((enemy.get_node(^"Health") as Health).is_dead(), "%s: one blow" % enemy.get(&"role"))
	return true


# --- the tries -----------------------------------------------------------------------


## One hit on the hero - the try's death, past the casing: the room again at once, the
## same enemies on their places (the killed ones too), the hero at the way in with his
## health of the way in, the counter one up; no death of the run.
func test_one_hit_restarts_the_room() -> bool:
	_build()
	var night := await _enter(83402)
	if night == null:
		check(false, "control: the room")
		return true
	var entry := _health().hp
	var before: Array[Vector3] = []
	for enemy: Node3D in night.call(&"alive"):
		before.append(enemy.global_position)
	var enemies: Array[Node3D] = night.call(&"alive")
	_hit_enemy(enemies[0])
	_hit_enemy(enemies[1])
	await physics_frames(1)
	check_eq((night.call(&"alive") as Array).size(), before.size() - 2, "control: two down")
	_player.teleport(_arena.to_global(Vector3(3.0, 0.0, 4.0)))
	_player.set_casing(1)
	check(_hit_hero(enemies[2]), "§8яяа.7 the hit lands, the casing no help")
	await physics_frames(3)
	check_eq(_died, 0, "no death of the run")
	check_eq(_director.room_type(), EASTER.type_of(RULES.NIGHT), "§8яяа.7 still in the room")
	check_eq(int(night.get(&"deaths")), 1, "a try's death")
	check_near(_health().hp, entry, "§8яяа.7 his health of the way in")
	check(not _health().is_dead(), "he stands")
	check(Flat.distance(_player.global_position, _arena.get_player_spawn()) < 0.1, "§8яяа.7 back at the way in")
	var after: Array[Node3D] = night.call(&"alive")
	check_eq(after.size(), before.size(), "§8яяа.7 the same enemies again, the killed too")
	for index in mini(after.size(), before.size()):
		check(after[index].global_position.distance_to(before[index]) < 0.05, "§8яяа.7 on their places: %s" % after[index].get(&"role"))
	check(after.all(func(enemy: Node3D) -> bool: return night.call(&"is_asleep", enemy)), "asleep again")
	var look: Node = night.get(&"look")
	check_eq((look.get(&"counter") as Label).text, Strings.of(LOOK.COUNTER_KEY) % [2, TRIES], "§8яяа.7 the counter: the second try")
	check_eq(_events("try").size(), 1, "the log: the try")
	return true


## The dash's i-frames keep him in the room as ever.
func test_the_dash_keeps_him() -> bool:
	_build()
	var night := await _enter(83403)
	if night == null:
		check(false, "control: the room")
		return true
	var enemies: Array[Node3D] = night.call(&"alive")
	_health().invulnerable = true
	check(not _hit_hero(enemies[0]), "§8яяа.7 in the dash's i-frames nothing lands")
	_health().invulnerable = false
	await physics_frames(2)
	check_eq(int(night.get(&"deaths")), 0, "no try spent")
	return true


## The third death: the exit room, no reward, the health of the way in, no life spent.
func test_the_third_death_leads_out_bare() -> bool:
	_build()
	var night := await _enter(83404)
	if night == null:
		check(false, "control: the room")
		return true
	var entry := _health().hp
	var lives := _player.revive.lives
	for index in TRIES:
		check_eq(_director.room_type(), EASTER.type_of(RULES.NIGHT), "try %d: in the room" % (index + 1))
		var enemies: Array[Node3D] = night.call(&"alive") if is_instance_valid(night) else ([] as Array[Node3D])
		if enemies.is_empty():
			break
		_hit_hero(enemies[0])
		await RunSteps.room_built(_director)
	check_eq(_director.room_type(), EASTER.EXIT, "§8яяа.7 the third death - the exit room")
	check_eq(_died, 0, "no death of the run")
	check_near(_health().hp, entry, "§8яяа.1 his health of the way in")
	check_eq(_player.revive.lives, lives, "no life spent")
	check(_director.get_rewards().is_empty() and _director.get_upgrade_pickups().is_empty(), "§8яяа.7 no reward")
	check(_waves.alive_count() == 0, "its enemies gone")
	check(_health().before_death.get_object() != _easter(), "his say at death his own again")
	check(_health().pre_hit.get_object() == _player, "his pre_hit his own again")
	check_eq(_events("try").size(), TRIES, "the log: three tries")
	var ends := _events("end")
	check_eq(ends.size(), 1, "the log: the end")
	if not ends.is_empty():
		check_eq(String(ends[0].get("outcome", "")), "death", "its outcome")
	return true


## All killed: the win - the exit room with the reward and his health of the way in, though his own drum
## hurt him inside and a try was lost (a bonus room).
func test_the_win_has_the_reward() -> bool:
	_build()
	_director.begin(83405)
	await physics_frames(3)
	_health().apply_hit(HitInfo.make(12.0, HitInfo.KIND_MELEE))
	await physics_frames(2)
	_player.invulnerable_for(0.0)
	_easter().enter(RULES.NIGHT)
	await RunSteps.room_built(_director)
	var night := _easter().field
	if night == null:
		check(false, "control: the room")
		return true
	var entry := _health().hp
	check(entry < _health().max_hp, "control: hurt before it")
	_hit_hero((night.call(&"alive") as Array)[0])
	await physics_frames(3)
	check_eq(int(night.get(&"deaths")), 1, "control: a try lost")
	_player.invulnerable_for(0.0)
	_health().apply_hit(HitInfo.make(_health().max_hp * 0.3, HitInfo.KIND_MELEE, _player))
	await physics_frames(2)
	check(_health().hp < entry - 1.0, "control: his own drum hurt him (%.1f of %.1f)" % [_health().hp, entry])
	check_eq(int(night.get(&"deaths")), 1, "control: his own blow no try's death")
	for enemy: Node3D in night.call(&"alive"):
		_hit_enemy(enemy)
	# §8ю.4: the exit room is built in the door's dark.
	for i in 180:
		if _director.room_type() == EASTER.EXIT:
			break
		await physics_frames(1)
	await RunSteps.room_built(_director)
	check_eq(_director.room_type(), EASTER.EXIT, "§8яяа.7 all killed - the exit room")
	check_near(_health().hp, entry, "§8яяа.1 won: his health of the way in")
	check_eq(_director.get_upgrade_pickups().size(), 1, "§8яяа.7 the reward: the card")
	check_eq(_director.get_rewards().size(), 2, "and the scrap and the wish")
	var ends := _events("end")
	check_eq(ends.size(), 1, "the log: the end")
	if not ends.is_empty():
		check_eq(String(ends[0].get("outcome", "")), "win", "its outcome")
	return true


# --- the look --------------------------------------------------------------------------


## The pixels and the straight-down camera in the Night shift alone: none before, none
## in the Zone, none after it.
func test_the_pixels_in_this_room_alone() -> bool:
	_build()
	var rig := add_node(CAMERA_SCENE.instantiate()) as CameraRig
	rig.camera.make_current()
	_director.begin(83406)
	await physics_frames(3)
	check(tree.get_nodes_in_group(LOOK.PIXEL_GROUP).is_empty(), "no pixels in a room of the run")
	check(not rig.top, "the camera tilted")
	_easter().enter(RULES.NIGHT)
	await RunSteps.room_built(_director)
	var pixels := tree.get_nodes_in_group(LOOK.PIXEL_GROUP)
	check_eq(pixels.size(), 1, "§8яяа.7 the pixels in the Night shift")
	if not pixels.is_empty():
		var material := (pixels[0] as CanvasItem).material as ShaderMaterial
		check_near(float(material.get_shader_parameter(&"pixel")), PIXEL, "§8яяа.7 a pixel of 4 screen pixels")
	check(rig.top, "§8яяа.7 the camera straight down")
	var night := _easter().field
	if night != null:
		for enemy: Node3D in night.call(&"alive"):
			_hit_enemy(enemy)
	await physics_frames(6)
	check_eq(_director.room_type(), EASTER.EXIT, "control: out")
	check(tree.get_nodes_in_group(LOOK.PIXEL_GROUP).is_empty(), "§8яяа.7 the pixels gone after it")
	check(not rig.top, "the camera tilted again")
	var doors := _arena.get_doors().filter(func(door: Door) -> bool: return door.is_open())
	if not doors.is_empty():
		(doors[0] as Door).entered.emit((doors[0] as Door).kind)
		await RunSteps.room_built(_director)
	check(tree.get_nodes_in_group(LOOK.PIXEL_GROUP).is_empty(), "none in the tier's next room")
	return true


## §8яяа.7.6: the room's music tier 3's heavy one, a crowded room's (MusicVariants.of_room: the industrial,
## its file there, the variants on) - from the room's start, the fight on.
func test_the_music_a_crowded_rooms() -> bool:
	_build()
	_knob(&"music/variants", 1.0)
	_music = MusicDirector.ensure(tree)
	await physics_frames(1)
	var night := await _enter(83410)
	if night == null:
		check(false, "control: the room")
		return true
	var crowded := MusicVariants.of_room(true, &"")
	if MusicDirector.is_there(MusicVariants.TIER_3[MusicVariants.INDUSTRIAL]):
		check_eq(crowded, MusicVariants.TIER_3[MusicVariants.INDUSTRIAL], "control: the industrial's file there, the knob on")
	check_eq(_music.wanted_track(), crowded, "§8яяа.7.6 the Night shift plays the crowded rooms' track")
	return true


## A try lost mid-dash: no teal line of his dash from where he fell to the way in (the
## restart moves him; DashVanish would end its line there).
func test_no_dash_line_over_the_restart() -> bool:
	_build()
	var night := await _enter(83407)
	if night == null:
		check(false, "control: the room")
		return true
	var look := _player.get_node_or_null(^"Look") as HeroLook
	var vanish := look.dash_vanish() if look != null else null
	check(vanish != null, "control: his dash's look")
	if vanish == null:
		return true
	_player.teleport(_arena.to_global(Vector3(4.0, 0.0, 2.0)))
	await physics_frames(2)
	check(_player.dash_toward(Vector3.RIGHT), "control: a dash")
	await physics_frames(2)
	var line := vanish.line_node()
	check(line.visible, "control: his dash's line drawn")
	_health().before_death.call(HitInfo.make(1.0, HitInfo.KIND_MELEE))
	for frame in 4:
		await physics_frames(1)
		check(not line.visible, "frame %d: no line over the restart" % frame)
	check_eq(int(night.get(&"deaths")), 1, "control: a try's death")
	check(Flat.distance(_player.global_position, _arena.get_player_spawn()) < 0.1, "control: at the way in")
	return true


## A new run begun inside the easter (its rooms' script, the camera, the pixels): none
## of it stays - the run's room no easter's, the hero's say at death his own.
func test_a_new_run_drops_the_easter() -> bool:
	_build()
	var rig := add_node(CAMERA_SCENE.instantiate()) as CameraRig
	rig.camera.make_current()
	var night := await _enter(83408)
	if night == null:
		check(false, "control: the room")
		return true
	check(rig.top and not tree.get_nodes_in_group(LOOK.PIXEL_GROUP).is_empty(), "control: its camera and pixels")
	_director.begin(83409)
	await physics_frames(4)
	check(_director.room_type() != EASTER.type_of(RULES.NIGHT) and _director.room_type() != EASTER.EXIT, "the new run's room no easter's: %s" % _director.room_type())
	check(not is_instance_valid(night) or night.is_queued_for_deletion() or not night.is_inside_tree(), "its room's script gone")
	check(_easter().field == null, "the part holds none")
	check(tree.get_nodes_in_group(LOOK.PIXEL_GROUP).is_empty(), "no pixels")
	check(not rig.top, "the camera tilted again")
	check(_health().before_death.get_object() != _easter(), "his say at death his own")
	return true
