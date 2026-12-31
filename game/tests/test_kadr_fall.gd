## Rules §8яэ.4, the finale: the Kadrovik's last blow is his death - his clip from that frame, his attacks out, his trophy
## and his hall's exit within OPEN_MOST; he sits dead at his desk for a moment, then his body goes as a corpse does; his
## desks stand as solid as in the fight till his hall goes.
extends "res://tests/qa/qa_base.gd"

const FIGHT := preload("res://tests/stubs/fight_room.gd")
const SCENE := preload("res://enemies/kadrovik.tscn")
const STAMP := preload("res://enemies/kadr_stamp.gd")
const SHEET := preload("res://enemies/kadr_sheet.gd")
const RESOLUTION := preload("res://enemies/kadr_resolution.gd")
const CIRCULAR := preload("res://enemies/kadr_circular.gd")
const SOURCE := &"test_kadr_fall"
## The rule's numbers, from his last blow.
const CLIP_MOST := 1.2
const OPEN_MOST := 1.5
const FALL_SEC := 1.1
const LIES_SEC := 2.0
## How near those times are met.
const NEAR := 0.15
const SEED := 7204
const DESKS := 3
const STEP := 0.1
const HEAD := 0.3
## His steps that put attacks of every kind in the hall.
const ATTACKS: Array[StringName] = [&"stamp_run", &"visa", &"sheets_cross", &"resolution_cross", &"circular_double", &"archive_ring"]

var _room: FIGHT


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	KadrSeal.clear()
	if _room != null:
		_room.close()
		_room = null
	super()


## Him at desk `index` of his own hall with no attack of his own yet (his intro long), the hero before it.
func _alone(index: int = 0) -> Kadrovik:
	Tuning.add_modifier(SOURCE, &"kadr/intro_sec", Tuning.Op.SET, 1000.0)
	Tuning.add_modifier(SOURCE, &"kadr/first_desk", Tuning.Op.SET, float(index))
	_room = FIGHT.new(self, Vector3(0.0, 0.0, 2.0), Vector2.ZERO, RoomTemplates.make(OfficeRooms.BOSS_HALL_ID, false, null, 7504))
	var kadr := _room.enemy(SCENE, Vector3.ZERO) as Kadrovik
	await physics_frames(3)
	return kadr


func _leave() -> void:
	_room.close()
	_room.hero.free()
	_room.arena.free()
	_room = null


## «Приказ», the pad's window, a blow past his health.
func _last_blow(kadr: Kadrovik, by: Node3D) -> void:
	kadr.section = 3
	kadr.open_window(Kadrovik.PAD, 5.0)
	kadr.health.apply_hit(HitInfo.make(kadr.health.hp + 100.0, HitInfo.KIND_MELEE, by, Vector3.FORWARD, 3.0))


func _figure(kadr: Kadrovik) -> Tier3Look:
	return kadr.visual.get_node(^"Look") as Tier3Look


## The crown of his head, a head over its bone.
func _crown(kadr: Kadrovik) -> Vector3:
	var bones := _figure(kadr).skeleton
	var bone := bones.find_bone("mixamorig_Head")
	var up := bones.get_bone_global_rest(bone).basis.inverse() * (bones.global_basis.inverse() * Vector3.UP)
	var head := bones.global_transform * bones.get_bone_global_pose(bone)
	return head.origin + (head.basis * up).normalized() * HEAD


## His attacks of the hall alive (not on their way out).
func _his_attacks() -> int:
	var count := 0
	for group: StringName in [STAMP.GROUP, SHEET.SHEET_GROUP, RESOLUTION.GROUP, CIRCULAR.GROUP, FallingChunk.GROUP]:
		count += tree.get_nodes_in_group(group).filter(func(node: Node) -> bool: return not node.is_queued_for_deletion()).size()
	return count


## His death begins in the frame of the blow and is over within CLIP_MOST: his head sinks and lies there; no corpse of
## him sinks into the floor, nothing of him or his desks shrinks, nothing red is under him.
func test_his_last_blow_is_his_death() -> bool:
	var kadr := await _alone()
	var look := _figure(kadr)
	var alive := look.current_action()
	var high := _crown(kadr).y
	_last_blow(kadr, _room.hero)
	check(kadr.health.is_dead(), "dead of the blow itself")
	check(look.current_action() != "" and look.current_action() != alive, "his clip begins with the blow: «%s»" % look.current_action())
	check(not kadr.glass_up and kadr.look.sign_label.visible == false, "the glass out")
	check(not look.spot.visible, "no red spot under the dead")
	await seconds(CLIP_MOST)
	var down := _crown(kadr)
	check(down.y < high - 0.1, "his head on his chest: %.2f m, was %.2f" % [down.y, high])
	await seconds(FALL_SEC + LIES_SEC - CLIP_MOST - NEAR)
	check(_body_there(kadr), "he sits there")
	check_near(_crown(kadr).distance_to(down), 0.0, "still, as his clip left him", 0.02)
	check(look.has_model() and kadr.visual.scale.is_equal_approx(Vector3.ONE), "his figure whole")
	check(tree.get_nodes_in_group(CharacterVisual.CORPSES_GROUP).is_empty(), "no corpse of him apart")
	_check_desks(kadr, "at his desk")
	return true


