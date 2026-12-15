## Acceptance, rules §8як.10, 49.P2 (playtest task-49, the author: «пролог выглядит как презентация
## PowerPoint, а не тяжёлый пролог»; on the video «берём»; game-developer-3's a40279a2, rules 94e2a280):
## the prologue (variant Г) played as a film, seen frame by frame in a new game of the real main.
## - each picture of Г full screen (the sources 16:9, Г.10 3:4), no pages, frames or bars; a slow
##   heavy move (a push in or a pan);
## - depth without new pictures: the frame shifted by its depth, a layer of its own over it - dust in
##   the interiors Г.2-Г.5, fog over the city (Г.1, Г.6, Г.7, Г.10), rain in the nights Г.8, Г.9, Г.11;
## - film: grain, a vignette, a flicker, stronger from Г.6;
## - hard cuts on the dark track's hits, no farther than 0.5 s from the panels' starts as pages:
##   0 · 8.10 · 16.41 · 24.25 · 36.95 · 50.5 · 58.10 · 67.91 · 80.10 · 90.71 · 103.63 · 117.50, the end
##   121.5;
## - Г.6: from 50.5 the frame torn in bands in the silence, on the hit 50.99 a white flash, a shake and
##   the sound; violet only as the glitch's colour;
## - the captions subtitles at the bottom, word by word (24 signs a second), no plates: cream, a dark
##   soft shadow, 86 % wide; the words of the strings table;
## - a hit in the sound on every cut; the other comics as pages.
## The skip (holding E) and the basement after it: test_qa_intro27 (a new game plays this film).
## Read by game-developer-3's names: ComicPlayer.film_view (its index, Picture's shader parameters
## picture, centre, zoom, shift, dolly, layer, layer_amount, fog_color, grain, flicker, vignette,
## glitch, flash, glitch_color; its Words label and Hit player; its LAYERS), clock(), page_area,
## the bars BarTop/BarBottom, dark; ComicBook.film; StoryDirector's intro intro_d.
extends "res://tests/qa/qa_base.gd"

const COLORS := preload("res://tests/qa/test_qa_colors.gd")
const ID := &"intro_d"
const NEW_GAME := {&"story/intro": 1.0, &"story/comics": 1.0, &"run/basement": 1.0, &"run/structure": 1.0, &"run/end_screen": 0.0}
const CUTS: Array[float] = [0.0, 8.10, 16.41, 24.25, 36.95, 50.5, 58.10, 67.91, 80.10, 90.71, 103.63, 117.50]
const END := 121.5
const NEAR_START := 0.5
## Г.6 (its index 5): torn from its cut 50.5, its hit 50.99.
const CATASTROPHE := 5
const HIT := 50.99
const CPS := 24.0
const WIDTH := 0.86
const PORTRAIT := 9
const LAYER_OF := {0: "fog", 1: "dust", 2: "dust", 3: "dust", 4: "dust", 5: "fog", 6: "fog", 7: "rain", 8: "rain", 9: "fog", 10: "rain"}
const FRAME := 1.0 / 60.0
## A frame's slack on a moment.
const SLACK := FRAME + 0.002
## A slow move: a frame's step of the zoom or the centre (of the picture) at most this.
const STEP_MAX := 0.003


func _strings() -> Dictionary:
	var out := {}
	var file := FileAccess.open("res://text/strings.csv", FileAccess.READ)
	if file == null:
		return out
	file.get_csv_line()
	while not file.eof_reached():
		var row := file.get_csv_line()
		if row.size() >= 2 and not row[0].is_empty():
			out[row[0]] = row[1]
	return out


func _comic() -> ComicPlayer:
	for node in tree.get_nodes_in_group(&"comics"):
		if node is ComicPlayer and (node as ComicPlayer).is_running():
			return node
	return null


static func _f(look: ShaderMaterial, key: StringName) -> float:
	var value: Variant = look.get_shader_parameter(key)
	return float(value) if value is float or value is int else 0.0


