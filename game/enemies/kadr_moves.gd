## The Kadrovik's attacks (§8яэ.4), each only hurting the hero, on the game's own bases (stamps on the press,
## sheets on the typist's letters, the shredder's pull, the chief's call, the Brigade's chain, the Trio's chunks).
## run(step) begins one (or «a+b», both at once) and returns how long the chain waits; -1 while «Подпишите здесь» holds it.
extends RefCounted

const STAMP := preload("res://enemies/kadr_stamp.gd")
const SHEET := preload("res://enemies/kadr_sheet.gd")
const RESOLUTION := preload("res://enemies/kadr_resolution.gd")
const CIRCULAR := preload("res://enemies/kadr_circular.gd")
const PILE := preload("res://enemies/kadr_pile.gd")
const LINES := preload("res://enemies/kadr_lines.gd")
const DEPARTMENT_SCENE_PATH := "res://enemies/department.tscn"
const COURIER_SCENE_PATH := "res://enemies/courier.tscn"
const SHEET_HEIGHT := 1.0
const FAN_LENGTH := 6.0
const CALL_RING := 4.0
const CORNER := 1.4
## The gaps of a ring go in this arc round where he faces (the hall's side; none into his wall), as far aside as a
## gap runs this long (m) before a wall: from a desk by a side wall a gap shut early by the wall next to it is no way out.
const FRONT_ARC := 140.0
const GAP_RUN := 12.5
const GAP_STEP_DEG := 2.0
## «Архив кольцом»: a pile laid on his desk slides along the ring by this step (degrees).
const RING_SLIDE_DEG := 5.0

## His blows' tags -> his attacks.
const ATTACK_TAGS: Dictionary[StringName, StringName] = {
	STAMP.TAG: &"stamp", RESOLUTION.TAG: &"resolution", CIRCULAR.TAG: &"circular",
	SHEET.SHEET_TAG: &"sheets", FallingChunk.TAG: &"archive",
}

enum Sign { NONE, WINDUP, PULL, WINDOW }

var k: Kadrovik
## «Подпишите здесь»: its stage, seconds left, the hero broke free.
var sign_stage: Sign = Sign.NONE
var sign_left: float = 0.0
var escaped: bool = false
## Records (tests): signs begun, windows given, breaks; calls made; the last resolution.
var signs: int = 0
var sign_windows: int = 0
var calls: int = 0
var resolution: RESOLUTION
## The rings sent (tests).
var circulars: Array[Node3D] = []
## Delayed parts of the steps: [{left, do: Callable}].
var _later: Array[Dictionary] = []
## His stamps' and sheets' materials, made as his fight is built (engineering §11.1).
var _stamp_materials: Array[StandardMaterial3D] = []
var _paper: StandardMaterial3D
var _fan_mark: Telegraph
var _sign_mark: Telegraph


func _init(kadrovik: Kadrovik) -> void:
	k = kadrovik


## §8ц.1: his attack the blow `hit` in his hall was of, by its step's first word (KadrWave.attack_of): his stamp,
## his sheets, lines, rings, piles; the clerks' blows his call's. &"" none of his.
static func attack_of(hit: HitInfo) -> StringName:
	if is_instance_valid(hit.source) and hit.source is Enemy and hit.source is not Kadrovik:
		return &"call"
	return ATTACK_TAGS.get(hit.tag, &"")


## The stamps' and the sheets' materials made as the fight is built (engineering §11.1).
func warm() -> void:
	_stamp_materials = STAMP.materials()
	_paper = SHEET.paper()
	_fan_mark = Telegraph.new()
	_fan_mark.name = "FanMark"
	k.add_child(_fan_mark)
	_sign_mark = Telegraph.new()
	_sign_mark.name = "SignMark"
	k.add_child(_sign_mark)


func busy() -> bool:
	return sign_stage != Sign.NONE


