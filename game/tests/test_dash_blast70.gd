## Task 70.4 (the author: «нужно доработать более красиво взрыв в точке рывка и взрыв
## в точке окончания рывка (перки) визуально это сейчас просто круг»): the dash's two
## blasts get their own looks (art/dash_blast_look.gd) instead of the hero's flat teal
## ring - «Кинетик» a wave of dust and bent air where the dash starts, «Жёсткая
## посадка» a blow into the floor where it ends (a flash, cracks in a star, dust,
## chips). Each is born at its point, as wide as its radius (the levels' radius too),
## no signal colour (art bible §2: no teal, no red), and goes by itself. The drum's
## rig as Stage.add_drum lays it, a floor under the hero, real dashes.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const LOOK := preload("res://art/dash_blast_look.gd")
const COLORS := preload("res://tests/qa/test_qa_colors.gd")
const SOURCE := &"test_dash_blast70"
const FROM := Vector3(3.0, 0.0, -2.0)

var _player: Player
var _rig: Stage.DrumRig


func cleanup() -> void:
	super.cleanup()
	Upgrades.clear()
	Tuning.remove_modifiers(SOURCE)
	Tuning.set_value(&"drum/preset", 1.0)


## A floor, the hero at FROM, the rewards' drum with `ids` in chambers 2, 3 ...
func _stage(ids: Array[StringName] = []) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = Layers.WORLD
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(40.0, 1.0, 40.0)
	shape.shape = box
	body.add_child(shape)
	add_node(body)
	body.global_position = Vector3(0.0, -0.5, 0.0)
	Tuning.set_value(&"drum/enabled", 1.0)
	Tuning.set_value(&"drum/preset", 3.0)
	DrumController.numbers_of = -99
	Tuning.add_modifier(SOURCE, &"run/rewards", Tuning.Op.SET, 1.0)
	Tuning.add_modifier(SOURCE, &"run/structure", Tuning.Op.SET, 1.0)
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_player.global_position = FROM
	var holder := Node.new()
	add_node(holder)
	_rig = Stage.add_drum(holder, _player)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	_rig.drum.setup(rng)
	_rig.drum.combat_active = true
	for i in ids.size():
		_rig.drum.install(i + 1, ids[i])


## The stage gone (not cleanup(): it forgets the failures), its knobs off.
func _unstage() -> void:
	for node in _nodes:
		if is_instance_valid(node):
			node.queue_free()
	_nodes.clear()
	Upgrades.clear()
	Tuning.remove_modifiers(SOURCE)
	await physics_frames(2)


## A dash east, to its end: where it began and ended.
func _dash() -> Array[Vector3]:
	var from := _player.global_position
	check(_player.dash_toward(Vector3.RIGHT), "control: a dash")
	var frames := 0
	while _player.is_dashing() and frames < 60:
		await physics_frames(1)
		frames += 1
	return [from, _player.global_position]


func _look(look_name: String) -> Node3D:
	for child in _rig.effects.get_children():
		if child.name == look_name and not child.is_queued_for_deletion():
			return child as Node3D
	return null


