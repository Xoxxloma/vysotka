## Rules §8щ (task 21, idea 11): the bosses' trophies at work (ModuleDb.TROPHY_ROWS)
## - each while a chamber of the rewards' drum holds it (has()); a passive one's
## chamber misfires (ModuleDb.is_passive). Numbers are knobs `trophy/<id>/...`.
## Bound by Stage.add_drum to the drum, its effects and the hero, like Augments;
## time moves through advance(), which _physics_process calls, so it stands while
## the tree is paused. In the group GROUP: the drum's widget reads the plan.
##
## - «Термоконтур» (the Trio's cook's): every `every`-th swing of the fists that
##   hits splashes boiling water round the hero - a puddle of `radius` for `sec`
##   (WaterPuddle.burns_enemies, steam, no red) burning the enemies in it `dps`
##   a second, never the hero;
## - «Таран-привод» (her cleaner's, active; rules §8яб.5, task 23): a wide
##   swing before the hero - `arc_deg` and `reach`, `damage` and a push of
##   `knockback` (ModuleEffects.ram_swing) - its floor wet `wet_sec` (WetFloor:
##   a push over it slides half as far again, `wet_friction`);
## - «Сцепка» (the Brigade's, active): a chain on up to `targets` enemies in the
##   lane `length` x `width` ahead (the nearest first), pulled to their middle -
##   after `hit_sec` each takes `damage` and is stunned `stun` s;
## - «Код вахты» (her watchwoman's, passive): every shot of the drum (a module's
##   or the cursed one's; not a misfire) calls `count` residents (WatchResident)
##   by the hero for `sec` s - with that many there already their time begins
##   again; a blow of `damage` each `hit_every` s at the nearest enemy, never
##   the hero; gone at a door;
## - «Перекур» (the Brigade's): in a fight, `quiet` seconds with no damage taken
##   (§8щ.6: hitting allowed - a quiet from blows healed nobody in a fight) and
##   the hero heals `heal` a second, `room_most` a room at most;
## - «Встречный план» (the Brigade's): every enemy switched off adds `per_kill`
##   to the plan (to 100); full, the next module's shot costs no cooldown and
##   hurts `scale` times (ModuleEffects.next_scale), the plan back to 0.
class_name Trophies
extends Node

## The plan changed (0..100); -1: no «Встречный план» in the drum.
signal plan_changed(plan: float)

const GROUP := &"trophies"
const TUNING: Dictionary[StringName, float] = {
	&"trophy/thermo_loop/every": 4.0,
	&"trophy/thermo_loop/radius": 2.0,
	&"trophy/thermo_loop/sec": 3.0,
	&"trophy/thermo_loop/dps": 8.0,
	&"trophy/ram/arc_deg": 140.0,
	&"trophy/ram/reach": 4.0,
	&"trophy/ram/damage": 30.0,
	&"trophy/ram/knockback": 12.0,
	&"trophy/ram/wet_sec": 5.0,
	&"trophy/ram/wet_friction": 0.67,
	&"trophy/watch_code/count": 2.0,
	&"trophy/watch_code/sec": 8.0,
	&"trophy/watch_code/damage": 10.0,
	&"trophy/watch_code/hit_every": 1.0,
	&"trophy/coupling/targets": 3.0,
	&"trophy/coupling/length": 9.0,
	&"trophy/coupling/width": 3.0,
	&"trophy/coupling/hit_sec": 0.3,
	&"trophy/coupling/damage": 20.0,
	&"trophy/coupling/stun": 1.0,
	&"trophy/smoke_break/quiet": 2.0,
	&"trophy/smoke_break/heal": 3.0,
	&"trophy/smoke_break/room_most": 30.0,
	&"trophy/counter_plan/per_kill": 7.0,
	&"trophy/counter_plan/scale": 2.0,
}

const THERMO_LOOP := &"thermo_loop"
const RAM_DRIVE := &"ram_drive"
const WATCH_CODE := &"watch_code"
const COUPLING := &"coupling"
const COUNTER_PLAN := &"counter_plan"
const SMOKE_BREAK := &"smoke_break"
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
## «Код вахты»: the residents come this far to the hero's sides.
const RESIDENT_SIDE := 1.2

