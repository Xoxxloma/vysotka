## «Гарпун»'s winch goes on by hand (rules §8яяг): after a shot each of the next `harpoon_winch/swings` swings of the fists
## that hit draws those within `harpoon_winch/radius` m to the hero, `harpoon_winch/pull` m at most and to
## `harpoon_winch/stop` m of him, in `harpoon_winch/sec` s: no blow, no stun. The swing's own push gives way to it, the
## strong strike's does not. A turn of the cable on each fist for every swing left.
extends "res://drum/passives/swing_charge.gd"

const HARPOON := preload("res://drum/effects/harpoon.gd")
const DRAW_IN := preload("res://drum/draw_in.gd")
const TUNING: Dictionary[StringName, float] = {
	&"harpoon_winch/swings": 3.0,
	&"harpoon_winch/radius": 5.0,
	&"harpoon_winch/radius_l2": 6.0,
	&"harpoon_winch/radius_l3": 7.0,
	&"harpoon_winch/pull": 1.5,
	&"harpoon_winch/stop": 1.2,
	&"harpoon_winch/sec": 0.2,
}

## The shots whose hooks have laid their charge already, not over yet.
var _laid: Array[Shot] = []
var _draw: DRAW_IN
## Who flew from the strong strike as the swing under way began: its blow on them makes the push its own.
var _flying: Array[Actor] = []


func _init() -> void:
	tuning = TUNING


func listen() -> void:
	super()
	if port.fists != null:
		follow(port.fists.swing_started, _on_swing_started)


func room_started() -> void:
	super()
	_laid.clear()
	_flying.clear()
	_draw = null


## At the bite, not at the pull's end: a swing on the way is one of them.
func shot_told(shot: Shot, word: StringName, _at: Vector3, _enemy: Actor) -> void:
	if word == HARPOON.HOOKED and not _laid.has(shot):
		_laid.append(shot)
		lay(roundi(tune(&"harpoon_winch/swings")))


## A shot that hooked nobody charges as well.
func shot_ended(shot: Shot, _at: Vector3) -> void:
	if not _laid.has(shot):
		lay(roundi(tune(&"harpoon_winch/swings")))
	_laid.erase(shot)


func advance(delta: float) -> void:
	if _draw == null:
		return
	var there := port.targets()
	for enemy in there:
		if _is_sent_off(enemy):
			_draw.release(enemy)
	_draw.step(delta, there)
	if _draw.is_over():
		_draw = null


func _on_the_fists() -> FISTS_LOOK:
	return FISTS_LOOK.coils(port.hero, port.stage)


func _on_swing_started() -> void:
	_flying = port.targets().filter(_is_sent_off)


func _swung() -> void:
	var shot := port.shot_of(chamber)
	var centre := Shot.flat(port.hero.global_position)
	var radius := shot.lengthened(tune(&"harpoon_winch/radius"))
	var short := tune(&"harpoon_winch/stop")
	var sec := tune(&"harpoon_winch/sec")
	var near := port.targets().filter(func(enemy: Actor) -> bool:
		return Shot.flat(enemy.global_position).distance_to(centre) <= radius and not _is_sent_off(enemy) and not _flying.has(enemy))
	_draw = DRAW_IN.new(near, centre, short, sec, tune(&"harpoon_winch/pull"))
	_draw.strikes_none = true
	# At once: not a step of the swing's push.
	_draw.step(0.0, near)
	var rim := shot.traces.ring(centre, radius, ChamberFx.FLASH_WHITE, sec * Shot.TRACES.GROW_PACE, 1.0)
	rim.grow_to = minf(short / radius, 1.0)
	Events.sfx.emit(HARPOON.TUG_SOUND, Vector3.INF)


## Flying from the strong strike: his push is not taken back.
static func _is_sent_off(enemy: Actor) -> bool:
	return enemy is Enemy and (enemy as Enemy).is_knocked()
