## The shooter's cards in the fight (rules §8яс.11-12; «Пулемётная лента» §8яу.15): the cards set scales on this one's
## knobs (TUNING; run/cards/shooter.gd, Upgrades.apply), this reads them and asks the run which cards it holds.
class_name ShooterEffects
extends Node

const DAMAGE_KEY := &"module/damage_scale"
const REACH_KEY := &"module/reach_scale"
## The factors «Барабанная дробь» and «Периметр» lay at their level (the cards' apply).
const BOLT_CUT := &"bolt/cut"
const COVER_TAKEN := &"cover/taken"
## Level 1 of the numbers the cards lay (their `_l2`, `_l3` the cards' tables), the flags
## they set, the modules' scales («Накал Корчатова», «Дальнобой», the shop's purchases).
const TUNING: Dictionary[StringName, float] = {
	DAMAGE_KEY: 1.0,
	REACH_KEY: 1.0,
	## «Дальнобой»: those a shot touched slowed this share for this long, s (0 - none).
	&"long_range/slow": 0.0,
	&"long_range/slow_sec": 2.0,
	## «Конденсатор»: its spare charges, how fast one fills (a half: twice as long).
	&"clip/spare": 0.0,
	&"clip/spare_rate": 0.5,
	## «Барабанная дробь»: the recharge's factor a shot (1 none), up to this many in a row, back to none after this
	## long, s.
	BOLT_CUT: 1.0,
	&"bolt/stacks": 3.0,
	&"bolt/reset_sec": 8.0,
	## «Отдача»: its radius (m) and its push (m/s), harder than a wall's blow takes (enemy/wall_slam_speed).
	&"recoil/radius": 2.0,
	&"recoil/speed": 12.0,
	## «Периметр»: the hero's damage taken factor (1 none), no enemy within this, m.
	COVER_TAKEN: 1.0,
	&"cover/distance": 4.0,
	## draw_chamber (§8яу.1, the decree «Рулетка»): an overclocked chamber weighs this against each other's 1.
	&"decree/roulette_overclock_weight": 1.0,
	## «Дублёр»: every this many modules fired (misfires not),
	## at this share, this late.
	&"doubler/every": 4.0,
	&"doubler/scale": 0.5,
	&"doubler/delay": 0.5,
	## «Рикошет»: the nearest to the one killed within this (as the chain's jump), at this share of the chamber's blow.
	&"ricochet/radius": 5.0,
	&"ricochet/scale": 0.5,
}
const SOURCE_BOLT := &"shooter_bolt"
const SOURCE_COVER := &"shooter_cover"
const DOUBLER := &"doubler"
const RICOCHET := &"ricochet"
## The ricochet's blow: no module's (no «Накал Корчатова» on it, no ricochet of it).
const RICOCHET_TAG := &"ricochet"
## The floor's marks: a ricochet's bolt at their height.
const TRACES := preload("res://drum/floor_traces_look.gd")
const SIZE := preload("res://drum/shot_size.gd")
## The flags read this often in the fight (the cards change between rooms).
const FLAGS_SEC := 0.25
const COVER_SEC := 0.1
const RICOCHET_SEC := 0.15

## _metres(), as of the modules `_metres_cache_ids`.
static var _metres_cache: Dictionary[StringName, bool] = {}
static var _metres_cache_ids: Array[StringName] = []

var _controller: DrumController
var _effects: ModuleEffects
var _player: Hero
var _flags_left := 0.0
var _bolt_on := false
var _recoil_on := false
var _cover_on := false
## () -> RunState: the run whose cards these are (setup).
var _run_of: Callable
var _blow_of: Callable
var _spare_most := 0
var _bolt_stacks := 0
var _bolt_idle := 0.0
var _spare := 0
var _spare_left := 0.0
var _spare_total := 0.0
var _covered := false
var _cover_left := 0.0
var _fired_modules := 0
## «Дублёр»: the last shot that went off, the ones to come again.
var _last_shot: Shot
var _repeats: Array[Repeat] = []


## A shot that goes off again in `left` s.
class Repeat:
	extends RefCounted

	var shot: Shot
	var left: float

	func _init(p_shot: Shot, p_left: float) -> void:
		shot = p_shot
		left = p_left


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


static func register() -> void:
	for key: StringName in TUNING:
		tuned(key)


## «Накал Корчатова» and the shop's: a blow tagged `tag` times module/damage_scale - a
## module's (of the trophies' things «Код вахты»'s residents take it, Trophies.resident_scale,
## §8яф.8); never a screen's discharge, a passive's, the ricochet's.
static func damage_scale(tag: StringName) -> float:
	var scale := tuned(DAMAGE_KEY)
	if is_equal_approx(scale, 1.0):
		return 1.0
	return maxf(scale, 0.0) if is_module_tag(tag) else 1.0


