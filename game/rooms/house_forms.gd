## Tier 1's own forms (§8а, §8 «Комнаты»): their obstacles, spawns, shaft, doors, surroundings and ways in, plain
## or mirrored, before their passport and dress. No class_name: RoomForms' HOUSE, one family of its registry.
extends RefCounted

const IDS: Array[StringName] = [
	&"open", &"pillars", &"block", &"lanes", &"courtyard", &"split", &"bunkers", &"hall", &"pillar_hall", &"kitchen",
	&"gallery",
]
## The ones fights are held in: those with a lift shaft (SHAFT_X).
const FIGHT_IDS: Array[StringName] = [
	&"open", &"pillars", &"block", &"lanes", &"courtyard", &"bunkers", &"pillar_hall", &"kitchen", &"gallery",
]
## Where the west edge of the shaft is in each fight room (world X); it always touches the far wall.
const SHAFT_X: Dictionary[StringName, float] = {
	# The shafts a way off the side wall, toward the middle - thrown into from every side.
	&"open": 7.35,
	&"pillars": 2.0,
	&"block": 3.5,
	# Past the end of the lane wall: between that wall and the shaft there would be a slot a metre wide.
	# Against the east wall: 0.5 m off it would leave a pocket a body is pressed into.
	&"lanes": 10.0,
	&"courtyard": 2.0,
	&"bunkers": -7.0,
	&"pillar_hall": 10.35,
	&"kitchen": 9.35,
	&"gallery": 12.0,
}
const REST_EYE := Vector2(3.0, -4.98)
const REST_PLACES: Array = [
	[Rect2(-9.5, -5.0, 4.5, 2.6), Kit.SIZE_MEDIUM, Vector2(0.0, 1.0)],
	[Rect2(1.5, 2.1, 4.5, 2.9), Kit.SIZE_MEDIUM, Vector2(0.0, -1.0)],
	[Rect2(10.5, -5.0, 2.0, 1.9), Kit.SIZE_SMALL, Vector2(0.0, 1.0)],
	[Rect2(-8.0, 3.1, 2.0, 1.9), Kit.SIZE_SMALL, Vector2(0.0, -1.0)],
]


## The layout of form `id` (one of IDS): its shaft, doors, surroundings and ways in; `mirrored` flips it.
static func make(id: StringName, mirrored: bool) -> RoomLayout:
	var layout := _bare_form(id)
	if layout == null:
		layout = _furnished_form(id)
	if SHAFT_X.has(id):
		layout.shaft = Rect2(Vector2(SHAFT_X[id], -layout.size.y * 0.5), PlaceKit.SHAFT_SIZE)
	layout.doors = PlaceKit.door_places(layout)
	if mirrored:
		PlaceKit.mirror_form(layout)
	# The surroundings to throw into, by the room's own seed (rules §2.16).
	EnvSpots.place(layout)
	# The ways in from the world (rules §8), clear of the surroundings.
	EntryPoints.place(layout)
	if id == PlaceKit.TIER_REST:
		# Its places are no obstacles: the assemblies set into them are.
		layout.obstacles = [] as Array[Rect2]
	return layout


