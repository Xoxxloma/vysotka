## Acceptance, rules §8ш.2-3, §8ш.6, §8б.7, §8б.9: after a swap taken at an event (the storekeeper, the radio, the
## off-shift, the elite's container) - played by the keys - the game unpauses within UNPAUSE_FRAMES with no screen
## up, and the hero has control within CONTROL_SEC; the exchange rings only chambers holding an augmentation.
extends "res://tests/qa/qa_base.gd"

const EVENT_OFFER := preload("res://run/director/event_offer.gd")

const UNPAUSE_FRAMES := 5
const CONTROL_SEC := 5.0
const MOVED_MIN := 0.5
const PLACE_KEYS := preload("res://tests/stubs/place_keys.gd")
const REORDER_OFFER := preload("res://run/director/reorder_offer.gd")
## The drum of the rewards (§8б.2): the wave, five empty. The walk takes the
## upgrades offered.
const KNOBS := {
	&"tier/event_rooms": 1.0, &"wave/spawn_telegraph": 0.0, 
	&"creep/damage": 0.0, &"shooter/rivet_damage": 0.0, &"brute/damage": 0.0, &"player/max_hp": 200.0,
}
## As test_qa_augments' QUIET: the rewards on (the elite's container).
const ELITE_KNOBS := {
	&"creep/damage": 0.0, &"brute/damage": 0.0, &"shooter/rivet_damage": 0.0, &"shooter/bottle_damage": 0.0,
	&"wave/spawn_telegraph": 0.0, &"env/count_max": 0.0, &"player/max_hp": 1000.0,
}
## The elite's case writes scrap: its own meta file (qa_base.qa_meta_path).
var META_PATH: String = qa_meta_path("event_swaps30")


## The storekeeper (§8ш.3): the exchange by the keys, the game running after it.
func test_the_storekeeper_s_exchange_leaves_the_game_running() -> bool:
	check(await _to_the_event(30101, ResidentEvents.STOREKEEPER), "control: the storekeeper's event room")
	if director.resident() == null:
		await finish()
		return true
	# The drum: an augmentation in a chamber, an empty chamber left beside it.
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
	check((overlay.screen(&"cards") as CardChoiceScreen).is_open(), "control: the exchange's cards up")
	if not (overlay.screen(&"cards") as CardChoiceScreen).is_open():
		await finish()
		return true
	check_eq((overlay.screen(&"cards") as CardChoiceScreen).cards().size(), 3, "§8ш.3 the exchange: a choice of 3 new ones")
	check(not _scrap_shown(), "30.1 (the lead, game-developer's next) the exchange's cards: no «В ЛОМ» (it was a free scrap)")
	var taken := StringName((overlay.screen(&"cards") as CardChoiceScreen).cards()[0]["id"])
	await press_key(KEY_1)
	await frames(2)
	check((overlay.screen(&"chamber") as ChamberChoiceScreen).is_open(), "control: the circle up for «%s»" % taken)
	var ringed: Array[int] = (overlay.screen(&"chamber") as ChamberChoiceScreen).allowed() if (overlay.screen(&"chamber") as ChamberChoiceScreen).is_open() else ([] as Array[int])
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
	# The press: an empty chamber when the circle rings one (a freeze once), else the first.
	var chamber := ringed[0]
	for each in ringed:
		if drum.drum.module_at(each) == ModuleDb.NONE:
			chamber = each
			break
	var given_up := drum.drum.module_at(chamber)
	await press_key(PLACE_KEYS.of(drum.drum, chamber))
	if await _back_in_play("the storekeeper"):
		check_eq(drum.drum.module_at(chamber), taken, "§8ш.3 the new one in the chamber given up (%d)" % (chamber + 1))
		check(given_up != ModuleDb.NONE and not drum.drum.module_ids().has(given_up), "§8ш.3 «%s» given up, gone from the drum" % given_up)
		for each in left_empty:
			check_eq(drum.drum.module_at(each), ModuleDb.NONE, "§8ш.3 the empty chamber %d stays empty" % (each + 1))
	await finish()
	return true


