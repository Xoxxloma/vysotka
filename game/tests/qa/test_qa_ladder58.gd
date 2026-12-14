## Acceptance of batch 58, stage 2: the psychosis ladder (design.md §8яу.36-47, «Порог» §8л), in the real game
## (main.tscn on the drum's loop, keys where the hero acts). Every test names `psychosis/ladder` 1 (TestCase pins 0).
## - §8яу.36, 44: the steps come on at 20 / 40 / 60 / 80 of psychosis whole and pile up; the arc's four marks, the
##   passed lit; a step up - its sound and its caption PSY_STEP_* for 2 s, once a run a step, then the sound alone;
##   down (the ampoule, C) - its own sound. «Порог» bought twice moves all four to 30 / 50 / 70 / 90, the arc's
##   marks and the pause's table («Прокачка») with them.
## - §8яу.38-40: a creep hunting the hero - its walk ×1.15 from 40, its blow's damage ×1.15 from 60, its pause
##   after a blow ×0.67 from 80; its windup the same on every step (0.4 s, rules 7: «Резвые» never shorten it).
## - §8яу.42: in the Trio's room the boss herself - her walk and her pauses as on no step, her damage ×1.15; no
##   false zone in the boss's room.
## - §8яу.40: a false zone (80+, every 6 s): red, its static contour, on the hero or within 3 m of him, no blow (no
##   damage, nobody winding up, no windup's sound); never laid within 3 m of a real zone shown (an enemy's telegraph).
## - §8яу.40: every 4th enemy killed at 80+ stands up a phantom where it fell; a phantom killed leaves none.
##   §8яу.38: a room's waves bring phantoms 1, 2, 1, 2.
## - §8яу.39: «Подмена» at 60 - nothing that collides moves; the lamps with the flicker off (`access/flicker` 0)
##   dim by half, no blinking (the settings' «мерцание неона» off).
## - §8яу.36: `psychosis/ladder` 0 - the game as before batch 58 at 85: the creep's walk, blow and pause as at 0,
##   no false zone, no step's caption, the arc's two old marks, no swap, no static on the edges.
## Read by the code's names: the ladder's node (group psychosis_ladder: step()), the false zones (group lie_zones:
## radius, life, covers; their contour LieLook.CONTOUR_NAME), art/swap_look.gd (SwapLook: is_swapped),
## ui/edge_noise.gd (is_on), PsychosisArc (ladder_marks, step_lit), the pause's build screen (step_lines),
## Creep.State, Enemy.pace / rest_scale / tune, WaveDirector (is_running, wave_index, enemy_spawned),
## Phantom.is_phantom, DrumController (set_psychosis_total, ampoules_left), Settings.set_flicker.
extends "res://tests/qa/qa_fight51.gd"

const LIE_LOOK := preload("res://art/lie_look.gd")
const EDGE_NOISE := preload("res://ui/edge_noise.gd")
const LADDER_GROUP := &"psychosis_ladder"
const LIE_GROUP := &"lie_zones"
const PSY := {
	&"psychosis/floor_mode": 1.0, &"psychosis/base_normal": 0.0, &"psychosis/base_handmade": 0.0,
}
## §8яу.36: the four steps.
const STEPS: Array[float] = [20.0, 40.0, 60.0, 80.0]
const CAPTIONS: Array[StringName] = [&"PSY_STEP_NOISE", &"PSY_STEP_DOUBLE", &"PSY_STEP_SWAP", &"PSY_STEP_LIE"]
## §8яу.44: a step's caption 2 s; the sounds up and down (the rules' [РЕШЕНИЕ] under §8яу.46).
const CAPTION_SEC := 2.0
const UP_SOUND := &"psy_threshold"
const DOWN_SOUND := &"slowtime_end"
## §8яу.38-40.
const HASTE := 1.15
const ANGRY := 1.15
const REST := 0.67
## Rules 7 (qa_base RULES): the creep's windup, its pause after the lunge, its blow.
const CREEP_WINDUP := 0.4
const CREEP_RECOVERY := 0.4
const CREEP_DAMAGE := 8.0
## §8яу.40: a false zone every 6 s, 3 m off a real one; laid on the hero or within 3 m of him (the [РЕШЕНИЕ]).
const LIE_EVERY := 6.0
const LIE_GAP := 3.0
const LIE_REACH := 3.0
## §8яу.40: every 4th killed.
const GHOST_EVERY := 4
## §8л «Порог»: +5 a step (two steps: 30 / 50 / 70 / 90).
const THRESHOLD_STEP := 5.0
## §8яу.39: the lamps with the flicker off - half, steady.
const LAMP_DIM := 0.5
## A frame's slack on a measured time.
const SLACK := 1.5 / 60.0

var _sounds: Array[Array] = []
var _step_captions: Array[Array] = []


func pinned() -> Dictionary:
	return {&"psychosis/ladder": 1.0}


func _on_sfx(id: StringName, at: Vector3) -> void:
	_sounds.append([id, at, clock.now if clock != null else 0.0])


func _on_caption_for(text: String, kind: StringName, seconds: float) -> void:
	_step_captions.append([text, kind, seconds])


