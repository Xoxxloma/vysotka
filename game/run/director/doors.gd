## Forks and doors: the doors of a cleared room and where each leads, a fork's paths, the door's dark
## (room/fade), the boards as the hero comes in. A service of the run (docs/engineering.md §14 П1, П6): it holds the
## fork's edits, the door's dark, the rooms of the tiers before and the easter rooms (the director gives them); it
## sees its port (DoorsPort), names no director and no neighbour; what a door leads to that is not its own it tells
## by its signals. No class_name: preload("res://run/director/doors.gd").
extends Node

## The room is done and its doors are open: Door.KIND_* of each (the director's doors_opened).
signal doors_opened(kinds: Array[StringName])
## Rules §8б.18: the path taken at a fork changed the run after it (the director's path_edited).
signal path_edited(path: StringName, change: String)
## Rules §8у.13: the shelter's door with «Стартовый выбор» bought - the starting chamber chosen first, `door` after.
signal start_pick_asked(door: StringName)
## Rules §8н.7: out of the shelter into the hall (after the door's dark).
signal hall_reached
## The neighbours' tour: its tier's last resident behind - tier `tier`'s, lap `lap` (after the door's dark).
signal tour_reached(tier: int, lap: int)
## The house between the tiers to be shown in the door's dark (the director's stage_due).
signal stage_due(cue: STAGE_CUE)

## A covered start (cover_start) lifts over this, and holds at most that long.
const START_COVER_LIFT := 0.4
const START_COVER_MAX_SEC := 6.0
## Rules §8яяа: the easter rooms - their door, the Zone, the exit room.
const EasterPart := preload("res://run/director/easter.gd")
const DoorsPort := preload("res://run/director/doors_port.gd")
const STAGE_CUE := preload("res://core/stage_cue.gd")
const TIER_SHOW := preload("res://run/tier_show.gd")
const State := DoorsPort.LIVE.State
## The label of a door on to the next room (a Strings key); the director's LABEL_NEXT.
const LABEL_NEXT := &"RUN_LABEL_NEXT"

var port: DoorsPort
## Rules §8яяа: the easter rooms - their door, the Zone, the exit room (the director makes them with their port).
var easter: EasterPart
## Rules §8б.19: what each way out of the fork open now does (TierPlan.plan_fork).
var fork_edits: Dictionary = {}
## Rules §8ю.4: the door's dark (made at the first with `room/fade` over 0).
var fade: RoomFade
## Rules §8с.8: the rooms done on the tiers before this one (the summary's «комнат N» counts the whole run's).
var rooms_before_tier: int = 0


func _init(p_port: DoorsPort) -> void:
	port = p_port
	name = "DoorsPart"


## A rest of the tier - the middle one, the one before the boss, or the stairs
## between the tiers (rules §8с.2: as the middle one).
func is_rest_room() -> bool:
	var type := port.room_type()
	return type == Tiers.REST or type == Tiers.REST_BOSS or type == Tiers.STAIRWAY


## «Разведка путей» (§8л): the types of the rooms of the segment `path` leads to
## at the fork open now (Tiers.TITLES words them), in order, with the path's
## edit; empty without the purchase acting or off a fork.
func scouted_rooms(path: StringName) -> Array[StringName]:
	var run := port.live.run
	var out: Array[StringName] = []
	if run == null or port.scene.plan() == null or MetaPerks.steps_acting(&"scouting") <= 0:
		return out
	if run.room < 1 or run.room > port.scene.plan().size() or not port.scene.plan().rooms[run.room - 1]["fork_after"]:
		return out
	var plan := TierPlan.new()
	plan.rooms = port.scene.plan().rooms.duplicate(true)
	if fork_edits.has(path):
		plan.apply_edit(fork_edits[path])
	for index in plan.segment(run.room):
		out.append(plan.rooms[index]["type"])
	return out


## §8ям.2 with «Разведка путей»: the decrees of the rooms scouted_rooms(`path`)
## gives, in its order (&"" none) - the path's edit and its vents applied.
func scouted_decrees(path: StringName) -> Array[StringName]:
	if scouted_rooms(path).is_empty():
		return []
	return _decrees_behind(path)


