## The dash as a vanish with a trail (rules §8г.12-13, task 12): no roll. The
## hero leans forward in one pose of his run, his silhouette crumbles into teal
## noise (scan bands torn sideways, blocks of pixels dropping out) in
## SCATTER_SEC, he crosses the dash unseen, along his way GHOSTS teal
## afterimages in that pose fade out in GHOST_FADE_SEC with a thin glowing line
## on the way; at the end a short teal flash and the same noise gathering back
## into him. Teal only: it is his colour (art bible §2).
##
## HeroLook owns it: begin() at the start of a dash, finish() at its end; the
## look moves the model and holds the pose. Every piece of it is a node under
## this one, top_level in the world, so it stays where it was left.
class_name DashVanish
extends Node3D

## Seconds of the crumbling and of the gathering back.
const SCATTER_SEC := 0.05
const GATHER_SEC := 0.07
## The afterimages: where along the dash's time each is left, how bright it
## starts (the later ones brighter: the trail fades toward where he vanished),
## how long it fades.
const GHOSTS: Array[float] = [0.0, 0.4, 0.75]
const GHOST_ALPHAS: Array[float] = [0.55, 0.75, 0.95]
const GHOST_FADE_SEC := 0.3
## The line along the way: its height, width, how long it fades after the dash.
const LINE_Y := 0.95
const LINE_WIDTH := 0.05
const LINE_FADE_SEC := 0.3
const LINE_GLOW := 2.6
## The flash of the appearance: from this size to that, in this time.
const FLASH_SEC := 0.12
const FLASH_FROM := 0.3
const FLASH_TO := 1.4
const FLASH_Y := 1.0
const FLASH_GLOW := 2.2
## The aim's arrow on the floor under him: hidden with him.
const ARROW := ^"AimPivot/FloorArrow"
## The lean of the pose: forward, radians.
const LEAN := 0.38
## The frame of the run the pose is made of, as a share of its clip.
const RUN_POSE_AT := 0.3
## The group of every afterimage, the line and the flash (tests and the eye's pass read it).
const GROUP := &"dash_trail"

## The noise on the body: scan bands of the screen, blocks dropping out as
## `progress` goes from 0 (whole) to 1 (gone), the bands torn sideways.
const NOISE_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;
uniform vec4 color : source_color = vec4(0.32, 0.78, 0.76, 1.0);
uniform float progress = 0.0;
uniform float seed = 0.0;
uniform float glow = 2.2;
float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233)) + seed * 3.17) * 43758.5453);
}
void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float band = floor(world.y * 9.0);
	float tear = (hash(vec2(band, floor(TIME * 50.0))) - 0.5) * 0.5 * progress;
	vec3 side = INV_VIEW_MATRIX[0].xyz * tear;
	VERTEX += inverse(mat3(MODEL_MATRIX)) * side;
}
void fragment() {
	vec2 block = floor(FRAGCOORD.xy / mix(3.0, 12.0, progress));
	float drop = hash(block + floor(TIME * 40.0));
	if (drop < progress * 1.05) {
		discard;
	}
	float scan = step(0.5, fract(FRAGCOORD.y / 5.0));
	float rim = 1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	ALBEDO = color.rgb * glow * (0.45 + 0.55 * scan) * (0.6 + 0.8 * rim);
	ALPHA = color.a;
}
"""
## An afterimage: a teal rim over a faint fill, scan bands, fading with `fade`.
const GHOST_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;
uniform vec4 color : source_color = vec4(0.32, 0.78, 0.76, 1.0);
uniform float fade = 1.0;
uniform float glow = 1.8;
void fragment() {
	float rim = 1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float scan = 0.6 + 0.4 * step(0.5, fract(FRAGCOORD.y / 4.0));
	ALBEDO = color.rgb * glow * (0.25 + 1.4 * rim * rim) * scan * fade;
	ALPHA = fade;
}
"""

## The look this belongs to: its model, its meshes, its run clip.
var look: CharacterVisual

