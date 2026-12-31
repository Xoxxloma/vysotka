## «Помеха» (rules §3а, §8яб.8): everyone in the cone along the aim is stunned and their attack begun is dropped (the
## brute's windup, charge and grab too), with a little damage. Its numbers: ModuleDb.PRESET_TUNING (a copy's casts read
## them too). Its aim: the cone.
extends ModuleEffect


func cast(shot: Shot) -> void:
	var centre := shot.from()
	var aim := shot.aim()
	var reach := _tune(shot, &"module/stun/range")
	var half := deg_to_rad(_tune(shot, &"module/stun/cone_deg")) * 0.5
	for enemy in shot.targets():
		var offset := Shot.flat(enemy.global_position) - centre
		var distance := offset.length()
		if distance > reach:
			continue
		var towards := aim
		if distance >= Shot.POINT_BLANK:
			towards = offset / distance
			if aim.angle_to(towards) > half:
				continue
		shot.strike(enemy, _tune(shot, &"module/stun/damage"), towards, 0.0)
		shot.stun(enemy, _tune(shot, &"module/stun/seconds"))
	# Rules §8яб.8 with §8яд.5в: broken white arcs of interference running out along the cone, static over it (no teal).
	ChamberFx.radio_arcs(shot.stage, centre, aim, reach, half)


func aim_form(shot: Shot) -> Form:
	return Form.cone(shot.aim(), _tune(shot, &"module/stun/range"), deg_to_rad(_tune(shot, &"module/stun/cone_deg")) * 0.5)


func _tune(shot: Shot, key: StringName) -> float:
	return shot.tune(key, ModuleDb.PRESET_TUNING[key])
