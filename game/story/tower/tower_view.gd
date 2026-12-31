## The show between the tiers on the screen: the house's viewport, the air before it (the street, the mist, the
## vignette, the grain), the rain, the two names. show_at() draws its second; it keeps no clock.
extends Control

const HOUSE := preload("res://story/tower/tower_house.gd")
const PLACE := preload("res://story/tower/tower_place.gd")
const MODEL := preload("res://story/tower/tower_model.gd")
const AIR := preload("res://story/tower/tower_air.gdshader")

## The air's own pictures.
const PICTURES: Array[StringName] = [&"street", &"mist", &"grain"]
## The house is drawn in the window's own px, up to this many rows.
const MOST_ROWS := 1440.0
const NAME_FONT := 23
## The dark round the letters: soft, no contour.
const NAME_SHADE := 0.3
const NAME_SHADE_PX := 9
## Off the wall's edge; no name past the screen's side.
const NAME_OFF := Vector2(18.0, 3.0)
const NAME_LEAST := 16.0
## The name he leaves: comes and goes, its light; the one he comes to.
const NAME_IN := Vector2(0.35, 0.65)
const NAME_OUT := Vector2(1.35, 1.7)
const NAME_LIGHT := 0.85
const NEXT_NAME := Vector2(4.2, 4.55)
const STREET_GOES := Vector2(0.05, 0.55)
const PARTS := Vector2(0.95, 2.4)
## The banks of mist before the wall: x, y (metres), reach, thickness; how fast each drifts, metres a second.
const BANKS: Array[Vector4] = [
	Vector4(-27.0, 3.0, 26.0, 0.85), Vector4(23.0, 2.0, 28.0, 0.85), Vector4(0.0, 0.0, 34.0, 0.55), Vector4(-19.0, 16.0, 20.0, 0.46),
	Vector4(23.0, 25.0, 20.0, 0.42), Vector4(13.0, 10.0, 17.0, 0.36), Vector4(-9.0, 33.0, 15.0, 0.22),
]
const DRIFTS: PackedFloat32Array = [0.9, -0.8, 0.6, 1.2, -1.1, 0.9, 1.3]
const BANK_FLAT := 0.34
## A bank below this height stays a little when the haze goes.
const LOW_BANK := 5.0
## The cloud he flies through on the way in.
const CLOUD := Vector2(1.35, 2.75)
const CLOUD_FLAT := 0.62
const DROPS := 190
const DROP := Color(0.675, 0.733, 0.824)
const DROP_ALPHA := 0.15
const EDGE := Color(0.012, 0.016, 0.027)
const GRAIN_HZ := 12.0
const GRAIN_PX := 512.0

var model := MODEL.new()
var leaving: Label
var coming: Label

var _from: PLACE
var _to: PLACE
var _air := ShaderMaterial.new()
var _rain := Control.new()
var _t: float = 0.0
var _rain_amount: float = 0.0


