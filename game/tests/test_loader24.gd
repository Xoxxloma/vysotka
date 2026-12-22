## Rules §8яв.1 (the author's task 24, D-075) with the lead's readings: the
## loader. Its aim 0.7 s (task 79.2; was 1) - the red strip follows the hero 0.4 s, then stands; the
## ram 10 m: the hero run into takes 30 and slides 6 m (a dash cancels it), the
## ram over there, unstunned; dodged into a wall - stunned 2 s and every hit ×2
## while it lasts; on the open floor (§8яв.3а) a skid, stunned 1 s, no ×2; its own
## on the strip untouched (task 110); a hazard on its line takes
## it; nearer than loader/thrust_from 2.5 m it lifts (§8як.15: its three attacks,
## test_loader_attacks28), no ram; the brute's armour (the drum's loop, the game's). The
## rams from further than loader/ram_from 6 m (§8як.15).
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const LOADER_SCENE := preload("res://enemies/loader.tscn")
const SOURCE := &"test_loader24"
const LADDER := preload("res://drum/psychosis_ladder.gd")
const LoopDrum := preload("res://tests/stubs/loop_drum.gd")

var _arena: Arena
var _player: Player


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## A room of `size` (its middle at the origin), the hero at `hero`.
func _begin(hero: Vector3, size: Vector2 = Vector2(24.0, 30.0), barrels: PackedVector2Array = PackedVector2Array()) -> void:
	_knob(&"player/hurt_invuln", 0.0)
	var layout := RoomLayout.new()
	layout.id = &"loader_room"
	layout.size = size
	layout.player_spawn = Vector2(hero.x, hero.z)
	layout.barrels = barrels
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = hero
	add_node(_player)


func _loader(at: Vector3) -> Loader:
	var loader := LOADER_SCENE.instantiate() as Loader
	loader.setup(_player, _arena.nav)
	loader.position = at
	add_node(loader)
	return loader


func _until(condition: Callable, limit: float) -> bool:
	var waited := 0.0
	while not condition.call() and waited < limit:
		await physics_frames(1)
		waited += 1.0 / 60.0
	return condition.call()


func test_the_numbers_are_the_rules() -> bool:
	var numbers := {
		&"loader/aim": 0.7, &"loader/aim_track": 0.4, &"loader/ram_length": 10.0, &"loader/damage": 30.0,
		&"loader/knock_m": 6.0, &"loader/stun": 2.0, &"loader/stun_taken": 2.0, &"loader/ram_from": 6.0,
		&"loader/recover": 0.8, &"loader/cooldown": 2.5, &"loader/skid": 1.0,
	}
	for key: StringName in numbers:
		check_near(Loader.TUNING_OWN[key], float(numbers[key]), "§8яв.1 %s" % key)
	check_near(Loader.TUNING_OWN[&"loader/hp"], Brute.TUNING[&"brute/hp"], "§8яв.1 health as the brute's")
	return true


func test_the_ram_runs_into_the_hero_30_and_6_m_the_ram_over_unstunned() -> bool:
	_begin(Vector3(0.0, 0.0, -2.0))
	var loader := _loader(Vector3(0.0, 0.0, 5.0))
	check(await _until(func() -> bool: return loader.state == Brute.State.CHARGE_WINDUP, 3.0), "control: it aims")
	var hp := _player.health.hp
	var stood := Enemy.flat(_player.global_position)
	check(await _until(func() -> bool: return loader.rams_hit > 0, 3.0), "§8яв.1 the ram runs into him")
	check_near(hp - _player.health.hp, 30.0, "§8яв.1 30", 0.01)
	await seconds(1.2)
	var slid := Enemy.flat(_player.global_position).distance_to(stood)
	check(slid > 5.0 and slid < 7.0, "§8яв.1 thrown 6 m: %.2f" % slid)
	check(loader.rams_crashed == 0 and loader.rams_skidded == 0, "the ram over on him")
	check(not loader.is_open(), "the lead's 2: unstunned, not open")
	return true


func test_the_strip_follows_him_0_4_s_then_stands() -> bool:
	_begin(Vector3(0.0, 0.0, -4.0))
	var loader := _loader(Vector3(0.0, 0.0, 4.0))
	check(await _until(func() -> bool: return loader.state == Brute.State.CHARGE_WINDUP, 3.0), "control: it aims")
	await seconds(0.2)
	_player.teleport(Vector3(3.0, 0.0, -4.0))
	await physics_frames(2)
	check(loader.charge_direction().x > 0.2, "§8яв.1 the strip follows him in its first 0.4 s: %s" % loader.charge_direction())
	await _until(func() -> bool: return loader.aimed() > 0.45, 1.0)
	var fixed := loader.charge_direction()
	_player.teleport(Vector3(-3.0, 0.0, -4.0))
	await physics_frames(3)
	check(loader.state != Brute.State.CHARGE_WINDUP or loader.charge_direction().is_equal_approx(fixed), "§8яв.1 after 0.7 s it stands: %s, was %s" % [loader.charge_direction(), fixed])
	return true


