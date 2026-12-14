## Rules §8яп.5, task 35.6 (the author: «гранаты, которые бросают крипы, — это
## просто красные круги без анимаций; нужно сделать красиво, как со взрывом
## смертника»): the shooter's fire bottle seen and heard - in flight its rag's
## fire and a smoke trail; as it breaks its sound (Events.bottle_broke, once, where
## it landed), its fuel splashed out and a scorch; over its puddle fire and smoke in
## the danger's red-orange (never «Керогаз»'s white-yellow - the hero's, the control).
## Task 51.6 (the author: «огонь от бомбы дальнобойника крайне кривой и
## нереалистичный»): the puddle's fire is FireLook's (test_fire_look51 holds its
## shape and its life); no fireball rising over a broken bottle.
extends TestCase

const SOURCE := &"test_bottle_look35"

var _broke: Array[Vector3] = []


func cleanup() -> void:
	if Events.bottle_broke.is_connected(_on_broke):
		Events.bottle_broke.disconnect(_on_broke)
	Tuning.remove_modifiers(SOURCE)
	super()


func _on_broke(at: Vector3) -> void:
	_broke.append(at)


func _circle(at: Vector3, radius: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in 16:
		out.append(at + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 16.0) * radius)
	return out


## A tone's hue as the enemy's fire: warm - red to yellow-orange (0-0.16) - and well
## saturated (never «Керогаз»'s white-yellow).
func _danger(color: Color) -> bool:
	return (color.h <= 0.16 or color.h >= 0.97) and color.s >= 0.5


## A material's kind: what makes its shader (a StandardMaterial3D's modes and
## flags; a ShaderMaterial's shader).
func _kind(material: Material) -> String:
	if material is ShaderMaterial:
		return "shader %d" % (material as ShaderMaterial).shader.get_instance_id()
	var base := material as BaseMaterial3D
	if base == null:
		return material.get_class()
	return var_to_str([base.get_class(), base.transparency, base.shading_mode, base.blend_mode, base.cull_mode, base.depth_draw_mode, base.billboard_mode, base.billboard_keep_scale, base.vertex_color_use_as_albedo, base.albedo_texture != null, base.proximity_fade_enabled, base.disable_receive_shadows, base.emission_enabled, base.no_depth_test, base.texture_filter])


## Task 35.6 in a window (engineering §7; the bench of 10 Dec: each throw 18 ms of
## CPU, a landing 22-62 ms): a StandardMaterial3D's shader goes with the last
## material of its kind, and a bottle's trail and puddle went with it. The
## shooter's warm-up build (the room's, under the floor) makes its look once and
## keeps one material of each kind for the whole game: a bottle's trail, landing
## and puddle made after it draw only kinds kept; the kept outlive the warm-up.
func test_its_materials_kept_from_the_warmup() -> bool:
	var look := FireBottle.BOTTLE_LOOK
	look.kept().clear()
	var arena := Arena.new()
	arena.layout = RoomTemplates.make(&"pillars")
	add_node(arena)
	await physics_frames(2)
	# As EnemyWarmup builds it: marked, stopped, put under the floor after its _ready.
	var shooter := (load("res://enemies/shooter.tscn") as PackedScene).instantiate() as Node3D
	shooter.set_meta(EnemyWarmup.WARMUP_META, true)
	shooter.process_mode = Node.PROCESS_MODE_DISABLED
	arena.add_child(shooter)
	shooter.global_position = Vector3(0.0, -EnemyWarmup.DEPTH, 0.0)
	await physics_frames(2)
	var kept := look.kept().duplicate()
	check(kept.size() >= 4, "the shooter's warm-up build keeps its bottle's materials: %d" % kept.size())
	var parts := shooter.find_child("BottleLookWarmup", true, false) as Node3D
	check(parts != null, "control: its look made at the warm-up")
	if parts != null:
		var highest := -INF
		var which := ""
		for node in parts.find_children("*", "VisualInstance3D", true, false):
			if (node as Node3D).is_visible_in_tree() and (node as Node3D).global_position.y > highest:
				highest = (node as Node3D).global_position.y
				which = String(parts.get_path_to(node))
		check(highest < -1.0, "under the floor, out of sight: its highest %s at %.2f m" % [which, highest])
		for node in parts.find_children("*", "Light3D", true, false):
			check(not (node as Light3D).visible, "its light off: %s" % node.name)
	shooter.free()
	await physics_frames(2)
	check_eq(look.kept().size(), kept.size(), "the kept outlive the warm-up")
	# Once a game: a second warm-up keeps no more.
	var again := (load("res://enemies/shooter.tscn") as PackedScene).instantiate() as Node3D
	again.set_meta(EnemyWarmup.WARMUP_META, true)
	again.process_mode = Node.PROCESS_MODE_DISABLED
	arena.add_child(again)
	again.global_position = Vector3(0.0, -EnemyWarmup.DEPTH, 0.0)
	await physics_frames(2)
	check(again.find_child("BottleLookWarmup", true, false) == null and look.kept().size() == kept.size(), "once a game")
	again.free()
	# A real bottle's look after it: every material a kind kept.
	var kinds := {}
	for material: Material in kept:
		kinds[_kind(material)] = true
	var holder := Node3D.new()
	arena.add_child(holder)
	var at := Vector3(3.0, 0.0, 2.0)
	var glass := Node3D.new()
	holder.add_child(glass)
	look.trail(glass)
	look.landing(holder, at, 1.2, 1.0)
	BottleBurst.at_point(at, holder)
	holder.add_child(look.FIRE_LOOK.new().setup(at, _circle(at, 1.2), 1.2, 0.03))
	var seen := 0
	for node in holder.find_children("*", "", true, false):
		for material in look.materials_of(node):
			seen += 1
			check(kinds.has(_kind(material)), "%s draws a kind kept: %s" % [node.name, _kind(material)])
	check(seen >= 6, "control: a bottle's look draws its materials: %d" % seen)
	return true


