## Task 73.4 (the author on task-72: «мини-босс сейчас мертворожденный … 1 атака и
## УЛЬТРА медленная … добавить ему еще 3-4 атаки»; design.md «Начальник отдела»):
## the chief's moves past his chair's ram and his chair's turn, the game's own
## mechanics on his numbers (chief/*):
## - «Папки веером» (folders): chief/folder_volleys fans of chief/folder_count
##   folders over chief/folder_arc at the hero, each fan's lines red
##   chief/folder_warn (the next one chief/folder_gap after a throw), the second
##   fan between the first one's folders; a folder the typist's rivet;
## - «Выговор» (reprimand): the brute's «Наскок» as a grab - a red strip at the
##   hero chief/reprimand_windup (following him the first chief/reprimand_track),
##   a dash of chief/reprimand_length at most in chief/reprimand_sec through
##   bodies, then the loader's lift on him if he is in its reach (thrown behind,
##   chief/reprimand_damage);
## - «Стопка дел» (stack, task 75.3: the author «броски бумагой еще что то, он должен
##   быть опасным»): chief/stack_count stacks of files flung one after another
##   chief/stack_gap apart, each at where the hero will be chief/stack_warn later
##   (chief/stack_lead of his move); a red circle of chief/stack_radius under it
##   fills as it falls, then chief/stack_damage to the hero inside. The stacks fly
##   on while his chain goes on (the slam, the folders over them);
## - the dizziness over his head while his window lasts (after his pinball).
## Task 75.3, the folders: the fan's lines follow the hero (where he will be when a
## folder reaches him, chief/folder_lead of his move) until chief/folder_lock before
## the throw.
## ChiefOfDepartment calls it; no class_name: preload("res://enemies/chief_moves.gd").
extends RefCounted

const FOLDER := preload("res://enemies/chief_folder.gd")
const FOLDER_HEIGHT := 1.0
const FAN_LENGTH := 7.0
## The dash lands this far short of the hero's body (m), its body's radius besides.
const SHORT_OF_HIM := 0.3
const SHORTEST := 0.5
## His body in the dash passes these (as the brute's leap).
const THROUGH := Layers.PLAYER_BODY | Layers.ENEMY_BODY
const REPRIMAND_STRIP := 1.6
## The dizziness: stars round his head (pale; no signal colour).
const STARS := 4
const STAR_RING := 0.7
const STAR_TURNS := 1.6
const STAR_BELOW_LINE := 1.0
const STAR_COLOR := Color(0.92, 0.93, 0.95)

## «Стопка дел»: the stacks in the air at once at most; the box's size and its fall.
const STACK_POOL := 8
## The record writes it with his role: «chief_stack».
const STACK_TAG := &"stack"
const STACK_SIZE := Vector3(0.9, 0.45, 0.65)
const STACK_HEIGHT := 7.0
const STACK_FALL_SEC := 0.3
const STACK_LIE_SEC := 0.45

enum Move { NONE, FOLDERS, REPRIMAND_AIM, REPRIMAND_DASH, STACK }

var c: ChiefOfDepartment
var move: Move = Move.NONE
## Records (tests): fans flung, folders flung, reprimands begun, caught.
var fans: int = 0
var folders: int = 0
var reprimands: int = 0
var caught: int = 0
var _left: float = 0.0
var _volleys_left: int = 0
var _shots: Array[Array] = []
var _fan_mark: Telegraph
var _folder_material: StandardMaterial3D
var _from: Vector3 = Vector3.ZERO
var _direction: Vector3 = Vector3.FORWARD
var _length: float = 0.0
var _aimed: float = 0.0
var _flown: float = 0.0
var _dizzy: Node3D
var _dizzy_age: float = 0.0
## «Стопка дел»: stacks flung (tests), stacks that struck the hero; the ones left to
## fling; the pool's slots: {mark, box, at, left, lie}.
var stacks: int = 0
var stacks_struck: int = 0
var _stacks_left: int = 0
var _drops: Array[Dictionary] = []


func _init(chief: ChiefOfDepartment) -> void:
	c = chief


