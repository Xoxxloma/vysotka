## The residents' events (rules §8ш): the resident, his talk, his deals and what they cost.
## A service of the run (docs/engineering.md §14 П1, П6): the resident, his talk and his event its own state; it sees
## its port (EventsPort) - the offers' draws and the room's info come through it -, names no director and no
## neighbour, tells by its own signals. No class_name: preload("res://run/director/events.gd").
extends Node

## The director's signals of the same names (it passes them on): his talk due on the stage (§8ш.2), a deal done
## (§8ш.4); a choice offered (П11: the director's offer_due - his deals, §8ш.2).
signal stage_due(cue: STAGE_CUE)
signal event_done(deal: EventDeal)
signal offer_due(offer: Offer)

## §8ш.2: the resident stands on free floor this wide round him.
const RESIDENT_CLEAR := 1.0
## Rules §8яу.5: the cards of a deal's augmentations overclocked by its chance.
const OVERCLOCK := preload("res://drum/overclock.gd")
## §8ш.7: the stray thing's line after its leak.
const STRAY_AFTER_SEC := 0.5
const STAGE_CUE := preload("res://core/stage_cue.gd")
const MODAL_HOLD := preload("res://core/modal_hold.gd")
const EventsPort := preload("res://run/director/events_port.gd")
const EVENT_OFFER := preload("res://run/director/event_offer.gd")

var port: EventsPort
## Rules §8ш: the room's resident, his talk (the last call for it on the stage), his event, the stray thing's
## (its text) of the room.
var resident: Resident
var talk: STAGE_CUE
var event_id: StringName = &""
var event_stray: StringName = &""
## §8ш.3: the foreman's competition on in his room.
var foreman_fight: bool = false
## His deals' offer sent last (its card the queue's deal gives, §8ш.3, set as it is answered); null before.
var _deals: EVENT_OFFER
## True while a row of it chosen is being done.
var _answering: bool = false
## §8яц.3: the foreman's «Норма» on his man this competition (its record).
const FOREMAN_NORM := preload("res://run/foreman_norm.gd")
var _norm: RefCounted


func _init(p_port: EventsPort) -> void:
	port = p_port
	name = "EventsPart"
	# Rules §8ш: the events' knobs listed from the first frame.
	ResidentEvents.register()


## The room's resident, null with none (or freed).
func _resident() -> Resident:
	return resident if resident != null and is_instance_valid(resident) else null


## §8ш.1-2: the event of this room, drawn among the tier's not met this run (none when
## every one is met); the neighbours' tour's room its own (NeighbourTour), its stray thing the lap's.
func _pick_event() -> void:
	drop_resident()
	event_id = ResidentEvents.pick(port.live.run.level, port.live.run.events_met, MetaStore.breakthroughs(), port.live.run.rng(RunState.STREAM_TIER + 11))
	var lap := NeighbourTour.lap_of(port.plan(), port.live.run.room)
	if lap > 0:
		event_id = NeighbourTour.event_of(port.plan(), port.live.run.room)
	var forced := port.take_next_event()
	if forced != &"":
		event_id = forced
	event_stray = ResidentEvents.STRAYS[port.live.run.rng(RunState.STREAM_TIER + 12).randi_range(0, ResidentEvents.STRAYS.size() - 1)]
	if lap > 0:
		event_stray = NeighbourTour.stray_of(lap)
	if event_id != &"" and port.told_room() != null:
		port.told_room().event = event_id


## §8яр.1: the event room's template - its event drawn first, the room his own
## (EventRoom.template; the tier's ordinary one with no event).
func event_room() -> StringName:
	_pick_event()
	return EventRoom.template(port.live.run.level, event_id)


