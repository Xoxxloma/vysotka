## Rules §8як.9 since the author's question 41 (8 December: «может вообще
## переработаем его в хилера? тогда он будет статичным (можно всю механику рельсов
## убрать), аое будет огромный и нужно будет в первую очередь уничтожать их»;
## cadf11f): the fused is the workshops' healer - he stands (no rail, no ride, no
## rail drawn); his aura the healer's (§8як.18: 4 % of the most a second, +25 %
## rage, a thin pulsing red ring) but fused/aura_radius 13.5 m (§8ял.7: ×1.5 of
## the 9 m of cadf11f, the author); auras never stack
## (his with his, his with a healer's); target number one, fused/hp 100; his
## death pops it (the rage off at once, those in it frozen support/death_stun
## 0.5 s, the ring's burst); his close blow stays (fused/strike 1; 0 none);
## after the room's last wave his machine stalls and the aura goes out.
## (Was test_fused_rail27: the rail, its ride and its drawing.)
extends TestCase

const SOURCE := &"test_fused_healer30"
const FUSED_SCENE := preload("res://enemies/fused.tscn")
const SUPPORT_SCENE := preload("res://enemies/support.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const PLAYER_SCENE := preload("res://player/player.tscn")

var _world: Node3D


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


func _begin() -> void:
	_world = Node3D.new()
	add_node(_world)


## Something far away to face: no body, no Health.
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


func _fused(at: Vector3, target: Node3D = null) -> Fused:
	return _enemy(FUSED_SCENE, at, target) as Fused


func _wound(enemy: Enemy, share: float) -> void:
	enemy.health.apply_hit(HitInfo.make(enemy.health.max_hp * share, HitInfo.KIND_MELEE))


func test_numbers_and_no_rail() -> bool:
	_begin()
	var fused := _fused(Vector3.ZERO, _target(Vector3(0.0, 0.0, 30.0)))
	await physics_frames(1)
	check_near(fused.health.max_hp, 100.0, "§8як.9 target number one: 100 health (was 140)")
	var expected: Dictionary[StringName, float] = {&"fused/hp": 100.0, &"fused/aura_radius": 13.5, &"fused/strike": 1.0}
	for key: StringName in expected:
		check(Tuning.has_key(key), "`%s` registered" % key)
		check_near(Tuning.default_of(key), expected[key], "default of `%s`" % key)
	check(not Fused.TUNING.has(&"fused/rail_speed"), "§8як.9 no ride: fused/rail_speed gone")
	for gone: String in ["rail_from", "rail_to", "riding"]:
		check(not (gone in fused), "§8як.9 no rail: Fused.%s gone" % gone)
	var ring := fused.get_node_or_null(NodePath(AuraLook.RING_NAME)) as MeshInstance3D
	check(ring != null and ring.visible, "his aura's ring on the floor")
	return true


## No rail: none in a room's layout, none drawn in a lathe hall as the workshops lay it.
func test_no_rail_drawn() -> bool:
	check(not ("rails" in RoomLayout.new()), "§8як.9 no rails in a room's layout")
	var arena := Arena.new()
	add_node(arena)
	var layout := RoomTemplates.make(&"t2_lathe_hall", false, AssemblyPicks.new(), 1)
	Workshops.lay(layout, 3, 1, false)
	layout.fused_spots = Workshops.fused_spots(layout, 2, RandomNumberGenerator.new())
	arena.build(layout)
	await physics_frames(1)
	check(not layout.fused_spots.is_empty(), "control: his spots by the machines")
	check(arena.find_children("Runner?", "", true, false).is_empty(), "§8як.9 no rail drawn (its runners; the shaft's railings are Rail<N> too)")
	return true


## §8ял.7: 4 % of the most a second and the rage within 13.5 m (13 m off
## in it, past the old 9 m); nothing at 15 m.
func test_his_aura_thirteen_and_a_half_metres() -> bool:
	_begin()
	var target := _target(Vector3(0.0, 0.0, 30.0))
	var near := _enemy(CREEP_SCENE, Vector3(13.0, 0.0, 0.0))
	var far := _enemy(CREEP_SCENE, Vector3(-15.0, 0.0, 0.0))
	var fused := _fused(Vector3.ZERO, target)
	await physics_frames(3)
	for enemy: Enemy in [near, far]:
		_wound(enemy, 0.5)
	var before_near := near.health.hp
	var before_far := far.health.hp
	await seconds(1.0)
	var gained := (near.health.hp - before_near) / near.health.max_hp
	check_near(gained, 0.04, "§8ял.7 13 m off: 4 %% of its most a second (%.3f)" % gained, 0.012)
	check(near.in_aura() and not far.in_aura(), "§8ял.7 the one 13 m off in it, the one 15 m off not")
	check_near(near.pace(), 1.25, "its rage +25 %%", 0.001)
	check_near(far.health.hp, before_far, "15 m off: none", 0.001)
	check(fused.aura_members.has(near) and not fused.aura_members.has(far), "his members")
	check(fused.healed_total > 0.0 and fused.held_sec > 0.0, "his record (the run log's)")
	return true


## Never stacked: his with a healer's, his with another fused's.
func test_auras_never_stack() -> bool:
	_begin()
	var target := _target(Vector3(0.0, 0.0, 30.0))
	var creep := _enemy(CREEP_SCENE, Vector3.ZERO)
	_fused(Vector3(5.0, 0.0, 0.0), target)
	_fused(Vector3(-5.0, 0.0, 0.0), target)
	_enemy(SUPPORT_SCENE, Vector3(0.0, 0.0, 2.0), target)
	await physics_frames(3)
	_wound(creep, 0.5)
	var before := creep.health.hp
	await seconds(1.0)
	var gained := (creep.health.hp - before) / creep.health.max_hp
	check_near(gained, 0.04, "§8як.9 in three auras: 4 %% a second as in one (%.3f)" % gained, 0.012)
	check_near(creep.pace(), 1.25, "the rage once", 0.001)
	return true


## His death: the rage off at once, those in it frozen 0.5 s, the ring's burst.
func test_his_death_pops_the_aura() -> bool:
	_begin()
	var target := _target(Vector3(0.0, 0.0, 30.0))
	var creep := _enemy(CREEP_SCENE, Vector3(6.0, 0.0, 0.0), target)
	var fused := _fused(Vector3.ZERO, target)
	var popped: Array[int] = []
	fused.aura_popped.connect(func(_at: Vector3, members: Array[Enemy]) -> void: popped.append(members.size()))
	await physics_frames(3)
	check(creep.in_aura(), "control: in his aura")
	fused.health.apply_hit(HitInfo.make(1000.0, HitInfo.KIND_MELEE))
	check(not creep.in_aura(), "§8як.9 the rage off at once")
	check(creep.is_frozen(), "frozen (support/death_stun)")
	check_eq(popped, [1], "his aura popped once, its one member")
	check(_world.get_node_or_null(NodePath(AuraLook.BURST_NAME)) != null, "the ring's burst in the room")
	await seconds(0.6)
	check(not creep.is_frozen(), "0.5 s, then as ever")
	return true


## The room's last wave down (power_off): his aura goes out.
func test_switched_off_the_aura_goes_out() -> bool:
	_begin()
	var target := _target(Vector3(0.0, 0.0, 30.0))
	var creep := _enemy(CREEP_SCENE, Vector3(4.0, 0.0, 0.0), target)
	var fused := _fused(Vector3.ZERO, target)
	await physics_frames(3)
	check(creep.in_aura(), "control: in his aura")
	fused.power_off()
	await physics_frames(20)
	check(not creep.in_aura() and fused.aura_count() == 0, "§8як.9 the machine stalled: the aura out")
	var ring := fused.get_node_or_null(NodePath(AuraLook.RING_NAME)) as MeshInstance3D
	check(ring == null or not ring.visible, "its ring gone")
	return true


## He stands where he was put; his close blow as it was, fused/strike 0 none.
func test_he_stands_his_blow_by_its_knob() -> bool:
	_begin()
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	player.teleport(Vector3(0.0, 0.0, 2.0))
	var fused := _fused(Vector3.ZERO, player)
	var warned := false
	for i in 300:
		await physics_frames(1)
		warned = warned or fused.is_winding_up()
	check(warned, "§8як.9 his close blow stays: telegraphed with the hero 2 m off")
	check(fused.global_position.distance_to(Vector3.ZERO) < 0.01, "he never moves")
	Tuning.add_modifier(SOURCE, &"fused/strike", Tuning.Op.SET, 0.0)
	# A blow already telegraphed goes through; none after it.
	for i in 90:
		if not fused.is_winding_up():
			break
		await physics_frames(1)
	var strikes := fused.strikes
	warned = false
	for i in 300:
		await physics_frames(1)
		warned = warned or fused.is_winding_up()
	check(not warned and fused.strikes == strikes, "fused/strike 0: no blow")
	return true
