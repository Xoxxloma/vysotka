## «Импульс Гарина» (rules §3а, §8яд.5в): everyone within `module/wave/radius` of the hero is struck and thrown away at
## `module/wave/knockback` m/s; a body of Traits.WAVE_HEAVY_PUSH (the brute and its kin) at
## `module/wave/brute_knockback` whatever its weight; whom it struck is stunned for `module/wave/stun` s (not by one a
## passive lets off, Shot.off_hand). Its numbers: ModuleDb.PRESET_TUNING (a copy's casts read them
## too). Its look: no hero's teal - a white ring of its reach, the fist's white flash, the air bent, the floor's dust,
## chips, cracks. Its own passives turn its shape (§8яяг): stronger by the hero, drawing in instead of throwing.
extends ModuleEffect

const DUST := preload("res://drum/fx/wave_dust_look.gd")

## The words its passives turn its shape by (Shot.shape): its throw PUSH_MORE (a share) stronger; its reach WIDER (a
## share) longer with all that grows it; those within CORE m of
## its middle as it strikes take CORE_MORE (a share) more of its damage; everyone drawn for PULL_SEC s to PULL m of its
## middle and struck there with no push - one the pulls move at half (Traits.HALF_PULL) half of the way, a boss's body
## and one no pull moves (Traits.NO_PULL) where it stands.
const PUSH_MORE := &"push_more"
const WIDER := &"wider"
const CORE := &"core"
const CORE_MORE := &"core_more"
const PULL := &"pull"
const PULL_SEC := &"pull_sec"
## Its word for them (Shot.say): `enemy` took the blow of the CORE.
const CORED := &"cored"
const HALF_WAY := 0.5
## The sound of its smaller waves - an echo's, its passives', the blow of one drawn in: the shot's, lower and duller.
const SECOND_SOUND := &"wave_echo"


## A wave drawing in: whom it took (instance ids: one may fall on its way), each with the speed it comes at (m/s, flat).
class Draw:
	extends RefCounted

	var shot: Shot
	var centre: Vector3
	var left: float
	var ways: Dictionary[int, Vector3] = {}


var _draws: Array[Draw] = []


## Its look compiled before the first shot.
func watch(shot: Shot) -> void:
	DUST.warm(shot.stage)


func cast(shot: Shot) -> void:
	var centre := shot.from()
	var radius := reach(shot)
	var struck := reached(shot, centre, radius)
	if shot.shaped(PULL) > 0.0:
		_draw_in(shot, centre, struck)
		var rim := shot.traces.ring(centre, radius, ChamberFx.FLASH_WHITE, shot.shaped(PULL_SEC) * Shot.TRACES.GROW_PACE, 1.0)
		rim.grow_to = minf(shot.shaped(PULL) / radius, 1.0)
		ChamberFx.funnel(shot.stage, centre, radius, shot.shaped(PULL_SEC))
		DUST.roll(shot.stage, centre, shot.shaped(PULL), radius, shot.shaped(PULL_SEC))
		return
	for enemy in struck:
		_strike(shot, centre, enemy, _push_of(shot, enemy))
	shot.traces.ring(centre, radius, ChamberFx.FLASH_WHITE, Shot.TRACES.TRACE_SEC, 0.2)
	ChamberFx.impulse(shot.stage, centre, radius)
	shot.finish(centre)


## How far `shot`'s wave goes from its middle, m.
static func reach(shot: Shot) -> float:
	return shot.tune(&"module/wave/radius", ModuleDb.PRESET_TUNING[&"module/wave/radius"], shot.shaped(WIDER))


## The enemies `shot` may strike now within `radius` of `centre`.
static func reached(shot: Shot, centre: Vector3, radius: float) -> Array[Actor]:
	return shot.targets().filter(func(enemy: Actor) -> bool: return Shot.flat(enemy.global_position).distance_to(centre) <= radius)


