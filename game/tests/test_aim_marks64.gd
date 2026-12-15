## Task 64.4 (the author on build task-60: «керогаз кидается … не вижу аое и цели куда
## я его бросаю»; rules §8яб.6 with the change of task 64): the marks after the aim.
## «Керогаз» thrown - its landing seen while it flies (the pool's circle, 2 m, and the
## hero's teal point in it), the pool's rim while it burns; thrown by Q (no aim before)
## the same at once; «Гиперболоид» fired by Q leaves its beam's strip a moment; the
## circle before the throw (§8яд) as it was: gone after Q.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const AIM_SHAPE := preload("res://drum/aim_shape.gd")
const SOURCE := &"test_aim_marks64"
## Rules §8яб.4: the pool a circle 4 m across.
const POOL_RADIUS := 2.0
## The echo's time (the task's «короткая отметка»): gone well within a second.
const ECHO_GONE_SEC := 0.8

var _player: Player
var _controller: DrumController
var _effects: ModuleEffects
var _strike: Strike
var _fired: Array[Dictionary] = []


func cleanup() -> void:
	if Events.drum_fired.is_connected(_on_fired):
		Events.drum_fired.disconnect(_on_fired)
	Tuning.remove_modifiers(SOURCE)
	Tuning.set_value(&"drum/preset", 1.0)
	DrumController.numbers_of = -99
	super()


func _on_fired(result: Dictionary) -> void:
	_fired.append(result)


## The loop's drum with `id` in chamber 1 under the hammer, charged; Q draws chamber 1.
func _stage(id: StringName) -> void:
	Tuning.set_value(&"drum/enabled", 1.0)
	Tuning.set_value(&"drum/preset", float(DrumPresets.LOOP))
	DrumController.numbers_of = -99
	Tuning.add_modifier(SOURCE, &"run/rewards", Tuning.Op.SET, 1.0)
	Tuning.add_modifier(SOURCE, &"run/structure", Tuning.Op.SET, 1.0)
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	var holder := Node.new()
	add_node(holder)
	var rig := Stage.add_drum(holder, _player)
	_controller = rig.drum
	_effects = rig.effects
	var rng := RandomNumberGenerator.new()
	rng.seed = 64
	_controller.setup(rng)
	_controller.combat_active = true
	_controller.install(1, id)
	_controller.drum.hammer = 1
	_controller.draw = func(_drum: Drum, _rng: RandomNumberGenerator) -> int: return 1
	_strike = _player.find_child("Strike", true, false) as Strike
	_player.set_aim_override(Vector3.RIGHT)
	_fired.clear()
	Events.drum_fired.connect(_on_fired)


func _marks() -> Array[Dictionary]:
	var node := _effects.get_node_or_null(AIM_SHAPE.MARKS_NAME)
	return node.call(&"marks") if node != null else [] as Array[Dictionary]


## The marks of `kind` drawn now.
func _of(kind: StringName) -> Array[Dictionary]:
	return _marks().filter(func(mark: Dictionary) -> bool: return mark.get("kind", &"") == kind)


func test_the_canisters_landing_seen_while_it_flies_and_its_pool_while_it_burns() -> bool:
	_stage(&"arson")
	await physics_frames(3)
	check(_strike != null and _controller.can_act(), "control: the strike, charged")
	if _strike == null:
		return true
	check(_marks().is_empty(), "nothing thrown: no marks")
	_strike.press()
	await physics_frames(2)
	check(_strike.is_aiming() and _effects.is_marker_shown(), "control: the aim open, its circle")
	var landing := Enemy.flat(_effects.throw_point())
	_strike.press()
	await physics_frames(2)
	check(not _effects.is_marker_shown(), "§8яд the aim's circle closed with the throw")
	check_eq(_fired.size(), 1, "control: «Керогаз» thrown")
	var flying := _of(AIM_SHAPE.RING).filter(func(mark: Dictionary) -> bool: return bool(mark.get("point", false)))
	check_eq(flying.size(), 1, "task 64.4 in the air: its landing marked")
	if not flying.is_empty():
		var mark: Dictionary = flying[0]
		check((mark["at"] as Vector3).distance_to(landing) < 0.05, "at the landing: %s, %s" % [mark["at"], landing])
		check_near(float(mark["radius"]), POOL_RADIUS, "§8яб.4 the pool's circle, 2 m", 0.01)
	await seconds(0.8)
	var pools := _of(AIM_SHAPE.RING).filter(func(mark: Dictionary) -> bool: return bool(mark.get("pool", false)))
	check_eq(pools.size(), 1, "task 64.4 landed: the pool's rim")
	check(_of(AIM_SHAPE.RING).all(func(mark: Dictionary) -> bool: return not bool(mark.get("point", false))), "landed: the target's point gone")
	if not pools.is_empty():
		check((pools[0]["at"] as Vector3).distance_to(landing) < 0.05, "the rim round the pool")
		check_near(float(pools[0]["radius"]), POOL_RADIUS, "the rim the pool's 2 m", 0.01)
	await seconds(4.0)
	check(_marks().is_empty(), "the pool out (4 s): no rim")
	return true


