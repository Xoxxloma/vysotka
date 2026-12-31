## Rules §8яб.5, §8яф.13, §8яф.18, §8яф.22: what the trophies lay in a room - «Таран-привод»'s wet floor, «Термоконтур»'s
## boiling water, «Горячий цех»'s billet, «Штемпель»'s plate - lies its own seconds there and stays behind a door; so
## does what the drum has thrown («Керогаз»'s canister, §8яб.4, «Синтез»'s core, §8яб.2): it lands in no next room.
extends "res://tests/qa/qa_base.gd"

const RAM := &"ram_drive"
const WATER := &"thermo_loop"
const BILLET := &"hot_shop"
const STAMP := &"rubber_stamp"


## The first room of a run, its enemies down and its door open, the hero with `trophies`.
func _cleared_with(trophies: Array[StringName]) -> void:
	await start_main(12101)
	for id in trophies:
		check(drum.take_trophy(id) >= 0, "control: he took %s" % id)
	await clear_room()
	await game_seconds(1.0)


## One strong strike of his, its blow out.
func _strike() -> void:
	var strike := player.get_node(^"WeaponMount/Strike") as Strike
	var struck: Array[bool] = [false]
	strike.struck.connect(func(_hits: int, _kills: int) -> void: struck[0] = true, CONNECT_ONE_SHOT)
	var left := 3.0
	while not struck[0] and left > 0.0:
		strike.try_strike()
		await physics_frames(1)
		left -= TICK
	check(struck[0], "control: his strong strike came out")


## The things seen in the room now that `before` (their ids) has not: nodes of the arena, the room's own or beside it.
func _laid(before: Dictionary[int, bool]) -> Dictionary[int, String]:
	var out: Dictionary[int, String] = {}
	for node in arena.find_children("*", "GeometryInstance3D", true, false):
		if not before.has(node.get_instance_id()):
			out[node.get_instance_id()] = String(arena.get_path_to(node))
	return out


func _seen() -> Dictionary[int, bool]:
	var out: Dictionary[int, bool] = {}
	for id in _laid({}):
		out[id] = true
	return out


## Those of `laid` still in the game.
func _left_of(laid: Dictionary[int, String]) -> PackedStringArray:
	var out: PackedStringArray = []
	for id in laid:
		var node := instance_from_id(id) as Node
		if node != null and node.is_inside_tree() and not node.is_queued_for_deletion():
			out.append(laid[id])
	return out


func test_the_ram_s_wet_floor_slides_on_unseen() -> bool:
	await _cleared_with([RAM])
	place_player(arena.get_player_spawn())
	aim(Vector3.FORWARD)
	await _strike()
	var spot := player.global_position + Vector3.FORWARD
	var wets := tree.get_nodes_in_group(WetFloor.GROUP)
	check_eq(wets.size(), 1, "control: one sweep, one wet floor")
	var wet := wets[0] as WetFloor if not wets.is_empty() else null
	if wet != null:
		check(wet.is_look_shown() and wet.seen() > 0.99, "control: seen whole as the sweep comes out")
		await game_seconds(1.5)
		check(not wet.is_look_shown() and wet.seen() < 0.01, "§8яф.13 its look is gone in 1.5 s (%.2f)" % wet.seen())
		check(FloorPatch.friction_at(tree, spot) < 1.0, "§8яб.5 a push slides farther on it all the same")
		await game_seconds(3.0)
		check(FloorPatch.friction_at(tree, spot) < 1.0, "and 4.5 s after the sweep")
		await game_seconds(0.7)
		check_near(FloorPatch.friction_at(tree, spot), 1.0, "§8яб.5 dry after 5 s")
	await finish()
	return true


func test_the_ram_s_wet_floor_stays_behind_the_door() -> bool:
	await _cleared_with([RAM])
	var door := door_of(next_door())
	place_player(door.get_entry_point() + door.global_basis.z * 2.0)
	aim(-door.global_basis.z)
	var spot := player.global_position - door.global_basis.z
	await _strike()
	var wets := tree.get_nodes_in_group(WetFloor.GROUP)
	check_eq(wets.size(), 1, "§8яб.5 the sweep of his strong strike wets the floor")
	check(FloorPatch.friction_at(tree, spot) < 1.0, "§8яб.5 control: a push slides farther on it")
	check(await walk_through(next_door()), "control: he went on")
	check_eq(tree.get_nodes_in_group(WetFloor.GROUP).size(), 0, "§8яб.5 the last room's wet floor is not in the next one")
	check_near(FloorPatch.friction_at(tree, spot), 1.0, "nor does a push slide farther there")
	await _strike()
	check_eq(tree.get_nodes_in_group(WetFloor.GROUP).size(), 1, "control: a strike in the new room wets its own floor")
	await finish()
	return true


