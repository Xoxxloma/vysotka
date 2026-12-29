## The rings on the floor (drum/aim_rings_look.gd): one is drawn once for its size, then only moved and faded with
## what it stands for - a pool of fire, the mark under whom «Гарпун» would take - and as wide as that is.
extends TestCase

const HeroStub := preload("res://tests/stubs/hero_stub.gd")
const LoopDrum := preload("res://tests/stubs/loop_drum.gd")
const AIM_SHAPE := preload("res://drum/aim_shape.gd")
const ARSON := preload("res://drum/effects/arson.gd")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const SOURCE := &"test_aim_rings"
const WIDTH_KEY := &"mod/canister_radius"

var _hero: HeroStub
var _rig: Stage.DrumRig


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


## The hero at the origin, his cursor 4 m ahead, `ids` in the drum.
func _stage(ids: Array[StringName]) -> void:
	_hero = HeroStub.new()
	add_node(_hero)
	_hero.aim_direction = Vector3.FORWARD
	_hero.aim_point = Vector3.FORWARD * 4.0
	var holder := Node.new()
	add_node(holder)
	_rig = Stage.add_drum(holder, _hero)
	LoopDrum.start(_rig.drum, 5, ids)
	Events.drum_changed.emit()


## The rings seen now.
func _rings() -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for node: MeshInstance3D in _rig.effects.get_node(AIM_SHAPE.MARKS_NAME).find_children("*", "MeshInstance3D", true, false):
		if node.is_visible_in_tree():
			out.append(node)
	return out


## The outer radius of the white of `ring` round `centre`, as it stands in the room.
func _white_radius(ring: MeshInstance3D, centre: Vector3) -> float:
	var arrays := ring.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var out := 0.0
	for index in points.size():
		if colors[index].v > 0.5:
			out = maxf(out, Shot.flat(ring.global_transform * points[index]).distance_to(centre))
	return out


## The pools burning now.
func _pools() -> Array[ARSON.FireZone]:
	var out: Array[ARSON.FireZone] = []
	for node: Node in tree.root.find_children("*", "Node3D", true, false):
		if node is ARSON.FireZone and not node.is_queued_for_deletion():
			out.append(node)
	return out


## The drawing of `ring` wiped off: it stays so while nobody draws it again.
func _wipe(ring: MeshInstance3D) -> void:
	(ring.mesh as ImmediateMesh).clear_surfaces()


func _is_wiped(ring: MeshInstance3D) -> bool:
	return ring.mesh.get_surface_count() == 0


func test_each_pool_has_its_rim_as_wide_as_it_burns() -> bool:
	_stage([&"arson"])
	await physics_frames(2)
	_rig.effects.cast(&"arson")
	await seconds(0.8)
	Tuning.add_modifier(SOURCE, WIDTH_KEY, Tuning.Op.MUL, 0.8)
	_hero.aim_direction = Vector3.BACK
	_hero.aim_point = Vector3.BACK * 4.0
	_rig.effects.cast(&"arson")
	await seconds(0.8)
	var pools := _pools()
	var rings := _rings()
	check_eq(pools.size(), 2, "control: two pools")
	check_eq(rings.size(), 2, "a rim each")
	if pools.size() != 2 or rings.size() != 2:
		return true
	check(absf(pools[0].radius - pools[1].radius) > 0.1, "control: not of one width")
	for pool in pools:
		check(rings.any(func(ring: MeshInstance3D) -> bool: return absf(_white_radius(ring, pool.origin) - pool.radius) < 0.02),
			"the pool %.2f m wide has a rim round it as wide" % pool.radius)
	return true


func test_a_pool_s_rim_is_drawn_once_and_fades_with_it() -> bool:
	_stage([&"arson"])
	await physics_frames(2)
	_rig.effects.cast(&"arson")
	await seconds(0.8)
	var pools := _pools()
	var rings := _rings()
	check(pools.size() == 1 and rings.size() == 1, "control: a pool and its rim")
	if pools.size() != 1 or rings.size() != 1:
		return true
	var rim := rings[0]
	check_near(rim.transparency, 0.0, "in full while the pool burns")
	_wipe(rim)
	await physics_frames(5)
	check(_is_wiped(rim), "a pool that lies still: its rim is not drawn again")
	pools[0].age = pools[0].life - ARSON.FADE_SEC * 0.5
	await physics_frames(1)
	var half := rim.transparency
	check(half > 0.3 and half < 0.9, "going out: its rim half gone, %.2f" % half)
	await physics_frames(3)
	check(rim.transparency > half and _is_wiped(rim), "fainter each step, not drawn again")
	await seconds(ARSON.FADE_SEC)
	check(_rings().is_empty(), "the pool out: no rim")
	return true


func test_the_rim_of_a_creeping_pool_goes_with_it() -> bool:
	_stage([&"arson", &"arson_follow"])
	await physics_frames(2)
	_rig.effects.cast(&"arson")
	await seconds(0.8)
	var pools := _pools()
	var rings := _rings()
	check(pools.size() == 1 and rings.size() == 1, "control: a pool and its rim")
	if pools.size() != 1 or rings.size() != 1:
		return true
	var from := pools[0].origin
	await seconds(0.6)
	check(pools[0].origin.distance_to(from) > 0.1, "control: it creeps")
	check_near(_white_radius(rings[0], pools[0].origin), pools[0].radius, "its rim round it where it is now", 0.02)
	_wipe(rings[0])
	await physics_frames(5)
	check(_is_wiped(rings[0]), "moved, not drawn again")
	return true


func test_the_mark_under_the_hook_s_man_goes_with_him() -> bool:
	_stage([&"harpoon"])
	var enemy := CREEP_SCENE.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = Vector3.FORWARD * 4.0
	add_node(enemy)
	await physics_frames(3)
	var rings := _rings()
	check_eq(rings.size(), 1, "control: one mark")
	if rings.size() != 1:
		return true
	_wipe(rings[0])
	enemy.global_position += Vector3.FORWARD
	await physics_frames(3)
	check(Shot.flat(rings[0].global_position).distance_to(Shot.flat(enemy.global_position)) < 0.3, "under him where he is now")
	check(_is_wiped(rings[0]), "moved, not drawn again")
	return true
