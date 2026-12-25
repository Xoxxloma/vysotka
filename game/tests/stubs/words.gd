## Words of a probe's or a stand-in's things for a test, as rows of the strings table would give them: put() adds them
## to the language shown (or to `locale`), drop() - the test's cleanup() - takes them out.
extends RefCounted

var _table: Translation = null


func put(words: Dictionary[StringName, String], locale: String = "") -> void:
	drop()
	_table = Translation.new()
	_table.locale = locale if not locale.is_empty() else TranslationServer.get_locale()
	for key: StringName in words:
		_table.add_message(key, words[key])
	TranslationServer.add_translation(_table)


func drop() -> void:
	if _table != null:
		TranslationServer.remove_translation(_table)
	_table = null
