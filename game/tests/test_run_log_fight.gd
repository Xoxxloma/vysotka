## The run log's fight (rules §9): kills and damage by source, who hit the hero, psychosis, the drum's
## presses, shots and fires, the waves and the choices (the header and the file in test_run_log).
extends "res://tests/run_log_case.gd"

const LoopDrum := preload("res://tests/stubs/loop_drum.gd")
## The shots that fly as a rivet does and whose they are: role, the shot, its blow's word.
const SHOTS: Array[Array] = [
	[&"shooter", preload("res://enemies/rivet.gd"), "rivet"],
	[&"chief", preload("res://enemies/chief_folder.gd"), "folder"],
	[&"typist", preload("res://enemies/typist_letter.gd"), "letter"],
	[&"kadr", preload("res://enemies/kadr_sheet.gd"), "sheet"],
]

## Presses an input action as the player does. Pressed right after a physics
## tick, it is seen on the next one; pressed from wherever the runner resumed the
## test, it may fall between ticks and never be seen as "just pressed".
func _press(action: StringName) -> void:
	await physics_frames(1)
	Input.action_press(action)
	await physics_frames(2)
	Input.action_release(action)
	await physics_frames(1)


func test_kills_and_damage_by_source() -> bool:
	_stage()
	_begin()
	_director.enter(1, 2, &"fight")
	_hit_by_every_source()
	_log.advance(12.5)
	_director.enter(1, 3, &"fight")
	var rooms: Array = _read().get("rooms", [])
	check_eq(rooms.size(), 2, "the finished room and the one that began")
	var room: Dictionary = rooms[0]
	check_near(_number(room.get("level")), 1.0, "level 1")
	check_near(_number(room.get("room")), 2.0, "room 2")
	check_eq(room.get("kind"), "fight", "a fight")
	check_eq(room.get("finished"), true, "finished")
	check_near(_number(room.get("duration_sec")), 12.5, "it took 12.5 s")
	var kills: Dictionary = room.get("kills", {})
	check_near(_number(kills.get("punch")), 2.0, "kills by punch: the finisher and the one in the shaft")
	check_near(_number(kills.get("throw")), 2.0, "kills by throw")
	check_near(_number(kills.get("drum")), 3.0, "kills by the drum")
	var shaft: Dictionary = room.get("shaft_kills", {})
	check_near(_number(shaft.get("punch")), 1.0, "of them in the shaft, by punch")
	check_near(_number(shaft.get("throw")), 1.0, "by throw")
	check_near(_number(shaft.get("drum")), 2.0, "by the drum")
	var dealt: Dictionary = room.get("damage_dealt", {})
	check_near(_number(dealt.get("punch")), 35.0, "damage by punch: 10 + 10 + 15, the fall is not damage")
	check_near(_number(dealt.get("throw")), 50.0, "damage by throw: 25 + 25")
	check_near(_number(dealt.get("drum")), 32.9, "damage by the drum: 20.9 and four ticks of 3")
	check_near(_number(room.get("dash_strikes")), 2.0, "strikes out of a dash, apart from the punches")
	check_near(_number(room.get("dash_strike_hits")), 3.0, "and the enemies they hit")
	check_near(_number(room.get("damage_taken")), 33.0, "damage taken: 8 + 25")
	for key in ["kills_by_method", "actions", "switches", "punch_only_longest_sec", "hits_together", "healers", "brutes", "shooters", "flow"]:
		check(room.has(key), "the room has the playtest number `%s` (D-039)" % key)
	var by_method: Dictionary = room.get("kills_by_method", {})
	# A fall down the shaft is its own method, whoever pushed: the punch, the throw, the drum's two.
	check_eq([by_method.get("punch"), by_method.get("shaft"), by_method.get("throw"), by_method.get("drum")], [1.0, 4.0, 1.0, 1.0], "kills by method (JSON numbers)")
	check_near(_number(room.get("hits_taken")), 2.0, "in two hits")
	var next: Dictionary = rooms[1]
	check_eq(next.get("finished"), false, "the new room is not finished")
	check_near(_number(next.get("room")), 3.0, "room 3")
	check_near(_number((next.get("kills", {}) as Dictionary).get("punch")), 0.0, "and starts from zero")
	check_near(_number(next.get("dash_strikes")), 0.0, "its strikes out of a dash too")
	_finish()
	return true


