## Task 72 (design.md §8яэ.4): the Kadrovik's attacks - each only hurts the hero
## (the author: «не нужно бафать ГГ штампом»). run(step) begins one and returns
## how long the chain waits for it (its own telegraph and blow; -1 while it holds
## the chain itself - «Подпишите здесь»). Their bases are the game's own:
## - «Печать» (stamp, stamp_gap): KadrStamp - the press's plate and blow, the
##   «ОТКАЗАНО» print after it;
## - «Визирование» (visa, visa_across): kadr/visa_count stamps in a row from his
##   desk to the hero, or across the hero (the gap between the two fans);
## - «Листы дела» (sheets, sheets_cross): a fan of KadrSheet (the typist's letters);
##   crossed - two fans from the desk's corners on the hero;
## - «Подпишите здесь» (sign): the shredder's pull to the desk; there, the window
##   (kadr/sign_window) and the stamp on him; a dash out - no window, the stamp falls
##   at the desk;
## - «Опечатать» (seal): his line of the file, then F silent (KadrSeal);
## - «По вызову» (call): a three of «Отдел» by the hall's ways (the chief's call,
##   WaveDirector.send_in); a courier while his clerks live (none in «Приказ»);
## - «Резолюция» (resolution): KadrResolution, the line with its gap;
## - «Архив» (archive_back, archive_ring): the Trio's collapse's chunks (BossChunk)
##   behind the hero, or round him with a gap towards the desk.
extends RefCounted

const STAMP := preload("res://enemies/kadr_stamp.gd")
const SHEET := preload("res://enemies/kadr_sheet.gd")
const RESOLUTION := preload("res://enemies/kadr_resolution.gd")
const LINES := preload("res://enemies/kadr_lines.gd")
const DEPARTMENT_SCENE_PATH := "res://enemies/department.tscn"
const COURIER_SCENE_PATH := "res://enemies/courier.tscn"
const SHEET_HEIGHT := 1.0
const FAN_LENGTH := 6.0
const CALL_RING := 4.0
const CORNER := 1.4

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
var resolution: Node3D
## Delayed parts of the steps: [{left, do: Callable}].
var _later: Array[Dictionary] = []
## Engineering §7: his stamps' and sheets' materials, made as his fight is built.
var _stamp_materials: Array[StandardMaterial3D] = []
var _paper: StandardMaterial3D
var _fan_mark: Telegraph
var _sign_mark: Telegraph


func _init(kadrovik: Kadrovik) -> void:
	k = kadrovik


## Engineering §7: the stamps' and the sheets' materials made as the fight is built.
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
	_later.clear()
	if _fan_mark != null:
		_fan_mark.clear()
	if _sign_mark != null:
		_sign_mark.clear()


func run(step: StringName) -> float:
	match step:
		&"stamp":
			stamp_at(_hero_spot())
			return k.tune(&"kadr/stamp_warn")
		&"stamp_gap":
			var at := _hero_spot()
			if is_instance_valid(resolution) and resolution.is_inside_tree():
				var front: float = resolution.call(&"front_in", k.tune(&"kadr/stamp_warn"))
				var gap := float(resolution.get(&"gap_at"))
				at = Vector3(gap, 0.0, front) if bool(resolution.get(&"along_z")) else Vector3(front, 0.0, gap)
			stamp_at(_in_hall(at))
			return k.tune(&"kadr/stamp_warn")
		&"visa":
			return _visa(false)
		&"visa_across":
			return _visa(true)
		&"sheets":
			_fan([k.flat(k.global_position)])
			return k.tune(&"kadr/sheet_warn")
		&"sheets_cross":
			var side := k.facing.cross(Vector3.UP).normalized() * CORNER
			_fan([k.flat(k.global_position) - side, k.flat(k.global_position) + side])
			return k.tune(&"kadr/sheet_warn")
		&"sign":
			_begin_sign()
			return -1.0
		&"seal":
			k.say(LINES.seal_line(k.rng, LINES.now_of(k)), k.tune(&"kadr/read_sec"))
			_after(k.tune(&"kadr/seal_windup"), func() -> void: KadrSeal.seal(k, k.tune(&"kadr/seal_sec")))
			return k.tune(&"kadr/seal_windup")
		&"call":
			if k.section >= 3:
				return 0.0
			_call()
			return k.tune(&"kadr/call_hold")
		&"resolution":
			_resolution()
			return k.tune(&"kadr/res_warn") + k.tune(&"kadr/res_lead")
		&"archive_back":
			_archive_back()
			return k.tune(&"kadr/archive_hold")
		&"archive_ring":
			_archive_ring()
			return k.tune(&"kadr/archive_hold")
	return 0.0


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
	return k.flat(k.target.global_position) if k.has_live_target() else k.desk_front()


