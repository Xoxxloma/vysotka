## Acceptance, rules 8к (task 16, D-053; tasks/16_shelter.md): the shelter - the basement
## made the crew's den. What it changes of §8з and §8и; the rest of those stands
## (test_qa_basement15, test_qa_trio15).
## 3: wider - about 14 x 10 m; every corner someone's place, the middle not empty: the
##    engineer's bench in a corner, the teacher's desk and cabinet (at the right wall) in
##    another, the half car at the north wall with the seats before it; the power cables
##    on the floor from the car to the bench and the teacher's cabinet, through the
##    middle; the way out a heavy door in the north wall.
## 5: out by E only: by the door (~1.6 m) the hint «E — выйти», from afar none; walking
##    into it lets nobody out; E by it - the tier's room 1.
## 6: the three without an outline - neither black nor ochre, far, near or talking; each
##    in a warm light of his own (~2700 K, not the signal's amber) from a lamp seen in the
##    frame: the teacher's desk lamp, the engineer's work lamp over his bench, the doctor's
##    lamp over the seats. The green at the desk is gone, the cold lamp on the right wall
##    stays (the lead, ea745d4; test_qa_basement15).
## 7: the hero calm in the shelter - his own walk and stance (Mixamo, the lead's picks in
##    assets/characters/hero/anims/mixamo/README.md «Герой в убежище»), the walk's speed
##    hero/shelter_speed, the feet not sliding; no teal spot under him. In room 1 the
##    fight's clips, speed and spot as before. R-84: no fight in the shelter - the punch,
##    the strong strike, the dash and the drum's keys do nothing; walking, E and Esc work.
## 8: no game HUD in the shelter: no health, dash, drum, psychosis or controls hint; the
##    room's line «Убежище». In a talk with the engineer or the doctor the drum and the
##    psychosis scale show, after it hide again; with the teacher nothing (the lead's
##    yes to QA's reading); the health stays hidden in every talk. Room 1 as before.
## 10 (the author, 5 December; the lead's fa232e5 dropped the car's tyres - the car comes
##    anew): the hero without his outline in the shelter - no teal on his body, no ink
##    line round it (the lead to game-developer: «как у союзников», §8к.6), his key not
##    darker than theirs; in room 1 his outline as before. The teacher's cabinet a big
##    bookcase by his desk (touching it or within 0.3 m), not north of his board,
##    bigger than it was, facing the room and the game's camera.
##
## The code, as its authors named it (their letters, 4 December): game-developer2's room
## and door (the hint «E — выйти» in the code; the door's kind Door.KIND_NEXT before E,
## shut, get_entry_point() its way out; one BasementTalk hint at a time) and HUD
## («Убежище»; GameHud's corners Resources, Drum, ControlsHint hidden); game-developer's
## lamps (knob light/ally_lamp; AllyFigure.lamp(), a Light3D "Pool" on the floor and
## "Glow" on the figures), the calm hero (Player.calm: no dash, no weapon, the spot
## hidden) and his clips (knob hero/shelter_speed). Each part PENDING until its marker.
extends "res://tests/qa/qa_base.gd"

const COLORS := preload("res://tests/qa/test_qa_colors.gd")
const TRIO := preload("res://tests/qa/test_qa_trio15.gd")
const BASEMENT := &"basement"
const IN := {&"run/basement": 1.0, &"run/structure": 1.0, &"creep/damage": 0.0, &"wave/spawn_telegraph": 0.0}
## The markers of the parts.
const ROOM := "E — выйти"
const TITLE := "Убежище"
const LAMP_KEY := "light/ally_lamp"
const CALM := "var calm"
const SPEED_KEY := "hero/shelter_speed"
## §8к.9: game-developer2's dense zones (his marker).
const ZONES := "basement_archive"
## §8к.9: the ways to the door and to the three's talk points, and a gap that is no trap.
const PASSAGE := 1.6
const FLUSH := 0.5
## The doctor's zone the author keeps as it is (§8к.9): its own pairs not measured.
const DOCTORS: Array[String] = ["kit:basement_clinic", "kit:basement_seat", "kit:basement_trolley"]
const WHO: Array[StringName] = [&"teacher", &"engineer", &"doctor"]
## §8к.5 (as §8и.3): the door's reach.
const REACH := 1.6
## The hero's clips in the shelter: the lead's picks (README «Герой в убежище»).
const CALM_WALKS: Array[String] = ["walk_calm", "walk_unarmed", "walk_sad"]
## §8к.10: the markers - game-developer's HeroLook.is_outlined() (his letter, 5 December),
## game-developer2's cabinet by the desk in the shelter's code.
const OUTLINE_OFF := "func is_outlined"
const BOOKCASE := "§8к.10"
## §8л.4-5: game-developer2's screens of the three (their marker): no drum and psychosis in
## a talk.
const PERK_SCREEN := "res://ui/perk_shop_screen.gd"
const SCREENS_8L := "§8л.5"
## §8к.10: the cabinet as it was drawn (1e5ddb4, QA's probe): 1.28 m wide, 2.1 m high,
## 0.54 m deep. «Крупнее ... в рост человека с запасом и шире прежнего» - my reading: no
## lower than it was and 2 m at least, a tenth wider at least.
const CABINET_WAS := Vector3(1.28, 2.1, 0.54)
const WIDER := 1.1
const TALLER_THAN_A_MAN := 2.0
## The lead: touching the teacher's desk or within 0.3 m of it.
const BY_THE_DESK := 0.3
## Its front to the game's camera: within 75 degrees.
const FACING_CAMERA := 0.26
## §8к.10 (the author, 5 December: «минимум вдвое» faster; the lead's d8b5c42): the hero's
## shelter walk at least 1.75 m/s on a brisk Mixamo walk - Male Hurried Walk or Walking
## Forwards (game-developer picks; the jog no: a walk, no fight stance) - at its own pace:
## my reading, its clip played 0.8-1.25 of its speed (the calm walk at 1.75 was x2), the
## lead's yes (5 December: a faster knob is another clip, not a wider window). The move's
## name is its file's (MIXAMO_FILES; the lead's longer strides walk_hurried_long and
## walk_hurried_long_quick too), its clip «mixamo/<move>»: the marker and the clip at once.
## §8яд.6 (e4c2e97): the new shelter clip, Mixamo «Jog Forward» (game-developer-3) - jog_forward.
const BRISK_WALKS: Array[String] = ["walk_hurried", "walk_forward", "jog_forward"]
const SHELTER_SPEED_LEAST := 1.75
## §8яд.6 (e4c2e97, it was §8к.10's 0.8-1.25): the clip at the shelter's speed x0.8-1.4 - its own
## natural pace (x0.52 slow motion and x1.72 fuss the bad ends).
const CLIP_PACE := Vector2(0.8, 1.4)
## The shelter clips with a flight (both feet off the floor a moment): their slide by the planted foot.
const FLIGHT_GAITS: Array[String] = ["jog"]
## §8яд.6 (hero/shelter_speed 2.6): over HeroLook.CALM_WALK_MAX_RATE the shelter plays the run
## slowed (game-developer2) - its pace x0.5-1.0.
const CALM_RUN_MARK := "CALM_WALK_MAX_RATE"
const RUN_PACE := Vector2(0.5, 1.0)
## §8к.9-10 (the author: «зону врача не трогать»): her place as accepted on 9dc5327 - the
## car's seat with the drip, the cart with the monitor and the rack; she by her seat, her
## talk point. Kept within 0.1 m.
const DOCTORS_KITS := {"kit:basement_seat": Vector2(-0.6, -0.95), "kit:basement_trolley": Vector2(1.6, -1.05)}
const DOCTOR_AT := Vector2(-2.2, -0.85)
const DOCTOR_TALK := Vector2(-1.9, 0.15)
const KEPT := 0.1
## game-developer names the stance from idle_breathing.fbx «idle_calm».
const CALM_STANDS: Array[String] = ["idle_breathing", "idle_weight_shift", "idle_look_around", "idle_calm"]
## The planted foot's way against the body's while walking: above this the feet slide.
## QA's probe on the hero's walk at 2.1 m/s: 0.18 as it is, 0.30 with the clip 43 % too
## fast, 0.39 with it 40 % too slow (docs/qa/acceptance.md, §8к). By the stiller foot
## (5 December, _slide): the calm walk 0.14 as it is, 0.40 at x1.43, 0.42 at x0.60;
## walk_hurried_long_quick at 1.75 (x1.16) 0.13.
const SLIDE_MOST := 0.25
## The kits by what they are: the basement's own names or §8к.4's ready and new ones.
const KITS := {
	"car": ["basement_clinic", "van_half", "van_clinic"],
	"seat": ["basement_seat", "car_seat_bench"],
	"bench": ["basement_bench", "aug_workbench"],
	"desk": ["basement_desk", "teacher_desk"],
	"cabinet": ["basement_cabinet", "teacher_cabinet"],
}


# --- reading the room ---------------------------------------------------------------------

func _in_basement() -> bool:
	return bool(director.call(&"in_basement"))


## The floor rect of the first kit of KITS[what] the room has; null when none.
static func _rect_of(layout: RoomLayout, what: String) -> Variant:
	for name: String in KITS.get(what, [what]):
		for i in layout.obstacles.size():
			if String(layout.obstacle_kind(i)) == "kit:" + name:
				return layout.obstacles[i]
	return null


## The first drawn thing of a kit (KitItem) showing `prop` in the room; null when none.
func _drawn(prop: String) -> Node3D:
	for node in main.find_children("*", "", true, false):
		if node is KitItem and String(node.get(&"prop")) == prop and (node as Node3D).is_visible_in_tree():
			return node
	return null


