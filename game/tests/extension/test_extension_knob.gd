## Extension probe «a new knob» (docs/tasks/112_target_plan.md §1.8; docs/engineering.md §5, §14 П8, П9): a stand-in
## owner's knob is found, scaled and set through the extension point alone. Green means, with no file of the game
## edited:
## 1. a stand-in owner under tests/extension/ has a knob in its TUNING and its trait beside it (KNOB_TRAITS: an enemy's
##    health, Knob.TIER_HP) - no X.register() call from another module, no list of knob names anywhere;
## 2. F1 finds the knob by itself (its value, its default) and a change in F1 reaches the owner's reading;
## 3. on the game's defaults a tier above the first scales it by its trait as every enemy's health (Tiers' scale of the
##    tier), the house's stage the same; its default read in a test by Tuning.default_of, never a literal.
## Owner: step 3 (the tiers read Knob traits in place of SCALED_HP/SCALED_DAMAGE; F1 finds knobs with no register()).
extends TestCase

const KEY := &"probe_knob/hp"


func test_a_new_knob_is_found_and_scaled_by_its_trait() -> bool:
	pending("task 112 step 3: Tiers scale %s by Knob.TIER_HP; F1 finds it with no register()" % KEY)
	return true