func start_event(layout: RoomLayout) -> void:
	port.open_doors()
	# §8яр.1: his room's things known as his.
	EventRoom.mark_things(port.arena())
	if event_id == &"":
		return
	var spot := _resident_spot(layout)
	var model: String = ResidentEvents.MODELS.get(event_id, "creep_blades")
	var thing: Array = ResidentEvents.THINGS.get(event_id, [])
	# §8ш.3: the stray thing alone - its prop, no one by it.
	if event_id == ResidentEvents.STRAY_THING:
		model = ""
		thing = ResidentEvents.STRAY_PROPS.get(event_stray, [])
	resident = Resident.new().setup(event_id, model, thing, port.hero())
	resident.name = "Resident"
	resident.position = Vector3(spot.x, 0.0, spot.y)
	# §8ш.7: his steps on free floor; his name over him from afar.
	resident.layout = layout
	resident.title = Strings.of(ResidentEvents.key(event_id, "NAME", event_stray))
	port.arena().add_child(resident)
	resident.face(Vector3(layout.player_spawn.x - spot.x, 0.0, layout.player_spawn.y - spot.y))
	resident.talk_asked.connect(on_resident_talk)
	if event_id == ResidentEvents.STRAY_THING:
		_stray_board()


## §8ш.7: the stray thing's room - one of the Housekeeper's board lines
## (NeighbourTalks.stray_board_line) first on the room's boards as it is entered.
func _stray_board() -> void:
	var text := NeighbourTalks.stray_board_line(port.live.run.rng(RunState.STREAM_TIER + 16))
	if text.is_empty():
		return
	for board in get_tree().get_nodes_in_group(LedBoard.GROUP):
		if port.arena().is_ancestor_of(board) and board is LedBoard:
			(board as LedBoard).queue.push_front(text)
	if port.told_room() != null:
		port.told_room().stray_board = text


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
	port.set_free_reorder(false)
	foreman_fight = false
	if resident != null and is_instance_valid(resident):
		resident.queue_free()
	resident = null
	if talk != null:
		talk.end()
		talk.drop()
	talk = null
	event_id = &""


## The resident's talk going on (its call taken by the stage and still playing).
func talk_running() -> bool:
	return talk != null and talk.is_running()


## E by him: his lines, then the deals. A neighbour's meeting talk the first time of all
## the runs (heard once its last line passed), a greeting after (NeighbourTalks); on the
## neighbours' tour by its lap (NeighbourTour.meeting_of); the stray thing its own lines.
## E by him again: after «Уйти» a greeting and his deals again (not the meeting talk),
## after his deal his short line (NeighbourTalks.again), no deals: nothing given twice.
func on_resident_talk() -> void:
	var who := _resident()
	if who == null or who.quiet or talk_running():
		return
	var id := event_id
	# The E that shut his talk (the deals' screen's, the line's) opens no other.
	if MODAL_HOLD.shut_now_in(get_tree()):
		return
	var cue := STAGE_CUE.new(STAGE_CUE.TALK)
	cue.title = Strings.of(ResidentEvents.key(id, "NAME", event_stray))
	cue.hero = port.hero()
	# The neighbours' portraits: his; the stray thing has none.
	cue.portrait = NeighbourTalks.portrait_of(id)
	var rng := port.live.run.rng(RunState.STREAM_TIER + 17)
	if who.deal != &"":
		cue.again = NeighbourTalks.again(id, event_stray, rng)
		if cue.again.is_empty():
			return
		cue.say = STAGE_CUE.SAY_AGAIN
	elif NeighbourTalks.is_neighbour(id):
		var meeting := NeighbourTalks.GREET if who.talked else NeighbourTour.meeting_of(port.plan(), port.live.run.room)
		cue.entries = NeighbourTalks.opening(id, rng, meeting)
		cue.say = STAGE_CUE.SAY_ENTRIES
	else:
		cue.lines = ResidentEvents.lines(id, event_stray)
	cue.lines_done.connect(offer_event)
	cue.heard.connect(func() -> void: NeighbourTalks.set_heard(id))
	talk = cue
	stage_due.emit(cue)
	if not cue.taken():
		cue.pass_by()