## The fight of test_kills_and_damage_by_source: an enemy hit and killed by every source, the hero hit twice.
func _hit_by_every_source() -> void:
	var enemy := Actor.new()
	add_node(enemy)
	# Fists: two punches, the finisher kills.
	Events.enemy_hit.emit(enemy, _hit(10.0, HitInfo.KIND_MELEE))
	Events.enemy_hit.emit(enemy, _hit(10.0, HitInfo.KIND_MELEE))
	Events.enemy_hit.emit(enemy, _hit(15.0, HitInfo.KIND_MELEE, &"finisher"))
	Events.enemy_died.emit(enemy, _hit(15.0, HitInfo.KIND_MELEE, &"finisher"))
	# A punch that sent an enemy down the shaft.
	Events.enemy_hit.emit(enemy, _hit(999.0, HitInfo.KIND_MELEE, &"shaft"))
	Events.enemy_died.emit(enemy, _hit(999.0, HitInfo.KIND_MELEE, &"shaft"))
	# Bodies the hero sent flying («Чапаев»): 25 and 25; one falls.
	# Two strikes out of a dash (D-038): one hit three, one missed.
	Events.player_dash_struck.emit(3)
	Events.player_dash_struck.emit(0)
	Events.enemy_hit.emit(enemy, _hit(25.0, HitInfo.KIND_THROW))
	Events.enemy_hit.emit(enemy, _hit(25.0, HitInfo.KIND_THROW))
	Events.enemy_died.emit(enemy, _hit(25.0, HitInfo.KIND_THROW))
	Events.enemy_died.emit(enemy, _hit(999.0, HitInfo.KIND_THROW, &"shaft"))
	# The drum: a wave, four ticks of fire, a kill, a fall.
	Events.enemy_hit.emit(enemy, _hit(20.9, HitInfo.KIND_DRUM, &"wave"))
	for i in 4:
		Events.enemy_hit.emit(enemy, _hit(3.0, HitInfo.KIND_DRUM, &"arson"))
	Events.enemy_died.emit(enemy, _hit(3.0, HitInfo.KIND_DRUM, &"arson"))
	Events.enemy_died.emit(enemy, _hit(999.0, HitInfo.KIND_DRUM, &"shaft"))
	Events.enemy_died.emit(enemy, _hit(999.0, HitInfo.KIND_DRUM, &"shaft"))
	# What the player took.
	Events.player_hit.emit(HitInfo.make(8.0, HitInfo.KIND_CONTACT))
	Events.player_hit.emit(HitInfo.make(25.0, HitInfo.KIND_AREA))


## Every shot is its own shooter's in the record and on the end screens, he being alive or gone by its hit.
func test_a_shot_is_its_own_shooter_s() -> bool:
	_stage()
	_begin()
	_director.enter(3, 4, &"fight")
	for row in SHOTS:
		var who: StringName = row[0]
		var shooter := _enemy(who)
		var named := shooter.display_name
		for gone: bool in [false, true]:
			var shot: Rivet = (row[1] as GDScript).new()
			shot.setup(shooter, _player.global_position + Vector3(2.0, 1.0, 0.0), Vector3.LEFT, 20.0, 1.0, [] as Array[RID], null)
			add_node(shot)
			if gone:
				_sources.erase(shooter)
				shooter.free()
			await seconds(0.3)
			var said := "%s's shot, %s" % [who, "he is gone" if gone else "he stands"]
			check(not is_instance_valid(shot), "control: it struck: " + said)
			var last: Dictionary = _log.end_stats()["last_blow"]
			check_eq(last, {"who": String(who), "name": named, "how": row[2]}, "§8яж.6 «Добил»: " + said)
			check(RunStatsView.blow_text(last).contains(RunStatsView.how_name(row[2] as String)) and not RunStatsView.how_name(row[2] as String).is_empty(), "its word on the screen: %s" % RunStatsView.blow_text(last))
	var recent: Dictionary[String, int] = {}
	for one: Dictionary in _log.end_stats()["recent"]:
		recent[one["who"]] = one["hits"]
	check_eq(recent, {"shooter": 2, "chief": 2, "typist": 2, "kadr": 2} as Dictionary[String, int], "§8яж.6 the last 10 s: two hits of each")
	var hits: Dictionary = _log.snapshot()["rooms"][0]["hits_taken_by"]
	check_eq(hits["shooter_rivet"], 2, "§12.3 the shooter's rivets his alone")
	return true