## Tier 1's forms of bare obstacles and ways in; null for another id.
static func _bare_form(id: StringName) -> RoomLayout:
	var layout: RoomLayout = null
	match id:
		&"open":
			layout = _room(id, Vector2(24.0, 14.0), [
				Rect2(-7.0, -2.5, 2.0, 2.0), Rect2(5.0, -2.5, 2.0, 2.0),
			], Vector2(0.0, 4.5), [
				Vector2(-4.0, -4.5), Vector2(0.0, -5.0), Vector2(4.0, -4.5),
				Vector2(-10.0, 0.0), Vector2(10.0, 0.0),
			])
		&"pillars":
			layout = _room(id, Vector2(24.0, 16.0), [
				Rect2(-7.0, -4.5, 2.0, 2.0), Rect2(5.0, -4.5, 2.0, 2.0),
				Rect2(-7.0, 2.0, 2.0, 2.0), Rect2(5.0, 2.0, 2.0, 2.0),
			], Vector2(0.0, 6.0), [
				Vector2(0.0, -6.0), Vector2(-10.0, -6.0), Vector2(10.0, -6.0),
				Vector2(-10.0, 0.0), Vector2(10.0, 0.0), Vector2(0.0, -1.0),
			])
		&"block":
			layout = _room(id, Vector2(22.0, 16.0), [
				Rect2(-2.0, -3.0, 4.0, 4.0),
			], Vector2(0.0, 6.0), [
				Vector2(0.0, -6.0), Vector2(-8.5, -5.5), Vector2(8.5, -5.5),
				Vector2(-8.5, 1.0), Vector2(8.5, 1.0),
			])
		&"lanes":
			layout = _room(id, Vector2(26.0, 14.0), [
				Rect2(-9.0, -3.0, 8.0, 1.0), Rect2(1.0, -3.0, 8.0, 1.0),
				Rect2(-5.0, 1.5, 10.0, 1.0),
			], Vector2(0.0, 5.0), [
				Vector2(-10.0, -5.5), Vector2(0.0, -5.5), Vector2(7.0, -5.5),
				Vector2(-11.0, 0.0), Vector2(11.0, 0.0),
			])
		&"courtyard":
			layout = _room(id, Vector2(20.0, 20.0), [
				Rect2(-7.0, -7.0, 3.0, 3.0), Rect2(4.0, -7.0, 3.0, 3.0),
				Rect2(-7.0, 4.0, 3.0, 3.0), Rect2(4.0, 4.0, 3.0, 3.0),
			], Vector2(0.0, 8.0), [
				Vector2(0.0, -8.5), Vector2(-8.5, 0.0), Vector2(8.5, 0.0),
				Vector2(-2.5, -3.0), Vector2(2.5, -3.0),
			])
		&"split":
			layout = _room(id, Vector2(26.0, 14.0), [
				# Two 2.5 m doorways: wide enough for the brute.
				Rect2(-0.5, -7.0, 1.0, 3.5), Rect2(-0.5, -1.0, 1.0, 2.0), Rect2(-0.5, 3.5, 1.0, 3.5),
			], Vector2(-9.0, 4.0), [
				Vector2(9.0, -4.5), Vector2(9.0, 4.5), Vector2(5.0, 0.0),
				Vector2(-9.0, -4.5), Vector2(-4.0, -5.0),
			])
		&"bunkers":
			layout = _room(id, Vector2(28.0, 16.0), [
				Rect2(-9.0, -4.0, 1.5, 1.5), Rect2(-3.0, -1.0, 1.5, 1.5), Rect2(3.5, -5.0, 1.5, 1.5),
				Rect2(8.0, 0.0, 1.5, 1.5), Rect2(-6.5, 3.0, 1.5, 1.5), Rect2(2.0, 3.5, 1.5, 1.5),
			], Vector2(0.0, 6.5), [
				Vector2(-11.5, -6.0), Vector2(0.0, -6.5), Vector2(11.5, -6.0),
				Vector2(-12.0, 1.0), Vector2(12.0, -3.0), Vector2(6.0, -1.5),
			])
	return layout


