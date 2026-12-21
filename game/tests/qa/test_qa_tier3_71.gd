## Acceptance, rules §8яэ (task 71, `[АВТОР]` 17.12: «ярус 3 в забеге»; «вот эти 5 будут на этом ярусе»; «мини
## босс который будет что нибудь говорить и драка с ним в середине уровня») and §8ях.11а, in the real game:
## res://main.tscn, the director's own rooms and plan, the enemies as the room sends them (WaveDirector.enemy_spawned),
## the hero's real keys (doors walked into, E on the stairs and at the overtime's board, the drum's F).
##   - §8яэ.1: the Brigade down - its door up the stairs of tier 3 (a rest, t3/stair_heal 50), its first room tier
##     3's: its own place (`t3_*`, S11 in the task's journal) and its own people («Отдел» and Машинистка from room 1,
##     §8ях.11а «первые встречи»);
##   - §8яэ.2: the stub down - its door up the stairs of the roof (level 4), the roof after them; the win kept as
##     tier 3's (`wins_t3`, the cards' stage 3, §8яь.5);
##   - §8ях.11а: the chief's room - the elite room before the middle rest, he alone, the meeting hall (S11: 24 x 16),
##     his intro line, from 60 % his line and 1.5 s later two of «Отдел» (task 94; was a three), no new call while
##     a clerk of his lives;
##   - §8яэ.3: each of the five decrees (decree/force 7-11) in a real fighting room of tier 3;
##   - §8яэ.1: «Пневмопочта» - tier 2's tables with its workers.
## The hero untouchable (player/max_hp); the subject is where the run goes and what the room does, not the fights.
## Q-41 (the chief's calls held by his stun) and Q-42 («Сверхурочные»'s waves again on the floor's marks) closed by
## game-developer: their checks hold the rule.
extends "res://tests/qa/qa_base.gd"

## §8яэ.3: decree/force 7-11.
const FORCE: Dictionary[StringName, float] = {&"appointment": 7.0, &"audit": 8.0, &"silence": 9.0, &"rush": 10.0, &"overtime": 11.0}
## §8ях: tier 3's own people; the chief's clerks are «Отдел».
const T3_ROLES: Array[StringName] = [&"department", &"typist", &"courier", &"shredder", &"nomenklatura", &"copier", &"chief"]
## §8ях.11а with 75.1: room 1 meets «Отдел», Машинистка, Шредер and Курьер.
const ROOM_1_ROLES: Array[StringName] = [&"department", &"typist", &"shredder", &"courier"]
## §8я*: the workers of «Цеха» (tier 2's roles).
const T2_WORKERS: Array[StringName] = [&"shock", &"loader", &"welder", &"inspector", &"fixer", &"fused"]
## §8яэ.1: t3/stair_heal 50.
## Task 79.8: 0 (was 50) - the doctor's «Отдых» alone (none here).
const STAIR_HEAL := 0.0
## §8ях.11а: chief/call_from 60 %, chief/call_after 1.5 s, chief/call_sec 12 s, chief/intro_sec 3.5 s; two of «Отдел».
const CALL_FROM := 0.6
const CALL_AFTER := 1.5
const CALL_SEC := 12.0
const INTRO_SEC := 3.5
## §8ях.11а chief/call_count 2, §8яэ.3 decree/silence_count 2 (task 94; was a three).
const CALLED := 2
## Journal S11 (game-developer-3, the lead's id): the chief's room t3_meeting_hall, 24 x 16.
const MEETING_HALL := &"t3_meeting_hall"
const MEETING_SIZE := Vector2(24.0, 16.0)
## §8яэ.3 «Приём по записи»: 30 s, the floor 5 (77.3; was 45 s, 3).
## Task 77.3 (the author on task-76b: «60с это очень много / сократить до 30»): was 45.
const APPOINTMENT_SEC := 30.0
## «Внеплановая проверка»: 3 hits, one a room. «Тишина в зале»: two, 4 s apart, 3 at most. «Аврал»: ×2, hp ×0.5.
const AUDIT_HITS := 3
const SILENCE_GAP := 4.0
const SILENCE_MAX := 3
const RUSH_HP := 0.5
## §8д A4: a way in is at the wall (EntryPoint 0.7 m deep); a floor mark is inside the room.
const WAY_INSET := 1.0
## §8ях.11а: dept/hp 62 (task 94; task 92 60, was 40); §8ях.2: a clerk's health ×t3/enemy_hp 1.55 since task 94
## (was ×t3/creep_hp 1.15).
const DEPT_HP := 62.0
const T3_ENEMY_HP := 1.55
const T3_ON := {
	&"run/structure": 1.0, &"run/tiers": 3.0, &"run/roof": 1.0, &"player/max_hp": 100000.0,
	&"wave/spawn_telegraph": 0.0, &"psychosis/bonus_max": 0.0, &"roof/intro": 0.0, &"boss2/intro": 0.0,
}

## What came into the room (WaveDirector.enemy_spawned): its node, its role and the clock then, a copy or not
## (read at once: the killed are freed).
var spawned: Array[Node3D] = []
var spawned_rows: Array[Dictionary] = []


