## The run's record of the tiers' bosses (task 46 T4 - out of run_log.gd): the Trio's
## fight (rules §7а.11: her phases and their seconds, her turns and their damage, the
## shield, the windows to punish her, the changes hastened, her fall), the Brigade's
## (§8у.11: its phases, its fall), the roof's core (§8ф: passes, beams, the win) and
## the boss phases' scrap (§8б.17). RunLog holds it (RunLog._bosses); the tier's
## record and the clock are the log's. No class_name: preload("res://run/run_log_bosses.gd").
extends RefCounted

var l: RunLog
var _boss: Node
## Rules §8у.11 (task 21): the Brigade's fight - it, since when, its phase and
## since when.
var _brigade: Brigade
var _brigade_since: float = -1.0
var _brigade_phase: int = 1
var _brigade_phase_since: float = 0.0
## Rules §8ф (task 21): the roof's core and when its room began (-1 off the roof).
var _core: HouseCore
var _roof_since: float = -1.0
## Rules §7а.11: the phase she is in and since when (the run's clock).
var _phase: int = 1
var _phase_since: float = -1.0
## Her damage taken since her last turn ended: her last turn from it when she
## falls with no turn_ended for it (a Boss before 6986bd4, a stand-in).
var _turn_tally: float = 0.0
## The phase her turn now began in (rules §7а.11, R-38: a turn is of the phase
## it began in - phase_changed comes before the turn_ended of a switch).
var _turn_phase: int = 1
## Her turn now has had its turn_ended (Q-20: then her fall adds no turn).
var _turn_closed: bool = false
## The window for punishing (window_opened) is open till then; -1 closed.
var _window_until: float = -1.0
var _window_used: bool = false
var _window_attack: String = ""


func _init(host: RunLog) -> void:
	l = host


## Rules §8б.17 (task 44.4): each payout of a boss's scrap in the tier - its room, moment, scrap.
func _on_boss_scrap(at: StringName, scrap: int) -> void:
	if not l._tier.is_empty():
		(l._tier.get_or_add("boss_scrap", []) as Array).append({"room": l._room_number, "at": String(at), "scrap": scrap})


## Rules §8ф: the roof's core (the director's), its fall into the tier's "roof".
func _find_core() -> void:
	if l._tier.is_empty() or l._director == null or not l._director.has_method(&"house_core"):
		return
	var core: Variant = l._director.call(&"house_core")
	if core is HouseCore:
		_core = core
		_core.fell.connect(_on_core_down)


func _on_core_down(core: HouseCore) -> void:
	if l._tier.is_empty() or _roof_since < 0.0:
		return
	var roof: Dictionary = l._tier["roof"]
	roof["fight_sec"] = snappedf(l._clock - _roof_since, 0.1)
	roof["open_sec"] = snappedf(core.opened_at, 0.1)
	roof["rebuilds"] = core.rebuilds
	roof["waves_called"] = core.waves_called
	roof["beams"] = core.beams
	roof["blocked"] = core.blocked
	roof["won"] = true
	roof["passes"] = MetaStore.passes()


## Rules §8у.11: the Brigade of the room, its signals into the tier's "boss2".
func _find_brigade() -> void:
	if l._tier.is_empty() or not l.is_inside_tree():
		return
	for node in l.get_tree().get_nodes_in_group(Brigade.GROUP):
		if node is Brigade and (node as Brigade).is_active():
			_brigade = node
			_brigade_phase = _brigade.phase
			_brigade_phase_since = l._clock
			_brigade.phase_changed.connect(_on_brigade_phase)
			_brigade.plan_changed.connect(func(_percent: float) -> void: l._tier["boss2"]["plan_peak"] = snappedf(_brigade.plan_peak, 0.1))
			_brigade.plan_done.connect(func() -> void: l._tier["boss2"]["rushes"] = int(l._tier["boss2"]["rushes"]) + 1)
			_brigade.formation_torn.connect(func() -> void: l._tier["boss2"]["torn"] = int(l._tier["boss2"]["torn"]) + 1)
			# §8яц.1: its overheats' record, as each ends (and at its fall).
			_brigade.overheat.ended.connect(func() -> void: l._tier["boss2"]["overheat"] = _brigade.overheat.record())
			_brigade.health.died.connect(_on_brigade_down)
			return


func _on_brigade_phase(phase: int) -> void:
	_close_brigade_phase()
	_brigade_phase = phase
	l._tier["boss2"]["phase_reached"] = maxi(int(l._tier["boss2"]["phase_reached"]), phase)


func _close_brigade_phase() -> void:
	var seconds: Dictionary = l._tier["boss2"]["phase_sec"]
	var key := str(_brigade_phase)
	seconds[key] = snappedf(float(seconds.get(key, 0.0)) + l._clock - _brigade_phase_since, 0.1)
	_brigade_phase_since = l._clock


func _on_brigade_down(_hit: HitInfo) -> void:
	if l._tier.is_empty() or _brigade_since < 0.0:
		return
	_close_brigade_phase()
	l._tier["boss2"]["fight_sec"] = snappedf(l._clock - _brigade_since, 0.1)
	l._tier["boss2"]["overheat"] = _brigade.overheat.record()
	l._tier["boss2"]["won"] = true


