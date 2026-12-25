## A resident's deal (rules §8ш.3; docs/engineering.md §14 П4): what he offers and what it does - one script a resident,
## res://run/residents/<id>.gd named by his row (ResidentDef.deal), its numbers event/<id>/* in its own TUNING. The
## run's events service makes it as his room begins and calls the hooks, in order: entered(), rows() as often as his
## deals are shown, take() once, fight_won() if it started a fight, left(). A deal that is still acting() as his room is
## left goes on past it: the next rooms ask it decree_on(), fight_cleared() and boss_beaten(), and term_over() ends it.
## It sees the run by its port alone.
class_name ResidentDeal
extends RefCounted

const PORT := preload("res://run/residents/resident_port.gd")
const LINES := preload("res://drum/module_lines.gd")

## EventDeal.choice past the row taken: a card chosen after it (port.choose), a debt or a prize paid later.
const PICKED := &"picked"
const PAID := &"paid"
## The source of the knobs a deal turns till the tier's end (knob()); the run takes them all off as the term is over.
const SOURCE := &"resident_deal"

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
## It lasts till the tier's end (last_till_tier_end) and the rungs of the alarm it moved (shift_alarm).
var _lasts: bool = false
var _rungs: int = 0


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


# --- past his room, while acting() ---

## It has something to do past his room.
func acting() -> bool:
	return _lasts


## The decree it lays on the fighting room of `type` that begins with none of its own; &"" none.
func decree_on(_type: StringName) -> StringName:
	return &""


## A fighting room of the tier cleared: before the room's own rewards.
func fight_cleared() -> void:
	pass


## The tier's boss down, the run going on.
func boss_beaten() -> void:
	pass


## The tier is over - on the stairs to the next one, their rest done (`goes_on`) -, or the run is. What it put on is
## taken back (an override calls super()).
func term_over(_goes_on: bool) -> void:
	port.run.alarm_shift -= _rungs
	_rungs = 0
	_lasts = false


# --- for the deals ------------------------------------------------------------------------------------------------

## The row `choice` with `numbers` (name -> number, Strings.fill) in its text - EVENT_<ID>_<CHOICE>, or `part`'s in its place (why it is grey).
func row(choice: StringName, numbers: Dictionary, on: bool = true, part: String = "") -> Row:
	return Row.new(choice, words(part if part != "" else String(choice).to_upper(), numbers), on)


## His text `part` with `numbers` in it.
func words(part: String, numbers: Dictionary = {}) -> String:
	return Strings.fill(def.key(part, stray), numbers)


## A record of the deal's own past the row taken (port.told): a card chosen after it.
func picked() -> EventDeal:
	var out := EventDeal.new()
	out.event = def.id
	out.choice = PICKED
	return out


## The card of module `id` of the drum (port.choose) as it stands there: its level held, no rise in it. `rise`: as a
## level up would make it, «было → станет».
func _module_card(id: StringName, rise: bool = false) -> Dictionary:
	var drum := port.drum.drum
	var module := ModuleDb.get_def(id)
	var card := {
		"id": id, "kind": CardKind.PASSIVE if module.passive else CardKind.ACTIVE, "title": module.title, "line": LINES.augment_line(id),
		"overclocked": drum.is_overclocked(id),
	}
	LINES.card_level(card, drum, id)
	if not rise and card.has("level"):
		var held := drum.level_of(id)
		card["level"] = held
		card["line"] = LINES.augment_line(id, held)
		card.erase("line_from")
	return card


## Knob `key` turned till the term is over.
func knob(key: StringName, op: Tuning.Op, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, op, value)


func last_till_tier_end() -> void:
	_lasts = true


## The tier's alarm `rungs` up (down with a minus) in this run till the tier's end (Alarm.rungs); the save's stays.
func shift_alarm(rungs: int, deal: EventDeal) -> void:
	port.run.alarm_shift += rungs
	_rungs += rungs
	deal.alarm += rungs
	last_till_tier_end()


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
