## Task 80.6 (rules §8л.17; the author 20.12: «сейчас непонятно что герой умирает /
## анимация есть но надо как то это улучшить»): the moment a life is lost, before the
## revive's scene (art/revive_look.gd) and over it -
##   - the world grey, its edges darker, the hero alone in his colour: as «Четвёртое
##     измерение»'s grey (drum/slowtime.gd) - his toon writes his stencil mark
##     (HeroLook.MASK_REF) in the opaque pass while it lasts, and a full-screen quad, the
##     first of the transparent pass, greys and darkens every pixel not his (the
##     telegraphs, lines and x-rays drawn after it keep their colours). No red (the
##     enemies' and danger's), no white noise (a glitch's and psychosis'), art bible §2.
##     In over GREY_IN_SEC on the wall (the world is stopped then: PlayerRevive's freeze),
##     out from the needle to the wave on the rise - his colour back with his health;
##     `revive/grey` and `revive/vignette` its strengths (0 - none);
##   - «−1 ЖИЗНЬ» rising over his head (REVIVE_LIFE_LOST, his teal), on the wall's clock.
## The counter's flash is the HUD's (ui/lives_mark.gd). Warmed when he has a life
## (Events.lives_changed): its shaders drawn once unseen (engineering §7).
## A child of ReviveLook (its _ready). No class_name: preload("res://art/revive_moment_look.gd").
extends Node

const REVIVE := preload("res://player/player_revive.gd")
const NODE_NAME := "ReviveMoment"
## «Четвёртое измерение»'s node: its hero's marking toon shared (one shader, one compile).
const SLOWTIME_PATH := "res://drum/slowtime.gd"

