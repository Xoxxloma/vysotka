## A theatre's box past a side wall of the hall (docs/levels/tier4.md §1.1): a floor over the hall's, its back row
## higher, velvet walls panelled in muted gilt, a gilt architrave and tied portieres at its opening, a sconce, a dim
## cold light of its own, chairs. It has no ceiling, as no room has: the camera looks in from above, over a low wall on
## its own side. Built facing +Z, its opening's middle at its origin. No class_name: preload it.
extends Node3D

const PALACE := preload("res://art/palace_look.gd")
const STAND_INS := preload("res://rooms/palace/palace_stand_ins.gd")
const HIGH := ArenaFrame.WALL_HEIGHT
## The wall on the camera's side is cut to an armrest over the floor's back row.
const LOW := 1.35
const COLOR_FLOOR := Color(0.07, 0.065, 0.065)
const COLOR_WOOD := Color(0.13, 0.095, 0.08)
## The gilt (m): the architrave's width and depth, its outer lip; the walls' rail and cornice; a panel's strip.
const JAMB := Vector2(0.17, 0.07)
const LIP := Vector2(0.05, 0.12)
const BEAM_HIGH := 0.13
const RAIL := Vector2(0.05, 0.03)
const CORNICE := Vector2(0.12, 0.05)
const STRIP := 0.035
## A rail this high over the front floor; panels over it, a gap round each.
const RAIL_HIGH := 1.0
const PANEL_GAP := 0.14
const BACK_PANELS := 3
## A portiere: its width at the top, at its tie and at the floor; its folds, their depth; where its tie is.
const CURTAIN_TOP := 0.5
const CURTAIN_TIED := 0.2
const CURTAIN_FOOT := 0.34
const CURTAIN_FOLDS := 4
const CURTAIN_DEEP := 0.07
const CURTAIN_IN := 0.22
const CURTAIN_TIE := 1.25
const CURTAIN_HIGH := 2.86
const CHAIR := "palace_banquet_chair"
const CHAIR_HIGH := 1.0
const SCONCE := "palace_sconce"
const SCONCE_LIFT := 0.45
## Its light (tier4.md §1.0: dim, cold neutral white) reaches its own things alone: the render layer `layer`.
const LIGHT_ENERGY := 1.5
const LIGHT_RANGE := 3.6
const LIGHT_AT := Vector3(0.0, 2.45, -1.55)

## Its opening's width, how deep it is inside, its walls' thickness (m).
var wide: float = 3.0
var deep: float = PalaceRooms.BOX_DEEP
var wall: float = PalaceRooms.BOX_WALL
## The end of its own x the camera looks at (1 or -1): that wall is whole, the other low.
var far: float = 1.0
## Its chairs, in its own space (their feet).
var seats: Array[Vector3] = []
var velvet: Material
## The render layer of its light alone.
var layer: int = 0

var _parts := ScaffoldLook.Parts.new()


