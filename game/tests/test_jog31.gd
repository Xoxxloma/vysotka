## Rules §8ям.11 (task 31.16): «Бег трусцой». In its room the hero standing
## idle (slower than 0.5 m/s, doing nothing) longer than decree/jog_grace 0.5 s (31.16b)
## takes decree/jog_dps 3 a second as a hazard's harm; a swing, a grab, a throw,
## the strike, a shot, a stun, E - and 0.3 s after - are not idle; from 0.5 s
## idle the floor under him warms (a dark amber) and burns red by the second,
## a haze over it; the enemies as ever; the record: idle_damage.
extends TestCase

const MAIN_SCENE := preload("res://main.tscn")
const JOG := preload("res://run/decrees/jog.gd")
const SOURCE := &"test_jog31"
const TICK := 1.0 / 60.0

var _scene: Node
var _director: RunDirector


func cleanup() -> void:
	Input.action_release(&"move_right")
	if _scene != null and is_instance_valid(_scene):
		if _scene.get_parent() != null:
			_scene.get_parent().remove_child(_scene)
		_scene.free()
	_scene = null
	_director = null
	Tuning.remove_modifiers(SOURCE)
	if tree != null:
		tree.paused = false
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## Tier 1's first room, its creeps harmless and slow to die: the decree in it.
func _jog() -> Decree:
	_knob(&"run/tiers", 1.0)
	_knob(&"creep/hp", 5000.0)
	_knob(&"creep/damage", 0.0)
	_knob(&"player/max_hp", 1000.0)
	(load("res://main.gd") as GDScript).set(&"pending_seed", 31016)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(4)
	_director = _scene.get(&"director")
	var waited := 0
	while _director.state != RunDirector.State.FIGHT and waited < 600:
		await physics_frames(1)
		waited += 1
	return _director.start_decree(Decree.JOG)


func _hero() -> Player:
	return _scene.get(&"player") as Player


func test_the_numbers() -> bool:
	check_near(JOG.TUNING_OWN[&"decree/jog_grace"], 0.5, "§8ям.11 (31.16b, question 46) 0.5 s of grace")
	check_near(JOG.TUNING_OWN[&"decree/jog_dps"], 3.0, "§8ям.11 3 a second")
	check_near(JOG.TUNING_OWN[&"decree/jog_trail_sec"], 2.0, "§8ям.11 (31.16b) the trail 2 s")
	check_near(JOG.TRAIL_RADIUS, 1.0, "§8ям.11 (31.16b) the trail a circle of 1 m")
	check_near(JOG.IDLE_SPEED, 0.5, "§8ям.11 idle under 0.5 m/s")
	check_near(JOG.BUSY_AFTER, 0.3, "§8ям.11 0.3 s after an act")
	check_near(JOG.HEAT_SHARE, 0.5, "the floor warms from half the grace")
	check(Decree.exists(Decree.JOG), "its script there")
	return true


## Standing: warm from 0.25 s, red by 0.5 s, then 3 a second; the creeps untouched.
func test_standing_burns() -> bool:
	var decree := await _jog()
	check(decree != null and decree.is_begun(), "control: started")
	var hero := _hero()
	var hp := hero.health.hp
	var creeps := {}
	for enemy in get_tree_enemies():
		creeps[enemy] = (enemy as Enemy).health.hp
	await seconds(0.32)
	var spot: MeshInstance3D = decree.call(&"spot")
	check(spot != null and spot.visible, "§8ям.11 from 0.25 s the floor under him warms")
	var warm := (spot.material_override as StandardMaterial3D).albedo_color
	check(warm.r > warm.g and warm.v < 0.6, "a dark amber first: %s" % warm)
	check_near(hero.health.hp, hp, "no harm before 0.5 s", 0.001)
	await seconds(0.23)
	var hot := (spot.material_override as StandardMaterial3D).albedo_color
	check(hot.h < 0.04 or hot.h > 0.96, "§8ям.11 the red by half a second: %s" % hot)
	var at := hero.health.hp
	await seconds(2.0)
	check_near(at - hero.health.hp, 6.0, "§8ям.11 3 a second standing", 1.6)
	check_near(float(decree.counters.get("idle_damage", 0.0)), hp - hero.health.hp, "§8ям.11 its record: idle_damage", 0.01)
	for enemy: Enemy in creeps:
		if is_instance_valid(enemy):
			check_near(enemy.health.hp, float(creeps[enemy]), "§8ям.11 the enemies as ever", 0.001)
	return true


