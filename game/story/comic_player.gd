## The author's plan 26, А2 (7 December): a breakthrough as a comic - a
## ComicBook played over the game (StoryDirector, instead of task 19's scene
## when story/comics is 1). Its glitch first (DeathNoise: the victory's frame
## breaking up), then out of its fade colour: the page's panels one by one, the
## camera showing the panel coming big and moving over it (ComicBook.view_of),
## gliding GLIDE_SEC from the panel before; the ones before stay on the page,
## dimmed to DIM (the eye on the panel coming: a panel of two columns is seen
## with its neighbour - the page is wider than it); at a page's end with a hold,
## back on the whole page, all of it bright again; a page after it out of a
## short dark. Its lines a subtitle at the bottom or a caption on the panel; a
## panel's sound as it shows, the comic's ambience under it all (a missing file:
## silence, its name in missing_sounds). A panel without its picture is a grey
## stand-in with its words. Black bars above and below as the scenes'; the game
## stands (the tree paused, the comic's nodes always on), its world hidden
## (camera_on). Skipped by holding E, Esc or the gamepad's Y, Start or B
## Cutscene.HOLD_SEC, the ring by «удерживай E — пропустить»; it always ends
## dark (black).
class_name ComicPlayer
extends CanvasLayer

signal finished(skipped: bool)
## The comic's page is on the screen (past its glitch): the game's world may go.
signal camera_on

const GROUP := &"comics"
## The page laid out in these units (a 1920 x 1080 screen less the bars),
## scaled to the screen as it is.
const PAGE := Vector2(1920.0, 1080.0 * (1.0 - 2.0 * Cutscene.BAR))
## The room between panels and round the page (PAGE's units), a panel's frame.
const GUTTER := 14.0
const BORDER := 4.0
const APPEAR_SEC := 0.35
## The page's other panels while one is coming (their brightness).
const DIM := 0.4
const GLIDE_SEC := 0.5
const PAGE_FADE := 0.3
## Skipped by these held (the gamepad's Y - interact, Start - pause, B - ui_cancel).
const SKIP_ACTIONS: Array[StringName] = [&"interact", &"pause", &"ui_cancel"]
## No signal colour: the page dark, the frames white-grey, the stand-ins grey.
const PAPER := Color(0.05, 0.052, 0.06)
const FRAME := Color(0.82, 0.83, 0.85)
const STUB := Color(0.3, 0.31, 0.33)
const STUB_TEXT := Color(0.88, 0.89, 0.91)
## The stand-in's words on the screen (px of a 1920 x 1080 one) at the camera's
## nearest on their panel: the largest of these that fits what it sees there.
const STUB_FONT := Vector2i(22, 46)
## Their box that much (of its smaller side) inside what the camera sees; off a
## caption's middle by that (PAGE's units).
const STUB_PAD := 0.08
## The stand-in's words that far (PAGE's units) off a caption's box.
const CAPTION_CLEAR := 26.0
## Task 49.3 (the lead): a caption lies over the picture, a light one too - the
## pause's dark see-through plate with its ochre rule, its words cream
## (PauseOverlay); wrapped by words to CAPTION_WIDTH of its panel at most, its
## lines evened; CAPTION_PAD round its words.
const CAPTION_BACK := Color(UiStyle.COLOR_PANEL, 0.86)
const CAPTION_RULE := Color(Palette.UI_HEAD, 0.7)
const CAPTION_TEXT := PauseOverlay.PAPER
const CAPTION_WIDTH := 0.86
const CAPTION_PAD := 14.0
## A caption kept that far inside what the camera sees of its panel all the
## while it shows (caption_room: the views met at CAPTION_SAMPLES moments).
const CAPTION_INSET := 10.0
const CAPTION_SAMPLES := 16
## A caption's words on the screen (px of a 1920 x 1080 one) at the camera's
## nearest on its panel, a little larger than a subtitle: smaller on the page the nearer
## the camera comes (CAPTION_FONT_MIN on the page at least).
const CAPTION_FONT := 34
const CAPTION_FONT_MIN := 12
const SUBTITLE_FONT := 30

