## The game's languages (docs/ARCHITECTURE.md «Тексты и языки»): a thing's words by its id, the world's signs Russian in
## every language, an empty cell's fallback, a language's own number forms, and a translation that keeps its text's places.
extends TestCase

const LANGUAGES := preload("res://text/languages.gd")
const SPOKEN := preload("res://text/spoken.gd")
const Words := preload("res://tests/stubs/words.gd")
const TABLE := "res://text/strings.csv"
const ROW := &"PROBE_WORDS_ROW"
const COUNT := &"PROBE_WORDS_COUNT"

var _words := Words.new()
var _more := Words.new()
var _was: String = ""


func pin() -> void:
	super()
	_was = TranslationServer.get_locale()


func cleanup() -> void:
	_words.drop()
	_more.drop()
	LANGUAGES.turn_on(_was)
	super()


func _missing(keys: Array[StringName]) -> Array[StringName]:
	return keys.filter(func(key: StringName) -> bool: return LANGUAGES.text_in(LANGUAGES.SOURCE, key).is_empty())


func test_every_module_has_its_words() -> bool:
	var keys: Array[StringName] = []
	for id: StringName in ModuleDb.module_ids() + ModuleDb.passive_ids():
		keys.append_array([Strings.key_of(ModuleDef.TEXTS, id, "TITLE"), Strings.key_of(ModuleDef.TEXTS, id, "TEXT")])
	for row: Dictionary in ModuleDb.TROPHY_ROWS:
		var id: StringName = row["id"]
		for part: String in ["TITLE", "TEXT"]:
			keys.append(Strings.key_of(ModuleDef.TEXTS, id, part))
	for id: StringName in ModuleDb.augment_actives():
		keys.append_array([Strings.key_of(ModuleDef.TEXTS, id, "LINE"), Strings.key_of(ModuleDef.TEXTS, id, "LETTERS")])
	check(keys.size() > 100, "control: %d keys" % keys.size())
	check_eq(_missing(keys), [] as Array[StringName], "each module's title, text, line, letters")
	return true


func test_every_card_purchase_and_task_has_its_words() -> bool:
	var keys: Array[StringName] = []
	for id: StringName in Upgrades.pool() + TeacherTasks.PERKS:
		keys.append_array([Strings.key_of(CardTable.TEXTS, id, "TITLE"), Strings.key_of(CardTable.TEXTS, id, "LINE")])
	for id: StringName in MetaPerks.DEFS:
		keys.append_array([Strings.key_of(MetaPerks.TEXTS, id, "TITLE"), Strings.key_of(MetaPerks.TEXTS, id, "LINE")])
	for who: StringName in MetaPerks.ROWS:
		keys.append(Strings.key_of(&"SHOP_TALK", who))
	for row: Dictionary in TeacherTasks.TASKS:
		var id: StringName = row["id"]
		var kind: StringName = row["kind"]
		keys.append_array([Strings.key_of(&"TASK", id, "TEXT"), Strings.key_of(TeacherTasks.KIND_TEXTS, kind)])
	for style: StringName in Styles.ORDER:
		keys.append(Strings.key_of(&"STYLE", style))
	check(keys.size() > 150, "control: %d keys" % keys.size())
	check_eq(_missing(keys), [] as Array[StringName], "each card's, purchase's, task's and style's words")
	return true


func test_no_text_keeps_an_empty_place() -> bool:
	# Every place of a card's, a module's and a purchase's line is given its number.
	var place := RegEx.create_from_string(Strings.SLOT)
	var left: Array[String] = []
	for id: StringName in Upgrades.pool():
		for level in range(1, 4):
			if place.search(Upgrades.line(id, level)) != null:
				left.append("%s %d: %s" % [id, level, Upgrades.line(id, level)])
	for id: StringName in ModuleDb.augment_actives() + ModuleDb.passive_ids():
		for level in range(1, 4):
			var line := preload("res://drum/module_lines.gd").augment_line(id, level)
			if place.search(line) != null:
				left.append("%s %d: %s" % [id, level, line])
	for id: StringName in MetaPerks.DEFS:
		if place.search(MetaPerks.line(id, 1)) != null:
			left.append("%s: %s" % [id, MetaPerks.line(id, 1)])
	check(left.is_empty(), "a place with no number: %s" % [left])
	return true


func test_a_translation_keeps_the_places_and_formats_of_its_text() -> bool:
	var token := RegEx.create_from_string("\\{\\w+|%[-+ 0#]*\\d*(?:\\.\\d+)?[sdfc%]")
	var wrong: Array[String] = []
	for code: String in LANGUAGES.TABLE:
		for key in LANGUAGES.keys(code):
			var said := _tokens(token, LANGUAGES.text_in(code, key))
			var source := _tokens(token, LANGUAGES.text_in(LANGUAGES.SOURCE, key))
			if said != source:
				wrong.append("%s %s: %s, the source's %s" % [code, key, said, source])
	check(wrong.is_empty(), "the places of each text as the source's: %s" % ["\n".join(wrong)])
	return true


