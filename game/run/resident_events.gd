## Rules §8ш: the residents' event rooms - a resident whose Housekeeper's light went out offers a deal, a price for a
## gain, out of the fight. One a tier (tier/event_rooms) in place of a skirmish from room 4, each event once a run;
## texts EVENT_<ID>_*. The registry of the residents (docs/engineering.md §14 П4): a row of TABLE each (ResidentDef),
## his deal its own script (ResidentDeal, run/residents/<id>.gd: its rows, what it does, its numbers event/<id>/*);
## at run time give() and take().
class_name ResidentEvents
extends RefCounted

const MOONSHINE := &"moonshine"
const QUEUE := &"queue"
const SNITCH := &"snitch"
const RADIO := &"radio"
const GRANNY := &"granny"
const FOREMAN := &"foreman"
const STOREKEEPER := &"storekeeper"
const RED_CORNER := &"red_corner"
const OFF_SHIFT := &"off_shift"
const STRAY_THING := &"stray_thing"
## The choice «уйти», always the last row.
const LEAVE := &"leave"
const LEAVE_KEY := &"EVENT_LEAVE"
## The residents, in the order their rooms are drawn from (pool). Two of the queue's and the granny's cat speak by
## voices of their own (his chip talks); the overlays on tier 1's things are dark ones (the light junction box and pass
## reader glare white under the vestibule's light).
const TABLE: Dictionary[StringName, Dictionary] = {
	MOONSHINE: {
		"tier": 1, "ready": true, "deal": "res://run/residents/moonshine.gd", "model": "moonshiner",
		"thing": ["moonshine_still", Vector3(1.0, 1.1, 0.6)], "beside": ["barrel", Vector3(0.51, 0.85, 0.54)],
		"overlays": [["clamp_bracket", &"front", 0.2, 0.5], ["ai_module_small", &"sides", 0.3, 0.6]],
		"talk": ["NAME", "HERO", "NAME", "HERO", "NAME"],
	},
	# «Крайний», his name, is the old man with the can: he sells the place.
	QUEUE: {
		"tier": 1, "ready": true, "deal": "res://run/residents/queue.gd", "model": "queue_woman",
		"companions": ["queue_man", "queue_oldman"], "named": "queue_oldman",
		"thing": ["cardboard_stack", Vector3(0.7, 0.8, 0.55)], "goods": &"ration_stack",
		"talk": ["NAME_WOMAN", "HERO", "NAME", "NAME_MAN", "NAME_WOMAN", "HERO", "NAME"],
		"greets": ["NAME", "NAME", "NAME_WOMAN", "NAME_WOMAN", "NAME_MAN", "NAME_MAN"], "portrait": &"queue_oldman",
		"voices": {"NAME_WOMAN": &"queue_woman", "NAME_MAN": &"queue_man"},
	},
	SNITCH: {
		"tier": 1, "ready": true, "deal": "res://run/residents/snitch.gd", "model": "snitch",
		"thing": ["wall_shelf", Vector3(0.8, 0.9, 0.25)], "talk": ["NAME", "HERO", "NAME"],
	},
	RADIO: {
		"tier": 1, "ready": true, "deal": "res://run/residents/radio.gd", "model": "radio_ham",
		"thing": ["antenna_mast", Vector3(1.8, 2.0, 1.2)],
		"overlays": [["battery_pack", &"front", 0.02, 0.25], ["relay_antenna", &"top", 0.0, 1.0]],
		"talk": ["NAME", "HERO", "NAME", "HERO", "NAME"],
	},
	GRANNY: {
		"tier": 1, "ready": true, "deal": "res://run/residents/granny.gd", "model": "granny",
		"thing": ["chair", Vector3(0.45, 0.9, 0.5)],
		"talk": ["NAME", "HERO", "NAME", "NAME", "HERO", "NAME", "NAME"],
		"voices": {"CAPTCHA_NAME": &"granny_cat"},
		"asides": {
			"TALK_4": ["CAPTCHA_NAME", "CAPTCHA_TALK_1"],
			"TALK_7": ["CAPTCHA_NAME", "CAPTCHA_TALK_2"],
			"LINE_2": ["CAPTCHA_NAME", "CAPTCHA_DEAL"],
			"OPT_1": ["CAPTCHA_NAME", "CAPTCHA_TAKEN"],
			"GREET": ["CAPTCHA_NAME", "CAPTCHA_GREET_1", "CAPTCHA_GREET_2", "CAPTCHA_GREET_3", "CAPTCHA_GREET_4", "CAPTCHA_GREET_5"],
			"AGAIN": ["CAPTCHA_NAME", "CAPTCHA_AGAIN"],
		},
	},
	# His portrait «pacesetter»: «foreman» is the Brigade's brigadier's (BrigadeIntro.WHO, no portrait).
	FOREMAN: {
		"tier": 2, "ready": true, "deal": "res://run/residents/foreman.gd", "model": "foreman",
		"thing": ["foreman_tribune", Vector3(0.6, 1.25, 0.6)],
		"overlays": [["ai_module_small", &"front", 0.45, 0.8], ["worker_port", &"sides", 0.3, 0.6]],
		"talk": ["NAME", "HERO", "NAME", "NAME", "NAME"], "portrait": &"pacesetter",
	},
	STOREKEEPER: {
		"tier": 2, "ready": true, "deal": "res://run/residents/storekeeper.gd", "model": "storekeeper",
		"thing": ["crate_scrap", Vector3(0.7, 0.5, 0.5)], "goods": &"cassette_shelf",
		"talk": ["NAME", "HERO", "NAME"],
	},
	RED_CORNER: {
		"tier": 2, "ready": true, "deal": "res://run/residents/red_corner.gd", "model": "lecturer",
		"thing": ["red_corner_stand", Vector3(1.2, 1.8, 0.4)], "overlays": [["pass_reader", &"sides", 0.35, 0.6]],
		"talk": ["NAME", "HERO", "NAME", "HERO", "NAME"],
	},
	# The enemy's model, seated, his pack, his crate and his kefir by him: OffShiftLook's, no thing here.
	OFF_SHIFT: {
		"tier": 2, "ready": true, "deal": "res://run/residents/off_shift.gd", "model": "fixer",
		"talk": ["NAME", "HERO", "NAME"],
	},
	STRAY_THING: {
		"tier": 0, "ready": true, "deal": "res://run/residents/stray_thing.gd", "breakthroughs": 2, "tour": 2,
		"strays": {
			&"DRIP": ["drip_stand", Vector3(0.5, 1.8, 0.5)],
			&"JACKET": ["coat_rack", Vector3(0.6, 1.8, 0.6)],
			&"NOTEBOOK": ["stool", Vector3(0.45, 0.5, 0.45)],
		},
	},
	# Tiers 3-4's, their models and portraits still to come: a tier 1-2 neighbour's stand in for them.
	&"deputy": {
		"tier": 3, "ready": false, "deal": "res://run/residents/deputy.gd", "model": "deputy", "portrait": &"deputy",
		"thing": ["chip_copier", Vector3(1.4, 1.9, 1.4)],
		"talk": ["NAME", "HERO", "NAME", "HERO", "NAME"], "greets": ["NAME", "NAME"],
	},
	&"chip_keeper": {
		"tier": 3, "ready": false, "deal": "res://run/residents/chip_keeper.gd", "model": "chip_keeper", "portrait": &"chip_keeper",
		"thing": ["chip_vault", Vector3(1.4, 1.9, 0.6)],
		"talk": ["NAME", "HERO", "NAME", "HERO", "NAME", "HERO", "NAME"], "greets": ["NAME", "NAME", "NAME"],
	},
	&"window_seven": {
		"tier": 3, "ready": false, "deal": "res://run/residents/window_seven.gd", "model": "window_seven", "portrait": &"window_seven",
		"thing": ["avatar_window", Vector3(1.4, 2.0, 0.6)],
		"talk": ["NAME", "HERO", "NAME", "HERO", "NAME"], "greets": ["NAME", "NAME", "NAME"],
	},
	&"overtime_sleeper": {
		"tier": 3, "ready": false, "deal": "res://run/residents/overtime_sleeper.gd", "model": "overtime_sleeper", "portrait": &"overtime_sleeper",
		"thing": ["sleep_pods", Vector3(2.2, 1.8, 1.1)],
		"talk": ["NAME", "HERO", "NAME", "HERO", "NAME"], "greets": ["NAME", "NAME", "NAME"],
	},
	&"delivery_man": {
		"tier": 3, "ready": false, "deal": "res://run/residents/delivery_man.gd", "model": "delivery_man", "portrait": &"delivery_man",
		"thing": ["parcel_locker", Vector3(1.6, 1.9, 0.6)],
		"talk": ["NAME", "HERO", "NAME", "HERO", "NAME"], "greets": ["NAME", "NAME"],
	},
	&"lightman": {
		"tier": 4, "ready": false, "deal": "res://run/residents/lightman.gd", "model": "radio_ham", "portrait": &"lightman",
		"thing": ["palace_holo_projector", Vector3(0.8, 1.4, 0.8)],
		"talk": ["NAME", "HERO", "NAME", "HERO", "NAME"], "greets": ["NAME", "NAME"],
	},
	&"prompter": {
		"tier": 4, "ready": false, "deal": "res://run/residents/prompter.gd", "model": "snitch", "portrait": &"prompter",
		"thing": ["palace_prompter_box", Vector3(1.4, 1.0, 1.0)],
		"talk": ["NAME", "HERO", "NAME", "HERO", "NAME"], "greets": ["NAME", "NAME", "NAME"],
	},
	&"tuner": {
		"tier": 4, "ready": false, "deal": "res://run/residents/tuner.gd", "model": "lecturer", "portrait": &"tuner",
		"thing": ["palace_music_stands", Vector3(1.4, 1.3, 0.8)],
		"talk": ["NAME", "HERO", "NAME", "HERO", "NAME"], "greets": ["NAME", "NAME", "NAME"],
	},
	&"fifth_left": {
		"tier": 4, "ready": false, "deal": "res://run/residents/fifth_left.gd", "model": "queue_woman", "portrait": &"fifth_left",
		"thing": ["palace_ballet_barre", Vector3(1.8, 1.1, 0.4)],
		"talk": ["NAME", "HERO", "NAME", "HERO", "NAME"], "greets": ["NAME", "NAME", "NAME"],
	},
	&"guest": {
		"tier": 4, "ready": false, "deal": "res://run/residents/guest.gd", "model": "foreman", "portrait": &"guest",
		"thing": ["dive_chair", Vector3(1.0, 1.2, 1.4)], "beside": ["dive_chair", Vector3(1.0, 1.2, 1.4)],
		"talk": ["NAME", "HERO", "NAME", "HERO", "NAME"], "greets": ["NAME", "NAME"],
	},
}
const TUNING: Dictionary[StringName, float] = {
	## Rules §8ш.1: event rooms a tier (0: none; TestCase 0).
	&"tier/event_rooms": 1.0,
	## NeighbourTalks: 1 - a neighbour's first meeting of all the runs
	## his meeting talk; 0 - his greeting at once (TestCase 0).
	&"event/meeting_talks": 1.0,
	## The neighbours' tour (NeighbourTour): 1 - a run of the residents' rooms alone,
	## lap after lap, from a new run; 0 the game as it is (TestCase 0).
	&"event/tour": 0.0,
}

