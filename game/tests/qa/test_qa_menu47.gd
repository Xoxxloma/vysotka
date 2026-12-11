## Acceptance, design.md «Запуск, меню, пауза» p. 2 with its 47.8 (3467e53c; the author: «тёмный
## киберпанк, но с неоном… всё по арт-библии», «без табло вообще»; game-developer-3's 886b9f31):
## the main menu's key art, alive.
## - No LED board in the menu.
## - The art: no teal, no red and no gold (the art bible's signals; the author: «Красного
##   нет»); violet is the ripple's alone (the shader's, not the art's).
## - «мерцание неона» off: the neon steady; on: it flickers. «сбои экрана» off: no ripple;
##   weak: the ripple at half its strength; full: whole, once in 20-40 s.
## - The same art behind the settings and the menu's question (the settings' dim not opaque).
## - All of it within 1600x900 and 1920x1080, the art covering the screen.
## - No white words in the menu and its settings (cream, the muted ochre; no signal, no gold).
## Read by game-developer-3's names: Boot.backdrop (ui/menu_backdrop.gd under the CanvasLayer
## «Backdrop»: advance(), is_flickering(), ripples(), is_rippling(), RIPPLE_EVERY, WEAK, its
## ShaderMaterial's flicker and ripple_strength), Boot.settings (SettingsScreen, its Root/Dim), the menu's Root/Title and
## Root/Shade, is_confirming(); Settings.set_flicker(), set_glitches(); the art
## res://art/ui/main_menu/keyart.png.
extends "res://tests/qa/qa_base.gd"

const COLORS := preload("res://tests/qa/test_qa_colors.gd")
const BOOT := "res://boot.tscn"
const ART := "res://art/ui/main_menu/keyart.png"
const SCREENS: Array[Vector2i] = [Vector2i(1600, 900), Vector2i(1920, 1080)]
## The art looked at this small (each cell the mean of its pixels: a colour as the eye reads
## it, not a stray pixel); a signal on more than this share of the cells is wrong.
const CELLS := Vector2i(192, 108)
const SIGNAL_SHARE := 0.002
const WHITE_SAT := 0.1
const WHITE_VALUE := 0.75

var _boot: Node
var _settings_path := ""


func _settings() -> Node:
	return tree.root.get_node_or_null(^"Settings")


## Its own meta.cfg (`scrap` in it: «Новая игра» asks) and settings.cfg (test_qa_boot19's way),
## and the boot's menu up in a headless run.
func _start_boot(scrap: int = 0) -> Node:
	MetaStore.path = qa_meta_path("menu47")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	if scrap > 0:
		MetaStore.add_scrap(scrap)
	_settings_path = "user://qa_settings_menu47_%d.cfg" % OS.get_process_id()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_settings_path))
	_settings().set(&"path", _settings_path)
	_settings().call(&"reload")
	# The flash warning seen: the menu itself up (test_qa_boot19's way).
	_settings().call(&"set_flash_seen", true)
	var node := (load(BOOT) as PackedScene).instantiate()
	var script := node.get_script() as GDScript
	script.set(&"menu_in_headless", true)
	script.set(&"leaves", false)
	tree.root.add_child(node)
	await frames(3)
	_boot = node
	return node


func _done() -> void:
	if is_instance_valid(_boot):
		var script := _boot.get_script() as GDScript
		_boot.queue_free()
		await frames(2)
		script.set(&"menu_in_headless", false)
		script.set(&"leaves", true)
	_boot = null
	_settings().set(&"path", "")
	_settings().call(&"reload")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_settings_path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.path = ""


func _backdrop() -> Node:
	return _boot.get(&"backdrop") if is_instance_valid(_boot) else null


func _shader(backdrop: Node) -> ShaderMaterial:
	return (backdrop as CanvasItem).material as ShaderMaterial if backdrop != null else null


