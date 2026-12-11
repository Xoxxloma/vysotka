## Task 48.9 (the author, 11 Dec: the healer's ring alone read as an attack's red floor - «тонкий
## круг и плюсики поплотнее»; his pick «92 плюсика»): the aura seen as its thin ring and thin red
## pluses inside it (AuraLook, aura_pluses.gd) - 92 in the healer's 5 m, spread even (none nearer
## another than 0.65 m), floating up below the knee; on the room's floor alone, cut again as the
## healer walks; an elite's denser and brighter; a huge aura (the fused's) as dense, MOST at most;
## the rage of those in it as before; its death blows them out with the torn ring.
extends TestCase

const SUPPORT_SCENE := preload("res://enemies/support.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const PLUSES := preload("res://art/aura_pluses.gd")
## The author's pick and its spacing; the knee (m).
const PICK := 92
const STEP_M := 0.65
const KNEE_M := 0.5

var _world: Node3D


func _begin() -> void:
	_world = Node3D.new()
	add_node(_world)


func _enemy(scene: PackedScene, at: Vector3) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = at
	_world.add_child(enemy)
	return enemy


## The pluses drawn now (on the floor) or not: their x, z.
func _drawn(pluses: MultiMeshInstance3D, shown: bool = true) -> Array[Vector2]:
	return pluses.call(&"points", shown)


func test_the_thin_ring_and_its_92_pluses_spread_even() -> bool:
	_begin()
	var support := _enemy(SUPPORT_SCENE, Vector3.ZERO) as Support
	await physics_frames(3)
	var ring := support.get_node_or_null(NodePath(AuraLook.RING_NAME)) as MeshInstance3D
	check(ring != null and ring.visible, "the thin ring kept (AuraRing)")
	var pluses := AuraLook.pluses_of(support)
	check(pluses != null and pluses.is_visible_in_tree(), "48.9: its pluses inside it")
	if pluses == null:
		return true
	check_eq(pluses.multimesh.instance_count, PICK, "the author's pick: 92 in the healer's 5 m")
	var points := _drawn(pluses)
	var nearest := INF
	var farthest := 0.0
	for i in points.size():
		farthest = maxf(farthest, points[i].length())
		for j in range(i + 1, points.size()):
			nearest = minf(nearest, points[i].distance_to(points[j]))
	check(nearest >= STEP_M - 0.01, "spread even: none nearer another than %.2f m (%.2f)" % [STEP_M, nearest])
	check(farthest <= support.aura_radius(), "all inside the ring: %.2f m" % farthest)
	var look := pluses.material_override as ShaderMaterial
	check((look.get_shader_parameter(&"color") as Color).is_equal_approx(Palette.DANGER), "the danger's red (enemies)")
	check(float(look.get_shader_parameter(&"rise_m")) < KNEE_M, "near the floor: they float up below the knee")
	check(float(look.get_shader_parameter(&"arm")) <= 0.25, "a thin plus, never a block (nor a red cross on white)")
	var other := _enemy(SUPPORT_SCENE, Vector3(20.0, 0.0, 0.0)) as Support
	await physics_frames(2)
	var others := _drawn(AuraLook.pluses_of(other))
	check(others.size() == PICK and not (others[0] - Vector2(20.0, 0.0)).is_equal_approx(points[0]), "two healers' pluses not one stamp")
	return true


func test_on_the_floor_alone_as_it_walks() -> bool:
	_begin()
	var support := _enemy(SUPPORT_SCENE, Vector3.ZERO) as Support
	await physics_frames(2)
	var layout := RoomLayout.new()
	layout.size = Vector2(12.0, 8.0)
	layout.hatches = [Rect2(1.0, -1.0, 2.0, 2.0)]
	var ring := support.get_node(NodePath(AuraLook.RING_NAME)) as MeshInstance3D
	AuraLook.clip(ring, layout, Vector3.ZERO)
	var pluses := AuraLook.pluses_of(support)
	var room_floor := layout.bounds()
	var hatch: Rect2 = layout.hatches[0]
	for spot: Vector3 in [Vector3.ZERO, Vector3(-3.0, 0.0, 1.5)]:
		support.global_position = spot
		await frames(2)
		var drawn := _drawn(pluses)
		var hidden := _drawn(pluses, false)
		check(not drawn.is_empty() and not hidden.is_empty(), "control at %s: some on the floor, some off it" % spot)
		for at in drawn:
			check(room_floor.has_point(at) and not hatch.has_point(at), "at %s: none drawn past the walls or over the hatch: %s" % [spot, at])
		for at in hidden:
			check(not room_floor.grow(-0.45).has_point(at) or hatch.grow(0.45).has_point(at), "at %s: none hidden on the open floor: %s" % [spot, at])
	return true


func test_an_elite_s_denser_and_brighter_a_huge_one_as_dense() -> bool:
	_begin()
	var plain := _enemy(SUPPORT_SCENE, Vector3(-8.0, 0.0, 0.0)) as Support
	var elite := SUPPORT_SCENE.instantiate() as Support
	elite.setup(null, null)
	elite.make_elite()
	elite.position = Vector3(8.0, 0.0, 0.0)
	_world.add_child(elite)
	await physics_frames(2)
	var a := AuraLook.pluses_of(plain)
	var b := AuraLook.pluses_of(elite)
	check(b != null and b.multimesh.instance_count >= roundi(PICK * 1.4), "the elite's denser: %d" % (b.multimesh.instance_count if b != null else 0))
	if b != null:
		var look_a := a.material_override as ShaderMaterial
		var look_b := b.material_override as ShaderMaterial
		check(float(look_b.get_shader_parameter(&"arm")) > float(look_a.get_shader_parameter(&"arm")) and float(look_b.get_shader_parameter(&"strength")) >= float(look_a.get_shader_parameter(&"strength")), "and brighter")
	# A huge aura (the fused's 13.5 m): as many a square metre, MOST at most - its spread as even.
	var huge := 13.5
	var count := PLUSES.count_for(huge, false)
	check_eq(count, mini(roundi(PLUSES.DENSITY * PI * huge * huge), PLUSES.MOST), "the fused's: as dense, MOST at most")
	check_near(float(PLUSES.count_for(8.0, false)) / (PI * 64.0), PLUSES.DENSITY, "8 m: as many a square metre", 0.01)
	var started := Time.get_ticks_usec()
	var spread := PLUSES.pattern(count, huge)
	print("    the fused's %d pluses spread in %.1f ms" % [spread.size(), (Time.get_ticks_usec() - started) / 1000.0])
	check_eq(spread.size(), count, "its spread fits them all")
	return true


## §8як.18 as before: those in the aura wear its pulsing rim.
func test_the_rage_of_those_in_it_as_before() -> bool:
	_begin()
	var creep := _enemy(CREEP_SCENE, Vector3(2.0, 0.0, 0.0))
	_enemy(SUPPORT_SCENE, Vector3.ZERO)
	await physics_frames(3)
	check(creep.in_aura(), "control: in the aura")
	var looks := creep.find_children("*", "CharacterVisual", true, false)
	if looks.is_empty() or not (looks[0] as CharacterVisual).has_model():
		return true
	var worn := false
	for node in (looks[0] as CharacterVisual).model.find_children("*", "MeshInstance3D", true, false):
		if not String(node.name).ends_with("Xray") and (node as MeshInstance3D).material_overlay == AuraLook.glow():
			worn = true
	check(worn, "§8як.18 its pulsing rim, as before")
	return true


func test_its_death_blows_them_out_with_the_torn_ring() -> bool:
	_begin()
	var support := _enemy(SUPPORT_SCENE, Vector3.ZERO) as Support
	await physics_frames(3)
	# A room of 8 by 8: the aura's 5 m past its walls - some pluses would fly over them.
	var layout := RoomLayout.new()
	layout.size = Vector2(8.0, 8.0)
	AuraLook.clip(support.get_node(NodePath(AuraLook.RING_NAME)) as MeshInstance3D, layout, Vector3.ZERO)
	var before := _drawn(AuraLook.pluses_of(support)).size()
	support.health.apply_hit(HitInfo.make(999.0, HitInfo.KIND_MELEE))
	await physics_frames(2)
	var burst := _world.get_node_or_null(NodePath(AuraLook.BURST_NAME))
	check(burst != null, "control: the ring torn (AuraBurst)")
	var blown := burst.get_node_or_null(NodePath(PLUSES.NAME)) as MultiMeshInstance3D if burst != null else null
	check(blown != null, "its pluses blown out with it")
	if blown == null:
		return true
	var flying := _drawn(blown)
	check(not flying.is_empty() and flying.size() < before, "control: some blown, those by the walls not: %d of %d" % [flying.size(), before])
	for at in flying:
		check(layout.bounds().has_point(at + at.normalized() * PLUSES.BLOW_M), "none flies past a wall: %s" % at)
	var look := blown.material_override as ShaderMaterial
	await seconds(AuraLook.BURST_SEC * 0.5)
	var half := float(look.get_shader_parameter(&"burst"))
	check(half > 0.2 and half < 0.9 and float(look.get_shader_parameter(&"blow_m")) >= 2.0, "blown out, fading: %.2f of the way" % half)
	await seconds(AuraLook.BURST_SEC)
	check(_world.get_node_or_null(NodePath(AuraLook.BURST_NAME)) == null, "and gone with the ring")
	return true
