## The author's plan 26, А8: the strings of the game stretched, to see the
## interface hold them - the knob `ui/strings_stretch`, read as the strings'
## table is set up (Settings): 0 as written; LONG every one LONG_SHARE longer
## (each word grown by its own letters, so it wraps as words do); SHORT every one
## cut to its first word's first SHORT_LETTERS letters. The game's keys ({grab}),
## the formats (%d, %s, %.1f), the tags ([b]) and the line breaks are kept, in
## their order. A tool of the team's: the keys are read from the table's file
## (game/text/strings.csv - its import packs them out of reach), which a build
## has not; there it does nothing.
class_name StringsStretch
extends RefCounted

const KEY := &"ui/strings_stretch"
const NONE := 0
const LONG := 1
const SHORT := 2
const LONG_SHARE := 0.4
const SHORT_LETTERS := 3
const CSV := "res://text/strings.csv"
## What is never changed: the game's keys, formats, tags, line breaks.
const TOKEN := "\\{[A-Za-z_]+\\}|%[-+ 0#]*\\d*(?:\\.\\d+)?[sdfiexXc%]|\\[[^\\]]*\\]|\\\\n|\\n"
const WORD := "[A-Za-zА-Яа-яЁё]+"

## The mode applied now.
static var mode: int = NONE
static var _original: Translation
static var _made: Translation
static var _token: RegEx
static var _word: RegEx


## The knob's mode applied (Settings, as the strings are set up).
static func apply_knob() -> void:
	apply(clampi(roundi(Tuning.f(KEY, 0.0)), NONE, SHORT))


## The strings of the game in `p_mode`; the keys changed (0 for NONE or nothing
## to read them from).
static func apply(p_mode: int) -> int:
	if p_mode == mode:
		return 0
	if _made != null:
		TranslationServer.remove_translation(_made)
		_made = null
		if _original != null:
			TranslationServer.add_translation(_original)
	mode = NONE
	if p_mode == NONE:
		return 0
	var source := _original if _original != null else TranslationServer.get_translation_object(TranslationServer.get_locale())
	var keys := keys_of(source)
	if source == null or keys.is_empty():
		return 0
	_original = source
	var made := Translation.new()
	made.locale = source.locale
	for key in keys:
		var text := String(source.get_message(key))
		if not text.is_empty():
			made.add_message(key, stretched(text, p_mode))
	TranslationServer.remove_translation(source)
	TranslationServer.add_translation(made)
	_made = made
	mode = p_mode
	return keys.size()


## The table's keys: its file's first column (a build has no file: its
## translation's list, empty for a packed one).
static func keys_of(source: Translation) -> PackedStringArray:
	var out := PackedStringArray()
	if FileAccess.file_exists(CSV):
		var file := FileAccess.open(CSV, FileAccess.READ)
		var first := true
		while file != null and not file.eof_reached():
			var row := file.get_csv_line()
			if first:
				first = false
				continue
			if row.size() > 0 and not row[0].strip_edges().is_empty():
				out.append(row[0].strip_edges())
		return out
	if source != null:
		for key in source.get_message_list():
			out.append(String(key))
	return out


## `text` in `p_mode` (NONE: as it is).
static func stretched(text: String, p_mode: int) -> String:
	match p_mode:
		LONG:
			return _long(text)
		SHORT:
			return _short(text)
	return text


## Its words grown by their own letters till the whole is LONG_SHARE longer.
static func _long(text: String) -> String:
	var words := _words().search_all(text)
	var tokens := _tokens_spans(text)
	var letters := 0
	for found in words:
		if not _inside(tokens, found.get_start()):
			letters += found.get_string().length()
	if letters == 0:
		return text
	var need := ceili(text.length() * LONG_SHARE)
	var out := ""
	var at := 0
	for found in words:
		var start := found.get_start()
		if _inside(tokens, start):
			continue
		var word := found.get_string()
		var more := ceili(float(word.length()) * need / letters)
		out += text.substr(at, found.get_end() - at) + _tail(word, more)
		at = found.get_end()
	return out + text.substr(at)


## Its first word's first SHORT_LETTERS letters, with every key, format, tag and
## break it had, in their order.
static func _short(text: String) -> String:
	var tokens := _tokens_spans(text)
	var first: RegExMatch = null
	for found in _words().search_all(text):
		if not _inside(tokens, found.get_start()):
			first = found
			break
	if first == null:
		return text
	var parts: Array = []
	for span: Vector2i in tokens:
		parts.append([span.x, text.substr(span.x, span.y - span.x)])
	parts.append([first.get_start(), first.get_string().substr(0, SHORT_LETTERS)])
	parts.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]))
	var out := PackedStringArray()
	for part: Array in parts:
		out.append(String(part[1]))
	return " ".join(out).replace(" \n ", "\n")


## `more` letters to grow `word` by: its own, from its start, in its case.
static func _tail(word: String, more: int) -> String:
	var tail := ""
	var lower := word.to_lower()
	var upper := word == word.to_upper()
	for index in more:
		tail += lower[index % lower.length()]
	return tail.to_upper() if upper else tail


static func _tokens_spans(text: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for found in _tokens().search_all(text):
		out.append(Vector2i(found.get_start(), found.get_end()))
	return out


static func _inside(spans: Array[Vector2i], at: int) -> bool:
	for span in spans:
		if at >= span.x and at < span.y:
			return true
	return false


static func _tokens() -> RegEx:
	if _token == null:
		_token = RegEx.create_from_string(TOKEN)
	return _token


static func _words() -> RegEx:
	if _word == null:
		_word = RegEx.create_from_string(WORD)
	return _word
