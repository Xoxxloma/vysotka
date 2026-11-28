## Stage 2 acceptance: enemy rules against the real player. The real playground
## scene (player, weapons, arena, feel) with real enemy scenes put into it; the
## player is driven by key and mouse events.
## Rules: docs/features/enemies/design.md (numbers in the labels are rule numbers).
extends "res://tests/qa/stage1_case.gd"

const RAIDER_SCENE := preload("res://enemies/raider.tscn")
const SHOOTER_SCENE := preload("res://enemies/shooter.tscn")
const HEAVY_SCENE := preload("res://enemies/heavy.tscn")
const WAIT_TICKS := 600

var _player_hits: Array[HitInfo] = []


## The playground without its dummies, the player in the open south half.
func _start_empty_room() -> bool:
	_player_hits.clear()
	if not await start_game():
		return false
	for dummy in dummies:
		dummy.queue_free()
	dummies.clear()
	listen(Events.player_hit, func(hit: HitInfo) -> void: _player_hits.append(hit))
	await place_player(0.0, 3.0)
	return true


## A real enemy, active at once, hunting the real player.
func _spawn(scene: PackedScene, x: float, z: float) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(player, arena.nav)
	enemy.position = Vector3(x, 0.0, z)
	main.add_child(enemy)
	return enemy


## Changes a Tuning value the game has already registered (never registers one).
func _tune(key: StringName, value: float) -> void:
	if not Tuning.has_key(key):
		failures.append("Tuning key `%s` is not registered yet" % key)
		return
	Tuning.set_value(key, value)


func _wait_until(condition: Callable, what: String, limit: int = WAIT_TICKS) -> bool:
	for i in limit:
		if condition.call():
			return true
		await physics_frames(1)
	failures.append("timed out waiting for: %s" % what)
	return false


func _projectiles() -> Array[EnemyProjectile]:
	var out: Array[EnemyProjectile] = []
	for node in tree.get_nodes_in_group(EnemyProjectile.GROUP):
		if node is EnemyProjectile and not node.is_queued_for_deletion():
			out.append(node)
	return out


# --- rule 1: no contact damage -------------------------------------------------

func test_touching_enemies_does_no_damage() -> bool:
	if not await _start_empty_room():
		return true
	# Attacks that never finish: whatever touches the player now is only a body.
	var raider := _spawn(RAIDER_SCENE, -3.0, 0.0) as Raider
	_tune(&"raider/windup", 60.0)
	var heavy := _spawn(HEAVY_SCENE, 3.0, 0.0) as Heavy
	_tune(&"heavy/telegraph", 60.0)
	var shooter := _spawn(SHOOTER_SCENE, 0.0, -4.0) as Shooter
	_tune(&"shooter/aim_time", 60.0)
	if not await _wait_until(func() -> bool: return raider.state == Raider.State.WINDUP and heavy.state == Heavy.State.TELEGRAPH and shooter.state == Shooter.State.AIM, "all three enemies to start an attack"):
		return true
	var hp := player.health.hp
	var touched: Dictionary[String, bool] = {}
	for enemy: Enemy in [raider, heavy, shooter]:
		# Run into the enemy and keep pushing.
		for tick in 240:
			var to_enemy := flat(enemy.global_position) - flat(player.global_position)
			_hold(&"move_left", to_enemy.x < -0.1)
			_hold(&"move_right", to_enemy.x > 0.1)
			_hold(&"move_up", to_enemy.y < -0.1)
			_hold(&"move_down", to_enemy.y > 0.1)
			await physics_frames(1)
			if to_enemy.length() < enemy.body_radius + BODY_RADIUS + 0.1:
				touched[kind_name(enemy)] = true
		release_all()
	check_eq(touched.size(), 3, "control: the player ran into all three bodies (%s)" % [touched.keys()])
	check_near(player.health.hp, hp, "rule 1: touching enemies costs no hp")
	check_eq(_player_hits.size(), 0, "rule 1: no hit was dealt by contact")
	return true


func kind_name(enemy: Node) -> String:
	return String((enemy.get_script() as Script).get_global_name())


func _hold(action: StringName, down: bool) -> void:
	if down:
		press(action)
	else:
		release(action)


# --- raider --------------------------------------------------------------------