func _listen_more(on: bool) -> void:
	for pair: Array in [[Events.sfx, _on_sfx], [Events.caption_requested_for, _on_caption_for]]:
		var event: Signal = pair[0]
		var call: Callable = pair[1]
		if on and not event.is_connected(call):
			event.connect(call)
		elif not on and event.is_connected(call):
			event.disconnect(call)


func _start(run_seed: int, knobs: Dictionary = {}) -> void:
	_sounds.clear()
	_step_captions.clear()
	_listen_more(true)
	await _setup(run_seed, PSY.merged(knobs, true))


func _done() -> void:
	_listen_more(false)
	await finish()


func _ladder() -> Node:
	return tree.get_first_node_in_group(LADDER_GROUP)


func _step() -> int:
	var node := _ladder()
	return int(node.call(&"step")) if node != null else 0


func _arc() -> PsychosisArc:
	return overlay.hud.psychosis_bar as PsychosisArc


## Psychosis at `total` and a few ticks for the ladder and the HUD.
func _psy(total: float, ticks: int = 3) -> void:
	drum.set_psychosis_total(total)
	await physics_frames(ticks)


## Psychosis held at `total` for `seconds` of the game.
func _hold(total: float, seconds: float) -> void:
	var until := clock.now + seconds
	while clock.now < until:
		drum.set_psychosis_total(total)
		await physics_frames(1)


func _lies() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for node in tree.get_nodes_in_group(LIE_GROUP):
		if node is Node3D and not node.is_queued_for_deletion() and main.is_ancestor_of(node):
			out.append(node as Node3D)
	return out


func _sounds_since(from: int, id: StringName) -> int:
	var count := 0
	for i in range(from, _sounds.size()):
		if _sounds[i][0] == id:
			count += 1
	return count


## The real zones on the floor now (XZ rectangles): every visible enemy telegraph but a false zone's own.
func _real_zones() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for node in main.find_children("*", "MeshInstance3D", true, false):
		var mark := node as Telegraph
		if mark == null or not mark.is_visible_in_tree() or mark.mesh == null:
			continue
		var lie := false
		for zone in _lies():
			lie = lie or zone.is_ancestor_of(mark)
		if lie:
			continue
		var box := mark.global_transform * mark.get_aabb()
		if box.size.x > 0.0 or box.size.z > 0.0:
			out.append(Rect2(box.position.x, box.position.z, box.size.x, box.size.z))
	return out


## The gap (m) between a circle and a rectangle on XZ, edge to edge (negative: they overlap).
static func _gap(centre: Vector3, radius: float, rect: Rect2) -> float:
	var near := Vector2(clampf(centre.x, rect.position.x, rect.end.x), clampf(centre.z, rect.position.y, rect.end.y))
	return near.distance_to(Vector2(centre.x, centre.z)) - radius


# --- a creep measured on a step -------------------------------------------------------------------

## A creep hunting the hero from 7 m at psychosis `total`: its walk (m/s while it closes in, farther than 3.5 m),
## its windups and its pauses after the lunge (s, two of each), the blows it dealt him.
func _creep_on(total: float, way: Vector3, length: float) -> Dictionary:
	await _psy(total)
	place_player(_centre)
	var creep := spawn(&"creep", _centre + way * length, true)
	var until := clock.now + 1.5
	while not creep.is_active() and clock.now < until:
		drum.set_psychosis_total(total)
		await physics_frames(1)
	creep.global_position = _centre + way * length
	creep.clear_knockback()
	var hits_from := player_hits.size()
	var speeds: Array[float] = []
	var windups: Array[float] = []
	var rests: Array[float] = []
	var state := int(creep.get(&"state"))
	var since := clock.now
	var at := creep.global_position
	var was := clock.now
	until = clock.now + 6.0
	while clock.now < until and (windups.size() < 2 or rests.size() < 2):
		drum.set_psychosis_total(total)
		place_player(_centre)
		await physics_frames(1)
		var now := int(creep.get(&"state"))
		var step := clock.now - was
		if now == Creep.State.CHASE and state == Creep.State.CHASE and step > 0.0 and flat_distance(creep.global_position, _centre) > 3.5:
			speeds.append(flat_distance(creep.global_position, at) / step)
		if now != state:
			if state == Creep.State.WINDUP and now == Creep.State.LUNGE:
				windups.append(clock.now - since)
			elif state == Creep.State.RECOVERY:
				rests.append(clock.now - since)
			state = now
			since = clock.now
		at = creep.global_position
		was = clock.now
	var blows: Array[float] = []
	for i in range(hits_from, player_hits.size()):
		if player_hits[i].source == creep:
			blows.append(player_hits[i].amount)
	var pace := creep.pace()
	creep.queue_free()
	await physics_frames(2)
	var mean := 0.0
	for speed in speeds:
		mean += speed / float(maxi(speeds.size(), 1))
	return {"speed": mean, "frames": speeds.size(), "windups": windups, "rests": rests, "blows": blows, "pace": pace}


