## The Conductor's curtain and the stage behind it (rooms/boss_stage_rooms.gd): a gilt portal in the far wall, two
## halves of burgundy velvet that draw aside, a valance over them; past them the boards, wings of scenery, the holographic
## colonnade - set only while the curtain is open: the camera looks over the wall's top. No body of its own. Its origin: the middle of the opening on the wall's face, +Z to the room.
## No class_name: preload("res://art/stage_portal.gd").
extends Node3D

const AUDITORIUM := preload("res://art/auditorium_look.gd")
const STAND_INS := preload("res://rooms/palace/palace_stand_ins.gd")
const FOLDS := preload("res://art/velvet_folds.gd")
const HIGH := ArenaFrame.WALL_HEIGHT
## The gilt: a jamb's width and depth, its lip, the beam over the opening.
const JAMB := Vector2(0.34, 0.1)
const LIP := Vector2(0.09, 0.18)
const BEAM := Vector2(0.14, 0.16)
## The curtain hangs this far past the wall's face; drawn aside, a half is this share of its width and its folds this
## much deeper; so long it goes.
const CURTAIN_IN := 0.3
const CURTAIN_HIGH := 2.86
const ASIDE := 0.15
const GATHERED := 2.2
const DRAW_SEC := 1.5
const FOLD_DEEP := 0.13
## The valance: its drop at the middle of a swag and at its ends, the swag's width, the gilt fringe under it.
const SWAG := Vector2(0.62, 0.3)
const SWAG_WIDE := 2.0
const FRINGE := 0.06
## The wings: a kit of scenery a side at each depth, further in with the depth.
const FLAT := "palace_scenery_flat"
const WINGS: Array[Vector2] = [Vector2(5.9, 1.7), Vector2(4.9, 2.5)]
const WING_YAW := 24.0
const COLOR_DARK := Color(0.07, 0.065, 0.065)
const WALL := 0.2
const LIGHT_ENERGY := 3.0
## The footlights' light up onto the curtain, on the render layer of the look's own lights alone.
const UPLIGHTS := 4
const UPLIGHT_ENERGY := 3.2
const UPLIGHT_OUT := 2.6
## The wall beside the portal: gilt frames on its silk, so many, this wide a gap round each, this thick.
const PANELS := 2
const PANEL_GAP := 0.32
const STRIP := 0.05

var wide: float = 14.0
var deep: float = 3.0
## The far wall's length on each side of the opening.
var beside: float = 0.0
## The colonnade's picture on its far wall.
var backdrop: Material
var picture: MeshInstance3D
## The curtain drawn aside.
var is_open: bool = false

## How far aside it is now (0 closed .. 1).
var _aside: float = 0.0
## The wings, the colonnade and their light: they come up out of the boards as the curtain opens.
var _scenery: Node3D
## Its halves, each hung from its own jamb: they gather to it.
var _halves: Array[Node3D] = []


func _ready() -> void:
	_scenery = Node3D.new()
	_scenery.name = "Scenery"
	add_child(_scenery)
	_stage()
	_wings()
	_portal()
	_beside()
	_curtain()
	_uplights()


func draw(open: bool) -> void:
	is_open = open


## How far aside the curtain is (0 closed .. 1 open).
func aside() -> float:
	return _aside


func _process(delta: float) -> void:
	var wanted := 1.0 if is_open else 0.0
	if is_equal_approx(_aside, wanted):
		return
	_aside = move_toward(_aside, wanted, delta * WorldTime.of(self) / DRAW_SEC)
	_hang()


func _hang() -> void:
	var share := smoothstep(0.0, 1.0, _aside)
	for half in _halves:
		half.scale = Vector3(lerpf(1.0, ASIDE, share), 1.0, lerpf(1.0, GATHERED, share))
	_scenery.position.y = -HIGH * (1.0 - share)
	_scenery.visible = _aside > 0.0


