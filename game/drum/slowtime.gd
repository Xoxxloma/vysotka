## Rules §8яо.2 (task 34.2): «Четвёртое измерение» - the active chamber's shot.
## For `slowtime/sec` 3 s the world runs `slowtime/slow` 95 % slower
## (WorldTime: the enemies, their shots and beams, the hazards, the lifts, the
## waves; a boss `slowtime/boss_sec` 1.5 s); the hero, his blows and his shots as
## ever. This node runs the world's clock in the hero's time and, meanwhile:
## - the world's particles slowed (their speed_scale), new ones too;
## - the world's loose bodies (WorldTime.BODIES: the kamikaze's wreck) slowed -
##   their speeds, gravity and damping - their settle timers stopped; back after;
## - the world grey, the hero in his colour (no violet - that is psychosis): his
##   toon writes his stencil mark (HeroLook.MASK_REF 2) in the opaque pass while
##   it lasts (a copy of the toon shader, swapped back after), and a full-screen
##   quad, the first of the transparent pass, greys every pixel not his - the
##   telegraphs, puddles, x-rays and lines drawn after it keep their colours;
## - the sound muffled (AudioBuses.slowtime_muffle).
## A second shot renews it. Under the room's arena: gone with it.
extends Node

const GROUP := &"slowtime"
const FADE_SEC := 0.15
const GREY := 0.92
## The first of the transparent pass (Godot sorts it by priority, then far to near).
const QUAD_PRIORITY := -128
const QUAD_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
stencil_mode read, compare_not_equal, 2;
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap;
uniform float amount = 0.0;
uniform float dim = 0.92;
void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}
void fragment() {
	vec3 seen = texture(screen, SCREEN_UV).rgb;
	float grey = dot(seen, vec3(0.299, 0.587, 0.114));
	ALBEDO = mix(seen, vec3(grey) * dim, amount);
	ALPHA = 1.0;
}
"""
const META_SPEED := &"slowtime_speed"
const META_BODY := &"slowtime_body"

static var _hero_shader: Shader = null

var _hero: Node3D
var _quad: MeshInstance3D
var _quad_material: ShaderMaterial
var _fade: float = 0.0
var _ending: bool = false
## The hero's toon materials swapped to the marking shader, and their own.
var _swapped: Dictionary[ShaderMaterial, Shader] = {}
var _particles: Array[Node] = []
var _piles: Array[Node] = []


## The shot: the world slowed by `hero`'s «Четвёртое измерение» (a second one
## renews the one on). The node, under the room's arena.
static func start(hero: Node3D) -> Node:
	if hero == null or not hero.is_inside_tree():
		return null
	var tree := hero.get_tree()
	var on := tree.get_first_node_in_group(GROUP)
	if on != null and is_instance_valid(on) and not on.is_queued_for_deletion():
		on.call(&"renew")
		return on
	var node: Node = (load("res://drum/slowtime.gd") as GDScript).new()
	node.set(&"_hero", hero)
	var arena := tree.get_first_node_in_group(Arena.GROUP)
	(arena if arena != null else hero.get_parent()).add_child(node)
	return node


## The shader of the hero's toon that also marks his pixels in the stencil
## (ArtToon's, one line more): made once.
static func marking_shader() -> Shader:
	if _hero_shader == null:
		var code := ArtToon.TOON_SHADER.code
		var mode := "render_mode cull_disabled, specular_disabled;"
		_hero_shader = Shader.new()
		_hero_shader.code = code.replace(mode, mode + "\nstencil_mode write, compare_always, %d;" % HeroLook.MASK_REF) if code.contains(mode) else code
	return _hero_shader


func _ready() -> void:
	name = "Slowtime"
	add_to_group(GROUP)
	_build_quad()
	_apply()


## The world slowed from now: its clock, the hero's mark, the sound, the particles.
func _apply() -> void:
	WorldTime.begin(self)
	_mark_hero(true)
	AudioBuses.slowtime_muffle(true)
	var arena := get_parent()
	for node in arena.find_children("*", "GPUParticles3D", true, false) + arena.find_children("*", "CPUParticles3D", true, false):
		_slow_particles(node)
	if not get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.connect(_on_node_added)


## A second shot while it lasts (or as its grey fades): its 3 s (and the
## boss's 1.5) from now.
func renew() -> void:
	if _ending:
		_ending = false
		_apply()
	else:
		WorldTime.begin(self)


func _physics_process(delta: float) -> void:
	if _ending:
		return
	WorldTime.tick(delta)
	for pile in get_tree().get_nodes_in_group(WorldTime.BODIES):
		if not pile.has_meta(META_BODY):
			_slow_pile(pile, true)
	if WorldTime.left() <= 0.0:
		_ending = true
		WorldTime.end()
		_restore()


func _process(delta: float) -> void:
	_fade = move_toward(_fade, 0.0 if _ending else 1.0, delta / FADE_SEC)
	if _quad_material != null:
		_quad_material.set_shader_parameter(&"amount", _fade)
	if _ending and _fade <= 0.0:
		queue_free()


func _exit_tree() -> void:
	if not _ending:
		WorldTime.end()
		_restore()
	if is_instance_valid(_quad):
		_quad.queue_free()


## The world as it was: its particles, its loose bodies, the hero's toon, the sound.
func _restore() -> void:
	if get_tree() != null and get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.disconnect(_on_node_added)
	for node in _particles:
		if is_instance_valid(node) and node.has_meta(META_SPEED):
			node.set(&"speed_scale", float(node.get_meta(META_SPEED)))
			node.remove_meta(META_SPEED)
	_particles.clear()
	for pile in _piles:
		if is_instance_valid(pile):
			_slow_pile(pile, false)
	_piles.clear()
	_mark_hero(false)
	AudioBuses.slowtime_muffle(false)


func _on_node_added(node: Node) -> void:
	if node is GPUParticles3D or node is CPUParticles3D:
		_slow_particles.call_deferred(node)


## A particle system of the world at the world's pace (the hero's own as ever).
func _slow_particles(node: Node) -> void:
	if not is_instance_valid(node) or node.has_meta(META_SPEED) or (_hero != null and is_instance_valid(_hero) and _hero.is_ancestor_of(node)):
		return
	node.set_meta(META_SPEED, float(node.get(&"speed_scale")))
	node.set(&"speed_scale", float(node.get(&"speed_scale")) * WorldTime.world_scale())
	_particles.append(node)


## A pile of the world's loose bodies (the kamikaze's wreck) slowed (`on`) or
## back: its bodies' speeds and damping x the world's share, their gravity x its
## square (the same fall, slower), its timers stopped.
func _slow_pile(pile: Node, on: bool) -> void:
	var share := WorldTime.world_scale() if on else float(pile.get_meta(META_BODY, 1.0))
	if not on and not pile.has_meta(META_BODY):
		return
	var k := share if on else 1.0 / maxf(share, 0.0001)
	for child in pile.get_children():
		var body := child as RigidBody3D
		if body != null and not body.freeze:
			body.linear_velocity *= k
			body.angular_velocity *= k
			body.gravity_scale *= k * k
			body.linear_damp *= k
			body.angular_damp *= k
		var timer := child as Timer
		if timer != null:
			timer.paused = on
	if on:
		pile.set_meta(META_BODY, share)
		_piles.append(pile)
	else:
		pile.remove_meta(META_BODY)


## The hero's toon materials marking his pixels (`on`) or as they were.
func _mark_hero(on: bool) -> void:
	if not on:
		for material: ShaderMaterial in _swapped:
			if is_instance_valid(material):
				material.shader = _swapped[material]
		_swapped.clear()
		return
	if _hero == null or not is_instance_valid(_hero):
		return
	for node in _hero.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null:
			continue
		for surface in mesh.mesh.get_surface_count():
			var toon := mesh.get_active_material(surface) as ShaderMaterial
			if toon != null and toon.shader == ArtToon.TOON_SHADER and not _swapped.has(toon):
				_swapped[toon] = toon.shader
				toon.shader = marking_shader()


## The grey: a quad over the whole screen under the camera.
func _build_quad() -> void:
	var camera := get_viewport().get_camera_3d() if get_viewport() != null else null
	if camera == null:
		return
	var shader := Shader.new()
	shader.code = QUAD_SHADER
	_quad_material = ShaderMaterial.new()
	_quad_material.shader = shader
	_quad_material.render_priority = QUAD_PRIORITY
	_quad_material.set_shader_parameter(&"dim", GREY)
	var plane := QuadMesh.new()
	plane.size = Vector2.ONE
	_quad = MeshInstance3D.new()
	_quad.name = "SlowtimeGrey"
	_quad.mesh = plane
	_quad.material_override = _quad_material
	_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_quad.custom_aabb = AABB(Vector3(-1000.0, -1000.0, -1000.0), Vector3(2000.0, 2000.0, 2000.0))
	_quad.position = Vector3(0.0, 0.0, -1.0)
	camera.add_child(_quad)


## What it shows now (tests): {grey (0-1), marked (the hero's toon materials marking)}.
func shown() -> Dictionary:
	return {"grey": _fade, "marked": _swapped.size()}
