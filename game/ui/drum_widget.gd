## The drum on the HUD: seven chambers on a circle, the cooldown ring around
## them, the chances of the next shot in the middle ("осечка 43 % · сбой 14 %")
## and the "install spent" mark below. The chamber that just fired flashes in the
## colour of what it did; a thin arc by the black chamber fills while its glitch
## recharges. It reads the DrumController given to bind() and redraws on
## Events.drum_changed; the rings, the flash and the pulse move every frame.
## Everything is laid out from the control's own `size`.
## Rules: docs/features/drum-brawl/design.md, sections 10.1-10.3.
##
## Rules §8як.8 (task 27, hud_B4): `dial_look` - the HUD's dial's drum drawn as
## the approved mock-up's (the lead's make_html.py, chamber() and drum(): its
## pixels the dial's, its ring 78, the chambers 15 on a ring of 56): an active
## chamber a teal disc #2E7875 rimmed #52C7C2, its letters white bold 0.72 of
## its radius; a passive one a hexagon #173638 rimmed #3E8C88, its letters
## #8FD3CF; an empty one a dark disc #252B33 rimmed #6B7380; the cursed one a
## rounded square #381461 rimmed #C79EFF, its lock when sealed; the one under the
## hammer a halo 5 out; in the middle «дальше» 8.5 grey and the name 12 bold
## #BFEDEA, no quotes (the chances, out of the rewards' drum, 8 under it). The
## other drums (the install's, the shelter's screens) as they were.
##
## The drum of the rewards (task 8, rules §8б.20; DrumController.rewards()):
## the frames are drawn by the code (CardFrame.draw_frame) - an active chamber
## a teal circle with rivets, a passive one a muted teal nut, an empty one grey,
## the cursed one a violet circle with a crack, a lock on it while sealed; on a
## chamber the first letters of its short name; in the middle, instead of the
## chances, what the next shot is: «дальше: «Имя»», «дальше: осечка» or
## «дальше: сбой».
##
## Task 30 (the author's tasks/30_perks.md; the lead's slice A): on the dial's
## and the rewards' drums each chamber wears its icon (ChamberIcon) instead of
## its letters - an active one's in pale teal on its teal disc, a passive one's
## dim white on its nut, the cursed one's violet broken gear flickering and
## rocking, an empty one's dashed circle, the sealed one's padlock; the one
## under the hammer glows brighter. A module with no icon (the old drum's, a
## trophy) keeps its letters; chamber_text() says the letters still.
class_name DrumWidget
extends Control

## Art bible, section 2: the chambers are the hero's, so a loaded one is his
## teal; its category is told by the colour of its letters and of a thin rim
## (ModuleDb.CATEGORY_COLORS, neutral colours). An empty one is grey. The black
## chamber is violet and square, the others round: it differs in shape too, for
## players who do not tell colours apart; a glitch in it pulses towards hot violet.
const CATEGORY_COLORS := ModuleDb.CATEGORY_COLORS
## One or two letters on a chamber by module id.
const ICONS: Dictionary[StringName, String] = {
	&"wave": "УВ",
	&"ram": "Т",
	&"uppercut": "А",
	&"chain": "ЦР",
	&"arson": "П",
	&"stim": "С",
	&"casing": "К",
	&"heartburst": "ВС",
	&"rage": "Я",
	&"rewind": "ПМ",
	&"lunge": "БК",
	&"stun": "ОГ",
}
const COLOR_EMPTY := Color(0.42, 0.45, 0.5)
## Palette.HERO, dimmed so the letters read on it.
const COLOR_LOADED := Color(0.18, 0.47, 0.46)
const COLOR_BLACK := Palette.GLITCH_DEEP
const COLOR_BLACK_RIM := Palette.GLITCH_PALE
const COLOR_GLITCH := Palette.GLITCH_HOT
const COLOR_RIM := Color(0.0, 0.0, 0.0, 0.7)
const COLOR_HAMMER := Color(1.0, 1.0, 1.0)
const COLOR_RING_BACK := Color(0.55, 0.62, 0.72, 0.3)
## Rules §8як.8 (task 27, hud_B4): the recharge ring pale, a little apart from the
## health's teal in the same dial (HudDial.COLOR_RING).
const COLOR_RING := HudDial.COLOR_RING
const COLOR_RING_FLASH := Color(1.0, 1.0, 1.0)
const COLOR_RECHARGE := Color(Palette.GLITCH, 0.85)

## The chances of the next shot (section 10.3): over the whole drum, or the
## truth about the chamber under a visible hammer.
const MISFIRE_TEXT := &"DRUM_MISFIRE_TEXT"
const GLITCH_SHARE_TEXT := &"DRUM_GLITCH_SHARE_TEXT"
const FORECAST_SEPARATOR := " · "
const GLITCH_TEXT := &"DRUM_GLITCH_TEXT"
const INSTALL_USED_TEXT := &"DRUM_INSTALL_USED_TEXT"
const PLAN_TEXT := &"DRUM_TROPHY_PLAN"
## Rules §8б.20: the middle of the rewards' drum.
const NEXT_TEXT := &"DRUM_NEXT_TEXT"
const NEXT_MISFIRE_TEXT := &"DRUM_NEXT_MISFIRE_TEXT"
const NEXT_GLITCH_TEXT := &"DRUM_NEXT_GLITCH_TEXT"
## Letters of a short name on a chamber of the rewards' drum.
const SHORT_LETTERS := 3
## The size of those letters, a share of the chamber's width.
const LETTERS_SHARE := 0.4
## The lock of the sealed chamber.
const COLOR_LOCK := Palette.GLITCH_PALE
## Rules §8т.8 (task 21): the drum jammed in a fixer's field - its circle grey
## (not violet: no glitch, no psychosis), «ПОМЕХИ» in its middle.
const COLOR_JAMMED := Color(0.42, 0.43, 0.46)
const COLOR_JAMMED_RIM := Color(0.6, 0.61, 0.64)
const JAMMED_TEXT := &"DRUM_JAMMED_TEXT"
## The smallest size the middle line of the rewards' drum shrinks to, to fit.
const NEXT_FONT_MIN := 8
## The room the middle keeps to the edge of any chamber (the lead).
const MIDDLE_GAP := 3.0
const FORECAST_FONT := 14

