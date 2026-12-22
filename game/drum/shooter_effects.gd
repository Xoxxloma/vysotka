## Rules §8яс.11-12 (task 44.5, step 2; docs/catalog.md; the lead's answers): the
## shooter's cards and chambers in the fight. The cards set their flags and scales
## (run/cards/shooter.gd, Upgrades.apply) on this one's knobs (TUNING); this reads them:
## - «Накал Корчатова», «Дальнобой»: the modules' blows (damage_scale, ModuleEffects._strike)
##   and their metres (reach_of, ModuleEffects' knobs) - module/damage_scale,
##   module/reach_scale, the shop's purchases on them too;
## - «Барабанная дробь»: each shot - the next recharges ×bolt/cut (the card's upgrade/bolt), up to
##   bolt/stacks in a row; none for bolt/reset_sec - back to none;
## - «Отдача»: a shot (a module's) pushes all within recoil/radius
##   of the hero at recoil/speed;
## - «Периметр»: the hero takes ×cover/taken (the card's upgrade/cover) while the nearest enemy is past
##   cover/distance; task 81.3 - a stunned one counts none (a slowed one counts: it strikes);
## - «Дальнобой» (task 81.3): each enemy a drum's shot hit (Guards.is_drum_shot) slowed
##   long_range/slow for long_range/slow_sec (Enemy.slow: none on a boss or an elite);
## - «Конденсатор»: clip/spare charges over the drum's own - a shot with one held is
##   ready again at once; they fill one by one, each the shot's recharge ÷
##   clip/spare_rate (task 67: twice as long at the card's level 1), while the drum
##   is ready («больше залп, темп тот же»);
## - «Пулемётная лента» (the rung, §8яу.15): the strike and Q a roulette of the
##   firing chambers, the overclocked ones in it, never a passive one (draw_chamber,
##   the decree «Рулетка»'s too, §8ям.10, DrumController.draw);
## - «Дублёр» (a chamber): every doubler/every module fired (no misfire) cast
##   again at doubler/scale doubler/delay later;
## - «Рикошет» (a chamber): a module's blow that killed - the nearest other enemy
##   within ricochet/radius struck for ricochet/scale of it, once (its own kill no more).
## Rules §8яу.4а (task 64.5): «Дублёр» and «Рикошет» are passive - never overclocked.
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
	## «Дальнобой»: those a shot hit slowed this share for this long, s (0 - none).
	&"long_range/slow": 0.0,
	&"long_range/slow_sec": 2.0,
	## «Конденсатор»: its spare charges, how fast one fills (a half: twice as long).
	&"clip/spare": 0.0,
	&"clip/spare_rate": 0.5,
	## «Барабанная дробь»: its flag, the recharge's factor a shot (1 none), up to this
	## many in a row, back to none after this long, s.
	&"bolt/on": 0.0,
	BOLT_CUT: 1.0,
	&"bolt/stacks": 3.0,
	&"bolt/reset_sec": 8.0,
	## «Отдача»: its flag, its radius (m) and its push (m/s).
	&"recoil/on": 0.0,
	&"recoil/radius": 2.0,
	&"recoil/speed": 8.0,
	## «Периметр»: its flag, the hero's damage taken factor (1 none), no enemy within this, m.
	&"cover/on": 0.0,
	COVER_TAKEN: 1.0,
	&"cover/distance": 4.0,
	## «Пулемётная лента»: its flag.
	&"belt/on": 0.0,
	## draw_chamber (§8яу.1, the decree «Рулетка» and «Лента»): an overclocked chamber
	## weighs this against each other's 1 (2 - «рулетка на максимум»).
	&"decree/roulette_overclock_weight": 1.0,
	## «Дублёр»: every this many modules fired (misfires not),
	## at this share, this late.
	&"doubler/every": 4.0,
	&"doubler/scale": 0.5,
	&"doubler/delay": 0.5,
	## «Рикошет»: the nearest to the one killed within this (as the chain's jump), at this share.
	&"ricochet/radius": 5.0,
	&"ricochet/scale": 0.5,
}
## The drum widget's «×2» finds it (SpareMark).
const GROUP := &"shooter_effects"
const SOURCE_BOLT := &"shooter_bolt"
const SOURCE_COVER := &"shooter_cover"
const DOUBLER := &"doubler"
const RICOCHET := &"ricochet"
## The ricochet's blow: no module's (no «Накал Корчатова» on it, no ricochet of it).
const RICOCHET_TAG := &"ricochet"
## The modules' metres «Дальнобой» lengthens: reaches, ranges, radii, widths (no angle).
const REACH_KEYS: Dictionary[StringName, bool] = {
	&"mod/synth_radius": true, &"mod/synth_pull_radius": true, &"mod/canister_radius": true,
	&"mod/ram_distance": true, &"mod/ram_width": true, &"mod/uppercut_range": true,
	&"mod/throw_reach": true, &"module/wave/radius": true, &"module/chain/first_range": true,
	&"module/chain/jump_range": true, &"module/lunge/lane": true, &"module/lunge/width": true,
	&"module/lunge/splash_radius": true, &"module/stun/range": true, &"module/arson/length": true,
	&"module/arson/width": true,
	# §8яу.32 (task 50): «Гиперболоид»'s beam and «Гарпун»'s hook and its splash.
	&"module/rail/length": true, &"module/rail/width": true, &"module/harpoon/reach": true,
	&"module/harpoon/width": true, &"module/harpoon/splash_radius": true,
}
## The flags read this often in the fight (the cards change between rooms).
const FLAGS_SEC := 0.25
const COVER_SEC := 0.1
const RICOCHET_SEC := 0.15