var book: ComicBook
var skipped: bool = false
## The page and its panel showing now (-1: none yet).
var page_index: int = -1
var panel_index: int = -1
## What the camera sees now (PAGE's units).
var view: Rect2 = Rect2(Vector2.ZERO, PAGE)
var subtitle: Label
var skip_label: Label
var ring: Control
var dark: ColorRect
var backdrop: ColorRect
var noise: DeathNoise
## The page's area between the bars, and the page in it the camera moves.
var page_area: Control
var sheet: Control
## The sounds named by the comic but missing (silence instead).
var missing_sounds: PackedStringArray = PackedStringArray()
var _running: bool = false
var _held: float = 0.0
var _gamepad: bool = false
var _was_paused: bool = false
var _segments: Array[Dictionary] = []
var _segment: int = 0
var _t: float = 0.0
## Seconds since the first panel came (clock()); -1 before it.
var _clock: float = -1.0
var _panels: Array[Control] = []
var _captions: Array[Array] = []
var _glide_from: Rect2 = Rect2(Vector2.ZERO, PAGE)
var _page_built: bool = false
var _dark_from: float = 1.0
var _dark_to: float = 1.0
var _dark_sec: float = 0.0
var _dark_t: float = 0.0
var _sound: AudioStreamPlayer
var _ambience: AudioStreamPlayer
## Task 49.P2: a film's view (FILM), null for pages.
var film_view: Control
const FILM := preload("res://story/comic_film.gd")


func _ready() -> void:
	layer = Cutscene.LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group(GROUP)
	# As a scene of the story (QA's: is_running() of the group cutscenes).
	add_to_group(Cutscene.GROUP)
	backdrop = ColorRect.new()
	backdrop.name = "Paper"
	backdrop.color = PAPER
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.visible = false
	add_child(backdrop)
	page_area = Control.new()
	page_area.name = "Page"
	page_area.anchor_right = 1.0
	page_area.anchor_top = Cutscene.BAR
	page_area.anchor_bottom = 1.0 - Cutscene.BAR
	page_area.clip_contents = true
	page_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(page_area)
	sheet = Control.new()
	sheet.name = "Sheet"
	sheet.size = PAGE
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page_area.add_child(sheet)
	for top: bool in [true, false]:
		var bar := ColorRect.new()
		bar.name = "BarTop" if top else "BarBottom"
		bar.color = Color.BLACK
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.anchor_right = 1.0
		bar.anchor_top = 0.0 if top else 1.0 - Cutscene.BAR
		bar.anchor_bottom = Cutscene.BAR if top else 1.0
		add_child(bar)
	dark = ColorRect.new()
	dark.name = "Dark"
	dark.color = Color(0.0, 0.0, 0.0, 0.0)
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dark)
	subtitle = Label.new()
	subtitle.name = "Subtitle"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.anchor_left = 0.1
	subtitle.anchor_right = 0.9
	subtitle.anchor_top = 1.0 - Cutscene.BAR - 0.08
	subtitle.anchor_bottom = 1.0 - Cutscene.BAR - 0.01
	subtitle.add_theme_font_size_override(&"font_size", SUBTITLE_FONT)
	subtitle.add_theme_color_override(&"font_outline_color", Color.BLACK)
	subtitle.add_theme_constant_override(&"outline_size", 8)
	add_child(subtitle)
	skip_label = Label.new()
	skip_label.name = "Skip"
	skip_label.anchor_left = 0.6
	skip_label.anchor_right = 0.96
	skip_label.anchor_top = 1.0 - Cutscene.BAR * 0.75
	skip_label.anchor_bottom = 1.0 - Cutscene.BAR * 0.2
	skip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	skip_label.add_theme_font_size_override(&"font_size", 20)
	skip_label.add_theme_color_override(&"font_color", Color(0.75, 0.77, 0.8))
	add_child(skip_label)
	ring = Control.new()
	ring.name = "Ring"
	ring.custom_minimum_size = Vector2(28, 28)
	ring.anchor_left = 0.975
	ring.anchor_right = 0.975
	ring.anchor_top = 1.0 - Cutscene.BAR * 0.62
	ring.anchor_bottom = 1.0 - Cutscene.BAR * 0.62
	ring.draw.connect(_draw_ring)
	add_child(ring)
	noise = DeathNoise.new()
	add_child(noise)
	_sound = AudioStreamPlayer.new()
	_sound.name = "Sound"
	_sound.bus = _bus(AudioBuses.SFX)
	add_child(_sound)
	_ambience = AudioStreamPlayer.new()
	_ambience.name = "Ambience"
	_ambience.bus = _bus(AudioBuses.AMBIENCE)
	_ambience.finished.connect(func() -> void:
		if _running and _ambience.stream != null:
			_ambience.play())
	add_child(_ambience)
	_refresh_skip()
	page_area.resized.connect(_place_sheet)


