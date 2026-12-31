## Rules §8яу.60а: a shot's multiplier (its level, its overclock, «Встречный план», the cap) is its own shot's - the
## ram's sweeps keep it through the flight; a blow the shot did not deal itself («Обратная связь»'s phantom burst,
## «Хронослед») strikes by its own numbers; a module fired mid-flight changes neither the flight's strength nor its
## reach. On the rewards' drum, the hero at the origin aiming -Z.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const DashUps := preload("res://run/dash_upgrades.gd")
const LEVELS := preload("res://drum/module_levels.gd")
const SOURCE := &"test_shot_scale"
const HP := 100000.0
const AHEAD := Vector3(0.0, 0.0, -1.0)

var _player: Player
var _rig: Stage.DrumRig
var _hits: Array[HitInfo] = []
## The run whose cards the dash's two ask about (RunState.has_card).
var _run := RunState.new()


func cleanup() -> void:
	super.cleanup()
	Upgrades.clear()
	Tuning.remove_modifiers(SOURCE)
	Tuning.remove_modifiers(LEVELS.SOURCE)
	if Events.enemy_hit.is_connected(_on_hit):
		Events.enemy_hit.disconnect(_on_hit)


## A floor, the hero, the rewards' drum with `ids` in chambers 1, 2 ...; in a fight.
func _stage(ids: Array[StringName] = []) -> void:
	_run = RunState.new()
	var body := StaticBody3D.new()
	body.collision_layer = Layers.WORLD
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(40.0, 1.0, 40.0)
	shape.shape = box
	body.add_child(shape)
	add_node(body)
	body.global_position = Vector3(0.0, -0.5, 0.0)
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_player.global_position = Vector3.ZERO
	_player.set_aim_override(AHEAD)
	var holder := Node.new()
	add_node(holder)
	_rig = Stage.add_drum(holder, _player, func() -> RunState: return _run)
	var rng := RandomNumberGenerator.new()
	rng.seed = 112
	_rig.drum.setup(rng)
	_rig.drum.combat_active = true
	for i in ids.size():
		_rig.drum.install(i + 1, ids[i])
	_hits.clear()
	Events.enemy_hit.connect(_on_hit)


func _on_hit(_enemy: Node3D, hit: HitInfo) -> void:
	_hits.append(hit)


func _creep(at: Vector3, hp: float = HP) -> Enemy:
	var enemy := CREEP_SCENE.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = at
	add_node(enemy)
	enemy.health.max_hp = hp
	enemy.health.reset()
	return enemy


## `id` of the drum raised to `level` (the choice's way: one up at a time), its numbers laid.
func _raise(id: StringName, level: int) -> void:
	while _rig.drum.drum.level_of(id) < level:
		check(_rig.drum.drum.raise_level(id, LEVELS.TOP), "control: «%s» up to %d" % [id, _rig.drum.drum.level_of(id) + 1])
	Events.drum_changed.emit()


## Module `id` cast now, from an overclocked chamber if `overclocked` (§8яу.3).
func _cast(id: StringName, overclocked: bool) -> void:
	_rig.drum.casting_overclocked = overclocked
	_rig.effects.cast(id)
	_rig.drum.casting_overclocked = false


## Till his flight is over (60 frames at most), and a tick more. It begins at the step after the cast.
func _land() -> void:
	for frame in 3:
		if _player.is_launching():
			break
		await physics_frames(1)
	for frame in 60:
		if not _player.is_launching():
			break
		await physics_frames(1)
	await physics_frames(1)


func _knob(key: StringName) -> float:
	return Tuning.f(key, LEVELS.default_of(key))