## The box of a drawn thing's meshes in its own frame (its front +Z, as KitItem has it).
static func _drawn_box(item: Node3D) -> AABB:
	var into := item.global_transform.affine_inverse()
	var box := AABB()
	var first := true
	for node in item.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null or not mesh.is_visible_in_tree():
			continue
		var part := (into * mesh.global_transform) * mesh.get_aabb()
		box = part if first else box.merge(part)
		first = false
	return box


## Where a drawn thing stands on the floor (room space): its box's four corners.
func _footprint(item: Node3D) -> PackedVector2Array:
	var out := PackedVector2Array()
	if item == null:
		return out
	var box := _drawn_box(item)
	for corner: Vector3 in [Vector3(0.0, 0.0, 0.0), Vector3(1.0, 0.0, 0.0), Vector3(1.0, 0.0, 1.0), Vector3(0.0, 0.0, 1.0)]:
		out.append(_flat_local(item.global_transform * (box.position + box.size * corner)))
	return out


## The rect round a drawn thing's footprint; null without it.
func _print_rect(item: Node3D) -> Variant:
	var corners := _footprint(item)
	if corners.is_empty():
		return null
	var rect := Rect2(corners[0], Vector2.ZERO)
	for corner in corners:
		rect = rect.expand(corner)
	return rect


static func _middle(corners: PackedVector2Array) -> Vector2:
	var sum := Vector2.ZERO
	for corner in corners:
		sum += corner
	return sum / maxf(corners.size(), 1.0)


## How far apart two footprints are (0 when they touch or overlap).
static func _apart(a: PackedVector2Array, b: PackedVector2Array) -> float:
	if a.is_empty() or b.is_empty():
		return INF
	if not Geometry2D.intersect_polygons(a, b).is_empty():
		return 0.0
	var best := INF
	for pair: Array in [[a, b], [b, a]]:
		var points: PackedVector2Array = pair[0]
		var edges: PackedVector2Array = pair[1]
		for point in points:
			for i in edges.size():
				var near := Geometry2D.get_closest_point_to_segment(point, edges[i], edges[(i + 1) % edges.size()])
				best = minf(best, point.distance_to(near))
	return best


## How far `point` is from `rect` (0 inside it).
static func _off_rect(point: Vector2, rect: Rect2) -> float:
	var nearest := Vector2(clampf(point.x, rect.position.x, rect.end.x), clampf(point.y, rect.position.y, rect.end.y))
	return point.distance_to(nearest)


## The points of the room's floor cables (room space).
static func _cable_points(layout: RoomLayout) -> PackedVector2Array:
	var out := PackedVector2Array()
	for item: Dictionary in layout.decor:
		if String(item.get("kind", "")) == "floor_cable":
			var points: PackedVector2Array = item.get("points", PackedVector2Array())
			# The spans between the points too, at 0.25 m.
			for i in points.size():
				out.append(points[i])
				if i + 1 < points.size():
					var steps := ceili(points[i].distance_to(points[i + 1]) / 0.25)
					for k in range(1, steps):
						out.append(points[i].lerp(points[i + 1], float(k) / steps))
	return out


static func _nearest_to_rect(points: PackedVector2Array, rect: Variant) -> float:
	if not rect is Rect2:
		return INF
	var best := INF
	for point in points:
		best = minf(best, _off_rect(point, rect))
	return best


func _flat_local(point: Vector3) -> Vector2:
	var local := arena.to_local(point)
	return Vector2(local.x, local.z)


func _world(local: Vector2) -> Vector3:
	return arena.to_global(Vector3(local.x, 0.0, local.y))


## The three's places by who.
func _places() -> Dictionary:
	var out := {}
	for group: StringName in TRIO.PLACE_GROUPS:
		for node in tree.get_nodes_in_group(group):
			if main.is_ancestor_of(node) and node.get(&"who") != null and not out.has(StringName(node.get(&"who"))):
				out[StringName(node.get(&"who"))] = node
		if not out.is_empty():
			return out
	return out


## The basement's door up: shut till E (§8к.5), its kind set all the same.
func _door() -> Door:
	for door in arena.get_doors():
		if door.kind == Door.KIND_NEXT:
			return door
	return null


## The visible Label3D texts beginning with `head` (all when empty).
func _labels(head: String) -> Array[Label3D]:
	var out: Array[Label3D] = []
	for node in main.find_children("*", "Label3D", true, false):
		var label := node as Label3D
		if label.is_visible_in_tree() and not label.text.strip_edges().is_empty() and label.text.begins_with(head):
			out.append(label)
	return out


## The hero on open floor at about `at` (room space): where he stands.
func _put(at: Vector2) -> Vector3:
	var open: Vector2 = arena.nav.nearest_open(at)
	place_player(_world(open))
	await physics_frames(5)
	return player.global_position


func _snap() -> void:
	await physics_frames(2)
	var rig: Variant = main.get(&"camera_rig")
	if rig is Object and (rig as Object).has_method(&"snap_to_target"):
		(rig as Object).call(&"snap_to_target")
	await physics_frames(2)


## A spot of open floor (world) 3 m or more from the three and 4 m or more from the
## door's way out, the nearest the middle; Vector3.INF when none.
func _far_spot() -> Vector3:
	return _open_spot(3.0, 4.0)


## A spot of open floor (world) `from_three` m or more from the three and `from_door` m
## or more from the door's way out, the nearest the middle; Vector3.INF when none.
func _open_spot(from_three: float, from_door: float) -> Vector3:
	var half: Vector2 = arena.layout.size * 0.5
	var door := _door()
	var best := Vector3.INF
	for x in range(int(-half.x), int(half.x) + 1):
		for z in range(int(-half.y), int(half.y) + 1):
			var want := Vector2(x, z)
			var open: Vector2 = arena.nav.nearest_open(want)
			if open.distance_to(want) > 0.5:
				continue
			var point := _world(open)
			var fits := door == null or flat_distance(point, door.get_entry_point()) >= from_door
			for place: Node in _places().values():
				if flat_distance(point, TRIO._figure(place).global_position) < from_three:
					fits = false
			if fits and (best == Vector3.INF or open.length() < _flat_local(best).length()):
				best = point
	return best


## E by the door - true when the tier's room 1 came within 3 s. Till game-developer2's
## door (ROOM in the code) through the open doorway, as before §8к.
func _out_by_door() -> bool:
	if not code_holds(ROOM):
		return await walk_through(Door.KIND_NEXT)
	var door := _door()
	if door == null:
		return false
	place_player(door.get_entry_point() + door.global_basis.z * 0.8)
	await physics_frames(3)
	await tap(&"interact")
	var until := clock.now + 3.0
	while _in_basement() and clock.now < until:
		await physics_frames(1)
	await physics_frames(3)
	return not _in_basement() and int(director.run.room) == 1


# --- 3: the room ---------------------------------------------------------------------------

## 3: about 14 x 10 m (13-15 x 9-11); one door, in the north wall; the half car at the north
## wall (its rect within 1 m of it), the seats before it (south); the teacher's cabinet at
## the right wall; every corner someone's - a thing within 2 m of each corner, the
## engineer's bench within 3 m of one, the teacher's desk or cabinet within 3 m of
## another; the middle not empty - a thing or a cable within 2 m of it; the cables from
## the car to the bench and the cabinet (my reading of «тянутся ... к верстаку, шкафу
## учителя»: a cable within 1 m of each; the heater waits for its model).
func test_the_shelter_wider_every_corner_someones() -> bool:
	if not awaits_text(ROOM, "rules 8k.3: the wider shelter (game-developer2's room and door)"):
		return true
	await start_main(16101, IN)
	await physics_frames(5)
	check(_in_basement(), "control: the run opens in the shelter")
	var layout: RoomLayout = arena.layout
	var half := layout.size * 0.5
	check(layout.size.x >= 13.0 and layout.size.x <= 15.0 and layout.size.y >= 9.0 and layout.size.y <= 11.0, "§8к.3 about 14 x 10 m: %s" % layout.size)
	check_eq(layout.doors.size(), 1, "§8к.3 one way out")
	for door: Vector2 in layout.doors:
		check(layout.inward_normal(door).is_equal_approx(Vector2(0.0, 1.0)), "§8к.3 the door in the north wall: %s" % door)
	var car: Variant = _rect_of(layout, "car")
	var seat: Variant = _rect_of(layout, "seat")
	var bench: Variant = _rect_of(layout, "bench")
	var desk: Variant = _rect_of(layout, "desk")
	var cabinet: Variant = _rect_of(layout, "cabinet")
	if not cabinet is Rect2:
		# §8к.10: the bookcase may stand in the desk's kit - its drawn print then.
		cabinet = _print_rect(_drawn("teacher_cabinet"))
	check(car is Rect2 and (car as Rect2).position.y <= -half.y + 1.0, "§8к.3 the half car at the north wall: %s" % [car])
	check(seat is Rect2 and car is Rect2 and (seat as Rect2).get_center().y > (car as Rect2).get_center().y, "§8к.3 the seats before the car: %s, the car %s" % [seat, car])
	check(cabinet is Rect2 and (cabinet as Rect2).end.x >= half.x - 1.0, "§8к.3 the teacher's cabinet at the right wall: %s" % [cabinet])
	# The corners.
	var corners: Array[Vector2] = [Vector2(-half.x, -half.y), Vector2(half.x, -half.y), Vector2(-half.x, half.y), Vector2(half.x, half.y)]
	for corner in corners:
		var nearest := INF
		for rect: Rect2 in layout.obstacles:
			nearest = minf(nearest, _off_rect(corner, rect))
		check(nearest <= 2.0, "§8к.3 the corner %s someone's place: the nearest thing %.1f m off" % [corner, nearest])
	var bench_corner := -1
	var teacher_corner := -1
	for i in corners.size():
		if bench is Rect2 and _off_rect(corners[i], bench) <= 3.0 and bench_corner < 0:
			bench_corner = i
	for i in corners.size():
		if i == bench_corner:
			continue
		for rect: Variant in [desk, cabinet]:
			if rect is Rect2 and _off_rect(corners[i], rect) <= 3.0 and teacher_corner < 0:
				teacher_corner = i
	check(bench_corner >= 0, "§8к.3 the engineer's corner: his bench %s" % [bench])
	check(teacher_corner >= 0, "§8к.3 the teacher's corner (another): his desk %s, his cabinet %s" % [desk, cabinet])
	# The middle and the cables.
	var cables := _cable_points(layout)
	var middle := INF
	for rect: Rect2 in layout.obstacles:
		middle = minf(middle, _off_rect(Vector2.ZERO, rect))
	for point in cables:
		middle = minf(middle, point.length())
	check(middle <= 2.0, "§8к.3 the middle not empty: the nearest thing or cable %.1f m off" % middle)
	check(not cables.is_empty(), "§8к.3 power cables on the floor")
	check(_nearest_to_rect(cables, car) <= 1.0, "§8к.3 the cables from the car's batteries: %.1f m off it" % _nearest_to_rect(cables, car))
	check(_nearest_to_rect(cables, bench) <= 1.0, "§8к.3 a cable to the bench: %.1f m off it" % _nearest_to_rect(cables, bench))
	check(_nearest_to_rect(cables, cabinet) <= 1.0, "§8к.3 a cable to the teacher's cabinet: %.1f m off it" % _nearest_to_rect(cables, cabinet))
	await finish()
	return true