## A comma with no quotes round its cell cuts the text and pushes the rest of it into the next language's column.
func test_every_row_of_the_table_keeps_its_columns() -> bool:
	var table := FileAccess.open(TABLE, FileAccess.READ)
	var head := table.get_csv_line()
	var cyrillic := RegEx.create_from_string("[А-Яа-яЁё]")
	var wrong: Array[String] = []
	var rows := 0
	while not table.eof_reached():
		var row := table.get_csv_line()
		rows += 1
		if row.size() > head.size():
			wrong.append("%s: %d cells of %d" % [row[0], row.size(), head.size()])
		for column in range(1, mini(row.size(), head.size())):
			if LANGUAGES.TABLE.has(head[column]) and head[column] != LANGUAGES.SOURCE and cyrillic.search(row[column]) != null:
				wrong.append("%s, %s: «%s»" % [row[0], head[column], row[column]])
	check(rows > LANGUAGES.keys(LANGUAGES.SOURCE).size(), "control: the whole table: %d rows" % rows)
	check(wrong.is_empty(), "no Russian among another language's words, no cell too many: %s" % ["\n".join(wrong)])
	return true


## The places of `text`: the named ones in any order («{hp}»), then the formats in theirs («%d»).
func _tokens(token: RegEx, text: String) -> Array[String]:
	var named: Array[String] = []
	var formats: Array[String] = []
	for found in token.search_all(text):
		var one := found.get_string()
		(named if one.begins_with("{") else formats).append(one)
	named.sort()
	return named + formats


func test_a_sign_of_the_world_is_russian_in_every_language() -> bool:
	var key := &"LED_NOTICE_1"
	var russian := Strings.of(key)
	_words.put({key: "NOTICE", ROW: "of the screen"}, "en")
	TranslationServer.set_locale("en")
	check_eq(Strings.of(key), "NOTICE", "control: the screen's in English")
	check_eq(Strings.world(key), russian, "the board's Russian")
	check(LedBoard.notices_text().has(russian), "and the board itself says it so")
	return true


func test_a_door_s_hint_is_translated_and_its_stencil_is_not() -> bool:
	_words.put({&"ROUTE_STAIRS_8B": "Stairs: more fights"}, "en")
	TranslationServer.set_locale("en")
	var edit := {"path": Tiers.STAIRS}
	check_eq(TierPlan.hint_8b(edit), "Stairs: more fights", "the hint over it")
	check(TierPlan.hint_8b(edit, 1, Strings.world).begins_with("Лестница"), "the words on the floor")
	return true


func test_an_empty_cell_shows_its_base_then_russian() -> bool:
	_words.put({ROW: "ru"}, "ru")
	_more.put({COUNT: "es"}, "es_ES")
	TranslationServer.set_locale("es_419")
	check_eq(LANGUAGES.now(), "es_419", "the language on by its own code")
	check_eq(Strings.of(ROW), "ru", "no Spanish cell: the Russian one")
	check_eq(Strings.of(COUNT), "es", "the Latin American cell empty: Spain's")
	check_eq(LANGUAGES.shown_in("es_419", COUNT), "es_ES", "and by Spain's rules")
	check_eq(LANGUAGES.shown_in("zh_CN", COUNT), "ru", "no Chinese cell: Russian rules")
	return true


func test_a_number_takes_its_language_s_form() -> bool:
	var russian := "{n:# заряд|# заряда|# зарядов}"
	for pair: Array in [[1, "1 заряд"], [2, "2 заряда"], [5, "5 зарядов"], [11, "11 зарядов"], [21, "21 заряд"], [112, "112 зарядов"], [1.5, "1,5 заряда"]]:
		check_eq(Strings.put(russian, {"n": pair[0]}, "ru"), pair[1], "Russian %s" % pair[0])
	var english := "{n:# charge|# charges}"
	for pair: Array in [[1, "1 charge"], [2, "2 charges"], [21, "21 charges"], [1.5, "1.5 charges"]]:
		check_eq(Strings.put(english, {"n": pair[0]}, "en"), pair[1], "English %s" % pair[0])
	check_eq(Strings.put("{n:#次}", {"n": 3}, "zh_CN"), "3次", "Chinese: one form")
	check_eq(Strings.put("{n:=2 вдвое|в # раза}", {"n": 2.0}, "ru"), "вдвое", "a form of its own for a number")
	check_eq(Strings.put("{n:=2 вдвое|в # раза}", {"n": 2.5}, "ru"), "в 2,5 раза", "and the others past it")
	check_eq(Strings.put("{a} - {b}", {"b": 1, "a": "x"}, "en"), "x - 1", "the places by name, in the text's order")
	return true


func test_the_decimal_sign_is_the_language_s() -> bool:
	check_eq(Strings.decimal(0.375), "0,38", "Russian")
	TranslationServer.set_locale("en")
	check_eq(Strings.decimal(0.375), "0.38", "English")
	check_eq(Strings.decimal(3.0), "3", "a whole number with none")
	_words.put({ROW: "{n} s"}, "en")
	_more.put({COUNT: "{n} с"}, "ru")
	check_eq(Strings.fill(ROW, {"n": 1.5}), "1.5 s", "in an English text")
	check_eq(Strings.fill(COUNT, {"n": 1.5}), "1,5 с", "in a text still Russian - Russian's")
	return true


