## The healer (rules §8як.18, the author's rework of section 7 and D-039; the
## lead's: hp 35, a hit never stops the aura): an aura of 5 m - the enemies in it
## heal 4 % of their most a second (never the armour) and rage +25 % (their walk,
## their attacks' pauses), two auras as one; it keeps to the middle of the crowd,
## never runs; its death pops the aura - the rage off, those in it stand 0.5 s.
extends TestCase

const SUPPORT_SCENE := preload("res://enemies/support.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const BRUTE_SCENE := preload("res://enemies/brute.tscn")
const PLAYER_SCENE := preload("res://player/player.tscn")
const SHOOTER_SCENE := preload("res://enemies/shooter.tscn")

var _world: Node3D


## Rules §8д.21 (task 13): about the old presets (the grab, step 1) - pinned.
func pinned() -> Dictionary:
	# Task 32 (T1): its numbers are of a hero of 100 (the code's 120 now).
	return OLD_PRESETS.merged(OLD_HERO)


func _begin() -> void:
	_world = Node3D.new()
	add_node(_world)


## Something to keep away from: no body, no Health, never dies.
func _target(at: Vector3) -> Node3D:
	var node := Node3D.new()
	node.position = at
	_world.add_child(node)
	return node


func _enemy(scene: PackedScene, at: Vector3, target: Node3D = null) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(target, null)
	enemy.position = at
	_world.add_child(enemy)
	return enemy


func _support(at: Vector3, target: Node3D = null) -> Support:
	return _enemy(SUPPORT_SCENE, at, target) as Support


func _wound(enemy: Enemy, amount: float) -> void:
	enemy.health.apply_hit(HitInfo.make(amount, HitInfo.KIND_MELEE))


func _wall(at: Vector3, size: Vector3) -> void:
	var wall := StaticBody3D.new()
	wall.collision_layer = Layers.WORLD
	wall.collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	wall.add_child(collider)
	wall.position = at
	_world.add_child(wall)


func test_numbers_come_from_the_rules() -> bool:
	_begin()
	var support := _support(Vector3.ZERO)
	await physics_frames(1)
	check_eq(support.role, &"support", "the role")
	check_eq(support.display_name, "Хилер", "the name: the healer")
	check_near(support.health.max_hp, 35.0, "35 hp: one series of fists (the lead)")
	check(support.can_be_grabbed(), "it can be grabbed")
	check(support.has_aura(), "§8як.18 the healer has the aura")
	var expected: Dictionary[StringName, float] = {
		&"support/hp": 35.0, &"support/speed": 4.9, &"support/aura_radius": 5.0, &"support/aura_heal": 0.04,
		&"support/aura_rage": 0.25, &"support/aura_pulse": 1.2, &"support/death_stun": 0.5,
	}
	for key: StringName in expected:
		check(Tuning.has_key(key), "`%s` is registered" % key)
		check_near(Tuning.default_of(key), expected[key], "default of `%s`" % key)
	for gone: StringName in [&"support/beam_heal", &"support/beam_range", &"support/beam_cooldown"]:
		check(not Support.TUNING.has(gone), "§8як.18 the beam is gone: `%s`" % gone)
	return true


## 4 % of the most a second inside 5 m, nothing beyond, not itself.
func test_its_aura_heals_four_percent_a_second_within_five_metres() -> bool:
	_begin()
	var target := _target(Vector3(0.0, 0.0, 12.0))
	var near := _enemy(CREEP_SCENE, Vector3(3.0, 0.0, 0.0))
	var far := _enemy(CREEP_SCENE, Vector3(6.5, 0.0, 0.0))
	# No hero: it stands (with one it would walk to the crowd's middle, the far one in reach).
	var support := _support(Vector3.ZERO)
	await physics_frames(3)
	for enemy: Enemy in [near, far, support]:
		_wound(enemy, enemy.health.max_hp * 0.5)
	var before_near := near.health.hp
	var before_far := far.health.hp
	var before_self := support.health.hp
	await seconds(1.0)
	var gained := (near.health.hp - before_near) / near.health.max_hp
	check_near(gained, 0.04, "§8як.18 within 5 m: 4 %% of its most a second (%.3f)" % gained, 0.012)
	check(near.in_aura() and not far.in_aura(), "the near one in the aura, the one 6.5 m off not")
	check_near(far.health.hp, before_far, "beyond 5 m: none", 0.001)
	check_near(support.health.hp, before_self, "itself: none", 0.001)
	check(support.aura_members.has(near) and not support.aura_members.has(far), "its members: the near one")
	return true


## +25 % to the walk and the attacks' pace inside; off a moment after it leaves.
func test_in_its_aura_they_rage_a_quarter() -> bool:
	_begin()
	var target := _target(Vector3(0.0, 0.0, 20.0))
	var creep := _enemy(CREEP_SCENE, Vector3(2.0, 0.0, 0.0))
	_support(Vector3.ZERO, target)
	await physics_frames(3)
	check(creep.in_aura(), "control: in the aura")
	check_near(creep.pace(), 1.25, "§8як.18 its walk ×1.25", 0.001)
	check_near(creep.rest_scale(), 0.8, "its pauses after attacks ×1/1.25: attacks 1.25 times as often", 0.001)
	creep.clear_aura()
	check_near(creep.pace(), 1.0, "out of it: as ever", 0.001)
	return true


## Two auras on one enemy: as one.
func test_two_auras_do_not_stack() -> bool:
	_begin()
	var target := _target(Vector3(0.0, 0.0, 20.0))
	var creep := _enemy(CREEP_SCENE, Vector3.ZERO)
	_support(Vector3(2.0, 0.0, 0.0), target)
	_support(Vector3(-2.0, 0.0, 0.0), target)
	await physics_frames(3)
	_wound(creep, creep.health.max_hp * 0.5)
	var before := creep.health.hp
	await seconds(1.0)
	var gained := (creep.health.hp - before) / creep.health.max_hp
	check_near(gained, 0.04, "§8як.18 in two auras: 4 %% a second as in one (%.3f)" % gained, 0.012)
	check_near(creep.pace(), 1.25, "and its rage once: ×1.25", 0.001)
	return true


## The brute's armour is never mended.
func test_the_brute_s_armour_stays_broken() -> bool:
	_begin()
	var target := _target(Vector3(0.0, 0.0, 20.0))
	var brute := _enemy(BRUTE_SCENE, Vector3(2.5, 0.0, 0.0))
	_support(Vector3.ZERO, target)
	await physics_frames(3)
	var most := float(brute.health.get(&"max_armor"))
	if most <= 0.0:
		check(true, "the brute wears no armour here (nothing to mend)")
		return true
	brute.health.set(&"armor", most * 0.5)
	await seconds(1.0)
	check(brute.in_aura(), "control: the brute in the aura")
	check_near(float(brute.health.get(&"armor")), most * 0.5, "§8як.18 its armour as it was", 0.001)
	return true


## The lead: a hit does not stop the aura - nor stun it.
func test_a_hit_does_not_stop_the_aura() -> bool:
	_begin()
	var target := _target(Vector3(0.0, 0.0, 20.0))
	var creep := _enemy(CREEP_SCENE, Vector3(2.0, 0.0, 0.0))
	var support := _support(Vector3.ZERO, target)
	await physics_frames(3)
	_wound(support, 5.0)
	await physics_frames(3)
	check(not support.is_stunned(), "§8як.18 a hit stuns it not")
	check(creep.in_aura() and support.aura_count() == 1, "its aura on")
	return true


## The middle of the crowd: the mean of the others (not the supports); never runs.
func test_it_keeps_to_the_middle_of_the_crowd() -> bool:
	_begin()
	var target := _target(Vector3(0.0, 0.0, 6.0))
	for at: Vector3 in [Vector3(-3.0, 0.0, -4.0), Vector3(3.0, 0.0, -4.0), Vector3(0.0, 0.0, -1.0)]:
		var creep := _enemy(CREEP_SCENE, at, target)
		creep.set_physics_process(false)
	var support := _support(Vector3(6.0, 0.0, 2.0), target)
	await seconds(2.5)
	var middle := Vector3(0.0, 0.0, -3.0)
	check(Enemy.flat(support.global_position).distance_to(middle) < Support.ARRIVED + 0.3, "§8як.18 in the crowd's middle: %.2f m off it" % Enemy.flat(support.global_position).distance_to(middle))
	target.position = Vector3(0.0, 0.0, -1.5)
	var stood := support.global_position
	await seconds(1.0)
	check(Enemy.flat(support.global_position).distance_to(Enemy.flat(stood)) < 0.3, "the hero by it: it stays (never runs)")
	return true


## Its death pops the aura: the rage off at once, they stand 0.5 s.
func test_its_death_pops_the_aura_and_stuns_them_half_a_second() -> bool:
	_begin()
	var target := _target(Vector3(0.0, 0.0, 20.0))
	# It runs (a target far off): its look plays, its freeze holds a pose in motion.
	var away := _target(Vector3(2.0, 0.0, -40.0))
	var near := _enemy(CREEP_SCENE, Vector3(2.0, 0.0, 0.0), away)
	var far := _enemy(CREEP_SCENE, Vector3(8.0, 0.0, 0.0))
	var support := _support(Vector3.ZERO, target)
	var popped: Array = []
	support.aura_popped.connect(func(_at: Vector3, members: Array[Enemy]) -> void: popped.append(members.size()))
	await physics_frames(3)
	check(near.in_aura(), "control: in the aura")
	support.health.apply_hit(HitInfo.make(999.0, HitInfo.KIND_MELEE))
	await physics_frames(1)
	check(not near.in_aura(), "§8як.18 the rage off at once")
	check(near.is_frozen() and not near.is_stunned(), "those in it freeze - never a stun's knocked-down look (the critic, the lead)")
	check(not far.is_frozen(), "the one out of it not")
	check_eq(popped, [1], "the aura popped once, with its one member")
	var looks := near.find_children("*", "CharacterVisual", true, false)
	if not looks.is_empty() and (looks[0] as CharacterVisual).has_model():
		await physics_frames(2)
		check(not (looks[0] as CharacterVisual).animation_player.is_playing(), "its pose held while frozen")
	await seconds(0.55)
	check(not near.is_frozen(), "for 0.5 s")
	if not looks.is_empty() and (looks[0] as CharacterVisual).has_model():
		await physics_frames(2)
		check((looks[0] as CharacterVisual).animation_player.is_playing(), "and on again after")
	return true


## §8яз (task 42, the author's run 253900: four healers left of a wave stood by
## their way in, the room unending till he walked there): alone, it comes up to
## the hero - as an enraged one, CLOSE_UP off him, facing him - and stays there.
func test_alone_it_comes_up_to_the_hero() -> bool:
	_begin()
	var target := _target(Vector3.ZERO)
	var support := _support(Vector3(0.0, 0.0, -7.0), target)
	check(not support.has_company(), "no other enemy is alive")
	var twin := _support(Vector3(4.0, 0.0, -6.0), target)
	await physics_frames(2)
	check(not support.has_company() and not twin.has_company(), "two supports are no company for each other")
	await seconds(2.0)
	for healer: Support in [support, twin]:
		check(healer.distance_to_target() <= Support.CLOSE_UP + 0.2, "§8яз alone, it comes up to the hero within 2 s: %.2f m" % healer.distance_to_target())
		check(healer.distance_to_target() >= Support.CLOSE_UP - 0.6, "and stops short of him: %.2f m" % healer.distance_to_target())
		check(healer.facing.dot(healer.direction_to_target()) > 0.9, "facing him")
	var at := Enemy.flat(support.global_position)
	await seconds(1.0)
	check(Enemy.flat(support.global_position).distance_to(at) < 0.3, "there it stays")
	return true


func test_never_hurts_the_player() -> bool:
	_begin()
	var player := PLAYER_SCENE.instantiate() as Player
	_world.add_child(player)
	_enemy(CREEP_SCENE, Vector3(0.0, 0.0, -4.0))
	_support(Vector3(0.0, 0.0, -1.2), player)
	await seconds(1.5)
	check_near(player.health.hp, 100.0, "a healer beside the player does no damage")
	return true


func test_enraged_it_walks_at_the_hero() -> bool:
	_begin()
	var target := _target(Vector3.ZERO)
	var creep := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -8.0))
	creep.set_physics_process(false)
	var support := _support(Vector3(0.0, 0.0, -8.5), target)
	await seconds(0.5)
	# Rules, section 6: for 5 s it goes to the hero.
	support.enrage(5.0)
	await seconds(0.5)
	check_near(support.velocity.length(), 4.9 * 1.5, "at 4.9 x 1.5 m/s", 0.15)
	await seconds(0.5)
	check(support.distance_to_target() < 3.0, "after a second it is close, %.2f m" % support.distance_to_target())
	return true


