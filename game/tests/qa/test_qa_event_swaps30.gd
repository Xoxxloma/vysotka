## Acceptance, task 30.1 (the author, 8 Dec: «после замены каморы у крипа — игра зависла»; the
## lead: the storekeeper's event, a swap taken - the game unpaused and back in play within N
## frames; the same for the radio and the off-shift). Played as the author played: E by the
## resident, E through his lines, the deal's row by the keys (S down, E), the card by its number,
## the chamber the circle rings by its number; the off-shift's reorder - two chambers, then Esc.
## After the last key:
##   - within UNPAUSE_FRAMES physics frames the tree runs, no screen is up (the deals, the cards,
##     the circle, the reorder) and the director is out of its choice;
##   - within CONTROL_SEC of game time, no key pressed, the hero has control (the resident's line
##     after the deal, §8ш.2's window, ends by itself) and a move key moves him.
## The storekeeper's case is the author's drum: an augmentation in a chamber and an empty one left.
## §8ш.3: the exchange gives up an augmentation from the drum - the circle rings only chambers
## holding one, the new one goes in its place, the empty chamber stays empty.
## The radio's wave (§8ш.6): a choice of 2 passives, into a chamber the circle rings.
## The elite's container over a full drum (§8б.7, §8б.9; the lead's fourth case): any chamber
## but the cursed one, the replaced one to scrap - the same check after it.
## Red on a6af39f's code (the storekeeper's case): the circle rang the empty chambers (an
## install's «empty ones first»), the director turned the empty one down, the circle had shut -
## a paused room with no screen. The other three cases guard the same path.
extends "res://tests/qa/qa_base.gd"

const UNPAUSE_FRAMES := 5
const CONTROL_SEC := 5.0
const MOVED_MIN := 0.5
const NUMBER_KEYS: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7]
## The drum of the rewards, as the author's (qa_base's default is the drum before rules 3a, -1,
## which no player has: the exchange takes a preset's chamber only) - preset 3 with the rewards
## (§8б.2): the wave, five empty, the cursed one sealed. The walk takes the upgrades offered.
const KNOBS := {
	&"run/structure": 1.0, &"tier/event_rooms": 1.0, &"wave/spawn_telegraph": 0.0, &"drum/preset": 3.0, &"run/rewards": 1.0,
	&"creep/damage": 0.0, &"shooter/rivet_damage": 0.0, &"brute/damage": 0.0, &"player/max_hp": 200.0,
	&"psychosis/bonus_max": 0.0,
}
## As test_qa_augments' QUIET: the rewards on (the elite's container), the drum of preset 3.
const ELITE_KNOBS := {
	&"run/structure": 1.0, &"run/rewards": 1.0, &"drum/preset": 3.0,
	&"creep/damage": 0.0, &"brute/damage": 0.0, &"shooter/rivet_damage": 0.0, &"shooter/bottle_damage": 0.0,
	&"wave/spawn_telegraph": 0.0, &"env/count_max": 0.0, &"player/max_hp": 1000.0,
}
## game-developer's change after dfdbb66 (the lead): the exchange's cards without «В ЛОМ», Esc leaves them.
const LEAVE_MARK := "&\"CARD_KEYS_LEAVE\""
## The elite's case writes scrap: its own meta file (qa_base.qa_meta_path).
var META_PATH: String = qa_meta_path("event_swaps30")


