## Rules §8яу.17-21: the fourth style's («Любитель хрома», `psych`) effects in the fight - the cards'
## knobs (cards/psych.gd, Upgrades, the crossings) and the engineer's three (MetaPerks); «Инерция» is
## Strike's, «Шунт» DrumController's. Game clock; Stage.add_drum lays it. No class_name: preload it.
extends Node3D

const TUNING: Dictionary[StringName, float] = {
	&"psy/fists_per": 0.0,
	&"psy/reach_per": 0.0,
	## «Препарат Н-7»: a blow on a weakened one more a unit (Upgrades lays it) - never over
	## psy/held_max, its own cap.
	&"psy/held_per": 0.0,
	&"psy/held_max": 0.6,
	## The most the psychosis adds to the fists' damage; tempo_max, reach_max the same for
	## their speed and their reach and arc.
	&"psy/fists_max": 0.6,
	&"psy/tempo_max": 0.5,
	&"psy/reach_max": 0.5,
	&"psy/taken_per": 0.0,
	&"psy/crit_per": 0.0,
	&"psy/rung_scale": 1.0,
	&"psy/shop_fists_per": 0.0,
	&"psy/shop_tempo_per": 0.0,
	&"psy/unfold": 0.0,
	&"psy/comedown_fists": 0.0,
	&"psy/comedown_taken": 1.0,
	&"psy/haze_stun": 0.0,
	&"psy/on_demand": 0.0,
	&"psy/straitjacket": 0.0,
	&"psy/mania": 0.0,
	&"straitjacket/radius": 5.0,
	&"straitjacket/speed": 16.0,
	## §8яу.41: «Вечный двигатель» from this psychosis on (a mark of the ladder).
	&"mania/from": 60.0,
	## Its dash's blow to each passed through, and its recharge's share.
	&"mania/dash_damage": 15.0,
	&"mania/recharge_scale": 0.5,
}
const LIVE := &"psych_live"
const ON_DEMAND_TAG := &"on_demand"
## «Вечный двигатель»'s recharge laid on player/dash_cooldown under this source.
const MANIA := &"psych_mania"
## The tag of «Вечный двигатель»'s blow in a dash.
const MANIA_TAG := &"mania"
const FISTS := &"fists/damage_scale"
const TAKEN := &"player/damage_taken_scale"

var _player: Hero
var _effects: ModuleEffects
var _drum: DrumController
var _clock: float = 0.0
var _comedown_until: float = -INF
var _haze_ready: float = -INF
var _demand_ready: float = -INF
## The enemies this dash struck (instance ids); cleared out of a dash.
var _mania_struck: Dictionary[int, bool] = {}
## Its recharge's share laid now (1: none).
var _mania_laid: float = 1.0
## The numbers laid now (LIVE's): laid anew when one changes.
var _laid: PackedFloat64Array = PackedFloat64Array()
const LADDER := preload("res://drum/psychosis_ladder.gd")


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


static func register() -> void:
	for key: StringName in TUNING:
		tuned(key)


## The hero, the drum's effects, the drum.
func setup(player: Hero, effects: ModuleEffects, drum: DrumController) -> void:
	_player = player
	_effects = effects
	_drum = drum
	register()
	Events.player_hit.connect(_on_player_hit)
	Events.player_dashed.connect(_on_dashed)
	if drum != null:
		drum.ampoule_used.connect(_on_ampoule)
		drum.started.connect(_on_started)


func _ready() -> void:
	call_deferred(&"_hook_breakdowns")


## The breakdown's signals are the PsychosisLoop's (it comes with the drum).
func _hook_breakdowns() -> void:
	var loop := PsychosisLoop.of(get_tree()) if is_inside_tree() else null
	if loop != null and not loop.breakdown_started.is_connected(_on_breakdown):
		loop.breakdown_started.connect(_on_breakdown)


func _exit_tree() -> void:
	Tuning.remove_modifiers(LIVE)
	Tuning.remove_modifiers(MANIA)


func _on_started() -> void:
	_comedown_until = -INF
	_haze_ready = -INF
	_demand_ready = -INF
	_mania_struck.clear()
	_hook_breakdowns()


