## Extension probe «a new card» (docs/tasks/112_target_plan.md §1.3; docs/engineering.md §14 П2, П5, П8): a stand-in
## card is offered, taken and levelled through the extension point alone. Green means, with no file of the game edited:
## 1. the card is one row of its style (title, style, line, its knobs' modifiers by level), added at run time through
##    the cards' registry's own entry and taken out after; a knob it grows by level carries a Knob.CARD_* trait, no list
##    of names in the cards' levels;
## 2. on the game's defaults a room's choice of cards may offer it; taken, the run holds it (RunState: run.has_card(),
##    its level), its modifiers lie on its knobs (Tuning) and come off when the run ends; taken again, the level's;
## 3. a card with a behaviour is one more file under tests/extension/ that listens and asks run.has_card() - no flag
##    knob (*/on), no static state of the cards, no branch by its id in upgrades.gd.
## Owner: step 2 (cards as rows with modifiers; their holding in RunState with step 3).
extends TestCase

const CARD := &"probe_card"


func test_a_new_card_is_offered_taken_and_levelled_by_its_row() -> bool:
	pending("task 112 step 2: a card row with modifiers by level taken at run time offers %s" % CARD)
	return true
