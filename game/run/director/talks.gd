## Talks and story: the basement and its three (§8з, §8и), the hall (§8н.7), the house's summary and plate (§8ц), the teacher's notes (§8ч), the engineer's start pick (§8у.13).
## RunDirector's part (task 32 T2): its state stays on the director till the next pass, hence `d.`.
extends Node

## Rules §8и.5 (R-83): the line of a purchase on the talk's panel - the
## engineer's module, the doctor's health («E — купить модуль · 60 лома»;
## spent, short, no more purchases).
const OFFER_MODULE := &"RUN_OFFER_MODULE"
const OFFER_SPENT := &"RUN_OFFER_SPENT"
const OFFER_SHORT := &"RUN_OFFER_SHORT"
const OFFER_NO_MORE := &"RUN_OFFER_NO_MORE"
## Rules §8л.5: the talk's line with the purchases of §8л: «улучшения · лом N».
const OFFER_META := &"RUN_OFFER_META"
const NOTE_FROM_WALL := 0.9
const NOTE_CLEAR := 0.5
## Rules §8ч.6: a note this far in from the door out (2-3 m); the stray thing's
## this far from the thing.
const NOTE_FROM_DOOR := 2.5
const NOTE_BY_THING := 0.8

var d: RunDirector


func _init(director: RunDirector) -> void:
	d = director
	name = "TalksPart"


## Rules §8ц.4: the house's answers told - the amber summary over the room for
## HOUSE_SUMMARY_SEC, the same lines first on the room's boards. None, nothing.
func _tell_house() -> void:
	d._house_told = true
	var lines := house_lines()
	if lines.is_empty():
		return
	# §8ц.8: on its plate - at the shelter's door; with no shelter, over room 1.
	if not d._house_plate_seen:
		d._house_plate_left = RunDirector.HOUSE_SUMMARY_SEC
	for board in d.get_tree().get_nodes_in_group(LedBoard.GROUP):
		if d._arena.is_ancestor_of(board) and board is LedBoard:
			var queue: Array[String] = (board as LedBoard).queue
			for index in range(lines.size() - 1, -1, -1):
				queue.push_front(lines[index])


## §8ц.2: the Trio's head the house remembers this run (her persona; &"" none).
func house_trio() -> StringName:
	if d.run == null:
		return &""
	for answer in d.run.house_answers:
		if answer["kind"] == HouseMemory.TRIO:
			return StringName(answer["head"])
	return &""


## §8ц.2: the Brigade's formation the house remembers this run (BREAK none).
func house_brigade() -> Brigade.Form:
	if d.run == null:
		return Brigade.Form.BREAK
	for answer in d.run.house_answers:
		if answer["kind"] == HouseMemory.BRIGADE:
			return Brigade.form_of(String(answer["form"]))
	return Brigade.Form.BREAK


## §8ц.3: the module the house guards against this run (&"" none).
func house_guard() -> StringName:
	if d.run == null:
		return &""
	for answer in d.run.house_answers:
		if answer["kind"] == HouseMemory.GUARD:
			return StringName(answer["module"])
	return &""


## §8ц.4: the summary's lines of the run's answers.
func house_lines() -> Array[String]:
	var out: Array[String] = []
	if d.run == null:
		return out
	for answer in d.run.house_answers:
		out.append(Strings.of(StringName(answer["line"])))
	return out


## §8ц.5: the run's answers for the record: [kind:what].
func house_answers() -> Array[String]:
	var out: Array[String] = []
	if d.run == null:
		return out
	for answer in d.run.house_answers:
		var what: Variant = answer.get("path", answer.get("module", answer.get("head", answer.get("form", ""))))
		out.append("%s:%s" % [answer["kind"], what])
	return out