func _start(run_seed: int, knobs: Dictionary, save: String) -> void:
	MetaStore.path = qa_meta_path(save)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.reach_tier(3)
	code_defaults = true
	await start_main(run_seed, T3_ON.merged(knobs, true))
	no_hit_stop()
	keyboard_device()
	spawned = []
	spawned_rows = []
	waves.enemy_spawned.connect(_on_spawned)
	await physics_frames(5)


func _on_spawned(enemy: Node3D) -> void:
	spawned.append(enemy)
	spawned_rows.append({"role": _role(enemy), "t": clock.now if clock != null else 0.0, "copy": enemy.has_meta(Enemy.COPY_META),
		"inset": _inset(enemy.global_position)})


## How far `at` is inside the room's walls (m): a way in is at a wall, a floor mark inside.
func _inset(at: Vector3) -> float:
	if arena == null or arena.layout == null:
		return -1.0
	var local := arena.to_local(at)
	var half: Vector2 = arena.layout.size * 0.5
	return minf(half.x - absf(local.x), half.y - absf(local.z))


func _done() -> void:
	if waves != null and waves.enemy_spawned.is_connected(_on_spawned):
		waves.enemy_spawned.disconnect(_on_spawned)
	await finish()
	if not MetaStore.path.is_empty():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.path = ""


static func _role(enemy: Node3D) -> StringName:
	return StringName(enemy.get(&"role")) if is_instance_valid(enemy) and &"role" in enemy else &""


func _roles_from(from: int) -> Array[StringName]:
	var out: Array[StringName] = []
	for index in range(from, spawned_rows.size()):
		if not bool(spawned_rows[index]["copy"]):
			out.append(StringName(spawned_rows[index]["role"]))
	return out


## E at the stairs' way up (room 0 of a tier): the next room.
func _up_the_stairs() -> bool:
	var exit: Node3D = director.call(&"basement_exit")
	if exit == null:
		failures.append("no way up the stairs in %s" % room_label())
		return false
	var nearest: Door = null
	for door in arena.get_doors():
		if nearest == null or door.global_position.distance_to(exit.global_position) < nearest.global_position.distance_to(exit.global_position):
			nearest = door
	var stand := exit.global_position
	if nearest != null:
		stand = nearest.get_entry_point() + nearest.global_basis.z * 0.8
	place_player(Vector3(stand.x, 0.0, stand.z))
	await physics_frames(3)
	var level := int(director.run.level)
	await tap(&"interact")
	var until := clock.now + 3.0
	while int(director.run.room) == 0 and int(director.run.level) == level and clock.now < until:
		await physics_frames(1)
	await physics_frames(4)
	return int(director.run.room) > 0


## Every enemy of the room killed till it is cleared; the Host by his rating's blow (§8яе.2), the rest by a blow.
func _clear(max_sec: float = 40.0) -> void:
	var until := clock.now + max_sec
	while director.state == RunDirector.State.FIGHT and clock.now < until:
		for enemy in waves.get_enemies():
			if not is_instance_valid(enemy):
				continue
			if enemy is Host:
				var health := enemy.get_node(^"Health") as Health
				health.apply_hit(HitInfo.make(health.hp + 10000.0, HitInfo.KIND_MELEE, player, Vector3.ZERO, 0.0, Host.RATING_TAG))
			elif enemy is Enemy and (enemy as Enemy).is_active():
				# Task 75.1 (t3/fights 3 moved the boss to another room and its draws): the Kadrovik's glass
				# (75.4) may stand all 40 s - the room's end is the subject, not his windows: a true blow.
				var health := enemy.get_node(^"Health") as Health
				var hit := HitInfo.make(health.hp + 10000.0, HitInfo.KIND_MELEE, player)
				hit.true_damage = true
				health.invulnerable = false
				health.apply_hit(hit)
		await physics_frames(1)
	if director.state == RunDirector.State.FIGHT:
		failures.append("QA harness: %s not cleared in %s s" % [room_label(), max_sec])


## Free floor nearest the room's middle: the hero's body fits there and 1.5 m round it.
func _open_spot() -> Vector3:
	var best := arena.to_global(Vector3.ZERO)
	var best_length := INF
	var half: Vector2 = arena.layout.size * 0.5
	var x := -half.x + 2.0
	while x <= half.x - 2.0:
		var z := -half.y + 2.0
		while z <= half.y - 2.0:
			var local := Vector3(x, 0.0, z)
			if local.length() < best_length:
				var free := true
				for way: Vector3 in [Vector3.ZERO, Vector3.RIGHT * 1.5, Vector3.LEFT * 1.5, Vector3.FORWARD * 1.5, Vector3.BACK * 1.5]:
					var at := arena.to_global(local + way)
					free = free and not player.body_blocked_at(at) and not arena.over_pit(at, Player.BODY_RADIUS)
				if free:
					best = arena.to_global(local)
					best_length = local.length()
			z += 0.5
		x += 0.5
	return best


func _next_door() -> StringName:
	for kind: StringName in [Door.KIND_NEXT, Door.KIND_FIGHT, Door.KIND_STAIRS, Door.KIND_FLATS, Door.KIND_VENT, Door.KIND_REST]:
		if door_of(kind) != null:
			return kind
	return &""


# --- §8яэ.1: the Brigade - tier 3 ------------------------------------------------------------------

