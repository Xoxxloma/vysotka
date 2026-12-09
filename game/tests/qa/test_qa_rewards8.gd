## Acceptance, rules 8b.13, 15-17, 22 (task 8, D-044; e054673, a30e1df): the rewards
## of the rooms. 17: scrap for a cleared fighting room - a skirmish 5, a fight 10, a
## horde 15, an elite room 20 (`reward/scrap_*`); no «scrap or nothing», no choice of
## 8a.9; healing only by a rest (`tier/rest_heal` 20) and the serum. 13: after every
## second cleared fighting room an upgrade at the free point of navigation nearest the
## room's centre; E - three cards, the game standing still; not taken - gone with the
## room. 21: Space does nothing on the screen. 22: the pause lists the upgrades taken.
## 15-16: the director's part of the upgrades - «Рекуператор» -0.3 s for a swing that
## touched anyone, never ready sooner than 4 s after the shot; «Нанорем» 5 kills in
## 3 s heal 10; «Сыворотка» 50/100 -> 100/125 (R-44); «Без тормозов» +15 at once.
##
## The code (game-developer's slice 8.1, part B): RunDirector room_type(),
## get_upgrade_pickups(), offered_upgrades(), taken_upgrades(), state CHOOSE,
## run.scrap, run.upgrades; UpgradePickup (taken); the overlay's cards
## (CardChoiceScreen); PauseOverlay.get_taken_text(). Read by name at run time;
## until the code holds `reward/scrap_skirmish`, PENDING.
extends "res://tests/qa/qa_base.gd"

var META_PATH: String = qa_meta_path("rewards8")
## Rules 8b.17.
const SCRAP := {&"skirmish": 5, &"fight": 10, &"horde": 15, &"elite": 20}
const FIGHTING: Array[StringName] = [&"skirmish", &"fight", &"horde", &"elite"]
const REST_HEAL := 20.0
## Task 14 (§8ж.5): «Нанорем» remade - game-developer2's line.
const NANOREM_14 := "&\"upgrade/nanorem_below\":"
const QUIET := {
	&"run/structure": 1.0, &"run/rewards": 1.0, &"drum/preset": 3.0,
	&"creep/damage": 0.0, &"brute/damage": 0.0, &"shooter/rivet_damage": 0.0, &"shooter/bottle_damage": 0.0,
	&"wave/spawn_telegraph": 0.0, &"env/count_max": 0.0, &"psychosis/bonus_max": 0.0,
}
## Every upgrade at its «Раз» but the serum and «Без тормозов» (rules 8b.16): a
## choice then offers just those two.
const ALL_BUT_SERUM_AND_NOBRAKES := {
	&"karepin": 2, &"servo": 1, &"synapse": 2, &"reflex": 2, &"thrust": 2, &"tupolin": 1,
	&"hydraulics": 1, &"tsiatim": 2, &"recuperator": 1, &"damper": 2, &"nanorem": 1, &"n7": 2,
}


static func global_script(name: StringName) -> Script:
	for entry in ProjectSettings.get_global_class_list():
		if entry["class"] == name:
			return load(entry["path"])
	return null


func _use_test_meta() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(META_PATH))
	global_script(&"MetaStore").set(&"path", META_PATH)


func _drop_test_meta() -> void:
	global_script(&"MetaStore").set(&"path", "")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(META_PATH))


func _state(name: String) -> int:
	return int((RunDirector.State as Dictionary).get(name, -100))


func _pickups() -> Array:
	return director.call(&"get_upgrade_pickups")


func _a_door() -> StringName:
	var names := (Door as Script).get_script_constant_map()
	for key: String in ["KIND_FIGHT", "KIND_NEXT", "KIND_STAIRS", "KIND_VENT", "KIND_FLATS", "KIND_REST"]:
		if names.has(key) and door_of(names[key]) != null:
			return names[key]
	return &""


## E beside `pickup`: true when the choice opened.
func _open(pickup: Node3D) -> bool:
	place_player(pickup.global_position + Vector3(0.6, 0.0, 0.0))
	await physics_frames(2)
	await tap(&"interact")
	await physics_frames(3)
	return director.state == _state("CHOOSE")