## The storekeeper (§8ш.3, the author's case): the exchange by the keys, the game running after it.
func test_the_storekeeper_s_exchange_leaves_the_game_running() -> bool:
	check(await _to_the_event(30101, ResidentEvents.STOREKEEPER), "control: the storekeeper's event room")
	if director.resident() == null:
		await finish()
		return true
	# The author's drum: an augmentation in a chamber, an empty chamber left beside it.
	var empties := _empty_chambers()
	var given := _augment_for(empties)
	check(empties.size() >= 2 and given != &"", "control: two empty chambers and an augmentation to put in: %s, «%s»" % [empties, given])
	if empties.size() < 2 or given == &"":
		await finish()
		return true
	drum.install(empties[0], given)
	var held_at := empties[0]
	var left_empty := _empty_chambers()
	check(drum.drum.module_at(held_at) == given and not left_empty.is_empty(), "control: «%s» in chamber %d, empty ones left %s" % [given, held_at + 1, left_empty])
	if not await _deal(&"opt_1"):
		await finish()
		return true
	check(overlay.cards.is_open(), "control: the exchange's cards up")
	if not overlay.cards.is_open():
		await finish()
		return true
	check_eq(overlay.cards.cards().size(), 3, "§8ш.3 the exchange: a choice of 3 new ones")
	if code_holds(LEAVE_MARK):
		check(not _scrap_shown(), "30.1 (the lead, game-developer's next) the exchange's cards: no «В ЛОМ» (it was a free scrap)")
	var taken := StringName(overlay.cards.cards()[0]["id"])
	await press_key(KEY_1)
	await frames(2)
	check(overlay.chambers.is_open(), "control: the circle up for «%s»" % taken)
	var ringed: Array[int] = overlay.chambers.allowed() if overlay.chambers.is_open() else ([] as Array[int])
	check(not ringed.is_empty(), "control: the circle rings a chamber")
	# §8ш.3: an augmentation given up from the drum - only a chamber holding one, never an empty one.
	var wrong: Array[int] = []
	for chamber in ringed:
		if drum.drum.module_at(chamber) == ModuleDb.NONE:
			wrong.append(chamber + 1)
	check(wrong.is_empty(), "§8ш.3 the exchange's circle rings only chambers holding an augmentation, not the empty %s" % [wrong])
	if ringed.is_empty():
		await finish()
		return true
	# The author's press: an empty chamber when the circle rings one (it did: the freeze), else the first.
	var chamber := ringed[0]
	for each in ringed:
		if drum.drum.module_at(each) == ModuleDb.NONE:
			chamber = each
			break
	var given_up := drum.drum.module_at(chamber)
	await press_key(NUMBER_KEYS[chamber])
	if await _back_in_play("the storekeeper"):
		check_eq(drum.drum.module_at(chamber), taken, "§8ш.3 the new one in the chamber given up (%d)" % (chamber + 1))
		check(given_up != ModuleDb.NONE and not drum.drum.module_ids().has(given_up), "§8ш.3 «%s» given up, gone from the drum" % given_up)
		for each in left_empty:
			check_eq(drum.drum.module_at(each), ModuleDb.NONE, "§8ш.3 the empty chamber %d stays empty" % (each + 1))
	await finish()
	return true


## The storekeeper's cards left by Esc (the lead, game-developer's change after dfdbb66; till its
## marker PENDING): nothing taken, no scrap, the drum as it was, the game running.
func test_the_storekeeper_s_cards_left_by_esc() -> bool:
	if not awaits_text(LEAVE_MARK, "30.1: Esc on the exchange's cards"):
		return true
	check(await _to_the_event(30105, ResidentEvents.STOREKEEPER), "control: the storekeeper's event room")
	if director.resident() == null:
		await finish()
		return true
	var empties := _empty_chambers()
	var given := _augment_for(empties)
	if empties.is_empty() or given == &"":
		check(false, "control: an augmentation to put in: %s, «%s»" % [empties, given])
		await finish()
		return true
	drum.install(empties[0], given)
	var before := drum.drum.module_ids()
	if not await _deal(&"opt_1"):
		await finish()
		return true
	check(overlay.cards.is_open(), "control: the exchange's cards up")
	check(not _scrap_shown(), "30.1 the exchange's cards: no «В ЛОМ»")
	var scrap := int(director.run.scrap)
	await press_key(KEY_ESCAPE)
	if await _back_in_play("the storekeeper's cards left by Esc"):
		check_eq(drum.drum.module_ids(), before, "30.1 Esc: the drum as it was («%s» kept)" % given)
		check_eq(int(director.run.scrap), scrap, "30.1 Esc: no scrap")
	await finish()
	return true


## The radio's wave (§8ш.3 with §8ш.6): a passive by the keys into the chamber rung, the game running.
func test_the_radio_s_wave_leaves_the_game_running() -> bool:
	check(await _to_the_event(30102, ResidentEvents.RADIO), "control: the radio's event room")
	if director.resident() == null:
		await finish()
		return true
	check(not _empty_chambers().is_empty(), "control: an empty chamber for the passive")
	if not await _deal(&"opt_2"):
		await finish()
		return true
	check(overlay.cards.is_open(), "control: the wave's cards up")
	if not overlay.cards.is_open():
		await finish()
		return true
	check_eq(overlay.cards.cards().size(), 2, "§8ш.6 the wave: a choice of 2 passives")
	var taken := StringName(overlay.cards.cards()[0]["id"])
	await press_key(KEY_1)
	await frames(2)
	check(overlay.chambers.is_open(), "control: the circle up for «%s»" % taken)
	var ringed: Array[int] = overlay.chambers.allowed() if overlay.chambers.is_open() else ([] as Array[int])
	check(not ringed.is_empty(), "control: the circle rings a chamber")
	if ringed.is_empty():
		await finish()
		return true
	var chamber := ringed[0]
	await press_key(NUMBER_KEYS[chamber])
	if await _back_in_play("the radio"):
		check_eq(drum.drum.module_at(chamber), taken, "§8ш.6 the passive in chamber %d" % (chamber + 1))
	await finish()
	return true


