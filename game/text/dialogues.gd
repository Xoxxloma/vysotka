## Rules §8н.14-15 (task 19), §8о.1-4 (task 20): the talks as data -
## game/text/dialogues.json, its texts keys of the strings table (the author's
## draft of docs/characters.md, word for word: he edits them in the table).
##
## Per ally its groups (GROUPS) - which one opens a talk (opening()): one line of
## the ally by seniority - the meeting (once, the whole group in order) →
## «after the first breakthrough» (once, in the first talk after breakthrough 1)
## → «the return» (the first talk with him after a return to the shelter: one at
## random, never the same twice running) → the next of «house / tries /
## shelter» in turn (house 1, tries 1, shelter 1, house 2...), each once; when
## they are out, the talk opens at its choice (§8н.14). What was heard is the
## save's (MetaStore's [talks]): «Новая игра» wipes it with the rest. «Задания
## и покупки» (shop) over the list of the shop and the teacher's notebook, at
## random each time it opens (shop_line()). The boss's heads: their lines and
## the one chosen (boss_line(), §8о.4).
##
## The portraits: res://art/portraits/<who>/portrait_<expression>.png (512 px
## copies of assets/characters/<who>/portrait/) - another file of that name is
## another face, nothing else changes. Expressions: calm, talk, surprised and
## each one's own second (SECOND); a line with none shows talk while it types,
## calm after; a missing file shows calm (the hero has calm and hard only).
class_name Dialogues
extends RefCounted

const PATH := "res://text/dialogues.json"
const PORTRAIT := "res://art/portraits/%s/portrait_%s.png"
const HERO := &"hero"
const CALM := &"calm"
const TALK := &"talk"
const SURPRISED := &"surprised"
## Each one's second expression (§8н.15), «second» in the data means it.
const SECOND: Dictionary[StringName, StringName] = {
	&"hero": &"hard", &"doctor": &"focused", &"engineer": &"displeased", &"teacher": &"ironic",
}
## §8о.1: the groups of an ally's lines.
const MEET := "meet"
const AFTER1 := "after1"
const RETURN := "return"
const HOUSE := "house"
const TRIES := "tries"
const SHELTER := "shelter"
const SHOP := "shop"
const GROUPS: Array[String] = [MEET, AFTER1, RETURN, HOUSE, TRIES, SHELTER, SHOP]
## The groups that go round, one a talk, in this order.
const ROUND: Array[String] = [HOUSE, TRIES, SHELTER]
## §8о.4: the boss's heads (BOSS_INTRO_<HEAD>_<N>).
const COOK := &"cook"
const CLEANER := &"cleaner"
const WARDEN := &"warden"
const HEADS: Array[StringName] = [COOK, CLEANER, WARDEN]
## What the save keeps per ally ([talks] <who>/<key>): the meeting heard, «after
## the first breakthrough» heard, the returns it last opened a talk at, the
## return line last said, how far the round has come.
const HEARD_MEET := "meet"
const HEARD_AFTER1 := "after1"
const RETURN_AT := "return_at"
const RETURN_LAST := "return_last"
const ROUND_AT := "round"
## The teacher's tasks done when his notebook was open last ([talks] teacher/...).
const TASKS_SEEN := "tasks_seen"
## The shop's lines: as its screen opens, after a purchase (§8о.2).
const OPEN := "open"
const BOUGHT := "bought"
const TEACHER := &"teacher"

static var _data: Dictionary = {}
static var _loaded: bool = false
static var _portraits: Dictionary[String, Texture2D] = {}
static var _rng := RandomNumberGenerator.new()


## The lines of `who`'s group `group` (each {text, expression, when}); empty with none.
static func keys(who: StringName, group: String) -> Array[Dictionary]:
	_load()
	var out: Array[Dictionary] = []
	var groups: Variant = _data.get(String(who), {})
	if groups is not Dictionary:
		return out
	var list: Variant = (groups as Dictionary).get(group, [])
	if list is not Array:
		return out
	for entry: Variant in list:
		if entry is Dictionary:
			var line := entry as Dictionary
			out.append({"text": StringName(str(line.get("text", ""))), "expression": StringName(str(line.get("expression", ""))), "when": line.get("when", {})})
		elif entry is String:
			out.append({"text": StringName(entry), "expression": &"", "when": {}})
	return out


