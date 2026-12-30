## Acceptance, where the alarm, the boss's memory, its words and the run's places meet (rules §8яю.2, §8ц.8-9,
## §8с.1, §13.11): each tier's boss beaten by a blow in the game's own scene - its last word, then «ЯРУС ПРОЙДЕН»; the
## alarm on the lamp and the boards, no plate; the next run on the new alarm. The numbers are the rules' own.
extends "res://tests/qa/qa_base.gd"

const ALARM := preload("res://run/alarm.gd")
const MEMORY := preload("res://run/bosses/boss_memory.gd")
const ALARM_LAMP := preload("res://ui/alarm_lamp.gd")
const RUN_SEED := 1150
## Rules §8яю.2 (docs/tasks/113_alarm.md, «Боссы растут все»): the boss's health at the alarm 0 (won before), 1, 2; the
## Conductor's and his orchestra's two stages of 4000 (docs/tasks/122_orchestra_fight.md); the Kadrovik's 6250 before the
## tier's share (docs/tasks/123_kadrovik_desks.md).
const HP: Dictionary[int, Array] = {1: [2295.0, 2700.0, 3240.0], 2: [3960.0, 4320.0, 4680.0], 3: [7500.0, 8125.0, 8750.0], 4: [10400.0, 11200.0, 12000.0]}
const FIRST_TRIO := 1890.0
const BOSSES: Dictionary[int, StringName] = {1: TierDef.TRIO, 2: TierDef.BRIGADE, 3: TierDef.KADROVIK, 4: TierDef.CONDUCTOR}
const WORDS_SEC := 14.0
## Rules §8яю.2: the board's own last word of a boss, before the alarm's line; it stands 4 s, a long one about 16.
const BOARD_WORD: Dictionary[int, String] = {1: "ДЕЖУРНАЯ ПО ЯРУСУ ВЫБЫЛА", 2: "ПЛАН СОРВАН"}
const BOARD_SEC := 25.0
## Whose hall has no board of the house (tier4.md §1.19: a theatre): there the lamp alone shows it.
const NO_BOARDS: Array[int] = [4]


func cleanup() -> void:
	ALARM.clear()
	Tiers.clear_numbers()
	super()


func _keep(tier: int, level: int, wins: int, beaten: bool = true) -> void:
	var alarm := ALARM.saved(tier)
	alarm.level = level
	alarm.wins = wins
	alarm.beaten = beaten
	ALARM.keep(alarm)


func _hp(tier: int, level: int) -> float:
	var row: Array = HP[tier]
	var hp: float = row[level]
	return hp


## The run begun in tier `tier`'s boss's room, its entrance skipped.
func _at_boss(tier: int, knobs: Dictionary = {}) -> Actor:
	var all := {&"run/start_tier": float(tier), &"run/start_at_boss": 1.0, &"run/basement": 0.0, &"story/intro": 0.0}
	all.merge(knobs)
	await start_main(RUN_SEED, all)
	await past_the_entrance()
	return await _boss()


func _boss() -> Actor:
	for _i: int in 300:
		for enemy in waves.get_enemies():
			if is_instance_valid(enemy) and enemy is Actor and (enemy as Actor).has_trait(Traits.BOSS_BODY):
				return enemy as Actor
		await physics_frames(1)
	return null


func _line_of(id: StringName) -> String:
	for enemy: Node in tree.get_nodes_in_group(Groups.ENEMIES) + waves.get_children() + tree.get_nodes_in_group(Brigade.GROUP):
		if id == TierDef.TRIO and enemy is Boss and (enemy as Boss).figure.line.visible:
			return (enemy as Boss).figure.line.text
		if id == TierDef.BRIGADE and enemy is Brigade:
			return (enemy as Brigade).line_text()
		if id == TierDef.KADROVIK and enemy is Kadrovik:
			return (enemy as Kadrovik).line_text()
		if id == TierDef.CONDUCTOR and enemy is Conductor:
			return (enemy as Conductor).lines.text()
	return ""


