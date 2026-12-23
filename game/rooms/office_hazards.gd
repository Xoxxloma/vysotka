## Tier 3's surroundings to throw into: tier 1's hazards (EnvTarget rules unchanged) with the institution's look -
## the switchboard a server cabinet, the steam pipe a water cooler (grey stand-in), the barrel a pile of paper.
## The institution's dress (TierDress) gives each its model on a tier 3 place. No class_name: preload it.
extends RefCounted

const SERVER := "server_cabinet"
const COOLER := "office_cooler"
const PAPER := "cardboard_stack"
## The model each kind wears on tier 3.
const MODELS: Dictionary[StringName, String] = {
	RoomLayout.HAZARD_PANEL: SERVER, RoomLayout.HAZARD_PIPE: COOLER, RoomLayout.HAZARD_BARREL: PAPER,
}
## Each one's body (x, height, depth facing the room) and how high it stands.
const LOOKS: Dictionary[String, Array] = {
	SERVER: [Vector3(0.8, 2.0, 0.6), 0.0],
	COOLER: [Vector3(0.45, 1.3, 0.45), 0.0],
	PAPER: [Vector3(0.8, 1.0, 0.7), 0.0],
}
## The cooler's stand-in: light grey body, pale grey bottle (no blue: the art bible's cold white), dark tap.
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


## The body of a model with no file (the cooler): Godot's boxes; null for one with a file.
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


## One material per colour, kept for the game: a material made in a fight compiles a shader.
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
