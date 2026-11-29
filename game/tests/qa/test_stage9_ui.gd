## Stage 9 acceptance: what the player sees on a level - the evacuation plan
## (rule 12), colours with a meaning (rule 13), the line of the house (rule 14)
## and the line of the lift. The real run scene; rules:
## docs/features/levels/design.md.
extends "res://tests/qa/level_case.gd"

const SLAB_FLOOR := 49
const GREEN := "green"
const YELLOW := "yellow"
const BLUE := "blue"
const RED := "red"


# --- the plan ----------------------------------------------------------------------------

## Rule 12: the small plan is in the corner all the time; Tab shows the large one
## with the names of the places; on the next floor the plan is that of the new floor.
func test_the_plan_is_in_the_corner_and_tab_makes_it_large() -> bool:
	presets[&"exit/lift_wait"] = 1.0
	if not await start_level(7, SLAB_FLOOR):
		return true
	await frames(3)
	var plan_ui := overlay.hud.get_plan()
	var screen := Vector2(tree.root.size)
	check(plan_ui.is_shown(), "12: the plan is shown on a level")
	check(not plan_ui.is_big(), "12: the small one")
	var small := plan_ui.get_plan_rect()
	check(small.has_area() and small.end.x < screen.x * 0.4 and small.end.y < screen.y * 0.4, "12: in the top left corner (%s of %s)" % [small, screen])
	await idle(3.0)
	await frames(2)
	check(plan_ui.is_shown() and not plan_ui.is_big(), "12: it stays there while the game runs")
	press(&"show_plan")
	await frames(4)
	check(plan_ui.is_big(), "12: Tab held shows the large plan")
	var large := plan_ui.get_plan_rect()
	check(large.get_area() > small.get_area() * 3.0, "12: it is much larger (%s)" % large)
	check(Rect2(Vector2.ZERO, screen).encloses(large), "12: and fits the screen")
	var names := plan_ui.get_place_names()
	for hall in halls():
		check(names.has(hall.title), "12: the large plan names the place `%s` (%s)" % [hall.title, names])
	check(plan_ui.get_heading_text().contains("49"), "12: its heading names the floor (%s)" % plan_ui.get_heading_text())
	_send(&"show_plan", false)
	await frames(4)
	check(not plan_ui.is_big(), "12: Tab released: the small plan again")
	# The next floor.
	kill_all()
	if not await call_and_open():
		return true
	await put_player(door_point(IN_CABIN))
	check(await wait_for(func() -> bool: return plan().number == 48, ticks_for(4.0)), "control: the lift takes the player to floor 48")
	await frames(4)
	check(plan_ui.is_shown(), "12: the plan is shown on the next floor")
	check_eq(_count(plan_ui, EvacPlan.MARK_HOLE), 0, "12: the plan of floor 48 has no hole")
	press(&"show_plan")
	await frames(4)
	check(plan_ui.get_place_names().has(halls()[hall_of_kind(RoomHall.LIFT)].title), "12: it names the places of floor 48 (%s)" % plan_ui.get_place_names())
	check(plan_ui.get_heading_text().contains("48"), "12: and the floor (%s)" % plan_ui.get_heading_text())
	_send(&"show_plan", false)
	return true


