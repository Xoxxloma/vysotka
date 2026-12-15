## Task 28, §5: the welder on its own model (WelderLook): the model at 1.85 m, its
## body a capsule of radius 0.35 (§3); its clips borrowed onto its skeleton - the
## creep's run_fast for its run (dev1's frames: 4.8 m/s at its height, x0.93 at
## 4.5 m/s, in §8яд.6's window), rifle_aiming_idle held for its line and its
## beam; its torch: TorchTip found, a flame and a light there, a cold white-blue
## (hue ~0.6, saturation <= 0.34: §8як.14's welding arc, far from the hero's
## teal), brighter while it welds; its beam drawn from the nozzle; no primitives
## on its model. Rules §8як.14: its tanks painted light steel with red caps.
extends TestCase

const SOURCE := &"test_welder_look28"
const PLAYER_SCENE := preload("res://player/player.tscn")
const WELDER_SCENE := preload("res://enemies/welder.tscn")

var _arena: Arena
var _player: Player


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


func _begin() -> void:
	Tuning.add_modifier(SOURCE, &"player/max_hp", Tuning.Op.SET, 1000.0)
	Tuning.add_modifier(SOURCE, &"welder/first", Tuning.Op.SET, 0.3)
	var layout := RoomLayout.new()
	layout.id = &"welder_look_room"
	layout.size = Vector2(26.0, 30.0)
	layout.player_spawn = Vector2(0.0, 6.0)
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = Vector3(0.0, 0.0, 6.0)
	add_node(_player)


func _welder() -> Welder:
	var welder := WELDER_SCENE.instantiate() as Welder
	welder.setup(_player, _arena.nav)
	welder.position = Vector3(0.0, 0.0, 0.5)
	add_node(welder)
	return welder


func _look(welder: Welder) -> WelderLook:
	return welder.get_node_or_null(^"Visual/Look") as WelderLook


func test_its_model_size_clips_and_torch() -> bool:
	_begin()
	var welder := _welder()
	await frames(2)
	check(is_equal_approx(welder.body_radius, 0.35), "§3 its body's radius 0.35: %.2f" % welder.body_radius)
	var look := _look(welder)
	check(look != null, "control: WelderLook")
	if look == null:
		return true
	if not look.has_model():
		check(not ResourceLoader.exists(ArtModel.character_path(&"welder")), "the model's file is there: it loads")
		check(welder.visual.get_node_or_null(^"Torch") != null, "without its model: the primitives on the capsule")
		return true
	check(is_equal_approx(look.height, 1.85), "§3 its height 1.85 m")
	for clip_name: String in [WelderLook.RUN_CLIP, WelderLook.AIM_CLIP, WelderLook.IDLE_CLIP, WelderLook.HURT_CLIP, WelderLook.DEATH_CLIP]:
		check(look.animation_player.has_animation(look._named(clip_name)), "its clip %s on its skeleton" % clip_name)
	var rate := welder.tune(&"welder/speed") / look.natural_run_speed
	check(rate >= 0.8 and rate <= 1.4, "§8яд.6 its run at x%.2f of run_fast's pace" % rate)
	check(welder.visual.get_node_or_null(^"Torch") == null and welder.visual.get_node_or_null(^"Tank") == null, "no primitives on its model")
	check(look.torch != null, "its torch's nozzle (TorchTip) found")
	check(look.torch_light != null, "a light at the nozzle")
	if look.torch_light != null:
		var colour := look.torch_light.light_color
		check(colour.h > 0.55 and colour.h < 0.65 and colour.s <= 0.34, "§8як.14 a cold white-blue: h %.2f s %.2f" % [colour.h, colour.s])
		check(look.torch_light.light_cull_mask == RoomLook.PLAIN_LAMP_CULL, "R-76: it lights the floor, not the figures")
	return true


func test_it_aims_with_its_torch_and_beams_from_it() -> bool:
	_begin()
	var welder := _welder()
	await frames(2)
	var look := _look(welder)
	if look == null or not look.has_model():
		check(not ResourceLoader.exists(ArtModel.character_path(&"welder")), "the model's file is there: it loads")
		return true
	var waited := 0
	while not welder.is_warning() and waited < 360:
		await physics_frames(1)
		waited += 1
	check(welder.is_warning(), "control: it draws its line")
	await frames(2)
	check_eq(look.current_action(), look._named(WelderLook.AIM_CLIP), "the line: its torch held out")
	waited = 0
	while not welder.is_beaming() and waited < 120:
		await physics_frames(1)
		waited += 1
	check(welder.is_beaming(), "control: it welds")
	await frames(2)
	check(is_equal_approx(look.torch_light.light_energy, WelderLook.LIGHT_BEAM * Tuning.f(WelderLook.LIGHT_KEY, 1.0)), "welding: its torch brighter")
	check(look.torch_light.omni_range >= 2.0, "its pool on the floor as wide as row 4's (the author's choice)")
	check(welder._beam_from().distance_to(look.torch_tip()) < 0.01, "its beam drawn from the nozzle")
	return true


func test_its_tanks_light_steel_with_red_caps() -> bool:
	_begin()
	var welder := _welder()
	await frames(2)
	var look := _look(welder)
	if look == null or not look.has_model():
		check(not ResourceLoader.exists(ArtModel.character_path(&"welder")), "the model's file is there: it loads")
		return true
	var texture: Texture2D = null
	for node in look.model.find_children("Mesh_0", "MeshInstance3D", true, false):
		var toon := (node as MeshInstance3D).get_surface_override_material(0) as ShaderMaterial
		if toon != null:
			texture = toon.get_shader_parameter(&"albedo_texture") as Texture2D
	check(texture != null, "control: its body's texture")
	if texture == null:
		return true
	var image := texture.get_image()
	image.decompress()
	var light := 0
	var red := 0
	var seen := 0
	for y in range(0, image.get_height(), 8):
		for x in range(0, image.get_width(), 8):
			var c := image.get_pixel(x, y)
			seen += 1
			if c.s < 0.12 and c.v > 0.7:
				light += 1
			if (c.h < 0.03 or c.h > 0.97) and c.s > 0.6 and c.v > 0.3:
				red += 1
	check(float(light) / seen > 0.05, "§8як.14 its tanks light steel: %.1f %%" % (100.0 * light / seen))
	check(float(red) / seen > 0.005, "§8як.14 their red caps: %.2f %%" % (100.0 * red / seen))
	return true
