## The residents' events (rules §8ш): the resident, his talk, his deals and what they cost.
## RunDirector's part (RunContext.events): the resident, his talk and his event its own state; the offers'
## draws and the room's info the director's (`d.`).
extends Node

## §8ш.2: the resident stands on free floor this wide round him.
const RESIDENT_CLEAR := 1.0
## Rules §8яу.5 (task 50): the cards of a deal's augmentations overclocked by its chance.
const OVERCLOCK := preload("res://drum/overclock.gd")
## §8ш.7: the stray thing's line after its leak.
const STRAY_AFTER_SEC := 0.5

var d: RunDirector
var ctx: RunContext
## Rules §8ш: the room's resident, his talk, his event, the stray thing's (its text) of the room.
var resident: Resident
var resident_talk: ResidentTalk
var event_id: StringName = &""
var event_stray: StringName = &""
## §8ш.3: the foreman's competition on in his room.
var foreman_fight: bool = false
## §8яц.3: the foreman's «Норма» on his man this competition (its record).
const FOREMAN_NORM := preload("res://run/foreman_norm.gd")
var _norm: RefCounted


func _init(director: RunDirector) -> void:
	d = director
	ctx = d.ctx
	name = "EventsPart"


## §8ш.1-2: the event of this room (drawn among the tier's not met this run),
## its resident by his thing near the middle facing the way in; the door on
## open at once. No resident when every one is met.
## §8ш.1: the room's event drawn (among the tier's not met this run); the
## neighbours' tour's room its own (NeighbourTour), its stray thing the lap's.
func _pick_event() -> void:
	drop_resident()
	event_id = ResidentEvents.pick(d.run.level, d.run.events_met, MetaStore.breakthroughs(), d.run.rng(RunDirector.STREAM_TIER + 11))
	var lap := NeighbourTour.lap_of(d.run.tier, d.run.room)
	if lap > 0:
		event_id = NeighbourTour.event_of(d.run.tier, d.run.room)
	if d.next_event != &"":
		event_id = d.next_event
		d.next_event = &""
	event_stray = ResidentEvents.STRAYS[d.run.rng(RunDirector.STREAM_TIER + 12).randi_range(0, ResidentEvents.STRAYS.size() - 1)]
	if lap > 0:
		event_stray = NeighbourTour.stray_of(lap)
	if event_id != &"":
		d._room_info["event"] = event_id


## §8яр.1 (task 39.6): the event room's template - its event drawn first, the
## room his own (EventRoom.template; the tier's old one with no event).
func event_room() -> StringName:
	_pick_event()
	return EventRoom.template(d.run.level, event_id)


func start_event(layout: RoomLayout) -> void:
	d.open_doors()
	# §8яр.1 (39.4): his room's things known as his.
	EventRoom.mark_things(ctx.arena)
	if event_id == &"":
		return
	var spot := _resident_spot(layout)
	var model: String = ResidentEvents.MODELS.get(event_id, "creep_blades")
	var thing: Array = ResidentEvents.THINGS.get(event_id, [])
	# §8ш.3: the stray thing alone - its prop, no one by it.
	if event_id == ResidentEvents.STRAY_THING:
		model = ""
		thing = ResidentEvents.STRAY_PROPS.get(event_stray, [])
	resident = Resident.new().setup(event_id, model, thing, ctx.hero)
	resident.name = "Resident"
	resident.position = Vector3(spot.x, 0.0, spot.y)
	# §8ш.7: his steps on free floor; his name over him from afar.
	resident.layout = layout
	resident.title = Strings.of(ResidentEvents.key(event_id, "NAME", event_stray))
	ctx.arena.add_child(resident)
	resident.face(Vector3(layout.player_spawn.x - spot.x, 0.0, layout.player_spawn.y - spot.y))
	resident.talk_asked.connect(on_resident_talk)
	if event_id == ResidentEvents.STRAY_THING:
		_stray_board()


