## Extension probe «a new card» (test_extension_card.gd): a stand-in card's table - one row of the agile style, its
## knob by level with its trait, its line's number and its modifier (its words are the test's own: tests/stubs/words.gd). Joins StyleCards' registry at run time (register_table).
extends CardTable

const ID := &"probe_card"
const KEY := &"upgrade/probe_card"
const ROWS: Array[Dictionary] = [
	{"id": ID, "style": &"agile"},
]
## Its share of a crit's chance at upgrade/power 1: 10 / 20 / 30 % (15 / 30 / 45 % at the game's 1.5).
const TUNING: Dictionary[StringName, float] = {
	KEY: 0.1,
	&"upgrade/probe_card_l2": 0.2,
	&"upgrade/probe_card_l3": 0.3,
}
const KNOB_TRAITS: Dictionary[StringName, StringName] = {KEY: Knob.CARD_ADD}


func _init() -> void:
	super(ROWS, TUNING, KNOB_TRAITS)


func _numbers(id: StringName, at: Dictionary) -> Dictionary:
	return {"share": Strings.percent(Upgrades.powered(KEY, at))} if id == ID else {}


func apply(taken: Dictionary, add: Callable) -> void:
	if holds(taken, ID):
		add.call(&"crit/chance", Tuning.Op.ADD, Upgrades.powered(KEY, taken))


## Taken, it overclocks the drum's first chamber.
func on_drum(_id: StringName, drum: Drum) -> int:
	return 0 if drum.overclock(drum.own_chamber()) else -1
