# The animation sheet before every playtest (the author's plan 26, A1; the
# critic's criteria). Every clip of every character - the hero, the enemies of
# tiers 1 and 2, the Trio, the Brigade's worker, the three of the shelter - close
# up from four sides (front, back, side, the game's camera angle), 8 frames a
# cycle; numbers by the critic's rules with marks; the walks and runs as real
# tempo frames (0.3, 0.6, 1.0 of the full speed, the hero backwards and calm too)
# on a floor marked in metres.
#
#   godot --path game --fixed-fps 60 --resolution 1600x900 --script <abs>/tools/anim_sheet.gd -- out=<abs dir> [who=hero,creep,...] [frames=0] [gifs=0] [clips=<substring>]
#   [models=<abs json>]: in place of the cast, models with the clips put on them
#   (task 28 §2; the list's form at _model_list; who= picks among its models).
#
# Run it by tools\anim_sheet.ps1 (its own user://, then the sheet by
# tools\anim_sheet.py). With frames=0 only the numbers (it runs headless too).
#
# Out: <out>/<who>/<clip>.jpg (4 rows: the sides; 8 columns: the cycle),
# <out>/<who>/walk_<label>/NNN.jpg (real tempo frames, every 2nd of 60 fps),
# <out>/report.json - per character: its clips' numbers and marks.
#
# The numbers (a clip played in place, as the game plays it, at 60 fps):
# - feet (the walks and runs): the clip's own speed - the planted foot's backward
#   speed; the speed the game moves it at for that clip (natural_*), their ratio
#   (0.85-1.15), the speed_scale the game gives it at its role's speed
#   (0.67-1.5, else «look by eye»); a planted foot sliding over 4 cm a stance;
#   a sole in its stance more than 3 cm off the floor (or in it);
# - hands: the wrist bent past 80 degrees from the forearm or twisted past 90
#   (against the rest pose); a hand turning faster than 720 degrees a second;
# - bones and skin: a bone's length off its rest by over 5 %; a mesh edge (as the
#   engine draws it) longer than its usual length - its median over every frame
#   of the character - by over 30 % (the share in the numbers), marked from +100 %
#   per character and place (the brute's bandages);
# - transitions: a hand or a foot jumping over 10 cm in a frame (a pop, or the
#   loop's seam); a T-pose; a clip that stands still (a frozen pose).
#
# This file names no project class (a --script runner compiles before the
# autoloads exist): the game's scripts are reached by load(), call() and get().
extends SceneTree

## Its user:// only under .logs (engineering §9.4): the runner's check.
const RUNNER := preload("res://tests/test_runner.gd")

const CAST: Array = [
	["hero", "res://player/player.tscn", &"player/speed"],
	["creep", "res://enemies/creep.tscn", &"creep/speed"],
	["brute", "res://enemies/brute.tscn", &"brute/speed"],
	["shooter", "res://enemies/shooter.tscn", &"shooter/speed"],
	["jumper", "res://enemies/jumper.tscn", &"jumper/speed"],
	["kamikaze", "res://enemies/kamikaze.tscn", &"kamikaze/speed"],
	["support", "res://enemies/support.tscn", &"support/speed"],
	["boss", "res://enemies/boss.tscn", &"boss/speed"],
	["brigade_worker", "res://enemies/brigade_worker.tscn", &""],
	["loader", "res://enemies/loader.tscn", &"loader/speed"],
	["fixer", "res://enemies/fixer.tscn", &"fixer/speed"],
	["welder", "res://enemies/welder.tscn", &"welder/speed"],
	["inspector", "res://enemies/inspector.tscn", &"inspector/speed"],
	["fused", "res://enemies/fused.tscn", &""],
	["shock", "res://enemies/shock.tscn", &""],
]
const ANGLES: Array[String] = ["front", "back", "side", "game"]
const TILE := Vector2i(240, 300)
const PER_CYCLE := 8
const FPS := 60.0
## A clip longer than this is sampled over its first MAX_CLIP_SEC.
const MAX_CLIP_SEC := 20.0
const PREFIX := "mixamorig_"
## The game camera's angle (CameraRig: 55 degrees down, fov 38).
const GAME_PITCH_DEG := 55.0
const FOV := 30.0

## The critic's thresholds.
const SLIDE_M := 0.04
const SOLE_M := 0.03
## The critic (after the first sheet): the shelter walk's window (§8яд.6) for every role.
const TEMPO_LO := 0.8
const TEMPO_HI := 1.4
const SCALE_LO := 0.67
const SCALE_HI := 1.5
const WRIST_BEND_DEG := 80.0
## Hands with no fingers inside a shell, by model: their bone bends with no break to
## see (the brute's right in its piston's box: 112-131 degrees by the bone, ~140 px
## of a frame by eye; clamped to 70 its fist came out of the box - the lead after
## 701c019). Their wrist's bend is not measured, the mark says why.
const SHEATHED := {"brute": {"Right": "кисть без пальцев в коробе поршня"}}
const WRIST_TWIST_DEG := 90.0
const HAND_SPIN_DEG_S := 720.0
const BONE_STRETCH := 0.05
const EDGE_STRETCH := 0.30
## The mark itself from +100 %: +30 % shows at every elbow and knee of a linear
## skin (the share over +30 % stays in the numbers).
const EDGE_MARK := 1.0
## A T-pose: the bones off their rest by less than this on the mean.
const T_POSE_DEG := 8.0
## The shelter's: the seated hips off their clip's height; the hips off the pose's +Z.
const SEAT_M := 0.03
## A foot going forward faster than this (m/s, against the hips) swings, low or not.
const SWING_SPEED := 0.3
const FACING_DEG := 30.0
const JUMP_M := 0.10
## A planted foot: within this of its lowest in the clip (§8яд.6, game-developer-3's probe:
## a 4 cm band by the ankle caught the heel-toe roll as a slide).
const PLANTED_M := 0.02
## Edges of the skin sampled per mesh (CPU skinning is slow in GDScript).
const EDGE_SAMPLES := 2500
## The walks' frames: seconds, every n-th physics frame kept (30 fps).
const WALK_SEC := 2.0
const WALK_EVERY := 2
const WALK_FRACTIONS: Array[float] = [0.3, 0.6, 1.0]

var _out := ""
var _who: PackedStringArray = PackedStringArray()
var _frames := true
var _gifs := true
var _clip_filter := ""
## Task 28 §2: a list of models with their Mixamo clips (models=<json>) in place
## of the cast: each model on a bare look, its clips put on its skeleton.
var _models := ""
## The clips of a list's model that are its steps (its "steps" actions): its
## feet measured as a walk's, not ended as a blow (a strafe is no "walk" by name).
var _steps := {}
var _stage: Node3D
var _views: Array[SubViewport] = []
var _cams: Array[Camera3D] = []
var _report := {}
var _walk_view: SubViewport
var _walk_cam: Camera3D
var _side_view: SubViewport
var _side_cam: Camera3D


func _initialize() -> void:
	if RUNNER.refuses_user_dir(self):
		return
	create_timer(5400.0, true, false, true).timeout.connect(quit.bind(3))
	for argument in OS.get_cmdline_user_args():
		var pair := argument.split("=", true, 1)
		if pair.size() < 2:
			continue
		match pair[0]:
			"out":
				_out = pair[1]
			"who":
				_who = pair[1].split(",", false)
			"frames":
				_frames = pair[1] != "0"
			"gifs":
				_gifs = pair[1] != "0"
			"clips":
				_clip_filter = pair[1]
			"models":
				_models = pair[1]
	if _out.is_empty():
		push_error("anim_sheet: out=<dir> is needed")
		quit(2)
		return
	if DisplayServer.get_name() == "headless":
		_frames = false
		_gifs = false
	DirAccess.make_dir_recursive_absolute(_out)
	await process_frame
	var shelter := _who.has("shelter")
	_build_stage(not shelter)
	if shelter:
		await _shelter()
	if not _models.is_empty():
		await _model_list(_models)
		_who = PackedStringArray(["-"])
	for entry: Array in CAST:
		if not _who.is_empty() and not _who.has(entry[0]):
			continue
		await _character(entry[0], entry[1], entry[2])
	var file := FileAccess.open(_out.path_join("report_shelter.json" if shelter else "report.json"), FileAccess.WRITE)
	# The cast's own order kept (the sheet shows a shared clip under its first role).
	file.store_string(JSON.stringify(_report, "\t", false))
	file.close()
	print("ANIM done: %d characters" % _report.size())
	quit(0)


func _wait(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout


func _frame() -> void:
	await process_frame


# --- the stage --------------------------------------------------------------

func _build_stage(with_floor: bool = true) -> void:
	_stage = Node3D.new()
	_stage.name = "AnimStage"
	root.add_child(_stage)
	if not with_floor:
		_build_views()
		return
	var environment := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.18, 0.19, 0.21)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.57, 0.6)
	env.ambient_light_energy = 0.6
	environment.environment = env
	_stage.add_child(environment)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, 30.0, 0.0)
	sun.light_energy = 1.1
	_stage.add_child(sun)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60.0, 60.0)
	floor_mesh.mesh = plane
	floor_mesh.material_override = _grid_material(60.0)
	_stage.add_child(floor_mesh)
	_build_views()


func _build_views() -> void:
	if not _frames and not _gifs:
		return
	for angle in ANGLES:
		var view := SubViewport.new()
		view.size = TILE
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		view.msaa_3d = Viewport.MSAA_4X
		root.add_child(view)
		var camera := Camera3D.new()
		camera.fov = FOV
		view.add_child(camera)
		camera.current = true
		_views.append(view)
		_cams.append(camera)
	_walk_view = SubViewport.new()
	_walk_view.size = Vector2i(480, 360)
	_walk_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_walk_view.msaa_3d = Viewport.MSAA_4X
	root.add_child(_walk_view)
	_walk_cam = Camera3D.new()
	_walk_cam.fov = 38.0
	_walk_view.add_child(_walk_cam)
	_walk_cam.current = true
	_side_view = SubViewport.new()
	_side_view.size = Vector2i(480, 360)
	_side_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_side_view.msaa_3d = Viewport.MSAA_4X
	root.add_child(_side_view)
	_side_cam = Camera3D.new()
	_side_cam.fov = 30.0
	_side_view.add_child(_side_cam)
	_side_cam.current = true


