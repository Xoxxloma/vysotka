## The knob ui/strings_stretch (StringsStretch): every string of the table 40 % longer or cut short, the
## game's keys, formats, tags and breaks kept in their order; back as written at 0.
extends TestCase


func cleanup() -> void:
	StringsStretch.apply(StringsStretch.NONE)
	super.cleanup()


func test_long_and_short_keep_what_the_code_reads() -> bool:
	var long := StringsStretch.stretched("Новая игра", StringsStretch.LONG)
	check(long.length() >= ceili("Новая игра".length() * 1.4) and long.length() <= ceili("Новая игра".length() * 1.6), "long: some 40 %% longer: «%s»" % long)
	check(long.begins_with("Новая"), "its words grown, not changed: «%s»" % long)
	check_eq(StringsStretch.stretched("{interact} — выйти", StringsStretch.SHORT), "{interact} вый", "short: the key kept, the word cut")
	var hint := StringsStretch.stretched("{interact} — выйти", StringsStretch.LONG)
	check(hint.begins_with("{interact} — выйти") and hint.length() > "{interact} — выйти".length(), "long: the key untouched: «%s»" % hint)
	check_eq(StringsStretch.stretched("СРЫВ · дно +%d", StringsStretch.SHORT), "СРЫ %d", "short: the format kept")
	check_eq(StringsStretch.stretched("+{n:# жизнь|# жизни} за забег", StringsStretch.SHORT), "{n:# жизнь|# жизни} за", "short: a place by the number kept whole")
	check(StringsStretch.stretched("СРЫВ · дно +%d", StringsStretch.LONG).ends_with("+%d"), "long: the format at its place")
	check_eq(StringsStretch.stretched("%d %%", StringsStretch.LONG), "%d %%", "no words: as it is")
	check_eq(StringsStretch.stretched("[b]Слово[/b] дальше", StringsStretch.SHORT), "[b] Сло [/b]", "short: the tags kept")
	check_eq(StringsStretch.stretched("ВЫХОД", StringsStretch.LONG), "ВЫХОДВЫ", "capitals grown in capitals")
	return true


func test_every_string_keeps_its_formats() -> bool:
	var tokens := RegEx.create_from_string(StringsStretch.TOKEN)
	var keys := Strings.LANGUAGES.keys("ru")
	check(keys.size() > 500, "control: the table's keys: %d" % keys.size())
	var bad: Array[String] = []
	for key in keys:
		var text := Strings.of(StringName(key))
		var want := tokens.search_all(text).map(func(found: RegExMatch) -> String: return found.get_string())
		for p_mode: int in [StringsStretch.LONG, StringsStretch.SHORT]:
			var got := tokens.search_all(StringsStretch.stretched(text, p_mode)).map(func(found: RegExMatch) -> String: return found.get_string())
			if got != want and bad.size() < 5:
				bad.append("%s (%d): %s -> %s" % [key, p_mode, want, got])
	check(bad.is_empty(), "every key, format, tag kept in its order: %s" % [bad])
	return true


func test_the_game_s_strings_stretched_and_back() -> bool:
	var plain := Strings.of(&"MENU_CONTINUE")
	check(StringsStretch.apply(StringsStretch.LONG) > 500, "long: the table's strings")
	var long := Strings.of(&"MENU_CONTINUE")
	check(long.length() > plain.length() and long.begins_with(plain), "«%s» -> «%s»" % [plain, long])
	check_eq(Strings.world(&"MENU_CONTINUE"), plain, "a sign of the world as written")
	StringsStretch.apply(StringsStretch.SHORT)
	check_eq(Strings.of(&"MENU_CONTINUE"), plain.substr(0, StringsStretch.SHORT_LETTERS), "short")
	StringsStretch.apply(StringsStretch.NONE)
	check_eq(Strings.of(&"MENU_CONTINUE"), plain, "0: as written again")
	Tuning.set_value(StringsStretch.KEY, 1.0)
	StringsStretch.apply_knob()
	check(Strings.of(&"MENU_CONTINUE").length() > plain.length(), "the knob 1: long")
	Tuning.set_value(StringsStretch.KEY, 0.0)
	StringsStretch.apply_knob()
	check_eq(Strings.of(&"MENU_CONTINUE"), plain, "the knob 0: as written")
	return true
