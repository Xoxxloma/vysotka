## The Kadrovik's look (design.md §8яэ.4), a prototype of primitives till his model: a corner desk of his with the
## file «ПОСТОРОННИЙ» and the stamp's paw from the ceiling (desk(): one at each of his places, KadrDesks); his own -
## the cold white hologram glass (no blue, no teal) with «ПРИЁМ ЗАКРЫТ» over it while it stands, his line. The man is
## the Nomenklatura man's model in his seat.
extends RefCounted

const GLASS_RADIUS := 2.05
const GLASS_HEIGHT := 2.7
## The sign's middle this high over the glass (m).
const SIGN_OVER := 0.4
## Cold white, see-through; its flash at a refused blow.
const COLOR_GLASS := Color(0.9, 0.91, 0.92, 0.16)
const COLOR_GLASS_FLASH := Color(0.95, 0.95, 0.96, 0.5)
const COLOR_DESK := Color(0.24, 0.25, 0.27)
const COLOR_FILE := Color(0.62, 0.55, 0.42)
const COLOR_PAW := Color(0.22, 0.22, 0.24)
const COLOR_LINE := Color(0.92, 0.93, 0.95)
## The corner desk round its seat (he looks along -z): the desk at his back, by the wall, its side leg at his left hand.
const DESK := Vector3(2.8, 0.8, 0.9)
const DESK_AT := Vector3(0.2, 0.4, 0.8)
const DESK_SIDE := Vector3(0.9, 0.8, 2.0)
const DESK_SIDE_AT := Vector3(-1.25, 0.4, -0.15)
## His line's place: the free floor before the desk, this far from the hero's spot at it - over his head stand his
## glass's sign and the HUD's row of the room.
const LINE_BEFORE := 0.6
const LINE_HEIGHT := 0.3
## At a desk by a side wall the line is this much nearer the camera (m): off him and off the hero before the desk.
const LINE_ASIDE := 2.4
const FLASH_SEC := 0.18
## The desk's part with the paw from the ceiling.
const PAW := ^"Paw"

var glass: MeshInstance3D
var sign_label: Label3D
var line: Label3D
var _glass_material: StandardMaterial3D
var _flash_left: float = 0.0
var _line_left: float = 0.0


## A desk of his round its seat: the desk with its side leg (`mirrored` - at his right hand), the file on its corner,
## the paw over it.
static func desk(mirrored: bool) -> Node3D:
	var out := Node3D.new()
	out.name = "Desk"
	var hand := Vector3(-1.0 if mirrored else 1.0, 1.0, 1.0)
	out.add_child(_box("Top", DESK, DESK_AT * hand, COLOR_DESK))
	out.add_child(_box("Side", DESK_SIDE, DESK_SIDE_AT * hand, COLOR_DESK))
	# The file on the desk's corner, its cover up: «ПОСТОРОННИЙ».
	out.add_child(_box("File", Vector3(0.75, 0.55, 0.95), Vector3(0.95, 0.8 + 0.275, 0.85) * hand, COLOR_FILE))
	var cover := Label3D.new()
	cover.name = "FileCover"
	cover.text = "ПОСТОРОННИЙ"
	cover.font_size = 40
	cover.pixel_size = 0.004
	cover.modulate = Color(0.15, 0.12, 0.1)
	cover.outline_size = 0
	cover.position = Vector3(0.95, 1.36, 0.85) * hand
	cover.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	out.add_child(cover)
	# The paw from the ceiling: a rod down, an arm out over the desk, the stamp's head.
	var paw := Node3D.new()
	paw.name = String(PAW)
	out.add_child(paw)
	paw.add_child(_box("PawRod", Vector3(0.2, 1.4, 0.2), Vector3(-0.6, 4.1, -0.9) * hand, COLOR_PAW))
	paw.add_child(_box("PawArm", Vector3(0.16, 0.16, 2.0), Vector3(-0.6, 3.4, 0.0) * hand, COLOR_PAW))
	paw.add_child(_box("PawHead", Vector3(0.55, 0.3, 0.45), Vector3(-0.6, 3.1, 0.9) * hand, COLOR_PAW))
	return out


## His own things on `owner`: the glass, its sign, his line.
func build(owner: Node3D) -> void:
	_glass_material = StandardMaterial3D.new()
	_glass_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glass_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glass_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_glass_material.albedo_color = COLOR_GLASS
	var tube := CylinderMesh.new()
	tube.top_radius = GLASS_RADIUS
	tube.bottom_radius = GLASS_RADIUS
	tube.height = GLASS_HEIGHT
	tube.cap_top = false
	tube.cap_bottom = false
	tube.material = _glass_material
	glass = MeshInstance3D.new()
	glass.name = "Glass"
	glass.mesh = tube
	glass.position.y = GLASS_HEIGHT * 0.5
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	owner.add_child(glass)
	sign_label = _label("GlassSign", 48)
	sign_label.text = Strings.world(&"KADR_GLASS")
	sign_label.modulate = Color(0.95, 0.95, 0.96)
	sign_label.position = Vector3(0.0, GLASS_HEIGHT + SIGN_OVER, 0.0)
	owner.add_child(sign_label)
	line = _label("KadrLine", 50)
	line.modulate = COLOR_LINE
	line.position = Vector3(0.0, LINE_HEIGHT, 0.0)
	line.visible = false
	owner.add_child(line)


## The glass up (standing, the sign over it) or out.
func set_glass(up: bool) -> void:
	if glass != null:
		glass.visible = up
	if sign_label != null:
		sign_label.visible = up


## A blow refused: the glass flashes.
func flash_glass() -> void:
	_flash_left = FLASH_SEC
	if _glass_material != null:
		_glass_material.albedo_color = COLOR_GLASS_FLASH


func say(text: String, seconds: float) -> void:
	if line == null or text == "":
		return
	line.text = text
	line.visible = true
	_line_left = seconds


func line_text() -> String:
	return line.text if line != null and line.visible else ""


func tick(delta: float) -> void:
	if _flash_left > 0.0:
		_flash_left -= delta
		if _flash_left <= 0.0 and _glass_material != null:
			_glass_material.albedo_color = COLOR_GLASS
	if _line_left > 0.0:
		_line_left -= delta
		if _line_left <= 0.0 and line != null:
			line.visible = false


static func _label(label_name: String, size: int) -> Label3D:
	var label := Label3D.new()
	label.name = label_name
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.font_size = size
	label.outline_size = 12
	label.pixel_size = 0.01
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return label


static func _box(box_name: String, size: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = box_name
	var box := BoxMesh.new()
	box.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.8
	box.material = material
	mesh.mesh = box
	mesh.position = at
	return mesh
