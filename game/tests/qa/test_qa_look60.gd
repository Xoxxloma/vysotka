## Acceptance, task 60.5-60.6 (af38d0fd, 472b0cb1; rules §8як.8, §8яу.40, 6fdb9067):
## - §8як.8 (the author: «броня в менюшке слева наползает на здоровье и выглядит некрасиво плюс знак +
##   перед числом убрать»): on the plate under the dial the armour a bare number, no «+», in its own
##   cell with a seam after the health; no text runs into the next for any health up to three figures;
## - §8яу.40 (the author: «шум при 80 психоза чуть меньше сделать рамку ... лучше добавить иногда
##   горизонтальных прострелов»): at 80 and over, now and then a streak of static across the screen,
##   6-16 px of 900, 0.18 s, on average once in 6 s at 80 (×0.6-1.4); below 80 none; with the screen's
##   glitches off (`psychosis/screen_glitch` 0) none, the frame on the edges still there.
## The plate read on its labels as drawn (their glyphs, not their boxes); the edges by ui/edge_noise.gd
## (is_on, is_streaking, streak_band).
extends "res://tests/qa/qa_fight51.gd"

const META18 := preload("res://tests/qa/test_qa_meta18.gd")
const EDGE_NOISE := preload("res://ui/edge_noise.gd")
var META_PATH: String = qa_meta_path("look60")
const PSY := {&"psychosis/floor_mode": 1.0, &"psychosis/base_normal": 0.0, &"psychosis/base_handmade": 0.0}
## §8яу.40.
const LIE_FROM := 80.0
const STREAK_SEC := 0.18
const EVERY_80 := 6.0
const STREAK_PX := Vector2(6.0, 16.0)


func pinned() -> Dictionary:
	return {&"psychosis/ladder": 1.0}


# --- §8як.8: the plate ---------------------------------------------------------------------------

## [left, right] of `label`'s text as drawn, in the screen's canvas.
static func _span(label: Label) -> Vector2:
	var font := label.get_theme_font(&"font")
	var size := label.get_theme_font_size(&"font_size")
	var width := font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var box := label.get_global_rect()
	var left := box.position.x
	match label.horizontal_alignment:
		HORIZONTAL_ALIGNMENT_CENTER:
			left += (box.size.x - width) * 0.5
		HORIZONTAL_ALIGNMENT_RIGHT:
			left += box.size.x - width
	return Vector2(left, left + width)


func _label(plate: Node, name: String) -> Label:
	return plate.find_child(name, true, false) as Label


## Health `max_hp`, then blows of `blows` each: at every step the armour bare and nothing on the plate
## running into its neighbour.
func _plate_case(run_seed: int, max_hp: float, blows: Array) -> void:
	MetaStore.path = META_PATH
	DirAccess.remove_absolute(ProjectSettings.globalize_path(META_PATH))
	MetaStore.set_steps(&"armor", 4)
	await start_main(run_seed, META18.CALM.merged({&"player/max_hp": max_hp}, true))
	await stage()
	await physics_frames(3)
	var plate: Node = overlay.get(&"hud").find_child("Plate", true, false)
	check(plate != null, "control: the plate under the dial")
	if plate == null:
		await finish()
		return
	var health := _label(plate, "Number")
	var most := _label(plate, "Max")
	var armour := _label(plate, "ArmorNumber")
	var dash := _label(plate, "DashNumber")
	check(health != null and most != null and armour != null and dash != null, "control: the plate's numbers")
	if health == null or most == null or armour == null or dash == null:
		await finish()
		return
	for blow: float in [0.0] + blows:
		if blow > 0.0:
			player.hurtbox.take_hit(HitInfo.make(blow, HitInfo.KIND_MELEE, null, Vector3.FORWARD))
			await game_seconds(0.8)
		await physics_frames(2)
		var shown := "%s%s | %s | %s" % [health.text, most.text, armour.text, dash.text]
		check(armour.is_visible_in_tree(), "§8як.8 the armour bought: its number shown (%s)" % shown)
		check(not armour.text.contains("+") and armour.text.is_valid_int(), "§8як.8 (60.5) the armour a bare number, no «+»: «%s»" % armour.text)
		var row: Array[Label] = [health, most, armour, dash]
		for i in row.size() - 1:
			var a := _span(row[i])
			var b := _span(row[i + 1])
			check(a.y <= b.x, "§8як.8 (60.5) «%s» ends before «%s» begins: %.1f / %.1f px (%s)" % [row[i].text, row[i + 1].text, a.y, b.x, shown])
		var caption := _label(armour.get_parent(), "Caption")
		if caption != null and caption.is_visible_in_tree():
			check(_span(most).y <= _span(caption).x, "§8як.8 (60.5) the armour's caption clear of the health: %.1f / %.1f px" % [_span(most).y, _span(caption).x])
	await finish()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(META_PATH))
	MetaStore.path = ""