func _ready() -> void:
	_shell()
	_panels()
	_architrave()
	var holder := Node3D.new()
	holder.name = "Shell"
	add_child(holder)
	_parts.commit(holder)
	for side: float in [-1.0, 1.0]:
		_portiere(side)
	_chairs()
	_light()
	for node: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		node.layers |= 1 << (layer - 1)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _box(size: Vector3, at: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	_parts.add(mesh, Transform3D(Basis.IDENTITY, at), material)


## Its floors, its three walls and their dark cut tops.
func _shell() -> void:
	var dark := STAND_INS.material(COLOR_FLOOR)
	var cut := STAND_INS.material(RoomKit.COLOR_CUT)
	var outer := wide + wall * 2.0
	_box(Vector3(wide, PalaceRooms.BOX_FLOOR, deep), Vector3(0.0, PalaceRooms.BOX_FLOOR * 0.5, -deep * 0.5), dark)
	var step := deep * 0.42
	_box(Vector3(wide, PalaceRooms.BOX_BACK_FLOOR, step), Vector3(0.0, PalaceRooms.BOX_BACK_FLOOR * 0.5, -deep + step * 0.5), dark)
	_box(Vector3(outer, HIGH, wall), Vector3(0.0, HIGH * 0.5, -deep - wall * 0.5), velvet)
	_box(Vector3(outer, RoomKit.CUT_HEIGHT, wall), Vector3(0.0, HIGH + RoomKit.CUT_HEIGHT * 0.5, -deep - wall * 0.5), cut)
	var side_x := (wide + wall) * 0.5
	_box(Vector3(wall, HIGH, deep), Vector3(far * side_x, HIGH * 0.5, -deep * 0.5), velvet)
	_box(Vector3(wall, RoomKit.CUT_HEIGHT, deep), Vector3(far * side_x, HIGH + RoomKit.CUT_HEIGHT * 0.5, -deep * 0.5), cut)
	# The low wall: whole where the house's own wall ends beside it.
	var low := deep - ArenaFrame.WALL_THICKNESS
	_box(Vector3(wall, LOW, low), Vector3(-far * side_x, LOW * 0.5, -deep + low * 0.5), velvet)
	_box(Vector3(wall + 0.06, 0.06, low), Vector3(-far * side_x, LOW + 0.03, -deep + low * 0.5), STAND_INS.material(COLOR_WOOD))
	_box(Vector3(wall, HIGH, ArenaFrame.WALL_THICKNESS), Vector3(-far * side_x, HIGH * 0.5, -ArenaFrame.WALL_THICKNESS * 0.5), velvet)
	_box(Vector3(wall, RoomKit.CUT_HEIGHT, ArenaFrame.WALL_THICKNESS), Vector3(-far * side_x, HIGH + RoomKit.CUT_HEIGHT * 0.5, -ArenaFrame.WALL_THICKNESS * 0.5), cut)


## The gilt of the walls one sees, the back one and the far one: a rail, a cornice, a thin frame on each panel.
func _panels() -> void:
	var back := Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -deep))
	var side := Transform3D(Basis(Vector3.UP, -far * PI * 0.5), Vector3(far * wide * 0.5, 0.0, -deep * 0.5))
	for face: Array in [[back, wide, BACK_PANELS], [side, deep, BACK_PANELS - 1]]:
		var at: Transform3D = face[0]
		var length: float = face[1]
		var count: int = face[2]
		var rail_at := PalaceRooms.BOX_FLOOR + RAIL_HIGH
		_gilt(at, Vector3(length, RAIL.x, RAIL.y), Vector3(0.0, rail_at, RAIL.y * 0.5))
		_gilt(at, Vector3(length, CORNICE.x, CORNICE.y), Vector3(0.0, HIGH - CORNICE.x * 0.5, CORNICE.y * 0.5))
		var step := length / count
		var size := Vector2(step - PANEL_GAP * 2.0, HIGH - CORNICE.x - rail_at - PANEL_GAP * 2.0)
		for index in count:
			var middle := Vector3(-length * 0.5 + step * (index + 0.5), rail_at + PANEL_GAP + size.y * 0.5, STRIP * 0.25)
			for end: float in [-0.5, 0.5]:
				_gilt(at, Vector3(size.x, STRIP, STRIP * 0.5), middle + Vector3(0.0, size.y * end, 0.0))
				_gilt(at, Vector3(STRIP, size.y, STRIP * 0.5), middle + Vector3(size.x * end, 0.0, 0.0))


func _gilt(face: Transform3D, size: Vector3, at: Vector3) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	_parts.add(mesh, face * Transform3D(Basis.IDENTITY, at), PALACE.gilt())


## The gilt round the opening on the hall's side: two jambs with an outer lip and a slim beam at the wall's top.
func _architrave() -> void:
	var face := Transform3D.IDENTITY
	for side: float in [-1.0, 1.0]:
		var x := side * (wide + JAMB.x) * 0.5
		_gilt(face, Vector3(JAMB.x, HIGH, JAMB.y), Vector3(x, HIGH * 0.5, JAMB.y * 0.5))
		_gilt(face, Vector3(LIP.x, HIGH, LIP.y), Vector3(x + side * (JAMB.x - LIP.x) * 0.5, HIGH * 0.5, LIP.y * 0.5))
	_gilt(face, Vector3(wide + JAMB.x * 2.0, BEAM_HIGH, JAMB.y), Vector3(0.0, HIGH - BEAM_HIGH * 0.5, JAMB.y * 0.5))


