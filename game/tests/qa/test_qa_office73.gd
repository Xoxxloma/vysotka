## Acceptance of batch 73 (docs/tasks/73_playtest_task72.md), in the real game: res://main.tscn, tier 3 as the
## director builds it, the hero's real keys (punch, dash, the aim).
##   - §8яэ.4 «Циркуляр» (73.5): the ring strikes a hero who stands (`kadr/ring_damage` 16, once a ring); a dash
##     through the band takes him through with no damage (the dash's i-frames, dodged);
##   - §8ях.11а «Начальник отдела» (73.4): after his pinball he is dizzy `chief/dizzy` (75.3: 1.2 s) - his window, the stars
##     over his head;
##   - §2а.11 (73.3): the institution's furniture of a `t3_*` room breaks under the hero's punches: a thing takes
##     `break/office_hits` 3 blows, one from 4 m² `break/office_hits_big` 5 (a heavy blow counts 2);
##   - §8ях.11а (73.2): no Fused on tier 3 («Слитых на ярусе 3 нет»);
##   - task 72б (5429f04f): `run/start_draws` 8 and `run/start_augments` 3 - 8 levels of cards and 3 modules more.
## The hero untouchable (player/max_hp); every knob through start_main, given back in finish().
extends "res://tests/qa/qa_base.gd"

## §8яэ.4: kadr/ring_damage 16, kadr/ring_warn 0.5.
const RING_DAMAGE := 16.0
const RING_TAG := &"kadr_circular"
const RING_GROUP := &"kadr_circulars"
## §8ях.11а (73.4) with task 75.3 (the author: «в стане он стоит долго»): chief/dizzy 1.2.
const DIZZY_SEC := 1.2
## §2а.11 (73.3): break/office_hits 3, break/office_hits_big 5 from 4 m².
const OFFICE_HITS := 3
const OFFICE_HITS_BIG := 5
const BIG_AREA := 4.0
## Task 72б: the author's debug start.
const START_DRAWS := 8
const START_AUGMENTS := 3
const T3_ON := {
	&"run/structure": 1.0, &"run/tiers": 3.0, &"run/roof": 1.0, &"player/max_hp": 100000.0,
	&"wave/spawn_telegraph": 0.0, &"psychosis/bonus_max": 0.0, &"roof/intro": 0.0, &"boss2/intro": 0.0,
	&"run/start_tier": 3.0,
}

var roles_seen: Dictionary = {}


func _start(run_seed: int, knobs: Dictionary, save: String) -> void:
	MetaStore.path = qa_meta_path(save)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.reach_tier(3)
	code_defaults = true
	await start_main(run_seed, T3_ON.merged(knobs, true))
	no_hit_stop()
	keyboard_device()
	roles_seen = {}
	await physics_frames(5)


func _done() -> void:
	await finish()
	if not MetaStore.path.is_empty():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.path = ""


func _ring_hits_from(from: int) -> Array[float]:
	var out: Array[float] = []
	for index in range(from, player_hits.size()):
		var hit := player_hits[index]
		if hit != null and hit.tag == RING_TAG:
			out.append(hit.amount)
	return out


## The next ring of his (it comes out of «Циркуляр», С7/С8); null none within `most` s.
func _next_ring(kadr: Node3D, most: float, seen: Array) -> Node3D:
	var until := clock.now + most
	while clock.now < until and is_instance_valid(kadr):
		for node in tree.get_nodes_in_group(RING_GROUP):
			if not seen.has(node.get_instance_id()):
				seen.append(node.get_instance_id())
				return node as Node3D
		await physics_frames(1)
	return null


# --- «Циркуляр» ------------------------------------------------------------------------------

