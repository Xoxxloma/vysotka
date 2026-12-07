## Task 28 §5, docs/levels/tier2.md (61): the meat proxies - workers with a socket
## in the nape, a cable from it over the floor to a wall, a machine or a cable
## run; décor of the workshops, no part in a fight (no enemy: no red, no enemy's
## line, no bar, never in a wave). 3-5 a workshop, 1-2 in the checkpoint room
## (the tier's rest, «Проходная и раздевалка»), none elsewhere (the lead).
## Each an obstacle of its own kind (KIND, SIZE: a body r 0.30, §3) - the arena
## gives it its body and its navigation (RoomNav reads is_free); a blow passes
## through (no hurtbox), the hero and a thrown body stop at it as at a column
## (the lead). Laid after the room's hazards and assemblies, by a seed of its
## own (the hazards' seed and order untouched): its back against a wall or a
## machine (under FLUSH), the floor before it free (R-55: every gap to the walls
## and the obstacles under FLUSH or PASSAGE and over), off the ways in (§8яи),
## the doors' fronts, the hero's and the enemies' spawn points, the hazards, the
## fused's rails and the walls' mounts (the neon's, the hologram's: laid before,
## kept); facing away from what it stands against, its cable to it.
class_name MeatProxies
extends RefCounted

const KIND := &"meat_proxy"
## Its body: a square of a 0.30 radius's side (the arena's obstacle box).
const SIZE := Vector2(0.6, 0.6)
## Its back off what it stands against.
const BACK_GAP := 0.1
## R-55 (design §8г.2): a gap under FLUSH is "against"; else PASSAGE at least.
const FLUSH := 0.5
const PASSAGE := 2.5
## Off the doors' fronts, the hero's spawn, the enemies' and the hazards (Workshops').
const FROM_DOOR := 3.0
const FROM_SPAWN := 2.5
const FROM_ENEMY_SPAWN := 1.5
const FROM_HAZARD := 1.5
## The floor before it free this far (PASSAGE), looked at every FRONT_STEP, a
## body of FRONT_RADIUS.
const FRONT_STEP := 0.5
const FRONT_RADIUS := 0.25
## Off a wall's mount (RoomMounts): this deep before its run.
const FROM_MOUNT := 1.5
## Where along an anchor's side a proxy is looked for.
const STEP := 0.5
## How many: a workshop, the checkpoint.
const WORKSHOP_COUNT := Vector2i(3, 5)
const REST_COUNT := Vector2i(1, 2)
## The cable's end on what it stands against: off the proxy's middle along it.
const CABLE_SIDE := 0.45
## The decor item of each: {kind CABLE, obstacle (its index), to (the cable's end
## on the floor at what it stands against), phase (its stance's, 0-1), twitch
## (its head's twitch every this many seconds)}.
const CABLE := "meat_cable"
const TWITCH_SEC := Vector2(6.0, 12.0)


## How many proxies a tier-2 room of form `form` takes (0: none).
static func count_range(form: StringName) -> Vector2i:
	if Workshops.FACTORY_FORMS.has(form):
		return WORKSHOP_COUNT
	if form == RoomTemplates.TIER_REST:
		return REST_COUNT
	return Vector2i.ZERO