## Rule 12: the plan marks the exits, the carriers, the loudspeakers, the snitch
## and the player, each where it is; the marks follow what happens on the floor.
func test_the_plan_marks_what_matters_and_follows_it() -> bool:
	if not await start_level(7, SLAB_FLOOR):
		return true
	await frames(3)
	var plan_ui := overlay.hud.get_plan()
	check_eq(_count(plan_ui, EvacPlan.MARK_LIFT), 1, "12: the lift is marked")
	check_eq(_count(plan_ui, EvacPlan.MARK_HOLE), 1, "12: the weak slab is marked")
	check_eq(_count(plan_ui, EvacPlan.MARK_SPEAKER), speakers().size(), "12: every loudspeaker is marked")
	check(speakers().size() >= 2, "control: the floor has loudspeakers (%d)" % speakers().size())
	check_eq(_count(plan_ui, EvacPlan.MARK_CARRIER), carriers().size(), "12: every carrier is marked")
	check_eq(_count(plan_ui, EvacPlan.MARK_SNITCH), 1, "12: the snitch is marked")
	var marks := plan_ui.get_marks()
	check_eq(marks.back()["kind"], EvacPlan.MARK_PLAYER, "12: the player is marked, on top of the rest")
	var rect := plan_ui.get_plan_rect()
	for mark in marks:
		check(rect.has_point(mark["at"]), "12: the mark `%s` lies on the plan (%s in %s)" % [mark["kind"], mark["at"], rect])
	# Each mark is where its thing is.
	check(_marked_at(plan_ui, EvacPlan.MARK_PLAYER, player.global_position), "12: the mark of the player is where the player is")
	check(_marked_at(plan_ui, EvacPlan.MARK_HOLE, exits.get_slabs()[0].global_position), "12: the mark of the slab is where the slab is")
	check(_marked_at(plan_ui, EvacPlan.MARK_SNITCH, snitch.global_position), "12: the mark of the snitch is where the snitch is")
	for carrier in carriers():
		check(_marked_at(plan_ui, EvacPlan.MARK_CARRIER, carrier.global_position), "12: the mark of a carrier is where the carrier is")
	# The floor changes, the marks follow.
	var far := before_lift_hall()
	await put_player(far)
	await frames(3)
	check(_marked_at(plan_ui, EvacPlan.MARK_PLAYER, far), "12: the mark of the player moves with the player")
	var carrier := carriers()[0]
	var fell_at := carrier.global_position
	var total := carriers().size()
	carrier.health.invulnerable = false
	kill(carrier)
	await physics_frames(3)
	await frames(3)
	check_eq(_count(plan_ui, EvacPlan.MARK_CARRIER), total - 1, "12: a dead carrier is no longer marked")
	check_eq(_count(plan_ui, EvacPlan.MARK_CASE), 1, "12: its case is")
	check(_marked_at(plan_ui, EvacPlan.MARK_CASE, fell_at), "12: where it fell")
	check_eq(overlay.hud.get_carriers_text(), "НОСИТЕЛИ: 1 из %d" % total, "the HUD counts the carriers that are down")
	kill_snitch()
	await physics_frames(3)
	await frames(3)
	check_eq(_count(plan_ui, EvacPlan.MARK_SNITCH), 0, "12: a dead snitch is no longer marked")
	return true


# --- colours ---------------------------------------------------------------------------------

## Rule 13: green is the exit, yellow the alarm, blue the implant - on the plan,
## on the line of the lift and on the things themselves; the lamps of the floor
## take none of the four colours.
func test_colours_keep_their_meaning() -> bool:
	if not await start_level(7, SLAB_FLOOR):
		return true
	await frames(3)
	var plan_ui := overlay.hud.get_plan()
	var wanted := {
		EvacPlan.MARK_LIFT: GREEN, EvacPlan.MARK_HOLE: GREEN,
		EvacPlan.MARK_SPEAKER: YELLOW, EvacPlan.MARK_SNITCH: YELLOW,
		EvacPlan.MARK_CARRIER: BLUE,
	}
	for mark in plan_ui.get_marks():
		if wanted.has(mark["kind"]):
			check_eq(_hue(mark["color"]), wanted[mark["kind"]], "13: on the plan the mark `%s` is %s (%s)" % [mark["kind"], wanted[mark["kind"]], mark["color"]])
	check_eq(_hue(overlay.hud.get_exit_meter().get_color()), GREEN, "13: the line of the lift is green")
	check_eq(_hue(Lift.EXIT_COLOR), GREEN, "13: the lift is green")
	check_eq(_hue(Lift.CARGO_COLOR), YELLOW, "13: those who ride in it are an alarm: yellow")
	check_eq(_hue(ImplantCase.COLOR), BLUE, "13: the case of an implant is blue")
	var carrier := carriers()[0]
	carrier.health.invulnerable = false
	kill(carrier)
	await physics_frames(3)
	await frames(3)
	for mark in plan_ui.get_marks():
		if mark["kind"] == EvacPlan.MARK_CASE:
			check_eq(_hue(mark["color"]), BLUE, "13: on the plan the case is blue")
	# The lamps of the floor: purple, violet or white, never one of the four.
	var lamps := 0
	for node in main.find_children("*", "Light3D", true, false):
		var light := node as Light3D
		if not light.visible or light.light_energy <= 0.0:
			continue
		var owner_text := "%s/%s" % [light.get_parent().name, light.name]
		var meaning := _meaning_of(light)
		var hue := _hue(light.light_color)
		if meaning == "":
			lamps += 1
			check(hue == "", "13: the lamp %s takes no colour with a meaning (%s is %s)" % [owner_text, light.light_color, hue])
		else:
			check_eq(hue, meaning, "13: the light of %s has the colour of its meaning (%s)" % [owner_text, light.light_color])
	check(lamps >= 3, "control: the floor has lamps (%d)" % lamps)
	return true


