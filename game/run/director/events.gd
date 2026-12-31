## The residents' events (rules §8ш): which one a room has, the resident in it, his talk, his deals offered. What his
## deals are is his own file's (ResidentDeal, run/residents/), called by its hooks; the port his deal sees is kept here.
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
const STAGE_CUE := preload("res://core/stage_cue.gd")
const MODAL_HOLD := preload("res://core/modal_hold.gd")
const EventsPort := preload("res://run/director/events_port.gd")
const EVENT_OFFER := preload("res://run/director/event_offer.gd")
const CARD_OFFER := preload("res://run/director/card_offer.gd")

var port: EventsPort
## Rules §8ш: the room's resident, his talk (the last call for it on the stage), his event (&"" none) and its deal.
var resident: Resident
var talk: STAGE_CUE
var event_id: StringName = &""
var deal: ResidentDeal
## §8ш.3: a fight of his deal's own on in his room - on fists: the drum is off (the run's fight part).
var deal_fight: bool = false
## The deals still acting past their rooms (ResidentDeal.acting).
var _acting: Array[ResidentDeal] = []
## His deals' offer sent last (its card the queue's deal gives, §8ш.3, set as it is answered); null before.
var _deals: EVENT_OFFER
## True while a row of it chosen is being done.
var _answering: bool = false
## A deal's caption waiting for the cleared room's own to be said (say_word); "" none.
var _word: String = ""


func _init(p_port: EventsPort) -> void:
	port = p_port
	name = "EventsPart"
	# Rules §8ш: the events' knobs listed from the first frame.
	ResidentEvents.register()
	var deals := port.deals
	deals.on_quiet_room = func() -> bool: return port.room_type() == Tiers.EVENT and port.live.state == EventsPort.LIVE.State.CLEARED
	deals.on_open_doors = port.open_doors
	deals.on_start_fight = _start_fight
	deals.on_after_talk = _after_talk
	deals.on_told = event_done.emit
	deals.on_show_card = _show_card
	deals.on_choose = _choose
	deals.on_board_line = _board_line
	deals.on_say_after_room = _say_after_room
	deals.on_board_leak = func(text: String) -> void:
		for board in _boards():
			board.leak_now(text)


## The room's resident, null with none (or freed).
func _resident() -> Resident:
	return resident if resident != null and is_instance_valid(resident) else null


## §8ш.1-2: the event of this room, drawn among the tier's not met this run that have a deal to take now (none when
## there is no such one); the neighbours' tour's room its own (NeighbourTour), its stray thing the lap's.
func _pick_event() -> void:
	drop_resident()
	event_id = ResidentEvents.pick(port.live.run.level, port.live.run.events_met, MetaStore.breakthroughs(), port.live.run.rng(RunState.STREAM_TIER + 11), _has_deal)
	var lap := NeighbourTour.lap_of(port.plan(), port.live.run.room)
	if lap > 0:
		event_id = NeighbourTour.event_of(port.plan(), port.live.run.room)
	var forced := port.take_next_event()
	if forced != &"":
		event_id = forced
	var one := ResidentEvents.def(event_id)
	if one == null:
		event_id = &""
		return
	deal = ResidentDeal.make(one, port.deals_now(), _pick_stray(one, lap))
	if port.told_room() != null:
		port.told_room().event = event_id


## §8яяг.10: `id` has a deal to take as the run and its drum stand now (ResidentDeal.has_open).
func _has_deal(id: StringName) -> bool:
	var one := ResidentEvents.def(id)
	return ResidentDeal.make(one, port.deals_now(), _pick_stray(one, 0)).has_open()


## §8ш.3: which of its things a thing's room has (ResidentDef.strays) - by the run's seed, on the tour the lap's; &""
## for a resident.
func _pick_stray(one: ResidentDef, lap: int) -> StringName:
	if one.strays.is_empty():
		return &""
	var things := one.strays.keys()
	return NeighbourTour.stray_of(lap) if lap > 0 else things[port.live.run.rng(RunState.STREAM_TIER + 12).randi_range(0, things.size() - 1)]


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
	# §8ш.3: a thing alone - its prop, no one by it.
	resident = Resident.new().setup(event_id, deal.def.model, deal.def.thing_of(deal.stray), port.hero())
	resident.name = "Resident"
	resident.position = Vector3(spot.x, 0.0, spot.y)
	# §8ш.7: his steps on free floor; his name over him from afar.
	resident.layout = layout
	resident.title = _title()
	port.arena().add_child(resident)
	resident.face(Vector3(layout.player_spawn.x - spot.x, 0.0, layout.player_spawn.y - spot.y))
	resident.talk_asked.connect(on_resident_talk)
	deal.entered()


