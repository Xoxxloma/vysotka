## Talks and story: the basement and its three (§8з, §8и), the hall (§8н.7), the house's summary and plate (§8ц), the teacher's notes (§8ч), the engineer's start pick (§8у.13).
## A service of the run (docs/engineering.md §14 П1, П6): the three, the house's plate, the start's pick and the
## notes its own state; it sees its port (TalksPort), names no director and no neighbour, and tells the run by its
## signals. No class_name: preload("res://run/director/talks.gd").
extends Node

## Rules §8ц.8: the house's plate shown or gone (the director's house_plate).
signal house_plate(lines: Array[String], low: bool)
## Rules §8и.3: the talk's ally and a bark of the three (the director's talk_changed, bark_changed).
signal talk_changed(ally: BasementAlly)
signal bark_changed(who: StringName, text: StringName)
## Rules §8ч: a note laid (the director's note_dropped).
signal note_dropped(note: int)
## A choice offered (П11: the director's offer_due) - the screen of one of the three (§8л.5), a note picked up (§8ч.1),
## the start's pick (§8у.13).
signal offer_due(offer: Offer)

const TalksPort := preload("res://run/director/talks_port.gd")
const ALLY_OFFER := preload("res://run/director/ally_offer.gd")
const NOTE_OFFER := preload("res://run/director/note_offer.gd")
const INSTALL_OFFER := preload("res://run/director/install_offer.gd")
const ALARM_WORDS := preload("res://run/alarm_words.gd")
const META_PRESETS := preload("res://run/meta_presets.gd")
const LIVE := TalksPort.LIVE

## Rules §8л.5: the talk's line with the purchases of §8л: «улучшения · лом N».
const OFFER_META := &"RUN_OFFER_META"
## Rules §8у.13: the module «Стартовый выбор» stands for («Импульс Гарина»).
const IMPULSE := &"wave"
## Rules §8ц.4: the house's summary stands this long (§8ц.8: a run with no
## shelter, over its room 1; at the shelter's door, while he stands there).
const HOUSE_SUMMARY_SEC := 6.0
## Rules §8ч.1: the notes a run leaves at most; a note this far in from its wall, its floor free this wide round it.
const NOTES_MAX := 2
const NOTE_FROM_WALL := 0.9
const NOTE_CLEAR := 0.5
## Rules §8ч.6: a note this far in from the door out (2-3 m); the stray thing's
## this far from the thing.
const NOTE_FROM_DOOR := 2.5
const NOTE_BY_THING := 0.8

var port: TalksPort
## Rules §8и: the three in the basement.
var allies: Array[BasementAlly] = []
## Rules §8ц.4: the house's answers told this run; §8ц.8: its plate on now, its time left over room 1,
## shown at the shelter's door this run.
var house_told: bool = false
var house_plate_on: bool = false
var house_plate_low: bool = false
var house_plate_left: float = 0.0
var house_plate_seen: bool = false
## §8яю.2: a level lost, told now; the levels of the run ahead; the seconds both have stood in the shelter; the change
## the beaten boss made, for the plate after his words ("" none).
var _plate_fallen: Array[String] = []
var _plate_levels: Array[String] = []
var _plate_read: float = 0.0
var _plate_change: String = ""
var _at_door: bool = false
## Rules §8у.13: «Стартовый выбор» - its choice open at the shelter's door, made this run, the door it waits at.
var start_pick_open: bool = false
var start_picked: bool = false
var start_pick_door: StringName = &""
## Its offer while open (null none): closed as the choice is made, whoever made it.
var _pick_offer: INSTALL_OFFER
## Rules §8ч.1: the notes left this run (NOTES_MAX at most).
var notes_dropped: int = 0
## The covered start waits for the shelter's warm-up (every kind in the dark, one a frame).
var cover_waits_warm: bool = false
## Rules §8и.3: the talk in the basement (the stairs' way up: the talk with nobody).
var _talk: BasementTalk
## §8л.5: the screen of one of the three up now (its offer, null while none): the meta changed, its page anew.
var _ally_offer: ALLY_OFFER


