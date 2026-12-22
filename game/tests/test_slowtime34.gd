## Rules §8яо.2 (task 34.2, «Четвёртое измерение»; docs/tasks/34_plan.md): the
## active chamber's shot slows the world `slowtime/slow` 95 % for `slowtime/sec`
## 3 s - an enemy, a shot, a beam, a hazard, a lift x0.05, a boss its first
## `slowtime/boss_sec` 1.5 s - task 64.8: with a boss in the room all of it 1.5 s
## (her escort, the grey, the muffle); the hero as ever; the
## kamikaze's wreck falls slower (its speeds, gravity, settle timer), the
## world's particles too; the world grey (a quad over the screen, the hero's
## stencil mark kept in colour), the sound muffled; all as it was after. A
## decree's tick the world's too: «Капремонт»'s crack x0.05 (the lead after
## dev1's bot on task-34, seed 32, room 2.3). Its node warm before its first
## shot (task 35, the author's drop on task-34).
## Task 67.3б: those 3 s at 95 % are the chamber's level 3 now (level 1 - 2 s at 80 %,
## drum/module_levels.gd): the world's clock is measured at level 3's numbers (_level_3).
## Task 70.2 (the author 17.12: «срезать точно 50%»; «на боссах … всё время, а не
## половину»): the time halved on every level - 1 / 1.25 / 1.5 s; with a boss in the room
## half the level's (`slowtime/boss_share` 0.5 in place of `slowtime/boss_sec` 1.5 s):
## level 3 here - 1.5 s, with a boss 0.75 s. Each level on the chamber's shot: test_wheel70.
extends TestCase

const SOURCE := &"test_slowtime34"
const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const JUMPER_SCENE := preload("res://enemies/jumper.tscn")
const BOSS_SCENE := preload("res://enemies/boss.tscn")
const CORE_SCENE := preload("res://enemies/house_core.tscn")
const SLOWTIME := preload("res://drum/slowtime.gd")
const BLAST := preload("res://enemies/kamikaze_blast.gd")
const MAIN_SCENE := preload("res://main.tscn")
const LEVELS := preload("res://drum/module_levels.gd")
## The world's share in the slow and how near a measure of it must come.
const SHARE := 0.05
const SLACK := 0.02

var _arena: Arena
var _player: Player
var _scene: Node


func cleanup() -> void:
	for action: StringName in [&"move_right", &"move_left"]:
		Input.action_release(action)
	for node in tree.get_nodes_in_group(SLOWTIME.GROUP) if tree != null else []:
		node.free()
	WorldTime.end()
	AudioBuses.slowtime_muffle(false)
	if _scene != null and is_instance_valid(_scene):
		if _scene.get_parent() != null:
			_scene.get_parent().remove_child(_scene)
		_scene.free()
	_scene = null
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	if tree != null:
		tree.paused = false
	super.cleanup()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## Task 67.3б: the chamber's level 3 - 95 % slower, 1.5 s since 70.2 (its knobs' values there).
func _level_3() -> void:
	_knob(&"slowtime/sec", LEVELS.tuned(&"slowtime/sec_l3"))
	_knob(&"slowtime/slow", LEVELS.tuned(&"slowtime/slow_l3"))


## A room of 24 x 18 (test_boss's), the hero at `hero`, a camera over it.
func _room(hero: Vector3 = Vector3(0.0, 0.0, 6.0)) -> void:
	_level_3()
	var layout := RoomLayout.new()
	layout.id = &"slowtime_room"
	layout.size = Vector2(24.0, 18.0)
	layout.player_spawn = Vector2(hero.x, hero.z)
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = hero
	add_node(_player)
	var camera := Camera3D.new()
	camera.position = Vector3(0.0, 16.0, 12.0)
	add_node(camera)
	camera.look_at(Vector3.ZERO)
	camera.current = true


func _slow() -> Node:
	var node: Node = SLOWTIME.start(_player)
	await physics_frames(2)
	return node