## A floor in metres: a line every metre, a stronger one every five.
func _grid_material(size: float) -> StandardMaterial3D:
	var cell := 64
	var image := Image.create(cell * 5, cell * 5, false, Image.FORMAT_RGB8)
	image.fill(Color(0.42, 0.43, 0.45))
	for i in cell * 5:
		for k in 5:
			for w in 2:
				var at := k * cell + w
				image.set_pixel(at, i, Color(0.25, 0.26, 0.28))
				image.set_pixel(i, at, Color(0.25, 0.26, 0.28))
		for w in 3:
			image.set_pixel(w, i, Color(0.12, 0.12, 0.13))
			image.set_pixel(i, w, Color(0.12, 0.12, 0.13))
	image.generate_mipmaps()
	var material := StandardMaterial3D.new()
	material.albedo_texture = ImageTexture.create_from_image(image)
	material.uv1_scale = Vector3(size / 5.0, size / 5.0, 1.0)
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return material


# --- one character -------------------------------------------------------------

func _character(who: String, path: String, speed_key: StringName) -> void:
	var scene := load(path) as PackedScene
	if scene == null:
		_report[who] = {"error": "no scene %s" % path}
		return
	var host := scene.instantiate() as Node3D
	_stage.add_child(host)
	host.global_position = Vector3.ZERO
	await _wait(0.3)
	await _sheet_host(who, path, speed_key, host)


## Task 28 §2: the models of `path` (a JSON: models [{name, height, clips:
## [[action, folder, file, mirrored?]], holes}], dir "res://art/characters/%s/
## anims/mixamo/%s.fbx"): each on a bare look (CharacterVisual, its model
## res://art/characters/<name>/fixed.glb, its height), its clips put on its
## skeleton (MixamoClip.retarget, HIPS_HEIGHT; mirrored on the other hand) in a
## library "t28" beside its own, then sheeted as a role is. Its holes reported.
func _model_list(path: String) -> void:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if data is not Dictionary:
		push_error("anim_sheet: %s is no list of models" % path)
		return
	var mixamo := load("res://art/mixamo_clip.gd") as GDScript
	var art := load("res://art/art_model.gd") as GDScript
	var dir := str((data as Dictionary).get("dir", "res://art/characters/%s/anims/mixamo/%s.fbx"))
	for entry: Variant in (data as Dictionary).get("models", []):
		var model := entry as Dictionary
		var who := str(model.get("name", ""))
		if not _who.is_empty() and not _who.has(who):
			continue
		var host := CharacterBody3D.new()
		host.name = who
		var look: Node3D = (load("res://art/character_visual.gd") as GDScript).new()
		look.name = "Look"
		look.set(&"model_name", StringName(who))
		look.set(&"height", float(model.get("height", 1.8)))
		host.add_child(look)
		_stage.add_child(host)
		host.global_position = Vector3.ZERO
		await _wait(0.3)
		if not look.call(&"has_model"):
			_report[who] = {"error": "no model res://art/characters/%s/fixed.glb" % who}
			host.queue_free()
			continue
		var skeleton := look.get(&"skeleton") as Skeleton3D
		var player := look.get(&"animation_player") as AnimationPlayer
		var to_model: Transform3D = art.call(&"to_root", skeleton, look.get(&"model"))
		var to_skeleton := player.get_node(player.root_node).get_path_to(skeleton)
		var library := AnimationLibrary.new()
		var missing: Array[String] = []
		# A step or a rest loops; a blow, a fall, a death plays once (no seam).
		var loops: Array = (data as Dictionary).get("loops", [])
		var steps: Array = (data as Dictionary).get("steps", [])
		for spec: Variant in model.get("clips", []):
			var item := spec as Array
			# [action, folder, file, mirrored?, clip?]: a file "*.glb" is a model of
			# the project's (res://art/characters/<folder>/<file>), its clip by name.
			var named := str(item[4]) if item.size() > 4 else ""
			var file := ("res://art/characters/%s/%s" % [item[1], item[2]]) if str(item[2]).ends_with(".glb") else dir % [item[1], item[2]]
			var scene := load(file) as PackedScene if ResourceLoader.exists(file) else null
			if scene != null and not named.is_empty():
				scene = _one_clip(scene, named)
			# A named clip of a model by its model too (the shooter's RunFast, the healer's).
			var label := "%s_%s" % [item[0], str(item[2])] if named.is_empty() else "%s_%s_%s" % [item[0], item[1], named]
			var clip: Animation = mixamo.call(&"retarget", scene, skeleton, to_model, to_skeleton, mixamo.get(&"HIPS_HEIGHT")) if scene != null else null
			if clip == null:
				missing.append(file)
				continue
			if item.size() > 3 and bool(item[3]):
				clip = mixamo.call(&"mirrored", clip, skeleton)
			# A model that moves some bones only (the fused: his arms, neck and head;
			# his hips and spine sit in the cart): the other tracks dropped.
			var only: Array = model.get("tracks_only", [])
			if not only.is_empty():
				for track in range(clip.get_track_count() - 1, -1, -1):
					var bone := String(clip.track_get_path(track).get_concatenated_subnames())
					if not only.any(func(part: Variant) -> bool: return bone.contains(str(part))):
						clip.remove_track(track)
			clip.loop_mode = Animation.LOOP_LINEAR if loops.has(str(item[0])) else Animation.LOOP_NONE
			library.add_animation(StringName(label), clip)
			if steps.has(str(item[0])):
				_steps["t28/" + label] = true
			if str(item[0]) == str(model.get("idle", "")):
				look.set(&"idle_animation", "t28/" + label)
		player.add_animation_library(&"t28", library)
		print("ANIM %s: %d clips of the list, missing %s, holes %s" % [who, library.get_animation_list().size(), missing, model.get("holes", [])])
		# The game's own measure of a step's pace (MixamoClip.planted_pace, what a
		# look may take for its natural speed), beside the moving check's.
		var scale_of := float(look.get(&"model_scale")) if look.get(&"model_scale") != null else 1.0
		for step_clip: String in _steps:
			if player.has_animation(step_clip):
				var pace := float(mixamo.call(&"planted_pace", player.get_animation(step_clip), skeleton, to_model)) * scale_of
				print("ANIM %s planted_pace %s: %.2f m/s" % [who, step_clip, pace])
		var moved := {}
		if _gifs and not (model.get("moving", []) as Array).is_empty():
			moved = await _model_runs(who, host, look, model.get("moving", []))
		await _sheet_host(who, "res://art/characters/%s/fixed.glb" % who, &"", host)
		if _report.has(who):
			_report[who]["holes"] = model.get("holes", [])
			_report[who]["missing"] = missing
			if not moved.is_empty():
				_report[who]["walks"] = moved


## `scene` with its clip `named` alone (MixamoClip.retarget takes a scene's
## longest): its instance's player emptied but for it, packed anew. Null when
## it has no such clip.
func _one_clip(scene: PackedScene, named: String) -> PackedScene:
	var root := scene.instantiate()
	var player := (load("res://art/art_model.gd") as GDScript).call(&"animation_player_of", root) as AnimationPlayer
	var clip: Animation = null
	if player != null:
		for name in player.get_animation_list():
			if String(name) == named or String(name).get_slice("/", 1) == named:
				clip = player.get_animation(name)
		for library in player.get_animation_library_list():
			player.remove_animation_library(library)
	var out: PackedScene = null
	if clip != null:
		var only := AnimationLibrary.new()
		only.add_animation(StringName(named), clip)
		player.add_animation_library(&"", only)
		out = PackedScene.new()
		if out.pack(root) != OK:
			out = null
	root.free()
	return out


## The sheet of one character on `host` (its look found): what _character did
## after its scene was in.
func _sheet_host(who: String, path: String, speed_key: StringName, host: Node3D) -> void:
	var look := _look_of(host)
	if look == null or not look.call(&"has_model"):
		_report[who] = {"error": "no model"}
		host.queue_free()
		await _frame()
		return
	_hold_still(host, look)
	await _wait(0.2)
	var player := look.get(&"animation_player") as AnimationPlayer
	var skeleton := look.get(&"skeleton") as Skeleton3D
	var bones := _bones(skeleton)
	var info := {
		"scene": path, "model": String(look.get(&"model_name")) if look.get(&"model_name") != null else "",
		"walk": String(look.get(&"walk_animation")), "run": String(look.get(&"run_animation")),
		"natural_walk": float(look.get(&"natural_walk_speed")), "natural_run": float(look.get(&"natural_run_speed")),
		"run_from": float(look.get(&"run_from")), "role_speed": _role_speed(host, speed_key),
		"model_scale": float(look.get(&"model_scale")) if look.get(&"model_scale") != null else 1.0,
		"clips": {},
	}
	var front := _front_of(skeleton, bones)
	var height := float(look.get(&"height")) if look.get(&"height") != null else 1.8
	if bones["Head"] >= 0:
		height = maxf(height, (skeleton.global_transform * skeleton.get_bone_global_pose(bones["Head"]).origin).y + 0.3)
	_aim_cameras(front, height)
	var skins := _skins(look)
	info["soles"] = _sole_offsets(skeleton, bones, skins)
	print("ANIM %s: skin edges %d, soles over their bones %s" % [who, _edge_count(skins), info["soles"]])
	if not skins.is_empty():
		var stance_soles := _soles_now(skeleton, skins)
		info["stance_soles"] = [stance_soles.x, stance_soles.y]
		# The floor as the stance stands on it (the game grounds its stand; the CPU
		# skin here sits a few cm off the drawn one, the same in every pose).
		var lowest := minf(stance_soles.x, stance_soles.y)
		info["floor_ref"] = lowest if lowest < INF else 0.0
		print("ANIM %s: soles in its stance (the floor 0): %.3f %.3f" % [who, stance_soles.x, stance_soles.y])
	var names := player.get_animation_list()
	print("ANIM %s: %d clips" % [who, names.size()])
	DirAccess.make_dir_recursive_absolute(_out.path_join(who))
	for clip in names:
		if not _clip_filter.is_empty() and not String(clip).contains(_clip_filter):
			continue
		var animation := player.get_animation(clip)
		if animation == null or animation.length <= 0.0:
			continue
		info["clips"][String(clip)] = await _clip(who, look, player, skeleton, bones, skins, String(clip), animation, info, front)
	_skin_by_median(info, skins, skeleton)
	await _action_ends(look, skeleton, bones, host, info)
	_report[who] = info
	if _gifs and _walker(who) and _models.is_empty():
		await _walks(who, host, look, info)
	host.queue_free()
	await _wait(0.1)