## A blow of a module's or a trophy's (its id the tag): not a screen's discharge,
## a passive's, a dash upgrade's.
static func is_module_tag(tag: StringName) -> bool:
	return ModuleDb.module_ids().has(tag) or ModuleDb.is_trophy(tag)


## A blow of a drum's shot: a module's own, «Дублёр»'s repeat of it (its tag the module's), «Рикошет»'s, a bite of the
## wound it left, whichever passive wounds; no resident's, no trophy's.
static func is_shot(hit: HitInfo) -> bool:
	if hit == null or hit.kind != HitInfo.KIND_DRUM:
		return false
	return hit.wound_of != &"" or hit.tag == RICOCHET_TAG or (is_module_tag(hit.tag) and not ModuleDb.is_trophy(hit.tag))


## `size` of a module's shot measured: the knobs in metres, «Дальнобой»'s factor of them now (module/reach_scale).
static func measure(size: SIZE) -> void:
	size.metres = _metres()
	size.far = maxf(tuned(REACH_KEY), 0.0)


## The modules' knobs in metres (docs/engineering.md §14 П9), those their owners mark Knob.REACH (the hero's
## effects', the presets', each module's effect's KNOB_TRAITS), a set. Read only.
static func _metres() -> Dictionary[StringName, bool]:
	var ids := ModuleDb.module_ids()
	if ids != _metres_cache_ids:
		_metres_cache.clear()
		var tables: Array[Dictionary] = [ModuleEffects.KNOB_TRAITS, ModuleDb.PRESET_KNOB_TRAITS]
		for id in ids:
			var effect := ModuleEffect.of(id)
			if effect != null:
				tables.append(effect.knob_traits)
		for table: Dictionary in tables:
			for key: StringName in table:
				if table[key] == Knob.REACH:
					_metres_cache[key] = true
		_metres_cache_ids = ids
	return _metres_cache


## The drum and its effects; the hero; `run_of` () -> RunState, the run whose cards act here (none: a scene with no
## run - no card held); `blow_of` () -> float, what one blow of the chamber takes now (ModuleEffects.chamber_blow).
func setup(controller: DrumController, effects: ModuleEffects, player: Hero, run_of: Callable = Callable(), blow_of: Callable = Callable()) -> void:
	_controller = controller
	_effects = effects
	_player = player
	_run_of = run_of
	_blow_of = blow_of
	if controller != null:
		controller.stock_say = _say_stock
		controller.started.connect(_on_started)
		controller.module_cast.connect(_on_module_cast)
	if effects != null:
		effects.shot_begun.connect(_on_shot_begun)
	Events.drum_fired.connect(_on_drum_fired)
	Events.enemy_died.connect(_on_enemy_died)


func _exit_tree() -> void:
	Tuning.remove_modifiers(SOURCE_BOLT)
	Tuning.remove_modifiers(SOURCE_COVER)


func _physics_process(delta: float) -> void:
	advance(delta)


## The cards' clocks: the flags, the bolt's idle, the spare charges, the cover, the doubler's repeats.
func advance(delta: float) -> void:
	_flags_left -= delta
	if _flags_left <= 0.0:
		_read_flags()
	if _bolt_stacks > 0:
		_bolt_idle += delta
		if _bolt_idle >= tuned(&"bolt/reset_sec"):
			_set_bolt(0)
	if _spare < _spare_most:
		_fill_spare(delta)
	if _cover_on or _covered:
		_cover_left -= delta
		if _cover_left <= 0.0:
			_cover_left = COVER_SEC
			_set_cover(_cover_on and _far())
	if not _repeats.is_empty():
		_tick_repeats(delta)


## The spare charges the drum holds now.
func spare() -> int:
	return _spare


## The spare charges' say on the drum's stock (DrumLive.stock): their places, the ready ones, how far the next one is.
func _say_stock(stock: DrumLive.STOCK) -> void:
	var share := 1.0 - _spare_left / _spare_total if _spare_left > 0.0 and _spare_total > 0.0 else 0.0
	stock.add_spares(_spare_most, _spare, share)


func bolt_stacks() -> int:
	return _bolt_stacks


func is_covered() -> bool:
	return _covered


## Which of its cards the run holds: their effects here.
func _read_flags() -> void:
	_flags_left = FLAGS_SEC
	_bolt_on = _holds(&"bolt")
	_recoil_on = _holds(&"recoil")
	_cover_on = _holds(&"cover")
	var most := spare_most()
	if most > _spare_most:
		_spare += most - _spare_most
	_spare_most = most
	_spare = mini(_spare, _spare_most)
	if not _bolt_on and _bolt_stacks > 0:
		_set_bolt(0)


