## The rings of sound round the Conductor's podium, one a section of his orchestra that still plays: while they are
## there he is behind them. A section broken - the outer one flies apart. No class_name: preload it.
extends MeshInstance3D

const SHADER := preload("res://art/sound_rings.gdshader")
const STAND_INS := preload("res://rooms/palace/palace_stand_ins.gd")
const COUNT := 3
## Over the podium and over the kettledrums' riser behind it.
const HIGH := 0.3
const RADII := Vector3(1.55, 1.95, 2.35)
const HALF := 3.4
const BURST_SEC := 0.55
const RISE_SEC := 0.7
## A bar of the boss's waltz (conductor_boss: 136 bars of 140.69 s): all that keeps its time asks here.
const BAR := 140.69 / 136.0
const BEAT := BAR / 3.0

## The waltz they beat with.
var lead := MusicLead.new()

var _count: int = 0
var _shown := Vector3.ZERO
var _burst := Vector3.ONE
var _clock: float = 0.0
var _paint: ShaderMaterial


func _ready() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * HALF * 2.0
	mesh = plane
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_paint = ShaderMaterial.new()
	_paint.shader = SHADER
	_paint.set_shader_parameter(&"radii", RADII)
	_paint.set_shader_parameter(&"color", STAND_INS.COLOR_COLD)
	material_override = _paint
	position.y = HIGH
	_show()


func set_count(wanted: int) -> void:
	_count = clampi(wanted, 0, COUNT)
	for index in COUNT:
		if index < _count and _shown[index] <= 0.0:
			_burst[index] = 0.0


func count() -> int:
	return _count


func _process(delta: float) -> void:
	delta *= WorldTime.of(self)
	_clock += delta * lead.pace_now()
	for index in COUNT:
		if index < _count:
			_shown[index] = move_toward(_shown[index], 1.0, delta / RISE_SEC)
			_burst[index] = 0.0
		elif _shown[index] > 0.0:
			_burst[index] = move_toward(_burst[index], 1.0, delta / BURST_SEC)
			if _burst[index] >= 1.0:
				_shown[index] = 0.0
	_show()


func _show() -> void:
	visible = _shown != Vector3.ZERO or _count > 0
	_paint.set_shader_parameter(&"shown", _shown)
	_paint.set_shader_parameter(&"burst", _burst)
	_paint.set_shader_parameter(&"beat", pow(1.0 - fposmod(_clock / BEAT, 1.0), 3.0))
