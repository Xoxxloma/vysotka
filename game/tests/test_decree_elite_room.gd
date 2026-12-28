## Rules §8ям.1, the full alarm: every decree of a tier may stand in a room with an elite and keeps him himself - his role, his health, once, his container dropped when he falls - and the room clears.
## «Приём по записи» lets the ordinary ones go at its end; the elite stays till he is down.
extends TestCase

const MAIN_SCENE := preload("res://main.tscn")
const MAIN := preload("res://main.gd")
const RunSteps := preload("res://tests/stubs/run_steps.gd")
const CHIEF := preload("res://run/chief_room.gd")
const SOURCE := &"test_decree_elite_room"
const APPOINTMENT := &"appointment"
## The player's own offer in a cleared room, never the alarm's: its waves are the room's again, the elite too.
const NOT_LAID: Array[StringName] = [&"overtime"]
const SEED := 11320
const STEPS := 60 * 90

## A room fought out: its elites as they came ({role, hp}), whether it cleared, the containers on its floor.
class Fought:
	var elites: Array = []
	var cleared: bool = false
	var drops: int = 0


var _scene: MAIN
var _director: RunDirector
var _came: Array[Enemy] = []


func cleanup() -> void:
	_drop_scene()
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	if tree != null:
		tree.paused = false
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


func _drop_scene() -> void:
	if _scene != null and is_instance_valid(_scene):
		if _scene.get_parent() != null:
			_scene.get_parent().remove_child(_scene)
		_scene.free()
	_scene = null


## The real run on `tier`, at its first elite room that is not the chief's; false with none.
func _open(tier: int, run_seed: int) -> bool:
	# A hero no blow of the room fells while the test counts, the reception shorter than a test's patience.
	_knob(&"player/max_hp", 1000000.0)
	_knob(&"decree/appointment_sec", 12.0)
	_knob(&"run/tiers", 4.0)
	_knob(&"run/start_tier", float(tier))
	MetaStore.reach_tier(tier)
	MAIN.pending_seed = run_seed
	_scene = MAIN_SCENE.instantiate() as MAIN
	add_node(_scene)
	await physics_frames(4)
	_director = _scene.director
	await RunSteps.past_the_intro(_director)
	var plan := _director.plan()
	for index in plan.size():
		if plan.type_of(index + 1) == Tiers.ELITE and not CHIEF.is_chief(plan.rooms[index]):
			_director.run.room = index + 1
			return true
	return false


## The room begun again with `decree` (&"" plain): who comes is written down.
func _begin(decree: StringName) -> void:
	_knob(&"decree/force", float(Decree.in_order().find(decree) + 1))
	_came.clear()
	var waves := _waves()
	if not waves.enemy_spawned.is_connected(_on_came):
		waves.enemy_spawned.connect(_on_came)
	_director.start_room()
	await RunSteps.room_built(_director)


func _waves() -> WaveDirector:
	return _director.services.rooms.port.scene.waves()


func _on_came(body: Node3D) -> void:
	if body is Enemy:
		_came.append(body as Enemy)


func _kill(enemy: Enemy) -> void:
	if not enemy.is_active():
		return
	var blow := HitInfo.make(enemy.health.hp + enemy.health.armor + 1.0, HitInfo.KIND_MELEE, _scene.player)
	blow.true_damage = true
	enemy.health.apply_hit(blow)


## The fight to its end, every one struck down as he stands up.
func _fight() -> Fought:
	var elites := {}
	var steps := 0
	while _director.state == RunDirector.State.FIGHT and steps < STEPS:
		await physics_frames(1)
		steps += 1
		for enemy in _came:
			if is_instance_valid(enemy) and enemy.is_elite:
				elites[enemy.get_instance_id()] = {"role": enemy.role, "hp": enemy.health.max_hp}
		for body in _waves().get_enemies():
			var enemy := body as Enemy
			if enemy != null and is_instance_valid(enemy):
				_kill(enemy)
	var out := Fought.new()
	out.elites = elites.values()
	out.cleared = _director.state != RunDirector.State.FIGHT
	out.drops = _of_elites().size()
	return out


## The containers lying in the room, the choice after the run's first fight (§8яяг.4) not among them.
func _of_elites() -> Array[AugmentPickup]:
	return _director.get_augment_pickups().filter(func(each: AugmentPickup) -> bool: return each.own_of == &"")


func _close_scene() -> void:
	_drop_scene()
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	await physics_frames(2)


## The tier's elite room fought out under `decree`, each time from the same run anew.
func _room_of(tier: int, decree: StringName) -> Fought:
	var found: bool = await _open(tier, SEED + tier)
	check(found, "control: tier %d has an elite room" % tier)
	if not found:
		return Fought.new()
	await _begin(decree)
	check_eq(_director.decree_id(), decree, "control: tier %d: «%s» stands" % [tier, decree])
	var out := await _fight()
	await _close_scene()
	return out


func test_every_decree_keeps_the_elite() -> bool:
	for tier: int in [1, 2, 3, 4]:
		var plain := await _room_of(tier, &"")
		check(plain.cleared and not plain.elites.is_empty() and plain.drops > 0, "control: tier %d's plain room clears, its elite and his container there" % tier)
		for id in Decree.open_on(tier):
			if NOT_LAID.has(id):
				continue
			var fight := await _room_of(tier, id)
			var tag := "tier %d %s" % [tier, id]
			check(fight.cleared, "%s: the room clears" % tag)
			check_eq(fight.elites, plain.elites, "%s: the room's elite, himself and once" % tag)
			check_eq(fight.drops, plain.drops, "%s: his container" % tag)
	return true


## The hero waits the reception out with the elite alive: the ordinary ones go, the elite does not, nobody else comes,
## and the room is over with him, his container on the floor.
func test_the_reception_does_not_let_the_elite_go() -> bool:
	for tier: int in [3, 4]:
		var found: bool = await _open(tier, SEED + tier)
		check(found, "control: tier %d has an elite room" % tier)
		if not found:
			continue
		await _begin(APPOINTMENT)
		var steps := 0
		while _waves().get_enemies().size() + _waves().pending_count() > 0 and steps < 60 * 14:
			await physics_frames(1)
			steps += 1
		var left := _waves().get_enemies()
		check_eq(left.size(), 1, "tier %d: one stays past the time" % tier)
		check(left.size() == 1 and (left[0] as Enemy).is_elite, "tier %d: the elite" % tier)
		check_eq(_director.state, RunDirector.State.FIGHT, "tier %d: the fight is on" % tier)
		await physics_frames(60 * 5)
		check_eq(_waves().get_enemies().size() + _waves().pending_count(), 1, "tier %d: nobody comes any more" % tier)
		if left.size() == 1:
			_kill(left[0] as Enemy)
		steps = 0
		while _director.state == RunDirector.State.FIGHT and steps < 60 * 10:
			await physics_frames(1)
			steps += 1
		check(_director.state != RunDirector.State.FIGHT, "tier %d: the room is over with him" % tier)
		check_eq(_of_elites().size(), 1, "tier %d: his container" % tier)
		await _close_scene()
	return true
