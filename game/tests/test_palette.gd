## The art bible's signal colours (docs/art-bible.md §2) as the game wears them: red only enemies and danger,
## muted teal only the hero, glitch and psychosis black-and-white static (no hue, no violet); the world cold
## grey-blue and lighter than every character by at least a tone.
extends TestCase

const CHAMBER_LOOK := preload("res://ui/dial_chamber.gd")
const SWAP_OFFER := preload("res://run/director/swap_offer.gd")
const STATIC := preload("res://art/static_look.gd")
const EVENT_OFFER := preload("res://run/director/event_offer.gd")
const PLAYER_SCENE := preload("res://player/player.tscn")
const ENEMY_SCENES: Dictionary[StringName, PackedScene] = {
	&"creep": preload("res://enemies/creep.tscn"),
	&"brute": preload("res://enemies/brute.tscn"),
	&"support": preload("res://enemies/support.tscn"),
}
## A tone of difference in luminance.
const TONE := 0.05


static func _hue_deg(color: Color) -> float:
	return color.h * 360.0


static func _is_red(color: Color) -> bool:
	return color.s > 0.3 and (_hue_deg(color) < 15.0 or _hue_deg(color) > 345.0)


static func _is_teal(color: Color) -> bool:
	return color.s > 0.3 and _hue_deg(color) > 160.0 and _hue_deg(color) < 200.0


static func _is_violet(color: Color) -> bool:
	return color.s > 0.3 and _hue_deg(color) > 250.0 and _hue_deg(color) < 310.0


static func _is_signal(color: Color) -> bool:
	return _is_red(color) or _is_teal(color) or _is_violet(color)


func _body_colour(scene: PackedScene, mesh_path: NodePath) -> Color:
	var node := scene.instantiate()
	var mesh := (node.get_node(mesh_path) as MeshInstance3D).mesh
	var material := mesh.surface_get_material(0) as StandardMaterial3D
	var colour := material.albedo_color
	node.free()
	return colour


func test_the_three_signal_colours_are_what_they_say() -> bool:
	for colour: Color in [Palette.DANGER, Palette.CREEP, Palette.BRUTE, Palette.SUPPORT]:
		check(_is_red(colour), "enemies and danger are red: %s" % colour)
	for colour: Color in [Palette.HERO, Palette.HERO_BODY, Palette.HERO_DIM]:
		check(_is_teal(colour), "the hero is teal: %s" % colour)
	check(Palette.HERO.s < 0.75 and Palette.HERO_BODY.s < 0.8, "a muted teal, not a bright cyan")
	# The glitch is static - black and white, its lines and words a cold white.
	for colour: Color in [Palette.GLITCH, Palette.GLITCH_DEEP, Palette.GLITCH_PALE, Palette.GLITCH_HOT]:
		check((colour.s < 0.15 or colour.v < 0.1) and not _is_signal(colour), "task 57: the glitch has no hue - static's white or black: %s" % colour)
	check(Palette.GLITCH.v > 0.9 and Palette.GLITCH_PALE.v > 0.9 and Palette.GLITCH_DEEP.v < 0.1, "its white light, its black dark")
	check(Palette.GLITCH.b >= Palette.GLITCH.r, "a cold white, not a warm one")
	return true


func test_nothing_else_wears_a_signal_colour() -> bool:
	var neutral: Dictionary[String, Color] = {
		"orange": Palette.ORANGE, "yellow": Palette.YELLOW, "green": Palette.GREEN, "white": Palette.WHITE,
		"grey": Palette.GREY, "heal": Palette.HEAL, "floor": Palette.FLOOR, "wall": Palette.WALL,
		"obstacle": Palette.OBSTACLE, "lamp": Palette.LAMP, "ui accent": UiStyle.COLOR_ACCENT,
		"health": UiStyle.COLOR_HEALTH, "end of a run": UiStyle.COLOR_DEATH, "warning": UiStyle.COLOR_WARN,
	}
	for category: StringName in ModuleDb.CATEGORY_COLORS:
		neutral["category %s" % category] = ModuleDb.CATEGORY_COLORS[category]
	for kind: StringName in Door.COLORS:
		neutral["door %s" % kind] = Door.COLORS[kind]
	for what: String in neutral:
		check(not _is_signal(neutral[what]), "%s is no signal colour: %s" % [what, neutral[what]])
		var gold := neutral[what].r > 0.6 and neutral[what].g > 0.45 and neutral[what].b < 0.3
		check(not (gold and neutral[what] != Palette.ORANGE), "%s is not gold, the elite's colour" % what)
	return true