# --- 9: the zones dense, the ways kept ---------------------------------------------------------

static func _gap(a: Rect2, b: Rect2) -> float:
	var dx := maxf(0.0, maxf(a.position.x - b.end.x, b.position.x - a.end.x))
	var dy := maxf(0.0, maxf(a.position.y - b.end.y, b.position.y - a.end.y))
	return sqrt(dx * dx + dy * dy)


## Whether the floor between `a` and `b` (their nearest points) lies in a third body:
## nothing walks into that gap (as test_qa_assemblyroom13).
static func _shielded(a: Rect2, b: Rect2, bodies: Array[Rect2]) -> bool:
	var pa := Vector2(clampf(b.get_center().x, a.position.x, a.end.x), clampf(b.get_center().y, a.position.y, a.end.y))
	var pb := Vector2(clampf(pa.x, b.position.x, b.end.x), clampf(pa.y, b.position.y, b.end.y))
	pa = Vector2(clampf(pb.x, a.position.x, a.end.x), clampf(pb.y, a.position.y, a.end.y))
	for i in range(1, 8):
		var point := pa.lerp(pb, float(i) / 8.0)
		for body in bodies:
			if body.is_equal_approx(a) or body.is_equal_approx(b):
				continue
			if body.grow(0.01).has_point(point):
				return true
	return false


## The floor the hero reaches from `start` (room space), on a 0.1 m grid: a body of
## BODY m round free of the room's things and walls, cell to cell. The room's nav grid
## (0.5 m) lets him through a 0.1 m slit at a wall.
const BODY := 0.4
const STEP := 0.1
var _reach := PackedByteArray()
var _reach_size := Vector2i.ZERO


func _reach_from(layout: RoomLayout, start: Vector2) -> void:
	var half := layout.size * 0.5
	_reach_size = Vector2i(ceili(layout.size.x / STEP) + 1, ceili(layout.size.y / STEP) + 1)
	var free := PackedByteArray()
	free.resize(_reach_size.x * _reach_size.y)
	for y in _reach_size.y:
		for x in _reach_size.x:
			var point := Vector2(-half.x + x * STEP, -half.y + y * STEP)
			var ok := point.x >= -half.x + BODY and point.x <= half.x - BODY and point.y >= -half.y + BODY and point.y <= half.y - BODY
			if ok:
				for rect: Rect2 in layout.obstacles:
					if _off_rect(point, rect) < BODY:
						ok = false
						break
			free[y * _reach_size.x + x] = 1 if ok else 0
	_reach = PackedByteArray()
	_reach.resize(free.size())
	var first := Vector2i(roundi((start.x + half.x) / STEP), roundi((start.y + half.y) / STEP))
	var queue: Array[Vector2i] = [first]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		if cell.x < 0 or cell.y < 0 or cell.x >= _reach_size.x or cell.y >= _reach_size.y:
			continue
		var i := cell.y * _reach_size.x + cell.x
		if _reach[i] == 1 or free[i] == 0:
			continue
		_reach[i] = 1
		queue.append_array([cell + Vector2i.RIGHT, cell + Vector2i.LEFT, cell + Vector2i.DOWN, cell + Vector2i.UP])


## Whether the hero gets into the floor between `a` and `b` (their nearest points): a
## reached cell within half the gap and 0.5 m of its middle. A pocket shut all round is
## no trap.
func _walks_into(layout: RoomLayout, a: Rect2, b: Rect2) -> bool:
	var pa := Vector2(clampf(b.get_center().x, a.position.x, a.end.x), clampf(b.get_center().y, a.position.y, a.end.y))
	var pb := Vector2(clampf(pa.x, b.position.x, b.end.x), clampf(pa.y, b.position.y, b.end.y))
	pa = Vector2(clampf(pb.x, a.position.x, a.end.x), clampf(pb.y, a.position.y, a.end.y))
	var middle := (pa + pb) * 0.5
	var near := pa.distance_to(pb) * 0.5 + 0.5
	var half := layout.size * 0.5
	for y in range(floori((middle.y - near + half.y) / STEP), ceili((middle.y + near + half.y) / STEP) + 1):
		for x in range(floori((middle.x - near + half.x) / STEP), ceili((middle.x + near + half.x) / STEP) + 1):
			if x < 0 or y < 0 or x >= _reach_size.x or y >= _reach_size.y:
				continue
			if _reach[y * _reach_size.x + x] == 1 and Vector2(-half.x + x * STEP, -half.y + y * STEP).distance_to(middle) <= near:
				return true
	return false


## 9: the ways - 1.6 m wide from where the hero comes in to the door's way out and to
## each of the three's talk points (ending within 1 m of it: the last step may be
## narrower); no trap - between a thing and the wall it stands by, and between two
## things, flush (under 0.5 m) or a way (1.6 m or more), unless the floor between lies in
## a third thing - a seated one's place (his figure and chair, game-developer2: the
## teacher sits between his board and desk) is one - or the hero cannot walk into it (a
## pocket shut all round: QA's dry run, 4 December); the doctor's zone's own pairs not
## measured (the author keeps it).
func test_the_zones_dense_the_ways_kept() -> bool:
	if not awaits_text(ZONES, "rules 8k.9: the shelter's dense zones (game-developer2's assemblies)"):
		return true
	await start_main(16108, IN)
	await physics_frames(10)
	var layout: RoomLayout = arena.layout
	var half := layout.size * 0.5
	var start := player.global_position
	var wide: RoomNav = arena.nav.with_radius(PASSAGE * 0.5)
	var goals := {}
	var door := _door()
	if door != null:
		# Before it: its way out lies in the wall itself.
		var inward := Vector3(door.global_basis.z.x, 0.0, door.global_basis.z.z).normalized()
		goals["the door"] = door.get_entry_point() + inward * 1.0
	for who: StringName in _places():
		goals["the %s's talk point" % who] = TRIO._ask(_places()[who], &"talk_from")
	check(goals.size() == 4, "control: the door and three talk points: %s" % [goals.keys()])
	for name: String in goals:
		var goal: Vector3 = goals[name]
		var path: PackedVector3Array = wide.find_path(start, goal)
		var end := path[path.size() - 1] if not path.is_empty() else Vector3.INF
		check(not path.is_empty() and flat_distance(end, goal) <= 1.0, "§8к.9 a way 1.6 m wide to %s: %s" % [name, "none" if path.is_empty() else "ends %.2f m off" % flat_distance(end, goal)])
	# The gaps; the seated ones' places fill theirs; a pocket he never gets into is none.
	_reach_from(layout, _flat_local(start))
	var bodies: Array[Rect2] = []
	bodies.append_array(layout.obstacles)
	for place: Node in _places().values():
		var seat: Variant = TRIO._ask(place, &"seat")
		if not seat is Node3D:
			continue
		var at := _flat_local(TRIO._figure(place).global_position)
		var spot := Rect2(at - Vector2(0.35, 0.35), Vector2(0.7, 0.7))
		for node in [seat] + (seat as Node).find_children("*", "MeshInstance3D", true, false):
			if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
				var box := (node as MeshInstance3D).global_transform * (node as MeshInstance3D).get_aabb()
				var a := _flat_local(box.position)
				var b := _flat_local(box.end)
				spot = spot.merge(Rect2(Vector2(minf(a.x, b.x), minf(a.y, b.y)), (b - a).abs()))
		bodies.append(spot)
	var measured := 0
	for i in layout.obstacles.size():
		var r := layout.obstacles[i]
		var kind := String(layout.obstacle_kind(i))
		# To the walls it stands by (the side its nearest).
		var sides := {"west": r.position.x + half.x, "east": half.x - r.end.x, "north": r.position.y + half.y, "south": half.y - r.end.y}
		for side: String in sides:
			var d: float = sides[side]
			if d >= PASSAGE or d < FLUSH:
				continue
			var wall := r
			match side:
				"west": wall = Rect2(-half.x - 0.1, r.position.y, 0.1, r.size.y)
				"east": wall = Rect2(half.x, r.position.y, 0.1, r.size.y)
				"north": wall = Rect2(r.position.x, -half.y - 0.1, r.size.x, 0.1)
				"south": wall = Rect2(r.position.x, half.y, r.size.x, 0.1)
			if _shielded(r, wall, bodies) or not _walks_into(layout, r, wall):
				continue
			measured += 1
			check(false, "§8к.9 no trap by the %s wall: %s at %s, %.2f m from it" % [side, kind, r, d])
		for j in range(i + 1, layout.obstacles.size()):
			var other := layout.obstacles[j]
			if DOCTORS.has(kind) and DOCTORS.has(String(layout.obstacle_kind(j))):
				continue
			var g := _gap(r, other)
			measured += 1
			if g < FLUSH or g >= PASSAGE or _shielded(r, other, bodies) or not _walks_into(layout, r, other):
				continue
			check(false, "§8к.9 no trap between %s at %s and %s at %s: %.2f m" % [kind, r, layout.obstacle_kind(j), other, g])
	check(measured >= 20, "control: the gaps measured: %d" % measured)
	await finish()
	return true


