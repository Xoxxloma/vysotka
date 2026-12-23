## The flats' places of tier 1 (the communal kitchen, the red corner, the gallery) and the boss's arena (§7а.2).
extends PlaceKit


## The communal kitchen of six families. At night the madmen from the floors
## below broke in; the tenants barricaded the door to the corridor with a table
## and the fridge, but the far east wall gave way: it was broken through from
## the room next door. The stoves stand along the walls with gaps between them,
## the sinks at the far wall, the tables pushed askew; two gas cylinders by
## the walls.
static func kitchen() -> RoomLayout:
	var layout := blank(Vector2(26.0, 18.0), Vector2(2.0, 7.5), [
		Vector2(-6.0, -6.5), Vector2(4.0, -7.0), Vector2(9.0, -2.0),
		Vector2(-8.0, 2.0), Vector2(8.0, 4.5), Vector2(-1.0, 4.0),
	] as Array[Vector2])
	add_things(layout, [
		# Columns of the house's frame in the open part: two bearing covers (§2a.7), a pair about the axis.
		[Rect2(5.4, -1.1, 1.2, 1.2), RoomTemplates.PILLAR, 0.0],
		[Rect2(-6.6, -1.1, 1.2, 1.2), RoomTemplates.PILLAR, 0.0],
	])
	# §8д.3-4: the islands are assemblies. One large place north of the middle (the 3 m way to the doors out
	# before it, the open middle beside it), a medium one by the east wall, one in the south-west corner where
	# the barricade was; two small ones by the near wall.
	add_places(layout, [
		[Rect2(-2.8, -6.0, 5.6, 4.0), LARGE],
		[Rect2(10.1, -5.2, 2.9, 4.0), MEDIUM, AT_EAST],
		[Rect2(-13.0, 4.9, 2.9, 4.1), MEDIUM, AT_WEST],
		[Rect2(-6.0, 7.1, 2.0, 1.9), SMALL, AT_SOUTH],
		[Rect2(7.8, 7.1, 2.0, 1.9), SMALL, AT_SOUTH],
	])
	add_decor(layout, [
		# Its walls: shelves and a clock; pipes along the east wall by the pipe.
		[&"wall_kitchen", Vector2(-3.9, -8.98), 0.0],
		[&"wall_kitchen", Vector2(-12.98, -1.7), -90.0],
		[&"wall_kitchen", Vector2(12.98, -3.6), 90.0],
		[&"wall_pipes", Vector2(12.95, 1.0), 90.0],
		# The breach: what came down from it lies inside.
		[&"edge_debris", Vector2(11.6, 6.6), 90.0],
		# The Housekeeper's eye over the doors out (the three layers of time).
		[&"upravdom_eye", Vector2(1.75, -8.98), 0.0],
	])
	layout.gas = PackedVector2Array([Vector2(-12.5, -1.8), Vector2(3.9, -4.3)])
	set_hazards(layout, [
		[EnvTarget.KIND_BARREL, Vector2(-12.5, -1.8)],
		[EnvTarget.KIND_BARREL, Vector2(3.9, -4.3)],
		[EnvTarget.KIND_PANEL, Vector2(9.5, -9.0)],
		[EnvTarget.KIND_PIPE, Vector2(13.0, 1.5)],
	])
	set_ways(layout, [
		[Vector2(-13.0, -5.2), EntryPoint.KIND_DOOR],
		[Vector2(13.0, -7.5), EntryPoint.KIND_DOOR],
		[Vector2(-5.0, -9.0), EntryPoint.KIND_VENT],
		# The breach into the room next door: a narrow way in.
		[Vector2(13.0, 5.5), EntryPoint.KIND_BREACH],
	])
	_kitchen_look(layout)
	return layout


