## The concierge's walk and her answer at close range. Rules §7а.3 (task 7): she keeps
## `boss/concierge/keep_min`-`keep_max` off the hero; under her shield she stands (its
## tick). §8яш.2 (task 64.11, the author: «в форме вахтерши не имеет ближней атаки и
## просто стоит и получает урон»; his pick «А и Б», the lead's numbers):
## - А «Не положено!»: the hero within `rebuff_near` of her for `rebuff_hold` on end,
##   her keys in her hand - a red circle of `rebuff_near` round her filling over
##   `rebuff_windup_<phase>` (0.7 / 0.6 / 0.5), then the bunch of keys swung round:
##   `rebuff_damage` and a push of `rebuff_push` away from her (towards her creeps).
## - Б «Свисток в упор», from phase `blast_phase`: the hero within `blast_near` who struck
##   her `blast_hits` times in the last `blast_hits_sec` - a red cone of `blast_arc` and
##   `blast_range` the way he was as it began, `blast_windup`, then her whistle: no
##   damage, a push of `blast_push` and the hero stunned `blast_stun` (his dash's
##   i-frames pass it, as any blow).
## Either from her pause only (no blow of hers winding up, not in her change, not under
## her shield); one at a time, `close_every` from one's blow to the next windup; when
## both may come, the other than the last. No faster windups in phase 3 (the lead's
## numbers: 0.5 is the floor of §7а.2). Each in her combos' tally (§7а.11): count,
## hits, the hero's damage. Task 68.3 (the author 16.12: «ты её можешь дико пушить… она
## свистит, ближний бой редко, и ты просто стоишь её бьёшь»): `rebuff_hold` 0.5 s (was 1),
## `close_every` 2.5 s (was 4), Б from phase 1 (was 2). The Boss calls tick() every tick
## and walk() in her pause; no class_name: preload("res://enemies/boss_concierge.gd").
extends RefCounted

const TUNING: Dictionary[StringName, float] = {
	&"boss/concierge/close_every": 2.5,
	&"boss/concierge/rebuff_near": 2.5,
	&"boss/concierge/rebuff_hold": 0.5,
	&"boss/concierge/rebuff_windup_1": 0.7,
	&"boss/concierge/rebuff_windup_2": 0.6,
	&"boss/concierge/rebuff_windup_3": 0.5,
	&"boss/concierge/rebuff_damage": 12.0,  # Task 85.3: x0.8 (was 15.0)
	&"boss/concierge/rebuff_push": 10.0,
	&"boss/concierge/blast_phase": 1.0,
	&"boss/concierge/blast_near": 3.0,
	&"boss/concierge/blast_hits": 3.0,
	&"boss/concierge/blast_hits_sec": 2.0,
	&"boss/concierge/blast_windup": 0.5,
	&"boss/concierge/blast_arc": 90.0,
	&"boss/concierge/blast_range": 4.0,
	&"boss/concierge/blast_push": 12.0,
	&"boss/concierge/blast_stun": 0.5,
}
const REBUFF := &"rebuff"
const BLAST := &"blast"
const REBUFF_TAG := &"rebuff"
## Her clips (Boss.CLIPS, the model's own): the spin of the mop's sweep with the keys,
## the scream of her whistle.
const REBUFF_CLIP := &"mop"
const BLAST_CLIP := &"whistle"
## The sounds there are (EnemySfx): her windup's, the keys' jangle on the swing, her whistle.
const REBUFF_SOUND := &"keys_hit"
const BLAST_SOUND := &"whistle"

var b: Boss
## Her own clock (s); when the next answer may wind up; the hero's blows on her (times).
var _time: float = 0.0
var _ready_at: float = 0.0
var _hits: Array[float] = []
var _listening: bool = false
## How long the hero has stood within rebuff_near on end.
var _near_for: float = 0.0
## The answer winding up (&"" none), its windup left, its way (the cone's), the last one.
var _move: StringName = &""
var _left: float = 0.0
var _windup: float = 1.0
var _aim: Vector3 = Vector3.FORWARD
var _last: StringName = &""


func _init(host: Boss) -> void:
	b = host


func answering() -> bool:
	return _move != &""


## Every tick of hers (Boss._tick): her clock, the windup running, the next answer.
func tick(delta: float) -> void:
	_time += delta
	_listen()
	var since := _time - b.tune(&"boss/concierge/blast_hits_sec")
	_hits.assign(_hits.filter(func(at: float) -> bool: return at >= since))
	if not _free():
		_near_for = 0.0
		_move = &""
		return
	if answering():
		_left -= delta
		if _left > 0.0:
			_draw()
		else:
			_strike()
		return
	_near_for = _near_for + delta if b.distance_to_target() < b.tune(&"boss/concierge/rebuff_near") else 0.0
	if _time < _ready_at:
		return
	var rebuff := _near_for >= b.tune(&"boss/concierge/rebuff_hold") and not b.keys_out()
	var blast := b.phase >= roundi(b.tune(&"boss/concierge/blast_phase")) and b.distance_to_target() < b.tune(&"boss/concierge/blast_near") \
		and _hits.size() >= roundi(b.tune(&"boss/concierge/blast_hits"))
	if rebuff and blast:
		_begin(BLAST if _last == REBUFF else REBUFF)
	elif rebuff or blast:
		_begin(REBUFF if rebuff else BLAST)