## Task 37.1 (§8ш.7): the stray thing's room - one of the Housekeeper's board lines
## (NeighbourTalks.stray_board_line) first on the room's boards as it is entered.
func _stray_board() -> void:
	var text := NeighbourTalks.stray_board_line(d.run.rng(RunDirector.STREAM_TIER + 16))
	if text.is_empty():
		return
	for board in d.get_tree().get_nodes_in_group(LedBoard.GROUP):
		if ctx.arena.is_ancestor_of(board) and board is LedBoard:
			(board as LedBoard).queue.push_front(text)
	d._room_info["stray_board"] = text


## A point of free floor near the room's middle, a body and his thing wide; the
## event room's own (§8яп.2, EventRoom.RESIDENT_META) where it has one.
func _resident_spot(layout: RoomLayout) -> Vector2:
	if layout.has_meta(EventRoom.RESIDENT_META):
		return layout.get_meta(EventRoom.RESIDENT_META)
	var aim := layout.player_spawn * 0.3
	for ring in range(0, 16):
		for step in 12:
			var angle := TAU * float(step) / 12.0
			var at := aim + Vector2(cos(angle), sin(angle)) * 0.5 * float(ring)
			if layout.is_free(at, RESIDENT_CLEAR) and layout.is_free(at + Vector2(Resident.THING_SIDE, 0.0), 0.6) and not layout.on_machine(at, RESIDENT_CLEAR):
				return at
	return aim


func drop_resident() -> void:
	d._reorder_free = false
	foreman_fight = false
	if resident != null and is_instance_valid(resident):
		resident.queue_free()
	resident = null
	if resident_talk != null and is_instance_valid(resident_talk):
		resident_talk.end()
		resident_talk.queue_free()
	resident_talk = null
	event_id = &""


## E by him: his lines, then the deals. Task 37.1: a neighbour's - his meeting talk
## the first time of all the runs (heard once its last line passed), a greeting
## after (NeighbourTalks); on the neighbours' tour by its lap (NeighbourTour.meeting_of);
## the stray thing's its lines as before. Task 48.8 (the author: «если выходишь из
## разговора, второй раз в него зайти нельзя, это неправильно»): E by him again -
## after «Уйти» a greeting and his deals again (not the meeting talk), after his
## deal his short line (NeighbourTalks.again), no deals: nothing given twice.
func on_resident_talk() -> void:
	var who := d.resident()
	if who == null or who.quiet or d.resident_talk() != null:
		return
	var id := event_id
	if resident_talk == null or not is_instance_valid(resident_talk):
		resident_talk = ResidentTalk.new()
		resident_talk.name = "ResidentTalk"
		d.add_child(resident_talk)
		resident_talk.lines_done.connect(offer_event)
		resident_talk.talk_heard.connect(func() -> void: NeighbourTalks.set_heard(id))
	# The E that shut his talk (the deals' screen's, the line's) opens no other.
	if resident_talk.closed_frame == Engine.get_process_frames():
		return
	var title := Strings.of(ResidentEvents.key(id, "NAME", event_stray))
	# The neighbours' portraits (the author 10 Dec): his; the stray thing has none.
	resident_talk.portrait = NeighbourTalks.portrait_of(id)
	var rng := d.run.rng(RunDirector.STREAM_TIER + 17)
	if who.deal != &"":
		var again := NeighbourTalks.again(id, event_stray, rng)
		if not again.is_empty():
			resident_talk.say_again(title, again, ctx.hero)
		return
	if NeighbourTalks.is_neighbour(id):
		var meeting := NeighbourTalks.GREET if who.talked else NeighbourTour.meeting_of(d.run.tier, d.run.room)
		resident_talk.start_lines(title, NeighbourTalks.opening(id, rng, meeting), ctx.hero)
	else:
		resident_talk.start(title, ResidentEvents.lines(id, event_stray), ctx.hero)


