## Task 71, S7 (design.md §8ях.5): a letter of the typist's burst. It flies and
## hurts as a rivet does (Rivet: straight, through enemies on their feet, stopped
## by a wall, the hero or the enemy he holds; gone with the room); it hurts
## `typist/letter_damage` (the typist's tune of the shooter's rivet_damage). Its
## look: a light paper-white typed capital over a short white streak, facing the
## camera (a billboard: read from above as a letter), its outline the ribbon's
## dark red - danger, never the hero's teal, never a blue. The letters of a burst
## go along the typewriter's top row (GLYPHS), no words.
class_name TypistLetter
extends Rivet

const LETTER_GROUP := &"typist_letters"
## The keyboard's top row (ЙЦУКЕН): a burst types its letters in turn.
const GLYPHS := "ЙЦУКЕНГШЩЗХ"
## Paper white, a touch warm (no blue); the outline the ribbon's red, dark.
const PAPER := Color(1.0, 0.97, 0.9)
const RIBBON := Color(0.5, 0.04, 0.03)
## A capital about 0.45 m high in the world (~25 px at the game's camera).
const FONT_SIZE := 64
const OUTLINE := 14
const PIXEL := 0.01
## A typewriter's face where the machine has one; the default font otherwise.
const FACES: Array[String] = ["Courier New", "Courier", "Liberation Mono", "monospace"]

## Which letter of the burst (0 the first).
var glyph_index: int = 0

static var _face: SystemFont


func _ready() -> void:
	super._ready()
	name = "Letter"
	add_to_group(LETTER_GROUP)
	var head := get_node_or_null(^"Head") as Node3D
	if head != null:
		head.visible = false
	add_child(make_label(glyph_of(glyph_index)))


## The letter `index` of a burst types.
static func glyph_of(index: int) -> String:
	return GLYPHS[posmod(index, GLYPHS.length())]


## The letter's label: paper white, its outline the ribbon's red, facing the
## camera, drawn over the floor's props as a crit number is (one material for both).
static func make_label(text: String) -> Label3D:
	var label := Label3D.new()
	label.name = "Glyph"
	label.text = text
	label.font = face()
	label.font_size = FONT_SIZE
	label.outline_size = OUTLINE
	label.modulate = PAPER
	label.outline_modulate = RIBBON
	label.pixel_size = PIXEL
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return label


## The typewriter's face, made once a process.
static func face() -> SystemFont:
	if _face == null:
		_face = SystemFont.new()
		_face.font_names = PackedStringArray(FACES)
		_face.font_weight = 700
	return _face


## Engineering §7: under `holder` (a typist's warm-up, under the floor) a label of
## every letter, all but transparent - its material and glyphs made at the room's
## build, not on the first burst. It goes with the warm-up.
static func warm(holder: Node3D) -> void:
	if not is_instance_valid(holder) or not holder.is_inside_tree():
		return
	var label := make_label(GLYPHS)
	label.name = "LetterWarmup"
	label.modulate = Color(PAPER, 0.02)
	label.outline_modulate = Color(RIBBON, 0.02)
	holder.add_child(label)
