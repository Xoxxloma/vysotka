## The boss Triple-Faced (rules §7а) shown to the author: the live boss of the
## game (enemies/boss.tscn - her BossLook, her clips, her tools, her change and
## her fall, all as the game has them) in a lit studio, with the hero beside her
## for the scale. It goes round her three personas: each stands, walks and does
## her blows with her tool; the cleaner is hit and shocked; the change of §7а.7
## to the next; at the end the finale. What the author asks to change goes into
## BossLook and Boss, and shows here and in the game at once. Not a part of the
## game: nothing leads here, the export leaves art_test/* out.
##
## Keys: Space pause, Right the next step, C the camera (closer / the head close
## up / the game's / the right hand / the left hand / the back), the mouse with
## its left button turns the camera round her, the wheel nearer and further, R
## turns it slowly round her, S slow motion, P a frame for the author's notes
## (.logs/boss_view/, not in Git), Esc quit. Command line (after `--`):
## shots=<folder> saves the frames of one round into the folder and quits (run
## with --fixed-fps 30).
extends Node3D

const ArtGlb := preload("res://art_test/art_glb.gd")
const BOSS_SCENE := preload("res://enemies/boss.tscn")

const HERO_GLB := "assets/characters/hero/fixed.glb"
const HERO_HEIGHT := 1.8
## The order of the round, and each persona's blows with what the author reads in them.
const ORDER: Array[StringName] = [Boss.COOK, Boss.CLEANER, Boss.CONCIERGE]
const BLOWS: Dictionary[StringName, Array] = {
	Boss.CONCIERGE: [[Boss.KEYS, "ключи-бумеранг — туда и обратно"], [Boss.WHISTLE, "свисток — крипы из дверей"],
		[Boss.CHECK, "проверка документов — щит"]],
	Boss.COOK: [[Boss.LADLE, "серия ударов черпаком"], [Boss.SLAM, "удар сверху — черпак застревает в полу"],
		[Boss.BOIL, "кипяток вокруг себя — лужи"], [Boss.KNIVES, "ножи веером"]],
	Boss.CLEANER: [[Boss.MOP, "мах шваброй по кругу — мокрые зоны"], [Boss.COLLAPSE, "бьёт в пол — обвал штукатурки"],
		[Boss.CHARGE, "генеральная уборка — рывок через арену"]],
}
const WEAPON_NAMES: Dictionary[StringName, String] = {
	Boss.CONCIERGE: "связка ключей со свистком", Boss.COOK: "половник", Boss.CLEANER: "швабра",
}
const WALK_CLIP := "Slow_Orc_Walk"
const HIT_CLIP := "Hit_Reaction"
## Her knobs held so she stands still between the steps: no blow of her own, no
## change by the timer.
const HOLD_KNOBS: Array[StringName] = [
	&"boss/recover",
	&"boss/switch_sec_1", &"boss/switch_sec_2", &"boss/switch_sec_3_min", &"boss/switch_sec_3_max",
]
const HOLD := 1000000.0
const SOURCE := &"boss_view"
const SLOW := 0.25
const CAMERA_FOV := 38.0
## The cameras, key C: from her, focus above her feet (or her hand), how far, how high.
const VIEWS: Array[Dictionary] = [
	{"distance": 6.0, "pitch": 50.0, "focus": Vector3(-0.5, 1.2, 0.0), "name": "ближе"},
	{"distance": 3.6, "pitch": 28.0, "focus": Vector3(0.0, 2.45, 0.0), "name": "голова крупно"},
	{"distance": 24.0, "pitch": 55.0, "focus": Vector3.ZERO, "name": "как в игре"},
	{"distance": 1.8, "pitch": 35.0, "focus": Vector3.ZERO, "name": "правая рука", "hand": &"hand"},
	{"distance": 1.8, "pitch": 35.0, "focus": Vector3.ZERO, "name": "левая рука", "hand": &"left_hand"},
	{"distance": 4.2, "pitch": 35.0, "focus": Vector3(0.0, 1.9, 0.0), "name": "спина", "behind": true},
]