## §8ш.3 with §8ш.6: the rows of the event of the room - [{id, text, on}] (its
## options' texts with their numbers; «Уйти» the screen's own).
func event_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	match event_id:
		ResidentEvents.MOONSHINE:
			# The hero all but whole - a swap of an upgrade, not his drink.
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
			rows.append(_event_row(&"opt_1", [price], port.live.run.scrap >= price))
		ResidentEvents.SNITCH:
			var price := roundi(ResidentEvents.tuned(&"event/snitch/price"))
			rows.append(_event_row(&"opt_1", [price], port.live.run.scrap >= price))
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
			rows.append(_event_row(&"opt_1", [], port.drum() != null and port.drum().is_enabled()))
			var room := _fists_room()
			if room <= 0.0001:
				rows.append(_event_row(&"opt_2", [], false, ResidentEvents.key(event_id, "OPT_2_CAP")))
			else:
				rows.append(_event_row(&"opt_2", [roundi(ResidentEvents.tuned(&"event/off_shift/hp")), roundi(minf(room, ResidentEvents.tuned(&"event/off_shift/fists") / 100.0) * 100.0)]))
	if event_id == ResidentEvents.RADIO:
		rows.append(_event_row(&"opt_2", [roundi(ResidentEvents.tuned(&"event/radio/wave_hp")), roundi(ResidentEvents.tuned(&"event/radio/wave_choice"))], not _passives_free().is_empty()))
	return rows


## The numbers on the stray thing's row - the notebook none (its gift
## said after «Открыть»), the drip its health and psychosis, the jacket its psychosis.
func _stray_numbers() -> Array:
	match event_stray:
		&"NOTEBOOK":
			return []
		&"DRIP":
			return [roundi(ResidentEvents.tuned(&"event/stray_thing/drip_heal")), roundi(ResidentEvents.tuned(&"event/stray_thing/drip_psychosis"))]
	return [roundi(ResidentEvents.tuned(&"event/stray_thing/psychosis"))]


## The moonshiner swaps - the hero's health event/moonshine/swap_from of its
## most or more, an upgrade taken to give up.
func _moonshine_swaps() -> bool:
	var health := port.player_health()
	if health == null or health.max_hp <= 0.0 or port.swap_choices().is_empty():
		return false
	return health.hp >= health.max_hp * ResidentEvents.tuned(&"event/moonshine/swap_from") - 0.001


## The moonshiner's swap - his own, once (PurchasesPart.open_moonshine_swap).
func _moonshine_swap(deal: EventDeal) -> void:
	deal.swap = true
	port.open_moonshine_swap()


## §8ш.6: what the fists may still gain (a share) under TierRewards.punch_cap() with the
## run's and this tier's.
func _fists_room() -> float:
	return maxf(TierRewards.punch_cap() - port.live.run.punch - port.live.run.punch_tier, 0.0)


## The drum's chambers holding an augmentation (the storekeeper takes one).
func augment_chambers_held() -> Array[int]:
	var out: Array[int] = []
	if port.drum() == null:
		return out
	for chamber in port.drum().drum.chamber_count():
		var id := port.drum().drum.module_at(chamber)
		if id != ModuleDb.NONE and (ModuleDb.augment_actives().has(id) or ModuleDb.passive_ids().has(id)):
			out.append(chamber)
	return out


## The passive augmentations the drum has not got (the radio's wave).
func _passives_free() -> Array[StringName]:
	var out: Array[StringName] = []
	if port.drum() == null:
		return out
	var held := port.drum().drum.module_ids()
	var only := Styles.modules_only(port.live.run)  # §8яс.18: a run of one style.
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
## False when there is no such open choice. «Уйти» leaves his deals open to come
## back to; a deal taken is his last (Resident.deal).
func choose_event(choice: StringName) -> bool:
	var who := _resident()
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
	port.live.run.events_met[event_id] = String(choice)
	var deal := EventDeal.new()
	deal.event = event_id
	deal.choice = choice
	if choice != ResidentEvents.LEAVE:
		_do_event(choice, deal)
	event_done.emit(deal)
	if choice == ResidentEvents.LEAVE:
		if talk != null:
			talk.end()
		return true
	if talk != null:
		var after := Strings.of(ResidentEvents.key(event_id, "AFTER_" + String(choice).trim_prefix("opt_"), event_stray))
		# §8ш.7: the stray thing's line waits for the leak a moment (none once his room is left: the call dropped).
		if event_id == ResidentEvents.STRAY_THING:
			var cue := talk
			get_tree().create_timer(STRAY_AFTER_SEC, false).timeout.connect(func() -> void: cue.after(after))
		else:
			talk.after(after)
	return true


