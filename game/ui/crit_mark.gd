## The chance of a shot's crit on the drum widget (§8яф.23): round the chamber under the hammer, a small «крит» on its
## left and the hero's teal per cent on its right, while his cards give his shots one at all. It grows with
## «Пристрелка»'s shots and flares white as a shot is a crit. It reads the knob's chance alone - not «Метка»'s, which is
## one enemy's.
extends Control

const NAME := "CritMark"
const WORD := &"DRUM_SHOT_CRIT"
const CHANCE := "%d%%"
const FLASH_SEC := 0.5
## How much larger the per cent is at the flare's peak.
const FLASH_GROW := 0.7
const FLASH_COLOR := Color(1.0, 1.0, 1.0)
## In the dial's pixels (its chamber's half side HALF): the gap to the chamber, the baseline under its centre, the
## letters' sizes, the outline.
const HALF := 14.0
const GAP := 5.0
const DOWN := 8.0
const WORD_FONT := 8.5
const CHANCE_FONT := 12.0
const EDGE := 4
const EDGE_COLOR := Color(0.0, 0.0, 0.0, 0.85)

var _flash := 0.0
var _chance := 0.0
var _half := HALF


func _init() -> void:
	name = NAME
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	Events.enemy_hit.connect(_on_enemy_hit)


func _process(delta: float) -> void:
	_flash = maxf(_flash - delta, 0.0)
	_chance = Crit.capped(ShotCrit.tuned(&"shot_crit/chance"))
	visible = _chance > 0.0 or is_flaring()
	if visible:
		queue_redraw()


## At the chamber under the hammer: its centre `at` and its half side in the widget.
func place(at: Vector2, half: float) -> void:
	position = at
	_half = half
	queue_redraw()


## What it says of the chance: «15%».
func said() -> String:
	return CHANCE % Strings.percent(_chance)


## A crit has just landed.
func is_flaring() -> bool:
	return _flash > 0.0


func _draw() -> void:
	var unit := _half / HALF
	var share := _flash / FLASH_SEC
	var side := _half + GAP * unit
	var small := maxi(roundi(WORD_FONT * unit), 6)
	var plain := HudDial.plate_font(false, false)
	var word := Strings.of(WORD)
	var left := -side - plain.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x
	draw_string(plain, Vector2(left, DOWN * unit), word, HORIZONTAL_ALIGNMENT_LEFT, -1, small, HudDial.COLOR_WORD.lerp(FLASH_COLOR, share))
	var bold := HudDial.plate_font(true, false)
	var large := maxi(roundi(CHANCE_FONT * unit * (1.0 + FLASH_GROW * share)), 6)
	draw_string_outline(bold, Vector2(side, DOWN * unit), said(), HORIZONTAL_ALIGNMENT_LEFT, -1, large, EDGE, EDGE_COLOR)
	draw_string(bold, Vector2(side, DOWN * unit), said(), HORIZONTAL_ALIGNMENT_LEFT, -1, large, Palette.HERO.lerp(FLASH_COLOR, share))


func _on_enemy_hit(_enemy: Actor, hit: HitInfo) -> void:
	if hit.shot_crit > 1.0:
		_flash = FLASH_SEC
