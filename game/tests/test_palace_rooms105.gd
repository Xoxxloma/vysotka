## Tier 4's auditorium (PalaceRooms, tier4.md §1.1, §1.0): the stage, footlights, orchestra, box parapets,
## the open middle for «Колокол» and the piano, two falling chandeliers of three, its ways; a fight room as every
## other, plain and mirrored; gaps flush or ways; the holographic hall within budget; its passport kept.
extends TestCase

## Spectators in a hall at most (the frame's budget), half a banquet chair (m).
const AUDIENCE_MOST := 130
const CHAIR_HALF := 0.34
const HEAVIES := preload("res://tests/test_corridor_heavies70.gd")
const GAPS := preload("res://tests/stubs/room_gaps.gd")
const PASSPORTS := preload("res://tests/test_room_passports.gd")
const DOOR_REACH := preload("res://tests/test_door_reach90.gd")
const CHANDELIER := preload("res://rooms/palace/chandelier.gd")
const FOOTLIGHTS := preload("res://rooms/palace/footlights.gd")
const BRUTE := preload("res://enemies/brute.tscn")
const LOADER := preload("res://enemies/loader.tscn")
const PLAYER_SCENE := preload("res://player/player.tscn")
const SOURCE := &"test_palace_rooms105"
const ID := &"t4_auditorium"
## A gap this small is flush; sides overlapping by more than this face each other.
const FLUSH := 0.5
const NARROW := Vector2(1.8, 2.2)
const WAY := 2.5
## The shaft a way of 1.6 m and more off the side wall.
const SHAFT_WAY := 1.6
## tier4.md §1.0: «Колокол» wants open floor ∅ 10 m, the piano from 8 x 8 m.
const BELL_FLOOR := Vector2(10.0, 10.0)
const PIANO_FLOOR := Vector2(8.0, 8.0)
## tier4.md §1.0: a chandelier's spot ∅ 2.5 m falls only with 2 m free round it.
const FREE_ROUND := 1.25 + 2.0

var _arena: Arena


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


func _made(mirrored: bool) -> RoomLayout:
	return RoomTemplates.make(ID, mirrored, AssemblyPicks.new(), hash([ID, mirrored]))


static func _label(mirrored: bool) -> String:
	return "%s%s" % [ID, " mirrored" if mirrored else ""]


## `layout` with what its footlights block once built (their node: a block of the layout).
static func _with_footlights(layout: RoomLayout) -> RoomLayout:
	var copy := layout.duplicate() as RoomLayout
	copy.blocks = [PalaceRooms.footlights_rect(layout)] as Array[Rect2]
	return copy


## The things of `layout` a body meets: its obstacles, the footlights, the shaft, its pits.
static func _bodies(layout: RoomLayout) -> Array[Rect2]:
	var out: Array[Rect2] = layout.obstacles.duplicate()
	out.append(PalaceRooms.footlights_rect(layout))
	out.append(layout.shaft)
	out.append_array(layout.drops)
	return out


func test_the_hall_is_the_theatre_s() -> bool:
	check(RoomTemplates.tier_pool(RoomTemplates.PATH_STAIRS, 4).has(ID), "105.11: «Партер»'s pool has the auditorium")
	check(not RoomTemplates.tier_pool(RoomTemplates.PATH_FLATS, 4).has(ID), "... «Парадные»'s not")
	check(RoomForms.is_fight_id(ID), "a fight room")
	for mirrored: bool in [false, true]:
		var layout := _made(mirrored)
		check(Palace.on(layout) and PalaceRooms.is_auditorium(layout), "%s: tier 4's auditorium: %s" % [_label(mirrored), layout.id])
		check_eq(layout.size, Vector2(28.0, 20.0), "tier4.md §1.1: 28 x 20")
		check(not layout.neon, "no house's neon")
	check(not PalaceRooms.is_auditorium(RoomTemplates.make(&"t4_pillar_hall_v2")), "control: a form of tier 1's is not it")
	return true


