## The decrees (rules §8ям): which one a room has, its start and end, F1's force. A service of the run
## (docs/engineering.md §14 П1, П6): it holds the room's decree, sees its port (DecreesPort), names no director and
## no neighbour; its start and end and the room it lets go it tells by its signals.
## No class_name: preload("res://run/director/decrees.gd").
extends Node

## Rules §8ям: a decree began in the room in progress / ended (the director's decree_started, decree_ended).
signal decree_started(id: StringName)
signal decree_ended(id: StringName)
## A decree that held the room let it go: the room clears now (the director's end_room()).
signal room_released

const DecreesPort := preload("res://run/director/decrees_port.gd")
const LAYOUT := preload("res://run/decree_layout.gd")
const State := DecreesPort.LIVE.State

var port: DecreesPort
## Rules §8ям: the decree of the room in progress (null none).
var decree: Decree


func _init(p_port: DecreesPort) -> void:
	port = p_port
	name = "DecreesPart"


## The decree of the room in progress, null for none (one gone or on its way out none).
func live_decree() -> Decree:
	return decree if is_instance_valid(decree) and not decree.is_queued_for_deletion() else null


## The id of the room's decree, &"" for none.
func decree_id() -> StringName:
	var now := live_decree()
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
	if not Decree.enabled() or not Decree.fits_room(planned, type, LAYOUT.is_added(slot)):
		return &""
	return planned if Decree.exists(planned) else &""


## `id`'s decree in the fighting room under way, the one there before ended
## (F1's force; a test's own start). Its places and shape() are the room's
## already. The decree, null outside a fight or with no script for `id`.
func start_decree(id: StringName) -> Decree:
	var arena := port.scene.arena()
	if port.live.state != State.FIGHT or arena == null or port.live.run == null:
		return null
	end_decree()
	if make_decree(id) == null:
		return null
	decree.layout = arena.layout
	arena.get_node(^"Geometry").add_child(decree)
	if port.info() != null:
		port.info().decree = id
	begin_decree()
	return decree


## `id`'s decree made the room's and set up (the room before's ended already); not in the tree yet, not begun.
## Null for &"" or an id with no script.
func make_decree(id: StringName) -> Decree:
	decree = Decree.make(id) if id != &"" else null
	if decree != null:
		var run := port.live.run
		var scene := port.scene
		decree.setup(port.live, scene.arena(), scene.hero(), scene.waves(), hash([run.run_seed, run.level, run.room, &"decree"]), scene.enemy_scenes, scene.drum())
		decree.released.connect(decree_released)
		decree.waves_asked.connect(port.on_restart_waves)
	return decree


## The room's decree begins once its room is built (in the tree): its line on the boards, decree_started.
func begin_decree() -> void:
	if not is_instance_valid(decree) or decree.is_begun() or not decree.is_inside_tree():
		return
	decree.room_waves = port.room_waves()
	decree.start()
	var had := port.live.run.decrees_had
	if not had.has(decree.id):
		had.append(decree.id)
	# §8ям.3: the Housekeeper's line on the room's boards, first in their queue.
	_announce_decree(decree.id)
	decree_started.emit(decree.id)


## §8ям.3: one of `id`'s board lines (DECREE_<ID>_BOARD_<N>, by the room's
## seed) on the boards of the room, before whatever else they had to say.
func _announce_decree(id: StringName) -> void:
	var run := port.live.run
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([run.run_seed, run.level, run.room, &"decree_board"]) if run != null else 0
	var line := Decree.board_line(id, rng)
	var arena := port.scene.arena()
	if line.is_empty() or arena == null:
		return
	for board in port.live.get_tree().get_nodes_in_group(LedBoard.GROUP):
		if board is LedBoard and arena.is_ancestor_of(board):
			(board as LedBoard).react(line)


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
		decree_ended.emit(gone_id)


## The room's waves down (the director's end_room): a decree that holds the room lets it go itself
## (decree_released) - true while it holds; the others hear the fight is over.
func fight_over() -> bool:
	if is_instance_valid(decree) and decree.is_begun():
		if decree.holds_clear():
			return true
		decree.cleared()
	return false


## A decree that held the room (Decree.holds_clear) let it go: the room clears now.
func decree_released() -> void:
	if port.live.state == State.FIGHT and is_instance_valid(decree) and not decree.holds_clear():
		room_released.emit()


## §8ям.4: F1's `decree/force` turned to a decree - in the fight under way at once.
func on_decree_knob(key: StringName, _value: float) -> void:
	if key != &"decree/force" or port.live.state != State.FIGHT or port.live.run == null or port.scene.plan() == null:
		return
	var forced := Decree.forced()
	if forced == &"" or forced == decree_id() or not Tiers.FIGHTING.has(port.room_type()):
		return
	start_decree(forced)