var _controller: DrumController
var _effects: ModuleEffects
var _player: Node3D
var _health: Health
var _fists: Fists
## «Перекур»: seconds since the last damage taken; healed this room;
## the heal's part not given yet (whole points only).
var _quiet: float = 0.0
var _smoked: float = 0.0
var _smoke_part: float = 0.0
## «Встречный план»: 0..100.
var _plan: float = 0.0
## «Термоконтур»: the swings that hit, counted.
var _hits: int = 0
## «Сцепка»: the chains pulling now [{"targets", "left", "scale"}]; the links seen [{"node", "left"}].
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
	_health = player.get_node_or_null(^"Health") as Health if player != null else null
	if controller != null:
		controller.started.connect(_on_run_started)
		controller.module_cast.connect(_on_module_cast)
	if _fists != null:
		_fists.swing_resolved.connect(_on_swing_resolved)
	if _health != null:
		_health.damaged.connect(_on_damaged)
	Events.door_taken.connect(_on_door)
	Events.enemy_died.connect(_on_enemy_died)
	Events.drum_fired.connect(_on_drum_fired)


## True while the rewards' drum holds the trophy `id`: in its boss's slot (§8яф.2,
## task 55) - or, till the trophies' own slice of the task, in a chamber.
func has(id: StringName) -> bool:
	return is_instance_valid(_controller) and _controller.rewards() and (_controller.drum.has_trophy(id) or _controller.drum.module_ids().has(id))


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
	var trophies := controller.get_tree().get_first_node_in_group(GROUP) as Trophies if is_instance_valid(controller) and controller.is_inside_tree() else null
	if trophies != null and id != ModuleDb.NONE:
		out["ready"] = trophies.ready_share(id)
		out["plan"] = trophies.plan() if id == COUNTER_PLAN else -1.0
	return out


## §8яф.6: 0..1 till trophy `id` may go off again («Таран-привод»'s and «Сцепка»'s
## pause); 1 for one with no pause.
func ready_share(_id: StringName) -> float:
	return 1.0


## One step of game time: «Перекур»'s quiet and its heal, «Сцепка»'s pull.
func advance(delta: float) -> void:
	if delta <= 0.0:
		return
	_smoke(delta)
	_advance_pulls(delta)


# --- «Перекур» -------------------------------------------------------------------

## Healed by «Перекур» in this room.
func smoked() -> float:
	return _smoked


## Seconds of quiet now (no damage taken).
func quiet() -> float:
	return _quiet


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
	# The time past the quiet's seconds heals, none before them.
	var over := _quiet - maxf(before, tune(&"trophy/smoke_break/quiet"))
	if over <= 0.0:
		return
	var room_left := tune(&"trophy/smoke_break/room_most") - _smoked
	if room_left <= 0.0 or _health.hp >= _health.max_hp:
		return
	_smoke_part += tune(&"trophy/smoke_break/heal") * over
	var whole := minf(floorf(_smoke_part), room_left)
	if whole < 1.0:
		return
	_smoke_part -= whole
	var hp_before := _health.hp
	_health.heal(whole)
	_smoked += _health.hp - hp_before


func _on_swing_resolved(hits: int, _kills: int) -> void:
	if hits > 0 and has(THERMO_LOOP):
		_hits += 1
		if _hits % maxi(roundi(tune(&"trophy/thermo_loop/every")), 1) == 0:
			_splash()


func _on_damaged(_hit: HitInfo) -> void:
	_quiet = 0.0


func _on_door(_kind: StringName) -> void:
	_dismiss()
	_smoked = 0.0
	_smoke_part = 0.0
	_quiet = 0.0


# --- «Встречный план» -----------------------------------------------------------

## The plan (0..100); -1 while the drum holds no «Встречный план».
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
	# «Код вахты»: a shot (a module's, the cursed one's) calls the residents.
	var outcome: Variant = result.get("outcome", &"")
	if has(WATCH_CODE) and (outcome == Drum.OUT_MODULE or outcome == Drum.OUT_GLITCH):
		_call_residents()
	if not has(COUNTER_PLAN) or _plan < PLAN_FULL - 0.001:
		return
	if outcome != Drum.OUT_MODULE:
		return
	if is_instance_valid(_effects):
		_effects.next_scale = maxf(tune(&"trophy/counter_plan/scale"), 0.0)
	if is_instance_valid(_controller):
		_controller.cut_cooldown(_controller.cooldown_left(), 0.0)
	_plan = 0.0
	plan_changed.emit(_plan)


func _on_run_started() -> void:
	_dismiss()
	_hits = 0
	_pulls.clear()
	_quiet = 0.0
	_smoked = 0.0
	_smoke_part = 0.0
	_plan = 0.0
	plan_changed.emit(plan())


# --- «Термоконтур» ---------------------------------------------------------------