# --- the line of the lift and the line of the house ----------------------------------------------

## The line of the lift says what the lift does, in every state, and counts the
## seconds the way the rules do.
func test_the_line_of_the_lift_follows_the_lift() -> bool:
	presets[&"exit/lift_wait"] = 3.0
	presets[&"exit/lift_open_time"] = 3.0
	if not await start_level():
		return true
	var meter := overlay.hud.get_exit_meter()
	var sleeper := await lone_sleeper()
	if sleeper == null:
		return true
	await frames(3)
	check_eq(meter.get_text(), ExitMeter.TEXT_TO_LIFT, "before the call the line shows the way")
	await put_player(door_point(1.5))
	check(await wait_lift(WAITING, 5), "control: the lift is called")
	var wrong := ""
	while exits.lift_state == WAITING:
		await frames(1)
		if exits.lift_state != WAITING:
			break
		var shown := meter.get_text()
		# The line is redrawn once a frame: it may be one game tick behind the lift.
		var now := ExitMeter.TEXT_WAITING % maxi(ceili(exits.wait_left() - 0.0001), 1)
		var tick_ago := ExitMeter.TEXT_WAITING % maxi(ceili(exits.wait_left() + 0.02), 1)
		if shown != now and shown != tick_ago:
			wrong = "%s with %.3f s left" % [shown, exits.wait_left()]
	check_eq(wrong, "", "while the lift is on its way the line counts the seconds left, never 0")
	await frames(2)
	check(meter.get_text().begins_with("ЛИФТ ОТКРЫТ"), "open doors: the line says so (%s)" % meter.get_text())
	check_eq(meter.get_text(), ExitMeter.TEXT_OPEN % maxi(ceili(exits.open_left()), 1), "and counts the open time")
	# In the cabin with the threshold held.
	pin(sleeper, door_point(1.5))
	await put_player(door_point(IN_CABIN))
	await idle(0.5)
	await frames(2)
	check_eq(meter.get_text(), ExitMeter.TEXT_BLOCKED, "an enemy on the threshold: the line says what is in the way")
	unpin(sleeper)
	put_enemy(sleeper, arena.get_player_spawn())
	check(await wait_lift(CLOSING, 5), "control: the doors are closing")
	await frames(2)
	check_eq(meter.get_text(), ExitMeter.TEXT_CLOSING, "closing doors: the line says so")
	# Out again; the lift leaves.
	await put_player(before_lift_hall())
	check(await wait_for(func() -> bool: return logged("left") == 1, ticks_for(5.0)), "control: the lift leaves")
	await frames(2)
	check_eq(meter.get_text(), ExitMeter.TEXT_LIFT_LEFT, "the lift has left: the line says to call it again")
	check_eq(_hue(meter.get_color()), GREEN, "13: the line is green all along")
	return true


