## The decrees (rules §8ям, task 31): which a room has, its start and end, F1's force.
## RunDirector's part (task 32 T2): its state stays on the director till the next pass, hence `d.`.
extends Node

var d: RunDirector
var ctx: RunContext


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
func _decree_for(slot: Dictionary, type: StringName) -> StringName:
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
	_end_decree()
	d._decree = Decree.make(id)
	if d._decree == null:
		return null
	d._decree.setup(d, ctx.arena, ctx.hero, ctx.waves, hash([d.run.run_seed, d.run.level, d.run.room, &"decree"]))
	d._decree.layout = ctx.arena.layout
	ctx.arena.get_node(^"Geometry").add_child(d._decree)
	d._room_info["decree"] = id
	_start_decree()
	return d._decree


func _start_decree() -> void:
	if not is_instance_valid(d._decree) or d._decree.is_begun() or not d._decree.is_inside_tree():
		return
	d._decree.start()
	# §8ям.3: the Housekeeper's line on the room's boards, first in their queue.
	_announce_decree(d._decree.id)
	d.decree_started.emit(d._decree.id)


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
	if d.run == null or d.run.tier == null or not Decree.enabled():
		return out
	if Tiers.PATHS.has(kind):
		return d.run.tier.decrees_after(d.run.room, kind, d._fork_edits.get(kind, {}), d.run.run_seed)
	var next := d.run.tier.decree_of(d.run.room + 1)
	if next != &"":
		out.append(next)
	return out


## The room's decree ended and gone (the next room, the stairs, the run's end).
func _end_decree() -> void:
	if d._decree == null:
		return
	var was := d._decree
	d._decree = null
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
	if d.state == RunDirector.State.FIGHT and is_instance_valid(d._decree) and not d._decree.holds_clear():
		d._on_room_cleared()


## §8ям.4: F1's `decree/force` turned to a decree - in the fight under way at once.
func _on_decree_knob(key: StringName, _value: float) -> void:
	if key != &"decree/force" or d.state != RunDirector.State.FIGHT or d.run == null or d.run.tier == null:
		return
	var forced := Decree.forced()
	if forced == &"" or forced == decree_id() or not Tiers.FIGHTING.has(d.room_type()):
		return
	start_decree(forced)
