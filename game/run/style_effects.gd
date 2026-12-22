## Rules §8яс.11 (task 44.5, step 2; matrix v3, the lead's answers): the agile's
## and the crossings' effects that outlive a blow, by their switch knobs (the cards'
## tables agile.gd and crossings.gd lay them; 0 or 1 - off):
## - «Выпад» style/lunge: lunge_due() - the first blow after a dash (its start), once
##   in style/lunge_every 2 s at the soonest; Crit asks it, a blow's targets one blow;
##   task 67: the first style/lunge_blows blows after it (2 from the card's level 2);
## («Уклон» - task 81.3 - is Crit's now: crit/held_blows.)
## - «Искра» style/spark (seconds): a crit that landed cuts the drum's recharge that
##   much (DrumController.cut_cooldown, as «Рекуператор»);
## - «Картечь» style/buckshot: a shot with an enemy within style/buckshot_near 2 m of
##   the hero - a blow round him style/buckshot_radius 3 m, the strong strike's damage and
##   push as they are (task 67: Strike.blow_damage × the fists' scale, Strike.push - in the
##   loop the solo blow's 30 and 17 m/s, §8ящ.5; outside it 20 and 16);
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
	&"style/lunge_blows": 1.0,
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
const BURSTS := preload("res://art/burst_looks.gd")

var _player: Hero
var _effects: ModuleEffects
var _drum: DrumController
var _clock: float = 0.0
## A dash began since the last blow; «Выпад» may come again from then.
var _dashed: bool = false
var _lunge_ready: float = -INF
## The blow «Выпад» was asked for last (its physics frame) and its answer.
var _lunge_frame: int = -1
var _lunge_now: bool = false
## Task 67: the blows of the lunge begun that are still sure crits.
var _lunge_left: int = 0
var _breach_until: float = -INF


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## The hero, the drum's effects that strike for him, the drum.
func setup(player: Hero, effects: ModuleEffects, drum: DrumController) -> void:
	_player = player
	_effects = effects
	_drum = drum


func _ready() -> void:
	name = "StyleEffects"
	for key: StringName in TUNING:
		tuned(key)
	for key: StringName in Crit.TUNING:
		Crit.tuned(key)
	Crit.style = crit_marks
	Events.player_dashed.connect(_on_dashed)
	Events.player_crit.connect(_on_crit)
	Events.drum_fired.connect(_on_drum_fired)
	Events.tier_room_started.connect(func(_info: Dictionary) -> void: _warm_buckshot.call_deferred())


func _exit_tree() -> void:
	if Crit.style == crit_marks:
		Crit.style = Callable()
	Tuning.remove_modifiers(SOURCE)


func _physics_process(delta: float) -> void:
	_clock += delta


## The style's say on a blow of the fists (Crit.style): «Пробой» lays `hit`'s as_shot; true - «Выпад»'s sure crit.
func crit_marks(hit: HitInfo) -> bool:
	if breach_open():
		hit.as_shot = true
	return lunge_due()


## «Выпад»: this blow (a physics frame's) the first after a dash and its time come;
## asked again within the blow (its other targets) - the same answer.
func lunge_due() -> bool:
	var frame := Engine.get_physics_frames()
	if frame == _lunge_frame:
		return _lunge_now
	_lunge_frame = frame
	_lunge_now = false
	if tuned(&"style/lunge") > 0.5:
		if _dashed and _clock >= _lunge_ready:
			_lunge_left = maxi(roundi(tuned(&"style/lunge_blows")), 1)
			_lunge_ready = _clock + tuned(&"style/lunge_every")
		_lunge_now = _lunge_left > 0
		_lunge_left = maxi(_lunge_left - 1, 0)
	_dashed = false
	return _lunge_now


## «Пробой»: a shot within style/breach_sec.
func breach_open() -> bool:
	return tuned(&"style/breach") > 0.5 and _clock <= _breach_until


func _on_dashed() -> void:
	_dashed = true


func _on_crit(_enemy: Node3D, _hit: HitInfo) -> void:
	var seconds := tuned(&"style/spark")
	if seconds > 0.0 and is_instance_valid(_drum):
		_drum.cut_cooldown(seconds)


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
	# Task 67: the strong strike's blow as it is (the loop's solo one: Strike.blow_damage, push).
	_effects.wave_at(at, tuned(&"style/buckshot_radius"), buckshot_damage(), Strike.push(), BUCKSHOT_TAG)
	BURSTS.buckshot(_effects, at, tuned(&"style/buckshot_radius"))  # Task 71: no flat teal ring.


## Task 71: «Картечь»'s look drawn once, clear, as a room begins with it taken (engineering §7).
func _warm_buckshot() -> void:
	if tuned(&"style/buckshot") > 0.5 and is_instance_valid(_player) and is_instance_valid(_effects) and _effects.is_inside_tree():
		BURSTS.warm(_effects, _player.global_position)


## «Картечь»'s blow: the strong strike's damage now × the fists' scale.
static func buckshot_damage() -> float:
	return Strike.blow_damage() * Tuning.f(&"fists/damage_scale", Fists.TUNING[&"fists/damage_scale"])