## Lays `layout`'s proxies (a tier-2 room of form `form`, its room seed `seed`):
## obstacles of KIND and their decor items (CABLE). Returns how many.
static func place(layout: RoomLayout, form: StringName, seed: int) -> int:
	var wanted := count_range(form)
	if wanted.y <= 0:
		return 0
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(["meat_proxies", String(layout.id), seed])
	var count := rng.randi_range(wanted.x, wanted.y)
	# The fused's rails as they are without the proxies: kept whole.
	var rails := Workshops.rails(layout)
	# The ways in clear now: clear after too.
	var clear_ways: Array[int] = []
	for index in layout.entry_points.size():
		var point := layout.entry_points[index]
		if EntryPoints.walk_clear(layout, point, layout.inward_normal(point)):
			clear_ways.append(index)
	var machines := _shuffled(_spots_of(layout, Workshops.fused_machines(layout)), rng)
	var walls := _shuffled(_wall_spots(layout), rng)
	var placed := 0
	for spot: Dictionary in machines + walls:
		if placed >= count:
			break
		var rect := Rect2(spot["at"] - SIZE * 0.5, SIZE)
		if not _fits(layout, rect, spot["out"], rails, clear_ways):
			continue
		var index := _add(layout, rect, spot["out"])
		layout.decor.append({"kind": CABLE, "obstacle": index,
			"to": spot["back"] + Vector2(-spot["out"].y, spot["out"].x) * rng.randf_range(-CABLE_SIDE, CABLE_SIDE),
			"phase": rng.randf(), "twitch": rng.randf_range(TWITCH_SEC.x, TWITCH_SEC.y)})
		placed += 1
	return placed


## The indices of `layout`'s proxies (obstacles of KIND).
static func of(layout: RoomLayout) -> PackedInt32Array:
	var out := PackedInt32Array()
	for index in layout.obstacles.size():
		if layout.obstacle_kind(index) == KIND:
			out.append(index)
	return out


## The decor item (CABLE) of `layout`'s proxy obstacle `index`; empty if none.
static func cable_of(layout: RoomLayout, index: int) -> Dictionary:
	for item: Dictionary in layout.decor:
		if String(item.get("kind", "")) == CABLE and int(item.get("obstacle", -1)) == index:
			return item
	return {}


