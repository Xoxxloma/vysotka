## «Стриж» unhurt flies harder (rules §8яяг): every landing with no blow taken since the last one makes the next flights
## `lunge_clean/each` (a share) harder, `lunge_clean/most` such at the most. A blow that went through begins it anew, one
## stopped does not. A white spark at his feet for each.
extends PassiveEffect

const LOOK := preload("res://drum/passives/feet_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"lunge_clean/each": 0.3,
	&"lunge_clean/each_l2": 0.36,
	&"lunge_clean/each_l3": 0.42,
	&"lunge_clean/most": 3.0,
}
const SPARKS_RADIUS := 0.45

var _clean: int = 0
var _look: LOOK


func _init() -> void:
	tuning = TUNING


func listen() -> void:
	hear(BuildWords.HURT, _on_hurt)
	_look = LOOK.under(port.hero, SPARKS_RADIUS)


func stop() -> void:
	if is_instance_valid(_look):
		_look.queue_free()


func shot_started(shot: Shot) -> void:
	shot.might.raise(tune(&"lunge_clean/each") * _clean)


func shot_ended(_shot: Shot, _at: Vector3) -> void:
	_count(mini(_clean + 1, roundi(tune(&"lunge_clean/most"))))


func _on_hurt(_hit: HitInfo, blocked: bool) -> void:
	if not blocked:
		_count(0)


func _count(clean: int) -> void:
	_clean = clean
	_look.show_lines(clean)