var _boss: Boss
## What she looks at: in front of her, towards the camera.
var _target: Node3D
var _camera: Camera3D
var _caption: Label
var _subcaption: Label
var _steps: Array[Dictionary] = []
var _step: int = -1
var _step_time: float = 0.0
var _paused: bool = false
var _slow: bool = false
var _view: int = 0
var _yaw: float = 0.0
var _zoom: float = 1.0
var _orbit: bool = false
var _shots_dir: String = ""
var _shot_times: Array = []
var _shot_count: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("shots="):
			_shots_dir = argument.trim_prefix("shots=")
			DirAccess.make_dir_recursive_absolute(_shots_dir)
	for knob in HOLD_KNOBS:
		Tuning.add_modifier(SOURCE, knob, Tuning.Op.SET, HOLD)
	_build_world()
	_build_hero()
	_build_steps()
	_next_step()


func _exit_tree() -> void:
	Tuning.remove_modifiers(SOURCE)
	Engine.time_scale = 1.0


func _build_world() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.04, 0.04, 0.06)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.45, 0.48, 0.58)
	environment.ambient_light_energy = 0.3
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-58.0, 35.0, 0.0)
	sun.light_color = Color(1.0, 0.88, 0.72)
	sun.light_energy = 0.95
	sun.shadow_enabled = true
	add_child(sun)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0.0, 5.0, 1.0)
	lamp.light_color = Color(1.0, 0.8, 0.55)
	lamp.light_energy = 1.2
	lamp.omni_range = 11.0
	add_child(lamp)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(22.0, 22.0)
	var floor_material := StandardMaterial3D.new()
	floor_material.albedo_color = Color(0.2, 0.22, 0.27)
	floor_material.roughness = 0.9
	plane.material = floor_material
	floor_mesh.mesh = plane
	add_child(floor_mesh)
	_target = Node3D.new()
	_target.name = "Target"
	_target.position = Vector3(0.0, 0.0, 6.0)
	add_child(_target)
	_camera = Camera3D.new()
	_camera.fov = CAMERA_FOV
	_camera.far = 200.0
	add_child(_camera)
	_camera.current = true
	var layer := CanvasLayer.new()
	add_child(layer)
	_caption = _label(layer, Vector2(30.0, 24.0), 44)
	_subcaption = _label(layer, Vector2(32.0, 84.0), 28)
	var help := _label(layer, Vector2(32.0, 0.0), 17)
	help.text = "Пробел — пауза · → — следующий шаг · C — камера: ближе / голова крупно / как в игре / правая рука / левая рука / спина · мышь — крутить, колесо — ближе · R — вращение · S — замедление ×4 · P — кадр · Esc — выход"
	help.anchor_top = 1.0
	help.anchor_bottom = 1.0
	help.offset_top = -44.0


func _label(parent: Node, at: Vector2, size: int) -> Label:
	var label := Label.new()
	label.position = at
	label.add_theme_font_size_override(&"font_size", size)
	label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	label.add_theme_constant_override(&"outline_size", 6)
	parent.add_child(label)
	return label


## A fresh boss in the middle (the finale ends her: a new one each round).
func _build_boss() -> void:
	if is_instance_valid(_boss):
		_boss.queue_free()
	_boss = BOSS_SCENE.instantiate() as Boss
	_boss.setup(_target, null)
	add_child(_boss)
	_boss.global_position = Vector3.ZERO


func _build_hero() -> void:
	var hero := ArtGlb.load_glb(ArtGlb.asset_path(HERO_GLB))
	if hero == null:
		return
	var holder := Node3D.new()
	add_child(holder)
	holder.add_child(hero)
	holder.scale = Vector3.ONE * (HERO_HEIGHT / maxf(ArtGlb.bounds(hero).size.y, 0.01))
	holder.position = Vector3(-3.2, 0.0, 1.2)
	holder.rotation_degrees.y = 70.0
	ArtToon.attach(hero)
	var players := hero.find_children("*", "AnimationPlayer", true, false)
	if not players.is_empty():
		var hero_player := players[0] as AnimationPlayer
		var names := hero_player.get_animation_list()
		if not names.is_empty():
			hero_player.play(names[0])
			hero_player.seek(0.0, true)
			hero_player.pause()


