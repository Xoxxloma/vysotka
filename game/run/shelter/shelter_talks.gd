## What the three say as the hero comes back to the shelter (entry sets by the run's
## first true condition, §8як.1), and their talks («Поговорить», «Напомни»); what
## was said is kept in the save ([talks]).
class_name ShelterTalks
extends RefCounted

# Entry: one of the three speaks a set of his (2-3 lines on one thing) of the first
# condition of the run that ended (conditions(), levels()' order) any of them has a set
# for; never the set said last, another speaker than the last when there is one. With
# nothing special (or how far he went) a scene of the three plays instead, each once.
# Talks: the first meeting's, then «after breakthrough N», then the open ones in order,
# none again till all are heard; a talk `"once": true` is heard once, «Напомни» says
# it again. The lines: game/text/dialogues.json (in, conv, after_conv per ally, scenes);
# the old groups (meet, return, after<N>) when a speaker has none.

const ALARM := preload("res://run/alarm.gd")
const WHO: Array[StringName] = [&"teacher", &"engineer", &"doctor"]
const FIRST := &"first"
## §8яю.2: a tier's alarm is not as they last spoke of it (_alarm_news says how).
const RISEN := &"alarm"
const RECORD := &"record"
const STREAK := &"streak"
const GENERAL := &"general"
## A scene of the three said at entry (entry()'s cond).
const SCENE := &"scene"
const AFTERS: Array[StringName] = [&"after1", &"after2", &"after3", &"after4"]
## The conditions of a death, of the highest psychosis and of how far he went: these and the save's word for it.
const DEATH := "death_"
const PSY := "psy_"
const REACH := "reach_"
## What kills him besides the levels' own killers and bosses (killers()): tier 1's enemies by their roles, the
## breakdown, a fall.
const COMMON_KILLERS: Array[String] = ["creep", "brute", "shooter", "breakdown", "fall"]
## Deaths in a row at one place that make a streak.
const STREAK_FROM := 3
## What the room as a whole keeps ([talks] shelter/...): the first meeting said,
## the breakthrough last greeted, a scene heard.
const ROOM := &"shelter"
const SAID_FIRST := "in_first"
const SAID_AFTER := "in_after"
const SCENE_HEARD := "scene_"
## By tier: the level of its alarm they spoke of.
const SAID_ALARM := "in_alarm_"
## The teacher called the hero to his talk of the alarm.
const SAID_ALARM_CALL := "in_alarm_call"
## His talk of it (the file's conv).
const ALARM_CONV := "how_alarm"
## What is new of the alarms (facts()'s "alarm", asked by a set's `when`), the first ranking first: a tier is on alarm
## and the teacher's talk was neither heard nor called to; a tier's alarm rose to its cap; it rose; it fell.
const ALARM_CALL := "call"
const ALARM_FULL := "full"
const ALARM_ROSE := "rose"
const ALARM_FELL := "fell"
## §8як.1: the entry set said last («who:id», hashed) and its speaker (hashed).
const IN_SET_LAST := "in_set_last"
const IN_WHO_LAST := "in_who_last"
## Per ally ([talks] <who>/...): a talk heard (conv_<id>), the breakthrough of
## the last talk after one.
const CONV_HEARD := "conv_"
const AFTER_TALK := "after_conv"
## «Рыжий отвечает: да / нет» - the hero's answers in a talk.
const ANSWERS_KEY := &"talk/hero_answers"
const TUNING: Dictionary[StringName, float] = {ANSWERS_KEY: 1.0}

static var _rng := RandomNumberGenerator.new()
static var _seeded: bool = false


## The runs to come pick alike (a test's).
static func seed_with(value: int) -> void:
	_rng.seed = value
	_seeded = true


## What killed him (the save's killer: the endings' kind_of_killer) that is a condition: COMMON_KILLERS, each level's
## boss and its other enemies' one word (TierDef.killer) - a new boss is one by its level's row.
static func killers() -> Array[String]:
	var out := COMMON_KILLERS.duplicate()
	for boss: BossDef in TierDef.bosses():
		out.append(String(boss.id))
	for tier in range(1, Tiers.MOST + 1):
		var word := Tiers.def(tier).killer
		if word != "":
			out.append(word)
	return out


