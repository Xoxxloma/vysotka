## Acceptance, rules 8g.22 (task 12, 9688e25; the author: «захват громилы - «Grab And
## Slam» вместо подъёма тела кодом, подогнан под время захвата §7»): the brute's grab
## is the author's clip - the hero carried up and slammed by its hands - in the times of
## rules 7 (D-041), which do not change: the windup 0.7 s (`brute/grab_windup`), held
## 0.5 s (`brute/grab_hold`) and thrown down for 0.25 of his greatest health
## (`brute/grab_damage_frac`), within 1.6 m (`brute/grab_range`).
## Seen: the windup and the hold are the clip; the hero's height goes with its hands;
## he is lifted; the slam hurts him when the clip slams; he is never inside the brute;
## let go where he was held (no jump), on the floor; the bodies collide again after.
## Rules 7.7 (bb89f56): the slam on the floor in front of the brute, one (the clip's
## squat in the middle cut out: he does not touch the floor before it); in the windup
## the piston arm (the right) is down, not to be taken for the piston's blow.
##
## The code (game-developer2, not yet in): brute_mixamo/grab_slam and
## brute_mixamo/grab_slam_windup, BruteLook grab_slam (the clip's slam second),
## Brute.State GRAB_WINDUP / GRAB_HOLD. Until the code holds `const HELD_CLEAR :=`,
## PENDING.
extends "res://tests/qa/qa_base.gd"

const MARKER := "const HELD_CLEAR :="
const HERO := Vector3(-3.0, 0.0, 0.75)
## Max health 200: the grab takes 50. The brute's other blows off.
const CALM := {
	&"drum/preset": 1.0, &"brute/slam_close": 0.0, &"psychosis/bonus_max": 0.0, &"brute/hp": 5000.0, &"brute/damage": 0.0, &"brute/piston_damage": 0.0,
	&"brute/charge_length": 0.0, &"brute/piston_range_max": 0.0, &"env/count_max": 0.0, &"player/max_hp": 200.0, &"brute/speed": 0.0,
}


static func _state(name: String) -> int:
	return int(Brute.State.get(name, -1))


func _look_of(enemy: Node) -> CharacterVisual:
	for node in enemy.find_children("*", "", true, false):
		if node is CharacterVisual:
			return node
	return null


## A bone's place in the world by the end of its name (lower case); INF without it.
static func _bone_at(skeleton: Skeleton3D, suffix: String) -> Vector3:
	for bone in skeleton.get_bone_count():
		if skeleton.get_bone_name(bone).to_lower().ends_with(suffix):
			return skeleton.global_transform * skeleton.get_bone_global_pose(bone).origin
	return Vector3.INF


## The mean of its hands (bones named ...Hand) in the world; INF without them.
static func _hands_at(skeleton: Skeleton3D) -> Vector3:
	var sum := Vector3.ZERO
	var count := 0
	for bone in skeleton.get_bone_count():
		if skeleton.get_bone_name(bone).to_lower().ends_with("hand"):
			sum += skeleton.global_transform * skeleton.get_bone_global_pose(bone).origin
			count += 1
	return sum / count if count > 0 else Vector3.INF


