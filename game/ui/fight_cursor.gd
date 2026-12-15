## Rules §8яд, section 11, with the critic's §8яд.5б and the author's §8яд.5г
## (task 25; the author on the cursor sheet: «прицел 2 / прицел форма 3 / все
## средние»): the game's own cursor, drawn on a layer of its own over everything
## (the system's hidden: crisp at any resolution, scaled with the screen).
##
## - In a fight with the mouse - form 2: an open ring of four arcs, a tick in
##   each gap, a dot in the middle. The ring teal - dim while the drum
##   recharges, bright with a glow once charged; the static's white (task 57; was violet) when the next chamber is
##   the cursed one. The dot the next chamber's family colour (teal, amber;
##   grey and hollow for a passive or an empty one: a misfire ahead); none out
##   of the drum's loop or a fight.
## - The aim of an aim chamber open (Strike.is_aiming) - form 3: a small ring
##   with long diagonal ticks, at the centre of the white circle (where
##   ModuleEffects draws it, the mouse's point within reach).
## - Menus, the shelter, a pause, the mouse over a panel - an arrow in the same
##   style, brighter over a button.
## - On the gamepad none: the direction is the arrow at his ring (§8яд.5г).
## §8яд.7 (the critic's check of 21f93d2):
## - the ring bright with its glow only as the fist glows: a misfire ahead (a
##   passive or empty chamber, a fixer's field - ChamberMark.next_of crossed)
##   keeps it dim, the charge spent for nothing;
## - a talk's window open in a fight room (GameHud.is_talk_open): the arrow;
## - an open drop-down list or any embedded window over the game (it draws over
##   every canvas layer): none, the system's shown;
## - the story's films (StoryDirector.in_film: a comic, a scene, the decay, the
##   credits): none, the system's hidden too.
## Task 30 (the author's tasks/30_perks.md; the lead's slice A): the next
## chamber's icon (ChamberIcon, the drum's own) a badge by the ring's lower
## right, outside it - the aim's point clear; in the dot's colour
## (ChamberMark.next_of: by type, or by family at chamber/mark_colors 1), dim
## for a misfire ahead, the cursed one's flickering.
## Its size Settings.cursor_size(): small, medium (the default), large. A thin
## dark edge under every line, so it reads on the light floors. Never red.
class_name FightCursor
extends CanvasLayer

enum Kind { NONE, ARROW, RETICLE, AIM }

const NODE_NAME := "FightCursor"
const LAYER := 120
## Settings.CURSOR_SMALL, _MEDIUM, _LARGE: its scale (medium as on the sheet at 1600x900).
const SCALES: Array[float] = [0.85, 1.0, 1.3]
const TEAL_REST := Color(0.2, 0.55, 0.54)
const TEAL_BRIGHT := Color(0.69, 1.0, 0.98)
## §8яу.6, task 57: an overclocked chamber next - the glitch's white (a thin line
## of static is all contour), bright when charged.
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
## Form 3: the small ring, the diagonal ticks from it.
const AIM_R := 4.5
const AIM_TICK_FROM := 3.0
const AIM_TICK_TO := 11.0
const DOT_R := 2.0
## The glow of a charged drum: wide faint lines under the ring.
const GLOW_WIDTHS: Array[float] = [7.0, 4.5]
const GLOW_ALPHA := 0.16
## The arrow's outline (units), its tip at the mouse.
const ARROW_POINTS: Array[Vector2] = [
	Vector2(0, 0), Vector2(0, 17), Vector2(4.2, 13.2), Vector2(7.4, 20), Vector2(10, 18.8), Vector2(6.9, 12.2), Vector2(12, 12.2),
]
const STRIKE_PATH := ^"WeaponMount/Strike"
## Task 30: the icon's badge - its size (units) and where its middle sits off the
## ring's centre (units, down and right, past the ring and its ticks).
const ICON_SIZE := 11.0
const ICON_OFF := Vector2(15.0, 15.0)
const ICON_DIM := 0.6

## What it draws now (tests): {kind, at, scale, ring, dot, hollow, glow, hot,
## system (the system's cursor shown), icon (ChamberIcon's id, &"" none)}.
var shown: Dictionary = {}
var _canvas: Control


## The cursor over `tree`'s root, made once (Settings puts it there with a window).
static func attach(tree: SceneTree) -> FightCursor:
	var cursor := tree.root.get_node_or_null(NODE_NAME) as FightCursor
	if cursor == null:
		cursor = FightCursor.new()
		cursor.name = NODE_NAME
		tree.root.add_child(cursor)
	return cursor


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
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