## Rule 16 on the screen: on floor 48 the line says who rides in the cargo lift
## once the lift is called, and stops saying it when they are out.
func test_the_line_of_the_lift_counts_who_rides_in_it() -> bool:
	if not await start_level(7, 48):
		return true
	var meter := overlay.hud.get_exit_meter()
	kill_all()
	await frames(3)
	check_eq(meter.get_cargo_text(), "", "before the call nobody is announced")
	await put_player(door_point(1.5))
	check(await wait_lift(WAITING, 5), "control: the lift is called")
	await frames(3)
	check_eq(meter.get_cargo_text(), ExitMeter.TEXT_CARGO % 3, "the called cargo lift: three ride in it")
	check(await wait_lift(OPEN, ticks_for(plan_wait() + 0.5)), "control: the lift comes")
	await frames(3)
	check_eq(meter.get_cargo_text(), "", "they are out: nobody rides any more")
	return true


## Rule 14 on the screen: the line of the house is shown when the floor begins
## and when the lift is called, with the words the house said, and goes away.
func test_the_line_of_the_house_is_shown_and_goes_away() -> bool:
	presets[&"exit/lift_wait"] = 1.0
	if not await start_level():
		return true
	await frames(3)
	var line := overlay.hud.get_house_line()
	check(line.is_shown(), "14: a line is shown when the floor begins")
	check_eq(line.get_text(), plan().intro, "14: the line of this floor")
	await idle(HouseLine.SHOW_SEC + HouseLine.FADE_IN_SEC + HouseLine.FADE_OUT_SEC + 1.0)
	await frames(3)
	check(not line.is_shown(), "14: the line goes away by itself")
	kill_all()
	await put_player(door_point(1.5))
	check(await wait_lift(WAITING, 5), "control: the lift is called")
	await frames(3)
	check(line.is_shown(), "14: a line is shown when the lift is called")
	var said := ""
	for entry in log:
		if entry.begins_with("said:"):
			said = entry.trim_prefix("said:")
	check_eq(line.get_text(), said, "14: with the words the house said last")
	# Pause holds the line.
	await tap(&"pause")
	for tick in ticks_for(HouseLine.SHOW_SEC + 2.0):
		await physics_frames(1)
	await frames(2)
	check(tree.paused and line.is_shown(), "14: the line waits with the pause")
	await tap(&"pause")
	await physics_frames(2)
	check(not tree.paused, "control: the game runs again")
	return true


# --- helpers ---

func _count(plan_ui: EvacPlan, kind: StringName) -> int:
	var count := 0
	for mark in plan_ui.get_marks():
		if mark["kind"] == kind:
			count += 1
	return count


## True when a mark of `kind` lies where the plan puts the world point.
func _marked_at(plan_ui: EvacPlan, kind: StringName, world: Vector3) -> bool:
	var want := plan_ui.to_plan(world)
	for mark in plan_ui.get_marks():
		if mark["kind"] == kind and (mark["at"] as Vector2).distance_to(want) < 3.0:
			return true
	return false


## Which of the four colours with a meaning a colour is, "" for none of them
## (white, purple, violet, crimson).
func _hue(color: Color) -> String:
	if color.s < 0.35 or color.v < 0.2:
		return ""
	if color.h >= 0.24 and color.h <= 0.45:
		return GREEN
	if color.h >= 0.09 and color.h <= 0.19:
		return YELLOW
	if color.h >= 0.46 and color.h <= 0.58:
		return BLUE
	if color.h <= 0.04 or color.h >= 0.97:
		return RED
	return ""


## The colour a light must have by what it belongs to, "" for a lamp of the floor.
func _meaning_of(light: Light3D) -> String:
	var node: Node = light
	while node != null and node != main:
		if node.is_in_group(&"exits"):
			return GREEN
		if node.is_in_group(&"implant_cases") or node.is_in_group(&"carriers"):
			return BLUE
		if node is Loudspeaker or node is Snitch:
			return YELLOW
		if node is Enemy:
			# Enemies light their attacks; what colour those are is not for this check.
			return _hue(light.light_color)
		node = node.get_parent()
	return ""