## Picks the card of `id` (or the first) with its number key; the id picked.
func _pick(id: StringName = &"") -> StringName:
	var offered: Array = director.call(&"offered_upgrades")
	var index := maxi(offered.find(id), 0) if id != &"" else 0
	var chosen: StringName = offered[index] if index < offered.size() else &""
	await press_key([KEY_1, KEY_2, KEY_3, KEY_4][mini(index, 3)])
	await physics_frames(3)
	return chosen


## A walker's radius (RoomNav's agent).
const WALKER := 0.45


## Free for a walker: clear of every obstacle, block, shaft and hatch of the room.
func _free(local: Vector2) -> bool:
	return arena.layout.is_free(local, WALKER)


## Rules 8b.13 (665c2e8): seen by the camera - 2.5 m of free floor south of it (the
## camera looks from the south, +z).
const SEEN := 2.5


## Free floor every 0.25 m for SEEN south of `local`.
func _seen(local: Vector2) -> bool:
	var d := 0.25
	while d <= SEEN + 0.001:
		if not arena.layout.is_free(local + Vector2(0.0, d), 0.0):
			return false
		d += 0.25
	return true


## The free point of the room nearest its centre that the camera sees, on a grid of
## 0.25 m: how far it is.
func _nearest_free_from_centre() -> float:
	var best := INF
	var half := arena.layout.size * 0.5
	var step := 0.25
	var x := -half.x
	while x <= half.x:
		var z := -half.y
		while z <= half.y:
			var at := Vector2(x, z)
			if at.length() < best and _free(at) and _seen(at):
				best = at.length()
			z += step
		x += step
	return best


