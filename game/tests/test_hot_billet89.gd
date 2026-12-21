## Task 89 (the author on the test build: «заготовки, которые перк бригады, летят без
## анимации, просто какими-то кривыми кирпичами - перепроверить и переделать на
## нормальную заготовку»): «Горячий цех»'s billet (§8яф.18).
## - It is a bar of steel with chamfered edges, longer than thick - no box.
## - The killed phantom's body throws it: it turns to the billet's target and plays a
##   throw (the shooter's, put on the creep's skeleton), the billet in its hand till it
##   lets go, then on its arc; its death after.
## - In flight it tumbles end over end in the plane of its way (its length never leaves
##   that plane), and lies flat along its way when it lands - at the 0.6 s of the rule.
## - Its look stays his: white-hot faces, no red, no orange (test_trophy_look58).
extends TestCase

const SOURCE := &"test_hot_billet89"
const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const LOOK := preload("res://drum/hot_billet_look.gd")

var _player: Player
var _trophies: Trophies
var _preset: float = NAN


func cleanup() -> void:
	super.cleanup()
	Tuning.remove_modifiers(SOURCE)
	if not is_nan(_preset):
		Tuning.set_value(&"drum/preset", _preset)
	Upgrades.clear()
	for group: StringName in [HotBillet.GROUP, CharacterVisual.CORPSES_GROUP]:
		for node in tree.get_nodes_in_group(group):
			node.queue_free()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## The hero at the origin; «Горячий цех» in its slot; in a fight.
func _stage() -> void:
	Tuning.set_value(&"drum/enabled", 1.0)
	if is_nan(_preset):
		_preset = Tuning.f(&"drum/preset", 1.0)
	Tuning.set_value(&"drum/preset", 7.0)
	DrumController.numbers_of = -99
	_knob(&"run/rewards", 1.0)
	_knob(&"run/structure", 1.0)
	_knob(&"psychosis/bonus_max", 0.0)
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_player.set_aim_override(Vector3(0.0, 0.0, -1.0))
	var holder := Node.new()
	add_node(holder)
	var rig := Stage.add_drum(holder, _player)
	_trophies = rig.trophies
	var rng := RandomNumberGenerator.new()
	rng.seed = 89
	rig.drum.setup(rng)
	rig.drum.combat_active = true
	check(rig.drum.take_trophy(&"hot_shop") >= 0, "control: «Горячий цех» in its slot")


func _enemy(at: Vector3, hp: float, scene: PackedScene) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = at
	add_node(enemy)
	enemy.health.max_hp = hp
	enemy.health.reset()
	enemy.set_physics_process(false)
	return enemy


func _billet() -> HotBillet:
	for node in tree.get_nodes_in_group(HotBillet.GROUP):
		if node is HotBillet and not node.is_queued_for_deletion():
			return node as HotBillet
	return null


func test_the_billet_is_a_chamfered_bar_of_steel() -> bool:
	_stage()
	var billet := HotBillet.new().setup(_player, Vector3(2.0, 0.0, 0.0), Vector3(6.0, 0.0, 0.0), 0.6, 2.0, 70.0, 8.0)
	add_node(billet)
	var bar := billet.find_child("Bar", true, false) as MeshInstance3D
	check(bar != null and bar.mesh != null, "control: its bar")
	if bar == null or bar.mesh == null:
		return true
	check(not (bar.mesh is BoxMesh), "task 89: no box")
	var box := bar.mesh.get_aabb()
	check(box.size.x > 2.5 * box.size.y and absf(box.size.y - box.size.z) < 0.01, "a bar: long, its section square - %s" % box.size)
	check(box.size.x > 0.5 and box.size.x < 1.0, "a billet a hand throws: %.2f m long" % box.size.x)
	# Its edges and ends cut: faces at 45° to its sides and to its ends.
	var arrays := bar.mesh.surface_get_arrays(0)
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var edge := 0
	var end_edge := 0
	for normal in normals:
		if absf(normal.x) < 0.01 and absf(absf(normal.y) - absf(normal.z)) < 0.05:
			edge += 1
		elif absf(normal.x) > 0.3 and absf(normal.x) < 0.95:
			end_edge += 1
	check(edge > 0, "its long edges chamfered")
	check(end_edge > 0, "its ends chamfered")
	var glow := bar.material_override as StandardMaterial3D
	check(glow != null and glow.emission_texture != null, "its faces glow brighter than its chamfers (its shape reads in its glow)")
	if glow != null:
		check(glow.albedo_color == HotBillet.HOT and glow.emission_energy_multiplier > 1.5, "white-hot and glowing (§8яф.18, task 58)")
		var ramp := glow.emission_texture as GradientTexture1D
		if ramp != null:
			for at: float in [0.0, 0.25, 0.5, 0.75, 1.0]:
				var color := ramp.gradient.sample(at)
				check(color.s < 0.3, "the glow's ramp pale at %.2f, no red nor orange: %s" % [at, color])
	return true


