## Task 27 §2-3 (the author's plan; the lead's order of the conditions): what
## the three say as the hero comes back to the shelter, and their talks.
##
## Entry lines (entry(); the author's §8як.1, aac730d): one of the three speaks
## a set of his - 2-3 lines in a row about one thing, a short monologue - of
## the first condition of the run that ended (conditions(), in LEVELS' order:
## a breakthrough > the first meeting > a record > deaths in a row at one place
## > what killed him > the psychosis's breakdown or peak > how far he went >
## nothing special) that any of them has a set for (its `when` true of the
## run); never the set said last, and another speaker than the last when there
## is one. With nothing special (or how far he went) a scene of the three among
## themselves plays instead, each once.
##
## Talks («Поговорить», next_conv()): the first meeting's (the old group meet),
## then «after the breakthrough N» (after_conv N; the old after<N> without it),
## then the talks open (conv, `open` true of the run) in order, none again till
## all open ones are heard; with no talks of his in the file the old round
## (Dialogues.round_next) one line a talk. Task 62.3: a talk `"once": true` (the
## three's explanations, how_*) is heard once - never in the round again, its mark
## kept when the round begins anew; «Напомни» (remind()) says it again on asking.
##
## The lines are the scriptwriter's (game/text/dialogues.json: in, conv,
## after_conv per ally, scenes; keys of the strings table); the old groups of
## task 20 count as the lead had it: meet the first talk, return's lines the
## entry's when no one has a set (their `when`: more_rooms a record, end death
## any death, the rest nothing special; the scriptwriter's sets hold them all
## since 4fe91c4), after<N> the talk after breakthrough N. What was said is
## the save's ([talks]; MetaStore.reset_talks).
class_name ShelterTalks
extends RefCounted

const WHO: Array[StringName] = [&"teacher", &"engineer", &"doctor"]
const FIRST := &"first"
const RECORD := &"record"
const STREAK := &"streak"
const GENERAL := &"general"
## A scene of the three said at entry (entry()'s cond).
const SCENE := &"scene"
const AFTERS: Array[StringName] = [&"after1", &"after2", &"after3", &"after4"]
## What killed him (the save's killer, RunDirector._kind_of_killer); task 100: the
## Kadrovik his own, no fallback to the works' («цеха» are tier 2's).
const KILLERS: Array[String] = ["creep", "brute", "shooter", "trio", "brigade", "works", "kadrovik", "breakdown", "fall"]
## The lead's order: each level's conditions rank alike.
const LEVELS: Array = [
	[&"after4", &"after3", &"after2", &"after1"],
	[FIRST],
	[RECORD],
	[STREAK],
	[&"death_creep", &"death_brute", &"death_shooter", &"death_trio", &"death_brigade", &"death_works", &"death_kadrovik", &"death_breakdown", &"death_fall"],
	[&"psy_break", &"psy_high", &"psy_low"],
	[&"reach_t2", &"reach_trio", &"reach_t1"],
	[GENERAL],
]
## Deaths in a row at one place that make a streak.
const STREAK_FROM := 3
## The run's psychosis peak: under PSY_LOW low, from PSY_HIGH high, at the
## breakdown (Psychosis.MAX) a breakdown; between, none.
const PSY_LOW := 40.0
const PSY_HIGH := 70.0
## What the room as a whole keeps ([talks] shelter/...): the first meeting said,
## the breakthrough last greeted, a scene heard.
const ROOM := &"shelter"
const SAID_FIRST := "in_first"
const SAID_AFTER := "in_after"
const SCENE_HEARD := "scene_"
## §8як.1: the entry set said last («who:id», hashed) and its speaker (hashed).
const IN_SET_LAST := "in_set_last"
const IN_WHO_LAST := "in_who_last"
## Per ally ([talks] <who>/...): a talk heard (conv_<id>), the breakthrough of
## the last talk after one.
const CONV_HEARD := "conv_"
const AFTER_TALK := "after_conv"
## Task 27 §2: F1 «Рыжий отвечает: да / нет» - the hero's answers in a talk.
const ANSWERS_KEY := &"talk/hero_answers"
const TUNING: Dictionary[StringName, float] = {ANSWERS_KEY: 1.0}

static var _rng := RandomNumberGenerator.new()
static var _seeded: bool = false


## The runs to come pick alike (a test's).
static func seed_with(value: int) -> void:
	_rng.seed = value
	_seeded = true


static func answers_on() -> bool:
	return Tuning.f(ANSWERS_KEY, TUNING[ANSWERS_KEY]) >= 0.5


