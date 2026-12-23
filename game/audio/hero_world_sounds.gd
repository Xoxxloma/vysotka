## The hero's, the world's and the interface's sounds on Events; the hero's steps, one a stride, by the place's
## floor; the room's ambience by its place. AudioDirector's child; silent where a file is not there yet.
extends Node

const MORE := preload("res://audio/more_sfx.gd")
const ZONE_ROOM := preload("res://rooms/zone_room.gd")
## A step a stride: `steps/stride_run_m` at the run's speed (player/speed), `steps/stride_walk_m` at the
## shelter's walk (hero/shelter_speed), between them by his speed - a run's pace, not a patter. A jump of more
## than TELEPORT in a frame is a teleport, no step.
const TUNING: Dictionary[StringName, float] = {
	&"steps/stride_run_m": 1.6,
	&"steps/stride_walk_m": 0.9,
}
const TELEPORT := 2.0
## The psychosis' thresholds crossed upward.
const THRESHOLDS: Array[float] = [40.0, 70.0]

var files: SfxPlayer
var _last_at := Vector3.INF
var _walked: float = 0.0
var _casing: int = -1
var _psychosis: float = 0.0
## The room whose ambience sounds (its layout's instance).
var _room: int = 0
## The psychosis breaking down - as last seen (§8яу.1).
var _breaking: bool = false
## The room, the hero, the belts, the decrees, the puddles (their groups kept: engineering §11.2).
var _arenas: GroupList
var _heroes: GroupList
var _belts: GroupList
var _decrees: GroupList
var _puddles: GroupList


func _ready() -> void:
	name = "HeroWorldSounds"
	_arenas = GroupList.new(get_tree(), Groups.ARENA, Arena)
	_heroes = GroupList.new(get_tree(), Groups.PLAYER, Hero)
	_belts = GroupList.new(get_tree(), Conveyor.GROUP, Conveyor)
	_decrees = GroupList.new(get_tree(), Decree.GROUP, Decree)
	_puddles = GroupList.new(get_tree(), WaterPuddle.GROUP, WaterPuddle)
	Events.player_healed.connect(_play_flat.bind(&"hero_heal").unbind(1))
	Events.player_fell.connect(_play_flat.bind(&"hero_fall").unbind(1))
	Events.player_seized.connect(_play_flat.bind(&"hero_seized").unbind(1))
	Events.module_picked.connect(_play_flat.bind(&"module_pick").unbind(1))
	Events.room_cleared.connect(_play_flat.bind(&"room_clear"))
	Events.wave_started.connect(_play_flat.bind(&"wave_start").unbind(2))
	Events.card_shown.connect(_play_flat.bind(&"card_shown").unbind(2))
	Events.meta_bought.connect(_play_flat.bind(&"shop_buy").unbind(4))
	Events.meta_reset.connect(_play_flat.bind(&"shop_reset").unbind(2))
	Events.teacher_task_done.connect(_play_flat.bind(&"task_done").unbind(2))
	Events.lift_warned.connect(_play_at.bind(&"lift_hum").unbind(1))
	Events.lift_passed.connect(_play_at.bind(&"lift_pass").unbind(1))
	Events.lift_clanged.connect(_play_at.bind(&"lift_thud"))
	Events.casing_changed.connect(_on_casing_changed)
	Events.screen_changed.connect(_on_screen_changed)
	Events.module_resolved.connect(_on_module_resolved)
	Events.psychosis_changed.connect(_on_psychosis_changed)
	Events.thing_broken.connect(_on_thing_broken)
	Events.obstacle_broken.connect(_on_obstacle_broken)
	Events.door_taken.connect(_on_door_taken)


func _process(delta: float) -> void:
	if files == null or not is_inside_tree():
		return
	var arena := _arenas.first() as Arena
	var layout := arena.layout if arena != null else null
	var room := layout.get_instance_id() if layout != null else 0
	if room != _room:
		_room = room
		files.set_ambience(ambience_of(layout))
	_step(layout, delta)
	_watch_drum()


## The psychosis broke down.
func _watch_drum() -> void:
	var breaking := PsychosisLoop.breaking(get_tree())
	if breaking and not _breaking:
		files.play(&"psy_breakdown")
	_breaking = breaking


func _play_flat(id: StringName) -> void:
	files.play(id)


func _play_at(at: Vector3, id: StringName) -> void:
	files.play(id, at)


## The casing took a blow - a charge spent.
func _on_casing_changed(charges: int) -> void:
	if _casing >= 0 and charges < _casing:
		files.play(&"casing_absorb")
	_casing = charges


## The screen held the room's first blow (spent, not ready).
func _on_screen_changed(ready: bool) -> void:
	if not ready:
		files.play(&"screen_block")


## A module installed or scrapped.
func _on_module_resolved(_module: StringName, action: StringName, _chamber: int) -> void:
	if action == &"install":
		files.play(&"module_install")
	elif action == &"scrap":
		files.play(&"module_scrap")


## The psychosis crossed 40 or 70 upward; with the ladder (§8яу.44) its steps up and down are its own
## (psychosis_ladder.gd: Events.sfx).
func _on_psychosis_changed(total: float, _base: float, _accumulated: float) -> void:
	if Psychosis.ladder_on():
		_psychosis = total
		return
	for threshold: float in THRESHOLDS:
		if _psychosis < threshold and total >= threshold:
			files.play(&"psy_threshold")
			break
	_psychosis = total


## A thing broke - its sound by what it is made of (MoreSfx.break_sound).
func _on_thing_broken(thing: Node3D, break_class: StringName, _cause: StringName) -> void:
	if not is_instance_valid(thing) or not thing.is_inside_tree():
		return
	var named := String(thing.name)
	var look: Node3D = (thing as Breakable).look if thing is Breakable else null
	if look != null:
		for part in Breakable.parts_of(look):
			var model := Breakable.model_of(part)
			if model != null:
				named += " " + Breakable.prop_of(model)
	files.play(MORE.break_sound(named, break_class), thing.global_position)


