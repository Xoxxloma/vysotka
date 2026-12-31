## «Гарпун»'s catch stands for the hero (rules §8яяг): for `harpoon_shield/sec` s after the hook the first blow at him goes to
## the hooked one, no oftener than every `harpoon_shield/every` s; a boss takes nothing by it, the blow is stopped all the
## same. The cable runs to it, a white line round him while it holds; the blow stopped is a white ring at his feet.
extends PassiveEffect

const HARPOON := preload("res://drum/effects/harpoon.gd")
const CABLE := preload("res://drum/harpoon_look.gd")
const CHARGE_LOOK := preload("res://drum/passives/charge_look.gd")
const GUARD_LOOK := preload("res://drum/passives/guard_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"harpoon_shield/sec": 3.0,
	&"harpoon_shield/every": 6.0,
	&"harpoon_shield/every_l2": 5.0,
	&"harpoon_shield/every_l3": 4.0,
}
## «Заслон»'s: the blow stopped.
const SOUND := &"screen_block"
const RING_RADIUS := 1.6
const RING_WIDTH := 0.2

## The shot it holds by and the one it hooked (perhaps freed since).
var _shot: Shot
var _hooked: Variant
## Seconds it still holds; seconds till it may hold again after a blow it took.
var _left: float = 0.0
var _rest: float = 0.0
var _cable: CABLE
var _look := GUARD_LOOK.new()


func _init() -> void:
	tuning = TUNING


func listen() -> void:
	cover(_on_blow)
	_look.put_on(port.hero)


func stop() -> void:
	_let_go()
	_look.drop()


func room_started() -> void:
	_let_go()


func shot_told(shot: Shot, word: StringName, _at: Vector3, enemy: Actor) -> void:
	if word != HARPOON.HOOKED or shot == _shot or enemy.health.is_dead():
		return
	_let_go()
	_shot = shot
	_hooked = enemy
	_left = tune(&"harpoon_shield/sec")
	charge()


func advance(delta: float) -> void:
	_rest = maxf(_rest - delta, 0.0)
	if not is_charged():
		return
	_left -= delta
	if _left <= 0.0 or not _alive():
		_let_go()
	elif _rest <= 0.0 and not is_instance_valid(_cable):
		_cable = CABLE.fire(port.hero, (_hooked as Actor).global_position, port.room())
		_cable.attach(_hooked as Actor)
		_look.hold(true)


func _alive() -> bool:
	return is_instance_valid(_hooked) and not (_hooked as Actor).health.is_dead()


func _on_blow(hit: HitInfo) -> bool:
	if not is_charged() or _rest > 0.0 or hit.amount <= 0.0 or not _alive():
		return true
	var hooked: Actor = _hooked
	_let_go()
	_rest = tune(&"harpoon_shield/every")
	Events.sfx.emit(SOUND, Vector3.INF)
	port.shot_of(chamber).traces.ring(Shot.flat(port.hero.global_position), RING_RADIUS, ChamberFx.FLASH_WHITE, Shot.TRACES.TRACE_SEC, RING_WIDTH)
	CHARGE_LOOK.pass_on(port.stage, port.hero, hooked.global_position)
	if not hooked.has_trait(Traits.BOSS_BODY):
		strike(hooked, hit.amount)
	return false


func _let_go() -> void:
	spend()
	_look.hold(false)
	if is_instance_valid(_cable):
		_cable.release()
	_cable = null