func test_after_the_brigade_the_run_goes_up_to_tier_3() -> bool:
	# t2boss/brigade 1: the game's own (TestCase pins the stand-in).
	await _start(7101, {&"run/start_tier": 2.0, &"run/start_at_boss": 1.0, &"t2boss/brigade": 1.0}, "tier3_71a")
	var brigade: Node = null
	var until := clock.now + 8.0
	while brigade == null and clock.now < until:
		await physics_frames(1)
		for node in tree.get_nodes_in_group(&"brigades"):
			if main.is_ancestor_of(node):
				brigade = node
	check(brigade != null, "control: the Brigade in tier 2's boss room (%s)" % room_label())
	if brigade == null:
		await _done()
		return true
	check_eq(int(director.run.level), 2, "control: tier 2")
	kill(brigade as Node3D)
	until = clock.now + 12.0
	while director.state == RunDirector.State.FIGHT and clock.now < until:
		await physics_frames(1)
	check_eq(director.state, RunDirector.State.CLEARED, "§8яэ.1 the Brigade down: the run goes on (no victory, no end)")
	var kind := _next_door()
	check(kind != &"", "§8яэ.1 the Brigade's room opens its door up")
	# Hurt, so the stairs' heal is seen whole.
	var health := player.get_node(^"Health") as Health
	health.hp = maxf(health.max_hp - 200.0, 1.0)
	var hurt := health.hp
	if kind != &"" and await walk_through(kind, 3.0):
		await physics_frames(10)
		check_eq(int(director.run.level), 3, "§8яэ.1 up the Brigade's door: tier 3 (level 3)")
		check(director.on_stairs(), "§8яэ.1 its stairs first (room %d, %s)" % [int(director.run.room), director.room_type()])
		check_eq(Tiers.name_of(3), "Учреждение", "§8яэ tier 3 «Учреждение»")
		check(not Tiers.is_roof(3), "§8яэ.1 level 3 is a tier, not the roof")
		check_near(health.hp - hurt, STAIR_HEAL, "79.8 the stairs of tier 3 heal nothing of their own (t3/stair_heal 0)", 0.5)
		var from := spawned.size()
		if await _up_the_stairs():
			check_eq(int(director.run.level), 3, "§8яэ.1 up the stairs: tier 3's room 1")
			check(String(arena.layout.id).begins_with("t3_"), "S11 tier 3's room 1 is tier 3's own place: %s" % arena.layout.id)
			await game_seconds(4.0)
			var roles := _roles_from(from)
			check(not roles.is_empty(), "control: room 1 of tier 3 sends its people")
			var foreign: Array[StringName] = []
			for role in roles:
				if not ROOM_1_ROLES.has(role):
					foreign.append(role)
			check(foreign.is_empty(), "§8ях.11а (75.1) room 1 of tier 3 meets «Отдел», Машинистка, Шредер and Курьер only: %s" % [roles])
			check(roles.has(&"department"), "§8ях.11а room 1 of tier 3 has «Отдел»: %s" % [roles])
	await _done()
	return true


# --- §8яэ.2: the stub - the roof -------------------------------------------------------------------

func test_after_the_stub_the_run_goes_up_to_the_roof() -> bool:
	# §8яэ.4: the stub stands under kadr/on 0 (the Kadrovik's fight is test_qa_kadrovik72).
	await _start(7102, {&"run/start_tier": 3.0, &"run/start_at_boss": 1.0, &"kadr/on": 0.0}, "tier3_71b")
	check_eq(int(director.run.level), 3, "control: tier 3")
	check_eq(director.room_type(), TierPlan.BOSS, "§8яэ.2 tier 3's last room is its boss's (the stub)")
	var stage_before: int = Upgrades.LEVELS.saved_stage()
	await game_seconds(1.0)
	var hosts := 0
	for enemy in waves.get_enemies():
		hosts += 1 if enemy is Host else 0
	check(hosts >= 1, "§8яэ.2 the stub is the studio's fight: the Host in it")
	await _clear(40.0)
	check_eq(director.state, RunDirector.State.CLEARED, "§8яэ.2 the stub down: a win of the tier, the run goes on")
	check_eq(Upgrades.LEVELS.saved_stage(), 3, "§8яэ.2 the stub's win is tier 3's: the cards' stage 3 (was %d)" % stage_before)
	var kind := _next_door()
	check(kind != &"", "§8яэ.2 the stub's room has a door on")
	if kind != &"" and await walk_through(kind, 3.0):
		await physics_frames(10)
		check_eq(int(director.run.level), 4, "§8яэ.1 up the stub's door: level 4")
		check(Tiers.is_roof(4), "§8яэ.1 level 4 is the roof")
		check(director.on_stairs(), "§8яэ.1 the roof's stairs first")
		if await _up_the_stairs():
			check(director.on_roof(), "§8яэ.1 up the stairs: the roof (%s)" % room_label())
	await _done()
	return true


