## The stand-in deed of the extension probe «a new deed» (test_extension_deed.gd): its knob and its row. The game names it
## nowhere.
extends RefCounted

const ID := &"probe_deed"
const GOAL := &"probe_deed/over"
## The shop's row it opens, one the game sells from the start.
const OPENS := &"fists"
const TUNING: Dictionary[StringName, float] = {GOAL: 12.0}
const ROW := {"measure": &"psychosis_over", "key": GOAL, "opens": [OPENS], "words": &"SHOP_TEXT_LOCKED_TIER"}
