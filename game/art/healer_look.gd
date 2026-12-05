## The look of the healer (rules §7, the author's pest exterminator: assets/
## characters/healer): it walks unsteadily and runs on its clips; while its beam
## heals it sprays from the hip as the concept holds the sprayer - its walk and
## stance go on, the lance turns at whom it heals (Meshy's Walk_Backward_While_
## Shooting is a rifle's aim: the left hand lifts the canister to the face); a
## stun, a throw and a hold are Hit_Reaction; death, dying_backwards.
## In its hands the sprayer's two parts (art/props/healer_sprayer): the canister
## hangs upright from the left palm, the brass lance lies along the right
## forearm, its nozzle out - the beam comes from there (nozzle()). The hose
## between them is a sagging curve, pale green as the liquid and the beam: the
## only pale green on it (the lead).
class_name HealerLook
extends CharacterVisual

enum Mode { MOVE, SPRAY, STUN, HELD, THROWN }

const WALK := "Unsteady_Walk"
const RUN := "RunFast"
const IDLE := "Idle"
## Spraying, the lance points at the ally's chest this high.
const AIM_HEIGHT := 0.9
const HIT := "Hit_Reaction"
const HIT_BY := 0.6
const STUN_SEC := 0.35
const THROWN_SEC := 0.45

const PROP_PATH := "res://art/props/healer_sprayer/sprayer.glb"
## The parts in the prop's own measure (metres of its file), times PROP_SCALE.
const PROP_SCALE := 0.9
## Its picture darkened (§10.8: every character darker than the floor and the
## walls; the file's picture is light, as the white props of 720e863 were).
const PROP_TINT := 0.62
const CANISTER := "canister"
const LANCE := "lance"
## The canister's handle (held in the left palm) and the end of its hose stub.
const CANISTER_HANDLE := Vector3(0.067, 0.213, 0.005)
const CANISTER_VALVE := Vector3(-0.087, 0.117, -0.117)
## The lance lies along its X: the hose goes in at its rear, the pistol grip is
## held in the right palm, the nozzle is its front; its grip hangs along its +Z.
const LANCE_REAR := Vector3(-0.352, -0.004, 0.012)
const LANCE_GRIP := Vector3(-0.22, 0.0, 0.03)
const LANCE_NOZZLE := Vector3(0.352, -0.003, 0.014)
## Let go on death: the canister's bottom under its centre, the lance's half
## thickness lying on its side, the fall's seconds.
const CANISTER_BOTTOM := 0.227
const LANCE_HALF_THICK := 0.065
const DROP_SEC := 0.35
## The palm: this share of the way from the wrist to the middle finger's tip.
const PALM := 0.45
const LEFT_HAND := "mixamorig_LeftHand"
const LEFT_TIP := "mixamorig_LeftHandMiddle4"
const RIGHT_HAND := "mixamorig_RightHand"
const RIGHT_TIP := "mixamorig_RightHandMiddle4"
const RIGHT_FOREARM := "mixamorig_RightForeArm"
## The hose: its thickness, how far it sags under each end, how finely it is drawn.
const HOSE_RADIUS := 0.018
const HOSE_SAG := 0.45
const HOSE_SEGMENTS := 18
const HOSE_SIDES := 6
const HOSE_COLOR := Palette.HEAL
const HOSE_GLOW := 0.35

var mode: Mode = Mode.MOVE
var canister: Node3D
var lance: Node3D
var hose: MeshInstance3D
var _hose_mesh: ImmediateMesh
var _bones: Dictionary[String, int] = {}


func _take_model(scene: Node3D) -> void:
	super._take_model(scene)
	if not has_model() or skeleton == null:
		return
	for bone_name: String in [LEFT_HAND, LEFT_TIP, RIGHT_HAND, RIGHT_TIP, RIGHT_FOREARM]:
		_bones[bone_name] = skeleton.find_bone(bone_name)
	var prop := ArtModel.load_scene(PROP_PATH)
	if prop == null:
		return
	canister = _part(prop, CANISTER, "Canister")
	lance = _part(prop, LANCE, "Lance")
	prop.free()
	_build_hose()
	_place_props()


