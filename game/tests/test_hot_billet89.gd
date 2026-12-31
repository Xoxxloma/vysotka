## «Горячий цех»'s billet (§8яф.18): a chamfered steel bar tumbling end over end in the plane of its way and landing flat
## at the rule's time; white-hot, no red, no orange. When it is thrown and what it deals: test_hot_shop.gd.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")

var _player: Player


func cleanup() -> void:
	super.cleanup()
	for node in tree.get_nodes_in_group(HotBillet.GROUP):
		node.queue_free()


func _stage() -> void:
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)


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