## The kitchen's look, no bodies in it: the floor's patches and litter, the rubble of the breach and the lamps over its places.
static func _kitchen_look(layout: RoomLayout) -> void:
	# §8г.3: no dark patches under the islands; the litter and the stains at
	# their edges grow them into the floor (§8г.4).
	layout.floor_patches = [] as Array[Dictionary]
	layout.decals = [
		# The stoves: water under the sink, papers and dirt along their front.
		{"at": Vector2(10.3, -0.6), "size": 1.5, "kind": "puddle", "yaw": 60.0},
		{"at": Vector2(10.4, -4.4), "size": 1.3, "kind": "newspapers", "yaw": 15.0},
		{"at": Vector2(10.2, -2.4), "size": 1.4, "kind": "debris", "yaw": 110.0},
		# The large island's edges: the papers of the night, a spill by it.
		{"at": Vector2(0.9, -1.9), "size": 1.4, "kind": "newspapers", "yaw": 25.0},
		{"at": Vector2(-3.4, -4.2), "size": 1.3, "kind": "puddle", "yaw": 140.0},
		{"at": Vector2(3.3, -6.2), "size": 1.1, "kind": "debris", "yaw": 40.0},
		# The trail of bits from the barricade into the kitchen.
		{"at": Vector2(-10.6, 4.6), "size": 2.0, "kind": "debris", "yaw": 30.0},
		{"at": Vector2(-8.8, 4.0), "size": 1.8, "kind": "debris", "yaw": 100.0},
		{"at": Vector2(-7.2, 3.3), "size": 1.4, "kind": "debris", "yaw": 200.0},
		{"at": Vector2(-8.6, 7.4), "size": 1.2, "kind": "newspapers", "yaw": 140.0},
		# The breach's dust; a puddle by the far wall.
		{"at": Vector2(11.0, 5.5), "size": 2.6, "kind": "debris", "yaw": 0.0},
		{"at": Vector2(6.3, -7.3), "size": 2.2, "kind": "puddle", "yaw": 20.0},
	] as Array[Dictionary]
	layout.decor.append_array([
		{"kind": "model", "model": "rubble_pile", "at": Vector2(12.2, 6.8), "yaw": 30.0, "height": 0.6},
		# A lamp over each place of an island: by the east wall, the middle (its large assembly brings a lamp
		# of its own), the corner.
		{"kind": "lamp", "at": Vector2(11.2, -3.0), "height": 2.7, "energy": 7.0, "angle": 50.0},
		{"kind": "lamp", "at": Vector2(0.0, -4.5), "height": 2.7, "energy": 7.0, "angle": 55.0},
		{"kind": "lamp", "at": Vector2(-11.2, 7.0), "height": 2.7, "energy": 7.0, "angle": 50.0},
		# The light by the gas on the west wall.
		{"kind": "lamp", "at": Vector2(-11.8, -1.6), "height": 2.7, "energy": 5.0, "angle": 50.0},
	] as Array[Dictionary])
	layout.neon = false


