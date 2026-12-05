## §8к.6 (task 16, D-053): the lamp of one of the three - the teacher's on his
## desk, the engineer's work lamp hanging over his bench, the doctor's over the
## car's seats. Each one's warm pool: an incandescent lamp of about 2700 K (not
## the amber of the world's tech), its source seen - the green office lamp the
## teacher's desk (teacher_desk) has of its own, a bulb under its shade; a bulb
## in a cage and a bare bulb of primitives, hanging on their cords. Two lights
## at the bulb: "Pool" on the floor and the things
## round the ally (as every plain lamp, RoomLook.PLAIN_LAMP_CULL: no figure), and
## "Glow" on the figures alone (RoomLook.FIGURES_ONLY), near: the ally in its
## light - and the hero, when he walks under it. The figures' own key stays
## light/figure_key (§8и.7); this light is on top of it.
##
## AllyFigure makes it (its `lamp_kind`) and puts it where its bulb is; aim()
## turns a desk lamp's light to a point. No class_name: the figure preloads it.
extends Node3D

const DESK := &"desk"
const CAGE := &"cage"
const BULB := &"bulb"
## 2700 K in sRGB: a blackbody under the CIE 1931 observer, white D65 (the
## probe .logs/game-developer/shelter/kelvin.py: 1.0, 0.682, 0.349).
const INCANDESCENT := Color(1.0, 0.68, 0.35)
## The bulb as it is seen: hotter in the middle than its light, over 1 to glow.
const BULB_COLOR := Color(1.0, 0.86, 0.62)
const BULB_GLOW := 2.4
## The lamps' strength in F1 (both lights, each lamp): 1 as tuned here.
const KEY := &"light/ally_lamp"
const DEFAULT := 1.0
## Each kind's lights: the pool's strength, reach and cone (a spot's, degrees;
## 0: an omni - a bare bulb lights all round), the edge's softness; the glow's
## strength and reach on the figures.
const LIGHTS: Dictionary[StringName, Dictionary] = {
	DESK: {"pool": 5.0, "reach": 3.6, "cone": 80.0, "soft": 1.2, "glow": 1.6, "glow_reach": 2.2},
	CAGE: {"pool": 2.6, "reach": 3.6, "cone": 0.0, "soft": 1.0, "glow": 1.8, "glow_reach": 2.6},
	BULB: {"pool": 2.6, "reach": 3.6, "cone": 0.0, "soft": 1.0, "glow": 1.8, "glow_reach": 2.6},
}
## A hanging lamp's cord goes up this high (the room's ceiling, over the frame)
## unless its figure says lower (cord_top).
const CORD_TOP := 3.4
const METAL := Color(0.13, 0.13, 0.14)
const CORD := Color(0.03, 0.03, 0.03)

## DESK, CAGE or BULB (a bare bulb on its cord: under a shade the game's camera
## from above would see a dark disc, not a lamp); its bulb at this node's origin.
var kind: StringName = CAGE
## Where its cord ends over the floor: the lead on the shelter's frame - the
## doctor's, out in the room, drew a long black line up across the half car.
var cord_top: float = CORD_TOP
var pool: Light3D
var glow: OmniLight3D
var bulb: MeshInstance3D
## What the spot hangs on: aim() turns it.
var _head: Node3D


func _ready() -> void:
	_head = Node3D.new()
	_head.name = "Head"
	# Its -Z (the light's way) straight down till aim() turns it.
	_head.rotation.x = -PI * 0.5
	add_child(_head)
	# DESK: the desk's own lamp is its body; the bulb alone, under its shade.
	match kind:
		BULB:
			_build_bulb()
		CAGE:
			_build_cage()
	_add_bulb()
	_add_lights()
	if not Tuning.value_changed.is_connected(_on_tuning):
		Tuning.value_changed.connect(_on_tuning)


## A spot's light turned to `point` (world).
func aim(point: Vector3) -> void:
	if _head == null or point.distance_to(global_position) < 0.01:
		return
	var up := Vector3.UP if absf((point - global_position).normalized().y) < 0.99 else Vector3.FORWARD
	_head.look_at(point, up)


## Where its light goes (world, normalized): a spot's axis, straight down for a bare bulb.
func axis() -> Vector3:
	var spot := pool as SpotLight3D
	return -spot.global_basis.z.normalized() if spot != null else Vector3.DOWN


func _on_tuning(key: StringName, _value: float) -> void:
	if key == KEY:
		_apply_strength()