## Everything of his to come dropped (a section closed, his finale): the pull let go;
## what is in the air falls as it would.
func cancel() -> void:
	sign_stage = Sign.NONE
	_winch(false)
	_later.clear()
	if _fan_mark != null:
		_fan_mark.clear()
	if _sign_mark != null:
		_sign_mark.clear()


## `left`: the wave's seconds left (a series of rings sends as many as fit, two at least).
func run(step: StringName, left: float = INF) -> float:
	var parts := String(step).split("+")
	if parts.size() > 1:
		return _at_once(parts, left)
	match step:
		&"stamp":
			return _volley()
		&"stamp_run":
			return _stamp_run()
		&"stamp_gap":
			return _stamp_gap()
		&"visa":
			return _visa(false)
		&"visa_across":
			return _visa(true)
		&"sheets":
			return _sheets(false)
		&"sheets_cross":
			return _sheets(true)
		&"sign":
			_begin_sign()
			return -1.0
		&"seal":
			return _seal()
		&"call":
			return _call_step()
		&"resolution":
			return _resolution_step(false)
		&"resolution_cross":
			return _resolution_step(true)
		&"circular":
			return _circular_step(false)
		&"circular_double":
			return _circular_step(true)
		&"circular_burst":
			return _burst(left)
		&"archive_back":
			_archive_back()
			return k.quick(&"kadr/archive_hold")
		&"archive_ring":
			_archive_ring()
			return k.quick(&"kadr/archive_hold")
	return 0.0


## «a+b»: each step begun at once; the chain waits for the longest.
func _at_once(parts: PackedStringArray, left: float) -> float:
	var longest := 0.0
	for part in parts:
		longest = maxf(longest, run(StringName(part), left))
	return longest


## A stamp into the gap of the resolution on the floor (or on him without one).
func _stamp_gap() -> float:
	var at := _hero_spot()
	if is_instance_valid(resolution) and resolution.is_inside_tree():
		var front := resolution.front_in(stamp_warn())
		var gap := resolution.gap_at
		at = Vector3(gap, 0.0, front) if resolution.along_z else Vector3(front, 0.0, gap)
	stamp_at(_in_hall(at))
	return stamp_warn()


## A fan of sheets from him; `cross` - two, from his sides.
func _sheets(cross: bool) -> float:
	if cross:
		var side := k.facing.cross(Vector3.UP).normalized() * CORNER
		_fan([Flat.of(k.global_position) - side, Flat.of(k.global_position) + side])
	else:
		_fan([Flat.of(k.global_position)])
	return k.quick(&"kadr/sheet_warn")


## The seal read out, then laid after its windup.
func _seal() -> float:
	k.say(LINES.seal_line(k.rng, LINES.file_of(k.house)), k.tune(&"kadr/read_sec"))
	Events.sfx.emit(&"kadr_seal_windup", k.global_position)
	_after(k.quick(&"kadr/seal_windup"), func() -> void:
		KadrSeal.seal(k, k.tune(&"kadr/seal_sec"))
		Events.sfx.emit(&"kadr_seal", _hero_spot()))
	return k.quick(&"kadr/seal_windup")


## The chief's call; none from the third section on.
func _call_step() -> float:
	if k.section >= 3:
		return 0.0
	_call()
	return k.quick(&"kadr/call_hold")


## A resolution from his side of the hall; `cross` - another across it.
func _resolution_step(cross: bool) -> float:
	_resolution(_faces_along_z(), cross)
	if cross:
		_resolution(not _faces_along_z(), true)
	return k.quick(&"kadr/res_warn") + k.quick(&"kadr/res_lead")


## A ring; `double` - a second one kadr/ring_double later.
func _circular_step(double: bool) -> float:
	_circular(0.0)
	if not double:
		return k.quick(&"kadr/ring_warn") + k.quick(&"kadr/ring_hold")
	_circular(k.tune(&"kadr/ring_double"))
	return k.quick(&"kadr/ring_warn") + k.tune(&"kadr/ring_double") + k.quick(&"kadr/ring_hold")