## A whole tier: each cleared fighting room pays its scrap and heals nothing; an
## upgrade lies after every second one, near the centre, out of every block; E - three
## different cards, the game paused, Space nothing, a number key takes one; the one in
## the fourth room left - gone with the room; a rest heals 20; the pause lists what was
## taken; nothing of 8a.9 is laid.
func test_a_tier_pays_by_its_rooms_and_lays_an_upgrade_every_second() -> bool:
	if not awaits("reward/scrap_skirmish", "rules 8b.13, 17: the rewards of the rooms"):
		return true
	_use_test_meta()
	await start_main(8401, QUIET)
	no_hit_stop()
	var cleared := 0
	var taken: Dictionary = {}
	var left_behind: Node3D = null
	var rests := 0
	for room in 14:
		await physics_frames(3)
		var type: StringName = director.call(&"room_type")
		if type == &"boss":
			break
		if FIGHTING.has(type):
			var scrap: int = director.run.scrap
			var heals := healed.size()
			var extra := 0 if bool(director.call(&"augment_due")) or type != &"elite" else 1
			await clear_room(120.0)
			await physics_frames(5)
			cleared += 1
			check_eq(director.run.scrap - scrap, int(SCRAP[type]), "§8b.17 %s, a %s: its scrap" % [room_label(), type])
			check_eq(healed.size(), heals, "§8b.17 %s: a cleared room heals nothing" % room_label())
			check(director.get_rewards().is_empty(), "§8b.17 %s: nothing of 8a.9 is laid" % room_label())
			var pickups := _pickups()
			var wanted := (1 if cleared % 2 == 0 else 0) + extra
			check_eq(pickups.size(), wanted, "§8b.13 %s: fighting room %d cleared - %d upgrade(s)" % [room_label(), cleared, wanted])
			for pickup: Node3D in pickups:
				var local := arena.to_local(pickup.global_position)
				var at := Vector2(local.x, local.z)
				check(_free(at), "§8b.13 %s: the upgrade lies on a free point (no obstacle, shaft, hatch): %s" % [room_label(), at])
				check(_seen(at), "§8b.13 (665c2e8) %s: 2.5 m of free floor south of the upgrade - the camera sees it: %s" % [room_label(), at])
				# One upgrade: the seen free point nearest the centre (two: 1.6 m to either
				# side, R-42); the slack is the search grid and the floor's clearance.
				var nearest := _nearest_free_from_centre()
				var slack := 1.0 + (1.6 if pickups.size() > 1 else 0.0)
				check(at.length() <= nearest + slack, "§8b.13 %s (%s): the free point nearest the centre is %.2f m off, the upgrade %.2f m" % [room_label(), arena.layout.id, nearest, at.length()])
			if not pickups.is_empty() and cleared == 4:
				left_behind = pickups[0]
			elif not pickups.is_empty():
				for pickup: Node3D in pickups:
					if not await _open(pickup):
						failures.append("§8b.13 %s: E by the upgrade opened no choice" % room_label())
						continue
					var offered: Array = director.call(&"offered_upgrades")
					var distinct: Dictionary = {}
					for id in offered:
						distinct[id] = true
					check(offered.size() == 3 and distinct.size() == 3, "§8b.14 three different: %s" % [offered])
					check(tree.paused, "§8b.13 the game stands still")
					check(overlay.cards.is_open() and overlay.cards.cards().size() == 3, "§8b.13 a screen of three cards")
					await press_key(KEY_SPACE)
					await physics_frames(3)
					check(director.state == _state("CHOOSE") and overlay.cards.is_open(), "§8b.21 Space does nothing on the screen")
					var id := await _pick()
					taken[id] = int(taken.get(id, 0)) + 1
					check(director.state == _state("CLEARED") and not tree.paused, "§8b.13 a card taken - the game goes on")
					check_eq(director.call(&"taken_upgrades"), taken, "§8b.14 the run holds what was taken, stacked")
		elif type == &"rest":
			rests += 1
		var kind := _a_door()
		if kind == &"":
			break
		# Before a rest the hero is hurt, so its heal shows.
		var next_is_rest := String(director.call(&"room_info").get("next_type", "")) == "rest"
		if next_is_rest:
			player.health.hp = player.health.max_hp - 50.0
		var heals_before := healed.size()
		if not await walk_through(kind):
			break
		if left_behind != null:
			await physics_frames(2)
			check(not is_instance_valid(left_behind) or not left_behind.is_inside_tree(), "§8b.13 the upgrade not taken is gone with its room")
			left_behind = null
		if next_is_rest:
			await physics_frames(5)
			var got := healed.slice(heals_before)
			# 20 (8a.9); 25 since task 32 T1 (the author's balance, 8в.15 item 15) - by the code's own line.
			code_holds("")
			var rest_heal := 25.0 if String(_game_sources.get("res://run/tier_plan.gd", "")).contains("&\"tier/rest_heal\": 25.0") else REST_HEAL
			check(got.size() == 1 and is_equal_approx(got[0], rest_heal), "§8b.17 a rest heals %d: %s" % [int(rest_heal), got])
	check(cleared >= 6, "control: the walk cleared the fighting rooms of the tier: %d" % cleared)
	check(rests >= 1, "control: the walk passed a rest")
	# 22: the pause names what was taken.
	var pause := main.get_node(^"PauseOverlay")
	await press_key(KEY_ESCAPE)
	await frames(3)
	check(PauseOverlay.is_menu_open(tree), "control: the pause menu is open")
	var text := String(pause.call(&"get_taken_text"))
	for id: StringName in taken:
		var title := ui_text(global_script(&"Upgrades").get_script_constant_map()["TITLES"][id])
		var named := "«%s»" % title + (" ×%d" % taken[id] if int(taken[id]) > 1 else "")
		check(text.contains(named), "§8b.22 the pause lists %s: «%s»" % [named, text])
	await finish()
	_drop_test_meta()
	return true


