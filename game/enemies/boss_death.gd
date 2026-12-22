## Task 54 (the author, 14 Dec 2026: «сейчас трехликая убегает - давай сделаем что она
## просто умирает на месте, добавим ей анимацию смерти и все»; rules §7а.9): the Trio's
## death where her last blow found her - out of boss.gd, which holds it (Boss._death).
## Before, the finale's glitch over, she was dragged across the room to its rubbish
## chute and sank into it.
##
## Now: through the finale's glitch (boss/fall_glitch, as it was) she turns her face
## to the hero - she falls on her back, away from him; where a wall, a column or a pit
## is behind her - or the hero, in the way round it - to the nearest heading with
## free floor (HEADINGS). The glitch over,
## her death's clip (BossLook.play_death; the stand-in's capsule goes over onto its
## back) in boss/death_sec; her eyes dark, no word over her. Down: Boss.fell and
## Events.boss_fell as ever, her health to nought, and her figure stays lying in the
## room as her body (leave_body: under the arena's Geometry - it goes with the room, as
## a puddle of fire does), she herself gone as every dead enemy. Nothing of hers pushes
## or hurts from her last blow on (Boss._begin_fall: her blows and chunks off, her wet
## zones and boiling water dried, her body's shape off; her creeps gone with it -
## dismiss_creeps). Her hips on the floor: the shake and the thud of it (LAND_SOUND).
## Her trophy (§8щ.1) lies by her body, not in it: trophy_spot.
## No class_name: preload("res://enemies/boss_death.gd").
extends RefCounted

## Her body in the room (and CharacterVisual.CORPSES_GROUP, as every corpse).
const BODY_GROUP := &"trio_body"
## Her heads in her lines' keys (BOSS_FALL_<HEAD>_<N> here, BOSS_REMEMBER_<HEAD>_<N> of her entrance).
const HEADS: Dictionary[StringName, String] = {Boss.COOK: "COOK", Boss.CLEANER: "CLEANER", Boss.CONCIERGE: "WARDEN"}
const BODY_NAME := "TrioBody"
## Her lying body from the spot she stood on, m (measured on her figure, her death's
## last pose: her soles stay where she stood, her hips 1.2 m behind it): her toes
## this far before it, her head's far edge this far behind it; her arms out to her
## sides, this far behind it and this far out.
const BODY_FRONT := 0.1
const BODY_BACK := 2.7
const ARMS_BACK := 1.9
const ARMS_OUT := 1.55
## The floor her fall wants free: FREE_STEPS points behind her, FREE_STEP apart, and
## one under each arm (ARMS_FREE out), FREE_RADIUS round each (RoomLayout.is_free:
## walls, columns, the shaft, hatches).
const FREE_STEP := 0.5
const FREE_STEPS := 5
const ARMS_FREE := 1.0
const FREE_RADIUS := 0.5
## The headings tried, degrees off her face to the hero, the nearest first.
const HEADINGS: Array[float] = [0.0, 45.0, -45.0, 90.0, -90.0, 135.0, -135.0, 180.0]
## Her trophy's aims round her body (x: to her side, y: before her, m): before her
## soles first, then beside them, beside her legs; the spot taken keeps TROPHY_CLEAR
## off her body's lines (her spine's, her arms') and HERO_CLEAR off the hero (it lay
## under his feet as he stood before her).
const TROPHY_AIMS: Array[Vector2] = [
	Vector2(0.0, 1.3), Vector2(1.3, 0.9), Vector2(-1.3, 0.9), Vector2(1.5, -0.4), Vector2(-1.5, -0.4), Vector2(0.0, 2.4),
]
const TROPHY_CLEAR := 1.1
const HERO_CLEAR := 1.0
## A heading that lays her on the hero counts this many free points less.
const HERO_UNDER := 3.0
## The share of her fall at which her hips hit the floor (1.2 s of the clip), and
## the shake of it (her collapse's is 0.45, her crash's 0.35).
const LANDS_AT := 0.62
const LAND_SHAKE := 0.2
## The thud of her body on the floor, at that moment (task 54's tail, the lead; no
## sound of the chute she no longer goes down). EnemySfx's id: the files of a heavy
## body slammed into concrete (wall_slam), at a boss's level.
const LAND_SOUND := &"trio_body_fall"
## Task 100: her last words - each head's lines, and where the save keeps the one it said last.
const FALL_LINES := 4
const SAVE_WHO := &"boss"
const FALL_LAST := "fall_last_"
## Her line's width for them, px of its font (t100's frames: 49 signs in one line were 14 m, past the
## frame's edge with her by a side wall; in two lines 9.5 m), the lines growing up off her title.
const FALL_LINE_WIDTH := 1000.0
## Task 109 (the scriptwriter's t98 §1.4, the author's «да»): her room's boards answer her death as
## the Brigade's answers its fall («ПЛАН СОРВАН», Brigade.FALL_TEXT): this line still on them, their
## light flashing this long (the Brigade's PLAN_DONE_FLASH) - as her hips hit the floor, with the thud.
const BOARD_TEXT := &"LED_BOSS1_DOWN"
const BOARD_FLASH := 1.2

