## The passive augments of task 8 (rules §8б.11-12; names and lines in
## ModuleDb.PASSIVE_ROWS): each works while a chamber of the rewards' drum holds
## it (has()). Numbers are knobs `aug/<id>/...`. Bound by Stage.add_drum to the
## drum, its effects and the hero, like ModuleEffects; time moves through
## advance(), which _physics_process calls, so it stands while the tree is paused.
##
## - «Кинетик»: a wave where a dash starts (ModuleEffects.wave_at);
## - «Сопло Кораблева»: for a while after a dash the hero runs and punches
##   faster (Tuning modifiers; a new dash restarts the time, not adds);
## - «Эффект Неверова» (§8яу.19): after an overclocked chamber's shot the next
##   fists' swings hurt twice, no time limit; not more often than
##   `aug/neverov_break/cooldown`;
## - «Пятилетка» (task 81.3, remade - its fists' stacks gone; design «Общие механики»):
##   an enemy the hero sent into a wall or into another enemy (Events.wall_slammed, his
##   push) cuts the drum's recharge `aug/five_year/cut` s, no more than
##   `aug/five_year/most` s for one deed of his (a punch, the strong strike, a dash, a
##   shot of the drum begin a new one);
## - «Заслон» (task 67.2, remade: it was taken by nobody): a click of the drum's wheel
##   (DrumController.wheel_clicked; with `drum/wheel` 0 every shot of F) arms the
##   screen (Player.set_screen) for `aug/screen/hits` blows taken whole; from level 2
##   the striker is thrown off `aug/screen/push` m/s (into a wall - a blow on it);
## - «Чапаев» (§8б.12: from the pushes there are - the third punch, the strike
##   out of a dash, the modules): an enemy the hero sent flying faster than
##   `aug/chapaev/min_speed` knocks down whom it runs into, as a thrown one
##   does (§2.10), each once a flight; the brute is hurt, not knocked down;
## - «Утилизатор»: an enemy the hero sent into the room's danger (the shaft,
##   a hatch, the pit, the gallery's edge, the panel, the pipe, the barrel)
##   dies there - the hero is healed;
## - «Встречный» (task 67.2, remade: «в последний момент» nobody saw): a dash that
##   passes by an enemy in its windup (its red mark on the floor, winding()) within
##   `aug/counter/pass` of its body stuns it `aug/counter/stun` s, once a dash (task
##   81.3: level 2 1.5 s and 1.5 m, its crit gone to «Уклон»); level 3 stuns all within
##   `aug/counter/radius` of where he passed it;
## - «Колючка» (§8яо.3; task 67.2: Тяжеловес's wall): a blow on the hero from close by -
##   its striker takes `thorns/share` of it back (no projectiles, no beams) and is
##   thrown off `thorns/push` m/s (16 at level 3: into a wall, a blow on it); three
##   teal thorns shoot from the hero through it (task 38.3, drum/thorns_look.gd).
## Their numbers grow with their level (drum/module_levels.gd, task 67.3б).
## Rules §8яу.4а (task 64.5, the author): a passive one is never overclocked - its
## numbers are its own (task 50's ×overclock/passive gone).
class_name Augments
extends Node