func test_who_hit_the_hero() -> bool:
	_stage()
	_begin()
	_director.enter(1, 2, &"fight")
	var creep := _enemy(&"creep")
	var brute := _enemy(&"brute")
	var shooter := _enemy(&"shooter")
	Events.player_hit.emit(HitInfo.make(8.0, HitInfo.KIND_CONTACT, creep))
	Events.player_hit.emit(HitInfo.make(8.0, HitInfo.KIND_CONTACT, creep))
	Events.player_hit.emit(HitInfo.make(25.0, HitInfo.KIND_AREA, brute))
	Events.player_hit.emit(HitInfo.make(20.0, HitInfo.KIND_AREA, brute, Vector3.FORWARD, 14.0, Brute.PISTON_TAG))
	Events.player_hit.emit(HitInfo.make(20.0, HitInfo.KIND_AREA, brute, Vector3.FORWARD, 10.0, HitInfo.TAG_CHARGE))
	# The room's hazards and the fall, whoever set them off.
	Events.player_hit.emit(HitInfo.make(10.0, HitInfo.KIND_AREA, null, Vector3.ZERO, 0.0, EnvTarget.TAGS[RoomLayout.HAZARD_PIPE]))
	Events.player_hit.emit(HitInfo.make(40.0, HitInfo.KIND_AREA, creep, Vector3.ZERO, 10.0, EnvTarget.TAGS[RoomLayout.HAZARD_BARREL]))
	Events.player_hit.emit(HitInfo.make(10.0, HitInfo.KIND_AREA, null, Vector3.ZERO, 0.0, EnvTarget.TAGS[RoomLayout.HAZARD_PANEL]))
	Events.player_hit.emit(HitInfo.make(25.0, HitInfo.KIND_AREA, null, Vector3.ZERO, 0.0, Player.FALL_TAG))
	# A rivet: whether or not its shooter is still alive (D-039).
	Events.player_hit.emit(HitInfo.make(5.0, HitInfo.KIND_CONTACT, shooter, Vector3.ZERO, 0.0, Rivet.TAG))
	Events.player_hit.emit(HitInfo.make(5.0, HitInfo.KIND_CONTACT, null, Vector3.ZERO, 0.0, Rivet.TAG))
	# Nobody to blame; an attack the log has no name for.
	Events.player_hit.emit(HitInfo.make(5.0, HitInfo.KIND_AREA))
	Events.player_hit.emit(HitInfo.make(4.0, HitInfo.KIND_MELEE, creep, Vector3.ZERO, 0.0, &"spin"))
	_director.enter(1, 3, &"fight")
	var rooms: Array = _read().get("rooms", [])
	check_eq(rooms.size(), 2, "the finished room and the new one")
	var room: Dictionary = rooms[0]
	check_eq([room.get("template"), room.get("layout")], ["open", "open"], "task 3: the room's template and layout")
	var damage: Dictionary = room.get("damage_taken_by", {})
	var hits: Dictionary = room.get("hits_taken_by", {})
	var expected := {
		"creep_lunge": [16.0, 2.0], "brute_circle": [25.0, 1.0], "brute_piston": [20.0, 1.0], "brute_charge": [20.0, 1.0],
		"shooter_rivet": [10.0, 2.0], "shooter_bottle": [0.0, 0.0], "shooter_fire": [0.0, 0.0],
		"pipe_jet": [10.0, 1.0], "barrel_blast": [40.0, 1.0], "panel_shock": [10.0, 1.0], "press_blow": [0.0, 0.0], "fall": [25.0, 1.0],
		"shock_lunge": [0.0, 0.0], "fused_arm": [0.0, 0.0], "house_core_beam": [0.0, 0.0], "brigade_chain": [0.0, 0.0], "brigade_billet": [0.0, 0.0], "brigade_fire": [0.0, 0.0],
		"other": [5.0, 1.0], "creep_spin": [4.0, 1.0],
	}
	for attack: String in expected:
		check_near(_number(damage.get(attack)), expected[attack][0], "damage by %s" % attack)
		check_near(_number(hits.get(attack)), expected[attack][1], "hits by %s" % attack)
	check_eq(damage.size(), expected.size(), "nothing else: %s" % damage)
	var total := 0.0
	for attack: String in damage:
		total += _number(damage[attack])
	check_near(total, _number(room.get("damage_taken")), "the parts add up to damage_taken")
	var next: Dictionary = rooms[1]
	var next_damage: Dictionary = next.get("damage_taken_by", {})
	for attack in RunLog.ATTACKS:
		check_near(_number(next_damage.get(attack)), 0.0, "a new room starts from zero: %s" % attack)
		check_near(_number((next.get("hits_taken_by", {}) as Dictionary).get(attack)), 0.0, "and its hits")
	_finish()
	return true


func test_psychosis_average_and_peak() -> bool:
	_stage()
	_begin()
	_director.enter(1, 1, &"fight")
	_controller.combat_active = true
	# The start's psychosis for 4 s, then 12 more for 6 s: the average over time and the peak.
	var first := _controller.psychosis_total()
	_log.advance(4.0)
	_controller.add_psychosis(12.0)
	var then := _controller.psychosis_total()
	check(then > first + 1.0, "control: psychosis raised (%.1f -> %.1f)" % [first, then])
	_log.advance(6.0)
	_controller.relieve_rest()
	var after_rest := _controller.psychosis_total()
	_director.enter(1, 2, &"fight")
	var room: Dictionary = (_read().get("rooms", []) as Array)[0]
	check_near(_number(room.get("psychosis_avg")), (first * 4.0 + then * 6.0) / 10.0, "the average over time")
	check_near(_number(room.get("psychosis_peak")), then, "the peak")
	_log.advance(3.0)
	_director.enter(1, 3, &"fight")
	room = (_read().get("rooms", []) as Array)[1]
	check_near(_number(room.get("psychosis_avg")), after_rest, "the next room starts its own average")
	check_near(_number(room.get("psychosis_peak")), after_rest, "and its own peak")
	_finish()
	return true


