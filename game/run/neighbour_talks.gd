## What a neighbour says before his deal: his meeting talk the first time of all the runs (the
## save's [talks], MetaStore; F1 «сбросить услышанное» forgets it), a greeting each time after.
## event/meeting_talks 0: no talk, the greeting at once.
## Someone by him may break in on his lines (ASIDES; a new one - a row there, or give()).
class_name NeighbourTalks
extends RefCounted

## Who says a line: the key part of his plate's name (NAME the event's own) or HERO.
const NAME := "NAME"
const HERO := "HERO"
const WOMAN := "NAME_WOMAN"
const MAN := "NAME_MAN"
## The granny's cat (his chip talks); no portrait of his own in VOICES: he sits by her, hers.
const CAPTCHA := "CAPTCHA_NAME"
const HERO_NAME := &"NAME_HERO"
## The meeting talks, a speaker a line (the scriptwriter's tables; the queue three
## interrupting each other: «Крайний» the old man with the can, NAME).
const TALKS: Dictionary[StringName, Array] = {
	ResidentEvents.MOONSHINE: [NAME, HERO, NAME, HERO, NAME],
	ResidentEvents.QUEUE: [WOMAN, HERO, NAME, MAN, WOMAN, HERO, NAME],
	ResidentEvents.SNITCH: [NAME, HERO, NAME],
	ResidentEvents.RADIO: [NAME, HERO, NAME, HERO, NAME],
	ResidentEvents.GRANNY: [NAME, HERO, NAME, NAME, HERO, NAME, NAME],
	ResidentEvents.FOREMAN: [NAME, HERO, NAME, NAME, NAME],
	ResidentEvents.STOREKEEPER: [NAME, HERO, NAME],
	ResidentEvents.RED_CORNER: [NAME, HERO, NAME, HERO, NAME],
	ResidentEvents.OFF_SHIFT: [NAME, HERO, NAME],
}
## The greetings, a speaker each: GREET_COUNT of his own; the queue's two each.
const GREETS: Dictionary[StringName, Array] = {
	ResidentEvents.QUEUE: [NAME, NAME, WOMAN, WOMAN, MAN, MAN],
}
const GREET_COUNT := 4
## A second voice in a neighbour's talk: his event -> the part of his it comes after (a line's own part; GREET_ANY any
## greeting; OPT_n his deal taken, before AFTER_n) -> [who says it (the key part of its plate's name), its lines'
## parts]. Of more than one line one is said a time, in their order round and round: none twice till all are said.
const ASIDES: Dictionary[StringName, Dictionary] = {
	ResidentEvents.GRANNY: {
		"TALK_4": [CAPTCHA, "CAPTCHA_TALK_1"],
		"TALK_7": [CAPTCHA, "CAPTCHA_TALK_2"],
		"LINE_2": [CAPTCHA, "CAPTCHA_DEAL"],
		"OPT_1": [CAPTCHA, "CAPTCHA_TAKEN"],
		GREET_ANY: [CAPTCHA, "CAPTCHA_GREET_1", "CAPTCHA_GREET_2", "CAPTCHA_GREET_3", "CAPTCHA_GREET_4", "CAPTCHA_GREET_5"],
		"AGAIN": [CAPTCHA, "CAPTCHA_AGAIN"],
	},
}
const GREET_ANY := "GREET"
## The save's keys ([talks] neighbour_<id>/...): the talk heard, the greeting last said.
const HEARD_KEY := "talk_heard"
const GREET_KEY := "greet_last"
## [talks] neighbour_<id>/aside_<part>: how many of its lines the second voice has said there.
const ASIDE_KEY := "aside_"
## 1: the first meeting plays the talk; 0 the greeting at once (the tests' pin).
const KNOB := &"event/meeting_talks"
## How opening() begins: as the save and KNOB say; the meeting talk whatever they
## say; a greeting (the neighbours' tour's laps, NeighbourTour.meeting_of).
const AUTO := 0
const TALK := 1
const GREET := 2
## The neighbours' portraits in the dialogue window (res://art/portraits/<who>/portrait_calm.png,
## one each): each event's own voice, NAME; the queue's other two by their voices («Крайний»,
## NAME, the old man). The foreman's «pacesetter»: «foreman» is the Brigade's brigadier's
## (BrigadeIntro.WHO, no portrait).
const PORTRAITS: Dictionary[StringName, StringName] = {
	ResidentEvents.MOONSHINE: &"moonshiner", ResidentEvents.QUEUE: &"queue_oldman",
	ResidentEvents.SNITCH: &"snitch", ResidentEvents.RADIO: &"radio_ham",
	ResidentEvents.GRANNY: &"granny", ResidentEvents.FOREMAN: &"pacesetter",
	ResidentEvents.STOREKEEPER: &"storekeeper", ResidentEvents.RED_CORNER: &"lecturer",
	ResidentEvents.OFF_SHIFT: &"fixer",
}
const VOICES: Dictionary[String, StringName] = {WOMAN: &"queue_woman", MAN: &"queue_man"}