## The off-shift's reorder (§8ш.3): two chambers traded by the keys, Esc, the game running.
func test_the_off_shift_s_reorder_leaves_the_game_running() -> bool:
	check(await _to_the_event(30103, ResidentEvents.OFF_SHIFT), "control: the off-shift's event room")
	if director.resident() == null:
		await finish()
		return true
	if not await _deal(&"opt_1"):
		await finish()
		return true
	check(overlay.reorder.is_open(), "control: the reorder's circle up")
	if not overlay.reorder.is_open():
		await finish()
		return true
	# Two chambers holding different things (a trade of two empty ones shows nothing).
	var a := -1
	var b := -1
	for first in drum.drum.chamber_count():
		for second in range(first + 1, drum.drum.chamber_count()):
			if a < 0 and overlay.reorder.can_pick(first) and overlay.reorder.can_pick(second) and drum.drum.module_at(first) != drum.drum.module_at(second):
				a = first
				b = second
	check(a >= 0, "control: two chambers to trade")
	if a >= 0:
		var held_a := drum.drum.module_at(a)
		var held_b := drum.drum.module_at(b)
		await press_key(NUMBER_KEYS[a])
		await press_key(NUMBER_KEYS[b])
		check(drum.drum.module_at(a) == held_b and drum.drum.module_at(b) == held_a, "§8ш.3 chambers %d and %d traded by the keys" % [a + 1, b + 1])
	# Esc with no mark: the screen shut.
	await press_key(KEY_ESCAPE)
	await _back_in_play("the off-shift")
	await finish()
	return true


## The elite's container over a full drum (§8б.7, §8б.9; the lead: the fourth case): E by it in
## the cleared room, the card by 1, the circle rings any chamber but the cursed one, the chamber by
## its number - the replaced one to scrap, the game running.
func test_the_elite_s_container_over_a_full_drum_leaves_the_game_running() -> bool:
	MetaStore.path = META_PATH
	DirAccess.remove_absolute(ProjectSettings.globalize_path(META_PATH))
	await start_main(30104, ELITE_KNOBS)
	no_hit_stop()
	keyboard_device()
	await physics_frames(10)
	for chamber in drum.drum.chamber_count():
		if chamber != drum.drum.black_chamber() and drum.drum.module_at(chamber) == ModuleDb.NONE:
			var id := _augment_for([chamber] as Array[int])
			if id != &"":
				drum.install(chamber, id)
	check(_empty_chambers().is_empty(), "control: the drum full: %s empty" % [_empty_chambers()])
	# An elite creep beside the hero, stepped in, killed: its container where it fell.
	var inward := arena.global_position - player.global_position
	inward.y = 0.0
	inward = inward.normalized() if inward.length() > 0.5 else Vector3.FORWARD
	var elite := spawn(&"creep", player.global_position + inward * 2.0, false, true)
	var until := clock.now + 1.5
	while not elite.is_active() and clock.now < until:
		await physics_frames(1)
	kill(elite)
	await physics_frames(3)
	await clear_room(120.0)
	await physics_frames(5)
	var boxes := director.get_augment_pickups()
	check(not boxes.is_empty(), "control: the elite's container in the cleared room")
	if boxes.is_empty():
		await _end_elite()
		return true
	place_player(boxes[0].global_position + Vector3(0.6, 0.0, 0.0))
	await physics_frames(2)
	await press_key(KEY_E)
	await frames(3)
	check(overlay.cards.is_open(), "control: E by it - the cards up")
	if not overlay.cards.is_open():
		await _end_elite()
		return true
	await press_key(KEY_1)
	await frames(2)
	check(overlay.chambers.is_open(), "control: the circle up")
	var ringed: Array[int] = overlay.chambers.allowed() if overlay.chambers.is_open() else ([] as Array[int])
	check(not ringed.is_empty() and not ringed.has(drum.drum.black_chamber()), "§8б.9 a full drum: the circle rings chambers, not the cursed one: %s" % [ringed])
	if ringed.is_empty():
		await _end_elite()
		return true
	var taken := overlay.chambers.augment()
	var scrap := int(director.run.scrap)
	var chamber := ringed[0]
	await press_key(NUMBER_KEYS[chamber])
	if await _back_in_play("the elite's container"):
		check_eq(drum.drum.module_at(chamber), taken, "§8б.9 «%s» in chamber %d" % [taken, chamber + 1])
		check(int(director.run.scrap) > scrap, "§8б.9 the replaced one to scrap (%d -> %d)" % [scrap, int(director.run.scrap)])
	await _end_elite()
	return true


