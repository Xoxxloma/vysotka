## Acceptance, rules 8як.15 (7197e99; the author: «нужно расширить атаки погрузчика, тоже 3 атаки как у
## громилы»; game-developer2's Loader): the loader's attack by the hero's distance - farther than 6 m with a
## clear line the ram, 2.5-6 m the thrust of its forks, nearer the lift onto them:
##   - the thrust: a red strip 1.2 x 6 m from its body, 0.8 s wound up; 20 damage, knockback 10 m/s; 0.8 s
##     of recovery;
##   - the lift: a red rectangle 2.5 x 1.6 m before it, 0.7 s wound up; the hero up on the forks and thrown
##     over it, back 5 m: 20 damage, 0.4 s stunned; then it stands 1.2 s with its back to him;
##   - a rest of 1.5 s after an attack.
## Read by Brute.State (game-developer2: the thrust PISTON then JAMMED; the lift GRAB_WINDUP, GRAB_HOLD,
## RECOVERY; the ram CHARGE_WINDUP, CHARGE), its piston_outline() / grab_outline(), the hero's is_seized()
## and is_stunned(). The numbers from the rule, not the code. PENDING till `&"loader/thrust_from"`.
extends "res://tests/qa/qa_base.gd"

const MARK := "&\"loader/thrust_from\""
const LOADER := "res://enemies/loader.tscn"
const KNOBS := {&"player/max_hp": 100000.0, &"t2/enemy_dmg": 1.0, &"wave/spawn_telegraph": 0.0}
const RAM_FROM := 6.0
const THRUST_FROM := 2.5
## The strip: length, width.
const THRUST_SIZE := Vector2(6.0, 1.2)
const THRUST_WINDUP := 0.8
const THRUST_DAMAGE := 20.0
const THRUST_KNOCKBACK := 10.0
const THRUST_RECOVERY := 0.8
## The rectangle: length, width.
const LIFT_SIZE := Vector2(2.5, 1.6)
const LIFT_WINDUP := 0.7
const LIFT_TOSS := 5.0
const LIFT_DAMAGE := 20.0
const LIFT_STUN := 0.4
const LIFT_RECOVERY := 1.2
const REST := 1.5
## Time read by physics frames: this slack.
const SLACK := 0.1
## The hero takes a blow x player/damage_taken_scale (Player._before_hit; the drum's preset sets it in a run -
## game-developer2): the rule's 20 is what the loader deals.
static func _taken() -> float:
	return Tuning.f(&"player/damage_taken_scale", 1.0)


const ATTACKS: Array[int] = [Brute.State.PISTON, Brute.State.GRAB_WINDUP, Brute.State.CHARGE_WINDUP]


## The hero on open floor, a loader `distance` from him along a line free for `reach` m; the loader facing
## him. [loader, the way from the hero to it]; [] for no such line.
func _stand_off(distance: float, reach: float) -> Array:
	var spots: Array[Vector2] = [Vector2(-4.0, 0.0), Vector2(4.0, 0.0), Vector2(0.0, -3.0), Vector2(0.0, 3.0), Vector2(-6.0, 0.0), Vector2(6.0, 0.0)]
	var ways: Array[Vector3] = [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD, Vector3.RIGHT, Vector3.LEFT]
	for n in spots.size():
		var open: Vector2 = arena.nav.nearest_open(spots[n])
		var local := Vector3(open.x, 0.0, open.y)
		if not arena.nav.is_walkable_line(local, local + ways[n] * reach):
			continue
		var hero := arena.to_global(local)
		var at := arena.to_global(local + ways[n] * distance)
		place_player(hero)
		var loader := (load(LOADER) as PackedScene).instantiate() as Enemy
		loader.setup(player, arena.nav)
		loader.position = at
		waves.add_child(loader)
		if waves.has_method(&"_track"):
			waves.call(&"_track", loader)
		var until := clock.now + 1.5
		while not loader.is_active() and clock.now < until:
			await physics_frames(1)
		loader.global_position = at
		loader.clear_knockback()
		loader.face(-ways[n])
		return [loader, ways[n]]
	return []


