## Rules §8яд (the author's task 25, sections 2-3) with §8яд.1 and the critic's
## §8яд.5б: what the strong strike fires next, over the hero's head - the next
## chamber's letters (the drum widget's), no frame, in its family's colour:
## teal - «Импульс», «Стриж», «Помеха», «Сцепка»; amber - «Синтез», «Керогаз»,
## «Разрядник», «Панцирь», «Таран-привод» and every other active one; violet -
## the cursed chamber. Dim while the drum recharges, bright once charged. A
## passive or an empty chamber next (a misfire ahead): grey letters with a
## crossed hammer - a stroke across them. A press refused in the strike's
## pause blinks it grey (Events.strike_refused). Shown in a fight of the
## drum's loop only.
##
## It also says what came out of a shot beside the hero (HeroCaption, one
## line): the chamber's short name 0.6 s as it fires; «ОСЕЧКА» 0.6 s on a
## misfire (and the drum arm jerks idle - DrumArm); a press of the ampoule that
## pricked nothing - «Психоз на дне» (not spent) or «Ампул нет» (§8яд, section 4).
class_name ChamberMark
extends Node3D

const NODE_NAME := "ChamberMark"
## Over his head, clear of the enemies' bars (theirs over their heads).
const HEIGHT := 2.55
const FONT := 44
const OUTLINE := 12
const DIM := 0.35
const BLINK_SEC := 0.3
const NAME_SEC := 0.6
const MISFIRE_TEXT := &"SHOT_MISFIRE_HERO"
const AT_FLOOR_TEXT := &"PSY_AT_FLOOR"
## §8яд (section 6): a rest's drain, said this long.
const REST_TEXT := &"PSY_REST_FLOOR"
const REST_SEC := 1.6
const NO_AMPOULES_TEXT := &"PSY_NO_AMPOULES"
## The cursed chamber has no module's letters: its sign (violet).
const CURSED_TEXT := "!!!"
## The families' colours (§8яд.1: the shots' palette of task 23).
const TEAL := Palette.HERO
const AMBER := Palette.ORANGE
const VIOLET := Palette.GLITCH
const GREY := Palette.GREY
## The teal family; every other active one is amber's.
const TEAL_FAMILY: Array[StringName] = [&"wave", &"lunge", &"stun", &"coupling"]
## The letters of a chamber, as many as the widget's framed ones.
const LETTERS := 3

var _controller: DrumController
var _label: Label3D
var _stroke: MeshInstance3D
var _stroke_material: StandardMaterial3D
var _blink_left: float = 0.0
## What it shows now (tests): {text, color, bright, crossed, visible}.
var shown: Dictionary = {}


## The mark of `controller`'s drum over `hero`; made once a hero.
static func attach(controller: DrumController, hero: Node3D) -> ChamberMark:
	if hero == null:
		return null
	var mark := hero.get_node_or_null(NODE_NAME) as ChamberMark
	if mark == null:
		mark = ChamberMark.new()
		mark.name = NODE_NAME
		hero.add_child(mark)
	if mark._controller != controller:
		if is_instance_valid(mark._controller) and mark._controller.ampoule_refused.is_connected(mark._on_ampoule_refused):
			mark._controller.ampoule_refused.disconnect(mark._on_ampoule_refused)
		mark._controller = controller
		if controller != null:
			controller.ampoule_refused.connect(mark._on_ampoule_refused)
	return mark


## The family's colour of module `id` (§8яд.1).
static func family_color(id: StringName) -> Color:
	return TEAL if TEAL_FAMILY.has(id) else AMBER


## What the next shot is: {color, crossed (a misfire ahead), letters, cursed};
## empty out of a fight of the loop. §8яд.7 (the critic's check of tier 2): in a
## fixer's field (controller.is_jammed()) the shot is a misfire whatever is under
## the hammer (§8т.8) - so said ahead: grey, crossed, never the cursed one's
## violet (no glitch there either); the fist dark (DrumLoop.glow_of), the
## cursor as the fist (FightCursor).
static func next_of(controller: DrumController) -> Dictionary:
	if not is_instance_valid(controller) or not controller.is_loop() or not controller.combat_active:
		return {}
	var drum := controller.drum
	var chamber := drum.shot_chamber(true)
	if controller.is_jammed():
		var letters := CURSED_TEXT if chamber == drum.black_chamber() else _letters(drum.module_at(chamber))
		return {"color": GREY, "crossed": true, "letters": letters, "cursed": false, "jammed": true}
	if chamber == drum.black_chamber():
		return {"color": VIOLET, "crossed": false, "letters": "", "cursed": true}
	var id := drum.module_at(chamber)
	if drum.is_passive_chamber(chamber) or drum.is_empty_chamber(chamber) or id == ModuleDb.NONE:
		return {"color": GREY, "crossed": true, "letters": _letters(id), "cursed": false}
	return {"color": family_color(id), "crossed": false, "letters": _letters(id), "cursed": false}


