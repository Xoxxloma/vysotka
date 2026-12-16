## Task 71 (the author on the blasts: «визуально это сейчас просто круг»): after the
## dash's two (70.4), the last three blasts drawn as ModuleEffects.wave_at's flat ring
## in the hero's teal get their own looks (art/burst_looks.gd) - «Манекен» level 3's
## burst, «Картечь»'s blow round the hero, «Шёпот» level 3's phantom bursting. Each is
## born at its point, as wide as its radius, no teal and no red (art bible §2: the
## hero's teal stays on him), and goes by itself; wave_at draws nothing of its own.
## The drum's rig as Stage.add_drum lays it, a floor under the hero.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const LOOK := preload("res://art/burst_looks.gd")
const COLORS := preload("res://tests/qa/test_qa_colors.gd")
const SOURCE := &"test_bursts71"
const AT := Vector3(2.0, 0.0, -3.0)

var _player: Player
var _rig: Stage.DrumRig


func cleanup() -> void:
	super.cleanup()
	Upgrades.clear()
	Tuning.remove_modifiers(SOURCE)
	Tuning.set_value(&"drum/preset", 1.0)


## A floor, the hero at the origin aiming -Z, the rewards' drum with `ids` in chambers 1, 2 ...
func _stage(ids: Array[StringName] = []) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = Layers.WORLD
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(40.0, 1.0, 40.0)
	shape.shape = box
	body.add_child(shape)
	add_node(body)
	body.global_position = Vector3(0.0, -0.5, 0.0)
	Tuning.set_value(&"drum/enabled", 1.0)
	Tuning.set_value(&"drum/preset", 3.0)
	DrumController.numbers_of = -99
	Tuning.add_modifier(SOURCE, &"run/rewards", Tuning.Op.SET, 1.0)
	Tuning.add_modifier(SOURCE, &"run/structure", Tuning.Op.SET, 1.0)
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_player.global_position = Vector3.ZERO
	_player.set_aim_override(Vector3.FORWARD)
	_player.health.set_max_hp(100000.0)
	var holder := Node.new()
	add_node(holder)
	_rig = Stage.add_drum(holder, _player)
	var rng := RandomNumberGenerator.new()
	rng.seed = 71
	_rig.drum.setup(rng)
	_rig.drum.combat_active = true
	for i in ids.size():
		_rig.drum.install(i + 1, ids[i])


func _creep(at: Vector3) -> Creep:
	var enemy := CREEP_SCENE.instantiate() as Creep
	enemy.setup(null, null)
	enemy.position = at
	add_node(enemy)
	enemy.health.max_hp = 100000.0
	enemy.health.reset()
	return enemy


func _look(look_name: String) -> Node3D:
	for child in _rig.effects.get_children():
		if child.name == look_name and not child.is_queued_for_deletion():
			return child as Node3D
	return null


func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _colours(node: Node) -> Array[Color]:
	var colours: Array[Color] = []
	if node is GeometryInstance3D:
		var material := (node as GeometryInstance3D).material_override as StandardMaterial3D
		if material != null:
			colours.append(material.albedo_color)
	if node is CPUParticles3D:
		colours.append((node as CPUParticles3D).color)
		var ramp := (node as CPUParticles3D).color_ramp
		if ramp != null:
			colours.append_array(Array(ramp.colors))
	if node is OmniLight3D:
		colours.append((node as OmniLight3D).light_color)
	return colours


## Art bible §2: nothing of the hero's teal or the enemies' red in the look.
func _no_signal_colours(look: Node3D, where: String) -> void:
	var seen := 0
	for node in look.find_children("*", "", true, false):
		for colour in _colours(node):
			seen += 1
			var family := COLORS.signal_of(colour)
			check(family != COLORS.TEAL and family != COLORS.RED, "§2 %s: %s's colour %s is no signal (%s)" % [where, node.name, colour, family])
	check(seen > 3, "control: %s has things to look at (%d colours)" % [where, seen])


## The hero's teal meshes under the effects (the old flat ring was one).
func _teal_meshes() -> int:
	var count := 0
	for node in _rig.effects.find_children("*", "GeometryInstance3D", true, false):
		for colour in _colours(node):
			if COLORS.signal_of(colour) == COLORS.TEAL:
				count += 1
	return count


## The look's ring at full run: its scale is its radius (a ring of radius 1).
func _rim_reach(look: Node3D) -> float:
	var rim := look.get_node_or_null(^"Rim") as Node3D
	check(rim != null, "control: a ring in %s" % look.name)
	return rim.scale.x if rim != null else 0.0


## Born at `at`, no signal colour, its ring out to `radius`, gone by itself in `gone` s.
func _check_look(look: Node3D, at: Vector3, radius: float, gone: float, where: String) -> void:
	check(look != null, "71 %s: its look under the hero's effects" % where)
	if look == null:
		return
	check(_flat_distance(look.global_position, at) < 0.05, "71 %s: born at its point %s: %s" % [where, at, look.global_position])
	check(look.global_position.y < 0.1, "71 %s: on the floor" % where)
	_no_signal_colours(look, where)
	await seconds(0.3)
	if is_instance_valid(look):
		check_near(_rim_reach(look), radius, "71 %s: its ring runs out to the radius %.1f m" % [where, radius], 0.05)
	await seconds(gone)
	check(not is_instance_valid(look) or look.is_queued_for_deletion(), "71 %s: and goes by itself" % where)


