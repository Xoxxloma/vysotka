## The concierge's walk and her close-range answers. She keeps `boss/concierge/keep_min`-`keep_max` off the hero
## (§7а.3) and stands under her shield; from her pause she answers a hero close by with А or Б (§8яш.2), one at a
## time, `close_every` apart, the other than the last when both may (windups no faster than §7а.2's floor).
extends RefCounted

## Her answer has struck: her next move no sooner than a combo's gap after it (the Boss holds her pause).
signal answered

## Her distance: 6-8 m off the hero (§7а.3); her close answers (§8яш.2).
const TUNING: Dictionary[StringName, float] = {
	&"boss/concierge/keep_min": 6.0,
	&"boss/concierge/keep_max": 8.0,
	&"boss/concierge/close_every": 2.5,
	&"boss/concierge/rebuff_near": 2.5,
	&"boss/concierge/rebuff_hold": 0.5,
	&"boss/concierge/rebuff_windup_1": 0.7,
	&"boss/concierge/rebuff_windup_2": 0.6,
	&"boss/concierge/rebuff_windup_3": 0.5,
	&"boss/concierge/rebuff_damage": 12.0,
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


## The answer winding up now (&"" none).
func answer() -> StringName:
	return _move


## Every tick of hers (Boss._tick): her clock, the windup running, the next answer (each in her combos' tally,
## §7а.11).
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
	var rebuff := _near_for >= b.tune(&"boss/concierge/rebuff_hold") and not b.tenants.keys_out()
	var blast := b.phase >= roundi(b.tune(&"boss/concierge/blast_phase")) and b.distance_to_target() < b.tune(&"boss/concierge/blast_near") \
		and _hits.size() >= roundi(b.tune(&"boss/concierge/blast_hits"))
	if rebuff and blast:
		_begin(BLAST if _last == REBUFF else REBUFF)
	elif rebuff or blast:
		_begin(REBUFF if rebuff else BLAST)


## Her pause (Boss: IDLE, RECOVERY): her shield's tick, her answer's stance, or her distance at `pace_of_walk`.
func walk(delta: float, pace_of_walk: float) -> void:
	if b.tenants.shielded:
		b.tenants.tick_shield()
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
	var speed := pace_of_walk * b.pace() * b.combos.phase_pace(b)
	if distance < b.tune(&"boss/concierge/keep_min"):
		b.walk_to(b.global_position + away * 2.0, speed, delta)
	elif distance > b.tune(&"boss/concierge/keep_max"):
		b.walk_to(b.target.global_position, speed, delta)


## The concierge in her pause, out of her shield, the hero alive.
func _free() -> bool:
	return b.persona == Boss.CONCIERGE and (b.state == Boss.State.IDLE or b.state == Boss.State.RECOVERY) \
		and not b.tenants.shielded and b.has_live_target() and b.health != null and not b.health.is_dead()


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
	b.figure.play_clip(Boss.CLIPS[REBUFF_CLIP if move == REBUFF else BLAST_CLIP], _windup + 0.4)
	b.combos.note(String(move), "count")
	_draw()


func _draw() -> void:
	var here := Flat.of(b.global_position)
	var share := clampf(1.0 - _left / maxf(_windup, 0.01), 0.0, 1.0)
	if _move == REBUFF:
		b.telegraph.show_circle(here, b.tune(&"boss/concierge/rebuff_near"), share)
	else:
		b.telegraph.show_polygon(_cone(), Telegraph.ALPHA_ZONE)


func _cone() -> PackedVector3Array:
	var half := deg_to_rad(b.tune(&"boss/concierge/blast_arc") * 0.5)
	return Telegraph.sweep_outline(Flat.of(b.global_position), _aim, b.tune(&"boss/concierge/blast_range"), half, 0.0)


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
	answered.emit()


## А «Не положено!»: the hero within `rebuff_near` for `rebuff_hold` on end - a red circle filling over
## `rebuff_windup_<phase>`, then the keys swung round: `rebuff_damage` and a push of `rebuff_push` away from her.
func _rebuff() -> void:
	var here := Flat.of(b.global_position)
	Events.sfx.emit(REBUFF_SOUND, b.global_position)
	for found in b.player_hurtboxes_near(here, b.tune(&"boss/concierge/rebuff_near")):
		var away := Flat.of(found.global_position) - here
		var way := away.normalized() if away.length() > 0.01 else b.direction_to_target()
		var blow := HitInfo.make(b.tune(&"boss/concierge/rebuff_damage"), HitInfo.KIND_MELEE, b, way, b.tune(&"boss/concierge/rebuff_push"), REBUFF_TAG)
		if found.take_hit(blow):
			b.combos.note(String(REBUFF), "hits")
			b.combos.note(String(REBUFF), "hero_damage", blow.amount)


## Б «Свисток в упор», from phase `blast_phase`: the hero within `blast_near` who struck her `blast_hits` times in
## `blast_hits_sec` - a red cone (`blast_arc`, `blast_range`), `blast_windup`, then her whistle: no damage, a push
## of `blast_push` and a stun of `blast_stun` (a dash's i-frames pass it).
func _blast() -> void:
	Events.sfx.emit(BLAST_SOUND, b.global_position)
	var hero := b.target as Player
	if hero == null or hero.health.is_dead() or hero.is_dash_invulnerable():
		return
	var to := Flat.of(hero.global_position) - Flat.of(b.global_position)
	if to.length() > b.tune(&"boss/concierge/blast_range") + Player.BODY_RADIUS:
		return
	if to.length() > 0.01 and absf(_aim.angle_to(to.normalized())) > deg_to_rad(b.tune(&"boss/concierge/blast_arc") * 0.5):
		return
	hero.apply_knockback((to.normalized() if to.length() > 0.01 else _aim) * b.tune(&"boss/concierge/blast_push"))
	hero.stun(b.tune(&"boss/concierge/blast_stun"))
	b.combos.note(String(BLAST), "hits")