func is_running() -> bool:
	return _running


## Task 49: the comic's own time - seconds since its first panel came (its
## glitch and cover before it not counted), -1 before it; a comic's own track
## (MusicDirector.COMIC_TRACKS) plays by it.
func clock() -> float:
	return _clock


## How far the hold to skip has come (0..1).
func hold_share() -> float:
	return clampf(_held / Cutscene.HOLD_SEC, 0.0, 1.0)


## The screen covered in `colour` at once (before play(): the roof's white
## flood ends under it).
func cover(colour: Color) -> void:
	dark.color = Color(colour.r, colour.g, colour.b, 1.0)


## The panels of the page showing now (their nodes, in order).
func page_panels() -> Array[Control]:
	return _panels


## How many of the page's panels are out (showing or shown).
func panels_out() -> int:
	var count := 0
	for panel in _panels:
		if panel.visible:
			count += 1
	return count


## Plays `comic`; returns when it is done or skipped (finished too), dark.
func play(comic: ComicBook) -> void:
	book = comic
	skipped = false
	_running = true
	_was_paused = get_tree().paused
	get_tree().paused = true
	_segments = _timeline(comic)
	_segment = 0
	_t = 0.0
	_clock = -1.0
	if comic.glitch:
		# The game's own frame breaks up (the noise over it), then dark.
		noise.rect.visible = true
		await noise.play()
		dark.color = Color(0.0, 0.0, 0.0, 1.0)
		noise.rect.visible = false
	else:
		cover(comic.fade_color)
	if not skipped and is_inside_tree():
		if comic.film.is_empty():
			_build_page(0)
			backdrop.visible = true
		else:
			_film_on(comic)
		camera_on.emit()
		_fade(0.0, comic.fade_in)
		_play_file(_ambience, comic.ambience)
		_clock = 0.0
		if not _segments.is_empty():
			_enter(_segments[0])
		while _running and not skipped and is_inside_tree():
			await get_tree().process_frame
			if not is_inside_tree():
				return
			advance(get_process_delta_time())
	_end()


## The comic's time on by `delta` (its _process's; a test may call it).
func advance(delta: float) -> void:
	if not _running or skipped:
		return
	_fade_step(delta)
	_t += delta
	if _clock >= 0.0:
		_clock += delta
	while _segment < _segments.size():
		var segment := _segments[_segment]
		var sec := float(segment["sec"])
		_apply(segment, minf(_t, sec))
		if _t < sec:
			return
		_t -= sec
		_segment += 1
		if _segment < _segments.size():
			_enter(_segments[_segment])
	_running = false