## 16 with task 25 §6: the serum - 50/100 to 75/125 (+25 to the max, those 25 full; R-44's
## 100/125 before); «Без тормозов» - psychosis +15 at once.
## Every other upgrade at its «Раз»: the choice offers just these two.
func test_the_serum_heals_to_100_of_125_and_nobrakes_adds_15() -> bool:
	if not awaits("reward/scrap_skirmish", "rules 8b.16: the serum and «Без тормозов»"):
		return true
	_use_test_meta()
	await start_main(8402, QUIET)
	no_hit_stop()
	var all_but := ALL_BUT_SERUM_AND_NOBRAKES.duplicate()
	# §8ж.5 (task 14): «Нанорем» taken twice now.
	if code_holds(NANOREM_14):
		all_but[&"nanorem"] = 2
	for id: StringName in all_but:
		director.run.upgrades[id] = all_but[id]
	global_script(&"Upgrades").call(&"apply", director.run.upgrades)
	var choices := 0
	for room in 8:
		await physics_frames(3)
		if not FIGHTING.has(director.call(&"room_type")):
			if _a_door() == &"" or not await walk_through(_a_door()):
				break
			continue
		await clear_room(120.0)
		await physics_frames(5)
		for pickup: Node3D in _pickups():
			if not await _open(pickup):
				continue
			var offered: Array = director.call(&"offered_upgrades")
			var sorted := offered.map(func(id: StringName) -> String: return String(id))
			sorted.sort()
			check_eq(sorted, ["nobrakes", "serum"], "§8b.14 the rest at their «Раз»: the serum and «Без тормозов» only")
			if choices == 0:
				player.health.hp = 50.0
				var max_before := player.health.max_hp
				await _pick(&"serum")
				check_near(player.health.max_hp, max_before + 25.0, "§8b.16 the serum: the max +25")
				# Task 25 §6 (the author): one rule - +25 to the max, those 25 full at once; no second
				# heal of 25 (it was R-44's 50/100 -> 100/125).
				check_near(player.health.hp, 75.0, "§8яд §6 the serum: 50/100 -> 75/125")
			else:
				var psychosis := drum.psychosis_accumulated()
				await _pick(&"nobrakes")
				check_near(drum.psychosis_accumulated() - psychosis, 15.0, "§8b.16 «Без тормозов»: psychosis +15 at once", 0.001)
			choices += 1
		if choices >= 2:
			break
		if _a_door() == &"" or not await walk_through(_a_door()):
			break
	check_eq(choices, 2, "control: two choices made")
	await finish()
	_drop_test_meta()
	return true


## 15-16: «Рекуператор» - a swing that touched three: -0.3 s once; a swing that missed:
## nothing; swinging on, the drum is ready 4 s after the shot, not sooner - with two
## «Циатим-46» (4 s) too. Brutes for bags: a finisher hardly moves them.
func test_the_recuperator_cuts_0_3_a_swing_never_under_4_s() -> bool:
	if not awaits("reward/scrap_skirmish", "rules 8b.15: «Рекуператор»"):
		return true
	_use_test_meta()
	await start_main(8403, QUIET.merged({&"brute/hp": 100000.0, &"creep/hp": 100000.0}))
	no_hit_stop()
	await stage()
	director.run.upgrades[&"recuperator"] = 1
	var ahead := _inward()
	var side := ahead.cross(Vector3.UP)
	# Far off, out of the wave's 5 m: the drum works while it lives.
	var keeper := spawn(&"creep", player.global_position - ahead * 9.0)
	await physics_frames(3)
	_ready_times.clear()
	Events.drum_ready.connect(_on_drum_ready)
	for row: Array in [[0, "one shot"], [2, "two «Циатим-46»"]]:
		director.run.upgrades[&"tsiatim"] = int(row[0])
		global_script(&"Upgrades").call(&"apply", director.run.upgrades)
		await game_seconds(0.7)
		if not drum.is_ready():
			drum.advance(drum.cooldown_left() + 0.001)
		await tap(&"drum_fire")
		var shot_at := clock.now
		# The bags come after the wave.
		var bags: Array[Enemy] = []
		for offset in [-1.2, 0.0, 1.2]:
			bags.append(await _enemy(&"brute", player.global_position + ahead * 1.6 + side * offset))
		await game_seconds(0.3)
		# A swing away from them: no cut.
		aim(-ahead)
		var left := drum.cooldown_left()
		var swung_at := clock.now
		await tap(&"punch")
		await game_seconds(0.25)
		check_near(left - drum.cooldown_left(), clock.now - swung_at, "§8b.16 %s: a swing that touched no one cuts nothing" % row[1], 1.5 * TICK)
		await game_seconds(0.7)
		# One swing over all three: -0.3 once.
		aim(ahead)
		var from := enemy_hits.size()
		left = drum.cooldown_left()
		swung_at = clock.now
		await tap(&"punch")
		await game_seconds(0.25)
		var touched: Dictionary = {}
		for hit in enemy_hits.slice(from):
			touched[hit["enemy"]] = true
		check_eq(touched.size(), 3, "control: the swing touched the three")
		if int(row[0]) == 0:
			var cut := left - drum.cooldown_left() - (clock.now - swung_at)
			check_near(cut, 0.3, "§8b.16 «Рекуператор»: a swing that touched three: -0.3 s, once", 1.5 * TICK)
		# Swinging on till the drum is ready.
		_ready_times.clear()
		var until := shot_at + 7.0
		while _ready_times.is_empty() and clock.now < until:
			await tap(&"punch")
			await physics_frames(2)
		check(not _ready_times.is_empty(), "control: the drum got ready")
		if not _ready_times.is_empty():
			check_near(_ready_times[0] - shot_at, 4.0, "§8b.15 %s and «Рекуператор» swinging on: ready 4 s after the shot, not sooner" % row[1], 2.0 * TICK)
		for bag in bags:
			kill(bag)
		await physics_frames(3)
	Events.drum_ready.disconnect(_on_drum_ready)
	kill(keeper)
	global_script(&"Upgrades").call(&"clear")
	await finish()
	_drop_test_meta()
	return true