func advance(delta: float) -> void:
	for i in range(_draws.size() - 1, -1, -1):
		var draw := _draws[i]
		if not draw.shot.is_live():
			_draws.remove_at(i)
			continue
		draw.left -= delta
		for enemy in _drawn(draw):
			if enemy is Enemy:
				(enemy as Enemy).pull(draw.ways[enemy.get_instance_id()] if draw.left > 0.0 else Vector3.ZERO)
		if draw.left <= 0.0:
			_draws.remove_at(i)
			_come_in(draw)


## A wave still drawing in goes with its room, its shot over.
func new_room() -> void:
	_draws.clear()


func stop() -> void:
	_draws.clear()


func _draw_in(shot: Shot, centre: Vector3, struck: Array[Actor]) -> void:
	var draw := Draw.new()
	draw.shot = shot
	draw.centre = centre
	draw.left = maxf(shot.shaped(PULL_SEC), 0.01)
	for enemy in struck:
		var offset := Shot.flat(enemy.global_position) - centre
		var way := maxf(offset.length() - shot.shaped(PULL), 0.0)
		if enemy.has_trait(Traits.BOSS_BODY) or enemy.has_trait(Traits.NO_PULL):
			way = 0.0
		elif enemy.has_trait(Traits.HALF_PULL):
			way *= HALF_WAY
		draw.ways[enemy.get_instance_id()] = -offset.normalized() * way / draw.left
	_draws.append(draw)


## They are in: the blow of the wave on each still alive, wherever it came to stand.
func _come_in(draw: Draw) -> void:
	for enemy in _drawn(draw):
		_strike(draw.shot, draw.centre, enemy, 0.0)
	ChamberFx.impulse(draw.shot.stage, draw.centre, draw.shot.shaped(PULL))
	Events.sfx.emit(SECOND_SOUND, Vector3.INF)
	draw.shot.finish(draw.centre)


## Whom `draw` took and may still strike.
func _drawn(draw: Draw) -> Array[Actor]:
	return draw.shot.targets().filter(func(enemy: Actor) -> bool: return draw.ways.has(enemy.get_instance_id()))


func _strike(shot: Shot, centre: Vector3, enemy: Actor, push: float) -> void:
	var offset := Shot.flat(enemy.global_position) - centre
	var away := shot.aim() if offset.length() < Shot.POINT_BLANK else offset.normalized()
	var cored := offset.length() <= shot.lengthened(shot.shaped(CORE))
	if cored:
		shot.might.raise(shot.shaped(CORE_MORE), enemy)
	shot.might.raise(firm_more(enemy), enemy)
	if not shot.strike(enemy, _tune(shot, &"module/wave/damage"), away, push):
		return
	if shot.off_hand.is_empty():
		shot.stun(enemy, _tune(shot, &"module/wave/stun"))
	if cored:
		shot.say(CORED, Shot.flat(enemy.global_position), enemy)


## The share more a wave strikes `enemy` by for standing where it stood (rules §8яяг: `module/wave/firm`): a boss's body,
## the brute and its kin.
static func firm_more(enemy: Actor) -> float:
	if not enemy.has_trait(Traits.BOSS_BODY) and not enemy.has_trait(Traits.WAVE_HEAVY_PUSH):
		return 0.0
	return Tuning.f(&"module/wave/firm", ModuleDb.PRESET_TUNING[&"module/wave/firm"]) - 1.0


static func _push_of(shot: Shot, enemy: Actor) -> float:
	var more := 1.0 + shot.shaped(PUSH_MORE)
	var foe := enemy as Enemy
	if foe != null and foe.has_trait(Traits.WAVE_HEAVY_PUSH):
		return _tune(shot, &"module/wave/brute_knockback") * more / maxf(foe.push_scale(), 0.01)
	return _tune(shot, &"module/wave/knockback") * more


static func _tune(shot: Shot, key: StringName) -> float:
	return shot.tune(key, ModuleDb.PRESET_TUNING[key])
