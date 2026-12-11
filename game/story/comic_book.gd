## The author's plan 26, А2 (7 December): a breakthrough's comic as data -
## res://story/comics/<id>.json (scriptwriter's, by docs/features/comics/
## storyboards.md), its texts keys of the strings table (as Dialogues' talks).
## ComicPlayer plays it instead of the scene of task 19 (StoryDirector, the knob
## story/comics). The format (fields the loader does not know are passed over):
## - the comic: id (the scene's: BeforeTheJob.ID, BreakthroughScenes' JOB, VAN,
##   TIME, WakeScene.WAKE_ID, &"stay"), glitch (the victory's frame breaking up
##   first, DeathNoise's violet), fade_color ("black" / "white": what it comes
##   out of; it always ends in black), fade_in, fade_out, ambience (a looped
##   sound's file, "" none), pages;
## - a page: panels, hold (seconds at its end: the camera back on the whole page);
## - a panel: stub (what is on it: the grey stand-in's words, the art's brief),
##   image (res://...png; "" - its picture by its number if there is one,
##   art_dir/<id>/<n>.jpg - the engine's frames; none: the grey stand-in),
##   camera {move: still | push | pull | pan | snap, from, to (a point [x, y]
##   of the panel, 0..1), zoom}, sec
##   (0: its own - PANEL_MIN_SEC or its last line's end and LINE_AFTER), sound
##   (a file played as it shows; "" none, a missing file silence), lines, slot
##   ([x, y, w, h] of the page; none: laid by the page's count, slots_for());
## - a line: key (of the strings table), as (subtitle at the bottom; caption on
##   the panel at `where`), who (hero, teacher, engineer, doctor, house, "": the
##   log's, a future voice's), at (seconds into its panel), sec (0: by its length).
## - Task 49.P2: film (a block; none: pages as ever) - played as a film (ComicFilm,
##   story/comic_film.gd): cuts (each panel's start on the comic's clock, in their
##   order), end (the clock's last second), dark_from (the dark half's first panel,
##   from 1), panels (each panel's picture full screen and its move, depth, layer,
##   glitch, sound - ComicFilm's).
class_name ComicBook
extends RefCounted

## Where the comics lie (a test points it at its own).
static var dir: String = "res://story/comics"
## Plan 26, А2: the panels' pictures by their number in the comic (from 1) -
## <id>/<n>.jpg here (game/art: in LFS), where a panel names none.
static var art_dir: String = "res://art/comics"

const MOVE_STILL := &"still"
const MOVE_PUSH := &"push"
const MOVE_PULL := &"pull"
const MOVE_PAN := &"pan"
const MOVE_SNAP := &"snap"
const MOVES: Array[StringName] = [MOVE_STILL, MOVE_PUSH, MOVE_PULL, MOVE_PAN, MOVE_SNAP]
const AS_SUBTITLE := &"subtitle"
const AS_CAPTION := &"caption"
const WHO: Array[StringName] = [&"", &"hero", &"teacher", &"engineer", &"doctor", &"house"]
## The storyboards: a panel 2.5-4 s; its own length when not given.
const PANEL_MIN_SEC := 3.0
const LINE_AT := 0.5
const LINE_AFTER := 0.5
const LINE_BASE_SEC := 1.5
const LINE_PER_CHAR := 0.05
const ZOOM_PUSH := 1.6
const ZOOM_PAN := 1.4
const CENTRE := Vector2(0.5, 0.5)
const CAPTION_AT := Vector2(0.5, 0.2)
## The camera's whole panel: the panel fitted in the page's shape, this much of
## its larger side round it.
const MARGIN := 0.06
## The snap: its push this fast, then the frame shakes this much of the view at
## about this rate.
const SNAP_SEC := 0.35
const SHAKE := 0.012
const SHAKE_HZ := 15.0