## The numbers of `got` against the expected walk factor, pause factor, damage factor (`walk0` the walk at 0).
func _check_creep(got: Dictionary, walk0: float, walk: float, rest: float, damage: float, label: String) -> void:
	check(int(got["frames"]) >= 10, "control %s: the creep's walk measured (%d frames)" % [label, got["frames"]])
	if walk0 > 0.0:
		check_near(float(got["speed"]) / walk0, walk, "§8яу.38 %s: the creep walks ×%.2f of its walk at 0 (%.2f / %.2f m/s)" % [label, walk, got["speed"], walk0], 0.03)
	var windups: Array[float] = got["windups"]
	var rests: Array[float] = got["rests"]
	var blows: Array[float] = got["blows"]
	check(windups.size() >= 2 and rests.size() >= 2, "control %s: two windups and two pauses measured: %s / %s" % [label, windups, rests])
	for windup in windups:
		check_near(windup, CREEP_WINDUP, "§8яу.38 %s: the windup %.1f s on every step (no shorter): %.3f" % [label, CREEP_WINDUP, windup], SLACK)
	for pause in rests:
		check_near(pause, CREEP_RECOVERY * rest, "§8яу.40 %s: the pause after a blow %.3f s (×%.2f): %.3f" % [label, CREEP_RECOVERY * rest, rest, pause], SLACK)
	check(not blows.is_empty(), "control %s: the creep's blow landed on the hero" % label)
	for blow in blows:
		check_near(blow, CREEP_DAMAGE * damage, "§8яу.39 %s: the creep's blow %.1f (×%.2f)" % [label, CREEP_DAMAGE * damage, damage], 0.01)


## §8яу.36-40: a creep on psychosis 0, 45, 65, 85 - the walk ×1.15 from «Двоение», the blow ×1.15 from «Подмена»,
## the pause ×0.67 from «Ложь», piling up; the windup 0.4 s all along.
func test_the_enemies_by_step_walk_blow_pause_the_windup_never_shorter() -> bool:
	await _start(58201, {&"creep/damage": CREEP_DAMAGE})
	await stage()
	var length := 7.0
	var way := _open_way(length + 0.5, 15)
	if way == Vector3.ZERO:
		length = 5.5
		way = _open_way(length + 0.5, 15)
	check(way != Vector3.ZERO, "control: %.1f m of open floor from the centre" % length)
	if way == Vector3.ZERO:
		await _done()
		return true
	var zero := await _creep_on(0.0, way, length)
	check_eq(_step(), 0, "control: psychosis 0 - no step")
	_check_creep(zero, 0.0, 1.0, 1.0, 1.0, "psychosis 0")
	var walk0 := float(zero["speed"])
	var rows := [[45.0, 2, HASTE, 1.0, 1.0], [65.0, 3, HASTE, 1.0, ANGRY], [85.0, 4, HASTE, REST, ANGRY]]
	for row: Array in rows:
		var got := await _creep_on(row[0], way, length)
		check_eq(_step(), row[1], "§8яу.36 psychosis %d: step %d" % [row[0], row[1]])
		_check_creep(got, walk0, row[2], row[3], row[4], "psychosis %d" % row[0])
	await _done()
	return true


# --- the steps, their marks, captions and sounds ------------------------------------------------------

## §8яу.36, 44: the steps by psychosis at 20 / 40 / 60 / 80, one more at each; the arc's four marks, the passed
## lit; up - the sound and the caption for 2 s, once a run; down by the ampoule (C) - its sound.
func test_the_steps_come_on_at_20_40_60_80_and_pile_up_seen_and_heard() -> bool:
	await _start(58202)
	await stage()
	var keep := await _enemy(&"creep", _centre + Vector3(6.0, 0.0, 0.0))
	var arc := _arc()
	check(_ladder() != null, "control: the ladder's node in the game")
	check(arc != null, "control: the psychosis arc on the HUD")
	if _ladder() == null or arc == null:
		await _done()
		return true
	check_eq(arc.ladder_marks(), STEPS, "§8яу.44 the arc's four marks at 20 / 40 / 60 / 80 (no 70)")
	var rows := [[0.0, 0], [19.0, 0], [20.0, 1], [39.0, 1], [40.0, 2], [59.0, 2], [60.0, 3], [79.0, 3], [80.0, 4], [95.0, 4]]
	var last := 0
	for row: Array in rows:
		var sounds := _sounds.size()
		var shown := _step_captions.size()
		await _psy(row[0])
		var step: int = row[1]
		check_eq(_step(), step, "§8яу.36 psychosis %d: step %d" % [row[0], step])
		for i in 4:
			check_eq(arc.step_lit(i), i < step, "§8яу.44 psychosis %d: the mark %d %s" % [row[0], STEPS[i], "lit" if i < step else "dim"])
		if step > last:
			check_eq(_sounds_since(sounds, UP_SOUND), 1, "§8яу.44 the step %d: one sound up" % step)
			var texts := _step_captions.slice(shown)
			check(texts.size() == 1 and texts[0][0] == Strings.of(CAPTIONS[step - 1]) and is_equal_approx(float(texts[0][2]), CAPTION_SEC),
					"§8яу.44 the step %d: its caption «%s» for 2 s: %s" % [step, Strings.of(CAPTIONS[step - 1]), texts])
		else:
			check_eq(_sounds_since(sounds, UP_SOUND), 0, "psychosis %d: no step up, no sound" % row[0])
		last = step
	# The ampoule (C): psychosis to its floor - below 20, step 0, the sound down.
	check(drum.ampoules_left() > 0, "control: an ampoule to prick")
	var before := _sounds.size()
	await tap(&"ampoule")
	await physics_frames(3)
	check(drum.psychosis_total() < STEPS[0], "control: the ampoule took psychosis down to its floor (%.1f)" % drum.psychosis_total())
	check_eq(_step(), 0, "§8яу.36 after the ampoule: step 0")
	check_eq(_sounds_since(before, DOWN_SOUND), 1, "§8яу.44 a step down (the ampoule): its own sound")
	check_eq(_sounds_since(before, UP_SOUND), 0, "§8яу.44 down: not the sound up")
	for i in 4:
		check(not arc.step_lit(i), "§8яу.44 after the ampoule: the mark %d dim" % STEPS[i])
	# Up again in the same run: the sound, no caption.
	var shown := _step_captions.size()
	before = _sounds.size()
	await _psy(65.0)
	check_eq(_step(), 3, "control: psychosis 65 - step 3 again")
	check(_sounds_since(before, UP_SOUND) >= 1, "§8яу.44 up again: the sound")
	check_eq(_step_captions.size(), shown, "§8яу.44 up again in the run: no caption (once a run a step)")
	kill(keep)
	await _done()
	return true


