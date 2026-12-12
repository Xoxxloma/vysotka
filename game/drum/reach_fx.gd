## Rules §8яу.32 (task 50; the critic's 50b, the author: «сразу делай»): the look the
## two long-range chambers share - «Гиперболоид» (rail_look.gd; «Рельса» in
## the rules) and «Гарпун» (harpoon_look.gd). Their colour is amber, the technics' (art bible §2.7; the
## amber family of §8яб.8): the author took it on the critic's sketch («тонкий
## янтарный луч с ярким ядром», «янтарный трос с крюком» - «сразу делай»), so
## §8яд.5в's monochrome stays the other chambers'. The amber sits under the three's
## gold (hue 0.07-0.09 against their 0.10-0.145), the beam's core is a white heat
## with no hue to speak of; no red, teal or violet anywhere.
##
## Engineering §7 (a material made in a fight compiles its shader): one material of
## each kind for the game, made by kept() and compiled there; a shot draws copies of
## them (glow(): a copy shares its kind's shader), and warm() draws every kind once
## under the floor as a room is built. The pictures (a soft band, a soft dot) are
## made once a process too.
## No class_name: preload("res://drum/reach_fx.gd").
extends RefCounted

## The glow round the beam and the cable: amber, the world's screens' (hue 0.086;
## the first frames' 0.074 read as an orange next to the enemies' red telegraphs).
const AMBER := Color(1.0, 0.64, 0.26)
## The cable's body, the beam's inner glow, the sparks' middle: a pale amber (hue
## 0.097, too pale for the three's gold).
const AMBER_LIGHT := Color(1.0, 0.8, 0.52)
## The beam's core and the sparks' birth: a white heat.
const WHITE_HOT := Color(1.0, 0.97, 0.9)
## A spark going out: a warm grey, then nothing.
const SPARK_OUT := Color(0.42, 0.4, 0.38, 0.0)
## The hook's steel: a dark lit metal with a faint cold sheen of its own - darker
## than the floor under the camera (ChamberFx's light steel was lost on it).
const STEEL := Color(0.3, 0.31, 0.33)
const STEEL_SHEEN := Color(0.22, 0.23, 0.26)
const FLOOR_Y := ChamberFx.FLOOR_Y
## The soft band's picture: across, its alpha falls off from the middle.
const BAND_SIZE := Vector2i(64, 4)
const DOT_SIZE := 32
## A spark: a thin streak along its flight.
const SPARK_STREAK := Vector3(0.035, 0.2, 0.035)
## warm(): the kinds drawn on quads this small, this deep under the floor.
const WARM_QUAD := 0.05
const WARM_DEPTH := 30.0

static var _band: ImageTexture
static var _dot: ImageTexture
static var _glow: StandardMaterial3D
static var _body: StandardMaterial3D
static var _flare: StandardMaterial3D
static var _sparks: StandardMaterial3D
static var _steel: StandardMaterial3D
static var _strip: ArrayMesh
static var _streak: BoxMesh
static var _warmed: bool = false


## The materials of every kind the two looks draw, made and compiled once a game.
static func kept() -> Array[Material]:
	if _glow == null:
		_glow = _additive()
		_glow.albedo_texture = band()
		# The cable's body: laid over, not added - its amber stays amber on a light floor.
		_body = _additive()
		_body.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
		_body.albedo_texture = band()
		_flare = _additive()
		_flare.albedo_texture = dot()
		_flare.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		_sparks = _additive()
		_sparks.vertex_color_use_as_albedo = true
		_steel = StandardMaterial3D.new()
		_steel.albedo_color = STEEL
		_steel.metallic = 0.7
		_steel.roughness = 0.32
		_steel.emission_enabled = true
		_steel.emission = STEEL_SHEEN
		_steel.emission_energy_multiplier = 1.0
		for material: Material in [_glow, _body, _flare, _sparks, _steel]:
			var _shader := material.get_rid()
	var out: Array[Material] = [_glow, _body, _flare, _sparks, _steel]
	return out


## A soft glow of `color` (its alpha the glow's strength) along a band: a copy of the
## kept kind, its own to fade.
static func glow(color: Color) -> StandardMaterial3D:
	kept()
	var material := _glow.duplicate() as StandardMaterial3D
	material.albedo_color = color
	return material


## A soft band of `color` laid over what is under it (the cable's body): a copy of
## the kept kind, its own to fade.
static func body(color: Color) -> StandardMaterial3D:
	kept()
	var material := _body.duplicate() as StandardMaterial3D
	material.albedo_color = color
	return material