var _ready_times: Array[float] = []


func _on_drum_ready() -> void:
	_ready_times.append(clock.now)


## 16: «Нанорем» - 4 kills in 3 s heal nothing; 5 heal 10; 10 heal 20 (the count
## begins again).
func test_the_nanorem_heals_10_for_5_kills_in_3_s() -> bool:
	if not awaits("reward/scrap_skirmish", "rules 8b.16: «Нанорем»"):
		return true
	if code_holds(NANOREM_14):
		pending("§8б.16 «Нанорем» 10 for 5 kills - replaced by §8ж.5 (test_qa_nanorem14)")
		return true
	_use_test_meta()
	await start_main(8404, QUIET)
	no_hit_stop()
	await stage()
	director.run.upgrades[&"nanorem"] = 1
	# A creep far off keeps the fight on between the batches.
	var keeper := spawn(&"creep", player.global_position + _inward() * 10.0)
	for row: Array in [[4, 0.0], [5, 10.0], [10, 20.0]]:
		player.health.hp = 40.0
		await game_seconds(3.5)
		var batch: Array[Enemy] = []
		for i in int(row[0]):
			batch.append(await _enemy(&"creep", player.global_position + _inward() * 3.0 + Vector3(float(i) * 0.3 - 1.5, 0.0, 0.0)))
		var from := healed.size()
		for creep in batch:
			kill(creep)
			await game_seconds(0.2)
		await physics_frames(3)
		var total := 0.0
		for amount in healed.slice(from):
			total += amount
		check_near(total, float(row[1]), "§8b.16 «Нанорем»: %d kills within 3 s heal %d" % [row[0], int(row[1])])
	kill(keeper)
	await finish()
	_drop_test_meta()
	return true


## Into the room from where the hero stands.
func _inward() -> Vector3:
	var to := arena.global_position - player.global_position
	to.y = 0.0
	return to.normalized() if to.length() > 0.5 else Vector3.FORWARD


## An enemy of `role` at `at`, waited till it has stepped in (is_active).
func _enemy(role: StringName, at: Vector3) -> Enemy:
	var enemy := spawn(role, at)
	var until := clock.now + 1.5
	while not enemy.is_active() and clock.now < until:
		await physics_frames(1)
	await physics_frames(1)
	return enemy