func test_the_numbers_and_the_chamber() -> bool:
	# Task 67.3б (levels.csv): level 1 at 80 %, level 2 at 90 %, level 3 §8яо.2's 95 %; task 70.2
	# the time halved - 1 s, 1.25 s, 1.5 s (was 2 / 2.5 / 3); with a boss half of it.
	check_near(WorldTime.TUNING[&"slowtime/sec"], 1.0, "70.2 level 1: 1 s")
	check_near(WorldTime.TUNING[&"slowtime/slow"], 0.8, "level 1: 80 % slower")
	check_near(LEVELS.tuned(&"slowtime/sec_l2"), 1.25, "70.2 level 2: 1.25 s")
	check_near(LEVELS.tuned(&"slowtime/slow_l2"), 0.9, "level 2: 90 %")
	check_near(LEVELS.tuned(&"slowtime/sec_l3"), 1.5, "70.2 level 3: 1.5 s")
	check_near(LEVELS.tuned(&"slowtime/slow_l3"), 0.95, "level 3: 95 % slower")
	check_near(WorldTime.TUNING[&"slowtime/boss_share"], 0.5, "70.2 a boss: half")
	var def := ModuleDb.get_def(&"slowtime")
	check(def != null and def.title == "Четвёртое измерение", "its chamber «Четвёртое измерение»")
	check(ModuleDb.augment_actives().has(&"slowtime"), "an active augment")
	check(MetaPerks.POOL_START.has(&"slowtime"), "§8яо: in the choice from tier 1")
	check(ResourceLoader.exists("res://art/ui/chambers/slowtime.png") and ResourceLoader.exists("res://art/ui/chambers/slowtime_small.png"), "its icon (tools/art/chamber_icons.py, the author's card)")
	return true


## The clock: a world node x0.05, the hero x1, a boss x0.05 her first half - and
## with her in the room (task 64.8, 70.2) the whole world's slow 0.75 s, 1.5 s with none; a
## step asked twice in a tick the same (a subclass and its base); none without
## its owner.
func test_the_world_s_clock() -> bool:
	_room()
	var owner := Node.new()
	add_node(owner)
	var creep := CREEP_SCENE.instantiate() as Enemy
	creep.setup(_player, _arena.nav)
	creep.position = Vector3(5.0, 0.0, 0.0)
	add_node(creep)
	var boss := BOSS_SCENE.instantiate() as Boss
	boss.setup(_player, _arena.nav)
	boss.position = Vector3(-5.0, 0.0, -4.0)
	add_node(boss)
	await physics_frames(2)
	check_near(WorldTime.of(creep), 1.0, "control: x1 before")
	WorldTime.begin(owner)
	check_near(WorldTime.of(creep), SHARE, "§8яо.2 an enemy x0.05")
	check_near(WorldTime.of(_player), 1.0, "the hero as ever")
	check_near(WorldTime.of(boss), SHARE, "a boss slowed too")
	var first := WorldTime.delta(creep, 1.0 / 60.0)
	check_near(first, SHARE / 60.0, "its step", 0.00001)
	check_near(WorldTime.delta(creep, first), first, "the same step twice in a tick (never slowed twice)", 0.000001)
	check_near(WorldTime.left(), 0.75, "64.8, 70.2 a boss in the room: the slow half its 1.5 s in all", 0.0001)
	WorldTime.tick(0.8)
	check_near(WorldTime.of(boss), 1.0, "§8яо.2 a boss after 0.75 s as ever")
	check(not WorldTime.active(), "64.8 the world's slow over with hers")
	check_near(WorldTime.of(creep), 1.0, "64.8 her escort as ever too")
	boss.free()
	await physics_frames(1)
	WorldTime.begin(owner)
	check_near(WorldTime.left(), 1.5, "no boss: 1.5 s", 0.0001)
	WorldTime.tick(0.8)
	check_near(WorldTime.of(creep), SHARE, "an enemy still slow at 0.8 s")
	WorldTime.tick(0.75)
	check(not WorldTime.active(), "1.5 s - over")
	check_near(WorldTime.of(creep), 1.0, "the world as ever")
	WorldTime.begin(owner)
	owner.free()
	check(not WorldTime.active(), "its owner gone - none")
	return true