## Engineering §7: the folders' and the stars' materials made as his fight is built.
func warm() -> void:
	_folder_material = FOLDER.cardboard()
	_fan_mark = c.make_telegraph()
	_fan_mark.name = "FolderTelegraph"
	_dizzy = Node3D.new()
	_dizzy.name = "Dizzy"
	_dizzy.top_level = true
	# Shown at his head from its first frame (no glide from where it stood hidden).
	_dizzy.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_dizzy.visible = false
	var star := StandardMaterial3D.new()
	star.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	star.albedo_color = STAR_COLOR
	for i in STARS:
		var mesh := SphereMesh.new()
		mesh.radius = 0.17
		mesh.height = 0.34
		mesh.material = star
		var part := MeshInstance3D.new()
		part.name = "Star%d" % i
		part.mesh = mesh
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var angle := TAU * float(i) / float(STARS)
		part.position = Vector3(cos(angle), 0.0, sin(angle)) * STAR_RING
		_dizzy.add_child(part)
	c.add_child(_dizzy)
	var box_mesh := BoxMesh.new()
	box_mesh.size = STACK_SIZE
	box_mesh.material = _folder_material
	for i in STACK_POOL:
		var mark := c.make_telegraph()
		mark.name = "StackTelegraph%d" % i
		var box := MeshInstance3D.new()
		box.name = "Stack%d" % i
		box.mesh = box_mesh
		box.top_level = true
		box.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		box.visible = false
		c.add_child(box)
		_drops.append({"mark": mark, "box": box, "at": Vector3.ZERO, "left": -1.0, "lie": -1.0})


func busy() -> bool:
	return move != Move.NONE


## A stun, his death: what began is dropped.
func cancel() -> void:
	_stacks_left = 0
	if move == Move.REPRIMAND_DASH:
		c.collision_mask |= THROUGH
	if move != Move.NONE:
		c.telegraph.clear()
	move = Move.NONE
	if _fan_mark != null:
		_fan_mark.clear()


func tick(delta: float) -> void:
	match move:
		Move.FOLDERS:
			c.stop()
			_left -= delta
			if _left <= 0.0:
				_fling()
			elif _left > c.tune(&"chief/folder_lock"):
				_aim_fan(fans)
		Move.REPRIMAND_AIM:
			c.stop()
			_aimed += delta
			if _aimed < c.tune(&"chief/reprimand_track"):
				_aim()
			_left -= delta
			if _left <= 0.0:
				_dash()
			else:
				_draw_strip()
		Move.REPRIMAND_DASH:
			_fly(delta)
		Move.STACK:
			c.stop()
			c.face(c.direction_to_target())
			_left -= delta
			if _left <= 0.0:
				_fling_stack()


## The stars round his head while his window lasts (ChiefOfDepartment.is_open()).
func tick_dizzy(delta: float, shown: bool) -> void:
	if _dizzy == null:
		return
	_dizzy.visible = shown
	if not shown:
		return
	_dizzy_age += delta
	_dizzy.global_position = c.global_position + Vector3(0.0, (ChiefOfDepartment.LINE_HEIGHT - STAR_BELOW_LINE) * c.body_size, 0.0)
	_dizzy.rotation.y = _dizzy_age * TAU * STAR_TURNS


func dizzy_shown() -> bool:
	return _dizzy != null and _dizzy.visible


# --- «Папки веером» ------------------------------------------------------------------------

func begin_folders() -> void:
	move = Move.FOLDERS
	_volleys_left = maxi(roundi(c.tune(&"chief/folder_volleys")), 1)
	_aim_fan(0)
	_left = c.tune(&"chief/folder_warn")


## Where the hero will be in `seconds`, `lead` of his move (flat).
func _ahead(seconds: float, lead: float) -> Vector3:
	var here := ChiefOfDepartment.flat(c.target.global_position) if c.has_live_target() else ChiefOfDepartment.flat(c.global_position)
	var body := c.target as CharacterBody3D
	if body != null and c.has_live_target():
		here += Vector3(body.velocity.x, 0.0, body.velocity.z) * seconds * clampf(lead, 0.0, 1.5)
	return here


