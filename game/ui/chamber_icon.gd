## Task 30 (the author's tasks/30_perks.md, «Карточки»; the lead's slice A): the
## drum's chamber icons - the generated neon cards made vector and evened out
## (tools/art/chamber_icons.py: art/ui/chambers/<id>.svg, <id>.png and the same
## vector with a thicker line <id>_small.png for the small places), white
## lines on transparent; the colour and the glow are the engine's, by the
## chamber's type:
## - an active one the hero's teal (on the HUD dial's teal disc a pale teal);
## - a passive one dim white, no glow;
## - an empty one its dashed circle, grey.
## §8яу.1 (task 50): no cursed chamber - its broken gear and the sealed one's
## padlock gone with it. Task 50's chambers (§8яу.19, 32: «Гиперболоид» `rail`,
## «Гарпун», «Белый шум», «Инжектор» `vent`, «Обратная связь» `whisper`) drawn
## by hand in the same vector (tools/art/new_icons.py).
## No red ever; teal only for the hero's own. The same icon on the drum's
## circle (DrumWidget), over the hero (ChamberMark), on the cursor
## (FightCursor) and on an augment's card (CardChoiceScreen). The modules of the
## old drum have none: their letters stay. A boss's trophy is no chamber's (§8яф.2,
## task 55): its icon is its slot's (TrophySlots, art/ui/trophies).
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
const EMPTY := &"empty"
const KINDS: Array[StringName] = [ACTIVE, PASSIVE, EMPTY]
## The empty one's icon (its file's name).
const EMPTY_ID := &"empty"
## The colours by type (the author: active teal, passive dim white).
const COLOR_ACTIVE := Palette.HERO
## On a teal disc (the HUD dial's active chamber, §8як.8) the teal pale, to read.
const COLOR_ACTIVE_ON_TEAL := Color(0.84, 0.97, 0.95)
const COLOR_PASSIVE := Color(0.86, 0.88, 0.92, 0.72)
const COLOR_EMPTY := Color(Palette.GREY, 0.75)
## The glow under an icon: its colour by type (none for a passive or an empty
## one), how far it reaches past the icon, how strong at most.
const GLOW_REACH := 0.18
const GLOW_ALPHA := 0.35

static var _textures: Dictionary = {}

## The module's id (or EMPTY_ID) and its type.
var id: StringName = &"":
	set(value):
		id = value
		queue_redraw()
var kind: StringName = ACTIVE:
	set(value):
		kind = value
		queue_redraw()
## The small file (a thicker line) for a small place.
var small: bool = false
## Its glow, 0 to 1 (the chamber under the hammer brighter).
var glow: float = 0.6


## The icon's texture of `icon_id`; null when there is none (a module of the old
## drum; a trophy's is TrophySlots.texture_of).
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
	if chamber_kind == EMPTY:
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
	return COLOR_EMPTY


## The glow's colour of `chamber_kind`; transparent when it has none.
static func glow_of(chamber_kind: StringName) -> Color:
	return Palette.HERO if chamber_kind == ACTIVE else Color.TRANSPARENT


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


## Draws the icon of a chamber of `chamber_kind` holding `module`; false when
## there is none to draw.
static func draw_chamber(canvas: CanvasItem, chamber_kind: StringName, module: StringName, centre: Vector2, size: float, glow: float = 0.6, on_teal: bool = false, small_one: bool = true) -> bool:
	var texture := texture_of(icon_of(chamber_kind, module), small_one)
	if texture == null:
		return false
	draw_icon(canvas, texture, centre, size, color_of(chamber_kind, on_teal), 0.0, glow, glow_of(chamber_kind))
	return true


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	var side := minf(size.x, size.y)
	draw_chamber(self, kind, id, size * 0.5, side, glow, false, small)