func test_q_throws_at_once_its_landing_marked() -> bool:
	_stage(&"arson")
	await physics_frames(3)
	check(_controller.can_act(), "control: charged")
	check(_controller.dry_click(), "control: Q fires")
	await physics_frames(2)
	check(_fired.size() == 1 and StringName(_fired[0].get("module", &"")) == &"arson", "control: Q drew «Керогаз»: %s" % [_fired])
	check(not _strike.is_aiming() and not _effects.is_marker_shown(), "§8яу.13 Q: no aim, no circle before")
	var flying := _of(AIM_SHAPE.RING).filter(func(mark: Dictionary) -> bool: return bool(mark.get("point", false)))
	check_eq(flying.size(), 1, "task 64.4 Q: its landing marked at once")
	if not flying.is_empty():
		check((flying[0]["at"] as Vector3).distance_to(Enemy.flat(_effects.throw_point())) < 0.05, "at the cursor's landing")
		check_near(float(flying[0]["radius"]), POOL_RADIUS, "the pool's circle", 0.01)
	return true


func test_q_leaves_a_directed_shots_shape_a_moment() -> bool:
	_stage(&"rail")
	await physics_frames(3)
	check(_controller.dry_click(), "control: Q fires")
	await physics_frames(2)
	check(_fired.size() == 1 and StringName(_fired[0].get("module", &"")) == &"rail", "control: Q drew «Гиперболоид»")
	var strips := _of(AIM_SHAPE.STRIP)
	check_eq(strips.size(), 1, "task 64.4 Q: the beam's strip where it went")
	if not strips.is_empty():
		check((strips[0]["aim"] as Vector3).dot(Vector3.RIGHT) > 0.99, "along his aim")
		check(float(strips[0].get("alpha", 0.0)) > 0.5, "at its brightest first")
	await seconds(ECHO_GONE_SEC)
	check(_of(AIM_SHAPE.STRIP).is_empty(), "a moment only: gone in %.1f s" % ECHO_GONE_SEC)
	return true


## The marks' colours: white and its dark stroke; the hero's teal only in the target's point.
func test_the_marks_colours() -> bool:
	_stage(&"arson")
	await physics_frames(3)
	_controller.dry_click()
	await physics_frames(2)
	var node := _effects.get_node_or_null(AIM_SHAPE.MARKS_NAME) as Node3D
	check(node != null, "control: the marks' node")
	if node == null:
		return true
	var teal := 0
	var other: Array[Color] = []
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		if not mesh.is_visible_in_tree() or mesh.mesh == null:
			continue
		for surface in mesh.mesh.get_surface_count():
			for color: Color in mesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_COLOR]:
				var opaque := Color(color, 1.0)
				var teal_off := Vector3(opaque.r - Palette.HERO.r, opaque.g - Palette.HERO.g, opaque.b - Palette.HERO.b)
				if teal_off.length() < 0.01:
					teal += 1
				elif opaque.s >= 0.15 and not other.has(opaque):
					other.append(opaque)
	check(other.is_empty(), "white or its dark stroke, no other colour: %s" % [other])
	check(teal > 0, "the target's point the hero's teal")
	return true
