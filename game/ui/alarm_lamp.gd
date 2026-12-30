## Rules §8яю.2: the alarm's lamp on the hero's instrument - the alarm of the tier he is on, shown and never told: a
## siren lamp in a ring of as many parts as the alarm has levels, a part lit a level; unlit on none. A level risen by
## the boss's fall lights at once, in a flash. Hidden where no alarm is: the roof, the Host's arena, before the first win
## over the first tier's boss; the instrument itself is not in the shelter. Hears the live run itself (bind).
## No class_name: preload("res://ui/alarm_lamp.gd").
extends Control

const RUN_LIVE := preload("res://run/run_live.gd")
const ALARM := preload("res://run/alarm.gd")
## Its place on the instrument (GameHud's Resources corner): the case's free corner between the dial, the chamber and
## the plate.
const SPOT := Rect2(264.0, 206.0, 30.0, 30.0)
const FLASH_SEC := 0.8

## The house's amber; the flash's white heat, an unlit part, the nest's bottom.
const LIT := NeonLook.AMBER
const HOT := Color(1.0, 0.95, 0.84)
const UNLIT := Color(0.56, 0.52, 0.47)
const NEST := Color("#070a0e")
## The ring: its width (a share of the lamp's radius), the gap between two parts (radians).
const RING_SHARE := 0.17
const PART_GAP := 0.48
## The flash's light: circles of it one in another, the widest this many radii.
const GLOW_RINGS := 10
const GLOW_RADII := 2.3
const GLOW_STEP := 0.14
const GLOW_ALPHA := 0.085

## The alarm shown: the parts lit and all of them.
var level: int = 0
var cap: int = 0
## The flash of a rise: 0 its first frame, 1 settled.
var beat: float = 1.0:
	set(value):
		beat = value
		queue_redraw()

var _live: RUN_LIVE
## The tier whose alarm it shows; 0 none.
var _tier: int = 0
var _tween: Tween


func _init() -> void:
	name = "AlarmLamp"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = SPOT.position
	size = SPOT.size
	visible = false


func bind(live: RUN_LIVE) -> void:
	_live = live
	live.room_started.connect(_on_room_started)
	live.alarm_changed.connect(_on_alarm_changed)


func _on_room_started(info: RoomInfo) -> void:
	_tier = 0 if Tiers.is_roof(info.level) or _live.in_host_arena() else info.level
	var alarm := _live.tier_alarm(_tier)
	cap = alarm.cap
	_show_level(alarm.level)


## The save's change by the win over the tier's boss: the run stays on its own level, the lamp shows what he has
## raised. A fall comes with his death: the shelter's door tells it.
func _on_alarm_changed(change: AlarmChange) -> void:
	if change.tier != _tier or change.now < level:
		return
	var risen := change.now > level
	_show_level(change.now)
	if risen:
		_flash()


func _show_level(value: int) -> void:
	if _tween != null:
		_tween.kill()
	level = value
	beat = 1.0
	visible = _tier > 0 and cap > 0 and ALARM.known()


## On the wall clock: the boss's fall slows the world.
func _flash() -> void:
	beat = 0.0
	_tween = create_tween().set_ignore_time_scale(true)
	_tween.tween_property(self, ^"beat", 1.0, FLASH_SEC)


func _draw() -> void:
	var center := size * 0.5
	var radius := size.x * 0.5
	if beat < 1.0:
		for i: int in GLOW_RINGS:
			draw_circle(center, radius * (GLOW_RADII - i * GLOW_STEP), Color(LIT, GLOW_ALPHA * (1.0 - beat)), true, -1.0, true)
	draw_circle(center, radius, NEST, true, -1.0, true)
	draw_arc(center, radius - 0.8, 0.0, TAU, 64, HudDial.COLOR_EDGE, 1.6, true)
	var width := radius * RING_SHARE
	var ring := radius - 3.4 - width * 0.5
	_draw_parts(center, ring, width)
	_draw_siren(center, (ring - width * 0.5) * 0.62)


## The ring's parts from its foot round by the left; the newest hot while the flash lasts.
func _draw_parts(center: Vector2, ring: float, width: float) -> void:
	var step := TAU / cap
	var gap := PART_GAP if cap > 1 else 0.0
	for i: int in cap:
		var from := PI * 0.5 + i * step + gap * 0.5
		if i < level:
			draw_arc(center, ring, from, from + step - gap, 32, _heat() if i == level - 1 else LIT, width, true)
		else:
			draw_arc(center, ring, from, from + step - gap, 32, Color(UNLIT, 0.55), maxf(width * 0.45, 1.2), true)


## The siren of half height `h`: a dome on its foot; its outline alone unlit.
func _draw_siren(center: Vector2, h: float) -> void:
	var w := h * 0.78
	var points := PackedVector2Array([center + Vector2(-w, h * 0.58)])
	for i: int in 17:
		var angle := PI + PI * i / 16.0
		points.append(center + Vector2(cos(angle) * w, -h * 0.1 + sin(angle) * h * 0.9))
	points.append(center + Vector2(w, h * 0.58))
	if level > 0:
		draw_colored_polygon(points, _heat())
		draw_circle(center + Vector2(0.0, -h * 0.05), h * 0.34, HOT, true, -1.0, true)
	else:
		points.append(points[0])
		draw_polyline(points, UNLIT, maxf(h * 0.16, 1.2), true)
	draw_rect(Rect2(center + Vector2(-w * 1.25, h * 0.58), Vector2(w * 2.5, h * 0.42)), _heat() if level > 0 else UNLIT)


## The newest light's colour: white hot as it lights, the amber settled.
func _heat() -> Color:
	return HOT.lerp(LIT, beat)