func test_the_world_is_lighter_than_every_character_by_a_tone() -> bool:
	var characters: Dictionary[String, Color] = {
		"hero": Palette.HERO_BODY, "creep": Palette.CREEP, "brute": Palette.BRUTE, "support": Palette.SUPPORT,
	}
	for world: Color in [Palette.FLOOR, Palette.WALL, Palette.OBSTACLE]:
		check(not _is_signal(world) and world.b > world.r, "the world is cold grey-blue: %s" % world)
		for who: String in characters:
			check(Palette.luminance(world) >= Palette.luminance(characters[who]) + TONE,
				"%s (%.2f) is darker than the world %s (%.2f) by a tone" % [
					who, Palette.luminance(characters[who]), world, Palette.luminance(world)])
	# The roles by tone: the brute darkest, the support lightest.
	check(Palette.luminance(Palette.BRUTE) + TONE <= Palette.luminance(Palette.CREEP), "the brute is darker than the creep")
	check(Palette.luminance(Palette.CREEP) + TONE <= Palette.luminance(Palette.SUPPORT), "the creep is darker than the support")
	return true


func test_the_bodies_wear_the_palette() -> bool:
	var wanted: Dictionary[StringName, Color] = {&"creep": Palette.CREEP, &"brute": Palette.BRUTE, &"support": Palette.SUPPORT}
	for role: StringName in ENEMY_SCENES:
		var colour := _body_colour(ENEMY_SCENES[role], ^"Visual/Mesh")
		check(colour.is_equal_approx(wanted[role]), "the %s's body is %s, got %s" % [role, wanted[role], colour])
	check(_body_colour(PLAYER_SCENE, ^"Body").is_equal_approx(Palette.HERO_BODY), "the hero's body is his muted teal")
	var marker := (PLAYER_SCENE.instantiate())
	var nose := (marker.get_node(^"AimPivot/Nose") as MeshInstance3D).mesh.surface_get_material(0) as StandardMaterial3D
	check(nose.albedo_color.is_equal_approx(Palette.HERO), "his aim mark is his teal")
	marker.free()
	check(Telegraph.DANGER == Palette.DANGER, "the telegraphs of attacks are the red of danger")
	check(_is_red(Enemy.SPAWN_MARK_COLOR), "the mark of an enemy coming is red")
	check(_is_teal(Fists.ARC_COLOR), "the swing of the fists is the hero's teal")
	return true


func test_a_room_has_no_signal_colour_in_its_light() -> bool:
	var arena := Arena.new()
	add_node(arena)
	await frames(1)
	var lights := arena.find_children("*", "OmniLight3D", true, false)
	check(not lights.is_empty(), "control: the room has its lamps")
	for node in lights:
		var light := node as OmniLight3D
		check(not _is_signal(light.light_color), "%s lights cold, no signal colour: %s" % [light.name, light.light_color])
	return true