func tick(delta: float) -> void:
	for entry in _later.duplicate():
		entry["left"] = float(entry["left"]) - delta
		if float(entry["left"]) <= 0.0:
			_later.erase(entry)
			(entry["do"] as Callable).call()
	if sign_stage != Sign.NONE:
		_tick_sign(delta)


func _after(seconds: float, action: Callable) -> void:
	_later.append({"left": seconds, "do": action})


func _hero_spot() -> Vector3:
	return Flat.of(k.target.global_position) if k.has_live_target() else k.desk_front()


## Where the hero will be in `seconds`: his run ahead, x kadr/stamp_lead, kadr/stamp_lead_max at most.
func lead_spot(seconds: float) -> Vector3:
	var spot := _hero_spot()
	var body := k.target as CharacterBody3D if k.has_live_target() else null
	if body == null:
		return spot
	var ahead := Vector3(body.velocity.x, 0.0, body.velocity.z) * seconds * k.tune(&"kadr/stamp_lead")
	return spot + ahead.limit_length(k.tune(&"kadr/stamp_lead_max"))


## The hero's way (his run; still - from the desk to him).
func _hero_way() -> Vector3:
	var body := k.target as CharacterBody3D if k.has_live_target() else null
	var run := Vector3(body.velocity.x, 0.0, body.velocity.z) if body != null else Vector3.ZERO
	if run.length() > 0.5:
		return run.normalized()
	var way := _hero_spot() - Flat.of(k.global_position)
	return way.normalized() if way.length() > 0.01 else k.facing


## «Печать», a volley: kadr/stamp_volley plates at once (late from «Взыскания») - one where
## the hero will be, the rest beside it: ahead of his run, then to a side (one way out left).
func _volley() -> float:
	var warn := stamp_warn()
	var count := clampi(roundi(k.tune(&"kadr/stamp_volley_late" if k.section >= 2 else &"kadr/stamp_volley")), 1, 4)
	var at := lead_spot(warn)
	var way := _hero_way()
	var side := way.cross(Vector3.UP).normalized() * (1.0 if k.rng.randf() < 0.5 else -1.0)
	var size := k.tune(&"kadr/stamp_size")
	var around: Array[Vector3] = [way, side, -side]
	for i in count:
		stamp_at(_in_hall(at + (around[i - 1] * size if i > 0 else Vector3.ZERO)), warn)
	return warn


## «Очередь»: kadr/run_count stamps on the hero one after another, kadr/run_gap apart, each with lead.
func _stamp_run() -> float:
	var warn := stamp_warn()
	var gap := k.quick(&"kadr/run_gap")
	var count := maxi(roundi(k.tune(&"kadr/run_count")), 1)
	stamp_at(_in_hall(lead_spot(warn)), warn)
	for i in range(1, count):
		_after(gap * float(i), func() -> void: stamp_at(_in_hall(lead_spot(warn)), warn))
	return gap * float(count - 1) + warn


## `at` kept inside the hall (a stamp's half off its walls).
func _in_hall(at: Vector3) -> Vector3:
	var hall := k.hall().grow(-k.tune(&"kadr/stamp_size") * 0.5)
	return Vector3(clampf(at.x, hall.position.x, hall.end.x), 0.0, clampf(at.z, hall.position.y, hall.end.y))


func _room() -> Node:
	var room := Rivet.room_of(k)
	return room if room != null else k.get_parent()


## `thing` of his into the hall, at his time: slowed, what he has laid and what he counts to go on together.
func _lay(thing: Node) -> void:
	_room().add_child(thing)
	WorldTime.follow(thing, k)


## A stamp's red: kadr/stamp_warn at the wave's tempo, never shorter than escape_sec() - a stamp appearing over
## the hero leaves him time to run out at a plain run.
func stamp_warn() -> float:
	return maxf(k.quick(&"kadr/stamp_warn"), escape_sec())