## The critic's sims (2486da62): in the stub the Trio's entrance (BossIntro) took the hero's control for good -
## the tests ran with boss/intro 0. With the game's boss/intro 1: the hero walks in the stub, and on to the roof.
func test_the_stub_with_the_boss_intro_on_keeps_the_hero_s_keys() -> bool:
	await _start(7104, {&"run/start_tier": 3.0, &"run/start_at_boss": 1.0, &"boss/intro": 1.0}, "tier3_71e")
	check_eq(director.room_type(), TierPlan.BOSS, "control: tier 3's stub")
	await game_seconds(6.0)
	check(player.control_enabled, "§8яэ.2 the stub: the hero has his keys (boss/intro 1)")
	var moved := await _walk_any()
	check(moved > 1.0, "§8яэ.2 the stub: the hero walks on his keys (%.2f m in 0.6 s)" % moved)
	await _clear(40.0)
	check_eq(director.state, RunDirector.State.CLEARED, "§8яэ.2 the stub down (boss/intro 1)")
	var kind := _next_door()
	if kind != &"" and await walk_through(kind, 3.0):
		await physics_frames(10)
		check(Tiers.is_roof(int(director.run.level)) and director.on_stairs(), "§8яэ.1 the roof's stairs (%s)" % room_label())
		if await _up_the_stairs():
			await game_seconds(3.0)
			check(director.on_roof() and player.control_enabled, "§8яэ.1 the roof, the hero's keys his (%s)" % room_label())
	await _done()
	return true


## The longest walk of the four move keys held 0.6 s (m).
func _walk_any() -> float:
	var best := 0.0
	for action: StringName in [&"move_right", &"move_left", &"move_up", &"move_down"]:
		var from := player.global_position
		hold(action)
		await game_seconds(0.6)
		release(action)
		await game_seconds(0.1)
		best = maxf(best, flat_distance(from, player.global_position))
	return best


# --- §8ях.11а: the chief's room --------------------------------------------------------------------

func _chief() -> ChiefOfDepartment:
	for enemy in waves.get_enemies():
		if enemy is ChiefOfDepartment:
			return enemy
	return null


## The live clerks of «Отдел» in the room (however they came: the room's ways or round him).
func _clerks() -> int:
	var count := 0
	for node in tree.get_nodes_in_group(Enemy.GROUP):
		var enemy := node as Enemy
		if enemy != null and main.is_ancestor_of(enemy) and enemy.role == &"department" and not enemy.is_queued_for_deletion() \
				and (enemy.get_node(^"Health") as Health).hp > 0.0:
			count += 1
	return count


## The live clerks of «Отдел» in the room by instance id (the same test as _clerks).
func _clerk_ids() -> Dictionary:
	var ids := {}
	for node in tree.get_nodes_in_group(Enemy.GROUP):
		var enemy := node as Enemy
		if enemy != null and main.is_ancestor_of(enemy) and enemy.role == &"department" and not enemy.is_queued_for_deletion() \
				and (enemy.get_node(^"Health") as Health).hp > 0.0:
			ids[enemy.get_instance_id()] = true
	return ids


## Tier 3's plan: its chief's room (0 none) - checked against §8ях.11а.
func _chief_room() -> int:
	var plan: TierPlan = director.run.tier
	var room := 0
	var rest := 0
	for index in plan.size():
		if ChiefRoom.is_chief(plan.rooms[index]):
			room = index + 1
	for index in range(room, plan.size()):
		if rest == 0 and plan.type_of(index + 1) == TierPlan.REST:
			rest = index + 1
	check(room > 0, "§8ях.11а tier 3's plan has the chief's room")
	if room > 0:
		check_eq(plan.type_of(room), TierPlan.ELITE, "§8ях.11а the chief's room is an elite room")
		check(rest > room, "§8ях.11а the chief's room comes before a rest (room %d, rest %d)" % [room, rest])
		for between in range(room + 1, rest):
			check(not TierPlan.FIGHTING.has(plan.type_of(between)), "§8ях.11а no fighting room between the chief and the rest: %d" % between)
		check_eq(StringName(plan.rooms[room - 1].get("decree", &"")), &"", "§8яэ.3 no decree in the chief's room")
	return room


## In his room: the meeting hall, he alone, his intro line, still through it. The chief, null none.
func _the_chief_comes(room: int) -> ChiefOfDepartment:
	director.run.room = room
	director.call(&"_start_tier_room")
	await physics_frames(3)
	var from := spawned_rows.size()
	var started := clock.now
	check_eq(arena.layout.id, MEETING_HALL, "S11 the chief's room is the meeting hall")
	check(arena.layout.size.x >= MEETING_SIZE.x - 0.01 and arena.layout.size.y >= MEETING_SIZE.y - 0.01, "S11 the meeting hall 24 x 16: %s" % arena.layout.size)
	var chief: ChiefOfDepartment = null
	var said := ""
	var until := clock.now + 3.0
	while clock.now < until and said.is_empty():
		await physics_frames(1)
		chief = _chief()
		if chief != null:
			said = chief.line_text()
	check(chief != null, "§8ях.11а the chief in his room")
	if chief == null:
		return null
	var intros := [ui_text(&"CHIEF_INTRO_1"), ui_text(&"CHIEF_INTRO_2"), ui_text(&"CHIEF_INTRO_3")]
	check(intros.has(said), "§8ях.11а his intro line «%s»" % said)
	var at := chief.global_position
	await game_seconds(INTRO_SEC - 1.0 - (clock.now - started))
	check(flat_distance(chief.global_position, at) < 0.3, "§8ях.11а he holds still through his intro (%.2f m)" % flat_distance(chief.global_position, at))
	await game_seconds(3.0)
	check_eq(_roles_from(from), [&"chief"] as Array[StringName], "§8ях.11а he alone in his room")
	check_eq(waves.get_enemies().size(), 1, "§8ях.11а one enemy in the room")
	return chief


