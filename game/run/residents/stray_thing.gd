## The stray thing (§8ш.3, §8ш.5, §8ш.7): no one by it, a room lit cold, the boards' line about it first. Touched - its
## own deal (the drip, the jacket, the notebook), a note from reality and a leak on the boards.
extends ResidentDeal

const DRIP := &"DRIP"
const NOTEBOOK := &"NOTEBOOK"
## What the notebook gives, one drawn by the run's seed and said only after «Открыть» - the
## hero's health (its most, for the run), his armour (its most, for the run), psychosis, scrap;
## each its knob event/stray_thing/notebook_<what>.
const NOTEBOOK_GIFTS: Array[StringName] = [&"hp", &"armor", &"psychosis", &"scrap"]
## Its line after the leak.
const AFTER_SEC := 0.5
const TUNING: Dictionary[StringName, float] = {
	## The jacket's touch (the drip and the notebook their own below).
	&"event/stray_thing/psychosis": 10.0,
	## The drip - «Подключиться», health for psychosis, said on its row.
	&"event/stray_thing/drip_heal": 30.0,
	&"event/stray_thing/drip_psychosis": 10.0,
	## The notebook's gifts (NOTEBOOK_GIFTS) - health and armour on their
	## most till the run ends, psychosis up, scrap.
	&"event/stray_thing/notebook_hp": 10.0,
	&"event/stray_thing/notebook_armor": 10.0,
	&"event/stray_thing/notebook_psychosis": 15.0,
	&"event/stray_thing/notebook_scrap": 30.0,
}


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## The notebook's gift drawn by `rng` (NOTEBOOK_GIFTS, each as likely); its number.
static func notebook_gift(rng: RandomNumberGenerator) -> StringName:
	return NOTEBOOK_GIFTS[rng.randi_range(0, NOTEBOOK_GIFTS.size() - 1)]


static func notebook_amount(gift: StringName) -> float:
	return tuned(StringName("event/stray_thing/notebook_" + String(gift)))


## §8ш.7: one of the Housekeeper's lines about it first on the room's boards.
func entered() -> void:
	var text := NeighbourTalks.stray_board_line(port.run.rng(RunState.STREAM_TIER + 16))
	if not text.is_empty():
		port.board_line(text)


func rows() -> Array[Row]:
	var numbers := {"psychosis": roundi(tuned(&"event/stray_thing/psychosis"))}
	if stray == NOTEBOOK:
		numbers = {}
	elif stray == DRIP:
		numbers = {"health": roundi(tuned(&"event/stray_thing/drip_heal")), "psychosis": roundi(tuned(&"event/stray_thing/drip_psychosis"))}
	return [row(&"opt_1", numbers)]


func take(_choice: StringName, deal: EventDeal) -> void:
	if stray == NOTEBOOK:
		_open_notebook(deal)
	elif stray == DRIP:
		deal.hp_gained = port.heal(tuned(&"event/stray_thing/drip_heal"))
		psychosis(tuned(&"event/stray_thing/drip_psychosis"), deal)
	else:
		psychosis(tuned(&"event/stray_thing/psychosis"), deal)
	_leak(deal)


## §8ш.7: its line waits for the leak a moment.
func after_wait() -> float:
	return AFTER_SEC


## Its gift by the run's seed - said by a caption as it is given (EVENT_STRAY_NOTEBOOK_GOT_<WHAT>).
func _open_notebook(deal: EventDeal) -> void:
	var gift := notebook_gift(port.run.rng(RunState.STREAM_TIER + 18))
	var amount := notebook_amount(gift)
	deal.gift = gift
	match gift:
		&"hp":
			# On player/max_hp: the hero follows it and heals by the gain.
			port.run.max_hp += amount
			port.apply_rewards()
			deal.hp_max = amount
		&"armor":
			port.run.armor += amount
			port.apply_rewards()
			port.refill_armor()
			deal.armor = amount
		&"psychosis":
			psychosis(amount, deal)
		&"scrap":
			give_scrap(roundi(amount), deal)
	Events.caption_requested.emit(Strings.fill(StringName("EVENT_STRAY_NOTEBOOK_GOT_" + String(gift).to_upper()), {"amount": roundi(amount)}), Events.CAPTION_INFO)


## §8ш.3: a note from reality (§8ч; §8ч.6: at the thing, at once), the boards' line cut by a leak.
func _leak(deal: EventDeal) -> void:
	port.drop_reality_note()
	deal.reality_note = true
	var leaks := LedBoard.leaks_at(MetaStore.breakthroughs())
	if leaks.is_empty():
		return
	var text := Strings.world(leaks[port.run.rng(RunState.STREAM_TIER + 13).randi_range(0, leaks.size() - 1)])
	port.board_leak(text)
	deal.leak = text