## `at` kept inside the hall (a stamp's half off its walls).
func _in_hall(at: Vector3) -> Vector3:
	var hall := k.hall().grow(-k.tune(&"kadr/stamp_size") * 0.5)
	return Vector3(clampf(at.x, hall.position.x, hall.end.x), 0.0, clampf(at.z, hall.position.y, hall.end.y))


func _room() -> Node:
	var room := Rivet.room_of(k)
	return room if room != null else k.get_parent()


## One stamp on the plate round `at`, its outline `warn` long (kadr/stamp_warn).
func stamp_at(at: Vector3, warn: float = -1.0, damage: float = -1.0) -> Node3D:
	var size := k.tune(&"kadr/stamp_size")
	var stamp: Node3D = STAMP.new().setup(k, at, Vector2(size, size), k.tune(&"kadr/stamp_warn") if warn < 0.0 else warn,
		k.tune(&"kadr/stamp_damage") if damage < 0.0 else damage, k.tune(&"kadr/refusal_sec"), k.tune(&"kadr/refusal_damage"), k.tune(&"kadr/refusal_tick"))
	if _stamp_materials.size() == 2:
		stamp.set(&"head_material", _stamp_materials[0])
		stamp.set(&"ink_material", _stamp_materials[1])
	_room().add_child(stamp)
	return stamp


## «Визирование»: a row of stamps - from his desk to the hero, or across him.
func _visa(across: bool) -> float:
	var count := maxi(roundi(k.tune(&"kadr/visa_count")), 1)
	var step := k.tune(&"kadr/visa_step")
	var gap := k.tune(&"kadr/visa_gap")
	var hero := _hero_spot()
	var way := hero - k.flat(k.global_position)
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
	return gap * float(count - 1) + k.tune(&"kadr/stamp_warn")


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
	_after(k.tune(&"kadr/sheet_warn"), func() -> void: _fling(shots))


func _fling(shots: Array[Array]) -> void:
	_fan_mark.clear()
	if not k.is_inside_tree():
		return
	var exclude: Array[RID] = [k.get_rid()]
	if k.hurtbox != null:
		exclude.append(k.hurtbox.get_rid())
	for shot in shots:
		var from: Vector3 = shot[0]
		var sheet: Node3D = SHEET.new()
		sheet.call(&"setup", k, from + Vector3(0.0, SHEET_HEIGHT, 0.0), shot[1], k.tune(&"kadr/sheet_speed"), k.tune(&"kadr/sheet_damage"), exclude, Rivet.room_of(k))
		sheet.set(&"paper_material", _paper)
		_room().add_child(sheet)
	Events.sfx.emit(&"typist_burst", k.global_position)


# --- «Подпишите здесь» ---------------------------------------------------------------------

func _begin_sign() -> void:
	signs += 1
	escaped = false
	sign_stage = Sign.WINDUP
	sign_left = k.tune(&"kadr/sign_windup")
	k.say(LINES.one("KADR_SIGN_%d", k.rng), k.tune(&"kadr/line_sec"))


