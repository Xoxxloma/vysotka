## The run's record of the tiers' bosses (task 46 T4 - out of run_log.gd): the Trio's
## fight (rules §7а.11: her phases and their seconds, her turns and their damage, the
## shield, the windows to punish her, the changes hastened, her fall), the Brigade's
## (§8у.11: its phases, its fall), the roof's core (§8ф: passes, beams, the win) and
## the boss phases' scrap (§8б.17). RunLog holds it (RunLog._bosses); the tier's
## record and the clock are the log's. No class_name: preload("res://run/run_log_bosses.gd").
extends RefCounted

var l: RunLog
var _boss: Node
## When the Trio's fight began (the run's clock); -1 none in the tier yet.
var _boss_since: float = -1.0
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


## Its signals of Events (RunLog.setup).
func listen() -> void:
	Events.boss_fell.connect(_on_boss_fell)
	Events.boss_scrap.connect(_on_boss_scrap)


## A room begins: the fights it holds - the Brigade's (§8у.11), the roof's (§8ф), the Trio's (§7а.11).
func begin_room(brigade: bool, roof: bool, trio: bool) -> void:
	_brigade = null
	_brigade_since = l.clock_sec if brigade else -1.0
	_core = null
	_roof_since = l.clock_sec if roof else -1.0
	if not trio:
		return
	_boss_since = l.clock_sec
	_boss = null
	_phase = 1
	_phase_since = l.clock_sec
	_turn_tally = 0.0
	_turn_phase = 1
	_turn_closed = false
	_window_until = -1.0


## Each tick: the fights' nodes not found yet - the Trio in a tier's boss room (`boss_room`), the Brigade, the core.
func find_missing(boss_room: bool) -> void:
	if boss_room and not is_instance_valid(_boss):
		_find_boss()
	if _brigade_since >= 0.0 and not is_instance_valid(_brigade):
		_find_brigade()
	if _roof_since >= 0.0 and not is_instance_valid(_core):
		_find_core()


## The room is the roof's fight (§8ф).
func on_roof() -> bool:
	return _roof_since >= 0.0


## §8у.11: the Brigade of the fight going on; null when there is none.
func brigade_now() -> Brigade:
	return _brigade if is_instance_valid(_brigade) else null


## The Brigade is in the room and fighting.
func brigade_fighting() -> bool:
	return is_instance_valid(_brigade) and _brigade.is_active()


## The Trio's fight going on, in the tier's snapshot: its seconds so far, the phase she is in so far.
func add_so_far(boss: Dictionary) -> void:
	var fought: float = boss.get("fight_sec", -1.0)
	if _boss_since < 0.0 or fought >= 0.0:
		return
	boss["fight_sec_so_far"] = RunLog.to_hundredths(l.clock_sec - _boss_since)
	if _phase_since >= 0.0:
		var phases: Dictionary = boss["phase_sec"]
		var key := str(_phase)
		var so_far: float = phases.get(key, 0.0)
		phases[key] = RunLog.to_hundredths(so_far + l.clock_sec - _phase_since)


## Their sections of the tier's empty record.
func tier_section() -> Dictionary:
	return {
		"boss": {
			"fight_sec": -1.0, "damage_by_persona": {}, "hits_by_persona": {}, "switches": 0, "first_persona": "",
			# Rules §7а.11: the phases' seconds, her damage by turn, the hero's damage by her attack, the
			# shield, the windows, the drum's stuns that hastened a change, the attempt.
			"phase_sec": {}, "phase_reached": 1, "turns": [], "damage_by_attack": {},
			"shield": {"raised": 0, "broken": {}}, "windows": {"opened": 0, "used": 0, "hits": 0, "damage": 0.0, "by_attack": {}},
			"hastened": 0, "attempt": 0, "won_on_attempt": 0,
		},
		# Rules §8у.11: the Brigade's fight - its seconds and its phases', the plan's top, «досрочно» times,
		# the hero's damage by its chain and the rest, the formations torn by two stunned; §8яц.1 its
		# overheats (Overheat.record).
		"boss2": {
			"fight_sec": -1.0, "phase_sec": {}, "phase_reached": 1, "plan_peak": 0.0,
			"rushes": 0, "hero_damage": {"chain": 0.0, "other": 0.0}, "torn": 0, "won": false, "overheat": {},
		},
		# Rules §8ф: the roof's fight - its seconds (the entrance in them), when the core first stood open,
		# the antennas broken and risen again, the waves the core called, its beams and what they took of
		# the hero, the blows that met its shield, the pass, how the roof ended.
		"roof": {
			"fight_sec": -1.0, "open_sec": -1.0, "antennas_broken": 0, "rebuilds": 0,
			"waves_called": 0, "beams": 0, "beam_hits": 0, "beam_damage": 0.0,
			"blocked": 0, "won": false, "passes": 0, "end": "",
		},
	}


