## Task 51.4 (rules §8ям.9; the author on build task-50: «в уровне где пол в воде
## рывки вроде бы восстанавливались просто так» - his record of seed 965097, tier 2's
## room 2, t2_lathe_hall, kept `dashes` 0 of the 5 he made). That very room, the
## flood the plan's own (no F1's force): the decree acts on the hero - his run
## ×`decree/flood_slow`, his dashes ×`decree/flood_water_recharge` 0.25 - and counts
## his dashes, the run's record reading the same numbers; the water stands past the
## fight (his state no longer left as the fight's last frame had it, his dashes
## after it counted - red before task 51: the tick stopped with the fight). The
## lead's rule: an island fills no dash at once (`decree/flood_island_refill` 0 -
## the usual pace there; 1 the rule before).
## Task 51.5 (the author: «в комнатах соседей почему-то звук бега как по воде, так
## же по движущимся лентам на заводе»): the water's loop goes with the flood's room
## (red before: on the run's arena it lapped on in every room after it).
extends TestCase

const MAIN_SCENE := preload("res://main.tscn")
const FLOOD := preload("res://run/decrees/flood.gd")
const SOURCE := &"test_flood51"
const SEED := 965097
const ROOM := 2
const PLACE := &"t2_lathe_hall"
const HARMLESS := {
	&"creep/damage": 0.0, &"brute/damage": 0.0, &"shooter/rivet_damage": 0.0, &"shooter/bottle_damage": 0.0,
	&"t2/enemy_dmg": 0.0, &"player/max_hp": 100000.0, &"wave/spawn_telegraph": 0.0, &"env/count_max": 0.0,
}

var _scene: Node
var _director: RunDirector


func cleanup() -> void:
	if _scene != null and is_instance_valid(_scene):
		if _scene.get_parent() != null:
			_scene.get_parent().remove_child(_scene)
		_scene.free()
	_scene = null
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	if tree != null:
		tree.paused = false
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## The author's run on tier 2, its room 2 in the lathe hall (every other place of
## the tier had), the decree the plan's.
func _the_author_s_room() -> Decree:
	for key: StringName in HARMLESS:
		_knob(key, HARMLESS[key])
	_knob(&"run/tiers", 2.0)
	_knob(&"run/start_tier", 2.0)
	_knob(&"decree/enabled", 1.0)
	MetaStore.reach_tier(2)
	(load("res://main.gd") as GDScript).set(&"pending_seed", SEED)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(4)
	_director = _scene.get(&"director")
	check_eq(_director.run.tier.decree_of(ROOM), Decree.FLOOD, "control: seed %d lays the flood in tier 2's room %d" % [SEED, ROOM])
	for path: StringName in TierPlan.PATHS:
		for template in TierPlan.pool(path, 2):
			for mirrored: bool in [false, true]:
				if template != PLACE or mirrored:
					_director.run.tier_used[TierPlan.room_key(template, mirrored)] = true
	_director.run.room = ROOM
	_director.call(&"_start_tier_room")
	await physics_frames(3)
	check_eq((_scene.get(&"arena") as Arena).layout.id, PLACE, "control: the author's place")
	var decree := _director.decree()
	check(decree != null and decree.id == Decree.FLOOD and decree.is_begun(), "§8ям.9 the plan's flood begun in the room")
	# The enemies stood still: none pushes him while the test waits.
	_waves().process_mode = Node.PROCESS_MODE_DISABLED
	for node in _waves().get_enemies():
		(node as Node).process_mode = Node.PROCESS_MODE_DISABLED
	return decree


func _waves() -> WaveDirector:
	return _director.get(&"_waves") as WaveDirector


func _player() -> Player:
	return _scene.get(&"player") as Player


## The record's counters of the room in progress (RunLog reads the decree's own).
func _recorded() -> Dictionary:
	var room: Dictionary = (_scene.get(&"run_log") as Node).get(&"_room")
	return room.get("decree_stats", {})


