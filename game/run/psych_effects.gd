## Rules §8яу.17-21 (task 50, slice 2): the fourth style's effects in the fight
## («Любитель хрома», `psych`) - the cards' knobs (cards/psych.gd, Upgrades' «Без
## тормозов» and «Препарат Н-7», the crossings') and the engineer's three
## (MetaPerks: «Усилитель», «Тактовая частота», «Развёртка»), read by their knobs:
## - live, by the psychosis over the floor (DrumController.psychosis_over_floor; the
##   cards' ×psy/rung_scale - «Резонанс» - the shop's and the crossings' not): the
##   fists' damage (psy/fists_per, psy/shop_fists_per), their speed (the shop's
##   psy/shop_tempo_per; «Препарат Н-7»'s gone, 81.3), the fists' reach and arc (psy/reach_per; task 81.3 «Амплитуда» - the
##   hero's push, player/knockback_scale, by the same factor), the damage taken
##   (psy/taken_per, never past numb/max), the crit chance (psy/crit_per); task 67 the
##   psychosis' fists never over +psy/fists_max, its speed +psy/tempo_max, its reach
##   +psy/reach_max (the cards' and the shop's per unit together); task 81.3 «Препарат
##   Н-7» - a blow on a stunned or slowed one more by psy/held_per a unit, never over
##   +psy/held_max (Crit's crit/held_bonus, laid live); «Развёртка»
##   the third blow's arc at psychosis meta/unfold/from and over. Modifiers of LIVE,
##   laid anew only when a number changes;
## - «Аварийный режим»: comedown/sec after a breakdown or an ampoule's prick the
##   fists +psy/comedown_fists, the damage taken ×psy/comedown_taken;
## - «Под напряжением»: at psychosis haze/from and over an enemy that hit the hero
##   stunned psy/haze_stun s, once in haze/every s;
## - «Замыкание»: a breakdown strikes every enemy on screen for psy/on_demand, once
##   in on_demand/every s (ModuleEffects.discharge_screen);
## - «Центрифуга»: a breakdown pushes all within straitjacket/radius at
##   straitjacket/speed as the strong strike;
## - «Вечный двигатель» (task 60.8, the author: «урон всем кто попал под рывок + время
##   восстановления рывка -50%»): at psychosis mania/from and over his dash strikes
##   every enemy his body passes through for mania/dash_damage, once a dash (the
##   hero's damage as «Замыкание»'s, no push, no stun; bosses too), and his dashes
##   come back in ×mania/recharge_scale of player/dash_cooldown (LIVE).
## («Инерция» is Strike's, «Шунт» DrumController's, «Эксцентрик» the belt's draw.)
## Its clock the game's. Stage.add_drum lays it beside the drum.
## §8яу.45 (task 58): with the psychosis ladder on, the eight cards' numbers ×
## `ladder/psych_cards` (card_scale(): the rates, «Аварийный режим», «Под напряжением»,
## «Замыкание»; the shop's, the crossings' and the rung's not).
## No class_name: preload("res://run/psych_effects.gd").
extends Node3D

const TUNING: Dictionary[StringName, float] = {
	&"psy/fists_per": 0.0,
	&"psy/reach_per": 0.0,
	## Task 81.3 «Препарат Н-7» (its tempo, psy/tempo_per, gone): a blow on a dazed one more
	## a unit (Upgrades lays it) - never over psy/held_max, its own cap.
	&"psy/held_per": 0.0,
	&"psy/held_max": 0.6,
	## Task 67 (the critic's table): the most the psychosis adds - the fists' damage
	## +60 %, their speed +50 %, their reach and arc +50 %.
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
	## §8яу.41 (task 58): the mark 70 gone - «Вечный двигатель» from 60.
	&"mania/from": 60.0,
	## Task 60.8: its dash's blow to each passed through, and its recharge's share
	## (mania/every 3, the charge given back, gone).
	&"mania/dash_damage": 15.0,
	&"mania/recharge_scale": 0.5,
}
const LIVE := &"psych_live"
const ON_DEMAND_TAG := &"on_demand"
## Task 60.8: «Вечный двигатель»'s recharge laid on player/dash_cooldown under this source.
const MANIA := &"psych_mania"
## Task 60.8: the tag of «Вечный двигатель»'s blow in a dash.
const MANIA_TAG := &"mania"
const FISTS := &"fists/damage_scale"
const TAKEN := &"player/damage_taken_scale"

var _player: Node3D
var _effects: ModuleEffects
var _drum: DrumController
var _clock: float = 0.0
var _comedown_until: float = -INF
var _haze_ready: float = -INF
var _demand_ready: float = -INF
## Task 60.8: the enemies this dash struck (instance ids); cleared out of a dash.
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
func setup(player: Node3D, effects: ModuleEffects, drum: DrumController) -> void:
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
	return maxf(LADDER.tuned(&"ladder/psych_cards"), 0.0) if LADDER.on() else 1.0


