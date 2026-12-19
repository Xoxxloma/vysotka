## Task 35.7 (slice 2; tasks/35-neighbours.md): the things the neighbours hold -
## the moonshiner's jug, the queue's string bag, case and milk can, the radio ham's
## set (task 59.3: the foreman's spanner gone - the author: «для передовика проще
## убрать ключ из руки»). Each a node whose origin is the grip (its hand's
## palm), +Y up, its front -Z; worn hanging from the hand or held between the hands
## (NeighbourLook keeps it there each frame). Plain household tones: no red, teal
## or violet, no glow. Task 38.9 (the author 10 Dec: «крупные в меши, мелкие
## наверное вообще убрать»): the small ones gone (the snitch's notebook and pencil,
## the storekeeper's ledger and keys, the lecturer's pointer and charter, the
## fixer's kefir); the big ones on their own models (model(): the jug, the string
## bag, the case, the milk can, the set), their primitives when a glb
## is not there.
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
		&"set":
			# The radio ham's set in both hands, its aerial up.
			_box(thing, Vector3(0.24, 0.13, 0.11), Vector3(0.0, -0.02, -0.04), &"set")
			_cylinder(thing, 0.025, 0.025, 0.02, Vector3(0.06, -0.01, -0.1), &"dial", Vector3(PI * 0.5, 0.0, 0.0))
			_box(thing, Vector3(0.1, 0.05, 0.01), Vector3(-0.05, 0.0, -0.1), &"dial")
			_cylinder(thing, 0.004, 0.004, 0.36, Vector3(0.1, 0.22, -0.02), &"steel")
		&"injector":
			# Task 80.5: the hero's repair kit (art/revive_look.gd adds its teal window) -
			# held by its back end, its body and needle out ahead of the fist along -Z;
			# long and of light steel, so it shows from the top camera by his dark hood.
			_cylinder(thing, 0.016, 0.016, 0.04, Vector3(0.0, 0.0, 0.02), &"steel_dark", Vector3(PI * 0.5, 0.0, 0.0))
			_cylinder(thing, INJECTOR_RADIUS, INJECTOR_RADIUS, 0.26, Vector3(0.0, 0.0, -0.13), &"steel", Vector3(PI * 0.5, 0.0, 0.0))
			_cylinder(thing, INJECTOR_RADIUS, 0.012, 0.03, Vector3(0.0, 0.0, -0.275), &"steel_dark", Vector3(PI * 0.5, 0.0, 0.0))
			_cylinder(thing, 0.004, 0.004, 0.05, Vector3(0.0, 0.0, -0.315), &"steel", Vector3(PI * 0.5, 0.0, 0.0))
		_:
			thing.free()
			return null
	ArtToon.attach(thing)
	return thing


## Task 38.9: the big things' own models (the lead's Meshy pass, 870ab88b:
## assets/props/held/<model>/model.glb, its copy in the game at MODEL_PATH as the
## finds' of 35.8). FITS: a kind's [its model, its longest side (metres, near the
## primitive's), held by its middle (between the hands) or else hung by its top from
## the palm, its turn before the fit]. The
## string bag's lumps and spike (its side views) the top camera does not show: the
## author chose it over its primitive by 38.9's frames (A/B). Task 40.9 (the author:
## «чемодан почему-то развернут параллельно передней половине тела а должен идти
## вдоль»): the briefcase's model is broad along X, thin along Z - hung as it came,
## its broad side faced his front; a quarter turn about up lays it along his leg.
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


## `kind`'s own model fitted to its FITS, its grip at its origin; null when it has no
## glb in the game (its primitives then). Its toon the primitives' (ArtToon's, its
## ink round it): the neighbours' warm toon (AllyLook.warm) drew Meshy's grey glass
## and steel white from the top camera, no edge to read them by (38.9's frames).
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


## Task 35.7 with dev1's finds (35.8, FindLook): the goods the residents stand by
## - the queue's rations in stacks (they queue for the upgrades: «Пайки»), the
## storekeeper's cassettes in rows on a steel shelf («Кассеты»). The finds' own
## models (no light, ring or hologram: those the finds' alone); null for none.
const RATION_STACKS: Array[Vector3] = [Vector3(-0.2, 0.0, 0.0), Vector3(0.42, 0.0, 0.1)]
const RATION_HIGH := 0.31
const SHELF := Vector3(0.95, 1.2, 0.42)
const SHELF_LEVELS: Array[float] = [0.06, 0.46, 0.86]
const CASSETTES_A_SHELF := 4
const CASSETTE_SCALE := 0.5
## The finds' lifted paints dimmed this much on the goods (under the vestibule's
## lamp the rations' paper glared white; the finds on the floor keep theirs).
const GOODS_DIM := 0.6

## The dimmed paints, by their paint's id - weak (polish backlog 30): a copy goes
## with the goods that wear it.
static var _dimmed: Dictionary[int, WeakRef] = {}


static func goods(kind: StringName) -> Node3D:
	var goods_node := Node3D.new()
	goods_node.name = "Goods_%s" % kind
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(kind)
	match kind:
		&"ration_stack":
			for k in RATION_STACKS.size():
				for level in 2 - k:
					var ration := FindLook.model(FindLook.Kind.RATION)
					if ration == null:
						goods_node.free()
						return null
					ration.position = RATION_STACKS[k] + Vector3(0.0, float(level) * RATION_HIGH, 0.0)
					ration.rotation.y = rng.randf_range(-0.25, 0.25)
					goods_node.add_child(ration)
		&"cassette_shelf":
			for x: float in [-SHELF.x * 0.5, SHELF.x * 0.5]:
				for z: float in [-SHELF.z * 0.5, SHELF.z * 0.5]:
					_box(goods_node, Vector3(0.035, SHELF.y, 0.035), Vector3(x, SHELF.y * 0.5, z), &"steel_dark")
			for level in SHELF_LEVELS:
				_box(goods_node, Vector3(SHELF.x, 0.025, SHELF.z), Vector3(0.0, level, 0.0), &"steel")
				for k in CASSETTES_A_SHELF:
					var cassette := FindLook.model(FindLook.Kind.CASSETTE)
					if cassette == null:
						goods_node.free()
						return null
					cassette.scale = Vector3.ONE * CASSETTE_SCALE
					# Lying across the shelf (its long axis X turned to its depth).
					cassette.rotation.y = PI * 0.5
					cassette.position = Vector3(-SHELF.x * 0.375 + float(k) * SHELF.x * 0.25, level + 0.0125, 0.0)
					goods_node.add_child(cassette)
		_:
			goods_node.free()
			return null
	# Props of the room, not figures: no toon (the finds' models lifted by FindLook
	# as every prop, dimmed here; the shelf's parts in their plain paints).
	for node in goods_node.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null or mesh.material_override != null:
			continue
		for surface in mesh.mesh.get_surface_count():
			var paint := mesh.get_active_material(surface) as StandardMaterial3D
			if paint == null:
				continue
			var ref: WeakRef = _dimmed.get(paint.get_instance_id())
			var dim := ref.get_ref() as StandardMaterial3D if ref != null else null
			if dim == null:
				dim = paint.duplicate() as StandardMaterial3D
				dim.albedo_color = Color(paint.albedo_color.r * GOODS_DIM, paint.albedo_color.g * GOODS_DIM, paint.albedo_color.b * GOODS_DIM, paint.albedo_color.a)
				_dimmed[paint.get_instance_id()] = weakref(dim)
			mesh.set_surface_override_material(surface, dim)
	return goods_node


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
