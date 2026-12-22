## What the three in the basement say on the talk's panel (§8и.4): a stub line each for now; a talk shows the
## first line of its ally's list.
class_name BasementLines
extends RefCounted

const LINES: Dictionary[StringName, PackedStringArray] = {
	&"teacher": ["Береги себя там, наверху. Мы будем ждать."],
	&"engineer": ["Принёс лом? Поставлю тебе модуль."],
	&"doctor": ["Садись. Посмотрю, что с тобой."],
}


## The line of `who` the panel shows ("" for one with no lines).
static func line_of(who: StringName, index: int = 0) -> String:
	var lines: PackedStringArray = LINES.get(who, PackedStringArray())
	if lines.is_empty():
		return ""
	return lines[clampi(index, 0, lines.size() - 1)]
