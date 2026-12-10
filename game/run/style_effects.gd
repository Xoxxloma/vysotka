## Rules §8яс.11 (task 44.5, step 2; matrix v3, the lead's answers): the agile's
## and the crossings' effects that outlive a blow, by their switch knobs (the cards'
## tables agile.gd and crossings.gd lay them; 0 or 1 - off):
## - «Выпад» style/lunge: lunge_due() - the first blow after a dash (its start), once
##   in style/lunge_every 2 s at the soonest; Crit asks it, a blow's targets one blow;
## - «Увёртка» style/dodge (the factor, 1 off): style/dodge_sec 1 after a dash's end
##   player/damage_taken_scale × it (a modifier of its own while it lasts);
## - «Искра» style/spark (seconds): a crit that landed cuts the drum's recharge that
##   much (DrumController.cut_cooldown, as «Рекуператор»);
## - «Картечь» style/buckshot: a shot with an enemy within style/buckshot_near 2 m of
##   the hero - a blow round him style/buckshot_radius 3 m, the charged strong strike's
##   damage (strike/damage × the fists' scale) and push (strike/knockback 16 m/s);
## - «Пробой» style/breach: breach_open() style/breach_sec 2 after a shot - the fist's
##   blow then breaks armour and an elite's shield as a shot (HitInfo.as_shot; the
##   concierge's shield as ever: her wave or a flung creep, the lead's (а)).
## A shot: a module the drum fired, not a passive one's own (Guards.is_shot's way).
## Its clock the game's (its physics steps). Stage.add_drum lays it beside the drum.
## No class_name: preload("res://run/style_effects.gd").
extends Node3D

const TUNING: Dictionary[StringName, float] = {
	&"style/lunge": 0.0,
	&"style/lunge_every": 2.0,
	&"style/dodge": 1.0,
	## The lead after the critic's count with the boss's scrap: 1 s (was 0.8).
	&"style/dodge_sec": 1.0,
	&"style/spark": 0.0,
	&"style/buckshot": 0.0,
	&"style/buckshot_near": 2.0,
	&"style/buckshot_radius": 3.0,
	&"style/breach": 0.0,
	&"style/breach_sec": 2.0,
	## «Наскок»: on (Fists' strike out of a dash pushes as the strong strike).
	&"style/dash_ram": 0.0,
}
const SOURCE := &"style_effects"
const BUCKSHOT_TAG := &"buckshot"
const DAMAGE_TAKEN := &"player/damage_taken_scale"

var _player: Node3D
var _effects: ModuleEffects
var _drum: Node
var _clock: float = 0.0
## A dash began since the last blow; «Выпад» may come again from then.
var _dashed: bool = false
var _lunge_ready: float = -INF
## The blow «Выпад» was asked for last (its physics frame) and its answer.
var _lunge_frame: int = -1
var _lunge_now: bool = false
var _dodge_until: float = -INF
var _breach_until: float = -INF


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## The hero, the drum's effects that strike for him, the drum.
func setup(player: Node3D, effects: ModuleEffects, drum: Node) -> void:
	_player = player
	_effects = effects
	_drum = drum


func _ready() -> void:
	name = "StyleEffects"
	for key: StringName in TUNING:
		tuned(key)
	for key: StringName in Crit.TUNING:
		Crit.tuned(key)
	Crit.effects = self
	Events.player_dashed.connect(_on_dashed)
	Events.player_dash_ended.connect(_on_dash_ended)
	Events.player_crit.connect(_on_crit)
	Events.drum_fired.connect(_on_drum_fired)


func _exit_tree() -> void:
	if Crit.effects == self:
		Crit.effects = null
	Tuning.remove_modifiers(SOURCE)


func _physics_process(delta: float) -> void:
	_clock += delta
	if _dodge_until > -INF and _clock > _dodge_until:
		_dodge_until = -INF
		Tuning.remove_modifiers(SOURCE)


## «Выпад»: this blow (a physics frame's) the first after a dash and its time come;
## asked again within the blow (its other targets) - the same answer.
func lunge_due() -> bool:
	var frame := Engine.get_physics_frames()
	if frame == _lunge_frame:
		return _lunge_now
	_lunge_frame = frame
	_lunge_now = tuned(&"style/lunge") > 0.5 and _dashed and _clock >= _lunge_ready
	_dashed = false
	if _lunge_now:
		_lunge_ready = _clock + tuned(&"style/lunge_every")
	return _lunge_now


## «Пробой»: a shot within style/breach_sec.
func breach_open() -> bool:
	return tuned(&"style/breach") > 0.5 and _clock <= _breach_until


## «Увёртка» on now (for tests).
func dodging() -> bool:
	return _dodge_until > -INF


func _on_dashed() -> void:
	_dashed = true


func _on_dash_ended() -> void:
	var factor := tuned(&"style/dodge")
	if factor >= 1.0:
		return
	Tuning.remove_modifiers(SOURCE)
	Tuning.add_modifier(SOURCE, DAMAGE_TAKEN, Tuning.Op.MUL, maxf(factor, 0.0))
	_dodge_until = _clock + tuned(&"style/dodge_sec")


func _on_crit(_enemy: Node3D, _hit: HitInfo) -> void:
	var seconds := tuned(&"style/spark")
	if seconds > 0.0 and is_instance_valid(_drum) and _drum.has_method(&"cut_cooldown"):
		_drum.call(&"cut_cooldown", seconds, TierRewards.drum_floor())


func _on_drum_fired(result: Dictionary) -> void:
	var module: StringName = result.get("module", &"")
	if result.get("outcome", &"") != &"module" or module == &"" or ModuleDb.is_passive(module):
		return
	_breach_until = _clock + tuned(&"style/breach_sec")
	if tuned(&"style/buckshot") > 0.5:
		_buckshot()


## «Картечь»: an enemy within buckshot_near of the hero - the blow round him.
func _buckshot() -> void:
	if not is_instance_valid(_player) or not is_instance_valid(_effects):
		return
	var at := Vector3(_player.global_position.x, 0.0, _player.global_position.z)
	var near := false
	for node in _effects.targets():
		var enemy := node as Enemy
		if enemy != null and Vector3(enemy.global_position.x, 0.0, enemy.global_position.z).distance_to(at) <= tuned(&"style/buckshot_near") + enemy.body_radius:
			near = true
			break
	if not near:
		return
	var damage := Tuning.f(&"strike/damage", Strike.TUNING[&"strike/damage"]) * Tuning.f(&"fists/damage_scale", Fists.TUNING[&"fists/damage_scale"])
	_effects.wave_at(at, tuned(&"style/buckshot_radius"), damage, Tuning.f(&"strike/knockback", Strike.TUNING[&"strike/knockback"]), BUCKSHOT_TAG)