## A soft round flare of `color`, turned to the camera.
static func flare_material(color: Color) -> StandardMaterial3D:
	kept()
	var material := _flare.duplicate() as StandardMaterial3D
	material.albedo_color = color
	return material


## The sparks' material (their colour is the particle's): the kept one, shared.
static func sparks_material() -> StandardMaterial3D:
	kept()
	return _sparks


## The hook's steel: the kept one, shared.
static func steel() -> StandardMaterial3D:
	kept()
	return _steel


## A unit quad on its XZ plane (x across, -0.5..0.5; z along, -0.5..0.5), its u
## across: a band once scaled by strip_basis().
static func strip_mesh() -> ArrayMesh:
	if _strip == null:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-0.5, 0.0, -0.5), Vector3(0.5, 0.0, -0.5), Vector3(0.5, 0.0, 0.5), Vector3(-0.5, 0.0, 0.5)])
		arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP])
		arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0)])
		arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
		_strip = ArrayMesh.new()
		_strip.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return _strip


## The basis that lays strip_mesh() from `from` to `to`, `width` across, its face
## turned to `viewer` round the line (flat on the floor with none, or `flat`).
static func strip_basis(from: Vector3, to: Vector3, width: float, viewer: Camera3D, flat: bool = false) -> Basis:
	var along := to - from
	var length := along.length()
	var z := along / length if length > 0.001 else Vector3.FORWARD
	var face := Vector3.UP
	if viewer != null and not flat:
		face = viewer.global_position - (from + to) * 0.5
	face -= z * face.dot(z)
	if face.length() < 0.001:
		face = Vector3.UP - z * z.y
		if face.length() < 0.001:
			face = Vector3.RIGHT
	face = face.normalized()
	var x := face.cross(z).normalized()
	return Basis(x * maxf(width, 0.001), face, z * maxf(length, 0.001))


## A band of `material` from `from` to `to`, `width` across, under `parent` (its
## transform the world's: `parent` stands at the origin).
static func strip(parent: Node3D, from: Vector3, to: Vector3, width: float, material: Material, node_name: String, flat: bool = false) -> MeshInstance3D:
	var band_node := MeshInstance3D.new()
	band_node.name = node_name
	band_node.mesh = strip_mesh()
	band_node.material_override = material
	band_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(band_node)
	var viewer := parent.get_viewport().get_camera_3d() if parent.is_inside_tree() else null
	band_node.global_transform = Transform3D(strip_basis(from, to, width, viewer, flat), (from + to) * 0.5)
	return band_node


## A soft flare `size` m across at `at`, its colour `color`, gone in `seconds`.
static func flare(parent: Node3D, at: Vector3, size: float, color: Color, seconds: float, node_name: String = "Flare") -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	var spot := MeshInstance3D.new()
	spot.name = node_name
	spot.mesh = quad
	var material := flare_material(color)
	spot.material_override = material
	spot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(spot)
	spot.global_position = at
	spot.create_tween().tween_property(material, ^"albedo_color:a", 0.0, maxf(seconds, 0.01)).set_ease(Tween.EASE_OUT)
	return spot


## Sparks: born white-hot, amber as they fly, a warm grey as they go out.
static func spark_ramp() -> Gradient:
	var ramp := Gradient.new()
	ramp.set_color(0, Color(WHITE_HOT, 1.0))
	ramp.set_color(1, SPARK_OUT)
	ramp.add_point(0.35, Color(AMBER_LIGHT, 0.95))
	ramp.add_point(0.7, Color(AMBER, 0.6))
	return ramp


## Sparks thrown off `from`..`to`, `amount` of them at once, flying up and out and
## falling, gone in `life`. Under `parent` at the world's origin.
static func sparks_along(parent: Node3D, from: Vector3, to: Vector3, amount: int, speed: float, life: float, node_name: String = "Sparks") -> CPUParticles3D:
	var sparks := _sparks_node(amount, speed, life)
	sparks.name = node_name
	var along := to - from
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	sparks.emission_box_extents = Vector3(0.04, 0.04, maxf(along.length() * 0.5, 0.05))
	parent.add_child(sparks)
	sparks.global_transform = Transform3D(strip_basis(from, to, 1.0, null, true).orthonormalized(), (from + to) * 0.5)
	sparks.emitting = true
	return sparks


