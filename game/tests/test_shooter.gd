## The shooter (rules §7, D-039, after the critic): it keeps 7-11 m, backs away
## from 5 m to 7, aims only with a clear line (it steps aside to see the
## player), a red aim line 0.8 s that follows the player, then 6 rivets 0.15 s
## apart at 14 m/s, 5 each, the line still following but turning no faster than
## 35° a second; a rivet stops at the first body or wall, the one the player
## holds is a living shield, the dash goes through. Then it reloads 1.5 s and
## hides behind a creep. The first burst 2 s after the spawn mark. Numbers are
## the rules', not the code's.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const SHOOTER_SCENE := preload("res://enemies/shooter.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const SOURCE := &"test_shooter"
## Rules §7 and the Numbers.
const RULES: Dictionary[StringName, float] = {
	&"shooter/hp": 40.0,
	&"shooter/speed": 4.5,
	&"shooter/keep_min": 7.0,
	&"shooter/keep_max": 11.0,
	&"shooter/flee_range": 5.0,
	&"shooter/first_shot": 2.0,
	&"shooter/aim": 0.8,
	&"shooter/turn_deg": 35.0,
	&"shooter/burst": 6.0,
	&"shooter/burst_gap": 0.15,
	&"shooter/rivet_speed": 14.0,
	&"shooter/rivet_damage": 5.0,
	&"shooter/reload": 1.5,
}
const HERO := Vector3(0.0, 0.0, 6.0)

var _arena: Arena
var _player: Player
var _rivet_hits: Array[HitInfo] = []


## Rules §8д.21 (task 13): about the old presets (the grab, step 1) - pinned.
func pinned() -> Dictionary:
	return OLD_PRESETS


func _begin(obstacles: Array[Rect2] = []) -> void:
	Tuning.remove_modifiers(SOURCE)
	# Every rivet counts: no i-frames after a hit (D-039 makes it the default).
	Tuning.add_modifier(SOURCE, &"player/hurt_invuln", Tuning.Op.SET, 0.0)
	var layout := RoomLayout.new()
	layout.id = &"shooter_room"
	layout.size = Vector2(30.0, 24.0)
	layout.player_spawn = Vector2(HERO.x, HERO.z)
	layout.obstacles = obstacles
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = HERO
	add_node(_player)
	_rivet_hits = []
	Events.player_hit.connect(_on_player_hit)


func _end() -> void:
	Events.player_hit.disconnect(_on_player_hit)
	Tuning.remove_modifiers(SOURCE)
	for action: StringName in [&"dash", &"grab"]:
		Input.action_release(action)


func _on_player_hit(hit: HitInfo) -> void:
	if hit.tag == Rivet.TAG:
		_rivet_hits.append(hit)


func _shooter(at: Vector3, with_target: bool = true) -> Shooter:
	var shooter := SHOOTER_SCENE.instantiate() as Shooter
	shooter.setup(_player if with_target else null, _arena.nav)
	shooter.position = at
	add_node(shooter)
	return shooter


func _creep(at: Vector3) -> Enemy:
	var creep := CREEP_SCENE.instantiate() as Enemy
	creep.setup(null, null)
	creep.position = at
	add_node(creep)
	return creep


func _rivets() -> Array[Node]:
	return tree.get_nodes_in_group(Rivet.GROUP)


func _hold_player() -> void:
	_player.global_position = HERO
	_player.velocity = Vector3.ZERO


func test_the_numbers_are_the_rules() -> bool:
	_begin()
	var shooter := _shooter(HERO + Vector3(0.0, 0.0, -9.0), false)
	await physics_frames(1)
	for key: StringName in RULES:
		check_near(shooter.tune(key), RULES[key], String(key))
	check_near(shooter.health.max_hp, 40.0, "40 hp")
	check_eq(shooter.role, &"shooter", "its role")
	check(shooter.can_be_grabbed(), "§7 it can be grabbed")
	check(shooter.get_node_or_null(^"Visual/Gun") != null, "a gun in its hands: not a creep's outline")
	_end()
	return true