## The fan's aim: where the hero will be when a folder reaches him.
func _fan_aim() -> Vector3:
	var origin := ChiefOfDepartment.flat(c.global_position)
	var flight := c.distance_to_target() / maxf(c.tune(&"chief/folder_speed"), 1.0)
	var way := _ahead(_left + flight, c.tune(&"chief/folder_lead")) - origin
	return way.normalized() if way.length() > 0.05 else c.direction_to_target()


## A fan at the hero from him: its lines red; an odd one between the even one's folders.
func _aim_fan(index: int) -> void:
	var count := maxi(roundi(c.tune(&"chief/folder_count")), 1)
	var arc := deg_to_rad(c.tune(&"chief/folder_arc"))
	var step := arc / maxf(float(count - 1), 1.0)
	var origin := ChiefOfDepartment.flat(c.global_position)
	var aim := _fan_aim()
	c.face(aim)
	var starts := PackedVector3Array()
	var ends := PackedVector3Array()
	_shots.clear()
	for i in count:
		var turn := (float(i) / maxf(float(count - 1), 1.0) - 0.5) * arc if count > 1 else 0.0
		if index % 2 == 1:
			turn += step * 0.5
		var way := aim.rotated(Vector3.UP, turn)
		starts.append(origin + Vector3(0.0, Telegraph.FLOOR_Y, 0.0))
		ends.append(origin + way * FAN_LENGTH + Vector3(0.0, Telegraph.FLOOR_Y, 0.0))
		_shots.append([origin, way])
	_fan_mark.show_lines(starts, ends, 0.12, Telegraph.ALPHA_ZONE)


func _fling() -> void:
	_fan_mark.clear()
	fans += 1
	if c.is_inside_tree():
		var exclude: Array[RID] = [c.get_rid()]
		if c.hurtbox != null:
			exclude.append(c.hurtbox.get_rid())
		var room := c.get_parent()
		for shot in _shots:
			var from: Vector3 = shot[0]
			var folder: Node3D = FOLDER.new()
			folder.call(&"setup", c, from + Vector3(0.0, FOLDER_HEIGHT, 0.0), shot[1], c.tune(&"chief/folder_speed"), c.tune(&"chief/folder_damage"), exclude, Rivet.room_of(c))
			folder.set(&"folder_material", _folder_material)
			room.add_child(folder)
			folders += 1
		Events.sfx.emit(&"typist_burst", c.global_position)
	_volleys_left -= 1
	if _volleys_left <= 0:
		move = Move.NONE
		return
	_aim_fan(fans)
	_left = c.tune(&"chief/folder_gap")


# --- «Выговор» -----------------------------------------------------------------------------

func begin_reprimand() -> void:
	move = Move.REPRIMAND_AIM
	reprimands += 1
	_aimed = 0.0
	_aim()
	_left = c.tune(&"chief/reprimand_windup")
	_draw_strip()
	Events.brute_piston_windup.emit(c)


func _aim() -> void:
	_from = ChiefOfDepartment.flat(c.global_position)
	_direction = c.direction_to_target()
	c.face(_direction)
	var to_him := c.distance_to_target() - c.body_radius - Player.BODY_RADIUS - SHORT_OF_HIM
	_length = clampf(to_him, SHORTEST, c.tune(&"chief/reprimand_length"))
	_length = minf(_length, c._free_run(_from, _direction, _length))


func _end_point() -> Vector3:
	return _from + _direction * (_length + c.body_radius + c.tune(&"chief/reprimand_reach") * 0.5)


func _draw_strip() -> void:
	var total := maxf(c.tune(&"chief/reprimand_windup"), 0.01)
	var done := clampf(1.0 - _left / total, 0.0, 1.0)
	var to := _end_point()
	c.telegraph.show_path(_from, to, _from.lerp(to, maxf(done, 0.02)), REPRIMAND_STRIP)


func _dash() -> void:
	move = Move.REPRIMAND_DASH
	_flown = 0.0
	c.collision_mask &= ~THROUGH
	c.face(_direction)
	c.move_velocity = _direction * (_length / maxf(c.tune(&"chief/reprimand_sec"), 0.05))