## The spots along `rects`' sides: {at (its middle), out (the side's outward
## normal: the way it faces), back (the point of the side behind it)}.
static func _spots_of(layout: RoomLayout, rects: Array[Rect2]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var off := BACK_GAP + SIZE.x * 0.5
	for rect in rects:
		for side: Array in [
			[rect.position, Vector2(rect.end.x, rect.position.y), Vector2(0.0, -1.0)],
			[Vector2(rect.position.x, rect.end.y), rect.end, Vector2(0.0, 1.0)],
			[rect.position, Vector2(rect.position.x, rect.end.y), Vector2(-1.0, 0.0)],
			[Vector2(rect.end.x, rect.position.y), rect.end, Vector2(1.0, 0.0)],
		]:
			out.append_array(_along(side[0], side[1], side[2], off))
	return out


## The spots along `layout`'s walls (the room's bounds, facing in).
static func _wall_spots(layout: RoomLayout) -> Array[Dictionary]:
	var bounds := layout.bounds()
	var off := BACK_GAP + SIZE.x * 0.5
	var out: Array[Dictionary] = []
	for side: Array in [
		[bounds.position, Vector2(bounds.end.x, bounds.position.y), Vector2(0.0, 1.0)],
		[Vector2(bounds.position.x, bounds.end.y), bounds.end, Vector2(0.0, -1.0)],
		[bounds.position, Vector2(bounds.position.x, bounds.end.y), Vector2(1.0, 0.0)],
		[Vector2(bounds.end.x, bounds.position.y), bounds.end, Vector2(-1.0, 0.0)],
	]:
		out.append_array(_along(side[0], side[1], side[2], off))
	return out


static func _along(from: Vector2, to: Vector2, out_way: Vector2, off: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var steps := int(from.distance_to(to) / STEP)
	for step in range(1, steps):
		var back := from.lerp(to, float(step) / steps)
		out.append({"at": back + out_way * off, "out": out_way, "back": back})
	return out


## A proxy may stand at `rect`: on free floor, against a wall or a thing and
## with a passage before it and to every side (R-55), off the doors' fronts, the
## spawns, the hazards, the ways in still clear (`clear_ways`), the fused's
## `rails` and the other proxies.
static func _fits(layout: RoomLayout, rect: Rect2, out_way: Vector2, rails: PackedVector2Array, clear_ways: Array[int]) -> bool:
	var at := rect.get_center()
	if not layout.is_free(at, SIZE.x * 0.5 + 0.02) or layout.on_machine(at, SIZE.x * 0.5):
		return false
	# The floor before it free (the lead's plan: a slot between a column and a
	# machine's face is R-55's "touch" both ways, but a face 0.3 m before his).
	var ahead := SIZE.x * 0.5 + FRONT_STEP
	while ahead <= SIZE.x * 0.5 + PASSAGE + 0.001:
		if not layout.is_free(at + out_way * ahead, FRONT_RADIUS):
			return false
		ahead += FRONT_STEP
	if not _gaps_fit(layout, rect):
		return false
	for door in layout.doors:
		if door.distance_to(at) < FROM_DOOR:
			return false
	if at.distance_to(layout.player_spawn) < FROM_SPAWN:
		return false
	for point in layout.enemy_spawns:
		if point.distance_to(at) < FROM_ENEMY_SPAWN:
			return false
	for list: PackedVector2Array in [layout.panels, layout.pipes, layout.barrels, layout.gas]:
		for point in list:
			if point.distance_to(at) < FROM_HAZARD:
				return false
	if _on_floor_decor(layout, rect):
		return false
	for mount: Dictionary in layout.mounts:
		var inward: Vector2 = mount.get("inward", Vector2.ZERO)
		var along := Vector2(-inward.y, inward.x)
		var off: Vector2 = at - (mount.get("at", Vector2.ZERO) as Vector2)
		if absf(off.dot(along)) < float(mount.get("width", 0.0)) * 0.5 + SIZE.x * 0.5 and off.dot(inward) < FROM_MOUNT:
			return false
	for index in range(0, rails.size() - 1, 2):
		if Geometry2D.get_closest_point_to_segment(at, rails[index], rails[index + 1]).distance_to(at) < Workshops.FUSED_CLEAR + SIZE.x * 0.5:
			return false
	# The ways in clear as they were with it standing (§8яи).
	layout.obstacles.append(rect)
	var ways_kept := true
	for index in clear_ways:
		var point := layout.entry_points[index]
		if not EntryPoints.walk_clear(layout, point, layout.inward_normal(point)):
			ways_kept = false
			break
	layout.obstacles.remove_at(layout.obstacles.size() - 1)
	return ways_kept


## `rect` on the workshops' floor décor (Workshops.redress, laid before): a
## machine's number before it, a puddle under a lamp, a hatched zone, a cable on
## the floor - each kept on free floor as the workshops' own checks have it.
static func _on_floor_decor(layout: RoomLayout, rect: Rect2) -> bool:
	for item: Dictionary in layout.decor:
		match String(item.get("kind", "")):
			"stencil":
				if bool(item.get("floor", false)) and rect.grow(float(item.get("height", Workshops.NUMBER_HEIGHT))).has_point(item["at"]):
					return true
			"wet":
				if rect.grow(float(item.get("size", 1.0)) * Workshops.WET_FREE).has_point(item["at"]):
					return true
			"hatch_zone":
				if rect.grow(0.02).intersects(item["rect"]):
					return true
			"floor_cable":
				var points: PackedVector2Array = item.get("points", PackedVector2Array())
				for i in points.size():
					if rect.grow(0.12).has_point(points[i]) or (i > 0 and rect.grow(0.12).has_point((points[i] + points[i - 1]) * 0.5)):
						return true
	return false


## R-55 for `rect` as the rooms' own check has it (Assemblies.keeps_the_ways:
## every gap to the walls, the obstacles and the holes a touch or a way, unless
## shielded), against one of them at least, and never beside another proxy.
static func _gaps_fit(layout: RoomLayout, rect: Rect2) -> bool:
	var solids := Assemblies.solids_of(layout)
	if not Assemblies.keeps_the_ways(rect, layout, solids):
		return false
	var against := false
	for solid in solids + Assemblies.walls_of(layout):
		against = against or Assemblies.apart(rect, solid) < FLUSH
	for index in layout.obstacles.size():
		if layout.obstacle_kind(index) == KIND and Assemblies.apart(rect, layout.obstacles[index]) < PASSAGE:
			return false
	return against


## Adds `rect` to `layout`'s obstacles as a proxy facing `out_way`; its index.
static func _add(layout: RoomLayout, rect: Rect2, out_way: Vector2) -> int:
	var index := layout.obstacles.size()
	while layout.obstacle_kinds.size() < index:
		layout.obstacle_kinds.append(&"junk")
	while layout.obstacle_yaws.size() < index:
		layout.obstacle_yaws.append(0.0)
	layout.obstacles.append(rect)
	layout.obstacle_kinds.append(KIND)
	# Its yaw (degrees, as the kits': the look turns by minus): a look's front is
	# its -Z (CharacterVisual's), turned out (slice A had it +Z: they faced their machines).
	layout.obstacle_yaws.append(-rad_to_deg(atan2(-out_way.x, -out_way.y)))
	return index


static func _shuffled(items: Array[Dictionary], rng: RandomNumberGenerator) -> Array[Dictionary]:
	for i in range(items.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap := items[i]
		items[i] = items[j]
		items[j] = swap
	return items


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
static var _stance: Animation


## Its cable (a tube): its width, the piece fixed to the nape's socket
## (CablePort's +Z: the way the cable left it, down) - it follows the head - and
## where it meets the floor behind the figure.
const CABLE_RADIUS := 0.022
const CABLE_TOP := 0.22
const CABLE_FLOOR_BACK := 0.42
const CABLE_FLOOR_Y := 0.025
const CABLE_SIDES := 6
const CABLE_COLOR := Color(0.09, 0.09, 0.1)
## Its head's twitch: how long, how far (degrees about the neck's axis).
const JERK_SEC := 0.35
const JERK_DEG := 18.0
const HEAD_BONE := "mixamorig_Head"


## ObstacleLook's: `layout`'s proxy obstacle `index` built into `holder` - the
## figure at its place, facing its way, its cable to `to` (the decor's). Returns 1.
static func build(holder: Node3D, layout: RoomLayout, index: int) -> int:
	var rect := layout.obstacles[index]
	var item := cable_of(layout, index)
	var figure := Figure.new()
	figure.name = "MeatProxy"
	figure.phase = float(item.get("phase", 0.0))
	figure.twitch = float(item.get("twitch", TWITCH_SEC.x))
	figure.cable_to = item.get("to", rect.get_center()) as Vector2
	figure.position = Vector3(rect.get_center().x, 0.0, rect.get_center().y)
	figure.rotation.y = deg_to_rad(-layout.obstacle_yaw(index))
	holder.add_child(figure)
	return 1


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
	var look: CharacterVisual
	var jerk: HeadJerk
	var cable: MeshInstance3D

	func _ready() -> void:
		look = CharacterVisual.new()
		look.name = "Look"
		look.model_name = MeatProxies.MODEL
		look.height = MeatProxies.HEIGHT
		look.spot_strength = 0.0
		look.spot_glow = 0.0
		look.turn_self = false
		look.walk_animation = MeatProxies.OWN_WALK
		look.run_animation = MeatProxies.OWN_WALK
		add_child(look)
		_stand.call_deferred()

	func _stand() -> void:
		if look == null or not look.has_model():
			return
		var player := look.animation_player
		if MeatProxies._stance == null and ResourceLoader.exists(MeatProxies.STANCE_FILE):
			var to_model := ArtModel.to_root(look.skeleton, look.model)
			var to_skeleton := player.get_node(player.root_node).get_path_to(look.skeleton)
			MeatProxies._stance = MixamoClip.retarget(load(MeatProxies.STANCE_FILE) as PackedScene, look.skeleton, to_model, to_skeleton, MixamoClip.HIPS_HEIGHT)
			if MeatProxies._stance != null:
				MeatProxies._stance.loop_mode = Animation.LOOP_LINEAR
		if MeatProxies._stance != null:
			var library := AnimationLibrary.new()
			library.add_animation(MeatProxies.STANCE_NAME, MeatProxies._stance)
			player.add_animation_library(MeatProxies.STANCE_LIBRARY, library)
			look.idle_animation = "%s/%s" % [MeatProxies.STANCE_LIBRARY, MeatProxies.STANCE_NAME]
			# Through the look's own standing (no host: still): its stance played and
			# the hold of the walk's frame it set at the model's coming off - else
			# that hold paused the stance a blend later (slice A's proxies stood still).
			look.call(&"_apply_movement", true)
			player.seek(phase * MeatProxies._stance.length, true)
			# Stood on the floor by its stance at once (not eased in after its cable).
			look.call(&"_ground")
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

	## The socket (CablePort, a BoneAttachment3D on the head) or null.
	func port() -> Node3D:
		return look.model.find_child("CablePort", true, false) as Node3D if look != null and look.has_model() else null

	## The cable: its top piece on the socket, the rest from it down behind the
	## figure to the floor and over the floor to `cable_to` (its own node, still).
	func _lay_cable() -> void:
		var socket := port()
		if socket == null:
			return
		var material := StandardMaterial3D.new()
		material.albedo_color = MeatProxies.CABLE_COLOR
		material.roughness = 0.85
		var top := MeshInstance3D.new()
		top.name = "CableTop"
		var piece := CylinderMesh.new()
		piece.top_radius = MeatProxies.CABLE_RADIUS
		piece.bottom_radius = MeatProxies.CABLE_RADIUS
		piece.height = MeatProxies.CABLE_TOP
		piece.radial_segments = MeatProxies.CABLE_SIDES
		top.mesh = piece
		top.material_override = material
		# The cylinder's axis (+Y) along the socket's +Z, from it out.
		top.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		top.position = Vector3(0.0, 0.0, MeatProxies.CABLE_TOP * 0.5)
		socket.add_child(top)
		# Its still part from just inside the top piece's end (the stance's head
		# moves a little; the overlap hides it).
		var start := to_local(socket.global_transform * Vector3(0.0, 0.0, MeatProxies.CABLE_TOP * 0.8))
		var down := Vector3(0.0, MeatProxies.CABLE_FLOOR_Y, MeatProxies.CABLE_FLOOR_BACK)
		var room := get_parent() as Node3D
		var end_in_room := Vector3(cable_to.x, MeatProxies.CABLE_FLOOR_Y, cable_to.y)
		var end := to_local(room.to_global(end_in_room) if room != null else end_in_room)
		end.y = MeatProxies.CABLE_FLOOR_Y
		var points := PackedVector3Array()
		# Hanging: a curve from the socket down, sagging back off the body.
		var bend := Vector3((start.x + down.x) * 0.5, down.y + (start.y - down.y) * 0.25, maxf(start.z, down.z) + 0.12)
		for i in 13:
			var t := float(i) / 12.0
			points.append(start.lerp(bend, t).lerp(bend.lerp(down, t), t))
		# Over the floor to its end (a slight bend on the way).
		var floor_run := end - down
		var steps := maxi(int(floor_run.length() / 0.25), 1)
		var aside := Vector3(-floor_run.z, 0.0, floor_run.x).normalized() * 0.08
		for i in range(1, steps + 1):
			var t := float(i) / steps
			points.append(down + floor_run * t + aside * sin(PI * t))
		cable = MeshInstance3D.new()
		cable.name = "Cable"
		cable.mesh = MeatProxies.tube(points, MeatProxies.CABLE_RADIUS)
		cable.material_override = material
		cable.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(cable)
		ArtToon.attach(cable)
		ArtToon.attach(top)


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
			if into >= MeatProxies.JERK_SEC:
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
		return way * MeatProxies.JERK_DEG * sin(PI * clampf(into / MeatProxies.JERK_SEC, 0.0, 1.0))

	func _process_modification() -> void:
		var skeleton := get_skeleton()
		var turn := angle()
		if skeleton == null or absf(turn) < 0.01:
			return
		var head := skeleton.find_bone(MeatProxies.HEAD_BONE)
		if head < 0:
			return
		var held := skeleton.get_bone_pose_rotation(head)
		skeleton.set_bone_pose_rotation(head, held * Quaternion(Vector3.UP, deg_to_rad(turn)))
