## Rules §8ш with the critic's §8ш.6 (task 21, idea 10, D-067): the residents'
## event rooms. A resident whose Housekeeper's light went out does not fight: he
## offers a deal, a price for a gain (psychosis tempts, out of the fight). One
## event room a tier (tier/event_rooms; TierPlan puts it in place of the first
## skirmish from room 4 on), its event drawn among the tier's not met this run;
## each event once a run. The texts EVENT_<ID>_* (the scriptwriter's); the
## numbers event/<id>/* below; RunDirector carries the deals out.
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
## Each event's tier (0: any; the stray thing after breakthrough 2).
const TIERS: Dictionary[StringName, int] = {
	MOONSHINE: 1, QUEUE: 1, SNITCH: 1, RADIO: 1, GRANNY: 1,
	FOREMAN: 2, STOREKEEPER: 2, RED_CORNER: 2, OFF_SHIFT: 2, STRAY_THING: 0,
}
## The events the game carries out so far (the slices of idea 10: A, B, C).
const READY: Array[StringName] = [MOONSHINE, RADIO, RED_CORNER, QUEUE, SNITCH, GRANNY, STOREKEEPER, OFF_SHIFT, FOREMAN, STRAY_THING]
## Each resident's model (art/characters/<model>/fixed.glb): task 35.7, his own
## (NeighbourLook, the author's picks; the fixer off shift the enemy's model,
## seated, his pack beside him: OffShiftLook - his crate, his pack and his kefir
## his things, no THINGS row).
const MODELS: Dictionary[StringName, String] = {
	MOONSHINE: "moonshiner", QUEUE: "queue_woman", GRANNY: "granny", RED_CORNER: "lecturer",
	SNITCH: "snitch", RADIO: "radio_ham", FOREMAN: "foreman", STOREKEEPER: "storekeeper", OFF_SHIFT: "fixer",
}
## Task 35.7: who stands with him, silent (the queue: three - the woman, the man
## with his case, the old man with his can by her).
const COMPANIONS: Dictionary[StringName, Array] = {
	QUEUE: ["queue_man", "queue_oldman"],
}
## Task 37.1: the companion the event's name is (its plate over him, not the
## resident): the queue's «Крайний» the old man with the can - he sells the place.
const NAMED: Dictionary[StringName, String] = {
	QUEUE: "queue_oldman",
}
## The thing each stands by (a prop of the house): [prop, size]. Task 35.7
## (slice 3, the author's picks): the moonshine's still, the radio ham's mast,
## the foreman's tribune, the red corner's stand - their own props.
const THINGS: Dictionary[StringName, Array] = {
	MOONSHINE: ["moonshine_still", Vector3(1.0, 1.1, 0.6)],
	QUEUE: ["cardboard_stack", Vector3(0.7, 0.8, 0.55)],
	SNITCH: ["wall_shelf", Vector3(0.8, 0.9, 0.25)],
	RADIO: ["antenna_mast", Vector3(1.8, 2.0, 1.2)],
	GRANNY: ["chair", Vector3(0.45, 0.9, 0.5)],
	FOREMAN: ["foreman_tribune", Vector3(0.6, 1.25, 0.6)],
	STOREKEEPER: ["crate_scrap", Vector3(0.7, 0.5, 0.5)],
	RED_CORNER: ["red_corner_stand", Vector3(1.2, 1.8, 0.4)],
}
## Task 35.7 with dev1's finds (FindLook): their goods in place of their THINGS
## row - the queue's rations stacked, the storekeeper's cassettes on a shelf
## (HeldThings.goods; the row's prop where the finds' models are missing).
const GOODS: Dictionary[StringName, StringName] = {
	QUEUE: &"ration_stack",
	STOREKEEPER: &"cassette_shelf",
}
## Task 35.7: a second thing by the first (the moonshine's barrel by his still).
const BESIDE: Dictionary[StringName, Array] = {
	MOONSHINE: ["barrel", Vector3(0.51, 0.85, 0.54)],
}
## Task 35.7: the epoch's overlays bolted onto his thing (Overlays' kinds and
## rows: [overlay, where, its height's band]) - the state's AI on the old iron;
## the dark ones on tier 1's (the lead: the light junction box and pass reader,
## x1.8 under the vestibule's light, glared white by the still).
const THING_OVERLAYS: Dictionary[StringName, Array] = {
	MOONSHINE: [["clamp_bracket", &"front", 0.2, 0.5], ["ai_module_small", &"sides", 0.3, 0.6]],
	RADIO: [["battery_pack", &"front", 0.02, 0.25], ["relay_antenna", &"top", 0.0, 1.0]],
	FOREMAN: [["ai_module_small", &"front", 0.45, 0.8], ["worker_port", &"sides", 0.3, 0.6]],
	RED_CORNER: [["pass_reader", &"sides", 0.35, 0.6]],
}
## The stray thing's three (one by the run's seed): its text key, and the prop
## it is (the notebook lies on a stool) - alone in the room, no one by it.
const STRAYS: Array[StringName] = [&"DRIP", &"JACKET", &"NOTEBOOK"]
const STRAY_PROPS: Dictionary[StringName, Array] = {
	&"DRIP": ["drip_stand", Vector3(0.5, 1.8, 0.5)],
	&"JACKET": ["coat_rack", Vector3(0.6, 1.8, 0.6)],
	&"NOTEBOOK": ["stool", Vector3(0.45, 0.5, 0.45)],
}
const STRAY_AFTER_BREAKTHROUGH := 2
## Task 79.1 (the author on build task-78: «тетради нужно точно дать рандом
## хп/психоз/броня (может еще что то)»): what the notebook gives, one drawn by the
## run's seed and said only after «Открыть» - the hero's health (its most, for the
## run), his armour (its most, for the run), psychosis, scrap; each its knob
## event/stray_thing/notebook_<what>.
const NOTEBOOK_GIFTS: Array[StringName] = [&"hp", &"armor", &"psychosis", &"scrap"]
const TUNING: Dictionary[StringName, float] = {
	## Rules §8ш.1: event rooms a tier (0: none; TestCase 0).
	&"tier/event_rooms": 1.0,
	&"event/moonshine/heal": 40.0,
	&"event/moonshine/psychosis": 15.0,
	## Task 67.2 (65.13, the author: «предлагает восстановить 40 хп - бесполезная фигня»):
	## the hero's health this share of its most or more - he swaps an upgrade instead.
	&"event/moonshine/swap_from": 0.9,
	&"event/queue/price": 40.0,
	&"event/snitch/price": 20.0,
	&"event/snitch/reward": 30.0,
	&"event/radio/tune_hp": 10.0,
	&"event/radio/tune_psychosis": 20.0,
	&"event/radio/wave_hp": 20.0,
	&"event/radio/wave_choice": 2.0,
	&"event/granny/hp": 25.0,
	&"event/foreman/scrap": 40.0,
	&"event/storekeeper/choice": 3.0,
	&"event/red_corner/psychosis": 30.0,
	&"event/red_corner/scrap_share": 20.0,
	&"event/off_shift/hp": 20.0,
	&"event/off_shift/fists": 10.0,
	## The jacket's touch (task 79.1: the drip and the notebook their own below).
	&"event/stray_thing/psychosis": 10.0,
	## Task 79.1 (the author: «капельнице подумать возможно размен хп на психоз»):
	## the drip - «Подключиться», health for psychosis, said on its row.
	&"event/stray_thing/drip_heal": 30.0,
	&"event/stray_thing/drip_psychosis": 10.0,
	## Task 79.1: the notebook's gifts (NOTEBOOK_GIFTS) - health and armour on their
	## most till the run ends, psychosis up, scrap.
	&"event/stray_thing/notebook_hp": 10.0,
	&"event/stray_thing/notebook_armor": 10.0,
	&"event/stray_thing/notebook_psychosis": 15.0,
	&"event/stray_thing/notebook_scrap": 30.0,
	## Task 37.1 (NeighbourTalks): 1 - a neighbour's first meeting of all the runs
	## his meeting talk; 0 - his greeting at once (TestCase 0).
	&"event/meeting_talks": 1.0,
	## The neighbours' tour (NeighbourTour): 1 - a run of the residents' rooms alone,
	## lap after lap, from a new run; 0 the game as it is (TestCase 0).
	&"event/tour": 0.0,
}


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


