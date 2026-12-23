## «Студия»'s stage (§8яе.1) built in a room: the stage, stands of silent tenants, the cameras, the boards of the
## Host's news and the audience's word (LedBoard). StudioRoom lays the room and this thing on it (RoomThings.STUDIO_STAGE,
## its entry empty): its node is the stage's, the rest under it.
class_name StudioLook
extends RoomThing

## The barrier's look: low, its glass over it.
const RAMP_HEIGHT := 0.9
const GLASS_HEIGHT := 0.9
## The boards over the stage: the news (LED_T3_*, short enough to stand whole, never run) and the applause.
const NEWS_AT := Vector3(-2.5, 3.4, -6.9)
const NEWS_LENGTH := 8.0
const APPLAUSE_AT := Vector3(5.6, 3.4, -6.9)
const APPLAUSE_LENGTH := 2.6
## The tenants on the stands: rows of dark silhouettes.
const SILHOUETTE_ROWS := 2
const SILHOUETTE_STEP := 0.9
const COLOR_STAGE := Color(0.13, 0.13, 0.16)
const COLOR_RAMP := Color(0.2, 0.2, 0.23)
const COLOR_GLASS := Color(0.7, 0.8, 0.86, 0.18)
const COLOR_STAND := Color(0.16, 0.15, 0.17)
const COLOR_TENANT := Color(0.06, 0.06, 0.07)
const COLOR_CAMERA := Color(0.22, 0.22, 0.25)
## Its nodes, found by these names.
const STAGE_NODE := "StudioLook"
const NEWS_NODE := "StudioNews"
const APPLAUSE_NODE := "StudioApplause"


func lay(_layout: RoomLayout, _entry: Dictionary) -> void:
	name = STAGE_NODE


## The studio's own nodes, in the room: the stage's floor and its ramp with the glass, the stands with their
## tenants, the cameras, the boards. Built in the grey too (the tests see them).
func _ready() -> void:
	var stage := self
	_box(stage, "Floor", Vector3(StudioRoom.STAGE.get_center().x, 0.15, StudioRoom.STAGE.get_center().y), Vector3(StudioRoom.STAGE.size.x, 0.3, StudioRoom.STAGE.size.y), COLOR_STAGE)
	_box(stage, "Ramp", Vector3(StudioRoom.RAMP.get_center().x, RAMP_HEIGHT * 0.5, StudioRoom.RAMP.get_center().y), Vector3(StudioRoom.RAMP.size.x, RAMP_HEIGHT, StudioRoom.RAMP.size.y), COLOR_RAMP)
	var glass := _box(stage, "Glass", Vector3(StudioRoom.RAMP.get_center().x, RAMP_HEIGHT + GLASS_HEIGHT * 0.5, StudioRoom.RAMP.get_center().y), Vector3(StudioRoom.RAMP.size.x, GLASS_HEIGHT, 0.04), COLOR_GLASS)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for index in StudioRoom.STANDS.size():
		var rect := StudioRoom.STANDS[index]
		var stand := Node3D.new()
		stand.name = "Stand%d" % index
		stage.add_child(stand)
		# Two steps of the stand, the tenants in rows on them, facing the middle.
		var inner := 1.0 if index == 0 else -1.0
		for row in SILHOUETTE_ROWS:
			var depth := rect.size.x / SILHOUETTE_ROWS
			var x := rect.position.x + depth * (row + 0.5) if index == 0 else rect.end.x - depth * (row + 0.5)
			var step_height := 0.35 + 0.35 * (SILHOUETTE_ROWS - 1 - row)
			_box(stand, "Step%d" % row, Vector3(x, step_height * 0.5, rect.get_center().y), Vector3(depth, step_height, rect.size.y), COLOR_STAND)
			var count := floori(rect.size.y / SILHOUETTE_STEP)
			for seat in count:
				var z := rect.position.y + SILHOUETTE_STEP * (seat + 0.5)
				var tenant := _capsule(stand, "Tenant%d_%d" % [row, seat], Vector3(x, step_height + 0.55, z), COLOR_TENANT)
				tenant.rotation.y = PI * 0.5 * inner
	for index in StudioRoom.CAMERAS.size():
		var rect := StudioRoom.CAMERAS[index]
		var camera := Node3D.new()
		camera.name = "Camera%d" % index
		stage.add_child(camera)
		_box(camera, "Tripod", Vector3(rect.get_center().x, 0.7, rect.get_center().y), Vector3(0.25, 1.4, 0.25), COLOR_CAMERA)
		_box(camera, "Body", Vector3(rect.get_center().x, 1.55, rect.get_center().y), Vector3(0.7, 0.45, 0.45), COLOR_CAMERA)
	# The boards dark till the Host's news or the audience's word (none of the house's notices).
	for each: Array in [[NEWS_NODE, NEWS_AT, NEWS_LENGTH], [APPLAUSE_NODE, APPLAUSE_AT, APPLAUSE_LENGTH]]:
		var board := LedBoard.new()
		board.name = each[0]
		board.position = each[1]
		board.length = each[2]
		stage.add_child(board)
		board.show_still("")


## The studio's news board (null off the studio).
static func news_of(arena: Node) -> LedBoard:
	return arena.find_child(NEWS_NODE, true, false) as LedBoard if arena != null else null


static func applause_of(arena: Node) -> LedBoard:
	return arena.find_child(APPLAUSE_NODE, true, false) as LedBoard if arena != null else null


static func _box(parent: Node3D, node_name: String, at: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = node_name
	var box := BoxMesh.new()
	box.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.8
	if color.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.metallic_specular = 0.9
		material.roughness = 0.1
	box.material = material
	mesh.mesh = box
	mesh.position = at
	parent.add_child(mesh)
	return mesh


static func _capsule(parent: Node3D, node_name: String, at: Vector3, color: Color) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = node_name
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.22
	capsule.height = 1.1
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 1.0
	capsule.material = material
	mesh.mesh = capsule
	mesh.position = at
	parent.add_child(mesh)
	return mesh