## The storekeeper's cards left by Esc (PENDING till its marker): nothing taken, no scrap, the drum as
## it was, the game running.
func test_the_storekeeper_s_cards_left_by_esc() -> bool:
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
	check((overlay.screen(&"cards") as CardChoiceScreen).is_open(), "control: the exchange's cards up")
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
	check((overlay.screen(&"cards") as CardChoiceScreen).is_open(), "control: the wave's cards up")
	if not (overlay.screen(&"cards") as CardChoiceScreen).is_open():
		await finish()
		return true
	check_eq((overlay.screen(&"cards") as CardChoiceScreen).cards().size(), 2, "§8ш.6 the wave: a choice of 2 passives")
	var taken := StringName((overlay.screen(&"cards") as CardChoiceScreen).cards()[0]["id"])
	await press_key(KEY_1)
	await frames(2)
	check((overlay.screen(&"chamber") as ChamberChoiceScreen).is_open(), "control: the circle up for «%s»" % taken)
	var ringed: Array[int] = (overlay.screen(&"chamber") as ChamberChoiceScreen).allowed() if (overlay.screen(&"chamber") as ChamberChoiceScreen).is_open() else ([] as Array[int])
	check(not ringed.is_empty(), "control: the circle rings a chamber")
	if ringed.is_empty():
		await finish()
		return true
	var chamber := ringed[0]
	await press_key(PLACE_KEYS.of(drum.drum, chamber))
	if await _back_in_play("the radio"):
		check_eq(drum.drum.module_at(chamber), taken, "§8ш.6 the passive in chamber %d" % (chamber + 1))
	await finish()
	return true


## The off-shift's reorder (§8ш.3): two chambers traded by the keys, Esc, the game running.
func test_the_off_shift_s_reorder_leaves_the_game_running() -> bool:
	check(await _to_the_event(30103, ResidentEvents.OFF_SHIFT), "control: the off-shift's event room")
	# §8яяг.13: with the run's chamber alone there is nothing to reorder - a second that fires beside it.
	drum.install(2, &"stun")
	if director.resident() == null:
		await finish()
		return true
	if not await _deal(&"opt_1"):
		await finish()
		return true
	var reorder := _reorder()
	check(reorder.is_open(), "control: the reorder's circle up")
	if not reorder.is_open():
		await finish()
		return true
	# Two chambers holding different things (a trade of two empty ones shows nothing).
	var a := -1
	var b := -1
	for first in drum.drum.chamber_count():
		for second in range(first + 1, drum.drum.chamber_count()):
			if a < 0 and reorder.can_pick(first) and reorder.can_pick(second) and drum.drum.module_at(first) != drum.drum.module_at(second):
				a = first
				b = second
	check(a >= 0, "control: two chambers to trade")
	if a >= 0:
		var held_a := drum.drum.module_at(a)
		var held_b := drum.drum.module_at(b)
		await press_key(PLACE_KEYS.of(drum.drum, a))
		await press_key(PLACE_KEYS.of(drum.drum, b))
		check(drum.drum.module_at(a) == held_b and drum.drum.module_at(b) == held_a, "§8ш.3 chambers %d and %d traded by the keys" % [a + 1, b + 1])
	# Esc with no mark: the screen shut.
	await press_key(KEY_ESCAPE)
	await _back_in_play("the off-shift")
	await finish()
	return true