## The blows «Накал Корчатова» strengthens: the modules' and the trophies' ids.
static var _module_tags: Dictionary = {}

var _controller: DrumController
var _effects: ModuleEffects
var _player: Node3D
var _flags_left := 0.0
var _bolt_on := false
var _recoil_on := false
var _cover_on := false
var _belt_on := false
var _spare_most := 0
var _bolt_stacks := 0
var _bolt_idle := 0.0
var _spare := 0
var _spare_left := 0.0
var _spare_total := 0.0
var _covered := false
var _cover_left := 0.0
var _fired_modules := 0
var _repeats: Array[Dictionary] = []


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
	if _module_tags.is_empty():
		for row: Dictionary in ModuleDb.ROWS + ModuleDb.PRESET_ROWS + ModuleDb.TROPHY_ROWS:
			_module_tags[row["id"]] = true
	return _module_tags.has(tag)


## «Дальнобой»: a module's knob `key` in metres times module/reach_scale; any other 1.
static func reach_of(key: StringName) -> float:
	return maxf(tuned(REACH_KEY), 0.0) if REACH_KEYS.has(key) else 1.0


func setup(controller: DrumController, effects: ModuleEffects, player: Node3D) -> void:
	_controller = controller
	_effects = effects
	_player = player
	add_to_group(GROUP)
	if controller != null:
		controller.started.connect(_on_started)
		controller.module_cast.connect(_on_module_cast)
	Events.drum_fired.connect(_on_drum_fired)
	Events.enemy_died.connect(_on_enemy_died)
	Events.enemy_hit.connect(_on_enemy_hit)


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


## The spare charges the drum holds now (the HUD's, the tests').
func spare() -> int:
	return _spare


func bolt_stacks() -> int:
	return _bolt_stacks


func is_covered() -> bool:
	return _covered


## The cards' flags and the belt's draw (the decree's end takes its draw: put back).
func _read_flags() -> void:
	_flags_left = FLAGS_SEC
	_bolt_on = tuned(&"bolt/on") >= 0.5
	_recoil_on = tuned(&"recoil/on") >= 0.5
	_cover_on = tuned(&"cover/on") >= 0.5
	_belt_on = tuned(&"belt/on") >= 0.5
	var most := maxi(roundi(tuned(&"clip/spare")), 0)
	if most > _spare_most:
		_spare += most - _spare_most
	_spare_most = most
	_spare = mini(_spare, _spare_most)
	if not _bolt_on and _bolt_stacks > 0:
		_set_bolt(0)
	if _belt_on and is_instance_valid(_controller) and not _controller.draw.is_valid():
		_controller.draw = draw_chamber


## The chamber of a shot under «Лента» or the decree «Рулетка» (§8ям.10): a firing one
## (an active module: no empty one, no passive one - 38.2), an overclocked one weighing
## decree/roulette_overclock_weight; when there is none, the chamber the shot in turn
## fires (as with no roulette: the hammer's, past the skipped ones).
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


func _on_drum_fired(result: Dictionary) -> void:
	var outcome := StringName(result.get("outcome", &""))
	if not [Drum.OUT_MODULE, Drum.OUT_MISFIRE].has(outcome):
		return
	_read_flags()
	if _bolt_on:
		_set_bolt(mini(_bolt_stacks + 1, maxi(roundi(tuned(&"bolt/stacks")), 0)))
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
		Tuning.add_modifier(SOURCE_BOLT, &"drum/cooldown", Tuning.Op.MUL, pow(tuned(BOLT_CUT), stacks))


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