func test_the_circular_strikes_who_stands_and_a_dash_goes_through() -> bool:
	await _start(7301, {&"run/start_at_boss": 1.0, &"drum/cooldown": 0.5}, "office73a")
	var kadr: Kadrovik = null
	var until := clock.now + 3.0
	while kadr == null and clock.now < until:
		await physics_frames(1)
		for node in tree.get_nodes_in_group(Enemy.GROUP):
			if node is Kadrovik and main.is_ancestor_of(node):
				kadr = node
	check(kadr != null, "control: tier 3's boss room has the Kadrovik")
	if kadr == null:
		await _done()
		return true
	var spot := kadr.desk_front() + kadr.facing * 5.0
	var seen: Array = []
	# 1. He stands: the ring takes him once, 16.
	place_player(spot)
	var ring := await _next_ring(kadr, 25.0, seen)
	check(ring != null, "§8яэ.4 «Циркуляр» comes in «Анкета» (С7)")
	if ring == null:
		await _done()
		return true
	place_player(spot)
	var from := player_hits.size()
	var hp := player.health.hp
	while is_instance_valid(ring) and float(ring.call(&"reach")) < flat_distance(ring.get(&"centre"), player.global_position) + 1.5:
		await physics_frames(1)
	var hits := _ring_hits_from(from)
	var took := 0.0
	for amount in hits:
		took += amount
	check_eq(hits.size(), 1, "§8яэ.4 «Циркуляр» strikes a hero who stands, once a ring (%s)" % [hits])
	check_near(took, RING_DAMAGE, "§8яэ.4 «Циркуляр»: kadr/ring_damage 16", 0.01)
	check(hp - player.health.hp >= RING_DAMAGE - 0.01, "§8яэ.4 his health went down by it (%.1f)" % (hp - player.health.hp))
	# 2. The next ring: a dash at the band, into it, takes him through with no damage.
	var dashed := false
	var dodged := 0
	var ring_hits := 0
	var tries := 0
	while not dashed and tries < 3:
		tries += 1
		place_player(spot)
		ring = await _next_ring(kadr, 30.0, seen)
		if ring == null:
			break
		place_player(spot)
		from = player_hits.size()
		var done := false
		while is_instance_valid(ring) and not done:
			var centre: Vector3 = ring.get(&"centre")
			var gap := flat_distance(centre, player.global_position) - float(ring.call(&"reach"))
			if bool(ring.call(&"is_moving")) and gap < 1.0 and gap > 0.2:
				aim_at(centre)
				await tap(&"dash")
				dashed = true
				done = true
			elif gap <= 0.2:
				done = true
			else:
				await physics_frames(1)
		if not dashed:
			continue
		await game_seconds(0.6)
		if is_instance_valid(ring):
			dodged = int(ring.get(&"dodged"))
			ring_hits = int(ring.get(&"hits"))
		hits = _ring_hits_from(from)
	check(dashed, "control: the hero dashed at a ring's band (%d rings)" % tries)
	if dashed:
		check_eq(hits.size(), 0, "§8яэ.4 a dash through «Циркуляр»: no damage (%s)" % [hits])
		check_eq(ring_hits, 0, "§8яэ.4 the ring did not strike him in his dash")
		check_eq(dodged, 1, "§8яэ.4 he went through it dodging (the dash's i-frames)")
	await _done()
	return true


static func flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


# --- «Начальник отдела»: the pinball, then 2 s dizzy -----------------------------------------

func _chief() -> ChiefOfDepartment:
	for enemy in waves.get_enemies():
		if enemy is ChiefOfDepartment:
			return enemy
	return null


func test_after_his_pinball_the_chief_is_dizzy_a_short_while() -> bool:
	await _start(7103, {}, "office73b")
	var plan: TierPlan = director.run.tier
	var room := 0
	for index in plan.size():
		if ChiefRoom.is_chief(plan.rooms[index]):
			room = index + 1
	check(room > 0, "control: tier 3's plan has the chief's room")
	if room == 0:
		await _done()
		return true
	director.run.room = room
	director.call(&"_start_tier_room")
	var chief: ChiefOfDepartment = null
	var until := clock.now + 5.0
	while chief == null and clock.now < until:
		await physics_frames(1)
		chief = _chief()
	check(chief != null, "control: the chief in his room")
	if chief == null:
		await _done()
		return true
	# The hero far from him at the hall's other end: he does not strike, the chief's chains end on the pinball.
	var windows: Array[Array] = []
	var was_open := false
	var opened_at := 0.0
	var stars := true
	var rolled := false
	until = clock.now + 40.0
	while clock.now < until and windows.size() < 2 and is_instance_valid(chief):
		await physics_frames(1)
		rolled = rolled or chief.bounces_done > 0
		var open := chief.is_open()
		if open and not was_open:
			opened_at = clock.now
			stars = true
		if open:
			stars = stars and (chief.dizzy_shown() or clock.now - opened_at < 0.05)
		if was_open and not open:
			windows.append([clock.now - opened_at, chief.bounces_done, stars])
		was_open = open
	check(rolled, "control: his pinball bounced off the walls")
	check(not windows.is_empty(), "§8ях.11а after his pinball a window comes (40 s)")
	for row in windows:
		check_near(float(row[0]), DIZZY_SEC, "§8ях.11а (75.3) after the pinball he is dizzy chief/dizzy 1.2 s (%d bounces)" % int(row[1]), 0.1)
		check(bool(row[2]), "§8ях.11а the stars over his head all through his window")
	print("QA-73 chief windows: %s" % [windows])
	await _done()
	return true


# --- the furniture of t3_* breaks ------------------------------------------------------------

