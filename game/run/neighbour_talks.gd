## Task 37.1 (docs/tasks/37_lines.md, revision 2; the author 10 Dec, 38.10 and
## 38.15): what a neighbour says before his deal. The first meeting of all the runs
## - his meeting talk (EVENT_<ID>_TALK_1..N, who says each line in TALKS), heard only
## once its last line is passed (the save's [talks], MetaStore: left in the middle,
## it starts over next time; F1 «сбросить услышанное» forgets it). Each meeting after
## - one greeting of his drawn (EVENT_<ID>_GREET_n, who says each in GREETS), never
## the one of the meeting before. Then his LINE_2 (the deal) as before. The hero's
## lines (one or two words) are skipped with his answers off (F1 talk/hero_answers,
## as with the three): the neighbour's lines read on whole. event/meeting_talks 0
## (TestCase's pin): no talk, the greeting at once.
class_name NeighbourTalks
extends RefCounted

## Who says a line: the key part of his plate's name (NAME the event's own) or HERO.
const NAME := "NAME"
const HERO := "HERO"
const WOMAN := "NAME_WOMAN"
const MAN := "NAME_MAN"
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
## The save's keys ([talks] neighbour_<id>/...): the talk heard, the greeting last said.
const HEARD_KEY := "talk_heard"
const GREET_KEY := "greet_last"
## 1: the first meeting plays the talk; 0 the greeting at once (the tests' pin).
const KNOB := &"event/meeting_talks"
## How opening() begins: as the save and KNOB say; the meeting talk whatever they
## say; a greeting (the neighbours' tour's laps, NeighbourTour.meeting_of).
const AUTO := 0
const TALK := 1
const GREET := 2
## The neighbours' portraits in the dialogue window (the author 10 Dec, 407cb2ac:
## res://art/portraits/<who>/portrait_calm.png, one each): each event's own voice,
## NAME; the queue's other two by their voices («Крайний», NAME, the old man). The
## foreman's «pacesetter»: «foreman» is the Brigade's brigadier's (BrigadeIntro.WHO, no portrait).
const PORTRAITS: Dictionary[StringName, StringName] = {
	ResidentEvents.MOONSHINE: &"moonshiner", ResidentEvents.QUEUE: &"queue_oldman",
	ResidentEvents.SNITCH: &"snitch", ResidentEvents.RADIO: &"radio_ham",
	ResidentEvents.GRANNY: &"granny", ResidentEvents.FOREMAN: &"pacesetter",
	ResidentEvents.STOREKEEPER: &"storekeeper", ResidentEvents.RED_CORNER: &"lecturer",
	ResidentEvents.OFF_SHIFT: &"fixer",
}
const VOICES: Dictionary[String, StringName] = {WOMAN: &"queue_woman", MAN: &"queue_man"}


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
## the strings says his LINE_1 as before. `meeting` (AUTO, TALK, GREET) as above.
static func opening(id: StringName, rng: RandomNumberGenerator, meeting: int = AUTO) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not _has(id, "TALK_1"):
		if _has(id, "LINE_1"):
			out.append(_line(id, "LINE_1", NAME))
	elif meeting == TALK or (meeting == AUTO and ResidentEvents.tuned(KNOB) >= 0.5 and not heard(id)):
		var speakers: Array = TALKS[id]
		for k in speakers.size():
			if speakers[k] == HERO and not ShelterTalks.answers_on():
				continue
			out.append(_line(id, "TALK_%d" % (k + 1), speakers[k]))
		out[-1]["heard"] = true
	else:
		var n := draw_greet(id, rng)
		if n > 0:
			out.append(_line(id, "GREET_%d" % n, greet_speakers(id)[n - 1]))
	if _has(id, "LINE_2"):
		out.append(_line(id, "LINE_2", NAME))
	return out


## Task 48.8 (the author: «если выходишь из разговора, второй раз в него зайти
## нельзя, это неправильно»): what `id` says when the hero comes back to him after
## his deal - {text, name, who}: his short line again (EVENT_<ID>_AGAIN, the stray
## thing's EVENT_STRAY_<THING>_AGAIN; the scriptwriter's), till it is written a
## greeting of his drawn by `rng` (never «держи» again: the deal is not given twice),
## the stray thing its LINE_1. {} with none.
static func again(id: StringName, stray: StringName, rng: RandomNumberGenerator) -> Dictionary:
	var key := ResidentEvents.key(id, "AGAIN", stray)
	if Strings.of(key) != String(key):
		return _line(id, "AGAIN", NAME) if id != ResidentEvents.STRAY_THING else {"text": Strings.of(key), "name": "", "hero": false, "who": &""}
	if is_neighbour(id):
		var n := draw_greet(id, rng)
		return _line(id, "GREET_%d" % n, greet_speakers(id)[n - 1]) if n > 0 else {}
	var first := ResidentEvents.lines(id, stray)
	return {"text": first[0], "name": "", "hero": false, "who": &""} if not first.is_empty() else {}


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


## Rules §8ш.7 with task 37.1: the stray thing's room - one of the board's lines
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


static func _has(id: StringName, part: String) -> bool:
	var key := ResidentEvents.key(id, part)
	return Strings.of(key) != String(key)


static func _line(id: StringName, part: String, speaker: String) -> Dictionary:
	var hero := speaker == HERO
	var name := Strings.of(HERO_NAME) if hero else Strings.of(ResidentEvents.key(id, speaker))
	return {"text": Strings.of(ResidentEvents.key(id, part)), "name": name, "hero": hero, "who": portrait_of(id, speaker)}