func test_what_the_other_trophies_laid_stays_behind_the_door() -> bool:
	await _cleared_with([WATER, BILLET, STAMP])
	var before := _seen()
	var at := player.global_position
	drum.set_psychosis_total(30.0)
	var fifth: Array[Enemy] = []
	for index in roundi(Knob.default_of(&"trophy/hot_shop/every")):
		fifth.append(spawn(Roles.CREEP, at + Vector3(index - 2.0, 0.0, -3.0)))
	var bag := spawn(Roles.BRUTE, at + Vector3(0.0, 0.0, -5.0))
	await physics_frames(3)
	var crit := PlayerDamage.hit(10.0, HitInfo.KIND_MELEE, player, Vector3.RIGHT, 0.0)
	crit.crit = true
	Events.player_crit.emit(bag, crit)
	Events.wall_slammed.emit(bag, PlayerDamage.hit(10.0, HitInfo.KIND_MELEE, player, Vector3.RIGHT, 0.0))
	for one in fifth:
		kill(one)
	var laid := _laid(before)
	check(laid.size() > 0 and not WaterPuddle.all(player).is_empty() and not tree.get_nodes_in_group(HotBillet.GROUP).is_empty(), "control: the water and the billet lie in the room")
	waves.stop()
	bag.queue_free()
	check(await walk_through(next_door()), "control: he went on")
	check_eq(_left_of(laid), PackedStringArray(), "§8яф.13, §8яф.18, §8яф.22 nothing the trophies laid in the last room is in the next one")
	await finish()
	return true


func test_what_the_drum_threw_at_the_door_lands_in_no_next_room() -> bool:
	await _cleared_with([])
	var landed: Array[StringName] = []
	effects.throw_landed.connect(func(kind: StringName, _at: Vector3) -> void: landed.append(kind))
	effects.cast(&"arson")
	await game_seconds(2.0)
	check_eq(landed.size(), 1, "control: a canister lands in its own room")
	landed.clear()
	var door := door_of(next_door())
	place_player(door.get_entry_point() + door.global_basis.z * 1.5)
	aim(door.global_basis.z)
	var taken: Array[StringName] = []
	Events.door_taken.connect(func(kind: StringName) -> void:
		effects.cast(&"arson")
		effects.cast(&"heartburst")
		taken.append(kind), CONNECT_ONE_SHOT)
	check(await walk_through(next_door()) and taken.size() == 1, "control: both thrown as he goes through")
	landed.clear()
	var hits := enemy_hits.size()
	var blasts: Array[Vector3] = []
	effects.core_blasted.connect(func(at: Vector3) -> void: blasts.append(at))
	await game_seconds(3.0)
	check(landed.is_empty(), "§8яб.2, §8яб.4 neither lands in the next room: %s" % [landed])
	check(blasts.is_empty() and enemy_hits.size() == hits, "nor blows up or burns there")
	await finish()
	return true


## Its timer lives by the frame, the core by the tick: a door on that tick finds the core down, the timer gone.
func test_a_core_whose_timer_is_out_goes_with_its_room() -> bool:
	await _cleared_with([])
	var blasts: Array[Vector3] = []
	effects.core_blasted.connect(func(at: Vector3) -> void: blasts.append(at))
	effects.cast(&"heartburst")
	await game_seconds(1.0)
	var timer := effects.find_child("SynthTimer", true, false)
	check(timer != null and effects.find_child("Thrown_core", true, false) != null and blasts.is_empty(), "control: a core down, drawing")
	if timer != null:
		timer.free()
	effects.reset_history()
	await physics_frames(2)
	check(effects.find_child("Thrown_core", true, false) == null, "§8яб.2 no core of the last room lies in the next one")
	await game_seconds(2.0)
	check(blasts.is_empty(), "nor blows up there: %d" % blasts.size())
	await finish()
	return true