static func _letters(id: StringName) -> String:
	var def := ModuleDb.get_def(id)
	if def == null:
		return "—"
	var short := def.short if not def.short.is_empty() else def.title
	return short.left(LETTERS).to_upper()


func _ready() -> void:
	top_level = true
	_label = Label3D.new()
	_label.name = "Letters"
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.pixel_size = 0.008
	_label.font_size = FONT
	_label.outline_size = OUTLINE
	_label.outline_modulate = Color(0.0, 0.0, 0.0, 0.9)
	_label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_label)
	_stroke = MeshInstance3D.new()
	_stroke.name = "Crossed"
	var bar := QuadMesh.new()
	bar.size = Vector2(0.5, 0.05)
	_stroke.mesh = bar
	_stroke_material = StandardMaterial3D.new()
	_stroke_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_stroke_material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_stroke_material.no_depth_test = true
	_stroke_material.albedo_color = GREY
	_stroke.material_override = _stroke_material
	_stroke.rotation = Vector3(0.0, 0.0, deg_to_rad(-20.0))
	_stroke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_stroke)
	Events.drum_fired.connect(_on_drum_fired)
	Events.strike_refused.connect(_on_refused)
	Events.psychosis_drained.connect(_on_drained)
	_show()


func _exit_tree() -> void:
	if Events.drum_fired.is_connected(_on_drum_fired):
		Events.drum_fired.disconnect(_on_drum_fired)
	if Events.strike_refused.is_connected(_on_refused):
		Events.strike_refused.disconnect(_on_refused)
	if Events.psychosis_drained.is_connected(_on_drained):
		Events.psychosis_drained.disconnect(_on_drained)


func _process(delta: float) -> void:
	_blink_left = maxf(_blink_left - delta, 0.0)
	var hero := get_parent() as Node3D
	if hero != null:
		global_position = hero.global_position + Vector3(0.0, HEIGHT, 0.0)
	_show()


func _show() -> void:
	var next := next_of(_controller)
	visible = not next.is_empty()
	if next.is_empty():
		shown = {"visible": false}
		return
	var bright := _controller.can_act()
	var color: Color = next["color"]
	if _blink_left > 0.0:
		color = GREY
	var alpha := 1.0 if bright and _blink_left <= 0.0 else DIM
	_label.text = CURSED_TEXT if next["cursed"] else String(next["letters"])
	_label.modulate = Color(color, alpha)
	_stroke.visible = next["crossed"]
	_stroke_material.albedo_color = Color(GREY, 0.9)
	shown = {"visible": true, "text": _label.text, "color": color, "bright": bright, "crossed": next["crossed"]}


## A press of the ampoule that pricked nothing: why, beside him (§8яд, section 4).
func _on_ampoule_refused(reason: StringName) -> void:
	var hero := get_parent() as Node3D
	if hero != null:
		HeroCaption.say(hero, Strings.of(NO_AMPOULES_TEXT if reason == DrumController.AMPOULE_NONE else AT_FLOOR_TEXT))


## A rest's drain (§8яд, section 6): «Отдых: психоз до дна» beside him.
func _on_drained(_from: float, _to: float) -> void:
	var hero := get_parent() as Node3D
	if hero != null:
		HeroCaption.say(hero, Strings.of(REST_TEXT), REST_SEC)


## A press refused in the strike's pause: the mark blinks grey (§8яд).
func _on_refused(_reason: StringName) -> void:
	_blink_left = BLINK_SEC


## A shot's outcome beside him: the chamber's name as it fires, «ОСЕЧКА» on a misfire.
func _on_drum_fired(result: Dictionary) -> void:
	var hero := get_parent() as Node3D
	if hero == null or not is_instance_valid(_controller) or not _controller.is_loop():
		return
	match StringName(result.get("outcome", &"")):
		Drum.OUT_MODULE:
			var def := ModuleDb.get_def(StringName(result.get("module", ModuleDb.NONE)))
			if def != null:
				HeroCaption.say(hero, def.short if not def.short.is_empty() else def.title, NAME_SEC)
		Drum.OUT_MISFIRE:
			HeroCaption.say(hero, Strings.of(MISFIRE_TEXT), NAME_SEC)