func _physics_process(delta: float) -> void:
	_clock += delta
	_lay()
	_lay_mania()
	_mania_strike()


## The psychosis over the floor now (0 with no drum of the loop).
func over_floor() -> float:
	return maxf(_drum.psychosis_over_floor(), 0.0) if is_instance_valid(_drum) else 0.0


func psychosis() -> float:
	return _drum.psychosis_total() if is_instance_valid(_drum) else 0.0


func comedown_on() -> bool:
	return _clock < _comedown_until


## §8яу.45: the Psych's cards' numbers × this - `ladder/psych_cards` with the ladder on.
static func card_scale() -> float:
	return maxf(LADDER.tuned(&"ladder/psych_cards"), 0.0) if Psychosis.ladder_on() else 1.0


## The live numbers now.
func numbers() -> PackedFloat64Array:
	return numbers_at(over_floor(), psychosis(), comedown_on())


## The live numbers at a psychosis of `total`, `over` its floor, with «Аварийный режим» acting or not: fists' damage added, the tempo's factor, the reach's, the damage
## taken's, the crit added, the third blow's arc (0 none), a blow on a weakened one's more.
## By the psychosis over the floor (the cards' ×psy/rung_scale - «Резонанс»; the shop's and the
## crossings' not); «Амплитуда» scales the hero's push by the reach's factor; the damage taken
## never past numb/max; each capped by its psy/*_max; «Развёртка» from meta/unfold/from.
static func numbers_at(over: float, total: float, comedown: bool) -> PackedFloat64Array:
	var cards := over * maxf(tuned(&"psy/rung_scale"), 0.0) * card_scale()
	var fists := minf(tuned(&"psy/fists_per") * cards + tuned(&"psy/shop_fists_per") * over, maxf(tuned(&"psy/fists_max"), 0.0))
	var taken := 1.0 - minf(tuned(&"psy/taken_per") * cards, Upgrades.tuned(&"numb/max"))
	if comedown:
		fists += tuned(&"psy/comedown_fists") * card_scale()
		taken *= maxf(1.0 - (1.0 - tuned(&"psy/comedown_taken")) * card_scale(), 0.0)
	var tempo := 1.0 + minf(tuned(&"psy/shop_tempo_per") * over, maxf(tuned(&"psy/tempo_max"), 0.0))
	var reach := 1.0 + minf(tuned(&"psy/reach_per") * cards, maxf(tuned(&"psy/reach_max"), 0.0))
	var unfold := tuned(&"psy/unfold") >= 0.5 and total >= MetaPerks.tuned(&"meta/unfold/from")
	var held := minf(tuned(&"psy/held_per") * cards, maxf(tuned(&"psy/held_max"), 0.0))
	return PackedFloat64Array([fists, tempo, reach, taken, tuned(&"psy/crit_per") * over, MetaPerks.tuned(&"meta/unfold/arc") if unfold else 0.0, held])


## LIVE's modifiers anew when a number changed.
func _lay() -> void:
	var now := numbers()
	if now == _laid:
		return
	_laid = now
	Tuning.remove_modifiers(LIVE)
	lay(func(key: StringName, op: Tuning.Op, value: float) -> void: Tuning.add_modifier(LIVE, key, op, value), now)


## The modifiers `now` (numbers_at) lays on the knobs, each through `add` (key, op, value).
static func lay(add: Callable, now: PackedFloat64Array) -> void:
	if now[0] != 0.0:
		add.call(FISTS, Tuning.Op.ADD, now[0])
	if now[1] != 1.0:
		AttackSpeed.lay(add, now[1])
	if now[2] != 1.0:
		for key: StringName in [&"fists/range", &"fists/arc_deg", &"fists/finisher_arc_deg", &"player/knockback_scale"]:
			add.call(key, Tuning.Op.MUL, now[2])
	if now[3] != 1.0:
		add.call(TAKEN, Tuning.Op.MUL, maxf(now[3], 0.0))
	if now[4] != 0.0:
		add.call(&"crit/chance", Tuning.Op.ADD, now[4])
	if now[5] > 0.0:
		add.call(&"fists/finisher_arc_deg", Tuning.Op.SET, now[5])
	if now[6] > 0.0:
		add.call(&"crit/held_bonus", Tuning.Op.ADD, now[6])