## Task 49.P2: a film's steps - each panel full screen from its cut to the next
## (the film's `cuts`, the last to its `end`), its page and place kept (the music's
## marks by them); the fade out at the end.
static func _film_timeline(comic: ComicBook) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var cuts: Array = comic.film.get("cuts", [])
	var end := float(comic.film.get("end", 0.0))
	var number := 0
	for page_number in comic.pages.size():
		var panels: Array = comic.pages[page_number]["panels"]
		for panel_number in panels.size():
			var at := float(cuts[number]) if number < cuts.size() else end
			var next := float(cuts[number + 1]) if number + 1 < cuts.size() else end
			out.append({"kind": &"film", "page": page_number, "panel": panel_number, "index": number, "sec": maxf(next - at, 0.0)})
			number += 1
	out.append({"kind": &"out", "sec": comic.fade_out})
	return out


## Task 49.P2: the film's view over the paper, under the dark; no bars, no page.
func _film_on(comic: ComicBook) -> void:
	if film_view == null:
		film_view = FILM.new()
		add_child(film_view)
		move_child(film_view, dark.get_index())
	film_view.call(&"setup", comic)
	page_area.visible = false
	for bar in [get_node_or_null(^"BarTop"), get_node_or_null(^"BarBottom")]:
		if bar != null:
			(bar as CanvasItem).visible = false


## The comic's steps: each panel (its page, its seconds), a page's hold, the dark
## between pages, the fade out at the end.
static func _timeline(comic: ComicBook) -> Array[Dictionary]:
	if not comic.film.is_empty():
		return _film_timeline(comic)
	var out: Array[Dictionary] = []
	for page_number in comic.pages.size():
		var page: Dictionary = comic.pages[page_number]
		if page_number > 0:
			out.append({"kind": &"page", "page": page_number, "sec": PAGE_FADE * 2.0})
		var panels: Array = page["panels"]
		for panel_number in panels.size():
			out.append({"kind": &"panel", "page": page_number, "panel": panel_number, "sec": float(panels[panel_number]["sec"])})
		if float(page["hold"]) > 0.0:
			out.append({"kind": &"hold", "page": page_number, "sec": float(page["hold"])})
	out.append({"kind": &"out", "sec": comic.fade_out})
	return out


func _enter(segment: Dictionary) -> void:
	_glide_from = view
	match StringName(segment["kind"]):
		&"film":
			page_index = int(segment["page"])
			panel_index = int(segment["panel"])
			film_view.call(&"cut", int(segment["index"]))
		&"panel":
			panel_index = int(segment["panel"])
			var panel := _panel_data()
			_play_file(_sound, str(panel["sound"]))
		&"page":
			_page_built = false
			subtitle.text = ""
		&"out":
			subtitle.text = ""
			dark.color = Color(0.0, 0.0, 0.0, dark.color.a)
			_fade(1.0, float(segment["sec"]))


func _apply(segment: Dictionary, t: float) -> void:
	match StringName(segment["kind"]):
		&"film":
			film_view.call(&"show_at", t, float(segment["sec"]))
		&"panel":
			var panel := _panel_data()
			var node := _panels[panel_index]
			node.visible = true
			var appear := clampf(t / APPEAR_SEC, 0.0, 1.0)
			node.modulate = Color(1.0, 1.0, 1.0, appear)
			_light_others(lerpf(1.0, DIM, appear), false)
			var target := ComicBook.view_of(panel["camera"], t, float(segment["sec"]), node.get_rect(), PAGE.x / PAGE.y)
			_set_view(_glide(target, t, GLIDE_SEC))
			_show_lines(panel, t)
		&"hold":
			_set_view(_glide(Rect2(Vector2.ZERO, PAGE), t, GLIDE_SEC + 0.2))
			_light_others(lerpf(DIM, 1.0, clampf(t / (GLIDE_SEC + 0.2), 0.0, 1.0)), true)
			subtitle.text = ""
		&"page":
			# Into the dark, the next page laid in it, out of it.
			if t < PAGE_FADE:
				dark.color.a = t / PAGE_FADE
			else:
				if not _page_built:
					_build_page(int(segment["page"]))
					_glide_from = view
				dark.color.a = 1.0 - clampf((t - PAGE_FADE) / PAGE_FADE, 0.0, 1.0)