## §8л «Порог» (with the ladder, §8яу.36): two steps bought move all four to 30 / 50 / 70 / 90 - the steps, the
## arc's marks, the pause's table under «Прокачка» (Esc, the button).
func test_threshold_twice_moves_all_four_steps_the_marks_and_the_table() -> bool:
	MetaStore.set_steps(&"threshold", 2)
	await _start(58203, {&"meta/perks": 1.0, &"meta/enabled": 1.0})
	await stage()
	var keep := await _enemy(&"creep", _centre + Vector3(6.0, 0.0, 0.0))
	var moved: Array[float] = []
	for value in STEPS:
		moved.append(value + 2.0 * THRESHOLD_STEP)
	var arc := _arc()
	check(arc != null and arc.ladder_marks() == moved, "§8л «Порог» 2: the arc's marks at 30 / 50 / 70 / 90: %s" % [arc.ladder_marks() if arc != null else []])
	for i in 4:
		await _psy(moved[i] - 1.0)
		check_eq(_step(), i, "§8л «Порог» 2: psychosis %d - step %d" % [moved[i] - 1.0, i])
		await _psy(moved[i])
		check_eq(_step(), i + 1, "§8л «Порог» 2: psychosis %d - step %d" % [moved[i], i + 1])
	# The table in the pause: «Прокачка».
	await _psy(55.0)
	await press_key(KEY_ESCAPE)
	await frames(2)
	var pause := main.get_node(^"PauseOverlay") as PauseOverlay
	var button := pause.find_child("Build", true, false) as Button
	check(button != null, "control: «Прокачка» in the pause")
	if button != null:
		await click(button)
		await frames(3)
	check(pause.is_build_open(), "control: «Прокачка» open")
	var lines: Array = pause.build_screen().step_lines()
	check_eq(lines.size(), 6, "§8яу.44 the pause's table: a title, four steps, a note: %s" % [lines])
	if lines.size() == 6:
		check_eq(lines[0], "Ступени психоза", "§8яу.44 the table's title")
		var names := ["ШУМ", "ДВОЕНИЕ", "ПОДМЕНА", "ЛОЖЬ"]
		for i in 4:
			var row := String(lines[i + 1])
			check(row.begins_with("%d · %s" % [moved[i], names[i]]), "§8л «Порог» 2, §8яу.44: the table's step %d at %d: «%s»" % [i + 1, moved[i], row.get_slice("\n", 0)])
		var lie := String(lines[4])
		check(lie.contains("каждый четвёртый убитый оставляет фантома") and lie.contains("белом шуме"), "§8яу.40 the table's «Ложь»: «%s»" % lie)
		# ДЕФЕКТ Q-37 (cbba7e29, the scriptwriter's PSY_TABLE_LIE): the table says the screen's edges darken;
		# §8яу.40 (the author, 14 December, c463024b): static on the edges, no dark. Pinned as it is; once the
		# line says static, flip this check.
		check(lie.contains("края экрана темнеют"), "ДЕФЕКТ Q-37: the table's «Ложь» still says «края экрана темнеют» (§8яу.40: помехи по краям): «%s»" % lie)
		check(String(lines[5]).contains("Ступени копятся"), "§8яу.36 the table's note: the steps pile up")
	await press_key(KEY_ESCAPE)
	await frames(2)
	await press_key(KEY_ESCAPE)
	await frames(3)
	tree.paused = false
	kill(keep)
	MetaStore.set_steps(&"threshold", 0)
	await _done()
	return true


# --- the false zones -----------------------------------------------------------------------------------