func test_fire_delays_count_only_time_with_enemies() -> bool:
	_stage()
	_begin()
	_director.enter(1, 1, &"fight")
	# Ready, but nobody to shoot at: the wait does not count.
	_log.advance(5.0)
	_controller.combat_active = true
	_log.advance(2.5)
	_controller.fire()
	# The cooldown: not ready. The log's tick comes first, as the drum was not ready during it.
	_log.advance(10.0)
	_controller.advance(10.0)
	_log.advance(1.0)
	# The enemies are gone for a while.
	_controller.combat_active = false
	_log.advance(7.0)
	_controller.combat_active = true
	_log.advance(0.75)
	_controller.fire()
	_director.enter(1, 2, &"fight")
	var delays: Array = ((_read().get("rooms", []) as Array)[0] as Dictionary).get("fire_delays_sec", [])
	check_eq(delays.size(), 2, "one delay per shot")
	if delays.size() == 2:
		check_near(_number(delays[0]), 2.5, "2.5 s with the drum ready and enemies around")
		check_near(_number(delays[1]), 1.75, "1 s + 0.75 s: the time without enemies is left out")
	_finish()
	return true


func test_q_and_r_presses_with_and_without_enemies() -> bool:
	_stage()
	_begin()
	_director.enter(1, 1, &"fight")
	# No enemies: Q and R do nothing, the presses are still counted.
	await _press(&"drum_click")
	await _press(&"drum_spin")
	await _press(&"drum_spin")
	_controller.combat_active = true
	await _press(&"drum_click")
	# During the cooldown: refused, counted as presses in a fight.
	await _press(&"drum_click")
	await _press(&"drum_spin")
	await _press(&"drum_fire")
	_director.enter(1, 2, &"fight")
	var room: Dictionary = (_read().get("rooms", []) as Array)[0]
	var q: Dictionary = room.get("q_presses", {})
	var r: Dictionary = room.get("r_presses", {})
	check_near(_number(q.get("without_enemies")), 1.0, "Q without enemies")
	check_near(_number(q.get("with_enemies")), 2.0, "Q with enemies, obeyed or not")
	check_near(_number(r.get("without_enemies")), 2.0, "R without enemies")
	check_near(_number(r.get("with_enemies")), 1.0, "R with enemies")
	var presses: Dictionary = room.get("presses", {})
	check_near(_number(presses.get("drum_click")), 3.0, "every Q is a press")
	check_near(_number(presses.get("drum_spin")), 3.0, "every R")
	check_near(_number(presses.get("drum_fire")), 1.0, "and the F on cooldown")
	_finish()
	return true


## §8яу.33: a shot's overclock, its key and its reach (the farthest struck, from where he stood); the
## room's psychosis over the floor through it, its overclocked shots and those in a breakdown.
func test_the_overclock_s_fields() -> bool:
	_stage()
	_begin()
	_director.enter(1, 1, &"fight")
	_controller.combat_active = true
	_controller.install(1, &"uppercut")
	_controller.drum.overclock(&"uppercut")
	Events.drum_changed.emit()
	_controller.drum.hammer = 1
	_player.global_position = Vector3.ZERO
	_controller.fire()
	var near := Actor.new()
	var far := Actor.new()
	add_node(near)
	add_node(far)
	near.global_position = Vector3(2.0, 0.0, 0.0)
	far.global_position = Vector3(0.0, 0.0, -3.5)
	Events.enemy_hit.emit(near, _hit(10.0, HitInfo.KIND_DRUM, &"uppercut"))
	Events.enemy_hit.emit(far, _hit(10.0, HitInfo.KIND_DRUM, &"uppercut"))
	_log.advance(4.0)
	_director.enter(1, 2, &"fight")
	var room: Dictionary = (_read().get("rooms", []) as Array)[0]
	var shot: Dictionary = (room.get("shots", []) as Array)[0] if not (room.get("shots", []) as Array).is_empty() else {}
	check_eq([shot.get("overclocked"), shot.get("via")], [true, "f"], "§8яу.33 the shot overclocked, by F: %s" % [shot])
	check_near(_number(shot.get("reach")), 3.5, "§8яу.33 the farthest struck 3.5 m off")
	check_near(_number(room.get("overclocked_shots")), 1.0, "§8яу.33 one overclocked shot in the room")
	check_near(_number(room.get("breakdown_shots")), 0.0, "none in a breakdown")
	check_near(_number(room.get("psychosis_over_floor_avg")), _controller.psychosis_total(), "§8яу.33 over the floor (none out of the loop): psychosis", 0.05)
	_finish()
	return true