## The residents given at run time (give), by id: after the table's.
static var _given_registry: Dictionary[StringName, ResidentDef] = {}
## The table's rows read once (def).
static var _defs_cache: Dictionary[StringName, ResidentDef] = {}


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


static func register() -> void:
	for key: StringName in TUNING:
		tuned(key)


# --- the registry -------------------------------------------------------------------------------------------------

## Every resident's id: the table's in its order, then the given ones.
static func ids() -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(TABLE.keys() + _given_registry.keys())
	return out


## The resident `id`; null for none.
static func def(id: StringName) -> ResidentDef:
	if _given_registry.has(id):
		return _given_registry[id]
	if not _defs_cache.has(id) and TABLE.has(id):
		_defs_cache[id] = ResidentDef.from_row(id, TABLE[id])
	return _defs_cache.get(id)


## The extension point of a new resident (docs/engineering.md §14 П4): `row` as one of TABLE's, from now on; take()
## gives it back. False (an error said, nothing given) for an id known already or a row that is none.
static func give(id: StringName, row: Dictionary) -> bool:
	var made := ResidentDef.from_row(id, row) if id != &"" and def(id) == null else null
	if made == null:
		push_error("ResidentEvents.give %s: %s" % [id, "a wrong row" if def(id) == null else "known"])
		return false
	_given_registry[id] = made
	return true