## The hero hit in a tier, `amount` of his health: §8у.11 in the Brigade's fight by its chain or the rest; §8ф by
## the core's beam; §7а.11 by her persona at the moment and by her attack (the hit's tag: boil, knife, mop, keys...).
func on_player_hit(hit: HitInfo, amount: float) -> void:
	if brigade_fighting():
		var by: Dictionary = l.tier_record["boss2"]["hero_damage"]
		var from := "chain" if hit.tag == BrigadeChain.TAG else "other"
		by[from] = (by.get(from, 0.0) as float) + amount
	if hit.tag == RoofBeam.TAG:
		var roof: Dictionary = l.tier_record["roof"]
		roof["beam_hits"] = (roof["beam_hits"] as int) + 1
		roof["beam_damage"] = RunLog.to_hundredths((roof["beam_damage"] as float) + amount)
	if not is_instance_valid(hit.source) or not (&"persona" in hit.source):
		return
	var persona := str(hit.source.get(&"persona"))
	var boss: Dictionary = l.tier_record["boss"]
	var by_persona: Dictionary = boss["damage_by_persona"]
	var hits_by_persona: Dictionary = boss["hits_by_persona"]
	by_persona[persona] = RunLog.to_hundredths((by_persona.get(persona, 0.0) as float) + amount)
	hits_by_persona[persona] = (hits_by_persona.get(persona, 0) as int) + 1
	var attack := String(hit.tag) if hit.tag != &"" else "other"
	var by_attack: Dictionary = boss["damage_by_attack"]
	by_attack[attack] = RunLog.to_hundredths((by_attack.get(attack, 0.0) as float) + amount)


## An enemy killed in a tier: §8ф an antenna of the roof broken.
func on_enemy_died(enemy: Node3D) -> void:
	if enemy is RoofAntenna:
		var roof: Dictionary = l.tier_record["roof"]
		roof["antennas_broken"] = (roof["antennas_broken"] as int) + 1


## An enemy hit: one on her by anyone but herself counts in her turn (§7а.11).
func on_enemy_hit(enemy: Node3D, hit: HitInfo) -> void:
	if is_instance_valid(_boss) and enemy == _boss and hit.source != _boss and hit.amount > 0.0:
		_on_boss_hit(hit)


## Rules §8б.17 (task 44.4): each payout of a boss's scrap in the tier - its room, moment, scrap.
func _on_boss_scrap(at: StringName, scrap: int) -> void:
	if not l.tier_record.is_empty():
		(l.tier_record.get_or_add("boss_scrap", []) as Array).append({"room": l.room_number, "at": String(at), "scrap": scrap})


## Rules §8ф: the roof's core (the director's), its fall into the tier's "roof".
func _find_core() -> void:
	if l.tier_record.is_empty() or l.director_node == null or not l.director_node.has_method(&"house_core"):
		return
	var core: Variant = l.director_node.call(&"house_core")
	if core is HouseCore:
		_core = core
		_core.fell.connect(_on_core_down)


func _on_core_down(core: HouseCore) -> void:
	if l.tier_record.is_empty() or _roof_since < 0.0:
		return
	var roof: Dictionary = l.tier_record["roof"]
	roof["fight_sec"] = snappedf(l.clock_sec - _roof_since, 0.1)
	roof["open_sec"] = snappedf(core.opened_at, 0.1)
	roof["rebuilds"] = core.rebuilds
	roof["waves_called"] = core.waves_called
	roof["beams"] = core.beams
	roof["blocked"] = core.blocked
	roof["won"] = true
	roof["passes"] = MetaStore.passes()


## Rules §8у.11: the Brigade of the room, its signals into the tier's "boss2".
func _find_brigade() -> void:
	if l.tier_record.is_empty() or not l.is_inside_tree():
		return
	for node in l.get_tree().get_nodes_in_group(Brigade.GROUP):
		if node is Brigade and (node as Brigade).is_active():
			_brigade = node
			_brigade_phase = _brigade.phase
			_brigade_phase_since = l.clock_sec
			_brigade.phase_changed.connect(_on_brigade_phase)
			_brigade.plan_changed.connect(func(_percent: float) -> void: l.tier_record["boss2"]["plan_peak"] = snappedf(_brigade.plan_peak, 0.1))
			_brigade.plan_done.connect(func() -> void: l.tier_record["boss2"]["rushes"] = int(l.tier_record["boss2"]["rushes"]) + 1)
			_brigade.formation_torn.connect(func() -> void: l.tier_record["boss2"]["torn"] = int(l.tier_record["boss2"]["torn"]) + 1)
			# §8яц.1: its overheats' record, as each ends (and at its fall).
			_brigade.overheat.ended.connect(func() -> void: l.tier_record["boss2"]["overheat"] = _brigade.overheat.record())
			_brigade.health.died.connect(_on_brigade_down)
			return


func _on_brigade_phase(phase: int) -> void:
	_close_brigade_phase()
	_brigade_phase = phase
	l.tier_record["boss2"]["phase_reached"] = maxi(int(l.tier_record["boss2"]["phase_reached"]), phase)


func _close_brigade_phase() -> void:
	var seconds: Dictionary = l.tier_record["boss2"]["phase_sec"]
	var key := str(_brigade_phase)
	seconds[key] = snappedf(float(seconds.get(key, 0.0)) + l.clock_sec - _brigade_phase_since, 0.1)
	_brigade_phase_since = l.clock_sec


