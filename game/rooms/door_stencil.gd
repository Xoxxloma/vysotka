## Rules §8б.19 (task 47.4, the author on doors_47_4.jpg: «мне нравится трафарет на
## полу»): a door's sign painted through a stencil on the floor before its doorway -
## the way's pictogram (game/art/ui/door_stencils, tools/art/door_stencils.py), its
## word under it, the decrees of the way beside it (the Housekeeper's amber, as on
## his boards, §8ям.2); worn ochre paint, no white and no colour of a signal. Read
## from the game's camera far off; what the way gives stands in the door's line when
## the hero is at it (Door). Under the Door, in its
## frame (+Z into the room): the pictogram FROM_WALL off the wall, its top to the
## door; beside the doorway's middle - the flat's leaf (DoorLook's way of a door with
## no doorway cut) swings over its left side.
extends Node3D

const NAME := "DoorStencil"
const PATH := "res://art/ui/door_stencils/%s.png"
const PAINT := Color(0.56, 0.42, 0.18)
## The pictogram's side, m; a room's own small signs (EventRoom's) SMALL.
const SIZE := 1.8
const SMALL := 1.2
const FROM_WALL := 0.35
const WORD_HEIGHT := 0.32
const WORD_GAP := 0.1
const DECREE_SIZE := 0.6
const DECREE_GAP := 0.08
## Over the floor's tiles, under anything standing on it.
const LIFT := 0.012
## The flats' pictogram aside, off the leaf of a door whose doorway is not cut.
const LEAF_SIDE := 0.75

## The paint by pictogram (one material each), the letters' paint.
static var _paints: Dictionary[String, StandardMaterial3D] = {}
static var _letters: StandardMaterial3D

var icon: String = ""
var word: String = ""


## Paints `p_icon` (a file of PATH), `p_word` under it, a cross over it when
## `crossed` (§8ц.7), the decrees `decrees` beside it; `size` its side, `aside` m
## to the side.
func paint(p_icon: String, p_word: String, decrees: Array[StringName], size: float = SIZE, crossed: bool = false, aside: float = 0.0) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	name = NAME
	icon = p_icon
	word = p_word
	var middle := Vector3(aside, LIFT, FROM_WALL + size * 0.5)
	_quad("Icon", p_icon, size, middle)
	if crossed:
		_quad("Cross", "cross", size * 0.9, middle + Vector3(0.0, 0.002, 0.0))
	if not p_word.is_empty():
		var letters := T2Materials.stencil(p_word, WORD_HEIGHT)
		letters.name = "Word"
		for letter in letters.get_children():
			(letter as MeshInstance3D).material_override = _letter_paint()
		letters.position = Vector3(aside, LIFT, FROM_WALL + size + WORD_GAP + WORD_HEIGHT * 0.5)
		letters.rotation.x = -PI * 0.5
		add_child(letters)
	for index in decrees.size():
		var texture := Decree.icon(decrees[index])
		if texture == null:
			continue
		var at := Vector3(aside + size * 0.5 + DECREE_GAP + DECREE_SIZE * 0.5, LIFT, FROM_WALL + DECREE_SIZE * 0.5 + float(index) * (DECREE_SIZE + DECREE_GAP))
		_quad("Decree_%s" % decrees[index], "", DECREE_SIZE, at, texture, Decree.AMBER)
	visible = true


func _quad(quad_name: String, file: String, size: float, at: Vector3, texture: Texture2D = null, colour: Color = PAINT) -> void:
	var key := file if texture == null else texture.resource_path
	if not _paints.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_texture = texture if texture != null else load(PATH % file) as Texture2D
		material.albedo_color = colour
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		material.alpha_scissor_threshold = 0.5
		material.roughness = 0.95
		_paints[key] = material
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	var node := MeshInstance3D.new()
	node.name = quad_name
	node.mesh = quad
	node.material_override = _paints[key]
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = at
	node.rotation.x = -PI * 0.5
	add_child(node)


static func _letter_paint() -> StandardMaterial3D:
	if _letters == null:
		_letters = StandardMaterial3D.new()
		_letters.albedo_color = PAINT
		_letters.roughness = 0.95
	return _letters
