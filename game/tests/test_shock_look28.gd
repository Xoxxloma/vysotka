## Task 28, §5: the shock worker on its own model (ShockLook): the model loaded at
## 1.85 m; its clips borrowed onto its skeleton - running_lean for its run (dev1's
## frames), lead_jab_long for its blow struck with its right hand (the
## piston; mirrored if the clip's is the left), the loader's «stunned» for a stun
## held at its lowest, the hero's idle_fight, hurt_body, death_knee; the creep's
## states drive its actions. Rules §8як.14: its pack painted pure yellow (hue
## 0.155-0.175) and its toon keeping that yellow whole by shock/yellow_hold
## (1 by default; 0 the plain toon), no other material holding it.
extends TestCase

const SOURCE := &"test_shock_look28"
const PLAYER_SCENE := preload("res://player/player.tscn")
const SHOCK_SCENE := preload("res://enemies/shock.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")

var _arena: Arena
var _player: Player


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


func _begin() -> void:
	Tuning.add_modifier(SOURCE, &"player/max_hp", Tuning.Op.SET, 1000.0)
	var layout := RoomLayout.new()
	layout.id = &"shock_look_room"
	layout.size = Vector2(26.0, 30.0)
	layout.player_spawn = Vector2(0.0, 6.0)
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = Vector3(0.0, 0.0, 6.0)
	add_node(_player)


func _shock(at: Vector3 = Vector3(0.0, 0.0, -3.0)) -> Shock:
	var shock := SHOCK_SCENE.instantiate() as Shock
	shock.setup(_player, _arena.nav)
	shock.position = at
	add_node(shock)
	return shock


func _look(enemy: Node) -> ShockLook:
	return enemy.get_node_or_null(^"Visual/Look") as ShockLook


func _toons(look: ShockLook) -> Array[ShaderMaterial]:
	var out: Array[ShaderMaterial] = []
	for node in look.model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		for surface in mesh.get_surface_override_material_count():
			var toon := mesh.get_surface_override_material(surface) as ShaderMaterial
			if toon != null and toon.shader == ArtToon.TOON_SHADER:
				out.append(toon)
	return out


func test_its_model_and_clips() -> bool:
	_begin()
	var shock := _shock()
	await frames(2)
	var look := _look(shock)
	check(look != null, "control: ShockLook")
	if look == null:
		return true
	if not look.has_model():
		# A clone without LFS has no model to load; with the file there it must.
		check(not ResourceLoader.exists(ArtModel.character_path(&"shock")), "the model's file is there: it loads")
		return true
	check(is_equal_approx(look.height, 1.85), "§3 its height 1.85 m: %.2f" % look.height)
	for clip_name: String in [ShockLook.RUN_CLIP, ShockLook.JAB_CLIP, ShockLook.FALL_CLIP, ShockLook.IDLE_CLIP, ShockLook.HURT_CLIP, ShockLook.DEATH_CLIP]:
		check(look.animation_player.has_animation(look._named(clip_name)), "its clip %s on its skeleton" % clip_name)
	check_eq(look.run_animation, look._named(ShockLook.RUN_CLIP), "it runs on running_lean")
	check(look.natural_run_speed > 3.0, "its run's own speed: %.2f m/s" % look.natural_run_speed)
	check(look.jab_blow > 0.0, "the jab's blow found: %.2f s" % look.jab_blow)
	check(look.fall_down > 0.0, "the fall's lowest found: %.2f s" % look.fall_down)
	# Its blow struck with the piston: the right hand furthest out at the blow.
	var jab := look.animation_player.get_animation(look._named(ShockLook.JAB_CLIP))
	check(look._reach(jab, ShockLook.HANDS[1]) > look._reach(jab, ShockLook.HANDS[0]), "the jab struck by its right hand (the piston)")
	return true


func test_the_creep_s_states_play_its_actions() -> bool:
	_begin()
	var shock := _shock(Vector3(0.0, 0.0, 3.4))
	await frames(2)
	var look := _look(shock)
	if look == null or not look.has_model():
		check(not ResourceLoader.exists(ArtModel.character_path(&"shock")), "the model's file is there: it loads")
		return true
	var waited := 0
	while shock.state != Creep.State.WINDUP and waited < 240:
		await physics_frames(1)
		waited += 1
	check(shock.state == Creep.State.WINDUP, "control: it winds up near the hero")
	await frames(2)
	check_eq(look.current_action(), look._named(ShockLook.JAB_CLIP), "the windup: its jab drawn back")
	shock.stun(1.0)
	await frames(3)
	check(look.sway.swaying and look.current_action() == "", "81.5: a stun alone - it stands and sways")
	await seconds(1.1)
	shock.apply_knockback(Vector3(8.0, 0.0, 0.0))
	shock.stun(1.0)
	await frames(3)
	check_eq(look.current_action(), look._named(ShockLook.FALL_CLIP), "knocked down: falls")
	return true


func test_its_yellow_held_by_the_knob_only_its_own() -> bool:
	_begin()
	var shock := _shock()
	var creep := CREEP_SCENE.instantiate() as Creep
	creep.setup(_player, _arena.nav)
	creep.position = Vector3(3.0, 0.0, -3.0)
	add_node(creep)
	await frames(2)
	var look := _look(shock)
	if look == null or not look.has_model():
		check(not ResourceLoader.exists(ArtModel.character_path(&"shock")), "the model's file is there: it loads")
		return true
	var toons := _toons(look)
	check(not toons.is_empty(), "control: its toon materials")
	for toon in toons:
		check(is_equal_approx(float(toon.get_shader_parameter(&"yellow_hold")), 1.0), "§8як.14 its toon holds the yellow")
	Tuning.add_modifier(SOURCE, ShockLook.YELLOW_KEY, Tuning.Op.SET, 0.0)
	await frames(1)
	for toon in toons:
		check(is_equal_approx(float(toon.get_shader_parameter(&"yellow_hold")), 0.0), "shock/yellow_hold 0: the plain toon")
	# The creep's toon never holds it.
	for node in creep.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		for surface in mesh.get_surface_override_material_count():
			var toon := mesh.get_surface_override_material(surface) as ShaderMaterial
			if toon != null and toon.shader == ArtToon.TOON_SHADER:
				var held: Variant = toon.get_shader_parameter(&"yellow_hold")
				check(held == null or is_zero_approx(float(held)), "§8як.14 the creep's toon: no yellow held")
	# Its paint: a pure yellow patch (the pack) in its base colour.
	var texture := toons[0].get_shader_parameter(&"albedo_texture") as Texture2D
	check(texture != null, "control: its texture")
	if texture != null:
		var image := texture.get_image()
		image.decompress()
		var yellow := 0
		var seen := 0
		for y in range(0, image.get_height(), 8):
			for x in range(0, image.get_width(), 8):
				var c := image.get_pixel(x, y)
				seen += 1
				if c.h >= 0.155 and c.h <= 0.175 and c.s > 0.6 and c.v > 0.25:
					yellow += 1
		check(float(yellow) / seen > 0.03, "§8як.14 its pack painted pure yellow: %.1f %% of its texture" % (100.0 * yellow / seen))
	return true