func test_the_chief_alone_in_the_meeting_hall_calls_two_at_60() -> bool:
	await _start(7103, {&"run/start_tier": 3.0}, "tier3_71c")
	var room := _chief_room()
	var chief: ChiefOfDepartment = await _the_chief_comes(room) if room > 0 else null
	if chief == null:
		await _done()
		return true
	# Task 75.3: his faster, aimed moves set the hall's barrels off near him now and then (a blast took him past
	# 60 % before the test's blow): the subject is his calls by his health - the room's hazards out.
	for hazard in tree.get_nodes_in_group(&"env_targets"):
		hazard.queue_free()
	# Down to 60 % and a little above: no call yet.
	var health := chief.get_node(^"Health") as Health
	health.apply_hit(HitInfo.make(health.max_hp * (1.0 - CALL_FROM) - 5.0, HitInfo.KIND_MELEE, player))
	await game_seconds(CALL_AFTER + 1.0)
	check(chief.calls == 0 and _clerks() == 0, "§8ях.11а above 60 %% no call (%.0f %%)" % (100.0 * health.hp / health.max_hp))
	health.apply_hit(HitInfo.make(10.0, HitInfo.KIND_MELEE, player))
	var hit_at := clock.now
	await physics_frames(2)
	check_eq(chief.line_text(), ui_text(&"CHIEF_PHASE60_1"), "§8ях.11а at 60 %% his line")
	var called_at := await _until_call(chief, 1, 6.0)
	# Q-41: the blow that took him to 60 % stuns him - his call keeps its time all the same.
	check(called_at - hit_at >= CALL_AFTER - 0.1 and called_at - hit_at <= CALL_AFTER + 0.3,
		"§8ях.11а the call %.1f s after his line, stunned or not: %.2f s" % [CALL_AFTER, called_at - hit_at])
	var came_at := INF
	var until := called_at + 2.0
	while clock.now < until and came_at == INF:
		await physics_frames(1)
		came_at = clock.now if _clerks() > 0 else INF
	check(came_at - called_at <= 1.5, "§8ях.11а at his call his clerks come in (%.2f s)" % (came_at - called_at))
	await game_seconds(1.5)
	check_eq(_clerks(), CALLED, "§8ях.11а two of «Отдел» (chief/call_count 2)")
	# His clerks down: the next call chief/call_sec after the first.
	_kill_clerks()
	var again := await _until_call(chief, 2, CALL_SEC + 2.0)
	# Q-41 too: his chief/call_sec keeps its time through his stuns.
	check(again - called_at >= CALL_SEC - 0.3 and again - called_at <= CALL_SEC + 0.5, "§8ях.11а none of his alive: the next call %.0f s after the last call (%.2f s)" % [CALL_SEC, again - called_at])
	# His clerks alive: no call. Seen by the frame (batch 73: his pinball knocks his own down, so a clerk may die and
	# the call come in one 0.25 s sample): at the frame his call is counted, none of the clerks alive the frame
	# before may still live (the newly called ones are not those).
	var last_calls := chief.calls
	var before := _clerk_ids()
	var wrong: Array[String] = []
	var frames_seen := 0
	until = clock.now + CALL_SEC + 4.0
	while clock.now < until:
		await physics_frames(1)
		frames_seen += 1
		var now_ids := _clerk_ids()
		if chief.calls > last_calls:
			var still := 0
			for id: int in before:
				still += 1 if now_ids.has(id) else 0
			if still > 0:
				wrong.append("a call at %.2f s with %d of the earlier clerks alive" % [clock.now - again, still])
		last_calls = chief.calls
		before = now_ids
	check(frames_seen > 60, "control: watched by the frame (%d)" % frames_seen)
	check(wrong.is_empty(), "§8ях.11а no new call while a clerk of his lives: %s" % [wrong])
	await _done()
	return true


## The clock when his `calls`-th call is said (his CHIEF_CALL line); INF none within `most` s.
func _until_call(chief: ChiefOfDepartment, calls: int, most: float) -> float:
	var until := clock.now + most
	while clock.now < until and is_instance_valid(chief):
		if chief.calls >= calls:
			check(chief.line_text().begins_with(ui_text(&"CHIEF_CALL_1")) or chief.line_text() == ui_text(&"CHIEF_CALL_2"),
				"§8ях.11а his call is said: «%s»" % chief.line_text())
			return clock.now
		await physics_frames(1)
	check(false, "§8ях.11а his call %d within %.0f s" % [calls, most])
	return INF


func _kill_clerks() -> void:
	for node in tree.get_nodes_in_group(Enemy.GROUP):
		if node is Enemy and (node as Enemy).role == &"department" and main.is_ancestor_of(node):
			kill(node)


# --- §8яэ.3: the five decrees in tier 3's rooms ---------------------------------------------------

