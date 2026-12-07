## Acceptance, rules 7 (D-039, 0dd96d1): the shooter. Health 40, 4.5 m/s. Keeps
## 7-11 m from the hero; nearer than 5 m it backs off to 7. It aims only with a
## clear line - it steps aside until it sees the hero. Its shot: a red aim line
## for 0.8 s, then a burst of 6 rivets 0.15 s apart, 14 m/s, 5 each. The line
## follows the hero through the aim and the burst no faster than 35° a second. A
## rivet stops at the first body or wall: an enemy on the line takes it; an
## enemy the hero holds covers him (the living shield). The dash goes through
## rivets. After the burst a reload of 1.5 s, behind a creep. The first burst
## 2 s after its spawn mark (R-23). It can be grabbed; a stun drops its attack.
extends "res://tests/qa/qa_base.gd"

const HERO := Vector3(-6.0, 0.0, 2.0)
## psychosis/bonus_max 0: the hero takes the numbers of the rules exactly.
const EXACT := {&"psychosis/bonus_max": 0.0, &"creep/hp": 500.0, &"creep/damage": 0.0}
## No shot: for the walk alone.
const NO_SHOT := {&"shooter/first_shot": 1000.0}
## §8яз's marker in the code (game-developer's announced name).
const LAST_ENEMY := "func is_last_in_room"


func _setup(run_seed: int, knobs: Dictionary = {}) -> void:
	await start_main(run_seed, EXACT.merged(knobs, true))
	no_hit_stop()
	await stage()
	place_player(HERO)
	aim(Vector3.RIGHT)
	await physics_frames(2)


func _rivets() -> Array[Node]:
	return main.get_tree().get_nodes_in_group(Rivet.GROUP)


## Waits until the shooter is in `wanted`; false after `limit` s.
func _until(shooter: Shooter, wanted: Shooter.State, limit: float) -> bool:
	var until := clock.now + limit
	while clock.now < until and shooter.state != wanted:
		await physics_frames(1)
	return shooter.state == wanted


## The times new rivets appear over `seconds`.
func _rivet_times(seconds: float) -> Array[float]:
	var out: Array[float] = []
	var known := _rivets()
	var until := clock.now + seconds
	while clock.now < until:
		await physics_frames(1)
		for rivet in _rivets():
			if not known.has(rivet):
				known.append(rivet)
				out.append(clock.now)
	return out


## §8яз (b53f838): the last live enemy of a room never keeps its distance - a lone shooter stands.
## Where the walk, the back-off or the aim round a block is what a test checks, a creep stands
## far behind the hero as its company (not support, not a phantom), off every line it uses.
func _company() -> Enemy:
	return spawn(&"creep", HERO + Vector3(-3.0, 0.0, 4.0))


## How far a point lies from the segment from `a` to `b`, on the floor.
static func off_segment(point: Vector3, a: Vector3, b: Vector3) -> float:
	var p := Vector2(point.x, point.z)
	var from := Vector2(a.x, a.z)
	var to := Vector2(b.x, b.z)
	var along := clampf((p - from).dot(to - from) / maxf((to - from).length_squared(), 0.0001), 0.0, 1.0)
	return p.distance_to(from + (to - from) * along)


func test_health_40_speed_4_5_it_walks_into_7_to_11_m() -> bool:
	await _setup(3401, NO_SHOT)
	_company()
	var shooter := spawn(&"shooter", HERO + Vector3(15.0, 0.0, 0.0), true) as Shooter
	await physics_frames(2)
	check_near(hp_of(shooter), 40.0, "§7 the shooter has 40 health")
	await game_seconds(0.3)
	var from := shooter.global_position
	await game_seconds(0.5)
	check_near(flat_distance(shooter.global_position, from) / 0.5, 4.5, "§7 it walks 4.5 m/s", 0.25)
	await game_seconds(2.5)
	var distance := flat_distance(shooter.global_position, player.global_position)
	check(distance >= 7.0 - 0.3 and distance <= 11.0, "§7 from 15 m it walks into its 7-11 m: %.2f m" % distance)
	await finish()
	return true


