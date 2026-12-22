## Talks and story: the basement and its three (§8з, §8и), the hall (§8н.7), the house's summary and plate (§8ц), the teacher's notes (§8ч), the engineer's start pick (§8у.13).
## RunDirector's part (RunContext.talks): the three, the house's plate, the start's pick and the notes its own
## state; the rest the director's (`d.`) and the other parts' (`ctx`).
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
var ctx: RunContext
## Rules §8и: the three in the basement.
var allies: Array[BasementAlly] = []
## Rules §8ц.4: the house's answers told this run; §8ц.8: its plate on now, its time left over room 1,
## shown at the shelter's door this run.
var house_told: bool = false
var house_plate_on: bool = false
var house_plate_low: bool = false
var house_plate_left: float = 0.0
var house_plate_seen: bool = false
## Rules §8у.13: «Стартовый выбор» - its choice open at the shelter's door, made this run, the door it waits at.
var start_pick_open: bool = false
var start_picked: bool = false
var start_pick_door: StringName = &""
## Rules §8ч.1: the notes left this run (RunDirector.NOTES_MAX at most).
var notes_dropped: int = 0
## The covered start waits for the shelter's warm-up (every kind in the dark, one a frame).
var cover_waits_warm: bool = false
## Rules §8и.3: the talk in the basement (the stairs' way up: the talk with nobody).
var _talk: BasementTalk


func _init(director: RunDirector) -> void:
	d = director
	ctx = d.ctx
	name = "TalksPart"


## A new run: no notes left, the house not told, its plate not seen, the start's pick not made.
func new_run() -> void:
	notes_dropped = 0
	house_told = false
	house_plate_left = 0.0
	house_plate_seen = false
	start_pick_open = false
	start_picked = false


## Rules §8ц.4: the house's answers told - the amber summary over the room for
## HOUSE_SUMMARY_SEC, the same lines first on the room's boards. None, nothing.
func tell_house() -> void:
	house_told = true
	var lines := house_lines()
	if lines.is_empty():
		return
	# §8ц.8: on its plate - at the shelter's door; with no shelter, over room 1.
	if not house_plate_seen:
		house_plate_left = RunDirector.HOUSE_SUMMARY_SEC
	for board in d.get_tree().get_nodes_in_group(LedBoard.GROUP):
		if ctx.arena.is_ancestor_of(board) and board is LedBoard:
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
func tick_house_plate(delta: float) -> void:
	if d.state == RunDirector.State.BASEMENT:
		var talk := basement_talk()
		if talk != null and talk.is_exit_hinted() and not house_lines().is_empty():
			house_plate_seen = true
			house_plate_left = RunDirector.HOUSE_SUMMARY_SEC
	var want := house_plate_left > 0.0
	house_plate_left = maxf(house_plate_left - delta, 0.0)
	var lines: Array[String] = house_lines() if want else ([] as Array[String])
	var on := not lines.is_empty()
	var low := d.state == RunDirector.State.BASEMENT
	if on != house_plate_on or (on and low != house_plate_low):
		house_plate_on = on
		house_plate_low = low
		d.house_plate.emit(lines, low)


## §8ц.7-8: the path the house answered on this tier (&"" none, or shut already).
func house_path_due() -> StringName:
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
func close_favourite(doors: Array[Door], kinds: Array[StringName]) -> void:
	var path := house_path_due()
	if path == &"":
		return
	d.run.house_closed[d.run.level] = true
	var index := kinds.find(path)
	if index >= 0 and index < doors.size():
		doors[index].lock(path, HouseMemory.closed_sign(path, d.run.level))
	var line := Strings.of(HouseMemory.path_line(path, d.run.level))
	for board in d.get_tree().get_nodes_in_group(LedBoard.GROUP):
		if ctx.arena.is_ancestor_of(board) and board is LedBoard:
			(board as LedBoard).queue.push_front(line)