func test_raider_hits_a_player_who_stays_in_the_zone() -> bool:
	if not await _start_empty_room():
		return true
	var raider := _spawn(RAIDER_SCENE, 0.0, -2.0) as Raider
	var hp := player.health.hp
	if not await _wait_until(func() -> bool: return raider.state == Raider.State.WINDUP, "the raider to wind up"):
		return true
	var gap := flat(raider.global_position).distance_to(flat(player.global_position))
	check(gap <= tuned(&"raider/attack_range") + 0.1, "rule 7: the windup starts at raider/attack_range (%s m)" % gap)
	var stood_at := raider.global_position
	await physics_frames(ticks_for(tuned(&"raider/windup")) - 2)
	check(raider.global_position.distance_to(stood_at) < 0.05, "rule 7: the raider stands still during the windup")
	check_near(player.health.hp, hp, "no damage before the windup ends")
	# Wait on the state, not on a tick count: the hit-stop of the hit stretches the ticks.
	if not await _wait_until(func() -> bool: return raider.state == Raider.State.RECOVERY, "the raider to finish its lunge"):
		return true
	check_near(player.health.hp, hp - tuned(&"raider/damage"), "rule 8: the lunge deals raider/damage once")
	check_eq(_player_hits.size(), 1, "one hit for one attack")
	if _player_hits.size() == 1:
		check(_player_hits[0].source == raider, "the hit names the raider as its source")
	check(player.is_hurt_invulnerable(), "rule 6: the player is invulnerable right after the hit")
	# Rule 3: after the attack the raider stands still for the recovery.
	var rested_at := raider.global_position
	var recovery_ticks := 0
	while raider.state == Raider.State.RECOVERY and recovery_ticks < WAIT_TICKS:
		recovery_ticks += 1
		await physics_frames(1)
	check(recovery_ticks >= ticks_for(tuned(&"raider/recovery")) - 1, "rule 3: the raider does not attack for raider/recovery (%d ticks)" % recovery_ticks)
	check(flat(raider.global_position).distance_to(flat(rested_at)) < 0.6, "rule 3: and stays where the lunge ended")
	return true


func test_raider_misses_a_player_who_left_the_zone() -> bool:
	if not await _start_empty_room():
		return true
	var raider := _spawn(RAIDER_SCENE, 0.0, -2.0) as Raider
	_tune(&"raider/windup", 1.0)
	var hp := player.health.hp
	if not await _wait_until(func() -> bool: return raider.state == Raider.State.WINDUP, "the raider to wind up"):
		return true
	var locked := (flat(player.global_position) - flat(raider.global_position)).normalized()
	press(&"move_right")
	if not await _wait_until(func() -> bool: return raider.state == Raider.State.LUNGE, "the raider to lunge"):
		return true
	var lunge_from := raider.global_position
	if not await _wait_until(func() -> bool: return raider.state != Raider.State.LUNGE, "the lunge to end"):
		return true
	release_all()
	var lunged := flat(raider.global_position) - flat(lunge_from)
	check(lunged.length() > 1.0, "control: the raider did lunge (%s m)" % lunged.length())
	check(lunged.normalized().dot(locked) > 0.99, "rules 2, 8: the lunge goes where the player was when the windup began")
	check_near(player.health.hp, hp, "rule 2: a player who walked out of the zone takes no damage")
	check_eq(_player_hits.size(), 0, "no hit was dealt")
	return true


func test_melee_hit_during_the_windup_staggers_the_raider() -> bool:
	if not await _start_empty_room():
		return true
	# Aim north first: the raider comes from there.
	if not await aim_at(Vector3(0.0, 0.0, -2.0)):
		return true
	var raider := _spawn(RAIDER_SCENE, 0.0, -2.0) as Raider
	var hp := player.health.hp
	if not await _wait_until(func() -> bool: return raider.state == Raider.State.WINDUP, "the raider to wind up"):
		return true
	await tap(&"melee")
	await physics_frames(ticks_for(tuned(&"melee/windup")) + 2)
	check_eq(raider.state, Raider.State.STAGGER, "rule 9: a melee hit during the windup staggers the raider")
	check_near(raider.health.hp, tuned(&"raider/hp") - tuned(&"melee/damage"), "control: the swing landed")
	var lunged := false
	var windups := 0
	var was_windup := false
	for tick in ticks_for(tuned(&"raider/stagger")) + 4:
		await physics_frames(1)
		if raider.state == Raider.State.LUNGE:
			lunged = true
	check(not lunged, "rule 9: the staggered attack never lunges")
	check_near(player.health.hp, hp, "rule 9: and deals no damage")
	# It starts over: a new windup comes after the stagger.
	for tick in 120:
		if raider.state == Raider.State.WINDUP and not was_windup:
			windups += 1
		was_windup = raider.state == Raider.State.WINDUP
		await physics_frames(1)
	check(windups >= 1, "rule 9: the raider starts its attack again")
	return true


