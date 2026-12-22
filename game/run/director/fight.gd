## The run director's fight bookkeeping (task 46 T4 - out of run_director.gd): the drum's
## fight flag as the hero acts (§8в), the flat psychosis added, a swing that hit
## («Рекуператор» §8б.16, the record), the hero hit, «Нанорем»'s count (§8ж.6), an enemy
## down - its loot, «Подпитка»'s count and heal (§8м.5), the armour's refill (§8м),
## the hero's health. RunDirector holds it (RunContext.fight); «Нанорем»'s pause and «Подпитка»'s count
## its own. No class_name: preload("res://run/director/fight.gd").
extends Node

## Chance in a room from the run's seed too (ARCHITECTURE): the hero's crits (Crit), laid
## at each room's start; the own draws of an enemy that takes a seed, as it comes.
const STREAM_CRIT := 8000
const STREAM_FOE := 8001

var d: RunDirector
var ctx: RunContext
## «Нанорем» (rules §8ж.5): seconds of its pause after a hit still to go.
var _nanorem_pause: float = 0.0
## Rules §8м.5 («Подпитка», §8м-feed): enemies down this run, phantoms not counted.
var _feed_kills: int = 0


func _init(host: RunDirector) -> void:
	d = host
	ctx = d.ctx
	name = "FightPart"


## Its signals (the director's _ready): an enemy down, the hero hit, a room begun.
func listen() -> void:
	Events.enemy_died.connect(_on_enemy_died)
	Events.player_hit.connect(_on_player_hit)
	d.room_started.connect(_on_room_started)


## A new run (RunDirector.begin): «Подпитка»'s count anew.
func new_run() -> void:
	_feed_kills = 0


func _on_room_started(_info: Dictionary) -> void:
	if d.run != null:
		Crit.seed_with(d.run.rng(STREAM_CRIT).randi())


## A wave's enemy came (WaveDirector.enemy_spawned): the Chief's and the Host's draws by
## the run's seed (their seed_with; the bosses' by theirs, bosses.gd).
func on_enemy_spawned(enemy: Node3D) -> void:
	if d.run != null and enemy is ChiefOfDepartment:
		(enemy as ChiefOfDepartment).seed_with(d.run.rng(STREAM_FOE).randi())
	elif d.run != null and enemy is Host:
		(enemy as Host).seed_with(d.run.rng(STREAM_FOE).randi())


## Psychosis + `amount` as it is (no psychosis/gain_scale): «Без тормозов».
func add_psychosis_flat(amount: float) -> void:
	if ctx.drum == null or not ctx.drum.has_method(&"add_psychosis"):
		return
	if ctx.drum.get_method_argument_count(&"add_psychosis") >= 2:
		ctx.drum.call(&"add_psychosis", amount, false)
	else:
		ctx.drum.call(&"add_psychosis", amount)


## «Рекуператор» (§8б.15-16): a swing that touched anyone cuts the drum's
## recharge (§8в.5: the loop has no floor of §8б.15 on it).
func on_swing_resolved(hits: int, _kills: int) -> void:
	if hits <= 0 or d.run == null or int(d.run.upgrades.get(Upgrades.RECUPERATOR, 0)) <= 0:
		return
	if ctx.drum != null and ctx.drum.has_method(&"cut_cooldown"):
		ctx.drum.call(&"cut_cooldown", Upgrades.powered(&"upgrade/recuperator"))


## «Нанорем» (rules §8ж.5, task 14; the heal for kills of §8б.16 is gone): taken,
## it gives back upgrade/nanorem_rate health a second while the hero's is under
## its threshold of the most (Upgrades.nanorem_threshold: 30 %, taken twice 50 %),
## up to it and no further; upgrade/nanorem_pause after a hit it waits. In any
## room of the run, never for the dead; what it gave goes to run.nanorem_healed;
## task 44: upgrade/nanorem_room_cap a room at most (Upgrades.nanorem_heal).
func tick_nanorem(delta: float) -> void:
	_nanorem_pause = maxf(_nanorem_pause - delta, 0.0)
	if d.run != null and _nanorem_pause <= 0.0:
		Upgrades.nanorem_heal(d.run, player_health(), delta)


func _on_player_hit(_hit: HitInfo) -> void:
	_nanorem_pause = Upgrades.tuned(&"upgrade/nanorem_pause")


## The drum works while there is somebody to use it on (rules, section 3.2) and
## its keys are read while the player fights.
func update_drum() -> void:
	# Polish backlog 29: the meta's reads held for the room's fight and its clear (MetaStore.hold).
	MetaStore.hold(d if d.state == RunDirector.State.FIGHT or d.state == RunDirector.State.CLEARED else null)
	if ctx.drum == null or ctx.waves == null:
		return
	var fighting := d.state == RunDirector.State.FIGHT
	# §8ш.7: the foreman's duel on fists - the drum off while it lasts.
	if ctx.events.foreman_fight:
		fighting = false
	# Rules §8яе (the critic): in the studio the Host holds the room, not the fight -
	# between the waves (the news) no live enemy for the drum.
	var standing := 1 if ctx.f1.host_arena and d.host() != null and not d.host().is_fallen() else 0
	ctx.drum.combat_active = fighting and ctx.waves.alive_count() - standing > 0
	ctx.drum.input_enabled = fighting and _player_acts()


