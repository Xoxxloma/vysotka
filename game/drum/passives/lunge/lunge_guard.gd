## «Стриж» lands covered (rules §8яяг): for `lunge_guard/sec` s after the landing the first blow at the hero does not go
## through, not oftener than once in `lunge_guard/every` s (a fall over an edge does: it is true damage). The blow stopped
## throws off everyone within `lunge_guard/radius` m of him and strikes them for `lunge_guard/damage`. A white line round
## him while it holds.
extends PassiveEffect

const LOOK := preload("res://drum/passives/guard_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"lunge_guard/sec": 2.0,
	&"lunge_guard/every": 6.0,
	&"lunge_guard/every_l2": 5.0,
	&"lunge_guard/every_l3": 4.0,
	&"lunge_guard/radius": 2.5,
	&"lunge_guard/push": 10.0,
	&"lunge_guard/damage": 15.0,
	&"lunge_guard/damage_l2": 20.0,
	&"lunge_guard/damage_l3": 25.0,
}
## «Заслон»'s: the blow stopped.
const SOUND := &"screen_block"

## Seconds its charge still holds; seconds till it may hold again after a blow it took.
var _left: float = 0.0
var _rest: float = 0.0
## A blow stopped: it bursts a step later, the striker's blow over.
var _due: bool = false
var _look := LOOK.new()


func _init() -> void:
	tuning = TUNING


func listen() -> void:
	cover(_on_hit)
	_look.put_on(port.hero)
	_look.hold(_holds())


func stop() -> void:
	_look.drop()


func room_started() -> void:
	_due = false
	_look.hold(_holds())


func shot_ended(_shot: Shot, _at: Vector3) -> void:
	charge()
	_left = tune(&"lunge_guard/sec")
	_look.hold(_holds())


func advance(delta: float) -> void:
	if _due:
		_due = false
		_burst()
	_rest = maxf(_rest - delta, 0.0)
	if is_charged():
		_left -= delta
		if _left <= 0.0:
			spend()
	_look.hold(_holds())


func _holds() -> bool:
	return is_charged() and _rest <= 0.0


func _on_hit(hit: HitInfo) -> bool:
	if not _holds() or hit.amount <= 0.0:
		return true
	spend()
	_rest = tune(&"lunge_guard/every")
	_look.hold(_holds())
	_due = true
	Events.sfx.emit(SOUND, Vector3.INF)
	return false


func _burst() -> void:
	var here := Shot.flat(port.hero.global_position)
	var shot := port.shot_of(chamber)
	var radius := shot.lengthened(tune(&"lunge_guard/radius"))
	for enemy in port.targets():
		var offset := Shot.flat(enemy.global_position) - here
		if offset.length() <= radius:
			strike(enemy, tune(&"lunge_guard/damage"), offset.normalized(), tune(&"lunge_guard/push"), shot)
	shot.traces.ring(here, radius, ChamberFx.FLASH_WHITE, Shot.TRACES.TRACE_SEC, 0.3)
	ChamberFx.dust_ring(port.stage, here, radius)
