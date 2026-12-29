## «Гарпун»'s cable stays on the hooked ones (rules §8яяг): the player's next own dash after the hook yanks those of them
## alive and nearer than `harpoon_leash/near` m after him, `harpoon_leash/damage` each; what no pull moves is struck where it
## stands. A dash made while the cable still pulls yanks as they come. One charge: a dash with none of them near leaves it.
## One F pulls again («Подсечка») in that dash is not yanked by it. White sparks at his feet while it waits.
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

## Whom the player's last shot hooked, and its repeat («Дублёр»): a body's instance id -> the shot, its blow is by it.
var _hooked: Dictionary[int, Shot] = {}
## The shots whose cables pull yet; his own dash made meanwhile, it yanks as they come.
var _pulling: Array[Shot] = []
var _asked: bool = false
## His own dash is under way.
var _dashing: bool = false
## Whom the yank to come takes, by which shot, and the cables to them.
var _yanked: Dictionary[int, Shot] = {}
var _cables: Array[CABLE] = []
var _look: LOOK


func _init() -> void:
	tuning = TUNING


func listen() -> void:
	# The player's own dash alone: the word DASH would promise a pair with the chamber's flight.
	follow(port.facts.dashed, _on_dash)
	follow(port.facts.dash_over, _on_dash_over)
	_look = LOOK.under(port.hero)


func stop() -> void:
	_let_go()
	if is_instance_valid(_look):
		_look.queue_free()


func room_started() -> void:
	_forget()
	_dashing = false
	_look.charged(false)
	_let_go()


func shot_told(shot: Shot, word: StringName, _at: Vector3, enemy: Actor) -> void:
	if word == HARPOON.TUGGED:
		_give_up(enemy)
	if word != HARPOON.HOOKED or enemy.health.is_dead():
		return
	if not _hooked.values().has(shot):
		if not shot.repeated:
			_forget()
		_pulling.append(shot)
	_hooked[enemy.get_instance_id()] = shot


func shot_ended(shot: Shot, _at: Vector3) -> void:
	if not _pulling.has(shot):
		return
	_pulling.erase(shot)
	charge()
	_look.charged(true)
	if _asked:
		_asked = false
		_take()
		if not _dashing:
			_yank()


func _on_dash(flight: bool) -> void:
	if flight:
		return
	_dashing = true
	if not _pulling.is_empty():
		_asked = true
	elif is_charged():
		_take()


func _on_dash_over(_flight: bool) -> void:
	_dashing = false
	_yank()


func _forget() -> void:
	_hooked.clear()
	_pulling.clear()
	_asked = false


## The charge spent on the hooked ones near him, a cable to each; with none of them near it is left.
func _take() -> void:
	var from := Shot.flat(port.hero.global_position)
	var near: Array[Actor] = []
	for enemy in port.targets():
		var by: Shot = _hooked.get(enemy.get_instance_id())
		if by != null and Shot.flat(enemy.global_position).distance_to(from) <= by.lengthened(tune(&"harpoon_leash/near")):
			near.append(enemy)
	if near.is_empty():
		return
	spend()
	_look.charged(false)
	for enemy in near:
		_yanked[enemy.get_instance_id()] = _hooked[enemy.get_instance_id()]
		var cable := CABLE.fire(port.hero, enemy.global_position, port.room())
		cable.attach(enemy)
		_cables.append(cable)
	Events.sfx.emit(HARPOON.PULL_SOUND, Vector3.INF)


## His own dash took `enemy` and another pull has him now; the charge is back when he was the only one.
func _give_up(enemy: Actor) -> void:
	if _yanked.erase(enemy.get_instance_id()) and _yanked.is_empty():
		_let_go()
		charge()
		_look.charged(true)


func _yank() -> void:
	for enemy in port.targets():
		var by: Shot = _yanked.get(enemy.get_instance_id())
		if by == null:
			continue
		var way := Shot.flat(port.hero.global_position - enemy.global_position).normalized()
		var push := 0.0 if enemy.has_trait(Traits.NO_PULL) else tune(&"harpoon_leash/speed")
		strike(enemy, tune(&"harpoon_leash/damage"), way, push, by)
	_let_go()


func _let_go() -> void:
	_yanked.clear()
	for cable in _cables:
		if is_instance_valid(cable):
			cable.release()
	_cables.clear()
