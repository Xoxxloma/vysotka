## Task 105.3: the stand-ins of tier 4's hazards' props till their models come
## in (task 105.2): Godot's boxes in the palace's colours (tier4.md §1.0 «Цвет и
## свет»: dark wood and graphite, muted old gilt - hue 0.10-0.13, saturation
## 0.30-0.53, value up to 0.55 - no burgundy, no signal colour). Also the
## materials of tier 4's hazards' own looks (chandelier, footlights, batten,
## traps), one a colour, kept for the game (engineering §7).
## No class_name: preload("res://rooms/palace/palace_stand_ins.gd").
extends RefCounted

const NAME := "PalaceStandIn"
const COLOR_WOOD := Color(0.2, 0.15, 0.12)
const COLOR_GILT := Color(0.52, 0.44, 0.29)
const COLOR_GRAPHITE := Color(0.15, 0.15, 0.16)
const COLOR_STEEL := Color(0.4, 0.41, 0.43)
const COLOR_BOARD := Color(0.3, 0.31, 0.32)
const COLOR_CRATE := Color(0.33, 0.26, 0.18)
const COLOR_TUBE := Color(0.45, 0.45, 0.44)
## The cold neutral white of the palace's light (tier4.md: saturation up to 0.05,
## blue over green by 0.03 at most) and the dim amber of its service tech.
const COLOR_COLD := Color(0.94, 0.95, 0.96)
const COLOR_AMBER := Color(1.0, 0.62, 0.3)
const GILT_BAND := 0.06

static var _materials: Dictionary[Color, StandardMaterial3D] = {}
static var _glows: Dictionary[Color, StandardMaterial3D] = {}


## The stand-in of `model` (palace_hazards.gd's names) at `size` (x, height,
## depth), its bottom on 0, its back at -z/2.. +z/2 round 0 (as EnvTarget._model
## sets a model: centred).
static func make(model: String, size: Vector3) -> Node3D:
	var holder := Node3D.new()
	holder.name = NAME
	match model:
		"palace_panel_switch":
			_panel(holder, size)
		"palace_cooling_grille":
			_grille(holder, size)
		"palace_fireworks_crate":
			_crate(holder, size)
		"palace_dumbwaiter_hatch":
			_dumbwaiter(holder, size)
		"palace_prompter_box":
			_prompter(holder, size)
		_:
			holder.add_child(box("Body", size, Vector3(0.0, size.y * 0.5, 0.0), COLOR_GRAPHITE))
	return holder


## A tall panel of dark wood in a gilt frame, one door of it open to the room
## (hinged on its left), the switchboard behind it grey.
static func _panel(holder: Node3D, size: Vector3) -> void:
	holder.add_child(box("Back", Vector3(size.x, size.y, size.z * 0.5), Vector3(0.0, size.y * 0.5, -size.z * 0.25), COLOR_WOOD))
	_frame(holder, Vector2(size.x, size.y), 0.0, 0.02)
	var board := Vector2(size.x * 0.7, size.y * 0.42)
	holder.add_child(box("Board", Vector3(board.x, board.y, 0.06), Vector3(0.0, size.y * 0.52, 0.03), COLOR_BOARD))
	for index in 3:
		holder.add_child(box("Breaker%d" % index, Vector3(0.12, 0.16, 0.05), Vector3((index - 1) * 0.22, size.y * 0.56, 0.08), COLOR_GRAPHITE))
	var door := box("Door", Vector3(size.x * 0.5, size.y * 0.5, 0.04), Vector3(0.0, 0.0, 0.0), COLOR_WOOD)
	var hinge := Node3D.new()
	hinge.name = "Hinge"
	hinge.position = Vector3(-size.x * 0.5, size.y * 0.52, 0.05)
	hinge.rotation.y = -1.9
	door.position = Vector3(size.x * 0.25, 0.0, 0.0)
	hinge.add_child(door)
	holder.add_child(hinge)


## A grille of dark fins in a gilt frame.
static func _grille(holder: Node3D, size: Vector3) -> void:
	holder.add_child(box("Back", Vector3(size.x, size.y, size.z * 0.5), Vector3(0.0, size.y * 0.5, -size.z * 0.25), COLOR_GRAPHITE))
	_frame(holder, Vector2(size.x, size.y), 0.0, 0.02)
	var fins := 7
	for index in fins:
		var y := size.y * (0.12 + 0.76 * float(index) / float(fins - 1))
		holder.add_child(box("Fin%d" % index, Vector3(size.x - GILT_BAND * 3.0, 0.04, 0.08), Vector3(0.0, y, 0.0), COLOR_STEEL))


