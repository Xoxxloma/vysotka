## «Гарпун»'s cable stays on the hooked ones (rules §8яяг): the player's next own dash after the hook yanks those of them
## alive and nearer than `harpoon_leash/near` m after him, `harpoon_leash/damage` each; what no pull moves is struck where it
## stands. One charge: a dash with none of them near leaves it. White sparks at his feet while it waits.
extends PassiveEffect

const HARPOON := preload("res://drum/effects/harpoon.gd")
const CABLE := preload("res://drum/harpoon_look.gd")
const LOOK := preload("res://drum/passives/feet_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"harpoon_leash/damage": 18.0,
	&"harpoon_leash/damage_l2": 25.0,
	&"harpoon_leash/damage_l3": 32.0,
	&"harpoon_leash/near": 8.0,
	&"harpoon_leash/speed": 18.0,
}

## The last shot and whom it hooked (instance ids).
var _shot: Shot
var _hooked: Array[int] = []
## Whom the dash under way yanks, and the cables to them.
var _yanked: Array[int] = []
var _cables: Array[CABLE] = []
var _look: LOOK


func _init() -> void:
	tuning = TUNING


func listen() -> void:
	hear(BuildWords.DASH, _on_dash)
	follow(port.facts.dash_over, _on_dash_over)
	_look = LOOK.under(port.hero)


func stop() -> void:
	_let_go()
	if is_instance_valid(_look):
		_look.queue_free()


func room_started() -> void:
	_hooked.clear()
	_look.charged(false)
	_let_go()


func shot_told(shot: Shot, word: StringName, _at: Vector3, enemy: Actor) -> void:
	if word != HARPOON.HOOKED or enemy.health.is_dead():
		return
	if shot != _shot:
		_shot = shot
		_hooked.clear()
	_hooked.append(enemy.get_instance_id())


func shot_ended(shot: Shot, _at: Vector3) -> void:
	if shot == _shot and not _hooked.is_empty():
		charge()
		_look.charged(true)


func _on_dash(flight: bool) -> void:
	if flight or not is_charged():
		return
	var from := Shot.flat(port.hero.global_position)
	var near: Array[Actor] = []
	for enemy in port.targets():
		if _hooked.has(enemy.get_instance_id()) and Shot.flat(enemy.global_position).distance_to(from) <= tune(&"harpoon_leash/near"):
			near.append(enemy)
	if near.is_empty():
		return
	spend()
	_look.charged(false)
	for enemy in near:
		_yanked.append(enemy.get_instance_id())
		var cable := CABLE.fire(port.hero, enemy.global_position, port.room())
		cable.attach(enemy)
		_cables.append(cable)
	Events.sfx.emit(HARPOON.PULL_SOUND, Vector3.INF)


func _on_dash_over(_flight: bool) -> void:
	for enemy in port.targets():
		if not _yanked.has(enemy.get_instance_id()):
			continue
		var way := Shot.flat(port.hero.global_position - enemy.global_position).normalized()
		var push := 0.0 if enemy.has_trait(Traits.NO_PULL) else tune(&"harpoon_leash/speed")
		strike(enemy, tune(&"harpoon_leash/damage"), way, push, _shot)
	_let_go()


func _let_go() -> void:
	_yanked.clear()
	for cable in _cables:
		if is_instance_valid(cable):
			cable.release()
	_cables.clear()