func _look_of(host: Node) -> Node3D:
	for node in host.find_children("*", "Node3D", true, false):
		if node.has_method(&"hold_pose") and node.has_method(&"has_model"):
			return node as Node3D
	return null


## Nothing of the character moves it but the look: its body's, its brain's and
## its weapons' processing off (the look's subtree keeps its own).
func _hold_still(host: Node3D, look: Node3D) -> void:
	for node in [host] + host.find_children("*", "", true, false):
		if node == look or look.is_ancestor_of(node):
			continue
		node.set_process(false)
		node.set_physics_process(false)
		node.set_process_input(false)
		node.set_process_unhandled_input(false)
	if host is CharacterBody3D:
		(host as CharacterBody3D).velocity = Vector3.ZERO


func _walker(who: String) -> bool:
	return not ["teacher", "engineer", "doctor", "brigade_worker", "fused", "shock"].has(who)


func _role_speed(host: Node, key: StringName) -> float:
	if key == &"":
		return 0.0
	var tuning := root.get_node_or_null(^"Tuning")
	var defaults: Dictionary = {}
	var script := host.get_script() as Script
	while script != null:
		var constants := script.get_script_constant_map()
		if constants.has("TUNING") and (constants["TUNING"] as Dictionary).has(key):
			defaults = constants["TUNING"]
			break
		script = script.get_base_script()
	var fallback := float(defaults.get(key, 0.0))
	return float(tuning.call(&"f", key, fallback)) if tuning != null else fallback


## The bones by their Mixamo names (short: "Hips", "LeftHand", ...): index or -1.
func _bones(skeleton: Skeleton3D) -> Dictionary:
	var found := {}
	for short in ["Hips", "Spine", "Spine1", "Spine2", "Neck", "Head", "LeftShoulder", "RightShoulder", "LeftArm", "RightArm",
			"LeftForeArm", "RightForeArm", "LeftHand", "RightHand", "LeftUpLeg", "RightUpLeg", "LeftLeg", "RightLeg", "LeftFoot",
			"RightFoot", "LeftToeBase", "RightToeBase", "LeftHandMiddle1", "RightHandMiddle1"]:
		found[short] = skeleton.find_bone(PREFIX + short)
	return found


## His front on the floor, from the rest pose: up x (right arm - left arm).
func _front_of(skeleton: Skeleton3D, bones: Dictionary) -> Vector3:
	if bones["LeftArm"] < 0 or bones["RightArm"] < 0:
		return Vector3.BACK
	var to_world := skeleton.global_transform
	var right := to_world * skeleton.get_bone_global_rest(bones["RightArm"]).origin - to_world * skeleton.get_bone_global_rest(bones["LeftArm"]).origin
	right.y = 0.0
	var front := Vector3.UP.cross(right.normalized())
	return front.normalized() if front.length() > 0.01 else Vector3.BACK


func _aim_cameras(front: Vector3, height: float) -> void:
	if _cams.is_empty():
		return
	var target := Vector3(0.0, height * 0.5, 0.0)
	var distance := (height * 0.62) / tan(deg_to_rad(FOV * 0.5))
	var right := front.cross(Vector3.UP).normalized()
	var places: Array[Vector3] = [
		target + front * distance,
		target - front * distance,
		target - right * distance,
	]
	var three_quarter := (front - right).normalized()
	var pitch := deg_to_rad(GAME_PITCH_DEG)
	places.append(target + (three_quarter * cos(pitch) + Vector3.UP * sin(pitch)) * distance * 1.1)
	for i in _cams.size():
		_cams[i].global_position = places[i]
		_cams[i].look_at(target, Vector3.UP)


# --- one clip -------------------------------------------------------------------

func _clip(who: String, look: Node3D, player: AnimationPlayer, skeleton: Skeleton3D, bones: Dictionary, skins: Array,
		clip: String, animation: Animation, info: Dictionary, front: Vector3) -> Dictionary:
	var length := minf(animation.length, MAX_CLIP_SEC)
	var count := maxi(int(ceil(length * FPS)), 2)
	look.call(&"hold_pose", clip, 0.0)
	# A walk or a run lifted as the game lifts it moving by that clip
	# (CharacterVisual.lift_of, since 3a91f58); a held pose keeps the stand's.
	var flinch := look.get_node_or_null(^"Flinch") as Node3D
	if flinch != null and look.has_method(&"lift_of") and _locomotion(clip, info) and look.call(&"_grounds"):
		flinch.position.y = float(look.call(&"lift_of", clip))
	for i in 30:
		if not look.call(&"is_settling"):
			break
		await _frame()
	var shots: Array[int] = []
	for k in PER_CYCLE:
		shots.append(int(round(float(k) * float(count - 1) / float(PER_CYCLE))))
	var sheet: Image = null
	if _frames:
		sheet = Image.create(TILE.x * PER_CYCLE, TILE.y * ANGLES.size(), false, Image.FORMAT_RGBA8)
	var to_world := skeleton.global_transform
	var track := {"LeftHand": [], "RightHand": [], "LeftFoot": [], "RightFoot": [], "LeftToeBase": [], "RightToeBase": [], "Hips": []}
	if _locomotion(clip, info) and not skins.is_empty():
		# The soles themselves: each foot's lowest skinned vertex, every frame.
		track["LeftSole"] = []
		track["RightSole"] = []
	var hand_basis := {"LeftHand": [], "RightHand": []}
	var wrist := {"bend": 0.0, "twist": 0.0, "bend_at": -1, "twist_at": -1, "side": "", "sheathed": 0.0, "sheathed_at": -1, "sheathed_side": ""}
	var stretch := {"most": 0.0, "bone": "", "at": -1}
	var edges := {"most": 0.0, "share": 0.0, "p99": 0.0, "at": -1, "bone": "", "bones": {}}
	var edge_frames: Array = []
	## Per shot, per side: the bones' places in the tile (the sheet's crops).
	var shot_px: Array = []
	var first_pose: Array = []
	var still := 0.0
	var t_pose_at := -1
	for i in count:
		var t := float(i) / FPS
		look.call(&"seek_held", minf(t, animation.length))
		await _frame()
		for short in track:
			if short.ends_with("Sole"):
				continue
			var bone: int = bones[short]
			track[short].append(to_world * skeleton.get_bone_global_pose(bone).origin if bone >= 0 else Vector3.ZERO)
		if track.has("LeftSole"):
			var soles := _soles_now(skeleton, skins)
			track["LeftSole"].append(soles.x)
			track["RightSole"].append(soles.y)
		for side in ["Left", "Right"]:
			var hand: int = bones[side + "Hand"]
			var forearm: int = bones[side + "ForeArm"]
			if hand < 0 or forearm < 0:
				continue
			var global_hand := skeleton.get_bone_global_pose(hand).basis
			hand_basis[side + "Hand"].append((to_world.basis * global_hand).orthonormalized())
			var angles := _wrist(skeleton, forearm, hand)
			if (SHEATHED.get(info.get("model", ""), {}) as Dictionary).has(side):
				if angles.x > wrist["sheathed"]:
					wrist["sheathed"] = angles.x
					wrist["sheathed_at"] = i
					wrist["sheathed_side"] = side
				continue
			if angles.x > wrist["bend"]:
				wrist["bend"] = angles.x
				wrist["bend_at"] = i
				wrist["side"] = side
			if angles.y > wrist["twist"]:
				wrist["twist"] = angles.y
				wrist["twist_at"] = i
		var most := _bone_stretch(skeleton)
		if most.x > stretch["most"]:
			stretch["most"] = most.x
			stretch["bone"] = skeleton.get_bone_name(int(most.y))
			stretch["at"] = i
		var pose := _pose_of(skeleton)
		if first_pose.is_empty():
			first_pose = pose
		else:
			still = maxf(still, _pose_change(first_pose, pose))
		if t_pose_at < 0 and _t_pose(skeleton, bones, to_world):
			t_pose_at = i
		if shots.has(i):
			if not skins.is_empty():
				# The skin's edges as drawn at this frame; measured against each
				# edge's own median over every clip of the character (_skin_by_median).
				edge_frames.append([i, _edge_lengths(skins)])
			if sheet != null:
				await RenderingServer.frame_post_draw
				var column := shots.find(i)
				var on_screen: Array = []
				for row in _views.size():
					var image := _views[row].get_texture().get_image()
					if image.get_format() != Image.FORMAT_RGBA8:
						image.convert(Image.FORMAT_RGBA8)
					sheet.blit_rect(image, Rect2i(Vector2i.ZERO, TILE), Vector2i(column * TILE.x, row * TILE.y))
					var places := {}
					for short: String in bones:
						var bone: int = bones[short]
						if bone >= 0:
							var at := _cams[row].unproject_position(to_world * skeleton.get_bone_global_pose(bone).origin)
							places[short] = [snappedf(at.x, 0.1), snappedf(at.y, 0.1)]
					on_screen.append(places)
				shot_px.append(on_screen)
	if sheet != null:
		# JPG: a run makes some hundred pictures (PNG filled the disk).
		sheet.convert(Image.FORMAT_RGB8)
		sheet.save_jpg(_out.path_join(who).path_join("%s.jpg" % clip.validate_filename()), 0.85)
	var numbers := {
		"length": animation.length, "loop": animation.loop_mode != Animation.LOOP_NONE, "frames": count, "shots": shots,
		"wrist_bend_deg": wrist["bend"], "wrist_bend_frame": wrist["bend_at"], "wrist_twist_deg": wrist["twist"],
		"wrist_twist_frame": wrist["twist_at"], "wrist_side": wrist["side"],
		"bone_stretch": stretch["most"], "bone_stretch_bone": stretch["bone"], "bone_stretch_frame": stretch["at"],
		"edge_stretch": edges["most"], "edge_bone": edges["bone"], "edge_bones": _top(edges["bones"], 6), "edge_share": edges["share"], "edge_p99": edges["p99"], "edge_stretch_frame": edges["at"],
		"still_deg": still, "t_pose_frame": t_pose_at,
	}
	numbers.merge(_hands_and_jumps(track, hand_basis, animation))
	if _locomotion(clip, info):
		# The game moves the body at the clip's own recorded travel (ArtModel, the
		# hips' root motion taken out at import), scaled as the model.
		var travel := float(animation.get_meta(&"art_model_travel", -1.0))
		info["_travel"] = travel / animation.length * float(info["model_scale"]) if travel > 0.0 and animation.length > 0.0 else -1.0
		numbers.merge(_feet(track, front, clip, info))

	numbers["_edge_frames"] = edge_frames
	var lower := clip.to_lower()
	numbers["calm_clip"] = info.get("scene", "") == "shelter" or _locomotion(clip, info) or lower.contains("idle") or lower.contains("stance") \
		or lower.contains("talk") or lower.contains("sit") or lower.contains("breath")
	numbers["shot_px"] = shot_px
	numbers["model"] = info.get("model", "")
	numbers["sheathed_bend_deg"] = wrist["sheathed"]
	numbers["sheathed_frame"] = wrist["sheathed_at"]
	numbers["sheathed_side"] = wrist["sheathed_side"]
	numbers["marks"] = _marks(numbers)
	if not (numbers["marks"] as Array).is_empty():
		print("ANIM %s %s: %s" % [who, clip, numbers["marks"]])
	return numbers