## One round: the three personas, each stands, walks and does her blows; the
## cleaner is hit and shocked; a change between them; the finale.
func _build_steps() -> void:
	for i in ORDER.size():
		var face := ORDER[i]
		_steps.append({"kind": "rest", "face": face, "sec": 1.6, "text": "покой", "shots": [0.8]})
		_steps.append({"kind": "walk", "face": face, "sec": 2.4, "text": "тяжёлый шаг", "shots": [1.0]})
		for blow: Array in BLOWS[face]:
			_steps.append({"kind": "blow", "face": face, "blow": blow[0], "sec": 0.0, "text": blow[1], "shots": [0.35, 0.65]})
		if face == Boss.CLEANER:
			_steps.append({"kind": "hit", "face": face, "sec": 0.0, "text": "удар по ней", "shots": [0.4]})
			_steps.append({"kind": "shock", "face": face, "sec": Boss.SHOCK_SEC + 0.7, "text": "оглушена: аугментацию бьёт током", "shots": [0.2, 0.4, 0.6, 0.8]})
		if i < ORDER.size() - 1:
			_steps.append({"kind": "switch", "face": face, "to": ORDER[i + 1], "sec": 0.0,
				"shots": [0.15, 0.5, 0.75, 0.95, 1.1, 1.25, 1.6]})
	_steps.append({"kind": "finale", "face": ORDER[-1], "sec": 0.0, "shots": [0.3, 0.9, 1.3, 2.2, 3.4]})


func _next_step() -> void:
	_step += 1
	if _step >= _steps.size():
		if not _shots_dir.is_empty():
			get_tree().quit()
			return
		_step = 0
	if _step == 0 or not is_instance_valid(_boss) or _boss.is_falling():
		_build_boss()
	_step_time = 0.0
	var step := _steps[_step]
	if not _shots_dir.is_empty():
		var kind := String(step["kind"])
		_view = 1 if kind in ["switch", "finale"] else (3 if kind in ["rest", "shock"] else 0)
		_yaw = 0.0
		_zoom = 1.0
	_shot_times = (step.get("shots", []) as Array).duplicate()
	var face: StringName = step["face"]
	if _boss.persona != face and step["kind"] != "switch":
		_boss.become(face)
	_boss.face(Vector3.BACK)
	var look := _boss.look
	_caption.text = "%s — %s" % [Strings.of(Boss.TITLES[face]), WEAPON_NAMES[face]]
	_subcaption.text = String(step.get("text", ""))
	match String(step["kind"]):
		"walk":
			if look != null:
				# Rules §8г.22: her persona's own walk (BossLook.set_persona), the
				# old one only for a model without it.
				var walk: String = look.walk_animation if look.animation_player.has_animation(look.walk_animation) else WALK_CLIP
				look.play_action(walk, float(step["sec"]))
		"blow":
			var clip: String = Boss.CLIPS[step["blow"]]
			step["sec"] = _clip_length(clip)
			if look != null:
				look.play_action(clip)
		"hit":
			step["sec"] = _clip_length(HIT_CLIP)
			if look != null:
				look.flash()
				look.play_action(HIT_CLIP)
		"shock":
			_boss.stun(1.0)
		"switch":
			var to: StringName = step["to"]
			_boss.change_now(to)
			step["sec"] = _boss.glitch_seconds() + 0.35
			_caption.text = "СМЕНА ЛИЧНОСТИ: %s → %s" % [Strings.of(Boss.TITLES[face]), Strings.of(Boss.TITLES[to])]
			_subcaption.text = "сбой: барабан дёргается, поворот на 120°, глаза, оружие за спину и в руку"
		"finale":
			_boss.fall_now()
			step["sec"] = _boss.tune(&"boss/fall_glitch") + _boss.tune(&"boss/death_sec") + 1.0
			_caption.text = "ФИНАЛ: 0 %"
			_subcaption.text = "барабан крутится без остановки, крик трёх голосов, падает на спину там, где стояла (задание 54)"
	_place_camera()


