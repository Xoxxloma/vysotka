## The lift for people of the tiers over the workshops (LiftLook): a sill flush with the floor and a metal lip down
## into the well, a low see-through grille, closed doors laid flat on the wall past the shaft with the floor's arrow
## over them, a cabin with no cargo, an even light - no yellow-black, no blinking lamp. The materials, the grille's
## pattern and the models are the heirs' (office_lift.gd, palace_lift.gd). No class_name: preload it.
extends LiftLook

const DIAL := preload("res://art/lift_dial.gd")
const NORTH := Vector2(0.0, -1.0)
## The sill's width and rise over the floor (the floor under it never shows through), the lip's: a bright line round
## the dark, down the well's wall.
const SILL := 0.3
const SILL_RISE := 0.012
const LIP := 0.05
const LIP_RISE := 0.03
const LIP_DROP := 0.14
## The grille: its height, its line past the hole's edge (over the sill, a body's width off the one that stands at the
## edge), its posts and about how long a panel is.
const FENCE_HIGH := 0.9
const FENCE_OUT := 0.2
const POST := 0.07
const PANEL := 1.05
const RAIL := 0.045
const BAR := 0.03
## The doors laid on the wall: this deep out of it - thinner than the cabin's gap to the well (CABIN_MARGIN), it goes
## by clear of them.
const PORTAL_DEEP := 0.12
const CABIN_MARGIN := 0.18
## Nothing that looks like a way out near a way out: the doors' edge at least this far from a door's or a way in's;
## off a thing on the wall by this.
const FROM_DOORS := 2.0
const FROM_THINGS := 0.7
## The arrow with no doors under it, this high on the wall.
const DIAL_ALONE := 2.0
## Its room on the wall from this height, over the dado's rail.
const DIAL_ROOM := 1.0
## Behind the cabin's back panels: their gaps look onto it, not onto the lit wall.
const BACK := 0.03

var _box := BoxMesh.new()


# --- the heirs' --------------------------------------------------------------

func _sill() -> Material:
	return null


func _metal() -> Material:
	return null


func _post() -> Material:
	return null


## One panel of the grille between its rails, `width` long; `frame` its middle's foot, +X along it, +Z out.
func _panel(_parts: ScaffoldLook.Parts, _frame: Transform3D, _width: float) -> void:
	pass


## The models (PropModels), "" none: the cabin, the share of its height its floor is at; the doors, their height in
## the room (m).
func _cabin_prop() -> String:
	return ""


func _floor_share() -> float:
	return 0.0


func _portal_prop() -> String:
	return ""


func _portal_high() -> float:
	return 0.0


## The arrow over the doors: its hub's height, its half disc's radius (m).
func _dial_at() -> Vector2:
	return Vector2(DIAL_ALONE, 0.3)


# --- the contract ------------------------------------------------------------

func rim(edge: Node3D, hole: Rect2, top: float, open: Array[Vector2], railings: bool) -> void:
	var parts := ScaffoldLook.Parts.new()
	for side in open:
		var out := Vector3(side.x, 0.0, side.y)
		var along := Vector3.UP.cross(out)
		var run := Vector2(along.x, along.z)
		var middle := hole.get_center() + side * hole.size * 0.5
		var frame := Transform3D(Basis(along, Vector3.UP, out), Vector3(middle.x, top, middle.y))
		var half := absf(run.dot(hole.size)) * 0.5
		# The corners belong to the north and south sides: no two faces lie in one plane there.
		var first := side.y != 0.0
		var low := open.has(-run)
		var high := open.has(run)
		_strip(parts, frame, half, Vector2(0.0, SILL), Vector2(-0.02, SILL_RISE), low and first, high and first, _sill())
		_strip(parts, frame, half, Vector2(0.0, LIP), Vector2(-LIP_DROP, LIP_RISE), low and first, high and first, _metal())
		if railings:
			_fence(parts, frame, Vector2(-half, half), low, high, first)
	parts.commit(edge)


## A strip along a side `half` long each way: from `across.x` to `across.y` out of the hole, from `rise.x` to `rise.y`
## high; round a corner where `low` / `high`.
func _strip(parts: ScaffoldLook.Parts, frame: Transform3D, half: float, across: Vector2, rise: Vector2, low: bool, high: bool, material: Material) -> void:
	var from := -half - (across.y if low else 0.0)
	var to := half + (across.y if high else 0.0)
	_bar(parts, frame, Vector3(to - from, rise.y - rise.x, across.y - across.x), Vector3((from + to) * 0.5, (rise.x + rise.y) * 0.5, (across.x + across.y) * 0.5), material)


func _fence(parts: ScaffoldLook.Parts, frame: Transform3D, span: Vector2, low: bool, high: bool, first: bool) -> void:
	# Round a corner to the next open side; against a wall, a post's half off it.
	var from := span.x + (-FENCE_OUT if low else POST * 0.5)
	var to := span.y + (FENCE_OUT if high else -POST * 0.5)
	var panels := maxi(roundi((to - from) / PANEL), 1)
	var width := (to - from) / panels
	for i in panels + 1:
		# A corner's post once: the north's and the south's.
		if not first and ((i == 0 and low) or (i == panels and high)):
			continue
		var x := from + width * i
		_bar(parts, frame, Vector3(POST, FENCE_HIGH, POST), Vector3(x, FENCE_HIGH * 0.5, FENCE_OUT), _post())
		_bar(parts, frame, Vector3(POST * 1.3, 0.05, POST * 1.3), Vector3(x, FENCE_HIGH + 0.025, FENCE_OUT), _metal())
	for i in panels:
		var foot := frame.translated_local(Vector3(from + width * (float(i) + 0.5), 0.0, FENCE_OUT))
		var clear := width - POST
		_bar(parts, foot, Vector3(clear, RAIL, RAIL), Vector3(0.0, FENCE_HIGH - RAIL, 0.0), _metal())
		_bar(parts, foot, Vector3(clear, RAIL * 0.7, RAIL * 0.7), Vector3(0.0, 0.1, 0.0), _post())
		_panel(parts, foot, clear)