## Tier 3 from its stairs, room after room till `id` is the room's decree (decree/force).
func _to_decree(id: StringName, run_seed: int, extra: Dictionary = {}) -> Decree:
	await _start(run_seed, {&"run/start_tier": 3.0, &"decree/force": FORCE[id]}.merged(extra, true), "tier3_71_%s" % id)
	if director.on_stairs():
		await _up_the_stairs()
	for step in 6:
		if director.decree_id() == id:
			break
		await _clear()
		await physics_frames(8)
		var kind := _next_door()
		if kind == &"" or not await walk_through(kind, 3.0):
			break
		await physics_frames(3)
	check_eq(director.decree_id(), id, "control: «%s» in a fighting room of tier 3 (%s)" % [id, room_label()])
	check_eq(int(director.run.level), 3, "control: tier 3")
	return director.decree() if director.decree_id() == id else null


func test_appointment_holds_the_room_30_s() -> bool:
	var decree := await _to_decree(&"appointment", 7111)
	if decree == null:
		await _done()
		return true
	var started := clock.now
	var from := spawned.size()
	var killed := 0
	var cleared_at := INF
	var left_alive := 0
	var deaths_then := 0
	# Kill all that comes for 40 s; then let them stand.
	while clock.now - started < APPOINTMENT_SEC + 4.0 and cleared_at == INF:
		if clock.now - started < APPOINTMENT_SEC - 5.0:
			for enemy in waves.get_enemies():
				if is_instance_valid(enemy) and enemy is Enemy and (enemy as Enemy).is_active():
					kill(enemy)
					killed += 1
		else:
			if left_alive == 0:
				deaths_then = deaths.size()
			left_alive = maxi(left_alive, waves.get_enemies().size())
		await physics_frames(1)
		if director.state != RunDirector.State.FIGHT:
			cleared_at = clock.now
	check(cleared_at < INF and absf(cleared_at - started - APPOINTMENT_SEC) <= 1.5, "§8яэ.3 (77.3) the room held 30 s however many killed: cleared at %.1f s" % (cleared_at - started))
	check(killed > _roles_from(from).size() / 2 and _roles_from(from).size() >= 12, "§8яэ.3 the waves come without end: %d came, %d killed" % [_roles_from(from).size(), killed])
	check(left_alive >= 1, "control: some stood at the end (%d)" % left_alive)
	check_eq(waves.get_enemies().size(), 0, "§8яэ.3 (77.3) at 30 s the rest go")
	# Task 77.3 («после окончания времени сдела тогда уж анимацию всем врагам что они умирают»): was «without dying».
	check(deaths.size() - deaths_then >= left_alive, "§8яэ.3 (77.3) the rest die as a kill lays them down: %d deaths of %d standing" % [deaths.size() - deaths_then, left_alive])
	check_eq(director.state, RunDirector.State.CLEARED, "§8яэ.3 the room cleared: doors, the reward")
	check(_next_door() != &"", "§8яэ.3 its doors open")
	await _done()
	return true


func test_audit_brings_one_elite_at_3_hits() -> bool:
	var decree := await _to_decree(&"audit", 7112)
	if decree == null:
		await _done()
		return true
	var hits_from := player_hits.size()
	var elites_from := elites_spawned.size()
	var third_at := INF
	var came_at := INF
	var until := clock.now + 40.0
	# The hero stands in the room's middle; the room's enemies come to him.
	place_player(_open_spot())
	while clock.now < until and (came_at == INF or player_hits.size() - hits_from < AUDIT_HITS + 3):
		await physics_frames(1)
		var hits := 0
		for index in range(hits_from, player_hits.size()):
			var hit := player_hits[index]
			hits += 1 if hit != null and is_instance_valid(hit.source) and hit.source is Enemy else 0
		if hits >= AUDIT_HITS and third_at == INF:
			third_at = clock.now
		if hits < AUDIT_HITS:
			check_eq(elites_spawned.size(), elites_from, "§8яэ.3 no inspector before the 3rd hit (%d)" % hits)
		if came_at == INF and elites_spawned.size() > elites_from:
			came_at = clock.now
		if director.state != RunDirector.State.FIGHT:
			break
	check(third_at < INF, "control: the room's enemies hit the hero 3 times")
	check(came_at < INF and came_at - third_at <= 1.5, "§8яэ.3 at the 3rd hit an elite comes in (%.2f s)" % (came_at - third_at))
	check_eq(elites_spawned.size() - elites_from, 1, "§8яэ.3 one inspector a room")
	if elites_spawned.size() > elites_from:
		var role := _role(elites_spawned[elites_from])
		check(not [&"department", &"fused"].has(role), "§8яэ.3 the inspector is no clerk, no fused: %s" % role)
	await _done()
	return true


