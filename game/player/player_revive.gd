## The hero's extra lives (§8л.17 «Возрождение»): at 0 health with one left Health.before_death starts a
## short scene - fall, the repair kit's shot (health back), rise with a no-damage wave - invulnerable and out
## of control; the killing blow first freezes the world. Player holds it (revive); it sees him as a Hero and
## tells him the scene's start and end by its signals (engineering §14, П1). No class_name.
extends RefCounted

## The scene began: his i-frames of the killing blow are dropped (no blink in it), the scene's own hold him.
signal scene_started
## The scene is over: `seconds` invulnerable, blinking.
signal scene_ended(seconds: float)

const DASH_BLAST := preload("res://art/dash_blast_look.gd")

## The revive's knobs (F1); its health is the share give() was handed (MetaPerks' revive/hp_share,
## «Живучесть»'s more).
const TUNING: Dictionary[StringName, float] = {
	## Seconds invulnerable after the scene (blinking).
	&"revive/invuln": 2.0,
	&"revive/wave_radius": 4.0,
	## m/s of the push, as a strong strike's order (no damage).
	&"revive/wave_push": 12.0,
	## The scene's three parts (s): the fall onto a knee, the shot, the rise.
	&"revive/fall_sec": 0.65,
	&"revive/shot_sec": 0.95,
	&"revive/rise_sec": 0.6,
	## The needle goes in at this share of the shot (the teal flash, the health back).
	&"revive/shot_at": 0.55,
	## The wave at this share of the rise.
	&"revive/wave_at": 0.5,
	## 1: he turns to the camera as he falls (his look, art/revive_look.gd); 0 he does not.
	&"revive/face_camera": 1.0,
	## The killing blow's freeze (s on the wall, at the hit-stop's share), then
	## the slow back to the world's pace (s on the wall, from this share of it).
	&"revive/freeze_sec": 0.3,
	&"revive/slow_sec": 0.5,
	&"revive/slow_scale": 0.3,
}
## The hit-stop's share the killing blow freezes the world at: its default core/hit_stop.gd's.
const HIT_STOP_SCALE := &"feel/hit_stop_scale"
const HIT_STOP := preload("res://core/hit_stop.gd")
## Close to the hero than this, an enemy is thrown along his aim.
const POINT_BLANK := 0.2

var _body: Hero
## The extra lives left this run.
var lives: int = 0
## Scenes started so far (his look tells a new one by it).
var scenes: int = 0
var _playing: bool = false
var _elapsed: float = 0.0
## The health the needle gives back; -1 once given.
var _heal_to: float = -1.0
## The share of his most the needle gives back, asked at the death (give()'s).
var _share: Callable
var _waved: bool = false
## The freeze's clock (the tree's, on the wall), null when none.
var _freeze: Tween


func _init(body: Hero) -> void:
	_body = body
	for key: StringName in TUNING:
		tuned(key)


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## The run's lives as he leaves the shelter (MetaPerks.lives()) and `share_now`, asked at each death for
## the share of his most the needle gives back (MetaPerks.revive_share_now: «Живучесть» may change in
## the run); the wave's look warmed with any (engineering §7: no shader compiled in the fight).
func give(count: int, share_now: Callable) -> void:
	lives = maxi(count, 0)
	_share = share_now
	Events.lives_changed.emit(lives)
	if lives > 0 and _body.is_inside_tree():
		DASH_BLAST.warm(_body.get_parent(), _body.global_position)


## Health.before_death (every blow that may kill him, a fall's too): true - the scene starts (the blow
## stays a blow, `died` never comes). He keeps the least health (Health.NON_LETHAL_FLOOR) till the needle
## gives back give()'s share («Живучесть»'s). A fall has already set him on the safe
## floor by the edge, so the scene plays there. Events.lives_changed for the HUD, Events.player_revived
## for the run log; his look plays the scene by elapsed() (art/revive_look.gd).
func before_death(hit: HitInfo) -> bool:
	if lives <= 0:
		return false
	lives -= 1
	var health := _body.health
	var back: float = _share.call()
	_heal_to = maxf(health.max_hp * back, Health.NON_LETHAL_FLOOR)
	health.restore_to(0.0, Health.NON_LETHAL_FLOOR)
	_playing = true
	_elapsed = 0.0
	_waved = false
	scenes += 1
	_body.velocity = Vector3.ZERO
	# No blink in the scene (the killing blow's i-frames): it blinks after it.
	scene_started.emit()
	_freeze_start()
	Events.lives_changed.emit(lives)
	Events.player_revived.emit(hit, _heal_to, lives)
	return true