func test_in_flight_as_it_breaks_and_over_its_puddle() -> bool:
	var arena := Arena.new()
	arena.layout = RoomTemplates.make(&"pillars")
	add_node(arena)
	await physics_frames(2)
	Events.bottle_broke.connect(_on_broke)
	var to := Vector3(2.0, 0.0, 1.0)
	var radius := 1.5
	var bottle := FireBottle.new().setup(null, Vector3(-4.0, 1.2, 0.0), to, _circle(to, radius), radius, 1.0, Rect2(-20.0, -20.0, 40.0, 40.0), FirePuddle.room_of(arena.get_node(^"Geometry")))
	arena.add_child(bottle)
	await seconds(0.4)
	var glass := bottle.get_node_or_null(^"Glass")
	check(glass != null, "control: its glass in flight")
	if glass != null:
		for name: String in ["RagFire", "Trail"]:
			var particles := glass.get_node_or_null(NodePath(name)) as CPUParticles3D
			check(particles != null and particles.emitting, "§8яп.5 in flight: its %s" % name)
	check(_broke.is_empty(), "control: not broken yet")
	await seconds(0.8)
	check_eq(_broke.size(), 1, "§8яп.5 broken: its sound, once")
	if _broke.size() == 1:
		check(Vector2(_broke[0].x - to.x, _broke[0].z - to.z).length() < 0.05, "where it landed")
	for name: String in ["FxBottleSplash", "FxBottleScorch", "FxBottleSparks"]:
		check(arena.find_child(name, true, false) != null, "§8яп.5 as it breaks: %s" % name)
	check(arena.find_child("FxFireball", true, false) == null, "task 51.6: no ball of fire rising over a bottle")
	var puddle := arena.find_child("FirePuddle", true, false) as FirePuddle
	check(puddle != null, "control: its puddle")
	if puddle != null:
		var fire := puddle.look()
		check(fire != null, "§8яп.5 fire over its puddle (FireLook)")
		if fire != null:
			check(not (fire.call(&"tongue_feet") as PackedVector3Array).is_empty(), "its tongues standing over it")
			var smoke := fire.get_node_or_null(^"Smoke") as CPUParticles3D
			check(smoke != null and smoke.emitting, "and its smoke")
			# §7а (the lead on its frames): a lying zone in its material - burning
			# fuel; no red fill.
			var fill := fire.get_node_or_null(^"Fuel") as MeshInstance3D
			var fuel := fill.material_override as ShaderMaterial if fill != null else null
			check(fuel != null and fuel.shader == FirePuddle.FIRE_LOOK.FUEL, "§7а its fill burning fuel (its own shader), no red fill")
			check(fuel != null and fuel.shader != ChamberFx.FLAME_POOL, "not «Керогаз»'s pool (the hero's)")
			if fuel != null:
				var body: Color = fuel.get_shader_parameter(&"fire_color")
				check(body.h >= 0.05 and body.h <= 0.12 and body.s >= 0.6, "§7а the fuel orange, not the danger's red: %s" % body)
				var core: Color = fuel.get_shader_parameter(&"core_color")
				check(_danger(core) and core.v >= 0.95, "its heart a hot yellow-orange: %s" % core)
			var light := fire.get_node_or_null(^"FuelLight") as OmniLight3D
			check(light != null and light.light_energy > 1.0 and _danger(light.light_color), "the fuel's warm light on the floor")
	# The control: «Керогаз»'s flames (the hero's) white-yellow as they were.
	var hero_fire := ChamberFx.flames(arena, Vector3.ZERO, 1.5, 1.0).get_node(^"Flames") as CPUParticles3D
	check(not _danger(hero_fire.color_ramp.get_color(0)), "control: «Керогаз»'s fire not the danger's: %s" % hero_fire.color_ramp.get_color(0))
	return true


func test_its_sound() -> bool:
	check(SfxPlayer.SOUNDS.has(&"bottle_break"), "§8яп.5 its sound in the table")
	check(ResourceLoader.exists("res://audio/sfx/enemies/bottle_break_01.wav"), "its file")
	return true
