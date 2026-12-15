## Rules §8ял.3 (the author after task 30: «что делает длинный высокий крип,
## вообще непонятно»; his answer «метка + сам бьёт»): the inspector's stamp flies
## at the hero - a seal seen in the air, 0.3 s, a cover on its way stops it;
## over his head the red seal «БРАК» with its ring of the seconds left, above
## the chamber's mark; the enemies within 8 m of him pulse red while it lasts
## (not a healer); the run's first mark - a hint of one line (HINT_INSPECTOR),
## once a run, gone by the next mark; a mark every 4 s, stamp to stamp; it keeps
## 5-6 m and swings its stamp close up - a red arc of 90°, 2.2 m, 0.6 s, then 15
## and a push, 2 s to the next; none at 2.6 m.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const INSPECTOR_SCENE := preload("res://enemies/inspector.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const SUPPORT_SCENE := preload("res://enemies/support.tscn")
const SOURCE := &"test_inspector31"
const TICK := 1.0 / 60.0

var _arena: Arena
var _player: Player


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	Settings.set_hints(true)
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


func _begin() -> void:
	_knob(&"player/hurt_invuln", 0.0)
	_knob(&"player/max_hp", 1000.0)
	var layout := RoomLayout.new()
	layout.id = &"inspector_room"
	layout.size = Vector2(30.0, 30.0)
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)


func _inspector(at: Vector3) -> Inspector:
	var inspector := INSPECTOR_SCENE.instantiate() as Inspector
	inspector.setup(_player, _arena.nav)
	inspector.position = at
	add_node(inspector)
	return inspector


## An enemy standing (no target) at `at`.
func _standing(scene: PackedScene, at: Vector3) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(null, _arena.nav)
	enemy.position = at
	add_node(enemy)
	return enemy


func _until(condition: Callable, limit: float) -> bool:
	var waited := 0.0
	while not condition.call() and waited < limit:
		await physics_frames(1)
		waited += TICK
	return condition.call()


func test_the_numbers() -> bool:
	var numbers := {
		&"inspector/period": 4.0, &"inspector/keep_min": 5.0, &"inspector/keep_max": 6.0, &"inspector/seal_flight": 0.3,
		&"inspector/blow_warn": 0.6, &"inspector/blow_arc": 90.0, &"inspector/blow_reach": 2.2,
		&"inspector/blow_damage": 15.0, &"inspector/blow_rest": 2.0,
	}
	for key: StringName in numbers:
		check_near(Inspector.TUNING_OWN[key], float(numbers[key]), "§8ял.3 %s" % key)
	return true


## The seal leaves its hand at the windup's end and lands on him 0.3 s later.
func test_its_seal_flies_0_3_s_then_the_mark() -> bool:
	_begin()
	var inspector := _inspector(Vector3(0.0, 0.0, 5.5))
	check(await _until(func() -> bool: return inspector.is_seal_flying(), 5.0), "§8ял.3 its seal in the air")
	var from := inspector.seal_position()
	var seal := inspector.get_node(^"Seal") as MeshInstance3D
	check(seal.visible, "§8ял.3 seen")
	var colour := ((seal.mesh as CylinderMesh).material as StandardMaterial3D).albedo_color
	check(colour.is_equal_approx(Palette.DANGER), "the seal the danger's red: %s" % colour)
	var flown := 0.0
	var nearest := INF
	while inspector.is_seal_flying() and flown < 1.0:
		await physics_frames(1)
		flown += TICK
		if inspector.is_seal_flying():
			nearest = minf(nearest, Enemy.flat_distance(inspector.seal_position(), _player.global_position))
	check_near(flown, 0.3, "§8ял.3 0.3 s in the air", 2.5 * TICK)
	check(Enemy.flat_distance(from, _player.global_position) > 4.0 and nearest < 1.0, "it flies at him")
	check(Inspector.is_marked(_player) and inspector.stamps == 1, "§8ял.3 the mark as it lands")
	return true


## A cover put up while it flies stops it: no mark.
func test_a_cover_stops_the_seal() -> bool:
	_begin()
	var inspector := _inspector(Vector3(0.0, 0.0, 5.5))
	check(await _until(func() -> bool: return inspector.is_seal_flying(), 5.0), "control: its seal in the air")
	var wall := StaticBody3D.new()
	wall.collision_layer = Layers.WORLD
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(20.0, 4.0, 0.5)
	shape.shape = box
	wall.add_child(shape)
	wall.position = Vector3(0.0, 2.0, 1.5)
	add_node(wall)
	await seconds(0.5)
	check(not Inspector.is_marked(_player), "§8ял.3 a cover on its way saves him")
	check_eq(inspector.seals_stopped, 1, "the seal stopped")
	return true


