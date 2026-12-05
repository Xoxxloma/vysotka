## Rules §8н.14-15 (task 19): the talks as data - game/text/dialogues.json, its
## texts keys of the strings table. Per ally a list of groups; the first whose
## `when` fits the story's counters (`returns`, `breakthroughs`: [min, max], max
## -1 no top) is played. Task 20 adds the author's groups with no new code.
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

static var _data: Dictionary = {}
static var _loaded: bool = false
static var _portraits: Dictionary[String, Texture2D] = {}


## The groups of `who` as the file has them (each {id, when?, lines}).
static func groups(who: StringName) -> Array:
	_load()
	var list: Variant = _data.get(String(who), [])
	return list if list is Array else []


## The lines `who` says now: the first group whose `when` fits `facts`
## ({"returns": n, "breakthroughs": n}); each line {who, text (the key), expression}.
## Empty with no group.
static func pick(who: StringName, facts: Dictionary = {}) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for group: Variant in groups(who):
		if group is not Dictionary or not fits((group as Dictionary).get("when", {}), facts):
			continue
		for line: Variant in (group as Dictionary).get("lines", []):
			if line is Dictionary:
				out.append({
					"who": StringName(str((line as Dictionary).get("who", who))),
					"text": StringName(str((line as Dictionary).get("text", ""))),
					"expression": StringName(str((line as Dictionary).get("expression", ""))),
				})
		return out
	return out


## True when every counter `when` names lies in its [min, max] (max -1: no top).
static func fits(when: Variant, facts: Dictionary) -> bool:
	if when is not Dictionary:
		return true
	for key: Variant in when:
		var span: Variant = (when as Dictionary)[key]
		var value := int(facts.get(String(key), 0))
		if span is Array and (span as Array).size() == 2:
			var low := int((span as Array)[0])
			var high := int((span as Array)[1])
			if value < low or (high >= 0 and value > high):
				return false
	return true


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


## The story's counters the groups' `when` asks: the save's [story] returns
## and breakthroughs (game-developer's keys, §8н.9, §8н.11).
static func facts() -> Dictionary:
	var config := ConfigFile.new()
	config.load(MetaStore.file())
	return {
		"returns": int(config.get_value(MetaStore.STORY_SECTION, "returns", 0)),
		"breakthroughs": int(config.get_value(MetaStore.STORY_SECTION, "breakthroughs", 0)),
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
	# As a resource (Godot's JSON): the export packs it with the rest.
	var json := ResourceLoader.load(PATH, "", ResourceLoader.CACHE_MODE_IGNORE) as JSON
	if json == null:
		push_error("Dialogues: no %s" % PATH)
		return
	if json.data is Dictionary:
		_data = json.data
	else:
		push_error("Dialogues: %s is not a JSON object" % PATH)
