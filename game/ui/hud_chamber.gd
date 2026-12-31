## The run's own chamber on the HUD (rules §8як.8, §8яяг), apart from the drum's places: its round with the icon and the
## level's dots, under it a cartridge a shot - full a ready one, one filling from its foot as it recharges (DrumLive.stock).
## The drum's widget holds it (DrumWidget); drawn anew only when what it shows changes.
## No class_name: preload("res://ui/hud_chamber.gd").
extends Control

const CASE := preload("res://ui/hud_case.gd")
const LOOK := preload("res://ui/dial_chamber.gd")
const PIPS := preload("res://ui/level_pips.gd")
const MUTE := preload("res://ui/mute_look.gd")
const OVERCLOCK := preload("res://ui/overclock_look.gd")
## This control in the panel: the round and the plate of the cartridges.
const PLACE := Rect2(298.0, 152.0, 90.0, 158.0)
const AT := CASE.CHAMBER_AT - PLACE.position
const RADIUS := 36.0
## The disc's rim and the halo of a loaded one; one with no shot ready is dark.
const RIM := 2.2
const HALO := 1.5
const HALO_ALPHA := 0.25
const COLOR_SPENT := Color("#14292b")
const COLOR_SPENT_RIM := Color(0.158, 0.3569, 0.3467)
const ICON_SHARE := 1.28
const ICON_LIFT := 0.1
const ICON_SPENT_ALPHA := 0.6
## The level's dots along the foot of the disc: their radius, the step in radii, how far down (a share of RADIUS).
const PIP := 3.312
const PIP_STEP := 3.0
const PIP_DOWN := 0.7
## The static's rim inside the disc's edge and its teeth, an overclocked or a flashed chamber's.
const EDGE_RIM := 4.8
const EDGE_TEETH := 24
const EDGE_IN := 0.6
const EDGE_OUT := 3.6
const EDGE_LINE := 1.5
## A cartridge: its size, the step between two, its top under the plate's; where its nose begins, its case's rim.
const SHOT := Vector2(18.0, 40.0)
const SHOT_STEP := 24.0
const SHOT_TOP := 9.0
const NOSE := 0.36
const NOSE_POINTS := 12
const CASE_RIM := 6.0
const LINE := 1.5
const COLOR_SHOT := HudDial.COLOR_RING
const COLOR_FILLING := Color(0.62, 0.8, 0.79)
const COLOR_HOLLOW := Color(0.13, 0.15, 0.18)
const COLOR_HOLLOW_LINE := Color(0.5, 0.56, 0.62)
const COLOR_CASE_RIM := Color(0.05, 0.07, 0.09, 0.8)
## A cartridge is drawn anew when its filling moved by this share (a fifth of a pixel).
const FILL_STEP := 0.005
## A shot just recharged flashes white; the round glows in the colour of the shot's outcome.
const FLASH_SEC := 0.25
const FLASH_GROW := 3.0
const GLOW_SEC := 0.5
const GLOW_WIDTH := 7.0


## Everything the drawing depends on.
class Look:
	var module: StringName = ModuleDb.NONE
	var level: int = 0
	var jammed: bool = false
	var mute: bool = false
	var overclocked: bool = false
	## How full each shot is, 0..1.
	var shares := PackedFloat32Array()

	func same_as(other: Look) -> bool:
		return module == other.module and level == other.level and jammed == other.jammed and mute == other.mute \
				and overclocked == other.overclocked and shares == other.shares


var _controller: DrumLive
## What is drawn now, null before the first reading; how long the shot loaded last still flashes, which it is.
var _shown: Look
var _flash_left: float = 0.0
var _flash_shot: int = -1
var _glow_left: float = 0.0
var _glow_color: Color = Color.WHITE


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = PLACE.size


func _ready() -> void:
	Events.drum_changed.connect(refresh)
	Events.drum_fired.connect(_on_drum_fired)
	refresh()


func _process(delta: float) -> void:
	advance(delta)


## The drum whose chamber is shown.
func bind(controller: DrumLive) -> void:
	_controller = controller
	if is_node_ready():
		refresh()


## Moves the flashes by `delta` seconds, rereads the stock.
func advance(delta: float) -> void:
	if is_flashing() or _glow_left > 0.0:
		_flash_left = maxf(_flash_left - delta, 0.0)
		_glow_left = maxf(_glow_left - delta, 0.0)
		queue_redraw()
	refresh()


