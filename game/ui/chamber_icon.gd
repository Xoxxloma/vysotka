## Task 30 (the author's tasks/30_perks.md, «Карточки»; the lead's slice A): the
## drum's chamber icons - the generated neon cards made vector and evened out
## (tools/art/chamber_icons.py: art/ui/chambers/<id>.svg, <id>.png and the same
## vector with a thicker line <id>_small.png for the small places), white
## lines on transparent; the colour, the glow, the flicker and the turn are the
## engine's, by the chamber's type:
## - an active one the hero's teal (on the HUD dial's teal disc a pale teal);
## - a passive one dim white, no glow;
## - the cursed one violet, flickering, its broken gear rocking a little;
## - an empty one its dashed circle, grey;
## - the sealed one its padlock, the cursed one's pale violet.
## No red ever; teal only for the hero's own. The same icon on the drum's
## circle (DrumWidget), over the hero (ChamberMark), on the cursor
## (FightCursor) and on an augment's card (CardChoiceScreen). The modules of the
## old drum and the bosses' trophies have none: their letters stay.
##
## As a Control it draws the icon `id` of type `kind` in its box (an augment's
## card); the static draw_icon() serves any CanvasItem.
class_name ChamberIcon
extends Control

const DIR := "res://art/ui/chambers/"
const SMALL_SUFFIX := "_small"
## The types (DrumWidget.dial_kind's names).
const ACTIVE := &"active"
const PASSIVE := &"passive"
const CURSED := &"cursed"
const EMPTY := &"empty"
const SEALED := &"sealed"
const KINDS: Array[StringName] = [ACTIVE, PASSIVE, CURSED, EMPTY, SEALED]
## The specials' icons (their files' names).
const CURSED_ID := &"cursed"
const EMPTY_ID := &"empty"
const SEALED_ID := &"sealed"
## The colours by type (the author: active teal, passive dim white, cursed violet).
const COLOR_ACTIVE := Palette.HERO
## On a teal disc (the HUD dial's active chamber, §8як.8) the teal pale, to read.
const COLOR_ACTIVE_ON_TEAL := Color(0.84, 0.97, 0.95)
const COLOR_PASSIVE := Color(0.86, 0.88, 0.92, 0.72)
const COLOR_CURSED := Palette.GLITCH_PALE
const COLOR_EMPTY := Color(Palette.GREY, 0.75)
const COLOR_SEALED := Palette.GLITCH_PALE
## The glow under an icon: its colour by type (none for a passive or an empty
## one), how far it reaches past the icon, how strong at most.
const GLOW_REACH := 0.18
const GLOW_ALPHA := 0.35
## The cursed one: its flicker (the alpha's low, its rate) and its rocking
## (degrees either way, a second's turns).
const FLICKER_LOW := 0.72
const FLICKER_HZ := 7.0
const ROCK_DEG := 5.0
const ROCK_HZ := 0.35

static var _textures: Dictionary = {}

## The module's id (or CURSED_ID, EMPTY_ID, SEALED_ID) and its type.
var id: StringName = &"":
	set(value):
		id = value
		queue_redraw()
var kind: StringName = ACTIVE:
	set(value):
		kind = value
		set_process(kind == CURSED)
		queue_redraw()
## The small file (a thicker line) for a small place.
var small: bool = false
## Its glow, 0 to 1 (the chamber under the hammer brighter).
var glow: float = 0.6
var _clock: float = 0.0


## The icon's texture of `icon_id`; null when there is none (a module of the old
## drum, a trophy).
static func texture_of(icon_id: StringName, small_one: bool = true) -> Texture2D:
	if icon_id == &"":
		return null
	var path := DIR + String(icon_id) + (SMALL_SUFFIX if small_one else "") + ".png"
	if not _textures.has(path):
		_textures[path] = load(path) as Texture2D if ResourceLoader.exists(path) else null
	return _textures[path]


static func has_icon(icon_id: StringName) -> bool:
	return texture_of(icon_id, false) != null


