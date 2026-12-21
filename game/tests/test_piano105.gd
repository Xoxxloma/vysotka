## Task 105.6 (docs/tasks/84_tier4_palace.md 84.1: «Бросок короткий, 2 м. Крышка-пасть
## кусает всё перед ним» - the hero only since the author's 21.12;
## «Спереди броня, как у громилы; сбоку и сзади открыт»;
## the critic's plan .logs/critic/t105/plan.md §2.2, slice 105.6; the author, 21.12: «убрать
## френдли файер у крипов, не один раз писал!!»): Рояль - its armour in front holds the
## fists, from its side they land, a shot of the drum breaks it; its bite (a half-circle
## before it, 0.8 s of red, a lunge of 2 m) hits the hero, never an enemy before it; it turns
## at 90°/s, so it is gone round; an elite bites twice; its body wide - it comes by wide
## ways only.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const SCENE := preload("res://enemies/piano.tscn")
const DUMMY_SCENE := preload("res://enemies/dummy.tscn")
const PIANO := preload("res://enemies/piano.gd")
const SOURCE := &"test_piano105"
const FRAME := 1.0 / 60.0
## The plan's numbers (§2.2).
const PLAN: Dictionary[StringName, float] = {
	&"piano/hp": 150.0, &"piano/bite_damage": 26.0, &"piano/bite_windup": 0.8,
	&"piano/bite_reach": 2.2, &"piano/bite_deg": 120.0, &"piano/cooldown": 2.5,
	&"piano/lunge_m": 2.0, &"piano/speed": 3.0, &"piano/turn_deg": 90.0,
	&"piano/elite_bites": 2.0,
}
## A blow by area winds up no shorter (§7а.2).
const AREA_FLOOR := 0.5

var _arena: Arena
var _player: Player


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super.cleanup()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


func _begin(hero: Vector3) -> void:
	Tuning.remove_modifiers(SOURCE)
	_knob(&"player/hurt_invuln", 0.0)
	_knob(&"player/max_hp", 100000.0)
	var layout := RoomLayout.new()
	layout.id = &"piano105_room"
	layout.size = Vector2(24.0, 24.0)
	layout.player_spawn = Vector2(hero.x, hero.z)
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = hero
	add_node(_player)


## A piano at the middle looking along -Z (Enemy.facing's default).
func _piano(elite: bool = false) -> Brute:
	var piano := SCENE.instantiate() as Brute
	if elite:
		piano.make_elite()
	piano.setup(_player, _arena.nav)
	piano.position = Vector3.ZERO
	add_node(piano)
	return piano


func _dummy(at: Vector3) -> Enemy:
	var dummy := DUMMY_SCENE.instantiate() as Enemy
	dummy.set(&"respawn", false)
	dummy.position = at
	add_node(dummy)
	return dummy


func _until(condition: Callable, limit: float) -> float:
	var waited := 0.0
	while not condition.call() and waited < limit:
		await physics_frames(1)
		waited += FRAME
	return waited


## A thing a blow comes from, at `at`.
func _source(at: Vector3) -> Node3D:
	var node := Node3D.new()
	node.position = at
	add_node(node)
	return node


func _punch(piano: Enemy, from: Node3D) -> HitInfo:
	return HitInfo.make(10.0, HitInfo.KIND_MELEE, from, Enemy.flat(piano.global_position - from.global_position).normalized(), 4.0)


func test_its_numbers_are_the_plans() -> bool:
	for key: StringName in PLAN:
		check(PIANO.TUNING_OWN.has(key), "%s is its knob" % key)
		check_near(float(PIANO.TUNING_OWN.get(key, -1.0)), PLAN[key], "%s: the plan's %s" % [key, PLAN[key]])
	check(PIANO.TUNING_OWN[&"piano/bite_windup"] >= AREA_FLOOR and PIANO.TUNING_OWN[&"piano/elite_rebite"] >= AREA_FLOOR, "§7а.2: no bite winds up under 0.5 s")
	check(PIANO.TUNING_OWN[&"piano/lunge_m"] < PIANO.TUNING_OWN[&"piano/bite_reach"], "its lunge never carries its body past the red it showed")
	_begin(Vector3(0.0, 0.0, -10.0))
	var piano := _piano()
	await physics_frames(1)
	check_near(piano.health.max_hp, PLAN[&"piano/hp"], "its health")
	check_eq(piano.role, PIANO.ROLE, "its role")
	return true


func test_its_armour_holds_in_front_its_side_is_open_a_shot_breaks_it() -> bool:
	_begin(Vector3(0.0, 0.0, -10.0))
	_knob(&"piano/speed", 0.0)
	var piano := _piano()
	await physics_frames(2)
	var armour: EliteShield = piano.call(&"armour")
	check(armour != null and armour.is_intact(), "armoured in front from the start")
	var hp := piano.health.hp
	piano.hurtbox.take_hit(_punch(piano, _source(Vector3(0.0, 0.0, -2.0))))
	check_near(piano.health.hp, hp, "a punch from the front deals nothing")
	piano.hurtbox.take_hit(_punch(piano, _source(Vector3(2.0, 0.0, 0.0))))
	check(piano.health.hp < hp, "from its side it lands")
	hp = piano.health.hp
	piano.hurtbox.take_hit(_punch(piano, _source(Vector3(0.0, 0.0, 2.0))))
	check(piano.health.hp < hp, "from its back it lands")
	check(armour != null and armour.is_intact(), "and its armour holds (no elite's shield: it is the piano)")
	piano.hurtbox.take_hit(HitInfo.make(5.0, HitInfo.KIND_DRUM, _player, Vector3.FORWARD, 0.0))
	check(armour != null and not armour.is_intact(), "a shot of the drum breaks it")
	hp = piano.health.hp
	piano.hurtbox.take_hit(_punch(piano, _source(Vector3(0.0, 0.0, -2.0))))
	check(piano.health.hp < hp, "then a punch from the front lands")
	return true