func test_keys_the_drum_does_not_read_are_counted() -> bool:
	_stage()
	_begin()
	_director.enter(1, 1, &"fight")
	# The room is cleared: the director stops the drum keys. They do nothing,
	# make no sound, and the log still counts Q and R.
	var denied: Array[int] = [0]
	var on_denied := func() -> void: denied[0] += 1
	Events.drum_denied.connect(on_denied)
	_controller.combat_active = false
	_controller.input_enabled = false
	await _press(&"drum_spin")
	await _press(&"drum_click")
	await _press(&"drum_click")
	await _press(&"drum_fire")
	# The fight again: a real spin with the keys read.
	_controller.input_enabled = true
	_controller.combat_active = true
	await _press(&"drum_spin")
	Events.drum_denied.disconnect(on_denied)
	_director.enter(1, 2, &"fight")
	var room: Dictionary = (_read().get("rooms", []) as Array)[0]
	var q: Dictionary = room.get("q_presses", {})
	var r: Dictionary = room.get("r_presses", {})
	check_near(_number(q.get("without_enemies")), 2.0, "Q twice in the cleared room")
	check_near(_number(r.get("without_enemies")), 1.0, "R once in the cleared room")
	check_near(_number(r.get("with_enemies")), 1.0, "R once in the fight")
	check_eq((room.get("shots", []) as Array).size(), 0, "F in the cleared room is no shot")
	check_eq((room.get("fire_delays_sec", []) as Array).size(), 0, "and no delay")
	check_eq(denied[0], 0, "the keys that are not read make no sound")
	_finish()
	return true


func test_every_press_is_counted() -> bool:
	_stage()
	_begin()
	_director.enter(1, 1, &"fight")
	# F without enemies does nothing; with them it fires; again, on cooldown, nothing.
	await _press(&"drum_fire")
	_controller.combat_active = true
	await _press(&"drum_fire")
	await _press(&"drum_fire")
	await _press(&"punch")
	await physics_frames(40)
	await _press(&"punch")
	await physics_frames(40)
	await _press(&"grab")
	await physics_frames(40)
	await _press(&"dash")
	_director.enter(1, 2, &"fight")
	var room: Dictionary = (_read().get("rooms", []) as Array)[0]
	var presses: Dictionary = room.get("presses", {})
	check_near(_number(presses.get("drum_fire")), 3.0, "every F: without enemies, the shot, on cooldown")
	check_near(_number(presses.get("punch")), 2.0, "two punches")
	check_near(_number(presses.get("grab")), 1.0, "one press of the strike's button (the grab's action, §8д.21)")
	check_near(_number(presses.get("dash")), 1.0, "one dash")
	check_near(_number(presses.get("drum_click")) + _number(presses.get("drum_spin")), 0.0, "no Q, no R")
	check_eq((room.get("shots", []) as Array).size(), 1, "of the three F one was a shot")
	_finish()
	return true


func test_presses_count_without_a_drum_too() -> bool:
	_stage()
	Tuning.set_value(&"drum/enabled", 0.0)
	_begin()
	_director.enter(1, 1, &"fight")
	await _press(&"drum_fire")
	await _press(&"drum_spin")
	_director.enter(1, 2, &"fight")
	var presses: Dictionary = ((_read().get("rooms", []) as Array)[0] as Dictionary).get("presses", {})
	check_near(_number(presses.get("drum_fire")), 1.0, "F of the session without a drum")
	check_near(_number(presses.get("drum_spin")), 1.0, "and R")
	_finish()
	return true


