## A chamber's own passive at work (docs/ARCHITECTURE.md «Своя пассивная каморы», rules §8яяг), in a file of its own:
## `drum/passives/<chamber>/<id>.gd`, its row in the rows.gd beside it (ModuleDb.OWN_ROWS).
## Made anew as the drum takes it, stopped as the drum gives it up (Passives): while it lives, it is held. It turns the
## shot's shape before the shot (shape()), hears what the shot did (shot_*) and strikes through its port (PassivePort);
## its own blows are no shot's - no passive hears them.
class_name PassiveEffect
extends RefCounted

const LEVELS := preload("res://drum/module_levels.gd")

## The passive it is the effect of (ModuleDb id): its blows' tag; the chamber it belongs to.
var id: StringName = &""
var chamber: StringName = &""
## Its knobs and their defaults (its TUNING, set in _init); none: empty.
var tuning: Dictionary[StringName, float] = {}
var port: PassivePort

var _followed: Array[Dictionary] = []

## A passive's knobs by its id, read off its script once.
static var _tables_cache: Dictionary[StringName, Dictionary] = {}


## The effect of passive `passive_id` by its row's script, made anew; null when its row names none.
static func of(passive_id: StringName) -> PassiveEffect:
	var def := ModuleDb.get_def(passive_id)
	if def == null or def.chamber == ModuleDb.NONE or def.effect.is_empty():
		return null
	var script := load(def.effect) as GDScript
	var effect := script.new() as PassiveEffect if script != null else null
	if effect == null:
		push_error("PassiveEffect: `%s` names no effect at %s" % [passive_id, def.effect])
		return null
	effect.id = passive_id
	effect.chamber = def.chamber
	return effect


## Every knob of every chamber's own passives read once (F1 lists them from the start), in the registry's order.
static func register_all() -> void:
	for passive_id in ModuleDb.own_passives():
		var table := _table_of(passive_id)
		for key: StringName in table:
			var default: float = table[key]
			Tuning.f(key, default)


## The default of knob `key` where a chamber's own passive keeps it; NAN where none does.
static func default_of(key: StringName) -> float:
	for passive_id in ModuleDb.own_passives():
		var table := _table_of(passive_id)
		if table.has(key):
			var default: float = table[key]
			return default
	return NAN


static func _table_of(passive_id: StringName) -> Dictionary:
	if not _tables_cache.has(passive_id):
		var effect := of(passive_id)
		_tables_cache[passive_id] = effect.tuning if effect != null else {}
	return _tables_cache[passive_id]


## Knob `key` at the level the drum holds it at: its `_l2`, `_l3` in its TUNING at levels 2 and 3 (a level without its
## number keeps the one below), its own else.
func tune(key: StringName) -> float:
	return LEVELS.value_at(key, port.level(id), Tuning.f(key, tuning[key]), tuning)


## The drum took it: its port is laid, it listens from here.
func begin(p_port: PassivePort) -> void:
	port = p_port
	listen()


## The drum still holds it and its chamber: what a timer, a tween or a deferred call asks before it acts.
func held() -> bool:
	return port != null and port.held(id)


## `heard` connected to `what` till the drum gives it up (end() lets go).
func follow(what: Signal, heard: Callable) -> void:
	what.connect(heard)
	_followed.append({"what": what, "heard": heard})


## The drum gave it up, a run began anew or the scene goes: its signals let go, then what it put on others (stop()).
func end() -> void:
	for link: Dictionary in _followed:
		var what: Signal = link["what"]
		var heard: Callable = link["heard"]
		if not what.is_null() and what.is_connected(heard):
			what.disconnect(heard)
	_followed.clear()
	stop()
	port = null


## A blow of its own on `enemy` by the hero, tagged by it. `shot` - the shot it comes with: ×the shot's scales (its
## level, its overclock, its crit); null - `amount` with the drum's damage alone. True when damage went through.
func strike(enemy: Actor, amount: float, direction: Vector3 = Vector3.ZERO, push: float = 0.0, shot: Shot = null) -> bool:
	return port.blow(id, chamber, enemy, amount, direction, push, shot)


# --- what a passive makes its own ---------------------------------------------------

## It connects to what it goes off by, by follow(): the bus, the fists (port.fists), the strong strike (port.strike).
func listen() -> void:
	pass


## One step of game time (none while the tree is paused).
func advance(_delta: float) -> void:
	pass


## A new room began: what it kept of the last one is over (its nodes under port.room() are gone with it).
func room_started() -> void:
	pass


## The last call: the Tuning modifiers it put on, the nodes it made elsewhere than in the room - taken back.
func stop() -> void:
	pass


## The shot's shape turned before it goes off - `shot.shape(&"<word>", value)`; the chamber's effect reads it
## (`shot.shaped(&"<word>")`). Called for the aim on the floor too, many times a second: change nothing else here.
func shape(_shot: Shot) -> void:
	pass


## The shot goes off now, struck no one yet (its recharge already runs): `shot.scale` may still be raised.
func shot_started(_shot: Shot) -> void:
	pass


## A blow of the shot went through `enemy`: `amount` with the shot's scales, `killed` - it died of it. Every blow, a
## pool's every tick too.
func shot_hit(_shot: Shot, _enemy: Actor, _amount: float, _killed: bool) -> void:
	pass


## The chamber's own word of its shot midway (Shot.say): the hook bit, the pool lies. The words are in its effect's
## head.
func shot_told(_shot: Shot, _word: StringName, _at: Vector3, _enemy: Actor) -> void:
	pass


## The shot is over at `at` (its landing, its beam's end, its pool gone out); never told for one a new room cut short.
func shot_ended(_shot: Shot, _at: Vector3) -> void:
	pass