# --- 5: the door ---------------------------------------------------------------------------

## 5: from afar no «E — выйти»; within its reach (1.4 m of the way out) the hint, alone,
## by the door; past ~1.6 m (at 2 m) none; walking into the door for 2 s lets nobody out
## (still the shelter, no door taken, not past the doorway); E away from it does
## nothing; E by it - the tier's room 1.
func test_the_heavy_door_lets_out_by_E_only() -> bool:
	if not awaits_text(ROOM, "rules 8k.5: the heavy door (game-developer2's door)"):
		return true
	await start_main(16102, IN)
	await physics_frames(5)
	var door := _door()
	check(door != null, "§8к.5 the door up (kind next)")
	if door == null:
		await finish()
		return true
	var out := door.get_entry_point()
	var inward := door.global_basis.z
	inward = Vector3(inward.x, 0.0, inward.z).normalized()
	# From afar.
	var far := _far_spot()
	check(far != Vector3.INF, "control: open floor far from the door and the three")
	place_player(far)
	await physics_frames(5)
	check(_labels(ROOM).is_empty(), "§8к.5 no «E — выйти» from afar (%.1f m)" % flat_distance(player.global_position, out))
	# Within reach and past it.
	place_player(out + inward * 1.4)
	await physics_frames(5)
	var hints := _labels(ROOM)
	check(hints.size() == 1, "§8к.5 «E — выйти» by the door (%.1f m): %d shown" % [flat_distance(player.global_position, out), hints.size()])
	for hint in hints:
		check(flat_distance(hint.global_position, door.global_position) <= 2.0, "§8к.5 the hint at the door: %.1f m off" % flat_distance(hint.global_position, door.global_position))
	check(_labels("E — ").size() == 1, "§8к.5 one hint at a time: %s" % [_labels("E — ").map(func(l: Label3D) -> String: return l.text)])
	place_player(out + inward * 2.0)
	await physics_frames(5)
	check(_labels(ROOM).is_empty(), "§8к.5 no hint past its reach (%.1f m)" % flat_distance(player.global_position, out))
	# Walking into it: nobody out.
	place_player(out + inward * 1.5)
	await physics_frames(2)
	var taken := doors_taken.size()
	var action := move_action(-inward)
	hold(action)
	await game_seconds(2.0)
	release(action)
	await physics_frames(5)
	check(_in_basement() and doors_taken.size() == taken and int(director.run.room) == 0, "§8к.5 walking into the door lets nobody out: in the shelter %s, doors taken %d" % [_in_basement(), doors_taken.size() - taken])
	check((player.global_position - out).dot(inward) > -0.3, "§8к.5 not past the doorway: %.2f m beyond the way out" % -(player.global_position - out).dot(inward))
	# E away from it.
	place_player(far)
	await physics_frames(5)
	await tap(&"interact")
	await game_seconds(1.0)
	check(_in_basement() and director.call(&"talking_ally") == null, "§8к.5 E away from the door does nothing")
	# E by it.
	check(await _out_by_door(), "§8к.5 E by the door: the tier's room 1")
	await finish()
	return true


# --- 6: the three without an outline, in their own warm light ----------------------------

## The outlines drawn on `figure` now: the ink laid over a mesh (material_overlay) or
## after its toon (next_pass), and the toon's own rim of ink: [where, what].
static func _outlines(figure: Node) -> Array:
	var out: Array = []
	for node in figure.find_children("*", "MeshInstance3D", true, false):
		out.append_array(_mesh_outlines(node as MeshInstance3D))
	return out


static func _mesh_outlines(mesh: MeshInstance3D) -> Array:
	var out: Array = []
	if mesh.mesh != null and mesh.is_visible_in_tree():
		var overlay := mesh.material_overlay as ShaderMaterial
		if overlay != null and overlay.shader != null:
			var colour: Variant = COLORS.shader_value(overlay, &"ink_color")
			var width: Variant = COLORS.shader_value(overlay, &"ink_width")
			if not (colour is Color and (colour as Color).a <= 0.05) and not (width is float and float(width) <= 0.0):
				out.append([mesh.name, "overlay %s" % [colour]])
		for surface in mesh.mesh.get_surface_count():
			var material := mesh.get_active_material(surface)
			var toon := material as ShaderMaterial
			if material != null and material.next_pass != null:
				var ink := material.next_pass as ShaderMaterial
				if ink == null or ink.shader == ArtToon.INK_SHADER:
					out.append([mesh.name, "next_pass %s" % (COLORS.shader_value(ink, &"ink_color") if ink != null else material.next_pass)])
			if toon != null and toon.shader == ArtToon.TOON_SHADER:
				var rim: Variant = COLORS.shader_value(toon, &"ink_rim")
				if rim is float and float(rim) > 0.0:
					out.append([mesh.name, "ink_rim %.2f" % float(rim)])
	return out


## 6: no outline on any of the three - from afar, within reach, talking.
func test_the_three_without_an_outline() -> bool:
	if not awaits_text(LAMP_KEY, "rules 8k.6: the three without an outline (game-developer's lamps)"):
		return true
	await start_main(16103, IN)
	await physics_frames(10)
	var places := _places()
	check_eq(places.size(), 3, "control: the three")
	for who: StringName in places:
		var place: Node = places[who]
		var figure := TRIO._figure(place)
		await _put(_flat_local(figure.global_position) + Vector2(0.0, 5.0))
		var drawn := _outlines(figure)
		check(drawn.is_empty(), "§8к.6 no outline on the %s from afar: %s" % [who, drawn])
		place_player(TRIO._ask(place, &"talk_from"))
		await physics_frames(5)
		drawn = _outlines(figure)
		check(drawn.is_empty(), "§8к.6 no outline on the %s within reach: %s" % [who, drawn])
		await tap(&"interact")
		await game_seconds(0.5)
		check(director.call(&"talking_ally") != null, "control: talking to the %s" % who)
		drawn = _outlines(figure)
		check(drawn.is_empty(), "§8к.6 no outline on the %s talking: %s" % [who, drawn])
		if director.call(&"talking_ally") != null:
			await press_key(KEY_ESCAPE)
			await physics_frames(10)
	await finish()
	return true


## The colour a light gives: its light_color, by its temperature where physical units
## are on.
static func _light_colour(light: Light3D) -> Color:
	var colour := light.light_color
	if bool(ProjectSettings.get_setting("rendering/lights_and_shadows/use_physical_light_units", false)):
		colour *= light.get_correlated_color()
	return colour


## §8к.6: warm as a filament lamp (~2700 K: 2500-3500 K), not the signal's amber (1.0,
## 0.62, 0.2): red the strongest, green 0.60-0.80 of it, blue 0.28-0.58.
static func is_filament(colour: Color) -> bool:
	if colour.r <= 0.0 or colour.r < colour.g or colour.r < colour.b:
		return false
	var g := colour.g / colour.r
	var b := colour.b / colour.r
	return g >= 0.6 and g <= 0.8 and b >= 0.28 and b <= 0.58


## Whether `light` reaches the floor point `at`: an omni within 0.9 of its range, a spot
## within its range and cone.
static func _reaches(light: Light3D, at: Vector3) -> bool:
	var to := at - light.global_position
	if light is OmniLight3D:
		return to.length() <= (light as OmniLight3D).omni_range * 0.9
	if light is SpotLight3D:
		var spot := light as SpotLight3D
		return to.length() <= spot.spot_range and rad_to_deg((-light.global_basis.z).angle_to(to)) <= spot.spot_angle
	return false


