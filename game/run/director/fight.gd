## The run director's fight bookkeeping: the drum's fight flag (§8в), psychosis added, swings that hit (§8б.16),
## the hero hit, «Нанорем» (§8ж.5), an enemy down - told to the director (an elite's drop, the loot), «Подпитка»
## (§8м.5), the armour's refill (§8м). A service of the run (docs/engineering.md §14 П1, П6): it sees its port
## (FightPort), names no director and no neighbour. No class_name: preload("res://run/director/fight.gd").
extends Node

## Rules §8б.7, §8б.10: an elite of the tier down with the rewards on (the director gives its drop).
signal elite_down(enemy: Actor, hit: HitInfo)
## An enemy down that may leave a find (the director rolls its loot): no elite with the rewards on, no copy.
signal loot_due(enemy: Actor, hit: HitInfo)

## Chance in a room from the run's seed too (ARCHITECTURE): the hero's crits (Crit), laid
## at each room's start; the own draws of an enemy that takes a seed, as it comes.
const STREAM_CRIT := 8000
const STREAM_FOE := 8001
const FightPort := preload("res://run/director/fight_port.gd")
const State := FightPort.LIVE.State

var port: FightPort
## «Нанорем» (rules §8ж.5): seconds of its pause after a hit still to go.
var _nanorem_pause: float = 0.0
## Rules §8м.5 («Подпитка», §8м-feed): enemies down this run, phantoms not counted.
var _feed_kills: int = 0


func _init(p_port: FightPort) -> void:
	port = p_port
	name = "FightPart"


## Its signals (the director's _ready): an enemy down, the hero hit, a room begun.
func listen() -> void:
	Events.enemy_died.connect(_on_enemy_died)
	Events.player_hit.connect(_on_player_hit)
	port.live.room_started.connect(_on_room_started)


## A new run (the director's begin()): «Подпитка»'s count anew.
func new_run() -> void:
	_feed_kills = 0


func _on_room_started(_info: RoomInfo) -> void:
	var run := port.live.run
	if run != null:
		Crit.seed_with(run.rng(STREAM_CRIT).randi())


## A wave's enemy came (WaveDirector.enemy_spawned): the Chief's and the Host's draws by
## the run's seed (their seed_with; the bosses' by theirs, bosses.gd).
func on_enemy_spawned(enemy: Node3D) -> void:
	var run := port.live.run
	if run != null and enemy is ChiefOfDepartment:
		(enemy as ChiefOfDepartment).seed_with(run.rng(STREAM_FOE).randi())
	elif run != null and enemy is Host:
		(enemy as Host).seed_with(run.rng(STREAM_FOE).randi())


## Psychosis + `amount` as it is (no psychosis/gain_scale): «Без тормозов».
func add_psychosis_flat(amount: float) -> void:
	var drum := port.scene.drum()
	if drum == null or not drum.has_method(&"add_psychosis"):
		return
	if drum.get_method_argument_count(&"add_psychosis") >= 2:
		drum.call(&"add_psychosis", amount, false)
	else:
		drum.call(&"add_psychosis", amount)


## «Рекуператор» (§8б.15-16): a swing that touched anyone cuts the drum's
## recharge (§8в.5: the loop has no floor of §8б.15 on it).
func on_swing_resolved(hits: int, _kills: int) -> void:
	var run := port.live.run
	if hits <= 0 or run == null or not run.has_card(&"recuperator"):
		return
	var drum := port.scene.drum()
	if drum != null and drum.has_method(&"cut_cooldown"):
		drum.call(&"cut_cooldown", Upgrades.powered_at(&"upgrade/recuperator", run.card_level(&"recuperator")))


## «Нанорем» (rules §8ж.5): taken, it gives back upgrade/nanorem_rate health a second while the hero's is under
## its threshold of the most (Upgrades.nanorem_threshold), up to it and no further; upgrade/nanorem_pause after
## a hit it waits. In any room of the run, never for the dead; what it gave goes to run.nanorem_healed;
## upgrade/nanorem_room_cap a room at most (Upgrades.nanorem_heal).
func tick_nanorem(delta: float) -> void:
	var run := port.live.run
	_nanorem_pause = maxf(_nanorem_pause - delta, 0.0)
	if run != null and _nanorem_pause <= 0.0:
		Upgrades.nanorem_heal(run, player_health(), delta)


func _on_player_hit(_hit: HitInfo) -> void:
	_nanorem_pause = Upgrades.tuned(&"upgrade/nanorem_pause")