## The page's panels but the coming one at `level` of their brightness - never
## brighter than they are (`up` false: dimming) or never darker (`up`: the hold).
func _light_others(level: float, up: bool) -> void:
	for index in _panels.size():
		if index == panel_index and not up:
			continue
		var node := _panels[index]
		var now := node.modulate.r
		var v := maxf(now, level) if up else minf(now, level)
		node.modulate = Color(v, v, v, node.modulate.a)


func _glide(target: Rect2, t: float, sec: float) -> Rect2:
	var w := smoothstep(0.0, 1.0, clampf(t / sec, 0.0, 1.0))
	return Rect2(_glide_from.position.lerp(target.position, w), _glide_from.size.lerp(target.size, w))


func _panel_data() -> Dictionary:
	return (book.pages[page_index]["panels"] as Array)[panel_index]


## The panel's lines at `t` into it: the subtitle the last one begun and not
## over; the captions on it from their moment on.
func _show_lines(panel: Dictionary, t: float) -> void:
	var text := ""
	var lines: Array = panel["lines"]
	for index in lines.size():
		var line: Dictionary = lines[index]
		var at := float(line["at"])
		if StringName(line["as"]) == ComicBook.AS_CAPTION:
			var caption: Control = _captions[panel_index][index]
			if caption != null:
				caption.visible = t >= at
		elif t >= at and t < at + float(line["sec"]):
			text = ComicBook.text_of(str(line["key"]))
	subtitle.text = text


## The camera on `rect` of the page: the page scaled so it fills the area.
func _set_view(rect: Rect2) -> void:
	view = rect
	_place_sheet()


func _place_sheet() -> void:
	if sheet == null:
		return
	var area := page_area.size if page_area.size.x > 0.0 else get_viewport().get_visible_rect().size * Vector2(1.0, 1.0 - 2.0 * Cutscene.BAR)
	var fit := minf(area.x / PAGE.x, area.y / PAGE.y)
	var offset := (area - PAGE * fit) * 0.5
	var zoom := PAGE.x / maxf(view.size.x, 1.0)
	sheet.scale = Vector2.ONE * zoom * fit
	sheet.position = offset - view.position * zoom * fit


## Lays page `number`'s panels on the sheet, hidden till their turn.
func _build_page(number: int) -> void:
	for panel in _panels:
		panel.queue_free()
	_panels.clear()
	_captions.clear()
	page_index = number
	panel_index = -1
	_page_built = true
	var panels: Array = book.pages[number]["panels"]
	for index in panels.size():
		var data: Dictionary = panels[index]
		var slot: Rect2 = data["slot"]
		var rect := Rect2(slot.position * PAGE, slot.size * PAGE).grow(-GUTTER * 0.5)
		rect = rect.intersection(Rect2(Vector2.ZERO, PAGE).grow(-GUTTER * 0.5))
		var node := _panel_node(data, rect, index)
		sheet.add_child(node)
		_place_captions(node, data, _captions[index])
		_fit_stub(node, data)
		_panels.append(node)
	view = Rect2(Vector2.ZERO, PAGE)
	_glide_from = view
	_set_view(view)


