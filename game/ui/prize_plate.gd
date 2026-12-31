## A prize that is a number, not a card (a resident's scrap, his health), as the choice of cards shows it: a plate of a
## poster's size with the same cream band for its name, the prize's sign large on dark steel over it. The signs are the
## doors' stencils. No class_name: preload("res://ui/prize_plate.gd").
extends Control

const CARD_POSTER := preload("res://ui/card_poster.gd")
## A card's key of its sign: one of SIGNS.
const KEY := "sign"
const UPGRADE := &"upgrade"
const SCRAP := &"scrap"
const HEALTH := &"health"
## Each sign: its stencil, its ink (the health's the health bar's green), its turn - the crossed way's stencil turned
## on its side is a plus - and its side, a share of the plate's width.
const SIGNS: Dictionary[StringName, Dictionary] = {
	UPGRADE: {"stencil": preload("res://art/ui/door_stencils/next.png"), "ink": Palette.UI_HEAD, "turn": 0.0, "side": 1.2},
	SCRAP: {"stencil": preload("res://art/ui/door_stencils/nut.png"), "ink": Palette.STEEL, "turn": 0.0, "side": 1.25},
	HEALTH: {"stencil": preload("res://art/ui/door_stencils/cross.png"), "ink": Palette.GREEN, "turn": PI * 0.25, "side": 0.8},
}
## The posters' cream, the plate's dark, its rim.
const CREAM := Color(0.97, 0.91, 0.79)
const DARK := Color(0.1, 0.12, 0.15)
const RIM := 2

var sign_id: StringName = &""


## True for a card drawn as a plate.
static func is_plate(card: Dictionary) -> bool:
	return SIGNS.has(card.get(KEY, &""))


func _init(id: StringName, title_text: String) -> void:
	name = "Plate"
	sign_id = id
	custom_minimum_size = CARD_POSTER.SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back := Panel.new()
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var steel := UiStyle.panel_box(Palette.UI_HEAD, DARK, RIM)
	steel.set_corner_radius_all(0)
	back.add_theme_stylebox_override(&"panel", steel)
	add_child(back)
	var cream := ColorRect.new()
	cream.color = CREAM
	cream.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cream.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cream.anchor_top = 1.0 - CARD_POSTER.BAND
	cream.offset_left = RIM
	cream.offset_right = -RIM
	cream.offset_bottom = -RIM
	add_child(cream)
	add_child(_mark(SIGNS[id]))
	add_child(CARD_POSTER.band(title_text, ""))


## The sign in the middle of the dark over the band.
func _mark(row: Dictionary) -> TextureRect:
	var out := TextureRect.new()
	out.name = "Sign"
	out.texture = row["stencil"]
	out.modulate = row["ink"]
	out.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	out.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var share: float = row["side"]
	var side := CARD_POSTER.SIZE.x * share
	out.size = Vector2.ONE * side
	out.position = (Vector2(CARD_POSTER.SIZE.x, CARD_POSTER.SIZE.y * (1.0 - CARD_POSTER.BAND)) - out.size) * 0.5
	out.pivot_offset = out.size * 0.5
	out.rotation = row["turn"]
	return out
