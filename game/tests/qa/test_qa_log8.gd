## Acceptance, rules 8b.24 (task 8, D-044) - the upgrades' part of the run's record -
## and 7a.3 (33613db): the boss's pace off the hero's base speed.
## 24: each choice - what was offered, what was taken, the screen's seconds, the
## room's number; at the door of the boss - the fists' damage and tempo factors from
## the upgrades and their product. The forks keep what the path taken changed.
## 7a.3: the personas' speed is a share of the hero's base `player/speed`; «Тяга
## Кораблева» speeds the hero, not her.
##
## The code (game-developer's 169d802): RunLog.tier_snapshot() "choices" (kind,
## room, type, offered, taken, chamber, replaced, screen_sec), "fists_at_boss"
## (damage, tempo, product), "forks"[].change; RunDirector offered_upgrades(),
## get_upgrade_pickups(); Upgrades.apply/clear. The augments' part of the record
## comes with game-developer2's part E. Until the code holds `"fists_at_boss"`,
## PENDING.
extends "res://tests/qa/qa_base.gd"

var META_PATH: String = qa_meta_path("log8")
const FIGHTING: Array[StringName] = [&"skirmish", &"fight", &"horde", &"elite"]
const QUIET := {
	&"run/structure": 1.0, &"run/rewards": 1.0, &"drum/preset": 7.0,
	&"creep/damage": 0.0, &"brute/damage": 0.0, &"shooter/rivet_damage": 0.0, &"shooter/bottle_damage": 0.0,
	&"wave/spawn_telegraph": 0.0, &"env/count_max": 0.0, &"player/max_hp": 1000.0,
}
## The fists' upgrades to take when offered: they make the factors at the boss more
## than 1.
const PREFER: Array[StringName] = [&"karepin", &"reflex"]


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


func _tier_record() -> Dictionary:
	return (main.get(&"run_log") as RunLog).tier_snapshot()


func _a_door() -> StringName:
	var names := (Door as Script).get_script_constant_map()
	for key: String in ["KIND_FIGHT", "KIND_NEXT", "KIND_REST", "KIND_FLATS", "KIND_STAIRS", "KIND_VENT"]:
		if names.has(key) and door_of(names[key]) != null:
			return names[key]
	return &""


static func types_of(rooms: Array) -> Array[String]:
	var out: Array[String] = []
	for room: Dictionary in rooms:
		out.append(String(room["type"]))
	return out


## 24: a whole tier walked, every upgrade taken (the fists' ones first): each choice
## in the record as it happened, with its screen's wall seconds; each fork with what
## its path changed; at the boss's door the fists' factors of what was taken.
func test_the_record_of_the_choices_the_forks_and_the_fists_at_the_boss() -> bool:
	_use_test_meta()
	await start_main(9301, QUIET)
	no_hit_stop()
	# One «Рефлекс Палова» from the start, so the tempo at the boss is more than 1
	# whatever the draws offer.
	director.run.upgrades[&"reflex"] = 1
	var taken: Dictionary = {&"reflex": 1}
	var choices := 0
	var forks := 0
	for step in 16:
		await physics_frames(3)
		if director.call(&"room_type") == &"boss":
			break
		if director.state == RunDirector.State.FIGHT:
			await clear_room(120.0)
			await physics_frames(5)
		for pickup: Node3D in director.call(&"get_upgrade_pickups"):
			place_player(pickup.global_position + Vector3(0.6, 0.0, 0.0))
			await physics_frames(2)
			var opened_at := Time.get_ticks_usec()
			await tap(&"interact")
			await physics_frames(3)
			if director.state != RunDirector.State.CHOOSE:
				failures.append("control: E by the upgrade opened no choice in %s" % room_label())
				continue
			var offered: Array = director.call(&"offered_upgrades")
			var pick: StringName = offered[0]
			for id in PREFER:
				if offered.has(id):
					pick = id
					break
			await frames(20)
			var keys: Array[Key] = [KEY_1, KEY_2, KEY_3]
			await press_key(keys[offered.find(pick)])
			var wall := (Time.get_ticks_usec() - opened_at) / 1000000.0
			await physics_frames(2)
			taken[pick] = int(taken.get(pick, 0)) + 1
			choices += 1
			var record: Array = _tier_record().get("choices", [])
			var upgrades := record.filter(func(c: Dictionary) -> bool: return c.get("kind") == "upgrade")
			check_eq(upgrades.size(), choices, "§8b.24 %s: each choice of an upgrade is in the record" % room_label())
			if upgrades.size() == choices:
				var item: Dictionary = upgrades[-1]
				var offered_text: Array = offered.map(func(id: StringName) -> String: return String(id))
				check_eq(item.get("offered"), offered_text, "§8b.24 %s: what was offered" % room_label())
				check_eq(item.get("taken"), String(pick), "§8b.24 %s: what was taken" % room_label())
				check_eq(int(item.get("room", -1)), int(director.run.room), "§8b.24 %s: the room's number" % room_label())
				var secs := float(item.get("screen_sec", -1.0))
				check(secs >= 0.0 and secs <= wall + 0.05, "§8b.24 %s: the screen's seconds %.3f within the %.3f s it was open" % [room_label(), secs, wall])
		var kind := _a_door()
		if kind == &"":
			break
		var path_door := [&"stairs", &"vent", &"flats"].has(kind)
		var at: int = director.run.room
		var before := types_of(director.run.tier.rooms)
		if not await walk_through(kind):
			break
		if path_door:
			forks += 1
			var record: Array = _tier_record().get("forks", [])
			check(not record.is_empty(), "§8b.24 the fork after room %d is in the record" % at)
			if not record.is_empty():
				var fork: Dictionary = record[-1]
				check_eq(int(fork.get("room", -1)), at, "§8b.24 the fork's room")
				check_eq(String(fork.get("taken", "")), String(kind), "§8b.24 the path taken")
				var changed := types_of(director.run.tier.rooms) != before
				check_eq(String(fork.get("change", "")) != "", changed, "§8b.18/24 the fork after room %d: a change written exactly when the run changed («%s»)" % [at, fork.get("change", "")])
	check(director.call(&"room_type") == &"boss", "control: the walk reached the boss's room")
	check(choices >= 3 and forks >= 2, "control: %d choices, %d forks" % [choices, forks])
	var karepin := int(taken.get(&"karepin", 0))
	var reflex := int(taken.get(&"reflex", 0))
	var damage := 1.0 + minf(0.15 * karepin, 0.3)
	var tempo := pow(1.2, reflex)
	var fists: Dictionary = _tier_record().get("fists_at_boss", {})
	check_near(float(fists.get("damage", -1.0)), damage, "§8b.24 at the boss's door the fists' damage from %d «Карепин»" % karepin, 0.01)
	check_near(float(fists.get("tempo", -1.0)), tempo, "§8b.24 the fists' tempo from %d «Рефлекс Палова»" % reflex, 0.01)
	check_near(float(fists.get("product", -1.0)), damage * tempo, "§8b.24 and their product", 0.01)
	await finish()
	_drop_test_meta()
	return true