func test_wave_at_draws_no_ring_of_its_own() -> bool:
	_stage()
	await physics_frames(2)
	var before := _rig.effects.get_child_count()
	var teal := _teal_meshes()
	_rig.effects.wave_at(AT, 3.0, 1.0, 0.0, &"test")
	await physics_frames(1)
	check_eq(_teal_meshes(), teal, "71 wave_at: no flat teal ring (red on the old code: its Trace in Palette.HERO)")
	check_eq(_rig.effects.get_child_count(), before, "71 wave_at: nothing drawn by it at all - each caller draws its look")
	return true


func test_each_look_at_its_point_as_wide_as_its_radius() -> bool:
	_stage()
	await physics_frames(2)
	for radius: float in [2.0, 3.5]:
		await _check_look(LOOK.decoy(_rig.effects, AT, radius), AT, radius, 1.3, "«Манекен» (%.1f)" % radius)
		await _check_look(LOOK.whisper(_rig.effects, AT, radius), AT, radius, 0.8, "«Шёпот» (%.1f)" % radius)
		var shot := LOOK.buckshot(_rig.effects, AT, radius)
		check(shot != null, "control: «Картечь»'s look")
		if shot == null:
			continue
		# Its pellets fly out to the radius, its pocks lie inside it, most of the way out.
		var pellets := shot.get_node_or_null(^"Pellets") as CPUParticles3D
		check(pellets != null, "71 «Картечь»: pellets")
		if pellets != null:
			var far := pellets.emission_ring_radius + pellets.initial_velocity_max * pellets.lifetime
			check_near(far, radius, "71 «Картечь»: its pellets reach the blow's radius %.1f m" % radius, 0.1)
		var pocks := shot.get_node_or_null(^"Pocks") as Node3D
		check(pocks != null and pocks.get_child_count() >= 8, "71 «Картечь»: pock marks on the floor")
		if pocks != null:
			for pock in pocks.get_children():
				var off := Vector2((pock as Node3D).position.x, (pock as Node3D).position.z).length()
				check(off <= radius and off >= radius * 0.4, "71 «Картечь»: a pock within the radius %.1f m, out from the middle: %.2f" % [radius, off])
		await _check_look(shot, AT, radius, 1.4, "«Картечь» (%.1f)" % radius)
	return true


func test_buckshot_draws_its_blow_round_the_hero() -> bool:
	_stage()
	Upgrades.apply({&"buckshot": 1})
	_creep(Vector3(0.0, 0.0, -1.5))
	await physics_frames(3)
	var teal := _teal_meshes()
	var shots := ModuleDb.ids().filter(func(id: StringName) -> bool: return not ModuleDb.is_passive(id))
	Events.drum_fired.emit({"outcome": &"module", "module": shots[0], "chamber": 0})
	await physics_frames(1)
	check_eq(_teal_meshes(), teal, "71 «Картечь»: no flat teal ring")
	var radius := Tuning.f(&"style/buckshot_radius", 0.0)
	check(radius > 1.0, "control: its radius %.1f" % radius)
	await _check_look(_look(LOOK.BUCKSHOT_NAME), Vector3.ZERO, radius, 1.4, "«Картечь» in play")
	return true


func test_whisper_draws_the_phantom_bursting() -> bool:
	_stage([&"whisper"])
	Tuning.add_modifier(SOURCE, &"aug/whisper/burst", Tuning.Op.SET, 10.0)
	await physics_frames(2)
	check(_rig.augments.has(&"whisper"), "control: «Шёпот» in the drum")
	var phantom := _creep(AT)
	phantom.set_meta(Phantom.META, true)
	await physics_frames(1)
	var teal := _teal_meshes()
	Events.enemy_died.emit(phantom, PlayerDamage.hit(10.0, HitInfo.KIND_MELEE, _player, Vector3.FORWARD, 0.0, &"test"))
	await physics_frames(1)
	check_eq(_teal_meshes(), teal, "71 «Шёпот»: no flat teal ring")
	await _check_look(_look(LOOK.WHISPER_NAME), AT, Augments.WHISPER_RADIUS, 0.8, "«Шёпот» in play")
	return true


func test_decoy_draws_its_burst_where_it_stood() -> bool:
	_stage()
	Tuning.add_modifier(SOURCE, &"decoy/burst", Tuning.Op.SET, 10.0)
	await physics_frames(2)
	var decoy := Node3D.new()
	decoy.add_to_group(Decoy.GROUP)
	add_node(decoy)
	decoy.global_position = AT
	_rig.drum.module_cast.emit(&"decoy")
	await physics_frames(2)
	var teal := _teal_meshes()
	decoy.queue_free()
	await physics_frames(1)
	check_eq(_teal_meshes(), teal, "71 «Манекен»: no flat teal ring")
	await _check_look(_look(LOOK.DECOY_NAME), AT, Tuning.f(&"decoy/burst_radius", 0.0), 1.3, "«Манекен» in play")
	return true
