## Extension probe «a new decree» (docs/tasks/112_target_plan.md §1.4; docs/engineering.md §14 П4, П8): a stand-in
## decree rules a room through the extension point alone. Green means, with no file of the game edited:
## 1. the decree is its own script from Decree under tests/extension/ (its order and the tiers it may not go on said in
##    its own file), and its id goes into one tier's row of decrees at run time through the tiers' own entry, taken out
##    after - no constant, ORDER, FROM_TIER or NOT_ON line in decree.gd;
## 2. on the game's defaults that tier's plan lays it on a fighting room by the decrees' rules (§8ям.1), the room's sign
##    and the room's info tell it (RoomInfo.decree), its hooks run through the room's fight and its end.
## Owner: step 3 (the decree's order and bans in its file, its being open only in TierDef).
extends TestCase

const DECREE := &"probe_decree"


func test_a_new_decree_rules_a_room_by_its_file_and_the_tier_s_row() -> bool:
	pending("task 112 step 3: no ORDER/FROM_TIER/NOT_ON; a tier's row takes %s at run time" % DECREE)
	return true