func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Art bible §2: nothing of the hero's teal or the enemies' red in the look (meshes,
## particles, lights).
func _no_signal_colours(look: Node3D, where: String) -> void:
	var seen := 0
	for node in look.find_children("*", "", true, false):
		for colour in _colours(node):
			seen += 1
			var family := COLORS.signal_of(colour)
			check(family != COLORS.TEAL and family != COLORS.RED, "§2 %s: %s's colour %s is no signal (%s)" % [where, node.name, colour, family])
	check(seen > 3, "control: %s has things to look at (%d colours)" % [where, seen])


func _colours(node: Node) -> Array[Color]:
	var colours: Array[Color] = []
	if node is GeometryInstance3D:
		var material := (node as GeometryInstance3D).material_override as StandardMaterial3D
		if material != null:
			colours.append(material.albedo_color)
	if node is CPUParticles3D:
		colours.append((node as CPUParticles3D).color)
		var ramp := (node as CPUParticles3D).color_ramp
		if ramp != null:
			colours.append_array(Array(ramp.colors))
	if node is OmniLight3D:
		colours.append((node as OmniLight3D).light_color)
	return colours


## The hero's teal meshes under the effects (the old flat ring was one).
func _teal_meshes() -> int:
	var count := 0
	for node in _rig.effects.find_children("*", "GeometryInstance3D", true, false):
		for colour in _colours(node):
			if COLORS.signal_of(colour) == COLORS.TEAL:
				count += 1
	return count


## The look's ring at full run: its scale is its radius (a ring of radius 1).
func _rim_reach(look: Node3D) -> float:
	var rim := look.get_node_or_null(^"Rim") as Node3D
	check(rim != null, "control: a ring of dust in it")
	return rim.scale.x if rim != null else 0.0


## The farthest end of the cracks from the look's middle (their boxes' far ends).
func _cracks_reach(look: Node3D) -> float:
	var cracks := look.get_node_or_null(^"Cracks") as Node3D
	check(cracks != null and cracks.get_child_count() > 8, "control: cracks in a star")
	var far := 0.0
	if cracks == null:
		return far
	for piece in cracks.get_children():
		var box := piece as MeshInstance3D
		if box == null:
			continue
		var along := box.transform.basis * Vector3(0.0, 0.0, 0.5)
		for end: Vector3 in [box.position + along, box.position - along]:
			far = maxf(far, Vector2(end.x, end.z).length())
	return far


func test_kinetic_a_wave_born_where_the_dash_starts_as_wide_as_its_radius() -> bool:
	for radius: float in [2.5, 3.5]:
		_stage([&"kinetic"])
		check(_rig.augments.has(&"kinetic"), "control: «Кинетик» in the drum")
		Tuning.add_modifier(SOURCE, &"aug/kinetic/radius", Tuning.Op.SET, radius)
		await physics_frames(2)
		var teal := _teal_meshes()
		var way := await _dash()
		check_eq(_teal_meshes(), teal, "70.4 no flat teal ring any more (radius %.1f)" % radius)
		var look := _look(LOOK.KINETIC_NAME)
		check(look != null, "70.4 «Кинетик»: its wave's look under the hero's effects (radius %.1f)" % radius)
		if look == null:
			return true
		check(_flat_distance(look.global_position, way[0]) < 0.05, "70.4 born where the dash started: %s vs %s" % [look.global_position, way[0]])
		check(_flat_distance(look.global_position, way[1]) > 1.0, "control: not where it ended")
		_no_signal_colours(look, "«Кинетик» (%.1f)" % radius)
		await seconds(0.32)
		check_near(_rim_reach(look), radius, "70.4 its ring of dust runs out to the wave's radius %.1f m" % radius, 0.05)
		await seconds(1.6)
		check(not is_instance_valid(look) or look.is_queued_for_deletion(), "70.4 and goes by itself (radius %.1f)" % radius)
		await _unstage()
	return true


func test_hard_landing_a_blow_born_where_the_dash_ends_as_wide_as_its_radius() -> bool:
	# Level 1: 2.5 m; level 3: 3 m, and its floor cracks (stuns) - longer cracks.
	var reaches: Array[float] = []
	for level: int in [1, 3]:
		_stage()
		Upgrades.apply({Upgrades.HARD_LANDING: level})
		var radius := Tuning.f(&"hard_landing/radius", 0.0)
		check_near(radius, 2.5 if level == 1 else 3.0, "control: the landing's radius at level %d" % level)
		await physics_frames(2)
		var teal := _teal_meshes()
		var way := await _dash()
		await physics_frames(1)
		check_eq(_teal_meshes(), teal, "70.4 no flat teal ring any more (level %d)" % level)
		var look := _look(LOOK.LANDING_NAME)
		check(look != null, "70.4 «Жёсткая посадка»: its blow's look under the hero's effects (level %d)" % level)
		if look == null:
			return true
		check(_flat_distance(look.global_position, way[1]) < 0.05, "70.4 born where the dash ended: %s vs %s" % [look.global_position, way[1]])
		check(_look(LOOK.KINETIC_NAME) == null, "control: no «Кинетик» wave without it")
		_no_signal_colours(look, "«Жёсткая посадка» (level %d)" % level)
		var reach := _cracks_reach(look)
		check(reach <= radius + 0.05 and reach >= radius * 0.5, "70.4 its cracks reach into the blow's radius %.1f m: %.2f" % [radius, reach])
		reaches.append(reach / radius)
		await seconds(0.25)
		check_near(_rim_reach(look), radius, "70.4 its ring of dust runs out to the blow's radius %.1f m" % radius, 0.05)
		await seconds(2.9)
		check(not is_instance_valid(look) or look.is_queued_for_deletion(), "70.4 and goes by itself (level %d)" % level)
		await _unstage()
	check(reaches.size() == 2 and reaches[1] > reaches[0], "70.4 level 3's cracked floor: its cracks longer for its radius %s" % [reaches])
	return true


func test_without_either_a_dash_leaves_no_blast() -> bool:
	_stage([&"chain"])
	await physics_frames(2)
	await _dash()
	await physics_frames(1)
	check(_look(LOOK.KINETIC_NAME) == null and _look(LOOK.LANDING_NAME) == null, "70.4 a dash alone: no blast")
	return true
