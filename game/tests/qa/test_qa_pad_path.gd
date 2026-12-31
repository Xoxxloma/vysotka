## Acceptance, rules §8э, §9, §8н, §8яяв, §8х: the whole game with a gamepad and nothing else - its raw events, no action
## by name: the warning and the menu, the intro comic, the shelter, the class, the hall, a room, a fork, a card and its
## chamber, the pause and the settings, the death, the shelter and its shop; the choice on the roof; the credits. What a
## player does by walking far is a place set and the last steps walked; the room's enemies fall as the harness fells them.
extends "res://tests/qa/qa_base.gd"

const Pad := preload("res://tests/stubs/pad.gd")
const BOOT := preload("res://boot.tscn")
const BOOT_SCRIPT := preload("res://boot.gd")
const RUN_SEED := 1181
const NORTH := Vector2(0.0, -1.0)
const STEP := 1.4
## No enemy of the room's own strikes the hero while he looks through the screens.
const CALM := {&"creep/damage": 0.0}

var _pad: Pad
var _boot: Boot


func cleanup() -> void:
	if _pad != null:
		_pad.let_go()
	BOOT_SCRIPT.menu_in_headless = false
	BOOT_SCRIPT.leaves = true
	Settings.path = ""
	Settings.reload()
	super()


func _until(done: Callable, limit: float = 4.0) -> bool:
	var left := limit
	while left > 0.0:
		if done.call():
			return true
		await physics_frames(1)
		left -= TICK
	return done.call()


## The left stick pushed toward `point` till he is there, `done` says so or `limit` is out; let go then.
func _walk_to(point: Vector3, done: Callable = Callable(), limit: float = 3.0) -> void:
	await _until(func() -> bool:
		if (done.is_valid() and done.call()) or not is_instance_valid(player):
			return true
		var way := Vector2(point.x - player.global_position.x, point.z - player.global_position.z)
		_pad.walk(way.normalized())
		return way.length() < 0.15, limit)
	_pad.walk(Vector2.ZERO)
	await physics_frames(2)


## The focus the player sees now: a control lit on the screen, never lost while a screen is up.
func _focused(where: String) -> Control:
	var control := tree.root.gui_get_focus_owner()
	check(control != null and control.is_visible_in_tree(), "%s: something is focused" % where)
	return control


## The d-pad down to `target` from wherever the focus stands.
func _focus_down_to(target: Control, where: String) -> void:
	for i in 40:
		if tree.root.gui_get_focus_owner() == target:
			return
		await _pad.tap(JOY_BUTTON_DPAD_DOWN, 1)
	check(false, "%s: the d-pad does not reach %s" % [where, target.name])


func _through_the_door(kind: StringName) -> bool:
	var door := door_of(kind)
	if door == null:
		check(false, "control: an open door %s in %s" % [kind, room_label()])
		return false
	place_player(door.get_entry_point() + door.global_basis.z * STEP)
	await physics_frames(2)
	var taken: Array[StringName] = []
	door.entered.connect(func(by: StringName) -> void: taken.append(by))
	await _walk_to(door.get_entry_point() - door.global_basis.z, func() -> bool: return not taken.is_empty())
	await room_built()
	check(not taken.is_empty(), "%s: walked through the door by the stick" % kind)
	return not taken.is_empty()


# --- the menu ----------------------------------------------------------------------

func test_the_warning_the_menu_the_settings_a_new_game() -> bool:
	_pad = Pad.new(tree)
	var played := [0]
	Settings.path = "user://qa_pad_path_%d.cfg" % OS.get_process_id()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.path))
	Settings.reload()
	BOOT_SCRIPT.menu_in_headless = true
	BOOT_SCRIPT.leaves = false
	_boot = BOOT.instantiate() as Boot
	add_node(_boot)
	await frames(3)
	_boot.menu.play_requested.connect(func() -> void: played[0] += 1)
	check(_boot.is_warning_shown(), "control: the flash warning first")
	_focused("the warning")
	await _pad.tap(JOY_BUTTON_A)
	check(not _boot.is_warning_shown() and _boot.menu.is_shown(), "A: on to the menu")
	_focused("the menu")
	await _focus_down_to(_boot.menu.get_node(^"Root/Buttons/Settings") as Control, "the menu")
	await _pad.tap(JOY_BUTTON_A)
	check(_boot.settings.is_open(), "A on «Настройки»")
	for section in SettingsScreen.SECTIONS.size():
		_focused("the settings' tab %s" % _boot.settings.section())
		await _pad.tap(JOY_BUTTON_RIGHT_SHOULDER)
	await _pad.tap(JOY_BUTTON_B)
	check(not _boot.settings.is_open() and _boot.menu.is_shown(), "B: back to the menu")
	_focused("the menu again")
	await _focus_down_to(_boot.menu.get_node(^"Root/Buttons/NewGame") as Control, "the menu")
	await _pad.tap(JOY_BUTTON_A)
	check_eq(played[0], 1, "A on «Новая игра»: the game")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.path))
	return true