## A box of `size` at `at` in `frame`, turned `turn` about the frame's +Z.
func _bar(parts: ScaffoldLook.Parts, frame: Transform3D, size: Vector3, at: Vector3, material: Material, turn: float = 0.0) -> void:
	parts.add(_box, frame * Transform3D(Basis(Vector3.BACK, turn).scaled_local(size), at), material)


## The doors on the wall past the shaft - closed, with no light of theirs - where there is a wall and room on it, and
## the floor's arrow (alone where there is none for the doors). Only the look: the wall holds the bodies.
func landing(layout: RoomLayout, hole: Rect2, top: float, open: Array[Vector2]) -> Node3D:
	if open.has(NORTH):
		return null
	var root := Node3D.new()
	root.name = "Landing"
	root.position = Vector3(hole.get_center().x, top, hole.position.y)
	var hub := Vector2(DIAL_ALONE, _dial_at().y)
	var out := 0.02
	if _has_doors(layout, hole):
		var box := PropModels.bounds_of(_portal_prop())
		var scale := _portal_high() / maxf(box.size.y, 0.001)
		var doors := _model(PropModels.scene_of(_portal_prop()), box, Vector3(scale, scale, PORTAL_DEEP / maxf(box.size.z, 0.001)))
		doors.name = "Doors"
		doors.position.z += PORTAL_DEEP * 0.5
		root.add_child(doors)
		hub = _dial_at()
		out = PORTAL_DEEP
	var dial := DIAL.new().setup(hub.y, _metal(), light())
	dial.name = "Dial"
	dial.position = Vector3(0.0, hub.x, out)
	root.add_child(dial)
	return root


func on_wall(layout: RoomLayout, hole: Rect2) -> AABB:
	if ShaftLook.open_sides(layout, hole).has(NORTH):
		return AABB()
	var radius := _dial_at().y
	# (Down past the pilasters' middle: none behind the arrow.)
	var size := Vector2(radius * 2.0, DIAL_ALONE + radius - DIAL_ROOM)
	var low := DIAL_ROOM
	if _has_doors(layout, hole):
		size = Vector2(_doors_half() * 2.0, _portal_high())
		low = 0.0
	return AABB(Vector3(hole.get_center().x - size.x * 0.5, low, hole.position.y - PORTAL_DEEP), Vector3(size.x, size.y, PORTAL_DEEP * 3.0))


## Half the doors' width (m).
func _doors_half() -> float:
	var box := PropModels.bounds_of(_portal_prop())
	return box.size.x * _portal_high() / maxf(box.size.y, 0.001) * 0.5


## Room on the far wall over the middle of `hole` for the doors: no door nor way in within FROM_DOORS of their edge,
## no window, no thing on the wall there.
func _has_doors(layout: RoomLayout, hole: Rect2) -> bool:
	if PropModels.scene_of(_portal_prop()) == null:
		return false
	var x := hole.get_center().x
	var half := _doors_half()
	var wall := -layout.size.y * 0.5
	for points: PackedVector2Array in [layout.doors, layout.entry_points]:
		for at in points:
			if absf(at.y - wall) < 0.5 and absf(at.x - x) < half + Door.WIDTH * 0.5 + FROM_DOORS:
				return false
	for points: PackedVector2Array in [layout.panels, layout.pipes]:
		for at in points:
			if absf(at.y - wall) < 0.5 and absf(at.x - x) < half + FROM_THINGS:
				return false
	for window: float in ClassicHall.windows_of(layout).get("north", []):
		if absf(window - x) < half + ClassicPlan.WINDOW.x * 0.5:
			return false
	return true


func tell(at: Node3D, along: float, up: bool) -> void:
	if at != null:
		(at.get_node(^"Dial") as DIAL).tell(along, up)


func calm(at: Node3D) -> void:
	if at != null:
		(at.get_node(^"Dial") as DIAL).calm()


func cabin(size: Vector2) -> Node3D:
	var root := Node3D.new()
	root.name = FreightLift.CABIN_NAME
	var scene := PropModels.scene_of(_cabin_prop())
	if scene != null:
		var box := PropModels.bounds_of(_cabin_prop())
		var inner := size - Vector2(CABIN_MARGIN, CABIN_MARGIN) * 2.0
		var scale := minf(inner.x / maxf(box.size.x, 0.001), inner.y / maxf(box.size.z, 0.001))
		var model := _model(scene, box, Vector3.ONE * scale)
		model.name = "Model"
		root.add_child(model)
		var parts := ScaffoldLook.Parts.new()
		var body := box.size * scale
		_bar(parts, Transform3D.IDENTITY, Vector3(body.x * 0.96, body.y * 0.85, BACK), Vector3(0.0, body.y * 0.45, -body.z * 0.5 - BACK * 0.5), _post())
		parts.commit(root)
	return root


func cabin_floor(made: Node3D) -> float:
	var model := made.get_node_or_null(^"Model") as Node3D
	return PropModels.bounds_of(_cabin_prop()).size.y * model.scale.y * _floor_share() if model != null else 0.0


## `scene` at `scale`, the middle of its `box`'s foot on 0.
static func _model(scene: PackedScene, box: AABB, scale: Vector3) -> Node3D:
	var model := scene.instantiate() as Node3D
	PropLight.lift(model)
	model.scale = scale
	model.position = Vector3(-box.get_center().x, -box.position.y, -box.get_center().z) * scale
	return model
