## The wild kamikaze (§7): walks slowly at the hero; lit by him in `kamikaze/trigger_range` or by any damage
## (§8в.15), it stands under a growing red ring (cut by walls, §8ян.11) for `kamikaze/fuse` and blows - the hero
## alone, never an enemy (§7.4). Killed, it blows at once; down a pit, for nothing. Takes no attack token.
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
## How a tier scales its knobs (Knob, Tiers): the health and the blows.
const KNOB_TRAITS: Dictionary[StringName, StringName] = {
	&"kamikaze/hp": Knob.TIER_HP,
	&"kamikaze/blast_damage": Knob.TIER_DAMAGE,
}
## Its blows (rules §7, §8яу.39: Enemy.tune scales them by the elite and «Злые»).
const DEALT: Array[StringName] = [&"kamikaze/blast_damage"]
const BLAST_SHAKE := 0.6
## The falls that take the blast with them (a pit, not a crowd).
const FALL_TAGS: Array[StringName] = [HitInfo.TAG_SHAFT, &"env_hatch", &"env_edge"]
## The blast's look and sound; its ring's outline laid anew once it is carried this far (m).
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


## Its lit fuse is its attack: the blast.
func attack_tried() -> String:
	return "kamikaze_blast" if state == State.LIT else ""


func _max_hp() -> float:
	return tune(&"kamikaze/hp")


## True from the lighting of its fuse to the blast.
func is_lit() -> bool:
	return _fuse_left > 0.0


## §8ям.6 (Actor.in_swing): its fuse lit - «Капремонт»'s cracked section does not move it off.
func in_swing() -> bool:
	return is_lit()


## Seconds of the fuse left; 0 when it is not lit.
func fuse_left() -> float:
	return _fuse_left


## Lights its fuse (once: a lit one burns on).
func light() -> void:
	if _blown or _fuse_left > 0.0 or health == null or health.is_dead():
		return
	_fuse_left = maxf(tune(&"kamikaze/fuse"), 0.001)
	state = State.LIT
	Events.sfx.emit(&"kamikaze_fuse", global_position)
	stop()
	_draw_fuse()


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


## Dead: down a pit for nothing; otherwise the blast at once (§7: killed lit, it blows).
func _die(hit: HitInfo) -> void:
	telegraph.clear()
	if not _blown and not FALL_TAGS.has(hit.tag) and hit.tag != HitInfo.TAG_BLAST:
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
	var hit := HitInfo.make(health.hp + health.max_hp, _last_kind, _last_source, Vector3.ZERO, 0.0, HitInfo.TAG_BLAST)
	hit.true_damage = true
	health.invulnerable = false
	health.apply_hit(hit)


func _blast() -> void:
	telegraph.clear()
	var centre := Flat.of(global_position)
	var radius := tune(&"kamikaze/blast_radius")
	BlastFx.play(self, centre, radius)
	for found in player_hurtboxes_near(centre, radius):
		if has_clear_line(found.global_position):
			found.take_hit(_blast_hit(found.global_position, centre))
	Events.camera_shake_requested.emit(BLAST_SHAKE)


func _blast_hit(at: Vector3, centre: Vector3) -> HitInfo:
	var away := Flat.of(at) - centre
	var direction := away.normalized() if away.length() > 0.05 else facing
	return HitInfo.make(tune(&"kamikaze/blast_damage"), HitInfo.KIND_AREA, self, direction, tune(&"kamikaze/blast_knockback"), HitInfo.TAG_BLAST)


## The ring round it grows with the fuse - where its blast reaches, cut by the walls, laid anew as it is
## carried.
func _draw_fuse() -> void:
	var total := maxf(tune(&"kamikaze/fuse"), 0.001)
	var centre := Flat.of(global_position)
	var radius := tune(&"kamikaze/blast_radius")
	if not _outline_at.is_finite() or Flat.distance(centre, _outline_at) > OUTLINE_MOVE:
		_outline = blast_outline(centre, radius)
		_outline_at = centre
	telegraph.show_blast(centre, _outline, radius, clampf(1.0 - _fuse_left / total, 0.0, 1.0))
