## The player's texts by key (rules §8н.13): game/text/strings.csv as Godot's translation in
## Settings.locale(). A Node says tr(key); static code says Strings.of(key); one with numbers in it -
## Strings.fill(key, {name: value}); a sign of the world itself, Russian in every language - Strings.world(key). The
## keys in a hint are put by the one who shows it: Settings.hint(Strings.of(key), gamepad) - this layer names no
## autoload, a script that loads before them has its texts. A thing's texts go by its id (key_of): a new card, module,
## enemy or purchase is its rows of the table and no second list.
class_name Strings
extends RefCounted

const LANGUAGES := preload("res://text/languages.gd")
## A number's place in a text (fill): «{name}», or by the number «{name:form|form|…}» - a form's «#» the number, a
## form «=2 вдвое» for 2 alone (it goes first), the rest the language's own (LANGUAGES.Plural). A number that rises
## is written «was → now» in the form of what it comes to, never in a form of that number alone.
const SLOT := "\\{(\\w+)(?::([^{}]*))?\\}"
const EXACT := "^=(-?\\d+(?:\\.\\d+)?) ?"

## Between what a number is and what it comes to.
const ARROW := " → "

## A name in quotes («Карепин»), whole: each language has its own.
const QUOTED := &"LIST_QUOTED"

static var _slot_cache: RegEx = RegEx.create_from_string(SLOT)
static var _exact_cache: RegEx = RegEx.create_from_string(EXACT)


## The key of a thing's text: its kind (&"MOD", &"UPGRADE", ...), its id, the text's part ("" the kind's one text).
static func key_of(kind: StringName, id: StringName, part: String = "") -> StringName:
	return StringName("%s_%s%s" % [kind, String(id).to_upper(), "_" + part if not part.is_empty() else ""])


## The text of `key` in the language now (the key itself when the table has none).
static func of(key: StringName) -> String:
	return String(TranslationServer.translate(key))


## True when the table has `key`: a line not written yet is left out, never shown as its key.
static func known(key: StringName) -> bool:
	return of(key) != String(key)


## The text of `key`, "" when the table has none.
static func word(key: StringName) -> String:
	return of(key) if known(key) else ""


## The text of `key` as the world itself shows it - a board, a stencil, a neon, a stamp: Russian in every language.
static func world(key: StringName) -> String:
	var text := LANGUAGES.text_in(LANGUAGES.SOURCE, key)
	return text if not text.is_empty() else String(key)


## The text of `key` with `values` (name -> a number or a String) in its places (SLOT), by the rules of the language
## its text is in; a place none of `values` names stays (hint's actions). `was` - the numbers as they are now where the
## text tells a rise: each that moves is «was → now».
static func fill(key: StringName, values: Dictionary, was: Dictionary = {}) -> String:
	return put(of(key), values, LANGUAGES.shown_in(LANGUAGES.now(), key), was)


## `text` in `language` with `values` in its places (fill).
static func put(text: String, values: Dictionary, language: String, was: Dictionary = {}) -> String:
	var out := ""
	var last := 0
	for slot in _slot_cache.search_all(text):
		var name := slot.get_string(1)
		if not values.has(name):
			continue
		out += text.substr(last, slot.get_start() - last) + _said(values[name], was.get(name), slot.get_string(2), language)
		last = slot.get_end()
	return out + text.substr(last)


## Each number of `values` that is another in `was`: what it was and what it is (x, y), as the text writes the rise.
static func rises(values: Dictionary, was: Dictionary) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for name: String in values:
		if not was.has(name) or values[name] is String or values[name] is StringName:
			continue
		var past: float = was[name]
		var now: float = values[name]
		if not is_equal_approx(past, now):
			out.append(Vector2(past, now))
	return out


## `value` in its place: by `forms` (SLOT's), or as it is with none; `before` - the number it was, null none.
static func _said(value: Variant, before: Variant, forms: String, language: String) -> String:
	if value is String or value is StringName:
		return str(value)
	var number: float = value
	var written := _decimal(number, language)
	var exact := _exact_forms(forms)
	var own: Variant = _form_for(exact, number)
	var risen := false
	if before != null and own != "":
		var past: float = before
		# A thing that was not there is new, no rise of it.
		risen = _decimal(past, language) != written and _form_for(exact, past) != ""
		if risen:
			written = _decimal(past, language) + ARROW + written
	if own != null and not risen:
		return str(own).replace("#", written)
	var plain := PackedStringArray()
	for form in forms.split("|"):
		if _exact_cache.search(form) == null:
			plain.append(form)
	if forms.is_empty() or plain.is_empty():
		return written
	return plain[LANGUAGES.form_of(language, number, plain.size())].replace("#", written)


## The forms of `forms` for one number alone: the number -> its words.
static func _exact_forms(forms: String) -> Dictionary[float, String]:
	var out: Dictionary[float, String] = {}
	for form in forms.split("|"):
		var exact := _exact_cache.search(form)
		if exact != null:
			out[exact.get_string(1).to_float()] = form.substr(exact.get_end())
	return out


## The words of `exact` (_exact_forms) for `number`; null - it has none of its own.
static func _form_for(exact: Dictionary[float, String], number: float) -> Variant:
	for own in exact:
		if is_equal_approx(own, number):
			return exact[own]
	return null


## A thing's name in the language's quotes.
static func quoted(name: String) -> String:
	return fill(QUOTED, {"name": name})


## Whole sentences one after another.
static func sentences(parts: PackedStringArray) -> String:
	return LANGUAGES.gap(LANGUAGES.now()).join(parts)


## A number as the language writes it, a decimal comma in Russian: 2.8 -> "2,8"; 3.0 -> "3";
## 0.375 -> "0,38". `step` > 0 snaps it first: the seconds of a card by 0.1 (0.75 -> "0,8").
static func decimal(value: float, step: float = 0.0) -> String:
	return _decimal(snappedf(value, step) if step > 0.0 else value, LANGUAGES.now())


static func _decimal(value: float, language: String) -> String:
	if is_equal_approx(value, roundf(value)):
		return str(roundi(value))
	var tenths := is_equal_approx(value, snappedf(value, 0.1))
	return ("%.1f" % value if tenths else "%.2f" % snappedf(value, 0.01)).replace(".", LANGUAGES.decimal_sign(language))


## A share as a card's whole percent: 0.225 -> 23 (snapped first: a float's last bit never
## turns a half down).
static func percent(share: float) -> int:
	return roundi(snappedf(share * 100.0, 0.001))
