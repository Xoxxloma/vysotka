## Task 105.3 (tier4.md §1.0 «Люстра»): how the chandelier looks. It hangs over
## the frame (the camera sees no ceiling): on the floor under it its spot of
## cold white light with the pattern of its pendants, ∅ 2.5 m - the hall's main
## light and the mark of its danger. Warned, the spot blinks (the red edge is
## the chandelier's Telegraph); in its warning's last FALL_SEC it comes down
## into the frame. Down: dark crystal flies in shards, the spot goes out evenly
## in FADE_SEC (no grain: white noise is the glitch's alone), it lies tilted and
## crushed; its surviving emitters light the floor round it (cold white) and
## flicker while its shock is ready. Dark: no light. The model is tier 4's
## «chandelier» (art/props/palace_chandelier) or, without it, a stand-in
## of Godot's: a dark steel ring with a gilt band, smoky pendants, emitters.
## No class_name: chandelier.gd's LOOK.
extends Node3D

const MODEL := "palace_chandelier"
const RADIUS := 1.25
## It hangs this high; its model this big (tier4.md §3: ∅ 2.5 x 1.2).
const HANG := 6.0
const SIZE := Vector3(2.5, 1.2, 2.5)
const FALL_SEC := 0.3
const FADE_SEC := 0.5
const BLINK_HZ := 5.0
## The spot: its light's strength and reach, the pattern's disc over the floor.
const SPOT_ENERGY := 4.0
const SPOT_RADIUS := 1.6
const PATTERN_ALPHA := 0.45
const PATTERN_Y := 0.025
## Lying: its light round it, its tilt and squash.
const LYING_ENERGY := 1.6
const LYING_RANGE := 3.6
const LYING_TILT := 0.12
const LYING_SQUASH := 0.65
const EMITTERS := 8
const SHARDS := 36
const COLOR_RING := Color(0.26, 0.26, 0.28)
const COLOR_CRYSTAL := Color(0.24, 0.25, 0.28, 0.85)
const COLOR_SHARD := Color(0.2, 0.2, 0.23)
const STAND_INS := preload("res://rooms/palace/palace_stand_ins.gd")

var _spot: SpotLight3D
var _pattern: MeshInstance3D
var _model: Node3D
var _lying_light: OmniLight3D
var _emitters: Array[MeshInstance3D] = []
var _shards: CPUParticles3D
var _fading: float = -1.0
var _clock: float = 0.0
var _rng := RandomNumberGenerator.new()
static var _pattern_material: StandardMaterial3D


func _ready() -> void:
	_rng.seed = hash([&"chandelier", get_parent().name])
	_spot = SpotLight3D.new()
	_spot.name = "Spot"
	_spot.light_color = STAND_INS.COLOR_COLD
	_spot.light_energy = SPOT_ENERGY
	_spot.spot_range = HANG + 1.5
	_spot.spot_angle = rad_to_deg(atan(SPOT_RADIUS / HANG))
	_spot.spot_angle_attenuation = 0.6
	_spot.shadow_enabled = false
	_spot.position = Vector3(0.0, HANG, 0.0)
	_spot.rotation.x = -PI * 0.5
	add_child(_spot)
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * RADIUS * 2.2
	plane.material = pattern_material()
	_pattern = MeshInstance3D.new()
	_pattern.name = "Pattern"
	_pattern.mesh = plane
	_pattern.position.y = PATTERN_Y
	_pattern.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_pattern)
	_model = _build_model()
	_model.position.y = HANG
	# Over the frame while it hangs (the camera sees no ceiling): not drawn.
	_model.visible = false
	add_child(_model)
	_lying_light = OmniLight3D.new()
	_lying_light.name = "LyingLight"
	_lying_light.light_color = STAND_INS.COLOR_COLD
	_lying_light.light_energy = LYING_ENERGY
	_lying_light.omni_range = LYING_RANGE
	_lying_light.shadow_enabled = false
	_lying_light.position = Vector3(0.0, 0.9, 0.0)
	_lying_light.visible = false
	add_child(_lying_light)
	_shards = _make_shards()
	add_child(_shards)


func _process(delta: float) -> void:
	delta *= WorldTime.of(self)  # §8яо.2: the world's step (Четвёртое измерение)
	_clock += delta
	if _fading >= 0.0:
		_fading += delta
		var left := clampf(1.0 - _fading / FADE_SEC, 0.0, 1.0)
		_spot.light_energy = SPOT_ENERGY * left
		_pattern.transparency = 1.0 - left
		if left <= 0.0:
			_spot.visible = false
			_pattern.visible = false
			_fading = -1.0


## Warned, `left` of `total` seconds to the blow: the spot blinks; in the last
## FALL_SEC it comes down.
func warn(left: float, total: float) -> void:
	var on := fposmod((total - left) * BLINK_HZ, 1.0) < 0.5
	_spot.light_energy = SPOT_ENERGY * (1.0 if on else 0.35)
	_pattern.visible = on
	if left < FALL_SEC:
		var down := 1.0 - left / FALL_SEC
		_model.position.y = lerpf(HANG, 0.0, down * down)
		_model.visible = true


## Down: shards, the spot going out, it lies, its light round it.
func fall() -> void:
	_pattern.visible = true
	_fading = 0.0
	_model.position = Vector3.ZERO
	_model.visible = true
	_model.rotation = Vector3(LYING_TILT, _rng.randf_range(-PI, PI), LYING_TILT * 0.5)
	_model.scale = Vector3(1.0, LYING_SQUASH, 1.0)
	_shards.restart()
	_shards.emitting = true
	_lying_light.visible = true