var _noise_material: ShaderMaterial
var _ghost_shader: Shader
var _ghosts: Array[Node3D] = []
var _ghost_materials: Array[ShaderMaterial] = []
var _next_ghost: int = 0
## The dash running: seconds into it, its length, the afterimages left so far.
var _dashing: bool = false
var _elapsed: float = 0.0
var _duration: float = 0.2
var _ghosts_left: int = 0
## Seconds of the crumbling or the gathering left (-1: none), and which one.
var _noise_left: float = -1.0
var _noise_in: bool = false
var _line: MeshInstance3D
var _line_mesh: ImmediateMesh
var _line_material: StandardMaterial3D
var _line_from: Vector3 = Vector3.ZERO
var _line_to: Vector3 = Vector3.ZERO
var _line_left: float = 0.0
var _flash: MeshInstance3D
var _flash_material: StandardMaterial3D
var _flash_left: float = 0.0
var _vanished: bool = false
## The overrides the meshes wore before the noise.
var _worn: Dictionary[MeshInstance3D, Material] = {}


func _ready() -> void:
	var noise := Shader.new()
	noise.code = NOISE_SHADER
	_noise_material = ShaderMaterial.new()
	_noise_material.shader = noise
	_noise_material.set_shader_parameter(&"color", Palette.HERO)
	_ghost_shader = Shader.new()
	_ghost_shader.code = GHOST_SHADER
	_build_line()
	_build_flash()


## True from the start of a dash to its end: the hero is not seen (the
## crumbling of its first SCATTER_SEC is the last of him).
func is_vanished() -> bool:
	return _vanished


## The afterimages shown now.
func shown_ghosts() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for ghost in _ghosts:
		if ghost.visible:
			out.append(ghost)
	return out


func line_node() -> MeshInstance3D:
	return _line


func flash_node() -> MeshInstance3D:
	return _flash


## The dash starts (`duration` seconds): the pose is the look's, the rest is here.
func begin(duration: float) -> void:
	if look == null or not look.has_model():
		return
	_dashing = true
	_vanished = true
	_elapsed = 0.0
	_duration = maxf(duration, 0.01)
	_ghosts_left = 0
	_line_from = _here()
	_line_to = _line_from
	_line_left = -1.0
	_line.visible = true
	_noise_material.set_shader_parameter(&"seed", randf() * 100.0)
	_start_noise(false)
	var mark := _floor_mark()
	if mark != null:
		mark.visible = false
	_show_arrow(false)
	_leave_ghosts()
	_draw_line(1.0)


## The dash is over: the flash, the noise gathering back into him.
func finish() -> void:
	if not _dashing:
		return
	_dashing = false
	_vanished = false
	_leave_ghosts(true)
	_line_to = _here()
	_line_left = LINE_FADE_SEC
	if look != null and look.has_model():
		look.model.visible = true
		var mark := _floor_mark()
		if mark != null:
			mark.visible = true
	_show_arrow(true)
	_start_noise(true)
	_flash.global_position = _here() + Vector3.UP * FLASH_Y
	_flash.visible = true
	_flash_left = FLASH_SEC
	_set_flash(0.0)


func _process(delta: float) -> void:
	if _dashing:
		_elapsed += delta
		_line_to = _here()
		_leave_ghosts()
		_draw_line(1.0)
	elif _line_left > 0.0:
		_line_left -= delta
		_draw_line(maxf(_line_left / LINE_FADE_SEC, 0.0))
		if _line_left <= 0.0:
			_line.visible = false
	_tick_noise(delta)
	_tick_ghosts(delta)
	if _flash_left > 0.0:
		_flash_left -= delta
		_set_flash(1.0 - maxf(_flash_left, 0.0) / FLASH_SEC)
		if _flash_left <= 0.0:
			_flash.visible = false


func _show_arrow(shown: bool) -> void:
	var arrow := look.host.get_node_or_null(ARROW) as Node3D if look != null and look.host != null else null
	if arrow != null:
		arrow.visible = shown


