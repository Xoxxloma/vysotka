extends RefCounted

## Task 31.9c (rules §8ял.9, the author on the gallery's edge: «непонятно,
## неуместно, на звёзды непохоже»): tier 1's collapse to the floor below fenced
## off for now - posts every FENCE_STEP along it, a span of two boards or a tape
## (the yellow and the white of a works' tape, no red), the slab's rebar out over
## the edge every REBAR_STEP.
const FENCE_STEP := 2.0
const FENCE_IN := 0.25
const FENCE_POST := Vector3(0.08, 1.0, 0.08)
const FENCE_BOARD := Vector2(0.03, 0.12)
const FENCE_BOARDS_AT: Array[float] = [0.42, 0.82]
const FENCE_TAPE_AT := 0.7
const FENCE_TAPE_STRIPE := 0.3
const FENCE_TAPE_SHARE := 0.4
const COLOR_FENCE_WOOD := Color(0.42, 0.3, 0.18)
const COLOR_FENCE_POST := Color(0.3, 0.22, 0.14)
const COLOR_TAPE_YELLOW := Color(0.92, 0.88, 0.18)
const COLOR_TAPE_WHITE := Color(0.93, 0.93, 0.88)
const REBAR_STEP := 1.6
const COLOR_REBAR := Color(0.35, 0.2, 0.12)


## Task 31.9c: the collapse's fence and its rebar - tier 1's only (tier 2's
## trench has its steel edge and rails, EnvTargets). Along `item`'s y from `from` to
## `to`, FENCE_IN on the floor's side of the edge; its drop the side of larger y
## (`edge`). The number of things placed.
static func build(look: Node3D, item: Dictionary, layout: RoomLayout, index: int) -> int:
	# (Tier 2's form by its id - no preload of WorkshopFloor here: it reads RoomLook, a cycle.)
	if String(layout.id).begins_with(RoomTemplates.T2_PREFIX):
		return 0
	var y := float(item.get("y", 0.0))
	var from := float(item.get("from", -10.0))
	var to := float(item.get("to", 10.0))
	var edge: Rect2 = item.get("edge", Rect2(from, y, to - from, 1.0))
	var out := 1.0 if edge.get_center().y > y else -1.0
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([y, from, to, index, &"collapse"])
	var fence := Node3D.new()
	fence.name = "CollapseFence%d" % index
	look.add_child(fence)
	var wood := _paint(COLOR_FENCE_WOOD, 0.9)
	var post_paint := _paint(COLOR_FENCE_POST, 0.95)
	var yellow := _paint(COLOR_TAPE_YELLOW, 0.7)
	var white := _paint(COLOR_TAPE_WHITE, 0.7)
	var rust := _paint(COLOR_REBAR, 0.8)
	var z := y - out * FENCE_IN
	var placed := 0
	var x := from + FENCE_STEP * 0.5
	var last_post := INF
	while x < to - 0.3:
		var post_at := Vector3(x + rng.randf_range(-0.15, 0.15), FENCE_POST.y * 0.5, z + rng.randf_range(-0.05, 0.05))
		_box(fence, "Post", FENCE_POST, post_at, Vector3(rng.randf_range(-4.0, 4.0), 0.0, rng.randf_range(-4.0, 4.0)), post_paint)
		placed += 1
		if is_finite(last_post):
			var span_from := last_post
			var span_to := post_at.x
			var length := span_to - span_from
			var middle := (span_from + span_to) * 0.5
			if rng.randf() < FENCE_TAPE_SHARE:
				# The tape, a little slack, in stripes.
				var stripes := maxi(int(length / FENCE_TAPE_STRIPE), 1)
				for k in stripes:
					var at_x := span_from + (k + 0.5) * length / stripes
					var sag := 0.08 * sin(PI * (k + 0.5) / stripes)
					_box(fence, "Tape", Vector3(length / stripes, 0.06, 0.01), Vector3(at_x, FENCE_TAPE_AT - sag, z), Vector3.ZERO, yellow if k % 2 == 0 else white)
				placed += 1
			else:
				for height in FENCE_BOARDS_AT:
					if rng.randf() < 0.15:
						continue
					_box(fence, "Board", Vector3(length + 0.2, FENCE_BOARD.y, FENCE_BOARD.x), Vector3(middle, height + rng.randf_range(-0.05, 0.05), z + 0.05),
							Vector3(0.0, rng.randf_range(-2.0, 2.0), rng.randf_range(-4.0, 4.0)), wood)
					placed += 1
		last_post = post_at.x
		x += FENCE_STEP
	# The slab's rebar out over the edge, bent down.
	x = from + REBAR_STEP * rng.randf_range(0.3, 1.0)
	while x < to - 0.2:
		var reach := rng.randf_range(0.3, 0.7)
		var tilt := rng.randf_range(15.0, 45.0)
		_box(fence, "Rebar", Vector3(0.025, 0.025, reach), Vector3(x, 0.04, y + out * reach * 0.45), Vector3(-out * tilt, rng.randf_range(-20.0, 20.0), 0.0), rust)
		placed += 1
		x += REBAR_STEP * rng.randf_range(0.6, 1.4)
	return placed


static func _paint(colour: Color, roughness: float) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = colour
	paint.roughness = roughness
	return paint


static func _box(parent: Node3D, box_name: String, size: Vector3, at: Vector3, degrees: Vector3, paint: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.name = box_name
	node.mesh = mesh
	node.material_override = paint
	node.position = at
	node.rotation_degrees = degrees
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