## §8яу.40: at 85 in a fight with one enemy standing far off - a false zone within 6 s, the next 6 s after it:
## red (a telegraph), its static contour, on the hero or within 3 m of him; no damage to him standing in it,
## nobody winding up, no windup's sound, its life out - gone; the static on the screen's edges at 80+.
func test_a_false_zone_every_6_s_by_the_hero_no_blow_no_source() -> bool:
	await _start(58204, {&"creep/damage": CREEP_DAMAGE})
	await stage()
	var way := _open_way(7.0, 15)
	var keep := await _enemy(&"creep", _centre + (way if way != Vector3.ZERO else Vector3.RIGHT) * 7.0)
	place_player(_centre)
	var hp := player.health.hp
	var from := _sounds.size()
	var started := clock.now
	var times: Array[float] = []
	var seen: Dictionary = {}
	var checked := 0
	while clock.now < started + 2.0 * LIE_EVERY + 1.5:
		drum.set_psychosis_total(85.0)
		place_player(_centre)
		await physics_frames(1)
		for zone in _lies():
			if seen.has(zone.get_instance_id()):
				continue
			seen[zone.get_instance_id()] = true
			times.append(clock.now - started)
			if checked > 0:
				continue
			checked += 1
			var radius := float(zone.get(&"radius"))
			check(flat_distance(zone.global_position, player.global_position) <= LIE_REACH + 0.01, "§8яу.40 the false zone on the hero or within 3 m: %.2f m" % flat_distance(zone.global_position, player.global_position))
			var mark := zone.find_children("*", "MeshInstance3D", true, false).filter(func(node: Node) -> bool: return node is Telegraph)
			check(not mark.is_empty() and (mark[0] as Telegraph).is_visible_in_tree(), "§8яу.40 the false zone drawn as a red zone of a blow (a telegraph)")
			await physics_frames(2)
			var contour := zone.get_node_or_null(NodePath(LIE_LOOK.CONTOUR_NAME)) as MeshInstance3D if is_instance_valid(zone) else null
			check(contour != null and contour.is_visible_in_tree(), "§8яу.40 its static contour round it")
			var edges := _edge_noise()
			check(edges != null and bool(edges.call(&"is_on")), "§8яу.40 80+: static on the screen's edges")
			# The hero stands in it to its end: no blow, nobody winding up, no windup's sound.
			var covered := is_instance_valid(zone) and bool(zone.call(&"covers", player.global_position))
			var life := float(zone.get(&"life")) if is_instance_valid(zone) else 0.0
			var winding := false
			var until := clock.now + life + 0.3
			if not covered and is_instance_valid(zone):
				place_player(zone.global_position)
			while clock.now < until:
				drum.set_psychosis_total(85.0)
				await physics_frames(1)
				winding = winding or int(keep.get(&"state")) in [Creep.State.WINDUP, Creep.State.LUNGE]
			check_near(player.health.hp, hp, "§8яу.40 no damage to the hero standing in the false zone (radius %.1f)" % radius, 0.001)
			check(not winding, "§8яу.40 no enemy winding up before it (no source)")
			var windup_sounds: Array = _sounds.slice(from).filter(func(row: Array) -> bool: return String(row[0]).contains("windup"))
			check(windup_sounds.is_empty(), "§8яу.40 no windup's sound with it: %s" % [windup_sounds])
			check(not is_instance_valid(zone) or zone.is_queued_for_deletion(), "§8яу.40 its life out - gone")
	check(times.size() >= 2, "§8яу.40 false zones at 85 in a fight: %s" % [times])
	if times.size() >= 2:
		check(times[0] <= LIE_EVERY + 0.1, "§8яу.40 the first within 6 s: %.2f" % times[0])
		check_near(times[1] - times[0], LIE_EVERY, "§8яу.40 one every 6 s: %s" % [times], 0.05)
	kill(keep)
	await _done()
	return true


func _edge_noise() -> Node:
	var arc := _arc()
	if arc == null:
		return null
	for node in arc.find_children("*", "", true, false):
		if node.get_script() == EDGE_NOISE:
			return node
	return null


## §8яу.40: a creep winding up on a decoy off the hero again and again for 30 s at 85: every false zone laid then
## is 3 m or more off every real zone shown (the telegraphs' rectangles, edge to edge).
func test_a_false_zone_never_within_3_m_of_a_real_one() -> bool:
	await _start(58205, {&"creep/damage": 0.0})
	await stage()
	var length := 9.5
	var way := _open_way(length, 15)
	while way == Vector3.ZERO and length > 6.0:
		length -= 1.0
		way = _open_way(length, 15)
	check(way != Vector3.ZERO, "control: %.1f m of open floor" % length)
	if way == Vector3.ZERO:
		await _done()
		return true
	var decoy := Node3D.new()
	decoy.name = "Decoy"
	add_node(decoy)
	decoy.global_position = _centre + way * (length * 0.6)
	var creep := spawn(&"creep", _centre + way * length, false)
	creep.setup(decoy, arena.nav)
	place_player(_centre)
	var seen: Dictionary = {}
	var near_real := 0
	var gaps: Array[float] = []
	var until := clock.now + 32.0
	while clock.now < until:
		drum.set_psychosis_total(85.0)
		place_player(_centre)
		await physics_frames(1)
		for zone in _lies():
			if seen.has(zone.get_instance_id()):
				continue
			seen[zone.get_instance_id()] = true
			var real := _real_zones()
			if real.is_empty():
				continue
			near_real += 1
			var gap := INF
			for rect in real:
				gap = minf(gap, _gap(zone.global_position, float(zone.get(&"radius")), rect))
			gaps.append(gap)
	check(int(creep.get(&"state")) != Creep.State.IDLE, "control: the creep went for the decoy")
	check(near_real >= 2, "control: false zones laid while a real zone was shown: %d of %d" % [near_real, seen.size()])
	for gap in gaps:
		check(gap >= LIE_GAP - 0.01, "§8яу.40 a false zone never within 3 m of a real one: %.2f m" % gap)
	creep.queue_free()
	decoy.queue_free()
	await _done()
	return true