## Every attack of his in the air goes with the blow: nothing hurts the hero who stands in them.
func test_his_last_blow_puts_out_his_attacks() -> bool:
	var kadr := await _alone()
	for step in ATTACKS:
		kadr.moves.run(step)
	# A stamp right on the hero with a long red: it would land after the blow.
	kadr.moves.stamp_at(_room.hero.global_position, 0.8)
	await physics_frames(6)
	check(_his_attacks() >= 6, "control: his attacks in the air (%d)" % _his_attacks())
	var hp := _room.hero.health.hp
	_last_blow(kadr, _room.hero)
	await physics_frames(1)
	check_eq(_his_attacks(), 0, "none after it")
	await seconds(3.0)
	check_near(_room.hero.health.hp, hp, "nothing of his hurts the hero", 0.01)
	return true


## His body past the fall and LIES_SEC goes down whole under the floor in a corpse's time, never smaller; his desks stand.
func test_his_body_goes_as_a_corpse_and_his_desks_stay() -> bool:
	for index in DESKS:
		var kadr := await _alone(index)
		var look := _figure(kadr)
		var at := "at desk %d" % index
		var sat := look.global_position.y
		_last_blow(kadr, _room.hero)
		var went := -1.0
		var gone := -1.0
		var lowest := sat
		for tick in ceili((FALL_SEC + LIES_SEC + CharacterVisual.CORPSE_SINK_SEC + 1.0) * Engine.physics_ticks_per_second):
			await physics_frames(1)
			var after := float(tick + 1) / Engine.physics_ticks_per_second
			if not _body_there(kadr):
				gone = after
				break
			check(look.scale.is_equal_approx(Vector3.ONE) and kadr.visual.scale.is_equal_approx(Vector3.ONE), "%s: his figure his size" % at)
			lowest = look.global_position.y
			if went < 0.0 and lowest < sat - 0.001:
				went = after
		check_near(went, FALL_SEC + LIES_SEC, "%s: he goes" % at, NEAR)
		check_near(gone - went, CharacterVisual.CORPSE_SINK_SEC, "%s: gone in a corpse's time" % at, NEAR)
		check(sat - lowest > look.height * 0.9, "%s: under the floor before he is gone: %.2f m of %.2f" % [at, sat - lowest, look.height])
		_check_desks(kadr, at)
		await _check_desks_stop_a_walk(kadr, at)
		_room.hero.teleport(kadr.global_position + kadr.facing * 3.0)
		await physics_frames(2)
		for step in 30:
			_room.hero.move_and_collide(-kadr.facing * STEP)
		check(Flat.distance(_room.hero.global_position, kadr.global_position) < kadr.body_radius, "%s: his place is free floor" % at)
		_leave()
	return true


func _body_there(kadr: Kadrovik) -> bool:
	return is_instance_valid(kadr) and _figure(kadr).is_visible_in_tree()


func _check_desks(kadr: Kadrovik, at: String) -> void:
	for desk in kadr.desks.places:
		check(desk.look.is_visible_in_tree() and desk.look.scale.is_equal_approx(Vector3.ONE), "%s: a desk whole at %s" % [at, desk.at])


## The hero walking at each desk from either side is stopped by it.
func _check_desks_stop_a_walk(kadr: Kadrovik, at: String) -> void:
	var hero := _room.hero
	for place in kadr.desks.places:
		var aside := place.facing.cross(Vector3.UP)
		for side: float in [-1.0, 1.0]:
			var from := place.at + aside * side * 3.4 - place.facing * 1.2
			hero.teleport(from)
			await physics_frames(2)
			for step in 34:
				hero.move_and_collide(-aside * side * STEP)
			check(Flat.of(hero.global_position - place.at).dot(aside) * side > 1.5, "%s: a desk at %s stops a walk from %s" % [at, place.at, from])


## The desks and he as he sits dead are what they were in the fight: they stop a walk, a dash goes through.
func test_his_desks_stand_as_in_the_fight() -> bool:
	for index in DESKS:
		var kadr := await _alone(index)
		var hero := _room.hero
		_last_blow(kadr, hero)
		await seconds(CLIP_MOST)
		await _check_desks_stop_a_walk(kadr, "he %d" % index)
		hero.teleport(kadr.global_position + kadr.facing * 3.0)
		await physics_frames(2)
		for step in 30:
			hero.move_and_collide(-kadr.facing * STEP)
		check(Flat.distance(hero.global_position, kadr.global_position) > kadr.body_radius, "he %d: the dead in his chair stops a walk" % index)
		hero.teleport(kadr.desks.places[0].at + Vector3(2.6, 0.0, -1.0))
		await physics_frames(2)
		hero.control_enabled = true
		hero.dash_toward(Vector3.LEFT)
		await seconds(0.5)
		check(hero.global_position.x < -1.6, "he %d: a dash goes through a desk: x %.2f" % [index, hero.global_position.x])
		_leave()
	return true