## «Отдача»: all within recoil/radius of the hero pushed away at recoil/speed.
func _recoil() -> void:
	if not is_instance_valid(_effects) or not is_instance_valid(_player):
		return
	var from := _flat(_player.global_position)
	var radius := tuned(&"recoil/radius")
	for enemy in _effects.targets():
		var away := _flat(enemy.global_position) - from
		if away.length() > radius or not enemy.has_method(&"apply_knockback"):
			continue
		var way := away.normalized() if away.length() > 0.05 else Vector3.FORWARD
		enemy.call(&"apply_knockback", way * tuned(&"recoil/speed"))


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


## «Дальнобой» (task 81.3): a drum's shot hit `enemy` - slowed.
func _on_enemy_hit(enemy: Node3D, hit: HitInfo) -> void:
	var share := tuned(&"long_range/slow")
	if share <= 0.0 or hit == null or not enemy is Enemy or not Guards.is_drum_shot(hit):
		return
	(enemy as Enemy).slow(tuned(&"long_range/slow_sec"), 1.0 - clampf(share, 0.0, 1.0))


func _set_cover(on: bool) -> void:
	if on == _covered:
		return
	_covered = on
	Tuning.remove_modifiers(SOURCE_COVER)
	if on:
		Tuning.add_modifier(SOURCE_COVER, &"player/damage_taken_scale", Tuning.Op.MUL, maxf(tuned(COVER_TAKEN), 0.0))


func _holds(id: StringName) -> bool:
	return is_instance_valid(_controller) and _controller.rewards() and _controller.drum.module_ids().has(id)


## «Дублёр»: a module fired (DrumController.module_cast: no misfire).
func _on_module_cast(id: StringName) -> void:
	if not _holds(DOUBLER):
		return
	_fired_modules += 1
	if _fired_modules % maxi(roundi(tuned(&"doubler/every")), 1) == 0:
		_repeats.append({"id": id, "left": tuned(&"doubler/delay")})


func _tick_repeats(delta: float) -> void:
	for repeat: Dictionary in _repeats.duplicate():
		repeat["left"] = float(repeat["left"]) - delta
		if float(repeat["left"]) > 0.0:
			continue
		_repeats.erase(repeat)
		if is_instance_valid(_effects):
			var before := _effects.next_scale
			_effects.next_scale = maxf(tuned(&"doubler/scale"), 0.0)
			_effects.cast(repeat["id"])
			Events.module_echoed.emit(repeat["id"])  # Task 47.7b, No. 41.
			_effects.next_scale = before


## «Рикошет»: a module's blow killed `enemy` - its neighbour struck after the frame.
func _on_enemy_died(enemy: Node3D, hit: HitInfo) -> void:
	if hit == null or hit.kind != HitInfo.KIND_DRUM or hit.tag == RICOCHET_TAG or not _holds(RICOCHET):
		return
	if not is_instance_valid(_player) or hit.source != _player or not is_module_tag(hit.tag):
		return
	if not is_instance_valid(enemy) or not is_instance_valid(_effects):
		return
	var next := _nearest(enemy)
	if next != null:
		_ricochet.call_deferred(_flat(enemy.global_position), next, hit.amount * maxf(tuned(&"ricochet/scale"), 0.0))
		Events.module_echoed.emit(hit.tag)  # Task 47.7b, No. 41.


func _nearest(dead: Node3D) -> Node3D:
	var from := _flat(dead.global_position)
	var best := tuned(&"ricochet/radius")
	var out: Node3D = null
	for other in _effects.targets():
		if other == dead:
			continue
		var distance := _flat(other.global_position).distance_to(from)
		if distance <= best:
			best = distance
			out = other
	return out


func _ricochet(from: Vector3, enemy: Node3D, amount: float) -> void:
	if not is_instance_valid(enemy) or not is_instance_valid(_player):
		return
	var hurtbox := enemy.get_node_or_null(^"Hurtbox") as Hurtbox
	if hurtbox == null:
		return
	var to := _flat(enemy.global_position)
	if is_instance_valid(_effects):
		ChamberFx.discharge(_effects, from, to, RICOCHET_SEC, ModuleEffects.BOLT_HEIGHT)
	var way := (to - from).normalized() if to.distance_to(from) > 0.05 else Vector3.FORWARD
	hurtbox.take_hit(HitInfo.make(amount, HitInfo.KIND_DRUM, _player, way, 0.0, RICOCHET_TAG))


static func _flat(point: Vector3) -> Vector3:
	return Vector3(point.x, 0.0, point.z)
