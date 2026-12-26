## The meat proxies' look (§8яв, the workshops' «мясные прокси»): the figure standing or seated by its machine,
## its cable to the socket on the wall, the socket's amber ring; where they stand is MeatProxies'.
class_name MeatProxyLook
extends RefCounted

## The model's own walk (Meshy's, never played: it stands) as its look's walk
## and run - else the look asks for its default "Walking" and logs an error.
const OWN_WALK := "Armature|walking_man|baselayer"
## The model's folder name and its height (§3), its stance (the hero's Mixamo
## «Breathing Idle», put on its skeleton once for all of them).
const MODEL := &"meat_proxy"
const HEIGHT := 1.8
const STANCE_FILE := "res://art/characters/hero/anims/mixamo/idle_breathing.fbx"
const STANCE_LIBRARY := &"meat_proxy"
const STANCE_NAME := &"stance"
## warm(): how long its figure stands, s of the clock - its stance is put on within its first frames.
const WARM_SEC := 0.2
static var stance_cache: Animation


## The seated one's chair (its model, its height: its seat 0.55 m, its head unit's
## socket at the head - the clip's own seat, 0.48, put the socket at the neck) and its
## clip (Mixamo «Sitting With Breathing Idle»), its hips over the chair's Seat point this high and back.
const CHAIR := "worker_chair"
const CHAIR_HEIGHT := 1.35
const SEATED_FILE := "res://art/characters/meat_proxy/anims/mixamo/sitting_breathing.fbx"
const SEATED_NAME := &"seated"
const SEAT_HIPS_UP := 0.1
const SEAT_HIPS_BACK := 0.0
## Its nape's cable to the chair's socket: how far it sags under the straight line.
const NAPE_SAG := 0.12
static var seated_cache: Animation


## Its cable (a tube): its width, the piece fixed to the nape's socket
## (CablePort's +Z: the way the cable left it, down) - it follows the head - and
## where it meets the floor behind the figure. Thick and a dark grey rubber with a
## slight sheen so it reads from above on the dark floor (no signal's hue;
## cable_material: a plain material - the toon draws no highlight), laid on the floor at its radius.
const CABLE_RADIUS := 0.036
const CABLE_TOP := 0.22
const CABLE_FLOOR_BACK := 0.42
const CABLE_FLOOR_Y := 0.04
const CABLE_SIDES := 6
const CABLE_COLOR := Color(0.06, 0.06, 0.065)
const CABLE_ROUGHNESS := 0.18
const CABLE_SPECULAR := 0.5
## A small amber light round the cable's entry - in its nape's socket and on the
## machine's port N1 (the same socket_light()) - steady, dim, the tech's amber
## (NeonLook.AMBER; the art bible's exception for the proxies' socket):
## a ring SOCKET_RING wide round the cable, SOCKET_GLOW its emission.
const SOCKET_RING := 0.012
const SOCKET_GLOW := 1.3
const SOCKET_LIGHT := "SocketLight"
## Its head's twitch: how long, how far (degrees about the neck's axis).
const JERK_SEC := 0.35
const JERK_DEG := 18.0
const HEAD_BONE := "mixamorig_Head"


## ObstacleLook's: `layout`'s proxy obstacle `index` built into `holder` - the
## figure at its place, facing its way, its cable to `to` (the decor's). Returns 1.
static func build(holder: Node3D, layout: RoomLayout, index: int) -> int:
	var rect := layout.obstacles[index]
	var item := MeatProxies.cable_of(layout, index)
	var figure := Figure.new()
	figure.name = "MeatProxy"
	var phase: float = item.get("phase", 0.0)
	var twitch: float = item.get("twitch", MeatProxies.TWITCH_SEC.x)
	figure.phase = phase
	figure.twitch = twitch
	figure.cable_to = item.get("to", rect.get_center()) as Vector2
	var seated: bool = item.get("seated", false)
	figure.seated = seated
	figure.position = Vector3(rect.get_center().x, 0.0, rect.get_center().y)
	figure.rotation.y = deg_to_rad(-layout.obstacle_yaw(index))
	holder.add_child(figure)
	return 1


