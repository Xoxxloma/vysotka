## The room in progress as the run tells it (docs/engineering.md §3.5, §14 П3): what RunLive.room_started and
## Events.tier_room_started carry and RunLive.room_info() answers - the room's place in the tier, its kind, its
## layout and what the run marked on it. Filled by the run's rooms part; read by the log, the music, the interface.
class_name RoomInfo
extends RefCounted

# --- where it is (rules §8с.1, §8а) ---
## The tier (1..; the roof's level past them) and the room in it (from 1; 0 the stairs, the basement, the hall).
var level: int = 0
var room: int = 0
## The rooms of the tier's plan, and how many tiers the run may go through.
var rooms: int = 0
var levels: int = 0
## The room in the tier and the tier's rooms, as the plan counts them (the log's).
var tier_room: int = 0
var tier_rooms: int = 0
## Past the middle rest of the tier (§8а.2).
var second_half: bool = false

# --- what it is ---
## Its type in the plan (Tiers: fight, elite, rest, boss, event; the stairs, the basement, the hall; an easter's
## room its own; the Host's arena his role).
var type: StringName = &""
## A fight or not, and its kind as the log says (Tiers.FIGHT / Tiers.REST; an easter's room its type).
var fight: bool = false
var kind: StringName = &""
## The room behind the two doors (§8б.18); false now: no room tells it.
var choice: bool = false
## Its waves (how many; 0 a room with no fight).
var waves: int = 0
## §8як.17: its number among the tier's fighting rooms (0 a rest, the boss); §8ят: a soft one.
var ordinal: int = 0
var soft: bool = false
## Rules §8а.16: the next room's type, &"" when not known (a fork chooses it, §8б.18).
var next_type: StringName = &""

# --- its place (§8а.8: only the place is borrowed from a neighbour's pool) ---
## The path the run goes by and the path whose pool gave the place.
var path: StringName = &""
var place_path: StringName = &""
## The room's template and layout (RoomLayout.id), mirrored or not.
var template: StringName = &""
var layout: StringName = &""
var mirrored: bool = false

# --- what the run marked on it ---
## §8ям: its decree, &"" none.
var decree: StringName = &""
## §8ш.7: its event, &"" none.
var event: StringName = &""
## §8ш.7: the stray thing's line first on its boards, "" none.
var stray_board: String = ""
## §13.11: its track and where in it the room enters (s; -1 none: a boss's room, no fight), a crowded room
## (MusicVariants.crowded), the chief's room.
var music: StringName = &""
var music_at: float = -1.0
var crowd: bool = false
var chief: bool = false
## §13.11: a boss's room's own track (BossRoom.track: its BossDef's), &"" the tier's (a stand-in, the roof).
var boss_track: StringName = &""
## What a boss's fight does with its track (BossRoom.music); null no boss's room.
var lead: MusicLead
## An easter's room: its id, its place's name key and whether the wave line shows (true but where it says not).
var easter: StringName = &""
var place: StringName = &""
var wave_line: bool = true
## §8яяа.7: the camera straight down in it (the Night shift's room).
var camera_top: bool = false


## Another of the same fields: what a signal hands out, so that the run's later marks stay off a listener's.
func copy() -> RoomInfo:
	var out := RoomInfo.new()
	for property: Dictionary in get_property_list():
		var usage: int = property["usage"]
		var field: StringName = property["name"]
		if usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			out.set(field, get(field))
	return out