func _locomotion(clip: String, info: Dictionary) -> bool:
	var name := clip.to_lower()
	return _steps.has(clip) or clip == info["walk"] or clip == info["run"] or name.contains("walk") or name.contains("run") or name.contains("jog")


## The wrist against the rest pose: x the bend (the hand's long axis off the
## forearm's, degrees), y the twist round the forearm's axis (degrees).
func _wrist(skeleton: Skeleton3D, forearm: int, hand: int) -> Vector2:
	var rest := skeleton.get_bone_global_rest(forearm).basis.inverse() * skeleton.get_bone_global_rest(hand).basis
	var now := skeleton.get_bone_global_pose(forearm).basis.orthonormalized().inverse() * skeleton.get_bone_global_pose(hand).basis.orthonormalized()
	var delta := (rest.orthonormalized().inverse() * now).orthonormalized()
	# Swing-twist about the hand's own axis (Y: along the bone).
	var axis := Vector3.UP
	var q := delta.get_rotation_quaternion()
	var projected := axis * Vector3(q.x, q.y, q.z).dot(axis)
	var twist := Quaternion(projected.x, projected.y, projected.z, q.w).normalized()
	var swing := q * twist.inverse()
	var bend := rad_to_deg(2.0 * acos(clampf(absf(swing.w), 0.0, 1.0)))
	var turn := rad_to_deg(2.0 * acos(clampf(absf(twist.w), 0.0, 1.0)))
	return Vector2(bend, turn)


## The worst bone length against its rest: x its share off, y the bone.
func _bone_stretch(skeleton: Skeleton3D) -> Vector2:
	var worst := Vector2(0.0, -1.0)
	for bone in skeleton.get_bone_count():
		var parent := skeleton.get_bone_parent(bone)
		if parent < 0:
			continue
		var rest := (skeleton.get_bone_global_rest(bone).origin - skeleton.get_bone_global_rest(parent).origin).length()
		if rest < 0.01:
			continue
		var now := (skeleton.get_bone_global_pose(bone).origin - skeleton.get_bone_global_pose(parent).origin).length()
		var off := absf(now / rest - 1.0)
		if off > worst.x:
			worst = Vector2(off, bone)
	return worst


func _pose_of(skeleton: Skeleton3D) -> Array:
	var pose: Array = []
	for bone in skeleton.get_bone_count():
		pose.append(skeleton.get_bone_pose_rotation(bone))
	return pose


## The most a bone turned from the first frame (degrees).
func _pose_change(first: Array, pose: Array) -> float:
	var most := 0.0
	for i in mini(first.size(), pose.size()):
		most = maxf(most, rad_to_deg((first[i] as Quaternion).angle_to(pose[i] as Quaternion)))
	return most


## A T-pose: the bind pose shows through - every bone near its rest (a clip's
## missing keys, a blend from nothing). Arms flung out in a gesture are not one:
## the spine, the legs and the hands are posed then.
func _t_pose(skeleton: Skeleton3D, bones: Dictionary, _to_world: Transform3D) -> bool:
	var total := 0.0
	var count := 0
	# The body's bones only: the fingers never keyed stay at rest in every clip.
	for short: String in bones:
		var bone: int = bones[short]
		if bone < 0 or short.ends_with("Middle1"):
			continue
		var rest := skeleton.get_bone_rest(bone).basis.get_rotation_quaternion()
		total += rad_to_deg(rest.angle_to(skeleton.get_bone_pose_rotation(bone)))
		count += 1
	return count > 0 and total / float(count) < T_POSE_DEG


func _hands_and_jumps(track: Dictionary, hand_basis: Dictionary, animation: Animation) -> Dictionary:
	var spin := 0.0
	var spin_at := -1
	var spin_side := ""
	for side in hand_basis:
		var list: Array = hand_basis[side]
		for i in range(1, list.size()):
			var turn := rad_to_deg(((list[i - 1] as Basis).inverse() * (list[i] as Basis)).get_rotation_quaternion().get_angle()) * FPS
			if turn > spin:
				spin = turn
				spin_at = i
				spin_side = side
	var pop := 0.0
	var pop_at := -1
	var pop_part := ""
	for part in ["LeftHand", "RightHand", "LeftFoot", "RightFoot"]:
		var list: Array = track[part]
		for i in range(1, list.size()):
			var step := ((list[i] as Vector3) - (list[i - 1] as Vector3)).length()
			var before := ((list[i - 1] as Vector3) - (list[i - 2] as Vector3)).length() if i >= 2 else step
			var after := ((list[i + 1] as Vector3) - (list[i] as Vector3)).length() if i + 1 < list.size() else step
			# A pop: over JUMP_M and far over both neighbours (not a fast punch).
			if step > JUMP_M and step > 2.5 * maxf(before, after) and step > pop:
				pop = step
				pop_at = i
				pop_part = part
	var seam := 0.0
	var seam_part := ""
	# Only a clip sampled to its end: the last frame against the first.
	if animation.loop_mode != Animation.LOOP_NONE and animation.length <= MAX_CLIP_SEC:
		for part in ["LeftHand", "RightHand", "LeftFoot", "RightFoot"]:
			var list: Array = track[part]
			if list.size() < 3:
				continue
			# The last frame to the first: one frame's step of the loop.
			var gap := ((list[0] as Vector3) - (list[list.size() - 1] as Vector3)).length()
			var typical := ((list[1] as Vector3) - (list[0] as Vector3)).length()
			if gap - typical > seam:
				seam = gap - typical
				seam_part = part
	return {"hand_spin_deg_s": spin, "hand_spin_frame": spin_at, "hand_spin_side": spin_side,
		"pop_m": pop, "pop_frame": pop_at, "pop_part": pop_part, "seam_m": seam, "seam_part": seam_part}


## The feet of a walk or a run played in place: its own speed (the planted
## foot going back), the slide of a planted foot over a stance, the sole's height.
func _feet(track: Dictionary, front: Vector3, clip: String, info: Dictionary) -> Dictionary:
	var lowest := INF
	for part in ["LeftFoot", "RightFoot"]:
		for p: Vector3 in track[part]:
			lowest = minf(lowest, p.y)
	# A sideways step (a strafe) walks across its front: its low feet go to the
	# side against the hips. Measured along its own way then (else its stance's
	# whole travel read as a slide across, 49-65 cm on task 28's strafes).
	var side := Vector3.UP.cross(front).normalized()
	var feet_way := Vector3.ZERO
	for part in ["LeftFoot", "RightFoot"]:
		var feet_list: Array = track[part]
		var hips_track: Array = track["Hips"]
		for i in range(1, feet_list.size()):
			if (feet_list[i] as Vector3).y <= lowest + PLANTED_M:
				var step := -(((feet_list[i] as Vector3) - (feet_list[i - 1] as Vector3)) - ((hips_track[i] as Vector3) - (hips_track[i - 1] as Vector3)))
				feet_way += Vector3(step.x, 0.0, step.z)
	if absf(feet_way.dot(side)) > absf(feet_way.dot(front)):
		front = side * signf(feet_way.dot(side))
	# The way the clip walks: a backward walk's planted foot goes forward against
	# the hips. The low feet's mean way along the front sets the sign.
	var way := 0.0
	for part in ["LeftFoot", "RightFoot"]:
		var list: Array = track[part]
		var hips_list: Array = track["Hips"]
		var soles_list: Array = track.get(part.replace("Foot", "Sole"), [])
		var floor_low := INF
		for h in soles_list:
			floor_low = minf(floor_low, float(h))
		for i in range(1, list.size()):
			var low := (list[i] as Vector3).y <= lowest + PLANTED_M
			if not soles_list.is_empty():
				low = float(soles_list[i]) <= floor_low + PLANTED_M
			if low:
				way += -((((list[i] as Vector3) - (list[i - 1] as Vector3)) - ((hips_list[i] as Vector3) - (hips_list[i - 1] as Vector3))).dot(front))
	var way_sign := -1.0 if way < 0.0 else 1.0
	var back_speeds: Array[float] = []
	var slide := 0.0
	var slide_at := -1
	var sole_low := INF
	var sole_high := -INF
	for part in ["LeftFoot", "RightFoot"]:
		var list: Array = track[part]
		var toes: Array = track[part.replace("Foot", "ToeBase")]
		var soles: Array = track.get(part.replace("Foot", "Sole"), [])
		var own_lowest := INF
		for h in soles:
			own_lowest = minf(own_lowest, float(h))
		var stance_from := -1
		for i in range(1, list.size()):
			var p := list[i] as Vector3
			var hips: Array = track["Hips"]
			var velocity := (((list[i] as Vector3) - (list[i - 1] as Vector3)) - ((hips[i] as Vector3) - (hips[i - 1] as Vector3))) * FPS
			var along := -velocity.dot(front) * way_sign
			var planted := p.y <= lowest + PLANTED_M
			if not soles.is_empty():
				planted = float(soles[i]) <= own_lowest + PLANTED_M
			# A shuffling foot swings forward low over the floor: not planted then
			# (a planted foot goes back against the hips or stands).
			planted = planted and along > -SWING_SPEED
			if planted and along > 0.0:
				back_speeds.append(along)
			if planted and stance_from < 0:
				stance_from = i
			elif not planted and stance_from >= 0:
				var drift := _stance_slide(list, stance_from, i, front)
				if drift > slide:
					slide = drift
					slide_at = stance_from
				stance_from = -1
			if planted and not soles.is_empty():
				var ref := 0.0
				sole_low = minf(sole_low, float(soles[i]) - ref)
				sole_high = maxf(sole_high, float(soles[i]) - ref)
			elif planted:
				var offsets: Dictionary = info.get("soles", {})
				var ankle_off: float = offsets.get(part, 0.0)
				var toe_off: float = offsets.get(part.replace("Foot", "ToeBase"), 0.0)
				var sole := minf(p.y - ankle_off, (toes[i] as Vector3).y - toe_off if i < toes.size() else p.y - ankle_off)
				sole_low = minf(sole_low, sole)
				sole_high = maxf(sole_high, sole)
	var own := 0.0
	for s in back_speeds:
		own += s
	own = own / float(back_speeds.size()) if not back_speeds.is_empty() else 0.0
	var natural := float(info.get("_travel", -1.0))
	if natural <= 0.0 and clip == info["run"]:
		natural = float(info["natural_run"])
	elif natural <= 0.0 and clip == info["walk"]:
		natural = float(info["natural_walk"])
	var role: float = info["role_speed"]
	var feet := {"own_speed": own, "natural": natural, "slide_m": slide, "slide_frame": slide_at,
		"sole_low_m": sole_low if sole_low < INF else 0.0, "sole_high_m": sole_high if sole_high > -INF else 0.0}
	if own > 0.05 and natural > 0.0:
		feet["tempo"] = natural / own
	if natural > 0.0 and role > 0.0 and (clip == info["run"] or clip == info["walk"]):
		var speed: float = role if clip == info["run"] else minf(role, float(info["run_from"]))
		feet["speed_scale"] = clampf(speed / natural, 0.5, 2.5)
	return feet