## The first figure's work done ahead of a fight - its model read and painted, its stance put on its skeleton: one
## stands in `parent` at `at` (out of sight) for WARM_SEC. Nothing once the stance is made.
static func warm(parent: Node3D, at: Vector3) -> void:
	if stance_cache != null:
		return
	var figure := Figure.new()
	figure.position = at
	parent.add_child(figure)
	parent.get_tree().create_timer(WARM_SEC, true, false, true).timeout.connect(figure.queue_free)


## The tube through `points` (in its node's space): rings of CABLE_SIDES.
static func tube(points: PackedVector3Array, radius: float) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array[PackedVector3Array] = []
	var normals: Array[PackedVector3Array] = []
	for i in points.size():
		var along := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]).normalized()
		var side := along.cross(Vector3.UP)
		if side.length_squared() < 0.0001:
			side = along.cross(Vector3.RIGHT)
		side = side.normalized()
		var up := side.cross(along).normalized()
		var ring := PackedVector3Array()
		var ring_normals := PackedVector3Array()
		for k in CABLE_SIDES:
			var turn := TAU * k / CABLE_SIDES
			var out := side * cos(turn) + up * sin(turn)
			ring.append(points[i] + out * radius)
			ring_normals.append(out)
		rings.append(ring)
		normals.append(ring_normals)
	for i in points.size() - 1:
		for k in CABLE_SIDES:
			var k2 := (k + 1) % CABLE_SIDES
			for pair: Array in [[i, k], [i + 1, k], [i + 1, k2], [i, k], [i + 1, k2], [i, k2]]:
				surface.set_normal(normals[pair[0]][pair[1]])
				surface.add_vertex(rings[pair[0]][pair[1]])
	return surface.commit()


## The cables' rubber: dark grey with a slight sheen (no toon: it has no highlight).
static func cable_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = CABLE_COLOR
	material.roughness = CABLE_ROUGHNESS
	material.metallic_specular = CABLE_SPECULAR
	return material


## The cable's piece on a nape's socket (it follows the head): CABLE_TOP long
## along the socket's +Z, from it out.
static func socket_piece(material: Material) -> MeshInstance3D:
	var top := MeshInstance3D.new()
	top.name = "CableTop"
	var piece := CylinderMesh.new()
	piece.top_radius = CABLE_RADIUS
	piece.bottom_radius = CABLE_RADIUS
	piece.height = CABLE_TOP
	piece.radial_segments = CABLE_SIDES
	top.mesh = piece
	top.material_override = material
	# The cylinder's axis (+Y) along the socket's +Z, from it out.
	top.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	top.position = Vector3(0.0, 0.0, CABLE_TOP * 0.5)
	return top


## `points` on from `down` over the floor to `end` (a slight bend on the way).
static func floor_run(points: PackedVector3Array, down: Vector3, end: Vector3) -> void:
	var run := end - down
	var steps := maxi(int(run.length() / 0.25), 1)
	var aside := Vector3(-run.z, 0.0, run.x).normalized() * 0.08
	for i in range(1, steps + 1):
		var t := float(i) / steps
		points.append(down + run * t + aside * sin(PI * t))


## The socket's light (SOCKET_LIGHT): an amber ring round a cable's entry, its
## axis +Z (the cable's way out of the socket), steady and dim - the nape's
## socket's and the port N1's alike.
static func socket_light() -> MeshInstance3D:
	var ring := MeshInstance3D.new()
	ring.name = SOCKET_LIGHT
	var torus := TorusMesh.new()
	torus.inner_radius = CABLE_RADIUS
	torus.outer_radius = CABLE_RADIUS + SOCKET_RING
	torus.rings = 12
	torus.ring_segments = 6
	ring.mesh = torus
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = NeonLook.AMBER
	glow.emission_enabled = true
	glow.emission = NeonLook.AMBER
	glow.emission_energy_multiplier = SOCKET_GLOW
	ring.material_override = glow
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The torus's axis (+Y) along +Z, at the socket's face.
	ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	ring.position = Vector3(0.0, 0.0, 0.004)
	return ring


## A still cable through `points` (its node's space), its rubber's sheen (no toon), no shadow.
static func cable_mesh(name: String, points: PackedVector3Array, material: Material) -> MeshInstance3D:
	var cable := MeshInstance3D.new()
	cable.name = name
	cable.mesh = tube(points, CABLE_RADIUS)
	cable.material_override = material
	cable.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return cable


