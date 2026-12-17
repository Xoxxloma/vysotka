## Task 72 (design.md §8яэ.4): the Kadrovik's look - A PROTOTYPE till his model, after
## the author's concept 1А (assets/characters/kadrovik/concept/concept_a_1.png): his
## corner desk of grey stand-in boxes (a front leg and a side leg), the file on its
## corner as thick as he is, «ПОСТОРОННИЙ» on it; the stamp's paw hanging from the
## ceiling (a rod, an arm, the head over the desk; primitives); the hologram glass round desk and man - cold
## white, see-through, no blue, no teal (the hero's), «ПРИЁМ ЗАКРЫТ» over it while
## it stands; his line over his head. The man is the Nomenklatura man's model in
## his seat (the scene's Look). Of rules nothing here: the Kadrovik says.
extends RefCounted

const GLASS_RADIUS := 2.05
const GLASS_HEIGHT := 2.7
## Cold white, see-through; its flash at a refused blow.
const COLOR_GLASS := Color(0.9, 0.91, 0.92, 0.16)
const COLOR_GLASS_FLASH := Color(0.95, 0.95, 0.96, 0.5)
const COLOR_DESK := Color(0.24, 0.25, 0.27)
const COLOR_FILE := Color(0.62, 0.55, 0.42)
const COLOR_PAW := Color(0.22, 0.22, 0.24)
const COLOR_LINE := Color(0.92, 0.93, 0.95)
## The corner desk: its front leg before him, its side leg at his left (he faces +z).
const DESK := Vector3(2.8, 0.8, 0.9)
const DESK_AT := Vector3(0.2, 0.4, 0.8)
const DESK_SIDE := Vector3(0.9, 0.8, 2.0)
const DESK_SIDE_AT := Vector3(-1.25, 0.4, -0.15)
const LINE_HEIGHT := 3.3
const FLASH_SEC := 0.18

var glass: MeshInstance3D
var sign_label: Label3D
var line: Label3D
var _glass_material: StandardMaterial3D
var _flash_left: float = 0.0
var _line_left: float = 0.0


## His things under `visual` (they turn with him: the desk in front).
func build(visual: Node3D, owner: Node3D) -> void:
	visual.add_child(_box("Desk", DESK, DESK_AT, COLOR_DESK))
	visual.add_child(_box("DeskSide", DESK_SIDE, DESK_SIDE_AT, COLOR_DESK))
	# The file on the desk's front corner, its cover up: «ПОСТОРОННИЙ».
	visual.add_child(_box("File", Vector3(0.75, 0.55, 0.95), Vector3(0.95, 0.8 + 0.275, 0.85), COLOR_FILE))
	var cover := Label3D.new()
	cover.name = "FileCover"
	cover.text = "ПОСТОРОННИЙ"
	cover.font_size = 40
	cover.pixel_size = 0.004
	cover.modulate = Color(0.15, 0.12, 0.1)
	cover.outline_size = 0
	cover.position = Vector3(0.95, 1.36, 0.85)
	cover.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	visual.add_child(cover)
	# The paw from the ceiling: a rod down, an arm out over the desk, the stamp's head.
	visual.add_child(_box("PawRod", Vector3(0.2, 1.4, 0.2), Vector3(-0.6, 4.1, -0.9), COLOR_PAW))
	visual.add_child(_box("PawArm", Vector3(0.16, 0.16, 2.0), Vector3(-0.6, 3.4, 0.0), COLOR_PAW))
	visual.add_child(_box("PawHead", Vector3(0.55, 0.3, 0.45), Vector3(-0.6, 3.1, 0.9), COLOR_PAW))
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
	sign_label.text = _text(&"KADR_GLASS", "ПРИЁМ ЗАКРЫТ")
	sign_label.modulate = Color(0.95, 0.95, 0.96)
	sign_label.position = Vector3(0.0, GLASS_HEIGHT + 0.25, 0.0)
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


static func _text(key: StringName, fallback: String) -> String:
	var text := Strings.of(key)
	return fallback if text == String(key) else text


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