static func _v(look: ShaderMaterial, key: StringName) -> Vector2:
	var value: Variant = look.get_shader_parameter(key)
	return value if value is Vector2 else Vector2.ZERO


## One frame of the film as shown.
func _shot(comic: ComicPlayer, film: Control) -> Dictionary:
	var look := (film.get_node(^"Picture") as CanvasItem).material as ShaderMaterial
	var words := film.get_node(^"Words") as Label
	var hit := film.get_node(^"Hit") as AudioStreamPlayer
	var bars := false
	for bar in [comic.get_node_or_null(^"BarTop"), comic.get_node_or_null(^"BarBottom")]:
		bars = bars or (bar != null and (bar as CanvasItem).visible)
	return {
		"c": comic.clock(), "i": int(film.get(&"index")), "tex": look.get_shader_parameter(&"picture"),
		"zoom": _f(look, &"zoom"), "centre": _v(look, &"centre"), "shift": _v(look, &"shift"), "dolly": _f(look, &"dolly"),
		"layer": int(_f(look, &"layer")), "amount": _f(look, &"layer_amount"), "fog": look.get_shader_parameter(&"fog_color"),
		"grain": _f(look, &"grain"), "flicker": _f(look, &"flicker"), "vignette": _f(look, &"vignette"),
		"glitch": _f(look, &"glitch"), "flash": _f(look, &"flash"), "glitch_colour": look.get_shader_parameter(&"glitch_color"),
		"text": words.text, "shown": words.visible_characters, "subtitle": comic.subtitle.visible and not comic.subtitle.text.is_empty(),
		"hit": hit.stream.resource_path if hit.stream != null else "", "on": hit.playing,
		"dark": comic.dark.color.a, "page": comic.page_area.visible or not comic.page_panels().is_empty(), "bars": bars,
	}


## The shots of panel `index`.
static func _of(shots: Array[Dictionary], index: int) -> Array[Dictionary]:
	return shots.filter(func(shot: Dictionary) -> bool: return int(shot["i"]) == index)


## Full screen: the film over the whole view, no page, frame or bars; each picture 16:9 (Г.10 3:4)
## covering the screen - its view inside the picture at every frame.
func _check_full_screen(film: Control, shots: Array[Dictionary]) -> void:
	check(film.get_global_rect().size.is_equal_approx(film.get_viewport_rect().size), "§8як.10 (49.P2) the film over the whole screen: %s of %s" % [film.get_global_rect().size, film.get_viewport_rect().size])
	var screen := film.size
	var outside := []
	for index in CUTS.size():
		var own := _of(shots, index)
		check(not own.is_empty(), "§8як.10 (49.P2) Г.%d shown" % (index + 1))
		if own.is_empty():
			continue
		var picture := own[0]["tex"] as Texture2D
		check(picture != null, "§8як.10 (49.P2) Г.%d its picture" % (index + 1))
		if picture == null:
			continue
		var aspect := picture.get_size().aspect()
		var want := 0.75 if index == PORTRAIT else 16.0 / 9.0
		check(absf(aspect - want) <= 0.02, "§8як.10 (49.P2) Г.%d its source %.3f (16:9, Г.10 3:4): %.3f" % [index + 1, want, aspect])
		var screen_aspect := screen.aspect()
		var span := Vector2(screen_aspect / aspect, 1.0) if aspect > screen_aspect else Vector2(1.0, aspect / screen_aspect)
		for shot in own:
			if shot["tex"] != picture:
				outside.append("Г.%d %.2f s: a new picture in it" % [index + 1, float(shot["c"])])
			var half := span / maxf(float(shot["zoom"]), 0.001) * 0.5
			var centre: Vector2 = shot["centre"]
			if centre.x - half.x < -0.002 or centre.x + half.x > 1.002 or centre.y - half.y < -0.002 or centre.y + half.y > 1.002:
				outside.append("Г.%d %.2f s" % [index + 1, float(shot["c"])])
			if bool(shot["page"]) or bool(shot["bars"]) or bool(shot["subtitle"]):
				outside.append("Г.%d %.2f s: a page %s, bars %s, a plated subtitle %s" % [index + 1, float(shot["c"]), shot["page"], shot["bars"], shot["subtitle"]])
	check(outside.is_empty(), "§8як.10 (49.P2) full screen, no page, frame or bars, the view inside the picture: %s" % [outside.slice(0, 5)])