## Boiling water round the hero: a puddle burning the enemies in it.
func _splash() -> void:
	if not is_instance_valid(_player):
		return
	var at := Vector3(_player.global_position.x, 0.0, _player.global_position.z)
	Events.sfx.emit(&"thermo_splash", at)  # Task 47.7b, No. 42.
	var puddle := WaterPuddle.new().setup(_player, at, tune(&"trophy/thermo_loop/radius"), tune(&"trophy/thermo_loop/sec"))
	puddle.burns_enemies(tune(&"trophy/thermo_loop/dps") * THERMO_TICK, THERMO_TICK, THERMO_LOOP)
	_room().add_child(puddle)


## Where the trophies' things go: the room (its arena), else the hero's parent.
func _room() -> Node:
	var arena := get_tree().get_first_node_in_group(Enemy.ARENA_GROUP)
	if arena != null:
		return arena
	return _player.get_parent() if is_instance_valid(_player) and _player.get_parent() != null else self


# --- the active ones ----------------------------------------------------------------

func _on_module_cast(id: StringName) -> void:
	match id:
		RAM_DRIVE:
			if is_instance_valid(_effects):
				_effects.ram_swing(tune(&"trophy/ram/arc_deg"), tune(&"trophy/ram/reach"), tune(&"trophy/ram/damage"),
					tune(&"trophy/ram/knockback"), tune(&"trophy/ram/wet_sec"), _effects.shot_scale(), tune(&"trophy/ram/wet_friction"))
		COUPLING:
			_couple()


## «Сцепка»: the enemies in the lane ahead (the nearest first, `targets` at
## most) pulled to their middle; its chain from the hero through them.
func _couple() -> void:
	if not is_instance_valid(_player) or not is_instance_valid(_effects):
		return
	var here := Enemy.flat(_player.global_position)
	var aim := Vector3.FORWARD
	if _player.has_method(&"get_aim_direction"):
		var way: Vector3 = _player.call(&"get_aim_direction")
		way.y = 0.0
		if way.length() > 0.01:
			aim = way.normalized()
	var targets := coupled(here, aim)
	var points: Array[Vector3] = [here]
	# What each point is on: the hero, the ones it holds (the links follow them).
	var ends: Array = [_player]
	if targets.is_empty():
		points.append(here + aim * tune(&"trophy/coupling/length"))
		ends.append(null)
		_chain(points, ends)
		return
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
	_pulls.append({"targets": targets, "left": tune(&"trophy/coupling/hit_sec"), "scale": _effects.shot_scale(), "middle": middle})
	_chain(points, ends, maxf(CHAIN_SEC, tune(&"trophy/coupling/hit_sec")))


## «Сцепка»: whom its chain from `here` along `aim` takes - the enemies in the lane
## `length` x `width` ahead, the nearest first, `targets` at most (the shot's own,
## and its aim's lines: task 51.8, drum/aim_shape.gd).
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


## The pulls come together: each hit and stunned.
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
			_effects.strike(enemy, tune(&"trophy/coupling/damage") * float(pull["scale"]), way.normalized() if way.length() > 0.05 else Vector3.FORWARD, 0.0, COUPLING)
			if enemy.has_method(&"stun"):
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


## `count` by the hero: the ones there get their time again, the rest come.
func _call_residents() -> void:
	if not is_instance_valid(_player):
		return
	Events.sfx.emit(&"watch_call", _player.global_position)  # Task 47.7b, No. 43.
	var here := residents()
	var sec := tune(&"trophy/watch_code/sec")
	for resident in here:
		resident.life = sec
	var aim := Vector3.FORWARD
	if _player.has_method(&"get_aim_direction"):
		var way: Vector3 = _player.call(&"get_aim_direction")
		way.y = 0.0
		if way.length() > 0.01:
			aim = way.normalized()
	var side := aim.cross(Vector3.UP).normalized()
	var wanted := maxi(roundi(tune(&"trophy/watch_code/count")), 0)
	for index in range(here.size(), wanted):
		var resident := WatchResident.new()
		resident.name = "Resident%d" % index
		resident.life = sec
		resident.damage = tune(&"trophy/watch_code/damage")
		resident.hit_every = tune(&"trophy/watch_code/hit_every")
		resident.hero = _player
		resident.effects = _effects
		var at := Enemy.flat(_player.global_position) + side * RESIDENT_SIDE * (1.0 if index % 2 == 0 else -1.0)
		_room().add_child(resident)
		resident.global_position = at


## A door: the residents stay behind.
func _dismiss() -> void:
	if not is_inside_tree():
		return
	for resident in residents():
		resident.queue_free()