## How far a planted foot slides over its stance against the body going on at
## the stance's own mean speed: sideways and to and fro off the even step.
func _stance_slide(list: Array, from: int, to: int, front: Vector3) -> float:
	if to - from < 3:
		return 0.0
	var start := list[from] as Vector3
	var finish := list[to - 1] as Vector3
	var steps := float(to - 1 - from)
	var mean := (finish - start) / steps
	var most := 0.0
	for i in range(from, to):
		var even := start + mean * float(i - from)
		var off := (list[i] as Vector3) - even
		off.y = 0.0
		most = maxf(most, off.length())
	# Sideways: the whole stance's drift across the front.
	var across := finish - start
	across.y = 0.0
	across -= front * across.dot(front)
	return maxf(most, across.length())


func _marks(n: Dictionary) -> Array:
	var marks: Array = []
	if n["t_pose_frame"] >= 0:
		marks.append({"what": "T-поза", "frame": n["t_pose_frame"], "value": 1.0, "severity": "блокер"})
	if n["bone_stretch"] > BONE_STRETCH:
		marks.append({"what": "кость %s растянута %+.0f %%" % [n["bone_stretch_bone"], n["bone_stretch"] * 100.0], "frame": n["bone_stretch_frame"], "value": n["bone_stretch"], "severity": "важно" if n["bone_stretch"] < 0.15 else "блокер"})
	# The skin: marked per character and place on the sheet (tools/anim_sheet.py),
	# not per clip - the same place stretches in every clip.
	# The critic (after the first sheet): a wrist bent past 90° is the blocker (no
	# wrist bends so); a twist against the rest is the palm turned (to 180° as a
	# hand will) - only "look" with a spin in a calm clip; the spin only in calm
	# clips (blows turn the fist 1500-2700°/s of themselves).
	var sheathed: Dictionary = SHEATHED.get(n.get("model", ""), {})
	if n.get("sheathed_bend_deg", 0.0) > WRIST_BEND_DEG:
		marks.append({"what": "запястье (%s) %.0f° по кости — не меряется: %s" % [n["sheathed_side"], n["sheathed_bend_deg"], sheathed.get(n["sheathed_side"], "")],
			"frame": n["sheathed_frame"], "value": n["sheathed_bend_deg"], "severity": "мелочь"})
	if n["wrist_bend_deg"] > WRIST_BEND_DEG:
		marks.append({"what": "запястье (%s) согнуто %.0f°" % [n["wrist_side"], n["wrist_bend_deg"]], "frame": n["wrist_bend_frame"], "value": n["wrist_bend_deg"], "severity": "важно" if n["wrist_bend_deg"] <= 90.0 else "блокер", "bone": n["wrist_side"] + "Hand"})
	var calm: bool = n.get("calm_clip", false)
	if calm and n["hand_spin_deg_s"] > HAND_SPIN_DEG_S:
		marks.append({"what": "кисть (%s) крутится %.0f°/с" % [n["hand_spin_side"], n["hand_spin_deg_s"]], "frame": n["hand_spin_frame"], "value": n["hand_spin_deg_s"], "severity": "мелочь" if n["hand_spin_deg_s"] < 1440.0 else "важно", "bone": n["hand_spin_side"]})
		if n["wrist_twist_deg"] > WRIST_TWIST_DEG:
			marks.append({"what": "кисть повёрнута %.0f° (с вращением)" % n["wrist_twist_deg"], "frame": n["wrist_twist_frame"], "value": n["wrist_twist_deg"], "severity": "смотреть", "bone": n["hand_spin_side"]})
	if n["pop_m"] > JUMP_M:
		marks.append({"what": "%s прыгает %.0f см за кадр" % [n["pop_part"], n["pop_m"] * 100.0], "frame": n["pop_frame"], "value": n["pop_m"], "severity": "важно"})
	if n["seam_m"] > JUMP_M:
		marks.append({"what": "шов петли: %s прыгает %.0f см" % [n["seam_part"], n["seam_m"] * 100.0], "frame": n["frames"] - 1, "value": n["seam_m"], "severity": "важно"})
	if n["still_deg"] < 1.0 and n["length"] > 0.2:
		marks.append({"what": "поза стоит (клип не двигается)", "frame": 0, "value": n["still_deg"], "severity": "мелочь"})
	if n.has("slide_m") and n["slide_m"] > SLIDE_M:
		marks.append({"what": "опорная стопа скользит %.0f см" % (n["slide_m"] * 100.0), "frame": n["slide_frame"], "value": n["slide_m"], "severity": "важно" if n["slide_m"] < 0.1 else "блокер"})
	if n.has("sole_high_m") and n["sole_high_m"] > SOLE_M:
		marks.append({"what": "подошва в опоре над полом %.0f см" % (n["sole_high_m"] * 100.0), "frame": -1, "value": n["sole_high_m"], "severity": "важно"})
	if n.has("sole_low_m") and n["sole_low_m"] < -SOLE_M:
		marks.append({"what": "подошва в полу %.0f см" % (-n["sole_low_m"] * 100.0), "frame": -1, "value": n["sole_low_m"], "severity": "важно"})
	if n.has("tempo") and (n["tempo"] < TEMPO_LO or n["tempo"] > TEMPO_HI):
		marks.append({"what": "темп: тело %.2f от шага клипа" % n["tempo"], "frame": -1, "value": n["tempo"], "severity": "важно"})
	if n.has("speed_scale") and (n["speed_scale"] < SCALE_LO or n["speed_scale"] > SCALE_HI):
		marks.append({"what": "speed_scale %.2f — смотреть глазами" % n["speed_scale"], "frame": -1, "value": n["speed_scale"], "severity": "смотреть"})
	return marks


# --- the skin's edges -------------------------------------------------------------

## Per skinned mesh of the model: its vertices (the mesh's space), bones, weights,
## a sample of its edges, each vertex's leading bone, the feet's vertices.
func _skins(look: Node3D) -> Array:
	var model := look.get(&"model") as Node3D
	var skeleton := look.get(&"skeleton") as Skeleton3D
	var found: Array = []
	if model == null or skeleton == null:
		return found
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null or mesh.skin == null or String(mesh.name).ends_with("Xray") or not mesh.visible:
			continue
		var array_mesh := mesh.mesh as ArrayMesh
		if array_mesh == null:
			continue
		var binds: Array[int] = []
		for b in mesh.skin.get_bind_count():
			var bone := mesh.skin.get_bind_bone(b)
			if bone < 0:
				bone = skeleton.find_bone(mesh.skin.get_bind_name(b))
			binds.append(bone)
		for surface in array_mesh.get_surface_count():
			var arrays := array_mesh.surface_get_arrays(surface)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			if arrays[Mesh.ARRAY_BONES] == null or indices.is_empty():
				continue
			var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
			var bone_ids: Variant = arrays[Mesh.ARRAY_BONES]
			var per := int(weights.size() / maxi(vertices.size(), 1))
			var edges := PackedInt32Array()
			var seen := {}
			var rng := RandomNumberGenerator.new()
			rng.seed = 7
			var triangles := int(indices.size() / 3)
			var tries := 0
			while edges.size() < EDGE_SAMPLES * 2 and tries < EDGE_SAMPLES * 4:
				tries += 1
				var t := rng.randi_range(0, triangles - 1)
				var a := indices[t * 3 + rng.randi_range(0, 2)]
				var b := indices[t * 3 + (rng.randi_range(0, 2))]
				if a == b:
					continue
				var key := mini(a, b) * 1000003 + maxi(a, b)
				if seen.has(key):
					continue
				seen[key] = true
				edges.append(a)
				edges.append(b)
			var lead := PackedInt32Array()
			lead.resize(vertices.size())
			for v in vertices.size():
				var best := -1
				var most := 0.0
				for k in per:
					if weights[v * per + k] > most:
						most = weights[v * per + k]
						best = int(bone_ids[v * per + k])
				lead[v] = binds[best] if best >= 0 and best < binds.size() else -1
			# Packed arrays are values: filled here, put in the dictionary after.
			var left_foot := PackedInt32Array()
			var right_foot := PackedInt32Array()
			for v in vertices.size():
				if lead[v] < 0:
					continue
				var lead_name := skeleton.get_bone_name(lead[v])
				if not (lead_name.contains("Foot") or lead_name.contains("Toe") or (lead_name.contains("Leg") and not lead_name.contains("UpLeg"))):
					continue
				if lead_name.contains("Left"):
					left_foot.append(v)
				elif lead_name.contains("Right"):
					right_foot.append(v)
			var feet := {"Left": left_foot, "Right": right_foot}
			var item := {"mesh": mesh, "surface": surface, "vertices": vertices, "bones": bone_ids, "weights": weights, "per": per,
				"binds": binds, "edges": edges, "lead": lead, "feet": feet}
			found.append(item)
	return found