## Hard cuts at the rule's moments, nothing dark between; the end at 121.5.
func _check_cuts(shots: Array[Dictionary]) -> void:
	for index in range(1, CUTS.size()):
		var at := -1
		for k in shots.size():
			if int(shots[k]["i"]) == index:
				at = k
				break
		check(at > 0, "§8як.10 (49.P2) Г.%d cut to" % (index + 1))
		if at <= 0:
			continue
		var c := float(shots[at]["c"])
		check(c >= CUTS[index] - 0.002 and c <= CUTS[index] + SLACK, "§8як.10 (49.P2) Г.%d cut at %.2f s: %.3f s" % [index + 1, CUTS[index], c])
		check(int(shots[at - 1]["i"]) == index - 1 and shots[at - 1]["tex"] != shots[at]["tex"], "§8як.10 (49.P2) Г.%d a hard cut from Г.%d to a new picture" % [index + 1, index])
		var dark := 0.0
		for shot in shots:
			if absf(float(shot["c"]) - CUTS[index]) <= 0.25:
				dark = maxf(dark, float(shot["dark"]))
		check(dark <= 0.01, "§8як.10 (49.P2) Г.%d hard: no dark round the cut: %.2f" % [index + 1, dark])
	var last := _of(shots, CUTS.size() - 1)
	check(not last.is_empty() and float(last[-1]["c"]) >= END - SLACK, "§8як.10 (49.P2) Г.12 to the end %.1f s: %.2f" % [END, float(last[-1]["c"]) if not last.is_empty() else -1.0])
	var early := shots.filter(func(shot: Dictionary) -> bool: return float(shot["c"]) > 1.5 and float(shot["c"]) < END - 0.002 and float(shot["dark"]) > 0.01)
	check(early.is_empty(), "§8як.10 (49.P2) no dark before the end: %s" % [early.slice(0, 3).map(func(shot: Dictionary) -> String: return "%.2f s" % float(shot["c"]))])
	var out := shots.filter(func(shot: Dictionary) -> bool: return float(shot["c"]) > END + 0.05 and float(shot["dark"]) > 0.01)
	check(not out.is_empty(), "§8як.10 (49.P2) the end at %.1f s: dark after it" % END)


## Its layer by the rule, the frame shifted by its depth, the film stronger from Г.6.
func _check_layers_and_film(film: Control, shots: Array[Dictionary]) -> void:
	var kinds := {}
	var layers: Dictionary = (film.get_script() as Script).get_script_constant_map().get("LAYERS", {})
	for kind: String in layers:
		kinds[int(layers[kind])] = kind
	var bright := Vector3.ZERO
	var dark := Vector3(INF, INF, INF)
	for index in CUTS.size():
		var own := _of(shots, index)
		if own.is_empty():
			continue
		var first: Dictionary = own[0]
		if LAYER_OF.has(index):
			var kind := String(kinds.get(int(first["layer"]), "none"))
			check(kind == String(LAYER_OF[index]) and float(first["amount"]) > 0.0, "§8як.10 (49.P2) Г.%d its layer %s: %s %.2f" % [index + 1, LAYER_OF[index], kind, float(first["amount"])])
			var moved := 0.0
			for shot in own:
				moved = maxf(moved, (Vector2(shot["shift"]) - Vector2(first["shift"])).length() + absf(float(shot["dolly"]) - float(first["dolly"])))
			check(moved > 0.001, "§8як.10 (49.P2) Г.%d the frame shifted by its depth: %.4f" % [index + 1, moved])
		var colour: Variant = first["fog"]
		if colour is Color:
			check(COLORS.signal_of(colour) == &"", "§8як.10 (49.P2) Г.%d its layer's colour no signal (static the glitch's alone): %s" % [index + 1, (colour as Color).to_html(false)])
		var grain := Vector3(float(first["grain"]), float(first["flicker"]), float(first["vignette"]))
		check(grain.x > 0.0 and grain.y > 0.0 and grain.z > 0.0, "§8як.10 (49.P2) Г.%d film: grain, flicker, vignette %s" % [index + 1, grain])
		if index < CATASTROPHE:
			bright = bright.max(grain)
		else:
			dark = dark.min(grain)
	check(dark.x > bright.x and dark.y > bright.y and dark.z >= bright.z - 0.0001, "§8як.10 (49.P2) the film stronger from Г.6: grain, flicker, vignette %s over %s" % [dark, bright])