## The hero's run out of a plate centred on him, its corner the farthest way (the plate's half-diagonal and his
## body, at his base run - not his bought speed), plus kadr/stamp_react to see it.
func escape_sec() -> float:
	var run := maxf(Tuning.base(&"player/speed", Player.TUNING_DEFAULTS[&"player/speed"]), 0.1)
	var out := k.tune(&"kadr/stamp_size") * 0.5 * sqrt(2.0) + Player.BODY_RADIUS
	return out / run + maxf(k.tune(&"kadr/stamp_react"), 0.0)


## One stamp on the plate round `at`, its outline `warn` long (stamp_warn()).
func stamp_at(at: Vector3, warn: float = -1.0, damage: float = -1.0) -> Node3D:
	var size := k.tune(&"kadr/stamp_size")
	at = off_gaps(at)
	var stamp: STAMP = STAMP.new().setup(k, at, Vector2(size, size), stamp_warn() if warn < 0.0 else warn,
		k.tune(&"kadr/stamp_damage") if damage < 0.0 else damage, k.tune(&"kadr/refusal_sec")) as STAMP
	if _stamp_materials.size() == 2:
		stamp.head_material = _stamp_materials[0]
		stamp.ink_material = _stamp_materials[1]
	_lay(stamp)
	return stamp


## `at` with its plate off the gaps of the crossed lines on their way: set out along each such line to its gap's
## nearer edge (the other one where the hall ends).
func off_gaps(at: Vector3) -> Vector3:
	var half := k.tune(&"kadr/stamp_size") * 0.5
	var hall := k.hall().grow(-half)
	for node: Node in k.get_tree().get_nodes_in_group(RESOLUTION.GROUP):
		var line := node as RESOLUTION
		if line == null or not line.crossed or line.is_queued_for_deletion():
			continue
		var along_z := line.along_z
		var centre := line.gap_at
		var clear := line.gap * 0.5 + half
		var on := at.x if along_z else at.z
		if absf(on - centre) >= clear:
			continue
		var low := hall.position.x if along_z else hall.position.y
		var high := hall.end.x if along_z else hall.end.y
		var near := centre - clear if on < centre else centre + clear
		if near < low or near > high:
			near = centre + clear if on < centre else centre - clear
		if along_z:
			at.x = near
		else:
			at.z = near
	return at


## «Визирование»: a row of stamps - from his desk to the hero, or across him.
func _visa(across: bool) -> float:
	var count := maxi(roundi(k.tune(&"kadr/visa_count")), 1)
	var step := k.tune(&"kadr/visa_step")
	var gap := k.quick(&"kadr/visa_gap")
	var hero := _hero_spot()
	var way := hero - Flat.of(k.global_position)
	way = way.normalized() if way.length() > 0.01 else k.facing
	var spots: Array[Vector3] = []
	if across:
		var side := way.cross(Vector3.UP).normalized()
		for i in count:
			spots.append(hero + side * (float(i) - float(count - 1) * 0.5) * step)
	else:
		var start := k.desk_front() + way * 0.6
		# The row's end on the hero (or past him when he is far).
		var reach := maxf(start.distance_to(hero), step * float(count - 1))
		for i in count:
			spots.append(start + way * reach * float(i) / maxf(float(count - 1), 1.0))
	for i in count:
		var at := _in_hall(spots[i])
		_after(gap * float(i), func() -> void: stamp_at(at))
	return gap * float(count - 1) + stamp_warn()


