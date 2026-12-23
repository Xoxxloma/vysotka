## The big line in the middle of the screen for one second (design §10.5): the module that fired, a misfire, a
## glitch, a skip or a run note, as Events.caption_requested asks; a new line replaces the old. Sits in the upper
## part of the control's own `size`.
class_name ShotCaption
extends Control

const FONT_SIZE := 64
## The line is centred on this share of the height: above the hero, not on him.
const HEIGHT_SHARE := 0.3
## §8в.16г: the line never lies on the boss's name - while she is on screen, the first of these heights KEEP_OFF
## away from her name and from the hero (down first: the hero is mostly low).
const PLACES: Array[float] = [HEIGHT_SHARE, 0.5, 0.72, 0.15]
const LOW_SHARE := 0.72
const KEEP_OFF := 0.12
const BOSS_WORD := ^"Word"

## A module is the hero's teal, a glitch the static's white, a misfire and a skip grey, an elite's caption the
## danger's red (gold is the allies' only, art bible §2), a run note white.
const COLOR_BY_KIND: Dictionary[StringName, Color] = {
	&"module": Palette.HERO,
	&"misfire": Palette.GREY,
	&"glitch": Palette.GLITCH,
	&"skip": Palette.GREY,
	&"info": Palette.WHITE,
	# §7: more red is more danger.
	&"elite": Palette.DANGER,
	# §8ц.4: the house's summary - the Housekeeper's amber.
	&"house": Color(1.0, 0.74, 0.5),
}

var _label: Label
var _left: float = 0.0
var _kind: StringName = &""
var _share: float = HEIGHT_SHARE
## The room's enemies and the hero (their groups kept for the tick's reads: engineering §11.2); made at the first
## look in the tree.
var _enemies: GroupList
var _heroes: GroupList


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	_label = UiStyle.label("", FONT_SIZE)
	_label.name = "Line"
	_label.uppercase = true
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_constant_override(&"outline_size", 10)
	_label.visible = false
	add_child(_label)
	resized.connect(_layout)
	Events.caption_requested.connect(show_caption)
	Events.caption_requested_for.connect(show_caption)
	_layout()


func _process(delta: float) -> void:
	# Hit-stop slows the game, not the second a line is shown for.
	advance(delta / Engine.time_scale if Engine.time_scale > 0.0 else delta)
	if is_showing():
		_keep_off_the_boss()


## The share of the height the line is centred on now.
func height_share() -> float:
	return _share


## Where the boss's name is on the screen: a share of the height, -1 when no
## boss's name is on it.
func boss_name_share() -> float:
	if not is_inside_tree():
		return -1.0
	var camera := get_viewport().get_camera_3d() if get_viewport() != null else null
	if camera == null:
		return -1.0
	var screen := get_viewport().get_visible_rect().size
	if _enemies == null:
		_enemies = GroupList.new(get_tree(), Groups.ENEMIES)
	for node in _enemies.nodes():
		if not (node is Boss) or node.is_queued_for_deletion():
			continue
		var word := (node as Node3D).get_node_or_null(BOSS_WORD) as Node3D
		var at := word.global_position if word != null else (node as Node3D).global_position
		if camera.is_position_behind(at):
			continue
		var on := camera.unproject_position(at)
		if on.x >= 0.0 and on.y >= 0.0 and on.x <= screen.x and on.y <= screen.y and screen.y > 0.0:
			return on.y / screen.y
	return -1.0


## Where the hero is on the screen: a share of the height, -1 when he is not seen.
func hero_share() -> float:
	if not is_inside_tree():
		return -1.0
	var camera := get_viewport().get_camera_3d() if get_viewport() != null else null
	if _heroes == null:
		_heroes = GroupList.new(get_tree(), Groups.PLAYER)
	var hero := _heroes.first() as Node3D
	if camera == null or hero == null or camera.is_position_behind(hero.global_position):
		return -1.0
	var screen := get_viewport().get_visible_rect().size
	return camera.unproject_position(hero.global_position + Vector3.UP * 0.9).y / screen.y if screen.y > 0.0 else -1.0


func _keep_off_the_boss() -> void:
	var name_share := boss_name_share()
	var share := HEIGHT_SHARE
	if name_share >= 0.0:
		var hero := hero_share()
		for place: float in PLACES:
			if absf(place - name_share) >= KEEP_OFF and (hero < 0.0 or absf(place - hero) >= KEEP_OFF):
				share = place
				break
	if not is_equal_approx(share, _share):
		_share = share
		_layout()


## Shows `text` for `seconds` (Events.CAPTION_SEC unless told) in the colour of `kind`
## (&"module", &"misfire", &"glitch", &"skip", &"info").
func show_caption(text: String, kind: StringName, seconds: float = Events.CAPTION_SEC) -> void:
	if _label == null:
		return
	_kind = kind
	_left = maxf(seconds, 0.0)
	_label.text = text
	_label.add_theme_color_override(&"font_color", color_of(kind))
	_label.visible = true
	_keep_off_the_boss()


## The line shown now gone at once.
func clear() -> void:
	_left = 0.0
	if _label != null:
		_label.visible = false


## Moves the timer by `delta` seconds.
func advance(delta: float) -> void:
	if _left <= 0.0:
		return
	_left = maxf(_left - delta, 0.0)
	if _left <= 0.0:
		_label.visible = false


func is_showing() -> bool:
	return _left > 0.0


## The text as requested; the label draws it in capitals.
func shown_text() -> String:
	return _label.text if is_showing() else ""


func shown_kind() -> StringName:
	return _kind if is_showing() else &""


func time_left() -> float:
	return _left


func get_label() -> Label:
	return _label


static func color_of(kind: StringName) -> Color:
	return COLOR_BY_KIND.get(kind, COLOR_BY_KIND[&"info"])


func _layout() -> void:
	if _label == null:
		return
	# A band across the whole width, centred on HEIGHT_SHARE of the height.
	var band := size.y * 0.2
	_label.position = Vector2(0.0, size.y * _share - band / 2.0)
	_label.size = Vector2(size.x, band)