## §8ц.8: the plate shown as the hero stands at the shelter's door (its
## «E — выйти» lit), or over room 1 with no shelter - HOUSE_SUMMARY_SEC.
## §8ц.8 (the critic's re-check): once lit it holds HOUSE_SUMMARY_SEC whatever
## happens - through the way out's dark and over room 1; in the shelter below the
## middle of the screen (at the top it lay on the door and its hint).
func _tick_house_plate(delta: float) -> void:
	if d.state == RunDirector.State.BASEMENT:
		var talk := d.basement_talk()
		if talk != null and talk.is_exit_hinted() and not house_lines().is_empty():
			d._house_plate_seen = true
			d._house_plate_left = RunDirector.HOUSE_SUMMARY_SEC
	var want := d._house_plate_left > 0.0
	d._house_plate_left = maxf(d._house_plate_left - delta, 0.0)
	var lines: Array[String] = house_lines() if want else ([] as Array[String])
	var on := not lines.is_empty()
	var low := d.state == RunDirector.State.BASEMENT
	if on != d._house_plate_on or (on and low != d._house_plate_low):
		d._house_plate_on = on
		d._house_plate_low = low
		d.house_plate.emit(lines, low)


## §8ц.7-8: the path the house answered on this tier (&"" none, or shut already).
func _house_path_due() -> StringName:
	if d.run == null or d.run.tier == null or d.run.house_closed.has(d.run.level):
		return &""
	for answer in d.run.house_answers:
		if answer["kind"] == HouseMemory.PATH and int(answer["tier"]) == d.run.level:
			return StringName(answer["path"])
	return &""


## §8ц.7-8: the tier's first fork answers the favourite path, once a tier: with
## three doors its door is locked («ЛЕСТНИЦА: НА ПРОФИЛАКТИКЕ»); with two both
## went to the other paths (fork_paths); not offered at all, the same - and the
## room's boards say «… ЗАКРЫТА НА ПРОФИЛАКТИКУ» each time: the choice stays, the
## answer seen.
func _close_favourite(doors: Array[Door], kinds: Array[StringName]) -> void:
	var path := _house_path_due()
	if path == &"":
		return
	d.run.house_closed[d.run.level] = true
	var index := kinds.find(path)
	if index >= 0 and index < doors.size():
		doors[index].lock(path, HouseMemory.closed_sign(path, d.run.level))
	var line := Strings.of(HouseMemory.path_line(path, d.run.level))
	for board in d.get_tree().get_nodes_in_group(LedBoard.GROUP):
		if d._arena.is_ancestor_of(board) and board is LedBoard:
			(board as LedBoard).queue.push_front(line)


## The basement: no fight, no waves; the hero at its spawn, its one door to the
## tier's first room - shut, E at it leads up (§8к.5, task 16: BasementExit); the
## three in it (§8и), the purchases before the climb (§8в.16в) in a talk to the
## engineer (the module) and the doctor (the health). Not a room of the tier: no
## room_started, no record of the run's log.
func _start_basement() -> void:
	if d._waves != null:
		d._waves.stop()
	d.get_tree().paused = false
	d.run.room = 0
	d._arena.build(RoomTemplates.make(RoomTemplates.BASEMENT))
	# Plan 26, А7: the enemies' kinds warmed here while the hero stands, not in
	# the first fight room's build; task 27, §8: under a covered start, one a frame in the dark.
	d._cover_waits_warm = d._fade != null and d._fade.is_covering()
	d._warm_in_shelter.call_deferred()
	if d._player.has_method(&"teleport"):
		# Rules §8н.8 (task 20; the author, 82c55c8): with the story he comes to in
		# the doctor's chair - every return and the first start; before it as before.
		if d.story_on() and d._player.has_method(&"sit"):
			d._player.call(&"teleport", d._arena.to_global(Vector3(Basement.HERO_STAND.x, 0.0, Basement.HERO_STAND.y)))
			d._player.call(&"sit", d._arena.to_global(Vector3(Basement.HERO_SEAT.x, 0.0, Basement.HERO_SEAT.y)))
		else:
			d._player.call(&"teleport", d._arena.get_player_spawn())
	else:
		d._player.global_position = d._arena.get_player_spawn()
	d._room_info = {
		"type": RunDirector.BASEMENT, "room": 0, "level": d.run.level, "tier_room": 0,
		"tier_rooms": d.run.tier.size(), "template": RoomTemplates.BASEMENT, "mirrored": false,
		"path": d.run.path, "fight": false, "waves": 0,
	}
	d._set_state(RunDirector.State.BASEMENT)
	for door in d._arena.get_doors():
		# §8к.5: the way up, shut - no walk into it takes the hero; E does
		# (BasementTalk). Over it nothing (§8з.1), not even the door's sign.
		door.kind = Door.KIND_NEXT
		door.close()
	_place_allies()
	d._update_drum()