## The basement: no fight, no waves; the hero at its spawn, its one door to the
## tier's first room - shut, E at it leads up (§8к.5, task 16: BasementExit); the
## three in it (§8и), the purchases before the climb (§8в.16в) in a talk to the
## engineer (the module) and the doctor (the health). Not a room of the tier: no
## room_started, no record of the run's log.
func start_basement() -> void:
	# §8яс.24: the shelter sells and shows the save's purchases, never a preset's.
	MetaStore.lay_preset(null, {})
	if ctx.waves != null:
		ctx.waves.stop()
	d.get_tree().paused = false
	d.run.room = 0
	ctx.arena.build(RoomTemplates.make(RoomTemplates.BASEMENT))
	# Plan 26, А7: the enemies' kinds warmed here while the hero stands, not in
	# the first fight room's build; task 27, §8: under a covered start, one a frame in the dark.
	cover_waits_warm = ctx.doors.fade != null and ctx.doors.fade.is_covering()
	warm_in_shelter.call_deferred()
	if ctx.hero.has_method(&"teleport"):
		# Rules §8н.8 (task 20; the author, 82c55c8): with the story he comes to in
		# the doctor's chair - every return and the first start; before it as before.
		if d.story_on() and ctx.hero.has_method(&"sit"):
			ctx.hero.call(&"teleport", ctx.arena.to_global(Vector3(Basement.HERO_STAND.x, 0.0, Basement.HERO_STAND.y)))
			ctx.hero.call(&"sit", ctx.arena.to_global(Vector3(Basement.HERO_SEAT.x, 0.0, Basement.HERO_SEAT.y)))
		else:
			ctx.hero.call(&"teleport", ctx.arena.get_player_spawn())
	else:
		ctx.hero.global_position = ctx.arena.get_player_spawn()
	ctx.rooms.set_info({
		"type": Tiers.BASEMENT, "room": 0, "level": d.run.level, "tier_room": 0,
		"tier_rooms": d.run.tier.size(), "template": RoomTemplates.BASEMENT, "mirrored": false,
		"path": d.run.path, "fight": false, "waves": 0,
	})
	d.set_state(RunDirector.State.BASEMENT)
	for door in ctx.arena.get_doors():
		# §8к.5: the way up, shut - no walk into it takes the hero; E does
		# (BasementTalk). Over it nothing (§8з.1), not even the door's sign.
		door.kind = Door.KIND_NEXT
		door.close()
	_place_allies()
	ctx.fight.update_drum()


## Rules §8н.7 (task 19): the hall - a new game's first run between the shelter
## and room 1. No fight, no waves; the camera
## and the interface as in the shelter, «Холл»; its board over the way on runs
## the goal line (HallBoard); the way on, a door as a fight room's, open at once
## (task 64.1, the author: «дверь после убежища ЗАКРЫТА очень долго» - it waited
## the board's line, ~14 s).
func start_hall() -> void:
	if ctx.waves != null:
		ctx.waves.stop()
	d.get_tree().paused = false
	d.run.room = 0
	ctx.arena.build(RoomTemplates.make(RoomTemplates.LOBBY))
	if ctx.hero.has_method(&"teleport"):
		ctx.hero.call(&"teleport", ctx.arena.get_player_spawn())
	else:
		ctx.hero.global_position = ctx.arena.get_player_spawn()
	ctx.rooms.set_info({
		"type": Tiers.HALL, "room": 0, "level": d.run.level, "tier_room": 0,
		"tier_rooms": d.run.tier.size() if d.run.tier != null else 0, "template": RoomTemplates.LOBBY,
		"mirrored": false, "path": d.run.path, "fight": false, "waves": 0,
	})
	d.set_state(RunDirector.State.HALL)
	for door in ctx.arena.get_doors():
		door.kind = Door.KIND_NEXT
		door.close()
		if not door.entered.is_connected(ctx.doors.on_door_entered):
			door.entered.connect(ctx.doors.on_door_entered)
	open_hall()
	ctx.fight.update_drum()


## Rules §8н.7, 15б: the hall's board (HallBoard); null outside the hall.
func hall_board() -> HallBoard:
	if d.state != RunDirector.State.HALL or ctx.arena == null:
		return null
	for node in ctx.arena.find_children("HallBoard", "", true, false):
		if node is HallBoard and not node.is_queued_for_deletion():
			return node as HallBoard
	return null