const TUNING: Dictionary[StringName, float] = {
	## How grey the world goes (0 none, 1 all grey).
	&"revive/grey": 1.0,
	## How dark the screen's edges go at most (0 none).
	&"revive/vignette": 0.8,
}
## Seconds on the wall the grey comes in over.
const GREY_IN_SEC := 0.12
## The grey's brightness (slowtime's 0.92: here a touch darker).
const DIM := 0.85
## The first of the transparent pass (as slowtime's grey).
const QUAD_PRIORITY := -128
const WARM_FRAMES := 2
const QUAD_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
stencil_mode read, compare_not_equal, 2;
uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform float amount = 0.0;
uniform float grey = 1.0;
uniform float dim = 0.85;
uniform float vignette = 0.8;
void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}
void fragment() {
	vec3 seen = texture(screen, SCREEN_UV).rgb;
	float luma = dot(seen, vec3(0.299, 0.587, 0.114));
	vec3 col = mix(seen, vec3(luma) * dim, amount * grey);
	vec2 off = (SCREEN_UV - 0.5) * vec2(1.0, 0.75);
	float edge = smoothstep(0.12, 0.6, length(off));
	ALBEDO = col * (1.0 - edge * vignette * amount);
	ALPHA = 1.0;
}
"""
## «−1 ЖИЗНЬ»: over his head this high, rising this much over its seconds (on the
## wall), faded over the last FADE of them.
const POP_KEY := &"REVIVE_LIFE_LOST"
const POP_HEIGHT := 3.1
const POP_RISE := 0.6
const POP_SEC := 1.4
const POP_FADE := 0.4
const POP_FONT := 64
const POP_OUTLINE := 16

static var _quad_shader: Shader

## HeroLook (typed by its base).
var look: CharacterVisual
var _quad: MeshInstance3D
var _material: ShaderMaterial
var _pop: Label3D
var _pop_left: float = 0.0
var _seen: int = 0
## Seconds on the wall since the scene began.
var _since: float = 0.0
var _amount: float = 0.0
var _warm_left: int = 0
## The hero's toon materials swapped to the marking shader, and their own.
var _swapped: Dictionary[ShaderMaterial, Shader] = {}
var _marking: bool = false
## What was shown so far (tests): the lines popped.
var popped: Array[String] = []


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


func _ready() -> void:
	name = NODE_NAME
	for key: StringName in TUNING:
		tuned(key)
	var player := _player()
	if player != null:
		_seen = player.revive.scenes
	_pop = _make_pop()
	add_child(_pop)
	Events.lives_changed.connect(_on_lives_changed)


func _exit_tree() -> void:
	_mark_hero(false)
	if is_instance_valid(_quad):
		_quad.queue_free()


func _process(delta: float) -> void:
	var real := delta / maxf(Engine.time_scale, 0.0001)
	_tick_pop(real)
	var player := _player()
	if player == null:
		return
	var revive := player.revive
	if revive.scenes != _seen:
		_seen = revive.scenes
		_since = 0.0
		_show_pop(player)
	_since += real
	_amount = _wanted(revive)
	if _amount > 0.0:
		_show(true)
		if is_instance_valid(_quad):
			_material.set_shader_parameter(&"amount", _amount)
	elif _warm_left > 0:
		_warm_left -= 1
		if _warm_left == 0:
			_show(false)
	elif _quad_shown():
		_show(false)


## The grey's share now: in over GREY_IN_SEC on the wall, out from the needle to the wave.
func _wanted(revive: REVIVE) -> float:
	if not revive.is_playing():
		return 0.0
	var at := revive.elapsed()
	var fall := REVIVE.seconds(&"revive/fall_sec")
	var shot := REVIVE.seconds(&"revive/shot_sec")
	var rise := REVIVE.seconds(&"revive/rise_sec")
	var out_from := fall + shot * REVIVE.share(&"revive/shot_at")
	var out_to := fall + shot + rise * REVIVE.share(&"revive/wave_at")
	var come := clampf(_since / GREY_IN_SEC, 0.0, 1.0)
	var go := 1.0 - smoothstep(out_from, maxf(out_to, out_from + 0.001), at)
	return minf(come, go)


## The grey on (the quad shown, his toon marking) or off.
func _show(on: bool) -> void:
	if on and (_quad == null or not is_instance_valid(_quad) or _quad.get_parent() != _camera()):
		_build_quad()
	if is_instance_valid(_quad):
		_quad.visible = on
		_material.set_shader_parameter(&"grey", maxf(tuned(&"revive/grey"), 0.0))
		_material.set_shader_parameter(&"vignette", maxf(tuned(&"revive/vignette"), 0.0))
		if not on:
			_material.set_shader_parameter(&"amount", 0.0)
	_mark_hero(on and is_instance_valid(_quad))


func _quad_shown() -> bool:
	return is_instance_valid(_quad) and _quad.visible


## A life given: the grey's shaders drawn once, unseen (amount 0), for WARM_FRAMES.
func _on_lives_changed(count: int) -> void:
	var player := _player()
	if count <= 0 or not is_inside_tree() or (player != null and player.revive.is_playing()):
		return
	_show(true)
	if is_instance_valid(_material):
		_material.set_shader_parameter(&"amount", 0.0)
	_warm_left = WARM_FRAMES


func _player() -> Player:
	return look.host as Player if look != null else null


func _camera() -> Camera3D:
	return get_viewport().get_camera_3d() if is_inside_tree() and get_viewport() != null else null


static func quad_shader() -> Shader:
	if _quad_shader == null:
		_quad_shader = Shader.new()
		_quad_shader.code = QUAD_SHADER
	return _quad_shader


## The grey: a quad over the whole screen under the camera.
func _build_quad() -> void:
	var camera := _camera()
	if camera == null:
		return
	if is_instance_valid(_quad):
		_quad.queue_free()
	_material = ShaderMaterial.new()
	_material.shader = quad_shader()
	_material.render_priority = QUAD_PRIORITY
	_material.set_shader_parameter(&"amount", 0.0)
	_material.set_shader_parameter(&"dim", DIM)
	var plane := QuadMesh.new()
	plane.size = Vector2.ONE
	_quad = MeshInstance3D.new()
	_quad.name = "ReviveGrey"
	_quad.mesh = plane
	_quad.material_override = _material
	_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_quad.custom_aabb = AABB(Vector3(-1000.0, -1000.0, -1000.0), Vector3(2000.0, 2000.0, 2000.0))
	_quad.position = Vector3(0.0, 0.0, -1.0)
	_quad.visible = false
	camera.add_child(_quad)


## His toon materials marking his pixels (`on`) or as they were. One already marking
## («Четвёртое измерение» on) is left to its owner.
func _mark_hero(on: bool) -> void:
	if not on:
		for material: ShaderMaterial in _swapped:
			if is_instance_valid(material):
				material.shader = _swapped[material]
		_swapped.clear()
		_marking = false
		return
	var hero := _player()
	if hero == null or _marking:
		return
	_marking = true
	var marking := (load(SLOWTIME_PATH) as GDScript).call(&"marking_shader") as Shader
	if marking == null:
		return
	for node in hero.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null:
			continue
		for surface in mesh.mesh.get_surface_count():
			var toon := mesh.get_active_material(surface) as ShaderMaterial
			if toon != null and toon.shader == ArtToon.TOON_SHADER and not _swapped.has(toon):
				_swapped[toon] = toon.shader
				toon.shader = marking


static func _make_pop() -> Label3D:
	var pop := Label3D.new()
	pop.name = "LifeLost"
	pop.top_level = true
	pop.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	pop.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	pop.no_depth_test = true
	pop.pixel_size = 0.008
	pop.font_size = POP_FONT
	pop.outline_size = POP_OUTLINE
	pop.outline_modulate = Color(0.0, 0.0, 0.0, 0.9)
	pop.modulate = Palette.HERO
	pop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pop.visible = false
	return pop


func _show_pop(player: Player) -> void:
	_pop.text = tr(POP_KEY)
	_pop.visible = true
	_pop_left = POP_SEC
	popped.append(_pop.text)
	_place_pop(player)


func _tick_pop(real: float) -> void:
	if _pop_left <= 0.0:
		return
	_pop_left = maxf(_pop_left - real, 0.0)
	_pop.modulate.a = clampf(_pop_left / POP_FADE, 0.0, 1.0)
	_pop.visible = _pop_left > 0.0
	var player := _player()
	if player != null:
		_place_pop(player)


func _place_pop(player: Player) -> void:
	var risen := POP_RISE * (1.0 - _pop_left / POP_SEC)
	_pop.global_position = player.global_position + Vector3.UP * (POP_HEIGHT + risen)


## What it shows now (tests): {grey (0-1), quad (shown), marked (his toon materials
## marking), pop (the line shown), pop_text}.
func shown() -> Dictionary:
	return {"grey": _amount, "quad": _quad_shown(), "marked": _swapped.size(), "pop": _pop.visible, "pop_text": _pop.text}
