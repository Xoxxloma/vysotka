## «Импульс Гарина» (rules §3а, §8яд.5в): everyone within `module/wave/radius` of the hero is struck and thrown away at
## `module/wave/knockback` m/s; a body of Traits.WAVE_HEAVY_PUSH (the brute and its kin) at
## `module/wave/brute_knockback` whatever its weight. Its numbers: ModuleDb.PRESET_TUNING (a copy's casts read them
## too). Its look: no hero's teal - a white ring of its reach, the fist's white flash, the air bent, the floor's dust,
## chips, cracks. Its own passives turn it by the word &"pull" (§8яяг): everyone drawn to this many metres of the
## hero instead, no wall's blow in it; one no pull moves (Traits.NO_PULL) stays.
extends ModuleEffect

const PULL := &"pull"


func cast(shot: Shot) -> void:
	var centre := shot.from()
	var radius := _tune(shot, &"module/wave/radius")
	var stop := shot.shaped(PULL)
	for enemy in shot.targets():
		var offset := Shot.flat(enemy.global_position) - centre
		if offset.length() > radius:
			continue
		var away := shot.aim() if offset.length() < Shot.POINT_BLANK else offset.normalized()
		var knockback := _tune(shot, &"module/wave/knockback")
		var foe := enemy as Enemy
		if stop > 0.0:
			if shot.strike(enemy, _tune(shot, &"module/wave/damage"), -away, 0.0) and foe != null:
				_draw_in(foe, -away, offset.length() - stop)
			continue
		if foe != null and foe.has_trait(Traits.WAVE_HEAVY_PUSH):
			var scale := foe.push_scale()
			knockback = _tune(shot, &"module/wave/brute_knockback") / maxf(scale, 0.01)
		shot.strike(enemy, _tune(shot, &"module/wave/damage"), away, knockback)
	shot.traces.ring(centre, radius, ChamberFx.FLASH_WHITE, Shot.TRACES.TRACE_SEC, 0.2)
	ChamberFx.impulse(shot.stage, centre, radius)
	shot.finish(centre)


## `foe` sent `distance` m along `way`, to come to rest there: the speed its push fades from (enemy/knockback_friction).
static func _draw_in(foe: Enemy, way: Vector3, distance: float) -> void:
	if distance > 0.0 and not foe.has_trait(Traits.NO_PULL):
		foe.pull(way * sqrt(2.0 * foe.tune(&"enemy/knockback_friction") * distance))


func _tune(shot: Shot, key: StringName) -> float:
	return shot.tune(key, ModuleDb.PRESET_TUNING[key])
