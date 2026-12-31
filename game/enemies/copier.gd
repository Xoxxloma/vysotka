## The copier, tier 3's support (§8ях.7): walks to the crowd's middle, no aura. Every `copier/period` she scans
## the nearest live non-copy enemy (a hit cuts the scan) and stands up its copy beside it: ×`copier/copy_share`,
## no elite, no loot, translucent grey «КОПИЯ», capped by copier/copies_max and copier/room_max; copies stay.
class_name Copier
extends Support

const ROLE := &"copier"
const TUNING_OWN: Dictionary[StringName, float] = {
	&"copier/hp": 40.0,
	&"copier/speed": 4.9,
	&"copier/first": 3.0,
	&"copier/period": 6.0,
	&"copier/scan": 1.2,
	&"copier/cut": 0.6,
	&"copier/copy_share": 0.5,
	&"copier/copies_max": 2.0,
	&"copier/reach": 10.0,
	&"copier/room_max": 10.0,
}
## How a tier scales its knobs (Knob, Tiers): the health and the blows.
const KNOB_TRAITS_OWN: Dictionary[StringName, StringName] = {
	&"copier/hp": Knob.TIER_HP,
}
const KEY_MAP: Dictionary[StringName, StringName] = {&"support/hp": &"copier/hp", &"support/speed": &"copier/speed"}
## A copy stands up this far from its original (metres past both bodies).
const BESIDE := 0.6
## The scan's line on the floor (metres wide).
const LINE_WIDTH := 0.12
const NOMENKLATURA_SCENE := "res://enemies/nomenklatura.tscn"

## Copies made, scans cut (tests, the record).
var copies_made: int = 0
var scans_cut: int = 0
var _period_left: float = -1.0
var _scan_left: float = 0.0
var _scanned: Enemy = null
var _copies: Array[Enemy] = []
var _line: Telegraph


func _init() -> void:
	super()
	role = ROLE


func _ready() -> void:
	super._ready()
	_line = make_telegraph()
	_line.name = "ScanLine"
	_period_left = tune(&"copier/first")


func _tuning() -> Dictionary[StringName, float]:
	var all: Dictionary[StringName, float] = Support.TUNING.duplicate()
	all.merge(TUNING_OWN, true)
	return all


func tune(key: StringName) -> float:
	return super.tune(KEY_MAP.get(key, key))


func _max_hp() -> float:
	return tune(&"copier/hp")


## No aura.
func has_aura() -> bool:
	return false


## §8ях.3: never an elite (a copy of an elite as an elite - a snowball).
func make_elite() -> void:
	pass


## True while she scans.
func is_scanning() -> bool:
	return _scanned != null


## The one she scans now (null none).
func scanned() -> Enemy:
	return _scanned


## Seconds before her next scan may begin.
func period_left() -> float:
	return _period_left


## True for an enemy that is a copy.
static func is_copy(enemy: Node) -> bool:
	return enemy is Actor and (enemy as Actor).copy_share > 0.0


func _tick(delta: float) -> void:
	super._tick(delta)
	if not has_live_target() or not _can_act():
		return
	if _scanned != null:
		_scan(delta)
		return
	_period_left -= delta
	if _period_left > 0.0 or is_copy(self):
		return
	var picked := _pick()
	if picked == null:
		return
	_scanned = picked
	_scan_left = tune(&"copier/scan")
	Events.sfx_loop.emit(&"copier_scan_loop", self, true)


func _scan(delta: float) -> void:
	if not _copyable(_scanned):
		_end_scan()
		return
	_scan_left -= delta
	face(Flat.of(_scanned.global_position) - Flat.of(global_position))
	var from := Flat.of(global_position)
	var to := Flat.of(_scanned.global_position)
	_line.show_path(from, to, from.lerp(to, clampf(1.0 - _scan_left / maxf(tune(&"copier/scan"), 0.001), 0.0, 1.0)), LINE_WIDTH)
	if _scan_left > 0.0:
		return
	var original := _scanned
	_end_scan()
	make_copy(original)


func _end_scan() -> void:
	_scanned = null
	Events.sfx_loop.emit(&"copier_scan_loop", self, false)
	_scan_left = 0.0
	_period_left = tune(&"copier/period")
	if _line != null:
		_line.clear()


## A hit in her scan cuts it: stunned copier/cut, the period anew.
func _on_hit(_hit: HitInfo) -> void:
	if health.is_dead() or _scanned == null:
		return
	scans_cut += 1
	Events.sfx.emit(&"copier_cut", global_position)
	_end_scan()
	stun(tune(&"copier/cut"))


func _interrupt() -> void:
	if _scanned != null:
		_end_scan()


## The nearest enemy she may copy now; null none (her copies' most, the room full).
func _pick() -> Enemy:
	_prune()
	if _copies.size() >= roundi(tune(&"copier/copies_max")):
		return null
	var alive := 0
	var best: Enemy = null
	var best_distance := tune(&"copier/reach")
	for node in get_tree().get_nodes_in_group(Groups.ENEMIES):
		var other := node as Enemy
		if other == null or other.health == null or other.health.is_dead():
			continue
		alive += 1
		if other == self or not _copyable(other):
			continue
		var distance := Flat.distance(other.global_position, global_position)
		if distance <= best_distance:
			best_distance = distance
			best = other
	if alive >= roundi(tune(&"copier/room_max")):
		return null
	return best


func _copyable(other: Enemy) -> bool:
	return other != null and is_instance_valid(other) and not other.is_queued_for_deletion() and other.health != null \
		and not other.health.is_dead() and other._takes_space() and not is_copy(other) and not Phantom.is_phantom(other) \
		and not other.scene_file_path.is_empty()


func _prune() -> void:
	for index in range(_copies.size() - 1, -1, -1):
		var copy := _copies[index]
		if not is_instance_valid(copy) or copy.health == null or copy.health.is_dead():
			_copies.remove_at(index)


## `original`'s copy beside it: its scene (the chief's a plain Nomenklatura man),
## health and blows ×copier/copy_share, no elite; the room counts it.
func make_copy(original: Enemy) -> Enemy:
	var path := original.scene_file_path
	var chief := original as ChiefOfDepartment
	if chief != null:
		path = NOMENKLATURA_SCENE
	var scene := load(path) as PackedScene
	if scene == null:
		return null
	var copy := scene.instantiate() as Enemy
	if copy == null:
		return null
	var share := tune(&"copier/copy_share")
	copy.copy_share = share
	copy.wave_scene = scene
	copy.setup(target, original.room_nav)
	copy.position = _beside(original, copy.body_radius)
	original.get_parent().add_child(copy)
	copy.health.set_max_hp(copy.health.max_hp * share, false)
	copy.health.restore_to(1.0)
	copy.spawn_in(RoomWaves.spawn_mark())
	CopyStamp.put(copy)
	Events.sfx.emit(&"copier_copy", copy.global_position)
	var waves := RoomWaves.running(get_tree())
	if waves != null:
		waves.adopt(copy)
	_copies.append(copy)
	copies_made += 1
	if chief != null:
		chief.copied()
	return copy


## A walkable spot beside `original` for a body of `radius`.
func _beside(original: Enemy, radius: float) -> Vector3:
	var away := Flat.of(original.global_position) - Flat.of(global_position)
	var side := away.cross(Vector3.UP).normalized() if away.length() > 0.05 else Vector3.RIGHT
	var at := Flat.of(original.global_position) + side * (original.body_radius + radius + BESIDE)
	if original.room_nav != null:
		var open := original.room_nav.nearest_open(Vector2(at.x, at.z))
		at = Vector3(open.x, 0.0, open.y)
	return at
