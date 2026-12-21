## The wild kamikaze (rules §7, D-035; task 10, a grey capsule till its model):
## walks at the hero at `kamikaze/speed`, slow - behind the pack. Its fuse is lit
## by the hero within `kamikaze/trigger_range`, by any damage (the strong strike
## too, §8в.15) or by the grab; a red ring grows round it for `kamikaze/fuse`,
## then the blast: `kamikaze/blast_damage` and a push of `kamikaze/blast_knockback`
## to everybody within `kamikaze/blast_radius` and not behind a wall - the hero,
## and the enemies only with `enemy/friendly_fire` on (§7.4; task 110: off, so a
## kamikaze the hero flung into a crowd blows for the hero alone) - and it is gone.
##
## Lit, it stands; a push carries it and it blows where the fuse runs out (it may
## be knocked into a crowd). Killed while lit - or killed outright, which lights
## it first - it blows at once. Thrown, it blows as it lands; held to the end of
## the fuse, in the hands. Down the shaft, a hatch or the edge it blows for
## nothing. It takes no attack token: its telegraph is long.
##
## Task 33.12a (rules §8ян.11, the author on the critic's frames: «сейчас вообще
## непонятно, что он взрывается»): its ring cut by the walls as its blast is
## (Telegraph.show_blast); its blast seen and heard - kamikaze_blast.gd; lit, its
## bomb glows and spits sparks (KamikazeLook).
class_name Kamikaze
extends Enemy

enum State { IDLE, CHASE, LIT }

const TUNING: Dictionary[StringName, float] = {
	&"kamikaze/hp": 40.0,
	&"kamikaze/speed": 3.5,
	&"kamikaze/trigger_range": 2.5,
	&"kamikaze/fuse": 1.2,
	&"kamikaze/blast_radius": 3.5,
	&"kamikaze/blast_damage": 30.0,
	&"kamikaze/blast_knockback": 14.0,
}
## Its blows (rules §7, §8яу.39: Enemy.tune scales them by the elite and «Злые»).
const DEALT: Array[StringName] = [&"kamikaze/blast_damage"]
## The tag of the blast's hits (HitInfo.tag).
const BLAST_TAG := &"kamikaze_blast"
const BLAST_SHAKE := 0.6
## The falls that take the blast with them (a pit, not a crowd).
const FALL_TAGS: Array[StringName] = [Enemy.SHAFT_TAG, &"env_hatch", &"env_edge"]
## 33.12a: the blast's look and sound; its ring's outline laid anew once it is
## carried this far (m).
const BlastFx := preload("res://enemies/kamikaze_blast.gd")
const OUTLINE_MOVE := 0.1

var state: State = State.IDLE
var telegraph: Telegraph

var _fuse_left: float = 0.0
var _blown: bool = false
var _outline := PackedVector3Array()
var _outline_at := Vector3.INF


func _init() -> void:
	role = &"kamikaze"


func _ready() -> void:
	super._ready()
	telegraph = make_telegraph()


func deals(key: StringName) -> bool:
	return DEALT.has(key)


func _tuning() -> Dictionary[StringName, float]:
	return TUNING


func _max_hp() -> float:
	return tune(&"kamikaze/hp")


## True from the lighting of its fuse to the blast.
func is_lit() -> bool:
	return _fuse_left > 0.0


## Seconds of the fuse left; 0 when it is not lit.
func fuse_left() -> float:
	return _fuse_left


## Lights its fuse (once: a lit one burns on).
func light() -> void:
	if _blown or _fuse_left > 0.0 or health == null or health.is_dead():
		return
	_fuse_left = maxf(tune(&"kamikaze/fuse"), 0.001)
	state = State.LIT
	Events.sfx.emit(&"kamikaze_fuse", global_position)  # Task 47.7, No. 48.
	stop()
	_draw_fuse()


## The grab lights it (rules §7): held to the end of the fuse, it blows in the hands.
func grab(holder: Node3D) -> void:
	super.grab(holder)
	if is_held():
		light()


func _physics_process(delta: float) -> void:
	delta = WorldTime.delta(self, delta)  # §8яо.2: the world's step (Четвёртое измерение)
	super._physics_process(delta)
	if _fuse_left <= 0.0 or _blown:
		return
	_fuse_left -= delta
	_draw_fuse()
	if _fuse_left <= 0.0:
		blow()


func _tick(delta: float) -> void:
	if state == State.LIT:
		stop()
		return
	if not has_live_target():
		state = State.IDLE
		stop()
		return
	state = State.CHASE
	if distance_to_target() <= tune(&"kamikaze/trigger_range") and has_clear_line(target.global_position):
		light()
		return
	walk_to(target.global_position, tune(&"kamikaze/speed") * pace(), delta)
	if move_velocity.length_squared() > 0.0001:
		face(move_velocity)


## Any damage lights it.
func _on_hit_taken(_hit: HitInfo) -> void:
	light()


## Thrown: it blows as it lands.
func _land() -> void:
	super._land()
	blow()


## Dead: down a pit for nothing; otherwise the blast at once (§7: killed lit, it blows).
func _die(hit: HitInfo) -> void:
	telegraph.clear()
	if not _blown and not FALL_TAGS.has(hit.tag) and hit.tag != BLAST_TAG:
		_blast()
	_blown = true
	queue_free()


## The blast now: everybody within the radius and not behind a wall, and it is gone.
func blow() -> void:
	if _blown or health == null or health.is_dead():
		return
	_blast()
	_blown = true
	_fuse_left = 0.0
	# It is gone with its blast, a kill of whoever lit it last (the hero's hits are its last kind).
	var hit := HitInfo.make(health.hp + health.max_hp, _last_kind, _last_source, Vector3.ZERO, 0.0, BLAST_TAG)
	hit.true_damage = true
	health.invulnerable = false
	health.apply_hit(hit)


func _blast() -> void:
	telegraph.clear()
	var centre := flat(global_position)
	var radius := tune(&"kamikaze/blast_radius")
	BlastFx.play(self, centre, radius)
	var outline := blast_outline(centre, radius)
	for found in player_hurtboxes_near(centre, radius):
		if has_clear_line(found.global_position):
			found.take_hit(_blast_hit(found.global_position, centre))
	if tune(&"enemy/friendly_fire") > 0.0:
		for other in enemies_in(outline, centre):
			if other != self:
				other.hurtbox.take_hit(_blast_hit(other.global_position, centre))
	Events.camera_shake_requested.emit(BLAST_SHAKE)


func _blast_hit(at: Vector3, centre: Vector3) -> HitInfo:
	var away := flat(at) - centre
	var direction := away.normalized() if away.length() > 0.05 else facing
	return HitInfo.make(tune(&"kamikaze/blast_damage"), HitInfo.KIND_AREA, self, direction, tune(&"kamikaze/blast_knockback"), BLAST_TAG)


## The ring round it grows with the fuse - where its blast reaches, cut by the
## walls (33.12a), laid anew as it is carried.
func _draw_fuse() -> void:
	var total := maxf(tune(&"kamikaze/fuse"), 0.001)
	var centre := flat(global_position)
	var radius := tune(&"kamikaze/blast_radius")
	if not _outline_at.is_finite() or flat_distance(centre, _outline_at) > OUTLINE_MOVE:
		_outline = blast_outline(centre, radius)
		_outline_at = centre
	telegraph.show_blast(centre, _outline, radius, clampf(1.0 - _fuse_left / total, 0.0, 1.0))