## The red corner of the floor: its meetings and its films. When it began, the
## tenants dragged the chairs to the stage and held out; the rows are thrown
## over, and the chandelier came down near the middle of the hall. Columns of
## the old building, thick and thin, stand where its frame needs them; the east
## wall has its windows.
static func hall() -> RoomLayout:
	var layout := blank(Vector2(28.0, 20.0), Vector2(-6.0, 8.0), [
		Vector2(-6.0, -7.5), Vector2(2.5, -7.0), Vector2(11.5, -1.5),
		Vector2(-2.0, 4.5), Vector2(10.0, 7.0), Vector2(-9.5, 1.5),
	] as Array[Vector2])
	# The columns of the hall (bearing): each a full way of 2.5 m off the next thing (§8г.2).
	add_things(layout, [
		# Two pairs about the hall's axis: the north one against the rows of chairs (§8г.2: a touch), both a full
		# way and more off the large place.
		[Rect2(-5.0, -6.3, 1.4, 1.4), RoomTemplates.PILLAR, 0.0],
		[Rect2(3.6, -6.3, 1.4, 1.4), RoomTemplates.PILLAR, 0.0],
		[Rect2(-6.2, 4.3, 1.4, 1.4), RoomTemplates.PILLAR, 0.0],
		[Rect2(4.8, 4.3, 1.4, 1.4), RoomTemplates.PILLAR, 0.0],
	])
	add_kits(layout, [
		# The stage of the assembly hall against the west wall.
		[&"stage", Vector2(-12.7, -3.5), -90.0],
	])
	# The rows of seats before the stage, facing it (three rows, the short side over 2.5 m). The stage and
	# the rows are the template's, no island of the generator's (§8д.5).
	add_island(layout, ISLAND_SEATS, [
		{"from": Vector2(-8.8, -6.0), "along": Vector2(1.0, 0.0), "out": Vector2(0.0, 1.0), "kits": [
			[&"chair_row", 90.0], [&"chair_row", 90.0], [&"chair_row", 90.0],
		]},
	])
	layout.islands.clear()
	# §8д.3-4: the islands are assemblies. A large place east of the open middle where the chandelier came
	# down, a medium one in the south-west corner; small ones by the near wall and by the stage.
	add_places(layout, [
		[Rect2(4.3, -2.3, 5.6, 4.0), LARGE],
		[Rect2(-14.0, 5.9, 2.9, 4.1), MEDIUM, AT_WEST],
		[Rect2(1.0, 8.1, 2.0, 1.9), SMALL, AT_SOUTH],
		[Rect2(-14.0, -0.5, 1.9, 2.0), SMALL, AT_WEST],
	])
	add_decor(layout, [
		[&"wall_portraits", Vector2(6.6, -9.98), 0.0],
		[&"wall_stand", Vector2(-6.0, -9.98), 0.0],
		[&"electrical", Vector2(-8.0, -9.98), 0.0],
		# (On the columns' south faces.)
		[&"upravdom_eye", Vector2(5.5, 5.72), 0.0],
		[&"wall_stand", Vector2(4.3, -4.88), 0.0],
	])
	layout.decor.append_array([
		{"kind": "lamp", "at": Vector2(-12.2, 8.6), "height": 2.7, "energy": 6.0, "angle": 50.0},
		{"kind": "lamp", "at": Vector2(6.0, -8.6), "height": 2.7, "energy": 5.0, "angle": 50.0},
		{"kind": "lamp", "at": Vector2(-7.6, -3.5), "height": 2.7, "energy": 5.0, "angle": 50.0},
	] as Array[Dictionary])
	set_hazards(layout, [
		[EnvTarget.KIND_PANEL, Vector2(-8.0, -10.0)],
		[EnvTarget.KIND_PIPE, Vector2(14.0, 3.0)],
		[EnvTarget.KIND_BARREL, Vector2(-4.0, -7.0)],
	])
	set_ways(layout, [
		[Vector2(-14.0, 4.0), EntryPoint.KIND_DOOR],
		[Vector2(-11.0, -10.0), EntryPoint.KIND_VENT],
		[Vector2(14.0, 6.0), EntryPoint.KIND_DOOR],
		[Vector2(8.0, 10.0), EntryPoint.KIND_FRONT],
	])
	_hall_look(layout)
	return layout


## The red corner's look, no bodies in it: the floor's patches and litter, its windows and the stage's lamp.
static func _hall_look(layout: RoomLayout) -> void:
	# §8г.3: no patches under the islands; litter at their edges (§8г.4).
	layout.floor_patches = [] as Array[Dictionary]
	layout.decals = [
		{"at": Vector2(6.5, -0.3), "size": 3.6, "kind": "debris", "yaw": 0.0},
		{"at": Vector2(-4.5, 6.0), "size": 1.6, "kind": "puddle", "yaw": 60.0},
		{"at": Vector2(9.0, 6.5), "size": 2.0, "kind": "debris", "yaw": 110.0},
		{"at": Vector2(-9.6, -2.5), "size": 1.6, "kind": "folders", "yaw": 30.0},
		{"at": Vector2(-9.4, -5.4), "size": 1.2, "kind": "newspapers", "yaw": 80.0},
		{"at": Vector2(-9.9, 9.0), "size": 1.2, "kind": "newspapers", "yaw": 140.0},
	] as Array[Dictionary]
	layout.decor.append_array([
		{"kind": "windows", "wall": "east", "from": -9.0, "to": 0.5, "count": 4},
		{"kind": "windows", "wall": "west", "from": 6.5, "to": 8.5, "count": 1},
		{"kind": "lamp", "at": Vector2(-12.0, -3.5), "height": 2.8, "energy": 8.0, "angle": 60.0},
	] as Array[Dictionary])
	layout.neon = false


