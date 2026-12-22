## Rules §8яу.36-47 (task 58): the psychosis ladder - four steps by psychosis
## whole (the floor in it), from nought: 20 «Шум», 40 «Двоение», 60 «Подмена»,
## 80 «Ложь» (`psychosis/step_*`, «Порог» moves all four: MetaPerks.threshold_shift).
## The steps pile up: at 80 all below act too. Only in the drum's loop
## (PsychosisLoop.is_on); `psychosis/ladder` 0 - none, the psychosis of before task 58.
##   - 20+ «Шум»: the boards (LedBoard: noise_line, stutter);
##   - 40+ «Двоение»: the phantoms 1, 2, 1, 2 by waves (PsychosisLoop.phantom_scenes);
##     «Резвые» - the enemies walk `ladder/haste` (Enemy.pace: enemy/haste_scale), no windup shorter;
##   - 60+ «Подмена»: swap_started (the look's - posters, walls, lamps); the strong
##     glitches and the scrap ×1.5 (PsychosisLoop); «Злые» - the enemies' damage
##     `ladder/angry` (Enemy.tune: enemy/angry_scale);
##   - 80+ «Ложь»: a false zone every `ladder/lie_every` s in a fight (lie_zone.gd), not
##     within `ladder/lie_gap` m of a real one, none in a boss's room; «Без передышки»
##     - the pauses after an attack `ladder/rest` (Enemy.rest_scale: enemy/rest_scale); every
##     `ladder/ghost_every`-th enemy killed leaves a phantom (never a phantom's).
## A boss himself (Enemy.is_boss_body) takes «Злые» only; his helpers and phantoms all.
## A step up - the threshold's sound and a caption PSY_STEP_* (once a run a step, then
## the sound alone); a step down (an ampoule, a rest, a breakdown) - its own sound.
## The contract with the look (game-developer-3): the node in the group Groups.PSYCHOSIS_LADDER, step(),
## step_changed, swap_started; the false zones in LIE_GROUP with `radius` and `life`.
## PsychosisLoop's child. No class_name: preload("res://drum/psychosis_ladder.gd").
extends Node

## The step now changed (0-4).
signal step_changed(step: int, previous: int)
## «Подмена» comes into `room` (the arena): as the step is reached and with each wave on it.
signal swap_started(room: Node)