# --- the boss --------------------------------------------------------------------------------------------

## §8яу.42: the Trio's room at 85 - her walk and her pauses as at 0, her damage ×1.15 (as at 0 ×1.15); a helper
## of hers by every step; no false zone in her room in 14 s of her fight.
func test_the_boss_takes_only_angry_and_her_room_no_false_zones() -> bool:
	await _start(58206)
	await stage()
	var room := 0
	for index in director.run.tier.size():
		if director.run.tier.type_of(index + 1) == TierPlan.BOSS:
			room = index + 1
	check(room > 0, "control: tier 1's boss room")
	if room == 0:
		await _done()
		return true
	director.run.room = room
	director.call(&"_start_tier_room")
	await physics_frames(5)
	var boss: Enemy = null
	var until := clock.now + 3.0
	while boss == null and clock.now < until:
		for node in tree.get_nodes_in_group(Enemy.GROUP):
			if node is Boss and main.is_ancestor_of(node):
				boss = node as Enemy
		await physics_frames(1)
	check(boss != null, "control: the Trio in her room")
	if boss == null:
		await _done()
		return true
	place_player(boss.global_position + Vector3(4.0, 0.0, 0.0))
	await _psy(0.0)
	var keys := [&"boss/cook/ladle_damage", &"boss/cleaner/sweep_damage", &"boss/concierge/keys_damage"]
	var calm: Array[float] = []
	for key: StringName in keys:
		calm.append(boss.tune(key))
	check_near(boss.pace(), 1.0, "control: her walk ×1 at 0", 0.0001)
	check_near(boss.rest_scale(), 1.0, "control: her pauses ×1 at 0", 0.0001)
	await _psy(85.0)
	check_eq(_step(), 4, "control: step 4 in her room")
	check_near(boss.pace(), 1.0, "§8яу.42 at 85 her walk untouched (no «Резвые»)", 0.0001)
	check_near(boss.rest_scale(), 1.0, "§8яу.42 at 85 her pauses untouched (no «Без передышки»)", 0.0001)
	for i in keys.size():
		check_near(boss.tune(keys[i]) / calm[i], ANGRY, "§8яу.42 at 85 «Злые» on her: `%s` ×1.15" % keys[i], 0.0001)
	# 14 s of her fight at 85: no false zone; a helper's walk if one comes.
	var lies := 0
	var helper_paces: Array[float] = []
	until = clock.now + 14.0
	while clock.now < until:
		drum.set_psychosis_total(85.0)
		await physics_frames(1)
		lies += _lies().size()
		for node in tree.get_nodes_in_group(Enemy.GROUP):
			if node != boss and node is Enemy and main.is_ancestor_of(node) and (node as Enemy).is_active() and helper_paces.size() < 3:
				helper_paces.append((node as Enemy).pace())
	check(drum.combat_active, "control: her fight on all along")
	check_eq(lies, 0, "§8яу.40 no false zone in the boss's room (14 s at 85)")
	for pace in helper_paces:
		check(pace >= HASTE - 0.001, "§8яу.42 her helpers by every step: ×%.2f" % pace)
	await _done()
	return true


# --- the phantoms of «Двоение» and «Без передышки» -------------------------------------------------------

## §8яу.40, 38: the rooms fought at 85 (their waves as they come; every enemy killed in turn): each 4th killed that
## is no phantom stands up a phantom where it fell while the room fights; the others none; a phantom killed - none;
## a room's waves bring phantoms 1, 2, 1, 2.
func test_every_4th_killed_leaves_a_phantom_and_the_waves_bring_1_2_1_2() -> bool:
	_sounds.clear()
	_step_captions.clear()
	_listen_more(true)
	await start_main(58207, LOOP.merged(PSY, true))
	no_hit_stop()
	await physics_frames(3)
	var until := clock.now + 3.0
	while not waves.is_running() and clock.now < until:
		await physics_frames(1)
	check(waves.is_running(), "control: room 1's waves on")
	# [instance id, the room, its wave, a phantom, where]
	var spawned: Array[Array] = []
	var on_spawn := func(enemy: Node3D) -> void:
		spawned.append([enemy.get_instance_id(), director.run.room, waves.wave_index, Phantom.is_phantom(enemy), enemy.global_position])
	waves.enemy_spawned.connect(on_spawn)
	# [stood up (phantoms where it fell), the room still fighting after it]
	var kills: Array[Array] = []
	var ghosts_of_phantoms := 0
	var killed_phantoms := 0
	var ghost_ids: Dictionary = {}
	until = clock.now + 150.0
	var rooms := 0
	while clock.now < until and (kills.size() < 3 * GHOST_EVERY or _phantom_waves(spawned, ghost_ids) < 4) and rooms < 4:
		drum.set_psychosis_total(85.0)
		await physics_frames(1)
		if not waves.is_running():
			if director.state == RunDirector.State.FIGHT:
				continue
			rooms += 1
			if not await _next_room():
				break
			continue
		# The phantoms first (each checked for one it leaves), then the others in turn.
		var target: Enemy = null
		for node in waves.get_enemies():
			var enemy := node as Enemy
			if enemy != null and enemy.is_active() and not enemy.health.is_dead() and not enemy.is_queued_for_deletion():
				if target == null or (Phantom.is_phantom(enemy) and not Phantom.is_phantom(target)):
					target = enemy
		if target == null:
			continue
		var phantom := Phantom.is_phantom(target)
		var at := target.global_position
		var count := spawned.size()
		kill(target)
		var wait := clock.now + 0.6
		while clock.now < wait:
			drum.set_psychosis_total(85.0)
			await physics_frames(1)
		var stood := 0
		for i in range(count, spawned.size()):
			var row: Array = spawned[i]
			if bool(row[3]) and flat_distance(row[4], at) < 1.5:
				stood += 1
				ghost_ids[int(row[0])] = true
		if phantom:
			killed_phantoms += 1
			ghosts_of_phantoms += stood
		else:
			kills.append([stood, waves.is_running()])
	waves.enemy_spawned.disconnect(on_spawn)
	print("ladder58 ghosts: kills %s, phantoms killed %d, rooms %d, spawned phantoms %s" % [kills, killed_phantoms, rooms, spawned.filter(func(row: Array) -> bool: return bool(row[3])).map(func(row: Array) -> String: return "%d/%d%s" % [row[1], row[2], "g" if ghost_ids.has(int(row[0])) else ""])])
	_check_ghosts(kills, killed_phantoms, ghosts_of_phantoms)
	_check_wave_phantoms(spawned, ghost_ids)
	await _done()
	return true


