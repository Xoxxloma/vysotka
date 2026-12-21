## The shooter's fire bottle and its covers (rules §7, D-040, task 3): it takes
## turns between a burst of rivets and the bottle (`shooter/attack_mode` 1;
## 0 rivets only, 2 the bottle only); the bottle: a windup of 0.6 s with a short
## aim line, then a throw along an arc at where the hero stands or will be in
## 0.5 s, a circle of 1.5 m on the floor, 1 s of flight, 10 in the circle on
## landing and a puddle of fire for 5 s, 4 every 0.5 s to the hero in it; its own
## and the shooter itself spared (task 110, `enemy/friendly_fire` 0). It keeps
## behind the covers and falls back to the next one when the
## hero comes nearer than 5 m. Numbers are the rules', not the code's.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const SHOOTER_SCENE := preload("res://enemies/shooter.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const SOURCE := &"test_shooter_bottle"
const RULES: Dictionary[StringName, float] = {
	&"shooter/attack_mode": 1.0,
	&"shooter/bottle_windup": 0.6,
	&"shooter/bottle_lead": 0.5,
	&"shooter/bottle_radius": 1.5,
	&"shooter/bottle_flight": 1.0,
	&"shooter/bottle_damage": 10.0,
	&"shooter/puddle_sec": 5.0,
	&"shooter/puddle_damage": 4.0,
	&"shooter/puddle_tick": 0.5,
}
const HERO := Vector3(0.0, 0.0, 6.0)

var _arena: Arena
var _player: Player


func _begin(obstacles: Array[Rect2] = [], mode: float = 2.0) -> void:
	Tuning.remove_modifiers(SOURCE)
	Tuning.add_modifier(SOURCE, &"player/hurt_invuln", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"shooter/attack_mode", Tuning.Op.SET, mode)
	var layout := RoomLayout.new()
	layout.id = &"bottle_room"
	layout.size = Vector2(30.0, 24.0)
	layout.player_spawn = Vector2(HERO.x, HERO.z)
	layout.obstacles = obstacles
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = HERO
	add_node(_player)


func _end() -> void:
	Tuning.remove_modifiers(SOURCE)


func _shooter(at: Vector3, target: Node3D = null) -> Shooter:
	var shooter := SHOOTER_SCENE.instantiate() as Shooter
	shooter.setup(target if target != null else _player, _arena.nav)
	shooter.position = at
	add_node(shooter)
	return shooter


func _creep(at: Vector3) -> Enemy:
	var creep := CREEP_SCENE.instantiate() as Enemy
	creep.setup(null, null)
	creep.position = at
	add_node(creep)
	return creep


func _bottles() -> Array[Node]:
	return tree.get_nodes_in_group(FireBottle.GROUP)


func _puddles() -> Array[Node]:
	return tree.get_nodes_in_group(FirePuddle.GROUP)


func test_the_numbers_are_the_rules() -> bool:
	for key: StringName in RULES:
		check_near(Shooter.TUNING[key], RULES[key], "%s (§7, D-040)" % key)
	return true


func test_the_bottle_winds_up_0_6_s_with_a_short_line_then_flies_1_s() -> bool:
	_begin()
	var shooter := _shooter(Vector3(0.0, 0.0, -3.0))
	var waited := 0.0
	while not shooter.is_winding_up() and waited < 3.0:
		await physics_frames(1)
		waited += 1.0 / 60.0
	check(shooter.is_winding_up(), "control: mode 2, it winds up the bottle")
	check(shooter.telegraph.visible, "§7 a short aim line on the floor")
	var line := shooter.telegraph.get_aabb()
	check(maxf(line.size.x, line.size.z) < 3.0, "§7 a short one: %.1f m" % maxf(line.size.x, line.size.z))
	var started := waited
	while shooter.is_winding_up() and waited - started < 2.0:
		await physics_frames(1)
		waited += 1.0 / 60.0
	check_near(waited - started, 0.6, "§7 the windup is 0.6 s", 0.05)
	check_eq(_bottles().size(), 1, "§7 then the bottle flies")
	if _bottles().size() == 1:
		var bottle := _bottles()[0] as FireBottle
		check_near(bottle.time_left(), 1.0, "§7 for 1 s", 0.05)
		check_near(bottle.radius, 1.5, "§7 its circle is 1.5 m", 0.001)
		check(Vector2(bottle.landing.x, bottle.landing.z).distance_to(Vector2(HERO.x, HERO.z)) < 0.3, "§7 at where the hero stands (still)")
		var mark := bottle.get_node(^"Mark") as Telegraph
		check(mark.visible, "§7 its circle on the floor while it flies")
	_end()
	return true