## The deal `choice` of the room's event, written into `deal` as it goes.
func _do_event(choice: StringName, deal: EventDeal) -> void:
	match [event_id, choice]:
		[ResidentEvents.MOONSHINE, &"opt_1"]:
			deal.hp_gained = port.heal_told(ResidentEvents.tuned(&"event/moonshine/heal"))
			_event_psychosis(ResidentEvents.tuned(&"event/moonshine/psychosis"), deal)
		[ResidentEvents.MOONSHINE, &"opt_2"]: _moonshine_swap(deal)
		[ResidentEvents.RADIO, &"opt_1"]:
			_event_pay_hp(ResidentEvents.tuned(&"event/radio/tune_hp"), deal)
			_event_psychosis(-ResidentEvents.tuned(&"event/radio/tune_psychosis"), deal)
		[ResidentEvents.QUEUE, &"opt_1"]:
			_event_pay_scrap(roundi(ResidentEvents.tuned(&"event/queue/price")), deal)
			var ids := Upgrades.draw(port.live.run.upgrades, port.live.run.rng(RunState.STREAM_UPGRADE + 50 + port.next_upgrade_draw()), port.run_perks(), Styles.held_back(port.live.run, true))
			if not ids.is_empty():
				port.grant_upgrade(ids[0])
				deal.upgrade = ids[0]
				_give_card(ids[0])
		[ResidentEvents.SNITCH, &"opt_1"]:
			_event_pay_scrap(roundi(ResidentEvents.tuned(&"event/snitch/price")), deal)
			port.live.run.bare_elites += 1
		[ResidentEvents.SNITCH, &"opt_2"]:
			var reward := roundi(ResidentEvents.tuned(&"event/snitch/reward"))
			port.add_scrap(reward)
			deal.scrap += reward
			port.live.run.extra_waves += 1
		[ResidentEvents.RADIO, &"opt_2"]:
			_event_pay_hp(ResidentEvents.tuned(&"event/radio/wave_hp"), deal)
			var passives := _passives_free()
			var rng := port.live.run.rng(RunState.STREAM_AUGMENT + 50 + port.next_augment_draw())
			var ids: Array[StringName] = []
			while ids.size() < roundi(ResidentEvents.tuned(&"event/radio/wave_choice")) and not passives.is_empty():
				ids.append(passives.pop_at(rng.randi_range(0, passives.size() - 1)))
			# §8яу.5: a choice of augmentations - each card overclocked by the chance.
			var chance := port.overclock_chance()
			_offer_event_augments(ids, false, OVERCLOCK.roll(ids, chance, rng) if chance > 0.0 else ([] as Array[StringName]))
		[ResidentEvents.GRANNY, &"opt_1"]:
			_event_pay_hp(ResidentEvents.tuned(&"event/granny/hp"), deal)
			var ids := Styles.draw_upgrades(port.live.run, port.live.run.rng(RunState.STREAM_UPGRADE + 50 + port.next_upgrade_draw()), port.run_perks())
			if not ids.is_empty():
				port.roll_levels(ids)
				port.open_upgrade_choice(ids)
		[ResidentEvents.STOREKEEPER, &"opt_1"]:
			var hot: Array[StringName] = []
			var ids := Augments.draw_offer(port.drum().drum, port.live.run.rng(RunState.STREAM_AUGMENT + 50 + port.next_augment_draw()), roundi(ResidentEvents.tuned(&"event/storekeeper/choice")), port.run_pool(), Styles.leading(port.live.run), 1, port.overclock_chance(), hot, Styles.modules_only(port.live.run))
			_offer_event_augments(ids, true, hot)
		[ResidentEvents.OFF_SHIFT, &"opt_1"]:
			port.set_free_reorder(true)
		[ResidentEvents.OFF_SHIFT, &"opt_2"]:
			_event_pay_hp(ResidentEvents.tuned(&"event/off_shift/hp"), deal)
			var gain := minf(_fists_room(), ResidentEvents.tuned(&"event/off_shift/fists") / 100.0)
			port.live.run.punch_tier += gain
			deal.fists = gain
			port.apply_reward_modifiers()
		[ResidentEvents.FOREMAN, &"opt_1"]:
			_foreman_deal(deal)
		[ResidentEvents.STRAY_THING, &"opt_1"]:
			_stray_deal(deal)
			_stray_leak(deal)
		[ResidentEvents.RED_CORNER, &"opt_1"]:
			_event_psychosis(-ResidentEvents.tuned(&"event/red_corner/psychosis"), deal)
			_event_pay_scrap(roundi(float(port.live.run.scrap) * ResidentEvents.tuned(&"event/red_corner/scrap_share") / 100.0), deal)


