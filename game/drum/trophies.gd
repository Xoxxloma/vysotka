## The bosses' trophies at work (rules §8яф, §8яф.12-18; the Kadrovik's four, §8яф.22, in trophies_kadr.gd; one whose
## row names its effect - a TrophyEffect of its own file, made and driven here):
## each works while its boss's slot of the rewards' drum holds it; all passive, each goes off on an action a
## branch of the build pays for, with no timer or cap of its own. The record: §8яф.11, §8яф.17.
class_name Trophies
extends Node

## The plan changed (0 and up, no top); -1: no «Встречный план» in the slots.
signal plan_changed(plan: float)
## «Сцепка» (for its look): `enemy` coupled for `seconds` - a new one, or one held
## already whose time began again (coupled() and coupled_left() say them all).
signal coupled_one(enemy: Node3D, seconds: float)
## «Сцепка» (for its look): a blow on the coupled `from` was shared - `each` of
## damage to every one of `to` (the other coupled ones it landed on).
signal shared(from: Node3D, to: Array[Node3D], each: float)
## «Рассинхрон» (for its look): `enemy` put out of sync for `seconds` (one not out
## before; desynced() and desynced_left() say them all, a longer time too).
signal desynced_one(enemy: Node3D, seconds: float)
## «Горячий цех» (for its look): a phantom's billet thrown (HotBillet: from, at, flight).
signal billet_thrown(billet: HotBillet)

const GROUP := &"trophies"
const TUNING: Dictionary[StringName, float] = {
	## §8яф.13: a crit's puddle burns each one in it this share of the crit's blow, over its `sec`.
	&"trophy/thermo_loop/share": 0.3,
	&"trophy/thermo_loop/radius": 1.5,
	&"trophy/thermo_loop/sec": 3.0,
	## The fists' crit chance this much higher while the trophy sits in its slot.
	&"trophy/thermo_loop/crit": 0.05,
	## §8яф.13: the sweep's blow on those the strike's own arc would not reach - this share of it.
	&"trophy/ram/far": 0.5,
	&"trophy/ram/arc_deg": 140.0,
	&"trophy/ram/reach": 3.2,
	&"trophy/ram/wet_sec": 5.0,
	## The wet floor is seen this long (s) after its sweep; it slides its wet_sec all the same.
	&"trophy/ram/wet_look_sec": 1.2,
	&"trophy/ram/wet_friction": 0.67,
	## §8яф.7: how many one shot calls (those standing stay: they add up).
	&"trophy/watch_code/count": 1.0,
	&"trophy/watch_code/sec": 5.0,
	## §8яф.7: a resident's blow (× resident_scale).
	&"trophy/watch_code/damage": 5.0,
	&"trophy/watch_code/hit_every": 1.0,
	## §8яф.8: all a resident's blow inherits, together, no more than this many times.
	&"trophy/watch_code/most": 2.0,
	## The call sounds no oftener than this (s), so a fast drum does not spam it; the
	## residents come on every shot all the same.
	&"trophy/watch_code/call_sound_every": 1.5,
	## §8яф.13: coupled this long (s); this share of a blow on a coupled one among the
	## others; his dash touches a body within this of the two bodies (m; «Туполин»'s).
	&"trophy/coupling/sec": 4.0,
	&"trophy/coupling/share": 0.25,
	&"trophy/coupling/reach": 0.5,
	## §8яф.13: this share of the health a hit took comes back - once, within `window`
	## s of it, no enemy is left within `away` m of him.
	&"trophy/smoke_break/back": 0.25,
	&"trophy/smoke_break/window": 4.0,
	&"trophy/smoke_break/away": 4.0,
	&"trophy/counter_plan/per_kill": 10.0,
	&"trophy/counter_plan/scale": 2.0,
	## §8яф.18: out of sync this long (s); a blow of the hero's on one out of sync this share stronger for each flashed
	## taking in the drum, `most` at most.
	&"trophy/desync/sec": 6.0,
	&"trophy/desync/amp": 0.04,
	&"trophy/desync/most": 0.2,
	## §8яф.18: a phantom's billet - its damage (× the fists'), all within `radius` m of
	## its spot, at an enemy within `reach` m of the phantom, a push (m/s), `flight` s on its way.
	&"trophy/hot_shop/damage": 70.0,
	&"trophy/hot_shop/radius": 2.0,
	&"trophy/hot_shop/reach": 8.0,
	&"trophy/hot_shop/push": 8.0,
	&"trophy/hot_shop/flight": 0.6,
	## §8яф.22: «Росчерк» - the blow back × the third blow of a series (`fists/finisher_damage`),
	## its stun (s), the farthest the one that struck may stand (m: the
	## typist's letter answers too).
	&"trophy/sign/blow": 4.0,
	&"trophy/sign/stun": 0.5,
	&"trophy/sign/reach": 8.0,
	## «Штемпель»: the plate falls this long after the slam (s), its side (m), this
	## share of the slam's blow to all on it, its stun (s).
	&"trophy/stamp/delay": 0.3,
	&"trophy/stamp/size": 2.2,
	&"trophy/stamp/share": 0.4,
	&"trophy/stamp/stun": 0.5,
	## «Взыскание»: every this many hits of a shot on one enemy, `more` of the hit again; one body's hits count no oftener
	## than `gap` s (rules §8яяд.3: a fire's ticks, a beam's).
	&"trophy/penalty/gap": 0.5,
	&"trophy/penalty/every": 3.0,
	&"trophy/penalty/more": 1.0,
	## «Личное дело»: a sheet a this much psychosis gained in a fight; a sheet's blow (× the fists').
	&"trophy/case/per": 10.0,
	&"trophy/case/damage": 80.0,
}