## Its emitters flicker while its shock is ready.
func spark(on: bool) -> void:
	for index in _emitters.size():
		_emitters[index].visible = on and fposmod(_clock * 7.0 + index * 0.37, 1.0) < 0.6


func go_dark() -> void:
	_lying_light.visible = false
	spark(false)


## True while its spot lights the floor (not after the fall).
func is_lit() -> bool:
	return _spot.visible and _spot.light_energy > 0.0


## The model when its file is there, else the stand-in; its emitters (the
## stand-in's dots, or dots on the model's ring) collected for spark().
func _build_model() -> Node3D:
	var holder := Node3D.new()
	holder.name = "Model"
	var model := EnvTarget._model(MODEL, SIZE)
	if model != null:
		PropLight.lift(model)
		holder.add_child(model)
	else:
		holder.add_child(_stand_in())
	var dot := SphereMesh.new()
	dot.radius = 0.05
	dot.height = 0.1
	dot.material = STAND_INS.glow(STAND_INS.COLOR_COLD)
	for index in EMITTERS:
		var turn := TAU * float(index) / EMITTERS
		var emitter := MeshInstance3D.new()
		emitter.name = "Emitter%d" % index
		emitter.mesh = dot
		emitter.position = Vector3(cos(turn) * RADIUS * 0.8, SIZE.y * 0.45, sin(turn) * RADIUS * 0.8)
		emitter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		emitter.visible = false
		holder.add_child(emitter)
		_emitters.append(emitter)
	return holder


func _stand_in() -> Node3D:
	var holder := Node3D.new()
	holder.name = STAND_INS.NAME
	var ring := TorusMesh.new()
	ring.inner_radius = RADIUS * 0.82
	ring.outer_radius = RADIUS
	ring.material = STAND_INS.material(COLOR_RING)
	var steel := MeshInstance3D.new()
	steel.name = "Ring"
	steel.mesh = ring
	steel.position.y = SIZE.y * 0.45
	holder.add_child(steel)
	var band := TorusMesh.new()
	band.inner_radius = RADIUS * 0.78
	band.outer_radius = RADIUS * 0.84
	band.material = STAND_INS.material(STAND_INS.COLOR_GILT)
	var gilt := MeshInstance3D.new()
	gilt.name = "Gilt"
	gilt.mesh = band
	gilt.position.y = SIZE.y * 0.5
	holder.add_child(gilt)
	var drop := BoxMesh.new()
	drop.size = Vector3(0.08, 0.42, 0.08)
	drop.material = STAND_INS.material(COLOR_CRYSTAL)
	for index in 16:
		var turn := TAU * float(index) / 16.0
		var pendant := MeshInstance3D.new()
		pendant.name = "Pendant%d" % index
		pendant.mesh = drop
		pendant.position = Vector3(cos(turn) * RADIUS * 0.9, SIZE.y * 0.22, sin(turn) * RADIUS * 0.9)
		holder.add_child(pendant)
	var stem := CylinderMesh.new()
	stem.top_radius = 0.08
	stem.bottom_radius = 0.2
	stem.height = SIZE.y
	stem.material = STAND_INS.material(COLOR_RING)
	var middle := MeshInstance3D.new()
	middle.name = "Stem"
	middle.mesh = stem
	middle.position.y = SIZE.y * 0.5
	holder.add_child(middle)
	return holder


func _make_shards() -> CPUParticles3D:
	var shards := CPUParticles3D.new()
	shards.name = "Shards"
	shards.one_shot = true
	shards.emitting = false
	shards.amount = SHARDS
	shards.lifetime = 0.8
	shards.explosiveness = 1.0
	shards.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	shards.emission_sphere_radius = RADIUS * 0.8
	shards.direction = Vector3.UP
	shards.spread = 70.0
	shards.initial_velocity_min = 2.0
	shards.initial_velocity_max = 5.0
	shards.gravity = Vector3(0.0, -14.0, 0.0)
	shards.scale_amount_min = 0.5
	shards.scale_amount_max = 1.2
	var shard := BoxMesh.new()
	shard.size = Vector3(0.07, 0.03, 0.12)
	shard.material = STAND_INS.material(COLOR_SHARD)
	shards.mesh = shard
	shards.position.y = 0.4
	shards.local_coords = false
	return shards


## The pattern of the pendants on the spot: one texture and material for all,
## made once (engineering §7). Additive cold white: a soft disc, two rings of
## brighter drops and darker spokes between them.
static func pattern_material() -> StandardMaterial3D:
	if _pattern_material != null:
		return _pattern_material
	var size := 128
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var middle := Vector2(size, size) * 0.5
	for y in size:
		for x in size:
			var offset := (Vector2(x, y) + Vector2(0.5, 0.5) - middle) / middle.x
			var r := offset.length()
			var turn := atan2(offset.y, offset.x)
			var disc := clampf((1.0 - r) / 0.3, 0.0, 1.0) * 0.55
			var drops := 0.0
			for ring: Vector2 in [Vector2(0.62, 14.0), Vector2(0.36, 9.0)]:
				var near := absf(r - ring.x) / 0.06
				var lobe := pow(maxf(cos(turn * ring.y), 0.0), 6.0)
				drops += maxf(1.0 - near, 0.0) * lobe * 0.6
			var spokes := 0.85 + 0.15 * cos(turn * 7.0)
			var value := clampf((disc + drops) * spokes, 0.0, 1.0)
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, value))
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.albedo_texture = ImageTexture.create_from_image(image)
	material.albedo_color = Color(STAND_INS.COLOR_COLD, PATTERN_ALPHA)
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_pattern_material = material
	return material