func _tick_sign(delta: float) -> void:
	var hero := k.target as Node3D
	if sign_stage == Sign.WINDOW:
		return
	if hero != null and is_instance_valid(hero):
		_sign_mark.show_line(k.desk_front() + Vector3(0.0, Telegraph.FLOOR_Y, 0.0), k.flat(hero.global_position) + Vector3(0.0, Telegraph.FLOOR_Y, 0.0), 0.5, Telegraph.ALPHA_ZONE)
	sign_left -= delta
	match sign_stage:
		Sign.WINDUP:
			if sign_left <= 0.0:
				sign_stage = Sign.PULL
				sign_left = k.tune(&"kadr/sign_sec")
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
	var offset := k.desk_front() - k.flat(hero.global_position)
	var step := minf(k.tune(&"kadr/sign_speed") * delta, offset.length())
	if step > 0.001:
		hero.move_and_collide(offset.normalized() * step)


func _at_desk() -> bool:
	return k.has_live_target() and k.flat_distance(k.target.global_position, k.desk_front()) <= 0.35


## The pull over: at the desk - the window and the stamp on him at its end; broke
## free (or held off) - the stamp at the desk, the chain on at once.
func _end_pull() -> void:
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
	var scene := load(COURIER_SCENE_PATH if courier else DEPARTMENT_SCENE_PATH) as PackedScene
	var scenes: Array[PackedScene] = []
	for i in (1 if courier else maxi(roundi(k.tune(&"kadr/call_count")), 1)):
		scenes.append(scene)
	var waves := _waves()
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
	for node in k.get_tree().get_nodes_in_group(Enemy.GROUP):
		var enemy := node as Enemy
		if enemy != null and is_instance_of(enemy, script) and enemy.health != null and not enemy.health.is_dead():
			out.append(enemy)
	return out


func _waves() -> WaveDirector:
	for node in k.get_tree().get_nodes_in_group(WaveDirector.GROUP):
		var director := node as WaveDirector
		if director != null and director.is_running():
			return director
	return null


## The line from the hall's end away from the hero, its gap near him.
func _resolution() -> void:
	var hall := k.hall()
	var hero := _hero_spot()
	var down := hero.z >= hall.get_center().y
	var gap := k.tune(&"kadr/res_gap")
	var gap_at := clampf(hero.x + k.rng.randf_range(-3.0, 3.0), hall.position.x + gap, hall.end.x - gap)
	k.say(LINES.one("KADR_RESOLUTION_%d", k.rng), k.tune(&"kadr/line_sec"))
	resolution = RESOLUTION.new().setup(k, hall, true, 1.0 if down else -1.0, gap_at, gap, k.tune(&"kadr/res_speed"),
		k.tune(&"kadr/res_warn"), k.tune(&"kadr/res_damage"), k.tune(&"kadr/res_knock"))
	resolution.set(&"hero", k.target)
	_room().add_child(resolution)


func _archive_back() -> void:
	var hero := _hero_spot()
	var way := hero - k.flat(k.global_position)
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
	var base := atan2(to_desk.z, to_desk.x) if to_desk.length() > 0.01 else 0.0
	var count := maxi(roundi(k.tune(&"kadr/archive_ring")), 1)
	var radius := k.tune(&"kadr/archive_ring_radius")
	var spots: Array[Vector3] = []
	for i in count:
		var angle := base + TAU * (float(i) + 0.5) / float(count)
		spots.append(hero + Vector3(cos(angle), 0.0, sin(angle)) * radius)
	_archive(spots)


func _archive(spots: Array[Vector3]) -> void:
	k.say(LINES.one("KADR_ARCHIVE_%d", k.rng), k.tune(&"kadr/line_sec"))
	var room := _room()
	for at in spots:
		var pile := BossChunk.new().setup(k, _in_hall(at), k.tune(&"kadr/archive_warn"), k.tune(&"kadr/archive_damage"),
			k.tune(&"kadr/archive_radius"), k.tune(&"kadr/archive_block"))
		room.add_child(pile)

