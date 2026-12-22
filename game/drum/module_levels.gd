## Task 67.3б (the critic's 67.1-67.2, .logs/critic/t67/levels.csv; the author: «модули
## растут уровнями» - the answer to 65.11, «спеллы не растут к концу игры»): the drum's
## augments, active and passive, grow by levels 1..3. A held one comes into an
## augments' choice again as «ур. N+1» (Augments.draw_offer) and takes no chamber; the
## level is the module's (Drum.level_of), so a reorder or the wheel moves it along.
## What a level does, one place:
## - an active module's damage ×`module/level_damage_l2` 1.25 at level 2,
##   ×`module/level_damage_l3` 1.5 at 3 (ModuleEffects.cast's scale, damage());
## - all the factors of a module shot's damage together (the level, the overclock,
##   «Накал Корчатова» and «Калибровка» - module/damage_scale -, «Встречный план»)
##   no more than `module/damage_max` ×3 (capped());
## - the numbers that grow (GROWS, the table's «что растёт»): the knob `<key>_l2`,
##   `<key>_l3` is the key's value at that level (a level without one keeps the one
##   below); while the drum holds the module at it, an ADD of the difference on the key
##   (the overclock's MUL stays on top). Level 1 is the key's own default;
## - level 3's new things read off such keys (0 below it): a module's hit stuns its
##   target (`module/<id>/stun`: «Импульс», «Стриж»), «Панцирь»'s absorbed blow throws
##   its striker (`module/casing/push`), «Манекен» bursts as it goes (`decoy/burst`),
##   «Гарпун» hooks the first two on its line (`module/harpoon/hooks`, ReachCasts),
##   «Утилизатор»'s kill pays scrap too (`aug/utilizer/scrap`, the director's fight part).
## The ceiling: cap() - the cards' opening curve (run/card_stage.gd's module_cap,
## meta/unlock_stage). A boss's trophy has no level. Augments.setup lays it
## by the drum. No class_name: preload("res://drum/module_levels.gd").
extends Node

const TOP := 3
const SOURCE := &"module_levels"
const REACH_CASTS := preload("res://drum/reach_casts.gd")
## The opening's stage: the modules' ceiling by it (§8яу.58).
const STAGE := preload("res://run/card_stage.gd")
const BURSTS := preload("res://art/burst_looks.gd")
## A «Манекен» watched for its level-3 burst.
const BURST_META := &"level_burst"

