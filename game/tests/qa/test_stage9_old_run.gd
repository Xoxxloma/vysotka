## Stage 9 acceptance: with run/levels = 0 the run is the one of stages 2-8 and
## nothing of the levels is in it. The suites of those stages (pinned to
## run/levels = 0 in run_case.gd) check the old run itself.
extends "res://tests/qa/run_case.gd"


func test_the_planned_run_has_nothing_of_the_levels() -> bool:
	if not await start_run(7):
		return true
	check(not director.run.is_levels, "run/levels = 0: the run is not a run of levels")
	check_eq(director.run.floors.size(), 10, "it has ten floors, 50 to 41")
	check_eq(director.run.floors.back().number, 41, "the boss floor is 41")
	var exits := _first_child_of_type(main, "ExitDirector") as ExitDirector
	check(exits != null, "control: the scene has an exit director")
	check(not exits.has_exits(), "the floor has no lift and no slab")
	check_eq(tree.get_nodes_in_group(&"exits").size(), 0, "no exit stands in the scene")
	check_eq(tree.get_nodes_in_group(&"carriers").size(), 0, "nobody carries an implant")
	check_eq(hud_ammo().x, hud_ammo().y, "the gun is full at the start")
	await frames(3)
	check(not overlay.hud.get_plan().is_shown(), "no evacuation plan is shown")
	check_eq(overlay.hud.get_exit_meter().get_text(), "", "no line of the lift")
	check_eq(overlay.hud.get_carriers_text(), "", "no line of the carriers")
	check(not overlay.hud.get_house_line().is_shown(), "no line of the house")
	var said: Array[String] = []
	listen(Events.house_said, func(text: String) -> void: said.append(text))
	# The floor ends when it is cleared, the implant is offered between the floors.
	await play_floor()
	check_eq(director.state, RunDirector.State.CHOOSING, "clearing the floor opens the implant choice")
	check(not tree.paused, "the game is not paused for it")
	check_eq(tree.get_nodes_in_group(&"implant_cases").size(), 0, "no case was dropped")
	if not await take_first_implant():
		return true
	check_eq(director.run.current().number, 49, "the choice leads to floor 49")
	check(said.is_empty(), "the house says nothing (%s)" % [said])
	return true
