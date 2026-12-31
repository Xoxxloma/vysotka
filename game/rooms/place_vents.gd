## The rooms of the way through the ventilation (PlaceRooms.VENTS, §8а.7): the net of ducts, the chamber, the
## technical floor.
extends PlaceKit


## The ventilation (§8а.6-7): a net of sheet-steel ducts 4 m wide under the floors, not a hall. The spine runs
## from the hero's chamber to the crossroads and the collector; side ducts close two rings round it, so a crowd can
## be led round and round, never into a dead end. The hero's chamber and the crossroads are the open places to dodge
## in (§2); the riser's chamber has the open shaft and a hole. The bottom's people come out of the grates close to
## whoever is in a duct (the ambush, §8а.6) and through broken side walls. No pipes in a duct, the ways out its
## grates (§8г.20). Every way at least 3.6 m with its covers (navigation needs 3.2 m); a wall flush or 1.6 m off.
static func vent_ducts() -> RoomLayout:
	var layout := blank(Vector2(30.0, 22.0), Vector2(0.0, 9.0), [
		Vector2(-11.0, -8.5), Vector2(-4.0, -9.0), Vector2(11.0, 3.0),
		Vector2(-11.0, 3.0), Vector2(6.0, 0.0), Vector2(-6.0, 0.0),
	] as Array[Vector2])
	# The chambers: the hero's at the near wall, the crossroads, the riser's (the shaft against its walls, SHAFT_X)
	# - open to the collector's spine: the net's medium assembly stands at its far wall, and in a 4 m duct one 2 m
	# deep would leave a trap gap before it.
	var chambers: Array[Rect2] = [Rect2(-3.0, 5.0, 6.0, 6.0), Rect2(-3.0, -3.0, 6.0, 6.0), Rect2(6.0, -11.0, 7.0, 7.0), Rect2(-2.0, -7.5, 8.0, 3.5)]
	# The ducts: the south, the west and the east ones, the collector along the
	# far wall; the spine up to it; the crossroads' two branches.
	var ducts: Array[Rect2] = [
		Rect2(-13.0, 5.4, 26.0, 4.0),
		Rect2(-13.0, -11.0, 4.0, 20.4),
		Rect2(9.0, -11.0, 4.0, 20.4),
		Rect2(-13.0, -11.0, 26.0, 4.0),
		Rect2(-2.0, -7.0, 4.0, 12.0),
		Rect2(3.0, -2.0, 6.0, 4.0),
		Rect2(-9.0, -2.0, 6.0, 4.0),
	]
	var things := _duct_walls(layout, chambers, ducts)
	things.append_array([
		# A box of the ducts' joint along the south duct (3.6 m left).
		[Rect2(-6.0, 9.0, 2.0, 0.4), DUCT, 0.0],
	])
	add_things(layout, things)
	# §8д.3, §8д.8: what the climbers dragged in is assemblies, all at walls and off the ring (the widest's way round
	# stays) - a medium place at the riser's chamber's far wall against the shaft's edge, a small one at the
	# collector's far wall by the west duct.
	add_places(layout, [
		# (Against the shaft's edge, 0.45 off the chamber's west wall - no pocket by the shaft.)
		[Rect2(6.45, -11.0, 3.4, 2.1), MEDIUM, AT_NORTH],
		[Rect2(-10.55, -11.0, 2.0, 1.5), SMALL, AT_NORTH],
	])
	# The climbers' junk off the ring - against the riser's chamber's south mass, against the collector's west
	# mass - as many as the assemblies leave covers that break short of two.
	layout.spare_junk.assign([
		{"at": Vector2(3.04, -4.52), "yaw": 180.0},
		{"at": Vector2(-4.96, -7.52), "yaw": 180.0},
	])
	add_decor(layout, [
		# The Housekeeper's eye over the east duct (§8г.20: no pipes in a duct, no notices screen), on the mass's face
		# lowered under its cut: its bracket's top is EYE_TOP on a room's wall.
		[&"upravdom_eye", Vector2(12.98, -6.0), 90.0, on_duct_cut(EYE_TOP)],
		# The future (§8г.20): bundles of cables with an amber LED strip, along the cut edges of the duct walls'
		# sides that face the camera (under a room's ceiling it never sees them), by the west branch and the south duct.
		[&"wall_cables", Vector2(-6.0, -1.98), 0.0, on_duct_cut()],
		[&"wall_cables", Vector2(7.3, 5.42), 0.0, on_duct_cut()],
	])
	_duct_ribs(layout, chambers, ducts)
	layout.decor.append_array([
		# Cold and dim: a lamp over each chamber, one in the collector.
		{"kind": "lamp", "at": Vector2(0.0, 7.6), "height": 2.6, "energy": 4.0, "angle": 55.0, "color": "cold"},
		{"kind": "lamp", "at": Vector2(0.0, 0.0), "height": 2.6, "energy": 4.0, "angle": 55.0, "color": "cold"},
		{"kind": "lamp", "at": Vector2(8.6, -7.2), "height": 2.6, "energy": 4.0, "angle": 55.0, "color": "cold"},
		{"kind": "lamp", "at": Vector2(-8.0, -9.0), "height": 2.6, "energy": 3.0, "angle": 50.0, "color": "cold"},
	] as Array[Dictionary])
	set_hazards(layout, [
		# The floor of the duct broke through in the riser's chamber (a hole, as a hatch), in its corner against two
		# walls: a full way off the west mass (its beacon's cap would stand over the cut on the mass's edge; no 0.5-1.6 m
		# gap to trap a body), against the chamber's south mass.
		[RoomLayout.HAZARD_HATCH, Rect2(7.7, -5.5, 1.5, 1.5)],
		# On the collector's far wall at its west end (on a mass's face it and its beacon would stand over the cut;
		# the riser's chamber's far wall holds the net's medium assembly).
		[RoomLayout.HAZARD_PANEL, Vector2(-11.0, -11.0)],
	])
	set_ways(layout, [
		# A grate of the far wall; the grates of the ducts' far sides, two near the hero's chamber, one in the east
		# branch (a way in facing the near wall is a vent); the side walls broken through.
		[Vector2(-7.0, -11.0), RoomLayout.ENTRY_VENT],
		[Vector2(-4.5, 5.4), RoomLayout.ENTRY_VENT],
		[Vector2(4.5, 5.4), RoomLayout.ENTRY_VENT],
		[Vector2(6.0, -2.0), RoomLayout.ENTRY_VENT],
		[Vector2(-13.0, -4.0), RoomLayout.ENTRY_BREACH],
		[Vector2(13.0, 3.0), RoomLayout.ENTRY_BREACH],
	])
	_vent_ducts_look(layout)
	return layout