func test_the_interface_keeps_red_for_danger_and_static_for_psychosis() -> bool:
	check(_is_red(UiStyle.COLOR_HEALTH_LOW), "low health is red")
	check(not _is_red(UiStyle.COLOR_DEATH), "the end of a run is not red")
	check(_is_teal(UiStyle.COLOR_DASH), "the dash pips are the hero's")
	# Psychosis is static at every height - drawn in the static's key, by a canvas
	# that wears the static (the key itself never seen).
	check_eq(PsychosisBar.COLOR_FILL, STATIC.KEY, "task 57: psychosis' fill is static at every height")
	check(not _is_signal(STATIC.KEY), "the static's key is no signal's hue (if a test reads it)")
	# §8яу.6 (§8яу.1: no black chamber): a «перепрошитый» chamber's edge static.
	check_eq(preload("res://ui/overclock_look.gd").COLOR, STATIC.KEY, "task 57: the overclock's edge is static")
	check(_is_teal(CHAMBER_LOOK.DIAL_ACTIVE) and _is_teal(CHAMBER_LOOK.DIAL_TEAL), "loaded chambers are the hero's")
	# §8як.8: a charged shot pale (#D3F4EF), the dashes cold blue
	# (#7FA9FF), the health the hero's teal - none red or violet.
	check_eq(HudDial.COLOR_RING, Color("#d3f4ef"), "§8як.8 a charged shot pale")
	check_eq(HudDial.COLOR_DASH, Color("#7fa9ff"), "§8як.8 the dashes cold blue")
	check(_is_teal(HudDial.COLOR_HEALTH), "§8як.8 the health the hero's teal")
	for colour: Color in [HudDial.COLOR_RING, HudDial.COLOR_DASH, HudDial.COLOR_HEALTH, HudDial.COLOR_ARMOR]:
		check(not _is_red(colour) and not _is_violet(colour), "§8як.8 no red, no violet in the panel: %s" % colour)
	return true


## §8яф.6: the bosses' trophies' slots on the drum, in «Прокачка» and
## on the run's summary - the trophies' cold white and a dull grey: none of the three
## signals, and no gold (the three's).
func test_the_trophies_slots_wear_no_signal_colour() -> bool:
	var slots := preload("res://ui/trophy_slots.gd")
	var colours: Dictionary[String, Color] = {
		"the trophies' white": slots.COLOR, "a closed slot's rim": slots.COLOR_LOCKED, "a closed slot's plate": slots.COLOR_LOCKED_PLATE,
		"an open socket": slots.COLOR_SOCKET, "the flash": slots.COLOR_FLASH,
	}
	for state: StringName in slots.STATES:
		colours["the rim of a slot %s" % state] = slots.rim_of(state)
	for what: String in colours:
		var colour := colours[what]
		check(not _is_signal(colour), "%s is no signal colour: %s" % [what, colour])
		check(not (colour.r > 0.6 and colour.g > 0.45 and colour.b < 0.3), "%s is not gold: %s" % [what, colour])
	check_eq(slots.COLOR, ModuleDb.TROPHY_COLOR, "a held slot: the trophies' cold white, as their card's gear")
	return true


## Art bible §2, §10.8: the gold is the three's alone - a choice list's focused row wears
## the interface's ochre (UI_HEAD), a resident's deals and the swap of an upgrade alike.
func test_a_choice_rows_focus_is_the_interfaces_ochre_not_the_threes_gold() -> bool:
	var deals := add_node(EventChoiceScreen.new()) as EventChoiceScreen
	var swap := add_node(UpgradeSwapScreen.new()) as UpgradeSwapScreen
	await frames(1)
	deals.show_offer(EVENT_OFFER.new("Жилец", [{"id": &"opt_1", "text": "x"}] as Array[Dictionary]))
	swap.show_offer(SWAP_OFFER.new([{"id": &"karepin", "title": "Карепин", "line": "x", "count": 1}] as Array[Dictionary]))
	await frames(1)
	var rows: Dictionary[String, Button] = {"a deal's row": deals.row(&"opt_1"), "a swap's row": swap.row(&"karepin")}
	for what: String in rows:
		var focus := rows[what].get_theme_stylebox(&"focus") as StyleBoxFlat
		check(focus != null, "%s has a framed focus" % what)
		if focus != null:
			check_eq(focus.border_color, Palette.UI_HEAD, "%s is framed in the interface's ochre" % what)
			check(focus.border_color != Palette.ALLY, "%s is not the three's gold" % what)
	deals.choose(ResidentEvents.LEAVE)
	swap.close()
	tree.paused = false
	return true