## A fan of sheets from each of `origins` on the hero: its lines red kadr/sheet_warn, then flung.
func _fan(origins: Array[Vector3]) -> void:
	var count := maxi(roundi(k.tune(&"kadr/sheet_count")), 1)
	var arc := deg_to_rad(k.tune(&"kadr/sheet_arc"))
	var hero := _hero_spot()
	var starts := PackedVector3Array()
	var ends := PackedVector3Array()
	var shots: Array[Array] = []
	for origin in origins:
		var aim := hero - origin
		aim = aim.normalized() if aim.length() > 0.01 else k.facing
		for i in count:
			var turn := (float(i) / maxf(float(count - 1), 1.0) - 0.5) * arc if count > 1 else 0.0
			var way := aim.rotated(Vector3.UP, turn)
			starts.append(origin + Vector3(0.0, Telegraph.FLOOR_Y, 0.0))
			ends.append(origin + way * FAN_LENGTH + Vector3(0.0, Telegraph.FLOOR_Y, 0.0))
			shots.append([origin, way])
	_fan_mark.show_lines(starts, ends, 0.12, Telegraph.ALPHA_ZONE)
	Events.sfx.emit(&"kadr_sheets_windup", k.global_position)
	_after(k.quick(&"kadr/sheet_warn"), func() -> void: _fling(shots))


func _fling(shots: Array[Array]) -> void:
	_fan_mark.clear()
	if not k.is_inside_tree():
		return
	var exclude: Array[RID] = [k.get_rid()]
	if k.hurtbox != null:
		exclude.append(k.hurtbox.get_rid())
	for shot in shots:
		var from: Vector3 = shot[0]
		var sheet: SHEET = SHEET.new()
		sheet.setup(k, from + Vector3(0.0, SHEET_HEIGHT, 0.0), shot[1] as Vector3, k.tune(&"kadr/sheet_speed"), k.tune(&"kadr/sheet_damage"), exclude, Rivet.room_of(k))
		sheet.paper_material = _paper
		_lay(sheet)
	Events.sfx.emit(&"kadr_sheets", k.global_position)


# --- «Подпишите здесь» ---------------------------------------------------------------------

func _begin_sign() -> void:
	signs += 1
	escaped = false
	sign_stage = Sign.WINDUP
	sign_left = k.quick(&"kadr/sign_windup")
	Events.sfx.emit(&"kadr_sign_windup", k.global_position)
	k.say(LINES.one("KADR_SIGN_%d", k.rng), k.tune(&"kadr/line_sec"))


func _tick_sign(delta: float) -> void:
	var hero := k.target as Node3D
	if sign_stage == Sign.WINDOW:
		return
	if hero != null and is_instance_valid(hero):
		_sign_mark.show_line(k.desk_front() + Vector3(0.0, Telegraph.FLOOR_Y, 0.0), Flat.of(hero.global_position) + Vector3(0.0, Telegraph.FLOOR_Y, 0.0), 0.5, Telegraph.ALPHA_ZONE)
	sign_left -= delta
	match sign_stage:
		Sign.WINDUP:
			if sign_left <= 0.0:
				sign_stage = Sign.PULL
				sign_left = k.tune(&"kadr/sign_sec")
				_winch(true)
		Sign.PULL:
			_pull(delta)
			if sign_stage == Sign.PULL and (sign_left <= 0.0 or _at_desk()):
				_end_pull()


## One tick of the pull: the hero drawn to the desk's front (walls hold him); a dash breaks it.
func _pull(delta: float) -> void:
	var hero := k.target as Player
	if hero == null:
		return
	if hero.is_dashing():
		escaped = true
		_end_pull()
		return
	if hero.is_seized():
		return
	var offset := k.desk_front() - Flat.of(hero.global_position)
	var step := minf(k.tune(&"kadr/sign_speed") * delta, offset.length())
	if step > 0.001:
		hero.move_and_collide(offset.normalized() * step)


## The winch heard as long as he pulls.
func _winch(on: bool) -> void:
	Events.sfx_loop.emit(&"kadr_sign_loop", k, on)


func _at_desk() -> bool:
	return k.has_live_target() and Flat.distance(k.target.global_position, k.desk_front()) <= 0.35