const TUNING: Dictionary[StringName, float] = {
	&"aug/kinetic/radius": 2.5,
	&"aug/kinetic/damage": 10.0,
	&"aug/kinetic/push": 10.0,
	&"aug/nozzle/sec": 2.0,
	## Task 67.3б: level 1 (levels.csv; was 0.3 - level 2 now).
	&"aug/nozzle/boost": 0.2,
	&"aug/neverov_break/blows": 3.0,
	&"aug/neverov_break/scale": 2.0,
	## §8яу.19 (the critic's): armed not more often than this, s.
	&"aug/neverov_break/cooldown": 15.0,
	## Task 81.3: a slam's seconds off the drum's recharge (0.5 / 0.75 / 1 by level) ...
	&"aug/five_year/cut": 0.5,
	## ... and the most of them one deed of the hero's gives.
	&"aug/five_year/most": 1.5,
	&"aug/chapaev/min_speed": 6.0,
	&"aug/chapaev/damage": 20.0,  # Task 67.3б: level 1 (was 25 - level 2 now).
	&"aug/chapaev/push": 8.0,
	&"aug/chapaev/down": 1.0,
	&"aug/utilizer/heal": 5.0,
	## Task 67 (levels.csv, «10 и +1 лома»): level 3 - each such kill also this scrap
	## (RunDirector's fight part pays it: the run's scrap is the director's).
	&"aug/utilizer/scrap": 0.0,
	## Task 67.2 (levels.csv): level 1's numbers; levels 2-3 in module_levels.gd.
	&"aug/counter/stun": 1.0,
	## Task 81.3: the dash passes an enemy within this of its body, m (1; 1.5 from level 2).
	&"aug/counter/pass": 1.0,
	## Level 3: all within this of the pass stunned too (0 - only the one passed).
	&"aug/counter/radius": 0.0,
	&"aug/screen/hits": 1.0,
	&"aug/screen/push": 0.0,
	# Rules §8яо.3 (task 34.3): «Колючка»'s share of a blow from close by, back;
	# task 67.2: its striker thrown off this fast.
	&"thorns/share": 0.3,
	&"thorns/push": 8.0,
	# Rules §8яу.19 (task 50): «Инжектор» - the prick's floor rise this (the ampoule's
	# own psychosis/ampoule_floor 5), no 0.5 s of the hero's prick; «Обратная связь» -
	# a phantom the hero killed, this much psychosis.
	&"aug/vent/floor": 3.0,
	&"aug/whisper/psychosis": 3.0,
	## Task 67.3б, level 3 (0 below): «Инжектор»'s prick heals; «Обратная связь»'s
	## phantom killed bursts this much in WHISPER_RADIUS.
	&"aug/vent/heal": 0.0,
	&"aug/whisper/burst": 0.0,
}

## «Колючка»: a blow counts from a striker this far beyond its body.
const COUNTER_REACH := 3.0
## «Обратная связь» level 3: its phantom's burst this wide.
const WHISPER_RADIUS := 2.0
## Hits of projectiles and zones on the floor: not a blow from close by.
const RANGED_TAGS: Array[StringName] = [
	Rivet.TAG, BossKnife.KNIFE_TAG, BossKeysThrow.TAG, FireBottle.BOTTLE_TAG,
	FirePuddle.FIRE_TAG, BossChunk.TAG, Boss.BOIL_PUDDLE_TAG, Boss.WET_TAG, Enemy.WALL_TAG,
]
## §8яо.3: the beams and the rest at a distance «Колючка» never answers.
const BEAM_TAGS: Array[StringName] = [Welder.BEAM_TAG, RoofBeam.TAG, BrigadeBillet.TAG, BrigadeChain.TAG, CopyPool.TAG]
const THORNS := &"thorns"
const VENT := &"vent"
const WHISPER := &"whisper"
const VENT_SOURCE := &"aug_vent"
## §8яо.3 (task 38.3): the sign of its answer, laid under the hero's effects.
const THORNS_LOOK := preload("res://drum/thorns_look.gd")
const DASH_BLAST := preload("res://art/dash_blast_look.gd")
const BURSTS := preload("res://art/burst_looks.gd")

const KINETIC := &"kinetic"
const NOZZLE := &"nozzle"
const NEVEROV_BREAK := &"neverov_break"
const FIVE_YEAR := &"five_year"
const SCREEN := &"screen"
const CHAPAEV := &"chapaev"
const UTILIZER := &"utilizer"
const COUNTER := &"counter"

## Sources of the Tuning modifiers each puts on.
const NOZZLE_SOURCE := &"aug_nozzle"
const BREAK_SOURCE := &"aug_neverov_break"
const FISTS_DAMAGE := &"fists/damage_scale"
const OVERCLOCK := preload("res://drum/overclock.gd")
## Task 67.3б: the augments' levels (their table, the raise, the ceiling).
const LEVELS := preload("res://drum/module_levels.gd")
## The cards' style marks (a model: the run's Styles reads them too).
const MARKS := preload("res://run/card_marks.gd")