## The drum works while there is somebody to use it on (rules, section 3.2) and
## its keys are read while the player fights.
func update_drum() -> void:
	# The meta's reads held for the room's fight and its clear (MetaStore.hold).
	var live := port.live
	MetaStore.hold(live if live.state == State.FIGHT or live.state == State.CLEARED else null)
	var drum := port.scene.drum()
	var waves := port.scene.waves()
	if drum == null or waves == null:
		return
	var fighting := live.state == State.FIGHT
	# §8ш.7: the foreman's duel on fists - the drum off while it lasts.
	if port.foreman_fight():
		fighting = false
	# Rules §8яе: in the studio the Host holds the room, not the fight - between the waves (the news) no live
	# enemy for the drum.
	var standing := 1 if port.host_arena() and port.host() != null and not port.host().is_fallen() else 0
	drum.combat_active = fighting and waves.alive_count() - standing > 0
	drum.input_enabled = fighting and _player_acts()


func _player_acts() -> bool:
	var hero := port.scene.hero()
	if not is_instance_valid(hero):
		return false
	var health := player_health()
	if health != null and health.is_dead():
		return false
	if not hero.control_enabled:
		return false
	return not hero.is_stunned()


func player_health() -> Health:
	var hero := port.scene.hero()
	if not is_instance_valid(hero):
		return null
	return hero.get_node_or_null(^"Health") as Health


func _on_enemy_died(enemy: Actor, hit: HitInfo) -> void:
	var run := port.live.run
	# §8ф.4: the ones the core's fall drops are no kills of the hero's; nor the ones «Приём по записи» lays
	# down at its end.
	if hit != null and (hit.tag == HouseCore.FALL_TAG or hit.tag == Decree.DISMISS_TAG):
		return
	# Rules §8ч.2: its role's card at its first switching off.
	Archive.open_for(enemy)
	_feed(enemy)
	if port.live.state != State.FIGHT or run == null:
		return
	run.kills += 1
	_utilizer_scrap(hit)
	if port.rewards_on() and is_instance_valid(enemy) and enemy.is_elite:
		# Rules §8б.7, §8б.10: its drop - the director's.
		elite_down.emit(enemy, hit)
		return
	# §8ях.7: a copier's copy gives no scrap and no finds.
	if is_instance_valid(enemy) and enemy is Actor and (enemy as Actor).copy_share > 0.0:
		return
	loot_due.emit(enemy, hit)


## «Утилизатор» level 3 (levels.csv: «10 и +1 лома»): its kill - a danger of the room took one the hero sent
## there (Augments.utilizer_kill) - pays the run `aug/utilizer/scrap` (laid by the module's level, ModuleLevels;
## 0 below 3).
func _utilizer_scrap(hit: HitInfo) -> void:
	var scrap := roundi(Tuning.f(&"aug/utilizer/scrap", Augments.TUNING[&"aug/utilizer/scrap"]))
	var drum := port.scene.drum()
	if scrap <= 0 or drum == null or not drum.drum.module_ids().has(Augments.UTILIZER):
		return
	if Augments.utilizer_kill(hit, port.scene.hero()):
		port.add_scrap(scrap)


## «Подпитка» (rules §8м.5, §8м-feed): every enemy down in the run counts, by whatever - fists, drum, hazard, a
## kamikaze's blast; the boss is one, the warden's creeps count; a phantom of psychosis is not a resident and
## does not. Every MetaPerks.feed_every()-th heals MetaPerks.feed_heal() (no higher than the most), with the
## flash of healing (Events.player_healed) and its green «+N» over the hero (the HUD's HealSign; none when full).
func _feed(enemy: Node3D) -> void:
	var run := port.live.run
	if run == null or port.live.state == State.BASEMENT or port.live.state == State.IDLE:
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
	port.heal(MetaPerks.feed_heal())
	run.feed_healed += health.hp - before
	# The health it gave, green over his head.
	Events.heal_sign_requested.emit(port.scene.hero(), health.hp - before)


## The enemies down this run that «Подпитка» counts (§8м.5).
func feed_kills() -> int:
	return _feed_kills


## «Броня» full (rules §8м.2): as the hero leaves the shelter and as a rest starts (the rooms' enter_room).
func refill_armor() -> void:
	var hero := port.scene.hero()
	if is_instance_valid(hero) and hero.has_method(&"refill_armor"):
		hero.call(&"refill_armor")