## tier4.md §1.1: the hero from the south; the ways out on the side walls by the north
## and one in the south corner; the ways in the benoir's doors (the side walls), the
## prompter's (by the stage), the south doors; the shaft at the far wall.
func test_its_ways_doors_and_spawns() -> bool:
	for mirrored: bool in [false, true]:
		var label := _label(mirrored)
		var layout := _made(mirrored)
		var half := layout.size * 0.5
		check(layout.player_spawn.y > half.y * 0.7, "%s: the hero comes in from the south" % label)
		check(layout.has_shaft() and is_equal_approx(layout.shaft.position.y, -half.y), "%s: the shaft at the far wall" % label)
		check(minf(layout.shaft.position.x + half.x, half.x - layout.shaft.end.x) >= SHAFT_WAY, "%s: plan 26 - a way round the shaft: %s" % [label, layout.shaft])
		check_eq(layout.doors.size(), 3, "%s: three ways out" % label)
		var north_sides := 0
		var south_corner := 0
		for door in layout.doors:
			var side := absf(absf(door.x) - half.x) < 0.01
			check(side, "%s: a way out on a side wall: %s" % [label, door])
			if side and door.y < 0.0:
				north_sides += 1
			elif side and door.y > half.y * 0.5:
				south_corner += 1
		check(north_sides == 2 and south_corner == 1, "%s: two by the north, one in the south corner" % label)
		var problems := DOOR_REACH._problems(layout)
		check(problems.is_empty(), "%s: its doors free and reached: %s" % [label, "; ".join(problems)])
		var walls := {}
		for index in layout.entry_points.size():
			check_eq(layout.entry_kinds[index], RoomLayout.ENTRY_DOOR, "%s: a door's way in" % label)
			var normal := layout.inward_normal(layout.entry_points[index])
			walls[normal] = int(walls.get(normal, 0)) + 1
		check(int(walls.get(Vector2(1.0, 0.0), 0)) >= 1 and int(walls.get(Vector2(-1.0, 0.0), 0)) >= 1, "%s: the benoir's doors on both side walls" % label)
		check(int(walls.get(Vector2(0.0, 1.0), 0)) >= 1, "%s: the prompter's door by the stage" % label)
		check(int(walls.get(Vector2(0.0, -1.0), 0)) >= 2, "%s: the south doors" % label)
		var lit := _with_footlights(layout)
		var nav := RoomNav.new(lit)
		check(lit.is_free(lit.player_spawn, 0.7), "%s: the hero's way in free" % label)
		check(layout.enemy_spawns.size() >= 4, "%s: its spawns" % label)
		for spawn in layout.enemy_spawns:
			check(lit.is_free(spawn, 0.7), "%s: the spawn %s is free" % [label, spawn])
			check(not nav.find_path(Vector3(spawn.x, 0.0, spawn.y), Vector3(lit.player_spawn.x, 0.0, lit.player_spawn.y)).is_empty(), "%s: the spawn %s reaches the hero" % [label, spawn])
		var again := _made(mirrored)
		check(again.obstacles == layout.obstacles and again.entry_points == layout.entry_points and again.drops == layout.drops, "%s: the same every run" % label)
	# The mirror flips it left-right.
	var plain := _made(false)
	var flipped := _made(true)
	check_eq(flipped.shaft.get_center().x, -plain.shaft.get_center().x, "the mirror: the shaft on the other side")
	check_eq(PalaceRooms.footlights(flipped)[0], Vector2(-(PalaceRooms.footlights(plain)[0] as Vector2).x, (PalaceRooms.footlights(plain)[0] as Vector2).y), "the mirror: the footlights' ends")
	check_eq(PalaceRooms.chandeliers(flipped)[0]["at"], Vector2(-(PalaceRooms.chandeliers(plain)[0]["at"] as Vector2).x, 0.0), "the mirror: the chandeliers")
	return true


