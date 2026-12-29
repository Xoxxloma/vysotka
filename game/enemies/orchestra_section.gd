## A group of the Conductor's orchestra (docs/tasks/122_orchestra_fight.md): its musicians on their stand are one
## target with one bar - for fists, the drum and an enemy flung or danced into them. It never moves and deals nothing of
## its own (the Conductor's attacks go from its mouth()); broken, it is silent till he calls it back. Its look
## (art/orchestra_section_look.gd) is told by its commands only.
class_name OrchestraSection
extends Enemy

## Its health is out: it plays no more till revive().
signal broken(section: OrchestraSection)

const HEALTH := preload("res://enemies/conductor_health.gd")
const LOOK := preload("res://art/orchestra_section_look.gd")
const ROLE := &"orchestra"
const TRAITS: Array[StringName] = [
	Traits.NO_PULL, Traits.DECOY_PROOF, Traits.FIXED_BODY, Traits.STANDS_FIRM, Traits.DAZE_PROOF, Traits.NO_SQUEEZE,
]
const TUNING: Dictionary[StringName, float] = {
	## An enemy flung or danced into it: this share of its whole health.
	&"orchestra/ram_share": 0.5,
}
const HIGH := 2.2
## A flung enemy strikes it this close to its stand (m, past its own body) and flying at it this straight.
const RAM_MARGIN := 0.5
const RAM_AIM := 0.3
## One body rams it once in so long (s).
const RAM_REST := 0.6
const RAM_TAG := &"orchestra_ram"
## Its hurtbox's middle keeps this far inside its stand's edge (m).
const HURT_IN := 0.6
## The health that is left when it breaks: it is silent, it is not dead.
const SPARE := 0.01

## conductor_phrases.gd's name of the group; the stand's size (x, z).
var kind: StringName = &""
var size: Vector2 = Vector2(3.0, 3.0)
var _look: LOOK
var _broken: bool = false
## The blow that breaks it has landed, it breaks as the tick ends (_break): till then no other blow gets in.
var _breaking: bool = false
var _ram_left: float = 0.0
var _hurt_shape: CollisionShape3D


func _init() -> void:
	role = ROLE
	traits.assign(TRAITS)
	keeps_company = false


## Which group it is and its stand, `rect` (x, z) in its parent's space: before it enters the tree.
func seat(p_kind: StringName, rect: Rect2) -> void:
	kind = p_kind
	size = rect.size
	position = Vector3(rect.get_center().x, 0.0, rect.get_center().y)
	body_radius = minf(size.x, size.y) * 0.5


func _ready() -> void:
	super._ready()
	separation_enabled = false
	knockback_scale = 0.0
	rooted = true
	_stand()
	health.pre_hit = _pre_hit
	_look = LOOK.new()
	_look.name = "Look"
	visual.add_child(_look)
	_look.build(kind)
	_look.play()


## Its body and its hurtbox the stand's size: an enemy's body - it holds whoever walks or is flung at it, a dash of the
## hero's goes through (§8г.9).
func _stand() -> void:
	var box := BoxShape3D.new()
	box.size = Vector3(size.x, HIGH, size.y)
	var body_shape := get_node(^"CollisionShape3D") as CollisionShape3D
	_hurt_shape = hurtbox.get_node(^"CollisionShape3D") as CollisionShape3D
	for shape: CollisionShape3D in [body_shape, _hurt_shape]:
		shape.shape = box
		shape.position = Vector3(0.0, HIGH * 0.5, 0.0)


func _tuning() -> Dictionary[StringName, float]:
	return TUNING


func _max_hp() -> float:
	return HEALTH.group()


# --- never moved, stunned, made elite -----------------------------------------------------

func push_scale() -> float:
	return 0.0


func _strike_knockback_scale() -> float:
	return 0.0


func strike_push(_impulse: Vector3, _source: Node) -> void:
	pass


func stun(_seconds: float) -> void:
	pass


func freeze(_seconds: float, _away: Vector3) -> void:
	pass


func make_elite() -> void:
	pass


## Broken, it plays nothing: a strip or a pool by its stand slows no waltz.
func slow(seconds: float, share: float) -> void:
	if not _broken:
		super(seconds, share)


## Slowed, it plays the Conductor's slower waltz (Conductor.run_at): its own time is the same.
func run_at(_share: float) -> void:
	pass


func stops_thrown() -> bool:
	return true


func is_active() -> bool:
	return not _broken and super.is_active()


# --- the Conductor's calls ----------------------------------------------------------------

func is_broken() -> bool:
	return _broken