## A seated proxy's look - stood by its clip and its chair, never put on
## the floor by its soles (its feet hang a little: the chair's seat is the clip's
## and 7 cm).
class SeatedLook extends CharacterVisual:
	func _grounds() -> bool:
		return false


## One proxy: its model on a CharacterVisual (no host, no spot: no enemy), its
## stance at its own phase, its head's rare twitch (HeadJerk), its cable from
## its nape's socket down to the floor behind it (its +Z: a look faces -Z) and
## over the floor to `cable_to`.
class Figure extends Node3D:
	## Its stance's phase (0-1 of the clip); its twitch's period (s).
	var phase: float = 0.0
	var twitch: float = 8.0
	## Its cable's end on the floor (the room's x, z).
	var cable_to: Vector2 = Vector2.ZERO
	## Seated in its chair (built at its back, its +Z).
	var seated: bool = false
	var look: CharacterVisual
	var jerk: HeadJerk
	## Its cable: from its nape down to the floor and to `cable_to` - seated, from
	## its nape to its chair's socket (the chair's own: chair_cable).
	var cable: MeshInstance3D
	var chair: Node3D
	var chair_cable: MeshInstance3D

	func _ready() -> void:
		if seated:
			_build_chair()
		look = SeatedLook.new() if seated else CharacterVisual.new()
		look.name = "Look"
		look.model_name = MeatProxyLook.MODEL
		look.height = MeatProxyLook.HEIGHT
		# Decor, no enemy: no spot under it (its decal would carry the enemy's red).
		look.spot_kind = CharacterVisual.SpotKind.NONE
		look.turn_self = false
		look.walk_animation = MeatProxyLook.OWN_WALK
		look.run_animation = MeatProxyLook.OWN_WALK
		add_child(look)
		_stand.call_deferred()

	func _stand() -> void:
		if look == null or not look.has_model():
			return
		if seated:
			_sit()
			return
		var player := look.animation_player
		if MeatProxyLook.stance_cache == null and ResourceLoader.exists(MeatProxyLook.STANCE_FILE):
			var to_model := ArtModel.to_root(look.skeleton, look.model)
			var to_skeleton := player.get_node(player.root_node).get_path_to(look.skeleton)
			MeatProxyLook.stance_cache = MixamoClip.retarget(load(MeatProxyLook.STANCE_FILE) as PackedScene, look.skeleton, to_model, to_skeleton, MixamoClip.HIPS_HEIGHT)
			if MeatProxyLook.stance_cache != null:
				MeatProxyLook.stance_cache.loop_mode = Animation.LOOP_LINEAR
		if MeatProxyLook.stance_cache != null:
			var library := AnimationLibrary.new()
			library.add_animation(MeatProxyLook.STANCE_NAME, MeatProxyLook.stance_cache)
			player.add_animation_library(MeatProxyLook.STANCE_LIBRARY, library)
			look.idle_animation = "%s/%s" % [MeatProxyLook.STANCE_LIBRARY, MeatProxyLook.STANCE_NAME]
			# Through the look's own standing (no host: still): its stance played and
			# the hold of the walk's frame it set at the model's coming off - else
			# that hold paused the stance a blend later and the figure stood still.
			look.replay_movement()
			player.seek(phase * MeatProxyLook.stance_cache.length, true)
			# Stood on the floor by its stance at once (not eased in after its cable).
			look.ground_now()
		jerk = HeadJerk.new()
		jerk.name = "HeadJerk"
		jerk.period = twitch
		jerk.left = twitch * phase
		jerk.sign_seed = hash([phase, twitch])
		look.skeleton.add_child(jerk)
		# The socket where the stance holds it (its pose drawn a frame on).
		await get_tree().process_frame
		await get_tree().process_frame
		_lay_cable()

	## The chair at its back (its front +Z turned to the figure's front,
	## -Z), its back on the body's back edge.
	func _build_chair() -> void:
		var scene := PropModels.scene_of(MeatProxyLook.CHAIR)
		if scene == null:
			return
		var box := PropModels.bounds_of(MeatProxyLook.CHAIR)
		var size := MeatProxyLook.CHAIR_HEIGHT / maxf(box.size.y, 0.001)
		chair = scene.instantiate() as Node3D
		chair.name = "Chair"
		chair.set_meta(&"prop", MeatProxyLook.CHAIR)
		PropLight.lift(chair)
		chair.scale = Vector3.ONE * size
		chair.rotation.y = PI
		var middle_z := MeatProxies.SEATED_SIZE.y * 0.5 - box.size.z * size * 0.5
		var shift := Basis(Vector3.UP, PI) * Vector3(-box.get_center().x, 0.0, -box.get_center().z) * size
		chair.position = Vector3(shift.x, -box.position.y * size, middle_z + shift.z)
		add_child(chair)

	## Its chair's point `name` (Seat, Port, Floor) in its own space; ZERO if none.
	func chair_point(point_name: String) -> Vector3:
		var point := chair.find_child(point_name, true, false) as Node3D if chair != null else null
		return to_local(point.global_position) if point != null else Vector3.ZERO

	## Its seated clip at its own phase, its hips put over the chair's
	## seat (the look moved: no grounding - SeatedLook), its twitch, its cables.
	func _sit() -> void:
		var player := look.animation_player
		if MeatProxyLook.seated_cache == null and ResourceLoader.exists(MeatProxyLook.SEATED_FILE):
			var to_model := ArtModel.to_root(look.skeleton, look.model)
			var to_skeleton := player.get_node(player.root_node).get_path_to(look.skeleton)
			MeatProxyLook.seated_cache = MixamoClip.retarget(load(MeatProxyLook.SEATED_FILE) as PackedScene, look.skeleton, to_model, to_skeleton, MixamoClip.HIPS_HEIGHT)
			if MeatProxyLook.seated_cache != null:
				MeatProxyLook.seated_cache.loop_mode = Animation.LOOP_LINEAR
		var clip := MeatProxyLook.seated_cache
		if clip != null:
			var library := AnimationLibrary.new()
			library.add_animation(MeatProxyLook.SEATED_NAME, clip)
			player.add_animation_library(MeatProxyLook.STANCE_LIBRARY, library)
			look.idle_animation = "%s/%s" % [MeatProxyLook.STANCE_LIBRARY, MeatProxyLook.SEATED_NAME]
			# Seated at once - no blend in from the look's standing frame (it sat
			# down at the room's start; the look plays it on as its idle after).
			look.unfreeze()
			player.speed_scale = 1.0
			player.play(look.idle_animation, 0.0)
			var time := phase * clip.length
			player.seek(time, true)
			# Its hips (as the clip has them at its phase) over the chair's seat.
			var hips := look.skeleton.find_bone(MixamoClip.HIPS)
			if hips >= 0 and chair != null:
				var pose: Dictionary = MixamoClip.pose_at(clip, look.skeleton, time)
				var drawn := to_local(look.skeleton.global_transform * (pose[hips] as Transform3D).origin)
				var wanted := chair_point("Seat") + Vector3(0.0, MeatProxyLook.SEAT_HIPS_UP, MeatProxyLook.SEAT_HIPS_BACK)
				look.position += wanted - drawn
		jerk = HeadJerk.new()
		jerk.name = "HeadJerk"
		jerk.period = twitch
		jerk.left = twitch * phase
		jerk.sign_seed = hash([phase, twitch])
		look.skeleton.add_child(jerk)
		await get_tree().process_frame
		await get_tree().process_frame
		_lay_seated_cables()

	## Seated: the nape's cable (its piece on the socket, then a short sag to the
	## chair's Port) and the chair's own from its Floor point to `cable_to`.
	func _lay_seated_cables() -> void:
		var material := MeatProxyLook.cable_material()
		var socket := port()
		if socket != null and chair != null:
			var top := MeatProxyLook.socket_piece(material)
			socket.add_child(top)
			socket.add_child(MeatProxyLook.socket_light())
			var start := to_local(socket.global_transform * Vector3(0.0, 0.0, MeatProxyLook.CABLE_TOP * 0.8))
			var end := chair_point("Port")
			var bend := (start + end) * 0.5 - Vector3(0.0, MeatProxyLook.NAPE_SAG, 0.0)
			var points := PackedVector3Array()
			for i in 13:
				var t := float(i) / 12.0
				points.append(start.lerp(bend, t).lerp(bend.lerp(end, t), t))
			cable = MeatProxyLook.cable_mesh("Cable", points, material)
			add_child(cable)
		if chair != null:
			var foot := chair_point("Floor")
			var down := Vector3(foot.x, MeatProxyLook.CABLE_FLOOR_Y, foot.z + 0.08)
			var points := PackedVector3Array([foot, down])
			MeatProxyLook.floor_run(points, down, _end_here())
			chair_cable = MeatProxyLook.cable_mesh("ChairCable", points, material)
			add_child(chair_cable)

	## `cable_to` in its own space, on the floor.
	func _end_here() -> Vector3:
		var room := get_parent() as Node3D
		var end_in_room := Vector3(cable_to.x, MeatProxyLook.CABLE_FLOOR_Y, cable_to.y)
		var end := to_local(room.to_global(end_in_room) if room != null else end_in_room)
		end.y = MeatProxyLook.CABLE_FLOOR_Y
		return end

	## The socket (CablePort, a BoneAttachment3D on the head) or null.
	func port() -> Node3D:
		return look.model.find_child("CablePort", true, false) as Node3D if look != null and look.has_model() else null

	## The cable: its top piece on the socket, the rest from it down behind the
	## figure to the floor and over the floor to `cable_to` (its own node, still).
	func _lay_cable() -> void:
		var socket := port()
		if socket == null:
			return
		var material := MeatProxyLook.cable_material()
		var top := MeatProxyLook.socket_piece(material)
		socket.add_child(top)
		socket.add_child(MeatProxyLook.socket_light())
		# Its still part from just inside the top piece's end (the stance's head
		# moves a little; the overlap hides it).
		var start := to_local(socket.global_transform * Vector3(0.0, 0.0, MeatProxyLook.CABLE_TOP * 0.8))
		var down := Vector3(0.0, MeatProxyLook.CABLE_FLOOR_Y, MeatProxyLook.CABLE_FLOOR_BACK)
		var end := _end_here()
		var points := PackedVector3Array()
		# Hanging: a curve from the socket down, sagging back off the body.
		var bend := Vector3((start.x + down.x) * 0.5, down.y + (start.y - down.y) * 0.25, maxf(start.z, down.z) + 0.12)
		for i in 13:
			var t := float(i) / 12.0
			points.append(start.lerp(bend, t).lerp(bend.lerp(down, t), t))
		MeatProxyLook.floor_run(points, down, end)
		cable = MeatProxyLook.cable_mesh("Cable", points, material)
		add_child(cable)


