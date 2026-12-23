## Extension probe «a new card» (test_extension_card.gd): a stand-in card's table - one row of the agile style, its
## knob by level with its trait, its line and its modifier. Joins StyleCards' registry at run time (register_table).
extends CardTable

const ID := &"probe_card"
const KEY := &"upgrade/probe_card"
const ROWS: Array[Dictionary] = [
	{"id": ID, "title": "Пробная карта", "style": &"agile"},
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


func line(id: StringName, at: Dictionary) -> String:
	if id == ID:
		return "Шанс крита +%d%%." % Strings.percent(Upgrades.powered(KEY, at))
	return ""


func apply(taken: Dictionary, add: Callable) -> void:
	if holds(taken, ID):
		add.call(&"crit/chance", Tuning.Op.ADD, Upgrades.powered(KEY, taken))