## The scene's seconds (Player._physics_process): the needle, the wave, the end.
func tick(delta: float) -> void:
	if not _playing:
		return
	_elapsed += delta
	var fall := seconds(&"revive/fall_sec")
	var shot := seconds(&"revive/shot_sec")
	var rise := seconds(&"revive/rise_sec")
	if _heal_to >= 0.0 and _elapsed >= fall + shot * share(&"revive/shot_at"):
		_needle()
	if not _waved and _elapsed >= fall + shot + rise * share(&"revive/wave_at"):
		_waved = true
		_wave()
	if _elapsed >= length():
		_playing = false
		scene_ended.emit(tuned(&"revive/invuln"))


## The scene is on: invulnerable, out of control, unpushable.
func is_playing() -> bool:
	return _playing


## Seconds since the scene started (its look's clock).
func elapsed() -> float:
	return _elapsed


## The whole scene's seconds.
func length() -> float:
	return seconds(&"revive/fall_sec") + seconds(&"revive/shot_sec") + seconds(&"revive/rise_sec")


static func seconds(key: StringName) -> float:
	return maxf(tuned(key), 0.0)


static func share(key: StringName) -> float:
	return clampf(tuned(key), 0.0, 1.0)


## He died after all (a fall's true blow in the scene with no life left): no scene.
func stop() -> void:
	_playing = false
	_heal_to = -1.0
	_freeze_end()


## The world's share of its pace `t` seconds (on the wall) after the blow: the hit-stop's share for
## `revive/freeze_sec`, then back from `revive/slow_scale` (Engine.time_scale, never the tree's pause;
## the scene keeps its game seconds). The grey and «−1 ЖИЗНЬ» are art/revive_moment_look.gd's.
static func time_scale_at(t: float) -> float:
	var hold := seconds(&"revive/freeze_sec")
	var slow := seconds(&"revive/slow_sec")
	if t < hold:
		return clampf(Tuning.f(HIT_STOP_SCALE, HIT_STOP.SCALE), 0.0, 1.0)
	if slow <= 0.0 or t >= hold + slow:
		return 1.0
	return lerpf(share(&"revive/slow_scale"), 1.0, smoothstep(0.0, 1.0, (t - hold) / slow))


## The freeze and its slow on now (the world off its pace).
func is_freezing() -> bool:
	return _freeze != null


## The world stopped from now: a tween of the tree's, on the wall's clock and through a
## pause, sets the pace every frame - after the timers, so a hit-stop's end (FeelDirector,
## its timer) cannot cut it; its last step the pace back. Gone with him (tree_exiting).
func _freeze_start() -> void:
	_freeze_end()
	var total := seconds(&"revive/freeze_sec") + seconds(&"revive/slow_sec")
	if total <= 0.0 or not _body.is_inside_tree():
		return
	Engine.time_scale = time_scale_at(0.0)
	_freeze = _body.get_tree().create_tween()
	_freeze.set_ignore_time_scale(true)
	_freeze.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_freeze.tween_method(_set_pace, 0.0, total, total)
	_freeze.tween_callback(_freeze_done)
	if not _body.tree_exiting.is_connected(_freeze_end):
		_body.tree_exiting.connect(_freeze_end)


func _set_pace(t: float) -> void:
	Engine.time_scale = time_scale_at(t)


func _freeze_done() -> void:
	_freeze = null
	Engine.time_scale = 1.0


## Cut short (a death, he left the tree): the pace back at once.
func _freeze_end() -> void:
	if _freeze == null:
		return
	var was := _freeze
	_freeze = null
	if was.is_valid():
		was.kill()
	Engine.time_scale = 1.0


func _needle() -> void:
	var health := _body.health
	if not health.is_dead():
		var before := health.hp
		health.heal(maxf(_heal_to - health.hp, 0.0))
		# The health the needle gave, green over his head (the HUD's).
		Events.heal_sign_requested.emit(_body, health.hp - before)
	_heal_to = -1.0


## Every enemy within `revive/wave_radius` thrown away from him, no damage.
func _wave() -> void:
	Events.sfx.emit(&"kinetic_wave", Vector3.INF)
	if not _body.is_inside_tree():
		return
	var centre := Flat.of(_body.global_position)
	var radius := maxf(tuned(&"revive/wave_radius"), 0.0)
	var push := maxf(tuned(&"revive/wave_push"), 0.0)
	for node in _body.get_tree().get_nodes_in_group(Groups.ENEMIES):
		var enemy := node as Actor
		if enemy == null or not enemy.is_inside_tree() or enemy.health.is_dead():
			continue
		var offset := Flat.of(enemy.global_position) - centre
		if offset.length() > radius:
			continue
		var away := _body.get_aim_direction() if offset.length() < POINT_BLANK else offset.normalized()
		enemy.apply_knockback(away * push)
	DASH_BLAST.kinetic(_body.get_parent(), centre, radius)