## The mark under him the dash hides and gives back: the hero's ring (§8яд.5г,
## the soft spot hidden for good), else the look's spot.
func _floor_mark() -> Node3D:
	if look is HeroLook and (look as HeroLook).ring() != null:
		return (look as HeroLook).ring()
	return look.spot


## Where the look stands now on the floor (the drawn place, interpolated).
func _here() -> Vector3:
	var at := look.global_position if look != null else global_position
	return Vector3(at.x, 0.0, at.z)


# --- the noise on the body ------------------------------------------------------

func _start_noise(gathering: bool) -> void:
	_noise_in = gathering
	_noise_left = GATHER_SEC if gathering else SCATTER_SEC
	_wear_noise(true)
	_noise_material.set_shader_parameter(&"progress", 1.0 if gathering else 0.0)


func _tick_noise(delta: float) -> void:
	if _noise_left < 0.0:
		return
	_noise_left -= delta
	var length := GATHER_SEC if _noise_in else SCATTER_SEC
	var done := clampf(1.0 - _noise_left / length, 0.0, 1.0)
	_noise_material.set_shader_parameter(&"progress", 1.0 - done if _noise_in else done)
	if _noise_left > 0.0:
		return
	_noise_left = -1.0
	_wear_noise(false)
	if not _noise_in and _dashing and look != null and look.has_model():
		look.model.visible = false


func _wear_noise(on: bool) -> void:
	if look == null:
		return
	for mesh in look.body_meshes():
		if not is_instance_valid(mesh):
			continue
		if on:
			if not _worn.has(mesh):
				_worn[mesh] = mesh.material_override
			mesh.material_override = _noise_material
		elif _worn.has(mesh):
			mesh.material_override = _worn[mesh]
	if not on:
		_worn.clear()


# --- the afterimages -----------------------------------------------------------

## Leaves the afterimages whose moment of the dash has come (all of them at its end).
func _leave_ghosts(all: bool = false) -> void:
	while _ghosts_left < GHOSTS.size() and (all or _elapsed >= GHOSTS[_ghosts_left] * _duration):
		_ghosts_left += 1
		_leave_ghost()


func _leave_ghost() -> void:
	var ghost := _ghost()
	if ghost == null:
		return
	ghost.global_transform = Transform3D(look.global_basis.orthonormalized(), _here())
	ghost.visible = true
	ghost.set_meta(&"fade_left", GHOST_FADE_SEC)
	ghost.set_meta(&"alpha", GHOST_ALPHAS[clampi(_ghosts_left - 1, 0, GHOST_ALPHAS.size() - 1)])
	_ghost_material(ghost).set_shader_parameter(&"fade", ghost.get_meta(&"alpha"))


func _tick_ghosts(delta: float) -> void:
	for ghost in _ghosts:
		if not ghost.visible:
			continue
		var left: float = ghost.get_meta(&"fade_left", 0.0) - delta
		ghost.set_meta(&"fade_left", left)
		var alpha: float = ghost.get_meta(&"alpha", 1.0)
		_ghost_material(ghost).set_shader_parameter(&"fade", alpha * clampf(left / GHOST_FADE_SEC, 0.0, 1.0))
		if left <= 0.0:
			ghost.visible = false


func _ghost_material(ghost: Node3D) -> ShaderMaterial:
	return _ghost_materials[_ghosts.find(ghost)]


## The next afterimage of the pool: a copy of his model in the pose, made once.
func _ghost() -> Node3D:
	if _ghosts.size() < GHOSTS.size():
		var made := _make_ghost()
		if made == null:
			return null
		_ghosts.append(made[0])
		_ghost_materials.append(made[1])
		return made[0]
	var ghost := _ghosts[_next_ghost % _ghosts.size()]
	_next_ghost += 1
	return ghost