## Rules §8н.7 (task 19): the hall - a new game's first run between the shelter
## and room 1 (story/hall_always 1: every run). No fight, no waves; the camera
## and the interface as in the shelter, «Холл»; its board over the way on runs
## the goal line (HallBoard); the way on, a door as a fight room's, opens once
## the line has passed once - at once when it was read in a run before.
func _start_hall() -> void:
	if d._waves != null:
		d._waves.stop()
	d.get_tree().paused = false
	d.run.room = 0
	d._arena.build(RoomTemplates.make(RoomTemplates.LOBBY))
	if d._player.has_method(&"teleport"):
		d._player.call(&"teleport", d._arena.get_player_spawn())
	else:
		d._player.global_position = d._arena.get_player_spawn()
	d._room_info = {
		"type": RunDirector.HALL, "room": 0, "level": d.run.level, "tier_room": 0,
		"tier_rooms": d.run.tier.size() if d.run.tier != null else 0, "template": RoomTemplates.LOBBY,
		"mirrored": false, "path": d.run.path, "fight": false, "waves": 0,
	}
	d._set_state(RunDirector.State.HALL)
	for door in d._arena.get_doors():
		door.kind = Door.KIND_NEXT
		door.close()
		if not door.entered.is_connected(d._on_door_entered):
			door.entered.connect(d._on_door_entered)
	var board := hall_board()
	if board == null or not d._first_run:
		_open_hall()
	else:
		board.goal_passed.connect(d._open_hall, CONNECT_ONE_SHOT)
	d._update_drum()


## Rules §8н.7, 15б: the hall's board (HallBoard); null outside the hall.
func hall_board() -> HallBoard:
	if d.state != RunDirector.State.HALL or d._arena == null:
		return null
	for node in d._arena.find_children("HallBoard", "", true, false):
		if node is HallBoard and not node.is_queued_for_deletion():
			return node as HallBoard
	return null


func _open_hall() -> void:
	if d.state != RunDirector.State.HALL:
		return
	for door in d._arena.get_doors():
		door.open(Door.KIND_NEXT, Strings.of(RunDirector.LABEL_NEXT))


## The three in the basement (rules §8и): the teacher, the engineer, the doctor.
func get_allies() -> Array[BasementAlly]:
	var out: Array[BasementAlly] = []
	for ally in d._allies:
		if is_instance_valid(ally):
			out.append(ally)
	return out


## The shelter's way out by E (rules §8к.5); null outside it.
func basement_exit() -> BasementExit:
	var talk := d.basement_talk()
	return talk.exit() if talk != null else null


## The ally the hero talks to now; null outside a talk.
func talking_ally() -> BasementAlly:
	var talk := d.basement_talk()
	return talk.talking_ally() if talk != null else null


## The line of `ally`'s purchase on the talk's panel, the key of the device in it.
func talk_offer(ally: BasementAlly) -> String:
	var talk := d.basement_talk()
	return talk.offer_text(ally) if talk != null else ally.offer_text()


