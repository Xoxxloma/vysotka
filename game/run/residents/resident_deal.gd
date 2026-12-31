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
const NOW_THEN := preload("res://run/now_then.gd")
const WHEEL := preload("res://drum/drum_wheel.gd")

## EventDeal.choice past the row taken: a card chosen after it (port.choose), a debt or a prize paid later.
const PICKED := &"picked"
const PAID := &"paid"
## The source of the knobs a deal turns till the tier's end (knob()); the run takes them all off as the term is over.
const SOURCE := &"resident_deal"

## The common price of a row paid in scrap (scrap_row's {pay}): the whole of it, all the run has, nothing.
const PAY := &"EVENT_PAY_SCRAP"
const PAY_ALL := &"EVENT_PAY_SCRAP_ALL"
const PAY_FREE := &"EVENT_PAY_FREE"
## Row.instead of a row that costs scrap and is taken with none.
const FREE := "FREE"
## Row.instead of a row given on trust (_trust_row).
const DEBT := "DEBT"
## Row.instead of the armour with no row of psychosis over it: his words before it are of the armour alone.
const ARMOR_ALONE := "ARMOR"

## A row of his deals on the screen: the choice it is (opt_n), its text, open or grey; `instead` - which of his other
## offers it is, in place of the ordinary one that would give nothing here (§8ш.10), "" the ordinary; `short` - grey for
## its price alone: the deal says so, the hero sees what to save for (offered).
class Row:
	extends RefCounted

	var id: StringName
	var text: String
	var on: bool
	var instead: String
	var short: bool = false

	func _init(p_id: StringName, p_text: String, p_on: bool, p_instead: String) -> void:
		id = p_id
		text = p_text
		on = p_on
		instead = p_instead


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


## One of his deals can be taken as the run stands now; with none his event is not drawn (§8яяг.10).
func has_open() -> bool:
	return rows().any(func(each: Row) -> bool: return each.on)


## His rows as they are shown (§8ш.11): a grey one gives nothing now and is left out while another is open - but for one
## short of its price alone.
func offered() -> Array[Row]:
	var all := rows()
	if not has_open():
		return all
	return all.filter(func(each: Row) -> bool: return each.on or each.short)


# --- for the deals ------------------------------------------------------------------------------------------------

## The row `choice` with `numbers` (name -> a number or a String, Strings.fill) in its text - EVENT_<ID>_<CHOICE>, with
## `instead` EVENT_<ID>_<CHOICE>_<INSTEAD> (Row.instead).
func row(choice: StringName, numbers: Dictionary, on: bool = true, instead: String = "") -> Row:
	var part := String(choice).to_upper()
	return Row.new(choice, words(part if instead == "" else "%s_%s" % [part, instead], numbers), on, instead)


## The row `choice` paid in scrap that no purse shuts (§8ш.10): `price` of it, all the run has when that is less, nothing
## with none - said in its {pay}. Taken, it is paid by pay_scrap(price).
func scrap_row(choice: StringName, price: int, numbers: Dictionary, instead: String = "") -> Row:
	var has := mini(price, port.run.scrap)
	var pay := Strings.of(PAY_FREE) if has <= 0 else Strings.fill(PAY if has == price else PAY_ALL, {"price": has})
	var out := row(choice, numbers.merged({"pay": pay}), true, instead)
	if has <= 0 and instead == "":
		out.instead = FREE
	return out


## The row `choice` for `price` in scrap, given on trust to one short of it (§8ш.3) - its words DEBT's then. Taken, it
## is settled by _pay_or_owe(price).
func _trust_row(choice: StringName, price: int) -> Row:
	return row(choice, {"price": price}, true, DEBT if _short_of(price) else "")


## His text `part` with `numbers` in it.
func words(part: String, numbers: Dictionary = {}) -> String:
	return Strings.fill(def.key(part, stray), numbers)


## A record of the deal's own past the row taken (port.told): a card chosen after it.
func picked() -> EventDeal:
	var out := EventDeal.new()
	out.event = def.id
	out.choice = PICKED
	return out


## The card of module `id` of the drum (port.choose) as it stands there, its place said (the run's own chamber has none):
## its level held, no rise in it.
## `rise`: as a level up would make it, «было → станет».
func _module_card(id: StringName, rise: bool = false) -> Dictionary:
	var drum := port.drum.drum
	var card := {}
	if rise:
		LINES.offered_card(card, drum, id)
		NOW_THEN.put(card, NOW_THEN.module(id, port.run, drum))
	else:
		LINES.held_card(card, drum, id)
	for slot in drum.slots():
		if slot.module == id:
			card["place"] = Drum.Slot.number_of(slot.place)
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


## _trust_row's price paid; short of it nothing is, and the next fighting room has `waves` more.
func _pay_or_owe(price: int, waves: int, deal: EventDeal) -> void:
	if _short_of(price):
		port.run.extra_waves += waves
	else:
		pay_scrap(price, deal)


func _short_of(price: int) -> bool:
	return port.run.scrap < price


## The most of the health `amount` up (down with a minus) till the run's end; the hero is healed by the gain.
func raise_health(amount: float, deal: EventDeal) -> void:
	port.run.max_hp += amount
	port.apply_rewards()
	deal.hp_max = amount


## The most of the armour `amount` up till the run's end, full at once.
func raise_armor(amount: float, deal: EventDeal) -> void:
	port.run.armor += amount
	port.apply_rewards()
	port.refill_armor()
	deal.armor = amount


## The hero's health this `share` of its most or more: healing him gives next to nothing.
func hale(share: float) -> bool:
	var health := port.health
	return health != null and health.max_hp > 0.0 and health.hp >= health.max_hp * share - 0.001


## Psychosis stands over its floor by a point or more: there is something to take off.
func can_relieve() -> bool:
	return port.drum != null and roundi(port.drum.psychosis_over_floor()) >= 1


## The row of an exchange (offer_exchange) for one of `count`: it says how many there are to choose from.
func _exchange_row(count: int, instead: String = "") -> Row:
	var on_offer := _new_left(count)
	return row(&"opt_1", {"choice": on_offer}, on_offer > 0 and _has_to_give(), instead)


## How many of `count` new augmentations a choice has: the run's chamber has only so many the drum lacks.
func _new_left(count: int) -> int:
	return mini(AugmentDraw.fresh(port.drum.drum).size(), count) if port.drum != null else 0


## An augmentation of the drum given for one of `count` it has not (never the chamber the run is played with, §8яяг).
func offer_exchange(count: int) -> void:
	port.offer_augments(_new_augments(count), true)


## `count` augmentations the drum has not got.
func _new_augments(count: int) -> Array[StringName]:
	return AugmentDraw.offer_new(port.drum.drum, port.augment_rng(), count)


## The drum holds an augmentation there is to give (AugmentDraw.chambers_held).
func _has_to_give() -> bool:
	return port.drum != null and not AugmentDraw.chambers_held(port.drum.drum).is_empty()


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
