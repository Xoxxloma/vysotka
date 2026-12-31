## «Шесть палочек» behind the hero's shoulders (rules §8яф.24): six thin batons in a half circle, the lit ones his teal,
## the others a dark outline hardly seen. They swing with a shot that lit them; a blow on him puts all out at once - a cold
## white flash of those that burned, thrown apart. One mesh, three materials, static and warmed (engineering §11.1).
extends Node3D

const BATONS := 6
## The fan's middle on his back: up and behind (m); a baton from INNER to INNER + LONG of it.
const HIGH := 1.4
const BEHIND := 0.28
const INNER := 0.3
const LONG := 0.68
const THICK := 0.055
const THIN := 0.6
## The half circle's reach to each side of his back, the fan's lean: nearly flat behind him, so that the camera counts it
## whichever way he aims and it lies away from the aim.
const SPREAD_DEG := 82.0
const LEAN_DEG := 74.0
const SWING_DEG := 80.0
const SWING_SEC := 0.34
const OUT_SEC := 0.28
const OUT_FLY := 0.55
const OUT_LOOK := Color(0.05, 0.07, 0.09, 0.55)
const FLASH_LOOK := Color(0.93, 0.97, 1.0)
const GLOW := 1.8
const TURN_RATE := 14.0
const WARM_SEC := 0.3
const WARM_DEPTH := 4.0

static var _lit_look: StandardMaterial3D
static var _dark_look: StandardMaterial3D
static var _flash_look: StandardMaterial3D
static var _mesh: BoxMesh
static var _warmed: bool = false

var _batons: Array[MeshInstance3D] = []
var _lit: int = 0
var _swing: float = 0.0
## Those that burned as the blow came, how long they still flash.
var _lost: int = 0
var _out: float = 0.0
var _yaw: float = 0.0


func _init() -> void:
	name = "SixBatons"
	top_level = true
	for index in BATONS:
		var part := _part(dark_look())
		add_child(part)
		_batons.append(part)
	_lay()


func show_lit(count: int) -> void:
	_lit = count
	_paint()


func swing() -> void:
	_swing = SWING_SEC


## The `burned` first of them flash and fly apart.
func put_out(burned: int) -> void:
	_lost = burned
	_out = OUT_SEC
	_paint()


## One step at `hero`'s back.
func follow(hero: Hero, delta: float) -> void:
	var aim := Flat.of(hero.get_aim_direction())
	if aim.length() > 0.05:
		_yaw = lerp_angle(_yaw, atan2(-aim.x, -aim.z), minf(TURN_RATE * delta, 1.0))
	global_transform = Transform3D(Basis(Vector3.UP, _yaw), hero.global_position)
	if _swing > 0.0 or _out > 0.0:
		_swing = maxf(_swing - delta, 0.0)
		_out = maxf(_out - delta, 0.0)
		if _out <= 0.0 and _lost > 0:
			_lost = 0
			_paint()
		_lay()


func _paint() -> void:
	for index in _batons.size():
		var flashes := index < _lost
		_batons[index].material_override = flash_look() if flashes else (lit_look() if index < _lit else dark_look())
		var thick := 1.0 if flashes or index < _lit else THIN
		_batons[index].scale = Vector3(thick, 1.0, thick)


## The fan as it stands now: leaning back, forward and back again in a swing, apart as it goes out.
func _lay() -> void:
	var swung := sin(PI * _swing / SWING_SEC)
	var lean := deg_to_rad(LEAN_DEG - SWING_DEG * swung)
	var apart := OUT_FLY * (1.0 - _out / OUT_SEC) if _out > 0.0 else 0.0
	var plane := Basis(Vector3.RIGHT, lean)
	for index in _batons.size():
		var way := deg_to_rad(lerpf(-SPREAD_DEG, SPREAD_DEG, float(index) / float(_batons.size() - 1)))
		var along := plane * Vector3(sin(way), cos(way), 0.0)
		var thick := _batons[index].scale.x
		var turned := plane * Basis(Vector3.BACK, -way)
		_batons[index].transform = Transform3D(turned.scaled_local(Vector3(thick, 1.0, thick)),
				Vector3(0.0, HIGH, BEHIND) + along * (INNER + LONG * 0.5 + apart))


static func _part(material: Material) -> MeshInstance3D:
	if _mesh == null:
		_mesh = BoxMesh.new()
		_mesh.size = Vector3(THICK, LONG, THICK)
	var part := MeshInstance3D.new()
	part.mesh = _mesh
	part.material_override = material
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return part


static func lit_look() -> StandardMaterial3D:
	if _lit_look == null:
		_lit_look = _flat(Palette.HERO)
		_lit_look.emission_enabled = true
		_lit_look.emission = Palette.HERO
		_lit_look.emission_energy_multiplier = GLOW
	return _lit_look


static func dark_look() -> StandardMaterial3D:
	if _dark_look == null:
		_dark_look = _flat(OUT_LOOK)
		_dark_look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return _dark_look


static func flash_look() -> StandardMaterial3D:
	if _flash_look == null:
		_flash_look = _flat(FLASH_LOOK)
	return _flash_look


static func _flat(color: Color) -> StandardMaterial3D:
	var out := StandardMaterial3D.new()
	out.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	out.albedo_color = color
	return out


## Its three materials drawn once a game under the floor at `at`.
static func warm(parent: Node, at: Vector3) -> void:
	if _warmed or not is_instance_valid(parent) or not parent.is_inside_tree():
		return
	_warmed = true
	for material: StandardMaterial3D in [lit_look(), dark_look(), flash_look()]:
		var part := _part(material)
		parent.add_child(part)
		part.global_position = at + Vector3.DOWN * WARM_DEPTH
		part.create_tween().tween_callback(part.queue_free).set_delay(WARM_SEC)