## The same late moment twice: walking out is too slow, the dash gets out.
func test_dash_escapes_a_raider_attack_that_a_walk_cannot() -> bool:
	for use_dash: bool in [false, true]:
		if not await _start_empty_room():
			return true
		var raider := _spawn(RAIDER_SCENE, 0.0, -2.0) as Raider
		var hp := player.health.hp
		if not await _wait_until(func() -> bool: return raider.state == Raider.State.WINDUP, "the raider to wind up"):
			return true
		await physics_frames(ticks_for(tuned(&"raider/windup")) - 4)
		press(&"move_right")
		if use_dash:
			press(&"dash")
		await physics_frames(ticks_for(tuned(&"raider/lunge_duration")) + 12)
		release_all()
		if use_dash:
			check_near(player.health.hp, hp, "a dash at the last moment gets through the raider's attack unhurt")
		else:
			check_near(player.health.hp, hp - tuned(&"raider/damage"), "control: walking away at the same moment is too late")
		await stop_game()
	return true


func test_two_raiders_at_once_cost_one_hit() -> bool:
	if not await _start_empty_room():
		return true
	_spawn(RAIDER_SCENE, -1.5, -2.0)
	_spawn(RAIDER_SCENE, 1.5, -2.0)
	var hp := player.health.hp
	if not await _wait_until(func() -> bool: return _player_hits.size() >= 1, "the first hit"):
		return true
	await physics_frames(ticks_for(tuned(&"player/hurt_invuln")) - 4)
	check_eq(_player_hits.size(), 1, "rule 6: two raiders striking together land one hit")
	check_near(player.health.hp, hp - tuned(&"raider/damage"), "rule 6: and cost one hit of hp")
	if not await _wait_until(func() -> bool: return _player_hits.size() >= 2, "the next hit after the i-frames"):
		return true
	check(not player.health.is_dead(), "control: the player survived to be hit again")
	return true


# --- heavy -----------------------------------------------------------------------

func test_heavy_slam_hits_inside_the_circle_only() -> bool:
	# The player's centre just inside, then just outside the drawn circle.
	for outside: bool in [false, true]:
		if not await _start_empty_room():
			return true
		var heavy := _spawn(HEAVY_SCENE, 0.0, 0.0) as Heavy
		var hp := player.health.hp
		if not await _wait_until(func() -> bool: return heavy.state == Heavy.State.TELEGRAPH, "the heavy to start its slam"):
			return true
		var centre := heavy.slam_centre()
		var radius := tuned(&"heavy/slam_radius")
		check(flat(heavy.global_position).distance_to(flat(centre)) < 0.01, "rule 14: the circle is centred on the heavy")
		var distance := radius + 0.1 if outside else radius - 0.1
		await place_player(centre.x, centre.z + distance)
		var stood_at := heavy.global_position
		if not await _wait_until(func() -> bool: return heavy.state == Heavy.State.RECOVERY, "the slam to land"):
			return true
		check(heavy.global_position.distance_to(stood_at) < 0.05, "rule 14: the heavy stands still while the circle grows")
		check(flat(heavy.slam_centre()).distance_to(flat(centre)) < 0.01, "rule 14: the circle does not follow the player")
		if outside:
			check_near(player.health.hp, hp, "rule 5a: the centre 0.1 m outside the circle takes no damage")
		else:
			check_near(player.health.hp, hp - tuned(&"heavy/damage"), "rule 14: the centre 0.1 m inside the circle takes heavy/damage")
		await stop_game()
	return true


