## Forks and doors: the doors of a cleared room and where each leads, a fork's paths, the door's dark (room/fade), the boards as the hero comes in.
## RunDirector's part (task 32 T2): its state stays on the director till the next pass, hence `d.`.
extends Node

## Task 27, §8: a covered start lifts over this, and holds at most that long.
const START_COVER_LIFT := 0.4
const START_COVER_MAX_SEC := 6.0
## Rules §8с.1: the sign over the door to tier 2's boss (its stand-in, till the
## Brigade, §8у).
const TIER2_BOSS_SIGN := &"ROUTE_T2_BOSS"
## §8яэ.2 (task 71): the sign over the door to tier 3's boss's stub.
const TIER3_BOSS_SIGN := &"ROUTE_T3_BOSS"
## Task 105.4: tier 4's stub's (the scriptwriter's 105.16, «генеральная репетиция»).
const TIER4_BOSS_SIGN := &"ROUTE_T4_BOSS"
## Task 49.P3: the stash between the tiers - the stairs' way up leads into it.
const StashPart := preload("res://run/director/stash.gd")
## Task 83 (rules §8яяа): the easter rooms - their door, the Zone, the exit room.
const EasterPart := preload("res://run/director/easter.gd")

var d: RunDirector
var stash: StashPart
var easter: EasterPart


func _init(director: RunDirector) -> void:
	d = director
	stash = StashPart.new(director)
	easter = EasterPart.new(director)
	name = "DoorsPart"


## A rest of the tier - the middle one, the one before the boss, or the stairs
## between the tiers (rules §8с.2: as the middle one).
func is_rest_room() -> bool:
	var type := d.room_type()
	return type == TierPlan.REST or type == TierPlan.REST_BOSS or type == Tiers.STAIRWAY


