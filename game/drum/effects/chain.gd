## «Разрядник» (rules §3а, §8яб.8): a bolt to the nearest enemy within `module/chain/first_range` that jumps on to the
## nearest one not hit yet within `module/chain/jump_range`, `module/chain/targets` at most, each struck and stunned,
## none farther from the hero than `module/chain/limit`; the grounded ones (§8ц.3) it never jumps to. Overclocked
## (§8яу.3): more targets. Its numbers:
## ModuleDb.PRESET_TUNING (a copy's casts read them too). Nobody in reach: a white ring round the hero.
## Its own passives turn it by the words (§8яяг) MORE - this many targets more; FORCE - the shot's damage up by this
## share for each jump it has nobody for, FORCE_MOST at most; BACK - RETURN_SEC after it the bolt comes back to the first
## it struck that still stands, a blow of this share. It says LAST of the last one it struck.
extends ModuleEffect

const OVERCLOCK := preload("res://drum/overclock.gd")
const LEVELS := preload("res://drum/module_levels.gd")
const MORE := &"more"
const FORCE := &"force"
const FORCE_MOST := &"force_most"
const BACK := &"back"
const LAST := &"last"
## The bolt comes back this long after its last jump: seen and heard as a second blow.
const RETURN_SEC := 0.18
const RETURN_SOUND := &"shock_hit"
## A bolt of a shot this much stronger is this much thicker for each whole of it.
const THICK_PER_FORCE := 2.0

## The bolts on their way back.
var _returns: Array[Return] = []


## A bolt coming back: whom the shot struck in their order (instance ids: they may be gone by then), where it ended.
class Return:
	extends RefCounted
	var shot: Shot
	var struck: Array[int] = []
	var from: Vector3 = Vector3.ZERO
	var thick: float = 1.0
	var left: float = RETURN_SEC


func cast(shot: Shot) -> void:
	var count := roundi(_tune(shot, &"module/chain/targets") + shot.shaped(MORE))
	var targets := maxi(OVERCLOCK.targets(count, shot.id) if shot.overclocked else count, 0)
	var way := _way(shot, targets)
	var from := shot.from()
	if way.is_empty():
		# Nobody in reach: the discharge is still seen.
		shot.traces.ring(from, Shot.TRACES.SELF_RING_RADIUS, ChamberFx.FLASH_WHITE, Shot.TRACES.TRACE_SEC, 0.2)
		shot.finish(from)
		return
	var force := minf((targets - way.size()) * shot.shaped(FORCE), shot.shaped(FORCE_MOST))
	if force > 0.0:
		shot.scale = maxf(LEVELS.capped(shot.scale * (1.0 + force), shot.id), shot.scale)
	var thick := 1.0 + force * THICK_PER_FORCE
	for next in way:
		var to := Shot.flat(next.global_position)
		_strike(shot, next, from, to, 1.0, thick)
		from = to
	var last: Actor = way.back()
	shot.say(LAST, from, last)
	if shot.shaped(BACK) <= 0.0:
		shot.finish(from)
		return
	var back := Return.new()
	back.shot = shot
	back.from = from
	back.thick = thick
	for each in way:
		back.struck.append(each.get_instance_id())
	_returns.append(back)


## True for `enemy` near enough to the hero for the shot's current: its jumps, its way back, the flood's water.
static func in_limit(shot: Shot, enemy: Actor) -> bool:
	var most := shot.tune(&"module/chain/limit", ModuleDb.PRESET_TUNING[&"module/chain/limit"])
	return (Shot.flat(enemy.global_position) - shot.from()).length() <= most


func advance(delta: float) -> void:
	for index in range(_returns.size() - 1, -1, -1):
		var back := _returns[index]
		back.left -= delta
		if back.left <= 0.0:
			_returns.remove_at(index)
			_come_back(back)


func stop() -> void:
	_returns.clear()


func new_room() -> void:
	_returns.clear()


## Whom the bolt takes, in its order: the nearest in the first reach, then from each the nearest left in a jump's.
func _way(shot: Shot, most: int) -> Array[Actor]:
	var out: Array[Actor] = []
	var from := shot.from()
	var reach := _tune(shot, &"module/chain/first_range")
	# Rules §8ц.3: grounded ones - the discharge never jumps to them.
	var candidates := shot.targets().filter(func(enemy: Actor) -> bool:
		return in_limit(shot, enemy) and not HouseGuard.against(enemy, shot.id))
	while out.size() < most:
		var next: Actor = null
		var best := INF
		for enemy: Actor in candidates:
			var distance := (Shot.flat(enemy.global_position) - from).length()
			if distance <= reach and distance < best:
				best = distance
				next = enemy
		if next == null:
			break
		candidates.erase(next)
		out.append(next)
		from = Shot.flat(next.global_position)
		reach = _tune(shot, &"module/chain/jump_range")
	return out


## One jump: the bolt from `from` to `to`, `enemy` there struck with `share` of the shot's damage and stunned.
func _strike(shot: Shot, enemy: Actor, from: Vector3, to: Vector3, share: float, thick: float) -> void:
	var along := (to - from).normalized() if from.distance_to(to) >= Shot.POINT_BLANK else shot.aim()
	# Rules §8яб.8 with §8яд.5в: white branching lightning, sparks where it strikes.
	ChamberFx.discharge(shot.stage, from, to, Shot.TRACES.CHAIN_TRACE_SEC + 0.1, Shot.TRACES.BOLT_HEIGHT, thick)
	shot.strike(enemy, _tune(shot, &"module/chain/damage") * share, along, 0.0)
	shot.stun(enemy, _tune(shot, &"module/chain/stun"))


## The bolt back from where it ended to the first of those it struck that still stands in its limit; to the last one
## itself - out of the hero's hand anew.
func _come_back(back: Return) -> void:
	var shot := back.shot
	if not shot.is_live():
		return
	var alive := shot.targets()
	for body in back.struck:
		var first := instance_from_id(body) as Actor
		if first == null or not alive.has(first) or not in_limit(shot, first):
			continue
		var to := Shot.flat(first.global_position)
		var from := back.from if body != back.struck.back() else shot.from()
		_strike(shot, first, from, to, shot.shaped(BACK), back.thick)
		Events.sfx.emit(RETURN_SOUND, first.global_position)
		shot.finish(to)
		return
	shot.finish(back.from)


func _tune(shot: Shot, key: StringName) -> float:
	return shot.tune(key, ModuleDb.PRESET_TUNING[key])