## An enemy on the hero x0.05 (its walk, its clip's pace), the hero as ever.
func test_an_enemy_slow_the_hero_as_ever() -> bool:
	_room(Vector3(0.0, 0.0, 6.0))
	var creep := CREEP_SCENE.instantiate() as Enemy
	creep.setup(_player, _arena.nav)
	creep.position = Vector3(0.0, 0.0, -6.0)
	add_node(creep)
	await physics_frames(40)
	var before := creep.global_position
	await physics_frames(30)
	var normal := before.distance_to(creep.global_position)
	check(normal > 1.0, "control: it walks on the hero (%.2f m in 0.5 s)" % normal)
	var node := await _slow()
	before = creep.global_position
	await physics_frames(30)
	var slow := before.distance_to(creep.global_position)
	check_near(slow / maxf(normal, 0.001), SHARE, "§8яо.2 its walk x0.05: %.3f m against %.3f" % [slow, normal], SLACK)
	var look := creep.get_node_or_null(^"Visual") as CharacterVisual
	if look == null:
		for child in creep.get_children():
			if child is CharacterVisual:
				look = child
	if look != null and look.has_model():
		check(look.animation_player.speed_scale <= 0.2, "its clip slowed: x%.2f" % look.animation_player.speed_scale)
	# The hero: his run as ever.
	var from := _player.global_position
	Input.action_press(&"move_right")
	await physics_frames(30)
	Input.action_release(&"move_right")
	var ran := from.distance_to(_player.global_position)
	check(ran > Tuning.f(&"player/speed", 7.0) * 0.5 * 0.6, "§8яо.2 the hero runs as ever: %.2f m in 0.5 s" % ran)
	check(is_instance_valid(node), "control: the slow on")
	return true


## The lead (QA's acceptance of 34.2; §8яо.2 «его удары»): a push of the hero's
## blow is his - x1, fading in his time: the same way in the same time in the
## slow as out of it (the one pushed slowed again where it stops).
func test_a_push_of_his_blow_as_ever() -> bool:
	_room(Vector3(0.0, 0.0, 8.0))
	var ways: Array[float] = []
	for slow: bool in [false, true]:
		var creep := CREEP_SCENE.instantiate() as Enemy
		creep.setup(_player, _arena.nav)
		creep.position = Vector3(-6.0, 0.0, -2.0)
		add_node(creep)
		await physics_frames(40)
		creep.stun(30.0)
		if slow:
			await _slow()
		var from := creep.global_position
		creep.apply_knockback(Vector3(10.0, 0.0, 0.0))
		await physics_frames(12)
		ways.append(Vector2(creep.global_position.x - from.x, creep.global_position.z - from.z).length())
		await physics_frames(48)
		ways.append(Vector2(creep.global_position.x - from.x, creep.global_position.z - from.z).length())
		if slow:
			check_near(WorldTime.of(creep), SHARE, "control: the one pushed in the slow world")
			check(creep.knockback_velocity() == Vector3.ZERO, "§8яо.2 its push spent in his time (0.33 s)")
		creep.free()
	check(ways[1] > 1.0, "control: a push of 10 m/s takes it %.2f m" % ways[1])
	check_near(ways[2], ways[0], "§8яо.2 in 0.2 s the same way in the slow (%.2f m) as out of it" % ways[0], 0.03)
	check_near(ways[3], ways[1], "§8яо.2 its whole way the same (%.2f m)" % ways[1], 0.03)
	return true