## The hero `far` m off `boss` in the room: the way from her to him, else the first of eight ways that keeps him in
## the room and off its pits.
func _off_from(boss: Node3D, far: float) -> void:
	var from := flat(boss.global_position)
	var ways: Array[Vector3] = [flat(player.global_position - boss.global_position).normalized()]
	for i in 8:
		ways.append(Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 8.0))
	for way in ways:
		if way.length() < 0.5:
			continue
		var at := from + way * far
		var local := arena.to_local(at)
		if arena.get_bounds().grow(-1.0).has_point(Vector2(local.x, local.z)) and not arena.over_pit(at, 0.6) and not player.body_blocked_at(at):
			place_player(at)
			return


## 7a.3 (33613db): with two «Тяга Кораблева» the hero runs 7 x 1.21 (task 51: «Тяга» x1.1; x1.15 before), the boss walks
## as fast as without. Her walk: §8яц.6 (task 59) took the cook's walk after her window away (her «Выпад» in its
## place) - the concierge walks, keeping 6-8 m off the hero: she is brought to it by the early switches (75 %, 35 %),
## the hero put 12 m off her whenever she is nearer than 9 m.
func test_the_boss_walks_off_the_hero_s_base_speed() -> bool:
	var speeds: Array[float] = []
	for thrust in [0, 2]:
		_use_test_meta()
		await start_main(9302, {
			&"run/structure": 1.0, &"run/start_at_boss": 1.0, &"run/rewards": 1.0, &"drum/preset": 7.0,
			&"player/max_hp": 100000.0, &"creep/damage": 0.0, &"env/count_max": 0.0, &"boss/switch_sec_1": 1000.0,
		})
		no_hit_stop()
		if thrust > 0:
			global_script(&"Upgrades").call(&"apply", {&"thrust": thrust})
			check_near(Tuning.f(&"player/speed", 7.0), 7.0 * (1.0 + 0.25 / 1.5), "control: «Тяга» ур. 2 (task 67) - the hero 8.17 m/s", 0.01)
		var boss: Enemy = null
		var until := clock.now + 6.0
		while boss == null and clock.now < until:
			await physics_frames(1)
			for enemy in waves.get_enemies():
				if is_instance_valid(enemy) and enemy.has_signal(&"persona_changed") and (enemy as Enemy).is_active():
					boss = enemy
		check(boss != null, "control: she is in her room")
		if boss == null:
			await finish()
			_drop_test_meta()
			return true
		for share in [0.74, 0.34]:
			boss.hurtbox.take_hit(HitInfo.make(boss.health.hp - boss.health.max_hp * share, HitInfo.KIND_MELEE, player))
			until = clock.now + 4.0
			await physics_frames(2)
			while clock.now < until and bool(boss.call(&"is_glitching")):
				await physics_frames(1)
		check_eq(boss.get(&"persona"), &"concierge", "control: the concierge by the two early switches")
		var top := 0.0
		var walked := 0
		until = clock.now + 12.0
		while clock.now < until and walked < 20 and is_instance_valid(boss) and boss.get(&"persona") == &"concierge":
			await physics_frames(1)
			if flat_distance(player.global_position, boss.global_position) < 9.0:
				_off_from(boss, 12.0)
			var pace := Vector2(boss.velocity.x, boss.velocity.z).length()
			if pace > 0.1 and not bool(boss.call(&"is_glitching")):
				walked += 1
				top = maxf(top, pace)
		speeds.append(top)
		global_script(&"Upgrades").call(&"clear")
		await finish()
		_drop_test_meta()
	check(speeds[0] > 1.0, "control: she walked after the hero: %.2f m/s" % speeds[0])
	check_near(speeds[1], speeds[0], "§7a.3 two «Тяга Кораблева» leave her pace as it was (%.2f vs %.2f m/s)" % [speeds[1], speeds[0]], 0.05)
	return true
