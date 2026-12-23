## The effect of a module whose row names no script of its own yet: its shot and its aim done by the hero's effects
## as before, through the two calls they hand it. Goes once every module has its file.
## No class_name: preload("res://drum/effects/legacy_effect.gd").
extends ModuleEffect

## (id) -> void: the old cast; (id) -> Form or null: the old aim.
var _cast: Callable
var _form: Callable


func _init(p_id: StringName = &"", cast_old: Callable = Callable(), form_old: Callable = Callable()) -> void:
	id = p_id
	_cast = cast_old
	_form = form_old


func cast(_shot: Shot) -> void:
	_cast.call(id)


func aim_form(_shot: Shot) -> Form:
	return _form.call(id)