func test_the_bottle_leads_a_moving_target_by_0_5_s() -> bool:
	_begin()
	var runner := CharacterBody3D.new()
	runner.position = Vector3(-4.0, 0.0, 6.0)
	add_node(runner)
	var shooter := _shooter(Vector3(0.0, 0.0, -3.0), runner)
	await physics_frames(2)
	runner.velocity = Vector3(4.0, 0.0, 0.0)
	var aim := shooter.bottle_target()
	check(aim.is_equal_approx(Vector3(-2.0, 0.0, 6.0)), "§7 at where it will be in 0.5 s: %s" % aim)
	runner.velocity = Vector3.ZERO
	check(shooter.bottle_target().is_equal_approx(Vector3(-4.0, 0.0, 6.0)), "standing: where it stands")
	runner.position = Vector3(14.8, 0.0, 6.0)
	runner.velocity = Vector3(8.0, 0.0, 0.0)
	await physics_frames(1)
	check(shooter.bottle_target().x <= 14.5 + 0.001, "never past the wall: %s" % shooter.bottle_target())
	_end()
	return true


func test_landing_10_in_the_circle_then_fire_5_s_4_every_0_5_s_to_the_hero() -> bool:
	_begin()
	Tuning.add_modifier(SOURCE, &"creep/hp", Tuning.Op.SET, 500.0)
	var shooter := _shooter(Vector3(0.0, 0.0, -3.0))
	shooter.stun(30.0)
	var in_it := _creep(HERO + Vector3(1.0, 0.0, 0.0))
	var outside := _creep(HERO + Vector3(-2.3, 0.0, 0.0))
	await physics_frames(2)
	in_it.stun(30.0)
	outside.stun(30.0)
	var hp := _player.health.hp
	var bottle := FireBottle.new().setup(
		shooter, Vector3(0.0, 1.4, -3.0), HERO, shooter.blast_outline(HERO, 1.5), 1.5, 1.0, Rect2(), FirePuddle.room_of(shooter)
	)
	shooter.get_parent().add_child(bottle)
	await seconds(0.95)
	check_near(_player.health.hp, hp, "nothing before it lands", 0.01)
	await seconds(0.1)
	check_near(hp - _player.health.hp, 10.0, "§7 10 to the hero in the circle on landing", 0.01)
	check_near(in_it.health.hp, in_it.health.max_hp, "task 110: not to an enemy in it", 0.01)
	check_near(outside.health.hp, outside.health.max_hp, "nor to one 2.3 m off", 0.01)
	check_eq(_puddles().size(), 1, "§7 a puddle of fire is left")
	await seconds(5.1)
	check_near(hp - _player.health.hp, 10.0 + 40.0, "§7 then 4 every 0.5 s for 5 s", 0.01)
	check_near(in_it.health.hp, in_it.health.max_hp, "task 110: the fire burns no enemy in it", 0.01)
	check(_puddles().is_empty(), "§7 the fire is out after 5 s")
	_end()
	return true


## Task 110 (the author: «убрать френдли файер у крипов»): its own fire spares it.
func test_its_own_fire_spares_the_shooter() -> bool:
	_begin()
	var shooter := _shooter(Vector3(4.0, 0.0, 0.0))
	await physics_frames(2)
	shooter.stun(30.0)
	var at := Vector3(4.0, 0.0, 0.0)
	var puddle := FirePuddle.new().setup(shooter, at, shooter.blast_outline(at, 1.5), 1.5, FirePuddle.room_of(shooter))
	shooter.get_parent().add_child(puddle)
	await seconds(1.05)
	check(puddle.covers(at), "control: it stands in its fire")
	check_near(shooter.health.hp, shooter.health.max_hp, "task 110: its own fire burns it no more", 0.01)
	_end()
	return true