func test_nearer_than_5_m_it_backs_off_to_7() -> bool:
	await _setup(3402, NO_SHOT)
	_company()
	var shooter := spawn(&"shooter", HERO + Vector3(4.0, 0.0, 0.0), true) as Shooter
	await game_seconds(0.3)
	check(flat_distance(shooter.global_position, player.global_position) > 4.3, "§7 4 m from the hero, it backs away")
	await game_seconds(2.0)
	check_near(flat_distance(shooter.global_position, player.global_position), 7.0, "§7 it backs off to 7 m", 0.4)
	await finish()
	return true


## The shot: the aim 0.8 s (a red line), a burst of 6 rivets 0.15 s apart at
## 14 m/s, 5 each - a hero standing still takes all 6 - then the reload 1.5 s.
## The first burst 2 s after the spawn mark: its aim begins 0.8 s earlier.
func test_aim_0_8_s_then_6_rivets_0_15_s_apart_14_mps_5_each_then_reload_1_5_s() -> bool:
	await _setup(3403)
	var shooter := spawn(&"shooter", HERO + Vector3(9.0, 0.0, 0.0), true) as Shooter
	shooter.spawn_in(1.0)
	var marked := clock.now
	check(await _until(shooter, Shooter.State.AIM, 5.0), "control: the shooter aims")
	var aimed := clock.now
	var hp := player.health.hp
	var times := await _rivet_times(2.0)
	await game_seconds(0.9)
	var burst_at := aimed + 0.8
	if not times.is_empty():
		check_near(times[0] - marked, 1.0 + 2.0, "§7 the first burst 2 s after the spawn mark (1 s) ends", 3.0 * TICK)
		check_near(times[0] - aimed, 0.8, "§7 after 0.8 s of the aim line", 2.0 * TICK)
	check_eq(times.size(), 6, "§7 a burst of 6 rivets")
	if times.size() == 6:
		# R-23 (answered): the first rivet at once, the whole burst 0.75 s.
		check_near(times[5] - times[0], 0.75, "§7 the burst from the first rivet to the sixth lasts 0.75 s", 2.0 * TICK)
		for i in 5:
			check_near(times[i + 1] - times[i], 0.15, "§7 rivets 0.15 s apart", TICK + 0.001)
	check_near(hp - player.health.hp, 30.0, "§7 a hero standing still takes 6 x 5", 0.001)
	# The reload began with the last rivet; it lasts 1.5 s.
	while shooter.state == Shooter.State.RELOAD and clock.now - burst_at < 5.0:
		await physics_frames(1)
	if times.size() == 6:
		check_near(clock.now - times[5], 1.5, "§7 the reload lasts 1.5 s after the last rivet", 3.0 * TICK)
	await finish()
	return true


func test_a_rivet_flies_14_mps() -> bool:
	await _setup(3404, {&"shooter/rivet_damage": 0.0})
	spawn(&"shooter", HERO + Vector3(10.0, 0.0, 0.0), true)
	var known := _rivets()
	var rivet: Node3D = null
	for i in 300:
		await physics_frames(1)
		for found in _rivets():
			if not known.has(found):
				rivet = found
		if rivet != null:
			break
	check(rivet != null, "control: a rivet flies")
	if rivet != null:
		await physics_frames(1)
		var from := rivet.global_position
		await game_seconds(0.2)
		if is_instance_valid(rivet):
			check_near(flat_distance(rivet.global_position, from) / 0.2, 14.0, "§7 a rivet flies 14 m/s", 0.3)
	await finish()
	return true