## Texts enough for the settings to offer their language.
func _enough() -> Dictionary[StringName, String]:
	var all := LANGUAGES.keys(LANGUAGES.SOURCE)
	var out: Dictionary[StringName, String] = {}
	for index in ceili(all.size() * LANGUAGES.OFFERED_SHARE):
		out[all[index]] = "a"
	return out


func test_two_numbers_of_a_text_have_names() -> bool:
	# A translation puts them in its own order; a bare "%d" is one a text.
	var format := RegEx.create_from_string("%[-+ 0#]*\\d*(?:\\.\\d+)?[sdf]")
	var wrong := LANGUAGES.keys(LANGUAGES.SOURCE).filter(func(key: StringName) -> bool: return format.search_all(Strings.world(key)).size() > 1)
	check(wrong.is_empty(), "«{name}» in place of the second «%%d» on: %s" % [wrong])
	return true


func test_a_language_is_offered_once_enough_of_it_is_written() -> bool:
	check_eq(LANGUAGES.offered()[0], LANGUAGES.SOURCE, "the source first, always")
	var some := _enough()
	_words.put(some, "en")
	check(LANGUAGES.offered().has("en"), "its share written: offered")
	for code in LANGUAGES.offered():
		check(LANGUAGES.filled(code) >= LANGUAGES.OFFERED_SHARE, "%s: no less than the share" % code)
	_more.put(some, "es_ES")
	check(LANGUAGES.offered().has("es_419"), "the Latin American one with Spain's texts under it")
	return true


func test_the_settings_list_the_languages_offered_by_their_own_names() -> bool:
	_words.put(_enough(), "zh_CN")
	var screen := SettingsScreen.new()
	add_node(screen)
	await frames(2)
	screen.open(SettingsScreen.ACCESS)
	await frames(2)
	var list := screen.control("Language") as OptionButton
	var shown := range(list.item_count).map(func(index: int) -> String: return list.get_item_text(index))
	var named := LANGUAGES.offered().map(func(code: String) -> String: return LANGUAGES.text_in(code, LANGUAGES.NAME))
	check_eq(shown, named, "a line a language offered")
	check(shown.size() > 1, "control: Chinese among them")
	Settings.set_locale("zh_CN")
	check_eq(Settings.locale(), "zh_CN", "chosen")
	check_eq(LANGUAGES.now(), "zh_CN", "and on")
	Settings.reset_all()
	check_eq(LANGUAGES.now(), LANGUAGES.SOURCE, "the settings reset: the source's")
	return true


func test_a_language_not_written_yet_is_not_turned_on() -> bool:
	var unwritten: Array[String] = ["xx"]
	unwritten.append_array(LANGUAGES.TABLE.keys().filter(func(code: String) -> bool: return not LANGUAGES.offered().has(code)))
	for code: String in unwritten:
		LANGUAGES.turn_on(code)
		check_eq(LANGUAGES.now(), LANGUAGES.SOURCE, "%s of another build's settings: Russian" % code)
		Settings.set_locale(code)
		check_eq(Settings.locale(), LANGUAGES.SOURCE, "%s is not chosen" % code)
	return true


func test_chinese_has_its_signs_and_no_other_language_s_lines_grow() -> bool:
	var face := ThemeDB.fallback_font
	var height := face.get_height(UiStyle.FONT_BODY)
	check(not face.has_char(0x6C49), "control: the game's face has none")
	_words.put(_enough(), "zh_CN")
	LANGUAGES.turn_on("zh_CN")
	check(face.has_char(0x6C49), "Chinese on: its signs")
	LANGUAGES.turn_on(LANGUAGES.SOURCE)
	check_near(face.get_height(UiStyle.FONT_BODY), height, "Russian on again: a line's height as it was", 0.01)
	return true


func test_a_chinese_line_breaks_with_no_spaces() -> bool:
	check_eq(Array(UiStyle.words_of("Таран-привод и всё")), ["Таран-привод", "и", "всё"], "words by the spaces")
	check_eq(Array(UiStyle.words_of("双倍伤害。Q")), ["双", "倍", "伤", "害。", "Q"], "Chinese: any sign, its stop with it")
	return true


func test_a_line_stays_by_its_language_s_pace() -> bool:
	var text := "a".repeat(200)
	var russian := SPOKEN.reading(text)
	TranslationServer.set_locale("zh_CN")
	check(SPOKEN.reading(text) > russian, "a Chinese sign is read longer than a letter")
	return true


func test_each_language_calls_itself() -> bool:
	for code: String in LANGUAGES.TABLE:
		check(not LANGUAGES.text_in(code, LANGUAGES.NAME).is_empty(), "%s: its name in its own column" % code)
	return true