func _init(p_port: TalksPort) -> void:
	port = p_port
	name = "TalksPart"
	Events.meta_changed.connect(_on_meta_changed)
	port.live.alarm_changed.connect(_on_alarm_changed)
	port.live.room_started.connect(_drop_change.unbind(1))


## A new run: no notes left, the house not told, its plate not seen, the start's pick not made.
func new_run() -> void:
	notes_dropped = 0
	house_told = false
	house_plate_left = 0.0
	house_plate_seen = false
	_plate_fallen = []
	_plate_levels = []
	_plate_read = 0.0
	_plate_change = ""
	_at_door = false
	start_pick_open = false
	start_picked = false


## Rules §8ц.4: the house's answers told - the amber summary over the room for
## HOUSE_SUMMARY_SEC, the same lines first on the room's boards. None, nothing.
func tell_house() -> void:
	house_told = true
	# §8ц.8: on its plate - at the shelter's door; with no shelter, over room 1.
	if not house_plate_seen:
		_light_plate()
	var lines := _house_said(Strings.world)
	if lines.is_empty():
		return
	var arena := port.arena()
	for board in get_tree().get_nodes_in_group(LedBoard.GROUP):
		if arena.is_ancestor_of(board) and board is LedBoard:
			var queue: Array[String] = (board as LedBoard).queue
			for index in range(lines.size() - 1, -1, -1):
				queue.push_front(lines[index])


## §8ц.3: the module the house guards against this run (&"" none).
func house_guard() -> StringName:
	if port.live.run == null:
		return &""
	for answer in port.live.run.house_answers:
		if answer["kind"] == HouseMemory.GUARD:
			return StringName(answer["module"])
	return &""


## §8ц.4: the summary's lines of the run's answers; one whose line is not written is silent.
func house_lines() -> Array[String]:
	return _house_said(Strings.of)


## The same by `read`: Strings.of the screen's, Strings.world the boards'.
func _house_said(read: Callable) -> Array[String]:
	var out: Array[String] = []
	if port.live.run == null:
		return out
	for answer in port.live.run.house_answers:
		var line: StringName = answer["line"]
		if Strings.known(line):
			out.append(read.call(line))
	return out


## §8ц.5: the run's answers for the record: [kind:what].
func house_answers() -> Array[String]:
	var out: Array[String] = []
	if port.live.run == null:
		return out
	for answer in port.live.run.house_answers:
		out.append("%s:%s" % [answer["kind"], HouseMemory.what_of(answer)])
	return out


## The plate lit for HOUSE_SUMMARY_SEC, nothing with no lines: §8яю.2 - the alarms of the run ahead, a level lost since
## the last one before them, once; §8ц.4 - the house's answers.
func _light_plate() -> void:
	var ahead := RunState.new()
	ahead.style_only = Styles.chosen()
	META_PRESETS.fix_alarms(ahead)
	_plate_fallen = ALARM_WORDS.fallen(ahead)
	_plate_levels = ALARM_WORDS.at_door(ahead)
	_plate_read = 0.0
	ALARM_WORDS.tell_levels(ahead)
	if not _lines_on_plate(port.live.state == LIVE.State.BASEMENT).is_empty():
		house_plate_left = HOUSE_SUMMARY_SEC


## The plate's lines in the shelter; in the run the levels are the tier's card's (tier_card.gd), a level lost stays
## there only if he left before he could read it.
func _lines_on_plate(in_shelter: bool) -> Array[String]:
	if in_shelter:
		return _plate_fallen + _plate_levels + house_lines()
	if _plate_change != "":
		return [_plate_change]
	if _plate_read < HOUSE_SUMMARY_SEC:
		return _plate_fallen + house_lines()
	return house_lines()


## §8яю.2: `change` made by the run - its line kept for tell_alarm.
func _on_alarm_changed(change: AlarmChange) -> void:
	_plate_change = ALARM_WORDS.of_change(change)