func test_player_walks_out_of_the_heavy_circle() -> bool:
	if not await _start_empty_room():
		return true
	var heavy := _spawn(HEAVY_SCENE, 0.0, -1.5) as Heavy
	var hp := player.health.hp
	if not await _wait_until(func() -> bool: return heavy.state == Heavy.State.TELEGRAPH, "the heavy to start its slam"):
		return true
	press(&"move_down")
	if not await _wait_until(func() -> bool: return heavy.state == Heavy.State.RECOVERY, "the slam to land"):
		return true
	release_all()
	var distance := flat(player.global_position).distance_to(flat(heavy.slam_centre()))
	check(distance > tuned(&"heavy/slam_radius"), "control: the player walked out of the circle (%s m)" % distance)
	check_near(player.health.hp, hp, "rule 2: out of the circle on foot, no damage")
	return true


func test_dash_goes_through_the_heavy_slam() -> bool:
	if not await _start_empty_room():
		return true
	var heavy := _spawn(HEAVY_SCENE, 0.0, -1.5) as Heavy
	var hp := player.health.hp
	if not await _wait_until(func() -> bool: return heavy.state == Heavy.State.TELEGRAPH, "the heavy to start its slam"):
		return true
	# Dash INTO the heavy at the last moment: the player stays inside the circle.
	await physics_frames(ticks_for(tuned(&"heavy/telegraph")) - 6)
	press(&"move_up")
	press(&"dash")
	var dashing_at_slam := false
	var inside_at_slam := false
	for tick in 20:
		var was_telegraph := heavy.state == Heavy.State.TELEGRAPH
		var was_dashing := player.is_dashing()
		await physics_frames(1)
		if was_telegraph and heavy.state == Heavy.State.RECOVERY:
			dashing_at_slam = was_dashing and player.is_dashing()
			inside_at_slam = flat(player.global_position).distance_to(flat(heavy.slam_centre())) < tuned(&"heavy/slam_radius")
	release_all()
	check(dashing_at_slam, "control: the slam landed while the player was dashing")
	check(inside_at_slam, "control: the player was inside the circle when it landed")
	check_near(player.health.hp, hp, "a dash goes through the slam unhurt")
	check_eq(_player_hits.size(), 0, "no hit was dealt")
	return true


func test_enemy_killed_during_its_telegraph_does_not_attack() -> bool:
	if not await _start_empty_room():
		return true
	var heavy := _spawn(HEAVY_SCENE, 0.0, -1.5) as Heavy
	var raider := _spawn(RAIDER_SCENE, 3.0, 2.0) as Raider
	var hp := player.health.hp
	if not await _wait_until(func() -> bool: return heavy.state == Heavy.State.TELEGRAPH and raider.state == Raider.State.WINDUP, "both enemies to telegraph"):
		return true
	heavy.health.apply_hit(HitInfo.make(9999.0, HitInfo.KIND_AREA))
	raider.health.apply_hit(HitInfo.make(9999.0, HitInfo.KIND_AREA))
	await physics_frames(ticks_for(tuned(&"heavy/telegraph")) + 30)
	check(not is_instance_valid(heavy) and not is_instance_valid(raider), "the dead enemies are gone with their telegraphs")
	check_near(player.health.hp, hp, "edge case: an enemy killed during its telegraph does not attack")
	return true


# --- shooter -------------------------------------------------------------------

func test_shooter_hits_a_player_who_stands_still() -> bool:
	if not await _start_empty_room():
		return true
	var shooter := _spawn(SHOOTER_SCENE, 0.0, -5.0) as Shooter
	var hp := player.health.hp
	if not await _wait_until(func() -> bool: return shooter.state == Shooter.State.AIM, "the shooter to aim"):
		return true
	check_near(player.health.hp, hp, "no damage while the shooter only aims")
	if not await _wait_until(func() -> bool: return _player_hits.size() >= 1, "the projectile to land"):
		return true
	check_near(player.health.hp, hp - tuned(&"shooter/damage"), "rule 12: the projectile deals shooter/damage")
	check_eq(_player_hits[0].kind, HitInfo.KIND_BULLET, "the hit is a bullet")
	await physics_frames(2)
	check_eq(_projectiles().size(), 0, "rule 12: the projectile is gone after it hit the player")
	check(shooter.cooldown_left() > 0.0, "rule 3: the shooter is on cooldown after the shot")
	return true


