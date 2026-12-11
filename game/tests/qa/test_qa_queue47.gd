## Acceptance, rules §8ш.3 (task 47.2, the author of 11 December: «пусть показывает что дает
## очередь», then «я говорил случайное улучшение как и было, просто ПОКАЗАТЬ ПОСЛЕ что
## выпало»; c374f707, game-developer's c1f407d0 over 08a11d8c): the queue shows what fell.
## - The deal as it was: «Купить место в очереди (−40 лома: случайное улучшение)», no card
##   before the payment (its price and grey row: test_qa_residents21).
## - Paid: the card that came - the upgrade the run got - shown as the choice of cards shows
##   one (its name), beside one row «Забрать», the game paused, till the player closes it:
##   E, A, Esc or a click; closed, the game runs.
## Read by game-developer's names: RunOverlay.event_choice (EventChoiceScreen: row(id),
## row_ids(), shown_card() - null before a payment and once closed, card_closed; the card's
## Label "Title"), Events.card_shown(title, card); RunDirector.resident(), event_rows().
extends "res://tests/qa/qa_base.gd"

const TIER := {
	&"run/structure": 1.0, &"tier/event_rooms": 1.0, &"wave/spawn_telegraph": 0.0,
	&"creep/damage": 0.0, &"shooter/rivet_damage": 0.0, &"brute/damage": 0.0, &"player/max_hp": 200.0,
	&"psychosis/bonus_max": 0.0,
}
const PRICE := 40
const DEAL := "Купить место в очереди (−40 лома: случайное улучшение)"
const TAKE := "Забрать"

var _closed: int = 0


## A run walked to its event room with `id`'s resident in it (test_qa_residents21's way).
func _to_the_event(first_seed: int, id: StringName) -> bool:
	for attempt in 6:
		await start_main(first_seed + attempt, TIER)
		no_hit_stop()
		director.set(&"next_event", id)
		for room in 9:
			await physics_frames(3)
			if StringName(director.room_info().get("type", &"")) == &"event":
				var until := clock.now + 2.0
				while director.call(&"resident") == null and clock.now < until:
					await physics_frames(1)
				return director.call(&"resident") != null
			await clear_room(60.0)
			await physics_frames(5)
			var kind := &""
			for k: StringName in [Door.KIND_FIGHT, Door.KIND_NEXT, Door.KIND_STAIRS, Door.KIND_FLATS, Door.KIND_VENT, Door.KIND_REST]:
				if door_of(k) != null:
					kind = k
					break
			if kind == &"" or not await walk_through(kind):
				break
		await finish()
	return false


## Beside the resident and E through his lines till the deals are up (test_qa_event_swaps30's way).
func _open_deals() -> bool:
	var who: Node3D = director.call(&"resident")
	var thing: Node3D = who.call(&"thing_node") if who.has_method(&"thing_node") else null
	var spot := Vector3.INF
	for ring: float in [1.3, 1.6, 1.0]:
		for step in 12:
			var angle := TAU * float(step) / 12.0
			var at := who.global_position + Vector3(cos(angle), 0.0, sin(angle)) * ring
			at.y = player.global_position.y
			if spot == Vector3.INF and not player.body_blocked_at(at) and (thing == null or flat_distance(at, thing.global_position) >= 1.0):
				spot = at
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
	return overlay.event_choice.is_open()


func _on_closed() -> void:
	_closed += 1


## The card's name as it shows it (the choice of cards' «name»: its quotes off).
static func _card_title(card: Control) -> String:
	var title := card.find_child("Title", true, false) as Label if card != null else null
	return title.text.strip_edges().trim_prefix("«").trim_suffix("»") if title != null else ""


## The deal as it was, no card before; paid by the keys (S to it, E): the card of the
## upgrade the run got, its name, «Забрать» alone, paused; E closes it, the game runs.
## Then the screen's other closers on the same card: Esc, A, a click.
func test_the_queue_shows_the_card_that_fell_after_paying() -> bool:
	check(await _to_the_event(47201, &"queue"), "control: the queue's event room")
	if director.call(&"resident") == null:
		await finish()
		return true
	var screen := overlay.event_choice
	if not screen.card_closed.is_connected(_on_closed):
		screen.card_closed.connect(_on_closed)
	_closed = 0
	director.run.scrap = PRICE + 25
	check(await _open_deals(), "control: E by the resident - the deals up")
	if not screen.is_open():
		await finish()
		return true
	var deal := screen.row(&"opt_1")
	check(deal != null and deal.text == DEAL, "§8ш.3 (47.2) the deal as it was: «%s»: «%s»" % [DEAL, deal.text if deal != null else "none"])
	check(screen.shown_card() == null, "§8ш.3 (47.2) no card before the payment")
	var words := Array(visible_texts(screen))
	check(not words.has(TAKE), "§8ш.3 (47.2) no «Забрать» before the payment: %s" % [words])
	var before: Dictionary = (director.run.upgrades as Dictionary).duplicate()
	var scrap := int(director.run.scrap)
	for step in 6:
		if screen.get_viewport().gui_get_focus_owner() == deal:
			break
		await press_key(KEY_S)
	check(screen.get_viewport().gui_get_focus_owner() == deal, "control: S to the deal's row")
	await press_key(KEY_E)
	await frames(3)
	check_eq(int(director.run.scrap), scrap - PRICE, "§8ш.3 the deal paid: 40 of the run's scrap")
	var got: Array[StringName] = []
	for id: StringName in director.run.upgrades:
		if int(director.run.upgrades[id]) > int(before.get(id, 0)):
			got.append(id)
	check_eq(got.size(), 1, "§8ш.3 a random upgrade came into the run: %s" % [got])
	var card := screen.shown_card()
	check(card != null and card.is_visible_in_tree(), "§8ш.3 (47.2) paid: the card that fell shown")
	check(screen.is_open() and tree.paused, "§8ш.3 (47.2) shown till closed, the game paused")
	if card != null and got.size() == 1:
		check_eq(_card_title(card), String(Upgrades.card(got[0]).get("title", "")), "§8ш.3 (47.2) the card is the upgrade the run got")
	check_eq(Array(screen.row_ids()), [&"take"], "§8ш.3 (47.2) one row beside it")
	var take := screen.row(&"take")
	check(take != null and take.text == TAKE, "§8ш.3 (47.2) the row «Забрать»: %s" % [take.text if take != null else "none"])
	var title := _card_title(card) if card != null else ""
	var shown_card: Dictionary = Upgrades.card(got[0]) if got.size() == 1 else {}
	await press_key(KEY_E)
	await frames(3)
	check(not screen.is_open() and screen.shown_card() == null, "§8ш.3 (47.2) E closes it")
	check(not tree.paused, "§8ш.3 (47.2) closed: the game runs")
	check_eq(_closed, 1, "§8ш.3 (47.2) card_closed once")
	# The other closers, on the card the queue gave.
	for closer: String in ["Esc", "A", "click"]:
		if shown_card.is_empty():
			break
		Events.card_shown.emit(title, shown_card)
		await frames(3)
		check(screen.shown_card() != null and tree.paused, "control: the card up again (for %s)" % closer)
		match closer:
			"Esc":
				await press_key(KEY_ESCAPE)
			"A":
				await press_pad(JOY_BUTTON_A)
			"click":
				var row := screen.row(&"take")
				if row != null:
					await click(row)
		await frames(3)
		check(not screen.is_open() and screen.shown_card() == null and not tree.paused, "§8ш.3 (47.2) %s closes the card, the game runs" % closer)
	await finish()
	return true
