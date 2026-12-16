## Rules §8яд (the author's task 25, sections 2-3) with §8яд.1 and the critic's
## §8яд.5б: what the strong strike fires next, over the hero's head - the next
## chamber's letters (the drum widget's), no frame, in its family's colour:
## teal - «Импульс», «Стриж», «Помеха», «Сцепка»; amber - «Синтез», «Керогаз»,
## «Разрядник», «Панцирь», «Таран-привод» and every other active one (§8яу.1: no
## cursed chamber; an overclocked one says so - `overclocked`). Dim while the drum
## recharges, bright once charged. §8яу.6 with the lead's R-90: a «перепрошитый»
## chamber next (an active one: a passive one is never overclocked, §8яу.4а) wears
## the overclock's toothed edge round its mark - static in a white contour, a dark
## rim outside (task 57; was violet) - (`edge`; none in a fixer's
## field: no psychosis there). A passive or an empty chamber next (a misfire
## ahead): grey letters with a
## crossed hammer - a stroke across them. A press refused in the strike's
## pause blinks it grey (Events.strike_refused). Shown in a fight of the
## drum's loop only.
##
## Task 30 (the author's tasks/30_perks.md; the lead's slice A, question 44):
## the chamber's icon (ChamberIcon, the drum's own) instead of its letters - the
## letters only for a module with none; its colour by the chamber's type at
## `chamber/mark_colors` 0 (the default: an active one teal, a misfire ahead
## grey and crossed), by §8яд.1's families at 1 (teal or
## amber). The shots' effects keep their families either way (ChamberFx).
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
## §8ям.10: the roulette's next chamber, not known before the shot.
const DRAWN_TEXT := "?"
## Rules §8ян.5, task 33.9 (the author on build task-31d: «а это была рулетка — я не
## увидел»): over him all the fight the roulette's own sign (the drum, the
## decree's - Decree.icon) in the Housekeeper's amber, bright, a large «?» on
## it - not the grey letters, never dimmed by the recharge; the drawn chamber
## as it fires (NAME_SEC) as before.
const DRAWN_ICON_HEIGHT := 0.62
const DRAWN_FONT := 64
const DRAWN_MARK := Color(1.0, 1.0, 1.0)
## Task 30 (question 44): the mark's and the cursor's colours - 0 by the
## chamber's type (the author's task 30), 1 by §8яд.1's families.
const TUNING: Dictionary[StringName, float] = {&"chamber/mark_colors": 0.0}
## The icon's height over him (m) - about the letters' height.
const ICON_HEIGHT := 0.46
## The families' colours (§8яд.1: the shots' palette of task 23).
const TEAL := Palette.HERO
const AMBER := Palette.ORANGE
## Task 57: the overclock's edge in the world's static (StaticLook.picture_material).
const STATIC := preload("res://art/static_look.gd")
const GREY := Palette.GREY
## The teal family; every other active one is amber's.
const TEAL_FAMILY: Array[StringName] = [&"wave", &"lunge", &"stun"]
## The letters of a chamber, as many as the widget's framed ones.
const LETTERS := 3
## §8яу.6: the overclock's edge round the icon (its picture, its colour).
const OVERCLOCK := preload("res://ui/overclock_look.gd")

var _controller: DrumController
var _label: Label3D
var _icon: Sprite3D
var _edge: Sprite3D
var _clock: float = 0.0
var _stroke: MeshInstance3D
var _stroke_material: StandardMaterial3D
var _blink_left: float = 0.0
## §8ям.10: the chamber a roulette's shot drew, shown this long (next_of's dictionary).
var _fired: Dictionary = {}
var _fired_left: float = 0.0
## What it shows now (tests): {text (the chamber's letters, drawn only with no
## icon), icon (ChamberIcon's id; &"" none), color, bright, crossed, edge (the
## overclock's), visible}.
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


## Task 30 (question 44): the mark's colours by §8яд.1's families (1), not by
## the chamber's type (0, the default).
static func by_family() -> bool:
	return Tuning.f(&"chamber/mark_colors", TUNING[&"chamber/mark_colors"]) >= 0.5


## The colour of an active chamber holding module `id` over him and on the
## cursor: the hero's teal by type, its family's by §8яд.1.
static func active_color(id: StringName) -> Color:
	return family_color(id) if by_family() else TEAL


