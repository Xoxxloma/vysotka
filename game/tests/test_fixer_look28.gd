## Task 28, §5: the fixer on its own model (FixerLook): the model 2.36 m with its
## antennas (1.85 to its head, §3), its body a capsule of radius 0.35; its clips
## borrowed onto its skeleton - sprint_standard its run in its height's window
## (§8як.14: x0.8-1.4 times sqrt(1.8/H), planted_pace), the engineer's
## working_device while it sets its zone; §8як.14's choice: two amber lights on
## its antennas' tips (hue below the allies' ochre 0.10, QA's colours) and a flat
## dish on a mast on Spine2; no primitives on its model.
extends TestCase

const SOURCE := &"test_fixer_look28"
const PLAYER_SCENE := preload("res://player/player.tscn")
const FIXER_SCENE := preload("res://enemies/fixer.tscn")

var _arena: Arena
var _player: Player


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


func _begin() -> void:
	Tuning.add_modifier(SOURCE, &"player/max_hp", Tuning.Op.SET, 1000.0)
	Tuning.add_modifier(SOURCE, &"fixer/first_zone", Tuning.Op.SET, 0.3)
	var layout := RoomLayout.new()
	layout.id = &"fixer_look_room"
	layout.size = Vector2(26.0, 30.0)
	layout.player_spawn = Vector2(0.0, 6.0)
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = Vector3(0.0, 0.0, 6.0)
	add_node(_player)


func _fixer() -> Fixer:
	var fixer := FIXER_SCENE.instantiate() as Fixer
	fixer.setup(_player, _arena.nav)
	fixer.position = Vector3(0.0, 0.0, -1.0)
	add_node(fixer)
	return fixer


func _look(fixer: Fixer) -> FixerLook:
	return fixer.get_node_or_null(^"Visual/Look") as FixerLook


## Whether its model must load: its file in the game (b14288e left it in a
## private copy - the "no model" branch passed with no file at all, the lead's
## catch); only a clone without LFS (a pointer in its place) goes without.
func _model_required() -> bool:
	var path := ArtModel.character_path(&"fixer")
	check(FileAccess.file_exists(path), "its model's file in the game: %s" % path)
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	return not file.get_buffer(24).get_string_from_ascii().begins_with("version https://git-lfs")


func test_its_model_size_clips_lights_and_dish() -> bool:
	_begin()
	var fixer := _fixer()
	await frames(2)
	check(is_equal_approx(fixer.body_radius, 0.35), "§3 its body's radius 0.35: %.2f" % fixer.body_radius)
	var look := _look(fixer)
	check(look != null, "control: FixerLook")
	if look == null:
		return true
	var required := _model_required()
	if not look.has_model():
		check(not required, "its model loads (a real file, not an LFS pointer)")
		check(fixer.visual.get_node_or_null(^"Pack") != null, "without its model: the primitives")
		return true
	check(is_equal_approx(look.height, 2.36), "§3 its height 2.36 m with its antennas")
	for clip_name: String in [FixerLook.RUN_CLIP, FixerLook.SET_CLIP, FixerLook.IDLE_CLIP, FixerLook.HURT_CLIP, FixerLook.DEATH_CLIP]:
		check(look.animation_player.has_animation(look._named(clip_name)), "its clip %s" % clip_name)
	var rate := fixer.tune(&"fixer/speed") / look.natural_run_speed
	var window := sqrt(1.8 / 1.85)
	check(rate >= 0.8 * window / 1.05 and rate <= 1.4 * window * 1.05, "§8як.14 its run at x%.2f (its height's window)" % rate)
	check(fixer.visual.get_node_or_null(^"Pack") == null and fixer.visual.get_node_or_null(^"Antenna") == null, "no primitives on its model")
	check_eq(look.tips.size(), 2, "§8як.14 two lights on its antennas")
	for tip in look.tips:
		var colour := ((tip.mesh as SphereMesh).material as StandardMaterial3D).albedo_color
		check(colour.h > 0.05 and colour.h < 0.10 and colour.s > 0.6, "§8як.14 the tech's amber, below the allies' ochre: h %.3f" % colour.h)
	check(look.dish != null, "§8як.14 the flat dish on its mast")
	if look.dish != null:
		var up := (look.dish.global_basis * Vector3.UP).normalized()
		check(up.dot(Vector3.UP) > 0.95, "the dish flat (read from above)")
		var head := look.skeleton.global_transform * look.skeleton.get_bone_global_pose(look.skeleton.find_bone("mixamorig_Head"))
		check(look.dish.global_position.y > head.origin.y, "the dish over its head")
	return true


func test_it_sets_its_zone_at_its_console() -> bool:
	_begin()
	var fixer := _fixer()
	await frames(2)
	var look := _look(fixer)
	var required := _model_required()
	if look == null or not look.has_model():
		check(not required, "its model loads (a real file, not an LFS pointer)")
		return true
	var waited := 0
	while not fixer.is_setting() and waited < 300:
		await physics_frames(1)
		waited += 1
	check(fixer.is_setting(), "control: it sets its zone")
	await frames(2)
	check_eq(look.current_action(), look._named(FixerLook.SET_CLIP), "setting: its console (working_device)")
	return true