## Running: never idle, no harm, no heat.
func test_running_no_harm() -> bool:
	var decree := await _jog()
	var hero := _hero()
	var hp := hero.health.hp
	var hottest := -1.0
	for i in 120:
		var right := i % 60 < 30
		Input.action_release(&"move_left" if right else &"move_right")
		Input.action_press(&"move_right" if right else &"move_left")
		await physics_frames(1)
		hottest = maxf(hottest, float(decree.call(&"heat")))
	Input.action_release(&"move_right")
	Input.action_release(&"move_left")
	check_near(hero.health.hp, hp, "§8ям.11 on the move: no harm", 0.001)
	check(hottest < 0.0, "no heat under him on the move")
	return true


## Swinging the fists every 0.25 s standing: not idle.
func test_acting_is_not_idle() -> bool:
	var decree := await _jog()
	var hero := _hero()
	var hp := hero.health.hp
	for i in 12:
		Events.player_swung.emit()
		await seconds(0.25)
	check_near(hero.health.hp, hp, "§8ям.11 the fists' series: not idle", 0.001)
	check(float(decree.get(&"idle")) < 0.3, "idle never past the 0.3 s after a swing")
	return true


## 31.16b (question 46): where he stood burning burns on decree/jog_trail_sec 2 s
## after he left it - not on his way off, the same harm when he comes back (busy
## there, swinging: the trail's own harm, not standing's); then nothing.
func test_the_trail_burns_on_where_he_stood() -> bool:
	var decree := await _jog()
	var hero := _hero()
	await seconds(1.0)
	check(float(decree.get(&"idle")) > 0.5, "control: burning where he stands")
	var stood := hero.global_position
	Events.player_swung.emit()
	hero.teleport(stood + Vector3(3.0, 0.0, 0.0))
	await physics_frames(2)
	var trails: Array = decree.call(&"trails")
	check_eq(trails.size(), 1, "§8ям.11 the trail where he stood")
	if trails.is_empty():
		return true
	check(Vector2(trails[0]["at"].x - stood.x, trails[0]["at"].z - stood.z).length() < 0.05, "at its spot")
	var aside := hero.health.hp
	for i in 2:
		Events.player_swung.emit()
		await seconds(0.25)
	check_near(hero.health.hp, aside, "aside of it: no harm", 0.001)
	check_near(float(decree.counters.get("trail_damage", -1.0)), 0.0, "none on his way off", 0.001)
	hero.teleport(stood)
	var back := hero.health.hp
	for i in 4:
		Events.player_swung.emit()
		await seconds(0.25)
	check(back - hero.health.hp >= 1.4, "§8ям.11 back on it, busy: it burns (%.2f)" % (back - hero.health.hp))
	check(float(decree.counters.get("trail_damage", 0.0)) >= 1.4, "its record: trail_damage %.2f" % float(decree.counters.get("trail_damage", 0.0)))
	for i in 3:
		Events.player_swung.emit()
		await seconds(0.25)
	check((decree.call(&"trails") as Array).is_empty(), "§8ям.11 its 2 s over: gone")
	var later := hero.health.hp
	for i in 3:
		Events.player_swung.emit()
		await seconds(0.25)
	check_near(hero.health.hp, later, "then nothing there", 0.001)
	return true


func get_tree_enemies() -> Array[Node]:
	return tree.get_nodes_in_group(Groups.ENEMIES)