## Where its attacks come from: the middle of its stand's side that looks at the stage's middle (the world).
func mouth() -> Vector3:
	var here := Flat.of(global_position)
	var inward := -here if get_parent_node_3d() == null else Flat.of(get_parent_node_3d().global_position) - here
	if size.y >= size.x:
		return here + Vector3(signf(inward.x) * size.x * 0.5, 0.0, 0.0)
	return here + Vector3(0.0, 0.0, signf(inward.z) * size.y * 0.5)


## How far `at` (the world) is from its stand's edge; 0 within it.
func reach_to(at: Vector3) -> float:
	return Flat.distance(_nearest(at, 0.0), Flat.of(at))


## The waltz it plays: its show keeps its time.
func hear(lead: MusicLead) -> void:
	_look.hear(lead)


## Its blow in `seconds` of the waltz; `at` (the world) - its musicians turn there with it.
func warn(attack: StringName, seconds: float, at: Vector3 = Vector3.INF) -> void:
	_look.warn(attack, seconds, at)


func strike(attack: StringName) -> void:
	_look.strike(attack)


## It plays no more, nobody has to break it: its lights out.
func silence() -> void:
	_shut()
	_look.silence()


## It plays again, whole.
func revive() -> void:
	_broken = false
	_breaking = false
	health.invulnerable = false
	health.reset()
	hurtbox.collision_layer = Layers.ENEMY_HURTBOX
	_look.revive()
	_look.play()


## The last stage: its musicians fall on their stands, it is no enemy any more.
func collapse() -> void:
	_shut()
	remove_from_group(Groups.ENEMIES)
	_look.collapse()


func _shut() -> void:
	_broken = true
	health.invulnerable = true
	hurtbox.collision_layer = 0


# --- its blows ------------------------------------------------------------------------------

func _tick(delta: float) -> void:
	move_velocity = Vector3.ZERO
	if _broken:
		return
	_ram_left -= delta
	_turn_hurtbox()
	_look_for_rams()


## The point of its stand nearest `to` (the world), `inside` m within its edge.
func _nearest(to: Vector3, inside: float) -> Vector3:
	var half := (size * 0.5 - Vector2.ONE * inside).max(Vector2.ZERO)
	var off := Flat.of(to - global_position)
	return Flat.of(global_position) + Vector3(clampf(off.x, -half.x, half.x), 0.0, clampf(off.z, -half.y, half.y))


## A blow's angle is taken to a hurtbox's middle: on a stand this long the middle is where the hero is, the shape stays
## over the whole stand.
func _turn_hurtbox() -> void:
	if not is_instance_valid(target):
		return
	var off := _nearest(target.global_position, HURT_IN) - Flat.of(global_position)
	if off.is_equal_approx(hurtbox.position):
		return
	hurtbox.position = off
	_hurt_shape.position = Vector3(-off.x, HIGH * 0.5, -off.z)


## An enemy the hero flung hard enough comes at it: its ram, the enemy down by it.
func _look_for_rams() -> void:
	var speed := tune(&"shaft/min_speed")
	for other in _others(false):
		var pushed := other.knockback_velocity()
		if other.has_trait(Traits.STANDS_FIRM) or pushed.length() < speed:
			continue
		var to := _nearest(other.global_position, 0.0) - Flat.of(other.global_position)
		if to.length() > other.body_radius + RAM_MARGIN or (to.length() > 0.05 and pushed.normalized().dot(to.normalized()) < RAM_AIM):
			continue
		ram()
		other.clear_knockback()
		other.stun(tune(&"enemy/wall_slam_stun"))


## A body crashes into it (flung by the hero): the hero's doing, one in RAM_REST (_pre_hit).
func ram() -> void:
	hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_THROW, target, Vector3.ZERO, 0.0, RAM_TAG))


## A body crashed into it (ram()) takes its share; the blow that would end it breaks it.
func _pre_hit(hit: HitInfo) -> bool:
	if _broken or _breaking or not _guard_hit(hit):
		return false
	if hit.tag == RAM_TAG:
		if _ram_left > 0.0:
			return false
		_ram_left = RAM_REST
		hit.amount = health.max_hp * tune(&"orchestra/ram_share")
	if hit.amount >= health.hp - SPARE:
		hit.amount = maxf(health.hp - SPARE, SPARE)
		_breaking = true
		_break.call_deferred()
	return true


func _break() -> void:
	# Called back or down for good in the same tick: there is nothing to break.
	if _broken or not _breaking:
		return
	_breaking = false
	silence()
	broken.emit(self)