## Sparks out of `at` in every way, `amount` of them at once, gone in `life`.
static func burst(parent: Node3D, at: Vector3, amount: int, speed: float, life: float, node_name: String = "Burst") -> CPUParticles3D:
	var sparks := _sparks_node(amount, speed, life)
	sparks.name = node_name
	sparks.spread = 180.0
	parent.add_child(sparks)
	sparks.global_position = at
	sparks.emitting = true
	return sparks


static func _sparks_node(amount: int, speed: float, life: float) -> CPUParticles3D:
	var sparks := CPUParticles3D.new()
	# Not a spark till it is in its place (a new CPUParticles3D emits from the start).
	sparks.emitting = false
	sparks.one_shot = true
	sparks.explosiveness = 0.92
	sparks.amount = maxi(amount, 1)
	sparks.lifetime = maxf(life, 0.05)
	sparks.local_coords = false
	sparks.direction = Vector3.UP
	sparks.spread = 75.0
	sparks.initial_velocity_min = speed * 0.4
	sparks.initial_velocity_max = speed
	sparks.gravity = Vector3(0.0, -11.0, 0.0)
	sparks.particle_flag_align_y = true
	sparks.scale_amount_min = 0.7
	sparks.scale_amount_max = 1.3
	if _streak == null:
		_streak = BoxMesh.new()
		_streak.size = SPARK_STREAK
	sparks.mesh = _streak
	sparks.material_override = sparks_material()
	sparks.color = Color.WHITE
	sparks.color_ramp = spark_ramp()
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return sparks


## Draws every kind once, deep under `holder` (a room's build: the warm-up's
## place under the floor), so the first shot of a fight compiles nothing. Once a
## game; the quads go with `holder` or by themselves a moment later.
static func warm(holder: Node) -> void:
	if _warmed or not is_instance_valid(holder) or not holder.is_inside_tree():
		return
	_warmed = true
	var parts := ChamberFx._timed(holder, 0.5, "ReachFxWarmup")
	parts.global_transform = Transform3D.IDENTITY
	var down := Vector3(0.0, -WARM_DEPTH, 0.0)
	var quad := QuadMesh.new()
	quad.size = Vector2(WARM_QUAD, WARM_QUAD)
	for material in kept():
		var shown := MeshInstance3D.new()
		shown.mesh = quad
		shown.material_override = material
		shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parts.add_child(shown)
		shown.global_position = down
	# Drawn, but clear: the floor does not hide everything under it from the camera
	# (the first frames showed the warm-up's sparks falling through it).
	var sparks := burst(parts, down, 1, 0.1, 0.2, "WarmSparks")
	sparks.color_ramp = null
	sparks.color = Color(1.0, 1.0, 1.0, 0.0)
	strip(parts, down, down + Vector3(0.0, 0.0, 0.1), 0.05, body(Color(AMBER, 0.0)), "WarmBody")
	strip(parts, down, down + Vector3(0.0, 0.0, 0.1), 0.05, glow(Color(AMBER, 0.0)), "WarmStrip")


## A band's picture (once a process): white, its alpha a soft hump across (u), the
## same all along (v).
static func band() -> ImageTexture:
	if _band != null:
		return _band
	var image := Image.create(BAND_SIZE.x, BAND_SIZE.y, false, Image.FORMAT_RGBA8)
	for x in BAND_SIZE.x:
		var off := absf((float(x) + 0.5) / float(BAND_SIZE.x) * 2.0 - 1.0)
		var alpha := pow(clampf(1.0 - off, 0.0, 1.0), 1.6)
		for y in BAND_SIZE.y:
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, alpha))
	_band = ImageTexture.create_from_image(image)
	return _band


## A soft dot's picture (once a process): white, its alpha falling off from the middle.
static func dot() -> ImageTexture:
	if _dot != null:
		return _dot
	var image := Image.create(DOT_SIZE, DOT_SIZE, false, Image.FORMAT_RGBA8)
	for y in DOT_SIZE:
		for x in DOT_SIZE:
			var off := (Vector2(x, y) + Vector2(0.5, 0.5)) / float(DOT_SIZE) * 2.0 - Vector2.ONE
			var alpha := pow(clampf(1.0 - off.length(), 0.0, 1.0), 2.0)
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, alpha))
	_dot = ImageTexture.create_from_image(image)
	return _dot


## Unshaded, see-through, added on what is under it (it glows), both faces, no shadows.
static func _additive() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.disable_receive_shadows = true
	return material