# --- the shelter and the class -----------------------------------------------------

## Past the intro comic by the held button, out of the chair and to the way up by the stick, Y there.
func _out_of_the_shelter() -> void:
	var story := StoryDirector.of(tree)
	await frames(1)
	if story != null and story.comic != null:
		var comic := story.comic
		await _pad.hold(JOY_BUTTON_Y, 4.0, func() -> bool: return not is_instance_valid(comic) or comic.skipped)
		check(await _until(func() -> bool: return story.comic == null, 6.0), "Y held: the comic skipped")
	check(director.in_basement(), "control: the shelter")
	_pad.walk(Vector2(0.0, 1.0))
	check(await _until(func() -> bool: return not player.is_seated(), 6.0), "the stick gets him out of the chair")
	_pad.walk(Vector2.ZERO)
	var exit := director.basement_talk().exit()
	place_player(exit.exit_from() + exit.door.global_basis.z * STEP)
	await physics_frames(3)
	await _walk_to(exit.exit_from(), director.basement_talk().is_exit_hinted)
	await frames(1)
	check(exit.is_hint_visible() and exit.hint_text().begins_with("Y"), "the way up names the gamepad's button: «%s»" % exit.hint_text())
	await _pad.tap(JOY_BUTTON_Y)
	await room_built()
	check(not director.in_basement(), "Y: up")


func test_the_class_played_by_the_pad() -> bool:
	await start_shelter(RUN_SEED)
	_pad = Pad.new(tree)
	await _out_of_the_shelter()
	check_eq(director.state, RunDirector.State.LESSON, "control: the class first")
	var lessons := director.services.lessons
	# The junk: X; the pit: the stick and A.
	place_player(Vector3(0.75, 0.0, 2.5))
	_pad.point(NORTH)
	await physics_frames(3)
	for punch in 10:
		if lessons.lesson.hint == &"CLASS_HINT_DASH":
			break
		await _pad.tap(JOY_BUTTON_X)
		await seconds(0.25)
	check_eq(lessons.lesson.hint, &"CLASS_HINT_DASH", "X breaks the junk")
	place_player(Vector3(0.0, 0.0, 0.1))
	await physics_frames(3)
	_pad.walk(NORTH)
	await physics_frames(2)
	await _pad.tap(JOY_BUTTON_A)
	await seconds(0.2)
	_pad.walk(Vector2.ZERO)
	await seconds(0.7)
	check(lessons.lesson.is_passed, "A with the stick: over the pit")
	await _through_the_door(open_doors()[0].kind)
	# The partition: RT.
	check_eq(lessons.lesson.room(), ClassRooms.DUMMIES, "control: the dummies")
	for strike in 5:
		if lessons.lesson.is_passed:
			break
		place_player(Vector3(0.0, 0.0, 0.2))
		await physics_frames(2)
		await _pad.pull(JOY_AXIS_TRIGGER_RIGHT)
		await seconds(0.9)
	check(lessons.lesson.is_passed, "RT breaks the partition")
	await _through_the_door(open_doors()[0].kind)
	# The drill: X charges, RB fires.
	check_eq(lessons.lesson.room(), ClassRooms.ALARM, "control: the drill")
	check(await _until(func() -> bool: return waves.alive_count() >= 8), "control: the ring")
	for punch in 60:
		if drum.is_ready():
			break
		_pad.point(Vector2.RIGHT.rotated(punch * 0.7))
		await _pad.tap(JOY_BUTTON_X)
		await seconds(0.2)
	check(drum.is_ready(), "the drum charged")
	await _pad.tap(JOY_BUTTON_RIGHT_SHOULDER)
	check(await _until(func() -> bool: return lessons.lesson.is_passed), "RB: the shot ends the class")
	_pad.point(Vector2.ZERO)
	await _through_the_door(open_doors()[0].kind)
	check_eq(director.state, RunDirector.State.HALL, "the hall")
	await finish()
	return true


