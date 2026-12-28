## «Гарпун»'s catch stands for the hero (rules §8яяг): for `harpoon_shield/sec` s after the hook the first blow at him goes to
## the hooked one, no oftener than every `harpoon_shield/every` s; a boss takes nothing by it, the blow is stopped all the
## same. The cable runs to it while it holds.
extends PassiveEffect

const HARPOON := preload("res://drum/effects/harpoon.gd")
const CABLE := preload("res://drum/harpoon_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"harpoon_shield/sec": 3.0,
	&"harpoon_shield/every": 6.0,
	&"harpoon_shield/every_l2": 5.0,
	&"harpoon_shield/every_l3": 4.0,
}
## «Заслон»'s: the blow stopped.
const SOUND := &"screen_block"

## The shot it holds by and the one it hooked (perhaps freed since).
var _shot: Shot
var _hooked: Variant
## Seconds it still holds; seconds till it may hold again after a blow it took.
var _left: float = 0.0
var _rest: float = 0.0
var _cable: CABLE


func _init() -> void:
	tuning = TUNING


func listen() -> void:
	cover(_on_blow)


func stop() -> void:
	_let_go()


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


func _alive() -> bool:
	return is_instance_valid(_hooked) and not (_hooked as Actor).health.is_dead()


func _on_blow(hit: HitInfo) -> bool:
	if not is_charged() or _rest > 0.0 or hit.amount <= 0.0 or not _alive():
		return true
	var hooked: Actor = _hooked
	_let_go()
	_rest = tune(&"harpoon_shield/every")
	Events.sfx.emit(SOUND, Vector3.INF)
	if not hooked.has_trait(Traits.BOSS_BODY):
		strike(hooked, hit.amount)
	return false


func _let_go() -> void:
	spend()
	if is_instance_valid(_cable):
		_cable.release()
	_cable = null