## The second voices give() added, by event.
static var _aside_registry: Dictionary[StringName, Dictionary] = {}


## The extension point of a second voice (docs/engineering.md §14 П4): `rows` as a row of ASIDES; take() takes it back.
static func give(id: StringName, rows: Dictionary) -> void:
	_aside_registry[id] = rows


static func take(id: StringName) -> void:
	_aside_registry.erase(id)


static func is_neighbour(id: StringName) -> bool:
	return TALKS.has(id)


## Whose portrait says `speaker`'s line of `id` (NAME, WOMAN, MAN; HERO the hero's):
## &"" for a neighbour with none (the stray thing).
static func portrait_of(id: StringName, speaker: String = NAME) -> StringName:
	if speaker == HERO:
		return Dialogues.HERO
	if VOICES.has(speaker):
		return VOICES[speaker]
	return PORTRAITS.get(id, &"")


## His record in the save's [talks].
static func who(id: StringName) -> StringName:
	return StringName("neighbour_%s" % id)


static func heard(id: StringName) -> bool:
	return MetaStore.talk_value(who(id), HEARD_KEY) != 0


static func set_heard(id: StringName) -> void:
	MetaStore.set_talk_value(who(id), HEARD_KEY, 1)


## The speakers of `id`'s greetings, in order.
static func greet_speakers(id: StringName) -> Array:
	if GREETS.has(id):
		return GREETS[id]
	var out: Array = []
	out.resize(GREET_COUNT)
	out.fill(NAME)
	return out


## The lines before `id`'s deal, each {text, name, hero, who (his portrait)} - the last of his meeting
## talk with heard: true; `rng` draws the greeting. A neighbour without his talk in
## the strings says his LINE_1. `meeting` (AUTO, TALK, GREET) as above. The first meeting of
## all the runs - his talk (EVENT_<ID>_TALK_1..N), heard only once its last line is passed
## (left in the middle, it starts over); each one after - a greeting (EVENT_<ID>_GREET_n), never
## the one before. Then his LINE_2 (the deal). With F1 talk/hero_answers off the hero's lines go. The second
## voice (ASIDES) after the lines it answers.
static func opening(id: StringName, rng: RandomNumberGenerator, meeting: int = AUTO) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not _has(id, "TALK_1"):
		if _has(id, "LINE_1"):
			_say(out, id, "LINE_1", NAME)
	elif meeting == TALK or (meeting == AUTO and ResidentEvents.tuned(KNOB) >= 0.5 and not heard(id)):
		var speakers: Array = TALKS[id]
		for k in speakers.size():
			if speakers[k] == HERO and not ShelterTalks.answers_on():
				continue
			_say(out, id, "TALK_%d" % (k + 1), speakers[k])
		out[-1]["heard"] = true
	else:
		_greet(out, id, rng)
	if _has(id, "LINE_2"):
		_say(out, id, "LINE_2", NAME)
	return out


## What is said after `id`'s deal `choice` (opt_n) - his line after it (EVENT_<ID>_AFTER_n; the stray thing's
## EVENT_STRAY_<THING>_AFTER_n), the second voice before it.
static func after(id: StringName, choice: StringName, stray: StringName) -> Array[Dictionary]:
	var n := String(choice).trim_prefix("opt_")
	var out: Array[Dictionary] = []
	_add_aside(out, id, "OPT_" + n)
	_say(out, id, "AFTER_" + n, NAME, stray)
	return out