## A jumper's leap in the slow: its clock x0.05, its body on its arc (its own
## move_and_slide steps the tick's real time - not the slowed one, 20 times its
## step and ever further off).
func test_a_jumper_s_leap_on_its_arc() -> bool:
	_room(Vector3(0.0, 0.0, 6.0))
	var jumper := JUMPER_SCENE.instantiate() as Jumper
	jumper.setup(_player, _arena.nav)
	jumper.position = Vector3(0.0, 0.0, -2.0)
	add_node(jumper)
	await physics_frames(40)
	jumper.call(&"_enter", Jumper.State.LEAP)
	await physics_frames(2)
	check(jumper.is_leaping(), "control: it leaps")
	await _slow()
	var left := jumper.leap_left()
	var worst := 0.0
	for frame in 30:
		await physics_frames(1)
		var done := clampf(1.0 - float(jumper.get(&"_state_left")) / float(jumper.get(&"_leap_total")), 0.0, 1.0)
		var there: Vector3 = (jumper.get(&"_leap_from") as Vector3).lerp(jumper.get(&"_aim") as Vector3, done)
		worst = maxf(worst, Vector2(there.x - jumper.global_position.x, there.z - jumper.global_position.z).length())
	check(jumper.is_leaping(), "§8яо.2 still in the air")
	check_near(left - jumper.leap_left(), 0.5 * SHARE, "§8яо.2 its leap's clock x0.05", 0.01)
	check(worst < 0.05, "§8яо.2 its body on its arc in the slow (worst %.3f m off)" % worst)
	return true


## A shot (a rivet), a hazard (a press, a boiling puddle), a lift - x0.05.
func test_a_shot_a_hazard_a_lift() -> bool:
	_room()
	_knob(&"lift/on", 1.0)
	var rivet := Rivet.new()
	rivet.setup(_arena, Vector3(-10.0, 1.0, -8.0), Vector3.RIGHT, 6.0, 0.0, [] as Array[RID], _arena)
	add_node(rivet)
	var press := MachinePress.new().setup(Rect2(8.0, -8.0, 2.0, 2.0))
	_arena.add_child(press)
	var puddle := WaterPuddle.new().setup(_arena, Vector3(8.0, 0.0, 6.0), 1.0, 30.0)
	_arena.add_child(puddle)
	var holder := Node3D.new()
	_arena.add_child(holder)
	var lift := FreightLift.make(_arena.layout, Rect2(-11.0, 6.0, 2.0, 2.0), 0.0)
	holder.add_child(lift)
	await physics_frames(3)
	var marks := [rivet.global_position.x, press.clock, puddle.left(), float(lift.get(&"_clock"))]
	await physics_frames(30)
	var normal := [rivet.global_position.x - marks[0], press.clock - marks[1], marks[2] - puddle.left(), float(lift.get(&"_clock")) - marks[3]]
	await _slow()
	marks = [rivet.global_position.x, press.clock, puddle.left(), float(lift.get(&"_clock"))]
	await physics_frames(30)
	var slow := [rivet.global_position.x - marks[0], press.clock - marks[1], marks[2] - puddle.left(), float(lift.get(&"_clock")) - marks[3]]
	var names := ["a shot's flight", "a press's clock", "a puddle's time", "a lift's clock"]
	for i in names.size():
		check(float(normal[i]) > 0.05, "control: %s runs (%.3f)" % [names[i], float(normal[i])])
		check_near(float(slow[i]) / maxf(float(normal[i]), 0.0001), SHARE, "§8яо.2 %s x0.05: %.4f against %.4f" % [names[i], float(slow[i]), float(normal[i])], SLACK)
	return true