## A change is the beaten boss's room's: with it left, its line goes, told or not.
func _drop_change() -> void:
	if _plate_change != "":
		_plate_change = ""
		house_plate_left = 0.0


## §8яю.2: the beaten boss's words are over - the change of the alarm on the plate, as on his room's boards.
func tell_alarm() -> void:
	if _plate_change != "":
		house_plate_left = HOUSE_SUMMARY_SEC


## §8ц.8: the plate shown as the hero stands at the shelter's door (its
## «E — выйти» lit), or over room 1 with no shelter. Once lit it holds HOUSE_SUMMARY_SEC
## whatever happens - through the way out's dark and over room 1; in the shelter below
## the middle of the screen, off the door and its hint.
func tick_house_plate(delta: float) -> void:
	var low := port.live.state == LIVE.State.BASEMENT
	if low:
		var talk := basement_talk()
		var hinted := talk != null and talk.is_exit_hinted()
		if hinted and not _at_door and house_plate_left <= 0.0:
			_light_plate()
		_at_door = hinted
		if house_plate_left > 0.0:
			_plate_read += delta
		if hinted and not _lines_on_plate(low).is_empty():
			house_plate_seen = true
			house_plate_left = HOUSE_SUMMARY_SEC
	var want := house_plate_left > 0.0
	house_plate_left = maxf(house_plate_left - delta, 0.0)
	var lines: Array[String] = _lines_on_plate(low) if want else ([] as Array[String])
	var on := not lines.is_empty()
	if on != house_plate_on or (on and low != house_plate_low):
		house_plate_on = on
		house_plate_low = low
		house_plate.emit(lines, low)


## §8ц.7-8: the path the house answered on this tier (&"" none, or shut already).
func house_path_due() -> StringName:
	var run := port.live.run
	if run == null or port.plan() == null or run.house_closed.has(run.level):
		return &""
	for answer in run.house_answers:
		if answer["kind"] == HouseMemory.PATH and int(answer["tier"]) == run.level:
			return StringName(answer["path"])
	return &""


## §8ц.7-8: the tier's first fork answers the favourite path, once a tier: with
## three doors its door is locked («ЛЕСТНИЦА: НА ПРОФИЛАКТИКЕ»); with two both
## went to the other paths (fork_paths); not offered at all, the same - and the
## room's boards say «… ЗАКРЫТА НА ПРОФИЛАКТИКУ» each time: the choice stays, the
## answer seen.
func close_favourite(doors: Array[Door], kinds: Array[StringName]) -> void:
	var path := house_path_due()
	if path == &"":
		return
	var run := port.live.run
	run.house_closed[run.level] = true
	var index := kinds.find(path)
	if index >= 0 and index < doors.size():
		doors[index].lock(path, HouseMemory.closed_sign(path, run.level), HouseMemory.closed_sign(path, run.level, Strings.world))
	var line := Strings.world(HouseMemory.path_line(path, run.level))
	var arena := port.arena()
	for board in get_tree().get_nodes_in_group(LedBoard.GROUP):
		if arena.is_ancestor_of(board) and board is LedBoard:
			(board as LedBoard).queue.push_front(line)