## The mesh of `part` out of the prop, in a holder of its own named `holder`
## (its geometry centred on it), styled and flashed as the body is.
func _part(prop: Node3D, part: String, holder_name: String) -> Node3D:
	var found := prop.find_child(part, true, false) as Node3D
	if found == null:
		push_warning("art: the healer's sprayer has no %s" % part)
		return null
	var holder := Node3D.new()
	holder.name = holder_name
	holder.top_level = true
	add_child(holder)
	found.get_parent().remove_child(found)
	found.owner = null
	found.transform = Transform3D.IDENTITY
	holder.add_child(found)
	for node in holder.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		mesh.layers = 1 << (CHARACTER_LAYER - 1)
		_meshes.append(mesh)
		for surface in mesh.get_surface_override_material_count():
			var material := mesh.get_active_material(surface) as BaseMaterial3D
			if material != null:
				material = material.duplicate() as BaseMaterial3D
				material.albedo_color *= Color(PROP_TINT, PROP_TINT, PROP_TINT)
				mesh.set_surface_override_material(surface, material)
	ArtToon.attach(holder)
	return holder


func _build_hose() -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = HOSE_COLOR
	material.roughness = 0.55
	# A little of its own light: pale green in a dim room too, as the liquid.
	material.emission_enabled = true
	material.emission = HOSE_COLOR
	material.emission_energy_multiplier = HOSE_GLOW
	_hose_mesh = ImmediateMesh.new()
	hose = MeshInstance3D.new()
	hose.name = "Hose"
	hose.mesh = _hose_mesh
	hose.material_override = material
	hose.top_level = true
	hose.layers = 1 << (CHARACTER_LAYER - 1)
	hose.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hose.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(hose)


func _process(delta: float) -> void:
	super._process(delta)
	_place_props()


func _drive(delta: float) -> void:
	var healer := host as Support
	if healer != null:
		var next := _mode_of(healer)
		if next != mode:
			var was := mode
			mode = next
			_enter(was)
	super._drive(delta)


func _mode_of(healer: Support) -> Mode:
	if healer.is_thrown():
		return Mode.THROWN
	if healer.is_held():
		return Mode.HELD
	if healer.is_stunned():
		return Mode.STUN
	if healer.is_beaming():
		return Mode.SPRAY
	return Mode.MOVE


func _enter(_was: Mode) -> void:
	match mode:
		Mode.STUN:
			play_action(HIT, STUN_SEC, 0.0, HIT_BY, INF)
		Mode.THROWN:
			play_action(HIT, THROWN_SEC, 0.0, HIT_BY, INF)
		Mode.HELD:
			hold_pose(HIT, HIT_BY * 0.5)
		_:
			# The move and the spray: its walk and stance (the lance aims, _place_props).
			end_action()


## Dying it lets go: the canister and the lance fall to the floor where they were
## and lie with the corpse, sinking with it; the hose goes.
func _on_died(hit: HitInfo) -> void:
	var body := model
	var floor_y := host.global_position.y if host != null else 0.0
	var size := PROP_SCALE * global_basis.get_scale().x
	super._on_died(hit)
	if body == null or model != null or not is_instance_valid(body):
		return
	var corpse := body.get_parent() as Node3D
	if corpse == null or not corpse.is_in_group(CORPSES_GROUP):
		return
	if hose != null:
		hose.queue_free()
		hose = null
	for part: Node3D in [canister, lance]:
		if part == null or not is_instance_valid(part):
			continue
		var from := part.global_transform
		part.top_level = false
		part.reparent(corpse, false)
		part.global_transform = from
		var to := _lying(part, from, floor_y, size)
		var fall := part.create_tween()
		fall.tween_method(func(t: float) -> void: part.global_transform = from.interpolate_with(to, t * t), 0.0, 1.0, DROP_SEC)
	canister = null
	lance = null


## Where a part let go comes to lie: the canister upright on its bottom, the
## lance flat on its side, both under where they were.
func _lying(part: Node3D, from: Transform3D, floor_y: float, size: float) -> Transform3D:
	if part == canister:
		var turn := Basis(Vector3.UP, from.basis.orthonormalized().get_euler().y)
		return Transform3D(turn.scaled(Vector3.ONE * size), Vector3(from.origin.x, floor_y + CANISTER_BOTTOM * size, from.origin.z))
	var along := Vector3(from.basis.x.x, 0.0, from.basis.x.z)
	along = along.normalized() if along.length_squared() > 0.0001 else Vector3.RIGHT
	var side := along.cross(Vector3.UP).normalized()
	var basis := Basis(along, side.cross(along), side).scaled(Vector3.ONE * size)
	return Transform3D(basis, Vector3(from.origin.x, floor_y + LANCE_HALF_THICK * size, from.origin.z))


## Where the beam comes out: the tip of the lance's nozzle; INF with no model.
func nozzle() -> Vector3:
	if lance == null or not is_instance_valid(lance):
		return Vector3.INF
	return lance.global_transform * LANCE_NOZZLE