func test_it_keeps_seven_to_eleven_metres() -> bool:
	_begin()
	var near := _shooter(HERO + Vector3(0.0, 0.0, -3.0))
	var far := _shooter(HERO + Vector3(10.0, 0.0, -12.0))
	await seconds(0.3)
	check(Enemy.flat_distance(near.global_position, HERO) > 3.5, "§7 nearer than 5 m: it backs away")
	check(Enemy.flat_distance(far.global_position, HERO) < Vector2(10.0, 12.0).length() - 0.5, "farther than 11 m: it comes closer")
	await seconds(1.4)
	var near_distance := Enemy.flat_distance(near.global_position, HERO)
	check(near_distance >= 6.5 and near_distance <= 8.0, "backed away to about 7 m: %.2f" % near_distance)
	var far_distance := Enemy.flat_distance(far.global_position, HERO)
	check(far_distance <= 11.0, "came within 11 m: %.2f" % far_distance)
	_end()
	return true


func test_the_first_burst_two_seconds_after_the_mark() -> bool:
	_begin()
	var shooter := _shooter(HERO + Vector3(0.0, 0.0, -9.0))
	await physics_frames(2)
	shooter.spawn_in(0.5)
	await seconds(0.5 + 1.1)
	check_eq(shooter.state, Shooter.State.MOVE, "not aiming 1.1 s after the mark")
	await seconds(0.2)
	check_eq(shooter.state, Shooter.State.AIM, "§7 the aim line, 0.8 s before the burst")
	check(shooter.telegraph.visible, "red on the floor")
	await seconds(0.75)
	check(_rivets().size() >= 1, "§7 the first rivet 2 s after the mark")
	_end()
	return true


func test_a_burst_is_six_rivets_of_five() -> bool:
	_begin()
	var shooter := _shooter(HERO + Vector3(0.0, 0.0, -9.0))
	await physics_frames(2)
	var started := -1.0
	var times: Array[float] = []
	var clock := 0.0
	var last_count := 0
	while clock < 4.5:
		await physics_frames(1)
		clock += 1.0 / 60.0
		_hold_player()
		var fired := 0
		for node in _rivets():
			fired += 1
		if shooter.state == Shooter.State.BURST and started < 0.0:
			started = clock
		if shooter.state == Shooter.State.RELOAD and times.is_empty():
			times.append(clock)
		last_count = maxi(last_count, fired)
	check(started > 0.0, "control: it burst")
	check_eq(_rivet_hits.size(), 6, "§7 six rivets hit a player who stands")
	for hit in _rivet_hits:
		check_near(hit.amount, 5.0, "of 5", 0.001)
		check(hit.source == shooter and hit.kind == HitInfo.KIND_CONTACT, "the shooter's")
	if not times.is_empty():
		check_near(times[0] - started, 0.75, "§7 six rivets 0.15 s apart: 0.75 s from the first to the last", 0.04)
	_end()
	return true


func test_the_line_follows_turning_no_faster_than_35_a_second() -> bool:
	_begin()
	var shooter := _shooter(HERO + Vector3(0.0, 0.0, -9.0))
	await physics_frames(2)
	while shooter.state != Shooter.State.AIM:
		await physics_frames(1)
	await seconds(0.3)
	var before := shooter.aim_direction()
	check(before.dot((HERO - shooter.global_position).normalized()) > 0.99, "§7 the line is on the player")
	# The player jumps 5 m aside: the line turns after him, 35° a second at most.
	_player.global_position = HERO + Vector3(5.0, 0.0, 0.0)
	await seconds(0.2)
	var turned := rad_to_deg(before.angle_to(shooter.aim_direction()))
	check(turned > 5.0 and turned <= 7.0 + 0.6, "§7 0.2 s: it turned %.1f°, no more than 7°" % turned)
	_end()
	return true


func test_running_across_the_line_gets_away() -> bool:
	_begin()
	var shooter := _shooter(HERO + Vector3(0.0, 0.0, -9.0))
	await physics_frames(2)
	while shooter.state != Shooter.State.AIM:
		await physics_frames(1)
		_hold_player()
	# Across the line at the player's speed through the aim and the burst.
	var speed := 7.0
	var x := 0.0
	while shooter.state == Shooter.State.AIM or shooter.state == Shooter.State.BURST:
		await physics_frames(1)
		x += speed / 60.0
		_player.global_position = HERO + Vector3(x, 0.0, 0.0)
	await seconds(1.0)
	check(_rivet_hits.size() <= 2, "§7 running across, the player is hit %d times of 6" % _rivet_hits.size())
	_end()
	return true


