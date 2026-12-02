## Rules §8в.16г, the eye's pass before the playtest (game-developer, 819f32d):
## the blindness 0.85 dark with the hero showing through; the fists' halo of
## 0.35 m flaring as the drum is charged, the steel's lighter; the screen's
## stripes at 70+ half as thick and the glitches halved in the boss's room;
## the line of a shot off the boss's name. (Phase 3 after the first turn of
## phase 2: test_boss.)
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const BOSS_SCENE := preload("res://enemies/boss.tscn")
const SOURCE := &"test_eye_pass"

var _player: Player
var _camera: Camera3D


func cleanup() -> void:
	super.cleanup()
	Tuning.remove_modifiers(SOURCE)
	Tuning.set_value(&"drum/preset", 1.0)
	DrumController.numbers_of = -99


## The hero at the origin, a camera over him looking down as the game's does.
func _scene() -> void:
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_camera = Camera3D.new()
	add_node(_camera)
	_camera.global_position = Vector3(0.0, 18.0, 12.0)
	_camera.look_at(Vector3.ZERO)
	_camera.make_current()
	await physics_frames(2)


func test_the_blindness_dark_with_the_hero_through() -> bool:
	await _scene()
	var layer := CanvasLayer.new()
	add_node(layer)
	var overlay := BlindOverlay.new()
	layer.add_child(overlay)
	await frames(2)
	check_near(Tuning.f(BlindOverlay.ALPHA_KEY, -1.0), 0.85, "§8в.16г glitch/blind_alpha 0.85", 0.0001)
	overlay.blind(1.0)
	await frames(2)
	check(overlay.visible, "dark")
	check_near(overlay.color.a, 0.85, "0.85 dark, not near black", 0.001)
	check(overlay.color.h >= 0.68 and overlay.color.h <= 0.9, "still the violet of a glitch")
	var hole := overlay.hole()
	var hero_on := _camera.unproject_position(_player.global_position + Vector3.UP * 0.8)
	var scale := overlay.size / overlay.get_viewport().get_visible_rect().size
	check((hole["at"] as Vector2).distance_to(hero_on * scale) < 2.0, "§8в.16г the hole over the hero: %s / %s" % [hole["at"], hero_on * scale])
	check(float(hole["radius"]) > 10.0, "a hole of %.0f px: he and his spot show" % float(hole["radius"]))
	_player.global_position = Vector3(3.0, 0.0, 1.0)
	await frames(2)
	var moved := overlay.hole()
	check((moved["at"] as Vector2).distance_to(hole["at"]) > 10.0, "it follows him")
	return true


func test_the_fists_halo_and_its_flare() -> bool:
	Tuning.set_value(&"drum/enabled", 1.0)
	Tuning.set_value(&"drum/preset", 7.0)
	DrumController.numbers_of = -99
	Tuning.add_modifier(SOURCE, &"run/rewards", Tuning.Op.SET, 1.0)
	await _scene()
	var holder := Node.new()
	add_node(holder)
	var rig := Stage.add_drum(holder, _player)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	rig.drum.setup(rng)
	rig.drum.combat_active = true
	await frames(3)
	var halos := rig.loop.halos()
	check_eq(halos.size(), 2, "a halo round each fist")
	for halo in halos:
		var quad := halo.mesh as QuadMesh
		check_near(quad.size.x * 0.5, DrumLoop.HALO_RADIUS, "§8в.16г a halo of 0.35 m", 0.001)
		check(quad.material is StandardMaterial3D and (quad.material as StandardMaterial3D).billboard_mode == BaseMaterial3D.BILLBOARD_ENABLED, "facing the camera")
	check_near(DrumLoop.HALO_RADIUS, 0.35, "the rule's 0.35 m", 0.0001)
	rig.drum.strike_shot()
	await frames(1)
	check(not rig.loop.is_flaring(), "control: charging")
	rig.drum.advance(rig.drum.cooldown_left() + 0.01)
	await frames(1)
	check(rig.loop.is_flaring(), "§8в.16г charged: the halo flares with «барабан готов»")
	check(halos[0].scale.x > 1.3, "bigger: %.2f" % halos[0].scale.x)
	await frames(30)
	check(not rig.loop.is_flaring() and is_equal_approx(halos[0].scale.x, 1.0), "and settles")
	return true


func test_the_stripes_thinner_and_halved_at_the_boss() -> bool:
	check_near(PsychosisLoop.STRIPE_HEIGHT[2], 13.0, "§8в.16г 70+: half as thick (26 -> 13 px)", 0.001)
	check(PsychosisLoop.STRIPE_HEIGHT[2] > PsychosisLoop.STRIPE_HEIGHT[1], "still more than at 40+")
	var psychosis := PsychosisLoop.new()
	add_node(psychosis)
	await frames(1)
	var knob := psychosis.tune(&"psychosis/screen_glitch")
	check_near(psychosis.strength(), knob, "no boss: the knob", 0.0001)
	var boss := BOSS_SCENE.instantiate() as Boss
	add_node(boss)
	await frames(1)
	check_near(psychosis.strength(), knob * PsychosisLoop.BOSS_ROOM_SCALE, "§8в.16г the boss's room: x0.5", 0.0001)
	check_near(PsychosisLoop.BOSS_ROOM_SCALE, 0.5, "the rule's half", 0.0001)
	return true


func test_the_line_of_a_shot_off_the_boss_s_name() -> bool:
	await _scene()
	var layer := CanvasLayer.new()
	add_node(layer)
	var caption := ShotCaption.new()
	layer.add_child(caption)
	await frames(1)
	caption.show_caption("ВОЛНА", &"module")
	await frames(1)
	check_near(caption.height_share(), ShotCaption.HEIGHT_SHARE, "no boss: where it was", 0.0001)
	var boss := BOSS_SCENE.instantiate() as Boss
	boss.position = Vector3(0.0, 0.0, -4.0)
	add_node(boss)
	await frames(2)
	var name_at := caption.boss_name_share()
	check(name_at >= 0.0 and name_at < 0.5, "control: her name in the upper half: %.2f" % name_at)
	caption.show_caption("ВОЛНА", &"module")
	await frames(1)
	var share := caption.height_share()
	check(absf(share - name_at) >= ShotCaption.KEEP_OFF, "§8в.16г the line off her name: %.2f / %.2f" % [share, name_at])
	var hero := caption.hero_share()
	check(hero < 0.0 or absf(share - hero) >= ShotCaption.KEEP_OFF, "and off the hero: %.2f / %.2f" % [share, hero])
	check(ShotCaption.PLACES.has(share), "one of its places")
	var label := caption.get_label()
	check(absf((label.position.y + label.size.y * 0.5) / caption.size.y - share) < 0.01, "laid out there")
	boss.global_position = Vector3(0.0, 0.0, 60.0)
	await frames(2)
	check_near(caption.height_share(), ShotCaption.HEIGHT_SHARE, "her off the screen: back where it was", 0.0001)
	return true