## The net of ducts' look: no coverings, the condensate's puddles, the steel floor, the grates, no railings.
static func _vent_ducts_look(layout: RoomLayout) -> void:
	# No coverings in a duct - its steel and its grates; condensate dripping.
	layout.floor_patches = [] as Array[Dictionary]
	layout.decals = [
		{"at": Vector2(-11.0, -2.0), "size": 1.4, "kind": "puddle", "yaw": 20.0},
		{"at": Vector2(5.0, 7.4), "size": 1.2, "kind": "puddle", "yaw": 70.0},
	] as Array[Dictionary]
	layout.neon = false
	layout.surface = RoomLayout.SURFACE_DUCT
	layout.exit_look = RoomLayout.EXIT_GRATE
	layout.railings = false


## The solid of the net between its chambers and ducts, carved into duct walls (their things: [rect, DUCT_WALL, 0]).
static func _duct_walls(layout: RoomLayout, chambers: Array[Rect2], ducts: Array[Rect2]) -> Array:
	var floors: Array[Rect2] = []
	floors.append_array(chambers)
	floors.append_array(ducts)
	var things: Array = []
	for block in carve(Rect2(-layout.size * 0.5, layout.size), floors):
		things.append([block, DUCT_WALL, 0.0])
	return things


## A duct reads as a tunnel: the joints of its segments across every way, none in a chamber or a crossing.
static func _duct_ribs(layout: RoomLayout, chambers: Array[Rect2], ducts: Array[Rect2]) -> void:
	for duct in ducts:
		var skip: Array[Rect2] = []
		skip.append_array(chambers)
		for other in ducts:
			if other != duct and other.intersects(duct) and (other.size.x >= other.size.y) != (duct.size.x >= duct.size.y):
				skip.append(other)
		layout.decor.append({"kind": "duct_ribs", "rect": duct, "skip": skip})


