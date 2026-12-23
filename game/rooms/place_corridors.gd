## The corridors of the stairs' way (PlaceRooms.CORRIDORS): the L, the corridor with a kitchen, the T crossing.
extends PlaceKit


## An L-shaped corridor of the flats: from the hero's way in it runs north and
## turns east at the far wall, round the block of the flats it goes by. The
## ceiling slab came down at the turn: the way is narrow there, and what comes
## round the corner is not seen until it is there.
static func corridor_l() -> RoomLayout:
	var layout := blank(Vector2(30.0, 24.0), Vector2(-10.0, 10.5), [
		Vector2(-12.0, -9.0), Vector2(0.0, -8.5), Vector2(7.5, -8.0),
		Vector2(13.5, -7.5), Vector2(-11.0, 5.0), Vector2(-8.5, 0.5),
	] as Array[Vector2])
	add_things(layout, [
		# The block of the flats the corridor goes round.
		[Rect2(-7.0, -5.0, 22.0, 17.0), WALL, 0.0],
		# Two columns against the block south of its door (§8яи): two bearing covers in the open part, the way past
		# them 6.8 m, a full way apart; north of the door they would close the fight's 3 m by the collapse.
		[Rect2(-8.2, 3.6, 1.2, 1.2), PlaceKit.PILLAR, 0.0],
		[Rect2(-8.2, 7.3, 1.2, 1.2), PlaceKit.PILLAR, 0.0],
	])
	# The collapse against the west wall at the turn: the slab that came down,
	# the corridor's own (the way narrow there), no island of the generator's.
	add_kits(layout, [
		[&"collapse", Vector2(-15.0 + Kit.block_of("collapse").x * 0.5, -4.86 + Kit.block_of("collapse").y * 0.5), 0.0],
	])
	# §8д.3-4: the island is an assembly - a medium place against the far wall east of the doors out, a full way
	# off the shaft; a small one by the west wall between the collapse and the way in.
	add_places(layout, [
		[Rect2(1.6, -12.0, 4.9, 2.9), MEDIUM, AT_NORTH],
		[Rect2(-15.0, 3.0, 1.9, 2.0), SMALL, AT_WEST],
		# (The corridor's own - the chute, the mail - by the far wall against the shaft's edge.)
		[Rect2(12.3, -12.0, 2.7, 1.4), SMALL, AT_NORTH],
	])
	# The tenants' junk against the block of the flats in the far leg, off its ways (they stay 3 m), as many as
	# the assemblies leave covers that break short of two.
	layout.spare_junk.assign([
		{"at": Vector2(-3.96, -5.52), "yaw": 180.0},
		{"at": Vector2(13.54, -5.52), "yaw": 180.0},
	])
	add_decor(layout, [
		# What the tenants dropped as they fled round the corner.
		[&"fled", Vector2(-12.6, 0.4), -60.0],
		# The things at the flats' doors (north of the door, the columns south of it); pipes and wires along the walls.
		[&"threshold", Vector2(-7.4, 0.6), 90.0],
		[&"wall_pipes", Vector2(-14.95, 1.0), -90.0],
		[&"wall_pipes", Vector2(4.5, -11.98), 0.0],
		[&"wall_pipes", Vector2(3.0, -4.98), 180.0],
		[&"electrical", Vector2(-10.0, -11.98), 0.0],
		# The Housekeeper's eye on the turn.
		[&"upravdom_eye", Vector2(-14.98, -6.0), -90.0],
	])
	# A lamp left hanging over the fall of the slab, one over each group.
	layout.decor.append_array([
		{"kind": "lamp", "at": Vector2(-11.0, -2.6), "height": 2.7, "energy": 7.0, "angle": 55.0},
		{"kind": "lamp", "at": Vector2(-1.7, -10.4), "height": 2.7, "energy": 6.0, "angle": 50.0},
		{"kind": "lamp", "at": Vector2(6.8, -11.0), "height": 2.7, "energy": 5.0, "angle": 50.0},
		{"kind": "lamp", "at": Vector2(-9.0, 2.5), "height": 2.7, "energy": 5.0, "angle": 50.0},
		# A stand on the block.
		{"kind": "kit", "kit": "wall_stand", "at": Vector2(-7.02, -1.5), "yaw": 90.0},
	] as Array[Dictionary])
	set_hazards(layout, [
		[RoomLayout.HAZARD_PANEL, Vector2(-10.0, -12.0)],
		[RoomLayout.HAZARD_BARREL, Vector2(-11.0, 2.5)],
		[RoomLayout.HAZARD_PIPE, Vector2(15.0, -9.5)],
	])
	set_ways(layout, [
		[Vector2(-15.0, 6.0), RoomLayout.ENTRY_DOOR],
		[Vector2(-7.0, 2.5), RoomLayout.ENTRY_DOOR],
		[Vector2(-6.5, -12.0), RoomLayout.ENTRY_VENT],
		[Vector2(15.0, -7.0), RoomLayout.ENTRY_DOOR],
	])
	# §8г.3: no patches under the islands.
	layout.floor_patches = [] as Array[Dictionary]
	layout.decals = [
		{"at": Vector2(-11.5, -1.0), "size": 3.0, "kind": "debris", "yaw": 0.0},
		# Papers the fleeing dropped before the corner.
		{"at": Vector2(-11.6, 1.6), "size": 1.3, "kind": "newspapers", "yaw": 60.0},
		{"at": Vector2(8.0, -10.5), "size": 1.6, "kind": "puddle", "yaw": 30.0},
		{"at": Vector2(6.0, -10.2), "size": 1.4, "kind": "debris", "yaw": 70.0},
	] as Array[Dictionary]
	return layout


