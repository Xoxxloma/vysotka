## A boss's trophy at work (docs/engineering.md §14 П1, П4; rules §8яф), in a file of its own: its row in ModuleDb names
## the script by path ("effect"). The hero's trophies make one of each as his drum is set up and drive its time and its
## room; it listens to the game itself (listen()), works while its slot holds it (held()) and knows nothing of where
## it was given. What it is given to work with is its port (TrophyPort).
class_name TrophyEffect
extends RefCounted

## What Events.trophy_worked says of it: it went off.
const PROC := &"proc"

## The trophy it is the effect of (ModuleDb id); its blows' tag.
var id: StringName = &""
## Its knobs and their defaults (its TUNING, set as it is made); none: empty.
var tuning: Dictionary[StringName, float] = {}
var port: TrophyPort


## The effect of trophy `trophy_id` by its row's script, made anew; null when its row names none.
static func of(trophy_id: StringName) -> TrophyEffect:
	var def := ModuleDb.get_def(trophy_id)
	if def == null or def.effect.is_empty():
		return null
	var script := load(def.effect) as GDScript
	var effect := script.new() as TrophyEffect if script != null else null
	if effect == null:
		push_error("TrophyEffect: `%s` names no effect at %s" % [trophy_id, def.effect])
		return null
	effect.id = trophy_id
	return effect


func tune(key: StringName) -> float:
	return Tuning.f(key, tuning[key])


## Its port is laid, its knobs read once (F1 lists them): it listens from here.
func begin(p_port: TrophyPort) -> void:
	port = p_port
	for key: StringName in tuning:
		tune(key)
	listen()


## The hero's drum holds it now.
func held() -> bool:
	return port.held(id)


## A blow of its thing on `enemy`: `amount` has the hero's damage in it already (a share of a blow that landed), so it
## is not laid twice; no crit. True when it went through.
func strike(enemy: Actor, amount: float, direction: Vector3 = Vector3.ZERO, push: float = 0.0) -> bool:
	if not is_instance_valid(enemy) or enemy.hurtbox == null or amount <= 0.0:
		return false
	return enemy.hurtbox.take_hit(HitInfo.make(amount, HitInfo.KIND_DRUM, port.hero, direction, push, id))


## What it counts towards going off, as its slot of the drum shows it: `x` there now, `y` the most; `y` 0 - no count.
func counted() -> Vector2i:
	return Vector2i.ZERO


## It connects to what it goes off by.
func listen() -> void:
	pass


## One step of game time.
func advance(_delta: float) -> void:
	pass


## The hero goes through a door: what it left in the room is over.
func leave_room() -> void:
	pass


## A run begins: nothing of the last one is kept.
func start_run() -> void:
	leave_room()


## The hero's trophies leave the tree: what it gave to others it takes back.
func stop() -> void:
	pass


## Its look drawn once a game under the floor at `at` (engineering §11.1), before any port is laid.
func warm(_parent: Node, _at: Vector3) -> void:
	pass
