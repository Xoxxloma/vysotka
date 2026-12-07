## Tier 2, No. 51 (tier2.md §6, the lead): the shift's big plan board over the
## Brigade's arena - not generated: the plan board's model (No. 50) PLAN_SCALE
## times its file with its dots DOT_SCALE times a board's (the whole board scaled), so
## the model is MODEL_SCALE (x2.5) of its file and «ПЛАН N %» (HUD_PLAN, the
## foreman's board's) stands still in its panel, letters DOT_SCALE times the wall's.
## It hangs by two cables from the unseen ceiling at the north wall beside the
## door, over the north-west lathe (AssemblyHall.SHIFT_BOARD): from the game's
## camera it covers the wall behind it, never the floor (the lead: no dissolve),
## and stands beside the wall's board over the door, not on it. Brigade tells it
## the plan, «ДОСРОЧНО» and the plan failed; the wall's board keeps the events
## and its own slogans between them (Brigade._plan_board).
class_name ShiftBoard
extends LedBoard

## The model x2.5 of its file: its panel PLAN_SCALE of the file (its columns),
## the board DOT_SCALE (its dots and letters).
const MODEL_SCALE := 2.5
const DOT_SCALE := 1.32
const SCALE := MODEL_SCALE / DOT_SCALE
## Its cables up from its case's top corners into the unseen ceiling.
const CABLE_RISE := 6.0
const CABLE_RADIUS := 0.012
const CABLE_COLOR := Color(0.12, 0.12, 0.13)
const NAME := "ShiftBoard"


## Hangs the shift's board at `at` (x, z of the room; its case's bottom `low`
## over the floor) under `look`, facing +Z (into the room from the north wall).
static func hang(look: Node3D, at: Vector2, low: float) -> ShiftBoard:
	var board := ShiftBoard.new()
	board.name = NAME
	board.plan_case = true
	board.plan_scale = SCALE
	board.seed = 51
	board.scale = Vector3.ONE * DOT_SCALE
	var box := ObstacleLook.bounds_of(PLAN_MODEL)
	# Its middle (the panel's, its origin) so its case's bottom is at `low`.
	var under := (PLAN_PANEL.get_center().y - box.position.y) * MODEL_SCALE
	board.position = Vector3(at.x, low + under, at.y)
	look.add_child(board)
	return board


func _ready() -> void:
	super()
	still = true
	_hang_cables()


## Two cables from its case's top corners straight up (its own space: the board
## scaled DOT_SCALE, the case MODEL_SCALE of its file).
func _hang_cables() -> void:
	var box := ObstacleLook.bounds_of(PLAN_MODEL)
	if box.size == Vector3.ONE:
		return
	var material := StandardMaterial3D.new()
	material.albedo_color = CABLE_COLOR
	material.roughness = 0.7
	var top := (box.end.y - PLAN_PANEL.get_center().y) * plan_scale
	var half := (box.size.x * 0.5 - 0.06) * plan_scale
	# The case's middle off the panel's (its origin), and its depth's middle.
	var middle := (box.get_center().x - PLAN_PANEL.get_center().x) * plan_scale
	var depth := (PLAN_FRONT - PLAN_BACK) * 0.5 * plan_scale
	for side: float in [-1.0, 1.0]:
		var cable := MeshInstance3D.new()
		cable.name = "Cable%d" % (0 if side < 0.0 else 1)
		var rod := CylinderMesh.new()
		rod.top_radius = CABLE_RADIUS / DOT_SCALE
		rod.bottom_radius = CABLE_RADIUS / DOT_SCALE
		rod.height = CABLE_RISE / DOT_SCALE
		rod.radial_segments = 6
		cable.mesh = rod
		cable.material_override = material
		cable.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cable.position = Vector3(middle + side * half, top + rod.height * 0.5, depth)
		add_child(cable)
