## The house of the show between the tiers, in metres: its measures and its pictures' places, read from
## art/tower/layers.json - written with the pictures, their only source (docs/tasks/139_tower_between_tiers.md).
extends RefCounted

const FILE := "res://art/tower/layers.json"


## A picture on the plane of the wall: its file and where it lies (x from the house's axis, y up from the street).
class Layer:
	extends RefCounted
	var path: String = ""
	var area: Rect2 = Rect2()


## A floor of the house as it is cut open.
class Storey:
	extends RefCounted
	var floor_at: float = 0.0
	var ceiling: float = 0.0
	var half: float = 0.0


## The height in the pictures of a metre of the house: they are taken from a little above.
var up: float = 1.0
## The thickness between two storeys.
var slab: float = 0.0
## The stairwell: its left and its right wall.
var shaft: Vector2 = Vector2.ZERO
var layers: Dictionary[StringName, Layer] = {}
var storeys: Dictionary[StringName, Storey] = {}


func _init() -> void:
	var data: Dictionary = (load(FILE) as JSON).data
	var house: Dictionary = data["house"]
	up = house["up"]
	slab = house["slab"]
	var walls: Array[float] = []
	walls.assign(house["shaft"] as Array)
	shaft = Vector2(walls[0], walls[1])
	for row: Dictionary in house["tiers"]:
		storeys[StringName(str(row["id"]))] = _storey(row, _number(row, "ceiling"))
	var top: Dictionary = house["roof"]
	storeys[&"top"] = _storey(top, _number(top, "top"))
	for row: Dictionary in data["layers"]:
		var layer := Layer.new()
		layer.path = str(row["file"])
		if row.has("x0"):
			var at := Vector2(_number(row, "x0"), _number(row, "z0"))
			layer.area = Rect2(at, Vector2(_number(row, "x1"), _number(row, "z1")) - at)
		layers[StringName(str(row["name"]))] = layer


static func _storey(row: Dictionary, ceiling: float) -> Storey:
	var storey := Storey.new()
	storey.floor_at = _number(row, "floor")
	storey.ceiling = ceiling
	storey.half = _number(row, "half_width")
	return storey


static func _number(row: Dictionary, key: String) -> float:
	var value: float = row[key]
	return value