## §8ш.3 with §8ш.6: the rows of the event of the room - [{id, text, on}] (its
## options' texts with their numbers; «Уйти» the screen's own).
func event_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	match event_id:
		ResidentEvents.MOONSHINE:
			# Task 67.2 (65.13): the hero all but whole - a swap of an upgrade, not his drink.
			if _moonshine_swaps():
				rows.append(_event_row(&"opt_2", []))
			else:
				rows.append(_event_row(&"opt_1", [roundi(ResidentEvents.tuned(&"event/moonshine/heal")), roundi(ResidentEvents.tuned(&"event/moonshine/psychosis"))]))
		ResidentEvents.RADIO:
			rows.append(_event_row(&"opt_1", [roundi(ResidentEvents.tuned(&"event/radio/tune_hp")), roundi(ResidentEvents.tuned(&"event/radio/tune_psychosis"))]))
		ResidentEvents.RED_CORNER:
			rows.append(_event_row(&"opt_1", [roundi(ResidentEvents.tuned(&"event/red_corner/psychosis")), roundi(ResidentEvents.tuned(&"event/red_corner/scrap_share"))]))
		ResidentEvents.QUEUE:
			var price := roundi(ResidentEvents.tuned(&"event/queue/price"))
			rows.append(_event_row(&"opt_1", [price], d.run.scrap >= price))
		ResidentEvents.SNITCH:
			var price := roundi(ResidentEvents.tuned(&"event/snitch/price"))
			rows.append(_event_row(&"opt_1", [price], d.run.scrap >= price))
			rows.append(_event_row(&"opt_2", [roundi(ResidentEvents.tuned(&"event/snitch/reward"))]))
		ResidentEvents.GRANNY:
			# The choice as many as it really is («Выбор из четырёх», §8у.13).
			rows.append(_event_row(&"opt_1", [roundi(ResidentEvents.tuned(&"event/granny/hp")), Upgrades.choice_size()]))
		ResidentEvents.STOREKEEPER:
			rows.append(_event_row(&"opt_1", [roundi(ResidentEvents.tuned(&"event/storekeeper/choice"))], not augment_chambers_held().is_empty()))
		ResidentEvents.FOREMAN:
			rows.append(_event_row(&"opt_1", [roundi(ResidentEvents.tuned(&"event/foreman/scrap"))]))
		ResidentEvents.STRAY_THING:
			rows.append(_event_row(&"opt_1", _stray_numbers()))
		ResidentEvents.OFF_SHIFT:
			rows.append(_event_row(&"opt_1", [], ctx.drum != null and ctx.drum.is_enabled()))
			var room := _fists_room()
			if room <= 0.0001:
				rows.append(_event_row(&"opt_2", [], false, ResidentEvents.key(event_id, "OPT_2_CAP")))
			else:
				rows.append(_event_row(&"opt_2", [roundi(ResidentEvents.tuned(&"event/off_shift/hp")), roundi(minf(room, ResidentEvents.tuned(&"event/off_shift/fists") / 100.0) * 100.0)]))
	if event_id == ResidentEvents.RADIO:
		rows.append(_event_row(&"opt_2", [roundi(ResidentEvents.tuned(&"event/radio/wave_hp")), roundi(ResidentEvents.tuned(&"event/radio/wave_choice"))], not _passives_free().is_empty()))
	return rows


## Task 79.1: the numbers on the stray thing's row - the notebook none (its gift
## said after «Открыть»), the drip its health and psychosis, the jacket its psychosis.
func _stray_numbers() -> Array:
	match event_stray:
		&"NOTEBOOK":
			return []
		&"DRIP":
			return [roundi(ResidentEvents.tuned(&"event/stray_thing/drip_heal")), roundi(ResidentEvents.tuned(&"event/stray_thing/drip_psychosis"))]
	return [roundi(ResidentEvents.tuned(&"event/stray_thing/psychosis"))]


## Task 67.2: the moonshiner swaps - the hero's health event/moonshine/swap_from of its
## most or more, an upgrade taken to give up.
func _moonshine_swaps() -> bool:
	var health := ctx.fight.player_health()
	if health == null or health.max_hp <= 0.0 or d.swap_choices().is_empty():
		return false
	return health.hp >= health.max_hp * ResidentEvents.tuned(&"event/moonshine/swap_from") - 0.001


## Task 67.2: the moonshiner's swap - his own, once (PurchasesPart.open_moonshine_swap).
func _moonshine_swap(info: Dictionary) -> void:
	info["swap"] = true
	ctx.purchases.open_moonshine_swap()


## §8ш.6: what the fists may still gain (a share) under TierRewards.punch_cap() with the
## run's and this tier's.
func _fists_room() -> float:
	return maxf(TierRewards.punch_cap() - d.run.punch - d.run.punch_tier, 0.0)


