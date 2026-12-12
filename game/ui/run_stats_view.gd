## Rules §8яж (A6, the author's plan 26: «игроку — понятно, отчего умер») with the
## critic's §8яж.6: the run's results under an end's line, from
## RunDirector.summary()["stats"] (RunLog.end_stats - the log's own sum).
## FULL (EndScreen): «Добил» of a death, the last 10 s' damage, «Кто бил» (all of
## it and the WHO_FULL worst, each with its attacks), the time, the rooms, the
## kills, the chambers' shots, the misfires, the strong strikes broken, the
## psychosis' peak and floor. SHORT (the shelter's plate, §8н.8): «Добил», the
## WHO_SHORT worst, the shots with the misfires in one line, the psychosis.
## The words are keys of the strings table (STATS_*); an attack, a reason with no
## text there is left out (its who and number stay).
## Task 48.5: in the pause's inks (the author: «в общем дизайне», «без белого
## шрифта») - a caption cream dim, a value cream (PauseOverlay.PAPER_DIM, PAPER).
class_name RunStatsView
extends GridContainer

enum Mode { FULL, SHORT }

const WHO_FULL := 5
const WHO_SHORT := 3
## A who's attacks shown at most (worst first): the full list's, the plate's.
const ATTACKS_FULL := 3
const ATTACKS_SHORT := 2
## The values' column wraps at this width (px): wide - few rows wrap (the plate
## stays over the house's, the end screen on the screen).
const VALUE_WIDTH := 700.0
const SEP := " · "
const DASH := " — "
const TIMES := "×%d"
## Between a word and its number: a no-break space (a wrap never parts them).
const NB := " "
## The keys (the scriptwriter's texts; drafts till then).
const KILLED_BY := &"STATS_KILLED_BY"
const LAST := &"STATS_LAST_10S"
const DAMAGE_TITLE := &"STATS_DAMAGE_TITLE"
const DAMAGE_TOTAL := &"STATS_DAMAGE_TOTAL"
const DAMAGE_MORE := &"STATS_DAMAGE_MORE"
const TIME := &"STATS_TIME"
const ROOMS := &"STATS_ROOMS"
const KILLS := &"STATS_KILLS"
const SHOTS := &"STATS_SHOTS"
const SHOT_CURSED := &"STATS_SHOT_CURSED"
const MISFIRES := &"STATS_MISFIRES"
const BROKEN := &"STATS_BROKEN"
const PSYCHOSIS_PEAK := &"STATS_PSYCHOSIS_PEAK"
const PSYCHOSIS_FLOOR := &"STATS_PSYCHOSIS_FLOOR"
const WHO_GLITCH := &"STATS_WHO_GLITCH"
const WHO_OTHER := &"STATS_WHO_OTHER"
const WHO_BRIGADE := &"STATS_WHO_BRIGADE"
## An attack's, a thing's word: this prefix and its name in capitals
## (STATS_HIT_PISTON, STATS_HIT_PRESS_BLOW); a misfire's, a broken strike's reason.
const HIT_PREFIX := "STATS_HIT_"
const MISFIRE_PREFIX := "STATS_MISFIRE_"
const BROKEN_PREFIX := "STATS_BROKEN_"

var mode: Mode = Mode.FULL
## The values' column's width (px); its holder sets it before show_stats (task
## 48.5: narrower beside the run's cards).
var value_width: float = VALUE_WIDTH


func _init() -> void:
	name = "RunStats"
	columns = 2
	add_theme_constant_override(&"h_separation", 24)
	add_theme_constant_override(&"v_separation", 4)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Fills it from `summary` (RunDirector.summary()); `basics` false leaves the