## The pull over: at the desk - the window and the stamp on him at its end; broke
## free (or held off) - the stamp at the desk, the chain on at once.
func _end_pull() -> void:
	_winch(false)
	_sign_mark.clear()
	var near := k.has_live_target() and k.distance_to_target() <= k.tune(&"kadr/sign_near") and not escaped
	if near:
		sign_stage = Sign.WINDOW
		sign_windows += 1
		var seconds := k.tune(&"kadr/sign_window")
		stamp_at(_hero_spot(), seconds, k.tune(&"kadr/sign_damage"))
		k.open_window(Kadrovik.SIGN, seconds)
		return
	sign_stage = Sign.NONE
	stamp_at(k.desk_front(), -1.0, k.tune(&"kadr/sign_damage"))
	k.step_over(0.0)


## The window's end (the stamp fell): the chain goes on.
func sign_over() -> void:
	sign_stage = Sign.NONE
	k.step_over(0.0)


# --- «По вызову», «Резолюция», «Архив» -------------------------------------------------------

func _call() -> void:
	calls += 1
	var clerks := _alive(Department)
	var courier := clerks.size() >= roundi(k.tune(&"kadr/call_cap"))
	if courier and not _alive(Courier).is_empty():
		return
	k.say(LINES.of(&"KADR_CALL_COURIER") if courier else LINES.one("KADR_CALL_%d", k.rng), k.tune(&"kadr/line_sec"))
	Events.sfx.emit(&"office_call", k.global_position)
	var scene := load(COURIER_SCENE_PATH if courier else DEPARTMENT_SCENE_PATH) as PackedScene
	var scenes: Array[PackedScene] = []
	for i in (1 if courier else maxi(roundi(k.tune(&"kadr/call_count")), 1)):
		scenes.append(scene)
	var waves := RoomWaves.running(k.get_tree() if k.is_inside_tree() else null)
	if waves != null:
		waves.send_in(scenes)
		return
	# No room's director (a test): they stand up round the hero.
	for i in scenes.size():
		var angle := TAU * float(i) / float(scenes.size())
		var at := _hero_spot() + Vector3(cos(angle), 0.0, sin(angle)) * CALL_RING
		var clerk := scenes[i].instantiate() as Enemy
		clerk.setup(k.target, k.room_nav)
		clerk.position = _in_hall(at)
		k.get_parent().add_child(clerk)


func _alive(script: Script) -> Array[Node]:
	var out: Array[Node] = []
	for node in k.get_tree().get_nodes_in_group(Groups.ENEMIES):
		var enemy := node as Enemy
		if enemy != null and is_instance_of(enemy, script) and enemy.health != null and not enemy.health.is_dead():
			out.append(enemy)
	return out


## He looks along the hall's z (else along its x).
func _faces_along_z() -> bool:
	return absf(k.facing.z) > absf(k.facing.x)


## The line from his end of the hall, its gap near the hero (along z: it goes along z, across the hall's x; else
## along x); the one across it - from the end away from the hero.
func _resolution(along_z: bool, crossed: bool = false) -> void:
	var hall := k.hall()
	var hero := _hero_spot()
	var gap := k.tune(&"kadr/res_gap_cross" if crossed else &"kadr/res_gap")
	var ahead := k.facing if along_z == _faces_along_z() else hero - Vector3(hall.get_center().x, 0.0, hall.get_center().y)
	var down := (ahead.z if along_z else ahead.x) >= 0.0
	var gap_at := clampf(hero.x + k.rng.randf_range(-3.0, 3.0), hall.position.x + gap, hall.end.x - gap) if along_z \
		else clampf(hero.z + k.rng.randf_range(-3.0, 3.0), hall.position.y + gap, hall.end.y - gap)
	k.say(LINES.one("KADR_RESOLUTION_%d", k.rng), k.tune(&"kadr/line_sec"))
	resolution = RESOLUTION.new().setup(k, hall, along_z, 1.0 if down else -1.0, gap_at, gap, k.fast(&"kadr/res_speed"),
		k.quick(&"kadr/res_warn"), k.tune(&"kadr/res_damage"), k.tune(&"kadr/res_knock")) as RESOLUTION
	resolution.hero = k.target
	resolution.crossed = crossed
	_lay(resolution)