## The psychosis peak's word in the save ("low", "high", "break"; "" between).
static func psy_of(peak: float) -> String:
	if peak >= Psychosis.MAX - 0.001:
		return "break"
	if peak >= PSY_HIGH:
		return "high"
	if peak < PSY_LOW:
		return "low"
	return ""


## The run that ended last and the story, as the lines ask: Dialogues.facts()
## (returns, breakthroughs, end, scrap, more_rooms, task_done) with killer,
## reach, reach_best, psy, record, streak (the save's [last_run]), after (the
## highest breakthrough not greeted yet; 0 none) and first (the meeting not
## said yet).
static func facts() -> Dictionary:
	var run := MetaStore.last_run()
	var out := Dialogues.facts()
	out["killer"] = str(run.get("killer", ""))
	out["reach"] = str(run.get("reach", ""))
	out["reach_best"] = str(run.get("reach_best", ""))
	out["psy"] = str(run.get("psy", ""))
	out["record"] = bool(run.get("record", false))
	out["streak"] = int(run.get("streak", 0))
	var greeted := MetaStore.talk_value(ROOM, SAID_AFTER)
	var reached := clampi(int(out["breakthroughs"]), 0, AFTERS.size())
	out["after"] = reached if reached > greeted else 0
	out["first"] = MetaStore.talk_value(ROOM, SAID_FIRST) == 0
	return out


## The conditions true of `story` (facts()), the first ranking first.
static func conditions(story: Dictionary) -> Array[StringName]:
	var out: Array[StringName] = []
	var after := int(story.get("after", 0))
	if after > 0:
		out.append(AFTERS[after - 1])
	if bool(story.get("first", false)):
		out.append(FIRST)
	if bool(story.get("record", false)):
		out.append(RECORD)
	if int(story.get("streak", 0)) >= STREAK_FROM:
		out.append(STREAK)
	var killer := str(story.get("killer", ""))
	if str(story.get("end", "")) == "death" and KILLERS.has(killer):
		out.append(StringName("death_" + killer))
		# The Brigade is of tier 2's works: its sets first, then theirs.
		if killer == "brigade":
			out.append(&"death_works")
	var psy := str(story.get("psy", ""))
	if not psy.is_empty():
		out.append(StringName("psy_" + psy))
	var reach := str(story.get("reach", ""))
	if not reach.is_empty():
		out.append(StringName("reach_" + reach))
	out.append(GENERAL)
	return out


## The rank of `cond` in the lead's order (0 the first); LEVELS.size() unknown.
static func rank_of(cond: StringName) -> int:
	for level in LEVELS.size():
		if (LEVELS[level] as Array).has(cond):
			return level
	return LEVELS.size()


## §8як.1: the lines said as the hero comes in now - one speaker's set,
## [{who, text, cond, set}] in its order (a scene: its lines, cond SCENE, set
## its id). The save moves on: the set and its speaker said last, the first
## meeting and the breakthrough greeted, the scene heard.
static func entry() -> Array[Dictionary]:
	if not _seeded:
		_rng.randomize()
		_seeded = true
	var story := facts()
	var conds := conditions(story)
	var out: Array[Dictionary] = []
	# The meeting and a breakthrough are this return's: greeted now, said or not.
	if bool(story["first"]):
		MetaStore.set_talk_value(ROOM, SAID_FIRST, 1)
	if int(story["after"]) > 0:
		MetaStore.set_talk_value(ROOM, SAID_AFTER, int(story["after"]))
	if rank_of(conds[0]) >= rank_of(&"reach_t1"):
		var scene := _next_scene(story)
		if not scene.is_empty():
			for line: Variant in scene.get("lines", []):
				if line is Dictionary:
					out.append({"who": StringName(str((line as Dictionary).get("who", ""))), "text": StringName(str((line as Dictionary).get("text", ""))), "cond": SCENE, "set": str(scene.get("id", ""))})
			return out
	var last_set := MetaStore.talk_value(ROOM, IN_SET_LAST)
	var last_who := MetaStore.talk_value(ROOM, IN_WHO_LAST)
	for cond in conds:
		var all: Array = []
		for who in WHO:
			for each in entry_sets(who, cond, story):
				if _hash(StringName("%s:%s" % [who, each["id"]])) != last_set:
					all.append([who, each])
		if all.is_empty():
			continue
		var others := all.filter(func(pick: Array) -> bool: return _hash(pick[0]) != last_who)
		var pool := others if not others.is_empty() else all
		var pick: Array = pool[_rng.randi_range(0, pool.size() - 1)]
		var who: StringName = pick[0]
		var chosen: Dictionary = pick[1]
		for text: StringName in chosen["lines"]:
			out.append({"who": who, "text": text, "cond": cond, "set": chosen["id"]})
		MetaStore.set_talk_value(ROOM, IN_SET_LAST, _hash(StringName("%s:%s" % [who, chosen["id"]])))
		MetaStore.set_talk_value(ROOM, IN_WHO_LAST, _hash(who))
		return out
	return out