## Where `point` falls in the game's frame (the project's window, 16:9 - not the headless
## run's square root): its x and y as shares of the frame's half-width and half-height from
## its middle (within 1: in the frame); null behind the camera. The rig's camera keeps its
## field of view by `keep_aspect`, so the window's own size only widens or narrows it.
static func _in_game_frame(camera: Camera3D, point: Vector3) -> Variant:
	if camera == null or camera.is_position_behind(point):
		return null
	var size := camera.get_viewport().get_visible_rect().size
	var at := camera.unproject_position(point) - size * 0.5
	var game := Vector2(float(ProjectSettings.get_setting("display/window/size/viewport_width", 1600)), float(ProjectSettings.get_setting("display/window/size/viewport_height", 900)))
	# The unit the fov is kept in: half the window's height (KEEP_HEIGHT) or width.
	var unit := size.y * 0.5 if camera.keep_aspect == Camera3D.KEEP_HEIGHT else size.x * 0.5
	var game_half := Vector2(game.x / game.y, 1.0) if camera.keep_aspect == Camera3D.KEEP_HEIGHT else Vector2(1.0, game.y / game.x)
	return Vector2(at.x / unit / game_half.x, at.y / unit / game_half.y)


## 6: each of the three in a warm light of his own: a lit filament-warm lamp reaching the
## floor under him, nearer him than the other two, a drawn lamp within 0.3 m of it, over
## his thing (the teacher's on his desk, the engineer's over his bench, the doctor's over
## the seats: within 0.6 m of its rect, higher than 0.8 m); with the hero by him the
## lamp in the frame.
func test_each_in_a_warm_light_of_his_own() -> bool:
	if not awaits_text(LAMP_KEY, "rules 8k.6: their own warm lights (game-developer's lamps)"):
		return true
	await start_main(16104, IN)
	await physics_frames(10)
	var places := _places()
	check_eq(places.size(), 3, "control: the three")
	var things := {&"teacher": "desk", &"engineer": "bench", &"doctor": "seat"}
	for who: StringName in places:
		var place: Node = places[who]
		var figure := TRIO._figure(place)
		var ground := Vector3(figure.global_position.x, arena.global_position.y + 0.02, figure.global_position.z)
		var own: Light3D = null
		var seen := PackedStringArray()
		for node in main.find_children("*", "Light3D", true, false):
			var light := node as Light3D
			if light.is_queued_for_deletion() or not light.is_visible_in_tree() or light.light_energy <= 0.0:
				continue
			if not is_filament(_light_colour(light)) or not _reaches(light, ground):
				continue
			seen.append("%s %s" % [light.name, _light_colour(light)])
			var mine := true
			for other: StringName in places:
				var body := TRIO._figure(places[other])
				if other != who and flat_distance(light.global_position, body.global_position) < flat_distance(light.global_position, figure.global_position):
					mine = false
			if mine and own == null:
				own = light
		check(own != null, "§8к.6 the %s in a warm light of his own (~2700 K reaching the floor under him; warm and reaching: %s)" % [who, seen])
		if own == null:
			continue
		# The lamp drawn there.
		var bulb := false
		for node in main.find_children("*", "MeshInstance3D", true, false):
			var mesh := node as MeshInstance3D
			if mesh.mesh != null and mesh.is_visible_in_tree() and (mesh.global_transform * mesh.get_aabb()).grow(0.3).has_point(own.global_position):
				bulb = true
				break
		check(bulb, "§8к.6 the %s's lamp drawn at its light %s" % [who, own.name])
		var rect: Variant = _rect_of(arena.layout, things[who])
		var at := _flat_local(own.global_position)
		var height := own.global_position.y - arena.global_position.y
		check(rect is Rect2 and _off_rect(at, rect) <= 0.6 and height > 0.8, "§8к.6 the %s's lamp over his %s: %s at %.1f m high, the %s %s" % [who, things[who], at, height, things[who], rect])
		# In the frame with the hero by him.
		place_player(TRIO._ask(place, &"talk_from"))
		await _snap()
		var camera := tree.root.get_camera_3d()
		var framed: Variant = _in_game_frame(camera, own.global_position)
		check(framed is Vector2 and absf((framed as Vector2).x) <= 0.99 and absf((framed as Vector2).y) <= 0.99, "§8к.6 the %s's lamp seen in the game's frame with the hero by him: at %s of its half-width and half-height" % [who, framed])
	await finish()
	return true


# --- 7: the calm hero, R-84 -----------------------------------------------------------------

func _look() -> HeroLook:
	for node in player.find_children("*", "", true, false):
		if node is HeroLook:
			return node
	return null


## The visible spots under the hero (Decals), teal lights on him and his teal marks on the
## floor (§8яд.5г: his ring and the aim's arrow - meshes of his, no skin, under 0.2 m).
func _hero_marks() -> PackedStringArray:
	var out := PackedStringArray()
	for node in player.find_children("*", "Decal", true, false):
		if (node as Decal).is_visible_in_tree():
			out.append("decal %s" % node.name)
	for node in player.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null or mesh.skin != null or not mesh.is_visible_in_tree() or mesh.global_position.y - player.global_position.y > 0.2:
			continue
		if not _teal_on(mesh).is_empty():
			out.append("floor mark %s" % mesh.name)
	for node in player.find_children("*", "Light3D", true, false):
		var light := node as Light3D
		if light.is_visible_in_tree() and light.light_energy > 0.0 and COLORS.signal_of(light.light_color) == COLORS.TEAL:
			out.append("teal light %s" % node.name)
	return out


## A straight run of open floor `length` m long for a move key: [start (world), action];
## empty when the room has none. Away from the three (0.9 m) and the door (2.5 m).
func _open_line(length: float) -> Array:
	var half: Vector2 = arena.layout.size * 0.5
	var bodies: Array[Vector3] = []
	for place: Node in _places().values():
		bodies.append(TRIO._figure(place).global_position)
	var door := _door()
	var best: Array = []
	var best_middle := INF
	for x in range(int(-half.x * 2.0), int(half.x * 2.0) + 1):
		for z in range(int(-half.y * 2.0), int(half.y * 2.0) + 1):
			var open: Vector2 = arena.nav.nearest_open(Vector2(x, z) * 0.5)
			var start := _world(open)
			for action: StringName in MOVES:
				var way: Vector3 = MOVES[action]
				if not arena.nav.is_walkable_line(start, start + way * length):
					continue
				var fits := true
				for k in ceili(length / 0.25) + 1:
					var world := start + way * (0.25 * k)
					for body in bodies:
						if flat_distance(world, body) < 0.9:
							fits = false
					if door != null and flat_distance(world, door.get_entry_point()) < 2.5:
						fits = false
					if not fits:
						break
				if fits and open.length() < best_middle:
					best_middle = open.length()
					best = [start, action]
	return best


## The drawn feet (bones ending LeftFoot, RightFoot) and the hero's place, one frame
## after the modifiers ran.
func _feet() -> Array:
	var skeleton: Skeleton3D = null
	for node in player.find_children("*", "Skeleton3D", true, false):
		skeleton = node
		break
	if skeleton == null:
		return []
	await skeleton.skeleton_updated
	var out := [player.global_position]
	for suffix in ["LeftFoot", "RightFoot"]:
		var index := -1
		for i in skeleton.get_bone_count():
			if skeleton.get_bone_name(i).ends_with(suffix):
				index = i
				break
		if index < 0:
			return []
		out.append(skeleton.global_transform * skeleton.get_bone_global_pose(index).origin)
	return out


## The planted foot's way against the body's over `frames` frames of steady walking: the
## stiller foot in the world each frame - a walk keeps one foot on the floor, the other
## swings faster than the body - moves this share of the body's way meanwhile (0: it
## stands as it should; 1: it slides with him). -1 without bones. Not «the lower foot»: in
## a brisk walk the planted heel lifts 3.5-4 cm at the end of its step while the landing
## foot, lower, still flies forward at 3-5 m/s (game-developer's probe, 5 December); the
## lower foot read 0.60-0.70 on walk_hurried and the long strides, the stiller 0.10-0.16.
func _slide(frames: int) -> Array:
	var reads: Array = []
	for i in frames:
		var read: Array = await _feet()
		if read.is_empty():
			return [-1.0, -1.0]
		reads.append(read)
	var foot_way := 0.0
	var body_way := 0.0
	for i in range(1, reads.size()):
		var before: Array = reads[i - 1]
		var now: Array = reads[i]
		foot_way += minf(flat_distance(before[1], now[1]), flat_distance(before[2], now[2]))
		body_way += flat_distance(before[0], now[0])
	return [foot_way / body_way if body_way > 0.05 else -1.0, _planted_slide(reads)]


## §8яд.6 (game-developer2's probe on the slowed run): a run has its flight - both feet in the air
## flying with the body - so «the stiller foot» reads 0.48-0.65 though nothing slides. The way of
## each foot only while it is on the floor (within PLANTED_RISE of its own lowest point over the
## window) against the body's way over the same frames; -1 with none.
## 2 cm (it was 4): the «Foot» bone is the ankle - in a 4 cm band it caught the foot's roll (the
## heel up, the toes still) and the low swing at take-off and landing, and the window's phase
## decided: the jog 0.23-0.31 at 4 cm round the 0.25 limit, 0.13-0.15 at 2 cm at every phase
## (game-developer-3's probe of the bare clip by MixamoClip.pose_at, 7 December; the fight's run
## 0.20-0.26 -> 0.09-0.12; only run_sad slides at 2 cm too, 0.21-0.26).
const PLANTED_RISE := 0.02


static func _planted_slide(reads: Array) -> float:
	var foot_way := 0.0
	var body_way := 0.0
	for foot in [1, 2]:
		var lowest := INF
		for read: Array in reads:
			lowest = minf(lowest, (read[foot] as Vector3).y)
		for i in range(1, reads.size()):
			var before: Array = reads[i - 1]
			var now: Array = reads[i]
			if (before[foot] as Vector3).y <= lowest + PLANTED_RISE and (now[foot] as Vector3).y <= lowest + PLANTED_RISE:
				foot_way += flat_distance(before[foot], now[foot])
				body_way += flat_distance(before[0], now[0])
	return foot_way / body_way if body_way > 0.05 else -1.0