var b: Boss
## Where her face looks as she falls (flat, unit); zero before her last blow.
var front: Vector3 = Vector3.ZERO
## True once she lies.
var down: bool = false
var _from: Vector3 = Vector3.ZERO
var _fall_sec: float = -1.0
var _fallen: float = 0.0
var _landed: bool = false
var _tilt_from: float = 0.0


func _init(host: Boss) -> void:
	b = host


## Her last blow: her creeps gone, the heading of her fall chosen.
func begin() -> void:
	dismiss_creeps()
	_from = b.facing
	var wish := _from
	if b.has_live_target():
		var to := Flat.of(b.target.global_position - b.global_position)
		if to.length() > 0.2:
			wish = to.normalized()
	front = _free_front(wish)


## `wish`, or the heading nearest it with the floor behind her free and the hero
## not under her: by the free points of FREE_STEPS and her arms' two, less
## HERO_UNDER where he would stand within HERO_CLEAR of her lying body.
func _free_front(wish: Vector3) -> Vector3:
	var arena := b.get_tree().get_first_node_in_group(Groups.ARENA) as Arena
	if arena == null or arena.layout == null:
		return wish
	var hero := b.target.global_position if b.has_live_target() else Vector3.INF
	var best := wish
	var most := -INF
	for degrees in HEADINGS:
		var way := wish.rotated(Vector3.UP, deg_to_rad(degrees))
		var side := way.cross(Vector3.UP)
		var points: Array[Vector3] = [-way * ARMS_BACK + side * ARMS_FREE, -way * ARMS_BACK - side * ARMS_FREE]
		for step in FREE_STEPS:
			points.append(-way * FREE_STEP * (step + 1))
		var free := 0.0
		for point in points:
			var at := arena.to_local(b.global_position + point)
			if arena.layout.is_free(Vector2(at.x, at.z), FREE_RADIUS):
				free += 1.0
		var whole := is_equal_approx(free, float(points.size()))
		if hero != Vector3.INF and off_body(hero, way) < HERO_CLEAR:
			free -= HERO_UNDER
			whole = false
		if free > most:
			most = free
			best = way
		if whole:
			break
	return best


## Task 54's tail (the lead): with her last blow her creeps hurt no more - her
## whistle's and her check's, the phantoms come with them, the ones going out at her
## change. Gone the way they went when she was down (the director's _drop_strays:
## freed - no death of theirs, so no kill of the hero's in the run's record, no
## body); stilled first: a creep ticked later in this very tick lands no blow.
func dismiss_creeps() -> void:
	for node in b.get_tree().get_nodes_in_group(Groups.ENEMIES):
		if node == b or not node.has_meta(Boss.TENANT_META) or node.is_queued_for_deletion():
			continue
		node.set_physics_process(false)
		node.queue_free()


## Task 100 (the author: «фразы трехликой ок»; the scriptwriter's t98, variant A): her last words at
## her last blow - the head in front as the finale's drum stops (head_at_stop) says one of its
## FALL_LINES (BOSS_FALL_<HEAD>_<N>, HEADS' names) at random, never the one that head
## said at her last death ([talks] boss/fall_last_<head>, as the entrance's short one keeps its);
## over her for boss/fall_line_sec - the glitch and her fall, she is gone with it.
func last_words() -> void:
	var head := head_at_stop()
	var key := FALL_LAST + String(head)
	var last := MetaStore.talk_value(SAVE_WHO, key, 0)
	var pool: Array[int] = []
	for n in range(1, FALL_LINES + 1):
		if n != last:
			pool.append(n)
	var line := pool[randi() % pool.size()]
	MetaStore.set_talk_value(SAVE_WHO, key, line)
	if b._line != null:
		b._line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b._line.width = FALL_LINE_WIDTH
		b._line.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	b._figure.say(Strings.of(StringName("BOSS_FALL_%s_%d" % [HEADS[head], line])), b.tune(&"boss/fall_line_sec"))


## The head whose face looks forward as the finale's drum stops: its turn at her last blow and
## boss/anim_spins over the glitch (_animate_finale); the face nearest it, her persona's on a tie.
func head_at_stop() -> StringName:
	var stop: float = b._figure._head_from + TAU * b.tune(&"boss/anim_spins")
	var best := b.persona
	var nearest := _off_face(stop, best)
	for head in Boss.PERSONAS:
		var off := _off_face(stop, head)
		if off < nearest - 0.001:
			nearest = off
			best = head
	return best


func _off_face(drum: float, head: StringName) -> float:
	return absf(wrapf(drum - float(b._figure._face_turn(head)), -PI, PI))


