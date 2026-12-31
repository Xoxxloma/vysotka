## The dust under «Импульс» (rules §8яд.5в, §8яяг.8): its front stops where the wave stops striking, whatever makes the
## wave longer; the echo has its own, told of at the spot before it goes and as much farther as it strikes; under the
## enemies' zones, grey, gone within a second, one set of meshes for every wave.
extends TestCase

const Rig := preload("res://tests/stubs/chamber_rig.gd")
const LOOK := preload("res://drum/fx/wave_dust_look.gd")
const JUST := 0.1
const CARD := {&"long_range": 3}

var _rig: Rig


func cleanup() -> void:
	if _rig != null:
		_rig.close()
		_rig = null
	Upgrades.clear()
	super()


func _stage(passives: Array[StringName]) -> void:
	_rig = Rig.new(self, &"wave", passives)
	# Its warm-up under the floor is no wave.
	_rig.rig.effects.reset_history()
	await physics_frames(2)


## The fronts of the looks called `name_of` now; every one with none said (a second of a name is renamed).
func _fronts(name_of: String = "") -> Array[LOOK.Front]:
	var out: Array[LOOK.Front] = []
	for node in _rig.rig.effects.get_children():
		if node is LOOK.Front and String(node.name).begins_with(name_of) and not node.is_queued_for_deletion():
			out.append(node as LOOK.Front)
	return out


func _one(name_of: String) -> LOOK.Front:
	var all := _fronts(name_of)
	check_eq(all.size(), 1, "one %s" % name_of)
	return all[0] if not all.is_empty() else null


## The front of a wave fired now stops between a body struck and one that is not.
func _stops_with_the_wave(what: String) -> float:
	_rig.rig.effects.reset_history()
	await physics_frames(2)
	_rig.fire(&"wave")
	var reach := _one(LOOK.WAVE_NAME).reach
	var inside := _rig.dummy(Vector3(0.0, 0.0, -(reach - JUST)))
	var outside := _rig.dummy(Vector3(reach + JUST, 0.0, 0.0))
	await physics_frames(2)
	_rig.fire(&"wave")
	check(Rig.lost(inside) > 0.0, "%s: struck %.2f m off, the dust's front at %.2f" % [what, reach - JUST, reach])
	check_near(Rig.lost(outside), 0.0, "%s: past the dust nothing" % what)
	inside.free()
	outside.free()
	return reach


func test_the_dust_stops_where_the_wave_does() -> bool:
	await _stage([])
	var plain := await _stops_with_the_wave("the wave")
	Upgrades.apply(CARD)
	var carded := await _stops_with_the_wave("the card of reach")
	Upgrades.clear()
	_rig.hold(&"wave", [&"wave_wide"], 3)
	var wide := await _stops_with_the_wave("the wider wave")
	_rig.raise_chamber(&"wave")
	var most := await _stops_with_the_wave("overclocked too")
	check(plain < carded and plain < wide and wide < most, "each farther: %s" % [[plain, carded, wide, most]])
	return true


func test_the_echo_is_told_of_then_goes_farther() -> bool:
	await _stage([&"wave_ring"])
	_rig.fire(&"wave")
	var first := _one(LOOK.WAVE_NAME).reach
	var spot := _one(LOOK.TREMBLE_NAME).global_position
	check_eq(_fronts(LOOK.ECHO_NAME).size(), 0, "no echo yet")
	_rig.hero.teleport(Vector3(0.0, 0.0, 12.0))
	var past: float = PassiveEffect.of(&"wave_ring").tuning[&"wave_ring/past"]
	var inside := _rig.dummy(Vector3(0.0, 0.0, -(first + past - JUST)))
	var outside := _rig.dummy(Vector3(first + past + JUST, 0.0, 0.0))
	await _rig.wait(0.5)
	check_eq(_fronts(LOOK.TREMBLE_NAME).size(), 1, "0.5 s: the spot trembles still")
	await _rig.wait(0.15)
	check_eq(_fronts(LOOK.TREMBLE_NAME).size(), 0, "0.6 s: no more")
	var echo := _one(LOOK.ECHO_NAME)
	check_near(echo.reach, first + past, "its own front, farther than the wave's")
	check_near(Shot.flat(echo.global_position).distance_to(Shot.flat(spot)), 0.0, "from the same spot")
	check(Rig.lost(inside) > 0.0, "struck just within it")
	check_near(Rig.lost(outside), 0.0, "past it nothing")
	return true


func test_all_waves_are_of_one_set_and_go() -> bool:
	await _stage([&"wave_ring"])
	for turn in 4:
		_rig.fire(&"wave")
		await _rig.wait(0.17)
	var kept := {}
	var fronts := _fronts()
	check(fronts.size() >= 7, "control: waves and echoes under way: %d" % fronts.size())
	for front in fronts:
		for part in front.get_children():
			var many := part as MultiMeshInstance3D
			var mesh: Mesh = many.multimesh.mesh if many != null else (part as MeshInstance3D).mesh
			kept[mesh] = true
			var material := mesh.surface_get_material(0) as ShaderMaterial
			check(material.render_priority < Telegraph.shared_material().render_priority, "under the zones of danger")
			for uniform: String in ["colour", "crest", "trough"]:
				var colour: Variant = RenderingServer.shader_get_parameter_default(material.shader.get_rid(), uniform)
				if colour is Color:
					check((colour as Color).s < 0.1 or (colour as Color).v < 0.1, "grey: %s" % colour)
	check_eq(kept.size(), 3, "three meshes for all of them")
	await _rig.wait(1.5)
	check_eq(_fronts().size(), 0, "none lies on")
	return true


func test_a_new_room_has_none_of_it() -> bool:
	await _stage([&"wave_ring"])
	_rig.fire(&"wave")
	_rig.rig.effects.reset_history()
	check_eq(_fronts().size(), 0, "gone with the room")
	return true