## The elite's container over a full drum (§8б.7, §8б.9): E by it in the cleared room, the card by 1,
## the circle rings any chamber but the cursed one, the chamber by its number - the replaced one to
## scrap, the game running.
func test_the_elite_s_container_over_a_full_drum_leaves_the_game_running() -> bool:
	MetaStore.path = META_PATH
	DirAccess.remove_absolute(ProjectSettings.globalize_path(META_PATH))
	await start_main(30104, ELITE_KNOBS)
	no_hit_stop()
	keyboard_device()
	await physics_frames(10)
	for chamber in drum.drum.chamber_count():
		if drum.drum.module_at(chamber) == ModuleDb.NONE:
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
	check((overlay.screen(&"cards") as CardChoiceScreen).is_open(), "control: E by it - the cards up")
	if not (overlay.screen(&"cards") as CardChoiceScreen).is_open():
		await _end_elite()
		return true
	# A card of a held one is its next level (no circle) - the first new one.
	var keys: Array[Key] = [KEY_1, KEY_2, KEY_3]
	var pick := 0
	var shown: Array = (overlay.screen(&"cards") as CardChoiceScreen).cards()
	for index in shown.size():
		if not drum.drum.module_ids().has(StringName(shown[index].get("id", &""))):
			pick = index
			break
	await press_key(keys[pick])
	await frames(2)
	check((overlay.screen(&"chamber") as ChamberChoiceScreen).is_open(), "control: the circle up")
	var ringed: Array[int] = (overlay.screen(&"chamber") as ChamberChoiceScreen).allowed() if (overlay.screen(&"chamber") as ChamberChoiceScreen).is_open() else ([] as Array[int])
	check_eq(ringed, PLACE_KEYS.places(drum.drum), "§8б.9, §8яяг.2 a full drum: the circle rings every place, never the run's own chamber: %s" % [ringed])
	if ringed.is_empty():
		await _end_elite()
		return true
	var taken := (overlay.screen(&"chamber") as ChamberChoiceScreen).augment()
	var scrap := int(director.run.scrap)
	var chamber := ringed[0]
	await press_key(PLACE_KEYS.of(drum.drum, chamber))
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
			if StringName(director.room_info().type) == &"event":
				var until := clock.now + 2.0
				while director.resident() == null and clock.now < until:
					await physics_frames(1)
				return director.resident() != null
			await clear_room(60.0)
			await physics_frames(5)
			await _take_offers()
			var kind := &""
			RunSteps.answer_finds(director)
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
		if (overlay.screen(&"cards") as CardChoiceScreen).is_open():
			await press_key(KEY_1)
		elif (overlay.screen(&"chamber") as ChamberChoiceScreen).is_open() and not (overlay.screen(&"chamber") as ChamberChoiceScreen).allowed().is_empty():
			await press_key(PLACE_KEYS.of(drum.drum, (overlay.screen(&"chamber") as ChamberChoiceScreen).allowed()[0]))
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
		if (overlay.screen(EVENT_OFFER.KIND) as EventChoiceScreen).is_open():
			break
		await press_key(KEY_E)
		if not tree.paused:
			await game_seconds(0.2)
	check((overlay.screen(EVENT_OFFER.KIND) as EventChoiceScreen).is_open(), "control: E by the resident and through his lines - the deals up")
	if not (overlay.screen(EVENT_OFFER.KIND) as EventChoiceScreen).is_open():
		return false
	var button := (overlay.screen(EVENT_OFFER.KIND) as EventChoiceScreen).row(id)
	check(button != null and not button.disabled, "control: the row «%s» there and on" % id)
	if button == null or button.disabled:
		return false
	for step in 6:
		if (overlay.screen(EVENT_OFFER.KIND) as EventChoiceScreen).get_viewport().gui_get_focus_owner() == button:
			break
		await press_key(KEY_S)
	check((overlay.screen(EVENT_OFFER.KIND) as EventChoiceScreen).get_viewport().gui_get_focus_owner() == button, "control: S down to the row «%s»" % id)
	await press_key(KEY_E)
	await frames(2)
	check(not (overlay.screen(EVENT_OFFER.KIND) as EventChoiceScreen).is_open(), "control: the row «%s» taken by E" % id)
	return not (overlay.screen(EVENT_OFFER.KIND) as EventChoiceScreen).is_open()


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
	parts.append("paused %s, state %s, talk %s" % [tree.paused, director.state, _resident_talk() != null])
	parts.append("has_control %s" % player.has_control())
	for name: StringName in [&"_held_by", &"_launching", &"_lunge_left", &"_seated", &"_stun_left", &"_dashing", &"speed_scale"]:
		parts.append("%s %s" % [name, player.get(name)])
	parts.append("drum %s" % [drum.drum.module_ids()])
	return ", ".join(parts)


## The drum's circle of «Перестановка» (the overlay's screen of the reorder's offer).
func _reorder() -> ChamberReorderScreen:
	return overlay.screen(REORDER_OFFER.KIND) as ChamberReorderScreen


## The screens of a choice still up (their names).
func _screens_up() -> PackedStringArray:
	var out := PackedStringArray()
	var deals := overlay.screen(EVENT_OFFER.KIND) as EventChoiceScreen
	if deals != null and deals.is_open():
		out.append(deals.name)
	if (overlay.screen(&"cards") as CardChoiceScreen) != null and (overlay.screen(&"cards") as CardChoiceScreen).is_open():
		out.append((overlay.screen(&"cards") as CardChoiceScreen).name)
	if (overlay.screen(&"chamber") as ChamberChoiceScreen) != null and (overlay.screen(&"chamber") as ChamberChoiceScreen).is_open():
		out.append((overlay.screen(&"chamber") as ChamberChoiceScreen).name)
	if _reorder() != null and _reorder().is_open():
		out.append(_reorder().name)
	return out


## The cards' extra answer («В ЛОМ») on screen.
func _scrap_shown() -> bool:
	var extra: Button = (overlay.screen(&"cards") as CardChoiceScreen).extra_button()
	return extra != null and extra.is_visible_in_tree()


## The drum's empty chambers (0-based; §8яу.1: no cursed one).
func _empty_chambers() -> Array[int]:
	var out: Array[int] = []
	for chamber in drum.drum.chamber_count():
		if drum.drum.module_at(chamber) == ModuleDb.NONE:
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


## The resident's talk going on (the stage's; null outside it).
func _resident_talk() -> ResidentTalk:
	var shows := STAGE_SHOWS.of(tree)
	return shows.resident_talk() if shows != null else null


## The run's calls for the stage played (the entrances, the resident's talk).
const STAGE_SHOWS := preload("res://story/stage_shows.gd")
