## The things the neighbours hold (jug, string bag, case, milk can, the radio ham's set): a node each, origin at the
## grip, +Y up, front -Z, on its own model (model()) or primitives; plain household tones, no red, teal or glow.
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
	&"set": Color(0.22, 0.21, 0.2),
	&"dial": Color(0.6, 0.56, 0.46),
}

## The injector's body (m): thick enough to read from the top camera.
const INJECTOR_RADIUS := 0.032
## Its needle's tip ahead of the grip (m, along -Z).
const INJECTOR_TIP := 0.34

static var _paints: Dictionary = {}


static func paint(key: StringName) -> StandardMaterial3D:
	if not _paints.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = COLORS[key]
		material.roughness = 0.8
		_paints[key] = material
	return _paints[key]


## Thing `kind` (one of make()'s), its grip at its origin; null for none. Its own
## model when there is one (model()), else its primitives.
static func make(kind: StringName) -> Node3D:
	var own := model(kind)
	if own != null:
		return own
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
			add_box(thing, Vector3(0.08, 0.2, 0.07), Vector3(0.02, -0.16, -0.04), &"bread")
		&"case":
			# The data case by its handle.
			add_box(thing, Vector3(0.1, 0.03, 0.025), Vector3(0.0, -0.02, 0.0), &"steel_dark")
			add_box(thing, Vector3(0.42, 0.3, 0.09), Vector3(0.0, -0.18, 0.0), &"case")
			add_box(thing, Vector3(0.43, 0.02, 0.095), Vector3(0.0, -0.06, 0.0), &"steel")
		&"can":
			# A milk can by its bail.
			_cylinder(thing, 0.006, 0.006, 0.16, Vector3(0.0, -0.04, 0.0), &"steel_dark", Vector3(0.0, 0.0, PI * 0.5))
			_cylinder(thing, 0.07, 0.07, 0.05, Vector3(0.0, -0.1, 0.0), &"steel")
			_cylinder(thing, 0.07, 0.13, 0.08, Vector3(0.0, -0.165, 0.0), &"steel")
			_cylinder(thing, 0.13, 0.13, 0.26, Vector3(0.0, -0.335, 0.0), &"steel")
		&"set":
			# The radio ham's set in both hands, its aerial up.
			add_box(thing, Vector3(0.24, 0.13, 0.11), Vector3(0.0, -0.02, -0.04), &"set")
			_cylinder(thing, 0.025, 0.025, 0.02, Vector3(0.06, -0.01, -0.1), &"dial", Vector3(PI * 0.5, 0.0, 0.0))
			add_box(thing, Vector3(0.1, 0.05, 0.01), Vector3(-0.05, 0.0, -0.1), &"dial")
			_cylinder(thing, 0.004, 0.004, 0.36, Vector3(0.1, 0.22, -0.02), &"steel")
		&"injector":
			# The hero's repair kit (art/revive_look.gd adds its teal window) - held by its back end, body
			# and needle out ahead of the fist along -Z; long and of light steel to show by his dark hood.
			_cylinder(thing, 0.016, 0.016, 0.04, Vector3(0.0, 0.0, 0.02), &"steel_dark", Vector3(PI * 0.5, 0.0, 0.0))
			_cylinder(thing, INJECTOR_RADIUS, INJECTOR_RADIUS, 0.26, Vector3(0.0, 0.0, -0.13), &"steel", Vector3(PI * 0.5, 0.0, 0.0))
			_cylinder(thing, INJECTOR_RADIUS, 0.012, 0.03, Vector3(0.0, 0.0, -0.275), &"steel_dark", Vector3(PI * 0.5, 0.0, 0.0))
			_cylinder(thing, 0.004, 0.004, 0.05, Vector3(0.0, 0.0, -0.315), &"steel", Vector3(PI * 0.5, 0.0, 0.0))
		_:
			thing.free()
			return null
	ArtToon.attach(thing)
	return thing


## The big things' own models (assets/props/held/<model>/model.glb, in the game at MODEL_PATH). FITS: a
## kind's [its model, its longest side (metres, near the primitive's), held by its middle (between the hands)
## or else hung by its top from the palm, its turn before the fit]. The briefcase's model is broad along X:
## a quarter turn about up lays it along his leg.
const MODEL_PATH := "res://art/props/held_%s/model.glb"
const ALONG_LEG := Basis(Vector3(0.0, 0.0, -1.0), Vector3(0.0, 1.0, 0.0), Vector3(1.0, 0.0, 0.0))
const FITS: Dictionary[StringName, Array] = {
	&"jug": ["jug", 0.41, false, Basis.IDENTITY],
	&"string_bag": ["string_bag", 0.36, false, Basis.IDENTITY],
	&"case": ["briefcase", 0.42, false, ALONG_LEG],
	&"can": ["milk_can", 0.47, false, Basis.IDENTITY],
	&"set": ["radio_set", 0.36, true, Basis.IDENTITY],
}
## A model thing's mark: its model's name.
const MODEL_META := &"held_model"
## A kind's glb where it is not MODEL_PATH's (a test points one at another model).
static var models: Dictionary[StringName, String] = {}


## `kind`'s own model fitted to its FITS, its grip at its origin; null when it has no glb in the game (its
## primitives then). Its toon the primitives' (ArtToon's, its ink round it): the neighbours' warm toon drew
## Meshy's grey glass and steel white from the top camera, no edge to read them by.
static func model(kind: StringName) -> Node3D:
	if not FITS.has(kind):
		return null
	var path: String = models.get(kind, MODEL_PATH % FITS[kind][0])
	if not ResourceLoader.exists(path):
		return null
	var scene := load(path) as PackedScene
	var body := scene.instantiate() as Node3D if scene != null else null
	if body == null:
		return null
	body.basis = FITS[kind][3]
	var box := _bounds(body, Transform3D.IDENTITY)
	var fit := float(FITS[kind][1]) / maxf(box.get_longest_axis_size(), 0.001)
	var grip := box.get_center()
	if not bool(FITS[kind][2]):
		grip.y = box.end.y
	body.basis = body.basis.scaled(Vector3.ONE * fit)
	body.position = -grip * fit
	var thing := Node3D.new()
	thing.name = "Held_%s" % kind
	thing.set_meta(MODEL_META, FITS[kind][0])
	thing.add_child(body)
	for node in thing.find_children("*", "GeometryInstance3D", true, false):
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ArtToon.attach(thing)
	return thing


## The meshes under `node` (`at`: its transform so far), one box.
static func _bounds(node: Node, at: Transform3D) -> AABB:
	var box := AABB()
	var seen := false
	var here := at * (node as Node3D).transform if node is Node3D else at
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		box = here * (node as MeshInstance3D).get_aabb()
		seen = true
	for child in node.get_children():
		var inner := _bounds(child, here)
		if inner.size != Vector3.ZERO:
			box = box.merge(inner) if seen else inner
			seen = true
	return box


static func add_box(parent: Node3D, size: Vector3, at: Vector3, key: StringName, turn: Vector3 = Vector3.ZERO) -> void:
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
