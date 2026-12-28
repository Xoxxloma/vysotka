## The drum's augments grow by levels 1..3, one place: a held one comes into a choice again as «ур. N+1»
## (AugmentDraw) and takes no chamber; the level is its chamber's (Drum.level_at), the ceiling the tier's (Drum.level_cap).
## A boss's trophy has no level. Augments.setup lays it by the drum. No class_name: preload it.
extends Node

const TOP := 3
const SOURCE := &"module_levels"
## The passive augments' knobs (their level 1; Augments lists them as its own).
const AUGMENT_KNOBS := preload("res://drum/augment_knobs.gd")
const OVERCLOCK := preload("res://drum/overclock.gd")
const BURSTS := preload("res://art/burst_looks.gd")
const SIZE := preload("res://drum/shot_size.gd")
## A «Манекен» watched for its level-3 burst.
const BURST_META := &"level_burst"

const TUNING: Dictionary[StringName, float] = {
	&"module/level_damage_l2": 1.25,
	&"module/level_damage_l3": 1.5,
	## Every factor of a module shot's damage together, at most.
	&"module/damage_max": 3.0,
	## What the chamber's own passives add to it, their shares and the chamber's `firm` together, at most: over the limit
	## above (ShotMight).
	&"module/might_most": 2.0,
	## The same of its metres: the shares of the level, the passives, «Дальнобой» and an overclock added up.
	&"module/size_most": 0.75,
	## Level 3's new things (0: none; their level values below).
	&"module/wave/stun": 0.0,
	&"module/lunge/stun": 0.0,
	&"module/casing/push": 0.0,
	&"decoy/burst": 0.0,
	&"decoy/burst_radius": 3.0,
	# --- the active ones: «Импульс Гарина»
	&"module/wave/radius_l2": 5.5,
	&"module/wave/radius_l3": 6.0,
	&"module/wave/stun_l3": 0.5,
	# «Стриж»
	&"module/lunge/stun_l3": 0.5,
	# «Помеха»: the cone, its reach, its time
	&"module/stun/cone_deg_l2": 110.0,
	&"module/stun/cone_deg_l3": 130.0,
	&"module/stun/range_l2": 8.0,
	&"module/stun/range_l3": 9.0,
	&"module/stun/seconds_l2": 2.5,
	&"module/stun/seconds_l3": 3.0,
	# «Синтез Корчатова»
	&"mod/synth_radius_l2": 5.5,
	&"mod/synth_radius_l3": 6.0,
	# «Разрядник»
	&"module/chain/targets_l2": 6.0,
	&"module/chain/targets_l3": 7.0,
	# «Керогаз»: the pool's time; level 3 its pool 12 % wider
	&"module/arson/sec_l2": 4.5,
	&"module/arson/sec_l3": 5.0,
	&"mod/canister_radius_l3": 2.24,
	# «Панцирь»
	&"module/casing/hits_l2": 3.0,
	&"module/casing/push_l3": 10.0,
	# «Манекен»
	&"decoy/sec_l2": 5.0,
	&"decoy/sec_l3": 6.0,
	&"decoy/burst_l3": 30.0,
	# «Четвёртое измерение»: 95 % only at level 3 (the madness' switch; level 1 is
	# WorldTime's default)
	&"slowtime/sec_l2": 1.25,
	&"slowtime/sec_l3": 1.5,
	&"slowtime/slow_l2": 0.9,
	&"slowtime/slow_l3": 0.95,
	# «Гиперболоид»
	&"module/rail/width_l2": 1.4,
	&"module/rail/width_l3": 1.6,
	# «Гарпун»: the blow by the hero; level 3 the first two on the line hooked
	&"module/harpoon/splash_l2": 50.0,
	&"module/harpoon/hooks_l3": 2.0,
	# --- the common passive ones
	# «Сопло Кораблева»
	&"aug/nozzle/boost_l2": 0.3,
	&"aug/nozzle/sec_l3": 3.0,
	# «Эффект Неверова»
	&"aug/neverov_break/blows_l2": 4.0,
	&"aug/neverov_break/blows_l3": 5.0,
	&"aug/neverov_break/cooldown_l2": 12.0,
	&"aug/neverov_break/cooldown_l3": 10.0,
	# «Инжектор»: the floor's rise less; level 3 the prick heals
	&"aug/vent/floor_l2": 2.0,
	&"aug/vent/floor_l3": 1.0,
	&"aug/vent/heal_l3": 10.0,
	# «Обратная связь»: level 3 the phantom bursts
	&"aug/whisper/psychosis_l2": 4.0,
	&"aug/whisper/psychosis_l3": 5.0,
	&"aug/whisper/burst_l3": 15.0,
	# The dead ones remade: «Встречный», «Заслон», «Колючка» (Augments)
	&"aug/counter/stun_l2": 1.5,
	&"aug/counter/pass_l2": 1.5,
	&"aug/counter/radius_l3": 2.0,
	&"aug/screen/push_l2": 12.0,
	&"aug/screen/hits_l3": 2.0,
	&"thorns/share_l2": 0.4,
	&"thorns/share_l3": 0.5,
	&"thorns/push_l2": 12.0,
	&"thorns/push_l3": 16.0,
}

