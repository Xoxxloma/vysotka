## Rules §8яо.2 (task 34.2): «Четвёртое измерение» - the active chamber's shot.
## For `slowtime/sec` (1 / 1.25 / 1.5 s by its level, task 70.2) the world runs
## `slowtime/slow` (80 / 90 / 95 %) slower (WorldTime: the enemies, their shots and
## beams, the hazards, the lifts, the waves; task 64.8 with 70.2: with a boss in the
## room the whole of it `slowtime/boss_share` 0.5 of that, this node's grey and
## muffle too, WorldTime.begin); the hero,
## his blows and his shots as ever. This node runs the world's clock in the hero's time and, meanwhile:
## - the world's particles slowed (their speed_scale), new ones too;
## - the world's loose bodies (WorldTime.BODIES: the kamikaze's wreck) slowed -
##   their speeds, gravity and damping - their settle timers stopped; back after;
## - the world grey, the hero in his colour (no violet - that is psychosis): his
##   toon writes his stencil mark (HeroLook.MASK_REF 2) in the opaque pass while
##   it lasts (a copy of the toon shader, swapped back after), and a full-screen
##   quad, the first of the transparent pass, greys every pixel not his - the
##   telegraphs, puddles, x-rays and lines drawn after it keep their colours;
## - the sound muffled (AudioBuses.slowtime_muffle).
## A second shot renews it. One node a room, under its arena (gone with it),
## dormant between shots: task 35 (the author's drop on task-34 - each shot
## compiled the grey's shader anew, the first the hero's too: 58-117 ms, then
## 16-27 ms) - drum/slowtime_watch.gd warms it at a room's start with the chamber
## in the drum: its shaders drawn once (the hero's marking toon, the grey at
## amount 0: unseen), the world's particles listed as they come; a shot then
## only switches it on, its end off.
extends Node

const SELF := preload("res://drum/slowtime.gd")
const GROUP := &"slowtime"
const FADE_SEC := 0.15
const GREY := 0.92
## The first of the transparent pass (Godot sorts it by priority, then far to near).
const QUAD_PRIORITY := -128
## Task 35: the frames the warm-up draws the hero's marking toon and the grey.
const WARM_FRAMES := 2
## Task 35: the screen's copy without its mip chain (filter_linear: no blur pass a frame).
const QUAD_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
stencil_mode read, compare_not_equal, 2;
uniform sampler2D screen : hint_screen_texture, filter_linear;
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
## The world's particle systems listed at most before the freed ones are dropped.
const PARTICLES_PRUNE := 256

static var _hero_shader: Shader = null
static var _quad_shader: Shader = null

var _hero: Node3D
var _quad: MeshInstance3D
var _quad_material: ShaderMaterial
var _fade: float = 0.0
## On: the world slow now; ending: its grey fading after; neither: dormant.
var _on: bool = false
var _ending: bool = false
var _warm_left: int = 0
## The hero's toon materials swapped to the marking shader, and their own.
var _swapped: Dictionary[ShaderMaterial, Shader] = {}
## The world's particle systems (not the hero's) - those slowed now keep META_SPEED.
var _particles: Array[Node] = []
var _piles: Array[Node] = []


## The shot: the world slowed by `hero`'s «Четвёртое измерение» (a second one
## renews the one on). The room's node (made now if not warm yet).
static func start(hero: Node3D) -> Node:
	var node := _node_for(hero)
	if node != null:
		node.shoot()
	return node


## Task 35: the room's node made now, dormant - its shaders drawn once, before
## the chamber's first shot (drum/slowtime_watch.gd). The one there if made.
static func warm(hero: Node3D) -> Node:
	return _node_for(hero)


## The node of the room `hero` is in (under its arena), made if none.
static func _node_for(hero: Node3D) -> SELF:
	if hero == null or not is_instance_valid(hero) or not hero.is_inside_tree():
		return null
	var tree := hero.get_tree()
	var arena := tree.get_first_node_in_group(Groups.ARENA)
	var home: Node = arena if arena != null and not arena.is_queued_for_deletion() else hero.get_parent()
	for node in tree.get_nodes_in_group(GROUP):
		if is_instance_valid(node) and not node.is_queued_for_deletion() and node.get_parent() == home:
			return node as SELF
	var made := SELF.new(hero)
	home.add_child(made)
	return made


## The shader of the hero's toon that also marks his pixels in the stencil
## (ArtToon's, one line more): made once.
static func marking_shader() -> Shader:
	if _hero_shader == null:
		var code := ArtToon.TOON_SHADER.code
		var mode := "render_mode cull_disabled, specular_disabled;"
		_hero_shader = Shader.new()
		_hero_shader.code = code.replace(mode, mode + "\nstencil_mode write, compare_always, %d;" % HeroLook.MASK_REF) if code.contains(mode) else code
	return _hero_shader


## Task 35: the grey's shader, made once (a new one a shot compiled anew).
static func quad_shader() -> Shader:
	if _quad_shader == null:
		_quad_shader = Shader.new()
		_quad_shader.code = QUAD_SHADER
	return _quad_shader


## `hero`: whose «Четвёртое измерение» it is (he keeps his colour and pace).
func _init(hero: Node3D = null) -> void:
	_hero = hero