func _place_allies() -> void:
	_drop_allies()
	# Rules §8н.7, 9: a new game's shelter is empty till the first return - the
	# same things and light, no three, no talk, no purchase; its way out by E.
	if d.three_in_shelter():
		for place: Array in Basement.ALLIES:
			var ally := BasementAlly.make(place[0], place[1], place[2], place[3])
			d._arena.add_child(ally)
			d._allies.append(ally)
	d._talk = BasementTalk.new()
	d._talk.name = "BasementTalk"
	d._arena.add_child(d._talk)
	# §8к.5: the way out by E, at the basement's one door.
	var way_out: BasementExit = null
	var doors := d._arena.get_doors()
	if not doors.is_empty():
		way_out = BasementExit.make(doors[0])
		doors[0].add_child(way_out)
	d._talk.setup(get_allies(), way_out)
	d._talk.talk_changed.connect(d._on_talk_changed)
	d._talk.bark_changed.connect(d.bark_changed.emit)
	# Task 27 §2: with the story, the three speak as he comes back (ShelterTalks).
	if d.story_on() and not d._allies.is_empty():
		d._talk.begin_entry()
	d._talk.buy_asked.connect(d._on_buy_asked)
	d._talk.exit_asked.connect(d._on_exit_asked)
	_refresh_offers()


## Rules §8и.5: what the engineer and the doctor sell - the price, spent, short,
## no more; the engineer the module only with a drum; the teacher nothing.
## Rules §8л.5 (`meta/perks` 1): «E — улучшения · лом N» at each of the three
## (the teacher's «E — тетрадь · лом N», §8ч.3 «· новое K» with the archive's
## unread), E opens the screen.
func _refresh_offers() -> void:
	if MetaPerks.is_on():
		for ally in get_allies():
			var line := Strings.of(OFFER_META) % [MetaPerks.TALK_LINE.get(ally.who, ""), MetaStore.scrap()]
			# Rules §8ч.3: the teacher's - «E — тетрадь · лом N · новое K».
			if ally.who == BasementAlly.TEACHER and not Archive.new_line().is_empty():
				line += " · " + Archive.new_line()
			ally.set_offer(line, true, true)
		var screen_talk := d.basement_talk()
		if screen_talk != null:
			screen_talk.refresh()
		return
	for ally in get_allies():
		var key := &""
		var line := ""
		if ally.who == BasementAlly.ENGINEER and d.has_drum():
			key = &"meta/module_price"
			line = Strings.of(OFFER_MODULE) % d._price(key)
		elif ally.who == BasementAlly.DOCTOR:
			key = &"meta/hp_price"
			line = Strings.of(RunDirector.OFFER_HP) % [roundi(TierRewards.tuned(&"meta/hp_bonus")), d._price(key)]
		if key.is_empty():
			ally.set_offer("", false)
			continue
		var thing := _capitalized(line.get_slice(" ·", 0))
		if d._climb_bought.has(RunDirector.CLIMB_THINGS[key]):
			ally.set_offer(Strings.of(OFFER_SPENT) % thing, false)
		elif d.climb_purchases_left() <= 0:
			ally.set_offer(Strings.of(OFFER_NO_MORE) % thing, false)
		elif MetaStore.scrap() < d._price(key):
			ally.set_offer(Strings.of(OFFER_SHORT) % _capitalized(line), false)
		else:
			ally.set_offer(line, true)
	var talk := d.basement_talk()
	if talk != null:
		talk.refresh()


static func _capitalized(text: String) -> String:
	return text.left(1).to_upper() + text.substr(1)


## E in a talk (§8и.5, R-83): the doctor's health - the talk goes on, its line
## changes; the engineer's module - its install screen, the talk ends.
func _on_buy_asked(ally: BasementAlly) -> void:
	if d.state != RunDirector.State.BASEMENT:
		return
	if MetaPerks.is_on():
		# Rules §8л.5: the screen of the three (game-developer2's); the talk goes on.
		d.ally_screen_asked.emit(ally.who)
		return
	if ally.who == BasementAlly.ENGINEER:
		if d._purchases_part._can_buy(&"meta/module_price") and d.has_drum():
			d._talk.end_talk()
			d.buy_module()
	elif ally.who == BasementAlly.DOCTOR:
		d.buy_hp()
	_refresh_offers()