## The drum's chambers holding an augmentation (the storekeeper takes one).
func augment_chambers_held() -> Array[int]:
	var out: Array[int] = []
	if ctx.drum == null:
		return out
	for chamber in ctx.drum.drum.chamber_count():
		var id := ctx.drum.drum.module_at(chamber)
		if id != ModuleDb.NONE and (ModuleDb.augment_actives().has(id) or ModuleDb.passive_ids().has(id)):
			out.append(chamber)
	return out


## The passive augmentations the drum has not got (the radio's wave).
func _passives_free() -> Array[StringName]:
	var out: Array[StringName] = []
	if ctx.drum == null:
		return out
	var held := ctx.drum.drum.module_ids()
	var only := Styles.modules_only(d.run)  # §8яс.18: a run of one style.
	for id in ModuleDb.passive_ids():
		if not held.has(id) and id != Augments.NEVEROV_BREAK and (only == &"" or Styles.style_of(id) in [&"", only]):
			out.append(id)
	return out


func _event_row(choice: StringName, numbers: Array, on: bool = true, text_key: StringName = &"") -> Dictionary:
	var k := text_key if text_key != &"" else ResidentEvents.key(event_id, String(choice).to_upper(), event_stray)
	var text := Strings.of(k)
	if text.count("%d") == numbers.size() and not numbers.is_empty():
		text = text % numbers
	return {"id": choice, "text": text, "on": on}


## §8ш.3: the choice `choice` of the event of the room (the screen's, the bot's,
## a test's) - its deal done, its line after it, the record; «Уйти» leaves it.
## False when there is no such open choice. Task 48.8: «Уйти» leaves his deals open
## to come back to; a deal taken is his last (Resident.deal).
func choose_event(choice: StringName) -> bool:
	var who := d.resident()
	if who == null or who.deal != &"":
		return false
	var row := {}
	for each in event_rows():
		if StringName(each["id"]) == choice:
			row = each
	if choice != ResidentEvents.LEAVE and (row.is_empty() or not bool(row["on"])):
		return false
	who.talked = true
	if choice != ResidentEvents.LEAVE:
		who.deal = choice
	d.run.events_met[event_id] = String(choice)
	var info := {"event": String(event_id), "choice": String(choice), "hp_paid": 0.0, "psychosis": 0.0, "scrap": 0}
	if choice != ResidentEvents.LEAVE:
		_do_event(choice, info)
	d.event_done.emit(info)
	if choice == ResidentEvents.LEAVE:
		if resident_talk != null and is_instance_valid(resident_talk):
			resident_talk.end()
		return true
	if resident_talk != null and is_instance_valid(resident_talk):
		var after := Strings.of(ResidentEvents.key(event_id, "AFTER_" + String(choice).trim_prefix("opt_"), event_stray))
		# §8ш.7: the stray thing's line waits for the leak a moment.
		if event_id == ResidentEvents.STRAY_THING:
			var talk := resident_talk
			d.get_tree().create_timer(STRAY_AFTER_SEC, false).timeout.connect(func() -> void:
				if is_instance_valid(talk):
					talk.after(after))
		else:
			resident_talk.after(after)
	return true