## Through the finale's glitch, `share` of it over: she turns to her fall's heading.
func turn(share: float) -> void:
	if front == Vector3.ZERO or _from == Vector3.ZERO:
		return
	var now := lerp_angle(atan2(_from.x, _from.z), atan2(front.x, front.z), smoothstep(0.0, 1.0, share))
	b.face(Vector3(sin(now), 0.0, cos(now)))


## The glitch over: a tick of her fall. True once she lies.
func tick(delta: float) -> bool:
	if down:
		return true
	if _fall_sec < 0.0:
		_start()
	_fallen += delta
	var share := clampf(_fallen / _fall_sec, 0.0, 1.0)
	if b.look == null and b.visual != null:
		# The stand-in: the capsule over onto its back, lying on the floor.
		b.visual.rotation.x = lerpf(_tilt_from, PI * 0.5, share * share)
		b.visual.position.y = b.body_radius * share * share
	if not _landed and share >= LANDS_AT:
		_landed = true
		Events.camera_shake_requested.emit(LAND_SHAKE)
		Events.sfx.emit(LAND_SOUND, b.global_position)
		boards_answer()
	down = share >= 1.0
	return down


## Task 109: every board of her room - its notices (LED_BOSS1_*: «ПОСТОРОННЕМУ ЯВИТЬСЯ НА ВАХТУ»
## over her body before) stopped, BOARD_TEXT still on it till the room goes, its light flashing.
func boards_answer() -> void:
	var arena := b.get_tree().get_first_node_in_group(Groups.ARENA)
	if arena == null:
		return
	for node in b.get_tree().get_nodes_in_group(LedBoard.GROUP):
		var board := node as LedBoard
		if board != null and arena.is_ancestor_of(board):
			board.show_still(Strings.of(BOARD_TEXT))
			board.flash(BOARD_FLASH)


func _start() -> void:
	_fall_sec = maxf(b.tune(&"boss/death_sec"), 0.05)
	if front == Vector3.ZERO:
		front = b.facing
	b.face(front)
	b._paint(false)
	b._word.visible = false
	b._figure._sparks_on(false)
	b._figure._eyes_lit(&"")
	if b.look != null:
		b.look.play_death(_fall_sec)
	elif b.visual != null:
		_tilt_from = b.visual.rotation.x


## Her death: her figure stays lying in the room as her body. Null when she did
## not fall (killed some other way) or there is no room to hold it: no body then.
func leave_body() -> Node3D:
	if not down or b.visual == null:
		return null
	var arena := b.get_tree().get_first_node_in_group(Groups.ARENA) as Arena
	var room := arena.get_node_or_null(^"Geometry") as Node3D if arena != null else null
	if room == null:
		return null
	var body := Node3D.new()
	body.name = BODY_NAME
	body.add_to_group(BODY_GROUP)
	body.add_to_group(CharacterVisual.CORPSES_GROUP)
	room.add_child(body)
	body.global_transform = Transform3D(Basis.IDENTITY, b.global_position)
	b._end_flash()
	if b.look != null:
		b.look.lie_still()
	b.visual.reparent(body, true)
	body.reset_physics_interpolation()
	return body


## Where her trophy lies (the world): `spot_of` gives the free floor nearest a
## point (the director's upgrade_spot) - the first of TROPHY_AIMS whose spot is
## clear of her body and of the hero, else the clearest. Where she stands while
## she has not fallen.
func trophy_spot(spot_of: Callable) -> Vector3:
	if not down or front == Vector3.ZERO:
		return b.global_position
	var side := front.cross(Vector3.UP)
	var best := b.global_position
	var clearest := -INF
	var hero := b.target.global_position if b.has_live_target() else Vector3.INF
	for aim in TROPHY_AIMS:
		var spot: Vector3 = spot_of.call(b.global_position + front * aim.y + side * aim.x)
		var clear := off_body(spot)
		if hero != Vector3.INF:
			clear = minf(clear, Flat.distance(spot, hero) - HERO_CLEAR + TROPHY_CLEAR)
		if clear >= TROPHY_CLEAR:
			return spot
		if clear > clearest:
			clearest = clear
			best = spot
	return best


## How far `point` is from her lying body's lines (flat, m): her spine's from
## her soles to her head, her arms' from hand to hand; `way`: her face's heading
## (her fall's own by default).
func off_body(point: Vector3, way: Vector3 = Vector3.ZERO) -> float:
	if way == Vector3.ZERO:
		way = front
	var at := Flat.of(b.global_position)
	var flat := Flat.of(point)
	var side := way.cross(Vector3.UP)
	var spine := Geometry3D.get_closest_point_to_segment(flat, at + way * BODY_FRONT, at - way * BODY_BACK)
	var arms := Geometry3D.get_closest_point_to_segment(flat, at - way * ARMS_BACK - side * ARMS_OUT, at - way * ARMS_BACK + side * ARMS_OUT)
	return minf(flat.distance_to(spine), flat.distance_to(arms))