func _ready() -> void:
	name = "Slowtime"
	add_to_group(GROUP)
	var arena := get_parent()
	for node in arena.find_children("*", "GPUParticles3D", true, false) + arena.find_children("*", "CPUParticles3D", true, false):
		_track(node)
	get_tree().node_added.connect(_on_node_added)
	# The warm-up: its shaders and their pipelines drawn now, not at the shot.
	_build_quad()
	_mark_hero(true)
	if _quad != null:
		_quad.visible = true
	_warm_left = WARM_FRAMES


## The shot: the world slow from now - its clock, the hero's mark, the sound, the
## particles, the grey; on already, its 3 s (and the boss's 1.5) anew.
func shoot() -> void:
	WorldTime.begin(self)
	if _on:
		return
	_on = true
	_ending = false
	_warm_left = 0
	_mark_hero(true)
	AudioBuses.slowtime_muffle(true)
	# dev1's bot on task-34b (seed 691527): sparks and puffs listed live under a
	# second - the freed ones dropped before a call takes one.
	_prune_particles()
	for node in _particles:
		_slow_particles(node)
	var camera := get_viewport().get_camera_3d() if get_viewport() != null else null
	if camera != null and (_quad == null or not is_instance_valid(_quad) or _quad.get_parent() != camera):
		_build_quad()
	if _quad != null and is_instance_valid(_quad):
		_quad.visible = true


func _physics_process(delta: float) -> void:
	if not _on:
		return
	WorldTime.tick(delta)
	for pile in get_tree().get_nodes_in_group(WorldTime.BODIES):
		if not pile.has_meta(META_BODY):
			_slow_pile(pile, true)
	if WorldTime.left() <= 0.0:
		_on = false
		_ending = true
		WorldTime.end()
		_restore()


func _process(delta: float) -> void:
	if _warm_left > 0:
		_warm_left -= 1
		if _warm_left == 0 and not _on:
			_mark_hero(false)
			_hide_quad()
	if not _on and not _ending:
		return
	_fade = move_toward(_fade, 1.0 if _on else 0.0, delta / FADE_SEC)
	if _quad_material != null:
		_quad_material.set_shader_parameter(&"amount", _fade)
	if _ending and _fade <= 0.0:
		_ending = false
		_hide_quad()


func _exit_tree() -> void:
	if _on:
		_on = false
		WorldTime.end()
		_restore()
	elif _warm_left > 0:
		_mark_hero(false)
	if get_tree() != null and get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.disconnect(_on_node_added)
	if is_instance_valid(_quad):
		_quad.queue_free()


## The world as it was: its particles, its loose bodies, the hero's toon, the sound.
func _restore() -> void:
	_prune_particles()
	for node in _particles:
		if is_instance_valid(node) and node.has_meta(META_SPEED):
			_set_speed(node, float(node.get_meta(META_SPEED)))
			node.remove_meta(META_SPEED)
	for pile in _piles:
		if is_instance_valid(pile):
			_slow_pile(pile, false)
	_piles.clear()
	_mark_hero(false)
	AudioBuses.slowtime_muffle(false)


func _hide_quad() -> void:
	if _quad != null and is_instance_valid(_quad):
		_quad.visible = false


func _on_node_added(node: Node) -> void:
	if node is GPUParticles3D or node is CPUParticles3D:
		_track.call_deferred(node)


## A particle system of the world listed (the hero's own never); slowed if on.
## Untyped: listed deferred, it may be freed by then (a spark of a frame).
func _track(found: Variant) -> void:
	if not is_instance_valid(found):
		return
	var node := found as Node
	if node == null or (_hero != null and is_instance_valid(_hero) and _hero.is_ancestor_of(node)) or _particles.has(node):
		return
	if _particles.size() >= PARTICLES_PRUNE:
		_prune_particles()
	_particles.append(node)
	if _on:
		_slow_particles(node)


## The freed ones out of the list.
func _prune_particles() -> void:
	_particles.assign(_particles.filter(func(old: Variant) -> bool: return is_instance_valid(old)))


## A particle system of the world at the world's pace (untyped: a freed one is let be).
func _slow_particles(found: Variant) -> void:
	if not is_instance_valid(found):
		return
	var node := found as Node
	if node == null or node.has_meta(META_SPEED):
		return
	node.set_meta(META_SPEED, _speed_of(node))
	_set_speed(node, _speed_of(node) * WorldTime.world_scale())


## A particle system's speed_scale (GPU or CPU: the only ones listed).
static func _speed_of(node: Node) -> float:
	if node is GPUParticles3D:
		return (node as GPUParticles3D).speed_scale
	if node is CPUParticles3D:
		return (node as CPUParticles3D).speed_scale
	return 0.0


static func _set_speed(node: Node, speed: float) -> void:
	if node is GPUParticles3D:
		(node as GPUParticles3D).speed_scale = speed
	elif node is CPUParticles3D:
		(node as CPUParticles3D).speed_scale = speed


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
	if _quad != null and is_instance_valid(_quad):
		_quad.get_parent().remove_child(_quad)
		_quad.queue_free()
	_quad_material = ShaderMaterial.new()
	_quad_material.shader = quad_shader()
	_quad_material.set_shader_parameter(&"amount", _fade)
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


## What it shows now (tests): {grey (0-1), marked (the hero's toon materials
## marking), on (the world slow), quad (the grey's node shown)}.
func shown() -> Dictionary:
	return {"grey": _fade, "marked": _swapped.size(), "on": _on, "quad": _quad != null and is_instance_valid(_quad) and _quad.visible}