## A slow heavy move in each: it moves, no frame's jump, slower at its start than in its middle.
func _check_moves(shots: Array[Dictionary]) -> void:
	for index in CUTS.size():
		var own := _of(shots, index).filter(func(shot: Dictionary) -> bool: return index != CATASTROPHE or float(shot["c"]) < HIT)
		if own.size() < 20:
			continue
		var steps: Array[float] = []
		var jump := 0.0
		for k in range(1, own.size()):
			var step := absf(float(own[k]["zoom"]) - float(own[k - 1]["zoom"])) + (Vector2(own[k]["centre"]) - Vector2(own[k - 1]["centre"])).length()
			steps.append(step)
			jump = maxf(jump, step)
		var whole := absf(float(own[-1]["zoom"]) - float(own[0]["zoom"])) + (Vector2(own[-1]["centre"]) - Vector2(own[0]["centre"])).length()
		check(whole >= 0.01, "§8як.10 (49.P2) Г.%d a push in or a pan: %.3f" % [index + 1, whole])
		check(jump <= STEP_MAX, "§8як.10 (49.P2) Г.%d slow, no jump: a frame's step %.4f" % [index + 1, jump])
		if index == CATASTROPHE:
			continue
		var n := steps.size()
		var start := _mean(steps.slice(0, maxi(int(n * 0.05), 1)))
		var middle := _mean(steps.slice(int(n * 0.45), int(n * 0.55)))
		check(start < middle, "§8як.10 (49.P2) Г.%d heavy: slower at its start than in its middle: %.5f, %.5f" % [index + 1, start, middle])


static func _mean(values: Array) -> float:
	var total := 0.0
	for value: float in values:
		total += value
	return total / maxf(values.size(), 1.0)