## A beam (the roof's): its sweep's age x0.05.
func test_a_beam() -> bool:
	_level_3()
	_arena = Arena.new()
	_arena.layout = RoomTemplates.make(RoomTemplates.ROOF)
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = Vector3(0.0, 0.0, -1.9)
	add_node(_player)
	var core := CORE_SCENE.instantiate() as HouseCore
	core.setup(_player, _arena.nav)
	core.position = Vector3(RoofRoom.CORE_FRONT.x, 0.0, RoofRoom.CORE_FRONT.y)
	core.held = true
	add_node(core)
	await physics_frames(3)
	var beam := RoofBeam.new()
	beam.setup(core, core.global_position, -0.5, PI * 0.5)
	add_node(beam)
	await physics_frames(3)
	var age := float(beam.get(&"_age"))
	await physics_frames(20)
	var normal := float(beam.get(&"_age")) - age
	await _slow()
	age = float(beam.get(&"_age"))
	await physics_frames(20)
	var slow := float(beam.get(&"_age")) - age
	check(normal > 0.2, "control: its age runs (%.3f)" % normal)
	check_near(slow / maxf(normal, 0.0001), SHARE, "§8яо.2 a beam x0.05: %.4f against %.4f" % [slow, normal], SLACK)
	return true


## A boss (the Trio) slowed half the time (70.2: level 3's 1.5 s - 0.75 s); task 64.8 (the author: «боссы выходят из
## него за половину действия … но серый экран и остальное остаются на полный тайминг -
## в боссах все должно быть половиной»): an enemy of hers (a creep), the grey and the
## muffle end with her. Red on the old code: the grey and the creep held 3 s.
func test_with_a_boss_all_of_it_half() -> bool:
	_room()
	var boss := BOSS_SCENE.instantiate() as Boss
	boss.setup(_player, _arena.nav)
	boss.position = Vector3(-6.0, 0.0, -4.0)
	add_node(boss)
	var creep := CREEP_SCENE.instantiate() as Enemy
	creep.setup(_player, _arena.nav)
	creep.position = Vector3(6.0, 0.0, -4.0)
	add_node(creep)
	await physics_frames(3)
	await _slow()
	check_near(WorldTime.of(boss), SHARE, "§8яо.2 the boss slowed")
	var node: Node = tree.get_first_node_in_group(SLOWTIME.GROUP)
	await seconds(0.5)
	check_near(WorldTime.of(boss), SHARE, "at 0.5 s still")
	check_near(WorldTime.of(creep), SHARE, "her escort too")
	check(node != null and bool((node.call(&"shown") as Dictionary)["quad"]) and AudioBuses.slowtime_muffled(), "control: grey and muffled at 0.5 s")
	await seconds(0.4)
	check_near(WorldTime.of(boss), 1.0, "§8яо.2, 70.2 after 0.75 s the boss as ever")
	check_near(WorldTime.of(creep), 1.0, "64.8 her escort as ever with her")
	check(not AudioBuses.slowtime_muffled(), "64.8 the sound back with her")
	await seconds(SLOWTIME.FADE_SEC + 0.1)
	var shown: Dictionary = node.call(&"shown") if node != null else {}
	check(not bool(shown.get("on", true)) and not bool(shown.get("quad", true)), "64.8 the grey gone with her: %s" % [shown])
	return true


## The kamikaze's wreck: its speeds and gravity slowed, its settle timer
## stopped; all back after. The world's particles, old and new, x0.05, back after.
func test_the_wreck_and_the_particles() -> bool:
	_room()
	var spark := CPUParticles3D.new()
	_arena.add_child(spark)
	await physics_frames(2)
	var pile := BLAST.parts(_player, Vector3(4.0, 0.0, 0.0)) as Node3D
	await physics_frames(1)
	check(pile.is_in_group(WorldTime.BODIES), "control: the wreck's pile of the world's bodies")
	var body: RigidBody3D = null
	var timer: Timer = null
	for child in pile.get_children():
		if child is RigidBody3D and body == null:
			body = child
		if child is Timer:
			timer = child
	var speed := body.linear_velocity.length()
	var gravity := body.gravity_scale
	var node := await _slow()
	check_near(body.linear_velocity.length() / maxf(speed, 0.001), SHARE, "§8яо.2 the wreck's speed x0.05", 0.03)
	check_near(body.gravity_scale, gravity * SHARE * SHARE, "its gravity x0.05² (the same fall, slower)", 0.0001)
	check(timer != null and timer.paused, "its settle timer stopped")
	check_near(spark.speed_scale, SHARE, "§8яо.2 a particle system of the world x0.05")
	var late := CPUParticles3D.new()
	_arena.add_child(late)
	await physics_frames(2)
	check_near(late.speed_scale, SHARE, "a new one too")
	WorldTime.tick(10.0)
	await physics_frames(3)
	check_near(body.gravity_scale, gravity, "§8яо.2 its gravity back", 0.0001)
	check(timer != null and not timer.paused, "its timer on again")
	check_near(spark.speed_scale, 1.0, "the particles back")
	check_near(late.speed_scale, 1.0, "the new one too")
	return true


