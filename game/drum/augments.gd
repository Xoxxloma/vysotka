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
## - «Пятилетка»: each active module's shot adds to the fists' damage for a
##   while, up to a few times; a new shot renews the time of all;
## - «Заслон»: the first hit on the hero in each room is taken whole
##   (Player.set_screen), armed as a run starts and at every door;
## - «Чапаев» (§8б.12: from the pushes there are - the third punch, the strike
##   out of a dash, the modules): an enemy the hero sent flying faster than
##   `aug/chapaev/min_speed` knocks down whom it runs into, as a thrown one
##   does (§2.10), each once a flight; the brute is hurt, not knocked down;
## - «Утилизатор»: an enemy the hero sent into the room's danger (the shaft,
##   a hatch, the pit, the gallery's edge, the panel, the pipe, the barrel)
##   dies there - the hero is healed;
## - «Встречный»: a blow from close by (the brute and the boss too; no
##   projectiles, no zones on the floor) that came during the i-frames of a
##   dash stuns its striker;
## - «Колючка» (§8яо.3): a blow on the hero from close by - its striker takes
##   `thorns/share` 20 % of it back (no projectiles, no beams); three teal thorns
##   shoot from the hero through it (task 38.3, drum/thorns_look.gd).
## Rules §8яу.3 (task 50): an overclocked passive one's number ×overclock/passive
## (boost(): the wave's damage, the boost, the break's bonus, the plan's, the
## knock's damage, the heal, the stun, the thorns' share; «Заслон» takes two blows).
class_name Augments
extends Node

const TUNING: Dictionary[StringName, float] = {
	&"aug/kinetic/radius": 2.5,
	&"aug/kinetic/damage": 10.0,
	&"aug/kinetic/push": 10.0,
	&"aug/nozzle/sec": 2.0,
	&"aug/nozzle/boost": 0.3,
	&"aug/neverov_break/blows": 3.0,
	&"aug/neverov_break/scale": 2.0,
	## §8яу.19 (the critic's): armed not more often than this, s.
	&"aug/neverov_break/cooldown": 15.0,
	&"aug/five_year/bonus": 0.1,
	&"aug/five_year/sec": 4.0,
	&"aug/five_year/max": 3.0,
	&"aug/chapaev/min_speed": 6.0,
	&"aug/chapaev/damage": 25.0,
	&"aug/chapaev/push": 8.0,
	&"aug/chapaev/down": 1.0,
	&"aug/utilizer/heal": 5.0,
	&"aug/counter/stun": 1.5,
	# Rules §8яо.3 (task 34.3): «Колючка»'s share of a blow from close by, back.
	&"thorns/share": 0.2,
	# Rules §8яу.19 (task 50): «Инжектор» - the prick's floor rise this (the ampoule's
	# own psychosis/ampoule_floor 5), no 0.5 s of the hero's prick; «Обратная связь» -
	# a phantom the hero killed, this much psychosis.
	&"aug/vent/floor": 3.0,
	&"aug/whisper/psychosis": 3.0,
}

