## Rules §8яп.5, task 35.6 (the author: «гранаты, которые бросают крипы, — это
## просто красные круги без анимаций; нужно сделать красиво, как со взрывом
## смертника»): the shooter's fire bottle seen. In flight its rag burning and a
## smoke trail behind it; as it breaks (BottleBurst: the glass's shards) a warm
## flash, a small fireball (the kamikaze's, smaller), a scorch left on the floor;
## over its puddle flames and smoke all its time. Its fire the danger's
## red-orange - never «Керогаз»'s white-yellow (the hero's, §8яд.5в). Its sound:
## Events.bottle_broke (the glass's ring, the fire's whoosh). Nothing of the
## gameplay: the circle, the blow and the puddle's ticks as they were.
extends RefCounted

## The flash as it breaks: warm, short, smaller than the kamikaze's.
const FLASH := Color(1.0, 0.45, 0.15)
const FLASH_ENERGY := 5.0
const FLASH_SEC := 0.12
## The fireball's share of the bottle's circle; its colours (the kamikaze's).
const BALL_SHARE := 0.45
const BALL_CORE := Color(1.0, 0.82, 0.5)
const BALL_FIRE := Color(1.0, 0.42, 0.1)
## The scorch: this share of the circle, this long after the puddle is out.
const SCORCH_SHARE := 0.9
const SCORCH_AFTER := 4.0
## The puddle's flames over this share of its circle.
const FLAMES_SHARE := 0.85


## The danger's fire, root to tip: hot orange, red, a dark smoky red, gone.
static func fire_ramp() -> Gradient:
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.72, 0.32, 0.55))
	ramp.set_color(1, Color(0.3, 0.28, 0.27, 0.0))
	ramp.add_point(0.35, Color(1.0, 0.32, 0.08, 0.42))
	ramp.add_point(0.7, Color(0.45, 0.2, 0.12, 0.14))
	return ramp


## The bottle's rag burning and the smoke it trails, on its `glass` (the spinning
## bottle's holder): the particles left where they were born.
static func trail(glass: Node3D) -> void:
	var fire := CPUParticles3D.new()
	fire.name = "RagFire"
	fire.amount = 28
	fire.lifetime = 0.35
	fire.local_coords = false
	fire.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	fire.emission_sphere_radius = 0.04
	fire.direction = Vector3.UP
	fire.spread = 25.0
	fire.initial_velocity_min = 0.3
	fire.initial_velocity_max = 0.8
	fire.gravity = Vector3(0.0, 1.2, 0.0)
	fire.scale_amount_min = 0.8
	fire.scale_amount_max = 1.3
	fire.mesh = ChamberFx._tongue(0.05, 0.22)
	fire.material_override = ChamberFx._glow_particles()
	fire.color = Color.WHITE
	fire.color_ramp = fire_ramp()
	fire.position = Vector3(0.0, 0.2, 0.0)
	glass.add_child(fire)
	var smoke := CPUParticles3D.new()
	smoke.name = "Trail"
	smoke.amount = 36
	smoke.lifetime = 0.9
	smoke.local_coords = false
	smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	smoke.emission_sphere_radius = 0.05
	smoke.initial_velocity_min = 0.0
	smoke.initial_velocity_max = 0.2
	smoke.gravity = Vector3(0.0, 0.4, 0.0)
	smoke.angle_max = 180.0
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.4))
	grow.add_point(Vector2(1.0, 1.6))
	smoke.scale_amount_curve = grow
	smoke.mesh = ChamberFx._soft_puff(0.22)
	smoke.material_override = ChamberFx._soft_smoke()
	smoke.color = Color.WHITE
	smoke.color_ramp = ChamberFx._fading(ChamberFx.FIRE_SMOKE)
	smoke.position = Vector3(0.0, 0.2, 0.0)
	glass.add_child(smoke)
	fire.emitting = true
	smoke.emitting = true


## It breaks at `at` (its circle `radius`), under `parent` (the room's): the flash,
## the fireball, the scorch, its sound.
static func landing(parent: Node, at: Vector3, radius: float, puddle_sec: float) -> void:
	var floor_at := Vector3(at.x, 0.0, at.z)
	ChamberFx.flash(parent, floor_at, FLASH, FLASH_ENERGY, FLASH_SEC, radius * 2.0)
	var ball := ChamberFx.fireball(parent, floor_at, radius * BALL_SHARE)
	var fire := ball.get_node_or_null(^"Ball") as MeshInstance3D
	if fire != null and fire.material_override is ShaderMaterial:
		(fire.material_override as ShaderMaterial).set_shader_parameter(&"core_color", BALL_CORE)
		(fire.material_override as ShaderMaterial).set_shader_parameter(&"fire_color", BALL_FIRE)
	var light := ball.get_node_or_null(^"FireLight") as OmniLight3D
	if light != null:
		light.light_color = FLASH
	ChamberFx.floor_mark(parent, floor_at, radius * SCORCH_SHARE, puddle_sec + SCORCH_AFTER, "FxBottleScorch", ChamberFx.scorch_texture())
	Events.bottle_broke.emit(floor_at)


## Flames and smoke over a puddle of `radius` at `at` for `seconds`, under `parent`
## (the puddle: they go with it): «Керогаз»'s, in the danger's red-orange.
static func flames(parent: Node, at: Vector3, radius: float, seconds: float) -> Node3D:
	var holder := ChamberFx.flames(parent, at, radius * FLAMES_SHARE, seconds)
	var fire := holder.get_node_or_null(^"Flames") as CPUParticles3D
	if fire != null:
		fire.color_ramp = fire_ramp()
	return holder