const THERMO_LOOP := &"thermo_loop"
const RAM_DRIVE := &"ram_drive"
const WATCH_CODE := &"watch_code"
const COUPLING := &"coupling"
const COUNTER_PLAN := &"counter_plan"
const SMOKE_BREAK := &"smoke_break"
const DESYNC := &"desync"
const HOT_SHOP := &"hot_shop"
## §8яф.22: the Kadrovik's four (their rules: trophies_kadr.gd, KADR).
const FLOURISH := &"flourish"
const RUBBER_STAMP := &"rubber_stamp"
const PENALTY := &"penalty"
const PERSONAL_FILE := &"personal_file"
const KADR := preload("res://drum/trophies_kadr.gd")
const LAYS := preload("res://drum/trophies_lays.gd")
## What Events.trophy_worked says of a trophy: it went off; it healed; a hit
## «Перекур» owed him ran out unpaid.
const PROC := &"proc"
const HEALED := &"healed"
const LOST := &"lost"
## A plan's shot costs this much of the plan.
const PLAN_FULL := 100.0
## «Термоконтур»'s puddle burns this often (its share of the blow in steps).
const THERMO_TICK := 0.5
## The source of what the trophies lay on the hero's knobs (their rows' `lays`): this and the node's id (one a node).
const LAYS_SOURCE := "trophy_lays:%d"
## «Сцепка»'s look: its links, cuffs and flares.
const COUPLING_LOOK := preload("res://drum/coupling_look.gd")
## §8яф.18: the enemies out of sync wear the glitch's static (its look under the trophies).
const DESYNC_LOOK := preload("res://drum/desync_look.gd")
## What makes a body take more of everything: «Рассинхрон»'s share counts with the marks' (its cap).
const EXPOSED := preload("res://drum/exposed.gd")
## «Код вахты»: a resident comes this far from the hero - to his side, the next
## to his other side, the next ones round him (RESIDENT_PLACES places, by turn).
const RESIDENT_SIDE := 1.2
const RESIDENT_PLACES := 6

var _controller: DrumController
var _effects: ModuleEffects
var _player: Hero
var _health: Health
var _strike: Strike
## «Перекур»: what the hits still owe him [{"amount", "left"}].
var _owed: Array[Dictionary] = []
## «Встречный план»: 0 and up.
var _plan: float = 0.0
## What the trophies in the slots lay on the hero's knobs now: the knob -> the share added.
var _laid: Dictionary[StringName, float] = {}
## «Код вахты»: the residents called this run (their names, their places by turn);
## seconds till a call may sound again.
var _called: int = 0
var _call_sound_left: float = 0.0
## «Сцепка»: the coupled [{"id" (the enemy's instance id), "left"}], the oldest
## first; whom the dash under way has touched already (instance id -> true); its
## blow being shared now (no blow of the sharing is shared on); its look.
var _held: Array[Dictionary] = []
var _touched: Dictionary[int, bool] = {}
var _sharing: bool = false
var _chain: COUPLING_LOOK
## «Рассинхрон»: who is out of sync; the blows it adds, waiting for the next step
## [{"id" (the enemy's instance id), "amount", "raised"}] - a
## blow on an enemy is never dealt from inside that enemy's own hit.
var _desync := TrophyDesync.new()
var _added: Array[Dictionary] = []
## §8яф.22: the Kadrovik's four (made at once: setup() may come before the tree).
var _kadr: KADR = KADR.new()
## The trophies with an effect of their own, the registry's order.
var _own: Array[TrophyEffect] = []
## The room (its arena), kept for the tick's reads (§11.2); made at the first.
var _arenas: GroupList


func _init() -> void:
	_kadr.name = "KadrTrophies"
	add_child(_kadr)


func _ready() -> void:
	add_to_group(GROUP)
	for key: StringName in TUNING:
		tune(key)
	_chain = COUPLING_LOOK.new()
	add_child(_chain)
	shared.connect(func(_from: Node3D, to: Array[Node3D], _each: float) -> void: _chain.flare(to))


func _exit_tree() -> void:
	Tuning.remove_modifiers(_lays_source())
	for effect in _own:
		effect.stop()


func _physics_process(delta: float) -> void:
	advance(delta)


