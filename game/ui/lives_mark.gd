## Task 80.6 (rules §8л.17; the author 20.12: «сейчас непонятно что герой умирает»): the
## HUD's «ЖИЗНИ ×N» loses its life before his eyes. On a revive (Events.player_revived)
## the old count is held a beat, then the chip flashes bright and swells as the number
## drops by one; at ×0 it stays a moment, then fades and hides. On the wall's clock
## (the world is stopped then: PlayerRevive's freeze). Any other count (Events.
## lives_changed: a run's lives, «Настоящее желание»'s one more) - the GameHud's own
## set_lives, the flash cut.
## A child of the chip (GameHud builds it). No class_name: preload("res://ui/lives_mark.gd").
extends Node

const NODE_NAME := "LivesFlash"
const TEXT_KEY := &"HUD_LIVES"
## Seconds: the old count held, the flash's rise and its way back.
const HOLD_SEC := 0.18
const FLASH_IN := 0.06
const FLASH_OUT := 0.45
## The flash's brightness (the chip's teal x this) and swell.
const FLASH := Color(2.4, 2.4, 2.4)
const SWELL := 1.45
## At ×0: shown this long after the flash, then faded over FADE_SEC.
const ZERO_HOLD := 0.9
const FADE_SEC := 0.35

var _tween: Tween
## The counts the chip dropped to so far (tests).
var lost_to: Array[int] = []


func _ready() -> void:
	name = NODE_NAME
	Events.lives_changed.connect(_on_lives_changed)
	Events.player_revived.connect(_on_revived)


## The flash on now.
func flashing() -> bool:
	return _tween != null and _tween.is_valid() and _tween.is_running()


func _chip() -> Label:
	return get_parent() as Label


func _on_lives_changed(_count: int) -> void:
	_settle()


func _on_revived(_hit: HitInfo, _hp: float, lives: int) -> void:
	var chip := _chip()
	if chip == null:
		return
	_settle()
	lost_to.append(lives)
	chip.text = tr(TEXT_KEY) % (lives + 1)
	chip.visible = true
	_tween = create_tween()
	_tween.set_ignore_time_scale(true)
	_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tween.tween_interval(HOLD_SEC)
	_tween.tween_callback(_drop.bind(lives))
	_tween.tween_property(chip, ^"modulate", FLASH, FLASH_IN)
	_tween.parallel().tween_property(chip, ^"scale", Vector2.ONE * SWELL, FLASH_IN)
	_tween.tween_property(chip, ^"modulate", Color.WHITE, FLASH_OUT)
	_tween.parallel().tween_property(chip, ^"scale", Vector2.ONE, FLASH_OUT).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if lives <= 0:
		_tween.tween_interval(ZERO_HOLD)
		_tween.tween_property(chip, ^"modulate:a", 0.0, FADE_SEC)
		_tween.tween_callback(_hide)


## The number one less, the swell round the chip's middle.
func _drop(lives: int) -> void:
	var chip := _chip()
	chip.text = tr(TEXT_KEY) % maxi(lives, 0)
	chip.pivot_offset = chip.size * 0.5


func _hide() -> void:
	var chip := _chip()
	chip.visible = false
	chip.modulate = Color.WHITE


## The flash cut, the chip as the HUD set it.
func _settle() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null
	var chip := _chip()
	if chip != null:
		chip.modulate = Color.WHITE
		chip.scale = Vector2.ONE
