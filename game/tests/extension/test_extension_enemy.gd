## Extension probe «a new enemy» (docs/tasks/112_target_plan.md §1.1; docs/engineering.md §14 П8): a stand-in enemy
## joins the game through the extension point alone and fights. Green means, with no file of the game edited:
## 1. a stand-in role (its script from Enemy, its scene from enemy_base.tscn, both under tests/extension/) is one row of
##    the roles' registry, added at run time through the registry's own entry and taken out after: its tier, its place
##    in the line (RoleDef's slot, so the next tier's force replaces it by the place, not by its name), its traits
##    (Traits), its card, its sounds;
## 2. its knobs scale with the tier by their traits (Knob.TIER_HP, Knob.TIER_DAMAGE), no list of names in Tiers;
## 3. a fighting room of its tier on the game's defaults gives it out, it hits the hero and dies to his fists; the run's
##    log counts it by its role (Actor.role) and the death screen names it (Actor.display_name), no `is` class check of
##    it anywhere.
## Owner: step 3 (the roles' rows and the tier's force by slot; step 1 closes the bus and the traits, places 10-15).
extends TestCase

const ROLE := &"probe_enemy"


func test_a_new_enemy_joins_by_its_role_row_and_fights() -> bool:
	pending("task 112 step 3: the roles take a row at run time; the force places %s by its slot" % ROLE)
	return true
