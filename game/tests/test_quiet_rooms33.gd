## Rules §8ян.2: in the rest, the event and the stairs no enemy ever, on tiers 1 and 2 - as the room begins and two
## seconds on. The fighting room before it ends only with its fused down (§8т.7): alone he keeps its doors shut.
extends TestCase

const MAIN_SCENE := preload("res://main.tscn")
const FUSED_SCENE := preload("res://enemies/fused.tscn")
const SOURCE := &"test_quiet_rooms33"

var _scene: Node
var _director: RunDirector


func pinned() -> Dictionary:
	# The residents' event rooms in the tiers' plans (§8ш.1, the game's 1).
	return {&"tier/event_rooms": 1.0}


func cleanup() -> void:
	_close()
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	super()


func _close() -> void:
	if _scene != null and is_instance_valid(_scene):
		if _scene.get_parent() != null:
			_scene.get_parent().remove_child(_scene)
		_scene.free()
	_scene = null
	_director = null


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


func test_no_enemy_in_a_room_with_no_fight() -> bool:
	_knob(&"wave/spawn_telegraph", 0.0)
	_knob(&"wave/entry_warning", 0.0)
	_knob(&"player/max_hp", 100000.0)
	var seen := {}
	var held := [0]
	for tier: int in [1, 2]:
		await _run(tier, 5)
		var plan := _director.plan()
		var fight := -1
		for room in range(1, plan.size() + 1):
			if Tiers.FIGHTING.has(plan.type_of(room)):
				fight = room
				break
		check(fight > 0, "control: tier %d has a fighting room" % tier)
		for room in range(1, plan.size() + 1):
			var type := plan.type_of(room)
			if Tiers.FIGHTING.has(type) or type == Tiers.BOSS:
				continue
			await _end_with_a_fused(fight, held)
			_director.run.room = room
			_director.start_room()
			await _look("%d·%d %s" % [tier, room, type])
			seen[type] = true
		if tier == 2:
			await _end_with_a_fused(fight, held)
			(_director.services.rooms as Object).call(&"_start_stairs")
			await _look("2·0 stairs")
			seen[&"stairs"] = true
		_close()
	for type: StringName in [Tiers.REST, Tiers.REST_BOSS, Tiers.EVENT, &"stairs"]:
		check(seen.has(type), "control: a room of %s started" % type)
	check(int(held[0]) >= 4, "§8т.7 the fused alone kept the fighting room fighting, then went down: %d times" % held[0])
	return true


## The real scene on `tier`, by `seed`.
func _run(tier: int, seed: int) -> void:
	_knob(&"run/tiers", float(tier))
	_knob(&"run/start_tier", float(tier))
	(load("res://main.gd") as GDScript).set(&"pending_seed", seed)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(4)
	_director = _scene.get(&"director")
	(_scene.get(&"player") as Player).health.invulnerable = true


## Fighting room `room` with a fused of its own (as RoomsPart._place_fused puts him: the director's child, in the
## count); the rest killed as they come till he is alone, the room still fighting; then he goes down and it clears.
func _end_with_a_fused(room: int, held: Array) -> void:
	_director.run.room = room
	_director.start_room()
	await physics_frames(3)
	var waves := _director.ctx.waves as WaveDirector
	var arena := _scene.get(&"arena") as Arena
	var fused := FUSED_SCENE.instantiate() as Fused
	fused.position = arena.to_global(Vector3(0.0, 0.0, -arena.layout.size.y * 0.5 + 2.0))
	fused.setup(_scene.get(&"player") as Player, arena.nav)
	waves.add_child(fused)
	waves.adopt(fused)
	var alone := 0
	for look in 240:
		if _director.state != RunDirector.State.FIGHT or alone >= 6:
			break
		var others := 0
		for enemy in waves.get_enemies():
			if is_instance_valid(enemy) and enemy is not Fused:
				others += 1
				(enemy as Enemy).health.apply_hit(HitInfo.make(99999.0, HitInfo.KIND_AREA))
		alone = alone + 1 if others == 0 and waves.pending_count() == 0 and waves.wave_index >= waves.wave_count - 1 else 0
		await seconds(0.25)
	# The process's first room stands paused, its waves never come: it says nothing of him.
	if alone < 6 or _director.state != RunDirector.State.FIGHT:
		return
	held[0] += 1
	for look in 40:
		if _director.state != RunDirector.State.FIGHT:
			break
		for enemy in waves.get_enemies():
			(enemy as Enemy).health.apply_hit(HitInfo.make(99999.0, HitInfo.KIND_AREA))
		await seconds(0.1)
	check(_director.state != RunDirector.State.FIGHT, "§8т.7 the fused down: room %d is cleared" % room)


## No enemy standing as the room begins, nor two seconds on.
func _look(name: String) -> void:
	await physics_frames(3)
	check(_standing().is_empty(), "33.1 %s as it begins: no enemy - %s" % [name, ", ".join(_standing())])
	await seconds(2.0)
	check(_standing().is_empty(), "33.1 %s two seconds on: no enemy - %s" % [name, ", ".join(_standing())])


func _standing() -> PackedStringArray:
	var out := PackedStringArray()
	for node: Node in _scene.get_tree().get_nodes_in_group(Groups.ENEMIES):
		var enemy := node as Enemy
		if enemy == null or enemy.is_queued_for_deletion() or enemy.health == null or enemy.health.is_dead():
			continue
		out.append("%s %s at %s" % [enemy.role, enemy.name, Vector2(enemy.global_position.x, enemy.global_position.z).snappedf(0.1)])
	return out