## His name over his talk and his deals.
func _title() -> String:
	return Strings.of(deal.def.key("NAME", deal.stray))


## The room's boards.
func _boards() -> Array[LedBoard]:
	var out: Array[LedBoard] = []
	for board in get_tree().get_nodes_in_group(LedBoard.GROUP):
		if board is LedBoard and port.arena().is_ancestor_of(board):
			out.append(board as LedBoard)
	return out


## §8ш.7: `text` first on the room's boards as it is entered (the stray thing's).
func _board_line(text: String) -> void:
	for board in _boards():
		board.queue.push_front(text)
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
	if deal != null:
		deal.left()
		if deal.acting():
			_acting.append(deal)
	deal = null
	deal_fight = false
	if resident != null and is_instance_valid(resident):
		resident.queue_free()
	resident = null
	if talk != null:
		talk.end()
		talk.drop()
	talk = null
	event_id = &""


# --- the deals past their rooms ---------------------------------------------------------------------------------------

## The decree a deal lays on the fighting room of `type` that begins with none of its own; &"" none.
func lay_decree(type: StringName) -> StringName:
	for each in _acting:
		var id := each.decree_on(type)
		if id != &"":
			_forget_done()
			return id
	return &""


## A fighting room of the tier cleared, its rewards not laid yet: a deal's prize for it.
func fight_cleared() -> void:
	for each: ResidentDeal in _acting.duplicate():
		each.fight_cleared()
	_forget_done()


## The tier's boss down, the run going on (the bosses' tier_won).
func boss_beaten() -> void:
	for each: ResidentDeal in _acting.duplicate():
		each.boss_beaten()
	_forget_done()


## A deal's caption after a fight's scrap; after a boss it waits for «ЯРУС ПРОЙДЕН» (the bosses' tier_done_told).
func _say_after_room(text: String) -> void:
	_word = text
	if port.room_type() != Tiers.BOSS:
		get_tree().create_timer(Events.CAPTION_SEC, false).timeout.connect(say_word)


func say_word() -> void:
	if _word != "":
		Events.caption_requested.emit(_word, Events.CAPTION_INFO)
		_word = ""


## The tier is over, its stairs' rest done (`goes_on`), or the run is: the deals' terms end, their knobs go; what a deal
## still owes for the next fight goes with the run alone.
func end_terms(goes_on: bool) -> void:
	for each: ResidentDeal in _acting.duplicate():
		each.term_over(goes_on)
	Tuning.remove_modifiers(ResidentDeal.SOURCE)
	_word = ""
	_forget_done()
	if not goes_on:
		_acting.clear()


func _forget_done() -> void:
	_acting = _acting.filter(func(each: ResidentDeal) -> bool: return each.acting())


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
	cue.title = _title()
	cue.hero = port.hero()
	# The neighbours' portraits: his; the stray thing has none.
	cue.portrait = NeighbourTalks.portrait_of(id)
	var rng := port.live.run.rng(RunState.STREAM_TIER + 17)
	if who.deal != &"":
		cue.entries = NeighbourTalks.again(id, deal.stray, rng)
		if cue.entries.is_empty():
			return
		cue.say = STAGE_CUE.SAY_AGAIN
	elif NeighbourTalks.is_neighbour(id):
		var meeting := NeighbourTalks.GREET if who.talked else NeighbourTour.meeting_of(port.plan(), port.live.run.room)
		cue.entries = NeighbourTalks.opening(id, rng, meeting, _offers_instead())
		cue.say = STAGE_CUE.SAY_ENTRIES
	else:
		cue.lines = ResidentEvents.lines(id, deal.stray)
	cue.lines_done.connect(offer_event)
	cue.heard.connect(func() -> void: NeighbourTalks.set_heard(id))
	talk = cue
	stage_due.emit(cue)
	if not cue.taken():
		cue.pass_by()


