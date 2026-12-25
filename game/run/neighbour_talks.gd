## What a neighbour says before his deal: his meeting talk the first time of all the runs (the
## save's [talks], MetaStore; F1 «сбросить услышанное» forgets it), a greeting each time after.
## event/meeting_talks 0: no talk, the greeting at once.
## His lines' speakers, his portrait and a second voice breaking in on them are his row's (ResidentDef).
class_name NeighbourTalks
extends RefCounted

const NAME := ResidentDef.NAME
const HERO := ResidentDef.HERO
const HERO_NAME := &"NAME_HERO"
## The part of an aside that comes after any greeting (ResidentDef.asides; a line's own part, OPT_n his deal taken,
## before AFTER_n, the others). Of more than one line one is said a time, in their order round and round: none twice
## till all are said.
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
## The second voices give() added, by event.
static var _aside_registry: Dictionary[StringName, Dictionary] = {}


## The extension point of a second voice (docs/engineering.md §14 П4): `rows` in place of his row's
## `asides`; take() takes it back.
static func give(id: StringName, rows: Dictionary) -> void:
	_aside_registry[id] = rows


static func take(id: StringName) -> void:
	_aside_registry.erase(id)


static func is_neighbour(id: StringName) -> bool:
	var one := ResidentEvents.def(id)
	return one != null and not one.talk.is_empty()


## Whose portrait says `speaker`'s line of `id` (NAME, another voice by him; HERO the hero's):
## &"" for a neighbour with none (the stray thing).
static func portrait_of(id: StringName, speaker: String = NAME) -> StringName:
	if speaker == HERO:
		return Dialogues.HERO
	var one := ResidentEvents.def(id)
	return one.voices.get(speaker, one.portrait) if one != null else &""


## His record in the save's [talks].
static func who(id: StringName) -> StringName:
	return StringName("neighbour_%s" % id)


static func heard(id: StringName) -> bool:
	return MetaStore.talk_value(who(id), HEARD_KEY) != 0


static func set_heard(id: StringName) -> void:
	MetaStore.set_talk_value(who(id), HEARD_KEY, 1)


## The speakers of `id`'s greetings, in order.
static func greet_speakers(id: StringName) -> Array[String]:
	return ResidentEvents.def(id).greets


## The lines before `id`'s deal, each {text, name, hero, who (his portrait)} - the last of his meeting
## talk with heard: true; `rng` draws the greeting. A neighbour without his talk in
## the strings says his LINE_1. `meeting` (AUTO, TALK, GREET) as above. The first meeting of
## all the runs - his talk (EVENT_<ID>_TALK_1..N), heard only once its last line is passed
## (left in the middle, it starts over); each one after - a greeting (EVENT_<ID>_GREET_n), never
## the one before. Then his LINE_2 (the deal). With F1 talk/hero_answers off the hero's lines go. The second
## voice (its asides) after the lines it answers. `instead`: his deals hold another offer in place of the ordinary one
## (ResidentDeal.Row.instead) - LINE_2_<INSTEAD> where he has it.
static func opening(id: StringName, rng: RandomNumberGenerator, meeting: int = AUTO, instead: String = "") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not _has(id, "TALK_1"):
		if _has(id, "LINE_1"):
			_say(out, id, "LINE_1", NAME)
	elif meeting == TALK or (meeting == AUTO and ResidentEvents.tuned(KNOB) >= 0.5 and not heard(id)):
		var speakers := ResidentEvents.def(id).talk
		for k in speakers.size():
			if speakers[k] == HERO and not ShelterTalks.answers_on():
				continue
			_say(out, id, "TALK_%d" % (k + 1), speakers[k])
		out[-1]["heard"] = true
	else:
		_greet(out, id, rng)
	var offer := _written(id, ["LINE_2_" + instead, "LINE_2"])
	if offer != "":
		_say(out, id, offer, NAME)
	return out


## What is said after `id`'s deal `choice` (opt_n) - his line after it (EVENT_<ID>_AFTER_n; the stray thing's
## EVENT_STRAY_<THING>_AFTER_n), the second voice before it. A row taken in place of the ordinary one (`instead`) has its
## own, AFTER_n_<INSTEAD>; a row with no line yet - his first one's.
static func after(id: StringName, choice: StringName, stray: StringName, instead: String = "") -> Array[Dictionary]:
	var n := String(choice).trim_prefix("opt_")
	var out: Array[Dictionary] = []
	_add_aside(out, id, "OPT_" + n)
	var said := _written(id, ["AFTER_%s_%s" % [n, instead], "AFTER_" + n, "AFTER_1"], stray)
	if said != "":
		_say(out, id, said, NAME, stray)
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
		var text := Strings.world(key)
		if text == String(key):
			break
		lines.append(text)
	return "" if lines.is_empty() else lines[rng.randi_range(0, lines.size() - 1)]


## The first of `parts` that `id` has in the table; "" none.
static func _written(id: StringName, parts: Array[String], stray: StringName = &"") -> String:
	for part in parts:
		if _has(id, part, stray):
			return part
	return ""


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
	var rows: Dictionary = _aside_registry.get(id, ResidentEvents.def(id).asides)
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