## The length along `way` and the width across it of `outline` (its corners).
static func _size_of(outline: PackedVector3Array, way: Vector3) -> Vector2:
	var along := Vector2(INF, -INF)
	var across := Vector2(INF, -INF)
	var flat_way := Vector3(way.x, 0.0, way.z).normalized()
	var side := flat_way.cross(Vector3.UP)
	for corner in outline:
		var a := corner.dot(flat_way)
		var c := corner.dot(side)
		along = Vector2(minf(along.x, a), maxf(along.y, a))
		across = Vector2(minf(across.x, c), maxf(across.y, c))
	return Vector2(along.y - along.x, across.y - across.x) if not outline.is_empty() else Vector2.ZERO


## The first attack the loader starts within `seconds`: {"state", "distance"} ({} for none).
func _first_attack(loader: Enemy, seconds: float) -> Dictionary:
	var until := clock.now + seconds
	while clock.now < until and is_instance_valid(loader):
		var state := int(loader.get(&"state"))
		if ATTACKS.has(state):
			return {"state": state, "distance": flat_distance(loader.global_position, player.global_position)}
		await physics_frames(1)
	return {}


static func _name(state: int) -> String:
	match state:
		Brute.State.PISTON:
			return "the thrust"
		Brute.State.GRAB_WINDUP:
			return "the lift"
		Brute.State.CHARGE_WINDUP:
			return "the ram"
	return "state %d" % state


## Farther than 6 m on a clear line: the ram; 2.5-6 m: the thrust; nearer: the lift.
func test_the_loader_picks_its_attack_by_distance() -> bool:
	if not awaits_text(MARK, "rules 8як.15: the loader's three attacks (game-developer2)"):
		return true
	var seen: Array[int] = []
	for row: Array in [[7.5, 8.0, Brute.State.CHARGE_WINDUP], [4.0, 4.5, Brute.State.PISTON], [1.6, 2.0, Brute.State.GRAB_WINDUP]]:
		await start_main(28150, KNOBS)
		no_hit_stop()
		await stage()
		var placed := await _stand_off(float(row[0]), float(row[1]))
		check(not placed.is_empty(), "control: a clear line of %.1f m for the loader" % float(row[1]))
		if placed.is_empty():
			await finish()
			continue
		var first := await _first_attack(placed[0] as Enemy, 6.0)
		check(not first.is_empty(), "§8як.15 the loader %.1f m off attacks" % float(row[0]))
		if not first.is_empty():
			var state: int = first["state"]
			var distance: float = first["distance"]
			var wanted := Brute.State.CHARGE_WINDUP if distance > RAM_FROM else (Brute.State.PISTON if distance >= THRUST_FROM else Brute.State.GRAB_WINDUP)
			# Near a threshold the distance of its decision is not ours to the centimetre.
			var near_line := absf(distance - RAM_FROM) < 0.3 or absf(distance - THRUST_FROM) < 0.3
			if not near_line:
				check(state == wanted, "§8як.15 at %.2f m %s, not %s" % [distance, _name(wanted), _name(state)])
			seen.append(state)
		await finish()
	for state in ATTACKS:
		check(seen.has(state), "§8як.15 all three attacks seen: %s" % [seen.map(func(s: int) -> String: return _name(s))])
	return true