func open_hall() -> void:
	if d.state != RunDirector.State.HALL:
		return
	for door in ctx.arena.get_doors():
		door.open(Door.KIND_NEXT, Strings.of(RunDirector.LABEL_NEXT))


## The three in the basement (rules §8и): the teacher, the engineer, the doctor.
func get_allies() -> Array[BasementAlly]:
	var out: Array[BasementAlly] = []
	for ally in allies:
		if is_instance_valid(ally):
			out.append(ally)
	return out


## The shelter's way out by E (rules §8к.5); null outside it.
func basement_exit() -> BasementExit:
	var talk := basement_talk()
	return talk.exit() if talk != null else null


## The ally the hero talks to now; null outside a talk.
func talking_ally() -> BasementAlly:
	var talk := basement_talk()
	return talk.talking_ally() if talk != null else null


## The line of `ally`'s purchase on the talk's panel, the key of the device in it.
func talk_offer(ally: BasementAlly) -> String:
	var talk := basement_talk()
	return talk.offer_text(ally) if talk != null else ally.offer_text()


func _place_allies() -> void:
	drop_allies()
	# Rules §8н.7, 9: a new game's shelter is empty till the first return - the
	# same things and light, no three, no talk, no purchase; its way out by E.
	if d.three_in_shelter():
		for place: Array in Basement.ALLIES:
			var ally := BasementAlly.make(place[0], place[1], place[2], place[3])
			ctx.arena.add_child(ally)
			allies.append(ally)
	var talk := BasementTalk.new()
	_talk = talk
	talk.name = "BasementTalk"
	ctx.arena.add_child(talk)
	# §8к.5: the way out by E, at the basement's one door.
	var way_out: BasementExit = null
	var doors := ctx.arena.get_doors()
	if not doors.is_empty():
		way_out = BasementExit.make(doors[0])
		doors[0].add_child(way_out)
	talk.setup(get_allies(), way_out)
	talk.talk_changed.connect(d.talk_changed.emit)
	talk.bark_changed.connect(d.bark_changed.emit)
	# Task 27 §2: with the story, the three speak as he comes back (ShelterTalks).
	if d.story_on() and not allies.is_empty():
		talk.begin_entry()
	talk.buy_asked.connect(on_buy_asked)
	talk.exit_asked.connect(on_exit_asked)
	refresh_offers()


## Rules §8и.5: what the engineer and the doctor sell - the price, spent, short,
## no more; the engineer the module only with a drum; the teacher nothing.
## Rules §8л.5 (`meta/perks` 1): «E — улучшения · лом N» at each of the three
## (the teacher's «E — тетрадь · лом N», §8ч.3 «· новое K» with the archive's
## unread), E opens the screen.
func refresh_offers() -> void:
	if MetaPerks.is_on():
		for ally in get_allies():
			var line := Strings.of(OFFER_META) % [MetaPerks.TALK_LINE.get(ally.who, ""), MetaStore.scrap()]
			# Rules §8ч.3: the teacher's - «E — тетрадь · лом N · новое K».
			if ally.who == BasementAlly.TEACHER and not Archive.new_line().is_empty():
				line += " · " + Archive.new_line()
			ally.set_offer(line, true, true)
		var screen_talk := basement_talk()
		if screen_talk != null:
			screen_talk.refresh()
		return
	for ally in get_allies():
		var key := &""
		var line := ""
		if ally.who == BasementAlly.ENGINEER and d.has_drum():
			key = &"meta/module_price"
			line = Strings.of(OFFER_MODULE) % d.price(key)
		elif ally.who == BasementAlly.DOCTOR:
			key = &"meta/hp_price"
			line = Strings.of(RunDirector.OFFER_HP) % [roundi(TierRewards.tuned(&"meta/hp_bonus")), d.price(key)]
		if key.is_empty():
			ally.set_offer("", false)
			continue
		var thing := _capitalized(line.get_slice(" ·", 0))
		if ctx.purchases.climb_bought.has(RunDirector.CLIMB_THINGS[key]):
			ally.set_offer(Strings.of(OFFER_SPENT) % thing, false)
		elif d.climb_purchases_left() <= 0:
			ally.set_offer(Strings.of(OFFER_NO_MORE) % thing, false)
		elif MetaStore.scrap() < d.price(key):
			ally.set_offer(Strings.of(OFFER_SHORT) % _capitalized(line), false)
		else:
			ally.set_offer(line, true)
	var talk := basement_talk()
	if talk != null:
		talk.refresh()