## The gallery: a piece of its floor went down with the brigade's scaffolding, what is left stands at the
## wall; its near side a strip fallen through to the floor below (§8ял.9: no sky, no city - tier 1 a broken
## edge fenced off with boards and a tape, tier 2 a clean service trench).
static func gallery() -> RoomLayout:
	var layout := blank(Vector2(36.0, 16.0), Vector2(0.0, 4.5), [
		Vector2(-10.5, -3.5), Vector2(-4.0, -4.5), Vector2(4.0, -3.5),
		Vector2(16.0, -2.5), Vector2(14.0, 2.5), Vector2(-15.0, 2.0),
	] as Array[Vector2])
	add_things(layout, [
		# The scaffolding's two posts out in the open part: bearing covers; Soviet tubular ones (ScaffoldLook.span:
		# 2.5 x 1.2 at least), the ladder's room and their repair's corner beside, one rect each round the same middles.
		[Rect2(-6.95, -2.65, 3.9, 1.5), SCAFFOLD, 0.0],
		[Rect2(4.65, -1.35, 3.9, 1.5), SCAFFOLD, 0.0],
	])
	# §8д.3-4: the islands of the works are assemblies. A large place in the west corner where the long
	# scaffolding stood, a medium one by the far wall east of the doors (clear of the vent, a full way off the
	# shaft); small ones by the side walls between their ways in.
	add_places(layout, [
		[Rect2(-18.0, -8.0, 5.6, 4.0), LARGE],
		[Rect2(5.0, -8.0, 4.5, 2.9), MEDIUM, AT_NORTH],
		[Rect2(-18.0, 0.0, 1.9, 2.0), SMALL, AT_WEST],
		[Rect2(16.1, -1.5, 1.9, 2.0), SMALL, AT_EAST],
	])
	add_decor(layout, [
		[&"edge_debris", Vector2(-12.0, 5.2), 180.0],
		[&"edge_debris", Vector2(3.0, 5.3), 180.0],
		[&"edge_debris", Vector2(14.0, 5.2), 180.0],
		[&"pit_rebar", Vector2(-5.0, 2.85), 180.0],
		[&"pit_rebar", Vector2(9.5, 3.35), 180.0],
		[&"wall_pipes", Vector2(-11.0, -7.98), 0.0],
		[&"upravdom_eye", Vector2(-1.75, -7.98), 0.0],
	])
	layout.decor.append_array([
		{"kind": "lamp", "at": Vector2(6.0, -6.8), "height": 2.7, "energy": 6.0, "angle": 50.0},
		{"kind": "lamp", "at": Vector2(9.0, 1.6), "height": 2.7, "energy": 5.0, "angle": 50.0},
		{"kind": "lamp", "at": Vector2(-4.0, 1.0), "height": 2.7, "energy": 4.0, "angle": 50.0},
	] as Array[Dictionary])
	layout.drops = [
		Rect2(-18.0, 6.0, 36.0, 2.0), Rect2(-6.5, 3.0, 3.0, 3.0), Rect2(8.5, 3.5, 2.0, 2.5),
	] as Array[Rect2]
	set_hazards(layout, [
		[EnvTarget.KIND_PANEL, Vector2(-7.0, -8.0)],
	])
	set_ways(layout, [
		[Vector2(-18.0, -3.0), EntryPoint.KIND_DOOR],
		[Vector2(18.0, -3.5), EntryPoint.KIND_DOOR],
		[Vector2(10.2, -8.0), EntryPoint.KIND_VENT],
		[Vector2(18.0, 3.0), EntryPoint.KIND_CHUTE],
	])
	# §8г.3: no patches under the islands; litter at their edges (§8г.4).
	layout.floor_patches = [] as Array[Dictionary]
	layout.decals = [
		{"at": Vector2(-3.0, 5.0), "size": 2.2, "kind": "debris", "yaw": 0.0},
		{"at": Vector2(12.0, 5.2), "size": 2.0, "kind": "debris", "yaw": 45.0},
		{"at": Vector2(-12.0, 4.0), "size": 1.8, "kind": "puddle", "yaw": 0.0},
		# The works' litter at the islands' edges.
		{"at": Vector2(-13.6, -4.4), "size": 1.3, "kind": "newspapers", "yaw": 30.0},
		{"at": Vector2(-16.6, -3.3), "size": 1.6, "kind": "debris", "yaw": 80.0},
		{"at": Vector2(8.4, -4.8), "size": 1.6, "kind": "debris", "yaw": 20.0},
	] as Array[Dictionary]
	layout.decor.append_array([
		{"kind": "fallen_edge", "y": 6.0, "from": -18.0, "to": 18.0, "edge": Rect2(-18.0, 6.0, 36.0, 2.0)},
		# A work lamp of the brigade over its corner.
		{"kind": "lamp", "at": Vector2(-16.0, -6.5), "height": 2.7, "energy": 7.0, "angle": 55.0},
	] as Array[Dictionary])
	# Rules §8г.18: the cables' amber on its far wall.
	layout.decor.append_array([
		{"kind": "kit", "kit": "wall_cables", "at": Vector2(13.5, -7.98), "yaw": 0.0},
	] as Array[Dictionary])
	layout.neon = false
	return layout