func test_the_grab_is_the_clip_in_the_times_of_rules_7() -> bool:
	if not awaits_text(MARKER, "rules 8g.22: the brute's grab and slam"):
		return true
	await start_main(12830, CALM)
	no_hit_stop()
	await stage()
	place_player(HERO)
	aim(Vector3.RIGHT)
	await physics_frames(2)
	var brute := spawn(&"brute", HERO + Vector3(1.3, 0.0, 0.0), true) as Brute
	brute.face(Vector3.LEFT)
	for row: Array in [[&"brute/grab_windup", 0.7], [&"brute/grab_hold", 0.5], [&"brute/grab_damage_frac", 0.25], [&"brute/grab_range", 1.6]]:
		check_near(Tuning.default_of(row[0]), row[1], "§7 D-041 %s as before: %s" % [row[0], row[1]])
	var look := _look_of(brute)
	check(look != null and look.has_model(), "control: the brute's model")
	if look == null or not look.has_model():
		await finish()
		return true
	var slam_at := float(look.get(&"grab_slam")) if look.get(&"grab_slam") != null else -1.0
	check(slam_at > 0.0, "§8g.22 the clip's slam second known: %.2f" % slam_at)
	var skeleton := look.skeleton
	var anim := look.animation_player
	var hp := player.health.hp
	var until := clock.now + 3.0
	while clock.now < until and brute.state != _state("GRAB_WINDUP"):
		await physics_frames(1)
	check(brute.state == _state("GRAB_WINDUP"), "control: the brute winds up its grab at the hero 1.3 m in front")
	# [state, clip, second, hero, hands, hp, the piston arm's hand below its shoulder]
	# each tick till 0.6 s after the slam.
	var rows: Array = []
	var after := -1
	until = clock.now + 4.0
	while clock.now < until and (after < 0 or after < 36):
		var hands := _hands_at(skeleton) if skeleton != null else Vector3.INF
		var drop := INF
		if skeleton != null:
			var hand := _bone_at(skeleton, "righthand")
			var shoulder := _bone_at(skeleton, "rightarm")
			if hand != Vector3.INF and shoulder != Vector3.INF:
				drop = shoulder.y - hand.y
		rows.append([brute.state, look.current_action(), anim.current_animation_position, player.global_position, hands, player.health.hp, drop])
		if after >= 0:
			after += 1
		elif player.health.hp < hp - 0.001:
			after = 0
		await physics_frames(1)
	var windup := rows.filter(func(r: Array) -> bool: return r[0] == _state("GRAB_WINDUP"))
	var hold := rows.filter(func(r: Array) -> bool: return r[0] == _state("GRAB_HOLD"))
	check_near(windup.size() * TICK, 0.7, "§7 the windup 0.7 s", 1.5 * TICK)
	check_near(hold.size() * TICK, 0.5, "§7 held 0.5 s", 1.5 * TICK)
	check(windup.all(func(r: Array) -> bool: return String(r[1]).contains("grab_slam")), "§8g.22 the windup is the author's clip: %s" % [_names(windup)])
	# The piston arm down all the windup: its hand at least 0.25 m below its shoulder.
	var highest := -INF
	for r: Array in windup:
		highest = maxf(highest, -float(r[6]))
	check(not windup.is_empty() and -highest >= 0.25, "§7.7 in the windup the piston arm is down: its hand %.2f m below the shoulder at the least" % -highest)
	check(hold.all(func(r: Array) -> bool: return String(r[1]).contains("grab_slam")), "§8g.22 the hold is the author's Grab And Slam: %s" % [_names(hold)])
	# Carried by its hands: his height off theirs the same all the hold (where he is off
	# the floor), and lifted.
	# The hero is put by the brute's physics after the hands of the tick before (the
	# pose is posed after physics): his height against theirs a tick earlier.
	var gaps: Array[float] = []
	var top := 0.0
	var nearest := INF
	for i in range(windup.size() + 1, windup.size() + hold.size()):
		var hero: Vector3 = rows[i][3]
		var hands: Vector3 = rows[i - 1][4]
		top = maxf(top, hero.y)
		if hero.y > 0.05 and hands != Vector3.INF:
			gaps.append(hands.y - hero.y)
		nearest = minf(nearest, flat_distance(hero, brute.global_position))
	# His centre never in the brute's body (his pose in its hands is game-developer's,
	# the lead: separately).
	check(nearest >= brute.body_radius, "§8g.22 the hero's centre never in the brute's body: %.2f m from its centre at the nearest (its radius %.2f)" % [nearest, brute.body_radius])
	check(top >= 0.5, "§8g.22 the hero lifted: %.2f m at most" % top)
	if gaps.size() >= 6:
		check(gaps.max() - gaps.min() <= 0.2, "§8g.22 his height goes with its hands, not by code: %.2f-%.2f m below them" % [gaps.min(), gaps.max()])
	else:
		check(false, "§8g.22 the hero off the floor in the hold: %d ticks" % gaps.size())
	# The slam: a quarter of his health at the hold's end, as the clip slams.
	var struck := -1
	for i in range(1, rows.size()):
		if float(rows[i][5]) < float(rows[i - 1][5]) - 0.001:
			struck = i
			break
	check(struck > 0, "§7 thrown down: he loses health")
	if struck > 0:
		check_near(hp - float(rows[struck][5]), 0.25 * player.health.max_hp, "§7 for 0.25 of his greatest health", 0.01)
		check_near(float(struck - windup.size()) * TICK, 0.5, "§7 the slam 0.5 s after the catch", 2.0 * TICK)
		var at: Array = rows[struck - 1]
		check(String(at[1]).contains("grab_slam") and absf(float(at[2]) - slam_at) <= 0.15, "§8g.22 the slam hurts him as the clip slams: the clip at %.2f s (its slam %.2f)" % [float(at[2]), slam_at])
		# One slam, in front of the brute: once lifted he touches the floor once - the
		# slam, at most 0.1 s before its blow lands (the clip's squat cut out); at it
		# he is ahead of the brute.
		var lifted := false
		var touches: Array[int] = []
		for i in range(windup.size(), struck + 1):
			var y := (rows[i][3] as Vector3).y
			if y > 0.3:
				lifted = true
			elif lifted and y <= 0.05:
				touches.append(i)
				lifted = false
		check_eq(touches.size(), 1, "§7.7 one slam: once lifted he touches the floor once (the clip's squat cut out): at ticks %s of the hold" % [touches.map(func(i: int) -> int: return i - windup.size())])
		if touches.size() == 1:
			check((struck - touches[0]) * TICK <= 0.1 + 0.001, "§7.7 the touch is the slam: %.2f s before its blow" % ((struck - touches[0]) * TICK))
		var ahead := ((at[3] as Vector3) - brute.global_position)
		ahead.y = 0.0
		check(ahead.dot(brute.facing) > 0.3, "§7.7 the slam on the floor in front of the brute: %.2f m ahead" % ahead.dot(brute.facing))
		# Let go where he was held: no jump, on the floor soon.
		var jump := 0.0
		for i in range(maxi(struck - 3, 1), mini(struck + 12, rows.size())):
			jump = maxf(jump, flat_distance(rows[i][3] as Vector3, rows[i - 1][3] as Vector3))
		check(jump <= 0.3, "§8g.22 let go where he was held: at most %.2f m a tick" % jump)
		var last: Vector3 = rows[-1][3]
		check(last.y < 0.1, "§8g.22 on the floor after: %.2f m up" % last.y)
	var exceptions := brute.get_collision_exceptions()
	check(not exceptions.has(player), "§8g.22 the brute and the hero collide again after the grab")
	await finish()
	return true


