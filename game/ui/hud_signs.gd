## The HUD's answers to what the world asks it to show (docs/engineering.md §1.3: the game sends a signal,
## the interface listens): the Brigade's overheat count under the plan bar (§8яц.1, OverheatMarks) and a
## heal's green «+N» over the hero (HealSign). The scene's root makes it beside the HUD.
## No class_name: preload("res://ui/hud_signs.gd").
extends Node

const OVERHEAT_MARKS := preload("res://ui/overheat_marks.gd")
const HEAL_SIGN := preload("res://ui/heal_sign.gd")


func _ready() -> void:
	Events.overheat_marks_requested.connect(_on_overheat_marks)
	Events.heal_sign_requested.connect(_on_heal_sign)


## Under the HUD's plan bar, once the bar is there.
func _on_overheat_marks(of: int, lit: int, shown: bool) -> void:
	var hud := get_tree().get_first_node_in_group(Groups.GAME_HUD) as GameHud if is_inside_tree() else null
	var marks := OVERHEAT_MARKS.attach(hud) as OVERHEAT_MARKS
	if marks != null:
		marks.show_count(of, lit, shown)


func _on_heal_sign(hero: Node3D, amount: float) -> void:
	HEAL_SIGN.show_on(hero, amount)