## The conditions' order: each level's rank alike.
static func levels() -> Array[Array]:
	var deaths: Array[StringName] = []
	for killer in killers():
		deaths.append(StringName(DEATH + killer))
	var reached: Array[StringName] = []
	for reach in MetaStore.REACHES:
		reached.push_front(StringName(REACH + reach))
	return [
		[&"after4", &"after3", &"after2", &"after1"], [FIRST], [RISEN], [RECORD], [STREAK], deaths,
		[&"psy_break", &"psy_high", &"psy_low"], reached, [GENERAL],
	]


static func answers_on() -> bool:
	return Tuning.f(ANSWERS_KEY, TUNING[ANSWERS_KEY]) >= 0.5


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
	out["alarm"] = _alarm_news()
	out["alarm_level"] = _alarm_level()
	out.merge(_game_facts())
	return out


## What a run of the game has by its numbers, whatever the story: ampoules (1 while a run gives them, else 0).
static func _game_facts() -> Dictionary:
	return {"ampoules": int(PsychosisLoop.gives_ampoules())}


## The highest of the tiers' alarms now.
static func _alarm_level() -> int:
	var highest := 0
	for tier in range(1, Tiers.MOST + 1):
		highest = maxi(highest, ALARM.saved(tier).level)
	return highest


## The first news of the alarms not told yet; "" none.
static func _alarm_news() -> String:
	if not ALARM.known():
		return ""
	if _alarm_level() > 0 and MetaStore.talk_value(ROOM, SAID_ALARM_CALL) == 0 and not heard_conv(Dialogues.TEACHER, ALARM_CONV):
		return ALARM_CALL
	for news: String in [ALARM_FULL, ALARM_ROSE, ALARM_FELL]:
		for tier in range(1, Tiers.MOST + 1):
			if _tier_news(tier) == news:
				return news
	return ""


## Tier `tier`'s alarm now by the level they last spoke of; "" the same.
static func _tier_news(tier: int) -> String:
	var alarm := ALARM.saved(tier)
	var told := MetaStore.talk_value(ROOM, SAID_ALARM + str(tier))
	if alarm.level > told:
		return ALARM_FULL if alarm.level >= alarm.cap else ALARM_ROSE
	return ALARM_FELL if alarm.level < told else ""


## `news` told: of the tiers it is true of, the rest wait for another return. The call is of every rise there is.
static func _tell_alarm(news: String) -> void:
	if news == ALARM_CALL:
		MetaStore.set_talk_value(ROOM, SAID_ALARM_CALL, 1)
	for tier in range(1, Tiers.MOST + 1):
		var of_tier := _tier_news(tier)
		if of_tier == news or (news == ALARM_CALL and of_tier in [ALARM_FULL, ALARM_ROSE]):
			_know_alarm(tier)


## Tier `tier`'s alarm as it is now is what the three know.
static func _know_alarm(tier: int) -> void:
	MetaStore.set_talk_value(ROOM, SAID_ALARM + str(tier), ALARM.saved(tier).level)


static func _know_alarms() -> void:
	for tier in range(1, Tiers.MOST + 1):
		_know_alarm(tier)


## The conditions true of `story` (facts()), the first ranking first.
static func conditions(story: Dictionary) -> Array[StringName]:
	var out: Array[StringName] = []
	var after := int(story.get("after", 0))
	if after > 0:
		out.append(AFTERS[after - 1])
	if bool(story.get("first", false)):
		out.append(FIRST)
	if str(story.get("alarm", "")) != "":
		out.append(RISEN)
	if bool(story.get("record", false)):
		out.append(RECORD)
	if int(story.get("streak", 0)) >= STREAK_FROM:
		out.append(STREAK)
	var killer := str(story.get("killer", ""))
	if str(story.get("end", "")) == "death" and killers().has(killer):
		out.append(StringName(DEATH + killer))
		# A boss's sets first, then its tier's other enemies' (the Brigade is of tier 2's works).
		var word := _tier_word(killer)
		if word != "":
			out.append(StringName(DEATH + word))
	var psy := str(story.get("psy", ""))
	if not psy.is_empty():
		out.append(StringName(PSY + psy))
	var reach := str(story.get("reach", ""))
	if not reach.is_empty():
		out.append(StringName(REACH + reach))
	out.append(GENERAL)
	return out


## The word for the other enemies of the tier whose boss `killer` is (TierDef.killer); "" none, or no boss.
static func _tier_word(killer: String) -> String:
	for tier in range(1, Tiers.MOST + 1):
		var def := Tiers.def(tier)
		if String(def.boss.id) == killer:
			return def.killer
	return ""


