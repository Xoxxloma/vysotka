## «Разрядник» (rules §3а, §8яб.8): a bolt to the nearest enemy within `module/chain/first_range` that jumps on to the
## nearest one not hit yet within `module/chain/jump_range`, `module/chain/targets` at most, each struck and stunned;
## the grounded ones (§8ц.3) it never jumps to. Overclocked (§8яу.3): more targets. Its numbers:
## ModuleDb.PRESET_TUNING (a copy's casts read them too). Nobody in reach: a white ring round the hero.
extends ModuleEffect

const OVERCLOCK := preload("res://drum/overclock.gd")


func cast(shot: Shot) -> void:
	var count := roundi(_tune(shot, &"module/chain/targets"))
	var targets := OVERCLOCK.targets(count, shot.id) if shot.overclocked else count
	var damage := _tune(shot, &"module/chain/damage")
	var reach := _tune(shot, &"module/chain/first_range")
	var jump_range := _tune(shot, &"module/chain/jump_range")
	var stun := _tune(shot, &"module/chain/stun")
	var from := shot.from()
	var left := maxi(targets, 0)
	# Rules §8ц.3: grounded ones - the discharge never jumps to them.
	var candidates := shot.targets().filter(func(enemy: Actor) -> bool: return not HouseGuard.against(enemy, shot.id))
	while left > 0:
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
		var to := Shot.flat(next.global_position)
		var along := (to - from).normalized() if best >= Shot.POINT_BLANK else shot.aim()
		# Rules §8яб.8 with §8яд.5в: white branching lightning, sparks where it strikes.
		ChamberFx.discharge(shot.stage, from, to, Shot.TRACES.CHAIN_TRACE_SEC + 0.1, Shot.TRACES.BOLT_HEIGHT)
		shot.strike(next, damage, along, 0.0)
		shot.stun(next, stun)
		from = to
		reach = jump_range
		left -= 1
	if left == maxi(targets, 0):
		# Nobody in reach: the discharge is still seen.
		shot.traces.ring(shot.from(), Shot.TRACES.SELF_RING_RADIUS, ChamberFx.FLASH_WHITE, Shot.TRACES.TRACE_SEC, 0.2)
	shot.finish(from)


func _tune(shot: Shot, key: StringName) -> float:
	return shot.tune(key, ModuleDb.PRESET_TUNING[key])
