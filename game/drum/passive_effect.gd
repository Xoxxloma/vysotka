## A chamber's own passive at work (docs/ARCHITECTURE.md «Своя пассивная каморы», rules §8яяг), in a file of its own:
## `drum/passives/<chamber>/<id>.gd`, its row in the rows.gd beside it (ModuleDb.OWN_ROWS).
## Made anew as the drum takes it, stopped as the drum gives it up (Passives): while it lives, it is held. It turns the
## shot's shape before the shot (shape()), hears what the shot did (shot_*) and strikes through its port (PassivePort);
## its own blows are at second hand (HitInfo.second_hand) - no passive goes off by them. What the player does beside the shot
## it hears by the build's words (hear), each of them named in its row's `takes`.
class_name PassiveEffect
extends RefCounted

const LEVELS := preload("res://drum/module_levels.gd")
const SIZE := preload("res://drum/shot_size.gd")

## The passive it is the effect of (ModuleDb id): its blows' tag; the chamber it belongs to.
var id: StringName = &""
var chamber: StringName = &""
## Its knobs and their defaults (its TUNING, set in _init); none: empty.
var tuning: Dictionary[StringName, float] = {}
var port: PassivePort

var _followed: Array[Dictionary] = []
## The words it hears: its row's `takes`.
var _heard: Array[StringName] = []
## What stands before the hero (cover).
var _cover: Callable = Callable()
var _charged: bool = false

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


## `size` of a shot of `of_chamber` grown by its own passives in `drum` (null none), each by its level (their rows'
## `grows`); `with` one of them as if held at `level`, whether the drum holds it or not.
static func grow(size: SIZE, drum: Drum, of_chamber: StringName, with: StringName = ModuleDb.NONE, level: int = 0) -> void:
	var levels: Dictionary[StringName, int] = {}
	if drum != null:
		for module in drum.module_ids():
			levels[module] = drum.level_of(module)
	if with != ModuleDb.NONE:
		levels[with] = level
	size.grown.clear()
	for module in levels:
		var def := ModuleDb.get_def(module)
		if def == null or def.chamber != of_chamber:
			continue
		for key in def.grows:
			var share := def.grows[key]
			var table := _table_of(module)
			var default: float = table[share]
			size.grown[key] = size.grown.get(key, 0.0) + LEVELS.value_at(share, levels[module], Tuning.f(share, default), table)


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
	for wrong in wrong_words():
		push_error("PassiveEffect `%s`: %s" % [id, wrong])


## Where its row's `takes` and what it hears differ: a word it says and does not hear, one it hears and does not say; [] -
## nowhere.
func wrong_words() -> PackedStringArray:
	var wrong := PackedStringArray()
	var said := ModuleDb.get_def(id).takes
	for word in BuildWords.ALL:
		if said.has(word) != _heard.has(word):
			wrong.append("takes `%s` and does not hear it" % word if said.has(word) else "hears `%s`, its row does not take it" % word)
	return wrong


## The drum still holds it and its chamber: what a timer, a tween or a deferred call asks before it acts.
func held() -> bool:
	return port != null and port.held(id)


## `heard` connected to `what` till the drum gives it up (end() lets go).
func follow(what: Signal, heard: Callable) -> void:
	what.connect(heard)
	_followed.append({"what": what, "heard": heard})


## `heard` called each time `word` (BuildWords) happens, with what its signal says (BuildFacts), till the drum gives it
## up. `weakened`: only when the body it is of is weakened - it takes WEAK too. What its own blow did is not told it.
func hear(word: StringName, heard: Callable, weakened: bool = false) -> void:
	_heard.append(word)
	if weakened:
		_heard.append(BuildWords.WEAK)
	if word == BuildWords.KILL or weakened:
		follow(port.facts.of(word), _on_body.bind(heard, weakened))
	else:
		follow(port.facts.of(word), heard)


func _on_body(enemy: Actor, hit: HitInfo, heard: Callable, weakened: bool) -> void:
	if hit.tag != id and (not weakened or enemy.is_weakened()):
		heard.call(enemy, hit)


## `rule` (func(hit: HitInfo) -> bool) asked of every blow at the hero before it lands, till the drum gives the passive up:
## false stops it whole, and it is told as stopped (Events.hit_blocked). It takes HURT.
func cover(rule: Callable) -> void:
	_heard.append(BuildWords.HURT)
	_cover = rule
	port.hero.health.add_hit_interceptor(_ask_cover)


func _ask_cover(hit: HitInfo) -> bool:
	var lands: bool = _cover.call(hit)
	if not lands:
		Events.hit_blocked.emit(hit, id)
	return lands


# --- the charge that waits ------------------------------------------------------------

## A charge laid for the player's next deed: one, kept till it is spent (spend); laid again it is still one, a new room
## takes it away.
func charge() -> void:
	_charged = true


func is_charged() -> bool:
	return _charged


## The charge spent; false - there is none. A dash's: the player's own alone (BuildFacts.dashed: no `flight`).
func spend() -> bool:
	var had := _charged
	_charged = false
	return had


## Its host's: a new room began.
func new_room() -> void:
	_charged = false
	room_started()


## The drum gave it up, a run began anew or the scene goes: its signals let go, then what it put on others (stop()).
func end() -> void:
	for link: Dictionary in _followed:
		var what: Signal = link["what"]
		var heard: Callable = link["heard"]
		if not what.is_null() and what.is_connected(heard):
			what.disconnect(heard)
	_followed.clear()
	if _cover.is_valid() and is_instance_valid(port.hero):
		port.hero.health.remove_hit_interceptor(_ask_cover)
	stop()
	port = null


## A blow of its own on `enemy` by the hero, tagged by it: `amount` grown as the chamber's damage is - its level, its
## overclock, «Накал». `shot` - the shot it comes with: by that shot's scales and its crit; null - as the drum would fire
## now. On its card such an amount is ModuleDef.DAMAGE. True when damage went through.
func strike(enemy: Actor, amount: float, direction: Vector3 = Vector3.ZERO, push: float = 0.0, shot: Shot = null) -> bool:
	return port.blow(id, chamber, enemy, amount, direction, push, shot)


## A wave or a beam of its chamber it lets off itself, at second hand: `share` of the chamber's damage, its level and its
## overclock in it, the chamber's size, `knobs` - the chamber's numbers that are its own (`{&"module/wave/radius": 3.0}`). It gives none of the
## shot's events, lays no charge, gives no recharge back and costs no psychosis.
func let_off(share: float, knobs: Dictionary[StringName, float] = {}) -> void:
	port.let_off(id, chamber, share, knobs)


# --- what a passive makes its own ---------------------------------------------------

## It connects to what it goes off by: the words of the build by hear(), the blows at the hero by cover(), any other signal
## (the fists' swings, port.fists) by follow().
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


## The shot goes off now, struck no one yet (its recharge already runs): stronger on everyone by `shot.might.raise(share)`.
func shot_started(_shot: Shot) -> void:
	pass


## The shot's first blow on `enemy` is about to land: stronger on him by `shot.might.raise(share, enemy)`. Only on one weakened
## before the shot - hear(BuildWords.WEAK), told right after this.
func shot_meets(_shot: Shot, _enemy: Actor) -> void:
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
