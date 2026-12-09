## Rules §8яо.2 (task 34.2, «Четвёртое измерение»; docs/tasks/34_plan.md): the
## active chamber's shot slows the world `slowtime/slow` 95 % for `slowtime/sec`
## 3 s - an enemy, a shot, a beam, a hazard, a lift x0.05, a boss its first
## `slowtime/boss_sec` 1.5 s, her escort the 3 s; the hero as ever; the
## kamikaze's wreck falls slower (its speeds, gravity, settle timer), the
## world's particles too; the world grey (a quad over the screen, the hero's
## stencil mark kept in colour), the sound muffled; all as it was after. A
## decree's tick the world's too: «Капремонт»'s crack x0.05 (the lead after
## dev1's bot on task-34, seed 32, room 2.3).
extends TestCase

const SOURCE := &"test_slowtime34"
const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const BOSS_SCENE := preload("res://enemies/boss.tscn")
const CORE_SCENE := preload("res://enemies/house_core.tscn")
const SLOWTIME := preload("res://drum/slowtime.gd")
const BLAST := preload("res://enemies/kamikaze_blast.gd")
const MAIN_SCENE := preload("res://main.tscn")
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


## A room of 24 x 18 (test_boss's), the hero at `hero`, a camera over it.
func _room(hero: Vector3 = Vector3(0.0, 0.0, 6.0)) -> void:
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
	check_near(WorldTime.TUNING[&"slowtime/sec"], 3.0, "§8яо.2 3 s")
	check_near(WorldTime.TUNING[&"slowtime/slow"], 0.95, "95 % slower")
	check_near(WorldTime.TUNING[&"slowtime/boss_sec"], 1.5, "a boss 1.5 s")
	var def := ModuleDb.get_def(&"slowtime")
	check(def != null and def.title == "Четвёртое измерение", "its chamber «Четвёртое измерение»")
	check(ModuleDb.augment_actives().has(&"slowtime"), "an active augment")
	check(MetaPerks.POOL_START.has(&"slowtime"), "§8яо: in the choice from tier 1")
	check(ResourceLoader.exists("res://art/ui/chambers/slowtime.png") and ResourceLoader.exists("res://art/ui/chambers/slowtime_small.png"), "its icon (tools/art/chamber_icons.py, the author's card)")
	return true


## The clock: a world node x0.05, the hero x1, a boss x0.05 her first 1.5 s; a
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
	WorldTime.tick(1.6)
	check_near(WorldTime.of(boss), 1.0, "§8яо.2 a boss after 1.5 s as ever")
	check_near(WorldTime.of(creep), SHARE, "her escort still slow")
	WorldTime.tick(1.5)
	check(not WorldTime.active(), "3 s - over")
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


## A boss (the Trio) slowed her first 1.5 s, an enemy of hers (a creep) the 3 s.
func test_the_boss_1_5_s_her_escort_3_s() -> bool:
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
	await seconds(1.0)
	check_near(WorldTime.of(boss), SHARE, "at 1 s still")
	await seconds(0.7)
	check_near(WorldTime.of(boss), 1.0, "§8яо.2 after 1.5 s the boss as ever")
	check_near(WorldTime.of(creep), SHARE, "her escort still slowed")
	await seconds(1.5)
	check_near(WorldTime.of(creep), 1.0, "after 3 s the escort as ever")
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
	check(SLOWTIME.marking_shader().code.contains("stencil_mode write, compare_always, %d;" % HeroLook.MASK_REF), "his marking toon writes the mark")
	check(AudioBuses.slowtime_muffled(), "§8яо.2 the sound muffled")
	WorldTime.tick(10.0)
	await seconds(0.4)
	check(not is_instance_valid(node), "over: gone")
	check(camera == null or camera.get_node_or_null(^"SlowtimeGrey") == null, "the grey gone")
	check(not AudioBuses.slowtime_muffled(), "the sound back")
	for mesh_node in _player.find_children("*", "MeshInstance3D", true, false):
		var mesh := mesh_node as MeshInstance3D
		for surface in mesh.mesh.get_surface_count() if mesh.mesh != null else 0:
			check(mesh.get_active_material(surface) == null or (mesh.get_active_material(surface) as ShaderMaterial) == null or (mesh.get_active_material(surface) as ShaderMaterial).shader != SLOWTIME.marking_shader(), "his toon back: %s" % mesh.name)
	return true


## The lead after dev1's bot on task-34 (seed 32, room 2.3: a crowd in a fallen
## section): the decrees tick in the director's step, their world's time through
## WorldTime - «Капремонт»'s crack runs out x0.05 in the slow (its enemies walk
## off it x0.05) and falls in the time it had left after. («Уплотнение»'s
## tenants, «Очередь»'s leaving ones: test_world_time_coverage34.)
func test_the_capital_s_crack() -> bool:
	_knob(&"decree/force", float(Decree.ORDER.find(Decree.CAPITAL) + 1))
	for knob: StringName in [&"run/tiers", &"run/start_tier", &"decree/capital_group", &"decree/capital_gap"]:
		_knob(knob, 1.0)
	for knob: StringName in [&"wave/spawn_telegraph", &"decree/capital_start", &"decree/capital_period_spread"]:
		_knob(knob, 0.0)
	_knob(&"decree/capital_first", -1.0)
	_knob(&"decree/capital_period", 2.0)
	_knob(&"decree/capital_warn", 0.6)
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


func get_viewport_camera() -> Camera3D:
	return tree.root.get_viewport().get_camera_3d() if tree != null else null
