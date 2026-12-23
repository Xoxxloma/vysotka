## Extension probe «a new screen» (docs/tasks/112_target_plan.md §1.7; docs/engineering.md §14 П6, П8, П11): a stand-in
## choice screen is offered, shown and answered through the extension point alone. Green means, with no file of the game
## edited:
## 1. a stand-in service of the run makes an Offer of its own kind (ids, lines) and sends it by the run's one signal
##    (offer_due); the screen is a script under tests/extension/ with its ModalHold, one row of the interface's registry
##    «kind -> screen», added at run time through the registry's own entry and taken out after;
## 2. on the game's defaults in a cleared room the overlay opens that screen for the offer, the game stands still while
##    it is up (the overlay asks the ModalHolds, no list of screens), the screen answers offer.choose(id) and the
##    service hears it; the bot and the chaos test close it by the windows' one action;
## 3. with no interface (headless, no overlay) the offer passes by: its fallback chosen - the run goes on.
## Owner: step 5 (Offer and the screens' registry, ModalHold on every window; no signal or go-between on the director).
extends TestCase

const KIND := &"probe_screen"


func test_a_new_screen_is_offered_shown_and_answered() -> bool:
	pending("task 112 step 5: Offer by offer_due; the overlay opens %s's screen by its row" % KIND)
	return true