## §8як.18 seen (AuraLook): its ring a contour of the danger's red at its reach,
## never filled; the enemies in it wear the pulsing rim; its death a burst.
func test_its_ring_the_rim_and_the_burst() -> bool:
	_begin()
	var creep := _enemy(CREEP_SCENE, Vector3(2.0, 0.0, 0.0))
	var support := _support(Vector3.ZERO)
	await physics_frames(3)
	var ring := support.get_node_or_null(NodePath(AuraLook.RING_NAME)) as MeshInstance3D
	check(ring != null and ring.visible, "§8як.18 its ring (AuraRing) under it")
	if ring != null:
		check_near(AuraLook.radius_of(ring), 5.0, "at its aura's reach", 0.001)
		var shader := (ring.material_override as ShaderMaterial).shader
		check(shader.code.contains("abs(d - reach)") and not shader.code.contains("d < reach"), "a contour, never filled (the telegraphs are)")
		check(((ring.material_override as ShaderMaterial).get_shader_parameter(&"ring_color") as Color).is_equal_approx(Palette.DANGER), "the danger's red")
	var looks := creep.find_children("*", "CharacterVisual", true, false)
	if not looks.is_empty() and (looks[0] as CharacterVisual).has_model():
		var mesh: MeshInstance3D = null
		for node in (looks[0] as CharacterVisual).model.find_children("*", "MeshInstance3D", true, false):
			if not String(node.name).ends_with("Xray"):
				mesh = node
				break
		check(mesh != null and mesh.material_overlay == AuraLook.glow(), "§8як.18 in it the creep wears the pulsing rim")
		check(AuraLook.glow().shader.code.contains("sin(TIME") and ring != null and (ring.material_override as ShaderMaterial).shader.code.contains("sin(TIME"), "the rim and the ring pulse on the same clock")
	support.health.apply_hit(HitInfo.make(999.0, HitInfo.KIND_MELEE))
	await physics_frames(2)
	var burst := _world.get_node_or_null(NodePath(AuraLook.BURST_NAME))
	check(burst != null, "§8як.18 its death: the ring torn (AuraBurst)")
	await seconds(AuraLook.BURST_SEC + 0.2)
	check(_world.get_node_or_null(NodePath(AuraLook.BURST_NAME)) == null, "and gone after %.1f s" % AuraLook.BURST_SEC)
	return true