## R-65 (ff7682c): the code of the hero's pose in its hands (game-developer).
const POSE_MARKER := "const GRAB_FALL :="


func _hero_look() -> HeroLook:
	for node in player.find_children("*", "", true, false):
		if node is HeroLook:
			return node
	return null


## The hero's body on his drawn skeleton against the brute: [the lean of his spine
## away from it (degrees, the hips-to-neck line against the vertical), how much his
## chest faces it (the cosine)].
static func _against(skeleton: Skeleton3D, brute_at: Vector3) -> Array[float]:
	var hips := Vector3.INF
	var neck := Vector3.INF
	var left := Vector3.INF
	var right := Vector3.INF
	for bone in skeleton.get_bone_count():
		var name := skeleton.get_bone_name(bone).to_lower()
		var at := skeleton.global_transform * skeleton.get_bone_global_pose(bone).origin
		if name.ends_with("hips"):
			hips = at
		elif name.ends_with("neck"):
			neck = at
		elif name.ends_with("leftarm"):
			left = at
		elif name.ends_with("rightarm"):
			right = at
	if hips == Vector3.INF or neck == Vector3.INF or left == Vector3.INF or right == Vector3.INF:
		return [NAN, NAN]
	var away := Vector3(hips.x - brute_at.x, 0.0, hips.z - brute_at.z).normalized()
	var spine := neck - hips
	var chest := Vector3.UP.cross(right - left)
	chest.y = 0.0
	return [rad_to_deg(atan2(spine.dot(away), spine.y)), chest.normalized().dot(-away)]


