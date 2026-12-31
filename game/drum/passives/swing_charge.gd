## The parent of a passive that charges the hero's next swings of the fists (rules §8яяг): so many of them, each spent by a
## swing that hits - no miss, no strong strike spends one - and kept till then or the room's end. Laid again they do not
## add up: the larger number stands. On his fists a piece of the child's look for every swing left.
extends PassiveEffect

const FISTS_LOOK := preload("res://drum/passives/fists_look.gd")

var _swings: int = 0
var _look: FISTS_LOOK


## What is on his fists while they wait.
func _on_the_fists() -> FISTS_LOOK:
	return FISTS_LOOK.sparks(port.hero, port.stage)


## A charged swing has hit, its blows dealt.
func _swung() -> void:
	pass


## So many are charged now: some laid, one spent, or 0 - all gone.
func _waiting(_left: int) -> void:
	pass


func lay(swings: int) -> void:
	_count(maxi(_swings, swings))


func listen() -> void:
	_look = _on_the_fists()
	if port.fists != null:
		follow(port.fists.swing_resolved, _on_swing)


func stop() -> void:
	_count(0)
	if is_instance_valid(_look):
		_look.queue_free()


func room_started() -> void:
	_count(0)


func _on_swing(hits: int, _kills: int) -> void:
	if _swings <= 0 or hits <= 0:
		return
	_count(_swings - 1)
	_swung()


func _count(swings: int) -> void:
	_swings = swings
	_waiting(swings)
	if is_instance_valid(_look):
		_look.thin(swings)
		if swings > 0:
			_look.show_for(INF)