## The world grey, the hero in colour: a quad over the screen, the first of the
## transparent pass, greying every pixel not his stencil mark (2); his toon
## marking his pixels in the opaque pass while it lasts; the sound muffled.
## All back after.
func test_the_world_grey_the_hero_in_colour() -> bool:
	_room()
	await physics_frames(3)
	var node := await _slow()
	await seconds(0.3)
	var camera := get_viewport_camera()
	var quad := camera.get_node_or_null(^"SlowtimeGrey") as MeshInstance3D if camera != null else null
	check(quad != null, "§8яо.2 the grey over the screen")
	if quad != null:
		var material := quad.material_override as ShaderMaterial
		check(material.shader.code.contains("stencil_mode read, compare_not_equal, %d;" % HeroLook.MASK_REF), "the grey off the hero's mark (%d)" % HeroLook.MASK_REF)
		check_eq(material.render_priority, -128, "the first of the transparent pass: the red telegraphs, the x-rays after it in colour")
		check(material.shader.code.contains("hint_screen_texture") and not material.shader.code.contains("0.55, 0.3"), "a grey of the screen, no violet")
		check_near(float(material.get_shader_parameter(&"amount")), 1.0, "faded in", 0.01)
	var marked := int((node.call(&"shown") as Dictionary).get("marked", 0))
	check(marked > 0, "§8яо.2 his toon marks his pixels: %d materials" % marked)
	check(ArtToon.marking_shader(HeroLook.MASK_REF).code.contains("stencil_mode write, compare_always, %d;" % HeroLook.MASK_REF), "his marking toon writes the mark")
	check(AudioBuses.slowtime_muffled(), "§8яо.2 the sound muffled")
	WorldTime.tick(10.0)
	await seconds(0.4)
	check(is_instance_valid(node) and not bool((node.call(&"shown") as Dictionary)["on"]), "over: dormant (the room's, for its next shot)")
	check(not bool((node.call(&"shown") as Dictionary)["quad"]), "the grey hidden")
	check(not AudioBuses.slowtime_muffled(), "the sound back")
	for mesh_node in _player.find_children("*", "MeshInstance3D", true, false):
		var mesh := mesh_node as MeshInstance3D
		for surface in mesh.mesh.get_surface_count() if mesh.mesh != null else 0:
			check(mesh.get_active_material(surface) == null or (mesh.get_active_material(surface) as ShaderMaterial) == null or (mesh.get_active_material(surface) as ShaderMaterial).shader != ArtToon.marking_shader(HeroLook.MASK_REF), "his toon back: %s" % mesh.name)
	return true