## Over his head: «БРАК» red above the chamber's mark, its ring the seconds left.
func test_over_his_head_the_seal_and_its_ring() -> bool:
	_begin()
	var mark := Inspector.stamp(_player)
	await frames(2)
	var word := mark.get_node(NodePath(Inspector.Mark.WORD_NAME)) as Label3D
	var ring := mark.get_node(NodePath(Inspector.Mark.RING_NAME)) as MeshInstance3D
	check_eq(word.text, Strings.of(&"STAMP_DEFECT"), "§8ял.3 «БРАК»")
	check(word.modulate.is_equal_approx(Palette.DANGER), "§8ял.3 red")
	check(word.position.y >= ChamberMark.HEIGHT + ChamberMark.ICON_HEIGHT and ring.position.y >= ChamberMark.HEIGHT + ChamberMark.ICON_HEIGHT, "above the chamber's mark")
	check(word.billboard == BaseMaterial3D.BILLBOARD_ENABLED and word.no_depth_test, "faces the camera, over everything")
	var whole := _ring_vertices(ring)
	await seconds(2.5)
	check_near(mark.share_left(), 0.5, "§8ял.3 its ring the seconds left: half at 2.5 s", 0.03)
	var half := _ring_vertices(ring)
	check(whole > 0 and half > 0 and half < whole * 0.7, "the ring half gone: %d of %d" % [half, whole])
	check(Enemy.flat_distance(mark.global_position, _player.global_position) < 0.01, "it follows him")
	return true