## The tier's boss in the room: her changes counted, her record's signals (§7а.11), her combos' tally (§7а.12).
func _find_boss() -> void:
	if not is_instance_valid(l._waves) or not l._waves.has_method(&"get_enemies"):
		return
	for enemy: Node in l._waves.call(&"get_enemies"):
		if is_instance_valid(enemy) and enemy.has_signal(&"persona_changed"):
			_boss = enemy
			l._tier["boss"]["first_persona"] = str(enemy.get(&"persona"))
			l._tier["boss"]["combos"] = enemy.get(&"combos").tally if enemy.get(&"combos") != null else {}
			enemy.connect(&"persona_changed", _on_persona_changed)
			var hooks := {
				&"phase_changed": _on_boss_phase, &"turn_ended": _on_boss_turn,
				&"shield_raised": _on_shield_raised, &"shield_broken": _on_shield_broken,
				&"window_opened": _on_window_opened, &"change_hastened": _on_change_hastened,
			}
			for hook: StringName in hooks:
				if enemy.has_signal(hook):
					enemy.connect(hook, hooks[hook])
			return


## Her head turned as she enters (Boss.REASON_START, by its value: the record asks
## no boss's class) - the remembered one on a short entrance (§8ц.2): the head the
## fight begins with, no change of hers (§7а.11; QA, 47.5: _find_boss saw ORDER[0]).
const START := &"start"


func _on_persona_changed(persona: StringName, reason: StringName) -> void:
	if reason == START:
		l._tier["boss"]["first_persona"] = str(persona)
	else:
		l._tier["boss"]["switches"] += 1
	# A new turn begins (her turn_ended for the one before came first): its phase.
	_turn_phase = _phase
	_turn_closed = false


## The phase she leaves: its seconds; the one she enters from now.
func _on_boss_phase(phase: int) -> void:
	_close_phase()
	_phase = phase
	l._tier["boss"]["phase_reached"] = maxi(int(l._tier["boss"]["phase_reached"]), phase)


func _close_phase() -> void:
	if _phase_since < 0.0:
		return
	var phases: Dictionary = l._tier["boss"]["phase_sec"]
	phases[str(_phase)] = RunLog._round(float(phases.get(str(_phase), 0.0)) + l._clock - _phase_since)
	_phase_since = l._clock


## A turn of `who` over: what she took in it, and in which phase.
func _on_boss_turn(who: StringName, damage: float) -> void:
	(l._tier["boss"]["turns"] as Array).append({"who": String(who), "damage": RunLog._round(damage), "phase": _turn_phase})
	_turn_tally = 0.0
	_turn_closed = true


func _on_shield_raised() -> void:
	l._tier["boss"]["shield"]["raised"] += 1


## The shield broken: by `cause` wave (its creeps killed), thrown (a creep flung
## into her) or change (her change came).
func _on_shield_broken(cause: StringName) -> void:
	var broken: Dictionary = l._tier["boss"]["shield"]["broken"]
	broken[String(cause)] = int(broken.get(String(cause), 0)) + 1


## A window for punishing after her big attack `attack`, `seconds` long.
func _on_window_opened(attack: StringName, seconds: float) -> void:
	var windows: Dictionary = l._tier["boss"]["windows"]
	windows["opened"] += 1
	var by: Dictionary = windows["by_attack"]
	var row: Dictionary = by.get(String(attack), {"opened": 0, "used": 0})
	row["opened"] += 1
	by[String(attack)] = row
	_window_until = l._clock + seconds
	_window_used = false
	_window_attack = String(attack)


## A stun of the drum took time off the turn: her change came sooner.
func _on_change_hastened(_seconds: float) -> void:
	l._tier["boss"]["hastened"] += 1


## The hero's hit on her: her turn's tally; a hit in an open window counts.
func _on_boss_hit(hit: HitInfo) -> void:
	_turn_tally += hit.amount
	if _window_until < 0.0 or l._clock > _window_until:
		return
	var windows: Dictionary = l._tier["boss"]["windows"]
	windows["hits"] += 1
	windows["damage"] = RunLog._round(float(windows["damage"]) + hit.amount)
	if not _window_used:
		_window_used = true
		windows["used"] += 1
		var row: Dictionary = (windows["by_attack"] as Dictionary).get(_window_attack, {})
		if not row.is_empty():
			row["used"] += 1


func _on_boss_fell(_boss_node: Node3D) -> void:
	if not l._tier.is_empty() and l._boss_since >= 0.0:
		var boss: Dictionary = l._tier["boss"]
		boss["fight_sec"] = RunLog._round(l._clock - l._boss_since)
		_close_phase()
		_phase_since = -1.0
		# Her last turn ended by her fall: the Boss reports it (turn_ended at the
		# fall, the felling blow in it); only when it did not, what she took in it.
		if not _turn_closed and _turn_tally > 0.0 and is_instance_valid(_boss):
			(boss["turns"] as Array).append({"who": str(_boss.get(&"persona")), "damage": RunLog._round(_turn_tally), "phase": _turn_phase, "last": true})
		_turn_tally = 0.0
		_turn_closed = true
		boss["won_on_attempt"] = int(boss.get("attempt", 0))