## The `count` largest of `values` (name -> number), as a dictionary.
func _top(values: Dictionary, count: int) -> Dictionary:
	var names := values.keys()
	names.sort_custom(func(a: Variant, b: Variant) -> bool: return float(values[a]) > float(values[b]))
	var top := {}
	for name in names.slice(0, count):
		top[name] = values[name]
	return top


## `item`'s surface as the engine draws it now (MeshInstance3D's bake of the
## current skeleton pose, once a frame a mesh): its vertices, the mesh's space.
var _posed_cache := {}


func _posed(item: Dictionary) -> PackedVector3Array:
	var mesh := item["mesh"] as MeshInstance3D
	var key := "%d:%d" % [mesh.get_instance_id(), Engine.get_process_frames()]
	if not _posed_cache.has(key):
		_posed_cache.clear()
		_posed_cache[key] = mesh.bake_mesh_from_current_skeleton_pose()
	var baked := _posed_cache[key] as ArrayMesh
	var surface: int = item["surface"]
	if baked == null or surface >= baked.get_surface_count():
		return PackedVector3Array()
	return baked.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]


## Each foot's sole now: the lowest of its vertices as drawn, in the world (y),
## x the left, y the right; INF with no vertex of that foot.
func _soles_now(skeleton: Skeleton3D, skins: Array) -> Vector2:
	var soles := Vector2(INF, INF)
	for item: Dictionary in skins:
		var posed := _posed(item)
		var to_world := (item["mesh"] as MeshInstance3D).global_transform
		var feet: Dictionary = item["feet"]
		for v: int in feet["Left"]:
			if v < posed.size():
				soles.x = minf(soles.x, (to_world * posed[v]).y)
		for v: int in feet["Right"]:
			if v < posed.size():
				soles.y = minf(soles.y, (to_world * posed[v]).y)
	return soles


func _edge_count(skins: Array) -> int:
	var count := 0
	for item: Dictionary in skins:
		count += (item["edges"] as PackedInt32Array).size() / 2
	return count


## How high each foot's bones stand over its sole, in the skin's own bind pose
## (the mesh's space: a Meshy rig's skeleton rest is not its bind pose): the
## bone's bind place against the lowest vertex its foot leads (Foot or Toe
## bones), measured along the world's up - a pose's sole is then its ankle or
## its toe less that.
func _sole_offsets(skeleton: Skeleton3D, bones: Dictionary, skins: Array) -> Dictionary:
	var offsets := {}
	for item: Dictionary in skins:
		var mesh := item["mesh"] as MeshInstance3D
		var up := mesh.global_basis
		var vertices: PackedVector3Array = item["vertices"]
		var lead: PackedInt32Array = item["lead"]
		var binds: Array = item["binds"]
		var sole := {"Left": INF, "Right": INF}
		for v in vertices.size():
			if lead[v] < 0:
				continue
			var name := skeleton.get_bone_name(lead[v])
			for side in ["Left", "Right"]:
				if name.contains(side + "Foot") or name.contains(side + "Toe"):
					sole[side] = minf(sole[side], (up * vertices[v]).y)
		for part in ["LeftFoot", "RightFoot", "LeftToeBase", "RightToeBase"]:
			var bone: int = bones[part]
			var side := "Left" if part.begins_with("Left") else "Right"
			var b := binds.find(bone)
			if bone < 0 or b < 0 or sole[side] == INF or offsets.has(part):
				continue
			var at := mesh.skin.get_bind_pose(b).affine_inverse().origin
			offsets[part] = (up * at).y - float(sole[side])
	return offsets


## Every sampled edge's length as drawn now (the mesh's own space: the bake).
func _edge_lengths(skins: Array) -> PackedFloat32Array:
	var lengths := PackedFloat32Array()
	for item: Dictionary in skins:
		var posed := _posed(item)
		var edges: PackedInt32Array = item["edges"]
		for e in range(0, edges.size(), 2):
			if edges[e] < posed.size() and edges[e + 1] < posed.size():
				lengths.append(posed[edges[e]].distance_to(posed[edges[e + 1]]))
			else:
				lengths.append(0.0)
	return lengths


## The skin against itself (the critic: an edge longer than usual by over 30 %;
## the brute's bandages): each sampled edge's median length over every frame of
## every clip of the character is its usual one; a clip's edge stretched is its
## length over that. Deterministic - no start pose, no T-pose rest (whose arms
## out stretch every armpit). Per clip: the worst share (its frame, its bone),
## the six worst bones, the share of edges over EDGE_STRETCH.
func _skin_by_median(info: Dictionary, skins: Array, skeleton: Skeleton3D) -> void:
	var frames: Array = []
	for clip: String in info["clips"]:
		for shot: Array in info["clips"][clip].get("_edge_frames", []):
			frames.append(shot[1])
	if frames.is_empty() or skins.is_empty():
		for clip: String in info["clips"]:
			info["clips"][clip].erase("_edge_frames")
		return
	var count := (frames[0] as PackedFloat32Array).size()
	var usual := PackedFloat32Array()
	usual.resize(count)
	var column := PackedFloat32Array()
	column.resize(frames.size())
	for e in count:
		for k in frames.size():
			column[k] = (frames[k] as PackedFloat32Array)[e]
		var sorted := column.duplicate()
		sorted.sort()
		usual[e] = sorted[sorted.size() / 2]
	# The bones of each edge's two ends.
	var ends: Array[String] = []
	for item: Dictionary in skins:
		var edges: PackedInt32Array = item["edges"]
		var lead: PackedInt32Array = item["lead"]
		for e in range(0, edges.size(), 2):
			for v in [edges[e], edges[e + 1]]:
				ends.append(skeleton.get_bone_name(lead[v]).trim_prefix(PREFIX) if lead[v] >= 0 else "?")
	for clip: String in info["clips"]:
		var numbers: Dictionary = info["clips"][clip]
		var most := 0.0
		var most_at := -1
		var most_bone := ""
		var share := 0.0
		var by_bone := {}
		for shot: Array in numbers.get("_edge_frames", []):
			var lengths: PackedFloat32Array = shot[1]
			var over := 0
			var counted := 0
			for e in count:
				if usual[e] < 0.002:
					continue
				counted += 1
				var stretch := lengths[e] / usual[e] - 1.0
				if stretch > EDGE_STRETCH:
					over += 1
				if stretch > most:
					most = stretch
					most_at = int(shot[0])
					most_bone = ends[e * 2]
				for name in [ends[e * 2], ends[e * 2 + 1]]:
					if stretch > float(by_bone.get(name, 0.0)):
						by_bone[name] = stretch
			if counted > 0:
				share = maxf(share, float(over) / float(counted))
		numbers["edge_stretch"] = most
		numbers["edge_stretch_frame"] = most_at
		numbers["edge_bone"] = most_bone
		numbers["edge_bones"] = _top(by_bone, 6)
		numbers["edge_share"] = share
		numbers.erase("_edge_frames")


# --- the shelter's three -------------------------------------------------------------

## The shelter as the game builds it (main.tscn, run/basement 1): each of the
## three at its desk, bench or seat, every work and talk clip of theirs played in
## place with the furniture round them - the same numbers and frames as the
## others, and (the critic's rules for the shelter):
## - a forearm (elbow to wrist) through its desk or bench, in a clip and in the
##   blends to the clips it may go on to (AllyLook.next_clips, CLIP_BLEND_SEC);
## - the seated hips on their seat: off their clip's own height by over 3 cm;
## - facing the +Z of its pose (the figure's node): its hips turned off it by
##   over 30 degrees.
func _shelter() -> void:
	var tuning := root.get_node(^"Tuning")
	for key: StringName in [&"story/intro", &"run/basement"]:
		tuning.call(&"set_value", key, 0.0 if key == &"story/intro" else 1.0)
	var scene: Node = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	await _wait(2.5)
	var figures := get_nodes_in_group(&"ally_figures")
	print("ANIM shelter: %d figures" % figures.size())
	for figure: Node3D in figures:
		var who := String(figure.get(&"who"))
		var look := figure.get(&"look") as Node3D
		if look == null or not look.call(&"has_model"):
			_report[who] = {"error": "no model"}
			continue
		var player := look.get(&"animation_player") as AnimationPlayer
		var skeleton := look.get(&"skeleton") as Skeleton3D
		var bones := _bones(skeleton)
		var surface := figure.call(&"work_surface") as Node3D
		var seat := figure.call(&"seat") as Node3D
		var front := figure.global_basis.z
		front.y = 0.0
		front = front.normalized()
		var height := float(look.get(&"height")) if look.get(&"height") != null else 1.8
		var info := {"scene": "shelter", "model": who, "walk": "", "run": "", "natural_walk": 0.0, "natural_run": 0.0,
			"run_from": 0.0, "role_speed": 0.0, "model_scale": float(look.get(&"model_scale")), "clips": {},
			"surface": surface.name if surface != null else "", "seated": seat != null, "transitions": {}}
		_aim_cameras_at(figure.global_position, front, height)
		var skins := _skins(look)
		info["soles"] = _sole_offsets(skeleton, bones, skins)
		DirAccess.make_dir_recursive_absolute(_out.path_join(who))
		var clips: Array = Array(figure.call(&"work_clips")) + Array(figure.call(&"talk_clips"))
		print("ANIM %s: %d clips at %s" % [who, clips.size(), info["surface"]])
		for clip: String in clips:
			if not player.has_animation(clip):
				continue
			var numbers: Dictionary = await _clip(who, look, player, skeleton, bones, skins, clip, player.get_animation(clip), info, front)
			numbers.merge(await _seated_numbers(figure, look, player, skeleton, bones, surface, seat, clip, front))
			(numbers["marks"] as Array).append_array(_shelter_marks(numbers))
			if not (numbers["marks"] as Array).is_empty():
				print("ANIM %s %s: %s" % [who, clip, numbers["marks"]])
			info["clips"][clip] = numbers
		_skin_by_median(info, skins, skeleton)
		if surface != null:
			info["transitions"] = await _blends(who, look, player, skeleton, bones, surface, clips)
		_report[who] = info
	scene.queue_free()
	await _wait(0.3)


func _aim_cameras_at(at: Vector3, front: Vector3, height: float) -> void:
	if _cams.is_empty():
		return
	_aim_cameras(front, height)
	for camera in _cams:
		camera.global_position += Vector3(at.x, at.y, at.z)
		camera.look_at(at + Vector3(0.0, height * 0.5, 0.0), Vector3.UP)
		# Through the walls round them: cut what stands between the camera and them.
		camera.near = maxf(camera.global_position.distance_to(at + Vector3(0.0, height * 0.5, 0.0)) - 1.6, 0.05)