## Г.6: torn from 50.5 in the silence (no hit, no flash), on 50.99 the flash, the shake, the sound;
## torn nowhere else; its violet the glitch's.
func _check_the_catastrophe(shots: Array[Dictionary]) -> void:
	var torn_elsewhere := 0
	var silent_tear := true
	var still := 0.0
	var shaken := 0.0
	for k in shots.size():
		var shot := shots[k]
		var c := float(shot["c"])
		if int(shot["i"]) != CATASTROPHE and float(shot["glitch"]) > 0.0:
			torn_elsewhere += 1
		if int(shot["i"]) == CATASTROPHE and c < HIT - 0.002:
			silent_tear = silent_tear and float(shot["glitch"]) > 0.0 and float(shot["flash"]) == 0.0 and not _new_hit(shots, k)
			if k > 0 and int(shots[k - 1]["i"]) == CATASTROPHE:
				still = maxf(still, (Vector2(shot["centre"]) - Vector2(shots[k - 1]["centre"])).length())
		if c >= HIT and c < HIT + 0.5 and k > 0:
			shaken = maxf(shaken, (Vector2(shot["centre"]) - Vector2(shots[k - 1]["centre"])).length())
	check(torn_elsewhere == 0, "§8як.10 (49.P2) the glitch only as the glitch: torn in no other panel (%d frames)" % torn_elsewhere)
	check(silent_tear, "§8як.10 (49.P2) Г.6 from 50.5: torn in the silence - no flash, no hit before 50.99")
	var on_hit := shots.filter(func(shot: Dictionary) -> bool: return float(shot["c"]) >= HIT - 0.002)
	check(not on_hit.is_empty(), "control: the film past 50.99")
	if on_hit.is_empty():
		return
	var first: Dictionary = on_hit[0]
	var at_hit := shots.find(first)
	check(float(first["c"]) <= HIT + SLACK and float(first["flash"]) > 0.5 and float(first["glitch"]) > 0.5, "§8як.10 (49.P2) on the hit 50.99: a white flash over the tear (%.3f s: flash %.2f, torn %.2f)" % [float(first["c"]), float(first["flash"]), float(first["glitch"])])
	check(_new_hit(shots, at_hit), "§8як.10 (49.P2) on the hit 50.99: its sound")
	check(shaken > maxf(still, 0.0005) * 4.0, "§8як.10 (49.P2) on the hit 50.99: the frame shaken (%.4f a frame, before %.4f)" % [shaken, still])
	var flashing := shots.filter(func(shot: Dictionary) -> bool: return float(shot["flash"]) > 0.0 and (float(shot["c"]) < HIT - 0.002 or float(shot["c"]) > HIT + 0.5))
	check(flashing.is_empty(), "§8як.10 (49.P2) the flash on the hit alone: %d frames off it" % flashing.size())
	var glitch: Variant = first["glitch_colour"]
	check(glitch is Color and (glitch as Color).is_equal_approx(Palette.GLITCH) and COLORS.signal_of(glitch) == &"", "§8як.10 (49.P2), task 57: its tear the glitch's static (Palette.GLITCH, no hue): %s" % [glitch])


## A sound hit at shot `k`: the player's sound changed, or played anew.
static func _new_hit(shots: Array[Dictionary], k: int) -> bool:
	if k <= 0:
		return bool(shots[k]["on"]) and not String(shots[k]["hit"]).is_empty()
	var was := shots[k - 1]
	var now := shots[k]
	return bool(now["on"]) and (String(now["hit"]) != String(was["hit"]) or not bool(was["on"]))


## A hit in the sound on every cut (Г.6's on its hit 50.99).
func _check_the_hits(shots: Array[Dictionary]) -> void:
	for index in range(1, CUTS.size()):
		var at := CUTS[index] if index != CATASTROPHE else HIT
		var hit := false
		for k in shots.size():
			var c := float(shots[k]["c"])
			if c >= at - 0.002 and c <= at + SLACK:
				hit = hit or _new_hit(shots, k)
		check(hit, "§8як.10 (49.P2) Г.%d a hit in the sound at %.2f s" % [index + 1, at])