## The lead after dev1's bot on task-34 (seed 32, room 2.3: a crowd in a fallen
## section): the decrees tick in the director's step, their world's time through
## WorldTime - «Капремонт»'s crack runs out x0.05 in the slow (its enemies walk
## off it x0.05) and falls in the time it had left after. («Уплотнение»'s
## tenants: test_world_time_coverage34.)
func test_the_capital_s_crack() -> bool:
	_knob(&"decree/force", float(Decree.ORDER.find(Decree.CAPITAL) + 1))
	for knob: StringName in [&"run/tiers", &"run/start_tier", &"decree/capital_group", &"decree/capital_gap"]:
		_knob(knob, 1.0)
	for knob: StringName in [&"wave/spawn_telegraph", &"decree/capital_start", &"decree/capital_period_spread"]:
		_knob(knob, 0.0)
	_knob(&"decree/capital_first", -1.0)
	_knob(&"decree/capital_period", 2.0)
	_knob(&"decree/capital_warn", 0.6)
	_level_3()
	_knob(&"slowtime/sec", 10.0)
	(load("res://main.gd") as GDScript).set(&"pending_seed", 31110)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(4)
	var director: RunDirector = _scene.get(&"director")
	var decree: Decree = null
	for room in director.run.tier.size():
		if Decree.fits(director.run.tier.type_of(room + 1)):
			director.run.room = room + 1
			director.call(&"_start_tier_room")
			await physics_frames(3)
			decree = director.decree()
			break
	check(decree != null and decree.id == Decree.CAPITAL, "control: «Капремонт» in the fight")
	if decree == null or decree.id != Decree.CAPITAL:
		return true
	_player = _scene.get(&"player") as Player
	_player.health.invulnerable = true
	var frames := 0
	while int(decree.get(&"warned")) < 0 and frames < 240:
		await physics_frames(1)
		frames += 1
	var index := int(decree.get(&"warned"))
	check(index >= 0, "control: a section cracked by the clock")
	if index < 0:
		return true
	await _slow()
	var warn := float(decree.get(&"warn_left"))
	await physics_frames(30)
	check_near(warn - float(decree.get(&"warn_left")), 0.5 * SHARE, "§8яо.2 its crack runs out x0.05 in the slow (0.5 s: 0.025 s)", 0.006)
	check(not bool((decree.get(&"fallen") as Array)[index]), "§8яо.2 the cracked section stands through the slow")
	for node in tree.get_nodes_in_group(SLOWTIME.GROUP):
		node.free()
	WorldTime.end()
	var left := float(decree.get(&"warn_left"))
	frames = 0
	while not bool((decree.get(&"fallen") as Array)[index]) and frames < 120:
		await physics_frames(1)
		frames += 1
	check_near(float(frames) / 60.0, left, "after the slow it falls in the time it had left", 0.05)
	return true


## Task 35 (the author's drop on task-34: its shot compiled its shaders - the
## first 58-117 ms, each 16-27 ms): the room's node warm before the first shot -
## dormant, its shaders drawn once unseen (the hero's marking toon, the grey at
## amount 0), the world not slowed; the shot switches that one on - no node, no
## grey, no shader made at it; after it dormant again, the next shot the same.
## The grey's shader one, its screen copy without its mip chain.
func test_warm_before_its_first_shot() -> bool:
	_room()
	await physics_frames(3)
	var node: Node = SLOWTIME.warm(_player)
	check(node != null and node.is_inside_tree(), "control: the room's node made")
	if node == null:
		return true
	check(not WorldTime.active(), "warm: the world as ever")
	var shown: Dictionary = node.call(&"shown")
	check(int(shown["marked"]) > 0 and bool(shown["quad"]), "warm: his marking toon and the grey drawn (%s)" % [shown])
	var quad := get_viewport_camera().get_node_or_null(^"SlowtimeGrey") as MeshInstance3D
	check(quad != null and (quad.material_override as ShaderMaterial).shader == SLOWTIME.quad_shader(), "the grey's one shader")
	check_near(float((quad.material_override as ShaderMaterial).get_shader_parameter(&"amount")) if quad != null else -1.0, 0.0, "warm: the grey at amount 0 (unseen)")
	check(SLOWTIME.QUAD_SHADER.contains("hint_screen_texture, filter_linear;"), "the screen's copy without its mip chain")
	await frames(SLOWTIME.WARM_FRAMES + 1)
	shown = node.call(&"shown")
	check(int(shown["marked"]) == 0 and not bool(shown["quad"]), "warm done: his toon his own, the grey hidden (%s)" % [shown])
	check(SLOWTIME.warm(_player) == node, "warm twice: the one node")
	for shot in 2:
		check(SLOWTIME.start(_player) == node, "§8яо.2 shot %d: the warm node on" % (shot + 1))
		check(WorldTime.active() and get_viewport_camera().get_node_or_null(^"SlowtimeGrey") == quad, "shot %d: the world slow, the same grey" % (shot + 1))
		check(int((node.call(&"shown") as Dictionary)["marked"]) > 0 and AudioBuses.slowtime_muffled(), "shot %d: marked, muffled" % (shot + 1))
		WorldTime.tick(10.0)
		await seconds(0.4)
		shown = node.call(&"shown")
		check(is_instance_valid(node) and not bool(shown["on"]) and not bool(shown["quad"]) and int(shown["marked"]) == 0, "after shot %d: dormant (%s)" % [shot + 1, shown])
	check_eq(tree.get_nodes_in_group(SLOWTIME.GROUP).size(), 1, "one node a room")
	return true