## The basement: no fight, no waves; the hero at its spawn, its one door to the
## tier's first room - shut, E at it leads up (§8к.5, BasementExit); the
## three in it (§8и), the purchases before the climb (§8в.16в) in a talk to the
## engineer (the module) and the doctor (the health). Not a room of the tier: no
## room_started, no record of the run's log.
func start_basement() -> void:
	# §8яс.24: the shelter sells and shows the save's purchases, never a preset's.
	MetaStore.lay_preset(null, {})
	if port.waves() != null:
		port.waves().stop()
	get_tree().paused = false
	port.live.run.room = 0
	var arena := port.arena()
	var hero := port.hero()
	arena.build(RoomTemplates.make(RoomTemplates.BASEMENT))
	# The enemies' kinds warmed here while the hero stands, not in the first fight
	# room's build; under a covered start, one a frame in the dark.
	cover_waits_warm = port.covering()
	_warm_in_shelter.call_deferred()
	if hero.has_method(&"teleport"):
		# Rules §8н.8: with the story he comes to in the doctor's chair - every return
		# and the first start; without it at the spawn.
		if port.story_on() and hero.has_method(&"sit"):
			hero.call(&"teleport", arena.to_global(Vector3(Basement.HERO_STAND.x, 0.0, Basement.HERO_STAND.y)))
			hero.call(&"sit", arena.to_global(Vector3(Basement.HERO_SEAT.x, 0.0, Basement.HERO_SEAT.y)))
		else:
			hero.call(&"teleport", arena.get_player_spawn())
	else:
		hero.global_position = arena.get_player_spawn()
	port.set_info(_shelter_info(Tiers.BASEMENT, RoomTemplates.BASEMENT))
	port.to_state(LIVE.State.BASEMENT)
	for door in arena.get_doors():
		# §8к.5: the way up, shut - no walk into it takes the hero; E does
		# (BasementTalk). Over it nothing (§8з.1), not even the door's sign.
		door.kind = Door.KIND_NEXT
		door.close()
	_place_allies()
	port.update_drum()


## Rules §8н.7: the hall - a new game's first run between the shelter and room 1.
## No fight, no waves; the camera and the interface as in the shelter, «Холл»; its
## board over the way on runs the goal line (HallBoard); the way on, a door as a
## fight room's, open at once - it does not wait for the board's line.
func start_hall() -> void:
	if port.waves() != null:
		port.waves().stop()
	get_tree().paused = false
	port.live.run.room = 0
	var arena := port.arena()
	var hero := port.hero()
	arena.build(RoomTemplates.make(RoomTemplates.LOBBY))
	if hero.has_method(&"teleport"):
		hero.call(&"teleport", arena.get_player_spawn())
	else:
		hero.global_position = arena.get_player_spawn()
	port.set_info(_shelter_info(Tiers.HALL, RoomTemplates.LOBBY))
	port.to_state(LIVE.State.HALL)
	for door in arena.get_doors():
		door.kind = Door.KIND_NEXT
		door.close()
		if not door.entered.is_connected(port.on_door_entered):
			door.entered.connect(port.on_door_entered)
	open_hall()
	port.update_drum()


## The basement's or the hall's info: no room of the tier (room 0), no fight.
func _shelter_info(type: StringName, template: StringName) -> RoomInfo:
	var info := RoomInfo.new()
	info.type = type
	info.level = port.live.run.level
	info.tier_rooms = port.plan().size() if port.plan() != null else 0
	info.template = template
	info.path = port.live.run.path
	return info


func open_hall() -> void:
	if port.live.state != LIVE.State.HALL:
		return
	for door in port.arena().get_doors():
		door.open(Door.KIND_NEXT, Strings.of(port.next_label), &"", Strings.world(port.next_label))


## The three in the basement (rules §8и): the teacher, the engineer, the doctor.
func get_allies() -> Array[BasementAlly]:
	var out: Array[BasementAlly] = []
	for ally in allies:
		if is_instance_valid(ally):
			out.append(ally)
	return out


func _place_allies() -> void:
	drop_allies()
	# Rules §8н.7, 9: a new game's shelter is empty till the first return - the
	# same things and light, no three, no talk, no purchase; its way out by E.
	var arena := port.arena()
	if port.three_in_shelter():
		for place: Array in Basement.ALLIES:
			var ally := BasementAlly.make(place[0], place[1], place[2], place[3])
			arena.add_child(ally)
			allies.append(ally)
	var talk := BasementTalk.new()
	_talk = talk
	talk.name = "BasementTalk"
	arena.add_child(talk)
	# §8к.5: the way out by E, at the basement's one door.
	var way_out: BasementExit = null
	var doors := arena.get_doors()
	if not doors.is_empty():
		way_out = BasementExit.make(doors[0])
		doors[0].add_child(way_out)
	talk.setup(get_allies(), way_out)
	talk.talk_changed.connect(talk_changed.emit)
	talk.bark_changed.connect(bark_changed.emit)
	# With the story, the three speak as he comes back (ShelterTalks).
	if port.story_on() and not allies.is_empty():
		talk.begin_entry()
	talk.buy_asked.connect(_on_buy_asked)
	talk.exit_asked.connect(on_exit_asked)
	refresh_offers()