func test_shots_record_what_each_did() -> bool:
	_stage()
	_begin()
	# The loop's drum (§8в.7: empty chambers passed by): the wave, the chain, a passive one.
	var passive: StringName = ModuleDb.passive_ids()[0]
	LoopDrum.lay(_controller, [&"wave", &"chain", passive] as Array[StringName])
	_director.enter(1, 1, &"fight")
	_controller.combat_active = true
	_log.advance(2.0)
	_wall = 1003.5
	# 1. Chamber 1, the wave: two enemies hit, one killed, the other knocked down the shaft.
	_controller.fire()
	var first := Actor.new()
	var second := Actor.new()
	add_node(first)
	add_node(second)
	Events.enemy_hit.emit(first, _hit(31.35, HitInfo.KIND_DRUM, &"wave"))
	Events.enemy_hit.emit(second, _hit(31.35, HitInfo.KIND_DRUM, &"wave"))
	Events.enemy_died.emit(first, _hit(31.35, HitInfo.KIND_DRUM, &"wave"))
	Events.enemy_died.emit(second, _hit(999.0, HitInfo.KIND_DRUM, &"shaft"))
	_controller.advance(10.1)
	# 2. Chamber 2, the chain, with nobody in reach (the hammer put there: the wheel holds it, §8яу.50).
	_controller.drum.hammer = 1
	_controller.fire()
	_controller.advance(10.1)
	# 3. A passive one: a misfire (§8в.8) - in a drum with no firing chamber (§8яу.51).
	_controller.drum.setup_chambers([passive, LoopDrum.EMPTY, LoopDrum.EMPTY, LoopDrum.EMPTY, LoopDrum.EMPTY, LoopDrum.EMPTY] as Array[StringName])
	_controller.fire()
	_director.enter(1, 2, &"fight")
	var shots: Array = ((_read().get("rooms", []) as Array)[0] as Dictionary).get("shots", [])
	check_eq(shots.size(), 3, "three shots")
	if shots.size() != 3:
		_finish()
		return true
	var wave: Dictionary = shots[0]
	check_near(_number(wave.get("t")), 2.0, "the wave at 2 s of game time")
	check_near(_number(wave.get("wall_time")), 3.5, "and 3.5 s of wall time")
	check_near(_number(wave.get("chamber")), 1.0, "from chamber 1")
	check_eq(wave.get("module"), "wave", "the wave")
	check_eq(wave.get("outcome"), "module", "went off")
	check_eq(wave.get("misfire_reason"), "", "no misfire")
	check_near(_number(wave.get("targets")), 2.0, "it touched two enemies")
	check_near(_number(wave.get("damage")), 62.7, "for 62.7")
	check_near(_number(wave.get("kills")), 2.0, "and killed both, the fall down the shaft included")
	check_eq(wave.get("wasted"), false, "not wasted")
	check_eq([wave.get("overclocked"), wave.get("via")], [false, "f"], "§8яу.33 plain, by F")
	var chain: Dictionary = shots[1]
	check_eq(chain.get("module"), "chain", "the chain")
	check_near(_number(chain.get("targets")), 0.0, "touched nobody")
	check_eq(chain.get("wasted"), true, "a module without a target is wasted")
	var idle: Dictionary = shots[2]
	check_eq(idle.get("outcome"), "misfire", "§8в.8 the passive chamber misfired")
	check_eq(idle.get("misfire_reason"), "passive", "because it is a passive one")
	check_eq(idle.get("wasted"), false, "a misfire is not a wasted module")
	_finish()
	return true


func test_arson_and_rage_count_over_their_time() -> bool:
	_stage()
	_begin()
	_director.enter(1, 1, &"fight")
	_controller.combat_active = true
	LoopDrum.lay(_controller, [&"arson", &"rage"] as Array[StringName])
	var burnt := Actor.new()
	var singed := Actor.new()
	var punched := Actor.new()
	var hit_once := Actor.new()
	var fallen := Actor.new()
	for node: Node3D in [burnt, singed, punched, hit_once, fallen]:
		add_node(node)
	# The arson: its ticks over three seconds are the shot's.
	_controller.drum.hammer = 0
	_controller.fire()
	for i in 4:
		_log.advance(0.25)
		Events.enemy_hit.emit(burnt, _hit(3.0, HitInfo.KIND_DRUM, &"arson"))
	Events.enemy_hit.emit(singed, _hit(3.0, HitInfo.KIND_DRUM, &"arson"))
	Events.enemy_died.emit(burnt, _hit(3.0, HitInfo.KIND_DRUM, &"arson"))
	_controller.advance(10.1)
	# The rage: the fists under it are the shot's.
	_controller.drum.hammer = 1
	_controller.fire()
	_effects.raging = true
	Events.enemy_hit.emit(punched, _hit(20.0, HitInfo.KIND_MELEE))
	Events.enemy_hit.emit(punched, _hit(30.0, HitInfo.KIND_MELEE, &"finisher"))
	Events.enemy_died.emit(punched, _hit(30.0, HitInfo.KIND_MELEE, &"finisher"))
	Events.enemy_hit.emit(hit_once, _hit(20.0, HitInfo.KIND_MELEE))
	Events.enemy_died.emit(fallen, _hit(999.0, HitInfo.KIND_MELEE, &"shaft"))
	_effects.raging = false
	# The rage is over: a punch kill is no longer its.
	Events.enemy_died.emit(hit_once, _hit(10.0, HitInfo.KIND_MELEE))
	_controller.advance(10.1)
	# A rage under which the fists hit nobody is wasted.
	_controller.drum.hammer = 1
	_controller.fire()
	_effects.raging = true
	_log.advance(5.0)
	_effects.raging = false
	_director.enter(1, 2, &"fight")
	var room: Dictionary = (_read().get("rooms", []) as Array)[0]
	var shots: Array = room.get("shots", [])
	check_eq(shots.size(), 3, "three shots")
	if shots.size() == 3:
		var arson: Dictionary = shots[0]
		check_eq(arson.get("module"), "arson", "the arson")
		check_near(_number(arson.get("targets")), 2.0, "touched two enemies over its time")
		check_near(_number(arson.get("damage")), 15.0, "five ticks of 3")
		check_near(_number(arson.get("kills")), 1.0, "and killed one")
		var rage: Dictionary = shots[1]
		check_eq(rage.get("module"), "rage", "the rage")
		check_near(_number(rage.get("targets")), 2.0, "the fists under it touched two")
		check_near(_number(rage.get("damage")), 70.0, "for 20 + 30 + 20")
		check_near(_number(rage.get("kills")), 2.0, "two punch kills under it, the shaft included")
		check_eq(rage.get("wasted"), false, "not wasted")
		check_eq((shots[2] as Dictionary).get("wasted"), true, "a rage with no hit under it is wasted")
	check_near(_number(room.get("kills_under_rage")), 2.0, "two kills under the rage in the room")
	check_near(_number((room.get("kills", {}) as Dictionary).get("punch")), 3.0, "of three punch kills")
	_finish()
	return true


