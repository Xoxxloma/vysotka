## Task 71: the typist (tier 3's shooter; design.md §8ям, п. 5: a burst of letters
## from her typewriter, then a pause to change the ribbon) on her own model
## (assets/characters/typist: the typewriter on her belt, her right hand on its
## keys, the left holding the paper's frame). Her attack is the model's
## Typist_Typing (2 s: the keys and the carriage, a pause); a burst is attack() of
## its typing part, the aim a windup() to its first key. She runs on the boss
## trio's warden's run, her arms on the machine.
##
## The ribbon (the lead, after S7: the pause read as «стоит и не стреляет», the
## change itself unseen; it must read from above as «перезаряжается — бей»): her
## machine's two red spools (the model's red iron, one piece with the machine) are
## laid over by spools of her own on the machine's bone (SPOOL_CENTRES, measured on
## the model: 270 vertices each), a fifth wider (SPOOL_GROW) so they read, with
## three dark spokes on top so a turn shows. While she changes the ribbon (her
## enemy's is_changing_ribbon(); its length typist/reload) - over the clip's slow
## tail, hands off the keys:
##   0 - 0.28 of it: both spools wind back fast;
##   0.3: the old spools jump out of the machine (DroppedSpool: up and out to her
##     sides, tumbling, a bounce on the floor, lying a second, sinking), the
##     sockets dark and empty (Empty);
##   0.15 - 0.9: her right hand leaves the keys for the right spool and back
##     (RibbonReach, a turn of the upper arm towards it);
##   0.66: the new spools drop into the sockets from above; 0.75 - 1: they wind on,
##     slowing to a stop.
## Broken off (a stun, a throw, death) or over, the spools are back and still.
## Only the look: her behaviour is Typist's (game/enemies/typist.gd).
class_name TypistLook
extends Tier3Look

const TYPING_CLIP := "Typist_Typing"
## The machine's bone the spools ride on.
const MACHINE_BONE := "Machine"
const ARM_BONE := "RightArm"
const HAND_BONE := "RightHand"
## The model's spools in its skeleton's rest (m at scale 1): their axes up (+Y).
## Measured on assets/characters/typist/model.glb (tools/models/typist.py's reels
## after its GROW 1.3 about the keys): centre x ±0.221, z 0.3432; the lower flange
## from y 1.0898, the top 1.1509.
const SPOOL_CENTRES: Array[Vector3] = [Vector3(-0.221, 0.0, 0.3432), Vector3(0.221, 0.0, 0.3432)]
const SPOOL_NAMES: Array[String] = ["SpoolRight", "SpoolLeft"]
const SPOOL_BOTTOM := 1.086
const SPOOL_TOP := 1.153
## The model's flange radius 0.0494; ours a fifth wider (over it, and readable).
const SPOOL_RADIUS := 0.0494
const SPOOL_GROW := 1.2
## Red iron (the model's red, tools/models/tier3_blender.py) and the ribbon's dark.
const SPOOL_RED := Color("DC3030")
const SPOOL_DARK := Color(0.07, 0.07, 0.075)
const SOCKET_PIN := Color(0.55, 0.55, 0.53)
## The change, as shares of its length: winding back till, jumping out at (the left
## spool a little after the right), dropping in at (falling for DROP_SEC from
## DROP_HEIGHT), winding on from; the hand's reach in/out.
const REWIND_TILL := 0.28
const EJECT_AT := 0.3
const EJECT_STAGGER := 0.05
const DROP_AT := 0.66
const DROP_SEC := 0.14
const DROP_HEIGHT := 0.14
const WIND_FROM := 0.75
const REACH_IN := Vector2(0.15, 0.3)
const REACH_OUT := Vector2(0.75, 0.9)
## How far the arm turns towards the spool (0..1 of the way); turns a second (rad/s).
const REACH_WEIGHT := 0.8
const REACH_ABOVE := 0.05
const REWIND_SPEED := -TAU * 3.0
const WIND_SPEED := TAU * 2.0
## The old spools on the floor (tests).
const DROPPED_GROUP := &"typist_dropped_spools"

## The spools' meshes and looks (once a game; the toon made of the looks is shared).
static var _red: StandardMaterial3D
static var _dark: StandardMaterial3D
static var _pin: StandardMaterial3D
static var _flange: CylinderMesh
static var _core: CylinderMesh
static var _hub: CylinderMesh
static var _spoke: BoxMesh
static var _socket: CylinderMesh
static var _socket_pin: CylinderMesh

