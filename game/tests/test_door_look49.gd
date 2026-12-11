## Task 49.P4 (the author: «сейчас двери не сильно видно; предлагаю подсвечивать жёлтым или чтобы
## значки моргали»; of two on the frames his pick «подсветка»): an open door's painted sign lit -
## its pictogram and word in the interface's ochre (Palette.UI_HEAD) brighter, unshaded (no light
## whitens it), never the three's gold; its doorway's edge glowing and a warm light at it. A closed
## door (the fight) shows none; a door shut for maintenance (§8ц.7) its worn paint, unlit.
extends TestCase

const STENCIL := preload("res://rooms/door_stencil.gd")


func _stencil(door: Door) -> Node3D:
	return door.find_child(STENCIL.NAME, true, false) as Node3D


func _icon_material(door: Door) -> StandardMaterial3D:
	var icon := _stencil(door).find_child("Icon", true, false) as MeshInstance3D
	return icon.material_override as StandardMaterial3D if icon != null else null


## A colour's hue as its channels over its red.
func _hue(colour: Color) -> Vector2:
	return Vector2(colour.g / colour.r, colour.b / colour.r)


func test_an_open_door_s_sign_lit_its_doorway_and_a_warm_light() -> bool:
	var door := add_node(Door.new()) as Door
	await frames(1)
	check(_stencil(door) == null or not _stencil(door).visible, "the fight: closed, nothing painted or lit")
	door.open(Door.KIND_NEXT, "Дальше")
	await frames(1)
	var icon := _icon_material(door)
	check(icon != null and icon.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED, "its pictogram lit of itself (no light whitens it)")
	if icon != null:
		var paint := icon.albedo_color
		check(paint.r > Palette.UI_HEAD.r and _hue(paint).is_equal_approx(_hue(Palette.UI_HEAD)), "the interface's ochre, brighter: %s" % paint)
		check(not _hue(paint).is_equal_approx(_hue(Palette.ALLY)), "never the three's gold")
	var word := _stencil(door).find_child("Word", true, false)
	var letter := word.get_child(0) as MeshInstance3D if word != null and word.get_child_count() > 0 else null
	check(letter != null and (letter.material_override as StandardMaterial3D).shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED, "its word lit too")
	var glow := _stencil(door).find_child(STENCIL.GLOW_NAME, true, false)
	check(glow != null, "its doorway's edge glowing")
	var light := glow.find_child("Light", true, false) as OmniLight3D if glow != null else null
	check(light != null and light.light_color.is_equal_approx(Palette.UI_HEAD), "a warm light at it, the ochre")
	check(STENCIL.DOORWAY.is_equal_approx(Vector2(Door.WIDTH, Door.HEIGHT)), "the edge round the door's own doorway")
	return true


func test_a_door_shut_for_maintenance_as_ever() -> bool:
	var door := add_node(Door.new()) as Door
	await frames(1)
	door.lock(Door.KIND_NEXT, "НА ПРОФИЛАКТИКЕ")
	await frames(1)
	var icon := _icon_material(door)
	check(icon != null and icon.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED and icon.albedo_color.is_equal_approx(STENCIL.PAINT), "§8ц.7 its worn paint, unlit")
	check(_stencil(door).find_child(STENCIL.GLOW_NAME, true, false) == null, "no edge, no light")
	return true