## The deal `choice` of the room's event, written into `info` as it goes.
func _do_event(choice: StringName, info: Dictionary) -> void:
	match [event_id, choice]:
		[ResidentEvents.MOONSHINE, &"opt_1"]:
			info["hp_gained"] = ctx.rooms.heal_told(ResidentEvents.tuned(&"event/moonshine/heal"))
			_event_psychosis(ResidentEvents.tuned(&"event/moonshine/psychosis"), info)
		[ResidentEvents.MOONSHINE, &"opt_2"]: _moonshine_swap(info)
		[ResidentEvents.RADIO, &"opt_1"]:
			_event_pay_hp(ResidentEvents.tuned(&"event/radio/tune_hp"), info)
			_event_psychosis(-ResidentEvents.tuned(&"event/radio/tune_psychosis"), info)
		[ResidentEvents.QUEUE, &"opt_1"]:
			_event_pay_scrap(roundi(ResidentEvents.tuned(&"event/queue/price")), info)
			var ids := Upgrades.draw(d.run.upgrades, d.run.rng(RunDirector.STREAM_UPGRADE + 50 + d._upgrades_drawn), ctx.purchases.run_perks, Styles.held_back(d.run, true))
			d._upgrades_drawn += 1
			if not ids.is_empty():
				d.grant_upgrade(ids[0])
				info["upgrade"] = String(ids[0])
				# §8ш.3 (47.2, the author: «показать после что выпало»): its card shown till closed.
				Events.card_shown.emit(Strings.of(ResidentEvents.key(event_id, "NAME", event_stray)), Styles.marked(Upgrades.card(ids[0]), d.run))
		[ResidentEvents.SNITCH, &"opt_1"]:
			_event_pay_scrap(roundi(ResidentEvents.tuned(&"event/snitch/price")), info)
			d.run.bare_elites += 1
		[ResidentEvents.SNITCH, &"opt_2"]:
			var reward := roundi(ResidentEvents.tuned(&"event/snitch/reward"))
			d.add_scrap(reward)
			info["scrap"] = int(info["scrap"]) + reward
			d.run.extra_waves += 1
		[ResidentEvents.RADIO, &"opt_2"]:
			_event_pay_hp(ResidentEvents.tuned(&"event/radio/wave_hp"), info)
			var passives := _passives_free()
			var rng := d.run.rng(RunDirector.STREAM_AUGMENT + 50 + d._augments_drawn)
			d._augments_drawn += 1
			var ids: Array[StringName] = []
			while ids.size() < roundi(ResidentEvents.tuned(&"event/radio/wave_choice")) and not passives.is_empty():
				ids.append(passives.pop_at(rng.randi_range(0, passives.size() - 1)))
			# §8яу.5: a choice of augmentations - each card overclocked by the chance.
			var chance := ctx.rewards.overclock_chance()
			_offer_event_augments(ids, false, OVERCLOCK.roll(ids, chance, rng) if chance > 0.0 else ([] as Array[StringName]))
		[ResidentEvents.GRANNY, &"opt_1"]:
			_event_pay_hp(ResidentEvents.tuned(&"event/granny/hp"), info)
			var ids := Styles.draw_upgrades(d.run, d.run.rng(RunDirector.STREAM_UPGRADE + 50 + d._upgrades_drawn), ctx.purchases.run_perks)
			d._upgrades_drawn += 1
			if not ids.is_empty():
				d._upgrade_offer = ids
				ctx.rewards.roll_levels(ids)
				d.set_state(RunDirector.State.CHOOSE)
				d.get_tree().paused = true
				d.upgrade_offered.emit(ids.duplicate())
		[ResidentEvents.STOREKEEPER, &"opt_1"]:
			var hot: Array[StringName] = []
			var ids := Augments.draw_offer(ctx.drum.drum, d.run.rng(RunDirector.STREAM_AUGMENT + 50 + d._augments_drawn), roundi(ResidentEvents.tuned(&"event/storekeeper/choice")), ctx.purchases.run_pool, Styles.leading(d.run), 1, ctx.rewards.overclock_chance(), hot, Styles.modules_only(d.run))
			d._augments_drawn += 1
			_offer_event_augments(ids, true, hot)
		[ResidentEvents.OFF_SHIFT, &"opt_1"]:
			d._reorder_free = true
			d.reorder_offered.emit()
		[ResidentEvents.OFF_SHIFT, &"opt_2"]:
			_event_pay_hp(ResidentEvents.tuned(&"event/off_shift/hp"), info)
			var gain := minf(_fists_room(), ResidentEvents.tuned(&"event/off_shift/fists") / 100.0)
			d.run.punch_tier += gain
			info["fists"] = gain
			ctx.rewards._apply_reward_modifiers()
		[ResidentEvents.FOREMAN, &"opt_1"]:
			_foreman_deal(info)
		[ResidentEvents.STRAY_THING, &"opt_1"]:
			_stray_deal(info)
			_stray_leak(info)
		[ResidentEvents.RED_CORNER, &"opt_1"]:
			_event_psychosis(-ResidentEvents.tuned(&"event/red_corner/psychosis"), info)
			_event_pay_scrap(roundi(float(d.run.scrap) * ResidentEvents.tuned(&"event/red_corner/scrap_share") / 100.0), info)