static func take(id: StringName) -> void:
	_given_registry.erase(id)


# --- the draw -----------------------------------------------------------------------------------------------------

## Rules §8ш.1: event rooms a tier.
static func rooms() -> int:
	return maxi(roundi(tuned(&"tier/event_rooms")), 0)


## The events that may come on `tier`: the ready ones of _living_on and of any tier, not met this run (`met`), after
## the `breakthroughs` each waits for.
static func pool(tier: int, met: Dictionary, breakthroughs: int) -> Array[StringName]:
	var living := _living_on(tier)
	var out: Array[StringName] = []
	for id in ids():
		var one := def(id)
		var here := one.ready and (one.tier == 0 or living.has(id))
		if here and not met.has(id) and breakthroughs >= one.breakthroughs:
			out.append(id)
	return out


## `tier`'s own residents that are ready; while one of its own is not (or it has none), the tier below's with them:
## its event room is never empty.
static func _living_on(tier: int) -> Array[StringName]:
	var own := ids().filter(func(id: StringName) -> bool: return def(id).tier == tier)
	var out: Array[StringName] = own.filter(func(id: StringName) -> bool: return def(id).ready)
	if not Tiers.def(tier).base and (own.is_empty() or out.size() < own.size()):
		out.append_array(_living_on(tier - 1))
	return out


## One of pool() by `rng`; &"" with none.
static func pick(tier: int, met: Dictionary, breakthroughs: int, rng: RandomNumberGenerator) -> StringName:
	var among := pool(tier, met, breakthroughs)
	return among[rng.randi_range(0, among.size() - 1)] if not among.is_empty() else &""


## The key of the event's text `part` (ResidentDef.key).
static func key(id: StringName, part: String, stray: StringName = &"") -> StringName:
	return def(id).key(part, stray)


## The event's lines before its choice (LINE_1, LINE_2 where there is one).
static func lines(id: StringName, stray: StringName = &"") -> Array[String]:
	var out: Array[String] = []
	for index: int in [1, 2]:
		var k := key(id, "LINE_%d" % index, stray)
		var text := Strings.of(k)
		if text != String(k):
			out.append(text)
	return out