func _end_elite() -> void:
	await finish()
	MetaStore.path = ""
	DirAccess.remove_absolute(ProjectSettings.globalize_path(META_PATH))


## Tier 1 walked till its event room (`id` set ahead), the seeds from `first_seed` in turn (as
## test_qa_residents21): true in it, the resident there.
func _to_the_event(first_seed: int, id: StringName) -> bool:
	for attempt in 6:
		await start_main(first_seed + attempt, KNOBS)
		no_hit_stop()
		keyboard_device()
		director.next_event = id
		for room in 9:
			await physics_frames(3)
			if StringName(director.room_info().get("type", &"")) == &"event":
				var until := clock.now + 2.0
				while director.resident() == null and clock.now < until:
					await physics_frames(1)
				return director.resident() != null
			await clear_room(60.0)
			await physics_frames(5)
			await _take_offers()
			var kind := &""
			for k: StringName in [Door.KIND_FIGHT, Door.KIND_NEXT, Door.KIND_STAIRS, Door.KIND_FLATS, Door.KIND_VENT, Door.KIND_REST]:
				if door_of(k) != null:
					kind = k
					break
			if kind == &"" or not await walk_through(kind):
				break
		await finish()
	return false


## The walk's rewards (§8б.13: an upgrade after every second fighting room) taken by the keys: the
## first card, and a chamber the circle rings if one is asked for.
func _take_offers() -> void:
	for step in 8:
		await frames(2)
		if overlay.cards.is_open():
			await press_key(KEY_1)
		elif overlay.chambers.is_open() and not overlay.chambers.allowed().is_empty():
			await press_key(NUMBER_KEYS[overlay.chambers.allowed()[0]])
		else:
			return


## E by the resident and E through his lines till the deals are up, then the row `id` by the
## keys (S down to it, E): true when it was taken (the deals' screen shut).
func _deal(id: StringName) -> bool:
	var who := director.resident()
	# Beside him within his reach (1.9 m), on a spot his body is in nothing (not his thing, a wall
	# or a prop) and 1 m off his thing - as a player walks up to him.
	var thing := who.thing_node()
	var spot := Vector3.INF
	for ring: float in [1.3, 1.6, 1.0]:
		for step in 12:
			var angle := TAU * float(step) / 12.0
			var at := who.global_position + Vector3(cos(angle), 0.0, sin(angle)) * ring
			at.y = player.global_position.y
			if spot == Vector3.INF and not player.body_blocked_at(at) and (thing == null or flat_distance(at, thing.global_position) >= 1.0):
				spot = at
	check(spot != Vector3.INF, "control: a free spot within reach of the resident")
	if spot == Vector3.INF:
		return false
	place_player(spot)
	aim_at(who.global_position)
	await game_seconds(0.2)
	for press in 30:
		if overlay.event_choice.is_open():
			break
		await press_key(KEY_E)
		if not tree.paused:
			await game_seconds(0.2)
	check(overlay.event_choice.is_open(), "control: E by the resident and through his lines - the deals up")
	if not overlay.event_choice.is_open():
		return false
	var button := overlay.event_choice.row(id)
	check(button != null and not button.disabled, "control: the row «%s» there and on" % id)
	if button == null or button.disabled:
		return false
	for step in 6:
		if overlay.event_choice.get_viewport().gui_get_focus_owner() == button:
			break
		await press_key(KEY_S)
	check(overlay.event_choice.get_viewport().gui_get_focus_owner() == button, "control: S down to the row «%s»" % id)
	await press_key(KEY_E)
	await frames(2)
	check(not overlay.event_choice.is_open(), "control: the row «%s» taken by E" % id)
	return not overlay.event_choice.is_open()


