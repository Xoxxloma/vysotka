## Rules §8яд.3 with the critic's §8яд.5б (the author's task 25, D-077): the
## hero's one caption - «СОРВАН», «ОСЕЧКА», a chamber's name as it fires,
## «Психоз на дне», «Ампул нет» - at his SIDE (screen right of him, his chest
## high), one line, SECONDS shown then faded; a new one takes the old one's
## place at once. One node a hero (its child, top_level: it follows him, never
## turns with him); white with a dark edge - no signal colour of its own (his
## teal is his body's, red the enemies'), a colour may be asked (a chamber's).
class_name HeroCaption
extends Label3D

const NODE_NAME := "HeroCaption"
## Beside him: to the screen's right (+X) and up to his chest.
const SIDE := Vector3(1.0, 1.4, 0.0)
const SECONDS := 0.6
const FADE := 0.15
const FONT := 40
const OUTLINE := 12

## Seconds left of the line shown (0: none).
var left: float = 0.0
## The lines shown so far (tests, the record).
var said: Array[String] = []


## Shows `text` beside `hero` for `seconds` in `color`, in place of whatever
## line was there; the node made on the first call.
static func say(hero: Node3D, text: String, seconds: float = SECONDS, color: Color = Color.WHITE) -> HeroCaption:
	if hero == null or not is_instance_valid(hero) or text.is_empty():
		return null
	var caption := of(hero)
	if caption == null:
		caption = HeroCaption.new()
		caption.name = NODE_NAME
		hero.add_child(caption)
	caption.show_line(text, seconds, color)
	return caption


## The caption node of `hero`; null before its first line.
static func of(hero: Node) -> HeroCaption:
	return hero.get_node_or_null(NODE_NAME) as HeroCaption if hero != null else null


func _init() -> void:
	top_level = true
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	no_depth_test = true
	fixed_size = false
	pixel_size = 0.008
	font_size = FONT
	outline_size = OUTLINE
	outline_modulate = Color(0.0, 0.0, 0.0, 0.9)
	horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false


func show_line(line: String, seconds: float, color: Color) -> void:
	text = line
	modulate = color
	left = maxf(seconds, 0.05)
	visible = true
	said.append(line)
	_follow()


func _process(delta: float) -> void:
	if left <= 0.0:
		return
	left -= delta
	_follow()
	if left <= 0.0:
		visible = false
		return
	modulate.a = clampf(left / FADE, 0.0, 1.0)


func _follow() -> void:
	var hero := get_parent() as Node3D
	if hero != null:
		global_position = hero.global_position + SIDE