func _panel_node(data: Dictionary, rect: Rect2, index: int) -> Control:
	var node := Control.new()
	node.name = "Panel%d" % (index + 1)
	node.position = rect.position
	node.size = rect.size
	node.visible = false
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame := ColorRect.new()
	frame.name = "Frame"
	frame.color = FRAME
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.add_child(frame)
	var inner := Control.new()
	inner.name = "Inner"
	inner.position = Vector2.ONE * BORDER
	inner.size = rect.size - Vector2.ONE * BORDER * 2.0
	inner.clip_contents = true
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.add_child(inner)
	var image := str(data["image"])
	var texture: Texture2D = null
	if not image.is_empty() and ResourceLoader.exists(image):
		texture = load(image) as Texture2D
	if texture != null:
		var picture := TextureRect.new()
		picture.name = "Picture"
		picture.texture = texture
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		picture.size = inner.size
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(picture)
	else:
		var stub := ColorRect.new()
		stub.name = "Stub"
		stub.color = STUB
		stub.size = inner.size
		stub.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(stub)
		# Its words: placed and sized by _fit_stub once on the sheet.
		var words := Label.new()
		words.name = "StubText"
		words.text = str(data["stub"])
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		words.add_theme_color_override(&"font_color", STUB_TEXT)
		words.mouse_filter = Control.MOUSE_FILTER_IGNORE
		words.size = inner.size
		inner.add_child(words)
	var captions: Array = []
	for line: Dictionary in data["lines"]:
		var caption := _caption(line, inner) if StringName(line["as"]) == ComicBook.AS_CAPTION else null
		if caption != null and captions.any(func(other: Variant) -> bool: return other != null):
			caption.name = "Caption%d" % (captions.size() + 1)
		captions.append(caption)
	_captions.append(captions)
	return node


## The stand-in's words of `node` (on the sheet) in what the camera sees of its
## panel at its nearest - a push's and a snap's end, a pull's start, a pan's
## middle (it passes over them), a still's whole - above or below its caption,
## as large as fits there (STUB_FONT on the screen at that nearness): no move of
## the camera cuts them.
func _fit_stub(node: Control, data: Dictionary) -> void:
	var words := node.find_child("StubText", true, false) as Label
	if words == null:
		return
	var inner := words.get_parent() as Control
	var box := stub_box(node, data, inner)
	var zoom := PAGE.x / maxf(_nearest_view(node, data).size.x, 1.0)
	var font := words.get_theme_font(&"font")
	var size := maxi(roundi(STUB_FONT.x / zoom), 8)
	var px := STUB_FONT.y
	while px >= STUB_FONT.x:
		size = maxi(roundi(px / zoom), 8)
		if font == null or font.get_multiline_string_size(words.text, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, size).y <= box.size.y:
			break
		px -= 2
	words.add_theme_font_size_override(&"font_size", size)
	words.position = box.position
	words.size = box.size


## What the camera sees of `node`'s panel at its nearest (the sheet's units).
func _nearest_view(node: Control, data: Dictionary) -> Rect2:
	var camera: Dictionary = data["camera"]
	var sec := float(data["sec"])
	var at := 0.0
	match StringName(camera["move"]):
		ComicBook.MOVE_PUSH:
			at = sec
		ComicBook.MOVE_SNAP:
			# Its push's end, before the shake.
			at = ComicBook.SNAP_SEC - 0.001
		ComicBook.MOVE_PAN:
			at = sec * 0.5
	return ComicBook.view_of(camera, at, sec, node.get_rect(), PAGE.x / PAGE.y)


## The box for the stand-in's words in `inner`'s units: what is seen at the
## nearest (_nearest_view) within the panel, STUB_PAD inside, the side of it
## away from a caption.
func stub_box(node: Control, data: Dictionary, inner: Control) -> Rect2:
	var seen := _nearest_view(node, data)
	var box := Rect2(seen.position - node.position - inner.position, seen.size).intersection(Rect2(Vector2.ZERO, inner.size))
	box = box.grow(-minf(box.size.x, box.size.y) * STUB_PAD)
	for caption in _caption_boxes(inner):
		var below := Rect2(box.position.x, maxf(box.position.y, caption.end.y + CAPTION_CLEAR), box.size.x, 0.0)
		below.size.y = box.end.y - below.position.y
		var above := Rect2(box.position.x, box.position.y, box.size.x, minf(box.end.y, caption.position.y - CAPTION_CLEAR) - box.position.y)
		var side := below if below.size.y >= above.size.y else above
		if side.size.y >= box.size.y * 0.3:
			box = side
	return box


