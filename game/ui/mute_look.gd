## A silenced chamber in the interface (§8ш.9, the Tuner's felt): a felt disc over the chamber, its module's icon
## faint on it, a crossed speaker at its foot. The HUD's dial, the choice of a chamber, the reorder and the pause
## draw it by this file. By its shape, never by colour alone (art-bible §2.6): no red (enemies), no static (the
## glitch), no grey of a jam. No class_name: preload("res://ui/mute_look.gd").
extends RefCounted

const SELF := preload("res://ui/mute_look.gd")
## The felt, its worn edge, the sign's ink on it.
const FELT := Color(0.27, 0.25, 0.215)
const FELT_EDGE := Color(0.47, 0.44, 0.375)
const INK := Color(0.9, 0.87, 0.78)
## The icon on the felt: dim, still told apart.
const ICON_ALPHA := 0.38
const ICON_SHARE := 0.6
## The felt's ragged edge: its tufts, how far each reaches past the chamber (a share of the radius) - over the
## chamber's teal rim: teal is a chamber that fires.
const TUFTS := 22
const TUFT := 0.07
## The sign: its plate's radius and its place from the chamber's centre, shares of the radius.
const SIGN_RADIUS := 0.5
const SIGN_AT := Vector2(0.5, 0.5)
## The speaker on its plate (shares of the plate's radius): the box with its horn, the bar across.
const SPEAKER: Array[Vector2] = [
	Vector2(-0.62, -0.22), Vector2(-0.28, -0.22), Vector2(0.14, -0.6),
	Vector2(0.14, 0.6), Vector2(-0.28, 0.22), Vector2(-0.62, 0.22),
]
const BAR_FROM := Vector2(-0.62, -0.66)
const BAR_TO := Vector2(0.62, 0.66)
const BAR_WIDTH := 0.2


## The chamber is silent: loaded, and the hammer passes it by.
static func is_mute(drum: Drum, chamber: int) -> bool:
	return drum.is_skipped(chamber) and not drum.is_empty_chamber(chamber)


## The felt over a chamber of radius `r` at `centre`: `module`'s icon faint on it, the sign at its foot.
static func draw(canvas: CanvasItem, module: StringName, centre: Vector2, r: float) -> void:
	var rim := PackedVector2Array()
	for index in TUFTS * 2:
		var reach := r * (1.0 + TUFT if index % 2 == 0 else 1.0 + TUFT * 0.2)
		rim.append(centre + Vector2.from_angle(PI * float(index) / float(TUFTS)) * reach)
	canvas.draw_colored_polygon(rim, FELT_EDGE)
	canvas.draw_circle(centre, r * (1.0 - TUFT), FELT, true, -1.0, true)
	var texture := ChamberIcon.texture_of(ChamberIcon.icon_of(ChamberIcon.ACTIVE, module), true)
	ChamberIcon.draw_icon(canvas, texture, centre, r * 2.0 * ICON_SHARE, Color(INK, ICON_ALPHA))
	_draw_sign(canvas, centre + SIGN_AT * r, r * SIGN_RADIUS)


## The felt in place of `icon`, a chamber laid out in containers (the pause's «Прокачка»): it draws the icon itself,
## dim.
static func cover(icon: ChamberIcon) -> void:
	var plug := Plug.new()
	plug.name = "Muted"
	plug.module = icon.id
	plug.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon.self_modulate.a = 0.0
	icon.add_child(plug)


## A crossed speaker on a dark plate.
static func _draw_sign(canvas: CanvasItem, at: Vector2, r: float) -> void:
	canvas.draw_circle(at, r * 1.18, INK, true, -1.0, true)
	canvas.draw_circle(at, r, UiStyle.COLOR_PANEL, true, -1.0, true)
	var horn := PackedVector2Array()
	for point in SPEAKER:
		horn.append(at + point * r)
	canvas.draw_colored_polygon(horn, INK)
	canvas.draw_line(at + BAR_FROM * r, at + BAR_TO * r, UiStyle.COLOR_PANEL, r * BAR_WIDTH * 2.4, true)
	canvas.draw_line(at + BAR_FROM * r, at + BAR_TO * r, INK, r * BAR_WIDTH, true)


## A Control that draws the felt in its own box.
class Plug:
	extends Control

	var module: StringName = ModuleDb.NONE

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)

	func _draw() -> void:
		SELF.draw(self, module, size * 0.5, minf(size.x, size.y) * 0.5)
