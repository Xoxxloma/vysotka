## The drum's flat marks on the floor (art bible, section 2): rings, lanes, bolts and arcs a module's shot leaves - each
## fades and goes by advance(). One a hero's effects (ModuleEffects), its marks its holder's children; a module's
## effect draws them through its Shot. No class_name: preload("res://drum/floor_traces_look.gd").
extends RefCounted

## Seconds on screen, height above the floor, thickness.
const TRACE_SEC := 0.35
const CHAIN_TRACE_SEC := 0.15
const TRACE_HEIGHT := 0.06
const RING_WIDTH := 0.25
const BOLT_HEIGHT := 1.0
const BOLT_WIDTH := 0.14
const SELF_RING_RADIUS := 1.1
const SECTOR_SEGMENTS := 12
const TRACE_ALPHA := 0.75
## A ring is at its last size this many times sooner than it is gone.
const GROW_PACE := 2.5
## Closer than this a lane has no direction of its own (Shot.POINT_BLANK).
const POINT_BLANK := 0.05


## A flat mark that fades and is removed by advance().
class Trace:
	extends MeshInstance3D

	## Rings start at this share of their size and open up; 1 keeps the size.
	var grow_from: float = 1.0
	## The share of their size they come to: under grow_from they close in.
	var grow_to: float = 1.0
	## The scale at full size (a ring is a flattened torus).
	var base_scale: Vector3 = Vector3.ONE
	var _life: float = 0.0
	var _left: float = 0.0
	var _alpha: float = 1.0
	var _material: StandardMaterial3D

	func begin(p_mesh: Mesh, color: Color, seconds: float) -> void:
		mesh = p_mesh
		_material = StandardMaterial3D.new()
		_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_material.cull_mode = BaseMaterial3D.CULL_DISABLED
		_material.albedo_color = color
		material_override = _material
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF  # Appears in place: interpolation would smear it from the origin.
		_alpha = color.a
		_life = maxf(seconds, 0.001)
		_left = _life

	## True when the trace is over.
	func advance(delta: float) -> bool:
		_left -= delta
		if _left <= 0.0:
			return true
		var done := 1.0 - _left / _life
		_material.albedo_color.a = _alpha * (1.0 - done)
		if not is_equal_approx(grow_from, grow_to):
			var size := lerpf(grow_from, grow_to, minf(done * GROW_PACE, 1.0))
			scale = base_scale * Vector3(size, 1.0, size)
		return false


## The node the marks are children of.
var _holder: Node
var _traces: Array[Trace] = []
## A lane's way while its two ends are one point (strip, place_strip): the last ram's - the lunge's lane lies so too.
var lane_way: Vector3 = Vector3.FORWARD


func _init(holder: Node) -> void:
	_holder = holder


## One step of game time: each timed mark fades, an ended one goes.
func advance(delta: float) -> void:
	for i in range(_traces.size() - 1, -1, -1):
		var trace := _traces[i]
		if not is_instance_valid(trace):
			_traces.remove_at(i)
		elif trace.advance(delta):
			_traces.remove_at(i)
			trace.queue_free()


## A mark of `mesh` at `at`; `timed` false - its caller times it (keep() once it is begun anew).
func add(mesh: Mesh, color: Color, seconds: float, at: Transform3D, timed: bool = true) -> Trace:
	var trace := Trace.new()
	trace.name = "Trace"
	trace.begin(mesh, Color(color, TRACE_ALPHA), seconds)
	_holder.add_child(trace)
	trace.global_transform = at
	if timed:
		_traces.append(trace)
	return trace


## `trace` (begun anew) fades and goes from now on as the timed ones do.
func keep(trace: Trace) -> void:
	_traces.append(trace)


## A ring on the floor; `grow_from` below 1 makes it open up from that share.
func ring(centre: Vector3, radius: float, color: Color, seconds: float, grow_from: float) -> Trace:
	var torus := TorusMesh.new()
	torus.outer_radius = maxf(radius, RING_WIDTH)
	torus.inner_radius = maxf(radius - RING_WIDTH, 0.01)
	torus.rings = 48
	torus.ring_segments = 4
	var trace := add(torus, color, seconds, Transform3D(Basis.IDENTITY, centre + Vector3(0.0, TRACE_HEIGHT, 0.0)))
	# A torus is a tube: flattened, it is a ring painted on the floor.
	trace.base_scale = Vector3(1.0, 0.1, 1.0)
	trace.grow_from = grow_from
	trace.scale = trace.base_scale * Vector3(grow_from, 1.0, grow_from)
	return trace


## The mark of a module that acts on the hero himself, round `centre` (flat): in his teal, whatever the module.
func self_ring(centre: Vector3) -> void:
	ring(centre, SELF_RING_RADIUS, Palette.HERO, TRACE_SEC, 0.2)


## A lane on the floor from `from` to `to`, `direction` its way while the two are one point. `seconds` 0: the
## caller times it.
func strip(from: Vector3, to: Vector3, width: float, color: Color, seconds: float, direction: Vector3) -> Trace:
	var box := BoxMesh.new()
	box.size = Vector3(1.0, 0.04, 1.0)
	var trace := add(box, color, maxf(seconds, 0.001), Transform3D.IDENTITY, seconds > 0.0)
	place_strip(trace, from, to, width, direction)
	return trace


## `trace` (a lane) laid from `from` to `to`, `direction` its way while the two are one point.
func place_strip(trace: Trace, from: Vector3, to: Vector3, width: float, direction: Vector3) -> void:
	var along := to - from
	var length := maxf(along.length(), 0.05)
	var way := along.normalized() if along.length() >= POINT_BLANK else direction
	var basis := Basis.looking_at(way, Vector3.UP).scaled_local(Vector3(width, 1.0, length))
	trace.global_transform = Transform3D(basis, (from + to) * 0.5 + Vector3(0.0, TRACE_HEIGHT, 0.0))


## A straight bolt between two points at chest height.
func bolt(from: Vector3, to: Vector3, color: Color) -> void:
	var along := to - from
	if along.length() < POINT_BLANK:
		return
	var box := BoxMesh.new()
	box.size = Vector3(BOLT_WIDTH, BOLT_WIDTH, along.length())
	var at := Transform3D(
		Basis.looking_at(along.normalized(), Vector3.UP), (from + to) * 0.5 + Vector3(0.0, BOLT_HEIGHT, 0.0)
	)
	add(box, color, CHAIN_TRACE_SEC, at)


## A filled arc on the floor before `aim`.
func sector(centre: Vector3, aim: Vector3, reach: float, half_arc: float, color: Color) -> void:
	var fan := ImmediateMesh.new()
	fan.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var previous := Vector3.FORWARD.rotated(Vector3.UP, -half_arc) * reach
	for i in range(1, SECTOR_SEGMENTS + 1):
		var angle := lerpf(-half_arc, half_arc, float(i) / SECTOR_SEGMENTS)
		var next := Vector3.FORWARD.rotated(Vector3.UP, angle) * reach
		fan.surface_add_vertex(Vector3.ZERO)
		fan.surface_add_vertex(previous)
		fan.surface_add_vertex(next)
		previous = next
	fan.surface_end()
	var at := Transform3D(Basis.looking_at(aim, Vector3.UP), centre + Vector3(0.0, TRACE_HEIGHT, 0.0))
	add(fan, color, TRACE_SEC, at)