## Rules §8л.5: «E — улучшения · лом N» at each of the three (the teacher's «E — тетрадь · лом N», §8ч.3 «· новое K»
## with the archive's unread), E opens the screen.
func refresh_offers() -> void:
	for ally in get_allies():
		var line := Strings.fill(OFFER_META, {"talk": Strings.word(Strings.key_of(&"SHOP_TALK", ally.who)), "scrap": MetaStore.scrap()})
		# Rules §8ч.3: the teacher's - «E — тетрадь · лом N · новое K».
		if ally.who == BasementAlly.TEACHER and not Archive.new_line().is_empty():
			line += " · " + Archive.new_line()
		ally.set_offer(line, true, true)
	var screen_talk := basement_talk()
	if screen_talk != null:
		screen_talk.refresh()


## E in a talk (§8л.5): the screen of the three; the talk goes on.
func _on_buy_asked(ally: BasementAlly) -> void:
	if port.live.state != LIVE.State.BASEMENT:
		return
	_offer_ally(ally.who)


## §8к.5: E at the shelter's door - out of it as through a door (_on_door_entered).
## Rules §8с.2: E at the stairs' far flight - up to tier 2's room 1.
func on_exit_asked() -> void:
	if port.live.state == LIVE.State.BASEMENT:
		port.door_entered(Door.KIND_NEXT)
	elif port.live.state == LIVE.State.CLEARED and port.on_stairs():
		drop_allies()
		port.door_entered(Door.KIND_NEXT)


## The talk in the basement (rules §8и.3), the stairs' way up; null outside them.
func basement_talk() -> BasementTalk:
	return _talk if _talk != null and is_instance_valid(_talk) else null


## Rules §8с.2: the stairs' way up, shut - E at it (the shelter's way out, BasementTalk with nobody to talk to).
func open_way_up() -> void:
	drop_allies()
	_talk = BasementTalk.new()
	_talk.name = "BasementTalk"
	var arena := port.arena()
	arena.add_child(_talk)
	var way_out: BasementExit = null
	for door in arena.get_doors():
		door.kind = Door.KIND_NEXT
		door.close()
		if way_out == null:
			way_out = BasementExit.make(door)
			door.add_child(way_out)
	_talk.setup([] as Array[BasementAlly], way_out)
	_talk.exit_asked.connect(on_exit_asked)


func drop_allies() -> void:
	var talk := basement_talk()
	if talk != null:
		talk.end_talk()
		var way_out := talk.exit()
		if way_out != null:
			way_out.queue_free()
		talk.queue_free()
	_talk = null
	for ally in allies:
		if is_instance_valid(ally):
			ally.queue_free()
	allies.clear()


## Its choice: the run's pool of actives as the meta gives it, «Импульс Гарина»
## first; none the drum holds already.
func _start_pick_pool() -> Array[StringName]:
	var out: Array[StringName] = [IMPULSE]
	var held: Array[StringName] = port.drum().drum.module_ids() if port.drum() != null else ([] as Array[StringName])
	for id in MetaPerks.augment_pool():
		if not out.has(id) and not held.has(id):
			out.append(id)
	return out