## The spools' holder on the machine's bone; null without the model.
var ribbon: BoneAttachment3D
## True while she changes the ribbon (as her enemy says).
var changing: bool = false
## Seconds into the change, and its length.
var ribbon_time: float = 0.0
var ribbon_length: float = 3.0
var _spools: Array[Node3D] = []
var _turns: Array[Node3D] = []
var _empties: Array[Node3D] = []
var _ejected: Array[bool] = [false, false]
var _dropped: bool = false
var _reach: RibbonReach


func _run_path() -> String:
	return RUN_WARDEN


func _own_attack() -> String:
	return TYPING_CLIP


func _take_model(scene: Node3D) -> void:
	super._take_model(scene)
	if not has_model() or skeleton == null:
		return
	var machine := skeleton.find_bone(MixamoClip.BONE_PREFIX + MACHINE_BONE)
	if machine < 0:
		return
	ribbon = BoneAttachment3D.new()
	ribbon.name = "Ribbon"
	skeleton.add_child(ribbon)
	ribbon.bone_name = skeleton.get_bone_name(machine)
	var to_bone := skeleton.get_bone_global_rest(machine).affine_inverse()
	for index in SPOOL_CENTRES.size():
		var spool := Node3D.new()
		spool.name = SPOOL_NAMES[index]
		ribbon.add_child(spool)
		spool.transform = to_bone * Transform3D(Basis.IDENTITY, SPOOL_CENTRES[index] + Vector3(0.0, SPOOL_BOTTOM, 0.0))
		var turn := spool_model()
		spool.add_child(turn)
		var empty := _socket_model()
		empty.visible = false
		spool.add_child(empty)
		_spools.append(spool)
		_turns.append(turn)
		_empties.append(empty)
	for mesh in ribbon.find_children("*", "MeshInstance3D", true, false):
		(mesh as MeshInstance3D).layers = 1 << (CHARACTER_LAYER - 1)
	ArtToon.attach(ribbon)
	# Her iron: the enemies' red line round it too (§8як.13), as on the rest of her.
	EnemyLine.apply(ribbon)
	_reach = RibbonReach.new()
	_reach.name = "RibbonReach"
	_reach.arm = skeleton.find_bone(MixamoClip.BONE_PREFIX + ARM_BONE)
	_reach.hand = skeleton.find_bone(MixamoClip.BONE_PREFIX + HAND_BONE)
	_reach.machine = machine
	_reach.target = to_bone * (SPOOL_CENTRES[0] + Vector3(0.0, SPOOL_TOP + REACH_ABOVE, 0.0))
	skeleton.add_child(_reach)


func _drive(delta: float) -> void:
	super._drive(delta)
	if ribbon == null:
		return
	var now := _ribbon_on()
	if now and not changing:
		changing = true
		ribbon_time = 0.0
		ribbon_length = maxf(float(host.call(&"tune", &"typist/reload")), 0.5)
	elif not now and changing:
		_end_ribbon()
	if changing:
		ribbon_time += delta
		_play_ribbon(clampf(ribbon_time / ribbon_length, 0.0, 1.0), delta)


func _ribbon_on() -> bool:
	var enemy := host as Enemy
	if enemy == null or not enemy.has_method(&"is_changing_ribbon") or not bool(enemy.call(&"is_changing_ribbon")):
		return false
	return enemy.health == null or not enemy.health.is_dead()


## The change at `share` of its way (0..1), `delta` s on.
func _play_ribbon(share: float, delta: float) -> void:
	var speed := 0.0
	if share < REWIND_TILL:
		speed = REWIND_SPEED * minf(share / 0.08, 1.0)
	elif share >= WIND_FROM:
		speed = WIND_SPEED * (1.0 - (share - WIND_FROM) / (1.0 - WIND_FROM))
	for index in _turns.size():
		if not _ejected[index] and share >= EJECT_AT + EJECT_STAGGER * index and share < DROP_AT:
			_eject(index)
		_turns[index].rotation.y = wrapf(_turns[index].rotation.y + speed * delta, -PI, PI)
	if not _dropped and share >= DROP_AT:
		_drop_in()
	var weight := 0.0
	if share >= REACH_IN.x and share < REACH_OUT.y:
		weight = smoothstep(REACH_IN.x, REACH_IN.y, share) * (1.0 - smoothstep(REACH_OUT.x, REACH_OUT.y, share))
	_reach.weight = weight * REACH_WEIGHT