## The subtitles' look: at the bottom, 86 % wide, cream, a dark soft shadow, no plate.
func _check_the_words_look(film: Control) -> void:
	var words := film.get_node(^"Words") as Label
	var rect := words.get_global_rect()
	var whole := film.get_global_rect()
	check(absf(rect.size.x / whole.size.x - WIDTH) <= 0.005, "§8як.10 (49.P2) subtitles 86 %% wide: %.3f" % (rect.size.x / whole.size.x))
	check(absf((rect.position.x - whole.position.x) - (whole.end.x - rect.end.x)) <= 2.0, "§8як.10 (49.P2) subtitles in the middle")
	check(rect.position.y >= whole.position.y + whole.size.y * 0.6, "§8як.10 (49.P2) subtitles at the bottom: from %.0f of %.0f px" % [rect.position.y - whole.position.y, whole.size.y])
	var cream := words.get_theme_color(&"font_color")
	check(cream.is_equal_approx(PauseOverlay.PAPER), "§8як.10 (49.P2) subtitles cream (the pause's paper): %s" % cream.to_html(false))
	var shadow := words.get_theme_color(&"font_shadow_color")
	check(shadow.v <= 0.15 and shadow.a >= 0.5, "§8як.10 (49.P2) a dark shadow: %s" % shadow.to_html())
	check(words.get_theme_constant(&"shadow_outline_size") >= 2, "§8як.10 (49.P2) the shadow soft: %d" % words.get_theme_constant(&"shadow_outline_size"))
	var plate := words.get_theme_stylebox(&"normal")
	check(plate == null or plate is StyleBoxEmpty, "§8як.10 (49.P2) no plate under the words: %s" % plate)
	for node in film.find_children("*", "Control", true, false):
		var part := node as Control
		if part != words and part.name != &"Picture" and part.is_visible_in_tree() and (part is ColorRect or part is Panel or part is TextureRect or part is PanelContainer):
			check(false, "§8як.10 (49.P2) no plate in the film: %s" % part.name)
	check(COLORS.signal_of(cream) == &"" and COLORS.signal_of(shadow) == &"", "§8як.10 (49.P2) the words no signal's colour")


## Each caption of the strings table at its moment, word by word at 24 signs a second, whole.
func _check_the_words(book: ComicBook, shots: Array[Dictionary], strings: Dictionary) -> void:
	var notes := PackedStringArray()
	var panels := book.panels()
	for index in mini(panels.size(), CUTS.size()):
		var lines: Array = panels[index]["lines"]
		var own := _of(shots, index)
		for n in lines.size():
			var line: Dictionary = lines[n]
			var text := String(strings.get(String(line["key"]), ""))
			var from := CUTS[index] + float(line["at"])
			var till := CUTS[index] + float(lines[n + 1]["at"]) if n + 1 < lines.size() else (CUTS[index + 1] if index + 1 < CUTS.size() else END)
			var mine := own.filter(func(shot: Dictionary) -> bool: return float(shot["c"]) > from + 0.002 and float(shot["c"]) < till - 0.002)
			check(not text.is_empty() and not mine.is_empty(), "control: Г.%d's line %s" % [index + 1, line["key"]])
			if text.is_empty() or mine.is_empty():
				continue
			var longest := 0
			for word in text.split(" "):
				longest = maxi(longest, word.length())
			var wrong := []
			var whole_at := -1.0
			for shot in mine:
				var since := float(shot["c"]) - from
				var shown := int(shot["shown"]) if int(shot["shown"]) >= 0 else text.length()
				var whole_words := shown == 0 or shown >= text.length() or text[shown] == " "
				# By words: at most a word (and its space) behind the 24 a second, and a frame's lag.
				var due := minf(CPS * since, float(text.length()))
				if String(shot["text"]) != text or not whole_words or shown > due + 1.0 or shown < due - longest - 2.0:
					wrong.append("%.2f s: %d of «%s»" % [since, shown, String(shot["text"]).left(20)])
				if shown >= text.length() and whole_at < 0.0:
					whole_at = since
			check(wrong.is_empty(), "§8як.10 (49.P2) Г.%d %s: its words, word by word at 24 a second, from %.2f s: %s" % [index + 1, line["key"], from, wrong.slice(0, 3)])
			check(whole_at >= 0.0, "§8як.10 (49.P2) Г.%d %s: all of it shown before it goes" % [index + 1, line["key"]])
			notes.append("Г.%d %s: %d signs, whole for %.1f s, on %.1f s (%.0f signs/s read)" % [index + 1, line["key"], text.length(), till - from - whole_at, till - from, text.length() / maxf(till - from, 0.01)])
	print("NOTE 49.P2 subtitles: %s" % "; ".join(notes))