func _bone_at(bone_name: String) -> Vector3:
	var bone: int = _bones.get(bone_name, -1)
	if bone < 0:
		return Vector3.INF
	return skeleton.global_transform * skeleton.get_bone_global_pose(bone).origin


func _palm(hand: String, tip: String) -> Vector3:
	var wrist := _bone_at(hand)
	var end := _bone_at(tip)
	if not wrist.is_finite():
		return Vector3.INF
	return wrist.lerp(end, PALM) if end.is_finite() else wrist


## The canister upright from the left palm, the lance along the right forearm,
## the hose between them; each frame, as the clips move the hands.
func _place_props() -> void:
	if not has_model() or skeleton == null:
		return
	var size := PROP_SCALE * global_basis.get_scale().x
	var turn := global_basis.orthonormalized()
	var left := _palm(LEFT_HAND, LEFT_TIP)
	if canister != null and left.is_finite():
		var basis := turn.scaled(Vector3.ONE * size)
		canister.global_transform = Transform3D(basis, left - basis * CANISTER_HANDLE)
	var right := _palm(RIGHT_HAND, RIGHT_TIP)
	var elbow := _bone_at(RIGHT_FOREARM)
	var wrist := _bone_at(RIGHT_HAND)
	if lance != null and right.is_finite() and elbow.is_finite() and wrist.is_finite():
		var along := (wrist - elbow).normalized()
		# Spraying, from the hip at whom it heals.
		var healer := host as Support
		if mode == Mode.SPRAY and healer != null and is_instance_valid(healer.beam_target):
			var aim := healer.beam_target.global_position + Vector3(0.0, AIM_HEIGHT, 0.0) - right
			if aim.length_squared() > 0.01:
				along = aim.normalized()
		if along.length_squared() < 0.5:
			along = -turn.z
		var down := Vector3.DOWN - along * along.dot(Vector3.DOWN)
		if down.length_squared() < 0.0001:
			down = turn.z
		down = down.normalized()
		# Its X along the forearm, its grip (+Z) down, Y their cross.
		var basis := Basis(along, down.cross(along), down).scaled(Vector3.ONE * size)
		lance.global_transform = Transform3D(basis, right - basis * LANCE_GRIP)
	_draw_hose(size)


func _draw_hose(size: float) -> void:
	if _hose_mesh == null or canister == null or lance == null:
		return
	var from := canister.global_transform * CANISTER_VALVE
	var to := lance.global_transform * LANCE_REAR
	var sag := Vector3.DOWN * HOSE_SAG * size
	var a := from + sag
	var b := to + sag * 0.8
	var points: Array[Vector3] = []
	for i in HOSE_SEGMENTS + 1:
		var t := float(i) / HOSE_SEGMENTS
		var u := 1.0 - t
		points.append(from * u * u * u + a * 3.0 * u * u * t + b * 3.0 * u * t * t + to * t * t * t)
	var radius := HOSE_RADIUS * size / PROP_SCALE
	_hose_mesh.clear_surfaces()
	_hose_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array[PackedVector3Array] = []
	var normals: Array[PackedVector3Array] = []
	for i in points.size():
		var ahead := points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]
		if ahead.length_squared() < 0.000001:
			ahead = Vector3.FORWARD
		ahead = ahead.normalized()
		var side := ahead.cross(Vector3.UP)
		if side.length_squared() < 0.0001:
			side = ahead.cross(Vector3.RIGHT)
		side = side.normalized()
		var up := side.cross(ahead).normalized()
		var ring := PackedVector3Array()
		var ring_normals := PackedVector3Array()
		for k in HOSE_SIDES:
			var angle := TAU * k / HOSE_SIDES
			var out := side * cos(angle) + up * sin(angle)
			ring.append(points[i] + out * radius)
			ring_normals.append(out)
		rings.append(ring)
		normals.append(ring_normals)
	for i in rings.size() - 1:
		for k in HOSE_SIDES:
			var n := (k + 1) % HOSE_SIDES
			for corner: Vector2i in [Vector2i(i, k), Vector2i(i + 1, k), Vector2i(i + 1, n), Vector2i(i, k), Vector2i(i + 1, n), Vector2i(i, n)]:
				_hose_mesh.surface_set_normal(normals[corner.x][corner.y])
				_hose_mesh.surface_add_vertex(rings[corner.x][corner.y])
	_hose_mesh.surface_end()
	hose.global_transform = Transform3D.IDENTITY