## time, the rooms and the kills out, `killed_by` false «Добил» (EndScreen has
## them in its own rows). Empty with no "stats".
func show_stats(summary: Dictionary, p_mode: Mode = Mode.FULL, basics: bool = true, killed_by: bool = true) -> void:
	mode = p_mode
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var stats: Dictionary = summary.get("stats", {})
	visible = not stats.is_empty()
	if stats.is_empty():
		return
	var victory := bool(summary.get("victory", false))
	var last: Dictionary = stats.get("last_blow", {})
	if killed_by and not victory and not last.is_empty():
		_row(Strings.of(KILLED_BY), blow_text(last))
	if mode == Mode.FULL and not victory:
		var recent: Array = stats.get("recent", [])
		if not recent.is_empty():
			var parts := PackedStringArray()
			for entry: Dictionary in recent:
				parts.append("%s%s%d" % [who_name(entry), NB, roundi(float(entry["damage"]))])
			_row(Strings.of(LAST), SEP.join(parts))
	_who_rows(stats)
	if mode == Mode.FULL and basics:
		_row(Strings.of(TIME), UiStyle.clock_text(float(summary.get("time_sec", 0.0))))
		_row(Strings.of(ROOMS), str(int(summary.get("rooms_done", 0))))
		_row(Strings.of(KILLS), str(int(summary.get("kills", 0))))
	var shots := shots_text(stats)
	if mode == Mode.SHORT and int(stats.get("misfires_total", 0)) > 0:
		shots += SEP + misfires_inline(int(stats["misfires_total"]))
	_row(Strings.of(SHOTS), shots)
	if mode == Mode.FULL:
		_row(Strings.of(MISFIRES), _reasons(int(stats.get("misfires_total", 0)), stats.get("misfires", {}), MISFIRE_PREFIX))
		_row(Strings.of(BROKEN), _reasons(int(stats.get("broken_total", 0)), stats.get("broken", {}), BROKEN_PREFIX))
	_row(Strings.of(PSYCHOSIS_PEAK), str(roundi(float(stats.get("psychosis_peak", 0.0)))))
	_row(Strings.of(PSYCHOSIS_FLOOR), str(roundi(float(stats.get("psychosis_floor", 0.0)))))


## «Кто бил»: the title with all of it, then the worst ones, each its damage and attacks.
func _who_rows(stats: Dictionary) -> void:
	var who: Array = stats.get("who", [])
	if who.is_empty():
		return
	_row(Strings.of(DAMAGE_TITLE), fmt(DAMAGE_TOTAL, [roundi(float(stats.get("damage_total", 0.0)))]))
	var shown := WHO_FULL if mode == Mode.FULL else WHO_SHORT
	for index in mini(who.size(), shown):
		var entry: Dictionary = who[index]
		var value := str(roundi(float(entry["damage"])))
		var attacks := PackedStringArray()
		for attack: Dictionary in entry.get("attacks", []):
			if attacks.size() >= (ATTACKS_FULL if mode == Mode.FULL else ATTACKS_SHORT):
				break
			var word := how_name(String(attack["how"]))
			if not word.is_empty():
				attacks.append("%s%s%d" % [word, NB, roundi(float(attack["damage"]))])
		if not attacks.is_empty():
			value += DASH + SEP.join(attacks)
		_row(who_name(entry), value)
	if who.size() > shown:
		_row("", fmt(DAMAGE_MORE, [who.size() - shown]))


## «Громила — поршень»: who struck a blow and with what (who alone with no word for it).
static func blow_text(blow: Dictionary) -> String:
	var how := how_name(String(blow.get("how", "")))
	return who_name(blow) + (DASH + how if not how.is_empty() else "")


## The name of a who of RunLog.end_stats: an enemy's own (its display_name), else
## the Brigade's (STATS_WHO_BRIGADE), the thing's word from a capital (the room's
## hazards and the fall: STATS_HIT_PRESS_BLOW «пресс» -> «Пресс»), the glitch's,
## nobody's; an enemy with no name its role.
static func who_name(entry: Dictionary) -> String:
	var name := String(entry.get("name", ""))
	if not name.is_empty():
		return name
	var who := String(entry.get("who", ""))
	if who == RunLog.WHO_GLITCH:
		return Strings.of(WHO_GLITCH)
	if who == RunLog.WHO_BRIGADE:
		return Strings.of(WHO_BRIGADE)
	if who == RunLog.ATTACK_OTHER or who.is_empty():
		return Strings.of(WHO_OTHER)
	var word := how_name(who)
	return capital(word) if not word.is_empty() else who