## The ventilation chamber of the floor (§8а.7, «place first»): the house's concrete ducts meet at the open riser by
## the far wall; the bottom's people cut holes into the ducts, so the ambush comes in the middle of the room, not at
## its walls. The guides' camp by the riser. Narrow (3.6 m between the ducts), dark; no pipes, grates out (§8г.20).
static func vent_box() -> RoomLayout:
	var layout := blank(Vector2(26.0, 20.0), Vector2(0.0, 8.0), [
		Vector2(-9.5, -7.5), Vector2(0.0, -6.5), Vector2(10.0, -4.5),
		Vector2(-8.5, 0.5), Vector2(9.5, 2.0), Vector2(-4.0, 1.0),
	] as Array[Vector2])
	add_things(layout, [
		# The ducts: west, the collector in the middle, east; the south-west one.
		[Rect2(-13.0, -4.6, 7.4, 1.2), DUCT, 0.0],
		[Rect2(-2.0, -4.6, 4.0, 2.8), DUCT, 0.0],
		[Rect2(5.6, -2.4, 7.4, 1.2), DUCT, 0.0],
		[Rect2(-13.0, 2.6, 6.0, 1.2), DUCT, 0.0],
		# Columns of the frame in the open south part: bearing, a pair about the axis, corner to corner with the
		# camp's place.
		[Rect2(-4.8, 4.7, 1.2, 1.2), PlaceKit.PILLAR, 0.0],
		[Rect2(3.6, 4.7, 1.2, 1.2), PlaceKit.PILLAR, 0.0],
	])
	# §8д.3: the guides' camp and what they dragged out of the ducts are assemblies - one large place in the
	# south-east corner (by the riser the doors and the shaft leave no room without a trap gap), one medium by the
	# west wall between the ducts.
	add_places(layout, [
		[Rect2(7.4, 6.0, 5.6, 4.0), LARGE],
		[Rect2(-13.0, -3.3, 2.9, 3.4), MEDIUM, AT_WEST],
	])
	# What the guides dragged out of the ducts, against the west duct and the east one, as many as the assemblies
	# leave covers that break short of two.
	layout.spare_junk.assign([
		{"at": Vector2(-7.4, -5.12), "yaw": 180.0},
		{"at": Vector2(11.96, -0.68), "yaw": 0.0},
	])
	add_decor(layout, [
		# The fans' power (§8г.20: no pipes in the ducts' chamber).
		[&"electrical", Vector2(6.8, -9.98), 0.0],
		# Cables with an amber LED strip along the far wall.
		[&"wall_cables", Vector2(-6.0, -9.98), 0.0],
		# The Housekeeper's eye over the crossing (no notices screen here).
		[&"upravdom_eye", Vector2(-12.98, -1.5), -90.0],
	])
	layout.decor.append_array([
		# Dark: a lamp over the riser, one over the crossing, one by the way in.
		{"kind": "lamp", "at": Vector2(4.6, -6.2), "height": 2.6, "energy": 5.0, "angle": 50.0},
		{"kind": "lamp", "at": Vector2(-4.0, -0.5), "height": 2.7, "energy": 3.5, "angle": 50.0},
		{"kind": "lamp", "at": Vector2(1.0, 6.5), "height": 2.7, "energy": 3.5, "angle": 50.0},
	] as Array[Dictionary])
	set_hazards(layout, [
		[RoomLayout.HAZARD_PANEL, Vector2(13.0, -5.0)],
		# The guides' fire by their camp.
		[RoomLayout.HAZARD_BARREL, Vector2(7.0, 1.5)],
	])
	set_ways(layout, [
		[Vector2(-9.5, -10.0), RoomLayout.ENTRY_VENT],
		# The holes cut into the ducts: the ambush, in the middle of the room.
		[Vector2(-9.5, -3.4), RoomLayout.ENTRY_VENT],
		[Vector2(8.5, -1.2), RoomLayout.ENTRY_VENT],
		[Vector2(-13.0, 6.5), RoomLayout.ENTRY_BREACH],
		[Vector2(13.0, 4.5), RoomLayout.ENTRY_BREACH],
	])
	# §8г.20: the bare concrete itself, no patches (they read as tiles).
	layout.floor_patches = [] as Array[Dictionary]
	layout.decals = [
		# Condensate dripping from the ducts; what came down the riser.
		{"at": Vector2(-3.5, -2.8), "size": 1.6, "kind": "puddle", "yaw": 20.0},
		{"at": Vector2(9.0, -6.0), "size": 2.4, "kind": "debris", "yaw": 0.0},
		{"at": Vector2(-9.0, 5.5), "size": 2.0, "kind": "debris", "yaw": 70.0},
	] as Array[Dictionary]
	layout.neon = false
	# Bare concrete with stains, not the kitchens' tiles.
	layout.surface = RoomLayout.SURFACE_CONCRETE
	layout.exit_look = RoomLayout.EXIT_GRATE
	layout.railings = false
	return layout