## §8яу.33 with §8яу.56: «Панцирь» is wasted as it is cast only when his charges are as many as the
## shot gives - its level's (module/casing/hits_l2) and an overclocked chamber's ×overclock/duration, not the old
## drum's two. The game's drum and its effects (Stage.add_drum) under the log.
func test_a_casing_is_wasted_only_when_full_by_its_level() -> bool:
	_stage()
	_director.begin(777)
	var holder := add_node(Node.new())
	var rig := Stage.add_drum(holder, _player, func() -> RunState: return _director.run)
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	rig.drum.setup(rng)
	rig.drum.combat_active = true
	_log.setup(_director, rig.drum, _player, _waves, rig.effects)
	_director.enter(1, 1, &"fight")
	LoopDrum.lay(rig.drum, [&"casing"] as Array[StringName])
	while rig.drum.drum.level_of(&"casing") < 2:
		check(rig.drum.drum.raise_level(&"casing", 3), "control: «Панцирь» a level up")
	Events.drum_changed.emit()
	var full := roundi(Tuning.f(&"module/casing/hits", ModuleDb.PRESET_TUNING[&"module/casing/hits"]))
	check(full > 2, "control: level 2 gives more than the old two charges: %d" % full)
	# Its shots as the log sees them before the module acts (the charges stay as set).
	_casing_shot(full - 1, false)
	_casing_shot(full, false)
	_casing_shot(full, true)
	var shots: Array = _log.room_record(false).get("shots", [])
	check_eq(shots.size(), 3, "control: three shots")
	if shots.size() == 3:
		check_eq((shots[0] as Dictionary).get("wasted"), false, "§8яу.33 %d charges of level 2's %d: the shot tops them up" % [full - 1, full])
		check_eq((shots[1] as Dictionary).get("wasted"), true, "%d of %d: full, wasted" % [full, full])
		check_eq((shots[2] as Dictionary).get("wasted"), false, "§8яу.3 overclocked it gives more than %d: not wasted" % full)
	_finish()
	return true


## «Панцирь» fired from chamber 1 (`overclocked` or not) with `charges` on him, as the log sees the shot.
func _casing_shot(charges: int, overclocked: bool) -> void:
	_player.set_casing(charges)
	Events.drum_fired.emit(Contracts.shot({"outcome": Drum.OUT_MODULE, "module": &"casing", "chamber": 0, "overclocked": overclocked}))


func test_ready_time_with_no_shot_is_unused() -> bool:
	_stage()
	_begin()
	_director.enter(1, 1, &"fight")
	_controller.combat_active = true
	# 2.5 s ready with enemies, then F: a delay, nothing unused.
	_log.advance(2.5)
	_controller.fire()
	_log.advance(10.0)
	_controller.advance(10.0)
	# 1 s ready, then R (nothing in the loop, §8в.6): no shot came of it.
	_log.advance(1.0)
	_controller.advance(3.0)
	# Enemies gone for 4 s: that time is nobody's.
	_controller.combat_active = false
	_log.advance(4.0)
	_controller.combat_active = true
	# 0.5 s ready until the room ends.
	_log.advance(0.5)
	_director.enter(1, 2, &"fight")
	var room: Dictionary = (_read().get("rooms", []) as Array)[0]
	var delays: Array = room.get("fire_delays_sec", [])
	check_eq(delays.size(), 1, "one shot")
	if delays.size() == 1:
		check_near(_number(delays[0]), 2.5, "after 2.5 s")
	check_near(_number(room.get("drum_ready_unused_sec")), 1.5, "1 s before the spin and the 0.5 s tail are unused")
	_finish()
	return true