## The chamber of a shot under the decree «Рулетка» (§8ям.10): a firing one (an active module:
## no empty one, no passive one), an overclocked one weighing decree/roulette_overclock_weight; when
## there is none, the chamber the shot in turn fires (as with no roulette: the hammer's, past the
## skipped ones).
static func draw_chamber(drum: Drum, rng: RandomNumberGenerator) -> int:
	var chambers: Array[int] = []
	var weights: Array[float] = []
	var total := 0.0
	for chamber: int in drum.chamber_count():
		var weight := _weight(drum, chamber)
		if weight <= 0.0:
			continue
		chambers.append(chamber)
		weights.append(weight)
		total += weight
	if chambers.is_empty():
		return drum.shot_chamber()
	var roll := rng.randf() * total
	for index: int in chambers.size():
		roll -= weights[index]
		if roll < 0.0:
			return chambers[index]
	return chambers[-1]


## A chamber's weight in the draw: 0 for one never drawn (skipped, empty,
## passive), an overclocked one's decree/roulette_overclock_weight.
static func _weight(drum: Drum, chamber: int) -> float:
	if drum.is_skipped(chamber) or drum.module_at(chamber) == ModuleDb.NONE or drum.is_passive_chamber(chamber):
		return 0.0
	if drum.is_overclocked_chamber(chamber):
		return maxf(tuned(&"decree/roulette_overclock_weight"), 0.0)
	return 1.0


func _on_started() -> void:
	_set_bolt(0)
	_set_cover(false)
	_repeats.clear()
	_fired_modules = 0
	_spare_most = 0
	_spare = 0
	_spare_left = 0.0
	_read_flags()


func _on_drum_fired(result: ShotResult) -> void:
	var outcome := result.outcome
	if not [Drum.OUT_MODULE, Drum.OUT_MISFIRE].has(outcome):
		return
	_read_flags()
	if _bolt_on:
		_set_bolt(mini(_bolt_stacks + 1, bolt_most()))
	if _recoil_on and outcome != Drum.OUT_MISFIRE:
		_recoil()
	if _spare > 0 and is_instance_valid(_controller):
		var total := _controller.cooldown_total()
		if _controller.cut_cooldown(INF) > 0.0:
			_spare -= 1
			if _spare_left <= 0.0:
				_spare_total = total
				_spare_left = total


## «Барабанная дробь»: `stacks` shots in a row - the drum's recharge ×bolt/cut each.
func _set_bolt(stacks: int) -> void:
	_bolt_stacks = stacks
	_bolt_idle = 0.0
	Tuning.remove_modifiers(SOURCE_BOLT)
	if stacks > 0:
		Tuning.add_modifier(SOURCE_BOLT, DrumController.CARDS_SHARE, Tuning.Op.MUL, bolt_share(stacks))


## The charges the drum holds past its own.
static func spare_most() -> int:
	return maxi(roundi(tuned(&"clip/spare")), 0)


## The most shots in a row it counts.
static func bolt_most() -> int:
	return maxi(roundi(tuned(&"bolt/stacks")), 0)


## What `stacks` shots in a row leave of the recharge.
static func bolt_share(stacks: int) -> float:
	return pow(tuned(BOLT_CUT), stacks)


## «Конденсатор»: a spare charge fills while the drum is ready, in a fight, not jammed.
func _fill_spare(delta: float) -> void:
	if not is_instance_valid(_controller) or not _controller.combat_active or _controller.is_jammed() or _controller.is_silenced():
		return
	if _controller.cooldown_left() > 0.0:
		return
	if _spare_left <= 0.0:
		_spare_total = _controller.cooldown_total()
		_spare_left = _spare_total
	_spare_left -= delta * maxf(tuned(&"clip/spare_rate"), 0.05)
	if _spare_left <= 0.0:
		_spare += 1
		_spare_left = _spare_total if _spare < _spare_most else 0.0


## «Отдача»: all within recoil/radius of the hero pushed away at recoil/speed, by him: the wall they meet is his.
func _recoil() -> void:
	if not is_instance_valid(_effects) or not is_instance_valid(_player):
		return
	var from := _flat(_player.global_position)
	var radius := tuned(&"recoil/radius")
	for enemy in _effects.targets():
		var away := _flat(enemy.global_position) - from
		if away.length() > radius or enemy is not Enemy:
			continue
		var way := away.normalized() if away.length() > 0.05 else Vector3.FORWARD
		(enemy as Enemy).apply_knockback(way * tuned(&"recoil/speed"), _player)


## «Периметр»: the nearest enemy past cover/distance (none: far).
func _far() -> bool:
	if not is_instance_valid(_effects) or not is_instance_valid(_player):
		return false
	var from := _flat(_player.global_position)
	var reach := tuned(&"cover/distance")
	for enemy in _effects.targets():
		if enemy is Enemy and (enemy as Enemy).is_stunned():
			continue
		if _flat(enemy.global_position).distance_to(from) <= reach:
			return false
	return true