const LIE_GROUP := &"lie_zones"
const NOISE := 1
const DOUBLE := 2
const SWAP := 3
const LIE := 4
const STEP_KEYS: Array[StringName] = [&"psychosis/step_noise", &"psychosis/step_double", &"psychosis/step_swap", &"psychosis/step_lie"]
const CAPTIONS: Array[StringName] = [&"PSY_STEP_NOISE", &"PSY_STEP_DOUBLE", &"PSY_STEP_SWAP", &"PSY_STEP_LIE"]
const TABLE_KEYS: Array[StringName] = [&"PSY_TABLE_NOISE", &"PSY_TABLE_DOUBLE", &"PSY_TABLE_SWAP", &"PSY_TABLE_LIE"]
const TUNING: Dictionary[StringName, float] = {
	## §8яу.36: 1 the ladder; 0 the psychosis of before task 58 (one build, one variable).
	&"psychosis/ladder": 1.0,
	&"psychosis/step_noise": 20.0,
	&"psychosis/step_double": 40.0,
	&"psychosis/step_swap": 60.0,
	&"psychosis/step_lie": 80.0,
	## §8яу.37: every this-th change of a board's line a line of LED_PSY_*, this long.
	&"ladder/noise_every": 3.0,
	&"ladder/noise_sec": 1.5,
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
const STEP_FROM: Dictionary[StringName, int] = {&"enemy/haste_scale": DOUBLE, &"enemy/angry_scale": SWAP, &"enemy/rest_scale": LIE}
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
const VOWELS := "АЕЁИОУЫЭЮЯAEIOUY"

## The step of the ladder in the tree now (its node sets it; 0 with none): the boards'
## noise and the run's log read it.
static var _now: int = 0

var _controller: DrumController
var _loop: Node
var _step: int = 0
## The steps whose caption this run has shown.
var _captioned: Dictionary[int, bool] = {}
var _lie_wait: float = 0.0
var _rng := RandomNumberGenerator.new()
var _kills: int = 0
## This run's: the false zones shown, the dashes out of one, the phantoms left by the killed.
var lies_shown: int = 0
var lie_dashes: int = 0
var ghosts: int = 0


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


static func register() -> void:
	for key: StringName in TUNING:
		tuned(key)


## The ladder is on (`psychosis/ladder`).
static func on() -> bool:
	return tuned(&"psychosis/ladder") >= 0.5


## The psychosis step `step` (1-4) begins at: its knob, «Порог»'s shift on it.
static func threshold(step: int) -> float:
	return tuned(STEP_KEYS[clampi(step, 1, 4) - 1]) + MetaPerks.threshold_shift()


## The four thresholds (the look's marks on the arc).
static func thresholds() -> Array[float]:
	var out: Array[float] = []
	for step in range(1, 5):
		out.append(threshold(step))
	return out


## The step of psychosis `total` (0-4); 0 with the ladder off.
static func step_of(total: float) -> int:
	if not on():
		return 0
	var step := 0
	for index in range(1, 5):
		if total >= threshold(index) - 0.001:
			step = index
	return step


## The step now in the tree (0 with no ladder or out of the loop).
static func now() -> int:
	return _now


static func of(tree: SceneTree) -> Node:
	return tree.get_first_node_in_group(Groups.PSYCHOSIS_LADDER) if tree != null else null


## §8яу.42: a boss himself - his own body (Enemy.is_boss_body: the Trio, the Brigade's workers,
## the Host, the roof's core).
static func is_boss(node: Node) -> bool:
	return node is Enemy and (node as Enemy).is_boss_body()


## §8яу.37 «Шум»: the boards' noise is on.
static func noise_on() -> bool:
	return _now >= NOISE


## §8яу.37: `text` stuttering once - a word of it said twice, or its first syllable
## («ВЫ-ВЫХОДЫ»), the same for the same text (no chance).
static func stutter(text: String) -> String:
	var words := text.split(" ", false)
	if words.is_empty():
		return text
	var pick := absi(hash(text)) % words.size()
	for shift in words.size():
		if words[(pick + shift) % words.size()].length() >= 3:
			pick = (pick + shift) % words.size()
			break
	var word := words[pick]
	var syllable := _first_syllable(word)
	if (absi(hash(text)) / 7) % 2 == 0 and not syllable.is_empty() and syllable.length() < word.length():
		words[pick] = syllable + "-" + word
	else:
		words[pick] = word + " " + word
	return " ".join(words)


static func _first_syllable(word: String) -> String:
	for index in word.length():
		if VOWELS.contains(word.substr(index, 1).to_upper()):
			return word.substr(0, index + 1)
	return ""


## §8яу.44: the pause's table of the steps - its title, a line a step (PSY_TABLE_*:
## the step's mark with «Порог» in it; "\n" parts what it shows from what the
## enemies do) and its note.
static func table_lines() -> Array[String]:
	var out: Array[String] = [Strings.of(&"PSY_TABLE_TITLE")]
	for step in range(1, 5):
		var line := Strings.of(TABLE_KEYS[step - 1])
		out.append(line % roundi(threshold(step)) if line.contains("%d") else line)
	out.append(Strings.of(&"PSY_TABLE_NOTE"))
	return out


## §8яу.37: the `index`-th false line of the boards of the set `set_name` (LedBoard's
## T1, T2, ROOF; the bosses' and the stairs' those of their tier): LED_PSY_<SET>_N in turn.
static func noise_line(set_name: StringName, index: int) -> String:
	var tier := &"T2" if [&"T2", &"BOSS2"].has(set_name) else (&"ROOF" if set_name == &"ROOF" else &"T1")
	var keys := LedBoard.numbered("LED_PSY_%s_%%d" % tier)
	if keys.is_empty():
		keys = LedBoard.numbered("LED_PSY_T1_%d")
	if keys.is_empty():
		return Strings.of(&"LED_PSY_T1_1")
	return Strings.of(keys[posmod(index, keys.size())])


func _ready() -> void:
	name = "PsychosisLadder"
	add_to_group(Groups.PSYCHOSIS_LADDER)
	register()
	Events.enemy_died.connect(_on_enemy_died)
	Events.wave_started.connect(_on_wave_started)
	Events.player_dashed.connect(_on_dashed)
	Events.tier_room_started.connect(_on_room_started)
	Tuning.value_changed.connect(_on_tuning_changed)


## Its drum and the loop it is of.
func setup(controller: DrumController, loop: Node) -> void:
	_controller = controller
	_loop = loop
	if controller != null and not controller.started.is_connected(_on_started):
		controller.started.connect(_on_started)


func _exit_tree() -> void:
	_now = 0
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
	var now := step_of(total)
	if now != _step:
		_change(now, true)
	_tick_lies(delta)


func _loop_on() -> bool:
	return is_instance_valid(_controller) and is_instance_valid(_loop) and bool(_loop.call(&"is_on"))


func _change(now: int, heard: bool) -> void:
	var was := _step
	_step = now
	_now = now
	_apply_steps()
	if now >= LIE and was < LIE:
		_lie_wait = tuned(&"ladder/lie_every")
	step_changed.emit(now, was)
	if now >= SWAP and was < SWAP:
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
	lies_shown = 0
	lie_dashes = 0
	ghosts = 0
	_rng.seed = hash([int(_loop.call(&"run_seed")) if is_instance_valid(_loop) else 0, &"lie"])
	_clear_lies()
	var total := _controller.psychosis_total() if _loop_on() else 0.0
	if step_of(total) != _step:
		_change(step_of(total), false)


func _on_room_started(_info: Dictionary) -> void:
	_clear_lies()


## «Подмена» with each wave on it.
func _on_wave_started(_index: int, _total: int) -> void:
	if _step >= SWAP:
		swap_started.emit(_room())


func _room() -> Node:
	return get_tree().get_first_node_in_group(Groups.ARENA) if is_inside_tree() else null


# --- «Без передышки»: a phantom of every ghost_every-th killed (§8яу.40) -----------

func _on_enemy_died(enemy: Node3D, _hit: HitInfo) -> void:
	if _step < LIE or not is_instance_valid(enemy) or enemy is not Enemy or Phantom.is_phantom(enemy) or is_boss(enemy):
		return
	_kills += 1
	if _kills % maxi(roundi(tuned(&"ladder/ghost_every")), 1) != 0:
		return
	var waves := get_tree().get_first_node_in_group(Groups.WAVE_DIRECTORS)
	if waves != null and waves.call(&"spawn_at", Phantom.scene(false), enemy.global_position) != null:
		ghosts += 1


# --- «Ложь»: the false zones (§8яу.40) ----------------------------------------------

func _tick_lies(delta: float) -> void:
	if _step < LIE or not _fighting() or boss_room():
		_lie_wait = tuned(&"ladder/lie_every")
		return
	_lie_wait -= delta
	if _lie_wait > 0.0:
		return
	_lie_wait = tuned(&"ladder/lie_every") if lay_lie() != null else LIE_RETRY


func _fighting() -> bool:
	if not is_instance_valid(_controller) or not _controller.combat_active:
		return false
	for node in get_tree().get_nodes_in_group(Groups.ENEMIES):
		var enemy := node as Enemy
		if enemy != null and enemy.health != null and not enemy.health.is_dead():
			return true
	return false


## §8яу.40: the room is a boss's - by its type, or a boss himself in it.
func boss_room() -> bool:
	var director := get_tree().get_first_node_in_group(Groups.RUN_DIRECTOR)
	if director != null and director.has_method(&"room_type") and director.call(&"room_type") == Tiers.BOSS:
		return true
	for node in get_tree().get_nodes_in_group(Groups.ENEMIES):
		if is_boss(node) and not node.is_queued_for_deletion():
			return true
	return false


## Lays a false zone by the hero now: on him or near, in the room, `ladder/lie_gap`
## m off every real zone shown. The zone, null when there was no place.
func lay_lie() -> Node3D:
	var hero := get_tree().get_first_node_in_group(&"player") as Node3D
	if hero == null:
		return null
	var arena := get_tree().get_first_node_in_group(Groups.ARENA) as Arena
	var room := arena.nav.bounds() if arena != null and arena.nav != null else Rect2()
	var radius := maxf(tuned(&"ladder/lie_radius"), 0.1)
	var real := real_zones()
	for attempt in LIE_TRIES:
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


## The real zones shown now: the rectangles (XZ) of the enemies' telegraphs and of
## the things they throw (the Brigade's billets).
func real_zones() -> Array[Rect2]:
	var out: Array[Rect2] = []
	var owners: Array[Node] = get_tree().get_nodes_in_group(Groups.ENEMIES)
	owners.append_array(get_tree().get_nodes_in_group(BrigadeBillet.GROUP))
	for owner in owners:
		for node in owner.find_children("*", "MeshInstance3D", true, false):
			var mark := node as Telegraph
			if mark == null or not mark.is_visible_in_tree() or mark.mesh == null:
				continue
			var box := mark.global_transform * mark.get_aabb()
			if box.size.x > 0.0 or box.size.z > 0.0:
				out.append(Rect2(box.position.x, box.position.z, box.size.x, box.size.z))
	return out


func _apart(at: Vector3, radius: float, real: Array[Rect2]) -> bool:
	var gap := tuned(&"ladder/lie_gap")
	for rect in real:
		var near := Vector2(clampf(at.x, rect.position.x, rect.end.x), clampf(at.z, rect.position.y, rect.end.y))
		if near.distance_to(Vector2(at.x, at.z)) - radius < gap:
			return false
	return true


func _clear_lies() -> void:
	for zone in get_tree().get_nodes_in_group(LIE_GROUP) if is_inside_tree() else []:
		zone.queue_free()


## The run's log: a dash out of a false zone.
func _on_dashed() -> void:
	var hero := get_tree().get_first_node_in_group(&"player") as Node3D if is_inside_tree() else null
	if hero == null:
		return
	for zone in get_tree().get_nodes_in_group(LIE_GROUP):
		if not zone.is_queued_for_deletion() and bool(zone.call(&"covers", hero.global_position)):
			lie_dashes += 1
			return
