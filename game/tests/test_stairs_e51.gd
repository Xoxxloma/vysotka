## Task 51 (the soak of d4c59a28, seeds 1 and 2 in one process: the second run's bot
## stood on tier 2's stairs for ever - «state CLEARED, doors: none open»; the old
## finding of 6183a3a0 the same). The stairs are a rest room whose way on is E, and
## the rest's E («Перемена», «Перестановка») answered every press there: its screen
## opened in place of the way up - and, with the card of 51.7, in place of the
## card's choice. The second run has what the first one earned (the teacher's
## «Перемена» in the pool), so it showed from the second run on.
## Two runs in a row in one tree, the real scene: the first plain - the card by E,
## the way up by E; the second with «Перемена» open on the stairs - E at the card
## is the card's, E at the way up leads to the tier's room 1 (red before: the
## exchange's screen opened at both), E elsewhere on the stairs still the rest's.
extends TestCase

const SOURCE := &"test_stairs_e51"
const MAIN_SCENE := preload("res://main.tscn")

var _scene: Node


func cleanup() -> void:
	_drop_scene()
	Input.action_release(&"interact")
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	Upgrades.clear()
	if tree != null:
		tree.paused = false
	super()


func _drop_scene() -> void:
	if _scene != null and is_instance_valid(_scene):
		if _scene.get_parent() != null:
			_scene.get_parent().remove_child(_scene)
		_scene.free()
	_scene = null


## A run of the real scene from tier 2's stairs (as after the Trio: RoomsPart._start_stairs).
func _run(seed: int) -> RunDirector:
	(load("res://main.gd") as GDScript).set(&"pending_seed", seed)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(4)
	var director: RunDirector = _scene.get(&"director")
	check(director.on_stairs(), "control: the stairs")
	return director


## One press of E, as a key's: down for two physics frames, up.
func _press_e() -> void:
	Input.action_press(&"interact")
	await physics_frames(2)
	Input.action_release(&"interact")
	await physics_frames(2)


func _overlay() -> RunOverlay:
	return _scene.get(&"overlay") as RunOverlay


func _rest_screens_open() -> bool:
	var overlay := _overlay()
	return overlay.swap_screen.is_open() or overlay.rest_choice.is_open() or overlay.reorder.is_open()


## The stairs: E at their card - its choice, one taken; E at their way up - the tier's room 1.
func _card_then_the_way_up(director: RunDirector, what: String) -> void:
	var player: Node3D = _scene.get(&"player")
	var cards := director.get_upgrade_pickups()
	check_eq(cards.size(), 1, "%s: control - the stairs' card" % what)
	if cards.size() == 1:
		player.call(&"teleport", cards[0].global_position + Vector3(0.0, 0.0, 0.6))
		await physics_frames(3)
		check(cards[0].is_hint_visible(), "%s: control - the card's E lit" % what)
		check_eq(_overlay().rest_hint_text(), "", "%s: no rest's hint by the card" % what)
		await _press_e()
		check(not _rest_screens_open(), "%s: E at the card opens no rest's screen" % what)
		check_eq(director.state, RunDirector.State.CHOOSE, "%s: E at the card - its choice of three" % what)
		var offered := director.offered_upgrades()
		if not offered.is_empty():
			check(director.take_upgrade(offered[0]), "%s: a card taken" % what)
		await physics_frames(2)
	check_eq(director.state, RunDirector.State.CLEARED, "%s: back on the stairs" % what)
	var way := director.basement_exit()
	check(way != null, "%s: control - the way up" % what)
	if way == null:
		return
	player.call(&"teleport", way.exit_from())
	await physics_frames(3)
	check(way.is_hint_visible(), "%s: control - «E — выйти» lit" % what)
	check_eq(_overlay().rest_hint_text(), "", "%s: no rest's hint at the way up" % what)
	await _press_e()
	await physics_frames(6)
	check(not _rest_screens_open(), "%s: E at the way up opens no rest's screen" % what)
	check(not tree.paused, "%s: nothing holds the game" % what)
	check_eq([director.run.level, director.run.room], [2, 1], "%s: E at the way up - tier 2's room 1" % what)
	check(not director.on_stairs(), "%s: off the stairs" % what)


func test_two_runs_in_a_row_leave_the_stairs_by_e() -> bool:
	for pair: Array in [[&"run/tiers", 2.0], [&"run/start_tier", 2.0], [&"run/rewards", 1.0], [&"drum/preset", 7.0], [&"player/max_hp", 100000.0]]:
		Tuning.add_modifier(SOURCE, pair[0], Tuning.Op.SET, pair[1])
	MetaPerks.open_tier(2)
	# The first run: plain.
	var first := await _run(5181)
	check(not first.swap_open() and not first.reorder_open(), "control: the first run has no rest's purchase")
	await _card_then_the_way_up(first, "run 1")
	# The second, in the same tree: «Перемена» taken (the teacher's, earned by then), a card to give up.
	_drop_scene()
	tree.paused = false
	Upgrades.clear()
	await physics_frames(2)
	var second := await _run(5182)
	# Task 67.2: «Перемена» a rest's action (rest/swap_per_run 1) - a card to give up is all it needs.
	second.run.upgrades[Upgrades.KAREPIN] = 1
	await physics_frames(3)
	check(second.swap_open(), "control: «Перемена» open on the stairs (a rest room)")
	# Elsewhere on the stairs E is the rest's still: its hint, its screen.
	check(_overlay().rest_hint_text() != "", "the rest's hint away from the card and the way up")
	await _press_e()
	check(_overlay().swap_screen.is_open(), "§8л.13 E elsewhere on the stairs: «Перемена»'s list as before")
	_overlay().swap_screen.close()
	await physics_frames(3)
	check(not _rest_screens_open() and not tree.paused, "control: its list shut, nothing swapped")
	check(second.swap_open(), "control: «Перемена» still open")
	await _card_then_the_way_up(second, "run 2 with «Перемена»")
	return true


