## Task 54's tail (the lead, 14 Dec 2026; rules §7а.9): the sound of the Trio's death and
## her creeps. In the real game (main.tscn, her room by run/start_at_boss):
## - her last blow has no sound of the rubbish chute she no longer goes down
##   (`trash_chute_fall`; to this task it sounded there - boss.gd's _begin_fall);
## - her body's thud (`trio_body_fall`) sounds once, as her hips touch the floor - with the
##   camera's shake of 0.2, about 2.4 s after her last blow (`boss/fall_glitch` and the share
##   LANDS_AT of `boss/death_sec`), at a boss's level, heavier than a creep's body on a wall;
## - her creeps hurt the hero no more from her last blow on (to this task they bit him
##   through the 3 s of her finale and went when she lay): gone at that blow, none of them a
##   kill in the run's record;
## - the run's record of her fight is as it was: `boss.fight_sec` to the moment she lies,
##   the phases' seconds, the scrap of her fall once and as she lies, her own death the one
##   kill of the finale.
## Read by the code's names: Boss (become, perform, tune, phase, TENANT_META), boss_death.gd's
## LANDS_AT, LAND_SHAKE and LAND_SOUND, AudioDirector.files (SfxPlayer), RunLog.tier_snapshot().
extends "res://tests/qa/qa_base.gd"

const DEATH := preload("res://enemies/boss_death.gd")
const CHUTE := &"trash_chute_fall"
## The lead's task: her body touches the floor «примерно через 2,4 с после последнего удара».
const LANDS_SEC := 2.4
const LANDS_SLACK := 0.1
const RUN := {
	&"run/structure": 1.0, &"run/tiers": 2.0, &"run/rewards": 1.0, &"drum/preset": 7.0,
	&"run/start_tier": 1.0, &"run/start_at_boss": 1.0, &"boss/intro": 0.0,
	&"boss/own_moves": 0.0, &"boss/switch_sec_1": 1000.0,
	&"grab/enabled": 0.0, &"psychosis/bonus_max": 0.0, &"wave/spawn_telegraph": 0.0,
	&"env/count_max": 0.0, &"player/max_hp": 5000.0, &"player/hurt_invuln": 0.0, &"trophy/drop": 1.0,
}

var _fell_at: PackedFloat64Array = []
var _heard: Array[Dictionary] = []
var _shakes: Array[Dictionary] = []


func _start(run_seed: int) -> Boss:
	MetaStore.path = qa_meta_path("end54")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.add_story_return()
	MetaStore.reach_tier(2)
	await start_main(run_seed, RUN)
	no_hit_stop()
	await physics_frames(5)
	_fell_at.clear()
	_heard.clear()
	_shakes.clear()
	Events.boss_fell.connect(_on_fell)
	Events.sfx.connect(_on_sfx)
	Events.camera_shake_requested.connect(_on_shake)
	for enemy in waves.get_enemies():
		if is_instance_valid(enemy) and enemy is Boss:
			return enemy as Boss
	return null


func _done() -> void:
	Events.boss_fell.disconnect(_on_fell)
	Events.sfx.disconnect(_on_sfx)
	Events.camera_shake_requested.disconnect(_on_shake)
	await finish()
	Tuning.remove_modifiers(&"tier_rewards")
	Upgrades.clear()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.path = ""
	if ResourceLoader.exists("res://story/story_director.gd"):
		(load("res://story/story_director.gd") as GDScript).set(&"pending_summary", {})


func _on_fell(_boss: Node3D) -> void:
	_fell_at.append(clock.now)


func _on_sfx(id: StringName, at: Vector3) -> void:
	_heard.append({"id": id, "at": at, "sec": clock.now})


func _on_shake(amount: float) -> void:
	_shakes.append({"amount": amount, "sec": clock.now})


func _sounds(id: StringName) -> Array[Dictionary]:
	return _heard.filter(func(row: Dictionary) -> bool: return row["id"] == id)