## «Встречный»: a blow counts from a striker this far beyond its body.
const COUNTER_REACH := 3.0
## Hits of projectiles and zones on the floor: not a blow from close by.
const RANGED_TAGS: Array[StringName] = [
	Rivet.TAG, Rivet.SHIELD_TAG, BossKnife.KNIFE_TAG, BossKeysThrow.TAG, FireBottle.BOTTLE_TAG,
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
const FIVE_YEAR_SOURCE := &"aug_five_year"
const FISTS_DAMAGE := &"fists/damage_scale"
const OVERCLOCK := preload("res://drum/overclock.gd")

var _controller: DrumController
var _effects: ModuleEffects
var _player: Node3D
var _fists: Fists
var _nozzle_left: float = 0.0
var _break_left: int = 0
## §8яу.19: the break's pause before it may arm again, s.
var _break_wait: float = 0.0
## §8яу.3: an overclocked «Заслон»'s blows it takes more in this room.
var _screen_spare: int = 0
var _five_year_left: float = 0.0
var _five_year_stacks: int = 0
## «Чапаев»: instance id of an enemy in flight -> the ids it has knocked down.
var _flights: Dictionary[int, Dictionary] = {}
var _thorns_look: THORNS_LOOK
## «Колючка» in the drum at the last look (its sign warm as the drum takes it).
var _thorns_held := false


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
	_player = player
	_fists = player.get_node_or_null(^"WeaponMount/Fists") as Fists if player != null else null
	if controller != null:
		controller.started.connect(_on_run_started)
		controller.module_cast.connect(_on_module_cast)
	if _fists != null:
		_fists.swing_resolved.connect(_on_swing_resolved)
	var health := player.get_node_or_null(^"Health") as Health if player != null else null
	if health != null:
		health.dodged.connect(_on_dodged)
	Events.player_hit.connect(_on_hero_hit)
	Events.player_dashed.connect(_on_dashed)
	Events.drum_fired.connect(_on_drum_fired)
	Events.screen_changed.connect(_on_screen_changed)
	Events.door_taken.connect(_on_door)
	Events.enemy_died.connect(_on_enemy_died)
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
static func draw_offer(drum: Drum, rng: RandomNumberGenerator, count: int = 3, active_pool: Array[StringName] = [], leading: StringName = &"", slots: int = 1, overclock_chance: float = 0.0, overclocked: Array[StringName] = [], only: Variant = &"") -> Array[StringName]:
	var held := drum.module_ids()
	var opens := held.any(func(id: StringName) -> bool: return drum.is_overclocked(id))
	var style: StringName = only if only is StringName else &""
	var fits := func(id: StringName) -> bool: return style == &"" or Styles.style_of(id) in [&"", style]
	var actives: Array[StringName] = []
	var drawn_from: Array[StringName] = active_pool if not active_pool.is_empty() else ModuleDb.augment_actives()
	for id in drawn_from:
		if not held.has(id) and fits.call(id):
			actives.append(id)
	var passives: Array[StringName] = []
	for id in ModuleDb.passive_ids():
		if not held.has(id) and (id != NEVEROV_BREAK or opens or overclock_chance > 0.0) and fits.call(id):
			passives.append(id)
	var out: Array[StringName] = []
	var both: Array[StringName] = []
	both.append_array(actives)
	both.append_array(passives)
	# Step 2 (§8яс, «Заявка»): `slots` places of the leading style.
	for slot in mini(slots, count):
		var lead := Styles.draw_one(both, leading, rng)
		if lead != &"":
			actives.erase(lead)
			passives.erase(lead)
			out.append(lead)
	for pool: Array[StringName] in [actives, passives]:
		if out.size() < count and not pool.is_empty():
			out.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	var rest: Array[StringName] = []
	rest.append_array(actives)
	rest.append_array(passives)
	while out.size() < count and not rest.is_empty():
		out.append(rest.pop_at(rng.randi_range(0, rest.size() - 1)))
	# The order of the cards: not always the active one first.
	for index in range(out.size() - 1, 0, -1):
		var other := rng.randi_range(0, index)
		var keep := out[index]
		out[index] = out[other]
		out[other] = keep
	var rolled := OVERCLOCK.roll(out, overclock_chance, rng) if overclock_chance > 0.0 else ([] as Array[StringName])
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


## Moves the times of the nozzle and the five-year plan; the flights of «Чапаев».
func advance(delta: float) -> void:
	if delta <= 0.0:
		return
	_break_wait = maxf(_break_wait - delta, 0.0)
	_fly()
	if _nozzle_left > 0.0:
		_nozzle_left = maxf(_nozzle_left - delta, 0.0)
		if _nozzle_left <= 0.0:
			Tuning.remove_modifiers(NOZZLE_SOURCE)
	if _five_year_left > 0.0:
		_five_year_left = maxf(_five_year_left - delta, 0.0)
		if _five_year_left <= 0.0:
			_five_year_stacks = 0
			Tuning.remove_modifiers(FIVE_YEAR_SOURCE)


## Swings of Neverov's break left with double damage.
func break_left() -> int:
	return _break_left


## Rules §8яу.3: passive `id`'s number ×overclock/passive while the drum holds it
## overclocked, 1 otherwise.
func boost(id: StringName) -> float:
	var on := is_instance_valid(_controller) and _controller.drum.is_overclocked(id)
	return OVERCLOCK.scale(&"overclock/passive", id) if on else 1.0


func five_year_stacks() -> int:
	return _five_year_stacks


func tune(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


func _clear() -> void:
	_flights.clear()
	_nozzle_left = 0.0
	_break_left = 0
	_break_wait = 0.0
	_screen_spare = 0
	_five_year_left = 0.0
	_five_year_stacks = 0
	Tuning.remove_modifiers(NOZZLE_SOURCE)
	Tuning.remove_modifiers(BREAK_SOURCE)
	Tuning.remove_modifiers(FIVE_YEAR_SOURCE)
	Tuning.remove_modifiers(VENT_SOURCE)


func _on_run_started() -> void:
	_clear()
	_arm_screen()
	_refresh_vent()


## «Инжектор» (§8яу.19): while the drum holds it, the prick does not stop the hero and
## raises the floor by aug/vent/floor (overclocked: its cut of the rise ×1.5).
func _refresh_vent() -> void:
	Tuning.remove_modifiers(VENT_SOURCE)
	if not has(VENT):
		return
	Tuning.add_modifier(VENT_SOURCE, &"psychosis/ampoule_sec", Tuning.Op.SET, 0.0)
	var cut := (tune(&"aug/vent/floor") - PsychosisLoop.TUNING[&"psychosis/ampoule_floor"]) * boost(VENT)
	Tuning.add_modifier(VENT_SOURCE, &"psychosis/ampoule_floor", Tuning.Op.ADD, cut)


func _on_door(_kind: StringName) -> void:
	_arm_screen()


## «Заслон»: armed for the room ahead while the drum holds it; overclocked
## (§8яу.3: its one blow ×1.5, half up) two blows a room.
func _arm_screen() -> void:
	_screen_spare = OVERCLOCK.charges(1, SCREEN) - 1 if has(SCREEN) and boost(SCREEN) > 1.0 else 0
	if is_instance_valid(_player) and _player.has_method(&"set_screen"):
		_player.call(&"set_screen", has(SCREEN))


## §8яу.3: an overclocked «Заслон» took its blow - armed again while it has more this room.
func _on_screen_changed(ready: bool) -> void:
	if ready or _screen_spare <= 0 or not has(SCREEN) or not is_instance_valid(_player):
		return
	_screen_spare -= 1
	_player.call_deferred(&"set_screen", true)


func _on_dashed() -> void:
	if not is_instance_valid(_player):
		return
	if has(KINETIC) and is_instance_valid(_effects):
		var at := Vector3(_player.global_position.x, 0.0, _player.global_position.z)
		_effects.wave_at(at, tune(&"aug/kinetic/radius"), tune(&"aug/kinetic/damage") * boost(KINETIC), tune(&"aug/kinetic/push"), KINETIC)
		Events.sfx.emit(&"kinetic_wave", Vector3.INF)  # Task 47.7b, No. 33.
	if has(NOZZLE):
		# A new dash restarts the time; the boost is put on once.
		if _nozzle_left <= 0.0:
			var faster := 1.0 + maxf(tune(&"aug/nozzle/boost"), 0.0) * boost(NOZZLE)
			Tuning.add_modifier(NOZZLE_SOURCE, &"player/speed", Tuning.Op.MUL, faster)
			Tuning.add_modifier(NOZZLE_SOURCE, &"fists/interval", Tuning.Op.MUL, 1.0 / faster)
			Tuning.add_modifier(NOZZLE_SOURCE, &"fists/finisher_recovery", Tuning.Op.MUL, 1.0 / faster)
			Events.sfx.emit(&"nozzle_boost", Vector3.INF)  # Task 47.7b, No. 34.
		_nozzle_left = tune(&"aug/nozzle/sec")


## «Эффект Неверова» (§8яу.19): an overclocked chamber's shot (a module's, not a
## passive's misfire) arms it - not within `aug/neverov_break/cooldown` of the last.
func _on_drum_fired(result: Dictionary) -> void:
	if result.get("outcome", &"") != Drum.OUT_MODULE or not bool(result.get("overclocked", false)):
		return
	if not has(NEVEROV_BREAK) or _break_wait > 0.0:
		return
	_break_wait = maxf(tune(&"aug/neverov_break/cooldown"), 0.0)
	_break_left = roundi(tune(&"aug/neverov_break/blows"))
	Tuning.remove_modifiers(BREAK_SOURCE)
	if _break_left > 0:
		var bonus := (tune(&"aug/neverov_break/scale") - 1.0) * boost(NEVEROV_BREAK)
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
	var enemies := get_tree().get_nodes_in_group(Enemy.GROUP)
	for node in enemies:
		var flyer := node as Enemy
		if flyer == null:
			continue
		var id := flyer.get_instance_id()
		var speed := flyer.knockback_velocity().length()
		if flyer.health == null or flyer.health.is_dead() or flyer.is_held() or flyer.is_thrown() \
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
			if other.health == null or other.health.is_dead() or other.is_held() or other.is_thrown():
				continue
			var gap := Vector2(other.global_position.x - flyer.global_position.x, other.global_position.z - flyer.global_position.z).length()
			if gap > flyer.body_radius + other.body_radius + Enemy.THROW_HIT_MARGIN:
				continue
			struck[other.get_instance_id()] = true
			other.hurtbox.take_hit(PlayerDamage.hit(tune(&"aug/chapaev/damage") * boost(CHAPAEV), HitInfo.KIND_THROW, _player, direction, tune(&"aug/chapaev/push"), CHAPAEV))
			Events.sfx.emit(&"chapaev_hit", other.global_position)  # Task 47.7b, No. 35.
			if not other.stops_thrown() and not other.health.is_dead():
				other.stun(tune(&"aug/chapaev/down"))


## «Утилизатор»: the room's danger took an enemy the hero sent there.
func _on_enemy_died(enemy: Node3D, hit: HitInfo) -> void:
	# «Обратная связь» (§8яу.19): a phantom the hero killed - its psychosis.
	if has(WHISPER) and hit != null and hit.source == _player and is_instance_valid(enemy) and Phantom.is_phantom(enemy):
		_controller.add_psychosis(tune(&"aug/whisper/psychosis") * boost(WHISPER))
	if not has(UTILIZER) or not is_instance_valid(_player) or hit == null:
		return
	if hit.tag != Enemy.SHAFT_TAG and not EnvTarget.is_env_tag(hit.tag):
		return
	if hit.source != _player or not [HitInfo.KIND_MELEE, HitInfo.KIND_THROW, HitInfo.KIND_DRUM].has(hit.kind):
		return
	var health := _player.get_node_or_null(^"Health") as Health
	if health != null:
		health.heal(tune(&"aug/utilizer/heal") * boost(UTILIZER))
		Events.sfx.emit(&"hero_heal", Vector3.INF)  # Task 47.7b, No. 36.


## «Встречный»: a blow from close by went through the i-frames of a dash.
func _on_dodged(hit: HitInfo) -> void:
	if not has(COUNTER) or not is_instance_valid(_player) or hit == null:
		return
	if not _player.has_method(&"is_dash_invulnerable") or not _player.call(&"is_dash_invulnerable"):
		return
	var striker := hit.source as Enemy
	if striker == null or striker.health == null or striker.health.is_dead() or RANGED_TAGS.has(hit.tag):
		return
	if EnvTarget.is_env_tag(hit.tag) or hit.kind == HitInfo.KIND_DRUM:
		return
	var gap := Vector2(striker.global_position.x - _player.global_position.x, striker.global_position.z - _player.global_position.z).length()
	if gap > striker.body_radius + COUNTER_REACH:
		return
	striker.stun(tune(&"aug/counter/stun") * boost(COUNTER))
	Events.sfx.emit(&"counter_stun", Vector3.INF)  # Task 47.7b, No. 38.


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
	var back := hit.amount * tune(&"thorns/share") * boost(THORNS)
	if back > 0.0:
		# Where it stood and its size: a blow back that kills may take it.
		var at := striker.global_position
		var radius := striker.body_radius
		striker.hurtbox.take_hit(HitInfo.make(back, HitInfo.KIND_AREA, _player, Vector3(gap.x, 0.0, gap.y).normalized(), 0.0, THORNS))
		Events.sfx.emit(&"thorns_hit", at)  # Task 47.7b, No. 40.
		if is_instance_valid(_thorns_look):
			_thorns_look.shoot(_player.global_position, at, radius)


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


func _on_module_cast(_id: StringName) -> void:
	if not has(FIVE_YEAR):
		return
	_five_year_stacks = mini(_five_year_stacks + 1, maxi(roundi(tune(&"aug/five_year/max")), 1))
	Events.sfx.emit(&"five_year_stack", Vector3.INF)  # Task 47.7b, No. 39.
	_five_year_left = tune(&"aug/five_year/sec")
	Tuning.remove_modifiers(FIVE_YEAR_SOURCE)
	Tuning.add_modifier(FIVE_YEAR_SOURCE, FISTS_DAMAGE, Tuning.Op.MUL, 1.0 + tune(&"aug/five_year/bonus") * boost(FIVE_YEAR) * _five_year_stacks)
