## The game's own cursor (§8яд.11, §8яд.5б, §8яд.5г, §8яд.7) on a layer over everything, scaled by
## Settings.cursor_size(): in a fight an open teal ring with the next chamber's dot and icon badge, an arrow
## in menus, none on the gamepad or over the story's films. A thin dark edge so it reads on light floors.
class_name FightCursor
extends CanvasLayer

enum Kind { NONE, ARROW, RETICLE }

## §8яд.7, §8н.8: the story on the screen - a film, the summary plate.
const STORY_LIVE := preload("res://core/story_live.gd")
const NODE_NAME := "FightCursor"
const LAYER := 120
## Settings.CURSOR_SMALL, _MEDIUM, _LARGE: its scale (medium at the base 1600x900).
const SCALES: Array[float] = [0.85, 1.0, 1.3]
const TEAL_REST := Color(0.2, 0.55, 0.54)
const TEAL_BRIGHT := Color(0.69, 1.0, 0.98)
## §8яу.6: an overclocked chamber next - the glitch's white (a thin line of static is all contour).
const GLITCH := Palette.GLITCH_PALE
const GLITCH_BRIGHT := Palette.GLITCH_HOT
const GREY := Palette.GREY
const EDGE := Color(0.02, 0.03, 0.04, 0.95)
const ARROW_FILL := Color(0.07, 0.24, 0.24)
const ARROW_FILL_HOT := Color(0.12, 0.35, 0.35)
## Form 2 (in units: its scale is pixels a unit): the ring's radius, its line,
## the gaps' half-angle, the ticks across the ring.
const RING_R := 9.5
const LINE := 1.6
const GAP_DEG := 16.0
const TICK_IN := 3.5
const TICK_OUT := 2.5
const DOT_R := 2.0
## The glow of a charged drum: wide faint lines under the ring.
const GLOW_WIDTHS: Array[float] = [7.0, 4.5]
const GLOW_ALPHA := 0.16
## The arrow's outline (units), its tip at the mouse.
const ARROW_POINTS: Array[Vector2] = [
	Vector2(0, 0), Vector2(0, 17), Vector2(4.2, 13.2), Vector2(7.4, 20), Vector2(10, 18.8), Vector2(6.9, 12.2), Vector2(12, 12.2),
]
## The icon's badge: its size and its middle's offset off the ring's centre (down and right, past the ticks).
const ICON_SIZE := 11.0
const ICON_OFF := Vector2(15.0, 15.0)
const ICON_DIM := 0.6

## What it draws now (tests): {kind, at, scale, ring, dot, hollow, glow, hot,
## system (the system's cursor shown), icon (ChamberIcon's id, &"" none)}.
var shown: Dictionary = {}
var _canvas: Control
## The hero, the HUD, the drum (their groups kept for the tick's reads: engineering §11.2).
var _heroes: GroupList
var _huds: GroupList
var _drums: GroupList


## The cursor over `tree`'s root, made once and kept across the scenes.
static func attach(tree: SceneTree) -> FightCursor:
	var cursor := tree.root.get_node_or_null(NODE_NAME) as FightCursor
	if cursor == null:
		cursor = FightCursor.new()
		cursor.name = NODE_NAME
		tree.root.add_child(cursor)
	return cursor


## Each scene's root asks for it in its _ready (layer app; the root is busy with its children then, so at the
## frame's end): attach() with a window - headless there is no mouse to draw, tests make their own.
static func ensure(tree: SceneTree) -> void:
	if DisplayServer.get_name() != "headless":
		(func() -> void: attach(tree)).call_deferred()


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	_heroes = GroupList.new(get_tree(), Groups.PLAYER)
	_huds = GroupList.new(get_tree(), Groups.GAME_HUD)
	_drums = GroupList.new(get_tree(), Groups.DRUM_CONTROLLER)
	_canvas = Control.new()
	_canvas.name = "Draw"
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.draw.connect(_draw_cursor)
	add_child(_canvas)


func _exit_tree() -> void:
	if Input.mouse_mode == Input.MOUSE_MODE_HIDDEN:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _process(_delta: float) -> void:
	shown = state_now()
	var hide_system: bool = shown["kind"] != Kind.NONE or not shown["system"]
	if hide_system and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	elif not hide_system and Input.mouse_mode == Input.MOUSE_MODE_HIDDEN and Settings.last_device != &"gamepad":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_canvas.queue_redraw()