var _controller: DrumController
var _effects: ModuleEffects
var _player: Node3D
## The drum's levels at the last refresh ("id:level,..."): no work while it stands.
var _laid := ""


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


static func register() -> void:
	for key: StringName in TUNING:
		tuned(key)


## Augment `id` grows by levels: every one but a boss's trophy.
static func has_levels(id: StringName) -> bool:
	return not ModuleDb.is_trophy(id)


## True when `drum` holds augment `id` below its ceiling: it may come as «ур. N+1».
static func can_raise(drum: Drum, id: StringName) -> bool:
	if drum == null or not has_levels(id):
		return false
	var level := drum.level_of(id)
	return level >= 1 and level < drum.level_cap


## The level augment `id` comes at in a choice of `drum`: N+1 for one held, 1 for a new one.
static func offered_level(drum: Drum, id: StringName) -> int:
	return drum.level_of(id) + 1 if drum != null and drum.level_of(id) >= 1 else 1


## `id` of an augments' choice is a held one's next level - `drum` holds it, the
## choice no storekeeper's `exchange` (no chamber to choose: RewardsPart raises it).
static func is_raise(drum: Drum, exchange: bool, id: StringName) -> bool:
	return drum != null and not exchange and not ModuleDb.is_trophy(id) and drum.module_ids().has(id)


## The damage factor of active module `id` at its level in `drum` (1 at level 1).
static func damage(drum: Drum, id: StringName) -> float:
	if drum == null:
		return 1.0
	match drum.level_of(id):
		2:
			return maxf(tuned(&"module/level_damage_l2"), 0.0)
		3:
			return maxf(tuned(&"module/level_damage_l3"), 0.0)
	return 1.0


## A shot's own factor of module `id`: `by` of its own, an overclocked one's, its level's in `drum` - cut so that with
## module/damage_scale («Накал», «Калибровка») at `outer` the whole is no more than `module/damage_max`.
static func strength(drum: Drum, id: StringName, overclocked: bool, outer: float, by: float = 1.0) -> float:
	var scale := by * (OVERCLOCK.scale(&"overclock/damage", id) if overclocked else 1.0) * damage(drum, id)
	var most := tuned(&"module/damage_max")
	return scale if most <= 0.0 or outer <= 0.0 else minf(scale, most / outer)


## strength() of a shot fired from `drum` now: overclocked if its chamber is. What the blows of the chamber's own passives
## grow by, and the numbers on their cards.
static func strength_now(drum: Drum, id: StringName, outer: float, by: float = 1.0) -> float:
	return strength(drum, id, drum != null and drum.is_overclocked(id), outer, by)


## How the metres of a module's shot grow now, an overclock's factor `reach`; its own passives' part - its `grown`.
static func sizes(reach: float = 1.0) -> SIZE:
	var out := SIZE.new()
	ShooterEffects.measure(out)
	out.reach = reach
	out.most = maxf(tuned(&"module/size_most"), 0.0)
	return out


## The value key `key` grows to at `level` (the nearest knob at or below it; the
## key's own below 2). `base`: its own; `table`: the owner's knobs its `_l2`, `_l3` are among.
static func value_at(key: StringName, level: int, base: float, table: Dictionary[StringName, float] = TUNING) -> float:
	for at in range(mini(level, TOP), 1, -1):
		var knob := StringName(String(key) + "_l3") if at == 3 else StringName(String(key) + "_l2")
		if table.has(knob):
			return Tuning.f(knob, table[knob])
	return base


## The default of `key` - Tuning's once its system has read it, else where the
## system keeps it (Tuning then registers it with that).
static func default_of(key: StringName) -> float:
	if Tuning.has_key(key):
		return Tuning.default_of(key)
	for table: Dictionary in [TUNING, ModuleEffects.TUNING, ModuleDb.PRESET_TUNING, AUGMENT_KNOBS.TUNING,
			WorldTime.TUNING, Decoy.TUNING, ShooterEffects.TUNING]:
		if table.has(key):
			return float(table[key])
	var effects := ModuleEffect.default_of(key)  # a module's effect's own (drum/effects/)
	if not is_nan(effects):
		return effects
	push_error("ModuleLevels: no default of `%s`" % key)
	return 0.0


func _ready() -> void:
	name = "ModuleLevels"
	register()
	Events.drum_changed.connect(refresh)
	Events.enemy_hit.connect(_on_enemy_hit)
	Events.hit_blocked.connect(_on_hit_blocked)
	Events.tier_room_started.connect(func(_info: RoomInfo) -> void: _warm_burst.call_deferred())