func test_rivets_fly_through_a_creep_in_the_way() -> bool:
	_begin()
	# A creep right on the line between the shooter and the player.
	var shooter := _shooter(HERO + Vector3(0.0, 0.0, -9.0))
	var creep := _creep(HERO + Vector3(0.0, 0.0, -5.0))
	await physics_frames(2)
	check(shooter.line_is_clear(shooter.muzzle_towards_target(), _player.global_position), "§7 a body is no cover from its aim")
	while shooter.state != Shooter.State.RELOAD:
		await physics_frames(1)
		_hold_player()
	await seconds(1.0)
	check(absf(shooter.global_position.x) < 0.5, "it did not step aside: x = %.2f" % shooter.global_position.x)
	check_near(creep.health.hp, 30.0, "§7 the rivets fly through the creep and do not hurt it")
	check_eq(_rivet_hits.size(), 6, "and hit the player behind it")
	_end()
	return true


func test_it_goes_round_an_obstacle_to_see_the_player() -> bool:
	# A block 6 m wide between them: no step aside clears it; the ring round the
	# player does (§7: it comes out to a clear line).
	_begin([Rect2(-3.0, 0.5, 6.0, 1.0)] as Array[Rect2])
	var shooter := _shooter(HERO + Vector3(0.0, 0.0, -9.0))
	await physics_frames(2)
	check(not shooter.line_is_clear(shooter.muzzle_towards_target(), _player.global_position), "control: the block hides the player")
	var aimed := false
	var clock := 0.0
	while clock < 6.0 and not aimed:
		await physics_frames(1)
		clock += 1.0 / 60.0
		_hold_player()
		aimed = shooter.state == Shooter.State.AIM
	check(aimed, "§7 it came out and aims within 6 s (%.1f s)" % clock)
	var distance := Enemy.flat_distance(shooter.global_position, HERO)
	check(distance >= 6.5 and distance <= 11.2, "within its band: %.2f m" % distance)
	check(shooter.line_is_clear(shooter.muzzle_towards_target(), _player.global_position), "with a clear line")
	_end()
	return true


func test_a_rivet_flies_through_enemies_and_stops_at_a_wall_or_an_obstacle() -> bool:
	_begin([Rect2(6.0, -1.0, 2.0, 2.0)] as Array[Rect2])
	var shooter := _shooter(HERO + Vector3(-12.0, 0.0, -9.0), false)
	var creep := _creep(Vector3(3.0, 0.0, 0.0))
	await physics_frames(2)
	# Along a line through a creep to an obstacle, the player hidden behind it.
	_player.global_position = Vector3(9.5, 0.0, 0.0)
	var exclude: Array[RID] = []
	add_node(Rivet.new().setup(shooter, Vector3(0.0, 1.25, 0.0), Vector3.RIGHT, 14.0, 5.0, exclude, null))
	await seconds(1.0)
	check_near(creep.health.hp, 30.0, "§7 through the creep, unhurt")
	check(_rivet_hits.is_empty(), "the obstacle stops it: the player behind it is not hit")
	check(_rivets().is_empty(), "stopped")
	_end()
	return true


func test_a_full_burst_kills_the_creep_in_the_hands() -> bool:
	_begin()
	var shooter := _shooter(HERO + Vector3(0.0, 0.0, -9.0))
	var held := _creep(HERO + Vector3(0.0, 0.0, -1.2))
	var shields: Array[HitInfo] = []
	var on_hit := func(enemy: Node3D, hit: HitInfo) -> void:
		if enemy == held:
			shields.append(hit)
	Events.enemy_hit.connect(on_hit)
	await physics_frames(3)
	while shooter.state != Shooter.State.AIM:
		await physics_frames(1)
		_hold_player()
	_player.set_aim_override(Vector3.FORWARD)
	var grab := _player.weapon_mount.get_node(^"Grab") as Grab
	grab.try_grab()
	await physics_frames(2)
	check(grab.is_holding(), "control: the creep is held")
	while shooter.state != Shooter.State.RELOAD:
		await physics_frames(1)
		_hold_player()
	await seconds(1.0)
	Events.enemy_hit.disconnect(on_hit)
	check(not is_instance_valid(held) or held.health.is_dead(), "§7 a full burst (30) kills the creep in the hands")
	check(not grab.is_holding(), "§2.7 and the hands are free")
	check(_rivet_hits.is_empty(), "the player was not hit")
	check(not shields.is_empty() and shields[0].tag == Rivet.SHIELD_TAG, "its rivets are the shield's, not friendly fire")
	_end()
	return true


