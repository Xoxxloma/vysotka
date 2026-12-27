## Rules §8яу.36-47: the psychosis ladder - 20 «Шум», 40 «Двоение», 60 «Подмена», 80 «Ложь», piling
## up, only in the drum's loop; a boss himself takes «Злые» only. The look's contract: the group
## Groups.PSYCHOSIS_LADDER, step(), step_changed, swap_started, Groups.LIE_ZONES zones; its step for the world in
## PsychosisLive.ladder_step() (the boards' «Шум»: LedBoard). No class_name: preload.
extends Node

## The step now changed (0-4).
signal step_changed(step: int, previous: int)
## «Подмена» comes into `room` (the arena): as the step is reached and with each wave on it.
signal swap_started(room: Node)

const CAPTIONS: Array[StringName] = [&"PSY_STEP_NOISE", &"PSY_STEP_DOUBLE", &"PSY_STEP_SWAP", &"PSY_STEP_LIE"]
const TABLE_KEYS: Array[StringName] = [&"PSY_TABLE_NOISE", &"PSY_TABLE_DOUBLE", &"PSY_TABLE_SWAP", &"PSY_TABLE_LIE"]
const TUNING: Dictionary[StringName, float] = {
	## §8яу.38-40: the enemies' walk, damage, pauses after an attack.
	&"ladder/haste": 1.15,
	&"ladder/angry": 1.15,
	&"ladder/rest": 0.67,
	## §8яу.40: a false zone every this many s of a fight; never nearer a real one
	## than this (m, edge to edge); its radius and its life (an enemy's circle's).
	&"ladder/lie_every": 6.0,
	&"ladder/lie_gap": 3.0,
	&"ladder/lie_radius": 1.5,
	&"ladder/lie_sec": 0.9,
	## §8яу.40: every this-th enemy killed at 80+ leaves a phantom.
	&"ladder/ghost_every": 4.0,
	## §8яу.44: a step's caption, s.
	&"ladder/caption_sec": 2.0,
	## §8яу.45: the Psych's cards' numbers × this while the ladder is on (PsychEffects).
	&"ladder/psych_cards": 1.05,
}
## The steps' say over the enemies: Tuning modifiers of this source on Enemy's scales -
## the step each comes in on and its knob (§8яу.38-40; Enemy.pace, rest_scale, damage_scale_of).
const MODIFIERS := &"psychosis_ladder"
const STEP_FROM: Dictionary[StringName, int] = {
	&"enemy/haste_scale": Psychosis.DOUBLE, &"enemy/angry_scale": Psychosis.SWAP, &"enemy/rest_scale": Psychosis.LIE,
}
const STEP_KNOB: Dictionary[StringName, StringName] = {
	&"enemy/haste_scale": &"ladder/haste", &"enemy/angry_scale": &"ladder/angry", &"enemy/rest_scale": &"ladder/rest",
}
const UP_SOUND := &"psy_threshold"
const DOWN_SOUND := &"slowtime_end"
## A false zone that could not be laid tries again this soon, s.
const LIE_RETRY := 0.5
## Where a false zone is looked for: this many tries, from on the hero out to this far.
const LIE_TRIES := 10
const LIE_REACH := 3.0
const LIE_ZONE := preload("res://drum/lie_zone.gd")

var _controller: DrumController
var _loop: PsychosisLoop
var _step: int = 0
## The steps whose caption this run has shown.
var _captioned: Dictionary[int, bool] = {}
var _lie_wait: float = 0.0
var _rng := RandomNumberGenerator.new()
var _kills: int = 0
## The room under way is a boss's by its type (Events.tier_room_started's "type").
var _boss_type: bool = false
## This run's: the false zones shown, the dashes out of one, the phantoms left by the killed.
var lies_shown: int = 0
var lie_dashes: int = 0
var ghosts: int = 0
## The groups the tick reads (the enemies, the billets, the room, the hero), each kept (§11.2); made at the first.
var _groups: Dictionary[StringName, GroupList] = {}
## The telegraphs in the scene, kept for the tick's real zones (§11.2); made at _ready.
var _marks: DescendantList


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


static func register() -> void:
	for key: StringName in TUNING:
		tuned(key)


## The step now in the tree (0 with no ladder or out of the loop): PsychosisLive's, set by the ladder's node.
static func now() -> int:
	return PsychosisLive.ladder_step()


static func of(tree: SceneTree) -> Node:
	return tree.get_first_node_in_group(Groups.PSYCHOSIS_LADDER) if tree != null else null


## §8яу.42: a boss himself - his own body (Traits.BOSS_BODY: the Trio, the Brigade's workers,
## the Host, the roof's core).
static func is_boss(node: Node) -> bool:
	return node is Enemy and (node as Enemy).has_trait(Traits.BOSS_BODY)


