## Task 35.7 (slice 2; tasks/35-neighbours.md): the things the neighbours hold -
## made here of primitives (no Meshy): the moonshiner's jug, the queue's string
## bag, case and milk can, the snitch's notebook and pencil, the radio ham's set,
## the foreman's spanner, the storekeeper's ledger and keys, the lecturer's pointer
## and charter, the off-shift fixer's kefir (on the floor). Each a node whose origin is the grip (its hand's palm), +Y up,
## its front -Z; worn hanging from the hand or held upright (NeighbourLook keeps it
## there each frame). Plain household tones: no red, teal or violet, no glow.
## No class_name: preload("res://art/held_things.gd").
extends RefCounted

## Their paints (made once a game: sources of their toons, ArtToon's).
const COLORS: Dictionary[StringName, Color] = {
	&"glass": Color(0.4, 0.39, 0.34),
	&"brew": Color(0.5, 0.47, 0.4),
	&"string": Color(0.26, 0.23, 0.18),
	&"orange": Color(0.62, 0.38, 0.15),
	&"bread": Color(0.5, 0.36, 0.22),
	&"case": Color(0.2, 0.19, 0.18),
	&"steel": Color(0.42, 0.43, 0.44),
	&"steel_dark": Color(0.22, 0.23, 0.24),
	&"cover": Color(0.32, 0.25, 0.18),
	&"paper": Color(0.56, 0.54, 0.48),
	&"olive": Color(0.28, 0.3, 0.2),
	&"wood": Color(0.38, 0.27, 0.16),
	&"set": Color(0.22, 0.21, 0.2),
	&"dial": Color(0.6, 0.56, 0.46),
	&"brass": Color(0.46, 0.42, 0.3),
}

static var _paints: Dictionary = {}


static func paint(key: StringName) -> StandardMaterial3D:
	if not _paints.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = COLORS[key]
		material.roughness = 0.8
		_paints[key] = material
	return _paints[key]