func _boards() -> PackedStringArray:
	var lines := PackedStringArray()
	for board: LedBoard in arena.find_children("*", "LedBoard", true, false):
		lines.append(board.shown)
	return lines


## What stood after the last blow, in seconds of the game's clock from it; -1 not seen.
class Told:
	## The last frame a line of the boss stood, the line itself.
	var word: float = -1.0
	var said: String = ""
	var won: float = -1.0
	## «ЯРУС ПРОЙДЕН».
	var done: float = -1.0

	func _to_string() -> String:
		return "word %.2f «%s», won %.2f, done %.2f" % [word, said, won, done]


func _after(id: StringName) -> Told:
	var out := Told.new()
	var from := clock.now
	while clock.now - from < WORDS_SEC and out.done < 0.0:
		await physics_frames(1)
		var at := clock.now - from
		if director.state == RunDirector.State.CLEARED and out.won < 0.0:
			out.won = at
		var line := _line_of(id)
		if line != "":
			out.word = at
			out.said = line
		if out.done < 0.0 and has_caption(Strings.of(&"END_VICTORY")):
			out.done = at
	return out


## The boss down to its last word: the Kadrovik section after section, his glass out by his own window (§8яэ.4).
func _fell(boss: Actor) -> void:
	var him := boss as Kadrovik
	if him == null:
		kill(boss, HitInfo.KIND_AREA)
		return
	for _i: int in 400:
		if him.health.hp <= 0.02:
			return
		if him.glass_up:
			him.open_window(Kadrovik.PAD, 1.0)
		kill(him, HitInfo.KIND_AREA)
		await physics_frames(3)
	failures.append("QA harness: the Kadrovik stands, %.0f left" % him.health.hp)


func _on_boards(text: String) -> int:
	return Array(_boards()).filter(func(line: String) -> bool: return line.contains(text)).size()


## His boards: where his own last word stands, the alarm's line comes after it; then it is on them all till he goes.
func _boards_tell(tier: int) -> void:
	var alarm := Strings.of(&"ALARM_UP_1") % tier
	var all := _boards().size()
	check_eq(all > 0, not NO_BOARDS.has(tier), "control: tier %d: a board in his room" % tier)
	if all == 0:
		return
	if BOARD_WORD.has(tier):
		check(_on_boards(BOARD_WORD[tier]) > 0, "§8яю.2 tier %d: his own word first: %s" % [tier, _boards()])
	else:
		check_eq(_on_boards(alarm), all, "§8яю.2 tier %d: no word of his, the alarm at once: %s" % [tier, _boards()])
	var from := clock.now
	while clock.now - from < BOARD_SEC and _on_boards(alarm) < all:
		await physics_frames(1)
	await game_seconds(3.0)
	check_eq(_on_boards(alarm), all, "§8яю.2 tier %d: his boards say it rose and stay: %s" % [tier, _boards()])


