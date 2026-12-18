## Task 72 (design.md §8яэ.4, «Резолюция»; its base the Brigade's chain,
## BrigadeChain): the order's holographic line, wall to wall across the hall, goes
## from one end of it to the other at `speed`, a gap of `gap` metres in it. First
## for `warn` its red line where it starts (the gap seen); then it moves, red (it
## strikes): the hero it touches outside the gap takes `damage` and a push along
## its way - once in t2boss/chain_rehit at most (BrigadeChain.bite: the dash goes
## through it, the hero's i-frames). Past the far wall it is gone.
extends Node3D

const GROUP := &"kadr_resolutions"
const TAG := &"kadr_resolution"
## The hero touched within this of its line (his body and the line's half).
const REACH := 0.55
const WIDTH := 0.35
const TEXT := "РЕЗОЛЮЦИЯ: ОТКАЗАТЬ"
const LIFT := 1.2

var source: Node3D
## The hall in the world's XZ; the way it goes (+1 / -1 along `axis_z` or x).
var hall: Rect2 = Rect2()
var along_z: bool = true
var sign_way: float = 1.0
var speed: float = 4.0
var gap: float = 3.0
## The gap's centre along the line (the world's x when it moves along z).
var gap_at: float = 0.0
var warn: float = 0.8
var damage: float = 18.0
var knock: float = 7.0
## Where the line stands now (the world's z when it moves along z).
var front: float = 0.0
var hits: int = 0
## Task 79.6: one of the crossed two (its gap kadr/res_gap_cross; no stamp falls in it, KadrMoves.stamp_at).
var crossed: bool = false
## Whom it strikes (the Kadrovik's target).
var hero: Node3D

var _time: float = 0.0
var _telegraph: Telegraph
var _label: Label3D
var _room: WeakRef


func setup(p_source: Node3D, p_hall: Rect2, p_along_z: bool, p_sign: float, p_gap_at: float, p_gap: float, p_speed: float, p_warn: float, p_damage: float, p_knock: float) -> Node3D:
	source = p_source
	hall = p_hall
	along_z = p_along_z
	sign_way = 1.0 if p_sign >= 0.0 else -1.0
	gap_at = p_gap_at
	gap = maxf(p_gap, 0.0)
	speed = maxf(p_speed, 0.1)
	warn = maxf(p_warn, 0.0)
	damage = p_damage
	knock = p_knock
	front = _start()
	return self


func _start() -> float:
	if along_z:
		return hall.position.y + 0.3 if sign_way > 0.0 else hall.end.y - 0.3
	return hall.position.x + 0.3 if sign_way > 0.0 else hall.end.x - 0.3


func _end() -> float:
	if along_z:
		return hall.end.y if sign_way > 0.0 else hall.position.y
	return hall.end.x if sign_way > 0.0 else hall.position.x


func _ready() -> void:
	name = "KadrResolution"
	add_to_group(GROUP)
	top_level = true
	global_transform = Transform3D.IDENTITY
	_room = weakref(Rivet.room_of(self)) if Rivet.room_of(self) != null else null
	_telegraph = Telegraph.new()
	_telegraph.name = "Line"
	add_child(_telegraph)
	_label = Label3D.new()
	_label.name = "Order"
	_label.text = TEXT
	_label.font_size = 56
	_label.outline_size = 10
	_label.pixel_size = 0.01
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.modulate = Color(1.0, 0.3, 0.25)
	_label.outline_modulate = Color(0.12, 0.0, 0.0)
	add_child(_label)
	_draw()


## True while it moves (its warning over).
func is_moving() -> bool:
	return _time >= warn


## The gap's centre in the world now (on the floor).
func gap_point() -> Vector3:
	return Vector3(gap_at, 0.0, front) if along_z else Vector3(front, 0.0, gap_at)


## Where the line will stand `seconds` from now.
func front_in(seconds: float) -> float:
	var moving := maxf(_time + seconds - maxf(warn, _time), 0.0)
	return front + sign_way * speed * moving


func _physics_process(delta: float) -> void:
	delta = WorldTime.delta(self, delta)
	if _room != null and (_room.get_ref() == null or (_room.get_ref() as Node).is_queued_for_deletion()):
		queue_free()
		return
	_time += delta
	if _time >= warn:
		front += sign_way * speed * delta
		_strike()
	_draw()
	if (sign_way > 0.0 and front >= _end()) or (sign_way < 0.0 and front <= _end()):
		queue_free()


## Its two pieces: wall to the gap, the gap to the wall.
func pieces() -> Array[PackedVector3Array]:
	var low := hall.position.x if along_z else hall.position.y
	var high := hall.end.x if along_z else hall.end.y
	var out: Array[PackedVector3Array] = []
	for span: Vector2 in [Vector2(low, gap_at - gap * 0.5), Vector2(gap_at + gap * 0.5, high)]:
		if span.y - span.x < 0.05:
			continue
		var a := Vector3(span.x, Telegraph.FLOOR_Y, front) if along_z else Vector3(front, Telegraph.FLOOR_Y, span.x)
		var b := Vector3(span.y, Telegraph.FLOOR_Y, front) if along_z else Vector3(front, Telegraph.FLOOR_Y, span.y)
		out.append(PackedVector3Array([a, b]))
	return out


func _draw() -> void:
	var starts := PackedVector3Array()
	var ends := PackedVector3Array()
	for piece in pieces():
		starts.append(piece[0])
		ends.append(piece[1])
	_telegraph.show_lines(starts, ends, WIDTH, Telegraph.ALPHA_STRONG if is_moving() else Telegraph.ALPHA_ZONE)
	var low := hall.position.x if along_z else hall.position.y
	var middle := (low + gap_at - gap * 0.5) * 0.5
	_label.position = Vector3(middle, LIFT, front) if along_z else Vector3(front, LIFT, middle)


## The hero within REACH of the line, outside its gap: bitten (BrigadeChain.bite).
func _strike() -> void:
	if is_instance_valid(hero) and hero.is_inside_tree():
		_touch(hero)


## `player` touched by the line now: the hit.
func _touch(player: Node3D) -> void:
	var box := player.get_node_or_null(^"Hurtbox") as Hurtbox
	if box == null:
		return
	var at := player.global_position
	var across := at.z if along_z else at.x
	var along := at.x if along_z else at.z
	if absf(across - front) > REACH or absf(along - gap_at) <= gap * 0.5:
		return
	var way := Vector3(0.0, 0.0, sign_way) if along_z else Vector3(sign_way, 0.0, 0.0)
	var friction := Tuning.f(&"player/friction", 60.0)
	var hit := HitInfo.make(damage, HitInfo.KIND_CONTACT, source if is_instance_valid(source) else self, way, sqrt(2.0 * friction * maxf(knock, 0.0)), TAG)
	if BrigadeChain.bite(box, hit, self):
		hits += 1
		Events.sfx.emit(&"chain_lash", at)
