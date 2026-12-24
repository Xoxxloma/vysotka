## Extension probe «a new screen» (docs/tasks/112_target_plan.md §1.7; docs/engineering.md §14 П6, П8, П11): a stand-in
## choice screen is offered, shown and answered through the extension point alone. Green means, with no file of the game
## edited:
## 1. a stand-in service of the run makes an Offer of its own kind (ids, lines, a fallback) and sends it by the live
##    run's one signal (offer_due); the screen is a script under tests/extension/ with its ModalHold, one row of the
##    interface's registry «kind -> screen», given at run time through the registry's own entry and taken back after;
## 2. the overlay bound to that live run opens that screen for the offer, the game stands still while it is up and its
##    ModalHold holds what lies under it, the screen answers offer.choose(id) and the service hears it; the windows'
##    one action of going back (back: the bot's, the chaos test's) closes it with no choice;
## 3. with no interface the offer passes by: its fallback chosen - the run goes on.
## Owner: step 5 (Offer and the screens' registry, ModalHold on every window; no signal or go-between on the director).
extends TestCase

const SCREENS := preload("res://ui/screens.gd")
const MODAL_HOLD := preload("res://core/modal_hold.gd")
const PROBE_LIVE := preload("res://tests/extension/probe_live.gd")
const PROBE_SCREEN := preload("res://tests/extension/probe_screen.gd")
const KIND := &"probe_screen"
const PATH := "res://tests/extension/probe_screen.gd"


func cleanup() -> void:
	SCREENS.take(KIND)
	tree.paused = false
	super()


func test_a_new_screen_is_offered_shown_and_answered() -> bool:
	check(not SCREENS.kinds().has(KIND), "control: no row of its kind yet")
	check(SCREENS.give(KIND, PATH), "its row given through the registry's own entry")
	check(SCREENS.kinds().has(KIND) and SCREENS.path_of(KIND) == PATH, "the registry's rows have it")
	var live := PROBE_LIVE.new()
	add_node(live)
	var overlay := RunOverlay.new()
	add_node(overlay)
	overlay.bind(live)
	var screen := overlay.screen(KIND) as PROBE_SCREEN
	check(screen != null, "the overlay made its screen by its row")
	if screen == null:
		return true
	var heard: Array[StringName] = []
	var offer := _offer()
	offer.chosen.connect(func(id: StringName) -> void: heard.append(id))
	live.send(offer)
	check(offer.taken() and screen.is_open(), "the overlay opened its screen for the offer")
	check(tree.paused, "the game stands still while it is up")
	check(MODAL_HOLD.holds(tree), "its ModalHold holds what lies under it")
	check(screen.choose(&"right"), "a row chosen on it")
	check_eq(heard, [&"right"] as Array[StringName], "the service heard the screen's answer")
	check(not screen.is_open() and not tree.paused, "shut, the game on")
	var second := _offer()
	live.send(second)
	check(screen.is_open(), "control: open again for the next")
	screen.back()
	check(second.answered() and not screen.is_open(), "the windows' one action of going back closes it, no choice")
	SCREENS.take(KIND)
	check(not SCREENS.kinds().has(KIND), "taken back")
	var alone := PROBE_LIVE.new()
	add_node(alone)
	var unseen: Array[StringName] = []
	var third := _offer()
	third.chosen.connect(func(id: StringName) -> void: unseen.append(id))
	alone.send(third)
	check(not third.taken(), "no interface: nobody took it")
	check_eq(unseen, [&"left"] as Array[StringName], "it passed by: its fallback chosen")
	return true


## An offer of the probe's own kind: two rows, the left one its fallback.
func _offer() -> Offer:
	var offer := Offer.new(KIND)
	offer.ids = [&"left", &"right"] as Array[StringName]
	offer.lines = ["налево", "направо"] as Array[String]
	offer.fallback = &"left"
	return offer