## R-65 (rules 8g.22, ff7682c): all the hold in its hands he is in the flyback's pose
## (death_flyback at 0.14 s), facing the brute, his body thrown back from it 20° at
## least on the drawn skeleton; a blow on him then does not break it. The slam: he
## falls to the floor and does not die, lies 0.15 s, is up in his stance in 0.4 s. Let
## go with no slam (the brute down): his stance at once.
func test_in_its_hands_he_hangs_thrown_back_then_falls_and_gets_up() -> bool:
	if not awaits_text(POSE_MARKER, "rules 8g.22 (R-65): the hero's pose in the brute's hands"):
		return true
	for slammed: bool in [true, false]:
		await start_main(12831, CALM)
		no_hit_stop()
		await stage()
		place_player(HERO)
		aim(Vector3.RIGHT)
		await physics_frames(2)
		var brute := spawn(&"brute", HERO + Vector3(1.3, 0.0, 0.0), true) as Brute
		brute.face(Vector3.LEFT)
		var look := _hero_look()
		check(look != null and look.skeleton != null, "control: the hero's skeleton")
		if look == null or look.skeleton == null:
			await finish()
			continue
		var until := clock.now + 3.0
		while clock.now < until and brute.state != _state("GRAB_HOLD"):
			await physics_frames(1)
		check(brute.state == _state("GRAB_HOLD"), "control: the brute holds the hero")
		var label := "slammed" if slammed else "let go"
		var poses: Array = []
		var ticks := 0
		var hp := player.health.hp
		while brute.state == _state("GRAB_HOLD") and ticks < 60:
			if ticks == 12:
				# A blow on him in its hands.
				player.hurtbox.take_hit(HitInfo.make(5.0, HitInfo.KIND_CONTACT, brute))
				hp = player.health.hp
			if not slammed and ticks == 15:
				kill(brute)
			await physics_frames(1)
			ticks += 1
			if not is_instance_valid(brute) or brute.state != _state("GRAB_HOLD"):
				break
			var against := _against(look.skeleton, brute.global_position)
			poses.append([ticks, look.current_action(), against[0], against[1]])
		# Past the blend into the pose (0.15 s): thrown back, facing it, its clip.
		var settled := poses.filter(func(p: Array) -> bool: return int(p[0]) > 9)
		check(not settled.is_empty(), "control: %s: the hold seen past 0.15 s" % label)
		for p: Array in settled:
			check(String(p[1]).contains("grab_fall") or String(p[1]).contains("flyback"), "§8g.22 (R-65) %s: tick %d in its hands - the flyback's pose: %s" % [label, p[0], p[1]])
			check(float(p[2]) >= 20.0, "§8g.22 (R-65) %s: tick %d thrown back from it %.0f° (20 at least)" % [label, p[0], p[2]])
			check(float(p[3]) >= 0.5, "§8g.22 (R-65) %s: tick %d facing it: %.2f" % [label, p[0], p[3]])
		if slammed:
			# Till he is down and back up: the slam, then 0.15 s lying, 0.4 s getting up.
			var landed := -1.0
			var standing := -1.0
			until = clock.now + 2.0
			while clock.now < until and standing < 0.0:
				await physics_frames(1)
				if landed < 0.0 and player.health.hp < hp - 0.001:
					landed = clock.now
				if landed >= 0.0 and look.current_action().is_empty():
					standing = clock.now
			check(landed > 0.0, "control: the slam")
			check(not player.health.is_dead() and not bool(look.call(&"is_dead_look")), "§8g.22 (R-65) the slam: he falls and does not die")
			if landed > 0.0 and standing > 0.0:
				check_near(standing - landed, 0.15 + 0.4, "§8g.22 (R-65) lies 0.15 s, up in his stance in 0.4 s", 3.0 * TICK)
			check(standing > 0.0, "§8g.22 (R-65) up in his stance after the slam")
		else:
			var at_once := false
			for i in 3:
				await physics_frames(1)
				at_once = at_once or look.current_action().is_empty()
			check(at_once, "§8g.22 (R-65) let go with no slam: his stance at once (%s)" % look.current_action())
		await finish()
	return true


## The lead after the eye pass (e89114b): lying after the slam he never slides over the
## floor - a step (faster than a walk's start) gets him up at once; a dash then is the
## dash's pose and no getting up after it.
func test_lying_after_the_slam_a_step_gets_him_up_a_dash_skips_it() -> bool:
	if not awaits_text("const RISE_ON_MOVE :=", "the lead (e89114b): a step while he lies"):
		return true
	for way: StringName in [&"move_left", &"dash"]:
		await start_main(12832, CALM)
		no_hit_stop()
		await stage()
		place_player(HERO)
		aim(Vector3.LEFT)
		await physics_frames(2)
		var brute := spawn(&"brute", HERO + Vector3(1.3, 0.0, 0.0), true) as Brute
		brute.face(Vector3.LEFT)
		var look := _hero_look()
		var hp := player.health.hp
		var until := clock.now + 4.0
		while clock.now < until and player.health.hp >= hp - 0.001:
			await physics_frames(1)
		check(player.health.hp < hp, "control: %s: the slam" % way)
		# Lying: 2 ticks in, he steps or dashes.
		await physics_frames(2)
		var lying := String(look.current_action())
		check(lying.contains("grab_fall") or lying.contains("flyback"), "control: %s: he lies (%s)" % [way, lying])
		var slid := 0
		var up_at := -1
		var rose_after_dash := false
		if way == &"dash":
			Input.action_press(&"dash")
		else:
			hold(&"move_left")
		for t in 40:
			await physics_frames(1)
			if t == 2 and way == &"dash":
				Input.action_release(&"dash")
			var moving := Vector2(player.velocity.x, player.velocity.z).length() > 0.5
			var still_lying := String(look.current_action()).contains("grab_fall")
			if moving and still_lying:
				slid += 1
			if up_at < 0 and not still_lying:
				up_at = t
			if way == &"dash" and not player.is_dashing() and t > 4 and bool(look.call(&"is_rising")):
				rose_after_dash = true
		if way != &"dash":
			release(&"move_left")
		check(slid <= 1, "the lead (e89114b) %s: lying he never slides over the floor: %d ticks moving lying" % [way, slid])
		check(up_at >= 0 and up_at <= 2, "the lead (e89114b) %s: up at once: at tick %d" % [way, up_at])
		if way == &"dash":
			check(not rose_after_dash, "the lead (e89114b): after a dash out of lying no getting up")
		await finish()
	return true


static func _names(rows: Array) -> Array:
	var out: Array = []
	for r: Array in rows:
		if not out.has(r[1]):
			out.append(r[1])
	return out