func _files() -> SfxPlayer:
	return (main.get_node(^"AudioDirector") as AudioDirector).files


## The game goes on until she is down (Events.boss_fell) and `more` seconds after it.
func _until_she_lies(boss: Boss, more: float) -> void:
	var until := clock.now + boss.tune(&"boss/fall_glitch") + boss.tune(&"boss/death_sec") + 2.0
	while _fell_at.is_empty() and clock.now < until:
		await physics_frames(1)
	await game_seconds(more)


## Her creeps in the room: every enemy she called (Boss.TENANT_META), not yet freed.
func _her_creeps() -> Array[Enemy]:
	var out: Array[Enemy] = []
	for node in tree.get_nodes_in_group(Enemy.GROUP):
		if node is Enemy and not node is Boss and node.has_meta(Boss.TENANT_META) and not node.is_queued_for_deletion():
			out.append(node as Enemy)
	return out


## She whistles as the concierge; true once her creeps are on the floor and awake.
func _whistle(boss: Boss) -> bool:
	boss.become(Boss.CONCIERGE)
	await physics_frames(2)
	boss.perform(Boss.WHISTLE)
	var until := clock.now + boss.tune(&"boss/concierge/whistle_windup") + 6.0
	while clock.now < until:
		await physics_frames(1)
		var creeps := _her_creeps()
		if creeps.size() >= 4 and creeps.all(func(creep: Enemy) -> bool: return creep.is_active()):
			return true
	return false


## The hits on the hero whose source is one of her creeps.
func _bites(from: int = 0) -> int:
	var count := 0
	for i in range(from, player_hits.size()):
		var source: Variant = player_hits[i].source
		if is_instance_valid(source) and source is Node and (source as Node).has_meta(Boss.TENANT_META):
			count += 1
	return count


func test_her_last_blow_has_no_chute_and_her_body_thuds_once_as_it_lands() -> bool:
	var boss := await _start(54101)
	check(boss != null, "control: the Trio in her room")
	if boss == null:
		await _done()
		return true
	place_player(boss.global_position + Vector3(0.0, 0.0, 3.5))
	await physics_frames(3)
	var files := _files()
	check_eq(files.streams_of(DEATH.LAND_SOUND).size(), 3, "task 54 her body's thud has its files: 3 takes of a body on concrete")
	var stood := boss.global_position
	var struck := clock.now
	kill(boss)
	await physics_frames(2)
	check(is_instance_valid(boss) and boss.is_falling(), "control: her last blow, the finale's glitch")
	check(_sounds(CHUTE).is_empty(), "task 54 her last blow: no sound of the chute")
	check(_sounds(DEATH.LAND_SOUND).is_empty(), "task 54 nor her body's thud yet: she stands through the glitch")
	await _until_she_lies(boss, 2.0)
	check_eq(_fell_at.size(), 1, "control: she is down, told once")
	check(_sounds(CHUTE).is_empty() and files.play_count(CHUTE) == 0, "task 54 no sound of the chute through her whole finale: %d" % _sounds(CHUTE).size())
	var thuds := _sounds(DEATH.LAND_SOUND)
	check_eq(thuds.size(), 1, "task 54 her body's thud, once")
	check_eq(files.play_count(DEATH.LAND_SOUND), 1, "and played once by the game's own player")
	if thuds.size() == 1:
		var after: float = thuds[0]["sec"] - struck
		var by_knobs := Tuning.default_of(&"boss/fall_glitch") + DEATH.LANDS_AT * Tuning.default_of(&"boss/death_sec")
		check_near(by_knobs, LANDS_SEC, "control: the glitch and the share of her fall till her hips land - %.2f s" % by_knobs, 0.01)
		check_near(after, LANDS_SEC, "task 54 the thud as her hips touch the floor: %.2f s after her last blow" % after, LANDS_SLACK)
		check(after > _glitch_sec(), "not in the glitch: she falls first")
		var shakes := _shakes.filter(func(row: Dictionary) -> bool: return is_equal_approx(row["amount"], DEATH.LAND_SHAKE))
		check_eq(shakes.size(), 1, "control: the shake of her landing, 0.2, once")
		if shakes.size() == 1:
			check_near(thuds[0]["sec"], shakes[0]["sec"], "task 54 the thud with the camera's shake of her landing", 0.001)
		if not _fell_at.is_empty():
			check(thuds[0]["sec"] < _fell_at[0], "before she lies still (Events.boss_fell %.2f s after the thud)" % (_fell_at[0] - thuds[0]["sec"]))
		check(flat_distance(thuds[0]["at"], stood) < 0.5, "heard from where she stood: %.2f m off" % flat_distance(thuds[0]["at"], stood))
	# A boss's level: the class's -16 (a creep's body on a wall -19), on the enemies' bus.
	var target: Dictionary = SfxPlayer.LEVEL_TABLE.TARGET
	check_near(float(target.get(DEATH.LAND_SOUND, 0.0)), -16.0, "task 54 her thud at a boss's level, -16", 0.01)
	check(files.level(DEATH.LAND_SOUND) > files.level(&"wall_slam") * 1.3, "heavier than a creep's body on a wall: %.2f against %.2f" % [files.level(DEATH.LAND_SOUND), files.level(&"wall_slam")])
	var row := SfxPlayer.entry(DEATH.LAND_SOUND)
	check(row.size() >= 6 and row[2] == AudioBuses.ENEMIES and row[3], "on the enemies' bus, heard where she fell")
	await _done()
	return true