## What it should draw now (see the class's notes).
func state_now() -> Dictionary:
	var scale: float = SCALES[clampi(Settings.cursor_size(), 0, SCALES.size() - 1)]
	var at := get_viewport().get_mouse_position()
	var state := {"kind": Kind.NONE, "at": at, "scale": scale, "ring": TEAL_REST, "dot": null, "hollow": false, "glow": false, "hot": false, "system": false, "icon": &""}
	if Settings.last_device == &"gamepad":
		return state
	# §8яд.7: the story's films - nothing over them, not the system's either.
	var story := get_tree().get_first_node_in_group(StoryDirector.GROUP) as StoryDirector
	if story != null and story.in_film():
		return state
	# §8яд.7: a drop-down list (an embedded window) draws over every layer: the system's.
	if not get_tree().root.get_embedded_subwindows().is_empty():
		state["system"] = true
		return state
	var hero := get_tree().get_first_node_in_group(&"player") as Player
	var hovered := _hovered()
	var hud := get_tree().get_first_node_in_group(GameHud.GROUP) as GameHud
	var talking := hud != null and hud.is_talk_open()
	if hero == null or not hero.is_inside_tree() or get_tree().paused or hero.calm or hovered != null or talking:
		state["kind"] = Kind.ARROW
		state["hot"] = hovered is BaseButton and not (hovered as BaseButton).disabled
		return state
	var drum := get_tree().get_first_node_in_group(DrumController.GROUP) as DrumController
	var next := ChamberMark.next_of(drum)
	# §8яд.7: bright as the fist glows - a misfire ahead (crossed) never.
	var charged: bool = drum != null and not next.is_empty() and not next["crossed"] and drum.can_act()
	state["glow"] = charged
	if not next.is_empty():
		state["icon"] = next.get("icon", &"")
		# §8яу.6 (task 50): an overclocked chamber next - the ring the glitch's white, as the
		# fist; its dot its own (its type's or family's).
		if next.get("overclocked", false):
			state["ring"] = GLITCH_BRIGHT if charged else GLITCH
			state["dot"] = next["color"]
		else:
			state["ring"] = TEAL_BRIGHT if charged else TEAL_REST
			state["dot"] = GREY if next["crossed"] else next["color"]
			state["hollow"] = next["crossed"]
	var strike := hero.get_node_or_null(STRIKE_PATH) as Strike
	if strike != null and strike.is_aiming():
		state["kind"] = Kind.AIM
		state["at"] = _aim_centre(at)
	else:
		state["kind"] = Kind.RETICLE
	return state


## The white circle's centre on the screen (ModuleEffects' outline), else the mouse.
func _aim_centre(mouse: Vector2) -> Vector2:
	var effects := get_tree().get_first_node_in_group(ModuleEffects.GROUP) as ModuleEffects
	var camera := get_viewport().get_camera_3d()
	if effects == null or camera == null or not effects.is_marker_shown():
		return mouse
	var point := effects.marker_point()
	if camera.is_position_behind(point):
		return mouse
	return camera.unproject_position(point)


## The control under the mouse one works with the mouse (a button, a slider, a
## field, a list: a menu, a screen, the F1 knobs); null over the game - a HUD's
## plain panel or label is the game's.
func _hovered() -> Control:
	var viewport := get_viewport()
	if not viewport.has_method(&"gui_get_hovered_control"):
		return null
	var control := viewport.call(&"gui_get_hovered_control") as Control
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
		Kind.AIM:
			_draw_small_ring(shown["at"], shown["scale"], shown["ring"], shown["dot"], shown["hollow"])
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
	for quarter in 4:
		var from := deg_to_rad(quarter * 90.0 + GAP_DEG)
		var to := deg_to_rad(quarter * 90.0 + 90.0 - GAP_DEG)
		_canvas.draw_arc(at, r, from, to, 24, colour, width, true)
		var along := Vector2.from_angle(deg_to_rad(quarter * 90.0))
		_canvas.draw_line(at + along * (r - TICK_IN * s), at + along * (r + TICK_OUT * s), colour, width, true)


## Form 3: a small ring with long diagonal ticks (the aim's centre).
func _draw_small_ring(at: Vector2, s: float, colour: Color, dot: Variant, hollow: bool) -> void:
	var r := AIM_R * s
	var width := LINE * s
	for pass_colour: Color in [EDGE, colour]:
		var w := width + (2.0 * s if pass_colour == EDGE else 0.0)
		_canvas.draw_arc(at, r, 0.0, TAU, 32, pass_colour, w, true)
		for corner in 4:
			var along := Vector2.from_angle(deg_to_rad(45.0 + corner * 90.0))
			_canvas.draw_line(at + along * (r + AIM_TICK_FROM * s), at + along * (r + AIM_TICK_TO * s), pass_colour, w, true)
	_draw_dot(at, s, dot, hollow)


## Task 30: the next chamber's icon by the ring (its dark edge a larger copy under it).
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
	for point in ARROW_POINTS:
		points.append(at + point * s)
	_canvas.draw_colored_polygon(points, ARROW_FILL_HOT if hot else ARROW_FILL)
	var closed := points.duplicate()
	closed.append(points[0])
	_canvas.draw_polyline(closed, EDGE, 3.4 * s, true)
	_canvas.draw_polyline(closed, TEAL_BRIGHT if hot else Palette.HERO, 1.6 * s, true)
