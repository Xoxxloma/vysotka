extends TestCase
## The creep's poise (rules 2.4): its attack cut twice within 3 s, it turns hard for 2 s -
## punches and the dash strike no longer cut it (damage goes through); it shakes and flashes red.

const CREEP_SCENE := preload("res://enemies/creep.tscn")
const SOURCE := &"test_creep_poise"


## Stand-in for the player: a body with Health and a Hurtbox the creep attacks.
class TargetStub:
	extends StaticBody3D

	var health: Health
	var hurtbox: Hurtbox

	func _init() -> void:
		add_to_group(Groups.PLAYER)
		collision_layer = Layers.PLAYER_BODY
		collision_mask = 0
		health = Health.new()
		health.name = "Health"
		health.max_hp = 100000.0
		add_child(health)
		hurtbox = Hurtbox.new()
		hurtbox.name = "Hurtbox"
		hurtbox.health = health
		hurtbox.collision_layer = Layers.PLAYER_HURTBOX
		hurtbox.collision_mask = 0
		var shape := CapsuleShape3D.new()
		shape.radius = 0.4
		shape.height = 1.8
		var collider := CollisionShape3D.new()
		collider.shape = shape
		collider.position.y = 0.9
		hurtbox.add_child(collider)
		add_child(hurtbox)


## Any punch cuts the windup (creep/cut_share 1): the poise counts the cuts, not the windup's share (test_creep_cut78).
func pinned() -> Dictionary:
	return {&"creep/cut_share": 1.0}


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super.cleanup()


## A creep that keeps attacking a target 1.6 m away and does not die of punches.
func _creep() -> Creep:
	Tuning.add_modifier(SOURCE, &"creep/hp", Tuning.Op.SET, 10000.0)
	var target := TargetStub.new()
	target.position = Vector3(0.0, 0.0, -1.6)
	add_node(target)
	var creep := CREEP_SCENE.instantiate() as Creep
	creep.setup(target, null)
	add_node(creep)
	return creep


func _punch(creep: Creep, tag: StringName = &"") -> void:
	creep.hurtbox.take_hit(HitInfo.make(10.0, HitInfo.KIND_MELEE, null, Vector3.ZERO, 0.0, tag))


func _until_windup(creep: Creep) -> bool:
	for i in 120:
		if creep.state == Creep.State.WINDUP and not creep.is_stunned():
			return true
		await physics_frames(1)
	return false


func test_numbers_come_from_the_rules() -> bool:
	var creep := _creep()
	await physics_frames(1)
	var expected: Dictionary[StringName, float] = {
		&"creep/poise_staggers": 2.0, &"creep/poise_window": 3.0, &"creep/poise_sec": 2.0,
	}
	for key: StringName in expected:
		check(Tuning.has_key(key), "`%s` is registered" % key)
		check_near(Tuning.default_of(key), expected[key], "default of `%s`" % key)
	check(not creep.is_poised(), "a creep starts soft")
	return true


func test_cut_twice_in_three_seconds_it_turns_hard_for_two() -> bool:
	var creep := _creep()
	var home := creep.visual.position
	check(await _until_windup(creep), "the creep winds up")
	_punch(creep)
	check(creep.is_stunned(), "the first punch cuts its attack")
	check(not creep.is_poised(), "once is not enough")
	check(await _until_windup(creep), "it winds up again")
	_punch(creep)
	check(creep.is_stunned(), "the second punch cuts it too")
	check(creep.is_poised(), "and now it is hard")
	check_eq(creep.poise_count, 1, "it turned hard once")
	check_near(creep.poise_left(), 2.0, "for creep/poise_sec", 0.02)
	check((creep.flash_mesh.material_override as StandardMaterial3D).albedo_color.is_equal_approx(Palette.DANGER), "it flashes the red of danger")
	await physics_frames(2)
	check(creep.visual.position.distance_to(home) > 0.005, "and shakes")
	check(await _until_windup(creep), "hard, it winds up once more")
	var hp := creep.health.hp
	_punch(creep)
	check(not creep.is_stunned(), "a punch no longer cuts it")
	check_near(creep.health.hp, hp - 10.0, "the damage goes through")
	check(creep.last_hit_found_poised, "the hit knows it found the creep hard")
	_punch(creep, Fists.DASH_STRIKE_TAG)
	check(not creep.is_stunned(), "nor does the strike out of a dash")
	check(creep.state == Creep.State.WINDUP or creep.state == Creep.State.LUNGE, "its attack goes on")
	var left := creep.poise_left()
	await seconds(left + 0.05)
	check(not creep.is_poised(), "2 s later it is soft again")
	check(creep.visual.position.is_equal_approx(home), "and still")
	check(await _until_windup(creep), "it winds up")
	_punch(creep)
	check(creep.is_stunned(), "and a punch cuts its attack once more")
	check(not creep.is_poised(), "one cut after the hard spell starts the count anew")
	return true


func test_cuts_further_apart_than_the_window_do_not_add_up() -> bool:
	Tuning.add_modifier(SOURCE, &"creep/poise_window", Tuning.Op.SET, 0.5)
	var creep := _creep()
	check(await _until_windup(creep), "the creep winds up")
	_punch(creep)
	await seconds(0.6)
	check(await _until_windup(creep), "it winds up again, the first cut out of the window")
	_punch(creep)
	check(creep.is_stunned(), "the second cut stuns")
	check(not creep.is_poised(), "but the two are too far apart to make it hard")
	return true


func test_a_punch_outside_its_attack_counts_nothing() -> bool:
	var creep := _creep()
	creep.setup(null, null)
	await physics_frames(2)
	for i in 3:
		_punch(creep)
		await physics_frames(2)
	check(not creep.is_poised(), "punched standing, its attack was never cut: it stays soft")
	return true