## `boss/fall_glitch` as the game has it.
func _glitch_sec() -> float:
	return Tuning.default_of(&"boss/fall_glitch")


func test_her_creeps_hurt_no_more_from_her_last_blow() -> bool:
	var boss := await _start(54102)
	check(boss != null, "control: the Trio in her room")
	if boss == null:
		await _done()
		return true
	place_player(boss.global_position + Vector3(0.0, 0.0, 4.0))
	await physics_frames(3)
	check(await _whistle(boss), "control: her whistle's creeps on the floor: %d" % _her_creeps().size())
	# He stands among them till they bite, and bite on.
	var until := clock.now + 15.0
	while clock.now < until and _bites() < 3:
		await physics_frames(1)
	check(_bites() >= 3, "control: her creeps bite him while she lives: %d hits" % _bites())
	var creeps := _her_creeps()
	check(creeps.size() >= 4, "control: her creeps round him at her last blow: %d" % creeps.size())
	var run_log := main.get(&"run_log") as RunLog
	var kills_before := int(run_log.tier_snapshot().get("kills_total", 0))
	var deaths_before := deaths.size()
	var hits_before := player_hits.size()
	kill(boss)
	check(is_instance_valid(boss) and boss.is_falling(), "control: her last blow")
	check(_her_creeps().is_empty(), "task 54 her creeps go with her last blow: %d left that very moment" % _her_creeps().size())
	await physics_frames(2)
	# Untyped: a freed one cannot be passed as an Enemy.
	var held: Array = creeps
	check(held.all(func(creep: Variant) -> bool: return not is_instance_valid(creep)), "gone from the room, as they went when she lay")
	check_eq(deaths.size(), deaths_before, "task 54 no death of theirs: none is a kill of the hero's")
	await _until_she_lies(boss, 3.0)
	check_eq(_fell_at.size(), 1, "control: she is down")
	check_eq(player_hits.size(), hits_before, "task 54 nothing bites him from her last blow on: %d hits more" % (player_hits.size() - hits_before))
	check(_her_creeps().is_empty(), "and none of hers is back")
	# The record: her own death the finale's one kill.
	var ended := deaths.slice(deaths_before)
	check_eq(int(run_log.tier_snapshot().get("kills_total", 0)) - kills_before, ended.size(), "task 54 the record's kills of the finale are the deaths there were: %d" % ended.size())
	check(ended.size() <= 1, "her own at most: %d" % ended.size())
	await _done()
	return true


