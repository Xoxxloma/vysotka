## The game's languages: each a column of text/strings.csv (its header the code) and a row of TABLE - what of a
## language is a rule and no words. An empty cell shows its base's text (`base`, es_419's es_ES), then SOURCE's.
## A new language: its column, its row, its file in project.godot's translations. No class_name:
## preload("res://text/languages.gd"); the game's code asks Strings.
extends RefCounted

## The language the texts are written in; the world's signs stay in it (Strings.world).
const SOURCE := "ru"
## How a language counts things (a text's «{n:form|form|…}»): Russian 1, 2-4, 5 and on (a fraction as 2-4); 1 and
## the rest; one form for all.
enum Plural { ONE_FEW_MANY, ONE_OTHER, SAME }
## `plural`; `decimal` - the sign before the tenths; `pace` - how fast its signs are read beside SOURCE's (a Chinese
## sign says as much as two or three letters); `gap` - what stands between two sentences; `base` - whose text an empty
## cell shows first; `face` - the font with the signs the game's own face (ThemeDB.fallback_font) has not.
const TABLE: Dictionary[String, Dictionary] = {
	"ru": {"plural": Plural.ONE_FEW_MANY, "decimal": ",", "pace": 1.0},
	"en": {"plural": Plural.ONE_OTHER, "decimal": ".", "pace": 1.0},
	"zh_CN": {"plural": Plural.SAME, "decimal": ".", "pace": 0.4, "gap": "", "face": "res://text/fonts/NotoSansSC-Medium.otf"},
	"es_ES": {"plural": Plural.ONE_OTHER, "decimal": ",", "pace": 1.0},
	"es_419": {"plural": Plural.ONE_OTHER, "decimal": ".", "pace": 1.0, "base": "es_ES"},
}
## The key each language calls itself by, in its own column.
const NAME := &"LANG_NAME"
## The settings offer a language with at least this share of SOURCE's texts (its base's counted).
const OFFERED_SHARE := 0.5


## `code` on (SOURCE in place of one not offered yet). Its face stands behind the game's own only while it is on: a
## face behind another makes every line higher, and SOURCE's screens stay as they were.
static func turn_on(code: String) -> void:
	var on := code if offered().has(code) else SOURCE
	ThemeDB.fallback_font.fallbacks = _faces([on])
	TranslationServer.set_locale(on)


## A face for a list of the languages' own names, each in its own signs.
static func names_face() -> Font:
	var out := FontVariation.new()
	out.base_font = ThemeDB.fallback_font
	out.fallbacks = _faces(offered())
	return out


## The language on now (SOURCE for one the game has not).
static func now() -> String:
	var on := TranslationServer.get_locale()
	for code: String in TABLE:
		if TranslationServer.standardize_locale(code) == on:
			return code
	return SOURCE


## Where a key's text is looked for in `code`: itself, its base, SOURCE.
static func chain(code: String) -> PackedStringArray:
	var out := PackedStringArray([code])
	var base: String = _value(code, "base", "")
	if not base.is_empty():
		out.append(base)
	if code != SOURCE:
		out.append(SOURCE)
	return out


## `key`'s text in the column `code` alone; "" for an empty cell.
static func text_in(code: String, key: StringName) -> String:
	for table: Translation in _tables(code):
		var text := String(table.get_message(key))
		if not text.is_empty():
			return text
	return ""


## The language `key`'s text is shown in while `code` is on: the first of its chain with one.
static func shown_in(code: String, key: StringName) -> String:
	for each: String in chain(code):
		if not text_in(each, key).is_empty():
			return each
	return SOURCE


## The languages a player may choose (OFFERED_SHARE), TABLE's order; SOURCE always.
static func offered() -> Array[String]:
	var out: Array[String] = []
	for code: String in TABLE:
		if code == SOURCE or filled(code) >= OFFERED_SHARE:
			out.append(code)
	return out


## The share of SOURCE's texts `code` or its base has.
static func filled(code: String) -> float:
	var has: Dictionary[StringName, bool] = {}
	for each: String in chain(code):
		if each != SOURCE or code == SOURCE:
			for key in keys(each):
				has[key] = true
	return float(has.size()) / maxf(keys(SOURCE).size(), 1.0)


## Which of `forms` forms `count` things take in `code`.
static func form_of(code: String, count: float, forms: int) -> int:
	var whole := absi(roundi(count))
	var form := 0
	var plural: Plural = _value(code, "plural", Plural.SAME)
	match plural:
		Plural.ONE_FEW_MANY:
			var tail := whole % 100
			var few := whole % 10 >= 2 and whole % 10 <= 4 and (tail < 12 or tail > 14)
			if few or not is_equal_approx(count, roundf(count)):
				form = 1
			elif whole % 10 != 1 or tail == 11:
				form = 2
		Plural.ONE_OTHER:
			form = 0 if is_equal_approx(absf(count), 1.0) else 1
	return clampi(form, 0, maxi(forms - 1, 0))


static func decimal_sign(code: String) -> String:
	return _value(code, "decimal", ".")


## What stands between two sentences.
static func gap(code: String) -> String:
	return _value(code, "gap", " ")


## How fast `code`'s signs are read beside SOURCE's.
static func pace(code: String) -> float:
	return _value(code, "pace", 1.0)


static func _value(code: String, what: String, none: Variant) -> Variant:
	return (TABLE.get(code, {}) as Dictionary).get(what, none)


static func _faces(codes: Array[String]) -> Array[Font]:
	var out: Array[Font] = []
	for code in codes:
		var path: String = _value(code, "face", "")
		if not path.is_empty():
			out.append(load(path) as Font)
	return out


## The keys with a text in the column `code`.
static func keys(code: String) -> Array[StringName]:
	var out: Array[StringName] = []
	for table: Translation in _tables(code):
		for key: StringName in table.get_message_list():
			out.append(key)
	return out


## The tables of `code` alone: the server knows es_419 as «es».
static func _tables(code: String) -> Array[Translation]:
	return TranslationServer.find_translations(TranslationServer.standardize_locale(code), true)
