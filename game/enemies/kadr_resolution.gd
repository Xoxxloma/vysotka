## The Kadrovik's «Резолюция» (§8яэ.4; as the Brigade's chain): a holographic line wall to wall crossing the hall at
## `speed` with a `gap` in it, red at its start for `warn`, then moving. The hero it touches outside the gap is
## bitten as by the Brigade's chain (HeroBite: damage, a push, once per t2boss/chain_rehit); past the far wall it is gone.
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
## One of the crossed two (its gap kadr/res_gap_cross; no stamp falls in it, KadrMoves.stamp_at).
var crossed: bool = false
## Whom it strikes (the Kadrovik's target).
var hero: Node3D:
	set(value):
		hero = value
		_hero_box = value.get_node_or_null(^"Hurtbox") as Hurtbox if is_instance_valid(value) else null
## The hero's Hurtbox child, taken as he is set (engineering §11.2: no search of the tree in a tick).
var _hero_box: Hurtbox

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
	Events.sfx.emit(&"kadr_resolution_windup", _label.global_position)


## True while it moves (its warning over).
func is_moving() -> bool:
	return _time >= warn


## Where the line will stand `seconds` from now.
func front_in(seconds: float) -> float:
	var moving := maxf(_time + seconds - maxf(warn, _time), 0.0)
	return front + sign_way * speed * moving


func _physics_process(delta: float) -> void:
	delta = WorldTime.delta(self, delta)
	if _room != null and (_room.get_ref() == null or (_room.get_ref() as Node).is_queued_for_deletion()):
		queue_free()
		return
	if _time <= warn and _time + delta >= warn:
		# On its order, which goes along the hall with it.
		Events.sfx_loop.emit(&"kadr_resolution_loop", _label, true)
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


## The hero within REACH of the line, outside its gap: bitten (HeroBite.bite).
func _strike() -> void:
	if is_instance_valid(hero) and hero.is_inside_tree():
		_touch(hero)


## `player` (the hero, his Hurtbox `_hero_box`) touched by the line now: the hit.
func _touch(player: Node3D) -> void:
	if not is_instance_valid(_hero_box):
		return
	var box := _hero_box
	var at := player.global_position
	var across := at.z if along_z else at.x
	var along := at.x if along_z else at.z
	if absf(across - front) > REACH or absf(along - gap_at) <= gap * 0.5:
		return
	var way := Vector3(0.0, 0.0, sign_way) if along_z else Vector3(sign_way, 0.0, 0.0)
	var friction := Tuning.f(&"player/friction", 60.0)
	var hit := HitInfo.make(damage, HitInfo.KIND_CONTACT, source if is_instance_valid(source) else self, way, sqrt(2.0 * friction * maxf(knock, 0.0)), TAG)
	if HeroBite.bite(box, hit, self):
		hits += 1
		Events.sfx.emit(&"kadr_resolution_hit", at)