## The spool `index` jumps out of its socket: its copy flies off, the socket empty.
func _eject(index: int) -> void:
	_ejected[index] = true
	var turn := _turns[index]
	var room := host.get_parent() if host != null else null
	if room != null and room.is_inside_tree():
		var old := DroppedSpool.new()
		old.name = "DroppedSpool"
		old.add_to_group(DROPPED_GROUP)
		room.add_child(old)
		old.global_transform = turn.global_transform
		var copy := turn.duplicate() as Node3D
		copy.transform = Transform3D.IDENTITY
		old.add_child(copy)
		# Off her, on the floor: no enemy's red line (never round a thing of the room).
		for part in copy.get_children():
			var mesh := part as MeshInstance3D
			if mesh != null:
				mesh.material_override = ArtToon.toon_material(_red if String(mesh.name).begins_with("Flange") else _dark, ArtToon.mode)
		var out := Vector3(turn.global_position.x - host.global_position.x, 0.0, turn.global_position.z - host.global_position.z)
		old.launch(out.normalized() if out.length() > 0.01 else Vector3.RIGHT, float(index))
	turn.visible = false
	_empties[index].visible = true


## The new spools drop into the sockets from above.
func _drop_in() -> void:
	_dropped = true
	for index in _turns.size():
		var turn := _turns[index]
		turn.visible = true
		turn.rotation.y = 0.0
		turn.position = Vector3(0.0, DROP_HEIGHT, 0.0)
		var tween := turn.create_tween()
		tween.tween_property(turn, ^"position", Vector3.ZERO, DROP_SEC).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tween.tween_callback(_empties[index].hide)


## Over or broken off: the spools in their sockets, still; her hand free.
func _end_ribbon() -> void:
	changing = false
	_dropped = false
	for index in _turns.size():
		_ejected[index] = false
		_turns[index].visible = true
		_turns[index].position = Vector3.ZERO
		_empties[index].visible = false
	if _reach != null:
		_reach.weight = 0.0


## True while spool `index` (0 right, 1 left) is in its socket.
func spool_in(index: int) -> bool:
	return index < _turns.size() and _turns[index].visible and not _empties[index].visible


## Its turn about its axis now (rad).
func spool_turn(index: int) -> float:
	return _turns[index].rotation.y if index < _turns.size() else 0.0


## The arm's reach towards the spool now (0..REACH_WEIGHT).
func reach_weight() -> float:
	return _reach.weight if _reach != null else 0.0


# --- the spool ----------------------------------------------------------------

## A spool (its bottom at the node, its axis up): red flanges, the ribbon's dark
## between, a dark hub and three spokes on top.
static func spool_model() -> Node3D:
	_make_parts()
	var turn := Node3D.new()
	turn.name = "Turn"
	var flange := 0.015
	var top := SPOOL_TOP - SPOOL_BOTTOM
	_part(turn, "FlangeLow", _flange, _red, Vector3(0.0, flange * 0.5, 0.0))
	_part(turn, "Core", _core, _dark, Vector3(0.0, top * 0.5, 0.0))
	_part(turn, "FlangeTop", _flange, _red, Vector3(0.0, top - flange * 0.5, 0.0))
	_part(turn, "Hub", _hub, _dark, Vector3(0.0, top + 0.003, 0.0))
	var radius := SPOOL_RADIUS * SPOOL_GROW
	for k in 3:
		var spoke := _part(turn, "Spoke%d" % k, _spoke, _dark, Vector3.ZERO)
		var angle := TAU * float(k) / 3.0
		spoke.transform = Transform3D(Basis(Vector3.UP, angle), Vector3(0.0, top + 0.002, 0.0) + Basis(Vector3.UP, angle) * Vector3(radius * 0.55, 0.0, 0.0))
	return turn


## The empty socket: a dark well over the model's red, its pin pale.
static func _socket_model() -> Node3D:
	_make_parts()
	var empty := Node3D.new()
	empty.name = "Empty"
	var top := SPOOL_TOP - SPOOL_BOTTOM
	_part(empty, "Well", _socket, _dark, Vector3(0.0, top * 0.5, 0.0))
	_part(empty, "Pin", _socket_pin, _pin, Vector3(0.0, top + 0.008, 0.0))
	return empty