## A corridor with a way out into a kitchen: the corridor of the flats along the
## west wall, the kitchen of its end through two doorways in their wall. The
## tenants fell back from the corridor into the kitchen; there is room to fall
## back, from the narrow to the open and back again.
static func corridor_kitchen() -> RoomLayout:
	var layout := blank(Vector2(30.0, 20.0), Vector2(-12.0, 7.5), [
		Vector2(-12.0, -7.0), Vector2(-12.0, 0.0), Vector2(0.0, -5.5),
		Vector2(9.0, 6.5), Vector2(12.0, 0.0), Vector2(-3.0, 5.5),
	] as Array[Vector2])
	add_things(layout, [
		# The wall between the corridor and the kitchen, two doorways in it.
		[Rect2(-9.0, -10.0, 1.0, 3.5), WALL, 0.0],
		[Rect2(-9.0, -3.0, 1.0, 5.5), WALL, 0.0],
		[Rect2(-9.0, 6.0, 1.0, 4.0), WALL, 0.0],
	])
	# §8д.3-4: the islands are assemblies - a medium place against the far wall where the families' stoves stood,
	# between the gas and the pipe; a small one by the near wall in the south-east corner, clear of the chute.
	add_places(layout, [
		[Rect2(-1.0, -10.0, 4.9, 2.9), MEDIUM, AT_NORTH],
		[Rect2(10.5, 8.1, 2.0, 1.9), SMALL, AT_SOUTH],
	])
	# The families' junk against the kitchen's side of the wall between its doorways and by the near wall,
	# as many as the assemblies leave covers that break short of two.
	layout.spare_junk.assign([
		{"at": Vector2(-7.48, -0.96), "yaw": -90.0},
		{"at": Vector2(3.04, 9.48), "yaw": 180.0},
	])
	# The kitchen's columns out in the open: two bearing covers (§2a.7).
	add_things_more(layout, [
		# (A pair about the room's axis z = 0.)
		[Rect2(5.4, -3.6, 1.2, 1.2), PlaceKit.PILLAR, 0.0],
		[Rect2(5.4, 2.4, 1.2, 1.2), PlaceKit.PILLAR, 0.0],
	])
	add_decor(layout, [
		# In the corridor: coat racks and shoes, the things at a flat's door.
		[&"hangers", Vector2(-14.6, 0.8), -90.0],
		[&"hangers", Vector2(-14.6, 6.2), -90.0],
		[&"threshold", Vector2(-14.6, -7.9), -90.0],
		[&"electrical", Vector2(-14.98, -1.5), -90.0],
		[&"wall_kitchen", Vector2(8.5, -9.98), 0.0],
		# The Housekeeper's eye in the corridor (the three layers of time).
		[&"upravdom_eye", Vector2(-14.98, -4.0), -90.0],
	])
	layout.gas = PackedVector2Array([Vector2(-2.2, -9.5)])
	set_hazards(layout, [
		[RoomLayout.HAZARD_BARREL, Vector2(-2.2, -9.5)],
		[RoomLayout.HAZARD_PANEL, Vector2(-15.0, -1.5)],
		[RoomLayout.HAZARD_PIPE, Vector2(6.5, -10.0)],
	])
	set_ways(layout, [
		[Vector2(-15.0, -6.0), RoomLayout.ENTRY_DOOR],
		[Vector2(-15.0, 3.5), RoomLayout.ENTRY_DOOR],
		[Vector2(-5.0, -10.0), RoomLayout.ENTRY_VENT],
		# (Off the place of a third way out.)
		[Vector2(15.0, 7.5), RoomLayout.ENTRY_CHUTE],
	])
	# §8г.3: no patches under the islands.
	layout.floor_patches = [] as Array[Dictionary]
	layout.decals = [
		{"at": Vector2(3.0, -7.5), "size": 1.8, "kind": "puddle", "yaw": 0.0},
		{"at": Vector2(-12.0, 2.0), "size": 2.2, "kind": "debris", "yaw": 80.0},
		# Papers under the dinner table.
		{"at": Vector2(11.5, 8.0), "size": 1.2, "kind": "newspapers", "yaw": 15.0},
		{"at": Vector2(0.2, -7.4), "size": 1.3, "kind": "debris", "yaw": 50.0},
	] as Array[Dictionary]
	layout.decor.append_array([
		# A lamp over the dinner table, one over each group.
		{"kind": "lamp", "at": Vector2(5.0, 1.0), "height": 2.6, "energy": 6.0, "angle": 50.0},
		{"kind": "lamp", "at": Vector2(1.2, -8.6), "height": 2.7, "energy": 7.0, "angle": 50.0},
		{"kind": "lamp", "at": Vector2(-13.8, 3.5), "height": 2.7, "energy": 6.0, "angle": 50.0},
		{"kind": "lamp", "at": Vector2(12.5, 8.8), "height": 2.7, "energy": 6.0, "angle": 50.0},
	] as Array[Dictionary])
	return layout