## The words of `root` drawn white or in a signal or gold: ["«words»: colour what"].
static func _wrong_inks(root: Node) -> PackedStringArray:
	var out := PackedStringArray()
	for node in root.find_children("*", "", true, false):
		var control := node as Control
		if control == null or not control.is_visible_in_tree():
			continue
		var words := ""
		var inks: Array[Color] = []
		if control is Label:
			words = (control as Label).text
			var label := control as Label
			inks.append(label.label_settings.font_color if label.label_settings != null else label.get_theme_color(&"font_color"))
		elif control is Button:
			words = (control as Button).text
			for key: StringName in [&"font_color", &"font_focus_color", &"font_hover_color"]:
				inks.append(control.get_theme_color(key))
		if words.strip_edges().is_empty():
			continue
		for ink in inks:
			var what := ""
			if ink.s < WHITE_SAT and ink.v > WHITE_VALUE:
				what = "white"
			elif COLORS.signal_of(ink) in [COLORS.RED, COLORS.TEAL, COLORS.VIOLET, COLORS.GOLD]:
				what = String(COLORS.signal_of(ink))
			if not what.is_empty():
				out.append("«%s»: %s %s" % [words.left(24), ink.to_html(false), what])
				break
	return out


## 1: the art, looked at as the eye reads it - no teal, no red, no gold; no LED board in the menu.
func test_the_art_wears_no_signal_and_no_board() -> bool:
	var image := (load(ART) as Texture2D).get_image()
	check(image != null and image.get_size() == Vector2i(1920, 1080), "control: the key art 1920x1080: %s" % [image.get_size() if image != null else "none"])
	if image != null:
		image.decompress()
		image.convert(Image.FORMAT_RGB8)
		image.resize(CELLS.x, CELLS.y, Image.INTERPOLATE_BILINEAR)
		var counts := {COLORS.RED: 0, COLORS.TEAL: 0, COLORS.GOLD: 0}
		for y in CELLS.y:
			for x in CELLS.x:
				var cell := COLORS.signal_of(image.get_pixel(x, y))
				if counts.has(cell):
					counts[cell] += 1
		var cells := float(CELLS.x * CELLS.y)
		for colour: StringName in counts:
			check(float(counts[colour]) / cells <= SIGNAL_SHARE, "47.8 (the art bible) the key art no %s: %d of %d cells" % [colour, counts[colour], int(cells)])
	await _start_boot()
	var backdrop := _backdrop()
	var shader := _shader(backdrop)
	check(backdrop != null and (backdrop as CanvasItem).is_visible_in_tree() and shader != null, "control: Boot.backdrop with its shader")
	var boards := _boot.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is LedBoard)
	check(boards.is_empty(), "47.8 (the author: «без табло вообще») no LED board in the menu: %s" % [boards])
	await _done()
	return true


## 2: «мерцание неона» off - steady, on - flickering; «сбои экрана» off - no ripple in 45 s,
## weak - one in 45 s at WEAK, full - whole.
func test_the_settings_hold_the_flicker_and_the_ripple() -> bool:
	await _start_boot()
	var backdrop := _backdrop()
	var shader := _shader(backdrop)
	check(backdrop != null and shader != null, "control: the backdrop")
	if backdrop == null or shader == null:
		await _done()
		return true
	var settings := _settings()
	for on: bool in [false, true]:
		settings.call(&"set_flicker", on)
		backdrop.call(&"advance", 0.1)
		check_eq(bool(backdrop.call(&"is_flickering")), on, "§4, 47.8 «мерцание неона» %s: the neon %s" % ["on" if on else "off", "flickers" if on else "steady"])
		check_eq(float(shader.get_shader_parameter(&"flicker")) > 0.5, on, "47.8 the shader's flicker by «мерцание неона» %s" % ["on" if on else "off"])
	var consts := (backdrop.get_script() as Script).get_script_constant_map()
	var every: Vector2 = consts.get("RIPPLE_EVERY", Vector2(20.0, 40.0))
	var weak := float(consts.get("WEAK", 0.5))
	check(consts.has("RIPPLE_EVERY") and consts.has("WEAK"), "control: the backdrop's RIPPLE_EVERY and WEAK")
	for row: Array in [[Settings.GLITCH_OFF, "off", 0.0], [Settings.GLITCH_WEAK, "weak", weak], [Settings.GLITCH_FULL, "full", 1.0]]:
		settings.call(&"set_glitches", int(row[0]))
		var before := int(backdrop.call(&"ripples"))
		var strongest := 0.0
		var seen := false
		var spent := 0.0
		while spent < every.y + 5.0:
			backdrop.call(&"advance", 0.05)
			spent += 0.05
			if bool(backdrop.call(&"is_rippling")):
				seen = true
				strongest = maxf(strongest, float(shader.get_shader_parameter(&"ripple_strength")))
		var began := int(backdrop.call(&"ripples")) - before
		if row[0] == Settings.GLITCH_OFF:
			check(began == 0 and not seen, "§4, 47.8 «сбои экрана» off: no ripple in %.0f s (%d begun)" % [spent, began])
		else:
			check(began >= 1 and seen, "47.8 «сбои экрана» %s: a ripple within %.0f s (%d)" % [row[1], spent, began])
			check_near(strongest, float(row[2]), "§4, 47.8 «сбои экрана» %s: the ripple's strength" % row[1], 0.001)
	await _done()
	return true


