## Rules §8и (task 15, D-052): the place of one of the three in the basement -
## the teacher at the desk, the engineer at the bench, the doctor by the seat
## (Basement.ALLIES). In it the ally's figure (the child "Look": an AllyFigure,
## res://allies/<who>.tscn - at work, it turns to the hero in a talk; a grey
## capsule stands in while there is none), over it the hint «E — поговорить»
## while it is the nearest within reach, and what it sells on the talk's panel
## (§8и.5: the engineer the module, the doctor the health, the teacher nothing;
## §8л.5: each of the three his screen of permanent purchases).
## No outline round it (§8к.6, in place of §8и.6's ochre one: every colour of an
## outline is taken; its lamp shows it, AllyFigure). BasementTalk decides who is
## in reach and who talks; this node shows it and tells the figure.
class_name BasementAlly
extends Node3D

const GROUP := &"basement_allies"
const TEACHER := &"teacher"
const ENGINEER := &"engineer"
const DOCTOR := &"doctor"
## The names on the talk's panel (§8и.4).
const TITLES: Dictionary[StringName, StringName] = {
	TEACHER: &"NAME_TEACHER",
	ENGINEER: &"NAME_ENGINEER",
	DOCTOR: &"NAME_DOCTOR",
}
## The figure of each, game-developer's (its root an AllyFigure: work(),
## talk(hero), is_talking(), body_meshes()).
const FIGURE_PATH := "res://allies/%s.tscn"
## The warm ochre of our own (art bible): the hint's letters.
const OCHRE := Palette.ALLY
## §8л.5: the line of a talk whose E opens the ally's screen - «E — улучшения · лом 145».
const OFFER_SCREEN := "%s — %s"
const HINT_HEIGHT := 2.2
const HINT_FONT := 40
## Task 27 §2: its entry line over its head - higher than the hint, white,
## wrapped at BARK_WIDTH pixels of the label.
const BARK_HEIGHT := 2.6
const BARK_FONT := 34
const BARK_WIDTH := 640.0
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
var _bark: Label3D
var _reachable: bool = false
var _talking: bool = false
var _offer: String = ""
var _offer_open: bool = false
## §8л.5: E opens the ally's screen, the offer names it.
var _offer_screen: bool = false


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
	_bark = Label3D.new()
	_bark.name = "Bark"
	_bark.font_size = BARK_FONT
	_bark.outline_size = 16
	_bark.pixel_size = 0.008
	_bark.modulate = Color(0.95, 0.94, 0.9)
	_bark.outline_modulate = Color.BLACK
	_bark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_bark.no_depth_test = true
	_bark.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bark.width = BARK_WIDTH
	_bark.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_bark.position = Vector3(0.0, BARK_HEIGHT, 0.0)
	_bark.visible = false
	add_child(_bark)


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
	return title_of(who)


## The name of `who` (TITLES, the strings table's words); its id with none.
static func title_of(ally: StringName) -> String:
	return Strings.of(TITLES[ally]) if TITLES.has(ally) else String(ally)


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
	var ally := _ally_figure()
	if ally != null:
		ally.talk(hero)


## Back to its work.
func end_talk() -> void:
	if not _talking:
		return
	_talking = false
	var ally := _ally_figure()
	if ally != null:
		ally.work()


func is_talking() -> bool:
	return _talking


## The figure as an AllyFigure; null for the stand-in capsule or none.
func _ally_figure() -> AllyFigure:
	if figure == null or not is_instance_valid(figure):
		return null
	return figure as AllyFigure


## Task 27 §2: its entry line `text` over its head (BasementTalk), turned to
## `hero` (its talk's clip); "" takes it off and back to work.
func say(text: String, hero: Node3D = null) -> void:
	_bark.text = text
	_bark.visible = not text.is_empty()
	if text.is_empty():
		end_talk()
	elif hero != null and not _talking:
		_talking = true
		var ally := _ally_figure()
		if ally != null:
			ally.talk(hero)


func is_saying() -> bool:
	return _bark != null and _bark.visible


func bark_text() -> String:
	return _bark.text if _bark != null else ""


# --- what the hero sees ------------------------------------------------------------

## «E — поговорить» over it (`text`: the key of the device) or nothing. Rules
## §8ч.6: the teacher's with his notebook's new ones, seen from afar -
## «E — поговорить · новое N».
func show_hint(on: bool, text: String = "") -> void:
	_hint.visible = on and not _talking
	if on:
		var line := text if not text.is_empty() else Strings.hint(BasementTalk.TALK_HINT, false)
		if who == TEACHER and not Archive.new_line().is_empty():
			line += " · " + Archive.new_line()
		_hint.text = line


func is_hint_visible() -> bool:
	return _hint != null and _hint.visible


func hint_text() -> String:
	return _hint.text if _hint != null else ""


## The hero can talk to it now (BasementTalk): nothing more is drawn on it (§8к.6).
func set_reachable(on: bool) -> void:
	_reachable = on


func is_reachable() -> bool:
	return _reachable


## The meshes of its body: the figure's (not its seat), or the stand-in's.
func body_meshes() -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if figure == null or not is_instance_valid(figure):
		return out
	var ally := figure as AllyFigure
	if ally != null:
		out.assign(ally.body_meshes())
		return out
	for node in figure.find_children("*", "MeshInstance3D", true, false):
		out.append(node as MeshInstance3D)
	return out


# --- what it sells --------------------------------------------------------------

## What it sells as the panel says it (the director's RunDirector.OFFER_*, the
## key not in it) and whether E buys it now; "" for nothing. `screen`: E opens
## its screen (§8л.5: «улучшения · лом 145», «тетрадь · лом 145»), no «купить».
func set_offer(text: String, open: bool, screen: bool = false) -> void:
	_offer = text
	_offer_open = open and not text.is_empty()
	_offer_screen = screen


func offer() -> String:
	return _offer


func is_offer_open() -> bool:
	return _offer_open


## The line of its purchase on the panel, with the key while it sells:
## «E — купить модуль · 60 лома», «Модуль — куплено», "" for the teacher; with
## its screen (§8л.5) «E — улучшения · лом 145» («Y — …» on a gamepad).
func offer_text(gamepad: bool = false) -> String:
	if _offer.is_empty():
		return ""
	# Rules §8н.15б: the key E (interact) has now, the device's.
	var key := Settings.key_name(&"interact", gamepad)
	if _offer_open and _offer_screen:
		return OFFER_SCREEN % [key, _offer]
	if _offer_open:
		return Strings.of(Events.OFFER_BUY) % [key, _offer]
	return _offer


## True while E opens its screen (§8л.5), not a purchase on the panel.
func offers_screen() -> bool:
	return _offer_open and _offer_screen
