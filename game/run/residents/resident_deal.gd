## A resident's deal (rules §8ш.3; docs/engineering.md §14 П4): what he offers and what it does - one script a resident,
## res://run/residents/<id>.gd named by his row (ResidentDef.deal), its numbers event/<id>/* in its own TUNING. The
## run's events service makes it as his room begins and calls the hooks, in order: entered(), rows() as often as his
## deals are shown, take() once, fight_won() if it started a fight, left() (an override calls super()). It sees the
## run by its port alone.
class_name ResidentDeal
extends RefCounted

const PORT := preload("res://run/residents/resident_port.gd")

## A row of his deals on the screen: the choice it is (opt_n), its text, open or grey.
class Row:
	extends RefCounted

	var id: StringName
	var text: String
	var on: bool

	func _init(p_id: StringName, p_text: String, p_on: bool) -> void:
		id = p_id
		text = p_text
		on = p_on


var def: ResidentDef
var port: PORT
## Which of a thing's `strays` it is (ResidentDef.strays); drawn for every room.
var stray: StringName = &""


## The deal of `p_def` on `p_port`; one with no rows, with an error, when its script is none.
static func make(p_def: ResidentDef, p_port: PORT, p_stray: StringName) -> ResidentDeal:
	var script := load(p_def.deal) as GDScript if ResourceLoader.exists(p_def.deal) else null
	var out := script.new() as ResidentDeal if script != null else null
	if out == null:
		push_error("ResidentDeal: %s has no deal script %s" % [p_def.id, p_def.deal])
		out = ResidentDeal.new()
	out.def = p_def
	out.port = p_port
	out.stray = p_stray
	return out


# --- the hooks ----------------------------------------------------------------------------------------------------

## His room entered, he stands in it.
func entered() -> void:
	pass


## His deals now, in order (row()); «Уйти» is the screen's own.
func rows() -> Array[Row]:
	return []


## The row `choice` taken, written into `deal` as it goes. It never kills the hero.
func take(_choice: StringName, _deal: EventDeal) -> void:
	pass


## Seconds of quiet before his line after the deal.
func after_wait() -> float:
	return 0.0


## The fight it started (port.start_fight) is won.
func fight_won() -> void:
	pass


## The room left.
func left() -> void:
	pass


# --- for the deals ------------------------------------------------------------------------------------------------

## The row `choice` with `numbers` in its text - EVENT_<ID>_<CHOICE>, or `part`'s in its place (why it is grey).
func row(choice: StringName, numbers: Array, on: bool = true, part: String = "") -> Row:
	var text := Strings.of(def.key(part if part != "" else String(choice).to_upper(), stray))
	if text.count("%d") == numbers.size() and not numbers.is_empty():
		text = text % numbers
	return Row.new(choice, text, on)


## A price in the run's scrap (it is banked as it comes: the save's goes too).
func pay_scrap(amount: int, deal: EventDeal) -> void:
	var cut := clampi(amount, 0, port.run.scrap)
	port.run.scrap -= cut
	MetaStore.add_scrap(-cut)
	deal.scrap -= cut


## Scrap given.
func give_scrap(amount: int, deal: EventDeal) -> void:
	port.add_scrap(amount)
	deal.scrap += amount


## §8ш.3: a price in health that never kills (no lower than 1).
func pay_hp(amount: float, deal: EventDeal) -> void:
	var health := port.health
	if health == null or amount <= 0.0:
		return
	var before := health.hp
	var hit := HitInfo.make(amount, HitInfo.KIND_AREA, null)
	hit.true_damage = true
	hit.non_lethal = true
	health.apply_hit(hit)
	deal.hp_paid = before - health.hp


## The loop's psychosis `amount` (up, or down with a minus).
func psychosis(amount: float, deal: EventDeal) -> void:
	if port.drum == null:
		return
	if amount >= 0.0:
		port.add_psychosis(amount)
		deal.psychosis += amount
	else:
		deal.psychosis -= port.drum.relieve(-amount)