## 3: the same art behind the settings and the menu's question - the backdrop shown, the
## settings' dim see-through; the words of the menu, its question and its settings no white,
## no signal, no gold; the title cream.
func test_the_art_behind_the_settings_and_the_question() -> bool:
	await _start_boot(10)
	var backdrop := _backdrop()
	var menu: Node = _boot.get(&"menu")
	check(backdrop != null and menu != null, "control: the menu and its backdrop")
	if backdrop == null or menu == null:
		await _done()
		return true
	var wrong := _wrong_inks(menu)
	check(wrong.is_empty(), "47.8 the menu: no white, signal or gold words: %s" % [wrong])
	var title := menu.get_node_or_null(^"Root/Title") as Label
	check(title != null and title.is_visible_in_tree() and title.text.to_upper().contains("ВЫСОТКА"), "47.8 the menu's title «ВЫСОТКА»: %s" % [title.text if title != null else "none"])
	# The settings over the art.
	await click(menu.find_child("Settings", true, false) as Button)
	await frames(3)
	var settings := _boot.get(&"settings") as SettingsScreen
	check(settings != null and settings.is_open(), "control: the settings open from the menu")
	if settings != null:
		var dim := settings.find_child("Dim", true, false) as ColorRect
		check(dim != null and dim.color.a < 0.9, "47.8 the settings' dim see-through, the art behind it: alpha %.2f" % [dim.color.a if dim != null else -1.0])
		check((backdrop as CanvasItem).is_visible_in_tree(), "47.8 the same art behind the settings")
		wrong = _wrong_inks(settings)
		check(wrong.is_empty(), "47.8 the menu's settings: no white, signal or gold words: %s" % [wrong])
		settings.close()
		await frames(3)
	# The question of a new game over the art.
	await click(menu.find_child("NewGame", true, false) as Button)
	await frames(3)
	check(bool(menu.call(&"is_confirming")), "control: «Новая игра» asks")
	check((backdrop as CanvasItem).is_visible_in_tree(), "47.8 the same art behind the menu's question")
	wrong = _wrong_inks(menu)
	check(wrong.is_empty(), "47.8 the question: no white, signal or gold words: %s" % [wrong])
	await _done()
	return true


## 4: at 1600x900 and 1920x1080 the art covers the screen; the title and the buttons on it.
func test_the_menu_fits_both_screens() -> bool:
	await _start_boot()
	var backdrop := _backdrop() as Control
	var menu: Node = _boot.get(&"menu")
	var before := tree.root.size
	for screen in SCREENS:
		tree.root.size = screen
		await frames(3)
		# The interface's own rect (the project's stretch keeps its base size whatever the window).
		var view := tree.root.get_visible_rect()
		if backdrop != null:
			check(backdrop.get_global_rect().grow(1.0).encloses(view), "47.8 %s: the art covers the screen: %s" % [screen, backdrop.get_global_rect()])
		var out: Array[String] = []
		for name: String in ["Title", "Continue", "NewGame", "Settings", "Quit"]:
			var control := menu.find_child(name, true, false) as Control if menu != null else null
			if control != null and control.is_visible_in_tree() and not view.encloses(control.get_global_rect()):
				out.append("%s %s" % [name, control.get_global_rect()])
		check(out.is_empty(), "47.8 %s: the title and the buttons on the screen: %s" % [screen, out])
	tree.root.size = before
	await _done()
	return true