## §8ш.3: the card of upgrade `id` a deal gave, shown till closed so the player sees what came - the second step of
## his deals' offer being answered (Events.card_shown: its sound).
func _give_card(id: StringName) -> void:
	var card := Styles.marked(Upgrades.card(port.live.run, id), port.live.run)
	if _answering:
		_deals.card = card
	Events.card_shown.emit(Strings.of(ResidentEvents.key(event_id, "NAME", event_stray)), card)


## The stray thing's own deal - the drip health for psychosis, the notebook its
## gift drawn by the run's seed, the jacket psychosis.
func _stray_deal(deal: EventDeal) -> void:
	match event_stray:
		&"DRIP":
			deal.hp_gained = port.heal_told(ResidentEvents.tuned(&"event/stray_thing/drip_heal"))
			_event_psychosis(ResidentEvents.tuned(&"event/stray_thing/drip_psychosis"), deal)
		&"NOTEBOOK":
			_notebook_gift(deal)
		_:
			_event_psychosis(ResidentEvents.tuned(&"event/stray_thing/psychosis"), deal)


## The notebook's gift (ResidentEvents.NOTEBOOK_GIFTS) by the run's seed -
## health or armour on their most for the run (the run's lasting rewards), psychosis
## up, scrap - said by a caption as it is given (EVENT_STRAY_NOTEBOOK_GOT_<WHAT>).
func _notebook_gift(deal: EventDeal) -> void:
	var gift := ResidentEvents.notebook_gift(port.live.run.rng(RunState.STREAM_TIER + 18))
	var amount := ResidentEvents.notebook_amount(gift)
	deal.gift = gift
	match gift:
		&"hp":
			# On player/max_hp: the hero follows it and heals by the gain.
			port.live.run.max_hp += amount
			port.apply_reward_modifiers()
			deal.hp_max = amount
		&"armor":
			port.live.run.armor += amount
			port.apply_reward_modifiers()
			port.refill_armor()
			deal.armor = amount
		&"psychosis":
			_event_psychosis(amount, deal)
		&"scrap":
			port.add_scrap(roundi(amount))
			deal.scrap += roundi(amount)
	Events.caption_requested.emit(Strings.of(StringName("EVENT_STRAY_NOTEBOOK_GOT_" + String(gift).to_upper())) % roundi(amount), Events.CAPTION_INFO)


## §8ш.3: the stray thing touched - a note from reality (§8ч; §8ч.6: at the
## thing, at once), the board a leak.
func _stray_leak(deal: EventDeal) -> void:
	port.drop_reality_note()
	deal.reality_note = true
	var leaks := LedBoard.leaks_at(MetaStore.breakthroughs())
	if leaks.is_empty():
		return
	var text := Strings.of(leaks[port.live.run.rng(RunState.STREAM_TIER + 13).randi_range(0, leaks.size() - 1)])
	# §8ш.7: the board's line cut, the leak at once with its glitch.
	for board in get_tree().get_nodes_in_group(LedBoard.GROUP):
		if port.arena().is_ancestor_of(board) and board is LedBoard:
			(board as LedBoard).leak_now(text)
	deal.leak = text


## §8ш.3: the foreman's deal - the competition after his line, one on one with an
## elite shock-worker; on the neighbours' tour (no enemy there) its prize after
## his line, no rival.
func _foreman_deal(deal: EventDeal) -> void:
	var then: Callable = start_foreman_fight
	if NeighbourTour.lap_of(port.plan(), port.live.run.room) > 0:
		then = foreman_prize
	else:
		deal.fight = true
	if talk != null and talk.taken():
		talk.finished.connect(then.unbind(1), CONNECT_ONE_SHOT)
	else:
		then.call_deferred()