## §8к.5: E at the shelter's door - out of it as through a door (_on_door_entered).
## Rules §8с.2: E at the stairs' far flight - up to tier 2's room 1.
func _on_exit_asked() -> void:
	if d.state == RunDirector.State.BASEMENT:
		d._on_door_entered(Door.KIND_NEXT)
	elif d.state == RunDirector.State.CLEARED and d.on_stairs():
		_drop_allies()
		d._on_door_entered(Door.KIND_NEXT)


func _drop_allies() -> void:
	var talk := d.basement_talk()
	if talk != null:
		talk.end_talk()
		var way_out := talk.exit()
		if way_out != null:
			way_out.queue_free()
		talk.queue_free()
	d._talk = null
	for ally in d._allies:
		if is_instance_valid(ally):
			ally.queue_free()
	d._allies.clear()


## Its choice: the run's pool of actives as the meta gives it (never the cursed
## one), «Импульс Гарина» first; none the drum holds already.
func start_pick_pool() -> Array[StringName]:
	var out: Array[StringName] = [RunDirector.IMPULSE]
	var held: Array[StringName] = d._drum.drum.module_ids() if d._drum != null else ([] as Array[StringName])
	for id in MetaPerks.augment_pool():
		if not out.has(id) and not held.has(id):
			out.append(id)
	return out


func _offer_start_pick(door: StringName) -> void:
	d._start_picked = true
	d._start_pick_open = true
	d._start_pick_door = door
	d._set_state(RunDirector.State.INSTALL)
	d.module_choice_offered.emit(start_pick_pool())


## The chosen module in place of «Импульс Гарина» (its chamber; the first module
## chamber without it) - «Импульс» itself or none (Esc, scrap): as it was; then
## out of the shelter by the door it waited at.
func _take_start_pick(module_id: StringName) -> bool:
	if not d._start_pick_open:
		return false
	d._start_pick_open = false
	if module_id != &"" and module_id != RunDirector.IMPULSE and start_pick_pool().has(module_id):
		var chamber := _impulse_chamber()
		if chamber >= 0 and d._drum.drum.replace_start(chamber, module_id):
			d._drum.psychosis.fit(d._drum.drum.module_ids())
			Events.drum_changed.emit()
	d._set_state(RunDirector.State.BASEMENT)
	d._on_door_entered(d._start_pick_door)
	return true


func _impulse_chamber() -> int:
	var first := -1
	for chamber in d._drum.drum.chamber_count():
		if d._drum.drum.module_at(chamber) == RunDirector.IMPULSE:
			return chamber
		if first < 0 and chamber != d._drum.drum.black_chamber():
			first = chamber
	return first


## Rules §8ч.1 (task 21, idea 9): a cleared fight room of a tier leaves a note
## with notes/chance, NOTES_MAX a run (the boss's and the event's rooms never
## come here); which: Archive.next_note - the tier's, the real ones after
## breakthrough 2 by psychosis (§8ч.6). Where: on the way out (_note_spot).
func _maybe_drop_note() -> void:
	if d._arena == null or d._arena.layout == null or d.run == null or d._notes_dropped >= RunDirector.NOTES_MAX:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([d.run.run_seed, &"note", d.run.level, d.run.room])
	if rng.randf() >= d._tuned(&"notes/chance"):
		return
	var psychosis := d._drum.psychosis.total(d._drum.drum.module_ids()) if d._drum != null else 0.0
	var note := Archive.next_note(d.run.level, rng, false, psychosis)
	if note <= 0:
		return
	_lay_note(note, d._arena.to_global(_note_spot(rng)))
	d._notes_dropped += 1


