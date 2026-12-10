## Acceptance, rules 8sh.7 with task 35.7 (tasks/35-neighbours.md; game-developer2's 6559ecc5, d09673ed): the grey
## taken off - the neighbours in their own colours: warm everyday tones, no red, no teal, no violet, no outline of
## a signal; their tone lighter than the enemies', so that by a creep he reads «not an enemy».
## Each neighbour's look as the game makes it (NeighbourLook.make: his model, his paint lifted) stood in the room,
## read as test_qa_colors reads a toon material (its toon_read: the mean of the picture x its tint, its red and
## teal points); the creep's look the same way for the enemies' tone. The off-shift's «fixer» his own since
## game-developer2's 90d621a8 (a stand-in shooter before it - left out if it ever comes back).
extends "res://tests/qa/qa_base.gd"

const COLORS := preload("res://tests/qa/test_qa_colors.gd")
const NEIGHBOUR_LOOK := "res://art/neighbour_look.gd"
const KNOBS := {&"run/structure": 1.0, &"creep/damage": 0.0, &"wave/spawn_telegraph": 0.0}


## Every neighbour's model: no red or teal points on his pictures, his mean warm (red over blue) and no signal,
## no outline of red; the lot lighter than a creep.
func test_the_neighbours_warm_and_lighter_than_the_enemies() -> bool:
	await start_main(35701, KNOBS)
	no_hit_stop()
	await stage()
	var reader: Object = COLORS.new()
	var creep := spawn(&"creep", player.global_position + Vector3.RIGHT * 3.0)
	await physics_frames(10)
	var creep_reads := _reads(reader, COLORS.look_of(creep))
	check(not creep_reads.is_empty(), "control: the creep's toon read")
	var creep_light := _light(creep_reads)
	var lights: Array[float] = []
	var look_script := load(NEIGHBOUR_LOOK) as GDScript
	for model: String in _models():
		var look: CharacterVisual = look_script.call(&"make", model)
		look.position = player.global_position + Vector3.LEFT * 3.0
		arena.add_child(look)
		var until := clock.now + 3.0
		while not look.has_model() and clock.now < until:
			await physics_frames(1)
		await physics_frames(3)
		var reads := _reads(reader, look)
		check(not reads.is_empty(), "control: %s's toon read" % model)
		if reads.is_empty():
			look.queue_free()
			continue
		var red := 0
		var teal := 0
		var total := 0
		for read: Dictionary in reads:
			red += int(read["red"])
			teal += int(read["teal"])
			total += int(read["total"])
		var mean := _mean(reads)
		# A few specks of the compression are no signal (test_qa_colors' SPECKS_SHARE of a picture's points).
		var specks := float(total) * COLORS.SPECKS_SHARE
		check(red <= specks and teal <= specks, "§8ш.7 %s: no red, no teal on him (%d, %d points of %d, specks up to %.0f)" % [model, red, teal, total, specks])
		check(COLORS.signal_of(mean) != COLORS.VIOLET, "§8ш.7 %s: no violet: %s" % [model, mean])
		check(mean.r >= mean.b, "§8ш.7 %s: a warm tone (red over blue): %s" % [model, mean])
		var outline := _outline(look)
		check(outline.is_empty() or COLORS.signal_of(outline[0]) != COLORS.RED, "§8ш.7 %s: no outline of red: %s" % [model, outline])
		lights.append(_light(reads))
		look.queue_free()
		await physics_frames(2)
	var mean_light := 0.0
	for light in lights:
		mean_light += light / float(maxi(lights.size(), 1))
	check(mean_light > creep_light, "§8ш.7 the neighbours lighter than a creep: %.3f against %.3f" % [mean_light, creep_light])
	await finish()
	return true


## The neighbours' models: each event's (ResidentEvents.MODELS - a stand-in shooter, if any, aside) and those
## standing with them (the queue's man and old man).
static func _models() -> Array[String]:
	var out: Array[String] = []
	for model: String in ResidentEvents.MODELS.values():
		if model != "shooter" and not out.has(model):
			out.append(model)
	for model: String in ["queue_man", "queue_oldman"]:
		if not out.has(model):
			out.append(model)
	return out


## toon_read() of every toon on `look`'s meshes - its material override and its surfaces'.
static func _reads(reader: Object, look: Node) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if look == null:
		return out
	for found in look.find_children("*", "MeshInstance3D", true, false):
		var mesh := found as MeshInstance3D
		if mesh.mesh == null:
			continue
		var materials: Array = [mesh.material_override]
		for surface in mesh.get_surface_override_material_count():
			materials.append(mesh.get_surface_override_material(surface))
		for material: Variant in materials:
			var toon := material as ShaderMaterial
			if toon == null or toon.shader != ArtToon.TOON_SHADER:
				continue
			var texture := toon.get_shader_parameter(&"albedo_texture") as Texture2D
			var tint: Color = COLORS.shader_value(toon, &"albedo_color")
			if texture != null and bool(COLORS.shader_value(toon, &"use_texture")):
				var read: Dictionary = reader.call(&"toon_read", toon, texture, tint)
				if not read.is_empty():
					out.append(read)
			else:
				out.append({"mean": tint, "red": 0, "teal": 0, "total": 1})
	return out


static func _mean(reads: Array[Dictionary]) -> Color:
	var sum := Color(0.0, 0.0, 0.0, 0.0)
	for read: Dictionary in reads:
		sum += read["mean"]
	return sum / float(maxi(reads.size(), 1))


## The luminance of the reads' mean.
static func _light(reads: Array[Dictionary]) -> float:
	var mean := _mean(reads)
	return 0.299 * mean.r + 0.587 * mean.g + 0.114 * mean.b


## The outlines' colours on `look`: its toons' next passes of ink (ink_color).
static func _outline(look: Node) -> Array[Color]:
	var out: Array[Color] = []
	for found in look.find_children("*", "MeshInstance3D", true, false):
		var mesh := found as MeshInstance3D
		var materials: Array = [mesh.material_override]
		for surface in mesh.get_surface_override_material_count():
			materials.append(mesh.get_surface_override_material(surface))
		for material: Variant in materials:
			if material is ShaderMaterial and (material as ShaderMaterial).next_pass is ShaderMaterial:
				var ink := (material as ShaderMaterial).next_pass as ShaderMaterial
				if ink.shader == ArtToon.INK_SHADER:
					out.append(COLORS.shader_value(ink, &"ink_color"))
	return out