## §8яу.44: the pause's table of the steps - its title, a line a step (PSY_TABLE_*:
## the step's mark with «Порог» in it; "\n" parts what it shows from what the
## enemies do) and its note.
static func table_lines() -> Array[String]:
	var out: Array[String] = [Strings.of(&"PSY_TABLE_TITLE")]
	for step: int in range(1, 5):
		var line := Strings.of(TABLE_KEYS[step - 1])
		out.append(line % roundi(Psychosis.threshold(step)) if line.contains("%d") else line)
	out.append(Strings.of(&"PSY_TABLE_NOTE"))
	return out


func _ready() -> void:
	name = "PsychosisLadder"
	add_to_group(Groups.PSYCHOSIS_LADDER)
	_marks = DescendantList.new(get_tree().root, Telegraph)
	register()
	Events.enemy_died.connect(_on_enemy_died)
	Events.wave_started.connect(_on_wave_started)
	Events.player_dashed.connect(_on_dashed)
	Events.tier_room_started.connect(_on_room_started)
	Tuning.value_changed.connect(_on_tuning_changed)


## Its drum and the loop it is of.
func setup(controller: DrumController, loop: PsychosisLoop) -> void:
	_controller = controller
	_loop = loop
	if controller != null and not controller.started.is_connected(_on_started):
		controller.started.connect(_on_started)


func _exit_tree() -> void:
	PsychosisLive.set_ladder_step(0)
	Tuning.remove_modifiers(MODIFIERS)


## §8яу.38-40: the steps reached put their knobs on the enemies' scales; none below them.
func _apply_steps() -> void:
	Tuning.remove_modifiers(MODIFIERS)
	for key: StringName in STEP_FROM:
		if _step >= STEP_FROM[key]:
			Tuning.add_modifier(MODIFIERS, key, Tuning.Op.MUL, tuned(STEP_KNOB[key]))


## A step's knob changed on the step (F1): the enemies' scale with it at once.
func _on_tuning_changed(key: StringName, _value: float) -> void:
	for scale: StringName in STEP_FROM:
		if STEP_KNOB[scale] == key and _step >= STEP_FROM[scale]:
			_apply_steps()
			return


## The step now (0-4).
func step() -> int:
	return _step


func _physics_process(delta: float) -> void:
	var total := _controller.psychosis_total() if _loop_on() else 0.0
	var now := Psychosis.step_of(total)
	if now != _step:
		_change(now, true)
	_tick_lies(delta)


func _loop_on() -> bool:
	return is_instance_valid(_controller) and is_instance_valid(_loop) and _loop.is_on()


func _change(now: int, heard: bool) -> void:
	var was := _step
	_step = now
	PsychosisLive.set_ladder_step(now)
	_apply_steps()
	if now >= Psychosis.LIE and was < Psychosis.LIE:
		_lie_wait = tuned(&"ladder/lie_every")
	step_changed.emit(now, was)
	if now >= Psychosis.SWAP and was < Psychosis.SWAP:
		swap_started.emit(_room())
	if not heard:
		return
	if now > was:
		Events.sfx.emit(UP_SOUND, Vector3.INF)
		if not _captioned.has(now):
			_captioned[now] = true
			Events.caption_requested_for.emit(Strings.of(CAPTIONS[now - 1]), Drum.OUT_GLITCH, tuned(&"ladder/caption_sec"))
	else:
		Events.sfx.emit(DOWN_SOUND, Vector3.INF)


## A new run: its captions again, its counts anew; the step as psychosis says, unheard.
func _on_started() -> void:
	_captioned.clear()
	_kills = 0
	_boss_type = false
	lies_shown = 0
	lie_dashes = 0
	ghosts = 0
	_rng.seed = hash([_loop.run_seed() if is_instance_valid(_loop) else 0, &"lie"])
	_clear_lies()
	var total := _controller.psychosis_total() if _loop_on() else 0.0
	if Psychosis.step_of(total) != _step:
		_change(Psychosis.step_of(total), false)


func _on_room_started(info: RoomInfo) -> void:
	_boss_type = info.type == Tiers.BOSS
	_clear_lies()


## «Подмена» with each wave on it.
func _on_wave_started(_index: int, _total: int) -> void:
	if _step >= Psychosis.SWAP:
		swap_started.emit(_room())


func _room() -> Node:
	return _members(Groups.ARENA).first() if is_inside_tree() else null


# --- «Без передышки»: a phantom of every ghost_every-th killed (§8яу.40) -----------

func _on_enemy_died(enemy: Actor, _hit: HitInfo) -> void:
	if _step < Psychosis.LIE or not is_instance_valid(enemy) or enemy is not Enemy or Phantom.is_phantom(enemy) or is_boss(enemy):
		return
	_kills += 1
	if _kills % maxi(roundi(tuned(&"ladder/ghost_every")), 1) != 0:
		return
	var waves := get_tree().get_first_node_in_group(Groups.WAVE_DIRECTORS) as RoomWaves
	if waves != null and waves.spawn_at(Phantom.scene(false), enemy.global_position) != null:
		ghosts += 1