## How the hero walks along an open line: [speed m/s, the clip walking, the clip standing
## after, the slide (or -1 when `slide_frames` is 0), the pace the walking clip plays at
## (its player's speed_scale: 1 its own)].
func _walk(seconds_to_speed: float, slide_frames: int, length: float) -> Array:
	var line := _open_line(length)
	if line.is_empty():
		return []
	place_player(line[0])
	await game_seconds(0.5)
	var look := _look()
	hold(line[1])
	await game_seconds(0.3)
	var from := player.global_position
	var at := clock.now
	await game_seconds(seconds_to_speed)
	var speed := flat_distance(player.global_position, from) / maxf(clock.now - at, 0.001)
	var walking := look.current_animation() if look != null else ""
	var pace := look.animation_player.speed_scale if look != null and look.animation_player != null else -1.0
	var slide := [-1.0, -1.0]
	if slide_frames > 0:
		slide = await _slide(slide_frames)
	release(line[1])
	await game_seconds(1.0)
	var standing := look.current_animation() if look != null else ""
	return [speed, walking, standing, slide[0], pace, slide[1]]


static func _one_of(clip: String, names: Array[String]) -> bool:
	for name in names:
		if clip.contains(name):
			return true
	return false


## 7: in the shelter the hero walks at hero/shelter_speed (within 5 %) on a calm walk and
## stands in a calm stance (the lead's picks), the planted foot not sliding (under
## SLIDE_MOST of the body's way), no spot or teal light on him; in room 1 the fight's
## speed (player/speed), other clips, his mark underfoot again (§8яд.5г: his ring and the
## aim's arrow, no soft spot; no teal mark on the floor in the shelter). §8к.10 (the author: at least twice as
## fast): hero/shelter_speed 1.75 or more, on a brisk Mixamo walk (BRISK_WALKS) played near
## its own pace (CLIP_PACE: no calm walk played twice as fast); its feet as above.
func test_the_hero_calm_in_the_shelter() -> bool:
	if not awaits(SPEED_KEY, "rules 8k.7: the calm hero (game-developer's clips and speed)"):
		return true
	await start_main(16105, IN)
	await physics_frames(10)
	check(_look() != null and _look().has_model(), "control: the hero's model")
	var calm_speed := Tuning.f(&"hero/shelter_speed", -1.0)
	check(calm_speed > 0.5 and calm_speed < Tuning.f(&"player/speed", 7.0), "§8к.7 hero/shelter_speed a walk's, slower than the fight's: %.2f" % calm_speed)
	var brisk := false
	for clip in BRISK_WALKS:
		brisk = brisk or code_holds(clip)
	if brisk:
		check(calm_speed >= SHELTER_SPEED_LEAST - 0.001, "§8к.10 hero/shelter_speed at least %.2f: %.2f" % [SHELTER_SPEED_LEAST, calm_speed])
	else:
		pending("rules 8k.10: the hero's brisk walk at 1.75 m/s - awaits %s in the game's code (game-developer)" % [BRISK_WALKS])
	var walks: Array[String] = BRISK_WALKS if brisk else CALM_WALKS
	# §8яд.6 (the author: «ещё на 50 %», 1.75 -> 2.6): a brisk walk at x1.7 of its pace looks
	# fussy - over HeroLook.CALM_WALK_MAX_RATE the shelter plays the jog or the fight's run
	# slowed to the knob (game-developer2): its clip the look's run_animation, x0.5-1.0.
	var run_clip := ""
	if code_holds(CALM_RUN_MARK) and _look() != null and _look().get(&"run_animation") != null:
		run_clip = String(_look().get(&"run_animation"))
		walks = walks.duplicate()
		walks.append(run_clip)
	var shelter := await _walk(0.6, 60, maxf(calm_speed, 1.0) * 2.0 + 0.6)
	check(not shelter.is_empty(), "control: a straight way of open floor in the shelter")
	if not shelter.is_empty():
		check_near(shelter[0], calm_speed, "§8к.7 the walk at hero/shelter_speed", calm_speed * 0.05)
		check(_one_of(shelter[1], walks), "§8к.7, §8к.10, §8яд.6 his shelter walk (%s): %s" % [walks, shelter[1]])
		if run_clip != "" and String(shelter[1]).contains(run_clip):
			check(shelter[4] >= RUN_PACE.x and shelter[4] <= RUN_PACE.y, "§8яд.6 the run slowed to the shelter's speed (x%.1f-%.1f): played x%.2f" % [RUN_PACE.x, RUN_PACE.y, shelter[4]])
		else:
			check(shelter[4] >= CLIP_PACE.x and shelter[4] <= CLIP_PACE.y, "§8яд.6 the shelter clip near its own pace (x%.2f-%.2f): played x%.2f" % [CLIP_PACE.x, CLIP_PACE.y, shelter[4]])
		check(_one_of(shelter[2], CALM_STANDS), "§8к.7 a calm stance (%s): %s" % [CALM_STANDS, shelter[2]])
		# A walk: the stiller foot; a gait with a flight - the slowed run (8ya-d.6), the jog (e4c2e97,
		# game-developer-3's find: the stiller foot read 0.27 in its flight, planted 0.21) - each
		# foot only while on the floor.
		var running := (run_clip != "" and String(shelter[1]).contains(run_clip)) or _one_of(shelter[1], FLIGHT_GAITS)
		var slid: float = shelter[5] if running else shelter[3]
		# The measures said each run (alone or in a long set: the window's phase must not decide).
		print("NOTE §8яд.6 the shelter clip %s x%.3f at %.2f m/s: stiller %.3f, planted %.3f (band %.2f m)" % [shelter[1], float(shelter[4]), float(shelter[0]), float(shelter[3]), float(shelter[5]), PLANTED_RISE])
		check(slid >= 0.0 and slid <= SLIDE_MOST, "§8к.7 the feet not sliding: the planted foot goes %.2f of the body's way (%s)" % [slid, "on the floor only" if running else "the stiller foot"])
	check(_hero_marks().is_empty(), "§8к.7 no teal spot under the hero in the shelter: %s" % _hero_marks())
	check(await _out_by_door(), "control: up into room 1")
	await physics_frames(10)
	var fight := await _walk(0.25, 0, Tuning.f(&"player/speed", 7.0) * 0.8 + 0.5)
	check(not fight.is_empty(), "control: a straight way of open floor in room 1")
	if not fight.is_empty() and not shelter.is_empty():
		check_near(fight[0], Tuning.f(&"player/speed", 7.0), "§8к.7 in room 1 the fight's speed", Tuning.f(&"player/speed", 7.0) * 0.05)
		# §8яд.6: the shelter may run the fight's run slowed - then the fight's is the same clip faster.
		var same_run := run_clip != "" and String(shelter[1]).contains(run_clip)
		check((fight[1] != shelter[1] or (same_run and float(fight[4]) > float(shelter[4]) + 0.1)) and not _one_of(fight[1], CALM_WALKS) and not _one_of(fight[1], BRISK_WALKS), "§8к.7 in room 1 the fight's moving clip: %s x%.2f (the shelter's %s x%.2f)" % [fight[1], float(fight[4]), shelter[1], float(shelter[4])])
		check(fight[2] != shelter[2] and not _one_of(fight[2], CALM_STANDS), "§8к.7 in room 1 the fight's stance: %s (the shelter's %s)" % [fight[2], shelter[2]])
	# §8яд.5г (task 25, the hero's look A; it was his soft spot): his ring with its arrow.
	var marks := _hero_marks()
	check(marks.has("floor mark " + HeroLook.RING_NAME), "§8яд.5г in room 1 his ring underfoot again: %s" % [marks])
	check(marks.has("floor mark FloorArrow"), "§8яд.5г in room 1 his aim's arrow at the ring: %s" % [marks])
	check(not Array(marks).any(func(mark: String) -> bool: return mark.begins_with("decal")), "§8яд.5г in room 1 no soft spot under him: %s" % [marks])
	await finish()
	return true