## The floor, its side and far walls and their cut tops.
func _stage() -> void:
	var boards := STAND_INS.box("Boards", Vector3(wide, 0.02, deep), Vector3(0.0, 0.0, -deep * 0.5), COLOR_DARK)
	boards.material_override = AUDITORIUM.stage_boards()
	add_child(boards)
	add_child(STAND_INS.box("FarWall", Vector3(wide + WALL * 2.0, HIGH, WALL), Vector3(0.0, HIGH * 0.5, -deep - WALL * 0.5), COLOR_DARK))
	_cut(Vector3(wide + WALL * 2.0, RoomKit.CUT_HEIGHT, WALL), Vector3(0.0, HIGH, -deep - WALL * 0.5))
	var side_deep := deep - ArenaFrame.WALL_THICKNESS
	for side: float in [-1.0, 1.0]:
		var at := Vector3(side * (wide + WALL) * 0.5, HIGH * 0.5, -ArenaFrame.WALL_THICKNESS - side_deep * 0.5)
		add_child(STAND_INS.box("SideWall%d" % get_child_count(), Vector3(WALL, HIGH, side_deep), at, COLOR_DARK))
		_cut(Vector3(WALL, RoomKit.CUT_HEIGHT, side_deep), Vector3(at.x, HIGH, at.z))
	var plane := QuadMesh.new()
	plane.size = Vector2(wide, HIGH)
	picture = MeshInstance3D.new()
	picture.name = "Backdrop"
	picture.mesh = plane
	picture.material_override = backdrop
	picture.position = Vector3(0.0, HIGH * 0.5, -deep + 0.04)
	picture.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_scenery.add_child(picture)
	var lamp := OmniLight3D.new()
	lamp.name = "StageLight"
	lamp.light_color = STAND_INS.COLOR_COLD
	lamp.light_energy = LIGHT_ENERGY
	lamp.omni_range = wide * 0.5
	lamp.light_specular = 0.1
	lamp.shadow_enabled = false
	lamp.position = Vector3(0.0, HIGH - 0.4, -deep * 0.55)
	_scenery.add_child(lamp)


func _cut(size: Vector3, at: Vector3) -> void:
	add_child(STAND_INS.box("Cut%d" % get_child_count(), size, at + Vector3(0.0, RoomKit.CUT_HEIGHT * 0.5, 0.0), RoomKit.COLOR_CUT))


func _wings() -> void:
	for index in WINGS.size():
		for side: float in [-1.0, 1.0]:
			PlaceLook.dress_kit(_scenery, {"kit": FLAT, "at": Vector2(WINGS[index].x * side, -WINGS[index].y), "yaw": WING_YAW * side}, index)


## The gilt round the opening and the valance under its beam.
func _portal() -> void:
	for side: float in [-1.0, 1.0]:
		var x := side * (wide + JAMB.x) * 0.5
		_gilt("Jamb", Vector3(JAMB.x, HIGH, JAMB.y), Vector3(x, HIGH * 0.5, JAMB.y * 0.5))
		for end: float in [-1.0, 1.0]:
			_gilt("Lip", Vector3(LIP.x, HIGH, LIP.y), Vector3(x + end * (JAMB.x - LIP.x) * 0.5, HIGH * 0.5, LIP.y * 0.5))
	_gilt("Beam", Vector3(wide + JAMB.x * 2.0, BEAM.x, BEAM.y), Vector3(0.0, HIGH - BEAM.x * 0.5, BEAM.y * 0.5))
	var half := wide * 0.5
	var under := HIGH - BEAM.x
	_cloth("Valance", FOLDS.hang(-half, half, 0.0, under, under, 0.06, func(x: float) -> float: return -_swag(x + half)), AUDITORIUM.velvet(), self)
	_cloth("Fringe", FOLDS.hang(-half, half, 0.012, under - FRINGE, under, 0.06, Callable(), func(x: float) -> float: return _swag(x + half)), STAND_INS.material(STAND_INS.COLOR_GILT), self)


## How far the valance hangs down `along` it.
static func _swag(along: float) -> float:
	return lerpf(SWAG.x, SWAG.y, absf(cos(PI * along / SWAG_WIDE)))


