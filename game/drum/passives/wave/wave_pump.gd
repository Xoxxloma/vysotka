## The fists pump «Импульс» up (rules §8яяг): each swing of them that hit, however many it hit, makes the next wave
## `wave_pump/each` (a share) harder, `wave_pump/most` at the most, and `wave_pump/wide` wider, `wave_pump/wide_most` at the
## most. A shot spends it all, a new room takes it. A repeat neither has it nor spends it. White sparks on the drum, more for
## each.
extends PassiveEffect

const WAVE := preload("res://drum/effects/wave.gd")
const CHARGE_LOOK := preload("res://drum/passives/charge_look.gd")
const FISTS_LOOK := preload("res://drum/passives/fists_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"wave_pump/each": 0.06,
	&"wave_pump/each_l2": 0.08,
	&"wave_pump/each_l3": 0.1,
	&"wave_pump/most": 0.5,
	&"wave_pump/wide": 0.03,
	&"wave_pump/wide_l2": 0.04,
	&"wave_pump/wide_l3": 0.05,
	&"wave_pump/wide_most": 0.25,
}
## The sparks of a full charge.
const LINES := 6

## The swings that hit since the last shot.
var _swings: int = 0
var _look: FISTS_LOOK


func _init() -> void:
	tuning = TUNING


func listen() -> void:
	_look = FISTS_LOOK.drum(port.hero, port.stage)
	if port.fists != null:
		follow(port.fists.swing_resolved, _on_swing)


func stop() -> void:
	if is_instance_valid(_look):
		_look.queue_free()


func room_started() -> void:
	_gathered(0)


func shape(shot: Shot) -> void:
	if not shot.repeated:
		shot.shape(WAVE.WIDER, minf(tune(&"wave_pump/wide") * _swings, tune(&"wave_pump/wide_most")))


func shot_started(shot: Shot) -> void:
	if shot.repeated:
		return
	shot.might.raise(_harder())
	_gathered(0)


func _on_swing(hits: int, _kills: int) -> void:
	if hits <= 0:
		return
	var full := _is_full()
	_gathered(_swings + 1)
	if _is_full() and not full:
		CHARGE_LOOK.flash(port.hero)


func _harder() -> float:
	return minf(tune(&"wave_pump/each") * _swings, tune(&"wave_pump/most"))


func _is_full() -> bool:
	return _harder() >= tune(&"wave_pump/most")


func _gathered(swings: int) -> void:
	_swings = swings
	_look.thin(ceili(LINES * _harder() / tune(&"wave_pump/most")))
	if swings > 0:
		_look.show_for(INF)