## Art bible §2, §10.8: the rest's two screens - the choice of two (§8м.3) and «Перестановка» -
## wear the interface's ochre: their headings, the choice's frame and focused row, the chamber picked first; the
## three's gold nowhere on them.
func test_the_rests_screens_wear_the_interfaces_ochre_not_the_threes_gold() -> bool:
	var rest := add_node(RestChoiceScreen.new()) as RestChoiceScreen
	var reorder := add_node(ChamberReorderScreen.new()) as ChamberReorderScreen
	await frames(1)
	var paints: Dictionary[String, Color] = {"«Перестановка»'s chamber picked first": ChamberReorderScreen.COLOR_PICKED}
	for screen: Control in [rest, reorder]:
		var title := screen.find_child("Title", true, false) as Label
		check(title != null, "control: %s has its heading" % screen.name)
		if title != null:
			paints["%s's heading" % screen.name] = title.get_theme_color(&"font_color")
	var panel := rest.find_child("Panel", true, false) as PanelContainer
	var frame: StyleBoxFlat = null
	if panel != null:
		frame = panel.get_theme_stylebox(&"panel") as StyleBoxFlat
	check(frame != null, "control: the choice of two has its frame")
	if frame != null:
		paints["the choice of two's frame"] = Color(frame.border_color, 1.0)
	for id: StringName in [&"swap", &"reorder"]:
		var button := rest.row(id)
		var focus: StyleBoxFlat = null
		if button != null:
			focus = button.get_theme_stylebox(&"focus") as StyleBoxFlat
		check(focus != null, "control: the choice's row %s has a framed focus" % id)
		if focus != null:
			paints["the choice's focused row %s" % id] = focus.border_color
	for what: String in paints:
		var paint := paints[what]
		check_eq(paint, Palette.UI_HEAD, "%s is the interface's ochre" % what)
		check(not paint.is_equal_approx(Palette.ALLY), "%s is not the three's gold" % what)
	return true


## Art bible §2, §10.8: the rest room's hint (E - the rest's screens) is the interface's ochre, its letters and its
## chip's frame; the three's gold not.
func test_the_rest_rooms_hint_wears_the_interfaces_ochre() -> bool:
	var overlay := add_node(RunOverlay.new()) as RunOverlay
	await frames(1)
	var hint := overlay.find_child("RestHint", true, false) as Label
	check(hint != null, "control: the rest room's hint")
	if hint == null:
		return true
	var box := hint.get_theme_stylebox(&"normal") as StyleBoxFlat
	var paints: Dictionary[String, Color] = {"its letters": hint.get_theme_color(&"font_color")}
	if box != null:
		paints["its chip's frame"] = box.border_color
	check(box != null, "control: its chip")
	for what: String in paints:
		check_eq(paints[what], Palette.UI_HEAD, "the rest hint's %s: the interface's ochre" % what)
		check(not paints[what].is_equal_approx(Palette.ALLY), "the rest hint's %s: not the three's gold" % what)
	return true


## Art bible §2.7: the world's technology lights amber - the neon, the plan's screens and the
## coolant's liquid.
## Amber is no signal (no red, no teal, no violet) and not the three's gold: its hue under
## the gold's band (0.10-0.145), the orange side of it.
func test_the_worlds_tech_lights_amber_no_signal_no_gold() -> bool:
	var amber: Dictionary[String, Color] = {
		"the neon": NeonLook.AMBER, "the plan's screen": PlanScreen.AMBER,
		"the coolant's liquid": preload("res://art/coolant_look.gd").LIQUID,
	}
	for what: String in amber:
		var colour := amber[what]
		check(not _is_signal(colour), "%s is no signal colour: %s" % [what, colour])
		check(colour.s >= 0.5 and colour.v >= 0.8, "%s is a lit amber, not a white: %s" % [what, colour])
		check(_hue_deg(colour) >= 20.0 and colour.h < 0.10, "%s is amber, under the gold's hue: %.3f" % [what, colour.h])
	return true
