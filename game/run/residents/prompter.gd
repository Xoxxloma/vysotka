## The Prompter's deal (§8ш.9): what the next fighting room gives is said beforehand - one of three prizes, by choice,
## over what the room gives anyway; psychosis for it at once. With no fight ahead it comes past the tier's boss, on the
## stairs to the roof - an upgrade alone: the rest there has healed him, and the roof has nothing to buy.
extends ResidentDeal

const SCRAP := &"scrap"
const UPGRADE := &"upgrade"
const HEALTH := &"health"
## The prizes, in the order of their cards (EVENT_PROMPTER_PRIZE_<ID>, its line ..._LINE), and the choice's heading.
const PRIZES: Array[StringName] = [UPGRADE, SCRAP, HEALTH]
const HEADING := "PRIZE_TITLE"
const TUNING: Dictionary[StringName, float] = {
	&"event/prompter/psychosis": 15.0,
	&"event/prompter/scrap": 40.0,
	&"event/prompter/health": 40.0,
}

## The prize to come, &"" none.
var _prize: StringName = &""


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


func rows() -> Array[Row]:
	return [row(&"opt_1", {"psychosis": roundi(tuned(&"event/prompter/psychosis"))}, true, "LATER" if _late() else "")]


func take(_choice: StringName, deal: EventDeal) -> void:
	psychosis(tuned(&"event/prompter/psychosis"), deal)
	if _late():
		_prize = UPGRADE
		deal.gift = UPGRADE
		return
	port.choose([
		_card(UPGRADE, {"choice": Upgrades.choice_size()}),
		_card(SCRAP, {"scrap": roundi(tuned(&"event/prompter/scrap"))}),
		_card(HEALTH, {"health": roundi(tuned(&"event/prompter/health"))}),
	], _name_prize, words(HEADING))


## No fight of the tier is left before its boss.
func _late() -> bool:
	return port.fights_ahead().is_empty()


func _card(prize: StringName, numbers: Dictionary) -> Dictionary:
	var part := "PRIZE_%s" % String(prize).to_upper()
	return {"id": prize, "kind": CardKind.UPGRADE, "title": words(part), "line": words(part + "_LINE", numbers), "level": -1, "sign": prize}


func _name_prize(prize: StringName) -> void:
	_prize = prize
	var deal := picked()
	deal.gift = prize
	port.told(deal)


func acting() -> bool:
	return _prize != &""


func term_over(goes_on: bool) -> void:
	super(goes_on)
	if goes_on and _prize != &"":
		_give_prize()


func fight_cleared() -> void:
	_give_prize()


func _give_prize() -> void:
	var prize := _prize
	_prize = &""
	var deal := EventDeal.new()
	deal.event = def.id
	deal.choice = PAID
	deal.gift = prize
	match prize:
		UPGRADE:
			port.lay_upgrade()
		SCRAP:
			give_scrap(roundi(tuned(&"event/prompter/scrap")), deal)
		HEALTH:
			deal.hp_gained = port.heal(tuned(&"event/prompter/health"))
	port.told(deal)