func test_dodged_into_a_wall_stunned_2_s_hits_x2() -> bool:
	_begin(Vector3(0.0, 0.0, -11.0))
	# (§8як.15: further than 6 m - the ram; its 10 m reach the wall.)
	var loader := _loader(Vector3(0.0, 0.0, -4.5))
	check(await _until(func() -> bool: return loader.state == Brute.State.CHARGE_WINDUP, 3.0), "control: it aims")
	await _until(func() -> bool: return loader.aimed() > 0.45, 1.0)
	_player.teleport(Vector3(5.0, 0.0, -11.0))
	check(await _until(func() -> bool: return loader.rams_crashed > 0, 3.0), "§8яв.1 dodged: into the wall")
	check(loader.is_stunned() and loader.is_open(), "stunned, open")
	var hp := loader.health.hp
	loader.hurtbox.take_hit(HitInfo.make(10.0, HitInfo.KIND_MELEE, _player))
	check_near(hp - loader.health.hp, 20.0, "§8яв.1 ×2 on it", 0.01)
	await seconds(1.6)
	check(loader.is_stunned(), "§8яв.1 about 2 s")
	await seconds(0.6)
	check(not loader.is_open(), "then over")
	# From behind: past its front armour (the brute's, the loop's).
	_player.teleport(loader.global_position - loader.facing * 2.0)
	await seconds(0.05)
	hp = loader.health.hp
	loader.hurtbox.take_hit(HitInfo.make(10.0, HitInfo.KIND_MELEE, _player))
	check_near(hp - loader.health.hp, 10.0, "×1 again", 0.01)
	return true


func test_dodged_on_the_open_floor_a_skid_1_s_no_x2() -> bool:
	_begin(Vector3(0.0, 0.0, 2.0), Vector2(24.0, 44.0))
	# (§8як.15: further than 6 m - the ram.)
	var loader := _loader(Vector3(0.0, 0.0, 9.0))
	check(await _until(func() -> bool: return loader.state == Brute.State.CHARGE_WINDUP, 3.0), "control: it aims")
	await _until(func() -> bool: return loader.aimed() > 0.45, 1.0)
	_player.teleport(Vector3(6.0, 0.0, 2.0))
	check(await _until(func() -> bool: return loader.rams_skidded > 0, 3.0), "the lead's 1: its 10 m run out in the open")
	check(loader.rams_crashed == 0, "no wall")
	check(absf(loader.global_position.z - (9.0 - 10.0)) < 1.0, "§8яв.1 about 10 m: z %.2f" % loader.global_position.z)
	check(loader.is_stunned() and not loader.is_open(), "§8яв.3а a skid: stunned, its back open, no ×2")
	var hp := loader.health.hp
	loader.hurtbox.take_hit(HitInfo.make(10.0, HitInfo.KIND_MELEE, _player))
	check_near(hp - loader.health.hp, 10.0, "§8яв.3а ×1", 0.01)
	await seconds(1.1)
	check(not loader.is_stunned(), "§8яв.3а 1 s")
	return true


func test_a_dash_cancels_the_throw() -> bool:
	_begin(Vector3(0.0, 0.0, -2.0))
	var loader := _loader(Vector3(0.0, 0.0, 5.0))
	check(await _until(func() -> bool: return loader.state == Brute.State.CHARGE_WINDUP, 3.0), "control: it aims")
	var stood := Enemy.flat(_player.global_position)
	check(await _until(func() -> bool: return loader.rams_hit > 0, 3.0), "control: run into")
	var thrown := Enemy.flat(_player.velocity)
	check(thrown.length() > 20.0, "control: thrown fast: %.1f" % thrown.length())
	var across := thrown.normalized().cross(Vector3.UP)
	_player.dash_toward(across)
	await seconds(1.2)
	var along := (Enemy.flat(_player.global_position) - stood).dot(thrown.normalized())
	check(along < 3.0, "§8яв.3а a dash cancels the 6 m: %.2f along it" % along)
	return true