## A portiere gathered at the jamb on `side`, tied with gilt.
func _portiere(side: float) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := CURTAIN_FOLDS * 6
	# [height, width] down the cloth.
	var rows: Array[Vector2] = [
		Vector2(CURTAIN_HIGH, CURTAIN_TOP), Vector2(2.2, CURTAIN_TOP * 0.92), Vector2(1.65, CURTAIN_TOP * 0.66), Vector2(CURTAIN_TIE, CURTAIN_TIED),
		Vector2(0.95, CURTAIN_TIED * 1.25), Vector2(PalaceRooms.BOX_FLOOR, CURTAIN_FOOT),
	]
	for row in rows.size():
		for step in steps + 1:
			var along := float(step) / steps
			# Gathered, its folds are deeper.
			var fold := CURTAIN_DEEP * (CURTAIN_TOP / maxf(rows[row].y, CURTAIN_TIED)) * 0.6 * cos(TAU * along * CURTAIN_FOLDS)
			tool.add_vertex(Vector3(side * (wide * 0.5 - rows[row].y * along), rows[row].x, -CURTAIN_IN + fold))
	for row in rows.size() - 1:
		for step in steps:
			var a := row * (steps + 1) + step
			var b := a + steps + 1
			for index: int in [a, b, a + 1, a + 1, b, b + 1] if side > 0.0 else [a, a + 1, b, a + 1, b + 1, b]:
				tool.add_index(index)
	tool.generate_normals()
	var cloth := MeshInstance3D.new()
	cloth.name = "PortiereFar" if side == far else "PortiereNear"
	cloth.mesh = tool.commit()
	cloth.material_override = velvet
	add_child(cloth)
	var band := BoxMesh.new()
	band.size = Vector3(CURTAIN_TIED + 0.05, 0.07, CURTAIN_DEEP * 4.0)
	band.material = PALACE.gilt()
	var tie := MeshInstance3D.new()
	tie.name = "Tie%s" % String(cloth.name).trim_prefix("Portiere")
	tie.mesh = band
	tie.position = Vector3(side * (wide - CURTAIN_TIED) * 0.5, CURTAIN_TIE, -CURTAIN_IN)
	add_child(tie)


## A chair at each of `seats`, one mesh of them all.
func _chairs() -> void:
	var scene := PropModels.scene_of(CHAIR)
	if scene == null or seats.is_empty():
		return
	var model := scene.instantiate() as Node3D
	var bounds := PropModels.bounds_of(CHAIR)
	var scale := CHAIR_HIGH / maxf(bounds.size.y, 0.001)
	var foot := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * scale), Vector3(-bounds.get_center().x, -bounds.position.y, -bounds.get_center().z) * scale)
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var chairs := MultiMesh.new()
		chairs.transform_format = MultiMesh.TRANSFORM_3D
		chairs.mesh = mesh.mesh
		chairs.instance_count = seats.size()
		var own := foot * ArtModel.to_root(mesh, model)
		for index in seats.size():
			chairs.set_instance_transform(index, Transform3D(Basis.IDENTITY, seats[index]) * own)
		var drawn := MultiMeshInstance3D.new()
		drawn.name = "Chairs"
		drawn.multimesh = chairs
		drawn.material_override = mesh.get_active_material(0)
		add_child(drawn, true)
	model.free()


func _light() -> void:
	PlaceLook.dress_kit(self, {"kit": SCONCE, "at": Vector2(0.0, -deep), "lift": SCONCE_LIFT}, 0)
	var lamp := OmniLight3D.new()
	lamp.name = "BoxLight"
	lamp.light_color = STAND_INS.COLOR_COLD
	lamp.light_energy = LIGHT_ENERGY
	lamp.omni_range = LIGHT_RANGE
	lamp.light_specular = 0.1
	lamp.shadow_enabled = false
	lamp.light_cull_mask = 1 << (layer - 1)
	lamp.position = LIGHT_AT
	add_child(lamp)
