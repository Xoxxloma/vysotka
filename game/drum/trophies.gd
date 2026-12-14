## Rules §8яф (task 55; §8щ, task 21, before it): the bosses' trophies at work
## (ModuleDb.TROPHY_ROWS) - each while its boss's slot of the rewards' drum holds
## it (has(); Drum.trophy_slots: four slots outside the chambers). All six are
## passive: none fires, none misfires, none is aimed. What a trophy makes strikes
## as the hero does and takes his multipliers as it strikes (§8яф.8, the author:
## «урон который повышает героя распространяется и на призванного крипа»).
## Numbers are knobs `trophy/<id>/...`. Bound by Stage.add_drum to the drum, its
## effects and the hero, like Augments; time moves through advance(), which
## _physics_process calls, so it stands while the tree is paused. In the group
## GROUP: the drum's widget reads a slot through DrumController.trophy_slot.
##
## - «Термоконтур» (the Trio's cook's): every `every`-th swing of the fists that
##   hits splashes boiling water round the hero - a puddle of `radius` for `sec`
##   (WaterPuddle.burns_enemies, steam, no red) burning the enemies in it `dps`
##   a second × the fists' damage scale as it splashed, × the crit's when a hit
##   of that swing was a crit; never the hero;
## - «Таран-привод» (her cleaner's): no oftener than once in `every` s the strong
##   strike, charged or not, goes as a sweep (Strike.sweep_of) - `arc_deg` and
##   `reach`, each one in it the blow's damage × `scale` and the blow's push - its
##   floor wet `wet_sec` (WetFloor: a push over it slides half as far again,
##   `wet_friction`); the pause begins as the sweep comes out;
## - «Код вахты» (her watchwoman's; the author, 14 Dec: «понизить до 1 союзника
##   но убрать потолок»): every module's shot of the drum (not a misfire) calls
##   `count` resident (WatchResident) by the hero for `sec` s - they add up: those
##   standing keep their own time and strength, no cap on how many, each a place
##   of its own of RESIDENT_PLACES (place_side); the call's sound no oftener than
##   `call_sound_every`; a blow of
##   `damage` each `hit_every` s at the nearest enemy, never the hero - × the
##   modules' damage, the fists', a crit by his chance and the strength of the
##   shot that called it, `most` times at most (resident_scale); gone at a door;
## - «Сцепка» (the Brigade's): no oftener than once in `every` s his dash throws a
##   chain on up to `targets` enemies in the lane `length` x `width` along it from
##   where it began (the nearest first; none there: no chain, no pause), pulled
##   to their middle - after `hit_sec` each takes `damage` × the fists' damage, a
##   crit by his chance, and is stunned `stun` s;
## - «Перекур» (the Brigade's): in a fight, `quiet` seconds with no damage taken
##   (§8щ.6: hitting allowed) and the hero heals `heal` a second - `rest_most` of
##   his most health from a rest to a rest (DrumController.rested: a rest, the
##   stairs, the rest before a boss; a door gives none of it back);
## - «Встречный план» (the Brigade's): every enemy switched off adds `per_kill`
##   to the plan (to 100); full, the next module's shot costs no cooldown and
##   hurts `scale` times (ModuleEffects.next_scale), the plan back to 0.
## The record (§8яф.11): Events.trophy_worked - each time one goes off, each
## point «Перекур» heals; its blows are known by their tag (or HitInfo.trophy).
class_name Trophies
extends Node

## The plan changed (0..100); -1: no «Встречный план» in the slots.
signal plan_changed(plan: float)