## The rank of `cond` in levels() (0 the first); their count - unknown.
static func rank_of(cond: StringName) -> int:
	var order := levels()
	for level in order.size():
		if order[level].has(cond):
			return level
	return order.size()


## The first of `conds` one of the three has a set for: one with no lines written yet is as if it were not true.
static func _first_told(conds: Array[StringName], story: Dictionary) -> StringName:
	for cond in conds:
		if WHO.any(func(who: StringName) -> bool: return not entry_sets(who, cond, story).is_empty()):
			return cond
	return GENERAL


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
	# No alarm yet (a save's wiped by F1): a level they spoke of is no fall to tell.
	if not ALARM.known():
		_know_alarms()
	if rank_of(_first_told(conds, story)) >= rank_of(&"reach_t1"):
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
		if cond == RISEN:
			_tell_alarm(str(story["alarm"]))
		return out
	return out


## The entry sets of `who` for `cond` whose `when` is true of `story`:
## [{id, lines: [keys]}]. The file's «in» (a set {id, cond, lines, when}; a
## line of before {text, cond} a set of one); with no «in» of his, the old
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


## The old «return» line (its `when`) said for `cond`.
static func _old_cond_fits(when: Variant, cond: StringName) -> bool:
	var asks: Dictionary = when if when is Dictionary else {}
	if asks.get("more_rooms", null) == true:
		return cond == RECORD
	if str(asks.get("end", "")) == "death":
		return String(cond).begins_with(DEATH)
	return cond == GENERAL


## The next talk with `who` («Поговорить») - {id, lines: [{who, text,
## expression, answers: [{text, reply}]}]}, marked heard; {} with none. The
## file's conv holds every talk, the meeting its MEET_ID (the first talk, once,
## never in the round); with no conv, the old meet and round.
const MEET_ID := "meet"
## «Напомни»'s talk (BasementTalk's).
const REMIND_ID := "remind"
## What an `open` asks as [min, max]: of the story, which only lets a talk be heard first; of the game's numbers
## (_game_facts), which shut a heard one in «Напомни» too.
const STORY_RANGES: Array[String] = ["breakthroughs", "returns", "alarm_level"]
const GAME_RANGES: Array[String] = ["ampoules"]


static func next_conv(who: StringName) -> Dictionary:
	var story := facts()
	var convs: Variant = Dialogues.raw(String(who), "conv")
	var listed: Array = convs if convs is Array else []
	# The meeting first, all of it, once (the old mark).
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
			# All of the open ones heard - they go round again, but a talk said once.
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


## Talk `conv` (the file's) is said once (`"once": true`).
static func once(conv: Variant) -> bool:
	return conv is Dictionary and bool((conv as Dictionary).get("once", false))


## True when `who`'s talk `id` of the file was heard (its mark in the save).
static func heard_conv(who: StringName, id: String) -> bool:
	return MetaStore.talk_value(who, CONV_HEARD + id) != 0


## «Напомни»: what `who` may say again - his group remind's items whose
## talk was heard ({text: the hero's question, conv: the talk's id}), in its order,
## but of what the game has no more (GAME_RANGES).
static func remind_items(who: StringName) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var group: Variant = Dialogues.raw(String(who), "remind")
	var listed: Variant = (group as Dictionary).get("items", []) if group is Dictionary else []
	var items: Array = listed if listed is Array else []
	for item: Variant in items:
		if item is not Dictionary:
			continue
		var id := str((item as Dictionary).get("conv", ""))
		if heard_conv(who, id) and _in_ranges(_conv(who, id).get("open", {}), GAME_RANGES, _game_facts()):
			out.append({"text": StringName(str((item as Dictionary).get("text", ""))), "conv": id})
	return out


## Talk `id` of `who` in the file; {} with none.
static func _conv(who: StringName, id: String) -> Dictionary:
	var listed: Variant = Dialogues.raw(String(who), "conv")
	var convs: Array = listed if listed is Array else []
	for conv: Variant in convs:
		if conv is Dictionary and str((conv as Dictionary).get("id", "")) == id:
			return conv
	return {}


## «Напомни» with `who` - {id REMIND_ID, lines: his question, its answers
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


## Talk `id` of `who` said again - its lines, the hero's answers left out
## (their replies too), nothing marked.
static func conv_again(who: StringName, id: String) -> Array[Dictionary]:
	var out := _lines(who, _conv(who, id).get("lines", []))
	for line in out:
		line["answers"] = []
	return out