## The hall's exit is off his desks: free floor before it, a way on foot from before each desk.
func test_the_exit_is_off_his_desks() -> bool:
	var kadr := await _alone()
	var door := _room.arena.get_doors()[0]
	check(not kadr.desks.covers(door.global_position, Door.WIDTH * 0.5), "no desk at the exit")
	for place in kadr.desks.places:
		check(_way(place.at + place.facing * 2.2, door.get_entry_point()) < 0.4, "from %s to it on foot" % place.at)
	return true


## Walks the arena's own way between two points with the hero's body, no dash; how far from `to` it ends (m).
func _way(from: Vector3, to: Vector3) -> float:
	var hero: Player = _room.hero if _room != null else player
	var nav := _room.arena.nav if _room != null else arena.nav
	hero.teleport(from)
	for point in nav.find_path(from, to):
		for step in ceili(Flat.distance(hero.global_position, point) / STEP) + 4:
			var left := Flat.of(point - hero.global_position)
			var hit := hero.move_and_collide(left.limit_length(STEP))
			if hit != null:
				hero.move_and_collide(hit.get_remainder().slide(hit.get_normal()))
	return Flat.distance(hero.global_position, to)


## Him in the game itself, at desk `index` in tier 3's last room.
func _in_the_run(index: int) -> Kadrovik:
	MetaStore.path = qa_meta_path("kadr_fall")
	MetaStore.reach_tier(3)
	await start_main(SEED + index, {&"run/start_tier": 3.0, &"run/start_at_boss": 1.0, &"player/max_hp": 100000.0,
		&"kadr/first_desk": float(index)})
	var kadr: Kadrovik = null
	var until := clock.now + 5.0
	while clock.now < until and (kadr == null or not kadr.is_active()):
		await physics_frames(1)
		for enemy in waves.get_enemies():
			if enemy is Kadrovik:
				kadr = enemy
	check(kadr != null and kadr.is_active(), "control: he is in his hall")
	return kadr


func _done() -> void:
	await finish()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.path = ""


## In the run, he dead at each of his desks: the trophy and the exit in time, both reached on foot from before him; his
## body gone, his desks stay while the hero is there and are gone in the next room.
func test_the_trophy_and_the_exit_in_time_and_his_desks_go_with_his_hall() -> bool:
	for index in DESKS:
		var kadr := await _in_the_run(index)
		if kadr == null:
			await _done()
			return true
		var at := "at desk %d" % index
		var trophies: Array[AugmentPickup] = []
		director.trophy_dropped.connect(func(pickup: AugmentPickup) -> void: trophies.append(pickup))
		_last_blow(kadr, player)
		var blow := clock.now
		while clock.now - blow < 6.0 and trophies.is_empty():
			await physics_frames(1)
		var opened := clock.now - blow
		check(opened <= OPEN_MOST, "%s: the trophy %.2f s after the blow" % [at, opened])
		if trophies.is_empty():
			await _done()
			return true
		await game_seconds(5.0)
		check(not _body_there(kadr), "%s: his body gone" % at)
		_check_desks(kadr, at)
		check(not kadr.is_physics_processing(), "%s: a thing of the hall, no more" % at)
		check_eq(kadr.line_text(), "", "%s: his last words over" % at)
		var trophy := trophies[0].global_position
		check(not kadr.desks.covers(trophy, 0.5), "%s: the trophy at %s off his desks" % [at, trophy])
		check(_way(kadr.desk_front(), trophy) < 0.4, "%s: to the trophy on foot" % at)
		check(open_doors().is_empty(), "%s: §8б.13а the exit waits for his trophy" % at)
		RunSteps.answer_finds(director)
		check(_way(kadr.desk_front(), open_doors()[0].get_entry_point()) < 0.4, "%s: to the exit on foot" % at)
		await _leave_by_the_door()
		check(director.on_stairs(), "%s: control: the stairs" % at)
		check(not is_instance_valid(kadr), "%s: he and his desks gone with the hall" % at)
		await _done()
	return true


## The exit taken while he says his last words: neither he nor his desks go with the hero.
func test_nothing_of_him_follows_the_hero_out_at_once() -> bool:
	var kadr := await _in_the_run(0)
	if kadr != null:
		_last_blow(kadr, player)
		var until := clock.now + OPEN_MOST
		while clock.now < until and open_doors().is_empty():
			await physics_frames(1)
			RunSteps.answer_finds(director)
		check(not open_doors().is_empty() and kadr.line_text() != "" and _body_there(kadr), "control: the exit open over his last words")
		if not open_doors().is_empty():
			await _leave_by_the_door()
			check(director.on_stairs(), "control: the stairs")
			check(not is_instance_valid(kadr), "he and his desks gone with the hall")
	await _done()
	return true


## The exit taken and the stairs built.
func _leave_by_the_door() -> void:
	var door := open_doors()[0]
	door.entered.emit(door.kind)
	await RunSteps.room_built(director)
	await physics_frames(3)
