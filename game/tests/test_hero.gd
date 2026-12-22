## The hero's contract (core/hero.gd; docs/engineering.md §3.3): the game's hero is a Hero, a bare Hero is a
## body that does nothing of its own (no dash, no stun, no armour, in control, aiming somewhere), and the
## tests' stand-in (tests/stubs/hero_stub.gd) answers from its fields and keeps what it was told.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const HeroStub := preload("res://tests/stubs/hero_stub.gd")


func test_the_player_is_the_hero() -> bool:
	var player := PLAYER_SCENE.instantiate()
	check(player is Hero, "the player's scene is a Hero")
	player.free()
	return true


func test_a_bare_hero_does_nothing_of_its_own() -> bool:
	var hero := add_node(Hero.new()) as Hero
	check(not hero.is_dashing() and not hero.is_launching() and not hero.is_dash_invulnerable(), "no dash, no flight")
	hero.stun(2.0)
	check(not hero.is_stunned() and hero.has_control(), "a stun takes nothing from a bare hero: in control")
	check_eq(hero.get_dash_charges(), 0, "no dash charges")
	check_eq(hero.give_dash_charges(3), 0, "none given back")
	check_near(hero.armor(), 0.0, "no armour")
	hero.refill_armor()
	check_near(hero.max_armor(), 0.0, "no armour to fill")
	check(not is_zero_approx(hero.get_aim_direction().length()), "the aim never zero")
	check(hero.time_since_dash_end() == INF, "no dash yet: INF")
	hero.sit(Vector3.ONE)
	check(not hero.is_seated(), "no chair for a bare hero")
	hero.teleport(Vector3(3.0, 0.0, -2.0))
	check(hero.global_position.is_equal_approx(Vector3(3.0, 0.0, -2.0)), "teleport puts him there")
	return true


func test_the_stub_answers_from_its_fields() -> bool:
	var hero := add_node(HeroStub.new(50.0)) as Hero
	var stub: HeroStub = hero
	check_near(stub.health.max_hp, 50.0, "its health as asked")
	stub.max_dash_charges = 3
	stub.dash_charges = 1
	check_eq(hero.give_dash_charges(5), 2, "charges back up to the most")
	hero.stun(1.5)
	check(hero.is_stunned() and not hero.has_control(), "stunned: out of control")
	hero.apply_knockback(Vector3.RIGHT)
	hero.launch(Vector3.BACK, 4.0, 0.5)
	check_eq(stub.stuns, [1.5] as Array[float], "the stun kept")
	check_eq(stub.knockbacks, [Vector3.RIGHT] as Array[Vector3], "the impulse kept")
	check_eq(stub.launches.size(), 1, "the flight kept")
	return true