## What `id` says when the hero comes back to him after his deal (a talk left may be entered
## again), as opening()'s lines: his short line again (EVENT_<ID>_AGAIN, the stray thing's
## EVENT_STRAY_<THING>_AGAIN), till it is written a greeting of his drawn by `rng` (never «держи»
## again: the deal is not given twice), the stray thing its LINE_1. Empty with none.
static func again(id: StringName, stray: StringName, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if _has(id, "AGAIN", stray):
		_say(out, id, "AGAIN", NAME, stray)
	elif is_neighbour(id):
		_greet(out, id, rng)
	elif _has(id, "LINE_1", stray):
		_say(out, id, "LINE_1", NAME, stray)
	return out


## A greeting of `id`'s drawn by `rng`, by its speaker (none written: nothing).
static func _greet(out: Array[Dictionary], id: StringName, rng: RandomNumberGenerator) -> void:
	var n := draw_greet(id, rng)
	if n > 0:
		_say(out, id, "GREET_%d" % n, greet_speakers(id)[n - 1])
		_add_aside(out, id, GREET_ANY)


## One of `id`'s greetings (its number), never the one said the meeting before;
## the save keeps it. 0 when he has none.
static func draw_greet(id: StringName, rng: RandomNumberGenerator) -> int:
	var last := MetaStore.talk_value(who(id), GREET_KEY)
	var pool: Array[int] = []
	for n in range(1, greet_speakers(id).size() + 1):
		if n != last and _has(id, "GREET_%d" % n):
			pool.append(n)
	if pool.is_empty():
		return last if last > 0 and _has(id, "GREET_%d" % last) else 0
	var chosen := pool[rng.randi_range(0, pool.size() - 1)]
	MetaStore.set_talk_value(who(id), GREET_KEY, chosen)
	return chosen


## Rules §8ш.7: the stray thing's room - one of the board's lines
## (EVENT_STRAY_BOARD_n, the Housekeeper's voice) drawn as it is entered; "" with none.
static func stray_board_line(rng: RandomNumberGenerator) -> String:
	var lines: Array[String] = []
	for n in range(1, 10):
		var key := StringName("EVENT_STRAY_BOARD_%d" % n)
		var text := Strings.of(key)
		if text == String(key):
			break
		lines.append(text)
	return "" if lines.is_empty() else lines[rng.randi_range(0, lines.size() - 1)]


static func _has(id: StringName, part: String, stray: StringName = &"") -> bool:
	var key := ResidentEvents.key(id, part, stray)
	return Strings.of(key) != String(key)


## `speaker`'s line `part` of `id`, and the second voice after it.
static func _say(out: Array[Dictionary], id: StringName, part: String, speaker: String, stray: StringName = &"") -> void:
	out.append(_line(id, part, speaker, stray))
	_add_aside(out, id, part)


## What the second voice of `id` says after `part` (nothing with none), the next of its lines there; the save keeps how
## many it has said.
static func _add_aside(out: Array[Dictionary], id: StringName, part: String) -> void:
	var rows: Dictionary = _aside_registry.get(id, ASIDES.get(id, {}))
	var row: Array = rows.get(part, [])
	if row.is_empty():
		return
	var speaker: String = row[0]
	var count := row.size() - 1
	var said := 0
	if count > 1:
		said = MetaStore.talk_value(who(id), ASIDE_KEY + part)
		MetaStore.set_talk_value(who(id), ASIDE_KEY + part, (said + 1) % count)
	var line: String = row[1 + said % count]
	out.append(_line(id, line, speaker))


static func _line(id: StringName, part: String, speaker: String, stray: StringName = &"") -> Dictionary:
	var hero := speaker == HERO
	var name := Strings.of(HERO_NAME) if hero else Strings.of(ResidentEvents.key(id, speaker, stray))
	return {"text": Strings.of(ResidentEvents.key(id, part, stray)), "name": name, "hero": hero, "who": portrait_of(id, speaker)}