## The stairs as they were before 51.7 (the stash on: no card on them) - the same
## press: «Перемена» taken on tier 1, E at the way up leads on (into the stash), no
## rest's screen. Red before on this path too: the defect is older than the card.
func test_the_way_up_is_e_s_with_the_stash_on_too() -> bool:
	for pair: Array in [[&"run/tiers", 2.0], [&"run/start_tier", 2.0], [&"run/rewards", 1.0], [&"drum/preset", 7.0], [&"stash/on", 1.0]]:
		Tuning.add_modifier(SOURCE, pair[0], Tuning.Op.SET, pair[1])
	MetaPerks.open_tier(2)
	var director := await _run(5183)
	check(director.get_upgrade_pickups().is_empty(), "control: the stash on - no card on the stairs")
	director.run.upgrades[Upgrades.KAREPIN] = 1
	await physics_frames(3)
	check(director.swap_open(), "control: «Перемена» open on the stairs")
	var way := director.basement_exit()
	check(way != null, "control: the way up")
	if way == null:
		return true
	(_scene.get(&"player") as Node3D).call(&"teleport", way.exit_from())
	await physics_frames(3)
	check(way.is_hint_visible(), "control: «E — выйти» lit")
	await _press_e()
	await physics_frames(6)
	check(not _rest_screens_open() and not tree.paused, "E at the way up opens no rest's screen, nothing holds the game")
	check(not director.on_stairs(), "E at the way up leads off the stairs")
	check_eq(director.room_type(), Tiers.STASH, "into the stash (stash/on 1)")
	return true


func _notes() -> Array[Node]:
	return tree.get_nodes_in_group(NotePickup.GROUP).filter(func(node: Node) -> bool: return not node.is_queued_for_deletion())


## What stood behind the bot's stop: a teacher's note not picked up lay on the run's
## arena in every room after its own (nothing took it away), on the stairs within
## E's reach of their way up - E there opened it, and the bot has no key for its
## window. Rules §8ч.1: a note lies in its cleared room - gone with the room, as the
## cards and the modules left behind. Red before: the note still there next door.
func test_a_note_left_behind_goes_with_its_room() -> bool:
	for pair: Array in [[&"run/tiers", 2.0], [&"run/start_tier", 2.0], [&"notes/chance", 1.0], [&"player/max_hp", 100000.0], [&"wave/spawn_telegraph", 0.0], [&"t2/enemy_dmg", 0.0]]:
		Tuning.add_modifier(SOURCE, pair[0], Tuning.Op.SET, pair[1])
	MetaPerks.open_tier(2)
	var director := await _run(5184)
	director.basement_talk().exit_asked.emit()
	await physics_frames(5)
	check(TierPlan.FIGHTING.has(director.room_type()), "control: tier 2's first fight")
	var waves := director.get(&"_waves") as WaveDirector
	var player: Node3D = _scene.get(&"player")
	var guard := 0
	while director.state == RunDirector.State.FIGHT and guard < 3600:
		for node in waves.get_enemies():
			var enemy := node as Enemy
			if enemy != null and is_instance_valid(enemy) and enemy.health != null and not enemy.health.is_dead():
				enemy.health.invulnerable = false
				enemy.health.apply_hit(HitInfo.make(enemy.health.hp + 10000.0, HitInfo.KIND_MELEE, player))
		await physics_frames(1)
		guard += 1
	check_eq(director.state, RunDirector.State.CLEARED, "control: the room cleared")
	await physics_frames(3)
	check_eq(_notes().size(), 1, "control: notes/chance 1 - a note in the cleared room")
	var arena := _scene.get(&"arena") as Arena
	for door in arena.get_doors():
		if door.is_open():
			door.entered.emit(door.kind)
			break
	await physics_frames(6)
	check_eq(director.run.room, 2, "control: the next room")
	check_eq(_notes().size(), 0, "§8ч.1 a note not picked up is gone with its room")
	return true


## The bot's own part: a note's window open over the game is shut by its E's event
## (SoakStyles.shut_note) - the bot stood under it for ever.
func test_the_bot_shuts_a_note_s_window() -> bool:
	for pair: Array in [[&"run/tiers", 2.0], [&"run/start_tier", 2.0]]:
		Tuning.add_modifier(SOURCE, pair[0], Tuning.Op.SET, pair[1])
	MetaPerks.open_tier(2)
	await _run(5185)
	var styles := load("res://tests/soak/soak_styles.gd") as GDScript
	check(not bool(styles.call(&"shut_note", tree, 0)), "control: no window - nothing to shut")
	var reader := _overlay().note_reader
	reader.call(&"open", 1)
	await frames(2)
	check(bool(reader.call(&"is_open")) and tree.paused, "control: a note's window open, the game stands")
	var frame := 0
	while bool(styles.call(&"shut_note", tree, frame)) and frame < 300:
		await frames(1)
		frame += 1
	await frames(6)
	check(not bool(reader.call(&"is_open")), "the bot's E shut the window (%d frames)" % frame)
	check(not tree.paused, "the game goes on")
	return true