func _archive_back() -> void:
	var hero := _hero_spot()
	var way := hero - Flat.of(k.global_position)
	way = way.normalized() if way.length() > 0.01 else k.facing
	var side := way.cross(Vector3.UP).normalized()
	var count := maxi(roundi(k.tune(&"kadr/archive_back")), 1)
	var spots: Array[Vector3] = []
	for i in count:
		spots.append(hero + way * 2.4 + side * (float(i) - float(count - 1) * 0.5) * 1.9)
	_archive(spots)


## A ring round the hero, its gap towards the desk (the pull's way through it).
func _archive_ring() -> void:
	var hero := _hero_spot()
	var to_desk := k.desk_front() - hero
	# At desk_front() itself the way to the desk is straight back to him.
	var base := atan2(to_desk.z, to_desk.x) if to_desk.length() > 0.01 else atan2(-k.facing.z, -k.facing.x)
	var count := maxi(roundi(k.tune(&"kadr/archive_ring")), 1)
	var radius := k.tune(&"kadr/archive_ring_radius")
	var spots: Array[Vector3] = []
	for i in count:
		var spot := _ring_spot_off_desk(hero, radius, base + TAU * (float(i) + 0.5) / float(count))
		if spot.is_finite():
			spots.append(spot)
	_archive(spots)


## The ring's spot at `angle` round `hero`, in the hall; one on his body (§8яэ.4: he sits, so he would stand in it) or
## on a desk of his slides along the ring, RING_SLIDE_DEG at a time either way, to the nearest clear of them by its
## footprint's corner. INF when none on the whole ring is.
func _ring_spot_off_desk(hero: Vector3, radius: float, angle: float) -> Vector3:
	var seat := Flat.of(k.global_position)
	var keep := k.body_radius + _pile_half() * sqrt(2.0)
	var step := deg_to_rad(RING_SLIDE_DEG)
	for i in int(180.0 / RING_SLIDE_DEG) + 1:
		for side: float in [1.0, -1.0]:
			var turned := angle + side * step * float(i)
			var spot := _in_hall(hero + Vector3(cos(turned), 0.0, sin(turned)) * radius)
			if Flat.distance(spot, seat) >= keep and not k.desks.covers(spot, _pile_half()):
				return spot
	return Vector3.INF


## Half a pile's side on the floor.
func _pile_half() -> float:
	return k.tune(&"kadr/archive_radius") * FallingChunk.FOOTPRINT * 0.5


## Piles on `spots`, none on a desk.
func _archive(spots: Array[Vector3]) -> void:
	k.say(LINES.one("KADR_ARCHIVE_%d", k.rng), k.tune(&"kadr/line_sec"))
	Events.sfx.emit(&"kadr_archive_windup", _in_hall(spots[0]) if not spots.is_empty() else k.global_position)
	for at in spots:
		if k.desks.covers(_in_hall(at), _pile_half()):
			continue
		var pile := PILE.new().setup(k, _in_hall(at), k.quick(&"kadr/archive_warn"), k.tune(&"kadr/archive_damage"),
			k.tune(&"kadr/archive_radius"), k.tune(&"kadr/archive_block"))
		_lay(pile)