func _on_shot_begun(shot: Shot) -> void:
	_last_shot = shot
	var touched: Dictionary[int, bool] = {}
	shot.struck.connect(func(_of: Shot, enemy: Actor, _amount: float, _killed: bool) -> void:
		if not touched.has(enemy.get_instance_id()):
			touched[enemy.get_instance_id()] = true
			_on_touched(enemy))


## «Дальнобой»: a shot's first blow on `enemy` slows him, the ticks of its fire after it do not (rules §8яяд.3).
func _on_touched(enemy: Actor) -> void:
	var share := tuned(&"long_range/slow")
	if share <= 0.0 or enemy is not Enemy:
		return
	(enemy as Enemy).slow(tuned(&"long_range/slow_sec"), 1.0 - clampf(share, 0.0, 1.0))


func _set_cover(on: bool) -> void:
	if on == _covered:
		return
	_covered = on
	Tuning.remove_modifiers(SOURCE_COVER)
	if on:
		Tuning.add_modifier(SOURCE_COVER, &"player/damage_taken_scale", Tuning.Op.MUL, maxf(tuned(COVER_TAKEN), 0.0))


func _holds(card: StringName) -> bool:
	var run: RunState = _run_of.call() if _run_of.is_valid() else null
	return run != null and run.has_card(card)


## «Дублёр»: a module fired (DrumController.module_cast: no misfire).
func _on_module_cast(_id: StringName) -> void:
	if not _holds(DOUBLER) or _last_shot == null:
		return
	_fired_modules += 1
	if _fired_modules % maxi(roundi(tuned(&"doubler/every")), 1) == 0:
		_repeats.append(Repeat.new(_last_shot, tuned(&"doubler/delay")))


func _tick_repeats(delta: float) -> void:
	for repeat: Repeat in _repeats.duplicate():
		repeat.left -= delta
		if repeat.left > 0.0:
			continue
		_repeats.erase(repeat)
		if is_instance_valid(_effects):
			_effects.repeat(repeat.shot, maxf(tuned(&"doubler/scale"), 0.0))
			Events.module_echoed.emit(repeat.shot.id)


## «Рикошет»: the chamber killed `enemy` - by its shot, by a wound of it, by a passive of its own, a trophy's kill is not
## its - and his neighbour is struck after the frame for a share of the chamber's own blow, whatever was left of the one
## that killed (rules §8яяд.3).
func _on_enemy_died(enemy: Actor, hit: HitInfo) -> void:
	if hit == null or hit.kind != HitInfo.KIND_DRUM or hit.tag == RICOCHET_TAG or not _holds(RICOCHET):
		return
	if not is_instance_valid(_player) or hit.source != _player or ModuleDb.is_trophy(hit.tag):
		return
	if not is_module_tag(hit.tag) and not ModuleDb.is_passive(hit.tag):
		return
	if not is_instance_valid(enemy) or not is_instance_valid(_effects):
		return
	var whole: float = _blow_of.call() if _blow_of.is_valid() else 0.0
	var amount := whole * maxf(tuned(&"ricochet/scale"), 0.0) * hit.shot_crit
	var next := _nearest(enemy)
	if next != null and amount > 0.0:
		_ricochet.call_deferred(_flat(enemy.global_position), next, amount, hit.shot_crit)
		Events.module_echoed.emit(hit.tag if is_module_tag(hit.tag) else ModuleDb.get_def(hit.tag).chamber)


func _nearest(dead: Actor) -> Actor:
	var from := _flat(dead.global_position)
	var best := tuned(&"ricochet/radius")
	var out: Actor = null
	for other: Actor in _effects.targets():
		if other == dead:
			continue
		var distance := _flat(other.global_position).distance_to(from)
		if distance <= best:
			best = distance
			out = other
	return out


## Its blow on `enemy`; `by` - the crit of the blow that killed, in this one's amount too.
func _ricochet(from: Vector3, enemy: Actor, amount: float, by: float) -> void:
	if not is_instance_valid(enemy) or not is_instance_valid(_player):
		return
	var to := _flat(enemy.global_position)
	if is_instance_valid(_effects):
		ChamberFx.discharge(_effects, from, to, RICOCHET_SEC, TRACES.BOLT_HEIGHT)
	var way := (to - from).normalized() if to.distance_to(from) > 0.05 else Vector3.FORWARD
	var hit := PlayerDamage.hit(amount, HitInfo.KIND_DRUM, _player, way, 0.0, RICOCHET_TAG)
	hit.shot_crit = by
	hit.second_hand = true
	Shot.land_blow(enemy, hit)


static func _flat(point: Vector3) -> Vector3:
	return Vector3(point.x, 0.0, point.z)