const GROUP := &"trophies"
const TUNING: Dictionary[StringName, float] = {
	&"trophy/thermo_loop/every": 4.0,
	&"trophy/thermo_loop/radius": 2.0,
	&"trophy/thermo_loop/sec": 3.0,
	&"trophy/thermo_loop/dps": 8.0,
	## §8яф.7: the sweep no oftener than this (s), the blow's damage in it times `scale`.
	&"trophy/ram/every": 4.0,
	&"trophy/ram/scale": 1.5,
	&"trophy/ram/arc_deg": 140.0,
	&"trophy/ram/reach": 4.0,
	&"trophy/ram/wet_sec": 5.0,
	&"trophy/ram/wet_friction": 0.67,
	## §8яф.7: how many one shot calls (those standing stay: they add up).
	&"trophy/watch_code/count": 1.0,
	&"trophy/watch_code/sec": 5.0,
	## §8яф.7 (the lead, 14 Dec: at 6 the author's shooter's build still got +25 % of them): 5.
	&"trophy/watch_code/damage": 5.0,
	&"trophy/watch_code/hit_every": 1.0,
	## §8яф.8: all a resident's blow inherits, together, no more than this many times
	## (the author, 14 Dec: two allies for 5 s in a shooter's build - «не сильно жестко?»: 2, was 3).
	&"trophy/watch_code/most": 2.0,
	## Task 55 (the lead: a call's sound on every shot of a fast drum): the call sounds
	## no oftener than this (s); the residents come on every shot all the same.
	&"trophy/watch_code/call_sound_every": 1.5,
	## §8яф.7: the chain no oftener than this (s).
	&"trophy/coupling/every": 6.0,
	&"trophy/coupling/targets": 3.0,
	&"trophy/coupling/length": 9.0,
	&"trophy/coupling/width": 3.0,
	&"trophy/coupling/hit_sec": 0.3,
	&"trophy/coupling/damage": 15.0,
	&"trophy/coupling/stun": 1.0,
	&"trophy/smoke_break/quiet": 2.0,
	&"trophy/smoke_break/heal": 3.0,
	## §8яф.7: healed from a rest to a rest - this share of his most health at most.
	&"trophy/smoke_break/rest_most": 0.2,
	&"trophy/counter_plan/per_kill": 10.0,
	&"trophy/counter_plan/scale": 2.0,
}

const THERMO_LOOP := &"thermo_loop"
const RAM_DRIVE := &"ram_drive"
const WATCH_CODE := &"watch_code"
const COUPLING := &"coupling"
const COUNTER_PLAN := &"counter_plan"
const SMOKE_BREAK := &"smoke_break"
## What Events.trophy_worked says of a trophy: it went off; it healed.
const PROC := &"proc"
const HEALED := &"healed"
## The plan's full.
const PLAN_FULL := 100.0
## «Термоконтур»'s puddle burns this often (its dps in steps).
const THERMO_TICK := 0.5
## «Сцепка»: the pull no faster than this; its chain seen this long, this thick.
const COUPLING_PULL_MOST := 20.0
const CHAIN_SEC := 0.4
## The lead's look of «Сцепка»'s chain (task 23): thick enough to read from the
## camera (the Brigade's links are 0.22 across), a glow round it pulsing while it
## pulls (GLOW_HZ; §8яд.5в: steel and a cold white sheen, no teal), the links
## following the ones it holds.
const CHAIN_THICK := 0.16
const CHAIN_GLOW := 0.36
## §8яд.5в: the cold white sheen stronger than the teal's was (0.3) - the steel reads by it.
const GLOW_ALPHA := 0.5
const GLOW_HZ := 9.0
## «Код вахты»: a resident comes this far from the hero - to his side, the next
## to his other side, the next ones round him (RESIDENT_PLACES places, by turn).
const RESIDENT_SIDE := 1.2
const RESIDENT_PLACES := 6

var _controller: DrumController
var _effects: ModuleEffects
var _player: Node3D
var _health: Health
var _fists: Fists
var _strike: Strike
## «Перекур»: seconds since the last damage taken; healed since the last rest;
## the heal's part not given yet (whole points only).
var _quiet: float = 0.0
var _smoked: float = 0.0
var _smoke_part: float = 0.0
## «Встречный план»: 0..100.
var _plan: float = 0.0
## «Термоконтур»: the swings that hit, counted; a hit of the swing now resolving was a crit.
var _hits: int = 0
var _swing_crit: bool = false
## §8яф.7: seconds till «Таран-привод»'s next sweep, till «Сцепка»'s next chain.
var _ram_left: float = 0.0
var _coupling_left: float = 0.0
## «Код вахты»: the residents called this run (their names, their places by turn);
## seconds till a call may sound again.
var _called: int = 0
var _call_sound_left: float = 0.0
## «Сцепка»: the chains pulling now [{"targets", "left", "middle"}]; the links seen [{"node", "left"}].
var _pulls: Array[Dictionary] = []
var _links: Array[Dictionary] = []


func _ready() -> void:
	add_to_group(GROUP)
	for key: StringName in TUNING:
		tune(key)


func _physics_process(delta: float) -> void:
	advance(delta)


