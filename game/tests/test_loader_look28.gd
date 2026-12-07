## Task 28, §5: the loader on its own model (LoaderLook): the model 2.1 m (its
## scene 1.75 m times the brute's growth 1.2), its body a capsule of radius
## 0.625 (0.75 grown: §3); its clips borrowed onto its skeleton - two_cycle_sprint
## its run (dev1's frames, x1.27 at 6 m/s); its forks held in its body's axes as
## it runs (ForkHold: the hands turn, the forks stay level); a red beacon on its
## battery (the lead); no primitives on its model. Task 28's ram blow: its body
## and its forks' box ahead - the hero just before its forks' tips struck, the
## hero as near behind it not (the brute's charge struck all round); the strip
## as wide as the forks.
extends TestCase

const SOURCE := &"test_loader_look28"
const PLAYER_SCENE := preload("res://player/player.tscn")
const LOADER_SCENE := preload("res://enemies/loader.tscn")

var _arena: Arena
var _player: Player


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


func _begin(hero: Vector3) -> void:
	Tuning.add_modifier(SOURCE, &"player/max_hp", Tuning.Op.SET, 1000.0)
	Tuning.add_modifier(SOURCE, &"player/hurt_invuln", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"drum/preset", Tuning.Op.SET, 1.0)
	var layout := RoomLayout.new()
	layout.id = &"loader_look_room"
	layout.size = Vector2(26.0, 36.0)
	layout.player_spawn = Vector2(hero.x, hero.z)
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = hero
	add_node(_player)


func _loader(at: Vector3) -> Loader:
	var loader := LOADER_SCENE.instantiate() as Loader
	loader.setup(_player, _arena.nav)
	loader.position = at
	add_node(loader)
	return loader


func _look(loader: Loader) -> LoaderLook:
	return loader.get_node_or_null(^"Visual/Look") as LoaderLook


func test_its_model_size_clips_forks_and_beacon() -> bool:
	# (Far apart: it runs, not aims a ram from loader/ram_max 11 m.)
	_begin(Vector3(0.0, 0.0, 16.0))
	var loader := _loader(Vector3(0.0, 0.0, -16.0))
	await frames(2)
	check(absf(loader.body_radius - 0.75) < 0.01, "§3 its body's radius 0.75 grown: %.3f" % loader.body_radius)
	var look := _look(loader)
	check(look != null, "control: LoaderLook")
	if look == null:
		return true
	if not look.has_model():
		check(not ResourceLoader.exists(ArtModel.character_path(&"loader")), "the model's file is there: it loads")
		check(loader.visual.get_node_or_null(^"Fork") != null, "without its model: the primitives")
		return true
	check(absf(look.height * loader.body_size - 2.1) < 0.01, "§3 its height 2.1 m grown")
	for clip_name: String in [LoaderLook.RUN_CLIP, LoaderLook.WALL_CLIP, LoaderLook.SKID_CLIP, LoaderLook.DIZZY_CLIP, LoaderLook.POSE_CLIP, LoaderLook.JAB_CLIP]:
		check(look.animation_player.has_animation(look._named(clip_name)), "its clip %s" % clip_name)
	var rate := loader.tune(&"loader/speed") / look.natural_run_speed
	var window := sqrt(1.8 / 2.1)
	# (planted_pace within 5 % of dev1's frames, a56d360: the window's edges as loose.)
	check(rate >= 0.8 * window / 1.05 and rate <= 1.4 * window * 1.05, "§8як.14 its run at x%.2f (its height's window)" % rate)
	check(loader.visual.get_node_or_null(^"Fork") == null and loader.visual.get_node_or_null(^"Battery") == null, "no primitives on its model")
	check(look.fork_hold != null and look.fork_hold.forks.size() == 2, "its two forks held (ForkHold)")
	check(look.beacon != null, "a beacon on its battery")
	if look.beacon != null:
		var red := (look.beacon.mesh as CylinderMesh).material as StandardMaterial3D
		check(red != null and red.albedo_color.is_equal_approx(Palette.DANGER), "the beacon red, the enemy's")
	# Running: the forks level in its axes, whatever its hands do. (The modifier's
	# poses are seen by what hangs on the bones, not by get_bone_global_pose.)
	var skeleton := look.skeleton
	var probes: Array[BoneAttachment3D] = []
	for bone in look.fork_hold.forks:
		var probe := BoneAttachment3D.new()
		probe.bone_idx = bone
		skeleton.add_child(probe)
		probes.append(probe)
	await physics_frames(30)
	await frames(2)
	check(look.animation_player.current_animation == look._named(LoaderLook.RUN_CLIP), "control: it runs")
	var front := (look.model.global_basis * Vector3.BACK).normalized()
	for probe in probes:
		var tine := (probe.global_basis * Vector3.BACK).normalized()
		check(rad_to_deg(tine.angle_to(front)) < 8.0, "%s level with its front as it runs: %.1f°" % [skeleton.get_bone_name(probe.bone_idx), rad_to_deg(tine.angle_to(front))])
	return true


func test_the_ram_struck_by_its_forks_not_its_back() -> bool:
	_begin(Vector3(0.0, 0.0, 12.0))
	var loader := _loader(Vector3(0.0, 0.0, 0.0))
	await frames(2)
	loader._charge_direction = Vector3.FORWARD
	var reach := loader.tune(&"loader/fork_reach") * loader.body_size
	check_near(loader._charge_half_width(), loader.tune(&"loader/fork_half_width") * loader.body_size, "the strip as wide as its forks")
	# Just short of its forks' tips, before it.
	_player.global_position = Vector3(0.0, 0.0, -(reach - 0.1))
	await physics_frames(2)
	check(not loader._fork_hurtboxes().is_empty(), "before it, short of its forks' tips: struck")
	# As near behind it: not (its body's margin is small).
	_player.global_position = Vector3(0.0, 0.0, loader.body_radius + 0.6)
	await physics_frames(2)
	check(loader._fork_hurtboxes().is_empty(), "behind it at %.2f m: not struck (the brute's charge struck all round)" % (loader.body_radius + 0.6))
	return true