## What the next shot is: {color, crossed (a misfire ahead), letters,
## overclocked (§8яу.6: an active overclocked chamber - the fist in static), edge
## (§8яу.6, R-90: the chamber «перепрошитый» and its shot or misfire costs
## psychosis - the mark's edge of static), icon (task 30), module};
## empty out of a fight of the loop. §8яд.7 (the critic's check of tier 2): in a
## fixer's field (controller.is_jammed()) the shot is a misfire whatever is under
## the hammer (§8т.8) - so said ahead: grey, crossed, never overclocked (no
## psychosis there either); the fist dark (DrumLoop.glow_of), the
## cursor as the fist (FightCursor).
## §8ям.10 («Русская рулетка»): the chamber drawn at the shot - not known
## before: a grey «?» (DRAWN_TEXT); the drawn one shown NAME_SEC as it fires.
static func next_of(controller: DrumController) -> Dictionary:
	if not is_instance_valid(controller) or not controller.is_loop() or not controller.combat_active:
		return {}
	if controller.is_drawn():
		return {"color": GREY, "crossed": false, "letters": DRAWN_TEXT, "overclocked": false, "edge": false, "icon": &"", "module": ModuleDb.NONE, "drawn": true}
	# Task 70.3: under the wheel's empty stands the hammer's own chamber (skip_empty() false).
	return of_chamber(controller, controller.drum.shot_chamber(controller.skip_empty() or not controller.wheel_holds()))


## What a shot of `chamber` is (next_of's dictionary).
static func of_chamber(controller: DrumController, chamber: int) -> Dictionary:
	var drum := controller.drum
	var id := drum.module_at(chamber)
	var empty := drum.is_empty_chamber(chamber) or id == ModuleDb.NONE
	var kind := ChamberIcon.PASSIVE if drum.is_passive_chamber(chamber) else (ChamberIcon.EMPTY if empty else ChamberIcon.ACTIVE)
	var icon := ChamberIcon.icon_of(kind, id)
	if controller.is_jammed():
		return {"color": GREY, "crossed": true, "letters": _letters(id), "overclocked": false, "edge": false, "jammed": true, "icon": icon, "module": id}
	var hot := drum.is_overclocked_chamber(chamber)
	if drum.is_passive_chamber(chamber) or empty:
		return {"color": GREY, "crossed": true, "letters": _letters(id), "overclocked": false, "edge": hot, "icon": icon, "module": id}
	return {"color": active_color(id), "crossed": false, "letters": _letters(id), "overclocked": hot, "edge": hot, "icon": icon, "module": id}


static func _letters(id: StringName) -> String:
	var def := ModuleDb.get_def(id)
	if def == null:
		return "—"
	var short := def.short if not def.short.is_empty() else def.title
	return short.left(LETTERS).to_upper()


