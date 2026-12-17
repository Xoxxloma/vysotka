## Task 71 S11 (the lead: «серверный шкаф - как щиток, кулер - как труба с водой,
## бумажные кипы»; the critic's plan §2): tier 3's surroundings to throw into are
## tier 1's hazards with the institution's look - nothing of their rules changes
## (EnvTarget): the switchboard is a server cabinet standing at the wall (its old
## model), the steam pipe a water cooler (a grey stand-in of Godot's geometry,
## «заглушка» till the tier's models: a body, a bottle on top, a tap), the barrel
## a pile of paper (cardboard_stack) - it goes up in the barrel's blast.
## EnvTargets.build gives each its model on a place of tier 3 (Offices.on).
## No class_name: preload("res://rooms/office_hazards.gd").
extends RefCounted

const SERVER := "server_cabinet"
const COOLER := "office_cooler"
const PAPER := "cardboard_stack"
## The model each kind wears on tier 3.
const MODELS: Dictionary[StringName, String] = {
	EnvTarget.KIND_PANEL: SERVER, EnvTarget.KIND_PIPE: COOLER, EnvTarget.KIND_BARREL: PAPER,
}
## Each one's body (x, height, depth facing the room) and how high it stands.
const LOOKS: Dictionary[String, Array] = {
	SERVER: [Vector3(0.8, 2.0, 0.6), 0.0],
	COOLER: [Vector3(0.45, 1.3, 0.45), 0.0],
	PAPER: [Vector3(0.8, 1.0, 0.7), 0.0],
}
## The cooler's stand-in: a light grey body, a bottle of pale grey (no blue: the
## art bible's cold white), a dark tap - no signal's hue.
const COLOR_BODY := Color(0.7, 0.7, 0.69)
const COLOR_BOTTLE := Color(0.8, 0.81, 0.81, 0.55)
const COLOR_TAP := Color(0.12, 0.12, 0.13)
const BOTTLE := Vector2(0.15, 0.42)

static var _materials: Dictionary[Color, StandardMaterial3D] = {}


## The model `kind`'s hazard wears on tier 3; "" for its own.
static func model_of(kind: StringName) -> String:
	return MODELS.get(kind, "")


## [size, lift] of `model` on tier 3; [] for none of these.
static func look_of(model: String) -> Array:
	return LOOKS.get(model, [])


## The body of a model of these with no file (the cooler): Godot's boxes; null for
## one with a file.
static func stand_in(model: String, size: Vector3) -> Node3D:
	if model != COOLER:
		return null
	var holder := Node3D.new()
	holder.name = "OfficeStandIn"
	var body_high := size.y - BOTTLE.y
	holder.add_child(_box("Body", Vector3(size.x, body_high, size.z), Vector3(0.0, body_high * 0.5, 0.0), COLOR_BODY))
	var bottle := CylinderMesh.new()
	bottle.top_radius = BOTTLE.x * 0.6
	bottle.bottom_radius = BOTTLE.x
	bottle.height = BOTTLE.y
	bottle.material = _material(COLOR_BOTTLE)
	var glass := MeshInstance3D.new()
	glass.name = "Bottle"
	glass.mesh = bottle
	glass.position = Vector3(0.0, body_high + BOTTLE.y * 0.5, 0.0)
	holder.add_child(glass)
	holder.add_child(_box("Tap", Vector3(0.08, 0.06, 0.06), Vector3(0.0, body_high * 0.7, size.z * 0.5 + 0.03), COLOR_TAP))
	return holder


static func _box(node_name: String, size: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	box.material = _material(color)
	var mesh := MeshInstance3D.new()
	mesh.name = node_name
	mesh.mesh = box
	mesh.position = at
	return mesh


## One material a colour, kept for the game (engineering §7).
static func _material(color: Color) -> StandardMaterial3D:
	if not _materials.has(color):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.6
		if color.a < 1.0:
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			material.roughness = 0.1
		_materials[color] = material
	return _materials[color]
