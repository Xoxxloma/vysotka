## A card's level marks (ui/level_pips.gd) in words for the tests: ●●○, a locked one ◌; "" with no marks on the card.
extends RefCounted

const PIPS := preload("res://ui/level_pips.gd")


static func of(pips: PIPS) -> String:
	return of_marks(pips.marks()) if pips != null else ""


static func of_marks(marks: Array[int]) -> String:
	var out := ""
	for mark in marks:
		out += "●" if mark == PIPS.Mark.HELD or mark == PIPS.Mark.GAIN else ("○" if mark == PIPS.Mark.OPEN else "◌")
	return out
