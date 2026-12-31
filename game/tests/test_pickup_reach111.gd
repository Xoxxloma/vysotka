## The finds on the floor and the hero's control: a find is taken by a living hero near it whose
## control a screen or a talk did not take away (Hero.control_enabled). A stun does not stop him at
## the augment, upgrade, reward and note finds.
extends TestCase

const HeroStub := preload("res://tests/stubs/hero_stub.gd")
const REACH_OF := preload("res://pickups/pickup_reach.gd")


func _hero(at: Vector3) -> HeroStub:
	var hero := HeroStub.new()
	hero.add_to_group(Groups.PLAYER)
	add_node(hero)
	hero.global_position = at
	return hero


func test_a_stunned_hero_takes_the_finds() -> bool:
	var hero := _hero(Vector3(1.0, 0.0, 0.0))
	var spot := add_node(Node3D.new()) as Node3D
	# The reach each find asks about (pickups/*_pickup.gd: REACH_OF.hero_near(self, REACH)).
	var reaches: Dictionary[String, float] = {
		"augment": AugmentPickup.REACH, "upgrade": UpgradePickup.REACH,
		"reward": RewardPickup.REACH, "note": NotePickup.REACH,
	}
	for find: String in reaches:
		check(REACH_OF.hero_near(spot, reaches[find]), "control: the %s find - the hero 1 m away in reach" % find)
	hero.stunned = true
	for find: String in reaches:
		check(REACH_OF.hero_near(spot, reaches[find]), "the %s find: a stunned hero takes it as before" % find)
	return true


func test_control_taken_away_no_find() -> bool:
	var hero := _hero(Vector3(1.0, 0.0, 0.0))
	var reward := add_node(Node3D.new()) as Node3D
	check(REACH_OF.hero_near(reward, RewardPickup.REACH), "control: in reach")
	hero.control_enabled = false
	check(not REACH_OF.hero_near(reward, RewardPickup.REACH), "control_enabled off (a screen, a talk): no find")
	hero.control_enabled = true
	hero.global_position = Vector3(RewardPickup.REACH + 0.5, 0.0, 0.0)
	check(not REACH_OF.hero_near(reward, RewardPickup.REACH), "farther than its reach: no find")
	return true
