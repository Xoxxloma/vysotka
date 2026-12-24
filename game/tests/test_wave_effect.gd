extends TestCase
## «Импульс Гарина» (rules §3а, the module table: «громилу — урон и толчок 7 м/с») on the heavy bodies: every
## heavy one - each role of the heavy slot (RoleDef.HEAVY: the brute, the loader, the nomenklatura man, the
## piano) and the nomenklatura chief - is thrown at the brute's 7 m/s whatever its weight; the crowd at 14.
## The real player at the origin, his effects and the enemies' own scenes, on the game's defaults.

const PLAYER_SCENE := preload("res://player/player.tscn")
const DUMMY_SCENE := preload("res://enemies/dummy.tscn")
## The heavy push of the rules (§3а), m/s; the crowd's.
const HEAVY_PUSH := 7.0
const CROWD_PUSH := 14.0
## Each body this far from the hero (within the wave's 5 m), each on its own bearing: none bumps another.
const OFF := 3.0

var _player: Player
var _effects: ModuleEffects


func _stage() -> void:
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	var controller := DrumController.new()
	add_node(controller)
	_effects = ModuleEffects.new()
	add_node(_effects)
	_effects.setup(controller, _player)


## The heavy roles: the heavy slot's of the registry and the chief (a room's boss, a nomenklatura man's body).
static func _heavy_roles() -> Array[StringName]:
	var out: Array[StringName] = []
	for def: RoleDef in Roles.all():
		if def.slot == RoleDef.HEAVY:
			out.append(def.id)
	out.append(Roles.CHIEF)
	return out


## Role `role`'s body `at`, its own scene.
func _body(role: StringName, at: Vector3) -> Enemy:
	var enemy := (load(Roles.scene_of(role)) as PackedScene).instantiate() as Enemy
	enemy.position = at
	add_node(enemy)
	return enemy


func test_the_wave_throws_every_heavy_body_at_the_brute_s_7_mps() -> bool:
	_stage()
	var roles := _heavy_roles()
	check(roles.size() >= 5, "control: the heavy roles - the brute, the loader, the nomenklatura man, the piano, the chief: %s" % [roles])
	var bodies: Array[Enemy] = []
	for i in roles.size():
		var bearing := TAU * float(i) / float(roles.size() + 1)
		bodies.append(_body(roles[i], Vector3(OFF, 0.0, 0.0).rotated(Vector3.UP, bearing)))
	var crowd := DUMMY_SCENE.instantiate() as Dummy
	crowd.respawn = false
	crowd.position = Vector3(OFF, 0.0, 0.0).rotated(Vector3.UP, TAU * float(roles.size()) / float(roles.size() + 1))
	add_node(crowd)
	crowd.health.max_hp = 1000.0
	crowd.health.reset()
	await physics_frames(2)
	_effects.cast(&"wave")
	for i in bodies.size():
		var body := bodies[i]
		check(is_instance_valid(body) and not body.health.is_dead(), "control: the %s lives through the wave" % roles[i])
		if not is_instance_valid(body):
			continue
		check(body.health.hp < body.health.max_hp, "§3а the wave strikes the %s" % roles[i])
		var push := body.knockback_velocity()
		check_near(push.length(), HEAVY_PUSH, "§3а the wave throws the %s at the heavy push, 7 m/s: %.2f" % [roles[i], push.length()], 0.01)
		check(push.dot(Shot.flat(body.global_position)) > 0.0, "§3а the %s away from the hero" % roles[i])
	check_near(crowd.knockback_velocity().length(), CROWD_PUSH, "§3а the crowd at 14 m/s", 0.01)
	return true