## Whose trophies these are: the drum, its effects and the hero.
func setup(controller: DrumController, effects: ModuleEffects, player: Node3D) -> void:
	_controller = controller
	_effects = effects
	_player = player
	_fists = player.get_node_or_null(^"WeaponMount/Fists") as Fists if player != null else null
	_strike = player.get_node_or_null(^"WeaponMount/Strike") as Strike if player != null else null
	_health = player.get_node_or_null(^"Health") as Health if player != null else null
	if controller != null:
		controller.started.connect(_on_run_started)
		controller.module_cast.connect(_on_module_cast)
		controller.rested.connect(_on_rest)
	if _fists != null:
		_fists.hit_landed.connect(_on_fist_landed)
		_fists.swing_resolved.connect(_on_swing_resolved)
	if _strike != null:
		_strike.sweep_of = _ram_sweep
		_strike.sweeping.connect(_on_sweeping)
	if _health != null:
		_health.damaged.connect(_on_damaged)
	Events.door_taken.connect(_on_door)
	Events.enemy_died.connect(_on_enemy_died)
	Events.drum_fired.connect(_on_drum_fired)
	Events.player_dashed.connect(_on_dashed)


## True while the rewards' drum holds the trophy `id` in its boss's slot (§8яф.2).
func has(id: StringName) -> bool:
	return is_instance_valid(_controller) and _controller.rewards() and _controller.drum.has_trophy(id)