func test_waves_and_why_they_came() -> bool:
	_stage()
	_begin()
	_director.enter(1, 1, &"fight")
	_wall = 1001.0
	_waves.last_start_reason = &"start"
	Events.wave_started.emit(0, 3)
	_log.advance(12.0)
	_wall = 1014.0
	_waves.last_start_reason = &"cleared"
	Events.wave_started.emit(1, 3)
	_log.advance(45.0)
	_waves.last_start_reason = &"timeout"
	Events.wave_started.emit(2, 3)
	_director.enter(1, 2, &"fight")
	var waves: Array = ((_read().get("rooms", []) as Array)[0] as Dictionary).get("waves", [])
	check_eq(waves.size(), 3, "three waves")
	if waves.size() == 3:
		check_near(_number((waves[0] as Dictionary).get("index")), 1.0, "numbered from 1")
		check_eq((waves[0] as Dictionary).get("reason"), "start", "the first came with the room")
		check_near(_number((waves[1] as Dictionary).get("t")), 12.0, "the second at 12 s")
		check_near(_number((waves[1] as Dictionary).get("wall_time")), 14.0, "14 s on the wall")
		check_eq((waves[1] as Dictionary).get("reason"), "cleared", "when the first was dead")
		check_eq((waves[2] as Dictionary).get("reason"), "timeout", "the third by the clock")
	_finish()
	return true


func test_a_wave_director_without_a_reason_leaves_it_empty() -> bool:
	_stage()
	_director.begin(777)
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	_controller.setup(rng)
	_log.setup(_director, _controller, _player)
	_director.enter(1, 1, &"fight")
	Events.wave_started.emit(0, 2)
	_director.enter(1, 2, &"fight")
	var waves: Array = ((_read().get("rooms", []) as Array)[0] as Dictionary).get("waves", [])
	check_eq(waves.size(), 1, "the wave is there")
	if waves.size() == 1:
		check_eq((waves[0] as Dictionary).get("reason"), "", "with no reason")
	_finish()
	return true


func test_choice_only_behind_a_chosen_door() -> bool:
	_stage()
	_begin()
	_director.enter(1, 3, &"fight")
	Events.door_taken.emit(&"rest")
	_director.enter(1, 4, &"rest", true)
	Events.door_taken.emit(&"next")
	_director.enter(1, 5, &"fight")
	# Without a drum there is one door: the fourth room is no choice.
	_director.enter(2, 3, &"fight")
	Events.door_taken.emit(&"next")
	_director.enter(2, 4, &"fight", true)
	_director.enter(2, 5, &"fight")
	var rooms: Array = _read().get("rooms", [])
	check_eq(rooms.size(), 6, "six rooms")
	if rooms.size() == 6:
		check_eq((rooms[1] as Dictionary).get("choice"), true, "the rest behind the chosen door")
		check_eq((rooms[2] as Dictionary).get("choice"), false, "the next room is none")
		check_eq((rooms[4] as Dictionary).get("choice"), false, "the fourth room behind the only door is none")
	_finish()
	return true


## §8яд.4: the room's record for the playtest report - the strong strike's blows,
## windups broken off by reason, presses refused in its pause; the misfires by reason, the shots by module.
func test_the_strong_strike_and_the_shots_summed_for_the_report() -> bool:
	_stage()
	_begin()
	# The loop's drum: the wave, then a passive chamber (§8в.8: its misfire).
	LoopDrum.lay(_controller, [&"wave", ModuleDb.passive_ids()[0]] as Array[StringName])
	_director.enter(1, 1, &"fight")
	_controller.combat_active = true
	_log.advance(1.0)
	Events.strike_struck.emit()
	Events.strike_struck.emit()
	Events.strike_broken.emit(Strike.BREAK_HIT)
	Events.strike_broken.emit(Strike.BREAK_HIT)
	Events.strike_broken.emit(Strike.BREAK_STUN)
	Events.strike_refused.emit(Strike.REFUSE_PAUSE)
	# A shot of chamber 1 (the wave), then the passive one's misfire (a drum with no firing chamber, §8яу.51).
	_controller.fire()
	_controller.advance(10.1)
	_controller.drum.setup_chambers([ModuleDb.passive_ids()[0], LoopDrum.EMPTY, LoopDrum.EMPTY, LoopDrum.EMPTY, LoopDrum.EMPTY, LoopDrum.EMPTY] as Array[StringName])
	_controller.fire()
	_controller.advance(10.1)
	var rooms: Array = _log.snapshot().get("rooms", [])
	check(not rooms.is_empty(), "control: the room's record")
	if rooms.is_empty():
		return true
	var room: Dictionary = rooms[-1]
	var strike: Dictionary = room.get("strike", {})
	check_eq(int(strike.get("blows", 0)), 2, "§8яд.4 blows that came out")
	check_eq((strike.get("broken", {}) as Dictionary).get("hit", 0), 2, "broken by a blow")
	check_eq((strike.get("broken", {}) as Dictionary).get("stun", 0), 1, "by a stun")
	check_eq(int(strike.get("refused", 0)), 1, "refused in the pause")
	var by_module: Dictionary = room.get("shots_by_module", {})
	check_eq(int(by_module.get("wave", 0)), 1, "§8яд.4 the shots by module: the wave once")
	var by_reason: Dictionary = room.get("misfires_by_reason", {})
	check(int(by_reason.get("passive", 0)) >= 1, "§8яд.4 the misfires by reason: a passive chamber's: %s" % [by_reason])
	_finish()
	return true