const TUNING: Dictionary[StringName, float] = {
	&"module/level_damage_l2": 1.25,
	&"module/level_damage_l3": 1.5,
	## The critic's F3: every factor of a module shot's damage together, at most.
	&"module/damage_max": 3.0,
	## Level 3's new things (0: none; their level values below).
	&"module/wave/stun": 0.0,
	&"module/lunge/stun": 0.0,
	&"module/casing/push": 0.0,
	&"decoy/burst": 0.0,
	&"decoy/burst_radius": 3.0,
	# --- the active ones (levels.csv): «Импульс Гарина»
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
	# «Керогаз»: the pool's time; level 3 its pool a quarter wider
	&"module/arson/sec_l2": 5.0,
	&"module/arson/sec_l3": 6.0,
	&"mod/canister_radius_l3": 2.5,
	# «Панцирь»
	&"module/casing/hits_l2": 3.0,  # Task 85.4: was 4 (level 1 2, was 3)
	&"module/casing/push_l3": 10.0,
	# «Манекен»
	&"decoy/sec_l2": 5.0,
	&"decoy/sec_l3": 6.0,
	&"decoy/burst_l3": 30.0,
	# «Четвёртое измерение»: 95 % only at level 3 (the critic's: the madness' switch;
	# level 1 is WorldTime's default, 80 %); task 70.2 (the author 17.12: «срезать точно
	# 50%») the time halved on each level - 1 / 1.25 / 1.5 s (was 2 / 2.5 / 3)
	&"slowtime/sec_l2": 1.25,
	&"slowtime/sec_l3": 1.5,
	&"slowtime/slow_l2": 0.9,
	&"slowtime/slow_l3": 0.95,
	# «Гиперболоид»
	&"module/rail/width_l2": 1.4,
	&"module/rail/width_l3": 1.6,
	# «Гарпун»: the blow by the hero; level 3 the first two on the line hooked
	&"module/harpoon/splash_l2": 20.0,
	&"module/harpoon/hooks_l3": 2.0,
	# --- the passive ones: «Кинетик»
	&"aug/kinetic/radius_l2": 3.0,
	&"aug/kinetic/radius_l3": 3.5,
	&"aug/kinetic/damage_l2": 15.0,
	&"aug/kinetic/damage_l3": 20.0,
	# «Сопло Кораблева»
	&"aug/nozzle/boost_l2": 0.3,
	&"aug/nozzle/sec_l3": 3.0,
	# «Чапаев»
	&"aug/chapaev/damage_l2": 25.0,
	&"aug/chapaev/damage_l3": 35.0,
	&"aug/chapaev/push_l2": 10.0,
	&"aug/chapaev/push_l3": 12.0,
	# «Утилизатор»
	&"aug/utilizer/heal_l2": 8.0,
	&"aug/utilizer/heal_l3": 10.0,
	&"aug/utilizer/scrap_l3": 1.0,
	# «Эффект Неверова»
	&"aug/neverov_break/blows_l2": 4.0,
	&"aug/neverov_break/blows_l3": 5.0,
	&"aug/neverov_break/cooldown_l2": 12.0,
	&"aug/neverov_break/cooldown_l3": 10.0,
	# «Пятилетка» (task 81.3): a slam's seconds off the drum
	&"aug/five_year/cut_l2": 0.75,
	&"aug/five_year/cut_l3": 1.0,
	# «Дублёр», «Рикошет»
	&"doubler/every_l2": 3.0,
	&"doubler/scale_l3": 0.75,
	&"ricochet/scale_l2": 0.6,
	&"ricochet/scale_l3": 0.75,
	&"ricochet/radius_l2": 6.0,
	&"ricochet/radius_l3": 7.0,
	# «Инжектор»: the floor's rise less; level 3 the prick heals
	&"aug/vent/floor_l2": 2.0,
	&"aug/vent/floor_l3": 1.0,
	&"aug/vent/heal_l3": 10.0,
	# «Обратная связь»: level 3 the phantom bursts
	&"aug/whisper/psychosis_l2": 4.0,
	&"aug/whisper/psychosis_l3": 5.0,
	&"aug/whisper/burst_l3": 15.0,
	# The dead ones remade (67.2): «Встречный», «Заслон», «Колючка» (Augments)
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

## The keys each augment's level moves (their `_l2`, `_l3` knobs in TUNING).
const GROWS: Dictionary[StringName, Array] = {
	&"wave": [&"module/wave/radius", &"module/wave/stun"],
	&"lunge": [&"module/lunge/stun"],
	&"stun": [&"module/stun/cone_deg", &"module/stun/range", &"module/stun/seconds"],
	&"heartburst": [&"mod/synth_radius"],
	&"chain": [&"module/chain/targets"],
	&"arson": [&"module/arson/sec", &"mod/canister_radius"],
	&"casing": [&"module/casing/hits", &"module/casing/push"],
	&"decoy": [&"decoy/sec", &"decoy/burst"],
	&"slowtime": [&"slowtime/sec", &"slowtime/slow"],
	&"rail": [&"module/rail/width"],
	&"harpoon": [&"module/harpoon/splash", &"module/harpoon/hooks"],
	&"kinetic": [&"aug/kinetic/radius", &"aug/kinetic/damage"],
	&"nozzle": [&"aug/nozzle/boost", &"aug/nozzle/sec"],
	&"chapaev": [&"aug/chapaev/damage", &"aug/chapaev/push"],
	&"utilizer": [&"aug/utilizer/heal", &"aug/utilizer/scrap"],
	&"neverov_break": [&"aug/neverov_break/blows", &"aug/neverov_break/cooldown"],
	&"five_year": [&"aug/five_year/cut"],
	&"doubler": [&"doubler/every", &"doubler/scale"],
	&"ricochet": [&"ricochet/scale", &"ricochet/radius"],
	&"vent": [&"aug/vent/floor", &"aug/vent/heal"],
	&"whisper": [&"aug/whisper/psychosis", &"aug/whisper/burst"],
	&"counter": [&"aug/counter/stun", &"aug/counter/pass", &"aug/counter/radius"],
	&"screen": [&"aug/screen/push", &"aug/screen/hits"],
	&"thorns": [&"thorns/share", &"thorns/push"],
}
## Level 3's stun on a hit: the modules whose hit stuns (`module/<id>/stun`).
const STUNS: Array[StringName] = [&"wave", &"lunge"]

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


## The ceiling of augment `id`'s level this run: the cards' opening curve (STAGE.module_cap -
## stage 0 every module to 1, 1-2 to 2, 3 a neutral one to 3, 4 all; meta/unlock_stage).
static func cap(id: StringName) -> int:
	return mini(STAGE.module_cap(id), TOP)


## True when `drum` holds augment `id` below its ceiling: it may come as «ур. N+1».
static func can_raise(drum: Drum, id: StringName) -> bool:
	if drum == null or ModuleDb.is_trophy(id):
		return false
	var level := drum.level_of(id)
	return level >= 1 and level < cap(id)


## The level augment `id` comes at in a choice of `drum`: N+1 for one held, 1 for a new one.
static func offered_level(drum: Drum, id: StringName) -> int:
	return drum.level_of(id) + 1 if drum != null and drum.level_of(id) >= 1 else 1


## An augmentation's card (RunOverlay's choice) with its level - ui/card_level.gd's
## keys: the one it brings («ур. N+1» for one `drum` holds), the one held, the ceiling,
## the top, its line at the level it brings and, a rise, at the held one (ModuleDb's
## augment_line by level: «было → станет»); none for a boss's trophy.
static func card_level(card: Dictionary, drum: Drum, id: StringName) -> void:
	if ModuleDb.is_trophy(id) or drum == null:
		return
	var level := offered_level(drum, id)
	var held := drum.level_of(id)
	card["level"] = level
	card["level_from"] = held
	card["level_cap"] = cap(id)
	card["level_top"] = TOP
	card["line"] = ModuleDb.augment_line(id, level)
	if held >= 1 and held < level:
		card["line_from"] = ModuleDb.augment_line(id, held)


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


## A shot's own factor `scale` of module `id` cut so that with module/damage_scale
## («Накал», «Калибровка») the whole is no more than `module/damage_max`.
static func capped(scale: float, id: StringName) -> float:
	var most := tuned(&"module/damage_max")
	var outer := ShooterEffects.damage_scale(id)
	if most <= 0.0 or outer <= 0.0:
		return scale
	return minf(scale, most / outer)


## The value key `key` grows to at `level` (the nearest knob at or below it; the
## key's own below 2). `base`: its own.
static func value_at(key: StringName, level: int, base: float) -> float:
	for at in range(mini(level, TOP), 1, -1):
		var knob := StringName(String(key) + "_l3") if at == 3 else StringName(String(key) + "_l2")
		if TUNING.has(knob):
			return tuned(knob)
	return base


## The default of `key` - Tuning's once its system has read it, else where the
## system keeps it (Tuning then registers it with that).
static func default_of(key: StringName) -> float:
	if Tuning.has_key(key):
		return Tuning.default_of(key)
	for table: Dictionary in [TUNING, ModuleEffects.TUNING, ModuleEffects.PRESET_TUNING, Augments.TUNING,
			WorldTime.TUNING, Decoy.TUNING, REACH_CASTS.TUNING, ShooterEffects.TUNING]:
		if table.has(key):
			return float(table[key])
	push_error("ModuleLevels: no default of `%s`" % key)
	return 0.0


func _ready() -> void:
	name = "ModuleLevels"
	register()
	Events.drum_changed.connect(refresh)
	Events.enemy_hit.connect(_on_enemy_hit)
	Events.hit_blocked.connect(_on_hit_blocked)
	Events.tier_room_started.connect(func(_info: Dictionary) -> void: _warm_burst.call_deferred())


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


## The keys of the augments the drum holds laid at their levels (GROWS); none for
## one at level 1. Called on every change of the drum (a shot, a click, a choice).
func refresh() -> void:
	var held: Array[String] = []
	if is_instance_valid(_controller) and _controller.drum != null:
		for id in _controller.drum.module_ids():
			var level := _controller.drum.level_of(id)
			if level >= 2 and GROWS.has(id):
				held.append("%s:%d" % [id, level])
	var laid := ",".join(held)
	if laid == _laid:
		return
	_laid = laid
	Tuning.remove_modifiers(SOURCE)
	for entry in held:
		var parts := entry.split(":")
		var level := int(parts[1])
		for key: StringName in GROWS[StringName(parts[0])]:
			var base := Tuning.base(key, default_of(key))
			var value := value_at(key, level, base)
			if not is_equal_approx(value, base):
				Tuning.add_modifier(SOURCE, key, Tuning.Op.ADD, value - base)


## Level 3: «Импульс», «Стриж» - their hit stuns (`module/<id>/stun` s).
func _on_enemy_hit(enemy: Node3D, hit: HitInfo) -> void:
	if hit == null or hit.kind != HitInfo.KIND_DRUM or not STUNS.has(hit.tag):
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
	BURSTS.decoy(_effects, at, tuned(&"decoy/burst_radius"))  # Task 71: no flat teal ring.


## Task 71: the burst's look drawn once, clear, as a room begins with it on (engineering §7).
func _warm_burst() -> void:
	if tuned(&"decoy/burst") > 0.0 and is_instance_valid(_effects) and _effects.is_inside_tree() and is_instance_valid(_player):
		BURSTS.warm(_effects, _player.global_position)
