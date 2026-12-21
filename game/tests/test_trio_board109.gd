## Task 109 (the scriptwriter's t98 §1.4, approved by the author; the lead: as the Brigade's board
## answers its fall with «ПЛАН СОРВАН»): the Trio's room's board answers her death. In the real
## game (main.tscn, her room by run/start_at_boss):
## - while she lives, her room's boards run her room's notices (LED_BOSS1_*), the death's line not
##   among them;
## - she down, every board of her room stands still on «ДЕЖУРНАЯ ПО ЯРУСУ ВЫБЫЛА · ПРИЁМ ОКОНЧЕН»,
##   its light flashing, and keeps it - no «ПОСТОРОННЕМУ ЯВИТЬСЯ НА ВАХТУ» over her body;
## - the line: in the table, of the board's signs (LedBoard.DOTS), 60 at most (§8р.4-5).
## Red on the code before task 109: her boards ran on with her set's notices after her death.
extends "res://tests/qa/qa_base.gd"

const DOWN := &"LED_BOSS1_DOWN"
const DOWN_TEXT := "ДЕЖУРНАЯ ПО ЯРУСУ ВЫБЫЛА · ПРИЁМ ОКОНЧЕН"
const MAX_SIGNS := 60
const RUN := {
	&"run/structure": 1.0, &"run/tiers": 2.0, &"run/rewards": 1.0, &"drum/preset": 7.0,
	&"run/start_tier": 1.0, &"run/start_at_boss": 1.0, &"boss/intro": 0.0,
	&"boss/own_moves": 0.0, &"boss/switch_sec_1": 1000.0,
	&"grab/enabled": 0.0, &"psychosis/bonus_max": 0.0, &"wave/spawn_telegraph": 0.0,
	&"env/count_max": 0.0, &"player/max_hp": 5000.0, &"player/hurt_invuln": 0.0,
}


func _start(run_seed: int) -> Boss:
	MetaStore.path = qa_meta_path("board109")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.add_story_return()
	MetaStore.reach_tier(2)
	await start_main(run_seed, RUN)
	no_hit_stop()
	await physics_frames(5)
	for enemy in waves.get_enemies():
		if is_instance_valid(enemy) and enemy is Boss:
			return enemy as Boss
	return null


func _done() -> void:
	await finish()
	Tuning.remove_modifiers(&"tier_rewards")
	Upgrades.clear()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.path = ""
	if ResourceLoader.exists("res://story/story_director.gd"):
		(load("res://story/story_director.gd") as GDScript).set(&"pending_summary", {})


## The boards of her room.
func _boards() -> Array[LedBoard]:
	var out: Array[LedBoard] = []
	for node in tree.get_nodes_in_group(LedBoard.GROUP):
		if node is LedBoard and arena != null and arena.is_ancestor_of(node):
			out.append(node as LedBoard)
	return out


func test_the_line_on_the_board() -> bool:
	var text := Strings.of(DOWN)
	check_eq(text, DOWN_TEXT, "t98 §1.4 the line in the table as approved")
	check(text.length() <= MAX_SIGNS, "§8р.5 %d signs, %d at most" % [text.length(), MAX_SIGNS])
	for index in text.length():
		var sign := text.substr(index, 1)
		check(LedBoard.DOTS.has(sign), "§8р.4 «%s» of the board's signs" % sign)
	check(not LedBoard.set_keys(LedBoard.BOSS1).has(DOWN), "not among her room's notices: it never runs while she lives")
	return true


func test_her_room_board_answers_her_death() -> bool:
	var boss := await _start(109001)
	check(boss != null, "control: the Trio in her room")
	var boards := _boards()
	check(not boards.is_empty(), "control: a board in her room")
	if boss == null or boards.is_empty():
		await _done()
		return true
	for board in boards:
		check_eq(board.notice_set, LedBoard.BOSS1, "control: her room's notices while she lives")
		check(not board.still and board.shown != DOWN_TEXT, "control: the board runs its notices, not her death's line: «%s»" % board.shown)
	place_player(boss.global_position + Vector3(0.0, 0.0, 3.5))
	await physics_frames(3)
	kill(boss)
	var until := clock.now + boss.tune(&"boss/fall_glitch") + boss.tune(&"boss/death_sec") + 2.0
	while is_instance_valid(boss) and not boss.health.is_dead() and clock.now < until:
		await physics_frames(1)
	await physics_frames(3)
	check(not is_instance_valid(boss) or boss.health.is_dead(), "control: she is down")
	for board in _boards():
		check_eq(board.shown, DOWN_TEXT, "task 109 the board answers her death")
		check(board.still, "task 109 it stands on the line, the notices stopped")
		check(board.is_flashing(), "task 109 its light flashes, as the Brigade's at «ПЛАН СОРВАН»")
	await game_seconds(6.0)
	for board in _boards():
		check(board.still and board.shown == DOWN_TEXT, "task 109 the line stays over her body: «%s»" % board.shown)
	await _done()
	return true