## The lead (§8як.18, the elite more red - gold is ours): an elite healer's ring
## thicker and brighter; the run log's enemy-seconds its aura held.
func test_an_elite_s_ring_and_the_held_seconds() -> bool:
	_begin()
	var plain := _support(Vector3(-8.0, 0.0, 0.0))
	var elite := SUPPORT_SCENE.instantiate() as Support
	elite.setup(null, null)
	elite.make_elite()
	elite.position = Vector3(8.0, 0.0, 0.0)
	_world.add_child(elite)
	_enemy(CREEP_SCENE, Vector3(-6.0, 0.0, 0.0))
	await physics_frames(3)
	var plain_ring := (plain.get_node_or_null(NodePath(AuraLook.RING_NAME)) as MeshInstance3D).material_override as ShaderMaterial
	var elite_ring := (elite.get_node_or_null(NodePath(AuraLook.RING_NAME)) as MeshInstance3D).material_override as ShaderMaterial
	check(float(elite_ring.get_shader_parameter(&"width_m")) > float(plain_ring.get_shader_parameter(&"width_m")) * 1.5, "an elite's ring thicker")
	check((elite_ring.get_shader_parameter(&"alpha") as Vector2).x > (plain_ring.get_shader_parameter(&"alpha") as Vector2).x, "and brighter")
	check((elite_ring.get_shader_parameter(&"ring_color") as Color).is_equal_approx(Palette.DANGER), "red, no gold")
	var held := plain.held_sec
	await seconds(1.0)
	check_near(plain.held_sec - held, 1.0, "its aura held one enemy a second: one enemy-second", 0.1)
	return true