## Its head's rare twitch: every `period` seconds a turn of JERK_DEG about the
## head's own axis, out and back in JERK_SEC, its way by turns (its seed).
class HeadJerk extends SkeletonModifier3D:
	var period: float = 8.0
	## Seconds to the next twitch.
	var left: float = 8.0
	var sign_seed: int = 0
	## The twitch under way (seconds into it, -1 none) and how many so far.
	var into: float = -1.0
	var jerks: int = 0

	func _process(delta: float) -> void:
		if into >= 0.0:
			into += delta
			if into >= MeatProxyLook.JERK_SEC:
				into = -1.0
			return
		left -= delta
		if left <= 0.0:
			start()

	## A twitch now.
	func start() -> void:
		into = 0.0
		jerks += 1
		left = period

	## Its turn now (degrees, signed).
	func angle() -> float:
		if into < 0.0:
			return 0.0
		var way := 1.0 if (sign_seed + jerks) % 2 == 0 else -1.0
		return way * MeatProxyLook.JERK_DEG * sin(PI * clampf(into / MeatProxyLook.JERK_SEC, 0.0, 1.0))

	func _process_modification() -> void:
		var skeleton := get_skeleton()
		var turn := angle()
		if skeleton == null or absf(turn) < 0.01:
			return
		var head := skeleton.find_bone(MeatProxyLook.HEAD_BONE)
		if head < 0:
			return
		var held := skeleton.get_bone_pose_rotation(head)
		skeleton.set_bone_pose_rotation(head, held * Quaternion(Vector3.UP, deg_to_rad(turn)))