## Task 110 (the author: «убрать френдли файер у крипов»): its ram passes its own on the
## strip unhurt and leaves them standing.
func test_its_ram_spares_its_own_on_the_strip() -> bool:
	_knob(&"creep/hp", 500.0)
	_begin(Vector3(0.0, 0.0, -6.0))
	var creep := (load("res://enemies/creep.tscn") as PackedScene).instantiate() as Enemy
	creep.setup(null, _arena.nav)
	creep.position = Vector3(0.0, 0.0, 0.0)
	add_node(creep)
	var loader := _loader(Vector3(0.0, 0.0, 4.0))
	check(await _until(func() -> bool: return loader.state == Brute.State.CHARGE_WINDUP, 3.0), "control: it aims")
	creep.global_position = Vector3(0.0, 0.0, 1.0)
	var hp := creep.health.hp
	check(await _until(func() -> bool: return loader.state != Brute.State.CHARGE_WINDUP and loader.state != Brute.State.CHARGE, 3.0), "control: its ram over")
	check_near(creep.health.hp, hp, "task 110: its own on the strip unhurt", 0.01)
	check(not creep.is_stunned(), "and not knocked down")
	return true


func test_a_hazard_on_its_line_takes_it_the_ram_over() -> bool:
	_begin(Vector3(0.0, 0.0, -4.0), Vector2(24.0, 30.0), PackedVector2Array([Vector2(0.0, 1.0)]))
	await physics_frames(2)
	var barrel: EnvTarget = null
	for target in EnvTargets.targets(_arena):
		if target.kind == EnvTarget.KIND_BARREL:
			barrel = target
	check(barrel != null, "control: the barrel")
	var loader := _loader(Vector3(barrel.global_position.x if barrel != null else 0.0, 0.0, 6.0))
	_player.teleport(Vector3(loader.global_position.x, 0.0, -4.0))
	check(await _until(func() -> bool: return loader.state == Brute.State.CHARGE_WINDUP, 3.0), "control: it aims")
	await _until(func() -> bool: return loader.aimed() > 0.45, 1.0)
	var hp := loader.health.hp
	_player.teleport(Vector3(loader.global_position.x + 6.0, 0.0, -4.0))
	check(await _until(func() -> bool: return loader.hazards_met > 0, 3.0), "the lead's 4: the hazard on its line takes it")
	check(loader.health.hp < hp, "its harm, as a knocked enemy's: %.1f -> %.1f" % [hp, loader.health.hp])
	check(loader.state != Brute.State.CHARGE and loader.is_stunned(), "the ram over there, stunned")
	return true


func test_nearer_than_2_5_m_it_lifts_no_ram() -> bool:
	_begin(Vector3(0.0, 0.0, 0.0))
	var loader := _loader(Vector3(0.0, 0.0, 1.8))
	var lifted := false
	for i in 120:
		await physics_frames(1)
		check(not loader.is_charging(), "§8як.15 no ram from 1.8 m")
		if loader.state == Brute.State.GRAB_WINDUP:
			lifted = true
			break
	check(lifted, "§8як.15 nearer than 2.5 m: the lift")
	return true


## Task 31 (game-developer-3's find): its target taken from it mid-lift - it goes
## idle and lets him go on the floor, not left hanging over it (1.2-2.5 m up).
func test_its_target_lost_in_the_lift_lets_him_down() -> bool:
	_begin(Vector3(0.0, 0.0, 0.0))
	var loader := _loader(Vector3(0.0, 0.0, 1.8))
	var hp := _player.health.hp
	check(await _until(func() -> bool: return loader.state == Brute.State.GRAB_HOLD, 3.0), "control: lifted")
	await seconds(0.2)
	check(_player.is_seized() and _player.global_position.y > 0.1, "control: off the floor in its forks")
	loader.target = null
	await physics_frames(2)
	check(loader.state == Brute.State.IDLE, "no target: idle")
	check(loader.held() == null, "holding no one")
	check(not _player.is_seized(), "he is let go")
	check_near(_player.global_position.y, 0.0, "on the floor", 0.01)
	check_near(_player.health.hp, hp, "unhurt", 0.01)
	await seconds(0.6)
	check_near(_player.global_position.y, 0.0, "and stays on it", 0.05)
	return true


## 31.12c (the critic's T0 on 0e899af: the hero outside t2_small_shop's east
## wall): a lift with the loader's back to a wall - its toss point beyond the
## wall - lands him on the room's floor, and carries him over it all the way: the
## loader down mid-carry, he is let go inside the room.
func test_a_lift_at_a_wall_lands_him_in_the_room() -> bool:
	await _lift_at_the_wall(-1.0)
	return true


func test_the_loader_down_mid_lift_at_a_wall_lets_him_go_in_the_room() -> bool:
	await _lift_at_the_wall(0.7)
	return true