## R-84: in the shelter the punch, the strong strike (the grab's button), the dash and the
## drum's keys (F, Q, R) do nothing - no swing, no windup, no dash, no drum's signal, the
## hero where he stood; walking works (test_the_hero_calm_in_the_shelter). Control: in
## room 1 the punch swings and the dash dashes.
func test_no_fight_in_the_shelter() -> bool:
	if not awaits_in("res://player/player.gd", CALM, "rules 8k.7 (R-84): no fight in the shelter (game-developer's Player.calm)"):
		return true
	await start_main(16106, IN)
	await physics_frames(10)
	var events: Array[String] = []
	var fists := player.get_node_or_null(^"WeaponMount/Fists") as Fists
	var strike := player.get_node_or_null(^"WeaponMount/Strike") as Strike
	check(fists != null, "control: the fists")
	if fists != null:
		fists.swing_started.connect(func() -> void: events.append("swing"))
	if strike != null:
		strike.windup_started.connect(func() -> void: events.append("windup"))
		strike.struck.connect(func(_h: int, _k: int, _c: bool, _r: bool) -> void: events.append("struck"))
	var drum: DrumController = main.get(&"drum")
	if drum != null:
		drum.module_cast.connect(func(id: StringName) -> void: events.append("module %s" % id))
		drum.glitch_cast.connect(func(tier: int) -> void: events.append("glitch %d" % tier))
		drum.cursed_cast.connect(func(_p: float) -> void: events.append("cursed"))
		drum.skip_locked.connect(func(_s: float) -> void: events.append("skip"))
		drum.started.connect(func() -> void: events.append("drum started"))
	var spot := _open_spot(1.5, 2.5)
	check(spot != Vector3.INF, "control: open floor in the shelter")
	if spot != Vector3.INF:
		place_player(spot)
	await game_seconds(0.5)
	var at := player.global_position
	var charges := player.get_dash_charges()
	var dashed := false
	for action: StringName in [&"punch", &"grab", &"dash", &"drum_fire", &"drum_click", &"drum_spin"]:
		if action == &"grab":
			hold(action)
			await game_seconds(0.8)
			release(action)
		else:
			await tap(action)
		for i in 20:
			dashed = dashed or player.is_dashing()
			await physics_frames(1)
	await game_seconds(0.5)
	check(events.is_empty(), "R-84 no fight in the shelter: %s" % [events])
	check(not dashed and player.get_dash_charges() == charges, "R-84 no dash in the shelter: dashed %s, charges %d -> %d" % [dashed, charges, player.get_dash_charges()])
	check(flat_distance(player.global_position, at) < 0.3, "R-84 the hero where he stood: %.2f m off" % flat_distance(player.global_position, at))
	# Control: room 1.
	check(await _out_by_door(), "control: up into room 1")
	await game_seconds(1.0)
	events.clear()
	var line := _open_line(5.0)
	if not line.is_empty():
		place_player(line[0])
	await game_seconds(0.5)
	await tap(&"punch")
	await game_seconds(0.5)
	check(events.has("swing"), "control (R-84): in room 1 the punch swings: %s" % [events])
	dashed = false
	at = player.global_position
	await tap(&"dash")
	for i in 30:
		dashed = dashed or player.is_dashing()
		await physics_frames(1)
	check(dashed, "control (R-84): in room 1 the dash dashes (%.1f m)" % flat_distance(player.global_position, at))
	await finish()
	return true


# --- 8: no game HUD --------------------------------------------------------------------------

func _hud() -> GameHud:
	for node in main.find_children("*", "", true, false):
		if node is GameHud:
			return node
	return null


## Whether `item` is drawn: visible up its tree (and its canvas layer), not faded out.
static func _shown(item: CanvasItem) -> bool:
	if item == null or not item.is_inside_tree() or not item.is_visible_in_tree():
		return false
	var alpha := item.self_modulate.a
	var node: Node = item
	while node != null:
		if node is CanvasItem:
			alpha *= (node as CanvasItem).modulate.a
		if node is CanvasLayer and not (node as CanvasLayer).visible:
			return false
		node = node.get_parent()
	return alpha > 0.05


## What of the game's HUD shows now: health, dash, drum, psychosis, controls.
func _hud_parts() -> Dictionary:
	var hud := _hud()
	if hud == null:
		return {}
	return {
		"health": _shown(hud.get_health_bar()),
		"dash": _shown(hud.find_child("Dash", true, false) as CanvasItem),
		"drum": _shown(hud.drum_widget),
		"psychosis": _shown(hud.psychosis_bar),
		"controls": _shown(hud.find_child("ControlsHint", true, false) as CanvasItem),
	}


## The texts of the visible Labels (2D) holding `text`.
func _screen_texts(text: String) -> PackedStringArray:
	var out := PackedStringArray()
	for node in main.find_children("*", "Label", true, false):
		var label := node as Label
		if _shown(label) and label.text.contains(text):
			out.append(label.text)
	return out


## 8: in the shelter none of the HUD (health, dash, drum, psychosis, controls), its line
## «Убежище» and no «Ярус»; by an ally the same; talking to the engineer or the doctor the
## drum and the psychosis scale show, the rest not, after the talk all hidden; talking to
## the teacher nothing; room 1 - all of it, its line «Ярус 1 · комната 1». §8л.4-5
## (9730ca5, game-developer2's screens): the talk's line «E — улучшения · лом N» in place of
## the one-run buys - no drum and no psychosis in any talk.
func test_no_game_hud_in_the_shelter() -> bool:
	if not awaits_text(TITLE, "rules 8k.8: no game HUD in the shelter (game-developer2's HUD)"):
		return true
	var screens := FileAccess.file_exists(PERK_SCREEN) and FileAccess.get_file_as_string(PERK_SCREEN).contains(SCREENS_8L)
	await start_main(16107, IN)
	await physics_frames(10)
	check(_hud() != null, "control: the game's HUD")
	var none := {"health": false, "dash": false, "drum": false, "psychosis": false, "controls": false}
	check_eq(_hud_parts(), none, "§8к.8 no game HUD in the shelter")
	check(not _screen_texts(TITLE).is_empty(), "§8к.8 the room's line «Убежище»")
	check(_screen_texts("Ярус").is_empty(), "§8к.8 no «Ярус» in the shelter: %s" % _screen_texts("Ярус"))
	var places := _places()
	for who in WHO:
		var place: Node = places.get(who)
		if place == null:
			check(false, "control: the %s" % who)
			continue
		place_player(TRIO._ask(place, &"talk_from"))
		await physics_frames(5)
		check_eq(_hud_parts(), none, "§8к.8 no game HUD by the %s" % who)
		await tap(&"interact")
		await game_seconds(0.5)
		check(director.call(&"talking_ally") != null, "control: talking to the %s" % who)
		var talking := none.duplicate()
		if who != &"teacher" and not screens:
			talking["drum"] = true
			talking["psychosis"] = true
		var shown := "nothing (§8л.5)" if screens else ("the drum and the psychosis scale" if who != &"teacher" else "nothing")
		check_eq(_hud_parts(), talking, "§8к.8 talking to the %s: %s" % [who, shown])
		await press_key(KEY_ESCAPE)
		await physics_frames(10)
		check(director.call(&"talking_ally") == null, "control: the talk to the %s over" % who)
		check_eq(_hud_parts(), none, "§8к.8 after the talk to the %s hidden again" % who)
	check(await _out_by_door(), "control: up into room 1")
	await physics_frames(10)
	check_eq(_hud_parts(), {"health": true, "dash": true, "drum": true, "psychosis": true, "controls": true}, "§8к.8 room 1: the HUD as before")
	check(not _screen_texts("Ярус 1 · комната 1").is_empty(), "§8к.8 room 1's line: %s" % _screen_texts("Ярус"))
	check(_screen_texts(TITLE).is_empty(), "§8к.8 no «Убежище» in room 1")
	await finish()
	return true


# --- 10: the hero without his outline; the teacher's bookcase ------------------------------

## The hero's body: his visible meshes on his skeleton (his model's skin and the copies
## drawn over it) - not his drum, his marks or his aim.
func _body_meshes() -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for node in player.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh != null and mesh.skin != null and mesh.is_visible_in_tree():
			out.append(mesh)
	return out


## The teal a mesh draws: a colour of its materials (override, overlay, surfaces and their
## next passes) - a shader's colour, a material's albedo or glow - of the hero's signal.
## His lenses' teal is his texture's, read by the toon: no colour of a material.
static func _teal_on(mesh: MeshInstance3D) -> PackedStringArray:
	var out := PackedStringArray()
	var materials: Array[Material] = [mesh.material_override, mesh.material_overlay]
	for surface in mesh.mesh.get_surface_count():
		materials.append(mesh.get_active_material(surface))
	for first: Material in materials:
		var material: Material = first
		var depth := 0
		while material != null and depth < 4:
			var shader := material as ShaderMaterial
			if shader != null and shader.shader != null:
				for uniform: Dictionary in shader.shader.get_shader_uniform_list():
					if int(uniform["type"]) != TYPE_COLOR:
						continue
					var value: Variant = COLORS.shader_value(shader, StringName(uniform["name"]))
					if value is Color and COLORS.signal_of(value) == COLORS.TEAL:
						out.append("%s %s" % [uniform["name"], value])
			var base := material as BaseMaterial3D
			if base != null:
				if COLORS.signal_of(base.albedo_color) == COLORS.TEAL:
					out.append("albedo %s" % base.albedo_color)
				if base.emission_enabled and COLORS.signal_of(base.emission) == COLORS.TEAL:
					out.append("emission %s" % base.emission)
			material = material.next_pass
			depth += 1
	return out


## The hero's outline now: the teal and the ink on his body - [mesh, what].
func _hero_outline() -> Array:
	var out: Array = []
	for mesh in _body_meshes():
		for teal in _teal_on(mesh):
			out.append([mesh.name, "teal " + teal])
		out.append_array(_mesh_outlines(mesh))
	return out


static func _drawn_as(outline: Array, head: String) -> bool:
	for entry: Array in outline:
		if String(entry[1]).begins_with(head):
			return true
	return false


## The figures' toon materials on `meshes` (visible ones).
static func _toons(meshes: Array) -> Array[ShaderMaterial]:
	var out: Array[ShaderMaterial] = []
	for node: Node in meshes:
		var mesh := node as MeshInstance3D
		if mesh == null or mesh.mesh == null or not mesh.is_visible_in_tree():
			continue
		for surface in mesh.mesh.get_surface_count():
			var toon := mesh.get_active_material(surface) as ShaderMaterial
			if toon != null and toon.shader == ArtToon.TOON_SHADER:
				out.append(toon)
	return out