func _on_ampoule() -> void:
	_comedown()


## A breakdown: «Аварийный режим» (an ampoule's prick too: comedown/sec of fists
## +psy/comedown_fists, damage taken ×psy/comedown_taken), «Замыкание»'s discharge of the
## screen (psy/on_demand, once in on_demand/every), «Центрифуга»'s push (straitjacket/radius,
## straitjacket/speed, as the strong strike).
func _on_breakdown() -> void:
	_comedown()
	var damage := tuned(&"psy/on_demand") * card_scale()
	if damage > 0.0 and _clock >= _demand_ready and is_instance_valid(_effects):
		_demand_ready = _clock + Upgrades.tuned(&"on_demand/every")
		_effects.discharge_screen(damage, ON_DEMAND_TAG)
	if tuned(&"psy/straitjacket") >= 0.5 and is_instance_valid(_effects) and is_instance_valid(_player):
		var from := ModuleEffects._flat(_player.global_position)
		for enemy in _effects.targets():
			var away := ModuleEffects._flat(enemy.global_position) - from
			if away.length() > tuned(&"straitjacket/radius") or enemy is not Enemy:
				continue
			var way := away.normalized() if away.length() > 0.05 else Vector3.FORWARD
			(enemy as Enemy).strike_push(way * tuned(&"straitjacket/speed"), _player)


func _comedown() -> void:
	if tuned(&"psy/comedown_fists") > 0.0 or tuned(&"psy/comedown_taken") < 1.0:
		_comedown_until = _clock + Upgrades.tuned(&"comedown/sec")


## «Под напряжением»: at psychosis haze/from and over the enemy that hit him stunned
## psy/haze_stun s, once in haze/every s.
func _on_player_hit(hit: HitInfo) -> void:
	var stun := tuned(&"psy/haze_stun") * card_scale()
	if stun <= 0.0 or hit == null or _clock < _haze_ready or psychosis() < Upgrades.tuned(&"haze/from"):
		return
	var enemy := hit.source as Node3D
	if enemy == null or not is_instance_valid(enemy) or not enemy.is_in_group(Groups.ENEMIES) or not is_instance_valid(_effects):
		return
	_haze_ready = _clock + Upgrades.tuned(&"haze/every")
	_effects._stun(enemy, stun)


## «Вечный двигатель» acts now: the card held, psychosis mania/from and over.
func mania_on() -> bool:
	return tuned(&"psy/mania") >= 0.5 and psychosis() >= tuned(&"mania/from")


## Its dashes come back ×mania/recharge_scale while it acts (MANIA's modifier, laid anew on a change).
func _lay_mania() -> void:
	var now := tuned(&"mania/recharge_scale") if mania_on() else 1.0
	if now == _mania_laid:
		return
	_mania_laid = now
	Tuning.remove_modifiers(MANIA)
	if now != 1.0:
		Tuning.add_modifier(MANIA, &"player/dash_cooldown", Tuning.Op.MUL, maxf(now, 0.0))


## A new dash: none of its enemies struck yet.
func _on_dashed() -> void:
	_mania_struck.clear()


## «Вечный двигатель»: while he dashes, each enemy his body passes through
## (FightMetrics' «passed through»: Trophies.dash_touches) takes mania/dash_damage,
## once a dash (the hero's damage as «Замыкание»'s, no push, no stun; bosses too).
func _mania_strike() -> void:
	if not is_instance_valid(_player) or not _player.is_dashing():
		_mania_struck.clear()
		return
	if not mania_on() or not is_instance_valid(_effects):
		return
	var reach := Tuning.f(&"trophy/coupling/reach", Trophies.TUNING[&"trophy/coupling/reach"])
	for enemy in _effects.targets():
		var id := enemy.get_instance_id()
		if _mania_struck.has(id) or not Trophies.dash_touches(_player, enemy, reach):
			continue
		_mania_struck[id] = true
		_effects.strike(enemy, tuned(&"mania/dash_damage"), Vector3.ZERO, 0.0, MANIA_TAG)