## `text` from a capital letter.
static func capital(text: String) -> String:
	return text.left(1).to_upper() + text.substr(1) if not text.is_empty() else text


## «осечки ×2»: the misfires' word from a small letter and their count, for the
## shots' line of the plate.
static func misfires_inline(count: int) -> String:
	var word := Strings.of(MISFIRES)
	return "%s%s%s" % [word.left(1).to_lower() + word.substr(1), NB, TIMES % count]


## An attack's word (STATS_HIT_<HOW>); "" when the table has none.
static func how_name(how: String) -> String:
	if how.is_empty():
		return ""
	return word_of(StringName(HIT_PREFIX + how.to_upper()))


## The text of `key` with `args` put in its %d; a text with fewer of them (the
## scriptwriter's may drop one) gets the rest after it - never an error.
static func fmt(key: StringName, args: Array) -> String:
	var text := Strings.of(key)
	var slots := text.count("%") - 2 * text.count("%%")
	if slots == args.size():
		return text % args
	var rest := PackedStringArray()
	for arg: Variant in args:
		rest.append(str(arg))
	return text.replace("%d", "").strip_edges() + " " + " / ".join(rest)


## The text of `key`; "" when the table has none.
static func word_of(key: StringName) -> String:
	var text := Strings.of(key)
	return "" if text == String(key) else text


## The chambers' shots: «Импульс ×5 · Синтез ×2 · проклятая ×1», most first; "0" none.
static func shots_text(stats: Dictionary) -> String:
	var shots: Dictionary = stats.get("shots", {})
	if shots.is_empty():
		return "0"
	var modules: Array = shots.keys()
	modules.sort_custom(func(a: Variant, b: Variant) -> bool:
		return int(shots[a]) > int(shots[b]) or (int(shots[a]) == int(shots[b]) and String(a) < String(b)))
	var parts := PackedStringArray()
	for module: Variant in modules:
		parts.append("%s%s%s" % [module_name(String(module)), NB, TIMES % int(shots[module])])
	return SEP.join(parts)


## A module's short name; for "" (a record before §8яу.1: the cursed one's shot) its old word.
static func module_name(module: String) -> String:
	if module.is_empty():
		return Strings.of(SHOT_CURSED)
	if not ModuleDb.has(StringName(module)):
		return module
	var def := ModuleDb.get_def(StringName(module))
	return def.short if not def.short.is_empty() else def.title


## «3: пустая ×2 · заклинило ×1» - the count, then its reasons that have a word.
static func _reasons(total: int, by: Dictionary, prefix: String) -> String:
	var parts := PackedStringArray()
	var reasons: Array = by.keys()
	reasons.sort_custom(func(a: Variant, b: Variant) -> bool: return int(by[a]) > int(by[b]) or (int(by[a]) == int(by[b]) and String(a) < String(b)))
	for reason: Variant in reasons:
		var word := word_of(StringName(prefix + String(reason).to_upper()))
		if not word.is_empty():
			parts.append("%s%s%s" % [word, NB, TIMES % int(by[reason])])
	return str(total) + (": " + SEP.join(parts) if not parts.is_empty() else "")


func _row(caption: String, value: String) -> void:
	# The plate's rows a size smaller: it stays over the house's plate (§8яж.6).
	var font := UiStyle.FONT_BODY if mode == Mode.FULL else UiStyle.FONT_SMALL
	var left := PauseOverlay.ink_label(caption, font, PauseOverlay.PAPER_DIM)
	left.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	add_child(left)
	var right := PauseOverlay.ink_label(value, font, PauseOverlay.PAPER)
	right.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.custom_minimum_size.x = value_width
	add_child(right)


## All its text, row by row («caption: value»), for tests and the plate's text().
func get_text() -> String:
	var lines := PackedStringArray()
	var cells := get_children()
	for index in range(0, cells.size() - 1, 2):
		lines.append("%s: %s" % [(cells[index] as Label).text, (cells[index + 1] as Label).text])
	return "\n".join(lines)