## Talk `id` of `who` (next_conv's) left before its last line is not heard - the
## next «Поговорить» opens it again: next_conv takes the first not heard in the
## file's order, this one.
static func unhear(who: StringName, id: String) -> void:
	var after := id.trim_prefix("after")
	if id == MEET_ID:
		MetaStore.set_talk_value(who, Dialogues.HEARD_MEET, 0)
	elif id.begins_with("after") and after.is_valid_int():
		MetaStore.set_talk_value(who, AFTER_TALK, mini(MetaStore.talk_value(who, AFTER_TALK), int(after) - 1))
	elif not id.is_empty() and id != "round":
		MetaStore.set_talk_value(who, CONV_HEARD + id, 0)


## True when a talk's or a scene's `open` holds for `story`: reach (reached at
## least once: "t1" < "trio" < "t2"), breakthroughs, returns, alarm_level (the
## highest of the tiers' now) and ampoules (_game_facts) ([min, max], max -1 no top); {} at once.
static func opens(open: Variant, story: Dictionary) -> bool:
	if open is not Dictionary:
		return true
	var asks := open as Dictionary
	if asks.has("reach"):
		var best := MetaStore.REACHES.find(str(story.get("reach_best", "")))
		if best < MetaStore.REACHES.find(str(asks["reach"])):
			return false
	return _in_ranges(open, STORY_RANGES, story) and _in_ranges(open, GAME_RANGES, story)


## `known` has each of `keys` the `open` asks as [min, max] within it.
static func _in_ranges(open: Variant, keys: Array[String], known: Dictionary) -> bool:
	if open is not Dictionary:
		return true
	var asks := open as Dictionary
	for key in keys:
		if asks.has(key) and asks[key] is Array and (asks[key] as Array).size() == 2:
			var value := int(known.get(key, 0))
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


## The old lines ({text, expression, when}) as a talk's.
static func _old_lines(who: StringName, list: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for line: Dictionary in list:
		out.append({"who": who, "text": line["text"], "expression": line.get("expression", &""), "answers": []})
	return out


## The hero's answers and the tests: the last run's facts set as if it had ended in `cond`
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
	# A breakthrough reached before is greeted (only after<N> poses one), the alarm's news too.
	MetaStore.set_talk_value(ROOM, SAID_AFTER, clampi(MetaStore.breakthroughs(), 0, AFTERS.size()))
	_know_alarms()
	MetaStore.set_talk_value(ROOM, SAID_ALARM_CALL, 1)
	if cond == FIRST:
		MetaStore.set_talk_value(ROOM, SAID_FIRST, 0)
		return
	MetaStore.set_talk_value(ROOM, SAID_FIRST, 1)
	if AFTERS.has(cond):
		var n := AFTERS.find(cond) + 1
		if MetaStore.breakthroughs() < n:
			MetaStore.set_breakthroughs(n)
		MetaStore.set_talk_value(ROOM, SAID_AFTER, n - 1)
	elif cond == RISEN:
		_pose_risen()
	elif cond == RECORD:
		MetaStore.set_last_run_fact("record", true)
		MetaStore.set_last_run_fact("rooms", 2)
		MetaStore.set_last_run_fact("rooms_before", 1)
	elif cond == STREAK:
		MetaStore.set_last_run_fact("streak", STREAK_FROM)
	elif name.begins_with(DEATH):
		MetaStore.set_last_run_fact("killer", name.trim_prefix(DEATH))
	elif name.begins_with(PSY):
		MetaStore.set_last_run_fact("psy", name.trim_prefix(PSY))
	elif name.begins_with(REACH):
		MetaStore.set_last_run_fact("reach", name.trim_prefix(REACH))


## The first tier on alarm, its boss won, and nobody has spoken of it: the call to the teacher's talk while it is not heard.
static func _pose_risen() -> void:
	var alarm := ALARM.saved(ALARM.first_tier())
	alarm.beaten = true
	alarm.level = maxi(alarm.level, 1)
	ALARM.keep(alarm)
	MetaStore.set_talk_value(ROOM, SAID_ALARM + str(alarm.tier), alarm.level - 1)
	MetaStore.set_talk_value(ROOM, SAID_ALARM_CALL, 0)


static func _hash(text: StringName) -> int:
	return hash(String(text)) & 0x7fffffff
