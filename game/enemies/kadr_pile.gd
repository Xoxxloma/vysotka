## A pile of the Kadrovik's archive (§8яэ.4): it warns, falls and blocks as a ceiling's chunk does, but it is a box
## of files that lands. No class_name: preload("res://enemies/kadr_pile.gd").
extends FallingChunk


func _land_sound() -> StringName:
	return &"files_fall"