## A point of the open water with a dash's length free to the right of it.
func _wet_point(decree: Decree, player: Player) -> Vector3:
	var bounds := (_scene.get(&"arena") as Arena).layout.bounds().grow(-2.0)
	for i in 400:
		var at := Vector3(lerpf(bounds.position.x, bounds.end.x, fposmod(i * 0.37, 1.0)), 0.0, lerpf(bounds.position.y, bounds.end.y, fposmod(i * 0.61, 1.0)))
		var free := true
		for step in 9:
			var point := at + Vector3.RIGHT * 0.5 * step
			free = free and bounds.has_point(Vector2(point.x, point.z)) and bool(decree.call(&"in_water", point)) and not player.body_blocked_at(point)
		if free:
			return at
	return Vector3.INF


func _spend(player: Player) -> void:
	player.set(&"_dash_charges", 0)
	player.set(&"_dash_recharge", 0.0)


func _island(decree: Decree) -> Vector3:
	var islands: Array[Rect2] = decree.get(&"islands")
	return Vector3(islands[0].get_center().x, 0.0, islands[0].get_center().y)


func test_the_author_s_flood_slows_his_dashes_and_counts_them() -> bool:
	_knob(&"player/dash_charges", 2.0)
	var decree := await _the_author_s_room()
	if decree == null:
		return true
	var player := _player()
	var tick := 1.0 / float(Engine.physics_ticks_per_second)
	var cooldown := Tuning.f(&"player/dash_cooldown", 0.6)
	var base := Tuning.base(&"player/speed", 7.0)
	check((decree.get(&"islands") as Array).size() >= 3, "§8ям.9 its islands: %d" % (decree.get(&"islands") as Array).size())
	var wet := _wet_point(decree, player)
	check(wet.is_finite(), "control: open water")
	player.teleport(wet)
	await physics_frames(3)
	check_near(Tuning.f(&"player/speed", 0.0), base * 0.8, "§8ям.9 in the water his run ×0.8")
	check_near(player.dash_recharge_rate, 0.25, "§8ям.9 in the water his dashes at ×0.25 (decree/flood_water_recharge)")
	_spend(player)
	await physics_frames(roundi(1.0 / tick))
	check_near(player.dash_recharge_share(), 0.25 / cooldown, "§8ям.9 a second in the water: %.3f of a charge (%.3f at the usual pace)" % [player.dash_recharge_share(), 1.0 / cooldown], 0.03)
	await physics_frames(roundi((cooldown / 0.25 - 1.0) / tick) + 3)
	check_eq(player.get_dash_charges(), 1, "§8ям.9 a charge back in the water after %.1f s" % (cooldown / 0.25))
	check(player.dash_toward(Vector3.RIGHT), "control: he dashes")
	await physics_frames(20)
	check_near(float(decree.counters.get("dashes", -1.0)), 1.0, "§8ям.9 the record: his dash counted")
	check_near(float(_recorded().get("dashes", -1.0)), 1.0, "§8ям.5 the run's record reads the decree's counters: %s" % [_recorded()])
	return true


func test_an_island_fills_no_dash_at_once() -> bool:
	_knob(&"player/dash_charges", 2.0)
	var decree := await _the_author_s_room()
	if decree == null:
		return true
	check(Tuning.has_key(&"decree/flood_island_refill"), "task 51: decree/flood_island_refill known (F1)")
	check_near(float(FLOOD.KNOBS.get(&"decree/flood_island_refill", -1.0)), 0.0, "task 51: 0 by default")
	var player := _player()
	var tick := 1.0 / float(Engine.physics_ticks_per_second)
	var cooldown := Tuning.f(&"player/dash_cooldown", 0.6)
	player.teleport(_wet_point(decree, player))
	await physics_frames(3)
	_spend(player)
	player.teleport(_island(decree))
	await physics_frames(3)
	check_eq(player.get_dash_charges(), 0, "task 51: stepped onto an island - no charge at once")
	check_near(player.dash_recharge_rate, 1.0, "task 51: on an island the usual pace")
	check_near(Tuning.f(&"player/speed", 0.0), Tuning.base(&"player/speed", 7.0), "§8ям.9 on an island his run as ever")
	await physics_frames(roundi(cooldown / tick) + 2)
	check_eq(player.get_dash_charges(), 1, "task 51: one back after %.1f s on the island" % cooldown)
	check_near(float(decree.counters.get("refills", 0.0)), 0.0, "the record: no refill")
	# The knob at 1: the rule before.
	_knob(&"decree/flood_island_refill", 1.0)
	player.teleport(_wet_point(decree, player))
	await physics_frames(3)
	_spend(player)
	player.teleport(_island(decree))
	await physics_frames(2)
	check_eq(player.get_dash_charges(), 2, "decree/flood_island_refill 1: all his charges full within a tick")
	check_near(float(decree.counters.get("refills", 0.0)), 2.0, "the record: the charges the island gave back")
	return true


