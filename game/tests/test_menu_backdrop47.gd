## Task 47.8 (design.md «Запуск, меню, пауза» p. 2): the main menu over its key
## art, alive (MenuBackdrop, ui/menu_backdrop.gd). Boot loads the art as the 3D's
## background (BG_CANVAS, the board before it) and the settings over it with a
## lighter dim; «мерцание неона» off - no flicker; «сбои экрана» off - no ripple,
## weak - a weak one; on - one in 20-40 s; the art wears no teal, red, violet or
## the allies' gold (art bible §2); the menu in the pause's inks, no white; the
## art fills 1600x900 and 1920x1080 and the menu fits both.
extends TestCase

const Backdrop := preload("res://ui/menu_backdrop.gd")
const SCREENS: Array[Vector2i] = [Vector2i(1600, 900), Vector2i(1920, 1080)]

var _size_was := Vector2i.ZERO


func pinned() -> Dictionary:
	return {}


func pin() -> void:
	super.pin()
	_size_was = tree.root.size


func cleanup() -> void:
	tree.paused = false
	Boot.menu_in_headless = false
	Boot.leaves = true
	if _size_was != Vector2i.ZERO:
		tree.root.size = _size_was
	Settings.set_flicker(true)
	Settings.set_glitches(Settings.GLITCH_FULL)
	super.cleanup()


func _boot() -> Boot:
	Boot.menu_in_headless = true
	Boot.leaves = false
	Settings.set_flash_seen(true)
	var boot := add_node((load(Scenes.MENU) as PackedScene).instantiate()) as Boot
	await frames(2)
	return boot


func test_the_menu_stands_over_the_key_art() -> bool:
	var boot := await _boot()
	var backdrop := boot.backdrop
	check(backdrop != null and backdrop.is_inside_tree(), "§47.8 the key art under the menu")
	check(backdrop.texture != null and backdrop.texture.resource_path == Backdrop.ART, "the art: %s" % [backdrop.texture])
	check_eq(Vector2i(backdrop.texture.get_size()), Vector2i(1920, 1080), "1920 x 1080")
	check(backdrop.material is ShaderMaterial and (backdrop.material as ShaderMaterial).shader == Backdrop.SHADER, "alive: its shader")
	var layer := backdrop.get_parent() as CanvasLayer
	var world := boot.get_node("World") as WorldEnvironment
	check_eq(world.environment.background_mode, Environment.BG_CANVAS, "the 3D's background is a canvas")
	check(layer != null and layer.layer <= world.environment.background_canvas_max_layer, "the art's layer in it (the board before it)")
	check(not boot.find_children("*", "", true, false).any(func(node: Node) -> bool: return node is LedBoard), "no running line over the art (the author: «аляповато»)")
	check(boot.menu.is_shown() and (boot.menu.get_node(^"Root/Title") as Label).text == Strings.of(&"MENU_TITLE"), "the menu and «ВЫСОТКА» over it")
	boot.menu.press_settings()
	check(boot.settings.is_open(), "control: the settings from the menu")
	check(is_equal_approx((boot.settings.get_node(^"Root/Dim") as ColorRect).color.a, Boot.SETTINGS_DIM), "§47.8 the art behind the settings: their dim %.2f" % Boot.SETTINGS_DIM)
	boot.settings.close()
	boot.queue_free()
	await frames(1)
	return true


func test_the_neon_flickers_only_with_its_setting() -> bool:
	var backdrop := add_node(Backdrop.new()) as Backdrop
	Settings.set_flicker(true)
	backdrop.advance(0.1)
	check(backdrop.is_flickering(), "§47.8 «мерцание неона» on: the neon flickers")
	Settings.set_flicker(false)
	backdrop.advance(0.1)
	check(not backdrop.is_flickering(), "§8н.15 off: the neon steady")
	return true


func test_the_ripple_only_with_the_screen_glitches() -> bool:
	var backdrop := add_node(Backdrop.new()) as Backdrop
	Settings.set_glitches(Settings.GLITCH_OFF)
	var seen := false
	for i in 1200:
		backdrop.advance(0.1)
		seen = seen or backdrop.is_rippling()
	check(backdrop.ripples() == 0 and not seen, "§47.8 «сбои экрана» off: no ripple in 120 s")
	Settings.set_glitches(Settings.GLITCH_FULL)
	var first := -1.0
	for i in 420:
		backdrop.advance(0.1)
		if backdrop.is_rippling() and first < 0.0:
			first = i * 0.1
	check(backdrop.ripples() >= 1 and first >= 0.0 and first <= Backdrop.RIPPLE_EVERY.y + 0.1, "on: a ripple within %.0f s (%.1f)" % [Backdrop.RIPPLE_EVERY.y, first])
	var count := backdrop.ripples()
	for i in 400:
		backdrop.advance(0.1)
	check(backdrop.ripples() - count >= 1 and backdrop.ripples() - count <= 2, "one in %.0f-%.0f s: %d in 40 s" % [Backdrop.RIPPLE_EVERY.x, Backdrop.RIPPLE_EVERY.y, backdrop.ripples() - count])
	Settings.set_glitches(Settings.GLITCH_WEAK)
	backdrop.advance(0.0)
	check_eq(float((backdrop.material as ShaderMaterial).get_shader_parameter(&"ripple_strength")), Backdrop.WEAK, "weak: a weak ripple")
	return true


