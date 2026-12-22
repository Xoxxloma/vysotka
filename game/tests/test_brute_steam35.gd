## A brute's steam (puff, paint, fade) is one for all brutes and outlives a wave's last brute: a body's own
## particle material went with the last brute and its shader compiled anew at the next wave (engineering §11.1).
extends TestCase

const BRUTE := preload("res://enemies/brute.tscn")

var _bodies: Array[Node] = []


func cleanup() -> void:
	for body in _bodies:
		if is_instance_valid(body):
			if body.get_parent() != null:
				body.get_parent().remove_child(body)
			body.free()
	_bodies.clear()
	super()


func _brute() -> BruteLook:
	var body := BRUTE.instantiate()
	add_node(body)
	_bodies.append(body)
	var look := body.find_children("*", "BruteLook", true, false)
	return look[0] as BruteLook if not look.is_empty() else null


func test_the_steam_one_for_all_kept_past_the_last() -> bool:
	var first := _brute()
	var second := _brute()
	await physics_frames(2)
	check(first != null and second != null and first.has_model() and second.has_model(), "control: two brutes drawn")
	if first == null or second == null or first.steam() == null or second.steam() == null:
		return true
	check(first.steam().material_override == second.steam().material_override, "35 the brutes' steam one paint for all")
	check(first.steam().mesh == second.steam().mesh and first.steam().color_ramp == second.steam().color_ramp, "35 the brutes' steam one puff and one fade for all")
	var kept: WeakRef = weakref(first.steam().material_override)
	for body in _bodies:
		body.queue_free()
	_bodies.clear()
	first = null
	second = null
	await physics_frames(3)
	check(kept.get_ref() != null, "35 the steam's paint kept past the last brute (its shader not compiled anew at the next wave)")
	return true