func test_the_institution_s_furniture_breaks_under_punches() -> bool:
	await _start(7302, {}, "office73c")
	# The run comes onto tier 3's stairs: its first fighting room, as the director builds it.
	var plan: TierPlan = director.run.tier
	for index in plan.size():
		if TierPlan.FIGHTING.has(plan.type_of(index + 1)) and not ChiefRoom.is_chief(plan.rooms[index]):
			director.run.room = index + 1
			break
	director.call(&"_start_tier_room")
	await physics_frames(3)
	var id := String(arena.layout.id)
	check(id.begins_with("t3_"), "control: tier 3's first fighting room is a t3_* room (%s)" % id)
	await clear_room(60.0)
	var things: Array[Breakable] = []
	for thing in Breakables.of(arena):
		if thing.soft and not thing.is_broken() and thing.index >= 0:
			things.append(thing)
	check(not things.is_empty(), "§2а.11 the room %s has the institution's furniture that breaks" % id)
	var done := 0
	for thing in things:
		if done >= 2:
			break
		var area := thing.footprint.get_area()
		var want := OFFICE_HITS_BIG if area >= BIG_AREA else OFFICE_HITS
		check_eq(thing.hits_left(), want, "§2а.11 %.1f m²: break/office_hits%s %d" % [area, "_big" if want == OFFICE_HITS_BIG else "", want])
		var centre := Vector3(thing.global_position.x, 0.0, thing.global_position.z)
		var edge := thing.nearest(player.global_position)
		var out := Vector3(edge.x - centre.x, 0.0, edge.z - centre.z)
		if out.length() < 0.01:
			out = Vector3.BACK
		place_player(Vector3(edge.x, 0.0, edge.z) + out.normalized() * 0.7)
		await physics_frames(2)
		aim_at(centre)
		var punches := 0
		var first_took := false
		while not thing.is_broken() and punches < want + 2:
			var left := thing.hits_left()
			aim_at(centre)
			await tap(&"punch")
			await game_seconds(0.4)
			punches += 1
			if punches == 1:
				first_took = thing.hits_left() < left or thing.is_broken()
		check(first_took, "§2а.11 any punch of the hero's counts (the first took it %d -> %d)" % [want, thing.hits_left()])
		check(thing.is_broken(), "§2а.11 the punches break it (%d punches, %.1f m²)" % [punches, area])
		check(punches <= want, "§2а.11 within its %d blows (%d)" % [want, punches])
		done += 1
	await _done()
	return true


# --- no Fused on tier 3 ----------------------------------------------------------------------

func _note_roles() -> void:
	for node in tree.get_nodes_in_group(Enemy.GROUP):
		if node is Enemy and main.is_ancestor_of(node):
			roles_seen[StringName((node as Enemy).role)] = true


func test_no_fused_on_tier_3() -> bool:
	await _start(7303, {}, "office73d")
	var plan: TierPlan = director.run.tier
	var rooms := 0
	var fused_in: Array[String] = []
	for index in plan.size():
		if rooms >= 5:
			break
		var room := index + 1
		if not TierPlan.FIGHTING.has(plan.type_of(room)) or ChiefRoom.is_chief(plan.rooms[index]) or plan.type_of(room) == TierPlan.BOSS:
			continue
		director.run.room = room
		director.call(&"_start_tier_room")
		await physics_frames(3)
		rooms += 1
		var left := 90.0
		while director.state == RunDirector.State.FIGHT and left > 0.0:
			_note_roles()
			if roles_seen.has(&"fused") and not fused_in.has(String(arena.layout.id)):
				fused_in.append("%d %s" % [room, arena.layout.id])
			for enemy in waves.get_enemies():
				if is_instance_valid(enemy) and enemy is Enemy and (enemy as Enemy).is_active():
					kill(enemy)
			var was := clock.now
			await physics_frames(1)
			left -= wait_step(was)
	check(rooms >= 4, "control: %d fighting rooms of tier 3 played" % rooms)
	check(roles_seen.size() >= 3, "control: roles met %s" % [roles_seen.keys()])
	check(not roles_seen.has(&"fused") and fused_in.is_empty(), "§8ях.11а no Fused on tier 3: %s (%s)" % [fused_in, roles_seen.keys()])
	await _done()
	return true


# --- the author's debug start ----------------------------------------------------------------

func _card_levels() -> int:
	var sum := 0
	for id: StringName in director.run.upgrades:
		sum += int(director.run.upgrades[id])
	return sum


func _modules() -> int:
	var count := 0
	for chamber in drum.drum.chamber_count():
		if not drum.drum.is_empty_chamber(chamber) and drum.drum.module_at(chamber) != ModuleDb.NONE:
			count += 1
	return count


func test_start_draws_8_and_augments_3() -> bool:
	await _start(7304, {}, "office73e")
	var base_cards := _card_levels()
	var base_modules := _modules()
	check_eq(int(director.run.level), 3, "control: tier 3")
	await _done()
	await _start(7304, {&"run/start_draws": float(START_DRAWS), &"run/start_augments": float(START_AUGMENTS)}, "office73e")
	check_eq(int(director.run.level), 3, "control: tier 3 with the debug start")
	check_eq(_card_levels() - base_cards, START_DRAWS, "72б run/start_draws 8: 8 levels of cards (%s)" % [director.run.upgrades])
	check_eq(_modules() - base_modules, START_AUGMENTS, "72б run/start_augments 3: 3 modules more (%s)" % [drum.drum.module_ids()])
	await _done()
	return true