## Rereads the drum, drawn anew if anything changed.
func refresh() -> void:
	if not is_instance_valid(_controller):
		return
	var now := _read()
	if _shown != null and now.same_as(_shown):
		return
	var loaded := now.shares.count(1.0)
	# One shot more ready, the places the same: it flashes.
	if _shown != null and shots() == now.shares.size() and loaded > ready_shots():
		_flash_left = FLASH_SEC
		_flash_shot = loaded - 1
	_shown = now
	queue_redraw()


func _read() -> Look:
	var drum := _controller.drum
	var now := Look.new()
	now.module = drum.own_chamber()
	now.level = drum.own_level()
	now.jammed = _controller.is_jammed() or _controller.is_sealed()
	now.mute = MUTE.is_mute(drum, Drum.OWN)
	now.overclocked = OVERCLOCK.marks(drum, Drum.OWN) and not now.jammed
	now.shares = _shares(_controller.stock())
	return now


## How full each shot of `stock` is, 0..1: the ready ones first, then the one recharging, then the held half.
static func _shares(stock: DrumLive.STOCK) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for index in stock.most:
		var share := 1.0
		if index == stock.ready:
			share = stock.fill
		elif index > stock.ready:
			share = stock.held if index == stock.ready + 1 else 0.0
		out.append(1.0 if index < stock.ready else minf(snappedf(share, FILL_STEP), 1.0 - FILL_STEP))
	return out


## The module drawn; ModuleDb.NONE for an empty chamber.
func module() -> StringName:
	return _shown.module if _shown != null else ModuleDb.NONE


func level() -> int:
	return _shown.level if _shown != null else 0


## F fires nothing: the fixer's jam (§8т.8), the Kadrovik's seal (§8яэ.4) - the round and its cartridges grey.
func is_jammed() -> bool:
	return _shown != null and _shown.jammed


func is_mute() -> bool:
	return _shown != null and _shown.mute


func is_overclocked() -> bool:
	return _shown != null and _shown.overclocked


## How many cartridges there are; how many of them are full; how full cartridge `index` is.
func shots() -> int:
	return _shown.shares.size() if _shown != null else 0


func ready_shots() -> int:
	return _shown.shares.count(1.0) if _shown != null else 0


func shot_fill(index: int) -> float:
	return _shown.shares[index] if index >= 0 and index < shots() else 0.0


## The shot just recharged flashes.
func is_flashing() -> bool:
	return _flash_left > 0.0


## 1..0 while the round glows after a shot, in glow_color().
func glow() -> float:
	return _glow_left / GLOW_SEC


func glow_color() -> Color:
	return _glow_color


## Cartridge `index`'s square in this control.
func shot_rect(index: int) -> Rect2:
	var foot := Rect2(CASE.SHOTS.position - PLACE.position, CASE.SHOTS.size)
	var middle := foot.get_center().x + (float(index) - float(shots() - 1) * 0.5) * SHOT_STEP
	return Rect2(Vector2(middle - SHOT.x * 0.5, foot.position.y + SHOT_TOP), SHOT)


## §10.5: the round glows for half a second in the colour of what the shot came to.
func _on_drum_fired(result: ShotResult) -> void:
	if result.chamber != Drum.OWN:
		return
	_glow_left = GLOW_SEC
	_glow_color = ShotCaption.color_of(result.outcome)
	queue_redraw()


func _draw() -> void:
	if _shown == null:
		return
	if _glow_left > 0.0:
		draw_arc(AT, CASE.CHAMBER_ROUND - CASE.EDGE_WIDTH - GLOW_WIDTH * 0.5, 0.0, TAU, 96, Color(_glow_color, glow()), GLOW_WIDTH, true)
	if module() == ModuleDb.NONE:
		LOOK.draw_empty(self, AT, RADIUS)
		return
	_draw_chamber()
	for index in shots():
		_draw_shot(index)