## The rule after the last key of a choice: the tree running and no screen up within
## UNPAUSE_FRAMES, the director out of its choice; the hero's control within CONTROL_SEC with no
## key, and a move key moving him. True when the game ran again.
func _back_in_play(what: String) -> bool:
	var ran := false
	for frame in UNPAUSE_FRAMES:
		await physics_frames(1)
		if not tree.paused and _screens_up().is_empty():
			ran = true
			break
	check(ran, "30.1 (%s) the game runs again within %d frames of the last key: paused %s, screens up %s, state %s" % [what, UNPAUSE_FRAMES, tree.paused, _screens_up(), director.state])
	if not ran:
		return false
	check(director.state != RunDirector.State.CHOOSE, "30.1 (%s) the director out of its choice (state %s)" % [what, director.state])
	var until := clock.now + CONTROL_SEC
	while not bool(player.get(&"control_enabled")) and clock.now < until:
		await physics_frames(1)
	check(bool(player.get(&"control_enabled")), "30.1 (%s) the hero's control back within %.1f s, no key pressed" % [what, CONTROL_SEC])
	# A move key moves him: away from the resident first, then the others (a wall or a thing may
	# stand one way).
	var who := director.resident()
	var away := player.global_position - who.global_position if who != null else Vector3.LEFT
	var tried: Array[StringName] = [move_action(away)]
	for action: StringName in MOVES:
		if not tried.has(action):
			tried.append(action)
	var best := 0.0
	var moves := PackedStringArray()
	for action in tried:
		var from := player.global_position
		hold(action)
		await game_seconds(0.6)
		release(action)
		await physics_frames(2)
		var moved := Vector2(player.global_position.x - from.x, player.global_position.z - from.z).length()
		moves.append("%s %.2f" % [action, moved])
		best = maxf(best, moved)
		if moved >= MOVED_MIN:
			break
	check(best >= MOVED_MIN, "30.1 (%s) back in play: a move key moves him at least %.1f m: %s; %s" % [what, MOVED_MIN, moves, _hero_state()])
	return true


## What may hold the hero (for a failed move).
func _hero_state() -> String:
	var parts := PackedStringArray()
	parts.append("control %s" % player.get(&"control_enabled"))
	parts.append("at (%.2f, %.2f, %.2f)" % [player.global_position.x, player.global_position.y, player.global_position.z])
	parts.append("velocity %s" % player.velocity)
	parts.append("floor %s" % player.is_on_floor())
	parts.append("processing %s/%s" % [player.can_process(), player.is_physics_processing()])
	parts.append("time_scale %.2f" % Engine.time_scale)
	parts.append("paused %s, state %s, talk %s" % [tree.paused, director.state, director.resident_talk() != null])
	parts.append("has_control %s" % player.has_control())
	for name: StringName in [&"_held_by", &"_launching", &"_lunge_left", &"_seated", &"_stun_left", &"_dashing", &"speed_scale"]:
		parts.append("%s %s" % [name, player.get(name)])
	parts.append("drum %s" % [drum.drum.module_ids()])
	return ", ".join(parts)


## The screens of a choice still up (their names).
func _screens_up() -> PackedStringArray:
	var out := PackedStringArray()
	for screen: Control in [overlay.event_choice, overlay.cards, overlay.chambers, overlay.reorder]:
		if screen != null and screen.call(&"is_open"):
			out.append(screen.name)
	return out


## The cards' extra answer («В ЛОМ») on screen.
func _scrap_shown() -> bool:
	var extra: Button = overlay.cards.extra_button()
	return extra != null and extra.is_visible_in_tree()


## The drum's empty chambers (0-based), the cursed one not.
func _empty_chambers() -> Array[int]:
	var out: Array[int] = []
	for chamber in drum.drum.chamber_count():
		if chamber != drum.drum.black_chamber() and drum.drum.module_at(chamber) == ModuleDb.NONE:
			out.append(chamber)
	return out


## An augmentation (an active one) the drum has not got that may go into `empties`' first.
func _augment_for(empties: Array[int]) -> StringName:
	if empties.is_empty():
		return &""
	var held := drum.drum.module_ids()
	for id in ModuleDb.augment_actives():
		if not held.has(id) and not ModuleDb.is_trophy(id) and drum.can_install(empties[0], id):
			return id
	return &""
