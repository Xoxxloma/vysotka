## White sparks round the hero's feet, out of his ring (rules §8яяг; §8яд.5в: no teal in a chamber's effects): his next dash
## is charged by a passive of his chamber. Under the hero from the start, unseen; its owner frees it. No class_name: preload("res://drum/passives/feet_look.gd").
extends Node3D

const SELF := preload("res://drum/passives/feet_look.gd")
const CRACKLE := preload("res://drum/passives/crackle_look.gd")
const LINES := 5
const RADIUS := 0.85
const TOP := 0.4
const WIDTH := 0.07
const RIM := 0.03

var _sparks: CRACKLE


static func under(hero: Hero) -> SELF:
	var out := SELF.new()
	out.name = "FxFeet"
	hero.add_child(out)
	out.lay()
	return out


func lay() -> void:
	_sparks = CRACKLE.new()
	_sparks.lines = LINES
	_sparks.radius = RADIUS
	_sparks.top = TOP
	_sparks.width = WIDTH
	_sparks.rim = RIM
	_sparks.color = ChamberFx.FLASH_WHITE
	add_child(_sparks)
	charged(false)


func charged(on: bool) -> void:
	visible = on
	process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
