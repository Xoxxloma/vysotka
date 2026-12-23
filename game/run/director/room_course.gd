## The room's course put together (docs/engineering.md §14 П1, П6): its services - the rooms, the doors with the easter
## rooms, the decrees, the fight - each made on its port with the live run and its scene, and the ports' answers that
## are the course's own services' one another's. The director makes it, takes the services and gives the ports the rest
## (its own answers, the run's other services'). It names no director. No class_name:
## preload("res://run/director/room_course.gd").
extends RefCounted

const LIVE := preload("res://run/run_live.gd")
const SCENE := preload("res://run/director/scene_port.gd")
const ROOMS := preload("res://run/director/rooms.gd")
const DOORS := preload("res://run/director/doors.gd")
const DECREES := preload("res://run/director/decrees.gd")
const FIGHT := preload("res://run/director/fight.gd")

var rooms: ROOMS
var doors: DOORS
var decrees: DECREES
var fight: FIGHT


func _init(live: LIVE, scene: SCENE) -> void:
	var rooms_port := ROOMS.RoomsPort.new()
	rooms_port.live = live
	rooms_port.scene = scene
	var doors_port := DOORS.DoorsPort.new()
	doors_port.live = live
	doors_port.scene = scene
	var easter_port := DOORS.EasterPart.EasterPort.new()
	easter_port.live = live
	easter_port.scene = scene
	var decrees_port := DECREES.DecreesPort.new()
	decrees_port.live = live
	decrees_port.scene = scene
	var fight_port := FIGHT.FightPort.new()
	fight_port.live = live
	fight_port.scene = scene
	rooms = ROOMS.new(rooms_port)
	doors = DOORS.new(doors_port)
	doors.easter = DOORS.EasterPart.new(easter_port)
	decrees = DECREES.new(decrees_port)
	fight = FIGHT.new(fight_port)
	_link(rooms, doors, decrees, fight)


## The ports' answers of the course's own (static: the answers keep the services, not this).
static func _link(rooms_part: ROOMS, doors_part: DOORS, decrees_part: DECREES, fight_part: FIGHT) -> void:
	var rooms_port := rooms_part.port
	rooms_port.on_decree = func() -> Decree: return decrees_part.decree if is_instance_valid(decrees_part.decree) else null
	rooms_port.on_end_decree = decrees_part.end_decree
	rooms_port.on_decree_for = decrees_part.decree_for
	rooms_port.on_make_decree = decrees_part.make_decree
	rooms_port.on_begin_decree = decrees_part.begin_decree
	rooms_port.on_announce_intruder = doors_part.announce_intruder
	rooms_port.on_draw_tier_paths = doors_part.draw_tier_paths
	rooms_port.on_clear_forks = func() -> void: doors_part.fork_edits = {}
	rooms_port.on_player_health = fight_part.player_health
	rooms_port.on_refill_armor = fight_part.refill_armor
	rooms_port.on_update_drum = fight_part.update_drum
	doors_part.port.on_enter_tier = rooms_part.enter_tier
	var easter_port := doors_part.easter.port
	easter_port.on_set_info = rooms_part.set_info
	easter_port.on_drop_waves = rooms_part.drop_waves
	easter_port.on_player_health = fight_part.player_health
	easter_port.on_update_drum = fight_part.update_drum
	easter_port.on_through_dark = doors_part.through_dark
	easter_port.on_announce_intruder = doors_part.announce_intruder
	easter_port.on_open_next = doors_part.open_next
	easter_port.on_door_entered = doors_part.on_door_entered
	easter_port.on_end_decree = decrees_part.end_decree
	decrees_part.port.on_info = rooms_part.info
	decrees_part.port.on_room_waves = func() -> Array: return rooms_part.room_waves
	decrees_part.port.on_restart_waves = rooms_part.restart_waves
	fight_part.port.on_heal = rooms_part.heal