var id: StringName = &""
var glitch: bool = false
var fade_color: Color = Color.BLACK
var fade_in: float = 1.0
var fade_out: float = 1.0
## Task 49.P2: its film block ({} none: pages).
var film: Dictionary = {}
var ambience: String = ""
## {hold: float, panels: Array[Dictionary]} each; a panel {stub, image,
## camera {move, from, to, zoom}, sec, sound, lines, slot: Rect2}; a line {key,
## as, where, who, at, sec}.
var pages: Array[Dictionary] = []
## What was wrong in its data (a panel with no words, a line with no key...).
var errors: PackedStringArray = PackedStringArray()


static func path_of(comic_id: StringName) -> String:
	return "%s/%s.json" % [dir, comic_id]


static func exists(comic_id: StringName) -> bool:
	return ResourceLoader.exists(path_of(comic_id))


## The comic `comic_id` read from its file; null without one.
static func load_id(comic_id: StringName) -> ComicBook:
	var path := path_of(comic_id)
	if not ResourceLoader.exists(path):
		return null
	# As a resource (Godot's JSON, as Dialogues): the export packs it.
	var json := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as JSON
	if json == null:
		push_error("ComicBook: %s is no JSON" % path)
		return null
	var book := from_data(json.data)
	if book.id == &"":
		book.id = comic_id
	return book


## The comic of `data` (its JSON's), every field its default where not given.
static func from_data(data: Variant) -> ComicBook:
	var book := ComicBook.new()
	if data is not Dictionary:
		book.errors.append("not an object")
		return book
	var comic: Dictionary = data
	book.id = StringName(str(comic.get("id", "")))
	book.glitch = bool(comic.get("glitch", false))
	book.fade_color = Color.WHITE if str(comic.get("fade_color", "black")) == "white" else Color.BLACK
	book.fade_in = maxf(float(comic.get("fade_in", 1.0)), 0.0)
	book.fade_out = maxf(float(comic.get("fade_out", 1.0)), 0.0)
	book.ambience = str(comic.get("ambience", ""))
	if comic.get("film", null) is Dictionary:
		book.film = comic["film"]
	var raw_pages: Variant = comic.get("pages", [])
	if raw_pages is not Array or (raw_pages as Array).is_empty():
		book.errors.append("no pages")
		return book
	for page_index in (raw_pages as Array).size():
		var raw: Variant = (raw_pages as Array)[page_index]
		var where := "page %d" % (page_index + 1)
		if raw is not Dictionary or (raw as Dictionary).get("panels", null) is not Array or ((raw as Dictionary)["panels"] as Array).is_empty():
			book.errors.append("%s: no panels" % where)
			continue
		var raw_panels: Array = (raw as Dictionary)["panels"]
		var slots := slots_for(raw_panels.size())
		var panels: Array[Dictionary] = []
		for panel_index in raw_panels.size():
			var panel := book._panel(raw_panels[panel_index], slots[panel_index], "%s panel %d" % [where, panel_index + 1])
			if str(panel["image"]).is_empty():
				panel["image"] = art_of(book.id, book.panels().size() + panels.size() + 1)
			panels.append(panel)
		book.pages.append({"hold": maxf(float((raw as Dictionary).get("hold", 0.0)), 0.0), "panels": panels})
	return book


func _panel(raw: Variant, slot: Rect2, where: String) -> Dictionary:
	var source: Dictionary = raw if raw is Dictionary else {}
	if raw is not Dictionary:
		errors.append("%s: not an object" % where)
	var stub := str(source.get("stub", ""))
	if stub.strip_edges().is_empty():
		errors.append("%s: no stub" % where)
	var camera: Dictionary = source.get("camera", {}) if source.get("camera", {}) is Dictionary else {}
	var move := StringName(str(camera.get("move", MOVE_STILL)))
	if not MOVES.has(move):
		errors.append("%s: no camera move «%s»" % [where, move])
		move = MOVE_STILL
	var zoom_default := 1.0
	if move == MOVE_PUSH or move == MOVE_PULL or move == MOVE_SNAP:
		zoom_default = ZOOM_PUSH
	elif move == MOVE_PAN:
		zoom_default = ZOOM_PAN
	var lines: Array[Dictionary] = []
	var raw_lines: Variant = source.get("lines", [])
	if raw_lines is Array:
		for line_index in (raw_lines as Array).size():
			lines.append(_line((raw_lines as Array)[line_index], "%s line %d" % [where, line_index + 1]))
	var sec := float(source.get("sec", 0.0))
	if sec <= 0.0:
		sec = PANEL_MIN_SEC
		for line in lines:
			sec = maxf(sec, float(line["at"]) + float(line["sec"]) + LINE_AFTER)
	var own_slot: Variant = source.get("slot", null)
	return {
		"stub": stub,
		"image": str(source.get("image", "")),
		"camera": {
			"move": move,
			"from": _point(camera.get("from", null), CENTRE),
			"to": _point(camera.get("to", null), CENTRE),
			"zoom": maxf(float(camera.get("zoom", zoom_default)), 1.0),
		},
		"sec": sec,
		"sound": str(source.get("sound", "")),
		"lines": lines,
		"slot": _rect(own_slot, slot),
	}