func _add_lights() -> void:
	var tuned: Dictionary = LIGHTS.get(kind, LIGHTS[CAGE])
	if float(tuned["cone"]) > 0.0:
		var spot := SpotLight3D.new()
		spot.spot_range = float(tuned["reach"])
		spot.spot_angle = float(tuned["cone"])
		spot.spot_angle_attenuation = float(tuned["soft"])
		pool = spot
		# Along the head's -Z (aim() turns it).
		_head.add_child(spot)
	else:
		var omni := OmniLight3D.new()
		omni.omni_range = float(tuned["reach"])
		omni.omni_attenuation = float(tuned["soft"])
		pool = omni
		add_child(omni)
	pool.name = "Pool"
	pool.light_color = INCANDESCENT
	pool.shadow_enabled = true
	pool.light_specular = 0.0
	pool.light_cull_mask = RoomLook.PLAIN_LAMP_CULL
	glow = OmniLight3D.new()
	glow.name = "Glow"
	glow.light_color = INCANDESCENT
	glow.omni_range = float(tuned["glow_reach"])
	glow.light_specular = 0.0
	glow.light_cull_mask = RoomLook.FIGURES_ONLY
	add_child(glow)
	_apply_strength()


func _apply_strength() -> void:
	var tuned: Dictionary = LIGHTS.get(kind, LIGHTS[CAGE])
	var strength := maxf(Tuning.f(KEY, DEFAULT), 0.0)
	if pool != null:
		pool.light_energy = float(tuned["pool"]) * strength
	if glow != null:
		glow.light_energy = float(tuned["glow"]) * strength


func _add_bulb() -> void:
	var ball := SphereMesh.new()
	ball.radius = 0.035 if kind == DESK else 0.055
	ball.height = ball.radius * 2.0
	ball.radial_segments = 16
	ball.rings = 8
	var hot := StandardMaterial3D.new()
	hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hot.albedo_color = Color(BULB_COLOR.r * BULB_GLOW, BULB_COLOR.g * BULB_GLOW, BULB_COLOR.b * BULB_GLOW)
	ball.material = hot
	bulb = MeshInstance3D.new()
	bulb.name = "Bulb"
	bulb.mesh = ball
	bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bulb)


## The engineer's work lamp: a bulb in a wire cage on its cord, a black socket
## over it, the cord up out of the frame.
func _build_cage() -> void:
	var metal := _material(METAL, 0.6, 0.45)
	var socket := _cylinder("Socket", 0.03, 0.035, 0.07, _material(CORD, 0.0, 0.7))
	socket.position = Vector3(0.0, 0.085, 0.0)
	add_child(socket)
	add_child(_cord(0.12))
	# The cage: two rings and four bars round the bulb.
	for ring_at in [-0.08, 0.07]:
		var ring := MeshInstance3D.new()
		ring.name = "Ring"
		var torus := TorusMesh.new()
		torus.inner_radius = 0.072
		torus.outer_radius = 0.082
		torus.material = metal
		ring.mesh = torus
		ring.position = Vector3(0.0, ring_at, 0.0)
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ring)
	for bar_index in 4:
		var angle := TAU * bar_index / 4.0 + PI * 0.25
		var bar := _cylinder("Bar", 0.005, 0.005, 0.16, metal)
		bar.position = Vector3(cos(angle) * 0.077, -0.005, sin(angle) * 0.077)
		add_child(bar)
	# The hook it hangs by, to the side: a short bar out of the socket.
	var hook := _cylinder("Hook", 0.005, 0.005, 0.1, metal)
	hook.rotation.z = PI * 0.5
	hook.position = Vector3(0.06, 0.1, 0.0)
	add_child(hook)


## The doctor's lamp over the car's seats: a bare bulb in its black socket on
## its cord.
func _build_bulb() -> void:
	var socket := _cylinder("Socket", 0.024, 0.028, 0.07, _material(CORD, 0.0, 0.7))
	socket.position = Vector3(0.0, 0.085, 0.0)
	add_child(socket)
	add_child(_cord(0.12))


## The cord from `from` over the bulb up to cord_top over the floor.
func _cord(from: float) -> MeshInstance3D:
	var up := maxf(cord_top - position.y - from, 0.1)
	var cord := _cylinder("Cord", 0.007, 0.007, up, _material(CORD, 0.0, 0.8))
	cord.position = Vector3(0.0, from + up * 0.5, 0.0)
	return cord


func _cylinder(part: String, top: float, bottom: float, tall: float, material: Material) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = tall
	mesh.radial_segments = 20
	mesh.rings = 1
	mesh.material = material
	var node := MeshInstance3D.new()
	node.name = part
	node.mesh = mesh
	# The lamp never shades its own light.
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


static func _material(colour: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.metallic = metallic
	material.roughness = roughness
	return material
