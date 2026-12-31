## engineering §6.2: the same fight spreads its bodies alike - a creep's place round the hero, the frame of an
## enemy's wall check, the phase of a body's clip come from the order it came into the fight (Actor.appearance),
## never from how many objects the process made before it (an object's instance id grows with each one).
extends TestCase

const CREEP_SCENE := preload("res://enemies/creep.tscn")
## Objects made between two fights: they moved every instance id after them.
const BETWEEN := 500


## Stand-in for the hero the creeps come for: a body in the player group.
class TargetStub:
	extends StaticBody3D

	func _init() -> void:
		add_to_group(Groups.PLAYER)
		collision_layer = Layers.PLAYER_BODY
		collision_mask = 0


## A body of the fight with a look: its clip's phase is read off its look.
class LookedActor:
	extends Actor

	var look: CharacterVisual

	func _init(order: int) -> void:
		appearance = order
		look = CharacterVisual.new()
		add_child(look)


func _creeps(count: int, target: Node3D) -> Array[Enemy]:
	var out: Array[Enemy] = []
	for index in count:
		var creep := CREEP_SCENE.instantiate() as Enemy
		creep.setup(target, null)
		creep.position = Vector3(float(index) * 2.0, 0.0, 4.0)
		# Freed by the test itself (_gone): the order counts the enemies in the tree.
		tree.root.add_child(creep)
		out.append(creep)
	return out


static func _orders(enemies: Array[Enemy]) -> Array[int]:
	var out: Array[int] = []
	for enemy in enemies:
		out.append(enemy.appearance)
	return out


func _gone(enemies: Array[Enemy]) -> void:
	for enemy in enemies:
		if is_instance_valid(enemy):
			enemy.free()


## The objects a process makes between two fights (another test, another room's props).
static func _make_others() -> void:
	var made: Array[Node] = []
	for index in BETWEEN:
		made.append(Node.new())
	for node in made:
		node.free()


func test_enemies_are_numbered_as_they_come() -> bool:
	var target := add_node(TargetStub.new()) as Node3D
	var first := _creeps(3, target)
	await physics_frames(1)
	check_eq(_orders(first), [1, 2, 3] as Array[int], "the first comes 1, each next one past the highest")
	var second := first[1]
	first.remove_at(1)
	second.free()
	var next := _creeps(1, target)
	check_eq(next[0].appearance, 4, "one past the highest of those still in the fight, not a gap filled")
	_gone(first)
	_gone(next)
	var alone := _creeps(1, target)
	check_eq(alone[0].appearance, 1, "with no enemy left the next one is the first again")
	_gone(alone)
	return true


func test_the_same_fight_numbers_alike_whatever_was_made_before() -> bool:
	var target := add_node(TargetStub.new()) as Node3D
	var first := _creeps(4, target)
	var orders := _orders(first)
	_gone(first)
	_make_others()
	var again := _creeps(4, target)
	check_eq(_orders(again), orders, "the same fight after %d objects made between" % BETWEEN)
	_gone(again)
	return true


func _looked(order: int) -> LookedActor:
	var body := LookedActor.new(order)
	tree.root.add_child(body)
	return body


func test_a_clip_starts_by_its_body_s_order() -> bool:
	var one := _looked(5)
	var phase := one.look.anim_phase
	one.free()
	_make_others()
	var same := _looked(5)
	var next := _looked(6)
	check_eq(same.look.anim_phase, phase, "the same order: the same phase, whatever was made between")
	check(absf(next.look.anim_phase - phase) > 0.05, "the next one apart: %.3f and %.3f" % [phase, next.look.anim_phase])
	check(phase >= 0.0 and phase < 1.0, "a share of the clip: %.3f" % phase)
	same.free()
	next.free()
	return true