func test_the_creep_held_is_a_living_shield() -> bool:
	_begin()
	var shooter := _shooter(HERO + Vector3(0.0, 0.0, -9.0))
	# An elite creep (60 hp): six rivets of 5 leave it alive.
	var held := CREEP_SCENE.instantiate() as Enemy
	held.setup(null, null)
	held.position = HERO + Vector3(0.0, 0.0, -1.2)
	held.make_elite()
	add_node(held)
	await physics_frames(3)
	# Taken once the shooter aims: a hold breaks after 3 s (rules §2.9).
	while shooter.state != Shooter.State.AIM:
		await physics_frames(1)
		_hold_player()
	_player.set_aim_override(Vector3.FORWARD)
	var grab := _player.weapon_mount.get_node(^"Grab") as Grab
	grab.try_grab()
	await physics_frames(2)
	check(grab.is_holding(), "control: the creep is held")
	var hp := held.health.hp
	while shooter.state != Shooter.State.RELOAD:
		await physics_frames(1)
		_hold_player()
	await seconds(1.0)
	check(_rivet_hits.is_empty(), "§7 the player holding a creep is not hit")
	check_near(held.health.hp, hp - 6.0 * 5.0, "the creep in his hands takes the six rivets")
	_end()
	return true


func test_the_dash_goes_through_a_rivet() -> bool:
	_begin()
	var shooter := _shooter(HERO + Vector3(0.0, 0.0, -9.0), false)
	await physics_frames(2)
	_player.set_aim_override(Vector3.FORWARD)
	Input.action_press(&"dash")
	await physics_frames(2)
	Input.action_release(&"dash")
	check(_player.is_dashing(), "control: the player dashes")
	var at := _player.global_position
	var exclude: Array[RID] = []
	var rivet := Rivet.new().setup(shooter, at + Vector3(0.0, 1.25, -2.0), Vector3.BACK, 14.0, 5.0, exclude, null)
	add_node(rivet)
	var hit := rivet.first_hit(at + Vector3(0.0, 1.25, -2.0), at + Vector3(0.0, 1.25, 2.0))
	var collider: Variant = hit.get("collider")
	check(not (collider is Hurtbox), "§7 the dash goes through the rivet")
	_end()
	return true


func test_it_reloads_behind_a_creep() -> bool:
	_begin()
	# A creep within 6 m of the shooter, off the line to the player.
	var shooter := _shooter(HERO + Vector3(-3.0, 0.0, -7.0))
	var cover := _creep(HERO + Vector3(1.0, 0.0, -5.0))
	await physics_frames(2)
	while shooter.state != Shooter.State.RELOAD:
		await physics_frames(1)
		_hold_player()
	check_near(shooter.reload_left(), 1.5, "§7 a reload of 1.5 s", 0.05)
	await seconds(1.3)
	var to_shooter := Enemy.flat(shooter.global_position) - HERO
	var to_cover := Enemy.flat(cover.global_position) - HERO
	check(to_shooter.normalized().dot(to_cover.normalized()) > 0.95, "§7 it hides behind the creep: the creep is between")
	check(to_shooter.length() > to_cover.length(), "behind, not in front")
	_end()
	return true


func test_rivets_fly_on_after_the_shooter_dies() -> bool:
	_begin()
	var shooter := _shooter(HERO + Vector3(0.0, 0.0, -9.0))
	await physics_frames(2)
	while _rivets().is_empty():
		await physics_frames(1)
		_hold_player()
	shooter.health.apply_hit(HitInfo.make(1000.0, HitInfo.KIND_MELEE))
	await seconds(1.0)
	check(not is_instance_valid(shooter), "control: the shooter is gone")
	check(_rivet_hits.size() >= 1, "its rivet still hits")
	if not _rivet_hits.is_empty():
		check_eq(RunLog.attack_of(_rivet_hits[0]), "shooter_rivet", "and is filed as the shooter's in the run log")
	_end()
	return true


func test_grabbed_it_drops_its_aim() -> bool:
	_begin()
	var shooter := _shooter(HERO + Vector3(0.0, 0.0, -2.0))
	await physics_frames(2)
	shooter._ready_in = 0.0
	shooter._fleeing = false
	shooter._enter(Shooter.State.AIM)
	_player.set_aim_override(Vector3.FORWARD)
	var grab := _player.weapon_mount.get_node(^"Grab") as Grab
	grab.try_grab()
	await physics_frames(2)
	check(grab.is_holding(), "control: held")
	check_eq(shooter.state, Shooter.State.MOVE, "§7 grabbed, it drops its aim")
	check(not shooter.telegraph.visible, "and its line")
	_end()
	return true