## The arena of the boss, the Triple-Faced (rules §7а.2, «place first»): the landing's common kitchen at the top of
## the tier. The flats' doors on both sides (the tenants come in when the concierge calls), the families' stoves
## along the walls, the concierge's desk by the chute she goes down at the end. The middle is free: the fight is
## round her. The floor gave way by the west wall (a drop, as the shaft of §2); the frame's columns round the
## middle take her charge; the switchboard is only the landing's (she touches nothing of the arena).
static func boss_lobby() -> RoomLayout:
	var layout := blank(Vector2(26.0, 20.0), Vector2(0.0, 8.5), [
		Vector2(0.0, -3.5), Vector2(-6.0, -5.5), Vector2(6.0, -5.5),
	] as Array[Vector2])
	add_things(layout, [
		# The columns of the frame round the middle: bearing (her charge crashes into them).
		[Rect2(-6.6, -3.6, 1.2, 1.2), RoomTemplates.PILLAR, 0.0],
		[Rect2(5.4, -3.6, 1.2, 1.2), RoomTemplates.PILLAR, 0.0],
		[Rect2(5.4, 4.0, 1.2, 1.2), RoomTemplates.PILLAR, 0.0],
		# The fourth of the frame - a grid of two pairs (corner to corner with the floor that gave way).
		[Rect2(-6.6, 4.0, 1.2, 1.2), RoomTemplates.PILLAR, 0.0],
	])
	add_kits(layout, [
		# The families' stoves along the walls; one with the holo TV: the future.
		[&"family_corner", Vector2(-10.2, -9.65), 0.0],
		[&"family_corner", Vector2(-6.4, -9.65), 0.0],
		[&"family_corner_tv", Vector2(10.4, -9.65), 0.0],
		[&"family_corner", Vector2(-12.65, 0.0), -90.0],
		[&"family_corner", Vector2(12.65, 2.0), 90.0],
		[&"sink", Vector2(-12.65, 7.8), -90.0],
		[&"sink", Vector2(12.65, 7.8), 90.0],
		# The concierge's desk by the chute, flush with the far wall (a gap to the wall trapped bodies on the way to
		# the door out, §8с.1); 1.65 m off the chute so no pocket is left, the chute open to a throw from the west.
		[&"dining_table", Vector2(2.5, -9.4), 0.0, &"bearing"],
		# Junk by the near curb.
		[&"junk", Vector2(-9.0, 9.6), 180.0],
		[&"junk", Vector2(9.0, 9.6), 180.0],
	])
	# The rubbish chute at the far wall: the finale; not one of the hazards
	# env/count_max counts, it is always there.
	layout.hatches = [Rect2(5.0, -10.0, 2.4, 1.4)] as Array[Rect2]
	layout.gas = PackedVector2Array([Vector2(-12.4, -7.6), Vector2(12.4, -7.6)])
	# Where the floor gave way by the west wall - a hazard of the hero's.
	layout.drops = [Rect2(-10.0, 0.6, 3.2, 2.8)] as Array[Rect2]
	set_hazards(layout, [
		[EnvTarget.KIND_BARREL, Vector2(-12.4, -7.6)],
		[EnvTarget.KIND_BARREL, Vector2(12.4, -7.6)],
	])
	layout.hatches = [Rect2(5.0, -10.0, 2.4, 1.4)] as Array[Rect2]
	set_ways(layout, [
		# The doors of the flats on both sides: the tenants.
		[Vector2(-13.0, -4.0), EntryPoint.KIND_DOOR],
		[Vector2(-13.0, 4.0), EntryPoint.KIND_DOOR],
		[Vector2(13.0, -4.0), EntryPoint.KIND_DOOR],
		[Vector2(13.0, 4.0), EntryPoint.KIND_DOOR],
	])
	_boss_lobby_look(layout)
	return layout