static func _capitalized(text: String) -> String:
	return text.left(1).to_upper() + text.substr(1)


## E in a talk (§8и.5, R-83): the doctor's health - the talk goes on, its line
## changes; the engineer's module - its install screen, the talk ends.
func on_buy_asked(ally: BasementAlly) -> void:
	if d.state != RunDirector.State.BASEMENT:
		return
	if MetaPerks.is_on():
		# Rules §8л.5: the screen of the three (game-developer2's); the talk goes on.
		d.ally_screen_asked.emit(ally.who)
		return
	if ally.who == BasementAlly.ENGINEER:
		if ctx.purchases.can_buy(&"meta/module_price") and d.has_drum():
			_talk.end_talk()
			d.buy_module()
	elif ally.who == BasementAlly.DOCTOR:
		d.buy_hp()
	refresh_offers()


## §8к.5: E at the shelter's door - out of it as through a door (_on_door_entered).
## Rules §8с.2: E at the stairs' far flight - up to tier 2's room 1.
func on_exit_asked() -> void:
	if d.state == RunDirector.State.BASEMENT:
		ctx.doors.on_door_entered(Door.KIND_NEXT)
	elif d.state == RunDirector.State.CLEARED and d.on_stairs():
		drop_allies()
		ctx.doors.on_door_entered(Door.KIND_NEXT)


## The talk in the basement (rules §8и.3), the stairs' way up; null outside them.
func basement_talk() -> BasementTalk:
	return _talk if _talk != null and is_instance_valid(_talk) else null


## Rules §8с.2: the stairs' way up, shut - E at it (the shelter's way out, BasementTalk with nobody to talk to).
func open_way_up() -> void:
	drop_allies()
	_talk = BasementTalk.new()
	_talk.name = "BasementTalk"
	ctx.arena.add_child(_talk)
	var way_out: BasementExit = null
	for door in ctx.arena.get_doors():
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
func start_pick_pool() -> Array[StringName]:
	var out: Array[StringName] = [RunDirector.IMPULSE]
	var held: Array[StringName] = ctx.drum.drum.module_ids() if ctx.drum != null else ([] as Array[StringName])
	for id in MetaPerks.augment_pool():
		if not out.has(id) and not held.has(id):
			out.append(id)
	return out


func offer_start_pick(door: StringName) -> void:
	start_picked = true
	start_pick_open = true
	start_pick_door = door
	d.set_state(RunDirector.State.INSTALL)
	d.module_choice_offered.emit(start_pick_pool())


## The chosen module in place of «Импульс Гарина» (its chamber; the first module
## chamber without it) - «Импульс» itself or none (Esc, scrap): as it was; then
## out of the shelter by the door it waited at.
func take_start_pick(module_id: StringName) -> bool:
	if not start_pick_open:
		return false
	start_pick_open = false
	if module_id != &"" and module_id != RunDirector.IMPULSE and start_pick_pool().has(module_id):
		var chamber := impulse_chamber()
		if chamber >= 0 and ctx.drum.drum.replace_start(chamber, module_id):
			ctx.drum.psychosis.fit(ctx.drum.drum.module_ids())
			Events.drum_changed.emit()
	d.set_state(RunDirector.State.BASEMENT)
	ctx.doors.on_door_entered(start_pick_door)
	return true


func impulse_chamber() -> int:
	var first := -1
	for chamber in ctx.drum.drum.chamber_count():
		if ctx.drum.drum.module_at(chamber) == RunDirector.IMPULSE:
			return chamber
		if first < 0:
			first = chamber
	return first