var _controller: DrumController
var _effects: ModuleEffects
var _player: Hero
var _fists: Fists
var _nozzle_left: float = 0.0
var _break_left: int = 0
## §8яу.19: the break's pause before it may arm again, s.
var _break_wait: float = 0.0
## «Пятилетка»: the seconds this deed of the hero's may still cut.
var _five_year_left: float = 0.0
## «Чапаев»: instance id of an enemy in flight -> the ids it has knocked down.
var _flights: Dictionary[int, Dictionary] = {}
var _thorns_look: THORNS_LOOK
## «Колючка» in the drum at the last look (its sign warm as the drum takes it).
var _thorns_held := false
## «Заслон»: blows it still takes whole after the one now armed.
var _screen_left: int = 0
## «Встречный»: a dash on now; the enemies it has stunned (instance ids).
var _dashing := false
var _passed: Dictionary[int, bool] = {}


func _ready() -> void:
	for key: StringName in TUNING:
		tune(key)


func _exit_tree() -> void:
	_clear()


func _physics_process(delta: float) -> void:
	advance(delta)


## Whose augments these are: the drum, its effects (the wave) and the hero.
func setup(controller: DrumController, effects: ModuleEffects, player: Node3D) -> void:
	_controller = controller
	_effects = effects
	_player = player as Hero
	var levels := LEVELS.new()
	add_child(levels)
	levels.setup(controller, effects, player)
	_fists = player.get_node_or_null(^"WeaponMount/Fists") as Fists if player != null else null
	if controller != null:
		controller.started.connect(_on_run_started)
		controller.wheel_clicked.connect(_on_wheel_clicked)
		controller.injected.connect(_on_injected)
	if _fists != null:
		_fists.swing_resolved.connect(_on_swing_resolved)
	Events.player_hit.connect(_on_hero_hit)
	Events.player_dashed.connect(_on_dashed)
	Events.player_dash_ended.connect(_on_dash_ended)
	Events.hit_blocked.connect(_on_hit_blocked)
	Events.drum_fired.connect(_on_drum_fired)
	Events.enemy_died.connect(_on_enemy_died)
	# «Пятилетка» (task 81.3): his deeds and the slams they make.
	Events.wall_slammed.connect(_on_wall_slammed)
	Events.player_swung.connect(_new_deed)
	Events.strike_struck.connect(func(_charged: bool) -> void: _new_deed())
	_thorns_look = THORNS_LOOK.lay(effects if effects != null else self)
	Events.tier_room_started.connect(_on_room_for_thorns)
	Events.drum_changed.connect(_warm_thorns)
	Events.drum_changed.connect(_refresh_vent)