## §8у.13: the start's pick offered at the shelter's door `door` - the module screen answers it (take_start_pick); taken
## by nobody it passes by and the run waits in INSTALL (the director's install, scrap answer).
func offer_start_pick(door: StringName) -> void:
	start_picked = true
	start_pick_open = true
	start_pick_door = door
	port.to_state(LIVE.State.INSTALL)
	_pick_offer = INSTALL_OFFER.new(_start_pick_pool(), port.drum().drum,
		func(module_id: StringName, _chamber: int) -> bool: return take_start_pick(module_id),
		func() -> void: take_start_pick(&""))
	_pick_offer.start_pick = true
	_pick_offer.house_guard = house_guard()
	_pick_offer.opens = Offer.MODULE_CHOICE
	offer_due.emit(_pick_offer)
	_pick_offer.after_sent()


## The chosen module in place of «Импульс Гарина» (its chamber; the first module
## chamber without it) - «Импульс» itself or none (Esc, scrap): as it was; then
## out of the shelter by the door it waited at.
func take_start_pick(module_id: StringName) -> bool:
	if not start_pick_open:
		return false
	start_pick_open = false
	var offer := _pick_offer
	_pick_offer = null
	if offer != null:
		offer.close()
	if module_id != &"" and module_id != IMPULSE and _start_pick_pool().has(module_id):
		var chamber := impulse_chamber()
		var drum := port.drum()
		if chamber >= 0 and drum.drum.replace_start(chamber, module_id):
			drum.psychosis.fit(drum.drum.module_ids())
			Events.drum_changed.emit()
	port.to_state(LIVE.State.BASEMENT)
	port.door_entered(start_pick_door)
	return true


func impulse_chamber() -> int:
	var first := -1
	var drum := port.drum().drum
	for chamber in drum.chamber_count():
		if drum.module_at(chamber) == IMPULSE:
			return chamber
		if first < 0:
			first = chamber
	return first


## Rules §8ч.1: a cleared fight room of a tier leaves a note
## with notes/chance, NOTES_MAX a run (the boss's and the event's rooms never
## come here); which: Archive.next_note - the tier's, the real ones after
## breakthrough 2 by psychosis (§8ч.6). Where: on the way out (_note_spot).
func maybe_drop_note() -> void:
	var arena := port.arena()
	var run := port.live.run
	if arena == null or arena.layout == null or run == null or notes_dropped >= NOTES_MAX:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([run.run_seed, &"note", run.level, run.room])
	if rng.randf() >= port.tuned(&"notes/chance"):
		return
	var drum := port.drum()
	var psychosis := drum.psychosis.total(drum.drum.module_ids()) if drum != null else 0.0
	var note := Archive.next_note(run.level, rng, false, psychosis)
	if note <= 0:
		return
	_lay_note(note, arena.to_global(_note_spot(rng)))
	notes_dropped += 1


## Rules §8ш.3 with §8ч.6: the stray thing touched - a note from reality at
## once, on the floor by the thing (toward the hero), whatever the run's notes.
func drop_reality_note() -> void:
	var arena := port.arena()
	var run := port.live.run
	if arena == null or run == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([run.run_seed, &"reality_note", run.level, run.room])
	var hero := port.hero()
	var at := hero.global_position if is_instance_valid(hero) else arena.global_position
	var resident := port.resident()
	if resident != null:
		var thing := resident.global_position
		var toward := Flat.of(at - thing)
		at = thing + (toward.normalized() * NOTE_BY_THING if toward.length() > 0.1 else Vector3(0.0, 0.0, NOTE_BY_THING))
	if arena.nav != null:
		var open := arena.nav.nearest_open(Vector2(at.x, at.z))
		at = Vector3(open.x, 0.0, open.y)
	_lay_note(Archive.real_note(rng), Vector3(at.x, 0.0, at.z))


## Note `note` on the floor at `at` (global): picked up with E (on_note_taken).
func _lay_note(note: int, at: Vector3) -> void:
	var pickup := NotePickup.new()
	pickup.name = "Note"
	pickup.note = note
	port.arena().add_child(pickup)
	pickup.global_position = at
	pickup.taken.connect(_on_note_taken)
	note_dropped.emit(note)