## The thrust: its strip 1.2 x 6, wound up 0.8 s, 20 and 10 m/s, 0.8 s of recovery, then 1.5 s of rest.
func test_the_thrust_of_its_forks_by_its_numbers() -> bool:
	if not awaits_text(MARK, "rules 8як.15: the loader's thrust (game-developer2)"):
		return true
	await start_main(28151, KNOBS)
	no_hit_stop()
	await stage()
	var placed := await _stand_off(4.0, 4.5)
	check(not placed.is_empty(), "control: a clear line of 4.5 m for the loader")
	if placed.is_empty():
		await finish()
		return true
	var loader: Enemy = placed[0]
	var from_hits := player_hits.size()
	var piston_at := -1.0
	var jammed_at := -1.0
	var jammed_end := -1.0
	var next_at := -1.0
	var outline := PackedVector3Array()
	var facing := Vector3.ZERO
	var hit: HitInfo = null
	var hit_at := -1.0
	var last := int(loader.get(&"state"))
	var until := clock.now + 10.0
	while clock.now < until and is_instance_valid(loader):
		await physics_frames(1)
		var state := int(loader.get(&"state"))
		if hit == null:
			for i in range(from_hits, player_hits.size()):
				if player_hits[i].source == loader:
					hit = player_hits[i]
					hit_at = clock.now
		if state != last:
			if state == Brute.State.PISTON and piston_at < 0.0:
				piston_at = clock.now
				outline = loader.call(&"piston_outline")
				facing = loader.facing
			elif state == Brute.State.JAMMED and piston_at >= 0.0 and jammed_at < 0.0:
				jammed_at = clock.now
			elif last == Brute.State.JAMMED and jammed_at >= 0.0 and jammed_end < 0.0:
				jammed_end = clock.now
			if jammed_end >= 0.0 and next_at < 0.0 and ATTACKS.has(state) and clock.now > jammed_end:
				next_at = clock.now
			last = state
		if next_at >= 0.0:
			break
	check(piston_at >= 0.0, "§8як.15 the loader 4 m off thrusts (PISTON)")
	if piston_at < 0.0:
		await finish()
		return true
	var size := _size_of(outline, facing)
	print("LOADER thrust: strip %s, hit %s at %.2f s, jammed %.2f s, rest %.2f s" % [size, str([hit.amount, hit.knockback]) if hit != null else "none", hit_at - piston_at, jammed_end - jammed_at, next_at - jammed_end])
	check(absf(size.x - THRUST_SIZE.x) <= 0.15 and absf(size.y - THRUST_SIZE.y) <= 0.05, "§8як.15 the thrust's strip 6 x 1.2 m: %.2f x %.2f" % [size.x, size.y])
	check(hit != null, "§8як.15 the thrust hits the hero standing in its strip")
	if hit != null:
		check(absf(hit_at - piston_at - THRUST_WINDUP) <= SLACK + 0.02, "§8як.15 the thrust wound up 0.8 s: %.2f" % (hit_at - piston_at))
		check(absf(hit.amount - THRUST_DAMAGE * _taken()) <= 0.5, "§8як.15 the thrust's damage 20 (x the hero's damage_taken_scale %.3f): %.2f" % [_taken(), hit.amount])
		check(absf(hit.knockback - THRUST_KNOCKBACK) <= 0.5, "§8як.15 the thrust's knockback 10 m/s: %.2f" % hit.knockback)
	check(jammed_at >= 0.0 and jammed_end >= 0.0 and absf(jammed_end - jammed_at - THRUST_RECOVERY) <= SLACK, "§8як.15 0.8 s of recovery after it: %.2f" % (jammed_end - jammed_at))
	if next_at >= 0.0:
		check(next_at - jammed_end >= REST - SLACK, "§8як.15 a rest of 1.5 s before its next attack: %.2f" % (next_at - jammed_end))
	await finish()
	return true