## Thing `kind` (one of make()'s), its grip at its origin; null for none.
static func make(kind: StringName) -> Node3D:
	var thing := Node3D.new()
	thing.name = "Held_%s" % kind
	match kind:
		&"jug":
			# A big jug of the brew held by its neck: the body below the hand.
			_cylinder(thing, 0.022, 0.022, 0.1, Vector3(0.0, -0.05, 0.0), &"glass")
			_cylinder(thing, 0.05, 0.12, 0.08, Vector3(0.0, -0.13, 0.0), &"glass")
			_cylinder(thing, 0.12, 0.12, 0.24, Vector3(0.0, -0.29, 0.0), &"brew")
		&"string_bag":
			# A net bag on its handles: oranges and a loaf through its strings.
			_cylinder(thing, 0.008, 0.008, 0.14, Vector3(0.0, -0.07, 0.0), &"string")
			_ball(thing, Vector3(0.15, 0.17, 0.12), Vector3(0.0, -0.26, 0.0), &"string")
			_ball(thing, Vector3(0.07, 0.07, 0.07), Vector3(-0.06, -0.2, 0.05), &"orange")
			_ball(thing, Vector3(0.07, 0.07, 0.07), Vector3(0.05, -0.24, 0.07), &"orange")
			_box(thing, Vector3(0.08, 0.2, 0.07), Vector3(0.02, -0.16, -0.04), &"bread")
		&"case":
			# The data case by its handle.
			_box(thing, Vector3(0.1, 0.03, 0.025), Vector3(0.0, -0.02, 0.0), &"steel_dark")
			_box(thing, Vector3(0.42, 0.3, 0.09), Vector3(0.0, -0.18, 0.0), &"case")
			_box(thing, Vector3(0.43, 0.02, 0.095), Vector3(0.0, -0.06, 0.0), &"steel")
		&"can":
			# A milk can by its bail.
			_cylinder(thing, 0.006, 0.006, 0.16, Vector3(0.0, -0.04, 0.0), &"steel_dark", Vector3(0.0, 0.0, PI * 0.5))
			_cylinder(thing, 0.07, 0.07, 0.05, Vector3(0.0, -0.1, 0.0), &"steel")
			_cylinder(thing, 0.07, 0.13, 0.08, Vector3(0.0, -0.165, 0.0), &"steel")
			_cylinder(thing, 0.13, 0.13, 0.26, Vector3(0.0, -0.335, 0.0), &"steel")
		&"notebook":
			_box(thing, Vector3(0.1, 0.15, 0.016), Vector3(0.0, -0.05, -0.02), &"cover")
			_box(thing, Vector3(0.09, 0.14, 0.004), Vector3(0.0, -0.05, -0.03), &"paper")
		&"pencil":
			_cylinder(thing, 0.005, 0.005, 0.1, Vector3(0.0, -0.03, -0.02), &"wood")
		&"set":
			# The radio ham's set in both hands, its aerial up.
			_box(thing, Vector3(0.24, 0.13, 0.11), Vector3(0.0, -0.02, -0.04), &"set")
			_cylinder(thing, 0.025, 0.025, 0.02, Vector3(0.06, -0.01, -0.1), &"dial", Vector3(PI * 0.5, 0.0, 0.0))
			_box(thing, Vector3(0.1, 0.05, 0.01), Vector3(-0.05, 0.0, -0.1), &"dial")
			_cylinder(thing, 0.004, 0.004, 0.36, Vector3(0.1, 0.22, -0.02), &"steel")
		&"spanner":
			# The foreman's big spanner by its handle's end, its jaw down.
			_box(thing, Vector3(0.05, 0.46, 0.022), Vector3(0.0, -0.21, 0.0), &"steel")
			_cylinder(thing, 0.075, 0.075, 0.026, Vector3(0.0, -0.48, 0.0), &"steel", Vector3(PI * 0.5, 0.0, 0.0))
			_box(thing, Vector3(0.06, 0.07, 0.03), Vector3(0.0, -0.53, 0.0), &"steel_dark")
		&"ledger":
			_box(thing, Vector3(0.23, 0.31, 0.045), Vector3(0.0, -0.1, -0.02), &"olive")
			_box(thing, Vector3(0.22, 0.3, 0.035), Vector3(0.008, -0.1, -0.02), &"paper")
		&"keys":
			# His great bunch of keys on a ring.
			_cylinder(thing, 0.04, 0.04, 0.008, Vector3(0.0, -0.04, 0.0), &"steel_dark", Vector3(PI * 0.5, 0.0, 0.0))
			for k in 6:
				var turn := (float(k) - 2.5) * 0.22
				_box(thing, Vector3(0.012, 0.09, 0.004), Vector3(sin(turn) * 0.05, -0.1 - cos(turn) * 0.02, 0.0), &"brass" if k % 2 == 0 else &"steel", Vector3(0.0, 0.0, turn))
		&"pointer":
			# The lecturer's pointer by its end, down and forward.
			_cylinder(thing, 0.008, 0.004, 0.8, Vector3(0.0, -0.36, -0.17), &"wood", Vector3(-0.45, 0.0, 0.0))
		&"kefir":
			# The fixer's kefir by his feet: a glass bottle, its foil cap.
			_cylinder(thing, 0.035, 0.035, 0.18, Vector3(0.0, 0.09, 0.0), &"paper")
			_cylinder(thing, 0.022, 0.035, 0.05, Vector3(0.0, 0.205, 0.0), &"paper")
			_cylinder(thing, 0.023, 0.023, 0.012, Vector3(0.0, 0.235, 0.0), &"steel")
		&"charter":
			_box(thing, Vector3(0.2, 0.27, 0.07), Vector3(0.0, -0.08, -0.03), &"cover")
			_box(thing, Vector3(0.19, 0.26, 0.06), Vector3(0.006, -0.08, -0.03), &"paper")
		_:
			thing.free()
			return null
	ArtToon.attach(thing)
	return thing


static func _box(parent: Node3D, size: Vector3, at: Vector3, key: StringName, turn: Vector3 = Vector3.ZERO) -> void:
	var box := BoxMesh.new()
	box.size = size
	_part(parent, box, at, key, turn)


static func _cylinder(parent: Node3D, top: float, bottom: float, high: float, at: Vector3, key: StringName, turn: Vector3 = Vector3.ZERO) -> void:
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = top
	cylinder.bottom_radius = bottom
	cylinder.height = high
	cylinder.radial_segments = 10
	cylinder.rings = 1
	_part(parent, cylinder, at, key, turn)


static func _ball(parent: Node3D, size: Vector3, at: Vector3, key: StringName) -> void:
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	ball.radial_segments = 10
	ball.rings = 6
	var part := _part(parent, ball, at, key, Vector3.ZERO)
	part.scale = size


static func _part(parent: Node3D, mesh: Mesh, at: Vector3, key: StringName, turn: Vector3) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = paint(key)
	part.position = at
	part.rotation = turn
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	return part
