## §8б.19: a door's sign painted through a stencil on the floor before its doorway - the way's pictogram, its
## word, the way's decrees beside it (§8ям.2). Worn ochre paint (Palette.UI_HEAD), lit and glowing while the
## door is open; a shut door's sign (§8ц.7) stays worn and unlit. Never white, gold or a signal colour.
extends Node3D

const NAME := "DoorStencil"
## §8ям.2: the decrees' names and signs (the room's, below the run).
const DECREE_LOOK := preload("res://rooms/decree_look.gd")
const WORDS := preload("res://rooms/door_words.gd")
const GLOW_NAME := "DoorGlow"
## The paint lit of itself (unshaded: no light whitens it) this much over the ochre -
## a little past 1, glowing; the doorway's edge (its width, m, and its glow), the light at the
## door (its energy, reach, height and its way out into the room).
const LIT := 1.3
const EDGE := 0.07
const EDGE_ENERGY := 2.4
const LIGHT_ENERGY := 0.9
const LIGHT_RANGE := 4.0
const LIGHT_AT := Vector3(0.0, 1.4, 1.1)
## The doorway it lights (Door.WIDTH, Door.HEIGHT: no Door here - Door loads this script) unless its door is drawn
## in another size (`doorway`: DoorLook).
const DOORWAY := Vector2(2.4, 2.6)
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
static var _lit_letters: StandardMaterial3D
static var _edge: StandardMaterial3D

var icon: String = ""
var word: String = ""
var doorway := DOORWAY
## What is painted now (paint()'s arguments); empty before the first.
var _painted: Array = []


## Paints `p_icon` (a file of PATH), `p_word` under it, a cross over it when
## `crossed` (§8ц.7), the decrees `decrees` beside it; `size` its side, `aside` m
## to the side. The same sign again only shows it: a door says its sign anew at each of its words (its line, its
## decrees, its scouting), and letters, glow and light built four times over held the frame a room is won in.
func paint(p_icon: String, p_word: String, decrees: Array[StringName], size: float = SIZE, crossed: bool = false, aside: float = 0.0) -> void:
	visible = true
	var wanted: Array = [p_icon, p_word, decrees.duplicate(), size, crossed, aside, doorway]
	if _painted == wanted:
		_settle()
		return
	_painted = wanted
	for child in get_children():
		remove_child(child)
		child.queue_free()
	name = NAME
	icon = p_icon
	word = p_word
	var middle := Vector3(aside, LIFT, FROM_WALL + size * 0.5)
	# An open door's sign is lit; a shut one's (crossed) stays worn paint.
	var lit := not crossed
	_quad("Icon", p_icon, size, middle, null, PAINT, lit)
	if lit:
		_glow()
	if crossed:
		_quad("Cross", "cross", size * 0.9, middle + Vector3(0.0, 0.002, 0.0))
	if not p_word.is_empty():
		var letters := T2Materials.stencil(p_word, WORD_HEIGHT)
		letters.name = "Word"
		for letter in letters.get_children():
			(letter as MeshInstance3D).material_override = _letter_paint(lit)
		letters.position = Vector3(aside, LIFT, FROM_WALL + size + WORD_GAP + WORD_HEIGHT * 0.5)
		letters.rotation.x = -PI * 0.5
		add_child(letters)
	for index in decrees.size():
		var texture := DECREE_LOOK.icon(decrees[index])
		if texture == null:
			continue
		var at := Vector3(aside + size * 0.5 + DECREE_GAP + DECREE_SIZE * 0.5, LIFT, FROM_WALL + DECREE_SIZE * 0.5 + float(index) * (DECREE_SIZE + DECREE_GAP))
		_quad("Decree_%s" % decrees[index], "", DECREE_SIZE, at, texture, DECREE_LOOK.AMBER)
	_settle()


## The words of the room's doors, this one's too, off one another.
func _settle() -> void:
	var door := get_parent()
	var room := door.get_parent() as Node3D if door != null else null
	if room != null:
		WORDS.settle(room, WORD_GAP, WORD_HEIGHT)


func _quad(quad_name: String, file: String, size: float, at: Vector3, texture: Texture2D = null, colour: Color = PAINT, lit: bool = false) -> void:
	var key := (file if texture == null else texture.resource_path) + (":lit" if lit else "")
	if not _paints.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_texture = texture if texture != null else load(PATH % file) as Texture2D
		material.albedo_color = colour
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		material.alpha_scissor_threshold = 0.5
		material.roughness = 0.95
		if lit:
			material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			material.albedo_color = _lit()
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


static func _letter_paint(lit: bool = false) -> StandardMaterial3D:
	if lit:
		if _lit_letters == null:
			_lit_letters = StandardMaterial3D.new()
			_lit_letters.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_lit_letters.albedo_color = _lit()
		return _lit_letters
	if _letters == null:
		_letters = StandardMaterial3D.new()
		_letters.albedo_color = PAINT
		_letters.roughness = 0.95
	return _letters


## The lit paint: the interface's ochre LIT over itself (its alpha whole).
static func _lit() -> Color:
	var ochre := Palette.UI_HEAD * LIT
	ochre.a = 1.0
	return ochre


static func _edge_paint() -> StandardMaterial3D:
	if _edge == null:
		_edge = StandardMaterial3D.new()
		_edge.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_edge.albedo_color = Palette.UI_HEAD
		_edge.emission_enabled = true
		_edge.emission = Palette.UI_HEAD
		_edge.emission_energy_multiplier = EDGE_ENERGY
	return _edge


## The doorway's edge glowing (its jambs and head, just before its frame) and a warm
## light at it over the painted sign.
func _glow() -> void:
	var glow := Node3D.new()
	glow.name = GLOW_NAME
	var half := doorway.x * 0.5 + EDGE * 0.5
	for part: Array in [[Vector3(EDGE, doorway.y, EDGE), Vector3(-half, doorway.y * 0.5, 0.14)],
			[Vector3(EDGE, doorway.y, EDGE), Vector3(half, doorway.y * 0.5, 0.14)],
			[Vector3(doorway.x + EDGE * 2.0, EDGE, EDGE), Vector3(0.0, doorway.y + EDGE * 0.5, 0.14)]]:
		var bar := BoxMesh.new()
		bar.size = part[0]
		bar.material = _edge_paint()
		var node := MeshInstance3D.new()
		node.mesh = bar
		node.position = part[1]
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		glow.add_child(node)
	var light := OmniLight3D.new()
	light.name = "Light"
	light.light_color = Palette.UI_HEAD
	light.light_energy = LIGHT_ENERGY
	light.omni_range = LIGHT_RANGE
	light.shadow_enabled = false
	light.position = LIGHT_AT
	glow.add_child(light)
	add_child(glow)