func _rises(tier: int) -> void:
	var id := BOSSES[tier]
	_keep(1, 0, 0)
	_keep(tier, 0, 1)
	var boss := await _at_boss(tier)
	check(boss != null, "control: tier %d's boss in" % tier)
	if boss == null:
		await finish()
		return
	check_near(boss.health.max_hp, _hp(tier, 0), "tier %d, alarm 0: his health" % tier, 1.0)
	player.health.invulnerable = true
	no_hit_stop()
	var plates: Array[String] = []
	director.house_plate.connect(func(lines: Array[String], _low: bool) -> void: plates.append_array(lines))
	await _fell(boss)
	var told := await _after(id)
	check(told.won >= 0.0, "tier %d won" % tier)
	check(told.said != "", "§8ц.9 tier %d: his last word" % tier)
	check(told.done >= told.word - 0.05, "§8с.1 tier %d: «ЯРУС ПРОЙДЕН» past his word: %s" % [tier, told])
	var lamp := overlay.hud.find_child("AlarmLamp", true, false) as ALARM_LAMP
	check(lamp.is_visible_in_tree(), "§8яю.2 tier %d: the lamp seen" % tier)
	check_eq(lamp.level, 1, "§8яю.2 tier %d: the lamp has the new level" % tier)
	await _boards_tell(tier)
	await game_seconds(Events.CAPTION_SEC + 1.0)
	check_eq(plates, [] as Array[String], "§8яю.2 tier %d: no plate of it in the run" % tier)
	check_eq(ALARM.saved(tier).level, 1, "tier %d: kept" % tier)
	check_eq(director.tier_alarm(tier).level, 0, "tier %d: this run on its own to its end" % tier)
	var last := MEMORY.last(id)
	check(last != null and last.won, "§8ц.9 %s: a fight won kept" % id)
	check(next_door() != &"", "tier %d: the way on open" % tier)
	await finish()
	# The next run stands on it.
	boss = await _at_boss(tier, {&"bosses/memory_share": 1.0})
	check(boss != null, "control: tier %d's boss again" % tier)
	if boss != null:
		check_near(boss.health.max_hp, _hp(tier, 1), "tier %d, alarm 1: his health" % tier, 1.0)
	await finish()


func test_the_trio_beaten() -> bool:
	await _rises(1)
	return true


func test_the_brigade_beaten() -> bool:
	await _rises(2)
	return true


func test_the_kadrovik_beaten() -> bool:
	await _rises(3)
	return true


func test_the_conductor_beaten() -> bool:
	await _rises(4)
	return true


func test_the_trio_never_beaten_before_and_at_the_full_alarm() -> bool:
	var boss := await _at_boss(1)
	check_near(boss.health.max_hp, FIRST_TRIO, "a new game: her health", 1.0)
	await finish()
	for tier: int in BOSSES:
		_keep(tier, 2, 0)
		boss = await _at_boss(tier)
		check_near(boss.health.max_hp, _hp(tier, 2), "tier %d, the full alarm" % tier, 1.0)
		await finish()
	return true


## Lost, then left for the menu: the memory keeps the loss, the deaths in a row stay; three take a level off, told at
## the shelter's door.
func _lost_thrice(tier: int) -> void:
	var id := BOSSES[tier]
	_keep(1, 0, 0)
	_keep(tier, 2, 0)
	for loss: int in 3:
		if loss == 1:
			await _at_boss(tier)
			check(director.quit_run(), "control: to the menu")
			check(MEMORY.last(id) != null and not MEMORY.last(id).won, "%s: the menu leaves the loss as it was" % id)
			check_eq(ALARM.saved(tier).deaths, 1, "tier %d: nor a death" % tier)
			await finish()
		check(await _at_boss(tier) != null, "control: tier %d's boss" % tier)
		player.health.apply_hit(_death())
		await physics_frames(3)
		check_eq(director.state, RunDirector.State.DEAD, "control: he is dead")
		check(MEMORY.last(id) != null and not MEMORY.last(id).won, "%s: a loss kept" % id)
		await finish()
	check_eq(ALARM.saved(tier).level, 1, "tier %d: three deaths in a row, a level off" % tier)
	await start_shelter(RUN_SEED, {&"story/intro": 0.0})
	player.teleport(director.basement_talk().exit().exit_from())
	await physics_frames(6)
	var plate := overlay.hud.house_text()
	check(plate.begins_with(Strings.of(&"ALARM_DOWN") % tier), "tier %d: told first at the door: %s" % [tier, plate])
	await finish()


func test_a_loss_then_the_menu_then_the_fall() -> bool:
	for tier: int in BOSSES:
		await _lost_thrice(tier)
	return true


func _death() -> HitInfo:
	var last := HitInfo.make(player.health.max_hp * 10.0, HitInfo.KIND_AREA, null, Vector3.ZERO, 0.0, &"test")
	last.true_damage = true
	return last