## The length of her clip `clip` (1 s without the model).
func _clip_length(clip: String) -> float:
	var look := _boss.look if is_instance_valid(_boss) else null
	if look == null or look.animation_player == null or not look.animation_player.has_animation(clip):
		return 1.0
	return look.animation_player.get_animation(clip).length


func _process(delta: float) -> void:
	if _paused:
		return
	_step_time += delta
	if _orbit:
		_yaw += 25.0 * delta / maxf(Engine.time_scale, 0.01)
	_place_camera()
	var step := _steps[_step]
	# A step's frames are shares of a clip's length (a blow, a hit, a shock), else seconds.
	if not _shot_times.is_empty():
		var by_share := String(step["kind"]) in ["blow", "hit", "shock"]
		var shot_at := float(_shot_times[0]) * (float(step["sec"]) if by_share else 1.0)
		if _step_time >= shot_at:
			_shot_times.pop_front()
			if not _shots_dir.is_empty():
				_save_shot.call_deferred()
	if _step_time >= float(step["sec"]):
		_next_step()


func _place_camera() -> void:
	var view: Dictionary = VIEWS[_view]
	var distance: float = view["distance"]
	var pitch := deg_to_rad(float(view["pitch"]))
	var base := _boss.global_position if is_instance_valid(_boss) else Vector3.ZERO
	var focus: Vector3 = base + (view["focus"] as Vector3)
	if view.has("hand") and is_instance_valid(_boss) and _boss.look != null:
		var hand := _boss.look.attachment(view["hand"])
		if hand != null:
			focus = hand.global_position
	var back := -1.0 if view.get("behind", false) else 1.0
	var offset := Vector3(0.0, sin(pitch), cos(pitch) * back) * distance * _zoom
	_camera.position = focus + Basis(Vector3.UP, deg_to_rad(_yaw)) * offset
	_camera.look_at(focus, Vector3.UP)


func _save_shot() -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var step := _steps[_step]
	image.save_png(_shots_dir.path_join("boss_%03d_%s.png" % [_shot_count, String(step["kind"])]))
	_shot_count += 1


## A frame for the author's notes: .logs/boss_view/ in the repository (not in Git).
func _save_frame_for_author() -> void:
	await RenderingServer.frame_post_draw
	var folder := ArtGlb.repo_root().path_join(".logs/boss_view")
	DirAccess.make_dir_recursive_absolute(folder)
	var path := folder.path_join("shot_%s.png" % Time.get_datetime_string_from_system().replace(":", "-"))
	get_viewport().get_texture().get_image().save_png(path)
	_subcaption.text = "кадр сохранён: " + path


func _unhandled_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null and motion.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_yaw -= motion.relative.x * 0.4
		_place_camera()
		return
	var button := event as InputEventMouseButton
	if button != null and button.pressed and button.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_zoom = clampf(_zoom * (0.9 if button.button_index == MOUSE_BUTTON_WHEEL_UP else 1.1), 0.3, 3.0)
		_place_camera()
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_SPACE:
			_paused = not _paused
			get_tree().paused = _paused
		KEY_RIGHT:
			_next_step()
		KEY_C:
			_view = (_view + 1) % VIEWS.size()
			_yaw = 0.0
			_zoom = 1.0
			_place_camera()
		KEY_S:
			_slow = not _slow
			Engine.time_scale = SLOW if _slow else 1.0
		KEY_R:
			_orbit = not _orbit
		KEY_ESCAPE:
			get_tree().quit()
		KEY_P:
			_save_frame_for_author.call_deferred()
