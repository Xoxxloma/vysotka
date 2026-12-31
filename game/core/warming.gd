## Whether a warm-up has any use: a thing's first of its kind built and drawn in the dark, before a fight waits for it
## (EnemyWarmup, FreightLift). No class_name: preload("res://core/warming.gd").
extends RefCounted


## The game has a picture. With no video renderer (Godot's headless display) nothing is ever drawn: no pipeline to make,
## no frame to freeze, a warm-up would only build bodies and free them.
static func has_use() -> bool:
	return DisplayServer.get_name() != "headless"