func test_its_bite_hits_the_hero_never_an_enemy_before_it() -> bool:
	# The hero 50° off its front, 3 m: in its half-circle; the lunge passes him by.
	var hero := Vector3(sin(deg_to_rad(50.0)) * 3.0, 0.0, -cos(deg_to_rad(50.0)) * 3.0)
	_begin(hero)
	# Whatever the global switch says: its bite never hurts its own.
	_knob(&"enemy/friendly_fire", 1.0)
	var before := _dummy(Vector3(-1.6, 0.0, -2.0))
	var piano := _piano()
	await _until(func() -> bool: return piano.call(&"is_biting"), 1.0)
	check(piano.call(&"is_biting"), "control: the hero in its half-circle - the lid opens")
	check(piano.telegraph.visible, "its half-circle red on the floor")
	var from := Enemy.flat(piano.global_position)
	var hero_hp := _player.health.hp
	var before_hp := before.health.hp
	var waited := await _until(func() -> bool: return int(piano.get(&"bites")) > 0, 2.0)
	var windup := PLAN[&"piano/bite_windup"] + float(PIANO.TUNING_OWN[&"piano/lunge_sec"])
	check_near(waited, windup, "it bites 0.8 s of red and its lunge after it began", 3.0 * FRAME)
	check(_player.health.hp < hero_hp, "the hero bitten")
	check_near(before.health.hp, before_hp, "an enemy in its half-circle not bitten (the author: no friendly fire)")
	var lunged := Enemy.flat_distance(piano.global_position, from)
	check(lunged > 1.6 and lunged <= PLAN[&"piano/lunge_m"] + 0.1, "it threw itself ~2 m: %.2f" % lunged)
	return true


func test_the_hero_behind_it_it_turns_at_90_a_second() -> bool:
	_begin(Vector3(0.0, 0.0, 2.5))
	var piano := _piano()
	await physics_frames(1)
	var start := piano.facing
	await _until(func() -> bool: return false, 0.5)
	var turned := rad_to_deg(start.angle_to(piano.facing))
	check_near(turned, PLAN[&"piano/turn_deg"] * 0.5, "half a second: 45°, %.1f" % turned, 6.0)
	check(not piano.call(&"is_biting"), "him behind it no bite yet")
	# 180° less its half-circle's 60°: no sooner than 120° / 90°/s.
	var more := await _until(func() -> bool: return piano.call(&"is_biting"), 2.0)
	var waited := more + 0.5
	check(waited >= 1.2, "it bites only once its front came round to him: %.2f s" % waited)
	return true


func test_an_elite_bites_twice() -> bool:
	_begin(Vector3(0.0, 0.0, -2.8))
	var piano := _piano(true)
	await _until(func() -> bool: return int(piano.get(&"bites")) > 0, 2.0)
	check_eq(int(piano.get(&"bites")), 1, "control: its first bite")
	var second := await _until(func() -> bool: return int(piano.get(&"bites")) > 1, 2.0)
	var rebite := float(PIANO.TUNING_OWN[&"piano/elite_rebite"]) + float(PIANO.TUNING_OWN[&"piano/lunge_sec"])
	check_near(second, rebite, "its second bite 0.5 s and its lunge after the first", 3.0 * FRAME)
	await _until(func() -> bool: return false, 1.0)
	check_eq(int(piano.get(&"bites")), 2, "then no third before its pause")
	return true


func test_a_plain_one_bites_once_then_waits_its_cooldown() -> bool:
	_begin(Vector3(0.0, 0.0, -2.8))
	var piano := _piano()
	await _until(func() -> bool: return int(piano.get(&"bites")) > 0, 2.0)
	var next := await _until(func() -> bool: return int(piano.get(&"bites")) > 1, 4.0)
	check(next >= PLAN[&"piano/cooldown"], "the next bite no sooner than 2.5 s: %.2f" % next)
	return true


## The plan §2.2: a wide body - the director lets it in by wide ways (WaveDirector's
## EntryPoints.WIDE_FROM), PalaceForce on open floor.
func test_its_body_is_wide() -> bool:
	var piano := SCENE.instantiate() as Enemy
	check(piano.body_radius * piano.call(&"_grown_scale") >= EntryPoints.WIDE_FROM, "wide: %.2f" % piano.body_radius)
	check(not piano.can_be_grabbed(), "too heavy to lift")
	piano.free()
	return true


## In the game: the director's scene for its role, tier 4's ×t4/* on its health and its
## bite (the plan §2.1), PalaceForce gives it out as itself.
func test_it_is_in_the_palace() -> bool:
	check_eq(RunDirector.DEFAULT_SCENE_PATHS.get(PIANO.ROLE, ""), SCENE.resource_path, "the director's scene for the piano")
	var keys := Tiers.enemy_keys()
	check(keys.has(&"piano/hp") and keys.has(&"piano/bite_damage"), "tier 4's multipliers take its health and its bite")
	check(PalaceForce.LIVE.has(PalaceForce.PIANO) and PalaceForce.PIANO == PIANO.ROLE, "PalaceForce gives the piano out as itself")
	return true