## §8яу.40: `kills` ([phantoms stood up where it fell, its room still fighting] each, in turn): every 4th one
## while its room fought - one, the others none; the phantoms killed left none.
func _check_ghosts(kills: Array[Array], killed_phantoms: int, ghosts_of_phantoms: int) -> void:
	check(kills.size() >= 2 * GHOST_EVERY, "control: %d enemies killed (8 at least)" % kills.size())
	var shown: Array[String] = []
	var fourth_seen := 0
	for i in kills.size():
		var n := i + 1
		var stood: int = kills[i][0]
		shown.append("%d:%d%s" % [n, stood, "" if bool(kills[i][1]) else "(room over)"])
		if n % GHOST_EVERY == 0 and bool(kills[i][1]):
			fourth_seen += 1
			check_eq(stood, 1, "§8яу.40 the %dth killed: a phantom where it fell (%s)" % [n, ", ".join(shown)])
		elif n % GHOST_EVERY != 0:
			check_eq(stood, 0, "§8яу.40 the %dth killed: no phantom" % n)
	check(fourth_seen >= 2, "control: two 4th kills while their room fought (%d)" % fourth_seen)
	check(killed_phantoms >= 1, "control: phantoms killed too (%d)" % killed_phantoms)
	check_eq(ghosts_of_phantoms, 0, "§8яу.40 a phantom killed leaves no phantom (%d killed)" % killed_phantoms)


## §8яу.38: the waves' phantoms (not the ones the killed left), room by room: 1, 2, 1, 2 by its waves.
func _check_wave_phantoms(spawned: Array[Array], ghost_ids: Dictionary) -> void:
	var by_wave: Dictionary = {}
	for row: Array in spawned:
		if bool(row[3]) and not ghost_ids.has(int(row[0])):
			var key := Vector2i(int(row[1]), int(row[2]))
			by_wave[key] = int(by_wave.get(key, 0)) + 1
	var keys: Array = by_wave.keys()
	keys.sort()
	var turn := {}
	var waves_seen := 0
	for key: Vector2i in keys:
		var index: int = turn.get(key.x, 0)
		turn[key.x] = index + 1
		waves_seen += 1
		check_eq(by_wave[key], 1 if index % 2 == 0 else 2, "§8яу.38 room %d's wave %d: the phantoms by turns 1, 2, 1, 2: %s" % [key.x, key.y, by_wave])
	check(waves_seen >= 2, "control: two waves or more with phantoms: %s" % [by_wave])


## The waves with phantoms of their own so far (not the ones the killed left).
static func _phantom_waves(spawned: Array[Array], ghost_ids: Dictionary) -> int:
	var seen: Dictionary = {}
	for row: Array in spawned:
		if bool(row[3]) and not ghost_ids.has(int(row[0])):
			seen[Vector2i(int(row[1]), int(row[2]))] = true
	return seen.size()


## Through the room's open door on: true when a door took the hero.
func _next_room() -> bool:
	for kind: StringName in [Door.KIND_NEXT, Door.KIND_FIGHT, Door.KIND_STAIRS, Door.KIND_VENT, Door.KIND_FLATS, Door.KIND_REST]:
		if door_of(kind) != null:
			return await walk_through(kind, 3.0)
	return false


# --- «Подмена»: nothing that collides moves; the lamps -----------------------------------------------------

## The world transforms of every body and shape of the room (not the hero's, not the enemies').
func _solid() -> Dictionary:
	var out: Dictionary = {}
	for node in arena.find_children("*", "Node3D", true, false):
		if not (node is CollisionObject3D or node is CollisionShape3D):
			continue
		var skip := false
		var up: Node = node
		while up != null and up != arena:
			skip = skip or up is Enemy or up is Player
			up = up.get_parent()
		if not skip:
			out[node.get_instance_id()] = [node, (node as Node3D).global_transform]
	return out