## The chamber: bright while a shot is ready, dark while none is; grey in a jam, under the felt while silent.
func _draw_chamber() -> void:
	if is_mute():
		MUTE.draw(self, module(), AT, RADIUS)
		return
	var texture := ChamberIcon.texture_of(module(), false)
	var loaded := ready_shots() > 0
	var lit := loaded and not is_jammed()
	if is_jammed():
		LOOK.disc(self, AT, RADIUS, LOOK.COLOR_JAMMED, LOOK.COLOR_JAMMED_RIM, RIM)
	else:
		if loaded:
			draw_circle(AT, RADIUS + HALO, Color(LOOK.DIAL_TEAL, HALO_ALPHA), true, -1.0, true)
		LOOK.disc(self, AT, RADIUS, LOOK.DIAL_ACTIVE if loaded else COLOR_SPENT, LOOK.DIAL_TEAL if loaded else COLOR_SPENT_RIM, RIM)
	if is_overclocked():
		OVERCLOCK.STATIC.wear(self)
		draw_arc(AT, RADIUS - EDGE_RIM * 0.5, 0.0, TAU, 64, OVERCLOCK.COLOR, EDGE_RIM, true)
		draw_polyline(OVERCLOCK.teeth_points(AT, RADIUS + EDGE_IN, RADIUS + EDGE_OUT, EDGE_TEETH, -PI * 0.5), OVERCLOCK.COLOR, EDGE_LINE, true)
	var ink := ChamberIcon.COLOR_ACTIVE_ON_TEAL if loaded else Color(ChamberIcon.COLOR_ACTIVE, ICON_SPENT_ALPHA)
	if is_jammed():
		ink = LOOK.COLOR_JAMMED_RIM
	ChamberIcon.draw_icon(self, texture, AT - Vector2(0.0, RADIUS * ICON_LIFT), RADIUS * ICON_SHARE, ink, 0.0, 1.0 if lit else 0.0, Palette.HERO)
	for index in PIPS.TOP:
		var at := AT + Vector2((float(index) - float(PIPS.TOP - 1) * 0.5) * PIP * PIP_STEP, RADIUS * PIP_DOWN)
		if index < level():
			draw_circle(at, PIP + 0.9, Color(0.0, 0.0, 0.0, 0.6), true, -1.0, true)
			draw_circle(at, PIP, LOOK.COLOR_JAMMED_RIM if is_jammed() else LOOK.LEVEL_INK, true, -1.0, true)
		else:
			draw_arc(at, PIP - 0.3, 0.0, TAU, 20, LOOK.OPEN_INK, 1.0, true)


## Cartridge `index`, filled from its foot: pale when full, duller while it fills, grey while the chamber cannot fire.
func _draw_shot(index: int) -> void:
	var rect := shot_rect(index)
	var share := shot_fill(index)
	var full := share >= 1.0
	var ink := COLOR_SHOT if full else COLOR_FILLING
	if is_jammed() or is_mute():
		ink = LOOK.COLOR_JAMMED
	if is_flashing() and index == _flash_shot:
		var flashing := _flash_left / FLASH_SEC
		ink = ink.lerp(Color.WHITE, flashing)
		draw_colored_polygon(_shot_points(rect.grow(FLASH_GROW)), Color(1.0, 1.0, 1.0, 0.45 * flashing))
	var points := _shot_points(rect)
	draw_colored_polygon(points, COLOR_HOLLOW)
	if share > 0.0:
		var filled := Rect2(rect.position + Vector2(-1.0, rect.size.y * (1.0 - share)), Vector2(rect.size.x + 2.0, rect.size.y * share + 1.0))
		var level_box := PackedVector2Array([filled.position, Vector2(filled.end.x, filled.position.y), filled.end, Vector2(filled.position.x, filled.end.y)])
		for piece in Geometry2D.intersect_polygons(points, level_box):
			draw_colored_polygon(piece, ink)
	points.append(points[0])
	draw_polyline(points, ink if full else COLOR_HOLLOW_LINE, LINE, true)
	var rim := rect.end.y - CASE_RIM
	draw_line(Vector2(rect.position.x, rim), Vector2(rect.end.x, rim), COLOR_CASE_RIM, LINE)


static func _shot_points(rect: Rect2) -> PackedVector2Array:
	var half := rect.size.x * 0.5
	var nose := rect.size.y * NOSE
	var shoulder := rect.position.y + nose
	var points := PackedVector2Array([Vector2(rect.position.x, rect.end.y), Vector2(rect.position.x, shoulder)])
	for index in range(1, NOSE_POINTS):
		var angle := PI + PI * float(index) / float(NOSE_POINTS)
		points.append(Vector2(rect.position.x + half + cos(angle) * half, shoulder + sin(angle) * nose))
	points.append(Vector2(rect.end.x, shoulder))
	points.append(rect.end)
	return points