## The armour 20 (four steps: 8/4/4/4) beside a health of 120 and of 999 at full, and after blows that
## take the armour down and the health to two and one figures.
func test_the_armour_a_bare_number_clear_of_the_health() -> bool:
	await _plate_case(60501, 120.0, [17.0, 105.0])
	await _plate_case(60502, 999.0, [3.0])
	return true


# --- §8яу.40: the streaks ------------------------------------------------------------------------

func _edges() -> Node:
	var arc := overlay.hud.psychosis_bar
	if arc == null:
		return null
	for node in arc.find_children("*", "", true, false):
		if node.get_script() == EDGE_NOISE:
			return node
	return null


## Psychosis held at `total` for `seconds`: the streaks seen [[their start, their length s, their
## height px]], and whether the edges' static was on at the end.
func _watch(total: float, seconds: float) -> Array:
	var edges := _edges()
	var streaks: Array[Array] = []
	var current: Array = []
	var until := clock.now + seconds
	while clock.now < until:
		drum.set_psychosis_total(total)
		await physics_frames(1)
		var on := edges != null and bool(edges.call(&"is_streaking"))
		if on and current.is_empty():
			var band: Vector2 = edges.call(&"streak_band")
			current = [clock.now, 0, band.y]
		if on:
			current[1] = int(current[1]) + 1
		elif not current.is_empty():
			streaks.append([current[0], int(current[1]) * TICK, current[2]])
			current = []
	return [streaks, edges != null and bool(edges.call(&"is_on"))]


func _fight(run_seed: int, knobs: Dictionary = {}) -> void:
	await _setup(run_seed, PSY.merged(knobs, true))
	var way := _open_way(7.0, 15)
	await _enemy(&"creep", _centre + (way if way != Vector3.ZERO else Vector3.RIGHT) * 7.0)
	place_player(_centre)


func test_streaks_at_80_and_over_never_below() -> bool:
	await _fight(60601)
	check(_edges() != null, "control: the edges' static under the dial's psychosis")
	var below: Array = await _watch(LIE_FROM - 1.0, 20.0)
	check((below[0] as Array).is_empty(), "§8яу.40 at 79 no streak in 20 s: %s" % [below[0]])
	var at: Array = await _watch(LIE_FROM, 36.0)
	var seen: Array = at[0]
	check(bool(at[1]), "§8яу.40 at 80 the static on the edges")
	# Once in 6 s on average, each wait x0.6-1.4: in 36 s (the first after the edges came in) 3-10.
	check(seen.size() >= 3 and seen.size() <= 10, "§8яу.40 at 80 a streak now and then, once in 6 s on average: %d in 36 s %s" % [seen.size(), seen])
	for s: Array in seen:
		check(float(s[1]) >= STREAK_SEC - 3.0 * TICK and float(s[1]) <= STREAK_SEC + 3.0 * TICK, "§8яу.40 a streak lasts 0.18 s: %.3f" % float(s[1]))
		check(float(s[2]) >= STREAK_PX.x - 0.01 and float(s[2]) <= STREAK_PX.y + 0.01, "§8яу.40 a streak 6-16 px of 900 high: %.1f" % float(s[2]))
	for i in range(1, seen.size()):
		var gap := float(seen[i][0]) - float(seen[i - 1][0])
		check(gap >= EVERY_80 * 0.6 - 0.1 and gap <= EVERY_80 * 1.4 + 0.1, "§8яу.40 at 80 between streaks 6 s x0.6-1.4: %.2f" % gap)
	await finish()
	return true


func test_no_streak_with_the_screen_s_glitches_off() -> bool:
	await _fight(60602, {&"psychosis/screen_glitch": 0.0})
	var off: Array = await _watch(95.0, 20.0)
	check((off[0] as Array).is_empty(), "§8яу.40 glitches off: no streak at 95 in 20 s: %s" % [off[0]])
	check(bool(off[1]), "§8яу.40 glitches off: the edges' frame still there")
	await finish()
	return true