## §8яи: the widest heavies come by two ways in at least.
func test_the_wide_come_by_two_ways() -> bool:
	var director := WaveDirector.new()
	var radii: Array[float] = [
		director.body_width(BRUTE), director.body_width(BRUTE, true),
		director.body_width(LOADER), director.body_width(LOADER, true),
	]
	director.free()
	for mirrored: bool in [false, true]:
		var layout := _with_footlights(_made(mirrored))
		var least := 1000
		for radius in radii:
			least = mini(least, HEAVIES.wide_ways_count(layout, radius))
		check(least >= 2, "§8яи %s: %d ways hold the widest heavy (want 2)" % [_label(mirrored), least])
	return true


## Between the things (the stage, the footlights, the parapets, the columns, the
## orchestra, the shaft) and the walls flush, a narrow way of 1.8-2.2 m or a way of 2.5 m.
func test_flush_a_narrow_way_or_a_full_way() -> bool:
	for mirrored: bool in [false, true]:
		var layout := _made(mirrored)
		for gap in GAPS.of(_bodies(layout), layout.size):
			var fine := gap < FLUSH or gap >= WAY - 0.001 or (gap >= NARROW.x - 0.001 and gap <= NARROW.y + 0.001)
			check(fine, "R-55 %s: a gap of %.2f m - flush, a narrow way of 1.8-2.2 or a way of 2.5" % [_label(mirrored), gap])
	return true


## tier4.md §1.1: the stage and the footlights along the north; two of the footlights'
## sections live, open floor before them; the orchestra before the rest and no pit; the boxes' parapets on both side
## walls in flat sections of 3 m that bear.
func test_the_stage_the_footlights_the_orchestra_and_the_boxes() -> bool:
	for mirrored: bool in [false, true]:
		var label := _label(mirrored)
		var layout := _made(mirrored)
		var half := layout.size * 0.5
		var stage := PalaceRooms.stage(layout)
		check(is_equal_approx(stage.position.y, -half.y) and stage.size.y >= 1.0 and stage.size.y <= 2.5, "%s: the stage a strip of 1-2.5 m at the far wall: %s" % [label, stage])
		check(layout.obstacles.has(stage), "%s: no fight on the stage (a body of the room)" % label)
		var lights := PalaceRooms.footlights_rect(layout)
		check(absf(lights.position.y - stage.end.y) < FLUSH and lights.size.x >= stage.size.x - 0.01, "%s: the footlights along the stage's edge: %s" % [label, lights])
		var live := PalaceRooms.footlights(layout)[3] as PackedInt32Array
		check_eq(live.size(), 2, "%s: two sections live" % label)
		# footlights.gd: sections of about 2 m counted from the west; a live one before
		# the open floor (a body knocked north reaches it), nothing in front of it.
		var sections := maxi(roundi(lights.size.x / FOOTLIGHTS.SECTION), 1)
		var each := lights.size.x / sections
		for index in live:
			var span := Vector2(lights.position.x + each * index, lights.position.x + each * (index + 1))
			var front := Rect2(span.x, lights.end.y, span.y - span.x, WAY)
			for thing in layout.obstacles:
				check(not thing.grow(-0.01).intersects(front), "%s: the live section %d (%s) not behind %s" % [label, index, span, thing])
		check(live.size() == 2 and live[0] + live[1] == sections - 1, "%s: the live two mirror each other: %s of %d" % [label, live, sections])
		check(layout.drops.is_empty(), "%s: no hole in its floor but the lift's: %s" % [label, layout.drops])
		var stands := 0
		for index in layout.obstacles.size():
			var thing := layout.obstacles[index]
			if String(layout.obstacle_kind(index)) in ["kit:palace_orchestra", "kit:palace_music_stands"]:
				stands += 1
				check(absf(thing.position.y - lights.end.y) < FLUSH and thing.position.x >= stage.position.x and thing.end.x <= stage.end.x, "%s: the orchestra before the footlights: %s" % [label, thing])
				check(not thing.intersects(layout.shaft.grow(NARROW.x)), "%s: a way between it and the lift: %s" % [label, thing])
		check(stands >= 3, "%s: the orchestra's places: %d" % [label, stands])
		var boxes := PalaceRooms.boxes(layout)
		var sides := {}
		for box: Dictionary in boxes:
			var rect: Rect2 = box["rect"]
			check(rect.size.y >= 3.0 - 0.01, "%s: a parapet's section of 3 m (a flat face): %s" % [label, rect])
			check(minf(rect.position.x + half.x, half.x - rect.end.x) < 0.01, "%s: flush with its wall" % label)
			sides[signf(rect.get_center().x)] = true
		check(sides.size() == 2 and boxes.size() >= 4, "%s: the boxes on both side walls: %d" % [label, boxes.size()])
		for index in layout.obstacles.size():
			if String(layout.obstacle_kind(index)) == "kit:palace_box_parapet":
				check_eq(layout.obstacle_break(index), RoomLayout.BREAK_BEARING, "%s: a parapet bears («отскок»)" % label)
	return true