## Tier 1's forms with things of their own (the rest's places, pillars, tables and gas, the gallery's drop); null for another id.
static func _furnished_form(id: StringName) -> RoomLayout:
	var layout: RoomLayout = null
	match id:
		&"hall":
			# The rest room's piles are assemblies (the flats', the common ones): its places stand in
			# for obstacles while the surroundings and the ways in are laid round them.
			var rest: Array[Rect2] = []
			for place: Array in REST_PLACES:
				rest.append(place[0])
			layout = _room(id, Vector2(30.0, 10.0), rest, Vector2(-12.5, 0.0), [
				Vector2(12.5, -2.5), Vector2(12.5, 2.5), Vector2(4.0, -3.0),
				Vector2(9.5, 2.5), Vector2(-3.5, -3.0),
			])
			for place: Array in REST_PLACES:
				layout.places.append({"rect": place[0], "size": place[1], "wall": place[2]})
			# §8е.6: the Housekeeper's eye, his sign in every room - on the far wall clear of its hatch,
			# its hazards and its ways in, plain or mirrored.
			layout.decor.append({"kind": "kit", "kit": "upravdom_eye", "at": REST_EYE, "yaw": 0.0})
		&"pillar_hall":
			# The hall of pillars (§8 «Комнаты»): six thick columns round a large open middle - cover
			# from the shooters, a brute led round one; the outer four 2 m off the side walls make the
			# narrow ways. No deeper than 20 m: at the far wall the camera would put the doors' signs
			# under the room line.
			layout = _room(id, Vector2(30.0, 20.0), [
				Rect2(-13.0, -5.0, 2.5, 2.5), Rect2(10.5, -5.0, 2.5, 2.5),
				Rect2(-13.0, 2.5, 2.5, 2.5), Rect2(10.5, 2.5, 2.5, 2.5),
				# One size a room, the inner pair about the axis too.
				Rect2(-7.5, -7.5, 2.5, 2.5), Rect2(5.0, -7.5, 2.5, 2.5),
			], Vector2(0.0, 8.0), [
				Vector2(0.0, -6.5), Vector2(-9.0, -1.0), Vector2(9.0, -1.0),
				Vector2(-4.0, 2.0), Vector2(4.0, 2.0), Vector2(-11.0, -8.5), Vector2(12.0, 8.0),
			])
			layout.obstacle_kinds = [PlaceKit.PILLAR, PlaceKit.PILLAR, PlaceKit.PILLAR, PlaceKit.PILLAR, PlaceKit.PILLAR, PlaceKit.PILLAR]
		&"kitchen":
			# The communal kitchen: two long rows of tables and stoves split it into three lanes, each
			# row broken by one 3 m gap (the narrow way), the gaps apart; the rows are cover the
			# shooters have to be dug out from behind.
			layout = _room(id, Vector2(28.0, 20.0), [
				Rect2(-9.0, -4.6, 9.5, 1.2), Rect2(3.5, -4.6, 5.5, 1.2),
				Rect2(-9.0, 3.4, 5.5, 1.2), Rect2(-0.5, 3.4, 9.5, 1.2),
			], Vector2(0.0, 8.0), [
				Vector2(-11.0, -7.0), Vector2(0.0, -7.5), Vector2(6.0, -7.5),
				Vector2(-12.0, 0.0), Vector2(12.0, 0.0), Vector2(0.0, 0.0), Vector2(-11.0, 7.0),
			])
			layout.obstacle_kinds = [PlaceKit.TABLE, PlaceKit.TABLE, PlaceKit.TABLE, PlaceKit.TABLE]
			# A gas cylinder by the stove of each long piece of row, in the middle
			# lane: the stoves and the cylinders are the kitchen's hazards.
			layout.gas = PackedVector2Array([Vector2(-5.0, -3.0), Vector2(5.0, 3.0)])
		&"gallery":
			# The gallery along the façade (§8 «Комнаты»): its near side an edge with no railing over the
			# drop and two pits bitten out of it; two niches for the shooters on the far side, the doors
			# between them; two crates by the pits leave narrow ways along the drop. Throw them down,
			# do not fall.
			layout = _room(id, Vector2(38.0, 16.0), [
				Rect2(-14.0, -8.0, 1.2, 1.6), Rect2(-9.8, -8.0, 1.2, 1.6),
				Rect2(5.0, -8.0, 1.2, 1.6), Rect2(9.2, -8.0, 1.2, 1.6),
				# (The west crate 2 m off its pit, as the east one: 1.5 m would be a pocket.)
				Rect2(-8.5, 0.0, 2.0, 1.5), Rect2(8.0, 0.5, 2.0, 1.5),
			], Vector2(0.0, 4.5), [
				Vector2(-11.0, -4.5), Vector2(-4.0, -3.5), Vector2(3.5, -3.5),
				Vector2(16.5, -3.0), Vector2(14.0, 2.5), Vector2(-15.0, 2.0),
			])
			# The niches' blocks are of the wall (the corridor's kind), not columns.
			layout.obstacle_kinds = [PlaceKit.WALL, PlaceKit.WALL, PlaceKit.WALL, PlaceKit.WALL]
			layout.drops = [
				Rect2(-19.0, 6.0, 38.0, 2.0), Rect2(-7.5, 3.5, 3.0, 2.5), Rect2(8.25, 4.0, 2.5, 2.0),
			] as Array[Rect2]
	return layout


static func _room(
	id: StringName, size: Vector2, obstacles: Array[Rect2], player_spawn: Vector2,
	enemy_spawns: Array[Vector2]
) -> RoomLayout:
	var layout := RoomLayout.new()
	layout.id = id
	layout.size = size
	layout.obstacles = obstacles
	layout.player_spawn = player_spawn
	layout.enemy_spawns = PackedVector2Array(enemy_spawns)
	return layout
