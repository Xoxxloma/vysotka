## The decrees (rules §8ям): which one a room has, its start and end, F1's force.
## RunDirector's part: it holds the room's decree.
extends Node

var d: RunDirector
var ctx: RunContext
## Rules §8ям: the decree of the room in progress (null none).
var decree: Decree


func _init(director: RunDirector) -> void:
	d = director
	ctx = d.ctx
	name = "DecreesPart"


## The id of the room's decree, &"" for none.
func decree_id() -> StringName:
	var now := d.decree()
	return now.id if now != null else &""


## §8ям.4: the decree of the tier's room `slot` of `type` - F1's
## (`decree/force`, in any fighting room) or the plan's (`decree/enabled`);
## &"" none, or its script not there yet.
func decree_for(slot: Dictionary, type: StringName) -> StringName:
	if not Tiers.FIGHTING.has(type):
		return &""
	var forced := Decree.forced()
	if forced != &"":
		return forced if Decree.exists(forced) else &""
	var planned := StringName(slot.get("decree", &""))
	if not Decree.enabled() or not Decree.fits_room(planned, type):
		return &""
	return planned if Decree.exists(planned) else &""


## `id`'s decree in the fighting room under way, the one there before ended
## (F1's force; a test's own start). Its places and shape() are the room's
## already. The decree, null outside a fight or with no script for `id`.
func start_decree(id: StringName) -> Decree:
	if d.state != RunDirector.State.FIGHT or ctx.arena == null or d.run == null:
		return null
	end_decree()
	if make_decree(id) == null:
		return null
	decree.layout = ctx.arena.layout
	ctx.arena.get_node(^"Geometry").add_child(decree)
	if ctx.rooms.info() != null:
		ctx.rooms.info().decree = id
	begin_decree()
	return decree


## `id`'s decree made the room's and set up (the room before's ended already); not in the tree yet, not begun.
## Null for &"" or an id with no script.
func make_decree(id: StringName) -> Decree:
	decree = Decree.make(id) if id != &"" else null
	if decree != null:
		decree.setup(d, ctx.arena, ctx.hero, ctx.waves, hash([d.run.run_seed, d.run.level, d.run.room, &"decree"]), ctx.enemy_scenes, ctx.drum)
		decree.released.connect(decree_released)
		decree.waves_asked.connect(ctx.rooms.restart_waves)
	return decree


## The room's decree begins once its room is built (in the tree): its line on the boards, decree_started.
func begin_decree() -> void:
	if not is_instance_valid(decree) or decree.is_begun() or not decree.is_inside_tree():
		return
	decree.room_waves = ctx.rooms.room_waves
	decree.start()
	# §8ям.3: the Housekeeper's line on the room's boards, first in their queue.
	_announce_decree(decree.id)
	d.decree_started.emit(decree.id)


## §8ям.3: one of `id`'s board lines (DECREE_<ID>_BOARD_<N>, by the room's
## seed) on the boards of the room, before whatever else they had to say.
func _announce_decree(id: StringName) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([d.run.run_seed, d.run.level, d.run.room, &"decree_board"]) if d.run != null else 0
	var line := Decree.board_line(id, rng)
	if line.is_empty() or ctx.arena == null:
		return
	for board in d.get_tree().get_nodes_in_group(LedBoard.GROUP):
		if board is LedBoard and ctx.arena.is_ancestor_of(board):
			(board as LedBoard).react(line)


## §8ям.2: the decrees behind a door of `kind` - a fork's path: its stretch as
## the path would make it (its edit, the vents' none); the one door on: the
## next room's. None with the plan's decrees off.
func door_decrees(kind: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	if d.run == null or ctx.plan == null or not Decree.enabled():
		return out
	if Tiers.PATHS.has(kind):
		return ctx.plan.decrees_after(d.run.room, kind, ctx.doors.fork_edits.get(kind, {}), d.run.run_seed)
	var next := ctx.plan.decree_of(d.run.room + 1)
	if next != &"":
		out.append(next)
	return out


## The room's decree ended and gone (the next room, the stairs, the run's end).
func end_decree() -> void:
	if decree == null:
		return
	var was := decree
	decree = null
	if not is_instance_valid(was):
		return
	var told := was.is_begun()
	var gone_id := was.id
	was.finish()
	# Never unhooked first (a node out of the tree queued may outlive the run):
	# decree() skips one queued already.
	Decree.drop(was)
	if told:
		d.decree_ended.emit(gone_id)


## A decree that held the room (Decree.holds_clear) let it go: the room clears now.
func decree_released() -> void:
	if d.state == RunDirector.State.FIGHT and is_instance_valid(decree) and not decree.holds_clear():
		d.end_room()


## §8ям.4: F1's `decree/force` turned to a decree - in the fight under way at once.
func on_decree_knob(key: StringName, _value: float) -> void:
	if key != &"decree/force" or d.state != RunDirector.State.FIGHT or d.run == null or ctx.plan == null:
		return
	var forced := Decree.forced()
	if forced == &"" or forced == decree_id() or not Tiers.FIGHTING.has(d.room_type()):
		return
	start_decree(forced)