## The entry sets of `who` for `cond` whose `when` is true of `story`:
## [{id, lines: [keys]}]. The file's «in» (a set {id, cond, lines, when}; a
## line of before {text, cond} a set of one); with no «in» of his, task 20's
## «return» lines, each a set of one (more_rooms true - a record; end death -
## any death; else nothing special).
static func entry_sets(who: StringName, cond: StringName, story: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var listed: Variant = Dialogues.raw(String(who), "in")
	if listed is Array and not (listed as Array).is_empty():
		for entry: Variant in listed:
			if entry is not Dictionary:
				continue
			var item := entry as Dictionary
			if StringName(str(item.get("cond", ""))) != cond or not Dialogues.fits(item.get("when", {}), story):
				continue
			var lines: Array[StringName] = []
			if item.get("lines") is Array:
				for key: Variant in item["lines"]:
					lines.append(StringName(str(key)))
			elif item.has("text"):
				lines.append(StringName(str(item["text"])))
			if not lines.is_empty():
				out.append({"id": str(item.get("id", lines[0])), "lines": lines})
		return out
	for line in Dialogues.keys(who, Dialogues.RETURN):
		var when: Variant = line.get("when", {})
		if _old_cond_fits(when, cond) and Dialogues.fits(when, story):
			var one: Array[StringName] = [line["text"]]
			out.append({"id": String(line["text"]), "lines": one})
	return out


## Task 20's «return» line (its `when`) said for `cond`.
static func _old_cond_fits(when: Variant, cond: StringName) -> bool:
	var asks: Dictionary = when if when is Dictionary else {}
	if asks.get("more_rooms", null) == true:
		return cond == RECORD
	if str(asks.get("end", "")) == "death":
		return String(cond).begins_with("death_")
	return cond == GENERAL


## §2: the next talk with `who` («Поговорить») - {id, lines: [{who, text,
## expression, answers: [{text, reply}]}]}, marked heard; {} with none. The
## scriptwriter's conv holds every talk, the meeting its MEET_ID (the first
## talk, once, never in the round); with no conv, task 20's meet and round.
const MEET_ID := "meet"
## Task 62.3: «Напомни»'s talk (BasementTalk's).
const REMIND_ID := "remind"


static func next_conv(who: StringName) -> Dictionary:
	var story := facts()
	var convs: Variant = Dialogues.raw(String(who), "conv")
	var listed: Array = convs if convs is Array else []
	# The meeting first, all of it, once (task 20's mark).
	if MetaStore.talk_value(who, Dialogues.HEARD_MEET) == 0:
		for conv: Variant in listed:
			if conv is Dictionary and str((conv as Dictionary).get("id", "")) == MEET_ID:
				MetaStore.set_talk_value(who, Dialogues.HEARD_MEET, 1)
				return {"id": MEET_ID, "lines": _lines(who, (conv as Dictionary).get("lines", []))}
		var meet := Dialogues.keys(who, Dialogues.MEET)
		if not meet.is_empty():
			MetaStore.set_talk_value(who, Dialogues.HEARD_MEET, 1)
			return {"id": MEET_ID, "lines": _old_lines(who, meet)}
	# After the highest breakthrough reached and not talked of.
	var reached := clampi(int(story["breakthroughs"]), 0, AFTERS.size())
	if reached > MetaStore.talk_value(who, AFTER_TALK):
		MetaStore.set_talk_value(who, AFTER_TALK, reached)
		# The old «after N» heard with it (Dialogues.after_due no more says it).
		for n in reached:
			MetaStore.set_talk_value(who, Dialogues.AFTERS[n], 1)
		var after: Variant = Dialogues.raw(String(who), "after_conv")
		var talk: Variant = (after as Dictionary).get(str(reached)) if after is Dictionary else null
		if talk is Dictionary:
			return {"id": "after%d" % reached, "lines": _lines(who, (talk as Dictionary).get("lines", []))}
		var old := Dialogues.true_of(Dialogues.keys(who, Dialogues.AFTERS[reached - 1]), story)
		if not old.is_empty():
			return {"id": "after%d" % reached, "lines": _old_lines(who, old)}
	if not listed.is_empty():
		var open: Array[Dictionary] = []
		for conv: Variant in listed:
			if conv is Dictionary and str((conv as Dictionary).get("id", "")) != MEET_ID and opens((conv as Dictionary).get("open", {}), story) \
					and not (once(conv) and heard_conv(who, str((conv as Dictionary).get("id", "")))):
				open.append(conv)
		if open.is_empty():
			return {}
		var fresh := open.filter(func(c: Dictionary) -> bool: return MetaStore.talk_value(who, CONV_HEARD + str(c.get("id", ""))) == 0)
		if fresh.is_empty():
			# §2: all of the open ones heard - they go round again (task 62.3: a talk
			# said once is not among them).
			for conv in open:
				MetaStore.set_talk_value(who, CONV_HEARD + str(conv.get("id", "")), 0)
			fresh = open
		var next: Dictionary = fresh[0]
		MetaStore.set_talk_value(who, CONV_HEARD + str(next.get("id", "")), 1)
		return {"id": str(next.get("id", "")), "lines": _lines(who, next.get("lines", []))}
	var round := Dialogues.round_next(who, story)
	if not round.is_empty():
		return {"id": "round", "lines": _old_lines(who, [round])}
	return {}


## Task 62.3: talk `conv` (the file's) is said once (`"once": true`).
static func once(conv: Variant) -> bool:
	return conv is Dictionary and bool((conv as Dictionary).get("once", false))


## True when `who`'s talk `id` of the file was heard (its mark in the save).
static func heard_conv(who: StringName, id: String) -> bool:
	return MetaStore.talk_value(who, CONV_HEARD + id) != 0


## Task 62.3 («Напомни»): what `who` may say again - his group remind's items whose
## talk was heard ({text: the hero's question, conv: the talk's id}), in its order.
static func remind_items(who: StringName) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var group: Variant = Dialogues.raw(String(who), "remind")
	var listed: Variant = (group as Dictionary).get("items", []) if group is Dictionary else []
	var items: Array = listed if listed is Array else []
	for item: Variant in items:
		if item is Dictionary and heard_conv(who, str((item as Dictionary).get("conv", ""))):
			out.append({"text": StringName(str((item as Dictionary).get("text", ""))), "conv": str((item as Dictionary).get("conv", ""))})
	return out


## Task 62.3: «Напомни» with `who` - {id REMIND_ID, lines: his question, its answers
## the heard talks' and «Ничего.» (conv ""), shown with the hero's answers off too
## ("remind" true)}; {} with nothing heard.
static func remind(who: StringName) -> Dictionary:
	var items := remind_items(who)
	var group: Variant = Dialogues.raw(String(who), "remind")
	if items.is_empty() or group is not Dictionary:
		return {}
	items.append({"text": StringName(str((group as Dictionary).get("leave", ""))), "conv": ""})
	var ask := {"who": who, "text": StringName(str((group as Dictionary).get("ask", ""))), "expression": &"", "answers": items, "remind": true}
	var lines: Array[Dictionary] = [ask]
	return {"id": REMIND_ID, "lines": lines}


## Task 62.3: talk `id` of `who` said again - its lines, the hero's answers left out
## (their replies too), nothing marked.
static func conv_again(who: StringName, id: String) -> Array[Dictionary]:
	var listed: Variant = Dialogues.raw(String(who), "conv")
	var convs: Array = listed if listed is Array else []
	for conv: Variant in convs:
		if conv is Dictionary and str((conv as Dictionary).get("id", "")) == id:
			var out := _lines(who, (conv as Dictionary).get("lines", []))
			for line in out:
				line["answers"] = []
			return out
	return []


## Task 48.8 (the author: «если выходишь из разговора, второй раз в него зайти
## нельзя, это неправильно»): talk `id` of `who` (next_conv's) left before its last
## line is not heard - the next «Поговорить» opens it again: the meeting, the talk
## after a breakthrough, an open one (next_conv takes the first not heard in the
## file's order: this one).
static func unhear(who: StringName, id: String) -> void:
	var after := id.trim_prefix("after")
	if id == MEET_ID:
		MetaStore.set_talk_value(who, Dialogues.HEARD_MEET, 0)
	elif id.begins_with("after") and after.is_valid_int():
		MetaStore.set_talk_value(who, AFTER_TALK, mini(MetaStore.talk_value(who, AFTER_TALK), int(after) - 1))
	elif not id.is_empty() and id != "round":
		MetaStore.set_talk_value(who, CONV_HEARD + id, 0)


## True when a talk's or a scene's `open` holds for `story`: reach (reached at
## least once: "t1" < "trio" < "t2"), breakthroughs and returns ([min, max],
## max -1 no top); {} at once.
static func opens(open: Variant, story: Dictionary) -> bool:
	if open is not Dictionary:
		return true
	var asks := open as Dictionary
	if asks.has("reach"):
		var best := MetaStore.REACHES.find(str(story.get("reach_best", "")))
		if best < MetaStore.REACHES.find(str(asks["reach"])):
			return false
	for key: String in ["breakthroughs", "returns"]:
		if asks.has(key) and asks[key] is Array and (asks[key] as Array).size() == 2:
			var value := int(story.get(key, 0))
			var low := int((asks[key] as Array)[0])
			var high := int((asks[key] as Array)[1])
			if value < low or (high >= 0 and value > high):
				return false
	return true


## The next scene of the three open and not heard (the file's order), marked
## heard; {} with none.
static func _next_scene(story: Dictionary) -> Dictionary:
	for scene: Variant in Dialogues.scenes():
		if scene is not Dictionary:
			continue
		var id := str((scene as Dictionary).get("id", ""))
		if id.is_empty() or MetaStore.talk_value(ROOM, SCENE_HEARD + id) != 0:
			continue
		if opens((scene as Dictionary).get("open", {}), story):
			MetaStore.set_talk_value(ROOM, SCENE_HEARD + id, 1)
			return scene
	return {}


## A talk's lines of the file: {who, text, expression, answers [{text, reply}]}.
static func _lines(who: StringName, list: Variant) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if list is not Array:
		return out
	for entry: Variant in list:
		if entry is String:
			out.append({"who": who, "text": StringName(entry), "expression": &"", "answers": []})
		elif entry is Dictionary:
			var line := entry as Dictionary
			var answers: Array[Dictionary] = []
			for answer: Variant in line.get("answers", []):
				if answer is Dictionary:
					answers.append({"text": StringName(str((answer as Dictionary).get("text", ""))), "reply": StringName(str((answer as Dictionary).get("reply", ""))),
							"insert": bool((answer as Dictionary).get("insert", false))})
			out.append({"who": who, "text": StringName(str(line.get("text", ""))), "expression": StringName(str(line.get("expression", ""))), "answers": answers})
	return out


## Task 20's lines ({text, expression, when}) as a talk's.
static func _old_lines(who: StringName, list: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for line: Dictionary in list:
		out.append({"who": who, "text": line["text"], "expression": line.get("expression", &""), "answers": []})
	return out


## §2 F1 and the tests: the last run's facts set as if it had ended in `cond`
## (a death of that kind, a record, a streak, a peak, a reach, a breakthrough
## not greeted; general: a death with nothing special).
static func pose(cond: StringName) -> void:
	for key: String in ["killer", "reach", "psy"]:
		MetaStore.set_last_run_fact(key, "")
	MetaStore.set_last_run_fact("end", "death")
	MetaStore.set_last_run_fact("record", false)
	MetaStore.set_last_run_fact("streak", 0)
	MetaStore.set_last_run_fact("rooms", 0)
	MetaStore.set_last_run_fact("rooms_before", 0)
	var name := String(cond)
	# A breakthrough reached before is greeted (only after<N> poses one).
	MetaStore.set_talk_value(ROOM, SAID_AFTER, clampi(MetaStore.breakthroughs(), 0, AFTERS.size()))
	if cond == FIRST:
		MetaStore.set_talk_value(ROOM, SAID_FIRST, 0)
		return
	MetaStore.set_talk_value(ROOM, SAID_FIRST, 1)
	if AFTERS.has(cond):
		var n := AFTERS.find(cond) + 1
		if MetaStore.breakthroughs() < n:
			MetaStore.set_breakthroughs(n)
		MetaStore.set_talk_value(ROOM, SAID_AFTER, n - 1)
	elif cond == RECORD:
		MetaStore.set_last_run_fact("record", true)
		MetaStore.set_last_run_fact("rooms", 2)
		MetaStore.set_last_run_fact("rooms_before", 1)
	elif cond == STREAK:
		MetaStore.set_last_run_fact("streak", STREAK_FROM)
	elif name.begins_with("death_"):
		MetaStore.set_last_run_fact("killer", name.trim_prefix("death_"))
	elif name.begins_with("psy_"):
		MetaStore.set_last_run_fact("psy", name.trim_prefix("psy_"))
	elif name.begins_with("reach_"):
		MetaStore.set_last_run_fact("reach", name.trim_prefix("reach_"))


static func _hash(text: StringName) -> int:
	return hash(String(text)) & 0x7fffffff