func _fly(delta: float) -> void:
	_flown += delta
	var travelled := ChiefOfDepartment.flat(c.global_position).distance_to(_from)
	var left := _length - travelled
	if left <= 0.05 or _flown >= c.tune(&"chief/reprimand_sec") * 1.5:
		_land()
		return
	var speed := _length / maxf(c.tune(&"chief/reprimand_sec"), 0.05)
	c.move_velocity = _direction * minf(speed, left / delta if delta > 0.0 else speed)


## Down: the loader's lift on him if he is in its reach, else the hands close on air.
func _land() -> void:
	move = Move.NONE
	c.stop()
	c.collision_mask |= THROUGH
	c.telegraph.clear()
	Events.camera_shake_requested.emit(0.3)
	if c.reprimand_seize(_direction):
		caught += 1


# --- «Стопка дел» ---------------------------------------------------------------------------

func begin_stack() -> void:
	move = Move.STACK
	_stacks_left = maxi(roundi(c.tune(&"chief/stack_count")), 1)
	_left = 0.0


func _fling_stack() -> void:
	var slot := _free_drop()
	if not slot.is_empty():
		var warn := maxf(c.tune(&"chief/stack_warn"), 0.05)
		slot["at"] = _ahead(warn, c.tune(&"chief/stack_lead"))
		slot["left"] = warn
		slot["lie"] = -1.0
		stacks += 1
		Events.sfx.emit(&"typist_burst", c.global_position)
	_stacks_left -= 1
	if _stacks_left <= 0:
		move = Move.NONE
		return
	_left = c.tune(&"chief/stack_gap")


func _free_drop() -> Dictionary:
	for drop: Dictionary in _drops:
		if float(drop["left"]) < 0.0 and float(drop["lie"]) < 0.0:
			return drop
	return {}


## The stacks in the air: each frame (ChiefOfDepartment._physics_process), a stun
## or his chain never holds them. `alive` false (his death) - all gone.
func tick_stacks(delta: float, alive: bool) -> void:
	for drop: Dictionary in _drops:
		var mark: Telegraph = drop["mark"]
		var box: MeshInstance3D = drop["box"]
		if not alive:
			drop["left"] = -1.0
			drop["lie"] = -1.0
			mark.clear()
			box.visible = false
			continue
		if float(drop["lie"]) >= 0.0:
			drop["lie"] = float(drop["lie"]) - delta
			if float(drop["lie"]) < 0.0:
				box.visible = false
			continue
		if float(drop["left"]) < 0.0:
			continue
		drop["left"] = float(drop["left"]) - delta
		var at: Vector3 = drop["at"]
		var warn := maxf(c.tune(&"chief/stack_warn"), 0.05)
		var left := float(drop["left"])
		var radius := c.tune(&"chief/stack_radius")
		mark.show_circle(at + Vector3(0.0, Telegraph.FLOOR_Y, 0.0), radius, 1.0 - clampf(left / warn, 0.0, 1.0))
		var falling := clampf(left / STACK_FALL_SEC, 0.0, 1.0)
		box.visible = left < STACK_FALL_SEC
		box.global_position = at + Vector3(0.0, STACK_SIZE.y * 0.5 + STACK_HEIGHT * falling, 0.0)
		if left <= 0.0:
			_land_stack(drop)


func _land_stack(drop: Dictionary) -> void:
	var at: Vector3 = drop["at"]
	drop["left"] = -1.0
	drop["lie"] = STACK_LIE_SEC
	(drop["mark"] as Telegraph).clear()
	(drop["box"] as MeshInstance3D).global_position = at + Vector3(0.0, STACK_SIZE.y * 0.5, 0.0)
	Events.sfx.emit(&"loader_crash", at)
	Events.camera_shake_requested.emit(0.15)
	if c.get_parent() != null:
		DustCloud.puff(at, c.get_parent())
	for box in c.player_hurtboxes_near(at + Vector3(0.0, 0.5, 0.0), c.tune(&"chief/stack_radius")):
		var away := ChiefOfDepartment.flat(box.global_position) - at
		var hit := HitInfo.make(c.tune(&"chief/stack_damage"), HitInfo.KIND_AREA, c, away.normalized() if away.length() > 0.05 else Vector3.BACK, 2.0, STACK_TAG)
		if box.health != null and box.health.invulnerable:
			box.health.note_dodged(hit)
			continue
		box.take_hit(hit)
		stacks_struck += 1