func _ready() -> void:
	top_level = true
	for key: StringName in TUNING:
		Tuning.f(key, TUNING[key])
	_icon = Sprite3D.new()
	_icon.name = "Icon"
	_icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_icon.no_depth_test = true
	_icon.shaded = false
	_icon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_icon.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	# 33.9: over the fight's smoke and sparks (the transparent ones drawn after it otherwise).
	_icon.render_priority = 2
	add_child(_icon)
	# §8яу.6: under the icon, over the smoke as it is.
	_edge = Sprite3D.new()
	_edge.name = "Overclock"
	_edge.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_edge.no_depth_test = true
	_edge.shaded = false
	_edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_edge.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_edge.texture = load(OVERCLOCK.EDGE_PICTURE) as Texture2D
	# Task 57: its shape in static, a white contour, a dark rim (the world's static).
	_edge.material_override = STATIC.picture_material(_edge.texture)
	_edge.render_priority = 1
	_edge.visible = false
	add_child(_edge)
	_label = Label3D.new()
	_label.name = "Letters"
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.pixel_size = 0.008
	_label.font_size = FONT
	_label.outline_size = OUTLINE
	_label.outline_modulate = Color(0.0, 0.0, 0.0, 0.9)
	_label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Over the icon (33.9: the roulette's «?» on its drum).
	_label.render_priority = 3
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
	# Task 57: the run's statics made now, not in its first fight (engineering.md §7).
	var pictures: Array[Texture2D] = [_edge.texture]
	STATIC.warm(self, global_position + Vector3(0.0, -6.0, 0.0), pictures)
	_show()


func _exit_tree() -> void:
	if Events.drum_fired.is_connected(_on_drum_fired):
		Events.drum_fired.disconnect(_on_drum_fired)
	if Events.strike_refused.is_connected(_on_refused):
		Events.strike_refused.disconnect(_on_refused)
	if Events.psychosis_drained.is_connected(_on_drained):
		Events.psychosis_drained.disconnect(_on_drained)


func _process(delta: float) -> void:
	_clock += delta
	_blink_left = maxf(_blink_left - delta, 0.0)
	_fired_left = maxf(_fired_left - delta, 0.0)
	var hero := get_parent() as Node3D
	if hero != null:
		global_position = hero.global_position + Vector3(0.0, HEIGHT, 0.0)
	_show()


func _show() -> void:
	var next := next_of(_controller)
	if _fired_left > 0.0 and not next.is_empty():
		next = _fired
	visible = not next.is_empty()
	if next.is_empty():
		shown = {"visible": false}
		return
	if bool(next.get("drawn", false)):
		_show_drawn()
		return
	_label.font_size = FONT
	var bright := _controller.can_act()
	var color: Color = next["color"]
	if _blink_left > 0.0:
		color = GREY
	var alpha := 1.0 if bright and _blink_left <= 0.0 else DIM
	var letters := String(next["letters"])
	# Task 30: its icon, the letters only with none.
	var texture := ChamberIcon.texture_of(StringName(next.get("icon", &"")), true)
	_icon.texture = texture
	_icon.visible = texture != null
	if texture != null:
		_icon.pixel_size = ICON_HEIGHT / float(texture.get_height())
		_icon.modulate = Color(color, alpha)
	_label.text = "" if texture != null else letters
	_label.modulate = Color(color, alpha)
	_stroke.visible = next["crossed"]
	_stroke_material.albedo_color = Color(GREY, 0.9)
	var edge := bool(next.get("edge", false))
	_show_edge(edge, alpha)
	shown = {"visible": true, "text": letters, "icon": StringName(next.get("icon", &"")) if texture != null else &"", "color": color, "bright": bright, "crossed": next["crossed"], "edge": edge}


## §8яу.6: the overclock's toothed ring of static round the mark - the icon's size
## inside its rim - as bright as the mark.
func _show_edge(on: bool, alpha: float) -> void:
	_edge.visible = on and _edge.texture != null
	if not _edge.visible:
		return
	_edge.pixel_size = ICON_HEIGHT / OVERCLOCK.EDGE_PICTURE_INNER / float(_edge.texture.get_height())
	_edge.modulate = Color(1.0, 1.0, 1.0, alpha)


## 33.9: the roulette's sign with a large «?» over him, bright all the fight
## (a refused press blinks it as any).
func _show_drawn() -> void:
	var texture := Decree.icon(Decree.ROULETTE)
	var alpha := 1.0 if _blink_left <= 0.0 else DIM
	_icon.texture = texture
	_icon.visible = texture != null
	if texture != null:
		_icon.pixel_size = DRAWN_ICON_HEIGHT / float(texture.get_height())
		_icon.modulate = Color(Decree.AMBER, alpha)
	_label.text = DRAWN_TEXT
	_label.font_size = DRAWN_FONT
	_label.modulate = Color(DRAWN_MARK, alpha)
	_stroke.visible = false
	_show_edge(false, alpha)
	shown = {"visible": true, "text": DRAWN_TEXT, "icon": &"", "sign": Decree.ROULETTE if texture != null else &"", "color": Decree.AMBER, "bright": alpha >= 1.0, "crossed": false, "edge": false}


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
	# §8ям.10: the roulette's drawn chamber over his head as it fires.
	if _controller.is_drawn() and result.has("chamber"):
		_fired = of_chamber(_controller, int(result["chamber"]))
		_fired_left = NAME_SEC
	match StringName(result.get("outcome", &"")):
		Drum.OUT_MODULE:
			var def := ModuleDb.get_def(StringName(result.get("module", ModuleDb.NONE)))
			if def != null:
				HeroCaption.say(hero, def.short if not def.short.is_empty() else def.title, NAME_SEC)
		Drum.OUT_MISFIRE:
			HeroCaption.say(hero, Strings.of(MISFIRE_TEXT), NAME_SEC)