## Task 79.1 (the author on build task-78: «тетрадь капельница дают обе психоз при
## чем в открытую»): the stray thing's own deal - the drip health for psychosis, the
## notebook its gift drawn by the run's seed, the jacket psychosis as before.
func _stray_deal(info: Dictionary) -> void:
	match event_stray:
		&"DRIP":
			info["hp_gained"] = ctx.rooms.heal_told(ResidentEvents.tuned(&"event/stray_thing/drip_heal"))
			_event_psychosis(ResidentEvents.tuned(&"event/stray_thing/drip_psychosis"), info)
		&"NOTEBOOK":
			_notebook_gift(info)
		_:
			_event_psychosis(ResidentEvents.tuned(&"event/stray_thing/psychosis"), info)


## Task 79.1: the notebook's gift (ResidentEvents.NOTEBOOK_GIFTS) by the run's seed -
## health or armour on their most for the run (the run's lasting rewards), psychosis
## up, scrap - said by a caption as it is given (EVENT_STRAY_NOTEBOOK_GOT_<WHAT>).
func _notebook_gift(info: Dictionary) -> void:
	var gift := ResidentEvents.notebook_gift(d.run.rng(RunDirector.STREAM_TIER + 18))
	var amount := ResidentEvents.notebook_amount(gift)
	info["gift"] = String(gift)
	match gift:
		&"hp":
			# On player/max_hp: the hero follows it and heals by the gain.
			d.run.max_hp += amount
			ctx.rewards._apply_reward_modifiers()
			info["hp_max"] = amount
		&"armor":
			d.run.armor += amount
			ctx.rewards._apply_reward_modifiers()
			ctx.fight.refill_armor()
			info["armor"] = amount
		&"psychosis":
			_event_psychosis(amount, info)
		&"scrap":
			d.add_scrap(roundi(amount))
			info["scrap"] = int(info["scrap"]) + roundi(amount)
	Events.caption_requested.emit(Strings.of(StringName("EVENT_STRAY_NOTEBOOK_GOT_" + String(gift).to_upper())) % roundi(amount), Events.CAPTION_INFO)


## §8ш.3: the stray thing touched - a note from reality (game-developer2's §8ч;
## §8ч.6: at the thing, at once), the board a leak.
func _stray_leak(info: Dictionary) -> void:
	ctx.talks.drop_reality_note()
	info["reality_note"] = true
	var leaks := LedBoard.leaks_at(MetaStore.breakthroughs())
	if leaks.is_empty():
		return
	var text := Strings.of(leaks[d.run.rng(RunDirector.STREAM_TIER + 13).randi_range(0, leaks.size() - 1)])
	# §8ш.7: the board's line cut, the leak at once with its glitch.
	for board in d.get_tree().get_nodes_in_group(LedBoard.GROUP):
		if ctx.arena.is_ancestor_of(board) and board is LedBoard:
			(board as LedBoard).leak_now(text)
	info["leak"] = text


## §8ш.3: the foreman's deal - the competition after his line, one on one with an
## elite shock-worker; on the neighbours' tour (no enemy there, the lead after the
## author) its prize after his line, no rival.
func _foreman_deal(info: Dictionary) -> void:
	var then: Callable = start_foreman_fight
	if NeighbourTour.lap_of(d.run.tier, d.run.room) > 0:
		then = foreman_prize
	else:
		info["fight"] = true
	if resident_talk != null and is_instance_valid(resident_talk):
		resident_talk.finished.connect(then, CONNECT_ONE_SHOT)
	else:
		then.call_deferred()


