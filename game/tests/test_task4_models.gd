## The models of task 4 in the game (assets of d1a9f82): the shooter wears its
## model with its clips; a rivet is a light tracer, no red; the bottle is the
## model bottle_bomb and breaks in an effect; the kitchen's gas is the cylinder;
## the hatch is the model sunk in the floor with the black of the chute.
extends TestCase

const SHOOTER_SCENE := preload("res://enemies/shooter.tscn")
const SHOOTER_MODEL := "res://art/characters/shooter/fixed.glb"


func _art() -> bool:
	return ResourceLoader.exists(SHOOTER_MODEL) and ObstacleLook.scene_of(FireBottle.MODEL) != null


func test_the_shooter_wears_its_model_and_clips() -> bool:
	var shooter := SHOOTER_SCENE.instantiate() as Shooter
	shooter.setup(null, null)
	add_node(shooter)
	await physics_frames(2)
	var look := shooter.get_node_or_null(^"Visual/Look") as ShooterLook
	check(look != null, "the shooter has its look")
	if look == null or not _art():
		check(true, "no art in this clone: the capsule stays")
		return true
	check(look.has_model(), "task 4: the model of variant A is in")
	for clip: String in [ShooterLook.SHOOT, ShooterLook.THROW, ShooterLook.HIT, "Unsteady_Walk", "RunFast", "dying_backwards"]:
		check(look.animation_player.has_animation(clip), "its clip %s" % clip)
	check(not (shooter.get_node(^"Visual/Mesh") as MeshInstance3D).visible, "the grey capsule is hidden")
	return true


func test_a_rivet_is_a_light_tracer() -> bool:
	var hue := Rivet.COLOR_HOT.h
	check(Rivet.COLOR_HOT.s < 0.35 or (hue > 0.06 and hue < 0.2), "task 4: light, no red: %s" % Rivet.COLOR_HOT)
	var exclude: Array[RID] = []
	var rivet := Rivet.new().setup(null, Vector3(0.0, 1.2, 0.0), Vector3.FORWARD, 14.0, 5.0, exclude, null)
	add_node(rivet)
	await physics_frames(10)
	var tracer := rivet.get_node_or_null(^"Tracer") as MeshInstance3D
	check(tracer != null, "a streak behind it")
	if tracer != null:
		check(tracer.scale.y > 0.5 and tracer.scale.y <= Rivet.TRACER_LENGTH + 0.001, "as long as it flew, %.2f at most: %.2f" % [Rivet.TRACER_LENGTH, tracer.scale.y])
	return true


func test_the_bottle_is_its_model_and_breaks_in_an_effect() -> bool:
	if not _art():
		check(true, "no art in this clone")
		return true
	var holder := Node3D.new()
	add_node(holder)
	var at := Vector3(2.0, 0.0, 0.0)
	var outline := PackedVector3Array()
	for i in 12:
		outline.append(at + Vector3(cos(TAU * i / 12.0), 0.0, sin(TAU * i / 12.0)) * 1.5)
	# Out of a room a bottle lives as long as its thrower: the holder stands for it.
	var bottle := FireBottle.new().setup(holder, Vector3(0.0, 1.4, 0.0), at, outline, 1.5, 0.3, Rect2(), null)
	holder.add_child(bottle)
	await physics_frames(2)
	check(bottle.get_node(^"Glass").find_children("*", "MeshInstance3D", true, false).size() >= 2, "task 4: the model of the bottle, the rag on it")
	await seconds(0.4)
	var bursts := holder.find_children("BottleBurst", "", true, false)
	check_eq(bursts.size(), 1, "task 4: it breaks: shards and a flash of fire")
	await seconds(0.6)
	check(holder.find_children("BottleBurst", "", true, false).is_empty(), "a moment, then nothing")
	return true


func test_the_kitchen_s_gas_is_the_cylinder_and_the_hatch_the_model() -> bool:
	if not _art():
		check(true, "no art in this clone")
		return true
	var kitchen := Arena.new()
	kitchen.layout = RoomTemplates.make(&"kitchen", false)
	add_node(kitchen)
	await physics_frames(1)
	var gas := 0
	for target in EnvTargets.targets(kitchen):
		if target.kind == EnvTarget.KIND_BARREL and kitchen.layout.gas.has(target.point):
			check_eq(target.model_override, EnvTargets.GAS_MODEL, "task 4: the kitchen's gas is the gas cylinder")
			gas += 1
	check_eq(gas, kitchen.layout.gas.size(), "control: every gas of the kitchen")
	kitchen.queue_free()
	await physics_frames(1)
	var room := Arena.new()
	room.layout = RoomTemplates.make(&"courtyard", false)
	add_node(room)
	await physics_frames(1)
	var hatch := room.get_node_or_null(^"Geometry/Hatch0")
	check(hatch != null, "control: the courtyard has a hatch")
	if hatch != null:
		# (Task 27, §6: the model's lid read askew, smaller than its hole - the hatch
		# is Godot's geometry now, test_hatch27.)
		check(hatch.get_node_or_null(^"Frame") != null and hatch.get_node_or_null(^"Lid") != null, "the hatch: its frame and its lid")
		check(hatch.get_node_or_null(^"Edge") == null, "no striped frame")
	return true