## One clip of a figure, over again at 60 fps: its forearms against its desk or
## bench (how deep a forearm went through it), its hips over its seat, its hips'
## front against the pose's +Z.
func _seated_numbers(figure: Node3D, look: Node3D, player: AnimationPlayer, skeleton: Skeleton3D, bones: Dictionary,
		surface: Node3D, seat: Node3D, clip: String, front: Vector3) -> Dictionary:
	var animation := player.get_animation(clip)
	var length := minf(animation.length, MAX_CLIP_SEC)
	var count := maxi(int(ceil(length * 30.0)), 2)
	look.call(&"hold_pose", clip, 0.0)
	for i in 30:
		if not look.call(&"is_settling"):
			break
		await _frame()
	var to_world := skeleton.global_transform
	var depth := 0.0
	var depth_at := -1
	var depth_side := ""
	var hips: Array[float] = []
	var turn := 0.0
	var turn_at := -1
	var seat_top := float(figure.call(&"seat_top")) if seat != null else 0.0
	for i in count:
		look.call(&"seek_held", minf(float(i) / 30.0, animation.length))
		await _frame()
		to_world = skeleton.global_transform
		if surface != null:
			for side in ["Left", "Right"]:
				var elbow: int = bones[side + "ForeArm"]
				var wrist: int = bones[side + "Hand"]
				if elbow < 0 or wrist < 0:
					continue
				var d := _cross_depth(surface, to_world * skeleton.get_bone_global_pose(elbow).origin, to_world * skeleton.get_bone_global_pose(wrist).origin)
				if d > depth:
					depth = d
					depth_at = i * 2
					depth_side = side
		if bones["Hips"] >= 0:
			hips.append((to_world * skeleton.get_bone_global_pose(bones["Hips"]).origin).y - seat_top)
		if bones["LeftUpLeg"] >= 0 and bones["RightUpLeg"] >= 0:
			var right := to_world * skeleton.get_bone_global_pose(bones["RightUpLeg"]).origin - to_world * skeleton.get_bone_global_pose(bones["LeftUpLeg"]).origin
			right.y = 0.0
			var hips_front := Vector3.UP.cross(right.normalized())
			var angle := rad_to_deg(hips_front.angle_to(front))
			if angle > turn:
				turn = angle
				turn_at = i * 2
	var numbers := {"forearm_depth_m": depth, "forearm_frame": depth_at, "forearm_side": depth_side,
		"hips_turn_deg": turn, "hips_turn_frame": turn_at}
	if seat != null and not hips.is_empty():
		var sorted := hips.duplicate()
		sorted.sort()
		var median: float = sorted[sorted.size() / 2]
		var off := 0.0
		var off_at := -1
		for i in hips.size():
			if absf(hips[i] - median) > off:
				off = absf(hips[i] - median)
				off_at = i * 2
		numbers.merge({"hips_over_seat_m": median, "hips_off_m": off, "hips_off_frame": off_at})
	return numbers


func _shelter_marks(n: Dictionary) -> Array:
	var marks: Array = []
	if n.get("forearm_depth_m", 0.0) > 0.0:
		marks.append({"what": "предплечье (%s) сквозь стол на %.0f см" % [n["forearm_side"], n["forearm_depth_m"] * 100.0], "frame": n["forearm_frame"], "value": n["forearm_depth_m"], "severity": "блокер" if n["forearm_depth_m"] > 0.03 else "важно"})
	if n.has("hips_off_m") and n["hips_off_m"] > SEAT_M:
		marks.append({"what": "таз уходит с сиденья на %.0f см" % (n["hips_off_m"] * 100.0), "frame": n["hips_off_frame"], "value": n["hips_off_m"], "severity": "важно"})
	if n.get("hips_turn_deg", 0.0) > FACING_DEG:
		marks.append({"what": "бёдра отвернулись от +Z позы на %.0f°" % n["hips_turn_deg"], "frame": n["hips_turn_frame"], "value": n["hips_turn_deg"], "severity": "важно" if n["hips_turn_deg"] < 60.0 else "блокер"})
	return marks


## The blends a figure plays between its clips (A at its end, B from its start
## over CLIP_BLEND_SEC, as AllyLook goes on): a forearm through the desk, a hand
## jumping over 10 cm in a frame. Every pair it may go on to (next_clips; all of
## its pool when the graph names none).
func _blends(who: String, look: Node3D, player: AnimationPlayer, skeleton: Skeleton3D, bones: Dictionary,
		surface: Node3D, clips: Array) -> Dictionary:
	var graph: Dictionary = look.get(&"next_clips")
	var blend := float(look.get_script().get_script_constant_map().get("CLIP_BLEND_SEC", 0.3))
	var found := {}
	for a: String in clips:
		var allowed: Variant = graph.get(a.get_file())
		for b: String in clips:
			if a == b or (allowed != null and not (allowed as Array).has(b.get_file())):
				continue
			if not player.has_animation(a) or not player.has_animation(b):
				continue
			look.call(&"hold_pose", a, maxf(player.get_animation(a).length - 0.02, 0.0))
			for i in 30:
				if not look.call(&"is_settling"):
					break
				await _frame()
			player.play(b, blend)
			player.seek(0.0, true)
			var depth := 0.0
			var jump := 0.0
			var last := {}
			for step in int(ceil(blend * FPS)) + 2:
				await physics_frame
				var to_world := skeleton.global_transform
				for side in ["Left", "Right"]:
					var elbow: int = bones[side + "ForeArm"]
					var wrist: int = bones[side + "Hand"]
					if elbow < 0 or wrist < 0:
						continue
					var w := to_world * skeleton.get_bone_global_pose(wrist).origin
					depth = maxf(depth, _cross_depth(surface, to_world * skeleton.get_bone_global_pose(elbow).origin, w))
					if last.has(side):
						jump = maxf(jump, w.distance_to(last[side]))
					last[side] = w
			if depth > 0.0 or jump > JUMP_M:
				found["%s → %s" % [a.get_file(), b.get_file()]] = {"forearm_depth_m": depth, "jump_m": jump}
				print("ANIM %s blend %s -> %s: forearm %.3f, jump %.3f" % [who, a, b, depth, jump])
	return found


## How deep the segment `from` (elbow) -> `to` (wrist) went through `node`'s
## drawn faces: the wrist's distance past a crossed face along its normal; 0
## crossing none (test_ally_figure's measure, §8и.2).
static func _cross_depth(node: Node3D, from: Vector3, to: Vector3) -> float:
	var deepest := 0.0
	for found in node.find_children("*", "MeshInstance3D", true, false):
		var mesh := found as MeshInstance3D
		if mesh.mesh == null or not mesh.is_visible_in_tree():
			continue
		var faces := mesh.mesh.get_faces()
		for i in range(0, faces.size(), 3):
			var a := mesh.global_transform * faces[i]
			var b := mesh.global_transform * faces[i + 1]
			var c := mesh.global_transform * faces[i + 2]
			var hit: Variant = Geometry3D.segment_intersects_triangle(from, to, a, b, c)
			if hit == null:
				continue
			var normal := (b - a).cross(c - a).normalized()
			deepest = maxf(deepest, maxf(absf((to - (hit as Vector3)).dot(normal)), 0.005))
	return deepest

## Transitions: a blow (any action) into the stand as the game plays it - its
## last 0.25 s by play_action, then the look's own blend back to its stand: a
## hand or a foot popping over JUMP_M in a frame (far over its neighbours).
func _action_ends(look: Node3D, skeleton: Skeleton3D, bones: Dictionary, host: Node3D, info: Dictionary) -> void:
	var player := look.get(&"animation_player") as AnimationPlayer
	var idle := String(look.get(&"idle_animation"))
	# A model of a list with no rest of its own: no stance to end in, the end of
	# a blow not measured (it went to the rest pose, a jump of nothing real).
	if not _models.is_empty() and not player.has_animation(idle):
		info["action_ends"] = "not measured: no stance"
		return
	for clip: String in info["clips"]:
		var lower := clip.to_lower()
		if _locomotion(clip, info) or clip == idle or lower.contains("dead") or lower.contains("death") or lower.contains("idle") 				or lower.contains("stance") or lower.contains("seated") or not player.has_animation(clip):
			continue
		var animation := player.get_animation(clip)
		look.call(&"_end_action")
		await _wait(0.35)
		look.call(&"play_action", clip, -1.0, maxf(animation.length - 0.25, 0.0))
		var steps := {"LeftHand": [], "RightHand": [], "LeftFoot": [], "RightFoot": []}
		var last := {}
		for i in int(0.85 * FPS):
			await physics_frame
			for part: String in steps:
				var bone: int = bones[part]
				if bone < 0:
					continue
				var at := skeleton.global_transform * skeleton.get_bone_global_pose(bone).origin - host.global_position
				if last.has(part):
					steps[part].append(at.distance_to(last[part]))
				last[part] = at
		var pop := 0.0
		var pop_part := ""
		var pop_at := -1
		for part: String in steps:
			var list: Array = steps[part]
			for k in range(1, list.size() - 1):
				var step: float = list[k]
				if step > JUMP_M and step > 2.5 * maxf(float(list[k - 1]), float(list[k + 1])) and step > pop:
					pop = step
					pop_part = part
					pop_at = k
		var numbers: Dictionary = info["clips"][clip]
		numbers["end_pop_m"] = pop
		if pop > JUMP_M:
			numbers["marks"].append({"what": "переход удар → стойка: %s прыгает %.0f см за кадр (%.2f с от конца удара)" % [pop_part, pop * 100.0, float(pop_at) / FPS - 0.25],
				"frame": -1, "value": pop, "severity": "важно"})
			print("ANIM %s end of %s: %s pops %.3f" % [info["model"], clip, pop_part, pop])
	look.call(&"_end_action")
	await _wait(0.3)


# --- the walks in real tempo --------------------------------------------------------