## «Циркуляр»: a ring of sheets out of his desk, `delay` later (its red the same time
## before it goes). From section kadr/ring_gaps_from - or `gapped` (a series) - it has gaps.
func _circular(delay: float, gapped: bool = false) -> void:
	# His line once KADR_CIRCULAR_* has text (none yet: silent).
	var line := LINES.one("KADR_CIRCULAR_%d", k.rng)
	if delay <= 0.0 and line != "":
		k.say(line, k.tune(&"kadr/line_sec"))
	var gaps: Array[Vector2] = []
	if gapped or k.section >= roundi(k.tune(&"kadr/ring_gaps_from")):
		gaps = ring_gaps()
	var send := func() -> void:
		if not k.is_inside_tree():
			return
		var ring: CIRCULAR = CIRCULAR.new().setup(k, Flat.of(k.global_position), k.hall(), k.body_radius + 0.6, k.fast(&"kadr/ring_speed"),
			k.tune(&"kadr/ring_width"), k.quick(&"kadr/ring_warn"), k.tune(&"kadr/ring_damage"), k.tune(&"kadr/ring_knock"), gaps) as CIRCULAR
		ring.hero = k.target
		ring.paper_material = _paper
		_lay(ring)
		circulars.append(ring)
		Events.sfx.emit(&"kadr_ring_windup", k.global_position)
	if delay <= 0.0:
		send.call()
	else:
		_after(delay, send)


## A ring's gaps: kadr/ring_gaps arcs of kadr/ring_gap_deg, each at random in its own share of the arc from the
## farthest gap at one hand to the farthest at the other (_gap_side).
func ring_gaps() -> Array[Vector2]:
	var gaps: Array[Vector2] = []
	var count := gap_count()
	var half := deg_to_rad(k.tune(&"kadr/ring_gap_deg")) * 0.5
	var front := atan2(k.facing.z, k.facing.x)
	var from := front - _gap_side(front, -1.0)
	var to := front + _gap_side(front, 1.0)
	for i in count:
		var share := (float(i) + k.rng.randf()) / float(count)
		gaps.append(Vector2(lerpf(from, to, share), half))
	return gaps


## How far aside of `front` (radians) a gap goes at the hand `side`: half FRONT_ARC, less where it would meet a wall
## sooner than GAP_RUN (than the hall's end ahead in a shorter one).
func _gap_side(front: float, side: float) -> float:
	var enough := minf(GAP_RUN, _run_to_wall(front))
	var most := FRONT_ARC * 0.5
	var out := 0.0
	while out < most and _run_to_wall(front + side * deg_to_rad(minf(out + GAP_STEP_DEG, most))) >= enough:
		out = minf(out + GAP_STEP_DEG, most)
	return deg_to_rad(out)


## Metres from his seat along `angle` to the hall's wall.
func _run_to_wall(angle: float) -> float:
	var hall := k.hall()
	var at := Vector2(k.global_position.x, k.global_position.z)
	var way := Vector2.from_angle(angle)
	var length := INF
	if absf(way.x) > 0.001:
		length = ((hall.end.x if way.x > 0.0 else hall.position.x) - at.x) / way.x
	if absf(way.y) > 0.001:
		length = minf(length, ((hall.end.y if way.y > 0.0 else hall.position.y) - at.y) / way.y)
	return length


## A ring's gaps now: kadr/ring_gaps_early before «Взыскания» (KadrWave.LATE_FROM), kadr/ring_gaps from it.
func gap_count() -> int:
	var key := &"kadr/ring_gaps_early" if k.section < Kadrovik.WAVE.LATE_FROM else &"kadr/ring_gaps"
	return maxi(roundi(k.tune(key)), 0)


## «Циркуляр» in a series: kadr/burst_count rings (from «Взыскания» kadr/burst_count_late) kadr/burst_gap apart (no
## shorter than the dash's turn: each one dashed through), each with its own gaps; as many as the wave's `left`
## holds, two at least.
func _burst(left: float) -> float:
	var count := maxi(roundi(k.tune(&"kadr/burst_count_late" if k.section >= 2 else &"kadr/burst_count")), 1)
	var gap := maxf(k.tune(&"kadr/burst_gap"), 0.01)
	var warn := k.quick(&"kadr/ring_warn")
	var hold := k.quick(&"kadr/ring_hold")
	if left < 1000.0:
		var fits := 1 + floori(maxf(left - warn - hold, 0.0) / gap)
		count = clampi(fits, mini(2, count), count)
	for i in count:
		_circular(gap * float(i), true)
	return warn + gap * float(count - 1) + hold
