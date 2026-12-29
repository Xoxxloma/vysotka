## A drum module's effect (docs/engineering.md §14 П5): what its shot does, in a file of its own - its row in ModuleDb
## names the script by path ("effect"). The hero's effects (ModuleEffects) make one for the hero as his first shot of
## it goes off, build a Shot each cast and call cast(); its aim on the floor is aim_form(). Its own state (a hook in
## flight, a lane being swept) it keeps itself, its time moved by advance().
class_name ModuleEffect
extends RefCounted

## A thing its shot threw came down at `at` (`kind`: the effect's own word for it), and its shot's delayed blast went
## off at `at` (§8яб.2, §8яб.4): its host relays both as its own facts, never reading `kind`.
@warning_ignore("unused_signal")
signal landed(kind: StringName, at: Vector3)
@warning_ignore("unused_signal")
signal blasted(at: Vector3)


## A directed shot's shape on the floor from the hero along `aim` (drum/aim_shape.gd draws it, its metres the cast's).
class Form:
	extends RefCounted

	## A strip `length` long, `width` wide, a circle of `ring` m at its far end (0: none); a cone `reach` m, `half`
	## (rad) each side of the aim.
	const STRIP := &"strip"
	const CONE := &"cone"

	var kind: StringName = STRIP
	var aim: Vector3 = Vector3.FORWARD
	var length: float = 0.0
	var width: float = 0.0
	var ring: float = 0.0
	var reach: float = 0.0
	var half: float = 0.0

	static func strip(p_aim: Vector3, p_length: float, p_width: float, p_ring: float = 0.0) -> Form:
		var form := Form.new()
		form.kind = STRIP
		form.aim = p_aim
		form.length = p_length
		form.width = p_width
		form.ring = p_ring
		return form

	static func cone(p_aim: Vector3, p_reach: float, p_half: float) -> Form:
		var form := Form.new()
		form.kind = CONE
		form.aim = p_aim
		form.reach = p_reach
		form.half = p_half
		return form


## The module it is the effect of (ModuleDb id).
var id: StringName = &""
## Its knobs and their defaults (its TUNING, set as it is made); none of its own: empty.
var tuning: Dictionary[StringName, float] = {}
## Its knobs' traits (its KNOB_TRAITS, Knob: a reach «Дальнобой» lengthens); none: empty.
var knob_traits: Dictionary[StringName, StringName] = {}


## The effect of module `module_id` by its row's script, made anew; null when its row names none.
static func of(module_id: StringName) -> ModuleEffect:
	var def := ModuleDb.get_def(module_id)
	if def == null or def.effect.is_empty():
		return null
	var script := load(def.effect) as GDScript
	var effect := script.new() as ModuleEffect if script != null else null
	if effect == null:
		push_error("ModuleEffect: `%s` names no effect at %s" % [module_id, def.effect])
		return null
	effect.id = module_id
	return effect


## Every knob of every module's effect read once (F1 lists them from the start), in the registry's order.
static func register_all() -> void:
	for module_id in ModuleDb.module_ids():
		var effect := of(module_id)
		if effect == null:
			continue
		for key: StringName in effect.tuning:
			Tuning.f(key, effect.tuning[key])


## The default of knob `key` where a module's effect keeps it; NAN where none does.
static func default_of(key: StringName) -> float:
	for module_id in ModuleDb.module_ids():
		var effect := of(module_id)
		if effect != null and effect.tuning.has(key):
			return effect.tuning[key]
	return NAN


## The shot goes off now (the hero alive).
func cast(_shot: Shot) -> void:
	push_error("ModuleEffect: `%s` does nothing" % id)


## Its aim on the floor for `shot` (its metres as a cast would read them); null - no shape of its own.
func aim_form(_shot: Shot) -> Form:
	return null


## What one of its blows takes by the shape of `shot`, before the shot's scales: `own` - its knob's (ModuleDef.blow) - or
## a passive's in its place.
func blow_of(_shot: Shot, own: float) -> float:
	return own


## What more of its strength its blow (ModuleDef.blow) has by the shape of `shot`, a share: ShotMight.factor's `more`.
func blow_more(_shot: Shot) -> float:
	return 0.0


## `number` of `shot` a card says besides its blow and its metres (its name among the hero's numbers,
## run/hero_numbers.gd: «chamber_…»), by the count its cast takes; NAN - a shot of it has none.
func says(_number: StringName, _shot: Shot) -> float:
	return NAN


## Its marks while `shot` could go off now, in aim_shape.gd's terms (draw_marks): whom it would take. Asked every tick.
func aim_marks(_shot: Shot) -> Array[Dictionary]:
	return []


## One step of game time (the hero's effects', paused with them): its shots still at work go on.
func advance(_delta: float) -> void:
	pass


## The hero died or his effects left the tree: what it keeps on him ends.
func stop() -> void:
	pass


## It watches from the room's start (its host makes every module's effect as it is set up and hands each its shot):
## what it needs before its first shot (a history to go back to) it keeps from here.
func watch(_shot: Shot) -> void:
	pass


## A shot of it now would change nothing on the hero (§8яу.33: the run's log's shot wasted as it is cast) - `shot`
## as its cast would be built (its level's knobs, its chamber overclocked or not).
func changes_nothing(_shot: Shot) -> bool:
	return false


## A shot of it now would go nowhere, judged by the hero's place and aim: the drum refuses it as an uncharged one, the
## charge kept (DrumController.blocked).
func is_blocked() -> bool:
	return false


## F pressed again after its shot: its shot goes on as its passive lets it (a way back) - done, true: no shot is spent,
## the recharge as it was (DrumController.again). False - F is the drum's.
func again() -> bool:
	return false


## What it does on the hero still lasts (a rage on him; the run's log asks).
func is_on() -> bool:
	return false


## A room is entered: what its shots left in the last one goes (a fire still burning, a history to go back to).
func new_room() -> void:
	pass


## Its marks on the floor after its shots now, in aim_shape.gd's terms (draw_marks): a thrown thing's landing while
## it flies, a pool's rim while it burns, a moment's echo; none: empty.
func marks() -> Array[Dictionary]:
	return []