## tier4.md §1.1: the open middle 16 x 10 - «Колокол» (10 x 10) and the piano (8 x 8) fit.
func test_the_open_middle_holds_the_bell_and_the_piano() -> bool:
	for mirrored: bool in [false, true]:
		var layout := _made(mirrored)
		var middle := PalaceRooms.middle(layout)
		check(middle.size.x >= 16.0 - 0.01 and middle.size.y >= 10.0 - 0.01, "§1.1: 16 x 10: %s" % middle.size)
		check(layout.bounds().encloses(middle), "inside the room")
		for rect in _bodies(layout):
			check(not rect.intersects(middle), "%s: the middle free of %s" % [_label(mirrored), rect])
		for floor_size: Vector2 in [BELL_FLOOR, PIANO_FLOOR]:
			check(middle.size.x >= floor_size.x and middle.size.y >= floor_size.y, "§1.0: %s fits" % floor_size)
		for role: StringName in [Roles.BELL, Roles.PIANO]:
			check(TierComposer.floor_open(layout, BELL_FLOOR if role == Roles.BELL else PIANO_FLOOR), "PalaceForce lets %s in" % role)
	return true


## tier4.md §1.0 «Где падает»: three chandeliers over the middle; a falling one's spot
## 2 m off every wall, thing and pit; the third held - after one lies, 2 m are no more.
func test_three_chandeliers_two_fall_by_the_2_m_rule() -> bool:
	for mirrored: bool in [false, true]:
		var label := _label(mirrored)
		var layout := _with_footlights(_made(mirrored))
		var spots := PalaceRooms.chandeliers(layout)
		check_eq(spots.size(), 3, "%s: three chandeliers" % label)
		var middle := PalaceRooms.middle(layout)
		var falling: Array[Vector2] = []
		var held: Array[Vector2] = []
		for spot: Dictionary in spots:
			var at: Vector2 = spot["at"]
			check(middle.has_point(at), "%s: over the middle: %s" % [label, at])
			if bool(spot["falls"]):
				check(layout.is_free(at, FREE_ROUND), "%s: 2 m free round the spot at %s" % [label, at])
				falling.append(at)
			else:
				held.append(at)
		check(falling.size() == 2 and held.size() == 1, "%s: two fall, one only lights" % label)
		# Once one lies (its square a block of the layout), the third has no 2 m.
		for at in held:
			var after := layout.duplicate() as RoomLayout
			after.blocks = layout.blocks.duplicate()
			after.blocks.append(Rect2(falling[0] - Vector2(1.25, 1.25), Vector2(2.5, 2.5)))
			check(not after.is_free(at, FREE_ROUND), "%s: the third held by the fallen one" % label)
			# ... while the other falling one keeps its 2 m (they stand apart).
			check(after.is_free(falling[1], FREE_ROUND), "%s: the second falls after the first" % label)
	return true