## Opacity of the whole widget while there are no live enemies.
const DIM_ALPHA := 0.35
const FLASH_SEC := 0.25
## How long the chamber that fired glows in the colour of its outcome.
const SHOT_FLASH_SEC := 0.5
## Shares of the chamber's diameter: the glow around it, the recharge arc.
const SHOT_GLOW_SHARE := 0.85
const RECHARGE_ARC_SHARE := 0.68
const RECHARGE_ARC_WIDTH := 3.0
const PULSE_HZ := 2.0
## Shares of the circle radius.
const ORBIT_SHARE := 0.62
const CHAMBER_SHARE := 0.4
## The rewards' drum (§8б.20): the chambers a little smaller and further out,
## so «дальше: «Разрядник»» stands inside their ring (the lead).
const ORBIT_SHARE_FRAMED := 0.68
const CHAMBER_SHARE_FRAMED := 0.34
const RING_SHARE := 0.95
const RING_WIDTH_SHARE := 0.06
## Height kept under the circle for the install mark, as a share of the height.
## The mark wraps to two lines in the narrower widget (after 0d5d4fd).
const MARK_SHARE := 0.22
## Task 30: an icon's size, a share of its chamber's diameter (the empty one's
## dashed circle, the sealed one's lock a little larger: the chamber is theirs).
const ICON_SHARE := 0.66
const ICON_SHARE_SPECIAL := 0.78
## Its glow under the hammer and elsewhere.
const ICON_GLOW_HAMMER := 1.0
const ICON_GLOW := 0.45
## Rules §8як.8: the dial's drum (the mock-up's chambers 15 on a ring of 56 in a
## widget of radius 82, its ring 78) and its colours.
const DIAL_ORBIT := 56.0 / 82.1
const DIAL_CHAMBER := 30.0 / 82.1
const DIAL_TEAL := Color("#52c7c2")
const DIAL_ACTIVE := Color("#2e7875")
const DIAL_PASSIVE := Color("#173638")
const DIAL_PASSIVE_RIM := Color("#3e8c88")
const DIAL_PASSIVE_TEXT := Color("#8fd3cf")
const DIAL_EMPTY := Color("#252b33")
const DIAL_EMPTY_RIM := Color("#6b7380")
const DIAL_CURSED := Color("#381461")
const DIAL_CURSED_RIM := Color("#c79eff")
const DIAL_TEXT := Color("#ebedf2")
const DIAL_WORD := Color("#99a1ad")
const DIAL_NAME := Color("#bfedea")

var _controller: DrumController
## Rules §8як.8: drawn as the HUD's dial's mock-up (GameHud sets it).
var dial_look: bool = false
var _chambers: Array[Panel] = []
var _boxes: Array[StyleBoxFlat] = []
var _letters: Array[Label] = []
var _misfire: Label
var _mark: Label
## Rules §8щ.3 («Встречный план»): the plan under the circle, the trophies' white.
var _plan: Label
var _trophies: Trophies
var _install_used: bool = false
var _flash_left: float = 0.0
var _pulse: float = 0.0
var _center: Vector2 = Vector2.ZERO
var _radius: float = 0.0
var _dot: float = 0.0
var _chamber_centers: Array[Vector2] = []
## The chamber that fired last (-1: none), how long it still glows, in which colour.
var _shot_chamber: int = -1
var _shot_left: float = 0.0
var _shot_color: Color = Color.WHITE
## A preset drum turns: the chamber under the hammer comes to the top (rules §3а),
## one chamber in DrumTurn.TURN_SEC, two turns and on at a spin.
var _turner := DrumTurn.new()
## The chamber that fired last (a drum fired at random turns it to the top).
var _last_fired: int = -1
## How many chambers the circle was laid out for.
var _laid_count: int = Drum.CHAMBERS
## The geometry was laid for the rewards' drum.
var _laid_framed: bool = false
## §8т.8: jammed as last drawn.
var _was_jammed: bool = false
## The side of the middle's square as _layout() lays it.
var _misfire_side: float = 0.0
## Task 30: the icons' own time (the cursed one's flicker and rock).
var _icon_clock: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# A third smaller than it was (240 x 272): the circle covered the corner of the
	# field (the critic, after 0d5d4fd: a pipe's telegraph under it in the kitchen).
	custom_minimum_size = Vector2(160.0, 182.0)
	# Nothing to show until a controller is bound.
	visible = false


