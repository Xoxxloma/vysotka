## Task 87 (the author 21.12: «у меня откуда то хил пассивный и я не понимаю откуда»,
## then «можно просто зелененьким +6»): the moment a purchase of the shelter heals
## the hero in the fight - «Подпитка»'s every 15th enemy, the revive's needle - a small
## green number over his head («+6», no name), rising a little and fading. One node a
## hero (its child, top_level: it follows him, never turns with him); a new number
## takes the old one's place. Green is a neutral sign (Palette.GREEN): no red (the
## enemies'), no teal (his body's), no static.
## No class_name: preload("res://ui/heal_sign.gd").
extends Label3D

const NODE_NAME := "HealSign"
const FORMAT := "+%d"
## Over his head - a little toward the screen's top (-Z), clear of his body under the
## camera's tilt - then RISE m up over its SECONDS; the last FADE s it fades.
const HEAD := Vector3(0.0, 2.3, -0.6)
const RISE := 0.45
const SECONDS := 1.1
const FADE := 0.35
const FONT := 44
const OUTLINE := 12
const COLOR := Palette.GREEN

## Seconds left of the number shown (0: none).
var left: float = 0.0
## The numbers shown so far (tests, the record).
var said: Array[String] = []


## Shows «+`amount`» over `hero` (rounded; nothing under 1). The node made on the first call.
static func show_on(hero: Node3D, amount: float) -> Label3D:
	var whole := roundi(amount)
	if hero == null or not is_instance_valid(hero) or whole < 1:
		return null
	var mark := of(hero)
	if mark == null:
		mark = (load("res://ui/heal_sign.gd") as GDScript).new() as Label3D
		mark.name = NODE_NAME
		hero.add_child(mark)
	mark.call(&"show_number", FORMAT % whole)
	return mark


## The sign of `hero`; null before its first number.
static func of(hero: Node) -> Label3D:
	return hero.get_node_or_null(NODE_NAME) as Label3D if hero != null else null


func _init() -> void:
	top_level = true
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	no_depth_test = true
	fixed_size = false
	pixel_size = 0.008
	font_size = FONT
	outline_size = OUTLINE
	outline_modulate = Color(0.0, 0.0, 0.0, 0.9)
	modulate = COLOR
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	process_mode = Node.PROCESS_MODE_PAUSABLE
	visible = false


func show_number(line: String) -> void:
	text = line
	modulate = COLOR
	left = SECONDS
	visible = true
	said.append(line)
	_follow()


func _process(delta: float) -> void:
	if left <= 0.0:
		return
	left -= delta
	if left <= 0.0:
		left = 0.0
		visible = false
		return
	_follow()
	modulate.a = clampf(left / FADE, 0.0, 1.0)


func _follow() -> void:
	var hero := get_parent() as Node3D
	if hero != null:
		global_position = hero.global_position + HEAD + Vector3.UP * RISE * (1.0 - left / SECONDS)