# --- a run -------------------------------------------------------------------------

## An elite's container: Y by it, a card by the stick and A, a chamber by the stick and A.
func _a_card() -> void:
	var elite := spawn(&"creep", open_spot_near(player.global_position + Vector3(0.0, 0.0, -2.0), 0.6), false, true)
	await _until(elite.is_active)
	kill(elite)
	await clear_room(120.0)
	await physics_frames(5)
	var boxes := director.get_augment_pickups()
	check_eq(boxes.size(), 2, "control: the elite's container, §8яяг.4 the pick after the run's first fight")
	if boxes.is_empty():
		return
	place_player(boxes[0].global_position + Vector3(STEP, 0.0, 0.0))
	await physics_frames(2)
	var box := boxes[0]
	await _walk_to(box.global_position, func() -> bool: return flat_distance(player.global_position, box.global_position) < 0.7)
	await _pad.tap(JOY_BUTTON_Y)
	await frames(2)
	var cards := overlay.screen(&"cards") as CardChoiceScreen
	check(cards.is_open() and tree.paused, "Y: the cards, the game standing still")
	check_eq(_focused("the cards"), cards.card_button(0), "on the first card")
	await _pad.flick(Vector2.RIGHT)
	check_eq(_focused("the cards"), cards.card_button(1), "the stick: the second")
	check(cards.get_text().contains("A — взять"), "the gamepad's line: %s" % cards.get_text())
	await _pad.tap(JOY_BUTTON_A)
	var circle := overlay.screen(&"chamber") as ChamberChoiceScreen
	if circle.is_open():
		check(circle.get_text().contains("A — поставить"), "the circle's line the gamepad's: %s" % circle.get_text())
		await _pad.flick(Vector2.RIGHT)
		await _pad.tap(JOY_BUTTON_A)
	check(not circle.is_open() and not cards.is_open() and not tree.paused, "A, A: the card taken, the game goes on")
	check_eq(int(director.run.augments_taken), 1, "one card taken")
	check(not player.is_dashing(), "and the A that took it is no dash")


func _the_pause() -> void:
	var pause := main.get_node(^"PauseOverlay") as PauseOverlay
	await _pad.tap(JOY_BUTTON_START)
	check(pause.is_paused() and tree.paused, "Start: the pause")
	_focused("the pause")
	for button in pause.buttons():
		if button.is_visible_in_tree():
			await _focus_down_to(button, "the pause")
	pause.buttons()[0].grab_focus()
	for step in 10:
		if pause.is_settings_open():
			break
		await _pad.tap(JOY_BUTTON_DPAD_DOWN)
		if tree.root.gui_get_focus_owner().name == &"Settings":
			await _pad.tap(JOY_BUTTON_A)
	check(pause.is_settings_open(), "A on «Настройки»")
	_focused("the pause's settings")
	await _pad.tap(JOY_BUTTON_B)
	check(not pause.is_settings_open() and pause.is_paused(), "B: back to the pause")
	_focused("the pause again")
	await _pad.tap(JOY_BUTTON_B)
	check(not pause.is_paused() and not tree.paused, "B: the game")


## The teacher's notebook: the d-pad to his action, Y, a tab by RB, a row by A, B out of it.
func _the_shop() -> void:
	MetaStore.add_scrap(500)
	var talk := director.basement_talk()
	var teacher: BasementAlly = null
	for ally in director.get_allies():
		if ally.who == &"teacher":
			teacher = ally
	place_player(teacher.talk_from() + Vector3(0.0, 0.0, 0.3))
	await physics_frames(3)
	check(talk.menu_ally() == teacher, "control: by the teacher")
	for step in 4:
		if talk.menu_focus == BasementTalk.MENU_ACT:
			break
		await _pad.tap(JOY_BUTTON_DPAD_DOWN)
	check_eq(talk.menu_focus, BasementTalk.MENU_ACT, "the d-pad to his action")
	await _pad.tap(JOY_BUTTON_Y)
	await frames(2)
	var shop: PerkShopScreen = null
	for node in overlay.find_children("*", "PerkShopScreen", true, false):
		shop = node as PerkShopScreen
	check(shop != null and shop.is_open(), "Y: his screen")
	if shop == null or not shop.is_open():
		return
	_focused("the shop")
	var purse := MetaStore.scrap()
	await _pad.tap(JOY_BUTTON_A)
	check(MetaStore.scrap() < purse, "A on a row: bought, %d of %d left" % [MetaStore.scrap(), purse])
	_focused("the shop after a purchase")
	var tab := shop.tab()
	await _pad.tap(JOY_BUTTON_RIGHT_SHOULDER)
	check(shop.tab() != tab, "RB: the next tab")
	await _pad.tap(JOY_BUTTON_LEFT_SHOULDER)
	check_eq(shop.tab(), tab, "LB: back")
	_focused("the shop's tab again")
	await _pad.tap(JOY_BUTTON_B)
	if shop.is_open():
		await _pad.tap(JOY_BUTTON_B)
	check(not shop.is_open(), "B: out of the shop")
	await physics_frames(3)
	check(not tree.paused, "and the shelter goes on")