## §8ш.3: the foreman's competition - the room shut, an elite shock-worker
## through its way in; its fall (_on_room_cleared) the prize.
func start_foreman_fight() -> void:
	if port.room_type() != Tiers.EVENT or port.live.state != EventsPort.LIVE.State.CLEARED or port.enemy_scene(Roles.SHOCK) == null:
		return
	foreman_fight = true
	# No talk with him while his man fights the hero.
	if _resident() != null:
		_resident().quiet = true
	for door in port.arena().get_doors():
		door.close()
	var wave := WaveDef.new()
	wave.add(port.enemy_scene(Roles.SHOCK), 1, 1)
	# §8ш.7: the elite keeps its shield (no snitch's word on it); §8яц.3: «Норма» on him.
	port.waves().bare_elites = 0
	_norm = FOREMAN_NORM.new()
	port.waves().enemy_spawned.connect(func(enemy: Node3D) -> void: _norm.call(&"apply", enemy), CONNECT_ONE_SHOT)
	port.to_state(EventsPort.LIVE.State.FIGHT)
	port.waves().start([wave] as Array[WaveDef], port.arena(), port.hero(), port.live.run.rng(RunState.STREAM_SPAWNS + 7))
	port.update_drum()


## §8ш.3: the foreman's competition won - +event/foreman/scrap and a choice of
## upgrades; the doors open.
func foreman_prize() -> void:
	foreman_fight = false
	if _resident() != null:
		_resident().quiet = false
	var scrap := roundi(ResidentEvents.tuned(&"event/foreman/scrap"))
	port.add_scrap(scrap)
	port.open_doors()
	var deal := EventDeal.new()
	deal.event = ResidentEvents.FOREMAN
	deal.choice = &"won"
	deal.scrap = scrap
	# §8яц.3: the fight's seconds, his blows and damage, his shield broken.
	if _norm != null:
		var norm: Dictionary = _norm.call(&"record")
		deal.competed = true
		deal.fight_sec = norm["fight_sec"]
		deal.hits = norm["hits"]
		deal.hero_damage = norm["hero_damage"]
		deal.shield_broken = norm["shield_broken"]
		_norm = null
	event_done.emit(deal)
	var ids := Styles.draw_upgrades(port.live.run, port.live.run.rng(RunState.STREAM_UPGRADE + 50 + port.next_upgrade_draw()), port.run_perks())
	if not ids.is_empty():
		port.roll_levels(ids)
		port.open_upgrade_choice(ids)


## §8ш.3: a choice of augmentations `ids` from a deal (the radio's, the
## storekeeper's - `swap`: into a chamber holding one, nothing for the old one);
## `hot` those of it drawn overclocked (§8яу.5).
func _offer_event_augments(ids: Array[StringName], swap: bool, hot: Array[StringName]) -> void:
	if ids.is_empty() or port.drum() == null:
		return
	port.open_augment_choice(ids, hot, swap)


## A price in the run's scrap (it is banked as it comes: the save's goes too).
func _event_pay_scrap(amount: int, deal: EventDeal) -> void:
	var cut := clampi(amount, 0, port.live.run.scrap)
	port.live.run.scrap -= cut
	MetaStore.add_scrap(-cut)
	deal.scrap -= cut


## §8ш.3: a price in health that never kills (no lower than 1).
func _event_pay_hp(amount: float, deal: EventDeal) -> void:
	var health := port.player_health()
	if health == null or amount <= 0.0:
		return
	var before := health.hp
	var hit := HitInfo.make(amount, HitInfo.KIND_AREA, null)
	hit.true_damage = true
	hit.non_lethal = true
	health.apply_hit(hit)
	deal.hp_paid = before - health.hp


## The loop's psychosis `amount` (up, or down with a minus), written into `deal`.
func _event_psychosis(amount: float, deal: EventDeal) -> void:
	if port.drum() == null:
		return
	if amount >= 0.0:
		port.add_psychosis_flat(amount)
		deal.psychosis += amount
	else:
		deal.psychosis -= port.drum().relieve(-amount)


## The deals of the event offered (П11: offer_due): a row chosen on its screen is choose_event's. Taken by nobody (no
## interface) it closes and nothing is chosen: his deals stay open (choose_event).
func offer_event() -> void:
	_deals = EVENT_OFFER.new(Strings.of(ResidentEvents.key(event_id, "NAME", event_stray)), event_rows())
	_deals.chosen.connect(_on_deal_chosen)
	offer_due.emit(_deals)
	_deals.after_sent()


## A row of his deals' offer chosen: choose_event's, the card it gives on the offer.
func _on_deal_chosen(choice: StringName) -> void:
	_answering = true
	choose_event(choice)
	_answering = false