## Plays the prologue of a new game in main to its end and takes every frame of it.
func _film_shots(comic: ComicPlayer) -> Array[Dictionary]:
	var shots: Array[Dictionary] = []
	var film := comic.film_view
	var guard := 0
	while comic.is_running() and comic.clock() < END + 0.2 and guard < 9000:
		await tree.process_frame
		guard += 1
		if comic.clock() >= 0.0 and int(film.get(&"index")) >= 0:
			shots.append(_shot(comic, film))
	return shots


## A new game: the prologue a film - full screen, cut on the music, the catastrophe torn and
## flashed, its subtitles word by word, a hit on every cut.
func test_the_prologue_a_film_cut_on_the_dark_track() -> bool:
	MetaStore.path = qa_meta_path("film49")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	await start_main(49201, NEW_GAME)
	await physics_frames(5)
	var comic := _comic()
	check(comic != null and comic.book != null and comic.book.film.size() > 0 and comic.film_view != null, "§8як.10 (49.P2) a new game: the prologue plays as a film")
	if comic != null and comic.film_view != null:
		var film := comic.film_view
		var shots := await _film_shots(comic)
		check(shots.size() > int(END * 50.0), "control: the film's frames taken: %d" % shots.size())
		_check_full_screen(film, shots)
		_check_cuts(shots)
		_check_layers_and_film(film, shots)
		_check_moves(shots)
		_check_the_catastrophe(shots)
		_check_the_hits(shots)
		_check_the_words_look(film)
		_check_the_words(comic.book, shots, _strings())
		await game_seconds(3.0)
		check(_comic() == null and bool(director.call(&"in_basement")), "§8як.10 the film over: the basement")
	await finish()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.path = ""
	return true


## The panels' starts of `book` played as pages (its film taken off), on its clock.
func _page_starts(book: ComicBook) -> Array[float]:
	var pages := add_node(ComicPlayer.new()) as ComicPlayer
	book.film = {}
	pages.play(book)
	var starts: Array[float] = []
	var last := Vector2i(-1, -1)
	var guard := 0
	while pages.is_running() and guard < 20000:
		var now := Vector2i(pages.page_index, pages.panel_index)
		if now.y >= 0 and now != last:
			starts.append(pages.clock())
			last = now
		pages.advance(FRAME * 0.5)
		guard += 1
	pages.skipped = true
	return starts


## The cuts no farther than 0.5 s from the panels' starts as pages; the other comics as pages.
func test_the_cuts_near_the_pages_and_the_others_pages() -> bool:
	await start_main(49202, {&"run/structure": 1.0})
	var book := ComicBook.load_id(ID)
	check(book != null and book.film.size() > 0, "control: the prologue %s has its film" % ID)
	if book != null:
		var starts := _page_starts(book)
		await frames(3)
		check_eq(starts.size(), CUTS.size(), "control: the prologue's panels as pages")
		for index in mini(starts.size(), CUTS.size()):
			check(absf(CUTS[index] - starts[index]) <= NEAR_START + 0.01, "§8як.10 (49.P2) Г.%d's cut %.2f s within 0.5 s of its start as pages %.2f s" % [index + 1, CUTS[index], starts[index]])
	var others := 0
	for file in DirAccess.get_files_at("res://story/comics"):
		var id := StringName(file.get_basename())
		if not file.ends_with(".json") or id == ID:
			continue
		var other := ComicBook.load_id(id)
		if other == null:
			continue
		others += 1
		check(other.film.is_empty(), "§8як.10 (49.P2) %s: no film" % id)
		var player := add_node(ComicPlayer.new()) as ComicPlayer
		player.play(other)
		var guard := 0
		while player.is_running() and player.clock() < 0.0 and guard < 600:
			await frames(1)
			guard += 1
		check(player.film_view == null and not player.page_panels().is_empty(), "§8як.10 (49.P2) %s played as pages" % id)
		player.skipped = true
		await frames(3)
	check(others >= 3, "control: the other comics looked at: %d" % others)
	await finish()
	return true
