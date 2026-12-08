## Acceptance, rules 8g.9 as task 30.9 changed them (question 40, the author: «сделать так, чтобы
## можно было проскальзывать сквозь пропы - это сделает драку динамичнее»; game-developer-3's
## 3699538; the lead: QA's own, by keys, the knob's value from the rule). The knob
## `player/dash_through`: 0 as before; 1 (а) the dash passes the small breakables and the covers
## (break classes small and cover), walls, columns and machines (bearing) stop it, his run as before;
## 2 (б) his run passes the small ones too (not covers, not machines); 3 (в) the dash passes all but
## walls and columns. Its default is the variant §8г.9 names - read off design.md, not the code, so
## the test follows the author's answer when it comes.
## In the game (main.tscn), a room laid by hand into the arena (the waves stopped, the room
## cleared): the hero dashes by the keys (a move key held, Space) from 2 m short of a thing 0.8 m
## deep set across his way:
##   - a cover: passed at the default (the whole dash, nothing of him inside it); with the knob 0
##     it stops him in front, as before;
##   - a column: stops him at every value; a machine: stops him but at (в);
##   - walking into the cover at the default: it stops him;
##   - the pit, as before at the default and at 0 (§2.13, D-040): walking, the rail holds him;
##     dashing over it, he falls; a cover at the pit's edge that the dash ends inside: he comes
##     out of it, never over the pit (no fall).
extends "res://tests/qa/qa_base.gd"

const MARK := "&\"player/dash_through\":"
const DESIGN := "../docs/features/drum-brawl/design.md"
const KNOB := &"player/dash_through"
## The thing across his way (z 2.0-2.8), the hero from z 4.0 dashing north (-z), 3.5 m.
const THING := Rect2(-2.0, 2.0, 4.0, 0.8)
const FROM := Vector3(0.0, 0.0, 4.0)
const DASH := 3.5
const SHAFT := Rect2(-1.5, -3.0, 3.0, 3.0)
const KNOBS := {
	&"creep/damage": 0.0, &"brute/damage": 0.0, &"shooter/rivet_damage": 0.0, &"shooter/bottle_damage": 0.0,
	&"player/max_hp": 100000.0, &"wave/spawn_telegraph": 0.0, &"env/count_max": 0.0, &"psychosis/bonus_max": 0.0,
}

var _fell: int = 0


## The default variant §8г.9 names for task 30.9 and the knob's value of each variant: {value, letter}
## (value -1 when the rule cannot be read).
static func rule_default() -> Dictionary:
	var text := FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join(DESIGN).simplify_path())
	for line in text.split("\n"):
		if not (line.contains("30.9") and line.contains("player/dash_through")):
			continue
		var chosen := RegEx.create_from_string("вариант \\(([абв])\\)").search(line)
		if chosen == null:
			continue
		var letter := chosen.get_string(1)
		for found in RegEx.create_from_string("(\\d) — \\(([абв])\\)").search_all(line):
			if found.get_string(2) == letter:
				return {"value": int(found.get_string(1)), "letter": letter}
	return {"value": -1, "letter": ""}


func test_the_dash_through_covers_by_the_rule_s_default() -> bool:
	if not awaits_text(MARK, "rules 8g.9 with task 30.9: player/dash_through"):
		return true
	var rule := rule_default()
	check(int(rule["value"]) >= 0, "control: §8г.9's default variant read off design.md: %s" % [rule])
	if int(rule["value"]) < 0:
		return true
	var value := int(rule["value"])
	await _start()
	check_eq(roundi(Tuning.f(KNOB, -1.0)), value, "§8г.9 the game's default is the rule's (%s) = %d" % [rule["letter"], value])
	# A cover across his way.
	var cover := await _dash_at([[THING, &"", RoomLayout.BREAK_COVER]])
	if value >= 1:
		check(cover.z < THING.position.y - 0.4, "§8г.9 (%s) the dash passes a cover: z %.2f, the cover %.1f-%.1f" % [rule["letter"], cover.z, THING.position.y, THING.end.y])
		check(cover.z < FROM.z - DASH + 0.4, "§8г.9 (%s) its whole length through the cover: z %.2f" % [rule["letter"], cover.z])
	else:
		check(cover.z > THING.end.y, "§8г.9 (0) a cover stops the dash: z %.2f" % cover.z)
	# A column: never passed.
	var column := await _dash_at([[THING, RoomTemplates.PILLAR, RoomLayout.BREAK_BEARING]])
	check(column.z > THING.end.y, "§8г.9 a column stops the dash at every value: z %.2f" % column.z)
	# A machine (bearing): stopped but at (в).
	var machine := await _dash_at([[THING, &"", RoomLayout.BREAK_BEARING]])
	if value >= 3:
		check(machine.z < THING.position.y - 0.4, "§8г.9 (в) the dash passes a machine: z %.2f" % machine.z)
	else:
		check(machine.z > THING.end.y, "§8г.9 (%s) a machine stops the dash: z %.2f" % [rule["letter"], machine.z])
	# His walk into the cover: stopped at every variant (б lets the small ones, not covers).
	var walked := await _walk_at([[THING, &"", RoomLayout.BREAK_COVER]])
	check(walked.z > THING.end.y, "§8г.9 walking, a cover stops him: z %.2f" % walked.z)
	await finish()
	return true