func _exit_tree() -> void:
	Tuning.remove_modifiers(SOURCE)
	_laid = ""


## Whose drum, its effects and the hero.
func setup(controller: DrumController, effects: ModuleEffects, player: Node3D) -> void:
	_controller = controller
	_effects = effects
	_player = player
	if controller != null:
		controller.started.connect(refresh)
		controller.module_cast.connect(_on_module_cast)
	refresh()


## The keys of the augments the drum holds laid at their levels (each row's `levels`, ModuleDb.levels_of: while the
## drum holds the module at a level, an ADD of the difference on the key, the overclock's MUL on top; a level without
## its `_l2`/`_l3` knob keeps the one below; level 1 the key's own default); none for one at level 1. Called on every
## change of the drum (a shot, a click, a choice).
func refresh() -> void:
	var held: Array[String] = []
	if is_instance_valid(_controller) and _controller.drum != null:
		for id in _controller.drum.module_ids():
			var level := _controller.drum.level_of(id)
			if level >= 2 and not ModuleDb.levels_of(id).is_empty():
				held.append("%s:%d" % [id, level])
	var laid := ",".join(held)
	if laid == _laid:
		return
	_laid = laid
	Tuning.remove_modifiers(SOURCE)
	for entry in held:
		var parts := entry.split(":")
		var level := int(parts[1])
		for key: StringName in ModuleDb.levels_of(StringName(parts[0])):
			var base := Tuning.base(key, default_of(key))
			var value := value_at(key, level, base)
			if not is_equal_approx(value, base):
				Tuning.add_modifier(SOURCE, key, Tuning.Op.ADD, value - base)


## Level 3: a module of the row's `level_stun` («Импульс», «Стриж») - its hit stuns (`module/<id>/stun` s).
func _on_enemy_hit(enemy: Actor, hit: HitInfo) -> void:
	if hit == null or hit.kind != HitInfo.KIND_DRUM or not ModuleDb.level_stun(hit.tag):
		return
	var seconds := Tuning.f(StringName("module/%s/stun" % hit.tag), 0.0)
	var foe := enemy as Enemy
	if seconds <= 0.0 or foe == null or foe.health == null or foe.health.is_dead() or HouseGuard.against(foe, &"stun"):
		return
	foe.stun(seconds)


## Level 3: «Панцирь»'s absorbed blow throws its striker `module/casing/push` m/s.
func _on_hit_blocked(hit: HitInfo, by: StringName) -> void:
	if by == &"casing" and hit != null:
		push_away(hit.source as Enemy, _player, tuned(&"module/casing/push"))


## `striker` thrown off `hero` `speed` m/s as the strong strike throws (into the
## walls and the hazards, blamed on him); nothing at 0 or for the dead.
static func push_away(striker: Enemy, hero: Node3D, speed: float) -> void:
	if speed <= 0.0 or striker == null or not is_instance_valid(hero) or striker.health == null or striker.health.is_dead():
		return
	var way := Vector3(striker.global_position.x - hero.global_position.x, 0.0, striker.global_position.z - hero.global_position.z)
	if way.length_squared() < 0.0001:
		way = -hero.global_basis.z
	striker.strike_push(way.normalized() * speed, hero)


## Level 3: «Манекен» bursts as it goes - `decoy/burst` in `decoy/burst_radius` round it.
func _on_module_cast(id: StringName) -> void:
	if id != &"decoy" or tuned(&"decoy/burst") <= 0.0 or not is_inside_tree():
		return
	_watch_decoy.call_deferred()


func _watch_decoy() -> void:
	if not is_inside_tree():
		return
	for node in get_tree().get_nodes_in_group(Decoy.GROUP):
		var decoy := node as Node3D
		if decoy != null and not decoy.has_meta(BURST_META):
			decoy.set_meta(BURST_META, true)
			decoy.tree_exiting.connect(_burst.bind(decoy), CONNECT_ONE_SHOT)


func _burst(decoy: Node3D) -> void:
	var damage := tuned(&"decoy/burst")
	if damage <= 0.0 or not is_instance_valid(_effects) or not _effects.is_inside_tree() or not is_instance_valid(decoy):
		return
	var at := Vector3(decoy.global_position.x, 0.0, decoy.global_position.z)
	_effects.wave_at(at, tuned(&"decoy/burst_radius"), damage, 0.0, &"decoy")
	BURSTS.decoy(_effects, at, tuned(&"decoy/burst_radius"))  # No flat teal ring.


## The burst's look drawn once, clear, as a room begins with it on (engineering §11.1).
func _warm_burst() -> void:
	if tuned(&"decoy/burst") > 0.0 and is_instance_valid(_effects) and _effects.is_inside_tree() and is_instance_valid(_player):
		BURSTS.warm(_effects, _player.global_position)