func test_silence_calls_two_at_a_shot() -> bool:
	var decree := await _to_decree(&"silence", 7113, {&"drum/cooldown": 0.5})
	if decree == null:
		await _done()
		return true
	# The decree's mark on the HUD after its plate (its count «КОМИССИЯ n ИЗ 3» is what the player reads).
	var until := clock.now + 7.0
	while _hud_mark().is_empty() and clock.now < until:
		await physics_frames(1)
	check(not _hud_mark().is_empty(), "control: the decree's mark on the HUD")
	# [the shot's clock, the count after it, the spawns before it]
	var rows: Array[Array] = []
	var started := clock.now
	while clock.now - started < 16.0 and director.state == RunDirector.State.FIGHT:
		var shot_before := fired.size()
		await tap(&"drum_fire")
		await physics_frames(2)
		if fired.size() == shot_before:
			await game_seconds(0.2)
			continue
		rows.append([clock.now, _hud_count(), spawned_rows.size()])
		await game_seconds(1.0)
	check(rows.size() >= 10, "control: %d shots" % rows.size())
	var calls: Array[int] = []
	var last := 0
	for index in rows.size():
		var count: int = rows[index][1]
		if count > last:
			calls.append(index)
			check_eq(count, last + 1, "§8яэ.3 one call a shot: shot %d" % index)
			var clerks := 0
			for k in range(int(rows[index][2]) - 3, spawned_rows.size()):
				var row := spawned_rows[maxi(k, 0)]
				if k >= 0 and float(row["t"]) >= float(rows[index][0]) - 0.1 and float(row["t"]) <= float(rows[index][0]) + 4.0:
					clerks += 1 if StringName(row["role"]) == &"department" else 0
			check(clerks >= CALLED, "§8яэ.3 the shot's two of «Отдел» came (decree/silence_count 2): %d" % clerks)
		last = maxi(last, count)
	var times: Array[float] = []
	for row in rows:
		times.append(float(row[0]) - started)
	check_eq(last, SILENCE_MAX, "§8яэ.3 3 calls a room at most (shots at %s, calls %s)" % [times, calls])
	check(not calls.is_empty() and calls[0] == 0, "§8яэ.3 the first shot calls: %s" % [calls])
	for index in range(1, calls.size()):
		var gap: float = rows[calls[index]][0] - rows[calls[index - 1]][0]
		var before: float = rows[calls[index] - 1][0] - rows[calls[index - 1]][0]
		check(gap >= SILENCE_GAP - 0.05, "§8яэ.3 not oftener than 4 s: %.2f s" % gap)
		check(before < SILENCE_GAP, "§8яэ.3 the first shot past 4 s calls (%.2f s, the one before %.2f s)" % [gap, before])
	await _done()
	return true


## A free corner of the room, 1.5 m in.
func _far_spot() -> Vector3:
	var size: Vector2 = arena.layout.size
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var at := arena.to_global(Vector3(corner.x * (size.x / 2.0 - 1.5), 0.0, corner.y * (size.y / 2.0 - 1.5)))
		if not player.body_blocked_at(at) and not arena.over_pit(at, 0.6) and flat_distance(at, player.global_position) > 6.0:
			return at
	return arena.to_global(Vector3(size.x / 2.0 - 1.5, 0.0, 0.0))


## The decree's mark on the HUD ("" hidden).
func _hud_mark() -> String:
	for node in tree.get_nodes_in_group(Decree.HUD_GROUP):
		if main.is_ancestor_of(node) and node.has_method(&"mark_text"):
			return String(node.call(&"mark_text"))
	return ""


## The count on the decree's HUD mark («КОМИССИЯ n ИЗ 3»): n, 0 none.
func _hud_count() -> int:
	for node in tree.get_nodes_in_group(Decree.HUD_GROUP):
		if main.is_ancestor_of(node) and node.has_method(&"mark_text"):
			var text := String(node.call(&"mark_text"))
			var found := RegEx.create_from_string("(\\d+)\\D+(\\d+)\\s*$").search(text)
			if found != null:
				return int(found.get_string(1))
	return 0


func test_rush_sends_each_wave_twice_at_half_health() -> bool:
	var decree := await _to_decree(&"rush", 7114)
	if decree == null:
		await _done()
		return true
	var from := spawned.size()
	var depts: Array[float] = []
	var until := clock.now + 60.0
	while director.state == RunDirector.State.FIGHT and clock.now < until:
		for enemy in waves.get_enemies():
			if is_instance_valid(enemy) and enemy is Enemy and (enemy as Enemy).is_active():
				if _role(enemy) == &"department":
					depts.append((enemy.get_node(^"Health") as Health).max_hp)
				kill(enemy)
		await physics_frames(1)
	var roles := _roles_from(from)
	var counts := {}
	for role in roles:
		counts[role] = int(counts.get(role, 0)) + 1
	var odd: Array = []
	for role: StringName in counts:
		if int(counts[role]) % 2 != 0:
			odd.append(role)
	check(roles.size() >= 6, "control: the room's enemies: %s" % [counts])
	check(odd.is_empty(), "§8яэ.3 each wave twice: every role an even count %s" % [counts])
	check(not depts.is_empty(), "control: «Отдел» in the room")
	for hp in depts:
		check_near(hp, DEPT_HP * T3_ENEMY_HP * RUSH_HP, "§8яэ.3 «Аврал» halves the health: «Отдел» 62 x t3/enemy_hp 1.55 (§8ях.2, task 94) -> 48.05", 0.5)
	await _done()
	return true