## The line follows the hero through the aim and the burst, turning no faster
## than 35° a second: standing he is hit; running on across it from about 9 m he
## gets away. The lane: along z 0.75, 20 m of free floor in room 1·1.
func test_the_line_follows_at_35_deg_per_s_a_runner_gets_away() -> bool:
	await _setup(3405)
	place_player(Vector3(-10.0, 0.0, 0.75))
	var shooter := spawn(&"shooter", Vector3(-6.0, 0.0, -6.5), true) as Shooter
	check(await _until(shooter, Shooter.State.AIM, 5.0), "control: the shooter aims")
	var hp := player.health.hp
	var ran_from := player.global_position
	hold(&"move_right")
	var fastest := 0.0
	var turned := 0.0
	var last := shooter.aim_direction()
	while shooter.state == Shooter.State.AIM or shooter.state == Shooter.State.BURST:
		await physics_frames(1)
		var now := shooter.aim_direction()
		var angle := rad_to_deg(flat(last).angle_to(flat(now)))
		fastest = maxf(fastest, angle / TICK)
		turned += angle
		last = now
	release(&"move_right")
	check(flat_distance(player.global_position, ran_from) > 9.5, "control: the hero ran on: %.1f m" % flat_distance(player.global_position, ran_from))
	await game_seconds(1.0)
	check(turned > 10.0, "§7 the line follows the running hero: it turned %.0f°" % turned)
	check(fastest <= 35.0 + 0.5, "§7 no faster than 35° a second: %.1f°/s at most" % fastest)
	check_near(player.health.hp, hp, "§7 running across the line from 9 m, the hero gets away", 0.001)
	await finish()
	return true


## Rules 7 (644a2e3, fae662d): a rivet flies through enemies and hurts none; the
## hero behind a creep on the line is hit all the same.
func test_rivets_fly_through_enemies_and_hurt_none() -> bool:
	await _setup(3406)
	var shooter := spawn(&"shooter", HERO + Vector3(9.0, 0.0, 0.0), true) as Shooter
	check(await _until(shooter, Shooter.State.AIM, 5.0), "control: the shooter aims")
	var creep := spawn(&"creep", HERO + Vector3(4.0, 0.0, 0.0))
	var hp := player.health.hp
	await _rivet_times(2.0)
	await game_seconds(0.9)
	check(hits_on(creep).is_empty(), "§7 the rivets fly through the creep on the line and hurt it not")
	check_near(hp - player.health.hp, 30.0, "§7 the hero behind it takes all 6", 0.001)
	await finish()
	return true


## Rules 7 (ee36ee9): walls and obstacles stop a rivet - behind a column the hero
## is safe. A rivet sent at the block of room 1·1 (x -7..-5, z -2.5..-0.5) stops
## at its face; the hero behind it is untouched.
func test_an_obstacle_stops_a_rivet() -> bool:
	await _setup(3412)
	place_player(Vector3(-9.0, 0.0, -1.5))
	var hp := player.health.hp
	var rivet := Rivet.new().setup(null, Vector3(-2.0, 1.25, -1.5), Vector3.LEFT, 14.0, 5.0, [] as Array[RID], Rivet.room_of(arena))
	waves.add_child(rivet)
	var farthest := rivet.global_position.x
	for i in 60:
		await physics_frames(1)
		if not is_instance_valid(rivet):
			break
		farthest = minf(farthest, rivet.global_position.x)
	check(not is_instance_valid(rivet), "§7 the rivet is stopped")
	check(farthest > -5.0 - 0.3, "§7 at the face of the block (x -5): it got to %.2f" % farthest)
	check_near(player.health.hp, hp, "§7 the hero behind the block is untouched")
	await finish()
	return true


