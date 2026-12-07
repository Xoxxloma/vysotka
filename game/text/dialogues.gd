## Rules §8н.14-15 (task 19), §8о.1-4 (task 20): the talks as data -
## game/text/dialogues.json, its texts keys of the strings table (the author's
## draft of docs/characters.md, word for word: he edits them in the table).
##
## Per ally its groups (GROUPS) - which one opens a talk (opening()): one line of
## the ally by seniority - the meeting (once, the whole group in order) →
## «after the breakthrough N» (§8п.3, task 21: once, in the first talk after
## breakthrough N, the whole group; of several reached only the highest) →
## «the return» (the first talk with him after a return to the shelter: one at
## random, never the same twice running) → the next of «house / tries /
## shelter» in turn (house 1, tries 1, shelter 1, house 2...; §8п.2 from the 3rd
## return the lore the fourth, in order), each once, a line whose `when` is
## false kept for later (§8п.4, the lines of recognition after breakthrough 3);
## when they are out, the talk opens at its choice (§8н.14). What was heard is the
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
## Rules §8п.3 (task 21): after the breakthroughs 2-4, as after1.
const AFTER2 := "after2"
const AFTER3 := "after3"
const AFTER4 := "after4"
const RETURN := "return"
const HOUSE := "house"
const TRIES := "tries"
const SHELTER := "shelter"
## Rules §8п.2 (task 21): the three's lives before the house, in order.
const LORE := "lore"
## Rules §8х.6 (task 21, idea 7): after «остаться» each one's first talk, once.
const STAY := "stay"
const SHOP := "shop"
const GROUPS: Array[String] = [MEET, AFTER1, AFTER2, AFTER3, AFTER4, RETURN, HOUSE, TRIES, SHELTER, LORE, STAY, SHOP]
## The groups after breakthrough 1, 2, 3, 4.
const AFTERS: Array[String] = [AFTER1, AFTER2, AFTER3, AFTER4]
## The groups that go round, one a talk, in this order.
const ROUND: Array[String] = [HOUSE, TRIES, SHELTER]
## §8п.2: the round with the lore its fourth, from story/returns LORE_FROM on.
const CYCLE: Array[String] = [HOUSE, TRIES, SHELTER, LORE]
const LORE_FROM := 3
## §8о.4: the boss's heads (BOSS_INTRO_<HEAD>_<N>).
const COOK := &"cook"
const CLEANER := &"cleaner"
const WARDEN := &"warden"
const HEADS: Array[StringName] = [COOK, CLEANER, WARDEN]
## What the save keeps per ally ([talks] <who>/<key>): the meeting heard, «after
## the breakthrough N» heard (its group's name), the returns it last opened a
## talk at, the return line last said; the round's lines heard - a bit a line,
## by group (HEARD_PREFIX + group: a line skipped by its `when` is not heard and
## waits) - and the group of CYCLE next (ROUND_NEXT). ROUND_AT: the round as
## task 20 kept it (how many of house 1, tries 1, shelter 1, house 2... said),
## read once into the marks (_migrate_round).
const HEARD_MEET := "meet"
const HEARD_AFTER1 := "after1"
const RETURN_AT := "return_at"
const RETURN_LAST := "return_last"
const ROUND_AT := "round"
const HEARD_PREFIX := "heard_"
const ROUND_NEXT := "round_next"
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
## naming none counts as open); §8п.4 "breakthroughs" ([min, max]).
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


## The house / tries / shelter lines in their turn, all of them (`when` not
## asked): house 1, tries 1, shelter 1, house 2... (a group out of lines skipped)
## - the round as task 20 kept it (_migrate_round).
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


## §8о.2, §8п.2: the round's next line of `who` - from the group ROUND_NEXT
## names on, the first group of the round (CYCLE; the lore from story/returns
## LORE_FROM) with a line not heard whose `when` is true: the first such of it.
## Marked heard, the next group after it; {} with none (a line skipped by its
## `when` stays for a later talk, §8п.4).
static func round_next(who: StringName, story: Dictionary) -> Dictionary:
	_migrate_round(who)
	var lore := int(story.get("returns", 0)) >= LORE_FROM
	var at := MetaStore.talk_value(who, ROUND_NEXT)
	for step in CYCLE.size():
		var group := CYCLE[(at + step) % CYCLE.size()]
		if group == LORE and not lore:
			continue
		var marks := MetaStore.talk_value(who, HEARD_PREFIX + group)
		var lines := keys(who, group)
		for index in lines.size():
			if marks & (1 << index) == 0 and fits(lines[index].get("when", {}), story):
				MetaStore.set_talk_value(who, HEARD_PREFIX + group, marks | (1 << index))
				MetaStore.set_talk_value(who, ROUND_NEXT, (CYCLE.find(group) + 1) % CYCLE.size())
				return lines[index]
	return {}