func _ready() -> void:
	for chamber in Drum.CHAMBERS:
		var box := StyleBoxFlat.new()
		box.anti_aliasing = true
		var panel := Panel.new()
		panel.name = "Chamber%d" % chamber
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_theme_stylebox_override(&"panel", box)
		add_child(panel)
		# §8як.8: the dial's passive hexagon and the sealed one's lock on the chamber itself.
		panel.draw.connect(_draw_chamber.bind(chamber))
		var letters := UiStyle.label("", UiStyle.FONT_SMALL)
		letters.name = "Letters"
		letters.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		letters.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		letters.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		panel.add_child(letters)
		_chambers.append(panel)
		_boxes.append(box)
		_letters.append(letters)
	_misfire = UiStyle.label("", FORECAST_FONT)
	_misfire.name = "Misfire"
	_misfire.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_misfire.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_misfire)
	# Two lines: the words one under the other fit the narrower widget.
	_mark = UiStyle.label(Strings.of(INSTALL_USED_TEXT).replace(" ", "
"), UiStyle.FONT_SMALL, UiStyle.COLOR_WARN)
	_mark.name = "InstallMark"
	_mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_mark.visible = _install_used
	add_child(_mark)
	_plan = UiStyle.label("", UiStyle.FONT_SMALL, ModuleDb.TROPHY_COLOR)
	_plan.name = "Plan"
	_plan.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_plan.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_plan.visible = false
	add_child(_plan)
	add_child(preload("res://ui/spare_mark.gd").new())  # §8яс.11: «Конденсатор»'s «×2» while its spare is ready.
	resized.connect(_layout)
	Events.drum_changed.connect(refresh)
	Events.drum_ready.connect(_on_drum_ready)
	Events.drum_fired.connect(_on_drum_fired)
	Events.drum_spun.connect(_on_drum_spun)
	_layout()
	refresh()


func _process(delta: float) -> void:
	advance(delta)


## The controller whose drum is shown.
func bind(controller: DrumController) -> void:
	_controller = controller
	if is_node_ready():
		refresh()


## Moves the ready flash, the glow of the chamber that fired and the glitch
## pulse by `delta` seconds.
func advance(delta: float) -> void:
	_icon_clock += delta
	var cursed := _black()
	if dial_look and cursed >= 0 and cursed < _chambers.size() and dial_kind(cursed) == ChamberIcon.CURSED:
		_chambers[cursed].queue_redraw()
	_flash_left = maxf(_flash_left - delta, 0.0)
	_shot_left = maxf(_shot_left - delta, 0.0)
	var black := _black()
	if is_black_pulsing() and black >= 0 and black < _boxes.size() and not is_framed():
		_pulse += delta
		_boxes[black].bg_color = black_color()
	if _turner.advance(delta):
		_place_chambers()
	if is_jammed() != _was_jammed:
		_was_jammed = is_jammed()
		refresh()
	_show_plan()
	queue_redraw()


## §8т.8: the drum jammed in a fixer's field.
func is_jammed() -> bool:
	return is_instance_valid(_controller) and _controller.is_jammed()


## §8щ.3: «ПЛАН N %» while the drum holds «Встречный план» (Trophies.plan());
## brighter when full - the next shot is the plan's.
func _show_plan() -> void:
	if _plan == null:
		return
	if not is_instance_valid(_trophies):
		_trophies = get_tree().get_first_node_in_group(Trophies.GROUP) as Trophies if is_inside_tree() else null
	var plan := _trophies.plan() if is_instance_valid(_trophies) else -1.0
	_plan.visible = plan >= 0.0 and not _install_used
	if not _plan.visible:
		return
	_plan.text = Strings.of(PLAN_TEXT) % roundi(plan)
	_plan.modulate.a = 1.0 if plan >= Trophies.PLAN_FULL - 0.001 else 0.75


## The plan's words now; "" while none is shown.
func plan_text() -> String:
	return _plan.text if _plan != null and _plan.visible else ""


## The run director tells whether the install of this level is spent.
func set_install_used(used: bool) -> void:
	_install_used = used
	if _mark != null:
		_mark.visible = used


func is_install_used() -> bool:
	return _install_used


## Rereads the drum: colours, letters, the hammer, the number, dimming.
func refresh() -> void:
	if not is_node_ready() or not is_instance_valid(_controller):
		return
	visible = _controller.is_enabled()
	modulate.a = DIM_ALPHA if is_dimmed() else 1.0
	var hammer := highlighted_chamber()
	if is_framed() != _laid_framed:
		_laid_framed = is_framed()
		_layout()
		return
	if _shown_count() != _laid_count:
		_turner.reset(_top_now())
		_place_chambers()
	var framed := is_framed()
	for chamber in Drum.CHAMBERS:
		_chambers[chamber].visible = chamber < _shown_count()
		if chamber >= _shown_count():
			continue
		var box := _boxes[chamber]
		var under_hammer := chamber == hammer
		if dial_look:
			# §8як.8: the mock-up's chamber in its panel's style (the colours read
			# off it as before); the hexagon and the lock drawn on it (_draw_chamber).
			_dial_box(box, chamber)
			_chambers[chamber].queue_redraw()
			var passive := dial_kind(chamber) == &"passive"
			var letters := _letters[chamber]
			letters.add_theme_color_override(&"font_color", DIAL_PASSIVE_TEXT if passive else DIAL_TEXT)
			letters.add_theme_font_size_override(&"font_size", maxi(roundi(_dot * 0.5 * (0.62 if passive else 0.72)), 6))
			letters.add_theme_font_override(&"font", HudDial.plate_font(true, false))
			letters.add_theme_constant_override(&"outline_size", 0)
		elif framed:
			# §8б.20: the frame is drawn under the panel; the panel only rings the next one.
			box.bg_color = Color.TRANSPARENT
			box.border_color = COLOR_HAMMER if under_hammer else Color.TRANSPARENT
			box.set_border_width_all(_rim_width(true) if under_hammer else 0)
			_letters[chamber].add_theme_color_override(&"font_color", UiStyle.COLOR_TEXT)
			_letters[chamber].add_theme_font_size_override(&"font_size", maxi(roundi(_dot * LETTERS_SHARE), 8))
		else:
			box.bg_color = chamber_color(chamber)
			box.border_color = COLOR_HAMMER if under_hammer else _rim_color(chamber)
			box.set_border_width_all(_rim_width(under_hammer))
			_letters[chamber].add_theme_color_override(&"font_color", category_color(chamber))
			_letters[chamber].remove_theme_font_size_override(&"font_size")
		# Task 30: an icon instead of the letters (the dial's and the rewards' drums).
		_letters[chamber].text = "" if chamber_icon(chamber) != &"" else chamber_text(chamber)
	if not is_black_pulsing():
		_pulse = 0.0
	# One line in the rules, two lines in the middle of the drum.
	_misfire.text = misfire_text().replace(FORECAST_SEPARATOR, "\n")
	# §8як.8: the middle's lines drawn as the mock-up's (_draw_dial_middle); the label kept, unseen.
	_misfire.self_modulate.a = 0.0 if dial_look else 1.0
	_fit_middle(framed)
	queue_redraw()


## §8б.20 (the lead): «дальше: «Разрядник»» inside the chambers' ring with
## MIDDLE_GAP to the edge of any chamber, whatever the circle's turn: the
## name's line stands on the centre (the longest chord), «дальше:» above it;
## the size goes down till every corner of every line (with its outline) is
## that far inside the ring. The chances keep FORECAST_FONT, centred.
func _fit_middle(framed: bool) -> void:
	var font_size := FORECAST_FONT
	var font := _misfire.get_theme_font(&"font")
	if framed and _misfire.size.x > 0.0 and font != null:
		while font_size > NEXT_FONT_MIN and middle_clearance_at(font, font_size) < MIDDLE_GAP:
			font_size -= 1
	_misfire.add_theme_font_size_override(&"font_size", font_size)
	# A Label never gets narrower than its text: laid before the size came down
	# it kept the old width and stood off the centre. Laid again around the
	# circle's centre now; raised half a line: the last line (the name) on it.
	var lift := _middle_lift(font, font_size) if framed and font != null else 0.0
	_misfire.size = Vector2(_misfire_side, _misfire_side)
	_misfire.position = _center - _misfire.size * 0.5 - Vector2(0.0, lift)


## Where the middle's lines are centred now (for checks): the label's centre,
## lowered back by the lift.
func middle_center() -> Vector2:
	var font := _misfire.get_theme_font(&"font")
	var lift := _middle_lift(font, middle_font_size()) if is_framed() and font != null else 0.0
	return _misfire.position + _misfire.size * 0.5 + Vector2(0.0, lift)


## How far the block of the middle is raised: half a line for two lines.
func _middle_lift(font: Font, font_size: int) -> float:
	var lines := _misfire.text.split("\n").size()
	return font.get_height(font_size) * float(lines - 1) * 0.5


## The least room between the lines of the middle at `font_size` (their
## corners, with half the outline) and the inner edge of the chambers' ring.
func middle_clearance_at(font: Font, font_size: int) -> float:
	var inner := _orbit() - _dot * 0.5
	var lines := _misfire.text.split("\n")
	var height := font.get_height(font_size)
	var outline := float(_misfire.get_theme_constant(&"outline_size")) * 0.5
	var lift := _middle_lift(font, font_size)
	var least := INF
	for index in lines.size():
		var middle := (float(index) - float(lines.size() - 1) * 0.5) * height - lift
		var far_y := absf(middle) + height * 0.5 + outline
		var half_x := font.get_string_size(lines[index], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x * 0.5 + outline
		least = minf(least, inner - Vector2(half_x, far_y).length())
	return least


## The room the middle has now to the chambers' ring (for checks).
func middle_clearance() -> float:
	var font := _misfire.get_theme_font(&"font")
	return middle_clearance_at(font, middle_font_size()) if font != null else INF


## The radius the chambers' centres stand on.
func _orbit() -> float:
	if dial_look:
		return _radius * DIAL_ORBIT
	return _radius * (ORBIT_SHARE_FRAMED if _laid_framed else ORBIT_SHARE)





## The size of the middle line now (for checks).
func middle_font_size() -> int:
	return _misfire.get_theme_font_size(&"font_size")


## The fill colour of a chamber now: the hero's teal with a module in it, grey
## when empty, the black one deep violet, moving towards hot violet and back
## while a glitch is loaded.
func chamber_color(chamber: int) -> Color:
	if is_jammed():
		return COLOR_JAMMED
	if chamber == _black():
		return black_color()
	return COLOR_LOADED if _category_of(chamber) != &"" else COLOR_EMPTY


## The colour of the category of the module in a chamber (its letters and rim);
## white for an empty chamber and the black one.
func category_color(chamber: int) -> Color:
	if is_jammed():
		return COLOR_JAMMED_RIM
	var category := _category_of(chamber) if chamber != _black() else &""
	return CATEGORY_COLORS.get(category, UiStyle.COLOR_TEXT)


## True for the round chambers; the black one is square.
func is_round(chamber: int) -> bool:
	return chamber != _black()


## How many chambers the drum shows: 3 or 7 for a preset, 7 for the old drum.
func chamber_count() -> int:
	return _shown_count()


func black_color() -> Color:
	if is_jammed():
		return COLOR_JAMMED
	if not is_black_pulsing():
		return COLOR_BLACK
	return COLOR_BLACK.lerp(COLOR_GLITCH, 0.5 - 0.5 * cos(_pulse * TAU * PULSE_HZ))


## The letters on a chamber: the module's icon, nothing for an empty or the
## black one; in the rewards' drum the first letters of the short name (§8б.20).
func chamber_text(chamber: int) -> String:
	if not is_instance_valid(_controller):
		return ""
	var id := _controller.drum.module_at(chamber)
	if id == ModuleDb.NONE:
		return ""
	if is_framed():
		var short := ModuleDb.get_def(id)
		return short.short.left(SHORT_LETTERS).to_upper() if short != null else "?"
	if ICONS.has(id):
		return ICONS[id]
	var def := ModuleDb.get_def(id)
	return def.title.left(1).to_upper() if def != null else "?"


## Task 30: the icon a chamber wears (ChamberIcon's id: the module's, or
## &"cursed", &"empty", &"sealed"); &"" for the letters (the old look, a
## module with no icon, a trophy).
func chamber_icon(chamber: int) -> StringName:
	if not is_instance_valid(_controller) or not (dial_look or is_framed()):
		return &""
	if chamber < 0 or chamber >= _shown_count():
		return &""
	var kind := dial_kind(chamber)
	if ModuleDb.is_trophy(_controller.drum.module_at(chamber)):
		return &""
	return ChamberIcon.icon_of(kind, _controller.drum.module_at(chamber))


## Task 30: the icon of `chamber` on `canvas` at `centre`, its chamber `diameter`
## across; false when it wears none. Grey in a fixer's field (§8т.8).
func _draw_icon_of(canvas: CanvasItem, chamber: int, centre: Vector2, diameter: float, on_teal: bool) -> bool:
	if chamber_icon(chamber) == &"":
		return false
	var kind := dial_kind(chamber)
	var special := kind == ChamberIcon.EMPTY or kind == ChamberIcon.SEALED
	var size := diameter * (ICON_SHARE_SPECIAL if special else ICON_SHARE)
	if is_jammed():
		var texture := ChamberIcon.texture_of(chamber_icon(chamber), true)
		ChamberIcon.draw_icon(canvas, texture, centre, size, COLOR_JAMMED_RIM)
		return texture != null
	var glow := ICON_GLOW_HAMMER if chamber == highlighted_chamber() else ICON_GLOW
	return ChamberIcon.draw_chamber(canvas, kind, _controller.drum.module_at(chamber), centre, size, _icon_clock, glow, on_teal)


## The chamber node, for layout checks: 0..6.
func chamber_node(chamber: int) -> Panel:
	return _chambers[chamber]


## The chamber shown under the hammer, -1 when the hammer is not shown; in the
## rewards' drum the one the next shot fires (over the skipped ones).
func highlighted_chamber() -> int:
	if is_instance_valid(_controller) and _controller.hammer_visible():
		if is_framed():
			return _controller.drum.shot_chamber(_controller.skip_empty())
		return _controller.drum.hammer
	return -1


## The drum of the rewards is shown (rules §8б.20): frames drawn by the code.
func is_framed() -> bool:
	return is_instance_valid(_controller) and _controller.rewards()


## The frame of a chamber of the rewards' drum: CardFrame.ACTIVE, PASSIVE,
## ELITE (a boss's trophy, §8щ.4: a gear in cold white), CURSED, or &"empty" / &"sealed" (the cursed one with a lock).
func frame_of(chamber: int) -> StringName:
	if not is_instance_valid(_controller):
		return &"empty"
	var drum := _controller.drum
	if chamber == drum.black_chamber():
		return &"sealed" if drum.sealed else CardFrame.CURSED
	if ModuleDb.is_trophy(drum.module_at(chamber)):
		return CardFrame.ELITE
	if drum.is_passive_chamber(chamber):
		return CardFrame.PASSIVE
	return CardFrame.ACTIVE if drum.module_at(chamber) != ModuleDb.NONE else &"empty"


## True while a glitch sits in the black chamber: it pulses.
func is_black_pulsing() -> bool:
	return is_instance_valid(_controller) and _controller.drum.glitch_loaded


## True while the drum cannot be used for lack of enemies.
func is_dimmed() -> bool:
	return is_instance_valid(_controller) and not _controller.combat_active


## How full the cooldown ring is: 0 right after a shot, 1 when the drum is ready.
func ring_fill() -> float:
	if not is_instance_valid(_controller):
		return 1.0
	var total := _controller.cooldown_total()
	if total <= 0.0:
		return 1.0
	return clampf(1.0 - _controller.cooldown_left() / total, 0.0, 1.0)


## True for a moment after the drum became ready.
func is_flashing() -> bool:
	return _flash_left > 0.0


## The chances of the next shot as the widget writes them: "осечка 43 % · сбой
## 14 %" over the whole drum (the glitch: a shot into the black chamber with a
## glitch in it); under a visible hammer the truth about that chamber:
## "осечка 100 %", "осечка 10 %" or "СБОЙ".
func misfire_text() -> String:
	if not is_instance_valid(_controller):
		return ""
	if is_jammed():
		return Strings.of(JAMMED_TEXT)
	if is_framed():
		return next_text()
	var forecast := _controller.forecast()
	var chance: float = forecast["chance"]
	if forecast["exact"]:
		return Strings.of(GLITCH_TEXT) if forecast["glitch"] else Strings.of(MISFIRE_TEXT) % roundi(chance * 100.0)
	var glitch: float = forecast.get("glitch_chance", 0.0)
	return "%s%s%s" % [
		Strings.of(MISFIRE_TEXT) % roundi(chance * 100.0), FORECAST_SEPARATOR, Strings.of(GLITCH_SHARE_TEXT) % roundi(glitch * 100.0),
	]


## Rules §8б.20: what the next shot of the rewards' drum is - «дальше: «Имя»»
## (the short name), «дальше: осечка» (a passive one), «дальше: сбой» (the
## opened cursed one).
func next_text() -> String:
	var drum := _controller.drum
	var next := drum.shot_chamber(_controller.skip_empty())
	if next == drum.black_chamber():
		return Strings.of(NEXT_GLITCH_TEXT)
	if drum.is_passive_chamber(next):
		return Strings.of(NEXT_MISFIRE_TEXT)
	var def := ModuleDb.get_def(drum.module_at(next))
	return Strings.of(NEXT_TEXT) % def.short if def != null else Strings.of(NEXT_MISFIRE_TEXT)


## The chamber that fired within the last SHOT_FLASH_SEC; -1 when none glows.
func glowing_chamber() -> int:
	return _shot_chamber if _shot_left > 0.0 else -1


## The colour of that glow: the colour of the outcome, as the caption has it.
func glow_color() -> Color:
	return _shot_color


## How far the black chamber has recharged: 0 right after a glitch went off, 1
## when a glitch is loaded (or nothing has started the recharge yet).
func recharge_fill() -> float:
	if not is_instance_valid(_controller) or _controller.drum.glitch_loaded:
		return 1.0
	var total := _controller.recharge_total()
	if total <= 0.0:
		return 1.0
	return clampf(1.0 - _controller.recharge_left() / total, 0.0, 1.0)


func get_misfire_label() -> Label:
	return _misfire


func get_install_mark() -> Label:
	return _mark


## Centre and radius of the drum circle inside the control.
func circle_center() -> Vector2:
	return _center


func circle_radius() -> float:
	return _radius


func _draw() -> void:
	if _radius <= 0.0:
		return
	# Drawn before the chambers, so the glow is a halo around the one that fired.
	var glowing := glowing_chamber()
	if glowing >= 0 and glowing < _chamber_centers.size():
		var strength := _shot_left / SHOT_FLASH_SEC
		draw_circle(_chamber_centers[glowing], _dot * SHOT_GLOW_SHARE, Color(_shot_color, strength))
	if dial_look:
		_draw_dial()
	elif is_framed():
		_draw_frames()
	# The recharge of the black chamber: a thin arc that closes when the glitch is in.
	var recharge := recharge_fill()
	var black := _black()
	if recharge < 1.0 and black >= 0 and black < _chamber_centers.size():
		var at := _chamber_centers[black]
		draw_arc(at, _dot * RECHARGE_ARC_SHARE, -PI / 2.0, -PI / 2.0 + TAU * recharge, 32,
			COLOR_JAMMED_RIM if is_jammed() else COLOR_RECHARGE, RECHARGE_ARC_WIDTH, true)
	var ring_radius := _radius * RING_SHARE
	var width := maxf(_radius * RING_WIDTH_SHARE, 2.0)
	draw_arc(_center, ring_radius, 0.0, TAU, 64, COLOR_RING_BACK, width, true)
	var fill := ring_fill()
	if fill > 0.0:
		var color := COLOR_JAMMED_RIM if is_jammed() else (COLOR_RING_FLASH if is_flashing() else COLOR_RING)
		var line := width * (1.6 if is_flashing() else 1.0)
		# From twelve o'clock, clockwise.
		draw_arc(_center, ring_radius, -PI / 2.0, -PI / 2.0 + TAU * fill, 64, color, line, true)


## §8як.8: what a chamber is drawn as in the dial: &"active", &"passive",
## &"empty", &"cursed" or &"sealed" (the cursed one with its lock).
func dial_kind(chamber: int) -> StringName:
	if not is_instance_valid(_controller):
		return &"empty"
	var drum := _controller.drum
	if chamber == drum.black_chamber():
		return &"sealed" if drum.sealed else &"cursed"
	if drum.module_at(chamber) == ModuleDb.NONE:
		return &"empty"
	if drum.is_passive_chamber(chamber):
		return &"passive"
	return &"active"


## §8як.8: the halo of the chamber under the hammer, the middle's lines (the
## chambers are their panels, _dial_box and _draw_chamber).
func _draw_dial() -> void:
	var r := _dot * 0.5
	var hammer := highlighted_chamber()
	if hammer >= 0 and hammer < mini(_shown_count(), _chamber_centers.size()):
		draw_arc(_chamber_centers[hammer], r + 5.0 * r / 15.0, 0.0, TAU, 40, Color(DIAL_TEAL, 0.45), 2.0, true)
	var black := _black()
	if is_black_pulsing() and black >= 0 and black < _boxes.size():
		_boxes[black].bg_color = black_color()
	_draw_dial_middle()


## §8як.8: a chamber's panel style as the mock-up's chamber: an active one a teal
## disc rimmed teal, an empty one a smaller dark disc, the cursed one a rounded
## square a little inside its panel, the passive one bare (its hexagon drawn).
func _dial_box(box: StyleBoxFlat, chamber: int) -> void:
	var r := _dot * 0.5
	var jammed := is_jammed()
	box.set_expand_margin_all(0.0)
	box.set_corner_radius_all(ceili(r))
	match dial_kind(chamber):
		&"active":
			box.bg_color = COLOR_JAMMED if jammed else DIAL_ACTIVE
			box.border_color = COLOR_JAMMED_RIM if jammed else DIAL_TEAL
			box.set_border_width_all(2)
		&"empty":
			box.bg_color = DIAL_EMPTY
			box.border_color = DIAL_EMPTY_RIM
			box.set_border_width_all(1)
			box.set_expand_margin_all(-r * 0.14)
			box.set_corner_radius_all(ceili(r * 0.86))
		&"passive":
			box.bg_color = Color.TRANSPARENT
			box.set_border_width_all(0)
		_:
			box.bg_color = COLOR_JAMMED if jammed else (black_color() if is_black_pulsing() else DIAL_CURSED)
			box.border_color = COLOR_JAMMED_RIM if jammed else DIAL_CURSED_RIM
			box.set_border_width_all(2)
			box.set_expand_margin_all(-r * 0.1)
			box.set_corner_radius_all(3)


## §8як.8: drawn on a chamber's panel - the passive one's hexagon, the sealed one's lock.
func _draw_chamber(chamber: int) -> void:
	if not dial_look or chamber >= _chambers.size():
		return
	var panel := _chambers[chamber]
	var at := panel.size * 0.5
	var r := minf(panel.size.x, panel.size.y) * 0.5
	match dial_kind(chamber):
		&"passive":
			var jammed := is_jammed()
			var points := PackedVector2Array()
			for i in 6:
				var angle := deg_to_rad(60.0 * i + 30.0)
				points.append(at + Vector2(cos(angle), sin(angle)) * r)
			panel.draw_colored_polygon(points, COLOR_JAMMED if jammed else DIAL_PASSIVE)
			points.append(points[0])
			panel.draw_polyline(points, COLOR_JAMMED_RIM if jammed else DIAL_PASSIVE_RIM, 1.6, true)
		&"sealed":
			if not _draw_icon_of(panel, chamber, at, r * 2.0, false):
				_draw_dial_lock(panel, at + Vector2(0.0, 1.0), r / 9.0)
			return
	# Task 30: its icon over its disc, its nut, its square.
	_draw_icon_of(panel, chamber, at, r * 2.0, dial_kind(chamber) == &"active")


## The mock-up's lock: a body 8 x 6 (radius 1) and its shackle, pale violet.
func _draw_dial_lock(item: CanvasItem, at: Vector2, s: float) -> void:
	var body := StyleBoxFlat.new()
	body.bg_color = DIAL_CURSED_RIM
	body.set_corner_radius_all(maxi(roundi(s), 1))
	item.draw_style_box(body, Rect2(at + Vector2(-4.0, -1.0) * s, Vector2(8.0, 6.0) * s))
	item.draw_arc(at + Vector2(0.0, -3.0) * s, 2.6 * s, PI, TAU, 16, DIAL_CURSED_RIM, 1.4 * s, true)
	item.draw_line(at + Vector2(-2.6, -3.0) * s, at + Vector2(-2.6, -1.0) * s, DIAL_CURSED_RIM, 1.4 * s, true)
	item.draw_line(at + Vector2(2.6, -3.0) * s, at + Vector2(2.6, -1.0) * s, DIAL_CURSED_RIM, 1.4 * s, true)


## The middle as the mock-up's: «дальше» over the next's name (the rewards'
## drum), or the chances (the old drum), or the jam's word.
func _draw_dial_middle() -> void:
	if not is_instance_valid(_controller):
		return
	var k := _dot * 0.5 / 14.0
	var font := HudDial.plate_font(false, false)
	var bold := HudDial.plate_font(true, false)
	if is_jammed():
		_dial_line(misfire_text(), 0.0, 9.0 * k, font, DIAL_WORD)
		return
	if is_framed():
		var text := next_text()
		var parts := text.split(":", true, 1)
		var word := parts[0].strip_edges() if parts.size() > 1 else ""
		var name := (parts[1] if parts.size() > 1 else text).strip_edges().replace("«", "").replace("»", "")
		_dial_line(word, -17.0 * k, 8.5 * k, font, DIAL_WORD)
		_dial_line(name, -3.0 * k, 12.0 * k, bold, DIAL_NAME)
		return
	var lines := misfire_text().split(FORECAST_SEPARATOR)
	for i in lines.size():
		_dial_line(lines[i], (12.0 + 11.0 * i) * k - 14.0 * k, 8.0 * k, font, DIAL_WORD if i == 0 else HudDial.COLOR_VIOLET_PALE)


## A line of the middle, centred, its baseline `down` from the circle's centre.
func _dial_line(text: String, down: float, font_size: float, font: Font, color: Color) -> void:
	if text.is_empty():
		return
	var px := maxi(roundi(font_size), 6)
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	draw_string(font, _center + Vector2(-width * 0.5, down), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)


## §8б.20: the chambers of the rewards' drum, their frames by the code.
func _draw_frames() -> void:
	var half := _dot * 0.5
	for chamber in mini(_shown_count(), _chamber_centers.size()):
		var at := _chamber_centers[chamber]
		var frame := frame_of(chamber)
		match frame:
			&"empty":
				draw_circle(at, half, COLOR_EMPTY)
				draw_arc(at, half - 1.0, 0.0, TAU, 32, COLOR_RIM, 2.0, true)
			&"sealed":
				CardFrame.draw_frame(self, CardFrame.CURSED, at, half)
				if not _draw_icon_of(self, chamber, at, half * 2.0, false):
					_draw_lock(at, half)
				continue
			_:
				CardFrame.draw_frame(self, frame, at, half)
		# Task 30: its icon in its frame.
		_draw_icon_of(self, chamber, at, half * 2.0, false)


## A padlock over the sealed chamber: a body and its shackle.
func _draw_lock(at: Vector2, half: float) -> void:
	var body := Rect2(at + Vector2(-0.42, -0.05) * half, Vector2(0.84, 0.62) * half)
	draw_rect(body, COLOR_LOCK)
	draw_arc(at + Vector2(0.0, -0.05) * half, 0.28 * half, PI, TAU, 16, COLOR_LOCK, maxf(half * 0.12, 2.0), true)


func _layout() -> void:
	if _chambers.is_empty():
		return
	var mark_height := size.y * MARK_SHARE
	var circle_height := size.y - mark_height
	if dial_look:
		# §8як.8: the dial's drum the whole square (the mock-up's ring 78 in 82);
		# the install's mark over its foot, inside the ring.
		circle_height = size.y
	_radius = minf(size.x, circle_height) / 2.0
	_center = Vector2(size.x / 2.0, circle_height / 2.0)
	_laid_framed = is_framed()
	_dot = _radius * (CHAMBER_SHARE_FRAMED if _laid_framed else CHAMBER_SHARE)
	if dial_look:
		_dot = _radius * DIAL_CHAMBER
	_place_chambers()
	var orbit := _orbit()
	var dot := _dot
	var inner := (orbit - dot / 2.0) * 2.0
	_misfire_side = inner
	_misfire.position = _center - Vector2(inner, inner) / 2.0
	_misfire.size = Vector2(inner, inner)
	_mark.position = Vector2(0.0, circle_height - (mark_height + _radius * 0.3 if dial_look else 0.0))
	_mark.size = Vector2(size.x, mark_height)
	_plan.position = _mark.position
	_plan.size = _mark.size
	# Rim widths follow the radius.
	refresh()
	queue_redraw()


## The chambers round the circle: the first at twelve o'clock, the rest clockwise;
## a preset drum turned so that the chamber under the hammer is at twelve.
func _place_chambers() -> void:
	var count := _shown_count()
	_laid_count = count
	var orbit := _orbit()
	var dot := _dot
	_chamber_centers.clear()
	for chamber in Drum.CHAMBERS:
		var angle := -PI / 2.0 + TAU * (float(chamber) - turned()) / count
		var panel := _chambers[chamber]
		_chamber_centers.append(_center + Vector2(cos(angle), sin(angle)) * orbit)
		panel.position = _chamber_centers[chamber] - Vector2(dot, dot) / 2.0
		panel.size = Vector2(dot, dot)
		_boxes[chamber].set_corner_radius_all(ceili(dot / 2.0) if is_round(chamber) or is_framed() else 0)


## The chambers shown: the bound drum's count, 7 before one is bound.
func _shown_count() -> int:
	if not is_instance_valid(_controller):
		return Drum.CHAMBERS
	return clampi(_controller.drum.chamber_count(), 1, Drum.CHAMBERS)


## How far the circle is turned now, in chambers: a preset drum turns, the old one stands.
func turned() -> float:
	if not is_instance_valid(_controller) or not _controller.drum.is_preset_drum():
		return 0.0
	return _turner.turn


## True while the circle is still turning.
func is_turning() -> bool:
	return _turner.is_turning()


## The chamber the circle turns to the top: the one under the hammer, or for a
## drum fired at random the one that fired last.
func _top_now() -> int:
	if not is_instance_valid(_controller):
		return 0
	if DrumPresets.is_random(_controller.preset()) and _last_fired >= 0:
		return _last_fired
	return _controller.drum.hammer


## The black (cursed) chamber of the drum shown; -1: none.
func _black() -> int:
	if not is_instance_valid(_controller):
		return Drum.BLACK
	return _controller.drum.black_chamber()


func _rim_color(chamber: int) -> Color:
	if is_jammed():
		return COLOR_JAMMED_RIM
	if chamber == _black():
		return COLOR_BLACK_RIM
	return category_color(chamber) if _category_of(chamber) != &"" else COLOR_RIM


## The category of the module in a chamber; empty when there is none.
func _category_of(chamber: int) -> StringName:
	if chamber == _black() or not is_instance_valid(_controller):
		return &""
	var def := ModuleDb.get_def(_controller.drum.module_at(chamber))
	return def.category if def != null else &""


func _rim_width(under_hammer: bool) -> int:
	return maxi(roundi(_radius * (0.05 if under_hammer else 0.02)), 4 if under_hammer else 2)


func _on_drum_ready() -> void:
	_flash_left = FLASH_SEC
	queue_redraw()


## F or Q turned the drum: the circle follows, a chamber in DrumTurn.TURN_SEC.
func _turn_to_top(fired: int) -> void:
	if not is_instance_valid(_controller) or not _controller.drum.is_preset_drum():
		return
	_last_fired = fired
	var count := _shown_count()
	var top := _top_now()
	if top == _turner.top():
		_turner.follow(top, count, DrumTurn.TURN_SEC * count, 1)
	else:
		_turner.follow(top, count, DrumTurn.TURN_SEC * posmod(top - _turner.top(), count))


func _on_drum_spun() -> void:
	if is_instance_valid(_controller) and _controller.drum.is_preset_drum():
		_turner.follow(_top_now(), _shown_count(), DrumTurn.SPIN_SEC, DrumTurn.SPIN_TURNS)


## Section 10.5: the chamber that went off flashes for half a second.
func _on_drum_fired(result: Dictionary) -> void:
	var chamber: int = result.get("chamber", -1)
	if chamber < 0 or chamber >= _shown_count():
		return
	_turn_to_top(chamber)
	if result.get("outcome", &"") == Drum.OUT_STEP:
		return
	_shot_chamber = chamber
	_shot_left = SHOT_FLASH_SEC
	_shot_color = ShotCaption.color_of(result.get("outcome", &""))
	queue_redraw()