## The loader 1.8 m east of the hero, its back to the east wall 2.2 m off: the
## lift; `kill_at` >= 0 - the loader killed at that share of the hold.
func _lift_at_the_wall(kill_at: float) -> void:
	_begin(Vector3(8.0, 0.0, 0.0))
	var loader := _loader(Vector3(9.8, 0.0, 0.0))
	var inside := _arena.layout.size.x * 0.5
	check(await _until(func() -> bool: return loader.state == Brute.State.GRAB_HOLD, 3.0), "control: lifted with its back to the east wall")
	var toss: Vector3 = loader.call(&"_toss_point")
	check(absf(toss.x) < inside, "31.12c the toss point on the floor: %.2f (the wall at %.1f)" % [toss.x, inside])
	var hold := Tuning.f(&"loader/lift_hold", 0.5)
	if kill_at >= 0.0:
		await seconds(hold * kill_at)
		check(_player.is_seized(), "control: still carried")
		loader.health.apply_hit(HitInfo.make(99999.0, HitInfo.KIND_AREA))
	await seconds(hold + 0.3)
	check(not _player.is_seized(), "control: let go")
	var label := "killed at %d %%" % roundi(kill_at * 100.0) if kill_at >= 0.0 else "thrown"
	check(absf(_player.global_position.x) < inside and absf(_player.global_position.z) < _arena.layout.size.y * 0.5, "31.12c %s: inside the room at %s" % [label, _player.global_position.snappedf(0.01)])


## Rules §7, §8яу.39: the elite and «Злые» scale the loader's own blows (Loader.deals); its body
## brushing the hero beside its forks (the brute's brute/charge_damage) strikes as a plain loader's.
func test_its_body_beside_the_forks_strikes_an_elite_s_as_a_plain_one_s_angry_too() -> bool:
	_knob(&"psychosis/ladder", 1.0)  # The game's ladder: this file's legacy pins hold it off.
	_begin(Vector3(0.0, 0.0, -2.0))
	var holder := Node.new()
	add_node(holder)
	var rig := Stage.add_drum(holder, _player)
	LoopDrum.start(rig.drum)
	rig.drum.set_psychosis_total(LADDER.threshold(LADDER.SWAP) + 5.0)
	var loader := LOADER_SCENE.instantiate() as Loader
	loader.make_elite()
	loader.setup(_player, _arena.nav)
	loader.position = Vector3(0.0, 0.0, 5.0)
	add_node(loader)
	await physics_frames(2)
	check_eq(LADDER.now(), LADDER.SWAP, "control: «Злые» on")
	var forks := Tuning.f(&"loader/damage", Loader.TUNING_OWN[&"loader/damage"])
	check(loader.tune(&"loader/damage") > forks * 1.4, "control: its forks the elite's and «Злые»: %.1f" % loader.tune(&"loader/damage"))
	check(await _until(func() -> bool: return loader.state == Brute.State.CHARGE_WINDUP, 3.0), "control: it aims")
	await _until(func() -> bool: return loader.aimed() > 0.45, 1.0)
	# Beside its body, just behind its middle: out of the forks' box (it reaches his capsule) and their
	# body's circle (his middle), in the brute's wider circle (his middle).
	var reach := ((_player.hurtbox.get_child(0) as CollisionShape3D).shape as CapsuleShape3D).radius
	var inner := loader.body_radius + Loader.FORK_BODY_MARGIN
	var ahead := loader.charge_direction()
	_player.teleport(Enemy.flat(loader.global_position) + ahead.cross(Vector3.UP) * (inner + 0.1) - ahead * (reach + 0.05))
	var hp := _player.health.hp
	check(await _until(func() -> bool: return loader.state == Brute.State.CHARGE, 1.0), "control: it rams")
	check(await _until(func() -> bool: return _player.health.hp < hp or loader.state != Brute.State.CHARGE, 1.0), "control: struck or its ram over")
	check_eq(loader.rams_hit, 0, "control: the forks missed him")
	var body := Tuning.f(&"brute/charge_damage", Brute.TUNING[&"brute/charge_damage"])
	check_near(hp - _player.health.hp, body, "the lead's 2: its body strikes as a plain loader's", 0.01)
	return true


func test_the_brute_s_front_armour_in_the_loop() -> bool:
	_begin(Vector3(0.0, 0.0, -6.0))
	var loader := _loader(Vector3(0.0, 0.0, 6.0))
	await physics_frames(2)
	check(loader.armor() != null, "§8яв.1 the brute's armour (BruteArmor) in the drum's loop")
	return true