## Whose trophies these are: the drum, its effects and the hero.
func setup(controller: DrumController, effects: ModuleEffects, player: Hero) -> void:
	_controller = controller
	_effects = effects
	_player = player
	_strike = player.get_node_or_null(^"WeaponMount/Strike") as Strike if player != null else null
	_health = player.get_node_or_null(^"Health") as Health if player != null else null
	if controller != null:
		controller.started.connect(_on_run_started)
		controller.module_cast.connect(_on_module_cast)
		controller.slot_say = _say_slot
		DESYNC_LOOK.attach(self, controller)
	if _strike != null:
		_strike.sweep_of = _ram_sweep
		_strike.sweeping.connect(_on_sweeping)
	if _health != null:
		_health.damaged.connect(_on_damaged)
	Events.door_taken.connect(_on_door)
	Events.enemy_died.connect(_on_enemy_died)
	Events.enemy_hit.connect(_on_enemy_hit)
	Events.player_crit.connect(_on_player_crit)
	Events.drum_fired.connect(_on_drum_fired)
	Events.player_dashed.connect(_on_dashed)
	Events.room_cleared.connect(_on_room_cleared)
	Events.trophy_slots_changed.connect(_sync_lays)
	_kadr.setup(self, controller, effects, _player)
	_begin_own()


## Every trophy whose row names its effect: made for this hero, its port laid.
func _begin_own() -> void:
	if _controller == null or _player == null or _effects == null:
		return
	var port := TrophyPort.new(_player, _strike, _effects)
	port.serve(has, _room, _controller.drum.flashed_total)
	for id in ModuleDb.all_trophies():
		var effect := TrophyEffect.of(id)
		if effect != null:
			effect.begin(port)
			_own.append(effect)


## True while the rewards' drum holds the trophy `id` in its boss's slot (§8яф.2).
func has(id: StringName) -> bool:
	return is_instance_valid(_controller) and _controller.rewards() and _controller.drum.level_of(id) > 0