## Art bible §2: the art (as the game loads it, the file the import takes) and the
## shader's own tints wear no signal: no teal, red or violet (task 57: violet nobody's,
## the ripple static), no allies' gold.
func test_the_art_wears_no_signal() -> bool:
	var image := Image.new()
	check_eq(image.load_png_from_buffer(FileAccess.get_file_as_bytes(Backdrop.ART)), OK, "control: the art read")
	var counts := {&"teal": 0, &"red": 0, &"violet": 0, &"gold": 0}
	var seen := 0
	for y in range(0, image.get_height(), 2):
		for x in range(0, image.get_width(), 2):
			var band := _signal(image.get_pixel(x, y))
			seen += 1
			if band != &"":
				counts[band] += 1
	check(seen > 400000, "control: the art scanned (%d points)" % seen)
	for band: StringName in counts:
		check_eq(counts[band], 0, "§2 no %s in the art" % band)
	var code := (Backdrop.SHADER as Shader).code
	var tints := RegEx.create_from_string("uniform vec3 (\\w+) : source_color = vec3\\(([^)]*)\\)").search_all(code)
	check(tints.size() >= 4, "control: the shader's tints (%d)" % tints.size())
	for found in tints:
		var parts := found.get_string(2).split(",")
		var tint := Color(parts[0].to_float(), parts[1].to_float(), parts[2].to_float())
		check_eq(_signal(tint), &"", "§2 the %s no signal: %s" % [found.get_string(1), tint])
	return true


## The colours test's bands (test_qa_colors.signal_of), the gold the allies'.
func _signal(color: Color) -> StringName:
	if color.h >= 0.1 and color.h <= 0.145 and color.s >= 0.6 and color.v >= 0.6:
		return &"gold"
	if color.s < 0.35 or color.v < 0.12:
		return &""
	if color.h < 0.04 or color.h > 0.96:
		return &"red"
	if color.h >= 0.42 and color.h <= 0.56:
		return &"teal"
	if color.h >= 0.68 and color.h <= 0.9:
		return &"violet"
	return &""


func test_the_art_fills_and_the_menu_fits_both_screens() -> bool:
	var boot := await _boot()
	for screen in SCREENS:
		tree.root.size = screen
		await frames(2)
		var view := Rect2(Vector2.ZERO, tree.root.get_visible_rect().size)
		var art := boot.backdrop.get_global_rect()
		check(art.grow(1.0).encloses(view), "§47.8 %s: the art fills the screen (%s)" % [screen, art])
		var menu := boot.menu.get_node(^"Root") as Control
		for node in menu.find_children("*", "Control", true, false):
			var control := node as Control
			if control.is_visible_in_tree() and (control is Label or control is Button) and not (control as Control).get_global_rect().size.is_zero_approx():
				check(view.grow(1.0).encloses(control.get_global_rect()), "%s: «%s» on the screen" % [screen, control.name])
	boot.queue_free()
	await frames(1)
	return true


## The menu in the pause's inks (§8н.3, the author: «без белого шрифта»).
func test_the_menu_wears_the_pause_s_inks() -> bool:
	var boot := await _boot()
	for button in boot.menu.buttons():
		check_eq(button.get_theme_color(&"font_color"), PauseOverlay.PAPER, "«%s» in cream" % button.text)
		check_eq((button.get_theme_stylebox(&"focus") as StyleBoxFlat).border_color, PauseOverlay.INK_HEAD, "its focus the muted ochre")
	for node in boot.menu.find_children("*", "Label", true, false):
		check((node as Label).get_theme_color(&"font_color") != UiStyle.COLOR_TEXT, "«%s» not white" % (node as Label).text.left(24))
	check(boot.menu.get_node_or_null(^"Root/Shade") != null, "a shade under the buttons")
	boot.queue_free()
	await frames(1)
	return true
