## Rules §8яв.1 (the author's task 24, D-075) with the critic's §8яв.3а: the
## inspector of quality control (контролёр ОТК) - tier 2's support, in the
## healer's place. It heals nobody. It keeps `inspector/keep_min` 8 -
## `inspector/keep_max` 10 m from the hero (the healer's ways on its own
## numbers). Every `inspector/period` 6 s (the first `inspector/first` after it
## comes) it raises its stamp `inspector/warn` 0.5 s, then stamps «БРАК» on the
## hero at once if it sees him (a clear line, `inspector/reach` 12 m: a cover
## saves him). The mark lasts `inspector/mark_sec` 5 s; a second stamp renews
## it, never doubles it. While it lasts every enemy's blow on the hero from
## within `inspector/near` 8 m of him does ×(1 + `inspector/boost` 0.25) - not
## a hazard's, the pit's, a phantom's or a boss's. A blow of the hero's on the
## inspector takes the mark off. The mark is seen at his health bar only
## (§8яд.5б, the critic: over his head stands the chamber's mark) - GameHud's red
## frame and «БРАК +25 %» (STAMP_DEFECT: a danger); nothing on the floor (the red
## outline there is the fixer's). His teal stays.
## Health `inspector/hp` - the healer's 35 (tier 2 scales it). Task 28, §5: its
## look its own model (InspectorLook: 2.7 m, the stamp in its right hand, the
## clipboard in its left, the goggles), its body a capsule 2.7 m, radius 0.35;
## without the model (the capsules asked for, a clone without LFS) the old
## primitives - a clipboard stamp, loupe goggles - on the capsule.
class_name Inspector
extends Support

const ROLE := &"inspector"
const TUNING_OWN: Dictionary[StringName, float] = {
	&"inspector/hp": 35.0,
	&"inspector/speed": 4.9,
	&"inspector/keep_min": 8.0,
	&"inspector/keep_max": 10.0,
	&"inspector/first": 3.0,
	&"inspector/period": 6.0,
	&"inspector/warn": 0.5,
	&"inspector/reach": 12.0,
	&"inspector/mark_sec": 5.0,
	&"inspector/near": 8.0,
	&"inspector/boost": 0.25,
}
## The healer's keys its machinery reads, read as its own.
const KEYS: Dictionary[StringName, StringName] = {
	&"support/hp": &"inspector/hp", &"support/speed": &"inspector/speed",
	&"support/keep_min": &"inspector/keep_min", &"support/keep_max": &"inspector/keep_max",
}
## The word of the stamp (the strings table).
const STAMP_KEY := &"STAMP_DEFECT"
## A blow of the hero's that takes the mark off.
const HEROS: Array[StringName] = [HitInfo.KIND_MELEE, HitInfo.KIND_THROW, HitInfo.KIND_DRUM]
## Its look's parts: the stamp's board, the goggles (no signal colour).
const BOARD := Color(0.62, 0.6, 0.55)
const GOGGLES := Color(0.18, 0.19, 0.21)
## The capsule without the model (2.7 m): the primitives' heights the healer's
## 1.8 m ones times this.
const TALL := 1.5
## The board raised this much in the stamp's windup.
const RAISED := 0.45


## The mark «БРАК» on the hero: a node beside him (in the room, not in his
## tree: his teal stays his own), following him, his health's pre_hit while it
## lasts (the one there before asked first). One at a time: a second stamp renews it.
class Mark:
	extends Node3D

	const GROUP := &"defect_marks"

	var hero: Player
	var left: float = 0.0
	var _previous: Callable = Callable()

	func _ready() -> void:
		add_to_group(GROUP)
		top_level = true
		_follow()

	func hook() -> void:
		if hero == null or hero.health == null:
			return
		_previous = hero.health.pre_hit
		hero.health.pre_hit = _boost

	func _physics_process(delta: float) -> void:
		left -= delta
		if left <= 0.0 or hero == null or not is_instance_valid(hero) or hero.health.is_dead():
			take_off()
			return
		_follow()

	func _process(_delta: float) -> void:
		_follow()

	func _follow() -> void:
		if hero != null and is_instance_valid(hero):
			global_position = hero.global_position

	## The mark gone: his health's pre_hit back as it was.
	func take_off() -> void:
		if hero != null and is_instance_valid(hero) and hero.health != null and hero.health.pre_hit == _boost:
			hero.health.pre_hit = _previous
		left = 0.0
		if not is_queued_for_deletion():
			queue_free()

	## Its word (at the health bar, GameHud).
	func text() -> String:
		return Strings.of(STAMP_KEY)

	func _boost(hit: HitInfo) -> bool:
		if _previous.is_valid():
			var passed: Variant = _previous.call(hit)
			if passed is bool and not passed:
				return false
		if Inspector.boosts(hit, hero):
			hit.amount *= 1.0 + Inspector.tuned(&"inspector/boost")
		return true


var stamps: int = 0
var marks_taken_off: int = 0
var _period_left: float = 0.0
var _warn_left: float = 0.0
var _board: MeshInstance3D
var _board_at: Vector3 = Vector3.ZERO


func _init() -> void:
	role = ROLE


func _ready() -> void:
	super._ready()
	if health == null:
		return
	_period_left = tune(&"inspector/first")
	_dress()


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING_OWN[key])


func _tuning() -> Dictionary[StringName, float]:
	var all: Dictionary[StringName, float] = Support.TUNING.duplicate()
	all.merge(TUNING_OWN, true)
	return all


func tune(key: StringName) -> float:
	var own: StringName = KEYS.get(key, key)
	return super.tune(own)