func _on_brigade_down(_hit: HitInfo) -> void:
	if l.tier_record.is_empty() or _brigade_since < 0.0:
		return
	_close_brigade_phase()
	l.tier_record["boss2"]["fight_sec"] = snappedf(l.clock_sec - _brigade_since, 0.1)
	l.tier_record["boss2"]["overheat"] = _brigade.overheat.record()
	l.tier_record["boss2"]["won"] = true


## The tier's boss in the room: her changes counted, her record's signals (§7а.11), her combos' tally (§7а.12).
func _find_boss() -> void:
	if not is_instance_valid(l.waves_node) or not l.waves_node.has_method(&"get_enemies"):
		return
	for enemy: Node in l.waves_node.call(&"get_enemies"):
		if is_instance_valid(enemy) and enemy.has_signal(&"persona_changed"):
			_boss = enemy
			l.tier_record["boss"]["first_persona"] = str(enemy.get(&"persona"))
			l.tier_record["boss"]["combos"] = enemy.get(&"combos").tally if enemy.get(&"combos") != null else {}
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
		l.tier_record["boss"]["first_persona"] = str(persona)
	else:
		l.tier_record["boss"]["switches"] += 1
	# A new turn begins (her turn_ended for the one before came first): its phase.
	_turn_phase = _phase
	_turn_closed = false


## The phase she leaves: its seconds; the one she enters from now.
func _on_boss_phase(phase: int) -> void:
	_close_phase()
	_phase = phase
	l.tier_record["boss"]["phase_reached"] = maxi(int(l.tier_record["boss"]["phase_reached"]), phase)


func _close_phase() -> void:
	if _phase_since < 0.0:
		return
	var phases: Dictionary = l.tier_record["boss"]["phase_sec"]
	phases[str(_phase)] = RunLog.to_hundredths(float(phases.get(str(_phase), 0.0)) + l.clock_sec - _phase_since)
	_phase_since = l.clock_sec


## A turn of `who` over: what she took in it, and in which phase.
func _on_boss_turn(who: StringName, damage: float) -> void:
	(l.tier_record["boss"]["turns"] as Array).append({"who": String(who), "damage": RunLog.to_hundredths(damage), "phase": _turn_phase})
	_turn_tally = 0.0
	_turn_closed = true


func _on_shield_raised() -> void:
	l.tier_record["boss"]["shield"]["raised"] += 1


## The shield broken: by `cause` wave (its creeps killed), thrown (a creep flung
## into her) or change (her change came).
func _on_shield_broken(cause: StringName) -> void:
	var broken: Dictionary = l.tier_record["boss"]["shield"]["broken"]
	broken[String(cause)] = int(broken.get(String(cause), 0)) + 1


## A window for punishing after her big attack `attack`, `seconds` long.
func _on_window_opened(attack: StringName, seconds: float) -> void:
	var windows: Dictionary = l.tier_record["boss"]["windows"]
	windows["opened"] += 1
	var by: Dictionary = windows["by_attack"]
	var row: Dictionary = by.get(String(attack), {"opened": 0, "used": 0})
	row["opened"] += 1
	by[String(attack)] = row
	_window_until = l.clock_sec + seconds
	_window_used = false
	_window_attack = String(attack)


## A stun of the drum took time off the turn: her change came sooner.
func _on_change_hastened(_seconds: float) -> void:
	l.tier_record["boss"]["hastened"] += 1


## The hero's hit on her: her turn's tally; a hit in an open window counts.
func _on_boss_hit(hit: HitInfo) -> void:
	_turn_tally += hit.amount
	if _window_until < 0.0 or l.clock_sec > _window_until:
		return
	var windows: Dictionary = l.tier_record["boss"]["windows"]
	windows["hits"] += 1
	windows["damage"] = RunLog.to_hundredths(float(windows["damage"]) + hit.amount)
	if not _window_used:
		_window_used = true
		windows["used"] += 1
		var row: Dictionary = (windows["by_attack"] as Dictionary).get(_window_attack, {})
		if not row.is_empty():
			row["used"] += 1


func _on_boss_fell(_boss_node: Node3D) -> void:
	if not l.tier_record.is_empty() and _boss_since >= 0.0:
		var boss: Dictionary = l.tier_record["boss"]
		boss["fight_sec"] = RunLog.to_hundredths(l.clock_sec - _boss_since)
		_close_phase()
		_phase_since = -1.0
		# Her last turn ended by her fall: the Boss reports it (turn_ended at the
		# fall, the felling blow in it); only when it did not, what she took in it.
		if not _turn_closed and _turn_tally > 0.0 and is_instance_valid(_boss):
			(boss["turns"] as Array).append({"who": str(_boss.get(&"persona")), "damage": RunLog.to_hundredths(_turn_tally), "phase": _turn_phase, "last": true})
		_turn_tally = 0.0
		_turn_closed = true
		boss["won_on_attempt"] = int(boss.get("attempt", 0))
