## Task 59 (docs/tasks/59_playtest_task58.md; the author, 15 Dec: «проработай
## чтобы на доске почета были в рамках портреты (все пять передовика)», from the
## made pictures): the honour board's five front cards - the plates one sees in
## its frames, found in its model by their faces (toward the room, in front, the
## large ones) - each carry a portrait in its game texture, not a blank card;
## a faded photo: no colour (red, teal are signals; the art bible), and none of
## them burning like a lit window (40.14: PropLight lifts a prop x1.8).
extends TestCase

const MODEL := "res://art/props/honor_empty/model.glb"
const TEXTURE := "res://art/props/honor_empty/model_0.jpg"
## A blank card's middle is flat (its grain: 0.002); a portrait's, a face and
## its shadows (the five: 0.054-0.069).
const PORTRAIT_SPREAD := 0.03
## A grey photo: the strongest colour in it; red or teal would be far above.
const MAX_COLOUR := 0.08
## 40.14: the white cards (0.84) burnt; x1.8 of 0.5 still under white.
const MAX_VALUE := 0.5


## The card plates' boxes on the texture, in its pixels, left to right.
func _cards(size: Vector2) -> Array[Rect2]:
	var scene := load(MODEL) as PackedScene
	var root := scene.instantiate()
	var groups := {}
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh := (node as MeshInstance3D).mesh
		for surface in mesh.get_surface_count():
			var arrays := mesh.surface_get_arrays(surface)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
			var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			for i in range(0, index.size(), 3):
				var a := points[index[i]]
				var b := points[index[i + 1]]
				var c := points[index[i + 2]]
				var centre := (a + b + c) / 3.0
				var normal := (normals[index[i]] + normals[index[i + 1]] + normals[index[i + 2]]).normalized()
				var area := (b - a).cross(c - a).length() * 0.5
				if normal.z < 0.95 or centre.z < 0.026 or area < 0.005 or absf(centre.x) > 0.4 or centre.y < -0.07 or centre.y > 0.11:
					continue
				var key := snappedf(minf(a.x, minf(b.x, c.x)), 0.01)
				var box := Rect2(uvs[index[i]] * size, Vector2.ZERO)
				box = box.expand(uvs[index[i + 1]] * size).expand(uvs[index[i + 2]] * size)
				if groups.has(key):
					var seen: Rect2 = groups[key]
					box = seen.merge(box)
				groups[key] = box
	root.free()
	var keys := groups.keys()
	keys.sort()
	var out: Array[Rect2] = []
	for key in keys:
		out.append(groups[key])
	return out


func test_the_honour_board_holds_five_portraits() -> bool:
	var texture := load(TEXTURE) as Texture2D
	check(texture != null, "control: the honour board's picture")
	if texture == null:
		return true
	var image := texture.get_image()
	if image.is_compressed():
		image.decompress()
	var cards := _cards(Vector2(image.get_size()))
	check_eq(cards.size(), 5, "control: the board's five front cards found in its model")
	for n in cards.size():
		# The card's middle (half its box): the print, away from the card's edges.
		var box := cards[n].grow_individual(-cards[n].size.x * 0.25, -cards[n].size.y * 0.25, -cards[n].size.x * 0.25, -cards[n].size.y * 0.25)
		var sum := 0.0
		var squares := 0.0
		var count := 0
		var colour := 0.0
		var top := 0.0
		for y in range(int(box.position.y), int(box.end.y)):
			for x in range(int(box.position.x), int(box.end.x)):
				var pixel := image.get_pixel(x, y)
				var value := (pixel.r + pixel.g + pixel.b) / 3.0
				sum += value
				squares += value * value
				count += 1
				colour = maxf(colour, maxf(pixel.r, maxf(pixel.g, pixel.b)) - minf(pixel.r, minf(pixel.g, pixel.b)))
				top = maxf(top, value)
		var mean := sum / maxf(count, 1)
		var spread := sqrt(maxf(squares / maxf(count, 1) - mean * mean, 0.0))
		check(spread > PORTRAIT_SPREAD, "59: card %d holds a portrait, not a blank card: spread %.3f" % [n + 1, spread])
		check(colour < MAX_COLOUR, "59: card %d a grey photo, no colour signal: %.3f" % [n + 1, colour])
		check(top < MAX_VALUE, "59 / 40.14: card %d does not burn like a window: %.3f" % [n + 1, top])
	return true