## Those of `lines` whose `when` is true of `story` (facts() and, the shop's, "on").
static func true_of(lines: Array[Dictionary], story: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for line in lines:
		if fits(line.get("when", {}), story):
			out.append(line)
	return out


## §8о.2 (the critic's review): a line's `when` - every fact it names as it is:
## "end" (death, victory), "more_rooms" and "task_done" (true or false),
## "scrap" ([min, max], max -1 no top), "on" (the shop's open or bought; a line
## naming none counts as open).
static func fits(when: Variant, story: Dictionary) -> bool:
	if when is not Dictionary:
		return true
	for key: Variant in when:
		var want: Variant = (when as Dictionary)[key]
		var have: Variant = story.get(String(key), OPEN if String(key) == "on" else null)
		if want is Array and (want as Array).size() == 2:
			var value := int(have) if have != null else 0
			var low := int((want as Array)[0])
			var high := int((want as Array)[1])
			if value < low or (high >= 0 and value > high):
				return false
		elif want is bool:
			if bool(have) != want:
				return false
		elif str(have) != str(want):
			return false
	return true


## The house / tries / shelter lines in their turn: house 1, tries 1, shelter 1,
## house 2... (a group out of lines skipped).
static func round_of(who: StringName) -> Array[Dictionary]:
	var lists: Array = []
	var longest := 0
	for group in ROUND:
		var list := keys(who, group)
		lists.append(list)
		longest = maxi(longest, list.size())
	var out: Array[Dictionary] = []
	for index in longest:
		for list: Array in lists:
			if index < list.size():
				out.append(list[index])
	return out


## §8о.2: the lines of the first talk with `who` in a return (BasementTalk asks
## once a return; a talk again opens at its choice) - the meeting, all of it, the
## first time; then «after the first breakthrough» once, or «the return» (true to
## the run that ended: its `when`; at random, never the same twice running) - and
## after it the next of the round. The save's marks moved on; empty: the choice.
## Each line {who, text (a key), expression}.
static func opening(who: StringName) -> Array[Dictionary]:
	var story := facts()
	var returns := int(story["returns"])
	var out: Array[Dictionary] = []
	var meet := keys(who, MEET)
	if MetaStore.talk_value(who, HEARD_MEET) == 0 and not meet.is_empty():
		for entry in meet:
			out.append(_line(who, entry))
		MetaStore.set_talk_value(who, HEARD_MEET, 1)
		MetaStore.set_talk_value(who, RETURN_AT, returns)
		return out
	var after1 := keys(who, AFTER1)
	if int(story["breakthroughs"]) >= 1 and MetaStore.talk_value(who, HEARD_AFTER1) == 0 and not after1.is_empty():
		out.append(_line(who, after1[0]))
		MetaStore.set_talk_value(who, HEARD_AFTER1, 1)
	elif returns > MetaStore.talk_value(who, RETURN_AT):
		var back := keys(who, RETURN)
		var last := MetaStore.talk_value(who, RETURN_LAST, -1)
		var pool: Array[int] = []
		for index in back.size():
			if index != last and fits(back[index].get("when", {}), story):
				pool.append(index)
		# None true but the one said last: no return line (true, and never twice running).
		if not pool.is_empty():
			var at := pool[_rng.randi_range(0, pool.size() - 1)]
			out.append(_line(who, back[at]))
			MetaStore.set_talk_value(who, RETURN_LAST, at)
	MetaStore.set_talk_value(who, RETURN_AT, maxi(returns, MetaStore.talk_value(who, RETURN_AT)))
	var turns := round_of(who)
	var turn := MetaStore.talk_value(who, ROUND_AT)
	if turn < turns.size():
		out.append(_line(who, turns[turn]))
		MetaStore.set_talk_value(who, ROUND_AT, turn + 1)
	return out


## §8о.2: a line of `who`'s «задания и покупки» for `on` (OPEN as its screen
## opens, BOUGHT after a purchase), true of the run (`when`), at random; the
## teacher's after a task done since his notebook was open last first. Said: its
## text; "" with none. Opening the teacher's notebook sees his tasks done.
static func shop_line(who: StringName, on: String = OPEN) -> String:
	var story := facts()
	story["on"] = on
	var pool := true_of(keys(who, SHOP), story)
	var news: Array[Dictionary] = []
	for line in pool:
		var when: Variant = line.get("when", {})
		if when is Dictionary and (when as Dictionary).get("task_done", false) == true:
			news.append(line)
	if not news.is_empty():
		pool = news
	if who == TEACHER and on == OPEN:
		MetaStore.set_talk_value(TEACHER, TASKS_SEEN, MetaStore.tasks_done().size())
	if pool.is_empty():
		return ""
	return String(TranslationServer.translate(pool[_rng.randi_range(0, pool.size() - 1)]["text"]))


## §8о.4: the lines of the boss's `head` (keys) and the one chosen (its key; the
## first when the data names none or one past the list).
static func boss_lines(head: StringName) -> Array[StringName]:
	_load()
	var out: Array[StringName] = []
	var boss: Variant = _data.get("boss", {})
	var entry: Variant = (boss as Dictionary).get(String(head), {}) if boss is Dictionary else {}
	if entry is Dictionary:
		for key: Variant in (entry as Dictionary).get("lines", []):
			out.append(StringName(str(key)))
	return out


static func boss_line(head: StringName) -> StringName:
	var lines := boss_lines(head)
	if lines.is_empty():
		return &""
	var boss: Variant = _data.get("boss", {})
	var entry: Variant = (boss as Dictionary).get(String(head), {}) if boss is Dictionary else {}
	var chosen := int((entry as Dictionary).get("chosen", 1)) if entry is Dictionary else 1
	return lines[clampi(chosen, 1, lines.size()) - 1]


static func _line(who: StringName, entry: Dictionary) -> Dictionary:
	return {"who": who, "text": entry["text"], "expression": entry["expression"]}


## The expression a line shows: its own (its speaker's «second» named), or
## talk while it types and calm after.
static func expression_of(line: Dictionary, typing: bool) -> StringName:
	var who := StringName(line.get("who", HERO))
	var asked := StringName(line.get("expression", &""))
	if asked == &"second":
		asked = SECOND.get(who, CALM)
	if asked == &"":
		asked = TALK if typing else CALM
	return asked


## The picture of `who` with `expression`; calm when there is no such file
## (the hero's talk and surprised); null with no calm either.
static func portrait(who: StringName, expression: StringName) -> Texture2D:
	for each: StringName in [expression, CALM]:
		var path := PORTRAIT % [who, each]
		if _portraits.has(path):
			return _portraits[path]
		if ResourceLoader.exists(path):
			var texture := load(path) as Texture2D
			_portraits[path] = texture
			return texture
	return null


## The file of the picture shown (the tests).
static func portrait_path(who: StringName, expression: StringName) -> String:
	var path := PORTRAIT % [who, expression]
	return path if ResourceLoader.exists(path) else PORTRAIT % [who, CALM]


## The story's counters (the save's [story] returns and breakthroughs, §8н.9,
## §8н.11) and the last run's facts the lines' `when` asks (§8о.2).
static func facts() -> Dictionary:
	var run := MetaStore.last_run()
	return {
		"returns": MetaStore.story_returns(), "breakthroughs": MetaStore.breakthroughs(),
		# §8о.2 (the critic's review): the run that ended last.
		"end": run.get("end", ""), "scrap": int(run.get("scrap", 0)),
		"more_rooms": int(run.get("rooms", 0)) > int(run.get("rooms_before", 0)),
		"task_done": MetaStore.tasks_done().size() > MetaStore.talk_value(TEACHER, TASKS_SEEN),
	}


## Reads the file again (a test that changes it).
static func reload() -> void:
	_loaded = false
	_load()


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	_data = {}
	_rng.randomize()
	# As a resource (Godot's JSON): the export packs it with the rest.
	var json := ResourceLoader.load(PATH, "", ResourceLoader.CACHE_MODE_IGNORE) as JSON
	if json == null:
		push_error("Dialogues: no %s" % PATH)
		return
	if json.data is Dictionary:
		_data = json.data
	else:
		push_error("Dialogues: %s is not a JSON object" % PATH)