func _ring_vertices(ring: MeshInstance3D) -> int:
	var mesh := ring.mesh
	if mesh == null or mesh.get_surface_count() == 0:
		return 0
	return (mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()


## While it lasts the enemies within 8 m of him pulse red; one farther, a
## healer, none - and none once it is gone.
func test_the_harder_hitters_pulse() -> bool:
	_begin()
	var near := _standing(CREEP_SCENE, Vector3(5.0, 0.0, 0.0))
	var far := _standing(CREEP_SCENE, Vector3(-10.0, 0.0, 0.0))
	var healer := _standing(SUPPORT_SCENE, Vector3(0.0, 0.0, 4.0))
	await physics_frames(3)
	check(not Inspector.boosted(near), "control: no mark, no pulse")
	var mark := Inspector.stamp(_player)
	await physics_frames(2)
	check(Inspector.boosted(near), "§8ял.3 5 m off: it pulses")
	check(not Inspector.boosted(far), "10 m off: not")
	check(not Inspector.boosted(healer), "a healer hits nobody: not")
	var look := near.visual.get_node_or_null(^"Look") as CharacterVisual if near.visual != null else null
	if look != null and look.has_model():
		await frames(2)
		check(look.call(&"_wanted_overlay") == Inspector.boost_glow(), "§8ял.3 its red pulse on the model")
	var glow := Inspector.boost_glow()
	check_near(float(glow.get_shader_parameter(&"period")), Inspector.BOOST_PERIOD, "faster than the aura's rim")
	mark.take_off()
	await physics_frames(2)
	check(not Inspector.boosted(near), "gone with the mark")
	return true


## A mark every 4 s stamp to stamp (the windup inside), from 5-6 m.
func test_a_mark_every_4_s_from_5_to_6_m() -> bool:
	_begin()
	_standing(CREEP_SCENE, Vector3(-13.0, 0.0, -13.0))
	var inspector := _inspector(Vector3(0.0, 0.0, 7.0))
	var landed: Array[float] = []
	var seen := 0
	var clock := 0.0
	var low := INF
	var high := 0.0
	while clock < 12.5:
		await physics_frames(1)
		clock += TICK
		if inspector.stamps > seen:
			seen = inspector.stamps
			landed.append(clock)
		if clock > 3.0:
			var away := Enemy.flat_distance(inspector.global_position, _player.global_position)
			low = minf(low, away)
			high = maxf(high, away)
	check(landed.size() >= 2, "control: its marks: %d" % landed.size())
	for n in range(1, landed.size()):
		check_near(landed[n] - landed[n - 1], 4.0, "§8ял.3 mark to mark 4 s (%d)" % n, 2.5 * TICK)
	check(low >= 4.7 and high <= 6.4, "§8ял.3 it keeps 5-6 m: %.2f-%.2f" % [low, high])
	return true


## Its blow close up: the arc 0.6 s, 90°, 2.2 m; 15 and a push; 2 s to the next.
func test_its_stamp_blow_close_up() -> bool:
	_knob(&"inspector/first", 1000.0)
	_begin()
	var inspector := _inspector(Vector3(0.0, 0.0, -1.6))
	check(await _until(func() -> bool: return inspector.is_winding_up(), 1.0), "§8ял.3 the hero 1.6 m off: its blow")
	var zone := inspector.blow_zone()
	var reach := 0.0
	var widest := 0.0
	var at := Vector2(inspector.global_position.x, inspector.global_position.z)
	var aim := Vector2(inspector.facing.x, inspector.facing.z)
	for point in zone:
		reach = maxf(reach, at.distance_to(point))
		if at.distance_to(point) > 1.0:
			widest = maxf(widest, rad_to_deg(absf(aim.angle_to(point - at))))
	check_near(reach, 2.2, "§8ял.3 2.2 m", 0.05)
	check_near(widest * 2.0, 90.0, "§8ял.3 an arc of 90°", 3.0)
	check(inspector.telegraph.visible, "§8ял.3 the red arc on the floor")
	var hp := _player.health.hp
	var waited := 0.0
	while inspector.is_winding_up() and waited < 1.0:
		await physics_frames(1)
		waited += TICK
	check_near(waited + TICK, 0.6, "§8ял.3 0.6 s", 2.5 * TICK)
	await physics_frames(1)
	check_near(hp - _player.health.hp, 15.0, "§8ял.3 15", 0.01)
	await physics_frames(20)
	var pushed := Enemy.flat_distance(_player.global_position, inspector.global_position)
	check(pushed > 1.6 + 0.5, "§8ял.3 a push: %.2f m off now" % pushed)
	_player.teleport(Vector3(0.0, 0.0, 0.0))
	var since := 21.0 * TICK
	while not inspector.is_winding_up() and since < 4.0:
		await physics_frames(1)
		since += TICK
	check_near(since, 2.0, "§8ял.3 its next arc 2 s after the blow (2.6 s blow to blow)", 3.0 * TICK)
	return true


func test_none_at_2_6_m() -> bool:
	_knob(&"inspector/first", 1000.0)
	_begin()
	var inspector := _inspector(Vector3(0.0, 0.0, -2.6))
	var swung := false
	for i in 120:
		await physics_frames(1)
		swung = swung or inspector.is_winding_up()
	check(not swung and inspector.blows == 0, "§8ял.3 2.6 m off: no blow")
	return true


## The run's first mark: the hint (one line), gone as the next mark lands; not again this run.
func test_the_first_mark_s_hint_once() -> bool:
	_begin()
	Settings.set_hints(true)
	var hints := add_node(FirstHints.new().setup(null, null)) as FirstHints
	await frames(2)
	Inspector.stamp(_player)
	check(await _until(func() -> bool: return hints.current == FirstHints.INSPECTOR, 1.0), "§8ял.3 the first mark: the hint")
	check_eq(hints.text.text, Settings.hint(Strings.of(&"HINT_INSPECTOR"), false), "its line")
	check(not MetaStore.hint_seen(FirstHints.INSPECTOR), "once a run, not a save")
	await seconds(1.0)
	Inspector.stamp(_player)
	await frames(3)
	check(hints.current != FirstHints.INSPECTOR, "§8ял.3 gone as the next mark lands")
	check(not hints.notice(FirstHints.INSPECTOR), "not again this run")
	return true


## The hero's room gone (a test's cleanup, the run's end): his mark goes with
## him - never left alive out of his tree (a suspect of the full check's leak at exit, 9 Dec).
func test_the_mark_goes_with_the_hero() -> bool:
	_begin()
	var mark := Inspector.stamp(_player)
	await frames(1)
	var ring := mark.get_node(NodePath(Inspector.Mark.RING_NAME))
	check(ring != null, "control: its ring")
	_player.get_parent().remove_child(_player)
	check(not is_instance_valid(mark) or mark.is_queued_for_deletion(), "the hero gone: his mark going")
	await frames(2)
	check(not is_instance_valid(mark), "and gone the next frame")
	_player.free()
	return true