## Rules §8ч.6: on the way out - NOTE_FROM_DOOR in
## from the door the hero leaves by (one of a fork's), on free floor; failing
## that, by a wall (NOTE_FROM_WALL in), the room's middle at the last.
func _note_spot(rng: RandomNumberGenerator) -> Vector3:
	var arena := port.arena()
	var layout := arena.layout
	var doors := port.exit_doors()
	if not doors.is_empty():
		var door := doors[rng.randi_range(0, doors.size() - 1)]
		var mouth := arena.to_local(door.get_entry_point())
		var inward := Vector2(-mouth.x, -mouth.z)
		inward = inward.normalized() if inward.length() > 0.1 else Vector2.DOWN
		var across := Vector2(-inward.y, inward.x)
		for reach: float in [NOTE_FROM_DOOR, NOTE_FROM_DOOR - 0.5, NOTE_FROM_DOOR + 0.5]:
			for aside: float in [0.0, 0.7, -0.7, 1.4, -1.4]:
				var at := Vector2(mouth.x, mouth.z) + inward * reach + across * aside
				if layout.is_free(at, NOTE_CLEAR) and not layout.on_machine(at, port.machine_clear):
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


## A note picked up: in the archive (unread), and read at once in its window (its offer, offer_due: «Записка:
## <title>», its text) - read once the window shuts. Taken by nobody (no interface) it stays unread.
func _on_note_taken(pickup: NotePickup) -> void:
	if not is_instance_valid(pickup):
		return
	Archive.find_note(pickup.note)
	var offer := NOTE_OFFER.new(pickup.note)
	offer_due.emit(offer)
	if offer.taken():
		var note := pickup.note
		offer.closed.connect(func() -> void: Archive.read_note(note))
	else:
		offer.after_sent()
	pickup.queue_free()


## Rules §8л.5: E in a talk - the screen of `who`'s permanent purchases (its offer): a row bought, the reset, an
## archive's item read by its asks, its page anew after each (and after any change of the meta, _on_meta_changed).
func _offer_ally(who: StringName) -> void:
	var offer := ALLY_OFFER.of(who)
	offer.buy_asked.connect(_on_perk_buy)
	offer.reset_asked.connect(_on_perk_reset)
	offer.note_read.connect(Archive.read_note)
	offer.card_read.connect(Archive.read_card)
	offer.closed.connect(_on_ally_shut)
	_ally_offer = offer
	offer_due.emit(offer)
	offer.after_sent()


func _on_perk_buy(id: StringName) -> void:
	MetaPerks.buy(id)
	_on_meta_changed()


func _on_perk_reset() -> void:
	MetaPerks.reset()
	_on_meta_changed()


func _on_ally_shut() -> void:
	_ally_offer = null


## A purchase, the reset, an archive's item read or F1's actions: the screen of the three up shows them at once.
func _on_meta_changed() -> void:
	if _ally_offer != null and not _ally_offer.answered():
		_ally_offer.repage()


## The kinds warmed in the shelter, one a frame while the hero stands there (EnemyWarmup.warm_idle, its
## nodes under the director); not headless, so the tests' frames stay as they are.
func _warm_in_shelter() -> void:
	var hero := port.hero()
	if not port.live.is_inside_tree() or hero == null or not hero.is_inside_tree() or DisplayServer.get_name() == "headless":
		cover_waits_warm = false
		return
	if cover_waits_warm and port.warm_scenes().all(func(packed: PackedScene) -> bool: return EnemyWarmup.is_warmed(packed)):
		cover_waits_warm = false
		return
	if cover_waits_warm:
		# Under the start's dark one kind a frame (its bar breathing between them), the dark held till
		# the last is built.
		await EnemyWarmup.warm_idle(port.live, port.warm_scenes(), hero, func() -> bool: return true, func() -> bool: return port.in_basement())
		cover_waits_warm = false
		return
	var body := hero as CharacterBody3D
	EnemyWarmup.warm_idle(port.live, port.warm_scenes(), hero,
		func() -> bool: return body == null or body.velocity.length() < 0.1,
		func() -> bool: return port.in_basement())