## «Разведка путей» (§8л): the types of the rooms of the segment `path` leads to
## at the fork open now (TierPlan.TITLES words them), in order, with the path's
## edit; empty without the purchase acting or off a fork.
func scouted_rooms(path: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	if d.run == null or d.run.tier == null or MetaPerks.steps_acting(&"scouting") <= 0:
		return out
	if d.run.room < 1 or d.run.room > d.run.tier.size() or not d.run.tier.rooms[d.run.room - 1]["fork_after"]:
		return out
	var plan := TierPlan.new()
	plan.rooms = d.run.tier.rooms.duplicate(true)
	if d._fork_edits.has(path):
		plan.apply_edit(d._fork_edits[path])
	for index in plan.segment(d.run.room):
		out.append(plan.rooms[index]["type"])
	return out


## §8ям.2 with «Разведка путей»: the decrees of the rooms scouted_rooms(`path`)
## gives, in its order (&"" none) - the path's edit and its vents applied.
func scouted_decrees(path: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	if scouted_rooms(path).is_empty():
		return out
	var plan := TierPlan.new()
	plan.number = d.run.tier.number
	plan.rooms = d.run.tier.rooms.duplicate(true)
	if d._fork_edits.has(path):
		plan.apply_edit(d._fork_edits[path])
	plan.fix_decrees(d.run.room, d.run.run_seed, path)
	for index in plan.segment(d.run.room):
		out.append(StringName(plan.rooms[index].get("decree", &"")))
	return out


## One door further; two, to a rest and to a fight, in front of the choice room.
## In a tier (rules §8а.5): at a fork the ways of the building, a hint over each.
func _open_doors() -> void:
	var doors := d._arena.get_doors()
	var kinds: Array[StringName] = [Door.KIND_NEXT]
	var labels: Array[String] = [Strings.of(RunDirector.LABEL_NEXT)]
	var boss := false
	if d.run.tier != null:
		if d.run.tier.type_of(d.run.room + 1) == TierPlan.BOSS:
			boss = true
			# Rules §8а.12: the sign over the door to the boss, her three lines;
			# §8с.1: tier 2's, its stand-in's.
			labels = [boss_sign(d.run.level)]
		elif d.run.tier.rooms[d.run.room - 1]["fork_after"] and doors.size() >= 2:
			kinds = fork_paths(doors.size(), d._talks_part._house_path_due())
			labels = []
			d._fork_edits = {}
			if d.rewards_on():
				# Rules §8б.19: what each path does to the run after the fork first,
				# then the hints - each promises only that.
				d._fork_edits = d.run.tier.plan_fork(d.run.room, kinds, d.run.rng(RunDirector.STREAM_TIER + 6), roundi(Tuning.f(&"aug/per_tier", 2.0)))
			for path in kinds:
				labels.append(TierPlan.hint_8b(d._fork_edits[path], d.run.level) if d._fork_edits.has(path) else TierPlan.hint_of(path, d.run.level))
	elif LevelTable.is_choice_room(d.run.room + 1) and d.has_drum() and doors.size() >= 2:
		var relief := Tuning.f(RunDirector.RELIEF_KEY, Psychosis.DEFAULTS[RunDirector.RELIEF_KEY])
		kinds = [Door.KIND_REST, Door.KIND_FIGHT]
		var heal := roundi(d._tuned(&"rest/heal"))
		# Task 79.8: no «здоровье +0» - the psychosis alone when the rest heals nothing.
		var rest := Strings.of(RunDirector.LABEL_REST) % [heal, roundi(relief)] if heal > 0 else Strings.of(RunDirector.LABEL_REST_PLAIN) % roundi(relief)
		labels = [rest, Strings.of(RunDirector.LABEL_FIGHT)]
	if doors.size() < kinds.size():
		push_error("RunDirector: the room `%s` has %d door places, %d needed" % [d._arena.layout.id, doors.size(), kinds.size()])
		return
	for index in kinds.size():
		var door := doors[index]
		if not door.entered.is_connected(d._on_door_entered):
			door.entered.connect(d._on_door_entered)
		door.open(kinds[index], labels[index], Door.SIGN_BOSS if boss else sign_of(kinds[index]))
		# Rules §8ям.2 (task 31): the decrees of the way behind it, on its sign.
		door.set_decrees(d.door_decrees(kinds[index]))
	# §8яяа.1 (task 83): one way on - the easter's door may show in the second place.
	if kinds.size() == 1 and not boss:
		easter.open_door(doors)
	# §8ц.7: the tier's favourite path shut at the first fork it is offered at.
	if d.run.tier != null and kinds.size() >= 2:
		d._talks_part._close_favourite(doors, kinds)
	d.doors_opened.emit(kinds)


## The sign over the door to tier `tier`'s boss: the Trio's three lines (§8а.12),
## tier 2's stand-in's (§8с.1), tier 3's stub's (§8яэ.2), tier 4's (105.4); the roof's as tier 2's.
static func boss_sign(tier: int) -> String:
	if tier < 2:
		return TierPlan.boss_text(Strings.of(TierPlan.BOSS_SIGN))
	if tier >= 4 and not Tiers.is_roof(tier):
		return Strings.of(TIER4_BOSS_SIGN)
	return Strings.of(TIER3_BOSS_SIGN if tier >= 3 and not Tiers.is_roof(tier) else TIER2_BOSS_SIGN)


## Rules §8б.19 (47.4): the pictogram painted before a door of `kind` - tier 2's
## ways their own (the workshop, the store; the cable tunnel the vent's), else its kind.
func sign_of(kind: StringName) -> StringName:
	if d.run != null and d.run.level >= 2:
		return {Door.KIND_STAIRS: Door.SIGN_WORKSHOP, Door.KIND_FLATS: Door.SIGN_STORE}.get(kind, kind)
	return kind


## The door of `kind` that let nobody through open again, its words kept.
func _reopen_door(kind: StringName) -> void:
	for door in d._arena.get_doors():
		if door.kind == kind and not door.is_open() and not door.is_locked():
			door.open(kind, door.get_label(), sign_of(kind))
			return


func _on_door_entered(kind: StringName) -> void:
	if d.state != RunDirector.State.CLEARED and d.state != RunDirector.State.BASEMENT and d.state != RunDirector.State.HALL:
		return
	# §8ю.4: while the dark comes, the room is left - another of its doors leads nowhere.
	if d._fade != null and d._fade.coming:
		return
	# Rules §8щ.1 (the lead): the boss's trophy still lying - the door says so,
	# once; pushed into again, it lets the hero go.
	if d.state == RunDirector.State.CLEARED and d.trophy_pickup() != null and not d._trophy_told:
		d._trophy_told = true
		Events.caption_requested.emit(Strings.of(RunDirector.CAPTION_TROPHY_LEFT), RunDirector.CAPTION_KIND)
		_reopen_door(kind)
		return
	# §8яяа.1 (task 83): the easter's door, the Zone's way out - the easter's part's.
	if easter.on_door(kind):
		return
	# Rules §8у.13: «Стартовый выбор» bought - the starting chamber chosen first.
	if d.state == RunDirector.State.BASEMENT and d.start_pick_due():
		d._talks_part._offer_start_pick(kind)
		return
	if d.state == RunDirector.State.BASEMENT and d.hall_due():
		# Rules §8н.7: out of the shelter into the hall first; room 1 after it.
		d._talks_part._drop_allies()
		d.lay_meta()
		_through_dark(d._start_hall)
		return
	if d.state == RunDirector.State.BASEMENT:
		# Out of the basement (§8з.3; by E, §8к.5): what was bought before the
		# climb is said, as «Начать» said it on the screen; the three stay behind.
		if d._climb_bought.is_empty() and not MetaPerks.is_on():
			d.climb_bought.emit(&"none", 0, MetaStore.scrap())
		d._talks_part._drop_allies()
		# Rules §8л.1: what was bought in the shelter acts from its door on.
		d.lay_meta()
	Events.door_taken.emit(kind)
	d._drop_pickups()
	d._drop_rewards()
	d._rewards_part._drop_upgrades()
	if d.run.tier != null:
		if d.room_type() == TierPlan.BOSS:
			# Rules §8с.1: out of the boss's room of a tier the run goes on from -
			# up the stairs to the next tier; its rooms counted for the summary (§8с.8).
			d._rooms_before_tier += d.run.room
			_through_dark(d._enter_tier.bind(d.run.level + 1))
			return
		# Task 49.P3: the stairs' way up into the stash first; its door on to room 1.
		if stash.due():
			_through_dark(stash.start)
			return
		# The neighbours' tour: its tier's last resident behind - the next tier's first.
		var stop := NeighbourTour.next_stop(d.run.tier, d.run.room)
		if stop.x > 0:
			_through_dark(d._f1_part.start_tour.bind(stop.x, stop.y))
			return
		if TierPlan.PATHS.has(kind):
			d.run.path = kind
			Events.path_chosen.emit(kind)
			if d._fork_edits.has(kind):
				# Rules §8б.18: the path changes the run up to the next fork.
				var before: Array[Dictionary] = d.run.tier.rooms.duplicate(true)
				d.run.tier.apply_edit(d._fork_edits[kind])
				d.path_edited.emit(kind, TierPlan.edit_text(d._fork_edits[kind], before))
			# Rules §8ям.1: the path's decrees as many as before - none in the vents,
			# never two in a row.
			d.run.tier.fix_decrees(d.run.room, d.run.run_seed, kind)
		d._fork_edits = {}
		d.run.room += 1
		_through_dark(d._start_room.bind(true))
		return
	d.run.room += 1
	if d.run.room > LevelTable.room_count():
		d.run.room = 1
		d.run.level += 1
		d.run.install_used = false
		d._heal(d._tuned(&"level/heal"))
		# The install mark of the drum widget.
		Events.drum_changed.emit()
	# Not from inside the door's own physics callback: the room is rebuilt, the door with it.
	_through_dark(d._start_room.bind(kind != Door.KIND_REST))


## Rules §8ю.4: the next room built in a door's dark (RoomFade, `room/fade`); at
## the end of this frame with 0, as before.
func _through_dark(then: Callable) -> void:
	var dark := d._tuned(&"room/fade")
	if dark <= 0.0 and d._fade == null:
		then.call_deferred()
		return
	_fade_node().through(then, dark)


## The dark of §8ю.4, made at its first use.
func _fade_node() -> RoomFade:
	if d._fade == null:
		d._fade = RoomFade.new()
		d._fade.name = "RoomFade"
		d.add_child(d._fade)
	return d._fade


## Task 27, §8 («Продолжить» froze the picture 4 s, the scene's build): a run's
## start in the full dark - the scene built, its first frames drawn, the shelter's
## enemies warmed, the props' loads done (PropPreload) - lifted once all is ready
## (RoomFade.cover). Not headless (nothing drawn), not with `room/fade` 0 (the
## tests) or `room/start_cover` 0. Nothing paused, no input waited for.
func _cover_start() -> void:
	if DisplayServer.get_name() == "headless" or d._tuned(&"room/fade") <= 0.0 or d._tuned(&"room/start_cover") < 0.5:
		return
	if not d.is_inside_tree():
		return
	_fade_node().cover(d._start_ready, START_COVER_LIFT, START_COVER_MAX_SEC)


## The ways out of a fork with `places` door places: all three paths when there
## are three places, else two of them - drawn by the room's seed. R-57 (rules
## §8г.20): the vents only while their own places last the stretch after it.
func fork_paths(places: int, avoid: StringName = &"") -> Array[StringName]:
	var paths: Array[StringName] = TierPlan.PATHS.duplicate()
	if d.run != null and d.run.tier != null and not d.run.tier.vent_fits(d.run.room, d.run.tier_used, d.rewards_on()):
		paths.erase(TierPlan.VENT)
	# Rules §8яв.2г: on tier 2 the vents only when drawn as the tier began (t2/vent_offer).
	if d.run != null and d.run.level >= 2 and not d.run.vent_offer:
		paths.erase(TierPlan.VENT)
	# §8ц.8: the house's favourite left out while two others still fill the places
	# (a fork of two: both doors the other paths); with three it is shut at its door.
	if avoid != &"" and paths.has(avoid) and paths.size() - 1 >= mini(maxi(places, 2), paths.size()):
		paths.erase(avoid)
	if places >= paths.size():
		return paths
	var rng := d.run.rng(RunDirector.STREAM_TIER + 1)
	while paths.size() > maxi(places, 2):
		paths.remove_at(rng.randi_range(0, paths.size() - 1))
	return paths


## Rules §8е.2 (task 13б): the hero came into the room - its LED boards say so
## first: «ЗАФИКСИРОВАН ПОСТОРОННИЙ · ЭТАЖ <level> · КОМНАТА <room>»; §8р.2 (task
## 21) in room 1 of a tier «ПОСТОРОННИЙ · ПОПЫТКА №<story/returns + 1>»; §8р.1
## their notices the place's (board_set()).
func _announce_intruder() -> void:
	if not d.is_inside_tree():
		return
	var notices := board_set()
	var attempt := MetaStore.story_returns() + 1 if d.run.tier != null and d.run.room == 1 else 0
	for board in d.get_tree().get_nodes_in_group(LedBoard.GROUP):
		if d._arena.is_ancestor_of(board) and board is LedBoard:
			(board as LedBoard).use_set(notices)
			(board as LedBoard).intruder(d.run.level, d.run.room, attempt)


## Rules §8р.1: the notices' set of the room in progress - the stairs between
## the tiers (room 0 of tier 2), the boss's room by its tier, a tier's rooms (the
## old levels of §8: tier 1's).
func board_set() -> StringName:
	if d.run == null or d.run.tier == null:
		return LedBoard.T1
	if d.run.level >= 3 and not d.on_roof():
		return _tier3_set() if d.run.level == 3 else _tier4_set()
	if d.run.room == 0 and d.run.level >= 2:
		return LedBoard.STAIRS
	# Rules §8ф.3: the spire's board on the roof - the set ROOF.
	if d.on_roof():
		return LedBoard.ROOF
	if d.run.tier.type_of(d.run.room) == TierPlan.BOSS:
		return LedBoard.BOSS2 if d.run.level >= 2 else LedBoard.BOSS1
	return LedBoard.T2 if d.run.level >= 2 else LedBoard.T1


## §8яэ.1-2, §8яэ.4 (tasks 71-72, the scriptwriter's sets): tier 3's notices - its
## stairs, its boss's room (the Kadrovik's BOSS3; the stub's «заглушка»), its other rooms.
func _tier3_set() -> StringName:
	if d.run.room == 0:
		return LedBoard.T3_STAIRS
	if d.run.tier.type_of(d.run.room) == TierPlan.BOSS:
		return LedBoard.BOSS3 if Kadrovik.on() else LedBoard.T3_STUB
	return LedBoard.T3_OFFICE


## Task 105.4 (the scriptwriter's 105.16 sets): tier 4's notices - its hall of arrival,
## its boss's stub («заглушка» on every line: the critic's §8.7, seen as a stub), its rooms.
func _tier4_set() -> StringName:
	if d.run.room == 0:
		return LedBoard.T4_STAIRS
	if d.run.tier.type_of(d.run.room) == TierPlan.BOSS:
		return LedBoard.T4_STUB
	return LedBoard.T4_HALL


## The tier's first path drawn by the seed. Rules §8яв.2г: tier 2's first
## stretch the workshop or the store, never the vents; the vents at its fork's
## door with t2/vent_offer, drawn now (with R-57's places) - the guarantee of
## §8яв.2в counts by it (run.vent_offer).
func _draw_tier_paths(tier: int) -> void:
	var first := RandomNumberGenerator.new()
	first.seed = hash([d.run.run_seed, &"path", tier])
	d.run.path = TierPlan.PATHS[first.randi_range(0, TierPlan.PATHS.size() - 1)]
	d.run.vent_offer = false
	if tier < 2:
		return
	# Tier 2 and the roof (the lead, the critic's note: the roof is its own fight,
	# never the vents' 0.7 creeps) - the workshop or the store.
	var stretch: Array[StringName] = [TierPlan.STAIRS, TierPlan.FLATS]
	d.run.path = stretch[first.randi_range(0, stretch.size() - 1)]
	var offer := RandomNumberGenerator.new()
	offer.seed = hash([d.run.run_seed, &"vent_offer", tier])
	var forks := d.run.tier.forks()
	var drawn := offer.randf() < Tiers.knob("vent_offer", tier)
	d.run.vent_offer = drawn and not forks.is_empty() and d.run.tier.vent_fits(forks[0], {}, d.rewards_on())


## The doors the hero leaves the room by (its «дальше», a fork's), as _open_doors
## opens them.
func _exit_doors() -> Array[Door]:
	var doors := d._arena.get_doors()
	var out: Array[Door] = []
	if doors.is_empty():
		return out
	var fork := d.run.tier != null and d.run.room >= 1 and d.run.room <= d.run.tier.rooms.size() and bool(d.run.tier.rooms[d.run.room - 1].get("fork_after", false))
	for index in (mini(doors.size(), 3) if fork and doors.size() >= 2 else 1):
		out.append(doors[index])
	return out