func test_shooter_misses_a_player_who_keeps_moving() -> bool:
	if not await _start_empty_room():
		return true
	await place_player(-8.0, 4.0)
	_spawn(SHOOTER_SCENE, 0.0, -5.0)
	var hp := player.health.hp
	var shots := 0
	var seen: Dictionary[int, bool] = {}
	# Run east along the south wall and back for five seconds.
	for tick in 300:
		_hold(&"move_right", tick < 150)
		_hold(&"move_left", tick >= 150)
		await physics_frames(1)
		for projectile in _projectiles():
			if not seen.has(projectile.get_instance_id()):
				seen[projectile.get_instance_id()] = true
				shots += 1
	release_all()
	check(shots >= 2, "control: the shooter fired (%d shots)" % shots)
	check_near(player.health.hp, hp, "rule 11: the direction is locked before the shot, so a running player is missed")
	return true


func test_dash_goes_through_a_projectile() -> bool:
	if not await _start_empty_room():
		return true
	var shooter := _spawn(SHOOTER_SCENE, 0.0, -6.0) as Shooter
	var hp := player.health.hp
	if not await _wait_until(func() -> bool: return _projectiles().size() >= 1, "the shooter to fire"):
		return true
	var projectile := _projectiles()[0]
	# Dash north, straight at the projectile, when it is close.
	press(&"move_up")
	if not await _wait_until(func() -> bool: return not is_instance_valid(projectile) or flat(projectile.global_position).distance_to(flat(player.global_position)) < 2.5, "the projectile to come close"):
		return true
	press(&"dash")
	var crossed_while_dashing := false
	for tick in 20:
		await physics_frames(1)
		if is_instance_valid(projectile) and projectile.global_position.z > player.global_position.z and player.is_dashing():
			crossed_while_dashing = true
	release_all()
	check(crossed_while_dashing, "control: the projectile passed the player during the dash")
	check_near(player.health.hp, hp, "rule 12: the dash goes through the projectile")
	check_eq(_player_hits.size(), 0, "no hit was dealt")
	check(is_instance_valid(shooter), "control: the shooter is still there")
	return true


func test_projectile_dies_on_an_obstacle_and_never_leaves_the_room() -> bool:
	if not await _start_empty_room():
		return true
	# The east obstacle covers x 5..7, z -2.5..-0.5. The shooter is south of it and
	# the player stands between them, then steps aside.
	var obstacle := arena.layout.obstacles[1]
	var lane_x := obstacle.get_center().x
	await place_player(lane_x, obstacle.end.y + 1.5)
	_spawn(SHOOTER_SCENE, lane_x, obstacle.end.y + 6.0)
	var hp := player.health.hp
	if not await _wait_until(func() -> bool: return _projectiles().size() >= 1, "the shooter to fire"):
		return true
	var projectile := _projectiles()[0]
	press(&"move_left")
	var last := projectile.global_position
	var went_through := false
	var left_room := false
	for tick in 240:
		await physics_frames(1)
		if not is_instance_valid(projectile):
			break
		last = projectile.global_position
		if last.z < obstacle.end.y - 0.3:
			went_through = true
		if not arena.get_bounds().has_point(flat(last)):
			left_room = true
	release_all()
	check(not is_instance_valid(projectile), "rule 12: the projectile is gone")
	check(not went_through, "rule 12: it did not fly through the obstacle (last seen at %s)" % last)
	check(not left_room, "it never left the room")
	check(absf(last.z - obstacle.end.y) < 0.6, "it died at the face of the obstacle (z %s, face %s)" % [last.z, obstacle.end.y])
	check_near(player.health.hp, hp, "control: the player stepped aside in time")
	return true


func test_shooter_loses_sight_and_cancels_the_shot() -> bool:
	if not await _start_empty_room():
		return true
	var obstacle := arena.layout.obstacles[1]
	var shooter := _spawn(SHOOTER_SCENE, obstacle.get_center().x, obstacle.end.y + 5.0) as Shooter
	_tune(&"shooter/aim_time", 3.0)
	# The player stands at the corner of the obstacle and hides behind it once aimed at.
	await place_player(obstacle.position.x - 0.8, obstacle.position.y - 0.8)
	if not await _wait_until(func() -> bool: return shooter.state == Shooter.State.AIM, "the shooter to aim"):
		return true
	press(&"move_right")
	if not await _wait_until(func() -> bool: return shooter.state != Shooter.State.AIM, "the shooter to lose sight"):
		return true
	release_all()
	check_eq(_projectiles().size(), 0, "edge case: losing sight while aiming cancels the shot")
	check_near(shooter.cooldown_left(), 0.0, "edge case: and the cooldown is not spent")
	return true