func _max_hp() -> float:
	return tune(&"inspector/hp")


## It heals nobody.
func can_beam(_other: Enemy) -> bool:
	return false


## Rules §8як.18: the aura is the tier-1 healer's; its own mechanic the stamp
## (and a hit stuns it, as the healer's beam once did).
func has_aura() -> bool:
	return false


## True while its stamp is raised.
func is_stamping() -> bool:
	return _warn_left > 0.0


## Seconds to its next stamp's windup.
func period_left() -> float:
	return _period_left


## The mark on `hero` now; null with none.
static func mark_of(hero: Node) -> Mark:
	if hero == null or not hero.is_inside_tree():
		return null
	for node in hero.get_tree().get_nodes_in_group(Mark.GROUP):
		var mark := node as Mark
		if mark != null and mark.hero == hero and mark.left > 0.0 and not mark.is_queued_for_deletion():
			return mark
	return null


## True while `hero` wears the mark.
static func is_marked(hero: Node) -> bool:
	return mark_of(hero) != null


## The share the mark adds to an enemy's blow (inspector/boost).
static func boost_share() -> float:
	return tuned(&"inspector/boost")


## True when `hit` on `hero` is a blow the mark makes harder: an enemy's (no
## phantom, no boss, the Brigade's men too), from within inspector/near of him.
static func boosts(hit: HitInfo, hero: Node3D) -> bool:
	var enemy := hit.source as Enemy
	if enemy == null or not is_instance_valid(enemy) or hero == null:
		return false
	if Phantom.is_phantom(enemy) or enemy is Boss or enemy is BrigadeWorker or enemy is HouseCore:
		return false
	return Enemy.flat_distance(enemy.global_position, hero.global_position) <= tuned(&"inspector/near")


## Stamps `hero`: a new mark, or the one he wears renewed.
static func stamp(hero: Player) -> Mark:
	var mark := mark_of(hero)
	if mark == null:
		mark = Mark.new()
		mark.name = "DefectMark"
		mark.hero = hero
		var room := hero.get_parent() if hero.get_parent() != null else hero.get_tree().current_scene
		room.add_child(mark)
		mark.hook()
	mark.left = tuned(&"inspector/mark_sec")
	return mark


func _tick(delta: float) -> void:
	if not has_live_target():
		_warn_left = 0.0
		stop()
		return
	_stamp_tick(delta)
	var speed := tune(&"support/speed") * pace()
	if is_enraged():
		if distance_to_target() > CLOSE_UP:
			walk_to(target.global_position, speed, delta)
			_face_the_way()
		else:
			stop()
		return
	if _warn_left > 0.0:
		stop()
		face(direction_to_target())
		return
	# §8яз (the night bot's seed 50): the healer's rule its _tick had lost - the
	# last enemy of the room keeps no distance; it stands and stamps on.
	if is_last_in_room():
		stop()
		face(direction_to_target())
		return
	var spot := cover_point()
	if flat_distance(spot, global_position) > ARRIVED:
		walk_to(spot, speed, delta)
		_face_the_way()
	else:
		stop()
		face(direction_to_target())


## Its clock: the windup with the stamp raised, then the stamp if it sees him.
func _stamp_tick(delta: float) -> void:
	if _warn_left > 0.0:
		_warn_left -= delta
		_raise(true)
		if _warn_left <= 0.0:
			_raise(false)
			var hero := target as Player
			if hero != null and distance_to_target() <= tune(&"inspector/reach") and has_clear_line(hero.global_position):
				stamp(hero)
				stamps += 1
		return
	_period_left -= delta
	if _period_left <= 0.0:
		_period_left = tune(&"inspector/period")
		_warn_left = tune(&"inspector/warn")


## Any hit: the healer's stun; a blow of the hero's takes his mark off too.
func _on_hit(hit: HitInfo) -> void:
	super._on_hit(hit)
	_warn_left = 0.0
	_raise(false)
	if HEROS.has(hit.kind):
		var mark := mark_of(target)
		if mark != null:
			mark.take_off()
			marks_taken_off += 1


func _interrupt() -> void:
	_warn_left = 0.0
	_raise(false)


func _raise(up: bool) -> void:
	if _board != null:
		_board.position = _board_at + (Vector3(0.0, RAISED, 0.0) if up else Vector3.ZERO)


## Without its model only: the clipboard stamp in its hand, the loupe goggles on
## the capsule (the model has its own stamp, clipboard and goggles).
func _dress() -> void:
	if visual == null:
		return
	var look := visual.get_node_or_null(^"Look") as CharacterVisual
	if look != null and look.has_model():
		return
	# The capsule faces -Z (Enemy.face).
	_board_at = Vector3(0.3, 1.15 * TALL, -0.3)
	_board = _box("StampBoard", Vector3(0.26, 0.34, 0.03), _board_at, BOARD)
	visual.add_child(_board)
	for x: float in [-0.07, 0.07]:
		var lens := MeshInstance3D.new()
		lens.name = "Loupe"
		var tube := CylinderMesh.new()
		tube.top_radius = 0.045
		tube.bottom_radius = 0.045
		tube.height = 0.12
		var material := StandardMaterial3D.new()
		material.albedo_color = GOGGLES
		tube.material = material
		lens.mesh = tube
		lens.rotation = Vector3(PI * 0.5, 0.0, 0.0)
		lens.position = Vector3(x, 1.62 * TALL, -0.16)
		visual.add_child(lens)


static func _box(part_name: String, size: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = part_name
	var box := BoxMesh.new()
	box.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	box.material = material
	part.mesh = box
	part.position = at
	return part
