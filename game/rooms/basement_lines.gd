## Rules §8и.4 (D-052, the author: «реплики пока не прорабатываем»): what the
## three in the basement say on the talk's panel. For now one stub line each;
## the text comes later from docs/story.md - replace it here, nothing else
## changes. A list per ally: a talk shows the first line (more lines and their
## order are for later).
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