## The room is done: its way on opens. Rules §8б.13а: with a reward lying that the hero can walk to the doors stay
## shut as in the fight till he has answered it (release_doors). `at_the_door`: he came up to one of them, his body's
## way to the reward is asked too.
func open_doors(at_the_door: bool = false) -> void:
	if port.reward_waits(at_the_door):
		for door in exit_doors():
			if not door.called.is_connected(_on_held_door_called):
				door.called.connect(_on_held_door_called)
			door.hold()
		return
	match port.room_type():
		Tiers.STAIRWAY:
			port.open_way_up()
		EasterPart.EXIT:
			_open_easter_exit()
		_:
			_open_ways()


## Rules §8б.13а: a reward answered - the held doors open once nothing waits for the hero any more.
func release_doors() -> void:
	if _doors_held():
		open_doors()


## The hero at a held door: the finds answer him. Asked anew first - one out of his reach never locks him in, be it a
## wall of the layout or a body the room's floor has no word of that shuts it off.
func _on_held_door_called() -> void:
	open_doors(true)
	if _doors_held():
		Events.rewards_called.emit()


func _doors_held() -> bool:
	return port.scene.arena().get_doors().any(func(door: Door) -> bool: return door.is_held())


## One door further; at a fork (rules §8а.5) the ways of the building, a hint over each.
func _open_ways() -> void:
	var run := port.live.run
	var plan := port.scene.plan()
	var arena := port.scene.arena()
	var doors := arena.get_doors()
	var kinds: Array[StringName] = [Door.KIND_NEXT]
	var labels: Array[String] = [Strings.of(LABEL_NEXT)]
	# What their stencils say: the same texts as the house writes them.
	var words: Array[String] = [Strings.world(LABEL_NEXT)]
	var boss := false
	if plan.type_of(run.room + 1) == Tiers.BOSS:
		boss = true
		# Rules §8а.12: the sign over the door to the boss, her three lines;
		# §8с.1: tier 2's, its stand-in's.
		labels = [boss_sign(run.level)]
		words = [boss_sign(run.level, Strings.world)]
	elif plan.rooms[run.room - 1]["fork_after"] and doors.size() >= 2:
		kinds = fork_paths(doors.size(), port.house_path_due())
		labels = []
		words = []
		# Rules §8б.19: what each path does to the run after the fork first, then the hints - each promises only that.
		fork_edits = plan.plan_fork(run.room, kinds, run.rng(RunState.STREAM_TIER + 6), roundi(Tuning.f(&"aug/per_tier", 2.0)))
		for path in kinds:
			labels.append(TierPlan.hint_8b(fork_edits[path], run.level))
			words.append(TierPlan.hint_8b(fork_edits[path], run.level, Strings.world))
	if doors.size() < kinds.size():
		push_error("RunDirector: the room `%s` has %d door places, %d needed" % [arena.layout.id, doors.size(), kinds.size()])
		return
	for index in kinds.size():
		var door := doors[index]
		if not door.entered.is_connected(on_door_entered):
			door.entered.connect(on_door_entered)
		door.open(kinds[index], labels[index], Door.SIGN_BOSS if boss else sign_of(kinds[index]), words[index])
		# Rules §8ям.2: the decrees of the way behind it, on its sign.
		door.set_decrees(door_decrees(kinds[index]))
	# §8яяа.1: one way on - the easter's door may show in the second place.
	if kinds.size() == 1 and not boss:
		easter.open_door(doors)
	# §8ц.7: the tier's favourite path shut at the first fork it is offered at.
	if kinds.size() >= 2:
		port.close_favourite(doors, kinds)
	doors_opened.emit(kinds)


## The sign over the door to tier `tier`'s boss (BossDef.sign_key): the Trio's three lines (§8а.12),
## tier 2's stand-in's (§8с.1), tier 3's stub's (§8яэ.2), tier 4's; the roof's as tier 2's.
## `read` - Strings.of the hint, Strings.world the stencil.
static func boss_sign(tier: int, read: Callable = Strings.of) -> String:
	var key := Tiers.def(tier).boss.sign_key
	return read.call(key if key != &"" else TierPlan.BOSS_SIGN)


## Rules §8б.19: the pictogram painted before a door of `kind` - tier 2's
## ways their own (the workshop, the store; the cable tunnel the vent's) from tier 2 on, else its kind.
func sign_of(kind: StringName) -> StringName:
	var run := port.live.run
	if run != null and not Tiers.def(run.level).base:
		return {Door.KIND_STAIRS: Door.SIGN_WORKSHOP, Door.KIND_FLATS: Door.SIGN_STORE}.get(kind, kind)
	return kind