func test_the_ones_going_out_go_too_and_the_record_of_her_fall_is_as_it_was() -> bool:
	var boss := await _start(54103)
	check(boss != null, "control: the Trio in her room")
	if boss == null:
		await _done()
		return true
	place_player(boss.global_position + Vector3(0.0, 0.0, 4.0))
	await physics_frames(3)
	var run_log := main.get(&"run_log") as RunLog
	check(await _whistle(boss), "control: her whistle's creeps on the floor: %d" % _her_creeps().size())
	# Her change: her creeps go out through the doors (§7а.5) - her last blow finds them on the way.
	boss.change_now(Boss.COOK)
	await physics_frames(3)
	check(_her_creeps().size() >= 4, "control: her creeps on their way out: %d" % _her_creeps().size())
	var phase := boss.phase
	var before := run_log.tier_snapshot()
	var so_far := float((before["boss"] as Dictionary).get("fight_sec_so_far", -1.0))
	check(so_far > 0.0 and float((before["boss"] as Dictionary).get("fight_sec", -1.0)) < 0.0, "control: the record's fight under way: %.1f s so far" % so_far)
	var struck := clock.now
	kill(boss)
	check(_her_creeps().is_empty(), "task 54 the ones going out go with her last blow too: %d left" % _her_creeps().size())
	await physics_frames(2)
	var at_blow := run_log.tier_snapshot()
	check(float((at_blow["boss"] as Dictionary).get("fight_sec", -1.0)) < 0.0, "§7а.11 her last blow does not end the record's fight: she has not fallen yet")
	check((at_blow.get("boss_scrap", []) as Array).filter(func(row: Dictionary) -> bool: return row.get("at", "") == "fall").is_empty(), "§8б.17 nor pays her fall yet")
	await _until_she_lies(boss, 1.0)
	check_eq(_fell_at.size(), 1, "control: she is down")
	if _fell_at.is_empty():
		await _done()
		return true
	var after := run_log.tier_snapshot()
	var record: Dictionary = after["boss"]
	# The fight's seconds run to the moment she lies, her finale in them.
	var finale: float = _fell_at[0] - struck
	check_near(finale, _glitch_sec() + Tuning.default_of(&"boss/death_sec"), "control: her finale, the glitch and her fall: %.2f s" % finale, 0.1)
	check_near(float(record.get("fight_sec", -1.0)), so_far + finale, "§7а.11 `boss.fight_sec` to the moment she lies: %.1f s (%.1f at her last blow)" % [float(record.get("fight_sec", -1.0)), so_far], 0.25)
	var phase_sec: Dictionary = record.get("phase_sec", {})
	var total := 0.0
	for key: String in phase_sec:
		total += float(phase_sec[key])
	check_near(total, float(record.get("fight_sec", -1.0)), "§7а.11 the phases' seconds add up to the fight's", 0.5)
	check_eq(int(record.get("phase_reached", 0)), phase, "§7а.11 the phase she fell in")
	var falls := (after.get("boss_scrap", []) as Array).filter(func(row: Dictionary) -> bool: return row.get("at", "") == "fall")
	check_eq(falls.size(), 1, "§8б.17 the scrap of her fall, once, as she lies")
	if falls.size() == 1:
		check(int(falls[0].get("scrap", 0)) > 0, "and paid: %d" % int(falls[0].get("scrap", 0)))
	var creep_kills := int((after.get("kills_by_role", {}) as Dictionary).get("creep", 0))
	check_eq(creep_kills, int((before.get("kills_by_role", {}) as Dictionary).get("creep", 0)), "task 54 no creep among the record's kills for the ones that went")
	check(int(after.get("kills_total", 0)) - int(before.get("kills_total", 0)) <= 1, "her own death at most: %d kills more" % (int(after.get("kills_total", 0)) - int(before.get("kills_total", 0))))
	await _done()
	return true