## Task 35 (dev1's bot on task-34b, 3d49cfaa, seed 691527: 27 SCRIPT ERRORs at
## the shots - a listed spark freed before them): a particle system listed and
## freed between the warm-up and the shot - the shot whole (its grey on), the
## live one slowed; one added and freed before its deferred listing - nothing;
## the live one back after.
func test_a_particle_freed_between_warm_and_shot() -> bool:
	_room()
	await physics_frames(3)
	var node: Node = SLOWTIME.warm(_player)
	var live := GPUParticles3D.new()
	var gone := CPUParticles3D.new()
	_arena.add_child(live)
	_arena.add_child(gone)
	await frames(SLOWTIME.WARM_FRAMES + 1)
	gone.free()
	SLOWTIME.start(_player)
	var shown: Dictionary = node.call(&"shown")
	check(bool(shown["on"]) and bool(shown["quad"]), "the shot whole, its grey shown - not cut short by the freed one (%s)" % [shown])
	check_near(live.speed_scale, SHARE, "the live one slowed")
	var spark := GPUParticles3D.new()
	_arena.add_child(spark)
	spark.free()
	await frames(2)
	check(bool((node.call(&"shown") as Dictionary)["on"]), "a spark gone before its listing: still on")
	WorldTime.tick(10.0)
	await seconds(0.4)
	check_near(live.speed_scale, 1.0, "the live one back after")
	return true


## Task 35: the watch (ModuleEffects.setup's) warms the room's node at its start
## with the chamber in the drum - before any shot; none without it.
func test_the_watch_warms_the_room() -> bool:
	_knob(&"decree/enabled", 0.0)
	_knob(&"wave/spawn_telegraph", 0.0)
	for held: bool in [false, true]:
		(load("res://main.gd") as GDScript).set(&"pending_seed", 31110)
		_scene = MAIN_SCENE.instantiate()
		add_node(_scene)
		await physics_frames(4)
		var director: RunDirector = _scene.get(&"director")
		var drum: DrumController = _scene.get(&"drum")
		if held:
			var free_chamber := -1
			for chamber in 6:
				if free_chamber < 0 and drum.drum.can_install(chamber, &"slowtime"):
					free_chamber = chamber
			check(free_chamber >= 0, "control: a chamber for it")
			if free_chamber >= 0:
				drum.install(free_chamber, &"slowtime")
		director.run.room = 1
		director.call(&"_start_tier_room")
		await frames(3)
		var arena := tree.get_first_node_in_group(Groups.ARENA)
		var warm: Node = null
		for node in tree.get_nodes_in_group(SLOWTIME.GROUP):
			if node.get_parent() == arena:
				warm = node
		if held:
			check(warm != null, "task 35: the room's node warm at its start, the chamber in the drum")
			check(not WorldTime.active(), "before any shot: the world as ever")
		else:
			check(warm == null, "control: none without the chamber")
		_scene.get_parent().remove_child(_scene)
		_scene.free()
		_scene = null
		await frames(2)
	return true


func get_viewport_camera() -> Camera3D:
	return tree.root.get_viewport().get_camera_3d() if tree != null else null