## The knob at 0: as before - the cover stops the dash.
func test_at_0_a_cover_stops_the_dash_as_before() -> bool:
	if not awaits_text(MARK, "rules 8g.9 with task 30.9: player/dash_through 0"):
		return true
	await _start()
	knob(KNOB, 0.0)
	var cover := await _dash_at([[THING, &"", RoomLayout.BREAK_COVER]])
	check(cover.z > THING.end.y, "§8г.9 dash_through 0: a cover stops the dash as before: z %.2f" % cover.z)
	unknob(KNOB)
	await finish()
	return true


## The pit as before (§2.13, D-040) at the default and at 0: the rail holds his walk; a dash over it
## and he falls; a cover at its edge the dash ends inside - out of it, never over the pit.
func test_the_pit_s_edge_as_before() -> bool:
	if not awaits_text(MARK, "rules 8g.9 with task 30.9: the pit"):
		return true
	await _start()
	for value: float in [-1.0, 0.0]:
		var tag := "the default" if value < 0.0 else "dash_through 0"
		if value >= 0.0:
			knob(KNOB, value)
		# Walking north from 2 m short of the shaft's rail: it holds him.
		var walked := await _walk_at([], SHAFT, Vector3(0.0, 0.0, 2.0))
		check(_fell == 0 and walked.z > SHAFT.end.y, "§2.13 (%s) walking, the rail holds him: z %.2f, fell %d" % [tag, walked.z, _fell])
		# Dashing over it: he falls.
		await _dash_at([], SHAFT, Vector3(0.0, 0.0, 2.0))
		check(_fell == 1, "§2.13 (%s) the dash over the rail: he falls (%d)" % [tag, _fell])
		await _recover()
		# A cover at the edge, the dash ending inside it: out of it, not over the pit.
		await _dash_at([[Rect2(-1.0, 0.0, 2.0, 2.4), &"", RoomLayout.BREAK_COVER]], SHAFT, Vector3(0.0, 0.0, 4.5))
		var out := player.global_position
		check(_fell == 0, "§8г.9 (%s) a dash ended in a cover at the pit's edge: no fall" % tag)
		check(not arena.over_pit(out, Player.BODY_RADIUS) and not player.body_blocked_at(out), "§8г.9 (%s) out of the cover, clear of the pit: %s" % [tag, out.snappedf(0.01)])
		await _recover()
		if value >= 0.0:
			unknob(KNOB)
	await finish()
	return true


## The game, its waves stopped and its room cleared; the falls counted.
func _start() -> void:
	await start_main(30901, KNOBS)
	no_hit_stop()
	keyboard_device()
	await stage()
	for enemy in waves.get_enemies():
		kill(enemy)
	await physics_frames(10)
	_fell = 0
	if not Events.player_fell.is_connected(_on_fell):
		Events.player_fell.connect(_on_fell)


func _on_fell(_from: Vector3) -> void:
	_fell += 1


func finish() -> void:
	if Events.player_fell.is_connected(_on_fell):
		Events.player_fell.disconnect(_on_fell)
	await super.finish()


## A room of `things` ([rect, kind, break class]) and `shaft` laid into the arena; the hero at
## `from`, facing north, his dashes back.
func _lay(things: Array, shaft: Rect2, from: Vector3) -> void:
	var layout := RoomLayout.new()
	layout.id = &"qa_dash_through"
	layout.size = Vector2(24.0, 16.0)
	layout.player_spawn = Vector2(from.x, from.z)
	var rects: Array[Rect2] = []
	var kinds: Array[StringName] = []
	var breaks: Array[StringName] = []
	for thing: Array in things:
		rects.append(thing[0])
		kinds.append(thing[1])
		breaks.append(thing[2])
	layout.obstacles = rects
	layout.obstacle_kinds = kinds
	layout.obstacle_breaks = breaks
	layout.shaft = shaft
	# At his start before the room changes round him: where a fall put him back (his last safe
	# point) may be inside the new room's thing, and its body would push him off it - into the pit.
	place_player(arena.to_global(from))
	await physics_frames(1)
	arena.build(layout)
	await physics_frames(3)
	place_player(arena.to_global(from))
	aim(Vector3.FORWARD)
	# His dashes back (charges) before each case; the falls counted from here.
	await game_seconds(1.5)
	_fell = 0


## The dash north by the keys (move up held, Space): where it left him.
func _dash_at(things: Array, shaft: Rect2 = Rect2(), from: Vector3 = FROM) -> Vector3:
	await _lay(things, shaft, from)
	hold(&"move_up")
	await physics_frames(2)
	await press_key(KEY_SPACE)
	var dashed := false
	for i in 60:
		await physics_frames(1)
		dashed = dashed or player.is_dashing()
		if dashed and not player.is_dashing():
			break
	release(&"move_up")
	await physics_frames(3)
	check(dashed, "control: Space dashed")
	return arena.to_local(player.global_position)


## The walk north by the keys for 1.5 s: where it left him.
func _walk_at(things: Array, shaft: Rect2 = Rect2(), from: Vector3 = FROM) -> Vector3:
	await _lay(things, shaft, from)
	hold(&"move_up")
	await game_seconds(1.5)
	release(&"move_up")
	await physics_frames(3)
	return arena.to_local(player.global_position)


## After a fall: his control back (the fall's own time) before the next case.
func _recover() -> void:
	var until := clock.now + 6.0
	while not player.has_control() and clock.now < until:
		await physics_frames(1)
	await physics_frames(5)