static func _part(holder: Node3D, part_name: String, mesh: Mesh, look: Material, at: Vector3) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = part_name
	part.mesh = mesh
	part.material_override = look
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.position = at
	holder.add_child(part)
	return part


static func _make_parts() -> void:
	if _red != null:
		return
	_red = _iron(SPOOL_RED)
	_dark = _iron(SPOOL_DARK)
	_pin = _iron(SOCKET_PIN)
	var radius := SPOOL_RADIUS * SPOOL_GROW
	var top := SPOOL_TOP - SPOOL_BOTTOM
	_flange = _cylinder(radius, 0.015, 20)
	_core = _cylinder(radius * 0.76, top - 0.02, 16)
	_hub = _cylinder(0.014, 0.008, 10)
	_spoke = BoxMesh.new()
	_spoke.size = Vector3(radius * 0.8, 0.005, 0.01)
	_socket = _cylinder(radius * 1.03, top + 0.003, 20)
	_socket_pin = _cylinder(0.006, 0.02, 6)


static func _iron(colour: Color) -> StandardMaterial3D:
	var look := StandardMaterial3D.new()
	look.albedo_color = colour
	look.roughness = 0.5
	return look


static func _cylinder(radius: float, height: float, sides: int) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 1
	return mesh


## Her right upper arm turned towards the spool by `weight` (0: the clip as it is):
## the shortest arc taking her hand's way from the shoulder to the spool's top.
class RibbonReach extends SkeletonModifier3D:
	var arm: int = -1
	var hand: int = -1
	var machine: int = -1
	## The point to reach in the machine bone's space.
	var target: Vector3 = Vector3.ZERO
	var weight: float = 0.0

	func _process_modification() -> void:
		var skeleton := get_skeleton()
		if skeleton == null or arm < 0 or hand < 0 or machine < 0 or weight <= 0.001:
			return
		var pose := skeleton.get_bone_global_pose(arm)
		var reach := skeleton.get_bone_global_pose(hand).origin - pose.origin
		var want := skeleton.get_bone_global_pose(machine) * target - pose.origin
		if reach.length_squared() < 0.000001 or want.length_squared() < 0.000001:
			return
		var arc := Quaternion(reach.normalized(), want.normalized())
		pose.basis = Basis(Quaternion.IDENTITY.slerp(arc, clampf(weight, 0.0, 1.0))) * pose.basis
		skeleton.set_bone_global_pose(arm, pose)


## An old spool thrown out of the machine: up and out along `out`, tumbling; it
## bounces once on the floor, lies LIE_SEC, sinks and is gone.
class DroppedSpool extends Node3D:
	const GRAVITY := 9.8
	const UP := 2.2
	const OUT := 1.4
	const BOUNCE := 0.3
	const LIE_SEC := 1.0
	const SINK_SEC := 0.3
	var velocity: Vector3 = Vector3.ZERO
	var spin: Vector3 = Vector3.ZERO
	var bounces: int = 0
	var lying: float = -1.0
	var floor_y: float = 0.0

	func launch(out: Vector3, salt: float) -> void:
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		velocity = out * OUT * (1.0 + 0.15 * salt) + Vector3.UP * UP
		spin = out.cross(Vector3.UP).normalized() * TAU * 2.5
		floor_y = 0.02 * global_basis.get_scale().y

	func _process(delta: float) -> void:
		if lying >= 0.0:
			lying += delta
			if lying > LIE_SEC:
				global_position.y -= delta * 0.1 / SINK_SEC
			if lying > LIE_SEC + SINK_SEC:
				queue_free()
			return
		velocity.y -= GRAVITY * delta
		global_position += velocity * delta
		if spin.length_squared() > 0.0:
			global_basis = Basis(spin.normalized(), spin.length() * delta) * global_basis
		if global_position.y <= floor_y and velocity.y < 0.0:
			global_position.y = floor_y
			bounces += 1
			if bounces > 1:
				# Down flat on the floor, where it fell.
				var size := global_basis.get_scale()
				global_basis = Basis.from_scale(size)
				lying = 0.0
				return
			velocity = Vector3(velocity.x * 0.5, -velocity.y * BOUNCE, velocity.z * 0.5)
			spin *= 0.5