## The walks and runs moved over the floor at 0.3, 0.6 and 1.0 of its role's
## speed (the game's look drives the clip and its speed_scale), the hero also
## backwards (aiming back) and calm (the shelter's walk); the game's camera angle
## following, and a close side view of the feet; every 2nd frame of 60 fps.
func _walks(who: String, host: Node3D, look: Node3D, info: Dictionary) -> void:
	var full: float = info["role_speed"]
	if full <= 0.0:
		full = float(info["natural_run"])
	look.call(&"_end_action")
	var runs: Array = []
	for fraction in WALK_FRACTIONS:
		runs.append(["%d" % int(fraction * 100.0), fraction * full, false, false])
	if who == "hero":
		runs.append(["back_60", 0.6 * full, true, false])
		runs.append(["back_100", full, true, false])
		var tuning := root.get_node_or_null(^"Tuning")
		var calm_speed := float(tuning.call(&"f", &"hero/shelter_speed", 2.6)) if tuning != null else 2.6
		runs.append(["calm", calm_speed, false, true])
	info["walks"] = {}
	for run: Array in runs:
		var label: String = run[0]
		var speed: float = run[1]
		var backwards: bool = run[2]
		var calm: bool = run[3]
		if calm and host.get(&"calm") != null:
			host.set(&"calm", true)
			if look.has_method(&"_set_calm"):
				look.call(&"_set_calm", true)
		var dir := Vector3.RIGHT
		host.global_position = Vector3(-speed * WALK_SEC * 0.5, 0.0, 0.0)
		if host.has_method(&"set_aim_override"):
			host.call(&"set_aim_override", -dir if backwards else dir)
		var held := ""
		if backwards:
			# His legs walk back only under an action of the upper body (HeroLook:
			# the legs' layer, task 25 section 8) - a blow on the retreat. The
			# stance held up top, his front to his aim.
			look.call(&"face", -dir)
			held = String(look.get(&"idle_animation"))
			if held.is_empty() or not (look.get(&"animation_player") as AnimationPlayer).has_animation(held):
				held = ""
			else:
				look.call(&"hold_pose", held, 0.0)
			if held.is_empty():
				look.set(&"turn_self", false)
		var folder := _out.path_join(who).path_join("walk_%s" % label)
		DirAccess.make_dir_recursive_absolute(folder)
		var frames := int(WALK_SEC * FPS)
		var scales: Array[float] = []
		# Transitions (the stand into the walk or the run as it starts): a hand or a
		# foot jumping over JUMP_M in a frame, the body's own step taken out.
		var skeleton := look.get(&"skeleton") as Skeleton3D
		var parts := _bones(skeleton)
		var last := {}
		var jump := 0.0
		var jump_at := -1
		var jump_part := ""
		var steps := {"LeftHand": [], "RightHand": [], "LeftFoot": [], "RightFoot": []}
		var saved := 0
		for i in frames:
			(host as CharacterBody3D).velocity = dir * speed if host is CharacterBody3D else Vector3.ZERO
			host.global_position += dir * speed / FPS
			if backwards:
				look.call(&"face", -dir)
			_follow(host.global_position)
			await physics_frame
			scales.append((look.get(&"animation_player") as AnimationPlayer).speed_scale)
			for part in ["LeftHand", "RightHand", "LeftFoot", "RightFoot"]:
				var bone: int = parts[part]
				if bone < 0:
					continue
				var at := skeleton.global_transform * skeleton.get_bone_global_pose(bone).origin - host.global_position
				# The first frames turn him to his way at once: not a clip's jump.
				if i >= 3 and last.has(part):
					steps[part].append(Vector2(at.distance_to(last[part]), i))
				last[part] = at
			if i % WALK_EVERY == 0:
				await RenderingServer.frame_post_draw
				var a := _walk_view.get_texture().get_image()
				var b := _side_view.get_texture().get_image()
				var both := Image.create(a.get_width() + b.get_width(), a.get_height(), false, Image.FORMAT_RGBA8)
				a.convert(Image.FORMAT_RGBA8)
				b.convert(Image.FORMAT_RGBA8)
				both.blit_rect(a, Rect2i(Vector2i.ZERO, a.get_size()), Vector2i.ZERO)
				both.blit_rect(b, Rect2i(Vector2i.ZERO, b.get_size()), Vector2i(a.get_width(), 0))
				both.convert(Image.FORMAT_RGB8)
				both.save_jpg(folder.path_join("%03d.jpg" % saved), 0.85)
				saved += 1
		# A pop: a step over JUMP_M and far over both its neighbours (a running
		# foot swings 15-25 cm a frame of itself).
		for part: String in steps:
			var list: Array = steps[part]
			for k in range(1, list.size() - 1):
				var step: float = (list[k] as Vector2).x
				if step > JUMP_M and step > 2.5 * maxf((list[k - 1] as Vector2).x, (list[k + 1] as Vector2).x) and step > jump:
					jump = step
					jump_at = int((list[k] as Vector2).y)
					jump_part = part
		if host is CharacterBody3D:
			(host as CharacterBody3D).velocity = Vector3.ZERO
		look.set(&"turn_self", true)
		if backwards:
			look.call(&"_end_action")
		if calm and host.get(&"calm") != null:
			host.set(&"calm", false)
			if look.has_method(&"_set_calm"):
				look.call(&"_set_calm", false)
		var mean := 0.0
		for s in scales:
			mean += s
		mean /= maxf(float(scales.size()), 1.0)
		info["walks"][label] = {"speed": speed, "backwards": backwards, "calm": calm, "speed_scale": mean, "frames": saved,
			"jump_m": jump, "jump_frame": jump_at, "jump_part": jump_part}
		print("ANIM %s walk %s: %.2f m/s, speed_scale %.2f" % [who, label, speed, mean])
		await _wait(0.4)


## A list's model running at its game's speed (moving [{clip, speed, naturals}]):
## its run as the game plays it - CharacterVisual's run at speed / natural - for
## each natural speed tried. The planted foot's way over the floor in contact
## (its lowest PLANTED_M, after the first half second): 0 when the natural speed
## is the clip's own; forward (+) the clip too slow, back (-) too fast. Its frames
## as a walk's (a GIF). Returns the walks' entries.
func _model_runs(who: String, host: Node3D, look: Node3D, moving: Array) -> Dictionary:
	var out := {}
	var skeleton := look.get(&"skeleton") as Skeleton3D
	var parts := _bones(skeleton)
	var player := look.get(&"animation_player") as AnimationPlayer
	var dir := Vector3.RIGHT
	for entry: Variant in moving:
		var spec := entry as Dictionary
		var clip := str(spec.get("clip", ""))
		if not player.has_animation(clip):
			print("ANIM %s moving: no %s" % [who, clip])
			continue
		var speed := float(spec.get("speed", 0.0))
		for natural: Variant in spec.get("naturals", []):
			var label := "%s_at_%.1f" % [clip.get_file(), float(natural)]
			look.call(&"_end_action")
			look.set(&"run_animation", clip)
			look.set(&"run_from", 0.5)
			look.set(&"natural_run_speed", float(natural))
			look.set(&"_moving", false)
			look.set(&"_running", false)
			# A bare look turns to nothing by itself (turn_self off): it faces its way.
			look.set(&"turn_self", true)
			look.call(&"face", dir)
			host.global_position = Vector3(-speed * WALK_SEC * 0.5, 0.0, 0.0)
			var folder := _out.path_join(who).path_join("walk_%s" % label)
			DirAccess.make_dir_recursive_absolute(folder)
			var feet := {"LeftFoot": [], "RightFoot": []}
			var scales: Array[float] = []
			var saved := 0
			for i in int(WALK_SEC * FPS):
				(host as CharacterBody3D).velocity = dir * speed
				host.global_position += dir * speed / FPS
				look.call(&"face", dir)
				_follow(host.global_position)
				await physics_frame
				scales.append(player.speed_scale)
				for part: String in feet:
					var bone: int = parts[part]
					if bone >= 0:
						feet[part].append(skeleton.global_transform * skeleton.get_bone_global_pose(bone).origin)
				if i % WALK_EVERY == 0:
					await RenderingServer.frame_post_draw
					var a := _walk_view.get_texture().get_image()
					var b := _side_view.get_texture().get_image()
					var both := Image.create(a.get_width() + b.get_width(), a.get_height(), false, Image.FORMAT_RGBA8)
					a.convert(Image.FORMAT_RGBA8)
					b.convert(Image.FORMAT_RGBA8)
					both.blit_rect(a, Rect2i(Vector2i.ZERO, a.get_size()), Vector2i.ZERO)
					both.blit_rect(b, Rect2i(Vector2i.ZERO, b.get_size()), Vector2i(a.get_width(), 0))
					both.convert(Image.FORMAT_RGB8)
					both.save_jpg(folder.path_join("%03d.jpg" % saved), 0.85)
					saved += 1
			var way := 0.0
			var pairs := 0
			var settle := int(0.5 * FPS)
			for part: String in feet:
				var list: Array = feet[part]
				var low := INF
				for k in range(settle, list.size()):
					low = minf(low, (list[k] as Vector3).y)
				for k in range(settle + 1, list.size()):
					var from := list[k - 1] as Vector3
					var to := list[k] as Vector3
					if from.y <= low + PLANTED_M and to.y <= low + PLANTED_M:
						way += (to - from).dot(dir) * FPS
						pairs += 1
			var mean := 0.0
			for value in scales:
				mean += value
			mean /= maxf(float(scales.size()), 1.0)
			var contact := way / float(maxi(pairs, 1))
			out[label] = {"speed": speed, "backwards": false, "calm": false, "speed_scale": mean, "frames": saved,
				"jump_m": 0.0, "jump_frame": -1, "jump_part": "", "natural": float(natural), "contact_speed": contact, "contact_frames": pairs}
			print("ANIM %s moving %s: %.1f m/s at natural %.2f (scale %.2f): the foot in contact %+.2f m/s over %d frames" % [who, clip, speed, float(natural), mean, contact, pairs])
			await _wait(0.3)
	(host as CharacterBody3D).velocity = Vector3.ZERO
	host.global_position = Vector3.ZERO
	look.call(&"_end_action")
	look.set(&"_moving", false)
	look.set(&"_running", false)
	return out


func _follow(at: Vector3) -> void:
	var target := at + Vector3(0.0, 0.9, 0.0)
	var pitch := deg_to_rad(GAME_PITCH_DEG)
	_walk_cam.global_position = target + Vector3(0.0, sin(pitch), cos(pitch)) * 5.0
	_walk_cam.look_at(target, Vector3.UP)
	_side_cam.global_position = at + Vector3(0.0, 0.55, 3.6)
	_side_cam.look_at(at + Vector3(0.0, 0.55, 0.0), Vector3.UP)