## A wooden crate, its lid's rim, a row of grey tubes on top, a short fuse.
static func _crate(holder: Node3D, size: Vector3) -> void:
	holder.add_child(box("Crate", Vector3(size.x, size.y * 0.85, size.z), Vector3(0.0, size.y * 0.425, 0.0), COLOR_CRATE))
	for side: float in [-1.0, 1.0]:
		holder.add_child(box("Slat", Vector3(size.x + 0.02, 0.06, 0.04), Vector3(0.0, size.y * 0.3, side * size.z * 0.5), COLOR_WOOD))
	for index in 6:
		var tube := CylinderMesh.new()
		tube.top_radius = 0.05
		tube.bottom_radius = 0.05
		tube.height = size.y * 0.3
		tube.material = material(COLOR_TUBE)
		var mesh := MeshInstance3D.new()
		mesh.name = "Tube%d" % index
		mesh.mesh = tube
		mesh.position = Vector3((float(index % 3) - 1.0) * 0.18, size.y * 0.85 + tube.height * 0.5 - 0.05, (floorf(index / 3.0) - 0.5) * 0.18)
		holder.add_child(mesh)


## A dumbwaiter's hatch in a wall: a gilt frame, a grey steel door slid half up.
static func _dumbwaiter(holder: Node3D, size: Vector3) -> void:
	holder.add_child(box("Back", Vector3(size.x, size.y, size.z * 0.4), Vector3(0.0, size.y * 0.5, -size.z * 0.3), COLOR_GRAPHITE))
	_frame(holder, Vector2(size.x, size.y), 0.0, 0.0)
	holder.add_child(box("Door", Vector3(size.x - GILT_BAND * 2.0, size.y * 0.45, 0.04), Vector3(0.0, size.y * 0.72, 0.0), COLOR_STEEL))


## A low box of dark wood with a curved hood (a slab tilted) over a small
## screen of cold white.
static func _prompter(holder: Node3D, size: Vector3) -> void:
	holder.add_child(box("Box", Vector3(size.x * 0.8, size.y * 0.75, size.z * 0.8), Vector3(0.0, size.y * 0.375, 0.0), COLOR_WOOD))
	var hood := box("Hood", Vector3(size.x, 0.06, size.z * 0.7), Vector3(0.0, size.y * 0.9, -size.z * 0.05), COLOR_WOOD)
	hood.rotation.x = -0.35
	holder.add_child(hood)
	var screen := box("Screen", Vector3(size.x * 0.45, 0.2, 0.03), Vector3(0.0, size.y * 0.8, size.z * 0.2), COLOR_COLD)
	screen.material_override = glow(COLOR_COLD)
	holder.add_child(screen)
	holder.add_child(box("Rim", Vector3(size.x * 0.84, GILT_BAND, size.z * 0.84), Vector3(0.0, size.y * 0.75, 0.0), COLOR_GILT))


## A gilt frame round a wall thing of `size` (x, height), its face at `z`,
## raised `lift` over its bottom.
static func _frame(holder: Node3D, size: Vector2, lift: float, z: float) -> void:
	var band := GILT_BAND
	for bar: Array in [
		[Vector3(size.x, band, 0.05), Vector3(0.0, lift + band * 0.5, z)],
		[Vector3(size.x, band, 0.05), Vector3(0.0, lift + size.y - band * 0.5, z)],
		[Vector3(band, size.y, 0.05), Vector3(-size.x * 0.5 + band * 0.5, lift + size.y * 0.5, z)],
		[Vector3(band, size.y, 0.05), Vector3(size.x * 0.5 - band * 0.5, lift + size.y * 0.5, z)],
	]:
		holder.add_child(box("Gilt", bar[0], bar[1], COLOR_GILT))


static func box(node_name: String, size: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
	var shape := BoxMesh.new()
	shape.size = size
	shape.material = material(color)
	var mesh := MeshInstance3D.new()
	mesh.name = node_name
	mesh.mesh = shape
	mesh.position = at
	return mesh


## One lit material a colour, kept for the game (engineering §7).
static func material(color: Color) -> StandardMaterial3D:
	if not _materials.has(color):
		var made := StandardMaterial3D.new()
		made.albedo_color = color
		made.roughness = 0.6
		if color.a < 1.0:
			made.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			made.roughness = 0.15
		_materials[color] = made
	return _materials[color]


## One unshaded glowing material a colour, kept for the game.
static func glow(color: Color) -> StandardMaterial3D:
	if not _glows.has(color):
		var made := StandardMaterial3D.new()
		made.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		made.albedo_color = color
		if color.a < 1.0:
			made.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_glows[color] = made
	return _glows[color]
