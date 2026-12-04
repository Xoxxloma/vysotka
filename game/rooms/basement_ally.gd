## Rules §8и (task 15, D-052): the place of one of the three in the basement -
## the teacher at the desk, the engineer at the bench, the doctor by the seat
## (Basement.ALLIES). In it the ally's figure (the child "Look": an AllyFigure,
## res://allies/<who>.tscn - at work, it turns to the hero in a talk; a grey
## capsule stands in while there is none), over it the hint «E — поговорить»
## while it is the nearest within reach, round its body a thin ochre outline
## while the hero can talk to it (§8и.6: the sign of our own; from afar none),
## and what it sells on the talk's panel (§8и.5: the engineer the module, the
## doctor the health, the teacher nothing). BasementTalk decides who is in reach
## and who talks; this node shows it and tells the figure.
class_name BasementAlly
extends Node3D

const GROUP := &"basement_allies"
const TEACHER := &"teacher"
const ENGINEER := &"engineer"
const DOCTOR := &"doctor"
## The names on the talk's panel (§8и.4).
const TITLES: Dictionary[StringName, String] = {
	TEACHER: "Учитель",
	ENGINEER: "Инженер",
	DOCTOR: "Врач",
}
## The figure of each, game-developer's (its root an AllyFigure: work(),
## talk(hero), is_talking(), body_meshes()).
const FIGURE_PATH := "res://allies/%s.tscn"
## §8и.6: the warm ochre of our own, its line round the body - ArtToon's ink
## (toon_ink.gdshader, the inverted hull), wider than the dark ink of every
## character so it shows round it.
const OCHRE := Palette.ALLY
const OUTLINE_WIDTH_PX := 3.5
const HINT_HEIGHT := 2.2
const HINT_FONT := 40
## The stand-in while the figure is not there: a capsule of a dull grey.
const STUB_HEIGHT := 1.7
const STUB_RADIUS := 0.3
const STUB_COLOR := Color(0.42, 0.4, 0.37)

## TEACHER, ENGINEER or DOCTOR.
var who: StringName = TEACHER
## The figure: the child "Look" (an AllyFigure, or the stand-in capsule).
var figure: Node3D
## Where the reach of a talk is measured from, in the parent's space (on the floor).
var talk_point: Vector3 = Vector3.ZERO
var _hint: Label3D
var _outline: ShaderMaterial
var _outlined: bool = false
var _talking: bool = false
var _offer: String = ""
var _offer_open: bool = false


## One of the three at `at` (the parent's floor, x and z), facing `yaw` degrees
## from +Z at work; its talk measured from `talk_from`.
static func make(ally: StringName, at: Vector2, yaw: float, talk_from: Vector2) -> BasementAlly:
	var node := BasementAlly.new()
	node.who = ally
	node.name = "Ally_%s" % String(ally).capitalize()
	node.position = Vector3(at.x, 0.0, at.y)
	node.rotation.y = deg_to_rad(yaw)
	node.talk_point = Vector3(talk_from.x, 0.0, talk_from.y)
	return node


func _ready() -> void:
	add_to_group(GROUP)
	figure = _make_figure()
	figure.name = "Look"
	add_child(figure)
	_outline = ShaderMaterial.new()
	_outline.shader = ArtToon.INK_SHADER
	_outline.set_shader_parameter(&"ink_color", OCHRE)
	_outline.set_shader_parameter(&"width_px", OUTLINE_WIDTH_PX)
	_hint = Label3D.new()
	_hint.name = "Hint"
	_hint.text = BasementTalk.TALK_HINT
	_hint.font_size = HINT_FONT
	_hint.outline_size = 18
	_hint.pixel_size = 0.008
	_hint.modulate = OCHRE
	_hint.outline_modulate = Color.BLACK
	_hint.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_hint.no_depth_test = true
	_hint.position = Vector3(0.0, HINT_HEIGHT, 0.0)
	_hint.visible = false
	add_child(_hint)


func _make_figure() -> Node3D:
	var path := FIGURE_PATH % String(who)
	if ResourceLoader.exists(path):
		var scene := load(path) as PackedScene
		if scene != null:
			var made := scene.instantiate() as Node3D
			if made != null:
				return made
	var stub := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.height = STUB_HEIGHT
	capsule.radius = STUB_RADIUS
	var material := StandardMaterial3D.new()
	material.albedo_color = STUB_COLOR
	capsule.material = material
	stub.mesh = capsule
	stub.position = Vector3(0.0, STUB_HEIGHT * 0.5, 0.0)
	var root := Node3D.new()
	root.add_child(stub)
	return root


## «Учитель», «Инженер», «Врач».
func title() -> String:
	return TITLES.get(who, String(who))


## True for the two who sell (§8и.5): the engineer and the doctor.
func sells() -> bool:
	return who == ENGINEER or who == DOCTOR


## The point on the floor (world) the reach of a talk is measured from.
func talk_from() -> Vector3:
	var parent := get_parent() as Node3D
	return parent.to_global(talk_point) if parent != null else talk_point


# --- the talk ------------------------------------------------------------------

## It leaves its work and turns to `hero` (the figure's own turn and clip).
func begin_talk(hero: Node3D) -> void:
	_talking = true
	_hint.visible = false
	if figure != null and figure.has_method(&"talk"):
		figure.call(&"talk", hero)


## Back to its work.
func end_talk() -> void:
	if not _talking:
		return
	_talking = false
	if figure != null and is_instance_valid(figure) and figure.has_method(&"work"):
		figure.call(&"work")


func is_talking() -> bool:
	return _talking


# --- what the hero sees ------------------------------------------------------------

## «E — поговорить» over it (`text`: the key of the device) or nothing.
func show_hint(on: bool, text: String = BasementTalk.TALK_HINT) -> void:
	_hint.visible = on and not _talking
	if on:
		_hint.text = text


func is_hint_visible() -> bool:
	return _hint != null and _hint.visible


func hint_text() -> String:
	return _hint.text if _hint != null else ""


## §8и.6: the ochre outline round its body while the hero can talk to it.
func set_reachable(on: bool) -> void:
	if on == _outlined:
		return
	_outlined = on
	for mesh in body_meshes():
		mesh.material_overlay = _outline if on else null


func is_outlined() -> bool:
	return _outlined


## The outline's material (QA reads its colour).
func outline_material() -> ShaderMaterial:
	return _outline


## The meshes of its body the outline goes round: the figure's (not its seat),
## or the stand-in's.
func body_meshes() -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if figure == null or not is_instance_valid(figure):
		return out
	if figure.has_method(&"body_meshes"):
		out.assign(figure.call(&"body_meshes"))
		return out
	for node in figure.find_children("*", "MeshInstance3D", true, false):
		out.append(node as MeshInstance3D)
	return out


# --- what it sells --------------------------------------------------------------

## What it sells as the panel says it (the director's RunDirector.OFFER_*, the
## key not in it) and whether E buys it now; "" for nothing.
func set_offer(text: String, open: bool) -> void:
	_offer = text
	_offer_open = open and not text.is_empty()


func offer() -> String:
	return _offer


func is_offer_open() -> bool:
	return _offer_open


## The line of its purchase on the panel, with the key while it sells:
## «E — купить модуль · 60 лома», «Модуль — куплено», "" for the teacher.
func offer_text(gamepad: bool = false) -> String:
	if _offer.is_empty():
		return ""
	if _offer_open:
		return RunDirector.OFFER_BUY % [BasementTalk.BUY_KEY_GAMEPAD if gamepad else BasementTalk.BUY_KEY, _offer]
	return _offer