## The critic: no arc of the ring over a pit nor past the near wall's cut - it is
## cut to the room's floor (its bounds, the shaft, the hatches, the drops).
func test_its_ring_cut_to_the_room_s_floor() -> bool:
	var layout := RoomLayout.new()
	layout.size = Vector2(10.0, 8.0)
	layout.shaft = Rect2(2.0, -1.0, 2.0, 2.0)
	var ring := AuraLook.ring_mesh(5.0)
	add_node(ring)
	AuraLook.clip(ring, layout, Vector3(1.0, 0.0, 0.5))
	var material := ring.material_override as ShaderMaterial
	check((material.get_shader_parameter(&"floor_rect") as Vector4).is_equal_approx(Vector4(-4.0, -3.5, 6.0, 4.5)), "its floor the room's (moved with the room)")
	var holes: Array = material.get_shader_parameter(&"holes")
	check(holes.size() == AuraLook.HOLES and (holes[0] as Vector4).is_equal_approx(Vector4(3.0, -0.5, 5.0, 1.5)), "the shaft its first hole: %s" % [holes])
	check(material.shader.code.contains("discard"), "nothing drawn past them")
	return true



## The critic, the lead (§8як.17: up to two healers a wave): each healer keeps to
## the middle of its own share of the crowd - those nearer to it than to the
## other - not both to one middle, their rings one on the other.
func test_two_healers_split_the_crowd() -> bool:
	_begin()
	var west := _support(Vector3(-6.0, 0.0, 0.0))
	var east := _support(Vector3(6.0, 0.0, 0.0))
	check(west.global_position.distance_to(east.global_position) > west.aura_radius() * 2.0, "control: the two apart more than their rings")
	for at: Vector3 in [Vector3(-9.0, 0.0, 2.0), Vector3(-7.0, 0.0, 4.0), Vector3(7.0, 0.0, 2.0), Vector3(9.0, 0.0, 4.0)]:
		_enemy(CREEP_SCENE, at)
	await physics_frames(2)
	check(west.crowd_middle().distance_to(Vector3(-8.0, 0.0, 3.0)) < 0.3, "the west one to its own group: %s" % west.crowd_middle())
	check(east.crowd_middle().distance_to(Vector3(8.0, 0.0, 3.0)) < 0.3, "the east one to its own: %s" % east.crowd_middle())
	# One healer: the whole crowd as before.
	east.health.apply_hit(HitInfo.make(999.0, HitInfo.KIND_MELEE))
	await physics_frames(2)
	check(west.crowd_middle().distance_to(Vector3(0.0, 0.0, 3.0)) < 0.3, "alone: the whole crowd's middle: %s" % west.crowd_middle())
	return true