func test_the_water_stands_past_the_fight() -> bool:
	var decree := await _the_author_s_room()
	if decree == null:
		return true
	var player := _player()
	var base := Tuning.base(&"player/speed", 7.0)
	player.teleport(_island(decree))
	await physics_frames(3)
	check_near(player.dash_recharge_rate, 1.0, "control: on an island as the fight ends")
	# The fight over: its enemies dead, no wave more.
	_waves().process_mode = Node.PROCESS_MODE_INHERIT
	var guard := 0
	while _director.state == RunDirector.State.FIGHT and guard < 1800:
		for node in _waves().get_enemies():
			var enemy := node as Enemy
			if enemy != null and is_instance_valid(enemy) and enemy.health != null and not enemy.health.is_dead():
				enemy.health.invulnerable = false
				enemy.health.apply_hit(HitInfo.make(enemy.health.hp + 10000.0, HitInfo.KIND_MELEE, player))
		await physics_frames(1)
		guard += 1
	check(_director.state != RunDirector.State.FIGHT, "control: the room cleared")
	check(decree.is_begun(), "control: the decree stands till the room is left")
	var share := float(decree.counters.get("island_share", 0.0))
	var before := float(decree.counters.get("dashes", 0.0))
	player.teleport(_wet_point(decree, player))
	await physics_frames(3)
	check_near(Tuning.f(&"player/speed", 0.0), base * 0.8, "task 51: past the fight the water slows his run still")
	check_near(player.dash_recharge_rate, 0.25, "task 51: and his dashes (not the fight's last frame's pace)")
	check(player.dash_toward(Vector3.RIGHT), "control: he dashes")
	await physics_frames(20)
	check_near(float(decree.counters.get("dashes", 0.0)) - before, 1.0, "task 51: a dash past the fight counted (the record's `dashes` the room's)")
	check_near(float(decree.counters.get("island_share", 0.0)), share, "the island's share the fight's: as the fight left it")
	player.teleport(_island(decree))
	await physics_frames(3)
	check_near(Tuning.f(&"player/speed", 0.0), base, "task 51: past the fight an island dry still")
	return true


func test_the_water_s_loop_goes_with_the_room() -> bool:
	var decree := await _the_author_s_room()
	if decree == null:
		return true
	var files := (_scene.get_node(^"AudioDirector") as AudioDirector).files
	check_eq(files.looping(&"flood_loop"), 1, "47.7b No. 72: the water laps while the flood's room stands")
	_director.run.room += 1
	_director.call(&"_start_tier_room")
	await physics_frames(3)
	check(_director.decree() == null or _director.decree().id != Decree.FLOOD, "control: no flood in the next room")
	check_eq(files.looping(&"flood_loop"), 0, "task 51.5: no water's loop in the room after the flood's")
	for node in (_scene.get(&"arena") as Arena).find_children("Loop_flood_loop*", "AudioStreamPlayer3D", true, false):
		check(node.is_queued_for_deletion(), "task 51.5: no player of it left on the arena: %s" % node.get_path())
	return true