func _curtain() -> void:
	for side: float in [-1.0, 1.0]:
		var half := Node3D.new()
		half.name = "HalfLeft" if side < 0.0 else "HalfRight"
		half.position = Vector3(side * wide * 0.5, 0.0, -CURTAIN_IN)
		add_child(half)
		# From the middle to its own jamb: it gathers there.
		var from := minf(-side * wide * 0.5, 0.0)
		var to := maxf(-side * wide * 0.5, 0.0)
		_cloth("Cloth", FOLDS.hang(from, to, 0.0, 0.03, CURTAIN_HIGH, FOLD_DEEP), AUDITORIUM.velvet(), half)
		_cloth("Hem", FOLDS.hang(from, to, 0.008, 0.12, 0.2, FOLD_DEEP), STAND_INS.material(STAND_INS.COLOR_GILT), half)
		_halves.append(half)
	_hang()


func _gilt(part: String, size: Vector3, at: Vector3) -> void:
	var box := STAND_INS.box("%s%d" % [part, get_child_count()], size, at, STAND_INS.COLOR_GILT)
	box.layers |= 1 << (AUDITORIUM.OWN_LAYER - 1)
	add_child(box)


## The far wall's own pieces beside the portal: their cut tops, a rail and frames of gilt.
func _beside() -> void:
	for side: float in [-1.0, 1.0]:
		var from := wide * 0.5
		_cut(Vector3(beside, RoomKit.CUT_HEIGHT, ArenaFrame.WALL_THICKNESS), Vector3(side * (from + beside * 0.5), HIGH, -ArenaFrame.WALL_THICKNESS * 0.5))
		from += JAMB.x
		var length := beside - ArenaFrame.WALL_THICKNESS - JAMB.x
		_gilt("Rail", Vector3(length, STRIP, STRIP), Vector3(side * (from + length * 0.5), 0.9, STRIP * 0.5))
		_gilt("Cornice", Vector3(length, BEAM.x, BEAM.y * 0.5), Vector3(side * (from + length * 0.5), HIGH - BEAM.x * 0.5, BEAM.y * 0.25))
		var step := length / PANELS
		for index in PANELS:
			var middle := Vector3(side * (from + step * (index + 0.5)), (0.9 + HIGH - BEAM.x) * 0.5, STRIP * 0.25)
			var size := Vector2(step - PANEL_GAP * 2.0, HIGH - BEAM.x - 0.9 - PANEL_GAP * 2.0)
			for end: float in [-0.5, 0.5]:
				_gilt("Frame", Vector3(size.x, STRIP, STRIP * 0.5), middle + Vector3(0.0, size.y * end, 0.0))
				_gilt("Frame", Vector3(STRIP, size.y, STRIP * 0.5), middle + Vector3(size.x * end, 0.0, 0.0))


func _uplights() -> void:
	for index in UPLIGHTS:
		var light := SpotLight3D.new()
		light.name = "Uplight%d" % index
		light.light_color = STAND_INS.COLOR_COLD
		light.light_energy = UPLIGHT_ENERGY
		light.light_cull_mask = 1 << (AUDITORIUM.OWN_LAYER - 1)
		light.spot_range = HIGH + UPLIGHT_OUT + 1.0
		light.spot_angle = 44.0
		light.shadow_enabled = false
		add_child(light)
		light.position = Vector3(wide * ((index + 0.5) / UPLIGHTS - 0.5), 0.3, UPLIGHT_OUT)
		light.basis = Basis.looking_at(Vector3(0.0, HIGH * 0.5 - 0.3, -UPLIGHT_OUT), Vector3.UP)


func _cloth(part: String, cloth: ArrayMesh, material: Material, holder: Node3D) -> void:
	var drawn := MeshInstance3D.new()
	drawn.name = part
	drawn.mesh = cloth
	drawn.material_override = material
	drawn.layers |= 1 << (AUDITORIUM.OWN_LAYER - 1)
	drawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(drawn)