## A caption's box on `inner` (hidden; laid by _place_captions once on the sheet).
func _caption(line: Dictionary, inner: Control) -> Control:
	var box := PanelContainer.new()
	box.name = "Caption"
	var style := UiStyle.panel_box(CAPTION_RULE, CAPTION_BACK, 2)
	style.set_content_margin_all(CAPTION_PAD)
	box.add_theme_stylebox_override(&"panel", style)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var words := Label.new()
	words.name = "Words"
	words.text = ComicBook.text_of(str(line["key"]))
	words.add_theme_font_size_override(&"font_size", CAPTION_FONT)
	words.add_theme_color_override(&"font_color", CAPTION_TEXT)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(words)
	box.visible = false
	inner.add_child(box)
	return box


## Lays `node`'s captions (`boxes`, the panel's lines' order; null a subtitle's):
## each wrapped by words to CAPTION_WIDTH of the panel and to its room at most
## (caption_room: what the camera sees all the while it shows), its lines evened,
## its middle at its point, the whole of it kept in the room - no move of the
## camera cuts it.
func _place_captions(node: Control, data: Dictionary, boxes: Array) -> void:
	var inner := node.get_node(^"Inner") as Control
	var lines: Array = data["lines"]
	var font_size := maxi(roundi(CAPTION_FONT * _nearest_view(node, data).size.x / PAGE.x), CAPTION_FONT_MIN)
	var laid: Array[Rect2] = []
	for index in mini(lines.size(), boxes.size()):
		var box := boxes[index] as Control
		if box == null:
			continue
		var line: Dictionary = lines[index]
		var room := caption_room(node, data, line, inner)
		var words := box.get_node(^"Words") as Label
		words.add_theme_font_size_override(&"font_size", font_size)
		var one_line := words.get_theme_font(&"font").get_string_size(words.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var widest := minf(inner.size.x * CAPTION_WIDTH, room.size.x) - CAPTION_PAD * 2.0
		if one_line > widest:
			var count := ceili(one_line / widest)
			words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			words.custom_minimum_size.x = minf(widest, one_line / count + font_size * 2.0)
			words.size = Vector2(words.custom_minimum_size.x, words.size.y)
			if words.get_line_count() > count:
				words.custom_minimum_size.x = widest
		box.reset_size()
		var size := box.get_combined_minimum_size()
		box.size = size
		var centre: Vector2 = (line["where"] as Vector2) * inner.size
		box.position = (centre - size * 0.5).clamp(room.position, (room.end - size).max(room.position))
		box.position = _off_laid(box.get_rect(), laid, room)
		laid.append(box.get_rect())


## `rect`'s place off the panel's captions `laid` before it: as it is when it meets
## none, else under the one it meets or over it, whichever stays in `room`.
func _off_laid(rect: Rect2, laid: Array[Rect2], room: Rect2) -> Vector2:
	for other in laid:
		if not other.intersects(rect):
			continue
		var under := Vector2(rect.position.x, other.end.y + CAPTION_PAD)
		var over := Vector2(rect.position.x, other.position.y - CAPTION_PAD - rect.size.y)
		if under.y + rect.size.y <= room.end.y:
			rect.position = under
		elif over.y >= room.position.y:
			rect.position = over
	return rect.position


## What the camera sees of `node`'s panel all the while `line` shows - from its
## moment to the panel's end, the views met at CAPTION_SAMPLES moments (a snap's
## shake off them too) - in `inner`'s units, CAPTION_INSET inside: a caption's room.
func caption_room(node: Control, data: Dictionary, line: Dictionary, inner: Control) -> Rect2:
	var camera: Dictionary = data["camera"]
	var sec := float(data["sec"])
	var at := clampf(float(line["at"]), 0.0, sec)
	var offset := node.position + inner.position
	var room := Rect2(offset, inner.size)
	var smallest := Vector2(INF, INF)
	for step in CAPTION_SAMPLES + 1:
		var seen := ComicBook.view_of(camera, lerpf(at, sec, float(step) / CAPTION_SAMPLES), sec, node.get_rect(), PAGE.x / PAGE.y)
		room = room.intersection(seen)
		smallest = smallest.min(seen.size)
	var inset := CAPTION_INSET
	if StringName(camera["move"]) == ComicBook.MOVE_SNAP:
		inset += ComicBook.SHAKE * maxf(smallest.x, smallest.y)
	return Rect2(room.position - offset, room.size).grow(-inset)


## The captions' boxes on `inner` (laid).
func _caption_boxes(inner: Control) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for child in inner.get_children():
		if child is PanelContainer and String(child.name).begins_with("Caption"):
			out.append((child as Control).get_rect())
	return out

func _fade(to: float, sec: float) -> void:
	_dark_from = dark.color.a
	_dark_to = to
	_dark_sec = sec
	_dark_t = 0.0
	if sec <= 0.0:
		dark.color.a = to


func _fade_step(delta: float) -> void:
	if _dark_sec <= 0.0 or _dark_t >= _dark_sec:
		return
	_dark_t = minf(_dark_t + delta, _dark_sec)
	dark.color.a = lerpf(_dark_from, _dark_to, _dark_t / _dark_sec)


func _end() -> void:
	_running = false
	dark.color = Color(0.0, 0.0, 0.0, 1.0)
	subtitle.text = ""
	_sound.stop()
	if film_view != null:
		film_view.call(&"stop")
	_ambience.stop()
	if is_inside_tree():
		get_tree().paused = _was_paused
	finished.emit(skipped)


func _play_file(player: AudioStreamPlayer, path: String) -> void:
	if path.is_empty():
		return
	var stream: AudioStream = load(path) as AudioStream if ResourceLoader.exists(path) else null
	if stream == null:
		if not missing_sounds.has(path):
			missing_sounds.append(path)
		return
	player.stream = stream
	player.play()


static func _bus(bus: StringName) -> StringName:
	return bus if AudioServer.get_bus_index(bus) >= 0 else &"Master"


func _process(delta: float) -> void:
	if not _running:
		_held = 0.0
		return
	var holding := false
	for action in SKIP_ACTIONS:
		holding = holding or Input.is_action_pressed(action)
	_held = _held + delta if holding else 0.0
	if _held >= Cutscene.HOLD_SEC:
		skipped = true
	ring.queue_redraw()


func _input(event: InputEvent) -> void:
	var pad := event is InputEventJoypadButton or event is InputEventJoypadMotion
	if pad != _gamepad and (pad or event is InputEventKey or event is InputEventMouseButton):
		_gamepad = pad
		_refresh_skip()
	if not _running:
		return
	for action in SKIP_ACTIONS:
		if event.is_action(action):
			# The hold is the comic's: no pause, no talk, no menu under it.
			get_viewport().set_input_as_handled()
			return


func _refresh_skip() -> void:
	var text := String(TranslationServer.translate(Cutscene.SKIP_KEY))
	if text == Cutscene.SKIP_KEY or text.is_empty():
		text = Cutscene.SKIP_TEXT
	skip_label.text = Settings.hint(text, _gamepad)


func _draw_ring() -> void:
	var centre := ring.size * 0.5
	ring.draw_arc(centre, 11.0, 0.0, TAU, 32, Color(1, 1, 1, 0.25), 2.0)
	if _held > 0.0:
		ring.draw_arc(centre, 11.0, -PI * 0.5, -PI * 0.5 + TAU * hold_share(), 32, Color(0.9, 0.92, 0.95), 3.0)