func _line(raw: Variant, where: String) -> Dictionary:
	var source: Dictionary = raw if raw is Dictionary else {}
	var key := str(source.get("key", ""))
	if key.is_empty():
		errors.append("%s: no key" % where)
	var shown := StringName(str(source.get("as", AS_SUBTITLE)))
	if shown != AS_SUBTITLE and shown != AS_CAPTION:
		errors.append("%s: no way to show it «%s»" % [where, shown])
		shown = AS_SUBTITLE
	var who := StringName(str(source.get("who", "")))
	if not WHO.has(who):
		errors.append("%s: nobody «%s»" % [where, who])
	var sec := float(source.get("sec", 0.0))
	if sec <= 0.0:
		sec = line_seconds(text_of(key))
	return {
		"key": key, "as": shown, "who": who, "where": _point(source.get("where", null), CAPTION_AT),
		"at": maxf(float(source.get("at", LINE_AT)), 0.0), "sec": sec,
	}


## The picture of panel `number` (from 1) of comic `comic_id` by its number
## (art_dir/<id>/<n>.jpg); "" when there is none.
static func art_of(comic_id: StringName, number: int) -> String:
	var path := "%s/%s/%d.jpg" % [art_dir, comic_id, number]
	return path if ResourceLoader.exists(path) else ""


## A line's words: its key's in the strings table ("" for none).
static func text_of(key: String) -> String:
	return String(TranslationServer.translate(key)) if not key.is_empty() else ""


## How long a line of `text` stays: LINE_BASE_SEC and LINE_PER_CHAR a letter.
static func line_seconds(text: String) -> float:
	return LINE_BASE_SEC + LINE_PER_CHAR * text.length()


## The panels' slots on a page of `count` (x, y, w, h of the page): 1 the whole
## page; 2 two columns; 3 one wide over two; 4 two by two; more two rows.
static func slots_for(count: int) -> Array[Rect2]:
	var out: Array[Rect2] = []
	match count:
		1:
			out = [Rect2(0.0, 0.0, 1.0, 1.0)]
		2:
			out = [Rect2(0.0, 0.0, 0.5, 1.0), Rect2(0.5, 0.0, 0.5, 1.0)]
		3:
			out = [Rect2(0.0, 0.0, 1.0, 0.5), Rect2(0.0, 0.5, 0.5, 0.5), Rect2(0.5, 0.5, 0.5, 0.5)]
		4:
			out = [Rect2(0.0, 0.0, 0.5, 0.5), Rect2(0.5, 0.0, 0.5, 0.5), Rect2(0.0, 0.5, 0.5, 0.5), Rect2(0.5, 0.5, 0.5, 0.5)]
		_:
			@warning_ignore("integer_division")
			var top := count / 2
			var bottom := count - top
			for index in count:
				var row := 0 if index < top else 1
				var across := top if row == 0 else bottom
				var column := index if row == 0 else index - top
				out.append(Rect2(float(column) / across, 0.5 * row, 1.0 / across, 0.5))
	return out