func test_overtime_runs_the_waves_again_for_the_reward_again() -> bool:
	var decree := await _to_decree(&"overtime", 7115)
	if decree == null:
		await _done()
		return true
	var from := spawned.size()
	var scrap_from := int(director.run.scrap)
	await _clear(60.0)
	var first := _roles_from(from)
	var first_scrap := int(director.run.scrap) - scrap_from
	check_eq(director.state, RunDirector.State.CLEARED, "§8яэ.3 the last wave down: the room cleared as usual")
	check(_next_door() != &"", "§8яэ.3 its doors open")
	check(first_scrap > 0, "control: the room's reward in scrap (%d)" % first_scrap)
	var spot: Vector3 = decree.call(&"spot")
	# Far from the spot no prompt; E there does nothing.
	place_player(spot + Vector3(4.0, 0.0, 0.0) if not player.body_blocked_at(spot + Vector3(4.0, 0.0, 0.0)) else spot + Vector3(-4.0, 0.0, 0.0))
	await physics_frames(3)
	await tap(&"interact")
	await physics_frames(3)
	check_eq(director.state, RunDirector.State.CLEARED, "§8яэ.3 E 4 m from the board: nothing")
	place_player(spot)
	await physics_frames(3)
	var again_from := spawned_rows.size()
	var scrap_mid := int(director.run.scrap)
	await tap(&"interact")
	await physics_frames(2)
	check_eq(director.state, RunDirector.State.FIGHT, "§8яэ.3 E at the board: the room fights again")
	check(_next_door() == &"", "§8яэ.3 the doors shut")
	# Nobody killed for 1 s: how many came. The room's table, wave by wave (its biggest wave).
	await game_seconds(1.0)
	var biggest := 0
	for wave: Array in director.get(&"_room_waves"):
		biggest = maxi(biggest, wave.size())
	var at_once := spawned_rows.size() - again_from
	check(at_once <= biggest, "§8яэ.3 the room's waves again one after another: %d came in 1 s, its biggest wave %d" % [at_once, biggest])
	# §8д A4 (enemies come from the world, the room's ways at its walls): the first time at the walls; again too.
	var walls_first := 0
	for index in range(from, again_from):
		walls_first += 1 if float(spawned_rows[index]["inset"]) <= WAY_INSET else 0
	var walls_again := 0
	for index in range(again_from, spawned_rows.size()):
		walls_again += 1 if float(spawned_rows[index]["inset"]) <= WAY_INSET else 0
	check_eq(walls_first, again_from - from, "§8д A4 the room's waves come in by its ways at the walls (first time)")
	# Q-42: the waves again come as the room's own waves - by its ways.
	check(at_once > 0 and walls_again == at_once, "§8яэ.3, §8д A4 the room's waves again by its ways at the walls: %d of %d" % [walls_again, at_once])
	await _clear(60.0)
	var second := _roles_from(again_from)
	first.sort()
	second.sort()
	check_eq(second, first, "§8яэ.3 every wave of the room again: %d then %d" % [first.size(), second.size()])
	check_eq(int(director.run.scrap) - scrap_mid, first_scrap, "§8яэ.3 the room's reward again (twice in all)")
	check_eq(director.state, RunDirector.State.CLEARED, "control: cleared again")
	# Once a room.
	place_player(spot)
	await physics_frames(3)
	await tap(&"interact")
	await physics_frames(6)
	check_eq(director.state, RunDirector.State.CLEARED, "§8яэ.3 once a room: E again does nothing")
	await _done()
	return true


# --- §8яэ.1: «Пневмопочта» -----------------------------------------------------------------------

func test_the_tube_sends_the_workshops_people() -> bool:
	await _start(7121, {&"run/start_tier": 3.0, &"t3/vent_offer": 1.0, &"decree/force": 0.0}, "tier3_71d")
	var plan: TierPlan = director.run.tier
	var fork := 0
	for index in plan.size():
		if fork == 0 and bool(plan.rooms[index].get("fork_after", false)):
			fork = index + 1
	check(fork > 0, "control: tier 3's plan has a fork")
	if fork > 0:
		director.run.room = fork
		director.call(&"_start_tier_room")
		await physics_frames(3)
		await _clear(60.0)
		await physics_frames(8)
		check(door_of(Door.KIND_VENT) != null, "control: the fork offers «Пневмопочта» (t3/vent_offer 1)")
		if door_of(Door.KIND_VENT) != null and await walk_through(Door.KIND_VENT, 3.0):
			var from := spawned.size()
			var rooms := 0
			for step in 3:
				if director.run.path != Door.KIND_VENT or director.room_type() == TierPlan.BOSS or director.on_stairs():
					break
				if TierPlan.FIGHTING.has(director.room_type()) or director.room_type() == TierPlan.ELITE:
					rooms += 1
					await _clear(60.0)
				await physics_frames(8)
				var kind := _next_door()
				if kind == &"" or not await walk_through(kind, 3.0):
					break
			var roles := _roles_from(from)
			var own: Array[StringName] = []
			var workers := 0
			for role in roles:
				if T3_ROLES.has(role) and not own.has(role):
					own.append(role)
				workers += 1 if T2_WORKERS.has(role) else 0
			check(rooms >= 1 and not roles.is_empty(), "control: «Пневмопочта»'s rooms fought (%d): %s" % [rooms, roles])
			check(own.is_empty(), "§8яэ.1 «Пневмопочта»: no people of tier 3 %s" % [own])
			check(workers > 0, "§8яэ.1 «Пневмопочта»: the workers of «Цеха» %s" % [roles])
	await _done()
	return true