## What it should draw now.
func state_now() -> Dictionary:
	var scale: float = SCALES[clampi(Settings.cursor_size(), 0, SCALES.size() - 1)]
	var at := get_viewport().get_mouse_position()
	var state := {"kind": Kind.NONE, "at": at, "scale": scale, "ring": TEAL_REST, "dot": null, "hollow": false, "glow": false, "hot": false, "system": false, "icon": &""}
	if Settings.last_device == &"gamepad":
		return state
	# §8яд.7: the story's films - nothing over them, not the system's either.
	if STORY_LIVE.film_in(get_tree()):
		return state
	# §8яд.7: a drop-down list (an embedded window) draws over every layer: the system's.
	if not get_tree().root.get_embedded_subwindows().is_empty():
		state["system"] = true
		return state
	var hero := _heroes.first() as Player
	var hovered := _hovered()
	var hud := _huds.first() as GameHud
	var talking := hud != null and hud.is_talk_open()
	if hero == null or not hero.is_inside_tree() or get_tree().paused or hero.calm or hovered != null or talking:
		state["kind"] = Kind.ARROW
		state["hot"] = hovered is BaseButton and not (hovered as BaseButton).disabled
		return state
	var drum := _drums.first() as DrumLive
	var next := ChamberMark.next_of(drum)
	# §8яд.7: bright as the fist glows - a misfire ahead (crossed) never.
	var charged: bool = drum != null and not next.is_empty() and not next["crossed"] and drum.can_act()
	state["glow"] = charged
	if not next.is_empty():
		state["icon"] = next.get("icon", &"")
		# §8яу.6: an overclocked chamber next - the ring the glitch's white, as the fist; its dot its own.
		if next.get("overclocked", false):
			state["ring"] = GLITCH_BRIGHT if charged else GLITCH
			state["dot"] = next["color"]
		else:
			state["ring"] = TEAL_BRIGHT if charged else TEAL_REST
			state["dot"] = GREY if next["crossed"] else next["color"]
			state["hollow"] = next["crossed"]
	state["kind"] = Kind.RETICLE
	return state


## The control under the mouse one works with the mouse (a button, a slider, a
## field, a list: a menu, a screen, the F1 knobs); null over the game - a HUD's
## plain panel or label is the game's.
func _hovered() -> Control:
	var control := get_viewport().gui_get_hovered_control()
	if control is BaseButton or (control is Range and control is not ProgressBar) or control is LineEdit or control is TextEdit or control is ItemList or control is TabBar or control is Tree:
		return control
	return null


func _draw_cursor() -> void:
	match shown.get("kind", Kind.NONE):
		Kind.ARROW:
			_draw_arrow(shown["at"], shown["scale"], shown["hot"])
		Kind.RETICLE:
			_draw_open_ring(shown["at"], shown["scale"], shown["ring"], shown["dot"], shown["hollow"], shown["glow"])
			_draw_icon_badge(shown)


## Form 2: four arcs with gaps at 0, 90, 180, 270 degrees, a tick across each gap.
func _draw_open_ring(at: Vector2, s: float, colour: Color, dot: Variant, hollow: bool, glow: bool) -> void:
	var r := RING_R * s
	var width := LINE * s
	if glow:
		for wide: float in GLOW_WIDTHS:
			_open_ring_lines(at, r, s, wide * s, Color(colour, GLOW_ALPHA))
	_open_ring_lines(at, r, s, width + 2.0 * s, EDGE)
	_open_ring_lines(at, r, s, width, colour)
	_draw_dot(at, s, dot, hollow)


func _open_ring_lines(at: Vector2, r: float, s: float, width: float, colour: Color) -> void:
	for quarter: int in 4:
		var from := deg_to_rad(quarter * 90.0 + GAP_DEG)
		var to := deg_to_rad(quarter * 90.0 + 90.0 - GAP_DEG)
		_canvas.draw_arc(at, r, from, to, 24, colour, width, true)
		var along := Vector2.from_angle(deg_to_rad(quarter * 90.0))
		_canvas.draw_line(at + along * (r - TICK_IN * s), at + along * (r + TICK_OUT * s), colour, width, true)


## The next chamber's icon by the ring (its dark edge a larger copy under it).
func _draw_icon_badge(state: Dictionary) -> void:
	var texture := ChamberIcon.texture_of(StringName(state.get("icon", &"")), true)
	if texture == null or state.get("dot") == null:
		return
	var s: float = state["scale"]
	var at: Vector2 = state["at"] + ICON_OFF * s
	var colour: Color = state["dot"]
	if bool(state.get("hollow", false)):
		colour.a *= ICON_DIM
	ChamberIcon.draw_icon(_canvas, texture, at, ICON_SIZE * s * 1.25, Color(EDGE, colour.a * 0.8))
	ChamberIcon.draw_icon(_canvas, texture, at, ICON_SIZE * s, colour)


func _draw_dot(at: Vector2, s: float, dot: Variant, hollow: bool) -> void:
	if dot == null:
		return
	var colour: Color = dot
	if hollow:
		_canvas.draw_arc(at, DOT_R * s, 0.0, TAU, 16, EDGE, 1.2 * s + 2.0 * s, true)
		_canvas.draw_arc(at, DOT_R * s, 0.0, TAU, 16, colour, 1.2 * s, true)
	else:
		_canvas.draw_circle(at, DOT_R * s + s, EDGE, true, -1.0, true)
		_canvas.draw_circle(at, DOT_R * s, colour, true, -1.0, true)


## The menus' arrow: its tip at the mouse, a dark edge, a teal line, a dark teal fill.
func _draw_arrow(at: Vector2, s: float, hot: bool) -> void:
	var points := PackedVector2Array()
	for point: Vector2 in ARROW_POINTS:
		points.append(at + point * s)
	_canvas.draw_colored_polygon(points, ARROW_FILL_HOT if hot else ARROW_FILL)
	var closed := points.duplicate()
	closed.append(points[0])
	_canvas.draw_polyline(closed, EDGE, 3.4 * s, true)
	_canvas.draw_polyline(closed, TEAL_BRIGHT if hot else Palette.HERO, 1.6 * s, true)