func test_a_run_by_the_pad_from_the_shelter_to_the_shelter() -> bool:
	await start_shelter(RUN_SEED, CALM)
	_pad = Pad.new(tree)
	await _out_of_the_shelter()
	await _pad.hold(JOY_BUTTON_Y, 2.0, func() -> bool: return director.state != RunDirector.State.LESSON)
	await room_built()
	check_eq(director.state, RunDirector.State.HALL, "Y held: past the class")
	await _through_the_door(open_doors()[0].kind)
	check_eq([director.state, director.run.room], [RunDirector.State.FIGHT, 1], "the first room")
	# A punch by the button lands.
	no_hit_stop()
	var foe := spawn(&"creep", open_spot_near(player.global_position + Vector3(0.0, 0.0, -1.5), 0.6))
	await _until(foe.is_active)
	place_player(foe.global_position + Vector3(0.0, 0.0, 1.2))
	_pad.point(NORTH)
	var hits := enemy_hits.size()
	for punch in 4:
		await _pad.tap(JOY_BUTTON_X)
		await seconds(0.2)
	_pad.point(Vector2.ZERO)
	check(enemy_hits.size() > hits, "X: a punch that lands")
	await _a_card()
	await _the_pause()
	# On to the first fork.
	for room in 6:
		if open_doors().size() >= 2:
			break
		if not await _through_the_door(next_door()):
			break
		if director.state == RunDirector.State.FIGHT:
			await clear_room(120.0)
			await physics_frames(5)
	check(open_doors().size() >= 2, "a fork: %d ways" % open_doors().size())
	await _through_the_door(open_doors()[-1].kind)
	# The death and back.
	var last := HitInfo.make(player.health.max_hp * 10.0, HitInfo.KIND_AREA, null, Vector3.ZERO, 0.0, &"test")
	last.true_damage = true
	player.health.apply_hit(last)
	check(await _until(func() -> bool: return director.state == RunDirector.State.DEAD), "control: he is dead")
	check(await _until(func() -> bool: return not restarts.is_empty(), 15.0), "the death leads on by itself")
	_pad.let_go()
	await reload(RUN_SEED + 1)
	check(director.in_basement(), "the shelter again")
	await _past_the_summary()
	await _the_shop()
	await finish()
	return true


## The summary of the run lost, over the shelter: its line names the gamepad's button, the button shuts it.
func _past_the_summary() -> void:
	var plate: SummaryPlate = null
	for node in tree.root.find_children("*", "SummaryPlate", true, false):
		plate = node as SummaryPlate
	if plate == null or not plate.is_open():
		return
	await seconds(1.2)
	await _pad.tap(JOY_BUTTON_Y)
	check(not plate.is_open(), "Y shuts the summary")


# --- the ending --------------------------------------------------------------------

func test_the_credits_skipped_by_the_held_button() -> bool:
	_pad = Pad.new(tree)
	var roll := CreditsRoll.new()
	add_node(roll)
	await frames(1)
	roll.play()
	await seconds(0.5)
	await _pad.tap(JOY_BUTTON_Y)
	check(roll.is_running(), "a touch skips nothing")
	await _pad.hold(JOY_BUTTON_Y, 3.0, func() -> bool: return roll.skipped)
	check(roll.skipped, "Y held: skipped")
	check(await _until(func() -> bool: return not roll.is_running()), "and over")
	return true