## A T crossing of two corridors at the stairwell: the corridor of the hero's
## way in meets the one along the far wall; at its east end the well of the
## stairs is open - nobody walks in, a push sends one down - and the enemies come
## from the corridors and from the stairs above and below.
static func corridor_t() -> RoomLayout:
	var layout := blank(Vector2(30.0, 22.0), Vector2(0.0, 9.0), [
		Vector2(-7.0, -5.5), Vector2(-3.0, -7.5), Vector2(4.0, -6.5),
		Vector2(0.0, 3.0), Vector2(0.5, -2.0), Vector2(13.5, -5.0),
	] as Array[Vector2])
	add_things(layout, [
		# The blocks of the flats on both sides of the corridor of the way in. §8г.2: the stem 4 m wide - a narrow
		# way, and the fight's 3 m past the columns at the crossing.
		[Rect2(-15.0, -3.8, 13.0, 14.8), WALL, 0.0],
		[Rect2(2.0, -3.8, 13.0, 14.8), WALL, 0.0],
		# A column before each island at the crossing: a bearing cover, its middle out in the open part (§2a.7), set
		# against the island (§8г.2: the way round it full); the way past them 3.1 m.
		[Rect2(-7.2, -8.1, 1.2, 1.2), PlaceKit.PILLAR, 0.0],
		[Rect2(6.0, -8.1, 1.2, 1.2), PlaceKit.PILLAR, 0.0],
	])
	# §8д.3-4: the islands of junk by the far wall either side of the doors out are assemblies, a column before
	# each - a medium place each: the west one against the shaft's edge and clear of the third door's place at
	# x -3.5 (§8а.5), the east one clear of the vent and a full way off the stairwell (the way by the pit stays 3 m).
	add_places(layout, [
		[Rect2(-9.9, -11.0, 4.6, 2.9), MEDIUM, AT_NORTH],
		[Rect2(5.0, -11.0, 3.5, 2.9), MEDIUM, AT_NORTH],
	])
	# The junk against the west block at the crossing's end, when the assemblies leave covers that break short of two.
	layout.spare_junk.assign([
		{"at": Vector2(-13.96, -4.32), "yaw": 180.0},
	])
	add_decor(layout, [
		# The things at the flats' doors; the switchboard on the corner.
		[&"threshold", Vector2(1.6, 4.3), 90.0],
		[&"threshold", Vector2(-14.6, -9.4), -90.0],
		[&"threshold", Vector2(14.6, -4.6), 90.0],
		[&"electrical", Vector2(-1.98, 5.0), -90.0],
		# Pipes and wires along the blocks' faces; rubbish at the stairs.
		[&"wall_pipes", Vector2(-9.0, -3.78), 180.0],
		[&"wall_pipes", Vector2(-1.5, -10.98), 0.0],
		[&"edge_debris", Vector2(10.0, -8.6), 90.0],
		# The Housekeeper's eye over the crossing.
		[&"upravdom_eye", Vector2(-1.75, -10.98), 0.0],
	])
	# The railing at the stairwell: the stairs fenced, rubbish on them.
	layout.decor.append({"kind": "railing", "y": -7.4, "from": 11.0, "to": 15.0})
	# A lamp over the crossing, one over each group.
	layout.decor.append_array([
		{"kind": "lamp", "at": Vector2(0.0, -7.0), "height": 2.7, "energy": 7.0, "angle": 55.0},
		{"kind": "lamp", "at": Vector2(1.0, 4.3), "height": 2.7, "energy": 6.0, "angle": 50.0},
		{"kind": "lamp", "at": Vector2(-7.6, -9.8), "height": 2.7, "energy": 5.0, "angle": 50.0},
		{"kind": "lamp", "at": Vector2(6.0, -9.8), "height": 2.7, "energy": 5.0, "angle": 50.0},
		# A stand on the blocks, mid-frame.
		{"kind": "kit", "kit": "wall_stand", "at": Vector2(1.98, -1.0), "yaw": 90.0},
	] as Array[Dictionary])
	# The well of the stairs: a drop at the east end of the far corridor, against the wall - a pocket
	# 0.5 m off it trapped a shock-worker pressed into the wall.
	layout.drops = [Rect2(11.0, -11.0, 4.0, 3.5)] as Array[Rect2]
	set_hazards(layout, [
		[RoomLayout.HAZARD_PANEL, Vector2(-2.0, 5.0)],
		[RoomLayout.HAZARD_BARREL, Vector2(-8.5, -7.0)],
	])
	set_ways(layout, [
		[Vector2(-15.0, -6.25), RoomLayout.ENTRY_DOOR],  # §8яи: y -7.5 met the shaft
		[Vector2(15.0, -5.5), RoomLayout.ENTRY_DOOR],
		[Vector2(9.75, -11.0), RoomLayout.ENTRY_VENT],  # x 9 met the junk's place
		[Vector2(2.0, 6.0), RoomLayout.ENTRY_DOOR],
	])
	# §8г.3: no patches under the islands.
	layout.floor_patches = [] as Array[Dictionary]
	layout.decals = [
		{"at": Vector2(9.5, -6.0), "size": 2.4, "kind": "debris", "yaw": 0.0},
		{"at": Vector2(-8.0, -8.2), "size": 1.3, "kind": "newspapers", "yaw": 40.0},
		{"at": Vector2(6.0, -7.4), "size": 1.4, "kind": "debris", "yaw": 120.0},
		# Papers by a flat's door.
		{"at": Vector2(1.0, 3.4), "size": 1.1, "kind": "newspapers", "yaw": 100.0},
		{"at": Vector2(-1.0, 1.0), "size": 1.5, "kind": "puddle", "yaw": 0.0},
	] as Array[Dictionary]
	return layout