## The room as built (Arena): the footlights and the chandeliers set; the fight's falls -
## exactly two come down, the third only lights.
func test_built_two_come_down_and_the_third_lights() -> bool:
	Tuning.add_modifier(SOURCE, &"t4/chandelier_first", Tuning.Op.SET, 0.2)
	Tuning.add_modifier(SOURCE, &"t4/chandelier_gap", Tuning.Op.SET, 0.3)
	Tuning.add_modifier(SOURCE, &"t4/chandelier_warn", Tuning.Op.SET, 0.05)
	var layout := _made(false)
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	var player := PLAYER_SCENE.instantiate() as Player
	player.position = Vector3(layout.player_spawn.x, 0.0, layout.player_spawn.y)
	add_node(player)
	await physics_frames(2)
	var lights := _arena.find_children("Footlights*", "", true, false)
	check_eq(lights.size(), 1, "the footlights set")
	if lights.size() == 1:
		check_eq((lights[0] as FOOTLIGHTS).live_sections(), PalaceRooms.footlights(layout)[3], "the two live sections the layout says")
		check(layout.blocks.has(PalaceRooms.footlights_rect(layout)), "the footlights a block of the room where the layout says")
	var chandeliers: Array[Node] = tree.get_nodes_in_group(CHANDELIER.GROUP)
	check_eq(chandeliers.size(), 3, "three chandeliers")
	for node in chandeliers:
		(node as CHANDELIER).begin()
	await seconds(2.0)
	var down := 0
	var hanging := 0
	for node in chandeliers:
		var state: int = node.get(&"state")
		if state == CHANDELIER.State.HANGING:
			hanging += 1
			var centre: Vector2 = node.get(&"centre")
			check(is_equal_approx(centre.x, 0.0), "the middle one hangs: %s" % centre)
		else:
			down += 1
	check_eq(down, 2, "two came down")
	check_eq(hanging, 1, "the third only lights")
	return true


## Places to push into (tier4.md §0: two at least): the live footlights, the fallen
## chandeliers.
func test_two_places_to_push_into_at_least() -> bool:
	var layout := _made(false)
	var places := (PalaceRooms.footlights(layout)[3] as PackedInt32Array).size()
	for spot: Dictionary in PalaceRooms.chandeliers(layout):
		if bool(spot["falls"]):
			places += 1
	check(places >= 2, "§0: %d places to push into" % places)
	check((PalaceRooms.footlights(layout)[3] as PackedInt32Array).size() >= 1, "the footlights from the start")
	return true


## The holographic hall beyond the floor's edge, its seats within budget.
func test_the_holographic_hall_within_budget() -> bool:
	for mirrored: bool in [false, true]:
		var layout := _made(mirrored)
		var seats := 0
		var blocks := PalaceRooms.audience(layout)
		var boxes := PalaceRooms.boxes(layout)
		check_eq(blocks.size(), boxes.size(), "a block of spectators a box")
		for block: Dictionary in blocks:
			var at: Vector2 = block["at"]
			var facing: Vector2 = block["facing"]
			check(facing.dot(-at) > 0.0, "facing the room")
			var box: Dictionary = boxes[blocks.find(block)]
			var room: Rect2 = box["room"]
			for seat: Vector3 in block["seats"]:
				var stood := Transform3D(Basis(Vector3.UP, atan2(facing.x, facing.y)), Vector3(at.x, 0.0, at.y)) * seat
				var spot := Vector2(stood.x, stood.z)
				check(room.grow(-CHAIR_HALF).has_point(spot), "§1.0: a chair inside its box beyond the floor's edge: %s in %s" % [spot, room])
				check(not layout.bounds().has_point(spot), "off the floor: %s" % spot)
				seats += 1
		check(seats > 0 and seats <= AUDIENCE_MOST, "§1.0: %d seats, no more than %d" % [seats, AUDIENCE_MOST])
		var curtain := PalaceRooms.curtain(layout)
		check(is_equal_approx(curtain[0].y, -layout.size.y * 0.5) and curtain[1].x > curtain[0].x, "the curtain on the far wall over the stage")
	return true


## §8г.21: nothing of another place in it, plain and mirrored.
func test_it_keeps_to_its_passport() -> bool:
	for mirrored: bool in [false, true]:
		var found := PASSPORTS.strangers(_made(mirrored), PalaceRooms.PASSPORT)
		check(found.is_empty(), "§8г.21 %s: nothing of another place: %s" % [_label(mirrored), ", ".join(found)])
	return true