## The three augments of a choice (rules §8б.8): different, none the drum
## holds; at least one active (ModuleDb.augment_actives) and one passive while
## there are such. Fewer when the pools run dry. Drawn from `rng`.
## `active_pool`: the active ones a run may draw (rules §8л.10, fixed at the
## shelter's door: RunDirector.run_augment_pool); empty - all of them.
## Rules §8яс.5: `leading` (Styles.leading) - one of it first, of those the drum
## may take, while there is one; &"" draws as before §8яс, roll for roll.
## Rules §8яу.5 (task 50): each card overclocked with `overclock_chance`
## (Overclock.roll; none drawn at 0), the ids so appended to `overclocked`.
## §8яу.19: «Эффект Неверова» only when the drum holds an overclocked chamber
## («Синтез» is one) or this choice gives one - a card of it overclocked or
## «Синтез»; else another passive in its place.
## §8яс.18 (task 63.2): `only` (Styles.modules_only) - a run of one style: none of
## another style drawn; &"" all (Variant: QA's qa_offer.gd fills a parameter it
## does not name with 0 - read as all).
## Task 67.3б: with `raises` one the drum holds below its ceiling (ModuleLevels.can_raise)
## is drawn too, as «ур. N+1» (an active one whatever the run's pool: «Импульс» is the
## drum's from the start); never drawn overclocked - the overclock is its own axis.
## The storekeeper's exchange draws none (a new one for the old).
static func draw_offer(drum: Drum, rng: RandomNumberGenerator, count: int = 3, active_pool: Array[StringName] = [], leading: StringName = &"", slots: int = 1, overclock_chance: float = 0.0, overclocked: Array[StringName] = [], only: Variant = &"", raises: bool = true) -> Array[StringName]:
	var held := drum.module_ids()
	var opens := held.any(func(id: StringName) -> bool: return drum.is_overclocked(id))
	var style: StringName = only if only is StringName else &""
	var fits := func(id: StringName) -> bool: return style == &"" or MARKS.style_of(id) in [&"", style]
	var up := func(id: StringName) -> bool: return raises and held.has(id) and LEVELS.can_raise(drum, id)
	var actives: Array[StringName] = []
	var drawn_from: Array[StringName] = active_pool if not active_pool.is_empty() else ModuleDb.augment_actives()
	for id in drawn_from:
		if not held.has(id) and fits.call(id):
			actives.append(id)
	var passives: Array[StringName] = []
	for id in ModuleDb.passive_ids():
		if not held.has(id) and (id != NEVEROV_BREAK or opens or overclock_chance > 0.0) and fits.call(id):
			passives.append(id)
	# Task 67.3б: the held ones' next levels - the guaranteed active and passive places
	# go to new ones while there are (the drum fills), the rest to any.
	var ups: Array[StringName] = []
	for id in ModuleDb.augment_actives() + ModuleDb.passive_ids():
		if up.call(id) and fits.call(id) and not ups.has(id):
			ups.append(id)
	var out: Array[StringName] = []
	var both: Array[StringName] = []
	both.append_array(actives)
	both.append_array(passives)
	both.append_array(ups)
	# Step 2 (§8яс, «Заявка»): `slots` places of the leading style.
	for slot in mini(slots, count):
		var lead := MARKS.draw_one(both, leading, rng, MARKS.style_of)
		if lead != &"":
			actives.erase(lead)
			passives.erase(lead)
			ups.erase(lead)
			out.append(lead)
	for passive in [false, true]:
		var pool: Array[StringName] = passives if passive else actives
		var kind := ups.filter(func(id: StringName) -> bool: return ModuleDb.is_passive(id) == passive)
		var from: Array = pool if not pool.is_empty() else kind
		if out.size() < count and not from.is_empty():
			var picked: StringName = from[rng.randi_range(0, from.size() - 1)]
			pool.erase(picked)
			ups.erase(picked)
			out.append(picked)
	var rest: Array[StringName] = []
	rest.append_array(actives)
	rest.append_array(passives)
	rest.append_array(ups)
	while out.size() < count and not rest.is_empty():
		out.append(rest.pop_at(rng.randi_range(0, rest.size() - 1)))
	# The order of the cards: not always the active one first.
	for index in range(out.size() - 1, 0, -1):
		var other := rng.randi_range(0, index)
		var keep := out[index]
		out[index] = out[other]
		out[other] = keep
	var rolled := OVERCLOCK.roll(out, overclock_chance, rng) if overclock_chance > 0.0 else ([] as Array[StringName])
	for id in held:
		rolled.erase(id)
	var gives := not rolled.is_empty() or out.any(func(id: StringName) -> bool: return ModuleDb.always_overclocked(id))
	if out.has(NEVEROV_BREAK) and not opens and not gives:
		var spare := rest.filter(func(id: StringName) -> bool: return ModuleDb.is_passive(id) and id != NEVEROV_BREAK)
		var at := out.find(NEVEROV_BREAK)
		if spare.is_empty():
			out.remove_at(at)
		else:
			out[at] = StringName(spare[rng.randi_range(0, spare.size() - 1)])
	overclocked.append_array(rolled)
	return out


## True while the rewards' drum holds the augment `id`.
func has(id: StringName) -> bool:
	return is_instance_valid(_controller) and _controller.rewards() and _controller.drum.module_ids().has(id)


## Moves the times of the nozzle; the flights of «Чапаев».
func advance(delta: float) -> void:
	if delta <= 0.0:
		return
	_break_wait = maxf(_break_wait - delta, 0.0)
	_fly()
	_pass_by()
	if _nozzle_left > 0.0:
		_nozzle_left = maxf(_nozzle_left - delta, 0.0)
		if _nozzle_left <= 0.0:
			Tuning.remove_modifiers(NOZZLE_SOURCE)


