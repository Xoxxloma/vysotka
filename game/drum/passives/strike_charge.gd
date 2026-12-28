## The parent of a passive that leaves its chamber's charge in the fist (rules §8яяг): the strong strike that lands next
## after a shot lets off a small one of the chamber's own, its size and share the child's. One charge: it waits till that
## strike or the room's end, white sparks on his fists meanwhile.
extends PassiveEffect

const FISTS_LOOK := preload("res://drum/passives/fists_look.gd")

## The strike landed: the small one goes a step later, all the strike's blows dealt.
var _due: bool = false
var _look: FISTS_LOOK


## Lets off the small one, its sound with it.
func _strike_out() -> void:
	pass


func listen() -> void:
	hear(BuildWords.STRIKE, _on_strike)
	_look = FISTS_LOOK.sparks(port.hero, port.stage)


func stop() -> void:
	if is_instance_valid(_look):
		_look.queue_free()


func room_started() -> void:
	_due = false
	_look.thin(0)


func shot_ended(_shot: Shot, _at: Vector3) -> void:
	charge()
	_look.show_for(INF)


func advance(_delta: float) -> void:
	if not _due:
		return
	_due = false
	_strike_out()


func _on_strike(_enemy: Actor, _hit: HitInfo) -> void:
	if spend():
		_due = true
		_look.thin(0)