## The same for a room's obstacle (its kind its name), at its middle.
func _on_obstacle_broken(index: int, break_class: StringName) -> void:
	var arena := _arenas.first() as Arena if is_inside_tree() else null
	if arena == null or arena.layout == null or index >= arena.layout.obstacles.size():
		return
	var middle := arena.layout.obstacles[index].get_center()
	files.play(MORE.break_sound(String(arena.layout.obstacle_kind(index)), break_class), arena.to_global(Vector3(middle.x, 0.5, middle.y)))


## Through a door - a flat's or a hall's door, the stairs', the vent's grate.
func _on_door_taken(kind: StringName) -> void:
	files.play(MORE.DOORS.get(kind, &"door_wood"))


## A step a stride the hero walks - its sound by the place's floor, the water's where the flood or a wet spot
## holds him. On a belt only his own walk counts (his speed, not the belt's carry: standing on it is no walk).
func _step(layout: RoomLayout, delta: float = 0.0) -> void:
	var hero := _heroes.first() as Node3D
	if hero == null or not hero.is_inside_tree():
		_last_at = Vector3.INF
		return
	var at := hero.global_position
	if _last_at == Vector3.INF or at.distance_to(_last_at) > TELEPORT or (hero is Hero and (hero as Hero).is_dashing()) or absf(at.y) > 0.3:
		_last_at = at
		return
	var moved := Vector2(at.x - _last_at.x, at.z - _last_at.z).length()
	_last_at = at
	var body := hero as CharacterBody3D
	if body != null and on_belt(_belts.nodes(), at):
		moved = minf(moved, Vector2(body.velocity.x, body.velocity.z).length() * delta)
	_walked += moved
	if _walked < stride_of(Vector2(body.velocity.x, body.velocity.z).length() if body != null else INF):
		return
	_walked = 0.0
	files.play(step_of(layout, at, _decrees.nodes(), _puddles.nodes()))


## The stride at `speed` (m/s): the walk's at the shelter's pace and under,
## the run's at the run's and over, between them in proportion.
static func stride_of(speed: float) -> float:
	var walk := Tuning.f(&"hero/shelter_speed", Player.TUNING_DEFAULTS[&"hero/shelter_speed"])
	var run := Tuning.f(&"player/speed", Player.TUNING_DEFAULTS[&"player/speed"])
	var share := clampf(inverse_lerp(walk, run, speed), 0.0, 1.0) if run > walk else 1.0
	return lerpf(tuned(&"steps/stride_walk_m"), tuned(&"steps/stride_run_m"), share)


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## True where one of `belts` (Conveyor.GROUP's members) carries what stands at `at` (Conveyor.carries_at).
static func on_belt(belts: Array[Node], at: Vector3) -> bool:
	for belt: Node in belts:
		if belt is Conveyor and (belt as Conveyor).carries_at(at):
			return true
	return false


## The step's sound on the floor of `layout` at `at`: the water's in a decree's water or a wet puddle
## (`decrees`, `puddles`: Decree.GROUP's and WaterPuddle.GROUP's members).
static func step_of(layout: RoomLayout, at: Vector3, decrees: Array[Node], puddles: Array[Node]) -> StringName:
	for decree: Node in decrees:
		if decree is Decree and (decree as Decree).in_water(at):
			return &"step_water"
	for node: Node in puddles:
		var puddle := node as WaterPuddle
		if puddle != null and not puddle.is_queued_for_deletion() and puddle.is_wet() and puddle.holds(at):
			return &"step_water"
	if layout == null:
		return &"step_concrete"
	if layout.id == RoofRoom.ID or layout.surface == RoomLayout.SURFACE_FACTORY:
		return &"step_grate"
	if layout.surface == RoomLayout.SURFACE_DUCT or layout.themes.has(&"vent"):
		return &"step_metal"
	if layout.path == Tiers.FLATS:
		return &"step_wood"
	return &"step_concrete"


## The ambience of a room: the basement's own (no house there); the roof's; the
## place's loop - the stairs (the hall, the stairway between the tiers), the vent, the
## flats, tier 2's workshops - with the house's hum over it on tiers 1-2; a room of
## no place the hum alone; the studio none.
static func ambience_of(layout: RoomLayout) -> Array[StringName]:
	var out: Array[StringName] = []
	if layout == null or layout.id == StudioRoom.ID:
		return out
	# §8яяа.2: a room with its own loops (the Zone's wind and drips, ZoneRoom).
	if layout.has_meta(ZONE_ROOM.AMBIENCE_META):
		out.assign(layout.get_meta(ZONE_ROOM.AMBIENCE_META))
		return out
	if layout.id == Basement.ID:
		out.append(&"amb_shelter_loop")
		return out
	if layout.id == RoofRoom.ID:
		out.append(&"amb_roof_loop")
		return out
	var tier_2 := layout.surface == RoomLayout.SURFACE_FACTORY or String(layout.id).begins_with(PlaceKit.T2_PREFIX) or layout.id == AssemblyHall.ID
	if layout.themes.has(&"vent") or layout.surface == RoomLayout.SURFACE_DUCT:
		out.append(&"amb_vent_loop")
	elif tier_2:
		out.append(&"amb_workshops_loop")
	elif layout.id == Lobby.ID or layout.id == Stairway.ID or layout.path == Tiers.STAIRS:
		out.append(&"amb_stairwell_loop")
	elif layout.path == Tiers.FLATS:
		out.append(&"amb_flats_loop")
	out.append(&"amb_house_hum_loop")
	return out
