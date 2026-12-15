## Rules §8яо.1, task 34.1 («Манекен», `decoy`): an aimed chamber - the first press
## aims (its circle the decoy's reach, decoy/radius 8 m), the second sets the hero's
## grey projection at the aim (Decoy). For decoy/sec 4 s the enemies within 8 m of
## it have it for their target (the melee strike it - it takes nothing; the
## shooters aim at it), those past 8 m the hero; the bosses never; one whose target
## is not the hero is let be; then it breaks up and they have the hero again. Its
## look: the hero's model, every surface the projection's grey - no teal, red or violet.
extends TestCase

const SOURCE := &"test_decoy34"
const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const SHOOTER_SCENE := preload("res://enemies/shooter.tscn")

var _player: Player
var _controller: DrumController
var _effects: ModuleEffects
var _strike: Strike
var _struck: int = 0


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	Tuning.set_value(&"drum/preset", 1.0)
	super()


func _stage() -> void:
	Tuning.set_value(&"drum/enabled", 1.0)
	Tuning.set_value(&"drum/preset", float(DrumPresets.LOOP))
	DrumController.numbers_of = -99
	Tuning.add_modifier(SOURCE, &"run/rewards", Tuning.Op.SET, 1.0)
	Tuning.add_modifier(SOURCE, &"run/structure", Tuning.Op.SET, 1.0)
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_player.set_aim_override(Vector3(0.0, 0.0, -1.0))
	var holder := Node.new()
	add_node(holder)
	var rig := Stage.add_drum(holder, _player)
	_controller = rig.drum
	_effects = rig.effects
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	_controller.setup(rng)
	_controller.combat_active = true
	_controller.install(1, &"decoy")
	_controller.drum.hammer = 1
	_strike = _player.find_child("Strike", true, false) as Strike


func _enemy(scene: PackedScene, at: Vector3, target: Node3D) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(target, null)
	enemy.position = at
	add_node(enemy)
	return enemy


## Aimed and set: the decoy that stands.
func _set_decoy() -> Decoy:
	_strike.press()
	await physics_frames(2)
	check(_strike.is_aiming(), "§8яо.1 the first press: the aim open")
	var marker: Variant = _effects.get(&"_marker")
	if marker is Node3D:
		check_near((marker as Node3D).global_transform.basis.get_scale().x, 8.0, "§8яо.1 its circle the decoy's reach, 8 m", 0.05)
	_strike.press()
	await physics_frames(2)
	var found := _player.get_tree().get_nodes_in_group(Decoy.GROUP)
	check_eq(found.size(), 1, "§8яо.1 the second press: the projection stands")
	return found[0] as Decoy if not found.is_empty() else null


func test_the_enemies_near_it_have_it_for_their_target_four_seconds() -> bool:
	_stage()
	await physics_frames(3)
	var decoy := await _set_decoy()
	if decoy == null:
		return true
	var at := decoy.global_position
	check(at.distance_to(_effects.throw_point()) < 0.6 or at.distance_to(_player.global_position) > 1.0, "control: at the aim, off the hero")
	decoy.health.dodged.connect(func(_hit: HitInfo) -> void: _struck += 1)
	var near := _enemy(CREEP_SCENE, at + Vector3(1.2, 0.0, 0.0), _player)
	var shooter := _enemy(SHOOTER_SCENE, at + Vector3(-5.0, 0.0, 2.0), _player)
	var far := _enemy(CREEP_SCENE, at + Vector3(0.0, 0.0, -9.5), _player)
	var taken := _enemy(CREEP_SCENE, at + Vector3(0.0, 0.0, 2.0), null)
	await physics_frames(3)
	check(near.target == decoy, "§8яо.1 a creep 1.2 m off it: its target the projection")
	check(shooter.target == decoy, "§8яо.1 a shooter 5.4 m off it: aims at the projection")
	check(far.target == _player, "§8яо.1 one 9.5 m off it: the hero")
	check(taken.target == null, "§8яо.1 one with no hero for its target (the Queue's taker): let be")
	check(near.has_live_target(), "control: the projection a live target")
	var hero_hp := _player.health.hp
	await seconds(3.0)
	check(near.target == decoy and shooter.target == decoy, "§8яо.1 still at 3 s")
	check(_struck > 0, "§8яо.1 the blows hit it (the creep's, the shooter's rivets): %d" % _struck)
	check_near(decoy.health.hp, decoy.health.max_hp, "§8яо.1 no health to lose")
	check_near(_player.health.hp, hero_hp, "control: the hero far off, untouched")
	await seconds(1.5)
	check(near.target == _player and shooter.target == _player, "§8яо.1 after 4 s: the hero again")
	await seconds(0.6)
	check(not is_instance_valid(decoy) or decoy.is_queued_for_deletion(), "§8яо.1 it broke up")
	return true


func test_its_look_the_hero_in_grey() -> bool:
	_stage()
	await physics_frames(3)
	var decoy := await _set_decoy()
	if decoy == null:
		return true
	var look := _player.get_node_or_null(^"Look") as CharacterVisual
	var meshes := decoy.find_children("*", "MeshInstance3D", true, false)
	if look != null and look.has_model():
		var skinned := meshes.filter(func(node: Node) -> bool: return (node as MeshInstance3D).skin != null or (node as MeshInstance3D).skeleton != NodePath())
		check(not skinned.is_empty(), "§8яо.1 the hero's model in it, posed on its bones: %d meshes" % meshes.size())
	for node in meshes:
		var material := (node as MeshInstance3D).material_override as ShaderMaterial
		check(material != null, "§8яо.1 %s: the projection's material" % node.name)
		if material == null:
			continue
		var color: Color = material.get_shader_parameter(&"color")
		check(color.s < 0.1, "§8яо.1 %s grey: no teal, red or violet (%s)" % [node.name, color])
	return true


## The bosses never see it (the Trio, the Brigade's workers, the roof's core and
## antennas, the Host); an ordinary enemy - the retinue - does.
func test_the_bosses_never_see_it() -> bool:
	for boss: Enemy in [Boss.new(), BrigadeWorker.new(), HouseCore.new(), RoofAntenna.new(), Host.new()]:
		check(Decoy.ignores(boss), "§8яо.1 %s never sees it" % boss.get_script().get_global_name())
		boss.free()
	var creep := CREEP_SCENE.instantiate() as Enemy
	check(not Decoy.ignores(creep), "§8яо.1 the retinue does")
	creep.free()
	return true