## §8ш.3 with §8ш.6: the rows of the event of the room - [{id, text, on, instead}] (its options' texts with their
## numbers, ResidentDeal.offered; «Уйти» the screen's own).
func event_rows() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if deal != null:
		for row in deal.offered():
			out.append({"id": row.id, "text": row.text, "on": row.on, "instead": row.instead})
	return out


## Which other offer his deals hold in place of an ordinary one now (ResidentDeal.Row.instead), "" none: his line before
## them speaks of it.
func _offers_instead() -> String:
	for row in deal.offered():
		if row.instead != "":
			return row.instead
	return ""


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
	var made := EventDeal.new()
	made.event = event_id
	made.choice = choice
	made.instead = str(row.get("instead", ""))
	if choice != ResidentEvents.LEAVE:
		deal.take(choice, made)
	event_done.emit(made)
	if choice == ResidentEvents.LEAVE:
		if talk != null:
			talk.end()
		return true
	if talk != null:
		_say_after(NeighbourTalks.after(event_id, choice, deal.stray, made.instead), deal.after_wait())
	return true


## His line after the deal, `wait` seconds later (§8ш.7: the stray thing's waits for its leak; none once his room is
## left: the call dropped).
func _say_after(said: Array[Dictionary], wait: float) -> void:
	if wait <= 0.0:
		talk.after(said)
		return
	var cue := talk
	get_tree().create_timer(wait, false).timeout.connect(func() -> void: cue.after(said))


# --- what his deal asks of the room (ResidentDeal.port) --------------------------------------------------------------

## `then` once his line after the deal is said; at the frame's end with nobody saying it.
func _after_talk(then: Callable) -> void:
	if talk != null and talk.taken():
		talk.finished.connect(then.unbind(1), CONNECT_ONE_SHOT)
	else:
		then.call_deferred()


## §8ш.3: his deal's own fight - the room shut, no talk with him while it lasts; its last one down, deal_fight_won().
func _start_fight(wave: WaveDef) -> void:
	deal_fight = true
	if _resident() != null:
		_resident().quiet = true
	for door in port.arena().get_doors():
		door.close()
	port.to_state(EventsPort.LIVE.State.FIGHT)
	port.waves().start([wave] as Array[WaveDef], port.arena(), port.hero(), port.live.run.rng(RunState.STREAM_SPAWNS + 7))
	port.update_drum()


## §8ш.3: his deal's fight won (the room's waves down): he talks again, the deal's word on it - its prize, the doors.
func deal_fight_won() -> void:
	deal_fight = false
	if _resident() != null:
		_resident().quiet = false
	if deal != null:
		deal.fight_won()


## One of `cards` chosen on the cards' screen under `title` ("": his name), the game standing still; `then` with its id.
## With no screen the first.
func _choose(cards: Array[Dictionary], then: Callable, title: String) -> void:
	if cards.is_empty():
		return
	var offer := CARD_OFFER.new(title if title != "" else _title(), cards)
	offer.fallback = offer.ids[0]
	offer.chosen.connect(func(id: StringName) -> void:
		get_tree().paused = false
		port.to_state(EventsPort.LIVE.State.CLEARED)
		then.call(id))
	port.to_state(EventsPort.LIVE.State.CHOOSE)
	get_tree().paused = true
	offer_due.emit(offer)
	offer.after_sent()


## §8ш.3: the card of upgrade `id` a deal gave, shown till closed so the player sees what came - the second step of
## his deals' offer being answered (Events.card_shown: its sound).
func _show_card(id: StringName) -> void:
	var card := Styles.marked(Upgrades.card(port.live.run, id), port.live.run)
	if _answering:
		_deals.card = card
	Events.card_shown.emit(_title(), card)


# --- his deals offered ------------------------------------------------------------------------------------------------

## The deals of the event offered (П11: offer_due): a row chosen on its screen is choose_event's. Taken by nobody (no
## interface) it closes and nothing is chosen: his deals stay open (choose_event).
func offer_event() -> void:
	_deals = EVENT_OFFER.new(_title(), event_rows())
	_deals.chosen.connect(_on_deal_chosen)
	offer_due.emit(_deals)
	_deals.after_sent()


## A row of his deals' offer chosen: choose_event's, the card it gives on the offer.
func _on_deal_chosen(choice: StringName) -> void:
	_answering = true
	choose_event(choice)
	_answering = false