## The boss's arena's look, no bodies in it: the floor's patches and litter, the things of its walls and its lamps.
static func _boss_lobby_look(layout: RoomLayout) -> void:
	layout.floor_patches = [
		{"rect": Rect2(-7.0, -6.0, 14.0, 11.0), "surface": "linoleum"},
		{"rect": Rect2(-12.5, -9.5, 6.0, 5.0), "surface": "concrete"},
		{"rect": Rect2(7.0, 4.0, 5.5, 5.0), "surface": "concrete"},
	] as Array[Dictionary]
	layout.decals = [
		{"at": Vector2(-11.2, 7.4), "size": 1.6, "kind": "puddle", "yaw": 30.0},
		{"at": Vector2(11.4, 7.2), "size": 1.4, "kind": "puddle", "yaw": 120.0},
		{"at": Vector2(5.0, -7.6), "size": 2.0, "kind": "debris", "yaw": 0.0},
		{"at": Vector2(2.2, -7.4), "size": 1.4, "kind": "newspapers", "yaw": 40.0},
	] as Array[Dictionary]
	add_decor(layout, [
		[&"upravdom_eye", Vector2(-1.75, -9.98), 0.0],
		[&"wall_kitchen", Vector2(-8.3, -9.98), 0.0],
		[&"electrical", Vector2(12.98, 0.0), 90.0],
		[&"threshold", Vector2(-12.6, -5.8), -90.0],
		[&"threshold", Vector2(12.6, 5.8), 90.0],
		# The rebar and the broken slab round the hole in the floor.
		[&"pit_rebar", Vector2(-8.4, 0.45), 180.0],
		[&"edge_debris", Vector2(-6.4, 2.0), -90.0],
	])
	layout.decor.append_array([
		# The light: over the middle where she fights, over the groups and the chute.
		{"kind": "lamp", "at": Vector2(0.0, -1.0), "height": 2.8, "energy": 9.0, "angle": 70.0},
		{"kind": "lamp", "at": Vector2(5.0, -8.4), "height": 2.7, "energy": 7.0, "angle": 50.0},
		{"kind": "lamp", "at": Vector2(-8.3, -8.4), "height": 2.7, "energy": 6.0, "angle": 50.0},
		{"kind": "lamp", "at": Vector2(10.4, -8.4), "height": 2.7, "energy": 6.0, "angle": 50.0},
		{"kind": "lamp", "at": Vector2(-11.8, 3.8), "height": 2.7, "energy": 5.0, "angle": 50.0},
		{"kind": "lamp", "at": Vector2(11.8, 4.8), "height": 2.7, "energy": 5.0, "angle": 50.0},
	] as Array[Dictionary])
	layout.neon = false