func tune(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## Rules §8яф.6, §8яф.22: the trophies' say on a slot of their drum (DrumController.trophy_slot's
## hook slot_say): «Встречный план»'s plan, «Личное дело»'s sheets and the most it holds now, an own effect's count.
func _say_slot(info: Dictionary) -> void:
	if not is_inside_tree():
		return
	if info["id"] == COUNTER_PLAN:
		info["plan"] = plan()
	if info["id"] == PERSONAL_FILE:
		info["count"] = sheets()
		info["count_most"] = sheets_most()
	for effect in _own:
		if effect.id == info["id"] and effect.counted().y > 0:
			info["count"] = effect.counted().x
			info["count_most"] = effect.counted().y


## §8яф.22 «Личное дело»: the sheets in the file now; the most it may hold now.
func sheets() -> int:
	return _kadr.sheets()


func sheets_most() -> int:
	return _kadr.sheets_most()


## Engineering §11: the trophies' things - the Kadrovik's plate, print and sheet, «Код вахты»'s resident, each
## own effect's look -
## drawn once a game under the floor at `at` (a room's warm-up).
static func warm(parent: Node, at: Vector3) -> void:
	KADR.warm(parent, at)
	WatchResident.warm(parent, at)
	for id in ModuleDb.all_trophies():
		var effect := TrophyEffect.of(id)
		if effect != null:
			effect.warm(parent, at)


## §8яф.22: a boss's own body - the Trio, the Brigade's workers, the Host,
## the roof's core, the Kadrovik («Штемпель»'s plate misses him).
static func boss_body(enemy: Node) -> bool:
	return enemy is Actor and (enemy as Actor).has_trait(Traits.TROPHY_BOSS)


## The trophies bound to `controller` (Stage.add_drum's); null none.
static func of(controller: DrumController) -> Trophies:
	if not is_instance_valid(controller) or not controller.is_inside_tree():
		return null
	for node in controller.get_tree().get_nodes_in_group(GROUP):
		var trophies := node as Trophies
		if trophies != null and trophies._controller == controller:
			return trophies
	return null


## One step of game time: what the trophies lay on the knobs, the call's sound, «Перекур»'s
## hits owed, «Сцепка»'s coupled and its links.
func advance(delta: float) -> void:
	if delta <= 0.0:
		return
	_sync_lays()
	_call_sound_left = maxf(_call_sound_left - delta, 0.0)
	_smoke(delta)
	_advance_coupling(delta)
	_advance_desync(delta)
	_kadr.advance(delta)
	for effect in _own:
		effect.advance(delta)


# --- what a trophy's thing inherits (§8яф.8) ---------------------------------------

## The fists' damage scale now («Карепин», «Кулаки», «Пятилетка» ... on `fists/damage_scale`).
static func fist_scale() -> float:
	return maxf(Tuning.f(&"fists/damage_scale", WeaponBase.HAND_SCALE_DEFAULT), 0.0)


## A crit by the hero's chance alone (`crit/chance`; never «Выпад»'s or «Добивание»'s
## sure one): `crit/mult`, else 1. It feeds no «Искра» (no Events.player_crit).
static func crit_roll() -> float:
	var chance := Crit.chance()
	if chance <= 0.0 or not Crit.rolls(chance):
		return 1.0
	return maxf(Crit.tuned(&"crit/mult"), 1.0)


## «Код вахты»: what a resident's blow is multiplied by - the modules' damage
## («Накал Корчатова», «Калибровка»), the fists', `crit` (crit_roll()) and the
## strength of the shot that called it (`called`: an overclocked one's, the
## plan's) - together `trophy/watch_code/most` at most.
static func resident_scale(called: float, crit: float) -> float:
	var all := ShooterEffects.damage_scale(WATCH_CODE) * fist_scale() * maxf(crit, 1.0) * maxf(called, 0.0)
	return minf(all, maxf(Tuning.f(&"trophy/watch_code/most", TUNING[&"trophy/watch_code/most"]), 0.0))


## A blow of a trophy's thing on `enemy`: the hero's (`hero`; PlayerDamage) of
## `amount`, tagged `tag`; one that was a crit (`crit` over 1, already in the
## amount) shows the crit's number over the enemy. True when it went through.
static func blow(hero: Node, enemy: Node3D, amount: float, direction: Vector3, knockback: float, tag: StringName, crit: float = 1.0) -> bool:
	var hurtbox := enemy.get_node_or_null(^"Hurtbox") as Hurtbox if is_instance_valid(enemy) else null
	if hurtbox == null:
		return false
	var landed := hurtbox.take_hit(PlayerDamage.hit(amount, HitInfo.KIND_DRUM, hero, direction, knockback, tag))
	if landed and crit > 1.0 and is_instance_valid(enemy) and enemy.is_inside_tree():
		Crit.show_number(enemy, crit)
	return landed


## §8яф.11 (the record): the trophy whose thing dealt `hit` - by its mark (the
## sweep's blows on the far ones are the strong strike's own) or its tag; &"" none.
static func of_hit(hit: HitInfo) -> StringName:
	if hit == null:
		return &""
	if hit.trophy != &"":
		return hit.trophy
	return hit.tag if ModuleDb.is_trophy(hit.tag) else &""


# --- «Перекур» -------------------------------------------------------------------

## What the hits owe him now: the health that comes back if he gets away in time.
func owed() -> float:
	var all := 0.0
	for entry in _owed:
		all += float(entry["amount"])
	return all


## The seconds the last owed hit has left, for its look on the health bar (0 none owed).
func owed_left() -> float:
	var most := 0.0
	for entry in _owed:
		most = maxf(most, float(entry["left"]))
	return most


## True while the fight goes on - the room has live enemies (DrumController.combat_active:
## the director's; this very step too: one alive, past its spawn) - and none of
## them stands within `away` m of the hero. Never after the last one's death.
func alone() -> bool:
	if not is_instance_valid(_player) or not is_instance_valid(_effects):
		return false
	if not is_instance_valid(_controller) or not _controller.combat_active:
		return false
	var enemies := _effects.targets()
	var away := tune(&"trophy/smoke_break/away")
	for enemy in enemies:
		if Flat.distance(enemy.global_position, _player.global_position) < away:
			return false
	return not enemies.is_empty()


## A hit took his health: `back` of what it took (the armour's part aside) is owed
## him for `window` s.
func _on_damaged(hit: HitInfo) -> void:
	if hit == null or not has(SMOKE_BREAK):
		return
	var back := maxf(hit.amount - hit.armor_taken, 0.0) * maxf(tune(&"trophy/smoke_break/back"), 0.0)
	if back > 0.0:
		_owed.append({"amount": back, "left": maxf(tune(&"trophy/smoke_break/window"), 0.0)})


## Asked every step while a hit owes him: the fight on and nobody within `away` m
## (alone(): a dash, a push, a neighbour's death with others still alive - whatever
## cleared the place) - all owed comes back; a hit whose `window` ran out first is lost.
func _smoke(delta: float) -> void:
	if _owed.is_empty():
		return
	if not has(SMOKE_BREAK) or _health == null or _health.is_dead():
		_owed.clear()
		return
	if alone():
		var back := owed()
		var hits := _owed.size()
		_owed.clear()
		var before := _health.hp
		_health.heal(back)
		Events.sfx.emit(&"smoke_lit", Vector3.INF)
		for i in hits:
			Events.trophy_worked.emit(SMOKE_BREAK, PROC, 1.0)
		if _health.hp > before:
			Events.trophy_worked.emit(SMOKE_BREAK, HEALED, _health.hp - before)
		return
	for index in range(_owed.size() - 1, -1, -1):
		_owed[index]["left"] = float(_owed[index]["left"]) - delta
		if float(_owed[index]["left"]) <= 0.0:
			_owed.remove_at(index)
			Events.trophy_worked.emit(SMOKE_BREAK, LOST, 1.0)


## A door: the residents stay behind, the coupled too; what the last room's hits
## owed him is gone with it.
func _on_door(_kind: StringName) -> void:
	_dismiss()
	_owed.clear()
	_uncouple()
	_desync.clear()
	_added.clear()
	_kadr.leave_room()
	for effect in _own:
		effect.leave_room()


## The room is cleared - the fight is over: what the hits still owed him is lost.
func _on_room_cleared() -> void:
	for i in _owed.size():
		Events.trophy_worked.emit(SMOKE_BREAK, LOST, 1.0)
	_owed.clear()


# --- «Встречный план» -----------------------------------------------------------

## The plan (0 and up: it has no top); -1 while no slot holds «Встречный план».
func plan() -> float:
	return _plan if has(COUNTER_PLAN) else -1.0


## §8яф.14: true for a last blow that fills the plan - a module's of the drum, its
## repeat («Дублёр» casts the module again; «Рикошет»'s own tag), a wound's it left, or a resident's
## of «Код вахты». Not the fists, the strong strike, a puddle, a passive's, a
## hazard's, a wall's, another enemy's.
static func by_shot(hit: HitInfo) -> bool:
	return ShooterEffects.is_shot(hit) or (hit != null and hit.kind == HitInfo.KIND_DRUM and hit.tag == WATCH_CODE)


func _on_enemy_died(enemy: Node3D, hit: HitInfo) -> void:
	_throw_billet(enemy, hit)
	if not has(COUNTER_PLAN) or not by_shot(hit):
		return
	var was := _plan
	_plan += maxf(tune(&"trophy/counter_plan/per_kill"), 0.0)
	# Another shot of the plan's is there (a hundred passed).
	if floorf((_plan + 0.001) / PLAN_FULL) > floorf((was + 0.001) / PLAN_FULL):
		Events.sfx.emit(&"plan_full", Vector3.INF)
	plan_changed.emit(_plan)


## The shot (before its module goes off): the plan at 100 or over - no cooldown,
## the module `scale` times as strong; 100 off the plan, the rest kept.
func _on_drum_fired(result: ShotResult) -> void:
	if not has(COUNTER_PLAN) or _plan < PLAN_FULL - 0.001:
		return
	if result.outcome != Drum.OUT_MODULE:
		return
	if is_instance_valid(_effects):
		_effects.next_scale = maxf(tune(&"trophy/counter_plan/scale"), 0.0)
	if is_instance_valid(_controller):
		_controller.cut_cooldown(_controller.cooldown_left())
	_plan = maxf(_plan - PLAN_FULL, 0.0)
	Events.trophy_worked.emit(COUNTER_PLAN, PROC, 1.0)
	plan_changed.emit(_plan)


func _on_run_started() -> void:
	_dismiss()
	_called = 0
	_call_sound_left = 0.0
	_owed.clear()
	_uncouple()
	_desync.clear()
	_added.clear()
	_kadr.start_run()
	for effect in _own:
		effect.start_run()
	_plan = 0.0
	_sync_lays()
	plan_changed.emit(plan())


# --- what they lay on the hero's knobs ---------------------------------------------

func _lays_source() -> StringName:
	return StringName(LAYS_SOURCE % get_instance_id())


## While a trophy sits in its slot the knobs of its row's `lays` are its shares higher («Термоконтур» - the fists' crit
## chance, added to it as «Глазомер»'s and «Прицел»'s are).
func _sync_lays() -> void:
	var held: Array[StringName] = _controller.drum.trophy_slots() if is_instance_valid(_controller) else []
	var want: Dictionary[StringName, float] = {}
	LAYS.lay(func(key: StringName, _op: Tuning.Op, share: float) -> void: want[key] = want.get(key, 0.0) + share, held.filter(has), TUNING)
	if want == _laid:
		return
	Tuning.remove_modifiers(_lays_source())
	_laid = want
	for key in want:
		Tuning.add_modifier(_lays_source(), key, Tuning.Op.ADD, want[key])


# --- «Термоконтур» ---------------------------------------------------------------

## A crit of the hero's landed on `enemy` (Crit: never a resident's, never a
## puddle's own burn): boiling water under it.
func _on_player_crit(enemy: Node3D, hit: HitInfo) -> void:
	if hit == null or not is_instance_valid(enemy) or not has(THERMO_LOOP):
		return
	_splash(Flat.of(enemy.global_position), hit.dealt())


## Boiling water at `at`: a puddle giving, over its whole time, `share` of the blow
## of `amount` that splashed it - each tick's part divided among the enemies in it
## then. It strikes through PlayerDamage, and the blow's amount has the hero's damage
## scale in it already - it is taken out here, not laid twice.
func _splash(at: Vector3, amount: float) -> void:
	var sec := tune(&"trophy/thermo_loop/sec")
	var scale := PlayerDamage.scale()
	if amount <= 0.0 or sec <= 0.0 or scale <= 0.0:
		return
	var tick := maxf(tune(&"trophy/thermo_loop/share"), 0.0) * amount * minf(THERMO_TICK / sec, 1.0) / scale
	Events.sfx.emit(&"thermo_splash", at)
	var puddle := WaterPuddle.new().setup(_player, at, tune(&"trophy/thermo_loop/radius"), sec)
	puddle.burns_enemies(tick, THERMO_TICK, THERMO_LOOP).divided()
	_room().add_child(puddle)
	Events.trophy_worked.emit(THERMO_LOOP, PROC, 1.0)


## Where the trophies' things go: the room's own geometry - gone with the room, where the arena outlives every door of
## the run -, else the hero's parent.
func _room() -> Node:
	if _arenas == null:
		_arenas = GroupList.new(get_tree(), Groups.ARENA)
	var arena := _arenas.first() as Arena
	if arena != null:
		return arena.room_node()
	return _player.get_parent() if is_instance_valid(_player) and _player.get_parent() != null else self


# --- «Таран-привод» ----------------------------------------------------------------

## Strike.sweep_of, asked as a windup begins: the sweep its blow goes as - {} with
## no «Таран-привод» in the slots. Every strong strike: no pause of its own.
func _ram_sweep() -> Dictionary:
	if not has(RAM_DRIVE):
		return {}
	return {"reach": tune(&"trophy/ram/reach"), "arc_deg": tune(&"trophy/ram/arc_deg"), "far": tune(&"trophy/ram/far"), "trophy": RAM_DRIVE}


## The sweep comes out along `aim` (before its hits): its floor wet, its look
## (§8яб.8 with §8яд.5в: a wide grey-white wet sheen, splashes, mist).
func _on_sweeping(aim: Vector3) -> void:
	if not is_instance_valid(_player):
		return
	var centre := Flat.of(_player.global_position)
	var reach := tune(&"trophy/ram/reach")
	var arc := tune(&"trophy/ram/arc_deg")
	var wet := WetFloor.new().setup(centre, aim, reach, arc, tune(&"trophy/ram/wet_sec"), tune(&"trophy/ram/wet_friction"))
	_room().add_child(wet.seen_for(tune(&"trophy/ram/wet_look_sec")))
	if is_instance_valid(_effects):
		ChamberFx.swing(_effects, centre, aim, reach, deg_to_rad(arc) * 0.5)
		ChamberFx.splash(_effects, centre, aim, reach)
	Events.sfx.emit(&"ram_shot", centre)
	Events.trophy_worked.emit(RAM_DRIVE, PROC, 1.0)


# --- «Сцепка» ----------------------------------------------------------------------

## True when the hero's body touches `enemy`'s in a dash: their middles within
## the two bodies and `reach` (flat) - as «Туполин» strikes (DashUpgrades).
static func dash_touches(hero: Node3D, enemy: Node3D, reach: float) -> bool:
	if not is_instance_valid(hero) or not is_instance_valid(enemy):
		return false
	var body := (enemy as Enemy).body_radius if enemy is Enemy else Player.BODY_RADIUS
	return Flat.distance(hero.global_position, enemy.global_position) <= body + Player.BODY_RADIUS + reach


## The enemies coupled now (alive, in the room), the oldest first.
func coupled() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for entry in _held:
		var enemy := _coupled_node(int(entry["id"]))
		if enemy != null:
			out.append(enemy)
	return out


## Seconds `enemy` stays coupled (0: it is not).
func coupled_left(enemy: Node3D) -> float:
	for entry in _held:
		if is_instance_valid(enemy) and int(entry["id"]) == enemy.get_instance_id():
			return maxf(float(entry["left"]), 0.0)
	return 0.0


## The coupled one of instance `id` still there to hold: alive and in the tree; null gone.
static func _coupled_node(id: int) -> Node3D:
	var enemy := instance_from_id(id) as Node3D
	if not is_instance_valid(enemy) or enemy.is_queued_for_deletion() or not enemy.is_inside_tree():
		return null
	# The Actor's own Health (§11.2): a coupled one is a live target (ModuleEffects.targets), its Health child.
	var actor := enemy as Actor
	var health: Health = actor.health if actor != null else null
	return null if health != null and health.is_dead() else enemy


## The coupled ones' time; his dash under way couples those his body touches; the links.
func _advance_coupling(delta: float) -> void:
	if not has(COUPLING):
		if not _held.is_empty():
			_uncouple()
		_touched.clear()
		return
	for index in range(_held.size() - 1, -1, -1):
		_held[index]["left"] = float(_held[index]["left"]) - delta
		if float(_held[index]["left"]) <= 0.0 or _coupled_node(int(_held[index]["id"])) == null:
			_held.remove_at(index)
	if is_instance_valid(_player) and _player.is_dashing():
		_couple_touched()
	else:
		_touched.clear()
	_show_links()


## A dash begins: whom the last one touched may be touched - coupled `sec` - again.
func _on_dashed() -> void:
	_touched.clear()


## His dash under way: every enemy his body touches, not yet touched in this dash,
## coupled `sec` (one coupled already: `sec` again). The chain's sound once a dash.
func _couple_touched() -> void:
	if not is_instance_valid(_effects):
		return
	var reach := tune(&"trophy/coupling/reach")
	for enemy in _effects.targets():
		var id := enemy.get_instance_id()
		if _touched.has(id) or not dash_touches(_player, enemy, reach):
			continue
		if _touched.is_empty():
			Events.sfx.emit(&"coupling_shot", Flat.of(_player.global_position))
		_touched[id] = true
		var sec := maxf(tune(&"trophy/coupling/sec"), 0.0)
		var known := false
		for entry in _held:
			if int(entry["id"]) == id:
				entry["left"] = sec
				known = true
		if not known:
			_held.append({"id": id, "left": sec})
		Events.trophy_worked.emit(COUPLING, PROC, 1.0)
		coupled_one.emit(enemy, sec)


## A blow landed on an enemy. The hero's (not one a trophy added: «Сцепка»'s share,
## «Рассинхрон»'s added blow are never added to nor shared on): «Рассинхрон» adds
## to it on one out of sync and puts one a shot hit out of sync;
## «Сцепка» shares it from a coupled one.
func _on_enemy_hit(enemy: Node3D, hit: HitInfo) -> void:
	if _sharing or hit == null or hit.tag == COUPLING or hit.tag == DESYNC:
		return
	if not is_instance_valid(_player) or hit.source != _player or not is_instance_valid(enemy):
		return
	_desync_hit(enemy, hit)
	_share(enemy, hit)


## «Сцепка»: `share` of the hero's blow `hit` on the coupled `enemy` among the other
## coupled ones in equal parts, as his blow with no push and no crit.
func _share(enemy: Node3D, hit: HitInfo) -> void:
	if _held.size() < 2 or not has(COUPLING):
		return
	var others := coupled()
	if not others.has(enemy):
		return
	others.erase(enemy)
	var each := maxf(tune(&"trophy/coupling/share"), 0.0) * hit.dealt() / float(maxi(others.size(), 1))
	if others.is_empty() or each <= 0.0:
		return
	_sharing = true
	var took: Array[Node3D] = []
	for other in others:
		var hurtbox := other.get_node_or_null(^"Hurtbox") as Hurtbox
		# The blow's amount has the hero's damage scale in it: not laid twice.
		var part := HitInfo.make(each, HitInfo.KIND_DRUM, _player, Vector3.ZERO, 0.0, COUPLING)
		part.over_time = hit.over_time
		if hurtbox != null and hurtbox.take_hit(part):
			took.append(other)
	_sharing = false
	if not took.is_empty():
		shared.emit(enemy, took, each)


## Nobody coupled, no link (a door, a new run, the trophy gone).
func _uncouple() -> void:
	_held.clear()
	_touched.clear()
	_show_links()


## Its look (CouplingLook): the coupled ones, the oldest first, and the share of
## each one's time left - under the hero's effects, not the room.
func _show_links() -> void:
	if _chain == null:
		return
	var ends := coupled()
	var lefts: Array[float] = []
	var sec := maxf(tune(&"trophy/coupling/sec"), 0.001)
	for enemy in ends:
		lefts.append(clampf(coupled_left(enemy) / sec, 0.0, 1.0))
	var holder: Node = _effects if is_instance_valid(_effects) else _room()
	_chain.sync(ends, lefts, holder if is_inside_tree() else null)


# --- «Рассинхрон» ------------------------------------------------------------------

## The enemies out of sync now.
func desynced() -> Array[Node3D]:
	return _desync.all()


## Seconds `enemy` stays out of sync (0: it is not).
func desynced_left(enemy: Node3D) -> float:
	return _desync.left(enemy)


## The hero's blow `hit` landed on `enemy`: one out of sync already - `amp` of the
## blow more for each flashed taking in the drum, kept for the next step (a blow dealt
## from inside the enemy's own hit would end its death twice); a shot's blow - out of
## sync for `sec` from now (the blow that puts it out is not itself the stronger for it).
## Nothing flashed: nobody is put out.
func _desync_hit(enemy: Node3D, hit: HitInfo) -> void:
	if not has(DESYNC):
		return
	var flashed := _controller.drum.flashed_total()
	if _desync.is_out(enemy):
		var more := EXPOSED.beside(hit, minf(tune(&"trophy/desync/amp") * flashed, tune(&"trophy/desync/most")))
		if more > 0.0:
			_added.append({"id": enemy.get_instance_id(), "amount": more, "raised": hit.raised, "over_time": hit.over_time})
	if flashed > 0 and ShooterEffects.is_shot(hit):
		var sec := tune(&"trophy/desync/sec")
		if _desync.mark(enemy, sec):
			Events.trophy_worked.emit(DESYNC, PROC, 1.0)
			# Its glitch's sound, the robot's stutter (several at once merge: SfxPlayer).
			Events.sfx.emit(&"desync_hit", Flat.of(enemy.global_position))
			desynced_one.emit(enemy, sec)


## The blows «Рассинхрон» added since the last step, dealt (the amount has the
## hero's damage scale in it: not laid twice); the ones out of sync, their time.
func _advance_desync(delta: float) -> void:
	var added := _added
	_added = []
	for entry in added:
		var enemy := TrophyDesync.alive_of(int(entry["id"]))
		var hurtbox := enemy.get_node_or_null(^"Hurtbox") as Hurtbox if enemy != null else null
		if hurtbox != null:
			var blow_added := HitInfo.make(float(entry["amount"]), HitInfo.KIND_DRUM, _player, Vector3.ZERO, 0.0, DESYNC)
			blow_added.raised = entry["raised"]
			blow_added.over_time = entry["over_time"]
			hurtbox.take_hit(blow_added)
	_desync.advance(delta)
	if not has(DESYNC) and not _desync.all().is_empty():
		_desync.clear()


# --- «Горячий цех» -----------------------------------------------------------------

## An enemy died: a phantom the hero killed (his blow the last: the fists, a shot,
## a resident, a puddle, a billet) throws a hot billet at the nearest real enemy
## within `reach` m of it; none there - no billet.
func _throw_billet(enemy: Node3D, hit: HitInfo) -> void:
	if hit == null or not is_instance_valid(enemy) or not Phantom.is_phantom(enemy) or not has(HOT_SHOP):
		return
	if not is_instance_valid(_player) or hit.source != _player or not is_instance_valid(_effects):
		return
	var from := Flat.of(enemy.global_position)
	var best := tune(&"trophy/hot_shop/reach")
	var target: Node3D = null
	for other in _effects.targets():
		if other == enemy or Phantom.is_phantom(other):
			continue
		var distance := Flat.distance(other.global_position, from)
		if distance <= best:
			best = distance
			target = other
	if target == null:
		return
	var billet := HotBillet.new().setup(_player, from, target.global_position, tune(&"trophy/hot_shop/flight"),
		tune(&"trophy/hot_shop/radius"), tune(&"trophy/hot_shop/damage"), tune(&"trophy/hot_shop/push")).thrown_by(enemy)
	_room().add_child(billet)
	# The throw's sound, the Brigade's billet's toss (its landing hot_bar_land).
	Events.sfx.emit(&"hot_shop_throw", from)
	Events.trophy_worked.emit(HOT_SHOP, PROC, 1.0)
	billet_thrown.emit(billet)


# --- «Код вахты» ----------------------------------------------------------------

## The residents fighting for the hero now.
func residents() -> Array[WatchResident]:
	var out: Array[WatchResident] = []
	for node in get_tree().get_nodes_in_group(WatchResident.GROUP):
		var resident := node as WatchResident
		if resident != null and not resident.is_queued_for_deletion():
			out.append(resident)
	return out


## A module fired (after ModuleEffects cast it: its strength is the shot's own) -
## «Код вахты» calls the residents. A misfire calls nobody.
func _on_module_cast(_id: StringName) -> void:
	if has(WATCH_CODE):
		_call_residents(_effects.shot_scale() if is_instance_valid(_effects) else 1.0)


## `count` more by the hero for `sec` s, striking with the strength of this shot
## (`called`); those standing stay as they are - the residents add up.
func _call_residents(called: float = 1.0) -> void:
	if not is_instance_valid(_player):
		return
	# No oftener than `call_sound_every`.
	if _call_sound_left <= 0.0:
		_call_sound_left = maxf(tune(&"trophy/watch_code/call_sound_every"), 0.0)
		Events.sfx.emit(&"watch_call", _player.global_position)
	Events.trophy_worked.emit(WATCH_CODE, PROC, 1.0)
	var sec := tune(&"trophy/watch_code/sec")
	var aim := Vector3.FORWARD
	var way := _player.get_aim_direction()
	way.y = 0.0
	if way.length() > 0.01:
		aim = way.normalized()
	var side := aim.cross(Vector3.UP).normalized()
	for i in maxi(roundi(tune(&"trophy/watch_code/count")), 0):
		var place := _called % RESIDENT_PLACES
		_called += 1
		var resident := WatchResident.new()
		resident.name = "Resident%d" % _called
		resident.life = sec
		resident.damage = tune(&"trophy/watch_code/damage")
		resident.hit_every = tune(&"trophy/watch_code/hit_every")
		resident.called = called
		resident.hero = _player
		resident.effects = _effects
		# Its place by turn: the standing ones' differ (WatchResident keeps it round
		# its target and round the hero).
		resident.place = place
		# His side, his other side, then round him: no two called in a row on one spot.
		var at := Flat.of(_player.global_position) + place_side(place, side) * RESIDENT_SIDE
		_room().add_child(resident)
		resident.global_position = at


## «Код вахты»: the way to place `place` of RESIDENT_PLACES round somebody, a unit -
## `side` (his side: a unit) the first, his other side the second, the next ones
## round him by 60 degrees.
static func place_side(place: int, side: Vector3 = Vector3.RIGHT) -> Vector3:
	var index := posmod(place, RESIDENT_PLACES)
	return side.rotated(Vector3.UP, deg_to_rad(60.0 * float(index >> 1) + 180.0 * float(index % 2)))


## A door: the residents stay behind.
func _dismiss() -> void:
	if not is_inside_tree():
		return
	for resident in residents():
		resident.queue_free()
