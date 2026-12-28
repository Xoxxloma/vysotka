## Small white sparks round the hero's feet (rules §8яяг; §8яд.5в: no teal in a chamber's effects) while a passive of his
## chamber keeps something for his next deed: so many lines as it says (show_lines). Under the hero from the start, unseen;
## its owner frees it. No class_name: preload("res://drum/passives/feet_look.gd").
extends Node3D

const SELF := preload("res://drum/passives/feet_look.gd")
const CRACKLE := preload("res://drum/passives/crackle_look.gd")
const TOP := 0.4
const WIDTH := 0.05

var _sparks: CRACKLE


## `radius` metres round `hero`: two of them at once are told apart by it.
static func under(hero: Hero, radius: float) -> SELF:
	var out := SELF.new()
	out.name = "FxFeet"
	hero.add_child(out)
	out.lay(radius)
	return out


func lay(radius: float) -> void:
	_sparks = CRACKLE.new()
	_sparks.radius = radius
	_sparks.top = TOP
	_sparks.width = WIDTH
	_sparks.color = ChamberFx.FLASH_WHITE
	add_child(_sparks)
	show_lines(0)


## `lines` of them from now; 0 - none.
func show_lines(lines: int) -> void:
	visible = lines > 0
	process_mode = Node.PROCESS_MODE_INHERIT if visible else Node.PROCESS_MODE_DISABLED
	if visible:
		_sparks.lines = lines