# --- «Ложь»: the false zones (§8яу.40) ----------------------------------------------

func _tick_lies(delta: float) -> void:
	if _step < Psychosis.LIE or not _fighting() or boss_room():
		_lie_wait = tuned(&"ladder/lie_every")
		return
	_lie_wait -= delta
	if _lie_wait > 0.0:
		return
	_lie_wait = tuned(&"ladder/lie_every") if lay_lie() != null else LIE_RETRY


func _fighting() -> bool:
	if not is_instance_valid(_controller) or not _controller.combat_active:
		return false
	for node in _members(Groups.ENEMIES).nodes():
		var enemy := node as Enemy
		if enemy != null and enemy.health != null and not enemy.health.is_dead():
			return true
	return false


## §8яу.40: the room is a boss's - by its type, or a boss himself in it.
func boss_room() -> bool:
	if _boss_type:
		return true
	for node in _members(Groups.ENEMIES).nodes():
		if is_boss(node) and not node.is_queued_for_deletion():
			return true
	return false


## Lays a false zone by the hero now: on him or near, in the room, `ladder/lie_gap`
## m off every real zone shown. The zone, null when there was no place.
func lay_lie() -> Node3D:
	var hero := _members(Groups.PLAYER).first() as Node3D
	if hero == null:
		return null
	var arena := _members(Groups.ARENA).first() as Arena
	var room := arena.nav.bounds() if arena != null and arena.nav != null else Rect2()
	var radius := maxf(tuned(&"ladder/lie_radius"), 0.1)
	var real := real_zones()
	for attempt: int in LIE_TRIES:
		var angle := _rng.randf() * TAU
		var reach := LIE_REACH * float(attempt) / float(LIE_TRIES - 1)
		var at := hero.global_position + Vector3(cos(angle), 0.0, sin(angle)) * reach
		if room.has_area():
			var inner := room.grow(-radius)
			if inner.has_area():
				at = Vector3(clampf(at.x, inner.position.x, inner.end.x), 0.0, clampf(at.z, inner.position.y, inner.end.y))
		if _apart(at, radius, real):
			var zone := LIE_ZONE.new().setup(at, radius, tuned(&"ladder/lie_sec"), room)
			add_child(zone)
			lies_shown += 1
			return zone
	return null


## The telegraphs under `holder` now, in the tree's order (its find_children of them: the kept list's).
func _marks_under(holder: Node) -> Array[Node]:
	var out: Array[Node] = []
	for mark: Node in _marks.nodes() if _marks != null else ([] as Array[Node]):
		if holder.is_ancestor_of(mark):
			out.append(mark)
	return out


## The real zones shown now: the rectangles (XZ) of the enemies' telegraphs and of
## the things they throw (the Brigade's billets).
func real_zones() -> Array[Rect2]:
	var out: Array[Rect2] = []
	# A copy: the kept list is read, never grown.
	var owners: Array[Node] = _members(Groups.ENEMIES).nodes().duplicate()
	owners.append_array(_members(BrigadeBillet.GROUP).nodes())
	for owner: Node in owners:
		for node in _marks_under(owner):
			var mark := node as Telegraph
			if mark == null or not mark.is_visible_in_tree() or mark.mesh == null:
				continue
			var box := mark.global_transform * mark.get_aabb()
			if box.size.x > 0.0 or box.size.z > 0.0:
				out.append(Rect2(box.position.x, box.position.z, box.size.x, box.size.z))
	return out


## Group `group`'s members, kept: the same nodes in the same order as the tree's search.
func _members(group: StringName) -> GroupList:
	if not _groups.has(group):
		_groups[group] = GroupList.new(get_tree(), group)
	return _groups[group]


func _apart(at: Vector3, radius: float, real: Array[Rect2]) -> bool:
	var gap := tuned(&"ladder/lie_gap")
	for rect in real:
		var near := Vector2(clampf(at.x, rect.position.x, rect.end.x), clampf(at.z, rect.position.y, rect.end.y))
		if near.distance_to(Vector2(at.x, at.z)) - radius < gap:
			return false
	return true


func _clear_lies() -> void:
	for zone in get_tree().get_nodes_in_group(Groups.LIE_ZONES) if is_inside_tree() else []:
		zone.queue_free()


## The run's log: a dash out of a false zone (his own, no chamber's flight).
func _on_dashed() -> void:
	var hero := get_tree().get_first_node_in_group(Groups.PLAYER) as Hero if is_inside_tree() else null
	if hero == null or hero.flying_as_dash:
		return
	for zone in get_tree().get_nodes_in_group(Groups.LIE_ZONES):
		if not zone.is_queued_for_deletion() and zone is LIE_ZONE and (zone as LIE_ZONE).covers(hero.global_position):
			lie_dashes += 1
			return
