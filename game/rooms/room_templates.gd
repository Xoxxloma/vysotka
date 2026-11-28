## The pool of hand-made room layouts. Pure data: adding a room is adding a
## function here and its id to IDS. Every layout is validated by tests
## (spawns free, every enemy spawn can reach the player spawn, loudspeakers on
## a wall the camera shows). The boss arena has no loudspeakers: no hunt there.
class_name RoomTemplates
extends RefCounted

const IDS: Array[StringName] = [
	&"open", &"pillars", &"hall", &"block", &"lanes", &"courtyard", &"split", &"bunkers",
]
const BOSS_ID := &"boss_arena"


## A fresh layout for `id`; `mirrored` flips it left-right.
static func make(id: StringName, mirrored: bool = false) -> RoomLayout:
	var layout: RoomLayout
	match id:
		&"open":
			layout = _room(id, Vector2(24.0, 14.0), [
				Rect2(-7.0, -2.5, 2.0, 2.0), Rect2(5.0, -2.5, 2.0, 2.0),
			], Vector2(0.0, 4.5), [
				Vector2(-4.0, -4.5), Vector2(0.0, -5.0), Vector2(4.0, -4.5),
				Vector2(-10.0, 0.0), Vector2(10.0, 0.0),
			], [Vector2(-12.0, 3.0), Vector2(7.0, -7.0)])
		&"pillars":
			layout = _room(id, Vector2(24.0, 16.0), [
				Rect2(-7.0, -4.5, 2.0, 2.0), Rect2(5.0, -4.5, 2.0, 2.0),
				Rect2(-7.0, 2.0, 2.0, 2.0), Rect2(5.0, 2.0, 2.0, 2.0),
			], Vector2(0.0, 6.0), [
				Vector2(0.0, -6.0), Vector2(-10.0, -6.0), Vector2(10.0, -6.0),
				Vector2(-10.0, 0.0), Vector2(10.0, 0.0), Vector2(0.0, -1.0),
			], [Vector2(-3.0, -8.0), Vector2(12.0, 0.0)])
		&"hall":
			layout = _room(id, Vector2(30.0, 10.0), [
				Rect2(-8.0, -3.5, 1.5, 3.0), Rect2(-0.75, 0.5, 1.5, 3.0), Rect2(6.5, -3.5, 1.5, 3.0),
			], Vector2(-12.5, 0.0), [
				Vector2(12.5, -2.5), Vector2(12.5, 2.5), Vector2(4.0, -3.0),
				Vector2(4.0, 3.0), Vector2(-3.5, -3.0),
			], [Vector2(-3.0, -5.0), Vector2(15.0, 1.5)])
		&"block":
			layout = _room(id, Vector2(22.0, 16.0), [
				Rect2(-2.0, -3.0, 4.0, 4.0),
			], Vector2(0.0, 6.0), [
				Vector2(0.0, -6.0), Vector2(-8.5, -5.5), Vector2(8.5, -5.5),
				Vector2(-8.5, 1.0), Vector2(8.5, 1.0),
			], [Vector2(0.0, -8.0), Vector2(-11.0, -2.0)])
		&"lanes":
			layout = _room(id, Vector2(26.0, 14.0), [
				Rect2(-9.0, -3.0, 8.0, 1.0), Rect2(1.0, -3.0, 8.0, 1.0),
				Rect2(-5.0, 1.5, 10.0, 1.0),
			], Vector2(0.0, 5.0), [
				Vector2(-10.0, -5.5), Vector2(0.0, -5.5), Vector2(10.0, -5.5),
				Vector2(-11.0, 0.0), Vector2(11.0, 0.0),
			], [Vector2(-5.0, -7.0), Vector2(13.0, 0.0)])
		&"courtyard":
			layout = _room(id, Vector2(20.0, 20.0), [
				Rect2(-7.0, -7.0, 3.0, 3.0), Rect2(4.0, -7.0, 3.0, 3.0),
				Rect2(-7.0, 4.0, 3.0, 3.0), Rect2(4.0, 4.0, 3.0, 3.0),
			], Vector2(0.0, 8.0), [
				Vector2(0.0, -8.5), Vector2(-8.5, 0.0), Vector2(8.5, 0.0),
				Vector2(-2.5, -3.0), Vector2(2.5, -3.0),
			], [Vector2(0.0, -10.0), Vector2(-10.0, 0.0)])
		&"split":
			layout = _room(id, Vector2(26.0, 14.0), [
				# Two 2.5 m doorways: wide enough for the heavy.
				Rect2(-0.5, -7.0, 1.0, 3.5), Rect2(-0.5, -1.0, 1.0, 2.0), Rect2(-0.5, 3.5, 1.0, 3.5),
			], Vector2(-9.0, 4.0), [
				Vector2(9.0, -4.5), Vector2(9.0, 4.5), Vector2(5.0, 0.0),
				Vector2(-9.0, -4.5), Vector2(-4.0, -5.0),
			], [Vector2(-7.0, -7.0), Vector2(13.0, 0.0)])
		&"bunkers":
			layout = _room(id, Vector2(28.0, 16.0), [
				Rect2(-9.0, -4.0, 1.5, 1.5), Rect2(-3.0, -1.0, 1.5, 1.5), Rect2(3.5, -5.0, 1.5, 1.5),
				Rect2(8.0, 0.0, 1.5, 1.5), Rect2(-6.5, 3.0, 1.5, 1.5), Rect2(2.0, 3.5, 1.5, 1.5),
			], Vector2(0.0, 6.5), [
				Vector2(-11.5, -6.0), Vector2(0.0, -6.5), Vector2(11.5, -6.0),
				Vector2(-12.0, 1.0), Vector2(12.0, -3.0), Vector2(6.0, -1.5),
			], [Vector2(-4.0, -8.0), Vector2(14.0, 2.0)])
		BOSS_ID:
			layout = _room(id, Vector2(26.0, 18.0), [
				Rect2(-8.0, -5.0, 2.0, 2.0), Rect2(6.0, -5.0, 2.0, 2.0),
				Rect2(-8.0, 3.0, 2.0, 2.0), Rect2(6.0, 3.0, 2.0, 2.0),
			], Vector2(0.0, 7.0), [
				Vector2(0.0, -5.0), Vector2(-11.0, -7.0), Vector2(11.0, -7.0),
				Vector2(-11.0, 0.0), Vector2(11.0, 0.0),
			])
		_:
			push_error("unknown room template `%s`" % id)
			return make(&"open", mirrored)
	if mirrored:
		_mirror(layout)
	return layout


static func _room(
	id: StringName, size: Vector2, obstacles: Array[Rect2], player_spawn: Vector2,
	enemy_spawns: Array[Vector2], speakers: Array[Vector2] = []
) -> RoomLayout:
	var layout := RoomLayout.new()
	layout.id = id
	layout.size = size
	layout.obstacles = obstacles
	layout.player_spawn = player_spawn
	layout.enemy_spawns = PackedVector2Array(enemy_spawns)
	layout.speakers = PackedVector2Array(speakers)
	return layout


static func _mirror(layout: RoomLayout) -> void:
	layout.id = StringName(String(layout.id) + "_mirrored")
	var flipped: Array[Rect2] = []
	for rect in layout.obstacles:
		flipped.append(Rect2(-rect.end.x, rect.position.y, rect.size.x, rect.size.y))
	layout.obstacles = flipped
	layout.player_spawn.x = -layout.player_spawn.x
	var spawns := PackedVector2Array()
	for point in layout.enemy_spawns:
		spawns.append(Vector2(-point.x, point.y))
	layout.enemy_spawns = spawns
	var speakers := PackedVector2Array()
	for point in layout.speakers:
		speakers.append(Vector2(-point.x, point.y))
	layout.speakers = speakers
