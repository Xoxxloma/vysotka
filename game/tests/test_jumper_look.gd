## The jumper's model (the author's choice 5, assets/characters/jumper, the lead
## after ab1fd27): the capsule and its springs give way to the model with its
## Meshy clips; it hops on Jump_Run; its leap is Basic_Jump from the take-off to
## the landing, the clip's own rise taken off so the game's arc is its height;
## stuck after the landing, the clip's crouch and rise; its picture keeps none
## of the hero's teal and the glitch's violet.
extends TestCase

const JUMPER_SCENE := preload("res://enemies/jumper.tscn")
const PLAYER_SCENE := preload("res://player/player.tscn")
const MODEL := "res://art/characters/jumper/fixed.glb"


func _jumper(at: Vector3, target: Node3D) -> Jumper:
	var jumper := JUMPER_SCENE.instantiate() as Jumper
	jumper.setup(target, null)
	jumper.position = at
	add_node(jumper)
	return jumper


func _art() -> bool:
	return ResourceLoader.exists(MODEL) and ArtModel.models_on()


func test_it_wears_its_model_and_clips() -> bool:
	var jumper := _jumper(Vector3.ZERO, null)
	await physics_frames(3)
	var look := jumper.get_node_or_null(^"Visual/Look") as JumperLook
	check(look != null, "the jumper has its look")
	if look == null or not _art():
		check(not ResourceLoader.exists(MODEL), "the model is there: the look must take it")
		return true
	check(look.has_model(), "the model is in")
	for clip: String in [JumperLook.IDLE, JumperLook.HOP, JumperLook.JUMP, JumperLook.HIT, "dying_backwards"]:
		check(look.animation_player.has_animation(clip), "its clip %s" % clip)
	check_eq(look.walk_animation, JumperLook.HOP, "it hops about on Jump_Run")
	check_eq(look.run_animation, JumperLook.HOP, "running too")
	for part: NodePath in [^"Visual/Mesh", ^"Visual/SpringLeft", ^"Visual/SpringRight", ^"Visual/Visor"]:
		check(not (jumper.get_node(part) as Node3D).visible, "the capsule's %s hidden" % part)
	return true


func test_its_leap_is_the_jump_at_the_game_s_height_and_it_lands_crouched() -> bool:
	var hero := PLAYER_SCENE.instantiate() as Player
	hero.position = Vector3(0.0, 0.0, 6.0)
	add_node(hero)
	var jumper := _jumper(Vector3.ZERO, hero)
	await physics_frames(3)
	var look := jumper.get_node_or_null(^"Visual/Look") as JumperLook
	if look == null or not look.has_model():
		check(not _art(), "the model is there: the look must take it")
		return true
	jumper.call(&"_enter", Jumper.State.LEAP)
	await physics_frames(2)
	check(jumper.is_leaping(), "control: it leaps")
	check_eq(look.mode, JumperLook.Mode.LEAP, "the look in the leap")
	check_eq(look.current_action(), JumperLook.JUMP, "Basic_Jump plays")
	# Half way up the arc: the hips over the floor by the game's lift, the clip's own rise off.
	var stand: float = look.get(&"_stand_hips")
	var highest := 0.0
	var off := 0.0
	while jumper.is_leaping():
		await physics_frames(1)
		var bone := look.skeleton.find_bone(JumperLook.HIPS)
		var hips: Vector3 = look.skeleton.global_transform * look.skeleton.get_bone_global_pose(bone).origin
		var lift := jumper.visual.position.y - (jumper.get(&"_visual_home") as Vector3).y
		highest = maxf(highest, hips.y - jumper.global_position.y - lift)
		off = minf(off, look.model.position.y)
	check(off < -0.1, "the clip's rise was taken off the model: %.2f m" % off)
	check(highest < stand * look.model_scale + 0.35, "the hips never far over the stance but by the arc: %.2f m (stance %.2f)" % [highest, stand * look.model_scale])
	check(jumper.is_stuck(), "control: landed, stuck")
	await physics_frames(2)
	check_eq(look.mode, JumperLook.Mode.STUCK, "the look stuck")
	check_eq(look.current_action(), JumperLook.JUMP, "the landing's crouch and rise of the clip")
	check(is_zero_approx(look.model.position.y), "on the floor again: %.2f" % look.model.position.y)
	return true


func test_its_picture_has_no_teal_or_violet() -> bool:
	if not _art():
		return true
	var file := ArtModel.load_scene(MODEL)
	add_node(file)
	var checked := 0
	for node in file.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		for surface in mesh.mesh.get_surface_count():
			var material := mesh.get_active_material(surface) as BaseMaterial3D
			if material == null or material.albedo_texture == null:
				continue
			var image := material.albedo_texture.get_image()
			if image.is_compressed():
				image.decompress()
			image.resize(256, 256, Image.INTERPOLATE_NEAREST)
			var bad := 0
			for y in image.get_height():
				for x in image.get_width():
					var color := image.get_pixel(x, y)
					if ((color.h > 0.42 and color.h < 0.56) or (color.h > 0.70 and color.h < 0.88)) and color.s > 0.3 and color.v > 0.25:
						bad += 1
			check(bad == 0, "no teal or violet: %d pixels" % bad)
			checked += 1
	check(checked > 0, "control: its picture checked")
	return true