## Her pause (Boss: IDLE, RECOVERY): her shield's tick, her answer's stance, or her distance.
func walk(delta: float) -> void:
	if b.shielded:
		b._tick_shield()
		return
	if not b.has_live_target():
		return
	if answering():
		b.stop()
		if _move == BLAST:
			b.face(_aim)
		return
	var distance := b.distance_to_target()
	var away := -b.direction_to_target()
	var speed := b._walk_speed() * b.pace() * b.combos.phase_pace(b)
	if distance < b.tune(&"boss/concierge/keep_min"):
		b.walk_to(b.global_position + away * 2.0, speed, delta)
	elif distance > b.tune(&"boss/concierge/keep_max"):
		b.walk_to(b.target.global_position, speed, delta)


## The concierge in her pause, out of her shield, the hero alive.
func _free() -> bool:
	return b.persona == Boss.CONCIERGE and (b.state == Boss.State.IDLE or b.state == Boss.State.RECOVERY) \
		and not b.shielded and b.has_live_target() and b.health != null and not b.health.is_dead()


func _listen() -> void:
	if not _listening and b.health != null:
		b.health.damaged.connect(_on_her_hit)
		_listening = true


## A blow of the hero's fists that hurt her while she is the concierge.
func _on_her_hit(hit: HitInfo) -> void:
	if hit != null and b.persona == Boss.CONCIERGE and hit.kind == HitInfo.KIND_MELEE and hit.source == b.target:
		_hits.append(_time)


func _begin(move: StringName) -> void:
	_move = move
	_aim = b.direction_to_target()
	if move == REBUFF:
		_windup = b.tune(StringName("boss/concierge/rebuff_windup_%d" % clampi(b.phase, 1, 3)))
	else:
		_windup = b.tune(&"boss/concierge/blast_windup")
	_left = _windup
	Events.sfx.emit(&"boss_windup", b.global_position)
	b._figure._clip(Boss.CLIPS[REBUFF_CLIP if move == REBUFF else BLAST_CLIP], _windup + 0.4)
	b.combos.note(String(move), "count")
	_draw()


func _draw() -> void:
	var here := Enemy.flat(b.global_position)
	var share := clampf(1.0 - _left / maxf(_windup, 0.01), 0.0, 1.0)
	if _move == REBUFF:
		b.telegraph.show_circle(here, b.tune(&"boss/concierge/rebuff_near"), share)
	else:
		b.telegraph.show_polygon(_cone(), Telegraph.ALPHA_ZONE)


func _cone() -> PackedVector3Array:
	var half := deg_to_rad(b.tune(&"boss/concierge/blast_arc") * 0.5)
	return Telegraph.sweep_outline(Enemy.flat(b.global_position), _aim, b.tune(&"boss/concierge/blast_range"), half, 0.0)


func _strike() -> void:
	b.telegraph.clear()
	if _move == REBUFF:
		_rebuff()
	else:
		_blast()
	_last = _move
	_move = &""
	_near_for = 0.0
	_ready_at = _time + b.tune(&"boss/concierge/close_every")
	# Her next move no sooner than a combo's gap after it.
	b._state_left = maxf(b._state_left, b.tune(&"boss/combo_gap"))


## А: the keys round her - whoever is in the circle.
func _rebuff() -> void:
	var here := Enemy.flat(b.global_position)
	Events.sfx.emit(REBUFF_SOUND, b.global_position)
	for found in b.player_hurtboxes_near(here, b.tune(&"boss/concierge/rebuff_near")):
		var away := Enemy.flat(found.global_position) - here
		var way := away.normalized() if away.length() > 0.01 else b.direction_to_target()
		var blow := HitInfo.make(b.tune(&"boss/concierge/rebuff_damage"), HitInfo.KIND_MELEE, b, way, b.tune(&"boss/concierge/rebuff_push"), REBUFF_TAG)
		if found.take_hit(blow):
			b.combos.note(String(REBUFF), "hits")
			b.combos.note(String(REBUFF), "hero_damage", blow.amount)


## Б: the whistle point-blank - the hero in the cone is thrown back and stunned.
func _blast() -> void:
	Events.sfx.emit(BLAST_SOUND, b.global_position)
	var hero := b.target as Player
	if hero == null or hero.health.is_dead() or hero.is_dash_invulnerable():
		return
	var to := Enemy.flat(hero.global_position) - Enemy.flat(b.global_position)
	if to.length() > b.tune(&"boss/concierge/blast_range") + Player.BODY_RADIUS:
		return
	if to.length() > 0.01 and absf(_aim.angle_to(to.normalized())) > deg_to_rad(b.tune(&"boss/concierge/blast_arc") * 0.5):
		return
	hero.apply_knockback((to.normalized() if to.length() > 0.01 else _aim) * b.tune(&"boss/concierge/blast_push"))
	hero.stun(b.tune(&"boss/concierge/blast_stun"))
	b.combos.note(String(BLAST), "hits")