## §8яу.39: at 60 the room swaps; every body and collision shape of the room stays where it was; with the
## flicker off (the settings' «мерцание неона», §8н.4: `access/flicker`) the lamps dim by half and stay so.
func test_the_swap_moves_nothing_that_collides_and_its_lamps_dim_steady_with_no_flicker() -> bool:
	# The settings' «мерцание неона» off, as the player turns it (Settings.set_flicker: `light/flicker` 0).
	var settings := tree.root.get_node(^"Settings")
	settings.call(&"set_flicker", false)
	await _start(58208)
	await stage()
	var keep := await _enemy(&"creep", _centre + Vector3(6.0, 0.0, 0.0))
	var before := _solid()
	check(before.size() >= 4, "control: the room's bodies and shapes (%d)" % before.size())
	var lamps: Array[Light3D] = []
	var colours: Array[Color] = []
	for node in arena.find_children("*", "Light3D", true, false):
		if not (node is DirectionalLight3D):
			lamps.append(node as Light3D)
			colours.append((node as Light3D).light_color)
	await _hold(65.0, 2.0)
	var swap := main.find_child("SwapLook", true, false)
	check(swap != null and bool(swap.call(&"is_swapped")), "control: §8яу.39 the room swapped at 65")
	var seen: Dictionary = {}
	for i in lamps.size():
		seen[i] = []
	var until := clock.now + 3.0
	while clock.now < until:
		drum.set_psychosis_total(65.0)
		await physics_frames(1)
		for i in lamps.size():
			if is_instance_valid(lamps[i]):
				(seen[i] as Array).append(lamps[i].light_color)
	var dimmed := 0
	for i in lamps.size():
		var shades: Array = seen[i]
		if shades.is_empty():
			continue
		var steady := true
		for shade: Color in shades:
			steady = steady and shade.is_equal_approx(shades[0])
		check(steady, "§8яу.39 flicker off: the lamp %s steady (no blinking)" % lamps[i].name)
		var base := colours[i]
		var now: Color = shades[0]
		if base.r + base.g + base.b > 0.0:
			dimmed += 1
			check_near((now.r + now.g + now.b) / (base.r + base.g + base.b), LAMP_DIM, "§8яу.39 flicker off: the lamp %s dimmed by half" % lamps[i].name, 0.01)
	check(lamps.is_empty() or dimmed > 0, "control: lamps measured (%d)" % lamps.size())
	var after := _solid()
	var moved: Array[String] = []
	for id: int in before:
		var row: Array = before[id]
		if not is_instance_valid(row[0]):
			moved.append("%s gone" % id)
			continue
		var was: Transform3D = row[1]
		if not (row[0] as Node3D).global_transform.is_equal_approx(was):
			moved.append(String((row[0] as Node).get_path()))
	for id: int in after:
		if not before.has(id):
			moved.append("%s new" % (after[id][0] as Node).get_path())
	check(moved.is_empty(), "§8яу.39 «Подмена»: nothing that collides moves (%d): %s" % [moved.size(), moved.slice(0, 6)])
	kill(keep)
	await _done()
	settings.call(&"set_flicker", true)
	return true


# --- `psychosis/ladder` 0 ----------------------------------------------------------------------------------

## §8яу.36: the switch off - at 85 the creep as at 0 (walk, windup, pause, blow), no false zone in 7 s of a fight,
## no step's caption, the arc's two old marks (40 and 70, §8в.12), no swap, no static on the edges.
func test_ladder_off_the_game_as_before_batch_58() -> bool:
	await _start(58209, {&"creep/damage": CREEP_DAMAGE, &"psychosis/ladder": 0.0})
	await stage()
	var length := 7.0
	var way := _open_way(length + 0.5, 15)
	if way == Vector3.ZERO:
		length = 5.5
		way = _open_way(length + 0.5, 15)
	check(way != Vector3.ZERO, "control: %.1f m of open floor from the centre" % length)
	if way == Vector3.ZERO:
		await _done()
		return true
	var zero := await _creep_on(0.0, way, length)
	_check_creep(zero, 0.0, 1.0, 1.0, 1.0, "ladder 0, psychosis 0")
	var high := await _creep_on(85.0, way, length)
	_check_creep(high, float(zero["speed"]), 1.0, 1.0, 1.0, "ladder 0, psychosis 85")
	check_eq(_step(), 0, "§8яу.36 ladder 0: no step at 85")
	var keep := await _enemy(&"creep", _centre + way * 6.0)
	var lies := 0
	await _hold(85.0, 7.0)
	lies = _lies().size()
	check_eq(lies, 0, "§8яу.36 ladder 0: no false zone at 85")
	check(_step_captions.filter(func(row: Array) -> bool: return CAPTIONS.map(func(key: StringName) -> String: return Strings.of(key)).has(row[0])).is_empty(), "§8яу.36 ladder 0: no step's caption")
	var arc := _arc()
	check(arc != null and arc.ladder_marks().is_empty(), "§8яу.36 ladder 0: no ladder's marks on the arc (the old two)")
	var swap := main.find_child("SwapLook", true, false)
	check(swap == null or not bool(swap.call(&"is_swapped")), "§8яу.36 ladder 0: no swap at 85")
	var edges := _edge_noise()
	check(edges == null or not bool(edges.call(&"is_on")), "§8яу.36 ladder 0: no static on the edges at 85")
	kill(keep)
	await _done()
	return true