## The living shield: an enemy the hero holds covers him.
func test_a_held_enemy_is_a_living_shield() -> bool:
	await _setup(3407)
	var shooter := spawn(&"shooter", HERO + Vector3(9.0, 0.0, 0.0), true) as Shooter
	var shield := spawn(&"creep", HERO + Vector3(1.3, 0.0, 0.0))
	await physics_frames(2)
	var grab := player.weapon_mount.get_node(^"Grab") as Grab
	check(await _until(shooter, Shooter.State.AIM, 5.0), "control: the shooter aims (the held creep is no obstacle)")
	aim(Vector3.RIGHT)
	await tap(&"grab")
	await physics_frames(1)
	check(grab.held_enemy() == shield, "control: the hero holds the creep")
	var hp := player.health.hp
	# The hero turns the held creep to the shooter, wherever it stepped to aim.
	var until := clock.now + 3.0
	while clock.now < until:
		aim(flat(shooter.muzzle() - player.global_position).normalized())
		await physics_frames(1)
	var hits := hits_on(shield).filter(func(h: Dictionary) -> bool: return h["tag"] == Rivet.SHIELD_TAG)
	check(hits.size() >= 5, "§7 the held creep takes the rivets: %d" % hits.size())
	check_near(player.health.hp, hp, "§7 the living shield covers the hero", 0.001)
	await finish()
	# A creep of the rules' 30 health takes one full burst (6 x 5) and dies in the hands.
	await _setup(3413, {&"creep/hp": 30.0})
	var shooter2 := spawn(&"shooter", HERO + Vector3(9.0, 0.0, 0.0), true) as Shooter
	var shield2 := spawn(&"creep", HERO + Vector3(1.3, 0.0, 0.0))
	await physics_frames(2)
	check(await _until(shooter2, Shooter.State.AIM, 5.0), "control: the shooter aims")
	aim(Vector3.RIGHT)
	await tap(&"grab")
	await physics_frames(1)
	var hp2 := player.health.hp
	var watch := clock.now + 2.2
	while clock.now < watch and is_instance_valid(shield2) and not shield2.health.is_dead():
		aim(flat(shooter2.muzzle() - player.global_position).normalized())
		await physics_frames(1)
	check(not is_instance_valid(shield2) or shield2.health.is_dead(), "§7 a creep of 30 dies in the hands after a full burst")
	check_near(player.health.hp, hp2, "§7 and the hero took none of it", 0.001)
	await finish()
	return true


## The dash goes through rivets: dashing at the gun into the burst, the hero
## takes nothing while the dash lasts, and the rivet he met flies on past him.
func test_the_dash_goes_through_rivets() -> bool:
	await _setup(3408)
	var shooter := spawn(&"shooter", HERO + Vector3(10.0, 0.0, 0.0), true) as Shooter
	check(await _until(shooter, Shooter.State.BURST, 5.0), "control: the shooter fires")
	# A rivet 3-4 m off the hero, coming at him: dash at the gun, through it.
	var rivet: Node3D = null
	for i in 60:
		await physics_frames(1)
		for found in _rivets():
			var distance := flat_distance((found as Node3D).global_position, player.global_position)
			if distance > 3.0 and distance < 4.0:
				rivet = found
		if rivet != null:
			break
	check(rivet != null, "control: a rivet comes at the hero")
	if rivet == null:
		await finish()
		return true
	var hp := player.health.hp
	var gun := shooter.muzzle()
	aim(flat(gun - player.global_position).normalized())
	Input.action_press(&"dash")
	for i in 4:
		await physics_frames(1)
		if player.is_dashing():
			break
	Input.action_release(&"dash")
	check(player.is_dashing(), "control: the hero dashes")
	while player.is_dashing():
		await physics_frames(1)
	check_near(player.health.hp, hp, "§7 dashing through the rivets the hero takes nothing", 0.001)
	check(is_instance_valid(rivet), "§7 the rivet he met flies on")
	if is_instance_valid(rivet):
		check(flat_distance(rivet.global_position, gun) > flat_distance(player.global_position, gun), "§7 it is past him now")
	await finish()
	return true


## The reload: behind a creep, the creep between it and the hero.
func test_in_the_reload_it_hides_behind_a_creep() -> bool:
	await _setup(3409)
	var shooter := spawn(&"shooter", HERO + Vector3(9.0, 0.0, 0.0), true) as Shooter
	spawn(&"creep", HERO + Vector3(8.0, 0.0, -3.0))
	var creep := waves.get_enemies().filter(func(e: Node) -> bool: return (e as Enemy).role == &"creep")[0] as Enemy
	check(await _until(shooter, Shooter.State.RELOAD, 6.0), "control: the shooter reloads")
	while shooter.state == Shooter.State.RELOAD:
		await physics_frames(1)
	var off := off_segment(creep.global_position, player.global_position, shooter.global_position)
	check(off < creep.body_radius, "§7 at the end of the reload the creep stands between it and the hero: %.2f m off the line" % off)
	await finish()
	return true


