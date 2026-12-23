## «Перед подъёмом» (§8а.14а) as an offer (docs/engineering.md §14 П11): the meta file's scrap, the prices of the two
## things (`prices`, in the order of `ids`), what the run bought before it (§8в.16в); the screen buys by it (buy). The
## run closes it as the screen's turn ends: another of its offers, the module's install, the climb.
## No class_name: preload("res://run/director/climb_offer.gd").
extends Offer

const KIND := &"climb"
## The things (the knob of each price: purchases' CLIMB_THINGS) and «Начать» / «Ничего не брать».
const MODULE := &"module"
const HP := &"hp"
const START := &"none"

## The meta file's scrap; what the run bought before the climb, in order (§8в.16в).
var scrap: int
var bought: Array[StringName] = []
## Health a purchase gives (meta/hp_bonus) and the purchases a run has (meta/purchases, at least 1).
var hp_bonus: int
var purchases: int
## The run's purchase of a thing (START: the climb begun): true when done.
var _buy: Callable


func _init(p_scrap: int, module_price: int, hp_price: int, p_bought: Array[StringName], p_hp_bonus: int,
		p_purchases: int, p_buy: Callable) -> void:
	super(KIND)
	ids = [MODULE, HP, START] as Array[StringName]
	prices = [module_price, hp_price, 0] as Array[int]
	scrap = p_scrap
	bought = p_bought
	hp_bonus = p_hp_bonus
	purchases = p_purchases
	_buy = p_buy


func price_of(id: StringName) -> int:
	var index := ids.find(id)
	return prices[index] if index >= 0 else 0


## The run buys `id` (START: the climb begins with nothing more); false - not done (the offer answered, or the run
## turned it down: the screen stays).
func buy(id: StringName) -> bool:
	if answered() or not ids.has(id):
		return false
	var done: bool = _buy.call(id)
	return done