## §8ям.2: the decrees behind a door of `kind` - a fork's path: its stretch as
## the path would make it (its edit, the vents' none); the one door on: the
## next room's. None with the plan's decrees off.
func door_decrees(kind: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	var run := port.live.run
	var plan := port.scene.plan()
	if run == null or plan == null or not Decree.enabled():
		return out
	if Tiers.PATHS.has(kind):
		return _decrees_behind(kind).filter(func(id: StringName) -> bool: return id != &"")
	var next := plan.decree_of(run.room + 1)
	if next != &"":
		out.append(next)
	return out


## The decrees of the rooms after the fork here as `path` would make them (TierPlan.decrees_after), its edit with it.
func _decrees_behind(path: StringName) -> Array[StringName]:
	var run := port.live.run
	var edit: Dictionary = fork_edits.get(path, {})
	return port.scene.plan().decrees_after(run.room, path, edit, run.run_seed)


## The easter's exit room (§8яяа): on to the next room, its label and sign the next room's.
func _open_easter_exit() -> void:
	for door in port.scene.arena().get_doors():
		if not door.entered.is_connected(on_door_entered):
			door.entered.connect(on_door_entered)
		door.open(Door.KIND_NEXT, Strings.of(LABEL_NEXT), sign_of(Door.KIND_NEXT), Strings.world(LABEL_NEXT))
	doors_opened.emit([Door.KIND_NEXT] as Array[StringName])


## The hero out through the door that took him while the dark comes; out of a room by no door (E at the shelter's
## blast door, an easter's death) he stands where he is.
func _see_out() -> void:
	for door in port.scene.arena().get_doors():
		door.see_out()


func on_door_entered(kind: StringName) -> void:
	var run := port.live.run
	var plan := port.scene.plan()
	if port.live.state != State.CLEARED and port.live.state != State.BASEMENT and port.live.state != State.HALL:
		return
	# §8ю.4: while the dark comes, the room is left - another of its doors leads nowhere.
	if fade != null and fade.coming:
		return
	# §8яяа.1: the easter's door, the Zone's way out - the easter's part's.
	if easter.on_door(kind):
		return
	# Rules §8у.13: «Стартовый выбор» bought - the starting chamber chosen first.
	if port.live.state == State.BASEMENT and port.start_pick_due():
		start_pick_asked.emit(kind)
		return
	if port.live.state == State.BASEMENT and port.hall_due():
		# Rules §8н.7: out of the shelter into the hall first; room 1 after it.
		port.drop_allies()
		port.lay_meta()
		through_dark(hall_reached.emit)
		return
	if port.live.state == State.BASEMENT:
		# Out of the basement (§8з.3; by E, §8к.5): the three stay behind.
		port.drop_allies()
		# Rules §8л.1: what was bought in the shelter acts from its door on.
		port.lay_meta()
	Events.door_taken.emit(kind)
	port.drop_pickups()
	port.drop_rewards()
	port.drop_upgrades()
	if port.room_type() == Tiers.BOSS:
		# Rules §8с.1: out of the boss's room of a tier the run goes on from -
		# up the stairs to the next tier; its rooms counted for the summary (§8с.8).
		rooms_before_tier += run.room
		# The stairs are built of what every tier holds: they wait for no load, the tier's art goes on loading while the
		# hero is on them (the dark of their own door waits for it).
		var at_once := Callable()
		through_dark(port.on_enter_tier.bind(run.level + 1), _show_house.bind(run.level, run.level + 1, at_once), at_once)
		return
	# The neighbours' tour: its tier's last resident behind - the next tier's first.
	var stop := NeighbourTour.next_stop(plan, run.room)
	if stop.x > 0:
		through_dark(tour_reached.emit.bind(stop.x, stop.y))
		return
	if Tiers.PATHS.has(kind):
		run.path = kind
		Events.path_chosen.emit(kind)
		if fork_edits.has(kind):
			# Rules §8б.18: the path changes the run up to the next fork.
			var before: Array[Dictionary] = plan.rooms.duplicate(true)
			plan.apply_edit(fork_edits[kind])
			path_edited.emit(kind, TierPlan.edit_text(fork_edits[kind], before))
		# Rules §8ям.1: the path's decrees as many as before - none in the vents,
		# never two in a row.
		plan.fix_decrees(run.room, run.run_seed, kind)
	fork_edits = {}
	run.room += 1
	# Up from the shelter, by the hall in a new game's first run: the house on the way to the first tier.
	var up := port.live.state == State.BASEMENT or port.live.state == State.HALL
	# Not from inside the door's own physics callback: the room is rebuilt, the door with it.
	through_dark(port.on_enter_room.bind(true), _show_house.bind(TIER_SHOW.SHELTER, run.level, _start_ready) if up else Callable())


## The house between the tiers (docs/tasks/139_tower_between_tiers.md) in the door's full dark, `on` called once it is
## over - at once with nobody to play it. The next tier's art is asked of the loader as it begins, not before: its own
## pictures come first; its end waits while `loaded` is false (empty: for nothing).
func _show_house(on: Callable, from: int, to: int, loaded: Callable) -> void:
	# The pause menu opened while the dark came: it lies over the house, and the house would take its keys.
	if port.live.get_tree().paused:
		on.call()
		return
	var cue := TIER_SHOW.cue(from, to)
	cue.may_end = loaded
	cue.began.connect(PropPreload.enter.bind(to))
	cue.finished.connect(on.unbind(1))
	stage_due.emit(cue)
	if cue.taken():
		TIER_SHOW.mark_seen(to)
	else:
		cue.pass_by()


## Rules §8ю.4: the next room built in a door's dark (RoomFade, `room/fade`); with 0
## at the end of this frame. `show` - what plays in that dark before the build (RoomFade.through); none with 0. The
## build waits in the dark while `loaded` is false (empty: for nothing).
func through_dark(then: Callable, show := Callable(), loaded := _start_ready) -> void:
	var dark := port.tuned(&"room/fade")
	if dark <= 0.0 and fade == null:
		then.call_deferred()
		return
	if dark > 0.0:
		_see_out()
	# A tier's art may still load as its stairs are left (PropPreload.enter), its enemies still warm: the dark waits
	# with its bar, a body a frame. As the stairs begin they hold a moment more for the same warm-up.
	fade_node().through(then, dark, loaded, func() -> bool: return not port.cover_waits_warm(), show)


## The dark of §8ю.4, made at its first use.
func fade_node() -> RoomFade:
	if fade == null:
		fade = RoomFade.new()
		fade.name = "RoomFade"
		port.live.add_child(fade)
	return fade


## A run's start in the full dark, so the scene's build does not freeze the picture: the scene built,
## its first frames drawn, the shelter's enemies warmed, the props' loads done (PropPreload) - lifted
## once all is ready (RoomFade.cover). Not headless (nothing drawn), not with `room/fade` 0 (the
## tests) or `room/start_cover` 0. Nothing paused, no input waited for.
func cover_start() -> void:
	# The first ask walks every script of the game, over a second: paid here with the scene's build, else room 1's own
	# build pays it (its enemies' growth asks for a default). With no picture too: it is no drawing, the walk is the same.
	Knob.tables()
	if DisplayServer.get_name() == "headless" or port.tuned(&"room/fade") <= 0.0 or port.tuned(&"room/start_cover") < 0.5:
		return
	if not port.live.is_inside_tree():
		return
	fade_node().cover(_start_ready, START_COVER_LIFT, START_COVER_MAX_SEC)


## The covered start may lift, the next room may be built: the loads done, the warm-up built.
func _start_ready() -> bool:
	return PropPreload.is_done() and not port.cover_waits_warm()


## The ways out of a fork with `places` door places: all three paths when there
## are three places, else two of them - drawn by the room's seed. Rules §8г.20:
## the vents only while their own places last the stretch after it.
func fork_paths(places: int, avoid: StringName = &"") -> Array[StringName]:
	var run := port.live.run
	var plan := port.scene.plan()
	var paths: Array[StringName] = Tiers.PATHS.duplicate()
	if run != null and plan != null and not plan.vent_fits(run.room, run.tier_used, port.rewards_on()):
		paths.erase(Tiers.VENT)
	# Rules §8яв.2г: from tier 2 on the vents only when drawn as the tier began (t2/vent_offer).
	if run != null and not Tiers.def(run.level).base and not run.vent_offer:
		paths.erase(Tiers.VENT)
	# §8ц.8: the house's favourite left out while two others still fill the places
	# (a fork of two: both doors the other paths); with three it is shut at its door.
	if avoid != &"" and paths.has(avoid) and paths.size() - 1 >= mini(maxi(places, 2), paths.size()):
		paths.erase(avoid)
	if places >= paths.size():
		return paths
	var rng := run.rng(RunState.STREAM_TIER + 1)
	while paths.size() > maxi(places, 2):
		paths.remove_at(rng.randi_range(0, paths.size() - 1))
	return paths


## Rules §8е.2: the hero came into the room - its LED boards say so
## first: «ЗАФИКСИРОВАН ПОСТОРОННИЙ · ЭТАЖ <level> · КОМНАТА <room>»; §8р.2
## in room 1 of a tier «ПОСТОРОННИЙ · ПОПЫТКА №<story/returns + 1>»; §8р.1
## their notices the place's (board_set()).
func announce_intruder() -> void:
	var run := port.live.run
	if not port.live.is_inside_tree():
		return
	var notices := board_set()
	var attempt := MetaStore.story_returns() + 1 if port.scene.plan() != null and run.room == 1 else 0
	for board in port.live.get_tree().get_nodes_in_group(LedBoard.GROUP):
		if port.scene.arena().is_ancestor_of(board) and board is LedBoard:
			(board as LedBoard).use_set(notices)
			(board as LedBoard).intruder(run.level, run.room, attempt)


## Rules §8р.1: the notices' set of the room in progress (TierDef.board_*) - the stairs between
## the tiers (room 0 from tier 2 on), the boss's room (BossDef.board), a tier's rooms (tier 1's with no run). §8яэ.1-4
## tier 3's (the Kadrovik's BOSS3), tier 4's (the Conductor's BOSS4),
## §8ф.3 the spire's on the roof past its stairs.
func board_set() -> StringName:
	var run := port.live.run
	var plan := port.scene.plan()
	if run == null or plan == null:
		return LedBoard.T1
	var def := Tiers.def(run.level)
	if run.room == 0 and def.board_stairs != &"":
		return def.board_stairs
	if plan.type_of(run.room) == Tiers.BOSS:
		return def.boss.board
	return def.board_rooms


## The tier's first path drawn by the seed. Rules §8яв.2г: tier 2's first
## stretch the workshop or the store, never the vents; the vents at its fork's
## door with t2/vent_offer, drawn now (with §8г.20's places) - the guarantee of
## §8яв.2в counts by it (run.vent_offer).
func draw_tier_paths(tier: int) -> void:
	var run := port.live.run
	var plan := port.scene.plan()
	var first := RandomNumberGenerator.new()
	first.seed = hash([run.run_seed, &"path", tier])
	run.path = Tiers.PATHS[first.randi_range(0, Tiers.PATHS.size() - 1)]
	run.vent_offer = false
	if Tiers.def(tier).base:
		return
	# Tier 2 and the roof: the workshop or the store - the roof is its own fight,
	# never the vents' creeps.
	var stretch: Array[StringName] = [Tiers.STAIRS, Tiers.FLATS]
	run.path = stretch[first.randi_range(0, stretch.size() - 1)]
	var offer := RandomNumberGenerator.new()
	offer.seed = hash([run.run_seed, &"vent_offer", tier])
	var forks := plan.forks()
	var drawn := offer.randf() < Tiers.knob("vent_offer", tier)
	run.vent_offer = drawn and not forks.is_empty() and plan.vent_fits(forks[0], {}, port.rewards_on())


## The doors the hero leaves the room by (its «дальше», a fork's), as open_doors
## opens them.
func exit_doors() -> Array[Door]:
	var run := port.live.run
	var plan := port.scene.plan()
	var doors := port.scene.arena().get_doors()
	var out: Array[Door] = []
	if doors.is_empty():
		return out
	var fork := plan != null and run.room >= 1 and run.room <= plan.rooms.size() and bool(plan.rooms[run.room - 1].get("fork_after", false))
	for index in (mini(doors.size(), 3) if fork and doors.size() >= 2 else 1):
		out.append(doors[index])
	return out