## §8яз (the night bot's seed 50; b53f838): the last live enemy of a room never keeps its distance -
## a lone shooter 4 m from the hero stands (it would back off to 7 with company) and shoots as ever.
func test_the_last_enemy_stands_and_shoots() -> bool:
	if not awaits_text(LAST_ENEMY, "rules 8ya-z: the last enemy stands (Enemy.is_last_in_room)"):
		return true
	await _setup(3415)
	var shooter := spawn(&"shooter", HERO + Vector3(4.0, 0.0, 0.0), true) as Shooter
	await game_seconds(1.5)
	var distance := flat_distance(shooter.global_position, player.global_position)
	check(distance < 4.6, "§8яз alone, it does not back off: %.2f m (with company it backs off to 7)" % distance)
	check(await _until(shooter, Shooter.State.AIM, 4.0), "§8яз alone, it still aims and shoots")
	await finish()
	return true


## It aims only along a line no wall or obstacle cuts (644a2e3: only walls block
## its aim); a creep in the way does not hold it back.
func test_it_aims_only_with_a_line_clear_of_walls() -> bool:
	await _setup(3410)
	var shooter := spawn(&"shooter", HERO + Vector3(9.0, 0.0, 0.0), true) as Shooter
	spawn(&"creep", HERO + Vector3(4.5, 0.0, 0.0))
	var from := shooter.global_position
	check(await _until(shooter, Shooter.State.AIM, 6.0), "control: the shooter comes to aim")
	check(flat_distance(shooter.global_position, from) < 0.5, "§7 a creep in the way does not make it step aside")
	await finish()
	# The block of room 1·1 (x -7..-5, z -2.5..-0.5) between: it steps aside first.
	await _setup(3414)
	place_player(Vector3(-9.5, 0.0, -1.5))
	_company()
	var behind := spawn(&"shooter", Vector3(-1.0, 0.0, -1.5), true) as Shooter
	check(await _until(behind, Shooter.State.AIM, 8.0), "control: the shooter comes to aim")
	var block := Rect2(-7.0, -2.5, 2.0, 2.0)
	var a := behind.muzzle()
	var b := player.global_position
	var cut := false
	for k in 101:
		var p := a.lerp(b, float(k) / 100.0)
		if block.has_point(Vector2(p.x, p.z)):
			cut = true
	check(not cut, "§7 the line it aims along does not cross the block")
	await finish()
	return true


## A stun in the aim drops the attack; the shooter can be grabbed.
func test_a_stun_drops_the_shot_and_it_can_be_grabbed() -> bool:
	await _setup(3411)
	var shooter := spawn(&"shooter", HERO + Vector3(6.0, 0.0, 0.0), true) as Shooter
	check(await _until(shooter, Shooter.State.AIM, 5.0), "control: the shooter aims")
	effects.cast(&"chain")
	await physics_frames(1)
	check(shooter.is_stunned(), "control: the chain stunned it")
	check(shooter.state != Shooter.State.AIM and shooter.state != Shooter.State.BURST, "§7/§2.4 the stun drops the shot")
	while shooter.is_stunned():
		await physics_frames(1)
	var free_at := clock.now
	var times := await _rivet_times(1.5)
	check(times.is_empty() or times[0] - free_at >= 0.8 - TICK, "§7 the dropped shot is gone: the next rivet needs a whole new aim (%s s after the stun)" % [times.map(func(t: float) -> float: return snappedf(t - free_at, 0.01))])
	await finish()
	await _setup(3412, NO_SHOT)
	var held := spawn(&"shooter", HERO + Vector3(1.3, 0.0, 0.0), true) as Shooter
	var grab := player.weapon_mount.get_node(^"Grab") as Grab
	await tap(&"grab")
	await physics_frames(1)
	check(grab.held_enemy() == held, "§7 the shooter can be grabbed")
	await finish()
	return true