## An overclocked ram kills a phantom; «Обратная связь» at level 3 bursts it by its own number, not ×1.5.
func test_a_phantom_the_ram_kills_bursts_by_its_own_number() -> bool:
	_stage([&"whisper"])
	_raise(&"whisper", 3)
	var burst := _knob(&"aug/whisper/burst")
	check(burst > 0.0, "control: at level 3 the phantom bursts")
	var phantom := _creep(Vector3(0.0, 0.0, -3.0), 10.0)
	phantom.set_meta(Phantom.META, true)
	# Off the overclocked lane (half of mod/ram_width ×1.25), within the burst's radius of the phantom.
	var near := _creep(Vector3(1.6, 0.0, -3.0))
	await physics_frames(2)
	_cast(&"ram", true)
	await _land()
	check(not is_instance_valid(phantom) or phantom.health.is_dead(), "control: the ram killed the phantom")
	check_near(HP - near.health.hp, burst * PlayerDamage.scale(),
		"§8яу.60а the burst %.0f by its card, not ×1.5 of the ram's overclock: %.2f" % [burst, HP - near.health.hp], 0.01)
	return true


## «Встречный план»'s ram (×2); an overclocked module fired mid-flight (×1.5, its metres ×1.25): the rest of the
## sweeps still ×2, the lane as wide as it was.
func test_a_module_fired_mid_flight_leaves_the_ram_its_strength_and_its_width() -> bool:
	_stage()
	var damage := _knob(&"mod/ram_damage")
	var half := _knob(&"mod/ram_width") * 0.5
	var early := _creep(Vector3(-0.3, 0.0, -1.0))
	var late := _creep(Vector3(-0.3, 0.0, -5.5))
	var edge := _creep(Vector3(half + 0.1, 0.0, -4.0))
	await physics_frames(2)
	_rig.effects.next_scale = 2.0
	_cast(&"ram", false)
	await physics_frames(3)
	check(_player.is_launching() and _player.global_position.z > -3.5, "control: mid-flight, short of the later two: %s" % _player.global_position)
	_cast(&"stim", true)
	await _land()
	var plan := damage * 2.0 * PlayerDamage.scale()
	check_near(HP - early.health.hp, plan, "control: the plan's ram ×2 before the stim", 0.01)
	check_near(HP - late.health.hp, plan, "§8яу.60а after the stim fired mid-flight still ×2: %.1f" % (HP - late.health.hp), 0.01)
	check_near(HP - edge.health.hp, 0.0, "§8яу.60а the lane as wide as it was: one %.1f m off its axis untouched" % (half + 0.1))
	return true


## «Хронослед»'s strip ticks while an overclocked ram flies: each tick chronotrail/dps × its tick, not ×1.5.
func test_the_chronotrail_ticks_by_its_own_number_while_an_overclocked_ram_flies() -> bool:
	_stage()
	var taken := {&"chronotrail": 1}
	_run.upgrades.assign(taken)
	Upgrades.apply(taken)
	check(_rig.dash_ups.trail_on(), "control: «Хронослед» taken")
	var inside := _creep(Vector3(1.4, 0.0, 0.5))
	await physics_frames(3)
	check(_player.dash_toward(Vector3.RIGHT), "control: a dash")
	for frame in 60:
		if not _player.is_dashing():
			break
		await physics_frames(1)
	check(_player.global_position.x > 3.0, "control: the dash took him clear of the lane's reach of it: %s" % _player.global_position)
	var tick := DashUps.trail_dps() * DashUps.TICK
	_hits.clear()
	_cast(&"ram", true)
	var ticks: Array[float] = []
	for frame in 60:
		await physics_frames(1)
		for hit: HitInfo in _hits:
			if hit.tag == DashUps.TRAIL_TAG:
				ticks.append(hit.amount)
		_hits.clear()
		if not _player.is_launching():
			break
	check(not ticks.is_empty(), "control: the strip ticked on the one in it during the flight")
	check(inside.health.hp < HP, "control: it stands in the strip")
	for amount: float in ticks:
		check_near(amount, tick * PlayerDamage.scale(), "§8яу.60а a tick %.2f by its card, not ×1.5 of the ram's overclock: %.2f" % [tick, amount], 0.01)
	return true