static func _keys(toons: Array[ShaderMaterial]) -> Array[float]:
	var out: Array[float] = []
	for toon in toons:
		var key: Variant = COLORS.shader_value(toon, &"key_energy")
		out.append(float(key) if key is float else -1.0)
	return out


## 10: in the shelter no outline on the hero - no teal on his body, no ink line round it or
## on its edges (the lead: «как у союзников»; game-developer: his silhouette through the
## crowd and his toon's ink off while calm) - standing, walking, by each of the three and
## talking, by the door; his figure's key not darker than theirs (the same light/figure_key,
## live from F1); in room 1 his outline - his teal silhouette, and (§8яд.5г, it was his
## ink) a thin teal line along his silhouette only, no ink.
func test_the_hero_without_his_outline_in_the_shelter() -> bool:
	if not awaits_in("res://art/hero_look.gd", OUTLINE_OFF, "rules 8k.10: the hero without his outline in the shelter (game-developer's HeroLook)"):
		return true
	await start_main(16109, IN)
	await physics_frames(10)
	check(_in_basement(), "control: the run opens in the shelter")
	check(_look() != null and _look().has_model() and not _body_meshes().is_empty(), "control: the hero's model")
	check(_hero_outline().is_empty(), "§8к.10 no outline on the hero in the shelter: %s" % [_hero_outline()])
	# Walking.
	var line := _open_line(2.0)
	check(not line.is_empty(), "control: a straight way of open floor")
	if not line.is_empty():
		place_player(line[0])
		await physics_frames(3)
		hold(line[1])
		await game_seconds(0.6)
		check(_hero_outline().is_empty(), "§8к.10 no outline on the hero walking: %s" % [_hero_outline()])
		release(line[1])
		await physics_frames(5)
	# By the three and talking.
	var places := _places()
	check_eq(places.size(), 3, "control: the three")
	for who: StringName in places:
		var place: Node = places[who]
		place_player(TRIO._ask(place, &"talk_from"))
		await physics_frames(5)
		check(_hero_outline().is_empty(), "§8к.10 no outline on the hero by the %s: %s" % [who, _hero_outline()])
		await tap(&"interact")
		await game_seconds(0.5)
		check(director.call(&"talking_ally") != null, "control: talking to the %s" % who)
		check(_hero_outline().is_empty(), "§8к.10 no outline on the hero talking to the %s: %s" % [who, _hero_outline()])
		if director.call(&"talking_ally") != null:
			await press_key(KEY_ESCAPE)
			await physics_frames(10)
	# His key as theirs, and live.
	var mine := _keys(_toons(_body_meshes()))
	check(not mine.is_empty(), "control: the hero's toon")
	for who: StringName in places:
		var theirs := _keys(_toons(TRIO._figure(places[who]).find_children("*", "MeshInstance3D", true, false)))
		check(not theirs.is_empty() and not mine.is_empty() and mine.min() >= theirs.max() - 0.001, "§8к.10 the hero's key not darker than the %s's: his %s, theirs %s" % [who, mine, theirs])
	edit_base(ArtToon.KEY_ENERGY_KEY, 0.8)
	await physics_frames(2)
	mine = _keys(_toons(_body_meshes()))
	check(not mine.is_empty() and mine.all(func(k: float) -> bool: return is_equal_approx(k, 0.8)), "§8к.10 the hero's key in the shelter follows light/figure_key 0.8: %s" % [mine])
	# By the door.
	var door := _door()
	if door != null:
		var inward := Vector3(door.global_basis.z.x, 0.0, door.global_basis.z.z).normalized()
		place_player(door.get_entry_point() + inward * 1.4)
		await physics_frames(5)
		check(_hero_outline().is_empty(), "§8к.10 no outline on the hero by the door: %s" % [_hero_outline()])
	# Room 1: as before.
	check(await _out_by_door(), "control: up into room 1")
	await physics_frames(10)
	var back := _hero_outline()
	check(_drawn_as(back, "teal"), "§8к.10 room 1: his teal silhouette as before: %s" % [back])
	# §8яд.5г (task 25, the hero's look A; it was his ink): a thin teal line along his
	# silhouette only - no ink line round him, no ink on his inner edges.
	check(_drawn_as(back, "teal line_color"), "§8яд.5г room 1: his teal line along the silhouette: %s" % [back])
	check(not _drawn_as(back, "next_pass") and not _drawn_as(back, "ink_rim"), "§8яд.5г room 1: no ink on him: %s" % [back])
	await finish()
	return true


## 10: the teacher's cabinet a big bookcase by his desk, not behind him: drawn touching the
## desk or within 0.3 m of it (the lead), its middle not north of his board's, at the right
## wall (§8к.3); bigger than it was - no lower, 2 m at least, a tenth wider; its front to
## the room and to the game's camera (within 75 degrees), in the game's frame with the hero
## at the teacher's talk point. The cable to its new place: test_the_shelter_wider_every_corner_someones.
func test_the_teachers_bookcase_by_his_desk() -> bool:
	if not awaits_in("res://rooms/basement.gd", BOOKCASE, "rules 8k.10: the teacher's bookcase by his desk (game-developer2's shelter)"):
		return true
	await start_main(16110, IN)
	await physics_frames(10)
	var cabinet := _drawn("teacher_cabinet")
	var desk := _drawn("teacher_desk")
	var board := _drawn("chalkboard")
	check(cabinet != null and desk != null and board != null, "control: drawn - the cabinet %s, the desk %s, the board %s" % [cabinet != null, desk != null, board != null])
	if cabinet == null or desk == null or board == null:
		await finish()
		return true
	var shelves := _footprint(cabinet)
	var table := _footprint(desk)
	var apart := _apart(shelves, table)
	check(apart <= BY_THE_DESK, "§8к.10 the cabinet by the teacher's desk: %.2f m from it (the cabinet %s, the desk %s)" % [apart, shelves, table])
	var middle := _middle(shelves)
	var behind := _middle(_footprint(board))
	check(middle.y >= behind.y, "§8к.10 the cabinet not north of the board: its middle %s, the board's %s" % [middle, behind])
	var half: Vector2 = arena.layout.size * 0.5
	var rect: Variant = _print_rect(cabinet)
	check(rect is Rect2 and (rect as Rect2).end.x >= half.x - 1.0, "§8к.3 the cabinet at the right wall: %s" % [rect])
	var size := _drawn_box(cabinet).size
	check(size.y >= maxf(TALLER_THAN_A_MAN, CABINET_WAS.y - 0.02), "§8к.10 the cabinet a man's height and more, no lower than it was: %.2f m (was %.2f)" % [size.y, CABINET_WAS.y])
	check(size.x >= CABINET_WAS.x * WIDER, "§8к.10 the cabinet wider than it was: %.2f m (was %.2f)" % [size.x, CABINET_WAS.x])
	var front_3d: Vector3 = arena.global_basis.inverse() * cabinet.global_basis.z
	var front := Vector2(front_3d.x, front_3d.z).normalized()
	check(front.dot(-middle.normalized()) > 0.0, "§8к.10 the cabinet facing into the room: its front %s at %s" % [front, middle])
	var place: Node = _places().get(&"teacher")
	check(place != null, "control: the teacher")
	if place != null:
		place_player(TRIO._ask(place, &"talk_from"))
		await _snap()
		var camera := tree.root.get_camera_3d()
		check(camera != null, "control: the game's camera")
		if camera != null:
			var to_camera := _flat_local(camera.global_position) - middle
			check(front.dot(to_camera.normalized()) >= FACING_CAMERA, "§8к.10 its shelves to the game's camera: %.0f degrees off it" % rad_to_deg(absf(front.angle_to(to_camera))))
			var framed: Variant = _in_game_frame(camera, _world(middle) + Vector3.UP * size.y * 0.5)
			check(framed is Vector2 and absf((framed as Vector2).x) <= 0.99 and absf((framed as Vector2).y) <= 0.99, "§8к.10 the cabinet in the game's frame with the hero by the teacher: at %s of its half-width and half-height" % [framed])
	await finish()
	return true


## 9-10 (the author: «зону врача не трогать»; the car anew around it): the doctor's place
## where it was accepted (9dc5327) - the seat's and the cart's kits, she by her seat, her
## talk point - within 0.1 m. The ways to her and the door 1.6 m wide past the new car:
## test_the_zones_dense_the_ways_kept.
func test_the_doctors_place_kept() -> bool:
	await start_main(16111, IN)
	await physics_frames(10)
	var layout: RoomLayout = arena.layout
	for kind: String in DOCTORS_KITS:
		var at := Vector2.INF
		for i in layout.obstacles.size():
			if String(layout.obstacle_kind(i)) == kind:
				at = layout.obstacles[i].get_center()
		var was: Vector2 = DOCTORS_KITS[kind]
		check(at != Vector2.INF and at.distance_to(was) <= KEPT, "§8к.10 the doctor's place kept: %s at %s (was %s)" % [kind, at, was])
	var place: Node = _places().get(&"doctor")
	check(place != null, "control: the doctor")
	if place != null:
		var at := _flat_local(TRIO._figure(place).global_position)
		check(at.distance_to(DOCTOR_AT) <= KEPT, "§8к.10 the doctor where she was: %s (was %s)" % [at, DOCTOR_AT])
		var talk: Variant = TRIO._ask(place, &"talk_from")
		var point: Vector2 = _flat_local(talk) if talk is Vector3 else Vector2.INF
		check(point.distance_to(DOCTOR_TALK) <= KEPT, "§8к.10 her talk point where it was: %s (was %s)" % [point, DOCTOR_TALK])
	await finish()
	return true
