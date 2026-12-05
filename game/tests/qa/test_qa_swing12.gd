## Acceptance, rules 8g.22 (task 12, 9688e25; the author: «замах крипа - видимый
## замах на всё время телеграфа, удар в момент удара по правилам»; the clip
## attack_horizontal, the lead's pick by the game camera): the creep's windup is the
## author's swing played over the whole telegraph (rules 7: 0.4 s, the numbers as
## before), the hands drawn visibly; the clip's blow falls in the lunge, when the
## creep's blow lands by the rules (7: lunge 0.2 s).
##
## The code (game-developer2, 6c4d98f): CreepLook.swing_clip, swing_blow (its blow's
## second on the creep's own skeleton), current_action(); Creep.state. Until the code
## holds `const SWING_LIBRARY := "creep_attacks"`, PENDING.
extends "res://tests/qa/qa_base.gd"

const MARKER := "const SWING_LIBRARY := \"creep_attacks\""
const HERO := Vector3(-3.0, 0.0, 0.75)


func _look_of(enemy: Node) -> CreepLook:
	for node in enemy.find_children("*", "", true, false):
		if node is CreepLook:
			return node
	return null


## The hands of its skeleton (bones named ...Hand, not the fingers').
static func _hands(skeleton: Skeleton3D) -> Array[int]:
	var out: Array[int] = []
	for bone in skeleton.get_bone_count():
		if skeleton.get_bone_name(bone).to_lower().ends_with("hand"):
			out.append(bone)
	return out


## A hand's place from the creep's body (its own frame: flat, the creep's turn off).
static func _hand_from_body(skeleton: Skeleton3D, bone: int, body: Node3D) -> Vector3:
	var at := skeleton.global_transform * skeleton.get_bone_global_pose(bone).origin
	return body.global_transform.affine_inverse() * at


## One attack of a creep on the hero standing still, tick by tick: the state, the
## clip, its second, the hands from the body, the hero's health.
func test_the_windup_is_the_swing_over_the_telegraph_its_blow_in_the_lunge() -> bool:
	if not awaits_text(MARKER, "rules 8g.22: the creep's windup"):
		return true
	await start_main(12820, {&"player/max_hp": 100000.0, &"wave/spawn_telegraph": 0.0})
	no_hit_stop()
	await stage()
	place_player(HERO)
	var creep := spawn(&"creep", HERO + Vector3(2.2, 0.0, 0.0), true) as Creep
	# The creep's knobs are known once a creep is in.
	check_near(Tuning.default_of(&"creep/windup"), 0.4, "§7 the creep's telegraph as before: 0.4 s")
	check_near(Tuning.default_of(&"creep/lunge_duration"), 0.2, "§7 the creep's lunge as before: 0.2 s")
	var look := _look_of(creep)
	check(look != null and look.has_model(), "control: the creep's model")
	if look == null or not look.has_model():
		await finish()
		return true
	check(look.swing_clip.begins_with("creep_attacks/") and look.swing_blow > 0.0, "§8g.22 the creep has the author's swing and its blow: %s at %.3f s" % [look.swing_clip, look.swing_blow])
	var skeleton := look.skeleton
	var hands := _hands(skeleton) if skeleton != null else ([] as Array[int])
	check(not hands.is_empty(), "control: the creep's hands")
	var until := clock.now + 6.0
	while clock.now < until and creep.state != Creep.State.WINDUP:
		place_player(HERO)
		await physics_frames(1)
	check(creep.state == Creep.State.WINDUP, "control: the creep winds up at the hero 2.2 m off")
	# [state, clip, second, hands, hp] each tick from the windup's start to the recovery.
	var rows: Array = []
	var anim := look.animation_player
	var hp := player.health.hp
	var since_recovery := 0
	while clock.now < until + 2.0 and since_recovery < 3:
		var places: Array[Vector3] = []
		for bone in hands:
			places.append(_hand_from_body(skeleton, bone, creep))
		rows.append([creep.state, look.current_action(), anim.current_animation_position, places, player.health.hp])
		if creep.state == Creep.State.RECOVERY:
			since_recovery += 1
		await physics_frames(1)
	var windup := rows.filter(func(r: Array) -> bool: return r[0] == Creep.State.WINDUP)
	var lunge := rows.filter(func(r: Array) -> bool: return r[0] == Creep.State.LUNGE)
	check_near(windup.size() * TICK, 0.4, "§7 the telegraph lasts 0.4 s", 1.5 * TICK)
	check(windup.all(func(r: Array) -> bool: return r[1] == look.swing_clip), "§8g.22 the swing plays all the telegraph: %s" % [windup.map(func(r: Array) -> String: return String(r[1]))])
	if windup.size() >= 12:
		var seconds: Array = windup.map(func(r: Array) -> float: return float(r[2]))
		var rising := true
		for i in range(1, seconds.size()):
			rising = rising and float(seconds[i]) >= float(seconds[i - 1]) - 0.0001
		check(rising, "§8g.22 the windup runs one way, never back: %s" % [seconds])
		# Over the whole telegraph, not drawn and held: still going in its last 0.1 s.
		var tail := float(seconds[-1]) - float(seconds[-7])
		check(tail > 0.02, "§8g.22 the windup still moves in the telegraph's last 0.1 s: %.3f s of the clip" % tail)
		check(float(seconds[-1]) < look.swing_blow, "§8g.22 the telegraph ends before the clip's blow: %.3f of %.3f s" % [seconds[-1], look.swing_blow])
		# Seen: a hand drawn at least 0.15 m from where it was at the telegraph's start.
		var drawn := 0.0
		for k in hands.size():
			for r: Array in windup:
				drawn = maxf(drawn, ((r[3] as Array)[k] as Vector3).distance_to(((windup[0][3] as Array)[k]) as Vector3))
		check(drawn >= 0.15, "§8g.22 the windup seen: a hand drawn %.2f m over the telegraph" % drawn)
	# The clip's blow in the lunge; the hero's hit in the lunge too, the clip then
	# between the windup's end and the blow's follow-through.
	var crossed := -1
	for i in range(1, rows.size()):
		if float(rows[i - 1][2]) < look.swing_blow and float(rows[i][2]) >= look.swing_blow and String(rows[i][1]) == look.swing_clip:
			crossed = i
			break
	check(crossed >= 0, "§8g.22 the clip reaches its blow")
	if crossed >= 0:
		check_eq(rows[crossed][0], Creep.State.LUNGE, "§8g.22 the clip's blow falls in the lunge (state %d)" % rows[crossed][0])
	var struck := -1
	for i in range(1, rows.size()):
		if float(rows[i][4]) < float(rows[i - 1][4]):
			struck = i
			break
	check(struck >= 0, "control: the creep's blow landed on the hero")
	if struck >= 0:
		# The hit is applied in the tick before the row that shows it.
		var at: Array = rows[struck - 1]
		check_eq(at[0], Creep.State.LUNGE, "§7 the creep's blow lands in its lunge")
		check(String(at[1]) == look.swing_clip and float(at[2]) >= look.swing_blow * 0.85 - 0.02 and float(at[2]) <= look.swing_blow + 0.15 + 0.02, "§8g.22 at the blow on the hero the swing is at its blow: %.3f s (blow %.3f)" % [float(at[2]), look.swing_blow])
	check(lunge.size() >= 10, "control: the lunge seen (%d ticks)" % lunge.size())
	await finish()
	return true
