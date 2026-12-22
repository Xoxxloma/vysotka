## Task 80 (rules §8л.17, «Возрождение»): the hero's extra lives. «Вторая попытка» gives
## them as he leaves the shelter (give(), RunDirector.lay_meta); at 0 health with one
## left he does not die - Health asks before_death() (Health.before_death), the one
## place every blow that may kill him comes through, a fall's too. One life less, and a
## short scene where he is (task 80.5, the author: «нужна анимация и смерти и тому как
## он колет себе ремнабор и подъему и отбросу»): he falls as at a death (`revive/fall_sec`),
## on a knee shoots the repair kit into his neck (`revive/shot_sec`; at its share
## `revive/shot_at` the needle goes in - his health comes back to «Живучесть»'s share of
## his most, MetaPerks.revive_share_now, 25 % without it), gets up (`revive/rise_sec`;
## at its share `revive/wave_at` a wave of no damage throws the enemies within
## `revive/wave_radius` away). All the scene he is invulnerable and out of control (no
## walk, dash, aim, blow or drum: Player.is_stunned), no push moves him; the enemies
## go on. After it `revive/invuln` seconds more, his blink of the i-frames. A fall down
## the shaft or off the edge: the fall has set him on the safe floor by its edge before
## its blow lands, so the scene plays there. With none left he dies as ever.
## Events.lives_changed for the HUD, Events.player_revived for the run log (the health
## he stands up with). His look plays the scene by elapsed() (art/revive_look.gd).
## Task 80.6 (the author 20.12: «сейчас непонятно что герой умирает»): the killing blow
## first stops the world - for `revive/freeze_sec` seconds of the clock on the wall it
## runs at the hit-stop's share (`feel/hit_stop_scale`, core/hit_stop.gd), then for
## `revive/slow_sec` it comes back from `revive/slow_scale` to its pace (Engine.time_scale,
## never the tree's pause). The scene keeps its seconds of the game: only its time on the
## wall grows. The grey and «−1 ЖИЗНЬ» are his look's (art/revive_moment_look.gd), the
## counter's flash the HUD's (ui/lives_mark.gd).
## Player holds it (revive). No class_name: preload("res://player/player_revive.gd").
extends RefCounted

const DASH_BLAST := preload("res://art/dash_blast_look.gd")

## The revive's knobs (F1); its health without «Живучесть» is MetaPerks' (revive/hp_share).
const TUNING: Dictionary[StringName, float] = {
	## Seconds invulnerable after the scene (blinking).
	&"revive/invuln": 2.0,
	&"revive/wave_radius": 4.0,
	## m/s of the push, as a strong strike's order (no damage).
	&"revive/wave_push": 12.0,
	## Task 80.5, the scene's three parts (s): the fall onto a knee, the shot, the rise.
	&"revive/fall_sec": 0.65,
	&"revive/shot_sec": 0.95,
	&"revive/rise_sec": 0.6,
	## The needle goes in at this share of the shot (the teal flash, the health back).
	&"revive/shot_at": 0.55,
	## The wave at this share of the rise.
	&"revive/wave_at": 0.5,
	## 1: he turns to the camera as he falls (his look, art/revive_look.gd); 0 he does not.
	&"revive/face_camera": 1.0,
	## Task 80.6: the killing blow's freeze (s on the wall, at the hit-stop's share), then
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

var p: Player
## The extra lives left this run.
var lives: int = 0
## Scenes started so far (his look tells a new one by it).
var scenes: int = 0
var _playing: bool = false
var _elapsed: float = 0.0
## The health the needle gives back; -1 once given.
var _heal_to: float = -1.0
var _waved: bool = false
## Task 80.6: the freeze's clock (the tree's, on the wall), null when none.
var _freeze: Tween


func _init(host: Player) -> void:
	p = host
	for key: StringName in TUNING:
		tuned(key)


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## The run's lives as he leaves the shelter (MetaPerks.lives()); the wave's look warmed
## with any (engineering §7: no shader compiled in the fight).
func give(count: int) -> void:
	lives = maxi(count, 0)
	Events.lives_changed.emit(lives)
	if lives > 0 and p.is_inside_tree():
		DASH_BLAST.warm(p.get_parent(), p.global_position)


## Health.before_death: true - the scene starts (the blow stays a blow, `died` never
## comes). He keeps the least health (Health.NON_LETHAL_FLOOR) till the needle.
func before_death(hit: HitInfo) -> bool:
	if lives <= 0:
		return false
	lives -= 1
	var health := p.health
	_heal_to = maxf(health.max_hp * MetaPerks.revive_share_now(), Health.NON_LETHAL_FLOOR)
	health.hp = maxf(health.hp, Health.NON_LETHAL_FLOOR)
	health.changed.emit(health.hp, health.max_hp)
	_playing = true
	_elapsed = 0.0
	_waved = false
	scenes += 1
	p.velocity = Vector3.ZERO
	# No blink in the scene (the killing blow's i-frames): it blinks after it.
	p._hurt_invuln_left = 0.0
	p._refresh_invulnerability()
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
		p.invulnerable_for(tuned(&"revive/invuln"))
		p._refresh_invulnerability()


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


## Task 80.6: the world's share of its pace `t` seconds (on the wall) after the blow.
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
	if total <= 0.0 or not p.is_inside_tree():
		return
	Engine.time_scale = time_scale_at(0.0)
	_freeze = p.get_tree().create_tween()
	_freeze.set_ignore_time_scale(true)
	_freeze.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_freeze.tween_method(_set_pace, 0.0, total, total)
	_freeze.tween_callback(_freeze_done)
	if not p.tree_exiting.is_connected(_freeze_end):
		p.tree_exiting.connect(_freeze_end)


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
	var health := p.health
	if not health.is_dead():
		var before := health.hp
		health.heal(maxf(_heal_to - health.hp, 0.0))
		# Task 87: the health the needle gave, green over his head (the HUD's).
		Events.heal_sign_requested.emit(p, health.hp - before)
	_heal_to = -1.0


## Every enemy within `revive/wave_radius` thrown away from him, no damage.
func _wave() -> void:
	Events.sfx.emit(&"kinetic_wave", Vector3.INF)
	if not p.is_inside_tree():
		return
	var centre := Player._flat(p.global_position)
	var radius := maxf(tuned(&"revive/wave_radius"), 0.0)
	var push := maxf(tuned(&"revive/wave_push"), 0.0)
	for node in p.get_tree().get_nodes_in_group(Groups.ENEMIES):
		var enemy := node as Enemy
		if enemy == null or not enemy.is_inside_tree() or enemy.health.is_dead():
			continue
		var offset := Player._flat(enemy.global_position) - centre
		if offset.length() > radius:
			continue
		var away := p.get_aim_direction() if offset.length() < POINT_BLANK else offset.normalized()
		enemy.apply_knockback(away * push)
	DASH_BLAST.kinetic(p.get_parent(), centre, radius)