func _player_acts() -> bool:
	if not is_instance_valid(ctx.hero):
		return false
	var health := player_health()
	if health != null and health.is_dead():
		return false
	if not ctx.hero.control_enabled:
		return false
	return not ctx.hero.is_stunned()


func player_health() -> Health:
	if not is_instance_valid(ctx.hero):
		return null
	return ctx.hero.get_node_or_null(^"Health") as Health


func _on_enemy_died(enemy: Node3D, hit: HitInfo) -> void:
	# §8ф.4: the ones the core's fall drops are no kills of the hero's; nor (77.3)
	# the ones «Приём по записи» lays down at its end.
	if hit != null and (hit.tag == HouseCore.FALL_TAG or hit.tag == Decree.DISMISS_TAG):
		return
	# Rules §8ч.2 (task 21): its role's card at its first switching off.
	Archive.open_for(enemy)
	_feed(enemy)
	if d.state != RunDirector.State.FIGHT or d.run == null:
		return
	d.run.kills += 1
	_utilizer_scrap(hit)
	if d.rewards_on() and is_instance_valid(enemy) and enemy.get(&"is_elite") is bool and enemy.get(&"is_elite"):
		# §8ш.3 (task 59.2, the author: «с него падает и карточка и аугментация»): the
		# foreman's man gives his event's prize alone (EventsPart._foreman_prize).
		if ctx.events.foreman_fight:
			return
		# Rules §8б.7, §8б.10: the first elites of the tier give an augmentation,
		# the ones after them an upgrade when the room is cleared.
		if d.augment_due():
			ctx.rewards.elite_drop(enemy, hit)
		else:
			ctx.rewards.add_bonus_upgrade()
		return
	# Task 71, S9 (§8ях.7): a copier's copy gives no scrap and no finds.
	if is_instance_valid(enemy) and enemy.has_meta(Enemy.COPY_META):
		return
	ctx.purchases.roll_loot(enemy, hit)


## Task 67 (levels.csv, «Утилизатор» level 3: «10 и +1 лома»): its kill - a danger of
## the room took one the hero sent there (Augments.utilizer_kill) - pays the run
## `aug/utilizer/scrap` (laid by the module's level, ModuleLevels; 0 below 3).
func _utilizer_scrap(hit: HitInfo) -> void:
	var scrap := roundi(Tuning.f(&"aug/utilizer/scrap", Augments.TUNING[&"aug/utilizer/scrap"]))
	if scrap <= 0 or ctx.drum == null or not ctx.drum.drum.module_ids().has(Augments.UTILIZER):
		return
	if Augments.utilizer_kill(hit, ctx.hero):
		d.add_scrap(scrap)


## «Подпитка» (rules §8м.5, f8c3991, §8м-feed): every enemy down in the run counts, by
## whatever - fists, drum, hazard, a kamikaze's blast; the boss is one, the
## warden's creeps count; a phantom of psychosis is not a resident and does not.
## Every MetaPerks.feed_every()-th heals MetaPerks.feed_heal() (no higher than
## the most), with the flash of healing (Events.player_healed) and its green «+N»
## over the hero (task 87, the HUD's HealSign; none when he was full).
func _feed(enemy: Node3D) -> void:
	if d.run == null or d.state == RunDirector.State.BASEMENT or d.state == RunDirector.State.IDLE:
		return
	if not is_instance_valid(enemy) or Phantom.is_phantom(enemy):
		return
	_feed_kills += 1
	var every := MetaPerks.feed_every()
	if every <= 0 or _feed_kills % every != 0:
		return
	var health := player_health()
	if health == null or health.is_dead():
		return
	var before := health.hp
	ctx.rooms.heal(MetaPerks.feed_heal())
	d.run.feed_healed += health.hp - before
	# Task 87 (the author: «можно просто зелененьким +6»): the health it gave over his head.
	Events.heal_sign_requested.emit(ctx.hero, health.hp - before)


## The enemies down this run that «Подпитка» counts (§8м.5).
func feed_kills() -> int:
	return _feed_kills


## «Броня» full (rules §8м.2): as the hero leaves the shelter and as a rest starts
## (task 59.6, RoomsPart.enter_room).
func refill_armor() -> void:
	if is_instance_valid(ctx.hero) and ctx.hero.has_method(&"refill_armor"):
		ctx.hero.call(&"refill_armor")