func _init() -> void:
	name = "View"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Every picture (a layer's name) the way `from` -> `to` needs.
static func pictures(places: Array[PLACE], from: PLACE, to: PLACE) -> Array[StringName]:
	return MODEL.pictures(places, from, to) + PICTURES


func build(house: HOUSE, places: Array[PLACE], from: PLACE, to: PLACE, textures: Dictionary[StringName, Texture2D]) -> void:
	_from = from
	_to = to
	model.build(house, places, from, to, textures)
	add_child(model)
	_air.shader = AIR
	_air.set_shader_parameter(&"house", model.get_texture())
	for layer in PICTURES:
		_air.set_shader_parameter(layer, textures.get(layer))
	var screen := _full(ColorRect.new(), "Air")
	screen.material = _air
	_full(_rain, "Rain")
	_rain.draw.connect(_draw_rain)
	leaving = _name_of(from)
	coming = _name_of(to)


## The show's second `t`: `strength` - the static's (0 none), `steady` - no light flickers.
func show_at(t: float, strength: float, steady: bool) -> void:
	_t = t
	var rows := minf(size.y * get_viewport().get_final_transform().get_scale().y, MOST_ROWS)
	model.size = Vector2i((size * rows / size.y).ceil())
	model.show_at(t, size, strength, steady)
	var out := MODEL.outside(t)
	_rain_amount = 1.15 * out + 0.45
	_rain.queue_redraw()
	_show_air(t, out)
	# From outside it stands at his storey, then by the floor he comes to.
	var shown := smoothstep(NAME_IN.x, NAME_IN.y, t) * (1.0 - smoothstep(NAME_OUT.x, NAME_OUT.y, t))
	_put_name(leaving, Vector2(-_from.storey.half, _from.name_up), shown * NAME_LIGHT)
	_put_name(coming, Vector2(-_to.storey.half, _to.storey.floor_at), smoothstep(NEXT_NAME.x, NEXT_NAME.y, t))


func _show_air(t: float, out: float) -> void:
	var open := smoothstep(MODEL.OPEN.x, MODEL.OPEN.y, t)
	_air.set_shader_parameter(&"canvas_size", size)
	_air.set_shader_parameter(&"t", t)
	_air.set_shader_parameter(&"street_y", model.eye.at(Vector2.ZERO).y)
	_air.set_shader_parameter(&"street_amount", 1.0 - smoothstep(STREET_GOES.x, STREET_GOES.y, open))
	_air.set_shader_parameter(&"vignette", Vector3(size.y * 0.35, size.x * 0.62, 0.72))
	var frame := floorf(t * GRAIN_HZ)
	_air.set_shader_parameter(&"grain_at", Vector2(-PLACE.chance(frame), -PLACE.chance(frame, 2.0)) * GRAIN_PX)
	var fly := smoothstep(PARTS.x, PARTS.y, t)
	var banks := PackedVector4Array()
	var flats: PackedFloat32Array = []
	for at in BANKS.size():
		var bank := BANKS[at]
		var middle := model.eye.at(Vector2((bank.x + DRIFTS[at] * t) * (1.0 + fly * 1.6), bank.y))
		banks.append(Vector4(middle.x, middle.y, bank.z * middle.z, bank.w * (0.25 + 0.75 * out if bank.y < LOW_BANK else out)))
		flats.append(BANK_FLAT)
	var cloud := sin(PI * MODEL.share(CLOUD, t))
	banks.append(Vector4(size.x * (0.3 - 0.5 * fly), size.y * (1.02 - 0.3 * fly), 900.0 + 700.0 * fly, 0.5 * cloud))
	banks.append(Vector4(size.x * (0.86 + 0.4 * fly), size.y * (0.8 + 0.2 * fly), 800.0 + 800.0 * fly, 0.42 * cloud))
	flats.append_array([CLOUD_FLAT, CLOUD_FLAT])
	_air.set_shader_parameter(&"banks", banks)
	_air.set_shader_parameter(&"flats", flats)


## The drops over the air: each as dark by the vignette as the picture under it.
func _draw_rain() -> void:
	var lines := PackedVector2Array()
	var colours := PackedColorArray()
	var wide := size.x + 200.0
	for drop in roundi(DROPS * size.x * size.y / (1600.0 * 900.0)):
		var far := drop % 3 == 0
		var speed := (620.0 if far else 980.0) + PLACE.chance(drop, 3.0) * 420.0
		var x := fposmod(PLACE.chance(drop) * (wide + 100.0) - 150.0 - model.eye.x * 6.0 + 2000.0, wide)
		var y := fposmod(PLACE.chance(drop, 1.0) * (size.y + 200.0) + _t * speed, size.y + 150.0) - 80.0
		var long := (10.0 if far else 18.0) + PLACE.chance(drop, 2.0) * 24.0
		lines.append(Vector2(x, y))
		lines.append(Vector2(x - long * 0.18, y + long))
		var edge := clampf(inverse_lerp(size.y * 0.35, size.x * 0.62, Vector2(x, y).distance_to(size * 0.5)), 0.0, 1.0)
		colours.append(Color(DROP.lerp(EDGE, edge * 0.72), DROP_ALPHA * _rain_amount))
	_rain.draw_multiline_colors(lines, colours, 1.0, true)


func _name_of(place: PLACE) -> Label:
	var label := UiStyle.label(tr(place.name_key), NAME_FONT, Palette.UI_HEAD)
	label.name = "Name-%d" % place.index
	label.add_theme_color_override(&"font_outline_color", Color(0.0, 0.0, 0.0, NAME_SHADE))
	label.add_theme_constant_override(&"outline_size", NAME_SHADE_PX)
	add_child(label)
	return label


## `label` before the point `at` of the wall, its letters' line on it, whole on the screen.
func _put_name(label: Label, at: Vector2, light: float) -> void:
	label.modulate.a = light
	var point := model.eye.at(at)
	var long := label.get_minimum_size()
	var ascent := label.get_theme_font(&"font").get_ascent(NAME_FONT)
	label.position = Vector2(maxf(point.x - NAME_OFF.x - long.x, NAME_LEAST), point.y - NAME_OFF.y - ascent)


func _full(node: Control, node_name: String) -> Control:
	node.name = node_name
	node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(node)
	return node