## The comic's length in seconds (the glitch's DeathNoise.NOISE_SEC, the fades,
## the panels, the holds, the dark between pages: ComicPlayer.PAGE_FADE twice).
func seconds() -> float:
	var total := (DeathNoise.NOISE_SEC if glitch else 0.0) + fade_out
	if not film.is_empty():
		# Task 49.P2: a film's panels back to back, its cuts its own.
		return total + float(film.get("end", 0.0))
	for index in pages.size():
		var page: Dictionary = pages[index]
		total += float(page["hold"])
		if index > 0:
			total += ComicPlayer.PAGE_FADE * 2.0
		for panel: Dictionary in page["panels"]:
			total += float(panel["sec"])
	return total


## Every panel in order.
func panels() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for page in pages:
		for panel: Dictionary in page["panels"]:
			out.append(panel)
	return out


## Every line in order.
func lines() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for panel in panels():
		for line: Dictionary in panel["lines"]:
			out.append(line)
	return out


## The rect of the page's shape (`aspect` its width over its height) round
## `panel`, `margin` of its larger side wider: the camera's whole panel.
static func fit(panel: Rect2, aspect: float, margin: float = MARGIN) -> Rect2:
	var grown := panel.grow(maxf(panel.size.x, panel.size.y) * margin * 0.5)
	var size := grown.size
	if size.x / maxf(size.y, 0.001) > aspect:
		size.y = size.x / aspect
	else:
		size.x = size.y * aspect
	return Rect2(grown.get_center() - size * 0.5, size)


## What the camera sees of `panel` (its rect on the page, the page's units)
## `elapsed` seconds into its `duration`: a rect of the page's shape (`aspect`),
## inside the panel's whole view (fit) - still the whole panel (or `zoom` on
## `to`); push from the whole to `zoom` on `to`; pull from `zoom` on `from` to the
## whole; pan `zoom` from `from` to `to`; snap a push in SNAP_SEC, then a shake.
static func view_of(camera: Dictionary, elapsed: float, duration: float, panel: Rect2, aspect: float) -> Rect2:
	var whole := fit(panel, aspect)
	var move: StringName = camera.get("move", MOVE_STILL)
	var zoom := float(camera.get("zoom", 1.0))
	var from: Vector2 = camera.get("from", CENTRE)
	var to: Vector2 = camera.get("to", CENTRE)
	var t := smoothstep(0.0, 1.0, clampf(elapsed / maxf(duration, 0.001), 0.0, 1.0))
	var now_zoom := zoom
	var focus := to
	match move:
		MOVE_PUSH:
			now_zoom = lerpf(1.0, zoom, t)
			focus = CENTRE.lerp(to, t)
		MOVE_PULL:
			now_zoom = lerpf(zoom, 1.0, t)
			focus = from.lerp(CENTRE, t)
		MOVE_PAN:
			focus = from.lerp(to, t)
		MOVE_SNAP:
			var fast := ease(clampf(elapsed / SNAP_SEC, 0.0, 1.0), 0.4)
			now_zoom = lerpf(1.0, zoom, fast)
			focus = CENTRE.lerp(to, fast)
	var size := whole.size / maxf(now_zoom, 1.0)
	var centre := panel.position + focus * panel.size
	var view := Rect2(centre - size * 0.5, size)
	view.position = view.position.clamp(whole.position, whole.end - size)
	if move == MOVE_SNAP and elapsed >= SNAP_SEC:
		view.position += shake(elapsed) * size
	return view


## The snap's shake at `elapsed`: a few out-of-step waves, SHAKE of the view at most.
static func shake(elapsed: float) -> Vector2:
	var w := elapsed * SHAKE_HZ * TAU
	return Vector2(sin(w) * 0.6 + sin(w * 1.73 + 1.1) * 0.4, cos(w * 1.31) * 0.6 + sin(w * 2.17 + 0.4) * 0.4) * SHAKE


static func _point(raw: Variant, fallback: Vector2) -> Vector2:
	if raw is Array and (raw as Array).size() >= 2:
		return Vector2(clampf(float(raw[0]), 0.0, 1.0), clampf(float(raw[1]), 0.0, 1.0))
	return fallback


static func _rect(raw: Variant, fallback: Rect2) -> Rect2:
	if raw is Array and (raw as Array).size() >= 4:
		return Rect2(float(raw[0]), float(raw[1]), maxf(float(raw[2]), 0.01), maxf(float(raw[3]), 0.01))
	return fallback