## §8ш.3: the foreman's competition - the room shut, an elite shock-worker
## through its way in; its fall (_on_room_cleared) the prize.
func start_foreman_fight() -> void:
	if d.room_type() != Tiers.EVENT or d.state != RunDirector.State.CLEARED or not d._enemy_scenes.has(Roles.SHOCK):
		return
	foreman_fight = true
	# Task 48.8: no talk with him while his man fights the hero.
	if d.resident() != null:
		d.resident().quiet = true
	for door in ctx.arena.get_doors():
		door.close()
	var wave := WaveDef.new()
	wave.add(d._enemy_scenes[Roles.SHOCK], 1, 1)
	# §8ш.7: the elite keeps its shield (no snitch's word on it); §8яц.3: «Норма» on him.
	ctx.waves.bare_elites = 0
	_norm = FOREMAN_NORM.new()
	ctx.waves.enemy_spawned.connect(func(enemy: Node3D) -> void: _norm.call(&"apply", enemy), CONNECT_ONE_SHOT)
	d.set_state(RunDirector.State.FIGHT)
	ctx.waves.start([wave] as Array[WaveDef], ctx.arena, ctx.hero, d.run.rng(RunDirector.STREAM_SPAWNS + 7))
	ctx.fight.update_drum()


## §8ш.3: the foreman's competition won - +event/foreman/scrap and a choice of
## upgrades; the doors open.
func foreman_prize() -> void:
	foreman_fight = false
	if d.resident() != null:
		d.resident().quiet = false
	var scrap := roundi(ResidentEvents.tuned(&"event/foreman/scrap"))
	d.add_scrap(scrap)
	d.open_doors()
	var info := {"event": String(ResidentEvents.FOREMAN), "choice": "won", "hp_paid": 0.0, "psychosis": 0.0, "scrap": scrap}
	# §8яц.3: the fight's seconds, his blows and damage, his shield broken.
	if _norm != null:
		info.merge(_norm.call(&"record"))
		_norm = null
	d.event_done.emit(info)
	var ids := Styles.draw_upgrades(d.run, d.run.rng(RunDirector.STREAM_UPGRADE + 50 + d._upgrades_drawn), ctx.purchases.run_perks)
	d._upgrades_drawn += 1
	if not ids.is_empty():
		d._upgrade_offer = ids
		ctx.rewards.roll_levels(ids)
		d.set_state(RunDirector.State.CHOOSE)
		d.get_tree().paused = true
		d.upgrade_offered.emit(ids.duplicate())


## §8ш.3: a choice of augmentations `ids` from a deal (the radio's, the
## storekeeper's - `swap`: into a chamber holding one, nothing for the old one);
## `hot` those of it drawn overclocked (§8яу.5).
func _offer_event_augments(ids: Array[StringName], swap: bool, hot: Array[StringName]) -> void:
	if ids.is_empty() or ctx.drum == null:
		return
	d._augment_swap = swap
	d._augment_offer = ids
	d._augment_overclocked = hot
	d.set_state(RunDirector.State.CHOOSE)
	d.get_tree().paused = true
	d.augment_offered.emit(ids.duplicate())


## A price in the run's scrap (it is banked as it comes: the save's goes too).
func _event_pay_scrap(amount: int, info: Dictionary) -> void:
	var cut := clampi(amount, 0, d.run.scrap)
	d.run.scrap -= cut
	MetaStore.add_scrap(-cut)
	info["scrap"] = int(info["scrap"]) - cut


## §8ш.3: a price in health that never kills (no lower than 1).
func _event_pay_hp(amount: float, info: Dictionary) -> void:
	var health := ctx.fight.player_health()
	if health == null or amount <= 0.0:
		return
	var before := health.hp
	var hit := HitInfo.make(amount, HitInfo.KIND_AREA, null)
	hit.true_damage = true
	hit.non_lethal = true
	health.apply_hit(hit)
	info["hp_paid"] = before - health.hp


## The loop's psychosis `amount` (up, or down with a minus), written into `info`.
func _event_psychosis(amount: float, info: Dictionary) -> void:
	if ctx.drum == null:
		return
	if amount >= 0.0:
		ctx.fight.add_psychosis_flat(amount)
		info["psychosis"] = float(info["psychosis"]) + amount
	else:
		info["psychosis"] = float(info["psychosis"]) - ctx.drum.relieve(-amount)


## The deals of the event: event_offered (the overlay opens the choice).
func offer_event() -> void:
	d.event_offered.emit(Strings.of(ResidentEvents.key(event_id, "NAME", event_stray)), event_rows())