func _make_ghost() -> Array:
	var copy := ArtModel.load_scene(ArtModel.character_path(look.model_name))
	if copy == null:
		return []
	var holder := Node3D.new()
	holder.name = "DashGhost%d" % _ghosts.size()
	holder.top_level = true
	holder.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	holder.add_to_group(GROUP)
	add_child(holder)
	copy.scale = look.model.scale
	# The look's model turned round (models look along +Z) and leaning forward.
	copy.rotation = Vector3(LEAN, PI, 0.0)
	holder.add_child(copy)
	var material := ShaderMaterial.new()
	material.shader = _ghost_shader
	material.set_shader_parameter(&"color", Palette.HERO)
	for node in copy.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		mesh.layers = 1 << (CharacterVisual.CHARACTER_LAYER - 1)
		mesh.material_override = material
		mesh.material_overlay = null
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.custom_aabb = AABB(Vector3(-200.0, -200.0, -200.0), Vector3(400.0, 400.0, 400.0))
	var player := ArtModel.animation_player_of(copy)
	if player != null and player.has_animation(look.run_animation):
		player.play(look.run_animation)
		player.seek(player.current_animation_length * RUN_POSE_AT, true)
		player.pause()
	holder.visible = false
	return [holder, material]


# --- the line and the flash ------------------------------------------------------

func _build_line() -> void:
	_line_mesh = ImmediateMesh.new()
	_line = MeshInstance3D.new()
	_line.name = "DashLine"
	_line.mesh = _line_mesh
	_line.top_level = true
	_line.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_line_material = StandardMaterial3D.new()
	_line_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_line_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_line_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_line_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_line_material.vertex_color_use_as_albedo = true
	_line_material.no_depth_test = false
	_line.material_override = _line_material
	_line.visible = false
	_line.add_to_group(GROUP)
	add_child(_line)
	_line.global_transform = Transform3D.IDENTITY


## A flat ribbon from where he vanished to where he is, bright at his end and
## thin and faint at its tail; `strength` fades it all.
func _draw_line(strength: float) -> void:
	_line_mesh.clear_surfaces()
	var along := _line_to - _line_from
	if along.length() < 0.05 or strength <= 0.0:
		return
	var side := Vector3(-along.z, 0.0, along.x).normalized() * LINE_WIDTH * 0.5
	var lift := Vector3.UP * LINE_Y
	var tail := Color(Palette.HERO * LINE_GLOW * strength * 0.25, strength * 0.25)
	var head := Color(Palette.HERO * LINE_GLOW * strength, strength)
	_line_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	_line_mesh.surface_set_color(tail)
	_line_mesh.surface_add_vertex(_line_from + lift + side * 0.3)
	_line_mesh.surface_set_color(tail)
	_line_mesh.surface_add_vertex(_line_from + lift - side * 0.3)
	_line_mesh.surface_set_color(head)
	_line_mesh.surface_add_vertex(_line_to + lift + side)
	_line_mesh.surface_set_color(head)
	_line_mesh.surface_add_vertex(_line_to + lift - side)
	_line_mesh.surface_end()


func _build_flash() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	_flash_material = StandardMaterial3D.new()
	_flash_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_flash_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_flash_material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_flash_material.albedo_texture = _flash_texture()
	quad.material = _flash_material
	_flash = MeshInstance3D.new()
	_flash.name = "DashFlash"
	_flash.mesh = quad
	_flash.top_level = true
	_flash.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flash.visible = false
	_flash.add_to_group(GROUP)
	add_child(_flash)


## `done` 0..1: the flash grows and fades.
func _set_flash(done: float) -> void:
	var size := lerpf(FLASH_FROM, FLASH_TO, ease(done, 0.4))
	_flash.scale = Vector3.ONE * size
	var strength := 1.0 - done
	_flash_material.albedo_color = Color(Palette.HERO * FLASH_GLOW * strength, strength)


static func _flash_texture() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
	gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	gradient.add_point(0.25, Color(1.0, 1.0, 1.0, 0.7))
	gradient.add_point(0.6, Color(1.0, 1.0, 1.0, 0.12))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 64
	texture.height = 64
	return texture