## Rules §8ш.3 with §8ч.6: the stray thing touched - a note from reality at
## once, on the floor by the thing (toward the hero), whatever the run's notes.
func _drop_reality_note() -> void:
	if d._arena == null or d.run == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([d.run.run_seed, &"reality_note", d.run.level, d.run.room])
	var at := d._player.global_position if is_instance_valid(d._player) else d._arena.global_position
	if d._resident != null and is_instance_valid(d._resident):
		var thing := d._resident.global_position
		var toward := Enemy.flat(at - thing)
		at = thing + (toward.normalized() * NOTE_BY_THING if toward.length() > 0.1 else Vector3(0.0, 0.0, NOTE_BY_THING))
	if d._arena.nav != null:
		var open := d._arena.nav.nearest_open(Vector2(at.x, at.z))
		at = Vector3(open.x, 0.0, open.y)
	_lay_note(Archive.real_note(rng), Vector3(at.x, 0.0, at.z))


## Note `note` on the floor at `at` (global): picked up with E (_on_note_taken).
func _lay_note(note: int, at: Vector3) -> void:
	var pickup := NotePickup.new()
	pickup.name = "Note"
	pickup.note = note
	d._arena.add_child(pickup)
	pickup.global_position = at
	pickup.taken.connect(d._on_note_taken)
	d.note_dropped.emit(note)


## Rules §8ч.6 (the critic's play review): on the way out - NOTE_FROM_DOOR in
## from the door the hero leaves by (one of a fork's), on free floor; failing
## that, by a wall (NOTE_FROM_WALL in), the room's middle at the last.
func _note_spot(rng: RandomNumberGenerator) -> Vector3:
	var layout := d._arena.layout
	var doors := d._doors_part._exit_doors()
	if not doors.is_empty():
		var door := doors[rng.randi_range(0, doors.size() - 1)]
		var mouth := d._arena.to_local(door.get_entry_point())
		var inward := Vector2(-mouth.x, -mouth.z)
		inward = inward.normalized() if inward.length() > 0.1 else Vector2.DOWN
		var across := Vector2(-inward.y, inward.x)
		for reach: float in [NOTE_FROM_DOOR, NOTE_FROM_DOOR - 0.5, NOTE_FROM_DOOR + 0.5]:
			for aside: float in [0.0, 0.7, -0.7, 1.4, -1.4]:
				var at := Vector2(mouth.x, mouth.z) + inward * reach + across * aside
				if layout.is_free(at, NOTE_CLEAR) and not layout.on_machine(at, RunDirector.MACHINE_CLEAR):
					return Vector3(at.x, 0.0, at.y)
	var bounds := layout.bounds().grow(-NOTE_FROM_WALL)
	for attempt in 24:
		var along := rng.randf()
		var at: Vector2
		match rng.randi_range(0, 3):
			0:
				at = Vector2(lerpf(bounds.position.x, bounds.end.x, along), bounds.position.y)
			1:
				at = Vector2(lerpf(bounds.position.x, bounds.end.x, along), bounds.end.y)
			2:
				at = Vector2(bounds.position.x, lerpf(bounds.position.y, bounds.end.y, along))
			_:
				at = Vector2(bounds.end.x, lerpf(bounds.position.y, bounds.end.y, along))
		if layout.is_free(at, NOTE_CLEAR):
			return Vector3(at.x, 0.0, at.y)
	return Vector3(layout.player_spawn.x, 0.0, layout.player_spawn.y)


## A note picked up: in the archive (unread), «Записка: <title>» for 2 s.
func _on_note_taken(pickup: NotePickup) -> void:
	if not is_instance_valid(pickup):
		return
	Archive.find_note(pickup.note)
	var banner := d.get_tree().get_first_node_in_group(TaskBanner.GROUP) as TaskBanner
	if banner != null:
		banner.show_text(tr(Archive.NOTE_PICKED) % Archive.note_title(pickup.note))
	d.note_picked.emit(pickup.note)
	pickup.queue_free()