## The technical floor between two floors of flats (§8а.7, «place first»): low and close, the heating and water
## mains in rows on their supports, the ways between them; the riser's well open by the far wall; the ambush drops
## out of the ventilation's casing in the middle. The only pipes of the way; ways out the grates and a breach (§8г.20).
static func tech_floor() -> RoomLayout:
	var layout := blank(Vector2(28.0, 18.0), Vector2(0.0, 7.5), [
		Vector2(-6.6, -6.8), Vector2(3.0, -7.5), Vector2(-8.0, -2.5),
		Vector2(8.5, -2.5), Vector2(-12.5, 4.6), Vector2(9.5, 2.0),
	] as Array[Vector2])
	add_things(layout, [
		# The rows of the mains on their supports, staggered: the ways between.
		[Rect2(-14.0, -5.5, 10.5, 1.0), MAINS, 0.0],
		[Rect2(0.0, -5.5, 6.0, 1.0), MAINS, 0.0],
		[Rect2(-11.5, -0.5, 6.5, 1.0), MAINS, 0.0],
		[Rect2(5.0, -0.5, 6.5, 1.0), MAINS, 0.0],
		[Rect2(6.0, 4.0, 8.0, 1.0), MAINS, 0.0],
		# The casing of the ventilation through the middle.
		[Rect2(-1.4, -0.6, 2.8, 1.2), DUCT, 0.0],
	])
	add_kits(layout, [
		# The immersion chair plugged into the cable (the future), against the near wall (§8г.1: grown, it would
		# leave a trap of 1.5 m to it).
		[&"dive_seat", Vector2(-9.5, 8.25), 180.0],
	])
	# §8д.3, §8г.20: the pump room is an assembly at the far wall in its west corner (the Housekeeper's terminal
	# over it); a medium place under the west main (between the mains, 3.5-4 m apart, anything would narrow the
	# fight's 3 m ways or leave a trap gap).
	add_places(layout, [
		[Rect2(-13.55, -9.0, 5.6, 3.12), LARGE, AT_NORTH],
		# (A way of 3 m left to the west breach.)
		[Rect2(-10.9, 0.5, 4.5, 2.9), MEDIUM, AT_NORTH],
	])
	# The beds of the bottom by the near wall either side of the way in (the ways between the mains stay 3 m),
	# as many as the assemblies leave covers that break short of two.
	layout.spare_junk.assign([
		{"at": Vector2(-2.96, 8.48), "yaw": 180.0},
		{"at": Vector2(3.04, 8.48), "yaw": 180.0},
	])
	add_decor(layout, [
		[&"wall_pipes", Vector2(-13.98, -7.5), -90.0],
		[&"wall_pipes", Vector2(-1.0, -8.98), 0.0],
		[&"electrical", Vector2(13.98, 1.8), 90.0],
		# Cables with an amber LED strip by the casing's wall.
		[&"wall_cables", Vector2(6.0, -8.98), 0.0],
		# The Housekeeper's eye by the pump room's door (the three layers of time).
		[&"upravdom_eye", Vector2(13.98, -6.0), 90.0],
	])
	layout.decor.append_array([
		{"kind": "model", "model": "mattress", "at": Vector2(-3.0, -3.0), "yaw": 5.0, "height": 0.25},
		{"kind": "model", "model": "bucket", "at": Vector2(-12.0, -3.2), "yaw": 0.0, "height": 0.4},
		# Dark: a lamp over the chair, one in the middle, one by the pump room.
		{"kind": "lamp", "at": Vector2(-9.5, 7.0), "height": 2.4, "energy": 4.0, "angle": 50.0},
		{"kind": "lamp", "at": Vector2(2.5, -2.5), "height": 2.4, "energy": 3.5, "angle": 50.0},
		{"kind": "lamp", "at": Vector2(11.0, -4.0), "height": 2.4, "energy": 4.0, "angle": 50.0},
	] as Array[Dictionary])
	set_hazards(layout, [
		[RoomLayout.HAZARD_PIPE, Vector2(-14.0, -7.5)],
		[RoomLayout.HAZARD_PANEL, Vector2(14.0, 1.8)],
		[RoomLayout.HAZARD_BARREL, Vector2(-6.5, 6.0)],
	])
	set_ways(layout, [
		# (East of the pump room's place.)
		[Vector2(-6.2, -9.0), RoomLayout.ENTRY_VENT],
		# Out of the casing in the middle: the ambush.
		[Vector2(0.0, 0.6), RoomLayout.ENTRY_VENT],
		[Vector2(-14.0, 2.5), RoomLayout.ENTRY_BREACH],
		# §8г.20: no flat's door here - the pump room's wall broken through.
		[Vector2(14.0, -2.5), RoomLayout.ENTRY_BREACH],
	])
	# §8г.20: the bare concrete itself, no patches (they read as tiles).
	layout.floor_patches = [] as Array[Dictionary]
	layout.decals = [
		# The water of the burst main.
		{"at": Vector2(-11.0, -7.0), "size": 2.6, "kind": "puddle", "yaw": 0.0},
		{"at": Vector2(4.0, -3.0), "size": 1.4, "kind": "puddle", "yaw": 40.0},
		{"at": Vector2(9.5, 6.5), "size": 2.0, "kind": "debris", "yaw": 30.0},
	] as Array[Dictionary]
	layout.neon = false
	# Bare concrete with stains, not the kitchens' tiles.
	layout.surface = RoomLayout.SURFACE_CONCRETE
	layout.exit_look = RoomLayout.EXIT_GRATE
	layout.railings = false
	return layout