## Swings of Neverov's break left with double damage.
func break_left() -> int:
	return _break_left


func tune(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


func _clear() -> void:
	_flights.clear()
	_nozzle_left = 0.0
	_break_left = 0
	_break_wait = 0.0
	_five_year_left = 0.0
	_screen_left = 0
	_dashing = false
	_passed.clear()
	Tuning.remove_modifiers(NOZZLE_SOURCE)
	Tuning.remove_modifiers(BREAK_SOURCE)
	Tuning.remove_modifiers(VENT_SOURCE)


func _on_run_started() -> void:
	_clear()
	if is_instance_valid(_player):
		_player.set_screen(false)
	_refresh_vent()


## «Инжектор» (§8яу.19): while the drum holds it, the prick does not stop the hero and
## raises the floor by aug/vent/floor.
func _refresh_vent() -> void:
	Tuning.remove_modifiers(VENT_SOURCE)
	if not has(VENT):
		return
	Tuning.add_modifier(VENT_SOURCE, &"psychosis/ampoule_sec", Tuning.Op.SET, 0.0)
	var cut := tune(&"aug/vent/floor") - PsychosisLoop.TUNING[&"psychosis/ampoule_floor"]
	Tuning.add_modifier(VENT_SOURCE, &"psychosis/ampoule_floor", Tuning.Op.ADD, cut)


## «Заслон» (task 67.2): the wheel's click arms it (not the hammer settled off a
## chamber it never stops on).
func _on_wheel_clicked(click: Dictionary) -> void:
	if not bool(click.get("settled", false)):
		_arm_screen()


## «Заслон»: armed while the drum holds it - `aug/screen/hits` blows taken whole.
func _arm_screen() -> void:
	if not has(SCREEN) or not is_instance_valid(_player):
		return
	_screen_left = maxi(roundi(tune(&"aug/screen/hits")), 1) - 1
	_player.set_screen(true)


## A blow the screen took: from level 2 its striker thrown off; armed again while
## it has blows left (after Player has spent this one).
func _on_hit_blocked(hit: HitInfo, by: StringName) -> void:
	if by != &"screen" or hit == null:
		return
	LEVELS.push_away(hit.source as Enemy, _player, tune(&"aug/screen/push"))
	if _screen_left > 0 and has(SCREEN):
		_screen_left -= 1
		_rearm_screen.call_deferred()


func _rearm_screen() -> void:
	if is_instance_valid(_player):
		_player.set_screen(true)


## «Инжектор» level 3: the prick heals `aug/vent/heal`.
func _on_injected(_seconds: float) -> void:
	var heal := tune(&"aug/vent/heal")
	if not has(VENT) or heal <= 0.0 or not is_instance_valid(_player):
		return
	var health := _player.get_node_or_null(^"Health") as Health
	if health != null and not health.is_dead():
		health.heal(heal)


func _on_dashed() -> void:
	_dashing = true
	_passed.clear()
	_new_deed()
	if not is_instance_valid(_player):
		return
	if has(KINETIC) and is_instance_valid(_effects):
		var at := Vector3(_player.global_position.x, 0.0, _player.global_position.z)
		var radius := tune(&"aug/kinetic/radius")
		_effects.wave_at(at, radius, tune(&"aug/kinetic/damage"), tune(&"aug/kinetic/push"), KINETIC)
		DASH_BLAST.kinetic(_effects, at, radius)  # Task 70.4: the air slapped out, no flat ring.
		Events.sfx.emit(&"kinetic_wave", Vector3.INF)  # Task 47.7b, No. 33.
	if has(NOZZLE):
		# A new dash restarts the time; the boost is put on once.
		if _nozzle_left <= 0.0:
			var faster := 1.0 + maxf(tune(&"aug/nozzle/boost"), 0.0)
			Tuning.add_modifier(NOZZLE_SOURCE, &"player/speed", Tuning.Op.MUL, faster)
			Tuning.add_modifier(NOZZLE_SOURCE, &"fists/interval", Tuning.Op.MUL, 1.0 / faster)
			Tuning.add_modifier(NOZZLE_SOURCE, &"fists/finisher_recovery", Tuning.Op.MUL, 1.0 / faster)
			Events.sfx.emit(&"nozzle_boost", Vector3.INF)  # Task 47.7b, No. 34.
		_nozzle_left = tune(&"aug/nozzle/sec")


## «Эффект Неверова» (§8яу.19): an overclocked chamber's shot (a module's, not a
## passive's misfire) arms it - not within `aug/neverov_break/cooldown` of the last.
func _on_drum_fired(result: Dictionary) -> void:
	_new_deed()
	# «Заслон» (task 67.2) with no wheel: every shot of F arms it.
	if result.get("via", &"") == DrumController.VIA_F and not DrumController.WHEEL.is_on():
		_arm_screen()
	if result.get("outcome", &"") != Drum.OUT_MODULE or not bool(result.get("overclocked", false)):
		return
	if not has(NEVEROV_BREAK) or _break_wait > 0.0:
		return
	_break_wait = maxf(tune(&"aug/neverov_break/cooldown"), 0.0)
	_break_left = roundi(tune(&"aug/neverov_break/blows"))
	Tuning.remove_modifiers(BREAK_SOURCE)
	if _break_left > 0:
		var bonus := tune(&"aug/neverov_break/scale") - 1.0
		Tuning.add_modifier(BREAK_SOURCE, FISTS_DAMAGE, Tuning.Op.MUL, 1.0 + bonus)
		Events.sfx.emit(&"neverov_armed", Vector3.INF)  # Task 47.7b, No. 37.


## A swing of the fists (a punch or the strike out of a dash) has landed: its
## damage was taken already, so the break counts it after.
func _on_swing_resolved(_hits: int, _kills: int) -> void:
	if _break_left <= 0:
		return
	_break_left -= 1
	if _break_left <= 0:
		Tuning.remove_modifiers(BREAK_SOURCE)


## «Чапаев»: each enemy the hero sent flying fast knocks down the ones it touches.
func _fly() -> void:
	if not has(CHAPAEV) or not is_instance_valid(_player):
		_flights.clear()
		return
	var min_speed := tune(&"aug/chapaev/min_speed")
	var enemies := get_tree().get_nodes_in_group(Groups.ENEMIES)
	for node in enemies:
		var flyer := node as Enemy
		if flyer == null:
			continue
		var id := flyer.get_instance_id()
		var speed := flyer.knockback_velocity().length()
		if flyer.health == null or flyer.health.is_dead() \
				or speed < min_speed or flyer.pushed_by() != _player:
			_flights.erase(id)
			continue
		if not _flights.has(id):
			_flights[id] = {}
		var struck: Dictionary = _flights[id]
		var direction := flyer.knockback_velocity().normalized()
		for other_node in enemies:
			var other := other_node as Enemy
			if other == null or other == flyer or struck.has(other.get_instance_id()):
				continue
			if other.health == null or other.health.is_dead():
				continue
			var gap := Vector2(other.global_position.x - flyer.global_position.x, other.global_position.z - flyer.global_position.z).length()
			if gap > flyer.body_radius + other.body_radius + Enemy.THROW_HIT_MARGIN:
				continue
			struck[other.get_instance_id()] = true
			other.hurtbox.take_hit(PlayerDamage.hit(tune(&"aug/chapaev/damage"), HitInfo.KIND_THROW, _player, direction, tune(&"aug/chapaev/push"), CHAPAEV))
			Events.sfx.emit(&"chapaev_hit", other.global_position)  # Task 47.7b, No. 35.
			if not other.stops_thrown() and not other.health.is_dead():
				other.stun(tune(&"aug/chapaev/down"))


## «Утилизатор»: the room's danger took an enemy the hero sent there.
func _on_enemy_died(enemy: Node3D, hit: HitInfo) -> void:
	# «Обратная связь» (§8яу.19): a phantom the hero killed - its psychosis.
	if has(WHISPER) and hit != null and hit.source == _player and is_instance_valid(enemy) and Phantom.is_phantom(enemy):
		_controller.add_psychosis(tune(&"aug/whisper/psychosis"))
		# Level 3: the phantom bursts as it goes.
		if tune(&"aug/whisper/burst") > 0.0 and is_instance_valid(_effects):
			var at := Vector3(enemy.global_position.x, 0.0, enemy.global_position.z)
			_effects.wave_at(at, WHISPER_RADIUS, tune(&"aug/whisper/burst"), 0.0, WHISPER)
			BURSTS.whisper(_effects, at, WHISPER_RADIUS)  # Task 71: white static, no flat ring.
	if not has(UTILIZER) or not is_instance_valid(_player) or not utilizer_kill(hit, _player):
		return
	var health := _player.get_node_or_null(^"Health") as Health
	if health != null:
		health.heal(tune(&"aug/utilizer/heal"))
		Events.sfx.emit(&"hero_heal", Vector3.INF)  # Task 47.7b, No. 36.


## «Утилизатор»'s kill (§8б.11): the room's danger - a shaft, a pit, a hazard - took
## an enemy `hero` sent there by his blow, throw or a drum's shot.
static func utilizer_kill(hit: HitInfo, hero: Node) -> bool:
	if hit == null or hero == null or hit.source != hero:
		return false
	if hit.tag != Enemy.SHAFT_TAG and not EnvTarget.is_env_tag(hit.tag):
		return false
	return [HitInfo.KIND_MELEE, HitInfo.KIND_THROW, HitInfo.KIND_DRUM].has(hit.kind)


func _on_dash_ended() -> void:
	_dashing = false


## «Встречный» (task 67.2): through a dash each enemy in its windup he passes within
## `aug/counter/pass` of its body - stunned, once a dash; level 3 all round the place too.
func _pass_by() -> void:
	if not _dashing or not has(COUNTER) or not is_instance_valid(_player) or not is_inside_tree():
		return
	for node in get_tree().get_nodes_in_group(Groups.ENEMIES):
		var enemy := node as Enemy
		if enemy == null or _passed.has(enemy.get_instance_id()) or enemy.health == null or enemy.health.is_dead():
			continue
		if _flat_gap(enemy, _player.global_position) > enemy.body_radius + tune(&"aug/counter/pass") or not winding(enemy):
			continue
		_passed[enemy.get_instance_id()] = true
		_counter(enemy)


func _counter(enemy: Enemy) -> void:
	var seconds := tune(&"aug/counter/stun")
	var stunned: Array[Enemy] = [enemy]
	var radius := tune(&"aug/counter/radius")
	if radius > 0.0:
		for node in get_tree().get_nodes_in_group(Groups.ENEMIES):
			var other := node as Enemy
			if other != null and other != enemy and other.health != null and not other.health.is_dead() and _flat_gap(other, enemy.global_position) <= radius + other.body_radius:
				stunned.append(other)
	for each in stunned:
		_passed[each.get_instance_id()] = true
		if not HouseGuard.against(each, &"stun"):
			each.stun(seconds)
	Events.sfx.emit(&"counter_stun", Vector3.INF)  # Task 47.7b, No. 38.


static func _flat_gap(enemy: Node3D, at: Vector3) -> float:
	return Vector2(enemy.global_position.x - at.x, enemy.global_position.z - at.z).length()


## Task 67.2: `enemy` is in the windup of a blow - its red mark on the floor (a
## Telegraph of its shown), or its own say (is_winding_up, windup_left, is_charging).
static func winding(enemy: Node) -> bool:
	if enemy == null:
		return false
	if _says_windup(enemy):
		return true
	for child in enemy.get_children():
		if child is Telegraph and (child as Telegraph).visible:
			return true
	return false


## The enemies that say their windup themselves: the shooters, the fused, the inspector
## (is_winding_up), the boss and the creeps (windup_left), the brutes (is_charging).
static func _says_windup(enemy: Node) -> bool:
	if enemy is Shooter:
		return (enemy as Shooter).is_winding_up() or (enemy as Shooter).windup_left() > 0.0
	if enemy is Fused:
		return (enemy as Fused).is_winding_up() or (enemy as Fused).windup_left() > 0.0
	if enemy is Inspector:
		return (enemy as Inspector).is_winding_up()
	if enemy is Boss:
		return (enemy as Boss).windup_left() > 0.0
	if enemy is Creep:
		return (enemy as Creep).windup_left() > 0.0
	if enemy is Brute:
		return (enemy as Brute).is_charging()
	return false


## Rules §8яо.3 (task 34.3, «Колючка»): a blow on the hero from close by - its
## striker takes `thorns/share` 20 % of it back (the hero's due after his armour);
## projectiles, beams, the room's things, a glitch and the drum never.
func _on_hero_hit(hit: HitInfo) -> void:
	if not has(THORNS) or hit == null or not is_instance_valid(_player):
		return
	var striker := hit.source as Enemy
	if striker == null or striker.hurtbox == null or striker.health == null or striker.health.is_dead():
		return
	if RANGED_TAGS.has(hit.tag) or BEAM_TAGS.has(hit.tag) or EnvTarget.is_env_tag(hit.tag) or hit.kind == HitInfo.KIND_DRUM:
		return
	var gap := Vector2(striker.global_position.x - _player.global_position.x, striker.global_position.z - _player.global_position.z)
	if gap.length() > striker.body_radius + COUNTER_REACH:
		return
	var back := hit.amount * tune(&"thorns/share")
	if back > 0.0:
		# Where it stood and its size: a blow back that kills may take it.
		var at := striker.global_position
		var radius := striker.body_radius
		striker.hurtbox.take_hit(HitInfo.make(back, HitInfo.KIND_AREA, _player, Vector3(gap.x, 0.0, gap.y).normalized(), 0.0, THORNS))
		Events.sfx.emit(&"thorns_hit", at)  # Task 47.7b, No. 40.
		if is_instance_valid(_thorns_look):
			_thorns_look.shoot(_player.global_position, at, radius)
	# Task 67.2: thrown off (into a wall: a blow on it, Тяжеловес's).
	if is_instance_valid(striker):
		LEVELS.push_away(striker, _player, tune(&"thorns/push"))


## §8яо.3 (task 38.3): a room starts - the thorns' sign warm in it while the drum holds «Колючка».
func _on_room_for_thorns(_info: Dictionary) -> void:
	_thorns_held = false
	_warm_thorns.call_deferred()


## The thorns' sign drawn once, clear, as the drum comes to hold «Колючка» (engineering §7);
## §8яу.32: the long-range two's look (reach_fx.gd, once a game) as it holds either.
func _warm_thorns() -> void:
	var held := has(THORNS)
	if held and not _thorns_held and is_instance_valid(_thorns_look) and is_instance_valid(_player):
		_thorns_look.warm(_player)
	_thorns_held = held
	if (has(&"rail") or has(&"harpoon")) and is_instance_valid(_effects) and _effects.is_inside_tree():
		ModuleEffects.REACH_CASTS.RAIL_LOOK.warm(_effects)
	if has(KINETIC) and is_instance_valid(_effects) and _effects.is_inside_tree() and is_instance_valid(_player):
		DASH_BLAST.warm(_effects, _player.global_position)
	if has(WHISPER) and tune(&"aug/whisper/burst") > 0.0 and is_instance_valid(_effects) and _effects.is_inside_tree() and is_instance_valid(_player):
		BURSTS.warm(_effects, _player.global_position)


## «Пятилетка» (task 81.3): a deed of the hero's begins - its seconds anew.
func _new_deed() -> void:
	_five_year_left = maxf(tune(&"aug/five_year/most"), 0.0)


## «Пятилетка»: an enemy he sent into a wall or another enemy - the drum's recharge cut,
## within this deed's seconds.
func _on_wall_slammed(_enemy: Node3D, hit: HitInfo) -> void:
	if not has(FIVE_YEAR) or hit == null or hit.source != _player or _player == null or not is_instance_valid(_controller):
		return
	var seconds := minf(tune(&"aug/five_year/cut"), _five_year_left)
	if seconds <= 0.0:
		return
	var cut := _controller.cut_cooldown(seconds)
	_five_year_left = maxf(_five_year_left - cut, 0.0)
	if cut > 0.0:
		Events.sfx.emit(&"five_year_stack", Vector3.INF)  # Task 47.7b, No. 39: its click.