## The live numbers: fists' damage added, the tempo's factor, the reach's, the damage
## taken's, the crit added, the third blow's arc (0 none), a blow on a dazed one's more.
func numbers() -> PackedFloat64Array:
	var over := over_floor()
	var cards := over * maxf(tuned(&"psy/rung_scale"), 0.0) * card_scale()
	var fists := minf(tuned(&"psy/fists_per") * cards + tuned(&"psy/shop_fists_per") * over, maxf(tuned(&"psy/fists_max"), 0.0))
	var taken := 1.0 - minf(tuned(&"psy/taken_per") * cards, Upgrades.tuned(&"numb/max"))
	if comedown_on():
		fists += tuned(&"psy/comedown_fists") * card_scale()
		taken *= maxf(1.0 - (1.0 - tuned(&"psy/comedown_taken")) * card_scale(), 0.0)
	var tempo := 1.0 + minf(tuned(&"psy/shop_tempo_per") * over, maxf(tuned(&"psy/tempo_max"), 0.0))
	var reach := 1.0 + minf(tuned(&"psy/reach_per") * cards, maxf(tuned(&"psy/reach_max"), 0.0))
	var unfold := tuned(&"psy/unfold") >= 0.5 and psychosis() >= MetaPerks.tuned(&"meta/unfold/from")
	var held := minf(tuned(&"psy/held_per") * cards, maxf(tuned(&"psy/held_max"), 0.0))
	return PackedFloat64Array([fists, tempo, reach, taken, tuned(&"psy/crit_per") * over, MetaPerks.tuned(&"meta/unfold/arc") if unfold else 0.0, held])


## LIVE's modifiers anew when a number changed.
func _lay() -> void:
	var now := numbers()
	if now == _laid:
		return
	_laid = now
	Tuning.remove_modifiers(LIVE)
	if now[0] != 0.0:
		Tuning.add_modifier(LIVE, FISTS, Tuning.Op.ADD, now[0])
	if now[1] != 1.0:
		Tuning.add_modifier(LIVE, &"fists/interval", Tuning.Op.MUL, 1.0 / maxf(now[1], 0.01))
		Tuning.add_modifier(LIVE, &"fists/finisher_recovery", Tuning.Op.MUL, 1.0 / maxf(now[1], 0.01))
	if now[2] != 1.0:
		for key: StringName in [&"fists/range", &"fists/arc_deg", &"fists/finisher_arc_deg", &"player/knockback_scale"]:
			Tuning.add_modifier(LIVE, key, Tuning.Op.MUL, now[2])
	if now[3] != 1.0:
		Tuning.add_modifier(LIVE, TAKEN, Tuning.Op.MUL, maxf(now[3], 0.0))
	if now[4] != 0.0:
		Tuning.add_modifier(LIVE, &"crit/chance", Tuning.Op.ADD, now[4])
	if now[5] > 0.0:
		Tuning.add_modifier(LIVE, &"fists/finisher_arc_deg", Tuning.Op.SET, now[5])
	if now[6] > 0.0:
		Tuning.add_modifier(LIVE, &"crit/held_bonus", Tuning.Op.ADD, now[6])


func _on_ampoule() -> void:
	_comedown()


## A breakdown: «Аварийный режим» from now, «Замыкание»'s discharge, «Центрифуга»'s push.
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
			if away.length() > tuned(&"straitjacket/radius") or not enemy.has_method(&"strike_push"):
				continue
			var way := away.normalized() if away.length() > 0.05 else Vector3.FORWARD
			enemy.call(&"strike_push", way * tuned(&"straitjacket/speed"), _player)


func _comedown() -> void:
	if tuned(&"psy/comedown_fists") > 0.0 or tuned(&"psy/comedown_taken") < 1.0:
		_comedown_until = _clock + Upgrades.tuned(&"comedown/sec")


## «Под напряжением»: the enemy that hit him, stunned.
func _on_player_hit(hit: HitInfo) -> void:
	var stun := tuned(&"psy/haze_stun") * card_scale()
	if stun <= 0.0 or hit == null or _clock < _haze_ready or psychosis() < Upgrades.tuned(&"haze/from"):
		return
	var enemy := hit.source as Node3D
	if enemy == null or not is_instance_valid(enemy) or not enemy.is_in_group(ModuleEffects.ENEMY_GROUP) or not is_instance_valid(_effects):
		return
	_haze_ready = _clock + Upgrades.tuned(&"haze/every")
	_effects._stun(enemy, stun)


## «Вечный двигатель» (task 60.8) acts now: the card held, psychosis mania/from and over.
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


## «Вечный двигатель» (task 60.8): while he dashes, each enemy his body passes through
## (FightMetrics' «passed through»: Trophies.dash_touches) takes mania/dash_damage,
## once a dash.
func _mania_strike() -> void:
	if not is_instance_valid(_player) or not _player.has_method(&"is_dashing") or not _player.call(&"is_dashing"):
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