## Rules §8ч.1 (task 21, idea 9): a cleared fight room of a tier leaves a note
## with notes/chance, NOTES_MAX a run (the boss's and the event's rooms never
## come here); which: Archive.next_note - the tier's, the real ones after
## breakthrough 2 by psychosis (§8ч.6). Where: on the way out (_note_spot).
func maybe_drop_note() -> void:
	if ctx.arena == null or ctx.arena.layout == null or d.run == null or notes_dropped >= RunDirector.NOTES_MAX:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([d.run.run_seed, &"note", d.run.level, d.run.room])
	if rng.randf() >= d.tuned(&"notes/chance"):
		return
	var psychosis := ctx.drum.psychosis.total(ctx.drum.drum.module_ids()) if ctx.drum != null else 0.0
	var note := Archive.next_note(d.run.level, rng, false, psychosis)
	if note <= 0:
		return
	_lay_note(note, ctx.arena.to_global(_note_spot(rng)))
	notes_dropped += 1


## Rules §8ш.3 with §8ч.6: the stray thing touched - a note from reality at
## once, on the floor by the thing (toward the hero), whatever the run's notes.
func drop_reality_note() -> void:
	if ctx.arena == null or d.run == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([d.run.run_seed, &"reality_note", d.run.level, d.run.room])
	var at := ctx.hero.global_position if is_instance_valid(ctx.hero) else ctx.arena.global_position
	if ctx.events.resident != null and is_instance_valid(ctx.events.resident):
		var thing := ctx.events.resident.global_position
		var toward := Flat.of(at - thing)
		at = thing + (toward.normalized() * NOTE_BY_THING if toward.length() > 0.1 else Vector3(0.0, 0.0, NOTE_BY_THING))
	if ctx.arena.nav != null:
		var open := ctx.arena.nav.nearest_open(Vector2(at.x, at.z))
		at = Vector3(open.x, 0.0, open.y)
	_lay_note(Archive.real_note(rng), Vector3(at.x, 0.0, at.z))


## Note `note` on the floor at `at` (global): picked up with E (on_note_taken).
func _lay_note(note: int, at: Vector3) -> void:
	var pickup := NotePickup.new()
	pickup.name = "Note"
	pickup.note = note
	ctx.arena.add_child(pickup)
	pickup.global_position = at
	pickup.taken.connect(on_note_taken)
	d.note_dropped.emit(note)


## Rules §8ч.6 (the critic's play review): on the way out - NOTE_FROM_DOOR in
## from the door the hero leaves by (one of a fork's), on free floor; failing
## that, by a wall (NOTE_FROM_WALL in), the room's middle at the last.
func _note_spot(rng: RandomNumberGenerator) -> Vector3:
	var layout := ctx.arena.layout
	var doors := ctx.doors.exit_doors()
	if not doors.is_empty():
		var door := doors[rng.randi_range(0, doors.size() - 1)]
		var mouth := ctx.arena.to_local(door.get_entry_point())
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


## A note picked up: in the archive (unread); task 48.6 - read at once in its
## window (RunOverlay's NoteReader on note_picked: «Записка: <title>», its text),
## no plate of 2 s.
func on_note_taken(pickup: NotePickup) -> void:
	if not is_instance_valid(pickup):
		return
	Archive.find_note(pickup.note)
	d.note_picked.emit(pickup.note)
	pickup.queue_free()


## The kinds warmed in the shelter, one a frame while the hero stands there (EnemyWarmup.warm_idle, its
## nodes under the director); not headless (the tests' frames as before).
func warm_in_shelter() -> void:
	if not d.is_inside_tree() or ctx.hero == null or not ctx.hero.is_inside_tree() or DisplayServer.get_name() == "headless":
		cover_waits_warm = false
		return
	if cover_waits_warm and ctx.rooms.warm_scenes().all(func(packed: PackedScene) -> bool: return EnemyWarmup.is_warmed(packed)):
		cover_waits_warm = false
		return
	if cover_waits_warm:
		# Under the start's dark one kind a frame (its bar breathing between them), the dark held till
		# the last is built.
		await EnemyWarmup.warm_idle(d, ctx.rooms.warm_scenes(), ctx.hero, func() -> bool: return true, func() -> bool: return d.in_basement())
		cover_waits_warm = false
		return
	var body := ctx.hero as CharacterBody3D
	EnemyWarmup.warm_idle(d, ctx.rooms.warm_scenes(), ctx.hero,
		func() -> bool: return body == null or body.velocity.length() < 0.1,
		func() -> bool: return d.in_basement())