## The lift: its rectangle 2.5 x 1.6, wound up 0.7 s; the hero up, thrown 5 m behind it with 20, stunned
## 0.4 s; the loader 1.2 s with its back to him.
func test_the_lift_onto_its_forks_by_its_numbers() -> bool:
	if not awaits_text(MARK, "rules 8як.15: the loader's lift (game-developer2)"):
		return true
	await start_main(28152, KNOBS)
	no_hit_stop()
	await stage()
	var placed := await _stand_off(1.6, 1.6 + LIFT_TOSS + 0.8)
	check(not placed.is_empty(), "control: a clear line of 7.4 m for the lift and the throw")
	if placed.is_empty():
		await finish()
		return true
	var loader: Enemy = placed[0]
	var from_hits := player_hits.size()
	var windup_at := -1.0
	var hold_at := -1.0
	var outline := PackedVector3Array()
	var facing := Vector3.ZERO
	var loader_at := Vector3.ZERO
	var seized := false
	var released_at := -1.0
	var stunned_from := -1.0
	var stunned_to := -1.0
	var landed := Vector3.INF
	var recovery_at := -1.0
	var recovery_end := -1.0
	var back_turned := 0
	var faced := 0
	var hit: HitInfo = null
	var last := int(loader.get(&"state"))
	var until := clock.now + 10.0
	while clock.now < until and is_instance_valid(loader):
		await physics_frames(1)
		var state := int(loader.get(&"state"))
		if hit == null:
			for i in range(from_hits, player_hits.size()):
				if player_hits[i].source == loader:
					hit = player_hits[i]
		if player.is_seized():
			seized = true
		elif seized and released_at < 0.0:
			released_at = clock.now
		if released_at >= 0.0:
			if player.is_stunned() and stunned_from < 0.0:
				stunned_from = clock.now
			elif not player.is_stunned() and stunned_from >= 0.0 and stunned_to < 0.0:
				stunned_to = clock.now
			if landed == Vector3.INF and clock.now - released_at >= 0.6:
				landed = player.global_position
		if state == Brute.State.RECOVERY and hold_at >= 0.0 and recovery_end < 0.0:
			var to_hero := Vector3(player.global_position.x - loader.global_position.x, 0.0, player.global_position.z - loader.global_position.z)
			faced += 1
			if loader.facing.dot(to_hero) < 0.0:
				back_turned += 1
		if state != last:
			if state == Brute.State.GRAB_WINDUP and windup_at < 0.0:
				windup_at = clock.now
				outline = loader.call(&"grab_outline")
				facing = loader.facing
				loader_at = loader.global_position
			elif state == Brute.State.GRAB_HOLD and windup_at >= 0.0 and hold_at < 0.0:
				hold_at = clock.now
			elif state == Brute.State.RECOVERY and hold_at >= 0.0 and recovery_at < 0.0:
				recovery_at = clock.now
			elif last == Brute.State.RECOVERY and recovery_at >= 0.0 and recovery_end < 0.0:
				recovery_end = clock.now
			last = state
		if recovery_end >= 0.0 and landed != Vector3.INF and stunned_to >= 0.0:
			break
	check(windup_at >= 0.0, "§8як.15 the loader 1.6 m off lifts (GRAB_WINDUP)")
	if windup_at < 0.0:
		await finish()
		return true
	var size := _size_of(outline, facing)
	var thrown := Vector3(landed.x - loader_at.x, 0.0, landed.z - loader_at.z) if landed != Vector3.INF else Vector3.ZERO
	print("LOADER lift: rect %s, windup %.2f s, seized %s, thrown %s (%.2f m, along %.2f), stunned %.2f s, recovery %.2f s, back %d/%d, hit %s" % [size, hold_at - windup_at, seized, thrown, thrown.length(), thrown.dot(facing), stunned_to - stunned_from, recovery_end - recovery_at, back_turned, faced, str([hit.amount, hit.tag]) if hit != null else "none"])
	check(absf(size.x - LIFT_SIZE.x) <= 0.1 and absf(size.y - LIFT_SIZE.y) <= 0.05, "§8як.15 the lift's rectangle 2.5 x 1.6 m: %.2f x %.2f" % [size.x, size.y])
	check(hold_at >= 0.0 and absf(hold_at - windup_at - LIFT_WINDUP) <= SLACK, "§8як.15 the lift wound up 0.7 s: %.2f" % (hold_at - windup_at))
	check(seized, "§8як.15 the hero up on the forks (seized)")
	check(released_at >= 0.0 and landed != Vector3.INF, "§8як.15 the hero thrown off")
	if landed != Vector3.INF:
		check(thrown.dot(facing) < 0.0, "§8як.15 thrown over it, back: %s against its facing %s" % [thrown, facing])
		check(absf(thrown.length() - LIFT_TOSS) <= 0.6, "§8як.15 thrown 5 m behind it: %.2f" % thrown.length())
	check(hit != null and absf(hit.amount - LIFT_DAMAGE * _taken()) <= 0.5 and hit.tag == Brute.GRAB_TAG, "§8як.15 the lift's 20 x damage_taken_scale (the grab's tag): %s" % (str([hit.amount, hit.tag]) if hit != null else "none"))
	check(stunned_from >= 0.0 and stunned_to >= 0.0 and absf(stunned_to - stunned_from - LIFT_STUN) <= SLACK, "§8як.15 the hero stunned 0.4 s: %.2f" % (stunned_to - stunned_from))
	check(recovery_at >= 0.0 and recovery_end >= 0.0 and absf(recovery_end - recovery_at - LIFT_RECOVERY) <= SLACK + 0.05, "§8як.15 then 1.2 s of recovery: %.2f" % (recovery_end - recovery_at))
	check(faced > 0 and back_turned == faced, "§8як.15 its back to the hero through its recovery: %d of %d frames" % [back_turned, faced])
	await finish()
	return true