static func register() -> void:
	for key: StringName in TUNING:
		tuned(key)


## Rules §8ш.1: event rooms a tier.
static func rooms() -> int:
	return maxi(roundi(tuned(&"tier/event_rooms")), 0)


## The events that may come on `tier`: its own and the any-tier ones, not met
## this run (`met`), the stray thing after `breakthroughs` 2, the ready ones.
static func pool(tier: int, met: Dictionary, breakthroughs: int) -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in TIERS:
		if not READY.has(id) or met.has(id):
			continue
		var on := TIERS[id]
		if id == STRAY_THING:
			if breakthroughs < STRAY_AFTER_BREAKTHROUGH:
				continue
		elif on != mini(tier, 2):
			continue
		out.append(id)
	return out


## One of pool() by `rng`; &"" with none.
static func pick(tier: int, met: Dictionary, breakthroughs: int, rng: RandomNumberGenerator) -> StringName:
	var ids := pool(tier, met, breakthroughs)
	return ids[rng.randi_range(0, ids.size() - 1)] if not ids.is_empty() else &""


## The key of the event's text `part` (NAME, LINE_1, OPT_1, AFTER_1...); the
## stray thing's by its thing (`stray`), its OPT_1 its own where it has one (task
## 79.1: the drip's, the notebook's), else the shared one (the jacket's).
static func key(id: StringName, part: String, stray: StringName = &"") -> StringName:
	if id == STRAY_THING:
		var own := StringName("EVENT_STRAY_%s_%s" % [stray, part])
		if part.begins_with("OPT") and Strings.of(own) == String(own):
			return StringName("EVENT_STRAY_THING_" + part)
		return own
	return StringName("EVENT_%s_%s" % [String(id).to_upper(), part])


## Task 79.1: the notebook's gift drawn by `rng` (NOTEBOOK_GIFTS, each as likely).
static func notebook_gift(rng: RandomNumberGenerator) -> StringName:
	return NOTEBOOK_GIFTS[rng.randi_range(0, NOTEBOOK_GIFTS.size() - 1)]


## Task 79.1: the notebook's gift `gift` - its knob's number.
static func notebook_amount(gift: StringName) -> float:
	return tuned(StringName("event/stray_thing/notebook_" + String(gift)))


## The event's lines before its choice (LINE_1, LINE_2 where there is one).
static func lines(id: StringName, stray: StringName = &"") -> Array[String]:
	var out: Array[String] = []
	for index in [1, 2]:
		var k := key(id, "LINE_%d" % index, stray)
		var text := Strings.of(k)
		if text != String(k):
			out.append(text)
	return out