## The icon a chamber of `chamber_kind` holding `module` draws: the module's for
## an active or a passive one (none when it has no art), the specials' own.
static func icon_of(chamber_kind: StringName, module: StringName) -> StringName:
	match chamber_kind:
		CURSED:
			return CURSED_ID
		SEALED:
			return SEALED_ID
		EMPTY:
			return EMPTY_ID
	return module if has_icon(module) else &""


## The colour of an icon of `chamber_kind`; `on_teal` for an active one on a
## teal disc.
static func color_of(chamber_kind: StringName, on_teal: bool = false) -> Color:
	match chamber_kind:
		ACTIVE:
			return COLOR_ACTIVE_ON_TEAL if on_teal else COLOR_ACTIVE
		PASSIVE:
			return COLOR_PASSIVE
		CURSED:
			return COLOR_CURSED
		SEALED:
			return COLOR_SEALED
	return COLOR_EMPTY


## The glow's colour of `chamber_kind`; transparent when it has none.
static func glow_of(chamber_kind: StringName) -> Color:
	match chamber_kind:
		ACTIVE:
			return Palette.HERO
		CURSED:
			return Palette.GLITCH
	return Color.TRANSPARENT


## The cursed one's flicker at `time` (its alpha's share, FLICKER_LOW to 1):
## uneven, as a faulty lamp.
static func flicker(time: float) -> float:
	var wave := sin(time * TAU * FLICKER_HZ) * 0.5 + sin(time * TAU * FLICKER_HZ * 2.3 + 1.7) * 0.3 + sin(time * TAU * 0.9) * 0.2
	return lerpf(FLICKER_LOW, 1.0, clampf(wave * 0.5 + 0.5, 0.0, 1.0))


## The cursed one's rock at `time` (radians).
static func rock(time: float) -> float:
	return deg_to_rad(ROCK_DEG) * sin(time * TAU * ROCK_HZ)


## Draws `texture` on `canvas` centred on `centre`, `size` across, in `color`,
## turned `angle`, its glow `glow_color` under it at `glow` (0 none).
static func draw_icon(canvas: CanvasItem, texture: Texture2D, centre: Vector2, size: float, color: Color, angle: float = 0.0, glow: float = 0.0, glow_color: Color = Color.TRANSPARENT) -> void:
	if texture == null or size <= 1.0:
		return
	canvas.draw_set_transform(centre, angle, Vector2.ONE)
	if glow > 0.0 and glow_color.a > 0.0:
		for step: float in [1.0, 0.5]:
			var grown := size * (1.0 + GLOW_REACH * step)
			canvas.draw_texture_rect(texture, Rect2(Vector2.ONE * -grown * 0.5, Vector2.ONE * grown), false, Color(glow_color, GLOW_ALPHA * glow * (0.55 if step > 0.75 else 1.0)))
	canvas.draw_texture_rect(texture, Rect2(Vector2.ONE * -size * 0.5, Vector2.ONE * size), false, color)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Draws the icon of a chamber of `chamber_kind` holding `module` at `time` (the
## cursed one's flicker and rock); false when there is none to draw.
static func draw_chamber(canvas: CanvasItem, chamber_kind: StringName, module: StringName, centre: Vector2, size: float, time: float, glow: float = 0.6, on_teal: bool = false, small_one: bool = true) -> bool:
	var icon := icon_of(chamber_kind, module)
	var texture := texture_of(icon, small_one)
	if texture == null:
		return false
	var color := color_of(chamber_kind, on_teal)
	var angle := 0.0
	if chamber_kind == CURSED:
		color.a *= flicker(time)
		angle = rock(time)
	draw_icon(canvas, texture, centre, size, color, angle, glow, glow_of(chamber_kind))
	return true


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	set_process(kind == CURSED)


func _process(delta: float) -> void:
	_clock += delta
	queue_redraw()


func _draw() -> void:
	var side := minf(size.x, size.y)
	draw_chamber(self, kind, id, size * 0.5, side, _clock, glow, false, small)