## True once `who`'s line `index` of `group` (a round's) has been said.
static func heard(who: StringName, group: String, index: int) -> bool:
	return MetaStore.talk_value(who, HEARD_PREFIX + group) & (1 << index) != 0


## A save of task 20 (ROUND_AT lines of round_of() said): its lines marked heard
## by group, the next group the one after the last said; once.
static func _migrate_round(who: StringName) -> void:
	var said := MetaStore.talk_value(who, ROUND_AT)
	if said <= 0:
		return
	var turns := round_of(who)
	var last := ""
	for turn in mini(said, turns.size()):
		var line: Dictionary = turns[turn]
		for group in ROUND:
			var index := keys(who, group).map(func(entry: Dictionary) -> StringName: return entry["text"]).find(line["text"])
			if index >= 0:
				MetaStore.set_talk_value(who, HEARD_PREFIX + group, MetaStore.talk_value(who, HEARD_PREFIX + group) | (1 << index))
				last = group
	if not last.is_empty():
		MetaStore.set_talk_value(who, ROUND_NEXT, (CYCLE.find(last) + 1) % CYCLE.size())
	MetaStore.set_talk_value(who, ROUND_AT, 0)


## §8п.3: the group «after the breakthrough N» to say to `who` now - the highest
## N reached (story's breakthroughs) not heard that has lines - all of its lines
## true of `story`; it and the lower ones marked heard. Empty with none.
static func after_due(who: StringName, story: Dictionary) -> Array[Dictionary]:
	var reached := clampi(int(story.get("breakthroughs", 0)), 0, AFTERS.size())
	for n in range(reached, 0, -1):
		var group := AFTERS[n - 1]
		if MetaStore.talk_value(who, group) != 0:
			break
		var lines := true_of(keys(who, group), story)
		if lines.is_empty():
			continue
		for lower in n:
			MetaStore.set_talk_value(who, AFTERS[lower], 1)
		return lines
	var none: Array[Dictionary] = []
	return none


## §8о.2: the lines of the first talk with `who` in a return (BasementTalk asks
## once a return; a talk again opens at its choice) - the meeting, all of it, the
## first time; then «after the breakthrough N» (§8п.3: the highest reached not
## heard, all of its lines) once, or «the return» (true to the run that ended:
## its `when`; at random, never the same twice running) - and after it the next
## of the round (round_next). The save's marks moved on; empty: the choice. Each
## line {who, text (a key), expression}.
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
	# §8х.6: «остаться» chosen - its line first, once (the group's name its mark).
	var stay := keys(who, STAY)
	if MetaStore.ending() == MetaStore.ENDING_STAY and MetaStore.talk_value(who, STAY) == 0 and not stay.is_empty():
		for entry in stay:
			out.append(_line(who, entry))
		MetaStore.set_talk_value(who, STAY, 1)
		MetaStore.set_talk_value(who, RETURN_AT, maxi(returns, MetaStore.talk_value(who, RETURN_AT)))
		return out
	var after := after_due(who, story)
	if not after.is_empty():
		for entry in after:
			out.append(_line(who, entry))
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
	var next := round_next(who, story)
	if not next.is_empty():
		out.append(_line(who, next))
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


## The author's 7а (7 December; was §8о.4's «the one chosen», the first): a line
## of the boss's `head` at random of its five, never the one it said last (the
## save's [talks] boss/<head>_last); the data's "chosen" no longer read.
static func boss_line(head: StringName) -> StringName:
	var lines := boss_lines(head)
	if lines.is_empty():
		return &""
	var last := MetaStore.talk_value(BOSS_SAVE, "%s_last" % head, -1)
	var pool: Array[int] = []
	for index in lines.size():
		if index != last:
			pool.append(index)
	if pool.is_empty():
		pool.append(0)
	var at := pool[_rng.randi_range(0, pool.size() - 1)]
	MetaStore.set_talk_value(BOSS_SAVE, "%s_last" % head, at)
	return lines[at]


## What the save keeps of the boss's lines ([talks] boss/...).
const BOSS_SAVE := &"boss"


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


## Task 27 §3: the data a test plays with in place of the file (reload() puts
## the file back); the scriptwriter's lines live in the file only.
static func use_data(data: Dictionary) -> void:
	_loaded = true
	_data = data
	_rng.randomize()


## Task 27 §3 (ShelterTalks): `who`'s group `group` as the file has it (the new
## groups: in, conv, after_conv - lists and dictionaries); null with none.
static func raw(who: String, group: String) -> Variant:
	_load()
	var groups: Variant = _data.get(who, {})
	return (groups as Dictionary).get(group) if groups is Dictionary else null


## Task 27 §3: the scenes of the three among themselves (the file's root "scenes").
static func scenes() -> Array:
	_load()
	var list: Variant = _data.get("scenes", [])
	return list if list is Array else []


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
