## Task 30.4, the lead after 0b98992: the loader's forks shot out on its thrust
## (up to ~4 m along the strip) read as loose pieces with nothing to its body - a
## telescopic rod for each fork (LoaderLook.rods: three nested steel tubes) from
## its carriage at home by the hand to the fork, out with ForkHold's reach,
## hidden at home; grey steel (no red, no teal).
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const LOADER_SCENE := preload("res://enemies/loader.tscn")


func pinned() -> Dictionary:
	return {&"player/max_hp": 100000.0}


func test_its_forks_on_rods_in_the_thrust() -> bool:
	var arena := Arena.new()
	add_node(arena)
	arena.build(Arena.default_layout())
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	player.teleport(Vector3(0.0, 0.0, 2.0))
	var loader := LOADER_SCENE.instantiate() as Enemy
	loader.setup(player, arena.nav)
	loader.position = Vector3(0.0, 0.0, -2.5)
	add_node(loader)
	await frames(5)
	var look := loader.find_children("*", "LoaderLook", true, false)[0] as LoaderLook
	if not look.has_model():
		var file := FileAccess.open(ArtModel.character_path(&"loader"), FileAccess.READ)
		check(file == null or file.get_buffer(24).get_string_from_ascii().begins_with("version https://git-lfs"), "its model loads")
		return true
	check(look.fork_hold != null, "control: its forks held")
	check_eq(look.rods.size(), 2, "a rod for each fork")
	if look.rods.size() != 2:
		return true
	await frames(2)
	check(look.rods.all(func(rod: Node3D) -> bool: return not rod.visible), "at home: no rod")
	var seen := false
	for i in 60 * 12:
		player.teleport(Vector3(0.0, 0.0, loader.global_position.z + 4.5))
		await physics_frames(1)
		if look.mode == LoaderLook.Mode.STRUCK and look.fork_hold.reach > 2.0:
			await frames(1)
			seen = true
			break
	check(seen, "control: its thrust, the forks out")
	if not seen:
		return true
	var skeleton := look.skeleton
	var front := (look.fork_hold.model_axes * Vector3.BACK).normalized()
	for k in 2:
		var rod := look.rods[k]
		check(rod.visible, "%s: shown with the forks out" % rod.name)
		# Its fork as drawn (a modifier's pose is the drawn one only while the
		# skeleton updates: read through an attachment, which follows it).
		var at_fork := BoneAttachment3D.new()
		at_fork.bone_idx = look.fork_hold.forks[k]
		skeleton.add_child(at_fork)
		await frames(1)
		var fork_at := at_fork.global_position
		var home := fork_at - skeleton.global_basis * (front * look.fork_hold.reach)
		var tubes := rod.get_children()
		check_eq(tubes.size(), LoaderLook.ROD_RADII.size(), "%s: its nested tubes" % rod.name)
		var last := tubes[tubes.size() - 1] as MeshInstance3D
		var tip := last.global_transform * Vector3(0.0, 0.5, 0.0)
		var root := (tubes[0] as MeshInstance3D).global_transform * Vector3(0.0, -0.5, 0.0)
		check(tip.distance_to(fork_at) < 0.1, "%s: out to its fork (%.2f m off)" % [rod.name, tip.distance_to(fork_at)])
		check(root.distance_to(home) < 0.1, "%s: from its carriage at home (%.2f m off)" % [rod.name, root.distance_to(home)])
		check(fork_at.distance_to(home) > 1.0, "control: the fork %.1f m out" % fork_at.distance_to(home))
		for tube in tubes:
			var colour := (((tube as MeshInstance3D).mesh as CylinderMesh).material as StandardMaterial3D).albedo_color
			check(colour.s < 0.15, "%s: grey steel, no signal colour (s %.2f)" % [tube.name, colour.s])
	# Home again: hidden.
	var hidden := false
	for i in 60 * 4:
		await physics_frames(1)
		if look.fork_hold.reach <= 0.01 and look.rods.all(func(rod: Node3D) -> bool: return not rod.visible):
			hidden = true
			break
	check(hidden, "the forks home: the rods hidden")
	return true