func test_mode_1_takes_turns_rivets_first() -> bool:
	_begin([], 1.0)
	var shooter := _shooter(Vector3(0.0, 0.0, -3.0))
	var seen: Array[String] = []
	var waited := 0.0
	var last := Shooter.State.MOVE
	while seen.size() < 3 and waited < 15.0:
		await physics_frames(1)
		waited += 1.0 / 60.0
		_player.global_position = HERO
		if shooter.state != last:
			last = shooter.state
			if last == Shooter.State.AIM:
				seen.append("rivets")
			elif last == Shooter.State.WINDUP:
				seen.append("bottle")
	check_eq(seen, ["rivets", "bottle", "rivets"] as Array[String], "§7 mode 1: rivets, the bottle, rivets")
	_end()
	_begin([], 0.0)
	shooter = _shooter(Vector3(0.0, 0.0, -3.0))
	var bottles := 0
	waited = 0.0
	while waited < 9.0:
		await physics_frames(1)
		waited += 1.0 / 60.0
		_player.global_position = HERO
		if shooter.is_winding_up():
			bottles += 1
	check_eq(bottles, 0, "mode 0: rivets only")
	_end()
	return true


func test_it_keeps_behind_a_cover_and_falls_back_when_the_hero_comes() -> bool:
	# A block between the hero (0, 6) and the far side; another one off to the left.
	_begin([Rect2(-1.0, -1.0, 2.0, 2.0), Rect2(-7.0, -4.0, 2.0, 2.0)] as Array[Rect2], 2.0)
	# §8яз: a creep far off is its company - the room's last keeps no cover.
	_creep(Vector3(13.0, 0.0, 10.0))
	var shooter := _shooter(Vector3(4.0, 0.0, -4.0))
	var waited := 0.0
	while waited < 4.0:
		await physics_frames(1)
		waited += 1.0 / 60.0
		_player.global_position = HERO
	var spot := shooter.cover()
	check(spot != Vector3.INF, "control: it found a cover")
	check(Shooter.flat_distance(shooter.global_position, Vector3(0.0, 0.0, -1.8)) < 0.6, "§7 it stands behind the block, seen from the hero: %s" % shooter.global_position)
	check(not shooter.line_is_clear(HERO + Vector3(0.0, 1.0, 0.0), shooter.global_position + Vector3(0.0, 1.0, 0.0)), "the block is between them")
	# The hero comes round the block, 3 m from it: it falls back to the other cover.
	_player.global_position = Vector3(1.5, 0.0, -3.0)
	waited = 0.0
	while waited < 4.0:
		await physics_frames(1)
		waited += 1.0 / 60.0
		_player.global_position = Vector3(1.5, 0.0, -3.0)
	var away := Shooter.flat_distance(shooter.global_position, _player.global_position)
	check(away >= 5.0, "§7 nearer than 5 m, it falls back: %.1f m" % away)
	check(shooter.cover() != Vector3.INF and Shooter.flat_distance(shooter.cover(), Vector3(-7.8, 0.0, -3.0)) < 0.5, "to the next cover, behind the other block: %s" % shooter.cover())
	_end()
	return true


func test_the_log_names_the_bottle_and_its_fire_even_after_the_shooter() -> bool:
	var bottle := HitInfo.make(10.0, HitInfo.KIND_AREA, null, Vector3.ZERO, 0.0, FireBottle.BOTTLE_TAG)
	var fire := HitInfo.make(4.0, HitInfo.KIND_AREA, null, Vector3.ZERO, 0.0, FirePuddle.FIRE_TAG)
	check_eq(RunLog.attack_of(bottle), "shooter_bottle", "the bottle is the shooter's, it gone too")
	check_eq(RunLog.attack_of(fire), "shooter_fire", "and so is its fire")
	check(RunLog.ATTACKS.has("shooter_bottle") and RunLog.ATTACKS.has("shooter_fire"), "both counted in every room")
	return true