# --- rule 6: i-frames after a hit and the dash ----------------------------------

func test_hurt_invulnerability_and_dash_invulnerability_do_not_break_each_other() -> bool:
	if not await _start_empty_room():
		return true
	# No hit-stop here: it slows the ticks, and this test counts them.
	_tune(&"feel/player_hit_stop", 0.0)
	var hurt_ticks := ticks_for(tuned(&"player/hurt_invuln"))
	var dash_ticks := ticks_for(tuned(&"player/dash_duration"))
	var cooldown_ticks := ticks_for(tuned(&"player/dash_cooldown"))
	var broken := ""

	# Case 1: the dash starts late in the hurt i-frames and outlives them.
	check(player_hit(1.0), "control: the first hit lands")
	check(player.is_hurt_invulnerable(), "rule 6: the hit starts the hurt i-frames")
	check(not player_hit(1.0), "rule 6: a second hit right away is ignored")
	var dash_at := hurt_ticks - 5
	var refused_in_dash_after_hurt := false
	var hurt_seen := 0
	for tick in hurt_ticks + dash_ticks + 6:
		if tick == dash_at:
			press(&"dash")
		if tick == dash_at + 2:
			release(&"dash")
		await physics_frames(1)
		if player.is_hurt_invulnerable():
			hurt_seen += 1
		if broken == "" and (player.is_dashing() or player.is_hurt_invulnerable()) and not player.health.invulnerable:
			broken = "case 1, tick %d: dashing=%s, hurt=%s, but vulnerable" % [tick, player.is_dashing(), player.is_hurt_invulnerable()]
		if not player.is_hurt_invulnerable() and player.is_dashing() and not refused_in_dash_after_hurt:
			refused_in_dash_after_hurt = not player_hit(1.0)
	check(absi(hurt_seen - hurt_ticks) <= 2, "rule 6: the hurt i-frames last player/hurt_invuln (%d ticks of %d)" % [hurt_seen, hurt_ticks])
	check(refused_in_dash_after_hurt, "rule 6: when the hurt i-frames end during a dash, the dash still protects")
	await physics_frames(2)
	check(not player.health.invulnerable, "both protections are over")

	# Case 2: a dash that ends early must not end the hurt i-frames.
	await physics_frames(cooldown_ticks)
	await place_player(0.0, 3.0)
	var hp := player.health.hp
	check(player_hit(1.0), "control: a hit lands again")
	check_near(player.health.hp, hp - 1.0, "and costs hp")
	var refused_after_dash := false
	var saw_dash := false
	for tick in hurt_ticks + 6:
		if tick == 2:
			press(&"dash")
		if tick == 4:
			release(&"dash")
		await physics_frames(1)
		if player.is_dashing():
			saw_dash = true
		if broken == "" and (player.is_dashing() or player.is_hurt_invulnerable()) and not player.health.invulnerable:
			broken = "case 2, tick %d: dashing=%s, hurt=%s, but vulnerable" % [tick, player.is_dashing(), player.is_hurt_invulnerable()]
		# Two ticks after the dash: its own i-frames are certainly over, the hurt ones are not.
		if saw_dash and not player.is_dashing() and player.is_hurt_invulnerable() and tick > 4 + dash_ticks + 2 and not refused_after_dash:
			refused_after_dash = not player_hit(1.0)
	check(saw_dash, "control: the dash happened inside the hurt i-frames")
	check(refused_after_dash, "rule 6: the end of a dash does not end the hurt i-frames")
	check(broken == "", "the player is never vulnerable while dashing or in hurt i-frames (%s)" % broken)
	await physics_frames(2)
	check(not player.health.invulnerable, "the player is vulnerable again in the end")
	check(player_hit(1.0), "control: and a hit lands")
	return true