func test_it_tumbles_in_the_plane_of_its_way_and_lies_flat_along_it() -> bool:
	_stage()
	var from := Vector3(1.0, 0.0, 1.0)
	var at := Vector3(5.0, 0.0, -2.0)
	var way := (at - from).normalized()
	var side := Vector3.UP.cross(way).normalized()
	var billet := HotBillet.new().setup(_player, from, at, 0.6, 2.0, 70.0, 8.0)
	add_node(billet)
	var bar := billet.find_child("Bar", true, false) as Node3D
	var worst := 0.0
	var turned := 0.0
	var last := Vector3.ZERO
	var frames := 0
	while not billet.is_landed() and frames < 120:
		await physics_frames(1)
		frames += 1
		var length := bar.global_basis.x.normalized()
		worst = maxf(worst, absf(length.dot(side)))
		if last != Vector3.ZERO:
			turned += last.angle_to(length)
		last = length
	check(billet.is_landed(), "control: landed")
	check(worst < 0.01, "task 89: end over end in the plane of its way - its length off it by %.3f at most" % worst)
	check(turned > PI, "it turns in flight (%.1f rad)" % turned)
	var length := bar.global_basis.x.normalized()
	check(absf(absf(length.dot(way)) - 1.0) < 0.01, "lying along its way: %s, the way %s" % [length, way])
	check(bar.global_basis.y.normalized().dot(Vector3.UP) > 0.99 or bar.global_basis.y.normalized().dot(Vector3.UP) < -0.99, "lying flat")
	check(bar.global_position.y < 0.2, "on the floor")
	return true


func test_the_phantom_killed_throws_it_out_of_its_hand() -> bool:
	_stage()
	var phantom := _enemy(Vector3(4.0, 0.0, 0.0), 20.0, Phantom.scene(false))
	var target := _enemy(Vector3(4.0, 0.0, -5.0), 5000.0, CREEP_SCENE)
	await physics_frames(3)
	var look := phantom.visual.get_node_or_null(^"Look") as CharacterVisual
	var model := look.model if look != null and look.has_model() else null
	check(model != null, "control: the phantom's model there")
	var stood := phantom.global_position
	var aim := target.global_position
	phantom.hurtbox.take_hit(PlayerDamage.hit(1000.0, HitInfo.KIND_MELEE, _player, Vector3.RIGHT, 0.0, &""))
	check(phantom.health.is_dead(), "control: the hero killed it")
	var billet := _billet()
	check(billet != null, "control: its billet")
	if billet == null or model == null:
		return true
	await physics_frames(1)
	var corpse := model.get_parent() as Node3D
	check(corpse != null and corpse.is_in_group(CharacterVisual.CORPSES_GROUP), "control: its body a corpse")
	var player := ArtModel.animation_player_of(model)
	check(player != null and String(player.current_animation).ends_with(LOOK.THROW), "task 89: its body throws (%s)" % (player.current_animation if player != null else &"-"))
	var front := model.global_basis.z
	front.y = 0.0
	var want := aim - corpse.global_position
	want.y = 0.0
	check(front.normalized().dot(want.normalized()) > 0.95, "turned to the billet's target")
	# In its hand till it lets go: near the body, over the floor.
	var bar := billet.find_child("Bar", true, false) as Node3D
	var held := bar.global_position
	check(Enemy.flat_distance(held, stood) < 1.2 and held.y > 0.6, "in its hand: %s" % held)
	await seconds(0.7)
	check(billet.is_landed(), "§8яф.18 landed in its 0.6 s, the throw in them")
	check(Enemy.flat_distance(bar.global_position, aim) < 0.05, "at its target")
	if is_instance_valid(player):
		check(not String(player.current_animation).ends_with(LOOK.THROW), "the throw done, its death played on (%s)" % player.current_animation)
	return true