func tune(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## Rules §8яф.6 (task 55): slot `index` of `controller`'s drum for the widget -
## {id (&"" an empty one), boss (whose slot: &"trio", &"brigade"; &"" none yet),
## locked (the game has no boss of that tier yet), ready (0..1 till its trophy
## may go off again; 1 with no pause of its own), plan (0..100 «Встречный
## план»'s, else -1)}. An index outside the slots: an empty locked one.
static func slot_info(controller: DrumController, index: int) -> Dictionary:
	var slots: Array[StringName] = controller.trophy_slots() if is_instance_valid(controller) else ([] as Array[StringName])
	var id: StringName = slots[index] if index >= 0 and index < slots.size() else ModuleDb.NONE
	var boss := ModuleDb.slot_boss(index) if index >= 0 and index < slots.size() else &""
	var out := {"id": id, "boss": boss, "locked": boss == &"", "ready": 1.0, "plan": -1.0}
	var trophies := of(controller)
	if trophies != null and id != ModuleDb.NONE:
		out["ready"] = trophies.ready_share(id)
		out["plan"] = trophies.plan() if id == COUNTER_PLAN else -1.0
	return out


## The trophies bound to `controller` (Stage.add_drum's); null none.
static func of(controller: DrumController) -> Trophies:
	if not is_instance_valid(controller) or not controller.is_inside_tree():
		return null
	for node in controller.get_tree().get_nodes_in_group(GROUP):
		var trophies := node as Trophies
		if trophies != null and trophies._controller == controller:
			return trophies
	return null


## §8яф.6: 0..1 till trophy `id` may go off again («Таран-привод»'s and «Сцепка»'s
## pause: 0 as it went off, 1 ready); 1 for one with no pause.
func ready_share(id: StringName) -> float:
	match id:
		RAM_DRIVE:
			return _share_gone(_ram_left, tune(&"trophy/ram/every"))
		COUPLING:
			return _share_gone(_coupling_left, tune(&"trophy/coupling/every"))
	return 1.0


static func _share_gone(left: float, whole: float) -> float:
	return 1.0 if whole <= 0.0 else clampf(1.0 - left / whole, 0.0, 1.0)


## One step of game time: the pauses, «Перекур»'s quiet and its heal, «Сцепка»'s pull.
func advance(delta: float) -> void:
	if delta <= 0.0:
		return
	_ram_left = maxf(_ram_left - delta, 0.0)
	_coupling_left = maxf(_coupling_left - delta, 0.0)
	_call_sound_left = maxf(_call_sound_left - delta, 0.0)
	_smoke(delta)
	_advance_pulls(delta)


# --- what a trophy's thing inherits (§8яф.8) ---------------------------------------

## The fists' damage scale now («Карепин», «Кулаки», «Пятилетка» ... on `fists/damage_scale`).
static func fist_scale() -> float:
	return maxf(Tuning.f(&"fists/damage_scale", Fists.TUNING[&"fists/damage_scale"]), 0.0)


## A crit by the hero's chance alone (`crit/chance`; never «Выпад»'s or «Добивание»'s
## sure one): `crit/mult`, else 1. It feeds no «Искра» (no Events.player_crit).
static func crit_roll() -> float:
	var chance := clampf(Crit.tuned(&"crit/chance"), 0.0, 1.0)
	if chance <= 0.0 or Crit.rng.randf() >= chance:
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
## sweep's blows are the strong strike's own) or its tag; &"" none.
static func of_hit(hit: HitInfo) -> StringName:
	if hit == null:
		return &""
	if hit.trophy != &"":
		return hit.trophy
	return hit.tag if ModuleDb.is_trophy(hit.tag) else &""


# --- «Перекур» -------------------------------------------------------------------

## Healed by «Перекур» since the last rest.
func smoked() -> float:
	return _smoked


## Seconds of quiet now (no damage taken).
func quiet() -> float:
	return _quiet


## What «Перекур» may heal from a rest to a rest: `rest_most` of his most health.
func smoke_most() -> float:
	return maxf(tune(&"trophy/smoke_break/rest_most"), 0.0) * (_health.max_hp if _health != null else 0.0)


func _smoke(delta: float) -> void:
	var before := _quiet
	_quiet += delta
	if not has(SMOKE_BREAK) or _health == null or _health.is_dead():
		_smoke_part = 0.0
		return
	# In a fight only: a break from it (a cleared room asks no break).
	if not is_instance_valid(_controller) or not _controller.combat_active:
		_smoke_part = 0.0
		return
	# Task 47.7b (No. 45): the quiet's seconds past - the break begins.
	if before < tune(&"trophy/smoke_break/quiet") and _quiet >= tune(&"trophy/smoke_break/quiet"):
		Events.sfx.emit(&"smoke_break", Vector3.INF)
		Events.trophy_worked.emit(SMOKE_BREAK, PROC, 1.0)
	# The time past the quiet's seconds heals, none before them.
	var over := _quiet - maxf(before, tune(&"trophy/smoke_break/quiet"))
	if over <= 0.0:
		return
	var left := smoke_most() - _smoked
	if left <= 0.0 or _health.hp >= _health.max_hp:
		return
	_smoke_part += tune(&"trophy/smoke_break/heal") * over
	var whole := minf(floorf(_smoke_part), left)
	if whole < 1.0:
		return
	_smoke_part -= whole
	var hp_before := _health.hp
	_health.heal(whole)
	_smoked += _health.hp - hp_before
	if _health.hp > hp_before:
		Events.trophy_worked.emit(SMOKE_BREAK, HEALED, _health.hp - hp_before)


func _on_damaged(_hit: HitInfo) -> void:
	_quiet = 0.0


## A door: the residents stay behind; the quiet begins again. «Перекур»'s store is
## a rest's to give back, not a door's (§8яф.7).
func _on_door(_kind: StringName) -> void:
	_dismiss()
	_smoke_part = 0.0
	_quiet = 0.0


## A rest (a rest room, the stairs, the rest before a boss): «Перекур»'s store whole again.
func _on_rest() -> void:
	_smoked = 0.0
	_smoke_part = 0.0


# --- «Встречный план» -----------------------------------------------------------

## The plan (0..100); -1 while no slot holds «Встречный план».
func plan() -> float:
	return _plan if has(COUNTER_PLAN) else -1.0


func _on_enemy_died(_enemy: Node3D, _hit: HitInfo) -> void:
	if not has(COUNTER_PLAN):
		return
	var was := _plan
	_plan = minf(_plan + tune(&"trophy/counter_plan/per_kill"), PLAN_FULL)
	if was < PLAN_FULL and _plan >= PLAN_FULL:
		Events.sfx.emit(&"plan_full", Vector3.INF)  # Task 47.7b, No. 44.
	plan_changed.emit(_plan)


## The shot (before its module goes off): the plan full - no cooldown, the
## module `scale` times as strong; the plan back to 0.
func _on_drum_fired(result: Dictionary) -> void:
	if not has(COUNTER_PLAN) or _plan < PLAN_FULL - 0.001:
		return
	if result.get("outcome", &"") != Drum.OUT_MODULE:
		return
	if is_instance_valid(_effects):
		_effects.next_scale = maxf(tune(&"trophy/counter_plan/scale"), 0.0)
	if is_instance_valid(_controller):
		_controller.cut_cooldown(_controller.cooldown_left(), 0.0)
	_plan = 0.0
	Events.trophy_worked.emit(COUNTER_PLAN, PROC, 1.0)
	plan_changed.emit(_plan)


func _on_run_started() -> void:
	_dismiss()
	_called = 0
	_hits = 0
	_swing_crit = false
	_pulls.clear()
	_ram_left = 0.0
	_coupling_left = 0.0
	_call_sound_left = 0.0
	_quiet = 0.0
	_smoked = 0.0
	_smoke_part = 0.0
	_plan = 0.0
	plan_changed.emit(plan())


# --- «Термоконтур» ---------------------------------------------------------------

## A hit of the swing now resolving landed (before swing_resolved): a crit is remembered.
func _on_fist_landed(_hurtbox: Hurtbox, hit: HitInfo) -> void:
	if hit != null and hit.crit:
		_swing_crit = true


func _on_swing_resolved(hits: int, _kills: int) -> void:
	var crit := _swing_crit
	_swing_crit = false
	if hits > 0 and has(THERMO_LOOP):
		_hits += 1
		if _hits % maxi(roundi(tune(&"trophy/thermo_loop/every")), 1) == 0:
			_splash(maxf(Crit.tuned(&"crit/mult"), 1.0) if crit else 1.0)


## Boiling water round the hero: a puddle burning the enemies in it with the
## strength of the fist that splashed it (its scale now, `crit` its crit's).
func _splash(crit: float = 1.0) -> void:
	if not is_instance_valid(_player):
		return
	var at := Vector3(_player.global_position.x, 0.0, _player.global_position.z)
	Events.sfx.emit(&"thermo_splash", at)  # Task 47.7b, No. 42.
	var puddle := WaterPuddle.new().setup(_player, at, tune(&"trophy/thermo_loop/radius"), tune(&"trophy/thermo_loop/sec"))
	puddle.burns_enemies(tune(&"trophy/thermo_loop/dps") * THERMO_TICK * fist_scale() * crit, THERMO_TICK, THERMO_LOOP)
	_room().add_child(puddle)
	Events.trophy_worked.emit(THERMO_LOOP, PROC, 1.0)


## Where the trophies' things go: the room (its arena), else the hero's parent.
func _room() -> Node:
	var arena := get_tree().get_first_node_in_group(Enemy.ARENA_GROUP)
	if arena != null:
		return arena
	return _player.get_parent() if is_instance_valid(_player) and _player.get_parent() != null else self


# --- «Таран-привод» ----------------------------------------------------------------

## Strike.sweep_of, asked as a windup begins: the sweep its blow goes as - {} with
## no «Таран-привод» in the slots or its pause still on.
func _ram_sweep() -> Dictionary:
	if not has(RAM_DRIVE) or _ram_left > 0.0:
		return {}
	return {"reach": tune(&"trophy/ram/reach"), "arc_deg": tune(&"trophy/ram/arc_deg"), "scale": tune(&"trophy/ram/scale"), "trophy": RAM_DRIVE}


## The sweep comes out along `aim` (before its hits): the pause begins, its floor
## wet, its look (§8яб.8 with §8яд.5в: a wide grey-white wet sheen, splashes, mist).
func _on_sweeping(aim: Vector3) -> void:
	_ram_left = maxf(tune(&"trophy/ram/every"), 0.0)
	if not is_instance_valid(_player):
		return
	var centre := Enemy.flat(_player.global_position)
	var reach := tune(&"trophy/ram/reach")
	var arc := tune(&"trophy/ram/arc_deg")
	_room().add_child(WetFloor.new().setup(centre, aim, reach, arc, tune(&"trophy/ram/wet_sec"), tune(&"trophy/ram/wet_friction")))
	if is_instance_valid(_effects):
		ChamberFx.swing(_effects, centre, aim, reach, deg_to_rad(arc) * 0.5)
		ChamberFx.splash(_effects, centre, aim, reach)
	Events.sfx.emit(&"ram_shot", centre)
	Events.trophy_worked.emit(RAM_DRIVE, PROC, 1.0)


# --- «Сцепка» ----------------------------------------------------------------------

## His dash begins: «Сцепка»'s chain along it from where he stands - with its
## pause over and somebody in the lane (else no chain, the pause not begun).
func _on_dashed() -> void:
	if not has(COUPLING) or _coupling_left > 0.0 or not is_instance_valid(_player):
		return
	var way := Vector3.FORWARD
	if _player.has_method(&"dash_direction"):
		var dash: Vector3 = _player.call(&"dash_direction")
		dash.y = 0.0
		if dash.length() > 0.01:
			way = dash.normalized()
	if _couple(Enemy.flat(_player.global_position), way):
		_coupling_left = maxf(tune(&"trophy/coupling/every"), 0.0)
		Events.sfx.emit(&"coupling_shot", Enemy.flat(_player.global_position))
		Events.trophy_worked.emit(COUPLING, PROC, 1.0)


## «Сцепка»: the enemies in the lane from `here` along `aim` (the nearest first,
## `targets` at most) pulled to their middle; its chain from the hero through
## them. False - nothing thrown - with nobody in the lane.
func _couple(here: Vector3, aim: Vector3) -> bool:
	var targets := coupled(here, aim)
	if targets.is_empty():
		return false
	var points: Array[Vector3] = [here]
	# What each point is on: the hero, the ones it holds (the links follow them).
	var ends: Array = [_player]
	var middle := Vector3.ZERO
	for enemy in targets:
		middle += Enemy.flat(enemy.global_position)
		points.append(Enemy.flat(enemy.global_position))
		ends.append(enemy)
	middle /= float(targets.size())
	for enemy in targets:
		var to := middle - Enemy.flat(enemy.global_position)
		if to.length() < 0.05 or not enemy.has_method(&"apply_knockback"):
			continue
		# Fast enough to reach the middle as the push wears off: v² = 2·f·d.
		var friction := (enemy as Enemy).tune(&"enemy/knockback_friction") if enemy is Enemy else 20.0
		var speed := minf(sqrt(2.0 * maxf(friction, 1.0) * to.length()), COUPLING_PULL_MOST)
		enemy.call(&"apply_knockback", to.normalized() * speed)
	_pulls.append({"targets": targets, "left": tune(&"trophy/coupling/hit_sec"), "middle": middle})
	_chain(points, ends, maxf(CHAIN_SEC, tune(&"trophy/coupling/hit_sec")))
	return true


## «Сцепка»: whom its chain from `here` along `aim` takes - the enemies in the lane
## `length` x `width` ahead, the nearest first, `targets` at most.
func coupled(here: Vector3, aim: Vector3) -> Array[Node3D]:
	var lane: Array = []
	var targets: Array[Node3D] = []
	if not is_instance_valid(_effects):
		return targets
	for enemy in _effects.targets():
		var offset := Enemy.flat(enemy.global_position) - here
		var along := offset.dot(aim)
		var aside := (offset - aim * along).length()
		if along > 0.0 and along <= tune(&"trophy/coupling/length") and aside <= tune(&"trophy/coupling/width") * 0.5:
			lane.append([along, enemy])
	lane.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	for entry: Array in lane.slice(0, maxi(roundi(tune(&"trophy/coupling/targets")), 1)):
		targets.append(entry[1] as Node3D)
	return targets


## The pulls come together: each hit - the fists' damage and a crit by his chance,
## as the blow lands (§8яф.8) - and stunned.
func _advance_pulls(delta: float) -> void:
	for index in range(_pulls.size() - 1, -1, -1):
		var pull := _pulls[index]
		pull["left"] = float(pull["left"]) - delta
		if float(pull["left"]) > 0.0:
			continue
		_pulls.remove_at(index)
		if not is_instance_valid(_effects):
			continue
		var alive := _effects.targets()
		# Untyped: one killed since the throw is a freed instance, and a typed
		# loop variable refuses it before is_instance_valid could ask.
		for target: Variant in pull["targets"]:
			if not is_instance_valid(target):
				continue
			var enemy := target as Node3D
			if enemy == null or not alive.has(enemy):
				continue
			var middle: Vector3 = pull["middle"]
			var way := middle - Enemy.flat(enemy.global_position)
			var crit := crit_roll()
			blow(_player, enemy, tune(&"trophy/coupling/damage") * fist_scale() * crit, way.normalized() if way.length() > 0.05 else Vector3.FORWARD, 0.0, COUPLING, crit)
			if is_instance_valid(enemy) and enemy.has_method(&"stun"):
				enemy.call(&"stun", tune(&"trophy/coupling/stun"))
	for index in range(_links.size() - 1, -1, -1):
		var link := _links[index]
		link["left"] = float(link["left"]) - delta
		link["age"] = float(link["age"]) + delta
		var node: Variant = link["node"]
		if float(link["left"]) <= 0.0:
			if is_instance_valid(node):
				(node as Node).queue_free()
			_links.remove_at(index)
			continue
		if is_instance_valid(node):
			_place_link(link)


## A link between its two ends now (an end gone: where it was), its glow pulsing.
func _place_link(link: Dictionary) -> void:
	var node := link["node"] as MeshInstance3D
	for side: String in ["from", "to"]:
		var end: Variant = link[side + "_node"]
		if is_instance_valid(end) and end is Node3D:
			link[side] = Enemy.flat((end as Node3D).global_position) + Vector3.UP * BrigadeChain.HAND_HEIGHT
	var from: Vector3 = link["from"]
	var to: Vector3 = link["to"]
	var length := maxf(from.distance_to(to), 0.05)
	var up := Vector3.UP if absf((to - from).normalized().dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
	node.global_transform = Transform3D(Basis.looking_at(to - from if length > 0.05 else Vector3.FORWARD, up).scaled_local(Vector3(1.0, 1.0, length)), (from + to) * 0.5)
	var glow := link["glow"] as StandardMaterial3D
	glow.albedo_color.a = GLOW_ALPHA * (0.65 + 0.35 * sin(float(link["age"]) * TAU * GLOW_HZ))


## The chain: links from point to point at the hands' height, `seconds` (the
## pull's) - under the hero's effects, not the room; thick, a glow round each
## (its own material: it pulses), following the hero and the ones held (`ends`:
## a node or null per point). §8яд.5в (task 25, the author: no hero's teal in
## the chambers' effects): steel (ChamberFx's), its glow a cold white sheen.
func _chain(points: Array[Vector3], ends: Array = [], seconds: float = CHAIN_SEC) -> void:
	var material := ChamberFx._steel_material()
	for index in range(1, points.size()):
		var from := points[index - 1] + Vector3.UP * BrigadeChain.HAND_HEIGHT
		var to := points[index] + Vector3.UP * BrigadeChain.HAND_HEIGHT
		if from.distance_to(to) < 0.05:
			continue
		# A unit long, stretched to its length (it follows the ones held).
		var box := BoxMesh.new()
		box.size = Vector3(CHAIN_THICK, CHAIN_THICK, 1.0)
		box.material = material
		var link := MeshInstance3D.new()
		link.name = "Coupling%d" % index
		link.mesh = box
		link.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		link.top_level = true
		link.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		var glow := StandardMaterial3D.new()
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glow.albedo_color = Color(ChamberFx.STATIC, GLOW_ALPHA)
		var halo := BoxMesh.new()
		halo.size = Vector3(CHAIN_GLOW, CHAIN_GLOW, 1.0)
		halo.material = glow
		var around := MeshInstance3D.new()
		around.name = "Glow"
		around.mesh = halo
		around.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		link.add_child(around)
		var holder: Node = _effects if is_instance_valid(_effects) else _room()
		holder.add_child(link)
		var entry := {
			"node": link, "left": seconds, "age": 0.0, "glow": glow, "from": from, "to": to,
			"from_node": ends[index - 1] if index - 1 < ends.size() else null,
			"to_node": ends[index] if index < ends.size() else null,
		}
		_place_link(entry)
		_links.append(entry)


## The chains pulling now (tests).
func pulls() -> int:
	return _pulls.size()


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
	# Task 47.7b, No. 43; task 55: no oftener than `call_sound_every`.
	if _call_sound_left <= 0.0:
		_call_sound_left = maxf(tune(&"trophy/watch_code/call_sound_every"), 0.0)
		Events.sfx.emit(&"watch_call", _player.global_position)
	Events.trophy_worked.emit(WATCH_CODE, PROC, 1.0)
	var sec := tune(&"trophy/watch_code/sec")
	var aim := Vector3.FORWARD
	if _player.has_method(&"get_aim_direction"):
		var way: Vector3 = _player.call(&"get_aim_direction")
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
		var at := Enemy.flat(_player.global_position) + place_side(place, side) * RESIDENT_SIDE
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
