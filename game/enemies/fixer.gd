## Rules §8т.1 with the critic's §8т.7 (task 21, idea 4): the fixer (наладчик) -
## control. Keeps `fixer/keep_min`..`fixer/keep_max` 6-8 m from the hero, as a
## shooter does, and never strikes. Every `fixer/zone_period` 7 s it sets a
## zone of interference (FixerZone) where the hero stands: its telegraph
## `fixer/zone_warn` 0.5 s, then the field `fixer/zone_sec` 5 s slowing his walk
## `fixer/slow` 30 % inside (task 51: 40 before); one zone of a fixer at a time. A blow of the hero's
## in the telegraph breaks the setting, as a punch breaks the healer's beam
## (§7): the zone gone, the fixer stunned `fixer/interrupt_stun`, its period
## from the start. Health `fixer/hp` 60.
## Task 28, §5: its look its own model (FixerLook: 1.85 m to its head, 2.36 with
## its antennas; amber lights on their tips and a flat dish on a mast, §8як.14),
## its body a capsule of radius 0.35; without the model (the capsules asked for,
## a clone without LFS) the old primitives on the capsule - a grey-blue robe
## over it, a box of a pack with an antenna.
class_name Fixer
extends Enemy

const ROLE := &"fixer"
const TUNING: Dictionary[StringName, float] = {
	&"fixer/hp": 60.0,
	&"fixer/speed": 4.6,
	&"fixer/keep_min": 6.0,
	&"fixer/keep_max": 8.0,
	&"fixer/zone_period": 7.0,
	&"fixer/zone_radius": 3.0,
	&"fixer/zone_warn": 0.5,
	&"fixer/zone_sec": 5.0,
	&"fixer/slow": 0.3,
	&"fixer/interrupt_stun": 0.5,
	## The first zone this long after it came (not the whole period).
	&"fixer/first_zone": 3.0,
}
const ARRIVED := 0.6
const ROOM_MARGIN := 1.0
## Its robe's grey-blue (no signal colour) over the model, and its pack.
const ROBE := Color(0.32, 0.38, 0.46, 0.55)
const PACK := Color(0.26, 0.28, 0.3)
const ANTENNA := Color(0.55, 0.57, 0.6)

## The zone it set (warning or field); null for none.
var zone: FixerZone
## Zones set and broken in the warning (tests, the record).
var zones_set: int = 0
var zones_broken: int = 0
var _period_left: float = 0.0


func _init() -> void:
	role = ROLE


func _ready() -> void:
	super._ready()
	_period_left = tune(&"fixer/first_zone")
	_dress()


func _exit_tree() -> void:
	# Its zone in the warning goes with it; a field runs its time out.
	if zone != null and is_instance_valid(zone) and zone.is_warning():
		zone.cancel()


func _tuning() -> Dictionary[StringName, float]:
	return TUNING


func _max_hp() -> float:
	return tune(&"fixer/hp")


## True while its zone is in its telegraph (a blow breaks it now).
func is_setting() -> bool:
	return zone != null and is_instance_valid(zone) and zone.is_warning()


func _tick(delta: float) -> void:
	if zone != null and not is_instance_valid(zone):
		zone = null
	if not has_live_target():
		stop()
		return
	_period_left -= delta
	if _period_left <= 0.0 and zone == null:
		_set_zone()
	# §8яз: the last enemy of the room keeps no distance; it stands, its zones on.
	var spot := Flat.of(global_position) if is_last_in_room() else _keep_spot()
	if Flat.distance(spot, global_position) > ARRIVED:
		walk_to(spot, tune(&"fixer/speed") * pace(), delta)
	else:
		stop()
	face(direction_to_target())


## A zone where the hero stands now.
func _set_zone() -> void:
	Events.sfx.emit(&"fixer_tune", global_position)  # Task 47.7, No. 71.
	_period_left = tune(&"fixer/zone_period")
	zone = FixerZone.make(target.global_position)
	var parent := get_parent() if get_parent() != null else get_tree().current_scene
	parent.add_child(zone)
	zones_set += 1


## §8т.1: a blow of the hero's in the telegraph breaks the setting (his fists,
## the strong strike and the dash's strike are melee).
func _on_hit_taken(hit: HitInfo) -> void:
	if not is_setting() or hit.kind != HitInfo.KIND_MELEE:
		return
	Events.sfx.emit(&"fixer_cut", global_position)  # Task 47.7, No. 73.
	zone.cancel()
	zone = null
	zones_broken += 1
	_period_left = tune(&"fixer/zone_period")
	stun(tune(&"fixer/interrupt_stun"))


## Where it wants to stand: away from the hero along the line it stands on,
## keep_min..keep_max from him, inside the room.
func _keep_spot() -> Vector3:
	var hero := Flat.of(target.global_position)
	var offset := Flat.of(global_position) - hero
	if offset.length() < 0.01:
		offset = -direction_to_target()
	var near := tune(&"fixer/keep_min") + ARRIVED
	var far := maxf(tune(&"fixer/keep_max") - ARRIVED, near)
	var spot := hero + offset.normalized() * clampf(offset.length(), near, far)
	if room_nav != null:
		var room := room_nav.bounds().grow(-ROOM_MARGIN)
		if room.has_area():
			spot.x = clampf(spot.x, room.position.x, room.end.x)
			spot.z = clampf(spot.z, room.position.y, room.end.y)
	return spot


## The robe's grey-blue over its model, the pack and its antenna on its back.
func _dress() -> void:
	if visual == null:
		return
	var look := visual.get_node_or_null(^"Look") as CharacterVisual
	if look != null and look.has_model():
		return
	var robe := StandardMaterial3D.new()
	robe.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	robe.albedo_color = ROBE
	for node in visual.find_children("*", "GeometryInstance3D", true, false):
		(node as GeometryInstance3D).material_overlay = robe
	var pack := MeshInstance3D.new()
	pack.name = "Pack"
	var box := BoxMesh.new()
	box.size = Vector3(0.45, 0.55, 0.25)
	var pack_material := StandardMaterial3D.new()
	pack_material.albedo_color = PACK
	box.material = pack_material
	pack.mesh = box
	# On its back (+Z: the model faces -Z, Enemy.face).
	pack.position = Vector3(0.0, 1.25, 0.32)
	visual.add_child(pack)
	var antenna := MeshInstance3D.new()
	antenna.name = "Antenna"
	var rod := CylinderMesh.new()
	rod.top_radius = 0.015
	rod.bottom_radius = 0.02
	rod.height = 0.7
	var rod_material := StandardMaterial3D.new()
	rod_material.albedo_color = ANTENNA
	rod.material = rod_material
	antenna.mesh = rod
	antenna.position = Vector3(0.12, 1.85, 0.36)
	visual.add_child(antenna)
