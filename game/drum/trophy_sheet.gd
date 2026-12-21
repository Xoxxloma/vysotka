## Rules §8яф.22 (task 101): a sheet of «Личное дело» - the hero's file thrown at the
## enemies at a breakdown or the ampoule's prick. It waits `wait` s in his hand (the
## sheets leave one after another, a fan), then flies FLIGHT s on an arc to its enemy,
## following it; there - `damage` × the fists' damage scale as it lands (§8яф.8; the
## hero's blow, PlayerDamage, tagged Trophies.PERSONAL_FILE, no push, no crit). Its
## enemy dead or gone on the way: it falls where it was and does nothing.
## Cold white paper turning as it flies (the lead: no red; nothing like the Kadrovik's
## warm white sheets flung flat in straight lines). Its material kept for the game (warm()).
## No class_name: TrophiesKadr's SHEET.
extends Node3D

## Its way to the enemy (s), its arc's top (m), out of his hand at this height.
const FLIGHT := 0.45
const ARC_HEIGHT := 1.8
const FROM_HEIGHT := 1.3
## The fan: a sheet leaves his hand this far to his side by its place among the others (m).
const FAN := 0.35
## It lands at the enemy's chest; its turns in its flight.
const AT_HEIGHT := 1.0
const TURNS := 2.0
const PAPER := Color(0.86, 0.92, 1.0)
const SIZE := Vector3(0.34, 0.02, 0.46)

var hero: Node3D
var target: Node3D
var damage: float = 80.0
var wait: float = 0.0
## The record (tests): it landed (true) on its enemy (struck).
var landed: bool = false
var struck: bool = false

var _time: float = 0.0
var _from: Vector3 = Vector3.ZERO
var _to: Vector3 = Vector3.ZERO
var _paper: MeshInstance3D

static var _look: StandardMaterial3D
static var _warmed: bool = false


## Call before add_child(): from `p_hero`'s hand to `p_target`; `index` of `count` in the fan.
func setup(p_hero: Node3D, p_target: Node3D, p_damage: float, index: int, count: int, p_wait: float) -> Node3D:
	hero = p_hero
	target = p_target
	damage = p_damage
	wait = maxf(p_wait, 0.0)
	var side := Vector3.RIGHT
	if is_instance_valid(p_hero) and is_instance_valid(p_target):
		var way := Enemy.flat(p_target.global_position) - Enemy.flat(p_hero.global_position)
		if way.length() > 0.01:
			side = way.normalized().cross(Vector3.UP)
	var spread := (float(index) - float(maxi(count, 1) - 1) * 0.5) * FAN
	_from = (Enemy.flat(p_hero.global_position) if is_instance_valid(p_hero) else Vector3.ZERO) + side * spread + Vector3.UP * FROM_HEIGHT
	_to = _target_point()
	return self


func _ready() -> void:
	name = "TrophySheet"
	top_level = true
	global_transform = Transform3D(Basis.IDENTITY, _from)
	_paper = paper()
	add_child(_paper)


func _physics_process(delta: float) -> void:
	delta = WorldTime.delta(self, delta)
	_time += delta
	if landed:
		return
	if _time < wait:
		return
	var share := clampf((_time - wait) / FLIGHT, 0.0, 1.0)
	_to = _target_point()
	var point := _from.lerp(_to, share)
	point.y += sin(share * PI) * ARC_HEIGHT
	global_position = point
	_paper.rotation = Vector3(share * TAU * 0.5, share * TAU * TURNS, 0.0)
	if share >= 1.0:
		_land()


## Where it flies now: its enemy's chest, or where it was last.
func _target_point() -> Vector3:
	if TrophyDesync.alive_of(target.get_instance_id() if is_instance_valid(target) else 0) != null:
		return Enemy.flat(target.global_position) + Vector3.UP * AT_HEIGHT
	return _to


func _land() -> void:
	landed = true
	var enemy := TrophyDesync.alive_of(target.get_instance_id()) if is_instance_valid(target) else null
	if enemy != null and damage > 0.0:
		var way := Enemy.flat(enemy.global_position) - Enemy.flat(_from)
		struck = Trophies.blow(hero if is_instance_valid(hero) else null, enemy, damage * Trophies.fist_scale(), way.normalized() if way.length() > 0.01 else Vector3.FORWARD, 0.0, Trophies.PERSONAL_FILE)
	if is_inside_tree() and get_parent() != null:
		ChamberFx.sparks_burst(get_parent(), global_position, 6, 2.0, 0.25)
	queue_free()


## A sheet of the file: cold white paper.
static func paper() -> MeshInstance3D:
	if _look == null:
		_look = ChamberFx._unshaded(PAPER)
	var mesh := MeshInstance3D.new()
	mesh.name = "Paper"
	var box := BoxMesh.new()
	box.size = SIZE
	mesh.mesh = box
	mesh.material_override = _look
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mesh


## Engineering §7: its paper drawn once a game under the floor at `at` under `parent`.
static func warm(parent: Node, at: Vector3) -> void:
	if _warmed or parent == null or not parent.is_inside_tree():
		return
	_warmed = true
	var sheet := paper()
	sheet.top_level = true
	parent.add_child(sheet)
	sheet.global_position = at + Vector3(0.0, -4.0, 0.0)
	parent.get_tree().create_timer(0.2, true, false, true).timeout.connect(sheet.queue_free)
